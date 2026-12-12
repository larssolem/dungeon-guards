extends RefCounted

const MonsterSets = preload("res://game/monster_sets.gd")
const Heir = preload("res://game/heirlooms.gd")
const SLOTS := {"ring":"Ring", "amulet":"Amulett", "boots":"Støvler","gloves":"Hansker","cloak":"Kappe","socket":"Runesokkel",
	"belt":"Belte","bracer":"Armbånd","charm":"Talisman","crown":"Krone","brooch":"Brosje","bracers":"Armring"}
const ENGRAVINGS := {
	"frost":{"title":"Rimskrift","effect":"−1 på våpen- og runeangrep. Første treff per kamp svekker neste fiendeangrep med 3.","mods":{"strike":-1,"spell_attack":-1},"ability":"hit chill"},
	"rift":{"title":"Revneskrift","effect":"−2 forsvar. Første treff per kamp senker målets forsvar med 3.","mods":{"armor":-2},"ability":"hit expose"},
	"signal":{"title":"Sporskrift","effect":"−2 forsvar. Første treff per kamp merker målet for en alliert.","mods":{"armor":-2},"ability":"hit mark"},
	"shelter":{"title":"Lysskrift","effect":"−1 på våpen- og runeangrep. Første treff med en alliert på halv HP eller mindre gir alle levende et skjold.","mods":{"strike":-1,"spell_attack":-1},"ability":"ally aegis"},
	"tide":{"title":"Flomskrift","effect":"−2 forsvar. Første runetreff per kamp skaper to åpninger og gir en alliert ekstra skade ved treff.","mods":{"armor":-2},"ability":"spell cascade"},
}
const DEEP := {
	"coil":{"slot":"belt","title":"Spolebelte","effect":"+1 angrep","mods":{"strike":1},"price":120},
	"current":{"slot":"bracer","title":"Strømbånd","effect":"+1 runeangrep","mods":{"spell_attack":1},"price":120},
	"ember":{"slot":"charm","title":"Gnist","effect":"+1 kraft ved etappestart fra nivå 5.","power":"spark","price":120},
	"bark":{"slot":"belt","title":"Barkbelte","effect":"+8 HP","mods":{"hp":8},"price":120},
	"root":{"slot":"bracer","title":"Rotbånd","effect":"+1 skadevern","mods":{"guard":1},"price":120},
	"leaf":{"slot":"charm","title":"Sølvblad","effect":"Immun mot giftskade.","power":"antidote","price":120},
}
const GOODS := {
	"ore":{"title":"Kobbermalm", "value":3},
	"amber":{"title":"Ravklump", "value":5},
	"silk":{"title":"Sølvbrokade", "value":7},
	"gem":{"title":"Stjernestein", "value":24},
	"shard":{"title":"Dybdeskår","value":0},
}
const RECIPES := {
	"mirror_ring":{"ore":8,"gem":1},
	"vow":{"silk":6,"gem":1},
	"sprout":{"amber":8,"gem":1},
}
const UPGRADES := {
	"prism":{"mirror_ring":1,"silk":8,"gem":4},
	"hourglass":{"vow":1,"amber":10,"gem":4},
	"relay":{"sprout":1,"ore":12,"gem":4},
}
const RELICS := {
	"prism":{"slot":"ring","title":"Ekkoets prisme","effect":"Gir motsvar. Dine kombinasjoner bygger 2 resonans i stedet for 1.","mods":{"counter":1,"prism":1},"price":450},
	"hourglass":{"slot":"amulet","title":"Timeglasset","effect":"Gir beskyttelse av allierte. En rune som koster minst 2 resonans fornyer brukt hovedteknikk.","mods":{"rescue":1,"hourglass":1},"price":450},
	"relay":{"slot":"boots","title":"Lysløper","effect":"Gir skjold ved overheling. Første reaksjon i hver kamp gir 1 resonans.","mods":{"overheal":1,"relay_charge":1},"price":450},
}
const DROPS := {
	"mirror_ring":{"slot":"ring", "title":"Speilring", "effect":"Motsvar ved bom mot deg. Koster en reaksjon.", "mods":{"counter":1}, "price":165},
	"vow":{"slot":"amulet", "title":"Vaktløfte", "effect":"Overta angrep mot en såret alliert. Koster en reaksjon.", "mods":{"rescue":1}, "price":175},
	"sprout":{"slot":"boots", "title":"Vårsteg", "effect":"Overheling fra behandling og runer gir opptil 8 skjold per mål.", "mods":{"overheal":1}, "price":170},
	"falcon":{"slot":"ring", "title":"Falkering", "effect":"+1 til angrep og +2 Oppmerksomhet", "mods":{"strike":1,"perception":2}, "price":95},
	"cinder":{"slot":"ring", "title":"Ildskrift", "effect":"+1 runeangrep og +2 runeskade", "mods":{"spell_attack":1,"spell_damage":2}, "price":130},
	"whisper":{"slot":"ring", "title":"Hviskeringen", "effect":"+2 Fingerferdighet og Sniking", "mods":{"thievery":2,"stealth":2}, "price":90},
	"iron":{"slot":"amulet", "title":"Jernhjerte", "effect":"+1 forsvar og +6 HP", "mods":{"armor":1,"hp":6}, "price":140},
	"salve":{"slot":"amulet", "title":"Livskilden", "effect":"+2 Medisin. Kan behandle sårede i kamp med 4 HP.", "mods":{"medicine":2,"field_heal":4}, "price":105},
	"voice":{"slot":"amulet", "title":"Sendebudets sølv", "effect":"+2 Diplomati og mulighet til å forhandle", "mods":{"diplomacy":2,"parley":1}, "price":120},
	"mist":{"slot":"boots", "title":"Tåkesteg", "effect":"+2 Akrobatikk og Refleks", "mods":{"acrobatics":2,"reflex":2}, "price":85},
	"crag":{"slot":"boots", "title":"Bergtråkk", "effect":"+2 Atletikk og Standhaftighet", "mods":{"athletics":2,"fortitude":2}, "price":85},
	"oak":{"slot":"boots", "title":"Rotfeste", "effect":"+1 skadevern og +2 Vilje", "mods":{"guard":1,"will":2}, "price":150},
}


