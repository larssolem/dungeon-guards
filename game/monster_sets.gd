extends RefCounted

const Mastery = preload("res://game/mastery.gd")
const QUALITY := ["Sjelden", "Episk", "Mytisk"]
const COLORS := [Color("#79caff"), Color("#cb9bff"), Color("#ffbd60")]
const SLOTS := ["ring", "amulet", "boots"]
# The boss replaces one ordinary roll. One unit is 0.001 percentage points.
const SCALE := 100_000
const NORMAL := [250, 50, 5]
const BOSS := [2500, 500, 75]
const STATS := {
	"hp":"HP", "armor":"Forsvar", "guard":"skadevern", "strike":"angrep", "damage":"skade",
	"spell_attack":"runeangrep", "spell_damage":"runeskade", "heal":"heling", "craft_power":"Brygg- og versstyrke",
	"reflex":"Refleks", "fortitude":"Standhaftighet", "will":"Vilje", "medicine":"Medisin",
	"arcana":"Arkanisme", "thievery":"Fingerferdighet", "athletics":"Atletikk", "acrobatics":"Akrobatikk",
	"perception":"Oppmerksomhet", "survival":"Overlevelse", "diplomacy":"Diplomati", "crafting":"Håndverk",
}

# Class, ring stat, boots save, then [set name, pair stat, combat trigger and effect].
const FAMILIES := {
	"rogue":["Sniker", "damage", "reflex",
		["Skumringsløper", "thievery", "full mark"],
		["Knivdans", "strike", "repeat bleed"],
		["Skyggekongen", "damage", "hit reprise"]],
	"fighter":["Kriger", "strike", "fortitude",
		["Jernkompaniet", "athletics", "full open"],
		["Stålstorm", "damage", "repeat power"],
		["Tusenklinger", "strike", "hit cascade"]],
	"warden":["Vokter", "armor", "fortitude",
		["Portvakten", "hp", "front ward"],
		["Granittmuren", "guard", "front guard"],
		["Den siste bastion", "armor", "hit aegis"]],
	"medic":["Feltlege", "medicine", "will",
		["Feltsøster", "medicine", "ally heal"],
		["Sårbinder", "heal", "ally guard"],
		["Livets kilde", "heal", "hit rally"]],
	"runecaster":["Runekaster", "spell_attack", "will",
		["Runelærling", "arcana", "spell mark"],
		["Glørskrift", "spell_damage", "spell expose"],
		["Verdensrunen", "spell_attack", "spell cascade"]],
	"ranger":["Stifinner", "strike", "reflex",
		["Skogsvandrer", "survival", "full mark"],
		["Falkeblikk", "damage", "mark power"],
		["Villmarkens øye", "strike", "hit cascade"]],
	"skald":["Skald", "strike", "will",
		["Veivise", "diplomacy", "hit pulse"],
		["Krigskvad", "craft_power", "wound rally"],
		["Urklang", "hp", "hit cascade"]],
	"alchemist":["Alkymist", "damage", "reflex",
		["Kobberkolben", "crafting", "hit chill"],
		["Etsemesteren", "craft_power", "full expose"],
		["Den røde steinen", "damage", "hit reprise"]],
	"barbarian":["Barbar", "damage", "fortitude",
		["Villsvinet", "hp", "wound bleed"],
		["Bjørneraseri", "strike", "heavy power"],
		["Fjellknuser", "damage", "hit reprise"]],
	"druid":["Druide", "spell_attack", "will",
		["Spirekrans", "survival", "hit ward"],
		["Tornekrone", "spell_damage", "spell bleed"],
		["Verdensroten", "hp", "hit aegis"]],
	"paladin":["Paladin", "armor", "will",
		["Solvakt", "fortitude", "front guard"],
		["Edens flamme", "damage", "full power"],
		["Evig daggry", "guard", "hit rally"]],
	"monk":["Munk", "strike", "reflex",
		["Sivsteg", "acrobatics", "repeat open"],
		["Tigerpust", "damage", "repeat refund"],
		["Den tomme hånden", "strike", "hit reprise"]],
	"necromancer":["Nekromantiker", "spell_damage", "will",
		["Gravlys", "arcana", "spell chill"],
		["Beinvever", "spell_attack", "wound heal"],
		["Dødsrikets segl", "spell_damage", "spell cascade"]],
	"sorcerer":["Trollmann", "spell_attack", "reflex",
		["Gnistvev", "arcana", "spell open"],
		["Lynkrans", "spell_damage", "spell power"],
		["Himmelbrudd", "spell_attack", "spell reprise"]],
	"inquisitor":["Inkvisitor", "strike", "will",
		["Sannhetsøker", "perception", "full mark"],
		["Dommerflammen", "damage", "hit expose"],
		["Den siste dommen", "strike", "hit cascade"]],
	"inventor":["Oppfinner", "damage", "reflex",
		["Messingverk", "crafting", "hit open"],
		["Trykkhammer", "strike", "repeat expose"],
		["Evighetsmaskinen", "damage", "hit reprise"]],
	"medium":["Åndemaner", "spell_attack", "will",
		["Slørvakt", "will", "hit ward"],
		["Sjelevandrer", "spell_damage", "ally rally"],
		["Forfedrenes kor", "hp", "hit aegis"]],
}


