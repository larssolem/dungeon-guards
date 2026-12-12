extends SceneTree

const Effects = preload("res://game/combat_effects.gd")
const Motifs = preload("res://game/boss_motifs.gd")
const Bestiary = preload("res://game/bestiary.gd")
const Pack = preload("res://game/monster_pack.gd")
const Status = preload("res://game/afflictions.gd")

# Omit color deliberately. A color swap must not satisfy shape coverage.
class Probe extends Effects:
	var paths: Array = []

	func _line(a: Vector3, b: Vector3, width: float, tint: Color, strength := 1.0) -> void:
		if strength > 0 and width > .00001:
			paths.append([a,b,width])
		super(a,b,width,tint,strength)

	func _flare(at: Vector3, radius: float, tint: Color, strength := 1.0) -> void:
		if strength > 0 and radius > .00001:
			paths.append([at,radius])
		super(at,radius,tint,strength)


var fx := Probe.new()
var party: Array[Node3D] = []
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, reason: String) -> void:
	if not ok:
		failed += 1
		push_error(reason)


func sample(event: Dictionary, t := .49, boss := "") -> int:
	fx.paths.clear()
	fx.sample(event,t,"fighter",Vector3.ZERO,Vector3.RIGHT*3,party,0,
		Vector3(1,.6,1).normalized(),Vector3.ZERO,boss)
	return hash(fx.paths)


func caption() -> String:
	var visible_text := PackedStringArray()
	for label in fx._labels:
		if label.visible:
			visible_text.append(label.text)
	return " ".join(visible_text)


func _run() -> void:
	root.add_child(fx)
	for i in range(4):
		var actor := Node3D.new()
		root.add_child(actor)
		actor.position.z = i*1.75
		party.append(actor)
	check(Motifs.COLORS.size() == Bestiary.BOSSES.size(),"Boss catalog")
	for event in [{"telegraph":"lightning"},{"cue":"hazard","special":"lightning","damage":7},
			{"cue":"hero_attack","damage":9,"phase":3},{"cue":"enemy_attack","damage":5}]:
		var profiles := {}
		var generic := sample(event)
		for boss: String in Bestiary.BOSSES:
			var snapshot := sample(event,.49,boss)
			check(snapshot != generic and not profiles.has(snapshot),"Distinct shape "+boss+" "+str(event))
			profiles[snapshot] = true
			sample({},.1)
			check(not fx.visible and fx._mesh.get_surface_count() == 0 and fx._used == 0,"Room reset")
			check(snapshot == sample(event,.49,boss),"Resume "+boss)
	var hit := {"cue":"hero_attack","boss_action":true,"damage":9}
	check(sample(hit) == sample(hit,.49,"Myrdronningen"),"Hero action must not trigger boss attack")
	check(Motifs.mode({"cue":"hazard","damage":3}) == "","DoT isn't a boss special")
	check(Motifs.mode({"cue":"open","cast_interrupted":true}) == "","Interrupted")
	sample({"cue":"hero_attack","damage":17,"phase":3},.33,"Saltvokteren")
	check(caption().is_empty(),"No phase warning before strike")
	sample({"cue":"hero_attack","damage":17,"phase":3},.35,"Saltvokteren")
	check("Fase 3" in caption() and "−17" in caption(),"Double threshold shows final phase")
	var shapes := {}
	for element in Status.TYPES:
		var shape := sample({"cue":"hero_attack","damage_type":element,"damage":11})
		check(not shapes.has(shape),"Distinct element "+element)
		shapes[shape] = true
	var dry := sample({"cue":"hero_attack","damage_type":"lightning","damage":8})
	check(dry == sample({"cue":"hero_attack","damage_type":"lightning","damage":8,"wet_bonus":0}),"No wet credit")
	var wet := sample({"cue":"hero_attack","damage_type":"lightning","damage":12,"wet_bonus":4,"combo":2,"mark":3})
	check(dry != wet and "Våt +4" in caption() and "◆ +2" in caption() and "−12" in caption(),"Wet + mark combo")
	sample({"cue":"hero_attack","damage_type":"lightning","damage":11,"wet_bonus":3,"soaked_by":2})
	check("Våt #3 +3" in caption(),"Wet credits source slot")
	sample({"cue":"open","move":"silence","cast_interrupted":true})
	check(caption() == "Konsentrasjon brutt","Interrupted spell")
	sample({"cue":"hero_attack","damage":5,"resisted":true,"ward_absorbed":2})
	check("Vern −2" in caption() and "Motstand" in caption() and "−5" in caption(),"Ward and resistance")
	for cue in ["enemy_attack","hazard"]:
		sample({"cue":cue,"damage":0,"blocked":6})
		check(caption() == "Blokkert","Full block "+cue)
	sample({"cue":"hero_attack","immune":true,"resisted":true,"damage":0})
	check(caption() == "Immun","No miss on immunity")
	sample({"cue":"open","move":"breach","ward_broken":true})
	check(caption() == "Vern brutt","Breach actual ward")
	sample({"cue":"open","move":"breach"})
	check(caption().is_empty(),"No fake ward")
	for move in ["drench","paralyze","silence","stun","interrupt_spell","fear","bind","taunt","venom_dart","cut","plague"]:
		sample({"cue":"open","move":move})
		check(not fx.paths.is_empty() and "+2" not in caption(),"Status "+move)
	var state := {"foes":[{}],"target":0,"sheets":[{"level":4,"charge":2}],"maximum":[25,25,25,25]}
	var hp := [19,23,0,25]
	var heal := Status.use(state,0,"mass_heal",hp,1)
	sample(heal)
	check(heal.healed == {0:6,1:2} and caption() == "+6 +2" and fx._labels[1].position.z == party[1].position.z,"Actual group healing")
	_check_pack()
	for actor in party:
		actor.free()
	fx.free()
	print("Boss and combo visuals: ",Bestiary.BOSSES.size()," bosses, ",failed," failures")
	quit(int(failed > 0))


func _check_pack() -> void:
	var pack := Pack.new()
	root.add_child(pack)
	pack.populate({"rooms":{"hall":Vector3.ZERO},"packs":{"hall":[
		{"name":"Slaggkongen","type":"golem","boss":true,"hp":100},
		{"name":"helper","type":"wolf","hp":20}]}})
	var events := [
		{"room":"hall","foe":0,"cue":"hero_attack","enemy_hp":80,"damage":20,"mark":4},
		{"room":"hall","foe":0,"cue":"hero_attack","enemy_hp":21,"damage":59,"combo":4,"phase":3},
		{"room":"hall","foe":1,"cue":"enemy_attack"}]
	pack.seek(events,1)
	check(pack.current_boss()=="Slaggkongen","Boss by room and slot")
	var label: Label3D = pack._packs.hall[0].label
	pack.animate(Vector3.ZERO,.31,0,true,Callable())
	check("80 HP" in label.text and "◆ +4" in label.text and "Fase" not in label.text,"No early mark consumption")
	pack.animate(Vector3.ZERO,.37,0,true,Callable())
	check("21 HP" in label.text and "◆" not in label.text and "Fase 3" in label.text,"Mark spent at impact")
	pack.seek(events,2)
	check(pack.current_boss().is_empty(),"No boss motifs on adds")
	pack.free()
