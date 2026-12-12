extends SceneTree

const Store = preload("res://game/profile_store.gd")
const D = preload("res://game/dungeons.gd")
const Challenges = D.Challenges
const GM = preload("res://game/local_gm.gd")
const Sound = preload("res://game/soundscape.gd")
const Models = preload("res://game/models.gd")
const Portrait = preload("res://game/character_portrait.gd")
const Main = preload("res://game/main.tscn")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, label: String) -> void:
	if not condition:
		failed = true
		push_error(label)


func _party() -> Dictionary:
	var p := Store.fresh()
	for job in ["warden","sorcerer","druid","medic"]:
		p.party.append(Store.Characters.example(job))
	p.character = p.party[0]
	p.build = p.character.build
	p.strategy = Store.Tactics.strategy({"shrine":75,"trap":70})
	return p


func _save() -> void:
	var p := _party()
	p.erase("hall")
	p.erase("clinic")
	p.gold = 1000
	p.stock = {"ore":80,"silk":80,"amber":80}
	check(Store.write(p,"user://legacy-camp.cfg")==OK and Store.slot_path(Store.SAVE_PATH,1)==Store.SAVE_PATH,"legacy path")
	p = Store.read("user://legacy-camp.cfg")
	check(p.gold==1000 and p.hall==0 and p.clinic==0,"legacy migration")
	check(not D.challenge(p,9181,100),"early challenge")
	check(D.Guild.upgrade(p,"hall") and not D.Guild.upgrade(p,"hall"),"hall cap")
	for i in 3:
		check(D.Guild.upgrade(p,"clinic"),"infirmary")
	check(not D.Guild.upgrade(p,"clinic") and p.gold==370 and p.stock.ore==48 and p.xp==0,"exact upgrade cost")
	for team in ["A","B","C"]:
		p.presets[team] = {"party":p.party,"plan":p.strategy}
		p.crews.append({"team":team,"job":"ore"})
	check(D.Guild.validate_crews(p,p.crews)=="","third crew")
	var path := Store.slot_path("user://legacy-camp.cfg",2)
	check(Store.write(p,path)==OK and Store.read(path).crews.size()==3 and Store.read("user://legacy-camp.cfg").hall==0,"separate slots")
	var queue := p.duplicate(true)
	queue.orders = [D.Guild.row()]
	check(D.start_queue(queue,81,100.),"start three crews")
	check(Store.write(queue,path)==OK and Store.read(path).guild.workers.size()==3,"resume three crews")
	var build := Store.export_code(p,true)
	check(Store.import_code(build,true).plan.shrine==75,"build")
	check(Store.import_code(build).is_empty() and Store.import_code(build.left(-4),true).is_empty(),"wrong kind and truncation")
	p.xp = 19*D.Expedition.XP_PER_LEVEL
	check(D.challenge(p,9181,100),"seed challenge")
	var copy := Store.import_code(Store.export_code(p))
	check(copy==p,"active profile round trip")
	if not copy.is_empty():
		D.advance(copy,100000,100)
		while not p.run.is_empty():
			D.advance(p,p.run.started_at+p.run.duration,1)
		check(copy==p and p.report.challenge==9181 and p.report.curses.size()==1,"challenge parity")
		D._rest(p,100)
		check(p.run.duration==30,"rest reduction")


func _rooms() -> void:
	var hp: Array[int] = [10,0]
	var maximum: Array[int] = [20,20]
	var events: Array[Dictionary] = []
	for i in 100:
		D.Expedition.shrine(events,hp,maximum,25,i)
		if not events.is_empty():
			check(hp==[15,0],"exact HP boundary and no revival")
			check(D.Expedition.shrine(events,hp,maximum,25,i)==5,"gold above threshold")
			break
	check(not events.is_empty(),"room roll")
	events.clear()
	for i in 100:
		if D.Expedition.trap(events,hp,maximum,30,i)>0:
			check(hp==[12,0] and D.Expedition.trap(events,hp,maximum,30,i)==0,"trap threshold")
			break
	check(not events.is_empty(),"trap roll")
	var p := _party()
	p.clinic = 2
	D.start(p,"deep",5,0,928,100.)
	var copy := p.duplicate(true)
	D.advance(copy,100000,200)
	while not p.run.is_empty():
		D.advance(p,p.run.started_at+p.run.duration,1)
	check(copy==p and p.report.rest_seconds==140,"offline room and rest parity")


