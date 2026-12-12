extends SceneTree
## Paired level 20 runs with all combinations of optional curses.
const Examples = preload("res://game/build_examples.gd")
const Arena = preload("res://game/training_arena.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Tactics = preload("res://game/party_tactics.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var attempts := 20 if args.is_empty() else maxi(1,int(args[0]))
	var sample := Examples.entry(5)
	var ids := Tactics.CURSES.keys()
	for trial in ["normal","siege"]:
		for mask in range(1 << ids.size()):
			var selected := []
			for i in range(ids.size()):
				if mask & (1 << i):
					selected.append(ids[i])
			var plan := {"trial":trial,"curses":selected}
			var sim := Arena.new(sample.party,plan,[],20,"deep",attempts)
			while not sim.step():
				pass
			var report: Dictionary = sim.profile.report
			var rates := Dungeons.metrics(report)
			print("%s %s   %d/%d   %.2f bosses/h   %.1f gold/h" % [
				trial,selected,report.clears,attempts,rates.bosses,rates.gold])
	quit()
