extends Control

# Returns info about the key it's called with. It doesn't call a model.
const KEY_INFO_URL: String = "https://openrouter.ai/api/v1/key"

# Talking takes two requests: one turns the recording into text, one answers it.
const TRANSCRIBE_URL: String = "https://openrouter.ai/api/v1/audio/transcriptions"
const TRANSCRIBE_MODEL: String = "openai/whisper-large-v3-turbo"
const CHAT_URL: String = "https://openrouter.ai/api/v1/chat/completions"
const CHAT_MODEL: String = "google/gemma-4-26b-a4b-it"
const CHAT_PROMPT: String = """You are having a spoken conversation. The user's message is what a speech-to-text model heard them say.
Answer in one or two short sentences, in the language they spoke. Use plain text, without formatting or emoji."""

# Records the mic in the browser. Every browser records in its own format, so
# this turns the recording into a 16 kHz mono WAV, which speech-to-text models take.
# "report" gets "listening", then "recorded" with the WAV in base64, or "failed"
# with the name of the browser's error.
const MIC_SCRIPT: String = """
	window.helloMic = {
		recorder: null,

		async start(report) {
			try {
				const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
				const chunks = [];
				const recorder = new MediaRecorder(stream);
				recorder.ondataavailable = (event) => chunks.push(event.data);
				recorder.onstop = async () => {
					stream.getTracks().forEach((track) => track.stop());
					try {
						report("recorded", await this.toWav(new Blob(chunks)));
					} catch (error) {
						report("failed", error.name);
					}
				};
				recorder.start();
				this.recorder = recorder;
				report("listening", "");
			} catch (error) {
				report("failed", error.name);
			}
		},

		stop() {
			// It has already stopped if the browser took the mic away.
			if (this.recorder.state !== "inactive") {
				this.recorder.stop();
			}
		},

		async toWav(blob) {
			const rate = 16000;
			// Decoding also converts the audio to this context's sample rate.
			const context = new OfflineAudioContext(1, 1, rate);
			const audio = await context.decodeAudioData(await blob.arrayBuffer());
			const samples = new Float32Array(audio.length);
			for (let channel = 0; channel < audio.numberOfChannels; channel++) {
				audio.getChannelData(channel).forEach((sample, i) => {
					samples[i] += sample / audio.numberOfChannels;
				});
			}

			const size = samples.length * 2;
			const view = new DataView(new ArrayBuffer(44 + size));
			const text = (at, value) => [...value].forEach((c, i) => view.setUint8(at + i, c.charCodeAt(0)));
			text(0, "RIFF");
			view.setUint32(4, 36 + size, true);
			text(8, "WAVEfmt ");
			view.setUint32(16, 16, true);
			view.setUint16(20, 1, true);          // PCM
			view.setUint16(22, 1, true);          // mono
			view.setUint32(24, rate, true);
			view.setUint32(28, rate * 2, true);   // bytes per second
			view.setUint16(32, 2, true);          // bytes per sample
			view.setUint16(34, 16, true);         // bits per sample
			text(36, "data");
			view.setUint32(40, size, true);
			samples.forEach((sample, i) => {
				view.setInt16(44 + i * 2, Math.max(-1, Math.min(1, sample)) * 32767, true);
			});

			return new Promise((resolve, reject) => {
				const reader = new FileReader();
				reader.onload = () => resolve(reader.result.split(",")[1]);
				reader.onerror = () => reject(reader.error);
				reader.readAsDataURL(new Blob([view]));
			});
		},
	};
"""

@onready var key_box: LineEdit = $Scroll/Center/Column/KeyBox
@onready var test_button: Button = $Scroll/Center/Column/TestButton
@onready var deutsch_button: CheckBox = $Scroll/Center/Column/Languages/Deutsch
@onready var talk_button: Button = $Scroll/Center/Column/TalkButton
@onready var result_label: Label = $Scroll/Center/Column/Result
@onready var said_label: Label = $Scroll/Center/Column/Said
@onready var reply_label: Label = $Scroll/Center/Column/Reply
@onready var http: HTTPRequest = $HTTPRequest

var _listening: bool = false

# Have to stay in variables, or the browser loses the callbacks.
var _paste_callback: JavaScriptObject
var _mic_callback: JavaScriptObject


func _ready() -> void:
	test_button.pressed.connect(_test_key)
	talk_button.pressed.connect(_on_talk_pressed)
	if OS.has_feature("web"):
		_set_up_web_paste()
		key_box.gui_input.connect(_on_key_box_input)
		JavaScriptBridge.eval(MIC_SCRIPT, true)
		_mic_callback = JavaScriptBridge.create_callback(_on_mic_report)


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


# A phone can't type or paste in the box, because it's drawn by Godot. Tapping it
# there opens the browser's own dialog instead.
func _on_key_box_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and not event.pressed):
		return
	var answer: Variant = JavaScriptBridge.get_interface("window").prompt("OpenRouter key")
	if answer != null:
		key_box.text = str(answer).strip_edges()


