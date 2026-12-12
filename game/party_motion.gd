extends RefCounted

const Models = preload("res://game/models.gd")


static func weapon_style(build: String, person: Dictionary) -> String:
	if not Models.Characters.CLASSES.has(build):
		return "strike"
	var kit := Models.weapon(build,person)
	match kit:
		"hunter_bow": return "draw"
		"lyre": return "lyre"
		"rune_staff": return "cast"
		"flask": return "throw"
	return "strike"


static func action(build: String, cue: String, event: Dictionary, person := {}) -> String:
	# Use the discipline actually released, including one from a secondary class.
	var key: String = event.get("discipline","")
	if key in ["fighter","monk","paladin","barbarian"]:
		return "heavy" if key == "barbarian" else "strike"
	if not key.is_empty() or event.get("move","").begins_with("ascend_"):
		return "cast"
	match cue:
		"treatment": return "heal"
		"rune_ward","cover": return "guard"
		"open": return "cast" if event.get("move") != "breach" else "heavy"
		"enemy_attack","hazard":
			return "guard" if event.get("blocked",0) > 0 and event.get("damage",0) == 0 else ""
		"hero_attack":
			if event.has("extra"):
				return "signal"
			if event.has("rune") or event.get("move") == "smite":
				return "cast"
			var style := weapon_style(build,person)
			if style != "strike":
				return "cast" if style == "lyre" else style
			return "heavy" if event.get("heavy",false) else "strike"
	return ""


# Each frame starts from the sampled idle/strike clip. Blend in local joint
# rotations so a replay seek produces the same pose as continuous playback.
static func _joint(rig: Skeleton3D, bone: String, degrees: Vector3, weight: float) -> void:
	var i := rig.find_bone(bone)
	if i < 0 or weight <= 0:
		return
	var goal := Quaternion.from_euler(degrees * (PI / 180.0))
	rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(goal,weight))


# Pose pairs describe wind-up and contact in local degrees. Body, right arm,
# right elbow, left arm and left elbow use the same skeleton across origins.
const RELEASES := {
	"fighter":[[Vector3(5,-35,0),Vector3(-50,-15,28),-90,Vector3(-70,15,-12),-30],
		[Vector3(25,22,0),Vector3(-114,4,0),-4,Vector3(-17,0,-40),-67]],
	"rogue":[[Vector3(26,18,10),Vector3(-54,0,62),-8,Vector3(-69,0,-8),-60],
		[Vector3(34,-32,-14),Vector3(-25,24,-28),-83,Vector3(-88,0,-54),-21]],
	"warden":[[Vector3(-13,2,0),Vector3(-45,0,70),-41,Vector3(-15,0,-35),-46],
		[Vector3(1,11,-7),Vector3(-17,50,-18),-109,Vector3(-60,5,-8),-30]],
	"medic":[[Vector3(30,-10,0),Vector3(-54,0,12),-20,Vector3(-34,0,-25),-33],
		[Vector3(3,10,5),Vector3(-132,0,19),-21,Vector3(-62,0,-39),-39]],
	"runecaster":[[Vector3(-15,-32,-9),Vector3(-164,0,17),-15,Vector3(-115,0,-55),-31],
		[Vector3(21,30,6),Vector3(-73,9,5),-9,Vector3(-70,0,-31),-15]],
	"ranger":[[Vector3(6,-20,0),Vector3(-26,41,-12),-128,Vector3(-20,0,-15),-36],
		[Vector3(8,30,0),Vector3(-102,-6,24),-5,Vector3(22,0,-16),-23]],
	"skald":[[Vector3(5,-32,0),Vector3(-74,0,11),-49,Vector3(-29,13,-44),-82],
		[Vector3(-8,25,5),Vector3(-42,0,85),-9,Vector3(-49,0,-27),-65]],
	"alchemist":[[Vector3(-9,-15,0),Vector3(-90,0,38),-67,Vector3(-62,0,0),-63],
		[Vector3(17,24,12),Vector3(-81,39,17),-9,Vector3(9,0,-28),-22]],
	"barbarian":[[Vector3(-22,-38,-10),Vector3(-157,0,26),-51,Vector3(-140,0,2),-47],
		[Vector3(41,27,11),Vector3(-78,12,4),-5,Vector3(-59,0,-19),-17]],
	"druid":[[Vector3(-5,-48,12),Vector3(-98,0,62),-16,Vector3(-153,0,-12),-25],
		[Vector3(17,43,-12),Vector3(-54,0,57),-26,Vector3(-77,0,-72),-10]],
	"paladin":[[Vector3(12,30,0),Vector3(-118,0,6),-18,Vector3(-77,0,-10),-21],
		[Vector3(5,-29,0),Vector3(-95,0,28),-10,Vector3(-28,0,-70),-45]],
	"monk":[[Vector3(8,-35,0),Vector3(-20,6,13),-97,Vector3(-77,0,0),-20],
		[Vector3(10,24,0),Vector3(-103,0,0),-3,Vector3(-22,0,-14),-109]],
	"necromancer":[[Vector3(4,0,0),Vector3(-71,0,52),-11,Vector3(-71,0,-52),-11],
		[Vector3(23,0,0),Vector3(-24,21,-9),-98,Vector3(-24,-21,9),-98]],
	"sorcerer":[[Vector3(-18,0,0),Vector3(-96,0,55),-65,Vector3(-96,0,-55),-65],
		[Vector3(16,0,0),Vector3(-93,10,-12),-8,Vector3(-93,-10,12),-8]],
	"inquisitor":[[Vector3(-10,12,0),Vector3(-160,0,7),-6,Vector3(-7,0,-6),-20],
		[Vector3(10,15,0),Vector3(-59,0,7),-5,Vector3(-5,0,-9),-19]],
	"inventor":[[Vector3(34,17,0),Vector3(-80,0,9),-35,Vector3(-39,0,-7),-39],
		[Vector3(27,-11,0),Vector3(-28,0,4),-89,Vector3(-58,0,-10),-17]],
	"medium":[[Vector3(19,0,0),Vector3(-40,4,-9),-68,Vector3(-40,-4,9),-68],
		[Vector3(-16,0,0),Vector3(-12,0,101),-12,Vector3(-12,0,-101),-12]],
}


