extends RefCounted

const Motion = preload("res://game/party_motion.gd")
const Route = preload("res://game/party_route.gd")

# Stable slots around the target. Never use the currently displayed actor as
# the front: the renderer switches that model on every turn.
static func melee(build: String, person := {}) -> bool:
	return Motion.action(build,"hero_attack",{},person) == "strike"


static func offset(team: Array, front: int, actor: int, radius: float) -> Vector3:
	var fighters := []
	var support := []
	for i in team.size():
		var row := fighters if melee(team[i].build,team[i]) else support
		if i == front:
			row.push_front(i)
		else:
			row.append(i)
	if actor in support:
		var slot := support.find(actor)
		if support.size() >= 3:
			return [Vector3(-2.5,0,-1.08),Vector3(-2.5,0,1.12),Vector3(-4.36,0,-1.38),Vector3(-4.36,0,1.33)][slot]
		return Vector3(-3.0-.42*(slot%2),0,[-.85,.85][slot])
	var angle := 0.
	if fighters.size() == 2:
		angle = [0.,-.95][fighters.find(actor)]
	elif fighters.size() == 3:
		angle = [0.,-.95,.95][fighters.find(actor)]
	elif fighters.size() == 4:
		angle = [-.39,.39,-1.17,1.17][fighters.find(actor)]
	var build: String = team[actor].build if actor < team.size() else "fighter"
	var reach := .78 if build in ["rogue","monk","medic"] else .91
	return Vector3(-cos(angle),0,sin(angle))*(radius+reach)


# Move between an actor's own attack targets during the intervening turns.
# Seeking directly to any event must give the same path and footholds.
static func targets(events: Array, index: int, actor: int, room: String, fallback: int) -> Array:
	var previous := {}
	var upcoming := {}
	for i in range(index,-1,-1):
		var e: Dictionary = events[i]
		if e.room != room:
			break
		if _strike(e,actor):
			previous = e
			break
	for i in range(index+1,events.size()):
		var e: Dictionary = events[i]
		if e.room != room:
			break
		if _strike(e,actor):
			upcoming = e
			break
	var first: int = previous.get("foe",upcoming.get("foe",fallback))
	var last: int = upcoming.get("foe",first)
	return [first,last,float(previous.get("at",0))+.56,float(upcoming.get("at",0))]


static func _strike(e: Dictionary, actor: int) -> bool:
	return e.get("actor",-1) == actor and e.get("cue") == "hero_attack" and e.get("foe") is int and not e.has("extra") and not e.has("rune") and not e.has("companion")


static func path(start: Vector3, finish: Vector3, party: Array, actor: int) -> Route:
	var line := Route.new()
	var middle := start.lerp(finish,.5)
	for i in party.size():
		if i == actor:
			continue
		var near := Geometry3D.get_closest_point_to_segment(party[i],start,finish)
		if near.distance_to(party[i]) < .78:
			middle.x = minf(middle.x,party[i].x-1.12)
	var control := middle*2.-start.lerp(finish,.5)
	for i in 25:
		var t := i/24.
		line.points.append(start.lerp(control,t).lerp(control.lerp(finish,t),t))
	line.bake()
	return line