func _weekly() -> void:
	var week := 2968
	var monday := Challenges.MONDAY + (week+1)*Challenges.WEEK
	var number := Challenges.weekly_code(week)
	check(Challenges.week_at(monday-1)==week and Challenges.week_at(monday)==week+1,"UTC rotation")
	check(Challenges.weekly_code(week+1)!=number,"new weekly challenge")
	var p := _party()
	p.strategy = {}
	p.xp = 1900
	p.prestige = 5
	p.training = D.Expedition.TRAINING.duplicate()
	check(not D.challenge(p,0,monday) and not D.challenge(p,1000000,monday),"code range")
	check(D.challenge(p,number,monday-1),"Sunday start")
	var path := "user://weekly-test.cfg"
	check(Store.write(p,path)==OK,"weekly save")
	var offline := Store.read(path)
	D.advance(offline,monday+10000,100)
	while not p.run.is_empty():
		D.advance(p,p.run.started_at+p.run.duration,1)
	check(p==offline and p.report.week==week and p.report.get("weekly_prize",false),"weekly across Monday")
	check(p.xp==1900+p.report.xp and p.records[Challenges.key(number,"best")]==p.report.seconds,"no bonus XP and best time")
	check(p.report.loot.shard>=5 and p.report.loot.gem>=1 and p.records.has(Challenges.key(number,"medal")),"chest inventory and medal")
	var retry := p.duplicate(true)
	check(D.challenge(retry,number,monday+1) and not retry.report.has("week"),"previous week becomes manual")
	D.request_stop(retry)
	D.advance(retry,monday+10000,100)
	check(not retry.report.objective_met and not retry.report.has("weekly_prize") and retry.records[Challenges.key(number,"attempts")]==2,"stopped run")
	var stock: Dictionary = p.stock.duplicate()
	var result: Dictionary = p.report.duplicate(true)
	Challenges.finish(p,p.last_run)
	check(p.stock==stock and p.records[Challenges.key(number,"attempts")]==1,"idempotent finish")
	for field in ["objective_met","new_best","weekly_prize"]:
		result.erase(field)
	p.report = result.duplicate(true)
	p.report.seconds -= 1
	Challenges.finish(p,p.last_run)
	check(p.stock==stock and p.report.get("new_best",false),"improvement without duplicate chest")
	p.report = result.duplicate(true)
	Challenges.finish(p,p.last_run)
	check(not p.report.has("new_best") and p.stock==stock,"slower clear")
	var run := {"max_hp":100,"events":[{"hp":50,"party_hp":[0,50]},{"hp":50,"party_hp":[25,25]}]}
	var report := {"challenge":3,"fallen":false,"seconds":630,"stages":6}
	Challenges.track(report,run)
	check(not Challenges._met(report,run),"revival cannot erase fall")
	report.challenge = 4
	check(Challenges._met(report,run),"exact time limit")
	report.seconds += 1
	check(not Challenges._met(report,run),"one second late")
	report.challenge = 5
	check(Challenges._met(report,run),"half HP")
	run.events.back().hp = 49
	check(not Challenges._met(report,run),"below half HP")


func _media() -> void:
	check(GM.valid_endpoint(GM.ENDPOINT) and not GM.valid_endpoint("http://example.org:80/api/generate"),"local endpoint")
	var url := "http://localhost:8080/v1/chat/completions"
	check(GM.valid_endpoint(url) and GM.payload(url,"m","test",{}).messages[0].content=="test","chat format")
	check(GM.content({"response":"ok"})=="ok" and GM.content({"choices":[{"message":{"content":"ok"}}]})=="ok" and GM.content({"choices":[]})=="","GM formats")
	for key in ["critical","blocked","immune"]:
		check(Sound.accent_for({key:1},[])==("block" if key=="blocked" else key),key)
	check(Sound.accent_for({"party_hp":[0]},[1])=="fall" and Sound.accent_for({"party_hp":[1]},[0])=="revive","life cues")
	for job in Models.CRESTS:
		var model := Models.instance(job,1,"kin6")
		var crown := model.find_child("Regalia",true,false)
		check(crown != null and crown.get_child_count()==Models.CRESTS[job][1]+2,job)
		model.free()


func _review_regressions() -> void:
	var p := _party()
	p.xp = 1900
	p.strategy.depth = 1
	check(D.challenge(p,9181,100.),"start temporary challenge")
	check(p.report.depth==3 and p.report.curses==["hunt"],"challenge modifiers applied")
	var draft := D.active_strategy(p)
	check(Store.import_code(Store.export_code(p,true),true).plan==p.strategy,"export excludes temporary modifiers")
	draft.trap = 55
	D.set_strategy(p,draft)
	D.advance(p,100000.,100)
	check(p.strategy.depth==1 and p.strategy.curses.is_empty() and p.strategy.trap==55,"queued edit leaves ordinary difficulty intact")
	var small := Store.export_code(Store.fresh())
	check(small.begins_with("DGP1.") and Store.import_code(small)==Store.fresh(),"uncompressed legacy profile")
	var library := _party()
	for i in 100:
		library.presets["DG "+str(i)] = {"party":library.party,"plan":library.strategy}
	var large := Store.export_code(library)
	check(large.begins_with("DGP2.") and Store.import_code(large)==library,"compressed library round trip")
	check(Store.import_code(large.left(-8)).is_empty(),"truncated compressed library")
	check(D.Loot.set_piece("prism")=="mirror_ring","legendary piece")


