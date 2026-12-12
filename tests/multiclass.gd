extends SceneTree

const Examples = preload("res://game/build_examples.gd")
const Characters = preload("res://game/characters.gd")
const Options = preload("res://game/build_options.gd")
const Expedition = preload("res://game/expedition.gd")
const Techniques = preload("res://game/techniques.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Resonance = preload("res://game/resonance.gd")
const Store = preload("res://game/profile_store.gd")
const Arena = preload("res://game/training_arena.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Loot = preload("res://game/loot.gd")
const Main = preload("res://game/main.tscn")

var failures := 0
var path := "user://multiclass-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failures += 1


func _stats(hero: Dictionary, level := 20) -> Dictionary:
	return Expedition.stats(hero.build,level,[],hero.background,hero)


func _run() -> void:
	_classes()
	_magic()
	_gear()
	_offline()
	await _workshop()
	DirAccess.remove_absolute(path)
	print("Multiclass checks: %d failures" % failures)
	quit(int(failures > 0))


func _classes() -> void:
	var pairs := 0
	for primary in Characters.CLASSES:
		for second in Characters.CLASSES:
			var hero := Characters.example(primary)
			var first := _stats(hero,1)
			hero.growth.class_2 = "second_" + second
			if primary == second:
				_check(_stats(hero).secondary.is_empty(),"cannot take main class twice")
				continue
			pairs += 1
			hero.growth.class_4 = second + "_00"
			hero.growth.class_6 = second + "_01"
			hero.growth.class_8 = second + "_08"
			hero.growth.class_10 = "second_" + primary
			hero.growth.class_12 = "trail_study"
			hero.growth.class_14 = "second_" + ("fighter" if second != "fighter" else "medic")
			hero.secondary_timing = "late"
			var choices := Characters.secondary_techniques(Characters.advancement(hero,20),20)
			_check(choices.size() == 3,"all three techniques for " + second)
			hero.secondary_technique = choices.back()
			var saved: Dictionary = Characters.roster([hero])[0]
			_check(first == _stats(saved,1), "no early benefits")
			_check(_stats(saved,2).secondary == second and _stats(saved,2).secondary_technique == choices[0], "entry")
			_check(_stats(saved,11).secondary_technique == choices[0] and _stats(saved,12).secondary_technique == choices[2],"technique level gate")
			var sheet := _stats(saved)
			_check(sheet.invested == 3 and sheet.growth.has("class_12"), "investment and archetype")
			for invalid in ["class_8","class_10","class_14"]:
				_check(not saved.growth.has(invalid),"second class restrictions " + invalid)
			var state := {"used":{},"round":0,"sheets":[sheet],"chill":0,"ward":0,"opening":0}
			var hp: Array[int] = [50]
			var maximum: Array[int] = [100]
			var id := Expedition._technique(sheet,state,0,[],hp)
			_check(id == sheet.technique,"main technique first")
			Techniques.hit(state,0,id,5,100,hp,maximum)
			_check(Expedition._technique(sheet,state,0,[],hp).is_empty(),"wait for round two")
			state.round = 1
			id = Expedition._technique(sheet,state,0,[],hp)
			_check(id == choices[2],"secondary technique follows")
			_check(Techniques.hit(state,0,id,5,100,hp,maximum).has("secondary_technique"),"record technique")
			_check(Expedition._technique(sheet,state,0,[],hp).is_empty(),"both budgets exhausted")
			saved.growth.erase("class_2")
			var pruned: Dictionary = Characters.roster([saved])[0]
			_check(not pruned.has("secondary_technique") and not pruned.growth.has("class_4") and pruned.growth.has("class_12"),"dependent choices")
	_check(pairs == 272,"all ordered combinations")


func _magic() -> void:
	var hero := Characters.example("fighter")
	hero.growth.class_2 = "second_runecaster"
	hero = Characters.plan_to_twenty(hero,true)
	hero.secondary_spell = "convergence"
	_check(_stats(hero).invested >= 3,"B invests in second class")
	_check(_stats(hero,1).spells.is_empty() and _stats(hero,2).spells == ["arc_flash"],"secondary spell unlock")
	_check(_stats(hero).spells == ["convergence"] and _stats(hero).rune_rank == 5,"minor spell rank")
	hero.path = "runesword"
	hero.spell_a = "arc_flash"
	var sheet := _stats(hero)
	_check(sheet.spells == ["arc_flash","convergence"] and sheet.spell_ranks.convergence == 5 and sheet.rune_rank == 10,"distinct spell ranks")
	_check(_stats(hero,2).spells == ["arc_flash","sparkneedle"],"no duplicate default")
	var events: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 724
	var hp: Array[int] = [60]
	var maximum: Array[int] = [80]
	var camp := {}
	Resonance.initialize(camp,[sheet])
	var state := {"camp":camp,"used":{},"ward":0,"opening":0,"shaken":-1,"chill":0,"warning":true,
		"sheets":[sheet],"front":0,"boss":true,"round":0,"count":1,"reacted":{},"exposed":0,"bleed":{}}
	sheet.used_gifts = {}
	sheet.barrier = 0
	sheet.spell_attack = 100
	sheet.gifts = []
	_check(Resonance.available(state) == 1,"initial resonance")
	var rules := [{"scope":"any","when":"always","limit":50,"action":"convergence"},{"scope":"any","when":"charging","limit":2,"action":"channel"}]
	var context := {"combat":state,"actor":0,"front":0}
	_check(Expedition._decision(rules,sheet,hp,maximum,[],false,true,6,context).action == "channel","skip unaffordable rune")
	Resonance.gain(state,{},1)
	_check(Expedition._decision(rules,sheet,hp,maximum,[],false,true,6,context).rune == "convergence","spend when ready")
	state.mark = 3
	state.marker = 1
	sheet.powers.prism = true
	sheet.powers.hourglass = true
	var enemy := {"armor":0,"hp":200}
	Expedition._cast_rune(events,rng,sheet,enemy,200,hp,maximum,[hero],0,"convergence",state)
	Expedition._party_effects(events.back(),state,[sheet],hp)
	_check(events.back().combo == 17 and events.back().rune_rank == 5,"detonation and rank")
	_check(events.back().get("refreshed",false) and not state.used.has(0),"hourglass restores main technique")
	_check(events.back().generated == 2 and events.back().cost == 2 and camp.resonance == 2,"spend before combo")
	Resonance.initialize(camp,[sheet])
	_check(camp.resonance == 2,"keep resonance across rooms")
	Expedition._cast_rune(events,rng,sheet,enemy,200,hp,maximum,[hero],0,"hush",state)
	_check(not state.warning and camp.resonance == 0,"interrupt without reaction")
	var old := events.size()
	Expedition._cast_rune(events,rng,sheet,enemy,200,hp,maximum,[hero],0,"zenith",state)
	_check(events.size() == old and camp.resonance == 0,"no overdraft")
	var overflow := {}
	Resonance.gain(state,overflow,5)
	_check(camp.resonance == 3 and overflow.overflow == 2,"resonance cap")
	_check(Tactics.clean_rules([{"scope":"any","when":"resonance","limit":80,"action":"zenith"}])[0].limit == 3,"clamp thresholds")
	_check(Expedition._decision([rules[1].merged({"when":"always"},true)],sheet,hp,maximum,[],false,true,6,context).is_empty(),"no channel at cap")


func _gear() -> void:
	var p := Store.fresh()
	var hero := Characters.example("medic")
	for id in Loot.UPGRADES:
		p.gold = Loot.craft_price(id)
		p.stock = Loot.UPGRADES[id].duplicate()
		var slot: String = Loot.ITEMS[id].slot
		var equipped := hero.duplicate(true)
		equipped[slot] = Loot.UPGRADES[id].keys()[0]
		p.dungeon.next_party = [equipped]
		var before := p.duplicate(true)
		_check(not Loot.trade(p,"craft",id) and p == before,"reserve item for planned group")
		p.dungeon.clear()
		p.party = [equipped]
		_check(not Loot.trade(p,"craft",id),"reserve active item")
		p.party.clear()
		_check(Loot.trade(p,"craft",id) and p.stock == {id:1} and p.gold == 0,"upgrade paid")
	hero.ring = "prism"
	hero.amulet = "hourglass"
	_check(Characters.roster([hero]).is_empty(),"one legendary item per character")


func _offline() -> void:
	var party := Characters.starter_party()
	party[1].growth.class_2 = "second_runecaster"
	party[1] = Characters.plan_to_twenty(party[1],true)
	party[1].secondary_spell = "fault"
	party[1].position = "vanguard"
	party[2] = Characters.example("runecaster")
	party[2].spell_a = "glimmer"
	party[2].spell_b = "zenith"
	party[2].spell_c = "hush"
	party[2].spell_d = "renewal"
	var arena := Arena.new(party,{"trial":"siege"},[],20,"deep",4)
	var online := arena.profile.duplicate(true)
	_check(Store.write(online,path) == OK,"save")
	var offline := Store.read(path)
	_check(online == offline,"load")
	while not online.run.is_empty():
		Dungeons.advance(online,online.run.started_at + online.run.duration,1)
	Dungeons.advance(offline,9999999,1000)
	_check(online == offline,"identical offline results")
	var member: Dictionary = online.report.members[1]
	_check(member.get("secondary_technique",0) > 0 and member.get("cost",0) > 0,"live report")


func _workshop() -> void:
	var game = Main.instantiate()
	game.profile_path = path + ".ui"
	root.add_child(game)
	await process_frame
	var setup = game._setup
	setup.configure(Characters.starter_party(),false)
	setup.focus_member(1,setup.LEVEL_STEP,2)
	setup._toggle_plan()
	setup._change_growth("class_2","second_runecaster")
	setup._fill_plan(true)
	setup._pick_step(1)
	var menu: Button = setup._options.find_child("secondary_spell",true,false)
	menu.pressed.emit()
	_check(setup._gallery.get_node("ChoiceCards").get_child_count() > 1,"minor spell selection")
	setup._change("secondary_spell","convergence")
	setup._change("secondary_technique","detonate")
	setup._open_strategy()
	var editor = setup._editor
	editor._reserve(editor.party[1].rules,["convergence"],{"convergence":"Sammenfall"})
	_check(editor.party[1].rules[0].scope == "boss" and editor.party[1].rules[0].limit == 2,"reserve preset")
	await process_frame
	_check(editor._body.get_combined_minimum_size().x <= 1148, "rule controls fit")
	editor.closed.emit(true)
	_check(setup._drafts[1].secondary_spell == "convergence" and setup._drafts[1].secondary_technique == "detonate","workshop retains choices")
	for i in range(Examples.LIST.size()):
		var sample := Examples.entry(i)
		_check(sample.party.size() == 4 and sample.plan.trial == "siege","example party")
		for hero in sample.party:
			_check(Characters.available_choices(hero,20) == 0,"example is complete")
	setup._open_strategy()
	editor = setup._editor
	editor._switch(2)
	editor._load_preset(2)
	editor._reference = 3
	editor._test_level = 20
	editor._count = 2
	editor._switch(3)
	editor._start()
	while not editor._jobs.is_empty():
		await process_frame
	_check(editor._results.size() == 2 and editor.presets.is_empty(),"built-in arena samples")
	editor.closed.emit(false)
	_check(setup._drafts[1].secondary_spell == "convergence","discard example")
	var trial := Arena.new(Examples.entry(2).party,{"trial":"duel"},[],20,"deep",1)
	game._profile = trial.profile
	var run: Dictionary = game._profile.run
	run.started_at = Time.get_unix_time_from_system()
	game._last_log_index = -2
	game._tick()
	_check(game._resonance.visible and game._resonance.text == "Resonans 1/3","resonance HUD starts at one")
	for e in run.events:
		if e.has("generated") and e.generated > 0:
			run.started_at = Time.get_unix_time_from_system() - e.at
			game._tick()
			_check(game._resonance.text == "Resonans %d/3" % e.resonance,"replay resource changes")
			break
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(path + ".ui"):
		DirAccess.remove_absolute(path + ".ui")
