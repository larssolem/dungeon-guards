extends SceneTree

const Characters = preload("res://game/characters.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Expedition = preload("res://game/expedition.gd")
const Loot = preload("res://game/loot.gd")
const Store = preload("res://game/profile_store.gd")
const Tactics = preload("res://game/party_tactics.gd")

var failures := 0
var path := "user://dungeon-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _profile() -> Dictionary:
	var profile := Store.fresh()
	profile.party = Characters.starter_party()
	profile.character = profile.party[0]
	return profile


func _run() -> void:
	_check_rest()
	_check_loop()
	_check_gear()
	_check_planning()
	_check_build()
	await _check_ui()
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(path+".bak")
	print("Dungeon checks: %d failures" % failures)
	quit(1 if failures else 0)


func _check_rest() -> void:
	var profile := _profile()
	profile.tactic = "bold"
	_require(Dungeons.start(profile, "deep", 0, 0, 392148, 100.0), "start endless dungeon")
	var saw_wounds := false
	var saw_win := false
	var saw_loss := false
	for i in range(160):
		var run: Dictionary = profile.run
		var deadline := float(run.started_at) + float(run.duration)
		_require(Dungeons.advance(profile, deadline - 0.01) == 0, "no early payout")
		_require(Dungeons.advance(profile, deadline) == 1, "one transition")
		if run.get("rest", false):
			_require(profile.run.events[0].party_hp == profile.run.member_hp, "rest restores every member")
			continue
		if profile.run.get("rest", false):
			saw_win = saw_win or run.success
			saw_loss = saw_loss or not run.success
			_require(profile.run.duration == Dungeons.REST_SECONDS, "long rest follows every attempt")
			_require(Store.write(profile, path) == OK, "save during rest")
			var loaded := Store.read(path)
			_require(Dungeons.advance(loaded, deadline + 44) == 0 and loaded == profile, "rest survives reopening")
			_require(not Expedition.resolve(loaded, deadline + 46), "rest is never a paid expedition")
			if saw_win and saw_loss and saw_wounds:
				break
		else:
			var remaining: Array = run.events.back().party_hp
			for j in range(remaining.size()):
				var lost := int(run.member_hp[j]) - int(remaining[j])
				saw_wounds = saw_wounds or lost > 0
				_require(profile.run.member_hp[j] - profile.run.events[0].party_hp[j] == lost, "wounds carried into next stage")
	_require(saw_win and saw_loss and saw_wounds, "both endings and resource attrition exercised")
	Dungeons.request_stop(profile)
	_require(profile.run.is_empty() and profile.dungeon.is_empty(), "stop immediately during rest")


func _check_loop() -> void:
	for id: String in Dungeons.ROUTES:
		var active := _profile()
		_require(Dungeons.start(active, id, 15, 0, 392148, 50.0), "start " + id)
		var offline := active.duplicate(true)
		var bosses := 0
		while not active.run.is_empty():
			var run: Dictionary = active.run
			if not run.get("rest", false):
				var base_xp := 20 if run.setup.has("boss") else 8
				if not run.success:
					_require(run.xp == 2, "small retreat reward")
				elif run.level == 1:
					_require(run.xp == base_xp, "first level stage reward")
				elif run.level >= 5:
					_require(run.xp > 0 and run.xp < base_xp, "slower progression at higher levels")
			if run.get("setup", {}).has("boss"):
				bosses += 1
				_require(run.events.any(func(e): return e.has("boss_save")), "boss challenges party saves")
				_require(run.events.any(func(e): return e.get("cue") == "hero_attack"), "cannot bypass boss")
			Dungeons.advance(active, run.started_at + run.duration)
		while Dungeons.advance(offline, 100000.0, 7) > 0:
			pass
		_require(offline == active, id + " offline and online identical")
		var report: Dictionary = offline.report
		_require(bosses > 0 and report.clears + report.retreats == 15, "attempt count and bosses")
		_require(report.gold == offline.gold and report.xp == offline.xp and report.loot == offline.stock, "report matches rewards")
		_require(offline.sigils.size() == mini(3, report.clears), "persistent unique boss unlocks")
		_require(Store.write(offline, path) == OK, "save settled result")
		var loaded := Store.read(path)
		_require(Dungeons.advance(loaded, 200000.0) == 0 and loaded == active, "no duplicate payouts")
	var p := _profile()
	_require(not Dungeons.start(p, "wild", 0, 1, 1, 1.0), "reject invalid target")
	Dungeons.start(p, "wild", 0, 3, 1, 1.0)
	Dungeons.advance(p, 100000.0)
	_require(p.report.end_level == 3 and p.run.is_empty(), "stop at target level")
	Dungeons.start(p, "wild", 0, 0, 2, 1.0)
	Dungeons.request_stop(p)
	Dungeons.advance(p, 100000.0)
	_require(p.run.is_empty() and p.report.stages == 1, "manual stop resolves only current stage")


func _check_gear() -> void:
	var p := _profile()
	_require(not Loot.trade(p, "buy", "iron"), "no overdraft")
	p.gold = 200
	_require(Loot.trade(p, "buy", "iron") and p.gold == 60, "purchase")
	p.party[0].amulet = "iron"
	_require(not Loot.trade(p, "sell", "iron") and p.gold == 60, "equipped item protected")
	p.party[1].amulet = "iron"
	_require(not Loot.fits(p, p.party), "cannot equip one copy twice")
	p.party[1].erase("amulet")
	p.stock.iron += 1
	p.stock.gem = 3
	_require(Loot.trade(p, "sell_goods") and p.gold == 132 and p.stock == {"iron":2}, "bulk sale excludes magic")
	_require(Loot.trade(p, "sell", "iron") and p.gold == 188 and p.stock.iron == 1, "sell only spare copy")
	var items := {}
	for n in range(300):
		for id: String in Loot.drops(n, "ore", true):
			if Loot.ITEMS.has(id):
				items[id] = true
	_require(items.size() == Loot.DROPS.size() and items.has_all(Loot.DROPS.keys()), "all ordinary items can drop")


func _check_planning() -> void:
	var p := _profile()
	p.stock = {"iron":1, "falcon":1}
	p.party[0].amulet = "iron"
	Dungeons.start(p, "deep", 0, 0, 97, 10.0)
	var mage := Characters.example("runecaster")
	mage.ring = "falcon"
	mage.priority = "attack"
	Dungeons.set_party(p, [mage])
	_require(not Loot.trade(p, "sell", "falcon") and not Loot.trade(p, "sell", "iron"), "reserve current and future gear")
	_require(Store.write(p, path) == OK, "save next party")
	p = Store.read(path)
	for i in range(7):
		if p.run.get("rest", false):
			break
		_require(p.run.party.size() == 4, "current lineup unchanged during attempt")
		Dungeons.advance(p, p.run.started_at + p.run.duration)
	_require(p.run.get("rest", false), "planning reaches rest")
	Dungeons.advance(p, p.run.started_at + p.run.duration)
	_require(p.run.party == [mage] and p.run.events[0].party_hp == p.run.member_hp, "queued member starts with full health")
	_require(Loot.trade(p, "sell", "iron") and not Loot.trade(p, "sell", "falcon"), "old gear released")
	Dungeons.set_party(p, Characters.starter_party())
	Dungeons.request_stop(p)
	Dungeons.advance(p, 99999.0)
	_require(p.party == Characters.starter_party() and p.report.members.size() == 5, "stop applies plan and preserves past contributions")


func _check_build() -> void:
	var p := _profile()
	var rogue: Dictionary = p.party[0]
	var base := Expedition.stats("rogue", 1, [], rogue.background, rogue)
	rogue.merge({"role":"front", "move":"open", "amulet":"iron", "sigil_a":"ember", "sigil_b":"echo"})
	var stats := Expedition.stats("rogue", 1, [], rogue.background, rogue)
	_require(stats.armor == base.armor + 2 and stats.hp == base.hp + 6 and stats.attack_penalty == base.attack_penalty - 2,
		"equipment, role and sigil applied")
	_require(not Tactics.valid("sigil_b", "ember", rogue), "two distinct sigils required")
	p.tactic = "bold"
	Dungeons.start(p, "deep", 1, 0, 71, 100.0)
	_require(p.run.front == 0 and p.run.events.any(func(e): return e.get("move") == "open"), "front role and opening")
	var hp: Array[int] = [5]
	var maximum: Array[int] = [12]
	_require(Expedition._choose_rune(["warm_stitch","sigil","sparkneedle"], [], hp, maximum, 0, "attack") == "sparkneedle",
		"mage prioritizes attack")


func _check_ui() -> void:
	var profile := _profile()
	profile.gold = 500
	profile.sigils = ["echo", "ember"]
	Store.write(profile, path)
	var scene = load("res://game/main.tscn").instantiate()
	scene.profile_path = path
	root.add_child(scene)
	await process_frame
	scene._character_sheet._continue.pressed.emit()
	await process_frame
	_require(scene._game_ui.get_combined_minimum_size().y <= 800, "dungeon UI fits height")
	scene._open_ledger(true)
	scene._ledger._switch(true)
	scene._ledger.trade_requested.emit("buy", "falcon")
	scene._ledger._switch(false)
	_require(scene._profile.stock.falcon == 1 and scene._profile.gold == 405, "shop updates persisted inventory")
	scene._ledger.closed.emit()
	scene._character_button.pressed.emit()
	scene._character_sheet._edit.pressed.emit()
	scene._setup._pick_step(4)
	scene._setup._change("ring", "falcon")
	scene._setup._pick_step(5)
	scene._setup._change("sigil_a", "echo")
	scene._setup._change("role", "guide")
	scene._setup._change("move", "open")
	await process_frame
	_require(scene._setup._layout.get_combined_minimum_size().x <= 1150, "workshop fits width")
	scene._setup._apply.pressed.emit()
	scene._character_sheet._continue.pressed.emit()
	scene._goal.select(1)
	scene._goal.item_selected.emit(1)
	scene._amount.value = 2
	scene._dive.pressed.emit()
	var started := Store.read(path)
	_require(started.run.party[0].ring == "falcon" and started.run.party[0].sigil_a == "echo" and started.dungeon.rounds == 2,
		"saved workshop choices used for departure")
	scene.free()
	started.run.started_at -= 2000.0
	Store.write(started, path)
	var resumed = load("res://game/main.tscn").instantiate()
	resumed.profile_path = path
	root.add_child(resumed)
	await process_frame
	_require(resumed._ledger != null and not resumed._ledger.shop and resumed._profile.run.is_empty(), "report on return")
	resumed._ledger.closed.emit()
	resumed._goal.select(0)
	resumed._dive.pressed.emit()
	resumed._workshop.pressed.emit()
	resumed._setup._change("move", "cover")
	resumed._setup._apply.pressed.emit()
	_require(resumed._profile.dungeon.next_party[0].move == "cover" and resumed._profile.run.party[0].move == "open",
		"workshop edits only the next attempt")
	resumed._dive.pressed.emit()
	_require(resumed._profile.dungeon.stop, "stop button")
	resumed.free()


func _require(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
