extends Control
# What you just said, over your head, for as long as the LLM reads it. It's made of
# blocks as big as the pixels of the scene.
#
# It has a z_index of 6 in speech_bubble.tscn, above the scene and below everything else.

const INK: Color = Color("120b0e")
const PALE: Color = Color("fbf0d2")
# On a phone, on a wide screen.
const FONT_SIZE: Array[int] = [21, 30]
const SMALLEST_FONT: int = 12
const LINES: int = 2
const MARGIN: float = 12   # to the edges of the picture
const TAIL: int = 3        # how many blocks long it is
const OVERLAP: int = 4     # how many blocks of it can be in front of your head

@onready var label: Label = $Label

var is_wide: bool = true
var head: Vector2               # the middle of the top of your head
var looks_right: bool = true
var room: float = 0             # how wide the picture is
var top: float = 0              # where the space over your head starts
var block: float = 5
var tail_at: float = 0


func say(sentence: String) -> void:
	label.text = sentence
	show()
	_fit()


func layout(wide: bool, new_head: Vector2, to_the_right: bool, new_block: float, new_room: float, new_top: float) -> void:
	is_wide = wide
	head = new_head
	looks_right = to_the_right
	block = new_block
	room = new_room
	top = new_top
	_fit()


func _fit() -> void:
	var font: Font = label.get_theme_font("font")
	var font_size: int = FONT_SIZE[1 if is_wide else 0]
	var widest: float = room - MARGIN * 2 - block * 6
	var text_size: Vector2
	while true:
		text_size = font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, widest, font_size, LINES)
		size.y = (ceilf(text_size.y / block) + 3) * block
		if font_size == SMALLEST_FONT or size.y + TAIL * block <= head.y - top + OVERLAP * block:
			break
		font_size -= 1
	label.add_theme_font_size_override("font_size", font_size)
	label.size = text_size.ceil() + Vector2(2, 0)   # so that it doesn't break the line on its own
	size.x = (ceilf(label.size.x / block) + 6) * block
	label.position = ((size - label.size) / 2).round()
	position.x = roundf(clampf(head.x - size.x / 2, MARGIN, room - MARGIN - size.x))
	position.y = roundf(maxf(top, head.y - size.y - TAIL * block))
	tail_at = roundf((head.x - position.x) / block) * block
	queue_redraw()


func _draw() -> void:
	# Without the four corners.
	draw_rect(Rect2(block, 0, size.x - block * 2, size.y), INK)
	draw_rect(Rect2(0, block, size.x, size.y - block * 2), INK)
	draw_rect(Rect2(Vector2(block, block), size - Vector2(block, block) * 2), PALE)
	# The tail gets narrower and points to where you look.
	for row: int in TAIL:
		var width: int = TAIL - row
		if row > 0:
			_draw_blocks(-1, row, width + 2, INK)
		_draw_blocks(0, row, width, PALE)
	_draw_blocks(-1, TAIL, 2, INK)


# Blocks next to each other in the tail, counted from where it points. Row 0 is the lower
# edge of the bubble.
func _draw_blocks(from: int, row: int, count: int, color: Color) -> void:
	var x: float = tail_at + (-(from + count) if looks_right else from) * block
	draw_rect(Rect2(x, size.y + (row - 1) * block, count * block, block), color)
