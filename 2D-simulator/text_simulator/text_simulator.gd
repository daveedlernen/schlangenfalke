class_name TextSimulator
extends Control
# The text simulator: you type German, and it becomes true in a small world. The LLM keeps
# track of the world and writes how it is now, in English. A sentence with a mistake
# changes nothing: you see the correction, and you can fix it.

# Each file in here is a short description of a scene. The LLM makes up the rest, so it's
# different every time.
const SCENES: String = "res://text_simulator/scenes"
const PROMPT: String = "res://text_simulator/prompt.txt"
const NEW_SCENE_PROMPT: String = "res://text_simulator/new_scene_prompt.txt"
# For a random scene, Godot picks one of these. If the LLM has to come up with "a random
# scene", it keeps picking the same few.
const SETTINGS: Array[String] = [
	"a farmhouse kitchen", "a train platform", "a city park", "a small bakery",
	"a beach", "a forest path", "a bedroom", "a busy market square",
	"a school classroom", "a garden", "a mountain hut", "a supermarket",
	"a riverbank", "a doctor's waiting room", "a rooftop", "a bus stop",
	"a library", "a campsite", "a living room", "an office",
	"a zoo", "a café", "a snowy village street", "a barn",
	"a harbour", "a train compartment", "a playground", "a cellar",
]
const SCHEMA: Dictionary = {
	"type": "object",
	"properties": {
		"flags": {
			"type": "object",
			"properties": {
				"correction": { "type": "string" },
				"german_ok": { "type": "boolean" },
			},
			"required": ["german_ok", "correction"],
			"additionalProperties": false,
		},
		"frame": { "type": "string" },
	},
	"required": ["frame", "flags"],
	"additionalProperties": false,
}
# Above 0, so the scenes are different and the LLM makes up more. If it's too high, the
# corrections get sloppy.
const TEMPERATURE: float = 0.9

@onready var screen: TextScreen = $Screen

# What the LLM starts with, or "" for an empty world.
var setting: String = ""
var frame: String = "The world is empty. Say something in German."
# Everything that was said so far, the way the LLM gets it.
var messages: Array = []


func open(new_setting: String) -> void:
	setting = new_setting


func _ready() -> void:
	screen.set_title("Text simulator")
	screen.sent.connect(func(typed: String) -> void: _say("SAY:\n" + typed, _read(PROMPT)))
	if not setting.is_empty():
		_say("NEW SCENE", _read(NEW_SCENE_PROMPT).replace("{SETTING}", setting))
		return
	messages.append({ "role": "assistant", "content": JSON.stringify({
		"frame": frame,
		"flags": { "german_ok": true, "correction": "" },
	}) })
	screen.show_text(frame)


func layout(wide: bool) -> void:
	screen.layout(wide)


func _say(message: String, prompt: String) -> void:
	messages.append({ "role": "user", "content": message })
	screen.set_busy(true)
	screen.show_text("Loading...")
	var reply: Dictionary = await Llm.chat([{ "role": "system", "content": prompt }] + messages, "sim_frame", SCHEMA, TEMPERATURE)
	screen.set_busy(false)
	if not reply["error"].is_empty():
		messages.pop_back()   # what you typed is still in the box, so you can send it again
		screen.show_text(frame, reply["error"])
		return

	var flags: Dictionary = reply["content"].get("flags", {})
	if not flags.get("german_ok", false):
		messages.pop_back()   # the world stays as it was, and you can fix what's in the box
		screen.write_text(frame, "❌ %s\n\nNochmal!" % flags.get("correction", ""))
		return
	messages.append({ "role": "assistant", "content": reply["written"] })
	frame = str(reply["content"].get("frame", ""))
	screen.clear_box()
	screen.write_text(frame, "Was noch?")


func _read(file: String) -> String:
	return FileAccess.get_file_as_string(file)
