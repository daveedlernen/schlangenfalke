extends Control

@onready var input: LineEdit = $Column/LineEdit
@onready var api: ApiClient = $ApiClient
@onready var presenter: Presenter = $Presenter
@onready var story_dropdown: OptionButton = $Column/TopRow/FilePicker
@onready var start_button: Button = $Column/TopRow/StartButton
@onready var export_button: Button = $Column/TopRow/ExportButton
@onready var reference_panel: PopupPanel = $ReferencePanel
@onready var debug_button: Button = $Column/TopRow/DebugButton
@onready var key_box: LineEdit = $Column/KeyBox

var state := GameState.new()
var system_prompt: String = ""
var ending_prompt: String = ""
var ending_fired: bool = false      # fire-once latch
var awaiting_ending: bool = false   # tells the response handler this reply is the ending
var frame_injection: String = ""

# SIMULATOR mode: type German, get the world state back in English.
const SIMULATOR_ITEM: String = "SIMULATOR"
const SIMULATOR_RANDOM_ITEM: String = "SIMULATOR: RANDOM SCENE"
# Preset scenes: each .txt in this folder is a short seed ("a husband and wife
# in a room") and appears in the dropdown as "SCENE: <file name>". The model
# fleshes the seed out fresh each time, using random_scene_prompt.txt.
const SIM_SCENES_DIR: String = "res://sim_scenes/"
const SIM_SCENE_PREFIX: String = "SCENE: "
# Godot picks one of these at random and hands it to random_scene_prompt.txt,
# because a model asked for "a random scene" keeps picking the same few.
const SIMULATOR_SETTINGS: Array[String] = [
	"a farmhouse kitchen", "a train platform", "a city park", "a small bakery",
	"a beach", "a forest path", "a bedroom", "a busy market square",
	"a school classroom", "a garden", "a mountain hut", "a supermarket",
	"a riverbank", "a doctor's waiting room", "a rooftop", "a bus stop",
	"a library", "a campsite", "a living room", "an office",
	"a zoo", "a café", "a snowy village street", "a barn",
	"a harbour", "a train compartment", "a playground", "a cellar",
]
const SIMULATOR_EMPTY_FRAME: String = "The world is empty. Say something in German."
var simulator_mode: bool = false


func _ready() -> void:
	input.text_submitted.connect(_on_line_edit_text_submitted)
	api.response_ready.connect(_on_response_ready)
	api.request_failed.connect(_on_request_failed)
	input.gui_input.connect(_on_input_gui_input)
	start_button.pressed.connect(_on_start_button_pressed)
	export_button.pressed.connect(_on_export_button_pressed)
	debug_button.pressed.connect(_on_debug_button_pressed)

	key_box.visible = Platform.in_browser
	export_button.visible = not Platform.in_browser
	if Platform.in_browser:
		_set_up_web_paste()
		_set_up_web_fonts()
		_set_up_key_saving()
		key_box.gui_input.connect(_on_key_box_gui_input)
	
	reference_panel.popup()
	
	system_prompt = load_text_file("res://prompts/system_prompt.txt")
	ending_prompt = load_text_file("res://prompts/ending.txt")
	populate_story_list() # Populate the dropdown here	
	input.hide()
	
func start_game(opening_path: String) -> void:
	state.load_gamedata(opening_path) 
	#state.load_room(Rooms.STARTING_ROOM)
	state.init_messages(system_prompt)
	presenter.show_instant(state.current_frame)
	input.show()

func _on_line_edit_text_submitted(submitted_text: String) -> void:
	var utterance: String = submitted_text.strip_edges()
	if utterance.is_empty():
		return

	# The user turn is now just the click — the frame context lives in history.
	if simulator_mode:
		state.add_user("SAY:\n%s" % utterance)
	else:
		state.add_user("CLICK:\n%s" % utterance)

	print("Entered: ", utterance)

	input.editable = false
	presenter.show_instant("Loading...")
	
		# DEBUG: confirm history is growing
	print("=== SENDING ", state.messages.size(), " MESSAGES ===")
	for i in range(state.messages.size()):
		var m = state.messages[i]
		var preview = str(m["content"]).substr(0, 80)
		print("  [", i, "] ", m["role"], ": ", preview)
	
	if frame_injection.is_empty():
		api.send_prompt(state.messages)
	else:
		var injected_system: String = system_prompt + "\n\n---\n\n" + frame_injection
		frame_injection = ""  # consume before sending — one-shot
		api.send_prompt_with(injected_system, state.messages)
		print(injected_system)
