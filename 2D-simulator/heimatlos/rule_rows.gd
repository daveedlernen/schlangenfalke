class_name RuleRows
extends VBoxContainer
# The greeter's rules from rules.gd, one below the other. Each one has its number, a picture of
# who it's for, and what to do or to say. They're in the rulebook and in the popup before a
# shift with new ones.

const ROW_HEIGHT: float = 54
const TITLE_HEIGHT: float = 34
const NUMBER_WIDTH: float = 38
const PICTURE_WIDTH: float = 48
const GAP: int = 5
# How big a pixel in a picture is.
const PIXEL: float = 2
const BORDER: float = 4

const INK: Color = Color("120b0e")
const PALE: Color = Color("fbf0d2")
const LINE: Color = Color("c4a562")
const BROWN: Color = Color("6b4a2a")
# Behind a rule that's marked.
const MARK: Color = Color("cf8f1c")

# How much room there is on the left of a rule and on the right of it.
@export var margin: int = 13


# With titles, it's like in a book. Without them, there are only the rules, with a line above and
# below each one.
func show_parts(parts: Array[Dictionary], has_titles: bool) -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	for part: Dictionary in parts:
		if has_titles and not part["title"].is_empty():
			if get_child_count() > 0:
				_add_line(INK, BORDER)
			_add_title(part["title"])
			_add_line(INK, BORDER)
		for rule: Dictionary in part["rules"]:
			if rule != part["rules"][0] or not has_titles:
				_add_line(LINE, 2)
			_add_rule(rule)
	if not has_titles:
		_add_line(LINE, 2)


func _add_line(color: Color, height: float) -> void:
	var line: ColorRect = ColorRect.new()
	line.color = color
	line.custom_minimum_size.y = height
	line.mouse_filter = MOUSE_FILTER_PASS   # so that you can scroll on a phone
	add_child(line)


func _add_title(title: String) -> void:
	var paper: PanelContainer = PanelContainer.new()
	paper.theme_type_variation = &"RuleTitle"
	paper.custom_minimum_size.y = TITLE_HEIGHT
	paper.mouse_filter = MOUSE_FILTER_PASS
	add_child(paper)
	_add_label(_add_room(paper), &"PhraseName", title, 15, PALE)


func _add_rule(rule: Dictionary) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	row.custom_minimum_size.y = ROW_HEIGHT
	var is_marked: bool = rule.get("is_marked", false)
	var small: Color = INK if is_marked else BROWN   # brown is hard to read on the mark
	_add_room(_add_mark() if is_marked else self).add_child(row)

	var number: Label = _add_label(row, &"PopupTitle", "§ %d" % rule["number"], 21, small)
	number.custom_minimum_size.x = NUMBER_WIDTH
	var frame: CenterContainer = CenterContainer.new()
	frame.custom_minimum_size.x = PICTURE_WIDTH
	row.add_child(frame)
	frame.add_child(_picture(rule["picture"]))

	var lines: VBoxContainer = VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 0)
	row.add_child(lines)
	var has_detail: bool = not rule["detail"].is_empty()
	var text: Label = _add_label(lines, &"PhraseName", rule["text"], 17 if has_detail else 16, INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if has_detail:
		_add_label(lines, &"PhraseDetail", rule["detail"], 14, small)


func _add_mark() -> PanelContainer:
	var mark: PanelContainer = PanelContainer.new()
	var color: StyleBoxFlat = StyleBoxFlat.new()
	color.bg_color = MARK
	mark.add_theme_stylebox_override("panel", color)
	mark.mouse_filter = MOUSE_FILTER_PASS
	add_child(mark)
	return mark


func _add_room(parent: Control) -> MarginContainer:
	var room: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right"]:
		room.add_theme_constant_override("margin_" + side, margin)
	room.mouse_filter = MOUSE_FILTER_PASS
	parent.add_child(room)
	return room


func _add_label(parent: Control, type: StringName, text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = type
	label.text = text
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


# Whoever comes in looks to the right, and whoever leaves looks to the left, like at the door.
func _picture(of: String) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	var is_head: bool = of in ["arrives", "leaves"]
	picture.texture = Person.picture_of_head() if is_head else Person.picture_of(of)
	picture.material = null if is_head else Person.paint(of)
	picture.flip_h = of == "arrives"
	picture.texture_filter = TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = picture.texture.get_size() * PIXEL
	picture.mouse_filter = MOUSE_FILTER_PASS
	return picture
