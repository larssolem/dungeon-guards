extends HBoxContainer

const Art = preload("res://game/hud_art.gd")

var _ward: PanelContainer
var _opening: PanelContainer
var _shaken: PanelContainer
var _compact: bool


func _init(compact := false) -> void:
	_compact = compact
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 3)
	_ward = _badge("shield", Color("#92d5ff"))
	_opening = _badge("fight", Art.JADE)
	_shaken = _badge("foe", Art.ALERT)
	hide()


func _badge(symbol: String, tint: Color) -> PanelContainer:
	var badge := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Art.WELL.lerp(tint, .12)
	style.border_color = Art.WELL.lerp(tint, .55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(1)
	style.content_margin_left = 4
	style.content_margin_right = 4
	badge.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 2)
	line.add_child(Art.glyph(symbol, 14 if _compact else 16, tint))
	if not _compact:
		var value := Label.new()
		value.name = "Amount"
		value.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		value.add_theme_font_size_override("font_size", 12)
		value.add_theme_color_override("font_color", tint)
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(value)
	badge.add_child(line)
	add_child(badge)
	return badge


func _display(badge: PanelContainer, active: bool, amount: String, hint: String) -> void:
	badge.visible = active
	if not active:
		return
	badge.tooltip_text = hint
	if not _compact:
		badge.get_node("Line/Amount").text = amount


func show_for(member: int, effects: Dictionary) -> void:
	var ward: int = effects.get("ward", 0)
	var opening: int = effects.get("opening", 0)
	_display(_ward, ward > 0 and member == effects.get("front", -1), "+%d" % ward,
		"Vern · +%d forsvar mot neste angrep" % ward)
	_display(_opening, opening > 0, "×%d" % opening,
		"Åpning · +2 på gruppas neste angrepskast" if opening == 1 else "Åpning · +2 på gruppas neste %d angrepskast" % opening)
	_display(_shaken, member == effects.get("shaken", -1), "−1", "Rystet · −1 på neste angrepskast")
	visible = _ward.visible or _opening.visible or _shaken.visible
