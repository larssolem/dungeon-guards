extends Node3D

const Frontier = preload("res://game/frontier.gd")

# All shapes are sampled from the recorded event time. Seeking, loading a
# save or changing the language mid-cast never starts a second animation.
static var SPELL_COLORS := preload("res://game/spellcraft.gd").colors({
	"corona":"ffc94f", "sunrise":"ffbb90", "ice_lens":"80faff", "whiteout":"cfe8ff",
	"briar":"91e469", "star_map":"a3b8ff",
	"glimmer":"ffdda6", "tide":"5ecaff", "fault":"ff944d", "spring_rune":"5cffb4",
	"canopy":"c19aff", "convergence":"f672ff", "refuge":"a8ffce", "hush":"95baff",
	"unwind":"ff595f", "nova":"81ecff", "renewal":"bcff69", "zenith":"fff2ac",
	"brand":"ff5e27", "aurora":"55ffd9", "blizzard":"74b6ff", "eclipse":"cf72ff",
	"sparkneedle":"ff7b27", "iron_echo":"da9aff", "rime_knot":"77daff", "frostbind":"4dbaff",
	"arc_flash":"8dbaff", "sun_shard":"ffcb45", "life_bloom":"5dff94", "warm_stitch":"5fffc5",
	"silver_thread":"b6fff9", "dawn_script":"fff195", "sigil":"958bff", "stone_veil":"77e7d4",
	"ember_wall":"ff9250", "mirror_veil":"cf86ff",
})
const CLASS_COLORS := {
	"fighter":"ffba53", "rogue":"b992ff", "ranger":"c7ff77", "warden":"67ccff",
	"skald":"ffbd67", "alchemist":"50f6f2", "medic":"59ffcb", "runecaster":"edb0ff",
}
const ELEMENTS := {
	"fire":"ff682e","ice":"7adfff","lightning":"a198ff","acid":"c5ff4e",
	"poison":"7eff80","holy":"ffdf73","death":"d583ff","shock":"ff794d",
}
const GOLD := Color("#ffcf67")
const MINT := Color("#74ffba")
const ICE := Color("#82dfff")
const RED := Color("#ff815c")
var _mesh := ImmediateMesh.new()
var _mat := StandardMaterial3D.new()
var _light := OmniLight3D.new()
var _labels: Array[Label3D] = []
var _eye := Vector3.FORWARD
var _used := 0
var _drawing := false
var _alpha := 1.0


func _ready() -> void:
	var model := MeshInstance3D.new()
	model.mesh = _mesh
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_light.omni_range = 2.7
	add_child(_light)
	for i in range(4):
		var text := Label3D.new()
		text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		text.font_size = 36
		text.outline_size = 10
		text.pixel_size = .007
		text.no_depth_test = true
		text.render_priority = 4
		text.outline_render_priority = 3
		add_child(text)
		_labels.append(text)
	hide()


func _begin() -> void:
	if not _drawing:
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
		_drawing = true


func _line(a: Vector3, b: Vector3, width: float, tint: Color, strength := 1.0) -> void:
	_begin()
	var side := (b - a).cross(_eye).normalized() * width
	_mesh.surface_set_color(Color(tint.srgb_to_linear(), strength * _alpha))
	for point: Vector3 in [a - side, a + side, b + side, a - side, b + side, b - side]:
		_mesh.surface_add_vertex(point)


# A soft camera-facing core, with a separate falloff for the halo.
func _flare(p: Vector3, radius: float, tint: Color, strength := 1.0) -> void:
	_begin()
	var right := _eye.cross(Vector3.UP).normalized() * radius
	var up := _eye.cross(right)
	var prev := right
	for i in range(1, 17):
		var a := TAU * i / 16
		var next := right * cos(a) + up * sin(a)
		_mesh.surface_set_color(Color(tint.srgb_to_linear(), strength * _alpha))
		_mesh.surface_add_vertex(p)
		_mesh.surface_set_color(Color(tint.srgb_to_linear(), 0))
		_mesh.surface_add_vertex(p + prev)
		_mesh.surface_add_vertex(p + next)
		prev = next


