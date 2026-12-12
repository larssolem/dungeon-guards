extends SceneTree

const Life = preload("res://game/party_life.gd")
const Motion = preload("res://game/party_motion.gd")
const Models = preload("res://game/models.gd")

var _errors := 0
var _drift := 0.


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_errors += 1
		push_error(message)


func _run() -> void:
	var events := [
		{"at":0,"room":"entrance","party_hp":[1,2,3,4]},
		{"at":2,"room":"hall","party_hp":[1,0,3,4]},
		{"at":2,"room":"hall","party_hp":[1,0,0,4]},
		{"at":6,"room":"goal","party_hp":[1,0,0,4]},
		{"at":8,"room":"goal","party_hp":[1,0,3,4]},
	]
	_expect(Life.sample(events,2,2.29)[1].is_empty(),"Early fall")
	_expect(is_equal_approx(Life.sample(events,2,2.62)[1].down,.5),"Missed fall")
	var later := Life.sample(events,3,6.)
	_expect(later[1].room == "hall" and later[2].down == 1.,"Bodies followed the party")
	var rise := Life.sample(events,4,8.62)
	_expect(rise[1].dead and not rise[2].dead and is_equal_approx(rise[2].down,.5),"Wrong revival")
	_expect(Life.sample(events,4,9.)[2].is_empty(),"Revival did not finish")
	_expect(Life.sample(events,3,6.) == later,"Seek changed death state")
	_expect(Life.sample([{"room":"goal","at":0,"party_hp":[0]}],0,0.)[0].down == 1.,"Rest replay")
	_expect(Life.sample([{}],0,0.).is_empty(),"Legacy event")
	var same_time := events.slice(0,3)
	same_time.append({"at":2,"room":"hall","party_hp":[1,2,0,4]})
	_expect(Life.sample(same_time,3,2.4)[1].is_empty(),"False revival inside one timestamp")
	var players := []
	for build in ["fighter","rogue","warden","medic"]:
		var model := Models.instance(build)
		root.add_child(model)
		players.append(model.find_child("AnimationPlayer",true,false))
	for slot in players.size():
		_check_pose(players[slot],slot)
	_check_switch(players[0])
	_expect(_drift < .002,"Idle feet moved by %f m" % _drift)
	print("Party life, four heroes over 30s at 60 Hz. Maximum idle ankle drift %.6f m. Errors %d" % [_drift,_errors])
	quit(1 if _errors else 0)


func _check_pose(player: AnimationPlayer, slot: int) -> void:
	var rig := player.get_parent().find_child("Skeleton3D",true,false) as Skeleton3D
	var head := rig.find_bone("head")
	var feet := [rig.find_bone("foot.L"),rig.find_bone("foot.R")]
	var planted := []
	var first: Transform3D
	var previous: Transform3D
	var max_step := 0.
	var movement := 0.
	for frame in 1801:
		Motion.idle(player,slot,frame/60.)
		var pose := rig.get_bone_global_pose(head)
		if frame == 0:
			first = pose
		else:
			max_step = maxf(max_step,previous.origin.distance_to(pose.origin))
			movement = maxf(movement,first.origin.distance_to(pose.origin))
		previous = pose
		for i in 2:
			var foot := rig.get_bone_global_pose(feet[i]).origin
			if frame == 0:
				planted.append(foot)
			_drift = maxf(_drift,foot.distance_to(planted[i]))
	_expect(max_step < .01 and movement > .02,"Frozen or jerky idle for slot %d" % slot)
	Motion.fall(player,slot,30.,0.)
	_expect(previous.is_equal_approx(rig.get_bone_global_pose(head)),"Fall starts with a jump")
	Motion.fall(player,slot,30.64,1.)
	var fallen := rig.get_bone_global_pose(head)
	_expect(fallen.origin.y < .42 and fallen.origin.y > .06,"Head height %f after fall" % fallen.origin.y)
	Motion.fall(player,slot,90.,1.)
	_expect(fallen.is_equal_approx(rig.get_bone_global_pose(head)),"Body did not settle")
	Motion.idle(player,slot,0.)
	_expect(first.is_equal_approx(rig.get_bone_global_pose(head)),"Rewind did not restore idle")


func _check_switch(player: AnimationPlayer) -> void:
	var rig := player.get_parent().find_child("Skeleton3D",true,false) as Skeleton3D
	var head := rig.find_bone("head")
	var poses := []
	for slot in 4:
		Motion.idle(player,slot,11.1)
		var pose := rig.get_bone_global_pose(head)
		for other: Transform3D in poses:
			_expect(not pose.is_equal_approx(other),"Party idles in sync")
		poses.append(pose)
		Motion.perform(rig,"strike",.35)
		Motion.blend_idle(player,rig,0.,slot,11.1)
		_expect(pose.is_equal_approx(rig.get_bone_global_pose(head)),"Active hero lost idle phase")
