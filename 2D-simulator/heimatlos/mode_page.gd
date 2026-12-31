extends Control
# The second page of a new life: the language of the game on top, and whether you play with your
# voice or with text. You can change voice or text later in the Menu.

# You've picked Voice or Text.
signal picked(is_voice: bool)

# In alphabetical order. The game only exists in the one with "is_on", so the
# others are grey. Inter doesn't have the letters for the ones with a font.
const LANGUAGES: Array[Dictionary] = [
	{ "name": "Bahasa Indonesia" },
	{ "name": "Bosanski" },
	{ "name": "English", "is_on": true },
	{ "name": "Español" },
	{ "name": "Français" },
	{ "name": "Tagalog" },
	{ "name": "Tiếng Việt" },
	{ "name": "Türkçe" },
	{ "name": "Українська" },
	{ "name": "العربية", "font": preload("res://heimatlos/fonts/NotoSansArabic.woff2") },
	{ "name": "हिन्दी", "font": preload("res://heimatlos/fonts/NotoSansDevanagari.woff2") },
	{ "name": "中文", "font": preload("res://heimatlos/fonts/NotoSansSC.woff2") },
]
const GREY: Color = Color("958361")
const ARROW: Color = Color("120b0e")

const WIDTH: float = 342
const LANGUAGE_HEIGHT: float = 56
const ROW_HEIGHT: float = 42
const EDGE: float = 4          # of the paper, and the list starts on it
const MARGIN: float = 8        # to the edge of the screen
const TITLE_DOWN: float = 104  # from the top to the middle of the title
const MODES_DOWN: float = 144  # from the top to Voice and Text
const TALLEST_MODE: float = 180
const SHORTEST_MODE: float = 150
const MODE_GAP: float = 12
# How far down all of it starts, as a part of the screen's height.
const TOP_PART: float = 0.22

@onready var language: PanelContainer = $Language
@onready var language_button: Button = $Language/Button
@onready var arrow: Control = $Language/Button/Arrow
@onready var title: Label = $Title
@onready var modes: Array[Button] = [$Voice, $Text]
@onready var list: PanelContainer = $List
@onready var rows: VBoxContainer = $List/Scroll/Rows


func _ready() -> void:
	arrow.draw.connect(_draw_arrow)
	language_button.pressed.connect(func() -> void: list.visible = not list.visible)
	modes[0].pressed.connect(func() -> void: picked.emit(true))
	modes[1].pressed.connect(func() -> void: picked.emit(false))
	for which: Dictionary in LANGUAGES:
		_add_language(which)


func _add_language(which: Dictionary) -> void:
	var row: Button = Button.new()
	row.theme_type_variation = &"RowButton"
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.text = which["name"]
	row.custom_minimum_size.y = ROW_HEIGHT
	row.mouse_filter = MOUSE_FILTER_PASS   # so you can scroll with your finger on it
	row.toggle_mode = true
	row.set_pressed_no_signal(which.has("is_on"))
	row.disabled = not which.has("is_on")
	row.add_theme_color_override("font_disabled_color", GREY)
	rows.add_child(row)
	if which.has("font"):
		row.add_theme_font_override("font", _as_tall_as(row.get_theme_font("font"), which["font"], row.get_theme_font_size("font_size")))
	row.pressed.connect(func() -> void:
		row.set_pressed_no_signal(true)
		list.hide())


# These fonts leave a lot more room above and below the letters, and would make their rows taller.
func _as_tall_as(other: Font, font: Font, letters: int) -> Font:
	var result: FontVariation = FontVariation.new()
	result.base_font = font
	result.spacing_top = roundi(other.get_ascent(letters) - font.get_ascent(letters))
	result.spacing_bottom = roundi(other.get_descent(letters) - font.get_descent(letters))
	return result


# A tap anywhere else closes the list.
func _input(event: InputEvent) -> void:
	if not list.visible or not event is InputEventMouseButton or not event.pressed:
		return
	if not list.get_global_rect().has_point(event.position) and not language.get_global_rect().has_point(event.position):
		list.hide()


func layout(_is_wide: bool) -> void:
	var mode_height: float = clampf(size.y - MODES_DOWN - MARGIN * 2, SHORTEST_MODE, TALLEST_MODE)
	var top: float = minf(size.y * TOP_PART, size.y - MODES_DOWN - mode_height - MARGIN)
	var corner: Vector2 = Vector2((size.x - WIDTH) / 2, top).round()
	language.position = corner
	language.size = Vector2(WIDTH, LANGUAGE_HEIGHT)
	title.size = Vector2(WIDTH, title.get_minimum_size().y)
	title.position = corner + Vector2(0, roundf(TITLE_DOWN - title.size.y / 2))
	var mode_width: float = (WIDTH - MODE_GAP) / 2
	for i: int in 2:
		modes[i].position = corner + Vector2(i * (mode_width + MODE_GAP), MODES_DOWN)
		modes[i].size = Vector2(mode_width, mode_height)
	# If it's too long for the screen, you scroll in it.
	list.position = corner + Vector2(0, LANGUAGE_HEIGHT - EDGE)
	list.size = Vector2(WIDTH, minf(rows.get_combined_minimum_size().y + EDGE * 2, size.y - list.position.y - MARGIN))


# The same one as in the Menu.
func _draw_arrow() -> void:
	for row: int in 4:
		arrow.draw_rect(Rect2(row * 2, row * 2, 14 - row * 4, 2), ARROW)