func _frost(at: Vector3, tint: Color, t: float) -> void:
	var rise := smoothstep(.27, .52, t) * (1.0 - smoothstep(.68, 1.1, t))
	for i in range(9):
		var ray := _angle(TAU*i/9)
		var foot := at + ray*.61
		var tip := foot + (Vector3.UP*(.65 + .29*sin(i*4.)) + ray*.23) * rise
		_line(foot, tip, .068*rise, tint, .55)
		_line(foot.lerp(tip,.42), tip, .021*rise, Color.WHITE)
		_flare(tip, .14*rise, tint)


func _angle(rad: float) -> Vector3:
	return Vector3(cos(rad), 0, sin(rad))


func _circle(center: Vector3, radius: float, tint: Color, spin: float, detail := false) -> void:
	var p := center + _angle(spin) * radius
	for i in range(1, 41):
		var axis := _angle(spin + TAU * i / 40)
		var q := center + axis * radius
		_line(p, q, .014, tint)
		if detail and i % 5 == 0:
			_line(q - axis * .09, q + axis * .07, .023, tint)
			_line(q, center + _angle(spin + TAU * i / 40 + PI * .5) * radius, .009, tint, .62)
		p = q


func _number(at: Vector3, value: String, tint: Color, age: float) -> void:
	if age < 0 or _used >= _labels.size():
		return
	var text := _labels[_used]
	_used += 1
	text.text = value
	text.position = at + Vector3.UP * (1.65 + .69 * ease(minf(age * 1.6, 1), .5))
	text.modulate = Color(tint, _alpha)
	text.outline_modulate = Color(Color("#12101d"), _alpha)
	text.scale = Vector3.ONE * (1.0 + .28 * sin(minf(age * 4, 1) * PI))
	text.show()


func _burst(at: Vector3, tint: Color, phase: float, ice := false) -> void:
	if phase < 0 or phase > 1:
		return
	for i in range(15):
		var ray := _angle(i * 2.4) * (.48 + .25 * sin(i * 8.2))
		ray.y = .26 + .64 * absf(cos(i * 4.1))
		var tip := at + ray * (phase * 1.6) - Vector3.UP * phase * phase * .83
		_line(tip, tip - ray * (.35 if ice else .18) * (1 - phase), (.045 if ice else .024) * (1 - phase), tint)
	_circle(at, .13 + phase * .64, tint, phase)
	_flare(at, .76 * (1 - phase), tint, .83)
	_flare(at, .29 * (1 - phase), Color.WHITE)


func _beam(a: Vector3, b: Vector3, tint: Color, time: float, lightning: bool) -> void:
	var front := clampf(time / .34, 0, 1)
	var start := clampf((time - (.42 if lightning else .16)) / .34, 0, 1)
	if start >= 1.0:
		return
	var last := a.lerp(b, start)
	for i in range(1, 13):
		var u := lerpf(start, front, i / 12.0)
		var q := a.lerp(b, u)
		if lightning:
			var noise := float(i * 11 + floori(time * 18))
			q += Vector3(0, sin(noise * 2.2), cos(noise * 1.3)) * sin(u * PI) * .22
		else:
			q.y += .22 * sin(u * PI)
		if lightning and i % 4 == 2:
			var fork := q + Vector3(.11, sin(i*3.)*.44, .39*cos(i*1.5))
			_line(q, fork, .014, tint, .91)
			_line(fork, fork + Vector3(.22,.09,.04), .01, Color.WHITE)
			_flare(q, .26, tint, .52)
		_line(last, q, .084, tint, .26)
		_line(last, q, .02 + .012 * u, tint)
		last = q
	if time <= .4:
		_flare(last,.27,tint)
		_flare(last,.105,Color.WHITE)


func _arrow(start: Vector3, end: Vector3, tint: Color, time: float) -> void:
	var u := clampf((time-.16)/.18,0,1)
	var direction := (end-start+Vector3.UP*(.84-1.68*u)).normalized()
	var tip := start.lerp(end,u) + Vector3.UP*(.84*u*(1.0-u))
	var tail := tip-direction*.61
	var side := direction.cross(_eye).normalized()
	var fade := 1.0-smoothstep(.34,.48,time)
	_line(tail,tip,.018,GOLD,fade)
	for signum in [-1,1]:
		_line(tip,tip-direction*.125+side*.051*signum,.023,Color.WHITE,fade)
		_line(tail+direction*.14,tail+side*.046*signum,.021,tint,fade)
	_line(tail,tail-direction*.55*u,.038,tint,fade*.32)
	_flare(tip,.14,tint,fade)


