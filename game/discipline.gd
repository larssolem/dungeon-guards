extends RefCounted

static var MOVES := preload("res://game/frontier.gd").catalog({
	"fighter":["Stormstøt","Gir ekstra skade og senker målets forsvar med 3."],
	"rogue":["Skyggefelle","Gir dobbel kraft som blødning ved rundeslutt. Senker forsvar med 2."],
	"warden":["Vaktrop","Trekk angrep til deg ut runden og få et dobbelt skjold."],
	"medic":["Livspuls","Reis og helbred den mest sårede. Rens brann og gift."],
	"runecaster":["Stjerneregn","Ekstra skade, to åpninger og 1 resonans."],
	"ranger":["Kall ulven","Ulven angriper ved slutten av hver runde resten av kampen."],
	"skald":["Slagkvad","Alle levende får skjold. Neste allierte som treffer får ekstra skade."],
	"alchemist":["Etsende tåke","Fjern vern, senk forsvar med 5 og svekk fienden."],
},"move")
const FOCUS := {"steady":"Stødig · 2 kraft ved etappestart","risk":"Vågal · +1 kraft ved kombinasjon og −1 forsvar","patient":"Tålmodig · +1 kraft fra andre runde"}
const BRANCHES := {"force":"Trykk · dobbel styrke","guard":"Ly · skjold til hele gruppa","echo":"Ekko · én kraft tilbake"}
const CHAINS := {"":"Ingen kjede","volley":"Samlet angrep","shelter":"Skjoldmur","rhythm":"Felles rytme"}
const POSTURES := {"":"Alle faser","guard":"Krise","strike":"Offensiv","save":"Innsparing"}



static func configure(sheet: Dictionary, member: Dictionary, build: String) -> void:
	sheet.discipline = build
	sheet.charge = 0
	sheet.gain_mode = member.get("gain_mode","steady")
	sheet.branch = member.get("branch","force")
	if sheet.level >= 5:
		sheet.charge = 2 if sheet.gain_mode == "steady" else 1
		if sheet.gain_mode == "risk":
			sheet.armor -= 1
		if sheet.powers.has("spark"):
			sheet.charge += 1
		if sheet.powers.has("battle_ready"):
			sheet.charge += 1


static func init_fight(state: Dictionary) -> void:
	state.friend_roles = {}
	state.owners = {}
	state.summons = {}
	state.called = {}
	state.refunded = {}
	state.chain = []
	state.previous_actor = -1
	state.previous_move = ""
	state.companions = {}
	state.taunt = -1
	state.posture = "save"
	for i in range(state.sheets.size()):
		var sheet: Dictionary = state.sheets[i]
		if sheet.powers.has("cub"):
			state.companions[i] = 2 + floori(sheet.level / 5.0)


static func posture(state: Dictionary, hp: Array) -> String:
	var total := 0
	var left := 0
	for i in range(hp.size()):
		total += state.maximum[i]
		left += maxi(0,hp[i])
	if left * 100 <= total * state.camp.get("crisis",45) or state.burning or state.get("poison",0) > 0:
		return "guard"
	if state.boss or state.warning or state.foes[state.target].has("elite") or state.foes[state.target].has("command"):
		return "strike"
	return "save"


static func gain(state: Dictionary, actor: int, event: Dictionary, hp: Array) -> void:
	var sheet: Dictionary = state.sheets[actor]
	if sheet.level < 5:
		return
	var hit: bool = event.get("cue") == "hero_attack" and event.get("damage",0) > 0
	var success: bool = hit or event.get("healing",0) > 0 or event.has("supply") or event.has("ward") or event.has("breach")
	if not success or state.charged_turn.has(actor):
		return
	state.charged_turn[actor] = true
	var amount := 1
	if sheet.gain_mode == "patient" and state.round > 0:
		amount += 1
	if sheet.gain_mode == "risk" and event.has("combo"):
		amount += 1
	sheet.charge = mini(4,sheet.charge+amount)
	event.charge = sheet.charge
	if state.camp.get("chain","") == "" or state.chain.has(actor) or state.chain.size() >= 3:
		return
	state.chain.append(actor)
	if state.chain.size() != 3:
		return
	var power := 3 + floori(sheet.level/3.0)
	for source in state.chain:
		if state.sheets[source].powers.has("conductor"):
			power += 4
			if state.camp.chain in ["volley","shelter"]:
				var leaders: Array = event.get("conductors",[])
				leaders.append(source)
				event.conductors = leaders
	match state.camp.chain:
		"volley":
			state.pulse_owner = actor
			state.pulse = maxi(state.get("pulse",0),power * 2)
			state.opening = maxi(state.opening,1)
		"shelter":
			for i in range(hp.size()):
				if hp[i] > 0:
					state.sheets[i].barrier += power
		"rhythm":
			for i in state.chain:
				state.sheets[i].charge = mini(4,state.sheets[i].charge+1)
			state.opening = maxi(state.opening,2)
	event.chain = state.camp.chain
	event.text += " · " + CHAINS[event.chain]


static func summon(state: Dictionary, actor: int, key: String, role: String, power: int) -> void:
	var slot: Variant = actor
	state.owners = state.get("owners",{})
	if state.companions.has(actor) and state.get("summons",{}).get(actor,"ranger") != key:
		slot = "%d:%s" % [actor,key]
	state.owners[slot] = actor
	state.summons = state.get("summons",{})
	state.summons[slot] = key
	state.friend_roles[slot] = role
	state.companions[slot] = power + (state.companions.get(slot,0) if key == "ranger" else 0)


