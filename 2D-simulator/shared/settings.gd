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
# It used to be "2d_speech_model". Whoever still has Scribe saved under that name gets Voxtral.
const SAVED_SPEECH_MODEL: String = "2d_voice_model"
const SAVED_FILE: String = "user://settings.cfg"   # only used outside a browser

var input_language: String = "de"
var output_language: String = "en"
# Whether what you say into the mic is sent right away. Otherwise it waits in the
# box, so you can fix it first.
var send_speech: bool = false
# How many seconds you have to be silent until the mic stops by itself.
var silence: int = 2
# One of SPEECH_MODELS.
var speech_model: String = "voxtral"
# Whether Heimatlos has one big button that you hold while you talk, and no text box. You can
# only turn this on where there's debug.
var voice_mode: bool = false
# Whether the people in Heimatlos say their lines out loud, see voices.gd.
var voices: bool = true
# One of the versions in palette.gd.
var colors: String = "muted"
# One of the names in typewriter.gd.
var typewriter: String = "touch_of_bright"
# How big the letters of the text in Heimatlos are, as a part of their normal size.
var letters: float = 1
# Which tips in Heimatlos you've already had, in any life, see needs_tip() in run.gd.
var tips: PackedStringArray = []
var key: String = ""
# The address of the Worker that has the keys, and the password for it, see worker/README.md.
# With these the game doesn't need a key. The Worker's page opens the game with both.
var worker: String = ""
var password: String = ""
# True once OpenRouter has accepted the key or the Worker the password, false again if it's
# ever refused.
var key_works: bool = false
# Why the key stopped working in the middle of a scene. The main menu shows it.
var key_problem: String = ""


func _ready() -> void:
	if Web.in_browser:
		input_language = _known(Web.load_text("localStorage", "2d_input_language"), input_language)
		output_language = _known(Web.load_text("localStorage", "2d_output_language"), output_language)
		send_speech = Web.load_text("localStorage", "2d_send_speech") == "on"
		silence = _known_silence(Web.load_text("localStorage", "2d_silence"))
		if Web.has_debug():   # all the pages share what's saved
			speech_model = _known_speech_model(Web.load_text("localStorage", SAVED_SPEECH_MODEL))
			voice_mode = Web.load_text("localStorage", "2d_voice_mode") == "on"
		voices = Web.load_text("localStorage", "2d_voices") != "off"
		typewriter = _known_typewriter(Web.load_text("localStorage", "2d_typewriter"))
		colors = _known_colors(Web.load_text("localStorage", "2d_colors"))
		letters = _known_letters(Web.load_text("localStorage", "2d_letters"))
		tips = Web.load_text("localStorage", "2d_tips").split(" ", false)
		key = Web.load_text("sessionStorage", SAVED_KEY_NAME)
		_load_worker()
		return

	var file: ConfigFile = ConfigFile.new()
	if file.load(SAVED_FILE) == OK:
		input_language = _known(str(file.get_value("languages", "input", "")), input_language)
		output_language = _known(str(file.get_value("languages", "output", "")), output_language)
		send_speech = file.get_value("speech", "send", false) == true
		silence = _known_silence(str(file.get_value("speech", "silence", "")))
		speech_model = _known_speech_model(str(file.get_value("speech", SAVED_SPEECH_MODEL, "")))
		voice_mode = file.get_value("speech", "voice_mode", false) == true
		voices = file.get_value("sounds", "voices", true) == true
		typewriter = _known_typewriter(str(file.get_value("sounds", "typewriter", "")))
		colors = _known_colors(str(file.get_value("pictures", "colors", "")))
		letters = _known_letters(str(file.get_value("text", "letters", "")))
		tips = str(file.get_value("text", "tips", "")).split(" ", false)
		key = str(file.get_value("auth", "api_key", ""))


func save() -> void:
	if Web.in_browser:
		Web.save_text("localStorage", "2d_input_language", input_language)
		Web.save_text("localStorage", "2d_output_language", output_language)
		Web.save_text("localStorage", "2d_send_speech", "on" if send_speech else "")
		Web.save_text("localStorage", "2d_silence", str(silence))
		if Web.has_debug():
			Web.save_text("localStorage", SAVED_SPEECH_MODEL, speech_model)
			Web.save_text("localStorage", "2d_voice_mode", "on" if voice_mode else "")
		Web.save_text("localStorage", "2d_voices", "" if voices else "off")
		Web.save_text("localStorage", "2d_typewriter", typewriter)
		Web.save_text("localStorage", "2d_colors", colors)
		Web.save_text("localStorage", "2d_letters", str(letters))
		Web.save_text("localStorage", "2d_tips", " ".join(tips))
		Web.save_text("sessionStorage", SAVED_KEY_NAME, key)
		return

	var file: ConfigFile = ConfigFile.new()
	file.set_value("languages", "input", input_language)
	file.set_value("languages", "output", output_language)
	file.set_value("speech", "send", send_speech)
	file.set_value("speech", "silence", silence)
	file.set_value("speech", SAVED_SPEECH_MODEL, speech_model)
	file.set_value("speech", "voice_mode", voice_mode)
	file.set_value("sounds", "voices", voices)
	file.set_value("sounds", "typewriter", typewriter)
	file.set_value("pictures", "colors", colors)
	file.set_value("text", "letters", letters)
	file.set_value("text", "tips", " ".join(tips))
	file.set_value("auth", "api_key", key)
	file.save(SAVED_FILE)


# Local storage keeps it for every tab and every branch's page, so it's once per browser.
func _load_worker() -> void:
	var link: Dictionary = Web.take_from_address()
	var address: String = link.get("worker", "")
	if address.begins_with("https://") or address.begins_with("http://localhost:"):
		Web.save_text("localStorage", "2d_worker", address)
		Web.save_text("localStorage", "2d_worker_password", link.get("password", ""))
	worker = Web.load_text("localStorage", "2d_worker")
	password = Web.load_text("localStorage", "2d_worker_password")


func _known(language: String, otherwise: String) -> String:
	return language if LANGUAGES.has(language) else otherwise


func _known_silence(saved: String) -> int:
	return saved.to_int() if saved.to_int() in SILENCES else silence


func _known_speech_model(saved: String) -> String:
	return saved if SPEECH_MODELS.has(saved) else speech_model


func _known_typewriter(saved: String) -> String:
	return saved if Typewriter.NAMES.has(saved) else typewriter


func _known_colors(saved: String) -> String:
	return saved if Palette.ALL.has(saved) else colors


func _known_letters(saved: String) -> float:
	return clampf(saved.to_float(), TurnList.SMALLEST, TurnList.BIGGEST) if saved.is_valid_float() else letters
