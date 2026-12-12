extends RefCounted

const Locations = preload("res://game/locations.gd")

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/mine_layout.json"))
static var rooms := _load_rooms()
static var _paths := _load_paths()
static var _other_maps := _load_locations()


static func positions(location: String) -> Dictionary:
	return _other_maps[location].rooms if _other_maps.has(location) else rooms


static func walk(from_room: String, to_room: String, start: Vector3, finish: Vector3,
		location := Locations.MINE) -> PackedVector3Array:
	var points := _path(from_room, to_room, location).duplicate()
	points[0] = start
	points[-1] = finish
	return points


static func length(points: PackedVector3Array) -> float:
	var metres := 0.0
	for index in range(1, points.size()):
		metres += points[index - 1].distance_to(points[index])
	return metres


static func travel_seconds(from_room: String, to_room: String, location := Locations.MINE,
		stops := {}) -> int:
	var points := _path(from_room, to_room, location) if stops.is_empty() else walk(
		from_room, to_room, stops[from_room], stops[to_room], location)
	var speed := 1.8 if from_room == "quiet" or to_room == "quiet" else 2.4
	return ceili(length(points) / speed)


static func _load_rooms() -> Dictionary:
	var positions := {}
	for room: String in _data.rooms:
		var point: Array = _data.rooms[room]
		positions[room] = Vector3(point[0], 0, point[1])
	return positions


static func _load_paths() -> Dictionary:
	var routes := {}
	for room: String in rooms:
		routes[room] = {}
	for connection: Dictionary in _data.connections:
		var start: String = connection.from
		var finish: String = connection.to
		var points := PackedVector3Array([rooms[start]])
		for point: Array in connection.turns:
			points.append(Vector3(point[0], 0, point[1]))
		points.append(rooms[finish])
		routes[start][finish] = points
		var reverse := points.duplicate()
		reverse.reverse()
		routes[finish][start] = reverse
	return routes


static func _path(from_room: String, to_room: String, location: String) -> PackedVector3Array:
	var paths: Dictionary = _other_maps[location].paths if _other_maps.has(location) else _paths
	return paths[from_room][to_room]


static func _load_locations() -> Dictionary:
	var maps := {}
	for location: Dictionary in Locations.catalog:
		var stops := {}
		var paths := {}
		for room: String in location.rooms:
			var point: Array = location.rooms[room]
			stops[room] = Vector3(point[0], point[1], point[2])
			paths[room] = {}
		for edge: String in location.turns:
			var names := edge.split("-")
			var points := PackedVector3Array([stops[names[0]]])
			for point: Array in location.turns[edge]:
				var step := Vector3(point[0], point[1], point[2])
				if not step.is_equal_approx(points[-1]):
					points.append(step)
			points.append(stops[names[1]])
			paths[names[0]][names[1]] = points
			var reverse := points.duplicate()
			reverse.reverse()
			paths[names[1]][names[0]] = reverse
		maps[location.id] = {"rooms": stops, "paths": paths}
	return maps
