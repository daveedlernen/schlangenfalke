extends Control
# The Menu: its button, the panel with the rows, the list that drops down from a row, and the page with
# the typewriters. It's on every screen, so it's in main.tscn.
#
# What's in it is the table in _all_rows(). So a new setting is one more entry there, and a variable with
# an entry in _all_saved() in shared/settings.gd.
#
# Everything here has a z_index of 14 in settings_menu.tscn. The things in a scene use 1 to 6, and would
# be drawn on top of the Menu otherwise. The page with the typewriters has 15, because it covers
# everything.

signal main_menu_picked
signal skar_picked
# You've picked something else, and the screen can look different now.
signal changed

const ROW: PackedScene = preload("res://menu/setting_row.tscn")
const INK: Color = Color("0c0c12")
const PALE: Color = Color("eceef2")
# How much room "Picked" leaves on its right, with and without an arrow there.
const BESIDE_ARROW: float = 44
const TO_THE_EDGE: float = 18

@onready var dim: ColorRect = $Dim
@onready var button: Button = $Button
@onready var bars: Control = $Button/Bars
@onready var panel: PanelContainer = $Panel
@onready var rows: VBoxContainer = $Panel/Rows
@onready var picker: PanelContainer = $Picker
@onready var options: VBoxContainer = $Picker/Options
@onready var typewriter_page: Control = $TypewriterPage

# The entries of the table, for each row in the panel.
var entries: Dictionary = {}
# The row whose list is open, or null.
var picking_for: Button = null


# Every row, from top to bottom:
#   text      what it says
#   in        where it is, see show_rows()
#   is_debug  it's only there for testing, see has_debug() in web.gd
#   setting   which variable in settings.gd it's for. It shows what you've picked there
#   options   what you can pick, as { value: what it's called }, in a list that drops down. Without
#             them, a tap turns the setting on and off
#   tap       what a tap does instead. The Menu closes first
func _all_rows() -> Array[Dictionary]:
	var languages: Dictionary = {}
	for language: String in Settings.LANGUAGES:
		languages[language] = Settings.LANGUAGES[language]["own"]
	var silences: Dictionary = {}
	for seconds: int in Settings.SILENCES:
		silences[seconds] = "1 second" if seconds == 1 else "%d seconds" % seconds
	var speech_models: Dictionary = {}
	for model: String in Settings.SPEECH_MODELS:
		speech_models[model] = Settings.SPEECH_MODELS[model]["name"]
	var colors: Dictionary = {}
	for version: String in Palette.ALL:
		colors[version] = Palette.ALL[version]["name"]

	# The languages are only for the 2D simulator.
	var simulator: Array = ["main menu", "simulator"]
	var with_mic: Array = ["main menu", "simulator", "heimatlos"]
	return [
		{ "text": "Input language:", "in": simulator, "setting": "input_language", "options": languages },
		{ "text": "Output language:", "in": simulator, "setting": "output_language", "options": languages },
		{ "text": "Send speech right away:", "in": with_mic, "setting": "send_speech" },
		{ "text": "Stop after silence:", "in": with_mic, "setting": "silence", "options": silences },
		{ "text": "Debug: speech", "in": with_mic, "is_debug": true, "setting": "speech_model", "options": speech_models },
		{ "text": "Voice mode:", "in": ["heimatlos"], "setting": "voice_mode" },
		{ "text": "Colors:", "in": ["heimatlos"], "setting": "colors", "options": colors },
		{ "text": "Typewriter:", "in": ["heimatlos"], "setting": "typewriter", "options": Typewriter.NAMES, "tap": typewriter_page.open },
		{ "text": "Debug: Skar attacks", "in": ["story"], "is_debug": true, "tap": skar_picked.emit },
		{ "text": "Main menu", "in": ["simulator", "heimatlos", "story", "other"], "tap": main_menu_picked.emit },
	]


func _ready() -> void:
	button.toggled.connect(_on_toggled)
	dim.gui_input.connect(_on_dim_input)
	typewriter_page.closed.connect(_show_picked)
	for entry: Dictionary in _all_rows():
		var row: Button = _new_row(entry)
		row.pressed.connect(_tap.bind(row))
		rows.add_child(row)
		entries[row] = entry


