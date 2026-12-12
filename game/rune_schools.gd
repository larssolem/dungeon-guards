extends RefCounted

const Spellcraft = preload("res://game/spellcraft.gd")
static var ALL := Spellcraft.schools({
	"solar":{"title":"Solskrift","effect":"Hver vellykket solrune legger 4 skade til neste alliertes treff. Den andre gir også to åpninger.",
		"runes":["brand","sparkneedle","glimmer","sun_shard","ember_wall","convergence","zenith","corona","sunrise"]},
	"winter":{"title":"Rimkunst","effect":"Hver vellykket rimrune svekker neste fiendeangrep med minst 3. Den andre senker målets forsvar med 4.",
		"runes":["blizzard","rime_knot","frostbind","mirror_veil","tide","hush","eclipse","ice_lens","whiteout"]},
	"grove":{"title":"Livsvev","effect":"Hver vellykket livsrune gir fronten 4 skjold. Den andre gir i tillegg alle levende 6 skjold.",
		"runes":["aurora","life_bloom","warm_stitch","silver_thread","dawn_script","spring_rune","refuge","renewal","briar"]},
	"stars":{"title":"Stjernekunst","effect":"Hver vellykket stjernerune gir én åpning. Den andre fornyer gruppas hovedteknikker.",
		"runes":["iron_echo","sigil","stone_veil","arc_flash","fault","canopy","unwind","nova","star_map"]},
})


static func catalog(spells: Dictionary) -> Dictionary:
	var result := {}
	for id in spells:
		for school in ALL:
			if ALL[school].runes.has(id):
				result[id] = spells[id].merged({"school":school})
				break
		assert(result.has(id),"Unassigned school for " + id)
	return Spellcraft.extend(result)


static func apply(state: Dictionary, sheet: Dictionary, rune: Dictionary, event: Dictionary, hp: Array[int]) -> void:
	if sheet.get("school","") != rune.school or (rune.kind == "attack" and event.damage <= 0):
		return
	var count: int = sheet.get("school_casts",0) + 1
	sheet.school_casts = count
	event.school = rune.school
	event.school_cast = count
	event.text += " · %s × %d" % [ALL[rune.school].title,count]
	match rune.school:
		"thunder": state.opening = maxi(1,state.opening)
		"caustic": state.exposed = maxi(2,state.get("exposed",0))
		"venom": state.chill = maxi(2,state.chill)
		"sunlit": state.sheets[state.front].barrier += 4
		"shade": hp[event.actor] = mini(sheet.hp,hp[event.actor]+3)
		"iron": state.ward = maxi(state.get("ward",0),2)
		"solar":
			state.pulse_owner = event.actor
			state.pulse = state.get("pulse",0) + 4
			if count == 2:
				state.opening = maxi(state.opening,2)
		"winter":
			state.chill = maxi(state.chill,3)
			if count == 2:
				state.exposed = maxi(state.get("exposed",0),4)
		"grove":
			if state.has("sheets"):
				state.sheets[state.front].barrier += 4
				if count == 2:
					for i in range(hp.size()):
						if hp[i] > 0:
							state.sheets[i].barrier += 6
		"stars":
			state.opening = maxi(state.opening,1)
			if count == 2:
				for i in range(hp.size()):
					state.used.erase(i)
