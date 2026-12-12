extends RefCounted

const ORIGINAL := {
	"deep":["cave_rat","crab","bat","spider","golem","bandit"],
	"wild":["wolf","boar","treant","wisp","spider","bandit"],
	"keep":["guard","bandit","revenant","hexer","bat","wisp"],
}
const BOSSES := {
	"Slaggkongen":"golem", "Rotgnageren":"boar", "Den edløse":"revenant",
	"Malmeteren":"crab", "Myrdronningen":"spider", "Fogden uten ansikt":"hexer",
	"Saltvokteren":"golem", "Fjærtyven":"wolf", "Den døve klokkeren":"guard",
	"Askefyrsten":"hexer", "Rotkongen":"treant", "Vokteren av natten":"revenant",
}
const COMMANDS := {
	"banner":["Fanebærer","Første rundes slutt · +3 på fiendenes angrepskast ut runden. Senk målets forsvar for å stanse ordren."],
	"drain":["Sjeletyv","Første rundes slutt · Alle mister 15 % av maks HP. Svekk målet eller ha vern klart."],
	"oracle":["Stormseer","Andre rundes slutt · Sjokkbølge mot gruppa. Bruk stillhet eller avbryt med en åpning."],
}
const TRAITS := {
	"rage": {"title":"Berserk", "effect":"Under halv helse får fienden +2 på angrepskastet."},
	"disrupt": {"title":"Bryt rytmen", "effect":"Skade fjerner gruppas gjenværende angrepsbonus fra åpninger."},
	"venom": {"title":"Giftbrodd", "effect":"Første angrep gir 2 ekstra skade hvis det treffer."},
	"punish": {"title":"Straffeslag", "effect":"Får +2 på angrepskastet mot en front uten midlertidig vern."},
	"charge": {"title":"Stormløp", "effect":"+2 på første angrepskast i kampen."},
	"pierce": {"title":"Gjennomtrenging", "effect":"Ignorerer opptil 2 poeng midlertidig vern."},
	"curse": {"title":"Forbannelse", "effect":"Ved skade får offeret −1 på sitt neste angrep."},
	"finish": {"title":"Blodspor", "effect":"+2 skade mot en figur med under halv helse."},
}
# Base stats are scaled for party size and encounter depth in Expedition.
const CLASSIC := {
	"bandit": {"name":"Plyndrer", "hp":12, "armor":15, "strike":6, "die":6, "bonus":2},
	"guard": {"name":"Gruvevakt", "hp":14, "armor":16, "strike":7, "die":6, "bonus":2},
	"cave_rat": {"name":"Grotrotte", "hp":10, "armor":15, "strike":6, "die":4, "bonus":1, "beast":true},
	"spider": {"name":"Huleedderkopp", "hp":10, "armor":14, "strike":8, "die":4, "bonus":1, "beast":true},
	"crab": {"name":"Krystallkrabbe", "hp":13, "armor":17, "strike":5, "die":4, "bonus":2, "beast":true, "trait":"pierce"},
	"bat": {"name":"Skumringsflaggermus", "hp":7, "armor":16, "strike":6, "die":4, "bonus":1, "beast":true, "trait":"charge"},
	"golem": {"name":"Skifergolem", "hp":17, "armor":14, "strike":5, "die":8, "bonus":2, "beast":true, "trait":"pierce"},
	"wolf": {"name":"Måneulv", "hp":11, "armor":15, "strike":7, "die":6, "bonus":1, "beast":true, "trait":"finish"},
	"boar": {"name":"Tornsvin", "hp":14, "armor":14, "strike":6, "die":6, "bonus":2, "beast":true, "trait":"charge"},
	"treant": {"name":"Rotvokter", "hp":16, "armor":15, "strike":5, "die":6, "bonus":2, "beast":true, "trait":"pierce"},
	"wisp": {"name":"Myrlys", "hp":7, "armor":16, "strike":7, "die":4, "bonus":1, "beast":true, "trait":"curse"},
	"hexer": {"name":"Heksesmed", "hp":10, "armor":14, "strike":7, "die":6, "bonus":1, "trait":"curse"},
	"revenant": {"name":"Gravridder", "hp":15, "armor":16, "strike":6, "die":6, "bonus":2, "trait":"finish"},
}


