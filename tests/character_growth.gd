extends SceneTree

const Characters = preload("res://game/characters.gd")
const Options = preload("res://game/build_options.gd")
const Expedition = preload("res://game/expedition.gd")
const Adventures = preload("res://game/adventures.gd")
const Locations = preload("res://game/locations.gd")
const ProfileStore = preload("res://game/profile_store.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_attributes()
	_check_advancement()
	_check_remaster_levels()
	_check_encounters()
	await _check_workshop()
	print("Character growth checks: %d failures" % failures)
	quit(int(failures > 0))


func _check_attributes() -> void:
	var fighter := Expedition.stats("fighter", 5, [])
	var strong := Expedition.stats("fighter", 5, [], "", {"growth": {"attribute_5": "strength"}})
	_require(strong.strike == fighter.strike + 1 and strong.damage_bonus == fighter.damage_bonus + 1
		and strong.athletics == fighter.athletics + 1 and strong.strike_attribute == "strength",
		"STR drives a fighter's sword and Athletics")
	var rogue := Expedition.stats("rogue", 5, [])
	var nimble := Expedition.stats("rogue", 5, [], "", {"growth": {"attribute_5": "dexterity"}})
	_require(nimble.strike == rogue.strike + 1 and nimble.damage_bonus == rogue.damage_bonus
		and nimble.thievery == rogue.thievery + 1 and nimble.reflex == rogue.reflex + 1
		and nimble.armor == rogue.armor + 1 and nimble.strike_attribute == "dexterity",
		"DEX drives finesse attack accuracy, lockpicking, Reflex and light defense")
	var in_mail := Expedition.stats("rogue", 5, [], "", {"armor_kit": "mail"})
	var nimble_in_mail := Expedition.stats("rogue", 5, [], "", {"armor_kit": "mail", "growth": {"attribute_5": "dexterity"}})
	_require(in_mail.armor_dex == 2 and nimble_in_mail.armor == in_mail.armor and nimble_in_mail.reflex == in_mail.reflex + 1,
		"heavy armor caps DEX in defense without reducing Reflex")
	var archer := Expedition.stats("ranger", 5, [])
	var stronger_archer := Expedition.stats("ranger", 5, [], "", {"boost": "strength"})
	var steadier_archer := Expedition.stats("ranger", 5, [], "", {"growth": {"attribute_5": "dexterity"}})
	_require(archer.damage_bonus == 0 and stronger_archer.damage_bonus == 0 and steadier_archer.damage_bonus == 0
		and archer.strike == stronger_archer.strike and steadier_archer.strike == archer.strike + 1,
		"DEX is added to a bow's attack, with ability-independent damage")
	var warden := Expedition.stats("warden", 1, [])
	var hardy := Expedition.stats("warden", 1, [], "", {"boost": "constitution"})
	_require(hardy.hp == warden.hp + 2 and hardy.fortitude == warden.fortitude + 1,
		"CON increases defender health and Fortitude")
	var caster := Expedition.stats("runecaster", 5, [])
	var clever := Expedition.stats("runecaster", 5, [], "", {"growth": {"attribute_5": "intelligence"}})
	_require(clever.spell_attack == caster.spell_attack + 1 and clever.strike == caster.strike
		and clever.arcana == caster.arcana + 1 and clever.crafting == caster.crafting + 1,
		"INT increases rune accuracy and lore rather than staff accuracy")
	var doctor := Expedition.stats("medic", 1, [])
	var wise := Expedition.stats("medic", 1, [], "", {"boost": "wisdom"})
	_require(wise.medicine == doctor.medicine + 1 and wise.will == doctor.will + 1
		and wise.strike == doctor.strike and Characters.CLASSES.medic.key == "wisdom",
		"WIS governs treatment and Will without adding weapon accuracy")
	_require(not Characters.create("Siv", "medic", "", {"boost": "wisdom"}).is_empty(),
		"medics saved with a WIS boost remain valid")
	var envoy := Expedition.stats("warden", 1, [], "trader", {"path": "watch"})
	var charming := Expedition.stats("warden", 1, [], "trader", {"path": "watch", "boost": "charisma"})
	_require(envoy.parley and charming.diplomacy == envoy.diplomacy + 1 and charming.strike == envoy.strike,
		"CHA drives negotiations for the Warden's guard-post path")


func _check_advancement() -> void:
	for build: String in Characters.CLASSES:
		var preset := Characters.example(build)
		_require(Characters.creation_complete(preset) and Characters.available_choices(preset, 1) == 0, build + " has a complete level-one example")
		for level in range(1, Options.LAST_LEVEL + 1):
			var calculated := Expedition.stats(build, level, [], preset.background, preset)
			_require(calculated.attributes.size() == 6 and calculated.skill_ranks.size() == 10
				and calculated.has("fortitude") and calculated.has("reflex") and calculated.has("will"), build + " has a full sheet")
	_require(Characters.starter_party().size() == Characters.PARTY_LIMIT, "the roster holds four characters")
	_require(Characters.create("Berg", "rogue", "", {"origin":"woodland", "heritage":"stonekin"}).is_empty(),
		"heritage belongs to the chosen origin")
	_require(Characters.create("Berg", "rogue", "", {"path":"wall"}).is_empty(), "class path belongs to the chosen class")
	_require(Characters.create("Sol", "runecaster", "", {"spell_a":"sigil", "spell_b":"sigil"}).is_empty(),
		"same preparation cannot be used twice")

	var specialist := Characters.create("Nål", "rogue", "trader", {"origin":"woodland", "kit":"lock_kit", "growth": {
		"train_a":"medicine", "train_b":"medicine", "origin_1":"cliff_blood", "class_1":"ghost_hands",
		"archetype_2":"lock_study", "skill_2":"speak_first", "rank_3":"thievery", "general_3":"rugged",
		"skill_4":"needle_eye", "class_4":"lock_master", "rank_5":"thievery", "attribute_5":"wisdom",
		"attribute_5b":"wisdom", "attribute_5c":"charisma", "rank_7":"thievery", "rank_9":"thievery",
		"class_10":"agile_recovery", "general_7":17,
	}})
	var first := Expedition.stats(specialist.build, 1, [], specialist.background, specialist)
	var fourth := Expedition.stats(specialist.build, 4, [], specialist.background, specialist)
	var fifth := Expedition.stats(specialist.build, 5, [], specialist.background, specialist)
	var tenth := Expedition.stats(specialist.build, 10, [], specialist.background, specialist)
	_require(first.skill_ranks.thievery == 1 and not first.parley and first.lock_progress == 0, "future feats do not apply early")
	_require(fourth.skill_ranks.thievery == 2 and fourth.parley and fourth.lock_progress == 2, "valid archetype and ranked skill feats apply")
	_require(fifth.attributes.wisdom == 1 and fifth.attributes.charisma == 1 and fifth.skill_ranks.thievery == 2,
		"boosts are distinct and master rank unlocks after level five")
	_require(tenth.skill_ranks.thievery == 3 and tenth.attack_penalty == 2, "higher ranks and talents affect gameplay")
	for invalid in ["train_b", "origin_1", "rank_5", "attribute_5b", "rank_9", "general_7"]:
		_require(not specialist.growth.has(invalid), "invalid or incompatible choice removed: " + invalid)
	specialist.growth.erase("archetype_2")
	var altered := Characters.roster([specialist])
	_require(not altered[0].growth.has("class_4") and altered[0].growth.has("skill_4"), "only dependent choices are pruned")
	var lock_apprentice := Characters.create("Dirk", "fighter", "miner", {"growth": {"archetype_2":"lock_study"}})
	var apprentice_sheet := Expedition.stats("fighter", 2, [], "miner", lock_apprentice)
	_require(apprentice_sheet.can_pick_locks and apprentice_sheet.skill_ranks.thievery == 1, "archetype grants tools and training")


func _check_remaster_levels() -> void:
	var hero := Characters.example("rogue")
	var start := Characters.advancement(hero, 1)
	_require(start.attributes.dexterity == 4 and start.attributes.values().reduce(func(sum: int, value: int) -> int: return sum + value, 0) == 9,
		"ancestry, background, class and four free boosts combine at first level")
	_require(start.training_limit == 4 and start.choices.has("train_d") and not start.choices.has("train_e"),
		"starting INT and duplicate background training expand only the level-one budget")
	hero.growth.merge({"attribute_5": "dexterity", "attribute_5b": "dexterity", "attribute_5c": "intelligence",
		"attribute_10": "dexterity", "attribute_15": "dexterity", "attribute_20": "dexterity",
		"rank_2": "thievery", "rank_3": "thievery", "rank_5": "thievery", "rank_7": "thievery",
		"rank_13": "thievery", "rank_15": "thievery", "class_2": "lock_study", "class_4": "lock_master",
		"origin_13": "cold_veins", "general_11": "storm_blood", "class_20": "final_form"}, true)
	var low := Characters.advancement(hero, 5)
	_require(low.partial.has("dexterity") and low.attributes.dexterity == 4 and not low.choices.has("attribute_5b"),
		"first boost above +4 is partial and an ability can only be boosted once at a milestone")
	_require(low.training_limit == start.training_limit and low.attributes.intelligence > start.attributes.intelligence,
		"level-five INT changes skills without turning into extra retroactive training choices")
	_require(Characters.advancement(hero, 10).attributes.dexterity == 5,
		"two separate milestones complete the first increase above +4")
	var peak := Characters.advancement(hero, 20)
	_require(peak.attributes.dexterity == 6 and not peak.partial.has("dexterity"), "level twenty completes the second pair")
	_require(peak.ranks.thievery == 4 and not peak.choices.has("rank_2") and not peak.choices.has("rank_5")
		and not peak.choices.has("rank_13") and peak.choices.has("rank_15"), "expert, master and legendary unlock at 3, 7 and 15")
	_require(peak.choices.class_2 == "lock_study" and peak.choices.class_4 == "lock_master"
		and peak.choices.general_11 == "storm_blood" and peak.choices.origin_13 == "cold_veins"
		and peak.choices.class_20 == "final_form", "class, ancestry, general and dedication choices stay available at earned levels")
	var fighter := Characters.example("fighter")
	var junior := Expedition.stats("fighter", 1, [], fighter.background, fighter)
	var senior := Expedition.stats("fighter", 13, [], fighter.background, fighter)
	var per_level: int = Characters.CLASSES.fighter.hp + junior.attributes.constitution
	_require(junior.weapon_rank == 2 and senior.weapon_rank == 4 and senior.proficiency.armor == 2
		and senior.hp - junior.hp == per_level * 12, "class weapon, armor and health progression happens automatically")
	var caster := Characters.example("runecaster")
	caster.spell_c = "stone_veil"
	caster.spell_d = "dawn_script"
	var fifth := Expedition.stats("runecaster", 5, [], caster.background, caster)
	var seventh := Expedition.stats("runecaster", 7, [], caster.background, caster)
	var twentieth := Expedition.stats("runecaster", 20, [], caster.background, caster)
	_require(not fifth.spells.has("stone_veil") and seventh.spells.has("stone_veil") and seventh.proficiency.spell == 2
		and twentieth.spells.has("dawn_script") and twentieth.rune_rank == 10 and twentieth.proficiency.spell == 4,
		"higher runes need both an open preparation slot and the required spell rank")
	_require(Expedition.level_for(0) == 1 and Expedition.level_for(1800) == 19
		and Expedition.level_for(1900) == 20 and Expedition.level_for(90_000) == 20, "earned levels cap at twenty")
	var profile := ProfileStore.fresh()
	profile.xp = 199
	profile.run = {"xp": 1, "gold": 5, "started_at": 0.0, "duration": 1, "events": [{"text": "Ferdig."}]}
	_require(Expedition.resolve(profile, 1.0) and profile.last_run.level_gained == 3
		and "Nivå 3" in profile.last_run.events[0].text and not Expedition.resolve(profile, 1.0),
		"earned levels are tracked and announced on settlement once")


func _check_encounters() -> void:
	var warden := Characters.example("warden")
	var caster := Characters.example("runecaster")
	caster.spell_b = "sigil"
	var ranger := Characters.create("Rast", "ranger", "trader", {"path":"liaison", "boost":"charisma", "gear":"trail_kit", "focus":"survival"})
	var party := [warden, caster, ranger]
	var adventure: Dictionary = Locations.get_location("furukammen").quest
	var negotiated := false
	var magic := false
	var warded := false
	var spotted := false
	var healing := false
	for seed_value in range(120):
		var run := Expedition.simulate_party(adventure, party, "bold", 1, [], seed_value, 10.0, "furukammen")
		var cast_count := {}
		var safe := false
		var attacked := false
		for event: Dictionary in run.events:
			if event.get("rune") == "sparkneedle":
				_require(event.actor == 1 and event.has("enemy_hp"), "rune attacks amend the enemy timeline")
				magic = magic or event.damage > 0
			if event.get("rune") == "sigil":
				warded = warded or event.cue == "rune_ward"
			if event.has("rune"):
				_require(not cast_count.has(event.rune), "each rune is spent only once")
				cast_count[event.rune] = true
			safe = safe or "Trygg passasje" in event.text
			attacked = attacked or event.get("cue") == "hero_attack"
			spotted = spotted or ("ruteprøver" in event.text and event.actor == 2)
		if safe:
			_require(not attacked and run.success, "successful diplomacy avoids combat and completes the adventure")
			negotiated = true
		var rescue_party := [Characters.example("warden"), Characters.example("runecaster")]
		var rescue := Expedition.simulate_party(Adventures.DEFAULT, rescue_party, "bold", 1, [], seed_value, 10.0)
		for event: Dictionary in rescue.events:
			healing = healing or (event.get("rune") == "warm_stitch" and event.cue == "treatment" and event.target == 0)
		if negotiated and magic and warded and spotted and healing:
			break
	_require(negotiated and magic and warded and spotted and healing, "scouting %s, diplomacy %s, damage %s, ward %s, healing %s" % [spotted, negotiated, magic, warded, healing])


func _check_workshop() -> void:
	var path := "user://growth-%d.cfg" % OS.get_process_id()
	var candidate := ProfileStore.fresh()
	candidate.xp = 400
	candidate.party = [Characters.example("runecaster")]
	_require(ProfileStore.write(candidate, path) == OK, "write starting profile")
	var game = load("res://game/main.tscn").instantiate()
	game.profile_path = path
	root.add_child(game)
	await process_frame
	var view = game._character_sheet
	_require(view != null and view._stats == Expedition.stats("runecaster", 5, [], candidate.party[0].background, candidate.party[0]),
		"the standalone sheet uses the expedition's character values")
	view._pick_tab(3)
	view._pick_progress(4)
	view._request_workshop(3, 4)
	var setup = game._setup
	_require(setup._step == 3 and setup._level_filter == 4, "the chosen milestone opens the same workshop level")
	setup._change("spell_b", "sigil")
	setup._change_growth("class_2", "deep_ember")
	setup._change_growth("class_4", "cross_sigil")
	setup._change_growth("rank_3", "arcana")
	setup._change_growth("skill_4", "rune_thread")
	setup._change_growth("attribute_5", "charisma")
	setup._apply.pressed.emit()
	_require(game._setup == null and game._character_sheet != null, "applying a draft returns to the sheet")
	var loaded := ProfileStore.read(path)
	var caster: Dictionary = loaded.party[0]
	_require(caster.spell_b == "sigil" and caster.growth.class_4 == "cross_sigil"
		and caster.growth.skill_4 == "rune_thread" and caster.growth.attribute_5 == "charisma",
		"new user choices survive a write and reload")
	game._character_sheet._edit.pressed.emit()
	game._setup._change("origin", "highland")
	var updated: Dictionary = game._setup._drafts[0]
	_require(not updated.has("heritage") and not updated.growth.has("origin_1") and updated.growth.has("class_4"),
		"changing origin clears only incompatible heritage and talents")
	game.free()
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(path+".bak")


func _require(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
