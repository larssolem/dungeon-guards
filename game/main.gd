extends Control

const AbilityBook = preload("res://game/ability_book.gd")
const PartyEffects = preload("res://game/party_effects.gd")
const Portrait = preload("res://game/character_portrait.gd")
const DISPLAY_FONT = preload("res://art/ui/NotoSerifDisplay-Medium.ttf")
const Options = preload("res://game/build_options.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Campaign = preload("res://game/campaign.gd")
const DungeonMap = preload("res://game/dungeon_map.gd")
const DungeonRadar = preload("res://game/dungeon_radar.gd")
const GuildBoard = preload("res://game/guild_board.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Techniques = preload("res://game/techniques.gd")
const Loot = preload("res://game/loot.gd")
const CampLedger = preload("res://game/camp_ledger.gd")
const CharacterSetup = preload("res://game/character_setup.gd")
const CharacterSheet = preload("res://game/character_sheet.gd")
const Characters = preload("res://game/characters.gd")
const Locations = preload("res://game/locations.gd")
const Adventures = preload("res://game/adventures.gd")
const Expedition = preload("res://game/expedition.gd")
const ProfileStore = preload("res://game/profile_store.gd")
const MineView = preload("res://game/mine_view.gd")
const LocalGM = preload("res://game/local_gm.gd")

const Language = preload("res://game/language.gd")
const Art = preload("res://game/hud_art.gd")
const INK := Art.TEXT
const MUTED := Art.MUTED
const MINT := Art.JADE
const GOLD := Art.INK
const PANEL := Art.SURFACE
const BORDER := Art.EDGE
const TALENTS := {
	"tools": "Låsesmedtrening · dirker og +1 til låssjekk",
	"weapon": "Våpenrune · +1 til angrep",
	"armor": "Forsterket rustning · +1 til forsvar",
}

var base_path := ""
var slot := 1
var profile_path := ProfileStore.SAVE_PATH

var _sound := preload("res://game/soundscape.gd").new()
var _book: AbilityBook
var _profile: Dictionary
var _world: Node3D
var _rewards := preload("res://game/reward_notice.gd").new()
var _view_controls := preload("res://game/view_controls.gd").new()
var _radar: DungeonRadar
var _preview_region := {}
var _gm: HTTPRequest
var _heading: HBoxContainer
var _overlay: MarginContainer
var _stage: VBoxContainer
var _title: Label
var _site_choice: OptionButton
var _quest_row: HBoxContainer
var _chapter: OptionButton
var _quest_count: Label
var _action_panel: PanelContainer
var _action_title: Label
var _action_actor: Label
var _action_text: Label
var _action_icon: TextureRect
var _next_quest: Button
var _quest_detail: Label
var _preview_id := ""
var _brief: Label
var _conditions: Label
var _stats: Label
var _level: Label
var _level_choices: Button
var _prestige_button: Button
var _steps: Art
var _stage_label: Label
var _totals: HBoxContainer
var _values: Array[Label] = []
var _training_toggle: Button
var _training: VBoxContainer
var _plan_title: Label
var _tally: Label
var _loot_row: HBoxContainer
var _haul: Label
var _build_help: Label
var _squad: VBoxContainer
var _squad_rows := []
var _live_line: Label
var _resonance: Label
var _mode_caption: Label
var _party_quick: GridContainer
var _party_labels: Array[Label] = []
var _quick_effects: Array[PartyEffects] = []
var _room: Label
var _trip_stats: Label
var _progress: ProgressBar
var _activity: RichTextLabel
var _log_toggle: Button
var _xp: Label
var _xp_bar: ProgressBar
var _status: Label
var _character_heading: Label
var _equipment_button: Button
var _character_class: Label
var _game_ui: MarginContainer
var _setup: Control
var _character_sheet: CharacterSheet
var _edit_member := -1
var _character_button: Button
var _workshop: Button
var _enemy_health := -1
var _enemy_before_hit := -1
var _find_taken := false
var _rescued_miner := false
var _shaft_open := false
var _tactic: OptionButton
var _mode: OptionButton
var _route: OptionButton
var _plan_controls: VBoxContainer
var _gm_panel: PanelContainer
var _guild_button: Button
var _guild_board: GuildBoard
var _goal: OptionButton
var _amount: SpinBox
var _dive: Button
var _description: Label
var _ledger: CampLedger
var _report_button: Button
var _depart: Button
var _generate: Button
var _handwritten: Button
var _model: LineEdit
var _talents: Dictionary = {}
var _last_log_index := -2
var _log_charge := -1
var _generating := false
var _retry_save_at := 0


func _ready() -> void:
	base_path = profile_path
	var settings := ConfigFile.new()
	settings.load(base_path+".slots")
	slot = clampi(settings.get_value("save","slot",1),1,3)
	profile_path = ProfileStore.slot_path(base_path,slot)
	Language.configure(base_path)
	var recovery := {}
	_profile = ProfileStore.read(profile_path,recovery)
	theme = _theme()
	add_child(_sound)
	_sound.configure(base_path)
	_sound.camp_requested.connect(_camp)
	_build_interface()
	var resuming: bool = not _profile.dungeon.is_empty()
	if not resuming and not _profile.run.is_empty():
		_mode.select(1)
	var id: String = _profile.dungeon.get("id", _profile.report.get("id", "deep"))
	_route.select(maxi(0,Dungeons.ROUTES.keys().find(id)))
	_sync_profile()
	_set_log_visible(false)
	_tick()
	if _profile.party.is_empty():
		_open_character_setup()
	elif resuming:
		if _profile.report.stages > 0 and _ledger == null:
			_open_ledger(false)
	else:
		_open_character_sheet()
	if recovery.has("message"):
		var notice := AcceptDialog.new()
		notice.title = "Dungeon Guards"
		notice.dialog_text = recovery.message
		notice.close_requested.connect(notice.queue_free)
		notice.confirmed.connect(notice.queue_free)
		add_child(notice)
		notice.popup_centered()


func _exit_tree() -> void:
	Language.release()


func _open_book(build := "runecaster") -> void:
	if is_instance_valid(_book):
		return
	_book = AbilityBook.new()
	_book.level = Expedition.level_for(_profile.xp)
	_book.build = build
	add_child(_book)
	_sound.add_controls(_book.close_button)


func _unhandled_key_input(event: InputEvent) -> void:
	if has_node("CampHub"):
		if event.is_action_pressed("ui_cancel"):
			$CampHub.queue_free()
		return
	if _guild_board != null:
		if event.is_action_pressed("ui_cancel"):
			_close_guild()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_book):
		return
	if _ledger != null:
		if event.is_action_pressed("ui_cancel"):
			_close_ledger()
			get_viewport().set_input_as_handled()
		return
	if _setup == null and _character_sheet == null and event is InputEventKey and event.pressed and not event.echo \
			and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
		var focused := get_viewport().gui_get_focus_owner()
		if focused is LineEdit or focused is TextEdit:
			return
		if _view_controls.command(event.keycode):
			get_viewport().set_input_as_handled()
			return
	if _view_controls.cinema:
		return
	if event.is_action_pressed("ui_cancel") and _character_sheet != null:
		_close_character_sheet()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C \
			and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed \
			and _setup == null and _character_sheet == null and not _profile.party.is_empty():
		_open_character_sheet()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	_tick()


func _build_interface() -> void:
	Art.backdrop(self)
	var margin := MarginContainer.new()
	_game_ui = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	margin.add_child(page)

	var masthead := HBoxContainer.new()
	masthead.add_theme_constant_override("separation", 3)
	masthead.custom_minimum_size.y = 54
	page.add_child(masthead)
	var inset := Control.new()
	inset.custom_minimum_size.x = 10
	masthead.add_child(inset)
	masthead.add_child(Art.glyph("crest", 42))
	var brand := _label("Dungeon Guards", 22, GOLD)
	brand.custom_minimum_size.x = 174
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	masthead.add_child(brand)
	var camp := Button.new()
	camp.text = "Leir"
	camp.pressed.connect(_camp)
	masthead.add_child(camp)
	_navigation(camp,"compass")
	_report_button = Button.new()
	_report_button.text = "Rapport"
	_report_button.pressed.connect(_open_ledger.bind(false))
	masthead.add_child(_report_button)
	var shop := Button.new()
	shop.text = "Butikk"
	shop.pressed.connect(_open_ledger.bind(true))
	masthead.add_child(shop)
	_character_button = Button.new()
	_character_button.text = "Figurark"
	_character_button.tooltip_text = "Åpne figurarket (C)"
	_character_button.pressed.connect(func() -> void: _open_character_sheet())
	masthead.add_child(_character_button)
	_workshop = Button.new()
	_workshop.text = "Figurverksted"
	_workshop.pressed.connect(_open_character_setup)
	masthead.add_child(_workshop)
	var credits := Button.new()
	credits.tooltip_text = "Kreditering"
	credits.accessibility_name = "Kreditering"
	credits.pressed.connect(_show_credits)
	var book := Button.new()
	book.text = "Evnebok"
	book.pressed.connect(_open_book)
	masthead.add_child(book)
	_navigation(book, "book")
	_navigation(_report_button, "flag")
	_navigation(shop, "shop")
	_navigation(_character_button, "party")
	_navigation(_workshop, "forge")
	_navigation(credits, "info")
	masthead.add_child(Art.new("divider"))
	masthead.add_child(Art.glyph("coin", 23))
	_stats = _label("", 16, GOLD)
	_stats.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	masthead.add_child(_stats)
	_sound.add_controls(Language.picker(masthead))
	masthead.add_child(credits)
	masthead.add_child(inset.duplicate())
	page.add_child(Art.new("rule"))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 0)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(columns)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	columns.add_child(left)

	var field := _panel(left)
	field.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stage := VBoxContainer.new()
	_stage = stage
	stage.add_theme_constant_override("separation", 6)
	field.add_child(stage)

	var heading := HBoxContainer.new()
	_heading = heading
	heading.add_theme_constant_override("separation", 12)
	stage.add_child(heading)
	heading.custom_minimum_size.y = 54
	heading.add_child(Control.new())
	heading.add_child(Art.glyph("compass", 30))
	_mode = OptionButton.new()
	_mode.add_item("Dungeon")
	_mode.add_item("Eventyr · 100")
	_mode.item_selected.connect(func(_index: int) -> void: _sync_profile())
	heading.add_child(_mode)
	var place := VBoxContainer.new()
	place.add_theme_constant_override("separation", 0)
	place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(place)
	_mode_caption = _label("", 14, GOLD)
	_title = _label("", 26, INK)
	place.add_child(_title)
	place.add_child(_mode_caption)
	_stage_label = _label("", 14, GOLD)
	_stage_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	heading.add_child(_stage_label)
	_steps = Art.new("route")
	heading.add_child(_steps)
	_quest_row = HBoxContainer.new()
	_quest_row.add_theme_constant_override("separation", 8)
	_quest_row.add_child(Control.new())
	stage.add_child(_quest_row)
	_chapter = OptionButton.new()
	_chapter.add_item("01–10 · Grenselandet")
	for i in range(Campaign.CHAPTERS.size()):
		_chapter.add_item("%d–%d · %s" % [11 + i * 10, 20 + i * 10, Campaign.CHAPTERS[i].title])
	_chapter.item_selected.connect(func(index: int) -> void: _travel_to(index * 10 + 1))
	_quest_row.add_child(_chapter)
	_site_choice = OptionButton.new()
	_site_choice.tooltip_text = "Velg oppdragssted"
	_site_choice.fit_to_longest_item = false
	_site_choice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_site_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_site_choice.item_selected.connect(_choose_site)
	_quest_row.add_child(_site_choice)
	_next_quest = Button.new()
	_next_quest.text = "Neste eventyr"
	_next_quest.icon = Art.icon("flag", 16)
	_next_quest.pressed.connect(func() -> void:
		_travel_to(Locations.get_location(_profile.location).get("number", 0) + 1))
	_quest_row.add_child(_next_quest)
	_quest_row.add_child(Control.new())
	_quest_count = _label("", 14, GOLD)
	_quest_count.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_quest_count.tooltip_text = "Eventyr fullført"
	heading.add_child(_quest_count)
	_route = OptionButton.new()
	for id: String in Dungeons.ROUTES:
		_route.add_item(Dungeons.ROUTES[id].title)
		_route.set_item_metadata(_route.item_count - 1, id)
	_route.item_selected.connect(func(_index: int) -> void: _sync_profile())
	heading.add_child(_route)
	heading.add_child(Control.new())
	_brief = _label("", 14, MUTED)
	_brief.custom_minimum_size.y = 26
	_brief.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brief.add_theme_stylebox_override("normal",_style(Color.TRANSPARENT,Color.TRANSPARENT,0,16,0))
	stage.add_child(_brief)
	_quest_detail = _label("", 14, GOLD)
	stage.add_child(_quest_detail)
	_conditions = _label("", 13, GOLD)
	_conditions.hide()
	stage.add_child(_conditions)
	for caption in [_conditions,_quest_detail]:
		caption.add_theme_stylebox_override("normal",_brief.get_theme_stylebox("normal"))
	for picker in [_mode,_route]:
		picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	place.alignment = BoxContainer.ALIGNMENT_CENTER

	var viewport_container := SubViewportContainer.new()
	viewport_container.custom_minimum_size.y = 260
	viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	viewport_container.stretch = true
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view_frame := Control.new()
	view_frame.custom_minimum_size.y = 260
	view_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_child(view_frame)
	view_frame.add_child(viewport_container)
	viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_radar = DungeonRadar.new()
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view_frame.add_child(_radar)
	_radar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_radar.offset_left = 12
	_radar.offset_right = 183
	_radar.offset_top = -92
	_radar.offset_bottom = -12
	_radar.hide()
	_overlay = MarginContainer.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view_frame.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_overlay.custom_minimum_size.y = 116
	var fade := TextureRect.new()
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := GradientTexture2D.new()
	shade.fill_to = Vector2(0,1)
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color("#041118fa"),Color("#041118ac"),Color("#04111800")])
	shade.gradient.offsets = PackedFloat32Array([0,.46,1])
	fade.texture = shade
	_overlay.add_child(fade)
	_overlay.hide()
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(690, 340)
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport_container.add_child(viewport)
	_world = MineView.new()
	viewport.add_child(_world)
	add_child(_view_controls)
	_view_controls.configure(_game_ui,view_frame,viewport,_world)

	var trip := HBoxContainer.new()
	stage.add_child(trip)
	trip.add_theme_constant_override("separation", 8)
	trip.add_child(Control.new())
	trip.add_child(Art.glyph("pin", 17))
	_room = _label("", 15, INK)
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trip.add_child(_room)
	trip.add_child(Art.glyph("clock", 17, MUTED))
	_trip_stats = _label("", 14, MUTED)
	_trip_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_trip_stats.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	trip.add_child(_trip_stats)
	trip.add_child(Control.new())
	_progress = _bar(GOLD)
	_progress.custom_minimum_size.y = 4
	stage.add_child(_progress)

	var log_panel := _panel(left)
	log_panel.add_theme_stylebox_override("panel",_style(Color("#081e23"),Color.TRANSPARENT,0,16,7))
	var log_content := VBoxContainer.new()
	log_panel.add_child(log_content)
	_log_toggle = Button.new()
	_log_toggle.toggle_mode = true
	_log_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_log_toggle.toggled.connect(_set_log_visible)
	var log_header := HBoxContainer.new()
	log_content.add_child(log_header)
	log_header.add_theme_constant_override("separation", 10)
	log_header.add_child(Art.glyph("fight", 22))
	_live_line = _label("",16,INK)
	_live_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_header.add_child(_live_line)
	_resonance = _label("",14,MINT)
	_resonance.hide()
	_resonance.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_resonance.tooltip_text = "Resonans deles av gruppa og bevares mellom rom i samme etappe."
	log_header.add_child(_resonance)
	log_header.add_child(_log_toggle)
	_activity = RichTextLabel.new()
	_activity.custom_minimum_size.y = 120
	_activity.scroll_following = true
	_activity.selection_enabled = true
	log_content.add_child(_activity)

	var sidebar := PanelContainer.new()
	var rail := _style(Color("#091e24"),Color("#7d6b48"),0,16,14)
	rail.set_border_width_all(0)
	rail.border_width_left = 1
	sidebar.add_theme_stylebox_override("panel",rail)
	columns.add_child(sidebar)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 270
	right.add_theme_constant_override("separation", 13)
	sidebar.add_child(right)

	var character := _panel(right)
	character.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var character_content := VBoxContainer.new()
	character_content.add_theme_constant_override("separation", 7)
	character.add_child(character_content)
	var party_header := HBoxContainer.new()
	party_header.add_theme_constant_override("separation", 9)
	character_content.add_child(party_header)
	party_header.add_child(Art.glyph("party", 24))
	_character_heading = _label("", 23, GOLD)
	_character_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	party_header.add_child(_character_heading)
	_equipment_button = Button.new()
	_equipment_button.text = "Utstyr"
	_equipment_button.icon = Art.icon("chest", 16)
	_equipment_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_equipment_button.add_theme_font_size_override("font_size", 13)
	_equipment_button.add_theme_stylebox_override("normal", _style(Color("#1b3940"), Art.QUIET, 5, 6, 3))
	_equipment_button.pressed.connect(_open_equipment)
	party_header.add_child(_equipment_button)
	_level = _label("", 14, GOLD)
	_level.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	party_header.add_child(_level)
	character_content.add_child(Art.new("rule"))
	_character_class = _label("", 14, MINT)
	character_content.add_child(_character_class)
	_build_help = _label("", 14, MUTED)
	_build_help.custom_minimum_size.y = 34
	_build_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	character_content.add_child(_build_help)
	_party_quick = GridContainer.new()
	_party_quick.columns = 2
	_party_quick.add_theme_constant_override("h_separation", 14)
	_party_quick.add_theme_constant_override("v_separation", 4)
	character_content.add_child(_party_quick)
	for index in range(Characters.PARTY_LIMIT):
		var line := HBoxContainer.new()
		line.custom_minimum_size.x = 124
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_party_quick.add_child(line)
		var member := _label("", 13, MUTED)
		member.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		member.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(member)
		_party_labels.append(member)
		var effects := PartyEffects.new(true)
		line.add_child(effects)
		_quick_effects.append(effects)

	_squad = VBoxContainer.new()
	_squad.add_theme_constant_override("separation", 9)
	character_content.add_child(_squad)
	for index in range(Characters.PARTY_LIMIT):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		_squad.add_child(row)
		var portrait_frame := Button.new()
		portrait_frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		portrait_frame.custom_minimum_size = Vector2(56, 56)
		portrait_frame.pressed.connect(_open_character_sheet.bind(index))
		portrait_frame.add_theme_stylebox_override("normal", _style(Art.WELL, Color("#776343"), 4))
		portrait_frame.add_theme_stylebox_override("hover", _style(Art.WELL, GOLD, 4))
		row.add_child(portrait_frame)
		var portrait := Portrait.Bust.new()
		portrait_frame.add_child(portrait)
		portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		portrait.offset_left = 3
		portrait.offset_right = -3
		portrait.offset_top = 3
		portrait.offset_bottom = -3
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_theme_constant_override("separation", 1)
		var hero := _label("",17,INK)
		hero.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(hero)
		var health := _label("",13,MINT)
		health.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		var detail := HBoxContainer.new()
		info.add_child(detail)
		info.alignment = BoxContainer.ALIGNMENT_BEGIN
		var job := _label("",13,MUTED)
		job.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.add_child(job)
		detail.add_child(health)
		var bar := _bar(MINT)
		bar.custom_minimum_size.y = 6
		info.add_child(bar)
		var effects := PartyEffects.new()
		info.add_child(effects)
		_squad_rows.append({"row":row,"portrait":portrait,"hero":hero,"job":job,"health":health,"bar":bar,"effects":effects})
	_tactic = OptionButton.new()
	_tactic.add_item("Forsiktig · prøv sjakten først")
	_tactic.add_item("Dristig · velg hovedgangen")
	_tactic.item_selected.connect(_choose_tactic)
	character_content.add_child(_tactic)

	var experience := HBoxContainer.new()
	character_content.add_child(experience)
	experience.add_child(Art.glyph("star", 16))
	_xp = _label("", 14, GOLD)
	_xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	experience.add_child(_xp)
	_level_choices = Button.new()
	_level_choices.add_theme_font_size_override("font_size", 13)
	_level_choices.add_theme_color_override("font_color", GOLD)
	_level_choices.add_theme_stylebox_override("normal", _style(Color("#214343"), GOLD, 5, 8, 3))
	_level_choices.tooltip_text = "Bygg per nivå"
	_level_choices.pressed.connect(func() -> void:
		_open_character_setup()
		_setup.open_level_choices())
	experience.add_child(_level_choices)
	_prestige_button = Button.new()
	_prestige_button.add_theme_font_size_override("font_size",13)
	_prestige_button.add_theme_color_override("font_color",GOLD)
	_prestige_button.pressed.connect(_offer_prestige)
	experience.add_child(_prestige_button)
	_xp_bar = _bar(GOLD)
	character_content.add_child(_xp_bar)
	_training_toggle = Button.new()
	_training_toggle.icon = Art.icon("shield", 18)
	_training_toggle.toggle_mode = true
	_training_toggle.toggled.connect(_show_training)
	character_content.add_child(_training_toggle)
	_training = VBoxContainer.new()
	character_content.add_child(_training)

	for id: String in Expedition.TRAINING:
		var talent := Button.new()
		talent.text = TALENTS[id]
		talent.alignment = HORIZONTAL_ALIGNMENT_LEFT
		talent.pressed.connect(_unlock.bind(id))
		_training.add_child(talent)
		_talents[id] = talent

	_depart = Button.new()
	_depart.text = "Start ekspedisjonen"
	_depart.custom_minimum_size.y = 48
	_depart.add_theme_stylebox_override("normal", _style(Color("#256553"), Color("#468574"), 7))
	_depart.add_theme_stylebox_override("hover", _style(Color("#2c7963"), MINT, 7))
	_depart.add_theme_stylebox_override("pressed", _style(Color("#1e5042"), MINT, 7))
	_depart.pressed.connect(_start_expedition)
	right.add_child(_depart)
	_plan_controls = VBoxContainer.new()
	_plan_controls.add_theme_constant_override("separation", 6)
	right.add_child(_plan_controls)
	_plan_controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var plan := _panel(_plan_controls)
	plan.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	plan.add_child(content)
	var summary := HBoxContainer.new()
	summary.add_theme_constant_override("separation", 9)
	content.add_child(summary)
	summary.add_child(Art.glyph("flag", 22))
	_plan_title = _label("", 22, GOLD)
	_plan_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plan_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	summary.add_child(_plan_title)
	_guild_button = Button.new()
	_guild_button.text = "Laugsplan"
	_guild_button.pressed.connect(_open_guild)
	summary.add_child(_guild_button)
	content.add_child(Art.new("rule"))
	_totals = HBoxContainer.new()
	content.add_child(_totals)
	var symbols := ["foe", "star", "coin"]
	var titles := ["Fiender felt", "Erfaring", "Gull"]
	for i in range(symbols.size()):
		if i > 0:
			_totals.add_child(Art.new("divider"))
		var block := VBoxContainer.new()
		block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_totals.add_child(block)
		var metric := HBoxContainer.new()
		metric.alignment = BoxContainer.ALIGNMENT_CENTER
		block.add_child(metric)
		metric.add_child(Art.glyph(symbols[i], 20, [Art.ALERT, MINT, GOLD][i]))
		var value := _label("", 19, INK)
		value.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		metric.add_child(value)
		value.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		_values.append(value)
		var caption := _label(titles[i], 13, MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		block.add_child(caption)
	_tally = _label("", 14, INK)
	content.add_child(_tally)
	_description = _label("", 14, MUTED)
	_description.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size.y = 20
	content.add_child(_description)
	_loot_row = HBoxContainer.new()
	_loot_row.add_theme_constant_override("separation", 9)
	content.add_child(_loot_row)
	_loot_row.add_child(Art.glyph("chest", 22))
	_haul = _label("", 14, GOLD)
	_haul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loot_row.add_child(_haul)
	var limits := HBoxContainer.new()
	content.add_child(limits)
	_goal = OptionButton.new()
	for caption in ["Til jeg stopper", "Antall forsøk", "Til nivå"]:
		_goal.add_item(caption)
	_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal.item_selected.connect(func(_index: int) -> void: _sync_goal(true))
	limits.add_child(_goal)
	_amount = SpinBox.new()
	_amount.custom_minimum_size.x = 94
	_amount.value = 5
	limits.add_child(_amount)
	_dive = Button.new()
	_dive.custom_minimum_size.y = 52
	_dive.add_theme_constant_override("h_separation", 10)
	_dive.pressed.connect(_toggle_dungeon)
	_plan_controls.add_spacer(false)
	_plan_controls.add_child(_dive)

	_action_panel = _panel(right)
	var action_box := VBoxContainer.new()
	action_box.add_theme_constant_override("separation", 8)
	_action_panel.add_child(action_box)
	var action_header := HBoxContainer.new()
	action_header.add_theme_constant_override("separation", 10)
	action_box.add_child(action_header)
	_action_icon = Art.glyph("star", 24)
	action_header.add_child(_action_icon)
	_action_title = _label("", 20, GOLD)
	_action_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_header.add_child(_action_title)
	_action_actor = _label("", 15, INK)
	action_box.add_child(_action_actor)
	_action_text = _label("", 14, MUTED)
	_action_text.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_action_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_box.add_child(_action_text)

	var actor := _panel(right)
	_gm_panel = actor
	var actor_content := VBoxContainer.new()
	actor_content.add_theme_constant_override("separation", 7)
	actor.add_child(actor_content)
	actor_content.add_child(_label("Lokal GM", 17, INK))
	_model = LineEdit.new()
	_model.text = "qwen3.5:4b"
	_model.placeholder_text = "Modell"
	_model.max_length = 100
	actor_content.add_child(_model)
	var gm_buttons := HBoxContainer.new()
	actor_content.add_child(gm_buttons)
	_generate = Button.new()
	_generate.text = "Lag oppdrag"
	_generate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_generate.pressed.connect(_generate_adventure)
	gm_buttons.add_child(_generate)
	_handwritten = Button.new()
	_handwritten.text = "Originaloppdrag"
	_handwritten.pressed.connect(_use_original)
	gm_buttons.add_child(_handwritten)
	_status = _label("Ollama · 127.0.0.1:11434", 13, MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_status)
	_status.custom_minimum_size.y = 18

	_gm = LocalGM.new()
	_gm.finished.connect(_gm_finished)
	add_child(_gm)
	add_child(_rewards)
	var settings := ConfigFile.new()
	if settings.load(base_path+".gm") == OK:
		_gm.endpoint = settings.get_value("gm","url",LocalGM.ENDPOINT)
		_model.text = settings.get_value("gm","model",_model.text)
		_status.text = _gm.endpoint


func _camp() -> void:
	if has_node("CampHub") or _generating:
		return
	var hub := preload("res://game/camp_hub.gd").new()
	hub.name = "CampHub"
	hub.game = self
	add_child(hub)


func _open_ledger(shop: bool, member := 0) -> void:
	if _ledger != null or (not shop and not Dungeons.ROUTES.has(_profile.report.get("id"))):
		return
	_game_ui.hide()
	_ledger = CampLedger.new()
	_ledger.shop = shop
	_ledger.initial_member = member
	_ledger.closed.connect(_close_ledger)
	_ledger.trade_requested.connect(_trade)
	_ledger.equipment_requested.connect(func() -> void:
		_close_ledger()
		_open_equipment(member))
	add_child(_ledger)
	_sound.add_controls(_ledger.find_child("Language", true, false))
	_ledger.refresh(_profile)


func _close_ledger() -> void:
	remove_child(_ledger)
	_ledger.queue_free()
	_ledger = null
	_game_ui.show()
	_sync_profile()


func _trade(action: String, id: String) -> void:
	var candidate := _profile.duplicate(true)
	if not Loot.trade(candidate, action, id):
		return
	var delta := int(candidate.gold) - int(_profile.gold)
	var message := "Sortering" if action.begins_with("sort_") else "Handelsvarer solgt" if action == "sell_goods" else ("Automatisk salg" if action == "autosell" else Loot.title(id))
	if action.begins_with("revise_"):
		message = Loot.Heir.preview(Loot.ITEMS,id,int(action.trim_prefix("revise_"))).title
	if action == "salvage":
		message = "Demontert · +%d dybdeskår" % Loot.ITEMS[id].tier
	if action.begins_with("forge_"):
		message = "Omsmidd · " + Loot.AFFIXES[action.trim_prefix("forge_")][0]
	if _commit(candidate):
		_sound.play("loot")
		_ledger.refresh(_profile, "%s  ·  %+d gull" % [message, delta])
	else:
		_ledger.refresh(_profile, _status.text)


func _sync_goal(reset := false) -> void:
	var level := Expedition.level_for(_profile.xp)
	var active: Dictionary = _profile.dungeon
	if not active.is_empty():
		_goal.select(2 if active.target else (1 if active.rounds else 0))
	_goal.set_item_disabled(2, level >= Expedition.MAX_LEVEL)
	if level >= Expedition.MAX_LEVEL and _goal.selected == 2:
		_goal.select(0)
	var by_level := _goal.selected == 2
	_amount.visible = _goal.selected != 0
	_amount.max_value = Expedition.MAX_LEVEL if by_level else 999
	_amount.min_value = level + 1 if by_level else 1
	if not active.is_empty():
		_amount.value = active.target if by_level else active.rounds
	elif reset:
		_amount.value = level + 1 if by_level else 5
	_goal.disabled = not active.is_empty()
	_amount.editable = active.is_empty()


func _route_id() -> String:
	var id: Variant = _route.get_item_metadata(_route.selected) if _route.selected >= 0 else null
	return id if Dungeons.ROUTES.has(id) else "deep"


func _open_guild() -> void:
	if _guild_board != null:
		return
	_guild_board = GuildBoard.new()
	_guild_board.profile = _profile
	_guild_board.sound = _sound
	_guild_board.closed.connect(_close_guild)
	_guild_board.submitted.connect(_submit_guild)
	_game_ui.hide()
	add_child(_guild_board)


func _close_guild() -> void:
	_guild_board.queue_free()
	_guild_board = null
	_game_ui.show()
	_sync_profile()


func _submit_guild(start_now: bool) -> void:
	var candidate := _profile.duplicate(true)
	candidate.orders = _guild_board.orders.duplicate(true)
	candidate.crews = _guild_board.crews.duplicate(true)
	var issue := Dungeons.Guild.validate(candidate,candidate.orders,candidate.crews) if start_now or not candidate.orders.is_empty() else Dungeons.Guild.validate_crews(candidate,candidate.crews)
	if not issue.is_empty():
		_guild_board.notice.text = issue
		return
	if start_now and not Dungeons.start_queue(candidate,randi(),Time.get_unix_time_from_system()):
		_guild_board.notice.text = "Planen kan bare startes i leiren."
		return
	if _commit(candidate):
		_close_guild()
		_tick()
	else:
		_guild_board.notice.text = _status.text


func _toggle_dungeon() -> void:
	if _generating:
		return
	var candidate := _profile.duplicate(true)
	if not candidate.dungeon.is_empty():
		Dungeons.request_stop(candidate)
	else:
		if _amount.get_line_edit().has_focus():
			_amount.apply()
		var rounds := int(_amount.value) if _goal.selected == 1 else 0
		var target := int(_amount.value) if _goal.selected == 2 else 0
		if not Dungeons.start(candidate, _route_id(), rounds, target, randi(), Time.get_unix_time_from_system()):
			return
	if _commit(candidate):
		_set_log_visible(candidate.run.is_empty())
	_sync_profile()
	_tick()


func _sync_dungeon(running: bool) -> void:
	var enabled := _mode.selected == 0
	var exploring := enabled and running
	var site := Locations.get_location(_profile.location)
	var story := int(site.get("number", 0)) > 10
	var playing := not enabled and story and running
	# Only float the heading when the map is unobstructed by the planning controls.
	var overlay: bool = exploring and not _profile.run.get("rest",false)
	if overlay != _overlay.visible:
		_overlay.visible = overlay
		_heading.reparent(_overlay if overlay else _stage, false)
		if not overlay:
			_stage.move_child(_heading,0)
		_heading.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if overlay else Control.SIZE_FILL
		_heading.custom_minimum_size.y = 76 if overlay else 54
	_mode.visible = not exploring and not playing
	_mode_caption.visible = exploring or playing
	_mode_caption.text = _chapter.text if playing else _route.text.to_upper()
	_action_panel.visible = playing
	_steps.visible = exploring and not _profile.run.get("rest", false)
	_stage_label.visible = _steps.visible
	_brief.visible = not exploring or _profile.run.get("rest", false)
	_tactic.visible = not exploring and not playing
	_training_toggle.visible = not exploring and not playing
	if exploring or playing:
		_training_toggle.set_pressed_no_signal(false)
	_squad.add_theme_constant_override("separation", 14 if exploring or playing else 6)
	for row: Dictionary in _squad_rows:
		row.portrait.get_parent().custom_minimum_size = Vector2.ONE * (72 if exploring or playing else 53)
	_character_class.visible = not enabled
	_goal.get_parent().visible = not exploring
	_totals.visible = exploring
	_tally.visible = exploring
	_loot_row.visible = exploring
	_plan_title.text = "Ekspedisjonen" if exploring else "Automatiske runder"
	_dive.icon = Art.icon("camp" if exploring else "compass", 22, INK)
	var fill := Color("#63383a") if exploring else Color("#186554")
	var edge := Color("#ae665a") if exploring else Color("#429d83")
	_dive.add_theme_stylebox_override("normal", _style(fill, edge, 5, 16, 6))
	_dive.add_theme_stylebox_override("hover", _style(fill.lightened(.1), GOLD, 5, 16, 6))
	_dive.add_theme_stylebox_override("pressed", _style(fill.darkened(.1), edge, 5, 16, 6))
	_mode.disabled = running or _generating
	_route.visible = enabled and not running
	_route.disabled = running or _generating
	_quest_count.visible = not enabled
	_quest_row.visible = not enabled and not playing
	_quest_detail.visible = not enabled and story
	_show_training(_training_toggle.button_pressed)
	_plan_controls.visible = enabled
	_depart.visible = not enabled and not playing
	_gm_panel.visible = not enabled and not story
	_report_button.disabled = not Dungeons.ROUTES.has(_profile.report.get("id"))
	_status.visible = _gm_panel.visible or _status.text.begins_with("Lagring")
	if not enabled:
		if story:
			_character_heading.auto_translate_mode = AUTO_TRANSLATE_MODE_INHERIT
			_character_heading.text = "Gruppa"
			_character_class.hide()
		return
	_character_heading.auto_translate_mode = AUTO_TRANSLATE_MODE_INHERIT
	_character_heading.text = "Gruppa"
	_sync_goal()
	var route: Dictionary = Dungeons.ROUTES[_route_id()]
	var plan: Dictionary = _profile.dungeon
	_dive.disabled = _generating or _profile.party.is_empty()
	_dive.tooltip_text = ""
	_dive.text = "Start dungeon"
	_description.auto_translate_mode = AUTO_TRANSLATE_MODE_INHERIT
	_description.text = "Gruppa beholder skader i %d etapper. Etter seier eller retrett gir %d s langhvile full helse." % [route.sites.size(), Dungeons.rest_seconds(_profile)]
	if plan.is_empty():
		_title.text = "%d etapper · %s" % [route.sites.size(), route.boss]
		var strategy := Dungeons.active_strategy(_profile)
		var trial: String = strategy.trial
		if trial != "normal":
			_title.text += " · " + Options.Mastery.TRIALS[trial]
		_title.text += Tactics.danger_label(strategy.curses)
		var best: int = _profile.records.get(_route_id() + "_" + trial,0)
		if best:
			_description.text += " · Rekord %d" % best
		_description.text += "\nBossprøve · " + Dungeons.SAVES[route.save] + " for alle"
		var sights: Array = DungeonMap.AREAS[_route_id()]
		var assigned := Loot.assigned(_profile,_route_id())
		if not assigned.is_empty():
			var gear := Loot.outfit(_profile.party,_profile.presets[assigned].party)
			var ready := not gear.is_empty() and Loot.fits(_profile,gear)
			_description.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
			_description.text = tr(_description.text) + " · " + (tr("Utstyr")+" · " if ready else tr("Mangler deler til")+" ") + assigned
		_brief.text = "  →  ".join(sights)
		_brief.tooltip_text = _brief.text
		return
	var resting: bool = _profile.run.get("rest", false)
	_dive.text = "Avbryt stopp" if plan.stop else ("Stopp i leiren" if resting else "Stopp etter etappen")
	_title.text = "Langhvile" if resting else _profile.run.title
	_steps.count = route.sites.size()
	_steps.stage = plan.stage
	_steps.queue_redraw()
	_stage_label.text = "Etappe %d av %d" % [plan.stage + 1, _steps.count]
	_dive.tooltip_text = "Gruppa fullfører denne etappen før den vender tilbake til leiren."
	_dungeon_summary(0)
	_brief.text = "Gruppa hviler i leiren. Neste runde starter med full helse." if resting else _profile.run.events[0].text
	_brief.tooltip_text = _brief.text
	if _profile.run.get("setup",{}).has("region"):
		var region: Dictionary = _profile.run.setup.region
		var tactic: String = _profile.run.setup.get("tactic", _profile.tactic)
		var path_hint: String = DungeonMap.TESTS[region.skill] if tactic == "careful" else "Patruljeposten"
		if tactic == "bold":
			path_hint = region.labels.get("vault", path_hint)
		_brief.text = "Veivalg · %s     /     Boss · %s" % [path_hint,route.boss]
		_title.tooltip_text = _brief.text


func _dungeon_summary(defeated: int) -> void:
	var plan: Dictionary = _profile.dungeon
	var report: Dictionary = _profile.report
	var goal := "Til jeg stopper"
	if plan.rounds:
		goal = "%d av %d forsøk" % [report.clears + report.retreats,plan.rounds]
	elif plan.target:
		goal = "Til nivå %d" % plan.target
	var total := int(report.get("kills",0)) + defeated
	var goods := PackedStringArray()
	for id: String in report.loot:
		goods.append("%d × %s" % [report.loot[id], Loot.title(id)])
	_haul.text = "Ingen funn ennå." if goods.is_empty() else ", ".join(goods)
	_haul.tooltip_text = "\n".join(goods)
	_values[0].text = str(total)
	_values[1].text = str(report.xp)
	_values[2].text = str(report.gold)
	var wins := "1 seier" if report.clears == 1 else "%d seire" % report.clears
	var retreats := "1 retrett" if report.retreats == 1 else "%d retretter" % report.retreats
	_tally.text = wins + "    ·    " + retreats
	var strategy := Dungeons.stage_strategy(_profile)
	var trial: String = strategy.trial
	if trial != "normal":
		goal += " · " + Options.Mastery.TRIALS[trial]
	goal += Tactics.danger_label(strategy.curses)
	_description.text = "%s taktikk    ·    %s" % [Tactics.ROUTES[_profile.run.get("setup", {}).get("tactic", _profile.tactic)], goal]


func _show_training(open: bool) -> void:
	_training.visible = open
	_squad.visible = (_mode.selected == 0 or _quest_detail.visible) and not open
	_last_log_index = -2


func _navigation(button: Button, symbol: String) -> void:
	button.icon = Art.icon(symbol, 18)
	button.add_theme_font_size_override("font_size",14)
	button.add_theme_constant_override("h_separation", 4)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "disabled"]:
		button.add_theme_stylebox_override(state, _style(Color.TRANSPARENT, Color.TRANSPARENT, 4, 6, 5))
	button.add_theme_stylebox_override("hover", _style(Color("#213b49"), BORDER, 4, 6, 5))
	button.add_theme_color_override("font_hover_color", GOLD)


