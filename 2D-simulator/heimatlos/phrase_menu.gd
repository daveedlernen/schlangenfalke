extends Control
# The list with what you can say right now, in the top left of a life. First you see it in
# English, and when you pick something, how to say it in German. A tap on the German copies
# it, or says it out loud in voice mode. As soon as you type or tap somewhere else the list
# closes.
#
# In every life, a red circle on the button says that there are phrases you haven't seen in the
# list yet. In the list, everything you haven't clicked has one.
#
# It has a z_index of 8 in phrase_menu.tscn, above the things in a scene and below the Menu.

# Sizes: on a phone, on a wide screen.
const BUTTON_AT: Array[Vector2] = [Vector2(12, 8), Vector2(24, 19)]
const BUTTON_SIZE: Array[Vector2] = [Vector2(126, 44), Vector2(140, 46)]
const PANEL_WIDTH: Array[float] = [246, 300]
const ROW_HEIGHT: Array[float] = [50, 56]
const HEADER_HEIGHT: float = 44
const BORDER: float = 4

const INK: Color = Color("120b0e")
const PALE: Color = Color("fbf0d2")
const DARK: Color = Color("4a2a22")
const GOLD: Color = Color("cf8f1c")
const LINE: Color = Color("c4a562")
const BROWN: Color = Color("6b4a2a")
const ARTICLE: Color = Color("7e1830")
const RED: Color = Color("c0302a")
# How big the red circles are: half as wide as they are.
const ON_BUTTON: float = 7
const IN_LIST: float = 6

# You've opened it.
signal opened
# You see how to say one of them.
signal looked_up(phrase_name: String)

@onready var button: Button = $Button
@onready var bubble: Control = $Button/Bubble
@onready var panel: PanelContainer = $Panel
@onready var scroll: ScrollContainer = $Panel/Scroll
@onready var rows: VBoxContainer = $Panel/Scroll/Rows
@onready var voice: AudioStreamPlayer = $Voice

# What you've heard since the game was opened, with its sound: { ["Hendrik", "Ich warte."]: … }.
# It's kept, so that you can hear it again right away.
static var heard: Dictionary = {}

# See phrases() in places/life_scene.gd.
var phrases: Array[Dictionary] = []
# The name of the one that's gold in the list because it's new, or "".
var new_phrase: String = ""
# The name of the one you're looking at in German, or "" for the list.
var picked: String = ""
# The German you've copied since you picked it, or "". It has a check mark.
var copied: String = ""
# The German you've tapped in voice mode, or "" once the voice is done or you do something else.
# Its speaker is dark.
var said: String = "":
	set(value):
		said = value
		_redraw_rows()
# The name of the voice that says it.
var said_by: String = ""
# Whether the button is gold while the list is closed too, because a text tells you about it.
var is_marked: bool = false
# Whether there's something in the list that you haven't seen there in this life.
var has_news: bool = false
var size_now: int = 0   # 0 on a phone, 1 on a wide screen
var room: float = 0     # how tall the panel can get


func _ready() -> void:
	button.toggled.connect(_on_toggled)
	bubble.draw.connect(_draw_bubble)
	voice.finished.connect(func() -> void: said = "")
	rows.minimum_size_changed.connect(_fit)
	scroll.get_v_scroll_bar().modulate = LINE


# Taps and clicks anywhere else.
func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventMouseButton or not event.pressed:
		return
	if not has_point(event.position):
		close()


# Whether this is on the button or on the open list.
func has_point(at: Vector2) -> bool:
	return [button, panel].any(func(part: Control) -> bool:
		return part.is_visible_in_tree() and part.get_global_rect().has_point(at))


func is_open() -> bool:
	return button.button_pressed


func close() -> void:
	button.button_pressed = false


func mark(on: bool) -> void:
	if on == is_marked:
		return
	is_marked = on
	button.theme_type_variation = &"GoldButton" if on else &""
	bubble.queue_redraw()


func show_phrases(now: Array[Dictionary], new_one: String = "") -> void:
	phrases = now
	new_phrase = new_one
	if is_open():
		_show_rows()
	_look_for_news()


# With the list open, you see them all.
func _look_for_news() -> void:
	var listed: Array = Run.life["listed"]
	var news: Array = phrases.map(func(phrase: Dictionary) -> String: return phrase["name"]).filter(
		func(phrase_name: String) -> bool: return not phrase_name in listed)
	has_news = not news.is_empty() and not is_open()
	if is_open():
		Run.life["listed"] = listed + news
	bubble.queue_redraw()


func layout(wide: bool, height: float) -> void:
	var size_before: int = size_now
	size_now = 1 if wide else 0
	button.position = BUTTON_AT[size_now]
	button.size = BUTTON_SIZE[size_now]
	button.add_theme_font_size_override("font_size", 18 if wide else 16)
	bubble.position = Vector2(18, roundf(button.size.y / 2 - 8))
	panel.position = button.position + Vector2(0, button.size.y - BORDER)
	room = height - panel.position.y - BORDER * 2
	if size_now != size_before and is_open():
		_show_rows()
	else:
		_fit()


