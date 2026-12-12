extends RefCounted

const EXTRA := {
	"blood":["Blodmagiker","Blood Mage","Ofre 15 % HP for nekrotisk skade. Minst 35 % HP igjen.","Spend 15% HP for necrotic damage. Keep at least 35% HP.","low heal","wound power","boss rally"],
	"dragon":["Drageridder","Dragon Knight","Kall inn en drage med ildangrep.","Call a dragon that deals fire damage.","front guard","full mark","crit cascade"],
	"binder":["Runemester","Rune Master","Flett to forberedte runer. Den første avgjør elementet. Den andre gir vern, egenheling eller ekstra skade.","Weave two prepared runes. The first sets the element. The second grants ward, self-healing or extra damage.","spell focus","spell open","spell reprise"],
	"deathknight":["Dødsridder","Death Knight","Tapp liv og reis en skygge.","Drain life and raise a shade.","wound heal","front chill","low aegis"],
	"time":["Tidsvever","Time Weaver","La siste levende allierte handle først neste runde med økt presisjon. Forny reaksjoner.","Move the last living ally to first next round with extra accuracy. Renew reactions.","late open","ward refund","late cascade"],
	"herald":["Solbud","Sun Herald","Hellig skade og gruppeheling.","Holy damage and party healing.","full open","front heal","boss rally"],
	"stormlord":["Stormherre","Storm Lord","Lyn som utnytter våte mål.","Lightning exploits wet targets.","start mark","mark power","crit cascade"],
	"venomist":["Giftmester","Venom Master","Forgift og svekk motstand.","Poison and suppress resistance.","start chill","wound bleed","late reprise"],
	"iceheart":["Ishjerte","Iceheart","Frostskade og svekket angrep.","Frost damage and weakened attacks.","ward guard","full chill","low aegis"],
	"oracle":["Orakel","Oracle","Avbryt magi og gi gruppa vern.","Interrupt magic and ward the party.","start open","ally guard","boss aegis"],
	"pilgrim":["Pilegrim","Pilgrim","Rens alle og reis en fallen.","Cleanse all and revive a fallen ally.","low heal","ally ward","late rally"],
	"sentinelstar":["Stjernevakt","Star Sentinel","Ta fronten og få et stort skjold.","Taunt and gain a large shield.","front open","ward guard","wound reprise"],
	"glass":["Glassmaker","Glassmaker","Syreangrep som etser hele vernet.","Acid attack that dissolves all protection.","full expose","mark open","late cascade"],
}
const LEGACY := {"oathkeeper":"sentinelstar","harrier":"glass","astronomer":"stormlord","wellspring":"pilgrim","pathmaker":"oracle","caller":"dragon","marshal":"herald"}
const Status = preload("res://game/afflictions.gd")


static func expand(original: Dictionary) -> Dictionary:
	for id in EXTRA:
		var data: Array = EXTRA[id]
		original[id] = {"title":data[0],"levels":[{"effect":data[2],"power":"active_"+id},{"ability":data[4]},
			{"effect":"+1 angrep","mods":{"strike":1}},{"ability":data[5]},{"ability":data[6]}]}
	return original


static func ready(state: Dictionary, actor: int, id: String, hp: Array) -> bool:
	var sheet: Dictionary = state.sheets[actor]
	if not sheet.prestige.has(id) or sheet.used_gifts.has("ascend_"+id) or state.ailments[actor].has("silence"):
		return false
	match LEGACY.get(id,id):
		"blood": return (hp[actor]-ceili(state.maximum[actor]*0.15))*100 >= 35*state.maximum[actor]
		"binder": return sheet.spells.size() >= 2
		"time": return hp.filter(func(n): return n > 0).size() > 1
	return true


static func cast(state: Dictionary, actor: int, id: String, hp: Array, spells: Dictionary) -> Dictionary:
	var sheet: Dictionary = state.sheets[actor]
	var key: String = LEGACY.get(id,id)
	var foe: Dictionary = state.foes[state.target]
	var value: int = 5 + 3*sheet.prestige[id] + floori(sheet.level/2.0)
	sheet.used_gifts["ascend_"+id] = true
	var out := {"actor":actor,"move":"ascend_"+id,"foe":state.target,"cue":"open","detail":""}
	if sheet.get("ascend_branch","force") == "guard":
		for i in range(hp.size()):
			if hp[i] > 0:
				state.sheets[i].barrier += ceili(value/2.0)
	else:
		value += ceili(value/2.0)
	var kind := ""
	var previous := hp.duplicate()
	match key:
		"blood":
			var cost := ceili(state.maximum[actor]*0.15)
			hp[actor] -= cost
			out.detail = " · −%d HP" % cost
			value += 2*cost
			kind = "death"
		"dragon","deathknight":
			preload("res://game/discipline.gd").summon(state,actor,key,"dragon" if key == "dragon" else "shade",value)
			if key == "deathknight":
				kind = "death"
		"binder":
			var a: Dictionary = spells[sheet.spells[0]]
			var b: Dictionary = spells[sheet.spells[1]]
			kind = a.get("element","lightning" if sheet.spells[0] == "arc_flash" else ("ice" if a.school == "winter" else "fire"))
			out.weave = b.kind
			match b.kind:
				"ward": state.ward = maxi(state.ward,b.amount)
				"heal": hp[actor] = mini(state.maximum[actor],hp[actor]+b.amount)
				"attack": value += b.die
			out.detail = " · "+a.title+" + "+b.title
		"time":
			for i in range(hp.size()-1,-1,-1):
				if i != actor and hp[i] > 0:
					state.first_next = i
					out.next_ally = i
					state.next_aim = ceili(value/5.0)
					break
			state.reacted.clear()
		"herald","pilgrim":
			if key == "herald":
				kind = "holy"
			else:
				state.poison = 0
				state.burning = false
			var raised := false
			for i in range(hp.size()):
				if key == "pilgrim":
					Status.cleanse(state.ailments[i])
					if hp[i] <= 0 and not raised:
						hp[i] = 1
						out.raised = i
						raised = true
				if hp[i] > 0:
					hp[i] = mini(state.maximum[i],hp[i]+value)
		"stormlord": kind = "lightning"
		"venomist":
			Status.put(foe.status,"toxic",actor,2,value)
			Status.put(foe.status,"fracture",actor)
		"iceheart":
			kind = "ice"
			state.chill = maxi(state.chill,5)
		"oracle":
			state.incantation = ""
			state.ward = maxi(state.ward,ceili(value/4.0))
		"sentinelstar":
			state.taunt = actor
			sheet.barrier += value*2
		"glass":
			state.breached = true
			state.fortified = false
			state.exposed = maxi(5,state.exposed)
			kind = "acid"
	if kind != "":
		out.damage = mini(state.remaining,Status.ward_hit(state,Status.hit(foe,kind,value,out,state.remaining),out))
		state.remaining -= out.damage
		out.enemy_hp = state.remaining
		out.cue = "hero_attack"
		out.detail += " · %d skade" % out.damage
		if key == "deathknight":
			hp[actor] = mini(state.maximum[actor],hp[actor]+out.damage)
	for i in hp.size():
		if hp[i] > previous[i]:
			var restored: Dictionary = out.get("ascend_healed",{})
			restored[i] = hp[i]-previous[i]
			out.ascend_healed = restored
	return out
