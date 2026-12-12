extends Control

const Bestiary = preload("res://game/bestiary.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Art = preload("res://game/hud_art.gd")
const Characters = preload("res://game/characters.gd")
const Portrait = preload("res://game/character_portrait.gd")
const Options = preload("res://game/build_options.gd")
const Techniques = preload("res://game/techniques.gd")
const Tactics = preload("res://game/party_tactics.gd")

const PAGE_SIZE := 6
var _turn := HSlider.new()
var _pages := HBoxContainer.new()
var _page := 0
var _search_delay := Timer.new()
var _prev := Button.new()
var _next := Button.new()
var _counter := Label.new()
var close_button: Button
var _bestiary: Button
var _areas: Array[Button] = []
var level := 1
var build := "rogue"
var _tab := 0
var _classes := {}
var _tabs: Array[Button] = []
var _title: Label
var _hint: Label
var _search: LineEdit
var _scroll: ScrollContainer
var _cards: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Art.backdrop(self)
	var page := VBoxContainer.new()
	add_child(page)
	page.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 26)
	page.add_theme_constant_override("separation", 14)
	var heading := HBoxContainer.new()
	page.add_child(heading)
	heading.add_child(Art.glyph("book", 36))
	_text(heading, "Evnebok", 32, Art.INK, true)
	_text(heading, "Nivå %d   " % level, 16, Art.JADE)
	close_button = Button.new()
	close_button.icon = Art.icon("back")
	close_button.text = "Lukk"
	close_button.pressed.connect(queue_free)
	heading.add_child(close_button)
	close_button.grab_focus()
	page.add_child(Art.new("rule"))
	var body := HBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	page.add_child(body)
	var nav := VBoxContainer.new()
	nav.custom_minimum_size.x = 204
	nav.add_theme_constant_override("separation", 8)
	var navigation := ScrollContainer.new()
	navigation.custom_minimum_size.x = 228
	navigation.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(navigation)
	navigation.add_child(nav)
	for id in Characters.CLASSES:
		var button := Button.new()
		button.text = Characters.CLASSES[id].title
		button.custom_minimum_size.y = 47
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(select_class.bind(id))
		nav.add_child(button)
		_classes[id] = button
	_bestiary = Button.new()
	_bestiary.text = "Fiendebok"
	_bestiary.icon = Art.icon("foe")
	_bestiary.custom_minimum_size.y = 46
	_bestiary.pressed.connect(show_area.bind(0))
	nav.add_child(_bestiary)
	nav.add_child(Art.new("rule"))
	_text(nav, "Når en annen i gruppa treffer et merket mål, brukes merket og gir ekstra skade.", 14, Art.MUTED, true, true)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	body.add_child(content)
	var top := HBoxContainer.new()
	content.add_child(top)
	_title = _text(top, "", 25, Art.TEXT, true)
	_search = LineEdit.new()
	_search.placeholder_text = "Søk i evneboka"
	_search.clear_button_enabled = true
	_search.custom_minimum_size.x = 230
	top.add_child(_search)
	_turn.custom_minimum_size = Vector2(244, 30)
	_turn.min_value = -180
	_turn.max_value = 180
	_turn.value = -16
	_turn.tooltip_text = "Roter figurene"
	top.add_child(_turn)
	_turn.value_changed.connect(func(angle: float) -> void:
		for card in _cards.get_children():
			var portrait := card.find_child("BodyView",true,false) as Portrait
			if portrait:
				portrait.compare(deg_to_rad(angle)))
	_search_delay.one_shot = true
	_search_delay.wait_time = 0.14
	add_child(_search_delay)
	_search_delay.timeout.connect(_refresh)
	_search.text_changed.connect(func(_query: String) -> void:
		_page = 0
		_search_delay.start())
	var row := HBoxContainer.new()
	content.add_child(row)
	for title in ["Klasseevner", "Formler", "Klassetalenter", "Ferdigheter", "Felles", "Opphav"]:
		var tab := Button.new()
		tab.text = title
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.pressed.connect(select_tab.bind(_tabs.size()))
		row.add_child(tab)
		_tabs.append(tab)
	for key in Bestiary.TYPES:
		var area := Button.new()
		area.text = Dungeons.ROUTES[key].title
		area.size_flags_horizontal = SIZE_EXPAND_FILL
		area.pressed.connect(show_area.bind(_areas.size()))
		row.add_child(area)
		_areas.append(area)
	_hint = _text(content, "", 14, Art.MUTED, true, true)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(_scroll)
	_cards = GridContainer.new()
	_cards.columns = 2
	_cards.size_flags_horizontal = SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("h_separation", 12)
	_cards.add_theme_constant_override("v_separation", 12)
	_scroll.add_child(_cards)
	content.add_child(_pages)
	_prev.text = "Forrige side"
	_next.text = "Neste side"
	_pages.add_child(_prev)
	_pages.add_spacer(false)
	_pages.add_child(_counter)
	_pages.add_spacer(false)
	_pages.add_child(_next)
	_prev.pressed.connect(func() -> void:
		_page -= 1
		_refresh())
	_next.pressed.connect(func() -> void:
		_page += 1
		_refresh())
	select_class(build)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()


