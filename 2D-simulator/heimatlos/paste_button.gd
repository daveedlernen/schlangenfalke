extends Button
# On a phone, this comes up above the text box when you hold your finger on the box. The
# phone has its own Paste for that, but not for a box that Godot draws. On a computer you
# paste with Ctrl + V, see web.gd.
#
# It has a z_index of 7 in paste_button.tscn, above the scene and below the list of phrases.

# How long you hold the box, in seconds, and how far the finger can move meanwhile.
const HOLD_TIME: float = 0.5
const HOLD_ROOM: float = 12
const GAP: float = 6

# Set in life_screen.tscn.
@export var box: LineEdit
var held_at: Vector2
var held_for: float = 0


func _ready() -> void:
	set_process(false)
	set_active(true)
	box.gui_input.connect(_on_box_input)
	pressed.connect(_paste)


# There's nothing to paste into while you can't type.
func set_active(active: bool) -> void:
	set_process_input(active and DisplayServer.is_touchscreen_available())
	if not active:
		set_process(false)
		hide()


func _on_box_input(event: InputEvent) -> void:
	if is_processing_input() and event is InputEventScreenTouch and event.pressed:
		held_at = box.get_global_transform() * event.position
		held_for = 0
		set_process(true)


# Letting go or moving the finger away ends the hold, and a tap anywhere else closes this.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.position.distance_to(held_at) > HOLD_ROOM:
		set_process(false)
	elif event is InputEventMouseButton:
		set_process(false)
		if event.pressed and not get_global_rect().has_point(event.position):
			hide()


func _process(delta: float) -> void:
	held_for += delta
	if held_for >= HOLD_TIME:
		set_process(false)
		show()
		layout()


func layout() -> void:
	size = Vector2.ZERO
	var x: float = clampf(held_at.x - size.x / 2, box.position.x, box.position.x + box.size.x - size.x)
	position = Vector2(x, box.position.y - size.y - GAP).round()


func _paste() -> void:
	hide()
	Web.paste_into(box)
