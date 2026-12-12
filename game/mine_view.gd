extends Node3D

const Positions = preload("res://game/combat_positions.gd")
const PartyLife = preload("res://game/party_life.gd")
const CompanionView = preload("res://game/companion_view.gd")
const EnemyMotion = preload("res://game/enemy_motion.gd")
const PartyRoute = preload("res://game/party_route.gd")
const Motion = preload("res://game/party_motion.gd")

const DungeonMap = preload("res://game/dungeon_map.gd")
const Atmosphere = preload("res://game/area_atmosphere.gd")
const MineTerrain = preload("res://game/mine_terrain.gd")
const Terrain = preload("res://game/dungeon_terrain.gd")
const MonsterPack = preload("res://game/monster_pack.gd")
const Setup = preload("res://game/expedition_setup.gd")
const MineLayout = preload("res://game/mine_layout.gd")
const Locations = preload("res://game/locations.gd")
const Expedition = preload("res://game/expedition.gd")
const Models = preload("res://game/models.gd")
const VAKTROM = preload("res://art/models/vaktrom.glb")
const CONTACT_SHADOW = preload("res://game/contact_shadow.gdshader")
const OVERVIEW_PITCH := -57.0
const COMBAT_PITCH := -39.0
const SHAFT_PITCH := -69.0
const ENEMY_SPOT := Setup.MINE_ENEMY
const HERO_FIGHT_OFFSET := Setup.HERO_FIGHT_OFFSET
const MINER_CELL := Setup.MINE_CAPTIVE

var _region := {}
var _monsters: MonsterPack
var _location := ""
var _scenery: Node3D
var _location_data: Dictionary
var _rooms: Dictionary
var _run_setup := {}
var _captive_spot := MINER_CELL
var _objective_origin := Vector3.ZERO
var _find_models := {}
var _find: Node3D
var _snap_camera := true
var _world_environment: Environment
var _sun: DirectionalLight3D
var _site_lights: Array[OmniLight3D] = []
var _mine_materials := {}
var _floor_groups: Array[Node3D] = []
var _canopies: Dictionary[Node3D, AABB] = {}
var _facade: Node3D
var _objective: Node3D
var _signal_light: Node3D
var _enemy_spot := ENEMY_SPOT
var _enemy_poses := {}
var _shaft_gate: Node3D
var _rescue_gate: Node3D
var _shaft_gate_height := 0.0
var _rescue_gate_height := 0.0

var _companions := CompanionView.new()
var _history := []
var _history_size := -1
var _event_index := -1
var _snapshot_index := -1
var _clock := 0.
var _life := []
var _homes := []
var _direct_combat := false
var _entry := {}
var _exit := {}
var _steps := []
var _party := []
var _party_models: Array[Node3D] = []
var _party_poses: Array[AnimationPlayer] = []
var _battle_front := 0
var _lead := 0
var _prior_room := ""
var _party_hp := []
var _routes: Array[PartyRoute] = []
var _route_key := []
var _hero: Node3D
var _hero_body: Node3D
var _hero_rig: Skeleton3D
var _hero_pose: AnimationPlayer
var _hero_legs: Array[Node3D] = []
var _hero_arm: Node3D
var _arm_rest := 0.0
var _hero_cache := {}
var _last_build := ""
var _last_origin := ""
var _enemies: Dictionary = {}
var _effects := preload("res://game/combat_effects.gd").new()
var _enemy_label: Label3D
var _miner: Node3D
var _camera: Camera3D
var _camera_rig: Node3D
var _camera_size := 6.8
var camera_turn := 0
var camera_zoom := 0


func _ready() -> void:
	var world := WorldEnvironment.new()
	_world_environment = Environment.new()
	world.environment = _world_environment
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#101719")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#b4c3b5")
	world.environment.ambient_light_energy = 0.35
	add_child(world)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, -33, 0)
	_sun.light_color = Color("#e9dbbd")
	_sun.light_energy = 0.33
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 33.0
	_sun.shadow_normal_bias = .83
	_sun.shadow_bias = .265
	add_child(_sun)

	_camera_rig = Node3D.new()
	_camera_rig.position = MineLayout.rooms.entrance + Vector3.UP * .35
	_camera_rig.rotation_degrees = Vector3(OVERVIEW_PITCH, -19, 0)
	add_child(_camera_rig)
	_camera = Camera3D.new()
	_camera.position.z = 20
	_camera.far = 55
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.current = true
	_camera_rig.add_child(_camera)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()


	_hero = Node3D.new()
	add_child(_hero)
	_contact_shadow(_hero, .94)
	add_child(_effects)
	add_child(_companions)
	_enemy_label = Label3D.new()
	_enemy_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_enemy_label.font_size = 27
	_enemy_label.pixel_size = 0.008
	_enemy_label.outline_size = 8
	_enemy_label.modulate = Color("#ffc698")
	_enemy_label.no_depth_test = true
	add_child(_enemy_label)
	for id in ["guard", "cave_rat", "bandit"]:
		var model := Models.instance(id, 1.08 if id == "cave_rat" else 0.90)
		model.position = ENEMY_SPOT
		model.visible = false
		add_child(model)
		_contact_shadow(model, 0.74 if id == "cave_rat" else 0.81)
		_enemies[id] = model
		if id != "cave_rat":
			_enemy_poses[id] = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_miner = Models.instance("miner", 0.72)
	_miner.rotation.y = -0.37
	add_child(_miner)
	_create_finds()
	set_location(Locations.MINE)
	show_position("entrance", "entrance", 0, "rogue")


func set_location(id: String) -> void:
	if id == _location:
		return
	_clear_site(id)
	_load_site(id)


func _clear_site(id: String) -> void:
	_prior_room = ""
	_history = []
	_event_index = -1
	_companions.seek([],-1)
	_routes.clear()
	_region = {}
	_monsters = null
	if _scenery:
		remove_child(_scenery)
		_scenery.queue_free()
	for light in _site_lights:
		remove_child(light)
		light.queue_free()
	_site_lights.clear()
	_floor_groups.clear()
	_canopies.clear()
	_facade = null
	_objective = null
	_signal_light = null
	_shaft_gate = null
	_rescue_gate = null
	_location = id
	_route_key.clear()
	_run_setup = {}
	_snap_camera = true
	_captive_spot = MINER_CELL
	set_find_visible(false)
	_find = null
	_location_data = {}
	_enemy_label.hide()


