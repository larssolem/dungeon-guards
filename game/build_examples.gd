extends RefCounted

const Characters = preload("res://game/characters.gd")
const Tactics = preload("res://game/party_tactics.gd")

# Numeric keys keep example references separate from player-named saves.
const LIST := [
	["Duellant uten biklasse", "Beholder alle krigervalg. Runekasteren bruker automatisk prioritet."],
	["Duellant og stifinner", "Bytter nivå 2 mot Isfelle og bedre speiding."],
	["Tidlig runelære", "Krigeren tar runemagi på nivå 2, 4 og 6. Begge bygger resonans med Gnistlinse."],
	["Sen runelære", "Samme magi på nivå 2, 10 og 14. Beholder Kontrollert serie og Motstøt."],
	["Sen runelære med regler", "Som Sen runelære. Runekasteren prioriterer sjokkbølgen, heling ved halv HP og Solsøyle mot bossen."],
	["Kvad og kobber","Skalden sparer vers til bossen eller gruppa er såret. Alkymisten svekker målet og redder allierte med eliksir."],
	["Rimvakten","Runekasteren bruker Rimkunst. Krigeren tar to grader Veibryter før Edsverge for å åpne flere brudd."],
]


static func entry(index: int) -> Dictionary:
	var party := Characters.starter_party()
	party[2] = Characters.example("runecaster")
	if index == 5:
		party[0] = Characters.example("skald")
		party[0].position = "rear"
		party[0].rules = [
			{"scope":"any","when":"team","limit":75,"action":"rest_song"},
			{"scope":"boss","when":"first","limit":1,"action":"march"},
			{"scope":"any","when":"always","limit":1,"action":"double"}]
		party[1].path = "breaker"
		party[3] = Characters.example("alchemist")
		party[3].rules = [
			{"scope":"any","when":"ally","limit":50,"action":"elixir"},
			{"scope":"any","when":"first","limit":1,"action":"acid"}]
	if index == 6:
		party[1].path = "breaker"
		party[1].prestige_plan = ["pathmaker","pathmaker","oathkeeper","oathkeeper","oathkeeper"]
		party[2].path = "storm"
	party[1].position = "vanguard"
	for i in range(party.size()):
		party[i] = Characters.plan_to_twenty(party[i])
	party[2].merge({"spell_a":"zenith","spell_b":"glimmer","spell_c":"refuge","spell_d":"hush",
		"previous_spells":{"spell_a":"sparkneedle","spell_c":"warm_stitch"}},true)
	if index == 6:
		party[2].merge({"school":"winter","spell_a":"ice_lens","spell_b":"blizzard","spell_c":"hush","spell_d":"whiteout",
			"previous_spells":{"spell_b":"rime_knot","spell_c":"mirror_veil"}},true)
		party[2].rules = [
			{"scope":"boss","when":"warning","limit":1,"action":"hush"},
			{"scope":"any","when":"charging","limit":3,"action":"ice_lens"},
			{"scope":"any","when":"resonance","limit":3,"action":"whiteout"}]
	if index == 1:
		party[1].growth.class_2 = "second_ranger"
	elif index in [2,3,4]:
		party[1].growth.class_2 = "second_runecaster"
		party[1].growth["class_4" if index == 2 else "class_10"] = "runecaster_00"
		party[1].growth["class_6" if index == 2 else "class_14"] = "runecaster_01"
		party[1].secondary_technique = "detonate"
		party[1].secondary_spell = "glimmer"
	if index == 4:
		party[2].rules = [
			{"scope":"boss","when":"warning","limit":2,"action":"hush"},
			{"scope":"any","when":"ally","limit":50,"action":"refuge"},
			{"scope":"boss","when":"resonance","limit":3,"action":"zenith"},
			{"scope":"any","when":"charging","limit":3,"action":"glimmer"},
			{"scope":"any","when":"always","limit":50,"action":"double"}]
	return {"party":Characters.roster(party),"plan":Tactics.strategy({"trial":"siege"})}
