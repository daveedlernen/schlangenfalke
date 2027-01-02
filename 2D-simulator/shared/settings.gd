extends Node
# What you pick in the Menu, the key, and which tips you've had. Everything else asks this file
# for them.

# "own" is what the menu shows. "english" is what the prompts use.
# "accents" are the letters it has besides a to z, also the ones in words like "Café".
const LANGUAGES: Dictionary = {
	"en": { "own": "English", "english": "English", "accents": "é" },
	"es": { "own": "Español", "english": "Spanish", "accents": "áéíóúüñ" },
	"de": { "own": "Deutsch", "english": "German", "accents": "äöüßéà" },
	"fr": { "own": "Français", "english": "French", "accents": "àâæçéèêëîïôœùûüÿ" },
	"tl": { "own": "Tagalog", "english": "Tagalog", "accents": "ñ" },
}

# What you can pick for "silence".
const SILENCES: Array[int] = [1, 2, 3, 4, 5]

# What turns your speech into text. You can only pick another one where there's debug, and
# everybody else gets the first one. The ones with "key_terms" can be told what to expect, see
# transcribe() in llm.gd. OpenRouter refuses the request if you tell one of the others.
const SPEECH_MODELS: Dictionary = {
	"voxtral": { "name": "Voxtral", "id": "mistralai/voxtral-small-transcribe-3-1", "key_terms": true },
	"scribe": { "name": "Scribe", "id": "elevenlabs/scribe-v3", "key_terms": true },
	"whisper": { "name": "Whisper", "id": "openai/whisper-large-v3-turbo" },
	"qwen": { "name": "Qwen", "id": "qwen/qwen3-asr-1.7b" },
	"nemotron": { "name": "Nemotron", "id": "nvidia/nemotron-3.5-transcribe" },
	"fish": { "name": "Fish (free)", "id": "fish-audio/transcribe-2-pro:free" },
}

# Slang saves its key under the same name, so a tab that already has slang's key
# doesn't ask for it again.
const SAVED_KEY_NAME: String = "openrouter_key"
const SAVED_FILE: String = "user://settings.cfg"   # only used outside a browser
# The only Worker the game sends anything to, without a slash at the end. A new Worker's address
# has to go in here, see worker/README.md.
const WORKER: String = "https://schlangenfalke.dsanosa.workers.dev"

var input_language: String = "de"
var output_language: String = "en"
# Whether what you say into the mic is sent right away. Otherwise it waits in the
# box, so you can fix it first.
var send_speech: bool = false
# How many seconds you have to be silent until the mic stops by itself.
var silence: int = 2
# One of SPEECH_MODELS.
var speech_model: String = "voxtral"
# Whether Heimatlos has one big button that you hold while you talk, and no text box. The
# phrase menu then says the phrases out loud, and doesn't copy them.
var voice_mode: bool = false
# One of the versions in palette.gd.
var colors: String = "muted"
# One of the names in typewriter.gd.
var typewriter: String = "touch_of_bright"
# How big the letters of the text in Heimatlos are, as a part of their normal size.
var letters: float = 1
# Which tips in Heimatlos you've already had, in any life, see needs_tip() in run.gd.
var tips: PackedStringArray = []
var key: String = ""
# WORKER once its page has opened the game in this browser, otherwise empty, and the password for it.
# With these the game doesn't need a key. The Worker's page opens the game with both.
var worker: String = ""
var password: String = ""
# True once OpenRouter has accepted the key or the Worker the password, false again if it's
# ever refused.
var key_works: bool = false
# Why the key stopped working in the middle of a scene. The main menu shows it.
var key_problem: String = ""


