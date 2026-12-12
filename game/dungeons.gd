extends RefCounted

const Challenges = preload("res://game/challenges.gd")
const Guild = preload("res://game/guild_plan.gd")
const Expedition = preload("res://game/expedition.gd")
const Locations = preload("res://game/locations.gd")
const DungeonMap = preload("res://game/dungeon_map.gd")
const Loot = preload("res://game/loot.gd")
const Tactics = preload("res://game/party_tactics.gd")

const REST_SECONDS := 45
const ROUTES := {
	"deep": {
		"title":"Dypgruvene", "boss":"Slaggkongen", "save":"reflex", "hazard":"Glødende slagg",
		"sites":["furukammen","rodholt","mine","kalksvelget","gnistgrotta","roykklofta"],
		"goods":"ore", "sigils":["ember","basalt","echo"],
		"brief":"Slaggkongen har tent ovnen under fjellet. Unngå glødende slagg med Refleks og hent støpeformen.",
	},
	"wild": {
		"title":"Ravneskogen", "boss":"Rotgnageren", "save":"fortitude", "hazard":"Giftsporer",
		"sites":["blaalykta","mollehuset","furukammen","ravnelunden","taakemyr","gnistgrotta","rodholt"],
		"goods":"amber", "sigils":["moss","thorn","spring"],
		"brief":"Rotgnageren har tatt jegerleiren. Motstå giftsporene med Standhaftighet og finn kartet.",
	},
	"keep": {
		"title":"Det falne festet", "boss":"Den edløse", "save":"will", "hazard":"Fryktskrik",
		"sites":["mine","kalksvelget","roykklofta","taakemyr","ravnelunden","mollehuset","blaalykta","vakttaarnet"],
		"goods":"silk", "sigils":["silver","oath","sun"],
		"brief":"Den edløse vokter signallykta. Stå imot fryktskriket med Vilje og tenn bålet øverst i tårnet.",
	},
}
const SAVES := {"reflex":"Refleks", "fortitude":"Standhaftighet", "will":"Vilje"}


static func start_queue(profile: Dictionary, seed_value: int, now: float) -> bool:
	if not profile.run.is_empty() or not profile.dungeon.is_empty() or not profile.get("guild",{}).is_empty():
		return false
	if not Guild.validate(profile,profile.orders,profile.crews).is_empty():
		return false
	profile.guild = Guild.prepare(profile,seed_value)
	_dispatch(profile,seed_value,now)
	return true


static func _dispatch(profile: Dictionary, seed_value: int, now: float) -> void:
	var q: Dictionary = profile.guild
	while q.index < q.rows.size():
		var task: Dictionary = q.rows[q.index]
		if Guild.progress(profile,task,true) >= task.amount:
			Guild.log_step(profile,"Allerede oppfylt",true)
			q.index += 1
			continue
		if not Loot.fits(profile,task.party):
			Guild.log_step(profile,"Mangler utstyr",true)
			Guild.finish(profile,"Mangler utstyr")
			return
		set_party(profile,task.party.duplicate(true))
		set_strategy(profile,task.plan)
		Guild.produce(profile,task)
		if Guild.progress(profile,task,true) >= task.amount:
			Guild.log_step(profile,"Fullført",true)
			q.index += 1
			continue
		var limit: int = task.amount if task.goal == "attempts" else task.limit
		if not start(profile,task.route,limit,0,seed_value,now):
			Guild.finish(profile,"Ugyldig oppdrag.")
		return
	Guild.finish(profile,"Laugsplan fullført")


