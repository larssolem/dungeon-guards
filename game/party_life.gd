extends RefCounted

const IMPACT := .30
const DURATION := .64


# Read the latest change in each slot's health, independent of the current
# actor. Several log entries may belong to the same visual event.
static func sample(events: Array, index: int, elapsed: float) -> Array:
	var states := []
	if index < 0 or index >= events.size():
		return states
	var hp: Array = events[index].get("party_hp",[])
	for slot in hp.size():
		states.append(_slot(events,index,elapsed,slot,int(hp[slot]) <= 0))
	return states


static func _slot(events: Array, index: int, elapsed: float, slot: int, dead: bool) -> Dictionary:
	var start := index
	while start > 0:
		# No need to search a living hero's history once a rise would be over.
		if not dead and elapsed-float(events[start].get("at",0)) >= IMPACT+DURATION:
			return {}
		# Ignore intermediate health values within a single timestamp.
		if events[start-1].get("at",0) == events[start].get("at",0):
			start -= 1
			continue
		var before: Array = events[start-1].get("party_hp",[])
		if slot >= before.size() or (int(before[slot]) <= 0) != dead:
			break
		start -= 1
	var event: Dictionary = events[start]
	if start == 0:
		return {"down":1., "room":event.get("room",""), "dead":true} if dead else {}
	var age := elapsed-float(event.get("at",0))-IMPACT
	if dead and age < 0.:
		return {}
	var progress := clampf(age/DURATION,0.,1.)
	var fallen := start
	if not dead:
		while fallen > 0 and events[fallen-1].get("room","") == event.get("room",""):
			var previous: Array = events[fallen-1].get("party_hp",[])
			if slot >= previous.size() or previous[slot] > 0:
				break
			fallen -= 1
	return {"index":fallen,"down":progress if dead else 1.-progress, "room":event.get("room",""), "dead":dead}
