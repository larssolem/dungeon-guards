extends RefCounted

const Bestiary = preload("res://game/bestiary.gd")
const Characters = preload("res://game/characters.gd")
const HEIGHT := {"highland":1.85,"woodland":1.92,"underfolk":1.50,"marshfolk":1.83,"harbor":1.76}
static var _party_scenes := {}
const SCENES := {
	"guard": preload("res://art/models/roster/guard.glb"),
	"bandit": preload("res://art/models/roster/bandit.glb"),
	"revenant": preload("res://art/models/roster/revenant.glb"),
	"hexer": preload("res://art/models/roster/hexer.glb"),
	"cave_rat": preload("res://art/models/roster/cave_rat.glb"),
	"spider": preload("res://art/models/roster/spider.glb"),
	"wolf": preload("res://art/models/roster/wolf.glb"),
	"boar": preload("res://art/models/roster/boar.glb"),
	"golem": preload("res://art/models/roster/golem.glb"),
	"treant": preload("res://art/models/roster/treant.glb"),
	"crab": preload("res://art/models/roster/crab.glb"),
	"bat": preload("res://art/models/roster/bat.glb"),
	"wisp": preload("res://art/models/roster/wisp.glb"),
	"drake": preload("res://art/models/roster/drake.glb"),
	"slug": preload("res://art/models/roster/slug.glb"),
	"snake": preload("res://art/models/roster/snake.glb"),
	"imp": preload("res://art/models/roster/imp.glb"),
	"stag": preload("res://art/models/roster/stag.glb"),
	"beaver": preload("res://art/models/roster/beaver.glb"),
	"sprite": preload("res://art/models/roster/sprite.glb"),
	"hedgehog": preload("res://art/models/roster/hedgehog.glb"),
	"mushroom": preload("res://art/models/roster/mushroom.glb"),
	"toad": preload("res://art/models/roster/toad.glb"),
	"gargoyle": preload("res://art/models/roster/gargoyle.glb"),
	"beetle": preload("res://art/models/roster/beetle.glb"),
	"raven": preload("res://art/models/roster/raven.glb"),
	"hound": preload("res://art/models/roster/hound.glb"),
	"miner": preload("res://art/models/miner.glb"),
	"lantern": preload("res://art/models/lantern.glb"),
}


static func ancestry(key: String, origin: String) -> String:
	origin = Characters.Frontier.rig(origin)
	return origin if HEIGHT.has(origin) else Characters.CLASSES[key].origin


static func weapon(build: String, person: Dictionary) -> String:
	if not Characters.CLASSES.has(build):
		return ""
	var kits: Array = Characters.CLASSES[build].kits
	var selected = person.get("kit", "")
	return selected if selected in kits else kits[0]


# Outfit meshes share the underlying rig and materials, but visibility belongs
# to the instance. Keep the hot path free of tree walks when the lead is stable.
static func equip(model: Node3D, build: String, person: Dictionary) -> bool:
	if not Characters.CLASSES.has(build):
		return false
	var kit := weapon(build,person)
	var armor = person.get("armor_kit","")
	if not Characters.Options.ARMOR.has(armor):
		armor = ""
	if model.get_meta("kit","") == kit and model.get_meta("armor_kit","") == armor:
		return false
	model.set_meta("kit",kit)
	model.set_meta("armor_kit",armor)
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var part := String(mesh.name)
		if part.begins_with("Kit_"):
			mesh.visible = part == "Kit_" + kit
		elif part.begins_with("Armor_"):
			mesh.visible = part == "Armor_" + armor
		elif part == "Cape":
			mesh.visible = armor != "mantle"
	return true