func _on_response_ready(frame: String, egg_eaten_this_turn: int, moved_through: String, raw_content: String) -> void:
	if simulator_mode:
		_on_simulator_response(frame, raw_content)
		return

	# If this reply IS the ending, handle it and stop.
	if awaiting_ending:
		awaiting_ending = false
		state.add_assistant(raw_content)
		presenter.show_frame(frame)
		input.editable = false          # game over — lock input for good
		print("ENDING DELIVERED. Game over.")
		return

	# --- normal turn ---
	input.editable = true
	state.current_frame = frame
	state.register_turn(egg_eaten_this_turn)
	state.add_assistant(raw_content)
	input.clear()
	presenter.show_frame(frame, "WHAT NEXT, SLANG? 🐍")

	print("Eggs eaten: ", state.eggs_eaten, " / ", state.total_eggs)




	if moved_through != "":
		var destination: String = state.resolve_exit(moved_through)
		if destination != "":
			change_room(destination)
			return          # room changed; skip the egg-ending check for this turn
		else:
			print("Model reported invalid exit '", moved_through, "' — ignored.")
			

	# --- event check: all eggs eaten -> fire ending once ---
	if state.all_eggs_eaten() and not ending_fired:
		ending_fired = true
		trigger_ending()

func trigger_ending() -> void:
	awaiting_ending = true
	input.editable = false     
	input.hide()
	
	presenter.show_instant("...")                   # brief beat before the ending
	await get_tree().create_timer(2.0).timeout
	presenter.show_frame(state.current_frame, "Slang is full. Slang is happy.\n\n[THE END]")
					 # no more player input
	#state.add_user("Every egg is eaten. Deliver the final frame.")
	#api.send_prompt_with(ending_prompt, state.messages)


func _on_request_failed(message: String) -> void:
	if simulator_mode:
		state.messages.pop_back()   # drop the unanswered SAY so history stays clean
	input.editable = true
	presenter.show_instant(message)

func populate_story_list() -> void:
	var path = "res://frames/"
	var dir = DirAccess.open(path)
	
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		
		# Clear existing items first
		story_dropdown.clear()
		story_dropdown.add_item(SIMULATOR_ITEM)
		story_dropdown.add_item(SIMULATOR_RANDOM_ITEM)
		_add_sim_scene_items()
		
		while file_name != "":
			if !dir.current_is_dir() and file_name.ends_with(".txt"):
				# Add the filename (without .txt) as the label
				story_dropdown.add_item(file_name.replace(".txt", ""))
			file_name = dir.get_next()
	else:
		print("An error occurred when trying to access the path: ", path)