# Everything that's saved, in a browser in its storage, and on a computer in SAVED_FILE. A new setting only
# needs its name here, with {}. The rest is for the ones that were already saved under another name, or
# that can't be just anything:
#   browser    what it's called there, otherwise "2d_" and its name
#   file       its section and its name there, otherwise it's in "settings" under its name
#   options    what it can be. If something else was saved, like colors that aren't there anymore, it's
#              what it is above
#   range      the same for a number that can be anything in between
#   is_debug   it's only saved where there's debug, because all the pages in a browser share the rest
#   for_tab    a browser forgets it once you close the tab
func _all_saved() -> Dictionary:
	return {
		"input_language": { "file": ["languages", "input"], "options": LANGUAGES.keys() },
		"output_language": { "file": ["languages", "output"], "options": LANGUAGES.keys() },
		"send_speech": { "file": ["speech", "send"] },
		"silence": { "file": ["speech", "silence"], "options": SILENCES },
		# It used to be "2d_speech_model". Whoever still has Scribe saved under that name gets Voxtral.
		"speech_model": { "browser": "2d_voice_model", "file": ["speech", "2d_voice_model"], "options": SPEECH_MODELS.keys(), "is_debug": true },
		"voice_mode": { "file": ["speech", "voice_mode"] },
		"typewriter": { "file": ["sounds", "typewriter"], "options": Typewriter.NAMES.keys() },
		"colors": { "file": ["pictures", "colors"], "options": Palette.ALL.keys() },
		"letters": { "file": ["text", "letters"], "range": [TurnList.SMALLEST, TurnList.BIGGEST] },
		"tips": { "file": ["text", "tips"] },
		"key": { "browser": SAVED_KEY_NAME, "file": ["auth", "api_key"], "for_tab": true },
	}


func _ready() -> void:
	if Web.in_browser:
		var saved: Dictionary = _all_saved()
		for setting: String in saved:
			if not saved[setting].has("is_debug") or Web.has_debug():
				_take(setting, saved[setting], Web.load_text(_storage(saved[setting]), _browser_name(setting, saved[setting])))
		_load_worker()
		return

	var file: ConfigFile = ConfigFile.new()
	if file.load(SAVED_FILE) == OK:
		take_from(file)


func save() -> void:
	if not Web.in_browser:
		as_file().save(SAVED_FILE)
		return
	var saved: Dictionary = _all_saved()
	for setting: String in saved:
		if not saved[setting].has("is_debug") or Web.has_debug():
			Web.save_text(_storage(saved[setting]), _browser_name(setting, saved[setting]), _as_text(get(setting)))


func as_file() -> ConfigFile:
	var file: ConfigFile = ConfigFile.new()
	var saved: Dictionary = _all_saved()
	for setting: String in saved:
		var at: Array = saved[setting].get("file", ["settings", setting])
		var value: Variant = get(setting)
		file.set_value(at[0], at[1], _as_text(value) if value is PackedStringArray else value)
	return file


func take_from(file: ConfigFile) -> void:
	var saved: Dictionary = _all_saved()
	for setting: String in saved:
		var at: Array = saved[setting].get("file", ["settings", setting])
		_take(setting, saved[setting], _as_text(file.get_value(at[0], at[1], "")))


func _storage(entry: Dictionary) -> String:
	return "sessionStorage" if entry.has("for_tab") else "localStorage"


func _browser_name(setting: String, entry: Dictionary) -> String:
	return entry.get("browser", "2d_" + setting)


func _as_text(value: Variant) -> String:
	if value is bool:
		return "on" if value else "off"
	return " ".join(value) if value is PackedStringArray else str(value)


# "text" is what was saved, or "" for nothing. If the setting can't be that, it stays what it is.
func _take(setting: String, entry: Dictionary, text: String) -> void:
	if text.is_empty():
		return
	var value: Variant = text
	match typeof(get(setting)):
		TYPE_BOOL:
			value = text == "on"
		TYPE_INT:
			value = text.to_int()
		TYPE_FLOAT:
			value = text.to_float() if text.is_valid_float() else get(setting)
		TYPE_PACKED_STRING_ARRAY:
			value = text.split(" ", false)
	if entry.has("range"):
		value = clampf(value, entry["range"][0], entry["range"][1])
	if not entry.has("options") or value in entry["options"]:
		set(setting, value)


# Local storage keeps it for every tab and every branch's page, so it's once per browser.
func _load_worker() -> void:
	var link: Dictionary = Web.take_from_address()
	if link.get("worker", "") == WORKER:
		Web.save_text("localStorage", "2d_worker", WORKER)
		Web.save_text("localStorage", "2d_worker_password", link.get("password", ""))
	if Web.load_text("localStorage", "2d_worker") != WORKER:
		return   # also ignores a different address that was saved earlier
	worker = WORKER
	password = Web.load_text("localStorage", "2d_worker_password")
