extends Control

signal closed
signal equip_requested(member: int, slot: String, id: String, planning: bool)
signal shop_requested(member: int)
signal edit_requested(member: int, step: int, level: int)

const CharacterSetup = preload("res://game/character_setup.gd")
const Language = preload("res://game/language.gd")
const Art = preload("res://game/hud_art.gd")
const Techniques = preload("res://game/techniques.gd")
const SetDetails = preload("res://game/set_details.gd")
const Loot = preload("res://game/loot.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Characters = preload("res://game/characters.gd")
const Options = preload("res://game/build_options.gd")
const Expedition = preload("res://game/expedition.gd")
const Rules = preload("res://game/rules.gd")
const CharacterPortrait = preload("res://game/character_portrait.gd")
const DISPLAY_FONT = preload("res://art/ui/NotoSerifDisplay-Medium.ttf")

const BASE := Art.BASE
const SURFACE := Art.SURFACE
const RECESSED := Art.WELL
const BORDER := Art.EDGE
const INK := Art.TEXT
const MUTED := Art.MUTED
const GOLD := Art.INK
const MINT := Art.JADE
const PROGRESS_COLORS := {"Trening": Color("#89b7a0"), "Talenter": Color("#c9a25f"), "Klasse": Color("#92a9d0")}
const TABS := ["Oversikt", "Kamp", "Evner", "Progresjon", "Utstyr"]
const GEAR_TAB := 4
const SAVES := {"fortitude": ["Standhaftighet", "constitution"],
	"reflex": ["Refleks", "dexterity"], "will": ["Vilje", "wisdom"]}

var _party: Array = []
var _active_party: Array = []
var _pending_party: Array = []
var _stock: Dictionary = {}
var _next_gear := false
var _prestige := 0
var _training: Array = []
var _member := 0
var _level := 1
var _xp := 0
var _locked := false
var _planning := false
var _tab := 0
var _progress_level := 1
var _current_hp: Array = []
var _journey_max: Array = []
var _stats: Dictionary = {}

var _rail: VBoxContainer
var _page_body: BoxContainer
var _summary_columns: BoxContainer
var _page: VBoxContainer
var _body_scroll: ScrollContainer
var _portrait: CharacterPortrait
var _health_bar: ProgressBar
var _health_value: Label
var _identity: VBoxContainer
var _party_bar: HBoxContainer
var _tabs: Array[Button] = []
var _continue: Button
var _edit: Button
var _state: Label
var _timeline: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Art.backdrop(self)

	var frame := MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 24)
	add_child(frame)
	var root := _stack(frame, 12)
	var masthead := _row(root, 10)
	masthead.add_child(Art.glyph("party", 36))
	var title := _heading(masthead, "Figurark", 32, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_state = _label(masthead, "", 13, MUTED)
	_state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_edit = _button(masthead, "Figurverksted")
	_edit.icon = Art.icon("forge")
	_edit.pressed.connect(_request_workshop.bind(0, 0))
	Language.picker(masthead)
	_continue = _button(masthead, "Til spillet")
	_continue.icon = Art.icon("back")
	_continue.pressed.connect(func() -> void: closed.emit())

	var navigation := _row(root, 6)
	for index in range(TABS.size()):
		var tab := _button(navigation, TABS[index])
		tab.icon = Art.icon(["book", "fight", "star", "flag", "chest"][index], 18)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_pick_tab.bind(index))
		_tabs.append(tab)

	_body_scroll = ScrollContainer.new()
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_body_scroll)
	_page_body = BoxContainer.new()
	_page_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_body.add_theme_constant_override("separation", 12)
	_body_scroll.add_child(_page_body)

	var rail_panel := _panel(_page_body, SURFACE)
	rail_panel.custom_minimum_size.x = 236
	rail_panel.size_flags_horizontal = Control.SIZE_FILL
	_rail = _stack(rail_panel, 9)
	_portrait = CharacterPortrait.new()
	_portrait.custom_minimum_size.y = 184
	_rail.add_child(_portrait)
	_identity = _stack(_rail, 8)

	var page_panel := _panel(_page_body, SURFACE)
	page_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page = _stack(page_panel, 13)
	_party_bar = _row(root, 6)
	resized.connect(_fit)
	_fit()


