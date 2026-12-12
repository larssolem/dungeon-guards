extends RefCounted

const Mastery = preload("res://game/mastery.gd")
const Careers = preload("res://game/career_data.gd")
const LAST_LEVEL := 20
const SPELL_SLOTS := {"spell_a": 1, "spell_b": 1, "spell_c": 3, "spell_d": 6}
const EXPERT_NAMES := {"athletics":"Atletikk","medicine":"Medisin","survival":"Overlevelse","perception":"Oppmerksomhet","arcana":"Arkanisme","thievery":"Fingerferdighet","crafting":"Håndverk"}
const RANK_NAMES := ["Utrent", "Trent", "Ekspert", "Mester", "Legendarisk"]

static var HERITAGES := preload("res://game/frontier.gd").catalog({
	"stonekin": {"title": "Steinherdet", "origin": "highland", "effect": "+1 Standhaftighet", "mods": {"fortitude": 1}},
	"peakborn": {"title": "Høyfjellsvant", "origin": "highland", "effect": "+1 Atletikk", "mods": {"athletics": 1}},
	"nightgrove": {"title": "Skumringsslekt", "origin": "woodland", "effect": "+1 Oppmerksomhet", "mods": {"perception": 1}},
	"rootwalker": {"title": "Rotvandrer", "origin": "woodland", "effect": "+1 Overlevelse", "mods": {"survival": 1}},
	"pilothouse": {"title": "Losætt", "origin": "harbor", "effect": "+1 Akrobatikk", "mods": {"acrobatics": 1}},
	"marketborn": {"title": "Bryggehandler", "origin": "harbor", "effect": "+1 Diplomati", "mods": {"diplomacy": 1}},
	"chalkhand": {"title": "Kalkhånd", "origin": "underfolk", "effect": "+1 Håndverk", "mods": {"crafting": 1}},
	"veinlistener": {"title": "Årelytter", "origin": "underfolk", "effect": "+1 Arkanisme", "mods": {"arcana": 1}},
	"reedborn": {"title": "Sivvandrer", "origin": "marshfolk", "effect": "+1 Refleks", "mods": {"reflex": 1}},
	"fenkeeper": {"title": "Myrvokter", "origin": "marshfolk", "effect": "+1 Medisin", "mods": {"medicine": 1}},
},"heritage")
static var PATHS := preload("res://game/frontier.gd").catalog({
	"chorus":{"title":"Hærskald","build":"skald","effect":"Marsj gir én ekstra åpning og +2 skade.","mods":{}},
	"lullaby":{"title":"Trøster","build":"skald","effect":"Hvilekvad gir også fronten +3 forsvar mot neste angrep.","mods":{}},
	"echoist":{"title":"Ekkomester","build":"skald","effect":"Første kvad i hvert rom gir også én resonans hvis laget bruker resonans.","mods":{}},
	"solvent":{"title":"Etser","build":"alchemist","effect":"Syrebrygg senker forsvar med 5 i stedet for 3.","mods":{}},
	"tonic":{"title":"Livsbrygger","build":"alchemist","effect":"Eliksiren gir i tillegg et skjold på 6 HP.","mods":{}},
	"distiller":{"title":"Destillatør","build":"alchemist","effect":"Ett ekstra brygg per etappe.","mods":{"supply":1}},
	"ravager":{"title":"Berserker","build":"fighter","effect":"+2 skade og −2 forsvar","mods":{"damage":2,"armor":-2}},
	"marshal":{"title":"Feltherre","build":"fighter","effect":"+2 Diplomati og forhandling","mods":{"diplomacy":2,"parley":1}},
	"sentinel":{"title":"Skjoldmester","build":"fighter","effect":"+1 forsvar og skadevern 1","mods":{"armor":1,"guard":1}},
	"runesword":{"title":"Runekriger","build":"fighter","effect":"Forbered én angrepsrune. Bruker INT og våpentrening.","mods":{"spell_damage":1}},
	"venomist":{"title":"Giftblander","build":"rogue","effect":"+2 Håndverk og Medisin","mods":{"crafting":2,"medicine":2}},
	"mirror":{"title":"Speilvakt","build":"warden","effect":"+1 angrep og Refleks","mods":{"strike":1,"reflex":1}},
	"lifebinder":{"title":"Livsbinder","build":"medic","effect":"Overheling gir et skjold på opptil 8 HP.","mods":{}},
	"storm":{"title":"Stormvever","build":"runecaster","effect":"+1 runeangrep og Refleks","mods":{"spell_attack":1,"reflex":1}},
	"falconer":{"title":"Falkoner","build":"ranger","effect":"Falken angriper ved rundeslutt.","mods":{}},
	"listener": {"title": "Skyggelytter", "build": "rogue", "effect": "+1 Sniking og Oppmerksomhet", "mods": {"stealth": 1, "perception": 1}},
	"safecracker": {"title": "Låsespesialist", "build": "rogue", "effect": "+1 framdrift ved vellykket dirking", "mods": {"lock_progress": 1}},
	"duelist": {"title": "Duellant", "build": "fighter", "effect": "Neste angrep får 1 mindre straff", "mods": {"follow_up": 1}},
	"breaker": {"title": "Sperrebryter", "build": "fighter", "effect": "+1 Atletikk og våpenskade", "mods": {"athletics": 1, "damage": 1}},
	"wall": {"title": "Skjoldmur", "build": "warden", "effect": "Reduserer innkommende skade med 1", "mods": {"guard": 1}},
	"watch": {"title": "Vaktpost", "build": "warden", "effect": "+1 forsvar og Vilje · kan forhandle med vakter", "mods": {"armor": 1, "will": 1, "parley": 1}},
	"surgeon": {"title": "Feltkirurg", "build": "medic", "effect": "+2 HP ved kampbehandling", "mods": {"heal": 2}},
	"balm": {"title": "Balsambærer", "build": "medic", "effect": "Én ekstra behandling per kamp", "mods": {"treatments": 1}},
	"ember": {"title": "Gløriss", "build": "runecaster", "effect": "+2 skade fra angrepsruner", "mods": {"spell_damage": 2}},
	"ward": {"title": "Vernriss", "build": "runecaster", "effect": "Vernruner gir +1 ekstra forsvar", "mods": {"ward": 1}},
	"trails": {"title": "Sporleser", "build": "ranger", "effect": "+2 Overlevelse ved speiding", "mods": {"survival": 2}},
	"liaison": {"title": "Sendebud", "build": "ranger", "effect": "Kan forhandle med vakter", "mods": {"parley": 1, "diplomacy": 1}},
},"path")
const ARMOR := {
	"lined": {"title": "Polstret jakke", "effect": "+1 Refleks · maks +4 DEX til forsvar", "dex_cap": 4, "mods": {"reflex": 1}},
	"leather": {"title": "Forsterket lær", "effect": "+1 forsvar · maks +4 DEX til forsvar", "dex_cap": 4, "mods": {"armor": 1}},
	"mail": {"title": "Ringbrynje", "effect": "+2 forsvar · −2 Sniking · maks +2 DEX til forsvar", "dex_cap": 2, "mods": {"armor": 2, "stealth": -2}},
	"mantle": {"title": "Vevd reisekappe", "effect": "+1 Sniking · +1 Vilje", "mods": {"stealth": 1, "will": 1}},
}
const GEAR := {
	"fine_tools": {"title": "Reisedirker", "effect": "Figurer trent i Fingerferdighet kan dirke låser", "mods": {"lock_tools": 1}},
	"field_bandage": {"title": "Feltbandasjer", "effect": "Én medisinsjekk for å lege 2 HP i kamp", "mods": {"field_heal": 2}},
	"mining_pick": {"title": "Lett hakke", "effect": "+1 Håndverk og Atletikk", "mods": {"crafting": 1, "athletics": 1}},
	"trail_kit": {"title": "Speiderutstyr", "effect": "+1 Oppmerksomhet og Overlevelse", "mods": {"perception": 1, "survival": 1}},
}
const Resonance = preload("res://game/resonance.gd")
const BASE_SPELLS := {
	"brand": {"title":"Ildmerke", "effect":"1d6 + INT i skade. Merk målet for +4 skade fra neste allierte.", "kind":"attack", "rank":2, "die":6, "aim":0, "mark":4},
	"blizzard": {"title":"Snøstorm", "effect":"1d8 + INT i skade. Fiendens neste angrep får −4.", "kind":"attack", "rank":3, "die":8, "aim":0, "chill":4},
	"aurora": {"title":"Nordlys", "effect":"Helbred alle sårede med 5 + halv INT i grunnheling.", "kind":"heal", "rank":5, "amount":5, "group":true},
	"eclipse": {"title":"Formørkelse", "effect":"1d10 + INT i skade. Merk for +6 skade og svekk neste fiendeangrep med 2.", "kind":"attack", "rank":7, "die":10, "aim":0, "mark":6, "chill":2},
	"arc_flash": {"title":"Lynspyd", "effect":"Lyn · 1d6 + INT i skade. Treff gir +2 på gruppas neste angrep.", "kind":"attack", "die":6, "aim":0, "opening":1},
	"life_bloom": {"title":"Livsblomst", "effect":"Helbreder alle sårede med 2 + halv INT i grunnheling.", "kind":"heal", "amount":2, "group":true},
	"mirror_veil": {"title":"Speilslør", "effect":"Gir fronten +2 grunnforsvar og svekker neste fiendeangrep med 2.", "kind":"ward", "rank":3, "amount":2, "chill":2},
	"sparkneedle": {"title": "Glørnål", "effect": "Runeangrep · 1d8 + intelligens skade", "kind": "attack", "die": 8, "aim": 0},
	"iron_echo": {"title": "Jernklang", "effect": "Runeangrep · 1d6 + intelligens skade, +1 til kastet", "kind": "attack", "die": 6, "aim": 1},
	"rime_knot": {"title": "Rimknute", "effect": "Runeangrep · 1d6 skade, svekker neste fiendeangrep ved treff", "kind": "attack", "die": 6, "aim": 0, "chill": 2},
	"sigil": {"title": "Vernring", "effect": "Frontfiguren får +2 forsvar mot neste angrep", "kind": "ward", "amount": 2},
	"warm_stitch": {"title": "Varm søm", "effect": "Helbreder den mest sårede med 3 + intelligens HP", "kind": "heal", "amount": 3},
	"frostbind": {"title": "Frostbånd", "rank": 2, "effect": "Kuldeangrep · 1d8 grunnskade · svekker neste angrep med 3", "kind": "attack", "die": 8, "aim": 0, "chill": 3},
	"stone_veil": {"title": "Steinslør", "rank": 4, "effect": "+4 grunnforsvar til fronten mot neste angrep", "kind": "ward", "amount": 4},
	"silver_thread": {"title": "Sølvtråd", "rank": 4, "effect": "7 + INT i grunnheling", "kind": "heal", "amount": 7},
	"sun_shard": {"title": "Solskår", "rank": 6, "effect": "Runeangrep · 1d12 + INT i grunnskade", "kind": "attack", "die": 12, "aim": 0},
	"ember_wall": {"title": "Glørmur", "rank": 8, "effect": "+6 grunnforsvar til fronten mot neste angrep", "kind": "ward", "amount": 6},
	"dawn_script": {"title": "Daggrytegn", "rank": 10, "effect": "15 + INT i grunnheling", "kind": "heal", "amount": 15},
}

