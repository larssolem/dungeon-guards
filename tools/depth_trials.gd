extends SceneTree

const Search = preload("res://game/build_search.gd")
const Characters = preload("res://game/characters.gd")
const Dungeons = preload("res://game/dungeons.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var attempts := 30 if args.is_empty() else maxi(1,int(args[0]))
	var depth := 3 if args.size() < 2 else int(args[1])
	var trial := "citadel" if args.size() < 3 else args[2]
	var party := Characters.starter_party()
	for i in range(party.size()):
		party[i] = Characters.plan_to_twenty(party[i])
		party[i].socket = "ruby" if i % 2 == 0 else "sapphire"
	var search := Search.new(party,{"trial":trial,"depth":depth},[],20,"deep",attempts,0,"bosses")
	while not search.step():
		pass
	print("%s depth %d · %d simulations" % [trial,depth,search.total()])
	for result in search.finalists:
		var stats := Dungeons.metrics(result.report)
		print("%s: %d/%d · %.2f bosses/h · %d shards · %d timeouts · %d wipes" % [
			result.label,stats.wins,attempts,stats.bosses,result.report.loot.get("shard",0),
			result.report.get("timeout",0),result.report.get("wipe",0)])

	var options := search.finalists.slice(1).filter(func(item): return not item.has("cleanses"))
	if depth >= 9 and not options.is_empty():
		var entry: Dictionary = options[0]
		for mode in ["leaf","shelter"]:
			var adjusted: Array = entry.party.duplicate(true)
			var plan: Dictionary = entry.plan.duplicate()
			if mode == "leaf":
				for hero in adjusted:
					hero.charm = "leaf"
			else:
				plan.chain = "shelter"
			var control := Search.Arena.new(adjusted,plan,[],20,"deep",attempts,Search.VALIDATION,0)
			while not control.step():
				pass
			var report: Dictionary = control.profile.report
			var stats := Dungeons.metrics(report)
			print("%s: %d/%d · %.2f bosses/h · %d timeouts · %d wipes · %d poison" % [
				mode,stats.wins,attempts,stats.bosses,report.get("timeout",0),report.get("wipe",0),report.get("poison",0)])
	quit()
