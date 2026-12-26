extends Control
# The screen of a scene in the 2D simulator: the picture, the text, the box you type in.
# This is also where a turn happens, from your sentence to the line you read. The mic
# puts what you say in the box, so you can fix it before you send it. A setting in
# the Menu sends it right away instead.

@onready var picture: Control = $Picture
@onready var side: Panel = $Side
@onready var text: TurnList = $Text
@onready var box: LineEdit = $Sentence
@onready var talk_button: Button = $Talk
@onready var send_button: Button = $Send

var scene: BaseScene
var wide: bool = true
var busy: bool = false
# True from tapping the mic until the text is in the box.
var talking: bool = false
var listening: bool = false
# What was in the box before you tapped the mic. It comes back if talking fails.
var text_before_talking: String = ""
# The last few sentences, so the LLM knows who "sie" is.
var before: PackedStringArray = []


func open(file: PackedScene) -> void:
	scene = file.instantiate()


func _ready() -> void:
	picture.add_child(scene)
	send_button.pressed.connect(_send)
	talk_button.pressed.connect(_on_talk_pressed)
	talk_button.draw.connect(_draw_talk_icon)
	Mic.listening.connect(_on_listening)
	Mic.recorded.connect(_on_recorded)
	Mic.failed.connect(_on_talk_failed)
	box.text_submitted.connect(func(_text: String) -> void: _send())
	box.text_changed.connect(func(_text: String) -> void: _fit_box_text())
	text.height_changed.connect(func() -> void: layout.call_deferred(wide))
	if not DisplayServer.is_touchscreen_available():
		box.grab_focus()


func _exit_tree() -> void:
	Mic.cancel()
	Llm.cancel()


# One turn. The correction and the change come back together, Godot applies the
# scene's rules, and the text is written from what really happened. From top to
# bottom, you see that text, the correction if there is one, and what you typed.
func _send() -> void:
	var sentence: String = box.text.strip_edges()
	if busy or talking or sentence.is_empty():
		return
	_set_busy(true)
	box.clear()
	if DisplayServer.is_touchscreen_available():
		box.release_focus()   # closes the keyboard, so you can see the picture
	var turn: VBoxContainer = text.new_turn()
	var output: RichTextLabel = text.add_line(turn, "…", TurnList.GREY, TurnList.OUTPUT_SIZE)
	var typed: RichTextLabel = text.add_line(turn, TurnList.plain(sentence), TurnList.LIGHT_GREY, TurnList.TYPED_SIZE, &"SansText")

	var check: Dictionary = await Llm.check_sentence(sentence, before, scene)
	if not check["error"].is_empty():
		text.show_problem(output, check["error"])
		if box.text.is_empty():
			typed.hide()   # it goes back into the box
			box.text = sentence
			box.caret_column = sentence.length()
		_set_busy(false)
		return

	var had_mistake: bool = not check["correction"].is_empty()
	var result: Dictionary = { "happened": [], "revealed": [], "refused": "" }
	if had_mistake:
		text.add_correction(turn, sentence, check["correction"], check["why"])
		turn.move_child(typed, -1)
	else:
		result = scene.apply(check["set_node"])

	var line: Dictionary = await Llm.write_text(sentence, had_mistake, result, scene)
	if line["error"].is_empty():
		text.show_text(output, line["text"])
	else:
		text.show_problem(output, line["error"])
	if not had_mistake:
		before.append(sentence)
		before = before.slice(-3)
	_set_busy(false)


func _set_busy(now_busy: bool) -> void:
	busy = now_busy
	_update_controls()


func _update_controls() -> void:
	send_button.disabled = busy or talking
	talk_button.disabled = busy or (talking and not listening)
	talk_button.queue_redraw()
	box.editable = not talking


# The first tap starts listening. It stops by itself when you've finished talking,
# or with a second tap.
func _on_talk_pressed() -> void:
	if listening:
		_show_talking("Transcribing…", false)
		Mic.stop()
		return
	text_before_talking = box.text
	box.clear()
	_show_talking("Waiting for the mic…", false)
	Mic.start()


func _on_listening() -> void:
	_show_talking("Listening…", true)


func _on_recorded(wav: String) -> void:
	_show_talking("Transcribing…", false)
	var heard: Dictionary = await Llm.transcribe(wav)
	if not heard["error"].is_empty():
		_on_talk_failed(heard["error"])
		return
	_stop_talking(heard["text"])
	if Settings.send_speech:
		_send()