func _add_site_option(title: String, id: String) -> void:
	_site_choice.add_item(title)
	_site_choice.set_item_metadata(_site_choice.item_count - 1, id)


func _travel_to(number: int) -> void:
	if number >= 1 and number <= Locations.adventures.size():
		_select_adventure(Locations.adventures[number - 1].id)


func _choose_site(index: int) -> void:
	_select_adventure(_site_choice.get_item_metadata(index))


func _select_adventure(id: String) -> void:
	if not _profile.run.is_empty() or _generating:
		return
	_mode.select(1)
	var candidate := _profile.duplicate(true)
	candidate.location = id
	if _commit(candidate):
		_status.text = _gm.endpoint
		_set_log_visible(false)
	_sync_profile()
	_tick()


func _sync_chapter(locked: bool) -> void:
	var site := Locations.get_location(_profile.location)
	var number: int = site.get("number", 0)
	var chapter := maxi(0, floori((number - 1) / 10.0))
	_chapter.select(chapter)
	_chapter.disabled = locked
	_site_choice.disabled = locked
	_next_quest.disabled = locked or number == Locations.adventures.size()
	_site_choice.clear()
	if chapter == 0:
		_add_site_option("Prolog · Den stengte gruven", Locations.MINE)
	for i in range(chapter * 10, chapter * 10 + 10):
		var entry: Dictionary = Locations.adventures[i]
		var flag := "✓ " if _profile.cleared.has(entry.id) else ""
		_add_site_option("%s%02d · %s" % [flag, i + 1, entry.name], entry.id)
	_site_choice.select(number if chapter == 0 else (number - 1) % 10)
	_quest_count.text = "%d / %d" % [_profile.cleared.size(), Locations.adventures.size()]
	if number > 10:
		_quest_detail.text = "Målbonus · %s    +6 / +12 gull" % Characters.SKILLS[site.skill].title
		if not site.boss.is_empty():
			_quest_detail.text += "      /      Sjef · " + site.boss


