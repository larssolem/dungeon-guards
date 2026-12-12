extends RefCounted

const Expedition = preload("res://game/expedition.gd")
const Loot = preload("res://game/loot.gd")
const Tactics = preload("res://game/party_tactics.gd")
const JOBS := {"ore":"athletics","amber":"survival","silk":"thievery"}
const GOALS := {"attempts":"Fullfør forsøk","wins":"Beseire bosser","level":"Nå nivå","gold":"Ha nok gull",
	"stock":"Samle til lager","find":"Finn utstyr","craft":"Lag i verkstedet"}
const INTERVAL := 180


static func row() -> Dictionary:
	return {"route":"deep","team":"","goal":"attempts","item":"","amount":3,"limit":20}


static func items(goal: String) -> Dictionary:
	var result := {}
	var keys := Loot.GOODS.keys()
	if goal == "find":
		keys = Loot.DROPS.keys() + Loot.FORGE.keys() + Loot.Heir.bases()
	elif goal == "craft":
		keys = Loot.CRAFTS.keys()
	for id in keys:
		result[id] = Loot.title(id)
	return result


static func order_error(step: Variant) -> String:
	if not step is Dictionary or step.get("route") not in ["deep","wild","keep"] or not GOALS.has(step.get("goal")):
		return "Ugyldig oppdrag."
	if not step.get("team") is String or not step.get("item") is String:
		return "Ugyldig oppdrag."
	var maximum := Expedition.MAX_LEVEL if step.goal == "level" else 99999
	if not step.get("amount") is int or not step.get("limit") is int or step.amount < 1 or step.amount > maximum or step.limit < 1 or step.limit > 999:
		return "Ugyldig oppdrag."
	if step.goal in ["stock","find","craft"] and not items(step.goal).has(step.item):
		return "Velg en gjenstand."
	return ""


static func validate(p: Dictionary, rows: Array, crews: Array) -> String:
	if rows.is_empty() or p.party.is_empty():
		return "Legg til et oppdrag."
	for step in rows:
		var error := order_error(step)
		if not error.is_empty():
			return error
		if step.team != "" and not p.presets.has(step.team):
			return "Et lagret oppsett mangler."
		var strategy: Dictionary = p.presets[step.team].plan if step.team != "" else p.strategy
		if step.goal == "find" and Loot.FORGE.has(step.item) and strategy.get("trial") != "citadel":
			return "Dette funnet krever Glødborgen."
		if step.goal == "find" and Loot.ITEMS.get(step.item,{}).has("hoard"):
			var item: Dictionary = Loot.ITEMS[step.item]
			if item.source != Loot.Heir.BOSSES[["deep","wild","keep"].find(step.route)] or strategy.get("depth",0) < item.depth:
				return "%s · Dybde ≥ %d" % [item.source,item.depth]
	return validate_crews(p,crews)


const BUILDINGS := {
	"hall":["Laugshall · tredje arbeidslag",150,8,8,8],
	"clinic":["Sykestue · fem sekunder kortere langhvile per trinn",80,4,6,2],
}


static func capacity(p: Dictionary) -> int:
	return 2 + int(p.get("hall",0))


static func upgrade(p: Dictionary, id: String) -> bool:
	if not BUILDINGS.has(id) or not p.run.is_empty():
		return false
	var rank: int = p.get(id,0) + 1
	var cost: Array = BUILDINGS[id]
	if rank > (1 if id == "hall" else 3) or p.gold < rank * cost[1]:
		return false
	var goods := ["ore","amber","silk"]
	for i in goods.size():
		if Loot.sellable(p,goods[i]) < rank * cost[i+2]:
			return false
	for i in goods.size():
		p.stock[goods[i]] -= rank * cost[i+2]
		if p.stock[goods[i]] == 0:
			p.stock.erase(goods[i])
	p.gold -= rank * cost[1]
	p[id] = rank
	return true


static func validate_crews(p: Dictionary, crews: Array) -> String:
	var used := []
	for crew in crews:
		if not crew is Dictionary or not p.presets.has(crew.get("team")) or not JOBS.has(crew.get("job")):
			return "Et lagret oppsett mangler."
		if used.has(crew.team) or crews.size() > capacity(p):
			return "Velg ulike oppsett for arbeidslagene."
		used.append(crew.team)
	return ""