func select_class(id: String) -> void:
	build = id if Characters.CLASSES.has(id) else "rogue"
	for key in _classes:
		Art.tab(_classes[key], key == build)
		Portrait.badge(_classes[key], key)
	var entry: Dictionary = Characters.CLASSES[build]
	_title.text = "%s   ·   %s" % [entry.title, Characters.ATTRIBUTES[entry.key].title]
	Art.tab(_bestiary, false)
	for area in _areas:
		area.hide()
	for tab in _tabs:
		tab.show()
	_tabs[1].visible = build in Characters.Frontier.CASTERS
	select_tab(5 if _tab == 5 else (1 if _tabs[1].visible else 0))


func show_area(index: int) -> void:
	for key in _classes:
		Art.tab(_classes[key], false)
		Portrait.badge(_classes[key], key)
	for tab in _tabs:
		tab.hide()
	for i in _areas.size():
		_areas[i].show()
		Art.tab(_areas[i], i == index)
	Art.tab(_bestiary, true)
	_title.text = "Fiendebok   ·   %d" % Bestiary.ALL.size()
	select_tab(_tabs.size() + index)


func select_tab(index: int) -> void:
	_tab = index
	_page = 0
	_pages.visible = _tab >= 5
	_search.visible = _tab != 5
	_turn.visible = _tab == 5
	_cards.columns = 5 if _tab == 5 else 2
	_search.placeholder_text = "Søk etter fiender" if _pages.visible else "Søk i evneboka"
	for i in _tabs.size():
		Art.tab(_tabs[i], i == index)
	_search.clear()
	_refresh()


