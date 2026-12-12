extends Control

const Art = preload("res://game/hud_art.gd")
var _body: VBoxContainer
var sound: Node


func _menu(parent: Control, choices: Dictionary, value: Variant, action: Callable) -> OptionButton:
	var menu := OptionButton.new()
	menu.fit_to_longest_item = false
	menu.custom_minimum_size.x = 150
	menu.size_flags_horizontal = SIZE_EXPAND_FILL
	menu.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for id in choices:
		menu.add_item(choices[id])
	if choices.has(value):
		menu.select(choices.keys().find(value))
	else:
		menu.add_item("Et lagret oppsett mangler.")
		menu.select(menu.item_count-1)
		menu.set_item_disabled(menu.selected,true)
	menu.item_selected.connect(func(index): action.call(choices.keys()[index]))
	parent.add_child(menu)
	return menu


func _number(parent: Control, value: int, low: int, high: int, suffix: String, action: Callable) -> void:
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.value = value
	spin.suffix = suffix
	spin.custom_minimum_size.x = 100
	spin.value_changed.connect(func(n): action.call(int(n)))
	parent.add_child(spin)


func _card() -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Art.SURFACE
	style.set_content_margin_all(14)
	style.set_corner_radius_all(6)
	style.set_border_width_all(1)
	style.border_color = Art.EDGE
	panel.add_theme_stylebox_override("panel", style)
	_body.add_child(panel)
	return _stack(panel)


func _stack(parent: Control) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	parent.add_child(stack)
	return stack


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	return row


func _label(parent: Control, caption: String, pixels := 15, tint := Art.TEXT) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", pixels)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if pixels >= 18:
		label.add_theme_font_override("font", Art.DISPLAY)
	parent.add_child(label)
	return label


func _note(parent: Control, caption: String) -> Label:
	var note := _label(parent, caption, 15, Art.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return note


func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 36
	button.pressed.connect(action)
	parent.add_child(button)
	return button
