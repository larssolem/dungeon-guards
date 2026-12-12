extends RefCounted

# Each lineage reuses a rig and the mundane training of a compatible profession.
const JOBS := {
	"barbarian":["Barbar","Barbarian","fighter","Torild Ulv","Raseri","Raseri øker når du tar skade. Bruk kraften til å bryte gjennom forsvar.","Rage builds when hurt. Spend it to break defenses.","Raseriutbrudd","Outburst"],
	"druid":["Druide","Druid","medic","Selma Kvist","Naturmagi","Legg Våt på målet og kall inn en bjørn som skjermer fronten.","Soak the target and call a bear to protect the front line.","Regndans","Rain Dance"],
	"paladin":["Paladin","Paladin","warden","Edvin Sol","Løfte","Hellig skade og et skjold på den mest sårede allierte.","Holy damage and a shield on the most wounded ally.","Solpakt","Sun Pact"],
	"monk":["Munk","Monk","rogue","Oren Vind","Ki","Gjenopprett en reaksjon og samle ki ved andre treff.","Restore a reaction and build ki on a second hit.","Stille hånd","Quiet Hand"],
	"necromancer":["Nekromantiker","Necromancer","runecaster","Ylva Bein","Sjeler","Stjel liv og bind en skygge som blir sterkere når fiender faller.","Drain life and bind a shade that grows on enemy deaths.","Beinkor","Bone Choir"],
	"sorcerer":["Trollmann","Sorcerer","runecaster","Ellin Lyn","Stormmagi","Utløs lyn og forny den første brukte runen én gang per kamp.","Call lightning and refresh the first spent rune once per fight.","Stormkrets","Storm Circuit"],
	"inquisitor":["Inkvisitor","Inquisitor","fighter","Bryn Sann","Dom","Bryt fiendens konsentrasjon og fjern motstand midlertidig.","Break enemy concentration and suppress resistance temporarily.","Domfellelse","Judgment"],
	"inventor":["Oppfinner","Inventor","alchemist","Jens Tannhjul","Mekanikk","Bygg et vakttårn og gi gruppa resonans.","Build a turret and supply resonance.","Vakttårn","Turret"],
	"medium":["Åndemaner","Medium","skald","Tirill Dis","Ånder","Kall inn en ånd som helbreder ved rundeslutt. Rens laget.","Summon a spirit that heals at round end. Cleanse the party.","Åndesang","Spirit Song"],
}
const CASTERS := ["runecaster","druid","necromancer","sorcerer","medium"]
const PATHS := {
	"barbarian":"Fjellras|Avalanche,Blodørn|Blood Eagle,Ulvemor|Wolf Mother,Stormløper|Storm Runner,Isbryter|Icebreaker,Tordenskinn|Thunderhide",
	"druid":"Tornsirkel|Thorn Circle,Regnvever|Rainweaver,Bjørnevokter|Bear Keeper,Elveløper|River Runner,Vintereik|Winter Oak,Solblad|Sunleaf",
	"paladin":"Daggryvakt|Dawn Guard,Edsklinge|Oathblade,Nådefull|Merciful,Bålbærer|Flame Keeper,Festningsed|Citadel Oath,De hjemløses ed|Oath of Shelter",
	"monk":"Tranefot|Crane Foot,Stillhetens vei|Way of Silence,Tigerhjerte|Tiger Heart,Sivhånd|Reed Hand,Steinveien|Stone Path,Kildens vei|Well Path",
	"necromancer":"Knokkelmakt|Bone Power,Sjeleanker|Soul Anchor,Gravhyrde|Grave Shepherd,Askeånd|Ash Spirit,Nattvakt|Night Watch,Liklys|Corpse Light",
	"sorcerer":"Gnistblod|Sparkblood,Stormkall|Storm Call,Tåkevenn|Mist Friend,Vindbøyer|Wind Bender,Glasshud|Glass Skin,Stjerneblod|Starblood",
	"inquisitor":"Kjetterjeger|Heretic Hunter,Vektens dom|Scales of Justice,Trosvakt|Faith Guard,Fakkelbærer|Torchbearer,Dommerskjold|Judge Shield,Skriftfar|Confessor",
	"inventor":"Trykkoker|Boiler,Lynleder|Conductor,Verksmester|Foreman,Urverk|Clockwork,Panserbygger|Armorer,Feltmekaniker|Field Mechanic",
	"medium":"Gjenganger|Revenant,Vindstemme|Wind Voice,Åndevakt|Spirit Guard,Drømmevandrer|Dream Walker,Forfedres vern|Ancestor Ward,Sjelero|Soul Rest"}
