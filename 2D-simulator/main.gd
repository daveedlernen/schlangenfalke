extends Control
# Switches between the main menu and the four games. Every game has a folder, and starts
# with a page where you pick something: an opening, a world, a life or a scene. The Menu
# button is here because it's on every screen.
#
# The Menu, its panel and the dimming have a z_index of 14 in main.tscn. The things
# in a scene use 1 to 6, and would be drawn on top of the Menu otherwise. The page with
# the typewriters has 15, because it covers everything.

const MAIN_MENU: PackedScene = preload("res://menu/main_menu.tscn")
const MENU_PAGE: PackedScene = preload("res://menu/menu_page.tscn")

const SCHLANGENFALKE: PackedScene = preload("res://schlangenfalke/schlangenfalke.tscn")
const SCHLANGENFALKE_THEME: Theme = preload("res://schlangenfalke/theme.tres")
const TEXT_SIMULATOR: PackedScene = preload("res://text_simulator/text_simulator.tscn")
const TEXT_SIMULATOR_THEME: Theme = preload("res://text_simulator/theme.tres")
const LIFE_SCREEN: PackedScene = preload("res://heimatlos/life_screen.tscn")
const LEVEL_PAGE: PackedScene = preload("res://heimatlos/level_page.tscn")
const MODE_PAGE: PackedScene = preload("res://heimatlos/mode_page.tscn")
const START_GATE: PackedScene = preload("res://heimatlos/start_gate.tscn")
const LIFE_PAGE: PackedScene = preload("res://heimatlos/life_page.tscn")
const DEBUG: GDScript = preload("res://heimatlos/debug.gd")
const HEIMATLOS_THEME: Theme = preload("res://heimatlos/theme.tres")
const SCENE_SCREEN: PackedScene = preload("res://2d_simulator/scene_screen.tscn")

@onready var area: Control = $Area
@onready var screen: Control = $Area/Screen
@onready var dim: ColorRect = $Area/Dim
@onready var menu_button: Button = $Area/MenuButton
@onready var bars: Control = $Area/MenuButton/Bars
@onready var menu_panel: PanelContainer = $Area/MenuPanel
@onready var input_row: Button = $Area/MenuPanel/Rows/Input
@onready var output_row: Button = $Area/MenuPanel/Rows/Output
@onready var send_speech_row: Button = $Area/MenuPanel/Rows/SendSpeech
@onready var silence_row: Button = $Area/MenuPanel/Rows/Silence
@onready var speech_model_row: Button = $Area/MenuPanel/Rows/SpeechModel
@onready var voice_mode_row: Button = $Area/MenuPanel/Rows/VoiceMode
@onready var colors_row: Button = $Area/MenuPanel/Rows/Colors
@onready var typewriter_row: Button = $Area/MenuPanel/Rows/Typewriter
@onready var debug_row: Button = $Area/MenuPanel/Rows/Debug
@onready var main_menu_row: Button = $Area/MenuPanel/Rows/MainMenu
@onready var picker: PanelContainer = $Area/Picker
@onready var options: VBoxContainer = $Area/Picker/Options
@onready var typewriter_page: Control = $Area/TypewriterPage

# The screen that's showing.
var current: Control
# Whether it has the bar with the title on top.
var has_bar: bool = false
# The row whose list is open, or null.
var picking_for: Button = null


func _ready() -> void:
	menu_button.toggled.connect(_on_menu_toggled)
	dim.gui_input.connect(_on_dim_input)
	input_row.pressed.connect(_toggle_picker.bind(input_row))
	output_row.pressed.connect(_toggle_picker.bind(output_row))
	send_speech_row.pressed.connect(_toggle_send_speech)
	silence_row.pressed.connect(_toggle_picker.bind(silence_row))
	speech_model_row.pressed.connect(_toggle_picker.bind(speech_model_row))
	voice_mode_row.pressed.connect(_toggle_voice_mode)
	colors_row.pressed.connect(_toggle_picker.bind(colors_row))
	typewriter_row.pressed.connect(_open_typewriters)
	typewriter_page.closed.connect(_show_picked)
	debug_row.pressed.connect(_let_skar_attack)
	main_menu_row.pressed.connect(show_main_menu)
	for row: Button in [input_row, output_row, silence_row, speech_model_row, colors_row]:
		row.get_node("Arrow").draw.connect(_draw_arrow.bind(row.get_node("Arrow")))
	typewriter_row.get_node("Arrow").draw.connect(_draw_side_arrow.bind(typewriter_row.get_node("Arrow")))

	get_window().size_changed.connect(_layout)
	Web.visible_area_changed.connect(_layout)
	Palette.use(Settings.colors)
	_show_picked()
	show_main_menu()


