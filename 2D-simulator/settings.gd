extends Node
# What you pick in the Menu, and the key. Everything else asks this file for them.

# "own" is what the menu shows. "english" is what the prompts use.
const LANGUAGES: Dictionary = {
	"en": { "own": "English", "english": "English" },
	"es": { "own": "Español", "english": "Spanish" },
	"de": { "own": "Deutsch", "english": "German" },
	"fr": { "own": "Français", "english": "French" },
	"tl": { "own": "Tagalog", "english": "Tagalog" },
}

# Slang saves its key under the same name, so a tab that already has slang's key
# doesn't ask for it again.
const SAVED_KEY_NAME: String = "openrouter_key"
const SAVED_FILE: String = "user://settings.cfg"   # only used outside a browser

var input_language: String = "de"
var output_language: String = "en"
# Whether what you say into the mic is sent right away. Otherwise it waits in the
# box, so you can fix it first.
var send_speech: bool = false
var key: String = ""
# True once OpenRouter has accepted the key, false again if it's ever refused.
var key_works: bool = false
# Why the key stopped working in the middle of a scene. The main menu shows it.
var key_problem: String = ""


func _ready() -> void:
	if Web.in_browser:
		input_language = _known(Web.load_text("localStorage", "2d_input_language"), input_language)
		output_language = _known(Web.load_text("localStorage", "2d_output_language"), output_language)
		send_speech = Web.load_text("localStorage", "2d_send_speech") == "on"
		key = Web.load_text("sessionStorage", SAVED_KEY_NAME)
		return

	var file: ConfigFile = ConfigFile.new()
	if file.load(SAVED_FILE) == OK:
		input_language = _known(str(file.get_value("languages", "input", "")), input_language)
		output_language = _known(str(file.get_value("languages", "output", "")), output_language)
		send_speech = file.get_value("speech", "send", false) == true
		key = str(file.get_value("auth", "api_key", ""))


func save() -> void:
	if Web.in_browser:
		Web.save_text("localStorage", "2d_input_language", input_language)
		Web.save_text("localStorage", "2d_output_language", output_language)
		Web.save_text("localStorage", "2d_send_speech", "on" if send_speech else "")
		Web.save_text("sessionStorage", SAVED_KEY_NAME, key)
		return

	var file: ConfigFile = ConfigFile.new()
	file.set_value("languages", "input", input_language)
	file.set_value("languages", "output", output_language)
	file.set_value("speech", "send", send_speech)
	file.set_value("auth", "api_key", key)
	file.save(SAVED_FILE)


func _known(language: String, otherwise: String) -> String:
	return language if LANGUAGES.has(language) else otherwise