func set_region(region: Dictionary) -> void:
	if _region == region:
		return
	var continuing: bool = not _region.is_empty() and _region.theme == region.theme and _region.stage + 1 == region.stage
	_clear_site("dungeon")
	_region = region
	_rooms = region.rooms
	_scenery = MineTerrain.new() if region.theme == "deep" else Terrain.new()
	add_child(_scenery)
	_scenery.build(region)
	var air := Atmosphere.new()
	_scenery.add_child(air)
	air.populate(_rooms,region.theme,region.stage,region.seed,region.get("chapter_site",-1))
	_monsters = MonsterPack.new()
	_scenery.add_child(_monsters)
	_monsters.populate(region)
	_snap_camera = not continuing
	_world_environment.background_color = Color({"deep":"081421","wild":"132526","keep":"1d1922"}[region.theme])
	_world_environment.ambient_light_color = Color({"deep":"a6bcce","wild":"cae0c0","keep":"c0c5dc"}[region.theme])
	_world_environment.ambient_light_energy = .55 if region.theme == "wild" else .49
	_sun.light_color = Color({"deep":"b9d5ec","wild":"fff3d2","keep":"ffede0"}[region.theme])
	_sun.light_energy = .68 if region.theme == "wild" else .55
	_sun.rotation_degrees = Vector3(-52,-33,0)
	if region.theme == "deep":
		_world_environment.background_color = Color("#0c2b3b")
		_world_environment.ambient_light_energy = .32
		_sun.rotation_degrees = Vector3(-56,-132,0)
		_sun.light_energy = .87
	for foe: Node3D in _enemies.values():
		foe.hide()


# Tactics and status messages can share a timestamp with a strike.
# Keep the newest snapshot for the HUD, but replay the action underneath.
static func visual_index(events: Array, index: int) -> int:
	var i := index
	while i >= 0 and events[i].at == events[index].at and events[i].room == events[index].room:
		if events[i].has("companion") or events[i].has("telegraph") or not events[i].get("cue","").is_empty():
			return i
		i -= 1
	return index


func seek_encounter(events: Array, index: int, front: int, snapshot := -1) -> void:
	_battle_front = front
	if not is_same(_history,events) or events.size() != _history_size:
		_route_key.clear()
		_entry.clear()
		_exit.clear()
		for e in events:
			var actor: int = e.get("actor",-1)
			if actor >= 0 and Positions._strike(e,actor):
				var key := [e.room,actor]
				if not _entry.has(key):
					_entry[key] = e.foe
				_exit[key] = e.foe
	_history = events
	_history_size = events.size()
	_event_index = index
	_snapshot_index = snapshot if snapshot >= 0 else index
	_companions.seek(events,index)
	if _monsters:
		_monsters.seek(events,index)
		_enemy_spot = _monsters.focus()


func _load_site(id: String) -> void:
	_sun.rotation_degrees = Vector3(-52,-33,0)
	_location_data = Locations.get_location(id)
	_rooms = MineLayout.positions(id)
	_enemy_label.hide()
	_enemy_spot = ENEMY_SPOT if id == Locations.MINE else _rooms.direct + Vector3(.85, 0, -.1)
	_camera_rig.position = _rooms.entrance + Vector3.UP * .35
	_camera_rig.rotation_degrees = Vector3(OVERVIEW_PITCH, -19, 0)
	_camera.size = _camera_size * (1.0 - camera_zoom * .065)
	var packed: PackedScene = VAKTROM if id == Locations.MINE else load("res://art/models/locations/" + id + ".glb")
	_scenery = packed.instantiate() as Node3D
	add_child(_scenery)
	var air := Atmosphere.new()
	_scenery.add_child(air)
	air.populate(_rooms,_location_data.get("theme","mine"),0,id.hash())
	_world_environment.background_color = Color(_location_data.get("background", "#101719"))
	var kind: String = _location_data.get("kind", "cave")
	_world_environment.ambient_light_color = Color("#d0c8b4") if kind != "cave" else Color("#b4c3b5")
	_world_environment.ambient_light_energy = 0.52 if kind == "forest" else 0.40
	_sun.light_energy = 0.75 if kind == "forest" else 0.49
	_sun.light_color = Color("#f9d7aa") if _location_data.get("theme") == "autumn" else Color("#e9dbbd")
	match _location_data.get("theme"):
		"crystal":
			_world_environment.ambient_light_color = Color("#79b9cb")
			_sun.light_color = Color("#c3e1db")
		"chalk":
			_world_environment.ambient_light_color = Color("#d9e0cf")
			_world_environment.ambient_light_energy = .54
			_sun.light_color = Color("#c8d7cc")
		"basalt":
			_world_environment.ambient_light_color = Color("#8a7b9b")
			_sun.light_color = Color("#eabe97")
			_sun.light_energy = .37
		"marsh":
			_world_environment.ambient_light_color = Color("#b4c6c1")
			_sun.light_color = Color("#bad7d4")
			_sun.light_energy = .55
		"raven":
			_world_environment.ambient_light_color = Color("#a0bea8")
			_sun.light_energy = .43

	if id == Locations.MINE:
		_world_environment.ambient_light_energy = 0.35
		_sun.light_energy = 0.33
		_configure_mine()
	else:
		_floor_groups.assign(_scenery.find_children("Level*", "Node3D", true, false))
		_facade = _scenery.find_child("Facade", true, false)
		_objective = _scenery.find_child("Objective", true, false)
		_objective_origin = _objective.position if _objective else Vector3.ZERO
		_signal_light = _scenery.find_child("SignalLit", true, false)
		for canopy: Node3D in _scenery.find_children("Canopy*", "Node3D", true, false):
			var bounds := AABB()
			for mesh: MeshInstance3D in canopy.get_children():
				var part := mesh.global_transform * mesh.get_aabb()
				bounds = bounds.merge(part) if bounds.has_volume() else part
			if bounds.has_volume():
				_canopies[canopy] = bounds
		for marker in _scenery.find_children("Light*", "Node3D", true, false):
			var color := "#81d9cd" if String(marker.name).begins_with("LightCool") else "#ffbd78"
			_lamp(marker.global_position, color, 0.74, 3.25)


func set_run_setup(snapshot: Dictionary) -> void:
	if _run_setup == snapshot:
		return
	set_find_visible(false)
	_run_setup = snapshot
	_rooms = Setup.rooms(_location, snapshot)
	_enemy_spot = Setup.enemy(_location, _rooms.direct, snapshot)
	_captive_spot = snapshot.get("captive", MINER_CELL)
	if _objective:
		var original: Vector3 = MineLayout.positions(_location).goal
		_objective.position = _objective_origin + (_rooms.goal - original)
	var find: Dictionary = snapshot.get("bonus", {})
	_find = _find_models.get(find.get("id"))
	if _find:
		_find.position = find.position
		_find.show()
	_snap_camera = true