static func ready(state: Dictionary, actor: int, move: String) -> bool:
	var sheet: Dictionary = state.sheets[actor]
	if sheet.level < 5 or sheet.charge < 2:
		return false
	var key: String = sheet.discipline
	if move == "hybrid":
		if sheet.invested < 2 or sheet.secondary == "":
			return false
		key = sheet.secondary
	return key not in ["ranger","inventor","medium","necromancer"] or not state.get("called",{}).has([actor,key])


static func release(state: Dictionary, actor: int, move: String, hp: Array) -> Dictionary:
	var sheet: Dictionary = state.sheets[actor]
	var key: String = sheet.secondary if move == "hybrid" else sheet.discipline
	var power := 3 + floori(sheet.level / 2.0)
	sheet.charge -= 2
	if sheet.powers.has("refund") and not state.refunded.has(actor):
		state.refunded[actor] = true
		sheet.charge += 1
	if sheet.level >= 12:
		match sheet.branch:
			"force": power *= 2
			"guard":
				for i in range(hp.size()):
					if hp[i] > 0:
						state.sheets[i].barrier += power
			"echo": sheet.charge += 1
	if move == "hybrid":
		state.opening = maxi(state.opening,1)
	var result := {"discipline":key,"actor":actor,"move":move,"charge_spent":2,"power":power,"damage":0}
	var status = preload("res://game/afflictions.gd")
	if state.has("foes"):
		var target: Dictionary = state.foes[state.target].status
		if sheet.powers.has("raincall"):
			status.put(target,"wet",actor)
		if sheet.powers.has("unravel"):
			status.put(target,"fracture",actor)
	if sheet.powers.has("mirror"):
		state.get("reacted",{}).erase(actor)
	if sheet.powers.has("clearsong"):
		for i in range(hp.size()):
			if hp[i] > 0:
				status.cleanse(state.ailments[i])
		state.burning = false
		state.poison = 0
	match key:
		"barbarian":
			var rage: int = sheet.get("rage",0)
			result.damage = power+rage
			result.rage_spent = rage
			if sheet.path == "barbarian1" and rage > 0:
				status.put(state.foes[state.target].status,"bleeding",actor,2,ceili(rage/2.0))
			if sheet.path == "barbarian2":
				for i in range(hp.size()):
					if hp[i] > 0:
						state.sheets[i].barrier += rage
			sheet.rage = 0
			state.exposed = maxi(4,state.exposed)
		"druid":
			if state.has("foes"):
				preload("res://game/afflictions.gd").put(state.foes[state.target].status,"wet",actor)
			summon(state,actor,key,"bear",power if sheet.path == "druid2" else ceili(power/2.0))
			if sheet.path == "druid1":
				for i in range(state.foes.size()):
					if (state.remaining if state.target == i else state.targets[i].remaining) > 0:
						status.put(state.foes[i].status,"wet",actor,3)
		"paladin":
			result.damage = power
			result.kind = "holy"
			var patient := 0
			for i in range(hp.size()):
				if hp[i] > 0 and (hp[patient] <= 0 or hp[i]*state.maximum[patient] < hp[patient]*state.maximum[i]):
					patient = i
			state.sheets[patient].barrier += power
			result.sun_guard = patient
		"monk":
			result.damage = power
			state.get("reacted",{}).erase(actor)
			state.opening = maxi(1,state.opening)
		"inquisitor":
			state.incantation = ""
			if state.has("foes"):
				preload("res://game/afflictions.gd").put(state.foes[state.target].status,"fracture",actor)
			result.damage = power
			result.kind = "holy"
		"sorcerer":
			result.damage = power
			result.kind = "lightning"
		"medium","inventor","necromancer":
			summon(state,actor,key,{"medium":"spirit","inventor":"turret","necromancer":"shade"}[key],power)
			state.called = state.get("called",{})
			state.called[[actor,key]] = true
			if key == "medium":
				state.burning = false
				state.poison = 0
				for table in state.get("ailments",{}).values():
					preload("res://game/afflictions.gd").cleanse(table)
			elif key == "necromancer":
				result.damage = power
				result.kind = "death"
		"fighter":
			result.damage = power
			state.exposed = maxi(3,state.exposed)
		"rogue":
			state.bleed[actor] = state.bleed.get(actor,0)+2*power
			state.exposed = maxi(2,state.exposed)
		"warden":
			state.taunt = actor
			sheet.barrier += 2*power
		"medic":
			var target := 0
			for i in range(1,hp.size()):
				if maxi(0,hp[i])*state.maximum[target] < maxi(0,hp[target])*state.maximum[i]:
					target = i
			result.target = target
			result.healing = mini(power*2,state.maximum[target]-maxi(0,hp[target]))
			if hp[target] <= 0:
				status.cleanse(state.get("ailments",{}).get(target,{}))
			for table in state.get("ailments",{}).values():
				table.erase("burn")
				table.erase("toxic")
			hp[target] = maxi(0,hp[target])+result.healing
			state.burning = false
			state.poison = 0
		"runecaster":
			result.damage = power
			state.opening = maxi(state.opening,2)
		"ranger":
			summon(state,actor,key,"wolf",power)
			if not state.has("called"):
				state.called = {}
			state.called[[actor,key]] = true
		"skald":
			state.singer = actor
			state.chorus = power
			for i in range(hp.size()):
				if hp[i] > 0:
					state.sheets[i].barrier += power
		"alchemist":
			state.fortified = false
			state.breached = true
			state.exposed = maxi(state.exposed,5)
			state.chill = maxi(state.chill,4)
	return result
