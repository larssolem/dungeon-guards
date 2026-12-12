extends Node3D

const Bestiary = preload("res://game/bestiary.gd")
const EnemyMotion = preload("res://game/enemy_motion.gd")
const Models = preload("res://game/models.gd")
const CONTACT_SHADOW = preload("res://game/contact_shadow.gdshader")

var _packs := {}
var _current_room := ""
var _target := 0
var _cue := ""
var _event := {}


func populate(region: Dictionary) -> void:
	for room: String in region.packs:
		var group := []
		var entries: Array = region.packs[room]
		for index in range(entries.size()):
			var mob: Dictionary = entries[index]
			var kind: String = mob.type
			var beast: bool = Bestiary.ALL[kind].get("beast",false)
			var boss: bool = mob.get("boss", false)
			var body := Node3D.new()
			add_child(body)
			var model := Models.instance(kind)
			model.scale *= (1.34 if boss else .88) if beast else (1.13 if boss else .82)
			body.add_child(model)
			var shadow := MeshInstance3D.new()
			shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shadow.mesh = PlaneMesh.new()
			shadow.mesh.size = Vector2(.94,.78)
			var mat := ShaderMaterial.new()
			mat.shader = CONTACT_SHADOW
			shadow.material_override = mat
			shadow.position.y = .014
			body.add_child(shadow)
			var ring := MeshInstance3D.new()
			var circle := TorusMesh.new()
			circle.inner_radius = .47
			circle.outer_radius = .52
			circle.rings = 36
			circle.ring_segments = 4
			ring.mesh = circle
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color("#ff6040" if boss else "#ffb066")
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ring.material_override = glow
			ring.position.y = .036
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body.add_child(ring)
			var label := Label3D.new()
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			var species: String = Bestiary.ALL[kind].get("model",kind)
			var height: float = Bestiary.SPECIES[species][3]
			label.position.y = (height + .45) * (1.46 if boss else 1.0)
			label.font_size = 25
			label.pixel_size = .007
			label.outline_size = 8
			label.no_depth_test = true
			body.add_child(label)
			var lateral := float(index) - (entries.size() - 1.0) / 2.0
			# Stagger the middle foe so wings cannot hide the creature behind it.
			var depth := 2.06
			if entries.size() == 3:
				depth = [1.94,2.83,.83][index]
			var pos: Vector3 = region.rooms[room] + Vector3(depth,0,lateral*1.90)
			body.position = pos
			# Only rotate the WingL0/WingR0 pivots, never the membrane mesh beneath them.
			group.append({"body":body,"shadow":shadow,"ring":ring,"model":model,"label":label,"mob":mob,"hp":mob.get("hp",0),
				"species":species,"scale":model.scale.x,"airborne":species in EnemyMotion.FLYERS,
				"limbs":model.find_children("Wing??","Node3D",true,false),
				"position":pos,"pose":model.find_child("AnimationPlayer",true,false)})
		_packs[room] = group


func seek(events: Array, index: int) -> void:
	if index < 0 or index >= events.size():
		return
	var current: Dictionary = events[index]
	_event = current
	_current_room = current.get("room","")
	_target = current.get("foe",0) if current.get("foe",0) is int else -1
	_cue = "special" if current.has("special") else current.get("cue", "")
	for group: Array in _packs.values():
		for item: Dictionary in group:
			item.hp = item.mob.get("hp",0)
			item.before = item.hp
			item.mark = 0
			item.previous_mark = 0
			item.phase = 1
			item.previous_phase = 1
	for i in range(index + 1):
		var event: Dictionary = events[i]
		if event.has("phase") and not _packs.get(event.get("room"),[]).is_empty():
			var boss: Dictionary = _packs[event.room][0]
			boss.previous_phase = boss.phase
			boss.phase = event.phase
		if event.has("enemy_hp") and event.get("foe") is int and event.foe >= 0 and event.foe < _packs.get(event.get("room"),[]).size():
			var foe: Dictionary = _packs[event.room][event.foe]
			foe.before = foe.hp
			foe.hp = event.enemy_hp
			foe.previous_mark = foe.mark
			if event.has("combo"):
				foe.mark = 0
			if event.has("mark"):
				foe.mark = event.mark
	if _packs.has(_current_room) and _cue.is_empty():
		for i in range(_packs[_current_room].size()):
			if _packs[_current_room][i].hp > 0:
				_target = i
				break


func focus() -> Vector3:
	return _packs[_current_room][_target].position if _target >= 0 and _target < _packs.get(_current_room,[]).size() else Vector3.ZERO


func current_boss() -> String:
	var group: Array = _packs.get(_current_room,[])
	if _target < 0 or _target >= group.size():
		return ""
	var mob: Dictionary = group[_target].mob
	return mob.get("name","") if mob.get("boss",false) else ""


func contact_radius(index := -1, room := "") -> float:
	var group: Array = _packs.get(_current_room if room.is_empty() else room,[])
	var i := _target if index < 0 else index
	if i < 0 or i >= group.size():
		return .45
	var item: Dictionary = group[i]
	var radius := .55 if item.pose else (.40 if item.airborne else .52)
	return item.scale * radius


func animate(hero: Vector3, time: float, impact: float, connects: bool, sample: Callable) -> void:
	for room: String in _packs:
		var group: Array = _packs[room]
		for i in range(group.size()):
			var item: Dictionary = group[i]
			var body: Node3D = item.body
			var dist := hero.distance_to(item.position)
			var active := _current_room == room and i == _target
			var cue := _cue if active else ""
			body.visible = dist < 13.0 and EnemyMotion.visible_at(item.hp,cue,time)
			if not body.visible:
				continue
			var toward: Vector3 = (hero - item.position).normalized()
			body.position = item.position
			# Face the party between actions. Turn into the windup rather
			# than snapping to the new actor before the first frame.
			var turn := smoothstep(0.,.23,time) if not cue.is_empty() else 0.
			if item.hp > 0:
				turn *= 1.-smoothstep(.61,.96,time)
			body.rotation.y = lerp_angle(-PI*.5,atan2(toward.x,toward.z),turn)
			var hp: int = EnemyMotion.display_hp(item.get("before",item.hp),item.hp,cue,time)
			var label: Label3D = item.label
			item.ring.visible = active and hp > 0 and dist < 5
			label.visible = dist < 6 and hp > 0 and (active or item.mob.has("boss") or item.hp < item.mob.get("hp",0))
			label.modulate = Color("#ffca80") if active else Color("#edb8ae")
			var caption := "%s · %d HP" % [item.mob.name,hp] if active or item.mob.has("boss") else "%d HP" % hp
			var windup := cue == "hero_attack" and time < EnemyMotion.CONTACT
			var phase: int = item.previous_phase if windup and _event.has("phase") else item.get("phase",1)
			var mark: int = item.previous_mark if windup and _event.has("enemy_hp") else item.get("mark",0)
			if phase > 1:
				caption += " · Fase %d" % phase
				label.modulate = Color("#ffa957" if phase == 2 else "#ff7766")
			if mark > 0:
				caption += "  ◆ +%d" % mark
			if label.text != caption:
				label.text = caption
			var attack := impact if cue == "enemy_attack" else 0.0
			if attack > 0:
				var reach := clampf(dist - contact_radius() - .48,0.,.53)
				body.position += toward * (reach * attack)
			var model: Node3D = item.model
			model.position = Vector3.ZERO
			model.basis = Basis.IDENTITY * float(item.scale)
			EnemyMotion.sample(model,item.shadow,item.pose,sample,cue,time,_event,connects,
				item.hp == 0,item.mob.get("boss",false),item.species,item.limbs,i,attack)
