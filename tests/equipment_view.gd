extends SceneTree

const Models = preload("res://game/models.gd")
const Characters = preload("res://game/characters.gd")
const Motion = preload("res://game/party_motion.gd")
const View = preload("res://game/mine_view.gd")
const Portrait = preload("res://game/character_portrait.gd")

var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true


func _outfit(model: Node, kit: String, armor: String) -> void:
	var wardrobe := ["Kit_" + kit,"Adventurer"]
	if armor != "mantle":
		wardrobe.append("Cape")
	if not armor.is_empty():
		wardrobe.append("Armor_" + armor)
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.skin and mesh.visible:
			_check(wardrobe.has(String(mesh.name)),"Duplicate or unexpected mesh " + mesh.name)
			wardrobe.erase(String(mesh.name))
	_check(wardrobe.is_empty(),"%s missing %s" % [model.name,wardrobe])


# Read actual skin weights. A named weapon with no weights or no link to
# the hand bone would otherwise pass visibility checks while floating.
func _bones(mesh: MeshInstance3D) -> Dictionary:
	var bones := {}
	if mesh == null or mesh.skin == null or not (mesh.get_node_or_null(mesh.skeleton) is Skeleton3D):
		return bones
	for i in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(i)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		for j in indices.size():
			if weights[j] > .001:
				bones[String(mesh.skin.get_bind_name(indices[j]))] = true
	return bones


func _check_links(model: Node3D, kit: String) -> void:
	var bones := _bones(model.find_child("Kit_"+kit,true,false))
	_check(bones.has("bow" if kit == "hunter_bow" else "fore.R"),model.name + " grip " + kit)
	if kit == "hunter_bow":
		_check(bones.has("nock"),"Bowstring skin")
		_bow(model)
	if kit in ["sword","shield_sword"]:
		_check(bones.has("fore.L"),model.name + " shield")
	elif kit in ["balanced_sword","heavy_sword"]:
		_check(not bones.has("fore.L"),model.name + " old shield")
	if kit in ["treatment_kit","lock_kit"]:
		_check(bones.has("body"),model.name + " bag or tools")


func _bow(model: Node3D) -> void:
	var pose := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var rig := model.find_child("Skeleton3D",true,false) as Skeleton3D
	var bow := rig.find_bone("bow")
	var nock := rig.find_bone("nock")
	var hand := rig.find_bone("fore.R")
	_check(rig.get_bone_parent(bow) == rig.find_bone("fore.L"),"Bow mounted on left forearm")
	pose.play("idle")
	pose.seek(.16,true)
	Motion.perform(rig,"draw",.16)
	Models.draw_bow(model,rig,"draw",.16)
	var grip := rig.get_bone_global_pose(bow)
	var fingertips := rig.get_bone_global_pose(hand)*rig.get_bone_rest(bow).origin
	var string := rig.get_bone_global_pose(nock).origin
	_check(grip.basis.y.is_equal_approx(Vector3.UP),"Bow upright at full draw")
	_check(fingertips.distance_to(string) < .001, "Bowstring meets hand")
	_check(grip.origin.distance_to(string) > .23,"String drawn")
	Models.draw_bow(model,rig,"",0.)
	_check(rig.get_bone_pose(nock).is_equal_approx(rig.get_bone_rest(nock)),"String released")
	_check(rig.get_bone_pose(bow).is_equal_approx(rig.get_bone_rest(bow)),"Grip reset")


# Sample the imported skin in skeleton space, even with the dummy renderer.
func _clearance(model: Node3D) -> void:
	var pose := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var rig := model.find_child("Skeleton3D",true,false) as Skeleton3D
	var points := {}
	for mesh: MeshInstance3D in model.find_children("Kit_*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(i)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			for j in vertices.size():
				var bind := indices[j*4]
				var bone := rig.find_bone(mesh.skin.get_bind_name(bind))
				if not points.has(bone):
					points[bone] = []
				points[bone].append(mesh.skin.get_bind_pose(bind)*vertices[j])
	for clip in ["idle","walk","strike"]:
		pose.play(clip)
		var minimum := INF
		for frame in 13:
			pose.seek(pose.current_animation_length*frame/12.,true)
			for bone in points:
				var transform := rig.get_bone_global_pose(bone)
				for vertex: Vector3 in points[bone]:
					minimum = minf(minimum,(transform*vertex).y)
		_check(minimum > .025,"%s %s equipment below floor" % [model.name,clip])


func _world() -> void:
	var view := View.new()
	root.add_child(view)
	var party := [Characters.example("fighter"),Characters.example("fighter")]
	party[0].kit = "sword"
	party[0].armor_kit = "mail"
	party[1].kit = "heavy_sword"
	party[1].armor_kit = "lined"
	for lead in [0,1,0]:
		view.set_party(party,lead,"crossing",[10,10])
		view.show_position("direct","direct",0.,"fighter","guard",9,"hero_attack",.34)
		_outfit(view._hero_body,party[lead].kit,party[lead].armor_kit)
		_outfit(view._party_models[1-lead],party[1-lead].kit,party[1-lead].armor_kit)
	var rig := view._party_models[0]
	party[0].kit = "balanced_sword"
	party[0].erase("armor_kit")
	view.set_party(party,0,"crossing",[10,10])
	view.show_position("direct","direct",0.,"fighter")
	_outfit(view._hero_body,"balanced_sword","")
	_outfit(view._party_models[0],"balanced_sword","")
	_check(view._party_models[0] == rig,"Reuse rig on loadout changes")
	view.free()


func _run() -> void:
	var seen := {}
	for build in Characters.CLASSES:
		for origin in Models.HEIGHT:
			var model := Models.instance(build,.96,origin)
			if not Characters.Frontier.JOBS.has(build):
				root.add_child(model)
				_clearance(model)
			var kits: Array = Characters.CLASSES[build].kits
			_outfit(model,kits[0],"")
			for kit: String in kits:
				Models.equip(model,build,{"kit":kit})
				_check_links(model,kit)
				seen[kit] = true
				for armor: String in Characters.Options.ARMOR:
					var gear := {"kit":kit,"armor_kit":armor}
					Models.equip(model,build,gear)
					_outfit(model,kit,armor)
					_check(not Models.equip(model,build,gear),"Stable frame rebuilt outfit")
			for armor: String in Characters.Options.ARMOR:
				var bones := _bones(model.find_child("Armor_" + armor,true,false))
				_check(bones.has("body") and bones.has("drape" if armor == "mantle" else "arm.L"),
					model.name + " armor binding " + armor)
			Models.equip(model,build,{"kit":"obsolete","armor_kit":"obsolete"})
			_outfit(model,kits[0],"")
			model.free()
	_check(seen.size() == Characters.KITS.size(),"Missing weapon package")
	var portrait := Portrait.new()
	root.add_child(portrait)
	portrait.show_build("fighter","harbor",{"kit":"sword","armor_kit":"mail"})
	var first := portrait._model
	var other := Models.instance("fighter",.96,"harbor",{"kit":"sword","armor_kit":"mail"})
	portrait.show_build("fighter","harbor",{"kit":"balanced_sword","armor_kit":"mantle"})
	_check(portrait._model == first,"Reusing portrait skeleton")
	_outfit(first,"balanced_sword","mantle")
	_outfit(other,"sword","mail")
	portrait.show_build("fighter","harbor",{"kit":"sword","armor_kit":"mail"})
	_outfit(first,"sword","mail")
	portrait.free()
	other.free()
	_world()
	print("Equipment view ", "FAILED" if failed else "OK")
	quit(int(failed))