const Schools = preload("res://game/rune_schools.gd")
static var SPELLS := Schools.catalog(BASE_SPELLS.merged(Resonance.SPELLS))

const BASE_TALENTS := {
	"second_rogue":{"title":"Biklasse · Sniker","kind":"secondary","secondary":"rogue","level":2,"effect":"Gir Blindstøv og dirker. Åpner snikertalenter.","mods":{"lock_tools":1,"lock_rank":1}},
	"second_fighter":{"title":"Biklasse · Kriger","kind":"secondary","secondary":"fighter","level":2,"effect":"Gir Skjoldstøt og 1 mindre straff ved neste angrep. Åpner krigertalenter.","mods":{"follow_up":1}},
	"second_warden":{"title":"Biklasse · Vokter","kind":"secondary","secondary":"warden","level":2,"effect":"Gir Stå vakt og 1 skadevern. Åpner voktertalenter.","mods":{"guard":1}},
	"second_medic":{"title":"Biklasse · Feltlege","kind":"secondary","secondary":"medic","level":2,"effect":"Gir Styrkedrikk og behandling med 3 HP. Åpner feltlegetalenter.","mods":{"field_heal":3}},
	"second_skald":{"title":"Biklasse · Skald","kind":"secondary","secondary":"skald","level":2,"effect":"Gir Opptakt og +1 Diplomati. Åpner skaldetalenter.","mods":{"diplomacy":1}},
	"second_alchemist":{"title":"Biklasse · Alkymist","kind":"secondary","secondary":"alchemist","level":2,"effect":"Gir Frostsalt og +1 Håndverk. Åpner alkymisttalenter.","mods":{"crafting":1}},
	"long_song":{"title":"Langt kvad","kind":"class","build":"skald","effect":"Ett ekstra vers per etappe.","mods":{"supply":1}},
	"clear_voice":{"title":"Klar røst","kind":"class","build":"skald","effect":"+2 kraft til Marsj og Hvilekvad.","mods":{"craft_power":2}},
	"silver_voice":{"title":"Sølvstemme","kind":"class","build":"skald","effect":"+2 Diplomati og +1 Vilje.","mods":{"diplomacy":2,"will":1}},
	"flask_case":{"title":"Flaskebelte","kind":"class","build":"alchemist","effect":"Ett ekstra brygg per etappe.","mods":{"supply":1}},
	"pure_salt":{"title":"Rent salt","kind":"class","build":"alchemist","effect":"+3 kraft til Syrebrygg og Eliksir.","mods":{"craft_power":3}},
	"assayer":{"title":"Prøvestein","kind":"class","build":"alchemist","effect":"+2 Håndverk og +1 Refleks.","mods":{"crafting":2,"reflex":1}},
	"second_ranger":{"title":"Biklasse · Stifinner","kind":"secondary","secondary":"ranger","level":2,"effect":"Gir Isfelle og +1 ved vellykket speiding. Åpner stifinnertalenter.","mods":{"scout_edge":1}},
	"second_runecaster":{"title":"Biklasse · Runekaster","kind":"secondary","secondary":"runecaster","level":2,"effect":"Gir Frostberøring og én valgfri rune. Åpner runekastertalenter.","mods":{}},
	"cliff_blood": {"title":"Fjellpust","kind":"origin","origin":"highland","effect":"+2 HP","mods":{"hp":2}},
	"stone_step": {"title":"Stø fot","kind":"origin","origin":"highland","effect":"+1 Akrobatikk og Standhaftighet","mods":{"acrobatics":1,"fortitude":1}},
	"green_shadow": {"title":"Løvskygge","kind":"origin","origin":"woodland","effect":"+1 Sniking","mods":{"stealth":1}},
	"twig_sign": {"title":"Kvistmerker","kind":"origin","origin":"woodland","effect":"+1 Overlevelse og Oppmerksomhet","mods":{"survival":1,"perception":1}},
	"port_greeting": {"title":"Åpen hånd","kind":"origin","origin":"harbor","effect":"+2 Diplomati","mods":{"diplomacy":2}},
	"dock_balance": {"title":"Bryggefeste","kind":"origin","origin":"harbor","effect":"+1 Refleks og Akrobatikk","mods":{"reflex":1,"acrobatics":1}},
	"powder_reader": {"title":"Støvleser","kind":"origin","origin":"underfolk","effect":"+1 Håndverk og Oppmerksomhet","mods":{"crafting":1,"perception":1}},
	"quiet_stone": {"title":"Bergets ro","kind":"origin","origin":"underfolk","effect":"+1 Vilje","mods":{"will":1}},
	"wetfoot": {"title":"Vassvant","kind":"origin","origin":"marshfolk","effect":"+1 Akrobatikk og Overlevelse","mods":{"acrobatics":1,"survival":1}},
	"herb_memory": {"title":"Myrurter","kind":"origin","origin":"marshfolk","effect":"+1 Medisin og Vilje","mods":{"medicine":1,"will":1}},
	"old_tales": {"title":"Gamle spor","kind":"origin","level":5,"effect":"+2 Oppmerksomhet","mods":{"perception":2}},
	"lasting_stock": {"title":"Seig slekt","kind":"origin","level":9,"effect":"+4 HP","mods":{"hp":4}},

	"ghost_hands": {"title":"Stille hender","kind":"class","build":"rogue","effect":"+1 Fingerferdighet","mods":{"thievery":1}},
	"near_strike": {"title":"Nærhugg","kind":"class","build":"rogue","effect":"+1 våpenskade","mods":{"damage":1}},
	"shadow_return": {"title":"Sporløs retrett","kind":"class","build":"rogue","level":4,"needs":"ghost_hands","effect":"+2 Sniking","mods":{"stealth":2}},
	"precise_arc": {"title":"Presist kutt","kind":"class","build":"fighter","effect":"+1 angrep","mods":{"strike":1}},
	"driving_steel": {"title":"Tungt driv","kind":"class","build":"fighter","effect":"+1 skade og Atletikk","mods":{"damage":1,"athletics":1}},
	"steady_chain": {"title":"Kontrollert serie","kind":"class","build":"fighter","level":4,"needs":"precise_arc","effect":"Neste angrep får 2 mindre straff","mods":{"follow_up":2}},
	"stay_ground": {"title":"Stå imot","kind":"class","build":"warden","effect":"+1 forsvar","mods":{"armor":1}},
	"brace": {"title":"Støttestilling","kind":"class","build":"warden","effect":"Reduserer treffskade med 1","mods":{"guard":1}},
	"unyielding": {"title":"Urokkelig","kind":"class","build":"warden","level":4,"needs":"brace","effect":"Reduserer treffskade med 2 til","mods":{"guard":2}},
	"quick_wrap": {"title":"Rask forbinding","kind":"class","build":"medic","effect":"+2 HP ved behandling","mods":{"heal":2}},
	"second_bag": {"title":"Reserveveske","kind":"class","build":"medic","effect":"Én ekstra behandling per kamp","mods":{"treatments":1}},
	"deep_patch": {"title":"Stans blødningen","kind":"class","build":"medic","level":4,"needs":"quick_wrap","effect":"+3 HP ved behandling","mods":{"heal":3}},
	"sharp_rune": {"title":"Skarpt riss","kind":"class","build":"runecaster","effect":"+1 til runeangrep","mods":{"spell_attack":1}},
	"deep_ember": {"title":"Dyp glød","kind":"class","build":"runecaster","effect":"+2 runeskade","mods":{"spell_damage":2}},
	"cross_sigil": {"title":"Dobbelt vern","kind":"class","build":"runecaster","level":4,"needs":"sharp_rune","effect":"+2 ekstra forsvar fra vernrune","mods":{"ward":2}},
	"brush_route": {"title":"Gjennom krattet","kind":"class","build":"ranger","effect":"+1 Overlevelse og Sniking","mods":{"survival":1,"stealth":1}},
	"first_sign": {"title":"Første tegn","kind":"class","build":"ranger","effect":"+2 Oppmerksomhet","mods":{"perception":2}},
	"clear_warning": {"title":"Tidlig varsel","kind":"class","build":"ranger","level":4,"needs":"first_sign","effect":"+2 Oppmerksomhet og Vilje","mods":{"perception":2,"will":2}},
	"pocket_tools": {"title":"Skjult dirkesett","kind":"class","build":"rogue","effect":"+1 Fingerferdighet og +1 Sniking","mods":{"thievery":1,"stealth":1}},
	"quiet_exit": {"title":"Kjapp retrett","kind":"class","build":"rogue","level":4,"needs":"near_strike","effect":"+2 Refleks og +1 Akrobatikk","mods":{"reflex":2,"acrobatics":1}},
	"high_guard": {"title":"Høy garde","kind":"class","build":"fighter","effect":"+1 forsvar og Standhaftighet","mods":{"armor":1,"fortitude":1}},
	"cliff_breaker": {"title":"Bryt sperringen","kind":"class","build":"fighter","level":4,"needs":"driving_steel","effect":"+2 Atletikk og +1 Standhaftighet","mods":{"athletics":2,"fortitude":1}},
	"sure_watch": {"title":"Våkent skjold","kind":"class","build":"warden","effect":"+2 Oppmerksomhet","mods":{"perception":2}},
	"iron_nerve": {"title":"Jernnerver","kind":"class","build":"warden","level":4,"needs":"stay_ground","effect":"+2 Vilje og +2 HP","mods":{"will":2,"hp":2}},
	"steady_hands": {"title":"Rolige hender","kind":"class","build":"medic","effect":"+2 Medisin, +1 Vilje og +1 HP ved behandling","mods":{"heal":1,"medicine":2,"will":1}},
	"clean_needle": {"title":"Ren nål","kind":"class","build":"medic","level":4,"needs":"second_bag","effect":"+1 HP ved behandling og +1 Refleks","mods":{"heal":1,"reflex":1}},
	"quiet_inscription": {"title":"Stille tegn","kind":"class","build":"runecaster","effect":"+2 Arkanisme","mods":{"arcana":2}},
	"cinder_edge": {"title":"Askeriss","kind":"class","build":"runecaster","level":4,"needs":"deep_ember","effect":"+1 runeskade og +1 runeangrep","mods":{"spell_damage":1,"spell_attack":1}},
	"waymarks": {"title":"Merk stien","kind":"class","build":"ranger","effect":"+2 Håndverk og +1 Overlevelse","mods":{"crafting":2,"survival":1}},
	"brush_ambush": {"title":"Skogbrynet","kind":"class","build":"ranger","level":4,"needs":"brush_route","effect":"+2 Sniking og +1 angrep","mods":{"stealth":2,"strike":1}},
	"grit": {"title":"Stå rustet","kind":"class","level":6,"effect":"+1 forsvar og +3 HP","mods":{"armor":1,"hp":3}},
	"quiet_route": {"title":"Skjermet terreng","kind":"class","level":8,"effect":"+2 Sniking og Overlevelse","mods":{"stealth":2,"survival":2}},
	"stout_heart": {"title":"Fryktløs","kind":"class","level":10,"effect":"+2 Standhaftighet og Vilje","mods":{"fortitude":2,"will":2}},
	"full_force": {"title":"Full kraft","kind":"class","level":6,"effect":"+2 våpenskade","mods":{"damage":2}},
	"hard_drill": {"title":"Hard økt","kind":"class","level":8,"effect":"+2 angrep","mods":{"strike":2}},
	"agile_recovery": {"title":"Klar til nytt slag","kind":"class","level":10,"effect":"Neste angrep får 2 mindre straff","mods":{"follow_up":2}},

	"patient_touch": {"title":"Stødige fingre","kind":"skill","skill":"thievery","rank":1,"effect":"+2 Fingerferdighet","mods":{"thievery":2}},
	"soft_steps": {"title":"Myke såler","kind":"skill","skill":"stealth","rank":1,"effect":"+2 Sniking","mods":{"stealth":2}},
	"safe_landing": {"title":"Trygg landing","kind":"skill","skill":"acrobatics","rank":1,"effect":"+1 Akrobatikk og Refleks","mods":{"acrobatics":1,"reflex":1}},
	"handhold": {"title":"Sikkert grep","kind":"skill","skill":"athletics","rank":1,"effect":"+2 Atletikk","mods":{"athletics":2}},
	"field_triage": {"title":"Enkel feltpleie","kind":"skill","skill":"medicine","rank":1,"effect":"Én medisinsjekk for å lege 3 HP per kamp","mods":{"field_heal":3}},
	"ear_for_echo": {"title":"Øre for ekko","kind":"skill","skill":"perception","rank":1,"effect":"+2 Oppmerksomhet","mods":{"perception":2}},
	"brace_beam": {"title":"Sikre bjelken","kind":"skill","skill":"crafting","rank":1,"effect":"+2 Håndverk","mods":{"crafting":2}},
	"old_tracks": {"title":"Gamle tråkk","kind":"skill","skill":"survival","rank":1,"effect":"+2 Overlevelse","mods":{"survival":2}},
	"speak_first": {"title":"Snakk først","kind":"skill","skill":"diplomacy","rank":1,"effect":"Kan forhandle med vakter","mods":{"parley":1}},
	"read_glyph": {"title":"Les etter glød","kind":"skill","skill":"arcana","rank":1,"effect":"+2 Arkanisme","mods":{"arcana":2}},
	"needle_eye": {"title":"Nåløyet","kind":"skill","level":4,"skill":"thievery","rank":2,"effect":"+1 framdrift ved vellykket dirking","mods":{"lock_progress":1}},
	"steady_pressure": {"title":"Kyndig forbinding","kind":"skill","level":4,"skill":"medicine","rank":2,"effect":"+2 HP ved behandling","mods":{"heal":2}},
	"steady_focus": {"title":"Stø under press","kind":"skill","level":4,"skill":"acrobatics","rank":2,"effect":"+2 Refleks","mods":{"reflex":2}},
	"expert_words": {"title":"Trygg forhandler","kind":"skill","level":4,"skill":"diplomacy","rank":2,"effect":"Kan forhandle med vakter · +2 Diplomati","mods":{"parley":1,"diplomacy":2}},
	"rune_thread": {"title":"Rød tråd","kind":"skill","level":4,"skill":"arcana","rank":2,"effect":"+2 Arkanisme og +1 Vilje","mods":{"arcana":2,"will":1}},
	"early_warning": {"title":"Se uroen","kind":"skill","level":8,"skill":"perception","rank":3,"effect":"Speiding gir en større fordel","mods":{"scout_edge":1}},
	"silent_route": {"title":"Sporløs sti","kind":"skill","level":8,"skill":"stealth","rank":3,"effect":"+3 Sniking","mods":{"stealth":3}},
	"strong_brace": {"title":"Stå støtt","kind":"skill","level":8,"skill":"athletics","rank":3,"effect":"+1 skadevern og +2 Atletikk","mods":{"guard":1,"athletics":2}},
	"forest_route": {"title":"Les terrenget","kind":"skill","level":4,"skill":"survival","rank":2,"effect":"Speiding gir en større fordel","mods":{"scout_edge":1}},

	"rugged": {"title":"Seig","kind":"general","effect":"+4 HP","mods":{"hp":4}},
	"level_head": {"title":"Kaldt hode","kind":"general","effect":"+2 Vilje","mods":{"will":2}},
	"always_ready": {"title":"Alltid klar","kind":"general","effect":"+1 Oppmerksomhet og Refleks","mods":{"perception":1,"reflex":1}},
	"hardy_travel": {"title":"Vant med strabaser","kind":"general","level":7,"effect":"+2 Standhaftighet og +2 HP","mods":{"fortitude":2,"hp":2}},

	"shield_study": {"title":"Skjoldlære","kind":"archetype","effect":"+1 forsvar og skadevern 1","mods":{"armor":1,"guard":1}},
	"trail_study": {"title":"Veiviserlære","kind":"archetype","effect":"+1 Overlevelse og Oppmerksomhet","mods":{"survival":1,"perception":1}},
	"healing_study": {"title":"Feltlæra","kind":"archetype","effect":"Én medisinsjekk for å lege 3 HP per kamp","mods":{"field_heal":3}},
	"lock_study": {"title":"Låselære","kind":"archetype","effect":"Gir dirker og trening i Fingerferdighet","mods":{"lock_tools":1,"lock_rank":1}},
	"shield_master": {"title":"Dekningsvern","kind":"class","level":4,"needs":"shield_study","effect":"Reduserer treffskade med 2","mods":{"guard":2}},
	"trail_master": {"title":"Sikker avstikker","kind":"class","level":4,"needs":"trail_study","effect":"Speiding gir en større fordel","mods":{"scout_edge":1}},
	"healing_master": {"title":"Styrket felthjelp","kind":"class","level":4,"needs":"healing_study","effect":"+3 HP ved behandling","mods":{"heal":3}},
	"lock_master": {"title":"Lås på første forsøk","kind":"class","level":4,"needs":"lock_study","effect":"+1 Fingerferdighet og dobbelt framdrift ved dirking","mods":{"thievery":1,"lock_progress":1}},

	"cold_veins": {"title":"Kulde i blodet","kind":"origin","level":13,"effect":"+2 Standhaftighet og Refleks","mods":{"fortitude":2,"reflex":2}},
	"lorekeeper": {"title":"Minnesang","kind":"origin","level":13,"effect":"+3 Arkanisme og Overlevelse","mods":{"arcana":3,"survival":3}},
	"unyielding_roots": {"title":"Dype røtter","kind":"origin","level":17,"effect":"+8 HP og +2 Vilje","mods":{"hp":8,"will":2}},
	"old_pact": {"title":"Gammel pakt","kind":"origin","level":17,"effect":"Kan forhandle med vakter · +3 Diplomati","mods":{"parley":1,"diplomacy":3}},

	"field_reserves": {"title":"Ekstra forsyninger","kind":"general","level":7,"effect":"+2 Håndverk og Overlevelse","mods":{"crafting":2,"survival":2}},
	"storm_blood": {"title":"Stormsterk","kind":"general","level":11,"effect":"+3 Standhaftighet og +3 HP","mods":{"fortitude":3,"hp":3}},
	"watchful": {"title":"Våken sans","kind":"general","level":11,"effect":"+3 Oppmerksomhet og +1 Refleks","mods":{"perception":3,"reflex":1}},
	"long_march": {"title":"Langmarsj","kind":"general","level":15,"effect":"+4 Overlevelse og +2 Atletikk","mods":{"survival":4,"athletics":2}},
	"resolute": {"title":"Urikkelig sinn","kind":"general","level":19,"effect":"+4 Vilje og +4 HP","mods":{"will":4,"hp":4}},

	"roofwalker": {"title":"På tak og hyller","kind":"skill","level":8,"skill":"acrobatics","rank":3,"effect":"+3 Akrobatikk og +1 Refleks","mods":{"acrobatics":3,"reflex":1}},
	"loadbearer": {"title":"Bærende konstruksjon","kind":"skill","level":8,"skill":"crafting","rank":3,"effect":"+3 Håndverk og +1 skadevern","mods":{"crafting":3,"guard":1}},
	"great_healer": {"title":"Kyndig felthjelper","kind":"skill","level":8,"skill":"medicine","rank":3,"effect":"+3 Medisin og +2 HP ved behandling","mods":{"medicine":3,"heal":2}},
	"stone_breath": {"title":"Underjordiske kart","kind":"skill","level":8,"skill":"arcana","rank":3,"effect":"+3 Arkanisme · speiding gir en større fordel","mods":{"arcana":3,"scout_edge":1}},
	"open_gate": {"title":"Avtale ved porten","kind":"skill","level":8,"skill":"diplomacy","rank":3,"effect":"Kan forhandle med vakter · +3 Diplomati","mods":{"parley":1,"diplomacy":3}},
	"open_any_lock": {"title":"Ingen lås forblir stengt","kind":"skill","level":16,"skill":"thievery","rank":4,"effect":"Gir dirker · +4 Fingerferdighet og +1 dirkeframdrift","mods":{"lock_tools":1,"thievery":4,"lock_progress":1}},
	"legendary_trek": {"title":"Sti uten spor","kind":"skill","level":16,"skill":"survival","rank":4,"effect":"+4 Overlevelse · speiding gir en større fordel","mods":{"survival":4,"scout_edge":1}},
	"legendary_medic": {"title":"Mot alle odds","kind":"skill","level":16,"skill":"medicine","rank":4,"effect":"Felthjelp · +4 Medisin og +4 HP ved behandling","mods":{"field_heal":4,"medicine":4,"heal":4}},
	"legendary_observer": {"title":"Les det usette","kind":"skill","level":16,"skill":"perception","rank":4,"effect":"+4 Oppmerksomhet · speiding gir en større fordel","mods":{"perception":4,"scout_edge":1}},
	"legendary_voice": {"title":"Ord som vender striden","kind":"skill","level":16,"skill":"diplomacy","rank":4,"effect":"Kan forhandle med vakter · +4 Diplomati og Vilje","mods":{"parley":1,"diplomacy":4,"will":4}},
	"trail_blaze": {"title":"Brattstien","kind":"skill","skill":"survival","rank":1,"effect":"+2 Akrobatikk ved vanskelige passasjer","mods":{"acrobatics":2}},
	"quick_measure": {"title":"Korte mål","kind":"skill","skill":"crafting","rank":1,"effect":"+1 Håndverk og +1 Oppmerksomhet","mods":{"crafting":1,"perception":1}},
	"habitual_guard": {"title":"Fast fotfeste","kind":"skill","skill":"athletics","rank":1,"effect":"+1 Atletikk og Standhaftighet","mods":{"athletics":1,"fortitude":1}},
	"quiet_hike": {"title":"Rolig gange","kind":"skill","level":4,"skill":"stealth","rank":2,"effect":"+2 Sniking og +1 Overlevelse","mods":{"stealth":2,"survival":1}},
	"metal_eye": {"title":"Se sprekken","kind":"skill","level":4,"skill":"perception","rank":2,"effect":"+2 Håndverk og Oppmerksomhet","mods":{"crafting":2,"perception":2}},

	"measured_strike": {"title":"Sikkert treff","kind":"class","level":12,"effect":"+2 angrep og +2 våpenskade","mods":{"strike":2,"damage":2}},
	"reactive_defense": {"title":"Vern i vendingen","kind":"class","level":12,"effect":"+2 forsvar og +1 skadevern","mods":{"armor":2,"guard":1}},
	"second_breath": {"title":"Andre pust","kind":"class","level":14,"effect":"+8 HP og +2 Standhaftighet","mods":{"hp":8,"fortitude":2}},
	"exacting_aim": {"title":"Presisjon under press","kind":"class","level":14,"effect":"+2 angrep og 1 mindre straff for gjentatt angrep","mods":{"strike":2,"follow_up":1}},
	"runic_focus": {"title":"Stødig runeform","kind":"class","build":"runecaster","level":12,"effect":"+2 runeangrep og runeskade","mods":{"spell_attack":2,"spell_damage":2}},
	"veilweaver": {"title":"Slørvever","kind":"class","build":"rogue","level":12,"effect":"+4 Sniking og +2 Refleks","mods":{"stealth":4,"reflex":2}},
	"hammerfall": {"title":"Hammerslag","kind":"class","build":"fighter","level":12,"effect":"+3 våpenskade og +2 Atletikk","mods":{"damage":3,"athletics":2}},
	"rampart": {"title":"Levende voll","kind":"class","build":"warden","level":12,"effect":"+2 skadevern og +4 HP","mods":{"guard":2,"hp":4}},
	"field_care": {"title":"Mester ved bålet","kind":"class","build":"medic","level":12,"effect":"+3 Medisin og +4 HP ved behandling","mods":{"medicine":3,"heal":4}},
	"farwatch": {"title":"Langt skue","kind":"class","build":"ranger","level":12,"effect":"+3 Oppmerksomhet · speiding gir en større fordel","mods":{"perception":3,"scout_edge":1}},
	"unbroken_focus": {"title":"Ubrutt konsentrasjon","kind":"class","level":16,"effect":"+3 Vilje og Refleks","mods":{"will":3,"reflex":3}},
	"practiced_campaigner": {"title":"Krigsvant","kind":"class","level":16,"effect":"+3 forsvar og +5 HP","mods":{"armor":3,"hp":5}},
	"clutch_guard": {"title":"Siste vern","kind":"class","level":18,"effect":"+3 skadevern","mods":{"guard":3}},
	"closing_blow": {"title":"Avgjørende slag","kind":"class","level":18,"effect":"+3 angrep og +3 våpenskade","mods":{"strike":3,"damage":3}},
	"unyielding_party": {"title":"Ingen viker","kind":"class","level":20,"effect":"+4 forsvar og +10 HP","mods":{"armor":4,"hp":10}},
	"final_form": {"title":"Fullendt teknikk","kind":"class","level":20,"effect":"+4 til våpen- og runeangrep","mods":{"strike":4,"spell_attack":4}},
}