func configure(party: Array, xp: int, training: Array, locked: bool, selected_member := -1,
		planning := false, stock := {}, pending_party := [], prestige := 0) -> void:
	_prestige = prestige
	_planning = planning
	var next_level := Expedition.level_for(xp)
	if _party.is_empty() or (next_level != _level and _progress_level == _level):
		_progress_level = next_level
	_active_party = party
	_pending_party = pending_party if not pending_party.is_empty() else party
	_stock = stock
	_next_gear = _next_gear and planning
	_party = _pending_party if _next_gear else _active_party
	_level = next_level
	_xp = xp
	_training = training
	_locked = locked
	if selected_member >= 0:
		_member = selected_member
	_member = clampi(_member, 0, maxi(_party.size() - 1, 0))
	if not locked:
		_current_hp = []
		_journey_max = []
	_refresh()


func set_current_health(hp: Array, maximum: Array) -> void:
	if hp == _current_hp and maximum == _journey_max:
		return
	_current_hp = hp
	_journey_max = maximum
	_update_health()


func _pick_member(index: int) -> void:
	_member = index
	_body_scroll.scroll_vertical = 0
	_refresh()


func _pick_tab(index: int) -> void:
	_tab = index
	_body_scroll.scroll_vertical = 0
	if _next_gear and index != GEAR_TAB:
		_switch_loadout(false)
	else:
		_show_page()


func _pick_progress(level: int) -> void:
	_progress_level = level
	_show_page()


func _request_workshop(step: int, level: int) -> void:
	if not _locked or _planning:
		edit_requested.emit(_member, step, level)


func _refresh() -> void:
	_clear(_identity)
	_clear(_party_bar)
	for index in range(_party.size()):
		var member: Dictionary = _party[index]
		var role := tr(Characters.CLASSES[member.build].title)
		var name: String = member.name
		var button := _button(_party_bar, "%s\n%s" % [name, role])
		button.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.custom_minimum_size.y = 48
		button.tooltip_text = name + " · " + role
		_button_style(button, index == _member)
		CharacterPortrait.badge(button, member.build, member.get("origin",""))
		button.pressed.connect(_pick_member.bind(index))
	if _party.is_empty():
		return
	var person: Dictionary = _party[_member]
	var job: Dictionary = Characters.CLASSES[person.build]
	_stats = Expedition.stats(person.build, _level, _training, person.background, person, _prestige)
	_edit.disabled = _locked and not _planning
	_edit.text = "Planlegg neste runde" if _planning else "Figurverksted"
	_edit.tooltip_text = "Tilgjengelig i leiren" if _edit.disabled else "Rediger gruppa og byggevalgene"
	_portrait.show_build(person.build,person.get("origin",""),person)

	var name := _heading(_identity, person.name, 27, INK)
	name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label(_identity, "%s · Nivå %d" % [job.title, _level], 14, GOLD)
	if _prestige:
		_wrapped(_identity,Characters.Prestige.summary(_stats.prestige),13,MINT)
	_xp_indicator()
	var health := _row(_identity, 6)
	health.add_child(Art.glyph("heart", 14, MINT))
	var health_tag := _label(health, "Helse", 13, MUTED)
	health_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_health_value = _label(health, "", 14, INK)
	_health_bar = _meter(_identity, MINT)
	_update_health()

	_rule(_identity)
	_heading(_identity, "Egenskaper", 20)
	for key: String in Characters.ATTRIBUTES:
		var stat: Dictionary = Characters.ATTRIBUTES[key]
		var tone := GOLD if key == job.key else MUTED
		var value := "%+d" % int(_stats.attributes[key])
		if _stats.partial.has(key):
			value += "  ½"
		var stat_row := _fact(_identity, stat.abbr + "   " + stat.title, value, tone)
		stat_row.tooltip_text = "%s\n%s" % [stat.english, stat.effect]
		if _stats.partial.has(key):
			stat_row.tooltip_text += "\nÉn av to økninger mot neste hele poeng."
	_show_page()


func _xp_indicator() -> void:
	var meter := _meter(_identity, GOLD)
	meter.max_value = Expedition.XP_PER_LEVEL
	meter.value = Expedition.XP_PER_LEVEL if _level == Expedition.MAX_LEVEL else _xp % Expedition.XP_PER_LEVEL
	var hint := "%d / %d XP til nivå %d" % [int(meter.value), Expedition.XP_PER_LEVEL, _level + 1]
	_label(_identity, "Maksnivå · %d XP" % _xp if _level == Expedition.MAX_LEVEL else hint, 12, MUTED)


