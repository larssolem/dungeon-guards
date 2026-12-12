extends "res://game/tactics_panel.gd"

const Store = preload("res://game/profile_store.gd")
const Guild = Store.Guild
const Loot = Guild.Loot
const Dungeons = preload("res://game/dungeons.gd")
const GM = preload("res://game/local_gm.gd")
var game: Control
var notice: Label
var code: TextEdit
const Challenges = Dungeons.Challenges
var week := 0
var current_page: Callable
var code_picker: SpinBox
var objective: Label
var record: Label
var seed_number := 9181
var preview: Label
var _set_class := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Art.backdrop(self)
	var inset := MarginContainer.new()
	inset.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["top","right","bottom","left"]:
		inset.add_theme_constant_override("margin_"+side,24)
	add_child(inset)
	var page := _stack(inset)
	var header := _row(page)
	_label(header,"Leir",26,Art.INK).size_flags_horizontal = SIZE_EXPAND_FILL
	for tab in [["Bygninger",_buildings],["Utfordringer",_challenges],["Samlebok",_codex],["Profiler og koder",_profiles],["Lokal GM",_gm],["Kom i gang",_guide]]:
		_button(header,tab[0],_show_page.bind(tab[1]))
	_button(header,"Lukk",queue_free)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	page.add_child(scroll)
	_body = _stack(scroll)
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	notice = _note(page,"")
	_show_page(_guide if game._profile.party.is_empty() else _buildings)


func profile_changed() -> void:
	# Do not replace an in-progress paste or GM request when a stage settles.
	if current_page in [_buildings,_codex,_challenges]:
		_show_page(current_page)


func _show_page(render: Callable) -> void:
	current_page = render
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	notice.text = ""
	render.call(game._profile)


func _guide(_p: Dictionary) -> void:
	for line in [
		"1 · Velg figurer i Figurverksted og lagre gruppa.",
		"2 · Velg en forsiktig rute og ett forsøk i Dypgruvene.",
		"3 · Les rapporten. Ved tidlig retrett kan du prøve feltlegens sju regler i Kampregler.",
		"4 · Lagre oppsettet og velg flere forsøk. Turen fortsetter mens spillet er lukket."]:
		_note(_card(),line)


func _buildings(p: Dictionary) -> void:
	_label(_body,"%d gull · %d malm · %d rav · %d sølvbrokade" % [p.gold,p.stock.get("ore",0),p.stock.get("amber",0),p.stock.get("silk",0)],19,Art.INK)
	for id in Guild.BUILDINGS:
		var cost: Array = Guild.BUILDINGS[id]
		var rank: int = p[id]
		var row := _row(_card())
		_label(row,cost[0]).size_flags_horizontal = SIZE_EXPAND_FILL
		_label(row,"%d / %d" % [rank,1 if id == "hall" else 3],17,Art.JADE)
		if rank < (1 if id == "hall" else 3):
			var button := _button(row,"%d gull · %d malm · %d rav · %d sølvbrokade" % [
				cost[1]*(rank+1),cost[2]*(rank+1),cost[3]*(rank+1),cost[4]*(rank+1)],_upgrade.bind(id))
			button.disabled = not Guild.upgrade(p.duplicate(true),id)
	_note(_body,"Bygg når gruppa er ledig.")


func _challenges(p: Dictionary) -> void:
	week = Challenges.week_at(Time.get_unix_time_from_system())
	var weekly := Challenges.weekly_code(week)
	var box := _card()
	var heading := _row(box)
	heading.add_child(Art.glyph("compass",30))
	_label(heading,"Ukens ekspedisjon",23,Art.INK).size_flags_horizontal = SIZE_EXPAND_FILL
	_label(heading,"Neste bytte · "+Challenges.next_rotation(week)+" · 00:00 UTC",15,Art.MUTED)
	var row := _row(box)
	_label(row,"Utfordringskode · "+str(weekly),16,Art.JADE)
	_label(row,_route_text(weekly),16).size_flags_horizontal = SIZE_EXPAND_FILL
	_button(row,"Start ukens ekspedisjon",_start.bind(true)).disabled = not _can_start(p)
	_label(box,_objective(weekly),16,Art.INK)
	_note(box,"Ukeskisten er hentet." if p.records.has("weekly_"+str(week)) else "Klar ekstramålet for å få 5 dybdeskår og 1 stjernestein én gang denne uka.")
	_label(box,_record(p.records,weekly),15,Art.JADE)
	box = _card()
	_label(box,"Ekspedisjonsutfordring",20,Art.INK)
	row = _row(box)
	_label(row,"Utfordringskode")
	code_picker = SpinBox.new()
	code_picker.min_value = 1
	code_picker.max_value = 999999
	code_picker.value = seed_number
	code_picker.custom_minimum_size.x = 128
	code_picker.value_changed.connect(func(n): _preview(int(n)))
	row.add_child(code_picker)
	preview = _label(row,"")
	preview.size_flags_horizontal = SIZE_EXPAND_FILL
	_button(row,"Start ett forsøk",_start.bind(false)).disabled = not _can_start(p)
	objective = _label(box,"",16,Art.INK)
	record = _label(box,"",15,Art.JADE)
	_preview(seed_number)
	_note(box,"Samme kode gir samme rute, dybde og forbannelse. Du beholder valgt prøve og taktikk.")
	if not _can_start(p):
		notice.text = "Krever nivå 20 eller prestisje. Avslutt pågående tur og lukk figurverksted, evnebok og laugsplan før start."
	_archive(p.records)


