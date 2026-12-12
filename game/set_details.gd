extends AcceptDialog

const Art = preload("res://game/hud_art.gd")
const Loot = preload("res://game/loot.gd")


# The counter always describes one character, never the party's shared inventory.
static func attach(parent: Control, id: String, person: Dictionary, stock: Dictionary) -> void:
	var key := Loot.set_id(id)
	if key.is_empty():
		return
	var count: int = Loot.counts(person).get(key, 0)
	var button := Button.new()
	button.name = "SetInfo"
	button.text = "Settdel"
	if not person.is_empty() and Loot.matches_class(person, id):
		button.text += " · %d/3" % count
	var color := Art.JADE if count >= 2 else Art.INK
	button.icon = Art.icon("info", 16, color)
	button.add_theme_color_override("font_color", color)
	button.add_theme_font_size_override("font_size", 13)
	button.tooltip_text = "Vis deler og settbonuser" + "\n" + Loot.SETS[key].title
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(button)
	button.pressed.connect(func():
		var dialog := new()
		button.add_child(dialog)
		dialog.show_item(id, person, stock))


func show_item(id: String, person: Dictionary, stock: Dictionary) -> void:
	name = "SetDetails"
	title = "Settbonuser"
	ok_button_text = "Lukk"
	exclusive = true
	var style := StyleBoxFlat.new()
	style.bg_color = Art.SURFACE
	style.border_color = Art.EDGE
	style.set_border_width_all(1)
	style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", style)
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
	var key := Loot.set_id(id)
	var entry: Dictionary = Loot.SETS[key]
	var item: Dictionary = Loot.ITEMS[id]
	var counts := Loot.counts(person)
	var count: int = counts.get(key, 0)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 510
	box.add_theme_constant_override("separation", 9)
	add_child(box)
	var tint: Color = Loot.MonsterSets.COLORS[item.grade] if item.has("class_set") else Art.INK
	_line(box, item.title, tint, 19)
	_line(box, item.effect, Art.TEXT)
	box.add_child(Art.new("rule"))
	_line(box, entry.title + "   ·   %d/3" % count, Art.INK, 17)
	if not person.is_empty():
		var character := _line(box, person.get("name", "").strip_edges(), Art.MUTED)
		character.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		character.visible = not character.text.is_empty()
		if not Loot.matches_class(person, id):
			_line(box, "Krever " + Loot.MonsterSets.FAMILIES[item.build][0], Art.ALERT)
	var owned := {}
	for piece: String in stock:
		if stock[piece] > 0 and Loot.ITEMS.has(piece):
			owned[Loot.set_piece(piece)] = true
	for part: String in entry.parts:
		var slot: String = Loot.ITEMS[part].slot
		var worn: String = person.get(slot, "")
		var equipped := Loot.set_piece(worn) == part and Loot.matches_class(person, worn)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var color := Art.JADE if equipped else (Art.TEXT if owned.has(part) else Art.MUTED)
		row.add_child(Art.glyph(Loot.icon(slot), 20, color))
		var caption: String = Loot.SLOTS[slot] if item.has("class_set") else Loot.title(worn if equipped else part)
		var part_name := _line(row, caption, color)
		part_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var status := "✓  Utstyrt" if equipped else ("I beholdningen" if owned.has(part) else "Mangler")
		var state := Label.new()
		state.text = status
		state.add_theme_color_override("font_color", color)
		row.add_child(state)
	box.add_child(Art.new("rule"))
	for threshold: int in [2, 3]:
		var active := count >= threshold
		var effect: String = entry.pair if threshold == 2 else entry.full
		var caption := ("✓  " if active else "○  ") + str(threshold) + " deler"
		_line(box, caption + "   ·   " + effect, Art.JADE if active else Art.MUTED)
	if not person.is_empty() and Loot.can_equip(person, item.slot, id) and person.get(item.slot) != id:
		var preview := person.duplicate()
		preview[item.slot] = id
		var after := Loot.counts(preview)
		if after[key] > count:
			_line(box, "Ved bytte   ·   %d/3 → %d/3" % [count, after[key]], Art.INK)
		var old := Loot.set_id(person.get(item.slot, ""))
		if not old.is_empty() and old != key:
			var before: int = counts.get(old, 0)
			if before >= 2:
				_line(box, Loot.SETS[old].title + "   ·   %d/3 → %d/3" % [before, before-1], Art.ALERT)
	popup_centered()


func _line(parent: Control, value: String, color: Color, pixels := 14) -> Label:
	var line := Label.new()
	line.custom_minimum_size.x = 270 if parent is HBoxContainer else 510
	line.text = value
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_color_override("font_color", color)
	line.add_theme_font_size_override("font_size", pixels)
	parent.add_child(line)
	return line
