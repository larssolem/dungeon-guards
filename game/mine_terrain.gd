extends "res://game/dungeon_terrain.gd"

# Stage art shares the dungeon's distance field, paths and instancing system.
const ROCK_NORMAL = preload("res://art/models/vaktrom_rock_face_04_nor.jpg")
const BRINE = preload("res://game/brine.gdshader")
const HALO = preload("res://game/lantern_glow.gdshader")
const SLATE = preload("res://game/slate.gdshader")
const SMELTER = preload("res://game/smelter.gdshader")
const GATE := 0
const SHAFT := 1
const COPPER := 2
const SALT := 3
const VAULT := 4
const FORGE := 5
var _stage: int
var _layout: Dictionary
var _shafts: Array[Vector2] = []
var _recesses: Array[Rect2] = []
var _slate := ShaderMaterial.new()


func build(region: Dictionary) -> void:
	_layout = region
	_stage = region.stage
	super(region)


# The cutaway has a high rear bank and a shallow, exposed lip in front.
# Union with the corridors keeps the entire path, including turns, on rock.
func _room_floor(center: Vector3, combat: bool) -> void:
	if center == _layout.rooms.entrance:
		center -= Vector3.RIGHT*.91
	elif not combat:
		super(center,combat)
		return
	_corridor(center+Vector3(-.65,0,-1.64),center+Vector3(.8,0,-1.64),4.14)
	_corridor(center+Vector3(-1.64,0,.04),center+Vector3(1.64,0,-.08),2.86)


func _floor() -> void:
	var top := SurfaceTool.new()
	var drop := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	drop.begin(Mesh.PRIMITIVE_TRIANGLES)
	var samples := {}
	for cell: Vector2i in _ground:
		var world := Vector2(cell)+Vector2(.5,.5)
		var d: float = _ground[cell]
		for shaft in _shafts:
			var offset := (world-shaft).abs()
			d = maxf(d,minf(1.97-offset.x,1.37-offset.y))
		# One elevation sample per shared corner. Adjacent triangles agree on
		# the exact position of both their rim and their lower cliff edges.
		samples[cell] = Vector3(world.x,d+.18*sin(world.x*4.1+world.y*5.4),world.y)
	for cell: Vector2i in samples:
		if _ground[cell] > 1.75:
			continue
		var a: Vector3 = samples[cell]
		var b: Vector3 = samples[cell+Vector2i.RIGHT]
		var c: Vector3 = samples[cell+Vector2i.ONE]
		var d: Vector3 = samples[cell+Vector2i.DOWN]
		_cut_triangle(top,drop,a,b,c)
		_cut_triangle(top,drop,a,c,d)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = STONE_FLOOR
	floor_mat.set_shader_parameter("quarry",true)
	floor_mat.set_shader_parameter("tone",Color(["f1f0ed","b0cddd","f9c399","f2fcff","98d8ed","a58b88"][_stage]))
	floor_mat.set_shader_parameter("humidity",[.0,.035,-.035,.04,.094,-.15][_stage])
	floor_mat.set_shader_parameter("stone",ROCK)
	floor_mat.set_shader_parameter("relief",ROCK_NORMAL)
	top.set_material(floor_mat)
	drop.set_material(_slate)
	for st: SurfaceTool in [top,drop]:
		var floor_mesh := MeshInstance3D.new()
		floor_mesh.name = "Walkable" if st == top else "Cliffs"
		floor_mesh.mesh = st.commit()
		add_child(floor_mesh)
	# Meet the vertical faces below the rim. The shaft haze masks their lower
	# ends even when the camera looks straight down a long passage.
	var depth := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://game/shaft_depth.gdshader")
	haze.set_shader_parameter("noise_map",ROCK)
	haze.set_shader_parameter("molten",_stage==FORGE)
	plane.material = haze
	var bounds := Rect2()
	for cell: Vector2i in _ground:
		bounds = Rect2(Vector2(cell),Vector2.ONE) if not bounds.has_area() else bounds.expand(cell)
	plane.size = bounds.size+Vector2(40,40)
	var mid := bounds.get_center()
	depth.position = Vector3(mid.x,-.65 if _stage==FORGE else -2.75,mid.y)
	depth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	depth.mesh = plane
	add_child(depth)


