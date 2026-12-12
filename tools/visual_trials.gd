extends SceneTree
## Run in a window with -- <absolute output folder> [benchmark].
## Uses scripted visual fixtures. Balance and generated combat are tested separately.
const View = preload("res://game/mine_view.gd")
const Characters = preload("res://game/characters.gd")
const Map = preload("res://game/dungeon_map.gd")
var view := View.new()
var team := []
var current := -1
var events := []
var output := ""
var hp := [35,30,36,32]


func _initialize() -> void:
	call_deferred("_run")


func _scene(index: int) -> void:
	if index == current:
		return
	current = index
	team = []
	var builds: Array = [["fighter","rogue","warden","medic"],["fighter","ranger","warden","druid"],
		["ranger","druid","medium","inventor"],["fighter","fighter","warden","medic"]][index]
	for key in builds:
		team.append(Characters.example(key))
	if index == 3:
		team[0].kit = "heavy_sword"
		team[0].armor_kit = "mail"
		team[1].kit = "balanced_sword"
		team[1].armor_kit = "leather"
	if index > 0:
		var region := Map.generate("deep",5,9181,"Slaggkongen")
		for pack in region.packs.values():
			for mob in pack:
				mob.hp = 200
		view.set_region(region)
	var helpers := []
	for pair in [[0,"ranger","wolf"],[1,"druid","bear"],[2,"medium","spirit"],[3,"inventor","turret"],[0,"dragon","dragon"],[1,"necromancer","shade"]]:
		helpers.append({"owner":pair[0],"key":pair[1],"role":pair[2]})
	events = []
	for turn in 8:
		var e := {"room":"hall","foe":0,"at":turn,"boss_action":true,"party_hp":hp,"cue":"hero_attack","actor":turn%4,"damage":12,"enemy_hp":188-12*turn}
		if index == 2:
			if turn == 0:
				e.summoned = helpers
				e.cue = "open"
			else:
				e.companion = helpers[(turn-1)%6]
				e.actor = e.companion.owner
				e.extra = true
				if e.companion.role == "spirit":
					e.companion_healed = {0:4}
					e.erase("cue")
		elif turn == 1:
			e.critical = true
		elif turn == 2:
			e.cue = "enemy_attack"
			e.target = 2
		elif turn == 3:
			e.cue = "treatment"
			e.target = 0
			e.healing = 9
		elif turn == 4:
			e.phase = 2
		elif turn == 5:
			e.damage = 0
			e.immune = true
		elif turn == 6:
			e.heavy = true
		else:
			e.heavy = true
		events.append(e)
	var file := FileAccess.open(output+"/S%d.json"%(index+1),FileAccess.WRITE)
	file.store_string(JSON.stringify({"team":team,"hp":hp,"events":events if index>0 else [],"seed":9181},"  "))


func _frame(t: float) -> void:
	if current == 0:
		view.set_party(team,0,"",hp)
		view.show_position("entrance","crossing",t/8.,"fighter")
		return
	var i := mini(7,floori(t))
	var e: Dictionary = events[i]
	view.set_party(team,e.actor,"merge",hp)
	view.seek_encounter(events,i,2)
	view.show_position("hall","hall",0.,team[e.actor].build,"guard",e.enemy_hp,e.get("cue",""),t-i,false,false,e.damage>0,false,e)


func _snapshot(label: String) -> void:
	var visible := 0
	for mesh: MeshInstance3D in view.find_children("*","MeshInstance3D",true,false):
		visible += int(mesh.is_visible_in_tree())
	print(label," visible meshes=",visible," skeletons=",view.find_children("*","Skeleton3D",true,false).size()," nodes=",get_node_count()," memory bytes=",OS.get_static_memory_usage())


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		print("Use a display and pass -- <output directory> [benchmark]")
		view.free()
		quit(2)
		return
	output = args[0]
	DirAccess.make_dir_recursive_absolute(output)
	root.add_child(view)
	print(RenderingServer.get_video_adapter_name()," ",root.size)
	if args.has("side"):
		_scene(1)
		for frame in 60:
			_frame(frame/60.)
			view._camera_rig.position = (view._hero.position+view._enemy_spot)*.5+Vector3.UP
			view._camera_rig.rotation_degrees = Vector3(-22,-55,0)
			view._camera.size = 3.7
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(output+"/side-%04d.jpg"%frame,.93)
	elif args.has("fight"):
		await _record_fight()
	elif args.has("benchmark"):
		_scene(1)
		var samples: Array[float] = []
		var last := Time.get_ticks_usec()
		var start := last
		var part := -1
		while part < 3:
			var now := Time.get_ticks_usec()
			var t := (now-start)*.000001
			if part >= 0:
				samples.append((now-last)*.001)
			last = now
			if t >= (30. if part == -1 else 60.):
				if part >= 0:
					samples.sort()
					print("trial ",part+1," frames=",samples.size()," p95_ms=",samples[floori(.95*samples.size())])
					samples.clear()
				_snapshot("period "+str(part))
				part += 1
				start = now
			_frame(fmod(t,8.))
			await process_frame
		for i in 20:
			for room in ["merge","hall"]:
				view.show_position(room,room,0,"fighter")
				await process_frame
			if (i+1)%10 == 0:
				_snapshot("round trips "+str(i+1))
	else:
		for index in 4:
			_scene(index)
			for frame in 480:
				_frame(frame/60.)
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(output+"/S%d-%04d.jpg"%[index+1,frame],.91)
			_snapshot("S"+str(index+1))
	view.free()
	quit()


# A genuine boss sequence alongside the short synthetic fixtures.
func _record_fight() -> void:
	var group := []
	for key in ["fighter","ranger","warden","druid"]:
		var member := Characters.example(key)
		if key == "druid":
			member.rules = [{"scope":"any","when":"charge","limit":2,"action":"release"}]
		group.append(Characters.plan_to_twenty(member))
	var arena := preload("res://game/training_arena.gd").new(group,{},[],20,"deep",1,9181)
	while not arena.profile.run.setup.has("boss"):
		if arena.step():
			push_error("The reference team failed to reach the hall")
			return
	var run: Dictionary = arena.profile.run
	view.set_region(run.setup.region)
	var file := FileAccess.open(output+"/fight.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(run,"  "))
	var index := 0
	while index < run.events.size() and run.events[index].room != "hall":
		index += 1
	if index == run.events.size():
		push_error("No boss encounter")
		return
	var first: int = run.events[index].at
	var last := first
	for event in run.events:
		if event.room == "hall":
			last = event.at
	var selected := -1
	for frame in range((last-first)*60+84):
		var elapsed := first+frame/60.
		while index+1 < run.events.size() and run.events[index+1].room == "hall" and run.events[index+1].at <= elapsed:
			index += 1
		var active := View.visual_index(run.events,index)
		var action: Dictionary = run.events[active]
		var cue: String = action.get("cue","")
		var lead: int = action.get("target",run.front) if cue in ["enemy_attack","hazard"] else action.get("actor",run.front)
		if index != selected:
			view.seek_encounter(run.events,active,run.front,index)
			selected = index
		view.set_party(run.party,lead,"merge",run.events[index].party_hp)
		view.show_position("hall","hall",0.,run.party[lead].build,"guard",action.get("enemy_hp",-1),cue,elapsed-action.at,false,false,action.get("damage",1)>0,false,action)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(output+"/fight-%04d.jpg"%frame,.91)
