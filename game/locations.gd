extends RefCounted

const Campaign = preload("res://game/campaign.gd")
const MINE := "mine"
const MINE_LABELS := {
	"entrance": "Inngangen", "crossing": "Veiskillet", "quiet": "Sjaktruten",
	"direct": "Hovedgangen", "goal": "Gruvekammeret",
}

static var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://game/locations.json"))
# catalog holds the ten original hand-built 3D scenes. The prologue is separate.
static var adventures := _adventures()
static var _by_id := _index()


static func _adventures() -> Array:
	var result := catalog.duplicate()
	for i in range(result.size()):
		result[i].number = i + 1
	Campaign.append_chapters(result)
	return result


static func get_location(id: String) -> Dictionary:
	return _by_id.get(id, {})


static func known(id: String) -> bool:
	return id == MINE or _by_id.has(id)


static func label(id: String, room: String, height: float) -> String:
	var location := get_location(id)
	var labels: Dictionary = location.get("labels", MINE_LABELS)
	if location.get("kind") == "house" and room != "goal" and height > 0.4:
		return "Trappa · %d. etasje" % (floori((height + .25) / 2.55) + 1)
	return labels[room]


static func _index() -> Dictionary:
	var entries := {}
	for location: Dictionary in adventures:
		entries[location.id] = location
	return entries
