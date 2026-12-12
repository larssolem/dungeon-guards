extends RefCounted

# Week zero starts on Monday 1970-01-05 UTC. Read the departure time once.
const MONDAY := 345600
const WEEK := 604800
const MEDALS := ["Livvaktens merke","Stormløperens merke","Stålvaktens merke"]
const PRIZE := {"shard":5,"gem":1}


static func week_at(now: float) -> int:
	return floori((now - MONDAY) / WEEK)


static func weekly_code(week: int) -> int:
	return 1 + posmod(week * 7919 + 9180,999999)


static func next_rotation(week: int) -> String:
	return Time.get_date_string_from_unix_time(MONDAY + (week+1)*WEEK)


static func goal(code: int, stages: int) -> String:
	match code % 3:
		0: return "Vinn uten at noen faller, også underveis."
		1: return "Vinn innen " + duration(105*stages) + "."
		_: return "Vinn med minst halvparten av gruppas HP igjen."


static func key(code: int, field: String) -> String:
	return "expedition_%d_%s" % [code,field]


static func duration(seconds: int) -> String:
	return "%d min %02d s" % [floori(seconds/60.0),seconds%60]


static func best(records: Dictionary, code: int) -> String:
	var seconds: int = records.get(key(code,"best"),0)
	return "—" if seconds == 0 else duration(seconds)


static func begin(report: Dictionary, code: int, now: float) -> void:
	report.challenge = code
	report.fallen = false
	var week := week_at(now)
	if code == weekly_code(week):
		report.week = week


static func track(report: Dictionary, run: Dictionary) -> void:
	if report.get("fallen",true) or report.challenge % 3 != 0:
		return
	for event in run.events:
		if event.party_hp.has(0):
			report.fallen = true
			return


static func _met(report: Dictionary, run: Dictionary) -> bool:
	match report.challenge % 3:
		0: return not report.get("fallen",true)
		1: return report.seconds <= report.stages * 105
		_: return run.events.back().hp * 2 >= run.max_hp


# Settle in the same transaction as the final stage. Replays can improve the
# time, but the weekly chest belongs to the departure week and is paid once.
static func finish(profile: Dictionary, run: Dictionary) -> void:
	var report: Dictionary = profile.report
	if report.has("objective_met"):
		return
	var code: int = report.challenge
	var records: Dictionary = profile.records
	var attempts := key(code,"attempts")
	records[attempts] = int(records.get(attempts,0))+1
	report.objective_met = report.clears > 0 and _met(report,run)
	if report.clears == 0:
		return
	var fastest := key(code,"best")
	if not records.has(fastest) or report.seconds < records[fastest]:
		records[fastest] = report.seconds
		report.new_best = true
	if not report.objective_met:
		return
	records[key(code,"medal")] = 1
	if not report.has("week") or weekly_code(report.week) != code:
		return
	var chest := "weekly_" + str(report.week)
	if records.has(chest):
		return
	records[chest] = 1
	report.weekly_prize = true
	for id in PRIZE:
		profile.stock[id] = int(profile.stock.get(id,0)) + PRIZE[id]
		report.loot[id] = int(report.loot.get(id,0)) + PRIZE[id]
