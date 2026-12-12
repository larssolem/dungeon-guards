extends RefCounted

const Status = preload("res://game/afflictions.gd")
const Discipline = preload("res://game/discipline.gd")
const Field = preload("res://game/battlefield.gd")
const Prestige = preload("res://game/prestige.gd")
const Campaign = preload("res://game/campaign.gd")
const Resonance = preload("res://game/resonance.gd")
const Mastery = preload("res://game/mastery.gd")
const Techniques = preload("res://game/techniques.gd")
const Loot = preload("res://game/loot.gd")
const Tactics = preload("res://game/party_tactics.gd")
const DungeonMap = preload("res://game/dungeon_map.gd")
const Characters = preload("res://game/characters.gd")
const Setup = preload("res://game/expedition_setup.gd")
const Options = preload("res://game/build_options.gd")
const Rules = preload("res://game/rules.gd")
const MineLayout = preload("res://game/mine_layout.gd")
const Locations = preload("res://game/locations.gd")
const XP_PER_LEVEL := 100
const MAX_LEVEL := Options.LAST_LEVEL
const Bestiary = preload("res://game/bestiary.gd")
static var ENEMIES := Bestiary.ALL
const TRAINING := ["tools", "weapon", "armor"]
const TRAINING_NAMES := {
	"tools": "Låsesmedtrening",
	"weapon": "Våpenrune",
	"armor": "Forsterket rustning",
}

static func level_for(xp: int) -> int:
	@warning_ignore("integer_division")
	return clampi(1 + xp / XP_PER_LEVEL, 1, MAX_LEVEL)


static func can_prestige(profile: Dictionary) -> bool:
	return level_for(profile.xp) == MAX_LEVEL and not profile.party.is_empty() \
		and profile.run.is_empty() and profile.dungeon.is_empty() and profile.get("prestige",0) < Prestige.LIMIT


# Called only on a private candidate, which main commits as a single save.
static func ascend(profile: Dictionary) -> bool:
	if not can_prestige(profile):
		return false
	profile.prestige = profile.get("prestige",0) + 1
	profile.retired_xp = profile.get("retired_xp",0) + profile.xp
	profile.xp = 0
	profile.last_run = {}
	return true


static func _victory_xp(base: int, level: int) -> int:
	# Keep saved levels and the 100 XP bar stable. Each level adds 5% of
	# the initial effort, with the reward fixed when the party sets out.
	var effort := 1.0 + 0.05 * (clampi(level, 1, MAX_LEVEL) - 1)
	return roundi(base / effort)


static func stats(build: String, level: int, training: Array, background := "", options := {}, prestige := 0) -> Dictionary:
	var entry: Dictionary = Characters.CLASSES[build]
	var kit: Dictionary = Characters.KITS.get(options.get("kit"), Characters.KITS[entry.kits[0]])
	var armor: Dictionary = Options.ARMOR.get(options.get("armor_kit"), {})
	var member: Dictionary = options.duplicate()
	member.build = build
	member.background = background
	var growth := Characters.advancement(member, level)
	var attributes: Dictionary = growth.attributes
	var ranks: Dictionary = growth.ranks
	var proficiency := Characters.proficiencies(build, level)
	var extras: Dictionary = growth.mods
	var sets := Loot.counts(member)
	for key in sets:
		if sets[key] >= 2:
			Options.add_mods(extras,Loot.SETS[key].mods)
	var orders := Prestige.distribution(member,prestige)
	var grants := Prestige.grants(orders)
	if Loot.ENGRAVINGS.has(member.get("engraving")) and Loot.can_engrave(member):
		grants["engraving_" + member.engraving] = Loot.ENGRAVINGS[member.engraving]
	for grant: Dictionary in grants.values():
		Options.add_mods(extras,grant.get("mods",{}))
	for source: Dictionary in [
		Characters.BACKGROUNDS.get(background, {}).get("mods", {}),
		Characters.ORIGINS.get(options.get("origin"), {}).get("mods", {}),
		Options.HERITAGES.get(options.get("heritage"), {}).get("mods", {}),
		Options.PATHS.get(options.get("path"), {}).get("mods", {}),
		armor.get("mods", {}),
		Options.GEAR.get(options.get("gear"), {}).get("mods", {}),
		kit.mods,
		Tactics.ROLES.get(options.get("role"), {}).get("mods", {}),
		Tactics.SIGILS.get(options.get("sigil_a"), {}).get("mods", {}),
		Tactics.SIGILS.get(options.get("sigil_b"), {}).get("mods", {}),
	]:
		Options.add_mods(extras, source)

	for slot: String in Loot.SLOTS:
		var item: Dictionary = Loot.ITEMS.get(options.get(slot), {})
		if item.has("class_set") and (item.build != build or item.slot != slot):
			continue
		Options.add_mods(extras,item.get("mods",{}))
		if item.has("power"):
			grants["item_" + slot] = item
	ranks.thievery = maxi(ranks.thievery, maxi(int(training.has("tools")), int(extras.get("lock_rank", 0))))
	var spell_ids: Array[String] = []
	var hybrid: bool = options.get("path") == "runesword"
	var circle := Options.rune_rank(level) if build in Characters.Frontier.CASTERS or hybrid else 0
	if hybrid:
		proficiency.spell = proficiency.weapon
	var missing := 0
	for key: String in Options.SPELL_SLOTS:
		if Options.SPELL_SLOTS[key] > circle:
			continue
		var id: String = options.get(key, "")
		if id.is_empty():
			continue
		if Options.SPELLS.get(id,{}).get("rank",1) > circle:
			id = options.get("previous_spells",{}).get(key,"")
		if Options.SPELLS.has(id) and not spell_ids.has(id) and int(Options.SPELLS[id].get("rank",1)) <= circle:
			spell_ids.append(id)
		elif prestige > 0:
			missing += 1
	# Keep learned spells and explicit fallbacks ahead of temporary starters.
	if missing > 0:
		var preferred: Array = Options.Schools.ALL.get(options.get("school"),{}).get("runes",[])
		for id in preferred + ["sparkneedle","warm_stitch","arc_flash","sigil"]:
			var rune: Dictionary = Options.SPELLS[id]
			if spell_ids.has(id) or rune.get("rank",1) != 1 or (hybrid and rune.kind != "attack"):
				continue
			spell_ids.append(id)
			missing -= 1
			if missing == 0:
				break
	var secondary_ids := Characters.secondary_techniques(growth,level)
	var secondary_technique: String = options.get("secondary_technique","")
	if not secondary_ids.has(secondary_technique):
		secondary_technique = "" if secondary_ids.is_empty() else secondary_ids[0]
	var spell_ranks := {}
	var minor_spells := Characters.secondary_spells(member,growth,level)
	if not minor_spells.is_empty():
		var id: String = options.get("secondary_spell","")
		if not minor_spells.has(id) or spell_ids.has(id):
			for fallback in ["arc_flash","sparkneedle"] + minor_spells:
				if minor_spells.has(fallback) and not spell_ids.has(fallback):
					id = fallback
					break
		var rank := Characters.secondary_rank(growth,level)
		spell_ranks[id] = rank
		circle = maxi(circle,rank)
		if not hybrid:
			proficiency.spell = maxi(proficiency.spell,2 if growth.invested >= 3 else 1)
		spell_ids.append(id)
	var heal := maxi(3 if build == "medic" else 0, int(extras.get("field_heal", 0)))
	if heal > 0:
		heal += int(extras.get("heal", 0))
	var weapon_mode: String = kit.get("mode", "melee")
	var weapon_attribute := "strength"
	if weapon_mode == "ranged" or (weapon_mode == "finesse" and attributes.dexterity >= attributes.strength):
		weapon_attribute = "dexterity"
	weapon_attribute = kit.get("attribute",weapon_attribute)
	var weapon_damage: int = (0 if weapon_mode == "ranged" else int(attributes.strength)) + int(extras.get("damage", 0))
	var dex_cap: int = armor.get("dex_cap", 5)
	var armor_dex := mini(attributes.dexterity, dex_cap)
	var first_level_hp := int(entry.hp) + 8 + int(attributes.constitution) * 2
	if member.get("creation") == "abc":
		var origin: Dictionary = Characters.ORIGINS.get(member.get("origin"), {})
		first_level_hp = int(origin.get("hp", 8)) + int(entry.hp) + int(attributes.constitution)
	var hp := first_level_hp + (level - 1) * (int(entry.hp) + int(attributes.constitution)) + int(extras.get("hp", 0))
	var result := {
		"secondary":growth.secondary, "invested":growth.invested, "secondary_technique":secondary_technique,
		"secondary_timing":options.get("secondary_timing","hit") if not secondary_technique.is_empty() else "hit",
		"spell_ranks":spell_ranks,
		"school":options.get("school","") if circle > 0 else "",
		"position":options.get("position","auto"),
		"technique": Techniques.active(member, level, prestige), "timing":options.get("timing","hit"),
		"role": options.get("role", ""), "move": options.get("move", ""), "priority": options.get("priority", ""),
		"attributes": attributes, "partial": growth.partial, "skill_ranks": ranks, "growth": growth.choices,
		"weapon_rank": proficiency.weapon, "proficiency": proficiency,
		"strike": attributes[weapon_attribute] + Rules.proficiency(level, proficiency.weapon)
			+ int(training.has("weapon")) + int(extras.get("strike", 0)),
		"strike_attribute": weapon_attribute, "weapon_mode": weapon_mode,
		"damage_die": kit.die, "damage_bonus": weapon_damage, "attack_penalty": maxi(0, kit.penalty - int(extras.get("follow_up", 0))),
		"armor": int(entry.armor) - int(entry.dexterity) + armor_dex + Rules.proficiency(level, proficiency.armor)
			- 2 + int(training.has("armor")) + int(extras.get("armor", 0)),
		"armor_dex": armor_dex, "armor_dex_cap": dex_cap,
		"hp": hp,
		"can_pick_locks": build == "rogue" or training.has("tools") or (ranks.thievery > 0 and int(extras.get("lock_tools", 0)) > 0),
		"heal": heal, "heal_dc": 14 + mini(level - 1, Options.LAST_LEVEL - 1),
		"treatments": 1 + int(extras.get("treatments", 0)) if heal > 0 else 0,
		"guard": int(extras.get("guard", 0)), "lock_progress": int(extras.get("lock_progress", 0)),
		"scout_edge": int(extras.get("scout_edge", 0)), "parley": int(extras.get("parley", 0)) > 0,
		"spells": spell_ids, "rune_rank": circle,
		"spell_attack": attributes.intelligence + Rules.proficiency(level, proficiency.spell) + int(extras.get("spell_attack", 0)),
		"spell_damage": int(extras.get("spell_damage", 0)), "ward": int(extras.get("ward", 0)),
	}
	if Tactics.CLASS_ACTIONS.has(build):
		result.specialty = build
		result.supply = 2 + int(extras.get("supply",0))
		result.potency = 2 + int(attributes[entry.key]) + floori(level / 3.0) + int(extras.get("craft_power",0))
	Mastery.learn(result, options.get("path",""), level, growth.choices, Options.TALENTS)
	result.element = Loot.ITEMS.get(member.get("socket"),{}).get("element","")
	result.sets = sets
	result.patient = member.get("patient","")
	result.reserve = member.get("reserve",0)
	for key in sets:
		if sets[key] == 3:
			grants["set_" + key] = Loot.SETS[key]
	result.prestige = orders
	result.ascend_branch = member.get("ascend_branch","force")
	for id in grants:
		var grant: Dictionary = grants[id]
		if grant.has("ability"):
			Mastery.grant(result,grant.ability,id)
		if grant.has("power"):
			result.powers[grant.power] = true
	if result.position == "rear":
		result.armor += 1
		if weapon_mode != "ranged":
			result.strike -= 1
	elif result.position == "flank":
		result.strike += 1
		result.armor -= 2
	for key in ["prism","hourglass","relay_charge"]:
		if extras.has(key):
			result.powers[key] = true
	if extras.has("counter"):
		result.powers.riposte = true
	if extras.has("rescue"):
		result.powers.intercept = true
	if extras.has("overheal"):
		result.powers.overheal = true
	Discipline.configure(result,member,build)
	var save_attributes := {"fortitude":"constitution", "reflex":"dexterity", "will":"wisdom"}
	for save: String in save_attributes:
		var attribute: String = save_attributes[save]
		result[save] = attributes[attribute] + Rules.proficiency(level, proficiency[save]) + int(extras.get(save, 0))
	for skill: String in Characters.SKILLS:
		result[skill] = attributes[Characters.SKILLS[skill].attribute] + Rules.proficiency(level, ranks[skill]) \
			+ int(extras.get(skill, 0)) + int(options.get("focus") == skill) \
			+ int(skill == "thievery" and training.has("tools"))
	return result

static func simulate(adventure: Dictionary, build: String, tactic: String,
		level: int, training: Array, seed_value: int, started_at: float, background := "", location := Locations.MINE) -> Dictionary:
	var member := Characters.legacy(build)
	member.background = background
	return simulate_party(adventure, [member], tactic, level, training, seed_value, started_at, location)


