extends RefCounted

const TYPES := {"physical":"Fysisk","fire":"Ild","ice":"Frost","lightning":"Lyn","acid":"Syre","poison":"Gift","holy":"Hellig","death":"Nekrotisk"}
const NAMES := {"wet":"Våt","bleeding":"Blødning","toxic":"Forgiftet","burn":"Brann","disease":"Sykdom","fracture":"Svekket motstand",
	"stun":"Bedøvet","fear":"Frykt","paralyze":"Lammet","silence":"Stillhet","focus":"Konsentrasjon","resolve":"Kontrollvern"}
const CONTROL := ["stun","fear","paralyze","silence"]
const DOT := {"bleeding":"physical","toxic":"poison","burn":"fire","disease":"death"}
const ORDERS := {"drench":"Gjennombløt","fracture":"Bryt motstand","interrupt_spell":"Bryt konsentrasjon","concentrate":"Konsentrer · +6 skade",
	"stun":"Bedøv","fear":"Skrem","paralyze":"Lam","silence":"Forsegl magi","plague":"Smitte","ignite":"Antenn","venom_dart":"Giftpil","cut":"Åpne sår",
	"rescue":"Gjenoppliv","mass_heal":"Gruppepleie","strong_heal":"Livskraft","smite":"Hellig støt"}
const EFFECT := {"drench":"wet","fracture":"fracture","plague":"disease","ignite":"burn","venom_dart":"toxic","cut":"bleeding"}
const HEALS := ["rescue","mass_heal","strong_heal"]
const RITES := {"tempest":["Stormspire","Våt","Lyn","lightning","wet","paralyze"],"crypt":["Gravklokke","Sykdom","Nekrotisk","death","disease","silence"]}


static func init(state: Dictionary) -> void:
	state.ailments = {}
	state.threat = {}
	state.incantation = ""
	state.intent = ""
	for i in range(state.get("sheets",[]).size()):
		state.ailments[i] = {}
	for foe in state.foes:
		foe.status = {}
	if state.get("trial") in RITES:
		var rite: Array = RITES[state.trial]
		for i in range(state.foes.size()):
			var foe: Dictionary = state.foes[i]
			foe.immune = rite[3] if i == 0 else "physical"
			foe.weak = "acid" if state.trial == "tempest" else "holy"
			if i == 1:
				foe.immune = "poison"
				foe.elite = "healer"


static func put(table: Dictionary, key: String, source: int, turns := 2, power := 0) -> bool:
	if key in CONTROL:
		if table.has("resolve"):
			return false
		table.resolve = {"source":source,"turns":3,"power":0}
	table[key] = {"source":source,"turns":turns,"power":power}
	return true


static func cleanse(table: Dictionary) -> void:
	for key in table.keys():
		if key not in ["resolve","focus"]:
			table.erase(key)


static func age(table: Dictionary) -> void:
	for key in table.keys():
		if table[key].erase("pending"):
			continue
		table[key].turns -= 1
		if table[key].turns <= 0:
			table.erase(key)


static func factor(foe: Dictionary, kind: String) -> float:
	if foe.get("immune") == kind:
		return 0.0
	if foe.get("resist") == kind:
		return 1.0 if foe.get("status",{}).has("fracture") else 0.5
	if foe.get("weak") == kind or (kind in ["fire","ice"] and foe.get("resist") in ["fire","ice"]):
		return 1.5
	return 1.0


static func hit(foe: Dictionary, kind: String, damage: int, out: Dictionary, remaining: int) -> int:
	if damage <= 0:
		return 0
	var multiplier := factor(foe,kind)
	out.damage_type = kind
	if multiplier != 1.0:
		out.element = kind
		out.resisted = multiplier < 1.0
	if multiplier == 0:
		out.immune = true
		return 0
	var dealt := maxi(1,floori(damage*multiplier))
	var table: Dictionary = foe.get("status",{})
	if kind == "lightning" and table.has("wet"):
		out.soaked_by = table.wet.source
		table.erase("wet")
		var extra := ceili(dealt * 0.75)
		out.dry_hit = dealt
		out.wet_bonus = mini(extra,maxi(0,remaining-dealt))
		dealt += extra
	return dealt


