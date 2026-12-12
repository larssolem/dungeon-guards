extends Node

signal camp_requested

const Frontier = preload("res://game/frontier.gd")

const Art = preload("res://game/hud_art.gd")
const SCORES := {"deep":"Under fjellet", "wild":"Mellom løv", "keep":"Den siste vakt",
	"hearth":"Ved ildstedet", "mist":"Over myra", "forge":"Essens puls", "siege":"Den siste prøven"}
const SETTINGS := {"crystal":"deep", "chalk":"deep", "basalt":"forge", "marsh":"mist", "raven":"mist",
	"pine":"wild", "autumn":"wild", "inn":"hearth", "mill":"hearth", "tower":"keep"}
var _track: Label
const SOUNDS := ["critical","block","immune","fall","revive","click","level","wind","embers","arrow", "bolt", "cast", "combo", "fire", "frost", "guard", "heal",
	"loot", "rest", "strike", "swing", "victory", "ward"]

var _ambient := AudioStreamPlayer.new()
var _music := {}
var _cues := {}
var _selected := ""
var _resting := false
var _settings := ConfigFile.new()
var _path := ""
var _voices: Array[AudioStreamPlayer] = []
var _voice := 0
var _last := ""
var _dialog: PopupPanel
var _levels := {"master":.8, "music":.45, "effects":.58}
var _enabled := {"master":true, "music":true, "effects":true}
var _fades := {}
var _buttons: Array[Button] = []


func configure(path: String) -> void:
	_path = path + ".audio"
	_settings.load(_path)
	for key in _levels:
		_levels[key] = clampf(_settings.get_value("mix", key, _levels[key]), 0, 1)
		_enabled[key] = _settings.get_value("enabled", key, true)
	for key in SCORES:
		var player := AudioStreamPlayer.new()
		var stream := load("res://art/audio/%s.ogg" % key) as AudioStreamOggVorbis
		stream.loop = true
		player.stream = stream
		player.volume_linear = 0
		add_child(player)
		_music[key] = player
		_fades[key] = 0.0
	for key in SOUNDS:
		_cues[key] = load("res://art/audio/%s.wav" % key)
	add_child(_ambient)
	for i in range(6):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


static func score_for(site: Dictionary, region: Dictionary, dungeon_id: String, room: String, boss: bool, resting: bool) -> String:
	if resting:
		return "hearth"
	if room == "hall" and boss:
		return "siege"
	if not dungeon_id.is_empty():
		return dungeon_id
	var number: int = site.get("number",0)
	if number >= 21 and number <= 30:
		return "mist"
	if number >= 71 and number <= 80:
		return "forge"
	return region.get("theme", SETTINGS.get(site.get("theme",""), "deep"))


func select(area: String, resting: bool) -> void:
	if area == _selected and resting == _resting:
		return
	_resting = resting
	var bed: AudioStreamWAV = _cues["embers" if resting or area == "hearth" else "wind"]
	if _ambient.stream != bed:
		bed.loop_mode = AudioStreamWAV.LOOP_FORWARD
		bed.loop_end = roundi(bed.get_length()*bed.mix_rate)
		_ambient.volume_linear = gain("effects") * .052
		_ambient.stream = bed
		if DisplayServer.get_name() != "headless":
			_ambient.play()
	set_process(true)
	if area == _selected:
		return
	_selected = area
	if _track:
		_track.text = SCORES[area]
	var player: AudioStreamPlayer = _music[area]
	if gain("music") > 0 and not player.playing and DisplayServer.get_name() != "headless":
		player.play()


func _process(delta: float) -> void:
	_ambient.volume_linear = gain("effects") * .052
	var fading := false
	for key in _music:
		var player: AudioStreamPlayer = _music[key]
		player.stream_paused = gain("music") <= 0
		if player.stream_paused:
			continue
		if not player.playing and key == _selected and DisplayServer.get_name() != "headless":
			player.play()
		if not player.playing:
			continue
		var goal := (.42 if _resting else .82) if key == _selected else 0.0
		_fades[key] = move_toward(_fades[key], goal, delta * .62)
		fading = fading or _fades[key] != goal
		player.volume_linear = _fades[key] * gain("music")
		if key != _selected and _fades[key] <= 0:
			player.stop()
	set_process(fading)