func _test_key() -> void:
	if not _has_key():
		return
	_set_busy(true)
	result_label.text = "Testing..."
	var reply: Dictionary = await _request(KEY_INFO_URL)
	_set_busy(false)
	result_label.text = "Key works" if reply["error"].is_empty() else reply["error"]


func _on_talk_pressed() -> void:
	if _listening:
		talk_button.disabled = true
		JavaScriptBridge.get_interface("helloMic").stop()
		return

	if not _has_key():
		return
	if not OS.has_feature("web"):
		result_label.text = "Talking only works in a browser."
		return
	_set_busy(true)
	said_label.text = ""
	reply_label.text = ""
	result_label.text = "Waiting for the mic..."
	JavaScriptBridge.get_interface("helloMic").start(_mic_callback)


func _on_mic_report(args: Array) -> void:
	_listening = args[0] == "listening"
	talk_button.text = "Stop" if _listening else "Talk"
	match args[0]:
		"listening":
			talk_button.disabled = false
			result_label.text = "Listening..."
		"recorded":
			talk_button.disabled = true
			await _answer(args[1])
			_set_busy(false)
		"failed":
			_set_busy(false)
			result_label.text = _mic_problem(args[1])


func _mic_problem(error_name: String) -> String:
	match error_name:
		"NotAllowedError":
			return "The browser didn't allow the mic."
		"NotFoundError":
			return "No mic found."
		"EncodingError":
			return "Nothing was recorded."
	return "The mic didn't work (%s)." % error_name


# Shows what the recording says, and then the reply to it.
func _answer(wav_base64: String) -> void:
	result_label.text = "Transcribing..."
	var heard: Dictionary = await _request(TRANSCRIBE_URL, {
		"model": TRANSCRIBE_MODEL,
		# Without this it guesses, and it can take a short German sentence for English.
		"language": "de" if deutsch_button.button_pressed else "en",
		"input_audio": { "data": wav_base64, "format": "wav" },
	})
	if not heard["error"].is_empty():
		result_label.text = heard["error"]
		return
	# The model sometimes leaves two spaces between sentences.
	var said: String = str(heard["body"].get("text", "")).replace("  ", " ").strip_edges()
	if said.is_empty():
		result_label.text = "Didn't hear any words."
		return
	said_label.text = "You said: " + said

	result_label.text = "Thinking..."
	var answer: Dictionary = await _request(CHAT_URL, {
		"model": CHAT_MODEL,
		"messages": [
			{ "role": "system", "content": CHAT_PROMPT },
			{ "role": "user", "content": said },
		],
	})
	if not answer["error"].is_empty():
		result_label.text = answer["error"]
		return
	result_label.text = ""
	reply_label.text = "Reply: " + _chat_text(answer["body"])


func _chat_text(body: Dictionary) -> String:
	var choices: Variant = body.get("choices")
	if choices is Array and not choices.is_empty():
		var content: Variant = choices[0].get("message", {}).get("content")
		if content is String:
			return content.strip_edges()
	return "(empty)"


func _has_key() -> bool:
	if key_box.text.strip_edges().is_empty():
		result_label.text = "No key entered."
		return false
	return true


func _set_busy(busy: bool) -> void:
	test_button.disabled = busy
	talk_button.disabled = busy


# Sends "data" as JSON, or only asks when there's none. Returns { "error", "body" }.
func _request(url: String, data: Dictionary = {}) -> Dictionary:
	var headers: PackedStringArray = ["Authorization: Bearer " + key_box.text.strip_edges()]
	var method: HTTPClient.Method = HTTPClient.METHOD_GET
	var body: String = ""
	if not data.is_empty():
		headers.append("Content-Type: application/json")
		method = HTTPClient.METHOD_POST
		body = JSON.stringify(data)
	var err: Error = http.request(url, headers, method, body)
	if err != OK:
		return { "error": "Request didn't start: %s" % error_string(err) }

	var reply: Array = await http.request_completed
	var result: int = reply[0]
	var code: int = reply[1]
	var text: String = (reply[3] as PackedByteArray).get_string_from_utf8()
	# In a browser, this is also what happens when OpenRouter refuses requests from web pages.
	if result != HTTPRequest.RESULT_SUCCESS:
		return { "error": "Couldn't reach OpenRouter (HTTPRequest result %d)." % result }

	var parsed: Variant = JSON.parse_string(text)
	if code != 200:
		return { "error": "Error %d: %s" % [code, _error_message(parsed, text)] }
	if not parsed is Dictionary:
		return { "error": "OpenRouter sent back something unusable." }
	return { "error": "", "body": parsed }


func _error_message(parsed: Variant, text: String) -> String:
	if parsed is Dictionary and parsed.get("error") is Dictionary:
		return str(parsed["error"].get("message", text))
	return text
