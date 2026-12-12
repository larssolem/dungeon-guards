extends RefCounted

const SLOTS := ["crown","brooch","bracers"]
const HOUSES := ["Smedens ed","Regnskog","Katedral","Fjellstorm","Ravnebål","Fyrvakt","Kobbersol","Stjernehøst","Hvitmur","Kullånd","Villrose","Vinterpakt","Jernkrone","Sølvrot","Daglys","Dypild","Månesang","Stormvakt","Slagghjerte","Tornekappe","Klokkespill","Knusestein","Duggfall","Edsring","Glødens arv","Vinterulv","Hellig ro","Blåstein","Eikehjerte","Gravfred","Malmåre","Ravneflukt"]
const BOSSES := ["Slaggkongen","Rotgnageren","Den edløse"]
const PREFIX := [["Sterk","damage",1,"skade"],["Klar","spell_damage",2,"runeskade"],["Stødig","hp",4,"HP"],["Presis","strike",1,"angrep"]]
const SUFFIX := [["av vern","guard",1,"skadevern"],["av vilje","will",1,"Vilje"],["av liv","heal",2,"heling"],["av frost","reflex",1,"Refleks"]]
const RUNES := [["Tom sokkel","",0,""],["Livsrune","hp",12,"HP"],["Vaktrune","armor",1,"forsvar"],["Stormrune","spell_attack",2,"runeangrep"]]
const GRADES := ["","Sjelden","Episk","Legendarisk"]
const POWERS := ["raincall","mirror","unravel","clearsong"]
const BONUSES := ["Klasseevnen gjør målet vått før treff.","Klasseevnen fornyer egen reaksjon.","Klasseevnen bryter motstand før treff.","Klasseevnen renser alle levende."]
const ACTIONS := ["keep","lock","sell","salvage"]
const TITLES := {"keep":"Behold","lock":"Lås","sell":"Selg","salvage":"Demonter"}
const FILTERS := {"rare":"Sjelden","epic":"Episk","legend":"Legendarisk","duplicate":"Dublett","all":"Alle funn"}
const EFFECTS := ["start","wound","boss","crit","ward","open","mark","ally"]
const FINISH := ["aegis","cascade","reprise","rally"]


static func bases() -> Array:
	var result := []
	for i in range(HOUSES.size()):
		for part in ["a","b","c"]:
			result.append("hoard%d%s" % [i,part])
	return result


static func sets(data: Dictionary) -> Dictionary:
	for i in range(HOUSES.size()):
		var key := "hoard"+str(i)
		var bonus: Array = PREFIX[i%4]
		var item: Array = SUFFIX[floori(i/4.0)%4]
		var ability: String = EFFECTS[floori(i/4.0)]+" "+FINISH[i%4]
		var place: String = BOSSES[i%3]+" · Dybde ≥ "+str(1+floori(i/3.0))
		data[key] = {"title":HOUSES[i],"parts":[key+"a",key+"b",key+"c"],"pair":"+%d %s · +%d %s" % [bonus[2],bonus[3],item[2],item[3]],
			"mods":{bonus[1]:bonus[2],item[1]:item[2]},"ability":ability,"full":preload("res://game/mastery.gd").description(ability)+" · "+place}
	return data


static func catalog(items: Dictionary, all_sets: Dictionary) -> void:
	for i in range(HOUSES.size()):
		var group: Dictionary = all_sets["hoard"+str(i)]
		for j in range(3):
			items[group.parts[j]] = {"title":group.title+" · "+["Krone","Brosje","Armring"][j],"slot":SLOTS[j],"effect":group.full,
				"price":180,"hoard":true,"source":BOSSES[i%3],"depth":1+floori(i/3.0)}


static func roll(items: Dictionary, route: String, depth: int, seed_value: int, serial: int, preview := false) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x73f335
	var pools := []
	for i in range(HOUSES.size()):
		if i%3 == ["deep","wild","keep"].find(route) and i < depth*3:
			pools.append(i)
	if pools.is_empty():
		return ""
	var base := "hoard%d%s" % [pools[rng.randi_range(0,pools.size()-1)],"abc"[rng.randi_range(0,2)]]
	if preview:
		return base
	var tier := 1+int(rng.randi_range(1,15)<=depth)
	if depth >= 5 and rng.randf() < 0.1:
		tier = 3
	var id := "%s:%d:%d:%d:%d:%d:0" % [base,serial,tier,rng.randi_range(0,3),rng.randi_range(0,3),rng.randi_range(1,2)]
	register(items,id)
	return id


# The serial is permanent. Other fields encode immutable revisions so a failed save
# or a simulated run can never mutate another profile's item via the shared catalog.
static func register(items: Dictionary, id: String) -> void:
	if items.has(id) or not id.begins_with("hoard"):
		return
	var fields := id.split(":")
	if fields.size() != 7 or not items.has(fields[0]):
		return
	for i in range(1,7):
		if not fields[i].is_valid_int() or int(fields[i]) < [0,1,1,0,0,1,0][i] or int(fields[i]) > [0,2147483647,3,3,3,2,3][i]:
			return
	var item: Dictionary = items[fields[0]].duplicate(true)
	var tier := int(fields[2])
	var prefix: Array = PREFIX[int(fields[3])]
	var suffix: Array = SUFFIX[int(fields[4])]
	var rune: Array = RUNES[int(fields[6])]
	item.base = fields[0]
	item.serial = int(fields[1])
	item.tier = tier
	item.price += tier*50
	item.title = "#%d · %s · %s %s %s" % [item.serial,GRADES[tier],prefix[0],item.title,suffix[0]]
	item.mods = {}
	var hints := PackedStringArray([rune[0]])
	for entry in [prefix,suffix,rune]:
		if entry[1] == "":
			continue
		var amount: int = entry[2]*(tier+int(fields[5])-1 if entry != rune else 1)
		item.mods[entry[1]] = int(item.mods.get(entry[1],0))+amount
		hints.append("+%d %s" % [amount,entry[3]])
	if tier == 3:
		var index := int(fields[0].trim_prefix("hoard").left(-1))%4
		item.power = POWERS[index]
		hints.append(BONUSES[index])
	item.effect = " · ".join(hints)
	items[id] = item


static func preview(items: Dictionary, id: String, field: int) -> Dictionary:
	var catalog := {id:items[id],items[id].base:items[items[id].base]}
	var next := revision(catalog,id,field)
	return catalog.get(next,{})


static func revision(items: Dictionary, id: String, field: int) -> String:
	if not items.get(id,{}).has("serial") or field not in [3,4,6]:
		return ""
	var parts := id.split(":")
	parts[field] = str((int(parts[field])+1)%4)
	var next := ":".join(parts)
	register(items,next)
	return next


static func decide(profile: Dictionary, item: Dictionary, ignore := "") -> String:
	for rule in profile.get("sorting",[]):
		if rule.filter == "all" or rule.filter == ["","rare","epic","legend"][item.tier]:
			return rule.action
		if rule.filter == "duplicate":
			for id in profile.stock:
				if id != ignore and id.get_slice(":",0) == item.base:
					return rule.action
	return "keep"
