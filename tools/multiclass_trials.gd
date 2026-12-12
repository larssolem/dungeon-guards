extends SceneTree
## Compare level 20 builds on the same maps. Does not load or write a player profile.
const Examples = preload("res://game/build_examples.gd")
const Arena = preload("res://game/training_arena.gd")
const Dungeons = preload("res://game/dungeons.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var attempts := 100 if args.is_empty() else maxi(1,int(args[0]))
	var start := Arena.SEED if args.size() < 2 else int(args[1])
	for trial in ["duel","siege"]:
		for index in range(Examples.LIST.size()):
			var entry := Examples.entry(index)
			var variant: String = Examples.LIST[index][0]
			entry.plan.trial = trial
			var sim := Arena.new(entry.party,entry.plan,[],20,"deep",attempts,start)
			while not sim.step():
				pass
			var report: Dictionary = sim.profile.report
			var rates := Dungeons.metrics(report)
			print("%s %s   %d/%d   %.2f bosses/h   %.1f gold/h   %d secondary hits   %d resonance spent" % [
				trial,variant,report.clears,attempts,rates.bosses,rates.gold,
				report.members[1].get("secondary_technique",0), report.members[2].get("cost",0)])
	quit()