static var TALENTS := Careers.expand(BASE_TALENTS)
const KIND_LABELS := {"secondary":"Biklasse","style":"Spesialisering","train":"Trent ferdighet","rank":"Økt ferdighetsgrad","attribute":"Egenskapsøkning",
	"ancestry_boost":"Opphavsøkning", "background_boost":"Bakgrunnsøkning", "free_boost":"Fri økning",
	"origin":"Opphavstalent","class":"Klassetalent","skill":"Ferdighetstalent","general":"Alminnelig talent","archetype":"Arketype"}
const TRAINING_KINDS := ["train", "rank", "attribute", "ancestry_boost", "background_boost", "free_boost"]
const BOOST_KINDS := ["attribute", "ancestry_boost", "background_boost", "free_boost"]
const TRAINING_LETTERS := "abcdefghij"
const START_BOOSTS := [
	["ancestry_a", 1, "ancestry_boost"], ["ancestry_b", 1, "ancestry_boost"],
	["background_a", 1, "background_boost"], ["background_b", 1, "background_boost"],
	["start_a", 1, "free_boost"], ["start_b", 1, "free_boost"], ["start_c", 1, "free_boost"], ["start_d", 1, "free_boost"],
]


static func slots_for(member: Dictionary) -> Array:
	var remaster: bool = member.get("creation") == "abc"
	var slots := START_BOOSTS.duplicate() if remaster else []
	for letter: String in TRAINING_LETTERS if remaster else "ab":
		slots.append(["train_" + letter, 1, "train"])
	slots.append_array([["origin_1", 1, "origin"], ["class_1", 1, "class"]])
	var rogue: bool = member.build == "rogue"
	if rogue:
		slots.append(["skill_1", 1, "skill"])
	for level in range(2, LAST_LEVEL + 1):
		if level in [7,20] and Mastery.PATH_EVENTS.has(member.get("path")):
			slots.append(["style_%d" % level, level, "style"])
		if level % 2 == 1 or rogue:
			slots.append(["rank_%d" % level, level, "rank"])
		if level % 5 == 0:
			for suffix in ["", "b", "c", "d"]:
				slots.append(["attribute_%d%s" % [level, suffix], level, "attribute"])
		if level % 4 == 1:
			slots.append(["origin_%d" % level, level, "origin"])
		if level % 4 == 3:
			slots.append(["general_%d" % level, level, "general"])
		if level == 2 and member.get("growth", {}).has("archetype_2"):
			slots.append(["archetype_2", level, "archetype"])
		if level % 2 == 0 or rogue:
			slots.append(["skill_%d" % level, level, "skill"])
		if level % 2 == 0:
			slots.append(["class_%d" % level, level, "class"])
	return slots


