extends CanvasLayer

const Art = preload("res://game/hud_art.gd")

var summary := {}
var shown := 0
var _row: HBoxContainer
var _tween: Tween


# Each advance can settle up to 32 stages. Accumulate only committed batches
# and emit one ribbon at the live edge instead of replaying offline events.
func committed(batch: Dictionary, remaining: bool) -> void:
	if summary.is_empty():
		summary = {"level":batch.level,"stages":0,"routes":0,"finds":0,"missions":0,"steps":0}
	for key in ["stages","routes","finds","missions","steps"]:
		summary[key] += batch.get(key,0)
	summary.end = batch.end
	if remaining:
		return
	var result := summary
	summary = {}
	var signals_to_show := entries(result)
	if signals_to_show.is_empty():
		return
	shown += 1
	if _tween:
		_tween.kill()
	if is_instance_valid(_row):
		_row.queue_free()
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation",6)
	add_child(_row)
	_row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_row.position.y = 65
	for entry in signals_to_show:
		_badge(entry)
	_row.modulate.a = 0
	_tween = create_tween()
	_tween.tween_property(_row,"modulate:a",1.,.22)
	_tween.parallel().tween_property(_row,"position:y",78.,.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(3.2)
	_tween.tween_property(_row,"modulate:a",0.,.45)
	_tween.tween_callback(_row.queue_free)


static func entries(result: Dictionary) -> Array:
	var items := []
	if result.steps > 1:
		items.append(["clock","Fremdrift hentet","",Art.MUTED])
	if result.routes:
		items.append(["victory","Rute fullført","× %d" % result.routes,Art.INK])
	elif result.stages:
		items.append(["flag","Etappe vunnet","× %d" % result.stages,Art.INK])
	elif result.missions:
		items.append(["victory","Oppdrag vunnet","",Art.INK])
	if result.end > result.level:
		items.append(["star","Nivåøkning","%d → %d" % [result.level,result.end],Art.JADE])
	if result.finds:
		items.append(["chest","Nye funn","× %d" % result.finds,Color("#b8b8ff")])
	return items


func _badge(entry: Array) -> void:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#09121cf5")
	style.border_color = entry[3]
	style.border_width_bottom = 2
	style.set_corner_radius_all(6)
	style.content_margin_left = 13
	style.content_margin_right = 13
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel",style)
	var content := HBoxContainer.new()
	_row.add_child(panel)
	panel.add_child(content)
	content.add_theme_constant_override("separation",8)
	content.add_child(Art.glyph(entry[0],24,entry[3]))
	for text: String in [entry[1],entry[2]]:
		if text.is_empty():
			continue
		var label := Label.new()
		label.add_theme_color_override("font_color",entry[3])
		label.text = text
		content.add_child(label)
	for control: Control in [panel,content] + content.get_children():
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
