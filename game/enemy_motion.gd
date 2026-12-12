extends RefCounted

# Local +Z faces the attacker. Sample everything from cue time so seeking into
# a replay or skipping the preceding hit produces the same pose and shadow.
const CONTACT := .34
const REMOVE := 1.36
const FLYERS := ["wisp","bat","raven","drake","sprite","gargoyle"]


static func display_hp(before: int, after: int, cue: String, time: float) -> int:
	return before if cue == "hero_attack" and time < CONTACT and before >= 0 else after


static func visible_at(hp: int, cue: String, time: float) -> bool:
	return hp != 0 or (cue == "hero_attack" and time < REMOVE)


static func sample(model: Node3D, shadow: MeshInstance3D, pose: AnimationPlayer, play: Callable,
		cue: String, time: float, event: Dictionary, connects: bool, dead: bool,
		boss := false, species := "cave_rat", limbs := [], index := 0, attack := 0.0) -> void:
	var airborne := species in FLYERS
	var upright := species in ["golem","treant","wisp","sprite"]
	var plated := species in ["spider","crab"]
	var elapsed := time - CONTACT
	var struck: bool = cue == "hero_attack" and elapsed >= 0 and not event.get("immune",false)
	var blocked: bool = struck and event.get("ward_absorbed",event.get("blocked",0)) > 0
	var hurt: bool = struck and connects and event.get("damage",1) > 0
	var critical: bool = hurt and event.get("critical",false)
	var brace := smoothstep(0,.07,elapsed) * (1.0 - smoothstep(.10,.31,elapsed)) if blocked else 0.0
	var recoil := smoothstep(0,.10,elapsed) if hurt else 0.0
	if not dead:
		recoil *= 1.0 - smoothstep(.13,.58 if critical else .42,elapsed)
	var push := recoil * (.26 if critical else (.065 if blocked else .125)) * (.56 if boss else 1.0)
	var fall := smoothstep(.09,.61 if boss else .49,elapsed) if dead else 0.0
	var base := model.position
	var face := model.basis.orthonormalized()
	var scale_factor := model.scale.x
	var pitch := brace * .115 - push * (1.0 - fall)
	model.position -= face.z * push
	if pose:
		if dead and elapsed >= 0:
			play.call(pose,"fall",elapsed * (.92 if boss else 1.12))
		elif hurt and elapsed < .62:
			play.call(pose,"recoil",elapsed)
		elif cue in ["enemy_attack","special"] and time < .95:
			play.call(pose,"strike",time)
		else:
			play.call(pose,"idle",fposmod(time + index * .25,1.3))
		model.basis = face * Basis(Vector3.RIGHT,pitch) * scale_factor
	else:
		var sway := sin(time * (6 if airborne else 4) + index) * (1.0 - fall)
		var bank := clampf(angle_difference(model.global_rotation.y,-1.03),-1.45,1.45) if airborne else 0.0
		for limb: Node3D in limbs:
			var side := -1 if limb.name.begins_with("WingL") else 1
			var phase := float(String(limb.name).right(1).to_int()%2)*PI
			if airborne:
				limb.rotation.z = side * lerpf(sin(time*12 + index)*.54,-.32,fall)
			else:
				limb.rotation.z = side * fall * .92 if plated else 0.0
				limb.rotation.x = (side * sin(time*5 + phase)*.15 - .73*attack) * (1.0 - fall)
		var rise := (.14 if airborne else .023) * sway + .22 * attack
		var roll := 0.0
		if airborne and not upright:
			# Drop the elevated body first, leaving its wings spread on the floor.
			bank *= 1.0 - fall
			var drop := .315 if species == "raven" else (.40 if species == "drake" else .48)
			rise -= drop * scale_factor * fall
			pitch -= .33 * fall
		elif upright:
			pitch -= 1.42 * fall
			bank *= 1.0 - fall
			rise += (.35 if airborne else .18) * scale_factor * fall
		elif plated:
			# Fold the legs and settle the shell on its belly.
			rise -= .135 * scale_factor * fall
			pitch -= .05 * fall
		else:
			# Roll away from the curved tail of the rat and beaver.
			roll = 1.32 * fall
			var support := .36
			if species in ["cave_rat","beaver"]:
				support = .33
			elif species in ["beetle","imp","slug","mushroom","toad"]:
				support = .52
			elif species == "snake":
				support = .39
			rise += support * scale_factor * fall
		pitch += -.22 * attack if attack > 0 else .032 * sway
		model.position.y += rise
		model.basis = face * Basis(Vector3.RIGHT,pitch) * Basis(Vector3.UP,bank) * Basis(Vector3.BACK,roll) * scale_factor

	# Direct encounters parent the plane to the model. Packs use a sibling.
	# In both cases the plane must follow translation, never the rolling body.
	var footprint := 1.38 if boss else 1.0
	var stretch := 1.0 + fall * (.85 if pose else .38)
	var ground := Vector3(0,.014,-push - fall * (.62 if pose else (.65 if upright else 0.0)) * scale_factor)
	if not (pose or upright or airborne or plated):
		ground.x -= .34 * scale_factor * fall
	var plane := Basis.from_scale(Vector3(footprint,1,footprint * stretch))
	if shadow.get_parent() == model:
		var floor_transform := Transform3D(face,base)
		shadow.transform = model.transform.affine_inverse() * floor_transform * Transform3D(plane * scale_factor,ground)
	else:
		shadow.transform = Transform3D(plane,ground)
