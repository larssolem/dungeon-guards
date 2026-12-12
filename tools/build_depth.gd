extends SceneTree
## Read-only audit. Run with godot --headless --script tools/build_depth.gd.
const Characters = preload("res://game/characters.gd")
const Options = preload("res://game/build_options.gd")
const Techniques = preload("res://game/techniques.gd")
const Arena = preload("res://game/training_arena.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Loot = preload("res://game/loot.gd")
const ATTEMPTS := 100


func _initialize() -> void:
	var kinds := {}
	var specific := {}
	var shared := {}
	var followups := {}
	for talent: Dictionary in Options.TALENTS.values():
		kinds[talent.kind] = kinds.get(talent.kind, 0) + 1
		if talent.kind == "class":
			var table := specific if talent.has("build") else shared
			var level: int = talent.get("level", 1)
			table[level] = table.get(level, 0) + 1
		if talent.has("needs"):
			followups[talent.needs] = followups.get(talent.needs, 0) + 1
	print("Talents ", Options.TALENTS.size(), " ", kinds)
	print("Class-specific unlocks, all classes ", specific, " shared ", shared)
	print("Direct prerequisites ", followups)
	print("Paths ", Options.PATHS.size(), " techniques ", Techniques.ALL.size(), " spells ", Options.SPELLS.size(), " magic items ", Loot.ITEMS.size())
	for build: String in Characters.CLASSES:
		var hero := Characters.example(build)
		var slots := {}
		for slot: Array in Options.slots_for(hero):
			if slot[1] > 1:
				slots[slot[2]] = slots.get(slot[2], 0) + 1
		var full := _fill(hero)
		print(build, " slots after creation ", slots, " unfilled ", Characters.pending_by_level(full,20))

	var alternate := Characters.starter_party()
	for i in range(alternate.size()):
		alternate[i] = _fill(alternate[i], true)
		assert(Characters.pending_by_level(alternate[i], 20).is_empty())
	for level in [1, 6, 12, 20]:
		var party := Characters.starter_party()
		for i in range(party.size()):
			party[i] = _fill(party[i])
		for route: String in Dungeons.ROUTES:
			_benchmark(party, route, level)
			if level == 20:
				_benchmark(alternate, route, level, "reverse class picks")
				_benchmark(Characters.starter_party(), route, level, "creation only")

	# Remove one path bonus as a control. Not a playable preset.
	for route: String in Dungeons.ROUTES:
		var base := Characters.starter_party()
		var control := base.duplicate(true)
		control[0].erase("path")
		_compare(base, control, route, "rogue: safecracker vs no path")
		control[0].path = "listener"
		_compare(base, control, route, "rogue: safecracker vs listener")
		if route == "deep":
			control = base.duplicate(true)
			control[1].path = "breaker"
			_compare(base, control, route, "fighter: duelist vs breaker")
			base[1].move = "heavy"
			control = base.duplicate(true)
			control[1].erase("path")
			_compare(base, control, route, "fighter: duelist vs no path with heavy")
	quit()


# A repeatable baseline, not an optimized player. Keep the starter build,
# prefer the class attribute, then take the first legal entry in catalog order.
func _fill(hero: Dictionary, reverse_class := false) -> Dictionary:
	for slot: Array in Options.slots_for(hero):
		if slot[1] == 1:
			continue
		var before := Characters.advancement(hero, slot[1], slot[0])
		var ids := Options.TALENTS.keys()
		if reverse_class and slot[2] == "class":
			ids.reverse()
		elif slot[2] == "attribute":
			ids = Characters.ATTRIBUTES.keys()
			ids.push_front(Characters.CLASSES[hero.build].key)
		elif slot[2] == "rank":
			ids = Characters.SKILLS.keys()
		for id: String in ids:
			if Options.restriction(hero, slot, id, before).is_empty():
				hero.growth[slot[0]] = id
				break
	return Characters.roster([hero])[0]


func _trial(party: Array, route: String, level: int) -> Dictionary:
	var arena := Arena.new(party, {"tactic":"careful"}, [], level, route, ATTEMPTS)
	var results := []
	while not arena.profile.run.is_empty():
		var run: Dictionary = arena.profile.run
		if not run.get("rest", false):
			results.append([run.seed, run.success, run.duration, run.kills, run.events.back().party_hp, run.xp, run.gold, run.get("drops", [])])
		arena.step()
	return {"stages":results, "report":arena.profile.report}


func _benchmark(party: Array, route: String, level: int, label := "filled") -> void:
	var report: Dictionary = _trial(party, route, level).report
	var metrics := Dungeons.metrics(report)
	var taken := 0
	for member: Dictionary in report.members:
		taken += int(member.taken)
	print("%s %s L%d   %d/%d   %.1f s/attempt   %.2f HP lost/attempt   %.2f bosses/h" % [
		label, route, level, report.clears, ATTEMPTS, metrics.duration, float(taken)/ATTEMPTS, metrics.bosses])


func _compare(a: Array, b: Array, route: String, label: String) -> void:
	var left := _trial(a, route, 1)
	var right := _trial(b, route, 1)
	print("%s %s   same stage outcomes: %s (%d vs %d stages)   wins %d vs %d   seconds %d vs %d" % [
		route, label, left.stages == right.stages, left.stages.size(), right.stages.size(),
		left.report.clears, right.report.clears, left.report.seconds, right.report.seconds])
