extends Control
# The page where you pick your typewriter noise. The Menu opens it on top of wherever you
# are, and Back takes you there again.
#
# It has a z_index of 15 in settings_menu.tscn, above the Menu.

signal closed

const EXAMPLE: String = "Guten Tag!"
const INK: Color = Color("120b0e")
const PALE: Color = Color("fbf0d2")
const LINE: Color = Color("c4a562")

@onready var title: Label = $Title
@onready var back: Button = $Back
@onready var box: LineEdit = $Sentence
@onready var scroll: ScrollContainer = $Scroll
@onready var rows: VBoxContainer = $Scroll/Panel/Rows

# Types the example.
var typing: Tween = null


func _ready() -> void:
	back.pressed.connect(close)
	back.draw.connect(_draw_arrow)
	Typewriter.listen_to(box)
	box.text_changed.connect(func(_text: String) -> void: _stop_typing())
	box.text_submitted.connect(func(_text: String) -> void: box.clear())
	box.focus_entered.connect(_stop_typing)
	scroll.get_v_scroll_bar().modulate = LINE
	var group: ButtonGroup = ButtonGroup.new()
	for typewriter: String in Typewriter.NAMES:
		var row: Button = Button.new()
		row.name = typewriter
		row.theme_type_variation = &"NoiseRow"
		row.text = Typewriter.NAMES[typewriter]
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode = true
		row.button_group = group
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_filter = Control.MOUSE_FILTER_PASS   # so that you can scroll on a phone
		row.pressed.connect(_pick.bind(typewriter))
		row.draw.connect(_draw_play.bind(row))
		rows.add_child(row)
		# A finger isn't on anything once it's gone.
		if DisplayServer.is_touchscreen_available():
			row.add_theme_stylebox_override("hover", row.get_theme_stylebox("normal"))


func open() -> void:
	var row: Button = rows.get_node(Settings.typewriter)
	row.button_pressed = true
	box.clear()
	show()
	if not DisplayServer.is_touchscreen_available():
		box.grab_focus()
	await get_tree().process_frame
	scroll.scroll_vertical = int(row.position.y + (row.size.y - scroll.size.y) / 2)


func close() -> void:
	_stop_typing()
	hide()
	closed.emit()


func layout(wide: bool) -> void:
	var width: float = minf(560, size.x - 64) if wide else size.x - 24
	var left: float = roundf((size.x - width) / 2)
	var top: float = 19 if wide else 8
	var height: float = 46 if wide else 44
	title.add_theme_font_size_override("font_size", 26 if wide else 23)
	title.position = Vector2(left, top)
	title.size = Vector2(width, height)
	back.add_theme_font_size_override("font_size", 18 if wide else 16)
	back.size = Vector2(104 if wide else 96, height)
	back.position = Vector2(left + width - back.size.x, top)
	box.add_theme_font_size_override("font_size", 21 if wide else 16)
	box.position = Vector2(left, top + height + 12)
	box.size = Vector2(width, 50 if wide else 48)
	scroll.position = Vector2(left, box.position.y + box.size.y + 14)
	scroll.size = Vector2(width, size.y - scroll.position.y)
	for row: Button in rows.get_children():
		row.custom_minimum_size.y = 56 if wide else 50


func _pick(typewriter: String) -> void:
	Settings.typewriter = typewriter
	Settings.save()
	Typewriter.use(typewriter)
	_type_example()


func _type_example() -> void:
	_stop_typing()
	typing = create_tween()
	for i: int in EXAMPLE.length():
		typing.tween_callback(func() -> void:
			box.text = EXAMPLE.left(i + 1)
			box.caret_column = i + 1
			Typewriter.clack())
		typing.tween_interval(randf_range(0.09, 0.16))


func _stop_typing() -> void:
	if typing != null:
		typing.kill()


# Made of blocks, like the rest of the pixel art.

func _draw_arrow() -> void:
	var middle: float = roundf(back.size.y / 2)
	for column: int in 6:
		back.draw_rect(Rect2(18 + column * 2, middle - 1 - column, 2, 2 + column * 2), INK if back.button_pressed else PALE)


func _draw_play(row: Button) -> void:
	var middle: float = roundf(row.size.y / 2)
	for column: int in 6:
		row.draw_rect(Rect2(row.size.x - 30 + column * 2, middle - 6 + column, 2, 12 - column * 2), PALE if row.button_pressed else INK)
