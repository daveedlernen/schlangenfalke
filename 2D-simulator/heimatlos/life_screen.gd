extends Control
# The screen of a life in Heimatlos: the place you're in, how you're doing, what you can
# say, the text and the box you type in. This is also where a turn happens, from your
# sentence to the line you read. Unlike in the 2D simulator, time passes and you go
# places. Time only passes when you say something, except at work as a greeter, where
# there's a timer.

# Your evening is over, and you go to bed.
signal day_over

const STATUS_HEIGHT: float = 78
# How much room the Menu button takes up on a phone. It's in main.gd.
const MENU_WIDTH: float = 120
# What stays the same on a phone while there's a timer. The picture is about this part of
# the screen, so that there's room for the text and the keyboard below it. The text gets
# what's left between the picture and the keyboard, and this much until the keyboard opens.
const TIMED_PICTURE: float = 0.36
const TIMED_TEXT: float = 100
const TIMED_TEXT_SMALLEST: float = 64

@onready var picture: Control = $Picture
@onready var tags: Control = $Tags
@onready var side: Panel = $Side
@onready var text: TurnList = $Text
@onready var box: LineEdit = $Sentence
@onready var send_button: Button = $Send
@onready var status: Control = $Status
@onready var stats_menu: Control = $StatsMenu
@onready var phrase_menu: Control = $PhraseMenu
@onready var popup: Control = $Popup
@onready var bubble: Control = $SpeechBubble
@onready var timer: Control = $Timer

var scene: LifeScene
var wide: bool = true
var busy: bool = false
var is_bedtime: bool = false
# The last few sentences, so the LLM knows who "sie" is.
var before: PackedStringArray = []
# Whether a phone's keyboard stays open.
var holds_keyboard: bool = false
# How big the screen is without the keyboard.
var whole: Vector2 = Vector2.ZERO
# How much of its height is left above the keyboard, or 0 if it hasn't been open yet.
var above_keyboard: float = 0
# Whether you've said something since you got here.
var has_talked: bool = false


func _ready() -> void:
	send_button.pressed.connect(_send)
	box.text_submitted.connect(func(_text: String) -> void:
		if _can_type() or scene.is_feedback():   # Enter goes on from there
			Typewriter.clack()
		_send())
	box.text_changed.connect(_on_typed)
	box.gui_input.connect(_on_box_input)
	phrase_menu.button.toggled.connect(func(is_open: bool) -> void:
		if is_open:
			_close_keyboard())   # so there's room for the list
	text.height_changed.connect(func() -> void: layout.call_deferred(wide))
	popup.started.connect(_start)
	_open_place()
	_add_next(text.new_turn(), scene.opening())
	_show_life()
	if not popup.visible and not DisplayServer.is_touchscreen_available():
		box.grab_focus()


func _exit_tree() -> void:
	Llm.cancel()
	if holds_keyboard:
		Web.hold_keyboard(false)
		DisplayServer.virtual_keyboard_hide()


# The timer waits for you to read the popup, and for the LLM to read your sentence. It
# doesn't wait while you look at the phrases.
func _process(delta: float) -> void:
	stats_menu.visible = scene.is_timed() and not popup.visible
	timer.visible = scene.seconds_left() > 0 and not popup.visible
	timer.show_running(not busy)
	# A tap on a button takes the focus from the box, but you're still typing into it.
	if holds_keyboard and not box.is_editing() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		box.edit()
	if not timer.visible or busy:
		return
	var clock: String = Run.clock()
	scene.pass_time(delta)
	timer.show_seconds(scene.seconds_left())
	if Run.clock() != clock:
		_show_stats()
	if scene.seconds_left() <= 0:
		timer.hide()
		box.clear()


# Against the clock you can't, from when you hit Send until the next customer comes.
func _can_type() -> bool:
	return not scene.is_feedback() and not (busy and scene.is_timed())


func _on_typed(_text: String) -> void:
	if not _can_type():
		_set_box("")
		return
	Typewriter.clack()
	phrase_menu.close()
	stats_menu.close()


