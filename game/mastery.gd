extends RefCounted

# Conditions are checked on the first qualifying hit in a fight. Each gift fires
# once, even when several attacks or a spell and a weapon share the same turn.
const TRIGGERS := {
	"hit":"Ved treff", "start":"Treff i første runde", "repeat":"Treff med andre angrep",
	"crit":"Kritisk treff", "wound":"Treff mot såret mål", "full":"Treff mot uskadd mål",
	"front":"Treff fra fronten", "flank":"Treff fra flanken", "rear":"Treff fra bakre rekke",
	"boss":"Treff i bosskamp", "mark":"Treff mot merket mål", "open":"Treff med åpning",
	"ward":"Treff med vern", "low":"Treff med høyst halv HP", "ally":"Treff når en alliert har høyst halv HP",
	"spell":"Treff med rune", "heavy":"Treff med Kraftslag", "late":"Treff fra runde to",
	"crowd":"Treff mot flere gjenværende fiender", "weak":"Treff mot svekket mål",
}
const EFFECTS := {
	"expose":"senk målets forsvar med 3 ut kampen", "mark":"merk målet for neste allierte",
	"open":"gi gruppa to åpninger", "ward":"vern fronten mot neste angrep",
	"guard":"gi fronten et absorberende skjold", "heal":"helbred den mest sårede",
	"chill":"svekk neste fiendeangrep", "bleed":"gi ekstra skade ved rundeslutt",
	"power":"øk skaden på treffet", "rally":"helbred hele gruppa", "refund":"forny egen reaksjon",
	"reprise":"gjør hovedteknikken klar til neste treff", "aegis":"gi alle levende et absorberende skjold",
	"cascade":"gi neste allierte dobbel pulsskade og to åpninger",
	"pulse":"gi neste allierte ekstra skade", "focus":"lad neste rom med en åpning",
}
const FORMATIONS := {"auto":"Vanlig plass", "vanguard":"Fremst", "flank":"Flanke", "rear":"Bakre rekke"}
const TRIALS := {"normal":"Vanlig", "duel":"Duell", "siege":"Beleiring", "vault":"Hvelvgang", "command":"Krigsråd","citadel":"Glødborgen","tempest":"Stormspire","crypt":"Gravklokke"}
const TRIAL_INFO := {
	"tempest":"Lynimmun leder. Bruk syre, frost i fase 2 og hellig i fase 3. Bryt konsentrasjon eller rens Våt før lynet.",
	"crypt":"Nekrotisk immunitet. Bruk hellig, frost i fase 2 og hellig i fase 3. Bryt konsentrasjon eller rens sykdom.",
	"citadel":"Støttefiender, elementer og tre bossfaser. Ekstra utstyr kan falle ved etappeseier. Bossen garanterer ett funn.",
	"command":"Én leder per kamp med 50 % mer grunnhelse. Fell lederen eller stans ordren med riktig mottiltak. Seier gir 10 ekstra gull per etappe.",
	"normal":"Vanlige fiender og belønninger.",
	"duel":"Raske fiender angriper før gruppa. Fra etappe fire angriper de to ganger. Seier gir 6 ekstra gull per etappe.",
	"siege":"Fiendene har +5 forsvar og opptil 5 skadevern. Bossen varsler et knusende angrep. Seier gir 12 ekstra gull per etappe.",
	"vault":"Skyggelytteren kan snike gruppa forbi. Dristig rute gir tre forsøk på hvelvskatten. En alarm styrker vaktene. Skatten gir 24 ekstra gull.",
}
# One entry per path. Unlocks at 3, 7, 11, 15 and 20. The two original fighter
# paths have their own decisions at 7 and 20 instead of automatic hit effects.
static var PATH_EVENTS := preload("res://game/frontier.gd").catalog({
	"chorus":["start open","rear pulse","open mark","crowd guard","boss rally"],
	"lullaby":["ally heal","ward guard","intercept","late heal","low rally"],
	"echoist":["open pulse","mark open","rear focus","weak mark","crit rally"],
	"solvent":["full chill","weak power","flank mark","crowd bleed","boss expose"],
	"tonic":["ally ward","rear heal","ward pulse","low rally","boss guard"],
	"distiller":["start mark","wound bleed","weak focus","mark chill","late power"],
	"duelist":["riposte","","intercept","carry",""],
	"breaker":["breach","","interrupt","passage",""],
	"ravager":["low power","heavy bleed","wound heal","low rally","crit refund"],
	"marshal":["start open","rear mark","intercept","ward pulse","open rally"],
	"sentinel":["intercept","front guard","ward chill","ally heal","low refund"],
	"runesword":["full mark","mark power","crit ward","boss bleed","weak pulse"],
	"listener":["start chill","flank open","wound mark","boss focus","open pulse"],
	"safecracker":["full expose","mark open","crit power","flank bleed","crowd focus"],
	"venomist":["hit bleed","wound chill","weak power","late mark","boss expose"],
	"wall":["intercept","front guard","ward open","low heal","boss refund"],
	"watch":["start ward","intercept","front chill","open mark","ward rally"],
	"mirror":["riposte","front mark","ward power","low ward","mark refund"],
	"surgeon":["ally heal","wound open","intercept","rear heal","ally rally"],
	"balm":["start guard","low heal","ally ward","late rally","boss focus"],
	"lifebinder":["hit heal","rear guard","ally open","ward mark","boss rally"],
	"ember":["spell bleed","wound power","weak mark","boss pulse","crit open"],
	"ward":["spell ward","rear guard","intercept","ward chill","boss rally"],
	"storm":["spell chill","weak expose","open power","flank mark","boss bleed"],
	"trails":["start mark","crowd chill","rear open","full focus","mark power"],
	"liaison":["full open","flank chill","ward heal","boss mark","open rally"],
	"falconer":["hit pulse","rear mark","mark bleed","crowd open","wound power"],
},"events")
const SPECIAL := {
	"riposte":"Motsvar ved bom mot deg. Koster en reaksjon.",
	"intercept":"Overta angrep mot en såret alliert. Koster en reaksjon.",
	"breach":"Bryt vern med en hel tur. Gir to åpninger og gjør målet sårbart.",
	"interrupt":"Ved brudd holdes én åpning av til å avbryte bossens angrep. Koster en reaksjon.",
	"carry":"Ta med opparbeidet presisjon til neste rom.",
	"passage":"På direkte rute kan du bruke etappens brudd til å åpne en snarvei.",
}
const MILESTONES := [3,7,11,15,20]
const BRANCHES := {
	"duelist_7":[["tempo","Presist tempo","Hvert treff mot samme mål bygger presisjon, opptil 3 ekstra skade."],
		["relay","Skiftende tempo","Ta med 3 presisjon til neste mål ved seier."]],
	"duelist_20":[["echo_counter","Dobbelt motsvar","Motsvar mot merket mål gir et ekstra treff."],
		["rescue","Redningsgrep","Den du beskytter får straks et ekstra treff."]],
	"breaker_7":[["fracture","Dyp sprekk","Brudd gir 6 mindre forsvar på målet i stedet for 3."],
		["sweep","Bredt brudd","Brudd gjør alle gjenværende fiender sårbare."]],
	"breaker_20":[["siege_call","Samlet storm","Brudd mot boss gir alle allierte et ekstra treff."],
		["aftershock","Etterskjelv","Etter brudd starter neste rom med en sårbar fiende."]],
}

