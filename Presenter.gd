class_name Presenter
extends Node

const REVEAL_SPEED: float = 0.005

@onready var output: RichTextLabel = $"../RichTextLabel"

var full_text: String = ""
var reveal_index: int = 0
var _typing: bool = false
var _skip: bool = false

func _ready() -> void:
	output.bbcode_enabled = false

func show_instant(text: String) -> void:
	_skip = true          # kill any running typewriter
	full_text = text
	output.text = text

func show_frame(frame_text: String) -> void:
	full_text = frame_text
	output.text = ""
	reveal_index = 0
	_typing = true
	_skip = false
	_reveal_next_char()

func skip() -> void:
	print("skip() called, _typing = ", _typing)   # DEBUG
	if _typing:
		_skip = true

func _reveal_next_char() -> void:
	if _skip:
		# jump straight to the full text and stop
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
