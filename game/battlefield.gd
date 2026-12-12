extends RefCounted

# Enemy indices never move once a fight starts. Replays use those same indices.
const Tactics = preload("res://game/party_tactics.gd")
const FIELDS := ["remaining","mark","marker","exposed","bleed","chill","fortified"]
const ELITES := {"healer":"Blodlege","herald":"Ildherold","shell":"Isvakt"}
const Status = preload("res://game/afflictions.gd")
const ELEMENTS := Status.TYPES
const GUIDE := [
	"Blodlege helbreder den mest sårede fienden ved rundeslutt. Ildherold gir andre fiender +3 skade. Isvakt gir andre fiender +2 forsvar.",
	"Bind stanser en fiende i én runde, én gang per figur per kamp. Bosser er immune. Rens fjerner brannskade fra hele gruppa.",
	"Røde fiender tåler ild og er svake mot frost. Blå fiender tåler frost og er svake mot ild. Motstand halverer skade, svakhet gir 50 % mer.",
	"Bossen skifter element ved 65 og 30 % HP. Andre fase tenner gruppa. Siste fase gir bossen +4 på angrep.",
]


static func initialize(state: Dictionary) -> void:
	Status.init(state)
	state.targets = []
	state.count = state.foes.size()
	for enemy in state.foes:
		state.targets.append({"remaining":enemy.hp,"mark":0,"marker":-1,"exposed":0,
			"bleed":{},"chill":0,"fortified":state.fortified})
	state.bound = {}
	state.bind_used = {}
	state.phase = 1
	state.burning = false
	state.last_rule = {}
	state.turns = {}


static func life(state: Dictionary, i: int) -> int:
	return state.remaining if i == state.target else state.targets[i].remaining


static func switch_to(state: Dictionary, i: int) -> void:
	if state.target == i:
		return
	for field in FIELDS:
		state.targets[state.target][field] = state.get(field,0)
		state[field] = state.targets[i][field]
	state.target = i
	if state.get("breached",false):
		state.fortified = false
	if state.get("sweep",false):
		state.exposed = maxi(3,state.exposed)


static func active(state: Dictionary, role: String, exclude := -1) -> int:
	for i in range(state.foes.size()):
		if i != exclude and life(state,i) > 0 and not state.bound.has(i) and state.foes[i].get("elite","") == role:
			return i
	return -1


static func choose(state: Dictionary, mode: String, actor: int) -> int:
	var winner := -1
	var best := -INF
	for i in range(state.foes.size()):
		var hp := life(state,i)
		if hp <= 0:
			continue
		var foe: Dictionary = state.foes[i]
		var score := 0.0
		match mode:
			"wet": score = (10 if foe.get("status",{}).has("wet") else 0) - (20 if foe.get("immune") == "lightning" else 0)
			"weak": score = -hp
			"strong": score = hp
			"leader": score = int(foe.has("command"))
			"danger": score = int(Tactics.dangerous(foe))
			"support": score = 3 if foe.get("elite") == "healer" else (2 if foe.has("elite") else 0)
			"threat": score = foe.strike + foe.bonus + (10 if foe.has("command") and not state.order_event.has("order_stopped") else 0)
			"marked":
				var record: Dictionary = state if i == state.target else state.targets[i]
				score = record.get("mark",0) if record.get("marker",-1) != actor else 0
			"element":
				var kind: String = state.sheets[actor].get("element","")
				if kind.is_empty():
					for id in state.sheets[actor].get("spells",[]):
						if id not in state.get("spent_runes",{}).get(actor,[]) and Tactics.Options.SPELLS[id].kind == "attack":
							kind = element(state.sheets[actor],id)
							break
				score = Status.factor(foe,kind if kind != "" else "physical")
		if score > best:
			best = score
			winner = i
	return winner


static func assign(group: Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x671d
	var slot := rng.randi_range(0,group.size()-1)
	for i in range(group.size()):
		var mob: Dictionary = group[i]
		mob.resist = "ice" if (i + seed_value) % 2 else "fire"
		if i == slot and not mob.get("boss",false):
			mob.elite = ELITES.keys()[rng.randi_range(0,ELITES.size()-1)]


static func element(sheet: Dictionary, rune: String) -> String:
	if not sheet.get("element","").is_empty():
		return sheet.element
	if rune.is_empty():
		return "physical"
	var spell: Dictionary = Tactics.Options.SPELLS[rune]
	return spell.get("element","lightning" if rune == "arc_flash" else ("ice" if spell.get("school") == "winter" else "fire"))


# Record immunity before any single-use effects. Resistance and weakness
# apply later, once the complete damage bonus is known.
static func before_hit(foe: Dictionary, sheet: Dictionary, rune: String, damage: int, outcome: Dictionary) -> int:
	if damage > 0 and foe.has("immune"):
		var kind := element(sheet,rune)
		if Status.factor(foe,kind) == 0:
			return Status.hit(foe,kind,damage,outcome,0)
	return damage


static func adjust(state: Dictionary, actor: int, rune: String, damage: int, outcome: Dictionary) -> int:
	if damage <= 0 or not state.has("foes") or not state.has("sheets"):
		return damage
	var foe: Dictionary = state.foes[state.target]
	var focus: Dictionary = state.get("ailments",{}).get(actor,{}).get("focus",{})
	return Status.hit(foe,element(state.sheets[actor],rune),damage+int(focus.get("power",0)),outcome,state.remaining)


static func advance_phase(state: Dictionary, event: Dictionary) -> void:
	if state.get("trial") in Status.RITES and state.boss and state.target == 0 and state.remaining > 0:
		var champion: Dictionary = state.foes[state.target]
		while state.phase < 3 and state.remaining * 100 <= champion.hp * (70 if state.phase == 1 else 35):
			state.phase += 1
			champion.immune = "" if state.phase == 2 else Status.RITES[state.trial][3]
			champion.resist = "physical" if state.phase == 2 else ""
			champion.weak = "ice" if state.phase == 2 else "holy"
			event.phase = state.phase
			event.text += " · Fase %d · " % state.phase + Status.describe(champion)
	if state.get("trial") != "citadel" or not state.boss or state.remaining <= 0:
		return
	var boss: Dictionary = state.foes[state.target]
	while state.phase < 3 and state.remaining * 100 <= boss.hp * (65 if state.phase == 1 else 30):
		state.phase += 1
		boss.resist = "fire" if boss.resist == "ice" else "ice"
		state.burning = true
		event.phase = state.phase
		event.text += " · Fase %d · Brann · Motstand mot " % state.phase + ELEMENTS[boss.resist]


static func patient(mode: String, hp: Array, maximum: Array, front: int, actor: int, living := false) -> int:
	var index := -1
	if mode.begins_with("slot"):
		index = int(mode.right(1)) - 1
	elif mode == "front":
		index = front
	elif mode == "self":
		index = actor
	elif mode == "lowest":
		index = Tactics.lowest(hp,maximum,living)
	if index >= 0 and index < hp.size() and maximum[index] - maxi(0,hp[index]) >= 3:
		return index
	return -1