func set_find_visible(shown: bool) -> void:
	if _find:
		_find.visible = shown


func _create_finds() -> void:
	var coins := Node3D.new()
	var notes := Node3D.new()
	add_child(coins)
	add_child(notes)
	var base := BoxMesh.new()
	base.size = Vector3(.30, .085, .25)
	_find_piece(coins, base, Vector3(0, .045, 0), Color("#594134"))
	_find_piece(notes, base, Vector3(0, .045, 0), Color("#5b4637"))
	var coin := CylinderMesh.new()
	coin.height = .028
	coin.top_radius = .067
	coin.bottom_radius = .067
	coin.radial_segments = 10
	for offset in [Vector3(-.065, .097, -.035), Vector3(.061, .097, .052), Vector3(-.036, .117, -.025)]:
		_find_piece(coins, coin, offset, Color("#e3b65f"))
	var paper := BoxMesh.new()
	paper.size = Vector3(.255, .031, .195)
	_find_piece(notes, paper, Vector3(0, .100, 0), Color("#edd4a1"))
	var seal := CylinderMesh.new()
	seal.height = .018
	seal.top_radius = .038
	seal.bottom_radius = .038
	seal.radial_segments = 8
	_find_piece(notes, seal, Vector3(.041, .121, 0), Color("#873f3c"))
	_find_models = {"coins": coins, "notes": notes}
	coins.hide()
	notes.hide()


func _find_piece(container: Node3D, shape: PrimitiveMesh, at: Vector3, color: Color) -> void:
	var piece := MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = .82
	piece.material_override = paint
	piece.mesh = shape
	piece.position = at
	container.add_child(piece)


func _configure_mine() -> void:
	_shaft_gate = _scenery.find_child("ShaftGate", true, false) as Node3D
	_rescue_gate = _scenery.find_child("RescueGate", true, false) as Node3D
	_shaft_gate_height = _shaft_gate.position.y
	_rescue_gate_height = _rescue_gate.position.y
	_tint_environment(_scenery)
	_lamp(Vector3(-15.45, 1.27, 2.94), "#ffc381", 1.15, 3.6)
	_lamp(Vector3(-13.6, 0.99, 0.92), "#f8b274", 0.84, 2.55)
	_lamp(Vector3(-0.30, 1.56, 10.99), "#ffc271", 1.78, 4.0)
	_lamp(Vector3(2.89, 1.56, 10.99), "#ffb169", 1.85, 4.2)
	_lamp(Vector3(25.92, 1.57, 0.82), "#ffc888", 1.1, 3.6)
	_lamp(Vector3(6.55, 0.82, -12.02), "#60d6c4", 1.24, 2.75)
	_lamp(Vector3(24.95, 2.48, -1.25), "#c7dbe9", 0.84, 2.82)
	for fixture in _scenery.find_children("PassageLantern*", "Node3D", true, false):
		_lamp(fixture.global_position, "#ffd1a1", 0.82, 3.1)



func _update_location(complete: bool) -> void:
	var objective_floor_visible := true
	if _facade:
		var outside := _hero.position.z > 4.0 and _hero.position.y < 0.3
		_facade.visible = outside
		var visible_floor := ceili(maxf(0.0, _hero.position.y - .40) / 2.55)
		var goal_floor := roundi(float(_rooms.goal.y) / 2.55)
		objective_floor_visible = visible_floor >= goal_floor
		for floor_node in _floor_groups:
			var floor_number := String(floor_node.name).trim_prefix("Level").to_int()
			floor_node.visible = outside or floor_number <= visible_floor
		for light in _site_lights:
			light.set_meta("floor_visible",outside or light.position.y < (visible_floor + 1) * 2.55)
	if _objective:
		_objective.visible = not complete and objective_floor_visible
	if _signal_light:
		_signal_light.visible = complete and objective_floor_visible


func set_party(members: Array, lead: int, prior: String, hp: Array) -> void:
	if hp.is_empty() and not _history.is_empty():
		seek_encounter([], -1, 0)
	# Compare just the visible properties. A changed item should not recreate
	# every rig, and the caller may edit the same party array in place.
	var rebuild := members.size() != _party.size()
	if not rebuild:
		for i in members.size():
			if members[i].build != _party[i].build or members[i].get("origin","") != _party[i].origin:
				rebuild = true
				break
	if rebuild:
		_route_key.clear()
		for model in _party_models:
			remove_child(model)
			model.queue_free()
		_party_models.clear()
		_party_poses.clear()
		_party = []
		for member: Dictionary in members:
			_party.append({"build":member.build,"origin":member.get("origin","")})
			if members.size() > 1:
				var model := Models.instance(member.build, .96, member.get("origin",""),member)
				add_child(model)
				_contact_shadow(model, .97)
				_party_models.append(model)
				_party_poses.append(model.find_child("AnimationPlayer", true, false) as AnimationPlayer)
	for i in members.size():
		var saved: Dictionary = _party[i]
		var current: Dictionary = members[i]
		if saved.get("kit") != current.get("kit","") or saved.get("armor_kit") != current.get("armor_kit",""):
			_route_key.clear()
			saved.kit = current.get("kit","")
			saved.armor_kit = current.get("armor_kit","")
			if i < _party_models.size():
				Models.equip(_party_models[i],saved.build,saved)
	_lead = lead
	_prior_room = prior
	_party_hp = hp


func _anchor(room: String, trial: String) -> Vector3:
	var center: Vector3 = _rooms[room]
	if _region.is_empty() and room == "direct" and _enemies.has(trial):
		center += HERO_FIGHT_OFFSET
	return center


func _walk(from: String, to: String, a: Vector3, b: Vector3) -> PackedVector3Array:
	if not _region.is_empty():
		return DungeonMap.walk(_region,from,to)
	return MineLayout.walk(from,to,a,b,_location)


func _station(actor: int, room: String, target: int) -> Vector3:
	var focus := _enemy_spot
	var radius := .45
	if _monsters:
		var group: Array = _monsters._packs.get(room,[])
		if group.is_empty():
			return _rooms[room]
		target = clampi(target,0,group.size()-1)
		var item: Dictionary = group[target]
		focus = item.position
		radius = _monsters.contact_radius(target,room)
		if actor < _party.size() and not Positions.melee(_party[actor].build,_party[actor]):
			focus = _rooms[room]+Vector3.RIGHT*2
	return focus+Positions.offset(_party,_battle_front,actor,radius)


