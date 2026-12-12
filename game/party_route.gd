extends RefCounted

# Each lane is sampled at the same times. Distance along that lane, not the
# expedition clock, determines stride and the world positions of footprints.
var points := PackedVector3Array()
var lengths := PackedFloat32Array()
var total := 0.0


func bake() -> void:
	lengths.append(0.)
	for i in range(1,points.size()):
		total += points[i-1].distance_to(points[i])
		lengths.append(total)


func traveled(progress: float) -> float:
	var frame := clampf(progress,0,1)*(points.size()-1)
	var i := mini(floori(frame),points.size()-2)
	return lerpf(lengths[i],lengths[i+1],frame-i)


func at(meters: float) -> Vector3:
	if meters <= 0:
		return points[0]
	if meters >= total:
		return points[-1]
	var i := lengths.bsearch(meters)
	return points[i-1].lerp(points[i],inverse_lerp(lengths[i-1],lengths[i],meters))


func heading(meters: float) -> Vector3:
	var forward := at(meters+.36)-at(meters-.36)
	forward.y = 0
	return forward.normalized() if forward.length_squared() > .000001 else Vector3.RIGHT


func footprint(meters: float, lateral: float) -> Vector3:
	return at(meters)+Vector3.UP.cross(heading(meters))*lateral


# Hold the stance foot at the midpoint of its step. The swinging foot
# travels between adjacent contacts, including through changes of heading.
func feet(rig: Skeleton3D, meters: float, step_size: float, lift: float) -> void:
	var step := meters/step_size
	var index := floori(step)
	var u := step-index
	var middle := (index+.5)*step_size
	var scale_factor := rig.global_basis.z.length()
	var positions := []
	for side in [0,1]:
		var hip := rig.get_bone_rest(rig.find_bone("leg.L" if side == 0 else "leg.R")).origin
		var lateral := (hip.x+signf(hip.x)*.035)*scale_factor
		var anchor := footprint(middle,lateral)
		if side != index%2:
			anchor = footprint(middle-step_size,lateral).lerp(footprint(middle+step_size,lateral),smoothstep(0,1,u))
			anchor.y += lift*scale_factor
		positions.append(rig.global_basis.inverse()*(anchor-at(meters)))
	preload("res://game/party_motion.gd").place_feet(rig,positions)
