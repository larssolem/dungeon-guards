extends SceneTree

const Main = preload("res://game/main.tscn")
const Characters = preload("res://game/characters.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene = Main.instantiate()
	scene.profile_path = "user://creation_%d.cfg" % OS.get_process_id()
	root.add_child(scene)
	await process_frame
	var workshop = scene._setup
	workshop._cards.warden.pressed.emit()
	workshop._custom.pressed.emit()
	workshop._rename("Tora")
	_check(workshop._drafts[0].build == "warden", "custom starts with previewed class")
	var before: Dictionary = workshop._drafts[0].duplicate(true)
	workshop._tabs[1].pressed.emit()
	var cards := workshop._gallery.get_node("ChoiceCards") as GridContainer
	_check(cards.get_child_count() == Characters.CLASSES.size(), "every class is visible")
	for card: Button in cards.get_children():
		_check(not card.disabled, "can pick " + card.name)
	var search: LineEdit = workshop._gallery.find_children("*","LineEdit",true,false)[0]
	_check(tr(search.placeholder_text) == "Search by name or effect", "English search")
	search.text = "Fighter"
	search.text_changed.emit(search.text)
	_check(cards.get_node("Choice_fighter").visible and not cards.get_node("Choice_warden").visible, "translated search")

	_check(workshop._drafts[0] == before, "comparison leaves draft unchanged")
	var fighter := cards.get_node("Choice_fighter")
	var stats: Dictionary = workshop._preview_stats(before)
	var comparison: String = fighter.get_node("Content").get_child(-1).text
	fighter.pressed.emit()
	_check(workshop._drafts[0].build == "fighter", "class card applies")
	var actual: Dictionary = workshop._preview_stats(workshop._drafts[0])
	_check(comparison.contains("Helse %+d" % (actual.hp - stats.hp)), "preview matches actual HP change")
	_check(workshop._search.text == "Fighter" and not workshop._gallery.find_child("Choice_warden", true, false).visible, "selection retains filter")
	workshop._search.clear()
	workshop._search.text_changed.emit("")
	_check(workshop._gallery.find_child("Choice_warden", true, false).visible, "clear filter")
	workshop._undo_button.pressed.emit()
	_check(workshop._drafts[0] == before, "undo class")
	await process_frame
	for id in ["runecaster", "medium", "monk"]:
		var card: Button = workshop._gallery.find_child("Choice_" + id, true, false)
		workshop._option_scroll.ensure_control_visible(card)
		await process_frame
		var at := card.global_position
		var index := card.get_index()
		card.pressed.emit()
		for frame in 2:
			await process_frame
			var selected: Button = workshop._gallery.find_child("Choice_" + id, true, false)
			_check(selected.get_index() == index and selected.global_position == at, "stationary card " + id)
	workshop._pick_step(1)
	workshop._gallery.find_child("Choice_warden", true, false).pressed.emit()
	workshop._groups.technique.button.pressed.emit()
	var locked := false
	for card: Button in workshop._gallery.get_node("ChoiceCards").get_children():
		if card.disabled:
			locked = true
			_check(card.get_node("Content").get_child(-1).text.begins_with("Krever nivå"), "lock reason on card")
	_check(locked, "higher techniques stay locked")
	TranslationServer.set_locale("nb")
	await process_frame
	_check(tr("Neste startvalg") == "Neste startvalg", "Norwegian navigation")
	for i in 25:
		if workshop._missing.is_empty():
			break
		workshop._next_start.pressed.emit()
		await process_frame
		var key: String = workshop._active_group
		_check(workshop._missing.has(key), "guided choice is pending")
		var choices := workshop._gallery.get_node("ChoiceCards") as GridContainer
		for button: Button in choices.get_children():
			if not button.disabled:
				button.pressed.emit()
				break
		if workshop._missing.has(key):
			_check(false,"cannot complete " + key)
			break
	_check(Characters.creation_complete(workshop._drafts[0]) and not workshop._apply.disabled, "manual level one completion")
	_check(not workshop._next_start.visible, "no unnecessary next step")
	for step in 6:
		workshop._pick_step(step)
		for key in workshop._groups:
			workshop._open_group(key)
			await process_frame
			_check(workshop._layout.get_combined_minimum_size().x <= 1150, "fits workshop " + key)
			_check(workshop._options.get_combined_minimum_size().x <= workshop._option_scroll.size.x, "fits gallery " + key)
	scene.free()
	print("Character creation checks: %d failures" % failures)
	quit(int(failures > 0))


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
