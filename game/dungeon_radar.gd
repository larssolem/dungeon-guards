extends Control

const DungeonMap = preload("res://game/dungeon_map.gd")
var _region := {}
var _position := Vector3.ZERO
var _visited := {}
var _traversed := {}
var _last_index := -1


var panel := StyleBoxFlat.new()


func _init() -> void:
	panel.bg_color = Color("#0d171ce0")
	panel.border_color = Color("#857251")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(6)


func track(region: Dictionary, hero: Vector3, events: Array, index: int) -> void:
	if _region != region:
		_region = region
		_last_index = -1
	if index == _last_index and _position.is_equal_approx(hero):
		return
	if index != _last_index:
		_visited.clear()
		_traversed.clear()
		for i in range(index + 1):
			_visited[events[i].room] = true
			if i > 0 and events[i - 1].room != events[i].room:
				_traversed[events[i - 1].room + ":" + events[i].room] = true
		_last_index = index
	_position = hero
	queue_redraw()


func _point(world: Vector3) -> Vector2:
	return Vector2(10 + (world.x - _region.rooms.entrance.x) * (size.x - 20) / DungeonMap.WIDTH,
		size.y * .5 + world.z * (size.y - 14) / 42.0)


func _draw() -> void:
	if _region.is_empty():
		return
	draw_style_box(panel,Rect2(Vector2.ZERO,size))
	for key: String in _region.paths:
		var points := PackedVector2Array()
		for v: Vector3 in _region.paths[key]:
			points.append(_point(v))
		var seen := _traversed.has(key)
		draw_polyline(points,Color("#97d3ac" if seen else "#617779"),2.5,true)
	for key: String in _region.rooms:
		var point := _point(_region.rooms[key])
		var color := Color("#df9277" if _region.packs.has(key) else "#c8bc9f")
		if _visited.has(key):
			color = Color("#81d5b8")
		draw_circle(point,3.0,color,true,-1,true)
		if key == "hall" and _region.packs.hall[0].has("boss"):
			draw_circle(point,6,Color("#f2c57d"),false,1.3,true)
	var marker := _point(_position)
	draw_circle(marker,5.2,Color("#0d171c"),true,-1,true)
	draw_circle(marker,3.7,Color("#ffee9c"),true,-1,true)