func load_text_file(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		print("Failed to open file: ", path)
		return ""
	var text: String = file.get_as_text()
	file.close()
	return text
func _on_input_gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
		presenter.skip()
		get_viewport().set_input_as_handled()   # stop Tab from moving focus


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skip_text"):
		
		print("SKIP KEY PRESSED")   # DEBUG
		presenter.skip()
func change_room(room_id: String) -> void:
	state.load_room(room_id)   # swaps current_frame + total_eggs + resets eggs_eaten

	# Tell the model (and player) about the new room by adding its opening
	# frame to the conversation as an assistant message, same as the very
	# first frame was seeded.
	state.add_assistant(JSON.stringify({
		"frame": state.current_frame,
		"flags": { "egg_eaten_this_turn": 0, "moved_through": "" }
	}))

	presenter.show_frame(state.current_frame)
	print("Entered room: ", room_id)


func _on_start_button_pressed() -> void:
	# Pull the selected item text (e.g., "cave_0")
	var selected_story = story_dropdown.get_item_text(story_dropdown.selected)
	if selected_story == SIMULATOR_ITEM:
		start_simulator()
		return
	if selected_story == SIMULATOR_RANDOM_ITEM:
		start_simulator(true)
		return
	if selected_story.begins_with(SIM_SCENE_PREFIX):
		var scene_file: String = SIM_SCENES_DIR + selected_story.trim_prefix(SIM_SCENE_PREFIX) + ".txt"
		start_simulator(true, load_text_file(scene_file).strip_edges())
		return
	
	# Reconstruct the path (adding .txt and the directory)
	var full_path = "res://frames/" + selected_story + ".txt"
	start_game(full_path)


func _on_debug_button_pressed() -> void:
	frame_injection = "[DM COMMAND] Skar has started to attack Slang."
	print(frame_injection)

func _on_export_button_pressed_raw() -> void:
	# 1. Format the history array into a single readable string
	var export_text: String = ""
	for message in state.messages.slice(1):
		var role = message["role"].capitalize()
		var content = message["content"]
		export_text += "%s: %s\n\n" % [role, content]
	
	# 2. Define the path
	var path = "res://export/history.txt"
	
	# 3. Write the file
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(export_text)
		file.close()
		print("History exported to: ", path)
	else:
		print("Failed to open file for writing: ", path)
		
		
func _on_export_button_pressed() -> void:
	var export_text: String = ""
	
	for message in state.messages:
		var role = message["role"].capitalize()
		var content = message["content"]
		
		if role == "Assistant":
			var data = JSON.parse_string(content)
			if data is Dictionary:
				var frame_text = data.get("frame", "No frame text found.")
				export_text += "%s\n\n" % frame_text
				
				var flags = data.get("flags", {})
				for flag_name in flags:
					export_text += "flags.%s: %s\n" % [flag_name, flags[flag_name]]
				
				export_text += "Eggs eaten: %d / %d\n" % [state.eggs_eaten, state.total_eggs]
			else:
				export_text += "%s: %s\n\n" % [role, content]
		else:
			export_text += "%s: %s\n\n" % [role, content]
	
	# --- DYNAMIC FILENAME LOGIC ---
	var dt = Time.get_datetime_dict_from_system()
	# %02d ensures a leading zero for single digits (e.g., 07 instead of 7)
	var timestamp = "%04d-%02d-%02d_%02dh%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute]
	var path = "res://export/history_%s.txt" % timestamp
	
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(export_text)
		file.close()
		print("History exported to: ", path)
	else:
		print("Failed to open file for writing: ", path)


# ---------------------------------------------------------------------------
# SIMULATOR
# ---------------------------------------------------------------------------

func start_simulator(random_scene: bool = false, scene_seed: String = "") -> void:
	simulator_mode = true
	api.simulator_mode = true
	system_prompt = load_text_file("res://prompts/simulator_prompt.txt")
	state.current_frame = SIMULATOR_EMPTY_FRAME

	if random_scene:
		# One-shot: ask for a scene using the random-scene prompt in place of
		# the system prompt. The reply comes back through _on_simulator_response
		# and becomes the starting frame; later turns use the normal prompt.
		var setting: String = scene_seed if scene_seed != "" else SIMULATOR_SETTINGS.pick_random()
		var scene_prompt: String = load_text_file("res://prompts/random_scene_prompt.txt").replace("{SETTING}", setting)
		print("Random scene setting: ", setting)
		state.messages = [ { "role": "system", "content": system_prompt } ]
		state.add_user("NEW SCENE")
		input.clear()
		input.show()
		input.editable = false
		presenter.show_instant("Loading...")
		api.send_prompt_with(scene_prompt, state.messages)
		return
	state.messages = [
		{ "role": "system", "content": system_prompt },
		{ "role": "assistant", "content": JSON.stringify({
			"frame": SIMULATOR_EMPTY_FRAME,
			"flags": { "german_ok": true, "correction": "" }
		}) }
	]
	presenter.show_instant(SIMULATOR_EMPTY_FRAME)
	input.editable = true
	input.clear()
	input.show()
	input.grab_focus()


func _on_simulator_response(frame: String, raw_content: String) -> void:
	input.editable = true

	var german_ok: bool = false
	var correction: String = ""
	var data: Variant = JSON.parse_string(raw_content)
	if data is Dictionary:
		var flags: Variant = (data as Dictionary).get("flags", {})
		if flags is Dictionary:
			german_ok = bool((flags as Dictionary).get("german_ok", false))
			correction = str((flags as Dictionary).get("correction", ""))

	if not german_ok:
		# Wrong German: the world does not advance. Drop the attempt from
		# history so it never touches the world state, and leave the text in
		# the box so it can be fixed and resubmitted.
		state.messages.pop_back()
		presenter.show_frame(state.current_frame, "❌ " + correction + "\n\nNochmal!")
		input.grab_focus()
		input.caret_column = input.text.length()
		return

	state.current_frame = frame
	state.add_assistant(raw_content)
	input.clear()
	input.grab_focus()
	presenter.show_frame(frame, "Was noch?")


func _add_sim_scene_items() -> void:
	var dir: DirAccess = DirAccess.open(SIM_SCENES_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if !dir.current_is_dir() and file_name.ends_with(".txt"):
			story_dropdown.add_item(SIM_SCENE_PREFIX + file_name.trim_suffix(".txt"))
		file_name = dir.get_next()


# ---------------------------------------------------------------------------
# BROWSER
# ---------------------------------------------------------------------------

# Has to stay in a variable, or the browser loses the callback.
var _paste_callback: JavaScriptObject

# Godot's web build catches Ctrl+V before the browser can act on it, and LineEdit
# then pastes an old, usually empty, clipboard. This hides Ctrl+V (Cmd+V) from
# Godot, so the browser sends its normal paste event, and puts that text in the box.
func _set_up_web_paste() -> void:
	JavaScriptBridge.eval("""
		window.addEventListener("keydown", (event) => {
			if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === "v") {
				event.stopImmediatePropagation();
			}
		}, true);
	""", true)
	_paste_callback = JavaScriptBridge.create_callback(_on_web_paste)
	JavaScriptBridge.get_interface("window").addEventListener("paste", _paste_callback)


func _on_web_paste(args: Array) -> void:
	var event: JavaScriptObject = args[0]
	event.preventDefault()

	var box: LineEdit = get_viewport().gui_get_focus_owner() as LineEdit
	if box == null or not box.editable:
		return

	if box.has_selection():
		var from: int = box.get_selection_from_column()
		box.delete_text(from, box.get_selection_to_column())
		box.caret_column = from
	box.insert_text_at_caret(str(event.clipboardData.getData("text")).strip_escapes())
	box.text_changed.emit(box.text)   # inserting from code doesn't send this


# On your own machine Godot borrows emoji from the system's fonts. In a browser
# it can't, so they come from the font in fonts/.
func _set_up_web_fonts() -> void:
	ThemeDB.fallback_font.fallbacks = [load("res://fonts/NotoColorEmoji.ttf")]


# The key is kept in the browser's session storage, which lasts through a refresh
# and is erased when the tab is closed.
const SAVED_KEY_NAME: String = "openrouter_key"

func _set_up_key_saving() -> void:
	var saved_key: Variant = JavaScriptBridge.get_interface("sessionStorage").getItem(SAVED_KEY_NAME)
	if saved_key != null:
		key_box.text = str(saved_key)
	key_box.text_changed.connect(_save_key)


func _save_key(key: String) -> void:
	var storage: JavaScriptObject = JavaScriptBridge.get_interface("sessionStorage")
	if key.is_empty():
		storage.removeItem(SAVED_KEY_NAME)
	else:
		storage.setItem(SAVED_KEY_NAME, key)


# A phone only offers Paste on the browser's own text boxes, and the key box is
# drawn by Godot. So tapping it with a finger opens the browser's text dialog.
# Cancel, or OK with nothing in it, leaves the key as it was.
func _on_key_box_gui_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and not event.pressed):
		return

	var answer: Variant = JavaScriptBridge.get_interface("window").prompt("OpenRouter key")
	key_box.release_focus()   # otherwise the phone's keyboard opens afterward
	if answer == null or str(answer).strip_edges().is_empty():
		return
	key_box.text = str(answer).strip_edges()
	key_box.text_changed.emit(key_box.text)
