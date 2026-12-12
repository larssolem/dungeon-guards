extends SceneTree
## Run the full loop against the same maps. No profile is loaded or written.
const Store = preload("res://game/profile_store.gd")
const Examples = preload("res://game/build_examples.gd")
const Expedition = preload("res://game/expedition.gd")
const Dungeons = preload("res://game/dungeons.gd")


func _initialize() -> void:
	var p := Store.fresh()
	Dungeons.set_party(p,Examples.entry(6).party)
	for rank in range(Expedition.Prestige.LIMIT+1):
		if not Dungeons.start(p,"deep",0,20,392148,0.0):
			quit(1)
			return
		Dungeons.advance(p,10000000,3000)
		if not p.run.is_empty() or p.prestige != rank or Expedition.level_for(p.xp) != 20:
			quit(1)
			return
		print("P%d  %d stages  %d bosses  %d retreats  %.2f hours" % [
			rank,p.report.stages,p.report.clears,p.report.retreats,(p.report.seconds + p.report.rest_seconds)/3600.0])
		if rank < Expedition.Prestige.LIMIT and not Expedition.ascend(p):
			quit(1)
			return
	quit()
