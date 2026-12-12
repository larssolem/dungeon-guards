extends Control

# Small line illustrations are rasterized once per size, including in web builds.
const BASE := Color("#09121c")
const SURFACE := Color("#142332")
const WELL := Color("#0d1925")
const EDGE := Color("#32475a")
const TEXT := Color("#f4eddd")
const MUTED := Color("#aabed0")
const JADE := Color("#71dbbc")
const ALERT := Color("#ff907b")
const INK := Color("#f0c37c")
const DISPLAY = preload("res://art/ui/NotoSerifDisplay-Medium.ttf")
const QUIET := Color("#756244")
const GLYPHS := {
	"settings": '<path d="M3 6h6m4 0h8M3 12h11m4 0h3M3 18h3m4 0h11"/><circle cx="11" cy="6" r="2"/><circle cx="16" cy="12" r="2"/><circle cx="8" cy="18" r="2"/>',
	"muted": '<path d="M3 9h4l6-5v16l-6-5H3zM16 9l6 6M16 15l6-6"/>',
	"sound": '<path d="M3 9h4l6-5v16l-6-5H3zM16 8q4 4 0 8M19 5q7 7 0 14"/>',
	"crest": '<path d="M12 1 22 6 20 16 12 23 4 16 2 6Z" fill="#284b40"/><path d="M4 15 10 6 16 15M13 10 15 7 20 15M8 13l2-2 2 2M9 17h6M12 17v3"/><path d="M8 5l4-2 4 2"/>',
	"book": '<path d="M3 4q5-2 9 1 4-3 9-1v15q-5-2-9 1-4-3-9-1ZM12 5v15M6 8l3 .5M6 12l3 .5M15 9l3-.5M15 13l3-.5"/>',
	"shop": '<path d="M3 10 5 4h14l2 6q-1 5-6 2-3 3-6 0-5 3-6-2ZM5 14v6h14v-6M9 11l1-7M15 11l-1-7M10 20v-4h4v4"/>',
	"party": '<circle cx="10" cy="8" r="4"/><path d="M2 20q0-6 8-6t8 6M16 5q6 3 1 7M18 14q4 1 4 6"/>',
	"forge": '<path d="m3 20 10-11m-8 13L15 12M8 6l4-4 10 10-4 4zM2 4h3M4 2v3M17 20h4M19 18v4"/>',
	"coin": '<ellipse cx="10" cy="7" rx="8" ry="3"/><path d="M2 7v8q0 3 8 3M2 11q0 3 8 3M18 7v3"/><circle cx="16" cy="16" r="5" fill="#604324"/><path d="M16 14v4"/>',
	"info": '<circle cx="12" cy="12" r="9"/><path d="M12 11v6m-1-6h1m-1 6h2M12 7v.5"/>',
	"star": '<path d="m12 2 2.3 7.7L22 12l-7.7 2.3L12 22l-2.3-7.7L2 12l7.7-2.3Z" fill="#785727"/>',
	"camp": '<path d="m4 20 11-18M20 20 9 2M2 20h20M9 20l3-6 3 6"/>',
	"compass": '<circle cx="12" cy="12" r="9"/><path d="m16 6-2 8-7 4 3-8ZM10 10l4 4M12 1v2M12 21v2M1 12h2M21 12h2"/>',
	"flag": '<path d="M5 22V3c5-4 9 5 15 0v10c-6 5-10-4-15 0"/>',
	"heart": '<path d="M12 20C-8 8 7-1 12 7c5-8 20 1 0 13Z" fill="currentColor"/>',
	"clock": '<circle cx="12" cy="12" r="9"/><path d="M12 6v6l4 2"/>',
	"victory": '<path d="M6 3h12q0 12-6 12T6 3ZM6 5H2q0 7 6 7M18 5h4q0 7-6 7M12 15v5M8 21h8"/>',
	"foe": '<path d="M7 16Q3 15 3 10a9 8 0 1 1 18 0q0 5-4 6v4H7ZM10 17v3M14 17v3"/><circle cx="8" cy="11" r="1.6"/><circle cx="16" cy="11" r="1.6"/>',
	"back": '<path d="M10 5 3 12l7 7M4 12h11q5 0 6 6"/>',
	"chest": '<path d="M2 10q0-6 4-6h12q4 0 4 6v9H2ZM2 11h8m4 0h8M6 5v14M18 5v14M10 10h4v4h-4Z"/>',
	"pin": '<path d="M12 22Q4 13 4 9a8 8 0 0 1 16 0q0 4-8 13Z"/><circle cx="12" cy="9" r="3"/>',
	"fight": '<path d="M3 3l4 1 12 13-2 2L4 7ZM15 20l5-5M18 18l3 3M3 21l6-6M4 15l5 5M14 8l4-4 3-1-1 4-4 4"/>',
	"boot": '<path d="M6 3h10v6l2 4 4 3v4H3v-7l3-3ZM4 16h17M12 8h4M12 11h4"/>',
	"shield": '<path d="m12 2 9 4q0 12-9 16Q3 18 3 6ZM12 6v12M7 10h10"/>',
	"ring": '<circle cx="12" cy="14" r="7"/><path d="m8 5 4-4 4 4-4 5Z"/>',
	"amulet": '<path d="M3 2q1 8 9 10 8-2 9-10M12 11l5 6-5 5-5-5Z"/>',
}
static var _icons := {}