static func simulate_party(adventure: Dictionary, members: Array, tactic: String,
		level: int, training: Array, seed_value: int, started_at: float, location := Locations.MINE,
		floor_data := {}, prestige := 0) -> Dictionary:
	var party := Characters.roster(members)
	if party.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stats_by_member: Array[Dictionary] = []
	var hp: Array[int] = []
	for member: Dictionary in party:
		var sheet := stats(member.build, level, training, member.background, member, prestige)
		stats_by_member.append(sheet)
		hp.append(sheet.hp)
	var max_member_hp := hp.duplicate()
	var wounds: Array = floor_data.get("wounds", [])
	for i in range(mini(hp.size(), wounds.size())):
		hp[i] = 0 if wounds[i] == null else maxi(0, hp[i] - int(wounds[i]))
	var site := Locations.get_location(location)
	if floor_data.is_empty() and site.has("number") and site.number > 10:
		floor_data = Campaign.floor_for(site)
	if floor_data.has("region"):
		return _explore(floor_data, party, stats_by_member, hp, max_member_hp, tactic, level, seed_value, started_at, location, rng)
	var front := _best_member(stats_by_member, hp, "armor")
	var quiet_trial: String = adventure.quiet_trial
	var skill: String = {"lock": "thievery", "disarm": "thievery", "sneak": "stealth", "ledge": "acrobatics"}[quiet_trial]
	var scout := _best_member(stats_by_member, hp, skill, quiet_trial == "lock")
	var setup := Setup.for_seed(location, seed_value)
	var condition: Dictionary = setup.get("condition", {})
	var stops := Setup.rooms(location, setup)
	var enemy: Dictionary = ENEMIES.get(adventure.direct_trial, {}).duplicate()
	var opposition := maxi(0, level - 2)
	if not enemy.is_empty():
		enemy.name = enemy_name(adventure.direct_trial, location)
		enemy.hp = maxi(1, int(enemy.hp) + int(condition.get("enemy_hp", 0))) + (party.size() - 1) * 6
		enemy.armor += opposition
		enemy.strike += opposition
		enemy.hp += opposition * (2 + party.size())
		enemy.bonus += party.size() - 1 + opposition
		stops.direct += Setup.HERO_FIGHT_OFFSET
	var events: Array[Dictionary] = []
	var opening := "Gruppa drar ut. " if party.size() > 1 else "Ekspedisjonen starter. "
	opening += String(adventure.brief)
	if not condition.is_empty():
		opening += " " + String(condition.text)
	_add(events, "entrance", opening, hp, 0)
	_add(events, "crossing", "Eventyreren finner to mulige ruter.", hp, 3, location, stops)

	var reduction := _recon(events, rng, stats_by_member, hp, party, location, level)
	var quiet_dc := int(condition.get("quiet_dc", 15)) + opposition - reduction
	var direct_dc := int(condition.get("direct_dc", 15)) + opposition - reduction
	var use_quiet := tactic == "careful" and scout >= 0
	var passage_open := false
	if use_quiet:
		_add(events, "quiet", "Forsiktig taktikk · " + adventure.quiet_intro, hp, 3, location, stops)
		if quiet_trial == "lock":
			passage_open = _pick_lock(events, rng, stats_by_member[scout].thievery, hp,
				quiet_dc, scout, party, stats_by_member[scout].lock_progress)
		else:
			var attempt := Rules.check(rng, stats_by_member[scout][skill], quiet_dc)
			passage_open = attempt.degree >= Rules.Degree.SUCCESS
			_add(events, "quiet", "%s · %s" % [_member_action(party, scout, Characters.SKILLS[skill].title), attempt.log], hp)
			events.back().actor = scout
			events.back().skill = skill
			events.back().cue = "skill"
			events.back().skill_success = passage_open
			if not passage_open and quiet_trial != "sneak":
				_terrain_save(events, rng, stats_by_member[scout], hp, scout, party, "quiet", "reflex", quiet_dc, attempt.degree)
		if not passage_open:
			_add(events, "crossing", "Den stille ruta er sperret. Ekspedisjonen går tilbake til veiskillet.", hp, 3, location, stops)

	if not passage_open:
		var reason := "Dristig taktikk"
		if use_quiet:
			reason = "Omvei"
		elif tactic == "careful":
			reason = "Risten krever låstrening og dirker"
		_add(events, "direct", reason + " · " + adventure.direct_intro, hp, 3, location, stops)
		if not enemy.is_empty():
			if adventure.direct_trial in ["guard", "bandit"]:
				passage_open = _negotiate(events, rng, stats_by_member, hp, party, direct_dc)
			if not passage_open:
				passage_open = _fight(events, rng, stats_by_member, enemy, hp, max_member_hp, party,
					adventure.direct_trial in ["guard", "bandit"], direct_dc)
		else:
			var worker := _best_member(stats_by_member, hp, "athletics")
			if worker >= 0:
				var clear := Rules.check(rng, stats_by_member[worker].athletics, direct_dc)
				passage_open = clear.degree >= Rules.Degree.SUCCESS
				_add(events, "direct", _member_action(party, worker, "Atletikk") + " · " + clear.log, hp)
				events.back().actor = worker
				events.back().skill = "athletics"
				events.back().cue = "skill"
				events.back().skill_success = passage_open
				if not passage_open:
					_terrain_save(events, rng, stats_by_member[worker], hp, worker, party, "direct", "fortitude", direct_dc, clear.degree)

	var xp := 1
	var gold := 3
	if passage_open:
		xp = _victory_xp(12, level)
		var return_route: String = events.back().room
		gold = 11 if return_route == "direct" else 7
		_add(events, "goal", adventure.ending, hp, 3, location, stops)
		var bonus: Dictionary = Setup.BONUSES.get(setup.get("bonus", {}).get("id", ""), {})
		_add(events, "goal", bonus.get("text", ""), hp, 2)
		if not bonus.is_empty():
			events.back().bonus = setup.bonus.id
			xp += int(bonus.xp)
			gold += int(bonus.gold)
		_add(events, return_route, "Eventyreren følger den kjente ruten tilbake.", hp, 3, location, stops)
	else:
		_add(events, "direct", "Eventyreren må trekke seg tilbake.", hp, 1)
	_add(events, "crossing", "", hp, 3, location, stops)
	var summary := "Oppdrag fullført." if passage_open else "Ekspedisjonen avbrytes. Delvis belønning."
	_add(events, "entrance", "%s +%d XP og +%d gull." % [summary, xp, gold], hp, 3, location, stops)
	return {
		"title": adventure.title, "location": location, "started_at": started_at, "seed": seed_value,
		"party": party, "level": level, "front": front, "scout": scout, "member_hp": max_member_hp,
		"max_hp": _total_hp(max_member_hp), "events": events, "duration": events.back().at,
		"setup": setup, "enemy_hp": enemy.get("hp", -1),
		"direct_trial": adventure.direct_trial,
		"quiet_trial": adventure.quiet_trial,
		"xp": xp, "gold": gold, "success": passage_open,
	}


static func enemy_name(trial: String, location: String) -> String:
	if trial == "guard" and location != Locations.MINE:
		return "Tårnvakt"
	if trial == "cave_rat" and location == "rodholt":
		return "Kjemperotte"
	return ENEMIES.get(trial, {}).get("name", "")


static func resolve(profile: Dictionary, now: float) -> bool:
	var run: Dictionary = profile.run
	if run.is_empty() or run.get("rest", false) or now < float(run.started_at) + float(run.duration):
		return false
	var before := level_for(profile.xp)
	profile.xp += int(run.xp)
	profile.gold += int(run.gold)
	var after := level_for(profile.xp)
	if after > before:
		run.level_gained = after
		var events: Array = run.get("events", [])
		if not events.is_empty():
			events.back().text += " Nivå %d nådd. Nye valg er åpne i figurverkstedet." % after
	if run.get("success", false) and not run.has("dungeon_id") and run.get("location", Locations.MINE) != Locations.MINE:
		if not profile.has("cleared"):
			profile.cleared = {}
		profile.cleared[run.location] = true
	profile.last_run = run
	profile.run = {}
	return true


static func _add(events: Array[Dictionary], room: String, message: String,
		hp: Array[int], delay := 3, location := Locations.MINE, stops := {}) -> void:
	var at := 0
	if not events.is_empty():
		var previous: Dictionary = events.back()
		if previous.room != room:
			delay = MineLayout.travel_seconds(previous.room, room, location, stops) + int(previous.has("cue"))
		at = int(previous.at) + delay
	var current := hp.duplicate()
	for i in range(current.size()):
		current[i] = maxi(0, current[i])
	events.append({"at": at, "room": room, "text": message, "hp": _total_hp(current), "party_hp": current})


static func _total_hp(hp: Array[int]) -> int:
	var sum := 0
	for value in hp:
		sum += maxi(0, value)
	return sum


static func _best_member(sheets: Array[Dictionary], hp: Array[int], stat: String, keys := false) -> int:
	var best := -1
	for i in range(sheets.size()):
		if hp[i] > 0 and (not keys or sheets[i].can_pick_locks):
			if stat == "armor" and best >= 0 and Mastery.priority(sheets[i]) != Mastery.priority(sheets[best]):
				if Mastery.priority(sheets[i]) > Mastery.priority(sheets[best]):
					best = i
				continue
			if best < 0 or sheets[i][stat] > sheets[best][stat]:
				best = i
	return best


static func _member_action(party: Array, index: int, action: String) -> String:
	return "%s · %s" % [party[index].name, action] if party.size() > 1 else action


static func _recon(events: Array[Dictionary], rng: RandomNumberGenerator, sheets: Array[Dictionary], hp: Array[int],
		party: Array, location: String, level: int) -> int:
	var kind: String = Locations.get_location(location).get("kind", "cave")
	var skills: Array = {"forest":["survival", "perception"], "house":["crafting", "perception"],
		"cave":["arcana", "crafting", "perception"]}.get(kind, ["perception"])
	var scout := -1
	var selected: String = skills[0]
	for skill: String in skills:
		for actor in range(sheets.size()):
			if hp[actor] > 0 and sheets[actor].skill_ranks[skill] > 0 and (scout < 0 or sheets[actor][skill] > sheets[scout][selected]):
				scout = actor
				selected = skill
	if scout < 0:
		return 0
	var result := Rules.check(rng, sheets[scout][selected], 14 + mini(level - 1, Options.LAST_LEVEL - 1))
	var reduction := 0
	if result.degree >= Rules.Degree.SUCCESS:
		reduction = 1 + int(result.degree == Rules.Degree.CRITICAL_SUCCESS) + int(sheets[scout].scout_edge)
	var action := _member_action(party, scout, "Speiding med " + String(Characters.SKILLS[selected].title).to_lower())
	_add(events, "crossing", "%s · %s%s" % [action, result.log,
		" · ruteprøver −%d i vanskelighet" % reduction if reduction else ""], hp, 2)
	events.back().actor = scout
	events.back().skill = selected
	events.back().skill_success = reduction > 0
	events.back().cue = "skill"
	return reduction


static func _negotiate(events: Array[Dictionary], rng: RandomNumberGenerator, sheets: Array[Dictionary],
		hp: Array[int], party: Array, dc: int) -> bool:
	var speaker := -1
	for actor in range(sheets.size()):
		if hp[actor] > 0 and sheets[actor].parley and (speaker < 0 or sheets[actor].diplomacy > sheets[speaker].diplomacy):
			speaker = actor
	if speaker < 0:
		return false
	var attempt := Rules.check(rng, sheets[speaker].diplomacy, dc)
	var accepted: bool = attempt.degree >= Rules.Degree.SUCCESS
	_add(events, "direct", "%s · %s · %s" % [_member_action(party, speaker, "Forhandling"), attempt.log,
		"Trygg passasje" if accepted else "Vakta nekter"], hp, 2)
	events.back().actor = speaker
	events.back().skill = "diplomacy"
	events.back().cue = "skill"
	events.back().skill_success = accepted
	return accepted


static func _terrain_save(events: Array[Dictionary], rng: RandomNumberGenerator, sheet: Dictionary,
		hp: Array[int], actor: int, party: Array, room: String, save: String, dc: int, failure: int) -> void:
	var damage := 4 if failure == Rules.Degree.CRITICAL_FAILURE else 2
	var attempt := Rules.check(rng, sheet[save], dc)
	if attempt.degree >= Rules.Degree.SUCCESS:
		damage = 0
	hp[actor] = maxi(0,hp[actor] - damage)
	var action := _member_action(party, actor, "Refleks" if save == "reflex" else "Standhaftighet")
	_add(events, room, "%s · %s · %d skade" % [action, attempt.log, damage], hp, 2)
	events.back().actor = actor


static func _boss_hazard(events: Array[Dictionary], rng: RandomNumberGenerator, sheets: Array[Dictionary],
		hp: Array[int], party: Array, floor_data: Dictionary, dc: int, level: int) -> void:
	for i in range(party.size()):
		if hp[i] <= 0:
			continue
		var check := Rules.check(rng, sheets[i][floor_data.save], dc)
		var damage := 2 + floori(level / 2.0)
		match check.degree:
			Rules.Degree.CRITICAL_SUCCESS: damage = 0
			Rules.Degree.SUCCESS: damage = floori(damage / 2.0)
			Rules.Degree.CRITICAL_FAILURE: damage *= 2
		hp[i] = maxi(0, hp[i] - damage)
		_add(events, "direct", "%s · %s mot %s · %s · %d skade" % [party[i].name,
			floor_data.save_title, String(floor_data.hazard).to_lower(), check.log, damage], hp, 1)
		events.back().actor = i
		events.back().damage = damage
		events.back().cue = "hazard"
		events.back().special = {"reflex":"fire","fortitude":"poison","will":"death"}[floor_data.save]
		events.back().boss_save = check.degree >= Rules.Degree.SUCCESS


static func _pick_lock(events: Array[Dictionary], rng: RandomNumberGenerator,
		modifier: int, hp: Array[int], dc: int, actor: int, party: Array, progress_bonus: int, required := 2, room := "quiet") -> bool:
	var progress := 0
	for attempt in range(3):
		var result := Rules.check(rng, modifier, dc)
		if result.degree >= Rules.Degree.SUCCESS:
			progress += 1 + int(result.degree == Rules.Degree.CRITICAL_SUCCESS) + progress_bonus
		_add(events, room, "%s %d/%d · %s" % [_member_action(party, actor, "Dirking"), mini(required, progress), required, result.log], hp)
		events.back().actor = actor
		events.back().skill = "thievery"
		events.back().cue = "skill"
		events.back().skill_success = result.degree >= Rules.Degree.SUCCESS
		if progress >= required:
			return true
		if result.degree == Rules.Degree.CRITICAL_FAILURE:
			return false
	return false


