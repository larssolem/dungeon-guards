extends SceneTree

const Characters = preload("res://game/characters.gd")
const Options = preload("res://game/build_options.gd")
const Expedition = preload("res://game/expedition.gd")
const Techniques = preload("res://game/techniques.gd")
const Effects = preload("res://game/combat_effects.gd")
const Profile = preload("res://game/profile_store.gd")
const Models = preload("res://game/models.gd")
const Bestiary = preload("res://game/bestiary.gd")
const Main = preload("res://game/main.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _state() -> Dictionary:
	return {"used":{}, "opening":0, "ward":0, "chill":0, "shaken":-1}


func _check_party_effects() -> void:
	var party := [Characters.example("warden"), Characters.example("rogue")]
	var sheets: Array[Dictionary] = []
	for hero: Dictionary in party:
		var sheet := Expedition.stats(hero.build, 1, [], hero.background, hero)
		sheet.strike = 100
		sheets.append(sheet)
	sheets[0].technique = "brace"
	sheets[0].move = "cover"
	sheets[0].role = "front"
	sheets[1].move = "open"
	var hp: Array[int] = [1000, 1000]
	var enemy := {"name":"Heks", "trait":"curse", "armor":0, "strike":100, "bonus":3, "die":4, "hp":10000}
	var events: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	Expedition._fight(events, rng, sheets, enemy, hp, hp.duplicate(), party, false, 10)
	_check(events[0].get("party_effects") == {"front":0, "ward":3}, "ward belongs to the front")
	_check(events[3].get("party_effects") == {"front":0, "ward":3, "opening":2}, "opening coexists with ward")
	_check(events[4].get("party_effects") == {"opening":2, "shaken":0}, "enemy consumes ward and inflicts shaken")
	_check(events[5].has("medicine_degree") and events[5].party_effects == events[4].party_effects, "treatment preserves attack effects")
	_check(events[6].get("party_effects") == {"opening":1}, "strike consumes shaken and one shared charge")
	_check(not events.back().has("party_effects"), "fight effects expire before travel")


func _run() -> void:
	_check_party_effects()
	var hp: Array[int] = [4,10]
	var maximum: Array[int] = [18,17]
	_check(Techniques.ALL.size() == 51, "technique count")
	for id in Techniques.ALL:
		var tech: Dictionary = Techniques.ALL[id]
		var hero := Characters.example(tech.build)
		hero.technique = id
		_check(Techniques.active(hero,tech.level) == id and Techniques.active(hero,tech.level-1).is_empty(), id + " level")
		hero.build = "fighter" if hero.build != "fighter" else "rogue"
		_check(Techniques.active(hero,20).is_empty(), id + " wrong class")
		var state := _state()
		hp[0] = 4
		_check(not Techniques.hit(state,0,id,0,50,hp,maximum).has("technique"), "miss")
		var result := Techniques.hit(state,0,id,2,50,hp,maximum)
		_check(result.technique == id and result.damage == 2 + int(tech.get("damage",0)), id + " hit")
		for key in ["ward","chill","opening","mark"]:
			_check(state.get(key,0) == tech.get(key,0), id + key)
		_check(hp[0] == 4 + int(tech.get("heal",0)), id + " recovery")
		_check(Techniques.hit(state,0,id,2,50,hp,maximum) == {"damage":2}, id + " once")
	var marked := _state()
	Techniques.hit(marked,0,"falcon_eye",3,50,hp,maximum)
	_check(Techniques.hit(marked,1,"detonate",3,50,hp,maximum).damage == 18, "consume mark and exploit")
	_check(Techniques.hit(marked,1,"",2,50,hp,maximum).damage == 2, "no second combo")
	var chilled := _state()
	Techniques.hit(chilled,0,"dust",3,50,hp,maximum)
	_check(Techniques.hit(chilled,1,"shatter",2,50,hp,maximum).damage == 10, "shatter")
	_check(Expedition._choose_rune(["sigil"],[],hp,maximum,1) == "sigil", "replace weaker ward")
	_check(Expedition._choose_rune(["sigil"],[],hp,maximum,3).is_empty(), "keep stronger ward")
	_test_spells(maximum)
	for id in Characters.CLASSES.keys() + Bestiary.ALL.keys():
		var model := Models.instance(id)
		if not Bestiary.ALL.get(id,{}).get("beast",false):
			_check_skin(model,id)
			var pose := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
			for clip in ["idle","walk","recoil","strike","fall"]:
				_check(pose != null and pose.has_animation(clip), id + " " + clip)
		model.free()
	_test_roster()
	await _test_motion()
	_test_book_and_sound()
	print("Ability, model and sound checks: %d failures" % failures)
	quit(int(failures > 0))


func _test_spells(maximum: Array[int]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 178
	var party := [Characters.example("runecaster"), Characters.example("warden")]
	var visual := Effects.new()
	root.add_child(visual)
	var models: Array[Node3D] = [Node3D.new(),Node3D.new()]
	models[1].position = Vector3.RIGHT
	_check(Options.SPELLS.size() == 252 and Effects.SPELL_COLORS.size() == Options.SPELLS.size(), "spell count")
	for id in Options.SPELLS:
		var spell: Dictionary = Options.SPELLS[id]
		var level := int(spell.get("rank",1))*2-1
		var sheet := Expedition.stats("runecaster",level,[],"scribe",{"spell_a":id})
		_check(sheet.spells.has(id) and Effects.SPELL_COLORS.has(id), id + " spell slot")
		if level > 1:
			_check(Expedition.stats("runecaster",level-1,[],"scribe",{"spell_a":id}).spells.is_empty(), id + " locked")
		var events: Array[Dictionary] = []
		var hp: Array[int] = [1,3]
		sheet.spell_attack = 100
		var state := _state()
		state.camp = {"resonance":3}
		var remaining := Expedition._cast_rune(events,rng,sheet,{"armor":0},200,hp,maximum,party,0,id,state)
		var event := events.back() as Dictionary
		match spell.kind:
			"attack":
				_check(event.damage > 0 and remaining == 200-event.damage, id + " damage")
				_check(state.chill == spell.get("chill",0) and state.get("mark",0) == spell.get("mark",0), id + " rider")
			"ward": _check(state.ward == spell.amount and event.ward == state.ward, id + " ward")
			"heal": _check(hp[0] > 1 and (hp[1] > 3) == spell.get("group",false), id + " heal")
		for t in [.12,.48,.84,1.3]:
			visual.sample(event,t,"runecaster",Vector3.ZERO,Vector3.RIGHT*2,models,0,Vector3.BACK)
			_check(visual.visible == (t < 1.14), "visual lifetime")
	visual.free()
	for model in models:
		model.free()


func _test_roster() -> void:
	var encountered := {}
	var names := {}
	_check(Bestiary.ALL.size() == 229 and Bestiary.SPECIES.size() == 27, "bestiary count")
	var rng := RandomNumberGenerator.new()
	rng.seed = 442
	for area in Bestiary.TYPES:
		for i in 600:
			var group := {}
			for mob in Bestiary.pack(area, 3, rng):
				var foe: Dictionary = Bestiary.ALL[mob.type]
				var model: String = foe.get("model", mob.type)
				_check(not group.has(model), "no duplicate bodies in pack")
				group[model] = true
				encountered[mob.type] = true
	for id in Bestiary.ALL:
		var foe: Dictionary = Bestiary.ALL[id]
		_check(encountered.has(id) and not names.has(foe.name), "distinct reachable enemy " + id)
		_check(not foe.has("trait") or Bestiary.TRAITS.has(foe.trait), "trait " + id)
		names[foe.name] = true
	for build in Characters.CLASSES:
		for origin in Characters.ORIGINS:
			var hero := Models.instance(build, 1.0, origin)
			_check_skin(hero,origin + build)
			var bones := hero.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
			_check(hero.get_meta("ancestry") == origin and bones.find_bone("calf.L") >= 0 and bones.find_bone("fore.R") >= 0, origin + build)
			hero.free()


func _check_skin(model: Node3D, id: String) -> void:
	var bound := false
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mesh.skin == null:
			continue
		var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		_check(skeleton != null and mesh.skin.get_bind_count() > 0,id + " mesh follows skeleton")
		bound = true
	_check(bound,id + " has a skinned mesh")


func _test_book_and_sound() -> void:
	var path := "user://abilities_%d.cfg" % OS.get_process_id()
	var main := Main.instantiate()
	main.profile_path = path
	root.add_child(main)
	main._open_book()
	var book = main._book
	_check(book._cards.get_child_count() == Options.SPELLS.size(), "no filter")
	book._search.text = "storm lance"
	book._refresh()
	_check(book._cards.get_child_count() == 1, "English search")
	for id in Characters.CLASSES:
		book.select_class(id)
		book.select_tab(0)
		_check(book._cards.get_child_count() >= 5, "techniques and paths")
		book.select_tab(2)
		_check(book._cards.get_child_count() >= 3, "feats")
		book.select_tab(3)
		_check(book._cards.get_child_count() == 10, "skills")
		book.select_tab(4)
		_check(book._cards.get_child_count() == 22, "shared abilities and six combat guides")
		book._search_delay.start()
		book.select_tab(5)
		_check(book._search_delay.is_stopped(),"tab changes cancel pending searches")
		_check(book._cards.get_child_count() == 5, "first page of body types")
		_check(book._cards.find_children("BodyView","",true,false).size() == 5,"only visible origins instantiate models")
		book._next.pressed.emit()
		_check(book._cards.get_child_count() == 5,"second page of body types")
		book._next.pressed.emit()
		_check(book._next.disabled and book._cards.find_children("BodyView","",true,false).size() == 2,"last origin page")
	for i in 3:
		book.show_area(i)
		_check(book._cards.get_child_count() == 6, "regional roster")
		book._next.pressed.emit()
		_check(book._page == 1 and book._cards.get_child_count() == 6, "bestiary paging")
	book.show_area(0)
	book._search.text = "crystal viper"
	book._refresh()
	_check(book._cards.get_child_count()==1 and book._next.disabled, "enemy search")
	TranslationServer.set_locale("nb")
	book._search.text = "krystallkledd huggorm"
	book._refresh()
	_check(book._cards.get_child_count()==1 and book._next.disabled, "Norwegian enemy search")
	TranslationServer.set_locale("en")
	var sound = main._sound
	for key in sound.SCORES:
		_check(sound._music[key].stream.loop and sound._music[key].stream.get_length() >= 79, key)
	for key in sound.SOUNDS:
		_check(sound._cues[key].get_length() > .2,key)
	var press := InputEventKey.new()
	press.keycode = KEY_F10
	press.pressed = true
	sound._input(press)
	_check(sound._dialog.visible, "audio shortcut")
	for key in ["master","music","effects"]:
		var slider := sound._dialog.find_child(key,true,false) as HSlider
		var toggle := sound._dialog.find_child(key+"_enabled",true,false) as CheckButton
		slider.value = 40
		toggle.button_pressed = false
		_check(sound.gain("music" if key=="master" else key) == 0 and not slider.editable, "mute " + key)
		if key=="master":
			_check(sound.gain("effects")==0,"master silences effects")
		toggle.button_pressed = true
		_check(slider.value == 40 and slider.editable, "volume retained")
	sound._dialog.find_child("music_enabled",true,false).button_pressed = false
	main.free()
	main = Main.instantiate()
	main.profile_path = path
	root.add_child(main)
	_check(main._sound.gain("music")==0 and is_equal_approx(main._sound.gain("effects"),.16), "saved levels")
	main.free()
	for suffix in ["",".bak",".language",".audio"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


# Compare local poses so moving the whole model across the room cannot pass.
# With a renderer, also check the actual weighted vertices after skinning.
func _pose_points(model: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	if DisplayServer.get_name() == "headless":
		var rig := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		for i in rig.get_bone_count():
			points.append(rig.get_bone_global_pose(i).origin)
	else:
		for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			if mesh.skin == null:
				continue
			var baked := mesh.bake_mesh_from_current_skeleton_pose()
			for i in baked.get_surface_count():
				points.append_array(baked.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	return points


func _test_motion() -> void:
	var view := preload("res://game/mine_view.gd").new()
	root.add_child(view)
	view.set_party([Characters.example("fighter"),Characters.example("rogue")],0,"",[30,30])
	for cue in ["walk","hero_attack","enemy_attack"]:
		var before := []
		for step in range(2):
			if cue == "walk":
				view.show_position("entrance","crossing",.12 + step*.043,"fighter")
			else:
				view.show_position("direct","direct",0,"fighter","guard",30,cue,.05 + .43*step)
			await process_frame
			await process_frame
			var models := [view._hero_body,view._party_models[1] if cue == "walk" else view._enemies.guard]
			for i in models.size():
				var points := _pose_points(models[i])
				if step == 0:
					before.append(points)
					continue
				var motion := 0.0
				for j in points.size():
					motion = maxf(motion,points[j].distance_to(before[i][j]))
				_check(motion > .025,"%s %s must animate locally" % [cue,models[i].name])
	var corner := PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.RIGHT+Vector3.BACK])
	_check(view._walk_passage(corner,.99)[1].dot(view._walk_passage(corner,1.01)[1]) > .99,"Smooth corner heading")
	var rig := view._hero_rig
	for i in 16:
		view._sample_walk(view._hero_pose,i*1.31/16,false)
		var ankle := minf(rig.get_bone_global_pose(rig.find_bone("foot.L")).origin.y,
			rig.get_bone_global_pose(rig.find_bone("foot.R")).origin.y)
		_check(absf(ankle-.107)<.01,"Walking ground contact %f" % ankle)
	# Check both feet in world distance. Ground height alone cannot detect sliding.
	for origin in ["highland","woodland","harbor","underfolk","marshfolk"]:
		view._switch_hero("fighter",origin)
		var skeleton := view._hero_rig
		for quiet in [false,true]:
			var cycle := view.Motion.leg_length(skeleton)*(1.32 if quiet else 1.63)*skeleton.global_basis.z.length()
			for half in [-1,0,1]:
				var contact := Vector3.ZERO
				var foot := skeleton.find_bone("foot.L" if half == 0 else "foot.R")
				for frame in 13:
					var meters: float = cycle*(half*.5+frame/24.)
					view._sample_walk(view._hero_pose,meters,quiet)
					var ankle := skeleton.get_bone_global_pose(foot)
					var world := skeleton.global_basis*ankle.origin+skeleton.global_basis.z.normalized()*meters
					if frame == 0:
						contact = world
					_check(world.distance_to(contact)<.001 and ankle.basis.y.dot(Vector3.UP)>.999,"Foot lock "+origin)
		for travel in [.31,.9,1.72,3.5]:
			for frame in 25:
				view.Motion.lunge(skeleton,travel,frame/24.)
				var low := minf(skeleton.get_bone_global_pose(skeleton.find_bone("foot.L")).origin.y,
					skeleton.get_bone_global_pose(skeleton.find_bone("foot.R")).origin.y)
				_check(absf(low-.107)<.002,"Lunge contact "+origin)
	var timeline := [{"room":"hall","at":4,"cue":"hero_attack"},{"room":"hall","at":4},
		{"room":"hall","at":5},{"room":"goal","at":5}]
	_check(view.visual_index(timeline,1)==0 and view.visual_index(timeline,2)==2 and view.visual_index(timeline,3)==3,"Log messages preserve attacks")
	var poses := []
	for e in [{"cue":"hero_attack","heavy":true},{"cue":"hero_attack","rune":"arc_flash"},
			{"cue":"treatment"},{"cue":"enemy_attack","blocked":4,"damage":0}]:
		view.show_position("direct","direct",0,"fighter","guard",30,e.cue,.33,false,false,true,false,e)
		var arm := view._hero_rig.get_bone_pose_rotation(view._hero_rig.find_bone("arm.L"))
		for previous in poses:
			_check(arm.angle_to(previous) > .1,"Distinct combat poses")
		poses.append(arm)
	var effects := view._effects
	for e in [{"cue":"hero_attack","critical":true,"damage":17,"expect":"Kritisk treff"},
			{"cue":"hero_attack","immune":true,"expect":"Immun"},
			{"cue":"enemy_attack","blocked":5,"expect":"Blokkert"},
			{"cue":"hazard","special":"lightning","damage":7,"expect":"−7"},
			{"cue":"hazard","damage":2,"expect":"−2"},
			{"cue":"hero_attack","phase":2,"damage":18,"expect":"Fase 2"},
			{"telegraph":"shock","expect":"Varsel"}]:
		for t in [0.,.22,.48,.91,1.12]:
			effects.sample(e,t,"ranger",Vector3.ZERO,Vector3.RIGHT*3,view._party_models,0,Vector3.BACK)
			if t == .48:
				_check(effects._used > 0 and effects._labels[0].text.begins_with(e.expect),"Effect "+e.expect)
	var group := [Characters.example("fighter"),Characters.example("rogue"),Characters.example("warden"),Characters.example("medic")]
	var health := [35,30,36,32]
	view.set_party(group,0,"",health)
	_check_route_motion(view,"entrance","crossing")
	view.set_party(group,0,"entrance",health)
	_check_route_motion(view,"crossing","direct")
	var region := preload("res://game/dungeon_map.gd").generate("deep",5,9181,"Slaggkongen")
	view.set_region(region)
	var boss := [{"room":"hall","foe":0},{"room":"hall","foe":0,"phase":2,"boss_action":true,"cue":"hero_attack"},{"room":"hall","foe":0}]
	var sizes := []
	for i in [0,1,2,0]:
		view.seek_encounter(boss,i,0)
		view._snap_camera = true
		view.show_position("hall","hall",0,"fighter","guard",30,boss[i].get("cue",""),.46,false,false,true,false,boss[i])
		sizes.append(view._camera.size)
		_check(view._monsters._packs.hall[0].phase == (1 if i == 0 else 2),"Boss phase follows replay")
	_check(sizes[1] < sizes[0] and is_equal_approx(sizes[0],sizes[3]),"Camera returns after boss phase")
	view.seek_encounter(boss,0,2)
	view.set_party(group,0,"direct",health)
	_check_route_motion(view,"merge","hall")
	view.set_party(group,1,"merge",health)
	var rest := Vector3.ZERO
	var last := Vector3.ZERO
	var rear := Vector3.ZERO
	var peak := 0.
	var max_slip := 0.
	var lifts := 0
	var raised := false
	for frame in 61:
		view.show_position("hall","hall",0,"rogue","guard",30,"hero_attack",frame/60.,false,false,true,false,{"cue":"hero_attack","damage":7})
		var r := view._hero_rig
		var heel := r.to_global(r.get_bone_global_pose(r.find_bone("foot.R")).origin)
		if frame == 0:
			rest = view._hero.position
		else:
			peak = maxf(peak,last.distance_to(view._hero.position)*60.)
		if frame == 5:
			rear = heel
		if frame >= 5 and frame <= 48:
			max_slip = maxf(max_slip,heel.distance_to(rear))
		var lifted := r.get_bone_global_pose(r.find_bone("foot.L")).origin.y > .15
		if lifted and not raised and frame <= 21:
			lifts += 1
		raised = lifted
		last = view._hero.position
	_check(lifts == 1 and peak < 1.3 and peak > .4,"Single controlled forward step")
	_check(max_slip < .002 and last.distance_to(rest)<.001,"Planted back foot and recovery")
	view.free()


# Sample rendered skeletons, including each actor's translation and yaw.
func _check_route_motion(view, from: String, to: String) -> void:
	var contacts := {}
	var worst := 0.
	var nearest := INF
	var samples := 0
	var rigs := []
	for i in 4:
		rigs.append(view._party_models[i].find_child("Skeleton3D",true,false))
	for frame in range(1,241):
		view.show_position(from,to,frame/241.,"fighter")
		rigs[0] = view._hero_rig
		for i in 4:
			var rig: Skeleton3D = rigs[i]
			for j in i:
				nearest = minf(nearest,rig.global_position.distance_to(rigs[j].global_position))
			for side in ["L","R"]:
				var key := str(i)+str(side)
				var ankle := rig.get_bone_global_pose(rig.find_bone("foot."+side)).origin
				if absf(ankle.y-.107) > .00001:
					contacts.erase(key)
					continue
				var pos := rig.to_global(ankle)
				if contacts.has(key):
					var delta: Vector3 = pos-contacts[key]
					worst = maxf(worst,Vector2(delta.x,delta.z).length())
					samples += 1
				else:
					contacts[key] = pos
	_check(samples > 500 and worst < .002,from+" foot drift %.4f" % worst)
	_check(nearest > .77,from+" spacing %.3f" % nearest)