const LINEAGES := ["Isfolk|Iceborn","Øyfolk|Islanders","Dalfolk|Valefolk","Slettefolk|Plainsfolk","Nattfolk|Nightfolk","Tåkefolk|Mistfolk","Elvefolk|Riverfolk"]
const JOB_HISTORY := ["Budbringer|Courier","Prest|Priest","Skipsbygger|Shipwright","Karttegner|Cartographer","Fisker|Fisher","Bokbinder|Bookbinder","Jordmor|Midwife","Bueskytter|Archer","Låsesmed|Locksmith","Kjøpmann|Merchant","Fotturist|Hiker","Dommer|Judge","Steinhugger|Stonecutter","Losen|Pilot","Dykker|Diver","Arkivar|Archivist","Speilsliper|Glassworker","Kirurg|Surgeon","Vekter|Watchman","Tyv|Thief","Tolk|Interpreter"]
const TRADE := ["athletics","diplomacy","crafting","perception","survival","arcana","medicine","stealth","thievery","diplomacy"]
const TERMS := {"athletics":"Atletikk","diplomacy":"Diplomati","crafting":"Håndverk","perception":"Oppmerksomhet","survival":"Overlevelse",
	"arcana":"Arkanisme","medicine":"Medisin","stealth":"Sniking","thievery":"Fingerferdighet","fortitude":"Standhaftighet","reflex":"Refleks","will":"Vilje"}
const ATTR := ["strength","charisma","intelligence","wisdom","wisdom","intelligence","wisdom","dexterity","dexterity","charisma"]
const RIGS := ["highland","harbor","underfolk","woodland","marshfolk"]
const TRAITS := ["damage","spell_damage","guard","strike","armor","heal"]
const LABELS := ["skade","runeskade","skadevern","angrep","forsvar","heling"]
const PATH_DETAILS := {
	"druid1":"Regndans gjør alle levende fiender våte i 3 runder.",
	"druid2":"Regndans gir bjørnen dobbel styrke.",
	"barbarian1":"Raseriutbrudd gir blødning i 2 runder ved oppspart raseri.",
	"barbarian2":"Raseriutbrudd gir gruppa skjold lik oppspart raseri.",
}
const SPECIAL := ["heavy power","full chill","front guard","flank mark","ward open","ally heal"]
const FINISH := ["crit reprise","mark cascade","low aegis","wound cascade","front aegis","ally rally"]
const STARTS := ["start","full","wound","late","mark","open","boss","low","front","ally","crit","repeat","flank","ward","rear","heavy"]
const GIFTS := ["power","expose","heal","open","chill","reprise","mark","ward","guard","pulse","bleed","aegis","rally","focus","cascade","refund"]


static func presentation(build: String) -> String:
	return "runecaster" if build in CASTERS else base(build)


static func base(build: String) -> String:
	return JOBS[build][2] if JOBS.has(build) else build


static func rig(origin: String) -> String:
	return RIGS[int(origin.trim_prefix("kin"))%RIGS.size()] if origin.begins_with("kin") else origin


