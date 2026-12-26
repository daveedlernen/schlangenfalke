class_name Schlangenfalke
extends Control
# Schlangenfalke: you're Slang, a baby snake who wants to eat the egg. The LLM tells the
# story one frame at a time. What you type is a click, and the next frame is what comes of
# it. The LLM gets every frame and click so far. Godot only remembers whether the egg has
# been eaten.

# The story can start with any of the files in here. They're called "<id> - <name>.txt".
const OPENINGS: String = "res://schlangenfalke/openings"
const PROMPT: String = "res://schlangenfalke/prompt.txt"
const SCHEMA: Dictionary = {
	"type": "object",
	"properties": {
		"flags": {
			"type": "object",
			"properties": {
				"egg_eaten_this_turn": { "type": "integer", "enum": [0, 1] },
				"moved_through": { "type": "string" },
			},
			"required": ["egg_eaten_this_turn"],
			"additionalProperties": false,
		},
		"frame": { "type": "string" },
	},
	"required": ["frame", "flags"],
	"additionalProperties": false,
}
const WHAT_NEXT: String = "WHAT NEXT, SLANG? 🐍"
const ENDING: String = "Slang is full. Slang is happy.\n\n[THE END]"

@onready var screen: TextScreen = $Screen

var frame: String
# Every frame and click so far, the way the LLM gets them.
var messages: Array = []
# Something the LLM has to put into the next frame. It's only sent once.
var command: String = ""


# "opening" is the name of a file in openings/, without ".txt".
func open(opening: String) -> void:
	frame = FileAccess.get_file_as_string("%s/%s.txt" % [OPENINGS, opening])
	messages.append({ "role": "assistant", "content": JSON.stringify({
		"frame": frame,
		"flags": { "egg_eaten_this_turn": 0 },
	}) })


func _ready() -> void:
	screen.set_title("Schlangenfalke")
	screen.sent.connect(_click)
	screen.show_text(frame)


func layout(wide: bool) -> void:
	screen.layout(wide)


# The Menu has a button for this, to see what the story makes of it.
func let_skar_attack() -> void:
	command = "[DM COMMAND] Skar has started to attack Slang."


func _click(typed: String) -> void:
	messages.append({ "role": "user", "content": "CLICK:\n" + typed })
	screen.set_busy(true)
	screen.show_text("Loading...")
	var prompt: String = FileAccess.get_file_as_string(PROMPT)
	if not command.is_empty():
		prompt += "\n\n---\n\n" + command
		command = ""
	var reply: Dictionary = await Llm.chat([{ "role": "system", "content": prompt }] + messages, "scene_frame", SCHEMA)
	screen.set_busy(false)
	if not reply["error"].is_empty():
		messages.pop_back()   # what you typed is still in the box, so you can send it again
		screen.show_text(frame, reply["error"])
		return

	messages.append({ "role": "assistant", "content": reply["written"] })
	frame = str(reply["content"].get("frame", ""))
	screen.clear_box()
	if reply["content"].get("flags", {}).get("egg_eaten_this_turn") == 1:
		_end()
	else:
		screen.write_text(frame, WHAT_NEXT)


# There's only one egg, so the story is over.
func _end() -> void:
	screen.hide_box()
	screen.show_text("...")
	await get_tree().create_timer(2).timeout
	screen.write_text(frame, ENDING)
