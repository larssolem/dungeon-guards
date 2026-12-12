extends SceneTree

const Prestige = preload("res://game/prestige.gd")
const Characters = preload("res://game/characters.gd")
const Options = preload("res://game/build_options.gd")
const Expedition = preload("res://game/expedition.gd")
const Loot = preload("res://game/loot.gd")
const Arena = preload("res://game/training_arena.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Store = preload("res://game/profile_store.gd")
const Main = preload("res://game/main.tscn")
var failures := 0
var path := "user://prestige-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _profile() -> Dictionary:
	var profile := Store.fresh()
	var party := Characters.starter_party()
	party[2] = Characters.example("runecaster")
	party[2].school = "solar"
	party[2].spell_b = "glimmer"
	party[2].ring = "cinder"
	party[2].amulet = "voice"
	party[2].boots = "mist"
	for i in range(party.size()):
		party[i] = Characters.plan_to_twenty(party[i])
	profile.stock = {"cinder":1,"voice":1,"mist":1,"ore":5}
	profile.gold = 817
	profile.sigils = ["moss"]
	profile.training = ["tools","weapon","armor"]
	profile.cleared = {"rodholt":true}
	profile.records = {"deep_normal":3}
	profile.xp = 1991
	Dungeons.set_party(profile,party)
	return profile


func _run() -> void:
	_ascension()
	_same_xp()
	_equipment()
	_magic()
	_idle()
	await _menus()
	for suffix in ["",".bak",".language"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Prestige checks: %d failures" % failures)
	quit(1 if failures else 0)


func _ascension() -> void:
	var p := _profile()
	p.xp = 1899
	_check(not Expedition.ascend(p),"level 19 cannot ascend")
	p.xp = 1900
	p.dungeon = {"stage":0}
	_check(not Expedition.ascend(p),"dungeon prevents prestige")
	p.dungeon = {}
	p.run = {"rest":true}
	_check(not Expedition.ascend(p),"no reset during a run")
	p.run = {}
	var original := p.duplicate(true)
	_check(Expedition.ascend(p) and p.prestige == 1 and p.xp == 0 and p.retired_xp == 1900,"first reset")
	_check(not Expedition.ascend(p),"no double claim")
	for key in ["party","training","gold","stock","records","cleared","sigils"]:
		_check(original[key] == p[key],"retain " + key)
	for i in range(2,Prestige.LIMIT+1):
		p.xp = 1900
		_check(Expedition.ascend(p) and p.prestige == i,"rank " + str(i))
	p.xp = 1900
	_check(not Expedition.ascend(p) and p.xp == 1900,"cannot consume XP above cap")
	for build in Characters.CLASSES:
		var hero := Characters.example(build)
		var order := Prestige.plan(hero)
		_check(order.size() == 10 and order.count(order[0]) == 5,build + " recommended path")
		hero.prestige_plan = ["invalid",null,1,"harrier","harrier","harrier","harrier","harrier","harrier"]
		var saved: Dictionary = Characters.roster([hero])[0]
		_check(saved.prestige_plan.count("harrier") == 5 and saved.prestige_plan.size() == 10,"repair plan")
		var base := Expedition.stats(build,1,[],hero.background,saved)
		var earned := Expedition.stats(build,1,[],hero.background,saved,1)
		_check(base.prestige.is_empty() and earned.strike == base.strike+1,"only earned ranks affect stats")
	for id in Prestige.CLASSES:
		var hero := Characters.example("fighter")
		hero.prestige_plan = [id,id,id,id,id]
		for n in range(1,6):
			var sheet := Expedition.stats(hero.build,1,[],hero.background,hero,n)
			_check(sheet.prestige == {id:n},id+" rank "+str(n))


func _same_xp() -> void:
	var p := _profile()
	var start := Arena.new(p.party,{},p.training,1,"deep",1,Arena.SEED,0)
	var veteran := Arena.new(p.party,{},p.training,1,"deep",1,Arena.SEED,Prestige.LIMIT)
	_check(start.profile.run.success and veteran.profile.run.success,"both parties clear the stage")
	_check(start.profile.run.xp == 8 and veteran.profile.run.xp == start.profile.run.xp,"same dungeon XP at P0 and P10")
	var wins := 0
	for seed_value in range(10):
		var a := Expedition.simulate_party(p.adventure,p.party,"bold",1,p.training,seed_value,0.0,p.location,{},0)
		var b := Expedition.simulate_party(p.adventure,p.party,"bold",1,p.training,seed_value,0.0,p.location,{},Prestige.LIMIT)
		if a.success and b.success:
			wins += 1
			_check(a.xp == b.xp and a.xp in [12,15],"same adventure XP at P0 and P10")
	_check(wins > 0,"at least one paired victory")


func _equipment() -> void:
	var hero := Characters.example("fighter")
	var base := Expedition.stats("fighter",1,[],hero.background,hero)
	hero.ring = "falcon"
	hero.amulet = "iron"
	var pair := Expedition.stats("fighter",1,[],hero.background,hero)
	_check(pair.guard == base.guard+1 and pair.armor == base.armor+2,"two matching pieces")
	hero.boots = "crag"
	var full := Expedition.stats("fighter",1,[],hero.background,hero)
	_check(full.gifts.has(["set_mountain","front","aegis"]),"complete set")
	hero.ring = "prism"
	hero.amulet = "vow"
	hero.boots = "sprout"
	var relic := Expedition.stats("fighter",1,[],hero.background,hero)
	_check(relic.sets == {"spring":3} and relic.powers.has("extra_reaction"),"upgrade retains set")
	for id in Loot.ITEMS:
		_check(not Loot.set_id(id).is_empty(),"set membership "+id)


func _magic() -> void:
	var caster := Characters.example("runecaster")
	var spells := []
	for school in Options.Schools.ALL:
		var data: Dictionary = Options.Schools.ALL[school]
		for id in data.runes:
			_check(not spells.has(id) and Options.SPELLS[id].school == school,"unique rune "+id)
			spells.append(id)
		caster.school = school
		var sheet := Expedition.stats("runecaster",20,[],caster.background,caster)
		var state := {"sheets":[sheet],"opening":0,"chill":0,"front":0,"used":{0:true,-1:true}}
		var hp: Array[int] = [5]
		Options.Schools.apply(state,sheet,{"school":school,"kind":"attack"},{"actor":0,"damage":0},hp)
		_check(not sheet.has("school_casts"),"a miss does not advance a school")
		for n in range(2):
			var event := {"actor":0,"damage":2,"text":"Rune"}
			Options.Schools.apply(state,sheet,Options.SPELLS[data.runes[n]],event,hp)
			_check(event.school_cast == n+1,"school charge")
		match school:
			"solar": _check(state.pulse == 8 and state.opening == 2,"solar")
			"winter": _check(state.chill == 3 and state.exposed == 4,"winter")
			"grove": _check(sheet.barrier == 14,"grove")
			"stars": _check(state.opening == 1 and state.used == {-1:true},"stars")
	_check(spells.size() == 252 and Options.SPELLS.size() == 252 and Options.Schools.ALL.size() == 10,"ten schools")
	var hybrid := Characters.example("fighter")
	hybrid.growth.class_2 = "second_runecaster"
	hybrid.school = "stars"
	hybrid = Characters.roster([hybrid])[0]
	_check(Expedition.stats("fighter",1,[],"",hybrid).school == "","no early school")
	_check(Expedition.stats("fighter",2,[],"",hybrid).school == "stars","brought by second class")
	caster.school = "winter"
	caster.spell_a = "whiteout"
	caster.spell_b = "hush"
	caster.technique = "detonate"
	var reset := Expedition.stats("runecaster",1,[],caster.background,caster,1)
	_check(reset.spells.size() == 2 and reset.spells.has("ice_lens") and reset.technique == "frost_touch","starter abilities during rebuild")
	_check(Expedition.stats("runecaster",20,[],caster.background,caster,1).spells == ["whiteout","hush"],"restore original spells")
	hybrid.growth.erase("class_2")
	_check(not Characters.roster([hybrid])[0].has("school"),"prune unqualified school")


func _idle() -> void:
	var sample := _profile()
	var arena := Arena.new(sample.party,{},sample.training,1,"deep",4,Arena.SEED,5)
	var online := arena.profile.duplicate(true)
	online.stock = sample.stock
	_check(online.report.prestige == 5 and Dungeons.history_key(online.report) == "deep_p5","prestige in history")
	_check(Store.write(online,path) == OK,"save mid-run")
	var offline := Store.read(path)
	while not online.run.is_empty():
		Dungeons.advance(online,online.run.started_at + online.run.duration,1)
	Dungeons.advance(offline,999999,1000)
	_check(online == offline and offline.prestige == 5,"offline parity")
	_check(offline.report.members[2].get("schools",{}).get("solar",0) > 0,"school casts recorded")
	_check(offline.report.members[2].get("effects",{}).get("set_night",0) > 0,"set recorded")


func _menus() -> void:
	var profile := _profile()
	_check(Store.write(profile,path) == OK,"save eligible run")
	var scene = Main.instantiate()
	scene.profile_path = path
	root.add_child(scene)
	await process_frame
	_check(scene._prestige_button.visible,"offer at level 20")
	scene._prestige_button.pressed.emit()
	var dialog: ConfirmationDialog = scene.get_node("PrestigeConfirmation")
	_check(dialog.visible and Store.read(path).xp == profile.xp,"no immediate reset")
	dialog.hide()
	await process_frame
	_check(scene._profile.prestige == 0,"cancel")
	scene._prestige_button.pressed.emit()
	dialog = scene.get_node("PrestigeConfirmation")
	dialog.confirmed.emit()
	dialog.hide()
	await process_frame
	var saved := Store.read(path)
	_check(saved.prestige == 1 and saved.xp == 0 and saved.party == profile.party,"confirmed reset persisted")
	var setup = scene._setup
	_check(setup._step == setup.PRESTIGE_STEP,"prestige planner opens")
	var picker: OptionButton = setup._options.find_child("Prestige1",true,false)
	picker.item_selected.emit(0)
	_check(setup._drafts[0].prestige_plan[0] == "oathkeeper","edit earned rank")
	setup._pick_slot(2)
	setup._pick_step(1)
	setup._change("school","winter")
	_check(setup._drafts[2].school == "winter","switch school")
	setup._pick_step(4)
	setup._open_strategy()
	var editor = setup._editor
	editor._switch(3)
	editor._test_prestige = 10
	editor._count = 1
	editor._reference = 0
	editor._start()
	for job in editor._jobs:
		_check(job.profile.prestige == 10,"paired arena override")
	editor._cancel()
	editor.closed.emit(true)
	setup._save_party()
	await process_frame
	saved = Store.read(path)
	_check(saved.prestige == 1 and saved.party[2].school == "winter" and saved.party[0].prestige_plan[0] == "oathkeeper","arena stays isolated")
	scene.free()