func _default_adventure() -> Dictionary:
	if _profile.location == Locations.MINE:
		return Adventures.DEFAULT
	return Locations.get_location(_profile.location).quest


func _active_adventure() -> Dictionary:
	if _profile.location == Locations.MINE:
		return _profile.adventure
	return _profile.generated_locations.get(_profile.location, _default_adventure())


func _show_credits() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Regelgrunnlag og kreditering"
	var notice := RichTextLabel.new()
	notice.text = FileAccess.get_file_as_string("res://game/credits.txt")
	notice.custom_minimum_size = Vector2(570, 365)
	notice.selection_enabled = true
	dialog.add_child(notice)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(630, 410))


func _open_equipment(member := 0) -> void:
	_open_character_sheet(member)
	if _character_sheet != null:
		_character_sheet.show_equipment()


func _equip_item(member: int, slot: String, id: String, planning: bool) -> void:
	if _workshop.disabled or planning != (not _profile.dungeon.is_empty() and _profile.guild.is_empty()):
		return
	if slot not in ["kit", "armor_kit", "gear", "engraving"] and not Loot.SLOTS.has(slot):
		return
	var party: Array = _profile.dungeon.get("next_party", _profile.party).duplicate(true)
	if member < 0 or member >= party.size():
		return
	var person: Dictionary = party[member]
	if id.is_empty() and slot != "kit":
		person.erase(slot)
		if not Loot.can_engrave(person):
			person.erase("engraving")
	elif Characters.valid_option(person.build, slot, id, person):
		person[slot] = id
	else:
		return
	if not Loot.fits(_profile, party):
		return
	var candidate := _profile.duplicate(true)
	Dungeons.set_party(candidate, party)
	if _commit(candidate):
		_sync_profile()
	elif _character_sheet != null:
		_character_sheet.show_save_failure()


