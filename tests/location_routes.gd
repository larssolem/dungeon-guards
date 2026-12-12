extends SceneTree

const Setup = preload("res://game/expedition_setup.gd")
const Characters = preload("res://game/characters.gd")
const Locations = preload("res://game/locations.gd")
const Layout = preload("res://game/mine_layout.gd")
const View = preload("res://game/mine_view.gd")
const Expedition = preload("res://game/expedition.gd")
const Adventures = preload("res://game/adventures.gd")
const ProfileStore = preload("res://game/profile_store.gd")
const MASK := 1 << 18

var _failures := 0


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	_require(Locations.catalog.size() == 10, "ten authored locations")
	var mine := View.new()
	root.add_child(mine)
	await process_frame
	var ids := {}
	var maps := [{"id": Locations.MINE, "kind": "cave", "quest": Adventures.DEFAULT}] + Locations.catalog
	for location: Dictionary in maps:
		var id: String = location.id
		_require(not ids.has(id), "location ids are unique")
		ids[id] = true
		_require(Adventures.validated(location.quest) == location.quest, id + ": valid adventure")
		if id != Locations.MINE:
			_check_shared_materials(id)
		mine.set_location(id)
		for mesh in mine._scenery.find_children("*", "MeshInstance3D", true, false):
			_add_collision(mesh, mine._scenery)
		await physics_frame
		await physics_frame
		var rooms := Layout.positions(id)
		for edge: String in location.get("turns", {}):
			var names := edge.split("-")
			var start: Vector3 = rooms[names[0]]
			var finish: Vector3 = rooms[names[1]]
			if Expedition.ENEMIES.has(location.quest.direct_trial):
				if names[0] == "direct":
					start += View.HERO_FIGHT_OFFSET
				if names[1] == "direct":
					finish += View.HERO_FIGHT_OFFSET
			_check_route(mine, id + " " + edge, Layout.walk(names[0], names[1], start, finish, id))
		if location.kind == "house":
			_check_storeys(mine, location)
		elif location.has("cover"):
			_check_ambush(mine, location)
		_check_variants(mine, location)
		_check_formation(mine, location)
		_check_simulation(location)
	mine.free()
	await _check_selection()
	print("Location checks: %d failures" % _failures)
	quit(1 if _failures else 0)


func _add_collision(mesh: MeshInstance3D, scene: Node3D) -> void:
	var parent := mesh.get_parent()
	while parent != scene:
		if String(parent.name) in ["Objective", "SignalLit", "Facade", "ShaftGate", "RescueGate"]:
			return
		parent = parent.get_parent()
	var body := StaticBody3D.new()
	body.collision_layer = MASK
	body.collision_mask = 0
	mesh.add_child(body)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.mesh.create_trimesh_shape()
	body.add_child(shape)


func _check_route(mine: Node3D, name: String, points: PackedVector3Array) -> void:
	var space := mine.get_world_3d().direct_space_state
	for index in range(points.size() - 1):
		var a := points[index]
		var b := points[index + 1]
		var delta := b - a
		var side := Vector3(-delta.z, 0, delta.x).normalized()
		for height in [.32, .68]:
			for width in [-.14, 0.0, .14]:
				var offset: Vector3 = side * width + Vector3.UP * height
				var obstruction := space.intersect_ray(PhysicsRayQueryParameters3D.create(a + offset, b + offset, MASK))
				if not obstruction.is_empty():
					_require(false, "%s hits %s at %s" % [name, obstruction.collider.get_parent().name, obstruction.position])
					return
		var intervals := maxi(1, ceili(delta.length() / .16))
		for interval in range(intervals + 1):
			var point := a.lerp(b, float(interval) / intervals)
			var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * .16, point - Vector3.UP * .20, MASK)
			if space.intersect_ray(query).is_empty():
				_require(false, "%s lacks floor at %s" % [name, point])
				return


func _check_storeys(mine: Node3D, location: Dictionary) -> void:
	var levels: int = location.stairs.size() + 1
	_require(mine._floor_groups.size() == levels, location.id + ": exported storeys")
	mine.show_position("entrance", "entrance", 0, "fighter")
	_require(mine._facade.visible, location.id + ": facade visible in yard")
	mine.show_position("crossing", "crossing", 0, "fighter")
	_require(not mine._facade.visible, location.id + ": indoor cutaway")
	for node in mine._floor_groups:
		if node.name != &"Level0":
			_require(not node.visible, location.id + ": lower floor remains readable")
	var high := false
	for step in range(101):
		mine.show_position("quiet", "goal", float(step) / 100.0, "rogue")
		high = high or mine._hero.position.y >= float(location.rooms.goal[1]) - .05
	_require(high, location.id + ": animated route reaches the top floor")