# The authored bow pivots inside the left palm. The string ends are
# weighted to that pivot, while its centre follows the drawing hand.
static func draw_bow(model: Node3D, rig: Skeleton3D, style: String, time: float) -> void:
	if not rig:
		return
	var bow := rig.find_bone("bow")
	if bow < 0:
		return
	var nock := rig.find_bone("nock")
	rig.reset_bone_pose(bow)
	rig.reset_bone_pose(nock)
	if style != "draw" or model.get_meta("kit","") != "hunter_bow":
		return
	var raised := smoothstep(.0,.15,time)*(1.-smoothstep(.48,.92,time))
	var tension := smoothstep(.04,.16,time)*(1.-smoothstep(.25,.34,time))
	var wrist := rig.get_bone_global_pose(rig.get_bone_parent(bow))
	rig.set_bone_pose_rotation(bow,Quaternion.IDENTITY.slerp(wrist.basis.get_rotation_quaternion().inverse(),raised))
	if tension <= 0.:
		return
	var grip := rig.get_bone_global_pose(bow)
	var right := rig.find_bone("fore.R")
	var arm := rig.get_bone_global_pose(right)
	var palm := rig.get_bone_rest(bow).origin
	var target := grip.origin + Vector3(.085,0.,-.39)
	var turn := Quaternion((arm.basis*palm).normalized(),(target-arm.origin).normalized())
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(right))
	var goal := parent.basis.inverse()*Basis(turn)*arm.basis
	rig.set_bone_pose_rotation(right,rig.get_bone_pose_rotation(right).slerp(goal.get_rotation_quaternion(),tension))
	var hand := rig.get_bone_global_pose(right)*palm
	rig.set_bone_pose_position(nock,rig.get_bone_rest(nock).origin.lerp(grip.affine_inverse()*hand,tension))


static func instance(key: String, model_scale := 1.0, origin := "", person := {}) -> Node3D:
	if Characters.CLASSES.has(key):
		var lineage := ancestry(key, origin)
		var path := "res://art/models/party/%s_%s.glb" % [Characters.Frontier.base(key),lineage]
		if not _party_scenes.has(path):
			_party_scenes[path] = load(path)
		var adventurer: Node3D = _party_scenes[path].instantiate()
		_bind_skins(adventurer)
		_regalia(adventurer,key,origin)
		equip(adventurer,key,person)
		adventurer.scale = Vector3.ONE * model_scale
		adventurer.set_meta("ancestry",origin if Characters.ORIGINS.has(origin) else lineage)
		return adventurer
	var foe: Dictionary = Bestiary.ALL.get(key,{})
	var scene: PackedScene = SCENES[foe.get("model",key)]
	var model: Node3D = scene.instantiate()
	_bind_skins(model)
	model.scale = Vector3.ONE * model_scale
	if foe.has("model"):
		_variant(model, foe)
	return model


# Some GLB imports keep the skin weights but leave the skeleton path empty.
# Bind only skinned children of their own rig, before they enter the tree.
static func _bind_skins(model: Node3D) -> void:
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.skin != null and mesh.skeleton.is_empty() and mesh.get_parent() is Skeleton3D:
			mesh.skeleton = NodePath("..")