static func active_slot(slot: Array, current: Dictionary) -> bool:
	return slot[2] != "train" or TRAINING_LETTERS.find(String(slot[0]).right(1)) < int(current.training_limit)


static func rune_rank(level: int) -> int:
	return clampi(ceili(level / 2.0), 1, 10)


static func resolve(member: Dictionary, level: int, attributes: Dictionary, ranks: Dictionary,
		creation: Dictionary, until := "") -> Dictionary:
	var untrained: int = ranks.values().count(0)
	var result := {"attributes": attributes.duplicate(), "ranks": ranks.duplicate(), "choices": {}, "mods": {},
		"secondary":"", "invested":0, "partial": {}, "creation": creation, "training_limit": mini(untrained, 2)}
	var plan: Dictionary = member.get("growth", {})
	for slot: Array in slots_for(member):
		if slot[0] == until or int(slot[1]) > level:
			break
		var id: Variant = plan.get(slot[0], "")
		if slot[0] == "ancestry_a" and not creation.ancestry.is_empty():
			id = creation.ancestry
		if id is String and not id.is_empty() and restriction(member, slot, id, result).is_empty():
			result.choices[slot[0]] = id
			match String(slot[2]):
				"train", "rank": result.ranks[id] = int(result.ranks[id]) + 1
				"ancestry_boost", "background_boost", "free_boost", "attribute": _boost(result, member, slot, id)
				_:
					var feat: Dictionary = TALENTS[id]
					if feat.kind == "secondary":
						result.secondary = feat.secondary
						result.invested = 1
					elif feat.kind == "class" and feat.get("build") == result.secondary:
						result.invested += 1
					var mods: Dictionary = feat.mods
					add_mods(result.mods, mods)
					if mods.has("lock_rank"):
						result.ranks.thievery = maxi(result.ranks.thievery, mods.lock_rank)
		if creation.has("ancestry") and slot[2] in BOOST_KINDS and slot[1] == 1:
			var additional: int = maxi(0, int(result.attributes.intelligence)) + int(creation.duplicate_training)
			result.training_limit = mini(untrained, 2 + additional)
	return result