static func eligible(state: Dictionary, actor: int, action: String, hp: Array) -> bool:
	var ally: Dictionary = state.ailments[actor]
	var foe: Dictionary = state.foes[state.target]
	if action in CONTROL:
		return not foe.status.has("resolve") and not (state.boss and action in ["paralyze","stun"])
	if action == "interrupt_spell":
		return not state.incantation.is_empty()
	if action == "concentrate":
		return not ally.has("focus") and not ally.has("silence")
	if action in EFFECT:
		return not foe.status.has(EFFECT[action])
	if action in HEALS or action == "smite":
		var sheet: Dictionary = state.sheets[actor]
		if sheet.charge < 2 or ally.has("silence") or (action in HEALS and sheet.heal <= 0 and sheet.discipline != "medic"):
			return false
		if action == "rescue":
			return hp.any(func(n): return n <= 0)
		if action in HEALS:
			for i in range(hp.size()):
				if hp[i] > 0 and hp[i] < state.maximum[i]:
					return true
			return false
		return factor(foe,"holy") > 0
	return true


static func use(state: Dictionary, actor: int, action: String, hp: Array, selected := -1) -> Dictionary:
	var foe: Dictionary = state.foes[state.target]
	var sheet: Dictionary = state.sheets[actor]
	var power := 4 + floori(sheet.level/2.0)
	var out := {"actor":actor,"move":action,"foe":state.target,"cue":"open","detail":""}
	if action in EFFECT or action in CONTROL:
		var key: String = EFFECT.get(action,action)
		var turns := 1 if key in CONTROL else 2
		put(foe.status,key,actor,turns,power)
		out.detail = " · %s · %d r." % [foe.name,turns]
		if key in CONTROL:
			out.detail += " · Kontrollvern 3 r."
			state.incantation = ""
	elif action == "interrupt_spell":
		out.detail = " · " + state.incantation
		state.incantation = ""
	elif action == "concentrate":
		put(state.ailments[actor],"focus",actor,3,6)
		out.detail = " · 3 r."
	else:
		sheet.charge -= 2
		out.charge_spent = 2
		if action == "smite":
			out.damage = mini(state.remaining,ward_hit(state,hit(foe,"holy",power*2,out,state.remaining),out))
			state.remaining = maxi(0,state.remaining-out.damage)
			out.enemy_hp = state.remaining
			out.cue = "hero_attack"
			out.detail = " · %d skade" % out.damage
		else:
			var target := selected if selected >= 0 else patient(state,action,hp)
			out.target = target
			out.healing = 0
			out.healed = {}
			out.cue = "treatment"
			for i in range(hp.size()):
				if i == target or (hp[i] > 0 and action == "mass_heal"):
					var before := maxi(0,hp[i])
					hp[i] = mini(state.maximum[i],before+power*(1 if action == "mass_heal" else 3))
					out.healing += hp[i]-before
					if hp[i] > before:
						out.healed[i] = hp[i]-before
					if before == 0:
						cleanse(state.ailments[i])
			out.detail = " · +%d HP" % out.healing
	return out


static func patient(state: Dictionary, action: String, hp: Array) -> int:
	var target := -1
	for i in range(hp.size()):
		if (hp[i] <= 0) != (action == "rescue"):
			continue
		if target < 0 or hp[i]*state.maximum[target] < hp[target]*state.maximum[i]:
			target = i
	if action == "strong_heal" and state.front >= 0 and hp[state.front] > 0 and hp[state.front] < state.maximum[state.front]:
		return state.front
	return target


static func describe(foe: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in ["immune","resist","weak"]:
		var kind: String = foe.get(key,"")
		if kind != "":
			parts.append({"immune":"Immun","resist":"Motstand","weak":"Svakhet"}[key]+" · "+TYPES[kind])
	return " · ".join(parts)


static func timers(table: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in table:
		parts.append("%s %d r." % [NAMES[key],table[key].turns])
	return " · ".join(parts)


static func _through_ward(state: Dictionary, damage: int) -> int:
	if not state.get("fortified",false) or damage < 2:
		return damage
	return maxi(1, damage - mini(5, ceili(state.sheets[0].level / 4.0)))


static func ward_hit(state: Dictionary, damage: int, outcome: Dictionary) -> int:
	var actual := _through_ward(state,damage)
	if actual < damage:
		outcome.ward_absorbed = damage-actual
	if outcome.has("dry_hit"):
		var dry := _through_ward(state,outcome.dry_hit)
		outcome.wet_bonus = mini(actual,state.remaining)-mini(dry,state.remaining)
		outcome.erase("dry_hit")
	return actual
