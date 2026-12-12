extends RefCounted

const Tactics = preload("res://game/party_tactics.gd")
const Characters = preload("res://game/characters.gd")
const Locations = preload("res://game/locations.gd")
const Adventures = preload("res://game/adventures.gd")
const Guild = preload("res://game/guild_plan.gd")
const Expedition = preload("res://game/expedition.gd")
const PerformanceTable = preload("res://game/performance_table.gd")
const MAX_CODE_CHARS := 16000000
const MAX_PROFILE_BYTES := 64 * 1024 * 1024
const SAVE_PATH := "user://gruvevakten.cfg"


static func fresh() -> Dictionary:
	return {
		"hall":0, "clinic":0, "xp": 0, "prestige":0, "retired_xp":0, "gold": 0, "build": "rogue", "tactic": "careful",
		"training": [], "character": {}, "party": [], "run": {}, "last_run": {}, "adventure": Adventures.DEFAULT.duplicate(),
		"dungeon": {}, "report": {}, "previous": {}, "records": {}, "presets": {}, "strategy": {}, "stock": {}, "sigils": [], "autosell":false,"history":[],
		"serial":0,"locked":{},"sorting":[],"discoveries":{},"field_seconds":0,"orders":[],"crews":[],"guild":{},"last_guild":{},
		"cleared": {}, "location": Locations.MINE, "generated_locations": {},
	}


static func read(path := SAVE_PATH, recovery := {}) -> Dictionary:
	recovery.clear()
	var source := path
	if path == SAVE_PATH and not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak") and not OS.has_feature("web"):
		source = OS.get_user_data_dir().get_base_dir().path_join("Gruvevakten").path_join(path.get_file())
	for candidate in [source,source+".bak"]:
		var profile := _load(candidate)
		if not profile.is_empty():
			if candidate != source:
				recovery.message = "Lagring kunne ikke leses. Sikkerhetskopien er hentet."
			return _restore(profile)
	if FileAccess.file_exists(source) or FileAccess.file_exists(source+".bak"):
		recovery.message = "Lagring kunne ikke leses. Originalfilen bevares ved neste lagring."
	return fresh()


