extends RefCounted

const Locations = preload("res://game/locations.gd")
const Layout = preload("res://game/mine_layout.gd")

const HERO_FIGHT_OFFSET := Vector3(-0.73, 0, 0.12)
const MINE_ENEMY := Vector3(1.84, 0, 11.91)
const MINE_CAPTIVE := Vector3(25.29, 0, -0.19)
const BONUSES := {
	"coins": {"text": "En gjemt pung gir 4 ekstra gull.", "gold": 4, "xp": 0},
	"notes": {"text": "Et sett nyttige feltnotater gir 3 ekstra XP.", "gold": 0, "xp": 3},
}

static var _catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/expedition_variants.json"))


static func for_seed(location: String, seed_value: int) -> Dictionary:
	var variants: Dictionary = _catalog.get(location, {})
	if variants.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	# Use a separate stream so rolling placements does not consume combat or skill rolls.
	rng.seed = seed_value ^ 0x5ee7a
	var patrol: Array = _pick(variants.patrols, rng)
	var goal := point(_pick(variants.goals, rng))
	var rules: Array = _pick(variants.conditions, rng)
	var setup := {
		"rooms": {"entrance": point(_pick(variants.entrances, rng)), "direct": point(patrol[0]), "goal": goal},
		"enemy": point(patrol[1]),
		"condition": {"name": rules[0], "text": rules[1], "quiet_dc": rules[2], "direct_dc": rules[3], "enemy_hp": rules[4]},
	}
	if variants.has("captives"):
		setup.captive = point(_pick(variants.captives, rng))
	match rng.randi_range(0, 3):
		2:
			setup.bonus = {"id": "coins", "position": goal + point(variants.find_offset)}
		3:
			setup.bonus = {"id": "notes", "position": goal + point(variants.find_offset)}
	return setup


static func rooms(location: String, setup: Dictionary) -> Dictionary:
	var positions := Layout.positions(location).duplicate()
	positions.merge(setup.get("rooms", {}), true)
	return positions


static func enemy(location: String, stop: Vector3, setup: Dictionary) -> Vector3:
	var original := MINE_ENEMY if location == Locations.MINE else stop + Vector3(.85, 0, -.1)
	return setup.get("enemy", original)


static func point(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


static func _pick(candidates: Array, rng: RandomNumberGenerator) -> Variant:
	return candidates[rng.randi_range(0, candidates.size() - 1)]