func _configure_sheet(member := -1) -> void:
	_character_sheet.configure(_profile.party, _profile.xp, _profile.training,
		not _profile.run.is_empty() or _generating, member, not _profile.dungeon.is_empty() and _profile.guild.is_empty(),
		_profile.stock, _profile.dungeon.get("next_party", []), _profile.prestige)


func _open_character_sheet(member := -1) -> void:
	if _setup != null or _character_sheet != null or _profile.party.is_empty():
		return
	_game_ui.hide()
	_character_sheet = CharacterSheet.new()
	_character_sheet.closed.connect(_close_character_sheet)
	_character_sheet.edit_requested.connect(_edit_from_sheet)
	_character_sheet.equip_requested.connect(_equip_item)
	_character_sheet.shop_requested.connect(func(index: int) -> void:
		_close_character_sheet()
		_open_ledger(true, index))
	add_child(_character_sheet)
	_sound.add_controls(_character_sheet.find_child("Language", true, false))
	_configure_sheet(member)
	_tick()


func _close_character_sheet() -> void:
	if _character_sheet == null:
		return
	remove_child(_character_sheet)
	_character_sheet.queue_free()
	_character_sheet = null
	_game_ui.show()
	_sync_profile()


func _edit_from_sheet(member: int, step: int, level: int) -> void:
	if _character_sheet == null or _workshop.disabled:
		return
	_edit_member = member
	_close_character_sheet()
	_open_character_setup()
	_setup.focus_member(member, step, level)


