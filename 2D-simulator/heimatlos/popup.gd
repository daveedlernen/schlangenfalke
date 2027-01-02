extends PanelContainer
# What you read before something starts, like a shift at work, with a button to start it. There can
# also be rules for the greeter in it.
#
# It has a z_index of 7 in popup.tscn, above the scene and below the list of phrases.

signal started

const WIDTH: float = 356   # on a wide screen
const MARGIN: float = 16
# When it comes up while you're typing, the button only works once you've stopped for this many
# seconds. That way the Enter or the tap for your sentence doesn't hit it.
const PAUSE: float = 1

@onready var scroll: ScrollContainer = $Lines/Scroll
@onready var content: VBoxContainer = $Lines/Scroll/Content
@onready var title: Label = $Lines/Scroll/Content/Title
@onready var text: RichTextLabel = $Lines/Scroll/Content/Text
@onready var rules: RuleRows = $Lines/Scroll/Content/Rules
@onready var start_button: Button = $Lines/Start

# Where it can be. It covers all of this on a phone, and is in the middle on a wide screen.
var room: Rect2
var tallest: float = 0   # with more in it than that, you can scroll
var pause: float = 0     # how many seconds the button still needs
var is_wide: bool = true


func _ready() -> void:
	start_button.pressed.connect(func() -> void:
		hide()
		started.emit())
	content.minimum_size_changed.connect(_fit)
	scroll.get_v_scroll_bar().modulate = RuleRows.LINE


func _process(delta: float) -> void:
	if pause > 0:
		pause -= delta
		if pause <= 0:
			_wake_button()


func _input(event: InputEvent) -> void:
	if pause > 0 and event is InputEventKey:
		pause = PAUSE


# What's in it: { "title", "text" }. It can also have "rules" to show, see rules.gd, and what's on the
# "button" instead of Start. "is_sudden" is for the pause.
func open(introduction: Dictionary, is_sudden: bool = false) -> void:
	show()
	title.text = introduction["title"]
	text.text = introduction["text"]
	start_button.text = introduction.get("button", "Start")
	rules.visible = introduction.has("rules")
	if rules.visible:
		rules.show_parts(introduction["rules"], false)
	scroll.scroll_vertical = 0
	pause = PAUSE if is_sudden else 0.0
	start_button.mouse_filter = MOUSE_FILTER_IGNORE
	if not is_sudden:
		_wake_button()


# On a computer, Enter works, too.
func _wake_button() -> void:
	start_button.mouse_filter = MOUSE_FILTER_STOP
	if not DisplayServer.is_touchscreen_available():
		start_button.grab_focus()


func layout(wide: bool, new_room: Rect2, new_tallest: float) -> void:
	is_wide = wide
	room = new_room
	tallest = new_tallest
	if wide:   # next to a small picture it goes over the text
		room.size.x = maxf(room.size.x, WIDTH + MARGIN)
	title.add_theme_font_size_override("font_size", 26 if wide else 24)
	text.add_theme_font_size_override("normal_font_size", 20 if wide else 19)
	custom_minimum_size = Vector2(WIDTH, 0) if wide else room.size
	_fit()


func _fit() -> void:
	var around: float = get_theme_stylebox("panel").get_minimum_size().y + start_button.get_combined_minimum_size().y \
			+ $Lines.get_theme_constant("separation")
	scroll.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, tallest - around)
	size = Vector2.ZERO
	position.x = roundf(room.get_center().x - size.x / 2)
	# Without enough room for the text on a phone, it covers a bit of the picture.
	position.y = maxf(8, roundf(room.get_center().y - size.y / 2)) if is_wide else room.end.y - size.y