static func _release(rig: Skeleton3D, key: String, t: float, weight: float) -> void:
	var poses: Array = RELEASES[key]
	var u := smoothstep(.25 if key == "monk" else .15,.34,t)
	var body: Vector3 = poses[0][0].lerp(poses[1][0],u)
	_joint(rig,"body",body,weight)
	_joint(rig,"head",-body*.61,weight)
	for side in ["R","L"]:
		var i := 1 if side == "R" else 3
		var arm: Vector3 = poses[0][i].lerp(poses[1][i],u)
		if key == "inventor" and i == 1:
			arm += Vector3(cos(t*17.),0,sin(t*17.))*21.
		if key == "skald" and i == 1:
			arm.z += sin(t*24.)*17.
		_joint(rig,"arm."+side,arm,weight)
		_joint(rig,"fore."+side,Vector3(lerpf(poses[0][i+1],poses[1][i+1],u),0,0),weight)
	if key in ["rogue","medic","inventor"]:
		rig.set_bone_pose_position(0,Vector3.DOWN*leg_length(rig)*weight*(.21 if key=="inventor" else .13))
		for side in ["L","R"]:
			_plant(rig,side,0.,0.,0.)


static func perform(rig: Skeleton3D, style: String, t: float, event := {}) -> void:
	var ready := smoothstep(0,.15,t)
	var release := smoothstep(.16,.35,t)
	var hold := ready * (1.0-smoothstep(.48,.92,t))
	var follow := release * (1.0-smoothstep(.42,.87,t))
	if RELEASES.has(event.get("discipline","")):
		_release(rig,event.discipline,t,hold)
		return
	match style:
		"draw":
			_joint(rig,"body",Vector3(4,-26,0),hold)
			_joint(rig,"head",Vector3(-4,25,0),hold)
			_joint(rig,"arm.L",Vector3(-86,37,-5),hold)
			_joint(rig,"fore.L",Vector3(-7,0,0),hold)
			_joint(rig,"arm.R",Vector3(-48,-35,59),hold)
			_joint(rig,"fore.R",Vector3(-92,52,-12),hold*(1.0-.76*release))
		"cast","heal","signal":
			var healing := style == "heal"
			for side in [-1,1]:
				if style == "signal" and side < 0:
					continue
				var suffix := ".L" if side < 0 else ".R"
				var spread := 36.0 if healing else 13.0
				_joint(rig,"arm"+suffix,Vector3(lerpf(-34,-104,release),0,side*spread),hold)
				_joint(rig,"fore"+suffix,Vector3(lerpf(-87,-14,release),0,-side*9),hold)
			_joint(rig,"body",Vector3(-8 if healing else 18,0,0),follow)
			_joint(rig,"head",Vector3(3 if healing else -13,0,0),follow)
		"guard":
			_joint(rig,"body",Vector3(19,-33,0),hold)
			_joint(rig,"head",Vector3(-15,30,0),hold)
			_joint(rig,"arm.L",Vector3(-65,38,-10),hold)
			_joint(rig,"fore.L",Vector3(-54,26,3),hold)
			_joint(rig,"fore.R",Vector3(-80,0,-25),hold)
		"throw":
			_joint(rig,"arm.R",Vector3(-142,-15,42),ready*(1.0-release))
			_joint(rig,"arm.R",Vector3(-94,0,5),follow)
			_joint(rig,"fore.R",Vector3(-5,0,0),follow)
		"strike","heavy":
			var power := 1.0 if style == "heavy" else .62
			_joint(rig,"body",Vector3(7,-32,0),ready*(1.0-release)*power)
			_joint(rig,"arm.R",Vector3(-139,-12,32),ready*(1.0-release)*power)
			_joint(rig,"body",Vector3(26,36,-6),follow*power)
			_joint(rig,"arm.R",Vector3(-92,18,2),follow*power)


