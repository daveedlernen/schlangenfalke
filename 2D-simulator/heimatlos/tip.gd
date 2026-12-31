extends PanelContainer
# Help for the first time you do something, next to the button with the rulebook, or in its place
# where there's none. With "is_at_next" it's at Next, and if you need the arrow or a shortcut, it's next
# to that. The one about your health is next to the bar. See tip() in places/life_scene.gd.
#
# It has a z_index of 7 in tip.tscn, above the scene and below the rulebook.

const GAP: float = 10      # to the button, and to the lower edge of the picture
const MARGIN: float = 12   # to the right edge of the picture
# A text that needs two lines gets them about equally long.
const HALF: float = 0.6
# How much there has to be below Next for a text to go there.
const ROOM_BELOW_NEXT: float = 90

@onready var text: Label = $Lines/Text
@onready var says: Label = $Lines/Says

# What it shows now.
var shown: Dictionary = {}
var button: Rect2          # the one with the rulebook
var picture: Vector2       # how big the picture is
var heads: float = 0       # how far down the heads in it start
var next: Rect2            # the button that says Next
var lowest: float = 0      # where the screen ends
var arrow: Rect2           # the one to the right
var shortcut: Rect2        # what you can tap in the picture
var health: Rect2          # the bar with your health


func _ready() -> void:
	minimum_size_changed.connect(_place)   # once the text has its lines


# With {} there's nothing to show.
func show_tip(tip: Dictionary) -> void:
	visible = not tip.is_empty()
	if tip == shown or not visible:
		return
	shown = tip
	text.text = tip["text"]
	says.text = tip["says"]
	says.visible = not says.text.is_empty()
	_fit()


func layout(new_button: Rect2, new_picture: Vector2, new_heads: float) -> void:
	button = new_button
	picture = new_picture
	heads = new_heads
	_fit()


func _fit() -> void:
	var font: Font = text.get_theme_font("font")
	var font_size: int = text.get_theme_font_size("font_size")
	var one_line: float = font.get_multiline_string_size(text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 2
	var widest: float = picture.x - MARGIN - button.end.x - GAP - get_theme_stylebox("panel").get_minimum_size().x
	if shown.get("is_at_next", false):   # below Next it's next to the big mic, so it's narrow
		var two_lines: Vector2 = font.get_multiline_string_size(text.text, HORIZONTAL_ALIGNMENT_LEFT, one_line * HALF, font_size)
		text.custom_minimum_size.x = ceilf(two_lines.x + 2 if _has_room_below_next() else one_line)
	elif shown.get("needs", "") == "health":   # it has two lines already
		text.custom_minimum_size.x = ceilf(minf(one_line, widest))
	else:
		text.custom_minimum_size.x = ceilf(one_line if one_line <= widest else minf(one_line * HALF, widest))
	_place()


func _has_room_below_next() -> bool:
	return lowest - next.end.y > ROOM_BELOW_NEXT


# In a small picture it's at the bottom, so that you can see who it's about.
func _place() -> void:
	size = Vector2.ZERO
	if shown.get("is_at_next", false):
		position = Vector2(next.end.x - size.x, next.end.y + GAP if _has_room_below_next() else next.position.y - GAP - size.y)
		return
	match shown.get("needs", ""):
		"arrow":
			position = arrow.position + Vector2(-GAP - size.x, arrow.size.y - size.y)
			return
		"shortcut":
			position = Vector2(shortcut.end.x, shortcut.get_center().y - size.y / 2).round()
			return
		"health":   # on a wide screen the bar is next to the picture, and on a phone it's below
			var is_next_to: bool = health.position.x > picture.x
			position = Vector2(picture.x - GAP - size.x, health.get_center().y - size.y / 2).round() if is_next_to else Vector2(MARGIN, picture.y - GAP - size.y)
			return
	position = Vector2(button.end.x + GAP, button.position.y)
	if position.y + size.y > heads:
		position.y = picture.y - GAP - size.y
