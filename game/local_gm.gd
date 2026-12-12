extends HTTPRequest

signal finished(adventure: Dictionary, message: String)

const Adventures = preload("res://game/adventures.gd")
var _fixed := {}
var _pending := false

const ENDPOINT := "http://127.0.0.1:11434/api/generate"


func _ready() -> void:
	max_redirects = 0
	timeout = 75
	body_size_limit = 256 * 1024
	request_completed.connect(_receive)


func generate(model: String, notes: String, location := {}) -> void:
	if _pending:
		return
	var prompt := (
		"Lag et kort, originalt gruveeventyr for ekspedisjonsgruppa. Svar på norsk bokmål. " +
		"Eventyret har en stille rute og en direkte rute som når samme mål. " +
		"Velg quiet_trial: lock (dirk opp en låst rist) eller ledge (balanser over en avsats). " +
		"Velg direct_trial: guard (vakt), cave_rat (grotrotte) eller rubble (rydd en blokkert passasje). " +
		"Introen for hver rute skal passe handlingen. Ending beskriver bare det felles målet " +
		"som nås ved suksess. Hold tittelen under 50 tegn og hvert tekstfelt under 200 tegn. " +
		"Spillmotoren avgjør vanskelighet, skade, bytte og terningkast. " +
		"Figur og siste tur: " + notes
	)
	var fixed: Dictionary = location.get("quest", {})
	if not fixed.has("quiet_trial") or not fixed.has("direct_trial"):
		fixed = {}
	if not fixed.is_empty():
		prompt = (
			"Skriv et kort, originalt oppdrag på norsk bokmål som foregår på %s. " % location.name +
			"Bruk dette fysiske stedet og samme mål og hindringer som i oppdraget: %s. " % JSON.stringify(fixed) +
			"Behold quiet_trial og direct_trial. Gi oppdraget en ny tittel og ny fortellertekst. " +
			"Beskriv bare målet i ending. Spillmotoren avgjør skade, belønning og terningkast. " +
			"Hold tittelen under 50 tegn og hvert tekstfelt under 200 tegn. Figur og siste tur: " + notes
		)
	if TranslationServer.get_locale() == "en":
		prompt = prompt.replace("norsk bokmål", "engelsk")
	_fixed = fixed.duplicate()
	_send(model,prompt,Adventures.schema(fixed))


signal narrated(message: String)
var endpoint := ENDPOINT
var _story := false


static func valid_endpoint(url: String) -> bool:
	var pattern := RegEx.create_from_string("^http://(localhost|127[.]0[.]0[.]1):([0-9]{1,5})/(api/generate|v1/chat/completions)$")
	var found := pattern.search(url)
	return found != null and int(found.get_string(2)) > 0 and int(found.get_string(2)) <= 65535


func chronicle(model: String, report: Dictionary) -> void:
	if _pending or report.is_empty():
		return
	_story = true
	var prompt := "Skriv en kort ekspedisjonskrønike på norsk bokmål i tre setninger. Bruk bare disse fakta. "
	if TranslationServer.get_locale() == "en":
		prompt = prompt.replace("norsk bokmål","engelsk")
	_send(model,prompt + "%d etapper, %d bosser, %d retretter, %d XP, %d gull. Tap ved %s." % [
		report.stages,report.clears,report.retreats,report.xp,report.gold,JSON.stringify(report.failed)],{})


static func payload(url: String, model: String, prompt: String, schema: Dictionary) -> Dictionary:
	var data := {"model":model,"stream":false}
	if url.ends_with("/v1/chat/completions"):
		if not schema.is_empty():
			prompt += " JSON: " + JSON.stringify(schema)
			data.response_format = {"type":"json_object"}
		data.messages = [{"role":"user","content":prompt}]
		data.max_tokens = 500
	else:
		data.prompt = prompt
		data.think = false
		data.options = {"num_ctx":4096,"num_predict":500}
		if not schema.is_empty():
			data.format = schema
	return data


func _send(model: String, prompt: String, schema: Dictionary) -> void:
	_pending = true
	if not valid_endpoint(endpoint) or model.strip_edges().is_empty() or request(endpoint,["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(payload(endpoint,model,prompt,schema))) != OK:
		_finish({},"Kunne ikke starte lokal GM.")


func _finish(adventure: Dictionary, message: String) -> void:
	_pending = false
	if _story:
		_story = false
		narrated.emit(message)
	else:
		finished.emit(adventure,message)


static func content(envelope: Variant) -> String:
	if not envelope is Dictionary:
		return ""
	if envelope.get("response") is String:
		return envelope.response.strip_edges()
	var choices: Variant = envelope.get("choices")
	if choices is Array and not choices.is_empty() and choices[0] is Dictionary and choices[0].get("message") is Dictionary:
		var answer: Variant = choices[0].message.get("content")
		if answer is String:
			return answer.strip_edges()
	return ""


func _receive(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != RESULT_SUCCESS or code != 200:
		_finish({},"Ingen respons fra lokal GM. HTTP " + str(code))
		return
	var answer := content(JSON.parse_string(body.get_string_from_utf8()))
	if answer.is_empty():
		_finish({},"Ukjent svar fra lokal GM.")
		return
	if _story:
		_finish({},answer.left(1600))
		return
	var adventure := Adventures.validated(JSON.parse_string(answer))
	if adventure.is_empty() or (not _fixed.is_empty() and (adventure.quiet_trial != _fixed.quiet_trial or adventure.direct_trial != _fixed.direct_trial)):
		_finish({},"Oppdraget manglet en gyldig rute eller fortellertekst.")
		return
	_finish(adventure,"GM-oppdraget er klart.")