func show_main_menu() -> void:
	Run.back_to_your_life()
	var menu: Control = MAIN_MENU.instantiate()
	menu.schlangenfalke_picked.connect(show_openings)
	menu.text_simulator_picked.connect(show_worlds)
	menu.heimatlos_picked.connect(show_lives)
	menu.simulator_picked.connect(show_scenes)
	menu.debug_picked.connect(show_debug_list)
	_show(menu, null, true)
	main_menu_row.hide()


# Schlangenfalke

func show_openings() -> void:
	var page: Control = MENU_PAGE.instantiate()
	page.set_title("Schlangenfalke")
	for opening: String in _files_in(Schlangenfalke.OPENINGS):
		var parts: PackedStringArray = opening.split(" - ")   # like "39a0 - BLUE EGG"
		page.add_name(parts[-1].strip_edges(), parts[0] if parts.size() > 1 else "", show_story.bind(opening))
	_show(page, SCHLANGENFALKE_THEME, true)


func show_story(opening: String) -> void:
	var story: Schlangenfalke = SCHLANGENFALKE.instantiate()
	story.open(opening)
	_show(story, SCHLANGENFALKE_THEME, true)


# The text simulator

func show_worlds() -> void:
	var page: Control = MENU_PAGE.instantiate()
	page.set_title("Text simulator")
	page.add_name("Empty world", "", show_world.bind(""))
	page.add_name("Random scene", "", func() -> void: show_world(TextSimulator.SETTINGS.pick_random()))
	for file: String in _files_in(TextSimulator.SCENES):
		var setting: String = FileAccess.get_file_as_string("%s/%s.txt" % [TextSimulator.SCENES, file]).strip_edges()
		page.add_name(file.left(1).to_upper() + file.substr(1).replace("_", " "), "", show_world.bind(setting))
	_show(page, TEXT_SIMULATOR_THEME, true)


func show_world(setting: String) -> void:
	var world: TextSimulator = TEXT_SIMULATOR.instantiate()
	world.open(setting)
	_show(world, TEXT_SIMULATOR_THEME, true)


# Heimatlos

func show_lives() -> void:
	var page: Control = MENU_PAGE.instantiate()
	page.set_title("Heimatlos")
	if Run.exists():
		page.add_card("Continue day %d" % Run.life["day"], preload("res://heimatlos/images/small_home.png"), show_life)
	page.add_card("New life", preload("res://heimatlos/images/small.png"), show_new_life)
	_show(page, HEIMATLOS_THEME, true)


# Before the first page of a life, you pick whether you know any German, then voice or text, and then
# you say or type "Start Game", or "Spiel starten".
func show_new_life() -> void:
	var page: Control = LEVEL_PAGE.instantiate()
	page.picked.connect(_show_modes)
	_show(page, HEIMATLOS_THEME, false)


func _show_modes(knows_german: bool) -> void:
	var page: Control = MODE_PAGE.instantiate()
	page.picked.connect(func(is_voice: bool) -> void:
		Settings.voice_mode = is_voice
		Settings.save()
		_show_picked()
		_show_start_gate(knows_german))
	_show(page, HEIMATLOS_THEME, false)


func _show_start_gate(knows_german: bool) -> void:
	var gate: Control = START_GATE.instantiate()
	gate.knows_german = knows_german
	gate.passed.connect(func() -> void:
		var page: Control = _show_life_page()
		page.knows_german = knows_german
		page.show_new_life())
	_show(gate, HEIMATLOS_THEME, false)


# Goes on wherever the life is: in one of its places, or in bed, or it's over.
func show_life() -> void:
	if Run.is_over():
		_show_life_page().show_life_over(Run.end_life())
		return
	if Run.life["place"] == "bed":
		_show_life_page().show_day_over()
		return
	var life_screen: Control = LIFE_SCREEN.instantiate()
	life_screen.day_over.connect(show_life)
	_show(life_screen, HEIMATLOS_THEME, false)


func _show_life_page() -> Control:
	var page: Control = LIFE_PAGE.instantiate()
	page.life_goes_on.connect(show_life)
	page.wants_new_life.connect(show_new_life)
	_show(page, HEIMATLOS_THEME, false)
	return page


