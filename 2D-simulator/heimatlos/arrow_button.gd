extends Button
# Takes you to the room on the left or on the right, see ways() in places/life_scene.gd.

const SIZE: float = 52
const ARROW: PackedStringArray = [
	"...#.....",
	"..##.....",
	".########",
	"#########",
	".########",
	"..##.....",
	"...#.....",
]
# How big one block of the arrow is. On a screen it's always a whole number of pixels.
const BLOCK: float = 3.5

# -1 for the left, 1 for the right.
@export var way: int = -1


# An arrow made of blocks, like the rest of the pixel art.
func _draw() -> void:
	var density: float = get_window().content_scale_factor
	var block: float = maxf(roundf(BLOCK * density), 1) / density
	var columns: int = ARROW[0].length()
	var corner: Vector2 = ((size - Vector2(columns, ARROW.size()) * block) / 2 * density).floor() / density
	var color: Color = get_theme_color("font_pressed_color" if button_pressed else "font_color")
	for y: int in ARROW.size():
		for x: int in columns:
			if ARROW[y][x if way < 0 else columns - 1 - x] == "#":
				draw_rect(Rect2(corner + Vector2(x, y) * block, Vector2(block, block)), color)