# Alternative at 7, then one exclusive finisher for each route at 20.
# The original milestones remain the fallback for existing unplanned heroes.
static var FORKS := preload("res://game/frontier.gd").catalog({
	"ravager":["wound guard","heavy reprise","low aegis"],
	"marshal":["front ward","rear cascade","front aegis"],
	"sentinel":["mark power","ward aegis","mark reprise"],
	"runesword":["spell open","mark cascade","spell reprise"],
	"listener":["full expose","flank cascade","full reprise"],
	"safecracker":["rear guard","mark reprise","rear aegis"],
	"venomist":["flank bleed","weak cascade","wound reprise"],
	"wall":["low power","front aegis","low reprise"],
	"watch":["rear chill","ally aegis","rear cascade"],
	"mirror":["weak expose","front cascade","weak reprise"],
	"surgeon":["ally ward","wound reprise","ally aegis"],
	"balm":["rear mark","low aegis","mark cascade"],
	"lifebinder":["flank pulse","rear aegis","flank reprise"],
	"ember":["spell mark","wound reprise","spell cascade"],
	"ward":["open heal","rear aegis","open reprise"],
	"storm":["flank open","weak reprise","flank cascade"],
	"trails":["mark expose","crowd aegis","mark cascade"],
	"liaison":["rear focus","flank reprise","rear cascade"],
	"falconer":["full open","rear cascade","full reprise"],
	"chorus":["front guard","rear cascade","front aegis"],
	"lullaby":["ally pulse","ward aegis","ally reprise"],
	"echoist":["late focus","mark reprise","late cascade"],
	"solvent":["flank bleed","weak reprise","flank cascade"],
	"tonic":["low guard","rear reprise","low aegis"],
	"distiller":["open pulse","wound cascade","open reprise"],
},"fork")
const STYLE_NAMES := {
	"expose":"Sårbarhet","mark":"Måltegn","open":"Initiativ","ward":"Skjerming","guard":"Bastion",
	"heal":"Sårpleie","chill":"Svekkelse","bleed":"Etterskade","power":"Slagkraft","rally":"Samling",
	"refund":"Beredskap","pulse":"Medspill","focus":"Forsprang","intercept":"Beskytt alliert",
	"reprise":"Gjentakelse","aegis":"Felles skjold","cascade":"Kjedereaksjon",
}