static func _boost(result: Dictionary, member: Dictionary, slot: Array, id: String) -> void:
	var legacy: bool = slot[1] <= 10 and member.get("creation") != "abc"
	if not legacy and result.attributes[id] >= 4 and not result.partial.has(id):
		result.partial[id] = true
		return
	result.partial.erase(id)
	result.attributes[id] = int(result.attributes[id]) + 1


static func restriction(member: Dictionary, slot: Array, id: String, current: Dictionary) -> String:
	var kind: String = slot[2]
	match kind:
		"train":
			if not active_slot(slot, current):
				return "Krever en ledig treningsplass"
			return "" if current.ranks.get(id, -1) == 0 else "Krever utrent ferdighet"
		"rank":
			var level: int = slot[1]
			var cap := 4 if level >= 15 else (3 if level >= 7 else (2 if level >= 3 else 1))
			return "" if current.ranks.has(id) and int(current.ranks[id]) < cap else "Høyeste tilgjengelige grad"
		"ancestry_boost", "background_boost", "free_boost", "attribute":
			return _boost_restriction(member, slot, id, current)
	var feat: Dictionary = TALENTS.get(id, {})
	if feat.is_empty() or not feat_fits(slot, feat):
		return "Feil type talent"
	if int(feat.get("level", 1)) > int(slot[1]):
		return "Krever nivå %d" % feat.level
	if feat.get("background", member.get("background")) != member.get("background"):
		return "Krever annen bakgrunn"
	if feat.get("path", member.get("path")) != member.get("path"):
		return "Krever annen klassevei"
	if feat.kind == "secondary":
		if feat.secondary == member.build:
			return "Dette er hovedklassen"
		if not current.get("secondary","").is_empty():
			return "Du har allerede en biklasse"
	if borrowed(member, feat, current):
		if int(feat.level) * 2 > int(slot[1]):
			return "Krever nivå %d" % (int(feat.level) * 2)
	elif feat.get("build", member.build) != member.build or feat.get("origin", member.get("origin")) != member.get("origin"):
		return "Krever annet opphav eller klasse"
	if current.choices.values().has(id):
		return "Allerede valgt"
	if feat.kind == "archetype":
		for taken: String in current.choices.values():
			if TALENTS.get(taken, {}).get("kind") == "archetype":
				return "Du har allerede valgt en arketype"
	if feat.has("excludes") and current.choices.values().has(feat.excludes):
		return "Utelukker " + TALENTS[feat.excludes].title
	if feat.has("needs") and not current.choices.values().has(feat.needs):
		return "Krever " + String(TALENTS[feat.needs].title)
	for skill in feat.get("experts", []):
		if current.ranks.get(skill, 0) < 2:
			return "Krever ekspert · " + EXPERT_NAMES[skill]
	if feat.has("skill") and int(current.ranks.get(feat.skill, 0)) < int(feat.rank):
		return "Krever " + RANK_NAMES[feat.rank]
	return ""


