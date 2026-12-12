extends RefCounted

# One optional technique per adventurer. A mark persists until another
# party member hits this foe, or the foe falls. Wards never stack.
static var ALL := preload("res://game/frontier.gd").catalog({
	"upbeat":{"title":"Opptakt","effect":"+2 på gruppas neste angrep og +1 forsvar mot neste angrep.","build":"skald","level":1,"opening":1,"ward":1},
	"antiphon":{"title":"Vekselsang","effect":"Merk målet for +4 skade og helbred 3 HP.","build":"skald","level":3,"mark":4,"heal":3},
	"coda":{"title":"Sluttakkord","effect":"+6 skade mot merket mål og +2 på gruppas neste to angrep.","build":"skald","level":6,"exploit":6,"opening":2},
	"frost_salt":{"title":"Frostsalt","effect":"+1 skade og −2 på fiendens neste angrep.","build":"alchemist","level":1,"damage":1,"chill":2},
	"vapor":{"title":"Sølvdamp","effect":"Helbred 4 HP og gi fronten +2 forsvar mot neste angrep.","build":"alchemist","level":3,"heal":4,"ward":2},
	"catalyst":{"title":"Katalyse","effect":"+7 skade mot svekket mål og merk for +3 skade.","build":"alchemist","level":6,"shatter":7,"mark":3},
	"dust": {"title":"Blindstøv", "effect":"Fiendens neste angrep får −3.", "build":"rogue", "level":1, "chill":3},
	"nick": {"title":"Dolkmerke", "effect":"Merk målet. Neste allierte som treffer det gir +5 skade.", "build":"rogue", "level":3, "mark":5},
	"ambush": {"title":"Skyggesprang", "effect":"+2 skade. Mot et merket mål gir du ytterligere 5 skade.", "build":"rogue", "level":6, "damage":2, "exploit":5},
	"bash": {"title":"Skjoldstøt", "effect":"+1 skade og −1 på fiendens neste angrep.", "build":"fighter", "level":1, "damage":1, "chill":1},
	"sunder": {"title":"Bryt garden", "effect":"Merk målet for +3 skade fra neste allierte og gi +2 på neste angrep.", "build":"fighter", "level":3, "mark":3, "opening":1},
	"shatter": {"title":"Knus isen", "effect":"+2 skade, eller +8 mot en svekket fiende.", "build":"fighter", "level":6, "damage":2, "shatter":6},
	"brace": {"title":"Stå vakt", "effect":"Gi fronten +3 forsvar mot neste angrep.", "build":"warden", "level":1, "ward":3},
	"rally": {"title":"Samle rekkene", "effect":"Gi fronten +2 forsvar og helbred den mest sårede med 3 HP.", "build":"warden", "level":3, "ward":2, "heal":3},
	"bastion": {"title":"Bastion", "effect":"Gi fronten +4 forsvar og merk målet for +3 skade fra neste allierte.", "build":"warden", "level":6, "ward":4, "mark":3},
	"tonic": {"title":"Styrkedrikk", "effect":"Helbred den mest sårede med 3 HP.", "build":"medic", "level":1, "heal":3},
	"focus": {"title":"Klar tanke", "effect":"Gruppas neste to angrep får +2 på kastet.", "build":"medic", "level":3, "opening":2},
	"revive": {"title":"Livsgnist", "effect":"Helbred den mest sårede med 7 HP og gi fronten +1 forsvar.", "build":"medic", "level":6, "heal":7, "ward":1},
	"snare": {"title":"Isfelle", "effect":"Fiendens neste angrep får −2. Merk målet for +2 skade fra neste allierte.", "build":"ranger", "level":1, "chill":2, "mark":2},
	"volley": {"title":"Pilhagl", "effect":"+2 skade og +2 på gruppas neste to angrep.", "build":"ranger", "level":3, "damage":2, "opening":2},
	"falcon_eye": {"title":"Falkeblikk", "effect":"Merk målet for +7 skade fra neste allierte.", "build":"ranger", "level":6, "mark":7},
	"frost_touch": {"title":"Frostberøring", "effect":"Fiendens neste angrep får −2.", "build":"runecaster", "level":1, "chill":2},
	"siphon": {"title":"Livstapning", "effect":"+1 skade og 4 HP til den mest sårede.", "build":"runecaster", "level":3, "damage":1, "heal":4},
	"detonate": {"title":"Stjernebrudd", "effect":"+1 skade og 7 ekstra mot et merket mål.", "build":"runecaster", "level":6, "damage":1, "exploit":7},
},"tech")


