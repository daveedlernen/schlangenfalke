extends Control
# How you're doing, behind a button in the bottom left of the picture. It's for a place
# where you have something else to look at, like the greeter's shift. Everywhere else you see
# the strip in status.tscn all the time, and here the same strip opens over the button. As
# soon as you type or tap somewhere else it closes, like the list of phrases.
#
# It has a z_index of 7 in stats_menu.tscn, above the scene and below the list of phrases.

# Sizes: on a phone, on a wide screen.
const BUTTON_SIZE: Array[float] = [44, 46]
const MARGIN: Array[Vector2] = [Vector2(12, 8), Vector2(24, 19)]
const PANEL_SIZE: Array[Vector2] = [Vector2(300, 86), Vector2(330, 86)]
const BORDER: float = 4

const INK: Color = Color("120b0e")
const PALE: Color = Color("fbf0d2")

@onready var button: Button = $Button
@onready var icon: Control = $Button/Icon
@onready var panel: PanelContainer = $Panel
@onready var status: Control = $Panel/Status


func _ready() -> void:
	button.toggled.connect(_on_toggled)
	icon.draw.connect(_draw_icon)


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


func show_life() -> void:
	status.show_life()


func layout(wide: bool, height: float) -> void:
	var size_now: int = 1 if wide else 0
	button.size = Vector2.ONE * BUTTON_SIZE[size_now]
	button.position = Vector2(MARGIN[size_now].x, roundf(height - MARGIN[size_now].y - button.size.y))
	icon.position = button.size / 2 - Vector2(8, 8)
	panel.size = PANEL_SIZE[size_now]
	panel.position = button.position - Vector2(0, panel.size.y - BORDER)


func _on_toggled(open: bool) -> void:
	panel.visible = open
	icon.queue_redraw()


# Three bars, made of blocks like the rest of the pixel art.
func _draw_icon() -> void:
	for bar: Rect2 in [Rect2(0, 10, 4, 6), Rect2(6, 2, 4, 14), Rect2(12, 6, 4, 10)]:
		icon.draw_rect(bar, INK if is_open() else PALE)
