extends Button
# Voice or Text on the second page of a new life, with a mic or a keyboard above the name.

const TALK_BUTTON: GDScript = preload("res://heimatlos/talk_button.gd")
const KEYBOARD_BUTTON: GDScript = preload("res://heimatlos/keyboard_button.gd")

const PICTURE: Color = Color("fbf0d2")
const LETTERS: int = 20
# From the middle of the button.
const PICTURE_UP: float = 26
const LABEL_DOWN: float = 54
const MIC_SCALE: float = 0.566   # as big as the one on the big button
const BLOCK: float = 5           # of the keyboard, which is 14 blocks wide and 9 tall

@export var label: String
@export var is_voice: bool = false


func _draw() -> void:
	var middle: Vector2 = (size / 2).floor()
	var font: Font = get_theme_font("font")
	var down: float = LABEL_DOWN + (font.get_ascent(LETTERS) - font.get_descent(LETTERS)) / 2
	draw_string(font, Vector2(0, middle.y + down), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, LETTERS, get_theme_color("font_color"))
	var center: Vector2 = middle - Vector2(0, PICTURE_UP)
	if is_voice:
		draw_set_transform(center, 0, Vector2.ONE * MIC_SCALE)
		TALK_BUTTON.draw_mic(self, PICTURE)
	else:
		KEYBOARD_BUTTON.draw_keyboard(self, (center - Vector2(14, 9) * BLOCK / 2).floor(), BLOCK, PICTURE)
