extends RefCounted

const QUIET_TRIALS := {
	"lock": "dirk opp en låst rist",
	"ledge": "balanser over en avsats",
	"sneak": "snik deg gjennom dekning",
	"disarm": "uskadeliggjør snora",
}
const DIRECT_TRIALS := {
	"guard": "møt en vakt i kamp",
	"bandit": "møt en plyndrer i kamp",
	"cave_rat": "møt en stor grotrotte i kamp",
	"rubble": "rydd en blokkert passasje",
}
const DEFAULT := {
	"title": "Den stengte gruven",
	"brief": "En gruvearbeider sitter fast bak porten. Finn en vei inn og få henne ut.",
	"quiet_trial": "lock",
	"quiet_intro": "En låst rist stenger servicesjakten.",
	"direct_trial": "guard",
	"direct_intro": "En vakt sperrer hovedgangen til gruvekammeret.",
	"ending": "Porten åpnes fra innsiden. Gruvearbeideren følger deg tilbake til leiren.",
}

static func schema(fixed := {}) -> Dictionary:
	var quiet: Array = [fixed.quiet_trial] if fixed.has("quiet_trial") and fixed.has("direct_trial") else ["lock", "ledge"]
	var direct: Array = [fixed.direct_trial] if fixed.has("quiet_trial") and fixed.has("direct_trial") else ["guard", "cave_rat", "rubble"]
	return {
		"type": "object",
		"additionalProperties": false,
		"properties": {
			"title": {"type": "string"},
			"brief": {"type": "string"},
			"quiet_trial": {"type": "string", "enum": quiet},
			"quiet_intro": {"type": "string"},
			"direct_trial": {"type": "string", "enum": direct},
			"direct_intro": {"type": "string"},
			"ending": {"type": "string"},
		},
		"required": DEFAULT.keys(),
	}


static func validated(payload: Variant) -> Dictionary:
	if not payload is Dictionary:
		return {}
	if payload.size() != DEFAULT.size():
		return {}

	var adventure := {}
	for key: String in DEFAULT:
		var value: Variant = payload.get(key)
		if not value is String:
			return {}
		var clean: String = value.strip_edges()
		var limit := 50 if key == "title" else 220
		if clean.is_empty() or clean.length() > limit:
			return {}
		adventure[key] = clean

	if not QUIET_TRIALS.has(adventure.quiet_trial) or not DIRECT_TRIALS.has(adventure.direct_trial):
		return {}
	return adventure