static func _restore(profile: Dictionary) -> Dictionary:
	var complete := fresh()
	for key in complete:
		if typeof(profile.get(key)) == typeof(complete[key]):
			complete[key] = profile[key]
	complete.hall = clampi(complete.hall,0,1)
	complete.clinic = clampi(complete.clinic,0,3)
	complete.prestige = Characters.Prestige.rank(complete.prestige)
	for key in ["gold","xp","retired_xp","serial","field_seconds"]:
		complete[key] = clampi(complete[key],0,2147483647)
	for key in ["stock","records","discoveries"]:
		var table: Dictionary = complete[key]
		for id in table.keys():
			if not (id is String or id is StringName) or not table[id] is int or table[id] < 0 or table[id] > 2147483647:
				table.erase(id)
	complete.sigils = _unique(complete.sigils,Tactics.SIGILS.keys())
	complete.training = _unique(complete.training,Expedition.TRAINING)
	complete.sorting = complete.sorting.filter(func(rule): return rule is Dictionary and Characters.Loot.Heir.FILTERS.has(rule.get("filter")) and Characters.Loot.Heir.TITLES.has(rule.get("action")))
	for key in ["locked","cleared"]:
		for id in complete[key].keys():
			if not (id is String or id is StringName) or not complete[key][id] is bool or not complete[key][id]:
				complete[key].erase(id)
	for id in complete.generated_locations.keys():
		if not id is String or not Locations.known(id) or Adventures.validated(complete.generated_locations[id]).is_empty():
			complete.generated_locations.erase(id)
	if Adventures.validated(complete.adventure).is_empty():
		complete.adventure = Adventures.DEFAULT.duplicate()
	for id in complete.previous.keys():
		if not id is String or not _metrics(complete.previous[id]):
			complete.previous.erase(id)
	complete.history = complete.history.filter(func(row):
		return row is Dictionary and row.get("key") is String and _metrics(row.get("metrics")) and _counts(row.metrics,["wins"])).slice(0,24)
	if complete.previous.size() > 64:
		for id in complete.previous.keys().slice(0,complete.previous.size()-64):
			complete.previous.erase(id)
	if not complete.run.get("drops",[]) is Array:
		complete.run.erase("drops")
	if not complete.report.get("loot",{}) is Dictionary:
		complete.report.loot = {}
	for item in complete.stock.keys() + complete.run.get("drops",[]) + complete.report.get("loot",{}).keys():
		if item is String:
			Characters.Loot.Heir.register(Characters.Loot.ITEMS,item)
	_register_party(complete.party)
	_register_party([complete.character])
	_register_party(complete.dungeon.get("next_party"))
	for entry in complete.presets.values():
		if entry is Dictionary:
			_register_party(entry.get("party"))
	for queue in [complete.guild,complete.last_guild]:
		if queue.get("rows") is Array:
			for row in queue.rows:
				if row is Dictionary:
					_register_party(row.get("party"))
	for id in complete.stock.keys():
		if not _known_item(id) or complete.stock[id] <= 0:
			complete.stock.erase(id)
	for id in complete.locked.keys():
		if not complete.stock.has(id) or not Characters.Loot.ITEMS.get(id,{}).has("serial"):
			complete.locked.erase(id)
	if complete.run.has("drops"):
		complete.run.drops = complete.run.drops.filter(_known_item)
	for item in complete.report.get("loot",{}).keys():
		if not _known_item(item) or not complete.report.loot[item] is int or complete.report.loot[item] < 0:
			complete.report.loot.erase(item)
	if complete.dungeon.has("next_party"):
		var upcoming := Characters.roster(complete.dungeon.next_party)
		if upcoming.is_empty() or upcoming.size() != complete.dungeon.next_party.size():
			complete.dungeon.erase("next_party")
		else:
			complete.dungeon.next_party = upcoming
	complete.presets = _read_presets(complete.presets)
	if not complete.strategy.is_empty():
		complete.strategy = Tactics.strategy(complete.strategy)
	if not Locations.known(complete.location):
		complete.location = Locations.MINE
	# Saves made before the character creator keep their stats and active run.
	if not profile.has("character") and profile.has("build"):
		complete.character = Characters.legacy(complete.build)
		complete.build = complete.character.build
	var saved_size: int = complete.party.size()
	complete.party = Characters.roster(complete.party)
	if saved_size == 0 and not complete.character.is_empty():
		complete.party = Characters.roster([complete.character])
	complete.character = {} if complete.party.is_empty() else complete.party[0]
	if not complete.character.is_empty():
		complete.build = complete.character.build
	elif not Characters.CLASSES.has(complete.build):
		complete.build = "rogue"
	if complete.tactic not in Tactics.ROUTES:
		complete.tactic = "careful"
	complete.orders = complete.orders.filter(func(row): return Guild.order_error(row).is_empty())
	complete.crews = complete.crews.filter(_crew).slice(0,Guild.capacity(complete))
	if saved_size > complete.party.size() or not profile.get("party",[]) is Array:
		complete.run = {}
	_validate_session(complete)
	return complete


static func _unique(values: Array, catalog: Array) -> Array:
	var result := []
	for id in values:
		if id is String and id in catalog and not result.has(id):
			result.append(id)
	return result


static func _counts(data: Dictionary, keys: Array) -> bool:
	for key in keys:
		if not data.get(key) is int or data[key] < 0:
			return false
	return true


