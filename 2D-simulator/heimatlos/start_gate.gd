extends Control
# After you've picked voice or text, you have to say or type "Start Game" before a new life starts, or
# "Spiel starten" if you know some German.
# That way you know that your mic works, and what talking to the game is like. With anything else,
# you read what it heard, and try again.
# The controls work like the ones in life_screen.gd.

# You've said or typed it.
signal passed

const LIFE_SCREEN: GDScript = preload("res://heimatlos/life_screen.gd")

# What you say, by whether you know some German, and the language that the game listens for.
const SENTENCES: Dictionary = { false: "Start Game", true: "Spiel starten" }
const LANGUAGES: Dictionary = { false: "en", true: "de" }
const GAP: float = 16   # between the paper and the error
# How much of the screen the darker part with the big button gets. On a phone that's about as
# much as in life_screen.gd.
const BOTTOM_PART: float = 0.2525

# It opens with one of these. The jail is there right away, and you still hear it.
@export var right_sounds: Array[AudioStream]

@onready var paper: PanelContainer = $Paper
@onready var how: Label = $Paper/Lines/How
@onready var error: Label = $Error
@onready var bottom: ColorRect = $Bottom
@onready var equalizer: Control = $Equalizer
@onready var box: LineEdit = $Sentence
@onready var talk_button: Button = $Talk
@onready var keyboard_button: Button = $Keyboard
@onready var send_button: Button = $Send

var knows_german: bool = false
var wide: bool = true
# In voice mode, you've brought the box to type it instead.
var is_typing: bool = false
# You've hit Send while you were talking.
var sends_what_you_say: bool = false
# What you said last, while it waits in the box.
var said_last: String = ""
# Whether the finger went down on something that leaves the phone's keyboard open.
var keeps_keyboard: bool = false


func _ready() -> void:
	$Paper/Lines/Sentence.text = _sentence()
	talk_button.talk_language = LANGUAGES[knows_german]
	talk_button.expected = [_sentence()]
	talk_button.set_active(true)
	talk_button.changed.connect(_on_talking)
	talk_button.heard.connect(_on_heard)
	talk_button.failed.connect(_on_talk_failed)
	talk_button.went_back.connect(_stop_typing)
	keyboard_button.pressed.connect(_start_typing)
	send_button.pressed.connect(_send)
	box.text_submitted.connect(func(_text: String) -> void:
		Typewriter.clack()
		_send())
	box.text_changed.connect(_on_typed)
	box.editing_toggled.connect(_on_box_opened)
	Web.hold_keyboard(true)
	_focus_box.call_deferred()


func _exit_tree() -> void:
	Mic.keep_open(false)
	Web.hold_keyboard(false)
	DisplayServer.virtual_keyboard_hide()


# A tap anywhere but next to the box closes a phone's keyboard, see life_screen.gd.
func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	if event.pressed:
		keeps_keyboard = [box, send_button].any(func(part: Control) -> bool:
			return part.visible and part.get_global_rect().has_point(event.position))
	elif not keeps_keyboard:
		_close_keyboard()


func _sentence() -> String:
	return SENTENCES[knows_german]


# Whether it's the sentence. Capitals and punctuation don't count, because the speech model adds its own.
func is_right(said: String) -> bool:
	return _only_letters(said) == _only_letters(_sentence())


static func _only_letters(said: String) -> String:
	var letters: String = ""
	for letter: String in said.to_lower():
		letters += letter if letter.to_upper() != letter else " "
	return " ".join(letters.split(" ", false))


func _send() -> void:
	if talk_button.is_talking:
		if talk_button.has_started:
			sends_what_you_say = true
			talk_button.stop()
		return
	var sentence: String = box.text.strip_edges()
	if not sentence.is_empty():
		_set_box("")
		_check(sentence, "The game heard" if sentence == said_last else "You typed")


func _check(sentence: String, how_it_came: String) -> void:
	if is_right(sentence):
		LastingSound.play_one_of(right_sounds, get_tree())
		passed.emit()
	else:
		# This space keeps the two words on the same line.
		_show_error("%s “%s”, not “%s”." % [how_it_came, sentence.trim_suffix("."), _sentence().replace(" ", "\u00a0")])


func _show_error(problem: String) -> void:
	error.text = problem
	layout(wide)


func _on_talking(status: String) -> void:
	_show_error("")
	_set_box("")
	box.placeholder_text = status