# One family per piece. A legendary upgrade still counts in the same slot.
const FORGE := {
	"coalhand":{"slot":"gloves","title":"Glørgrep","effect":"+1 angrep","mods":{"strike":1}},
	"mantle":{"slot":"cloak","title":"Ildkappe","effect":"+2 Vilje","mods":{"will":2}},
	"ruby":{"slot":"socket","title":"Ildstein","effect":"Gjør angrep og angrepsruner til ild på alle ruter.","element":"fire"},
	"rimehand":{"slot":"gloves","title":"Rimgrep","effect":"+1 runeangrep","mods":{"spell_attack":1}},
	"veil":{"slot":"cloak","title":"Rimkappe","effect":"+1 forsvar","mods":{"armor":1}},
	"sapphire":{"slot":"socket","title":"Froststein","effect":"Gjør angrep og angrepsruner til frost på alle ruter.","element":"ice"},
}
const AFFIXES := {
	"vigour":["Liv","HP","hp",4],
	"accuracy":["Presisjon","angrep","strike",1],
	"insight":["Innsikt","runeskade","spell_damage",2],
}
const QUALITY := ["Smidd","Sjelden","Episk"]
const MATERIALS := {"gloves":"ore","cloak":"silk","socket":"amber"}
static var SETS := Heir.sets({
	"surge":{"title":"Kraftstrøm","parts":["coil","current","ember"],"pair":"+2 runeskade og +1 angrep","mods":{"spell_damage":2,"strike":1},
		"full":"Første klasseevne eller hybridteknikk per kamp gir én kraft tilbake.","power":"refund"},
	"grove":{"title":"Sølvlund","parts":["bark","root","leaf"],"pair":"+1 forsvar og +6 HP","mods":{"armor":1,"hp":6},
		"full":"Alle levende starter hver kamp med 4 skjold per fullt sett.","power":"grove"},
	"pyre":{"title":"Ildløfte","parts":["coalhand","mantle","ruby"],"pair":"+1 angrep og +2 runeskade","mods":{"strike":1,"spell_damage":2},
		"full":"Bind gir to åpninger og senker fiendens forsvar med 3.","power":"bind_open"},
	"glacier":{"title":"Isbre","parts":["rimehand","veil","sapphire"],"pair":"+1 vern og +1 skadevern","mods":{"ward":1,"guard":1},
		"full":"Rens gir alle levende 6 skjold og fornyer egne reaksjoner.","power":"purify"},

	"mountain":{"title":"Fjellvakt","parts":["falcon","iron","crag"],
		"pair":"+1 forsvar og +1 skadevern","mods":{"armor":1,"guard":1},
		"full":"Første treff fra fronten gir alle levende skjold.","ability":"front aegis"},
	"night":{"title":"Nattlys","parts":["cinder","voice","mist"],
		"pair":"+1 runeangrep og +2 runeskade","mods":{"spell_attack":1,"spell_damage":2},
		"full":"Første treff med en rune gir to åpninger og dobbel puls til neste allierte.","ability":"spell cascade"},
	"camp":{"title":"Feltleir","parts":["whisper","salve","oak"],
		"pair":"+2 Medisin og én ekstra behandling","mods":{"medicine":2,"treatments":1},
		"full":"Første treff mens en alliert har høyst halv HP helbreder hele gruppa.","ability":"ally rally"},
	"spring":{"title":"Vårpakt","parts":["mirror_ring","vow","sprout"],
		"pair":"+1 Refleks, Standhaftighet og Vilje","mods":{"reflex":1,"fortitude":1,"will":1},
		"full":"To reaksjoner per runde. Legendariske varianter teller også.","power":"extra_reaction"},
})
const ORIGINALS := {"prism":"mirror_ring","hourglass":"vow","relay":"sprout"}