# Each species has one home and eight strains. The short IDs are stable save keys.
const SPECIES := {
	"crab": ["deep", "Krabbekonge", "crab", 0.86],
	"bat": ["deep", "Ekkojeger", "bat", 1.32],
	"golem": ["deep", "Kolos", "golem", 1.32],
	"spider": ["deep", "Spindler", "spider", 0.79],
	"cave_rat": ["deep", "Tunnelrotte", "cave_rat", 0.61],
	"drake": ["deep", "Gruvedrage", "bat", 1.33],
	"slug": ["deep", "Hulesnegl", "crab", 1.04],
	"snake": ["deep", "Huggorm", "spider", 1.19],
	"imp": ["deep", "Bergtusse", "bandit", 1.24],
	"wolf": ["wild", "Skogulv", "wolf", 0.89],
	"boar": ["wild", "Villsvin", "boar", 0.96],
	"treant": ["wild", "Trevokter", "treant", 1.55],
	"stag": ["wild", "Kronhjort", "wolf", 1.02],
	"beaver": ["wild", "Elvegnager", "cave_rat", 0.62],
	"sprite": ["wild", "Skogfe", "wisp", 1.28],
	"hedgehog": ["wild", "Piggsvin", "boar", 0.98],
	"mushroom": ["wild", "Soppsjaman", "hexer", 1.52],
	"toad": ["wild", "Sumpaddegigant", "crab", 0.86],
	"guard": ["keep", "Borgvakt", "guard", 1.62],
	"bandit": ["keep", "Røver", "bandit", 1.57],
	"revenant": ["keep", "Gjenferd", "revenant", 1.64],
	"hexer": ["keep", "Trollbinder", "hexer", 1.66],
	"gargoyle": ["keep", "Steindjevel", "golem", 1.39],
	"wisp": ["keep", "Lykteånd", "wisp", 1.29],
	"beetle": ["keep", "Panserbille", "crab", 0.87],
	"raven": ["keep", "Ravn", "bat", 1.32],
	"hound": ["keep", "Vakthund", "wolf", 0.96],
}
const STRAINS := {
	"charge": {"prefix":"Stormfødt", "color":"9abaff", "hp":0, "armor":-1, "strike":1, "bonus":0},
	"pierce": {"prefix":"Krystallkledd", "color":"54e8ef", "hp":1, "armor":1, "strike":-1, "bonus":0},
	"curse": {"prefix":"Tåkebundet", "color":"be90ff", "hp":-2, "armor":1, "strike":0, "bonus":0},
	"finish": {"prefix":"Blodtørstig", "color":"fc4b70", "hp":1, "armor":0, "strike":0, "bonus":0},
	"rage": {"prefix":"Glødende", "color":"ff8a34", "hp":3, "armor":-1, "strike":0, "bonus":0},
	"disrupt": {"prefix":"Nattbundet", "color":"8662ed", "hp":-1, "armor":0, "strike":1, "bonus":0},
	"venom": {"prefix":"Giftig", "color":"9bdd3c", "hp":-1, "armor":0, "strike":-1, "bonus":0},
	"punish": {"prefix":"Forgylt", "color":"f6cb55", "hp":2, "armor":0, "strike":-1, "bonus":1},
}
static var ALL := _roster()
static var TYPES := _regions()


static func _roster() -> Dictionary:
	var result := CLASSIC.duplicate(true)
	for species: String in SPECIES:
		var info: Array = SPECIES[species]
		for skill: String in STRAINS:
			var strain: Dictionary = STRAINS[skill]
			var foe: Dictionary = CLASSIC[info[2]].duplicate()
			foe.model = species
			foe.name = strain.prefix + " " + String(info[1]).to_lower()
			foe.trait = skill
			foe.beast = species not in ["guard", "bandit", "hexer", "revenant"]
			for stat in ["hp", "armor", "strike", "bonus"]:
				foe[stat] += strain[stat]
			result[species + "_" + skill] = foe
	return result


static func _regions() -> Dictionary:
	var areas := ORIGINAL.duplicate(true)
	for cycle in STRAINS.size():
		var n := 0
		for species in SPECIES:
			var skill: String = STRAINS.keys()[(cycle+n) % STRAINS.size()]
			areas[SPECIES[species][0]].append(species + "_" + skill)
			n += 1
	return areas


static func pack(area: String, count: int, rng: RandomNumberGenerator) -> Array:
	var mobs := []
	var available: Array = TYPES[area].duplicate()
	for i in count:
		var key: String = available[rng.randi_range(0,available.size()-1)]
		var model: String = ALL[key].get("model",key)
		mobs.append({"type":key, "name":ALL[key].name})
		available = available.filter(func(other: String) -> bool: return ALL[other].get("model",other) != model)
	return mobs


static func health(key: String, size: int, opposition: int) -> int:
	return floori(ALL[key].hp * .42) + size + floori(opposition * .6)
