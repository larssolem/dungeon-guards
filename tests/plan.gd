extends SceneTree

const C = preload("res://game/characters.gd")
const O = preload("res://game/build_options.gd")
const E = preload("res://game/expedition.gd")
const D = preload("res://game/dungeons.gd")
const F = preload("res://game/battlefield.gd")
const S = preload("res://game/afflictions.gd")
const P = preload("res://game/prestige.gd")
const Store = preload("res://game/profile_store.gd")
const L = preload("res://game/loot.gd")
const Search = preload("res://game/build_search.gd")
const Lang = preload("res://game/language.gd")
const Editor = preload("res://game/strategy_editor.gd")
const Ledger = preload("res://game/camp_ledger.gd")
var fails := 0
var path := "user://review-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		fails += 1
		push_error(label)


func sheet(hero: Dictionary, level := 20, prestige := 0) -> Dictionary:
	return E.stats(hero.build,level,[],hero.background,hero,prestige)


func state_for(heroes: Array) -> Dictionary:
	var state := {"sheets":[],"maximum":[],"foes":[{"hp":200,"name":"A"},{"hp":200,"name":"B"}],
		"remaining":200,"target":0,"fortified":false,"boss":false,"camp":{},"front":0,"reacted":{},"round":0,
		"ward":0,"opening":0,"chill":0,"exposed":0,"bleed":{},"trial":"normal","warning":false,"acted":{}}
	for hero in heroes:
		var person := sheet(hero,20,5)
		person.used_gifts = {}
		state.sheets.append(person)
		state.maximum.append(100)
	F.initialize(state)
	E.Discipline.init_fight(state)
	return state


