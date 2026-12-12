extends SceneTree

const Expedition = preload("res://game/expedition.gd")
const Characters = preload("res://game/characters.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Arena = preload("res://game/training_arena.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Loot = preload("res://game/loot.gd")
const Store = preload("res://game/profile_store.gd")
const Main = preload("res://game/main.tscn")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	_conditions()
	_engraving()
	_orders()
	_simulation()
	await _interface()
	print("Command checks: %d failures" % failures)
	quit(1 if failures else 0)


func _conditions() -> void:
	var hp: Array[int] = [7,2,10]
	var maximum: Array[int] = [10,20,10]
	var context := {"actor":2,"front":0,"round":0,"combat":{"ward":0,"target":0,"foes":[{"command":"banner","trait":"curse"}]}}
	var sheet := Expedition.stats("medic",1,[])
	sheet.audit = {}
	var rule := {"scope":"any","when":"self","limit":20,"join":"or","when2":"front","limit2":75,"action":"treat"}
	var choice := Expedition._decision([rule],sheet,hp,maximum,[],true,false,1,context)
	_check(choice.patient == 0,"OR uses the successful patient condition")
	rule.join = "and"
	_check(Expedition._decision([rule],sheet,hp,maximum,[],true,false,1,context).is_empty(),"AND requires both conditions")
	_check(sheet.audit[1].condition == 1 and sheet.audit[0] == 1,"fallthrough")
	rule.when = "first"
	choice = Expedition._decision([rule],sheet,hp,maximum,[],true,false,1,context)
	_check(choice.patient == 0,"AND secondary patient")
	rule.when2 = "danger"
	rule.when = "leader"
	rule.action = "hold"
	_check(Tactics.clean_rules([rule],false,true) == [rule] and Tactics.matches(rule,false,1,hp,maximum,0,context),"reaction criteria")
	rule.action = "bold"
	rule.when = "team"
	_check(Tactics.clean_rules([rule],true).is_empty(),"reject combat-only route condition")
	rule.when2 = "stage"
	rule.limit2 = 12
	rule.limit = 60
	var route: Dictionary = Tactics.clean_rules([rule],true)[0]
	_check(route.limit2 == 8 and not Tactics.matches(route,false,7,hp,maximum,0) and Tactics.matches(route,false,8,hp,maximum,0),"route threshold")
	rule.erase("join")
	_check(Tactics.clean_rules([rule],true).is_empty(),"malformed compound cannot become unconditional")
	rule = {"scope":"any","when":"always","limit":50,"action":"hush"}
	sheet.spells = ["hush"]
	sheet.audit.clear()
	Expedition._decision([rule],sheet,hp,maximum,[],true,false,1,context)
	_check(sheet.audit[1].resonance == 1,"shortage diagnosis")


func _engraving() -> void:
	var hero := Characters.example("fighter")
	hero.engraving = "frost"
	_check(Characters.roster([hero]).is_empty(),"no engraving without worn item")
	hero.ring = "falcon"
	hero.erase("engraving")
	var base := Expedition.stats(hero.build,10,[],hero.background,hero)
	for id in Loot.ENGRAVINGS:
		hero.engraving = id
		_check(Characters.roster([hero]) == [hero],"save engraving " + id)
		var sheet := Expedition.stats(hero.build,10,[],hero.background,hero)
		_check(sheet.strike < base.strike or sheet.armor < base.armor,"cost " + id)
		var key := "engraving_" + String(id)
		_check(sheet.gifts.any(func(gift): return gift[0] == key) and Expedition.effect_title(key) == Loot.ENGRAVINGS[id].title,"gift " + id)


func _orders() -> void:
	for id in Expedition.Bestiary.COMMANDS:
		for stopped in [false,true]:
			var events: Array[Dictionary] = []
			var hp: Array[int] = [100]
			var state := {"order_event":{"command":id},"exposed":int(stopped),"chill":int(stopped),"ward":0,
				"warning":not stopped,"sheets":[{"powers":{},"barrier":0}],"maximum":[100],"round":1 if id == "oracle" else 0}
			if id != "oracle":
				_check(Tactics._test(id,1,1,hp,[100],0,{"combat":state}),"pending order")
			Expedition._orders(events,state,hp,[{"name":"A"}])
			if id != "oracle":
				_check(not Tactics._test(id,1,1,hp,[100],0,{"combat":state}),"resolved order")
			_check(state.order_event.order_stopped == stopped,id + " counter")
			if id == "banner":
				_check(state.rally != stopped,"banner bonus")
			else:
				_check((hp[0] == 100) == stopped,"damage " + id)
			var size := events.size()
			Expedition._orders(events,state,hp,[{"name":"A"}])
			_check(events.size() == size,"no duplicate order")


func _simulation() -> void:
	var team := Characters.starter_party()
	for i in range(team.size()):
		team[i] = Characters.plan_to_twenty(team[i])
	team[1].ring = "falcon"
	team[1].engraving = "rift"
	team[1].rules = [{"scope":"any","when":"leader","limit":1,"join":"and","when2":"first","limit2":1,"action":"heavy"},
		{"scope":"any","when":"always","limit":1,"action":"double"}]
	var plan := {"trial":"command","focus":"leader","tactic":"bold"}
	var arena := Arena.new(team,plan,[],20,"deep",5)
	var p: Dictionary = arena.profile.duplicate(true)
	p.stock.falcon = 1
	var normal: Dictionary = Arena.new(team,{"tactic":"bold"},[],20,"deep",1).profile.run
	_check(normal.success and p.run.success and normal.xp == p.run.xp and p.run.gold == normal.gold + 10,"gold only, no bonus XP")
	var filename := "user://command-%d.cfg" % OS.get_process_id()
	_check(Store.write(p,filename) == OK,"write tactics")
	var loaded := Store.read(filename)
	_check(loaded == p,"load tactics and in-flight counters")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))
	for group in p.run.setup.region.packs.values():
		_check(group[0].has("command") and group.filter(func(m): return m.has("command")).size() == 1,"leader priority")
	while not p.run.is_empty():
		Dungeons.advance(p,p.run.started_at + p.run.duration,1)
	Dungeons.advance(loaded,9999999,1000)
	_check(p == loaded,"offline parity")
	var hero: Dictionary = p.report.members[1]
	_check(hero.get("effects",{}).get("engraving_rift",0) > 0,"engraving applied in combat")
	_check(hero.rule_hits.get(1,0) > 0 and hero.audit[2].priority == hero.rule_hits[1],"priority trace")
	_check(not Dungeons.rule_diagnostics(hero).is_empty(),"report feedback")
	_check(p.report.commands.size() == 3 and p.report.orders >= p.report.stopped,"order totals")
	_check(p.report.get("wipe",0) + p.report.get("timeout",0) + p.report.get("other",0) == p.report.retreats,"retreat classification")
	var seen := 0
	for n in range(8):
		var run: Dictionary = Arena.new(team,{"focus":"danger"},[],20,"keep",1,Arena.SEED+n).profile.run
		for group in run.setup.region.packs.values():
			var previous_safe := false
			for mob in group:
				if Tactics.dangerous(Expedition.ENEMIES[mob.type]):
					_check(not previous_safe,"danger priority")
					seen += 1
				else:
					previous_safe = true
	_check(seen > 0,"danger targets present")