# One turn. The correction and what you do come back together, the place decides what
# happens, and the text is written from that. From top to bottom, you see that text, the
# correction if there is one, what you typed, and what comes next. Against the clock, what
# comes next is on its own screen.
func _send() -> void:
	if is_bedtime:
		day_over.emit()
		return
	if scene.is_feedback():
		_next()
		return
	var sentence: String = box.text.strip_edges()
	if busy or sentence.is_empty() or not scene.can_talk():
		return
	var is_timed: bool = scene.is_timed()
	_set_busy(true)
	_set_box("")
	has_talked = true
	_show_hint()
	scene.start_turn()
	if scene.has_speech_bubble():
		_place_bubble()
		bubble.say(sentence)
	_close_keyboard()   # so you can see the picture
	var turn: VBoxContainer = null if is_timed else _new_turn(sentence)
	var check: Dictionary = await Llm.check_sentence(sentence, before, scene)
	if is_timed:   # until now you still read who's in front of you
		turn = _new_turn(sentence)
	var output: RichTextLabel = turn.get_child(0)
	var typed: RichTextLabel = turn.get_child(1)
	if not check["error"].is_empty():
		text.show_problem(output, check["error"])
		if box.text.is_empty():
			typed.hide()   # it goes back into the box
			_set_box(sentence)
		_set_busy(false)
		return

	var had_mistake: bool = not check["correction"].is_empty()
	var result: Dictionary
	var place: String = Run.life["place"]
	if had_mistake:
		text.add_correction(turn, sentence, check["correction"], "" if is_timed else check["why"])
		turn.move_child(typed, -1)
		result = scene.apply_mistake()
	else:
		result = scene.apply(check["set_node"])
		before.append(sentence)
		before = before.slice(-3)

	if Run.life["place"] != place:
		_leave_place(output)
	else:
		await _write(output, sentence, had_mistake, result)
		if scene.is_feedback():
			_show_life()
			layout(wide)
		else:
			_finish_turn(turn)
	_set_busy(false)


func _new_turn(sentence: String) -> VBoxContainer:
	var turn: VBoxContainer = text.new_turn()
	text.add_line(turn, "…", TurnList.GREY, TurnList.OUTPUT_SIZE)
	text.add_line(turn, TurnList.plain(sentence), TurnList.LIGHT_GREY, TurnList.TYPED_SIZE, &"SansText")
	return turn


# You've read the feedback.
func _next() -> void:
	_finish_turn(text.new_turn())
	if not DisplayServer.is_touchscreen_available():
		box.grab_focus()   # you may have clicked on the button


# The text for what happened. A place has some of it ready.
func _write(output: RichTextLabel, sentence: String, had_mistake: bool, result: Dictionary) -> void:
	var line: String = scene.line(result, had_mistake)
	if line.is_empty():
		var written: Dictionary = await Llm.write_text(sentence, had_mistake, result, scene)
		if not written["error"].is_empty():
			text.show_problem(output, written["error"])
			return
		line = written["text"]
	text.show_text(output, line)


# Your sentence took you somewhere else. You read what it's like there.
func _leave_place(output: RichTextLabel) -> void:
	scene.finish_turn()
	if Run.life["place"] == "bed":
		day_over.emit()
		return
	_open_place()
	text.show_text(output, scene.opening())
	output.visible = not output.text.is_empty()
	_show_life()
	layout(wide)


# Time passes, and that can end the evening or close the place you're in.
func _finish_turn(turn: VBoxContainer) -> void:
	var place: String = Run.life["place"]
	scene.finish_turn()
	var next: String = scene.what_is_next()
	if Run.life["place"] == "bed":
		next = "It's 22:00, and you can't keep your eyes open."
		is_bedtime = true
		box.hide()
	elif Run.life["place"] != place:
		_open_place()
		next = scene.opening()
	_add_next(turn, next)
	_show_life()
	layout(wide)
	_hold_keyboard(scene.is_timed() and not popup.visible)


func _add_next(turn: VBoxContainer, next: String) -> void:
	if not next.is_empty():
		text.add_line(turn, next, TurnList.PALE, TurnList.OUTPUT_SIZE)


# You've read the popup and hit Start.
func _start() -> void:
	scene.begin()
	_hold_keyboard(true)
	if not DisplayServer.is_touchscreen_available():
		box.grab_focus()


# Something happened by itself, like the first customer coming in.
func _go_on() -> void:
	_add_next(text.new_turn(), scene.what_is_next())
	_show_life()
	layout(wide)
	if not scene.is_timed():
		_hold_keyboard(false)


