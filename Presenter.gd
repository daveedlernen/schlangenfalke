class_name Presenter
extends Node

const REVEAL_SPEED: float = 0.005

@onready var output: RichTextLabel = $"../Column/StoryScroll/RichTextLabel"

var full_text: String = ""
var reveal_index: int = 0
var _typing: bool = false
var _skip: bool = false

func _ready() -> void:
	output.bbcode_enabled = false

# Updated to support an optional footer
func show_instant(text: String, footer: String = "") -> void:
	_skip = true
	full_text = text + (footer if footer != "" else "")
	if footer != "":
		full_text = text + "\n\n" + footer
	output.text = full_text

# Updated to support an optional footer
func show_frame(frame_text: String, footer_text: String = "") -> void:
	# Combine the story and the footer into the full_text variable
	if footer_text != "":
		full_text = frame_text + "\n\n" + footer_text
	else:
		full_text = frame_text
		
	output.text = ""
	reveal_index = 0
	_typing = true
	_skip = false
	_reveal_next_char()

func skip() -> void:
	if _typing:
		_skip = true

func _reveal_next_char() -> void:
	if _skip:
		output.text = full_text
		_typing = false
		return

	if reveal_index >= full_text.length():
		_typing = false
		return

	output.text += full_text.substr(reveal_index, 1)
	reveal_index += 1

	await get_tree().create_timer(REVEAL_SPEED).timeout
	_reveal_next_char()
