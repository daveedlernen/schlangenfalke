extends ColorRect
# Makes everything dark except for what you need next, and until you've used that, nothing else works.
# See tip() in places/life_scene.gd.
#
# It has a z_index of 12 in life_screen.tscn, above everything else in a life, and what stays bright
# is above that. The Menu always works, so in settings_menu.tscn it's above both and in the group "menu".

# Something was pressed, before it's clear whether that works. It can also get light again first.
signal pressed(event: InputEvent)

const BRIGHT: int = 13

# What everything is dark for, one of the "needs" of a tip, or "". For "arrow" it isn't dark.
var reason: String = ""
# What stays bright, and the z_index that each one has otherwise.
var parts: Array[CanvasItem] = []
var usual: Array[int] = []
# What's in front of something bright, like a button in front of the picture. It's just as dark there.
var in_front: Array[Control] = []
# The ones of the parts that work.
var working: Array[Control] = []
# Which keys do what they always do: none, only Enter, or all of them.
enum Keys { NONE, ENTER, ALL }
var keys: Keys = Keys.NONE


func show_only(new_parts: Array, new_working: Array = [], new_keys: Keys = Keys.NONE, new_in_front: Array = []) -> void:
	for i: int in parts.size():
		parts[i].z_index = usual[i]
	for part: Control in in_front:
		part.modulate = Color.WHITE
	in_front.assign(new_in_front)
	for part: Control in in_front:
		part.modulate = Color.WHITE.darkened(color.a)
	parts.assign(new_parts + new_in_front)
	usual.assign(parts.map(func(part: CanvasItem) -> int: return part.z_index))
	for part: CanvasItem in parts:
		part.z_index = BRIGHT
	working.assign(new_working)
	keys = new_keys
	visible = not parts.is_empty()


func lets_you_type() -> bool:
	return not visible or keys == Keys.ALL


func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed():
		return
	pressed.emit(event)
	if not visible:
		return
	var is_allowed: bool = keys == Keys.ALL or keys == Keys.ENTER and event.is_action("ui_text_submit")
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		is_allowed = (working + get_tree().get_nodes_in_group("menu")).any(func(part: Control) -> bool:
			return part.is_visible_in_tree() and part.get_global_rect().has_point(event.position))
	if not is_allowed:
		get_viewport().set_input_as_handled()