static func description(code: String) -> String:
	if code.is_empty():
		return "Velg en spesialisering i nivåplanen."
	if SPECIAL.has(code):
		return SPECIAL[code]
	return TRIGGERS[code.get_slice(" ", 0)] + " · " + EFFECTS[code.get_slice(" ", 1)] + " · én gang per kamp"


static func progress(path: String, level: int) -> String:
	if not PATH_EVENTS.has(path) or not MILESTONES.has(level):
		return ""
	if FORKS.has(path) and level in [7,20]:
		return "Velg en spesialisering i nivåplanen. Grunneffekt · " + description(PATH_EVENTS[path][MILESTONES.find(level)])
	return description(PATH_EVENTS[path][MILESTONES.find(level)])


static func learn(sheet: Dictionary, path: String, level: int, choices: Dictionary, catalog: Dictionary) -> void:
	sheet.level = level
	sheet.path = path
	sheet.gifts = []
	sheet.powers = {}
	sheet.precision = 0
	sheet.barrier = 0
	sheet.breaches = 1
	if PATH_EVENTS.has(path):
		for i in range(MILESTONES.size()):
			if FORKS.has(path) and choices.has("style_%d" % MILESTONES[i]):
				continue
			if level >= MILESTONES[i]:
				grant(sheet, PATH_EVENTS[path][i], path + str(i))
	for id in choices.values():
		if not catalog.has(id):
			continue
		var feat: Dictionary = catalog[id]
		if feat.has("ability"):
			grant(sheet, feat.ability, id)
		if feat.kind == "style":
			sheet.powers[id] = true


static func grant(sheet: Dictionary, code: String, id: String) -> void:
	if SPECIAL.has(code):
		if sheet.powers.has(code):
			if code == "breach":
				sheet.breaches += 1
			else:
				sheet.powers.extra_reaction = true
		sheet.powers[code] = true
	elif not code.is_empty():
		sheet.gifts.append([id, code.get_slice(" ",0), code.get_slice(" ",1)])


