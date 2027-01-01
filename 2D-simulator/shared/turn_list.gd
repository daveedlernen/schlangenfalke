class_name TurnList
extends ScrollContainer
# The text next to a picture: your turns, with the newest one at the bottom. A turn has a
# few lines, like the text you read, a correction and what you typed. The 2D simulator
# and Heimatlos both use it.

# The text needs more or less room now.
signal height_changed

const RED: Color = Color("ff7466")
const PALE: Color = Color("fbf4e4")
const GREY: Color = Color("878d9b")
const LIGHT_GREY: Color = Color("b9bdc8")

# Font sizes: on a phone, on a wide screen.
const OUTPUT_SIZE: Array[int] = [20, 22]
const CORRECTION_SIZE: Array[int] = [17, 17]
const WHY_SIZE: Array[int] = [14, 14]
const TYPED_SIZE: Array[int] = [16, 17]
# The letters never get smaller or bigger than this, as a part of their normal size.
const SMALLEST: float = 0.6
const BIGGEST: float = 2

@onready var turns: VBoxContainer = $Turns

var wide: bool = true
# How big the letters are, as a part of their normal size.
var letters: float = 1


func _ready() -> void:
	turns.minimum_size_changed.connect(_on_height_changed)


func new_turn() -> VBoxContainer:
	for old: Control in turns.get_children():
		old.modulate.a = 0.5
	var turn: VBoxContainer = VBoxContainer.new()
	turn.add_theme_constant_override("separation", 6)
	turns.add_child(turn)
	_show_turns()
	return turn


# Takes away all turns, or all but this one.
func clear(but: VBoxContainer = null) -> void:
	for old: Control in turns.get_children():
		if old != but:
			turns.remove_child(old)
			old.queue_free()


# "line" can have BBCode in it. For anything that was typed or written, use plain().
func add_line(turn: VBoxContainer, line: String, color: Color, sizes: Array[int], type: StringName = &"") -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.theme_type_variation = type
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.text = line
	label.add_theme_color_override("default_color", color)
	label.set_meta("sizes", sizes)
	turn.add_child(label)
	_style_line(label)
	return label


# A list with a total instead of a line, see sum_list.gd.
func add_sums(turn: VBoxContainer, rows: Array, total: int) -> void:
	var sums: SumList = SumList.new(rows, total)
	turn.add_child(sums)
	_style_line(sums)


func add_correction(turn: VBoxContainer, sentence: String, correction: String, why: String) -> void:
	add_line(turn, mark_changes(sentence, correction), RED, CORRECTION_SIZE, &"SansText")
	if not why.is_empty():
		add_line(turn, plain(why), RED, WHY_SIZE, &"SansText")


func show_text(label: RichTextLabel, new_text: String) -> void:
	label.text = plain(new_text)
	label.add_theme_color_override("default_color", PALE)


func show_problem(label: RichTextLabel, problem: String) -> void:
	label.theme_type_variation = &"ProblemText"
	label.text = problem
	label.add_theme_color_override("default_color", GREY)


func set_wide(is_wide: bool) -> void:
	if wide != is_wide:
		wide = is_wide
		_show_turns()


# How tall the text is, with some room around it.
func full_height() -> float:
	return turns.get_combined_minimum_size().y + 20


# Gives the letters this size, or smaller if the newest turn doesn't fit into this space.
func fit_letters(space: Vector2, new_letters: float) -> void:
	var smaller: float = new_letters
	while smaller > SMALLEST and _height_with(smaller, space.x) > space.y:
		smaller -= 0.05
	set_letters(smaller)


func set_letters(new_letters: float) -> void:
	if not is_equal_approx(letters, new_letters):
		letters = new_letters
		_show_turns()


# How tall the newest turn is with letters of this size.
func _height_with(size_of_letters: float, width: float) -> float:
	var turn: Control = turns.get_child(-1)
	var height: float = turn.get_theme_constant("separation") * (turn.get_child_count() - 1)
	for label: Control in turn.get_children():
		if label is SumList:
			height += label.height_with(size_of_letters, width)
		elif label.visible:
			# The bold letters are a bit wider, so this is never too small.
			var font: Font = label.get_theme_font("bold_font")
			var font_size: int = _font_size(label, size_of_letters)
			var all_lines: float = font.get_multiline_string_size(label.get_parsed_text(), HORIZONTAL_ALIGNMENT_CENTER, width, font_size).y
			height += all_lines + roundf(all_lines / font.get_height(font_size)) * label.get_theme_constant("line_separation")
	return height


func _font_size(label: RichTextLabel, size_of_letters: float) -> int:
	return roundi(label.get_meta("sizes")[1 if wide else 0] * size_of_letters)


func _style_line(label: Control) -> void:
	if label is SumList:
		label.set_letters(letters, wide)
		return
	var font_size: int = _font_size(label, letters)
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_font_size_override("bold_font_size", font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER


# A phone only has room for the newest turn, under the picture. On a wide screen
# the older ones stay above it, faded.
func _show_turns() -> void:
	turns.alignment = BoxContainer.ALIGNMENT_END if wide else BoxContainer.ALIGNMENT_CENTER
	for i: int in turns.get_child_count():
		var turn: Control = turns.get_child(i)
		turn.visible = wide or i == turns.get_child_count() - 1
		for label: Control in turn.get_children():
			_style_line(label)


# Scrolls to the newest turn. If it's too tall to fit, you see it from the top,
# where the output text is.
func _on_height_changed() -> void:
	height_changed.emit()
	await get_tree().process_frame
	scroll_vertical = int((turns.get_child(-1) as Control).position.y)


static func plain(line: String) -> String:
	return line.replace("[", "[lb]")


# The corrected sentence, with the words that changed in bold.
static func mark_changes(typed: String, corrected: String) -> String:
	var old: PackedStringArray = typed.split(" ", false)
	var new: PackedStringArray = corrected.split(" ", false)
	# same[i][j] is how many words old and new still have in common from i and j on.
	var same: Array = []
	for i: int in old.size() + 1:
		var row: Array = []
		row.resize(new.size() + 1)
		row.fill(0)
		same.append(row)
	for i: int in range(old.size() - 1, -1, -1):
		for j: int in range(new.size() - 1, -1, -1):
			same[i][j] = same[i + 1][j + 1] + 1 if old[i] == new[j] else maxi(same[i + 1][j], same[i][j + 1])

	var words: PackedStringArray = []
	var i: int = 0
	for j: int in new.size():
		while i < old.size() and old[i] != new[j] and same[i + 1][j] >= same[i][j + 1]:
			i += 1
		var word: String = plain(new[j])
		if i < old.size() and old[i] == new[j]:
			words.append(word)
			i += 1
		else:
			words.append("[b]%s[/b]" % word)
	return " ".join(words)
