extends Control

signal closed
signal equipment_requested
signal trade_requested(action: String, id: String)

const Language = preload("res://game/language.gd")
const Art = preload("res://game/hud_art.gd")
const Loot = preload("res://game/loot.gd")
const Tactics = preload("res://game/party_tactics.gd")
const Dungeons = preload("res://game/dungeons.gd")
const PerformanceTable = preload("res://game/performance_table.gd")
const GOLD := Art.INK
const MINT := Art.JADE
const INK := Art.TEXT
const MUTED := Art.MUTED
const DISPLAY_FONT = preload("res://art/ui/NotoSerifDisplay-Medium.ttf")

var shop := false
var _gold: Label
var _notice: Label
var _body: VBoxContainer
var _scroll: ScrollContainer
var _stock_tab: Button
var _buy_tab: Button
var _buying := false
var _filter := ""
var _sort_filter := "rare"
var _sort_action := "keep"
var _profile: Dictionary


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Art.backdrop(self)
	var frame := MarginContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 22)
	add_child(frame)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	frame.add_child(page)
	var header := _row(page)
	header.add_child(Art.glyph("shop" if shop else "book", 36))
	var title := _label(header, "Handelsboden" if shop else "Dungeonrapport", 34, INK)
	title.add_theme_font_override("font", DISPLAY_FONT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(Art.glyph("coin", 23))
	_gold = _label(header, "", 20, GOLD)
	Language.picker(header)
	_button(header, "Til spillet", func() -> void: closed.emit()).icon = Art.icon("back")
	page.add_child(Art.new("rule"))
	if shop:
		var tabs := _row(page)
		_stock_tab = _button(tabs, "Beholdning", _switch.bind(false))
		_buy_tab = _button(tabs, "Kjøp magisk utstyr", _switch.bind(true))
		var gear := _button(tabs, "Utstyr", func() -> void: equipment_requested.emit())
		gear.icon = Art.icon("chest", 18)
		_stock_tab.icon = Art.icon("chest", 20)
		_buy_tab.icon = Art.icon("ring", 20)
	_notice = _label(page, "", 15, MUTED)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 7)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)


func _switch(buying: bool) -> void:
	_buying = buying
	_scroll.scroll_vertical = 0
	refresh(_profile)


func refresh(profile: Dictionary, notice := "") -> void:
	_profile = profile
	_gold.text = "%d gull" % profile.gold
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	if shop:
		Art.tab(_stock_tab, not _buying)
		Art.tab(_buy_tab, _buying)
		_notice.text = "Velg «Utstyr» for å ta på eller bytte gjenstander. Utstyr i bruk eller reservert for neste runde kan ikke selges."
		if _buying:
			_catalog()
		else:
			_stock()
	else:
		_report()
	if not notice.is_empty():
		_notice.text = notice


