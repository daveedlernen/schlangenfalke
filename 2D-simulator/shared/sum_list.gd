class_name SumList
extends Control
# A list of what you earned, with the total under it. It's a part of a turn in TurnList, in place of
# a line of text.

const LINE: Color = Color("6b4a2a")
const TOTAL: Color = Color("cf8f1c")
# Font sizes, like the ones in TurnList: on a phone, on a wide screen.
const NAME_SIZE: Array[int] = TurnList.OUTPUT_SIZE
const NUMBER_SIZE: Array[int] = [18, 20]
const TOTAL_SIZE: Array[int] = [24, 26]
# With letters of the normal size: between the columns, between the lines, and how thick the line
# over the total is.
const COLUMN_GAP: float = 20
const LINE_GAP: float = 5
const THICKNESS: float = 2
# On a phone it's a bit narrower than the text.
const MARGIN: float = 14

# Each has a "name", a "count" and what that "earned".
var rows: Array = []
var total: int = 0
var letters: float = 1
var wide: bool = true

@onready var name_font: Font = get_theme_font("normal_font", "RichTextLabel")
@onready var number_font: Font = get_theme_font("font", "SendButton")
@onready var total_font: Font = get_theme_font("font", "BoldLabel")


# "$6", or "−$6" if it's less than 0.
static func dollars(amount: int) -> String:
	return ("−$%d" if amount < 0 else "$%d") % absi(amount)


func _init(new_rows: Array, new_total: int) -> void:
	rows = new_rows
	total = new_total
	mouse_filter = MOUSE_FILTER_PASS
	resized.connect(_fit)


func set_letters(new_letters: float, is_wide: bool) -> void:
	letters = new_letters
	wide = is_wide
	_fit()


# How tall it is with letters of this size.
func height_with(size_of_letters: float, width: float) -> float:
	var part: float = _part_that_fits(size_of_letters, width)
	return ceilf(rows.size() * _row_height(part) + (THICKNESS + LINE_GAP) * part + total_font.get_height(_size(TOTAL_SIZE, part)))


func _fit() -> void:
	if is_node_ready():
		custom_minimum_size.y = height_with(letters, size.x)
		queue_redraw()


# The letters get smaller if the longest line doesn't fit.
func _part_that_fits(size_of_letters: float, width: float) -> float:
	var columns: Array = [0.0, 0.0, _width(total_font, dollars(total), _size(TOTAL_SIZE, size_of_letters))]
	for row: Dictionary in rows:
		columns[0] = maxf(columns[0], _width(name_font, row["name"], _size(NAME_SIZE, size_of_letters)))
		columns[1] = maxf(columns[1], _width(number_font, str(row["count"]), _size(NUMBER_SIZE, size_of_letters)))
	var needed: float = columns[0] + columns[1] + columns[2] + COLUMN_GAP * 2 * size_of_letters
	return size_of_letters * clampf((width - _margin() * 2) / needed, 0.1, 1)


func _margin() -> float:
	return 0.0 if wide else MARGIN


func _size(sizes: Array[int], part: float) -> int:
	return maxi(floori(sizes[1 if wide else 0] * part), 1)


func _row_height(part: float) -> float:
	return name_font.get_height(_size(NAME_SIZE, part)) + LINE_GAP * part


func _width(font: Font, line: String, font_size: int) -> float:
	return font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _draw() -> void:
	var part: float = _part_that_fits(letters, size.x)
	var left: float = _margin()
	var right: float = size.x - _margin()
	var number_size: int = _size(NUMBER_SIZE, part)
	var total_size: int = _size(TOTAL_SIZE, part)
	var count_right: float = right - _width(total_font, dollars(total), total_size) - COLUMN_GAP * part
	var y: float = 0
	for row: Dictionary in rows:
		var base: float = y + name_font.get_ascent(_size(NAME_SIZE, part))
		_draw_name(row["name"], Vector2(left, base), part)
		_draw_number(number_font, str(row["count"]), Vector2(count_right, base), number_size, TurnList.PALE)
		_draw_number(number_font, dollars(row["earned"]), Vector2(right, base), number_size, TurnList.PALE)
		y += _row_height(part)
	draw_rect(Rect2(left, roundf(y), right - left, THICKNESS), LINE)
	var last: float = y + (THICKNESS + LINE_GAP) * part + total_font.get_ascent(total_size)
	_draw_name("Earned", Vector2(left, last), part)
	_draw_number(total_font, dollars(total), Vector2(right, last), total_size, TOTAL)


func _draw_name(line: String, at: Vector2, part: float) -> void:
	draw_string(name_font, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, _size(NAME_SIZE, part), TurnList.PALE)


# "at" is where it ends.
func _draw_number(font: Font, number: String, at: Vector2, font_size: int, color: Color) -> void:
	draw_string(font, at - Vector2(_width(font, number, font_size), 0), number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
