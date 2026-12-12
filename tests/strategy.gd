extends SceneTree

const Characters = preload("res://game/characters.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Expedition = preload("res://game/expedition.gd")
const Arena = preload("res://game/training_arena.gd")
const Store = preload("res://game/profile_store.gd")
const Main = preload("res://game/main.tscn")
var failures := 0
var path := "user://strategy-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func _rule(action: String, condition := "always", threshold := 50, scope := "any") -> Dictionary:
	return {"when":condition,"limit":threshold,"scope":scope,"action":action}


func _run() -> void:
	_decisions()
	_dungeons()
	await _interface()
	print("Strategy checks: %d failures" % failures)
	quit(1 if failures else 0)


func _decisions() -> void:
	var hp: Array[int] = [4, 30, 20]
	var maximum: Array[int] = [10, 50, 20]
	var context := {"actor":2, "front":1, "combat":{"ward":0,"opening":0}, "hp":5, "max_hp":20, "round":0, "count":2}
	var sheet := Expedition.stats("runecaster", 1, [], "", {"spell_a":"warm_stitch"})
	sheet.spells.append("life_bloom")
	var exact := [_rule("life_bloom","ally",40), _rule("warm_stitch","ally",40)]
	_check(Expedition._decision(exact, sheet, hp, maximum, [], false, false, 1, context).rune == "life_bloom", "prioritize a particular rune")
	_check(Expedition._decision(exact, sheet, hp, maximum, ["life_bloom"], false, false, 1, context).rune == "warm_stitch", "specific rune spent")
	sheet.spells.pop_back()
	var rules := [_rule("heavy","first",50,"boss"), _rule("heal","ally",40), _rule("treat","front",60), _rule("open","stage",4)]
	var choice := Expedition._decision(rules, sheet, hp, maximum, [], true, false, 1, context)
	_check(choice.number == 2 and choice.patient == 0 and choice.rune == "warm_stitch", "lowest percent has priority over greatest missing HP")
	choice = Expedition._decision(rules, sheet, hp, maximum, ["warm_stitch"], true, false, 1, context)
	_check(choice.number == 3 and choice.patient == 1, "spent rune falls through to front treatment")
	_check(Expedition._decision(rules, sheet, hp, maximum, ["warm_stitch"], false, false, 1, context).is_empty(), "fall back to automatic actions")
	_check(Expedition._decision(rules, sheet, hp, maximum, [], true, true, 1, context).number == 1, "boss takes priority")
	_check(Expedition._decision(rules, sheet, hp, maximum, [], true, true, 1, context).action == "heavy", "boss action")
	_check(Expedition._decision(rules, sheet, hp, maximum, ["warm_stitch"], false, false, 4, context).number == 4, "stage threshold")
	_check(Tactics.clean_rules([null, {}, _rule("bad"), _rule("cover","self",120)]) == [_rule("cover","self",100)], "invalid rules cannot break a character")
	_check(Tactics.clean_rules([_rule("bold","foe")],true).is_empty(), "combat conditions excluded from route rules")


func _dungeons() -> void:
	var p := Store.fresh()
	p.party = Characters.starter_party()
	p.party[0].rules = [_rule("heavy")]
	p.party[3].rules = [_rule("treat","ally",80), _rule("double")]
	Dungeons.set_party(p, p.party)
	var plan := Tactics.strategy({"routes":[_rule("bold","stage",1)], "focus":"weak", "retreat":99})
	Dungeons.set_strategy(p, plan)
	Dungeons.start(p, "deep", 8, 0, 392148, 0.0)
	_check(p.run.setup.tactic == "bold" and p.run.events.any(func(e): return e.has("heavy") and e.get("rule") == 1), "route and weapon rules drive live simulation")
	for pack in p.run.setup.region.packs.values():
		for i in range(1, pack.size()):
			_check(pack[i].hp >= pack[i-1].hp, "lowest HP first")
	var offline := p.duplicate(true)
	while not p.run.is_empty():
		Dungeons.advance(p,p.run.started_at + p.run.duration)
	while Dungeons.advance(offline, 999999, 5) > 0:
		pass
	_check(offline == p and p.report.planned > 0 and p.report.rest_seconds == 7 * 45, "offline withdrawals and rests")
	_check(p.report.members[0].rule_hits[1] > 0 and p.report.rule_hits[1] == p.report.stages, "rules counted in report")
	var previous := Dungeons.metrics(p.report)
	_check(previous.elapsed == p.report.seconds + 315 and previous.attempts == 8, "rates include actual rest")
	Dungeons.start(p, "deep", 2, 0, 4, 0.0)
	_check(p.previous.deep == previous, "same dungeon history")
	Dungeons.set_strategy(p, {"tactic":"bold"})
	_check(p.tactic == "careful" and p.dungeon.next_strategy.tactic == "bold", "queued strategy")
	Store.write(p, path)
	var loaded := Store.read(path)
	_check(p == loaded, "strategy round trip")
	Dungeons.advance(loaded, 999999)
	_check(loaded.tactic == "bold" and loaded.strategy.routes.is_empty(), "strategy applied at rest")
	var original := p.duplicate(true)
	var sim := Arena.new(p.party, plan, [], 1, "deep", 8)
	while not sim.step():
		pass
	_check(sim.completed() == 8 and sim.profile.report.rest_seconds == 360 and p == original, "isolated arena")
	var again := Arena.new(p.party, plan, [], 1, "deep", 8)
	while not again.step():
		pass
	_check(sim.profile.report == again.profile.report, "repeatable benchmark")
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(path+".bak")


func _interface() -> void:
	var game = Main.instantiate()
	game.profile_path = path
	root.add_child(game)
	await process_frame
	var workshop = game._setup
	workshop.configure(Characters.starter_party(),false)
	workshop._strategy_button.pressed.emit()
	var editor = workshop._editor
	editor._add_rule(editor.party[0].rules,false)
	editor._condition("stage", editor.party[0].rules[0])
	editor._add_rule(editor.party[0].rules,false)
	editor._move(editor.party[0].rules,1,-1)
	_check(editor.party[0].rules[1].when == "stage","move rule")
	await process_frame
	_check(editor._body.get_combined_minimum_size().x <= 1148, "rules fit workshop")
	var menus: Array = editor._body.find_children("*", "OptionButton", true, false)
	menus[0].item_selected.emit(1)
	_check(editor.party[0].rules[0].scope == "boss" and editor.party[0].rules[1].scope == "any", "first selector edits only its row")
	menus[0].item_selected.emit(0)
	_check(tr("Kampregler") == "Combat rules", "translated tactical controls")
	editor._switch(1)
	editor._example(editor.plan.routes, Tactics.ROUTES, true)
	editor.plan.focus = "strong"
	await process_frame
	_check(editor._body.get_combined_minimum_size().x <= 1148, "group plan fits")
	editor._switch(2)
	editor._input.text = "Gruvelag"
	editor._save_new()
	_check(Store.read(path).presets.Gruvelag.party[0].rules.size() == 2 and game._profile.party.is_empty(), "preset persists without equipping")
	editor.party[0].rules.clear()
	_check(editor.presets.Gruvelag.party[0].rules.size() == 2, "preset is a snapshot")
	var missing: Array = editor.party.duplicate(true)
	missing[0].ring = "falcon"
	_check(not editor._fits(missing), "no free items from presets")
	editor._switch(3)
	editor._count = 10
	editor._reference = "Gruvelag"
	editor._start()
	editor._cancel()
	_check(editor._jobs.is_empty() and editor._results.is_empty(), "cancel simulation")
	editor._start()
	while not editor._jobs.is_empty():
		await process_frame
	await process_frame
	_check(editor._results.size() == 2 and editor._results[1].members[0].has("rule_hits"), "benchmark compares both builds")
	_check(editor._body.get_combined_minimum_size().x <= 1148, "arena fits")
	_check(game._profile.gold == 0 and game._profile.xp == 0 and game._profile.report.is_empty(), "no payout from UI")
	editor._switch(2)
	editor._load_preset("Gruvelag")
	editor.closed.emit(true)
	workshop._apply.pressed.emit()
	_check(Store.read(path).party == game._profile.party and Store.read(path).presets == game._profile.presets, "reopen saved party and presets")
	_check(game._profile.strategy.focus == "strong" and game._profile.party[0].rules.size() == 2, "apply snapshot")
	game._open_character_setup()
	game._setup._open_strategy()
	editor = game._setup._editor
	editor._switch(2)
	editor._update("Gruvelag", true)
	_check(game._profile.presets.has("Gruvelag"), "deletion requires confirmation")
	editor._update("Gruvelag", true)
	_check(game._profile.presets.is_empty(), "delete")
	editor.closed.emit(false)
	game._close_character_setup()
	Dungeons.start(game._profile, "deep", 3, 0, 1234, 0.0)
	Dungeons.advance(game._profile, 999999)
	game._open_ledger(false)
	await process_frame
	_check(game._ledger._body.get_combined_minimum_size().x <= 1156, "report fits")
	game.free()
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(path+".bak")