func _open_character_setup() -> void:
	if _setup != null:
		return
	_game_ui.hide()
	_setup = CharacterSetup.new()
	_setup.strategy = _profile.dungeon.get("next_strategy", Dungeons.active_strategy(_profile)).duplicate(true)
	_setup.presets = _profile.presets
	_setup.save_library = _save_library
	_setup.sound = _sound
	_setup.route = _route_id()
	_setup.browse.connect(_open_book)
	_setup.selected.connect(_choose_party)
	_setup.continue_selected.connect(_close_character_setup)
	add_child(_setup)
	_sound.add_controls(_setup.find_child("Language", true, false))
	_configure_workshop()


func _save_library(presets: Dictionary) -> bool:
	var candidate := _profile.duplicate(true)
	candidate.presets = presets.duplicate(true)
	return _commit(candidate)


func _configure_workshop() -> void:
	_setup.configure(_profile.dungeon.get("next_party", _profile.party), _workshop.disabled,
		Expedition.level_for(_profile.xp), _profile.training, _profile.sigils, _profile.stock, not _profile.dungeon.is_empty(), _profile.prestige)


func _close_character_setup() -> void:
	if _profile.party.is_empty() or _setup == null:
		return
	remove_child(_setup)
	_setup.queue_free()
	_setup = null
	_game_ui.show()
	_sync_profile()
	if _edit_member >= 0:
		var member := _edit_member
		_edit_member = -1
		_open_character_sheet(member)


func _choose_party(party: Array) -> void:
	if _workshop.disabled:
		return
	var clean := Characters.roster(party)
	if clean.is_empty() or clean.size() != party.size() or not clean.all(Characters.creation_complete) or not Loot.fits(_profile, clean):
		return
	var candidate := _profile.duplicate(true)
	Dungeons.set_party(candidate, clean)
	if _setup != null:
		Dungeons.set_strategy(candidate, _setup.strategy)
	if _commit(candidate):
		_close_character_setup()
	elif _setup != null:
		_setup.show_save_failure()


func _choose_tactic(index: int) -> void:
	var candidate := _profile.duplicate(true)
	var plan := Dungeons.active_strategy(candidate)
	plan.tactic = "careful" if index == 0 else "bold"
	Dungeons.set_strategy(candidate, plan)
	_commit(candidate)
	_sync_profile()


func _unlock(id: String) -> void:
	if not _profile.run.is_empty() or _available_points() <= 0 or _profile.training.has(id):
		return
	var candidate := _profile.duplicate(true)
	candidate.training.append(id)
	_commit(candidate)
	_sync_profile()