static func _fight(events: Array[Dictionary], rng: RandomNumberGenerator, sheets: Array[Dictionary],
		enemy: Dictionary, hp: Array[int], maximum: Array[int], party: Array, hostile: bool, dc: int, allies := [], boss := false, stage := 1, camp := {}) -> bool:
	var start := events.size()
	Resonance.initialize(camp,sheets)
	if camp.has("resonance") and not events.is_empty():
		events.back().resonance = camp.resonance
	var won := _resolve_fight(events, rng, sheets, enemy, hp, maximum, party, hostile, dc, allies, boss, stage, camp)
	# The final event stays on screen while the party travels or retreats.
	if events.size() > start:
		events.back().erase("party_effects")
		# A cub occupies the ranger slot before the first action. A later
		# release strengthens that same wolf, even if other summons coexist.
		for owner in sheets.size():
			if sheets[owner].powers.has("cub"):
				var initial: Array = events[start].get("summoned",[])
				initial.push_front({"owner":owner,"key":"ranger","role":"wolf","cub":true})
				events[start].summoned = initial
		for i in range(start,events.size()):
			if events[i].has("summoned"):
				events.back().dismiss_companions = true
				break
	return won


# Save the live bonuses after each action. Playback can jump to any event
# without reconstructing combat from the log or relying on the original front.
static func effect_title(id: String, path := "") -> String:
	if id.begins_with("engraving_"):
		return Loot.ENGRAVINGS.get(id.trim_prefix("engraving_"),{}).get("title","")
	if id.begins_with("set_"):
		return Loot.SETS[id.trim_prefix("set_")].title
	if id.begins_with("prestige_"):
		return Prestige.title(id)
	return Options.TALENTS.get(id,Options.PATHS.get(path,{})).get("title","")


static func _log_hit(event: Dictionary, combat: Dictionary) -> void:
	if event.get("cue") == "hero_attack":
		if event.get("wet_bonus",0) > 0:
			event.text += " · Våt #%d +%d" % [event.soaked_by+1,event.wet_bonus]
		if event.has("actor") and combat.has("threat"):
			combat.threat[event.actor] = int(combat.threat.get(event.actor,0)) + event.get("damage",0)
		if event.has("element"):
			event.text += " · " + Field.ELEMENTS[event.element] + (" · Immun" if event.has("immune") else (" · Motstand" if event.resisted else " · Svakhet"))
		elif event.get("damage_type","physical") != "physical":
			event.text += " · " + Field.ELEMENTS[event.damage_type]
		Field.advance_phase(combat,event)


static func _companion(combat: Dictionary, slot: Variant) -> Dictionary:
	return {"owner":combat.owners.get(slot,slot),"key":combat.summons.get(slot,"ranger"),
		"role":combat.friend_roles.get(slot,"wolf")}


static func _party_effects(event: Dictionary, combat: Dictionary, sheets: Array[Dictionary], hp: Array[int]) -> void:
	_log_hit(event,combat)
	if event.has("discipline") or event.get("move","").begins_with("ascend_"):
		var id: String = event.get("move","").trim_prefix("ascend_")
		var key: String = event.get("discipline", Prestige.Ascended.LEGACY.get(id,id))
		for slot in combat.get("summons",{}):
			if combat.summons[slot] == key and combat.owners[slot] == event.actor:
				event.summoned = [_companion(combat,slot)]
				break
	if combat.has("charged_turn") and event.has("actor") and not event.has("discipline") and not event.has("charge_spent"):
		Discipline.gain(combat,event.actor,event,hp)
	Resonance.log_change(combat,event)
	if event.has("gifts"):
		var source: Dictionary = sheets[event.actor]
		var names := PackedStringArray()
		for id in event.gifts:
			names.append(effect_title(id,source.path))
		event.text += " · " + ", ".join(names)
	var effects := {}
	if combat.ward > 0:
		effects.ward = combat.ward
		effects.front = _best_member(sheets, hp, "armor")
	if combat.opening > 0:
		effects.opening = combat.opening
	if combat.shaken >= 0:
		effects.shaken = combat.shaken
	if not effects.is_empty():
		event.party_effects = effects


# One counter per rule and reason, shared by every room on this floor.
static func _skip(sheet: Dictionary, number: int, reason: String) -> void:
	if sheet.has("trace") and reason != "priority":
		sheet.trace.append(Tactics.Orders.SKIPS[reason])
	if not sheet.has("audit"):
		return
	if not sheet.audit.has(number):
		sheet.audit[number] = {}
	var counts: Dictionary = sheet.audit[number]
	counts[reason] = int(counts.get(reason,0)) + 1


# A matching rule reserves the turn only if the actor can perform the action.
# Without a usable rule the original automatic treatment, rune and move order applies.
static func _decision(rules: Array, sheet: Dictionary, hp: Array[int], maximum: Array[int],
		spent: Array, can_treat: bool, boss: bool, stage: int, context: Dictionary) -> Dictionary:
	var front: int = context.front
	sheet.trace = context.get("trace",PackedStringArray())
	context.supply = sheet.get("supply",0)
	for i in range(rules.size()):
		var rule: Dictionary = rules[i]
		if context.has("trace"):
			context.trace.append("#%d" % (i+1))
		if rule.has("posture") and rule.posture != context.combat.posture:
			_skip(sheet,i+1,"posture")
			continue
		var matched := Tactics.matched_condition(rule, boss, stage, hp, maximum, front, context)
		if matched.is_empty():
			var wrong_scope: bool = rule.scope != "any" and (rule.scope == "boss") != boss
			_skip(sheet,i+1,"scope" if wrong_scope else "condition")
			continue
		var budget: Dictionary = {}
		var counter := ""
		if rule.has("budget"):
			match rule.budget:
				"fight": budget = context.combat.budgets
				"floor": budget = context.combat.camp.floor_budget
				"attempt": budget = context.combat.camp.budgets
			counter = "%d/%d" % [context.actor,i]
			if context.has("profile"):
				counter += "/"+context.profile
			if budget.get(counter,0) >= rule.uses:
				_skip(sheet,i+1,"budget")
				continue
		var prepared: Array = sheet.spells
		var action: String = rule.action
		if action.begins_with("ascend_") and not Prestige.Ascended.ready(context.combat,context.actor,action.trim_prefix("ascend_"),hp):
			_skip(sheet,i+1,"missing")
			continue
		if (action in Status.HEALS or action == "smite") and sheet.charge < 2:
			_skip(sheet,i+1,"charge")
			continue
		if Status.ORDERS.has(action) and not Status.eligible(context.combat,context.actor,action,hp):
			_skip(sheet,i+1,"control")
			continue
		if context.combat.get("ailments",{}).get(context.actor,{}).has("silence") and (Options.SPELLS.has(action) or action in ["attack","heal","ward"]):
			_skip(sheet,i+1,"control")
			continue
		if action in ["release","hybrid"] and not Discipline.ready(context.combat,context.actor,action):
			_skip(sheet,i+1,"charge")
			continue
		if action == "bind" and (boss or context.combat.bound.has(context.combat.target) or context.combat.bind_used.has(context.actor)):
			_skip(sheet,i+1,"control")
			continue
		if action == "cleanse" and not context.combat.get("ailments",{}).keys().any(func(i): return hp[i] > 0 and context.combat.ailments[i].keys().any(func(k): return k not in ["resolve","focus"])) and not context.combat.get("burning",false) and context.combat.get("poison",0) <= 0:
			_skip(sheet,i+1,"control")
			continue
		if Tactics.CLASS_EFFECTS.has(action):
			if not Tactics.CLASS_ACTIONS.get(sheet.get("specialty"),[]).has(action):
				_skip(sheet,i+1,"missing")
				continue
			if sheet.supply <= 0:
				_skip(sheet,i+1,"supply")
				continue
		if action == "channel" and (not context.combat.get("camp",{}).has("resonance") or Resonance.available(context.combat) == Resonance.CAP):
			_skip(sheet,i+1,"channel")
			continue
		if action == "breach" and (not sheet.powers.has("breach") or sheet.breaches <= 0 or (not context.combat.get("fortified",false) and context.combat.get("exposed",0) > 0)):
			_skip(sheet,i+1,"breach")
			continue
		if Options.SPELLS.has(action):
			if not prepared.has(action):
				_skip(sheet,i+1,"missing")
				continue
			if spent.has(action):
				_skip(sheet,i+1,"spent")
				continue
			if Options.SPELLS[action].get("cost",0) > Resonance.available(context.combat):
				_skip(sheet,i+1,"resonance")
				continue
			if not boss and Options.SPELLS[action].get("cost",0) > 0 and Resonance.available(context.combat) - Options.SPELLS[action].cost < sheet.get("reserve",0):
				_skip(sheet,i+1,"reserve")
				continue
			prepared = [action]
			action = Options.SPELLS[action].kind
		var choice := {"number":i + 1, "action":action, "rune":"", "patient":-1}
		if action in Status.HEALS:
			choice.patient = Status.patient(context.combat,action,hp)
			if action != "mass_heal" and rule.get("patient","") != "":
				choice.patient = Field.patient(rule.patient,hp,maximum,front,context.actor,action != "rescue")
				if choice.patient < 0 or (hp[choice.patient] <= 0) != (action == "rescue"):
					_skip(sheet,i+1,"patient")
					continue
		if action in ["heal", "treat", "elixir", "rest_song"]:
			match matched:
				"front","front_below": choice.patient = front
				"self": choice.patient = context.actor
				"ally": choice.patient = Tactics.lowest(hp, maximum)
				_:
					var patient := Field.patient(matched if matched in Tactics.MEMBERS else sheet.get("patient",""),hp,maximum,front,context.actor)
					choice.patient = patient if patient >= 0 or matched in Tactics.MEMBERS else _treatment_target(hp,maximum)
			if rule.has("patient") and rule.patient != "":
				choice.patient = Field.patient(rule.patient,hp,maximum,front,context.actor)
			if choice.patient < 0 or maximum[choice.patient] - maxi(0, hp[choice.patient]) < 3:
				_skip(sheet,i+1,"patient")
				continue
		if action == "treat" and not can_treat:
			_skip(sheet,i+1,"treat")
			continue
		if action in ["heal","ward","attack"]:
			choice.rune = _choose_rune(prepared, spent, hp, maximum, context.combat.ward,
				action, sheet.ward, sheet.rune_rank, true, context.combat, sheet.spell_ranks,0 if boss else sheet.get("reserve",0))
			if choice.rune.is_empty():
				_skip(sheet,i+1,"rune")
				continue
		if rule.has("budget"):
			budget[counter] = int(budget.get(counter,0)) + 1
		if sheet.has("audit"):
			for later in range(i+1,rules.size()):
				_skip(sheet,later+1,"priority")
		if context.has("trace"):
			var energy := 2 if action in ["release","hybrid","smite"] or action in Status.HEALS else 0
			context.trace.append("−%d kraft · −%d resonans" % [energy,Options.SPELLS.get(choice.rune,{}).get("cost",0)])
		return choice
	if not rules.is_empty() and sheet.has("audit"):
		sheet.audit[0] = int(sheet.audit.get(0,0)) + 1
	return {}


static func _mark_rule(event: Dictionary, choice: Dictionary) -> void:
	event.rule = choice.number
	event.text = "Regel %d · " % choice.number + event.text


# Every extra hit goes through one terminal path. It never triggers another hit.
static func _extra(events: Array[Dictionary], combat: Dictionary, actor: int, hp: Array[int],
		party: Array, amount: int, title: String, kind := "physical") -> void:
	if combat.remaining <= 0:
		return
	var outcome := {}
	amount = Status.hit(combat.foes[combat.target],kind,amount,outcome,combat.remaining)
	var dealt := mini(combat.remaining, _ward_hit(combat, amount, outcome))
	combat.remaining -= dealt
	_add(events, "direct", "%s · %s · %d skade" % [party[actor].name, title, dealt], hp, 1)
	events.back().merge({"actor":actor, "foe":combat.target, "cue":"hero_attack", "damage":dealt,
		"enemy_hp":combat.remaining, "extra":title})
	events.back().merge(outcome)
	_log_hit(events.back(),combat)


static func _next_foe(state: Dictionary, killer: int) -> bool:
	if state.remaining > 0:
		return false
	for owner in state.get("friend_roles",{}):
		if state.friend_roles[owner] == "shade":
			state.companions[owner] += 4
	for i in range(state.sheets.size()):
		var sheet: Dictionary = state.sheets[i]
		if sheet.powers.has("relay") and i == killer:
			sheet.precision = 3
		elif not sheet.powers.has("carry") or state.count > 1:
			sheet.precision = 0
	if state.has("order_event") and state.foes[state.target].has("command") and not state.order_event.has("order_stopped"):
		state.order_event.order_stopped = true
		state.warning = false
	state.count -= 1
	if state.count == 0:
		return true
	Field.switch_to(state,Field.choose(state,"",killer))
	return false


static func _reaction(events: Array[Dictionary], state: Dictionary, actor: int, key: String,
		hp: Array[int], party: Array) -> bool:
	var sheet: Dictionary = state.sheets[actor]
	if hp[actor] <= 0 or not sheet.powers.has(key):
		return false
	var rules: Array = party[actor].get("reactions", [])
	var decision := "used"
	var index := 0
	if int(state.reacted.get(actor,0)) >= (2 if sheet.powers.has("extra_reaction") else 1):
		decision = "spent"
	elif not rules.is_empty():
		decision = "held"
		for i in range(rules.size()):
			var rule: Dictionary = rules[i]
			if rule.action not in [key, "hold"]:
				continue
			if not Tactics.matches(rule, state.boss, state.stage, hp, state.maximum, state.front, {"actor":actor,"combat":state,"round":state.round}):
				continue
			decision = "held" if rule.action == "hold" else "used"
			index = i + 1
			break
	if decision == "used" and key == "interrupt" and state.opening <= 0 and not state.get("reserved",false):
		decision = "empty"
	var reason: String = {"held":"Spart", "spent":"Allerede brukt", "empty":"Mangler åpning", "used":"Brukt"}[decision]
	var line := "%s · %s · %s" % [party[actor].name, Tactics.REACTIONS[key], reason]
	if index:
		line += " · Regel %d" % index
	_add(events, "direct", line, hp, 0)
	events.back().merge({"actor":actor,"reaction":key,"decision":decision,"reaction_rule":index})
	if decision != "used":
		return false
	if sheet.powers.has("relay_charge") and not sheet.used_gifts.has("relay_charge") and state.get("camp",{}).has("resonance"):
		sheet.used_gifts.relay_charge = true
		Resonance.gain(state,events.back(),1)
		Resonance.log_change(state,events.back())
	state.reacted[actor] = int(state.reacted.get(actor,0)) + 1
	return true


