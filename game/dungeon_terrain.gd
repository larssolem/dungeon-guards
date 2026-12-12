extends Node3D

var _lamps: Array[OmniLight3D] = []

const STONE_FLOOR = preload("res://game/stone_floor.gdshader")
const MOTES = preload("res://game/motes.gdshader")
const WOODLAND = preload("res://game/woodland.gdshader")
const ROCK = preload("res://art/models/vaktrom_rock_face_04_diff.jpg")
const WOOD = preload("res://art/models/vaktrom_wood_planks_diff.jpg")

var _rng := RandomNumberGenerator.new()
var _theme := ""
var _meshes := {}
var _batches := {}
var _ground := {}
var _accent: Color


func build(region: Dictionary) -> void:
	_theme = region.theme
	_rng.seed = region.seed ^ 0x94b29
	_accent = Color({"wild":"a8e688","keep":"ffb653","deep":"65ebdf"}[_theme])
	_shapes()
	# Rasterize the same paths the party follows. Negative values are inside.
	for path: PackedVector3Array in region.paths.values():
		for i in range(1, path.size()):
			_corridor(path[i - 1], path[i], 2.05 if _theme == "keep" else 1.85)
	for room: String in region.rooms:
		var center: Vector3 = region.rooms[room]
		_room_floor(center, region.packs.has(room))
	_corridor(region.rooms.entrance - Vector3.RIGHT * 11, region.rooms.entrance, 2.1)
	_corridor(region.rooms.exit, region.rooms.exit + Vector3.RIGHT * 11, 2.1)
	_decorate(region)
	_floor()
	_flush_batches()
	var seal := preload("res://game/trail_seal.gd").new()
	add_child(seal)
	seal.build(region)


func _decorate(region: Dictionary) -> void:
	for cell: Vector2i in _ground:
		var d: float = _ground[cell]
		var p := Vector3(cell.x + .5, 0, cell.y + .5)
		if _theme == "wild":
			_woodland_cell(p, cell, d)
		elif d > .0 and d < 1.25:
			var back: bool = _ground.get(cell + Vector2i.DOWN * 2, 10.0) < 0
			_border(p, back)
		elif d > -.9 and d <= 0:
			for i in range(3):
				var size := _rng.randf_range(.05,.24)
				var pos := p + Vector3(_rng.randf_range(-.4,.4), .02, _rng.randf_range(-.4,.4))
				_place("stone",pos,Vector3(size,size * .66,size * 1.4),_rng.randf()*TAU)
		elif d > 1.25 and d < 3.4 and _rng.randf() < .35:
			_place("stone", p - Vector3.UP * .8, Vector3(3.2,1.7,2.7),_rng.randf()*TAU)
	for room: String in region.rooms:
		var point: Vector3 = region.rooms[room]
		if room == "exit" or room == "entrance":
			continue
		if region.packs.has(room):
			_arena(region, point, room)
		var span := 3.35 if region.packs.has(room) else 2.45
		var beacon := point + Vector3(0,0,-span)
		if _clear(region,beacon,.78):
			_beacon(beacon, room == "hall")
		if _theme == "keep":
			for side in [-1,1]:
				var pillar := point + Vector3(side * 1.88,0,-span + .1)
				if not _clear(region,pillar,1.02):
					continue
				_column(pillar, 2.72)
				_place("banner",pillar + Vector3(0,1.63,.34),Vector3(.73,1.45,.06))
				_place("brass",pillar + Vector3(0,1.30,.38),Vector3(.54,.04,.03))
				_place("brass",pillar + Vector3(0,1.85,.38),Vector3(.21,.21,.035),0,.785)
		else:
			var wood := point + Vector3(-1.67,0,-span + .42)
			if _clear(region,wood,1.48):
				_log(wood)
	# Paired gateposts frame the transition to the next sector.
	for end in [region.rooms.entrance,region.rooms.exit]:
		for side in [-1,1]:
			if _theme == "wild":
				_stump(end + Vector3(0,0,side * 2.3), .68)
			else:
				_column(end + Vector3(0,0,side * 2.3), 2.25 if side < 0 else .65)


func _flush_batches() -> void:
	for key: String in _batches:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = _meshes[key]
		batch.instance_count = _batches[key].size()
		for i in range(batch.instance_count):
			batch.set_instance_transform(i, _batches[key][i])
			var tint := _rng.randf_range(.70,1.0)
			batch.set_instance_color(i,Color(tint,tint,tint))
		var instances := MultiMeshInstance3D.new()
		instances.multimesh = batch
		add_child(instances)