func show_debug_list() -> void:
	var page: Control = MENU_PAGE.instantiate()
	page.set_title("Debug")
	page.name_columns = 2
	page.add_big_card(DEBUG.FEATURED, DEBUG.picture(DEBUG.FEATURED), show_debug_scene.bind(DEBUG.FEATURED))
	for scene_name: String in DEBUG.SCENES:
		if scene_name != DEBUG.FEATURED:
			page.add_name(scene_name, "", show_debug_scene.bind(scene_name), DEBUG.is_on(scene_name))
	page.add_small_button("Clear tutorials", func() -> void:
		Run.clear_tips()
		page.small_button.text = "Tutorials cleared")
	_show(page, HEIMATLOS_THEME, true)


func show_debug_scene(scene_name: String) -> void:
	var page: String = DEBUG.start(scene_name)
	if page.is_empty():
		show_life()
	else:
		_show_life_page().call(page)


# The 2D simulator

func show_scenes() -> void:
	var page: Control = MENU_PAGE.instantiate()
	page.set_title("2D simulator")
	page.add_card("Scene 1", preload("res://2d_simulator/images/scene_1_small.png"), show_scene.bind("res://2d_simulator/scene_1.tscn"))
	page.add_card("Scene 2", preload("res://2d_simulator/images/scene_2_small.png"), show_scene.bind("res://2d_simulator/scene_2.tscn"))
	page.add_card("Scene 3", preload("res://2d_simulator/images/scene_3_small.png"), show_scene.bind("res://2d_simulator/scene_3.tscn"))
	_show(page, null, true)


func show_scene(file: String) -> void:
	var scene_screen: Control = SCENE_SCREEN.instantiate()
	scene_screen.open(load(file))
	_show(scene_screen, null, false)


# The text files in a folder, without ".txt".
func _files_in(folder: String) -> PackedStringArray:
	var files: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".txt"):
			files.append(file.trim_suffix(".txt"))
	files.sort()
	return files


# "look" is the game's theme. The main menu and the 2D simulator don't have one, because
# they look like the project's own theme. "bar" is whether the screen has the bar with the
# title on top.
func _show(new_screen: Control, look: Theme, bar: bool) -> void:
	menu_button.button_pressed = false
	if current != null:
		# Out right away, so a scene cancels its request before the main menu makes one.
		screen.remove_child(current)
		current.queue_free()
	current = new_screen
	has_bar = bar
	# Before the screen is added, so it's drawn in the right colors from the start.
	area.theme = look
	RenderingServer.set_default_clear_color(area.get_theme_color("background", "Screen"))
	screen.add_child(current)

	# What the game has in the Menu. The languages are only for the 2D simulator.
	input_row.visible = look == null
	output_row.visible = look == null
	send_speech_row.visible = look == null or look == HEIMATLOS_THEME
	silence_row.visible = send_speech_row.visible
	speech_model_row.visible = send_speech_row.visible and Web.has_debug()
	voice_mode_row.visible = look == HEIMATLOS_THEME
	colors_row.visible = look == HEIMATLOS_THEME
	typewriter_row.visible = look == HEIMATLOS_THEME
	debug_row.visible = current is Schlangenfalke and Web.has_debug()
	main_menu_row.show()
	_layout()


# Wide is the desktop layout, with the text next to the picture. Otherwise it's
# the phone layout, with the text under the picture.
func _layout() -> void:
	var window: Window = get_window()
	if Web.in_browser:
		window.content_scale_factor = DisplayServer.screen_get_scale()
	var visible_area: Rect2 = Web.visible_area(Vector2(window.size) / window.content_scale_factor)
	area.position = visible_area.position
	area.size = visible_area.size
	var wide: bool = area.size.x >= 700 and area.size.x > area.size.y

	menu_button.add_theme_font_size_override("font_size", 18 if wide else 16)
	menu_button.size = Vector2(120, 46) if wide else Vector2(108, 44)
	bars.position = Vector2(22 if wide else 18, menu_button.size.y / 2 - 7)
	var edge: float = 24 if wide else 12
	var top: float = 19 if wide else 12 if has_bar else 8
	menu_button.position = Vector2(area.size.x - edge - menu_button.size.x, top)

	for row: Button in menu_panel.get_node("Rows").get_children():
		row.custom_minimum_size.y = 60 if wide else 54
	var panel_width: float = 350 if wide else area.size.x - 32
	menu_panel.size = Vector2(panel_width, 0)
	menu_panel.position = Vector2(area.size.x - (edge if wide else 16.0) - panel_width, 80 if wide else 64)
	_place_picker()

	if current != null:
		current.layout(wide)
	typewriter_page.layout(wide)