func _start_expedition() -> void:
	if not _profile.run.is_empty() or _generating or _profile.party.is_empty():
		return
	_mode.select(1)
	var candidate := _profile.duplicate(true)
	candidate.run = Expedition.simulate_party(_active_adventure(), candidate.party, candidate.tactic,
		Expedition.level_for(candidate.xp), candidate.training, randi(), Time.get_unix_time_from_system(), candidate.location, {}, candidate.prestige)
	if candidate.run.is_empty():
		return
	if _commit(candidate):
		_set_log_visible(false)
	_sync_profile()


func _generate_adventure() -> void:
	if _generating or not _profile.run.is_empty() or _model.text.strip_edges().is_empty():
		return
	_generating = true
	_status.text = "Den lokale modellen skriver et oppdrag …"
	var notes := "%s på nivå %d. %s." % [
		Characters.CLASSES[_profile.build].title, Expedition.level_for(_profile.xp), _tactic.text,
	]
	if _profile.party.size() > 1:
		var classes := PackedStringArray()
		for member: Dictionary in _profile.party:
			classes.append(Characters.CLASSES[member.build].title)
		notes = "Gruppa består av %s. Nivå %d. %s." % [", ".join(classes), Expedition.level_for(_profile.xp), _tactic.text]
	if not _profile.last_run.is_empty():
		notes += " Forrige oppdrag var «%s» og %s." % [
			_profile.last_run.title, "ble fullført" if _profile.last_run.success else "endte med retrett",
		]
	_gm.generate(_model.text.strip_edges(), notes, Locations.get_location(_profile.location))
	_sync_profile()


func _gm_finished(adventure: Dictionary, message: String) -> void:
	_generating = false
	_status.text = message
	if not adventure.is_empty():
		var candidate := _profile.duplicate(true)
		if candidate.location == Locations.MINE:
			candidate.adventure = adventure
		else:
			candidate.generated_locations[candidate.location] = adventure
		_commit(candidate)
	_sync_profile()


func _use_original() -> void:
	var candidate := _profile.duplicate(true)
	if candidate.location == Locations.MINE:
		candidate.adventure = Adventures.DEFAULT.duplicate()
	else:
		candidate.generated_locations.erase(candidate.location)
	_status.text = "Det håndskrevne oppdraget er valgt."
	_commit(candidate)
	_sync_profile()


func _commit(candidate: Dictionary) -> bool:
	if ProfileStore.write(candidate, profile_path) != OK:
		_status.show()
		_status.text = "Lagring feilet. Spillet beholder sist lagrede fremdrift."
		return false
	_profile = candidate
	if has_node("CampHub"):
		$CampHub.profile_changed()
	if _status.text.begins_with("Lagring"):
		_status.text = _gm.endpoint
	return true