static func _decay(events: Array[Dictionary], state: Dictionary, hp: Array[int], party: Array, drain := false) -> void:
	for i in range(hp.size()):
		if hp[i] <= 0:
			continue
		var raw := ceili(state.maximum[i] * (.15 if drain else .10))
		var blocked := mini(raw,state.sheets[i].barrier)
		state.sheets[i].barrier -= blocked
		var damage := mini(hp[i],raw - blocked)
		hp[i] -= damage
		_add(events,"direct","%s · %s · %d skade" % [party[i].name,"Sjeletyv" if drain else "Tæring",damage],hp,1)
		events.back().merge({"cue":"hazard","target":i,"actor":i,"damage":damage,"blocked":blocked})
		if damage and state.get("ailments",{}).get(i,{}).erase("focus"):
			events.back().text += " · Konsentrasjon brutt · −6 skade"
		if not drain:
			events.back().curse = "decay"


static func _orders(events: Array[Dictionary], state: Dictionary, hp: Array[int], party: Array) -> void:
	var order: Dictionary = state.order_event
	if order.has("order_stopped") or state.round != (1 if order.command == "oracle" else 0):
		return
	var foes: Array = state.get("foes",[])
	var cmd_idx := foes.find_custom(func(foe): return foe.get("command") == order.command)
	var commander: Dictionary = state if cmd_idx < 0 or cmd_idx == state.target else state.targets[cmd_idx]
	match order.command:
		"banner":
			order.order_stopped = commander.exposed > 0
			state.rally = not order.order_stopped
		"drain":
			order.order_stopped = commander.chill > 0 or state.ward > 0
			if not order.order_stopped:
				_decay(events,state,hp,party,true)
		"oracle":
			if cmd_idx >= 0 and foes[cmd_idx].get("status",{}).has("silence"):
				state.warning = false
			order.order_stopped = not _warning(events,state,hp,party,commander.exposed)
	var result := "Ordre avverget" if order.order_stopped else "Ordre utført"
	_add(events,"direct",Bestiary.COMMANDS[order.command][0] + " · " + result,hp,0)


static func _warning(events: Array[Dictionary], state: Dictionary, hp: Array[int], party: Array, exposed := -1) -> bool:
	if not state.warning or state.round != 1:
		return false
	for i in range(party.size()):
		if _reaction(events, state, i, "interrupt", hp, party):
			if not state.get("reserved",false):
				state.opening -= 1
			state.warning = false
			return false
	var ward: int = state.ward
	if exposed < 0:
		exposed = state.exposed
	for i in range(party.size()):
		if hp[i] <= 0:
			continue
		var raw: int = maxi(1, floori(state.maximum[i] * (0.28 if exposed else 0.52)) - 3 * ward)
		var blocked: int = mini(raw, state.sheets[i].barrier)
		state.sheets[i].barrier -= blocked
		hp[i] = maxi(0, hp[i] - raw + blocked)
		_add(events, "direct", "%s · Sjokkbølge · %d skade" % [party[i].name, raw - blocked], hp, 1)
		events.back().merge({"cue":"hazard", "target":i, "actor":i, "damage":raw-blocked, "blocked":blocked})
		events.back().special = "shock"
		if raw > blocked and state.get("ailments",{}).get(i,{}).erase("focus"):
			events.back().text += " · Konsentrasjon brutt · −6 skade"
	state.warning = false
	state.ward = 0
	return true


static func _breach(events: Array[Dictionary], state: Dictionary, hp: Array[int], party: Array,
		actor: int, choice: Dictionary) -> void:
	var sheet: Dictionary = state.sheets[actor]
	sheet.breaches -= 1
	var ward_broken: bool = state.get("fortified",false)
	state.fortified = false
	state.breached = true
	state.exposed = 6 if sheet.powers.has("fracture") else 3
	state.sweep = sheet.powers.has("sweep")
	if state.sweep:
		for target in state.targets:
			target.exposed = maxi(3,target.exposed)
	state.opening = maxi(state.opening,2)
	if state.warning and sheet.powers.has("interrupt"):
		state.reserved = true
		state.opening -= 1
	if sheet.powers.has("aftershock"):
		state.camp.shock = true
	_add(events, "direct", _member_action(party, actor, "Vern brutt · Målet er sårbart"), hp, 2)
	events.back().merge({"actor":actor,"cue":"open","move":"breach","foe":state.target,"breach":true})
	if ward_broken:
		events.back().ward_broken = true
	if sheet.get("prestige",{}).get("pathmaker",0) >= 2:
		events.back().pathmaker = true
	if not choice.is_empty():
		_mark_rule(events.back(), choice)
	_party_effects(events.back(), state, state.sheets, hp)
	if state.boss and sheet.powers.has("siege_call"):
		for i in range(party.size()):
			if i != actor and hp[i] > 0:
				_extra(events, state, i, hp, party, state.sheets[i].damage_die + 4, "Samlet storm", Field.element(state.sheets[i],""))


static func _triggers(state: Dictionary, full: bool, second: bool, spell: bool, heavy: bool) -> Array:
	var tags := ["full" if full else "wound"]
	if second: tags.append("repeat")
	if spell: tags.append("spell")
	if heavy: tags.append("heavy")
	if state.get("mark",0) > 0: tags.append("mark")
	if state.opening > 0: tags.append("open")
	if state.get("chill",0) > 0 or state.get("exposed",0) > 0: tags.append("weak")
	return tags


static func _technique(sheet: Dictionary, state: Dictionary, actor: int, tags: Array, hp: Array) -> String:
	var used: Dictionary = state.get("used",{})
	if not sheet.technique.is_empty() and not used.has(actor) and _ready_technique(sheet.timing,state,actor,tags,hp):
		return sheet.technique
	if not sheet.secondary_technique.is_empty() and not used.has(-1 - actor) and _ready_technique(sheet.secondary_timing,state,actor,tags,hp):
		return sheet.secondary_technique
	return ""


static func _ready_technique(timing: String, state: Dictionary, actor: int, tags: Array, hp: Array) -> bool:
	match timing:
		"hit": return true
		"mark": return tags.has("mark") and state.marker != actor
		"late": return state.round > 0
		"ally":
			for i in range(hp.size()):
				if i != actor and hp[i] * 2 <= state.maximum[i]:
					return true
			return false
	return tags.has(timing)


static func _ward_hit(state: Dictionary, damage: int, outcome: Dictionary) -> int:
	return Status.ward_hit(state, damage, outcome)


static func _armor(state: Dictionary, enemy: Dictionary) -> int:
	var shell := 2 if state.get("trial") == "citadel" and Field.active(state,"shell",state.target) >= 0 else 0
	return enemy.armor + shell + (5 if state.get("fortified", false) else 0) - state.get("exposed", 0)


# Spend one attack before rolling the remaining strike. Supplies stay on the
# stage sheet, so a rule can deliberately reserve the last dose for the boss.
static func _specialty(events: Array[Dictionary], state: Dictionary, hp: Array[int], party: Array,
		actor: int, choice: Dictionary) -> bool:
	var sheet: Dictionary = state.sheets[actor]
	if sheet.get("supply",0) <= 0:
		return false
	var action: String = choice.get("action","")
	var target: int = choice.get("patient",-1)
	if choice.is_empty() and sheet.move.is_empty():
		var options: Array = Tactics.CLASS_ACTIONS[sheet.specialty]
		target = Field.patient(sheet.get("patient",""),hp,state.maximum,state.front,actor)
		if target < 0:
			target = Tactics.lowest(hp,state.maximum)
		if hp[target] * 2 <= state.maximum[target]:
			action = options[1]
		elif state.round == 0:
			action = options[0]
	if not Tactics.CLASS_ACTIONS[sheet.specialty].has(action):
		return false
	var before := hp.duplicate()
	var power: int = sheet.potency
	var details := ""
	var cue := "open"
	match action:
		"march":
			var extra := 2 if sheet.path == "chorus" else 0
			state.opening = maxi(state.opening,2 + int(extra > 0))
			state.chorus = power + extra
			state.singer = actor
			details = "+%d skade til neste allierte · %d åpninger" % [state.chorus,state.opening]
		"rest_song":
			cue = "treatment"
			Mastery.restore(hp,state.maximum,power,true)
			if sheet.path == "lullaby":
				state.ward = maxi(state.ward,3)
			details = "+%d HP til alle sårede" % power
		"acid":
			state.exposed = maxi(state.exposed,5 if sheet.path == "solvent" else 3)
			state.bleed[actor] = state.bleed.get(actor,0) + power
			details = "−%d forsvar · %d skade ved rundeslutt" % [state.exposed,power]
		"elixir":
			cue = "treatment"
			var amount := mini(state.maximum[target] - maxi(hp[target],0),power * 2)
			hp[target] = maxi(hp[target],0) + amount
			if sheet.path == "tonic":
				state.sheets[target].barrier += 6
			details = "%s · +%d HP" % [party[target].name,amount]
	sheet.supply -= 1
	var title: String = Tactics.ACTIONS[action] + " · " + details + " · %d igjen" % sheet.supply
	_add(events,"direct",_member_action(party,actor,title),hp,1)
	var event: Dictionary = events.back()
	event.merge({"actor":actor,"foe":state.target,"move":action,"cue":cue,"supply":sheet.supply})
	if cue == "treatment":
		event.target = target
		event.healed = {}
		for i in range(hp.size()):
			if hp[i] > maxi(0,before[i]):
				event.healed[i] = hp[i] - maxi(0,before[i])
	elif action == "acid":
		event.exposed = state.exposed
	if sheet.path == "echoist" and not sheet.used_gifts.has("song_echo"):
		sheet.used_gifts.song_echo = true
		Resonance.gain(state,event,1)
	if not choice.is_empty():
		_mark_rule(event,choice)
	_party_effects(event,state,state.sheets,hp)
	return true


