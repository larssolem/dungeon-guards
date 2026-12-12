extends SceneTree

const Expedition = preload("res://game/expedition.gd")
const Field = preload("res://game/battlefield.gd")
const Characters = preload("res://game/characters.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Arena = preload("res://game/training_arena.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Store = preload("res://game/profile_store.gd")
const Loot = preload("res://game/loot.gd")
const Editor = preload("res://game/strategy_editor.gd")
const Ledger = preload("res://game/camp_ledger.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _run() -> void:
	_conditions()
	_targets()
	_gear()
	var p := _adventure()
	await _ui(p)
	print("Citadel checks: %d failures" % failures)
	quit(1 if failures else 0)


func _conditions() -> void:
	var rule := {"scope":"any","when":"first","limit":1,"join":"or","when2":"slot2","limit2":60,
		"groups":[{"when":"warning","limit":1,"negate":true,"link":"and","when2":"slot1","limit2":70,"join":"and"}],
		"patient":"slot2","action":"treat","budget":"fight","uses":1}
	var hp: Array[int] = [6,4]
	var maximum: Array[int] = [10,10]
	var state := {"budgets":{},"warning":false,"turns":{0:3},"last_rule":{0:2}}
	var context := {"actor":0,"round":1,"front":0,"combat":state}
	var sheet := Expedition.stats("medic",10,[])
	sheet.audit = {}
	_check(Tactics.clean_rules([rule]) == [rule],"persist grouped rule")
	_check(Tactics.matches(rule,false,1,hp,maximum,0,context),"parentheses")
	state.warning = true
	_check(not Tactics.matches(rule,false,1,hp,maximum,0,context),"negation")
	state.warning = false
	_check(Expedition._decision([rule],sheet,hp,maximum,[],true,false,1,context).patient == 1,"explicit patient")
	_check(Expedition._decision([rule],sheet,hp,maximum,[],true,false,1,context).is_empty() and sheet.audit[1].budget == 1,"limited uses")
	_check(Tactics._test("cycle",1,1,hp,maximum,0,context) and Tactics._test("previous",2,1,hp,maximum,0,context),"action history")
	_check(Tactics.clean_rules([rule.merged({"action":"bold","when":"ally"},true)],true).is_empty(),"reject combat test inside route group")
	rule.groups[0].when = "unknown"
	_check(Tactics.clean_rules([rule]).is_empty(),"invalid group never widens rule")
	sheet.spells = ["hush"]
	sheet.reserve = 2
	state.camp = {"resonance":3}
	state.ward = 0
	var cast := [{"scope":"any","when":"always","limit":1,"action":"hush"}]
	_check(Expedition._decision(cast,sheet,hp,maximum,[],true,false,1,context).is_empty(),"keep charge")
	_check(Expedition._decision(cast,sheet,hp,maximum,[],true,true,1,context).rune == "hush","release charge at boss")


func _targets() -> void:
	var state := {"foes":[{"hp":30,"name":"A","resist":"ice"},{"hp":20,"elite":"healer","name":"B","resist":"fire"}],
		"target":0,"remaining":30,"fortified":false,"sheets":[{"element":"fire","powers":{},"barrier":0}],
		"trial":"citadel","boss":false,"maximum":[50],"bleed":{0:4},"mark":6,"marker":1,"exposed":3,"chill":1}
	Field.initialize(state)
	var hp: Array[int] = [50]
	var events: Array[Dictionary] = []
	var team := [{"name":"A"}]
	state.remaining = 8
	_check(Field.choose(state,"weak",0) == 0 and Field.choose(state,"support",0) == 1,"independent priorities")
	Field.switch_to(state,1)
	_check(state.remaining == 20 and state.mark == 0 and state.bleed.is_empty(),"no status transfer")
	_check(Field.choose(state,"marked",0) == 0 and Field.choose(state,"element",0) == 0,"mark and resistance")
	_check(Field.adjust(state,0,"",10,{}) == 5,"resistance")
	state.bound[1] = true
	Expedition._citadel(events,state,hp,team)
	_check(events.is_empty(),"bound healer")
	state.bound.clear()
	Expedition._citadel(events,state,hp,team)
	_check(events.back().enemy_heal == 8 and events.back().foe == 0,"heal other foe")
	state.remaining = 0
	_check(not Expedition._next_foe(state,0) and state.target == 0 and state.remaining == 16,"kill out of order")
	_check(state.mark == 6 and state.bleed[0] == 4 and Field.adjust(state,0,"",10,{}) == 15,"status restored")
	state.boss = true
	var event := {"text":""}
	Field.advance_phase(state,event)
	_check(state.phase == 2 and state.burning and state.foes[0].resist == "fire","boss transition")
	state.remaining = 6
	Field.advance_phase(state,event)
	_check(state.phase == 3 and state.foes[0].resist == "ice","last phase")


func _gear() -> void:
	var p := Store.fresh()
	p.stock = {"gem":10,"ore":5}
	p.gold = 500
	_check(Loot.trade(p,"craft","coalhand") and p.stock.gem == 9 and not p.stock.has("ore"),"forge materials")
	_check(Loot.trade(p,"forge_vigour","coalhand") and p.stock.coalhand_vigour_1 == 1,"rare")
	p.dungeon.next_party = [{"gloves":"coalhand_vigour_1"}]
	var before := p.duplicate(true)
	_check(not Loot.trade(p,"forge_accuracy","coalhand_vigour_1") and before == p,"queued piece safe")
	p.dungeon.clear()
	_check(Loot.trade(p,"forge_vigour","coalhand_vigour_1") and Loot.trade(p,"forge_accuracy","coalhand_vigour_2"),"upgrade and reforge")
	_check(p.stock.coalhand_accuracy_2 == 1 and p.stock.gem == 4 and p.gold == 280,"craft costs")
	var hero := Characters.example("fighter")
	hero.merge({"gloves":"coalhand_accuracy_2","cloak":"mantle","socket":"ruby"})
	var sheet := Expedition.stats("fighter",10,[],hero.background,hero)
	_check(sheet.element == "fire" and sheet.powers.bind_open and sheet.sets.pyre == 3,"variants count for sets")
	_check(Loot.trade(p,"autosell"),"explicit opt in")
	p.report = {"loot":{}}
	Dungeons._collect(p,{"drops":["mantle_vigour_1","mantle_vigour_1","mantle_vigour_2","mantle_vigour_2"],"events":[{"text":""}]},false)
	_check(p.stock.mantle_vigour_1 == 1 and p.stock.mantle_vigour_2 == 2 and p.report.sales == Loot.value("mantle_vigour_1"),"only new rare duplicates sold")


func _adventure() -> Dictionary:
	var party := Characters.starter_party()
	for i in range(party.size()):
		party[i] = Characters.plan_to_twenty(party[i])
	party[0].merge({"targeting":"support","strict":true,"gloves":"coalhand","cloak":"mantle","socket":"ruby",
		"rules":[{"scope":"normal","when":"support","limit":1,"action":"bind","budget":"attempt","uses":1}]},true)
	party[1].targeting = "weak"
	party[2].rules = [{"scope":"boss","when":"burning","limit":1,"action":"cleanse"}]
	var sim := Arena.new(party,{"trial":"citadel"},[],20,"deep",4)
	var p: Dictionary = sim.profile
	p.stock = {"coalhand":1,"mantle":1,"ruby":1}
	_check(p.run.setup.trial == "citadel" and p.dungeon.budgets.get("0/0") == 1,"first attempt action")
	var path := "user://citadel-%s.cfg" % OS.get_process_id()
	_check(Store.write(p,path) == OK,"save")
	var offline := Store.read(path)
	_check(p == offline,"in-flight save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	while not p.run.is_empty():
		Dungeons.advance(p,p.run.started_at + p.run.duration,1)
	Dungeons.advance(offline,9999999,1000)
	_check(p == offline,"online and offline identical")
	var report: Dictionary = p.report
	_check(report.members[0].rule_hits[1] == 4,"one bind per attempt")
	for hero in report.members:
		var damage := 0
		var healing := 0
		for item in hero.actions.values():
			damage += item.damage
			healing += item.heal
		_check(damage == hero.damage and healing == hero.healed,"action accounting " + hero.name)
	_check(report.has("resists") and report.has("weakness"),"element metrics")
	var future := p.duplicate(true)
	Dungeons.start(future,"deep",1,0,123,0)
	_check(not Dungeons.history_text(future).is_empty(),"comparable history")
	var assigned := p.duplicate(true)
	assigned.presets["test"] = {"gear_routes":["wild"],"party":p.party.duplicate(true),"plan":p.strategy}
	assigned.party[0].erase("socket")
	assigned.party[0].targeting = "danger"
	_check(Store.write(assigned,path) == OK,"save assigned gear")
	assigned = Store.read(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var missing := assigned.duplicate(true)
	missing.stock.erase("ruby")
	Dungeons.start(missing,"wild",1,0,123,0)
	_check(not missing.party[0].has("socket"),"no partial outfit")
	Dungeons.start(assigned,"wild",1,0,123,0)
	_check(assigned.party[0].socket == "ruby" and assigned.party[0].targeting == "danger","apply gear, preserve tactics")
	return p


func _ui(p: Dictionary) -> void:
	var editor := Editor.new()
	editor.party = p.party.duplicate(true)
	editor.stock = p.stock
	editor.plan = p.strategy
	editor.route = "deep"
	editor.level = 20
	root.add_child(editor)
	await process_frame
	var rules: Array = editor.party[0].rules
	rules.clear()
	editor._counter_citadel(rules)
	editor._join("or",rules[2].groups[0],false)
	editor._condition("slot1",rules[2].groups[0],"")
	editor._condition("slot2",rules[2].groups[0],"2")
	await process_frame
	_check(editor._body.get_combined_minimum_size().x <= 1148,"rule editor fits")
	editor._reference = 0
	editor._another = 1
	editor._inspect_slot = "socket"
	editor._switch(3)
	_check(not editor._variant[0].has("socket") and editor.party[0].has("socket"),"arena equipment isolation")
	editor._inspect_slot = "class_2"
	editor._refresh()
	_check(not editor._variant[0].growth.has("class_2") and editor.party[0].growth.has("class_2"),"talent isolation")
	editor._count = 1
	editor._start()
	while not editor._jobs.is_empty():
		await process_frame
	await process_frame
	_check(editor._results.size() == 4,"four builds")
	_check(editor._body.get_combined_minimum_size().x <= 1148,"arena fits")
	editor.queue_free()
	var ledger := Ledger.new()
	root.add_child(ledger)
	ledger.refresh(p)
	await process_frame
	_check(ledger._body.get_child_count() > p.report.members.size() and ledger._body.get_combined_minimum_size().x <= 1156,"report fits at 1200")
	ledger.queue_free()
	ledger = Ledger.new()
	ledger.shop = true
	root.add_child(ledger)
	ledger.refresh(p)
	ledger._switch(true)
	_check(ledger._buying and ledger._body.get_child_count() > 0,"crafting catalog shown")
	ledger.queue_free()
	await process_frame