static func prepare(p: Dictionary, seed_value: int) -> Dictionary:
	var level := Expedition.level_for(p.xp)
	var schedule := {"index":0,"rows":[],"workers":[],"log":[],"stock":{},"seed":seed_value,
		"xp":0,"gold":0,"wins":0,"trips":0,"crafted":0,"seconds":0,"work_time":0}
	for step in p.orders:
		var task: Dictionary = step.duplicate(true)
		var source: Dictionary = p.presets.get(step.team,{"party":p.party,"plan":p.strategy.merged({"tactic":p.tactic},true)})
		task.party = source.party.duplicate(true)
		task.plan = Tactics.strategy(source.plan)
		schedule.rows.append(task)
	# Workers use the saved build's trained skills. Magic equipment stays with the field party.
	for assignment in p.crews:
		var crew := {"team":assignment.team,"job":assignment.job,"count":0,"party":p.presets[assignment.team].party.duplicate(true)}
		_train(crew,p,level)
		schedule.workers.append(crew)
	return schedule


static func _train(crew: Dictionary, p: Dictionary, level: int) -> void:
	crew.dc = level+15
	crew.bonus = -100
	for worker in crew.party:
		for slot in Loot.SLOTS.keys() + ["engraving","sigil_a","sigil_b"]:
			worker.erase(slot)
		var stats := Expedition.stats(worker.build,level,p.training,worker.background,worker,p.prestige)
		crew.bonus = maxi(crew.bonus,stats[JOBS[crew.job]])


static func labor(p: Dictionary, seconds: int) -> void:
	var queue: Dictionary = p.guild
	var level := Expedition.level_for(p.xp)
	for crew in queue.workers:
		if crew.dc != level+15:
			if not crew.has("party"):
				crew.party = p.presets.get(crew.team,{}).get("party",[]).duplicate(true)
			if not crew.party.is_empty():
				_train(crew,p,level)
	queue.seconds += seconds
	queue.work_time += seconds
	while queue.work_time >= INTERVAL:
		queue.work_time -= INTERVAL
		var rng := RandomNumberGenerator.new()
		rng.seed = queue.seed
		for crew in queue.workers:
			var amount := 1 + int(rng.randi_range(1,20) + crew.bonus >= crew.dc)
			crew.count += amount
			p.stock[crew.job] = int(p.stock.get(crew.job,0)) + amount
			queue.stock[crew.job] = int(queue.stock.get(crew.job,0)) + amount
		queue.seed = rng.randi()


static func progress(p: Dictionary, task: Dictionary, initial := false) -> int:
	match task.goal:
		"level": return Expedition.level_for(p.xp)
		"gold": return p.gold
		"stock": return p.stock.get(task.item,0)
		"craft": return task.get("made",0)
		"find": return task.get("found",0)
		"wins": return 0 if initial else p.report.clears
	return 0 if initial else p.report.clears + p.report.retreats


static func produce(p: Dictionary, task: Dictionary) -> void:
	if task.goal != "craft":
		return
	while task.get("made",0) < task.amount and Loot.trade(p,"craft",task.item):
		task.made = int(task.get("made",0)) + 1
		p.guild.crafted += 1


# Count a find only after automatic sorting has actually kept it.
static func kept(p: Dictionary, item: String) -> void:
	if p.get("guild",{}).is_empty():
		return
	var task: Dictionary = p.guild.rows[p.guild.index]
	if task.goal == "find" and Loot.ITEMS.get(item,{}).get("base",item) == task.item:
		task.found = int(task.get("found",0)) + 1


static func settle(p: Dictionary, run: Dictionary) -> bool:
	var q: Dictionary = p.guild
	var task: Dictionary = q.rows[q.index]
	labor(p,run.duration)
	q.gold += run.gold
	q.xp += run.xp
	produce(p,task)
	return progress(p,task) >= task.amount


static func log_step(p: Dictionary, result: String, initial := false) -> void:
	var q: Dictionary = p.guild
	var task: Dictionary = q.rows[q.index]
	var tries: int = 0 if initial else p.report.clears + p.report.retreats
	q.trips += tries
	q.wins += 0 if initial else p.report.clears
	q.log.append({"index":q.index,"result":result,"amount":progress(p,task,initial),"trips":tries})


static func finish(p: Dictionary, message: String) -> void:
	if p.get("guild",{}).is_empty():
		return
	p.guild.reason = message
	p.last_guild = p.guild
	p.guild = {}
	if not p.report.is_empty():
		p.report.guild_result = message


static func description(step: Dictionary) -> String:
	var text: String = GOALS[step.goal]
	if step.goal in ["stock","find","craft"]:
		text += " · " + Loot.title(step.item)
	return text + " × %d" % step.amount
