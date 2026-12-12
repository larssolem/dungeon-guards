extends SceneTree

const View = preload("res://game/mine_view.gd")
const Map = preload("res://game/dungeon_map.gd")
const Characters = preload("res://game/characters.gd")
const Status = preload("res://game/afflictions.gd")
var view := View.new()
var group := []
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _draw(logs: Array, i: int, slot: int, t: float, front := 2) -> void:
	var event: Dictionary = logs[i]
	view.seek_encounter(logs,i,front)
	view.set_party(group,slot,"merge" if event.room == "hall" else "crossing",event.party_hp)
	view.show_position(event.room,event.room,0.,group[slot].build,"guard",90,event.get("cue",""),t,false,false,true,false,event)


func _run() -> void:
	root.add_child(view)
	for key in ["fighter","rogue","warden","medic"]:
		group.append(Characters.example(key))
	var region := Map.generate("deep",5,9181,"Slaggkongen")
	for pack in region.packs.values():
		for foe in pack:
			foe.hp = 100
	view.set_region(region)
	var logs := []
	for i in 4:
		logs.append({"at":i+1,"room":"hall","cue":"hero_attack","damage":3,"actor":i,"foe":0,"party_hp":[15,15,15,15]})
	for front in 4:
		for actor in 4:
			_draw(logs,actor,actor,.34,front)
			var gap := view._hero.position.distance_to(view._enemy_spot)-view._monsters.contact_radius()
			_expect(gap < .80 and gap > .45,"Melee reach %f" % gap)
			for other in 4:
				if actor != other:
					_expect(view._party_models[other].position.distance_to(view._hero.position)>.77,"Melee overlap")
	logs = [{"at":0,"room":"direct","cue":"hero_attack","actor":0,"foe":0,"party_hp":[20,20,20,20]},
		{"at":2,"room":"direct","cue":"enemy_attack","target":0,"foe":0,"party_hp":[0,20,20,20]},
		{"at":3,"room":"direct","cue":"hero_attack","actor":1,"foe":1,"party_hp":[0,20,20,20]},
		{"at":4,"room":"direct","cue":"treatment","actor":3,"target":0,"foe":1,"party_hp":[12,20,20,20]},
		{"at":6,"room":"direct","cue":"hero_attack","actor":0,"foe":1,"party_hp":[12,20,20,20]}]
	_draw(logs,1,0,.97)
	var fallen := view._hero_body.global_transform
	_draw(logs,2,1,.3)
	_expect(view._party_models[0].global_transform.is_equal_approx(fallen),"Body moved after target change")
	view.show_position("direct","merge",.35,"rogue")
	_expect(not view._party_models[0].visible,"Dead actor walking")
	_draw(logs,3,3,.54)
	_expect(view._party_models[0].visible and view._life[0].down > 0 and view._life[0].down < 1,"Rise not visible")
	_draw(logs,4,0,.34)
	_expect(view._hero.visible and view._life[0].is_empty(),"Still fallen after recovery")
	_expect(view._hero.position.distance_to(view._enemy_spot)<1.47,"Missed second target")
	_draw(logs,2,1,.3)
	_expect(view._party_models[0].global_transform.is_equal_approx(fallen),"Seek moved body")
	var out := {}
	_expect(Status.ward_hit({"fortified":true,"sheets":[{"level":8}]},10,out)==8 and out.get("ward_absorbed")==2,"Missing ward feedback")
	_transitions()
	view.free()
	print("Combat view errors ",failures)
	quit(int(failures > 0))


func _transitions() -> void:
	var room := Map.generate("deep",5,9181,"Slaggkongen")
	room.packs.den = [{"type":"guard","name":"A","hp":10},{"type":"guard","name":"B","hp":10},{"type":"guard","name":"C","hp":10}]
	view.set_region(room)
	view.set_party([group[0]],0,"",[30])
	var actions := [{"room":"den","at":1,"cue":"hero_attack","actor":0,"foe":2,"damage":2,"enemy_hp":8},
		{"room":"den","at":2,"cue":"hero_attack","actor":0,"foe":0,"damage":2,"enemy_hp":8}]
	view.seek_encounter(actions,0,0)
	view.show_position("entrance","den",.99999,"fighter")
	var end := view._hero.position
	view.show_position("den","den",0,"fighter","guard",30,"hero_attack",0.,false,false,true,false,actions[0])
	_expect(end.distance_to(view._hero.position)<.01,"Entry to third enemy")
	view.show_position("den","den",0,"fighter","guard",30,"hero_attack",.99999,false,false,true,false,actions[0])
	var at := view._hero.position
	var angle := view._hero_body.rotation.y
	view.seek_encounter(actions,1,0)
	view.show_position("den","den",0,"fighter","guard",30,"hero_attack",0.,false,false,true,false,actions[1])
	_expect(at.distance_to(view._hero.position)<.01 and absf(angle_difference(angle,view._hero_body.rotation.y))<.01,"Snap between strikes")
	view.set_location("mine")
	view.set_party(group,0,"entrance",[30,30,30,30])
	view.show_position("crossing","direct",.99999,"fighter")
	var initial := [view._hero.position]
	for i in range(1,4):
		initial.append(view._party_models[i].position)
	view.set_party(group,0,"crossing",[30,30,30,30])
	view.show_position("direct","direct",0.,"fighter")
	for i in 4:
		var position: Vector3 = view._hero.position if i == 0 else view._party_models[i].position
		_expect(position.distance_to(initial[i])<.01,"Direct combat entry slot %d" % i)