static func _resolve_fight(events: Array[Dictionary], rng: RandomNumberGenerator, sheets: Array[Dictionary],
		initial: Dictionary, hp: Array[int], maximum: Array[int], party: Array, hostile: bool, dc: int, allies: Array,
		boss: bool, stage: int, camp: Dictionary) -> bool:
	var used_treatment := {}
	var spent_runes := {}
	var used_signature := {}
	var trial: String = camp.get("trial","normal")
	var combat := {"opening":camp.get("opening",0), "ward":0, "chill":0, "shaken":-1, "used":{},
		"foes":[initial] + allies, "target":0, "remaining":initial.hp, "sheets":sheets, "maximum":maximum,
		"stage":stage, "trial":trial, "camp":camp, "boss":boss, "warning":boss and trial == "siege",
		"fortified":trial == "siege" and not camp.has("shock"), "exposed":3 if camp.has("shock") else 0,
		"spent_runes":spent_runes, "bleed":{}, "reacted":{}, "round":0, "front":-1}
	Field.initialize(combat)
	Discipline.init_fight(combat)
	combat.budgets = {}
	if not camp.has("budgets"):
		camp.budgets = {}
		camp.floor_budget = {}
	camp.erase("opening")
	camp.erase("shock")
	var grove := 0
	for i in range(sheets.size()):
		if hp[i] > 0 and sheets[i].powers.has("grove"):
			grove += 4
	for sheet in sheets:
		sheet.used_gifts = {}
		sheet.school_casts = 0
		sheet.barrier = grove
	if trial == "siege" and combat.fortified:
		_add(events, "direct", "Fienden har vern · +5 forsvar og %d skadevern" % mini(5, ceili(sheets[0].level / 4.0)), hp, 0)
	if trial == "command":
		for foe: Dictionary in combat.foes:
			if not foe.has("command"):
				continue
			var info: Array = Bestiary.COMMANDS[foe.command]
			_add(events,"direct","%s · %s · %s" % [foe.name,info[0],info[1]],hp,1)
			combat.order_event = events.back()
			combat.order_event.command = foe.command
			combat.warning = foe.command == "oracle"
			if combat.warning:
				combat.order_event.warning = true
			break
	elif combat.warning:
		_add(events, "direct", "Varslet fare · Sjokkbølge etter andre runde. Bryt vern eller beskytt gruppa.", hp, 1)
		events.back().warning = true
		events.back().telegraph = "shock"

	var first := _best_member(sheets, hp, "armor")
	if hostile and first >= 0:
		var check := Rules.check(rng, sheets[first].will, dc)
		if check.degree < Rules.Degree.SUCCESS:
			combat.shaken = first
		_add(events, "direct", "%s · %s%s" % [_member_action(party, first, "Vilje mot fiendens press"), check.log,
			" · −1 ved første angrep" if combat.shaken >= 0 else ""], hp, 2)
		events.back().actor = first
		_party_effects(events.back(), combat, sheets, hp)
	var curses: Array = camp.get("curses",[])
	var rounds := 6 if boss and trial != "normal" else (4 if trial in ["siege","citadel"] else 3)
	if curses.has("haste"):
		rounds -= 1
		_add(events,"direct","Tidspress · %d runder" % rounds,hp,0)
	for round_number in range(rounds):
		combat.round = round_number
		for j in range(combat.foes.size()):
			var active: Dictionary = combat.foes[j]
			if Field.life(combat,j) <= 0:
				continue
			var notes := Status.describe(active) if not round_number else Status.timers(active.status)
			if not notes.is_empty():
				_add(events,"direct",active.name+" · "+notes,hp,0)
		for j in range(hp.size()):
			if hp[j] > 0 and not combat.ailments[j].is_empty():
				_add(events,"direct",party[j].name+" · "+Status.timers(combat.ailments[j]),hp,0)
		if boss and camp.get("depth",0) >= 9 and round_number % 2 == 0:
			combat.poison = 2
			_add(events,"direct","Giftbølge · Rens eller bygg skjold før rundeslutt.",hp,1)
			events.back().venom = true
		combat.reacted.clear()
		combat.bound.clear()
		combat.hp = hp
		combat.acted = {}
		combat.drenched = false
		combat.charged_turn = {}
		if trial in Status.RITES and boss:
			var rite: Array = Status.RITES[trial]
			combat.incantation = rite[2]
			combat.intent = rite[3]
			for i in range(hp.size()):
				if hp[i] > 0 and round_number % 2 == 0:
					Status.put(combat.ailments[i],rite[4],-1,2,3)
			_add(events,"direct","Varsel · " + rite[2] + (" · " + Status.NAMES[rite[4]] if round_number % 2 == 0 else "") + " · Bryt konsentrasjon",hp,1)
			events.back().telegraph = rite[3]
		combat.chain.clear()
		combat.taunt = -1
		combat.front = _best_member(sheets, hp, "armor")
		if trial == "duel" and combat.front >= 0:
			for speed in range(2 if boss or stage >= 4 else 1):
				if _best_member(sheets,hp,"armor") < 0:
					return false
				_enemy_turn(events, rng, sheets, combat.foes[combat.target], combat.remaining, hp, party, combat, combat.target)
				if _next_foe(combat, events.back().get("actor",-1)):
					return true
		var front := _best_member(sheets, hp, "armor")
		if front < 0:
			return false
		var order := [front]
		for actor in range(sheets.size()):
			if actor != front and hp[actor] > 0:
				order.append(actor)
		order = Tactics.Orders.sequence(order,party,combat)
		combat.aim_bonus = {}
		if combat.has("first_next"):
			if order.has(combat.first_next):
				order.erase(combat.first_next)
				order.push_front(combat.first_next)
				combat.aim_bonus[combat.first_next] = combat.next_aim
			combat.erase("first_next")
		for turn in range(order.size()):
			if allies.is_empty() and turn > 0 and turn % 2 == 0:
				if _best_member(sheets,hp,"armor") < 0:
					return false
				_enemy_turn(events,rng,sheets,combat.foes[combat.target],combat.remaining,hp,party,combat,combat.target,true)
				if _next_foe(combat,events.back().get("actor",-1)):
					return true
			var actor: int = order[turn]
			if hp[actor] <= 0:
				continue
			combat.front = _best_member(sheets, hp, "armor")
			var profile := Tactics.Orders.profile(party[actor],combat,actor)
			var preferred := Field.choose(combat,profile.get("targeting",""),actor)
			Field.switch_to(combat,preferred)
			var enemy: Dictionary = combat.foes[combat.target]
			var character := sheets[actor]
			var ailments: Dictionary = combat.ailments[actor]
			if ailments.has("stun") or ailments.has("paralyze"):
				_add(events,"direct",_member_action(party,actor,"Mister turen · Kontrollvern"),hp,1)
				continue
			if ailments.has("fear"):
				combat.shaken = actor
			combat.posture = Discipline.posture(combat,hp)
			combat.incoming = _intended_target(combat,sheets,hp)
			var can_treat: bool = character.heal > 0 and int(used_treatment.get(actor, 0)) < character.treatments
			var spent: Array = spent_runes.get(actor, [])
			var choice := {}
			var trace := PackedStringArray()
			if profile.has("rules"):
				var first_attack := ""
				for spell in character.spells:
					if spell not in spent and Options.SPELLS[spell].kind == "attack":
						first_attack = spell
						break
				var context := {"actor":actor,"trace":trace,"damage_type":Field.element(character,first_attack), "front":_best_member(sheets, hp, "armor"), "combat":combat,
					"round":round_number, "count":combat.count, "hp":combat.remaining, "max_hp":enemy.hp}
				if profile.has("reason"):
					context.profile = profile.reason
				choice = _decision(profile.rules, character, hp, maximum, spent, can_treat, boss, stage, context)
			combat.turns[actor] = int(combat.turns.get(actor,0)) + 1
			combat.last_rule[actor] = choice.get("number",0)
			var action: String = choice.get("action", "double" if party[actor].get("strict",false) else "")
			combat.acted[actor] = true
			if action == "drench":
				combat.drenched = true
			if profile.has("reason") or not trace.is_empty():
				var subject: String = party[choice.patient].name if choice.get("patient",-1) >= 0 else enemy.name
				if action in ["mass_heal","cleanse"]:
					subject = "Gruppa"
				elif action in ["concentrate","taunt"]:
					subject = party[actor].name
				var selected: String = Options.SPELLS[choice.rune].title if choice.get("rune","") != "" else Tactics.ACTIONS.get(action,Status.ORDERS.get(action,"Automatisk valg"))
				if action.begins_with("ascend_"):
					selected = Prestige.CLASSES[action.trim_prefix("ascend_")].title
				if action in ["release","hybrid"]:
					selected = Discipline.MOVES[character.secondary if action=="hybrid" else character.discipline][0]
				var line := "%s · %s · %s → %s · #%d · %d kraft" % [party[actor].name,profile.get("reason","Standard"),selected,subject,choice.get("number",0),character.charge]
				_add(events,"direct",line,hp,0)
				events.back().reasoning = line+" · "+" · ".join(trace)
				events.back().planner = actor
			combat.previous_actor = actor
			combat.previous_move = action
			if Status.ORDERS.has(action) or action.begins_with("ascend_"):
				var ascended := action.begins_with("ascend_")
				var id := action.trim_prefix("ascend_")
				var casting: bool = not combat.incantation.is_empty()
				var fortified: bool = combat.fortified
				var special := Prestige.Ascended.cast(combat,actor,id,hp,Options.SPELLS) if ascended else Status.use(combat,actor,action,hp,choice.patient)
				var label: String = Prestige.CLASSES[id].title if ascended else Status.ORDERS[action]
				_add(events,"direct",_member_action(party,actor,label+special.detail),hp,1)
				if casting and combat.incantation.is_empty():
					special.cast_interrupted = true
				if fortified and not combat.fortified:
					special.ward_broken = true
				events.back().merge(special)
				_mark_rule(events.back(),choice)
				_party_effects(events.back(),combat,sheets,hp)
				if _next_foe(combat,actor):
					return true
				enemy = combat.foes[combat.target]
			if action in ["release","hybrid"]:
				var casting: bool = not combat.incantation.is_empty()
				var fortified: bool = combat.fortified
				var skill := Discipline.release(combat,actor,action,hp)
				if casting and combat.incantation.is_empty():
					skill.cast_interrupted = true
				if fortified and not combat.fortified:
					skill.ward_broken = true
				var attacked: bool = skill.damage > 0
				var adjusted := Status.hit(enemy,skill.get("kind","physical"),skill.damage,skill,combat.remaining)
				var harm: int = mini(combat.remaining,_ward_hit(combat,adjusted,skill))
				if skill.discipline == "necromancer":
					hp[actor] = mini(maximum[actor],hp[actor]+ceili(harm/2.0))
				if skill.discipline == "sorcerer" and not spent.is_empty() and not character.used_gifts.has("storm_reset"):
					spent.pop_front()
					character.used_gifts.storm_reset = true
				combat.remaining -= harm
				skill.damage = harm
				skill.foe = combat.target
				skill.enemy_hp = combat.remaining
				skill.cue = "hero_attack" if attacked else ("treatment" if skill.has("healing") else "open")
				var line: String = Discipline.MOVES[skill.discipline][0] + " · −2 kraft"
				if attacked:
					line += " · %d skade" % harm
				if skill.has("healing"):
					line += " · +%d HP" % skill.healing
				_add(events,"direct",_member_action(party,actor,line),hp,1)
				events.back().merge(skill)
				if skill.discipline in ["runecaster","inventor"]:
					Resonance.gain(combat,events.back(),1)
				_mark_rule(events.back(),choice)
				_party_effects(events.back(),combat,sheets,hp)
				if _next_foe(combat,actor):
					return true
				enemy = combat.foes[combat.target]
			if action in ["bind","cleanse","taunt"]:
				if action == "bind":
					combat.bound[combat.target] = true
					combat.bind_used[actor] = true
					if character.powers.has("bind_open"):
						combat.opening = maxi(2,combat.opening)
						combat.exposed = maxi(3,combat.exposed)
				elif action == "taunt":
					combat.taunt = actor
					combat.ward = maxi(combat.ward,2)
				else:
					for table in combat.ailments.values():
						Status.cleanse(table)
					combat.poison = 0
					combat.burning = false
					if character.powers.has("purify"):
						combat.reacted.erase(actor)
						for j in range(sheets.size()):
							if hp[j] > 0:
								sheets[j].barrier += 6
				_add(events,"direct",_member_action(party,actor,Tactics.ACTIONS[action]),hp,1)
				events.back().merge({"actor":actor,"move":action,"foe":combat.target,"cue":"open"})
				if action != "taunt" and character.powers.has("bind_open" if action == "bind" else "purify"):
					events.back().gifts = ["set_pyre" if action == "bind" else "set_glacier"]
				_mark_rule(events.back(),choice)
				_party_effects(events.back(),combat,sheets,hp)
			var automatic := choice.is_empty() and action.is_empty()
			if action == "breach" or (automatic and combat.fortified and (boss or camp.get("boss_stage",false) == false) and character.powers.has("breach") and character.breaches > 0):
				_breach(events, combat, hp, party, actor, choice)
				if _next_foe(combat, actor):
					return true
				continue
			var specialized := action.begins_with("ascend_") or Status.ORDERS.has(action) or action in ["bind","cleanse","taunt","release","hybrid"] or ((automatic or not choice.is_empty()) and character.has("specialty") and _specialty(events,combat,hp,party,actor,choice))
			if not specialized and can_treat and action in ["", "treat"]:
				var patient: int = choice.patient if action == "treat" else _treatment_target(hp, maximum)
				if automatic:
					var favored := Field.patient(character.patient,hp,maximum,combat.front,actor)
					if favored >= 0:
						patient = favored
				if patient >= 0:
					used_treatment[actor] = int(used_treatment.get(actor, 0)) + 1
					var first_aid: bool = party[actor].build == "medic" and not used_signature.has(actor)
					_treat(events, rng, character, hp, maximum, party, actor, patient, first_aid)
					var shield := mini(maxi(0, 8 - sheets[patient].barrier), events.back().get("barrier",0))
					sheets[patient].barrier += shield
					if shield > 0 and character.prestige.get("wellspring",0) >= 4:
						events.back().spring_guard = [patient]
					_party_effects(events.back(), combat, sheets, hp)
					if action == "treat":
						_mark_rule(events.back(), choice)
					if first_aid and events.back().has("cue"):
						used_signature[actor] = true
			var rune: String = choice.get("rune", "")
			if automatic and not specialized and not ailments.has("silence"):
				rune = _choose_rune(character.spells, spent, hp, maximum, combat.ward, character.priority, character.ward, character.rune_rank, false, combat, character.spell_ranks,0 if boss else character.reserve)
			if not rune.is_empty():
				if not boss and camp.has("spending"):
					camp.spending -= Options.SPELLS[rune].get("cost",0)
				if not spent_runes.has(actor):
					spent_runes[actor] = []
				spent_runes[actor].append(rune)
				combat.remaining = _cast_rune(events, rng, character, enemy, combat.remaining, hp, maximum, party, actor, rune, combat, choice.get("patient",Field.patient(character.patient,hp,maximum,combat.front,actor)))
				if not choice.is_empty():
					_mark_rule(events.back(), choice)
				events.back().foe = combat.target
				if events.back().cue == "rune_ward":
					events.back().target = combat.front
				_party_effects(events.back(), combat, sheets, hp)
				if _next_foe(combat, actor):
					return true
				enemy = combat.foes[combat.target]
			var rune_attack: bool = not rune.is_empty() and Options.SPELLS[rune].kind == "attack"
			var move: String = character.move if rune.is_empty() and not specialized else ""
			if action in ["double","heavy","cover","open","channel"]:
				move = "" if action == "double" else action
			for attack in range(2 if not specialized and rune.is_empty() and move.is_empty() else 1):
				var penalty: int = (attack + int(rune_attack)) * character.attack_penalty + int(combat.shaken == actor)
				if combat.shaken == actor:
					combat.shaken = -1
				var tags := _triggers(combat, combat.remaining == enemy.hp, attack > 0, false, move == "heavy")
				var result := Rules.check(rng, character.strike + int(combat.aim_bonus.get(actor,0)) - penalty + _opening(combat), _armor(combat, enemy))
				if result.degree == Rules.Degree.CRITICAL_SUCCESS:
					tags.append("crit")
				var damage := _damage(rng, result.degree, character.damage_die, character.damage_bonus)
				if move == "heavy":
					damage += _damage(rng, result.degree, character.damage_die, 0)
				var outcome := {}
				damage = Field.before_hit(enemy,character,"",damage,outcome)
				if character.discipline == "monk" and attack == 1 and damage > 0 and character.level >= 5:
					character.charge = mini(4,character.charge+1)
				var signature := ""
				if damage > 0 and not used_signature.has(actor):
					match party[actor].build:
						"rogue" when combat.remaining < enemy.hp:
							signature = "rogue"
							damage += 2
						"fighter":
							signature = "fighter"
							damage += 1
						"warden":
							signature = "warden"
							combat.ward = maxi(combat.ward, 1)
						"ranger":
							signature = "ranger"
							combat.opening = maxi(combat.opening, 1)
					if not signature.is_empty():
						used_signature[actor] = true
				outcome.merge(Techniques.hit(combat, actor, _technique(character,combat,actor,tags,hp), damage, combat.remaining, hp, maximum))
				damage = Mastery.strike(character, combat, actor, hp, maximum, outcome.damage, tags, outcome)
				damage = Field.adjust(combat,actor,"",damage,outcome)
				damage = _ward_hit(combat, damage, outcome)
				combat.remaining = maxi(0, combat.remaining - damage)
				Techniques.finish(combat,outcome,combat.remaining)
				var attack_name := "Skudd mot " if character.weapon_mode == "ranged" else "Angrep på "
				if party[actor].get("kit") == "lyre":
					attack_name = "Klang mot "
				elif party[actor].get("kit") == "flask":
					attack_name = "Gnistflaske mot "
				if move == "heavy":
					attack_name = "Kraftslag mot "
				if not signature.is_empty():
					attack_name = Characters.SIGNATURES[signature].title + " · " + attack_name
				var attack_text := _member_action(party, actor, attack_name + String(enemy.name).to_lower())
				_add(events, "direct", "%s · %s · %d skade" % [attack_text, result.log, damage], hp, 2)
				Techniques.annotate(events.back(), outcome)
				events.back().cue = "hero_attack"
				if result.degree == Rules.Degree.CRITICAL_SUCCESS:
					events.back().critical = true
				if not signature.is_empty():
					events.back().signature = signature
				if move == "heavy":
					events.back().heavy = true
				if attack == 0 and not choice.is_empty() and action in ["double","heavy","cover","open","channel"]:
					_mark_rule(events.back(), choice)
				events.back().actor = actor
				events.back().damage = damage
				events.back().enemy_hp = combat.remaining
				events.back().foe = combat.target
				if move == "channel" and combat.remaining == 0 and combat.count == 1:
					Resonance.gain(combat,events.back(),1)
				_party_effects(events.back(), combat, sheets, hp)
				if _next_foe(combat, actor):
					return true
				enemy = combat.foes[combat.target]

			if move in ["cover","open","channel"]:
				var effect := "Skaper åpning · +2 på de neste to angrepene"
				if move == "channel":
					effect = "Bygg resonans"
				elif move == "cover":
					combat.ward = maxi(combat.ward, 2)
					effect = "Dekker fronten · +%d forsvar mot neste angrep" % combat.ward
				else:
					combat.opening = maxi(combat.opening,2)
				_add(events, "direct", _member_action(party, actor, effect), hp, 1)
				events.back().actor = actor
				events.back().move = move
				events.back().cue = "open" if move == "channel" else move
				if move == "channel":
					Resonance.gain(combat,events.back(),1)
				events.back().foe = combat.target
				if move == "cover":
					events.back().target = _best_member(sheets, hp, "armor")
					events.back().ward = combat.ward
				_party_effects(events.back(), combat, sheets, hp)
		for i in range(sheets.size()):
			if hp[i] > 0 and sheets[i].path == "falconer":
				_extra(events, combat, i, hp, party, 2 + floori(sheets[i].level / 3.0), "Falken")
				if _next_foe(combat, i):
					return true
		for slot in combat.companions:
			var owner: int = combat.get("owners",{}).get(slot,slot)
			if hp[owner] <= 0:
				continue
			var role: String = combat.friend_roles.get(slot,"wolf")
			if role == "spirit":
				var before := hp.duplicate()
				Mastery.restore(hp,maximum,combat.companions[slot])
				_add(events,"direct",_member_action(party,owner,"Åndesang"),hp,1)
				events.back().actor = owner
				events.back().companion = _companion(combat,slot)
				events.back().companion_healed = {}
				for i in hp.size():
					if hp[i] > maxi(0,before[i]):
						events.back().companion_healed[i] = hp[i] - maxi(0,before[i])
				continue
			var guard := -1
			if role == "bear":
				var ally := _best_member(sheets,hp,"armor")
				sheets[ally].barrier += combat.companions[slot]
				guard = ally
			if role == "dragon":
				Field.switch_to(combat,Field.choose(combat,Tactics.Orders.profile(party[owner],combat,owner).get("targeting",""),owner))
			if role == "turret":
				Field.switch_to(combat,Field.choose(combat,"strong",owner))
			var powers: Dictionary = sheets[owner].powers
			var tracker: bool = role == "wolf" and powers.has("tracker")
			if tracker:
				Field.switch_to(combat,Field.choose(combat,"weak",owner))
			if role == "wolf" and powers.has("guardian_wolf"):
				var protected := _best_member(sheets,hp,"armor")
				sheets[protected].barrier += 4
				guard = protected
			var kind := "fire" if role == "dragon" else ("death" if role == "shade" else "physical")
			var title: String = {"bear":"Bjørn","turret":"Vakttårn","shade":"Skygge","dragon":"Drage"}.get(role,"Ulven")
			var prior := events.size()
			_extra(events,combat,owner,hp,party,combat.companions[slot]+(3 if tracker else 0),title,kind)
			if events.size() > prior:
				events.back().companion = _companion(combat,slot)
				if tracker:
					events.back().tracker = true
				if guard >= 0:
					events.back().companion_guard = guard
			if _next_foe(combat,owner):
				return true
		var last_target: int = combat.target
		for index in range(combat.foes.size()):
			if Field.life(combat,index) <= 0:
				continue
			if index != combat.target and combat.targets[index].bleed.is_empty() and combat.foes[index].status.is_empty():
				continue
			Field.switch_to(combat,index)
			var table: Dictionary = combat.foes[index].status
			for key in table:
				if key in Status.DOT:
					var dot: Dictionary = table[key]
					_extra(events,combat,dot.source,hp,party,dot.power,Status.NAMES[key],Status.DOT[key])
					if _next_foe(combat,dot.source):
						return true
					if combat.target != index:
						break
			if combat.target != index:
				continue
			var wounds: Dictionary = combat.bleed
			for source in wounds:
				_extra(events,combat,source,hp,party,wounds[source],"Blødning")
				if _next_foe(combat,source):
					return true
				if combat.target != index:
					break
			wounds.clear()
		if Field.life(combat,last_target) > 0:
			Field.switch_to(combat,last_target)
		_resolve_status(events,combat,hp,party)
		if combat.get("poison",0) > 0:
			_poison(events,combat,hp,party)
		if trial == "citadel" or trial in Status.RITES:
			_citadel(events,combat,hp,party)
		if curses.has("decay") and combat.chill <= 0 and combat.exposed <= 0:
			_decay(events,combat,hp,party)
		if combat.has("order_event"):
			_orders(events,combat,hp,party)
		else:
			_warning(events, combat, hp, party)
		for table in combat.ailments.values():
			Status.age(table)
		for i in range(combat.foes.size()):
			if Field.life(combat,i) <= 0 or combat.bound.has(i):
				continue
			if _best_member(sheets,hp,"armor") < 0:
				return false
			var foe: Dictionary = combat.foes[i]
			var remaining := Field.life(combat,i)
			_enemy_turn(events, rng, sheets, foe, remaining, hp, party, combat, i)
			if _next_foe(combat, events.back().get("actor",-1)):
				return true
		for foe in combat.foes:
			Status.age(foe.status)
	return false


