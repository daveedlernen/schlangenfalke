class_name ApiClient
extends Node

signal response_ready(frame: String, egg_eaten_this_turn: int, moved_through: String, raw_content: String)
signal request_failed(message: String)

const API_URL: String = "https://openrouter.ai/api/v1/chat/completions"
const MODEL: String = "google/gemma-4-26b-a4b-it"
#const MODEL: String = "thedrummer/cydonia-24b-v4.1"


@onready var http: HTTPRequest = $HTTPRequest
@onready var key_box: LineEdit = $"../Column/KeyBox"

# SIMULATOR: when true, send the simulator schema and skip the egg checks.
var simulator_mode: bool = false
# The game runs at 0 for consistency. The simulator needs variety: random
# scenes, invented details, less repetition. Lower this if corrections get sloppy.
const SIMULATOR_TEMPERATURE: float = 0.9

const GAME_SCHEMA: Dictionary = {
	"name": "scene_frame",
	"strict": true,
	"schema": {
		"type": "object",
		"properties": {
			"frame": { "type": "string" },
			"flags": {
				"type": "object",
				"properties": {
					"egg_eaten_this_turn": { "type": "integer", "enum": [0, 1] },
					"moved_through": { "type": "string" }
				},
				"required": ["egg_eaten_this_turn"],
				"additionalProperties": false
			}
		},
		"required": ["frame", "flags"],
		"additionalProperties": false
	}
}

const SIMULATOR_SCHEMA: Dictionary = {
	"name": "sim_frame",
	"strict": true,
	"schema": {
		"type": "object",
		"properties": {
			"frame": { "type": "string" },
			"flags": {
				"type": "object",
				"properties": {
					"german_ok": { "type": "boolean" },
					"correction": { "type": "string" }
				},
				"required": ["german_ok", "correction"],
				"additionalProperties": false
			}
		},
		"required": ["frame", "flags"],
		"additionalProperties": false
	}
}

func _ready() -> void:
	http.request_completed.connect(_on_request_completed)
	if Platform.in_browser:
		# The browser unzips replies itself, and Godot fails when it tries again.
		http.accept_gzip = false

func get_api_key() -> String:
	if Platform.in_browser:
		return key_box.text.strip_edges()

	var config: ConfigFile = ConfigFile.new()
	var err: Error = config.load("res://keys/opkey.cfg")
	if err != OK:
		print("Could not load res://keys/opkey.cfg")
		return ""
	return str(config.get_value("auth", "api_key", ""))