func _archive(records: Dictionary) -> void:
	var box := _card()
	_label(box,"Mine utfordringer",19,Art.INK)
	var codes := []
	for id in records:
		if id.begins_with("expedition_") and id.ends_with("_attempts"):
			var number := int(id.get_slice("_",1))
			if number >= 1 and number <= 999999:
				codes.push_front(number)
	if codes.is_empty():
		_note(box,"Etter første forsøk kan du velge en tidligere kode her.")
		return
	for number in codes:
		var row := _row(box)
		_button(row,"Velg kode · "+str(number),_choose.bind(number)).custom_minimum_size.x = 185
		_label(row,_route_text(number),14).size_flags_horizontal = SIZE_EXPAND_FILL
		_label(row,_record(records,number),14,Art.JADE)


func _choose(number: int) -> void:
	code_picker.value = number
	code_picker.get_line_edit().grab_focus()
	_body.get_parent().scroll_vertical = 0


func _route_text(number: int) -> String:
	var rules := Dungeons.challenge_rules(number)
	return "%s · Dybde %d · %s" % [Dungeons.ROUTES[rules.id].title,rules.depth,Guild.Tactics.CURSES[rules.curse][0]]


func _objective(number: int) -> String:
	var route: Dictionary = Dungeons.ROUTES[Dungeons.challenge_rules(number).id]
	return route.boss+"   /   "+Challenges.MEDALS[number%3]+" · "+Challenges.goal(number,route.sites.size())


func _record(records: Dictionary, number: int) -> String:
	var medal: String = "✓ " + Challenges.MEDALS[number%3] if records.has(Challenges.key(number,"medal")) else ""
	return "%d forsøk · Personlig rekord · %s   %s" % [records.get(Challenges.key(number,"attempts"),0),Challenges.best(records,number),medal]


func _preview(n: int) -> void:
	seed_number = n
	preview.text = _route_text(n)
	objective.text = _objective(n)
	record.text = _record(game._profile.records,n)


func _can_start(p: Dictionary) -> bool:
	return p.run.is_empty() and not p.party.is_empty() and (Guild.Expedition.level_for(p.xp)>=20 or p.prestige>0) and game._setup == null and game._guild_board == null and not is_instance_valid(game._book)


func _start(weekly: bool) -> void:
	var now := Time.get_unix_time_from_system()
	if weekly and Challenges.week_at(now) != week:
		_show_page(_challenges)
		return
	code_picker.apply()
	var number := Challenges.weekly_code(week) if weekly else int(code_picker.value)
	var p: Dictionary = game._profile.duplicate(true)
	if _can_start(p) and Dungeons.challenge(p,number,now) and game._commit(p):
		if game._ledger:
			game._close_ledger()
		game._close_character_sheet()
		game._mode.select(0)
		game._sync_profile()
		game._tick()
		queue_free()


func _process(_delta: float) -> void:
	if current_page == _challenges and Challenges.week_at(Time.get_unix_time_from_system()) != week:
		_show_page(_challenges)


func _upgrade(id: String) -> void:
	var p: Dictionary = game._profile.duplicate(true)
	if Guild.upgrade(p,id) and game._commit(p):
		game._sync_profile()