func _update_health() -> void:
	if not is_instance_valid(_health_bar) or _stats.is_empty():
		return
	var maximum := int(_stats.hp)
	var current := maximum
	var travelling := _locked and not _next_gear and _member < _current_hp.size() and _member < _journey_max.size()
	_state.text = "På ekspedisjon" if travelling else ("Skrivebeskyttet" if _locked else "")
	if _next_gear:
		_state.text = "Neste runde"
	if travelling:
		maximum = int(_journey_max[_member])
		current = int(_current_hp[_member])
	_health_value.text = "%d / %d HP" % [current, maximum]
	_health_bar.max_value = maximum
	_health_bar.value = current
	var tint := Art.health_color(current, maximum)
	_health_bar.add_theme_stylebox_override("fill", _style(tint, tint, 1))


func _show_page() -> void:
	_clear(_page)
	_summary_columns = null
	_timeline = null
	for index in range(_tabs.size()):
		Art.tab(_tabs[index], index == _tab)
	if _party.is_empty():
		return
	var person: Dictionary = _party[_member]
	match _tab:
		0: _overview(person)
		1: _combat(person)
		2: _abilities(person)
		3: _progression(person)
		GEAR_TAB: _equipment(person)
	_fit()


func show_equipment() -> void:
	_pick_tab(GEAR_TAB)


func _switch_loadout(upcoming: bool) -> void:
	_next_gear = upcoming
	_party = _pending_party if upcoming else _active_party
	_member = mini(_member, _party.size() - 1)
	_refresh()


func _equipment(person: Dictionary) -> void:
	var actions := _row(_page, 8)
	if _planning:
		var current := _button(actions, "I bruk")
		var upcoming := _button(actions, "Neste runde")
		Art.tab(current, not _next_gear)
		Art.tab(upcoming, _next_gear)
		current.pressed.connect(_switch_loadout.bind(false))
		upcoming.pressed.connect(_switch_loadout.bind(true))
	var hint := "Velg utstyr for figuren. Endringer lagres med en gang."
	if _planning:
		hint = "Lagres til neste runde." if _next_gear else "Velg «Neste runde» for å bytte utstyr."
	elif _locked:
		hint = "Du kan bytte utstyr i leiren."
	var info := _wrapped(actions, hint, 14, MUTED)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var shop := _button(actions, "Butikk")
	shop.icon = Art.icon("shop", 18)
	shop.pressed.connect(func() -> void: shop_requested.emit(_member))

	_summary_columns = _columns(_page)
	var kit := _stack(_panel(_summary_columns, RECESSED), 8)
	_heading(kit, "Grunnutstyr", 22)
	_gear_slot(kit, person, "kit", "Våpenpakke", "fight", Characters.KITS, Characters.CLASSES[person.build].kits)
	_gear_slot(kit, person, "armor_kit", "Rustning", "shield", Options.ARMOR, Options.ARMOR.keys())
	_gear_slot(kit, person, "gear", "Reiseutstyr", "chest", Options.GEAR, Options.GEAR.keys())
	var magic := _stack(_panel(_summary_columns, RECESSED), 8)
	_heading(magic, "Magisk utstyr", 22)
	for slot: String in Loot.SLOTS:
		var ids := []
		for id: String in Loot.ITEMS:
			if Loot.ITEMS[id].slot == slot and _stock.get(id, 0) > 0 and Loot.matches_class(person, id):
				ids.append(id)
		_gear_slot(magic, person, slot, Loot.SLOTS[slot], Loot.icon(slot), Loot.ITEMS, ids)
	if Loot.can_engrave(person):
		_gear_slot(magic,person,"engraving","Gravering","ring",Loot.ENGRAVINGS,Loot.ENGRAVINGS.keys())
	else:
		_wrapped(magic,"Ta på magisk utstyr for å velge en gravering.",13,MUTED)
	for key in _stats.sets:
		_wrapped(magic,Loot.set_info(key,_stats.sets[key]),13,MINT if _stats.sets[key] >= 2 else MUTED)
	var stats := _row(_page, 22)
	for pair in [["Angrep", "%+d" % _stats.strike], ["Skade", _damage_text()], ["Rustningsklasse", str(_stats.armor)]]:
		var value := _row(stats, 8)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(value, pair[0], 14, MUTED)
		_label(value, pair[1], 15, MINT)
	_wrapped(_page, "Finn utstyr i dungeons eller kjøp det i butikken. Ta av en gjenstand for å gi den til en annen figur.", 13, MUTED)