func _on_heard(said: String) -> void:
	var sends_now: bool = sends_what_you_say or Settings.send_speech or _has_big_button()
	_stop_talking()
	if sends_now:
		_check(said, "The game heard")
	else:
		said_last = said
		_set_box(said)


# "problem" is "" if you let go before the mic was on.
func _on_talk_failed(problem: String) -> void:
	_stop_talking()
	_show_error(problem)


func _stop_talking() -> void:
	sends_what_you_say = false
	box.placeholder_text = ""
	equalizer.show_pitches("")
	_focus_box()


# Voice mode, unless you've brought the box.
func _has_big_button() -> bool:
	return Settings.voice_mode and not is_typing


func _start_typing() -> void:
	is_typing = true
	layout(wide)
	box.grab_focus()   # on a phone this opens the keyboard


func _stop_typing() -> void:
	is_typing = false
	_close_keyboard()
	layout(wide)


func _on_typed(_text: String) -> void:
	if talk_button.is_talking:
		_set_box("")
		return
	Typewriter.clack()


func _set_box(new_text: String) -> void:
	box.text = new_text
	box.caret_column = new_text.length()
	Web.set_keyboard_text(new_text)


func _focus_box() -> void:
	if not _has_big_button() and not DisplayServer.is_touchscreen_available():
		box.grab_focus()


func _close_keyboard() -> void:
	if DisplayServer.is_touchscreen_available():
		box.release_focus()


# In voice mode, closing the keyboard without a sentence brings the big button back.
func _on_box_opened(is_open: bool) -> void:
	box.caret_force_displayed = is_open and DisplayServer.is_touchscreen_available()
	if not is_open and is_typing and box.text.is_empty():
		is_typing = false
		layout.call_deferred(wide)


func layout(is_wide: bool) -> void:
	wide = is_wide
	is_typing = is_typing and Settings.voice_mode
	Mic.keep_open(Settings.voice_mode)
	var has_big_button: bool = _has_big_button()
	if has_big_button != talk_button.is_big and talk_button.is_talking:
		talk_button.cancel()
		_stop_talking()
	talk_button.set_big(has_big_button)
	talk_button.is_way_back = is_typing
	talk_button.theme_type_variation = &"BigTalkButton" if has_big_button else &"SendButton"
	for part: Control in [bottom, equalizer, keyboard_button]:
		part.visible = has_big_button
	for part: Control in [box, send_button]:
		part.visible = not has_big_button
	how.text = "Say out loud:" if has_big_button else "Type:"

	var top: float
	if has_big_button:
		var height: float = clampf(roundf(size.y * BOTTOM_PART), LIFE_SCREEN.BOTTOM_HEIGHT, LIFE_SCREEN.TALLEST_BOTTOM)
		top = size.y - height
		_layout_bottom(Rect2(0, top, size.x, height))
	else:
		top = size.y - (86.0 if wide else 72.0)
		_layout_box()
	paper.size = Vector2.ZERO
	paper.position = (Vector2(size.x, top) / 2 - paper.size / 2).round()
	error.size = Vector2(minf(size.x - 32, 480), 0)
	error.position = Vector2(roundf((size.x - error.size.x) / 2), paper.position.y + paper.size.y + GAP)


func _layout_bottom(part: Rect2) -> void:
	bottom.position = part.position
	bottom.size = part.size
	keyboard_button.size = Vector2(54, 48)
	keyboard_button.position = Vector2(12, part.end.y - 60)
	equalizer.position = part.position + Vector2(23.5, 20)
	talk_button.size = Vector2.ONE * LIFE_SCREEN.BIG_BUTTON_SIZE
	talk_button.position = part.get_center() - Vector2(0, 5) - talk_button.size / 2


func _layout_box() -> void:
	send_button.text = "Send" if wide else "↑"
	send_button.add_theme_font_size_override("font_size", 18 if wide else 24)
	box.add_theme_font_size_override("font_size", 21 if wide else 16)
	var height: float = 50 if wide else 48
	var margin: float = 20 if wide else 12
	var gap: float = 10 if wide else 8
	var y: float = size.y - (68.0 if wide else 60.0)
	send_button.size = Vector2(104 if wide else 46, height)
	send_button.position = Vector2(size.x - margin - send_button.size.x, y)
	talk_button.size = Vector2(50 if wide else 46, height)
	talk_button.position = Vector2(send_button.position.x - gap - talk_button.size.x, y)
	box.position = Vector2(margin, y)
	box.size = Vector2(talk_button.position.x - gap - margin, height)
