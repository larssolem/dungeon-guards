extends "res://game/tactics_panel.gd"

signal closed(apply: bool)

const Discipline = preload("res://game/discipline.gd")
const Techniques = preload("res://game/techniques.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Characters = preload("res://game/characters.gd")
const Expedition = preload("res://game/expedition.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Loot = preload("res://game/loot.gd")
const Examples = preload("res://game/build_examples.gd")
const Search = preload("res://game/build_search.gd")
const Arena = preload("res://game/training_arena.gd")
const PerformanceTable = preload("res://game/performance_table.gd")
const Options = preload("res://game/build_options.gd")
const Language = preload("res://game/language.gd")
const PAGES := ["Kampregler", "Gruppeplan", "Lagrede oppsett", "Treningsarena"]

var party: Array
var plan: Dictionary
var presets: Dictionary
var save_library: Callable
var stock: Dictionary
var sigils: Array
var level: int
var training: Array
var route: String
var member := 0
var _page := 0
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _message: Label
var _input: LineEdit
var _confirm := ""
var _count := 100
var prestige := 0
var _test_prestige := -1
var _test_level := 0
var _test_trial := ""
var _test_curses := []
var _reference: Variant = ""
var _another: Variant = ""
var _inspect_slot := ""
var _replacement := ""
var _variant := []
var _variant_title := ""
var _jobs: Array[Arena] = []
var _progress: ProgressBar
var _search: Search
var _finalists := []
var _solo := false
var _locks := {}
var _profile_key := "pack"
var _objective := "bosses"
var _forecast := "gem"
var _results := []
var _labels := []


func _ready() -> void:
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Art.backdrop(self)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	add_child(margin)
	var page := _stack(margin)
	var header := _row(page)
	header.add_child(Art.glyph("compass", 36))
	_label(header, "Taktikk og oppsett", 30, Art.TEXT).size_flags_horizontal = SIZE_EXPAND_FILL
	var picker := Language.picker(header)
	if sound:
		sound.add_controls(picker)
	_button(header, "Forkast endringer", func(): closed.emit(false))
	_button(header, "Til figurverkstedet", func(): closed.emit(true)).icon = Art.icon("back")
	var tabs := _row(page)
	for i in range(PAGES.size()):
		var tab := _button(tabs, PAGES[i], _switch.bind(i))
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.icon = Art.icon(["fight","party","book","victory"][i])
		_tabs.append(tab)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	page.add_child(_scroll)
	_body = _stack(_scroll)
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	page.add_child(Art.new("rule"))
	_message = _note(page, "")
	_switch(0 if not party.is_empty() else 2)


func _switch(index: int) -> void:
	_search = null
	if index != 3:
		_finalists.clear()
	if not _jobs.is_empty():
		_results.clear()
	_jobs.clear()
	set_process(false)
	if index != 3:
		_results.clear()
	_page = index
	_scroll.scroll_vertical = 0
	_confirm = ""
	_refresh()


func _refresh() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	for i in range(_tabs.size()):
		_tabs[i].disabled = party.is_empty() and i != 2
		Art.tab(_tabs[i], _page == i)
	_message.text = "Endringer følger utkastet. Lagre gruppa i figurverkstedet for å ta dem i bruk."
	match _page:
		0: _combat()
		1: _group()
		2: _library()
		3: _arena()


func _solo_label(value: String) -> String:
	var prefix: String = party[member].name + " · "
	return prefix + tr(value.trim_prefix(prefix)) if value.begins_with(prefix) else tr(value)


func _combat() -> void:
	var members := _row(_body)
	for i in range(party.size()):
		var hero: Dictionary = party[i]
		var tab := _button(members, hero.name, _pick_member.bind(i))
		tab.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tab.tooltip_text = hero.name
		Art.tab(tab, i == member)
	var actor: Dictionary = party[member]
	var sheet := Expedition.stats(actor.build, Options.LAST_LEVEL, training, actor.background, actor, prestige)
	var actions := {}
	for key in ["double","heavy","open","cover","channel","bind","cleanse","taunt"]:
		actions[key] = Tactics.ACTIONS[key]
	actions.merge(Tactics.Status.ORDERS)
	for id in Characters.Prestige.plan(actor):
		actions["ascend_"+id] = "P · "+Characters.Prestige.CLASSES[id].title
	actions.release = Discipline.MOVES[actor.build][0]
	if sheet.invested >= 2 and not sheet.secondary.is_empty():
		actions.hybrid = "Hybrid · " + Discipline.MOVES[sheet.secondary][0]
	for key in Tactics.CLASS_ACTIONS.get(actor.build,[]):
		actions[key] = Tactics.ACTIONS[key]
	if sheet.powers.has("breach"):
		actions.breach = Tactics.ACTIONS.breach
	if sheet.heal > 0:
		actions.treat = Tactics.ACTIONS.treat
	for spell in sheet.spells:
		var kind: String = Options.SPELLS[spell].kind
		actions[kind] = Tactics.ACTIONS[kind]
		actions[spell] = Options.SPELLS[spell].title
		var cost: int = Options.SPELLS[spell].get("cost",0)
		if cost:
			actions[spell] += " · −%d" % cost
	if not actor.has("rules"):
		actor.rules = []
	_label(_body, "Prioritet i kamp", 22, Art.INK)
	_note(_body, "Første mulige regel styrer turen. Et våpenvalg hopper over behandling og runer. Uten treff brukes Samspill.")
	if actor.build == "skald":
		_note(_body, "%d vers per etappe · Marsj gir +2 på to angrep og ekstra skade til neste allierte. Hvilekvad helbreder hele laget." % sheet.supply)
	elif actor.build == "alchemist":
		_note(_body, "%d brygg per etappe · Syrebrygg senker forsvar og gir skade ved rundeslutt. Eliksir helbreder én figur." % sheet.supply)
	if Tactics.CLASS_ACTIONS.has(actor.build):
		_note(_body, "Bruker ett angrep. Uten regel eller valgt manøver prioriteres heling ved halv HP, ellers støtte i første runde. Velg Dobbeltangrep som siste regel for å spare resten.")
	_note(_body,"Kombiner parenteser ovenfra. Ikke snur ett vilkår. Forrige kampregel og rotasjon starter på nytt i hver kamp.")
	if actor.rules.is_empty():
		var samples := _row(_body)
		_button(samples,"Mal · beskytt fronten",_template.bind(actor,"cover"))
		_button(samples,"Mal · avslutt med kraftslag",_template.bind(actor,"heavy"))
		if actions.has("arc_flash"):
			_button(samples,"Mal · Våt og Lynspyd",_template.bind(actor,"arc_flash"))
	_rules(actor.rules, actions, false)
	var profile_box := _card()
	var profile_bar := _row(profile_box)
	_menu(profile_bar,Tactics.Orders.PROFILES,_profile_key,func(id): _profile_key = id)
	_button(profile_bar,"Lagre reglene som profil",func():
		if not actor.has("profiles"):
			actor.profiles = {}
		actor.profiles[_profile_key] = {"rules":actor.rules.duplicate(true),"targeting":actor.get("targeting","")}
		_refresh()).disabled = actor.rules.is_empty()
	if actor.build == "medic" and actor.rules.is_empty():
		_button(profile_bar,"Feltlege · sju regler",func(): actor.rules = Tactics.Orders.MEDIC.duplicate(true); _refresh())
	if actor.rules.is_empty() and actor.build != "medic":
		_button(profile_bar,"Åpning · Lynspyd" if actions.has("arc_flash") else "Åpning · Gjennombløt",_opener.bind(actor,actions.has("arc_flash")))
	_note(profile_box,"Første aktive profil erstatter standardreglene. Bruk På kamprunde for åpningssekvenser og Vent til figur har handlet for samspill. Neste regel er reserve.")
	_note(profile_box,"Vent som første vilkår flytter turen etter en levende alliert. Ved sirkel eller fravær prøves neste regel.")
	for key in actor.get("profiles",{}):
		var slot := _row(profile_box)
		_label(slot,Tactics.Orders.PROFILES[key])
		_button(slot,"Hent til utkast",func():
			actor.rules = actor.profiles[key].rules.duplicate(true)
			actor.targeting = actor.profiles[key].targeting
			_refresh())
		_button(slot,"Fjern",func(): actor.profiles.erase(key); _refresh())
	var discipline := _card()
	_note(discipline,"Gjennombløt varer 2 runder. Neste lyntreff gir 75 % ekstra skade og bruker Våt. Elementstein overstyrer runens type. Kontroll gir kontrollvern i 3 runder. Konsentrasjon brytes ved skade.")
	var branch := _row(discipline)
	_label(branch,"Prestisje · én bruk per klasse per kamp")
	_menu(branch,{"force":"Kraft · +50 % styrke","guard":"Ly · gruppeskjold"},actor.get("ascend_branch","force"),func(id): actor.ascend_branch = id)
	_label(discipline,"Nivå 5 · " + actions.release,18,Art.INK)
	_note(discipline,Discipline.MOVES[actor.build][1])
	_note(discipline,"Klasseevner koster 2 kraft og erstatter ett av to angrep. Første treff, heling, vern, brudd eller forsyning per runde gir 1 kraft. Maks 4 per figur. Kraft varer hele etappen.")
	if actions.has("hybrid"):
		_note(discipline,actions.hybrid + " · " + Discipline.MOVES[sheet.secondary][1] + " · +1 åpning")
	var paths := _row(discipline)
	_menu(paths,Discipline.FOCUS,actor.get("gain_mode","steady"),func(id): actor.gain_mode = id)
	_label(paths,"Nivå 12")
	_menu(paths,Discipline.BRANCHES,actor.get("branch","force"),func(id): actor.branch = id)
	_button(discipline,"Legg til klasseevne først",_add_skill.bind(actor,"release"))
	if actions.has("hybrid"):
		_button(discipline,"Legg til hybrid først",_add_skill.bind(actor,"hybrid"))
	var targeting := _row(_card())
	_label(targeting,"Angrepsmål")
	_menu(targeting,Tactics.TARGETS,actor.get("targeting",""),func(id): actor.targeting = id)
	_label(targeting,"Prioriter heling")
	_menu(targeting,Tactics.PATIENTS,actor.get("patient",""),func(id): actor.patient = id)
	var limits := _row(_card())
	_label(limits,"Spar resonans utenfor bosskamp")
	_number(limits,actor.get("reserve",0),0,Options.Resonance.CAP,"",func(n): actor.reserve = n)
	_check(limits,"Dobbeltangrep når ingen regel passer",actor,"strict")
	_note(_body,"Bind og Rens erstatter det andre angrepet. Bind stopper målets handlinger denne runden. Rens fjerner brann fra hele gruppa.")
	var fallback := "Dobbeltangrep"
	if Tactics.CLASS_ACTIONS.has(actor.build):
		fallback = Characters.SIGNATURES[actor.build].title
	var hint: Dictionary = Tactics.MOVES.get(actor.get("move"), {"title":fallback})
	_label(_body, "Standardvalg · " + hint.title, 17, Art.JADE)
	_note(_body, "Heling følger den valgte HP-betingelsen og krever minst 3 tapte HP. Uten et bestemt mål velges den som mangler flest HP.")
	_note(_body, "Gruppa starter etappen med 1 av 3 resonans når noen har en resonansrune. En kombinasjon gir 1. Bygg resonans erstatter andre angrep og hoppes over ved fullt lager.")
	if not sheet.spells.is_empty():
		_note(_body, "Velg en bestemt rune eller bruk første ledige rune av valgt type.")

	var line := _row(_card())
	_label(line, "Plassering")
	_menu(line, Options.Mastery.FORMATIONS, actor.get("position","auto"), func(id): actor.position = id)
	_note(_body, "Fremst tar angrep først. Flanke gir +1 angrep og −2 forsvar. Bakre rekke gir +1 forsvar og −1 nærkamp.")
	if not actor.get("technique","").is_empty():
		var timing := _row(_card())
		_label(timing, "Bruk klasseteknikk")
		_menu(timing, Tactics.TIMING, actor.get("timing","hit"), func(id): actor.timing = id)
		_note(_body, "Brukes én gang per kamp, på første treff som passer.")
	if not sheet.secondary.is_empty():
		var timing := _row(_card())
		_label(timing, "Ekstra teknikk · " + Techniques.ALL[sheet.secondary_technique].title)
		_menu(timing, Tactics.TIMING, actor.get("secondary_timing","hit"), func(id): actor.secondary_timing = id)
		_note(_body, "Én teknikk per treff. Hovedklassen har prioritet når begge er klare.")
	var reactions := {}
	for key in Tactics.REACTIONS:
		if sheet.powers.has(key) or key == "hold":
			reactions[key] = Tactics.REACTIONS[key]
	if reactions.size() > 1 or actor.has("reactions"):
		_label(_body, "Reaksjoner", 22, Art.INK)
		_note(_body, "Én reaksjon per runde. Samme reaksjon fra klassevei og talent gir én ekstra. Tom liste gir automatisk bruk. Med regler spares reaksjonen uten treff. Valg i planen aktiveres når du når nivået.")
		if not actor.has("reactions"):
			actor.reactions = []
		if reactions.has("interrupt") and actor.reactions.is_empty():
			_button(_body,"Mal · avbryt bossen",func():
				actor.reactions = [{"scope":"boss","when":"always","limit":1,"action":"interrupt"}]
				_refresh())
		_rules(actor.reactions, reactions, false, true)


func _template(actor: Dictionary, action: String) -> void:
	var condition: String = {"cover":"front","heavy":"foe","arc_flash":"wet"}[action]
	if action == "arc_flash":
		actor.targeting = "wet"
	actor.rules = [{"scope":"any","when":condition,"limit":60 if action=="cover" else 30,"action":action},
		{"scope":"any","when":"always","limit":1,"action":"double"}]
	_refresh()


func _opener(actor: Dictionary, lightning: bool) -> void:
	actor.targeting = "wet" if lightning else ""
	actor.rules = [{"scope":"any","when":"exact","limit":1,"action":"arc_flash" if lightning else "drench"}]
	if lightning:
		actor.rules[0].merge({"join":"and","when2":"wet","limit2":1})
	else:
		actor.rules[0].merge({"join":"and","when2":"immune_lightning","negate2":true,"limit2":1})
	actor.rules.append({"scope":"any","when":"exact","limit":1,"action":"double"})
	_refresh()


func _add_skill(actor: Dictionary, id: String) -> void:
	Tactics.prepend_rule(actor.rules,{"scope":"any","when":"charge","limit":2,"action":id})
	_refresh()


func _pick_member(index: int) -> void:
	member = index
	_refresh()


func _group() -> void:
	_label(_body, "Valg ved avreise", 22, Art.INK)
	var row := _row(_card())
	_label(row, "Standardrute")
	_menu(row, {"careful":"Forsiktig","bold":"Dristig"}, plan.tactic, func(id): plan.tactic = id)
	_label(row, "Mål i fiendeflokker")
	_menu(row, Tactics.FOCUS, plan.focus, func(id): plan.focus = id)
	_note(_body,"Farlige evner prioriterer Bryt rytmen, Forbannelse, Gjennomtrenging og Blodspor. Leder først gjelder i Krigsråd.")
	var shrine := _row(_card())
	_label(shrine,"Helligdom · velg heling ved gruppehelse ≤")
	_number(shrine,plan.get("shrine",0),0,100,"%",func(n): plan.shrine = n)
	_label(shrine,"Ellers gull ved seier · 0 slår av")
	var chest := _row(_card())
	_label(chest,"Felle · åpne kista ved gruppehelse over")
	_number(chest,plan.get("trap",0),0,100,"%",func(n): plan.trap = n)
	_label(chest,"0 slår av · 3 HP per levende figur for 12 gull ved seier")
	var cooperation := _card()
	var link := _row(cooperation)
	_label(link,"Tre figurer i samme runde")
	_menu(link,Discipline.CHAINS,plan.get("chain",""),func(id): plan.chain = id)
	_note(cooperation,"Tre ulike figurer som får kraft i samme runde utløser ekstra skade til en alliert, skjold til alle eller kraft og åpninger.")
	var policy := _row(cooperation)
	_label(policy,"Krise ved gruppehelse ≤")
	_number(policy,plan.get("crisis",45),1,99,"%",func(n): plan.crisis = n)
	_label(policy,"Resonans før boss per etappe")
	_number(policy,plan.get("spending",0),0,20,"",func(n): plan.spending = n)
	_note(cooperation,"0 gir fri bruk. Krise har førsteprioritet ved lav helse, brann og gift. Offensiv gjelder mot boss, varsler, ledere og støttefiender. Ellers gjelder innsparing.")
	var challenge := _card()
	var difficulty := _row(challenge)
	_label(difficulty,"Dybde")
	_number(difficulty,plan.get("depth",0),0,12,"",func(n): plan.depth = n)
	_note(challenge,"0 er vanlig. Hvert trinn gir fiendene 6 % mer HP. Angrep og skade øker hvert andre trinn, forsvar hvert tredje. Fra 2 sprer første fiende gift, fra 6 alle. Boss gir 1 dybdeskår på trinn 1 og ett ekstra hvert tredje trinn.")
	_note(challenge,"Fra dybde 9 sender bossen ut en giftbølge annenhver runde. Rens, skjold og Sølvblad beskytter mot gift.")
	var rest := _row(_card())
	_label(rest, "Retrett etter etappen ved samlet HP ≤")
	_number(rest, plan.retreat, 0, 99, "%", func(n): plan.retreat = n)
	_label(rest, "0 % slår av retrett. Funn beholdes.", 14, Art.MUTED)
	_label(_body, "Rutevalg i dungeons", 22, Art.INK)
	_note(_body, "Første treff ved starten av etappen erstatter standardruta. Dristig tar bevoktede omveier. Forsiktig prøver å unngå patruljen.")
	_rules(plan.routes, Tactics.ROUTES, true)
	var trial := _row(_card())
	_label(trial, "Dungeon-prøve")
	_menu(trial, Options.Mastery.TRIALS, plan.get("trial","normal"), _change_trial)
	_trial_details(plan.get("trial","normal"))
	_curse_options(false)


func _trial_details(id: String) -> void:
	_note(_body, Options.Mastery.TRIAL_INFO[id])
	if id == "citadel":
		for line in Expedition.Field.GUIDE:
			_note(_body,line)
	if id == "command":
		for info: Array in Expedition.Bestiary.COMMANDS.values():
			_note(_body,info[0] + " · " + info[1])


func _curse_options(testing: bool) -> void:
	var selected: Array = _test_curses if testing else plan.get("curses",[])
	var danger := Tactics.danger(selected)
	var box := _card()
	_label(box,"Forbannelser · Fare %d av 6" % danger,18,Art.INK)
	var row := _row(box)
	for id in Tactics.CURSES:
		var entry: Array = Tactics.CURSES[id]
		var button := CheckBox.new()
		button.text = "%s  +%d" % [entry[0],entry[1]]
		button.tooltip_text = entry[2]
		button.button_pressed = selected.has(id)
		button.toggled.connect(_toggle_curse.bind(id,testing))
		row.add_child(button)
		if selected.has(id):
			_note(box,entry[0] + " · " + entry[2])
	if danger:
		var trial: String = _test_trial if testing else plan.get("trial","normal")
		var pressure := Tactics.pressure(danger,trial)
		_note(box,"Fiender får +%d %% HP, +%d skade og +%d på angrep og forsvar." % [10*danger,danger,pressure])
		_note(box,"Seier gir +%d gull per vanlig etappe. Bossen gir +%d gull og %d ekstra stjernesteiner." % [
			Tactics.curse_gold(danger,trial,false),Tactics.curse_gold(danger,trial,true),floori(danger / 2.0)])
	else:
		_note(box,"Kombiner forbannelser for mer gull og ekstra stjernesteiner fra bossen.")


func _toggle_curse(enabled: bool, id: String, testing: bool) -> void:
	var selected: Array = (_test_curses if testing else plan.get("curses",[])).duplicate()
	if enabled:
		selected.append(id)
	else:
		selected.erase(id)
	if testing:
		_test_curses = Tactics.curses(selected)
	else:
		plan.curses = Tactics.curses(selected)
		_test_trial = ""
	_clear_results()


func _change_trial(id: String) -> void:
	plan.trial = id
	_test_trial = ""
	_clear_results()


func _rules(rules: Array, actions: Dictionary, route_rule: bool, reaction := false) -> void:
	var conditions := Tactics.CONDITIONS.duplicate()
	if not actions.has("march") and not actions.has("acid") and not rules.any(func(rule): return rule.when == "supply" or rule.get("when2") == "supply" or rule.has("groups")):
		conditions.erase("supply")
	if route_rule or reaction:
		var valid := Tactics.REACTION_TESTS if reaction else Tactics.ROUTE_CONDITIONS
		for key in conditions.keys():
			if key not in valid:
				conditions.erase(key)
	for i in range(rules.size()):
		var rule: Dictionary = rules[i]
		var block := _card()
		var row := _row(block)
		_label(row, "%02d" % (i + 1), 18, Art.INK)
		_menu(row, Tactics.ROUTE_SCOPES if route_rule else Tactics.SCOPES, rule.scope,
			func(id): rule.scope = id)
		_condition_field(row,conditions,rule,"")
		_label(row, "→", 16, Art.JADE)
		var choices := actions.duplicate()
		if not choices.has(rule.action):
			choices[rule.action] = Tactics.REACTIONS[rule.action] if reaction else Tactics.ACTIONS.get(rule.action, Options.SPELLS.get(rule.action, {}).get("title", ""))
			if rule.action.begins_with("ascend_"):
				choices[rule.action] = "P · "+Characters.Prestige.CLASSES[rule.action.trim_prefix("ascend_")].title
			_note(block, "Handlingen er ikke tilgjengelig med dette utstyret og hoppes over.").add_theme_color_override("font_color", Art.ALERT)
		_menu(row, choices, rule.action, _action.bind(rule))
		_button(row, "↑", _move.bind(rules, i, -1)).disabled = i == 0
		_button(row, "↓", _move.bind(rules, i, 1)).disabled = i == rules.size() - 1
		_button(row, "Fjern", _move.bind(rules, i, 0))
		var extra := _row(block)
		_label(extra, "Vilkår", 14, Art.MUTED)
		_menu(extra,Tactics.JOINS,rule.get("join",""),_join.bind(rule,route_rule))
		if rule.has("join"):
			_condition_field(extra,conditions,rule,"2")
		_button(extra,"+ Parentes",_add_group.bind(rule))
		_nested(block,rule,conditions,route_rule,1)
		if i < rules.size()-1 and rule.when == "always" and rule.scope == "any" and rule.action in ["double","heavy","open","cover"] and not rule.get("negate",false) and not rule.has("budget") and not rule.has("join") and not rule.has("groups") and not rule.has("posture"):
			_note(block,"Reglene under kan aldri nås.").add_theme_color_override("font_color",Art.ALERT)
		if not route_rule and not reaction:
			var budget := _row(block)
			_menu(budget,Discipline.POSTURES,rule.get("posture",""),func(id): rule.posture = id)
			_label(budget,"Bruksgrense",14,Art.MUTED)
			_menu(budget,Tactics.BUDGETS,rule.get("budget",""),_budget.bind(rule))
			if rule.has("budget"):
				_number(budget,rule.uses,1,99,"",func(n): rule.uses = n)
			if rule.action in ["heal","elixir","treat","strong_heal","rescue"] or Options.SPELLS.get(rule.action,{}).get("kind") == "heal":
				_label(budget,"Hel mål",14,Art.MUTED)
				_menu(budget,Tactics.PATIENTS,rule.get("patient",""),func(id): rule.patient = id)
	var tools := _row(_body)
	_button(tools, "+ Legg til regel", _add_rule.bind(rules, route_rule, actions.keys()[0] if reaction else ""))
	if rules.is_empty() and not reaction:
		_button(tools, "Prøv et eksempel", _example.bind(rules, actions, route_rule))
		if not route_rule:
			_button(tools,"Mot Krigsråd",_counter_orders.bind(rules,actions))
			_button(tools,"Mot Glødborgen",_counter_citadel.bind(rules))
			var costs := actions.keys().filter(func(id): return Options.SPELLS.get(id,{}).has("cost"))
			if not costs.is_empty():
				_button(tools, "Spar til bossen", _reserve.bind(rules,costs,actions))


func _counter_citadel(rules: Array) -> void:
	party[member].targeting = "support"
	rules.append({"scope":"boss","when":"burning","limit":1,"action":"cleanse"})
	rules.append({"scope":"normal","when":"support","limit":1,"join":"and","when2":"bound","negate2":true,
		"limit2":1,"action":"bind","budget":"fight","uses":1})
	rules.append({"scope":"any","when":"slot1","limit":45,"join":"or","when2":"team","limit2":55,
		"groups":[{"link":"and","when":"exposed","limit":1}],"action":"cover"})
	_refresh()


func _counter_orders(rules: Array, actions: Dictionary) -> void:
	if actions.has("hush"):
		rules.append({"scope":"any","when":"warning","limit":1,"join":"and","when2":"resonance","limit2":2,"action":"hush"})
	if actions.has("acid") or actions.has("breach"):
		rules.append({"scope":"any","when":"banner","limit":1,"action":"acid" if actions.has("acid") else "breach"})
	rules.append({"scope":"any","when":"drain","limit":1,"join":"and","when2":"exposed","limit2":1,
		"action":"ward" if actions.has("ward") else "cover"})
	rules.append({"scope":"any","when":"leader","limit":1,"join":"and","when2":"first","limit2":1,"action":"heavy"})
	rules.append({"scope":"any","when":"warning","limit":1,"join":"and","when2":"exposed","limit2":1,
		"action":"ward" if actions.has("ward") else "cover"})
	_refresh()


func _reserve(rules: Array, costs: Array, actions: Dictionary) -> void:
	# Interrupt a warning before other spells can empty the shared pool.
	if costs.has("hush"):
		costs.erase("hush")
		costs.push_front("hush")
	for id in costs:
		var rune: Dictionary = Options.SPELLS[id]
		var condition := "warning" if rune.has("silence") else "resonance"
		rules.append({"scope":"boss","when":condition,"limit":rune.cost,"action":id})
	for id in actions:
		if Options.SPELLS.get(id,{}).has("gain"):
			rules.append({"scope":"any","when":"charging","limit":3,"action":id})
	rules.append({"scope":"any","when":"charging","limit":3,"action":"channel"})
	rules.append({"scope":"any","when":"always","limit":50,"action":"double"})
	_refresh()


func _add_rule(rules: Array, route_rule: bool, reaction := "") -> void:
	if not reaction.is_empty():
		rules.append({"scope":"any","when":"always","limit":50,"action":reaction})
		_refresh()
		_scroll.set_deferred("scroll_vertical", 100000)
		return
	rules.append({"scope":"any", "when":"team" if route_rule else "foe", "limit":50,
		"action":"careful" if route_rule else "heavy"})
	_refresh()
	_scroll.set_deferred("scroll_vertical", 100000)


func _example(rules: Array, actions: Dictionary, route_rule: bool) -> void:
	if route_rule:
		rules.append({"scope":"any","when":"team","limit":65,"action":"careful"})
		rules.append({"scope":"normal","when":"always","limit":50,"action":"bold"})
	else:
		if actions.has("heal") or actions.has("treat"):
			rules.append({"scope":"any","when":"ally","limit":60,"action":"heal" if actions.has("heal") else "treat"})
		rules.append({"scope":"any","when":"stage","limit":4,"action":"double"})
		rules.append({"scope":"any","when":"always","limit":50,"action":"heavy"})
	_refresh()


func _check(row: Control, text: String, source: Dictionary, key: String) -> void:
	var box := CheckBox.new()
	box.text = text
	box.button_pressed = source.get(key,false)
	box.toggled.connect(func(enabled):
		if enabled:
			source[key] = true
		else:
			source.erase(key))
	row.add_child(box)


func _budget(id: String, rule: Dictionary) -> void:
	if id == "":
		rule.erase("budget")
		rule.erase("uses")
	else:
		rule.budget = id
		rule.uses = rule.get("uses",1)
	_refresh()


func _add_group(rule: Dictionary) -> void:
	if not rule.has("groups"):
		rule.groups = []
	rule.groups.append({"link":"and","when":"team","limit":60})
	_refresh()


func _remove_group(rule: Dictionary, group: Dictionary) -> void:
	for i in range(rule.groups.size()):
		if is_same(rule.groups[i],group):
			rule.groups.remove_at(i)
			break
	if rule.groups.is_empty():
		rule.erase("groups")
	_refresh()


func _nested(block: Control, node: Dictionary, conditions: Dictionary, route_rule: bool, depth: int) -> void:
	for group: Dictionary in node.get("groups",[]):
		var part := _row(block)
		_label(part,str(depth),13,Art.MUTED)
		_menu(part,{"and":"Og (","or":"Eller ("},group.link,func(id): group.link = id)
		_condition_field(part,conditions,group,"")
		_menu(part,Tactics.JOINS,group.get("join",""),_join.bind(group,route_rule))
		if group.has("join"):
			_condition_field(part,conditions,group,"2")
		_button(part,"+ ( )",_add_group.bind(group))
		_button(part,"×",_remove_group.bind(node,group))
		_nested(block,group,conditions,route_rule,depth+1)
		if group.has("groups"):
			_label(block,"↳ "+str(depth)+" )",13,Art.MUTED)


func _condition_field(row: HBoxContainer, conditions: Dictionary, rule: Dictionary, suffix: String) -> void:
	var id: String = rule["when" + suffix]
	var key := "limit" + suffix
	_check(row,"Ikke",rule,"negate"+suffix)
	_menu(row,conditions,id,_condition.bind(rule,suffix))
	if id.begins_with("timer_") or id in ["acted","stage","resonance","charging","supply","round","previous","exact","cycle","phase","charge","after","threatened","links","down","hurt","infected","low_power"] or id in Tactics.PERCENT:
		_number(row,rule[key],1,Tactics.limit_for(id),"%" if id in Tactics.PERCENT else "",func(n): rule[key] = n)


func _join(id: String, rule: Dictionary, route: bool) -> void:
	if id.is_empty():
		for key in ["join","when2","limit2","negate2"]:
			rule.erase(key)
	else:
		rule.join = id
		if not rule.has("when2"):
			rule.when2 = "team" if rule.when in ["stage","first"] else ("stage" if route else "first")
			rule.limit2 = 4 if rule.when2 == "stage" else 50
	_refresh()


func _condition(id: String, rule: Dictionary, suffix := "") -> void:
	rule["when" + suffix] = id
	rule["limit" + suffix] = 4 if id == "stage" else (2 if id in ["resonance","charging","supply","round","previous","exact","cycle","phase","charge","after","threatened","links","down","hurt","infected","low_power"] else 50)
	_refresh()


func _action(id: String, rule: Dictionary) -> void:
	rule.action = id
	rule.erase("patient")
	_refresh()


func _move(rules: Array, index: int, direction: int) -> void:
	var rule: Dictionary = rules.pop_at(index)
	if direction:
		rules.insert(index + direction, rule)
	_refresh()


func _fits(members: Array) -> bool:
	return not members.is_empty() and members.all(Characters.creation_complete) and Loot.fits({"stock":stock,"sigils":sigils}, members)


func _library() -> void:
	_label(_body, "Lagre hele utkastet", 22, Art.INK)
	_note(_body, "Navngitte oppsett lagres med en gang. De husker figurer, utstyr, segl, kampregler og gruppeplan. De reserverer ingen gjenstander.")
	var row := _row(_card())
	_input = LineEdit.new()
	_input.max_length = 32
	_input.placeholder_text = "Navn på oppsett"
	_input.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(_input)
	_button(row, "Lagre nytt oppsett", _save_new).disabled = not _fits(party)
	if party.is_empty():
		_message.text = "Fullfør gruppa i figurverkstedet eller hent et lagret oppsett."
	if not presets.is_empty():
		_note(_body,"Rutene lagres straks. Ved avreise byttes magisk utstyr etter plass i gruppa og beholdes etter turen. Mangler en del, beholdes dagens utstyr.")
	for id: String in presets:
		var entry: Dictionary = presets[id]
		var block := _card()
		var line := _row(block)
		var title := _label(line, id, 18, Art.TEXT)
		title.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_label(line, Tactics.ROUTES[entry.plan.tactic], 15, Art.JADE)
		var valid := _fits(entry.party)
		_button(line, "Hent til utkast", _load_preset.bind(id)).disabled = not valid
		_button(line, "Bekreft erstatning" if _confirm == "+" + id else "Erstatt", _update.bind(id, false)).disabled = not _fits(party)
		_button(line, "Bekreft sletting" if _confirm == "-" + id else "Slett", _update.bind(id, true))
		var summary := PackedStringArray()
		for hero in entry.party:
			summary.append(Characters.CLASSES[hero.build].title)
		var gear := _row(block)
		_label(gear,"   ·   ".join(summary),14,Art.MUTED).size_flags_horizontal = SIZE_EXPAND_FILL
		_button(gear,"Hent kun utstyr",_load_equipment.bind(id)).disabled = party.size() != entry.party.size() or party.is_empty()
		var assignment := _row(block)
		_label(assignment,"Bruk ved start",14,Art.MUTED)
		for destination in Dungeons.ROUTES:
			var check := CheckBox.new()
			check.text = Dungeons.ROUTES[destination].title
			check.button_pressed = destination in entry.get("gear_routes",[])
			check.toggled.connect(_assign_gear.bind(id,destination))
			assignment.add_child(check)
		if not valid:
			_button(block,"Hent uten magisk utstyr og segl",_load_preset.bind(id,true))
			var missing := PackedStringArray()
			for item in Loot.ITEMS:
				var count := -Loot.available(stock, entry.party, item)
				if count > 0:
					missing.append("%d × %s" % [count, Loot.title(item)])
			_note(block, "Mangler utstyr eller segl. Skaff det som mangler før du henter oppsettet. " + ", ".join(missing)).add_theme_color_override("font_color", Art.ALERT)


	_label(_body, "Eksempelgrupper", 22, Art.INK)
	_note(_body, "Ferdige nivåplaner med Beleiring valgt. Hent en gruppe til utkastet eller sammenlign direkte i arenaen.")
	for i in range(Examples.LIST.size()):
		var block := _card()
		var row_title := _row(block)
		_label(row_title, Examples.LIST[i][0], 18, Art.TEXT).size_flags_horizontal = SIZE_EXPAND_FILL
		_button(row_title, "Hent til utkast", _load_preset.bind(i))
		_note(block, Examples.LIST[i][1])


func _save_new() -> void:
	var id := _input.text.strip_edges()
	if id.is_empty() or presets.has(id):
		_message.text = "Skriv et nytt navn eller bruk Erstatt."
		return
	_update(id, false)


func _update(id: String, remove: bool) -> void:
	var token := ("-" if remove else "+") + id
	if presets.has(id) and _confirm != token:
		_confirm = token
		_refresh()
		_message.text = "Trykk igjen for å bekrefte."
		return
	var next := presets.duplicate(true)
	if remove:
		next.erase(id)
	else:
		var routes: Array = next.get(id,{}).get("gear_routes",[])
		next[id] = {"party":Characters.roster(party), "plan":Tactics.strategy(plan)}
		if not routes.is_empty():
			next[id].gear_routes = routes
	if not save_library.call(next):
		_message.text = "Kunne ikke lagre gruppa. Prøv igjen."
		return
	presets = next
	_confirm = ""
	_results.clear()
	if _reference is String and _reference == id:
		_reference = ""
	_refresh()
	_message.text = "Oppsett slettet." if remove else "Oppsett lagret."


func _assign_gear(enabled: bool, id: String, destination: String) -> void:
	var next := presets.duplicate(true)
	for key in next:
		var routes: Array = next[key].get("gear_routes",[])
		routes.erase(destination)
		if enabled and key == id:
			routes.append(destination)
		if routes.is_empty():
			next[key].erase("gear_routes")
		else:
			next[key].gear_routes = routes
	if save_library.call(next):
		presets = next
		_refresh()
	else:
		_refresh()
		_message.text = "Kunne ikke lagre gruppa. Prøv igjen."


func _load_equipment(id: String) -> void:
	var draft := Loot.outfit(party,presets[id].party)
	if not _fits(draft):
		_message.text = "Mangler utstyr eller segl. Skaff det som mangler før du henter oppsettet."
		return
	party = draft
	_clear_results()
	_message.text = "Magisk utstyr og graveringer hentet etter plass i gruppa."


func _load_preset(id: Variant, without_gear := false) -> void:
	var entry: Dictionary = Examples.entry(id) if id is int else presets[id]
	var draft: Array = entry.party.duplicate(true)
	if without_gear:
		for hero in draft:
			for slot in Loot.SLOTS.keys() + ["engraving","sigil_a","sigil_b"]:
				hero.erase(slot)
	if not _fits(draft):
		return
	_results.clear()
	_test_trial = ""
	party = draft
	plan = entry.plan.duplicate(true)
	member = 0
	_switch(0)
	_message.text = "Oppsett hentet til utkastet. Lagre gruppa i figurverkstedet for å ta det i bruk."


# A counterfactual party is rebuilt with the same validation as the workshop.
# Never mutate the draft or its saved reference when dropping prerequisites.
func _variation() -> void:
	_variant = []
	if party.is_empty():
		return
	member = clampi(member,0,party.size()-1)
	var actor: Dictionary = party[member]
	var row := _row(_card())
	_label(row,"Test en endring")
	var names := {}
	for i in range(party.size()):
		names[i] = party[i].name
	_menu(row,names,member,func(i): member = i; _inspect_slot = ""; _clear_results()).auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	var options := {"":"Ingen endring"}
	var selected := []
	var growth: Dictionary = Characters.advancement(actor,_test_level).choices
	for slot in Options.slots_for(actor):
		if slot[2] not in ["skill","class","general","style","archetype","origin"] or not growth.has(slot[0]):
			continue
		options[slot[0]] = "Nivå %d · " % slot[1] + Options.TALENTS[growth[slot[0]]].title
		if _inspect_slot == slot[0]:
			selected = slot
	for slot in Loot.SLOTS.keys() + ["engraving"]:
		if actor.has(slot) and actor[slot] != "":
			options[slot] = Loot.ENGRAVINGS[actor[slot]].title if slot == "engraving" else Loot.title(actor[slot])
	if not options.has(_inspect_slot):
		_inspect_slot = ""
	_menu(row,options,_inspect_slot,func(id): _inspect_slot = id; _replacement = ""; _clear_results())
	if _inspect_slot.is_empty():
		return
	var team := party.duplicate(true)
	var changed: Dictionary = team[member]
	var alternatives := {"":"Uten valget"}
	if not selected.is_empty():
		var before := Characters.advancement(actor,_test_level,_inspect_slot)
		for id in Options.TALENTS:
			if id != growth[_inspect_slot] and Options.restriction(actor,selected,id,before).is_empty():
				alternatives[id] = Options.TALENTS[id].title
		if not alternatives.has(_replacement):
			_replacement = ""
		_menu(row,alternatives,_replacement,func(id): _replacement = id; _clear_results())
		changed.growth.erase(_inspect_slot)
		if _replacement != "":
			changed.growth[_inspect_slot] = _replacement
	else:
		changed.erase(_inspect_slot)
		if Loot.SLOTS.has(_inspect_slot):
			for id in stock:
				if id != actor[_inspect_slot] and Loot.can_equip(changed,_inspect_slot,id) and Loot.available(stock,team,id)>0:
					alternatives[id] = Loot.title(id)
		if not alternatives.has(_replacement):
			_replacement = ""
		if alternatives.size()>1:
			_menu(row,alternatives,_replacement,func(id): _replacement = id; _clear_results())
		if _replacement != "":
			changed[_inspect_slot] = _replacement
		if not Loot.can_engrave(changed):
			changed.erase("engraving")
	_variant = Characters.roster(team)
	if _variant.size() != team.size():
		_variant = []
		return
	_variant_title = actor.name + " · " + options[_inspect_slot] + " → " + alternatives[_replacement]
	var lost := PackedStringArray()
	for key in growth:
		if key != _inspect_slot and not _variant[member].get("growth",{}).has(key):
			lost.append(Options.TALENTS.get(growth[key],{}).get("title",growth[key]))
	if actor.has("engraving") and _inspect_slot != "engraving" and not _variant[member].has("engraving"):
		lost.append("Gravering")
	if not lost.is_empty():
		_note(_body,"Valg som faller bort · " + ", ".join(lost))


func _arena() -> void:
	if _test_prestige < 0:
		_test_prestige = prestige
	if not _test_level:
		_test_level = level
	if _test_trial.is_empty():
		_test_trial = plan.get("trial","normal")
		_test_curses = Tactics.curses(plan.get("curses"))
	_label(_body, "Test utkastet på nivå %d" % _test_level, 22, Art.INK)
	var controls := _row(_card())
	var levels := {}
	for n in range(1, Options.LAST_LEVEL + 1):
		levels[n] = "Nivå %d" % n
	_menu(controls, levels, _test_level, func(id): _test_level = id; _clear_results())
	_label(controls,"Prestisje")
	_number(controls,_test_prestige,0,Characters.Prestige.LIMIT,"",func(n): _test_prestige = n; _clear_results())
	_menu(controls, Options.Mastery.TRIALS, _test_trial, func(id): _test_trial = id; _clear_results())
	_trial_details(_test_trial)
	_curse_options(true)
	_note(_body,"Dybde %d · Samme som i gruppevalgene." % plan.get("depth",0))
	_note(_body, "Hvert oppsett møter de samme kartene og terningfrøene. Ingen belønninger lagres. Timetall inkluderer 45 s hvile etter hvert forsøk.")
	var line := _row(_card())
	var routes := {}
	for key in Dungeons.ROUTES:
		routes[key] = Dungeons.ROUTES[key].title
	_menu(line, routes, route, func(id): route = id; _clear_results())
	_menu(line, {10:"10 forsøk", 50:"50 forsøk", 100:"100 forsøk"}, _count, func(n): _count = n; _clear_results())
	_label(line, "Sammenlign med")
	var choices := {"":tr("Kun utkastet")}
	for id in presets:
		if _fits(presets[id].party):
			choices[id] = id
	var saved_count := choices.size()
	for i in range(Examples.LIST.size()):
		choices[i] = tr("Eksempel · " + Examples.LIST[i][0])
	if not choices.has(_reference):
		_reference = ""
	var reference := _menu(line, choices, _reference, func(id): _reference = id; _clear_results())
	reference.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	for index in range(1, saved_count):
		reference.get_popup().set_item_auto_translate_mode(index, AUTO_TRANSLATE_MODE_DISABLED)
	if not choices.has(_another) or is_same(_another,_reference) or is_same(_reference,""):
		_another = ""
	if not is_same(_reference,""):
		var extra := _row(_card())
		_label(extra,"Tredje oppsett")
		var remaining := choices.duplicate()
		remaining.erase(_reference)
		remaining[""] = tr("Ingen valgt")
		var third := _menu(extra,remaining,_another,func(id): _another = id; _clear_results())
		third.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		for i in range(remaining.size()):
			if remaining.keys()[i] is String and remaining.keys()[i] != "":
				third.get_popup().set_item_auto_translate_mode(i,AUTO_TRANSLATE_MODE_DISABLED)
	_variation()
	_button(line, "Start test", _start).disabled = not _fits(party)
	var search_card := _card()
	var search_row := _row(search_card)
	_menu(search_row,{false:tr("Hele gruppa"),true:tr("Bare")+" "+party[member].name},_solo,func(id): _solo = id; _clear_results()).auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	_menu(search_row,Search.METRICS,_objective,func(id): _objective = id; _clear_results())
	var fixed := _row(search_card)
	_label(fixed,"Lås")
	var combinations := 108
	for key in Search.LOCKS:
		var lock := CheckBox.new()
		lock.text = Search.LOCKS[key]
		lock.button_pressed = _locks.get(key,false)
		if lock.button_pressed:
			combinations = floori(combinations / (4.0 if key == "targeting" else 3.0))
		lock.toggled.connect(func(on): _locks[key] = on; _clear_results())
		fixed.add_child(lock)
	_button(search_row,"Søk i %d oppsett" % combinations,_start_search).disabled = not _fits(party) or _test_level < 12 or combinations == 1
	_note(search_card,"Bare valgt figur · Målvalg, kampfase, kraft og gren." if _solo else "Fra nivå 12. Tester felles målvalg, kjede, kraft og gren. Legger til klasseevne sist hvis ingen klasse- eller hybridregel finnes. Tre forsøk per kombinasjon, så tre finalister mot utkastet på nye kart.")
	if plan.get("depth",0) >= 9:
		_note(search_card,"Fra dybde 9 prøver vi også førsteplassen med Rens mot bossgift hvis en figur mangler Rens. Vokteren velges først.")
	if not _finalists.is_empty():
		if _finalists[1].score > _finalists[0].score:
			_note(search_card,"B slo utkastet på nye kart.")
		else:
			_note(search_card,"Ingen slo utkastet på nye kart.")
		for i in range(1,_finalists.size()):
			var option := _row(search_card)
			_button(option,"Hent %s til utkastet" % "ABCDE"[i],_take_candidate.bind(i))
			var caption := _note(option,_finalists[i].label)
			caption.size_flags_horizontal = SIZE_EXPAND_FILL
			if _solo:
				caption.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
				caption.text = _solo_label(_finalists[i].label)
	if _results.is_empty():
		return
	var result := _card()
	var forecast := _row(result)
	_label(forecast,"Anslått tid per funn")
	var drops := {}
	for key in Loot.GOODS.keys() + Loot.DROPS.keys() + Loot.FORGE.keys() + Loot.Heir.bases():
		drops[key] = Loot.title(key)
	_menu(forecast,drops,_forecast,func(id): _forecast = id; _refresh())
	for i in range(_results.size()):
		var caption := _row(result)
		_label(caption, "ABCDE"[i], 18, Art.INK)
		var title := _label(caption, _labels[i], 16, Art.TEXT)
		title.auto_translate_mode = AUTO_TRANSLATE_MODE_INHERIT if not _finalists.is_empty() or i == 0 or (i == 1 and _reference is int) or (i == 2 and _another is int) or _labels[i] == _variant_title else AUTO_TRANSLATE_MODE_DISABLED
		if (_solo and not _finalists.is_empty() and i > 0) or _labels[i] == _variant_title:
			title.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
			var actor_name: String = party[member].name
			title.text = actor_name + tr(String(_labels[i]).trim_prefix(actor_name))
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		var report: Dictionary = _results[i]
		var found := 0
		for id in report.loot:
			if Loot.ITEMS.get(id,{}).get("base",id) == _forecast:
				found += int(report.loot[id])
		var elapsed: int = Dungeons.metrics(report).elapsed
		_note(result,("ABCDE"[i]) + " · " + Loot.title(_forecast) + " · " + ("%.1f min" % (elapsed / (60.0 * found)) if found else "Ingen funn i testen"))
		if report.get("timeout",0) > report.get("wipe",0):
			_note(result,"Rundegrensen stopper flest forsøk. Prøv mer skade eller svakeste mål først.")
		elif report.get("wipe",0) > 0:
			_note(result,"Gruppa faller. Prøv Skjoldmur eller en tidligere krisegrense.")
		_label(caption, "%d / %d" % [report.clears, _count] + "  ·  " + "Planlagte retretter · %d" % report.planned, 15, Art.MUTED)
	result.add_child(PerformanceTable.new(Dungeons.metrics(_results[0]),
		Dungeons.metrics(_results[1]) if _results.size() > 1 else {}, "A", "B"))
	for i in range(2,_results.size()):
		result.add_child(PerformanceTable.new(Dungeons.metrics(_results[0]),Dungeons.metrics(_results[i]),"A","ABCDE"[i]))
	_note(result, "Resultatet viser siste test. Kjør på nytt etter endringer.")
	for i in range(_results.size()):
		var block := _card()
		_label(block, ("ABCDE"[i]) + "   ·   Gruppas innsats", 18, Art.INK)
		var summary := Dungeons.encounter_summary(_results[i])
		if not summary.is_empty():
			_note(block,summary)
		if _results[i].has("last_failure"):
			_note(block,"Siste nederlag · " + _results[i].last_failure)
		if _results[i].has("rule_hits"):
			_note(block, "Rutevalg · " + Dungeons.rule_usage(_results[i]))
		for hero in _results[i].members:
			var row := _row(block)
			var name_label := _label(row, hero.name)
			name_label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
			name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			name_label.size_flags_horizontal = SIZE_EXPAND_FILL
			for key in ["damage","taken","healed","excess","blocked"]:
				var caption: String = {"damage":"Skade gitt","taken":"Skade tatt","healed":"Helbredet","excess":"Overheling","blocked":"Skadevern"}[key]
				_label(row, caption + "  " + str(hero.get(key,0)), 14, Art.MUTED)
			_note(block, Dungeons.mastery_usage(hero))
			var actions := Dungeons.action_text(hero)
			if not actions.is_empty():
				_note(block,actions)
			var diagnostics := Dungeons.rule_diagnostics(hero)
			if not diagnostics.is_empty():
				_note(block,diagnostics)
			var unused := PackedStringArray()
			for id in hero.get("effects",{}):
				if hero.effects[id] == 0 and not Expedition.effect_title(id).is_empty():
					unused.append(Expedition.effect_title(id))
			if not unused.is_empty():
				_note(block, "Ubrukte talenteffekter · " + ", ".join(unused))
			var counts := PackedStringArray()
			for id in hero.get("effects",{}):
				if hero.effects[id] > 0 and not Expedition.effect_title(id).is_empty():
					counts.append("%s × %d" % [Expedition.effect_title(id),hero.effects[id]])
			if not counts.is_empty():
				_note(block, "Effekter · " + "   ".join(counts))
			if hero.get("rule_count", 0):
				_note(block, "Regelbruk · " + Dungeons.rule_usage(hero, hero.rule_count))


func _take_candidate(index: int) -> void:
	var entry: Dictionary = _finalists[index]
	party = entry.party.duplicate(true)
	if entry.plan.has("chain"):
		plan.chain = entry.plan.chain
	_switch(0)
	_message.text = "Oppsett hentet til utkastet. Lagre gruppa i figurverkstedet for å ta det i bruk."


func _start_search() -> void:
	_results.clear()
	_finalists.clear()
	_labels.clear()
	_search = Search.new(party,plan.merged({"trial":_test_trial,"curses":_test_curses},true),
		training,_test_level,route,_count,_test_prestige,_objective)
	_search.single = member if _solo else -1
	_search.restrict(_locks)
	_show_progress(_search.total())


func _clear_results() -> void:
	_finalists.clear()
	_results.clear()
	_refresh()


func _start() -> void:
	_finalists.clear()
	_results.clear()
	_jobs = [Arena.new(party, plan.merged({"trial":_test_trial,"curses":_test_curses,"depth":plan.get("depth",0)},true), training, _test_level, route, _count, Arena.SEED, _test_prestige)]
	_labels = ["Utkast"]
	for id in [_reference,_another]:
		if is_same(id,""):
			continue
		var entry: Dictionary = Examples.entry(id) if id is int else presets[id]
		_jobs.append(Arena.new(entry.party, entry.plan.merged({"trial":_test_trial,"curses":_test_curses,"depth":plan.get("depth",0)},true), training, _test_level, route, _count, Arena.SEED, _test_prestige))
		_labels.append(Examples.LIST[id][0] if id is int else id)
	if not _variant.is_empty():
		_jobs.append(Arena.new(_variant,plan.merged({"trial":_test_trial,"curses":_test_curses,"depth":plan.get("depth",0)},true),training,_test_level,route,_count,Arena.SEED,_test_prestige))
		_labels.append(_variant_title)
	_show_progress(_count * _jobs.size())


func _show_progress(total: int) -> void:
	for child in _body.get_children():
		child.hide()
	_label(_body, "Simulerer forsøk …", 20, Art.INK)
	_progress = ProgressBar.new()
	_progress.max_value = total
	_body.add_child(_progress)
	_button(_body, "Avbryt test", _cancel)
	set_process(true)


func _cancel() -> void:
	_results.clear()
	_switch(3)


func _process(_delta: float) -> void:
	var deadline := Time.get_ticks_usec() + 9000
	if _search:
		while Time.get_ticks_usec() < deadline:
			var complete := _search.step()
			_progress.value = _search.progress()
			if complete:
				_finalists = _search.finalists
				for entry in _finalists:
					_labels.append(entry.label)
					_results.append(entry.report)
				_search = null
				set_process(false)
				_refresh()
				break
		return
	while Time.get_ticks_usec() < deadline and not _jobs.is_empty():
		var job := _jobs[0]
		var done := job.step()
		_progress.value = _results.size() * _count + job.completed()
		if done:
			for hero in job.profile.report.members:
				var actor: Dictionary = job.profile.party[hero.slot]
				hero.rule_count = actor.get("rules", []).size()
				var sheet := Expedition.stats(actor.build,_test_level,training,actor.background,actor,_test_prestige)
				if not hero.has("effects"):
					hero.effects = {}
				for gift in sheet.gifts:
					if not hero.effects.has(gift[0]):
						hero.effects[gift[0]] = 0
			_results.append(job.profile.report)
			_jobs.pop_front()
	if _jobs.is_empty():
		set_process(false)
		_refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _page == 3:
		_refresh.call_deferred()