static func _resolve_status(events: Array[Dictionary], state: Dictionary, hp: Array[int], party: Array) -> void:
	for i in range(hp.size()):
		var table: Dictionary = state.ailments[i]
		var loss := 0
		for key in table:
			if key in Status.DOT and not table[key].get("pending",false) and not (key == "toxic" and state.sheets[i].powers.has("antidote")):
				loss += table[key].power
		if state.incantation != "" and hp[i] > 0:
			var power := 3 + 2*int(state.phase)
			if table.has(Status.RITES[state.trial][4]):
				power *= 2
			loss += power
		if loss <= 0 or hp[i] <= 0:
			continue
		var blocked := mini(loss,state.sheets[i].barrier)
		state.sheets[i].barrier -= blocked
		var damage := mini(hp[i],loss-blocked)
		hp[i] -= damage
		_add(events,"direct","%s · %s · %d skade" % [party[i].name,state.incantation if state.incantation != "" else "Tilstand",damage],hp,1)
		events.back().merge({"cue":"hazard","target":i,"damage":damage,"blocked":blocked})
		if not state.incantation.is_empty():
			events.back().special = state.intent
		if damage and table.erase("focus"):
			events.back().text += " · Konsentrasjon brutt · −6 skade"
	state.incantation = ""


static func _treat(events: Array[Dictionary], rng: RandomNumberGenerator, sheet: Dictionary,
		hp: Array[int], maximum: Array[int], party: Array, actor: int, patient: int, first_aid: bool) -> void:
	var attempt := Rules.check(rng, sheet.medicine, sheet.heal_dc)
	var recovered := 0
	var excess := 0
	if attempt.degree >= Rules.Degree.SUCCESS:
		var current := maxi(0, hp[patient])
		var healing: int = sheet.heal + int(first_aid) + 2 * int(attempt.degree == Rules.Degree.CRITICAL_SUCCESS)
		recovered = mini(healing, maximum[patient] - current)
		excess = healing - recovered
		hp[patient] = current + recovered
	_add(events, "direct", "%s behandler %s · Medisin · %s · +%d HP" % [party[actor].name, party[patient].name,
		attempt.log, recovered], hp, 2)
	events.back().actor = actor
	events.back().target = patient
	events.back().medicine_degree = attempt.degree
	events.back().excess = excess
	if sheet.path == "lifebinder" or sheet.powers.has("overheal"):
		events.back().barrier = mini(8, excess)
	if recovered > 0:
		events.back().cue = "treatment"
		events.back().healing = recovered
		if first_aid:
			events.back().signature = "medic"
			events.back().text += " · " + Characters.SIGNATURES.medic.title


static func _poison(events: Array[Dictionary], state: Dictionary, hp: Array[int], party: Array) -> void:
	state.poison -= 1
	var depth: int = state.camp.depth
	for i in range(hp.size()):
		var sheet: Dictionary = state.sheets[i]
		if hp[i] <= 0 or sheet.powers.has("antidote"):
			continue
		var dose := 1 + floori(depth / 3.0)
		if state.boss and depth >= 9:
			dose = ceili(state.maximum[i] * (depth-6) * 0.04)
		var blocked := mini(dose,sheet.barrier)
		sheet.barrier -= blocked
		var damage := mini(hp[i],dose-blocked)
		hp[i] -= damage
		_add(events,"direct","%s · Gift · %d skade" % [party[i].name,damage],hp,1)
		if damage and state.get("ailments",{}).get(i,{}).erase("focus"):
			events.back().text += " · Konsentrasjon brutt · −6 skade"
		events.back().merge({"cue":"hazard","target":i,"damage":damage,"blocked":blocked,"poison_damage":damage})


static func _citadel(events: Array[Dictionary], state: Dictionary, hp: Array[int], party: Array) -> void:
	if state.burning:
		for i in range(hp.size()):
			if hp[i] <= 0:
				continue
			var raw := ceili(state.maximum[i] * .12)
			var blocked := mini(raw,state.sheets[i].barrier)
			state.sheets[i].barrier -= blocked
			var damage := mini(hp[i],raw-blocked)
			hp[i] -= damage
			_add(events,"direct","%s · Brann · %d skade" % [party[i].name,damage],hp,1)
			if damage and state.get("ailments",{}).get(i,{}).erase("focus"):
				events.back().text += " · Konsentrasjon brutt · −6 skade"
			events.back().merge({"cue":"hazard","target":i,"damage":damage,"blocked":blocked})
	var healer := Field.active(state,"healer")
	if healer < 0:
		return
	var target := -1
	var lost := 0
	for i in range(state.foes.size()):
		var remaining := Field.life(state,i)
		if remaining > 0 and state.foes[i].hp - remaining > lost:
			lost = state.foes[i].hp - remaining
			target = i
	if target < 0:
		return
	var healed := mini(lost,ceili(state.foes[target].hp * .25))
	if target == state.target:
		state.remaining += healed
	else:
		state.targets[target].remaining += healed
	_add(events,"direct","Blodlege · %s +%d HP" % [state.foes[target].name,healed],hp,1)
	events.back().merge({"foe":target,"enemy_hp":Field.life(state,target),"enemy_heal":healed})


static func _intended_target(combat: Dictionary, sheets: Array[Dictionary], hp: Array[int]) -> int:
	if combat.taunt >= 0 and hp[combat.taunt] > 0:
		return combat.taunt
	var front := _best_member(sheets,hp,"armor")
	if front >= 0 and combat.get("camp",{}).get("curses",[]).has("hunt") and combat.ward <= 0:
		for i in range(hp.size()):
			if hp[i] > 0 and hp[i] * sheets[front].hp < hp[front] * sheets[i].hp:
				front = i
	if combat.get("trial") in Status.RITES and front >= 0 and combat.ward <= 0:
		var highest: int = combat.threat.get(front,0)+20
		for i in range(hp.size()):
			if hp[i] > 0 and combat.threat.get(i,0) > highest:
				highest = combat.threat[i]
				front = i
	return front