func _on_menu_toggled(open: bool) -> void:
	dim.visible = open
	menu_panel.visible = open
	for bar: ColorRect in bars.get_children():
		bar.color = Color("0c0c12") if open else Color("eceef2")
	_close_picker()
	_layout()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		menu_button.button_pressed = false


func _open_typewriters() -> void:
	menu_button.button_pressed = false
	typewriter_page.open()


func _let_skar_attack() -> void:
	menu_button.button_pressed = false
	(current as Schlangenfalke).let_skar_attack()


# The box stays where it is, and the list of what you can pick drops down from it.
func _toggle_picker(row: Button) -> void:
	if picking_for == row:
		_close_picker()
		return
	picking_for = row
	for old: Node in options.get_children():
		old.free()
	var names: Dictionary = {}
	if row == colors_row:
		for version: String in Palette.ALL:
			names[version] = Palette.ALL[version]["name"]
	elif row == silence_row:
		for seconds: int in Settings.SILENCES:
			names[str(seconds)] = _seconds(seconds)
	elif row == speech_model_row:
		for model: String in Settings.SPEECH_MODELS:
			names[model] = Settings.SPEECH_MODELS[model]["name"]
	else:
		for language: String in Settings.LANGUAGES:
			names[language] = Settings.LANGUAGES[language]["own"]
	for option: String in names:
		var button: Button = Button.new()
		button.theme_type_variation = &"RowButton"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.text = names[option]
		button.set_pressed_no_signal(option == _picked_for(row))
		button.pressed.connect(_pick.bind(option))
		options.add_child(button)
	picker.show()
	_place_picker()


func _place_picker() -> void:
	if picking_for == null:
		return
	picker.size = Vector2(menu_panel.size.x, 0)
	var below: float = picking_for.global_position.y - area.global_position.y + picking_for.size.y
	picker.position = Vector2(menu_panel.position.x, minf(below, area.size.y - picker.size.y - 8))


func _close_picker() -> void:
	picking_for = null
	picker.hide()


func _picked_for(row: Button) -> String:
	if row == colors_row:
		return Settings.colors
	if row == silence_row:
		return str(Settings.silence)
	if row == speech_model_row:
		return Settings.speech_model
	return Settings.input_language if row == input_row else Settings.output_language


func _pick(option: String) -> void:
	if picking_for == colors_row:
		Settings.colors = option
		Palette.use(option)
	elif picking_for == silence_row:
		Settings.silence = option.to_int()
	elif picking_for == speech_model_row:
		Settings.speech_model = option
	elif picking_for == input_row:
		Settings.input_language = option
	else:
		Settings.output_language = option
	Settings.save()
	_show_picked()
	_close_picker()
	_layout()   # people and price tags get their colors when the screen is drawn


func _toggle_send_speech() -> void:
	Settings.send_speech = not Settings.send_speech
	Settings.save()
	_show_picked()
	_close_picker()


func _toggle_voice_mode() -> void:
	Settings.voice_mode = not Settings.voice_mode
	Settings.save()
	_show_picked()
	_close_picker()
	_layout()


func _show_picked() -> void:
	input_row.get_node("Picked").text = Settings.LANGUAGES[Settings.input_language]["own"]
	output_row.get_node("Picked").text = Settings.LANGUAGES[Settings.output_language]["own"]
	send_speech_row.get_node("Picked").text = "On" if Settings.send_speech else "Off"
	silence_row.get_node("Picked").text = _seconds(Settings.silence)
	speech_model_row.get_node("Picked").text = Settings.SPEECH_MODELS[Settings.speech_model]["name"]
	voice_mode_row.get_node("Picked").text = "On" if Settings.voice_mode else "Off"
	colors_row.get_node("Picked").text = Palette.ALL[Settings.colors]["name"]
	typewriter_row.get_node("Picked").text = Typewriter.NAMES[Settings.typewriter]


func _seconds(seconds: int) -> String:
	return "1 second" if seconds == 1 else "%d seconds" % seconds


# Small triangles made of blocks, like the rest of the pixel art.

func _draw_arrow(arrow: Control) -> void:
	for row: int in 4:
		arrow.draw_rect(Rect2(row * 2, row * 2, 14 - row * 4, 2), Color("0c0c12"))


func _draw_side_arrow(arrow: Control) -> void:
	for column: int in 4:
		arrow.draw_rect(Rect2(4 + column * 2, -3 + column * 2, 2, 14 - column * 4), Color("0c0c12"))
