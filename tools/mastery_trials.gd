extends SceneTree
## Compare matched parties over identical map seeds with no items or training.
const Characters = preload("res://game/characters.gd")
const Arena = preload("res://game/training_arena.gd")
const Dungeons = preload("res://game/dungeons.gd")


func _initialize() -> void:
	var count := 100
	if not OS.get_cmdline_user_args().is_empty():
		count = maxi(1, int(OS.get_cmdline_user_args()[0]))
	var first_seed := Arena.SEED
	if OS.get_cmdline_user_args().size() >= 2:
		first_seed = int(OS.get_cmdline_user_args()[1])
	var party := Characters.starter_party()
	party[1].position = "vanguard"
	for i in range(party.size()):
		party[i] = Characters.plan_to_twenty(party[i])
		print(party[i].build, " · unspent at 20 ", Characters.available_choices(party[i],20))
	for scenario in ["duel","siege","vault","vault_careful"]:
		var trial: String = "vault" if scenario == "vault_careful" else scenario
		var baseline := []
		for path in (["safecracker","listener"] if trial == "vault" else ["duelist","breaker"]):
			var group := party.duplicate(true)
			var index := 0 if trial == "vault" else 1
			group[index].path = path
			group[index] = Characters.plan_to_twenty(group[index])
			var plan := {"tactic":"bold" if scenario == "vault" else "careful", "trial":trial}
			var arena := Arena.new(Characters.roster(group), plan, [], 20, "deep", count, first_seed)
			var runs := []
			var wins := 0
			var gold := 0
			var seconds := 0
			while not arena.profile.run.is_empty():
				arena.step()
				if arena.completed() > runs.size():
					var r: Dictionary = arena.profile.report
					runs.append([r.clears - wins, r.gold - gold, r.seconds - seconds + Dungeons.REST_SECONDS])
					wins = r.clears
					gold = r.gold
					seconds = r.seconds
			var report: Dictionary = arena.profile.report
			var rates := Dungeons.metrics(report)
			print("%s %s  wins %d/%d  gold/h %.1f  bosses/h %.2f  %s" % [
				scenario, path, report.clears, count, rates.gold, rates.bosses, Dungeons.mastery_usage(report.members[index])])
			if baseline.is_empty():
				baseline = runs
			elif count > 1:
				_compare(baseline, runs, 0, "bosses/h")
				_compare(baseline, runs, 1, "gold/h")
	quit()


# Paired delta method for differences of two reward/time ratios.
func _compare(a: Array, b: Array, column: int, label: String) -> void:
	var means: Array[float] = []
	var times: Array[float] = []
	for rows in [a,b]:
		var elapsed := 0.0
		var reward := 0.0
		for row in rows:
			elapsed += row[2]
			reward += row[column]
		means.append(reward * 3600.0 / elapsed)
		times.append(elapsed / rows.size())
	var squares := 0.0
	for i in range(a.size()):
		var left: float = (3600.0*a[i][column] - means[0]*a[i][2]) / times[0]
		var right: float = (3600.0*b[i][column] - means[1]*b[i][2]) / times[1]
		squares += (left - right) ** 2
	var margin := 1.96 * sqrt(squares / (a.size() * (a.size() - 1)))
	print("  first minus second %s %.3f ± %.3f (approx. 95%% CI)" % [label, means[0] - means[1], margin])