func send_prompt(messages: Array) -> void:
	var api_key: String = get_api_key()
	if api_key.is_empty():
		request_failed.emit("Missing API key.")
		return

	var headers: PackedStringArray = PackedStringArray([
		"Content-Type: application/json",
		"Authorization: Bearer %s" % api_key
	])

	var payload: Dictionary = {
		"model": MODEL,
		"temperature": SIMULATOR_TEMPERATURE if simulator_mode else 0,
		"provider": { "require_parameters": true },
		"response_format": {
			"type": "json_schema",
			"json_schema": SIMULATOR_SCHEMA if simulator_mode else GAME_SCHEMA
		},
		"messages": messages
	}


	var body: String = JSON.stringify(payload)
	var err: Error = http.request(API_URL, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		request_failed.emit("Request failed to start.")

func send_prompt_with(system_override: String, messages: Array) -> void:
	# Copy history, replace the system message (index 0) with the override.
	var msgs: Array = messages.duplicate(true)
	if msgs.size() > 0 and msgs[0].get("role", "") == "system":
		msgs[0] = { "role": "system", "content": system_override }
	else:
		msgs.insert(0, { "role": "system", "content": system_override })
	send_prompt(msgs)
func _on_request_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray
) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		request_failed.emit("Network error.")
		return

	var body_text: String = body.get_string_from_utf8()
	print("Raw response: ", body_text)

	if response_code != 200:
		request_failed.emit("HTTP error %d\n%s" % [response_code, body_text])
		return

	var parsed_response: Variant = JSON.parse_string(body_text)
	if typeof(parsed_response) != TYPE_DICTIONARY:
		request_failed.emit("Invalid top-level JSON response.")
		return

	var response_dict: Dictionary = parsed_response as Dictionary

	var choices_value: Variant = response_dict.get("choices", [])
	if typeof(choices_value) != TYPE_ARRAY:
		request_failed.emit("Missing choices.")
		return

	var choices: Array = choices_value as Array
	if choices.is_empty():
		request_failed.emit("No choices returned.")
		return

	var first_choice_value: Variant = choices[0]
	if typeof(first_choice_value) != TYPE_DICTIONARY:
		request_failed.emit("Invalid choice format.")
		return

	var first_choice: Dictionary = first_choice_value as Dictionary

	var choice_error_value: Variant = first_choice.get("error", null)
	if typeof(choice_error_value) == TYPE_DICTIONARY:
		print("Choice error: ", choice_error_value)
		request_failed.emit("Upstream provider failed. Try again.")
		return

	var finish_reason_value: Variant = first_choice.get("finish_reason", "")
	if typeof(finish_reason_value) == TYPE_STRING and String(finish_reason_value) != "stop":
		print("Bad finish_reason: ", finish_reason_value)
		request_failed.emit("Incomplete response. Try again.")
		return

	var content_json_text: String = extract_message_content(response_dict)
	if content_json_text.is_empty():
		request_failed.emit("No message content returned.")
		return

	var parsed_content: Variant = JSON.parse_string(content_json_text)
	if typeof(parsed_content) != TYPE_DICTIONARY:
		print("Content text: ", content_json_text)
		request_failed.emit("Model returned non-JSON content.")
		return

	var content_dict: Dictionary = parsed_content as Dictionary

	var frame_value: Variant = content_dict.get("frame", "")
	var flags_value: Variant = content_dict.get("flags", {})

	if typeof(frame_value) != TYPE_STRING:
		request_failed.emit("Missing or invalid frame.")
		return

	if typeof(flags_value) != TYPE_DICTIONARY:
		request_failed.emit("Missing or invalid flags.")
		return

	var flags: Dictionary = flags_value as Dictionary

	# SIMULATOR: no egg/exit flags. main.gd reads german_ok/correction from raw_content.
	if simulator_mode:
		response_ready.emit(frame_value as String, 0, "", content_json_text)
		return

	var egg_eaten_value: Variant = flags.get("egg_eaten_this_turn", null)

	if typeof(egg_eaten_value) != TYPE_INT and typeof(egg_eaten_value) != TYPE_FLOAT:
		request_failed.emit("Missing or invalid flags.egg_eaten_this_turn.")
		return

	var frame: String = frame_value as String
	var egg_eaten_this_turn: int = int(egg_eaten_value)

	print("frame: ", frame)
	print("flags.egg_eaten_this_turn: ", egg_eaten_this_turn)

	var moved_value: Variant = flags.get("moved_through", "")
	var moved_through: String = ""
	if typeof(moved_value) == TYPE_STRING:
		moved_through = moved_value as String


	response_ready.emit(frame, egg_eaten_this_turn, moved_through, content_json_text)


func extract_message_content(response_dict: Dictionary) -> String:
	var choices_value: Variant = response_dict.get("choices", [])
	if typeof(choices_value) != TYPE_ARRAY:
		return ""

	var choices: Array = choices_value as Array
	if choices.is_empty():
		return ""

	var first_choice_value: Variant = choices[0]
	if typeof(first_choice_value) != TYPE_DICTIONARY:
		return ""

	var first_choice: Dictionary = first_choice_value as Dictionary
	var message_value: Variant = first_choice.get("message", {})
	if typeof(message_value) != TYPE_DICTIONARY:
		return ""

	var message: Dictionary = message_value as Dictionary
	var content_value: Variant = message.get("content", "")

	if typeof(content_value) == TYPE_STRING:
		return content_value as String

	if typeof(content_value) == TYPE_ARRAY:
		var parts: Array = content_value as Array
		var combined: String = ""
		for part_value: Variant in parts:
			if typeof(part_value) != TYPE_DICTIONARY:
				continue
			var part: Dictionary = part_value as Dictionary
			var text_value: Variant = part.get("text", "")
			if typeof(text_value) == TYPE_STRING:
				combined += text_value as String
		return combined

	return ""