# The party rigs share a neutral, Y-up skeleton. The ankle pivot is 10.7 cm
# above the sole, but the hip height varies substantially between origins.
const ANKLE := .107


static func leg_length(rig: Skeleton3D) -> float:
	return rig.get_bone_rest(rig.find_bone("leg.L")).origin.y - ANKLE


# Solve the two links in the plane through hip, ankle and forward knee.
# Use rest vectors rather than assuming the shin points straight down.
static func _plant(rig: Skeleton3D, side: String, forward: float, lift: float, spread: float) -> void:
	var thigh := rig.find_bone("leg."+side)
	var shin := rig.find_bone("calf."+side)
	var boot := rig.find_bone("foot."+side)
	var upper := rig.get_bone_rest(shin).origin
	var lower := rig.get_bone_rest(boot).origin
	var hip := rig.get_bone_rest(thigh).origin + rig.get_bone_pose_position(0)
	var target := Vector3(signf(hip.x)*spread,ANKLE+lift-hip.y,forward)
	var axis := target.normalized()
	var bend := Vector3.BACK.slide(axis).normalized()
	var along := (upper.length_squared()-lower.length_squared()+target.length_squared())/(2*target.length())
	var knee := axis*along + bend*sqrt(maxf(0,upper.length_squared()-along*along))
	var a := Quaternion(upper.normalized(),knee.normalized())
	var b := Quaternion(lower.normalized(),(target-knee).normalized())
	rig.set_bone_pose_rotation(thigh,a)
	rig.set_bone_pose_rotation(shin,a.inverse()*b)
	rig.set_bone_pose_rotation(boot,b.inverse())


static func walk(rig: Skeleton3D, phase: float, stride: float, sneaking: bool, straight := true) -> void:
	var length := leg_length(rig)
	var step := fposmod(phase*2,1.0)
	var swing := sin(PI*step)
	var height := length*(.12 if sneaking else .17)*swing*swing
	# The planted ankle moves back at exactly the model's forward speed.
	# The other foot eases between contacts with matching endpoint velocities.
	var planted := stride*(.25-.5*step)
	var airborne := planted+stride*(smoothstep(0,1,step)-.5)
	var drop := length*((.16 if sneaking else .11)-.055*swing*swing)
	rig.set_bone_pose_position(0,Vector3(0,-drop,0))
	if straight:
		_plant(rig,"L" if phase < .5 else "R",planted,0,.035)
		_plant(rig,"R" if phase < .5 else "L",airborne,height,.035)
	if sneaking:
		var body := rig.find_bone("body")
		rig.set_bone_pose_rotation(body,Quaternion(Vector3.RIGHT,.19)*rig.get_bone_pose_rotation(body))


