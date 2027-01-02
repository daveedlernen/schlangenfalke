extends Control
# The labels in the picture, like the prices in the store. What's on them is in tags() of each place, see
# places/life_scene.gd.

# The letters on a label in a dark color, and how small the ones on any label can get.
const LIGHT_LETTERS: Color = Color("fbf0d2")
const SMALLEST: int = 10


# A label that has to fit in a width gets smaller letters until it does.
func show_tags(scene: LifeScene, wide: bool) -> void:
	if scene.is_left():
		return
	for old: Node in get_children():
		old.free()
	for tag: Dictionary in scene.tags():
		var label: Label = Label.new()
		label.theme_type_variation = &"Tag"
		label.text = tag["text"]
		add_child(label)
		if tag.has("color"):
			_color(label, tag["color"])
		var letters: int = clampi(roundi(scene.scale.x * 2.2), 12, 19) if wide else 14   # on a wide phone the picture is small
		label.add_theme_font_size_override("font_size", letters)
		while tag.has("width") and label.get_minimum_size().x > tag["width"] * scene.scale.x and letters > SMALLEST:
			letters -= 1
			label.add_theme_font_size_override("font_size", letters)
		label.size = Vector2.ZERO
		label.position = (scene.position + tag["at"] * scene.scale - label.size / 2).round()


func _color(label: Label, color: Color) -> void:
	var paper: StyleBoxFlat = label.get_theme_stylebox("normal").duplicate()
	paper.bg_color = color
	label.add_theme_stylebox_override("normal", paper)
	if color.srgb_to_linear().get_luminance() < 0.18:   # darker than this, light letters are easier to read
		label.add_theme_color_override("font_color", LIGHT_LETTERS)
