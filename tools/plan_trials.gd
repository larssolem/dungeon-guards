extends SceneTree

const Arena = preload("res://game/training_arena.gd")
const D = preload("res://game/dungeons.gd")
const C = preload("res://game/characters.gd")


func squad(mode: String) -> Array:
	var party := []
	for key in ["warden","sorcerer","druid","medic"]:
		var hero := C.example(key)
		if key == "sorcerer":
			hero.spell_a = "arc_flash"
			hero.school = "caustic" if mode.begins_with("acid") else "sunlit"
			hero.spell_b = "caustic_0" if mode.begins_with("acid") else "sunlit_0"
			hero.targeting = "wet"
			hero.rules = [{"scope":"any","when":"wet","limit":1,"action":"arc_flash"},{"scope":"any","when":"always","limit":1,"action":hero.spell_b}]
		if key == "warden" and mode in ["wet","acidwet","stop"]:
			hero.rules = [{"scope":"any","when":"first","limit":1,"action":"drench" if mode!="stop" else "interrupt_spell"}]
		if key == "druid":
			hero.rules = [{"scope":"any","when":"charge","limit":2,"action":"release"}]
		if key == "medic":
			hero.rules = D.Tactics.Orders.MEDIC.duplicate(true)
		party.append(C.plan_to_twenty(hero))
	return party


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var attempts := maxi(1,int(args[0])) if args.size() else 10
	for seed_value in [9181,34821]:
		for trial in ["tempest","crypt","citadel"]:
			for mode in ["base","wet","stop","acid","acidwet"]:
				var sim := Arena.new(squad(mode),{"trial":trial,"depth":3,"chain":"volley"},[],20,"deep",attempts,seed_value)
				while not sim.step():
					pass
				var report: Dictionary = sim.profile.report
				var m := D.metrics(report)
				print("%d %s %s %d/%d %.2f/h %.2f min/shard timeout=%d wipe=%d wet=%d" % [seed_value,trial,mode,m.wins,attempts,m.bosses,
					m.elapsed/(60.0*report.loot.shard) if report.loot.has("shard") else -1,report.get("timeout",0),report.get("wipe",0),report.members[0].get("wet_bonus",0)])
	quit()