func _clear(region: Dictionary, p: Vector3, radius: float) -> bool:
	for path: PackedVector3Array in region.paths.values():
		for i in range(1,path.size()):
			if Geometry3D.get_closest_point_to_segment(p,path[i - 1],path[i]).distance_to(p) < radius:
				return false
	return true


func _room_floor(center: Vector3, combat: bool) -> void:
	_corridor(center, center + Vector3.RIGHT * .01, 4.2 if combat else 3.1)


func _corridor(a: Vector3, b: Vector3, radius: float) -> void:
	var start := Vector2(a.x,a.z)
	var finish := Vector2(b.x,b.z)
	var bounds := Rect2(start,Vector2.ZERO).expand(finish).grow(radius + (12 if _theme == "wild" else 5))
	for x in range(floori(bounds.position.x),ceili(bounds.end.x)):
		for y in range(floori(bounds.position.y),ceili(bounds.end.y)):
			var point := Vector2(x + .5,y + .5)
			var d := Geometry2D.get_closest_point_to_segment(point,start,finish).distance_to(point) - radius
			var key := Vector2i(x,y)
			_ground[key] = minf(_ground.get(key,100.0), d)


func _floor() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color({"wild":"939960","keep":"aab8ca","deep":"ced9dd"}[_theme])
	for cell: Vector2i in _ground:
		var d: float = _ground[cell]
		if d > 1.25 and _theme != "wild":
			continue
		var light := clampf(.82 - d * .22, .3, 1.0)
		for delta in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.ZERO, Vector2i.ONE, Vector2i.DOWN]:
			var v := Vector2(cell + delta)
			if _theme == "wild":
				var k: Vector2i = cell + delta
				var dist := (float(_ground.get(k,12)) + float(_ground.get(k + Vector2i.UP,12))
					+ float(_ground.get(k + Vector2i.LEFT,12)) + float(_ground.get(k - Vector2i.ONE,12))) * .25
				surface.set_uv(Vector2(dist,0))
			else:
				surface.set_uv(v / 4.0)
			surface.set_normal(Vector3.UP)
			surface.set_color(base * Color(light,light,light))
			surface.add_vertex(Vector3(v.x,0,v.y))
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = surface.commit()
	if _theme == "wild":
		var shader := ShaderMaterial.new()
		shader.shader = WOODLAND
		floor_mesh.material_override = shader
	else:
		var shader := ShaderMaterial.new()
		shader.shader = STONE_FLOOR
		shader.set_shader_parameter("stone", ROCK)
		floor_mesh.material_override = shader
	add_child(floor_mesh)