func _stage(room: String) -> void:
	_homes.clear()
	_steps.clear()
	var targets := []
	for i in maxi(1,_party.size()):
		var target := [0,0,0.,0.]
		if _monsters and _monsters._packs.get(room,[]).size() > 1 and i < _party.size() and Positions.melee(_party[i].build,_party[i]):
			target = Positions.targets(_history,_event_index,i,room,0)
		targets.append(target)
		_homes.append(_station(i,room,target[0]))
	for i in targets.size():
		var target: Array = targets[i]
		var step := {}
		if target[0] != target[1] and target[3] > target[2]:
			var finish := _station(i,room,target[1])
			var line := Positions.path(_homes[i],finish,_homes,i)
			var start := maxf(target[2],target[3]-maxf(.65,line.total/2.35))
			var axis := -Positions.offset(_party,_battle_front,i,_monsters.contact_radius(target[1],room))
			step = {"path":line,"start":start,"end":target[3],"axis":axis}
		_steps.append(step)


func _stance(i: int) -> Vector3:
	var step: Dictionary = _steps[i]
	if step.is_empty():
		return _homes[i]
	var u := smoothstep(step.start,step.end,_clock)
	step.meters = u*step.path.total
	return step.path.at(step.meters)


func _relocating(i: int) -> bool:
	return i < _steps.size() and not _steps[i].is_empty() and _clock > _steps[i].start and _clock < _steps[i].end


func _move_heading(step: Dictionary) -> Vector3:
	var progress := inverse_lerp(step.start,step.end,_clock)
	var weight := smoothstep(0,.24,minf(progress,1.-progress))
	return _turn(step.axis,step.path.heading(step.meters),weight)


func _down(i: int) -> Dictionary:
	if i < _life.size():
		return _life[i]
	if i < _party_hp.size() and _party_hp[i] <= 0:
		return {"down":1.,"room":"","dead":true}
	return {}


func _fall(actor: Node3D, pose: AnimationPlayer, slot: int, walking: bool, room: String) -> bool:
	var state := _down(slot)
	if state.is_empty():
		var rest_shadow := actor.get_node_or_null("ContactShadow") as MeshInstance3D
		if rest_shadow:
			rest_shadow.position = Vector3.UP*.013
			rest_shadow.scale.z = 1.
		return false
	if walking or (not state.room.is_empty() and state.room != room):
		actor.hide()
		return true
	if not _homes.is_empty():
		var fallen: int = state.get("index",0)
		var target := 0
		if _monsters and fallen < _history.size():
			target = Positions.targets(_history,fallen,slot,room,_history[fallen].get("foe",0))[0]
		actor.position = _station(slot,room,target)
		var focus := _enemy_spot
		if _monsters and target >= 0 and target < _monsters._packs.get(room,[]).size():
			focus = _monsters._packs[room][target].position
		var toward := focus-actor.position
		var body := _hero_body if actor == _hero else actor
		body.rotation.y = atan2(toward.x,toward.z)
	var shadow := actor.get_node_or_null("ContactShadow") as MeshInstance3D
	if shadow:
		var axis := _hero_body.basis.z.normalized() if actor == _hero else Vector3.BACK
		shadow.position = Vector3.UP*.013-axis*.51*state.down
		shadow.scale.z = 1.+state.down*.82
	if pose:
		Motion.fall(pose,slot,_clock,state.down)
	return true


func _formation_position(point: Vector3, actor: int, from: String, to: String, covered: float, distance: float) -> Vector3:
	var blend := minf(2.25 if _direct_combat else 3.2,distance*.5)
	var leave: bool = _region.packs.has(from) if not _region.is_empty() else _direct_combat and from == "direct"
	var arrive: bool = _region.packs.has(to) if not _region.is_empty() else _direct_combat and to == "direct"
	if blend > 0 and leave and covered < blend:
		return _station(actor,from,_exit.get([from,actor],0)).lerp(point,smoothstep(0,blend,covered))
	if blend > 0 and arrive and distance-covered < blend:
		var station := _station(actor,to,_entry.get([to,actor],0))
		var delta := distance-covered
		if _direct_combat:
			# Open the lateral lanes before closing the front-to-back gap.
			point.z = lerpf(station.z,point.z,smoothstep(blend*.32,blend,delta))
		return station.lerp(point,smoothstep(0,blend,delta))
	return point


func _rank(actor: int) -> int:
	var first := _lead if _region.is_empty() else clampi(_battle_front,0,maxi(0,_party.size()-1))
	return 0 if actor == first else actor+int(actor < first)


func _lane_point(actor: int, from: String, to: String, path: PackedVector3Array,
		rear: PackedVector3Array, covered: float, distance: float) -> Vector3:
	var rank := _rank(actor)
	var spacing := 1.21 if _region.is_empty() else 1.12
	var meters := covered-rank*spacing
	if _direct_combat and to == "direct" and distance > 4.:
		# Clear the last bend before spreading out across the room.
		meters += rank*spacing*.55*smoothstep(distance-5.,distance-.75,covered)
	var origin := path[0]
	var point: Vector3
	if meters >= 0:
		point = _walk_passage(path,meters)[0]
	elif not rear.is_empty():
		point = _walk_passage(rear,-meters)[0]
	elif from == "entrance" and _region.is_empty():
		var direction := (path[1]-origin).normalized()
		var side := direction.cross(Vector3.UP).normalized()
		var offset := side*(.86 if rank == 1 else -.86)-direction*.26 if rank < 3 else -direction*1.04
		# Join the line in turn, leaving space at the mouth of the passage.
		point = origin+offset*clampf(-meters/spacing,0,1)
	else:
		point = origin-(path[1]-origin).normalized()*(-meters)
	if _scenery is MineTerrain and from == "entrance" and rank > 0:
		var spread: Vector3 = [Vector3(-1.64,0,.93),Vector3(-1.34,0,-1.14),Vector3(-3.15,0,.03)][rank-1]
		point = (origin+spread+Vector3.RIGHT*covered).lerp(point,smoothstep(0,3.8,covered))
	return _formation_position(point,actor,from,to,covered,distance)