func _element_hit(at: Vector3, element: String, color: Color, t: float) -> void:
	var u := clampf((t-.34)/.68,0,1)
	if u <= 0 or u >= 1:
		return
	var lift := Vector3.UP*u
	for i in range(7):
		var axis := _angle(i*TAU/7)
		var p := at+axis*.28
		match element:
			"fire":
				var ember := p+lift*(.6+.44*sin(i*4.0))+axis*.15*sin(u*PI)
				_flare(ember,.25*(1.0-u),color)
				_line(ember,ember+Vector3.UP*.19,.028,GOLD,1.0-u)
			"death":
				_line(p+lift,p.lerp(at,.76)+lift*.34,.03,color,1.0-u)
			"holy":
				_line(p+axis*u*.26,p+axis*u*.26+Vector3.UP*(1.0-u),.018,color,1.0-u)
			"acid":
				var tip := p+axis*u*.48+Vector3.UP*.42*sin(u*PI)
				_line(tip,tip-axis*.14,.026,color,1.-u)
				_flare(tip,.16*(1.0-u),color)
			"poison":
				var bubble := p+lift*(.48+.17*sin(i*2.))+axis*.06*cos(u*TAU)
				_flare(bubble,.19*(1.-u),color)
				_flare(bubble+Vector3.UP*.046,.048*(1.-u),Color.WHITE)
			"lightning":
				_line(at+axis*.15,p+axis*u*.6+lift*.27,.017,color,1.0-u)


func _boss_signal(at: Vector3, color: Color, t: float, caption: String) -> void:
	var u := smoothstep(0,.72,t)
	var center := at+Vector3.UP*.09
	_circle(center,.7+u*.73,color,t*1.8,true)
	_circle(center,.88+u*.74,color,-t)
	for i in range(8):
		var axis := _angle(TAU*i/8+t*.43)
		var p := center+axis*(.72+u*.73)
		_line(p,p+Vector3.UP*(.16+.78*sin(PI*u)),.026,color,.75)
	_number(at-Vector3.UP*.69,caption,color,t)


func _slash(at: Vector3, origin: Vector3, tint: Color, t: float, reverse: bool, heavy: bool) -> void:
	var axis := (origin - at).normalized()
	var side := axis.cross(Vector3.UP).normalized()
	var last := Vector3.ZERO
	for i in range(17):
		var u := i / 16.0
		var ang := (u - .5) * 2.8 + (t - .34) * 3.4
		var q := at + (axis * cos(ang) + side * sin(ang)) * (.95 if heavy else .71)
		q.y += (.7 if reverse else -.7) * sin(ang)
		if i > 0:
			var radius := sin(PI * u) * sin(PI * clampf((t - .285) / .32, 0, 1))
			_line(last, q, (.105 if heavy else .062) * radius, tint)
			_line(last, q, .16 * radius, tint, .19)
		last = q


func _heal(at: Vector3, tint: Color, time: float, amount: int) -> void:
	_circle(at + Vector3.UP * .06, .52, tint, time, true)
	for i in range(6):
		var phase := fposmod(time + i * .31, 1)
		var p := at + _angle(i * TAU / 6 + time * 2) * .42 + Vector3.UP * (phase * 1.55 + .12)
		_flare(p,.18,tint,.6)
		_line(p - Vector3.UP * .09, p + Vector3.UP * .09, .023, tint)
		_line(p - Vector3.RIGHT * .09, p + Vector3.RIGHT * .09, .023, tint)
	_number(at, "+%d" % amount, tint, time - .25)