func _on_toggled(open: bool) -> void:
	picked = ""
	copied = ""
	panel.visible = open
	_look_for_news()
	if open:
		_show_rows()
		opened.emit()


func _pick(phrase_name: String) -> void:
	picked = phrase_name
	if not picked.is_empty() and not _is_looked_up(picked):
		Run.life["looked_up"].append(picked)
	copied = ""
	_show_rows()
	if not picked.is_empty():
		looked_up.emit(picked)


func _is_looked_up(phrase_name: String) -> bool:
	return phrase_name in Run.life["looked_up"]


func _copy(says: String) -> void:
	DisplayServer.clipboard_set(says)
	copied = says
	_redraw_rows()


func _redraw_rows() -> void:
	for area: Button in rows.find_children("*", "Button", true, false):
		area.queue_redraw()


# Most phrases are recorded, see voices.gd. The voice says the others live, which takes a moment
# and needs a key. If it can't be said, you don't notice, and only the browser's console says why.
func _say(says: String) -> void:
	hush()
	said = says
	said_by = Voices.who_says(says)
	var recording: AudioStream = Voices.recording(says, said_by)
	if recording != null:
		heard[[said_by, said]] = recording
	if heard.has([said_by, said]):
		_play()
		return
	if Llm.is_speaking():   # this one is next, in the loop that's waiting for the other one
		return
	while not said.is_empty() and not heard.has([said_by, said]):
		var asked: Array = [said_by, said]
		var reply: Dictionary = await Llm.speak(said, said_by)
		if reply["error"].is_empty():
			heard[asked] = AudioStreamMP3.load_from_buffer(reply["mp3"])
			if asked == [said_by, said]:
				_play()
		else:
			print("Couldn't say \"%s\": %s" % [asked[1], reply["error"]])
			if asked == [said_by, said]:
				said = ""


func _play() -> void:
	voice.stream = heard[[said_by, said]]
	voice.play()


# Also when it hasn't started yet.
func hush() -> void:
	said = ""
	voice.stop()


func _show_rows() -> void:
	for old: Node in rows.get_children():
		rows.remove_child(old)
		old.queue_free()
	scroll.scroll_vertical = 0
	var found: Array[Dictionary] = phrases.filter(func(phrase: Dictionary) -> bool: return phrase["name"] == picked)
	if found.is_empty():
		picked = ""
		for phrase: Dictionary in phrases:
			_add_line(LINE, 2)
			_add_english(phrase)
	else:
		_add_header(picked)
		for i: int in found[0]["says"].size():
			_add_line(INK if i == 0 else LINE, BORDER if i == 0 else 2.0)
			_add_german(found[0]["says"][i])
	_fit()


func _fit() -> void:
	scroll.custom_minimum_size = Vector2(PANEL_WIDTH[size_now] - BORDER * 2, minf(rows.get_combined_minimum_size().y, room))
	panel.size = Vector2.ZERO


# The parts of the panel

func _add_line(color: Color, height: float) -> void:
	if rows.get_child_count() == 0:
		return
	var line: ColorRect = ColorRect.new()
	line.color = color
	line.custom_minimum_size.y = height
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	rows.add_child(line)


# A button with its text on top, so that a long name can take up two lines.
func _add_row(type: StringName, height: float, pressed: Callable) -> VBoxContainer:
	var row: MarginContainer = MarginContainer.new()
	row.custom_minimum_size.y = height
	rows.add_child(row)
	var area: Button = Button.new()
	area.theme_type_variation = type
	area.focus_mode = Control.FOCUS_NONE
	area.mouse_filter = Control.MOUSE_FILTER_PASS   # so that you can scroll on a phone
	area.pressed.connect(pressed)
	row.add_child(area)
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	row.add_child(margin)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 1)
	margin.add_child(lines)
	return lines