func _new_row(entry: Dictionary) -> Button:
	var row: Button
	if entry.has("setting"):
		row = ROW.instantiate()
		var arrow: Control = row.get_node("Arrow")
		arrow.visible = entry.has("options")
		arrow.draw.connect((_draw_side_arrow if entry.has("tap") else _draw_arrow).bind(arrow))
		row.get_node("Picked").offset_right = -BESIDE_ARROW if arrow.visible else -TO_THE_EDGE
	else:
		row = Button.new()
		row.theme_type_variation = &"RowButton"
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.text = entry["text"]
	return row


# "where" is "main menu", "simulator" for the rest of the 2D simulator, "heimatlos", "story" for a story in
# Schlangenfalke, or "other".
func show_rows(where: String) -> void:
	for row: Button in entries:
		row.visible = where in entries[row]["in"] and (not entries[row].has("is_debug") or Web.has_debug())


func close() -> void:
	button.button_pressed = false


# "has_bar" is whether the screen has the bar with the title on top.
func layout(wide: bool, has_bar: bool) -> void:
	button.add_theme_font_size_override("font_size", 18 if wide else 16)
	button.size = Vector2(120, 46) if wide else Vector2(108, 44)
	bars.position = Vector2(22 if wide else 18, button.size.y / 2 - 7)
	var edge: float = 24 if wide else 12
	var top: float = 19 if wide else 12 if has_bar else 8
	button.position = Vector2(size.x - edge - button.size.x, top)

	for row: Button in entries:
		row.custom_minimum_size.y = 60 if wide else 54
	var panel_width: float = 350 if wide else size.x - 32
	panel.size = Vector2(panel_width, 0)
	panel.position = Vector2(size.x - (edge if wide else 16.0) - panel_width, 80 if wide else 64)
	_place_picker()
	typewriter_page.layout(wide)


func _on_toggled(open: bool) -> void:
	dim.visible = open
	panel.visible = open
	for bar: ColorRect in bars.get_children():
		bar.color = INK if open else PALE
	_show_picked()
	_close_picker()
	changed.emit()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()


func _tap(row: Button) -> void:
	var entry: Dictionary = entries[row]
	if entry.has("tap"):
		close()
		entry["tap"].call()
	elif entry.has("options"):
		_toggle_picker(row)
	else:
		_pick(row, not Settings.get(entry["setting"]))


func _pick(row: Button, value: Variant) -> void:
	Settings.set(entries[row]["setting"], value)
	Settings.save()
	_show_picked()
	_close_picker()
	changed.emit()


func _show_picked() -> void:
	for row: Button in entries:
		var entry: Dictionary = entries[row]
		if entry.has("setting"):
			var value: Variant = Settings.get(entry["setting"])
			row.get_node("Picked").text = entry["options"][value] if entry.has("options") else "On" if value else "Off"


# The row stays where it is, and the list of what you can pick drops down from it.
func _toggle_picker(row: Button) -> void:
	if picking_for == row:
		_close_picker()
		return
	picking_for = row
	for old: Node in options.get_children():
		old.free()
	var entry: Dictionary = entries[row]
	for value: Variant in entry["options"]:
		var option: Button = Button.new()
		option.theme_type_variation = &"RowButton"
		option.alignment = HORIZONTAL_ALIGNMENT_LEFT
		option.toggle_mode = true
		option.text = entry["options"][value]
		option.set_pressed_no_signal(value == Settings.get(entry["setting"]))
		option.pressed.connect(_pick.bind(row, value))
		options.add_child(option)
	picker.show()
	_place_picker()


func _place_picker() -> void:
	if picking_for == null:
		return
	picker.size = Vector2(panel.size.x, 0)
	var below: float = picking_for.global_position.y - global_position.y + picking_for.size.y
	picker.position = Vector2(panel.position.x, minf(below, size.y - picker.size.y - 8))


func _close_picker() -> void:
	picking_for = null
	picker.hide()


# Small triangles made of blocks, like the rest of the pixel art.

func _draw_arrow(arrow: Control) -> void:
	for row: int in 4:
		arrow.draw_rect(Rect2(row * 2, row * 2, 14 - row * 4, 2), INK)


func _draw_side_arrow(arrow: Control) -> void:
	for column: int in 4:
		arrow.draw_rect(Rect2(4 + column * 2, -3 + column * 2, 2, 14 - column * 4), INK)