func _codex(p: Dictionary) -> void:
	var box := _card()
	var badges := PackedStringArray()
	for i in Challenges.MEDALS.size():
		var earned := false
		for id in p.records:
			if id.begins_with("expedition_") and id.ends_with("_medal") and int(id.get_slice("_",1))%3 == i:
				earned = true
				break
		badges.append(("✓ " if earned else "○ ")+Challenges.MEDALS[i])
	var veteran := true
	var danger := false
	var complete := false
	_label(box,"Milepæler",21,Art.INK)
	_label(box,"   /   ".join(badges),16,Art.INK)
	_label(box,"Kampanje · %d   /   Utfordringer vunnet · %d" % [p.cleared.size(),p.records.get("challenges",0)])
	for id in Dungeons.ROUTES:
		var route: Dictionary = Dungeons.ROUTES[id]
		var best := 0
		for key in p.records:
			if key.begins_with(id+"_"):
				best = maxi(best,p.records[key])
		veteran = veteran and p.records.get("wins_"+id,0)>=3
		danger = danger or best >= 3
		var won: bool = route.sigils[0] in p.sigils or p.records.get("wins_"+id,0)>0
		_label(box,("✓ " if won else "○ ") + route.boss + " · Rekord %d" % best,16,Art.JADE if won else Art.TEXT)
	var bases := Loot.Heir.bases()
	var discovered := bases.filter(func(id): return p.discoveries.has(id))
	_label(box,"Unike dybdefunn · %d / %d" % [discovered.size(),bases.size()])
	_class_sets(p)
	var owned := {}
	for id in p.stock:
		if p.stock[id] > 0 and Loot.ITEMS.has(id):
			owned[Loot.set_piece(id)] = true
	for key in Loot.SETS:
		var entry: Dictionary = Loot.SETS[key]
		var parts := PackedStringArray()
		var found := 0
		for id in entry.parts:
			var known: bool = owned.has(id) or p.discoveries.has(id)
			found += int(known)
			parts.append(("✓ " if known else "○ ") + Loot.title(id))
		complete = complete or found==entry.parts.size()
		if entry.has("build"):
			continue
		_note(_card(),entry.title+"   ·   "+"   /   ".join(parts))
	for milestone in [["Fullførte eventyr · 10",p.cleared.size()>=10],["Fullførte eventyr · 100",p.cleared.size()>=100],
			["Tre seire mot hver boss",veteran],["Fare minst 3",danger],["Første komplette sett",complete],
			["Første utfordring vunnet",p.records.get("challenges",0)>0]]:
		_label(box,("✓ " if milestone[1] else "○ ")+milestone[0],16,Art.JADE if milestone[1] else Art.MUTED)


func _class_sets(p: Dictionary) -> void:
	var box := _card()
	_label(box, "Klassesett", 21, Art.INK)
	_note(box, "Deler fra beseirede monstre beholdes ved etappeseier. Bare hovedklassene i gruppa kan få sett.")
	if _set_class.is_empty():
		_set_class = p.party[0].build if not p.party.is_empty() else "rogue"
	var grid := GridContainer.new()
	grid.columns = 6
	box.add_child(grid)
	for build: String in Loot.MonsterSets.FAMILIES:
		var button := _button(grid, Loot.MonsterSets.FAMILIES[build][0], _select_set_class.bind(build))
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		Art.tab(button, build == _set_class)
	for grade in Loot.MonsterSets.QUALITY.size():
		var entry: Dictionary = Loot.SETS[Loot.MonsterSets.key(_set_class, grade)]
		var panel := _card()
		var chance := "   ·   %s / %s" % [Loot.MonsterSets.chance_text(Loot.MonsterSets.NORMAL[grade]),
			Loot.MonsterSets.chance_text(Loot.MonsterSets.BOSS[grade])]
		var heading := _row(panel)
		_label(heading, entry.title, 19, Loot.MonsterSets.COLORS[grade]).size_flags_horizontal = SIZE_EXPAND_FILL
		_label(heading, "Sjanse per monster / boss" + chance, 14, Art.MUTED)
		var parts := _row(panel)
		for id in entry.parts:
			var item: Dictionary = Loot.ITEMS[id]
			var known: bool = p.discoveries.has(id) or p.stock.get(id, 0) > 0
			var part: String = Loot.SLOTS[item.slot] + " · " + item.bonus
			var label := _label(parts, ("✓ " if known else "○ ") + part, 15, Art.JADE if known else Art.MUTED)
			label.size_flags_horizontal = SIZE_EXPAND_FILL
		_note(panel, "2 / 3 · " + entry.pair + "\n3 / 3 · " + entry.full)


func _select_set_class(build: String) -> void:
	_set_class = build
	_show_page(_codex)