static func _variant(model: Node3D, foe: Dictionary) -> void:
	var shade := Color(Bestiary.STRAINS[foe.trait].color)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var base := mesh.get_active_material(i) as StandardMaterial3D
			if not base or base.albedo_color.v < .17:
				continue
			var painted := base.duplicate() as StandardMaterial3D
			# Keep the dark undersides of the articulated creatures readable.
			var strength := .34
			if foe.model in ["spider","crab","bat","raven","drake","gargoyle"]:
				strength = .24*base.albedo_color.v
			painted.albedo_color = base.albedo_color.lerp(shade, strength)
			if base.emission_enabled:
				painted.emission = shade
				painted.emission_energy_multiplier = .94
			mesh.set_surface_override_material(i,painted)
	var anchor := Node3D.new()
	var height: float = Bestiary.SPECIES[foe.model][3]
	if foe.beast:
		model.add_child(anchor)
		anchor.position.y = height
	else:
		var skeleton := model.find_children("*","Skeleton3D",true,false).front() as Skeleton3D
		var joint := BoneAttachment3D.new()
		skeleton.add_child(joint)
		joint.bone_name = "head"
		joint.add_child(anchor)
		anchor.position.y = .43
	var material := StandardMaterial3D.new()
	material.albedo_color = shade
	material.emission_enabled = true
	material.emission = shade
	material.emission_energy_multiplier = .48
	var count := 2
	match foe.trait:
		"pierce": count = 5
		"curse", "disrupt": count = 7
		"rage": count = 3
		"punish": count = 6
	for i in count:
		var side := -1 if i == 0 else 1
		var a := TAU*i/count
		var piece := MeshInstance3D.new()
		var tip := CylinderMesh.new()
		tip.top_radius = 0
		tip.bottom_radius = .068
		tip.radial_segments = 5
		tip.height = .26
		piece.mesh = tip
		match foe.trait:
			"charge", "finish":
				piece.position = Vector3(.19*side,.025,0)
				piece.rotation.z = -.51*side
				piece.rotation.x = .64 if foe.trait == "charge" else -.88
				tip.height = .43
			"rage", "pierce":
				var k := float(i)-(count-1)*.5
				piece.position = Vector3(.121*k,.04,-.15)
				piece.rotation.z = -.3*k
				tip.height = .43-.094*absf(k)
				tip.bottom_radius = .108
			"venom":
				piece.position = Vector3(.27*side,-.15,.17)
				piece.rotation.z = PI+.41*side
			"curse", "disrupt", "punish":
				piece.position = Vector3(cos(a)*.322,.14,sin(a)*.322)
				if foe.trait == "disrupt":
					piece.position += Vector3(0,sin(a)*.31-.21,-.31)
					piece.rotation.x = -a
				if foe.trait == "curse":
					piece.rotation.z = PI
				tip.height = .155 if foe.trait != "punish" else .209
		piece.material_override = material
		anchor.add_child(piece)


# Class enamel, number of points, spread and height. Bone attachments follow
# the same idle, attack and fall poses as the underlying shared rig.
const CRESTS := {
	"barbarian":["ca5936",2,1.02,.21], "druid":["65bf76",6,.98,.15],
	"paladin":["ffcd58",5,.65,.13], "monk":["ed8848",1,0.,.075],
	"necromancer":["b397df",3,.94,.21], "sorcerer":["7cbcff",4,.48,.18],
	"inquisitor":["b72e50",3,.36,.135], "inventor":["dc9756",7,1.24,.08],
	"medium":["7fe2cd",5,1.45,.095],
}
const KIN := ["98ddf5","2fa7af","dc945b","d4c762","9678d4","b2c6ce","528ad9"]


static func _regalia(model: Node3D, key: String, origin: String) -> void:
	var kin := origin.begins_with("kin") and Characters.ORIGINS.has(origin)
	if not CRESTS.has(key) and not kin:
		return
	var rig := model.find_children("*","Skeleton3D",true,false).front() as Skeleton3D
	if not rig:
		return
	var anchor := BoneAttachment3D.new()
	anchor.name = "Regalia"
	rig.add_child(anchor)
	anchor.bone_name = "head"
	var crest: Array = CRESTS.get(key,["dab978",0,0.,0.])
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color(crest[0])
	enamel.metallic = .35
	enamel.emission_enabled = true
	enamel.emission = enamel.albedo_color
	enamel.emission_energy_multiplier = .24
	for i in crest[1]:
		var angle: float = (2.*i/maxi(1,crest[1]-1)-1.)*crest[2]
		var point := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.height = crest[3]
		cone.bottom_radius = .047
		cone.top_radius = .014 if key == "inventor" else 0.
		cone.radial_segments = 5
		point.mesh = cone
		point.material_override = enamel
		point.rotation.z = angle
		point.position = Vector3(0,.158,0) + point.transform.basis.y*(.136+cone.height*.34)
		anchor.add_child(point)
	if kin:
		var index := int(origin.trim_prefix("kin"))
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(KIN[index])
		for side in [-1,1]:
			var gem := MeshInstance3D.new()
			var jewel := PrismMesh.new()
			jewel.size = Vector3(.045,.054+.008*index,.045)
			gem.mesh = jewel
			gem.position = Vector3(.126*side,.105,.035)
			gem.material_override = stone
			anchor.add_child(gem)