func _prepare_routes(from: String, to: String, trial: String, path: PackedVector3Array, distance: float) -> void:
	var key := [from,to,trial,path,_prior_room,_party.size(),_battle_front,_lead if _region.is_empty() else -1]
	if key == _route_key:
		return
	_route_key = key
	_routes.clear()
	var rear := PackedVector3Array()
	if not _prior_room.is_empty() and _prior_room != from:
		rear = _walk(from,_prior_room,path[0],_anchor(_prior_room,trial))
	for actor in maxi(1,_party.size()):
		_routes.append(PartyRoute.new())
	var samples := maxi(2,ceili(distance/.08))
	for frame in range(samples+1):
		var covered := distance*frame/samples
		var positions := PackedVector3Array()
		for actor in _routes.size():
			positions.append(_lane_point(actor,from,to,path,rear,covered,distance))
		if not _region.is_empty() or (_direct_combat and "direct" in [from,to]):
			# Preserve each slot's side when paths converge near a bend.
			for iteration in 6:
				var clear := true
				for i in positions.size():
					for j in i:
						var diff := positions[i]-positions[j]
						if diff.length() < .94:
							var push := diff.normalized()*(.95-diff.length())*.5
							positions[i] += push
							positions[j] -= push
							clear = false
				if clear:
					break
		for actor in _routes.size():
			_routes[actor].points.append(positions[actor])
	for route in _routes:
		route.bake()


func _travel_heading(route: PartyRoute, meters: float, from: String, to: String) -> Vector3:
	var heading := route.heading(meters)
	if _region.is_empty():
		if to == "direct" and route.total-meters < .72 and _direct_combat:
			return _turn(_enemy_spot-route.points[-1],heading,smoothstep(0,.72,route.total-meters))
		if from == "direct" and meters < .72 and _direct_combat:
			return _turn(_enemy_spot-route.points[0],heading,smoothstep(0,.72,meters))
		return heading
	if _region.packs.has(from) and meters < .8:
		var start: Vector3 = _region.rooms[from]+Vector3.RIGHT*2-route.points[0]
		return _turn(start,heading,smoothstep(0,.8,meters))
	if _region.packs.has(to) and route.total-meters < .8:
		var end: Vector3 = _region.rooms[to]+Vector3.RIGHT*2-route.points[-1]
		return _turn(end,heading,smoothstep(0,.8,route.total-meters))
	return heading


func _update_formation(from: String, to: String, trial: String, progress: float, walking: bool, sneaking: bool) -> void:
	if _party_models.is_empty():
		return
	var origin := _anchor(from,trial)
	var rear := PackedVector3Array()
	var path := PackedVector3Array()
	if not walking:
		var in_pack: bool = not _region.is_empty() and _region.packs.has(from)
		if not in_pack and not _prior_room.is_empty() and _prior_room != from:
			rear = _walk(from,_prior_room,origin,_anchor(_prior_room,trial))
		path = PackedVector3Array([origin,origin+Vector3.RIGHT])
		if from == "entrance" and _region.is_empty():
			path = _walk(from,"crossing",origin,_anchor("crossing",trial))
		if not _region.is_empty() and not _region.packs.has(from) and _rank(_lead) > 0:
			_hero.position = _lane_point(_lead,from,from,path,rear,0.,0.)
			var toward := origin-_hero.position
			_hero_body.rotation.y = atan2(toward.x,toward.z)
	for index in _party_models.size():
		var member := _party_models[index]
		member.visible = index != _lead
		if not member.visible:
			continue
		var direction: Vector3
		var meters := 0.
		if walking:
			var route := _routes[index]
			meters = route.traveled(progress)
			member.position = route.at(meters)
			direction = _travel_heading(route,meters,from,to)
		elif not _homes.is_empty():
			member.position = _stance(index)
			direction = _enemy_spot-member.position
			if _relocating(index):
				direction = _move_heading(_steps[index])
		else:
			member.position = _lane_point(index,from,from,path,rear,0.,0.)
			direction = origin-member.position
			if direction.is_zero_approx():
				direction = Vector3.RIGHT
		member.rotation = Vector3(0,atan2(direction.x,direction.z),0)
		var pose := _party_poses[index]
		if _fall(member,pose,index,walking,from):
			continue
		if pose:
			if walking:
				_sample_walk(pose,meters,sneaking,_routes[index],index)
			elif _relocating(index):
				_sample_walk(pose,_steps[index].meters,false,_steps[index].path,index)
			else:
				Motion.idle(pose,index,_clock)