func _refresh() -> void:
	_search_delay.stop()
	for old in _cards.get_children():
		_cards.remove_child(old)
		old.queue_free()
	_scroll.scroll_vertical = 0
	var entry: Dictionary = Characters.CLASSES[build]
	_hint.text = entry.description
	match _tab:
		0:
			_hint.text = "Velg én teknikk i figurverkstedet. Velg tidspunkt under Kampregler."
			if Characters.SIGNATURES.has(build):
				_card(Characters.SIGNATURES[build], "Signatur", "crest", Art.INK)
			_card({"title":Tactics.Discipline.MOVES[build][0],"effect":Tactics.Discipline.MOVES[build][1]},"Nivå 5 · 2 kraft","fight",Art.JADE)
			for action in Tactics.CLASS_ACTIONS.get(build,[]):
				_card({"title":Tactics.ACTIONS[action],"effect":Tactics.CLASS_EFFECTS[action]}, "Kampregler", "fight", Art.INK)
			for tech in Techniques.ALL.values():
				if tech.build == build:
					_card(tech, "Klasseteknikk", "fight", Art.JADE)
			for id in Options.PATHS:
				var path: Dictionary = Options.PATHS[id].duplicate()
				if path.build == build:
					for milestone in Options.Mastery.MILESTONES:
						path.effect += "\n" + "Nivå %d · " % milestone + Options.Mastery.progress(id, milestone)
					_card(path, "Klassevei", "compass", Color("#9bbdf3"))
		1:
			_hint.text = "Hver rune kan brukes én gang per kamp. Gruppa deler opptil 3 resonans mellom kampene i en etappe."
			var spells := Options.SPELLS.keys()
			spells.sort_custom(func(a,b): return Options.SPELLS[a].get("rank",1) < Options.SPELLS[b].get("rank",1))
			for id in spells:
				var spell: Dictionary = Options.SPELLS[id]
				var school: Dictionary = Options.Schools.ALL[spell.school]
				if spell.kind == "attack":
					spell = spell.merged({"effect":Tactics.Status.TYPES[preload("res://game/battlefield.gd").element({},id)] + " · " + spell.effect},true)
				spell = spell.merged({"effect":spell.effect + "\n" + school.title + " · " + school.effect},true)
				match spell.kind:
					"attack": _card(spell, "Angrep", "star", Color("#ffaa79"))
					"heal": _card(spell, "Heling", "heart", Art.JADE)
					"ward": _card(spell, "Vern", "shield", Color("#91caff"))
		2:
			for original in Options.TALENTS.values():
				var feat: Dictionary = original
				if original.has("excludes"):
					feat = original.duplicate()
					feat.effect += "\nUtelukker " + Options.TALENTS[original.excludes].title
				if feat.kind == "secondary" and feat.secondary != build:
					_card(feat, "Biklasse", "crest", Art.JADE)
				if feat.kind == "style" and Options.PATHS[feat.path].build == build:
					_card(feat, Options.PATHS[feat.path].title, "star", Art.JADE)
				if feat.kind in ["class","archetype"] and feat.get("build", build) == build:
					_card(feat, "Klassetalent", "amulet", Art.INK)
		3:
			for id in Characters.SKILLS:
				var skill: Dictionary = Characters.SKILLS[id]
				var trained: bool = id in entry.skills
				_card(skill, "Trent" if trained else "Ferdighet", "boot", Art.JADE if trained else Art.MUTED,
						Characters.ATTRIBUTES[skill.attribute].title)
		4:
			for row in [
				["Gjennombløt","Våt varer 2 runder. Neste lyntreff gir 75 % ekstra skade. Elementstein overstyrer runens type."],
				["Bryt motstand","Fjerner halv skade i 2 runder. Immunitet består."],
				["Konsentrasjon","Gir +6 skade i 3 runder. Skade bryter konsentrasjonen."],
				["Kontrollvern","Bedøvelse, lammelse, frykt og stillhet gir 3 runder kontrollvern. Bosser tåler bedøvelse og lammelse."],
				["Feltlege","Gjenoppliv, Gruppepleie, Livskraft og Hellig støt koster 2 kraft. Rens er gratis."],
				["Reaksjoner","Motsvar, Beskytt alliert eller Avbryt varslet angrep. Én reaksjon per runde før bonuser."]]:
				_card({"title":row[0],"effect":row[1]},"Kampregler","fight",Art.JADE)
			for move in Tactics.MOVES.values():
				_card(move, "Kampteknikk", "fight", Art.INK)
			for role in Tactics.ROLES.values():
				_card(role, "Rolle", "party", Art.JADE)
			for sigil in Tactics.SIGILS.values():
				_card(sigil, "Segl", "ring", Color("#c0a9ff"))
		5:
			_hint.text = "Samme klasse og målestokk. Dra skyveknappen for å rotere figurene."
			var first := _page*5
			_prev.disabled = first == 0
			_next.disabled = first+5 >= Characters.ORIGINS.size()
			_counter.text = "%d–%d / %d" % [first+1,mini(first+5,Characters.ORIGINS.size()),Characters.ORIGINS.size()]
			for origin in Characters.ORIGINS.keys().slice(first,first+5):
				var info: Dictionary = Characters.ORIGINS[origin]
				var box := VBoxContainer.new()
				box.size_flags_horizontal = SIZE_EXPAND_FILL
				_cards.add_child(box)
				var portrait := Portrait.new()
				portrait.name = "BodyView"
				portrait.custom_minimum_size.y = 338
				box.add_child(portrait)
				portrait.show_build(build,origin)
				portrait.compare(deg_to_rad(_turn.value))
				_text(box, info.title, 17, Art.INK)
				_text(box, info.effect, 13, Art.JADE, true, true)
		_:
			_hint.text = "Verdiene gjelder en gruppe på fire på første etappe. Bosser og dypere etapper er farligere."
			var query := _search.text.strip_edges().to_lower()
			var matches: Array[String] = []
			for id in Bestiary.TYPES[Bestiary.TYPES.keys()[_tab - _tabs.size()]]:
				var foe: Dictionary = Bestiary.ALL[id]
				var skill: Dictionary = Bestiary.TRAITS.get(foe.get("trait",""), {"title":"Grunnangrep","effect":""})
				if query.is_empty() or (tr(foe.name) + " " + tr(skill.title) + " " + tr(skill.effect)).to_lower().contains(query):
					matches.append(id)
			var first := _page * PAGE_SIZE
			_prev.disabled = _page == 0
			_next.disabled = first + PAGE_SIZE >= matches.size()
			_counter.text = "%d–%d / %d" % [mini(first+1,matches.size()), mini(first+PAGE_SIZE,matches.size()),matches.size()]
			for id in matches.slice(first, first+PAGE_SIZE):
				_enemy_card(id)
	if _cards.get_child_count() == 0:
		_text(_cards, "Ingen treff", 17, Art.MUTED)


