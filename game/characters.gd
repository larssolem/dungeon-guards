extends RefCounted

const Frontier = preload("res://game/frontier.gd")
const Prestige = preload("res://game/prestige.gd")
const Techniques = preload("res://game/techniques.gd")
const Loot = preload("res://game/loot.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Options = preload("res://game/build_options.gd")

static var SIGNATURES := preload("res://game/frontier.gd").catalog({
	"skald":{"title":"Kvad","effect":"To vers per etappe. Bruk andre angrep til å styrke laget eller helbrede alle. Karisma øker virkningen."},
	"alchemist":{"title":"Feltlaboratorium","effect":"To brygg per etappe. Bruk andre angrep til å etse forsvar eller helbrede en alliert. Intelligens øker virkningen."},
	"fighter": {"title":"Gjennombrudd", "effect":"Første treff i hver kamp gir 1 ekstra skade."},
	"rogue": {"title":"Bakholdsangrep", "effect":"Første treff mot en såret fiende i hver kamp gir 2 ekstra skade."},
	"warden": {"title":"Skjoldløft", "effect":"Første treff i hver kamp gir fronten +1 forsvar mot neste angrep."},
	"ranger": {"title":"Merk byttet", "effect":"Første treff i hver kamp gir gruppa +2 på neste angrep."},
	"medic": {"title":"Førstehjelp", "effect":"Første vellykkede behandling i hver kamp helbreder 1 ekstra HP."},
},"signature")

const PARTY_LIMIT := 4
static var CLASSES := preload("res://game/frontier.gd").catalog({
	"rogue": {"title": "Sniker", "example": "Eira Skifer", "background": "scout", "origin": "woodland",
		"description": "Tar seg forbi låser, snorer og vakter.", "role": "Stille rute", "key": "dexterity",
		"strength": 1, "dexterity": 4, "intelligence": 1, "hp": 8, "armor": 16, "weapon_rank": 1,
		"skills": ["thievery", "stealth", "acrobatics"], "kits": ["dagger", "lock_kit", "heavy_dagger"]},
	"fighter": {"title": "Kriger", "example": "Torv Jernvik", "background": "sentry", "origin": "highland",
		"description": "Treffer pålitelig og rydder tunge hindringer.", "role": "Angrep", "key": "strength",
		"strength": 4, "dexterity": 1, "constitution": 1, "hp": 10, "armor": 17, "weapon_rank": 2,
		"skills": ["athletics"], "kits": ["sword", "balanced_sword", "heavy_sword"]},
	"warden": {"title": "Vokter", "example": "Runa Fjellvern", "background": "miner", "origin": "highland",
		"description": "Høyt forsvar og ekstra helse i front.", "role": "Front", "key": "strength",
		"strength": 4, "dexterity": 1, "constitution": 2, "charisma": 1, "hp": 12, "armor": 19, "weapon_rank": 1,
		"skills": ["athletics"], "kits": ["shield_sword", "balanced_sword", "heavy_sword"]},
	"medic": {"title": "Feltlege", "example": "Iver Siv", "background": "herbalist", "origin": "harbor",
		"description": "Behandler skader med Visdom og Medisin.", "role": "Støtte", "key": "wisdom",
		"strength": 1, "dexterity": 2, "wisdom": 3, "hp": 8, "armor": 13, "weapon_rank": 1,
		"skills": ["acrobatics", "medicine"], "kits": ["dagger", "treatment_kit", "heavy_dagger"]},
	"runecaster": {"title": "Runekaster", "example": "Liva Kalk", "background": "scribe", "origin": "underfolk",
		"description": "Forbereder runer for skade, vern eller heling.", "role": "Runemagi", "key": "intelligence",
		"strength": 0, "dexterity": 2, "intelligence": 4, "wisdom": 1, "hp": 6, "armor": 14, "weapon_rank": 1,
		"skills": ["arcana", "crafting"], "kits": ["rune_staff", "dagger"]},
	"ranger": {"title": "Stifinner", "example": "Sølve Myrk", "background": "guide", "origin": "marshfolk",
		"description": "Speider i terrenget og oppdager farer før gruppa.", "role": "Speiding", "key": "dexterity",
		"strength": 2, "dexterity": 4, "wisdom": 2, "hp": 10, "armor": 16, "weapon_rank": 1,
		"skills": ["survival", "perception"], "kits": ["hunter_bow", "dagger", "heavy_dagger"]},
	"skald": {"title":"Skald", "example":"Idun Rav", "background":"trader", "origin":"harbor",
		"description":"Synger kvad som styrker laget eller leger sår.", "role":"Sang", "key":"charisma",
		"charisma":4, "dexterity":2, "wisdom":1, "hp":8, "armor":15, "weapon_rank":1,
		"skills":["diplomacy","perception"], "kits":["lyre","dagger","hunter_bow"]},
	"alchemist": {"title":"Alkymist", "example":"Brim Kobber", "background":"smith", "origin":"underfolk",
		"description":"Blander etsende syre og livreddende eliksirer.", "role":"Alkymi", "key":"intelligence",
		"intelligence":4, "dexterity":2, "constitution":1, "hp":8, "armor":15, "weapon_rank":1,
		"skills":["crafting","medicine"], "kits":["flask","dagger","treatment_kit"]},
},"class")
# Each listed level increases the initial rank by one.
static var CLASS_RANKS := preload("res://game/frontier.gd").catalog({
	"skald": {"weapon":[7,15], "armor":[11,19], "fortitude":[9], "reflex":[5,13], "will":[7,17]},
	"alchemist": {"weapon":[5,15], "armor":[13,19], "fortitude":[7,17], "reflex":[5,11], "will":[9]},
	"rogue": {"weapon":[5,13], "armor":[13,19], "fortitude":[9], "reflex":[7,13], "will":[11,17]},
	"fighter": {"weapon":[5,13], "armor":[11,17], "fortitude":[9,15], "reflex":[7,15], "will":[3,17]},
	"warden": {"weapon":[5,13], "armor":[7,13,17], "fortitude":[9,17], "reflex":[9], "will":[3,11]},
	"medic": {"weapon":[7,15], "armor":[11,19], "fortitude":[5,11], "reflex":[9], "will":[7,17]},
	"runecaster": {"weapon":[11,19], "armor":[13], "fortitude":[9], "reflex":[5], "will":[17], "spell":[7,15,19]},
	"ranger": {"weapon":[5,13], "armor":[11,19], "fortitude":[3,11], "reflex":[7,15], "will":[11]},
},"ranks")
static var CLASS_SAVES := preload("res://game/frontier.gd").catalog({"fighter":"fortitude", "warden":"fortitude", "rogue":"reflex",
	"ranger":"reflex", "medic":"will", "runecaster":"will", "skald":"will", "alchemist":"fortitude"},"copy")

static var ORIGINS := preload("res://game/frontier.gd").catalog({
	"highland": {"boost": "strength", "hp": 10, "title": "Fjellfolk", "effect": "+2 helse", "mods": {"hp": 2}},
	"woodland": {"boost": "dexterity", "hp": 6, "title": "Skogfolk", "effect": "+1 Sniking", "mods": {"stealth": 1}},
	"harbor": {"boost": "dexterity", "hp": 8, "title": "Havnefolk", "effect": "+1 Fingerferdighet", "mods": {"thievery": 1}},
	"underfolk": {"boost": "intelligence", "hp": 8, "title": "Bergfolk", "effect": "+1 Arkanisme", "mods": {"arcana": 1}},
	"marshfolk": {"boost": "wisdom", "hp": 8, "title": "Myrfolk", "effect": "+1 Overlevelse", "mods": {"survival": 1}},
},"origin")
static var BACKGROUNDS := preload("res://game/frontier.gd").catalog({
	"scout": {"boosts": ["dexterity", "wisdom"], "skill": "stealth", "title": "Speider", "effect": "+1 Akrobatikk og Sniking", "mods": {"acrobatics": 1, "stealth": 1}},
	"miner": {"boosts": ["strength", "constitution"], "skill": "athletics", "title": "Gruvearbeider", "effect": "+1 Atletikk", "mods": {"athletics": 1}},
	"sentry": {"boosts": ["strength", "wisdom"], "skill": "perception", "title": "Leirvakt", "effect": "+1 forsvar", "mods": {"armor": 1}},
	"trapper": {"boosts": ["dexterity", "intelligence"], "skill": "thievery", "title": "Fellemaker", "effect": "+1 Fingerferdighet", "mods": {"thievery": 1}},
	"herbalist": {"boosts": ["wisdom", "constitution"], "skill": "medicine", "title": "Urtekyndig", "effect": "+2 helse", "mods": {"hp": 2}},
	"scribe": {"boosts": ["intelligence", "wisdom"], "skill": "arcana", "title": "Runeskriver", "effect": "Trent i Arkanisme · +1 Arkanisme", "mods": {"arcana": 1}},
	"guide": {"boosts": ["dexterity", "wisdom"], "skill": "survival", "title": "Veiviser", "effect": "Trent i Overlevelse · +1 Overlevelse", "mods": {"survival": 1}},
	"trader": {"boosts": ["charisma", "intelligence"], "skill": "diplomacy", "title": "Handelslærling", "effect": "Trent i Diplomati · +1 Diplomati", "mods": {"diplomacy": 1}},
	"smith": {"boosts": ["strength", "intelligence"], "skill": "crafting", "title": "Smedlærling", "effect": "Trent i Håndverk · +1 Håndverk", "mods": {"crafting": 1}},
},"background")
const ATTRIBUTES := {
	"strength": {"title": "Styrke", "abbr": "STR", "english": "Strength",
		"effect": "Atletikk, nærkampangrep og nærkampskade"},
	"dexterity": {"title": "Smidighet", "abbr": "DEX", "english": "Dexterity",
		"effect": "Sniking, Refleks, lett forsvar og angrep med bue eller finesse"},
	"constitution": {"title": "Utholdenhet", "abbr": "CON", "english": "Constitution",
		"effect": "Maksimal helse og Standhaftighet"},
	"intelligence": {"title": "Intelligens", "abbr": "INT", "english": "Intelligence",
		"effect": "Runemagi, alkymistens brygg, angrep med gnistflaske, Arkanisme og Håndverk"},
	"wisdom": {"title": "Visdom", "abbr": "WIS", "english": "Wisdom",
		"effect": "Vilje, Oppmerksomhet, Overlevelse og behandling med Medisin"},
	"charisma": {"title": "Karisma", "abbr": "CHA", "english": "Charisma",
		"effect": "Skaldens kvad, angrep med ravlyre og Diplomati ved forhandling"},
}
const SKILLS := {
	"thievery": {"title": "Fingerferdighet", "attribute": "dexterity", "effect": "Dirking og feller"},
	"stealth": {"title": "Sniking", "attribute": "dexterity", "effect": "Unngå å bli oppdaget"},
	"acrobatics": {"title": "Akrobatikk", "attribute": "dexterity", "effect": "Balanse og vanskelige passasjer"},
	"athletics": {"title": "Atletikk", "attribute": "strength", "effect": "Rydde tunge sperringer"},
	"perception": {"title": "Oppmerksomhet", "attribute": "wisdom", "effect": "Oppdage farer og fiender"},
	"medicine": {"title": "Medisin", "attribute": "wisdom", "effect": "Forbedre feltbehandling"},
	"arcana": {"title": "Arkanisme", "attribute": "intelligence", "effect": "Lese spor etter runemagi"},
	"survival": {"title": "Overlevelse", "attribute": "wisdom", "effect": "Velge sti i skogen"},
	"crafting": {"title": "Håndverk", "attribute": "intelligence", "effect": "Vurdere sperringer og ustø byggverk"},
	"diplomacy": {"title": "Diplomati", "attribute": "charisma", "effect": "Forhandle om trygg passasje"},
}
const KITS := {
	"lyre":{"title":"Ravlyre","effect":"Avstand · CHA til angrep · 1d6 skade","mode":"ranged","attribute":"charisma","die":6,"penalty":5,"mods":{}},
	"flask":{"title":"Gnistflaske","effect":"Avstand · INT til angrep · 1d8 skade","mode":"ranged","attribute":"intelligence","die":8,"penalty":5,"mods":{}},
	"dagger": {"title": "Lett dolk", "effect": "Finesse · 1d4 skade · −4 for neste angrep", "mode": "finesse", "die": 4, "penalty": 4, "mods": {}},
	"lock_kit": {"title": "Dolk og finverktøy", "effect": "Finesse · 1d4 skade · +1 Fingerferdighet", "mode": "finesse", "die": 4, "penalty": 4, "mods": {"thievery": 1}},
	"heavy_dagger": {"title": "Tung dolk", "effect": "Finesse · 1d6 skade · −5 for neste angrep", "mode": "finesse", "die": 6, "penalty": 5, "mods": {}},
	"sword": {"title": "Sverd og skjold", "effect": "1d8 skade", "die": 8, "penalty": 5, "mods": {}},
	"shield_sword": {"title": "Sverd og vaktskjold", "effect": "1d8 skade · +1 forsvar", "die": 8, "penalty": 5, "mods": {"armor": 1}},
	"balanced_sword": {"title": "Balansert sverd", "effect": "1d6 skade · +1 angrep", "die": 6, "penalty": 5, "mods": {"strike": 1}},
	"heavy_sword": {"title": "Tungt sverd", "effect": "1d10 skade · −1 angrep", "die": 10, "penalty": 5, "mods": {"strike": -1}},
	"treatment_kit": {"title": "Dolk og feltveske", "effect": "Finesse · 1d4 skade · +2 HP ved vellykket behandling", "mode": "finesse", "die": 4, "penalty": 4, "mods": {"heal": 2}},
	"rune_staff": {"title": "Runestav", "effect": "1d4 våpenskade · +1 runeangrep", "die": 4, "penalty": 5, "mods": {"spell_attack": 1}},
	"hunter_bow": {"title": "Jaktbue", "effect": "Avstand · DEX til angrep · 1d6 skade", "mode": "ranged", "die": 6, "penalty": 5, "mods": {}},
}


static func example(build: String, expanded := true) -> Dictionary:
	var entry: Dictionary = CLASSES[build]
	var preset := {"name": entry.example, "build": build, "background": entry.background,
		"creation": "abc", "origin": entry.origin, "kit": "treatment_kit" if build == "medic" else entry.kits[0]}
	if expanded:
		preset = complete_creation(preset)
	return create(entry.example, build, entry.background, preset)


static func complete_creation(draft: Dictionary) -> Dictionary:
	var person := draft.duplicate(true)
	var class_entry: Dictionary = CLASSES[person.build]
	if person.get("origin", "").is_empty():
		person.origin = class_entry.origin
	if person.get("background", "").is_empty():
		person.background = class_entry.background
	var examples := {
		"skald": ["pilothouse","chorus","lined","trail_kit","stealth","medicine","dock_balance","long_song"],
		"alchemist": ["veinlistener","solvent","leather","trail_kit","thievery","perception","powder_reader","flask_case"],
		"rogue": ["rootwalker", "safecracker", "mantle", "trail_kit", "medicine", "diplomacy", "green_shadow", "ghost_hands"],
		"fighter": ["peakborn", "duelist", "leather", "mining_pick", "acrobatics", "medicine", "cliff_blood", "precise_arc"],
		"warden": ["stonekin", "wall", "mail", "field_bandage", "medicine", "thievery", "stone_step", "sure_watch"],
		"medic": ["pilothouse", "surgeon", "lined", "trail_kit", "stealth", "diplomacy", "dock_balance", "second_bag"],
		"runecaster": ["veinlistener", "ember", "mantle", "trail_kit", "perception", "medicine", "powder_reader", "sharp_rune"],
		"ranger": ["reedborn", "trails", "leather", "trail_kit", "stealth", "athletics", "wetfoot", "first_sign"],
	}
	if person.get("technique", "").is_empty():
		for id in Techniques.ALL:
			if Techniques.ALL[id].build == person.build and Techniques.ALL[id].level == 1:
				person.technique = id
				break
	var seed_options: Array = examples[Frontier.base(person.build)].duplicate()
	if Frontier.JOBS.has(person.build):
		seed_options[1] = person.build+"0"
		seed_options[7] = person.build+"_00"
	for field in [["heritage", seed_options[0]], ["path", seed_options[1]], ["armor_kit", seed_options[2]], ["gear", seed_options[3]]]:
		if person.get(field[0], "").is_empty() and valid_option(person.build, field[0], field[1], person):
			person[field[0]] = field[1]
	if person.get("heritage", "").is_empty():
		for id: String in Options.HERITAGES:
			if valid_option(person.build, "heritage", id, person):
				person.heritage = id
				break
	if person.build in Frontier.CASTERS:
		for field in [["spell_a", "sparkneedle"], ["spell_b", "warm_stitch"]]:
			if person.get(field[0], "").is_empty() and valid_option(person.build, field[0], field[1], person):
				person[field[0]] = field[1]

	var boosts := {
		"skald": ["charisma","charisma","wisdom","charisma","dexterity","constitution","wisdom"],
		"alchemist": ["dexterity","intelligence","constitution","intelligence","dexterity","constitution","wisdom"],
		"rogue": ["intelligence", "dexterity", "wisdom", "dexterity", "strength", "constitution", "charisma"],
		"fighter": ["constitution", "strength", "dexterity", "strength", "constitution", "wisdom", "dexterity"],
		"warden": ["constitution", "strength", "constitution", "strength", "constitution", "charisma", "wisdom"],
		"medic": ["wisdom", "wisdom", "constitution", "wisdom", "dexterity", "constitution", "intelligence"],
		"runecaster": ["dexterity", "intelligence", "wisdom", "intelligence", "dexterity", "constitution", "wisdom"],
		"ranger": ["dexterity", "dexterity", "wisdom", "dexterity", "strength", "constitution", "wisdom"],
	}
	var preferred := {"train_a": seed_options[4], "train_b": seed_options[5], "origin_1": seed_options[6],
		"class_1": seed_options[7], "skill_1": "soft_steps"}
	var preferred_boosts: Array = boosts["runecaster" if person.build in Frontier.CASTERS else Frontier.base(person.build)]
	var ids := ["ancestry_b", "background_a", "background_b", "start_a", "start_b", "start_c", "start_d"]
	for index in range(ids.size()):
		preferred[ids[index]] = preferred_boosts[index]
	person.growth = advancement(person, Options.LAST_LEVEL).choices
	for slot: Array in Options.slots_for(person):
		if slot[1] > 1:
			break
		var state := advancement(person, 1, slot[0])
		if person.growth.has(slot[0]) or not Options.active_slot(slot, state):
			continue
		var catalog: Dictionary
		match String(slot[2]):
			"train": catalog = SKILLS
			"ancestry_boost", "background_boost", "free_boost": catalog = ATTRIBUTES
			_: catalog = Options.TALENTS
		var candidates := catalog.keys()
		if slot[2] in ["ancestry_boost","background_boost","free_boost"]:
			var primary: String = class_entry.key
			candidates = [primary,"dexterity","constitution","wisdom"] + candidates
			if slot[0] == "ancestry_b" and state.choices.get("ancestry_a") != primary:
				preferred.ancestry_b = primary
			if slot[0] == "background_b" and state.choices.get("background_a") != primary:
				preferred.background_b = primary
		if preferred.has(slot[0]):
			candidates.push_front(preferred[slot[0]])
		for id: String in candidates:
			if Options.restriction(person, slot, id, state).is_empty():
				person.growth[slot[0]] = id
				break
	person.growth = advancement(person, Options.LAST_LEVEL).choices
	return person


# Keep manual choices, including their prerequisites, when suggesting a plan.
static func plan_to_twenty(member: Dictionary, alternate := false) -> Dictionary:
	var hero := member.duplicate(true)
	hero.growth = advancement(hero, Options.LAST_LEVEL).choices
	var manual: Dictionary = hero.growth.duplicate()
	for slot: Array in Options.slots_for(hero):
		if slot[1] == 1 or hero.growth.has(slot[0]):
			continue
		var current := advancement(hero, slot[1], slot[0])
		var ids := []
		if slot[2] in Options.BOOST_KINDS:
			ids = ATTRIBUTES.keys()
			ids.push_front(CLASSES[hero.build].key)
		elif slot[2] == "rank":
			ids = SKILLS.keys()
			if alternate:
				ids.reverse()
			if hero.get("path") == "safecracker":
				ids.push_front("thievery")
		else:
			for id: String in Options.TALENTS:
				var entry: Dictionary = Options.TALENTS[id]
				if entry.kind == "secondary":
					continue
				if not Options.feat_fits(slot,entry):
					continue
				if entry.get("build",hero.build) == hero.build or (alternate and current.invested < 3 and Options.borrowed(hero,entry,current)):
					ids.append(id)
			if alternate:
				ids.reverse()
			var order := {}
			for i in range(ids.size()):
				order[ids[i]] = i
			ids.sort_custom(func(a,b):
				var x: Dictionary = Options.TALENTS[a]
				var y: Dictionary = Options.TALENTS[b]
				if current.invested > 0 and alternate:
					var borrowed := Options.borrowed(hero,x,current)
					if borrowed != Options.borrowed(hero,y,current):
						return borrowed
				if x.get("level",1) != y.get("level",1):
					return x.get("level",1) > y.get("level",1)
				if x.has("build") != y.has("build"):
					return x.has("build")
				return order[a] < order[b])
		for id: String in ids:
			if not Options.restriction(hero, slot, id, current).is_empty():
				continue
			hero.growth[slot[0]] = id
			var result: Dictionary = advancement(hero, Options.LAST_LEVEL).choices
			if result.has_all(manual.keys()):
				break
			hero.growth.erase(slot[0])
	return hero


static func starter_party() -> Array:
	var result := []
	for build in ["rogue", "fighter", "warden", "medic"]:
		result.append(example(build))
	return result


static func create(character_name: String, build: String, background: String, options := {}) -> Dictionary:
	var clean := character_name.strip_edges()
	if clean.is_empty() or clean.length() > 32 or not CLASSES.has(build):
		return {}
	if not background.is_empty() and not BACKGROUNDS.has(background):
		return {}
	var result := {"name": clean, "build": build, "background": background}
	if options.get("ascend_branch") == "guard":
		result.ascend_branch = "guard"
	if options.get("prestige_plan") is Array and not options.prestige_plan.is_empty():
		result.prestige_plan = Prestige.plan(options.merged({"build":build},true))
	if options.get("creation") == "abc":
		result.creation = "abc"
	for key in ["origin", "boost", "focus", "kit", "heritage", "path", "armor_kit", "gear", "technique"] + Options.SPELL_SLOTS.keys() + Tactics.CHOICES.keys() + Loot.SLOTS.keys() + ["engraving"]:
		var value: Variant = options.get(key, "")
		if result.has("creation") and key in ["boost", "focus"]:
			continue
		if not value is String:
			return {}
		if not value.is_empty():
			if not valid_option(build, key, value, result):
				return {}
			result[key] = value
	if options.get("previous_spells") is Dictionary:
		var previous := {}
		for key: String in Options.SPELL_SLOTS:
			var old: Variant = options.previous_spells.get(key)
			if result.has(key) and old is String and valid_option(build,key,old,result) and Options.SPELLS[old].get("rank",1) < Options.SPELLS[result[key]].get("rank",1):
				previous[key] = old
		if not previous.is_empty():
			result.previous_spells = previous
	var fallback: String = options.get("previous_technique","") if options.get("previous_technique") is String else ""
	if Techniques.ALL.get(fallback,{}).get("build") == build and result.has("technique") and Techniques.ALL[fallback].level < Techniques.ALL[result.technique].level:
		result.previous_technique = fallback
	if Tactics.TIMING.has(options.get("timing")) and options.timing != "hit":
		result.timing = options.timing
	if Options.Mastery.FORMATIONS.has(options.get("position")) and options.position != "auto":
		result.position = options.position
	if Tactics.Discipline.FOCUS.has(options.get("gain_mode")):
		result.gain_mode = options.gain_mode
	if Tactics.Discipline.BRANCHES.has(options.get("branch")):
		result.branch = options.branch
	for key in ["targeting","patient"]:
		var catalog := Tactics.TARGETS if key == "targeting" else Tactics.PATIENTS
		if catalog.has(options.get(key)) and options[key] != "":
			result[key] = options[key]
	if options.get("strict",false) is bool and options.get("strict",false):
		result.strict = true
	if options.get("reserve") is int and options.reserve > 0:
		result.reserve = mini(Options.Resonance.CAP,options.reserve)
	var reactions := Tactics.clean_rules(options.get("reactions"), false, true)
	if not reactions.is_empty():
		result.reactions = reactions
	if options.get("profiles") is Dictionary:
		for key in options.profiles:
			var profile: Variant = options.profiles[key]
			if key not in Tactics.Orders.PROFILES or not profile is Dictionary or profile.get("targeting","") not in Tactics.TARGETS:
				continue
			var saved := Tactics.clean_rules(profile.get("rules"))
			if saved.size() > 0:
				if not result.has("profiles"):
					result.profiles = {}
				result.profiles[key] = {"rules":saved,"targeting":profile.get("targeting","")}
	var rules := Tactics.clean_rules(options.get("rules"))
	if not rules.is_empty():
		result.rules = rules
	var growth: Variant = options.get("growth", {})
	if growth is Dictionary and not growth.is_empty():
		result.growth = growth
		var choices: Dictionary = advancement(result, Options.LAST_LEVEL).choices
		if choices.is_empty():
			result.erase("growth")
		else:
			result.growth = choices
			for key in ["secondary_technique","secondary_spell","secondary_timing"]:
				if options.get(key) is String:
					result[key] = options[key]
			if result.has("secondary_technique") or result.has("secondary_timing") or result.has("secondary_spell"):
				prune_secondary(result)
	if Options.Schools.ALL.has(options.get("school")) and can_study(result):
		result.school = options.school
	return result


static func can_study(member: Dictionary) -> bool:
	return member.build in Frontier.CASTERS or member.get("path") == "runesword" or advancement(member,Options.LAST_LEVEL).secondary in Frontier.CASTERS


static func prune_secondary(member: Dictionary) -> void:
	var state := advancement(member, Options.LAST_LEVEL)
	if state.secondary.is_empty() or not Tactics.TIMING.has(member.get("secondary_timing")):
		member.erase("secondary_timing")
	if not secondary_techniques(state,Options.LAST_LEVEL).has(member.get("secondary_technique")):
		member.erase("secondary_technique")
	if not secondary_spells(member,state,Options.LAST_LEVEL).has(member.get("secondary_spell")):
		member.erase("secondary_spell")


static func secondary_techniques(state: Dictionary, level: int) -> Array:
	var available := []
	if state.secondary.is_empty():
		return available
	for id in Techniques.ALL:
		var technique: Dictionary = Techniques.ALL[id]
		if technique.build != state.secondary or level < 2 * technique.level:
			continue
		var needed := 3 if technique.level >= 6 else (2 if technique.level >= 3 else 1)
		if state.invested >= needed:
			available.append(id)
	return available


static func secondary_rank(state: Dictionary, level: int) -> int:
	if state.secondary not in Frontier.CASTERS:
		return 0
	return mini(5,mini(2 * state.invested - 1,ceili(level / 4.0)))


static func secondary_spells(member: Dictionary, state: Dictionary, level: int) -> Array:
	var available := []
	var rank := secondary_rank(state,level)
	if rank > 0:
		for id in Options.SPELLS:
			if Options.SPELLS[id].get("rank",1) <= rank and not Options.SPELL_SLOTS.keys().any(func(slot): return id == member.get(slot)):
				available.append(id)
	return available


static func valid_option(build: String, key: String, value: String, draft := {}) -> bool:
	if Loot.SLOTS.has(key):
		return Loot.can_equip(draft,key,value)
	if Tactics.CHOICES.has(key):
		return Tactics.valid(key, value, draft)
	match key:
		"school": return Options.Schools.ALL.has(value) and can_study(draft)
		"technique": return Techniques.ALL.get(value, {}).get("build") == build
		"origin": return ORIGINS.has(value)
		"boost": return ATTRIBUTES.has(value) and int(CLASSES[build].get(value, 0)) < 4
		"focus": return SKILLS.has(value)
		"kit": return CLASSES[build].kits.has(value)
		"heritage": return Options.HERITAGES.has(value) and Options.HERITAGES[value].origin == draft.get("origin")
		"path": return Options.PATHS.has(value) and Options.PATHS[value].build == build
		"armor_kit": return Options.ARMOR.has(value)
		"gear": return Options.GEAR.has(value)
		"engraving": return Loot.ENGRAVINGS.has(value) and Loot.can_engrave(draft)
		_:
			if not Options.SPELL_SLOTS.has(key) or not Options.SPELLS.has(value):
				return false
			if build not in Frontier.CASTERS and not (draft.get("path") == "runesword" and key == "spell_a" and Options.SPELLS[value].kind == "attack"):
				return false
			for other: String in Options.SPELL_SLOTS:
				if other != key and value == draft.get(other):
					return false
			return true


static func advancement(member: Dictionary, level: int, until := "") -> Dictionary:
	var entry: Dictionary = CLASSES[member.build]
	var remaster: bool = member.get("creation") == "abc"
	var attributes := {}
	for key: String in ATTRIBUTES:
		attributes[key] = int(entry.key == key) if remaster else int(entry.get(key, 0)) + int(member.get("boost") == key)
	var ranks := {}
	var origin: Dictionary = ORIGINS.get(member.get("origin"), {})
	var background: Dictionary = BACKGROUNDS.get(member.get("background"), {})
	var background_skill: String = background.get("skill", "") if remaster or member.get("background") in ["scribe", "guide", "trader", "smith"] else ""
	for skill: String in SKILLS:
		ranks[skill] = int(entry.skills.has(skill) or background_skill == skill)
	var creation := {}
	if remaster:
		creation = {"ancestry": origin.get("boost", ""), "background": background.get("boosts", []),
			"duplicate_training": entry.skills.has(background_skill)}
	return Options.resolve(member, level, attributes, ranks, creation, until)


static func available_choices(member: Dictionary, level: int) -> int:
	var total := 0
	for count: int in pending_by_level(member, level).values():
		total += count
	return total


static func pending_by_level(member: Dictionary, level: int) -> Dictionary:
	var state := advancement(member, level)
	var pending := {}
	for slot: Array in Options.slots_for(member):
		if slot[1] <= level and Options.active_slot(slot, state) and not state.choices.has(slot[0]):
			pending[slot[1]] = int(pending.get(slot[1], 0)) + 1
	return pending


static func creation_complete(member: Dictionary) -> bool:
	if member.get("creation") != "abc":
		return true
	return not member.get("origin", "").is_empty() and not member.get("background", "").is_empty() \
		and not member.get("heritage", "").is_empty() and not member.get("path", "").is_empty() \
		and available_choices(member, 1) == 0


static func proficiencies(build: String, level: int) -> Dictionary:
	var ranks := {"weapon": CLASSES[build].weapon_rank, "armor": 1, "fortitude": 1, "reflex": 1, "will": 1,
		"spell": int(build in Frontier.CASTERS)}
	ranks[CLASS_SAVES[build]] = 2
	for key: String in CLASS_RANKS[build]:
		for milestone: int in CLASS_RANKS[build][key]:
			ranks[key] += int(level >= milestone)
	return ranks


static func roster(entries: Variant) -> Array:
	var result := []
	if not entries is Array:
		return result
	for entry: Variant in entries:
		if entry is Dictionary:
			if not (entry.get("name") is String and entry.get("build") is String and entry.get("background", "") is String):
				continue
			var person := create(entry.name, entry.build, entry.get("background", ""), entry)
			if not person.is_empty():
				result.append(person)
		if result.size() == PARTY_LIMIT:
			break
	return result


static func legacy(build: String) -> Dictionary:
	var safe_build := build if CLASSES.has(build) else "rogue"
	return {"name": CLASSES[safe_build].example, "build": safe_build, "background": ""}