func _add_label(lines: VBoxContainer, type: StringName, label_text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = type
	label.text = label_text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	lines.add_child(label)
	return label


func _add_english(phrase: Dictionary) -> void:
	var is_new: bool = phrase["name"] == new_phrase
	var lines: VBoxContainer = _add_row(&"NewPhraseRow" if is_new else &"PhraseRow", ROW_HEIGHT[size_now], _pick.bind(phrase["name"]))
	var area: Button = lines.get_parent().get_parent().get_child(0)
	if not _is_looked_up(phrase["name"]):
		lines.get_parent().add_theme_constant_override("margin_right", 14 + int(IN_LIST) * 2 + 8)
		area.draw.connect(func() -> void:
			area.draw_circle(Vector2(area.size.x - 18, area.size.y / 2), IN_LIST, RED, true, -1, true))
	var labels: Array[Label] = [_add_label(lines, &"PhraseName", phrase["name"], [17, 19][size_now])]
	if not phrase["detail"].is_empty():
		labels.append(_add_label(lines, &"PhraseDetail", phrase["detail"], [14, 15][size_now]))
	# The one you're on is dark, with light text. A finger isn't on anything once it's gone.
	var normal: Array[int] = [BaseButton.DRAW_NORMAL]
	if DisplayServer.is_touchscreen_available():
		normal.append(BaseButton.DRAW_HOVER)
		area.add_theme_stylebox_override("hover", area.get_theme_stylebox("normal"))
	area.draw.connect(func() -> void:
		var is_dark: bool = not area.get_draw_mode() in normal
		for i: int in labels.size():
			labels[i].add_theme_color_override("font_color", PALE if is_dark else INK if is_new else [INK, BROWN][i]))


func _add_header(phrase_name: String) -> void:
	var lines: VBoxContainer = _add_row(&"PhraseHeader", HEADER_HEIGHT, _pick.bind(""))
	var margin: MarginContainer = lines.get_parent()
	margin.add_theme_constant_override("margin_left", 34)
	var label: Label = _add_label(lines, &"PhraseName", phrase_name, [16, 17][size_now])
	label.add_theme_color_override("font_color", PALE)
	var area: Button = margin.get_parent().get_child(0)
	area.draw.connect(_draw_arrow.bind(area))


func _add_german(says: String) -> void:
	var lines: VBoxContainer = _add_row(&"GermanRow", ROW_HEIGHT[size_now], _say.bind(says) if Settings.voice_mode else _copy.bind(says))
	var margin: MarginContainer = lines.get_parent()
	margin.add_theme_constant_override("margin_right", 42)
	var area: Button = margin.get_parent().get_child(0)
	if DisplayServer.is_touchscreen_available():
		area.add_theme_stylebox_override("hover", area.get_theme_stylebox("normal", &"GermanRow"))
	area.draw.connect(_draw_speaker.bind(area, says) if Settings.voice_mode else _draw_copy.bind(area, says))
	var label: RichTextLabel = RichTextLabel.new()
	label.theme_type_variation = &"PhraseText"
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for font_size: String in ["normal_font_size", "bold_font_size"]:
		label.add_theme_font_size_override(font_size, [18, 20][size_now])
	# In the store the article is what you have to know.
	for article: String in ["den", "die", "das"]:
		says = says.replace(" %s …" % article, " [b][color=#%s]%s[/color][/b] …" % [ARTICLE.to_html(false), article])
	label.text = says
	lines.add_child(label)


# Made of blocks, like the rest of the pixel art.

func _draw_arrow(area: Button) -> void:
	var middle: float = roundf(area.size.y / 2)
	for column: int in 4:
		area.draw_rect(Rect2(14 + column * 2, middle - 1 - column * 2, 2, 2 + column * 4), PALE)


# Two sheets of paper, or a check mark once you've copied it.
func _draw_copy(area: Button, says: String) -> void:
	var at: Vector2 = Vector2(area.size.x - 30, roundf(area.size.y / 2) - 8)
	if says == copied:
		for column: int in 8:
			area.draw_rect(Rect2(at + Vector2(column * 2, 8 + (column if column < 3 else 4 - column) * 2), Vector2(2, 4)), INK)
		return
	for part: Rect2 in [Rect2(0, 0, 10, 2), Rect2(0, 2, 2, 8), Rect2(0, 10, 4, 2), Rect2(8, 2, 2, 2),
			Rect2(6, 4, 10, 2), Rect2(6, 6, 2, 8), Rect2(14, 6, 2, 8), Rect2(6, 14, 10, 2)]:
		area.draw_rect(Rect2(at + part.position, part.size), BROWN)


# Dark until the voice is done.
func _draw_speaker(area: Button, says: String) -> void:
	var at: Vector2 = Vector2(area.size.x - 32, roundf(area.size.y / 2) - 8)
	for part: Rect2 in [Rect2(0, 5, 4, 6), Rect2(4, 3, 2, 10), Rect2(6, 1, 2, 14), Rect2(11, 5, 2, 6),
			Rect2(14, 2, 2, 2), Rect2(16, 4, 2, 8), Rect2(14, 12, 2, 2)]:
		area.draw_rect(Rect2(at + part.position, part.size), INK if says == said else BROWN)


func _draw_bubble() -> void:
	var is_gold: bool = is_open() or is_marked
	var color: Color = INK if is_gold else PALE
	for part: Rect2 in [Rect2(1, 0, 17, 13), Rect2(0, 1, 19, 11), Rect2(5, 13, 4, 2), Rect2(5, 15, 2, 2)]:
		bubble.draw_rect(part, color)
	for line: Rect2 in [Rect2(4, 4, 11, 2), Rect2(4, 8, 7, 2)]:
		bubble.draw_rect(line, GOLD if is_gold else DARK)
	if has_news:   # on the corner of the button
		bubble.draw_circle(Vector2(button.size.x - 3, 3) - bubble.position, ON_BUTTON, RED, true, -1, true)
