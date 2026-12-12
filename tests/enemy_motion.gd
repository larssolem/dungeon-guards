extends SceneTree

const MineView = preload("res://game/mine_view.gd")
const MonsterPack = preload("res://game/monster_pack.gd")

var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _run() -> void:
	check(MineView.EnemyMotion.display_hp(4,0,"hero_attack",.33) == 4,"HP before lethal contact")
	check(MineView.EnemyMotion.display_hp(4,0,"hero_attack",.34) == 0,"HP at lethal contact")
	check(MineView.EnemyMotion.display_hp(4,0,"",.01) == 0,"HP after action")
	var view := MineView.new()
	root.add_child(view)
	var rooms := MonsterPack.new()
	root.add_child(rooms)
	rooms.populate({"rooms":{"hall":Vector3.ZERO,"den":Vector3.RIGHT*15},"packs":{
		"hall":[{"type":"guard","name":"Guard","hp":8}],
		"den":[{"type":"wolf","name":"Wolf","hp":9},{"type":"bat","name":"Bat","hp":8}]}})
	rooms.seek([{"room":"hall","foe":0,"cue":"enemy_attack"}],0)
	check(is_equal_approx(rooms.contact_radius(1,"den"),.88*.4),"other room radius")
	check(is_equal_approx(rooms.contact_radius(8),.45),"unknown target fallback")
	var close := rooms.focus() + Vector3.LEFT * (rooms.contact_radius()+.78)
	rooms.animate(close,.46,1,true,view._sample)
	check(is_equal_approx(rooms._packs.hall[0].body.position.distance_to(close),
		rooms.contact_radius()+.48),"enemy lunge clearance")
	rooms.free()
	for kind in ["guard","cave_rat","bat","golem","wisp","spider","wolf","raven_rage","drake_rage"]:
		var pack := MonsterPack.new()
		root.add_child(pack)
		pack.populate({"rooms":{"hall":Vector3.ZERO},"packs":{"hall":[
			{"type":kind,"name":kind,"hp":10,"boss":kind == "golem"}]}})
		var item: Dictionary = pack._packs.hall[0]
		var model: Node3D = item.model
		var hit := {"room":"hall","foe":0,"cue":"hero_attack","damage":2,"enemy_hp":8}
		var hero: Vector3 = item.position + Vector3.LEFT
		pack.seek([hit],0)
		check(pack.contact_radius() > (.65 if kind == "golem" else .3),kind + " contact radius")
		pack.animate(hero,.33,1,true,view._sample)
		check(is_zero_approx(model.position.z),kind + " early recoil")
		pack.animate(hero,.45,1,true,view._sample)
		var push: float = model.global_position.x - item.position.x
		check(push > .05,kind + " light hit")
		pack.seek([hit.merged({"critical":true})],0)
		pack.animate(item.position + Vector3.BACK,.45,1,true,view._sample)
		check(item.position.z - model.global_position.z > push * 1.9,kind + " directed critical")
		pack.seek([hit.merged({"damage":0},true)],0)
		pack.animate(hero,.45,1,false,view._sample)
		var idle := model.transform
		pack.seek([hit.merged({"immune":true})],0)
		pack.animate(hero,.45,1,true,view._sample)
		check(model.transform.is_equal_approx(idle),kind + " immune and miss")
		pack.seek([hit.merged({"damage":0,"blocked":2},true)],0)
		pack.animate(hero,.45,1,false,view._sample)
		check(is_zero_approx(model.position.z) and model.basis.y.z > idle.basis.y.z,kind + " brace")
		pack.seek([hit.merged({"blocked":2})],0)
		pack.animate(hero,.45,1,true,view._sample)
		check(-model.position.z > 0 and -model.position.z < push,kind + " partial block")
		var kill := hit.merged({"enemy_hp":0},true)
		pack.seek([kill],0)
		pack.animate(hero,0.,0.,true,view._sample)
		var start_yaw: float = item.body.rotation.y
		pack.animate(hero,.32,1,true,view._sample)
		check(item.label.visible and item.ring.visible,kind+" keep health until impact")
		pack.animate(hero,1.08,1,true,view._sample)
		check(is_equal_approx(item.body.rotation.y,start_yaw),kind+" facing")
		var fallen := model.transform
		check(item.body.visible and not item.ring.visible and not item.label.visible,kind + " fall")
		check(item.shadow.global_basis.y.is_equal_approx(Vector3.UP),kind + " grounded shadow")
		if item.pose:
			check(item.pose.assigned_animation == "fall",kind + " fall animation")
		elif item.species in ["bat","raven","gargoyle","drake"]:
			check(model.position.y < -.25,kind + " grounded")
		elif item.species in ["crab","spider"]:
			check(model.position.y < -.1,kind + " settled shell")
		else:
			check(model.basis.y.y < .4,kind + " toppled")
		if not item.pose:
			check(absf(_lowest_vertex(model)) < .025,kind + " floor contact")
		pack.animate(hero,1.4,1,true,view._sample)
		check(not item.body.visible,kind + " removal")
		pack.seek([kill,{"room":"exit"}],1)
		pack.animate(hero,.01,1,true,view._sample)
		check(not item.body.visible,kind + " room transition")
		pack.seek([hit],0)
		pack.animate(hero,.45,1,true,view._sample)
		check(item.body.visible and item.label.visible,kind + " replay")
		pack.seek([kill],0)
		pack.animate(hero,1.08,1,true,view._sample)
		check(model.transform.is_equal_approx(fallen),kind + " deterministic pose")
		pack.free()
	for kind in ["guard","cave_rat","bandit"]:
		var foe: Node3D = view._enemies[kind]
		view._show_enemy(kind,0,"hero_attack",.89,1,true,1)
		var shadow: Node3D = foe.get_node("ContactShadow")
		check(shadow.global_basis.y.normalized().is_equal_approx(Vector3.UP),kind + " direct shadow")
		check(absf(shadow.global_position.y - view._enemy_spot.y - .014) < .001,kind + " floor")
		view._show_enemy(kind,0,"",0,0,false,1)
		check(not foe.visible,kind + " direct cleanup")
	view.free()
	print("Enemy motion ", "FAILED" if failed else "OK")
	quit(int(failed))


func _lowest_vertex(model: Node3D) -> float:
	var bottom := INF
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for point in vertices:
				bottom = minf(bottom,(mesh.global_transform * point).y)
	return bottom
