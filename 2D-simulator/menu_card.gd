class_name MenuCard
extends Button
# A card on a menu page: a picture and a name, with a line between them.

const BORDER: float = 4
const NAME_HEIGHT: float = 60

@onready var picture: TextureRect = $Picture
@onready var line: ColorRect = $Line
@onready var label: Label = $Name

var card_name: String
var small_picture: Texture2D
var wide_picture: Texture2D = null   # not every card has one


func _ready() -> void:
	label.text = card_name
	label.add_theme_color_override("font_color", get_theme_color("font_color"))
	line.color = (get_theme_stylebox("normal") as StyleBoxFlat).border_color


# Grey cards can't be picked.
func set_grey(grey: bool) -> void:
	disabled = grey
	for part: Control in [picture, label]:
		part.modulate.a = 0.4 if grey else 1.0


# The small picture on the left, and the name next to it.
func show_as_row(height: float, font_size: int, gap: float) -> void:
	var side: float = height - BORDER * 2
	picture.texture = small_picture
	_place(Vector2(side, side), Rect2(BORDER + side, BORDER, BORDER, side))
	label.add_theme_font_size_override("font_size", font_size)
	label.position = Vector2(BORDER * 2 + side + gap, 0)
	label.size.y = height
	custom_minimum_size = Vector2(0, height)


# The wide picture on top, and the name below it.
func show_as_tile(picture_size: Vector2) -> void:
	picture.texture = wide_picture
	_place(picture_size, Rect2(BORDER, BORDER + picture_size.y, picture_size.x, BORDER))
	label.add_theme_font_size_override("font_size", 26)
	label.position = Vector2(BORDER + 22, BORDER * 2 + picture_size.y)
	label.size.y = NAME_HEIGHT
	custom_minimum_size = tile_size(picture_size)


static func tile_size(picture_size: Vector2) -> Vector2:
	return picture_size + Vector2(BORDER * 2, BORDER * 3 + NAME_HEIGHT)


func _place(picture_size: Vector2, line_at: Rect2) -> void:
	picture.position = Vector2(BORDER, BORDER)
	picture.size = picture_size
	line.position = line_at.position
	line.size = line_at.size