func _interface() -> void:
	var game := Main.instantiate()
	var ui_path := "user://command-ui-%d.cfg" % OS.get_process_id()
	game.profile_path = ui_path
	root.add_child(game)
	await process_frame
	var workshop = game._setup
	workshop.configure(Characters.starter_party(),false,20,[],[],{"falcon":1})
	workshop._pick_step(4)
	workshop._change("ring","falcon")
	workshop._change("engraving","frost")
	_check(workshop._drafts[0].engraving == "frost","workshop engraving")
	workshop._change("ring","")
	_check(not workshop._drafts[0].has("engraving"),"last item removed")
	workshop._open_strategy()
	var editor = workshop._editor
	var rules: Array = editor.party[0].rules
	editor._add_rule(rules,false)
	editor._join("and",rules[0],false)
	editor._condition("round",rules[0],"2")
	_check(rules[0].limit2 == 2 and rules[0].limit == 50,"independent thresholds")
	await process_frame
	_check(editor._body.get_combined_minimum_size().x <= 1148,"nested rules fit")
	editor._join("",rules[0],false)
	_check(not rules[0].has("when2") and Tactics.clean_rules(rules) == rules,"remove second condition")
	rules.clear()
	editor._counter_orders(rules,{"acid":"Syrebrygg"})
	_check(rules[0].when == "banner" and rules[1].when == "drain" and Tactics.clean_rules(rules) == rules,"counter template")
	editor._switch(1)
	editor._change_trial("command")
	await process_frame
	_check(editor._body.get_combined_minimum_size().x <= 1148,"group fit")
	_check(tr("Fanebærer gir ordre") == "Standard bearer preparing order","localized condition")
	editor._switch(3)
	editor._count = 2
	editor._start()
	while not editor._jobs.is_empty():
		await process_frame
	await process_frame
	_check(editor._results[0].trial == "command" and editor._results[0].orders > 0,"arena renders command results")
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".language",".audio"]:
		if FileAccess.file_exists(ui_path+suffix):
			DirAccess.remove_absolute(ui_path+suffix)
