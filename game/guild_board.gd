extends "res://game/tactics_panel.gd"

signal closed
signal submitted(start: bool)
const Guild = preload("res://game/guild_plan.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Loot = preload("res://game/loot.gd")
const Language = preload("res://game/language.gd")
var orders := []
var crews := []
var profile: Dictionary
var notice: Label
var scroll: ScrollContainer
var teams := {"":"Gruppa ved start"}
var destinations := {}


func _ready() -> void:
	orders = profile.orders.duplicate(true)
	crews = profile.crews.duplicate(true)
	for route in Dungeons.ROUTES:
		destinations[route] = Dungeons.ROUTES[route].title
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Art.backdrop(self)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["top","right","bottom","left"]:
		margin.add_theme_constant_override("margin_"+side,26)
	add_child(margin)
	var page := _stack(margin)
	var header := _row(page)
	header.add_child(Art.glyph("compass",32))
	_label(header,"Laugsplan",28,Art.INK).size_flags_horizontal = SIZE_EXPAND_FILL
	var picker := Language.picker(header)
	if sound:
		sound.add_controls(picker)
	_button(header,"Til spillet",func(): closed.emit())
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	page.add_child(scroll)
	_body = _stack(scroll)
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	notice = _note(page,"")
	_refresh()


func _refresh() -> void:
	teams = {"":"Gruppa ved start"}
	for name_key in profile.presets:
		teams[name_key] = name_key
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var q: Dictionary = profile.guild
	if not q.is_empty():
		_status(q)
		notice.text = "Stopp planen med stoppknappen i spillet."
		return
	_label(_body,"Oppdragskø",22,Art.INK)
	_note(_body,"Velg oppsett, område og mål. Hvert oppdrag starter med full helse. Mellom oppdrag hviler gruppa i %d sekunder. Planen stopper hvis forsøksgrensen nås før målet." % Dungeons.rest_seconds(profile))
	_note(_body,"Planen bruker valgte oppsett med alt utstyr. Siste gruppe beholdes. Verkstedet bruker ledige materialer og gull automatisk når du velger Lag i verkstedet.")
	for i in range(orders.size()):
		_step(orders[i],i)
	var buttons := _row(_body)
	_button(buttons,"+ Oppdrag",_add)
	if orders.is_empty():
		_button(buttons,"Eksempel · Smirute",_example)
	_label(_body,"Arbeidslag",22,Art.INK)
	_note(_body,"Arbeidslag · %d / %d" % [crews.size(),Guild.capacity(profile)])
	_note(_body,"Hvert tredje minutt får du én vare og én ekstra ved bestått ferdighetsprøve. Ferdighetene hentes fra lagrede oppsett uten magisk utstyr eller segl.")
	var roles := {"ore":"Kobbermalm · Atletikk","amber":"Rav · Overlevelse","silk":"Sølvbrokade · Fingerferdighet"}
	var choices := teams.duplicate()
	choices.erase("")
	for i in range(crews.size()):
		var assignment: Dictionary = crews[i]
		var line := _row(_card())
		_team_menu(line,choices,assignment)
		_menu(line,roles,assignment.job,func(id): assignment.job = id)
		_button(line,"Fjern",_remove.bind(crews,i))
	if crews.size() < Guild.capacity(profile):
		_button(_body,"+ Arbeidslag",_crew).disabled = crews.size() >= choices.size()
	var footer := _row(_body)
	_button(footer,"Lagre plan",func(): submitted.emit(false))
	_button(footer,"Lagre og start",func(): submitted.emit(true)).disabled = orders.is_empty() or not profile.run.is_empty()
	notice.text = "Du kan lagre planen nå og starte den i leiren." if not profile.run.is_empty() else ""
	if not profile.last_guild.is_empty():
		_status(profile.last_guild)


func _team_menu(parent: Control, choices: Dictionary, task: Dictionary) -> void:
	var menu := _menu(parent,choices,task.team,func(id): task.team = id)
	for i in range(choices.size()):
		if choices.keys()[i] != "":
			menu.get_popup().set_item_auto_translate_mode(i,AUTO_TRANSLATE_MODE_DISABLED)
	menu.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	if choices.has(""):
		menu.set_item_text(0,tr(choices[""]))
	if not choices.has(task.team):
		menu.set_item_text(menu.selected,tr("Et lagret oppsett mangler."))


func _step(task: Dictionary, i: int) -> void:
	var card := _card()
	var row := _row(card)
	_label(row,"%02d" % (i+1),18,Art.INK)
	_team_menu(row,teams,task)
	_menu(row,destinations,task.route,func(id): task.route = id)
	_menu(row,Guild.GOALS,task.goal,_goal.bind(task))
	_button(row,"↑",_move.bind(i,-1)).disabled = i == 0
	_button(row,"↓",_move.bind(i,1)).disabled = i == orders.size()-1
	_button(row,"Fjern",_remove.bind(orders,i))
	var details := _row(card)
	if task.goal in ["find","craft","stock"]:
		_menu(details,Guild.items(task.goal),task.item,func(id): task.item = id; _refresh())
	_label(details,"Mål")
	_number(details,task.amount,1,_maximum(task.goal),"",func(n): task.amount = n)
	if task.goal != "attempts":
		_label(details,"Maks forsøk")
		_number(details,task.limit,1,999,"",func(n): task.limit = n)
	if task.item == "shard" or Loot.DEEP.has(task.item):
		_note(card,"Velg dybde 1–12 i gruppeplanen for å få dybdeskår fra bossen.")
	if task.goal == "craft":
		var cost := PackedStringArray()
		for id in Loot.CRAFTS[task.item]:
			cost.append("%s × %d" % [Loot.title(id),Loot.CRAFTS[task.item][id]])
		_note(card," · ".join(cost) + " · %d gull per stykk" % Loot.craft_price(task.item))


func _maximum(goal: String) -> int:
	return 20 if goal == "level" else (99999 if goal == "gold" else 999)


func _status(q: Dictionary) -> void:
	var block := _card()
	_label(block,q.get("reason","Pågående laugsplan"),20,Art.INK)
	_note(block,"%d min · %d XP · %d gull · Laget × %d" % [floori(q.seconds/60.0),q.xp,q.gold,q.crafted])
	for crew in q.workers:
		_note(block,"%s · %s × %d" % [crew.team,tr(Loot.title(crew.job)),crew.count]).auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	for row in q.log:
		var step: Dictionary = q.rows[row.index]
		_note(block,"%02d · %s · %s · %s (%d)" % [row.index+1,destinations[step.route],Guild.description(step),row.result,row.amount])
	if not q.has("reason") and not q.get("switching",false):
		var step: Dictionary = q.rows[q.index]
		_label(block,"%02d · %s · %d / %d" % [q.index+1,Guild.description(step),Guild.progress(profile,step),step.amount],17,Art.JADE)
	for i in range(q.index+1,q.rows.size()):
		_note(block,"%02d · %s · %s" % [i+1,destinations[q.rows[i].route],Guild.description(q.rows[i])])


func _goal(id: String, task: Dictionary) -> void:
	task.goal = id
	task.item = Guild.items(id).keys()[0] if id in ["stock","find","craft"] else ""
	task.amount = 1
	_refresh()


func _example() -> void:
	orders = [Guild.row().merged({"goal":"stock","item":"ore","amount":5},true),
		Guild.row().merged({"goal":"craft","item":"coalhand","amount":1},true)]
	_refresh()


func _add() -> void:
	orders.append(Guild.row())
	_refresh()


func _crew() -> void:
	for key in profile.presets:
		if not crews.any(func(entry): return entry.team == key):
			crews.append({"team":key,"job":"ore"})
			break
	_refresh()


func _remove(list: Array, index: int) -> void:
	list.remove_at(index)
	_refresh()


func _move(index: int, direction: int) -> void:
	var entry: Dictionary = orders.pop_at(index)
	orders.insert(index+direction,entry)
	_refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh.call_deferred()
