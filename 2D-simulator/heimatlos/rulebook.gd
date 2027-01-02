extends Control
# What the greeter has to say to whom, behind the button with the clipboard below the Phrases.
# As soon as you type or tap somewhere else it closes, like the list of phrases. The time
# doesn't wait while you read it.
#
# It has a z_index of 8 in rulebook.tscn, above the things in a scene and below the Menu.

# You've opened it.
signal opened

# Sizes: on a phone, on a wide screen.
const BUTTON_SIZE: Array[float] = [44, 46]
const GAP: Array[float] = [8, 10]   # to the Phrases
const PANEL_WIDTH: float = 330
const BORDER: float = 4

const INK: Color = Color("120b0e")
const PALE: Color = Color("fbf0d2")
# The clipboard, made of blocks like the rest of the pixel art.
const BLOCK: float = 2
const CLIPBOARD: Array[String] = [
	"...###...",
	"####.####",
	"#.......#",
	"#.#.###.#",
	"#.......#",
	"#.#.###.#",
	"#.......#",
	"#.#.###.#",
	"#.......#",
	"#########",
]

@onready var button: Button = $Button
@onready var icon: Control = $Button/Icon
@onready var panel: PanelContainer = $Panel
@onready var scroll: ScrollContainer = $Panel/Scroll
@onready var rules: RuleRows = $Panel/Scroll/Rules

var has_rules: bool = false
var room: float = 0   # how tall the panel can get


func _ready() -> void:
	button.toggled.connect(_on_toggled)
	icon.draw.connect(_draw_icon)
	rules.minimum_size_changed.connect(_fit)
	scroll.get_v_scroll_bar().modulate = RuleRows.LINE


# Taps and clicks anywhere else.
func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventMouseButton or not event.pressed:
		return
	for part: Control in [button, panel]:
		if part.get_global_rect().has_point(event.position):
			return
	close()


func is_open() -> bool:
	return button.button_pressed


func close() -> void:
	button.button_pressed = false


# See rulebook() in rules.gd. Not every job has any.
func show_rules(parts: Array[Dictionary]) -> void:
	has_rules = not parts.is_empty()
	rules.show_parts(parts, true)


# "phrases" is where the button above it is, and "bottom" is how far down there's room.
func layout(wide: bool, phrases: Rect2, bottom: float) -> void:
	var size_now: int = 1 if wide else 0
	button.size = Vector2.ONE * BUTTON_SIZE[size_now]
	button.position = Vector2(phrases.position.x, phrases.end.y + GAP[size_now])
	icon.position = (button.size / 2 - Vector2(CLIPBOARD[0].length(), CLIPBOARD.size()) * BLOCK / 2).round()
	panel.position = button.position + Vector2(0, button.size.y - BORDER)
	room = bottom - panel.position.y - BORDER * 2
	_fit()


func _fit() -> void:
	scroll.custom_minimum_size = Vector2(PANEL_WIDTH - BORDER * 2, minf(rules.get_combined_minimum_size().y, room))
	panel.size = Vector2.ZERO


func _on_toggled(open: bool) -> void:
	panel.visible = open
	scroll.scroll_vertical = 0
	icon.queue_redraw()
	if open:
		opened.emit()


func _draw_icon() -> void:
	for y: int in CLIPBOARD.size():
		for x: int in CLIPBOARD[y].length():
			if CLIPBOARD[y][x] == "#":
				icon.draw_rect(Rect2(Vector2(x, y) * BLOCK, Vector2.ONE * BLOCK), INK if is_open() else PALE)
