extends SceneTree

const MineLayout = preload("res://game/mine_layout.gd")
const MineView = preload("res://game/mine_view.gd")
const WALL_MASK := 1 << 18
const DOORS := ["ShaftGate", "RescueGate"]

var _failures := 0


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	var mine := MineView.new()
	root.add_child(mine)
	for mesh in mine.find_children("*", "MeshInstance3D", true, false):
		_add_collision_for_static_mesh(mesh, mine)
	await physics_frame
	await physics_frame

	var rooms := MineLayout.rooms
	var fight_spot: Vector3 = rooms.direct + MineView.HERO_FIGHT_OFFSET
	var routes := [
		["entry", "entrance", "crossing", rooms.entrance, rooms.crossing],
		["shaft approach", "crossing", "quiet", rooms.crossing, rooms.quiet],
		["shaft to rescue bay", "quiet", "goal", rooms.quiet, rooms.goal],
		["entrance to watch room", "crossing", "direct", rooms.crossing, fight_spot],
		["watch room to rescue bay", "direct", "goal", fight_spot, rooms.goal],
		["watch room approach after a roadblock", "crossing", "direct", rooms.crossing, rooms.direct],
		["watch room exit after a roadblock", "direct", "goal", rooms.direct, rooms.goal],
	]
	for route in routes:
		var points := MineLayout.walk(route[1], route[2], route[3], route[4])
		_check_route(mine, route[0], points)
		if MineLayout.length(points) < 10.0:
			_failures += 1
			push_error("%s needs a connecting tunnel" % route[0])

	_check_route(mine, "release from the rescue bay", PackedVector3Array([MineView.MINER_CELL, rooms.goal]))
	var space := mine.get_world_3d().direct_space_state
	for pair in [["entrance", "crossing"], ["crossing", "quiet"], ["crossing", "direct"], ["direct", "goal"], ["quiet", "goal"]]:
		var height := Vector3.UP * 0.58
		_check_blocked(space, "%s to %s along the direct sightline" % pair,
			rooms[pair[0]] + height, rooms[pair[1]] + height)
	_check_blocked(space, "wall beside the rescue gate", Vector3(22.75, 0.55, -0.4), Vector3(24.92, 0.55, -0.4))
	for point in [Vector3(-0.5, 0, 4.0), Vector3(8.0, 0, 0.0), Vector3(15.0, 0, 2.4)]:
		var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.12,
			point - Vector3.UP * 0.16, WALL_MASK)
		if not space.intersect_ray(ray).is_empty():
			_failures += 1
			push_error("Walkable floor in solid rock at %s" % point)

	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/mine_layout.json"))
	for branch: Dictionary in layout.dead_ends:
		var branch_points := PackedVector3Array()
		for point: Array in branch.points:
			branch_points.append(Vector3(point[0], 0, point[1]))
		var end := branch_points[-1]
		var heading := (end - branch_points[-2]).normalized()
		branch_points[-1] -= heading * .7
		_check_route(mine, branch.name, branch_points)
		var height := Vector3.UP * 0.6
		_check_blocked(space, branch.name, branch_points[-1] + height, end + height + heading * .85)

	print("Mine route checks: %d failures" % _failures)
	mine.free()
	quit(1 if _failures else 0)


func _add_collision_for_static_mesh(node: MeshInstance3D, mine: Node3D) -> void:
	var parent := node.get_parent()
	while parent != mine:
		if String(parent.name) in DOORS:
			return
		parent = parent.get_parent()
	var scene: Node = node
	while scene.get_parent() != mine:
		scene = scene.get_parent()
	if not scene.scene_file_path.ends_with("/vaktrom.glb"):
		return

	var collider := StaticBody3D.new()
	collider.collision_layer = WALL_MASK
	collider.collision_mask = 0
	node.add_child(collider)
	var shape := CollisionShape3D.new()
	shape.shape = node.mesh.create_trimesh_shape()
	collider.add_child(shape)


func _check_route(mine: Node3D, description: String, points: PackedVector3Array) -> void:
	var space := mine.get_world_3d().direct_space_state
	for index in range(points.size() - 1):
		var start: Vector3 = points[index]
		var finish: Vector3 = points[index + 1]
		var direction := finish - start
		var side := Vector3(-direction.z, 0.0, direction.x).normalized()
		for height in [0.28, 0.68]:
			for width in [-0.15, 0.0, 0.15]:
				var offset: Vector3 = Vector3.UP * height + side * width
				var ray := PhysicsRayQueryParameters3D.create(start + offset, finish + offset, WALL_MASK)
				var hit := space.intersect_ray(ray)
				if not hit.is_empty():
					_failures += 1
					push_error("%s hits %s at %s" % [description, hit.collider.get_parent().name, hit.position])
					return

		var steps := maxi(1, ceili(direction.length() / 0.3))
		for step in range(steps + 1):
			var point := start.lerp(finish, float(step) / steps)
			var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.12,
				point - Vector3.UP * 0.16, WALL_MASK)
			if space.intersect_ray(ray).is_empty():
				_failures += 1
				push_error("%s has no floor at %s" % [description, point])
				return



func _check_blocked(space: PhysicsDirectSpaceState3D, description: String, start: Vector3, finish: Vector3) -> void:
	var ray := PhysicsRayQueryParameters3D.create(start, finish, WALL_MASK)
	if space.intersect_ray(ray).is_empty():
		_failures += 1
		push_error("Missing obstruction along %s" % description)