func _review_hub(game, hub) -> void:
	var original: Dictionary = game._profile
	var p := _party()
	var item := "coalhand_"+str(D.Loot.AFFIXES.keys()[0])+"_1"
	p.stock = {item:1,"mantle":1,"ruby":1,"ore":8,"amber":8,"silk":8}
	p.gold = 150
	game._profile = p
	hub._show_page(hub._codex)
	check(hub._body.find_children("*","Label",true,false).any(func(label): return label.text=="✓ Første komplette sett"),"reforged collection")
	D.start(p,"deep",1,0,22,100.)
	hub._show_page(hub._buildings)
	check(hub._body.find_children("*","Button",true,false)[0].disabled,"no construction on expedition")
	var resolved := p.duplicate(true)
	D.advance(resolved,100000.,100)
	check(game._commit(resolved),"settle while in camp")
	check(not hub._body.find_children("*","Button",true,false)[0].disabled,"construction refresh after expedition")
	hub._show_page(hub._profiles)
	hub.code.text = "draft"
	game._commit(original)
	check(hub.code.text=="draft","keep pasted text on commit")


func _run() -> void:
	_review_regressions()
	_save()
	_rooms()
	_weekly()
	_media()
	var game = Main.instantiate()
	game.profile_path = "user://hub-%d.cfg" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	game._camp()
	var hub = game.get_node("CampHub")
	_review_hub(game,hub)
	for locale in ["nb","en"]:
		TranslationServer.set_locale(locale)
		check(tr("Leir")==("Camp" if locale=="en" else "Leir"),"language")
		for page in [hub._guide,hub._buildings,hub._challenges,hub._codex,hub._profiles,hub._gm]:
			hub._show_page(page)
			await process_frame
			check(hub._body.get_child_count()>0,"camp content")
	hub._show_page(hub._challenges)
	hub._choose(512796)
	check(hub.seed_number==512796 and tr("Utfordringskode")=="Challenge code","code selection and English")
	TranslationServer.set_locale("nb")
	check(tr("Ukens ekspedisjon")=="Ukens ekspedisjon","Norwegian weekly heading")
	TranslationServer.set_locale("en")
	hub.queue_free()
	var ledger := preload("res://game/camp_ledger.gd").new()
	ledger.shop = true
	root.add_child(ledger)
	var p := _party()
	p.stock.falcon = 1
	ledger.refresh(p)
	ledger._search.text = "no-such-gear"
	check(not ledger._matches("falcon"),"filter")
	ledger._search.text = tr(D.Loot.title("falcon"))
	check(ledger._matches("falcon"),"translated search")
	TranslationServer.set_locale("nb")
	ledger._search.text = "Falcon Ring"
	check(ledger._matches("falcon"),"English query with Norwegian UI")
	ledger._search.text = "Copper ore"
	check(ledger._matches("ore"),"trade goods search")
	TranslationServer.set_locale("en")
	ledger._switch(true)
	check(ledger._body.find_children("*","Label",true,false).any(func(label): return label.text=="Ingen treff"),"empty shop search")
	ledger._search.text = ""
	ledger.refresh(p)
	ledger.shop = false
	D.start(p,"deep",1,0,81,100.)
	D.advance(p,100000,100)
	D.start(p,"deep",1,0,81,200000.)
	D.advance(p,300000,100)
	ledger.refresh(p)
	check(ledger.find_children("*","ColorRect",true,false).size()>=8,"four trends with two samples")
	var editor := preload("res://game/strategy_editor.gd").new()
	editor.party = p.party
	editor.plan = p.strategy
	editor.presets = {}
	editor.stock = {}
	editor.sigils = []
	root.add_child(editor)
	editor._template(p.party[0],"cover")
	check(Store.Tactics.clean_rules(p.party[0].rules).size()==2,"editable template")
	editor._switch(1)
	var foreign := _party()
	foreign.party[0].sigil_a = "ember"
	foreign.party[0].ring = "falcon"
	foreign.party[0].engraving = "rift"
	foreign.party[0].rules = Store.Tactics.Orders.MEDIC.duplicate(true)
	editor.presets["DG 1"] = Store.import_code(Store.export_code(foreign,true),true)
	editor._switch(2)
	editor._load_preset("DG 1",true)
	check(editor.party[0].has("rules") and editor.plan.shrine==75,"keep imported tactics")
	check(not editor.party[0].has("sigil_a") and not editor.party[0].has("ring") and not editor.party[0].has("engraving"),"optional unequipped draft")
	check(editor.presets["DG 1"].party[0].get("ring")=="falcon","original preset preserved")
	editor.queue_free()
	var face := Portrait.Bust.new()
	root.add_child(face)
	face.show_build("druid","kin0")
	check(face.live != null,"custom bust")
	face.queue_free()
	game.queue_free()
	ledger.queue_free()
	await process_frame
	print("Camp checks: ",not failed)
	quit(int(failed))
