extends Control

# Use the same live viewport in both layouts. Moving it through the tree would
# detach animated rigs, and hiding its container normally stops rendering it.
var cinema := false
var _page: Control
var _frame: Control
var _world: Node3D
var _screen: TextureRect
var _viewport: SubViewport
var _focus: Control
var _exit: Button
var _bar: HBoxContainer


func configure(page: Control, frame: Control, viewport: SubViewport, world: Node3D) -> void:
	_page = page
	_frame = frame
	_viewport = viewport
	_world = world
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_screen = TextureRect.new()
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.texture = viewport.get_texture()
	add_child(_screen)
	_screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_screen.gui_input.connect(_wheel)
	get_window().size_changed.connect(_resize)
	_screen.hide()
	var strip := HBoxContainer.new()
	_bar = strip
	frame.add_child(strip)
	strip.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT,PRESET_MODE_MINSIZE,10)
	strip.grow_horizontal = GROW_DIRECTION_BEGIN
	strip.grow_vertical = GROW_DIRECTION_BEGIN
	strip.add_theme_constant_override("separation",2)
	_button(strip,"↶","Drei til venstre (Q)",KEY_Q)
	_button(strip,"↷","Drei til høyre (E)",KEY_E)
	_button(strip,"−","Zoom ut (−)",KEY_MINUS)
	_button(strip,"+","Zoom inn (+)",KEY_PLUS)
	_button(strip,"◎","Nullstill kamera (0)",KEY_0)
	_button(strip,"Kino · F8","Avslutt med Esc, F8 eller knappen i hjørnet",KEY_F8)
	_exit = _button(_screen,"Avslutt kino · Esc","Avslutt kino (F8)",KEY_F8)
	_exit.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT,PRESET_MODE_MINSIZE,14)
	_exit.grow_horizontal = GROW_DIRECTION_BEGIN
	frame.gui_input.connect(_wheel)


func _button(parent: Control, caption: String, hint: String, key: Key) -> Button:
	var button := Button.new()
	button.text = caption
	button.tooltip_text = hint
	button.custom_minimum_size = Vector2(34,30)
	button.add_theme_font_size_override("font_size",14)
	button.pressed.connect(command.bind(key))
	parent.add_child(button)
	return button


func _wheel(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		command(KEY_PLUS if event.button_index == MOUSE_BUTTON_WHEEL_UP else KEY_MINUS)
		get_viewport().set_input_as_handled()


func _resize() -> void:
	if cinema:
		_viewport.size = get_window().size


func toggle() -> void:
	cinema = not cinema
	if cinema:
		_focus = get_viewport().gui_get_focus_owner()
		_page.hide()
		_viewport.get_parent().stretch = false
		_screen.show()
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_resize()
	else:
		_screen.hide()
		_page.show()
		_viewport.get_parent().stretch = true
		_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		if is_instance_valid(_focus) and _focus.is_visible_in_tree() and _focus.focus_mode != FOCUS_NONE:
			_focus.grab_focus()


func command(key: Key) -> bool:
	match key:
		KEY_Q: _world.adjust_camera(-1,0)
		KEY_E: _world.adjust_camera(1,0)
		KEY_PLUS,KEY_EQUAL,KEY_KP_ADD: _world.adjust_camera(0,1)
		KEY_MINUS,KEY_KP_SUBTRACT: _world.adjust_camera(0,-1)
		KEY_0,KEY_KP_0: _world.adjust_camera(0,0)
		KEY_F8: toggle()
		KEY_ESCAPE:
			if not cinema:
				return false
			toggle()
		_: return false
	return true