# Only event talents are portable. Bonuses tied to a particular kit or
# primary class feature do not automatically transfer to a second class.
static func borrowed(member: Dictionary, feat: Dictionary, current: Dictionary) -> bool:
	return feat.get("kind") == "class" and feat.has("ability") and feat.has("build") \
		and feat.build != member.build and feat.build == current.get("secondary","")


static func feat_fits(slot: Array, feat: Dictionary) -> bool:
	if feat.kind == "style":
		return slot[2] == "style" and feat.level == slot[1]
	return feat.kind == slot[2] or (slot[2] == "class" and slot[1] >= 2 and feat.kind in ["archetype","secondary"])


static func _boost_restriction(member: Dictionary, slot: Array, id: String, current: Dictionary) -> String:
	if not current.attributes.has(id):
		return "Ukjent egenskap"
	var slot_id: String = slot[0]
	var level: int = slot[1]
	var creation: Dictionary = current.creation
	if slot_id == "ancestry_a" and not creation.ancestry.is_empty() and id != creation.ancestry:
		return "Opphavet gir en annen økning"
	if slot_id == "background_a" and not creation.background.is_empty() and not creation.background.has(id):
		return "Bakgrunnen gir en annen økning"
	var group := slot_id.get_slice("_", 0) + "_"
	if level > 1:
		group += str(level)
	for chosen: String in current.choices:
		if chosen.begins_with(group) and current.choices[chosen] == id:
			return "Allerede økt i dette trinnet"
	if level == 1 and current.attributes[id] >= 4:
		return "Maks +4 ved start"
	if level > 1 and level <= 10 and member.get("creation") != "abc" and current.attributes[id] >= 5:
		return "Maks +5 med tidligere byggeregler"
	return ""


static func add_mods(target: Dictionary, mods: Dictionary) -> void:
	for key: String in mods:
		target[key] = int(target.get(key, 0)) + int(mods[key])
