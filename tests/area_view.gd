extends SceneTree

const View = preload("res://game/mine_view.gd")
const Locations = preload("res://game/locations.gd")
const Map = preload("res://game/dungeon_map.gd")
const Air = preload("res://game/area_atmosphere.gd")
const Seal = preload("res://game/trail_seal.gd")
var failed := false
var count := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _verify(view: View, id: String, generated: bool) -> void:
	count += 1
	var batches := 0
	var emblems := 0
	for item in view._scenery.get_children():
		if item is Air:
			batches += 1
			check(item.multimesh.instance_count >= 22 * view._rooms.size(),id+" moving details")
		if item is Seal:
			emblems += 1
			check(item.mesh.get_surface_count() == 1,id+" inlay")
	check(batches == 1 and emblems == int(generated),id+" no stale scene details")
	for room in view._rooms:
		view._snap_camera = true
		view.show_position(room,room,0,"fighter")
		var lights: Array = view._scenery._lamps if generated else view._site_lights
		check(lights.filter(func(light): return light.visible).size() <= 6,id+" light budget")
		check(view._camera_rig.global_transform.is_finite(),id+" valid camera")


func _run() -> void:
	var view := View.new()
	root.add_child(view)
	_verify(view,"mine",false)
	for site in Locations.adventures:
		if site.number > 10:
			view.set_region(Locations.Campaign.floor_for(site).region)
		else:
			view.set_location(site.id)
		_verify(view,site.id,site.number > 10)
		await process_frame
	for theme in Map.AREAS:
		for stage in Map.AREAS[theme].size():
			view.set_region(Map.generate(theme,stage,9181))
			_verify(view,theme+str(stage),true)
			await process_frame
	check(count == 122,"101 locations and 21 stages")
	view.free()
	print("Area view checks: ",count," ", "FAILED" if failed else "OK")
	quit(int(failed))