func _gear_slot(parent: Control, person: Dictionary, slot: String, title: String, icon: String,
		catalog: Dictionary, ids: Array) -> void:
	_rule(parent)
	var header := _row(parent, 7)
	header.add_child(Art.glyph(icon, 18))
	_label(header, title, 14, GOLD)
	var equipped: String = person.get(slot, ids[0] if slot == "kit" else "")
	var item: Dictionary = catalog.get(equipped, {})
	if Loot.SLOTS.has(slot) and not item.is_empty():
		SetDetails.attach(header, equipped, person, _stock)
	if (_locked and not _next_gear) or ids.is_empty():
		_label(parent, item.get("title", "Ingen valgt"), 16, MUTED if item.is_empty() else INK)
	else:
		var menu := OptionButton.new()
		menu.name = slot
		menu.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		menu.fit_to_longest_item = false
		menu.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		menu.custom_minimum_size.y = 34
		menu.add_theme_font_size_override("font_size", 15)
		menu.add_theme_stylebox_override("normal", _style(SURFACE, BORDER, 7))
		menu.add_theme_stylebox_override("hover", _style(SURFACE.lightened(.08), GOLD, 7))
		if slot != "kit":
			menu.add_item(tr("Ingen valgt" if equipped.is_empty() else "Ta av"))
			menu.set_item_metadata(0, "")
		for id: String in ids:
			var index := menu.item_count
			var caption := tr(catalog[id].title)
			var blocked := Loot.SLOTS.has(slot) and not Loot.can_equip(person,slot,id)
			var taken := Loot.SLOTS.has(slot) and id != equipped and Loot.available(_stock, _party, id) <= 0
			if taken:
				for owner: Dictionary in _party:
					if owner.get(slot) == id:
						caption += " · " + owner.name
			if blocked:
				caption += " · " + tr("Kun én legendarisk gjenstand")
			menu.add_item(caption)
			menu.get_popup().set_item_auto_translate_mode(index,AUTO_TRANSLATE_MODE_DISABLED)
			menu.set_item_metadata(index, id)
			menu.set_item_tooltip(index, tr("Kun én legendarisk gjenstand" if blocked else catalog[id].effect))
			menu.set_item_disabled(index, taken or blocked)
			if id == equipped:
				menu.select(index)
		parent.add_child(menu)
		menu.item_selected.connect(func(index: int) -> void:
			equip_requested.emit(_member, slot, menu.get_item_metadata(index), _next_gear))
	if not item.is_empty():
		_wrapped(parent, item.effect, 13, MINT)


func show_save_failure() -> void:
	_show_page()
	_wrapped(_page, "Kunne ikke lagre gruppa. Prøv igjen.", 14, Art.ALERT)


func _overview(person: Dictionary) -> void:
	_summary_columns = _columns(_page)
	var combat := _stack(_panel(_summary_columns, RECESSED), 8)
	var skills := _stack(_panel(_summary_columns, RECESSED), 7)
	_heading(combat, "Kampverdier")
	_rule(combat)
	var weapon := _weapon(person)
	_label(combat, weapon.title, 15, GOLD)
	_fact(combat, "Første angrep", "%+d" % _stats.strike)
	_fact(combat, "Neste angrep", "%+d" % (_stats.strike - _stats.attack_penalty))
	_fact(combat, "Skade", _damage_text())
	_rule(combat)
	_fact(combat, "Rustningsklasse", str(_stats.armor), GOLD)
	for save: String in SAVES:
		var name_: String = SAVES[save][0]
		var save_row := _fact(combat, name_, "%+d" % _stats[save])
		save_row.tooltip_text = _save_formula(save)
	if _stats.rune_rank > 0:
		_rule(combat)
		_fact(combat, "Runeangrep", "%+d" % _stats.spell_attack)

	if not _locked or _planning:
		var editing: Dictionary = _pending_party[_member] if _member < _pending_party.size() else {}
		if not editing.is_empty() and editing.name == person.name:
			var pending := Characters.available_choices(editing, _level)
			if pending:
				var level_up := _button(combat, "Nivåvalg · %d" % pending)
				level_up.icon = Art.icon("star", 18)
				level_up.pressed.connect(_request_workshop.bind(CharacterSetup.LEVEL_STEP, 0))

	_heading(skills, "Ferdigheter")
	_rule(skills)
	_skill_line(skills, "Ferdighet", "Grad", "Kast", "", true)
	for skill: String in Characters.SKILLS:
		var entry: Dictionary = Characters.SKILLS[skill]
		var grade: int = _stats.skill_ranks[skill]
		var abbreviation: String = Characters.ATTRIBUTES[entry.attribute].abbr
		_skill_line(skills, entry.title, Options.RANK_NAMES[grade], "%+d" % _stats[skill], abbreviation,
			false, _skill_formula(skill, grade))
	var background: Dictionary = Characters.BACKGROUNDS.get(person.get("background"), {})
	var origin: Dictionary = Characters.ORIGINS.get(person.get("origin"), {})
	if not background.is_empty() or not origin.is_empty():
		var context := _stack(_panel(_page, RECESSED), 7)
		_heading(context, "Identitet", 20)
		if not origin.is_empty():
			var heritage: Dictionary = Options.HERITAGES.get(person.get("heritage"), {})
			_fact(context, "Opphav", origin.title + (" · " + String(heritage.title) if not heritage.is_empty() else ""))
		if not background.is_empty():
			_fact(context, "Bakgrunn", background.title)


