extends RefCounted

# Adjacent sectors share a seam and a straight approach, including the last
# three metres occupied by followers. All coordinates are in the same world.
const WIDTH := 72
const AREAS := {
	"deep":["Gruveporten","Heissjakten","Kobberåren","Saltgruvene","Krystallhvelvet","Slagghallen"],
	"wild":["Skogbrynet","Bekkefaret","Den hule eika","Ravnestien","Sumplandet","Tornkrattet","Rotkammeret"],
	"keep":["Vindebrua","Kasemattene","Yttermuren","Borggården","Brakkene","Fangehullet","Kongeveien","Tronsalen"],
}
const Bestiary = preload("res://game/bestiary.gd")
const TESTS := {
	"stealth":"Sniking", "acrobatics":"Akrobatikk", "thievery":"Fingerferdighet", "athletics":"Atletikk",
}
const PASSAGES := {
	"stealth":"Skyggestien", "acrobatics":"Avsatsen", "thievery":"Felleporten", "athletics":"Raset",
}
const HALLS := {
	"deep":["Kisgangen","Det gamle bruddet","Steinsalen","Malmlageret","Skiferkløfta"],
	"wild":["Revehiet","Ulvesøkket","Den tause lunden","Villsvinstien","Soppengen"],
	"keep":["Portrommet","Vaktposten","Brønnen","Søylehallen","Ruinene"],
}


static func generate(id: String, stage: int, seed_value: int, boss := "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x17a942
	var offset := Vector3(stage * WIDTH, 0, 0)
	var side := 1 if rng.randi() % 2 else -1
	var fork_x := rng.randi_range(17, 31)
	var bend := rng.randi_range(-6, 6)
	var skill: String = TESTS.keys()[rng.randi_range(0, TESTS.size() - 1)]
	var rooms := {
		"entrance":offset, "crossing":offset + Vector3(fork_x, 0, bend),
		"quiet":offset + Vector3(fork_x + 11, 0, bend - side * rng.randi_range(8, 14)),
		"direct":offset + Vector3(fork_x + 11, 0, bend + side * rng.randi_range(8, 14)),
		"merge":offset + Vector3(fork_x + 23, 0, bend + rng.randi_range(-3, 3)),
		"hall":offset + Vector3(rng.randi_range(60, 63), 0, rng.randi_range(-9, 9)),
		"exit":offset + Vector3(WIDTH, 0, 0),
	}
	var labels := {"entrance":"Innpass", "crossing":"Veiskillet", "quiet":PASSAGES[skill],
		"direct":"Patruljeposten", "merge":"Samleplassen", "exit":"Passasjen videre"}
	var first := rng.randi_range(0, 4)
	labels.hall = boss if not boss.is_empty() else HALLS[id][first]
	var edges := [["crossing","quiet"],["crossing","direct"],["quiet","merge"],["direct","merge"],["hall","exit"]]
	var order := ["entrance"]
	# The longer arm of the sector contains an extra chamber either side of the fork.
	if fork_x >= 24:
		rooms.den = offset + Vector3(12, 0, rng.randi_range(-11, 11))
		edges.append_array([["entrance","den"],["den","crossing"],["merge","hall"]])
		order.append("den")
	else:
		rooms.den = offset + Vector3(51, 0, -side * rng.randi_range(6, 13))
		edges.append_array([["entrance","crossing"],["merge","den"],["den","hall"]])
	labels.den = HALLS[id][(first + 1 + rng.randi_range(0, 3)) % 5]
	order.append_array(["crossing","direct","merge"])
	if fork_x < 24:
		order.append("den")
	order.append_array(["hall","exit"])
	# An optional guarded detour joins the main path beyond the den.
	if rng.randf() < .55:
		var before := fork_x >= 24
		var a: String = "den" if before else "merge"
		var b: String = "crossing" if before else "den"
		var vault: Vector3 = rooms[a].lerp(rooms[b],.5)
		var far_side := -1 if vault.z > 0 else 1
		vault.z = far_side * 15.0
		rooms.vault = vault
		labels.vault = {"deep":"Skattkammeret","wild":"Smuglerleiren","keep":"Skattmesterens sal"}[id]
		edges.append_array([[a,"vault"],["vault",b]])
	var paths := {}
	for edge: Array in edges:
		var a: Vector3 = rooms[edge[0]]
		var b: Vector3 = rooms[edge[1]]
		var mid := a.lerp(b, .5)
		mid.z += rng.randi_range(-3, 3)
		var path := PackedVector3Array([a])
		if edge[0] == "entrance":
			path.append(a + Vector3.RIGHT * 4.0)
		path.append(mid)
		if edge[1] == "exit":
			path.append(b - Vector3.RIGHT * 3.0)
		path.append(b)
		paths[edge[0] + ":" + edge[1]] = path
	var packs := {}
	var lairs := ["den","direct","hall"]
	if rooms.has("vault"):
		lairs.append("vault")
	for room in lairs:
		var mobs := []
		if room == "hall" and not boss.is_empty():
			mobs.append({"type":Bestiary.BOSSES.get(boss, Bestiary.TYPES[id][0]), "name":boss, "boss":true})
		else:
			var count := rng.randi_range(2, 3) if room != "hall" else rng.randi_range(1, 2)
			mobs = Bestiary.pack(id,count,rng)
		packs[room] = mobs
	return {"theme":id, "stage":stage, "seed":seed_value, "rooms":rooms, "labels":labels,
		"paths":paths, "order":order, "skill":skill, "packs":packs}


static func walk(region: Dictionary, from: String, to: String) -> PackedVector3Array:
	var key := from + ":" + to
	if region.paths.has(key):
		return region.paths[key]
	var points: PackedVector3Array = region.paths[to + ":" + from].duplicate()
	points.reverse()
	return points
