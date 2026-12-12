extends RefCounted

const Arena = preload("res://game/training_arena.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Discipline = preload("res://game/discipline.gd")
const METRICS := {"bosses":"Bosser per time","gold":"Gull per time","items":"Utstyr per time","win_rate":"Seiersprosent"}
const LOCKS := {"targeting":"Målvalg","sequence":"Kjede eller fase","gain_mode":"Kraft","branch":"Gren"}
const PROBE := 3
const VALIDATION := Arena.SEED + 30000

var locks := {}
var candidates := []
var finalists := []
var objective: String
var job: Arena
var tested := 0
var baseline: Dictionary
var training: Array
var level: int
var route: String
var prestige: int
var count: int
var single := -1:
	set(value):
		single = value
		_select_cleaner()
var cleaner := -1


func _init(party: Array, plan: Dictionary, skills: Array, at_level: int, dungeon: String, attempts: int, ranks: int, metric: String) -> void:
	baseline = {"party":party.duplicate(true),"plan":plan.duplicate(true),"label":"Utkast"}
	training = skills.duplicate()
	level = at_level
	route = dungeon
	prestige = ranks
	count = attempts
	objective = metric
	_select_cleaner()
	for target in ["weak","support","threat","element"]:
		for chain in ["volley","shelter","rhythm"]:
			for focus in Discipline.FOCUS:
				for branch in Discipline.BRANCHES:
					candidates.append([target,chain,focus,branch])


func _select_cleaner() -> void:
	cleaner = -1
	if baseline.plan.get("depth",0) < 9:
		return
	for i in range(baseline.party.size()):
		if single >= 0 and single != i:
			continue
		var actor: Dictionary = baseline.party[i]
		for config in [actor] + actor.get("profiles",{}).values():
			if not config.get("rules",[]).any(func(rule): return rule.action == "cleanse"):
				if cleaner < 0 or actor.build == "warden":
					cleaner = i


func restrict(fixed: Dictionary) -> void:
	locks = fixed.duplicate()
	# Keep a single representative per free combination.
	var defaults: Array = candidates[0]
	candidates = candidates.filter(func(row):
		for i in range(LOCKS.size()):
			if locks.get(LOCKS.keys()[i],false) and row[i] != defaults[i]:
				return false
		return true)


func variant(key: Array) -> Dictionary:
	var entry := baseline.duplicate(true)
	if single < 0 and not locks.get("sequence",false):
		entry.plan.chain = key[1]
	var parts := [Tactics.TARGETS[key[0]],Discipline.CHAINS[key[1]],
		Discipline.FOCUS[key[2]].get_slice(" · ",0),Discipline.BRANCHES[key[3]].get_slice(" · ",0)]
	if single >= 0:
		parts[1] = {"volley":"Alle kamper","shelter":"Krise","rhythm":"Offensiv"}[key[1]]
	for i in range(parts.size()):
		if locks.get(LOCKS.keys()[i],false):
			parts[i] = "Lås · "+LOCKS.values()[i]
	entry.label = (entry.party[single].name+" · " if single >= 0 else "")+" · ".join(parts)
	for slot in range(entry.party.size()):
		if single >= 0 and slot != single:
			continue
		var actor: Dictionary = entry.party[slot]
		if not locks.get("gain_mode",false):
			actor.gain_mode = key[2]
		if not locks.get("branch",false):
			actor.branch = key[3]
		for config in [actor] + actor.get("profiles",{}).values():
			if not locks.get("targeting",false):
				config.targeting = key[0]
			# Append only. Never change numbering or displace the player's rules.
			var rules: Array = config.get("rules",[])
			if not is_same(config,actor.get("profiles",{}).get("empty")) and not rules.any(func(rule): return rule.action in ["release","hybrid"]):
				var move := {"when":"charge","limit":2,"scope":"any","action":"release"}
				if actor.build == "medic":
					move.merge({"join":"and","when2":"ally","limit2":65})
				rules.append(move)
				config.rules = rules
			if single >= 0 and not locks.get("sequence",false):
				for rule in rules:
					if rule.action in ["release","hybrid"]:
						if key[1] == "volley":
							rule.erase("posture")
						else:
							rule.posture = "guard" if key[1] == "shelter" else "strike"
	return entry


func total() -> int:
	return candidates.size() * PROBE + (mini(3,candidates.size()) + 1 + int(cleaner >= 0)) * count


func progress() -> int:
	return tested + (job.completed() if job else 0)


func _score(entry: Dictionary) -> void:
	entry.report = job.profile.report
	var values := Dungeons.metrics(entry.report)
	entry.score = values[objective]
	entry.wins = values.wins
	entry.stages = entry.report.stages


static func better(left: Dictionary, right: Dictionary) -> bool:
	if left.score != right.score:
		return left.score > right.score
	if left.wins != right.wins:
		return left.wins > right.wins
	return left.stages > right.stages


func step() -> bool:
	var probing := tested < candidates.size() * PROBE
	var index := floori(tested / float(PROBE)) if probing else floori((tested - candidates.size()*PROBE) / float(count))
	if not job:
		var entry: Dictionary = variant(candidates[index]) if probing else finalists[index]
		job = Arena.new(entry.party,entry.plan,training,level,route,PROBE if probing else count,
			Arena.SEED if probing else VALIDATION,prestige)
	if not job.step():
		return false
	if probing:
		var result := variant(candidates[index])
		_score(result)
		result.erase("report")
		finalists.append(result)
		finalists.sort_custom(better)
		if finalists.size() > 3:
			finalists.pop_back()
		tested += PROBE
		if tested == candidates.size()*PROBE:
			finalists.push_front(baseline)
	else:
		_score(finalists[index])
		tested += count
		if index == mini(3,candidates.size()) and cleaner >= 0:
			var ranked := finalists.slice(1)
			ranked.sort_custom(better)
			var alternative: Dictionary = ranked[0].duplicate(true)
			alternative.erase("report")
			var slot := single if single >= 0 else cleaner
			var actor: Dictionary = alternative.party[slot]
			for config in [actor] + actor.get("profiles",{}).values():
				if not config.has("rules"):
					config.rules = []
				if not config.rules.any(func(rule): return rule.action == "cleanse"):
					Tactics.prepend_rule(config.rules,{"scope":"boss","when":"poison","limit":1,"action":"cleanse"})
			alternative.label += " · Rens #%d" % (slot+1)
			alternative.cleanses = true
			finalists.append(alternative)
	job = null
	if tested == total():
		finalists.pop_front()
		finalists.sort_custom(better)
		finalists.push_front(baseline)
		return true
	return false
