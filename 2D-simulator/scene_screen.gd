extends Control
# The frame around any scene: the picture, the text, the box you type in. This is
# also where a turn happens, from your sentence to the line you read. The mic
# puts what you say in the box, so you can fix it before you send it. A setting in
# the Menu sends it right away instead.

const RED: Color = Color("ff7466")
const PALE: Color = Color("fbf4e4")
const GREY: Color = Color("878d9b")
const LIGHT_GREY: Color = Color("b9bdc8")

# Font sizes: on a phone, on a wide screen.
const OUTPUT_SIZE: Array[int] = [20, 22]
const CORRECTION_SIZE: Array[int] = [17, 17]
const WHY_SIZE: Array[int] = [14, 14]
const TYPED_SIZE: Array[int] = [16, 17]

@onready var picture: Control = $Picture
@onready var side: Panel = $Side
@onready var text: ScrollContainer = $Text
@onready var turns: VBoxContainer = $Text/Turns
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
	turns.minimum_size_changed.connect(_on_text_changed)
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
	var turn: VBoxContainer = _new_turn()
	var output: RichTextLabel = _add_line(turn, "…", GREY, OUTPUT_SIZE)
	var typed: RichTextLabel = _add_line(turn, _plain(sentence), LIGHT_GREY, TYPED_SIZE, &"SansText")

	var check: Dictionary = await Llm.check_sentence(sentence, before, scene)
	if not check["error"].is_empty():
		_show_problem(output, check["error"])
		if box.text.is_empty():
			typed.hide()   # it goes back into the box
			box.text = sentence
			box.caret_column = sentence.length()
		_set_busy(false)
		return

	var had_mistake: bool = not check["correction"].is_empty()
	var result: Dictionary = { "happened": [], "revealed": [], "refused": "" }
	if had_mistake:
		_add_line(turn, mark_changes(sentence, check["correction"]), RED, CORRECTION_SIZE, &"SansText")
		if not check["why"].is_empty():
			_add_line(turn, _plain(check["why"]), RED, WHY_SIZE, &"SansText")
		turn.move_child(typed, -1)
	else:
		result = scene.apply(check["set_node"])

	var line: Dictionary = await Llm.write_text(sentence, had_mistake, result, scene)
	if line["error"].is_empty():
		output.text = _plain(line["text"])
		output.add_theme_color_override("default_color", PALE)
	else:
		_show_problem(output, line["error"])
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
	_show_problem(_add_line(_new_turn(), "", GREY, OUTPUT_SIZE), problem)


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
		talk_button.draw_rect(Rect2((talk_button.size / 2 - Vector2(8, 8)).floor(), Vector2(16, 16)), RED)
		return
	var color: Color = talk_button.get_theme_color("font_disabled_color" if talk_button.disabled else "font_color")
	var corner: Vector2 = (talk_button.size / 2 - Vector2(7, 12)).floor()
	for part: Rect2 in [
		Rect2(2, 0, 3, 7),   # the mic
		Rect2(0, 4, 1, 4), Rect2(6, 4, 1, 4), Rect2(1, 8, 5, 1),   # the holder
		Rect2(3, 9, 1, 2), Rect2(1, 11, 5, 1),   # the stand
	]:
		talk_button.draw_rect(Rect2(corner + part.position * 2, part.size * 2), color)


func _show_problem(label: RichTextLabel, problem: String) -> void:
	if problem == Llm.KEY_REFUSED:
		problem = "Your key has stopped working. You can enter another one on the main menu."
	label.text = problem
	label.add_theme_color_override("default_color", GREY)


func _new_turn() -> VBoxContainer:
	for old: Control in turns.get_children():
		old.modulate.a = 0.5
	var turn: VBoxContainer = VBoxContainer.new()
	turn.add_theme_constant_override("separation", 6)
	turns.add_child(turn)
	_show_turns()
	return turn


func _add_line(turn: VBoxContainer, line: String, color: Color, sizes: Array[int], type: StringName = &"") -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.theme_type_variation = type
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.text = line
	label.add_theme_color_override("default_color", color)
	label.set_meta("sizes", sizes)
	turn.add_child(label)
	_style_line(label)
	return label


func _style_line(label: RichTextLabel) -> void:
	var font_size: int = label.get_meta("sizes")[1 if wide else 0]
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_font_size_override("bold_font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER


# A phone only has room for the newest turn, under the picture. On a wide screen
# the older ones stay above it, faded.
func _show_turns() -> void:
	turns.alignment = BoxContainer.ALIGNMENT_END if wide else BoxContainer.ALIGNMENT_CENTER
	for i: int in turns.get_child_count():
		var turn: Control = turns.get_child(i)
		turn.visible = wide or i == turns.get_child_count() - 1
		for label: RichTextLabel in turn.get_children():
			_style_line(label)


# Scrolls to the newest turn. If it's too tall to fit, you see it from the top,
# where the output text is.
func _on_text_changed() -> void:
	layout.call_deferred(wide)
	await get_tree().process_frame
	text.scroll_vertical = int((turns.get_child(-1) as Control).position.y)


func layout(is_wide: bool) -> void:
	if wide != is_wide:
		wide = is_wide
		_show_turns()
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
		var text_height: float = clampf(turns.get_combined_minimum_size().y + 20, 52, size.y * 0.4)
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
	_fit_picture()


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


# Every pixel of the drawing covers a whole number of pixels on the screen, so
# they all stay the same size. The room continues past the edges of the view.
func _fit_picture() -> void:
	var view: Rect2 = scene.view_wide if wide else scene.view_tall
	var density: float = get_window().content_scale_factor
	var fit: float = minf(picture.size.x / view.size.x, picture.size.y / view.size.y)
	var zoom: float = maxf(floorf(fit * density), 1) / density
	scene.scale = Vector2(zoom, zoom)
	scene.position = ((picture.size / 2 - view.get_center() * zoom) * density).round() / density


func _plain(line: String) -> String:
	return line.replace("[", "[lb]")


# The corrected sentence, with the words that changed in bold.
static func mark_changes(typed: String, corrected: String) -> String:
	var old: PackedStringArray = typed.split(" ", false)
	var new: PackedStringArray = corrected.split(" ", false)
	# same[i][j] is how many words old and new still have in common from i and j on.
	var same: Array = []
	for i: int in old.size() + 1:
		var row: Array = []
		row.resize(new.size() + 1)
		row.fill(0)
		same.append(row)
	for i: int in range(old.size() - 1, -1, -1):
		for j: int in range(new.size() - 1, -1, -1):
			same[i][j] = same[i + 1][j + 1] + 1 if old[i] == new[j] else maxi(same[i + 1][j], same[i][j + 1])

	var words: PackedStringArray = []
	var i: int = 0
	for j: int in new.size():
		while i < old.size() and old[i] != new[j] and same[i + 1][j] >= same[i][j + 1]:
			i += 1
		var word: String = new[j].replace("[", "[lb]")
		if i < old.size() and old[i] == new[j]:
			words.append(word)
			i += 1
		else:
			words.append("[b]%s[/b]" % word)
	return " ".join(words)