static func active(member: Dictionary, level: int, prestige := 0) -> String:
	var id: String = member.get("technique", "")
	if ALL.has(id) and ALL[id].build == member.build and level >= ALL[id].level:
		return id
	var previous: String = member.get("previous_technique","")
	if ALL.has(previous) and ALL[previous].build == member.build and level >= ALL[previous].level:
		return previous
	if prestige > 0 and ALL.has(id) and ALL[id].build == member.build:
		for candidate in ALL:
			if ALL[candidate].build == member.build and ALL[candidate].level == 1:
				return candidate
	return ""


static func hit(state: Dictionary, actor: int, id: String, damage: int, _remaining: int,
		hp: Array[int], maximum: Array[int], spell := {}) -> Dictionary:
	var outcome := {"damage":damage}
	if damage <= 0:
		return outcome
	var combo: bool = state.get("mark", 0) > 0 and state.marker != actor
	if combo:
		outcome.combo = state.mark
		outcome.damage += state.mark
		state.mark = 0
	var mark: int = spell.get("mark", 0)
	# One trigger per hit. A second class has its own once-per-fight budget.
	var secondary: bool = state.has("sheets") and not id.is_empty() and state.sheets[actor].get("secondary_technique","") == id
	var key := -1 - actor if secondary else actor
	if not id.is_empty() and not state.used.has(key):
		state.used[key] = true
		if secondary:
			outcome.secondary_technique = id
		outcome.technique = id
		var tech: Dictionary = ALL[id]
		outcome.damage += int(tech.get("damage", 0))
		if combo:
			outcome.combo += int(tech.get("exploit", 0))
			outcome.damage += int(tech.get("exploit", 0))
		if state.chill > 0 or state.get("exposed",0) > 0:
			outcome.damage += int(tech.get("shatter", 0))
		state.chill = maxi(state.chill, tech.get("chill", 0))
		state.ward = maxi(state.ward, tech.get("ward", 0))
		state.opening = maxi(state.opening, tech.get("opening", 0))
		mark = maxi(mark, tech.get("mark", 0))
		if tech.has("heal"):
			var missing := 0
			var patient := -1
			for i in range(hp.size()):
				var lost := maximum[i] - maxi(0, hp[i])
				if lost > missing:
					missing = lost
					patient = i
			outcome.excess = maxi(0, tech.heal - missing)
			if patient >= 0:
				outcome.aid = mini(missing, tech.heal)
				outcome.patient = patient
				hp[patient] = maxi(0, hp[patient]) + int(outcome.aid)
	if mark > 0 and mark >= state.get("mark", 0):
		state.mark = mark
		state.marker = actor
		outcome.mark = mark
	return outcome


static func finish(state: Dictionary, outcome: Dictionary, remaining: int) -> void:
	if remaining <= 0:
		state.mark = 0
		outcome.erase("mark")


static func annotate(event: Dictionary, outcome: Dictionary) -> void:
	event.merge(outcome, true)
	if outcome.has("technique"):
		event.text = ALL[outcome.technique].title + " · " + event.text
	if outcome.has("combo"):
		event.text += " · Kombinasjon +%d" % outcome.combo
	if outcome.has("mark"):
		event.text += " · Merke +%d" % outcome.mark
	if outcome.has("aid"):
		event.text += " · +%d HP" % outcome.aid