func _ward(at: Vector3, tint: Color, t: float) -> void:
	# A swept crescent keeps the torso and attack animation readable.
	var center := at + Vector3.UP * .93
	var right := Vector3.UP.cross(_eye).normalized()
	var up := _eye.cross(right)
	var radius := .42 + .43 * smoothstep(0, .32, t)
	var last := center + right * radius
	for i in range(-14,15):
		var a := i * .097
		var p := center + (cos(a) * right + sin(a) * up) * radius
		var k := 1.0 - absf(i / 14.0)
		if i > -14:
			_line(last,p,.005+.025*k,tint)
			_line(last,p,.027+.055*k,tint,.19)
		last = p
	_flare(center + right * radius,.22,tint,.68)


func _status_move(event: Dictionary, hero: Vector3, foe: Vector3, t: float) -> bool:
	var move: String = event.get("move","")
	if move == "drench":
		_water(foe,t,false)
		_number(foe,"Våt",ICE,t-.34)
	elif move in ["bind","fear","stun","silence","paralyze","interrupt_spell"]:
		var tint := Color("#c693ff")
		var height := .17+.85*smoothstep(.07,.38,t)
		for i in range(3):
			var center := foe+Vector3.UP*(height+i*.12)
			var last := center+_angle(t*4+i)*.51
			for j in range(1,17):
				var p := center+_angle(t*4+i+j*TAU/16.)*.51
				p.y += .16*sin(j*TAU/16.+i)
				_line(last,p,.017,tint)
				last = p
		if move in ["silence","interrupt_spell"]:
			_line(foe+Vector3.UP*.53-Vector3.RIGHT*.53,foe+Vector3.UP*1.59+Vector3.RIGHT*.53,.044,tint)
	elif move in ["cleanse","taunt","concentrate","channel","march"]:
		var color := MINT if move == "cleanse" else GOLD
		_circle(hero+Vector3.UP*(.09+t),.69-.22*t,color,t*4,true)
		if move == "taunt":
			_ward(hero,ICE,t)
	elif move in ["plague","venom_dart","ignite","cut","fracture","acid"]:
		var kind: String = {"plague":"death","venom_dart":"poison","ignite":"fire","cut":"physical"}.get(move,"acid")
		var tint := Color(ELEMENTS.get(kind,"ff8057"))
		_beam(hero+Vector3.UP,foe+Vector3.UP*.64,tint,t,false)
		_element_hit(foe+Vector3.UP*.46,kind,tint,t)
		if event.has("exposed"):
			_number(foe,"−%d"%event.exposed,tint,t-.34)
	elif move == "breach":
		_slash(foe+Vector3.UP*.79,hero+Vector3.UP,GOLD,t,false,true)
	else:
		return false
	return true


func _water(foe: Vector3, t: float, discharge: bool) -> void:
	var u := smoothstep(0.,.34,t)
	var release := smoothstep(.34,.91,t)
	for i in range(8):
		var axis := _angle(TAU*i/8.+t*.39)
		var p := foe+axis*(.46+release*.25)+Vector3.UP*(.13+(1.-u)*(.91+.28*sin(i*5.)))
		if discharge:
			p.y += sin(PI*release)*(.59+.31*cos(i*7.))
			if release > 0:
				var bent := p-axis*.22+Vector3.UP*(.18+.19*sin(i*3.))
				_line(foe+Vector3.UP*.64,bent,.014,ICE,1.-release)
				_line(bent,p,.015,Color.WHITE,1.-release)
		_flare(p,.19,ICE,1.-release)
		_line(p,p+Vector3.UP*.104,.022,ICE,1.-release)
	_circle(foe+Vector3.UP*.046,.37+.39*release,ICE,t)