func _check_ambush(mine: Node3D, location: Dictionary) -> void:
	var trial: String = location.quest.direct_trial
	_require(not mine._canopies.is_empty(), location.id + ": tree crowns exported individually")
	mine.show_position("crossing", "direct", .55, "fighter", trial)
	_require(not mine._enemies[trial].visible, location.id + ": attacker concealed on approach")
	mine.show_position("crossing", "direct", .90, "fighter", trial)
	_require(mine._enemies[trial].visible, location.id + ": attacker emerges at the encounter")


func _check_simulation(location: Dictionary) -> void:
	for choice in [["rogue", "careful", "quiet"], ["fighter", "bold", "direct"]]:
		var success := {}
		for seed_value in range(100):
			var run := Expedition.simulate(location.quest, choice[0], choice[1], 1, [], seed_value, 100.0, "", location.id)
			if run.success and run.events.any(func(event): return event.room == choice[2]):
				success = run
				break
		_require(not success.is_empty(), "%s: can complete %s" % [location.id, choice[1]])
		if not success.is_empty():
			_require(success.location == location.id and success.events.back().room == "entrance",
				location.id + ": route returns to the entrance")
			var stops := Setup.rooms(location.id, success.setup)
			_require(success.events[1].at == Layout.travel_seconds("entrance", "crossing", location.id, stops),
				location.id + ": timeline uses this map's distances")


func _check_variants(mine: Node3D, location: Dictionary) -> void:
	var id: String = location.id
	var combat := Expedition.ENEMIES.has(location.quest.direct_trial)
	var setup_keys := {}
	var entrances := {}
	var encounters := {}
	var conditions := {}
	var found := {}
	var edges := ["entrance-crossing", "crossing-quiet", "crossing-direct", "quiet-goal", "direct-goal"]
	var space := mine.get_world_3d().direct_space_state
	for seed_value in range(180):
		var setup := Setup.for_seed(id, seed_value)
		entrances[setup.rooms.entrance] = true
		encounters[setup.rooms.direct] = true
		conditions[setup.condition.name] = true
		var bonus: Dictionary = setup.get("bonus", {})
		if not bonus.is_empty():
			found[bonus.id] = true
		var key := [setup.rooms.entrance, setup.rooms.direct, setup.rooms.goal, setup.get("captive"), bonus.get("id")]
		if setup_keys.has(key):
			continue
		setup_keys[key] = true
		var stops := Setup.rooms(id, setup)
		if combat:
			stops.direct += View.HERO_FIGHT_OFFSET
			_check_route(mine, "%s patrol %s" % [id, setup.enemy], PackedVector3Array([stops.direct, setup.enemy]))
		if setup.has("captive"):
			_check_route(mine, "%s captive %s" % [id, setup.captive], PackedVector3Array([setup.captive, stops.goal]))
		for edge: String in edges:
			var names := edge.split("-")
			var path := Layout.walk(names[0], names[1], stops[names[0]], stops[names[1]], id)
			_check_route(mine, "%s variant %s" % [id, edge], path)
		if not bonus.is_empty():
			var position: Vector3 = bonus.position
			var ray := PhysicsRayQueryParameters3D.create(position + Vector3.UP * .14, position - Vector3.UP * .20, MASK)
			_require(not space.intersect_ray(ray).is_empty(), "%s find has ground at %s" % [id, position])
	_require(entrances.size() >= 2 and encounters.size() >= 2, id + ": multiple entry and encounter positions")
	_require(conditions.size() >= 3 and found.size() == 2, id + ": conditions and bonus can vary")
	_check_reward(id, location.quest)


func _check_formation(mine: Node3D, location: Dictionary) -> void:
	var party := Characters.starter_party()
	var routes := [
		["entrance", "crossing", ""],
		["crossing", "quiet", "entrance"],
		["quiet", "goal", "crossing"],
		["goal", "quiet", "direct"],
		["crossing", "direct", "entrance"],
		["direct", "goal", "crossing"],
		["goal", "direct", "quiet"],
		["crossing", "entrance", "direct"],
	]
	var world := mine.get_world_3d().direct_space_state
	for route in routes:
		mine.set_party(party, 0, route[2], [16, 17, 18, 19])
		for i in range(17):
			mine.show_position(route[0], route[1], float(i) / 16, "rogue", location.quest.direct_trial)
			var visible_count := 0
			for member in mine._party_models:
				if not member.visible:
					continue
				visible_count += 1
				var at: Vector3 = member.position
				var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * .11, at - Vector3.UP * .24, MASK)
				if world.intersect_ray(query).is_empty():
					_require(false, "%s party lacks floor on %s → %s at %s" % [location.id, route[0], route[1], at])
					mine.set_party([], 0, "", [])
					return
			_require(visible_count == 3, location.id + ": three followers render in formation")
	mine.set_party([], 0, "", [])


