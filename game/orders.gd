extends RefCounted

const Status = preload("res://game/afflictions.gd")
const SKIPS := {
	"posture":"Annen kampfase","charge":"Kraft eller evne mangler",
	"budget":"Grensen er nådd","reserve":"Resonans reservert","control":"Handling sperret eller mål mangler",
	"priority":"Tidligere regel valgt", "scope":"Feil kamptype", "condition":"Vilkår ikke oppfylt", "missing":"Mangler evne", "supply":"Tom for vers eller brygg",
	"channel":"Resonans full eller inaktiv", "breach":"Brudd utilgjengelig", "spent":"Formel brukt",
	"resonance":"For lite resonans", "patient":"Ingen egnet pasient", "treat":"Behandling utilgjengelig",
	"rune":"Ingen brukbar formel",
}
const PROFILES := {"pack":"Flere fiender","boss":"Bossfase 2+","empty":"Under 2 kraft","danger":"Brann eller gift","elite":"Støttefiende"}
const MEDIC := [
	{"scope":"any","when":"down","limit":1,"action":"rescue"},
	{"scope":"boss","when":"front_below","limit":30,"action":"strong_heal"},
	{"scope":"any","when":"hurt","limit":3,"action":"mass_heal"},
	{"scope":"any","when":"infected","limit":1,"action":"cleanse"},
	{"scope":"any","when":"low_power","limit":25,"action":"double"},
	{"scope":"any","when":"weak_holy","limit":1,"action":"smite"},
	{"scope":"any","when":"always","limit":1,"action":"double"}]


static func conditions(data: Dictionary) -> Dictionary:
	data.front_below = "Frontens HP <"
	data.acted = "Vent til figur har handlet"
	data.drench_ready = "Alliert har brukt Gjennombløt"
	for key in Status.TYPES:
		for prefix in ["immune","weak","resist","intent","type"]:
			data[prefix+"_"+key] = {"immune":"Immun","weak":"Svakhet","resist":"Motstand","intent":"Varslet angrep","type":"Første rune eller angrep"}[prefix]+" · "+Status.TYPES[key]
	for key in Status.NAMES:
		for i in range(5):
			data["timer_%d_%s" % [i,key]] = ("Mål" if not i else "Figur %d" % i)+" · "+Status.NAMES[key]+" ≥"
	return data


static func profile(hero: Dictionary, state: Dictionary, actor: int) -> Dictionary:
	for key in PROFILES:
		if not hero.get("profiles",{}).has(key):
			continue
		var matches := false
		match key:
			"pack": matches = state.count > 1
			"boss": matches = state.boss and state.phase >= 2
			"empty": matches = state.sheets[actor].charge < 2
			"danger": matches = state.get("burning",false) or state.get("poison",0)>0 or state.ailments.keys().any(func(i): return (not state.has("hp") or state.hp[i] > 0) and (state.ailments[i].has("toxic") or state.ailments[i].has("burn")))
			"elite":
				for i in range(state.foes.size()):
					if state.foes[i].has("elite") and preload("res://game/battlefield.gd").life(state,i) > 0:
						matches = true
						break
		if matches:
			return hero.profiles[key].merged({"reason":PROFILES[key]})
	return hero


static func read(condition: String, c: Dictionary, n: int) -> int:
	var state: Dictionary = c.combat
	var foe: Dictionary = state.foes[state.target]
	var kind := condition.get_slice("_",1)
	match condition.get_slice("_",0):
		"timer":
			var slot := int(kind)
			return state.ailments.get(slot-1,{}).get(condition.get_slice("_",2),{}).get("turns",0) if slot else foe.status.get(condition.get_slice("_",2),{}).get("turns",0)
		"acted": return int(state.acted.has(n-1))
		"drench": return int(state.get("drenched",false))
		"immune": return int(Status.factor(foe,kind) == 0)
		"weak": return int(Status.factor(foe,kind) > 1)
		"resist": return int(Status.factor(foe,kind) == 0.5)
		"intent": return int(state.intent == kind and state.incantation != "")
		"type": return int(c.damage_type == kind)
	return 0


static func actual(condition: String, n: int, c: Dictionary, hp: Array, maximum: Array) -> String:
	var i: int = c.actor
	match condition:
		"charge": return "%d/%d" % [c.combat.sheets[i].charge,n]
		"low_power": return "%d%% / %d%%" % [25*c.combat.sheets[i].charge,n]
		"down": return "%d/%d" % [hp.filter(func(v): return v<=0).size(),n]
		"hurt","infected": return "%d/%d" % [count(condition,c,hp,maximum),n]
		"front","front_below": i = c.front
		"slot1","slot2","slot3","slot4": i = int(condition.right(1))-1
		"ally": i = preload("res://game/party_tactics.gd").lowest(hp,maximum)
		"team": return "%.1f%% / %d%%" % [100.0*hp.map(func(v): return maxi(0,v)).reduce(func(a,b): return a+b,0)/maximum.reduce(func(a,b): return a+b,0),n]
		"round","exact": return "%d/%d" % [c.round+1,n]
		"phase": return "%d/%d" % [c.combat.phase,n]
		"resonance","charging": return "%d/%d" % [c.combat.camp.get("resonance",0),n]
		"supply": return "%d/%d" % [c.supply,n]
		"foe": return "%.1f%% / %d%%" % [100.0*c.hp/c.max_hp,n]
		"self": pass
		_:
			if condition.begins_with("timer_"):
				return "%d/%d" % [read(condition,c,n),n]
			return ""
	return "%.1f%% / %d%%" % [100.0*maxi(0,hp[i])/maximum[i],n] if i >= 0 and i < hp.size() else "—"


static func count(condition: String, context: Dictionary, hp: Array, maximum: Array) -> int:
	var total := 0
	for i in range(hp.size()):
		if hp[i] <= 0:
			continue
		if condition == "hurt":
			total += int(hp[i]*100 < maximum[i]*60)
		elif not context.combat.sheets[i].powers.has("antidote") and (context.combat.ailments[i].has("toxic") or context.combat.get("poison",0) > 0):
			total += 1
	return total


# Keep initiative stable for independent actors. An unconditional fallback
# ends the search for waits. Only break a cycle at a member of that cycle.
static func sequence(order: Array, party: Array, state: Dictionary) -> Array:
	var waiting := {}
	for actor in order:
		waiting[actor] = []
		for rule in profile(party[actor],state,actor).get("rules",[]):
			if rule.scope != "any" and (rule.scope == "boss") != state.boss:
				continue
			if rule.get("join") == "or":
				continue
			var dependencies := []
			for suffix in ["","2"]:
				var condition: String = rule.get("when"+suffix,"")
				var negate: bool = rule.get("negate"+suffix,false)
				if condition == "exact" and (rule["limit"+suffix] == state.round+1) == negate:
					dependencies.clear()
					break
				if condition == "acted" and not negate:
					var other: int = rule["limit"+suffix]-1
					if other in order and actor != other:
						dependencies.append(other)
			waiting[actor].append_array(dependencies)
			if rule.when == "always" and not rule.has("when2") and not rule.get("negate",false) \
					and not rule.has("groups") and not rule.has("posture") and not rule.has("budget"):
				break
	var result := []
	var pending := order.duplicate()
	while not pending.is_empty():
		var index := pending.find_custom(func(i): return not waiting[i].any(pending.has))
		if index < 0:
			var path := []
			var current: int = pending[0]
			while current not in path:
				path.append(current)
				current = waiting[current].filter(pending.has)[0]
			index = pending.find(current)
		result.append(pending.pop_at(index))
	return result
