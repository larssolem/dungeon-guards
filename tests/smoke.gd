extends SceneTree

const Characters = preload("res://game/characters.gd")
const Models = preload("res://game/models.gd")
const Rules = preload("res://game/rules.gd")
const Expedition = preload("res://game/expedition.gd")
const Adventures = preload("res://game/adventures.gd")
const ProfileStore = preload("res://game/profile_store.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_require(Rules.degree(14, 6, 10) == Rules.Degree.CRITICAL_SUCCESS, "DC + 10")
	_require(Rules.degree(2, 3, 15) == Rules.Degree.CRITICAL_FAILURE, "DC - 10")
	_require(Rules.degree(20, 0, 25) == Rules.Degree.SUCCESS, "natural 20 shifts up")
	_require(Rules.degree(1, 14, 15) == Rules.Degree.FAILURE, "natural 1 shifts down")
	_require(Rules.proficiency(3, 0) == 0, "untrained")
	_require(Rules.proficiency(3, 2) == 7, "expert")

	var mine := Adventures.DEFAULT.duplicate()
	var sneak := Expedition.simulate(mine, "rogue", "careful", 1, [], 444, 100.0)
	var repeat := Expedition.simulate(mine, "rogue", "careful", 1, [], 444, 100.0)
	var rush := Expedition.simulate(mine, "fighter", "bold", 1, [], 444, 100.0)
	_require(sneak == repeat, "same build and seed produce same timeline")
	_require(sneak.events[2].room == "quiet", "sneak takes ventilation route")
	_require(rush.events[2].room == "direct", "fighter takes main passage")

	var locked := Expedition.simulate(mine, "fighter", "careful", 2, [], 444, 100.0)
	var trained := Expedition.simulate(mine, "fighter", "careful", 2, ["tools"], 444, 100.0)
	_require(locked.events[2].room == "direct", "untrained fighter cannot pick the lock")
	_require(trained.events[2].room == "quiet", "training opens the alternate route")
	var base := Expedition.stats("fighter", 2, [])
	var improved := Expedition.stats("fighter", 2, ["weapon", "armor"])
	_require(improved.strike == base.strike + 1 and improved.armor == base.armor + 1, "upgrade modifiers")
	_require(Expedition.stats("fighter", 2, [], "miner").athletics == base.athletics + 1, "background bonus")
	_require(Characters.create("  ", "rogue", "scout").is_empty(), "blank character name rejected")
	_require(Characters.example("rogue").build == "rogue" and Characters.example("fighter").build == "fighter", "one example for each playable class")

	mine.quiet_trial = "ledge"
	mine.direct_trial = "rubble"
	_require(Adventures.validated(mine) == mine, "GM adventure is accepted")
	var generated := Expedition.simulate(mine, "rogue", "careful", 1, [], 22, 100.0)
	_require(generated.events[3].text.begins_with("Akrobatikk"), "GM-selected encounter runs")
	mine.direct_trial = "cave_rat"
	var rat_run := Expedition.simulate(mine, "fighter", "bold", 2, [], 12, 100.0)
	_require(rat_run.direct_trial == "cave_rat", "generated creature survives in saved timeline")
	var first_hit: Dictionary = rat_run.events[3]
	_require(first_hit.get("cue") == "hero_attack" and first_hit.has("enemy_hp"), "enemy health and attack cue")
	_require(first_hit.enemy_hp == maxi(0, int(rat_run.enemy_hp) - int(first_hit.damage)),
		"attack animation gets the damage resolved by the combat rules")
	for build in ["fighter", "guard"]:
		var model := Models.instance(build)
		root.add_child(model)
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_require(player != null, build + " imports with an animation player")
		if player:
			for clip in ["idle", "walk", "strike", "recoil", "fall"]:
				_require(player.has_animation(clip), build + " supplies " + clip)
		model.free()
	mine.quiet_trial = "made_up"
	_require(Adventures.validated(mine).is_empty(), "unknown GM encounter rejected")
	mine = Adventures.DEFAULT.duplicate()
	mine.ending = "a".repeat(250)
	_require(Adventures.validated(mine).is_empty(), "overlong narrative rejected")

	var specialist := Characters.create("Siv", "medic", "herbalist", {
		"origin": "highland", "boost": "constitution", "focus": "acrobatics", "kit": "treatment_kit",
	})
	var sheet := Expedition.stats(specialist.build, 1, [], specialist.background, specialist)
	var foundation := Expedition.stats("medic", 1, [], "herbalist")
	_require(sheet.hp == foundation.hp + 4 and sheet.acrobatics == foundation.acrobatics + 1
		and sheet.heal == 5, "sheet choices change simulation values")
	_require(Characters.create("Siv", "medic", "herbalist", {"kit": "heavy_sword"}).is_empty(),
		"incompatible equipment cannot be saved")
	var party := Characters.starter_party()
	var attackers_exercised := {}
	var group_used_healing := false
	var group_used_defender := false
	var group_used_scout := false
	for seed_value in range(100):
		var group := Expedition.simulate_party(Adventures.DEFAULT, party, "bold", 1, [], seed_value, 0.0)
		for event: Dictionary in group.events:
			_require(event.party_hp.size() == 4, "party timeline has health for every member")
			if event.get("cue") == "hero_attack":
				attackers_exercised[event.actor] = true
			elif event.get("cue") == "enemy_attack":
				group_used_defender = group_used_defender or event.target == 2
			elif event.get("cue") == "treatment":
				group_used_healing = group_used_healing or (event.actor == 3 and event.target == 2
					and event.get("medicine_degree", 0) >= Rules.Degree.SUCCESS and "Medisin" in event.text)
		var stealth_group := Expedition.simulate_party(Adventures.DEFAULT, party, "careful", 1, [], seed_value, 0.0)
		group_used_scout = group_used_scout or (stealth_group.scout == 0 and stealth_group.events.any(func(event: Dictionary) -> bool: return event.room == "quiet"))
		if attackers_exercised.size() == 4 and group_used_healing and group_used_defender and group_used_scout:
			break
	_require(attackers_exercised.size() == 4 and group_used_healing and group_used_defender and group_used_scout, "scout, defender, four combatants and healing are exercised")

	var save_path := "user://smoke-%d.cfg" % OS.get_process_id()
	var legacy_path := "user://legacy-%d.cfg" % OS.get_process_id()
	var old_profile := ProfileStore.fresh()
	old_profile.erase("character")
	old_profile.build = "fighter"
	old_profile.xp = 215
	old_profile.training = ["tools"]
	_require(ProfileStore.write(old_profile, legacy_path) == OK, "write old format")
	var migrated := ProfileStore.read(legacy_path)
	_require(migrated.character.build == "fighter" and migrated.character.background == ""
		and migrated.xp == 215 and migrated.training.has("tools"), "legacy save and stats preserved")
	DirAccess.remove_absolute(legacy_path)

	var scene = load("res://game/main.tscn").instantiate()
	scene.profile_path = save_path
	root.add_child(scene)
	await process_frame
	_require(scene._setup != null and not scene._game_ui.visible, "character selection is first screen")
	scene._setup._custom.pressed.emit()
	scene._setup._name_input.text = "Asta Gruveli"
	scene._setup._rename("Asta Gruveli")
	scene._setup._change("build", "fighter")
	scene._setup._change("background", "miner")
	scene._setup._change("kit", "heavy_sword")
	_require(scene._setup._apply.disabled, "a new character needs complete level-one choices")
	scene._setup._fill_start()
	scene._setup._pick_slot(1)
	scene._setup._custom.pressed.emit()
	_require(scene._setup._apply.disabled, "an unnamed occupied draft cannot be saved")
	scene._setup._rename("Bjørg Berg")
	scene._setup._change("build", "warden")
	scene._setup._fill_start()
	scene._setup._apply.pressed.emit()
	_require(scene._setup == null and scene._game_ui.visible, "saving the party opens play")
	var saved_character := ProfileStore.read(save_path)
	_require(saved_character.party.size() == 2 and saved_character.character.name == "Asta Gruveli"
		and saved_character.character.background == "miner" and saved_character.character.kit == "heavy_sword",
		"custom party and loadout persisted")
	scene._tactic.select(1)
	scene._tactic.item_selected.emit(1)
	scene._depart.pressed.emit()
	var running := ProfileStore.read(save_path)
	_require(not running.run.is_empty(), "start button persists in-flight expedition")
	_require(scene._depart.disabled and not scene._character_button.disabled, "sheet stays accessible mid-trip")
	scene._character_button.pressed.emit()
	var active_sheet = scene._character_sheet
	_require(active_sheet != null and active_sheet._edit.disabled and scene._setup == null, "active roster is read-only")
	var expedition_hp: int = running.run.events[0].party_hp[0]
	_require(active_sheet._health_bar.value == expedition_hp and active_sheet._health_bar.max_value == running.run.member_hp[0],
		"the sheet shows health from the active timeline")
	active_sheet._continue.pressed.emit()
	_require(not scene._activity.visible, "expedition starts with the log folded away")
	scene._log_toggle.toggled.emit(true)
	_require(scene._activity.visible, "expedition log can be expanded while playing")
	_require(not Expedition.resolve(running, running.run.started_at), "no reward before deadline")
	_require(running.run.xp in [1, 12, 15], "a first trip only earns part of a level")
	running.xp = Expedition.XP_PER_LEVEL - 1
	var expected_xp: int = running.xp + running.run.xp
	var expected_gold: int = running.run.gold
	running.run.started_at -= running.run.duration + 10
	_require(ProfileStore.write(running, save_path) == OK, "store updated timestamp")
	scene.free()

	var resumed = load("res://game/main.tscn").instantiate()
	resumed.profile_path = save_path
	root.add_child(resumed)
	await process_frame
	var paid := ProfileStore.read(save_path)
	_require(paid.run.is_empty() and paid.xp == expected_xp and paid.gold == expected_gold, "offline catch-up")
	_require(not Expedition.resolve(paid, Time.get_unix_time_from_system()), "no double reward")
	_require(resumed._character_sheet != null and resumed._setup == null, "existing character opens the sheet")
	resumed._character_sheet._continue.pressed.emit()
	_require(not resumed._depart.disabled and not resumed._talents.tools.disabled, "progression unlocked")
	resumed._talents.tools.pressed.emit()
	var upgraded := ProfileStore.read(save_path)
	_require(upgraded.training.has("tools"), "upgrade persists")
	resumed._character_button.pressed.emit()
	resumed._character_sheet._edit.pressed.emit()
	for i in Characters.PARTY_LIMIT:
		resumed._setup._slot_buttons[i].pressed.emit()
		if not resumed._setup._picker.visible:
			resumed._setup._choose.pressed.emit()
		resumed._setup._cards[Characters.starter_party()[i].build].pressed.emit()
		resumed._setup._recruit.pressed.emit()
	resumed._setup._apply.pressed.emit()
	var switched := ProfileStore.read(save_path)
	_require(switched.party == Characters.starter_party() and switched.xp == upgraded.xp
		and switched.training == upgraded.training, "select heroes individually without discarding progression")
	resumed.free()
	DirAccess.remove_absolute(save_path)
	if FileAccess.file_exists(save_path+".bak"):
		DirAccess.remove_absolute(save_path+".bak")

	print("Smoke checks: %d failures" % failures)
	quit(1 if failures else 0)


func _require(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