func _check_reward(id: String, adventure: Dictionary) -> void:
	var successes := {}
	var failed_bonus := false
	for seed_value in range(180):
		var run := Expedition.simulate(adventure, "fighter", "bold", 1, [], seed_value, 100.0, "", id)
		var bonus_id: String = run.setup.get("bonus", {}).get("id", "")
		if bonus_id.is_empty():
			continue
		var bonus_count: int = run.events.filter(func(event): return event.has("bonus")).size()
		if run.success:
			successes[bonus_id] = true
			var bonus: Dictionary = Setup.BONUSES[bonus_id]
			_require(bonus_count == 1 and run.gold == 11 + bonus.gold and run.xp == 12 + bonus.xp,
				id + ": one find affects the payout")
			var profile := {"run": run, "gold": 0, "xp": 0}
			_require(Expedition.resolve(profile, 100.0 + run.duration), id + ": bonus payout resolves")
			_require(not Expedition.resolve(profile, 101.0 + run.duration), id + ": no repeated bonus payout")
		else:
			failed_bonus = true
			_require(bonus_count == 0 and run.gold == 3 and run.xp == 1, id + ": retreat never pays the find")
		if successes.size() == 2 and failed_bonus:
			break
	_require(successes.size() == 2 and failed_bonus, id + ": both finds and retreat exercised")


func _check_selection() -> void:
	var path := "user://locations-test-%d.cfg" % OS.get_process_id()
	var game = load("res://game/main.tscn").instantiate()
	game.profile_path = path
	root.add_child(game)
	await process_frame
	game._setup._cards.rogue.pressed.emit()
	game._setup._recruit.pressed.emit()
	game._setup._apply.pressed.emit()
	_require(game._site_choice.item_count == 11, "selector includes original mine")
	game._site_choice.select(8)
	game._site_choice.item_selected.emit(8)
	_require(game._profile.location == "mollehuset" and game._world._location == "mollehuset", "selector switches playable scene")
	game._depart.pressed.emit()
	_require(game._site_choice.disabled and game._profile.run.location == "mollehuset", "active run locks and stores its location")
	var snapshot: Dictionary = game._profile.run.setup.duplicate(true)
	_require(not snapshot.is_empty(), "new run persists its rolled setup")
	game.free()
	var restored = load("res://game/main.tscn").instantiate()
	restored.profile_path = path
	root.add_child(restored)
	await process_frame
	_require(restored._profile.run.location == "mollehuset" and restored._world._location == "mollehuset",
		"reopened run keeps the location")
	_require(restored._profile.run.setup == snapshot and restored._world._rooms.entrance == snapshot.rooms.entrance,
		"reopened run uses the same rolled points and conditions")
	var older: Dictionary = restored._profile.duplicate(true)
	older.run.erase("setup")
	older.run.erase("enemy_hp")
	_require(ProfileStore.write(older, path) == OK, "store an older in-flight run")
	restored.free()
	var legacy = load("res://game/main.tscn").instantiate()
	legacy.profile_path = path
	root.add_child(legacy)
	await process_frame
	_require(legacy._world._rooms.entrance == Layout.positions("mollehuset").entrance and not legacy._conditions.visible,
		"older runs use the original map positions")
	legacy.free()
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(path+".bak")


func _require(value: bool, message: String) -> void:
	if not value:
		_failures += 1
		push_error(message)

func _check_shared_materials(id: String) -> void:
	var scene := load("res://art/models/locations/"+id+".glb").instantiate() as Node3D
	var expected := {"Earth":"rock_face_04","Peat":"rock_face_04","Rock":"rock_face_04","Timber":"wood_planks","Stone":"stone_floor"}
	if Locations.get_location(id).kind == "forest":
		expected.erase("Earth")
	var seen := {}
	for mesh in scene.find_children("*","MeshInstance3D",true,false):
		for i in range(mesh.mesh.get_surface_count()):
			var material: Material = mesh.get_active_material(i)
			if material and expected.has(material.resource_name):
				var path := "res://art/models/locations/%s_diff.png" % expected[material.resource_name]
				_require(material.albedo_texture != null and material.albedo_texture.resource_path == path,id+" "+material.resource_name)
				seen[material.resource_name] = true
	_require(seen.has_all(["Rock","Timber"]),id+" uses shared rock and timber")
	scene.free()