func _combination(event: Dictionary, foe: Vector3, t: float) -> void:
	var release := smoothstep(.34,.89,t)
	var axis := _eye.cross(Vector3.UP).normalized()
	if event.get("ward_broken",false):
		var center := foe+Vector3.UP*.91
		for i in range(10):
			var a := TAU*i/10.
			var ray := axis*sin(a)+Vector3.UP*cos(a)
			var p := center+ray*(.64+release*.45)-Vector3.UP*release*release*.5
			var edge := axis*cos(a)-Vector3.UP*sin(a)
			_line(p,p+edge*(.32-.18*release),.043,ICE,1.-release)
			_line(p,p-ray*.29,.019,ICE,1.-release)
		_number(foe-Vector3.UP*.56,"Vern brutt",ICE,t-.34)
	if event.get("damage",0) <= 0:
		return
	if event.get("wet_bonus",0) > 0:
		_water(foe,t,true)
	if event.has("combo") or event.has("mark"):
		# A diamond closes over the marked target. Consumption splits the
		# four edges apart. A hit may consume an old mark and set a new one.
		var center := foe+Vector3.UP*.88
		var corners := [Vector3.UP,axis,Vector3.DOWN,-axis]
		for i in range(4):
			var start: Vector3 = corners[i]
			var end: Vector3 = corners[(i+1)%4]
			if event.has("combo"):
				var split := center+(start+end)*release*.51
				_line(split+start*.59,split+end*.59,.032,GOLD,1.-release)
			if event.has("mark") and t >= .34:
				var radius := .86-.34*release
				_line(center+start*radius,center+end*radius,.021,GOLD)


