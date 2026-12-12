extends SceneTree

const Characters = preload("res://game/characters.gd")
const Options = preload("res://game/build_options.gd")
const Mastery = preload("res://game/mastery.gd")
const Expedition = preload("res://game/expedition.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Arena = preload("res://game/training_arena.gd")
const Loot = preload("res://game/loot.gd")
const Store = preload("res://game/profile_store.gd")
const Main = preload("res://game/main.tscn")
var failures := 0
var path := "user://mastery-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _run() -> void:
	_progression()
	_reactions()
	_crafting()
	_simulation()
	await _workshop()
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(path+".bak")
	print("Mastery checks: %d failures" % failures)
	quit(int(failures > 0))


func _stats(hero: Dictionary, level := 20) -> Dictionary:
	return Expedition.stats(hero.build, level, [], hero.background, hero)


func _progression() -> void:
	for build in Characters.CLASSES:
		for level in range(2,21,2):
			var fresh := 0
			for entry in Options.TALENTS.values():
				if entry.get("build") == build and entry.get("level") == level and entry.has("ability"):
					fresh += 1
			_check(fresh >= 2, "%s lacks choices at %d" % [build,level])
	for id in Options.PATHS:
		var base := Characters.example(Options.PATHS[id].build)
		base.path = id
		if id == "runesword":
			base.spell_a = "sparkneedle"
		var a := Characters.plan_to_twenty(base)
		var b := Characters.plan_to_twenty(base,true)
		for hero in [a,b]:
			_check(Characters.roster([hero]) == [hero], id + " normalized")
			_check(Characters.available_choices(hero,20) == 0, id + " no empty slots")
			_check(_stats(hero,1) == _stats(base,1), id + " future choices do not leak")
			for level in Mastery.MILESTONES:
				_check(not Mastery.progress(id,level).is_empty(), id + " milestones")
			var sheet := _stats(hero)
			_check(not sheet.gifts.is_empty(), id + " active effects")
			if id == "runesword":
				_check(sheet.spells == ["sparkneedle"], "one hybrid attack spell")
			_check(a.growth.class_20 != b.growth.class_20, id + " alternative capstone")
		var team := Characters.starter_party()
		team[0] = b
		var run := Arena.new(team,{"trial":"siege"},[],20,"deep",1)
		while not run.step():
			pass
		_check(run.completed() == 1, id + " resolution")
	var caster := Characters.example("runecaster")
	var first_spell: String = caster.spell_a
	caster.previous_spells = {"spell_a": first_spell}
	caster.spell_a = "eclipse"
	caster = Characters.roster([caster])[0]
	_check(_stats(caster,1).spells.has(first_spell) and not _stats(caster,1).spells.has("eclipse"), "keep current rune")
	_check(_stats(caster).spells.has("eclipse") and not _stats(caster).spells.has(first_spell), "activate future rune")
	var fighter := Characters.example("fighter")
	fighter.growth.class_2 = "shield_study"
	fighter.growth.class_12 = "shield_study2"
	_check(not _stats(fighter).growth.has("class_12"), "hybrid requires both experts")
	fighter.growth.rank_3 = "athletics"
	fighter.growth.rank_5 = "medicine"
	_check(_stats(fighter).growth.has("class_12"), "hybrid with training")
	var filled := Characters.plan_to_twenty(fighter)
	_check(filled.growth.get("class_12") == "shield_study2", "manual plan retained")
	filled.path = "breaker"
	_check(not _stats(filled).growth.has("style_7"), "path-specific choices invalidated")


func _reactions() -> void:
	var hero := Characters.example("fighter")
	var sheet := _stats(hero,11)
	var state := {"sheets":[sheet],"reacted":{},"boss":true,"warning":true,"round":0,"stage":6,
		"front":0,"maximum":[40],"opening":0,"ward":0}
	var hp: Array[int] = [25]
	var events: Array[Dictionary] = []
	var hold := {"action":"hold","scope":"boss","when":"warning","limit":50}
	var react := {"action":"riposte","scope":"any","when":"first","limit":50}
	hero.reactions = [hold,react]
	_check(not Expedition._reaction(events,state,0,"riposte",hp,[hero]) and events.back().decision == "held", "save reaction")
	state.warning = false
	_check(Expedition._reaction(events,state,0,"riposte",hp,[hero]), "spend after warning")
	_check(not Expedition._reaction(events,state,0,"riposte",hp,[hero]) and events.back().decision == "spent", "shared budget")
	_check(Tactics.clean_rules([react,hold],false,true) == [react,hold], "reaction normalization")
	sheet.timing = "late"
	_check(Expedition._technique(sheet,state,0,[],hp) == "", "delay technique")
	state.round = 1
	_check(Expedition._technique(sheet,state,0,[],hp) == hero.technique, "technique becomes available")


func _crafting() -> void:
	var profile := Store.fresh()
	profile.gold = 60
	profile.stock = {"ore":8,"amber":8,"silk":6,"gem":3}
	var hero := Characters.example("rogue")
	for item in Loot.RECIPES:
		_check(Loot.trade(profile,"craft",item), "craft " + item)
		hero[Loot.ITEMS[item].slot] = item
		var before := profile.duplicate(true)
		_check(not Loot.trade(profile,"craft",item) and profile == before, "no partial material consumption")
	_check(_stats(hero,1).powers.has_all(["riposte","intercept","overheal"]), "crafted powers")
	_check(profile.gold == 0 and Loot.fits(profile,[hero]), "stock and gold")


func _simulation() -> void:
	var party := Characters.starter_party()
	party[1].position = "vanguard"
	party[1].path = "breaker"
	for i in range(party.size()):
		party[i] = Characters.plan_to_twenty(party[i])
	for trial in Mastery.TRIALS:
		var plan := {"trial":trial,"tactic":"bold" if trial == "vault" else "careful"}
		var arena := Arena.new(party,plan,[],20,"deep",3)
		var online := arena.profile.duplicate(true)
		_check(online.run.setup.trial == trial, "trial selected")
		_check(Store.write(online,path) == OK, "save future plan")
		var offline := Store.read(path)
		_check(offline == online, "reload plan " + trial)
		while not online.run.is_empty():
			Dungeons.advance(online,online.run.started_at + online.run.duration,1)
		Dungeons.advance(offline,9999999,1000)
		_check(online == offline, "offline equivalence " + trial)
		var fighter: Dictionary = online.report.members[1]
		if trial == "siege":
			_check(fighter.get("breach",0) > 0, "ward breaches recorded")
		if trial == "vault":
			_check(online.report.members[0].get("unlocked",0) > 0, "real locks")
		if trial == "duel":
			_check(fighter.get("used",0) > 0, "duel reactions recorded")
		_check(fighter.get("gifts",0) > 0, "effect usage recorded")
		_check(Dungeons.history_key(online.report) == ("deep" if trial == "normal" else "deep_" + trial), "separate history")


func _workshop() -> void:
	var game = Main.instantiate()
	game.profile_path = path + ".ui"
	root.add_child(game)
	await process_frame
	var setup = game._setup
	setup.configure(Characters.starter_party(),false)
	setup.focus_member(1,setup.LEVEL_STEP,20)
	_check(setup._options.find_child("class_20",true,false).disabled, "locked by default")
	setup._toggle_plan()
	_check(not setup._options.find_child("class_20",true,false).disabled, "editable in planner")
	setup._fill_plan(false)
	_check(setup._drafts[1].growth.has("style_20"), "plan filled")
	var first: String = setup._drafts[1].growth.class_20
	setup._fill_plan(true)
	_check(setup._drafts[1].growth.class_20 != first, "switch between suggestions")
	setup._restore_plan()
	_check(setup._drafts[1].growth.class_20 == first, "restore A")
	setup._change("path","breaker")
	var confirm: ConfirmationDialog = setup.find_children("*","ConfirmationDialog",true,false).back()
	_check(confirm.visible and setup._drafts[1].path == "duelist", "preview loss before applying")
	confirm.confirmed.emit()
	confirm.hide()
	_check(setup._drafts[1].path == "breaker" and not setup._drafts[1].growth.has("style_20"), "apply preview")
	setup._restore_plan()
	_check(setup._drafts[1].path == "duelist", "restore dependent choices")
	setup._choose.pressed.emit()
	setup._cards.fighter.pressed.emit()
	setup._recruit.pressed.emit()
	setup.focus_member(1,setup.LEVEL_STEP,20)
	setup._fill_plan(false)
	setup._restore_plan()
	_check(not setup._drafts[1].growth.has("style_20"), "undo")
	setup._fill_plan(true)
	setup._change("technique","shatter")
	_check(_stats(setup._drafts[1],1).technique == "bash", "keep current technique")
	_check(_stats(setup._drafts[1]).technique == "shatter", "apply planned technique")
	setup._open_strategy()
	var editor = setup._editor
	editor._switch(3)
	editor._test_level = 20
	editor._test_trial = "siege"
	editor._count = 2
	editor._start()
	while not editor._jobs.is_empty():
		await process_frame
	_check(editor._results[0].level == 20 and editor._results[0].trial == "siege", "future arena")
	_check(editor.plan.trial == "normal" and game._profile.gold == 0 and game._profile.xp == 0, "arena isolation")
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(path + ".ui"):
		DirAccess.remove_absolute(path + ".ui")
