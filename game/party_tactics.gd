extends RefCounted

const Status = preload("res://game/afflictions.gd")
const Discipline = preload("res://game/discipline.gd")
const Options = preload("res://game/build_options.gd")

# Each choice is per adventurer. Omitted choices preserve the original combat rules.
const ROLES := {
	"front": {"title":"Frontkjemper", "effect":"Tar fronten før andre. +1 forsvar, −1 til egne angrep.", "mods":{"armor":1,"strike":-1,"spell_attack":-1}},
	"striker": {"title":"Angriper", "effect":"+1 til våpen- og runeangrep, −2 forsvar.", "mods":{"strike":1,"spell_attack":1,"armor":-2}},
	"guide": {"title":"Veiviser", "effect":"+2 Oppmerksomhet. Vellykket speiding senker vanskeligheten med 1 ekstra.", "mods":{"perception":2,"scout_edge":1}},
	"aid": {"title":"Sanitet", "effect":"Kan behandle sårede i kamp. +1 Medisin og +2 HP ved behandling.", "mods":{"field_heal":2,"medicine":1,"heal":2}},
}
const MOVES := {
	"heavy": {"title":"Kraftslag", "effect":"Ett våpenangrep med en ekstra skadeterning i stedet for to angrep."},
	"open": {"title":"Skap åpning", "effect":"Etter første angrep får gruppa +2 på de neste to angrepskastene. Erstatter angrep nummer to."},
	"cover": {"title":"Dekk fronten", "effect":"Bruker andre angrep til å gi fronten +2 forsvar mot neste angrep. Bare det sterkeste vernet teller."},
}
const PRIORITIES := {
	"attack": {"title":"Angrep først", "effect":"Bruk angrepsruner før heling og vern."},
	"ward": {"title":"Vern først", "effect":"Beskytt fronten før heling og angrep."},
}
const SIGILS := {
	"ember": {"title":"Glødsegl", "effect":"+1 til våpen- og runeangrep.", "mods":{"strike":1,"spell_attack":1}},
	"basalt": {"title":"Basaltsegl", "effect":"Reduserer innkommende kampskade med 2.", "mods":{"guard":2}},
	"echo": {"title":"Ekkosegl", "effect":"−2 straff ved gjentatte angrep.", "mods":{"follow_up":2}},
	"moss": {"title":"Mosesegl", "effect":"+2 Sniking og Akrobatikk.", "mods":{"stealth":2,"acrobatics":2}},
	"thorn": {"title":"Tornsegl", "effect":"+2 Oppmerksomhet og Overlevelse.", "mods":{"perception":2,"survival":2}},
	"spring": {"title":"Kildesegl", "effect":"+3 HP og ett ekstra forsøk ved kampbehandling.", "mods":{"heal":3,"treatments":1}},
	"silver": {"title":"Sølvsegl", "effect":"+2 Fingerferdighet og ett ekstra steg ved dirking.", "mods":{"thievery":2,"lock_progress":1}},
	"oath": {"title":"Edssegl", "effect":"+1 forsvar og +2 Vilje.", "mods":{"armor":1,"will":2}},
	"sun": {"title":"Solsegl", "effect":"+3 runeskade og +1 vern fra runer.", "mods":{"spell_damage":3,"ward":1}},
}
const CHOICES := {"role":ROLES, "move":MOVES, "priority":PRIORITIES, "sigil_a":SIGILS, "sigil_b":SIGILS}


static func valid(key: String, value: String, draft: Dictionary) -> bool:
	if not CHOICES[key].has(value):
		return false
	if key == "priority":
		return draft.build in preload("res://game/frontier.gd").CASTERS
	if key in ["sigil_a", "sigil_b"]:
		return value != draft.get("sigil_b" if key == "sigil_a" else "sigil_a")
	return true


const TIMING := {"hit":"Første treff","mark":"Ved merke fra alliert","weak":"Mot svekket mål","late":"Fra andre runde","ally":"Alliert under halv HP","open":"Med åpning"}
const REACTIONS := {"riposte":"Motsvar","intercept":"Beskytt alliert","interrupt":"Avbryt varslet angrep","hold":"Spar reaksjon"}
const MEMBERS := ["slot1","slot2","slot3","slot4"]
const TARGETS := {"":"Følg gruppa","weak":"Lavest HP nå","strong":"Høyest HP nå","leader":"Leder først",
	"danger":"Farlige evner først","support":"Støttefiender først","marked":"Alliertes merker","threat":"Størst trussel","element":"Elementsvakhet","wet":"Våte mål først"}
