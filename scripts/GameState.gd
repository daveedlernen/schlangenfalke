class_name GameState
extends RefCounted

var current_room: String = Rooms.STARTING_ROOM
var current_frame: String = ""      # now LOADED, not hardcoded
var total_eggs: int = 0             # now comes FROM the room definition
var eggs_eaten: int = 0
var messages: Array = []

# Load a room's data into state. Call at startup and on room change.
func load_gamedata(opening_path: String) -> void:
	#current_room = room_id
	#var def: Dictionary = Rooms.DEFINITIONS[room_id]
	current_frame = _read_file(opening_path)
	total_eggs = 1 # TODO: hardcoded
	eggs_eaten = 0                   # reset egg count per room

func init_messages(system_prompt: String) -> void:
	messages = [
		{ "role": "system", "content": system_prompt },
		{ "role": "assistant", "content": JSON.stringify({
			"frame": current_frame,
			"flags": { "egg_eaten_this_turn": 0 }
		}) }
	]

func add_user(text: String) -> void:
	messages.append({ "role": "user", "content": text })

func add_assistant(content_json: String) -> void:
	messages.append({ "role": "assistant", "content": content_json })

func register_turn(egg_eaten_this_turn: int) -> void:
	if egg_eaten_this_turn == 1:
		eggs_eaten = min(eggs_eaten + 1, total_eggs)

func all_eggs_eaten() -> bool:
	return eggs_eaten >= total_eggs

func _read_file(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Room file not found: " + path)
		return ""
	var text: String = file.get_as_text()
	file.close()
	return text
# Returns the destination room id for an exit name, or "" if invalid.

func resolve_exit(exit_name: String) -> String:
	var def: Dictionary = Rooms.DEFINITIONS[current_room]
	var exits: Dictionary = def.get("exits", {})
	return exits.get(exit_name, "")
