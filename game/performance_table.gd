extends GridContainer

const Art = preload("res://game/hud_art.gd")
const FIELDS := {"win_rate":"Seiersandel", "duration":"Sekunder per forsøk", "xp":"XP per time",
	"gold":"Gull per time", "items":"Magiske funn per time", "bosses":"Bosser per time"}


func _init(current: Dictionary, previous := {}, heading := "Denne serien", baseline := "Forrige serie") -> void:
	columns = 2 if previous.is_empty() else 4
	add_theme_constant_override("h_separation", 24)
	add_theme_constant_override("v_separation", 5)
	_cell("Utbytte", Art.INK, true)
	_cell(heading, Art.INK)
	if not previous.is_empty():
		_cell(baseline, Art.MUTED)
		_cell("Endring", Art.MUTED)
	for key: String in FIELDS:
		_cell(FIELDS[key], Art.MUTED, true)
		var value: float = current[key]
		var suffix := " %" if key == "win_rate" else ""
		_cell("%.1f" % value + suffix if value >= 0 else "—", Art.TEXT)
		if previous.is_empty():
			continue
		var old: float = previous[key]
		_cell("%.1f" % old + suffix if old >= 0 else "—", Art.MUTED)
		if value < 0 or old < 0:
			_cell("—", Art.MUTED)
			continue
		var delta := snappedf(value - old, 0.1)
		var better := delta < 0 if key == "duration" else delta > 0
		_cell("%+.1f" % delta + (" pp" if key == "win_rate" else ""),
			Art.MUTED if is_zero_approx(delta) else (Art.JADE if better else Art.ALERT))


func _cell(caption: String, tint: Color, leading := false) -> void:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if leading else HORIZONTAL_ALIGNMENT_RIGHT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", 15)
	add_child(label)