func show_position(from_room: String, to_room: String, progress: float, build: String,
		trial := "guard", enemy_health := -1, cue := "", cue_time := 0.0,
		rescue := true, rescued := false, connects := true, shaft_open := false, event := {}) -> void:
	var lineage: String = _party[_lead].get("origin","") if _lead >= 0 and _lead < _party.size() else ""
	if build != _last_build or lineage != _last_origin:
		_switch_hero(build,lineage)
	var person: Dictionary = _party[_lead] if _lead >= 0 and _lead < _party.size() else {}
	Models.equip(_hero_body,build,person)
	_direct_combat = _region.is_empty() and _enemies.has(trial)
	var origin := _anchor(from_room, trial)
	var destination := _anchor(to_room, trial)
	var walking := from_room != to_room and progress > 0.0 and progress < 1.0
	var sneaking := from_room == "quiet" or to_room == "quiet"
	var heading := destination - origin
	var path := PackedVector3Array()
	var distance := 0.0
	var covered := 0.0
	_hero.position = origin.lerp(destination, progress)
	if from_room != to_room:
		path = _walk(from_room, to_room, origin, destination)
		distance = MineLayout.length(path)
		# Ease only the first and last half metre. Keep traversal time and
		# the middle of the route synchronized with the expedition clock.
		if walking and distance > .001:
			var edge := minf(.25,.5/distance)
			var u := minf(progress,1.-progress)/edge
			if u < 1.:
				var eased := edge*u*u*(2.-u)
				progress = eased if progress < .5 else 1.-eased
		covered = progress * distance
		if walking and distance > .001:
			_prepare_routes(from_room,to_room,trial,path,distance)
			var route := _routes[_lead]
			var traveled := route.traveled(progress)
			_hero.position = route.at(traveled)
			heading = _travel_heading(route,traveled,from_room,to_room)
		else:
			walking = false
	var at := 0.
	if _event_index >= 0 and _event_index < _history.size():
		at = float(_history[_event_index].get("at",0))
	_clock = float(event.get("at",at))+cue_time
	if _history.is_empty() and _party_hp.is_empty() and cue.is_empty() and not walking:
		_clock = Time.get_ticks_msec()*.001
	_life = PartyLife.sample(_history,_snapshot_index,_clock)
	_hero.show()
	_homes.clear()
	_steps.clear()
	var style := "" if event.has("companion") else Motion.action(build,cue,event,person)
	var stride := covered / (1.03 if sneaking else 1.31)
	_hero_body.position.y = 0.
	if not _hero_pose and walking:
		_hero_body.position.y += absf(sin(stride * TAU)) * (0.027 if sneaking else 0.054)
	_hero_body.rotation.x = 0.16 if sneaking and not _hero_pose else 0.0
	_hero_body.scale.y = _hero_body.scale.x * (0.93 if sneaking and not _hero_pose else 1.0)
	_hero_body.rotation.y = atan2(heading.x, heading.z) if walking else -0.30
	if not walking and not _region.is_empty():
		_hero_body.rotation.y = PI*.5
	elif not walking and not _prior_room.is_empty() and _prior_room != from_room:
		var previous := _walk(from_room,_prior_room,origin,_anchor(_prior_room,trial))
		if previous.size() > 1:
			var incoming := origin-previous[1]
			_hero_body.rotation.y = atan2(incoming.x,incoming.z)
	var in_combat: bool = _region.packs.has(from_room) if not _region.is_empty() else (from_room == "direct" and _enemies.has(trial))
	var reach := 0.0
	var advance := smoothstep(.04,.34,cue_time)*(1.0-smoothstep(.42,.92,cue_time))
	if in_combat and not walking:
		_stage(from_room)
		_hero.position = _stance(_lead)
		if style in ["strike","heavy"]:
			var gap := _hero.position.distance_to(_enemy_spot)
			var limit := Motion.leg_length(_hero_rig)*_hero_body.scale.x*.23 if _hero_rig else .18
			reach = minf(limit,maxf(0.,gap-.91))
			_hero.position = _hero.position.move_toward(_enemy_spot,reach*advance)

		_hero_body.rotation.y = atan2(_enemy_spot.x - _hero.position.x, _enemy_spot.z - _hero.position.z)
	var stride_amplitude := 0.31 if sneaking else 0.52
	var leg_swing := sin(stride * TAU) * stride_amplitude if walking else 0.0
	for index in range(_hero_legs.size()):
		_hero_legs[index].rotation.x = leg_swing if index == 0 else -leg_swing

	var impact := sin(clampf((cue_time - 0.12) * 1.45, 0.0, 1.0) * PI)
	var bow_style := ""
	if _hero_pose and not _fall(_hero,_hero_pose,_lead,walking,from_room):
		if walking:
			_sample_walk(_hero_pose,_routes[_lead].traveled(progress),sneaking,_routes[_lead],_lead)
		elif _relocating(_lead):
			var step: Dictionary = _steps[_lead]
			var toward := _move_heading(step)
			_hero_body.rotation.y = atan2(toward.x,toward.z)
			_sample_walk(_hero_pose,step.meters,false,step.path,_lead)
		elif not style.is_empty() and cue_time < .96:
			_sample(_hero_pose,"strike" if style in ["strike","heavy"] else "idle",cue_time)
			if _hero_rig:
				Motion.perform(_hero_rig,style,cue_time,event)
				bow_style = style
				if reach > 0:
					Motion.lunge(_hero_rig,reach/_hero_body.scale.x,advance)
					var blend := smoothstep(0,.07,cue_time)*(1.-smoothstep(.82,.96,cue_time))
					if blend < 1.:
						Motion.blend_idle(_hero_pose,_hero_rig,blend,_lead,_clock)
		elif cue in ["enemy_attack","hazard"] and connects and cue_time >= .30 and cue_time < .98:
			_sample(_hero_pose, "recoil", cue_time - .30)
		else:
			Motion.idle(_hero_pose,_lead,_clock)
	if _hero_arm:
		_hero_arm.rotation.x = _arm_rest - impact * 1.14 if cue in ["hero_attack", "treatment", "rune_ward", "open", "cover"] else _arm_rest
	var reveal := 1.0
	if _location_data.has("cover") and from_room != "direct":
		reveal = smoothstep(0.72, 0.99, progress) if to_room == "direct" else 0.0
	var fighting := in_combat and not walking
	_update_formation(from_room,to_room,trial,progress,walking,sneaking)
	Models.draw_bow(_hero_body,_hero_rig,bow_style,cue_time)
	_companions.sample(event,cue_time,_hero.position,_enemy_spot,_party_models,_lead,fighting,_homes)
	if _monsters != null:
		_monsters.animate(_companions.action_station, cue_time, impact, connects, _sample)
	else:
		_show_enemy(trial, enemy_health, cue, cue_time, impact, connects, reveal, event)
	var taking_objective := from_room == "goal" and to_room == "goal" and cue_time < .72
	_update_location(rescued and not taking_objective)
	_effects.sample(event,cue_time,build,_hero.position,_enemy_spot,_party_models,_lead,_camera.global_basis.z,_companions.action_origin,
		_monsters.current_boss() if _monsters else _run_setup.get("boss",""),person)
	_focus_camera(fighting, sneaking, origin, event, cue_time)
	if not _canopies.is_empty():
		var foe: Node3D = _enemies.get(trial) if from_room == "direct" or to_room == "direct" else null
		_clear_view_of_figures(foe if foe and foe.visible else null)
	var gate_weight := 1.0 - exp(-14.0 * get_process_delta_time())
	var shaft_target := _shaft_gate_height - (1.38 if shaft_open else 0.0)
	var rescue_target := _rescue_gate_height - (1.53 if rescue and rescued else 0.0)
	if _shaft_gate:
		_shaft_gate.position.y = lerpf(_shaft_gate.position.y, shaft_target, gate_weight)
		_rescue_gate.position.y = lerpf(_rescue_gate.position.y, rescue_target, gate_weight)
	_miner.visible = rescue and _location == Locations.MINE
	_miner.position = _captive_spot
	if rescued and _miner.visible:
		if from_room == "goal" and covered < 1.8:
			_miner.position = _captive_spot.lerp(origin, clampf(inverse_lerp(0.35, 1.8, covered), 0.0, 1.0))
		elif from_room == "entrance":
			_miner.position = origin + Vector3(0.72, 0.0, 0.0)
		elif not path.is_empty():
			var spacing := minf(1.15 + maxf(0.0, (_party.size() - 1) * .84), (distance - covered) * .65)
			if to_room == "entrance":
				spacing = maxf(spacing, .72)
			_miner.position = _walk_passage(path, maxf(0.0, covered - spacing))[0]
		else:
			_miner.position = origin