const PATIENTS := {"":"Automatisk","lowest":"Lavest HP i prosent","front":"Fronten","self":"Meg selv",
	"slot1":"Figur 1","slot2":"Figur 2","slot3":"Figur 3","slot4":"Figur 4"}
const BUDGETS := {"":"Ubegrenset","fight":"Per kamp","floor":"Per etappe","attempt":"Per forsøk"}
const REACTION_TESTS := ["poison","threatened","burning","bound","phase","support","slot1","slot2","slot3","slot4","always","self","front","ally","team","warning","first","exposed","opening","marked","leader","danger","chilled","broken","round","banner","drain"]
const JOINS := {"":"Ett vilkår", "and":"Og", "or":"Eller"}
const Orders = preload("res://game/orders.gd")
static var CONDITIONS := Orders.conditions({
	"wet":"Målet er vått","casting":"Fienden konsentrerer seg","down":"Falne ≥","hurt":"Levende under 60 % ≥","infected":"Forgiftede ≥",
	"low_power":"Egen kraft under %","weak_holy":"Svak mot hellig","controlled":"Målet har kontrollvern","focus":"Egen konsentrasjon",
	"charge":"Egen kraft ≥","links":"Ledd i kjeden ≥","after":"Etter figur nr.","after_skill":"Etter klasseevne",
	"poison":"Gruppa er forgiftet","threatened":"Fienden sikter på figur nr.",
	"slot1":"Figur 1 HP ≤","slot2":"Figur 2 HP ≤","slot3":"Figur 3 HP ≤","slot4":"Figur 4 HP ≤",
	"previous":"Forrige kampregel nr.","cycle":"Tur i tretaktsrotasjon","exact":"På kamprunde",
	"burning":"Gruppa brenner","bound":"Målet er bundet","phase":"Fra bossfase","support":"Målet er støttefiende",
	"banner":"Fanebærer gir ordre", "drain":"Sjeletyv gir ordre",
	"leader":"Målet er leder", "danger":"Farlig mål", "chilled":"Fienden er svekket",
	"broken":"Senket forsvar", "round":"Fra kamprunde",
	"supply":"Vers eller brygg ≥",
	"resonance":"Resonans ≥", "charging":"Resonans under",
	"warning":"Varslet fare", "shield":"Fienden har vern",
	"always":"Alltid", "ally":"Laveste HP ≤", "front":"Frontens HP ≤", "team":"Gruppas HP ≤",
	"stage":"Fra etappe", "self":"Egen HP ≤", "foe":"Fiendens HP ≤", "first":"Første kamprunde",
	"crowd":"Flere fiender", "exposed":"Uten vern", "opening":"Åpning aktiv", "marked":"Målet er merket",
})
const SCOPES := {"any":"Alle kamper", "boss":"Bosskamp", "normal":"Vanlig kamp"}
const ROUTE_SCOPES := {"any":"Alle etapper", "boss":"Bossetappe", "normal":"Vanlig etappe"}
const ROUTES := {"careful":"Forsiktig", "bold":"Dristig", "direct":"Direkte uten omvei"}
const FOCUS := {"default":"Vanlig rekkefølge", "weak":"Minst HP først", "strong":"Mest HP først", "leader":"Leder først", "danger":"Farlige evner først"}
const CLASS_EFFECTS := {
	"march":"Gir +2 på de neste to angrepene. Neste allierte som treffer får ekstra skade lik kraften.",
	"rest_song":"Alle sårede får HP lik kraften, opptil maksimal helse.",
	"acid":"Senker målets forsvar med 3 ut kampen. Ved rundeslutt tar målet skade lik kraften hvis det fortsatt lever.",
	"elixir":"Helbreder én figur med opptil dobbel kraft. Kan få en fallen alliert på beina.",
}
const CLASS_ACTIONS := {"skald":["march","rest_song"],"alchemist":["acid","elixir"]}
const ACTIONS := {
	"release":"Klasseevne","hybrid":"Hybridteknikk","taunt":"Utfordre",
	"bind":"Bind", "cleanse":"Rens",
	"march":"Marsj", "rest_song":"Hvilekvad", "acid":"Syrebrygg", "elixir":"Eliksir",
	"channel":"Bygg resonans",
	"breach":"Bryt vern",
	"double":"Dobbeltangrep", "heavy":"Kraftslag", "open":"Skap åpning", "cover":"Dekk fronten",
	"treat":"Behandle", "heal":"Helerune", "ward":"Vernrune", "attack":"Angrepsrune",
}
const ROUTE_CONDITIONS := ["slot1","slot2","slot3","slot4","always","ally","front","team","stage"]
const PERCENT := ["low_power","front_below","slot1","slot2","slot3","slot4","ally","front","team","self","foe"]


