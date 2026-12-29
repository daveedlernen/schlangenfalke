extends AudioStreamPlayer
# Says out loud what the people in a life say. In the text that's everything in „…“. Each
# place knows who's talking there, see speaker() in places/life_scene.gd.
#
# A line takes the model about 2 seconds, so a place can also name lines that come soon, see
# next_lines() there. Nothing is asked for twice, and lines are asked for one at a time:
# OpenRouter refuses a second one with a key that has little credit left.

# A line couldn't be said. The game goes on without it.
signal failed(problem: String)

# Who sounds like what. These are all the voices of the model that speak German. Lerche is the
# only one that's made for it, and the only man is xunanchuan.
# https://www.alibabacloud.com/help/en/model-studio/qwen-audio-tts-voice-list
const WOMEN: Array[String] = [
	"qwen-audio-3.1-tts-flash-lerche_de", "longanhuan_v3.1", "longanlingxin_v3.1", "longanfengyue_v3.1",
]
const MEN: Array[String] = ["xunanchuan_v3.1"]
const MANAGER: String = "xunanchuan_v3.1"
# How they talk. The model gets this with every line.
const STRICT: String = "Speak like a strict, formal boss in a job interview."
const CURIOUS: String = "Speak in a friendly, curious tone."
const GRATEFUL: String = "Speak in a friendly, grateful tone."

# Each line is { "text", "voice", "how" }.
var _to_say: Array[Dictionary] = []
var _to_get_ready: Array[Dictionary] = []
# The recording of each line so far.
var _recorded: Dictionary = {}
var _is_asking: bool = false
var _last_problem: String = ""


func _ready() -> void:
	finished.connect(_go_on)


# The same person always has the same voice. "person" is from roll() in person.gd.
static func speaker(person: Dictionary, how: String) -> Dictionary:
	var voices: Array[String] = { "male": MEN, "female": WOMEN }.get(person.get("gender"), MEN + WOMEN)
	var bone: Array = person.get("bone", [0, 0])
	return { "voice": voices[posmod(bone[0] * 11 + bone[1], voices.size())], "how": how }


# Everything in „…“, for the model. Without a period at the end, it sounds cut off.
static func spoken(text: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for found: RegExMatch in RegEx.create_from_string("„([^“”]*\\p{L}[^“”]*)[“”]").search_all(text):
		var line: String = found.get_string(1).strip_edges()
		result.append(line if line.right(1) in [".", "!", "?", "…"] else line.trim_suffix(",") + ".")
	return result


# After what's still being said.
func say(text: String, who: Dictionary) -> void:
	_to_say.append_array(_lines(spoken(text), who))
	_go_on()


func get_ready(lines: PackedStringArray, who: Dictionary) -> void:
	_to_get_ready = _lines(lines, who)
	_go_on()


func hush() -> void:
	_to_say.clear()
	_to_get_ready.clear()
	stop()


func _lines(texts: PackedStringArray, who: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if Settings.voices and not who.is_empty():
		for text: String in texts:
			result.append({ "text": text, "voice": who["voice"], "how": who["how"] })
	return result


# Says the next line if it's there, and asks for the first one that isn't.
func _go_on() -> void:
	if not playing and not _to_say.is_empty() and _recorded.has(_to_say[0]):
		stream = _recorded[_to_say.pop_front()]
		play()
	if _is_asking:
		return
	var missing: Array[Dictionary] = (_to_say + _to_get_ready).filter(func(line: Dictionary) -> bool:
		return not _recorded.has(line))
	if missing.is_empty():
		return

	var line: Dictionary = missing[0]
	_is_asking = true
	var reply: Dictionary = await Llm.speak(line["text"], "de", line["voice"], line["how"])
	_is_asking = false
	if reply["error"].is_empty():
		_recorded[line] = AudioStreamMP3.load_from_buffer(reply["mp3"])
	else:
		_to_say.clear()
		_to_get_ready.clear()
		if reply["error"] != _last_problem:   # once is enough
			failed.emit(reply["error"])
	_last_problem = reply["error"]
	_go_on()