func _combat(person: Dictionary) -> void:
	_summary_columns = _columns(_page)
	var weapon := _weapon(person)
	var attack := _stack(_panel(_summary_columns, RECESSED), 8)
	_heading(attack, "Angrep")
	_label(attack, weapon.title, 15, GOLD)
	_rule(attack)
	var key: String = _stats.strike_attribute
	var stat: String = Characters.ATTRIBUTES[key].abbr
	var attribute: int = _stats.attributes[key]
	var rank := Rules.proficiency(_level, _stats.weapon_rank)
	_fact(attack, stat, "%+d" % attribute)
	_fact(attack, "Våpentrening · " + Options.RANK_NAMES[_stats.weapon_rank], "%+d" % rank)
	_bonus_remainder(attack, _stats.strike - attribute - rank)
	_fact(attack, "Første angrep", "%+d" % _stats.strike, GOLD)
	_fact(attack, "Straff ved neste angrep", "%+d" % -_stats.attack_penalty)
	_fact(attack, "Neste angrep", "%+d" % (_stats.strike - _stats.attack_penalty))
	_rule(attack)
	_fact(attack, "Skade ved treff", _damage_text())
	_fact(attack, "Kritisk treff", "2 × (%s)" % _damage_text())
	if _stats.rune_rank > 0:
		_rule(attack)
		_fact(attack, "Runeangrep · grad %d" % _stats.rune_rank, "%+d" % _stats.spell_attack)

	var defense := _stack(_panel(_summary_columns, RECESSED), 8)
	_heading(defense, "Forsvar")
	var armor: Dictionary = Options.ARMOR.get(person.get("armor_kit"), {})
	_label(defense, armor.get("title", "Klassens grunnforsvar"), 15, GOLD)
	_rule(defense)
	var entry: Dictionary = Characters.CLASSES[person.build]
	var base: int = entry.armor - entry.dexterity - 2
	var armor_rank := Rules.proficiency(_level, _stats.proficiency.armor)
	_fact(defense, "Grunnforsvar", str(base))
	_fact(defense, "DEX · grense %+d" % _stats.armor_dex_cap, "%+d" % _stats.armor_dex)
	_fact(defense, "Rustningstrening", "%+d" % armor_rank)
	_bonus_remainder(defense, _stats.armor - base - armor_rank - _stats.armor_dex)
	_fact(defense, "Rustningsklasse", str(_stats.armor), GOLD)
	if _stats.guard > 0:
		_fact(defense, "Skadevern ved treff", str(_stats.guard))
	_rule(defense)
	_heading(defense, "Redningskast", 20)
	for save: String in SAVES:
		_fact(defense, SAVES[save][0], "%+d" % _stats[save]).tooltip_text = _save_formula(save)