# On a phone, the keyboard opens and stays open. Otherwise it closes whenever you send
# something. A phone held sideways has no room for it.
func _hold_keyboard(hold: bool) -> void:
	hold = hold and DisplayServer.is_touchscreen_available() and not wide
	if hold == holds_keyboard:
		return
	holds_keyboard = hold
	Web.hold_keyboard(hold)
	# The box opens the keyboard when you tap it, and closes it when you hit Enter.
	box.virtual_keyboard_enabled = not hold
	# Without this there's no cursor on a phone, because the browser has the focus. With the
	# keyboard always open, it's how you see that you can type.
	box.caret_force_displayed = hold
	if hold:
		box.edit()
		_open_keyboard()
	else:
		DisplayServer.virtual_keyboard_hide()
		box.release_focus()


func _open_keyboard() -> void:
	DisplayServer.virtual_keyboard_show(box.text, Rect2(), DisplayServer.KEYBOARD_TYPE_DEFAULT, -1, box.caret_column, box.caret_column)


func _close_keyboard() -> void:
	if DisplayServer.is_touchscreen_available() and not holds_keyboard:
		box.release_focus()


# You can still close the keyboard yourself, with the button a phone has for that. Then a
# tap on the box brings it back.
func _on_box_input(event: InputEvent) -> void:
	if holds_keyboard and size.y >= whole.y and event is InputEventMouseButton and not event.pressed:
		_open_keyboard()


func _set_box(new_text: String) -> void:
	box.text = new_text
	box.caret_column = new_text.length()
	if holds_keyboard:
		Web.set_keyboard_text(new_text)


# Shows the place you're in now.
func _open_place() -> void:
	if scene != null:
		picture.remove_child(scene)
		scene.queue_free()
	scene = load(LifeScene.file_now()).instantiate()
	scene.went_on.connect(_go_on)
	picture.add_child(scene)
	stats_menu.close()
	popup.open(scene.introduction())
	before.clear()
	has_talked = false


func _show_stats() -> void:
	status.show_life()
	stats_menu.show_life()


func _show_life() -> void:
	_show_stats()
	phrase_menu.visible = not is_bedtime
	phrase_menu.show_phrases(scene.phrases())
	for old: Node in tags.get_children():
		old.free()
	for tag: Dictionary in scene.tags():
		var label: Label = Label.new()
		label.theme_type_variation = &"Tag"
		label.text = tag["text"]
		label.set_meta("at", tag["at"])
		tags.add_child(label)
	_place_tags()


func _place_tags() -> void:
	for label: Label in tags.get_children():
		label.add_theme_font_size_override("font_size", 19 if wide else 14)
		label.size = Vector2.ZERO
		label.position = (scene.position + label.get_meta("at") * scene.scale - label.size / 2).round()


func _where_you_are() -> Rect2:
	var you: Rect2 = scene.where_you_are()
	return Rect2(scene.position + you.position * scene.scale, you.size * scene.scale)


func _place_bubble() -> void:
	var you: Rect2 = _where_you_are()
	var head: Vector2 = Vector2(you.get_center().x, you.position.y)
	bubble.layout(wide, head, scene.looks_right(), scene.scale.x, picture.size.x, phrase_menu.button.position.y + phrase_menu.button.size.y)


func _set_busy(now_busy: bool) -> void:
	busy = now_busy
	send_button.disabled = busy
	_show_whether_you_can_type()
	if not busy:
		bubble.hide()


func _show_whether_you_can_type() -> void:
	box.theme_type_variation = &"" if _can_type() else &"InertBox"


# Before the first sentence of a shift, it says what the box is for.
func _show_hint() -> void:
	box.placeholder_text = "Type your response here" if scene.is_timed() and not has_talked else ""


# The height of the picture on a phone while there's a timer. The pixels of the scene fit
# into it exactly, so nothing is lost.
func _timed_picture() -> float:
	var density: float = get_window().content_scale_factor
	var view: float = scene.view_tall.size.y
	var zoom: float = maxf(roundf(whole.y * TIMED_PICTURE / view * density), 1) / density
	var room: float = above_keyboard if above_keyboard > 0 else size.y
	return minf(zoom * view, room - TIMED_TEXT_SMALLEST - 60)