static func set_piece(id: String) -> String:
	return ITEMS.get(id,{}).get("base",ORIGINALS.get(id,id))


static func set_id(id: String) -> String:
	if ITEMS.get(id,{}).has("class_set"):
		return ITEMS[id].class_set
	var base := set_piece(id)
	for key in SETS:
		if SETS[key].parts.has(base):
			return key
	return ""


static func counts(person: Dictionary) -> Dictionary:
	var result := {}
	for slot in SLOTS:
		var item: String = person.get(slot,"")
		if ITEMS.get(item,{}).get("slot") != slot or not matches_class(person,item):
			continue
		var key := set_id(item)
		if not key.is_empty():
			result[key] = result.get(key,0) + 1
	return result


static func set_info(key: String, amount: int) -> String:
	var entry: Dictionary = SETS[key]
	var names := PackedStringArray()
	for part in entry.parts:
		names.append(title(part))
	return "%s · %d/3 · %s\n%s 2 · %s\n%s 3 · %s" % [entry.title,amount,", ".join(names),
		"✓" if amount >= 2 else "○",entry.pair,"✓" if amount >= 3 else "○",entry.full]


static var ITEMS := _catalog()
static var CRAFTS := _recipes()


static func icon(slot: String) -> String:
	return {"crown":"shield","brooch":"ring","bracers":"fight","belt":"shield","bracer":"fight","charm":"ring","gloves":"fight","cloak":"shield","socket":"ring","boots":"boot"}.get(slot,slot)


static func _catalog() -> Dictionary:
	var items := DROPS.merged(RELICS).merged(DEEP)
	for key in FORGE:
		var item: Dictionary = FORGE[key].duplicate(true)
		item.merge({"price":100,"base":key,"tier":0})
		items[key] = item
		for affix in AFFIXES:
			var data: Array = AFFIXES[affix]
			for tier in [1,2]:
				var variant := item.duplicate(true)
				var amount: int = data[3] * tier
				variant.title += " · %s · %s" % [QUALITY[tier],data[0]]
				variant.effect += " · +%d %s" % [amount,data[1]]
				variant.tier = tier
				variant.affix = affix
				variant.price += 75 * tier
				variant.mods = variant.get("mods",{})
				variant.mods[data[2]] = int(variant.mods.get(data[2],0)) + amount
				items["%s_%s_%d" % [key,affix,tier]] = variant
	Heir.catalog(items,SETS)
	MonsterSets.catalog(items, SETS, SLOTS)
	return items


static func _recipes() -> Dictionary:
	var recipes := RECIPES.merged(UPGRADES)
	for id in FORGE:
		var material: String = MATERIALS[FORGE[id].slot]
		recipes[id] = {"gem":1,material:5}
	for id in DEEP:
		var material: String = {"belt":"ore","bracer":"silk","charm":"amber"}[DEEP[id].slot]
		recipes[id] = {"shard":8,material:5,"gem":2}
	return recipes


