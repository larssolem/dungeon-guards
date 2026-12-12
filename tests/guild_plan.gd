extends SceneTree
const Store = preload("res://game/profile_store.gd")
const D = preload("res://game/dungeons.gd")
const Guild = preload("res://game/guild_plan.gd")
const Characters = preload("res://game/characters.gd")
const Main = preload("res://game/main.tscn")
var failures := 0
var path := "user://queue-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _base() -> Dictionary:
	var p := Store.fresh()
	var team := Characters.starter_party()
	for i in range(team.size()):
		team[i] = Characters.plan_to_twenty(team[i])
	p.xp = 1900
	D.set_party(p,team)
	p.presets["A"] = {"party":team.duplicate(true),"plan":D.Tactics.strategy({"trial":"citadel"})}
	p.presets["B"] = {"party":[team[1]],"plan":D.Tactics.strategy({})}
	p.crews = [{"team":"A","job":"silk"},{"team":"B","job":"amber"}]
	p.orders = [Guild.row().merged({"amount":1},true),Guild.row().merged({"goal":"craft","item":"coalhand","amount":1},true),
		Guild.row().merged({"route":"wild","goal":"wins","amount":1,"team":"A"},true)]
	return p


func _run() -> void:
	var p := _base()
	p.gold = 100
	p.stock = {"gem":1,"ore":5}
	_check(D.start_queue(p,115,0.0),"start")
	while not p.run.is_empty() and not p.guild.get("switching",false):
		D.advance(p,p.run.started_at+p.run.duration,1)
	_check(p.guild.get("switching",false),"rest between orders")
	_check(Store.write(p,path) == OK,"save while switching")
	var offline := Store.read(path)
	_check(p == offline,"reload active queue")
	var outgoing: Dictionary = p.report
	var rest_before: int = outgoing.rest_seconds
	D.advance(p,p.run.started_at+p.run.duration,1)
	_check(outgoing.rest_seconds == rest_before,"transition rest excluded from outgoing report")
	while not p.run.is_empty():
		D.advance(p,p.run.started_at+p.run.duration,1)
	D.advance(offline,9999999,10000)
	_check(offline == p,"queue offline parity")
	_check(p.last_guild.log.size() == 3 and p.last_guild.crafted == 1 and p.stock.coalhand == 1,"crafted once")
	_check(p.last_guild.xp == p.xp-1900 and p.stock.silk > 0 and p.stock.amber > 0,"workers no XP")
	_check(p.report.id == "wild" and p.report.trial == "citadel","route and team changed")
	var stopped := _base()
	D.start_queue(stopped,115,0)
	D.request_stop(stopped)
	D.advance(stopped,9999999,1000)
	_check(stopped.guild.is_empty() and stopped.last_guild.log.size() == 1 and stopped.run.is_empty(),"manual stop")
	var limited := _base()
	limited.orders[0].merge({"goal":"gold","amount":99999,"limit":1},true)
	D.start_queue(limited,115,0)
	D.advance(limited,9999999,1000)
	_check(limited.last_guild.log.size() == 1 and limited.last_guild.trips == 1,"limit stops queue")
	var done := _base()
	done.orders = [Guild.row().merged({"goal":"level","amount":10},true)]
	_check(D.start_queue(done,1,0) and done.run.is_empty() and done.guild.is_empty() and done.last_guild.xp == 0,"skip met goal")
	_check(Store.write(_base(),path) == OK,"save initial")
	var game := Main.instantiate()
	game.profile_path = path
	root.add_child(game)
	await process_frame
	game._close_character_sheet()
	game._guild_button.pressed.emit()
	await process_frame
	_check(game._guild_board._body.get_combined_minimum_size().x <= 1148,"board fits")
	game._guild_board.submitted.emit(true)
	await process_frame
	_check(game._guild_board == null and game._profile.guild.index == 0,"UI dispatch")
	game._open_character_sheet()
	game._character_sheet.show_equipment()
	_check(not game._character_sheet._planning and game._character_sheet._edit.disabled,"active guild locks editing")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(path+".bak")
	print("Guild plan: %d failures" % failures)
	quit(1 if failures else 0)
