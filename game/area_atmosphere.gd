extends MultiMeshInstance3D

# Motes, leaves, sparks, rain, glints. One batch for an entire floor.
const AIR = preload("res://game/airborne.gdshader")
const THEMES := {
	"mine":[0,"f3cf97"],"crystal":[4,"7ef6ff"],"chalk":[0,"ebf0e0"],
	"basalt":[2,"ff8752"],"pine":[1,"bfcd72"],"raven":[1,"88759f"],
	"marsh":[3,"8bccc7"],"autumn":[1,"f38932"],"mill":[0,"ffe5b9"],
	"inn":[4,"83c9ef"],"tower":[0,"cedeef"]
}
const FLOORS := {
	"deep":[[0,"eed198"],[3,"94bece"],[2,"ffab62"],[4,"f6fcff"],[4,"53e0fc"],[2,"ff6030"]],
	"wild":[[1,"d3dc77"],[3,"87c6dd"],[0,"fee184"],[1,"978bbb"],[4,"92f4c2"],[1,"d27442"],[4,"c4fb87"]],
	"keep":[[3,"c5d9ed"],[0,"e9bd83"],[1,"d9964e"],[0,"fcf2c9"],[2,"ffb65c"],[3,"9bb2ca"],[4,"f0cc6a"],[2,"ff8442"]]
}
const DRIFT := [[.12,.44],[.24,1.25],[.41,.76],[1.38,.29],[.16,.6]]

func populate(rooms: Dictionary, theme: String, stage: int, variation: int, chapter := -1) -> void:
	var recipe: Array = THEMES.get(theme,THEMES.mine)
	if FLOORS.has(theme):
		var choices: Array = FLOORS[theme]
		recipe = choices[posmod(stage if chapter < 0 else chapter,choices.size())]
	var kind: int = recipe[0]
	var tint := Color(recipe[1])
	if chapter >= 0:
		tint.h = fposmod(tint.h + .035 * (chapter / 10.0),1.)
	var mat := ShaderMaterial.new()
	mat.shader = AIR
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("speed",DRIFT[kind][0])
	mat.set_shader_parameter("wind",DRIFT[kind][1])
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 3.5
	var rng := RandomNumberGenerator.new()
	rng.seed = variation ^ 0x69ad
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = QuadMesh.new()
	var count := 42 if kind == 3 else 22
	batch.instance_count = rooms.size() * count
	var i := 0
	for center: Vector3 in rooms.values():
		for n in count:
			var offset := Vector3(rng.randf_range(-5.,5.),.08,rng.randf_range(-3.6,3.6))
			if offset.length_squared() < 2.:
				offset.z -= 2.5
			batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,center+offset))
			batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),1.))
			i += 1
	multimesh = batch