static func citadel_drop(seed_value: int, boss: bool) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x93ef3
	if not boss and rng.randf() > 0.22:
		return ""
	var base: String = FORGE.keys()[rng.randi_range(0,FORGE.size()-1)]
	var affix: String = AFFIXES.keys()[rng.randi_range(0,AFFIXES.size()-1)]
	return "%s_%s_%d" % [base,affix,2 if rng.randf() < (0.25 if boss else 0.05) else 1]


static func forge_cost(id: String, affix: String) -> int:
	var item: Dictionary = ITEMS.get(id,{})
	if item.has("hoard") or not item.has("base") or not AFFIXES.has(affix):
		return 0
	if item.get("affix") == affix:
		return 3 if item.tier == 1 else 0
	return 1


static func _forge(profile: Dictionary, id: String, affix: String) -> bool:
	var cost := forge_cost(id,affix)
	if cost == 0 or sellable(profile,id) < 1 or profile.gold < 40 * cost or sellable(profile,"gem") < cost:
		return false
	var item: Dictionary = ITEMS[id]
	var grade := 2 if cost == 3 else maxi(1,item.tier)
	var result := "%s_%s_%d" % [item.base,affix,grade]
	profile.gold -= cost * 40
	for key in ["gem",id]:
		profile.stock[key] -= cost if key == "gem" else 1
		if profile.stock[key] == 0:
			profile.stock.erase(key)
	profile.stock[result] = int(profile.stock.get(result,0)) + 1
	return true


static func can_engrave(person: Dictionary) -> bool:
	for slot in SLOTS:
		if ITEMS.get(person.get(slot),{}).get("slot") == slot:
			return true
	return false


static func legendary(id: String) -> bool:
	return RELICS.has(id) or ITEMS.get(id,{}).get("tier",0) >= 3


static func matches_class(person: Dictionary, id: String) -> bool:
	var item: Dictionary = ITEMS.get(id, {})
	return not item.has("class_set") or person.get("build") == item.build


static func can_buy(id: String) -> bool:
	var item: Dictionary = ITEMS.get(id, {})
	return not item.is_empty() and not item.has("class_set") and not item.has("hoard") and not item.has("base") and not CRAFTS.has(id)


static func can_equip(person: Dictionary, slot: String, id: String) -> bool:
	if ITEMS.get(id,{}).get("slot") != slot or not matches_class(person,id):
		return false
	if legendary(id):
		for other in SLOTS:
			if other != slot and legendary(person.get(other,"")):
				return false
	return true


static func drops(seed_value: int, goods: String, boss: bool) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0xa145d7
	var found := [goods]
	if boss:
		found.append("gem")
	if rng.randf() < (0.5 if boss else 0.12):
		found.append(DROPS.keys()[rng.randi_range(0, DROPS.size() - 1)])
	return found


static func title(id: String) -> String:
	return GOODS[id].title if GOODS.has(id) else ITEMS[id].title


static func value(id: String) -> int:
	return GOODS[id].value if GOODS.has(id) else floori(ITEMS[id].price * 0.4)


# Stock includes worn copies. Removing or replacing a hero frees them automatically.
static func available(stock: Dictionary, party: Array, id: String) -> int:
	var count := int(stock.get(id, 0))
	if ITEMS.has(id):
		for person: Dictionary in party:
			count -= int(person.get(ITEMS[id].slot) == id)
	return count


static func sellable(profile: Dictionary, id: String) -> int:
	if profile.get("locked",{}).has(id):
		return 0
	var free := available(profile.stock, profile.party, id)
	if profile.dungeon.has("next_party"):
		free = mini(free, available(profile.stock, profile.dungeon.next_party, id))
	var guild: Dictionary = profile.get("guild",{})
	if not guild.is_empty() and ITEMS.has(id):
		for i in range(guild.index+1,guild.rows.size()):
			free = mini(free,available(profile.stock,guild.rows[i].party,id))
	return free


# Magic equipment belongs to a party position. Preserve all other build choices.
static func outfit(party: Array, source: Array) -> Array:
	if party.size() != source.size():
		return []
	var draft := party.duplicate(true)
	for i in range(draft.size()):
		for key in SLOTS.keys() + ["engraving"]:
			draft[i].erase(key)
			if source[i].has(key):
				draft[i][key] = source[i][key]
	return draft


static func assigned(profile: Dictionary, route: String) -> String:
	for id in profile.get("presets",{}):
		if profile.presets[id].get("gear_routes",[]).has(route):
			return id
	return ""


