extends MeshInstance3D

# Inlay at the approach to each fork. The centre identifies the region, the
# outer cuts count the stage or mission, the inner studs count the chapter.
const BRASS := Color("#bf904b")
const RIM := Color("#513b2a")
const INK := Color("#162429")
var _surface := SurfaceTool.new()


func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_surface.set_color(color)
	_surface.set_normal(Vector3.UP)
	for point in [a,b,c]:
		_surface.add_vertex(point)


func _stroke(a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var side := (a-b).normalized().cross(Vector3.UP)*width
	_triangle(a+side,b+side,a-side,tint)
	_triangle(a-side,b+side,b-side,tint)


func _ring(radius: float, width: float, tint: Color) -> void:
	for i in 32:
		var a := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/32.)
		var b := Vector3.FORWARD.rotated(Vector3.UP,(i+1)*TAU/32.)
		_triangle(a*radius,b*radius,b*(radius-width),tint)
		_triangle(a*radius,b*(radius-width),a*(radius-width),tint)


func build(region: Dictionary) -> void:
	var mission: int = region.get("chapter_site",-1)
	var number: int = region.stage+1 if mission < 0 else posmod(mission-1,10)+1
	var accent := Color({"deep":"86dbd5","wild":"c1d98b","keep":"efba69"}[region.theme])
	position = region.rooms.crossing + Vector3(0,.021,-1.22)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ring(.73,.056,RIM)
	_ring(.674,.024,BRASS)
	_ring(.65,.65,INK)
	for i in number:
		var dir := Vector3.FORWARD.rotated(Vector3.UP,(i-(number-1)*.5)*.25)
		_stroke(dir*.49+Vector3.UP*.004,dir*.61+Vector3.UP*.004,.034,BRASS)
	if mission >= 11:
		for i in floori((mission-1)/10.):
			var dir := Vector3.BACK.rotated(Vector3.UP,(i-4.)*.22)
			_stroke(dir*.52+Vector3.UP*.004,dir*.59+Vector3.UP*.004,.032,accent)
	var outline: Array
	match region.theme:
		"wild": outline = [[0,-4],[3,-2],[2,1],[0,3],[-2,1],[-3,-2],[0,-4],[0,4]]
		"keep": outline = [[-3,2],[-4,-2],[-2,0],[0,-3],[2,0],[4,-2],[3,2],[-3,2]]
		_: outline = [[0,4],[-3,-1],[0,-4],[3,-1],[0,4],[0,-4]]
	for i in range(1,outline.size()):
		var a: Array = outline[i-1]
		var b: Array = outline[i]
		_stroke(Vector3(a[0]*.093,.005,a[1]*.093),Vector3(b[0]*.093,.005,b[1]*.093),.027,accent)
	mesh = _surface.commit()
	_surface = null
	var material := StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.roughness = .51
	material.metallic = .26
	material_override = material
