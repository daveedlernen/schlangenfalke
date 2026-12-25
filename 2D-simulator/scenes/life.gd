class_name LifeScene
extends BaseScene
# What home, work, the cafeteria, the store and the interview share. In scenes 1 to 3
# whatever you say becomes true. Here you're in the scene yourself, and a sentence is
# something you do.
#
# So instead of rules about things, a place has deeds. Each one is something you can do
# there:
#   node, to    what the LLM picks for it, like "apple" and "eaten"
#   means       what it is in plain words, for the LLM
#   do          what happens. It returns "" when you did it, and otherwise why not
# Run knows everything that's true about the life, so a place keeps nothing itself.

# The parts of a room that are always on the screen. The same for every place.
const WIDE: Rect2 = Rect2(-15, 2, 108, 78)
const TALL: Rect2 = Rect2(0, 0, 78, 80)

const SCENES: Dictionary = {
	"home": "res://scenes/home.tscn",
	"work": "res://scenes/work.tscn",
	"cafeteria": "res://scenes/cafeteria.tscn",
	"store": "res://scenes/store.tscn",
	"interview": "res://scenes/interview.tscn",
}
const GOING: Dictionary = {
	"home": "goes home",
	"work": "goes to work or starts the shift",
	"cafeteria": "goes to the cafeteria or goes to eat lunch",
	"store": "goes to the store, the supermarket or shopping",
	"interview": "goes to the job interview",
	"bed": "goes to bed or to sleep",
}
# What the LLM picks for food that isn't there, so it doesn't pick something else instead.
const OTHER_FOOD: String = "other_food"

# What you did with this sentence, for the text.
var _news: Array[String] = []
# Going somewhere and starting overtime don't take any time.
var _is_free: bool = false


func _init() -> void:
	view_wide = WIDE
	view_tall = TALL
	check_prompt = "life_check"
	text_prompt = "life_text"
	tells_questions = false   # "Kann ich eine Suppe haben?" gets you a soup


# A place replaces these.

func deeds() -> Array[Dictionary]:
	return []


# What you read when you get there, and when you continue a saved life there.
func opening() -> String:
	return ""


# The text for what you just did, when it doesn't take an LLM to write it. Otherwise "".
func line(_result: Dictionary, _had_mistake: bool) -> String:
	return ""


# What you read after that, like the next customer coming in.
func what_is_next() -> String:
	return ""


# The labels in the picture, like [{ "text": "Apfel €2", "at": Vector2(18, 29) }].
func tags() -> Array[Dictionary]:
	return []


# What's on your phone, as a title and a line under it. [] when there's nothing.
func note() -> PackedStringArray:
	return []


func draw() -> void:
	pass


# The languages of a life don't change: you type German and read English.

func input_language() -> String:
	return "de"


func output_language() -> String:
	return "en"


func choices() -> Dictionary:
	var result: Dictionary = {}
	for deed: Dictionary in deeds():
		if not result.has(deed["node"]):
			result[deed["node"]] = []
		result[deed["node"]].append(deed["to"])
	return result


func choice_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for deed: Dictionary in deeds():
		lines.append("- %s, %s: %s" % [deed["node"], deed["to"], deed["means"]])
	return lines


# Goes through the deeds in order. It stops at the first one that isn't possible, and
# when you've gone somewhere else.
func apply(changes: Array) -> Dictionary:
	_news = []
	_is_free = false
	var refused: String = ""
	var place: String = Run.life["place"]
	for change: Dictionary in changes:
		var deed: Dictionary = _find_deed(change)
		if deed.is_empty():
			continue
		refused = deed["do"].call()
		if not refused.is_empty() or Run.life["place"] != place:
			break
	_draw_now()
	return { "happened": _news.duplicate(), "revealed": [], "refused": refused }


# The turn is over. Every sentence takes time, unless it only took you somewhere.
func finish_turn() -> void:
	if not _is_free:
		Run.use_sentence()
	_is_free = false
	Run.save()
	_draw_now()


func _find_deed(change: Dictionary) -> Dictionary:
	for deed: Dictionary in deeds():
		if deed["node"] == change.get("node") and deed["to"] == change.get("to"):
			return deed
	return {}


func _deed(node: String, to: String, means: String, do: Callable) -> Dictionary:
	return { "node": node, "to": to, "means": means, "do": do }


func _going_to(places: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for place: String in places:
		result.append(_deed("player", "goes_" + place, "the player " + GOING[place], _go.bind(place)))
	return result


func _go(place: String) -> String:
	var why_not: String = Run.why_not_go(place)
	if why_not.is_empty():
		Run.go(place)
		_is_free = true
	return why_not


func _tell(what: String) -> void:
	_news.append(what)


# What's true right now, for the LLM. A place adds what's there.
func describe() -> PackedStringArray:
	var life: Dictionary = Run.life
	var gender: String = "non-binary" if life["gender"] == "nonbinary" else life["gender"]
	return PackedStringArray([
		"It's %s in the %s on day %d of the player's new life." % [Run.clock(), Run.BLOCKS[life["block"]], life["day"]],
		"The player is %s and %s, has €%d and works as a %s." % [gender, _how_hungry(), life["money"], life["job"]],
	])


func _how_hungry() -> String:
	if Run.life["hunger"] > Run.HUNGRY:
		return "very hungry"
	return "a little hungry" if Run.life["hunger"] > 2 else "full"


# The food in this place, for the LLM: "canned soup (die Suppe)".
func _in_both(item: String) -> String:
	return "%s (%s %s)" % [Food.english(item), Food.ALL[item]["article"], Food.ALL[item]["noun"]]


# Puts a picture of the food into the parent, standing on this point.
func _stand(parent: Node2D, picture: Texture2D, at: Vector2) -> void:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = picture
	sprite.centered = false
	sprite.position = (at - Vector2(picture.get_width() / 2.0, picture.get_height())).floor()
	parent.add_child(sprite)


func _clear(parent: Node2D) -> void:
	for old: Node in parent.get_children():
		old.free()


func _draw_now() -> void:
	if is_inside_tree() and Run.exists():
		draw()


# Reading a sentence without the LLM

const CAPITALS: String = "In German, nouns start with a capital letter, and other words don't."


# Compares the sentence with one that's known to be right. Punctuation, a lowercase
# first letter and shouting in capitals don't matter. Returns "same", "case" when only
# the capital letters are different, or "".
static func compare(sentence: String, right: String) -> String:
	var a: String = _bare(sentence)
	var b: String = _bare(right)
	if a.is_empty() or a.to_lower() != b.to_lower():
		return ""
	if a.substr(1) == b.substr(1) or a == a.to_upper():
		return "same"
	# The capital in "Sie" is about politeness, so the LLM explains that one.
	return "" if " Sie " in b else "case"


static func _bare(sentence: String) -> String:
	for mark: String in [".", ",", "!", "?", "…"]:
		sentence = sentence.replace(mark, " ")
	return " ".join(sentence.split(" ", false))


# The same shape as Llm.check_sentence returns.
static func _read_as(node: String, to: String, correction: String = "", why: String = "") -> Dictionary:
	return {
		"error": "",
		"correction": correction,
		"why": why,
		"set_node": [{ "node": node, "to": to }],
	}