# Inserting a priority rule must keep references to earlier numbers intact.
static func prepend_rule(rules: Array, rule: Dictionary) -> void:
	for existing in rules:
		_shift(existing)
	rules.push_front(rule)


static func _shift(node: Dictionary) -> void:
	for suffix in ["","2"]:
		if node.get("when"+suffix) == "previous":
			node["limit"+suffix] += 1
	for child in node.get("groups",[]):
		_shift(child)


static func clean_rules(value: Variant, route := false, reaction := false) -> Array:
	var rules := []
	if not value is Array:
		return rules
	for rule in value:
		if not rule is Dictionary or not SCOPES.has(rule.get("scope")) or not CONDITIONS.has(rule.get("when")):
			continue
		if route:
			if not ROUTES.has(rule.get("action")) or rule.when not in ROUTE_CONDITIONS:
				continue
		elif reaction:
			if not REACTIONS.has(rule.get("action")) or rule.when not in REACTION_TESTS:
				continue
		elif not (str(rule.get("action")).begins_with("ascend_") and preload("res://game/prestige.gd").CLASSES.has(rule.action.trim_prefix("ascend_"))) and not Status.ORDERS.has(rule.get("action")) and not ACTIONS.has(rule.get("action")) and not Options.SPELLS.has(rule.get("action")):
			continue
		var clean := {"scope":rule.scope,"action":rule.action}
		var valid := ROUTE_CONDITIONS if route else (REACTION_TESTS if reaction else CONDITIONS.keys())
		var parts := _group(rule,valid)
		if parts.is_empty():
			continue
		clean.merge(parts,true)
		if not route and not reaction:
			if rule.has("posture"):
				if not Discipline.POSTURES.has(rule.posture):
					continue
				if rule.posture != "":
					clean.posture = rule.posture
			if rule.has("budget"):
				if rule.get("budget") not in ["fight","floor","attempt"] or not rule.get("uses") is int:
					continue
				clean.budget = rule.budget
				clean.uses = clampi(rule.uses,1,99)
			if rule.has("patient"):
				if not PATIENTS.has(rule.patient):
					continue
				clean.patient = rule.patient
		rules.append(clean)
	return rules


static func _group(rule: Dictionary, valid: Array) -> Dictionary:
	var clean := {}
	for suffix in ["","2"]:
		if suffix == "2":
			if not rule.has("join") and not rule.has("when2") and not rule.has("limit2") and not rule.has("negate2"):
				break
			if rule.get("join") not in ["and","or"]:
				return {}
			clean.join = rule.join
		var id: Variant = rule.get("when"+suffix)
		var threshold: Variant = rule.get("limit"+suffix)
		if id not in valid or not threshold is int or not rule.get("negate"+suffix,false) is bool:
			return {}
		clean["when"+suffix] = id
		clean["limit"+suffix] = clampi(threshold,1,limit_for(id))
		if rule.get("negate"+suffix,false):
			clean["negate"+suffix] = true
	var groups: Variant = rule.get("groups",[])
	if not groups is Array:
		return {}
	for group in groups:
		if not group is Dictionary or group.get("link") not in ["and","or"]:
			return {}
		var child := _group(group,valid)
		if child.is_empty():
			return {}
		child.link = group.link
		if not clean.has("groups"):
			clean.groups = []
		clean.groups.append(child)
	return clean