func _profiles(p: Dictionary) -> void:
	var row := _row(_card())
	_label(row,"Profilplass")
	for i in range(1,4):
		var path := Store.slot_path(game.base_path,i)
		var caption := str(i) + (" · " + str(Store.read(path).xp) + " XP" if FileAccess.file_exists(path) else "")
		_button(row,caption,_switch.bind(i)).disabled = i == game.slot
	var box := _card()
	_note(box,"Kopier teksten til et trygt sted. Lim inn en kode her for å importere. Bygg lagres som egne oppsett.")
	code = TextEdit.new()
	code.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	code.custom_minimum_size.y = 140
	code.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_child(code)
	row = _row(box)
	_button(row,"Eksporter profil",_export.bind(false))
	_button(row,"Importer profil",_import.bind(false))
	_button(row,"Eksporter bygg og taktikk",_export.bind(true)).disabled = p.party.is_empty()
	_button(row,"Importer bygg og taktikk",_import.bind(true))


func _switch(i: int) -> void:
	var confirm := ConfirmationDialog.new()
	confirm.dialog_text = "Bytte profil og forkaste ulagrede endringer?"
	add_child(confirm)
	confirm.canceled.connect(confirm.queue_free)
	confirm.confirmed.connect(_activate.bind(i))
	confirm.popup_centered()


func _activate(i: int) -> void:
	var config := ConfigFile.new()
	config.set_value("save","slot",i)
	if config.save(game.base_path+".slots") == OK:
		get_tree().reload_current_scene.call_deferred()
	else:
		notice.text = "Kunne ikke lagre profilvalget."


func _export(build: bool) -> void:
	var exported := Store.export_code(game._profile,build)
	if exported.is_empty():
		notice.text = "For mye data for én kode. Eksporten ble avbrutt."
		return
	notice.text = ""
	code.text = exported
	code.grab_focus()
	code.select_all()
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(code.text)


func _import(build: bool) -> void:
	var data := Store.import_code(code.text,build)
	if data.is_empty():
		notice.text = "Ugyldig eller ufullstendig kode."
		return
	if build:
		var p: Dictionary = game._profile.duplicate(true)
		var i := 1
		while p.presets.has("DG "+str(i)):
			i += 1
		p.presets["DG "+str(i)] = data
		if game._commit(p):
			if game._guild_board:
				game._sync_profile()
			if game._setup:
				game._setup.add_preset("DG "+str(i),data)
			notice.text = "Lagret oppsett · DG "+str(i)
		else:
			notice.text = game._status.text
		return
	var confirm := ConfirmationDialog.new()
	confirm.dialog_text = "Erstatte aktiv profil og forkaste ulagrede endringer?"
	add_child(confirm)
	confirm.canceled.connect(confirm.queue_free)
	confirm.confirmed.connect(func():
		if game._commit(data):
			get_tree().reload_current_scene.call_deferred()
		else:
			notice.text = game._status.text
		confirm.queue_free())
	confirm.popup_centered()


func _gm(p: Dictionary) -> void:
	var box := _card()
	_label(box,"Lokalt endepunkt og modell",19,Art.INK)
	_note(box,GM.ENDPOINT+"   /   http://127.0.0.1:8080/v1/chat/completions")
	var address := LineEdit.new()
	address.text = game._gm.endpoint
	box.add_child(address)
	var model := LineEdit.new()
	model.text = game._model.text
	box.add_child(model)
	_button(box,"Lagre lokal GM",func():
		if not GM.valid_endpoint(address.text) or model.text.strip_edges().is_empty():
			notice.text = "Kontroller lokal adresse og modell."
			return
		var settings := ConfigFile.new()
		settings.set_value("gm","url",address.text)
		settings.set_value("gm","model",model.text.strip_edges())
		if settings.save(game.base_path+".gm") == OK:
			game._gm.endpoint = address.text
			game._model.text = model.text.strip_edges()
			game._status.text = address.text
			notice.text = "Lagret"
		else:
			notice.text = "Kunne ikke lagre innstillingene.")
	var result := _note(box,"")
	var write := Button.new()
	write.text = "Skriv krønike fra siste rapport"
	write.disabled = p.report.is_empty()
	box.add_child(write)
	write.pressed.connect(func():
		write.disabled = true
		var gm := GM.new()
		box.add_child(gm)
		gm.endpoint = address.text
		result.text = "Skriver krønike …"
		gm.narrated.connect(func(message):
			result.text = message
			write.disabled = false
			gm.queue_free())
		gm.chronicle(model.text,game._profile.report))