func _offer_prestige() -> void:
	if _generating or not Expedition.can_prestige(_profile):
		return
	var next: int = _profile.prestige + 1
	var dialog := ConfirmationDialog.new()
	dialog.exclusive = true
	dialog.name = "PrestigeConfirmation"
	dialog.get_label().auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	dialog.title = "Prestisje %d · Ny runde" % next
	dialog.ok_button_text = "Start på nivå 1"
	dialog.cancel_button_text = "Avbryt"
	_prestige_message(dialog,next)
	dialog.confirmed.connect(_confirm_prestige.bind(next))
	dialog.visibility_changed.connect(func():
		if not dialog.visible:
			dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered()


func _prestige_message(dialog: ConfirmationDialog, next: int) -> void:
	var lines := PackedStringArray()
	for hero in _profile.party:
		var order := Characters.Prestige.plan(hero)
		var id: String = order[next-1]
		var step := order.slice(0,next).count(id)
		lines.append("%s  →  %s %d" % [hero.name,tr(Characters.Prestige.CLASSES[id].title),step])
		var active: String = Characters.Prestige.Ascended.LEGACY.get(id,id)
		if step == 1:
			lines.append(tr(Characters.Prestige.Ascended.EXTRA[active][2]))
	dialog.dialog_text = tr("Hele gruppa går fra nivå 20 til nivå 1 med 0 XP. Dette kan ikke angres.") + "\n" \
		+ tr("Gull, utstyr, trening, utforskning og byggeplaner beholdes.") + "\n" \
		+ tr("Høynivåevner låses opp igjen etter hvert som gruppa stiger i nivå.") + "\n\n" \
		+ "\n".join(lines) + "\n\n" + tr("Prestisjeklasser kan endres fritt i figurverkstedet.")


func _confirm_prestige(expected: int) -> void:
	if _generating or expected != _profile.prestige + 1:
		return
	var candidate := _profile.duplicate(true)
	if Expedition.ascend(candidate) and _commit(candidate):
		_sync_profile()
		_tick()
		_open_character_setup()
		_setup._pick_step(CharacterSetup.PRESTIGE_STEP)


func _available_points() -> int:
	var earned := Expedition.MAX_LEVEL - 1 if _profile.prestige > 0 else Expedition.level_for(_profile.xp) - 1
	return maxi(0,mini(earned,Expedition.TRAINING.size()) - _profile.training.size())


func _sync_profile() -> void:
	var running: bool = not _profile.run.is_empty()
	if not _profile.dungeon.is_empty():
		_route.select(maxi(0,Dungeons.ROUTES.keys().find(_profile.dungeon.get("id","deep"))))
	var guild: Dictionary = _profile.guild
	_guild_button.text = "Laugsplan" if guild.is_empty() else "%d/%d · Plan" % [guild.index+1,guild.rows.size()]
	_guild_button.disabled = _profile.party.is_empty() or _generating
	if _guild_board != null:
		_guild_board.profile = _profile
		_guild_board._refresh()
	var adventure := _active_adventure()
	_title.text = adventure.title
	_brief.custom_minimum_size.y = 26
	_brief.text = adventure.brief
	_brief.tooltip_text = adventure.brief
	_sync_chapter(running or _generating)
	_tactic.set_item_text(0, "Forsiktig · prøv den stille ruta")
	_tactic.set_item_text(1, "Dristig · velg den direkte ruta")
	var level := Expedition.level_for(_profile.xp)
	var xp_this_level := int(_profile.xp) % Expedition.XP_PER_LEVEL
	_stats.text = "%d gull" % _profile.gold if _profile.gold < 10000 else str(_profile.gold)
	_level.text = "Nivå %d" % level
	if _profile.prestige:
		_level.text += " · P%d" % _profile.prestige
	_level.tooltip_text = "Prestisje %d · %d XP totalt" % [_profile.prestige,_profile.xp + _profile.retired_xp]
	_prestige_button.visible = Expedition.can_prestige(_profile) and not _generating
	_prestige_button.text = "Prestisje %d" % (_profile.prestige + 1)
	_prestige_button.tooltip_text = "Se neste prestisjegrad og hva som beholdes før du velger."
	_title.tooltip_text = ""
	_xp.text = "Maksnivå · %d XP" % int(_profile.xp) if level == Expedition.MAX_LEVEL \
		else "%d / %d XP til neste nivå" % [xp_this_level, Expedition.XP_PER_LEVEL]
	_xp_bar.value = Expedition.XP_PER_LEVEL if level == Expedition.MAX_LEVEL else xp_this_level
	var title: String = Characters.CLASSES[_profile.build].title
	_character_heading.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_character_heading.text = _profile.character.get("name", "Eventyreren")
	var background: Dictionary = Characters.BACKGROUNDS.get(_profile.character.get("background", ""), {})
	_character_class.text = title if background.is_empty() else "%s · %s" % [title, background.title]
	_tactic.select(0 if _profile.tactic == "careful" else 1)
	var character := Expedition.stats(_profile.build, level, _profile.training,
		_profile.character.get("background", ""), _profile.character, _profile.prestige)
	_build_help.text = "Lås %+d   ·   Angrep %+d   ·   Forsvar %d" % [
		character.thievery, character.strike, character.armor,
	]
	_training_toggle.text = "Oppgraderinger · %d tilgjengelig" % _available_points()
	for id: String in _talents:
		var unlocked: bool = _profile.training.has(id)
		_talents[id].text = ("✓ " if unlocked else "") + TALENTS[id]
		_talents[id].disabled = running or unlocked or _available_points() <= 0
	var open_choices := 0
	_workshop.disabled = (running and _profile.dungeon.is_empty()) or _generating or not guild.is_empty()
	_workshop.text = "Neste gruppe ✓" if _profile.dungeon.has("next_party") or _profile.dungeon.has("next_strategy") else "Figurverksted"
	_workshop.tooltip_text = "Planlegg gruppa som drar etter langhvilen" if not _profile.dungeon.is_empty() else "Bygg gruppa"
	if not _workshop.disabled:
		for member: Dictionary in _profile.dungeon.get("next_party", _profile.party):
			open_choices += Characters.available_choices(member, level)
	if level == Expedition.MAX_LEVEL and running and _profile.prestige < Characters.Prestige.LIMIT:
		_xp.text = "Prestisje i leiren"
	_xp.visible = not _prestige_button.visible or open_choices == 0
	_level_choices.visible = open_choices > 0
	if open_choices:
		_level_choices.text = "Nivåvalg · %d" % open_choices
		if level < Expedition.MAX_LEVEL:
			_xp.text = "%d / %d XP" % [xp_this_level, Expedition.XP_PER_LEVEL]
		elif not running or _profile.prestige == Characters.Prestige.LIMIT:
			_xp.text = "%d XP" % _profile.xp
	_character_button.text = "Figurark"
	_character_button.tooltip_text = "Figurark · %d valg" % open_choices if open_choices else "Åpne figurarket (C)"
	_character_button.add_theme_color_override("font_color", GOLD if open_choices else INK)
	_character_button.disabled = _profile.party.is_empty()
	_equipment_button.disabled = _profile.party.is_empty()
	_tactic.disabled = running
	_depart.disabled = running or _generating
	_depart.text = "Ekspedisjonen går automatisk …" if running else "Start ekspedisjonen"
	_generate.disabled = running or _generating
	_model.editable = not _generating
	_handwritten.disabled = running or _generating or _active_adventure() == _default_adventure()
	_sync_dungeon(running)
	if _ledger != null:
		_ledger.refresh(_profile)
	_last_log_index = -2
	if _setup != null:
		_configure_workshop()
	if _character_sheet != null:
		_configure_sheet()


func _tick() -> void:
	if _profile.is_empty() or _world == null:
		return
	var now := Time.get_unix_time_from_system()
	var run: Dictionary = _profile.run
	if not run.is_empty() and now >= float(run.started_at) + float(run.duration):
		if Time.get_ticks_msec() >= _retry_save_at:
			var snapshot := _profile.duplicate(true)
			var was_dungeon: bool = not _profile.dungeon.is_empty()
			var rewards := {"level":Expedition.level_for(_profile.xp),"finds":0}
			var steps := Dungeons.advance(snapshot, now, 32, rewards)
			if steps > 0 and _commit(snapshot):
				rewards.end = Expedition.level_for(_profile.xp)
				rewards.steps = steps
				if rewards.end > rewards.level:
					_sound.play("level")
				var pending: bool = not _profile.run.is_empty() and now >= _profile.run.started_at + _profile.run.duration
				_rewards.committed(rewards,pending)
				if run.get("success", false) and now - float(run.started_at) - float(run.duration) < .55:
					_sound.play("loot" if was_dungeon and not _profile.run.is_empty() else "victory")
				_sync_profile()
				run = _profile.run
				if run.is_empty():
					if not _view_controls.cinema:
						_set_log_visible(true)
					run = _profile.last_run
					if was_dungeon and not has_node("CampHub") and not _view_controls.cinema and _guild_board == null and not is_instance_valid(_book) and _character_sheet == null and _setup == null:
						_open_ledger(false)
				elif now >= float(run.started_at) + float(run.duration):
					_title.text = "Henter inn fremdrift …"
					return
			else:
				_retry_save_at = Time.get_ticks_msec() + 5_000
	elif run.is_empty() and _mode.selected == 1 and not _profile.last_run.has("dungeon_id") \
			and _profile.last_run.get("location", Locations.MINE) == _profile.location \
			and _profile.last_run.get("party", _profile.party) == _profile.party:
		run = _profile.last_run

	var site: String = run.get("location", _profile.location if run.is_empty() else Locations.MINE)
	if not Locations.known(site):
		site = Locations.MINE
	var setup: Dictionary = run.get("setup", {})
	var region: Dictionary = setup.get("region", {})
	if run.is_empty() and _mode.selected == 1 and _quest_detail.visible:
		if _preview_id != site:
			_preview_region = Campaign.floor_for(Locations.get_location(site)).region
			_preview_id = site
		region = _preview_region
	if run.is_empty() and _mode.selected == 0:
		var route_id: String = _route_id()
		if _preview_id != route_id:
			_preview_id = route_id
			_preview_region = DungeonMap.generate(route_id, 0, 1776)
		region = _preview_region
	var location := Locations.get_location(site)
	_radar.visible = not region.is_empty() and not run.is_empty()
	if region.is_empty():
		_world.set_location(site)
		_world.set_run_setup(setup)
	else:
		_world.set_region(region)
	var conditions: Dictionary = setup.get("condition", {})
	_conditions.visible = not conditions.is_empty()
	if _conditions.visible:
		_conditions.text = "Forhold · " + String(conditions.name)
		_conditions.tooltip_text = conditions.text
	if run.is_empty():
		_sound.select(_sound.score_for(location, region, "", "", false, false), false)
		var adventure := _active_adventure()
		_world.set_party(_profile.party, 0, "", [])
		if _last_log_index != -1:
			_show_party_status(_profile.party, [], [])
		_world.show_position("entrance", "entrance", 0.0, _profile.build,
			adventure.get("direct_trial", "guard"), -1, "", 0.0, site == Locations.MINE and _is_rescue(adventure.title),
			false, true, adventure.get("quiet_trial") != "lock")
		_room.text = Locations.label(site, "entrance", 0.0) if region.is_empty() else (adventure.title if _mode.selected == 1 else DungeonMap.AREAS[region.theme][0])
		_trip_stats.auto_translate_mode = AUTO_TRANSLATE_MODE_INHERIT
		_trip_stats.text = "Klar til avreise"
		_trip_stats.tooltip_text = ""
		_resonance.hide()
		_live_line.text = "Velg taktikk og start når gruppa er klar."
		_progress.value = 0
		if _last_log_index != -1:
			_activity.auto_translate_mode = AUTO_TRANSLATE_MODE_INHERIT
			_activity.text = "Velg gruppe og taktikk, så går ekspedisjonen automatisk."
			if _mode.selected == 0 and _profile.last_run.get("dungeon_id") == _route_id():
				_activity.text = "Siste etappe · " + _profile.last_run.title + "\n" + _profile.last_run.events.back().text
			_last_log_index = -1
		return

	var elapsed := clampf(now - float(run.started_at), 0.0, float(run.duration))
	var events: Array = run.events
	var last_index := events.size() - 1
	var index := last_index
	for event_index in range(1, events.size()):
		if float(events[event_index].at) > elapsed:
			index = event_index - 1
			break
	var current: Dictionary = events[index]
	var resting: bool = run.get("rest",false)
	_sound.select(_sound.score_for(location, region, _profile.dungeon.get("id",""), current.room,
		setup.has("boss") and index < last_index, resting),resting)
	if _character_sheet != null and not _profile.run.is_empty():
		_character_sheet.set_current_health(current.get("party_hp", []), run.get("member_hp", []))
	var next: Dictionary = events[mini(index + 1, last_index)]
	var action_index := MineView.visual_index(events,index)
	var action: Dictionary = events[action_index]
	var cue: String = action.get("cue", "")
	var motion_start := float(current.at)
	if not cue.is_empty() or action.has("companion"):
		motion_start += 0.96
	var leg := 0.0
	if index < last_index:
		leg = clampf(inverse_lerp(motion_start, float(next.at), elapsed), 0.0, 1.0)
	var trial: String = run.get("direct_trial", "guard")
	if index != _last_log_index:
		_world.seek_encounter(events,action_index,run.get("front",0),index)
		_enemy_health = run.get("enemy_hp", Expedition.ENEMIES.get(trial, {}).get("hp", -1))
		_rescued_miner = false
		_find_taken = false
		_shaft_open = run.get("quiet_trial", "lock") != "lock"
		for event_index in range(index + 1):
			var event: Dictionary = events[event_index]
			if event_index == action_index:
				_enemy_before_hit = _enemy_health
			_enemy_health = event.get("enemy_hp", _enemy_health)
			_rescued_miner = _rescued_miner or event.room == "goal"
			_find_taken = _find_taken or event.has("bonus")
			if event.room == "quiet" and event_index < last_index and events[event_index + 1].room == "goal":
				_shaft_open = true
	var party: Array = run.get("party", [])
	var front := clampi(_party_lead(run, action, next),0,maxi(0,party.size()-1))
	var prior := ""
	for event_index in range(index - 1, -1, -1):
		if events[event_index].room != current.room:
			prior = events[event_index].room
			break
	var shown_build: String = party[front].build if not party.is_empty() else _profile.build
	_world.set_party(party, front, prior, current.get("party_hp", []))
	if index != _last_log_index:
		if not _profile.run.is_empty():
			_sound.event(run, action_index, elapsed - float(current.at), shown_build)
		_show_party_status(party if not party.is_empty() else _profile.party, current.get("party_hp", []),
			run.get("member_hp", []), current.get("party_effects", {}))
		for i in range(_squad_rows.size()):
			var active: bool = action.get("actor", -1) == i
			_squad_rows[i].hero.add_theme_color_override("font_color", GOLD if active else INK)
	_world.set_find_visible(not _find_taken)
	_world.show_position(current.room, next.room, leg, shown_build,
		trial, MineView.EnemyMotion.display_hp(_enemy_before_hit, _enemy_health, cue, elapsed - float(current.at)), cue,
		elapsed - float(current.at), site == Locations.MINE and _is_rescue(run.title), _rescued_miner,
		int(action.get("damage", 1)) > 0 or cue == "rune_ward", _shaft_open, action)
	if not region.is_empty():
		_radar.track(region, _world._hero.position, events, index)
	_progress.value = 100 * elapsed / float(run.duration)
	var caption: String
	if run.get("rest", false):
		caption = "Langhvile · %d s til neste runde" % ceili(run.duration - elapsed)
	elif index == last_index:
		caption = "Fullført · " + run.title if run.success else "Retrett · " + run.title
		if run.has("level_gained"):
			caption += " · Nivå %d" % int(run.level_gained)
	else:
		caption = Locations.label(site, current.room, _world._hero.position.y) if region.is_empty() else region.labels[current.room]
	if _room.text != caption:
		_room.text = caption
	_trip_stats.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_trip_stats.text = "%02d:%02d  /  %02d:%02d" % [floori(elapsed / 60), int(elapsed) % 60,
		floori(run.duration / 60.0), int(run.duration) % 60]
	_trip_stats.tooltip_text = "Gruppas helse · %d / %d HP" % [current.hp, run.max_hp]
	if index != _last_log_index:
		if _action_panel.visible:
			_show_action(action, party)
		if not region.is_empty() and not _profile.dungeon.is_empty():
			var defeated := 0
			for i in range(index + 1):
				if events[i].get("cue") == "hero_attack" and events[i].enemy_hp == 0:
					defeated += 1
			_dungeon_summary(defeated)
		if _last_log_index < 0 or index < _last_log_index:
			_activity.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
			_activity.clear()
			_log_charge = setup.get("resonance",-1)
			_last_log_index = -1
		for event_index in range(_last_log_index+1,index+1):
			var event: Dictionary = events[event_index]
			_log_charge = event.get("resonance",_log_charge)
			if not event.text.is_empty():
				_activity.add_text("%02ds   %s\n" % [event.at,tr(event.text)])
		_resonance.visible = _log_charge >= 0 and not resting
		if _resonance.visible:
			_resonance.text = "Resonans %d/%d" % [_log_charge,Options.Resonance.CAP]
		var full_text: String = current.text.replace("\n", "  ·  ")
		_live_line.tooltip_text = full_text
		var actor: int = current.get("actor",-1)
		var name: String = party[actor].name if actor >= 0 and actor < party.size() and cue == "hero_attack" else ""
		_live_line.text = _short_log(full_text,name) if not full_text.is_empty() else _room.text
		_last_log_index = index


func _short_log(message: String, actor_name := "") -> String:
	# Keep the action and result visible. The full roll stays in the expandable log.
	var roll := message.find(" · d20 ")
	if roll < 0:
		return message
	var result := message.find(" · ", roll + 7)
	if result < 0:
		return message
	var action := message.left(roll)
	# Technique and trait prefixes can otherwise push the amount off the right edge.
	if not actor_name.is_empty():
		action = actor_name + " · " + action.rsplit(" · ",true,1)[-1]
	return action + message.substr(result)


func _show_action(event: Dictionary, party: Array) -> void:
	var details: Dictionary = {}
	var symbol := "compass"
	var cue: String = event.get("cue", "")
	var actor: int = event.get("actor", -1)
	_action_actor.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED if actor >= 0 and actor < party.size() and not event.has("enemy_skill") else AUTO_TRANSLATE_MODE_INHERIT
	_action_actor.text = party[actor].name if actor >= 0 and actor < party.size() else _room.text
	if event.has("rune"):
		details = Options.SPELLS[event.rune]
		symbol = "star"
	elif event.has("signature"):
		details = Characters.SIGNATURES[event.signature]
		symbol = "heart" if cue == "treatment" else "shield"
	elif event.has("skill"):
		details = Characters.SKILLS[event.skill]
		symbol = "flag"
	elif event.has("move") or event.get("heavy", false):
		var move: String = event.get("move","heavy")
		details = Tactics.MOVES.get(move,{"title":Tactics.ACTIONS.get(move,"Angrep"),"effect":event.text})
		symbol = "fight"
	elif cue in ["hero_attack", "enemy_attack", "treatment"]:
		symbol = "heart" if cue == "treatment" else "fight"
		details = {"title":"Kampbehandling" if cue == "treatment" else "Angrep", "effect":event.text}
	else:
		details = {"title":"Ekspedisjonen", "effect":event.text}
	if event.has("enemy_skill"):
		details = Expedition.Bestiary.TRAITS[event.enemy_skill]
		_action_actor.text = event.get("attacker", "Fiender")
		symbol = "foe"
	elif event.has("technique") and not event.has("rune"):
		details = Techniques.ALL[event.technique]
		symbol = "fight"
	if event.has("technique") and event.has("rune"):
		_action_actor.text += "  ·  " + tr(Techniques.ALL[event.technique].title)
	_action_title.text = details.title
	_action_text.text = details.effect
	_action_icon.texture = Art.icon(symbol, 24, GOLD)
	_action_text.tooltip_text = event.text


func _party_lead(run: Dictionary, current: Dictionary, next: Dictionary) -> int:
	var party: Array = run.get("party", [])
	if party.is_empty():
		return 0
	if current.get("cue") in ["enemy_attack","hazard"] and current.has("target"):
		return int(current.target)
	if current.has("actor"):
		return int(current.actor)
	var quiet: bool = current.room == "quiet" or next.room == "quiet"
	var direct: bool = current.room == "direct" or next.room == "direct"
	var preferred := int(run.get("scout", 0)) if quiet else (int(run.get("front", 0)) if direct else 0)
	var hp: Array = current.get("party_hp", [])
	if preferred >= 0 and preferred < party.size() and (hp.is_empty() or (preferred < hp.size() and hp[preferred] > 0)):
		return preferred
	for index in range(hp.size()):
		if hp[index] > 0:
			return index
	return 0


func _show_party_status(party: Array, hp: Array, maximum: Array, effects := {}) -> void:
	if _mode.selected == 0 or _quest_detail.visible:
		_build_help.hide()
		_party_quick.hide()
		for i in range(_squad_rows.size()):
			var row: Dictionary = _squad_rows[i]
			row.row.visible = i < party.size()
			if i >= party.size():
				continue
			var person: Dictionary = party[i]
			row.portrait.show_build(person.build,person.get("origin",""))
			row.hero.text = person.name
			row.hero.tooltip_text = person.name
			row.hero.add_theme_color_override("font_color", INK)
			row.job.text = Characters.CLASSES[person.build].title
			row.portrait.get_parent().auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
			row.portrait.get_parent().tooltip_text = tr("Åpne figurarket til") + " " + person.name
			var max_hp: int = maximum[i] if maximum.size() == party.size() else Expedition.stats(
				person.build, Expedition.level_for(_profile.xp), _profile.training, person.background, person, _profile.prestige).hp
			var current: int = hp[i] if hp.size() == party.size() else max_hp
			row.effects.show_for(i, effects if current > 0 else {})
			row.bar.max_value = max_hp
			row.bar.value = current
			row.health.text = "%d / %d HP" % [current, max_hp]
			var tint := Art.health_color(current, max_hp)
			row.health.add_theme_color_override("font_color", tint)
			row.bar.add_theme_stylebox_override("fill", _style(tint, tint, 3))
		return
	_party_quick.visible = party.size() > 1 or (party.size() == 1 and not hp.is_empty())
	_build_help.visible = not _party_quick.visible
	if not _party_quick.visible:
		if party.is_empty():
			return
		var member: Dictionary = party[0]
		var sheet := Expedition.stats(member.build, Expedition.level_for(_profile.xp), _profile.training, member.background, member, _profile.prestige)
		_build_help.text = "Lås %+d   ·   Angrep %+d   ·   Forsvar %d" % [sheet.thievery, sheet.strike, sheet.armor]
		return
	_character_heading.auto_translate_mode = AUTO_TRANSLATE_MODE_INHERIT
	_character_heading.text = "Gruppa"
	_character_class.text = "%d eventyrere" % party.size() if party.size() > 1 else Characters.CLASSES[party[0].build].title
	for i in range(_party_labels.size()):
		var label := _party_labels[i]
		label.get_parent().visible = i < party.size()
		if i >= party.size():
			continue
		_quick_effects[i].show_for(i, effects if hp.size() > i and hp[i] > 0 else {})
		var member: Dictionary = party[i]
		var detail := tr(Characters.CLASSES[member.build].title)
		var hurt := false
		if hp.size() == party.size() and maximum.size() == party.size():
			detail = "%d/%d HP" % [hp[i], maximum[i]]
			hurt = int(hp[i]) < int(maximum[i])
		label.text = "%s · %s" % [String(member.name).get_slice(" ", 0), detail]
		label.tooltip_text = "%s · %s" % [member.name, detail]
		label.add_theme_color_override("font_color", GOLD if hurt else MUTED)



func _set_log_visible(expanded: bool) -> void:
	_log_toggle.set_pressed_no_signal(expanded)
	_log_toggle.text = "Skjul logg" if expanded else "Eventyrlogg"
	_activity.visible = expanded
	if expanded:
		_activity.set_deferred("scroll_following", true)


func _is_rescue(title: String) -> bool:
	return title == Adventures.DEFAULT.title


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	if font_size >= 17:
		label.add_theme_font_override("font", DISPLAY_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label


func _panel(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(PANEL, BORDER, 5, 15, 14))
	parent.add_child(panel)
	return panel


func _bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 7
	bar.add_theme_stylebox_override("background", _style(Color("#293e50"), Color("#293e50"), 4))
	bar.add_theme_stylebox_override("fill", _style(color, color, 4))
	return bar


func _theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = 15
	for type in ["Button", "OptionButton", "LineEdit", "PopupMenu"]:
		result.set_color("font_color", type, INK)
		result.set_color("font_hover_color", type, INK)
		result.set_color("font_pressed_color", type, INK)
		result.set_color("font_disabled_color", type, Color("#8398aa"))
	for type in ["Button", "OptionButton", "LineEdit"]:
		result.set_stylebox("normal", type, _style(Color("#203549"), BORDER, 6, 10, 5))
		result.set_stylebox("hover", type, _style(Color("#2a475c"), MINT, 6, 10, 5))
		result.set_stylebox("pressed", type, _style(Color("#102534"), MINT, 6, 10, 5))
		result.set_stylebox("disabled", type, _style(Color("#11202e"), BORDER, 6, 10, 5))
		var focus := _style(Color.TRANSPARENT, GOLD, 6, 10, 5)
		result.set_stylebox("focus", type, focus)
	result.set_stylebox("panel", "PopupMenu", _style(PANEL, BORDER, 6, 8, 6))
	result.set_stylebox("hover", "PopupMenu", _style(Color("#2a475c"), BORDER, 4))
	result.set_color("default_color", "RichTextLabel", MUTED)
	return result


func _style(fill: Color, outline: Color, radius: int, padding_x := 0, padding_y := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding_x
	style.content_margin_right = padding_x
	style.content_margin_top = padding_y
	style.content_margin_bottom = padding_y
	return style

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_last_log_index = -2
		_sync_profile.call_deferred()
		var dialog := get_node_or_null("PrestigeConfirmation") as ConfirmationDialog
		if dialog and dialog.visible:
			_prestige_message(dialog,_profile.prestige+1)
