extends SceneTree

const Locations = preload("res://game/locations.gd")
const Characters = preload("res://game/characters.gd")
const Expedition = preload("res://game/expedition.gd")
const Profile = preload("res://game/profile_store.gd")
const Campaign = preload("res://game/campaign.gd")
const English = preload("res://game/english.gd")
const Sound = preload("res://game/soundscape.gd")
const Main = preload("res://game/main.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var profile := Profile.fresh()
	profile.party = Characters.starter_party()
	var ids := {}
	var layouts := {}
	var names := {}
	_check(Locations.adventures.size() == 100, "one hundred adventures")
	for location in Locations.adventures:
		var id: String = location.id
		var preview := Campaign.floor_for(location).region as Dictionary if location.number > 10 else {}
		var score := Sound.score_for(location,preview,"","entrance",false,false)
		_check(Sound.SCORES.has(score), "music for " + id)
		if location.number <= 10:
			_check(Sound.SETTINGS.has(location.theme), "hand-built scene music " + id)
		if location.get("boss","") != "":
			_check(Sound.score_for(location,preview,"","hall",true,false)=="siege","boss music")
		_check(not ids.has(id) and id != Locations.MINE and Locations.known(id), id)
		_check(not names.has(location.name), "unique title " + location.name)
		names[location.name] = true
		ids[id] = true
		_check(location.number == ids.size(), "number " + id)
		if location.number > 10:
			_check(English.TEXT.has(location.name) and English.TEXT.has(location.quest.brief), "translation " + id)
			var area: Dictionary = Campaign.floor_for(location).region
			_check(not layouts.has(hash(area.paths)), "unique paths " + id)
			layouts[hash(area.paths)] = true
			_check(area.packs.hall[0].get("boss",false) == (location.number % 10 == 0), "chapter finale " + id)
		var level := Expedition.level_for(profile.xp)
		for seed_value in range(16):
			var run := Expedition.simulate_party(location.quest,profile.party,"bold",level,[],seed_value,0.0,id)
			_check(run.location == id and run.duration > 0, "playable " + id)
			if not run.success:
				_check(run.xp == (3 if location.number > 10 else 1), "partial retreat XP " + id)
				continue
			if location.number > 10:
				var objective: Dictionary = run.events[-2]
				_check(objective.skill == location.skill and objective.bonus_gold in [0,6,12], "objective " + id)
				_check(run.setup.region.paths == Campaign.floor_for(location).region.paths, "preview paths " + id)
			profile.run = run
			_check(not Expedition.resolve(profile,run.duration-.01), "early reward")
			_check(Expedition.resolve(profile,run.duration) and not Expedition.resolve(profile,run.duration+1), "single payout")
			break
		_check(profile.cleared.has(id), "can finish " + id)
		if location.number in [10, 50, 90, 100]:
			var expected_levels := {10: 2, 50: 11, 90: 18, 100: 20}
			_check(Expedition.level_for(profile.xp) == expected_levels[location.number],
				"campaign pace with one win per adventure at " + id)
	var path := "user://campaign_%d.cfg" % OS.get_process_id()
	_check(Profile.write(profile,path) == OK, "profile save")
	var scene := Main.instantiate()
	scene.profile_path = path
	root.add_child(scene)
	scene._close_character_sheet()
	scene._travel_to(100)
	_check(scene._chapter.selected == 9 and scene._site_choice.selected == 9 and scene._next_quest.disabled, "last choice")
	_check(scene._quest_count.text == "100 / 100", "completion counter")
	scene._start_expedition()
	scene._tick()
	scene._travel_to(1)
	_check(scene._profile.location == "quest_100", "selection locked")
	scene.free()
	scene = Main.instantiate()
	scene.profile_path = path
	root.add_child(scene)
	_check(scene._profile.run.location == "quest_100" and scene._chapter.selected == 9, "resume chapter")
	scene._profile.run.started_at -= scene._profile.run.duration + 5
	scene._tick()
	_check(scene._profile.run.is_empty() and scene._profile.cleared.size() == 100, "replay keeps count")
	scene.free()
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path+".bak"):
		DirAccess.remove_absolute(path+".bak")
	print("Campaign checks: %d failures, %d complete, %d procedural layouts" % [failures, profile.cleared.size(),layouts.size()])
	quit(int(failures > 0))


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
