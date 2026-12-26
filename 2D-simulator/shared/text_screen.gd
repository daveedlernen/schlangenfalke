class_name TextScreen
extends Control
# The screen of a game that's only text: the title, the text and the box you type in.
# Schlangenfalke and the text simulator both use it.

# What you typed. It stays in the box until clear_box().
signal sent(typed: String)

# NotoColorEmoji.ttf doesn't have the skin tones, because it's half as big without them.
const SKIN_TONES: Array[int] = [0x1F3FB, 0x1F3FC, 0x1F3FD, 0x1F3FE, 0x1F3FF]

@onready var bar: TitleBar = $Bar
@onready var scroll: ScrollContainer = $Scroll
@onready var margin: MarginContainer = $Scroll/Margin
@onready var text: RichTextLabel = $Scroll/Margin/Text
@onready var box: LineEdit = $Box
@onready var send_button: Button = $Send

# How many letters of the text you can see, while it's being written.
var letters: float = 0


func _ready() -> void:
	send_button.pressed.connect(_send)
	box.text_submitted.connect(func(_text: String) -> void: _send())
	box.gui_input.connect(_on_box_input)
	scroll.gui_input.connect(_on_text_input)
	if not DisplayServer.is_touchscreen_available():
		box.grab_focus()


func _exit_tree() -> void:
	Llm.cancel()


func set_title(title: String) -> void:
	$Bar.set_title(title)


# "below" is what comes after the text, like a question or a correction.
func show_text(new_text: String, below: String = "") -> void:
	if not below.is_empty():
		new_text += "\n\n" + below
	for tone: int in SKIN_TONES:
		new_text = new_text.replace(char(tone), "")
	text.text = new_text
	scroll.scroll_vertical = 0
	skip()


# The same, but letter by letter.
func write_text(new_text: String, below: String = "") -> void:
	show_text(new_text, below)
	letters = 0
	text.visible_characters = 0


# Shows all of the text right away.
func skip() -> void:
	text.visible_characters = -1


# One letter per frame, and never more than 200 per second.
func _process(delta: float) -> void:
	if text.visible_characters < 0:
		return
	letters += minf(delta * 200, 1)
	text.visible_characters = int(letters)
	if text.visible_characters >= text.get_total_character_count():
		skip()


# While the LLM writes, you can't type.
func set_busy(busy: bool) -> void:
	send_button.disabled = busy
	box.editable = not busy
	if DisplayServer.is_touchscreen_available():
		if busy:
			box.release_focus()   # closes the keyboard, so you can see more of the text
	elif not busy:
		box.grab_focus()
		box.edit()
		box.caret_column = box.text.length()


func clear_box() -> void:
	box.clear()


# The game is over, so there's nothing left to type.
func hide_box() -> void:
	box.hide()
	send_button.hide()


func _send() -> void:
	var typed: String = box.text.strip_edges()
	if box.editable and not typed.is_empty():
		sent.emit(typed)


func _on_box_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		skip()
		accept_event()   # otherwise Tab goes on to the next button


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.physical_keycode == KEY_PAGEDOWN:
		skip()


# A phone has no Tab key, so there you tap the text.
func _on_text_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		skip()


func layout(wide: bool) -> void:
	bar.layout(wide)
	var column: float = minf(760, size.x - 64) if wide else size.x
	var left: float = (size.x - column) / 2
	var edge: float = 0 if wide else 12   # next to the box and the button
	var box_height: float = 50 if wide else 48
	var bottom: float = 24 if wide else 12

	box.position = Vector2(left + edge, size.y - bottom - box_height)
	send_button.size = Vector2(104 if wide else 46, box_height)
	send_button.position = Vector2(left + column - edge - send_button.size.x, box.position.y)
	box.size = Vector2(send_button.position.x - (14 if wide else 8) - box.position.x, box_height)
	box.add_theme_font_size_override("font_size", 21 if wide else 16)
	send_button.text = "Send" if wide else "↑"
	send_button.add_theme_font_size_override("font_size", 18 if wide else 24)

	var text_edge: float = 0 if wide else 20
	scroll.position = Vector2(left + text_edge, bar.size.y)
	scroll.size = Vector2(column - text_edge * 2, maxf(box.position.y - bar.size.y - 12, 0))
	margin.add_theme_constant_override("margin_top", 34 if wide else 22)
	text.add_theme_font_size_override("normal_font_size", 21 if wide else 18)
	text.add_theme_constant_override("line_separation", 6 if wide else 5)
