extends SceneTree
const E = preload("res://game/expedition.gd")
const C = preload("res://game/characters.gd")


const View = preload("res://game/companion_view.gd")
const HOMES := [Vector3.ZERO,Vector3(-1.5,0,1.4)]
const FOE := Vector3(2.2,0,-1.1)
var failures := 0
var view := View.new()
var party := [Node3D.new(),Node3D.new()]


func _fight(build: String, power: String) -> Array:
	var party := [C.example(build),C.example("warden")]
	party[0].rules = [{"scope":"any","when":"always","limit":1,"action":power}]
	var sheets: Array[Dictionary] = [E.stats(build,10,[],party[0].background,party[0]),E.stats("warden",10,[],party[1].background,party[1])]
	sheets[0].powers.cub = true
	if power.begins_with("ascend_"):
		sheets[0].prestige[power.trim_prefix("ascend_")] = 1
	sheets[1].armor = 120
	var hp: Array[int] = [500,400]
	var maximum: Array[int] = [500,500]
	var events: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 445
	var enemy := {"name":"Test","hp":500,"armor":1,"strike":-80,"bonus":1,"die":4}
	var other := enemy.duplicate()
	other.hp = 900
	E._fight(events,rng,sheets,enemy,hp,maximum,party,false,1,[other])
	return events


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _seek(events: Array, i: int, t: float) -> void:
	view.seek(events,i)
	view.sample(events[i],t,HOMES[0],FOE,party,0,true,HOMES)


func _run() -> void:
	root.add_child(view)
	party[1].position = HOMES[1]
	_mixed_party()
	var roles := {}
	var projection := []
	for build in ["inventor","druid","ranger","medium","necromancer","dragon","deathknight","caller"]:
		var elite: bool = build in ["dragon","deathknight","caller"]
		var events := _fight("fighter" if elite else build,"ascend_"+build if elite else "release")
		var key: String = "dragon" if build == "caller" else build
		var observed := false
		for i in events.size():
			var event: Dictionary = events[i]
			_seek(events,i,View.HIT)
			if event.get("companion",{}).get("key") != key:
				continue
			observed = true
			var role: String = event.companion.role
			roles[role] = true
			_check(view.figures.size() == (1 if build == "ranger" else 2),build+" cub shares wolf slot")
			var model: Node3D = view.figures["0:"+key]
			var origin := view.action_origin
			var pose := model.transform
			_check(model.visible and origin != Vector3.UP,role+" visible action")
			if role in ["wolf","shade","bear"]:
				_check(model.position.distance_to(FOE) <= .56,role+" reaches target")
			if role == "bear":
				_check(event.companion_guard == 1 and view._shield.visible and view._shield.position.x == HOMES[1].x,"bear guards rear ally")
			if role == "spirit":
				_check(event.companion_healed == {1:8} and not event.has("damage"),"actual spirit recovery")
				_check(view._healing.visible and is_equal_approx(view._healing.position.x,HOMES[1].x),"healing reaches ally")
			if role == "turret":
				_check(event.foe == 1,"strongest enemy selected")
				view.sample(event,.8,Vector3.LEFT,Vector3.BACK,party,0,true,HOMES)
				_check(model.position == pose.origin,"turret foot fixed while turning")
			view.seek([], -1)
			_seek(bytes_to_var(var_to_bytes(events)),i,View.HIT)
			_check(view.action_origin == origin and view.figures["0:"+key].transform == pose,role+" direct reload")
		_check(observed,build+" companion acts")
		_seek(events,events.size()-1,.98)
		for model: Node3D in view.figures.values():
			_check(not model.visible,build+" dismissed")
		for event in events:
			for field in ["summoned","companion","companion_guard","companion_healed","dismiss_companions"]:
				event.erase(field)
			projection.append(event)
		_seek(events,events.size()-1,.3)
		_check(view.figures.is_empty(),build+" old log")
	# Eight seed-445 fights before companion metadata was introduced.
	_check(projection.size() == 222 and JSON.stringify(projection).sha256_text() == "68f08db1bdccb0a5da36d1cbba41f86fa722ac4acf6179283ea2d0d9299ee2a3","unchanged simulation")
	for role in View.ROLES:
		_check(roles.has(role),role+" covered")
		_owners(role)
	for member in party:
		member.free()
	view.free()
	print("Companions: ",roles.size()," roles, ",projection.size()," events, ",failures," failures")
	quit(int(failures > 0))


func _owners(role: String) -> void:
	var summons := [{"role":role,"owner":0,"key":"a"},{"role":role,"owner":1,"key":"a"},
		{"role":role,"owner":0,"key":"b"}]
	var events := [{"at":0,"room":"hall","summoned":summons,"party_hp":[20,20]},
		{"at":1,"room":"hall","party_hp":[0,20]},
		{"at":2,"room":"hall","party_hp":[8,20]},
		{"at":3,"room":"exit","party_hp":[8,20]}]
	_seek(events,0,.2)
	_check(view.figures.size() == 3 and view.figures["0:a"].scale.x < 1.,role+" arrival")
	_seek(events,0,.8)
	_check(view.figures["0:a"].position.distance_to(view.figures["0:b"].position) > .65,role+" separate slots")
	_seek(events,1,.8)
	_check(not view.figures["0:a"].visible and not view.figures["0:b"].visible and view.figures["1:a"].visible,role+" owner loss")
	_seek(events,2,.8)
	_check(view.figures["0:a"].visible,role+" owner revived")
	_seek(events,3,.1)
	_check(view.figures.is_empty(),role+" room change")


func _mixed_party() -> void:
	var team := [C.example("necromancer"),C.example("necromancer")]
	var sheets: Array[Dictionary] = []
	for member in team:
		member.rules = []
		for action in ["release","hybrid","ascend_deathknight"]:
			member.rules.append({"scope":"any","when":"always","limit":1,"action":action})
		var sheet := E.stats(member.build,12,[],member.background,member)
		sheet.secondary = "inventor"
		sheet.invested = 2
		sheet.charge = 4
		sheet.prestige.deathknight = 1
		sheets.append(sheet)
	var hp: Array[int] = [500,500]
	var events: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 445
	var enemy := {"name":"Test","hp":5000,"armor":1,"strike":-80,"bonus":1,"die":4}
	E._fight(events,rng,sheets,enemy,hp,hp.duplicate(),team,false,1)
	var last := events.size()-1
	_seek(bytes_to_var(var_to_bytes(events)),last,.32)
	for owner in 2:
		for key in ["necromancer","inventor","deathknight"]:
			var id := "%d:%s" % [owner,key]
			_check(view.figures.has(id) and view.figures[id].visible,"mixed party "+id)
	_seek([{"room":"hall"},{"room":"hall"}],0,.4)
	_check(view.figures.is_empty(),"untimed legacy events")