var kind := ""
var count := 0
var stage := 0


static func icon(id: String, pixels := 20, tint := INK) -> Texture2D:
	var key := "%s%d%s" % [id,pixels,tint.to_html()]
	if not _icons.has(key):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#%s" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">%s</svg>' % [
			tint.to_html(false),String(GLYPHS[id]).replace("currentColor","#" + tint.to_html(false))]
		var source := Image.new()
		source.load_svg_from_string(svg,pixels / 12.0)
		source.resize(pixels,pixels,Image.INTERPOLATE_LANCZOS)
		_icons[key] = ImageTexture.create_from_image(source)
	return _icons[key]


static func glyph(id: String, pixels := 20, tint := INK) -> TextureRect:
	var mark := TextureRect.new()
	mark.texture = icon(id,pixels,tint)
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mark


func _init(mode: String) -> void:
	kind = mode
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind == "rule":
		custom_minimum_size.y = 7
	elif kind == "route":
		custom_minimum_size = Vector2(164,28)
	elif kind == "divider":
		custom_minimum_size.x = 9


static func backdrop(parent: Control) -> void:
	var rect := TextureRect.new()
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.22, -.22)
	texture.fill_to = Vector2(.75, .74)
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([Color("#1c3744"),BASE])
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(rect)


func _diamond(p: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2.UP * radius, p + Vector2.RIGHT * radius,
		p + Vector2.DOWN * radius,p + Vector2.LEFT * radius]),color)


func _draw() -> void:
	var mid := size * .5
	match kind:
		"rule":
			draw_line(Vector2(0,mid.y),Vector2(size.x,mid.y),QUIET)
			for i in [-1,0,1]:
				_diamond(mid + Vector2.RIGHT * i * 10,4 if i == 0 else 2,INK)
		"divider":
			draw_line(Vector2(mid.x,5),Vector2(mid.x,size.y - 5),Color("#395067"))
		"corners":
			for x in [0,1]:
				for y in [0,1]:
					var p := Vector2(size.x * x,size.y * y)
					var a := Vector2(1 - 2 * x,0)
					var b := Vector2(0,1 - 2 * y)
					draw_polyline(PackedVector2Array([p+a*29,p,p+b*29]),INK,2,true)
					draw_line(p+a*15,p+b*15,INK,1.5,true)
					_diamond(p + (a+b)*5,2.5,INK)
		"route":
			if count < 2:
				return
			var step := (size.x - 16) / (count - 1)
			for i in range(count):
				var p := Vector2(8 + step * i,mid.y)
				if i > 0:
					draw_line(p-Vector2.RIGHT*step,p,INK if i <= stage else QUIET,1.4,true)
				_diamond(p,7.0 if i == stage else 4.5,INK if i <= stage else Color("#607992"))
				if i >= stage:
					_diamond(p,4.5 if i == stage else 2.7,Color("#142332"))
				if i == stage:
					_diamond(p,2.5,Color("#ffdf94"))


static func health_color(current: int, maximum: int) -> Color:
	return JADE if current > maximum * .5 else (INK if current > maximum * .25 else ALERT)


static func tab(button: Button, selected: bool) -> void:
	button.add_theme_color_override("font_color", INK if selected else MUTED)
	button.add_theme_constant_override("h_separation", 8)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#233c50") if state != "normal" else (SURFACE.lightened(.055) if selected else WELL)
		style.border_color = INK if selected or state != "normal" else EDGE
		style.border_width_bottom = 2
		style.set_content_margin_all(7)
		button.add_theme_stylebox_override(state, style)
