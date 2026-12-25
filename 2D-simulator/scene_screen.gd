extends Control
# The frame around any scene: the picture, the text, the box you type in. This is
# also where a turn happens, from your sentence to the line you read.

# Your evening is over, and you go to bed.
signal day_over

const STATUS: PackedScene = preload("res://status.tscn")
const STATUS_HEIGHT: float = 78
const PHRASE_MENU: PackedScene = preload("res://phrase_menu.tscn")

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
@onready var send_button: Button = $Send
@onready var tags: Control = $Tags

var scene: BaseScene
# Only in a life: the strip with the day, your money and how you're doing.
var status: Control = null
# The list of what you can say, also only in a life.
var phrase_menu: Control = null
var wide: bool = true
var busy: bool = false
var is_bedtime: bool = false
# The last few sentences, so the LLM knows who "sie" is.
var before: PackedStringArray = []


func open(file: PackedScene) -> void:
	scene = file.instantiate()


func _ready() -> void:
	picture.add_child(scene)
	send_button.pressed.connect(_send)
	box.text_submitted.connect(func(_text: String) -> void: _send())
	turns.minimum_size_changed.connect(_on_text_changed)
	if scene is LifeScene:
		status = STATUS.instantiate()
		add_child(status)
		phrase_menu = PHRASE_MENU.instantiate()
		add_child(phrase_menu)
		box.text_changed.connect(func(_text: String) -> void: phrase_menu.close())
		Typewriter.listen_to(box)
		phrase_menu.button.toggled.connect(func(is_open: bool) -> void:
			if is_open and DisplayServer.is_touchscreen_available():
				box.release_focus())   # closes the keyboard, so there's room for the list
		_add_line(_new_turn(), scene.opening(), PALE, OUTPUT_SIZE)
		_show_life()
	if not DisplayServer.is_touchscreen_available():
		box.grab_focus()


func _exit_tree() -> void:
	Llm.cancel()


# One turn. The correction and the change come back together, Godot applies the
# scene's rules, and the text is written from what really happened. From top to
# bottom, you see that text, the correction if there is one, and what you typed.
func _send() -> void:
	if is_bedtime:
		day_over.emit()
		return
	var sentence: String = box.text.strip_edges()
	if busy or sentence.is_empty():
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
	var result: Dictionary
	var place: String = _place()
	if had_mistake:
		_add_line(turn, mark_changes(sentence, check["correction"]), RED, CORRECTION_SIZE, &"SansText")
		if not check["why"].is_empty():
			_add_line(turn, _plain(check["why"]), RED, WHY_SIZE, &"SansText")
		turn.move_child(typed, -1)
		result = scene.apply_mistake()
	else:
		result = scene.apply(check["set_node"])
		before.append(sentence)
		before = before.slice(-3)

	if _place() != place:
		_leave_place(output)
	else:
		await _write(output, sentence, had_mistake, result)
		_finish_turn(turn)
	_set_busy(false)


# The text for what happened. A place in a life has some of it ready.
func _write(output: RichTextLabel, sentence: String, had_mistake: bool, result: Dictionary) -> void:
	var text_now: String = scene.line(result, had_mistake)
	if text_now.is_empty():
		var written: Dictionary = await Llm.write_text(sentence, had_mistake, result, scene)
		if not written["error"].is_empty():
			_show_problem(output, written["error"])
			return
		text_now = written["text"]
	output.text = _plain(text_now)
	output.add_theme_color_override("default_color", PALE)


# The rest of this is only for a life, where time passes and you go places.

func _place() -> String:
	return Run.life["place"] if scene is LifeScene else ""


# Your sentence took you somewhere else. You read what it's like there.
func _leave_place(output: RichTextLabel) -> void:
	scene.finish_turn()
	if _place() == "bed":
		day_over.emit()
		return
	_open_place()
	output.text = scene.opening()
	output.add_theme_color_override("default_color", PALE)
	_show_life()


# Time passes, and that can end the evening or close the place you're in.
func _finish_turn(turn: VBoxContainer) -> void:
	if not scene is LifeScene:
		return
	var place: String = _place()
	scene.finish_turn()
	var next: String = scene.what_is_next()
	if _place() == "bed":
		next = "It's 22:00, and you can't keep your eyes open."
		is_bedtime = true
		box.hide()
	elif _place() != place:
		_open_place()
		next = scene.opening()
	if not next.is_empty():
		_add_line(turn, next, PALE, OUTPUT_SIZE)
	_show_life()
	layout(wide)


func _open_place() -> void:
	picture.remove_child(scene)
	scene.queue_free()
	scene = load(LifeScene.SCENES[_place()]).instantiate()
	picture.add_child(scene)
	before.clear()
	layout(wide)


func _show_life() -> void:
	status.show_life()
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


func _set_busy(now_busy: bool) -> void:
	busy = now_busy
	send_button.disabled = busy


func _show_problem(label: RichTextLabel, problem: String) -> void:
	if problem == Llm.KEY_REFUSED:
		problem = "Your key has stopped working. You can enter another one on the main menu."
	label.theme_type_variation = &"SansText"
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
	send_button.text = "Go to bed" if is_bedtime else "Send" if wide else "↑"
	send_button.add_theme_font_size_override("font_size", 18 if wide or is_bedtime else 24)
	box.add_theme_font_size_override("font_size", 21 if wide else 16)
	var status_height: float = 0.0 if status == null else STATUS_HEIGHT

	if wide:
		var side_width: float = clampf(size.x / 4, 240, 380)
		picture.size = Vector2(size.x - side_width, size.y - 86)
		side.position = Vector2(picture.size.x, 0)
		side.size = Vector2(side_width, picture.size.y)
		text.position = Vector2(picture.size.x + 26, 84 + status_height)
		text.size = Vector2(side_width - 50, picture.size.y - text.position.y - 28)
		box.position = Vector2(20, size.y - 68)
		box.size = Vector2(size.x - 20 - 14 - 104 - 20, 50)
		send_button.position = Vector2(size.x - 124, size.y - 68)
		send_button.size = Vector2(104, 50)
	else:
		var text_height: float = clampf(turns.get_combined_minimum_size().y + 20, 52, size.y * 0.4)
		var picture_height: float = minf(size.x * 400 / 390, size.y - status_height - text_height - 60)
		picture.size = Vector2(size.x, picture_height)
		text.position = Vector2(16, picture_height + status_height)
		text.size = Vector2(size.x - 32, text_height)
		box.position = Vector2(12, text.position.y + text_height)
		box.size = Vector2(size.x - 12 - 8 - 46 - 12, 48)
		send_button.position = Vector2(size.x - 58, box.position.y)
		send_button.size = Vector2(46, 48)
	if is_bedtime:
		send_button.position.x = box.position.x
		send_button.size.x = size.x - box.position.x * 2
	scene.set_wide(wide)
	BaseScene.fit(scene, scene.view_wide if wide else scene.view_tall, picture.size, get_window().content_scale_factor)
	if status != null:
		status.position = Vector2(picture.size.x + 4, 76) if wide else Vector2(0, picture.size.y)
		status.size = Vector2(side.size.x - 4 if wide else size.x, status_height)
		phrase_menu.layout(wide, picture.size.y)
		tags.size = picture.size
		_place_tags()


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