static func catalog(original: Dictionary, kind: String) -> Dictionary:
	var out := original.duplicate()
	for id in JOBS:
		var info: Array = JOBS[id]
		var model: String = info[2]
		match kind:
			"class":
				var job: Dictionary = original[model].duplicate(true)
				job.merge({"title":info[0],"example":info[3],"description":info[5],"role":info[4]},true)
				if id in CASTERS:
					job.key = "intelligence"
					job.kits = ["rune_staff","dagger"]
					job.intelligence = 4
				out[id] = job
			"ranks": out[id] = original["runecaster" if id in CASTERS else model]
			"copy": out[id] = original[model]
			"signature": out[id] = {"title":info[7],"effect":info[5]}
			"move": out[id] = [info[7],info[5]]
			"tech":
				for i in range(3):
					var index := (JOBS.keys().find(id)+i)%5
					var skill := {"title":info[7]+" "+["I","II","III"][i],"effect":"+%d %s" % [i+2,["skade","vern","merke","heling","svekkelse"][index]],"level":[1,3,6][i],"build":id}
					skill[["damage","ward","mark","heal","chill"][index]] = i+2
					out[id+"_move"+str(i)] = skill
			"path","events","fork":
				for i in range(6):
					var key: String = id+str(i)
					var offset := (JOBS.keys().find(id)+i)%6
					if kind == "path":
						out[key] = {"build":id,"title":PATHS[id].split(",")[i].get_slice("|",0),"effect":"+%d %s" % [2 if i in [0,1,5] else 1,LABELS[i]],"mods":{TRAITS[i]:2 if i in [0,1,5] else 1}}
						if key in PATH_DETAILS:
							out[key].effect += " · "+PATH_DETAILS[key]
					elif kind == "events":
						out[key] = [SPECIAL[offset],SPECIAL[i],SPECIAL[(offset+2)%6],SPECIAL[(i+3)%6],FINISH[i]]
					else:
						out[key] = [SPECIAL[(i+4)%6],FINISH[(i+1)%6],FINISH[(i+2)%6]]
	if kind == "background":
		for i in range(JOB_HISTORY.size()):
			var skill: String = TRADE[i%10]
			var mods := {skill:1}
			mods[["parley","lock_tools","scout_edge"][i%3]] = 1
			out["work"+str(i)] = {"title":JOB_HISTORY[i].get_slice("|",0),"skill":skill,"boosts":[ATTR[i%10],"constitution"],"mods":mods,
				"effect":"+1 "+TERMS[skill]+" · "+["Forhandling","Dirking","Speiding"][i%3]}
	if kind in ["origin","heritage"]:
		for i in range(LINEAGES.size()):
			var key := "kin"+str(i)
			var name: String = LINEAGES[i].get_slice("|",0)
			if kind == "origin":
				out[key] = {"title":name,"boost":ATTR[i],"hp":7+i%4,"mods":{TRADE[i]:1,["scout_edge","parley","lock_tools"][i%3]:1},"effect":"+1 "+TERMS[TRADE[i]]+" · "+["Speiding","Forhandling","Dirking"][i%3]}
			else:
				for j in range(2):
					var defense_key: String = ["fortitude","reflex","will"][(i+j)%3]
					out[key+str(j)] = {"origin":key,"title":name+" · "+TERMS[defense_key],"mods":{defense_key:1},"effect":"+1 "+TERMS[defense_key]}
	return out


static func talents(out: Dictionary, mastery) -> Dictionary:
	for i in range(LINEAGES.size()):
		out["root"+str(i)] = {"kind":"origin","origin":"kin"+str(i),"title":LINEAGES[i].get_slice("|",0),"effect":"+2 "+TERMS[TRADE[i]],"mods":{TRADE[i]:2}}
	for id in JOBS:
		var entry: Array = JOBS[id]
		out["second_"+id] = {"kind":"secondary","secondary":id,"title":"Biklasse · "+entry[0],"level":2,"effect":entry[5],"mods":{}}
		var offset := JOBS.keys().find(id)
		for i in range(40):
			var code: String = STARTS[(i+offset)%16]+" "+GIFTS[(i*3+offset+int(i/16))%16]
			var key: String = "%s_%02d" % [id,i]
			var talent := {"title":entry[0]+" · "+mastery.STYLE_NAMES[code.get_slice(" ",1)]+" "+str(i+1),"kind":"class","build":id,
				"level":1 if i<2 else (2 if i<4 else 2+2*floori(i/4.0)),"ability":code,"effect":mastery.description(code),"mods":{}}
			if i >= 8:
				talent.needs = "%s_%02d" % [id,i-4]
			if i >= 4:
				talent.excludes = "%s_%02d" % [id,i^1]
			out[key] = talent
	return out


static func translations() -> Dictionary:
	var out := {}
	for key in JOBS:
		var data: Array = JOBS[key]
		out[data[0]] = data[1]
		out[data[5]] = data[6]
		out[data[7]] = data[8]
		for pair in PATHS[key].split(","):
			out[pair.get_slice("|",0)] = pair.get_slice("|",1)
	for pair in LINEAGES+JOB_HISTORY:
		out[pair.get_slice("|",0)] = pair.get_slice("|",1)
	return out
