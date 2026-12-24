extends Control

# Returns info about the key it's called with. It doesn't call a model.
const KEY_INFO_URL: String = "https://openrouter.ai/api/v1/key"

@onready var key_box: LineEdit = $Center/Column/KeyBox
@onready var test_button: Button = $Center/Column/TestButton
@onready var result_label: Label = $Center/Column/Result
@onready var http: HTTPRequest = $HTTPRequest

# Has to stay in a variable, or the browser loses the callback.
var _paste_callback: JavaScriptObject


func _ready() -> void:
	test_button.pressed.connect(_test_key)
	http.request_completed.connect(_on_request_completed)
	if OS.has_feature("web"):
		_set_up_web_paste()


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
	key_box.text = str(event.clipboardData.getData("text")).strip_edges()
	key_box.caret_column = key_box.text.length()


func _test_key() -> void:
	var key: String = key_box.text.strip_edges()
	if key.is_empty():
		result_label.text = "No key entered."
		return

	test_button.disabled = true
	result_label.text = "Testing..."
	var err: Error = http.request(KEY_INFO_URL, ["Authorization: Bearer " + key])
	if err != OK:
		test_button.disabled = false
		result_label.text = "Request didn't start: %s" % error_string(err)


func _on_request_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray
) -> void:
	test_button.disabled = false

	# In a browser, this is also what happens when OpenRouter refuses requests from web pages.
	if result != HTTPRequest.RESULT_SUCCESS:
		result_label.text = "Couldn't reach OpenRouter (HTTPRequest result %d)." % result
		return

	if response_code == 200:
		result_label.text = "Key works"
		return

	result_label.text = "Error %d: %s" % [response_code, _error_message(body)]


func _error_message(body: PackedByteArray) -> String:
	var text: String = body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary and parsed.get("error") is Dictionary:
		return str(parsed["error"].get("message", text))
	return text