static func limit_for(condition: String) -> int:
	if condition in ["acted","down","hurt","infected","charge","after","threatened"]:
		return 4
	if condition in ["cycle","phase","links"]:
		return 3
	if condition in ["round","exact"]:
		return 6
	if condition == "supply":
		return 4
	if condition in ["resonance","charging"]:
		return Options.Resonance.CAP
	return 8 if condition == "stage" else 100


const CURSES := {
	"haste":["Tidspress",1,"Én runde mindre i hver kamp."],
	"hunt":["Blodjakt",2,"Uten vern angripes den levende figuren med lavest HP i prosent."],
	"decay":["Tæring",3,"Alle mister 10 % av maks HP ved rundeslutt hvis målet verken er svekket eller har senket forsvar. Skjold absorberer skade."],
}


static func curses(value: Variant) -> Array:
	var selected := []
	if value is Array:
		for key in CURSES:
			if value.has(key):
				selected.append(key)
	return selected


static func danger(selected: Array) -> int:
	var amount := 0
	for id in selected:
		amount += int(CURSES[id][1])
	return amount


static func pressure(risk: int, trial: String) -> int:
	return risk if trial == "normal" else floori(risk / 3.0)


static func curse_gold(risk: int, trial: String, boss: bool) -> int:
	var reward := risk * (1 if trial == "normal" else 2)
	return reward * (7 if boss else 1)


static func danger_label(selected: Array) -> String:
	return "" if selected.is_empty() else " · Fare %d" % danger(selected)


static func strategy(value: Dictionary) -> Dictionary:
	var plan := {"curses":curses(value.get("curses")), "trial":value.trial if Options.Mastery.TRIALS.has(value.get("trial")) else "normal",
		"tactic":"bold" if value.get("tactic") == "bold" else "careful",
		"routes":clean_rules(value.get("routes"), true),
		"focus":value.focus if FOCUS.has(value.get("focus")) else "default",
		"retreat":clampi(value.retreat, 0, 99) if value.get("retreat") is int else 0}


	for field in ["shrine","trap"]:
		if value.get(field) is int and value[field] > 0:
			plan[field] = mini(value[field],100)
	if Discipline.CHAINS.has(value.get("chain")) and value.chain != "":
		plan.chain = value.chain
	for key in ["crisis","spending","depth"]:
		var maximum: int = {"crisis":99,"spending":20,"depth":12}[key]
		if value.get(key) is int and value[key] > 0:
			plan[key] = mini(maximum,value[key])
	return plan


static func lowest(hp: Array, maximum: Array, living := false) -> int:
	var index := -1
	for i in range(hp.size()):
		if living and hp[i] <= 0:
			continue
		if index < 0 or maxi(0, hp[i]) * maximum[index] < maxi(0, hp[index]) * maximum[i]:
			index = i
	return index


static func matches(rule: Dictionary, boss: bool, stage: int, hp: Array, maximum: Array,
		front: int, context := {}) -> bool:
	return matched_condition(rule,boss,stage,hp,maximum,front,context) != ""


# Return the first satisfied patient selector, so an OR never heals a failed branch.
static func matched_condition(rule: Dictionary, boss: bool, stage: int, hp: Array, maximum: Array,
		front: int, context := {}) -> String:
	if rule.scope != "any" and (rule.scope == "boss") != boss:
		return ""
	# Left associative between groups, each pair is evaluated inside parentheses.
	return _expression(rule,stage,hp,maximum,front,context)


static func _expression(rule: Dictionary,stage: int,hp: Array,maximum: Array,front: int,context: Dictionary) -> String:
	var result := _pair(rule,stage,hp,maximum,front,context)
	for pair in rule.get("groups",[]):
		var other := _expression(pair,stage,hp,maximum,front,context)
		result = _combine(result,other,pair.link)
	return result


static func _combine(a: String, b: String, op: String) -> String:
	if op == "and" and (a.is_empty() or b.is_empty()):
		return ""
	if a.is_empty() or (not b.is_empty() and a not in ["self","ally","front","front_below"] and a not in MEMBERS):
		return b
	return a