func _abilities(person: Dictionary) -> void:
	_summary_columns = _columns(_page)
	var features := _stack(_panel(_summary_columns, RECESSED), 10)
	var talents := _stack(_panel(_summary_columns, RECESSED), 10)
	_heading(features, "Klasse og ekspedisjon")
	var job: Dictionary = Characters.CLASSES[person.build]
	_label(features, job.title, 15, GOLD)
	_wrapped(features, job.description, 13, MUTED)
	if not _stats.prestige.is_empty():
		_detail(features,"Prestisje %d" % _prestige,Characters.Prestige.summary(_stats.prestige))
	if _stats.has("supply"):
		_fact(features,"Vers per etappe" if person.build == "skald" else "Brygg per etappe",str(_stats.supply))
		_fact(features,"Kraft",str(_stats.potency))
	if not _stats.technique.is_empty():
		var technique: Dictionary = Techniques.ALL[_stats.technique]
		_detail(features, technique.title, technique.effect + " · " + Tactics.TIMING[person.get("timing","hit")])
	if not _stats.secondary.is_empty():
		var second: Dictionary = Techniques.ALL[_stats.secondary_technique]
		_detail(features, "Biklasse · " + Characters.CLASSES[_stats.secondary].title, second.title + " · " + second.effect + " · " + Tactics.TIMING[_stats.secondary_timing])
	if Characters.SIGNATURES.has(person.build):
		var signature: Dictionary = Characters.SIGNATURES[person.build]
		_detail(features, signature.title, signature.effect)
	for pair in [["heritage", Options.HERITAGES], ["path", Options.PATHS], ["gear", Options.GEAR]]:
		var option: Dictionary = pair[1].get(person.get(pair[0]), {})
		if not option.is_empty():
			_detail(features, option.title, option.effect)
	for milestone in Options.Mastery.MILESTONES:
		var description := Options.Mastery.progress(person.get("path",""), milestone)
		var style: Dictionary = Options.TALENTS.get(_stats.growth.get("style_%d" % milestone),{})
		if not style.is_empty():
			description = style.title + " · " + style.effect
		if milestone <= _level and not description.is_empty():
			_detail(features, "Nivå %d" % milestone, description)
	_detail(features, "Plassering", Options.Mastery.FORMATIONS[_stats.position])
	for slot: String in Loot.SLOTS:
		if person.has(slot):
			var item: Dictionary = Loot.ITEMS[person[slot]]
			_detail(features, item.title, item.effect)
	if person.has("engraving"):
		var engraving: Dictionary = Loot.ENGRAVINGS[person.engraving]
		_detail(features,engraving.title,engraving.effect)
	for key: String in Tactics.CHOICES:
		if person.has(key):
			var choice: Dictionary = Tactics.CHOICES[key][person[key]]
			_detail(features, choice.title, choice.effect)
	if _stats.can_pick_locks:
		_detail(features, "Dirking", "Fingerferdighet %+d · %d framdrift ved suksess" % [
			_stats.thievery, 1 + _stats.lock_progress])
	if _stats.heal > 0:
		_detail(features, "Kampbehandling", "%d forsøk · Medisin %+d mot %d · %d HP ved suksess" % [
			_stats.treatments, _stats.medicine, _stats.heal_dc, _stats.heal])
	if _stats.parley:
		_detail(features, "Forhandling", "Diplomati %+d ved møte med vakter og plyndrere" % _stats.diplomacy)
	if not _stats.spells.is_empty():
		_rule(features)
		_heading(features, "Formler · grad %d" % _stats.rune_rank, 20)
		if not _stats.school.is_empty():
			var school: Dictionary = Options.Schools.ALL[_stats.school]
			_detail(features,school.title,school.effect)
		for id: String in _stats.spells:
			var rune: Dictionary = Options.SPELLS[id]
			var label: String = rune.title + " · " + Options.Schools.ALL[rune.school].title
			if _stats.spell_ranks.has(id):
				label += " · Biklasse · grad %d" % _stats.spell_ranks[id]
			_detail(features, label, rune.effect)
	_heading(talents, "Talenter")
	var learned := false
	for slot: Array in Options.slots_for(person):
		if slot[2] in Options.TRAINING_KINDS:
			continue
		var id: String = _stats.growth.get(slot[0], "")
		if id.is_empty():
			continue
		learned = true
		var talent: Dictionary = Options.TALENTS[id]
		_detail(talents, talent.title, "Nivå %d · %s\n%s" % [slot[1], Options.KIND_LABELS[talent.kind], talent.effect])
	if not learned:
		_wrapped(talents, "Ingen valgte talenter ennå.", 13, MUTED)


