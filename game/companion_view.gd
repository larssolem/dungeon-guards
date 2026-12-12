extends Node3D

const Model = preload("res://game/companion_model.gd")
const ROLES := ["wolf","bear","spirit","shade","turret","dragon"]
const HIT := .34
var action_origin := Vector3.ZERO
var action_station := Vector3.ZERO
var figures := {}
var _slots := {}
var _healing: MeshInstance3D
var _shield: MeshInstance3D
var _dismiss := false
var _owner_mark: MeshInstance3D


func _ready() -> void:
	_owner_mark = Model.hoop(self,"ffffff",.43)
	_owner_mark.hide()
	_healing = Model.hoop(self,"74ffba",.31)
	_shield = Model.hoop(self,"83daff",.48)
	_healing.hide()
	_shield.hide()


static func _id(info: Dictionary) -> String:
	return "%d:%s" % [info.owner,info.key]


# Reconstruct directly from the room log, including after skipping actions or
# loading a save. Legacy logs have no summons and use the original combat view.
func seek(events: Array, index: int) -> void:
	_slots.clear()
	_dismiss = false
	if index >= 0 and index < events.size():
		var current: Dictionary = events[index]
		# HUD-only notes may share this action's time. Use the latest HP.
		var last := index
		while last+1 < events.size() and current.has("at") and events[last+1].get("room") == current.get("room") and events[last+1].get("at") == current.at:
			last += 1
		var first := index
		while first > 0 and events[first-1].get("room") == current.get("room") and not events[first-1].has("dismiss_companions"):
			first -= 1
		for i in range(first,last+1):
			var event: Dictionary = events[i]
			for info: Dictionary in event.get("summoned",[]):
				if not info.role in ROLES:
					continue
				var key := _id(info)
				if not _slots.has(key):
					_slots[key] = {"owner":info.owner,"role":info.role,"entry":event.get("at",0),"alive":true}
				_slots[key].cub = info.get("cub",false)
			var hp: Array = event.get("party_hp",[])
			for slot: Dictionary in _slots.values():
				if slot.owner < hp.size() and slot.alive != (hp[slot.owner] > 0):
					slot.alive = not slot.alive
					slot.entry = event.get("at",0)
			if event.get("at") == current.get("at"):
				_dismiss = _dismiss or event.has("dismiss_companions")
	for key in figures.keys():
		if not _slots.has(key) or figures[key].role != _slots[key].role:
			figures[key].free()
			figures.erase(key)
	for key in _slots:
		if not figures.has(key):
			var figure := Model.new(_slots[key].role,_slots[key].owner)
			figures[key] = figure
			add_child(figure)


static func _member(i: int, lead: int, hero: Vector3, party: Array) -> Vector3:
	return hero if i == lead or i >= party.size() else party[i].position


static func _station(home: Vector3, occupied: Array) -> Vector3:
	var best := home
	var clearance := -1.
	for angle in [.88,-.88,0.,1.9,-1.9,PI,2.6,-2.6]:
		var point := home+Vector3.RIGHT.rotated(Vector3.UP,angle)*.88
		var space := 1.
		for other: Vector3 in occupied:
			space = minf(space,other.distance_squared_to(point))
		if space > clearance:
			clearance = space
			best = point
		if space > .61:
			break
	return best


func sample(event: Dictionary, t: float, hero: Vector3, foe: Vector3, party: Array,
		lead: int, fighting: bool, homes: Array = []) -> void:
	action_origin = hero+Vector3.UP
	action_station = hero
	visible = fighting and not figures.is_empty()
	if not visible:
		return
	_healing.hide()
	_shield.hide()
	_owner_mark.hide()
	var active := _id(event.companion) if event.has("companion") else ""
	var occupied := homes.duplicate()
	if occupied.is_empty():
		for i in maxi(1,party.size()):
			occupied.append(_member(i,lead,hero,party))
	var count := occupied.size()
	var clock := float(event.get("at",0))+t
	for key in _slots:
		var slot: Dictionary = _slots[key]
		var figure: Model = figures[key]
		if slot.owner < 0 or slot.owner >= count:
			figure.hide()
			continue
		var home: Vector3 = occupied[slot.owner]
		var station := _station(home,occupied)
		if slot.role == "dragon":
			for corner in [Vector3(-.78,0,1.04),Vector3(-.9,0,-1.02),Vector3(1.1,0,.8)]:
				var clear := true
				for other: Vector3 in occupied:
					if (home+corner).distance_to(other) < .86:
						clear = false
						break
				if clear:
					station = home+corner
					break
		occupied.append(station)
		var age: float = clock-slot.entry
		var entry := smoothstep(.01,.52,age) if slot.alive else 1.
		var size := entry if slot.alive else 1.-smoothstep(HIT,.75,age)
		if _dismiss:
			size *= 1.-smoothstep(.58,.96,t)
		figure.visible = size > .002
		if not figure.visible:
			continue
		var acting: bool = key == active
		if acting or (entry < 1. and not _owner_mark.visible):
			_owner_mark.show()
			_owner_mark.material_override = figure.ring.material_override
			_owner_mark.position = _member(slot.owner,lead,hero,party)+Vector3.UP*.044
			_owner_mark.scale = Vector3.ONE * size
		var attack := smoothstep(0.,HIT,t)*(1.-smoothstep(.4,.93,t)) if acting else 0.
		var direction := station.direction_to(foe)
		# Idle summons do not snap around when a different actor changes target.
		var turn := smoothstep(0.,.16,t)*(1.-smoothstep(.71,.95,t)) if acting else 0.
		var approach := station-home
		var idle_yaw := PI*.5
		if slot.role in ["wolf","shade","bear"]:
			idle_yaw = lerp_angle(atan2(approach.x,approach.z),idle_yaw,entry)
		var yaw := lerp_angle(idle_yaw,atan2(direction.x,direction.z),turn)
		figure.position = station if slot.role == "turret" else home.lerp(station,entry)
		figure.scale = Vector3.ONE * size * (.75 if slot.cub else 1.)
		if slot.role in ["bear","wolf","shade"]:
			var reach := -.38 if slot.role == "shade" else .55
			figure.position = figure.position.lerp(foe-direction*reach,attack)
		figure.pose(clock+slot.owner*.61,entry,attack,t,yaw)
		if acting:
			action_station = station
			action_origin = figure.position+Vector3.UP*.68+Vector3(sin(yaw),0,cos(yaw))*.45
			if slot.role == "spirit":
				action_origin = figure.position+Vector3.UP*(.66+figure.body.position.y)
			_support(event,t,hero,lead,party)


func _support(event: Dictionary, t: float, hero: Vector3, lead: int, party: Array) -> void:
	if t >= .87:
		return
	if event.has("companion_guard") and t > .14:
		var ally := _member(event.companion_guard,lead,hero,party)
		_shield.visible = true
		_shield.position = ally+Vector3.UP*(.26+smoothstep(.14,.87,t))
		_shield.scale = Vector3.ONE*(.01+sin(PI*(t-.14)/.73))
	for index in event.get("companion_healed",{}):
		var patient := _member(int(index),lead,hero,party)
		_healing.visible = true
		_healing.position = action_origin.lerp(patient+Vector3.UP*.44,smoothstep(0.,HIT,t))
		_healing.position.y += .85*smoothstep(HIT,.87,t)
		_healing.scale = Vector3.ONE*(.21+sin(PI*t/.87))
