extends RefCounted

const Dungeons = preload("res://game/dungeons.gd")
const Expedition = preload("res://game/expedition.gd")
const Store = preload("res://game/profile_store.gd")
const SEED := 392148

var profile := Store.fresh()
var first_seed: int
var total: int
var level_xp: int


func _init(party: Array, plan: Dictionary, training: Array, level: int, route: String, count: int, seed_value := SEED, prestige := 0) -> void:
	profile.simulation = true
	first_seed = seed_value
	total = count
	level_xp = (level - 1) * Expedition.XP_PER_LEVEL
	profile.prestige = Expedition.Prestige.rank(prestige)
	profile.xp = level_xp
	profile.training = training.duplicate()
	Dungeons.set_party(profile, party.duplicate(true))
	Dungeons.set_strategy(profile, plan)
	Dungeons.start(profile, route, total, 0, first_seed, 0.0)
	profile.erase("simulation")


func completed() -> int:
	return profile.report.clears + profile.report.retreats


# Advance one deadline at a time, so a web build can yield between floors.
# Reset the seed between attempts so an early defeat never shifts the next map.
func step() -> bool:
	if profile.run.is_empty():
		return true
	if profile.run.get("rest", false):
		profile.dungeon.seed = first_seed + completed()
	profile.xp = level_xp
	profile.simulation = true
	Dungeons.advance(profile, profile.run.started_at + profile.run.duration, 1)
	profile.erase("simulation")
	if profile.run.is_empty():
		# Project continuous farming including the rest after the final attempt.
		profile.report.rest_seconds += Dungeons.REST_SECONDS
		return true
	return false
