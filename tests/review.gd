extends SceneTree

const Store = preload("res://game/profile_store.gd")
const C = preload("res://game/characters.gd")
const D = preload("res://game/dungeons.gd")
const E = preload("res://game/expedition.gd")
const Search = preload("res://game/build_search.gd")
const GM = preload("res://game/local_gm.gd")
const Sound = preload("res://game/soundscape.gd")
const Lang = preload("res://game/language.gd")
var failures := 0
var path := "user://regression-%d.cfg" % OS.get_process_id()


class RecordingSound:
	extends Sound
	var cues := []

	func play(id: String, _pitch := 1.0) -> void:
		cues.append(id)


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	_storage()
	_nested()
	_loot()
	_secondary_hits()
	_companions()
	_search()
	_services()
	_ordering()
	_fight()
	for suffix in ["",".bak",".invalid",".audio",".language"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	print("Review checks: %d failures" % failures)
	quit(int(failures > 0))


func _storage() -> void:
	var p := Store.fresh()
	var hero := C.example("fighter")
	var id := C.Loot.Heir.roll(C.Loot.ITEMS,"deep",1,23,9)
	var slot: String = C.Loot.ITEMS[id].slot
	hero[slot] = id
	p.presets["A"] = {"party":[hero],"plan":{}}
	p.gold = 52
	check(Store.write(p,path) == OK,"save preset without owned gear")
	C.Loot.ITEMS.erase(id)
	check(Store.read(path).presets.get("A",{}).get("party",[]).size() == 1 and C.Loot.ITEMS.has(id),"restore historical serial")
	var size := C.Loot.ITEMS.size()
	check(C.Loot.Heir.preview(C.Loot.ITEMS,id,3).serial == 9 and C.Loot.ITEMS.size() == size,"preview leaves catalog intact")
	check(C.Loot.Heir.roll(C.Loot.ITEMS,"deep",0,1,1) == "","empty drop pool")
	p.gold = 100
	check(Store.write(p,path) == OK,"rotate save")
	for invalid in ["[save]\nversion=1\nprofile={","[save]\nversion=2\nprofile={}","garbage"]:
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(invalid)
		file.close()
		check(Store.read(path).gold == 52,"recover previous save")
	check(Store.write(p,path) == OK and FileAccess.get_file_as_string(path+".invalid") == "garbage","preserve unreadable save")
	var broken := {"stock":[],"run":"no","report":1,"dungeon":false,"party":1,"locked":true,"sigils":{},"gold":-10,"xp":"x","field_seconds":-1,"training":[1,"tools"],"serial":-4}
	check(Store.write(broken,path) == OK,"write invalid fields")
	var safe := Store.read(path)
	check(safe.gold == 0 and safe.xp == 0 and safe.serial == 0 and safe.field_seconds == 0 and safe.training == ["tools"],"validate numbers and elements")
	check(safe.run == {} and safe.stock == {} and safe.dungeon == {} and safe.report == {} and safe.locked == {} and safe.sigils == [],"validate containers")
	check(not FileAccess.file_exists(path+".tmp"),"no temporary save")


func _search() -> void:
	var team := [C.example("warden"),C.example("medic")]
	team[0].profiles = {"empty":{"rules":[]},"boss":{"rules":[],"targeting":"danger"}}
	var search := Search.new(team,{"depth":9},[],12,"deep",1,0,"bosses")
	check(search.variant(search.candidates[0]).party[0].profiles.empty.rules.is_empty(),"no charge requirement in empty profile")
	search.single = 1
	search.single = -1
	check(search.cleaner == 0,"recompute cleaner")
	search.restrict({"targeting":true,"sequence":true,"gain_mode":true,"branch":true})
	check(search.total() == 6,"one probe group, baseline, one finalist and cleanse")
	var done := false
	for step in range(500):
		done = search.step()
		if done:
			break
	check(done and search.progress() == search.total(),"restricted search finishes")
	check(search.finalists.any(func(entry): return entry.get("cleanses",false) and entry.party[0].profiles.boss.rules[0].action == "cleanse"),"inject cleanse into boss profile")
	check(team[0].profiles.boss.rules.is_empty(),"baseline is unchanged")
	var p := Store.fresh()
	D.set_party(p,team)
	D.set_party(p,[])
	check(p.party == team,"ignore empty party")
	var row := D.Guild.row()
	check(D.Guild.validate(p,[row],[]) == "","valid guild order")
	for bad in [{"team":"gone"},{"amount":0},{"goal":"level","amount":21},{"limit":1000},{"goal":"find","item":"missing"},{"route":"missing"}]:
		check(D.Guild.validate(p,[row.merged(bad,true)],[]) != "","reject malformed order")
	p.presets["A"] = {"party":team,"plan":{}}
	var crew := {"team":"A","job":"ore"}
	check(D.Guild.validate(p,[row],[crew,crew]) != "","reject duplicate worker")


func _services() -> void:
	var gm := GM.new()
	root.add_child(gm)
	var replies := []
	gm.finished.connect(func(result,_message): replies.append(result))
	var data := JSON.stringify({"response":JSON.stringify(GM.Adventures.DEFAULT)}).to_utf8_buffer()
	gm._receive(HTTPRequest.RESULT_SUCCESS,200,[],data)
	gm._fixed = {"direct_trial":"rubble","quiet_trial":"lock"}
	gm._receive(HTTPRequest.RESULT_SUCCESS,200,[],data)
	gm._receive(HTTPRequest.RESULT_SUCCESS,200,[],"{}".to_utf8_buffer())
	gm._receive(HTTPRequest.RESULT_SUCCESS,500,[],data)
	check(gm.max_redirects == 0 and replies == [GM.Adventures.DEFAULT,{},{},{}],"validate local GM replies")
	gm.free()
	var sound := RecordingSound.new()
	root.add_child(sound)
	sound.configure(path)
	var run := {"started_at":12,"events":[{"cue":"hero_attack"},{"cue":"cover"}]}
	sound.event(run,0,0.1,"inventor")
	sound.event(run,0,0.2,"inventor")
	check(sound._last == "12/0","deduplicate timeline cue")
	sound.event(run,1,1.0,"medium")
	check(sound.cues == ["bolt"] and sound._last == "12/1","skip stale cues permanently")
	sound.free()
	Lang.configure(path)
	check(tr("Avbryt · Mål · Lag · +1 åpning") == "Cancel · Goal · Craft · +1 opening","menu translations")
	check(tr("+4 runeskade · +1 skadevern · +2 heling · +3 angrep · +2 runeangrep") == "+4 rune damage · +1 damage reduction · +2 healing · +3 attack · +2 rune attack","item stat tokens")
	check(tr("Fienden har vern · +5 forsvar og 3 skadevern") == "Enemy ward · +5 defense and 3 damage reduction","translated siege")
	check(tr("Røver · Lykteånd · vern · merke · svekkelse") == "Brigand · Lantern Spirit · ward · mark · chill","enemy and status names")
	for gem in ["ruby","sapphire"]:
		check(tr(C.Loot.ITEMS[gem].effect).ends_with("on all routes."),"stone description "+gem)
	var sheet := preload("res://game/character_sheet.gd").new()
	var panel := VBoxContainer.new()
	sheet._stock = {"hourglass":1,"iron":1}
	sheet._party = [{"ring":"prism"},{"name":"Røver","amulet":"iron"}]
	sheet._gear_slot(panel,sheet._party[0],"amulet","Test","ring",C.Loot.ITEMS,["hourglass","iron"])
	var menu := panel.get_node("amulet") as OptionButton
	check(menu.is_item_disabled(1) and menu.get_item_text(1).contains("Only one legendary item"),"blocked legendary explained")
	check(menu.is_item_disabled(2) and menu.get_item_text(2).ends_with("Røver"),"owner name preserved")
	panel.free()
	sheet.free()
	Lang.release()


func _ordering() -> void:
	var orders = D.Tactics.Orders
	var wait := {"when":"acted","scope":"any","limit":2,"action":"heavy"}
	var state := {"round":0,"boss":false}
	var party := [{"rules":[wait.merged({"join":"and","when2":"acted","limit2":3})]},{},{}]
	check(orders.sequence([0,1,2],party,state) == [1,2,0],"wait for two allies")
	party[0].rules = [wait.merged({"join":"and","when2":"exact","limit2":1,"negate2":true})]
	check(orders.sequence([0,1,2],party,state) == [0,1,2],"negated round gate")
	party[0].rules = [wait.merged({"scope":"boss"},true),wait]
	party[1].rules = [wait.merged({"limit":3},true)]
	party[2].rules = [wait]
	check(orders.sequence([0,1,2],party,state)[0] != 0,"only break a cycle inside it")
	state = {"hp":[0,12],"ailments":{0:{"burn":{}},1:{}},"count":2}
	var hero := {"profiles":{"danger":{"rules":[]},"pack":{"rules":[]}}}
	check(orders.profile(hero,state,0).reason == orders.PROFILES.pack,"profile priority")
	state.count = 1
	check(not orders.profile(hero,state,0).has("reason"),"ignore fallen allies")
	for key in ["groups","posture","budget"]:
		party = [{"rules":[{"scope":"any","when":"always",key:true},wait]},{}]
		check(orders.sequence([0,1],party,{"round":0,"boss":false}) == [1,0],"conditional fallback "+key)
	var context := {"actor":0,"combat":{"sheets":[{"powers":{"antidote":true}}],"ailments":{0:{"toxic":{}}}}}
	check(orders.count("infected",context,[5],[10]) == 0,"antidote prevents toxic count")
	check(orders.actual("ally",50,context,[5,0],[10,10]).begins_with("0.0%"),"ally trace matches lowest")
	check(D.Tactics._combine("front_below","first","and") == "front_below","retain front patient")


func _fight() -> void:
	var team := [C.example("warden"),C.example("fighter"),C.example("rogue")]
	var sheets: Array[Dictionary] = []
	for hero in team:
		var sheet := E.stats(hero.build,20,[],hero.background,hero)
		sheet.armor = 100-sheets.size()
		sheet.strike = 100
		sheet.move = "heavy"
		sheets.append(sheet)
	sheets[1].powers.breach = true
	sheets[1].breaches = 1
	var hp: Array[int] = [500,500,500]
	var enemy := {"name":"A","armor":1,"strike":1,"bonus":1,"die":4,"hp":100000,"immune":"physical"}
	var events: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	E._resolve_fight(events,rng,sheets,enemy,hp,hp.duplicate(),team,false,1,[],true,1,{"trial":"siege"})
	var breach := events.find_custom(func(e): return e.get("move") == "breach")
	check(breach >= 0 and breach + 1 < events.size() and events[breach+1].get("cue") == "enemy_attack","boss acts after second hero breaches")
	check(events.any(func(e): return e.has("immune")) and not events.any(func(e): return e.has("signature") or e.has("technique")),"immune hits save signatures and techniques")
	var state := {"trial":"crypt","taunt":-1,"threat":{0:0,1:25,2:30},"ward":0}
	check(E._intended_target(state,sheets,hp) == 2,"highest threat above original threshold")

	var solo := [C.example("fighter")]
	var fighter := E.stats("fighter",1,[],solo[0].background,solo[0])
	sheets.assign([fighter])
	hp.assign([500])
	events.clear()
	enemy = {"name":"B","armor":1,"strike":100,"bonus":10,"die":4,"hp":100000}
	E._resolve_fight(events,rng,sheets,enemy,hp,hp.duplicate(),solo,false,1,[],false,1,{"trial":"tempest"})
	check(events.filter(func(e): return e.text.contains("Mister turen")).size() == 2,"end-of-round stun lasts two full turns")
	var route := {"trial":"vault","routes":[{"scope":"any","when":"always","limit":1,"action":"direct"}]}
	var arena := Search.Arena.new(solo,route,[],12,"deep",1)
	check(arena.profile.run.setup.tactic == "direct" and arena.profile.run.events.any(func(e): return e.get("unlocked",false) or e.text.contains("Alarm!")),"direct still resolves vault")


func _nested() -> void:
	var p := Store.fresh()
	D.set_party(p,[C.example("fighter")])
	p.presets["A"] = {"party":p.party,"plan":D.Tactics.strategy({})}
	p.orders = [D.Guild.row()]
	p.crews = [{"team":"A","job":"ore"}]
	check(D.start_queue(p,18,0.0),"valid nested save")
	check(Store._restore(p.duplicate(true)) == p,"valid nested fields preserved")
	for bad in [{"party":[{}]},{"guild":{"rows":[0]}},{"report":{"loot":{}}}]:
		var clean := Store._restore(p.duplicate(true).merged(bad,true))
		check(clean.run.is_empty() and clean.guild.is_empty() and clean.dungeon.is_empty(),"drop invalid active session")
	for bad in [{"rest":1},{"location":"missing"},{"gold":-1},{"xp":-1}]:
		var sample := p.duplicate(true)
		sample.run.merge(bad,true)
		check(Store._restore(sample).run.is_empty(),"reject invalid run "+str(bad))
	for bad in [{"hp":-1},{"party_hp":[]},{"party_hp":["x"]}]:
		var sample := p.duplicate(true)
		sample.run.events[0].merge(bad,true)
		check(Store._restore(sample).run.is_empty(),"reject invalid snapshot")
	for bad in [{"failed":[]},{"members":[0]},{"indices":[1]},{"sigils":0},{"curses":0}]:
		var sample := p.duplicate(true)
		sample.report.merge(bad,true)
		check(Store._restore(sample).report.is_empty(),"reject invalid report "+str(bad))
	for bad in [{"log":[{}]},{"workers":[0]},{"rows":[{}]},{"stock":{"ore":-1}},{"seed":"x"},{"work_time":9999}]:
		var sample := p.duplicate(true)
		sample.guild.merge(bad,true)
		check(Store._restore(sample).guild.is_empty(),"reject invalid queue "+str(bad))
	p.dungeon.next_strategy = 3
	p.last_guild = {"reason":0}
	p.orders = [0,{}]
	p.crews = [null,{"team":"A","job":"fake"}]
	p.previous = {"deep":{"attempts":0,"level":1}}
	p.history = [0,{}]
	for i in range(30):
		p.history.append({"key":"deep","metrics":D.metrics(p.report)})
	p.simulation = true
	p.stock = {"bad":1,"ore":0,"gem":1}
	p.locked = {"gem":true}
	p.training = ["tools","tools","missing"]
	p.sigils = ["echo","echo","missing"]
	p.presets[" "] = p.presets.A
	var safe := Store._restore(p)
	check(not safe.dungeon.has("next_strategy") and safe.last_guild.is_empty() and safe.orders.is_empty() and safe.crews.is_empty(),"invalid plans removed")
	check(safe.previous.is_empty() and safe.history.size() == 24,"metrics and history")
	check(safe.training == ["tools"] and safe.sigils == ["echo"] and safe.stock == {"gem":1} and safe.locked.is_empty(),"catalog filtering")
	check(not safe.has("simulation") and not safe.presets.has(" "),"runtime flag and blank preset")


func _loot() -> void:
	var p := Store.fresh()
	var id := C.Loot.Heir.roll(C.Loot.ITEMS,"deep",1,23,872)
	p.stock = {id:1,"gem":1}
	var before := C.Loot.ITEMS.size()
	check(not C.Loot.trade(p,"revise_3",id) and C.Loot.ITEMS.size() == before,"failed revision leaves no item")
	p.stock.erase(id)
	p.report = {"loot":{}}
	p.guild = {"index":0,"rows":[{"goal":"find","item":C.Loot.ITEMS[id].base}]}
	for operation in ["sell","salvage","keep"]:
		p.sorting = [{"filter":"all","action":operation}]
		D._collect(p,{"drops":[id],"events":[{"text":""}]},false)
		check(p.guild.rows[0].get("found",0) == int(operation == "keep"),"find counts only kept items "+operation)


func _secondary_hits() -> void:
	for build in ["druid","medium"]:
		var stats: Dictionary = C.advancement(C.example(build),1).attributes
		check(stats.intelligence == 4 and stats.strength == 0,"caster boosts "+build)
	var party := [C.example("fighter"),C.example("medic")]
	var sheets: Array[Dictionary] = []
	for hero in party:
		sheets.append(E.stats(hero.build,20,[],hero.background,hero))
	var hp: Array[int] = [0,30]
	var maximum: Array[int] = [100,100]
	var state := {"sheets":sheets,"foes":[{"hp":100,"immune":"physical","weak":"fire"},{"hp":100,"command":"banner","weak":"ice"}],
		"target":0,"remaining":100,"fortified":false,"maximum":maximum,"round":0,"camp":{},"boss":false,
		"charged_turn":{},"shaken":-1,"ward":0,"chill":0,"opening":0,"front":1,"warning":false,"used":{}}
	E.Field.initialize(state)
	var events: Array[Dictionary] = []
	E._extra(events,state,1,hp,party,10,"Falken")
	check(state.remaining == 100 and events.back().has("immune"),"extra respects immunity")
	sheets[1].element = "fire"
	E._extra(events,state,1,hp,party,10,"Motsvar",E.Field.element(sheets[1],""))
	check(state.remaining == 85 and state.threat[1] == 15,"weapon reaction respects rune element")
	sheets[1].element = ""
	sheets[1].spells = ["sparkneedle","ice_lens"]
	state.spent_runes = {1:["sparkneedle"]}
	check(E.Field.choose(state,"element",1) == 1,"element targets next available spell")
	var context := {"actor":1,"combat":state,"front":1,"round":0}
	var rule := {"scope":"any","when":"always","limit":1,"action":"strong_heal","patient":"lowest"}
	var choice := E._decision([rule],sheets[1],hp,maximum,[],true,false,1,context)
	check(choice.get("patient") == 1 and E.Field.patient("lowest",hp,maximum,1,1) == 0,"lowest living versus rescue")
	for action in ["strong_heal","mass_heal","smite","rescue"]:
		hp.assign([0,30])
		sheets[1].charge = 2
		var event := E.Status.use(state,1,action,hp)
		event.text = action
		E._party_effects(event,state,sheets,hp)
		check(sheets[1].charge == 0 and state.charged_turn.is_empty(),"no self refund "+action)
	sheets[0].powers.sweep = true
	sheets[0].breaches = 1
	state.order_event = {"command":"banner"}
	E._breach(events,state,hp,party,0,{})
	E._orders(events,state,hp,party)
	check(state.order_event.order_stopped,"sweep reaches unvisited commander")
	check(E.Techniques.hit(state,0,"shatter",10,100,hp,maximum).damage == 18,"shatter on exposed")
	check(D.action_text({"wet_bonus":0}).is_empty(),"no zero wet credit")
	state.trial = "crypt"
	state.taunt = 1
	state.reacted = {}
	state.acted = {1:true}
	state.phase = 1
	state.foes[0].merge({"name":"Guard","strike":100,"die":4,"bonus":10})
	var rng := RandomNumberGenerator.new()
	rng.seed = 25
	hp.assign([0,100])
	E._enemy_turn(events,rng,sheets,state.foes[0],state.remaining,hp,party,state,0,true)
	E.Status.age(state.ailments[1])
	check(state.ailments[1].get("stun",{}).get("turns") == 2,"mid-round stun after acting lasts two turns")
	E.Status.age(state.ailments[1])
	check(state.ailments[1].get("stun",{}).get("turns") == 1,"delayed ageing only once")
	var solo := [C.example("fighter")]
	solo[0].rules = [{"scope":"any","when":"always","limit":1,"action":"release"}]
	sheets.assign([E.stats("fighter",12,[],solo[0].background,solo[0])])
	hp.assign([500])
	events.clear()
	var enemy := {"name":"Guard","hp":500,"armor":1,"strike":1,"bonus":1,"die":4,"immune":"physical"}
	E._resolve_fight(events,rng,sheets,enemy,hp,hp.duplicate(),solo,false,1,[],false,1,{})
	check(events.any(func(e): return e.get("discipline") == "fighter" and e.cue == "hero_attack" and e.text.contains("0 skade") and e.text.contains("Immun")),"immune release remains visible")
	for seed_value in range(100):
		var arena := Search.Arena.new(solo,{},[],1,"deep",1,seed_value)
		if arena.profile.run.setup.region.skill == "thievery":
			check(arena.profile.run.scout == -1 and not arena.profile.run.events.any(func(e): return e.get("skill") == "thievery"),"no lock bypass without picks")
			return
	check(false,"missing thievery test map")


func _companions() -> void:
	var party := [C.example("inventor")]
	party[0].rules = [{"scope":"any","when":"always","limit":1,"action":"release"}]
	var sheets: Array[Dictionary] = [E.stats("inventor",10,[],party[0].background,party[0])]
	var sheet := sheets[0]
	sheet.powers = {"tracker":true,"guardian_wolf":true}
	sheet.gifts = [["test","hit","cascade"]]
	sheet.used_gifts = {}
	var state := {"front":0,"round":0,"boss":false,"count":1,"ward":0,"opening":0,"pulse":50,"pulse_owner":0}
	E.Mastery.strike(sheet,state,0,[10],[10],10,[],{})
	check(state.pulse == 50,"cascade preserves stronger pulse")
	sheet.gifts.clear()
	var hp: Array[int] = [500]
	var events: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 445
	var enemy := {"name":"Test","hp":500,"armor":1,"strike":-80,"bonus":1,"die":4}
	E._resolve_fight(events,rng,sheets,enemy,hp,hp.duplicate(),party,false,1,[],false,1,{})
	var attacks := events.filter(func(e): return e.get("extra") == "Vakttårn")
	check(not attacks.is_empty() and attacks[0].damage == 8 and sheet.barrier == 0,"wolf bonuses do not apply to turret")