static func formation(sheet: Dictionary) -> String:
	if sheet.position != "auto":
		return sheet.position
	return "vanguard" if sheet.role == "front" else "flank"


static func priority(sheet: Dictionary) -> int:
	if sheet.position == "auto":
		return 2 if sheet.role == "front" else 1
	return {"vanguard":3, "flank":0, "rear":-1}[sheet.position]


static func restore(hp: Array, maximum: Array, amount: int, group := false) -> void:
	var target := -1
	var missing := 0
	for i in range(hp.size()):
		var lost := int(maximum[i]) - maxi(0, hp[i])
		if group and lost > 0:
			hp[i] = maxi(0, hp[i]) + mini(lost, amount)
		elif lost > missing:
			missing = lost
			target = i
	if not group and target >= 0:
		hp[target] = maxi(0, hp[target]) + mini(missing, amount)


static func strike(sheet: Dictionary, state: Dictionary, actor: int, hp: Array, maximum: Array,
		damage: int, triggers: Array, outcome: Dictionary) -> int:
	if damage <= 0:
		return damage
	var amount: int = 2 + floori(sheet.level / 4.0)
	var front: int = state.front
	if state.get("singer", actor) != actor:
		damage += state.chorus
		outcome.chorus_from = state.singer
		state.erase("singer")
	if state.get("pulse_owner", actor) != actor:
		damage += state.pulse
		state.erase("pulse_owner")
		state.erase("pulse")
	if sheet.powers.has("tempo") or sheet.powers.has("relay"):
		damage += sheet.precision
		if sheet.powers.has("tempo"):
			sheet.precision = mini(3, sheet.precision + 1)
		else:
			sheet.precision = 0
	if sheet.gifts.is_empty():
		return damage
	triggers.append("hit")
	triggers.append("start" if state.round == 0 else "late")
	if state.boss:
		triggers.append("boss")
	if state.count > 1:
		triggers.append("crowd")
	if state.ward > 0:
		triggers.append("ward")
	if hp[actor] * 2 <= maximum[actor]:
		triggers.append("low")
	for i in range(hp.size()):
		if i != actor and hp[i] * 2 <= maximum[i]:
			triggers.append("ally")
			break
	triggers.append("front" if actor == front else formation(sheet))
	var effects := []
	for gift: Array in sheet.gifts:
		if not triggers.has(gift[1]) or sheet.used_gifts.has(gift[0]):
			continue
		sheet.used_gifts[gift[0]] = true
		effects.append(gift[0])
		match gift[2]:
			"reprise": state.used.erase(actor)
			"aegis":
				for i in range(hp.size()):
					if hp[i] > 0:
						state.sheets[i].barrier += amount
			"cascade":
				state.opening = maxi(state.opening,2)
				state.pulse_owner = actor
				state.pulse = maxi(state.get("pulse",0),amount * 2)
			"expose": state.exposed = maxi(3, state.exposed)
			"mark":
				state.marker = actor
				state.mark = maxi(state.get("mark",0), amount)
			"open": state.opening = maxi(state.opening, 2)
			"ward": state.ward = maxi(state.ward, 3)
			"guard": state.sheets[front].barrier += amount
			"heal": restore(hp, maximum, amount)
			"chill": state.chill = maxi(state.chill, 3)
			"bleed": state.bleed[actor] = state.bleed.get(actor, 0) + amount * 2
			"power": damage += amount
			"rally": restore(hp, maximum, maxi(1, floori(amount / 2.0)), true)
			"refund": state.reacted.erase(actor)
			"pulse":
				state.pulse_owner = actor
				state.pulse = maxi(state.get("pulse",0),amount)
			"focus": state.camp.opening = 1
	if not effects.is_empty():
		outcome.gifts = effects
	return damage
