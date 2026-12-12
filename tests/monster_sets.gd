extends SceneTree

const Store = preload("res://game/profile_store.gd")
const Characters = preload("res://game/characters.gd")
const Loot = Characters.Loot
const Sets = Loot.MonsterSets
const Expedition = preload("res://game/expedition.gd")
const Dungeons = preload("res://game/dungeons.gd")
const Language = preload("res://game/language.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var path := "user://monster_sets_%d.cfg" % OS.get_process_id()
	Language.configure(path)
	TranslationServer.set_locale("en")
	var pieces := {}
	var profile := Store.fresh()
	profile.gold = 1000000
	for build: String in Characters.CLASSES:
		_check(Sets.FAMILIES[build][0] == Characters.CLASSES[build].title, "class " + build)
		for grade in 3:
			var key := Sets.key(build, grade)
			var entry: Dictionary = Loot.SETS[key]
			var hero := Characters.example(build)
			var other := Characters.example("fighter" if build != "fighter" else "rogue")
			var base := _stats(hero)
			var gift := "set_" + key
			_check(entry.parts.size() == 3 and tr(entry.title) != entry.title, key + " translated")
			for i in 3:
				var id: String = entry.parts[i]
				var item: Dictionary = Loot.ITEMS[id]
				pieces[id] = true
				_check(item.grade == grade and Loot.set_id(id) == key and item.slot == Sets.SLOTS[i], id)
				_check(not Loot.trade(profile, "buy", id) and not Loot.CRAFTS.has(id) and Loot.forge_cost(id, "accuracy") == 0, "exclusive " + id)
				_check(Loot.can_equip(hero, item.slot, id) and not Loot.can_equip(other, item.slot, id), "class lock " + id)
				_check(tr(item.effect).contains("Monster drops only"), "source translated " + id)
				hero[item.slot] = id
				other[item.slot] = id
				var sheet := _stats(hero)
				_check(sheet.sets[key] == i + 1, "piece count " + id)
				_check(sheet.gifts.any(func(g): return g[0] == gift) == (i == 2), "full bonus " + id)
				if i == 1:
					var stat: String = entry.mods.keys()[0]
					var field: String = {"damage":"damage_bonus","craft_power":"potency"}.get(stat,stat)
					var expected: int = base[field] + entry.mods[stat] + Loot.ITEMS[hero.ring].mods.get(stat,0) + item.mods.get(stat,0)
					_check(sheet[field] == expected, "pair bonus " + key)
			_check(_stats(other).sets.is_empty() and Characters.roster([other]).is_empty(), "invalid class " + key)
			_check(Characters.roster([hero]).size() == 1, "valid class " + key)
			_fight(_stats(hero), gift, entry.ability)
	_check(pieces.size() == 153, "unique items")
	var party := [Characters.example("rogue"), Characters.example("fighter")]
	_check(Sets.drops(121, 0, true, party).is_empty(), "no kills")
	_check(Sets.drops(121, 100, true, []).is_empty(), "no party")
	# Level 20 reference party, nine eight-hour sessions.
	var expected := 9.0 * (1340 * Sets.NORMAL[2] + 58 * Sets.BOSS[2]) / Sets.SCALE
	_check(absf(expected - 1.0) < 0.02, "one mythic per three days on average")
	_check(Sets.chance_text(Sets.NORMAL[2]) == "0.005%", "English mythic odds")
	TranslationServer.set_locale("nb")
	_check(Sets.chance_text(Sets.BOSS[2]) == "0,075%", "Norwegian mythic odds")
	TranslationServer.set_locale("en")
	var sample := Sets.drops(98, 100000, false, party)
	var bosses := []
	for seed_value in 10000:
		bosses.append_array(Sets.drops(seed_value, 1, true, party))
	_check(bosses.size() * 10 > sample.size(), "boss odds")
	var counts := [0, 0, 0]
	for id in sample:
		_check(Loot.ITEMS[id].build in ["rogue","fighter"], "only party classes")
		counts[Loot.ITEMS[id].grade] += 1
	_check(counts[0] > counts[1] and counts[1] > counts[2] and counts[2] > 0, "rarities")
	_check(sample == Sets.drops(98, 100000, false, party), "same rolls")
	_equipment()
	await _details()
	_parity(path)
	Language.release()
	print("Monster sets: %d failures, drops per 100000 kills %s" % [failures, counts])
	quit(int(failures > 0))


func _stats(hero: Dictionary) -> Dictionary:
	return Expedition.stats(hero.build, 10, [], hero.background, hero)


func _fight(sheet: Dictionary, gift: String, ability: String) -> void:
	sheet.used_gifts = {}
	var state := {"sheets":[sheet], "used":{}, "reacted":{}, "front":0, "count":1, "boss":false, "round":0,
		"ward":0, "opening":0, "chill":0, "mark":0, "exposed":0, "bleed":{}, "camp":{}}
	for i in 2:
		var result := {}
		Sets.Mastery.strike(sheet, state, 0, [8], [20], 4, [ability.get_slice(" ", 0)], result)
		_check(result.get("gifts", []).has(gift) == (i == 0), "once per fight " + gift)


func _equipment() -> void:
	var hero := Characters.example("rogue")
	var stock := {}
	for id in Loot.SETS[Sets.key("rogue", 1)].parts:
		hero[Loot.ITEMS[id].slot] = id
		stock[id] = 1
	hero.engraving = "rift"
	var workshop := preload("res://game/character_setup.gd").new()
	root.add_child(workshop)
	workshop.configure([hero], false, 1, [], [], stock)
	workshop._pick_step(1)
	workshop._gallery.find_child("Choice_fighter", true, false).pressed.emit()
	_check(not workshop._drafts[0].has("engraving"), "remove engraving when last gear removed")
	for id in stock:
		_check(Loot.available(stock, workshop._drafts, id) == 1, "released " + id)
	workshop._undo_button.pressed.emit()
	_check(workshop._drafts[0] == hero, "undo restores whole set")
	workshop.free()


func _details() -> void:
	root.size = Vector2i(1200, 800)
	var hero := Characters.example("rogue")
	var parts: Array = Loot.SETS.hunt_rogue_2.parts
	hero.ring = parts[0]
	hero.amulet = parts[1]
	var stock := {parts[0]:1, parts[1]:1, parts[2]:1}
	var workshop := preload("res://game/character_setup.gd").new()
	root.add_child(workshop)
	workshop.configure([hero], false, 1, [], [], stock)
	workshop._pick_step(4)
	workshop._open_group("boots")
	var info: Button = workshop._gallery.find_child("SetInfo", true, false)
	for i in 3:
		await process_frame
	workshop._option_scroll.ensure_control_visible(info)
	await process_frame
	_check(tr(info.text) == "Set item · 2/3", "set badge shows worn pieces")
	var click := InputEventMouseButton.new()
	click.position = info.get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	for pressed in [true, false]:
		click.pressed = pressed
		root.push_input(click, true)
		await process_frame
	var dialog := info.get_node_or_null("SetDetails") as AcceptDialog
	_check(dialog != null and dialog.visible and workshop._drafts[0] == hero, "info click does not equip")
	if dialog:
		var lines := dialog.find_children("*", "Label", true, false)
		_check(lines.any(func(l): return tr(l.text).begins_with("✓  2 pieces")), "pair bonus active")
		_check(lines.any(func(l): return tr(l.text).begins_with("○  3 pieces")), "full bonus inactive")
		_check(lines.any(func(l): return l.text.contains("2/3 → 3/3")), "preview full bonus")
		_check(lines.any(func(l): return tr(l.text) == "In inventory"), "owned not worn")
		_check(Rect2i(Vector2i.ZERO, root.size).encloses(Rect2i(dialog.position, dialog.size)), "fits game window")
		dialog.hide()
	workshop.free()
	TranslationServer.set_locale("nb")
	var panel := VBoxContainer.new()
	root.add_child(panel)
	var wearer := {"ring":"prism","amulet":"vow","boots":"sprout"}
	preload("res://game/set_details.gd").attach(panel, "falcon", wearer, {"falcon":1})
	var badge := panel.get_node("SetInfo") as Button
	badge.pressed.emit()
	await process_frame
	var labels := badge.get_node("SetDetails").find_children("*", "Label", true, false)
	_check(labels.any(func(l): return l.text.contains("3/3 → 2/3")), "legendary counts and lost bonus shown")
	_check(labels.any(func(l): return l.text == "Mangler"), "missing pieces")
	panel.free()
	TranslationServer.set_locale("en")


func _parity(path: String) -> void:
	var p := Store.fresh()
	p.party = Characters.starter_party()
	p.character = p.party[0]
	for id in Loot.SETS[Sets.key(p.character.build, 2)].parts:
		p.stock[id] = 1
		p.character[Loot.ITEMS[id].slot] = id
	_check(Dungeons.start(p, "deep", 10, 0, 392148, 50.0), "start")
	var offline := p.duplicate(true)
	while not p.run.is_empty():
		Dungeons.advance(p, p.run.started_at + p.run.duration)
	while Dungeons.advance(offline, 100000.0, 7) > 0:
		pass
	_check(p == offline, "identical active and offline")
	var finds := 0
	for id in p.report.loot:
		if Loot.ITEMS.get(id,{}).has("class_set"):
			finds += 1
			_check(p.discoveries[id] == p.report.loot[id] and p.stock[id] >= p.discoveries[id], "settled " + id)
	_check(finds > 0, "actual monster loot")
	_check(Store.write(p, path) == OK and Store.read(path) == p, "save and reload")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
