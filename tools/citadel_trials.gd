extends SceneTree

const Arena = preload("res://game/training_arena.gd")
const Characters = preload("res://game/characters.gd")
const Dungeons = preload("res://game/dungeons.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var attempts := 30 if args.is_empty() else maxi(1,int(args[0]))
	var seed_value := Arena.SEED if args.size() < 2 else int(args[1])
	var base := Characters.starter_party()
	for i in range(base.size()):
		base[i] = Characters.plan_to_twenty(base[i])
	for level in [6,12,20]:
		for mode in ["group","control","elements"]:
			var party := base.duplicate(true)
			# Keep gear and training identical. Only target selection and actions differ.
			for i in range(party.size()):
				party[i].socket = "ruby" if i % 2 == 0 else "sapphire"
				if mode != "group":
					party[i].targeting = "support" if mode == "control" or i == 0 else "element"
					party[i].rules = [
						{"scope":"boss","when":"burning","limit":1,"action":"cleanse"},
						{"scope":"normal","when":"support","limit":1,"join":"and","when2":"bound","negate2":true,"limit2":1,"action":"bind"}]
			var sim := Arena.new(party,{"trial":"citadel"},[],level,"deep",attempts,seed_value)
			while not sim.step():
				pass
			var report: Dictionary = sim.profile.report
			var m := Dungeons.metrics(report)
			print("L%d %s  %d/%d  %.2f bosses/h  %.1f items/h  %s" % [
				level,mode,m.wins,m.attempts,m.bosses,m.items,Dungeons.encounter_summary(report)])
	quit()
