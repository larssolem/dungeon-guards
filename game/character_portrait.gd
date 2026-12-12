extends SubViewportContainer

const Frontier = preload("res://game/frontier.gd")

const Models = preload("res://game/models.gd")

const COLORS := {
	"skald":Color("#bd537b"), "alchemist":Color("#32b9b9"),
	"fighter": Color("#457acc"), "warden": Color("#ba7e3c"), "rogue": Color("#309c87"),
	"medic": Color("#8864ae"), "runecaster": Color("#bf5d54"), "ranger": Color("#749746"),
}

var _view: SubViewport
var _model: Node3D
var _build := ""
var _origin := ""



func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	var backdrop := ShaderMaterial.new()
	backdrop.shader = preload("res://game/portrait_background.gdshader")
	material = backdrop
	_view.size = Vector2i(156, 156)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	resized.connect(func() -> void: _view.render_target_update_mode = SubViewport.UPDATE_ONCE)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#101c19")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#c6d8d0")
	world.environment.ambient_light_energy = .49
	_view.add_child(world)
	var camera := Camera3D.new()
	camera.position = Vector3(.02, 1.02, 4)
	camera.rotation_degrees.x = -4.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.91
	camera.current = true
	_view.add_child(camera)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-33, 49, 0)
	key.light_color = Color("#ffe7bd")
	key.light_energy = 1.19
	_view.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(1.2, 1, -.75)
	rim.light_color = Color("#91cab1")
	rim.light_energy = 1.5
	_view.add_child(rim)


func show_build(build: String, origin := "", person := {}) -> void:
	if _build == build and _origin == origin:
		if _model and Models.equip(_model,build,person):
			_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	if _model != null:
		_view.remove_child(_model)
		_model.queue_free()
	_origin = origin
	_model = Models.instance(build, .92, origin, person)
	_model.rotation.y = -.27
	var camera := _view.get_camera_3d()
	if COLORS.has(Models.Characters.Frontier.base(build)):
		var h: float = Models.HEIGHT[Models.ancestry(build,origin)]*.92
		camera.size = h*1.13
		camera.position.y = h*.5 + .28
	else:
		camera.size = 2.114
		camera.position = Vector3(0, 2.24, 4)
		camera.look_at(Vector3(0, .69, 0))
		_model.rotation.y = -.54
	_view.add_child(_model)
	if COLORS.has(Models.Characters.Frontier.base(build)):
		var pose := _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		pose.play("idle")
		pose.advance(0)
		pose.pause()
		# Skinning buffers may still be uploading on the first draw. Cache the settled pose.
		if DisplayServer.get_name() != "headless" and not RenderingServer.frame_post_draw.is_connected(_refresh_pose):
			RenderingServer.frame_post_draw.connect(_refresh_pose, CONNECT_ONE_SHOT)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var tint: Color = COLORS.get(Frontier.presentation(build),Color("#b18c51"))
	if Models.CRESTS.has(build):
		tint = Color(Models.CRESTS[build][0])
	material.set_shader_parameter("accent",tint)
	_build = build


func _refresh_pose() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func compare(angle: float) -> void:
	if _model == null:
		return
	var camera := _view.get_camera_3d()
	camera.size = 2.11
	camera.position = Vector3(0, .925, 4)
	camera.rotation = Vector3.ZERO
	_model.rotation.y = angle
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


# A shared painted atlas keeps the HUD static between character changes.
# Full-length previews and the turntable above use the animated party meshes.
class Bust extends TextureRect:
	var live: SubViewportContainer
	var identity := ""
	const SHEET = preload("res://art/ui/party_portraits.png")
	const GUILD = preload("res://art/ui/guild_portraits.png")
	const COLUMNS := ["rogue","fighter","warden","medic","runecaster","ranger","skald","alchemist"]
	const ROWS := ["woodland","highland","harbor","underfolk","marshfolk"]
	# Painted rows have slightly different heights. Inset to exclude neighbours.
	const EDGES := [0,236,470,704,924,1145]

	func _init() -> void:
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var tile := AtlasTexture.new()
		tile.atlas = SHEET
		tile.filter_clip = true
		texture = tile

	func show_build(build: String, origin := "") -> void:
		if identity == build+"/"+origin:
			return
		identity = build+"/"+origin
		if Models.CRESTS.has(build) or origin.begins_with("kin"):
			if live == null and is_inside_tree():
				live = load("res://game/character_portrait.gd").new()
				add_child(live)
				live.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			if live:
				live.show()
				live.show_build(build,origin)
				var camera: Camera3D = live._view.get_camera_3d()
				camera.size = .83
				camera.position.y = Models.HEIGHT[Models.ancestry(build,origin)]*.92 + .11
		elif live:
			live.hide()
		var x := COLUMNS.find(Models.Characters.Frontier.base(build))
		if x < 0:
			hide()
			return
		var y := ROWS.find(Models.ancestry(build,origin))
		var region := Rect2(x*229,EDGES[y],229,EDGES[y+1]-EDGES[y]).grow(-5)
		var tile := texture as AtlasTexture
		tile.atlas = GUILD if x >= 6 else SHEET
		if x >= 6:
			region = Rect2((x-6)*192,y*192,192,192).grow(-3)
		if tile.region != region:
			tile.region = region
		show()


# Reserve a fixed portrait gutter so long names can still be ellipsized.
static func badge(button: Button, build: String, origin := "") -> void:
	var face := button.get_node_or_null("Badge") as Bust
	if face == null:
		face = Bust.new()
		face.name = "Badge"
		button.add_child(face)
		face.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		face.position += Vector2(7, -21)
		face.size = Vector2(42, 42)
	face.visible = not build.is_empty()
	if not face.visible:
		return
	face.show_build(build,origin)
	for state in ["normal", "pressed", "hover"]:
		var style := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		style.content_margin_left = 57
		button.add_theme_stylebox_override(state, style)
