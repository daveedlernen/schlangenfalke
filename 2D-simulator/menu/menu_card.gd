class_name MenuCard
extends Button
# A card on a menu page: a picture and a name, with a line between them. Some cards have
# words in place of the picture, or only the name.

const BORDER: float = 4
const NAME_HEIGHT: float = 60

@onready var picture: TextureRect = $Picture
@onready var words_box: ColorRect = $Words
@onready var words_label: Label = $Words/Column/Words
@onready var small_words_label: Label = $Words/Column/SmallWords
@onready var line: ColorRect = $Line
@onready var label: Label = $Name
@onready var note_label: Label = $Note

var card_name: String
var note: String = ""
var small_picture: Texture2D = null
var wide_picture: Texture2D = null   # not every card has one
var words: String = ""
var small_words: String = ""
# How big the words are, as a part of the picture's height.
var letter_size: float = 0


func _ready() -> void:
	label.text = card_name
	label.add_theme_color_override("font_color", get_theme_color("font_color"))
	note_label.text = note
	line.color = (get_theme_stylebox("normal") as StyleBoxFlat).border_color
	line.visible = has_picture()
	picture.visible = small_picture != null
	picture.material = Palette.material_for(small_picture)
	words_box.visible = not words.is_empty()
	words_box.color = get_theme_color("picture_color")
	words_label.text = words
	words_label.add_theme_color_override("font_color", get_theme_color("font_color"))
	small_words_label.text = small_words
	small_words_label.visible = not small_words.is_empty()


func has_picture() -> bool:
	return small_picture != null or not words.is_empty()


# Grey cards can't be picked.
func set_grey(grey: bool) -> void:
	disabled = grey
	for part: Control in [picture, words_box, label]:
		part.modulate.a = 0.4 if grey else 1.0


# The small picture on the left, and the name next to it.
func show_as_row(height: float, font_size: int, gap: float) -> void:
	var side: float = height - BORDER * 2 if has_picture() else 0.0
	picture.texture = small_picture
	_place(Vector2(side, side), Rect2(BORDER + side, BORDER, BORDER, side))
	label.add_theme_font_size_override("font_size", font_size)
	label.position = Vector2(BORDER * (2 if has_picture() else 1) + side + gap, 0)
	label.size.y = height
	note_label.add_theme_font_size_override("font_size", roundi(font_size * 0.72))
	note_label.offset_right = -BORDER - gap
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
	words_box.position = picture.position
	words_box.size = picture_size
	words_label.add_theme_font_size_override("font_size", maxi(roundi(picture_size.y * letter_size), 1))
	small_words_label.add_theme_font_size_override("font_size", maxi(roundi(picture_size.y * letter_size * 0.62), 1))
	line.position = line_at.position
	line.size = line_at.size