static func fits(profile: Dictionary, party: Array) -> bool:

	for person: Dictionary in party:
		for slot in SLOTS:
			if person.has(slot) and (not can_equip(person,slot,person[slot]) or available(profile.stock,party,person[slot]) < 0):
				return false
		for key in ["sigil_a", "sigil_b"]:
			if person.has(key) and not profile.sigils.has(person[key]):
				return false
	return true


static func craft_price(id: String) -> int:
	return 150 if UPGRADES.has(id) else 20


static func can_craft(profile: Dictionary, id: String) -> bool:
	if not CRAFTS.has(id) or profile.gold < craft_price(id):
		return false
	for material in CRAFTS[id]:
		if sellable(profile,material) < CRAFTS[id][material]:
			return false
	return true


static func trade(profile: Dictionary, action: String, id := "") -> bool:
	if action == "lock" and ITEMS.get(id,{}).has("serial") and profile.stock.has(id):
		if not profile.locked.erase(id):
			profile.locked[id] = true
		return true
	if action == "sort_add":
		var fields := id.split("/")
		if fields.size() != 2 or fields[0] not in Heir.FILTERS or fields[1] not in Heir.ACTIONS:
			return false
		profile.sorting.append({"filter":fields[0],"action":fields[1]})
		return true
	if action in ["sort_up","sort_down"] and id.is_valid_int():
		var source := int(id)
		var destination := source + (-1 if action == "sort_up" else 1)
		if source < 0 or source >= profile.sorting.size() or destination < 0 or destination >= profile.sorting.size():
			return false
		profile.sorting.insert(destination,profile.sorting.pop_at(source))
		return true
	if action == "sort_remove" and id.is_valid_int() and int(id) >= 0 and int(id) < profile.sorting.size():
		profile.sorting.remove_at(int(id))
		return true
	if action.begins_with("revise_"):
		if action not in ["revise_3","revise_4","revise_6"] or not ITEMS.get(id,{}).has("serial"):
			return false
		if profile.gold < 40 or profile.stock.get("gem",0) <= 0 or sellable(profile,id) < 1:
			return false
		var result := Heir.revision(ITEMS,id,int(action.trim_prefix("revise_")))
		if result.is_empty():
			return false
		profile.gold -= 40
		profile.stock.gem -= 1
		if not profile.stock.gem:
			profile.stock.erase("gem")
		profile.stock.erase(id)
		profile.stock[result] = 1
		for preset in profile.get("presets",{}).values():
			for hero in preset.party:
				if hero.get(ITEMS[id].slot) == id:
					hero[ITEMS[id].slot] = result
		return true
	if action == "salvage":
		var shards: int = ITEMS.get(id,{}).get("tier",0)
		if shards <= 0 or sellable(profile,id) <= 0:
			return false
		profile.stock[id] -= 1
		if profile.stock[id] == 0:
			profile.stock.erase(id)
		profile.stock.shard = int(profile.stock.get("shard",0)) + shards
		return true
	if action.begins_with("forge_"):
		return _forge(profile,id,action.trim_prefix("forge_"))
	if action == "autosell":
		profile.autosell = not profile.get("autosell",false)
		return true
	if action == "craft" and can_craft(profile, id):
		for material in CRAFTS[id]:
			profile.stock[material] -= CRAFTS[id][material]
			if profile.stock[material] == 0:
				profile.stock.erase(material)
		profile.gold -= craft_price(id)
		profile.stock[id] = int(profile.stock.get(id,0)) + 1
		return true
	if action == "sell_goods":
		var total := 0
		for key: String in GOODS:
			if value(key) <= 0:
				continue
			total += int(profile.stock.get(key, 0)) * value(key)
			profile.stock.erase(key)
		profile.gold += total
		return total > 0
	if action == "buy" and can_buy(id) and profile.gold >= ITEMS[id].price:
		profile.gold -= ITEMS[id].price
		profile.stock[id] = int(profile.stock.get(id, 0)) + 1
		return true
	if action == "sell" and id != "shard" and (ITEMS.has(id) or GOODS.has(id)) and sellable(profile, id) > 0:
		profile.gold += value(id)
		profile.stock[id] -= 1
		if profile.stock[id] == 0:
			profile.stock.erase(id)
		return true
	return false
