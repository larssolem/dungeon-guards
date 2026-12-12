extends RefCounted

# Only the profile owns earned ranks. A roster or imported preset can carry
# priorities for future ranks, never the right to activate those ranks.
const LIMIT := 10
const DEPTH := 5
const Ascended = preload("res://game/ascended.gd")
static var CLASSES := Ascended.expand({
	"oathkeeper":{"title":"Edsverge","levels":[
		{"effect":"+6 HP og +1 skadevern","mods":{"hp":6,"guard":1}},
		{"ability":"intercept"},
		{"ability":"front guard"},
		{"effect":"+1 forsvar og +2 Standhaftighet","mods":{"armor":1,"fortitude":2}},
		{"ability":"ward aegis"}]},
	"harrier":{"title":"Skyggejeger","levels":[
		{"effect":"+1 angrep og +1 Sniking","mods":{"strike":1,"stealth":1}},
		{"ability":"full mark"},
		{"ability":"mark power"},
		{"effect":"−2 straff ved neste angrep","mods":{"follow_up":2}},
		{"ability":"wound reprise"}]},
	"astronomer":{"title":"Stjernetyder","levels":[
		{"effect":"+1 runeangrep og +2 Arkanisme","mods":{"spell_attack":1,"arcana":2}},
		{"ability":"spell chill"},
		{"effect":"Første rune som bruker resonans i hver kamp gir 1 tilbake.","power":"rebate"},
		{"effect":"+3 runeskade og +1 vern fra runer","mods":{"spell_damage":3,"ward":1}},
		{"ability":"spell cascade"}]},
	"wellspring":{"title":"Kildevekker","levels":[
		{"effect":"Åpner behandling med 3 HP og gir +1 Medisin.","mods":{"field_heal":3,"medicine":1}},
		{"ability":"ally heal"},
		{"effect":"Én ekstra behandling og +2 kraft til kvad og brygg.","mods":{"treatments":1,"craft_power":2}},
		{"effect":"Overheling gir opptil 8 skjold ved behandling og runer.","mods":{"overheal":1}},
		{"ability":"ally rally"}]},
	"pathmaker":{"title":"Veibryter","levels":[
		{"effect":"+2 Oppmerksomhet og +1 ved vellykket speiding","mods":{"perception":2,"scout_edge":1}},
		{"ability":"breach"},
		{"ability":"weak open"},
		{"effect":"+2 Fingerferdighet og +1 framdrift ved dirking","mods":{"thievery":2,"lock_progress":1}},
		{"ability":"boss cascade"}]},
	"marshal":{"title":"Hærfører","levels":[
		{"effect":"Start hver etappe med én ekstra kraft fra nivå 5.","power":"battle_ready"},
		{"ability":"start open"},
		{"effect":"Samlet angrep og Skjoldmur får 4 ekstra styrke når du deltar.","power":"conductor"},
		{"ability":"ally guard"},
		{"ability":"start cascade"}]},
	"caller":{"title":"Flokkfører","levels":[
		{"effect":"En ulveunge angriper ved rundeslutt. Ulvekall styrker den.","power":"cub"},
		{"ability":"hit mark"},
		{"effect":"Ulven prioriterer den svakeste fienden og får 3 ekstra skade.","power":"tracker"},
		{"ability":"late rally"},
		{"effect":"Ulven gir fronten 4 skjold hver gang den angriper.","power":"guardian_wolf"}]},
})
static var DEFAULTS := preload("res://game/frontier.gd").catalog({
	"fighter":["harrier","oathkeeper"],"warden":["oathkeeper","pathmaker"],
	"rogue":["harrier","pathmaker"],"ranger":["pathmaker","harrier"],
	"medic":["wellspring","oathkeeper"],"runecaster":["astronomer","wellspring"],
	"skald":["wellspring","pathmaker"],"alchemist":["pathmaker","wellspring"],
},"copy")


static func rank(value: Variant) -> int:
	return clampi(value,0,LIMIT) if value is int else 0


static func plan(hero: Dictionary) -> Array:
	var result := []
	var saved: Variant = hero.get("prestige_plan")
	if saved is Array:
		for id in saved.slice(0,LIMIT):
			if id is String and CLASSES.has(id) and result.count(id) < DEPTH:
				result.append(id)
	for id in DEFAULTS[hero.build]:
		while result.size() < LIMIT and result.count(id) < DEPTH:
			result.append(id)
	return result


static func distribution(hero: Dictionary, earned: int) -> Dictionary:
	var counts := {}
	if earned > 0:
		for id in plan(hero).slice(0,rank(earned)):
			counts[id] = counts.get(id,0) + 1
	return counts


static func summary(counts: Dictionary) -> String:
	var names := PackedStringArray()
	for id in counts:
		names.append("%s %d" % [CLASSES[id].title,counts[id]])
	return " · ".join(names)


static func grants(counts: Dictionary) -> Dictionary:
	var entries := {}
	for id in counts:
		for n in range(counts[id]):
			entries["prestige_%s_%d" % [id,n+1]] = CLASSES[id].levels[n]
	return entries


static func title(key: String) -> String:
	return CLASSES[key.get_slice("_",1)].title + " " + key.get_slice("_",2)