func _paint(tint: Color, texture: Texture2D = null, glow := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = texture
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .92
	mat.emission_enabled = glow
	if glow:
		mat.emission = tint
		mat.emission_energy_multiplier = 1.4
	return mat


func _shapes() -> void:
	var stone := SphereMesh.new()
	stone.radial_segments = 7
	stone.rings = 3
	stone.material = _paint(Color("#8894a5"), ROCK)
	_meshes.stone = stone
	for key in ["block","wood","brass","light","banner"]:
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		match key:
			"wood": box.material = _paint(Color("#be9877"),WOOD)
			"block": box.material = _paint(Color("#7d90bf"),ROCK)
			"light": box.material = _paint(Color("#ffc264"), null, true)
			"banner": box.material = _paint(Color("#933e3e"))
			"brass": box.material = _paint(Color("#bc874d"))
		_meshes[key] = box
	if _theme == "wild":
		_woodland_shapes()
	var palette := {"ribbon":"601731","edge":"cca25f","iron":"283046","inset":"48223e",
		"ash":"63726d","jade":"48eaaa","violet":"7951d3"}
	for key in palette:
		var block := BoxMesh.new()
		block.material = _paint(Color(palette[key]), null, key == "jade")
		_meshes[key] = block
	var ring := TorusMesh.new()
	ring.inner_radius = .972
	ring.outer_radius = 1.0
	ring.rings = 56
	ring.ring_segments = 6
	ring.material = _paint(Color("#c9904b"))
	_meshes.ring = ring
	var fleck := QuadMesh.new()
	var glow := ShaderMaterial.new()
	glow.shader = MOTES
	glow.set_shader_parameter("tint", Color({"wild":"fff87d","deep":"55efff","keep":"ff8e44"}[_theme]))
	fleck.material = glow
	_meshes.mote = fleck


func _place(key: String, p: Vector3, scale_by: Vector3, yaw := 0.0, roll := 0.0) -> void:
	if not _batches.has(key):
		_batches[key] = []
	var basis3d := Basis.from_euler(Vector3(0,yaw,roll)) * Basis.from_scale(scale_by)
	_batches[key].append(Transform3D(basis3d,p))


func _border(p: Vector3, back: bool) -> void:
	if _theme == "keep":
		for i in range(4 if back else 1):
			_place("block",p + Vector3(0,.25 + i * .51,0),Vector3(.98,.5,.98),_rng.randf_range(-.04,.04))
		if back and int(p.x + p.z) % 2 == 0:
			_place("block", p + Vector3.UP * 2.25,Vector3(.93,.46,.91))
		if back and _rng.randf() < .12:
			_place("banner",p + Vector3(0,1.5,.52),Vector3(.65,1.1,.035))


func _column(p: Vector3, h: float) -> void:
	_place("block",p + Vector3.UP * .14,Vector3(.93,.28,.93))
	_place("wood" if _theme != "keep" else "block",p + Vector3.UP * h * .5,Vector3(.58,h,.58))
	_place("brass",p + Vector3.UP * (h - .16),Vector3(.62,.09,.62))
	_place("block",p + Vector3.UP * h,Vector3(.8,.21,.8))


func _beacon(p: Vector3, special: bool) -> void:
	_place("wood",p + Vector3.UP * .65,Vector3(.16,1.32,.16))
	_place("brass",p + Vector3.UP * 1.27,Vector3(.43,.09,.43))
	_place("light",p + Vector3.UP * 1.52,Vector3(.28,.42,.28))
	_place("wood",p + Vector3.UP * 1.77,Vector3(.49,.09,.49))
	var lamp := OmniLight3D.new()
	lamp.position = p + Vector3(0,1.56,.32)
	lamp.light_color = _accent if special else Color("#ffb05a")
	lamp.light_energy = .62 if _theme == "wild" else 1.75
	lamp.set_meta("steady",lamp.light_energy)
	lamp.omni_range = 6.2
	add_child(lamp)
	_lamps.append(lamp)


func _woodland_shapes() -> void:
	var palette := {"shade":"183631","pine":"295041","moss":"47724e","lime":"738e47",
		"gold":"af7132","lichen":"89935b","grey":"697365","poppy":"e06435","flower":"ffeab2"}
	for key: String in palette:
		var shape := SphereMesh.new()
		shape.height = 1
		shape.radial_segments = 7
		shape.rings = 4
		shape.material = _paint(Color(palette[key]))
		_meshes[key] = shape
	for key in ["bark","heart"]:
		var trunk := CylinderMesh.new()
		trunk.radial_segments = 8
		trunk.top_radius = .42
		trunk.bottom_radius = .5
		trunk.height = 1
		trunk.material = _paint(Color("#664231" if key == "bark" else "#dda966"))
		_meshes[key] = trunk
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(11):
		var angle := TAU * i / 11
		var out := Vector3(cos(angle),0,sin(angle))
		var w := out.cross(Vector3.UP) * .035
		var base := out * _rng.randf_range(.01,.14)
		var tip := out * _rng.randf_range(.15,.36) + Vector3.UP * _rng.randf_range(.18,.48)
		for v in [base - w,base + w,tip]:
			blades.set_color(Color("#b0c456" if v == tip else "#346039"))
			blades.set_normal(Vector3.UP)
			blades.add_vertex(v)
	var mat := _paint(Color.WHITE)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	blades.set_material(mat)
	_meshes.grass = blades.commit()


func _woodland_cell(p: Vector3, cell: Vector2i, d: float) -> void:
	p += Vector3(_rng.randf_range(-.32,.32),0,_rng.randf_range(-.32,.32))
	if d > 6.5:
		return
	var chance := _rng.randf()
	if d > .65:
		# Keep large crowns on the far bank and out of the camera's line of sight.
		var safe := true
		for i in range(1,5):
			if _ground.get(cell + Vector2i(0,-i),10) < 0 or _ground.get(cell + Vector2i(1,-i),10) < 0:
				safe = false
		if safe and chance < .16:
			_oak(p,_rng.randf_range(.73,1.24))
		elif chance < .48:
			_bush(p,_rng.randf_range(.56,1.46))
		elif chance < .66:
			_rock(p,_rng.randf_range(.6,1.6))
		elif chance < .71:
			_stump(p,_rng.randf_range(.24,.64))
	elif d > -.5 and chance < .18:
		_bush(p,_rng.randf_range(.32,.63))
	elif d > -.66 and chance < .33:
		_rock(p,_rng.randf_range(.25,.64))
	elif d < -.8 and chance < .21:
		_place("grey",p,Vector3(.32,.055,.22),chance * 37)
	if d > -.67 and d < 2.7:
		for i in range(5):
			var sprout := p + Vector3(_rng.randf_range(-.45,.45),0,_rng.randf_range(-.45,.45))
			_place("grass",sprout,Vector3.ONE * _rng.randf_range(.55,1.35),i)
			if chance > .88:
				_place("flower" if i % 3 else "poppy",sprout + Vector3.UP * .23,Vector3(.105,.105,.105))
	elif d < 0 and chance > .6:
		for i in range(3):
			_place("gold" if i == 1 else "lichen",p + Vector3(_rng.randf_range(-.4,.4),.009,_rng.randf_range(-.4,.4)),Vector3(.15,.017,.064),_rng.randf()*TAU)


func _rock(p: Vector3, w: float) -> void:
	_place("grey",p,Vector3(w,w * .84,w * .85),w,.22)
	_place("lichen",p + Vector3.UP * w * .29,Vector3(w * .79,w * .3,w * .68),w,.22)


func _bush(p: Vector3, w: float) -> void:
	for i in range(6):
		var offset := Vector3(cos(i * 1.6)*.32,i * .068,sin(i * 1.6)*.32)
		_place(["shade","shade","pine","pine","moss","moss"][i],p + (offset + Vector3.UP*.18) * w,
			Vector3(.88,.58,.78) * w, i * 2.4, .3)


func _oak(p: Vector3, w: float) -> void:
	_place("bark",p + Vector3.UP * w * 1.36,Vector3(.49,2.8,.49) * w,0,.09)
	var autumn := _rng.randf() < .10
	for j in range(5):
		var yaw := TAU * j / 5
		var branch := Vector3(cos(yaw),0,-sin(yaw))
		_place("bark",p + (branch * .31 + Vector3.UP * .12) * w, Vector3(.22,.86,.25) * w,yaw,1.14)
		_place("bark",p + (branch * .42 + Vector3.UP * 1.92) * w,Vector3(.21,1.6,.21) * w,yaw,-.84)
		var center := p + (branch * .75 + Vector3.UP * _rng.randf_range(2.32,3.14)) * w
		_place("shade",center,Vector3(2.1,1.44,1.9) * w,yaw,.13)
		_place("pine",center + Vector3.UP * w * .39,Vector3(2.15,1.43,1.91) * w,yaw,.24)
		_place("gold" if autumn else "moss",center + Vector3.UP * w * .76,Vector3(1.75,1.12,1.52) * w,yaw,.28)
		for k in range(5):
			var bud := center + (Vector3(cos(k * 1.25),.95,sin(k * 1.25)) * .86) * w
			_place("gold" if autumn else ("lime" if k % 2 else "moss"),bud,Vector3(.82,.55,.76) * w,k,.32)
	_place("gold" if autumn else "lime",p + Vector3.UP * w * 3.73,Vector3(1.84,1.2,2.06) * w)


func _stump(p: Vector3, h: float) -> void:
	_place("bark",p + Vector3.UP * h * .5,Vector3(.65,h,.65))
	_place("heart",p + Vector3.UP * h,Vector3(.46,.025,.46))


func _log(p: Vector3) -> void:
	_place("bark",p + Vector3.UP * .24,Vector3(.56,1.84,.56),-.28,PI/2)
	_place("heart",p + Vector3(.89,.24,.254),Vector3(.43,.04,.43),-.28,PI/2)
	_bush(p - Vector3(.79,0,.22),.66)


func _arena(region: Dictionary, point: Vector3, room: String) -> void:
	for i in range(36):
		var theta := _rng.randf() * TAU
		var pos := Vector3(cos(theta),0,sin(theta)) * _rng.randf_range(2.25,4.6)
		pos.y = _rng.randf_range(.25,1.8)
		_place("mote", point + pos, Vector3.ONE * _rng.randf_range(.12,.34))
	match _theme:
		"keep": _court(point, room == "hall")
		"wild": _grove(region, point)


func _court(p: Vector3, throne: bool) -> void:
	_place("ribbon", p + Vector3.UP * .009, Vector3(7.4,.016,2.72))
	for k in [-1,1]:
		for z in [1.14,1.26]:
			_place("edge", p + Vector3(0,.02,k*z), Vector3(7.38,.008,.028))
		for x in [2.38,2.85,3.32]:
			_place("edge", p + Vector3(x*k,.023,0),Vector3(.27,.01,.27),PI/4)
			_place("inset", p + Vector3(x*k,.031,0),Vector3(.18,.01,.18),PI/4)
		for x in range(12):
			_place("edge", p + Vector3(x*.6-3.3,.024,k*1.2),Vector3(.11,.012,.11),PI/4)
	var radius := 2.04 if throne else 1.79
	_place("inset",p + Vector3.UP*.022,Vector3(2.16,.008,2.16),PI/4)
	for r in [radius,radius-.14,.69]:
		_place("ring", p + Vector3.UP*.033,Vector3(r,.31,r))
	for i in range(32):
		var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/32)
		var major := i%4 == 0
		_place("brass",p + axis*(radius-.07) + Vector3.UP*.036,
			Vector3(.29 if major else .085,.017,.12 if major else .037), TAU*i/32)
		if major:
			_place("brass",p + axis*.86 + Vector3.UP*.034,Vector3(.41,.008,.41),TAU*i/32+PI/4)
			_place("inset",p + axis*.86 + Vector3.UP*.042,Vector3(.3,.006,.3),TAU*i/32+PI/4)