func _cut_triangle(top: SurfaceTool, drop: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var points := PackedVector3Array()
	var entry := Vector3.ZERO
	var exit := Vector3.ZERO
	var last := c
	for point: Vector3 in [a,b,c]:
		if (point.y < 0) != (last.y < 0):
			var cut := last.lerp(point,last.y/(last.y-point.y))
			cut.y = 0
			points.append(cut)
			if point.y < 0:
				entry = cut
			else:
				exit = cut
		if point.y < 0:
			points.append(point)
		last = point
	if entry != exit:
		_precipice(drop,exit,entry)
	for i in range(2,points.size()):
		for v: Vector3 in [points[0],points[i-1],points[i]]:
			var light := clampf(.68-v.y*.25,.68,1.)
			top.set_color(Color(light,light,light))
			top.set_normal(Vector3.UP)
			top.set_tangent(Plane(1,0,0,-1))
			top.add_vertex(Vector3(v.x,0,v.z))


func _precipice(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var u := a
	var v := b
	var color := Color("718599")
	var width := a.distance_to(b)
	if width < .0001:
		return
	for level in [1,2,3]:
		var y: float = [0.,-.16,-1.32,-5.8][level]
		var k: float = [0.,.093,.28,.6][level]
		var left := a + Vector3(k*cos(a.z*14.),y+k*sin(a.x*9.),k*sin(a.x*14.))
		var right := b + Vector3(k*cos(b.z*14.),y+k*sin(b.x*9.),k*sin(b.x*14.))
		var shade := Color(["","495f73","253948","091527"][level])
		_face(st,u,left,right,color,shade,shade)
		_face(st,u,right,v,color,shade,color)
		u = left
		v = right
		color = shade
	if width > .31:
		var center := a.lerp(b,.5)
		var size := .65+.26*cos(center.x*6.1)
		var yaw := atan2(a.z-b.z,b.x-a.x)
		if _stage == SHAFT and not _clear(_layout,center,1.48):
			return
		_place("slab",center-Vector3.UP*1.39,Vector3(width*1.68,2.9,size),yaw,-.09)
		var normal := Vector3(b.z-a.z,0,a.x-b.x).normalized()
		if normal.z > .1 and width > .56:
			var spire := center+normal*(1.46+sin(a.x)*.47)-Vector3.UP*2.34
			if not _clear(_layout,Vector3(spire.x,0,spire.z),.86):
				return
			_place("slab",spire,Vector3(.67,2.43+sin(b.x*7),.75),yaw,.13)
			if _stage == VAULT:
				_place("crystal",spire+Vector3.UP,Vector3(.18,1.43,.21),yaw,-.17)
		if _stage == FORGE:
			_place("block",center-Vector3.UP*.18,Vector3(width,.5,.32),yaw)


func _shapes() -> void:
	super()
	_slate.shader = SLATE
	_slate.set_shader_parameter("rock",ROCK)
	_slate.set_shader_parameter("molten",_stage==FORGE)
	_slate.set_shader_parameter("salt",_stage==SALT)
	_slate.set_shader_parameter("tint",Color(["c6e0f8","8cacc9","e5b290","bed8dd","86bfec","96787e"][_stage]))
	for key in ["stone","slab","ridge"]:
		_meshes[key] = _mineral(false)
	_meshes.crystal = _mineral(true)
	if _stage == SALT:
		var pool := PlaneMesh.new()
		pool.size = Vector2.ONE
		var water := ShaderMaterial.new()
		water.shader = BRINE
		water.set_shader_parameter("grain",ROCK)
		pool.material = water
		_meshes.pool = pool
	if _stage == COPPER:
		var ore: ArrayMesh = _meshes.slab.duplicate()
		var vein: ShaderMaterial = _slate.duplicate()
		vein.set_shader_parameter("ore",true)
		ore.surface_set_material(0,vein)
		_meshes.ore = ore
	var lode: ArrayMesh = _meshes.ridge.duplicate()
	var quartz: ShaderMaterial = _slate.duplicate()
	quartz.set_shader_parameter("quartz",true)
	lode.surface_set_material(0,quartz)
	_meshes.lode = lode
	_meshes.beam = _timber()
	var palette := {"pitch":"090f17","iron":"34404a","bolt":"a99a7c","salt":"b7cbcf",
		"timber":"98552c","coal":"f44612"}
	for key: String in palette:
		var box := BoxMesh.new()
		var mat := _paint(Color(palette[key]))
		if key == "bolt":
			mat.roughness = .22
			mat.metallic = .28
		if key == "coal":
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = .62
		if key == "pitch":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if key == "salt":
			mat.roughness = .48
			mat.emission_enabled = true
			mat.emission = Color("#1b3037")
			mat.emission_energy_multiplier = .32
		box.material = mat
		_meshes[key] = box
	var coals := BoxMesh.new()
	var fire := ShaderMaterial.new()
	fire.shader = SMELTER
	fire.set_shader_parameter("noise_map",ROCK)
	coals.material = fire
	_meshes.fire = coals
	var wheel := CylinderMesh.new()
	wheel.height = 1
	wheel.radial_segments = 12
	wheel.material = _paint(Color("#353435"))
	_meshes.wheel = wheel
	var glow := QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = HALO
	glow.material = material
	_meshes.halo = glow


# Offset polygon rings make planes of broken slate with a brighter chipped lip.
# The same topology, with a tapered cap, gives the quartz distinct facets.
func _mineral(quartz: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := _paint(Color.WHITE)
	if quartz:
		mat.emission_enabled = true
		mat.emission = Color("#075676")
		mat.emission_energy_multiplier = .52
		mat.roughness = .22
	var n := 6 if quartz else 7
	var rings := []
	for j in range(3):
		var ring := PackedVector3Array()
		for i in range(n):
			var angle := TAU * i / n
			var radius: float = .5 if quartz else _rng.randf_range(.44,.62) * [1.0,.88,.65][j]
			var y: float = [-.50,.15,.34][j]
			var lean := 0.0
			if not quartz:
				y += _rng.randf_range(-.085,.085) + .115*cos(angle)
				lean = .074 * j
			ring.append(Vector3(radius*cos(angle)+lean,y,radius*sin(angle)))
		rings.append(ring)
	var colors := ["09395a","0784a2","29c9da","bcffff"] if quartz else ["18212f","3d5065","586c82","798797"]
	for i in range(n):
		var k := (i+1)%n
		var tint := _rng.randf_range(.70,1.12)
		for j in range(2):
			var a: Vector3 = rings[j][i]
			var b: Vector3 = rings[j][k]
			var c: Vector3 = rings[j+1][k]
			var d: Vector3 = rings[j+1][i]
			var low := Color(colors[j]) * tint
			var high := Color(colors[j+1]) * tint
			_face(surface,a,b,c,low,low,high)
			_face(surface,a,c,d,low,high,high)
		var lip := Color(colors[2]) * tint
		_face(surface,Vector3(0 if quartz else .146,.63 if quartz else .49,.02),
			rings[2][i],rings[2][k],Color(colors[3]),lip,lip)
	surface.set_material(mat if quartz else _slate)
	return surface.commit()


func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	surface.set_normal((c-a).cross(b-a).normalized())
	surface.set_color(ca)
	surface.add_vertex(a)
	surface.set_color(cb)
	surface.add_vertex(b)
	surface.set_color(cc)
	surface.add_vertex(c)


# Split, chamfered edges catch bands of lantern light along the timbers.
func _timber() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := [Vector2(-.46,-.5),Vector2(.38,-.5),Vector2(.5,-.36),
		Vector2(.5,.41),Vector2(.39,.5),Vector2(-.37,.5),Vector2(-.5,.37),Vector2(-.5,-.39)]
	for i in 8:
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i+1)%8]
		var n := Vector3(0,b.y-a.y,a.x-b.x).normalized()
		var shade := .77 if i%2 == 0 else 1.
		for j in 6:
			var u: int = [0,1,1,0,1,0][j]
			var point := b if j in [2,4,5] else a
			st.set_color(Color(shade,shade,shade))
			st.set_normal(n)
			st.set_uv(Vector2(float(u),(.28 if point == b else .04)+i*.19))
			st.add_vertex(Vector3(float(u)-.5,point.x,point.y))
		for k in [-1,1]:
			var tint := Color("bba798")
			_face(st,Vector3(.5*k,0,0),Vector3(.5*k,a.x,a.y),Vector3(.5*k,b.x,b.y),tint,tint,tint)
	var wood := _paint(Color("b48c6f"),WOOD)
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(wood)
	return st.commit()


func _decorate(region: Dictionary) -> void:
	for room: String in region.rooms:
		var p: Vector3 = region.rooms[room]
		if region.packs.has(room):
			_arena(region,p,room)
			_landmark(region,p,room)
		elif room == "entrance":
			_landmark(region,p-Vector3.RIGHT*.91,room)
		elif room != "exit":
			var post := p + Vector3(-.96,0,-2.12)
			if _clear(region,post,1.0):
				_reserve(post,.39,.34)
				_support(post,1.94)
				_place("wood",post+Vector3(.28,1.85,0),Vector3(1.15,.15,.21))
				_lantern(post+Vector3(.65,1.41,0))
			var vein := p + Vector3(1.4,0,-2.05)
			if _clear(region,vein,1.44):
				_deposit(vein,1.03)
	for cell: Vector2i in _ground:
		var d: float = _ground[cell]
		var p := Vector3(cell.x+.5,0,cell.y+.5)
		# Tall silhouettes only on the far side of a path. Leave the foreground low
		# on bends and beside the rear rank, where a tall side wall hides a hero.
		var back: bool = _ground.get(cell+Vector2i.DOWN*2,10.0) < 0
		if back:
			for step in range(1,5):
				if float(_ground.get(cell+Vector2i(roundi(step*.29),-step),10.0)) < 0:
					back = false
					break
			for room: String in region.packs:
				var delta: Vector3 = p-region.rooms[room]
				if absf(delta.x)<5.15 and delta.z > -2.8:
					back = false
					break
		if d > 0 and d < 1.55 and back:
			var z := _wall_limit(p,1.45)
			if z < p.z:
				# Behind a doorway only the solid outer wall remains.
				if _clear(region,Vector3(p.x,0,z),1.65):
					_place("ridge",Vector3(p.x,-.17,z),Vector3(2.12,6.8,1.73),.06)
			else:
				_cliff(p)
		elif d > 1.55 and d < 3.3 and back:
			p.z = _wall_limit(p,2.45)
			if _clear(region,p,2.31):
				_place("ridge",p,Vector3(3.5,6,2.8),_rng.randf_range(.3,.9))
		elif d > -1.31 and d <= -.54 and _wall_limit(p,.57) == p.z:
			for i in range(4):
				var size := _rng.randf_range(.065,.265)
				var pos := p + Vector3(_rng.randf_range(-.5,.5),.015,_rng.randf_range(-.5,.5))
				_place("stone",pos,Vector3(size,size*.54,size*1.3),_rng.randf()*TAU)


func _reserve(p: Vector3, width: float, depth: float) -> void:
	_recesses.append(Rect2(p.x-width,p.z-depth,2*width,depth+.48))


func _wall_limit(p: Vector3, clearance: float) -> float:
	var z := p.z
	for space in _recesses:
		if space.grow(clearance).has_point(Vector2(p.x,p.z)):
			z = minf(z,space.position.y-clearance)
	return z


func _cliff(p: Vector3) -> void:
	var h := _rng.randf_range(2.8,4.2)
	var angle := _rng.randf_range(-.44,.47)
	_place("ridge",p+Vector3(0,-.42,0),Vector3(2.45,h*2.04,2.2),angle)
	for j in range(3):
		var at := p+Vector3(_rng.randf_range(-.57,.57),-.17,.53+j*.11)
		var scale_y := h * _rng.randf_range(.43,1.10)
		_place("slab",at,Vector3(_rng.randf_range(.42,1.06),scale_y,.85),angle+.12*j,_rng.randf_range(-.24,.17))
	if _stage == SALT:
		for j in range(3):
			_place("salt",p+Vector3(.21*j,-.15,.21*j),Vector3(1.06,h*(1.19-.32*j),1.08),angle*.4)
	elif _stage == COPPER and _rng.randf() < .35:
		_place("ore",p+Vector3(.03,.32,.64),Vector3(.96,2.44,1.24),angle,-.23)


func _landmark(region: Dictionary, p: Vector3, room: String) -> void:
	# Prefer the far bank, and shift along it when a fork cuts through a prop.
	var anchor := p + Vector3(-1.50,0,-3.36)
	var found := false
	for x in [-1.50,-.6,.48,1.43]:
		anchor.x = p.x+x
		if _stage == SHAFT:
			anchor.z = p.z-3.82
		if _clear(region,anchor,3.32 if _stage==SHAFT else 2.47):
			found = true
			break
	if found:
		_reserve(anchor,1.62,1.10)
		match _stage:
			GATE:
				if room in ["direct","vault"]:
					_storehouse(anchor,room == "vault")
				else:
					_portal(region,anchor)
				var cart := anchor+Vector3(2.34,0,.19)
				if room not in ["direct","vault"] and _clear(region,cart,1.12):
					_reserve(cart,.81,.5)
					_cart(cart)
			SHAFT:
				_hoist(anchor)
			FORGE:
				_furnace(anchor)
			_:
				var scale_by := 3.13 if _stage == VAULT else 2.65
				_deposit(anchor,scale_by if room == "hall" else scale_by*.9)
				var post := anchor+Vector3(-1.73,0,.64)
				_support(post,1.94)
				_lantern(post+Vector3(0,1.36,.29))
	for offset: Vector2 in [Vector2(2.86,-2.6),Vector2(2.59,-3.74),Vector2(-2.53,-2.89)]:
		var flank := p+Vector3(offset.x,0,offset.y)
		if (not found or flank.distance_to(anchor)>3.39) and _clear(region,flank,1.93):
			match _stage:
				GATE, COPPER:
					_quartz_wall(region,flank)
				SHAFT:
					_support(flank,3.14)
					_lantern(flank+Vector3(0,1.74,.32))
				FORGE:
					_deposit(flank,1.46)
					_place("iron",flank+Vector3(0,.15,-.93),Vector3(1.36,5.74,1.23))
					_place("banner",flank+Vector3(0,1.67,-.29),Vector3(.91,1.91,.046))
					_place("brass",flank+Vector3(0,1.6,-.25),Vector3(.36,.36,.035),0,PI/4)
				SALT:
					_deposit(flank,2.07)
				VAULT:
					_deposit(flank,2.36)
			if _stage not in [FORGE,VAULT,COPPER]:
				_light(flank+Vector3(0,1.16,.62),Color("#4aceff"),1.65,4.45)
			break


func _support(p: Vector3, h: float) -> void:
	_place("wood",p+Vector3.UP*h*.5,Vector3(.32,h,.36))
	for y in [.21,h-.30]:
		_place("iron",p+Vector3.UP*y,Vector3(.36,.16,.40))
		_place("bolt",p+Vector3(0,y,.208),Vector3(.064,.064,.04),0,.785)


func _storehouse(p: Vector3, treasure: bool) -> void:
	for side in [-1,1]:
		_support(p+Vector3(1.47*side,0,0),2.18)
	_place("wood",p+Vector3(0,2.16,0),Vector3(3.35,.19,.34))
	for j in range(5):
		_place("wood",p+Vector3(0,.22+j*.4,-.29),Vector3(3.04,.37,.14))
	var metal := "brass" if treasure else "iron"
	for i in range(3):
		var box := p+Vector3(-.88+.96*(i%2),1.08 if i == 2 else .36,.23)
		_place("wood",box,Vector3(.90,.71,.76))
		for side in [-1,1]:
			_place(metal,box+Vector3(.34*side,0,0),Vector3(.09,.73,.79))
			_place("bolt",box+Vector3(.34*side,.19,.41),Vector3(.042,.045,.024))
		_place("timber",box+Vector3(0,.02,.40),Vector3(.84,.083,.06),0,.64)
	_place("banner",p+Vector3(.96,1.39,.08),Vector3(.65,1.34,.045))
	_place("brass",p+Vector3(.96,1.36,.12),Vector3(.25,.25,.04),0,PI/4)
	_lantern(p+Vector3(.07,1.58,.37))


func _quartz_wall(region: Dictionary, p: Vector3) -> void:
	# A diagonal vein runs through several overlapping shelves. Tuck its foot
	# behind the combatants and let the high end meet the rear wall.
	for i in range(-2,4):
		var q := p+Vector3(i*.62,.06,-.89+i*.21)
		if not _clear(region,Vector3(q.x,0,q.z),1.48):
			continue
		var h := 1.9+i*.65
		_place("ridge",q+Vector3(.1,0,-.82),Vector3(2.48,7.44,1.95),.12,-.07)
		_place("ore" if _stage == COPPER else "lode",q,Vector3(1.62,h*2.22,1.32),.15,-.28)
		_place("slab",q+Vector3(.31,-.24,.39),Vector3(1.15,h*(1.47+.49*cos(2.9*i)),.89),.26,-.26)
		_place("slab",q+Vector3(-.15,-.13,.76),Vector3(.98,h*(.75+.38*sin(i*4.)),.76),.33,-.24)
	if _stage == COPPER:
		_cart(p+Vector3(-.26,0,.07))
		_light(p+Vector3(0,1.25,.76),Color("#ffa461"),2.61,5.)
		return
	for i in range(4):
		_place("crystal",p+Vector3(-.63+i*.14,.18,.13),Vector3(.13,.67-.09*i,.16),.16*i,.4-.32*i)


func _portal(region: Dictionary, p: Vector3) -> void:
	_reserve(p,1.98,2.05)
	# Looking past the splayed posts, each successive frame is recessed
	# into the mountain. The path under the arch stays at ground level.
	_place("pitch",p+Vector3(0,1.36,-1.94),Vector3(3.38,2.8,.24))
	_place("ridge",p+Vector3(-.46,-.05,-1.89),Vector3(2.43,4.8,1.18),.73,-.1)
	for j in range(4):
		_place("block",p+Vector3(-.18,.051*j,-.43-.314*j),Vector3(2.45-.22*j,.08,.32))
	_place("wood",p+Vector3(0,2.15,-.94),Vector3(3.42,.32,2.37))
	_place("beam",p+Vector3(.04,1.41,-1.28),Vector3(2.27,.12,.18),.06,.04)
	for i in range(2,-1,-1):
		var span := 1.77-.32*i
		var h := 2.46-.33*i
		var at := p+Vector3(-i*.14,0,.24-1.06*i)
		var width := .395-.065*i
		for side in [-1,1]:
			var pillar := at+Vector3(span*side,h*.50,-.22*side)
			_place("beam",pillar,Vector3(h*1.16,width,width*1.23),0,PI*.5+.135*side)
			_place("beam",pillar+Vector3(-.46*side,.23*h,-.12),Vector3(1.58-.17*i,width*.58,width*.79),0,.91*side)
			var outer := pillar+Vector3(.66*side,-h*.5,-.72)
			if _clear(region,outer,1.25):
				_place("ridge",outer,Vector3(1.51,6.26,1.71),.3,-.09)
			if i == 0:
				for y in [-1.02,.72]:
					var pos := pillar+Vector3(-.135*side*y,y,0)
					_place("iron",pos,Vector3(.46,.178,.54),0,.135*side)
					_place("bolt",pos+Vector3(0,0,.284),Vector3(.088,.085,.052),0,.72)
				var foot := pillar+Vector3(.4*side,-1.32,.16)
				if side == -1 and _clear(region,foot,.92):
					_place("slab",foot,Vector3(.87,1.63,.92),.15,-.17)
		_place("beam",at+Vector3(0,h,0),Vector3(span*2+.89,width,width*1.38),.126,.06)
		if i == 0:
			_place("beam",at+Vector3(.22,h+.268,.04),Vector3(3.93,.15,.43),.118,.041)
			_place("beam",at+Vector3(-.63,h+.02,.31),Vector3(2.92,.205,.15),.122,.117)
			for side in [-1,1]:
				_place("iron",at+Vector3(1.45*side,h+.054*side,-.18*side),Vector3(.17,.51,.71),.12,.09)
	_lantern(p+Vector3(-1.52,1.59,1.03))
	_lantern(p+Vector3(1.42,1.81,.44),false)
	var inner := p+Vector3(.19,.83,-1.12)
	_place("light",inner,Vector3(.132,.216,.132))
	_place("iron",inner+Vector3.UP*.34,Vector3(.025,.51,.025))
	for side in [-1,1]:
		_place("iron",inner+Vector3.UP*.115*side,Vector3(.194,.043,.194))
	_place("halo",inner,Vector3.ONE*1.48)
	_light(p+Vector3(.21,.84,-.93),Color("#ff9434"),1.86,1.95)
	_light(p+Vector3(1.28,1.54,.99),Color("#ffad53"),2.76,4.65)


func _light(at: Vector3, tint: Color, energy: float, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.10
	add_child(lamp)
	_lamps.append(lamp)


func _lantern(p: Vector3, lit := true) -> void:
	_place("light",p,Vector3(.237,.35,.237))
	_place("iron",p+Vector3.UP*.38,Vector3(.034,.42,.034))
	_place("iron",p+Vector3(0,.57,-.18),Vector3(.058,.062,.44))
	for s in [-1,1]:
		_place("iron",p+Vector3.UP*.197*s,Vector3(.34,.068,.34))
		for t in [-1,1]:
			_place("iron",p+Vector3(s*.126,0,t*.126),Vector3(.028,.355,.028))
	_place("brass",p+Vector3.UP*.257,Vector3(.21,.06,.21))
	_place("halo",p,Vector3.ONE*2.7)
	if lit:
		_light(p+Vector3(0,.10,.63),Color("#ffab54"),3.86,6.44)


func _cart(cart: Vector3) -> void:
	_place("iron",cart+Vector3.UP*.41,Vector3(1.34,.15,.86))
	for side in [-1,1]:
		for x in [-1,1]:
			_place("wheel",cart+Vector3(.45*x,.219,.4*side),Vector3(.45,.13,.45),PI/2,PI/2)
			_place("brass",cart+Vector3(.45*x,.235,.47*side),Vector3(.125,.125,.05))
		for j in range(3):
			_place("wood",cart+Vector3(0,.54+.149*j,.409*side),Vector3(1.43,.14,.068))
		_place("iron",cart+Vector3(.68*side,.73,0),Vector3(.085,.53,.92))
		_place("brass",cart+Vector3(.52*side,.7,.45),Vector3(.074,.52,.052))
	for i in range(12):
		_place("ore" if _stage == COPPER else "stone",cart+Vector3(_rng.randf_range(-.57,.57),.87,_rng.randf_range(-.29,.29)),
			Vector3(.36,_rng.randf_range(.22,.53),.4),i)


func _deposit(p: Vector3, h: float) -> void:
	_reserve(p,.56*h,.52)
	match _stage:
		COPPER:
			for i in range(7):
				var k := (i-3)/3.
				var height := h*(.76+.37*k+.16*cos(3.76*i))
				var at := p+Vector3(k*.53*h,.15,-.16-.09*cos(i))
				_place("ore",at,Vector3(.39*h,1.79*height,.66*h),.16*sin(i),-.21)
				_place("ore",at+Vector3(0,-.18,.31*h),Vector3(.29*h,height*.69,.36*h),i,-.32)
			_light(p+Vector3(0,h*.79,.89),Color("#ffb56e"),1.41,4.)
		SALT:
			_place("pool",p+Vector3(0,.018,.06),Vector3(h*1.32,1,h*.72),.18)
			for i in range(20):
				var a := i*TAU/20
				var at := p+Vector3(cos(a)*.62,0,-sin(a)*.35)*h
				var height := .07+maxf(0,sin(a))*(.35+.53*absf(sin(i*2.6)))
				_place("salt",at,Vector3(.22,height,.21)*h,a*.27,.08*cos(a))
				_place("salt",at+Vector3(.08,0,-.06),Vector3(.24,height*.64,.27)*h,-a*.19)
		FORGE:
			for i in range(11):
				var theta := i*2.4
				var size := 1.-i*.063
				var at := p+Vector3(sin(theta)*.54,0,cos(theta)*.47)
				_place("ridge",at,Vector3(.52,.45,.51)*size,theta)
				_place("coal",at+Vector3(.01,.09*size,.03),Vector3(.27,.12,.25)*size,theta,.48)
			_place("fire",p+Vector3.UP*.08,Vector3(.81,.13,.73))
			_place("halo",p+Vector3.UP*.24,Vector3.ONE*1.82)
			_light(p+Vector3.UP*.67,Color("#ff5616"),2.7,3.74)
		_:
			for i in range(7):
				var k := (i-3)*.333
				var height := h*(1.-.54*absf(k))*_rng.randf_range(.71,1.13)
				var at := p+Vector3(.35*k*h,height*.33,.20*sin(i*3.65))
				_place("crystal",at,Vector3(h*.18,height,h*.20),.16*sin(i*2.),-k*.76)
			if _stage == VAULT:
				_light(p+Vector3(0,.94,.7),Color("#32dcff"),2.45,5.4)


func _hoist(p: Vector3) -> void:
	_shafts.append(Vector2(p.x,p.z))
	_reserve(p,2.02,1.51)
	# Suspension, cross-bracing and a planked landing around the cutout.
	for i in range(-5,6):
		_place("beam",p+Vector3(i*.394,.055,1.52),Vector3(.78,.115,.377),PI/2,.025*sin(i*9.))
	for side in [-1,1]:
		_place("beam",p+Vector3(1.39*side,-1.1,.11),Vector3(3.42,.27,.32),0,PI*.5)
		_place("beam",p+Vector3(.94*side,2.17,.05),Vector3(1.08,.18,.24),0,-side*.76)
		_place("beam",p+Vector3(.32*side,1.01,.62),Vector3(1.21,.086,.096),0,side*1.01)
		for i in range(17):
			_place("iron",p+Vector3(.68*side,1.59+i*.103,.21),Vector3(.093,.087,.084),0,.78)
	_place("beam",p+Vector3(0,2.85,0),Vector3(3.77,.24,.48))
	for s in [-1,1]:
		_support(p+Vector3(1.36*s,0,0),2.57)
		_place("iron",p+Vector3(.68*s,1.54,.21),Vector3(.063,2.09,.063))
		for z in [-.4,.4]:
			_place("iron",p+Vector3(.68*s,1,z+.21),Vector3(.083,1.25,.083))
	_place("wood",p+Vector3(0,2.57,0),Vector3(3.47,.29,.46))
	for s in [-1,1]:
		_place("iron",p+Vector3(1.17*s,.058,.36),Vector3(.13,.11,1.82))
		_place("wood",p+Vector3(0,.058,.36+.86*s),Vector3(2.49,.12,.14))
		for i in range(4):
			_place("bolt",p+Vector3(s*(.16+i*.277),.126,1.22),Vector3(.054,.025,.064))
	_light(p+Vector3(0,.32,.47),Color("#54cfff"),2.32,3.4)
	for y in [.42,1.52]:
		_place("wood",p+Vector3(0,y,.21),Vector3(1.52,.13,.95))
	for y in [.61,.83]:
		_place("wood",p+Vector3(0,y,.61),Vector3(1.42,.17,.069))
	_place("wheel",p+Vector3(0,2.53,.26),Vector3(.68,.24,.68),PI/2,PI/2)
	_place("brass",p+Vector3(0,2.53,.39),Vector3(.18,.18,.09),0,.78)
	for i in range(4):
		_place("bolt",p+Vector3(0,2.53,.39),Vector3(.57,.036,.04),0,PI*i/4)
	_lantern(p+Vector3(-1.36,1.68,.32))


func _furnace(p: Vector3) -> void:
	_place("iron",p+Vector3(0,1.12,-.23),Vector3(3.53,2.29,.79))
	_place("fire",p+Vector3(0,.73,.19),Vector3(2.1,1.46,.06))
	for s in [-1,1]:
		_place("block",p+Vector3(1.18*s,.29,.24),Vector3(.48,.58,.52))
		_place("iron",p+Vector3(1.53*s,1.67,-.15),Vector3(.36,3.3,.66))
	for i in range(9):
		_place("iron",p+Vector3((i-4)*.214,.26,.295),Vector3(.053,.53,.05))
	_place("iron",p+Vector3(0,.43,.295),Vector3(2.07,.07,.11))
	for i in range(13):
		var a := i*PI/12
		var v := Vector3(cos(a),sin(a),0)
		_place("block",p+Vector3(0,.58,.22)+v*1.19,Vector3(.48,.3,.49),0,a)
	_place("halo",p+Vector3(0,.83,.43),Vector3.ONE*4.4)
	_light(p+Vector3(0,1.14,.85),Color("#ff6d19"),4.6,6.92)
