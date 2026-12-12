extends SceneTree

const Characters = preload("res://game/characters.gd")
const Expedition = preload("res://game/expedition.gd")
const Options = preload("res://game/build_options.gd")
const Mastery = preload("res://game/mastery.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Arena = preload("res://game/training_arena.gd")
const Editor = preload("res://game/strategy_editor.gd")
const Examples = preload("res://game/build_examples.gd")
const Store = preload("res://game/profile_store.gd")
const Main = preload("res://game/main.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _stats(hero: Dictionary, level := 1) -> Dictionary:
	return Expedition.stats(hero.build,level,[],hero.background,hero)


func _run() -> void:
	_branches()
	_specials()
	_hazards()
	var sample := Examples.entry(5)
	_runs(sample.party)
	await _controls(sample)
	print("Guild checks: %d failures, %d paths, %d catalog entries" % [failures,Options.PATHS.size(),Options.TALENTS.size()])
	quit(1 if failures else 0)


func _branches() -> void:
	_check(Mastery.FORKS.size() == 79 and Options.PATHS.size() == 81,"all automatic paths have alternate routes")
	for path: String in Mastery.FORKS:
		var hero := Characters.example(Options.PATHS[path].build)
		hero.path = path
		var original := _stats(hero,20)
		_check(not original.growth.has("style_7"),path + " legacy fallback")
		for i in range(2):
			var root_id := path + "_fork" + str(i)
			var final_id := path + "_fork" + str(3+i)
			hero.growth.style_7 = root_id
			hero.growth.style_20 = final_id
			var sheet := _stats(hero,20)
			_check(sheet.growth.get("style_20") == final_id,path + " legal finisher")
			_check(not _stats(hero,19).growth.has("style_20"),path + " finisher waits for 20")
			_check(not _stats(hero,6).growth.has("style_7"),path + " style waits for 7")
			_check(sheet.gifts.size() == original.gifts.size() + int(path == "watch" and i == 1),path + " replaces automatic gift")
			hero.growth.style_7 = path + "_fork" + str(1-i)
			_check(not _stats(hero,20).growth.has("style_20"),path + " prune dependent choice")
	var singer := Characters.example("skald")
	singer.growth.style_7 = "chorus_fork0"
	singer.growth.style_20 = "chorus_fork3"
	var source := _stats(singer,20)
	source.position = "rear"
	source.used_gifts = {}
	var state := {"front":1,"sheets":[source,_stats(Characters.example("fighter"))],
		"round":1,"boss":false,"count":1,"ward":0,"opening":0}
	Mastery.strike(source,state,0,[10,10],[10,10],1,[],{})
	_check(state.opening == 2 and state.pulse == 14,"cascade improves pulse")
	_check(Mastery.strike(state.sheets[1],state,1,[10,10],[10,10],1,[],{}) == 15,"ally uses cascade")
	_check(not state.has("pulse_owner"),"pulse spent")


func _rule(action: String, condition := "always") -> Dictionary:
	return {"scope":"any","action":action,"when":condition,"limit":2}


func _specials() -> void:
	var party := [Characters.example("skald"),Characters.example("alchemist")]
	var sheets: Array[Dictionary] = [_stats(party[0]),_stats(party[1])]
	_check(sheets[0].strike_attribute == "charisma" and sheets[1].strike_attribute == "intelligence","class kits")
	_check(sheets[0].supply == 3 and sheets[1].supply == 3,"starter talents add supplies")
	var events: Array[Dictionary] = []
	var hp: Array[int] = [4,8]
	var maximum: Array[int] = [30,40]
	var state := {"sheets":sheets,"front":1,"target":0,"maximum":maximum,"round":0,"camp":{"resonance":1},
		"opening":0,"ward":0,"exposed":0,"shaken":-1,"bleed":{}}
	var context := {"actor":0,"front":1,"combat":state}
	var rules := [_rule("acid"),_rule("march","supply"),_rule("double")]
	var choice := Expedition._decision(rules,sheets[0],hp,maximum,[],false,false,1,context)
	_check(choice.number == 2,"unavailable class action skipped")
	Expedition._specialty(events,state,hp,party,0,choice)
	_check(state.opening == 3 and state.chorus == sheets[0].potency+2 and events.back().rule == 2,"march bonus")
	var plus: int = state.chorus
	_check(Mastery.strike(sheets[0],state,0,hp,maximum,1,[],{}) == 1,"cannot spend own verse")
	_check(Mastery.strike(sheets[1],state,1,hp,maximum,1,[],{}) == 1+plus,"march consumed by ally")
	Expedition._specialty(events,state,hp,party,0,{"action":"rest_song","number":1,"patient":0})
	_check(events.back().healed.size() == 2 and hp[0] > 4 and hp[1] > 8,"party healing")
	_check(Expedition._decision(rules,sheets[0],hp,maximum,[],false,false,1,context).number == 3,"reserve last verse")
	Expedition._specialty(events,state,hp,party,1,{"action":"acid","number":1})
	_check(state.exposed == 5 and state.bleed[1] == sheets[1].potency,"solvent and delayed damage")
	sheets[1].path = "tonic"
	hp[0] = 0
	Expedition._specialty(events,state,hp,party,1,{"action":"elixir","number":1,"patient":0})
	_check(hp[0] > 0 and sheets[0].barrier == 6,"tonic revives and shields")
	sheets[0].path = "echoist"
	sheets[0].used_gifts = {}
	Expedition._specialty(events,state,hp,party,0,{})
	_check(state.camp.resonance == 2 and sheets[0].supply == 0,"echo and resource depletion")
	_check(not Expedition._specialty(events,state,hp,party,0,{}),"no free verses")


func _hazards() -> void:
	var party := [Characters.example("fighter"),Characters.example("rogue")]
	var sheets: Array[Dictionary] = [_stats(party[0]),_stats(party[1])]
	var hp: Array[int] = [100,20]
	for sheet in sheets:
		sheet.hp = 100
		sheet.strike = -100
		sheet.technique = ""
	sheets[0].position = "vanguard"
	var maximum: Array[int] = [100,100]
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	var foe := {"name":"Test","hp":9000,"armor":100,"strike":-100,"bonus":1,"die":4}
	var events: Array[Dictionary] = []
	Expedition._fight(events,rng,sheets,foe,hp,maximum,party,false,10,[],false,1,{"curses":Tactics.CURSES.keys()})
	var hunted := events.filter(func(e): return e.get("curse") == "hunt")
	_check(hunted.size() == 2 and hunted[0].target == 1,"haste and hunt")
	_check(events.filter(func(e): return e.get("curse") == "decay").size() == 4,"decay per living ally")
	_check(hp == [80,0],"decay hits everyone and skips the fallen")


func _runs(party: Array) -> void:
	var plan := Tactics.strategy({"curses":["hunt","haste","hunt","invalid"]})
	_check(plan.curses == ["haste","hunt"],"canonical challenge order")
	_check(Dungeons.history_key({"id":"deep"}) == "deep","legacy history key")
	var sim := Arena.new(party,plan,[],20,"deep",3)
	var online := sim.profile.duplicate(true)
	var filename := "user://guild-%d.cfg" % OS.get_process_id()
	_check(Store.write(online,filename) == OK,"save")
	var offline := Store.read(filename)
	_check(online == offline,"round trip")
	while not online.run.is_empty():
		Dungeons.advance(online,online.run.started_at+online.run.duration,1)
	Dungeons.advance(offline,999999,1000)
	_check(online == offline and offline.report.clears > 0,"offline parity")
	_check(online.records.get("deep_normal") == 3 and online.stock.get("gem",0) >= online.report.clears,"record and rewards")
	_check(Dungeons.history_key(online.report) == "deep_haste_hunt","history per combination")
	_check(online.report.members[3].get("specials",{}).get("acid",0) > 0,"report counts brews")
	Dungeons.set_strategy(sim.profile,{"curses":["decay"]})
	_check(sim.profile.run.setup.curses == plan.curses,"queued curse waits for rest")
	Dungeons.advance(sim.profile,999999,1000)
	_check(sim.profile.report.trial == "mixed" and sim.profile.strategy.curses == ["decay"],"mixed session")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))