static func chance_text(weight: int) -> String:
	var percent := String.num(100.0 * weight / SCALE, 3)
	if TranslationServer.get_locale().begins_with("nb"):
		percent = percent.replace(".", ",")
	return percent + "%"


static func key(build: String, grade: int) -> String:
	return "hunt_%s_%d" % [build, grade]


static func catalog(items: Dictionary, sets: Dictionary, slots: Dictionary) -> void:
	for build: String in FAMILIES:
		var family: Array = FAMILIES[build]
		for grade in QUALITY.size():
			var set_key := key(build, grade)
			var spec: Array = family[3 + grade]
			var pair: String = spec[1]
			var amount := (grade + 1) * (4 if pair == "hp" else 1)
			var parts := []
			var name := "%s · %s" % [spec[0], QUALITY[grade]]
			sets[set_key] = {"title":name, "build":build, "parts":parts, "mods":{pair:amount},
				"pair":"+%d %s" % [amount, STATS[pair]], "ability":spec[2], "full":Mastery.description(spec[2])}
			for slot: String in SLOTS:
				var id := set_key + "_" + slot
				parts.append(id)
				var stat: String = {"ring":family[1], "amulet":"hp", "boots":family[2]}[slot]
				var value := (grade + 1) * (5 if stat == "hp" else 1)
				items[id] = {"slot":slot, "title":name + " · " + slots[slot], "mods":{stat:value},
					"bonus":"+%d %s" % [value, STATS[stat]],
					"effect":"%s · +%d %s · Kun fra monstre" % [family[0], value, STATS[stat]],
					"build":build, "class_set":set_key, "grade":grade, "price":[60, 120, 240][grade]}


static func drops(seed_value: int, kills: int, boss: bool, party: Array) -> Array:
	var found := []
	if kills <= 0 or party.is_empty():
		return found
	var classes := []
	for hero in party:
		if FAMILIES.has(hero.build) and not classes.has(hero.build):
			classes.append(hero.build)
	if classes.is_empty():
		return found
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x57a91d
	for i in kills:
		var chances := BOSS if boss and i == 0 else NORMAL
		var roll := rng.randi_range(0, SCALE - 1)
		for grade in chances.size():
			roll -= chances[grade]
			if roll < 0:
				var build: String = classes[rng.randi_range(0, classes.size() - 1)]
				var slot: String = SLOTS[rng.randi_range(0, SLOTS.size() - 1)]
				found.append(key(build, grade) + "_" + slot)
				break
	return found