static func _metrics(data: Variant) -> bool:
	if not data is Dictionary or not _counts(data,["level","attempts"]):
		return false
	for key in PerformanceTable.FIELDS:
		if typeof(data.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(data[key]):
			return false
	return true


static func _crew(value: Variant) -> bool:
	return value is Dictionary and value.get("team") is String and not value.team.strip_edges().is_empty() and Guild.JOBS.has(value.get("job"))


static func _snapshot(row: Dictionary) -> bool:
	var roster := Characters.roster(row.get("party"))
	if roster.is_empty() or roster.size() != row.party.size():
		return false
	row.party = roster
	return true


static func _valid_queue(q: Dictionary, finished: bool) -> bool:
	if not _counts(q,["index","seed","seconds","work_time","xp","gold","crafted","trips","wins"]):
		return false
	if not q.get("rows") is Array or q.rows.is_empty() or q.index >= q.rows.size() + int(finished):
		return false
	if not q.get("workers") is Array or q.workers.size() > 3 or q.work_time >= Guild.INTERVAL:
		return false
	if not q.get("switching",false) is bool or not q.get("reason","") is String or finished != q.has("reason"):
		return false
	if not q.get("log") is Array or not q.get("stock") is Dictionary or not _counts(q.stock,q.stock.keys()):
		return false
	for id in q.stock:
		if not Guild.JOBS.has(id):
			return false
	for entry in q.log:
		if not entry is Dictionary or not _counts(entry,["index","amount","trips"]) or entry.index >= q.rows.size() or not entry.get("result") is String:
			return false
	for task in q.rows:
		if not Guild.order_error(task).is_empty() or not task.get("plan") is Dictionary or not _snapshot(task):
			return false
		for key in ["found","made"]:
			if task.has(key) and not _counts(task,[key]):
				return false
		task.plan = Tactics.strategy(task.plan)
	for worker in q.workers:
		if not _crew(worker) or not _counts(worker,["count","dc"]) or worker.dc < 1 or not worker.get("bonus") is int:
			return false
		# Old saves only stored the worker's skill, before level scaling.
		if worker.has("party") and not _snapshot(worker):
			return false
	return true


static func _audit(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for number in value:
		if not number is int or number < 0:
			return false
		if number == 0:
			if not _counts(value,[number]):
				return false
		elif not value[number] is Dictionary or not _counts(value[number],value[number].keys()):
			return false
	return true


static func _valid_member(member: Variant) -> bool:
	if not member is Dictionary or not member.get("name") is String or not Characters.CLASSES.has(member.get("build")):
		return false
	if not _counts(member,["slot","damage","taken","healed","support","failed_saves"]) or member.slot >= Characters.PARTY_LIMIT:
		return false
	if not _audit(member.get("audit",{})) or not member.get("actions",{}) is Dictionary:
		return false
	for totals in member.get("actions",{}).values():
		if not totals is Dictionary or not _counts(totals,["uses","damage","heal","waste","cost","gain","supply","excess"]):
			return false
	for key in ["rule_hits","schools","specials","effects"]:
		var table: Variant = member.get(key,{})
		if not table is Dictionary or not _counts(table,table.keys()):
			return false
	for school in member.get("schools",{}):
		if not Tactics.Options.Schools.ALL.has(school):
			return false
	for move in member.get("specials",{}):
		if not Tactics.ACTIONS.has(move):
			return false
	return member.get("reasoning","") is String


static func _valid_report(report: Dictionary) -> bool:
	if report.has("challenge"):
		if not report.challenge is int or report.challenge < 1 or report.challenge > 999999:
			return false
		if not report.get("week",0) is int:
			return false
		for field in ["fallen","objective_met","new_best","weekly_prize"]:
			if not report.get(field,false) is bool:
				return false
	if not preload("res://game/dungeons.gd").ROUTES.has(report.get("id")) or not report.get("reason") is String:
		return false
	if not _counts(report,["seconds","stages","clears","retreats","xp","gold","level","end_level"]):
		return false
	for key in ["rest_seconds","attempt_seconds","completed_seconds","depth","prestige","planned","kills","sales"]:
		if report.has(key) and not _counts(report,[key]):
			return false
	if not report.get("failed") is Dictionary or not _counts(report.failed,report.failed.keys()) or not report.get("loot") is Dictionary:
		return false
	if not report.get("members") is Array or not report.get("indices") is Array or report.indices.is_empty():
		return false
	if not report.members.all(_valid_member):
		return false
	for key in ["opponents","rule_hits"]:
		var counts: Variant = report.get(key,{})
		if not counts is Dictionary or not _counts(counts,counts.keys()):
			return false
	if not report.get("commands",{}) is Dictionary:
		return false
	for result in report.get("commands",{}).values():
		if not result is Array or result.size() != 2 or not result.all(func(n): return n is int and n >= 0):
			return false
	for i in range(report.indices.size()):
		var index: Variant = report.indices[i]
		if not index is int or index < 0 or index >= report.members.size() or report.members[index].slot != i:
			return false
	if not report.get("sigils") is Array or not report.get("curses",[]) is Array:
		return false
	report.sigils = _unique(report.sigils,Tactics.SIGILS.keys())
	report.curses = Tactics.curses(report.get("curses"))
	return report.failed.keys().all(func(key): return key is String) and report.get("trial","normal") is String


static func _validate_session(profile: Dictionary) -> void:
	for key in ["run","last_run"]:
		if not profile[key].is_empty() and not _valid_run(profile[key]):
			profile[key] = {}
	if profile.party.is_empty() or profile.run.get("member_hp",[]).size() != profile.party.size():
		profile.run = {}
	if not profile.report.is_empty() and not _valid_report(profile.report):
		profile.report = {}
	if not profile.last_guild.is_empty() and not _valid_queue(profile.last_guild,true):
		profile.last_guild = {}
	var plan: Dictionary = profile.dungeon
	if not plan.is_empty():
		var routes := preload("res://game/dungeons.gd").ROUTES
		var valid: bool = routes.has(plan.get("id")) and profile.report.get("id") == plan.id
		valid = valid and profile.report.indices.size() == profile.party.size() and not profile.run.is_empty()
		valid = valid and (profile.run.get("rest",false) or profile.run.get("dungeon_id") == plan.id)
		valid = valid and _counts(plan,["rounds","target","stage","seed"]) and plan.stage < routes[plan.id].sites.size()
		if plan.has("challenge") and (not plan.challenge is int or profile.report.get("challenge") != plan.challenge or plan.rounds != 1):
			valid = false
		if not valid or not plan.get("stop") is bool or not plan.get("budgets",{}) is Dictionary:
			profile.dungeon = {}
		elif plan.has("next_strategy"):
			if plan.next_strategy is Dictionary:
				plan.next_strategy = Tactics.strategy(plan.next_strategy)
			else:
				plan.erase("next_strategy")
	if profile.dungeon.is_empty():
		if profile.run.get("rest",false) or profile.run.has("dungeon_id"):
			profile.run = {}
		profile.guild = {}
	elif not profile.guild.is_empty() and not _valid_queue(profile.guild,false):
		profile.guild = {}
		profile.run = {}
		profile.dungeon = {}


static func _known_item(id: Variant) -> bool:
	return Characters.Loot.ITEMS.has(id) or Characters.Loot.GOODS.has(id)


static func _valid_run(run: Dictionary) -> bool:
	if typeof(run.get("started_at")) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(run.started_at):
		return false
	if not run.get("location") is String or not Locations.known(run.location) or not run.get("rest",false) is bool:
		return false
	if not run.get("duration") is int or run.duration <= 0:
		return false
	if not run.get("title") is String or not run.get("max_hp") is int or run.max_hp <= 0:
		return false
	if not run.get("rest",false) and (not run.get("success") is bool or not _counts(run,["xp","gold"])):
		return false
	if not run.get("setup",{}) is Dictionary or not run.get("party",[]) is Array or not run.get("member_hp",[]) is Array:
		return false
	if not _snapshot(run) or run.get("member_hp",[]).size() != run.party.size():
		return false
	if not run.member_hp.all(func(value): return value is int and value > 0):
		return false
	var setup: Dictionary = run.get("setup",{})
	if setup.get("tactic","careful") not in Tactics.ROUTES:
		return false
	if not setup.get("region",{}) is Dictionary or not setup.get("audit",{}) is Dictionary or not setup.get("curses",[]) is Array:
		return false
	if setup.get("curses",[]).any(func(id): return not Tactics.CURSES.has(id)):
		return false
	for actor in setup.get("audit",{}):
		if not actor is int or actor < 0 or actor >= run.party.size() or not _audit(setup.audit[actor]):
			return false
	if setup.has("region"):
		var region: Dictionary = setup.region
		if not Expedition.DungeonMap.TESTS.has(region.get("skill")) or not region.get("packs") is Dictionary:
			return false
		if not region.get("rooms") is Dictionary or not region.get("labels") is Dictionary or not region.get("paths") is Dictionary:
			return false
		for room in region.packs:
			if not region.rooms.has(room) or not region.packs[room] is Array:
				return false
			for mob in region.packs[room]:
				if not mob is Dictionary or not Expedition.ENEMIES.has(mob.get("type")):
					return false
	if not run.get("events") is Array or run.events.is_empty():
		return false
	for event in run.events:
		if not event is Dictionary or not event.get("text") is String or not event.get("room") is String or not _counts(event,["at","hp"]):
			return false
		if event.hp > run.max_hp or event.at > run.duration:
			return false
		if not event.get("party_hp") is Array or event.party_hp.size() != run.party.size() or not event.party_hp.all(func(value): return value is int and value >= 0):
			return false
		if event.get("blocked",0) is int and event.get("blocked",0) > 0 and (not _counts(event,["target"]) or event.target >= run.party.size()):
			return false
		if setup.has("region") and event.get("cue") == "hero_attack":
			var pack: Array = setup.region.packs.get(event.room,[])
			var foe: Variant = event.get("foe",0)
			if not foe is int or foe < 0 or foe >= pack.size() or not pack[foe].get("hp") is int:
				return false
		for key in ["actor","planner","soaked_by"]:
			if event.has(key) and (not _counts(event,[key]) or event[key] >= run.party.size()):
				return false
	return true


static func _register_party(party: Variant) -> void:
	if party is Array:
		for person in party:
			if person is Dictionary:
				for slot in Characters.Loot.SLOTS:
					if person.get(slot) is String:
						Characters.Loot.Heir.register(Characters.Loot.ITEMS,person[slot])


static func _load(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var config := ConfigFile.new()
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return {}
	var text := file.get_as_text().strip_edges()
	if not text.begins_with("[save]") or not text.ends_with("}"):
		return {}
	if config.parse(text) != OK or config.get_value("save","version",0) != 1:
		return {}
	var data: Variant = config.get_value("save","profile",{})
	return data if data is Dictionary else {}


static func _read_presets(saved: Variant) -> Dictionary:
	var presets := {}
	if not saved is Dictionary:
		return presets
	for id in saved:
		var entry: Variant = saved[id]
		if not id is String or id.strip_edges().is_empty() or not entry is Dictionary or not entry.get("plan") is Dictionary or not entry.get("party") is Array:
			continue
		var party := Characters.roster(entry.party)
		if not party.is_empty() and party.size() == entry.party.size():
			presets[id] = {"party":party, "plan":Tactics.strategy(entry.plan)}
			if entry.get("gear_routes") is Array:
				var routes := []
				for key in entry.gear_routes:
					if key in ["deep","wild","keep"] and key not in routes:
						routes.append(key)
				if not routes.is_empty():
					presets[id].gear_routes = routes
	return presets


static func write(profile: Dictionary, path := SAVE_PATH) -> Error:
	var config := ConfigFile.new()
	config.set_value("save", "version", 1)
	config.set_value("save", "profile", profile)
	var temporary := path + ".tmp"
	var error := config.save(temporary)
	if error == OK and FileAccess.file_exists(path):
		# Preserve unreadable or newer saves separately. Never rotate them over a good backup.
		var valid: bool = not _load(path).is_empty()
		var backup := path + (".bak" if valid else ".invalid")
		var revision := 1
		while not valid and FileAccess.file_exists(backup):
			backup = path + ".invalid-" + str(revision)
			revision += 1
		error = DirAccess.copy_absolute(path,backup+".tmp")
		if error == OK:
			error = DirAccess.rename_absolute(backup+".tmp",backup)
		if error != OK and FileAccess.file_exists(backup+".tmp"):
			DirAccess.remove_absolute(backup+".tmp")
	if error == OK:
		error = DirAccess.rename_absolute(temporary,path)
	if error != OK and FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	return error


static func slot_path(base: String, slot: int) -> String:
	return base if slot <= 1 else base + ".slot" + str(clampi(slot,2,3))


# Preserve integer dictionary keys (combat audits), 64-bit seeds and timestamps.
# Object decoding is deliberately disabled. The digest detects truncated pastes.
static func export_code(profile: Dictionary, build_only := false) -> String:
	var data := profile
	var kind := "DGB1" if build_only else "DGP1"
	if build_only:
		data = {"party":profile.party,"plan":preload("res://game/dungeons.gd").active_strategy(profile)}
	var bytes := var_to_bytes(data)
	if bytes.is_empty() or bytes.size() > MAX_PROFILE_BYTES:
		return ""
	# Keep small codes compatible. Compress large timelines and preset libraries.
	if not build_only and bytes.size() > 256 * 1024:
		bytes = bytes.compress(FileAccess.COMPRESSION_GZIP)
		kind = "DGP2"
	if bytes.is_empty() or 4 * ceili(bytes.size()/3.0) + 70 > MAX_CODE_CHARS:
		return ""
	var payload := Marshalls.raw_to_base64(bytes)
	return kind + "." + payload.sha256_text() + "." + payload


static func import_code(text: String, build_only := false) -> Dictionary:
	# Older exporters could produce uncompressed DGP1 codes beyond the UI limit.
	var legacy := not build_only and text.begins_with("DGP1.")
	var limit := 4 * ceili(MAX_PROFILE_BYTES/3.0) + 70 if legacy else MAX_CODE_CHARS
	if text.length() > limit:
		return {}
	var parts := text.strip_edges().split(".",true,2)
	var kinds := ["DGB1"] if build_only else ["DGP1","DGP2"]
	if parts.size() != 3 or parts[0] not in kinds or parts[2].is_empty() or parts[1] != parts[2].sha256_text():
		return {}
	if parts[2].length()%4 != 0 or RegEx.create_from_string("[^A-Za-z0-9+/=]").search(parts[2]):
		return {}
	var bytes := Marshalls.base64_to_raw(parts[2])
	if parts[0] == "DGP2":
		bytes = bytes.decompress_dynamic(MAX_PROFILE_BYTES,FileAccess.COMPRESSION_GZIP)
	if bytes.size() < 8 or bytes.size() > MAX_PROFILE_BYTES or bytes.decode_u32(0) != TYPE_DICTIONARY:
		return {}
	var data: Variant = bytes_to_var(bytes)
	if not data is Dictionary or not data.get("party") is Array:
		return {}
	if build_only:
		_register_party(data.party)
		return _read_presets({"code":data}).get("code",{})
	var defaults := fresh()
	for key in defaults:
		if typeof(data.get(key)) != typeof(defaults[key]):
			return {}
	var restored := _restore(data.duplicate(true))
	for key in ["party","run","dungeon","guild","report","stock","presets"]:
		if restored[key].size() != data[key].size():
			return {}
	return restored
