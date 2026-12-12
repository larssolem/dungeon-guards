extends RefCounted

const Mastery = preload("res://game/mastery.gd")

# Pairs in order of unlock, from level 2 to level 20. Each choice uses a
# class slot. Active powers are evaluated by the same engine as path gifts.
const TALENTS := {
	"skald":[
		["Hærrop","War cry","start pulse"],["Aftensang","Evensong","rear heal"],
		["Rytmeskifte","Change of pace","repeat open"],["Skjoldvers","Shield verse","front ward"],
		["Svarstrofe","Reply in verse","riposte"],["Lindring","Relief","ally guard"],
		["Høy tone","High note","open power"],["Dissonans","Dissonance","full chill"],
		["Motsang","Countersong","weak expose"],["Leirvise","Camp song","late focus"],
		["Fellestakt","Shared rhythm","mark pulse"],["Kampsalme","Battle hymn","ward rally"],
		["Dødskvad","Dirge","wound bleed"],["Lokk","Cattle call","flank mark"],
		["Dobbelt refreng","Double refrain","crit open"],["Heltesagn","Hero tale","boss heal"],
		["Fanfare","Fanfare","crowd mark"],["Minnesang","Remembrance","low rally"],
		["Sagaens slutt","Saga’s end","boss power"],["Udødelig vers","Undying verse","rear rally"]],
	"alchemist":[
		["Bittert salt","Bitter salt","full chill"],["Hudsalve","Skin balm","ally heal"],
		["Glødende olje","Glowing oil","mark bleed"],["Kalkslør","Lime veil","rear ward"],
		["Løsemiddel","Solvent","weak expose"],["Kobberhud","Copper skin","front guard"],
		["Dobbeldose","Double dose","repeat power"],["Sporstoff","Trace element","wound mark"],
		["Røykteppe","Smoke screen","crowd chill"],["Herdet glass","Tempered glass","ward guard"],
		["Sublimering","Sublimation","crit focus"],["Blå ild","Blue flame","open bleed"],
		["Motgift","Antidote","low heal"],["Sprekkdannelse","Fissures","heavy expose"],
		["Duggdråper","Dewdrops","ally rally"],["Sprutregn","Acid rain","flank open"],
		["Ren essens","Pure essence","late pulse"],["Saltkrystall","Salt crystal","boss mark"],
		["Gullfeber","Gold fever","weak power"],["Livsvann","Water of life","boss rally"]],
	"fighter":[
		["Garde","Guard","repeat ward"],["Rystelse","Tremor","heavy chill"],
		["Sårkant","Serration","wound bleed"],["Krigsrop","Rallying cry","front open"],
		["Motstøt","Counterstroke","riposte"],["Bruddlinje","Fault line","breach"],
		["Presis serie","Precise flurry","repeat mark"],["Fortropp","Vanguard","start guard"],
		["Hogg i flanken","Flanking cut","flank expose"],["Blodmot","Blood courage","low heal"],
		["Knust forsvar","Shattered defense","weak power"],["Felles front","United front","ward pulse"],
		["Ordregiver","Field orders","open mark"],["Utfordrer","Challenger","boss ward"],
		["Sverdvind","Blade wind","crowd open"],["Skjebnehugg","Fateful cut","crit focus"],
		["Siste reserve","Last reserve","ally guard"],["Gjennomslag","Breach force","heavy expose"],
		["Seiersrus","Victory rush","crit rally"],["Krigsmester","War master","boss refund"]],
	"rogue":[
		["Lommetriks","Pocket trick","flank open"],["Rift","Gash","full bleed"],
		["Fingeravtrykk","Fingerprint","start mark"],["Avledning","Diversion","wound chill"],
		["Bakhold","Ambuscade","full power"],["Uventet svar","Surprise reply","riposte"],
		["Finn sprekken","Find the crack","mark expose"],["Skjult flukt","Hidden escape","low ward"],
		["Sårsalt","Salt the wound","weak bleed"],["Skyggenett","Shadow net","crowd chill"],
		["Lokkemål","Decoy","open ward"],["Raskt bytte","Swift handoff","crit pulse"],
		["Dobbeltspill","Double game","repeat expose"],["Sikker utvei","Safe exit","ally focus"],
		["Sabotasje","Sabotage","boss chill"],["Stille tegn","Silent cue","flank pulse"],
		["Skyggedans","Shadow dance","mark open"],["Bakhånd","Backhand","late bleed"],
		["Hovednøkkel","Master key","boss expose"],["Speilbilde","Mirror image","crit refund"]],
	"warden":[
		["Stålfront","Steel front","front guard"],["Skjoldkant","Shield rim","ward mark"],
		["Fjellro","Mountain calm","low heal"],["Avskjæring","Interception","intercept"],
		["Jernring","Iron ring","crowd ward"],["Fremrykk","Advance","front open"],
		["Vaktbytte","Changing guard","ally guard"],["Knus linja","Crush the line","heavy expose"],
		["Sikker havn","Safe harbor","ward heal"],["Kantstøt","Rim strike","repeat chill"],
		["Reddende hånd","Saving hand","low rally"],["Samlet trykk","Combined pressure","open pulse"],
		["Innringing","Encirclement","crowd mark"],["Hærvern","Army ward","boss guard"],
		["Murbrudd","Wall breach","breach"],["Hold rekka","Hold the line","late rally"],
		["Edsvakt","Oathkeeper","ally ward"],["Skjoldstorm","Shield storm","ward power"],
		["Festning","Fortress","front refund"],["Samlingsmerke","Banner of unity","boss rally"]],
	"medic":[
		["Sutur","Suture","ally heal"],["Forebygging","Prevention","start guard"],
		["Blodprøve","Blood sample","wound mark"],["Nødvern","Emergency ward","low ward"],
		["Trykkbandasje","Pressure dressing","late heal"],["Legevakt","First responder","intercept"],
		["Nervepunkt","Pressure point","weak expose"],["Livline","Lifeline","rear guard"],
		["Feberkur","Fever cure","ally rally"],["Smertelindring","Pain relief","ward heal"],
		["Feltråd","Field advice","mark pulse"],["Bedøvelse","Anesthetic","full chill"],
		["Hjertestøt","Heart shock","crit heal"],["Beredskap","Readiness","boss focus"],
		["Blodtap","Blood loss","wound bleed"],["Forsterket puls","Strong pulse","low rally"],
		["Redningskjede","Rescue chain","ally refund"],["Felles styrke","Shared strength","rear open"],
		["Livsflom","Life tide","boss rally"],["Anatomimester","Master anatomist","mark expose"]],
	"runecaster":[
		["Glørspor","Ember trail","spell bleed"],["Frostsegl","Frost seal","spell ward"],
		["Runenett","Rune net","crowd mark"],["Speilrune","Mirror rune","ward pulse"],
		["Brannmerke","Fire mark","spell mark"],["Duggfall","Dewfall","rear heal"],
		["Isbrudd","Ice break","weak expose"],["Stormglimt","Storm flash","crit open"],
		["Livsvev","Life weave","ally guard"],["Ekkoformel","Echo spell","spell focus"],
		["Stjerneregn","Star shower","crowd bleed"],["Jordbinding","Earth binding","front chill"],
		["Frossen tid","Frozen time","boss chill"],["Kraftvev","Power weave","open power"],
		["Runesplint","Rune shard","spell expose"],["Blodmagi","Blood magic","low pulse"],
		["Vinterlys","Winter light","ward rally"],["Himmelfall","Skyfall","mark power"],
		["Stjerneport","Star gate","spell rally"],["Evig vinter","Eternal winter","boss expose"]],
	"ranger":[
		["Varselskudd","Warning shot","start chill"],["Sporpil","Tracker arrow","full mark"],
		["Vingeklipp","Clip wings","wound bleed"],["Utkikk","Lookout","rear open"],
		["Tverrild","Crossfire","flank pulse"],["Snare","Snare","crowd chill"],
		["Terrengfordel","High ground","open mark"],["Turfølge","Trail escort","ally ward"],
		["Svak flanke","Weak flank","weak power"],["Skogsvakt","Forest guard","rear guard"],
		["Ledertegn","Leader signal","mark focus"],["Skarpsyn","Keen eyes","full expose"],
		["Dyp jakt","Deep hunt","boss bleed"],["Haukens blikk","Hawk gaze","crit pulse"],
		["Jaktlag","Hunting party","crowd open"],["Skjermild","Covering fire","ally heal"],
		["Vindsteg","Windstep","late focus"],["Fangstnett","Capture net","mark chill"],
		["Storviltjeger","Big game hunter","boss power"],["Vokter av stien","Trail keeper","rear rally"]],
}
const ORIGINS := {
	"highland":["Fjellfast","Mountain stance","front guard"],
	"woodland":["Skogsrand","Forest edge","flank mark"],
	"harbor":["Medvind","Tailwind","open pulse"],
	"underfolk":["Dype årer","Deep veins","weak expose"],
	"marshfolk":["Myrtåke","Moor mist","rear chill"],
}
const BACKGROUNDS := {
	"scout":["Skjult rute","Hidden route","full focus"],
	"miner":["Svak søm","Weak seam","heavy expose"],
	"sentry":["Vaktild","Watchfire","ally ward"],
	"trapper":["Snubletråd","Tripwire","crowd chill"],
	"herbalist":["Sårsalve","Wound salve","low heal"],
	"scribe":["Runeavtrykk","Rune imprint","spell mark"],
	"guide":["Kjent terreng","Familiar terrain","late open"],
	"trader":["Gjentjeneste","Returned favor","mark pulse"],
	"smith":["Herding","Tempering","ward guard"],
}
const HYBRIDS := {
	"shield_study":[["Skjoldbror","Shield sibling","intercept"],["Flankevern","Flank ward","flank ward"],["Livvakt","Bodyguard","ward heal","athletics","medicine"]],
	"trail_study":[["Fortroppens tegn","Vanguard sign","start mark"],["Stifører","Path leader","rear open"],["Falkefører","Falcon guide","mark pulse","survival","perception"]],
	"healing_study":[["Nødforbinding","Emergency dressing","low heal"],["Sanitetslinje","Aid line","ally guard"],["Livsvever","Life weaver","ward rally","medicine","arcana"]],
	"lock_study":[["Finmekanikk","Fine mechanics","full expose"],["Lirk og lokk","Pick and lure","flank mark"],["Fellemester","Trap master","start bleed","thievery","crafting"]],
}