func _clear_view_of_figures(foe: Node3D) -> void:
	var up_from_body := Vector3.UP * .64
	var towards_camera := _camera.global_transform.basis.z * 12.0
	var hero := _hero.global_position + up_from_body
	for canopy: Node3D in _canopies:
		var bounds := _canopies[canopy]
		var occludes_figure: bool = bounds.intersects_segment(hero + towards_camera, hero) != null
		if not occludes_figure:
			for member in _party_models:
				if member.visible:
					var person := member.global_position + up_from_body
					if bounds.intersects_segment(person + towards_camera, person) != null:
						occludes_figure = true
						break
		if not occludes_figure and foe:
			var threat := foe.global_position + up_from_body
			occludes_figure = bounds.intersects_segment(threat + towards_camera, threat) != null
		canopy.visible = not occludes_figure


func _walk_passage(points: PackedVector3Array, distance: float) -> Array[Vector3]:
	if points.size() < 2:
		return [Vector3.ZERO if points.is_empty() else points[0],Vector3.FORWARD]
	for index in range(points.size() - 1):
		var start := points[index]
		var finish := points[index + 1]
		var length := start.distance_to(finish)
		if length <= 0.0001:
			continue
		if distance <= length:
			# Soften turns without cutting through the wall at a corner.
			var heading := (finish-start).normalized()
			var blend := minf(.44,length*.5)
			if index > 0 and distance < blend:
				var prior := start-points[index-1]
				heading = _turn(prior,heading,.5+.5*smoothstep(0,blend,distance))
			elif index+2 < points.size() and length-distance < blend:
				heading = _turn(heading,points[index+2]-finish,.5*smoothstep(length-blend,length,distance))
			return [start.lerp(finish, distance / length), heading]
		distance -= length
	return [points[-1], points[-1] - points[-2]]


func _turn(a: Vector3, b: Vector3, weight: float) -> Vector3:
	if a.length_squared() < .000001:
		return b
	if b.length_squared() < .000001:
		return a
	var angle := lerp_angle(atan2(a.x,a.z),atan2(b.x,b.z),weight)
	return Vector3(sin(angle),0,cos(angle))


func _switch_hero(build: String, lineage: String) -> void:
	_last_origin = lineage
	if _hero_arm:
		_hero_arm.rotation.x = _arm_rest
	if _hero_body:
		_hero_body.hide()
	var key := [build,lineage]
	if not _hero_cache.has(key):
		if _hero_cache.size() >= 4:
			var oldest: Array = _hero_cache.keys()[0]
			_hero_cache[oldest].queue_free()
			_hero_cache.erase(oldest)
		var model := Models.instance(build,.96,lineage)
		_hero.add_child(model)
		_hero_cache[key] = model
	_hero_body = _hero_cache[key]
	_hero_body.show()
	_hero_rig = _hero_body.find_child("Skeleton3D",true,false) as Skeleton3D
	_hero_pose = _hero_body.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_hero_legs.clear()
	for side in ["LeftLeg*", "RightLeg*"]:
		var leg := _hero_body.find_child(side, true, false) as Node3D
		if leg:
			_hero_legs.append(leg)
	_hero_arm = _hero_body.find_child("RightArm*", true, false) as Node3D
	_arm_rest = _hero_arm.rotation.x if _hero_arm else 0.0
	_last_build = build


func _show_enemy(trial: String, hp: int, cue: String, cue_time: float, impact: float, connects: bool, reveal: float, event := {}) -> void:
	for key: String in _enemies:
		var foe: Node3D = _enemies[key]
		foe.visible = key == trial and reveal > 0.0 and EnemyMotion.visible_at(hp,cue,cue_time)
		if not foe.visible:
			continue
		foe.position = _enemy_spot
		if reveal < 1.0:
			var cover: Array = _location_data.cover
			foe.position = Vector3(cover[0], cover[1], cover[2]).lerp(foe.position, reveal)
		var toward_hero := _hero.position - foe.position
		toward_hero.y = 0.0
		foe.basis = Basis(Vector3.UP,atan2(toward_hero.x,toward_hero.z)) * (1.08 if key == "cave_rat" else .90)
		if cue == "enemy_attack":
			foe.position += toward_hero.normalized() * (0.28 * impact)
		var pose: AnimationPlayer = _enemy_poses.get(key)
		EnemyMotion.sample(foe,foe.get_node("ContactShadow"),pose,_sample,
			cue,cue_time,event,connects,hp == 0,_run_setup.has("boss"))
	var guard := trial != "cave_rat"
	_enemy_label.visible = _enemies.has(trial) and hp != 0 and reveal >= .9 and (_facade == null or (_hero.position.y < 1.0 and not _facade.visible))
	if _enemy_label.visible:
		_enemy_label.position = _enemy_spot + Vector3(0, 1.72 if guard else 1.07, 0)
		var enemy_name: String = _run_setup.get("boss", Expedition.enemy_name(trial, _location))
		_enemy_label.text = "%s · %d HP" % [enemy_name, hp] if hp > 0 else enemy_name


# Session preferences are offsets, never accumulated into the boss animation.
func adjust_camera(turn: int, zoom: int) -> void:
	if turn == 0 and zoom == 0:
		camera_turn = 0
		camera_zoom = 0
	else:
		camera_turn = clampi(camera_turn + turn,-4,4)
		camera_zoom = clampi(camera_zoom + zoom,-4,4)


func _fit_camera() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := maxf(viewport_size.x, 1) / maxf(viewport_size.y, 1)
	_camera_size = maxf(6.8, 10.3 / aspect)
	_camera.size = _camera_size * (1.0 - camera_zoom * .065)


