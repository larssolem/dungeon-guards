extends RefCounted

# An expedition stage owns the pool, including the interval between fights.
const CAP := 3
const SPELLS := {
	"corona":{"title":"Solkrans","rank":2,"kind":"ward","amount":2,"cost":1,"barrier":3,
		"effect":"1 resonans · +2 vern til fronten og 3 skjold til hver levende figur."},
	"sunrise":{"title":"Soloppgang","rank":7,"kind":"heal","amount":7,"group":true,"cost":2,"renew":true,
		"effect":"2 resonans · Helbred alle med 7 + halv INT og forny gruppas reaksjoner."},
	"ice_lens":{"title":"Islinse","rank":1,"kind":"attack","die":4,"aim":0,"gain":1,"chill":1,
		"effect":"1d4 + INT. Treff svekker neste fiendeangrep med 1 og gir 1 resonans."},
	"whiteout":{"title":"Hvitstorm","rank":9,"kind":"attack","die":12,"aim":2,"cost":3,"silence":true,"chill":5,
		"effect":"3 resonans · 1d12 + INT. Treff avbryter sjokkbølgen og svekker neste fiendeangrep med 5."},
	"briar":{"title":"Torneranke","rank":3,"kind":"attack","die":6,"aim":1,"cost":1,"barrier":4,"mark":3,
		"effect":"1 resonans · 1d6 + INT. Treff merker for +3 skade og gir alle levende 4 skjold."},
	"star_map":{"title":"Stjernekart","rank":5,"kind":"ward","amount":3,"cost":1,"renew":true,
		"effect":"1 resonans · +3 vern til fronten og forny gruppas reaksjoner."},
	"glimmer":{"title":"Gnistlinse","rank":1,"kind":"attack","die":4,"aim":1,"gain":1,
		"effect":"1d4 + INT, +1 på kastet. Treff gir 1 resonans."},
	"tide":{"title":"Flovern","rank":2,"kind":"ward","amount":2,"gain":1,
		"effect":"+2 vern til fronten og 1 resonans."},
	"fault":{"title":"Sprekklyn","rank":2,"kind":"attack","die":10,"aim":0,"cost":1,"expose":3,
		"effect":"1 resonans · 1d10 + INT. Treff senker målets forsvar med 3."},
	"spring_rune":{"title":"Oppkomme","rank":3,"kind":"heal","amount":5,"gain":1,
		"effect":"Helbred 5 + INT og bygg 1 resonans."},
	"canopy":{"title":"Stjernehvelv","rank":4,"kind":"ward","amount":3,"cost":1,"barrier":6,
		"effect":"1 resonans · +3 vern til fronten og 6 skjold til hver levende figur."},
	"convergence":{"title":"Sammenfall","rank":5,"kind":"attack","die":12,"aim":1,"cost":2,"combo_bonus":14,
		"effect":"2 resonans · 1d12 + INT, +1 på kastet. En kombinasjon gir 14 ekstra skade."},
	"refuge":{"title":"Lyset i ly","rank":6,"kind":"heal","amount":8,"group":true,"cost":2,"barrier":6,
		"effect":"2 resonans · Helbred alle sårede med 8 + halv INT og gi alle levende 6 skjold."},
	"hush":{"title":"Stillhetssegl","rank":7,"kind":"ward","amount":5,"cost":2,"silence":true,
		"effect":"2 resonans · +5 vern. Avbryter varslet sjokkbølge uten å bruke en reaksjon."},
	"unwind":{"title":"Oppløsning","rank":8,"kind":"attack","die":10,"aim":3,"cost":2,"sunder":true,"expose":3,
		"effect":"2 resonans · 1d10 + INT, +3 på kastet. Treff bryter vern ut kampen og senker målets forsvar med 3."},
	"nova":{"title":"Polstjerne","rank":9,"kind":"attack","die":12,"aim":2,"cost":3,"mark":16,"opening":2,
		"effect":"3 resonans · 1d12 + INT, +2 på kastet. Merk for 16 skade og gi gruppa to åpninger."},
	"renewal":{"title":"Ny giv","rank":9,"kind":"heal","amount":11,"group":true,"cost":3,"renew":true,
		"effect":"3 resonans · Helbred alle sårede med 11 + halv INT og forny gruppas reaksjoner."},
	"zenith":{"title":"Solsøyle","rank":10,"kind":"attack","die":12,"aim":2,"cost":3,"power":20,"combo_bonus":20,
		"effect":"3 resonans · 1d12 + INT + 20, +2 på kastet. En kombinasjon gir 20 ekstra skade."},
}


static func initialize(camp: Dictionary, sheets: Array[Dictionary]) -> void:
	if camp.has("resonance"):
		return
	for sheet in sheets:
		for id in sheet.spells:
			if SPELLS.has(id) or id.get_slice("_",0) in preload("res://game/spellcraft.gd").HOUSES:
				camp.resonance = 1
				return


static func available(state: Dictionary) -> int:
	return state.get("camp",{}).get("resonance",0)


static func gain(state: Dictionary, event: Dictionary, amount: int) -> void:
	if not state.get("camp",{}).has("resonance"):
		return
	var filled := mini(CAP - available(state), amount)
	state.camp.resonance += filled
	event.generated = int(event.get("generated",0)) + filled
	event.overflow = int(event.get("overflow",0)) + amount - filled


static func log_change(state: Dictionary, event: Dictionary) -> void:
	if event.has("combo") and state.get("camp",{}).has("resonance"):
		var prism: bool = state.has("sheets") and state.sheets[event.actor].powers.has("prism")
		gain(state,event,2 if prism else 1)
	if event.has("generated") or event.has("cost"):
		event.resonance = available(state)
		event.text += " · Resonans %d/%d" % [event.resonance,CAP]


static func apply(state: Dictionary, rune: Dictionary, event: Dictionary, hp: Array[int]) -> void:
	if rune.get("cost",0) > 0:
		state.camp.resonance -= rune.cost
		event.cost = rune.cost
		if state.has("sheets"):
			var caster: Dictionary = state.sheets[event.actor]
			if caster.powers.has("rebate") and not caster.used_gifts.has("rebate"):
				caster.used_gifts.rebate = true
				event.rebate = true
				gain(state,event,1)
				event.text += " · Stjernetyder +1"
		if rune.cost >= 2 and state.has("sheets") and state.sheets[event.actor].powers.has("hourglass"):
			if state.used.erase(event.actor):
				event.text += " · Hovedteknikk fornyet"
				event.refreshed = true
	if rune.kind == "attack" and event.damage <= 0:
		return
	if rune.has("gain"):
		gain(state,event,rune.gain)
	if rune.has("barrier") and state.has("sheets"):
		for i in range(hp.size()):
			if hp[i] > 0:
				state.sheets[i].barrier += rune.barrier
	if rune.has("renew"):
		state.get("reacted",{}).clear()
	if rune.has("silence") and state.get("warning",false):
		state.warning = false
		event.silenced = true
		event.text += " · Sjokkbølge avbrutt"