func _progression(person: Dictionary) -> void:
	var top := _stack(_panel(_page, RECESSED), 8)
	_heading(top, "%s · Progresjon" % Characters.CLASSES[person.build].title)
	_timeline = GridContainer.new()
	_timeline.add_theme_constant_override("h_separation", 6)
	_timeline.add_theme_constant_override("v_separation", 6)
	top.add_child(_timeline)

	var state := Characters.advancement(person, Options.LAST_LEVEL)
	var slots := Options.slots_for(person)
	var missing := Characters.pending_by_level(person, _level)
	for level in range(1, Expedition.MAX_LEVEL + 1):
		_level_marker(person, slots, level, missing.has(level))
	var legend := _row(top, 14)
	for category: String in PROGRESS_COLORS:
		var entry := _row(legend, 5)
		_progress_mark(entry, category, false)
		_label(entry, category, 12, MUTED)
	var current := _label(legend, "Gruppa er på nivå %d" % _level, 12, MUTED)
	current.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	current.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_summary_columns = _columns(_page)
	var automatic := _stack(_panel(_summary_columns, RECESSED), 8)
	var choices := _stack(_panel(_summary_columns, RECESSED), 8)
	var selection := _progress_level
	_heading(automatic, "Nivå %d" % selection)
	_label(automatic, _level_state(selection, missing.has(selection)), 13, GOLD)
	_rule(automatic)
	var specialty := Options.Mastery.progress(person.get("path",""), selection)
	if not specialty.is_empty() and not state.choices.has("style_%d" % selection):
		_wrapped(automatic, specialty, 14, GOLD)
	var ranks := Characters.proficiencies(person.build, selection)
	var previous := Characters.proficiencies(person.build, selection - 1) if selection > 1 else {}
	var areas := {"weapon": "Våpen", "armor": "Rustning", "fortitude": "Standhaftighet",
		"reflex": "Refleks", "will": "Vilje", "spell": "Runeangrep"}
	for key: String in areas:
		if ranks[key] > int(previous.get(key, 0)):
			_fact(automatic, areas[key], Options.RANK_NAMES[ranks[key]])
	if person.build in Characters.Frontier.CASTERS and (selection == 1 or Options.rune_rank(selection) > Options.rune_rank(selection - 1)):
		_fact(automatic, "Runegrad", str(Options.rune_rank(selection)))
	_fact(automatic, "HP fra klassen per nivå", "%+d" % Characters.CLASSES[person.build].hp)
	if selection > 1:
		_wrapped(automatic, "CON legges til helseøkningen. Trente kast øker med nivået.", 13, MUTED)

	_heading(choices, "Byggevalg")
	var has_choices := false
	for slot: Array in slots:
		if slot[1] != selection or not Options.active_slot(slot, state):
			continue
		has_choices = true
		var id: String = state.choices.get(slot[0], "")
		var choice_label := "Låst" if selection > _level else "Åpent valg"
		if not id.is_empty():
			if slot[2] in Options.BOOST_KINDS:
				choice_label = Characters.ATTRIBUTES[id].abbr
			elif slot[2] in ["train", "rank"]:
				choice_label = Characters.SKILLS[id].title
			else:
				choice_label = Options.TALENTS[id].title
			if selection > _level:
				choice_label = "Plan · " + choice_label
		_fact(choices, Options.KIND_LABELS[slot[2]], choice_label)
	if not has_choices:
		_wrapped(choices, "Ingen valg på dette nivået.", 13, MUTED)
	if (not _locked or _planning) and selection <= _level and has_choices:
		_button(choices, "Bygg per nivå").pressed.connect(_request_workshop.bind(CharacterSetup.LEVEL_STEP, selection))


func _level_marker(person: Dictionary, slots: Array, level: int, missing: bool) -> void:
	var kinds := PackedStringArray()
	for slot: Array in slots:
		if slot[1] != level:
			continue
		var kind := "Trening" if slot[2] in Options.TRAINING_KINDS else "Talenter"
		if not kinds.has(kind):
			kinds.append(kind)
	var ranks_changed := level == 1 or Characters.proficiencies(person.build, level) != Characters.proficiencies(person.build, level - 1)
	if ranks_changed or (person.build in Characters.Frontier.CASTERS and level % 2 == 1):
		kinds.append("Klasse")

	var cell := _stack(_timeline, 3)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var button := _button(cell, str(level) + (" +" if missing else ""))
	button.custom_minimum_size = Vector2(35, 37)
	button.tooltip_text = "Nivå %d · %s\n%s" % [level, _level_state(level, missing), ", ".join(kinds)]
	_button_style(button, level == _progress_level, level > _level)
	button.pressed.connect(_pick_progress.bind(level))
	var markers := _row(cell, 3)
	markers.alignment = BoxContainer.ALIGNMENT_CENTER
	for kind in kinds:
		_progress_mark(markers, kind, level > _level)


func _progress_mark(parent: Control, category: String, future: bool) -> void:
	var color: Color = PROGRESS_COLORS[category]
	var marker := ColorRect.new()
	marker.color = color.darkened(.32) if future else color
	marker.custom_minimum_size = Vector2(12, 3)
	marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(marker)


func _level_state(level: int, missing: bool) -> String:
	if level > _level:
		return "Låst"
	if missing:
		return "Ubrukte valg"
	return "Gjeldende nivå" if level == _level else "Opptjent"


func _fit() -> void:
	if is_instance_valid(_page_body):
		_page_body.vertical = size.x < 735
	if is_instance_valid(_summary_columns):
		_summary_columns.vertical = (size.x < 985 and size.x >= 735) or size.x < 630
	if is_instance_valid(_timeline):
		_timeline.columns = 10 if size.x >= 780 else 5


func _weapon(person: Dictionary) -> Dictionary:
	var defaults: Array = Characters.CLASSES[person.build].kits
	return Characters.KITS.get(person.get("kit"), Characters.KITS[defaults[0]])


