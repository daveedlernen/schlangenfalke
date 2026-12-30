extends PanelContainer
# Help for the first time you do something, next to the button with the rulebook, or in its place
# where there's none. See tip() in places/life_scene.gd.
#
# It has a z_index of 7 in tip.tscn, above the scene and below the rulebook.

const GAP: float = 10      # to the button, and to the lower edge of the picture
const MARGIN: float = 12   # to the right edge of the picture
# A text that needs two lines gets them about equally long.
const HALF: float = 0.6

@onready var text: Label = $Lines/Text
@onready var says: Label = $Lines/Says

# What it shows now.
var shown: Dictionary = {}
var button: Rect2          # the one with the rulebook
var picture: Vector2       # how big the picture is
var heads: float = 0       # how far down the heads in it start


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
	var one_line: float = font.get_string_size(text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 2
	var widest: float = picture.x - MARGIN - button.end.x - GAP - get_theme_stylebox("panel").get_minimum_size().x
	text.custom_minimum_size.x = ceilf(one_line if one_line <= widest else minf(one_line * HALF, widest))
	_place()


# In a small picture it's at the bottom, so that you can see who it's about.
func _place() -> void:
	size = Vector2.ZERO
	position = Vector2(button.end.x + GAP, button.position.y)
	if position.y + size.y > heads:
		position.y = picture.y - GAP - size.y
