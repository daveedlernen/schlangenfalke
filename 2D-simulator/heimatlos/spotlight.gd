extends ColorRect
# Makes everything dark except for what you need next, and until you hit that, nothing else works.
# See tip() in places/life_scene.gd.
#
# It has a z_index of 12 in life_screen.tscn, above the Menu and everything else, and what stays
# bright is above that.

const BRIGHT: int = 13

# What stays bright, and the z_index that each one has otherwise.
var parts: Array[Control] = []
var usual: Array[int] = []
# The one of them that works.
var button: Button = null
# Whether Enter does what it always does.
var lets_enter: bool = false


func show_only(new_parts: Array, new_button: Button, with_enter: bool) -> void:
	for i: int in parts.size():
		parts[i].z_index = usual[i]
	parts.assign(new_parts)
	usual.assign(parts.map(func(part: Control) -> int: return part.z_index))
	for part: Control in parts:
		part.z_index = BRIGHT
	button = new_button
	lets_enter = with_enter
	visible = not parts.is_empty()


# The Menu is on another screen, so covering it isn't enough.
func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed():
		return
	var is_allowed: bool = lets_enter and event.is_action("ui_text_submit")
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		is_allowed = button.get_global_rect().has_point(event.position)
	if not is_allowed:
		get_viewport().set_input_as_handled()
