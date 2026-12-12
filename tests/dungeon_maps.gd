extends SceneTree

const Map = preload("res://game/dungeon_map.gd")
const Layout = preload("res://game/mine_layout.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Profile = preload("res://game/profile_store.gd")
const Characters = preload("res://game/characters.gd")
const MineTerrain = preload("res://game/mine_terrain.gd")
const Mine = preload("res://game/mine_view.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_mine_scenery()
	var world := Mine.new()
	root.add_child(world)
	var profile := Profile.fresh()
	profile.party = Characters.starter_party()
	var layouts := {}
	var encountered := {}
	var party: Array = profile.party
	for id: String in Dungeons.ROUTES:
		var last_exit := Vector3.ZERO
		for stage in range(Dungeons.ROUTES[id].sites.size()):
			var area := Map.generate(id, stage, 156 + stage)
			_check(area.rooms.entrance == last_exit, "sector continuity")
			last_exit = area.rooms.exit
			_check(area == Map.generate(id, stage, 156 + stage), "seed stability")
			_check(area != Map.generate(id, stage, 159 + stage), "new layout per attempt")
			_check(area.packs.size() >= 3, "multiple lairs")
		for n in range(12):
			var p := profile.duplicate(true)
			p.tactic = "bold" if n % 2 else "careful"
			Dungeons.start(p,id,1,0,50087 + n,0)
			var run: Dictionary = p.run
			var area: Dictionary = run.setup.region
			var rooms := PackedStringArray()
			var distance := 0.0
			var previous := ""
			var kills := 0
			var health := {}
			var dealt := 0
			for i in range(run.events.size()):
				var event: Dictionary = run.events[i]
				if previous != event.room:
					rooms.append(event.room)
					if previous != "":
						var path := Map.walk(area,previous,event.room)
						_check(path[0] == area.rooms[previous] and path[-1] == area.rooms[event.room], "path ends")
						distance += Layout.length(path)
					previous = event.room
				if event.has("enemy_hp"):
					var mob: Dictionary = area.packs[event.room][event.foe]
					var key := "%s:%d" % [event.room,event.foe]
					encountered[mob.type] = true
					var before := int(health.get(key,mob.hp))
					_check(before > 0 and event.enemy_hp <= before, "per-monster health")
					health[key] = event.enemy_hp
					if event.get("cue") == "hero_attack":
						dealt += before - int(event.enemy_hp)
						kills += int(event.enemy_hp == 0)
			if run.success:
				_check(distance >= Map.WIDTH and rooms[-1] == "exit" and rooms.count("entrance") == 1, "one-way traversal")
				_check(kills >= 3, "at least two encounters")
				layouts[",".join(rooms)] = true
			Dungeons.advance(p,run.duration)
			var damage := 0
			for row: Dictionary in p.report.members:
				damage += row.damage
			_check(p.report.kills == kills and dealt == damage, "pack totals in report")
			if n < 2:
				_check_view(world,run,party)
	_check(layouts.size() >= 5 and encountered.size() >= 70, "varied tactics, routes and enemies")
	world.free()
	print("Dungeon map checks: %d failures, %d routes" % [failures,layouts.size()])
	quit(int(failures > 0))


func _check_mine_scenery() -> void:
	# Include bends where displacing the wall behind a prop used to cover another path.
	for n in range(30):
		var area := Map.generate("deep",n % Map.AREAS.deep.size(),50087+n)
		var terrain := MineTerrain.new()
		terrain.build(area)
		_check_floor(area,terrain)
		for key: String in ["ridge","slab","ore","salt","wood","beam","iron","crystal","lode"]:
			for pose: Transform3D in terrain._batches.get(key,[]):
				var size := pose.basis.get_scale()
				if size.y < .60 or (key == "ridge" and size.y < 2.0):
					continue
				var radius := minf(1.5,.35+maxf(size.x,size.z)*.45)
				var center := Vector3(pose.origin.x,0,pose.origin.z)
				_check(terrain._clear(area,center,radius),"%s blocks path in seed %d" % [key,area.seed])
		terrain.free()


# Check the triangles the player actually sees. The original distance field
# alone cannot catch a gap in a clipped edge or a shaft crossing a route.
func _check_floor(area: Dictionary, terrain: MineTerrain) -> void:
	var ground := terrain.get_node("Walkable") as MeshInstance3D
	var grid := {}
	var verts := ground.mesh.get_faces()
	for i in range(0,verts.size(),3):
		var a := Vector2(verts[i].x,verts[i].z)
		var b := Vector2(verts[i+1].x,verts[i+1].z)
		var c := Vector2(verts[i+2].x,verts[i+2].z)
		var cell := Vector2i((a.min(b).min(c)-Vector2(.5,.5)).floor())
		if not grid.has(cell):
			grid[cell] = []
		grid[cell].append([a,b,c])
	for path: PackedVector3Array in area.paths.values():
		for i in range(1,path.size()):
			var steps := ceili(path[i-1].distance_to(path[i])*3.)
			for j in range(steps):
				var v := path[i-1].lerp(path[i],float(j)/steps)
				_check(_covered(grid,Vector2(v.x,v.z)),"missing floor in seed %d at %s" % [area.seed,v])
	if area.stage == MineTerrain.SHAFT:
		_check(not terrain._shafts.is_empty(),"shaft entrance")
		for center in terrain._shafts:
			_check(not _covered(grid,center),"open lift shaft")


func _covered(grid: Dictionary, p: Vector2) -> bool:
	var cell := Vector2i((p-Vector2(.5,.5)).floor())
	for t: Array in grid.get(cell,[]):
		# Include shared edges and diagonals through exact room centres.
		var a: Vector2 = t[0]-p
		var b: Vector2 = t[1]-p
		var c: Vector2 = t[2]-p
		if minf(a.cross(b),minf(b.cross(c),c.cross(a))) >= -.00001:
			return true
	return false


func _check_view(world: Mine, run: Dictionary, party: Array) -> void:
	var area: Dictionary = run.setup.region
	world.set_region(area)
	var prior := ""
	for i in range(run.events.size()):
		var e: Dictionary = run.events[i]
		var next: Dictionary = run.events[mini(i + 1,run.events.size() - 1)]
		if i and e.room != run.events[i - 1].room:
			prior = run.events[i - 1].room
		world.seek_encounter(run.events,i,run.front)
		var actor: int = e.get("actor",run.front)
		world.set_party(party,actor,prior,e.party_hp)
		world.show_position(e.room,next.room,.5,party[actor].build,"",0,e.get("cue",""),.42)
		var at := world._hero.position
		_check(at.distance_to(world._camera_rig.position) < world._camera.size,"camera follows replay jumps")
		var cell := Vector2i(floori(at.x),floori(at.z))
		_check(world._scenery._ground.get(cell,10.0) <= 0.0, "playback stays on generated terrain")
		if e.has("enemy_hp"):
			_check(world._monsters._packs[e.room][e.foe].hp == e.enemy_hp, "3D monster health")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
