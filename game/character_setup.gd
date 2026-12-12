extends Control

signal selected(party: Array)
signal browse(build: String)
signal continue_selected

const Language = preload("res://game/language.gd")
const Art = preload("res://game/hud_art.gd")
const Techniques = preload("res://game/techniques.gd")
const SetDetails = preload("res://game/set_details.gd")
const Loot = preload("res://game/loot.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Characters = preload("res://game/characters.gd")
const Options = preload("res://game/build_options.gd")
const Expedition = preload("res://game/expedition.gd")
const CharacterPortrait = preload("res://game/character_portrait.gd")

const INK := Art.TEXT
const MUTED := Art.MUTED
const GOLD := Art.INK
const MINT := Art.JADE
const BASE := Art.BASE
const PANEL := Art.SURFACE
const BORDER := Art.EDGE

const StrategyEditor = preload("res://game/strategy_editor.gd")
var strategy := {}
var presets := {}
var save_library: Callable
var route := "deep"
var _editor: StrategyEditor
var _strategy_button: Button
var _frame: MarginContainer

const LEVEL_STEP := 6
const PRESTIGE_STEP := 7
const Prestige = preload("res://game/prestige.gd")
var _prestige := 0
var _prestige_button: Button

var _level_button: Button
var _next_choice: Button
var _source := []
var _drafts := [{}, {}, {}, {}]
var _slot := 0
var _step := 0
var _planner := false
var _undo := {}
var _suggestions := {}
var _level_filter := 0
var _level := 1
var _training := []
var _sigils := []
var _stock := {}
var _locked := false
var _planning := false
var _loaded := false
var _dirty := false
var sound: Node
var _continue: Button
var _choose: Button
var _editor_panel: PanelContainer
var _preview_panel: PanelContainer
var _picker: PanelContainer
var _cards := {}
var _card_grid: GridContainer
var _candidate := {}
var _description: Label
var _recruit: Button
var _custom: Button
var _cancel: Button
var _scroll: ScrollContainer
var _apply: Button
var _remove: Button
var _complete_start: Button
var _name_input: LineEdit
var _guidance: Label
var _slot_buttons: Array[Button] = []
var _tabs: Array[Button] = []
var _options: VBoxContainer
var _option_scroll: ScrollContainer
var _group_grid: GridContainer
var _gallery: VBoxContainer
var _groups := {}
var _active_group := ""
var _page := Vector3i(-1, -1, -1)
var _search: LineEdit
var _search_group := ""
var _next_start: Button
var _missing := {}
var _undo_button: Button
var _sheet_identity: VBoxContainer
var _sheet_header: VBoxContainer
var _sheet: VBoxContainer
var _layout: BoxContainer
var _portrait: CharacterPortrait
var _turntable: HSlider


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Art.backdrop(self)

	var frame := MarginContainer.new()
	_frame = frame
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 25)
	add_child(frame)
	var page := _stack(frame, 15)

	var heading := _row(page, 12)
	heading.add_child(Art.glyph("forge", 36))
	var title_block := _stack(heading, 1)
	title_block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_block.add_child(_label("Figurverksted", 32))
	var subtitle := _label("Sett sammen gruppa og sammenlign figurene.", 14, MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_block.add_child(subtitle)
	_choose = _button("Velg ferdig figur")
	_choose.icon = Art.icon("party")
	_choose.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_choose.pressed.connect(_open_picker)
	heading.add_child(_choose)
	var book := _button("Evnebok")
	book.icon = Art.icon("book")
	book.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	book.pressed.connect(func() -> void: browse.emit(_candidate.get("build", _drafts[_slot].get("build", "runecaster"))))
	heading.add_child(book)
	if sound and sound.has_signal("camp_requested"):
		var help := _button("Leir")
		help.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		help.pressed.connect(func(): sound.camp_requested.emit())
		heading.add_child(help)
	Language.picker(heading)
	_continue = _button("Til spillet")
	_continue.icon = Art.icon("back")
	_continue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_continue.pressed.connect(func() -> void: continue_selected.emit())
	heading.add_child(_continue)
	page.add_child(Art.new("rule"))

	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	_layout = BoxContainer.new()
	_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_layout.add_theme_constant_override("separation", 13)
	scroll.add_child(_layout)
	resized.connect(_fit_layout)
	_build_roster()
	_build_picker()
	_build_editor()
	_build_sheet()
	var footer := _row(page, 12)
	_guidance = _label("", 13, MUTED)
	_guidance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guidance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(_guidance)
	_next_start = _button("")
	_next_start.pressed.connect(_go_to_missing)
	footer.add_child(_next_start)
	_apply = _button("Bruk gruppa", true)
	_apply.icon = Art.icon("party", 20, INK)
	_apply.custom_minimum_size = Vector2(166, 43)
	_apply.pressed.connect(_save_party)
	footer.add_child(_apply)
	_fit_layout()


func add_preset(id: String, entry: Dictionary) -> void:
	presets[id] = entry
	if _editor:
		_editor.presets[id] = entry.duplicate(true)
		_editor._refresh()
	else:
		_refresh()


func configure(party: Array, locked: bool, level := 1, training := [], sigils := [], stock := {}, planning := false, prestige := 0) -> void:
	if _loaded and _prestige == prestige and _source == party and _level == level and _training == training and _planning == planning and _locked == locked and _stock == stock and _sigils == sigils:
		return
	_prestige = prestige
	_planning = planning
	_stock = stock.duplicate()
	_level = level
	_training = training.duplicate()
	_locked = locked
	_sigils = sigils.duplicate()
	if _editor != null:
		_editor.stock = stock
		_editor.sigils = sigils
		_editor.level = level
		_editor.training = training
		_editor.prestige = prestige
		return
	if _loaded and (_dirty or _planner):
		_refresh()
		return
	if not _loaded or party != _source:
		_source = party.duplicate(true)
		_drafts = [{}, {}, {}, {}]
		for index in range(mini(party.size(), _drafts.size())):
			_drafts[index] = party[index].duplicate(true)
		_slot = 0
		_loaded = true
		_candidate = {}
	if locked:
		_candidate = {}
	_undo.clear()
	_suggestions.clear()
	_planner = false
	_refresh()


func focus_member(member: int, step := 0, level := 0) -> void:
	if member < 0 or member >= _drafts.size() or _drafts[member].is_empty():
		return
	_candidate = {}
	_slot = member
	_step = step
	_level_filter = level
	_continue.text = "Til figurarket"
	_refresh()


func open_level_choices() -> void:
	_step = LEVEL_STEP
	_level_filter = 0
	_jump_to_choice()


func _jump_to_choice() -> void:
	# Visit each unlocked level in order, cycling through all heroes at that level.
	var pages: Array[Vector2i] = []
	for index in range(_drafts.size()):
		var member: Dictionary = _drafts[index]
		if member.is_empty():
			continue
		for level: int in Characters.pending_by_level(member, _level):
			pages.append(Vector2i(level, index))
	if not pages.is_empty():
		pages.sort()
		var next := pages.bsearch(Vector2i(_level_filter, _slot), false) % pages.size()
		_level_filter = pages[next].x
		_slot = pages[next].y
	_refresh()


func show_save_failure() -> void:
	_dirty = true
	_guidance.text = "Kunne ikke lagre gruppa. Prøv igjen."


func _fit_layout() -> void:
	_layout.vertical = size.x < 1150
	for panel in [_picker, _editor_panel, _preview_panel]:
		panel.custom_minimum_size.y = 560 if _layout.vertical else 0
	_card_grid.columns = 3 if size.x >= 1180 or _layout.vertical else 2


func _build_roster() -> void:
	var panel := _panel(_layout)
	panel.custom_minimum_size.x = 218
	var stack := _stack(panel, 9)
	stack.add_child(_label("Gruppa", 19, GOLD))
	for index in range(Characters.PARTY_LIMIT):
		var slot := _button("")
		slot.alignment = HORIZONTAL_ALIGNMENT_LEFT
		slot.custom_minimum_size.y = 68
		slot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		slot.pressed.connect(_pick_slot.bind(index))
		stack.add_child(slot)
		_slot_buttons.append(slot)
	_level_button = _button("Bygg per nivå")
	_level_button.icon = Art.icon("star", 17)
	_level_button.pressed.connect(_pick_step.bind(LEVEL_STEP))
	stack.add_child(_level_button)
	_prestige_button = _button("Prestisje")
	_prestige_button.pressed.connect(_pick_step.bind(PRESTIGE_STEP))
	stack.add_child(_prestige_button)
	_next_choice = _button("Neste ledige valg")
	_next_choice.pressed.connect(_jump_to_choice)
	stack.add_child(_next_choice)
	_strategy_button = _button("Taktikk og oppsett")
	_strategy_button.icon = Art.icon("compass", 18)
	_strategy_button.pressed.connect(_open_strategy)
	stack.add_child(_strategy_button)


func _open_strategy() -> void:
	if _locked or _editor != null:
		return
	if _apply.disabled and presets.is_empty():
		_guidance.text = "Fullfør gruppa først."
		return
	_editor = StrategyEditor.new()
	_editor.sound = sound
	_editor.party = [] if _apply.disabled else Characters.roster(_drafts)
	_editor.member = clampi(_slot - _drafts.slice(0, _slot).count({}), 0, maxi(0, _editor.party.size() - 1))
	_editor.plan = Tactics.strategy(strategy)
	_editor.presets = presets.duplicate(true)
	_editor.stock = _stock
	_editor.sigils = _sigils
	_editor.level = _level
	_editor.prestige = _prestige
	_editor.training = _training
	_editor.route = route
	_editor.save_library = save_library
	_editor.closed.connect(_close_strategy)
	_frame.hide()
	add_child(_editor)


func _close_strategy(apply: bool) -> void:
	presets = _editor.presets
	if apply and not _editor.party.is_empty():
		_undo.clear()
		_suggestions.clear()
		strategy = _editor.plan
		_dirty = true
		_drafts = Characters.roster(_editor.party)
		while _drafts.size() < Characters.PARTY_LIMIT:
			_drafts.append({})
		_candidate = {}
		_slot = _editor.member
	remove_child(_editor)
	_editor.queue_free()
	_editor = null
	_frame.show()
	_refresh()


func _scroll_area(parent: Control) -> ScrollContainer:
	var area := ScrollContainer.new()
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.follow_focus = true
	parent.add_child(area)
	return area


func _build_picker() -> void:
	_picker = _panel(_layout)
	_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stack := _stack(_picker, 9)
	var heading := _row(stack, 8)
	var title := _label("Ferdige figurer", 19, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	_card_grid = GridContainer.new()
	_card_grid.add_theme_constant_override("h_separation", 6)
	_card_grid.add_theme_constant_override("v_separation", 6)
	_card_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_area(stack).add_child(_card_grid)
	for build: String in Characters.CLASSES:
		var card := _button("")
		card.custom_minimum_size = Vector2(155, 62)
		card.add_theme_font_size_override("font_size", 13)
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		card.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		card.pressed.connect(_preview_character.bind(build))
		_card_grid.add_child(card)
		_cards[build] = card
	_custom = _button("Lag egen figur")
	_custom.icon = Art.icon("forge",18)
	_custom.pressed.connect(_create_custom)
	heading.add_child(_custom)
	_cancel = _button("Avbryt")
	_cancel.icon = Art.icon("back",18)
	_cancel.pressed.connect(func(): _pick_slot(_slot))
	heading.add_child(_cancel)
	_description = _label("", 14, MUTED)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size.y = 42
	stack.add_child(_description)
	_recruit = _button("", true)
	_recruit.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_recruit.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_recruit.pressed.connect(_recruit_character)
	stack.add_child(_recruit)


func _build_editor() -> void:
	var panel := _panel(_layout)
	_editor_panel = panel
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.x = 356
	var stack := _stack(panel, 7)
	var label_row := _row(stack, 8)
	_undo_button = _button("Angre")
	_undo_button.pressed.connect(_restore_plan)
	label_row.add_child(_undo_button)
	_name_input = LineEdit.new()
	_name_input.max_length = 32
	_name_input.placeholder_text = "Navn på eventyreren"
	_name_input.custom_minimum_size.y = 39
	_name_input.text_changed.connect(_rename)
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_row.add_child(_name_input)
	_complete_start = _button("Fyll ut startvalg")
	_complete_start.custom_minimum_size.y = 31
	_complete_start.tooltip_text = "Fyller ut manglende opphav, klassevei, økninger, trening og talenter på nivå 1."
	_complete_start.pressed.connect(_fill_start)
	label_row.add_child(_complete_start)
	_remove = _button("Fjern figur")
	_remove.custom_minimum_size.y = 31
	_remove.pressed.connect(_remove_draft)
	label_row.add_child(_remove)
	var tabs := _row(stack, 7)
	for title in ["Identitet", "Klasse", "Trening", "Talenter", "Utstyr", "Samspill"]:
		var button := _button(title)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.set_meta("title", title)
		button.pressed.connect(_pick_step.bind(_tabs.size()))
		tabs.add_child(button)
		_tabs.append(button)
	_option_scroll = _scroll_area(stack)
	_option_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_options = _stack(_option_scroll, 9)
	_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _build_sheet() -> void:
	var panel := _panel(_layout, PANEL, BORDER)
	_preview_panel = panel
	panel.custom_minimum_size.x = 338
	var stack := _stack(panel, 8)
	stack.add_child(_label("Forhåndsvisning", 19, GOLD))
	var identity := _row(stack, 8)
	_sheet_identity = _stack(identity, 4)
	_sheet_identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_identity.alignment = BoxContainer.ALIGNMENT_CENTER
	_portrait = CharacterPortrait.new()
	_portrait.custom_minimum_size = Vector2(136, 184)
	identity.add_child(_portrait)
	_turntable = HSlider.new()
	_turntable.min_value = -180
	_turntable.max_value = 180
	_turntable.value = -24
	_turntable.value_changed.connect(func(angle: float) -> void: _portrait.compare(deg_to_rad(angle)))
	stack.add_child(_turntable)
	var details := _stack(_scroll_area(stack), 8)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_header = _stack(details, 6)
	_sheet = _stack(details, 7)


func _pick_slot(index: int) -> void:
	_active_group = ""
	_slot = index
	if _step not in [LEVEL_STEP,PRESTIGE_STEP] or _drafts[index].is_empty():
		_step = 0
	_level_filter = 0
	_candidate = {}
	_scroll.scroll_vertical = 0
	_refresh()


func _pick_step(index: int) -> void:
	_candidate = {}
	_active_group = ""
	_step = index
	_level_filter = 0
	_refresh()


func _load_example() -> void:
	var draft: Dictionary = _drafts[_slot]
	var preset := Characters.example(draft.build)
	if not String(draft.name).strip_edges().is_empty():
		preset.name = draft.name
	for slot: Array in Options.slots_for(draft):
		if slot[1] > 1 and draft.get("growth", {}).has(slot[0]):
			preset.growth[slot[0]] = draft.growth[slot[0]]
	if draft.has("prestige_plan"):
		preset.prestige_plan = draft.prestige_plan.duplicate()
	if draft.has("school"):
		preset.school = draft.school
	_prune_growth(preset)
	_suggestions.erase(_slot)
	_undo.erase(_slot)
	_dirty = true
	_drafts[_slot] = preset
	_refresh()


func _fill_start() -> void:
	if _locked or _drafts[_slot].is_empty():
		return
	_suggestions.erase(_slot)
	_undo.erase(_slot)
	_dirty = true
	_drafts[_slot] = Characters.complete_creation(_drafts[_slot])
	_refresh()


func _enable_boosts() -> void:
	if _locked:
		return
	var draft: Dictionary = _drafts[_slot]
	_dirty = true
	draft.creation = "abc"
	draft.erase("boost")
	draft.erase("focus")
	_prune_growth(draft)
	_level_filter = 1
	_refresh()


func _open_picker() -> void:
	if _locked:
		return
	_scroll.scroll_vertical = 0
	_candidate = _preset_for_slot(_drafts[_slot].get("build","rogue"))
	_refresh()


func _preview_character(build: String) -> void:
	if _locked or not Characters.CLASSES.has(build):
		return
	_candidate = _preset_for_slot(build)
	_refresh_cards()
	_refresh_sheet()


# Previews stay separate from the roster, even when replacing a saved hero.
func _preset_for_slot(build: String) -> Dictionary:
	var preset := Characters.example(build)
	var names := []
	for i in _drafts.size():
		if i != _slot:
			names.append(_drafts[i].get("name","").strip_edges())
	var base: String = preset.name
	var suffix := 2
	while preset.name in names:
		preset.name = "%s %d" % [base,suffix]
		suffix += 1
	return preset


func _refresh_cards() -> void:
	if _candidate.is_empty():
		return
	for build in _cards:
		var entry: Dictionary = Characters.CLASSES[build]
		var card: Button = _cards[build]
		card.text = tr(entry.title) + "\n" + entry.example
		card.tooltip_text = tr(entry.description)
		var picked: bool = build == _candidate.build
		if not card.has_meta("picked") or card.get_meta("picked") != picked:
			card.set_meta("picked",picked)
			_tint_button(card,picked)
			CharacterPortrait.badge(card,build,entry.origin)
	var chosen: Dictionary = Characters.CLASSES[_candidate.build]
	_description.text = chosen.description
	var empty: bool = _drafts[_slot].is_empty()
	_custom.visible = empty
	_cancel.visible = not empty
	_recruit.text = tr("Legg til %s") % _candidate.name if empty else tr("Erstatt %s med %s") % [
		_drafts[_slot].name if not _drafts[_slot].name.is_empty() else tr("Ny eventyrer"),_candidate.name]
	_recruit.tooltip_text = _recruit.text


func _create_custom() -> void:
	if _locked or not _drafts[_slot].is_empty():
		return
	var person := Characters.example(_candidate.get("build","rogue"), false)
	person.name = ""
	_set_character(person)
	_name_input.grab_focus()


func _recruit_character() -> void:
	if not _locked and not _candidate.is_empty():
		_set_character(_candidate)


func _set_character(person: Dictionary) -> void:
	_undo.erase(_slot)
	_suggestions.erase(_slot)
	_dirty = true
	_drafts[_slot] = person
	_active_group = ""
	_step = 0
	_level_filter = 0
	_candidate = {}
	_scroll.scroll_vertical = 0
	_refresh()


func _remove_draft() -> void:
	if not _locked:
		_undo.erase(_slot)
		_suggestions.erase(_slot)
		_dirty = true
		_drafts[_slot] = {}
		_refresh()


func _rename(value: String) -> void:
	if _locked or _drafts[_slot].is_empty():
		return
	_dirty = true
	_drafts[_slot].name = value
	if _undo.has(_slot):
		_undo[_slot].name = value
	_refresh_roster()
	_refresh_sheet()
	_validate()


func _change(key: String, value: String) -> void:
	if _locked:
		return
	var draft: Dictionary = _drafts[_slot]
	if draft.get(key, "") == value:
		return
	_review(draft, _with_choice(key, value, false), key)


# Card comparisons and applied choices must prune the same dependent choices.
func _with_choice(key: String, value: String, growth: bool) -> Dictionary:
	var draft: Dictionary = _drafts[_slot].duplicate(true)
	if growth:
		var choices: Dictionary = draft.get("growth", {})
		choices[key] = value
		draft.growth = choices
		_prune_growth(draft)
		return draft
	if Options.SPELL_SLOTS.has(key):
		var fallback: Dictionary = draft.get("previous_spells",{})
		var old: String = draft.get(key,"")
		if value.is_empty() or Options.SPELLS[value].get("rank",1) <= Options.rune_rank(_level):
			fallback.erase(key)
		elif not old.is_empty() and Options.SPELLS[old].get("rank",1) <= Options.rune_rank(_level):
			fallback[key] = old
		draft.previous_spells = fallback
	if key == "technique":
		var current := Techniques.active(draft, _level)
		draft.erase("previous_technique")
		if not current.is_empty() and Techniques.ALL.get(value,{}).get("level",0) > _level:
			draft.previous_technique = current
	if key == "path" and draft.get("path") == "runesword":
		draft.erase("spell_a")
		draft.erase("previous_spells")
	if key == "technique" and value.is_empty():
		draft.erase(key)
	else:
		draft[key] = value
	if Loot.SLOTS.has(key) and not Loot.can_engrave(draft):
		draft.erase("engraving")
	if key == "origin" and not Characters.valid_option(draft.build, "heritage", draft.get("heritage", ""), draft):
		draft.erase("heritage")
	if key == "build":
		for slot in Loot.SLOTS:
			if draft.has(slot) and not Loot.matches_class(draft, draft[slot]):
				draft.erase(slot)
		if not Loot.can_engrave(draft):
			draft.erase("engraving")
		draft.erase("path")
		draft.erase("priority")
		draft.erase("previous_spells")
		draft.erase("technique")
		draft.erase("previous_technique")
		for spell_slot: String in Options.SPELL_SLOTS:
			draft.erase(spell_slot)
		if not Characters.valid_option(value, "kit", draft.get("kit", "")):
			draft.kit = Characters.CLASSES[value].kits[0]
		if draft.get("creation") != "abc" and not Characters.valid_option(value, "boost", draft.get("boost", "")):
			draft.boost = "constitution"
	_prune_growth(draft)
	return draft


func _prune_growth(draft: Dictionary) -> void:
	draft.growth = Characters.advancement(draft, Options.LAST_LEVEL).choices
	Characters.prune_secondary(draft)
	if draft.has("school") and not Characters.can_study(draft):
		draft.erase("school")


func _change_growth(slot: String, id: String) -> void:
	if _locked:
		return
	_review(_drafts[_slot], _with_choice(slot, id, true), slot)


func _review(before: Dictionary, after: Dictionary, changed: String) -> void:
	var lost := PackedStringArray()
	for key in before.get("growth", {}):
		if changed != key and not after.growth.has(key):
			var id: String = before.growth[key]
			lost.append(Options.TALENTS.get(id, Characters.SKILLS.get(id, Characters.ATTRIBUTES.get(id, {}))).get("title", id))
	for field in [["path",Options.PATHS],["heritage",Options.HERITAGES],["technique",Techniques.ALL],["kit",Characters.KITS],
			["secondary_technique",Techniques.ALL],["secondary_spell",Options.SPELLS],["engraving",Loot.ENGRAVINGS]]:
		var key: String = field[0]
		if changed != key and before.get(key,"") != after.get(key,"") and field[1].has(before.get(key)):
			lost.append(field[1][before[key]].title)
	for slot in Loot.SLOTS:
		if before.has(slot) and not after.has(slot) and changed != slot:
			lost.append(Loot.title(before[slot]))
	for key in Options.SPELL_SLOTS:
		if changed != key and before.has(key) and not after.has(key) and Options.SPELLS.has(before[key]):
			lost.append(Options.SPELLS[before[key]].title)
	if not lost.is_empty() and _planner:
		_drafts[_slot] = before
		var dialog := ConfirmationDialog.new()
		dialog.exclusive = true
		dialog.title = "Valg som faller bort"
		var list := RichTextLabel.new()
		list.custom_minimum_size = Vector2(360,mini(360,32 * lost.size() + 20))
		list.text = "\n".join(lost)
		dialog.add_child(list)
		dialog.confirmed.connect(_accept_change.bind(before, after, _slot))
		dialog.visibility_changed.connect(func():
			if not dialog.visible: dialog.queue_free())
		add_child(dialog)
		dialog.popup_centered()
		_refresh()
	else:
		_accept_change(before, after)


func _accept_change(before: Dictionary, after: Dictionary, slot := -1) -> void:
	if slot < 0:
		slot = _slot
	_dirty = true
	_suggestions.erase(slot)
	_undo[slot] = before
	_drafts[slot] = after
	_refresh()


func _restore_plan() -> void:
	_suggestions.erase(_slot)
	_drafts[_slot] = _undo[_slot]
	_undo.erase(_slot)
	_refresh()


func _fill_plan(alternate: bool) -> void:
	var hero: Dictionary = _drafts[_slot]
	var base: Dictionary = _suggestions.get(_slot,hero).duplicate(true)
	base.name = hero.name
	_accept_change(hero, Characters.plan_to_twenty(base, alternate))
	_suggestions[_slot] = base


func _toggle_plan() -> void:
	_planner = not _planner
	_refresh()


func _limit() -> int:
	return Options.LAST_LEVEL if _planner else _level


func _save_party() -> void:
	if not _apply.disabled:
		selected.emit(Characters.roster(_drafts))


func _refresh() -> void:
	_continue.visible = not _source.is_empty()
	if not _locked and _drafts[_slot].is_empty() and _candidate.is_empty():
		_candidate = _preset_for_slot("rogue")
	_picker.visible = not _candidate.is_empty()
	_editor_panel.visible = not _picker.visible
	_choose.visible = not _picker.visible and not _locked
	_refresh_cards()
	_strategy_button.disabled = _locked
	var draft: Dictionary = _drafts[_slot]
	if _name_input.text != draft.get("name", ""):
		_name_input.text = draft.get("name", "")
	_name_input.editable = not _locked and not draft.is_empty()
	_remove.visible = not draft.is_empty() and not _locked
	_complete_start.visible = not _locked and draft.get("creation") == "abc"
	_complete_start.disabled = Characters.creation_complete(draft)
	_undo_button.visible = not _locked and _step != LEVEL_STEP
	_undo_button.disabled = not _undo.has(_slot)
	if not _picker.visible:
		_show_options()
	_refresh_roster()
	_refresh_sheet()
	_validate()


func _refresh_roster() -> void:
	var pending_pages := 0
	_prestige_button.text = "Prestisje · %d/%d" % [_prestige,Prestige.LIMIT]
	_prestige_button.disabled = _drafts[_slot].is_empty()
	_tint_button(_prestige_button,_step == PRESTIGE_STEP)
	_level_button.disabled = _drafts[_slot].is_empty()
	_tint_button(_level_button, _step == LEVEL_STEP)
	for i in range(_slot_buttons.size()):
		var button := _slot_buttons[i]
		var entry: Dictionary = _drafts[i]
		button.auto_translate_mode = AUTO_TRANSLATE_MODE_INHERIT if entry.is_empty() else AUTO_TRANSLATE_MODE_DISABLED
		if entry.is_empty():
			button.text = "+  Legg til figur"
			button.tooltip_text = ""
		else:
			var actor_name: String = entry.get("name", "").strip_edges()
			var detail: String = Characters.CLASSES[entry.build].title
			button.tooltip_text = tr(Characters.CLASSES[entry.build].role)
			if _step == LEVEL_STEP:
				var remaining := Characters.pending_by_level(entry, _level)
				pending_pages += remaining.size() - int(i == _slot and remaining.has(_level_filter))
				var count := 0
				for amount: int in remaining.values():
					count += amount
				detail = "%d valg" % count if count else "Fullført"
			button.text = "%s\n%s" % [actor_name if not actor_name.is_empty() else tr("Ny eventyrer"), tr(detail)]
		button.disabled = _locked and entry.is_empty()
		_tint_button(button, i == _slot)
		CharacterPortrait.badge(button, entry.get("build", ""),entry.get("origin",""))
	_next_choice.visible = pending_pages > 0


func _show_options() -> void:
	var page := Vector3i(_slot, _step, _level_filter)
	var query := ""
	if page != _page or _active_group.is_empty():
		_option_scroll.scroll_vertical = 0
	elif is_instance_valid(_search) and _search.visible and _search_group == _active_group:
		query = _search.text
	_clear(_options)
	_groups.clear()
	_group_grid = null
	_gallery = null
	for i in range(_tabs.size()):
		Art.tab(_tabs[i], i == _step)
	var draft: Dictionary = _drafts[_slot]
	if draft.is_empty():
		return
	match _step:
		0:
			_option("Opphav", "origin", Characters.ORIGINS, Characters.ORIGINS.keys(), draft, false)
			var heritages := _matching(Options.HERITAGES, "origin", draft.get("origin", ""))
			_option("Arv", "heritage", Options.HERITAGES, heritages, draft)
			_option("Bakgrunn", "background", Characters.BACKGROUNDS, Characters.BACKGROUNDS.keys(), draft)
		1:
			_option("Klasse", "build", Characters.CLASSES, Characters.CLASSES.keys(), draft, false)
			_option("Klassevei", "path", Options.PATHS, _matching(Options.PATHS, "build", draft.build), draft)
			_option("Klasseteknikk", "technique", Techniques.ALL, _matching(Techniques.ALL, "build", draft.build), draft)
			if Characters.can_study(draft):
				_option("Magisk skole","school",Options.Schools.ALL,Options.Schools.ALL.keys(),draft)
				var school_note := _label("Bare vellykkede runer fra valgt skole teller. Opptellingen starter på nytt i hver kamp.",13,MUTED)
				school_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_options.add_child(school_note)
				var school: String = draft.get("school","")
				if not school.is_empty():
					var active := Expedition.stats(draft.build,_limit(),_training,draft.background,draft,_prestige)
					var matching := PackedStringArray()
					for id in active.spells:
						if Options.SPELLS[id].school == school:
							matching.append(Options.SPELLS[id].title)
					var match_text := "Ingen forberedte runer i denne skolen." if matching.is_empty() else "Valgte skoleruner · " + ", ".join(matching)
					var match_note := _label(match_text,13,GOLD if matching.is_empty() else MINT)
					match_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					_options.add_child(match_note)
			_secondary_options(draft)
			if Characters.SIGNATURES.has(draft.build):
				var signature: Dictionary = Characters.SIGNATURES[draft.build]
				var note := _label(signature.title + " · " + signature.effect, 14, MINT)
				note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_options.add_child(note)
			var path: String = draft.get("path", "")
			if Options.Mastery.PATH_EVENTS.has(path):
				for milestone in Options.Mastery.MILESTONES:
					_milestone(path, milestone)
			if draft.build in Characters.Frontier.CASTERS or path == "runesword":
				var rank := Options.rune_rank(_limit())
				_options.add_child(_label("Forberedte formler · grad %d" % rank, 17, GOLD))
				var info := _label("Pluss og minus etter runegraden viser resonans inn og ut av gruppas felles lager.",13,MUTED)
				info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_options.add_child(info)
				var runes := []
				for id: String in Options.SPELLS:
					if int(Options.SPELLS[id].get("rank", 1)) <= rank and (path != "runesword" or Options.SPELLS[id].kind == "attack"):
						runes.append(id)
				var position := 0
				for key: String in Options.SPELL_SLOTS:
					if int(Options.SPELL_SLOTS[key]) <= rank and (path != "runesword" or key == "spell_a"):
						position += 1
						_option("Formel %d" % position, key, Options.SPELLS, runes, draft)

		PRESTIGE_STEP:
			_prestige_options(draft)
		LEVEL_STEP:
			_show_progression(draft, true, true)
		2:
			_show_progression(draft, true)
		3:
			_show_progression(draft, false)
		4:
			_option("Våpenpakke", "kit", Characters.KITS, Characters.CLASSES[draft.build].kits, draft, false)
			_option("Rustning", "armor_kit", Options.ARMOR, Options.ARMOR.keys(), draft)
			_option("Reiseutstyr", "gear", Options.GEAR, Options.GEAR.keys(), draft)

			_options.add_child(_label("Magisk utstyr", 17, GOLD))
			var hint := _label("Finn utstyr i dungeons eller kjøp det i butikken. Ta av en gjenstand for å gi den til en annen figur.", 13, MUTED)
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_options.add_child(hint)
			for slot: String in Loot.SLOTS:
				var ids := []
				for id: String in _matching(Loot.ITEMS, "slot", slot):
					if Loot.matches_class(draft, id) and (draft.get(slot) == id or Loot.available(_stock, _drafts, id) > 0):
						ids.append(id)
				_option(Loot.SLOTS[slot], slot, Loot.ITEMS, ids, draft)
			if Loot.can_engrave(draft):
				_option("Gravering","engraving",Loot.ENGRAVINGS,Loot.ENGRAVINGS.keys(),draft)
			else:
				_options.add_child(_label("Ta på magisk utstyr for å velge en gravering.",13,MUTED))
			var sets := Loot.counts(draft)
			for key in sets:
				var bonus := _label(Loot.set_info(key,sets[key]),13,MINT if sets[key] >= 2 else MUTED)
				bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_options.add_child(bonus)
		5:
			var edit := _button("Kampregler · %d" % draft.get("rules", []).size())
			edit.pressed.connect(_open_strategy)
			edit.disabled = _locked
			_options.add_child(edit)
			_options.add_child(_label("Oppgaver i gruppa", 17, GOLD))
			_option("Rolle", "role", Tactics.ROLES, Tactics.ROLES.keys(), draft)
			_option("Kampteknikk", "move", Tactics.MOVES, Tactics.MOVES.keys(), draft)
			if draft.build in Characters.Frontier.CASTERS:
				_option("Runeprioritet", "priority", Tactics.PRIORITIES, Tactics.PRIORITIES.keys(), draft)
			var note := _label("Uten egne valg tar figuren med høyest forsvar fronten. Gruppa bruker to angrep eller én rune og ett angrep. Heling prioriteres først.", 13, MUTED)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_options.add_child(note)
			_options.add_child(_label("Bossfunn · %d av %d segl" % [_sigils.size(), Tactics.SIGILS.size()], 17, GOLD))
			var hint := _label("Beseire bosser for å låse opp segl for hele gruppa. Hver figur kan bære to ulike segl.", 13, MUTED)
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_options.add_child(hint)
			_option("Første segl", "sigil_a", Tactics.SIGILS, _sigils, draft)
			_option("Andre segl", "sigil_b", Tactics.SIGILS, _sigils, draft)
	_page = Vector3i(_slot, _step, _level_filter)
	if not _groups.is_empty():
		if not _groups.has(_active_group):
			query = ""
			_active_group = _groups.keys()[0]
			for key in _groups:
				if not _groups[key].button.disabled and (not _groups[key].growth or _groups[key].selected.is_empty()):
					_active_group = key
					break
		_open_group(_active_group, query)


func _secondary_options(draft: Dictionary) -> void:
	var state := Characters.advancement(draft, _limit())
	if state.secondary.is_empty():
		var prompt := _button("Velg biklasse fra nivå 2")
		prompt.disabled = _locked
		prompt.pressed.connect(func():
			_planner = true
			_step = LEVEL_STEP
			_select_level(2))
		_options.add_child(prompt)
		return
	var heading := "Biklasse · " + str(Characters.CLASSES[state.secondary].title)
	_options.add_child(_label(heading + " · %d valg" % state.invested, 17, GOLD))
	var hint := _label("To valg og nivå 6 åpner neste teknikk. Tre valg og nivå 12 åpner den siste.", 13, MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_options.add_child(hint)
	var ids := Characters.secondary_techniques(state,_limit())
	_secondary_menu(draft,"Ekstra teknikk","secondary_technique",Techniques.ALL,ids,ids[0])
	var spells := Characters.secondary_spells(draft,state,_limit())
	if not spells.is_empty():
		var fallback := "arc_flash" if spells.has("arc_flash") else "sparkneedle"
		_secondary_menu(draft,"Rune · grad %d" % Characters.secondary_rank(state,_limit()),"secondary_spell",Options.SPELLS,spells,fallback)


func _secondary_menu(draft: Dictionary, title: String, key: String, catalog: Dictionary, ids: Array, fallback: String) -> void:
	var available := {}
	for id in ids:
		available[id] = ""
	var selected: String = draft.get(key,"")
	_group(title, key, catalog, available, selected if ids.has(selected) else fallback, false)


func _matching(catalog: Dictionary, field: String, value: String) -> Array:
	var ids := []
	for id: String in catalog:
		if catalog[id].get(field) == value:
			ids.append(id)
	return ids


func _option(title: String, key: String, catalog: Dictionary, ids: Array, draft: Dictionary, clearable := true) -> void:
	var available := {}
	for id: String in ids:
		if key == "technique" and catalog[id].level > _limit():
			available[id] = "Krever nivå %d" % catalog[id].level
		elif Loot.SLOTS.has(key) and not Loot.can_equip(draft,key,id):
			available[id] = "Kun én legendarisk gjenstand"
		elif key in ["build", "background"] or Characters.valid_option(draft.build, key, id, draft):
			available[id] = ""
		else:
			available[id] = "Allerede valgt" if key.begins_with("spell_") or key.begins_with("sigil_") else "Maks +4 ved start"
	var current: String = draft.get(key, "")
	if key == "kit" and current.is_empty():
		current = Characters.CLASSES[draft.build].kits[0]
	_group(title, key, catalog, available, current, clearable)


func _show_progression(draft: Dictionary, training_tab: bool, combined := false) -> void:
	if combined and not _locked:
		var tools := _row(_options, 6)
		var toggle := _button("Avslutt planlegging" if _planner else "Nivåplan 1–20")
		toggle.pressed.connect(_toggle_plan)
		tools.add_child(toggle)
		if _planner:
			tools = _row(_options,6)
			for alternate in [false,true]:
				var fill := _button("Fyll B" if alternate else "Fyll A")
				fill.tooltip_text = "Fyll ledige valg fra nivå 2. Beholder egne valg."
				if alternate:
					fill.tooltip_text += " Med biklasse prioriteres tre valg i den."
				fill.pressed.connect(_fill_plan.bind(alternate))
				tools.add_child(fill)
		if _undo.has(_slot):
			var undo := _button("Angre")
			undo.pressed.connect(_restore_plan)
			tools.add_child(undo)
	var active := Characters.advancement(draft, _limit())
	var slots := Options.slots_for(draft)
	var levels: Array[int] = []
	var first_unspent := 0
	var pending := Characters.pending_by_level(draft, _limit()) if combined else {}
	for slot: Array in slots:
		if (not combined and (slot[2] in Options.TRAINING_KINDS) != training_tab) or not Options.active_slot(slot, active):
			continue
		var level: int = slot[1]
		if not levels.has(level):
			levels.append(level)
		if first_unspent == 0 and level <= _level and not active.choices.has(slot[0]):
			first_unspent = level
	if training_tab:
		for level in range(1, Options.LAST_LEVEL + 1):
			if not levels.has(level) and not _rank_growth(draft.build, level).is_empty():
				levels.append(level)
		levels.sort()
	if not levels.has(_level_filter):
		var unlocked := levels.filter(func(value: int) -> bool: return value <= _level)
		_level_filter = first_unspent if first_unspent else unlocked.back()

	var row := _row(_options, 8)
	var caption := _label("Bygg per nivå" if combined else "Nivå", 16 if combined else 14, GOLD if combined else MUTED)
	caption.custom_minimum_size.x = 141
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(caption)
	var filter := OptionButton.new()
	filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter.custom_minimum_size.y = 34
	for level in levels:
		var suffix := " · låst" if level > _level else ""
		if combined and level <= _limit():
			suffix = " · %d valg" % pending[level] if pending.has(level) else " · Fullført"
		if _planner and level > _level:
			suffix = " · Plan" + suffix
		filter.add_item("Nivå %d%s" % [level, suffix], level)
	filter.select(filter.get_item_index(_level_filter))
	filter.item_selected.connect(func(index: int) -> void:
		_select_level(filter.get_item_id(index))
	)
	row.add_child(filter)
	if combined:
		filter.name = "LevelPicker"
		for offset in [-1, 1]:
			var arrow := _button("‹" if offset < 0 else "›")
			arrow.custom_minimum_size.x = 36
			arrow.disabled = _level_filter + offset not in levels
			arrow.pressed.connect(_select_level.bind(_level_filter + offset))
			row.add_child(arrow)
	if _level_filter > _level:
		_options.add_child(_label("Åpnes når gruppa når nivå %d." % _level_filter, 13, MUTED))
	if training_tab:
		_show_level_training(draft)
	for slot: Array in slots:
		if slot[1] != _level_filter or (not combined and (slot[2] in Options.TRAINING_KINDS) != training_tab):
			continue
		if not Options.active_slot(slot, active):
			continue
		var current := Characters.advancement(draft, _limit(), slot[0])
		var catalog: Dictionary
		if slot[2] in ["train", "rank"]:
			catalog = Characters.SKILLS
		elif slot[2] in Options.BOOST_KINDS:
			catalog = Characters.ATTRIBUTES
		else:
			catalog = Options.TALENTS
		var available := {}
		for id: String in catalog:
			var entry: Dictionary = catalog[id]
			if catalog == Options.TALENTS and not Options.feat_fits(slot, entry):
				continue
			if int(entry.get("level", 1)) > _level_filter or entry.get("path", draft.get("path")) != draft.get("path"):
				continue
			if entry.get("background",draft.background) != draft.background:
				continue
			if entry.get("secondary") == draft.build:
				continue
			if entry.get("build",draft.build) != draft.build and not Options.borrowed(draft,entry,current):
				continue
			if entry.get("origin", draft.get("origin")) != draft.get("origin"):
				continue
			if slot[0] == "ancestry_a" and not current.creation.ancestry.is_empty() and id != current.creation.ancestry:
				continue
			if slot[0] == "background_a" and not current.creation.background.is_empty() and not current.creation.background.has(id):
				continue
			available[id] = Options.restriction(draft, slot, id, current)
		if slot[2] == "class" and slot[1] >= 2:
			var hint := _label("Biklasse koster ett klassevalg. Du kan deretter lære trefftalenter fra biklassen opp til halve figurnivået.",13,MUTED)
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_options.add_child(hint)
		if slot[2] == "style":
			_style_options(slot,available,active.choices.get(slot[0],""))
		else:
			_add_growth_option(slot, catalog, available, active.choices.get(slot[0], ""))


func _style_options(slot: Array, available: Dictionary, selected: String) -> void:
	var heading := _row(_options,8)
	var caption := _label("Spesialisering",15,GOLD)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(caption)
	if slot[1] == 20:
		var previous := _button("← Nivå 7")
		previous.pressed.connect(_select_level.bind(7))
		heading.add_child(previous)
	for id: String in available:
		var feat: Dictionary = Options.TALENTS[id]
		var reason: String = available[id]
		var current := id == selected
		var button := _button(("✓ " if current else "") + feat.title)
		button.name = id
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.disabled = _locked or _level_filter > _limit() or not reason.is_empty()
		button.pressed.connect(_change_growth.bind(slot[0],"" if current else id))
		button.tooltip_text = reason if not reason.is_empty() else ("Fjern valg" if current else feat.effect)
		Art.tab(button,current)
		_options.add_child(button)
		var description: String = feat.effect
		if slot[1] == 7:
			for next: Dictionary in Options.TALENTS.values():
				if next.get("needs") == id:
					description += "\n→ Nivå 20 · " + next.title + " · " + Options.Mastery.description(next.ability)
		var note := _label(description,13,MINT if current else MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_options.add_child(note)


func _select_level(level: int) -> void:
	_level_filter = level
	_show_options()
	_refresh_roster()
	_refresh_sheet()


func _milestone(path: String, level: int) -> void:
	var desc := Options.Mastery.progress(path, level)
	if not desc.is_empty():
		var note := _label("Nivå %d · " % level + desc, 14, MINT if level <= _level else MUTED)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_options.add_child(note)


func _show_level_training(draft: Dictionary) -> void:
	_milestone(draft.get("path",""), _level_filter)
	if _level_filter == 1:
		if draft.get("creation") == "abc":
			var class_key: String = Characters.CLASSES[draft.build].key
			_options.add_child(_label("Klasseøkning · +1 " + String(Characters.ATTRIBUTES[class_key].abbr), 14, MINT))
		else:
			_option("Startbonus til egenskap", "boost", Characters.ATTRIBUTES, Characters.ATTRIBUTES.keys(), draft)
			_option("Ferdighetsfokus (+1)", "focus", Characters.SKILLS, Characters.SKILLS.keys(), draft)
			var convert := _button("Fordel startøkninger på nytt")
			convert.disabled = _locked
			convert.tooltip_text = "Bruk opphav, bakgrunn, klasse og fire frie økninger for denne figuren."
			convert.pressed.connect(_enable_boosts)
			_options.add_child(convert)
	else:
		var changes := _rank_growth(draft.build, _level_filter)
		for change in changes:
			_options.add_child(_label(change, 13, MINT))
		if _level_filter % 5 == 0:
			var note := _label("Fra +4 kreves to økninger for neste hele poeng.", 13, MUTED)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if draft.get("creation") == "abc" or _level_filter > 10:
				_options.add_child(note)


func _rank_growth(build: String, level: int) -> PackedStringArray:
	var changes := PackedStringArray()
	if level < 2:
		return changes
	var labels := {"weapon":"Våpen", "armor":"Rustning", "fortitude":"Standhaftighet", "reflex":"Refleks",
		"will":"Vilje", "spell":"Runemagi"}
	var previous := Characters.proficiencies(build, level - 1)
	var next := Characters.proficiencies(build, level)
	for rank: String in labels:
		if next[rank] > previous[rank]:
			changes.append("%s · %s" % [labels[rank], Options.RANK_NAMES[next[rank]]])
	if build in Characters.Frontier.CASTERS and Options.rune_rank(level) > Options.rune_rank(level - 1):
		changes.append("Runer på grad %d" % Options.rune_rank(level))
	return changes


func _add_growth_option(slot: Array, catalog: Dictionary, available: Dictionary, selected: String) -> void:
	var title: String = Options.KIND_LABELS[slot[2]]
	var fixed: bool = slot[0] == "ancestry_a" and available.size() == 1
	if slot[2] == "train" or slot[2] in Options.BOOST_KINDS:
		var letter: String = String(slot[0]).right(1)
		var position := Options.TRAINING_LETTERS.find(letter) + 1
		title += " %d" % maxi(1, position)
	_group(title, slot[0], catalog, available, selected, not fixed, true, fixed or _level_filter > _limit())


# Each category shows its current pick. Only the open category builds its cards.
func _group(title: String, key: String, catalog: Dictionary, available: Dictionary, selected: String,
		clearable: bool, growth := false, fixed := false) -> void:
	if _group_grid == null:
		_group_grid = GridContainer.new()
		_group_grid.columns = 3
		_options.add_child(_group_grid)
		_gallery = _stack(_options, 8)
	var fallback: String = {"role":"Fleksibel", "move":"Dobbeltangrep", "priority":"Heling først"}.get(key, "Ingen valgt")
	var summary: String = catalog.get(selected, {}).get("title", fallback)
	if available.is_empty():
		summary = "Ingen tilgjengelige valg"
	var button := _button(title + "\n" + summary)
	button.name = key
	button.tooltip_text = title + " · " + summary
	button.add_theme_font_size_override("font_size", 13)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = available.is_empty() or fixed or _locked
	button.pressed.connect(_open_group.bind(key))
	_group_grid.add_child(button)
	_groups[key] = {"title":title, "catalog":catalog, "available":available, "selected":selected,
		"clearable":clearable, "growth":growth, "button":button, "fallback":fallback}


func _open_group(key: String, filter_text := "") -> void:
	_active_group = key
	_clear(_gallery)
	for id in _groups:
		_tint_button(_groups[id].button, id == key)
	var group: Dictionary = _groups[key]
	var heading := _row(_gallery, 6)
	heading.custom_minimum_size.y = 38
	var title := _label(group.title + "  ·  " + str(group.available.size()), 17, GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_child(title)
	if key == "build":
		var preset := _button("Last klasseeksempel")
		preset.tooltip_text = "Fyller inn et ferdig klasseeksempel på nivå 1. Beholder navnet og senere valg som fortsatt passer."
		preset.disabled = _locked
		preset.pressed.connect(_load_example)
		heading.add_child(preset)
	var choose := _change_growth if group.growth else _change
	if group.clearable:
		var clear := _button("Fjern valg" if group.fallback == "Ingen valgt" else group.fallback)
		clear.disabled = group.button.disabled or group.selected.is_empty()
		clear.pressed.connect(choose.bind(key, ""))
		heading.add_child(clear)
	var search := LineEdit.new()
	_search = search
	_search_group = key
	search.placeholder_text = "Søk etter navn eller effekt"
	search.clear_button_enabled = true
	search.visible = group.available.size() > 6
	_gallery.add_child(search)
	var grid := GridContainer.new()
	grid.name = "ChoiceCards"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	_gallery.add_child(grid)
	var baseline := _preview_stats(_drafts[_slot])
	var comparisons := {}
	for id: String in group.available:
		var item: Dictionary = group.catalog[id]
		var reason: String = group.available[id]
		var card := _choice_card(key, id, item, _choice_title(group.catalog, id), reason, group.selected == id)
		card.disabled = group.button.disabled or not reason.is_empty()
		if not card.disabled and id != group.selected and not Options.SPELL_SLOTS.has(key):
			var preview := _preview_stats(_with_choice(key, id, group.growth))
			var delta := _comparison(baseline, preview)
			if not delta.is_empty():
				comparisons[id] = delta
		card.pressed.connect(_pick_card.bind(card, choose, key, id))
		grid.add_child(card)
	# Keep space for the comparison even on the selected card.
	if not comparisons.is_empty():
		for id: String in group.available:
			if group.available[id].is_empty():
				var content := grid.get_node("Choice_" + id + "/Content")
				_card_line(content, comparisons.get(id, " "), 12, INK)
	var empty := _label("Ingen treff", 14, MUTED)
	empty.visible = group.available.is_empty()
	_gallery.add_child(empty)
	search.text_changed.connect(func(query: String):
		query = query.strip_edges()
		var matches := 0
		for card: Button in grid.get_children():
			card.visible = query.is_empty() or card.tooltip_text.findn(query) >= 0
			matches += int(card.visible)
		empty.visible = matches == 0)
	if not filter_text.is_empty():
		search.text = filter_text
		search.text_changed.emit(filter_text)


func _pick_card(card: Button, choose: Callable, key: String, id: String) -> void:
	# Changing class can add spell slots above the cards. Keep the clicked row
	# under the pointer even when the new layout has a different height.
	var position_y := card.global_position.y
	var card_name := card.name
	choose.call(key, id)
	if not _gallery or key != _active_group:
		return
	var replacement := _gallery.get_node_or_null("ChoiceCards/" + String(card_name)) as Button
	if not replacement or replacement == card:
		return
	var align := func():
		if is_instance_valid(replacement) and replacement.is_visible_in_tree():
			_option_scroll.scroll_vertical = roundi(replacement.global_position.y - _options.position.y - position_y)
	var grid := replacement.get_parent() as GridContainer
	grid.sort_children.connect(align, CONNECT_DEFERRED)
	await get_tree().process_frame
	if is_instance_valid(grid):
		grid.sort_children.disconnect(align)


func _reveal_choices() -> void:
	if not _gallery:
		return
	# On crowded pages keep the active heading and at least two rows of cards in view.
	_option_scroll.scroll_vertical = maxi(0, int(_gallery.position.y - _option_scroll.size.y + 315))


func _choice_title(catalog: Dictionary, id: String) -> String:
	var item: Dictionary = catalog[id]
	var option_title: String = item.title
	if item.has("build") and item.get("kind") == "class" and item.build != _drafts[_slot].build:
		option_title = Characters.CLASSES[item.build].title + " · " + option_title
	if catalog == Loot.ITEMS and not item.has("class_set"):
		option_title += " · " + Loot.SETS[Loot.set_id(id)].title
	if Loot.legendary(id):
		option_title += " · Legendarisk"
	if item.has("abbr"):
		option_title = "%s · %s" % [item.abbr, item.title]
	if item.get("kind") == "archetype":
		option_title += " · arketype"
	if item.has("school"):
		option_title += " · " + Options.Schools.ALL[item.school].title
	if item.get("kind") in ["attack", "heal", "ward"]:
		option_title += " · grad %d" % int(item.get("rank", 1))
		if item.has("cost") or item.has("gain"):
			option_title += " · %+d" % (int(item.get("gain",0)) - int(item.get("cost",0)))
	return option_title


func _choice_card(key: String, id: String, item: Dictionary, title: String, reason: String, picked: bool) -> Button:
	var card := _button("", picked)
	card.name = "Choice_" + id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content := VBoxContainer.new()
	content.name = "Content"
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 11
	content.offset_right = -11
	content.offset_top = 9
	content.offset_bottom = -9
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(content)
	var top := _row(content, 8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var detail: String = item.get("effect", item.get("description", ""))
	var subtitle := ""
	var draft: Dictionary = _drafts[_slot]
	if key in ["build", "origin"]:
		var bust := CharacterPortrait.Bust.new()
		bust.custom_minimum_size = Vector2(44, 44)
		bust.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(bust)
		bust.ready.connect(bust.show_build.bind(id if key == "build" else draft.build,
			id if key == "origin" else draft.get("origin","")), CONNECT_ONE_SHOT)
	if key == "build":
		subtitle = item.role + " · " + Characters.ATTRIBUTES[item.key].abbr
	elif key == "origin" and draft.get("creation") == "abc":
		subtitle = "%d HP · +1 %s" % [item.hp, Characters.ATTRIBUTES[item.boost].abbr]
	elif key == "background" and draft.get("creation") == "abc":
		subtitle = Characters.SKILLS[item.skill].title + " · " + Characters.ATTRIBUTES[item.boosts[0]].abbr + " / " + Characters.ATTRIBUTES[item.boosts[1]].abbr
	elif item.has("attribute") and Characters.ATTRIBUTES.has(item.attribute):
		subtitle = Characters.ATTRIBUTES[item.attribute].title
	var lines := _stack(top, 2)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_line(lines, title, 15, MINT if picked else INK)
	var mark := _label("✓" if picked else "", 14, MINT)
	mark.custom_minimum_size.x = 13
	top.add_child(mark)
	_card_line(lines, subtitle, 12, GOLD)
	_card_line(content, detail, 13, MUTED)
	_card_line(content, reason, 13, GOLD)
	if Loot.SLOTS.has(key):
		SetDetails.attach(content, id, draft, _stock)
	card.tooltip_text = tr(title) + " · " + tr(subtitle) + " " + tr(detail) + " " + tr(reason)
	content.minimum_size_changed.connect(func():
		card.custom_minimum_size.y = maxf(64, content.get_combined_minimum_size().y + 18))
	return card


func _preview_stats(draft: Dictionary) -> Dictionary:
	var level := _level_filter if _planner and _level_filter > 0 else _level
	return Expedition.stats(draft.build, level, _training, draft.background, draft, _prestige)


func _comparison(current: Dictionary, preview: Dictionary) -> String:
	var changes := PackedStringArray()
	for metric in [["hp", "Helse"], ["armor", "Forsvar"], ["strike", "Angrep"]]:
		var delta: int = preview[metric[0]] - current[metric[0]]
		if delta:
			changes.append("%s %+d" % [metric[1], delta])
	return "  ·  ".join(changes)


func _card_line(parent: Control, value: String, font_size: int, color: Color) -> void:
	if value.is_empty():
		return
	var line := _label(value, font_size, color)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(line)


func _refresh_sheet() -> void:
	_clear(_sheet_identity)
	_clear(_sheet_header)
	_clear(_sheet)
	var draft: Dictionary = _drafts[_slot] if _candidate.is_empty() else _candidate
	_portrait.visible = not draft.is_empty()
	_turntable.visible = _portrait.visible
	if draft.is_empty():
		_sheet_identity.add_child(_label("Velg en figur", 19))
		return
	var entry: Dictionary = Characters.CLASSES[draft.build]
	_portrait.show_build(draft.build,draft.get("origin",""),draft)
	_portrait.compare(deg_to_rad(_turntable.value))
	var name: String = draft.get("name", "").strip_edges()
	var identity := _label(name if not name.is_empty() else "Ny eventyrer", 21)
	identity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.max_lines_visible = 2
	identity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	identity.tooltip_text = name
	identity.mouse_filter = Control.MOUSE_FILTER_PASS
	if not name.is_empty():
		identity.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_sheet_identity.add_child(identity)
	var preview := _level_filter if _planner and _level_filter > 0 else _level
	var tags := PackedStringArray([entry.title, ("Plan · Nivå %d" if _planner else "Nivå %d") % preview])
	for info in [Characters.ORIGINS.get(draft.get("origin"), {}), Characters.BACKGROUNDS.get(draft.get("background"), {})]:
		if not info.is_empty():
			tags.append(info.title)
	var meta := _label(" · ".join(tags), 13, MUTED)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sheet_identity.add_child(meta)
	var calculated := _preview_stats(draft)
	if _prestige > 0:
		var orders := _label(Prestige.summary(calculated.prestige),13,GOLD)
		orders.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_sheet_header.add_child(orders)
	_sheet_attributes(entry.key, calculated.attributes, calculated.partial)
	_sheet_overview(draft, calculated)


func _sheet_attributes(class_key: String, attributes: Dictionary, partial: Dictionary) -> void:
	var heading := _row(_sheet_header, 5)
	var section := _label("Egenskaper", 13, MUTED)
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(section)
	heading.add_child(_label("Hovedegenskap · " + String(Characters.ATTRIBUTES[class_key].abbr), 12, GOLD))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_sheet_header.add_child(grid)
	for key: String in Characters.ATTRIBUTES:
		var entry: Dictionary = Characters.ATTRIBUTES[key]
		var primary := key == class_key
		var tile := _panel(grid, Color("#393127") if primary else Art.WELL, GOLD if primary else BORDER, 6)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.tooltip_text = "%s · %s\n%s" % [entry.english, entry.title, entry.effect]
		if partial.has(key):
			tile.tooltip_text += "\nÉn av to økninger mot neste hele poeng."
		var column := _stack(tile, 1)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var value := _row(column, 5)
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var abbreviation := _label(entry.abbr, 13, GOLD if primary else INK)
		abbreviation.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		abbreviation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.add_child(abbreviation)
		var modifier := "%+d" % attributes[key]
		if partial.has(key):
			modifier += " ½"
		value.add_child(_label(modifier, 21, GOLD if primary else MINT))
		column.add_child(_label(entry.title, 12, MUTED))


func _sheet_overview(draft: Dictionary, calculated: Dictionary) -> void:
	var battle := _row(_sheet, 6)
	var attack_label := "Angrep · " + String(Characters.ATTRIBUTES[calculated.strike_attribute].abbr)
	for metric in [["Helse", str(calculated.hp)], ["Forsvar", str(calculated.armor)], [attack_label, "%+d" % calculated.strike]]:
		var tile := _panel(battle, Art.WELL, BORDER, 8)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var values := _stack(tile, 2)
		values.add_child(_label(metric[0], 12, MUTED))
		values.add_child(_label(metric[1], 22, MINT))
	var saves := _label("Standhaftighet %+d   Refleks %+d   Vilje %+d" % [calculated.fortitude, calculated.reflex, calculated.will], 12, MINT)
	saves.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sheet.add_child(saves)
	var entry: Dictionary = Characters.CLASSES[draft.build]
	var equipment: Dictionary = Characters.KITS.get(draft.get("kit"), Characters.KITS[entry.kits[0]])
	var die := "1d%d" % calculated.damage_die
	if calculated.damage_bonus != 0:
		die += "%+d" % calculated.damage_bonus
	var weapon := _label("%s · %s skade · neste angrep −%d" % [equipment.title, die, calculated.attack_penalty], 12, MUTED)
	weapon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sheet.add_child(weapon)
	if _planner:
		var moves := PackedStringArray()
		for key in Tactics.REACTIONS:
			if calculated.powers.has(key):
				moves.append(Tactics.REACTIONS[key])
		if not moves.is_empty():
			_sheet_detail("Reaksjoner", ", ".join(moves))
		if calculated.powers.has("breach"):
			_sheet_detail("Brudd", str(calculated.breaches))
		if not calculated.technique.is_empty():
			_sheet_detail("Klasseteknikk", Techniques.ALL[calculated.technique].title)
		if not calculated.secondary.is_empty():
			_sheet_detail("Biklasse", Characters.CLASSES[calculated.secondary].title + " · " + Techniques.ALL[calculated.secondary_technique].title)
		for gift in calculated.gifts:
			var name: String = Options.TALENTS.get(gift[0],Options.PATHS.get(calculated.path,{})).get("title","")
			_sheet_detail(name, Options.Mastery.description(gift[1] + " " + gift[2]))
	if calculated.heal > 0:
		_sheet_detail("Kampbehandling", "Medisin %+d mot %d · %d HP ved suksess" % [calculated.medicine, calculated.heal_dc, calculated.heal])
	if not calculated.spells.is_empty():
		_sheet.add_child(_label("Runeangrep · INT · %+d · grad %d" % [calculated.spell_attack, calculated.rune_rank], 13, MINT))
	if calculated.parley:
		_sheet.add_child(_label("Forhandling · CHA · %+d" % calculated.diplomacy, 13, MINT))


func _sheet_detail(title: String, effect: String) -> void:
	var detail := _label("%s · %s" % [title, effect], 13)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sheet.add_child(detail)

func _start_choices(draft: Dictionary) -> Dictionary:
	var pending := {}
	if draft.get("creation") != "abc":
		return pending
	for key in ["origin", "heritage", "background", "path"]:
		if draft.get(key, "").is_empty():
			pending[key] = 1 if key == "path" else 0
	var state := Characters.advancement(draft, 1)
	for slot: Array in Options.slots_for(draft):
		if slot[1] == 1 and Options.active_slot(slot, state) and not state.choices.has(slot[0]):
			pending[slot[0]] = 2 if slot[2] in Options.TRAINING_KINDS else 3
	return pending


func _go_to_missing() -> void:
	if _missing.is_empty() or _locked:
		return
	_active_group = _missing.keys()[0]
	_step = _missing[_active_group]
	_level_filter = 1 if _step >= 2 else 0
	_refresh()
	if _gallery:
		_gallery.resized.connect(_reveal_choices, CONNECT_ONE_SHOT)


func _validate() -> void:
	_missing = _start_choices(_drafts[_slot])
	for index in _tabs.size():
		var count := _missing.values().count(index)
		var tab := _tabs[index]
		tab.text = tab.get_meta("title") + (" · %d" % count if count else "")
	_next_start.visible = not _locked and not _picker.visible and not _missing.is_empty()
	if _next_start.visible:
		_next_start.text = tr("Neste startvalg") + "  ·  %d  →" % _missing.size()
	_apply.text = "Bruk gruppa" if _source.is_empty() else "Lagre gruppa"
	if _planning:
		_apply.text = "Lagre til neste runde"
	var ready := Characters.roster(_drafts)
	var filled := 0
	for draft: Dictionary in _drafts:
		filled += int(not draft.is_empty())
	var complete := ready.all(Characters.creation_complete)
	_apply.disabled = _locked or ready.is_empty() or ready.size() != filled or not complete
	_strategy_button.disabled = _locked or (_apply.disabled and presets.is_empty())
	_strategy_button.tooltip_text = "Fullfør gruppa først." if _strategy_button.disabled else "Kampregler, gruppeplan og treningsarena"
	if _locked:
		_guidance.text = "Du kan bla i figurarkene mens ekspedisjonen pågår."
	elif _picker.visible:
		_guidance.text = "Velg en figur og legg den til på en ledig plass. Du kan endre navn og utstyr etterpå." if _drafts[_slot].is_empty() else "Bare den valgte plassen byttes. Figurens tidligere valg fjernes."
	elif filled != ready.size():
		_guidance.text = "Gi hver figur i gruppa et navn."
	elif not complete:
		_guidance.text = "Fullfør nivå 1-valgene for nye figurer. «Fyll ut startvalg» kan gjøre det for deg."
	else:
		var pending := 0
		for draft: Dictionary in ready:
			pending += Characters.available_choices(draft, _level)
		_guidance.text = "%d av %d plasser i gruppa%s" % [ready.size(), Characters.PARTY_LIMIT,
			" · 1 ubrukt byggevalg" if pending == 1 else (" · %d ubrukte byggevalg" % pending if pending else "")]
		if _planning:
			_guidance.text += " · Endringer trer i kraft etter langhvile eller når gruppa stopper."


func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


func _stack(parent: Control, spacing: int) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override("separation", spacing)
	parent.add_child(result)
	return result


func _row(parent: Control, spacing: int) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation", spacing)
	parent.add_child(result)
	return result


func _panel(parent: Control, fill := PANEL, border := BORDER, padding := 14) -> PanelContainer:
	var result := PanelContainer.new()
	result.add_theme_stylebox_override("panel", _style(fill, border, padding))
	parent.add_child(result)
	return result


func _button(text: String, primary := false) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.y = 36
	result.add_theme_font_size_override("font_size", 14)
	_tint_button(result, primary)
	return result


func _tint_button(button: Button, picked: bool) -> void:
	var fill := Color("#1a504d") if picked else Color("#1c3042")
	var outline := MINT if picked else BORDER
	button.add_theme_stylebox_override("normal", _style(fill, outline, 9))
	button.add_theme_stylebox_override("hover", _style(fill.lightened(.11), GOLD, 9))
	button.add_theme_stylebox_override("pressed", _style(fill.darkened(.15), GOLD, 9))


func _label(text: String, font_size: int, color := INK) -> Label:
	var label := Label.new()
	label.text = text
	if font_size >= 17:
		label.add_theme_font_override("font", Art.DISPLAY)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _style(fill: Color, outline: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


func _prestige_options(draft: Dictionary) -> void:
	var heading := _row(_options,6)
	var title := _label("Prestisjeklasser",18,GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var reset := _button("Anbefalt plan")
	reset.disabled = _locked or not draft.has("prestige_plan")
	reset.pressed.connect(_reset_prestige_plan)
	heading.add_child(reset)
	var note := _label("På nivå 20 kan gruppa starte på nivå 1 igjen. Hver figur får én varig grad. Velg rekkefølgen her. Maks fem grader per klasse.",13,MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_options.add_child(note)
	var order := Prestige.plan(draft)
	for i in range(Prestige.LIMIT):
		var row := _row(_options,8)
		var earned := i < _prestige
		var prefix := "✓ P%d" if earned else "P%d"
		var caption := _label(prefix % (i+1),14,MINT if earned else MUTED)
		caption.custom_minimum_size.x = 56
		row.add_child(caption)
		var picker := OptionButton.new()
		picker.name = "Prestige%d" % (i+1)
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.fit_to_longest_item = false
		picker.disabled = _locked
		var earlier := order.slice(0,i)
		var detail := ""
		for id: String in Prestige.CLASSES:
			var depth := earlier.count(id)
			var entry: Dictionary = Prestige.CLASSES[id]
			var index := picker.item_count
			picker.add_item("%s · %d" % [entry.title,mini(Prestige.DEPTH,depth+1)])
			picker.set_item_metadata(index,id)
			if depth >= Prestige.DEPTH:
				picker.set_item_disabled(index,true)
				continue
			var grant: Dictionary = entry.levels[depth]
			var effect: String = grant.effect if grant.has("effect") else Options.Mastery.description(grant.ability)
			picker.set_item_tooltip(index,effect)
			if order[i] == id:
				picker.select(index)
				detail = effect
				var active: String = Prestige.Ascended.LEGACY.get(id,id)
				if depth == 0:
					detail = "P%d · " % (i+1) + Prestige.Ascended.EXTRA[active][2] + (" · "+effect if active != id else "")
		picker.item_selected.connect(_set_prestige.bind(i))
		row.add_child(picker)
		var description := _label(detail,13,MINT if earned else MUTED)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_options.add_child(description)


func _set_prestige(index: int, position: int) -> void:
	if _locked:
		return
	var before: Dictionary = _drafts[_slot]
	var order := Prestige.plan(before)
	var id: String = Prestige.CLASSES.keys()[index]
	if order[position] == id or order.slice(0,position).count(id) >= Prestige.DEPTH:
		return
	if order.count(id) == Prestige.DEPTH:
		order[order.rfind(id)] = order[position]
	order[position] = id
	var after := before.duplicate(true)
	after.prestige_plan = order
	_accept_change(before,after)


func _reset_prestige_plan() -> void:
	if not _locked:
		var before: Dictionary = _drafts[_slot]
		var after := before.duplicate(true)
		after.erase("prestige_plan")
		_accept_change(before,after)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _loaded:
		_refresh_roster()
		_refresh_cards()
		if not _picker.visible:
			_show_options.call_deferred()
		_validate()
