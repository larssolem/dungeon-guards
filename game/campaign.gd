extends RefCounted

const Map = preload("res://game/dungeon_map.gd")
# Each record names an adventure, its objective and the skill used at the exit.
const CHAPTERS := [
	{"theme":"deep", "title":"Kobberdypet", "boss":"Malmeteren", "missions":[
		["Det stansede hjulet", "Reparer vannhjulet før pumpene går tørre.", "crafting"],
		["Lønning i mørket", "Åpne lønnskista som formannen gjemte under skinnene.", "thievery"],
		["Tolv slag", "Løft klokka ut av raset og varsle nattskiftet.", "athletics"],
		["Blå flammer", "Bryt forbannelsen som får lampene til å brenne blått.", "arcana"],
		["Støv på støvlene", "Følg røde fotspor til den savnede landmåleren.", "survival"],
		["Kobberfeber", "Brygg motgift av soppen som vokser ved kobberåren.", "medicine"],
		["Skiftets siste vogn", "Finn vogna med falsk bunn før lasten forsvinner.", "perception"],
		["Over sjakten", "Kryss den hengende skinnen og fest en livline.", "acrobatics"],
		["Stille skritt i støvet", "Snik deg inn og merk tunnelen malmeteren bruker.", "stealth"],
		["Siste skift", "Sett pumpene i gang og driv malmeteren ut av gruva.", "crafting"],
	]},
	{"theme":"wild", "title":"Tåkestiene", "boss":"Myrdronningen", "missions":[
		["Pilene i barken", "Finn ut hvem som har snudd alle veimerkene.", "survival"],
		["Den grønne lykta", "Skill fergemannens lykt fra myrlysene.", "perception"],
		["Pollenregn", "Samle pollen uten å vekke den sovende speideren.", "medicine"],
		["Fanget i mudderet", "Dra ferga fri før vannet stiger.", "athletics"],
		["Fergemannens pris", "Forhandle fram fri ferdsel for landsbybarna.", "diplomacy"],
		["Skjulestedet", "Følg smuglerne uten å røpe leiren.", "stealth"],
		["Speilvannet", "Finn ut hvorfor speilbildene beveger seg av seg selv.", "arcana"],
		["Tre sølvlåser", "Åpne skrinene under brygga og redd fergebrevene.", "thievery"],
		["Sivbroen", "Bær en tent lykt over den gyngende brua.", "acrobatics"],
		["Dronningens bol", "Finn den tørre veien til myrdronningens bol og rydd den.", "survival"],
	]},
	{"theme":"keep", "title":"Den tomme tronen", "boss":"Fogden uten ansikt", "missions":[
		["Et segl i voks", "Overtal portneren til å vise det siste kongebrevet.", "diplomacy"],
		["Under porten", "Lirk opp gitteret til den gamle budgangen.", "thievery"],
		["Tomme rustninger", "Passer vaktene og tell rustningene som mangler.", "stealth"],
		["Navnet i steinen", "Finn navnet som ble skrapt bort fra arverekken.", "perception"],
		["Falske mynter", "Sammenlign myntene med den kongelige støpeformen.", "crafting"],
		["Søvn i vakthuset", "Finn stoffet som ble blandet i vaktenes te.", "medicine"],
		["Vinduet mot øst", "Ta deg over gesimsen til skriverens rom.", "acrobatics"],
		["Det syvende vitnet", "Vekk minnet i dronningens speil.", "arcana"],
		["Stengte dører", "Fjern bommen og slipp rådet inn i salen.", "athletics"],
		["En lånt krone", "Legg fram bevisene for rådet og stans fogden.", "diplomacy"],
	]},
	{"theme":"deep", "title":"Salt under huden", "boss":"Saltvokteren", "missions":[
		["Den hvite elva", "Finn bekken som fører salt inn i brønnene.", "perception"],
		["Et sprukket rør", "Tett lekkasjen over det gamle badet.", "crafting"],
		["Saltporten", "Løsne porten som har grodd fast i krystaller.", "athletics"],
		["Hvite hender", "Behandle saltbrann hos de skadde graverne.", "medicine"],
		["Kilden", "Spor det siste ferskvannet under berget.", "survival"],
		["Nattens karavane", "Skygg karavanen til det hemmelige lageret.", "stealth"],
		["Krukken med to lokk", "Hent kontrakten fra det skjulte rommet i krukken.", "thievery"],
		["Sangen i saltet", "Demp tonen som sprenger krystallene.", "arcana"],
		["En håndfull vann", "Få gruveeierne til å dele vannet med leiren.", "diplomacy"],
		["Den siste slusen", "Snu strømmen og jag saltvokteren bort fra kilden.", "crafting"],
	]},
	{"theme":"wild", "title":"Ravnens bud", "boss":"Fjærtyven", "missions":[
		["Den hvite fjæra", "Finn den hvite fjæra blant ravnereirene.", "perception"],
		["I tretoppene", "Hent budveska fra den knekte greina.", "acrobatics"],
		["Brukket vinge", "Spjelk vingen til den skadde budravnen.", "medicine"],
		["Knuten i snora", "Løsne brevrøret uten å skade seglet.", "thievery"],
		["Blekk i måneskinn", "Gjør den skjulte skriften synlig.", "arcana"],
		["Vindfall", "Følg sporet av kvister til den forlatte hytta.", "survival"],
		["Fuglefangerens ord", "Få fuglefangeren til å røpe kjøperen.", "diplomacy"],
		["Fjærmarkedet", "Bytt ut budveska mens markedet er åpent.", "stealth"],
		["Bur på avveie", "Trekk fugleburene opp fra stryket.", "athletics"],
		["Den svarte flokken", "Slipp ravnene fri og stans fjærtyven ved stupet.", "acrobatics"],
	]},
	{"theme":"keep", "title":"Klokkeborgen", "boss":"Den døve klokkeren", "missions":[
		["Den trettende timen", "Finn klokka som slår en gang for mye.", "perception"],
		["Messingtenner", "Bytt det bøyde tannhjulet i tårnverket.", "crafting"],
		["Pendelen", "Sving deg over gapet til urmakerens plattform.", "acrobatics"],
		["Lånt tid", "Løs opp tidsløkken i trappehuset.", "arcana"],
		["Ved midnatt", "Passer gårdsplassen mellom to klokkeslag.", "stealth"],
		["Dagen som forsvant", "Hjelp urmakeren å huske gårsdagen.", "medicine"],
		["Byens stemme", "Overtal rådet til å stanse ringingen.", "diplomacy"],
		["Motvekten", "Hev loddet fra bunnen av sjakten.", "athletics"],
		["Nøkkelen i verket", "Fisk opp nøkkelen mellom tannhjulene.", "thievery"],
		["Stillheten etterpå", "Bryt klokkens makt og frigjør klokkeren.", "arcana"],
	]},
	{"theme":"deep", "title":"Stjernefallet", "boss":"Askefyrsten", "missions":[
		["Sporet av glass", "Følg det smeltede berget til nedslagsstedet.", "survival"],
		["En kald stjerne", "Mål kraften i den blå stjernesteinen.", "arcana"],
		["Stjernestøv", "Rens støvet fra lungene til gruvevakta.", "medicine"],
		["Ildfast skrin", "Bygg et skrin som tåler steinens varme.", "crafting"],
		["Nattens funn", "Åpne det låste skapet med prøvene.", "thievery"],
		["To eiere", "Megle mellom smeden og stjernetyderen.", "diplomacy"],
		["Glødende jern", "Velt den gamle digelen og åpne passasjen.", "athletics"],
		["Falskt lys", "Finn den ekte steinen blant kopiene.", "perception"],
		["Sprekken i gulvet", "Hopp over sprekken med det forseglede skrinet.", "acrobatics"],
		["Den andre sola", "Slukk den kunstige sola og overvinn askefyrsten.", "arcana"],
	]},
	{"theme":"wild", "title":"Den vandrende skogen", "boss":"Rotkongen", "missions":[
		["Gjerder i skogen", "Reparer gjerdet som flytter seg hver natt.", "crafting"],
		["Røtter i veien", "Spor røttene som har slukt hovedveien.", "survival"],
		["Den sovende eika", "Lytt til drømmen i den hule stammen.", "arcana"],
		["Svart sevje", "Lag en salve som stanser barksyken.", "medicine"],
		["Løv som lytter", "Unngå løvet som varsler skogvokterne.", "stealth"],
		["Fast i røttene", "Løft røttene av den fangede pakkhesten.", "athletics"],
		["Gren for gren", "Kryss ravinen langs de flettede grenene.", "acrobatics"],
		["Harpikskammeret", "Frigjør frøene som ligger fanget i harpiks.", "thievery"],
		["En pakt av løv", "Forhandle fram en ny grense for skogen.", "diplomacy"],
		["Skogens hjerte", "Plant frøene i lunden og stans rotkongen.", "survival"],
	]},
	{"theme":"keep", "title":"Den siste varden", "boss":"Vokteren av natten", "missions":[
		["Mørke på muren", "Finn den første slukkede lykta på muren.", "perception"],
		["Det falne tårnet", "Rydd trappen opp til utkikksposten.", "athletics"],
		["Lykteglass", "Slip et nytt glass til signallykta.", "crafting"],
		["Portnerens ring", "Løsne nøkkelringen fra portmekanismen.", "thievery"],
		["Den indre ringen", "Smugle olje forbi vaktene i borggården.", "stealth"],
		["Den siste budbringeren", "Få den utmattede budbringeren på beina.", "medicine"],
		["Røyk over sletta", "Les røyksignalene fra de ytre vardene.", "survival"],
		["Vaktens ed", "Samle de splittede vaktene under ett banner.", "diplomacy"],
		["Langs brystvernet", "Frakt flammen over den ødelagte muren.", "acrobatics"],
		["Lys over riket", "Tenn den siste varden og bryt nattvokterens makt.", "arcana"],
	]},
]


