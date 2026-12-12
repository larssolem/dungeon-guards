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
	var body := JSON.stringify({
		"model": model, "prompt": prompt, "stream": false, "think": false,
		"format": Adventures.schema(fixed), "options": {"num_ctx": 4096, "num_predict": 500},
	})
	_fixed = fixed.duplicate()
	_pending = true
	var error := request(ENDPOINT, ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	if error != OK:
		_pending = false
		finished.emit({}, "Forbindelsen til Ollama kunne ikke startes.")


func _receive(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_pending = false
	if result != RESULT_SUCCESS:
		finished.emit({}, "Ingen respons fra Ollama på 127.0.0.1:11434.")
		return
	if code != 200:
		finished.emit({}, "Ollama svarte HTTP %d. Sjekk at modellen er lastet ned." % code)
		return
	var envelope: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not envelope is Dictionary or not envelope.get("response") is String:
		finished.emit({}, "Ollama svarte i et ukjent format.")
		return
	var adventure := Adventures.validated(JSON.parse_string(envelope.response))
	if adventure.is_empty() or (_fixed.has("quiet_trial") and _fixed.has("direct_trial") and (adventure.quiet_trial != _fixed.quiet_trial or adventure.direct_trial != _fixed.direct_trial)):
		finished.emit({}, "Oppdraget manglet en gyldig rute eller fortellertekst.")
		return
	finished.emit(adventure, "GM-oppdraget er klart.")