func _catalog() -> void:
	_label(_body,"Utstyrssett",19,GOLD)
	for key in Loot.SETS:
		var set_entry: Dictionary = Loot.SETS[key]
		var parts := PackedStringArray()
		for part in set_entry.parts:
			parts.append(Loot.title(part))
		var info := _label(_body,"%s · %s\n2 · %s    3 · %s" % [set_entry.title,", ".join(parts),set_entry.pair,set_entry.full],14,MUTED)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(_body, "Verksted", 19, GOLD)
	for id in Loot.CRAFTS:
		if id == Loot.DEEP.keys()[0]:
			_label(_body,"Dybdesett",19,GOLD)
			_label(_body,"Dybdeskår kommer fra bosser på dybde 1–12 og demontering av sjeldent eller episk utstyr.",14,MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if id == Loot.FORGE.keys()[0]:
			_label(_body,"Glødborgen",19,GOLD)
			_label(_body,"Smidde deler kan forbedres i beholdningen. En runestein passer direkte i runesokkelen.",14,MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if id == Loot.UPGRADES.keys()[0]:
			_label(_body,"Legendarisk utstyr",19,GOLD)
			var info := _label(_body,"Bruker én ledig gjenstand og materialene som vises. Hver figur kan bære én legendarisk gjenstand.",14,MUTED)
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var row := _card()
		var cost := PackedStringArray()
		for material in Loot.CRAFTS[id]:
			cost.append("%s %d/%d" % [Loot.title(material), Loot.sellable(_profile,material), Loot.CRAFTS[id][material]])
		_description(row, Loot.title(id) + " · " + Loot.SLOTS[Loot.ITEMS[id].slot], Loot.ITEMS[id].effect)
		_label(row, " · ".join(cost), 14, MUTED)
		var craft := _button(row, "Lag · %d gull" % Loot.craft_price(id), _trade.bind("craft", id))
		craft.disabled = not Loot.can_craft(_profile, id)
	for slot: String in Loot.SLOTS:
		if Loot.Heir.SLOTS.has(slot) or Loot.MATERIALS.has(slot) or slot in ["belt","bracer","charm"]:
			continue
		_label(_body, Loot.SLOTS[slot], 19, GOLD)
		var row := _row(_body)
		for id: String in Loot.ITEMS:
			var item: Dictionary = Loot.ITEMS[id]
			if item.slot != slot or Loot.CRAFTS.has(id):
				continue
			var panel := PanelContainer.new()
			panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var style := StyleBoxFlat.new()
			style.bg_color = Art.SURFACE
			style.set_content_margin_all(12)
			style.set_corner_radius_all(5)
			style.set_border_width_all(1)
			style.border_color = Art.EDGE
			panel.add_theme_stylebox_override("panel", style)
			row.add_child(panel)
			var block := VBoxContainer.new()
			block.add_theme_constant_override("separation", 7)
			panel.add_child(block)
			var title := _row(block)
			title.add_child(Art.glyph(Loot.icon(slot), 28, _item_color(id)))
			_label(title, item.title, 17, INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_label(block,Loot.SETS[Loot.set_id(id)].title,13,MINT)
			var description := _label(block, item.effect, 14, MUTED)
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			description.custom_minimum_size.y = 42
			description.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var foot := _row(block)
			_label(foot, "Eier %d" % int(_profile.stock.get(id, 0)), 14, MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var buy := _button(foot, "Kjøp · %d gull" % item.price, _trade.bind("buy", id))
			buy.icon = Art.icon("coin", 17)
			buy.disabled = _profile.gold < item.price


func _item_color(id: String) -> Color:
	match id:
		"cinder", "iron", "crag": return Art.ALERT
		"mist", "whisper", "voice": return Color("#b6acff")
		"salve", "oak": return MINT
	return GOLD


func _stock() -> void:
	var header := _row(_body)
	var caption := _label(header, "Handelsvarer", 20, GOLD)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var total := 0
	for id: String in Loot.GOODS:
		if id == "shard":
			_label(_body,"Dybdeskår · %d" % _profile.stock.get(id,0),16,MINT)
			continue
		var count := int(_profile.stock.get(id, 0))
		if count > 0:
			total += count * Loot.value(id)
			_stock_row(id, count, "%d gull per stykk" % Loot.value(id))
	var sell := _button(header, "Selg alle handelsvarer · %d gull" % total, _trade.bind("sell_goods", ""))
	sell.disabled = total == 0
	if total == 0:
		_label(_body, "Gruppa tar med handelsvarer hjem fra hver vellykket etappe.", 15, MUTED)
	var line := _row(_body)
	_label(line,"Magisk utstyr",20,GOLD)
	var filter := OptionButton.new()
	filter.add_item("Alle plasser")
	for slot in Loot.SLOTS:
		filter.add_item(Loot.SLOTS[slot])
	filter.select(Loot.SLOTS.keys().find(_filter)+1)
	filter.item_selected.connect(func(index):
		_filter = "" if index == 0 else Loot.SLOTS.keys()[index-1]
		refresh(_profile))
	line.add_child(filter)
	_button(line,"Autosalg av sjeldne dubletter · " + ("På" if _profile.autosell else "Av"),_trade.bind("autosell",""))
	_label(_body,"Autosalg gjelder kun nye sjeldne funn du allerede eier. Episke funn beholdes. " +
		"Omsmiing koster 40 gull og 1 stjernestein. Oppgradering til episk koster 120 gull og 3 stjernesteiner.",14,MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sorting()
	var empty := true
	var ids: Array = _profile.stock.keys().filter(func(id): return Loot.ITEMS.has(id))
	ids.sort_custom(func(a,b): return Loot.ITEMS[a].get("tier",0) > Loot.ITEMS[b].get("tier",0))
	for id: String in ids:
		if _filter != "" and Loot.ITEMS[id].slot != _filter:
			continue
		var count := int(_profile.stock.get(id, 0))
		if count > 0:
			empty = false
			var item: Dictionary = Loot.ITEMS[id]
			_stock_row(id, count, "%s · %s" % [Loot.SLOTS[item.slot], item.effect])
	if empty:
		_label(_body, "Finn utstyr på tur eller kjøp det her. Bosser gir størst sjanse for magiske funn.", 15, MUTED)


func _sorting() -> void:
	_label(_body,"Bossfunn · første regel gjelder nye funn. Uten treff beholdes delen.",15,MUTED)
	for i in range(_profile.sorting.size()):
		var rule: Dictionary = _profile.sorting[i]
		var row := _row(_body)
		_label(row,"%d · %s → %s" % [i+1,Loot.Heir.FILTERS[rule.filter],Loot.Heir.TITLES[rule.action]],15,MINT)
		_button(row,"↑",_trade.bind("sort_up",str(i))).disabled = i==0
		_button(row,"↓",_trade.bind("sort_down",str(i))).disabled = i==_profile.sorting.size()-1
		_button(row,"Fjern",_trade.bind("sort_remove",str(i)))
	var line := _row(_body)
	var filters := OptionButton.new()
	for value in Loot.Heir.FILTERS.values():
		filters.add_item(value)
	line.add_child(filters)
	filters.select(Loot.Heir.FILTERS.keys().find(_sort_filter))
	filters.item_selected.connect(func(i): _sort_filter = Loot.Heir.FILTERS.keys()[i])
	var decisions := OptionButton.new()
	for value in Loot.Heir.TITLES.values():
		decisions.add_item(value)
	line.add_child(decisions)
	decisions.select(Loot.Heir.ACTIONS.find(_sort_action))
	decisions.item_selected.connect(func(i): _sort_action = Loot.Heir.ACTIONS[i])
	_button(line,"+ Regel",func(): _trade("sort_add",_sort_filter+"/"+_sort_action))
	var list := OptionButton.new()
	var keys := Loot.ITEMS.keys().filter(func(id): return Loot.ITEMS[id].has("hoard") and not Loot.ITEMS[id].has("serial"))
	for id in keys:
		var item: Dictionary = Loot.ITEMS[id]
		var count: int = _profile.discoveries.get(id,0)
		var estimate := "%.1f min" % (_profile.field_seconds / (60.0*count)) if count else "Ingen funn"
		list.add_item("%s · %s · Dybde ≥ %d · %s" % [item.title,item.source,item.depth,estimate])
	_body.add_child(list)


func _stock_row(id: String, count: int, description: String) -> void:
	var row := _card()
	var slot: String = Loot.ITEMS.get(id, {}).get("slot", "chest")
	row.add_child(Art.glyph(Loot.icon(slot), 30, _item_color(id)))
	_description(row, "%d × %s" % [count, Loot.title(id)], description)
	var free := Loot.sellable(_profile, id)
	if free < count:
		_label(row, "%d i bruk eller reservert" % (count - free), 14, MINT)
	var shards: int = Loot.ITEMS.get(id,{}).get("tier",0)
	if shards:
		_button(row,"Demonter · +%d skår" % shards,_trade.bind("salvage",id)).disabled = free <= 0
	var sell := _button(row, "Selg én · %d gull" % Loot.value(id), _trade.bind("sell", id))
	sell.custom_minimum_size.x = 164
	sell.disabled = free <= 0
	if Loot.ITEMS.get(id,{}).has("serial"):
		_button(row,"Lås opp" if _profile.locked.has(id) else "Lås",_trade.bind("lock",id))
		var options := _row(_body)
		_label(options,"40 gull · 1 stjernestein",14,MUTED)
		for field in [3,4,6]:
			var next := Loot.Heir.preview(Loot.ITEMS,id,field)
			var caption: String = {3:"Prefiks",4:"Suffiks",6:"Sokkel"}[field]
			var b := _button(options,caption,_trade.bind("revise_"+str(field),id))
			b.tooltip_text = next.title+"\n"+next.effect
			b.disabled = free < 1 or _profile.gold < 40 or not _profile.stock.get("gem",0)
		_label(options,"Prøve · "+Loot.Heir.TITLES[Loot.Heir.decide(_profile,Loot.ITEMS[id],id)],14,MINT)
	elif Loot.ITEMS.get(id,{}).has("base"):
		var choices := _row(_body)
		_label(choices,Loot.SETS[Loot.set_id(id)].title,14,MINT)
		for affix in Loot.AFFIXES:
			var cost := Loot.forge_cost(id,affix)
			if not cost:
				continue
			var caption := "Oppgrader" if cost == 3 else "Omsmi"
			var data: Array = Loot.AFFIXES[affix]
			var grade := 2 if cost == 3 else maxi(1,Loot.ITEMS[id].tier)
			var button := _button(choices,"%s · +%d %s" % [caption,grade * data[3],data[1]],_trade.bind("forge_" + affix,id))
			button.disabled = free <= 0 or _profile.gold < cost * 40 or _profile.stock.get("gem",0) < cost


func _trade(action: String, id: String) -> void:
	trade_requested.emit(action, id)


func _report() -> void:
	var report: Dictionary = _profile.report
	if not Dungeons.ROUTES.has(report.get("id")):
		_notice.text = "Ingen rapport"
		return
	var route: Dictionary = Dungeons.ROUTES[report.id]
	var state: String = report.reason if not report.reason.is_empty() else "Gruppa er ute"
	_notice.text = "%s   ·   %s   ·   %d min %02d s på avsluttede etapper" % [
		route.title + " · " + str(Tactics.Options.Mastery.TRIALS.get(report.get("trial","normal"),"Blandet")) + Tactics.danger_label(report.get("curses",[])), state, floori(report.seconds / 60.0), int(report.seconds) % 60]
	var summary := _card()
	if report.get("prestige",0):
		_description(summary,str(report.prestige),"Prestisje")
	if not report.get("curses",[]).is_empty():
		var challenges := PackedStringArray()
		for id in report.curses:
			challenges.append(Tactics.CURSES[id][0])
		_label(_body,", ".join(challenges) + " · Rekord %d" % _profile.records.get(report.id + "_" + report.get("trial","normal"),0),15,GOLD)
	for metric in [["Seire", report.clears], ["Retretter", report.retreats], ["Etapper", report.stages], ["Fiender felt", report.get("kills",0)],
			["Nivå", "%d → %d" % [report.level, report.end_level]], ["XP", report.xp], ["Gull", report.gold]]:
		_description(summary, str(metric[1]), metric[0])
	var previous: Dictionary = _profile.get("previous", {}).get(Dungeons.history_key(report), {})
	var current := Dungeons.metrics(report)
	_body.add_child(PerformanceTable.new(current, previous))
	_label(_body, "Timetall inkluderer fullførte hviler. Snittid gjelder avsluttede forsøk uten hvile. Gull er før salg.", 14, MUTED)
	if not previous.is_empty():
		_label(_body, "Forrige serie · Nivå %d · %d forsøk" % [previous.level, previous.attempts], 14, MUTED)
	if report.has("guild_result"):
		_label(_body,report.guild_result + " · Laugsplan",17,GOLD)
	var history := Dungeons.history_text(_profile)
	if not history.is_empty():
		_label(_body,"Tidligere serier med samme prøve og fare · nyeste først",16,GOLD)
		_label(_body,history,14,MUTED)
	if report.has("last_failure"):
		_label(_body,"Siste nederlag",16,GOLD)
		_label(_body,report.last_failure,14,MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var outcomes := Dungeons.encounter_summary(report)
	if not outcomes.is_empty():
		_label(_body,outcomes,15,GOLD).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if report.has("rule_hits"):
		_label(_body, "Rutevalg · " + Dungeons.rule_usage(report), 15, MINT)
	if report.get("planned", 0):
		_label(_body, "Planlagte retretter · %d" % report.planned, 15, GOLD)
	_label(_body, "Gruppas innsats", 20, GOLD)
	var header := _card()
	_label(header, "Eventyrer", 14, MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name_text in ["Skade gitt", "Skade tatt", "Helbredet", "Støtte", "Formler", "Teknikker", "Kombinasjoner", "Feil på " + Dungeons.SAVES[route.save]]:
		_label(header, name_text, 13, MUTED, 96).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for member: Dictionary in report.members:
		var row := _card()
		var hero := _label(row, member.name, 16, INK)
		hero.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		hero.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for key in ["damage", "taken", "healed", "support", "rune", "technique", "combo", "failed_saves"]:
			_label(row, str(member.get(key,0)), 16, MINT, 96)
	_label(_body, "Støtte teller åpninger, dekning og vernruner. Siste kolonne viser mislykkede redningskast mot bossen.", 13, MUTED)
	var details := _card()
	_label(details, "Eventyrer", 14, MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for caption in ["Skadevern", "Overheling", "Mislykket behandling", "Regelbruk"]:
		_label(details, caption, 14, MUTED, 172)
	for member: Dictionary in report.members:
		var row := _card()
		var hero := _label(row, member.name, 16, INK)
		hero.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		hero.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for key in ["blocked", "excess", "missed"]:
			_label(row, str(member.get(key,0)), 16, MINT, 172)
		var usage := _label(row, Dungeons.rule_usage(member), 14, MINT, 172)
		usage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var actions := Dungeons.action_text(member)
		if not actions.is_empty():
			_label(_body,actions,14,INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var diagnostics := Dungeons.rule_diagnostics(member)
		if not diagnostics.is_empty():
			_label(_body,diagnostics,14,MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label(_body, Dungeons.mastery_usage(member), 14, MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(_body, "Skadevern viser HP spart ved direkte skadereduksjon. Regelbruk teller treff per plass i lista.", 13, MUTED)
	if not report.failed.is_empty():
		_label(_body, "Hvor gruppa måtte snu", 19, GOLD)
		for stage: String in report.failed:
			var count := "1 gang" if report.failed[stage] == 1 else "%d ganger" % report.failed[stage]
			_label(_body, stage + "   ·   " + count, 15, INK)
	var enemies: Dictionary = report.get("opponents", {})
	if not enemies.is_empty():
		_label(_body, "Gjenlevende fiender ved nederlag", 19, GOLD)
		var names := enemies.keys()
		names.sort_custom(func(a, b): return enemies[a] > enemies[b])
		for id in names.slice(0, 5):
			_label(_body, "%s   ·   %d" % [id, enemies[id]], 15, INK)
	_label(_body, "Bytte fra turen", 20, GOLD)
	for id: String in report.sigils:
		_description(_card(), "Nytt segl · " + Tactics.SIGILS[id].title, Tactics.SIGILS[id].effect + " Velg i Figurverksted → Samspill.")
	if report.loot.is_empty():
		_label(_body, "Ingen funn ennå.", 15, MUTED)
	for id: String in report.loot:
		_label(_body, "%d × %s" % [report.loot[id], Loot.title(id)], 16, MINT if Loot.ITEMS.has(id) else INK)


func _description(parent: Control, title: String, hint: String) -> void:
	var block := VBoxContainer.new()
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(block)
	_label(block, title, 17, INK)
	_label(block, hint, 14, MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _card() -> HBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Art.SURFACE
	style.set_corner_radius_all(4)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	_body.add_child(panel)
	return _row(panel)


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	return row


func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _label(parent: Control, caption: String, font_size: int, color: Color, width := 0) -> Label:
	var label := Label.new()
	label.text = caption
	if font_size >= 19:
		label.add_theme_font_override("font", Art.DISPLAY)
	label.custom_minimum_size.x = width
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label