func play(id: String, pitch := 1.0) -> void:
	if gain("effects") <= 0 or DisplayServer.get_name() == "headless":
		return
	var voice := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	voice.stream = _cues[id]
	voice.pitch_scale = pitch
	voice.volume_linear = gain("effects") * .47
	voice.play()


# Sound follows the displayed timeline only. No replay on refresh or offline catch-up.
func event(run: Dictionary, index: int, age: float, build: String) -> void:
	build = Frontier.presentation(build)
	var key := "%s/%d" % [run.started_at, index]
	if key == _last:
		return
	_last = key
	if age < 0 or age > .32:
		return
	var current: Dictionary = run.events[index]
	var prior: Array = run.events[index-1].get("party_hp",[]) if index else []
	var accent := accent_for(current,prior)
	if accent != "":
		play(accent)
	var cue: String = current.get("cue", "")
	var rune: String = current.get("rune", "")
	var pitch := .96 + .035 * (index % 4)
	if run.get("rest", false):
		play("rest")
	elif current.has("bonus") or current.get("bonus_gold",0) > 0:
		play("loot")
	elif cue in ["hero_attack", "enemy_attack"]:
		var sound := "arrow" if build == "ranger" and cue == "hero_attack" else "swing"
		if cue == "hero_attack" and build in ["skald","alchemist","runecaster"]:
			sound = "bolt" if build == "alchemist" else "cast"
		if current.get("enemy_skill") == "curse":
			sound = "cast"
		match rune:
			"arc_flash", "iron_echo": sound = "bolt"
			"blizzard", "rime_knot", "frostbind", "ice_lens", "whiteout": sound = "frost"
			"brand", "sparkneedle": sound = "fire"
			_:
				if not rune.is_empty():
					sound = "cast"
		play(sound, pitch)
		if current.get("damage", 0) > 0:
			var impact := "combo" if current.has("combo") else "strike"
			get_tree().create_timer(.34 - age).timeout.connect(_impact.bind(key, impact, pitch))
	elif cue == "treatment":
		play("heal")
	elif cue in ["cover", "rune_ward"]:
		play("ward" if cue == "rune_ward" else "guard")
	elif cue == "hazard":
		play("strike" if current.get("damage", 0) else "guard")
	elif cue == "open":
		play("guard", 1.25)


static func accent_for(event: Dictionary, prior: Array) -> String:
	var hp: Array = event.get("party_hp",[])
	for i in mini(hp.size(),prior.size()):
		if prior[i] > 0 and hp[i] <= 0:
			return "fall"
		if prior[i] <= 0 and hp[i] > 0:
			return "revive"
	if event.get("immune",false):
		return "immune"
	if event.get("blocked",0) > 0:
		return "block"
	return "critical" if event.get("critical",false) else ""


func _impact(key: String, sound: String, pitch: float) -> void:
	if key == _last:
		play(sound, pitch)


func gain(channel: String) -> float:
	if not _enabled.master or not _enabled[channel]:
		return 0
	return _levels.master * _levels[channel]


func add_controls(picker: Control) -> void:
	var bar := picker.get_parent()
	var button := Button.new()
	button.name = "Settings"
	button.custom_minimum_size = Vector2(40,36)
	button.tooltip_text = "Innstillinger (F10)"
	button.accessibility_name = "Lydinnstillinger"
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_show_mixer)
	bar.add_child(button)
	bar.move_child(button, picker.get_index())
	_buttons.append(button)
	button.tree_exiting.connect(func() -> void: _buttons.erase(button))
	_update_buttons()


func _update_buttons() -> void:
	var muted := gain("music") + gain("effects") == 0
	for button in _buttons:
		button.icon = Art.icon("muted" if muted else "settings", 20, Art.ALERT if muted else Art.INK)


func _input(event_input: InputEvent) -> void:
	if event_input is InputEventMouseButton and event_input.pressed and event_input.button_index == MOUSE_BUTTON_LEFT:
		var hovered := get_viewport().gui_get_hovered_control()
		if hovered is BaseButton and not hovered.disabled:
			play("click")
	if event_input is InputEventKey and event_input.keycode == KEY_F10 and event_input.pressed and not event_input.echo:
		get_viewport().set_input_as_handled()
		_show_mixer()


