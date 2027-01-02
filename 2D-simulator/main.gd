extends Control
# Switches between the main menu and the four games. Every game has a folder, and starts
# with a page where you pick something: an opening, a world, a life or a scene. The Menu
# is here because it's on every screen, see menu/settings_menu.gd.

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
@onready var settings_menu: Control = $Area/SettingsMenu

# The screen that's showing.
var current: Control
# Whether it has the bar with the title on top.
var has_bar: bool = false


func _ready() -> void:
	settings_menu.main_menu_picked.connect(show_main_menu)
	settings_menu.skar_picked.connect(func() -> void: (current as Schlangenfalke).let_skar_attack())
	settings_menu.changed.connect(func() -> void:
		Palette.use(Settings.colors)
		_layout())   # people and price tags get their colors when the screen is drawn
	get_window().size_changed.connect(_layout)
	Web.visible_area_changed.connect(_layout)
	Palette.use(Settings.colors)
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
	settings_menu.show_rows("main menu")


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
			page.add_name(scene_name, "", show_debug_scene.bind(scene_name))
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
	settings_menu.close()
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
	settings_menu.show_rows("story" if current is Schlangenfalke else "heimatlos" if look == HEIMATLOS_THEME
			else "simulator" if look == null else "other")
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
	settings_menu.layout(wide, has_bar)
	if current != null:
		current.layout(wide)