static func _pair(group: Dictionary, stage: int, hp: Array, maximum: Array, front: int, context: Dictionary) -> String:
	var result := ""
	for suffix in ["","2"]:
		if suffix == "2" and not group.has("join"):
			break
		var id: String = group["when"+suffix]
		var positive := _test(id,group["limit"+suffix],stage,hp,maximum,front,context)
		if context.has("trace"):
			context.trace.append(CONDITIONS[id]+" "+Orders.actual(id,group["limit"+suffix],context,hp,maximum)+(" ✓" if positive != group.get("negate"+suffix,false) else " ×"))
		var matched := id if positive else ""
		if group.get("negate"+suffix,false):
			matched = "" if positive else "always"
		result = matched if suffix.is_empty() else _combine(result,matched,group.join)
	return result


static func dangerous(enemy: Dictionary) -> bool:
	return enemy.get("trait","") in ["disrupt","curse","pierce","finish"]


static func _test(condition: String, limit: int, stage: int, hp: Array, maximum: Array,
		front: int, context: Dictionary) -> bool:
	if condition.begins_with("timer_"):
		return Orders.read(condition,context,limit) >= limit
	if condition != "weak_holy" and condition.get_slice("_",0) in ["type","immune","resist","weak","intent","acted","drench"]:
		return Orders.read(condition,context,limit) == 1
	if condition in MEMBERS:
		var index := MEMBERS.find(condition)
		return index < hp.size() and hp[index] * 100 <= maximum[index] * limit
	match condition:
		"front_below": return front >= 0 and hp[front] > 0 and hp[front]*100 < maximum[front]*limit
		"down": return hp.filter(func(n): return n <= 0).size() >= limit
		"hurt","infected": return Orders.count(condition,context,hp,maximum) >= limit
		"low_power": return context.combat.sheets[context.actor].charge * 25 < limit
		"wet": return context.combat.foes[context.combat.target].status.has("wet")
		"controlled": return context.combat.foes[context.combat.target].status.has("resolve")
		"focus": return context.combat.ailments[context.actor].has("focus")
		"casting": return context.combat.incantation != ""
		"weak_holy": return Status.factor(context.combat.foes[context.combat.target],"holy") > 1
		"charge": return context.combat.sheets[context.actor].charge >= limit
		"links": return context.combat.chain.size() >= limit
		"after": return context.combat.previous_actor == limit-1
		"after_skill": return context.combat.previous_move in ["release","hybrid"]
		"poison": return context.combat.get("poison",0) > 0
		"threatened": return context.combat.get("incoming",-1) == limit-1
		"previous": return context.combat.last_rule.get(context.actor,0) == limit
		"cycle": return (context.combat.turns.get(context.actor,0) % 3) + 1 == limit
		"exact": return context.round + 1 == limit
		"burning": return context.combat.get("burning",false)
		"phase": return context.combat.boss and context.combat.get("phase",1) >= limit
		"support": return context.combat.foes[context.combat.target].has("elite")
		"bound": return context.combat.bound.has(context.combat.target)
		"round": return context.round + 1 >= limit
		"chilled": return context.combat.get("chill",0) > 0
		"broken": return context.combat.get("exposed",0) > 0
		"banner","drain":
			var order: Dictionary = context.combat.get("order_event",{})
			return order.get("command","") == condition and not order.has("order_stopped")
		"leader","danger":
			var enemy: Dictionary = context.combat.foes[context.combat.target]
			return enemy.has("command") if condition == "leader" else dangerous(enemy)
		"always": return true
		"supply": return context.get("supply",0) >= limit
		"stage": return stage >= limit
		"team":
			var total := 0
			var remaining := 0
			for i in range(hp.size()):
				total += int(maximum[i])
				remaining += maxi(0, hp[i])
			return remaining * 100 <= total * limit
		"ally","front","self":
			var i: int = lowest(hp, maximum) if condition == "ally" else (front if condition == "front" else context.actor)
			return i >= 0 and hp[i] * 100 <= maximum[i] * limit
		"foe": return context.hp * 100 <= context.max_hp * limit
		"resonance": return Options.Resonance.available(context.combat) >= limit
		"charging": return Options.Resonance.available(context.combat) < limit
		"warning": return context.combat.get("warning", false)
		"shield": return context.combat.get("fortified", false)
		"first": return context.round == 0
		"crowd": return context.count > 1
		"exposed": return context.combat.ward == 0
		"opening": return context.combat.opening > 0 or context.combat.get("reserved",false) and not context.has("hp")
		"marked": return context.combat.get("mark", 0) > 0
	return false
