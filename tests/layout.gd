extends SceneTree

const Main = preload("res://game/main.tscn")
const Store = preload("res://game/profile_store.gd")
const Characters = preload("res://game/characters.gd")
const Dungeons = preload("res://game/dungeons.gd")

var failures := 0
var checks := 0
var page := ""
var screen := Vector2.ZERO


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1200, 800)
	await process_frame
	for lang in ["en", "nb"]:
		var game = Main.instantiate()
		game.profile_path = "user://layout_%s_%d.cfg" % [lang, OS.get_process_id()]
		var profile := Store.fresh()
		profile.party = Characters.starter_party()
		for i in profile.party.size():
			profile.party[i].name = "W".repeat(31) + str(i)
		profile.gold = 123456789
		profile.stock = {"falcon":2, "iron":1}
		Dungeons.start(profile, "deep", 3, 0, 1234, 0.0)
		Dungeons.advance(profile, 999999)
		profile.xp = 19000
		profile.prestige = 5
		Store.write(profile, game.profile_path)
		root.add_child(game)
		TranslationServer.set_locale(lang)
		await process_frame
		screen = game.size
		game._close_character_sheet()
		game._set_log_visible(true)
		await inspect(game._game_ui, "main")
		game._offer_prestige()
		await popup(game.get_node("PrestigeConfirmation"), "prestige")
		game._show_credits()
		await popup(game.get_child(-1), "credits")
		game._sound._show_mixer()
		await popup(game._sound._dialog, "mixer")
		game._mode.select(1)
		game._sync_profile()
		await inspect(game._game_ui, "campaign")
		game._mode.select(0)
		game._sync_profile()
		game._show_training(true)
		await inspect(game._game_ui, "training")
		game._show_training(false)
		game._open_character_setup()
		var w = game._setup
		for step in 8:
			w._pick_step(step)
			await inspect(w, "setup" + str(step))
			for key in w._groups:
				w._open_group(key)
				await inspect(w, key)
		w.focus_member(2, 1)
		for key in w._groups:
			w._open_group(key)
			await inspect(w, key)
		w.focus_member(1)
		await inspect(w, "fromsheet")
		for resolution in [Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(1200, 800)]:
			root.size = resolution
			await process_frame
			screen = game.size
			await inspect(w, "resized " + str(resolution))
		w._choose.pressed.emit()
		await inspect(w, "preset")
		w._cancel.pressed.emit()
		w._open_strategy()
		for i in 4:
			w._editor._switch(i)
			await inspect(w._editor, "strategy" + str(i))
		w._close_strategy(false)
		game._close_character_setup()
		game._open_character_sheet(1)
		for i in 5:
			game._character_sheet._pick_tab(i)
			await inspect(game._character_sheet, "sheet" + str(i))
		game._close_character_sheet()
		game._open_book()
		for i in 6:
			game._book.select_tab(i)
			await inspect(game._book, "book" + str(i))
		for i in game._book._areas.size():
			game._book.show_area(i)
			await inspect(game._book, "enemy" + str(i))
		game._book.queue_free()
		game._camp()
		var camp = game.get_node("CampHub")
		for section in [camp._buildings, camp._challenges, camp._profiles, camp._codex, camp._guide, camp._gm]:
			camp._show_page(section)
			await inspect(camp, str(section.get_method()))
		camp._switch(2)
		await popup(camp.get_child(-1), "slot")
		camp.queue_free()
		game._open_guild()
		game._guild_board._example()
		await inspect(game._guild_board, "guild")
		game._close_guild()
		game._open_ledger(true)
		for shop in [false, true]:
			game._ledger._switch(shop)
			await inspect(game._ledger, "shop" + str(shop))
		game._close_ledger()
		game._open_ledger(false)
		await inspect(game._ledger, "report")
		game._close_ledger()
		Dungeons.start(game._profile, "deep", 0, 0, 9181, Time.get_unix_time_from_system())
		game._sync_profile()
		game._tick()
		await inspect(game._game_ui, "active")
		game._open_character_setup()
		await inspect(game._setup, "planning")
		game._close_character_setup()
		game._open_character_sheet()
		game._character_sheet._pick_tab(4)
		await inspect(game._character_sheet, "gear")
		game._close_character_sheet()
		game._view_controls.toggle()
		await inspect(game._view_controls._screen, "cinema")
		game.free()
	print("Layout checks: %d views, %d failures" % [checks, failures])
	quit(int(failures > 0))


func popup(dialog: Window, title: String) -> void:
	await process_frame
	checks += 1
	if not Rect2i(Vector2i.ZERO, Vector2i(screen)).encloses(Rect2i(dialog.position, dialog.size)):
		failures += 1
		push_error(title + " exceeds the viewport")
	dialog.hide()


func inspect(view: Control, title: String) -> void:
	page = TranslationServer.get_locale() + " " + title
	for i in 3:
		await process_frame
	checks += 1
	if not view.is_visible_in_tree():
		failures += 1
		push_error(page + " did not open")
		return
	walk(view, Rect2(Vector2.ZERO, screen))


# Check actual geometry after wrapping and translation, including the header
# outside each scroll area. Only vertical overflow is intentional.
func walk(node: Control, bounds: Rect2) -> void:
	if not node.is_visible_in_tree():
		return
	var rect := node.get_global_rect()
	if rect.has_area() and not bounds.grow(1).encloses(rect):
		failures += 1
		push_error("%s: %s outside %s at %s" % [page, rect, bounds, node.get_path()])
		return
	if node is ScrollContainer:
		if node.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			rect.position.y -= node.scroll_vertical
			rect.size.y = maxf(rect.size.y, node.get_v_scroll_bar().max_value)
		if node.get_v_scroll_bar().visible:
			rect.size.x -= node.get_v_scroll_bar().size.x
	for child in node.get_children():
		if child is Control:
			walk(child, rect)
