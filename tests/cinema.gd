extends SceneTree

const Main = preload("res://game/main.tscn")
const Store = preload("res://game/profile_store.gd")
const Characters = preload("res://game/characters.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Expedition = preload("res://game/expedition.gd")
const Notice = preload("res://game/reward_notice.gd")
const Art = preload("res://game/area_atmosphere.gd")
const Map = preload("res://game/dungeon_map.gd")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _run() -> void:
	var profile := Store.fresh()
	profile.party = Characters.starter_party()
	profile.character = profile.party[0]
	var path := "user://cinema_%d.cfg" % OS.get_process_id()
	var now := Time.get_unix_time_from_system()
	Dungeons.start(profile,"deep",0,0,9181,now)
	check(Store.write(profile,path) == OK,"test profile")
	var main = Main.instantiate()
	main.profile_path = path
	root.add_child(main)
	await process_frame
	await process_frame
	check(tr("Kino · F8") == "Cinema · F8" and tr("Nivåøkning") == "Level up","translated controls")
	var view = main._view_controls
	var world = main._world
	for lang in ["nb","en"]:
		TranslationServer.set_locale(lang)
		await process_frame
		await process_frame
		check(view._frame.get_global_rect().encloses(view._bar.get_global_rect()),"controls within frame "+lang)
		check(main._game_ui.get_combined_minimum_size().x <= 1200,"HUD width "+lang)
	check(world.camera_turn == 0 and world.camera_zoom == 0,"session defaults")
	for i in 7:
		view.command(KEY_E)
		view.command(KEY_PLUS)
	check(world.camera_turn == 4 and world.camera_zoom == 4,"upper limits")
	for i in 10:
		view.command(KEY_Q)
		view.command(KEY_MINUS)
	check(world.camera_turn == -4 and world.camera_zoom == -4,"lower limits")
	view.command(KEY_0)
	view.command(KEY_E)
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	view._frame.gui_input.emit(wheel)
	check(world.camera_zoom == 1 and world.camera_turn == 1,"wheel zoom")
	world.set_region(Map.generate("keep",4,72))
	check(world.camera_turn == 1 and world.camera_zoom == 1,"new room preserves preferences")
	main._tick()
	world._snap_camera = true
	world._focus_camera(true,false,world._hero.position,{},0.)
	var angle: Vector3 = world._camera_rig.rotation_degrees
	var size: float = world._camera.size
	world._snap_camera = true
	world._focus_camera(true,false,world._hero.position,{"boss_action":true,"phase":2},.32)
	check(world._camera.size < size,"temporary zoom")
	world._snap_camera = true
	world._focus_camera(true,false,world._hero.position,{},0.)
	check(world._camera_rig.rotation_degrees.is_equal_approx(angle) and is_equal_approx(size,world._camera.size),"boss framing returns")
	main._set_log_visible(true)
	var key := InputEventKey.new()
	key.keycode = KEY_F8
	key.pressed = true
	main._unhandled_key_input(key)
	await process_frame
	check(view.cinema and not main._game_ui.visible and view._screen.is_visible_in_tree(),"cinema keeps live texture")
	check(view._viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS and view._viewport.size == root.size,"full resolution")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		frame.resize(24,16)
		var tones := {}
		for x in range(2,22):
			for y in range(2,14):
				tones[frame.get_pixel(x,y).to_html()] = true
		check(tones.size() > 32,"cinema displays rendered scene")
	check(view._screen.get_global_rect().encloses(view._exit.get_global_rect()),"exit fits")
	view._exit.pressed.emit()
	await process_frame
	check(main._activity.visible and main._game_ui.visible and world.camera_zoom == 1,"restore HUD")
	check(view._frame.get_global_rect().encloses(view._bar.get_global_rect()),"controls fit")
	main._open_ledger(false)
	main._unhandled_key_input(key)
	check(not view.cinema,"no camera shortcut behind ledger")
	main._close_ledger()
	view.command(KEY_F8)
	var run := Expedition.simulate_party(profile.adventure,profile.party,"careful",1,[],9181,now-1000.)
	run.xp = 1200
	run.success = true
	main._profile.dungeon = {}
	main._profile.run = run
	main._mode.select(1)
	main.profile_path = "user://missing_%d/test.cfg" % OS.get_process_id()
	main._tick()
	check(main._profile.xp == 0 and main._rewards.shown == 0 and main._retry_save_at > Time.get_ticks_msec(),"save failure")
	main.profile_path = path
	main._retry_save_at = 0
	main._tick()
	check(main._profile.xp == 1200 and main._rewards.shown == 1 and view.cinema,"committed in cinema")
	main._tick()
	check(main._rewards.shown == 1 and main._profile.xp == 1200,"no duplicate payouts")
	key.keycode = KEY_ESCAPE
	main._unhandled_key_input(key)
	check(not view.cinema and main._game_ui.visible,"escape")
	main.free()
	main = Main.instantiate()
	main.profile_path = path
	root.add_child(main)
	check(main._world.camera_zoom == 0 and not main._view_controls.cinema,"restart resets camera")
	check(main._rewards.shown == 0 and main._profile.xp == 1200,"restart does not repeat rewards")
	main.free()
	var notice := Notice.new()
	root.add_child(notice)
	notice.committed({"level":1,"end":5,"finds":3,"stages":1,"steps":32},true)
	check(notice.shown == 0,"offline batch held")
	notice.committed({"level":5,"end":6,"finds":0,"steps":1},false)
	check(notice.shown == 1 and notice._row.get_child_count() == 4,"offline summary")
	notice.free()
	var sales := profile.duplicate(true)
	sales.autosell = true
	var sold: String = Characters.Loot.ITEMS.keys().filter(func(id): return Characters.Loot.ITEMS[id].get("tier",0) == 1)[0]
	sales.stock[sold] = 1
	var receipt := {"finds":0}
	Dungeons._collect(sales,{"drops":[sold,"ore"],"events":[{"text":""}]},false,receipt)
	check(receipt.finds == 1 and sales.stock[sold] == 1 and sales.stock.ore == 1,"only kept finds")
	var reference := profile.duplicate(true)
	for i in 36:
		var until: float = profile.run.started_at + profile.run.duration
		var rewards := {"finds":0}
		Dungeons.advance(profile,until,1,rewards)
		Dungeons.advance(reference,until,1)
		check(reference == profile,"unchanged simulation")
		if reference.last_run.get("success",false) == false:
			check(not rewards.has("routes") and not rewards.has("stages"),"no false victory")
	for theme in Map.AREAS:
		check(Art.FLOORS[theme].size() == Map.AREAS[theme].size(),"area count")
		for stage in Map.AREAS[theme].size():
			var air := Art.new()
			air.populate({"hall":Vector3.ZERO},theme,stage,9181)
			check(air.multimesh.instance_count >= 22,"ambient batch")
			air.free()
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("Cinema, camera, rewards and atmosphere: ", "FAILED" if failed else "OK")
	quit(int(failed))
