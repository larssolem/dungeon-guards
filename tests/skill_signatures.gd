extends SceneTree

const E = preload("res://game/expedition.gd")
const C = preload("res://game/characters.gd")
const P = preload("res://game/prestige.gd")
const Motion = preload("res://game/party_motion.gd")
const Models = preload("res://game/models.gd")
const Skills = preload("res://game/skill_signatures.gd")
const Effects = preload("res://game/combat_effects.gd")

# Record geometry without color, so palette swaps cannot pass as distinct casts.
class Trace extends Effects:
	var points := []
	func _line(a: Vector3,b: Vector3,width: float,_tint: Color,_strength := 1.) -> void:
		points.append([a,b,width])
	func _flare(p: Vector3,r: float,_tint: Color,_strength := 1.) -> void:
		points.append([p,r])

var errors := 0
var party: Array[Node3D] = [Node3D.new(),Node3D.new(),Node3D.new()]
var trace := Trace.new()
var fx := Effects.new()
var shapes := {}
var poses := {}


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		errors += 1


func _state(build: String, elite := "") -> Dictionary:
	var state := {"sheets":[],"maximum":[100,100,100],"foes":[{"hp":200,"name":"A"}],
		"remaining":200,"target":0,"fortified":true,"boss":false,"camp":{},"front":0,"reacted":{},"round":0,
		"ward":0,"opening":0,"chill":0,"exposed":0,"bleed":{},"trial":"normal","warning":false,"acted":{}}
	for job in [build,"fighter","warden"]:
		var person := C.example(job)
		if elite != "":
			person.prestige_plan = [elite,elite,elite,elite,elite]
		var sheet := E.stats(job,20,[],person.background,person,5)
		sheet.used_gifts = {}
		state.sheets.append(sheet)
	E.Field.initialize(state)
	E.Discipline.init_fight(state)
	return state


func _show(event: Dictionary, key: String) -> void:
	trace.points.clear()
	for t in [.18,.39,.64]:
		Skills.draw(trace,event,t,Vector3.ZERO,Vector3.RIGHT*2.,party,0)
		fx.sample(event,t,"fighter",Vector3.ZERO,Vector3.RIGHT*2.,party,0,Vector3.BACK)
		check(fx.visible and fx._drawing,key+" visible")
	var shape := hash(trace.points)
	check(not trace.points.is_empty() and not shapes.has(shape),key+" shape overlaps "+str(shapes.get(shape)))
	shapes[shape] = key
	fx.sample({},1.5,"fighter",Vector3.ZERO,Vector3.RIGHT*2.,party,0,Vector3.BACK)
	check(not fx.visible,key+" effect cleanup")
	trace.points.clear()
	var saved: Dictionary = bytes_to_var(var_to_bytes(event))
	for t in [.18,.39,.64]:
		Skills.draw(trace,saved,t,Vector3.ZERO,Vector3.RIGHT*2.,party,0)
	check(hash(trace.points)==shape,key+" deterministic seek")


func _passive_triggers() -> void:
	var hp: Array[int] = [100,100,100]
	var star := _state("sorcerer","astronomer")
	star.camp.resonance = 3
	for i in 2:
		var hit := {"actor":0,"text":""}
		E.Resonance.apply(star,{"kind":"ward","cost":1},hit,hp)
		check(hit.has("rebate") == (i == 0),"resonance rebate plays once")
	for chain in ["volley","shelter","rhythm"]:
		var marshal := _state("fighter","marshal")
		marshal.camp.chain = chain
		marshal.charged_turn = {}
		for actor in 3:
			var event := {"actor":actor,"cue":"hero_attack","damage":1,"text":""}
			E.Discipline.gain(marshal,actor,event,hp)
			check(event.has("conductors") == (actor == 2 and chain != "rhythm"),"marshal "+chain)
	var priest := _state("sorcerer","deathknight")
	var drain := P.Ascended.cast(priest,0,"deathknight",hp,E.Options.SPELLS)
	check(not drain.has("ascend_healed"),"no lifesteal beam at full HP")
	trace.points.clear()
	Skills.draw(trace,{"gifts":["style_5"]},.41,Vector3.ZERO,Vector3.RIGHT,party,0)
	check(trace.points.is_empty(),"no prestige seal for ordinary talent")


func _run() -> void:
	root.add_child(fx)
	root.add_child(trace)
	for i in party.size():
		party[i].position = Vector3.BACK*i*1.2
	_passive_triggers()
	var model := Models.instance("fighter")
	root.add_child(model)
	var rig := model.find_child("Skeleton3D",true,false) as Skeleton3D
	for build in E.Discipline.MOVES:
		var state := _state(build)
		var hp := [80,30,100]
		var event := E.Discipline.release(state,0,"release",hp)
		event.cue = "hero_attack" if event.damage > 0 else ("treatment" if event.has("healing") else "open")
		event.party_hp = hp
		if build == "paladin":
			check(event.sun_guard == 1,"shield recipient")
		_show(event,build)
		var pose := []
		for t in [.14,.34,.53]:
			rig.reset_bone_poses()
			Motion.perform(rig,Motion.action("fighter",event.cue,event),t,event)
			for bone in ["body","arm.R","arm.L","fore.R","fore.L"]:
				var rotation := rig.get_bone_pose_rotation(rig.find_bone(bone))
				check(rotation.is_finite(),build+" finite pose")
				pose.append(rotation)
		check(not poses.has(hash(pose)),build+" distinct release")
		poses[hash(pose)] = build
	var seals := {}
	for key in P.CLASSES:
		var state := _state("sorcerer",key)
		var hp := [80,0,70]
		var event := P.Ascended.cast(state,0,key,hp,E.Options.SPELLS)
		event.party_hp = hp
		if key in ["wellspring","pilgrim"]:
			check(event.raised == 1 and event.ascend_healed[1]==hp[1],key+" revival")
		if key == "time":
			check(event.next_ally==2,"next actor")
		_show(event,key)
		for id in P.grants({key:5}):
			trace.points.clear()
			Skills.draw(trace,{"gifts":[id]},.41,Vector3.ZERO,Vector3.RIGHT,party,0)
			check(not trace.points.is_empty(),id+" passive seal")
		seals[hash(trace.points)] = true
	check(seals.size()==20,"unique passive seals")
	check(poses.size()==17 and shapes.size()==37,"full skill catalog")
	var hybrid := _state("fighter")
	hybrid.sheets[0].secondary = "medium"
	var secondary := E.Discipline.release(hybrid,0,"hybrid",[80,30,100])
	check(secondary.discipline == "medium" and Motion.action("fighter","open",secondary)=="cast","secondary class")
	check(Motion.action("ranger","hero_attack",{},{"kit":"dagger"})=="strike","equipped dagger")
	check(Motion.action("skald","hero_attack",{},{"kit":"hunter_bow"})=="draw","equipped bow")
	check(Motion.action("ranger","hero_attack",{},{"kit":"invalid"})=="draw","old kit")
	check(Motion.action("fighter","hero_attack",{"rune":"nova"})=="cast","rune precedence")
	var passive := {"cue":"hero_attack","oath_protected":1,"spring_guard":[1],"pathmaker":true,
		"tracker":true,"rebate":true,"conductors":[0,1],"chorus_from":2}
	fx.sample(passive,.42,"fighter",Vector3.ZERO,Vector3.RIGHT*2.,party,0,Vector3.BACK)
	trace.free()
	fx.free()
	model.free()
	for member in party:
		member.free()
	print("Skill signatures ",poses.size()," motions, ",shapes.size()," distinct geometries, ",errors," errors")
	quit(int(errors > 0))
