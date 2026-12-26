extends PanelContainer
# What you read before something starts, like a shift at work, with a button to start it.
#
# It has a z_index of 7 in popup.tscn, above the scene and below the list of phrases.

signal started

const WIDTH: float = 356   # on a wide screen
const MARGIN: float = 16

@onready var title: Label = $Lines/Title
@onready var text: RichTextLabel = $Lines/Text
@onready var start_button: Button = $Lines/Start

# Where it can be. It covers all of this on a phone, and is in the middle on a wide screen.
var room: Rect2
var is_wide: bool = true


func _ready() -> void:
	start_button.pressed.connect(func() -> void:
		hide()
		started.emit())
	minimum_size_changed.connect(_fit)


# See introduction() in places/life_scene.gd.
func open(introduction: Dictionary) -> void:
	visible = not introduction.is_empty()
	if not visible:
		return
	title.text = introduction["title"]
	text.text = introduction["text"]
	if not DisplayServer.is_touchscreen_available():
		start_button.grab_focus()


func layout(wide: bool, new_room: Rect2) -> void:
	is_wide = wide
	room = new_room
	if wide:   # next to a small picture it goes over the text
		room.size.x = maxf(room.size.x, WIDTH + MARGIN)
	title.add_theme_font_size_override("font_size", 26 if wide else 24)
	text.add_theme_font_size_override("normal_font_size", 20 if wide else 19)
	custom_minimum_size = Vector2(WIDTH, 0) if wide else room.size
	# This pushes the button to the bottom.
	text.size_flags_vertical = SIZE_FILL if wide else SIZE_EXPAND_FILL
	_fit()


func _fit() -> void:
	size = Vector2.ZERO
	position.x = roundf(room.get_center().x - size.x / 2)
	# Without enough room for the text on a phone, it covers a bit of the picture.
	position.y = maxf(8, roundf(room.get_center().y - size.y / 2)) if is_wide else room.end.y - size.y