static func challenge_rules(code: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = code
	return {"id":ROUTES.keys()[rng.randi_range(0,2)], "depth":rng.randi_range(2,6),
		"curse":Tactics.CURSES.keys()[rng.randi_range(0,Tactics.CURSES.size()-1)]}


static func challenge(profile: Dictionary, code: int, now: float) -> bool:
	if code < 1 or code > 999999 or (Expedition.level_for(profile.xp) < 20 and profile.get("prestige",0) == 0):
		return false
	return start(profile,challenge_rules(code).id,1,0,code,now,true)


static func start(profile: Dictionary, id: String, rounds: int, target: int, seed_value: int, now: float, seeded := false) -> bool:
	var level := Expedition.level_for(profile.xp)
	if not ROUTES.has(id) or not profile.run.is_empty() or profile.party.is_empty() or rounds < 0:
		return false
	if target != 0 and (target <= level or target > Expedition.MAX_LEVEL):
		return false
	var equipment := Loot.assigned(profile,id) if profile.get("guild",{}).is_empty() else ""
	if not equipment.is_empty():
		var outfit := Loot.outfit(profile.party,profile.presets[equipment].party)
		if not outfit.is_empty() and Loot.fits(profile,outfit):
			set_party(profile,outfit)
		else:
			equipment = ""
	if profile.report.get("stages",0) > 0 and ROUTES.has(profile.report.get("id")):
		var entry := metrics(profile.report)
		var key := history_key(profile.report)
		profile.previous.erase(key)
		profile.previous[key] = entry
		while profile.previous.size() > 64:
			profile.previous.erase(profile.previous.keys()[0])
		if not profile.has("history"):
			profile.history = []
		profile.history.push_front({"key":key,"metrics":entry,"lineup":lineup(profile.report)})
		profile.history.resize(mini(24,profile.history.size()))
	profile.dungeon = {"id":id, "stage":0, "rounds":rounds, "target":target, "seed":seed_value, "stop":false}
	if seeded:
		profile.dungeon.challenge = seed_value
	var strategy := stage_strategy(profile)
	profile.report = {"prestige":profile.get("prestige",0), "id":id, "depth":strategy.get("depth",0), "trial":strategy.trial, "curses":strategy.curses, "clears":0, "retreats":0, "stages":0, "xp":0, "gold":0, "level":level,
		"end_level":level, "loot":{}, "sigils":[], "members":[], "failed":{}, "seconds":0, "rest_seconds":0, "attempt_seconds":0,
		"completed_seconds":0, "planned":0, "opponents":{}, "reason":""}
	if seeded:
		Challenges.begin(profile.report,seed_value,now)
	if not equipment.is_empty():
		profile.report.outfit = equipment
	_register_party(profile)
	_next(profile, now, [])
	return not profile.run.is_empty()


# Compare actual elapsed time for settled stages and rests. Exclude partial attempts
# from the average duration and win rate, but retain their earned rewards.
static func metrics(report: Dictionary) -> Dictionary:
	var attempts: int = report.clears + report.retreats
	var elapsed: int = report.seconds + report.get("rest_seconds", maxi(0, attempts - 1) * REST_SECONDS)
	var rate := 3600.0 / maxi(1, elapsed)
	var items := 0
	for id: String in report.loot:
		if Loot.ITEMS.has(id):
			items += int(report.loot[id])
	var result := {"attempts":attempts, "wins":report.clears, "level":report.level, "elapsed":elapsed,
		"win_rate":100.0 * report.clears / attempts if attempts else -1.0,
		"duration":float(report.get("completed_seconds", report.seconds)) / attempts if attempts else -1.0,
		"xp":report.xp * rate, "gold":report.gold * rate, "items":items * rate, "bosses":report.clears * rate}
	# ConfigFile serializes floats as text. Store stable precision for history.
	for key in ["win_rate","duration","xp","gold","items","bosses"]:
		result[key] = roundf(result[key] * 10000.0) / 10000.0
	return result


static func _register_party(profile: Dictionary) -> void:
	var members: Array = profile.report.members
	var indices := []
	for i in range(profile.party.size()):
		var hero: Dictionary = profile.party[i]
		var index := -1
		for j in range(members.size()):
			if members[j].slot == i and members[j].name == hero.name and members[j].build == hero.build:
				index = j
				break
		if index == -1:
			index = members.size()
			members.append({"name":hero.name, "slot":i, "build":hero.build, "damage":0, "taken":0, "healed":0, "support":0, "failed_saves":0})
		indices.append(index)
	profile.report.indices = indices


# The workshop and build codes use the player's plan, even during a challenge.
static func active_strategy(profile: Dictionary) -> Dictionary:
	return Tactics.strategy(profile.get("strategy", {}).merged({"tactic":profile.tactic},true))


static func stage_strategy(profile: Dictionary) -> Dictionary:
	var plan := active_strategy(profile)
	if profile.get("dungeon",{}).has("challenge"):
		var rules := challenge_rules(profile.dungeon.challenge)
		plan.depth = rules.depth
		plan.curses = [rules.curse]
	return plan


static func set_strategy(profile: Dictionary, strategy: Dictionary) -> void:
	var plan := Tactics.strategy(strategy)
	if profile.dungeon.is_empty():
		profile.tactic = plan.tactic
		profile.strategy = plan
	elif plan == active_strategy(profile):
		profile.dungeon.erase("next_strategy")
	else:
		profile.dungeon.next_strategy = plan


static func set_party(profile: Dictionary, party: Array) -> void:
	if party.is_empty():
		return
	if profile.dungeon.is_empty():
		profile.party = party
		profile.character = party[0]
		profile.build = party[0].build
	elif party == profile.party:
		profile.dungeon.erase("next_party")
	else:
		profile.dungeon.next_party = party


static func _apply_party(profile: Dictionary) -> void:
	if profile.dungeon.has("next_strategy"):
		profile.strategy = profile.dungeon.next_strategy
		profile.tactic = profile.strategy.tactic
		profile.dungeon.erase("next_strategy")
	if profile.dungeon.has("next_party"):
		profile.party = profile.dungeon.next_party
		profile.character = profile.party[0]
		profile.build = profile.character.build
		profile.dungeon.erase("next_party")


static func _next(profile: Dictionary, now: float, wounds: Array) -> void:
	var plan: Dictionary = profile.dungeon
	var route: Dictionary = ROUTES[plan.id]
	var site: String = route.sites[plan.stage]
	var boss: bool = plan.stage == route.sites.size() - 1
	var floor_data := {"strategy":stage_strategy(profile), "wounds":wounds, "depth":floori(plan.stage / 3.0), "boss":route.boss if boss else ""}
	if boss:
		floor_data.brief = route.brief
		floor_data.save = route.save
		floor_data.save_title = SAVES[route.save]
		floor_data.hazard = route.hazard
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.seed
	plan.seed = rng.randi()
	if plan.stage == 0:
		plan.budgets = {}
	if not plan.has("budgets"):
		plan.budgets = {}
	floor_data.budgets = plan.budgets
	floor_data.region = DungeonMap.generate(plan.id, plan.stage, plan.seed, floor_data.boss)
	profile.run = Expedition.simulate_party({}, profile.party, profile.tactic, Expedition.level_for(profile.xp),
		profile.training, plan.seed, now, site, floor_data, profile.get("prestige",0))
	profile.run.dungeon_id = plan.id
	if profile.run.success:
		profile.run.drops = Loot.drops(plan.seed, route.goods, boss)
		profile.run.drops.append_array(Loot.MonsterSets.drops(plan.seed, profile.run.get("kills", 0), boss, profile.party))
		if floor_data.strategy.trial == "citadel":
			var extra := Loot.citadel_drop(plan.seed,boss)
			if not extra.is_empty():
				profile.run.drops.append(extra)
		if boss:
			var challenge: int = floor_data.strategy.get("depth",0)
			if challenge:
				var serial: int = profile.get("serial",0)+1
				var unique := Loot.Heir.roll(Loot.ITEMS,plan.id,challenge,plan.seed,serial,profile.get("simulation",false))
				if not unique.is_empty():
					profile.serial = serial
					profile.run.drops.append(unique)
				for i in range(1 + floori(challenge / 3.0)):
					profile.run.drops.append("shard")
			var danger := Tactics.danger(floor_data.strategy.curses)
			for i in range(floori(danger / 2.0)):
				profile.run.drops.append("gem")


static func rule_usage(member: Dictionary, count := 0) -> String:
	var hits: Dictionary = member.get("rule_hits", {})
	var keys := hits.keys()
	if count:
		keys = range(1, count + 1)
	keys.sort()
	var parts := PackedStringArray()
	for key in keys:
		parts.append("#%d × %d" % [key, hits.get(key, 0)])
	return "   ".join(parts) if not parts.is_empty() else "—"


static func lineup(report: Dictionary) -> String:
	var classes := PackedStringArray()
	for member in report.get("members",[]):
		classes.append(Expedition.Characters.CLASSES[member.build].title)
	return " · ".join(classes)


static func history_key(report: Dictionary) -> String:
	var trial: String = report.get("trial","normal")
	var key: String = report.id if trial == "normal" else report.id + "_" + trial
	if report.get("depth",0) > 0:
		key += "_d%d" % report.depth
	if report.get("prestige",0) > 0:
		key += "_p%d" % report.prestige
	if report.has("challenge"):
		key += "_s" + str(report.challenge)
	var selected := Tactics.curses(report.get("curses"))
	return key if selected.is_empty() else key + "_" + "_".join(selected)


const SKIPS := Tactics.Orders.SKIPS


static func rule_diagnostics(hero: Dictionary) -> String:
	var audit: Dictionary = hero.get("audit",{})
	var lines := PackedStringArray()
	if hero.has("reasoning"):
		lines.append(hero.reasoning)
	var keys := audit.keys()
	keys.erase(0)
	keys.sort()
	for number in keys:
		var reasons := PackedStringArray()
		for key in SKIPS:
			if audit[number].has(key):
				reasons.append("%s × %d" % [SKIPS[key],audit[number][key]])
		lines.append("#%d · " % number + " · ".join(reasons))
	if audit.has(0):
		lines.append("Automatisk valg × %d" % audit[0])
	return "\n".join(lines)


static func encounter_summary(report: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in ["timeout","wipe","other"]:
		if report.get(key,0):
			var reason: String = {"timeout":"Rundegrense","wipe":"Alle falt","other":"Hindring på ruta"}[key]
			parts.append("%s × %d" % [reason,report[key]])
	if report.get("depth",0):
		parts.append("Dybde %d · Giftskade %d · Dybdeskår × %d" % [report.depth,report.get("poison",0),report.loot.get("shard",0)])
	if report.get("chains",0):
		parts.append("Fullførte kjeder × %d" % report.chains)
	if report.has("deepest_phase"):
		parts.append("Høyeste bossfase · %d" % report.deepest_phase)
	if report.has("weakness") or report.has("resists"):
		parts.append("Svakhet × %d · Motstand × %d" % [report.get("weakness",0),report.get("resists",0)])
	if report.get("enemy_heal",0):
		parts.append("Fienden helbredet · %d HP" % report.enemy_heal)
	if report.get("sales",0):
		parts.append("Automatisk salg · %d gull" % report.sales)
	if report.get("orders",0):
		parts.append("Lederordre avverget · %d / %d" % [report.get("stopped",0),report.orders])
		for id in Expedition.Bestiary.COMMANDS:
			if report.get("commands",{}).has(id):
				var stats: Array = report.commands[id]
				parts.append("%s %d/%d" % [Expedition.Bestiary.COMMANDS[id][0],stats[0],stats[1]])
	return "   ·   ".join(parts)


static func _merge_audit(hero: Dictionary, audit: Dictionary) -> void:
	if not hero.has("audit"):
		hero.audit = {}
	for number in audit:
		if number == 0:
			hero.audit[0] = int(hero.audit.get(0,0)) + audit[0]
			continue
		if not hero.audit.has(number):
			hero.audit[number] = {}
		var counts: Dictionary = hero.audit[number]
		for key in audit[number]:
			counts[key] = int(counts.get(key,0)) + audit[number][key]


static func mastery_usage(hero: Dictionary) -> String:
	var text := "Reaksjoner %d · Spart %d · Allerede brukt %d · Mangler åpning %d · Effekter %d · Brudd %d · Låser %d" % [
		hero.get("used",0), hero.get("held",0), hero.get("spent",0), hero.get("empty",0),
		hero.get("gifts",0), hero.get("breach",0), hero.get("unlocked",0)]
	for school in hero.get("schools",{}):
		text += " · %s × %d" % [Tactics.Options.Schools.ALL[school].title,hero.schools[school]]
	for id in hero.get("specials",{}):
		text += " · %s × %d" % [Tactics.ACTIONS[id],hero.specials[id]]
	if hero.get("secondary_technique",0):
		text += " · Ekstra teknikk %d" % hero.secondary_technique
	if hero.has("generated") or hero.has("cost"):
		text += " · Resonans +%d / −%d · Tapt %d" % [hero.get("generated",0),hero.get("cost",0),hero.get("overflow",0)]
	return text


static func history_text(profile: Dictionary) -> String:
	var key := history_key(profile.report)
	var lines := PackedStringArray()
	for row in profile.get("history",[]):
		if not row is Dictionary or row.get("key") != key or not row.get("metrics") is Dictionary:
			continue
		var m: Dictionary = row.metrics
		if m.get("attempts",0) > 0 and m.has_all(["level","wins","gold","bosses"]):
			lines.append("Nivå %d · %d/%d · %.1f gull/t · %.2f bosser/t" % [m.level,m.wins,m.attempts,m.gold,m.bosses])
		if lines.size() >= 6:
			break
	return "\n".join(lines)


static func _action_name(event: Dictionary) -> String:
	if event.has("discipline"):
		return Expedition.Discipline.MOVES[event.discipline][0]
	if event.has("rune"):
		return Tactics.Options.SPELLS[event.rune].title
	if event.has("extra"):
		return event.extra
	if event.has("medicine_degree"):
		return Tactics.ACTIONS.treat
	if event.has("move"):
		if event.move.begins_with("ascend_"):
			return Expedition.Prestige.CLASSES[event.move.trim_prefix("ascend_")].title
		return Tactics.ACTIONS.get(event.move,Tactics.Status.ORDERS.get(event.move,""))
	if event.get("cue") == "hero_attack":
		return "Kraftslag" if event.has("heavy") else "Våpenangrep"
	if event.has("reaction") and event.decision == "used":
		return Tactics.REACTIONS[event.reaction]
	return ""


static func _action_totals(hero: Dictionary, event: Dictionary, dealt: int, restored: int) -> void:
	var title := _action_name(event)
	if title.is_empty():
		return
	if not hero.has("actions"):
		hero.actions = {}
	if event.has("technique"):
		title += " + " + Expedition.Techniques.ALL[event.technique].title
	var totals: Dictionary = hero.actions.get(title,{"uses":0,"damage":0,"heal":0,"waste":0,"cost":0,"gain":0,"supply":0,"excess":0})
	totals.uses += 1
	totals.energy = int(totals.get("energy",0)) + event.get("charge_spent",0)
	totals.damage += dealt
	totals.heal += restored
	totals.waste += maxi(0,event.get("damage",0)-dealt)
	totals.excess += event.get("excess",0)
	totals.cost += event.get("cost",0)
	totals.gain += event.get("generated",0)
	totals.supply += int(event.has("supply"))
	hero.actions[title] = totals


static func action_text(hero: Dictionary) -> String:
	var lines := PackedStringArray()
	if hero.get("wet_bonus",0) > 0:
		lines.append("Våt · Ekstra lynskade +%d" % hero.wet_bonus)
	for title in hero.get("actions",{}):
		var counts: Dictionary = hero.actions[title]
		var line := "%s × %d" % [title,counts.uses]
		for key in ["damage","heal","waste","excess","supply"]:
			if counts[key]:
				line += " · %s %d" % [{"damage":"Skade gitt","heal":"Helbredet","waste":"Overskade","excess":"Overheling","supply":"Vers eller brygg"}[key],counts[key]]
		if counts.get("energy",0):
			line += " · Kraft −%d" % counts.energy
		if counts.cost or counts.gain:
			line += " · Resonans +%d / −%d" % [counts.gain,counts.cost]
		lines.append(line)
	return "\n".join(lines)


static func _contributions(report: Dictionary, run: Dictionary) -> void:
	var members := []
	for i: int in report.indices:
		members.append(report.members[i])
	if report.get("depth",0) != run.setup.get("depth",0):
		report.depth = 0
		report.trial = "mixed"
	if report.get("trial","normal") != run.setup.get("trial","normal") or report.get("curses",[]) != run.setup.get("curses",[]):
		report.curses = []
		report.trial = "mixed"
	for index in run.setup.get("audit",{}):
		_merge_audit(members[index],run.setup.audit[index])
	if not run.success:
		var reason: String = run.setup.get("failure","other")
		report[reason] = int(report.get(reason,0)) + 1
		var trace := PackedStringArray()
		var room: String = run.events.back().room
		for i in range(run.events.size()-2,-1,-1):
			var step: Dictionary = run.events[i]
			if step.room != room or trace.size() == 7:
				break
			trace.insert(0,"%ds · %s · %d HP" % [step.at,step.text,step.hp])
		report.last_failure = run.title + "\n" + "\n".join(trace)
	var previous: Array = run.events[0].party_hp
	var health := {}
	if run.setup.has("route_rule"):
		var hits: Dictionary = report.get("rule_hits", {})
		var index: int = run.setup.route_rule
		hits[index] = int(hits.get(index, 0)) + 1
		report.rule_hits = hits
	report.kills = int(report.get("kills", 0)) + int(run.get("kills", 0))
	for event: Dictionary in run.events:
		var dealt := 0
		var restored := 0
		if event.has("reasoning"):
			members[event.planner].reasoning = event.reasoning
		if event.get("wet_bonus",0) > 0:
			var source: Dictionary = members[event.soaked_by]
			source.wet_bonus = int(source.get("wet_bonus",0)) + event.wet_bonus
		if event.has("poison_damage"):
			report.poison = int(report.get("poison",0)) + event.poison_damage
		if event.has("chain"):
			report.chains = int(report.get("chains",0)) + 1
		if event.has("phase"):
			report.deepest_phase = maxi(report.get("deepest_phase",1),event.phase)
		if event.has("resisted"):
			var outcome := "resists" if event.resisted else "weakness"
			report[outcome] = int(report.get(outcome,0)) + 1
		if event.has("order_stopped"):
			if not report.has("commands"):
				report.commands = {}
			var stats: Array = report.commands.get(event.command,[0,0])
			stats[0] += int(event.order_stopped)
			stats[1] += 1
			report.commands[event.command] = stats
			report.orders = int(report.get("orders",0)) + 1
			report.stopped = int(report.get("stopped",0)) + int(event.order_stopped)
		if event.has("reaction"):
			var reactor: Dictionary = members[event.actor]
			reactor[event.decision] = int(reactor.get(event.decision,0)) + 1
		if event.has("gifts"):
			var source: Dictionary = members[event.actor]
			source.gifts = int(source.get("gifts",0)) + event.gifts.size()
			if not source.has("effects"):
				source.effects = {}
			for id in event.gifts:
				source.effects[id] = int(source.effects.get(id,0)) + 1
		if event.has("rule"):
			var hero: Dictionary = members[event.actor]
			var hits: Dictionary = hero.get("rule_hits", {})
			hits[event.rule] = int(hits.get(event.rule, 0)) + 1
			hero.rule_hits = hits
		if event.get("blocked", 0) > 0:
			var defender: Dictionary = members[event.target]
			defender.blocked = int(defender.get("blocked", 0)) + int(event.blocked)
		if event.get("excess", 0) > 0:
			var healer: Dictionary = members[event.actor]
			healer.excess = int(healer.get("excess", 0)) + int(event.excess)
		if event.has("medicine_degree") and not event.has("healing"):
			var medic: Dictionary = members[event.actor]
			medic.missed = int(medic.get("missed", 0)) + 1
		for key in ["generated","cost","overflow"]:
			if event.has(key):
				var source: Dictionary = members[event.actor]
				source[key] = int(source.get(key,0)) + int(event[key])
		for key in ["rune", "technique", "secondary_technique", "combo", "breach", "unlocked"]:
			if event.has(key):
				var member: Dictionary = members[event.actor]
				member[key] = int(member.get(key, 0)) + 1
		if event.has("enemy_heal"):
			health["%s:%d" % [event.room,event.foe]] = event.enemy_hp
			report.enemy_heal = int(report.get("enemy_heal",0)) + event.enemy_heal
		if event.get("cue") == "hero_attack":
			var foe := int(event.get("foe", 0))
			var key := "%s:%d" % [event.room, foe]
			var maximum: int = run.enemy_hp
			if run.setup.has("region"):
				maximum = run.setup.region.packs[event.room][foe].hp
			dealt = int(health.get(key, maximum)) - int(event.enemy_hp)
			members[event.actor].damage += dealt
			health[key] = event.enemy_hp
		if event.has("boss_save") and not event.boss_save:
			members[event.actor].failed_saves += 1
		if event.has("school"):
			var caster: Dictionary = members[event.actor]
			var counts: Dictionary = caster.get("schools",{})
			counts[event.school] = int(counts.get(event.school,0)) + 1
			caster.schools = counts
		if event.has("supply"):
			var actor: Dictionary = members[event.actor]
			var counts: Dictionary = actor.get("specials",{})
			counts[event.move] = int(counts.get(event.move,0)) + 1
			actor.specials = counts
		if event.has("move") or event.get("cue") == "rune_ward":
			members[event.actor].support += 1
		for i in range(previous.size()):
			var lost := int(previous[i]) - int(event.party_hp[i])
			if lost > 0:
				members[i].taken += lost
			elif lost < 0 and event.has("actor"):
				members[event.actor].healed -= lost
				restored -= lost
		if event.has("actor"):
			_action_totals(members[event.actor],event,dealt,restored)
		previous = event.party_hp


static func _collect(profile: Dictionary, run: Dictionary, boss: bool, rewards := {}) -> void:
	var report: Dictionary = profile.report
	for id: String in run.get("drops", []):
		var item: Dictionary = Loot.ITEMS.get(id,{})
		if item.has("class_set"):
			profile.discoveries[id] = int(profile.discoveries.get(id, 0)) + 1
		if item.has("serial"):
			profile.discoveries[item.base] = int(profile.discoveries.get(item.base,0))+1
			var operation := Loot.Heir.decide(profile,item)
			if operation != "keep":
				profile.stock[id] = 1
				if Loot.trade(profile,operation,id):
					run.events.back().text += " · "+Loot.Heir.TITLES[operation]+" · "+item.title
					if operation == "sell":
						report.sales = int(report.get("sales",0))+Loot.value(id)
					if operation == "salvage":
						report.loot.shard = int(report.loot.get("shard",0))+item.tier
					if operation != "lock":
						continue
				profile.stock.erase(id)
		if profile.get("autosell",false) and Loot.ITEMS.get(id,{}).get("tier",0) == 1 and profile.stock.get(id,0) > 0:
			var gold := Loot.value(id)
			profile.gold += gold
			report.sales = int(report.get("sales",0)) + gold
			run.events.back().text += " · Solgt automatisk · %s +%d gull" % [Loot.title(id),gold]
			continue
		profile.stock[id] = int(profile.stock.get(id, 0)) + 1
		if rewards.has("finds"):
			rewards.finds += 1
		Guild.kept(profile,id)
		report.loot[id] = int(report.loot.get(id, 0)) + 1
		run.events.back().text += " Funn · " + Loot.title(id) + "."
	if boss:
		var wins: String = "wins_" + report.id
		profile.records[wins] = int(profile.records.get(wins,0)) + 1
		if report.has("challenge"):
			profile.records.challenges = int(profile.records.get("challenges",0)) + 1
		var danger := Tactics.danger(run.setup.get("curses",[]))
		var key: String = report.id + "_" + run.setup.get("trial","normal")
		if danger > int(profile.records.get(key,0)):
			profile.records[key] = danger
			run.events.back().text += " Ny rekord · Fare %d." % danger
		for id: String in ROUTES[report.id].sigils:
			if not profile.sigils.has(id):
				profile.sigils.append(id)
				report.sigils.append(id)
				run.events.back().text += " Nytt segl · " + Tactics.SIGILS[id].title + "."
				break


static func rest_seconds(profile: Dictionary) -> int:
	return REST_SECONDS - 5 * int(profile.get("clinic",0))


static func _rest(profile: Dictionary, now: float) -> void:
	var last: Dictionary = profile.last_run
	var ending: Dictionary = last.events.back()
	var message := "Langhvile · Gruppa samler krefter. Neste forsøk starter med full helse."
	profile.run = {"rest":true, "title":"Langhvile", "location":last.location, "party":last.party,
		"member_hp":last.member_hp, "max_hp":last.max_hp, "started_at":now, "duration":rest_seconds(profile),
		"events":[{"at":0, "room":"entrance", "party_hp":ending.party_hp, "hp":ending.hp, "text":ending.text + "\n" + message}]}


static func request_stop(profile: Dictionary) -> void:
	if profile.dungeon.is_empty():
		return
	if profile.run.get("rest", false):
		_apply_party(profile)
		profile.run = {}
		profile.dungeon = {}
		profile.report.reason = "Stoppet under langhvile"
		if not profile.get("guild",{}).is_empty():
			if not profile.guild.get("switching",false):
				Guild.log_step(profile,profile.report.reason)
			Guild.finish(profile,profile.report.reason)
	else:
		profile.dungeon.stop = not profile.dungeon.stop


# The previous deadline is the next departure, even when resolving many floors offline.
# Caller persists the entire batch, including the next timeline, as one snapshot.
static func advance(profile: Dictionary, now: float, limit := 32, rewards := {}) -> int:
	var count := 0
	while count < limit and not profile.run.is_empty():
		var deadline := float(profile.run.started_at) + float(profile.run.duration)
		if now < deadline:
			break
		if profile.run.get("rest", false):
			profile.field_seconds = profile.get("field_seconds",0)+profile.run.duration
			if not profile.get("guild",{}).get("switching",false):
				profile.report.rest_seconds = int(profile.report.get("rest_seconds", 0)) + int(profile.run.duration)
			var guild: Dictionary = profile.get("guild",{})
			if not guild.is_empty():
				Guild.labor(profile,profile.run.duration)
				var switching := guild.erase("switching")
				if not switching:
					var task: Dictionary = guild.rows[guild.index]
					Guild.produce(profile,task)
					if Guild.progress(profile,task) >= task.amount:
						profile.report.reason = "Oppdragsmål nådd"
						Guild.log_step(profile,profile.report.reason)
						switching = true
				if switching:
					var next_seed: int = profile.dungeon.seed
					profile.run = {}
					profile.dungeon = {}
					guild.index += 1
					_dispatch(profile,next_seed,deadline)
					count += 1
					continue
			_apply_party(profile)
			_register_party(profile)
			_next(profile, deadline, [])
			count += 1
			continue
		if not Expedition.resolve(profile, now):
			break
		count += 1
		var plan: Dictionary = profile.dungeon
		if plan.is_empty():
			if rewards.has("finds") and profile.last_run.success:
				rewards.missions = 1
				for event in profile.last_run.get("events",[]):
					if event.has("bonus"):
						rewards.finds += 1
			break
		var run: Dictionary = profile.last_run
		var report: Dictionary = profile.report
		report.stages += 1
		profile.field_seconds = profile.get("field_seconds",0)+run.duration
		report.seconds += run.duration
		report.attempt_seconds = int(report.get("attempt_seconds", 0)) + int(run.duration)
		report.xp += run.xp
		report.gold += run.gold
		report.end_level = Expedition.level_for(profile.xp)
		_contributions(report, run)
		if plan.has("challenge"):
			Challenges.track(report,run)
		var boss: bool = plan.stage == ROUTES[plan.id].sites.size() - 1
		var wounds := []
		if run.success:
			_collect(profile, run, boss, rewards)
			if rewards.has("finds"):
				var key := "routes" if boss else "stages"
				rewards[key] = rewards.get(key,0) + 1
			if boss:
				report.clears += 1
			else:
				for i in range(run.member_hp.size()):
					wounds.append(null if run.events.back().party_hp[i] <= 0 else int(run.member_hp[i]) - int(run.events.back().party_hp[i]))
		else:
			report.retreats += 1
			report.failed[run.title] = int(report.failed.get(run.title, 0)) + 1
			_record_opponents(report, run)
		var threshold := int(profile.get("strategy", {}).get("retreat", 0))
		var withdraw: bool = not boss and run.success and threshold > 0 and run.events.back().hp * 100 <= run.max_hp * threshold
		if withdraw:
			report.retreats += 1
			report.planned = int(report.get("planned", 0)) + 1
			run.events.back().text += " · Planlagt retrett"
		plan.stage = 0 if boss or not run.success or withdraw else plan.stage + 1
		if plan.stage == 0:
			report.completed_seconds = int(report.get("completed_seconds", 0)) + int(report.attempt_seconds)
			report.attempt_seconds = 0
		var scheduled: bool = not profile.get("guild",{}).is_empty()
		var met := scheduled and Guild.settle(profile,run)
		if plan.stop:
			report.reason = "Stoppet etter etappen"
		elif met:
			report.reason = "Oppdragsmål nådd"
		elif plan.target > 0 and report.end_level >= plan.target:
			report.reason = "Nivåmålet nådd"
		elif plan.rounds > 0 and report.clears + report.retreats >= plan.rounds:
			report.reason = "Alle forsøk brukt"
		if not report.reason.is_empty():
			if plan.has("challenge"):
				Challenges.finish(profile,run)
			if scheduled:
				Guild.log_step(profile,report.reason)
				if met and not plan.stop and profile.guild.index+1 < profile.guild.rows.size():
					profile.guild.switching = true
					_rest(profile,deadline)
					continue
				Guild.finish(profile,"Laugsplan fullført" if met and not plan.stop else report.reason)
			_apply_party(profile)
			profile.dungeon = {}
			break
		if plan.stage == 0:
			_rest(profile, deadline)
		else:
			_next(profile, deadline, wounds)
	return count


static func _record_opponents(report: Dictionary, run: Dictionary) -> void:
	# Attribute defeat to the surviving encounter, not necessarily the last attacker.
	var packs: Dictionary = run.setup.get("region", {}).get("packs", {})
	var room: String = run.events.back().room
	var defeated := {}
	for event: Dictionary in run.events:
		if event.room == room and event.get("cue") == "hero_attack" and event.enemy_hp == 0:
			defeated[event.get("foe", 0)] = true
	var opponents: Dictionary = report.get("opponents", {})
	var names := []
	for i in range(packs.get(room, []).size()):
		var title: String = packs[room][i].name
		if not defeated.has(i) and not names.has(title):
			opponents[title] = int(opponents.get(title, 0)) + 1
			names.append(title)
	report.opponents = opponents