func _damage_text() -> String:
	if _stats.damage_bonus == 0:
		return "1d%d" % _stats.damage_die
	return "1d%d%+d" % [_stats.damage_die, _stats.damage_bonus]


func _skill_formula(skill: String, grade: int) -> String:
	var skill_info: Dictionary = Characters.SKILLS[skill]
	var attribute: int = _stats.attributes[skill_info.attribute]
	var bonus := Rules.proficiency(_level, grade)
	return "%s\n%s %+d · %s %+d · Andre bonuser %+d\n%s" % [
		skill_info.title, Characters.ATTRIBUTES[skill_info.attribute].abbr, attribute, Options.RANK_NAMES[grade],
		bonus, _stats[skill] - attribute - bonus, skill_info.effect]


func _save_formula(save: String) -> String:
	var key: String = SAVES[save][1]
	var grade: int = _stats.proficiency[save]
	var bonus := Rules.proficiency(_level, grade)
	var attribute: int = _stats.attributes[key]
	return "%s %+d · %s %+d · Andre bonuser %+d" % [
		Characters.ATTRIBUTES[key].abbr, attribute, Options.RANK_NAMES[grade], bonus, _stats[save] - attribute - bonus]


func _columns(parent: Control) -> BoxContainer:
	var columns := BoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	parent.add_child(columns)
	return columns


func _fact(parent: Control, title: String, value: String, tint := MINT) -> HBoxContainer:
	var row := _row(parent, 9)
	var name := _label(row, title, 13, INK)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var datum := _label(row, value, 13, tint)
	datum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	datum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var width := datum.get_theme_font("font").get_string_size(tr(value), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	datum.custom_minimum_size.x = clampf(width + 1, 30.0, 162.0)
	return row


func _skill_line(parent: Control, title: String, grade: String, value: String, attribute: String,
		header: bool, help := "") -> void:
	var row := _row(parent, 6)
	var name := _label(row, title, 12 if header else 14, MUTED if header else INK)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var key := _label(row, attribute, 11, GOLD)
	key.custom_minimum_size.x = 29
	var rank := _label(row, grade, 12, MUTED)
	rank.custom_minimum_size.x = 77
	var total := _label(row, value, 12 if header else 14, MUTED if header else MINT)
	total.custom_minimum_size.x = 39
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.tooltip_text = help


func _bonus_remainder(parent: Control, value: int) -> void:
	if value:
		_fact(parent, "Utstyr og andre bonuser", "%+d" % value)


func _detail(parent: Control, title: String, description: String) -> void:
	var block := _stack(parent, 3)
	_label(block, title, 14, GOLD)
	_wrapped(block, description, 13, MUTED)


func _wrapped(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var line := _label(parent, value, font_size, color)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return line


func _heading(parent: Control, value: String, font_size := 24, color := GOLD) -> Label:
	var line := _label(parent, value, font_size, color)
	line.add_theme_font_override("font", DISPLAY_FONT)
	return line


func _label(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var line := Label.new()
	line.text = value
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", color)
	parent.add_child(line)
	return line


func _meter(parent: Control, fill: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.custom_minimum_size.y = 6
	meter.show_percentage = false
	meter.add_theme_stylebox_override("background", _style(BASE, BASE, 1))
	meter.add_theme_stylebox_override("fill", _style(fill, fill, 1))
	parent.add_child(meter)
	return meter


func _button(parent: Control, title: String) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 37
	button.add_theme_font_size_override("font_size", 14)
	_button_style(button)
	parent.add_child(button)
	return button


func _button_style(button: Button, selected := false, future := false) -> void:
	var fill := Color("#1b4248") if selected else RECESSED
	var outline := GOLD if selected else BORDER
	button.add_theme_stylebox_override("normal", _style(fill, outline, 8))
	button.add_theme_stylebox_override("hover", _style(fill.lightened(.08), GOLD, 8))
	button.add_theme_stylebox_override("pressed", _style(fill, GOLD, 8))
	button.add_theme_color_override("font_color", GOLD if selected else (MUTED if future else INK))


func _panel(parent: Control, fill: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(fill, BORDER, 15))
	parent.add_child(panel)
	return panel


func _row(parent: Control, spacing: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", spacing)
	parent.add_child(row)
	return row


func _stack(parent: Control, spacing: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", spacing)
	parent.add_child(column)
	return column


func _rule(parent: Control) -> void:
	var divider := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = BORDER
	divider.add_theme_stylebox_override("separator", line)
	parent.add_child(divider)


func _style(fill: Color, stroke: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style


func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not _party.is_empty():
		_refresh.call_deferred()