static func _enemy_turn(events: Array[Dictionary], rng: RandomNumberGenerator, sheets: Array[Dictionary],
		enemy: Dictionary, enemy_hp: int, hp: Array[int], party: Array, combat: Dictionary, foe := 0, mid_round := false) -> void:
	var debuffs: Dictionary = enemy.get("status",{})
	if debuffs.has("stun") or debuffs.has("paralyze"):
		return
	var front := _intended_target(combat,sheets,hp)
	if front < 0 or combat.get("bound",{}).has(foe):
		return
	var hunt: bool = combat.get("camp",{}).get("curses",[]).has("hunt") and combat.ward <= 0 and (combat.taunt < 0 or hp[combat.taunt] <= 0)
	combat.incoming = front
	combat.front = front
	var original := front
	for i in range(sheets.size()):
		if i == front or hp[i] <= 0:
			continue
		if hp[front] * 2 > sheets[front].hp and party[i].get("reactions", []).is_empty():
			continue
		if _reaction(events, combat, i, "intercept", hp, party):
			front = i
			break
	combat.incoming = -1
	var ability: String = "" if debuffs.has("silence") else enemy.get("trait","")
	var aim: int = enemy.strike - int(combat.chill if foe == combat.target else combat.targets[foe].chill)
	if debuffs.has("fear"):
		aim -= 4
	if combat.get("rally",false) and combat.round == 0:
		aim += 3
	var ward: int = combat.ward
	var bonus: int = enemy.bonus
	if combat.trial == "citadel":
		if Field.active(combat,"herald",foe) >= 0:
			bonus += 3
		if combat.phase == 3:
			aim += 4
	match ability:
		"rage":
			if enemy_hp * 2 < enemy.hp:
				aim += 2
			else:
				ability = ""
		"punish":
			if ward == 0:
				aim += 2
			else:
				ability = ""
		"charge", "venom":
			if not combat.has("charged"):
				combat.charged = {}
			if combat.charged.has(foe):
				ability = ""
			else:
				if ability == "charge":
					aim += 2
				else:
					bonus += 2
				combat.charged[foe] = true
		"pierce":
			if ward == 0:
				ability = ""
			ward = maxi(0, ward - 2)
		"finish":
			if hp[front] * 2 < sheets[front].hp:
				bonus += 2
			else:
				ability = ""
	var counter := Rules.check(rng, aim, sheets[front].armor + ward)
	if foe == combat.target:
		combat.chill = 0
	else:
		combat.targets[foe].chill = 0
	combat.ward = 0
	var raw := _damage(rng, counter.degree, enemy.die, bonus)
	var damage := maxi(0, raw - int(sheets[front].guard))
	var absorbed := mini(damage, sheets[front].barrier)
	sheets[front].barrier -= absorbed
	damage -= absorbed
	hp[front] = maxi(0,hp[front] - damage)
	var victim := " på " + String(party[front].name) if party.size() > 1 else ""
	_add(events, "direct", "%s angriper%s · %s · %d skade" % [enemy.name, victim, counter.log, damage], hp, 2)
	if damage > 0 and sheets[front].get("discipline") == "barbarian":
		sheets[front].rage = mini(30,sheets[front].get("rage",0)+damage)
	if damage > 0 and combat.has("ailments"):
		var table: Dictionary = combat.ailments[front]
		if table.erase("focus"):
			events.back().text += " · Konsentrasjon brutt · −6 skade"
		if combat.trial in Status.RITES and not debuffs.has("silence"):
			var status: String = ["fear","stun","silence","paralyze","burn","bleeding","toxic"][(combat.round+foe+combat.phase)%7]
			if Status.put(table,status,foe,2,4):
				if mid_round and combat.acted.has(front):
					table[status].pending = true
					if status in Status.CONTROL:
						table.resolve.pending = true
				if status in Status.CONTROL:
					events.back().text += " · Kontrollvern 3 r."
				events.back().text += " · " + Status.NAMES[status] + " · 2 r."
	if damage > 0 and enemy.has("venom") and not sheets[front].powers.has("antidote"):
		combat.poison = 2
		events.back().text += " · Gift i to runder"
		events.back().venom = true
	if ability == "disrupt":
		if damage and combat.opening > 0:
			combat.opening = 0
		else:
			ability = ""
	if ability == "curse":
		if damage:
			combat.shaken = front
		else:
			ability = ""
	if not ability.is_empty():
		events.back().enemy_skill = ability
		events.back().text = Bestiary.TRAITS[ability].title + " · " + events.back().text
	if hunt:
		events.back().curse = "hunt"
		events.back().text = "Blodjakt · " + events.back().text
	events.back().cue = "enemy_attack"
	if counter.degree == Rules.Degree.CRITICAL_SUCCESS:
		events.back().critical = true
	events.back().blocked = raw - damage
	events.back().attacker = enemy.name
	events.back().foe = foe
	events.back().target = front
	if front != original and sheets[front].get("prestige",{}).get("oathkeeper",0) >= 2:
		events.back().oath_protected = original
	events.back().damage = damage
	events.back().enemy_hp = enemy_hp
	_party_effects(events.back(), combat, sheets, hp)
	# Extra strikes always focus the party's active target.
	if original != front and sheets[front].powers.has("rescue"):
		_extra(events, combat, original, hp, party, sheets[original].damage_die + 3, "Redningsgrep", Field.element(sheets[original],""))
	if combat.remaining > 0 and counter.degree < Rules.Degree.SUCCESS and _reaction(events, combat, front, "riposte", hp, party):
		var amount: int = sheets[front].damage_die + sheets[front].damage_bonus
		_extra(events, combat, front, hp, party, maxi(1, amount), "Motsvar", Field.element(sheets[front],""))
		if sheets[front].powers.has("echo_counter") and combat.get("mark",0) > 0:
			_extra(events, combat, front, hp, party, maxi(1, amount), "Dobbelt motsvar", Field.element(sheets[front],""))


static func _opening(combat: Dictionary) -> int:
	if combat.opening <= 0:
		return 0
	combat.opening -= 1
	return 2


static func _choose_rune(prepared: Array, spent: Array, hp: Array[int], maximum: Array[int], ward: int, priority := "", ward_bonus := 0, rank := 1, strict := false, state := {}, ranks := {}, reserve := 0) -> String:
	var patient := _treatment_target(hp, maximum)
	var order := ["heal", "ward", "attack"]
	if priority in order:
		order.erase(priority)
		order.push_front(priority)
	for kind in order:
		if strict and kind != priority:
			continue
		if kind == "heal" and patient < 0:
			continue
		for id: String in prepared:
			var spell: Dictionary = Options.SPELLS[id]
			if spent.has(id) or spell.kind != kind:
				continue
			if not state.get("boss",false) and spell.get("cost",0) > state.get("camp",{}).get("spending",99):
				continue
			if spell.get("cost",0) > maxi(0,Resonance.available(state) - reserve):
				continue
			var interrupt: bool = spell.has("silence") and state.get("warning",false)
			if kind == "ward" and not interrupt and ward >= _ward_strength(spell, ranks.get(id,rank), ward_bonus):
				continue
			return id
	return ""


static func _ward_strength(rune: Dictionary, rank: int, bonus: int) -> int:
	return int(rune.amount) + bonus + floori(maxi(0, rank - int(rune.get("rank", 1))) / 2.0)


static func _cast_rune(events: Array[Dictionary], rng: RandomNumberGenerator, sheet: Dictionary, enemy: Dictionary,
		enemy_hp: int, hp: Array[int], maximum: Array[int], party: Array, actor: int, id: String, combat: Dictionary, patient := -1) -> int:
	var rune: Dictionary = Options.SPELLS[id]
	if rune.get("cost",0) > Resonance.available(combat):
		return enemy_hp
	var action := _member_action(party, actor, rune.title)
	var cue := "rune_ward"
	var target := -1
	var damage := 0
	var healing := {}
	var excess := 0
	var outcome := {}
	var rank: int = sheet.spell_ranks.get(id,sheet.rune_rank)
	var heightening := maxi(0, rank - int(rune.get("rank", 1)))
	match String(rune.kind):
		"attack":
			var tags := _triggers(combat, enemy_hp == enemy.get("hp",enemy_hp), false, true, false)
			var attempt := Rules.check(rng, int(sheet.spell_attack) + int(combat.get("aim_bonus",{}).get(actor,0)) + int(rune.aim) + _opening(combat) - int(combat.shaken == actor), _armor(combat,enemy))
			if combat.shaken == actor:
				combat.shaken = -1
			var power: int = int(sheet.spell_damage) + int(rune.get("power",0)) + (int(sheet.attributes.intelligence) if id != "rime_knot" else 0)
			if attempt.degree >= Rules.Degree.SUCCESS:
				for die_index in range(floori(heightening / 2.0)):
					power += rng.randi_range(1, rune.die)
			if attempt.degree == Rules.Degree.CRITICAL_SUCCESS:
				outcome.critical = true
			damage = _damage(rng, attempt.degree, rune.die, power)
			damage = Field.before_hit(enemy,sheet,id,damage,outcome)
			outcome.merge(Techniques.hit(combat, actor, _technique(sheet,combat,actor,tags,hp), damage, enemy_hp, hp, maximum, rune))
			damage = outcome.damage
			if outcome.has("combo") and rune.has("combo_bonus"):
				damage += rune.combo_bonus
				outcome.combo += rune.combo_bonus
			if damage > 0 and rune.has("sunder"):
				if combat.get("fortified",false):
					outcome.ward_broken = true
				combat.fortified = false
				combat.breached = true
			if damage > 0 and rune.has("expose"):
				combat.exposed = maxi(combat.get("exposed",0),rune.expose)
			if combat.has("sheets"):
				if attempt.degree == Rules.Degree.CRITICAL_SUCCESS:
					tags.append("crit")
				damage = Mastery.strike(sheet, combat, actor, hp, maximum, damage, tags, outcome)
			damage = Field.adjust(combat,actor,id,damage,outcome)
			if damage > 0 and rune.has("condition") and enemy.has("status"):
				Status.put(enemy.status,rune.condition,actor,2,rank+2)
			damage = _ward_hit(combat, damage, outcome)
			enemy_hp = maxi(0, enemy_hp - damage)
			Techniques.finish(combat,outcome,enemy_hp)
			if damage > 0:
				combat.chill = maxi(combat.chill, int(rune.get("chill", 0)))
				combat.opening = maxi(combat.opening, int(rune.get("opening", 0)))
			action += " · %s · %d skade" % [attempt.log, damage]
			cue = "hero_attack"
		"heal":
			target = patient if patient >= 0 else _treatment_target(hp, maximum)
			if target < 0:
				return enemy_hp
			var group: bool = rune.get("group", false)
			var power: int = int(rune.amount) + (floori(sheet.attributes.intelligence / 2.0) + heightening if group else int(sheet.attributes.intelligence) + 2 * heightening)
			for i in range(hp.size()):
				if (not group and i != target) or hp[i] >= maximum[i]:
					continue
				var current := maxi(0, hp[i])
				var restored := mini(maximum[i] - current, maxi(1, power))
				hp[i] = current + restored
				healing[i] = restored
				excess += maxi(1, power) - restored
				if combat.has("sheets") and sheet.powers.has("overheal"):
					var shield := mini(maxi(0, 8 - combat.sheets[i].barrier), maxi(1, power) - restored)
					combat.sheets[i].barrier += shield
					if shield > 0 and sheet.get("prestige",{}).get("wellspring",0) >= 4:
						var protected: Array = outcome.get("spring_guard",[])
						protected.append(i)
						outcome.spring_guard = protected
				action += " · %s får +%d HP" % [party[i].name, restored]
			cue = "treatment"
		"ward":
			combat.chill = maxi(combat.chill, int(rune.get("chill", 0)))
			combat.ward = maxi(combat.ward, _ward_strength(rune, rank, sheet.ward))
			action += " · frontfiguren får +%d forsvar mot neste angrep" % combat.ward
	_add(events, "direct", action, hp, 2)
	events.back().actor = actor
	events.back().cue = cue
	Techniques.annotate(events.back(), outcome)
	events.back().rune = id
	events.back().rune_rank = rank
	events.back().damage = damage
	Resonance.apply(combat,rune,events.back(),hp)
	Options.Schools.apply(combat,sheet,rune,events.back(),hp)
	events.back().party_hp = hp.duplicate()
	events.back().hp = _total_hp(hp)
	events.back().enemy_hp = enemy_hp
	if cue == "treatment":
		events.back().target = target
		events.back().healing = healing[target]
		events.back().healed = healing
		events.back().excess = excess
	elif cue == "rune_ward":
		events.back().ward = combat.ward
	return enemy_hp


static func _treatment_target(hp: Array[int], maximum: Array[int]) -> int:
	var selected := -1
	var most_missing := 2
	for i in range(hp.size()):
		var missing := maximum[i] - maxi(0, hp[i])
		if missing > most_missing:
			most_missing = missing
			selected = i
	return selected


static func _damage(rng: RandomNumberGenerator, degree: int, die: int, bonus: int) -> int:
	if degree < Rules.Degree.SUCCESS:
		return 0
	var damage := rng.randi_range(1, die) + bonus
	return damage * 2 if degree == Rules.Degree.CRITICAL_SUCCESS else damage


# Sector movement uses the same polylines as the 3D scene. Encounter helpers
# produce local timelines, which are appended at the actual room of the fight.
# The room roll is independent of combat dice and never reads the wall clock.
static func shrine(events: Array[Dictionary], hp: Array[int], maximum: Array[int], threshold: int, room_seed: int) -> int:
	if threshold <= 0:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = room_seed ^ 0x51A8
	if rng.randi_range(0,2) != 0:
		return 0
	if _total_hp(hp)*100 > threshold*_total_hp(maximum):
		_add(events,"crossing","Helligdom · 5 gull ved seier",hp)
		return 5
	for i in hp.size():
		if hp[i] > 0:
			hp[i] = mini(maximum[i],hp[i]+5)
	_add(events,"crossing","Helligdom · levende får tilbake opptil 5 HP",hp)
	events.back().cue = "treatment"
	return 0


static func trap(events: Array[Dictionary], hp: Array[int], maximum: Array[int], threshold: int, room_seed: int) -> int:
	if threshold <= 0:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = room_seed ^ 0x51A8
	if rng.randi_range(0,2) != 1:
		return 0
	if _total_hp(hp)*100 <= threshold*_total_hp(maximum):
		_add(events,"crossing","Felle · gruppa går utenom",hp)
		return 0
	for i in hp.size():
		if hp[i] > 0:
			hp[i] = maxi(1,hp[i]-3)
	_add(events,"crossing","Felle · opptil 3 skade per figur og 12 gull ved seier",hp)
	events.back().cue = "hazard"
	return 12