func _focus_camera(fighting: bool, sneaking: bool, origin: Vector3, event: Dictionary, t: float) -> void:
	var weight := 1.0 - exp(-6.0 * get_process_delta_time())
	var target := _hero.position + Vector3.UP * .35
	var target_size := _camera_size * (1.28 if not _region.is_empty() else 1.0)
	var pitch := OVERVIEW_PITCH
	var yaw := -19.0
	if _facade and _hero.position.z > 4.5:
		target += Vector3(0, 1.50, -2.40)
		target_size *= 1.52 if _location == "vakttaarnet" else 1.37
		yaw = 23.0
	if fighting:
		target = (_hero.position + _enemy_spot) * .5 + Vector3.UP * .60
		target_size *= 0.80
		pitch = COMBAT_PITCH
	elif sneaking:
		target += Vector3.UP * .05
		target_size *= 0.85
		pitch = SHAFT_PITCH
	if _party_models.size() > 1:
		target_size *= 1.12
		for member in _party_models:
			if member.visible:
				target += (member.position - _hero.position) * .095
	if fighting and not _region.is_empty():
		target = origin + Vector3(-.08,.88,-.58)
		target_size = _camera_size * .87
		pitch = -41
		yaw = -14
		if _scenery is MineTerrain:
			pitch = -36
			yaw = -21
			target = origin + Vector3(-.08,.68,-.43)
			target_size = _camera_size*.858
	elif _scenery is MineTerrain:
		target_size = _camera_size * 1.08
		target += Vector3(-.59,.2,-.16)
		if origin == _rooms.entrance:
			var departing := smoothstep(0.,4.,origin.distance_to(_hero.position))
			target = (_hero.position+Vector3(-.94,.65,-.47)).lerp(target,departing)
			target_size = lerpf(_camera_size*.845,target_size,departing)
			pitch = lerpf(-36.,pitch,departing)
	if fighting and _companions.visible and _companions.figures.size() >= 3:
		target_size *= 1.14
		pitch -= 8.
	if fighting and event.get("boss_action",false):
		var transition := event.has("phase") or event.has("telegraph")
		var windup := smoothstep(0,.22,t)*(1.0-smoothstep(.43,1.25 if transition else .94,t))
		var strength := windup * (1.0 if transition else (.68 if event.has("special") or event.get("cue") == "enemy_attack" else .24))
		target = target.lerp(_enemy_spot+Vector3.UP,.29*strength)
		target_size *= 1.0-.13*strength
		yaw -= 8.0*strength
		pitch += 7.0*strength
	yaw += camera_turn * 7.5
	target_size *= 1.0 - camera_zoom * .065
	# Keep both impact points in frame even on a narrow display.
	if fighting and (camera_zoom > 0 or camera_turn != 0):
		var axes := Basis.from_euler(Vector3(deg_to_rad(pitch),deg_to_rad(yaw),0)).transposed()
		var size_px := get_viewport().get_visible_rect().size
		var aspect := size_px.x / maxf(1.,size_px.y)
		for point: Vector3 in [_hero.position,_enemy_spot]:
			var local := axes * (point + Vector3.UP * .83 - target)
			target_size = maxf(target_size,2.2 * maxf((absf(local.x)+.75)/maxf(.1,aspect),absf(local.y)+1.))
	# A resumed expedition can skip many rooms, even across adjacent stages.
	# Only blend from the previous view while the new focal point is on screen.
	if _snap_camera or (not _region.is_empty() and _camera_rig.position.distance_to(target) > minf(target_size,_camera.size)*.55):
		weight = 1.0
		_snap_camera = false
	_camera_rig.position = _camera_rig.position.lerp(target, weight)
	_camera_rig.rotation_degrees.x = lerpf(_camera_rig.rotation_degrees.x, pitch, weight)
	_camera_rig.rotation_degrees.y = lerpf(_camera_rig.rotation_degrees.y, yaw, weight)
	_camera.size = lerpf(_camera.size, target_size, weight)
	if _scenery is Terrain:
		_scenery.focus_lights(_camera_rig.position)
	elif not _site_lights.is_empty():
		Terrain.cull_lights(_site_lights,_camera_rig.position)


func _tint_environment(environment: Node3D) -> void:
	var palette := {
		"Worn flagstone": Color("#e2c28b"),
		"Worn mine earth": Color("#ceb184"),
		"Shaft flagstone": Color("#80b6ad"),
		"Wet stone": Color("#7b9d9e"),
		"Old timber": Color("#e3af83"),
		"Fractured slate": Color("#a99c86"),
	}
	for mesh in environment.find_children("*", "MeshInstance3D", true, false):
		for surface in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material != null and palette.has(material.resource_name):
				var material_name := material.resource_name
				if not _mine_materials.has(material_name):
					var tinted := material.duplicate() as StandardMaterial3D
					tinted.albedo_color = palette[material_name]
					_mine_materials[material_name] = tinted
				mesh.set_surface_override_material(surface, _mine_materials[material_name])


func _sample_walk(player: AnimationPlayer, meters: float, sneaking: bool, route: PartyRoute = null, slot := 0) -> void:
	if not player.has_meta("walk_rig"):
		player.set_meta("walk_rig",player.get_parent().find_child("Skeleton3D",true,false))
	var rig := player.get_meta("walk_rig",null) as Skeleton3D
	if not rig or rig.find_bone("foot.L") < 0:
		_sample(player,"walk",fposmod(meters,1.0)*player.get_animation("walk").length)
		return
	var length := Motion.leg_length(rig)
	var stride := length*(1.32 if sneaking else 1.63)
	var scale_factor := rig.global_basis.z.length()
	if route:
		# Fit whole strides to the route so both feet settle at the end.
		stride = route.total/(scale_factor*maxi(1,ceili(route.total/(stride*scale_factor))))
		if stride < .001:
			_sample(player,"idle",0)
			return
	var phase := fposmod(meters/(stride*scale_factor),1.0)
	var weight := smoothstep(0,.44,minf(meters,route.total-meters)) if route else 1.
	_sample(player,"walk",phase*player.get_animation("walk").length)
	Motion.walk(rig,phase,stride,sneaking,route == null)
	if route:
		var lift := length*(.12 if sneaking else .17)*pow(sin(TAU*phase),2)
		if weight < 1.:
			var hip := rig.get_bone_pose_position(0)
			Motion.blend_idle(player,rig,weight,slot,_clock)
			rig.set_bone_pose_position(0,hip)
		route.feet(rig,meters,stride*scale_factor*.5,lift)


func _sample(player: AnimationPlayer, clip: StringName, time: float) -> void:
	if player.assigned_animation != clip:
		player.play(clip)
		player.advance(0.0)
		player.pause()
	var length := player.get_animation(clip).length
	player.seek(clampf(time, 0.0, length), true)


func _lamp(position_in_mine: Vector3, color: String, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = position_in_mine
	light.omni_range = radius
	light.omni_attenuation = 1.55
	light.light_color = Color(color)
	light.light_energy = energy
	if light.light_color.r > light.light_color.b:
		light.set_meta("steady",energy)
	add_child(light)
	_site_lights.append(light)


func _contact_shadow(actor: Node3D, size: float) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size * 0.76)
	var shader := ShaderMaterial.new()
	shader.shader = CONTACT_SHADOW
	var shadow := MeshInstance3D.new()
	shadow.mesh = mesh
	shadow.material_override = shader
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position.y = 0.013
	shadow.name = "ContactShadow"
	actor.add_child(shadow)
	return shadow