static func append_chapters(adventures: Array) -> void:
	for chapter: Dictionary in CHAPTERS:
		for i in range(chapter.missions.size()):
			var mission: Array = chapter.missions[i]
			var number := adventures.size() + 1
			var kind: String = {"wild":"forest", "keep":"house", "deep":"cave"}[chapter.theme]
			adventures.append({"id":"quest_%03d" % number, "name":mission[0], "kind":kind,
				"number":number, "theme":chapter.theme, "skill":mission[2],
				"boss":chapter.boss if i == 9 else "", "difficulty":floori(i / 4.0),
				"quest":{"title":mission[0], "brief":mission[1]}})


static func floor_for(site: Dictionary) -> Dictionary:
	var theme: String = site.theme
	var region := Map.generate(theme, 0, 314159 + site.number * 7919, site.boss)
	region.labels.exit = site.name
	region.chapter_site = site.number
	var save: Array = {"deep":["reflex","Refleks","Glødende slagg"],
		"wild":["fortitude","Standhaftighet","Giftsporer"], "keep":["will","Vilje","Fryktskrik"]}[theme]
	return {"region":region, "depth":site.difficulty, "boss":site.boss, "brief":site.quest.brief,
		"save":save[0], "save_title":save[1], "hazard":save[2], "mission":site}