func sample(event: Dictionary, t: float, build: String, hero: Vector3, foe: Vector3,
		party: Array[Node3D], lead: int, view_dir: Vector3, summon_origin := Vector3.ZERO, boss_name := "", person := {}) -> void:
	var cue: String = event.get("cue", "")
	if event.has("telegraph"):
		cue = "telegraph"
	visible = t >= 0 and t < 1.14 and cue in ["telegraph","hero_attack", "enemy_attack", "treatment", "rune_ward", "open", "cover", "skill", "hazard"]
	if not visible:
		if _mesh.get_surface_count():
			_mesh.clear_surfaces()
		_light.light_energy = 0
		for label in _labels:
			label.hide()
		_used = 0
		return
	var style := preload("res://game/party_motion.gd").weapon_style(build,person)
	build = Frontier.presentation(build)
	_eye = view_dir
	_alpha = 1 - smoothstep(.76, 1.14, t)
	for label in _labels:
		label.hide()
	_used = 0
	var rune: String = event.get("rune", "")
	var tint := Color(SPELL_COLORS.get(rune, CLASS_COLORS.get(build, "ffcb63")))
	var element: String = event.get("special",event.get("damage_type","physical"))
	if ELEMENTS.has(element):
		tint = Color(ELEMENTS[element])
	var target: int = event.get("target", lead)
	var ally := party[target].position if target >= 0 and target < party.size() and target != lead else hero
	var light_at := ally
	var damage: int = event.get("damage", 0)
	_mesh.clear_surfaces()
	var signature: bool = event.has("discipline") or event.get("move","").begins_with("ascend_")
	if cue == "treatment" and not signature and event.has("healed") and event.healed.is_empty():
		hide()
		return
	_drawing = false
	preload("res://game/boss_motifs.gd").draw(self,boss_name,event,t,hero,foe)
	if event.has("phase") and t >= .34:
		_boss_signal(foe,GOLD if event.phase == 2 else RED,t-.34,"Fase %d" % event.phase)
	match cue:
		"telegraph":
			tint = Color(ELEMENTS.get(event.telegraph,"ff794d"))
			light_at = foe
			var label: String = {"shock":"Sjokkbølge","death":"Nekrotisk","lightning":"Lyn"}.get(event.telegraph,"Varsel")
			_boss_signal(foe,tint,t,"Varsel · "+label)
		"treatment":
			if rune.is_empty():
				tint = MINT
			var healed: Dictionary = event.get("healed", {target:event.get("healing", 0)})
			for i: int in healed:
				var at := party[i].position if i >= 0 and i != lead and i < party.size() else hero
				_heal(at, tint, t, healed[i])
				if hero != at:
					_beam(hero + Vector3.UP, at + Vector3.UP * .8, tint, t, false)
		"rune_ward", "cover":
			if rune.is_empty():
				tint = ICE
			_ward(ally, tint, t)
			_number(ally, "Vern +%d" % event.get("ward", 2), tint, t - .2)
		"hazard":
			tint = Color(ELEMENTS.get(element,"ff815c")) if damage else ICE
			var delay := .34 if event.has("special") else 0.0
			if event.has("special"):
				_circle(hero+Vector3.UP*.07,.78-.29*smoothstep(0,.34,t),tint,t*3,true)
				if element == "shock":
					_circle(foe+Vector3.UP*.13,.35+hero.distance_to(foe)*clampf(t/.34,0,1),tint,t)
				else:
					_beam(foe+Vector3.UP*1.6,hero+Vector3.UP*.74,tint,t,element=="lightning")
					if damage > 0:
						_element_hit(hero+Vector3.UP*.58,element,tint,t)
			if damage > 0:
				_burst(hero + Vector3.UP * .58, tint, (t-delay)/.76)
			if event.get("blocked",0) > 0:
				_ward(hero,ICE,t)
				if damage > 0:
					_number(hero+Vector3.UP*.56,"Vern −%d" % event.blocked,ICE,t-delay)
			_number(hero, "−%d" % damage if damage else ("Blokkert" if event.get("blocked",0) else "0"), tint, t-delay)
		"skill", "open":
			tint = GOLD if event.get("skill_success", true) else RED
			var at := foe if cue == "open" and not event.has("summoned") else hero
			if signature or _status_move(event,hero,foe,t):
				pass
			elif cue == "open" and not event.has("summoned"):
				_circle(at + Vector3.UP * .08, .28 + .78 * smoothstep(0, .69, t), tint, t, true)
				if event.get("move","") == "open":
					_number(at, "+2", tint, t - .16)
			elif event.get("skill") in ["survival", "perception", "stealth"]:
				_circle(at + Vector3.UP * .08, .22 + 1.28 * t, tint, -t)
			else:
				for i in range(5):
					var p := at + _angle(i * TAU / 5 + t) * .59
					_line(p + Vector3.UP * t, p + Vector3.UP * (t + .18), .024, tint)
		"hero_attack", "enemy_attack":
			var counter := cue == "enemy_attack"
			if counter:
				tint = RED
			var start := (foe if counter else hero) + Vector3.UP * .94
			var end := (hero if counter else foe) + Vector3.UP * .62
			light_at = end
			var absorbed: int = event.get("blocked" if counter else "ward_absorbed",0)
			var blocked := absorbed > 0
			var struck := hero if counter else foe
			if damage == 0 and not blocked and not event.has("immune"):
				end.z += .72
			if blocked:
				_ward(struck,ICE,t)
				if damage > 0:
					_number(struck-Vector3.UP*.39,"Vern −%d" % absorbed,ICE,t-.34)
			if event.get("resisted",false) and not event.has("immune"):
				_ward(struck,Color("#97a6bc"),t)
			if not counter:
				_combination(event,foe,t)
			if event.has("companion"):
				var role: String = event.companion.role
				if role in ["turret","dragon"]:
					var travel := clampf((t-.08)/.26,0,1)
					var tip := summon_origin.lerp(end,travel)
					var color := Color("#ff8a34") if role == "dragon" else GOLD
					var fade := 1.-smoothstep(.34,.49,t)
					_flare(tip,.37 if role == "dragon" else .16,color,fade)
					_line(tip,tip.lerp(summon_origin,.45),.052,color,fade)
				else:
					_slash(end,summon_origin,tint,t,false,role=="bear")
			elif counter and event.get("enemy_skill") == "curse":
				tint = Color("#be68ff")
				_beam(start, end, tint, t, true)
				_circle(hero + Vector3.UP*.06, .66, tint, -2*t, true)
			elif not rune.is_empty() or event.get("move") == "smite":
				_circle(hero + Vector3.UP * .08, .64, tint, t * 2, true)
				_beam(start, end, tint, t, element == "lightning" or rune in ["arc_flash", "iron_echo", "fault", "unwind"])
				if rune in ["sun_shard","zenith","nova"]:
					_beam(end + Vector3.UP * 3, end, tint, t, false)
				if rune in ["brand", "eclipse", "sparkneedle", "convergence", "glimmer"]:
					var travel := clampf(t/.34, 0, 1)
					var core := start.lerp(end, travel) + Vector3.UP*.22*sin(travel*PI)
					_flare(core, .52, tint, 1.0-smoothstep(.34,.63,t))
					for i in range(3):
						var tail := core + _angle(t*21+i*TAU/3)*.18
						_flare(tail, .21, tint, 1.0-smoothstep(.34,.65,t))
			elif signature and not counter:
				pass
			elif style == "lyre" and not counter:
				for i in range(3):
					var wave := clampf((t-.05*i)/.34,0,1)
					var center := start.lerp(end,wave)
					_circle(center,.09+wave*.21,tint,t+i)
			elif style == "throw" and not counter:
				var travel := clampf(t/.34,0,1)
				var core := start.lerp(end,travel) + Vector3.UP*.65*sin(travel*PI)
				_flare(core,.31,tint,1.0-smoothstep(.34,.48,t))
			elif style == "draw" and not counter:
				var launch := start.move_toward(end,.5)+Vector3.UP*.33
				_arrow(launch,end,tint,t)
				if event.get("technique") == "volley":
					for side in [-1,1]:
						_arrow(launch,end+Vector3.BACK*.35*side,GOLD,t)
			elif style == "cast" and not counter:
				if damage == 0 and t >= .50:
					_flare(end, .13, tint, 1.0-smoothstep(.5,.75,t))
				_beam(start, end, tint, t, false)
			else:
				_slash(end, start, tint, t, counter, event.get("heavy", false) or event.get("signature") == "fighter")
				if build == "rogue" and not counter:
					_slash(end, start, tint, t - .09, true, false)
			if damage > 0:
				if ELEMENTS.has(element):
					_element_hit(end,element,tint,t)
				if event.get("critical",false):
					_burst(end,GOLD,(t-.34)/.38)
					_circle((hero if counter else foe)+Vector3.UP*.08,.42+smoothstep(.34,.78,t),GOLD,t*2)
				var frost := element == "ice" or (not event.has("damage_type") and rune in ["rime_knot","frostbind","blizzard","ice_lens","whiteout"])
				_burst(end, tint, (t - .34) / .56, frost)
				if frost or event.get("technique") in ["snare","frost_touch","frost_salt"]:
					_frost(foe, ICE, t)
				if event.has("aid"):
					var patient: int = event.patient
					var recipient := party[patient].position if patient >= 0 and patient < party.size() and patient != lead else hero
					_heal(recipient, MINT, t, event.aid)
				if event.get("signature") == "warden":
					_ward(hero, ICE, t)
				elif event.get("signature") == "ranger":
					_circle(foe + Vector3.UP * .08, .62, tint, -t, true)
			var value := "−%d" % damage if damage else "Bom"
			if event.has("immune"):
				value = "Immun"
				_ward(foe,ICE,t)
			elif blocked and damage == 0:
				value = "Blokkert"
			elif damage and event.get("critical",false):
				value = "Kritisk treff  " + value
				tint = GOLD
			if damage and event.has("combo"):
				value += " · ◆ +%d" % event.combo
				tint = GOLD
			if damage and event.get("wet_bonus",0) > 0:
				var source: int = event.get("soaked_by",-1)
				var credit := " #%d" % (source+1) if source >= 0 and source < party.size() else ""
				value += " · Våt%s +%d" % [credit,event.wet_bonus]
			if damage and event.get("resisted",false):
				value += " · Motstand"
			_number(end - Vector3.UP * (.82 if not counter and event.get("boss_action",false) else .42), value, tint if damage else Color.LIGHT_GRAY, t - .34)
	if cue != "hero_attack" and event.get("ward_broken",false):
		_combination(event,foe,t)
	if event.get("silenced",false) or event.get("cast_interrupted",false):
		var radius := .74*(1.-smoothstep(.19,.55,t))
		_circle(foe+Vector3.UP*.62,radius,ICE,t*4,true)
		_number(foe-Vector3.UP*.61,"Sjokkbølge avbrutt" if event.get("silenced",false) else "Konsentrasjon brutt",ICE,t-.34)
	preload("res://game/skill_signatures.gd").draw(self,event,t,hero,foe,party,lead)
	if _drawing:
		_mesh.surface_end()
	_light.position = light_at + Vector3.UP * .55
	_light.light_color = tint
	_light.light_energy = 1.55 * _alpha * sin(PI * clampf(t / .95, 0, 1)) if damage or cue not in ["hero_attack", "enemy_attack"] else 0.0
