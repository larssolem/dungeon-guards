extends SceneTree

const Portrait = preload("res://game/character_portrait.gd")
const Main = preload("res://game/main.tscn")
const Store = preload("res://game/profile_store.gd")
const Characters = preload("res://game/characters.gd")
const Dungeons = preload("res://game/dungeons.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var bust := Portrait.Bust.new()
	var tiles := {}
	for build: String in Characters.CLASSES:
		for origin: String in Portrait.Bust.ROWS:
			bust.show_build(build,origin)
			var tile := bust.texture as AtlasTexture
			_require(Rect2(Vector2.ZERO,tile.atlas.get_size()).encloses(tile.region),"portrait lies inside atlas")
			tiles[tile.region] = true
		bust.show_build(build)
		var fallback: Rect2 = bust.texture.region
		bust.show_build(build,Characters.CLASSES[build].origin)
		_require(fallback == bust.texture.region,"default portrait matches class origin")
	_require(tiles.size() == 40,"distinct class and ancestry portraits")
	bust.free()
	var path := "user://interface_%d.cfg" % OS.get_process_id()
	var scene = Main.instantiate()
	scene.profile_path = path
	root.add_child(scene)
	await process_frame
	_require(tr("Figurverksted") == "Party builder", "English by default")
	var workshop = scene._setup
	_require(workshop._picker.visible and workshop._apply.disabled and workshop._drafts.count({}) == 4,"choose a hero before starting")
	_require(workshop._cards.size() == 17 and workshop._layout.get_combined_minimum_size().x <= 1150,"hero grid fits")
	for build: String in Characters.CLASSES:
		workshop._cards[build].pressed.emit()
		_require(workshop._candidate.build == build and Characters.creation_complete(workshop._candidate),build+" ready")
		_require(workshop._drafts.count({}) == 4 and not workshop._dirty,"preview without edits")
	_require(workshop._recruit.text == "Add Tirill Dis","translated add button")
	workshop._recruit.pressed.emit()
	_require(not workshop._apply.disabled and workshop._drafts[0].build == "medium","one hero is playable")
	workshop._slot_buttons[1].pressed.emit()
	workshop._cards.medium.pressed.emit()
	workshop._recruit.pressed.emit()
	_require(workshop._drafts[1].name == "Tirill Dis 2","same class, separate names")
	var original: Array = workshop._drafts.duplicate(true)
	workshop._slot_buttons[0].pressed.emit()
	workshop._choose.pressed.emit()
	workshop._cards.fighter.pressed.emit()
	workshop._cancel.pressed.emit()
	_require(workshop._drafts == original,"cancel keeps both heroes")
	workshop._choose.pressed.emit()
	workshop._cards.rogue.pressed.emit()
	workshop._recruit.pressed.emit()
	_require(workshop._drafts[0] == Characters.example("rogue") and workshop._drafts[1] == original[1],"replace one slot")
	workshop._slot_buttons[2].pressed.emit()
	workshop._cards.druid.pressed.emit()
	workshop._slot_buttons[0].pressed.emit()
	_require(workshop._drafts[2].is_empty() and not workshop._apply.disabled,"browsing an empty slot does not create an unfinished hero")
	workshop._rename("Åse")
	workshop._toggle_plan()
	workshop._change("technique","")
	var before_tick: Array = workshop._drafts.duplicate(true)
	workshop._name_input.caret_column = 2
	workshop.configure([Characters.example("fighter")],false,2,[],[],{"gem":1},true)
	_require(workshop._name_input.caret_column == 2,"ticks preserve the caret")
	_require(workshop._drafts == before_tick and workshop._planner and workshop._undo.has(0) and workshop._level == 2 and not workshop._drafts[0].has("technique"),"a dungeon tick preserves the edited plan and undo")
	var lang = workshop.find_child("Language", true, false)
	lang.select(1)
	lang.item_selected.emit(1)
	await process_frame
	_require(tr("Figurverksted") == "Figurverksted" and workshop._drafts[0].name == "Åse", "live switch preserves draft")
	scene.free()

	var profile := Store.fresh()
	profile.party = Characters.starter_party()
	profile.gold = 250
	profile.stock = {"falcon":1, "iron":1}
	profile.xp = 200
	Dungeons.start(profile, "wild", 0, 0, 789, Time.get_unix_time_from_system())
	Store.write(profile, path)
	scene = Main.instantiate()
	scene.profile_path = path
	root.add_child(scene)
	await process_frame
	_require(TranslationServer.get_locale() == "nb", "saved language on restart")
	lang = scene._game_ui.find_child("Language", true, false)
	lang.select(0)
	lang.item_selected.emit(0)
	scene._set_log_visible(true)
	await process_frame
	_require(scene._overlay.visible and scene._heading.get_parent() == scene._overlay, "active heading overlays dungeon")
	_require(scene._short_log("Stå vakt · Eira · Skjoldløft · Angrep · d20 9 +7 = 16 mot 15 · vellykket · 5 skade","Eira") ==
		"Eira · Angrep · vellykket · 5 skade", "compact result preserves damage")
	_require(tr("Etappe 2 av 7") == "Stage 2 of 7", "stage progress")
	_require(tr("Amulett · +1 forsvar og +6 HP") == "Amulet · +1 defense and +6 HP", "inventory bonuses")
	_require(tr("Eira · Angrep på grotrotte · d20 2 +7 = 9 mot 15 · mislykket · 0 skade") ==
		"Eira · Attack on cave rat · d20 2 +7 = 9 vs 15 · failure · 0 damage", "saved combat text")
	_require(scene._profile.run.started_at == profile.run.started_at, "switch preserves current expedition")
	_require(scene._game_ui.get_combined_minimum_size().x <= 1200 and scene._game_ui.get_combined_minimum_size().y <= 800, "active game fits")
	var rows: Array = scene._squad_rows
	scene._show_party_status(profile.party, [8,0,9,10], [10,10,10,10], {"front":2, "ward":3, "shaken":0, "opening":2})
	_require(rows[2].effects._ward.visible and rows[2].effects._opening.visible and not rows[2].effects._shaken.visible,
		"front receives ward and shared opening")
	_require(rows[0].effects._shaken.visible and not rows[0].effects._ward.visible and not rows[1].effects.visible,
		"only the affected living characters receive icons")
	scene._show_party_status(profile.party, [], [])
	_require(not rows[2].effects.visible and not rows[0].effects.visible, "no stale icons for camp and old replays")
	scene._squad_rows[2].portrait.get_parent().pressed.emit()
	_require(scene._character_sheet._member == 2, "portrait opens matching character")
	scene._close_character_sheet()
	scene._open_ledger(true)
	scene._ledger._switch(true)
	await process_frame
	_require(scene._ledger._body.size.x <= 1156, "equipment catalog fits")
	scene._ledger.equipment_requested.emit()
	var sheet = scene._character_sheet
	_require(sheet._tab == sheet.GEAR_TAB and not sheet._next_gear and sheet._page.find_child("ring", true, false) == null,
		"shop opens read-only active gear during a dungeon")
	sheet._switch_loadout(true)
	_select_item(sheet._page, "ring", "falcon")
	_require(not scene._profile.party[0].has("ring") and Store.read(path).dungeon.next_party[0].ring == "falcon",
		"next-run gear persists without changing the active party")
	sheet._pick_member(1)
	var ring: OptionButton = sheet._page.find_child("ring", true, false)
	_require(ring.is_item_disabled(1) and ring.get_item_text(1).contains(profile.party[0].name), "equipped copies show owner")
	scene._equip_item(1, "ring", "falcon", true)
	_require(not scene._profile.dungeon.next_party[1].has("ring"), "reject duplicate equipment")
	sheet._pick_tab(0)
	_require(not sheet._next_gear and sheet._party == profile.party, "other tabs display active stats")
	scene._close_character_sheet()
	scene._level_choices.pressed.emit()
	var levels = scene._setup
	_require(levels._step == levels.LEVEL_STEP and levels._level_filter == 2 and levels._slot == 0, "oldest unspent level first")
	_require(levels._options.find_child("rank_2", true, false) != null and levels._options.find_child("skill_2", true, false) != null,
		"level builder combines training and feats")
	levels._options.find_child("class_2",true,false).pressed.emit()
	levels._gallery.find_child("Choice_lock_study",true,false).pressed.emit()
	levels._next_choice.pressed.emit()
	_require(levels._slot == 1 and levels._level_filter == 2, "next open hero on same level")
	levels._select_level(4)
	_require(levels._options.find_child("class_4", true, false).disabled, "future choices are read only")
	levels._apply.pressed.emit()
	var planned: Dictionary = Store.read(path).dungeon.next_party[0]
	_require(planned.ring == "falcon" and planned.growth.class_2 == "lock_study" and not scene._profile.party[0].growth.has("class_2"),
		"level choices and gear share one pending party")
	Dungeons.request_stop(scene._profile)
	scene._profile.run.started_at -= scene._profile.run.duration + 1
	scene._tick()
	_require(scene._profile.dungeon.is_empty() and scene._profile.party[0] == planned,
		"stopping after a stage applies the planned gear and growth")
	scene.free()

	profile.xp = 0
	profile.dungeon = {}
	profile.run = {}
	profile.report = {}
	Store.write(profile, path)
	scene = Main.instantiate()
	scene.profile_path = path
	root.add_child(scene)
	scene._close_character_sheet()
	scene._equipment_button.pressed.emit()
	sheet = scene._character_sheet
	var base_hp: int = sheet._stats.hp
	_select_item(sheet._page, "amulet", "iron")
	_require(sheet._stats.hp == base_hp + 6 and Store.read(path).character.amulet == "iron", "equipping updates HP and save")
	_select_item(sheet._page, "amulet", "")
	sheet._pick_member(1)
	_select_item(sheet._page, "amulet", "iron")
	_select_item(sheet._page, "armor_kit", "mail")
	var saved := Store.read(path)
	_require(not saved.party[0].has("amulet") and saved.party[1].amulet == "iron" and saved.party[1].armor_kit == "mail",
		"camp transfers and basic gear persist")
	scene._close_character_sheet()
	_require(not scene._level_choices.visible, "no prompt with all level one choices spent")
	Dungeons.start(scene._profile, "deep", 0, 0, 789, Time.get_unix_time_from_system())
	scene._profile.run.xp = 100
	scene._profile.run.started_at -= scene._profile.run.duration + 1
	scene._tick()
	_require(scene._level_choices.visible, "finishing a stage unlocks choices immediately")
	scene._level_choices.pressed.emit()
	_require(scene._setup._level_filter == 2, "a new level opens the right page")
	scene.free()
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(path+".bak")
	DirAccess.remove_absolute(path + ".language")
	print("Interface checks: %d failures" % failures)
	quit(1 if failures else 0)


func _select_item(page: Control, slot: String, id: String) -> void:
	var menu: OptionButton = page.find_child(slot, true, false)
	if menu != null and not menu.disabled:
		for i in range(menu.item_count):
			if menu.get_item_metadata(i) == id and not menu.is_item_disabled(i):
				menu.select(i)
				menu.item_selected.emit(i)
				return
	_require(false, "missing enabled choice " + slot + " / " + id)


func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
