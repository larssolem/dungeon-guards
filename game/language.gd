extends Translation

# Norwegian source text stays in the simulation and save files. Only translate
# the displayed strings, including the already formatted logs of older saves.
const Careers = preload("res://game/career_data.gd")
const English = preload("res://game/english.gd")
static var _catalog: Translation
static var _settings_path: String
static var _users := 0
var _phrases := {}
var _dictionary := English.TEXT.duplicate()
var _tokens := RegEx.new()
var _cache := {}


static func configure(profile_path: String) -> void:
	_users += 1
	if _catalog == null:
		_catalog = new()
		_catalog.locale = "en"
		TranslationServer.add_translation(_catalog)
	_settings_path = profile_path + ".language"
	var config := ConfigFile.new()
	var use_norwegian: bool = config.load(_settings_path) == OK and config.get_value("ui", "language", "en") == "nb"
	TranslationServer.set_locale("nb" if use_norwegian else "en")


static func release() -> void:
	if _users <= 0:
		return
	_users -= 1
	if _users == 0:
		TranslationServer.remove_translation(_catalog)
		_catalog = null


static func english(source: String) -> String:
	return str(_catalog.get_message(source)) if _catalog else English.TEXT.get(source,source)


static func picker(parent: Control) -> OptionButton:
	var choice := OptionButton.new()
	choice.name = "Language"
	choice.add_item("English")
	choice.add_item("Norsk")
	choice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	choice.tooltip_text = "Language / Språk"
	choice.select(1 if TranslationServer.get_locale() == "nb" else 0)
	choice.item_selected.connect(func(index: int) -> void:
		choice.select(index)
		_select(index))
	choice.visibility_changed.connect(func() -> void:
		choice.select(1 if TranslationServer.get_locale() == "nb" else 0))
	parent.add_child(choice)
	return choice


static func _select(index: int) -> void:
	var code := "nb" if index == 1 else "en"
	TranslationServer.set_locale(code)
	var config := ConfigFile.new()
	config.set_value("ui", "language", code)
	if config.save(_settings_path) != OK:
		push_warning("Could not save language preference.")


func _init() -> void:
	_tokens.compile("[+−]?[A-Za-zÆØÅæøåÉé0-9]+")
	# A composed line can contain e.g. a class, an origin and a skill.
	# Index by first word and always prefer the most specific phrase.
	_dictionary.merge(Careers.translations())
	_dictionary.merge(preload("res://game/frontier.gd").translations())
	for data in preload("res://game/ascended.gd").EXTRA.values():
		_dictionary[data[0]] = data[1]
		_dictionary[data[2]] = data[3]
	for data in preload("res://game/spellcraft.gd").HOUSES.values():
		_dictionary[data[0]] = data[1]
	for source: String in _dictionary.keys():
		var phrase := source.strip_edges()
		if phrase != source:
			if _dictionary.has(phrase):
				continue
			_dictionary[phrase] = String(_dictionary[source]).strip_edges()
		var first := _tokens.search(phrase)
		if first == null or first.get_start() != 0:
			continue
		var word := first.get_string()
		if not _phrases.has(word):
			_phrases[word] = []
		_phrases[word].append(phrase)
	for candidates: Array in _phrases.values():
		candidates.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())


func _get_message(src_message: StringName, _context: StringName) -> StringName:
	var source := String(src_message)
	if _dictionary.has(source):
		return _dictionary[source]
	if _cache.has(source):
		return _cache[source]
	var result := _translate_line(source)
	if source.length() <= 1024:
		if _cache.size() >= 2048:
			_cache.clear()
		_cache[source] = result
	return result


func _translate_line(source: String) -> StringName:
	var translated := ""
	var cursor := 0
	for token in _tokens.search_all(source):
		var start := token.get_start()
		if start < cursor:
			continue
		for phrase: String in _phrases.get(token.get_string(), []):
			var end := start + phrase.length()
			if source.substr(start, phrase.length()) != phrase:
				continue
			if end < source.length() and _tokens.search(source[end]) != null:
				continue
			translated += source.substr(cursor, start - cursor) + _dictionary[phrase]
			cursor = end
			break
	if cursor == 0:
		return &""
	return translated + source.substr(cursor)