static func _explore(floor_data: Dictionary, party: Array, sheets: Array[Dictionary], hp: Array[int],
		maximum: Array[int], tactic: String, level: int, seed_value: int, started_at: float,
		location: String, rng: RandomNumberGenerator) -> Dictionary:
	var region: Dictionary = floor_data.region
	var mission: Dictionary = floor_data.get("mission", {})
	var title: String = mission.name if not mission.is_empty() else DungeonMap.AREAS[region.theme][region.stage]
	var front := _best_member(sheets, hp, "armor")
	var scout := _best_member(sheets, hp, region.skill)
	var opposition := maxi(0, level - 2) + int(floor_data.depth)
	var events: Array[Dictionary] = []
	var setup := {"region":region}
	for i in range(party.size()):
		if not party[i].get("rules",[]).is_empty() or party[i].has("profiles"):
			if not setup.has("audit"):
				setup.audit = {}
			sheets[i].audit = {}
			setup.audit[i] = sheets[i].audit
	var order: Array = region.order.duplicate()
	var patrol_leader: String = region.packs.direct[0].type
	var strategy: Dictionary = floor_data.get("strategy", {})
	var trial: String = strategy.get("trial", "normal")
	setup.trial = trial
	var curses := Tactics.curses(strategy.get("curses"))
	var danger := Tactics.danger(curses)
	if danger:
		setup.curses = curses
	var camp := {"budgets":floor_data.get("budgets",{}),"floor_budget":{},"trial":trial,"curses":curses,"boss_stage":not floor_data.boss.is_empty()}
	for key in ["chain","crisis","spending","depth"]:
		if strategy.has(key):
			camp[key] = strategy[key]
	Resonance.initialize(camp,sheets)
	if camp.has("resonance"):
		setup.resonance = camp.resonance
	var treasure := 0
	var alarm := false
	var routes: Array = strategy.get("routes", [])
	for i in range(routes.size()):
		var rule: Dictionary = routes[i]
		if Tactics.matches(rule, not floor_data.boss.is_empty(), region.stage + 1, hp, maximum, front):
			setup.route_rule = i + 1
			tactic = rule.action
			break
	setup.tactic = tactic
	var raid: bool = region.rooms.has("vault") and tactic == "bold"
	if raid:
		order.insert(maxi(order.find("den"),order.find("crossing")), "vault")
	var cleared := true
	var kills := 0
	var bypass := false
	# Assign before sorting, so changing target priority keeps the same encounter.
	for room in region.packs:
		var group: Array = region.packs[room]
		if trial == "citadel" and not group.is_empty():
			Field.assign(group,seed_value + region.packs.keys().find(room))
		if trial == "command" and not group.is_empty():
			var index := posmod(seed_value + region.stage + region.order.find(room),Bestiary.COMMANDS.size())
			group.back().command = Bestiary.COMMANDS.keys()[index]
		for mob: Dictionary in group:
			mob.hp = Bestiary.health(mob.type, party.size(), opposition)
			if mob.has("command"):
				mob.hp += ceili(mob.hp * .5)
		if strategy.get("depth",0) >= 2:
			for i in range(group.size() if strategy.depth >= 6 else mini(1,group.size())):
				group[i].venom = true
		match strategy.get("focus"):
			"leader":
				if not group.is_empty() and group.back().has("command"):
					group.push_front(group.pop_back())
			"danger":
				var threats := group.filter(func(mob): return Tactics.dangerous(ENEMIES[mob.type]))
				if not threats.is_empty():
					var others := group.filter(func(mob): return not Tactics.dangerous(ENEMIES[mob.type]))
					group.assign(threats + others)
			"weak": group.sort_custom(func(a, b): return a.hp < b.hp)
			"strong": group.sort_custom(func(a, b): return a.hp > b.hp)
	var dc := 15 + opposition
	var opening := "Gruppa går inn i %s." % title
	var challenge: int = strategy.get("depth",0)
	if challenge:
		setup.depth = challenge
		opening += " · Dybde %d" % challenge
	if not floor_data.boss.is_empty() or not mission.is_empty():
		opening += " " + floor_data.brief
	if trial != "normal":
		opening += " " + Mastery.TRIALS[trial] + " · " + Mastery.TRIAL_INFO[trial]
	if danger:
		opening += Tactics.danger_label(curses)
		for id in curses:
			opening += " · " + Tactics.CURSES[id][0]
	if setup.has("route_rule"):
		opening += " Rutevalg · Regel %d · %s." % [setup.route_rule, Tactics.ROUTES[tactic]]
	if raid:
		opening += " Dristig taktikk · Gruppa tar omveien for å finne ekstra bytte."
	_add(events, "entrance", opening, hp, 0)
	for step in range(1, order.size()):
		var room: String = order[step]
		var path := DungeonMap.walk(region, order[step - 1], room)
		var travel := ceili(MineLayout.length(path) / (1.8 if room == "quiet" else 2.4))
		var arrival := int(events.back().at) + travel + int(events.back().has("cue"))
		var encounter: Array[Dictionary] = []
		_add(encounter, "direct", region.labels[room], hp, 0)
		if room == "crossing":
			encounter[0].room = "crossing"
			dc -= _recon(encounter, rng, sheets, hp, party, location, level)
			scout = _best_member(sheets, hp, region.skill, region.skill == "thievery")
			var picker := _best_member(sheets, hp, "thievery", true)
			var listener := -1
			if trial == "vault" and tactic == "careful":
				for i in range(sheets.size()):
					if hp[i] > 0 and sheets[i].path == "listener" and (listener == -1 or sheets[i].stealth > sheets[listener].stealth):
						listener = i
			if tactic == "direct":
				for i in range(sheets.size()):
					if hp[i] > 0 and sheets[i].powers.has("passage") and sheets[i].breaches > 0:
						sheets[i].breaches -= 1
						bypass = true
						order[step + 1] = "quiet"
						_add(encounter, "crossing", _member_action(party, i, "Åpner en snarvei med brudd."), hp)
						encounter.back().merge({"actor":i,"cue":"skill","breach":true})
						break
			if listener >= 0:
				var silent := Rules.check(rng, sheets[listener].stealth, dc + 4)
				bypass = silent.degree >= Rules.Degree.SUCCESS
				if bypass:
					order[step + 1] = "quiet"
				var result := "Gruppa unngår patruljen." if bypass else "Patruljen sperrer veien."
				_add(encounter, "crossing", _member_action(party, listener, "Sniking") + " · " + silent.log + " · " + result, hp)
				encounter.back().merge({"actor":listener,"cue":"skill","skill":"stealth","skill_success":bypass})
			elif (trial == "vault" and not bypass) or (tactic != "direct" and region.skill == "thievery" and picker >= 0):
				var unlocked := picker >= 0 and _pick_lock(encounter, rng, sheets[picker].thievery, hp,
					dc + (6 + floori(level / 2.0) if trial == "vault" else 0), picker, party, sheets[picker].lock_progress,
					3 + floori(level / 3.0) if trial == "vault" else 2, "crossing")
				if unlocked:
					encounter.back().unlocked = true
					if tactic == "careful":
						bypass = true
						order[step + 1] = "quiet"
						_add(encounter, "crossing", "Gruppa unngår patruljen.", hp)
					else:
						treasure = 24 if trial == "vault" else 6
						_add(encounter, "crossing", "Hvelvskatt ved seier · %d gull" % treasure, hp)
				elif trial == "vault":
					alarm = true
					_add(encounter, "crossing", "Alarm! Vaktene får +3 på angrep og forsvar.", hp)
			elif tactic == "careful" and scout >= 0:
				var attempt := Rules.check(rng, sheets[scout][region.skill], dc)
				bypass = attempt.degree >= Rules.Degree.SUCCESS
				if bypass:
					order[step + 1] = "quiet"
				var result := "Gruppa unngår patruljen." if bypass else "Patruljen sperrer veien."
				_add(encounter, "crossing", "%s · %s · %s" % [_member_action(party, scout, DungeonMap.TESTS[region.skill]),
					attempt.log, result], hp, 2)
				encounter.back().actor = scout
				encounter.back().cue = "skill"
				encounter.back().skill = region.skill
				encounter.back().skill_success = bypass
			if mission.is_empty():
				treasure += shrine(encounter,hp,maximum,strategy.get("shrine",0),seed_value)
				treasure += trap(encounter,hp,maximum,strategy.get("trap",0),seed_value)
		elif region.packs.has(room):
			var enemies: Array[Dictionary] = []
			var names := PackedStringArray()
			for mob: Dictionary in region.packs[room]:
				var foe: Dictionary = ENEMIES[mob.type].duplicate()
				foe.name = mob.name
				if mob.has("resist"):
					foe.resist = mob.resist
					foe.name += " · " + ("Rød" if mob.resist == "fire" else "Blå")
					if mob.has("elite"):
						foe.elite = mob.elite
						foe.name += " · " + Field.ELITES[mob.elite]
				if mob.has("command"):
					foe.command = mob.command
				foe.armor += opposition
				foe.strike += opposition
				if mob.get("boss", false):
					setup.boss = mob.name
					foe.hp += (party.size() - 1) * 6 + 4 + 3 * party.size() + opposition * (2 + party.size())
					foe.bonus += party.size() - 1 + opposition
					if mob.has("command"):
						foe.hp += ceili(foe.hp * .5)
				else:
					foe.hp = mob.hp
					foe.bonus += floori(opposition * .35)
				if alarm:
					foe.armor += 3
					foe.strike += 3
				if trial != "normal":
					var elite := bool(mob.get("boss", false))
					var scale := floori(level / 4.0)
					foe.armor += scale + int(elite) * 2
					foe.strike += scale + (2 if elite else 0)
					foe.hp += (scale + 1) * party.size() * (6 if elite else 1)
					foe.bonus += scale * (2 if elite else 1)
				if danger:
					foe.hp += ceili(foe.hp * danger * 0.10)
					# Trials already add level-based accuracy and defence.
					var pressure := Tactics.pressure(danger,trial)
					foe.armor += pressure
					foe.strike += pressure
					foe.bonus += danger
				if challenge:
					foe.hp += ceili(foe.hp * challenge * 0.06)
					foe.armor += floori(challenge / 3.0)
					foe.strike += floori(challenge / 2.0)
					foe.bonus += floori(challenge / 2.0)
					if mob.get("venom",false):
						foe.venom = true
				mob.hp = foe.hp
				enemies.append(foe)
				names.append(foe.name)
			encounter[0].text += " · " + ", ".join(names)
			var peaceful: bool = room == "direct" and ENEMIES[patrol_leader].get("model",patrol_leader) in ["guard","bandit"] \
				and _negotiate(encounter, rng, sheets, hp, party, dc)
			if setup.has("boss"):
				_boss_hazard(encounter, rng, sheets, hp, party, floor_data, dc, level)
			if not peaceful:
				cleared = _fight(encounter, rng, sheets, enemies[0], hp, maximum, party, setup.has("boss"),
					dc, enemies.slice(1), setup.has("boss"), region.stage + 1, camp)
				if not cleared:
					setup.failure = "wipe" if _best_member(sheets,hp,"armor") < 0 else "timeout"
		for event: Dictionary in encounter:
			event.at += arrival
			event.room = room
			if room == "hall" and setup.has("boss") and event.get("foe",0) == 0:
				event.boss_action = true
			if event.get("cue") == "hero_attack" and event.enemy_hp == 0:
				kills += 1
			events.append(event)
		if not cleared:
			break
	var objective_gold := 0
	if cleared and not mission.is_empty():
		var actor := _best_member(sheets, hp, mission.skill)
		var test := Rules.check(rng, sheets[actor][mission.skill], dc)
		if test.degree >= Rules.Degree.SUCCESS:
			objective_gold = 12 if test.degree == Rules.Degree.CRITICAL_SUCCESS else 6
		var result := "Målet ble sikret." if objective_gold else "Ingen målbonus."
		_add(events, "exit", "%s · %s · %s" % [_member_action(party, actor, Characters.SKILLS[mission.skill].title), test.log, result], hp, 2)
		events.back().actor = actor
		events.back().skill = mission.skill
		events.back().bonus_gold = objective_gold
		events.back().skill_success = objective_gold > 0
		events.back().cue = "skill"
	var base_xp := 20 if setup.has("boss") else 8
	var retreat_xp := 2
	var gold := (7 if bypass else 11) if cleared else 3
	if cleared:
		gold += Tactics.curse_gold(danger,trial,setup.has("boss")) + treasure + int({"duel":6, "siege":12, "command":10}.get(trial, 0))
	if raid and cleared:
		gold += 9
	if not mission.is_empty():
		base_xp = 40 if setup.has("boss") else 28
		retreat_xp = 3
		gold += objective_gold
	var xp := _victory_xp(base_xp, level) if cleared else retreat_xp
	var summary := "Etappen er ryddet." if cleared else "Gruppa må trekke seg tilbake."
	if setup.has("failure"):
		summary += " Rundegrense." if setup.failure == "timeout" else " Alle falt."
	if cleared and not mission.is_empty():
		summary = "Oppdrag fullført."
	if raid and cleared:
		summary += " Omveien ga 9 ekstra gull."
	_add(events, events.back().room, "%s Beseiret · %d. +%d XP og +%d gull." % [summary, kills, xp, gold], hp, 2)
	return {"title":title, "location":location, "started_at":started_at, "seed":seed_value, "party":party,
		"level":level, "front":front, "scout":scout, "member_hp":maximum, "max_hp":_total_hp(maximum),
		"events":events, "duration":events.back().at, "setup":setup, "enemy_hp":-1, "kills":kills,
		"xp":xp, "gold":gold, "success":cleared}