static func expand(base: Dictionary) -> Dictionary:
	var out := base.duplicate()
	for origin in ORIGINS:
		var feat := _feat(ORIGINS[origin], 5)
		feat.kind = "origin"
		feat.origin = origin
		out["roots_" + origin] = feat
	for background in BACKGROUNDS:
		var feat := _feat(BACKGROUNDS[background], 7)
		feat.kind = "general"
		feat.background = background
		out["trade_" + background] = feat
	for build in TALENTS:
		for i in range(TALENTS[build].size()):
			var data: Array = TALENTS[build][i]
			var level := 2 + 2 * floori(i / 2.0)
			var id := "%s_%02d" % [build, i]
			out[id] = _feat(data, level)
			out[id].build = build
	for study in HYBRIDS:
		for i in range(3):
			var data: Array = HYBRIDS[study][i]
			var id: String = study + str(i)
			out[id] = _feat(data, [6,8,12][i])
			out[id].needs = study
			if i == 2:
				out[id].experts = data.slice(3)
	for path: String in Mastery.FORKS:
		var fork: Array = Mastery.FORKS[path]
		var defaults: Array = Mastery.PATH_EVENTS[path]
		var codes := [defaults[1],fork[0],defaults[4],fork[1],fork[2]]
		for i in range(codes.size()):
			var code: String = codes[i]
			var feat := _feat(["","",code],7 if i < 2 else 20)
			feat.kind = "style"
			feat.path = path
			feat.title = Mastery.STYLE_NAMES[code.split(" ")[-1]]
			if i >= 3:
				feat.needs = path + "_fork" + str(i-3)
			out[path + "_fork" + str(i)] = feat
	for key in Mastery.BRANCHES:
		for branch in Mastery.BRANCHES[key]:
			out[branch[0]] = {"title":branch[1], "kind":"style", "path":key.get_slice("_",0),
				"level":int(key.get_slice("_",1)), "effect":branch[2], "mods":{}}
	return preload("res://game/frontier.gd").talents(out,Mastery)


static func _feat(data: Array, level: int) -> Dictionary:
	return {"title":data[0], "kind":"class", "level":level, "mods":{},
		"ability":data[2], "effect":Mastery.description(data[2])}


static func translations() -> Dictionary:
	var result := {}
	for item in ORIGINS.values() + BACKGROUNDS.values():
		result[item[0]] = item[1]
	for table in [TALENTS, HYBRIDS]:
		for list in table.values():
			for item in list:
				result[item[0]] = item[1]
	return result