func _on_talk_failed(problem: String) -> void:
	_stop_talking(text_before_talking)
	text.show_problem(text.add_line(text.new_turn(), "", TurnList.GREY, TurnList.OUTPUT_SIZE), problem)


func _show_talking(status: String, now_listening: bool) -> void:
	talking = true
	listening = now_listening
	box.placeholder_text = status
	_fit_box_text()
	_update_controls()


func _stop_talking(new_text: String) -> void:
	talking = false
	listening = false
	box.placeholder_text = ""
	_update_controls()
	box.text = new_text
	box.caret_column = new_text.length()
	_fit_box_text()
	# So Enter sends it. With a touchscreen, focusing the box would open the keyboard.
	if DisplayServer.is_touchscreen_available():
		send_button.grab_focus(true)   # true hides the yellow frame
	else:
		box.grab_focus()


# A mic made of blocks, like the rest of the pixel art. While it listens, it's a
# red square that stops it.
func _draw_talk_icon() -> void:
	if listening:
		talk_button.draw_rect(Rect2((talk_button.size / 2 - Vector2(8, 8)).floor(), Vector2(16, 16)), TurnList.RED)
		return
	var color: Color = talk_button.get_theme_color("font_disabled_color" if talk_button.disabled else "font_color")
	var corner: Vector2 = (talk_button.size / 2 - Vector2(7, 12)).floor()
	for part: Rect2 in [
		Rect2(2, 0, 3, 7),   # the mic
		Rect2(0, 4, 1, 4), Rect2(6, 4, 1, 4), Rect2(1, 8, 5, 1),   # the holder
		Rect2(3, 9, 1, 2), Rect2(1, 11, 5, 1),   # the stand
	]:
		talk_button.draw_rect(Rect2(corner + part.position * 2, part.size * 2), color)


func layout(is_wide: bool) -> void:
	wide = is_wide
	text.set_wide(wide)
	side.visible = wide
	send_button.text = "Send" if wide else "↑"
	send_button.add_theme_font_size_override("font_size", 18 if wide else 24)

	if wide:
		var side_width: float = clampf(size.x / 4, 240, 380)
		picture.size = Vector2(size.x - side_width, size.y - 86)
		side.position = Vector2(picture.size.x, 0)
		side.size = Vector2(side_width, picture.size.y)
		text.position = Vector2(picture.size.x + 26, 84)
		text.size = Vector2(side_width - 50, picture.size.y - 84 - 28)
		box.position = Vector2(20, size.y - 68)
		box.size = Vector2(size.x - 20 - 14 - 50 - 10 - 104 - 20, 50)
		talk_button.position = Vector2(size.x - 184, size.y - 68)
		talk_button.size = Vector2(50, 50)
		send_button.position = Vector2(size.x - 124, size.y - 68)
		send_button.size = Vector2(104, 50)
	else:
		var text_height: float = clampf(text.full_height(), 52, size.y * 0.4)
		var picture_height: float = minf(size.x * 400 / 390, size.y - text_height - 60)
		picture.size = Vector2(size.x, picture_height)
		text.position = Vector2(16, picture_height)
		text.size = Vector2(size.x - 32, text_height)
		box.position = Vector2(12, picture_height + text_height)
		box.size = Vector2(size.x - 12 - 8 - 46 - 8 - 46 - 12, 48)
		talk_button.position = Vector2(size.x - 112, box.position.y)
		talk_button.size = Vector2(46, 48)
		send_button.position = Vector2(size.x - 58, box.position.y)
		send_button.size = Vector2(46, 48)
	_fit_box_text()
	scene.set_wide(wide)
	BaseScene.fit(scene, scene.view_wide if wide else scene.view_tall, picture.size, get_window().content_scale_factor)


# On a phone, a sentence that's too long for the box gets smaller letters, so you
# can see all of it.
func _fit_box_text() -> void:
	var font_size: int = 21 if wide else 16
	if not wide:
		var font: Font = box.get_theme_font("font")
		var room: float = box.size.x - box.get_theme_stylebox("normal").get_minimum_size().x - 2
		while font_size > 12 and font.get_string_size(box.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
			font_size -= 1
	if font_size == box.get_theme_font_size("font_size"):
		return
	box.add_theme_font_size_override("font_size", font_size)
	# The box stays scrolled to where the caret was in the old size. This scrolls
	# it back to the start, and from there only as far as the caret needs.
	var caret: int = box.caret_column
	box.caret_column = 0
	box.caret_column = caret