func _show_mixer() -> void:
	if not is_instance_valid(_dialog):
		_build_mixer()
	_dialog.popup_centered()


func _build_mixer() -> void:
	_dialog = PopupPanel.new()
	_dialog.theme = get_parent().theme
	add_child(_dialog)
	var style := StyleBoxFlat.new()
	style.bg_color = Art.SURFACE
	style.set_content_margin_all(24)
	style.border_color = Art.QUIET
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	_dialog.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 392
	box.add_theme_constant_override("separation", 10)
	_dialog.add_child(box)
	var heading := HBoxContainer.new()
	heading.add_child(Art.glyph("sound", 27))
	var title := Label.new()
	title.text = "Lydinnstillinger"
	title.add_theme_color_override("font_color", Art.INK)
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_font_override("font", Art.DISPLAY)
	heading.add_child(title)
	box.add_child(heading)
	_track = Label.new()
	_track.text = SCORES.get(_selected, "")
	_track.add_theme_color_override("font_color", Art.MUTED)
	box.add_child(_track)
	box.add_child(Art.new("rule"))
	_slider(box, "Hovedlyd", "master")
	_slider(box, "Musikk", "music")
	_slider(box, "Lydeffekter", "effects")
	box.add_child(Art.new("rule"))
	var actions := HBoxContainer.new()
	box.add_child(actions)
	var preview := Button.new()
	preview.text = "Prøv lyd"
	preview.pressed.connect(play.bind("loot"))
	actions.add_child(preview)
	var camp := Button.new()
	camp.text = "Leir"
	camp.pressed.connect(func():
		_dialog.hide()
		camp_requested.emit())
	actions.add_child(camp)
	actions.add_spacer(false)
	var close := Button.new()
	close.text = "Lukk"
	close.icon = Art.icon("back")
	close.pressed.connect(_dialog.hide)
	actions.add_child(close)
	_dialog.window_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and e.keycode == KEY_F10 and e.pressed and not e.echo:
			_dialog.hide())


func _slider(box: VBoxContainer, title: String, key: String) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var amount := Label.new()
	amount.text = "%d %%" % roundi(_levels[key]*100)
	amount.add_theme_color_override("font_color", Art.JADE)
	row.add_child(amount)
	var toggle := CheckButton.new()
	toggle.name = key + "_enabled"
	toggle.accessibility_name = title
	toggle.button_pressed = _enabled[key]
	toggle.text = "På" if toggle.button_pressed else "Av"
	row.add_child(toggle)
	var slider := HSlider.new()
	slider.name = key
	slider.accessibility_name = title
	slider.custom_minimum_size.y = 26
	slider.value = roundi(_levels[key]*100)
	slider.editable = _enabled[key]
	var track := StyleBoxFlat.new()
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	track.bg_color = Art.WELL
	slider.add_theme_stylebox_override("slider",track)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = Art.JADE
	slider.add_theme_stylebox_override("grabber_area",fill)
	slider.add_theme_stylebox_override("grabber_area_highlight",fill)
	box.add_child(slider)
	toggle.toggled.connect(func(on: bool) -> void:
		_enabled[key] = on
		toggle.text = "På" if on else "Av"
		slider.editable = on
		_apply())
	var dragging := [false]
	slider.drag_started.connect(func(): dragging[0] = true)
	slider.drag_ended.connect(func(changed):
		dragging[0] = false
		if changed: _save_mix())
	slider.value_changed.connect(func(value: float) -> void:
		amount.text = "%d %%" % int(value)
		_levels[key] = value / 100
		_apply(not dragging[0]))


func _apply(persist := true) -> void:
	for voice in _voices:
		voice.volume_linear = gain("effects") * .47
	_process(0)
	_update_buttons()
	if persist:
		_save_mix()


func _save_mix() -> void:
	for key in _levels:
		_settings.set_value("mix", key, _levels[key])
		_settings.set_value("enabled", key, _enabled[key])
	if _settings.save(_path) != OK:
		push_warning("Could not save audio settings.")