func _controls(sample: Dictionary) -> void:
	var ui := Editor.new()
	ui.party = sample.party
	ui.plan = sample.plan
	ui.level = 20
	ui.route = "deep"
	root.add_child(ui)
	await process_frame
	ui._switch(1)
	ui._toggle_curse(true,"hunt",false)
	ui._switch(3)
	ui._toggle_curse(true,"decay",true)
	ui._reference = 0
	ui._count = 1
	ui._start()
	_check(ui.plan.curses == ["hunt"] and ui._jobs.size() == 2,"arena leaves draft intact")
	for job in ui._jobs:
		_check(job.profile.run.setup.curses == ["hunt","decay"],"same modifiers on both sides")
	ui._cancel()
	ui.queue_free()
	await process_frame
	var main := Main.instantiate()
	var ui_path := "user://guild-ui-%d.cfg" % OS.get_process_id()
	main.profile_path = ui_path
	root.add_child(main)
	await process_frame
	var workshop = main._setup
	workshop.configure(sample.party,false,20)
	workshop.focus_member(0,workshop.LEVEL_STEP,7)
	var option: Button = workshop._options.find_child("chorus_fork1",true,false)
	_check(option != null and not option.disabled,"workshop branch at 7")
	option.pressed.emit()
	workshop._select_level(20)
	_check(workshop._options.find_child("chorus_fork3",true,false).disabled,"other capstone remains locked")
	_check(not workshop._options.find_child("chorus_fork4",true,false).disabled,"linked capstone unlocked")
	for action in ["march","rest_song","elixir","acid","channel","breach"]:
		main._show_action({"move":action,"actor":0,"cue":"open","text":"Test"},sample.party)
		_check(main._action_title.text == Tactics.ACTIONS[action] and main._action_actor.text == sample.party[0].name,"action " + action)
	main.queue_free()
	await process_frame
	for suffix in ["",".bak",".language",".audio"]:
		if FileAccess.file_exists(ui_path+suffix):
			DirAccess.remove_absolute(ui_path+suffix)