func _enemy_card(id: String) -> void:
	var foe: Dictionary = Bestiary.ALL[id]
	var skill: Dictionary = Bestiary.TRAITS.get(foe.get("trait", ""), {"title":"Grunnangrep","effect":""})
	var panel := _panel(Art.ALERT if foe.has("trait") else Art.EDGE, false)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	panel.add_child(row)
	var portrait := Portrait.new()
	portrait.custom_minimum_size = Vector2(94,94)
	portrait.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(portrait)
	portrait.show_build(id)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(box)
	_text(box, foe.name, 18, Art.TEXT, true, true)
	_text(box, "%d HP  ·  %s %d  ·  +%d  ·  1d%d+%d" % [Bestiary.health(id,4,0), "Forsvar", foe.armor, foe.strike, foe.die, foe.bonus], 13, Art.MUTED)
	_text(box, skill.title, 15, Art.INK)
	if foe.has("trait"):
		_text(box, skill.effect, 14, Art.TEXT, true, true)


func _card(data: Dictionary, kind: String, symbol: String, accent: Color, tag := "") -> void:
	var desc: String = data.effect
	for skill in data.get("experts",[]):
		desc += "  %s · %s." % ["Ekspert", Options.EXPERT_NAMES[skill]]
	if data.has("needs") and not desc.contains("Krever "):
		desc += "  %s %s." % ["Krever", Options.TALENTS[data.needs].title]
	if not _search.text.strip_edges().is_empty() and not (tr(data.title) + " " + tr(kind) + " " + tr(desc)).to_lower().contains(_search.text.strip_edges().to_lower()):
		return
	var required := int(data.get("level", 2 * int(data.get("rank", 1)) - 1))
	var panel := _panel(accent, level < required)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(Art.glyph(symbol, 22, accent))
	_text(header, data.title, 18, Art.TEXT, true)
	_text(header, tag if tag else "Nivå %d" % required, 13, Art.MUTED if level >= required else Art.INK)
	_text(box, kind, 13, accent)
	_text(box, desc, 15, Art.TEXT, true, true)


func _text(parent: Control, value: String, pixels: int, color: Color, expand := false, wrap := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", pixels)
	if pixels >= 24:
		label.add_theme_font_override("font", Art.DISPLAY)
	if expand:
		label.size_flags_horizontal = SIZE_EXPAND_FILL
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _panel(accent: Color, locked: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Art.SURFACE if not locked else Art.WELL
	style.set_corner_radius_all(7)
	style.set_content_margin_all(14)
	style.border_width_left = 3
	style.border_color = accent if not locked else Art.EDGE
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	_cards.add_child(panel)
	return panel

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not _search.text.is_empty():
		_page = 0
		_refresh.call_deferred()