func layout(is_wide: bool) -> void:
	wide = is_wide
	var is_timed: bool = scene.is_timed()
	if whole.x != size.x:   # a phone that was turned
		whole = size
		above_keyboard = 0
	whole.y = maxf(whole.y, size.y)
	if holds_keyboard and size.y < whole.y * 0.9:
		above_keyboard = size.y
	text.set_wide(wide)
	side.visible = wide
	var is_feedback: bool = scene.is_feedback()
	send_button.text = "Go to bed" if is_bedtime else "Next" if is_feedback else "Send" if wide or is_timed else "↑"
	send_button.theme_type_variation = &"NextButton" if is_feedback else &"SendButton"
	send_button.add_theme_font_size_override("font_size", 18 if wide or is_bedtime else 16 if is_timed else 24)
	box.add_theme_font_size_override("font_size", 21 if wide else 16)
	_show_whether_you_can_type()
	_show_hint()
	status.visible = not is_timed
	var status_height: float = 0.0 if is_timed else STATUS_HEIGHT

	if wide:
		text.use_normal_letters()
		var side_width: float = clampf(size.x / 4, 240, 380)
		picture.size = Vector2(size.x - side_width, size.y - 86)
		side.position = Vector2(picture.size.x, 0)
		side.size = Vector2(side_width, picture.size.y)
		status.position = Vector2(picture.size.x + 4, 76)
		status.size = Vector2(side_width - 4, status_height)
		text.position = Vector2(picture.size.x + 26, 84 + status_height)
		text.size = Vector2(side_width - 50, picture.size.y - text.position.y - 28)
		box.position = Vector2(20, size.y - 68)
		box.size = Vector2(size.x - 20 - 14 - 104 - 20, 50)
		send_button.position = Vector2(size.x - 124, size.y - 68)
		send_button.size = Vector2(104, 50)
	else:
		var text_height: float
		var picture_height: float
		var send_width: float = 74 if is_timed else 46
		if is_timed:
			picture_height = _timed_picture()
			text_height = minf(TIMED_TEXT, size.y - picture_height - 60)
			if above_keyboard > 0:
				text_height = above_keyboard - picture_height - 60
			text.fit_letters(Vector2(size.x - 32, text_height - 10))
		else:
			text.use_normal_letters()
			text_height = clampf(text.full_height(), 52, size.y * 0.4)
			picture_height = minf(size.x * 400 / 390, size.y - status_height - text_height - 60)
		picture.size = Vector2(size.x, picture_height)
		status.position = Vector2(0, picture_height)
		status.size = Vector2(size.x, status_height)
		text.position = Vector2(16, picture_height + status_height)
		text.size = Vector2(size.x - 32, text_height)
		box.position = Vector2(12, text.position.y + text_height)
		box.size = Vector2(size.x - 12 - 8 - send_width - 12, 48)
		send_button.position = Vector2(size.x - 12 - send_width, box.position.y)
		send_button.size = Vector2(send_width, 48)
	if is_bedtime:
		send_button.position.x = box.position.x
		send_button.size.x = size.x - box.position.x * 2
	BaseScene.fit(scene, scene.view_wide if wide else scene.view_tall, picture.size, get_window().content_scale_factor)
	scene.edges = Vector2(-scene.position.x, picture.size.x - scene.position.x) / scene.scale.x
	scene.set_wide(wide)
	phrase_menu.layout(wide, box.position.y if is_timed and not wide else picture.size.y)
	stats_menu.layout(wide, picture.size.y)
	# On a phone the Menu button is next to it, and on a wide screen that's over the text.
	var phrases: Rect2 = Rect2(phrase_menu.button.position, phrase_menu.button.size)
	if wide:
		timer.layout(0, picture.size.x, phrases)
	else:
		timer.layout(phrases.end.x, size.x - MENU_WIDTH, phrases)
	var right_of_you: float = _where_you_are().end.x
	var below_picture: Rect2 = Rect2(0, picture.size.y, size.x, size.y - picture.size.y)
	popup.layout(wide, Rect2(right_of_you, 0, picture.size.x - right_of_you, size.y - 86) if wide else below_picture)
	_place_bubble()
	tags.size = picture.size
	_place_tags()