static func place_feet(rig: Skeleton3D, targets: Array) -> void:
	var root := rig.get_bone_pose_position(0)
	var length := leg_length(rig)
	for i in 2:
		var hip := rig.get_bone_rest(rig.find_bone("leg.L" if i == 0 else "leg.R")).origin
		var offset: Vector3 = targets[i]-hip
		var horizontal := offset.x*offset.x+offset.z*offset.z
		var vertical := sqrt(maxf(0.,length*length-horizontal))
		root.y = minf(root.y,maxf(-length*.32,vertical+targets[i].y-length))
	rig.set_bone_pose_position(0,root)
	for i in 2:
		var side := "L" if i == 0 else "R"
		var x := rig.get_bone_rest(rig.find_bone("leg."+side)).origin.x
		var target: Vector3 = targets[i]
		_plant(rig,side,target.z,target.y,(target.x-x)*signf(x))


static func lunge(rig: Skeleton3D, travel: float, progress: float) -> void:
	# One step into the strike, then the same step back. The back foot
	# stays planted and the torso follows the leading boot.
	var length := leg_length(rig)
	var advance := minf(travel,.23*length)
	var stride := advance*progress
	var lift := .14*length*pow(sin(PI*progress),2)
	var rest := length*.28
	var spread := length*.128
	var drop := lerpf(.057,.16,progress)
	rig.set_bone_pose_position(0,Vector3.DOWN*length*drop)
	_plant(rig,"L",rest+stride,lift,spread)
	_plant(rig,"R",-rest-stride,0,spread)


static func _clip(player: AnimationPlayer, clip: StringName, phase: float) -> Skeleton3D:
	if not player.has_meta("walk_rig"):
		player.set_meta("walk_rig",player.get_parent().find_child("Skeleton3D",true,false))
	if player.assigned_animation != clip:
		player.play(clip)
		player.advance(0.)
		player.pause()
	player.seek(phase*player.get_animation(clip).length,true)
	return player.get_meta("walk_rig") as Skeleton3D


# Use the expedition clock and party slot even when the actor switches
# between the lead model and a formation model.
static func idle(player: AnimationPlayer, slot: int, elapsed: float) -> void:
	var phase := fposmod(elapsed/(3.06+.23*slot)+.37*slot,1.)
	var rig := _clip(player,"idle",phase)
	if not rig:
		return
	var length := leg_length(rig)
	var breath := -cos(TAU*phase)
	var sway := sin(elapsed*(.91+.08*slot)+2.12*slot)
	var shift := length*.051*sway
	rig.set_bone_pose_position(0,Vector3(shift,length*(-.083+.012*breath),0))
	_plant(rig,"L",length*.28,0,length*.128+shift)
	_plant(rig,"R",-length*.28,0,length*.128-shift)
	var glance := sin(elapsed*(.79+.07*slot)+1.41*slot)
	var look := signf(glance)*smoothstep(.69,.97,absf(glance))
	var ready := smoothstep(.43,.98,sin(elapsed*(1.27-.09*slot)+2.66*slot))
	# Add small local turns to the authored stance and weapon grip.
	_turn_joint(rig,"body",Vector3(.028*breath,.051*look,-.048*sway))
	_turn_joint(rig,"head",Vector3(-.02*breath,.25*look,.032*sway))
	_turn_joint(rig,"arm.R",Vector3(-.09*ready,0,.038*ready))
	_turn_joint(rig,"fore.R",Vector3(-.19*ready,0,0))


static func _turn_joint(rig: Skeleton3D, bone: String, radians: Vector3) -> void:
	var i := rig.find_bone(bone)
	rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i)*Quaternion.from_euler(radians))


# The authored backward fall begins in the base stance. Blend the opening
# frames with this slot's actual stance. A revival samples the same path back.
static func fall(player: AnimationPlayer, slot: int, elapsed: float, down: float) -> void:
	var rig := _clip(player,"fall",down)
	if not rig:
		return
	if down < .22:
		blend_idle(player,rig,smoothstep(0,.22,down),slot,elapsed)
	else:
		var relax := smoothstep(.43,.83,down)
		_joint(rig,"body",Vector3(0,0,0),relax)
		_joint(rig,"head",Vector3(3,28,0),relax)


static func blend_idle(player: AnimationPlayer, rig: Skeleton3D, weight: float, slot: int, elapsed: float) -> void:
	var root := rig.get_bone_pose_position(0)
	var rotations := []
	for i in rig.get_bone_count():
		rotations.append(rig.get_bone_pose_rotation(i))
	idle(player,slot,elapsed)
	for i in rig.get_bone_count():
		rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(rotations[i],weight))
	rig.set_bone_pose_position(0,rig.get_bone_pose_position(0).lerp(root,weight))
