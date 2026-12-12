extends Node3D

const Models = preload("res://game/models.gd")
const COLORS := ["76ffcc","8cbdff","ffdb76","ea95ff"]
const FUR := "83472c"
const INK := "25193b"
const BRASS := "d18c42"
const STEEL := "344457"

var body := Node3D.new()
var pivot := Node3D.new()
var limbs: Array[Node] = []
var ring: MeshInstance3D
var role: String


static func hoop(parent: Node3D, color: String, radius: float) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius-.019
	mesh.outer_radius = radius+.019
	mesh.rings = 24
	mesh.ring_segments = 4
	return _part(parent,mesh,color,Vector3.UP*.036,Vector3.ONE,true)


static func _part(parent: Node3D, shape: PrimitiveMesh, color: String, at: Vector3,
		size: Vector3, glow := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	part.mesh = shape
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position = at
	part.scale = size
	return part


static func _round(parent: Node3D, color: String, at: Vector3, size: Vector3, glow := false) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 10
	shape.rings = 5
	return _part(parent,shape,color,at,size,glow)


func _init(kind: String, owner: int) -> void:
	role = kind
	ring = hoop(self,COLORS[owner % COLORS.size()],.36)
	add_child(body)
	body.add_child(pivot)
	match role:
		"wolf","spirit","dragon":
			var species: String = {"wolf":"wolf","spirit":"wisp","dragon":"drake"}[role]
			var model := Models.instance(species,.58 if role == "dragon" else .72)
			pivot.add_child(model)
			limbs = model.find_children("Wing??","Node3D",true,false)
		"bear":
			_round(body,FUR,Vector3(0,.49,-.06),Vector3(.69,.58,.86))
			_round(body,FUR,Vector3(0,.74,.28),Vector3(.53,.47,.49))
			_round(body,"d19458",Vector3(0,.69,.49),Vector3(.33,.22,.22))
			_round(body,"291a20",Vector3(0,.74,.58),Vector3(.14,.09,.08))
			for side in [-1,1]:
				_round(body,FUR,Vector3(.19*side,.92,.25),Vector3.ONE*.17)
				_round(body,"fff7b8",Vector3(.12*side,.8,.49),Vector3.ONE*.056,true)
				_round(body,FUR,Vector3(.21*side,.22,-.24),Vector3(.24,.44,.26))
				limbs.append(_round(body,FUR,Vector3(.26*side,.29,.23),Vector3(.22,.54,.24)))
		"shade":
			var cloak := CylinderMesh.new()
			cloak.top_radius = .27
			cloak.bottom_radius = .08
			cloak.height = .67
			cloak.radial_segments = 7
			_part(body,cloak,INK,Vector3.UP*.54,Vector3.ONE)
			_round(body,INK,Vector3.UP*.94,Vector3(.47,.5,.45))
			for side in [-1,1]:
				_round(body,"eb97ff",Vector3(.08*side,.96,.21),Vector3(.095,.04,.05),true)
				_round(body,"6834aa",Vector3(.24*side,.67,.03),Vector3(.1,.48,.14)).rotation.x = -.63
		"turret":
			for i in 3:
				var leg := Node3D.new()
				body.add_child(leg)
				leg.rotation.y = i*TAU/3.
				leg.position.y = .4
				_part(leg,BoxMesh.new(),BRASS,Vector3.DOWN*.235,Vector3(.1,.47,.1))
				limbs.append(leg)
			pivot.position.y = .58
			_part(pivot,BoxMesh.new(),STEEL,Vector3.ZERO,Vector3(.46,.38,.42))
			_part(pivot,BoxMesh.new(),BRASS,Vector3.UP*.19,Vector3(.5,.07,.45))
			_part(pivot,BoxMesh.new(),BRASS,Vector3.BACK*.3,Vector3(.19,.19,.36))
			_round(pivot,"96ffff",Vector3.BACK*.48,Vector3.ONE*.14,true)


func pose(clock: float, entry: float, attack: float, t: float, yaw: float) -> void:
	var beat := sin(clock*5.)
	body.rotation = Vector3.ZERO
	body.position.y = 0.
	if role == "turret":
		for limb: Node3D in limbs:
			limb.rotation.x = -.58*entry
		pivot.rotation.y = yaw
		pivot.rotation.x = -.22*attack
		return
	body.rotation.y = yaw
	match role:
		"wolf":
			for limb: Node3D in limbs:
				var side := -1 if limb.name.begins_with("WingL") else 1
				var stride := sin(clock*22.) * (1.-entry)
				limb.rotation.x = (-attack+stride*side)*(.85 if limb.name.ends_with("0") else -.85)
			body.position.y = .43*sin(PI*attack*.68)
			body.rotation.x = -.27*attack
		"bear":
			var rear := attack*(1.-smoothstep(.19,.34,t))
			body.rotation.x = -.88*rear+.19*attack
			body.position.y = .22*rear+.08*attack
			for limb: Node3D in limbs:
				limb.rotation.x = -1.3*attack
				limb.position = Vector3(limb.position.x,.29+.36*attack,.23+.29*attack)
		"shade","spirit":
			body.position.y = .16+beat*.08+attack*.25
			body.rotation.x = .94*attack if role == "shade" else -.19*attack
		"dragon":
			for limb: Node3D in limbs:
				var side := -1 if limb.name.begins_with("WingL") else 1
				limb.rotation.z = side*sin(clock*12.)*(.23+.58*(1.-entry)+.32*attack)
			body.position.y = (1.-entry)*1.15+beat*.045
			body.rotation.x = -.2*attack