func _grove(region: Dictionary, p: Vector3) -> void:
	for i in range(14):
		var yaw := TAU*i/14
		var pos := p + Vector3.RIGHT.rotated(Vector3.UP, yaw)*3.24
		if not _clear(region,pos,.85):
			continue
		var h := _rng.randf_range(.88,1.5) if pos.z < p.z else .44
		var base := pos + Vector3.UP*h*.5
		_place("ash",base,Vector3(.48,h,.44),.17,i*.004)
		_place("moss",pos+Vector3.UP*h,Vector3(.62,.24,.55))
		_place("stone",pos+Vector3.UP*.06,Vector3(.79,.23,.72))
		var glyph := base + Vector3(.025,h*.09,.24)
		_place("jade",glyph,Vector3(.19,.19,.04),.17,PI/4)
		_place("ash",glyph+Vector3.BACK*.035,Vector3(.123,.123,.028),.17,PI/4)
		if h > .7:
			_place("jade",glyph+Vector3.DOWN*.22,Vector3(.036,.24,.025),.17)
		for j in range(4):
			var root := pos + Vector3(_rng.randf_range(-.42,.42),0,.46+_rng.randf_range(-.1,.25))
			var s := _rng.randf_range(.16,.31)
			_place("heart",root+Vector3.UP*s*.49,Vector3(.08,s,.08))
			_place("poppy",root+Vector3.UP*s,Vector3(s,.15,s))
			_place("flower",root+Vector3.UP*(s+.069),Vector3(.057,.035,.057))

func focus_lights(center: Vector3) -> void:
	cull_lights(_lamps,center)


static func cull_lights(lamps: Array[OmniLight3D], center: Vector3) -> void:
	# Reserve two lights for combat effects and the objective.
	var nearby := []
	for lamp in lamps:
		if lamp.get_meta("floor_visible",true) and lamp.position.distance_squared_to(center) < 144:
			nearby.append(lamp)
	if nearby.size() > 6:
		nearby.sort_custom(func(a,b): return a.position.distance_squared_to(center) < b.position.distance_squared_to(center))
	nearby.resize(mini(6,nearby.size()))
	var seconds := Time.get_ticks_msec() * .001
	for lamp in lamps:
		lamp.visible = lamp in nearby
		if lamp.visible and lamp.has_meta("steady"):
			var phase := seconds + lamp.position.x * 1.7 + lamp.position.z
			lamp.light_energy = float(lamp.get_meta("steady")) * (1. + .044*sin(phase*5.7) + .024*sin(phase*12.1))