func _run() -> void:
	_mitigation()
	_patients_and_commands()
	_elements()
	_rules()
	_encounters()
	_jobs()
	_prestige()
	_gear()
	_overnight()
	await _interface()
	for suffix in ["",".bak",".language",".audio"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	print("Plan checks: %d failures" % fails)
	quit(int(fails>0))


func _opening_hit(wet: bool, stone: String) -> Dictionary:
	var actor := C.example("sorcerer")
	actor.spell_a = "arc_flash"
	actor.rules = [{"scope":"any","when":"always","limit":1,"action":"arc_flash"}]
	var team := [actor]
	var sheets: Array[Dictionary] = [sheet(actor)]
	sheets[0].element = stone
	sheets[0].used_gifts = {}
	var state := state_for(team)
	state.sheets = sheets
	state.used = {}
	state.shaken = -1
	state.foes[0].armor = 1
	state.foes[0].hp = 500
	state.remaining = 500
	var events: Array[Dictionary] = []
	var hp: Array[int] = [100]
	var maximum: Array[int] = [100]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	if wet:
		S.put(state.foes[0].status,"wet",0)
	E._cast_rune(events,rng,sheets[0],state.foes[0],500,hp,maximum,team,0,"arc_flash",state)
	return events[0]


func _elements() -> void:
	var dry := _opening_hit(false,"")
	var rain := _opening_hit(true,"")
	var frost := _opening_hit(true,"ice")
	check(dry.damage>0 and dry.damage_type=="lightning" and rain.damage==dry.damage+rain.wet_bonus,"paired seeded lightning")
	check(frost.damage==dry.damage and frost.damage_type=="ice" and not frost.has("wet_bonus"),"seeded stone override")
	var state := state_for([C.example("warden"),C.example("runecaster")])
	var team := [100,100]
	var out := {}
	check(F.adjust(state,1,"arc_flash",20,out)==20 and out.damage_type=="lightning","lightning without stone")
	S.use(state,0,"drench",team)
	F.switch_to(state,1)
	check(not state.foes[1].status.has("wet") and F.choose(state,"wet",1)==0,"wet stays with enemy")
	F.switch_to(state,0)
	state.sheets[1].element = "ice"
	check(F.adjust(state,1,"arc_flash",20,{})==20 and state.foes[0].status.has("wet"),"stone override")
	state.sheets[1].element = ""
	state.foes[0].immune = "lightning"
	check(F.adjust(state,1,"arc_flash",20,{})==0 and F.choose(state,"wet",1)==1,"immune and retarget")
	state.foes[0].erase("immune")
	state.foes[0].resist = "lightning"
	S.use(state,0,"fracture",team)
	check(F.adjust(state,1,"arc_flash",20,out)==35 and out.wet_bonus==15 and out.soaked_by==0,"shred and lightning")
	check(F.adjust(state,1,"arc_flash",20,{})==20,"consumed once")
	state.remaining = 19
	state.fortified = true
	S.put(state.foes[0].status,"wet",0)
	out = {}
	var raw := F.adjust(state,1,"arc_flash",20,out)
	check(E._ward_hit(state,raw,out) == 30 and out.wet_bonus == 4,"wet after protection and overkill")
	state.remaining = 200
	state.fortified = false
	for kind in S.TYPES:
		for key in ["weak","resist","immune"]:
			var target := {key:kind}
			check(S.hit(target,kind,20,{},80)=={"weak":30,"resist":10,"immune":0}[key],kind+key)
	for key in S.NAMES:
		var table := {}
		S.put(table,key,1,2,5)
		S.age(table)
		check(table[key].turns == 1 and table[key].source==1,key+" source")
		if key in S.CONTROL:
			check(not S.put(table,key,2),"control lock")
		else:
			S.put(table,key,2)
			check(table[key].turns==2 and table[key].source==2,"refresh")
		S.age(table)
		S.age(table)
		check(not table.has(key),"expiry")
	state.trial = "tempest"
	state.boss = true
	state.remaining = 58
	F.advance_phase(state,{"text":""})
	check(state.phase==3 and state.foes[0].immune=="lightning","phase skip")
	state.remaining = 0
	check(F.choose(state,"wet",1)==1,"dead target ignored")


func _rules() -> void:
	var party := [C.example("warden"),C.example("medic"),C.example("rogue"),C.example("sorcerer")]
	var state := state_for(party)
	var max_hp: Array[int] = [100,100,100,100]
	var cases := [[0,50,50,50],[20,50,50,50],[59,59,59,100],[60,60,60,100],[100,100,100,100],[100,100,100,100],[100,100,100,100]]
	for i in range(cases.size()):
		var hp: Array[int] = []
		hp.assign(cases[i])
		state.sheets[1].charge = 0 if i==4 else 2
		state.poison = int(i==3)
		state.foes[0].weak = "holy" if i in [4,5] else ""
		var context := {"actor":1,"combat":state,"front":0,"round":0,"trace":PackedStringArray(),"hp":200,"max_hp":200}
		var choice := E._decision(D.Tactics.Orders.MEDIC,state.sheets[1],hp,max_hp,[],true,true,1,context)
		check(choice.get("number")==i+1,"medic priority "+str(i+1))
		check(not context.trace.is_empty(),"reasoning")
		var action: String = choice.action
		if action in S.HEALS or action == "smite":
			var result := S.use(state,1,action,hp)
			check(result.charge_spent == 2 and state.sheets[1].charge == 0,"spent energy")
			match i:
				0: check(hp[0]>0 and choice.patient==0,"revived")
				1: check(hp[0]>20 and hp[2]==50,"healed only front")
				2: check(hp[0]>59 and hp[1]>59 and hp[2]>59,"healed three")
				5: check(result.damage==42,"holy weakness")
		elif i == 3:
			check(action=="cleanse","cleanse poison")
		else:
			check(action=="double","free fallback")
	var edge: Array[int] = [30,100,100,100]
	var maxima: Array[int] = [101,100,100,100]
	check(D.Tactics.matches(D.Tactics.Orders.MEDIC[1],true,1,edge,maxima,0),"29.7 percent")
	check(not D.Tactics.matches(D.Tactics.Orders.MEDIC[1],true,1,edge,max_hp,0),"30 percent")
	var rule := {"scope":"any","when":"always","limit":1,"action":"double","groups":[{"link":"and","when":"down","limit":1,"groups":[{"link":"or","when":"wet","limit":1}]}]}
	var context := {"actor":1,"combat":state,"front":0}
	check(D.Tactics.clean_rules([rule])==[rule],"recursive persistence")
	check(not D.Tactics.matches(rule,false,1,max_hp,max_hp,0,context),"nested fallback")
	S.put(state.foes[0].status,"wet",0)
	check(D.Tactics.matches(rule,false,1,max_hp,max_hp,0,context),"nested match")
	party[1].profiles = {"pack":{"rules":[rule],"targeting":"wet"}}
	var clean := C.roster(party)
	check(clean[1].profiles.pack.rules == [rule],"nested profile restored")
	check(D.Tactics.Orders.profile(clean[1],state,1).targeting=="wet","auto profile")
	state.count = 1
	check(not D.Tactics.Orders.profile(clean[1],state,1).has("reason"),"profile ends")
	var search := Search.new(party,{},[],20,"deep",2,0,"bosses")
	search.single = 1
	var candidate := search.variant(search.candidates[3])
	check(candidate.party[0]==party[0] and candidate.party[1]!=party[1] and candidate.plan=={},"solo tuning")
	search.restrict({"targeting":true,"branch":true,"gain_mode":true})
	check(search.candidates.size()==3,"search removes locked dimensions")
	var locked: Dictionary = search.variant(search.candidates[2]).party[1]
	check(not locked.has("targeting") and not locked.has("branch") and not locked.has("gain_mode"),"individual locks")


func _encounters() -> void:
	var team := [C.example("medic"),C.example("fighter"),C.example("fighter"),C.example("fighter")]
	team[0].rules = D.Tactics.Orders.MEDIC.duplicate(true)
	var cases := [[20,0,50,50],[20,50,50,50],[59,59,59,100],[60,60,60,100],[100,100,100,100],[100,100,100,100],[100,100,100,100]]
	for i in range(7):
		var heroes: Array[Dictionary] = []
		for actor in team:
			heroes.append(sheet(actor))
		heroes[0].armor = 100
		heroes[0].charge = 0 if i==4 else 2
		var rng := RandomNumberGenerator.new()
		rng.seed = 125
		var hp: Array[int] = []
		hp.assign(cases[i])
		var maximum: Array[int] = [100,100,100,100]
		var foe := {"hp":1,"armor":1,"strike":1,"bonus":1,"die":4,"name":"A","weak":"holy" if i in [4,5] else ""}
		var events: Array[Dictionary] = []
		E._fight(events,rng,heroes,foe,hp,maximum,team,false,10,[],true,1,{"depth":9 if i==3 else 1})
		var turns := events.filter(func(event): return event.has("rule") and event.actor==0)
		check(not turns.is_empty() and turns[0].rule==i+1,"field medic encounter "+str(i+1))
	var pair := [C.example("sorcerer"),C.example("warden")]
	var state := state_for(pair)
	pair[0].rules = [{"scope":"any","when":"acted","limit":2,"action":"arc_flash"}]
	check(D.Tactics.Orders.sequence([0,1],pair,state)==[1,0],"wait for living ally")
	check(D.Tactics.Orders.sequence([0],pair,state)==[0],"dead ally never stalls")
	pair[1].rules = [{"scope":"any","when":"acted","limit":1,"action":"drench"}]
	check(D.Tactics.Orders.sequence([0,1],pair,state)==[0,1],"break dependency cycle")
	var hp := [100,100]
	var a := C.example("druid")
	a.path = "druid1"
	var rain := state_for([a])
	E.Discipline.release(rain,0,"release",hp)
	check(rain.foes[1].status.wet.turns==3,"rain affects other enemies")
	a.path = "druid2"
	var bear := state_for([a])
	E.Discipline.release(bear,0,"release",hp)
	check(bear.companions[0]==2*rain.companions[0] and bear.foes[1].status.is_empty(),"stronger bear or broader rain")
	var old := C.example("barbarian")
	for path in ["barbarian1","barbarian2"]:
		old.path = path
		var rage := state_for([old,pair[1]])
		rage.sheets[0].rage = 12
		E.Discipline.release(rage,0,"release",hp)
		check(rage.sheets[0].rage == 0 and (rage.foes[0].status.has("bleeding") if path=="barbarian1" else rage.sheets[1].barrier==12),"rage path "+path)


func _jobs() -> void:
	check(C.CLASSES.size()==17 and O.PATHS.size()==81 and C.ORIGINS.size()==12 and C.BACKGROUNDS.size()==30,"catalog")
	check(O.TALENTS.size()>=1000 and O.SPELLS.size()==252 and O.Schools.ALL.size()==10,"magic and talents")
	for build in C.Frontier.JOBS:
		var primary := C.plan_to_twenty(C.example(build))
		var secondary := C.example("fighter")
		secondary.growth.class_2 = "second_"+build
		secondary.growth.class_4 = build+"_00"
		secondary.growth.class_6 = build+"_01"
		for n in range(1,21):
			var first := sheet(primary,n)
			var other := sheet(secondary,n)
			check(first.level==n and first.discipline==build and (other.secondary==build)==(n>=2),build+str(n))
			check((other.invested>=2)==(n>=4),"hybrid gate "+build)
			if build in C.Frontier.CASTERS:
				check((not other.spells.is_empty())==(n>=2),"secondary casting "+build)
		for path in [0,5]:
			var specialist := primary.duplicate(true)
			specialist.path = build+str(path)
			var state := state_for([specialist])
			state.sheets[0].charge = 2
			check(E.Discipline.ready(state,0,"release"),"available "+build)
			var result := E.Discipline.release(state,0,"release",[100])
			check(result.discipline==build and result.charge_spent==2,"release "+build)
			if build in ["druid","necromancer","medium","inventor"]:
				check(state.companions.has(0),"companion "+build)
			else:
				check(result.damage>0,"active damage "+build)
		var hero := C.example(build)
		hero.growth.class_4 = build+"_04"
		hero.growth.class_6 = build+"_08"
		hero.growth.class_8 = build+"_05"
		check(sheet(hero).growth.has("class_6") and not sheet(hero).growth.has("class_8"),"exclusive fork")
		hero.growth.class_4 = build+"_05"
		check(not sheet(hero).growth.has("class_6") and sheet(hero).growth.has("class_1"),"prune descendants")
	for origin in C.ORIGINS:
		for background in C.BACKGROUNDS:
			var hero := C.complete_creation({"name":"A","build":"fighter","creation":"abc","origin":origin,"background":background,"kit":"sword"})
			check(C.creation_complete(hero),origin+" "+background)


func _prestige() -> void:
	check(P.CLASSES.size()==20 and P.LIMIT==10,"prestige catalog")
	for id in P.CLASSES:
		var hero := C.example("sorcerer")
		hero.prestige_plan = [id,id,id,id,id]
		var state := state_for([hero,C.example("rogue")])
		var hp := [100,100]
		check(P.Ascended.ready(state,0,id,hp),"earned "+id)
		P.Ascended.cast(state,0,id,hp,O.SPELLS)
		check(not P.Ascended.ready(state,0,id,hp),"once per fight "+id)
	var hero := C.example("fighter")
	hero.prestige_plan = ["blood","time","dragon"]
	var pair := state_for([hero,C.example("rogue")])
	check(not P.Ascended.ready(pair,0,"blood",[49,100]),"blood floor")
	var hp := [50,100]
	P.Ascended.cast(pair,0,"blood",hp,O.SPELLS)
	P.Ascended.cast(pair,0,"time",hp,O.SPELLS)
	check(hp[0]==35 and pair.first_next==1,"two active classes")
	P.Ascended.cast(pair,0,"dragon",hp,O.SPELLS)
	check(pair.friend_roles[0]=="dragon" and pair.companions[0]>0,"dragon")
	hero.prestige_plan = ["binder","deathknight"]
	var unprepared := state_for([hero])
	check(not P.Ascended.ready(unprepared,0,"binder",[100]),"requires two prepared runes")
	hp = [50]
	P.Ascended.cast(unprepared,0,"deathknight",hp,O.SPELLS)
	check(hp[0]>50 and unprepared.friend_roles[0]=="shade","life drain")
	check(sheet(hero,1,0).prestige.is_empty(),"old profile grants no rank")


func _gear() -> void:
	check(L.SETS.size()==40 + 3 * C.CLASSES.size() and L.SLOTS.size()==12,"sets and slots")
	var p := Store.fresh()
	p.party = [C.example("fighter")]
	p.stock = {"gem":5}
	p.gold = 500
	var a := L.Heir.roll(L.ITEMS,"deep",1,23,1)
	var b := L.Heir.roll(L.ITEMS,"deep",1,23,2)
	check(L.ITEMS[a].base==L.ITEMS[b].base and a!=b,"same model, two copies")
	p.stock[a] = 1
	p.stock[b] = 1
	var slot: String = L.ITEMS[a].slot
	p.guild = {"index":0,"rows":[{},{"party":[{slot:a}]}]}
	check(not L.trade(p,"salvage",a) and not L.trade(p,"sell",a),"reserve by serial")
	var next := L.Heir.revision(L.ITEMS,b,3)
	check(L.trade(p,"revise_3",b) and p.stock.has(next) and L.ITEMS[next].serial==2 and L.ITEMS[next].mods!=L.ITEMS[a].mods,"reforge identity")
	check(L.trade(p,"lock",next) and not L.trade(p,"sell",next),"protect")
	check(L.trade(p,"lock",next) and L.trade(p,"salvage",next) and not L.trade(p,"salvage",next),"salvage once")
	check(p.stock.shard==L.ITEMS[next].tier and p.stock.has(a),"reserved copy safe")
	p.guild = {}
	p.party[0][slot] = a
	p.character = p.party[0]
	p.build = "fighter"
	Store.write(p,path)
	L.ITEMS.erase(a)
	check(Store.read(path)==p and L.ITEMS.has(a),"reload rolled item")
	p.sorting = [{"filter":"duplicate","action":"lock"},{"filter":"all","action":"sell"}]
	check(L.Heir.decide(p,L.ITEMS[b])=="lock","first matching rule")
	var sold := L.Heir.roll(L.ITEMS,"deep",1,23,3)
	var automatic := p.duplicate(true)
	check(D.start(automatic,"deep",1,0,17,0.0),"start with a complete report")
	automatic.sorting = [{"filter":"duplicate","action":"sell"}]
	D._collect(automatic,{"drops":[sold],"events":[{"text":""}]},false)
	check(not automatic.stock.has(sold) and automatic.stock.has(a) and automatic.gold==p.gold+L.value(sold),"sell new duplicate once")
	check(not L.trade(automatic,"sell",sold) and not L.trade(automatic,"salvage",sold),"no second payout")
	automatic.serial = 3
	Store.write(automatic,path)
	L.ITEMS.erase(a)
	check(Store.read(path)==automatic and L.ITEMS.has(a),"reload retained copy and payment")
	check(L.Heir.decide(p,L.ITEMS[a],a)=="sell","ignore self in preview")
	check(L.trade(p,"sort_up","1") and L.Heir.decide(p,L.ITEMS[b])=="sell","change sorting priority")
	check(L.trade(p,"sort_down","0") and L.Heir.decide(p,L.ITEMS[b])=="lock","restore sorting priority")
	var target := D.Guild.row().merged({"goal":"find","item":L.ITEMS[a].base},true)
	p.strategy = D.Tactics.strategy({"depth":1})
	check(D.Guild.validate(p,[target],[])=="","boss drop goal")
	target.route = "wild"
	check(D.Guild.validate(p,[target],[])!="","reject unavailable boss drop")
	var build := C.example("sorcerer")
	build.belt = "coil"
	build.bracer = "current"
	for i in range(3):
		var id := "hoard0%s:%d:%d:0:0:2:0" % ["abc"[i],i+9,3 if not i else 1]
		L.Heir.register(L.ITEMS,id)
		build[L.Heir.SLOTS[i]] = id
		if i == 1:
			check(sheet(build).sets == {"surge":2,"hoard0":2},"mixed set bonuses")
	check(not L.can_equip(build,"ring","prism"),"one legendary")
	var group := state_for([build])
	check(group.sheets[0].sets.hoard0==3 and group.sheets[0].powers.has("raincall"),"three pieces and legendary")
	var pulse := E.Discipline.release(group,0,"release",[100])
	S.hit(group.foes[0],pulse.kind,pulse.damage,pulse,200)
	check(pulse.wet_bonus>0,"unique class synergy")


func _overnight() -> void:
	var p := Store.fresh()
	var team := []
	for job in ["warden","sorcerer","druid","medic"]:
		var actor := C.plan_to_twenty(C.example(job))
		actor.rules = [{"scope":"any","when":"charge","limit":2,"action":"release"}]
		if job=="warden":
			actor.rules = [{"scope":"any","when":"first","limit":1,"action":"drench"}]
		if job=="sorcerer":
			actor.spell_a = "arc_flash"
			actor.targeting = "wet"
			actor.rules = [{"scope":"any","when":"wet","limit":1,"action":"arc_flash"}]
		if job=="medic":
			actor.rules = D.Tactics.Orders.MEDIC.duplicate(true)
		team.append(actor)
	D.set_party(p,team)
	p.xp = 1900
	p.strategy = D.Tactics.strategy({"depth":2,"chain":"volley"})
	p.orders = [D.Guild.row().merged({"goal":"attempts","amount":150},true)]
	p.presets["Test"] = {"party":team,"plan":p.strategy}
	p.crews = [{"team":"Test","job":"ore"}]
	p.sorting = [{"filter":"rare","action":"salvage"}]
	check(D.start_queue(p,9181,0),"overnight start")
	D.advance(p,600,100)
	Store.write(p,path)
	var offline := Store.read(path)
	check(p==offline,"mid-run reload")
	for seconds in range(660,28801,60):
		D.advance(p,seconds,100)
	D.advance(offline,28800,10000)
	check(offline==p and p.guild.trips==0 and p.report.seconds>0 and p.serial>0,"8 hours online and offline")
	check(p.report.members[0].get("wet_bonus",0)>0,"wet credit on normal route")
	print("8 hours · ",p.report.clears," bosses · ",p.serial," rolls · ",p.guild.workers[0].count," ore")


func _interface() -> void:
	Lang.configure(path)
	for locale in ["en","nb"]:
		TranslationServer.set_locale(locale)
		for pair in [["Gjennombløt","Drench"],["Blodmagiker","Blood Mage"],["Stormlære","Stormcraft"],["Feltlege · sju regler","Field medic · seven rules"],["Smedens ed","Smith's Oath"],["Regndans","Rain Dance"]]:
			check(str(TranslationServer.translate(pair[0]))==pair[int(locale=="en")],locale+" "+pair[0])
	var editor := Editor.new()
	editor.party = [C.example("medic")]
	editor.level = 20
	editor.route = "deep"
	editor.plan = D.Tactics.strategy({})
	root.add_child(editor)
	editor.party[0].rules = D.Tactics.Orders.MEDIC.duplicate(true)
	editor._add_group(editor.party[0].rules[0])
	editor._add_group(editor.party[0].rules[0].groups[0])
	await process_frame
	check(editor._body.get_combined_minimum_size().x <=1148,"nested rules fit")
	var opener := C.example("sorcerer")
	opener.spell_a = "arc_flash"
	editor._opener(opener,true)
	check(C.roster([opener])[0].rules == opener.rules,"save opening sequence")
	editor.queue_free()
	var ledger := Ledger.new()
	ledger.shop = true
	root.add_child(ledger)
	var p := Store.fresh()
	p.stock[L.Heir.roll(L.ITEMS,"keep",9,100,18)] = 1
	ledger.refresh(p)
	await process_frame
	check(ledger._body.get_combined_minimum_size().x <= 1148,"gear fits")
	ledger.queue_free()
	Lang.release()
	await process_frame


func _mitigation() -> void:
	var team := [C.example("sorcerer"),C.example("medic")]
	var state := state_for(team)
	state.used = {}
	state.shaken = -1
	state.foes[0].armor = 1
	state.foes[0].immune = "lightning"
	state.sheets[0].spell_attack = 100
	state.sheets[0].technique = "falcon_eye"
	state.sheets[0].timing = "hit"
	state.mark = 5
	state.marker = 1
	state.singer = 1
	state.chorus = 4
	state.pulse_owner = 1
	state.pulse = 4
	var events: Array[Dictionary] = []
	var hp: Array[int] = [40,50]
	var maximum: Array[int] = [100,100]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	E._cast_rune(events,rng,state.sheets[0],state.foes[0],200,hp,maximum,team,0,"arc_flash",state)
	check(events.back().damage == 0 and state.used.is_empty() and state.mark == 5 and state.has("singer") and state.has("pulse_owner"),"immune rune preserves combo, technique and gifts")
	state.foes[0].erase("immune")
	state.foes[0].resist = "lightning"
	state.fortified = true
	state.remaining = 200
	rng.seed = 4242
	var twin := state.duplicate(true)
	twin.foes[0].erase("resist")
	twin.fortified = false
	E._cast_rune(events,rng,twin.sheets[0],twin.foes[0],200,hp,maximum,team,0,"arc_flash",twin)
	state.remaining = events.back().damage
	rng.seed = 4242
	var remaining := E._cast_rune(events,rng,state.sheets[0],state.foes[0],state.remaining,hp,maximum,team,0,"arc_flash",state)
	check(remaining > 0 and state.mark == 7 and events.back().get("mark") == 7,"surviving resisted target keeps new mark")
	state.sheets[0].school = "shade"
	state.sheets[0].gifts = []
	hp = [40,50]
	state.remaining = 1
	E._cast_rune(events,rng,state.sheets[0],state.foes[0],1,hp,maximum,team,0,"shade_0",state)
	check(events.back().enemy_hp == 0 and hp[0] == 43 and events.back().party_hp == hp and events.back().hp == 93,"lethal shade heal belongs to caster")
	state.remaining = 200
	state.sheets[1].charge = 2
	var smite := S.use(state,1,"smite",hp)
	check(smite.damage == 23 and state.remaining == 177,"siege reduces smite")
	state.sheets[0].prestige = {"stormlord":1}
	S.put(state.foes[0].status,"wet",1)
	var storm := P.Ascended.cast(state,0,"stormlord",hp,O.SPELLS)
	check(not storm.has("dry_hit") and storm.damage == 18 and storm.wet_bonus == 10,"ascended lightning after resistance and ward")
	state.sheets[0].powers.carry = true
	F.switch_to(state,1)
	state.remaining = 0
	state.sheets[0].precision = 3
	check(not E._next_foe(state,1) and state.sheets[0].precision == 0,"last index first clears carry")
	state.sheets[0].precision = 3
	state.remaining = 0
	check(E._next_foe(state,1) and state.sheets[0].precision == 3,"index zero last preserves carry")


func _patients_and_commands() -> void:
	var team := [C.example("paladin"),C.example("medic")]
	var state := state_for(team)
	var hp: Array[int] = [98,30]
	var maximum: Array[int] = [100,100]
	var context := {"actor":1,"combat":state,"front":0,"round":0}
	var heal := {"scope":"any","when":"slot1","limit":100,"action":"treat"}
	check(E._decision([heal],state.sheets[1],hp,maximum,[],true,false,1,context).is_empty(),"minor wound cannot redirect slot treatment")
	heal.action = "strong_heal"
	heal.patient = "slot2"
	var choice := E._decision([heal],state.sheets[1],hp,maximum,[],true,false,1,context)
	S.use(state,1,choice.action,hp,choice.patient)
	check(hp[0] == 98 and hp[1] > 30,"explicit patient precedes front")
	hp = [40,30]
	state.maximum = [100,40]
	state.sheets[0].barrier = 0
	E.Discipline.release(state,0,"release",hp)
	check(state.sheets[0].barrier > 0,"relative wounds determine sun pact")
	S.put(state.ailments[0],"toxic",0)
	S.put(state.ailments[1],"burn",0)
	state.sheets[1].charge = 2
	E.Discipline.release(state,1,"release",hp)
	check(state.ailments[0].is_empty() and state.ailments[1].is_empty(),"life pulse removes individual ailments")
	var events: Array[Dictionary] = []
	for cmd in ["banner","drain","oracle"]:
		state.round = int(cmd == "oracle")
		state.foes[1].command = cmd
		state.order_event = {"command":cmd}
		state.warning = true
		state.targets[1].exposed = 3
		state.targets[1].chill = 2
		state.foes[1].status.silence = {}
		E._orders(events,state,hp,team)
		check(state.order_event.order_stopped,"counter applies to inactive commander "+cmd)
	var summons := state_for([C.example("inventor")])
	summons.sheets[0].secondary = "medium"
	summons.sheets[0].invested = 2
	summons.sheets[0].charge = 4
	E.Discipline.release(summons,0,"release",[100])
	check(E.Discipline.ready(summons,0,"hybrid"),"secondary summon has its own use")
	E.Discipline.release(summons,0,"hybrid",[100])
	summons.sheets[0].prestige = {"dragon":1}
	P.Ascended.cast(summons,0,"dragon",[100],O.SPELLS)
	check(summons.companions.size() == 3 and summons.friend_roles.values() == ["turret","spirit","dragon"],"three companions coexist")
