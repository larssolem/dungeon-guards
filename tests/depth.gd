extends SceneTree

const Store = preload("res://game/profile_store.gd")
const D = preload("res://game/dungeons.gd")
const E = preload("res://game/expedition.gd")
const Power = preload("res://game/discipline.gd")
const Characters = preload("res://game/characters.gd")
const Loot = preload("res://game/loot.gd")
const Editor = preload("res://game/strategy_editor.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _stats(hero: Dictionary, level := 20, rank := 0) -> Dictionary:
	return E.stats(hero.build,level,[],hero.background,hero,rank)


func _run() -> void:
	_moves()
	_sets()
	_replay()
	await _search()
	print("Depth checks: %d failures" % failures)
	quit(int(failures > 0))


func _moves() -> void:
	var hp := [80,0,70]
	for build in Characters.CLASSES:
		var hero := Characters.example(build)
		var sheet := _stats(hero)
		_check(_stats(hero,4).charge == 0 and _stats(hero,5).charge == 2,"level lock " + build)
		var state := {"sheets":[sheet,sheet.duplicate(true),sheet.duplicate(true)],"maximum":[100,100,100],
			"opening":0,"exposed":0,"bleed":{},"burning":true,"poison":1,"chill":0,"boss":true,
			"camp":{"chain":"shelter"},"round":0,"charged_turn":{}}
		Power.init_fight(state)
		_check(Power.posture(state,hp) == "guard","crisis overrides boss")
		_check(Power.ready(state,0,"release"),"available")
		var event := Power.release(state,0,"release",hp)
		_check(event.discipline == build and event.power == 26 and sheet.charge == 0,"class ability " + build)
		if build == "medic":
			_check(hp[1] > 0 and state.poison == 0 and not state.burning,"revive and cure")
		if build == "ranger":
			sheet.charge = 4
			_check(state.companions[0] == 26 and not Power.ready(state,0,"release"),"single summon")
		var hit := {"cue":"hero_attack","damage":1,"text":""}
		for actor in [0,1,0]:
			Power.gain(state,actor,hit,hp)
		_check(not hit.has("chain"),"cannot chain alone")
		Power.gain(state,2,hit,hp)
		_check(hit.chain == "shelter" and sheet.barrier > 0,"three contributors")
	var hybrid := Characters.example("fighter")
	hybrid.growth = {"class_2":"second_ranger","class_4":"ranger_00","class_6":"ranger_01"}
	var mixed := {"sheets":[_stats(hybrid,4)],"opening":0}
	Power.init_fight(mixed)
	_check(not Power.ready(mixed,0,"hybrid"),"unearned secondary")
	mixed.sheets[0] = _stats(hybrid)
	_check(Power.ready(mixed,0,"hybrid") and Power.release(mixed,0,"hybrid",hp).discipline == "ranger","hybrid power")
	hybrid.prestige_plan = ["caller","caller","caller","caller","caller","marshal"]
	mixed.sheets[0] = _stats(hybrid,20,6)
	Power.init_fight(mixed)
	_check(mixed.companions.has(0) and mixed.sheets[0].charge == 3,"both prestige classes")


func _sets() -> void:
	var p := Store.fresh()
	var hero := Characters.example("fighter")
	hero.gloves = "coalhand_accuracy_2"
	p.party = [hero]
	p.stock = {"coalhand_accuracy_2":2,"shard":6,"amber":5,"gem":2}
	p.gold = 100
	_check(Loot.trade(p,"salvage",hero.gloves) and p.stock.shard == 8,"epic salvage")
	_check(not Loot.trade(p,"salvage",hero.gloves),"protect equipped copy")
	_check(Loot.trade(p,"craft","leaf") and p.stock.leaf == 1,"craft deep gear")
	p.stock.shard = 4
	p.stock.ore = 1
	_check(Loot.trade(p,"sell_goods") and p.stock.shard == 4,"bulk sale keeps shards")
	hero.merge({"belt":"coil","bracer":"current","charm":"ember"})
	var sheet := _stats(Characters.roster([hero])[0])
	_check(sheet.powers.has("refund") and sheet.charge == 3,"surge set")
	var state := {"sheets":[sheet],"exposed":0}
	Power.init_fight(state)
	Power.release(state,0,"release",[50])
	Power.release(state,0,"release",[50])
	_check(sheet.charge == 0,"refund once per battle")
	hero.merge({"belt":"bark","bracer":"root","charm":"leaf"},true)
	var protected := _stats(hero)
	_check(protected.powers.has("grove") and protected.powers.has("antidote"),"grove set")
	var hp: Array[int] = [100,100]
	var events: Array[Dictionary] = []
	sheet.barrier = 5
	E._poison(events,{"poison":2,"sheets":[sheet,protected],"boss":true,"camp":{"depth":12},"maximum":[100,100]},hp,[hero,hero])
	_check(hp == [81,100] and events[0].blocked == 5,"shield and immunity")


func _replay() -> void:
	var p := Store.fresh()
	p.xp = 1900
	var party := Characters.starter_party()
	for i in range(party.size()):
		party[i] = Characters.plan_to_twenty(party[i])
		party[i].branch = "guard"
		party[i].gain_mode = "patient"
		party[i].rules = [{"when":"poison","limit":1,"scope":"any","posture":"guard","action":"cleanse"},
			{"when":"charge","limit":2,"scope":"any","action":"release"}]
	D.set_party(p,party)
	D.set_strategy(p,{"depth":9,"chain":"volley","crisis":60,"spending":2})
	D.start(p,"deep",4,0,392148,0.0)
	_check(p.run.setup.depth == 9 and D.history_key(p.report) == "deep_d9","depth history")
	var path := "user://depth-%d.cfg" % OS.get_process_id()
	_check(Store.write(p,path) == OK,"save depth")
	var offline := Store.read(path)
	DirAccess.remove_absolute(path)
	while not p.run.is_empty():
		D.advance(p,p.run.started_at + p.run.duration,1)
	D.advance(offline,999999,999)
	_check(offline == p,"online/offline replay")
	_check(p.report.get("chains",0) > 0 and p.report.clears > 0 and p.stock.shard == p.report.clears * 4,"depth rewards")
	_check(p.report.members.any(func(m): return m.get("rule_hits",{}).has(1)),"cleanse in crisis")


func _search() -> void:
	var editor := Editor.new()
	editor.level = 20
	editor.party = Characters.starter_party()
	editor.plan = D.Tactics.strategy({"depth":12})
	editor.route = "deep"
	root.add_child(editor)
	editor._switch(3)
	var original := editor.party.duplicate(true)
	editor._start_search()
	_check(editor._search.candidates.size() == 108,"search space")
	editor._cancel()
	_check(editor._search == null and editor.party == original,"cancel safely")
	editor._count = 2
	editor._start_search()
	editor._search.candidates.resize(3)
	while editor._search:
		await process_frame
	_check(editor._results.size() == 5 and editor.party == original,"search isolation")
	for report in editor._results:
		_check(report.clears+report.retreats == 2 and report.depth == 12,"same validation count and depth")
	_check(editor._finalists.any(func(f): return f.get("cleanses",false) and f.party[2].rules[0].action == "cleanse"),"compare automatic cleanse on warden")
	editor._take_candidate(1)
	_check(editor.party[0].has("branch") and editor.plan.has("chain") and editor.plan.depth == 12,"adopt to draft")
	editor.queue_free()
	await process_frame
