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
# phrases() is a list to look up how to say them. It's only there to be read: whatever you
# type goes to the LLM.
# Run knows everything that's true about the life, so a place keeps nothing itself.

# Something happened without a sentence from you, and what_is_next() is what you read.
signal went_on
# There's something new to read first, in the popup from introduction(), and until then it doesn't
# go on.
signal stopped
# The shift is over. end_shift() in life_screen.gd shows what comes of it, and that's when you're paid.
signal shift_over

# The part of a room that's always on a wide screen, the same for every place. A phone is
# narrower, so there every place has its own part, with what matters. That starts above the
# ceiling, because the buttons cover the top.
const WIDE: Rect2 = Rect2(-2, 1, 100, 62)

const SCENES: Dictionary = {
	"home": "res://heimatlos/places/home.tscn",
	"work": "res://heimatlos/places/work.tscn",
	"cafeteria": "res://heimatlos/places/cafeteria.tscn",
	"store": "res://heimatlos/places/store.tscn",
	"interview": "res://heimatlos/places/interview.tscn",
}
# What work looks like for the greeter.
const GREETER: String = "res://heimatlos/places/greeter.tscn"
const GOING: Dictionary = {
	"home": {
		"means": "goes home",
		"name": "Go home",
		"says": ["Ich gehe nach Hause.", "Ich muss nach Hause."],
	},
	"work": {
		"means": "goes to work or starts the shift",
		"name": "Go to work",
		"says": ["Ich gehe zur Arbeit.", "Ich muss zur Arbeit."],
	},
	"cafeteria": {
		"means": "goes to the cafeteria or goes to eat lunch",
		"name": "Go to the cafeteria",
		"says": ["Ich gehe in die Cafeteria.", "Ich gehe zur Cafeteria."],
	},
	"store": {
		"means": "goes to the store, the supermarket or shopping",
		"name": "Go shopping",
		"says": ["Ich gehe einkaufen.", "Ich gehe in den Supermarkt.", "Ich muss einkaufen."],
	},
	"interview": {
		"means": "goes to the job interview",
		"name": "Go to the interview",
		"says": ["Ich gehe zum Vorstellungsgespräch.", "Ich muss zum Vorstellungsgespräch."],
	},
	"bed": {
		"means": "goes to bed or to sleep",
		"name": "Go to bed",
		"says": ["Ich gehe ins Bett.", "Ich gehe schlafen.", "Ich muss ins Bett."],
	},
}
# What the LLM picks for food that isn't there, so it doesn't pick something else instead.
const OTHER_FOOD: String = "other_food"

# Which one of the walls in palette.gd this place has. The guard's work doesn't have any yet.
var walls: String = ""
# Where the picture ends on the left and on the right. The screen fills this in.
var edges: Vector2 = Vector2(WIDE.position.x, WIDE.end.x)
# How dark everything around the highlights() is, from 0 to 1.
var dark: float = 0

# What you did with this sentence, for the text.
var _news: Array[String] = []
# Going somewhere and starting overtime don't take any time.
var _is_free: bool = false
# Whether you ate something with this sentence.
var has_eaten: bool = false
# Which place this is, see "place" in run.gd.
var _here: String = Run.life.get("place", "")


# The place you're in now.
static func file_now() -> String:
	if Run.life["place"] == "work" and Run.life["job"] == "greeter":
		return GREETER
	return SCENES[Run.life["place"]]


func _init() -> void:
	view_wide = WIDE
	prompts = "res://heimatlos/prompts"
	tells_questions = false   # "Kann ich eine Suppe haben?" gets you a soup


func _ready() -> void:
	if not walls.is_empty():
		for sprite: Sprite2D in find_children("*", "Sprite2D"):
			sprite.material = Palette.material_in(walls)
	super()


# A place replaces these.

func deeds() -> Array[Dictionary]:
	return []


# What you can do right now, in the order you see it:
#   name     what it is in English, like "Go to work"
#   detail   what else is good to know, like "Starts at 10:00, 4 energy", or ""
#   says     one to three ways to say it in German. "…" is for a word you have to know
func phrases() -> Array[Dictionary]:
	return []


# Everything the speech model should expect to hear from you now. It's the same for everyone
# you can talk to here, so that it doesn't give away what's right.
func expected() -> PackedStringArray:
	var result: PackedStringArray = []
	for phrase: Dictionary in phrases():
		result.append_array(phrase["says"])
	return result


# What you read when you get there, and when you continue a saved life there.
func opening() -> String:
	return ""


# What you read in a popup before you start with something here, like a shift: { "title",
# "text" }. It can also have "rules" to show, see rules.gd, and what's on the "button" instead of
# Start. Without anything to start, it's {}.
func introduction() -> Dictionary:
	return {}


# You've hit Start in that popup.
func begin() -> void:
	pass


# Whether there's anyone or anything to say something to. You can type while there isn't,
# but not send it.
func can_talk() -> bool:
	return true


# How much time is left until the end or until you have to read something new, in a place with a
# timer. Without one it's 0.
func seconds_left() -> float:
	return 0


# Real time has passed, in a place with a timer.
func pass_time(_seconds: float) -> void:
	pass


# Where you are in the picture, for the popup next to you and the speech bubble over you.
func where_you_are() -> Rect2:
	return Rect2()


func looks_right() -> bool:
	return true


# You've said something, and the LLM is still reading it.
func start_turn() -> void:
	pass


# Whether what you say shows up in a speech bubble.
func has_speech_bubble() -> bool:
	return false


# Whether you're doing something against the clock. Then there's less to read and to look at,
# and you can't type from when you hit Send until what comes next.
func is_timed() -> bool:
	return false


# What's in the rulebook, see rules.gd. It's only there in a place with a timer.
func rulebook() -> Array[Dictionary]:
	return []


# You've opened it.
func read_rulebook() -> void:
	pass


# Help for the first time you do something, next to the button with the rulebook or where that
# would be: { "text", "says" }. "says" is something to read off, or "". While there is something,
# everything goes dark but that, the highlights(), the list with the phrases and what you answer with.
# With "needs", nothing else works until you hit that, and most of the time everything else goes dark:
# "answer" for what you answer with, "phrases" for the list with the phrases, "phrasebook" for the same
# with the highlights() bright too, "next" for Next, with the timer, "arrow" for the arrow to the right,
# where it stays bright, "shortcut" for the first one in shortcuts(), or "health" for Next, with the bar
# with your health. The text for those last three is next to them. With "is_at_next", the text is at
# Next. With "stays", it's still there while the list with the phrases is open. With "is_text_bright",
# the text and the bar with your health stay bright too. Without any help, it's {}.
func tip() -> Dictionary:
	return {}


# What a tip with something to say is about. It stays bright.
func highlights() -> Array[CanvasItem]:
	return []


func set_dark(now_dark: float) -> void:
	if now_dark != dark:
		dark = now_dark
		_draw_now()


# Whether you have the list with the phrases yet.
func has_phrases() -> bool:
	return true


# The name of the one in phrases() that you're learning now, or "". It's marked in the list.
func new_phrase() -> String:
	return ""


# You've opened the list with the phrases.
func read_phrases() -> void:
	pass


# What a sentence means, as a list of changes for apply(). They come from the LLM, and a place can
# know better.
# Whether what you said counts, even if the grammar check found something.
func forgives(_sentence: String, _correction: String = "") -> bool:
	return false


func understand(_sentence: String, changes: Array) -> Array:
	return changes


# Whether there's only something to read, like how your words went, and you hit Next to go on.
func is_feedback() -> bool:
	return not leads_to().is_empty()


# Where Next takes you, once there's nothing left to do here. Otherwise it's "".
func leads_to() -> String:
	return ""


# You've hit Next. Returns whether that was all, so no time passes and nothing else happens.
func go_on() -> bool:
	return false


# Whether the time stands still for now, in a place that has a timer.
func is_clock_stopped() -> bool:
	return false


# Whether you don't see the timer yet, in a place that has one.
func is_timer_hidden() -> bool:
	return false


# The text for what you just did, when it doesn't take an LLM to write it. Otherwise "".
func line(_result: Dictionary, _had_mistake: bool) -> String:
	return ""


# After shift_over: you're paid for the shift, and it takes health, see end_shift() in run.gd. Returns
# what you read about it: { "rows", "earned" }, see sum_list.gd.
func pay_out() -> Dictionary:
	return {}


# What you read once the shift has taken your health.
func health_note() -> String:
	return ""


# What you read after that, like the next customer coming in.
func what_is_next() -> String:
	return ""


# Whether you know about your money yet. Until then it isn't on the strip.
func shows_money() -> bool:
	return true


# Where the arrows can take you, in a place with more than one room: -1 is the room on the left, and
# 1 the one on the right.
func ways() -> Array[int]:
	return []


# You've tapped one of them. Returns what you read in the other room. It never takes any time.
func move(_way: int) -> String:
	return ""


# Whether you hear your steps on the way there, and not the page that turns.
func walks(_way: int) -> bool:
	return false


# What you can tap in the picture to go somewhere, instead of saying it, like
# [{ "at": Rect2(5, 11, 10, 12), "place": "work" }].
func shortcuts() -> Array[Dictionary]:
	return []


# What you still read for a moment when you've tapped one of them, before you go, or "".
func vest_phrase() -> String:
	return ""


func set_speaking(_speaking: bool) -> void:
	pass


func parting_thought() -> String:
	return ""


# You've tapped one of them. Returns "" when you've gone there, and otherwise why not.
func take_shortcut(place: String) -> String:
	return _go(place)


# The labels in the picture, like [{ "text": "Apfel $2", "at": Vector2(18, 29) }]. One can
# also have the "gender" of its noun, for its color, and a "width" that it has to fit in.
func tags() -> Array[Dictionary]:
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
	has_eaten = false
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


# How the game reads what you said or typed, and what you see of it.
func as_meant(sentence: String) -> String:
	return sentence


# What happens when the sentence had a mistake. It returns the same as apply().
func apply_mistake() -> Dictionary:
	has_eaten = false
	return { "happened": [], "revealed": [], "refused": "" }


# How many seconds you still hear what your words did, before you hear anything else.
func sound_left() -> float:
	return 0


# Whether a sentence uses up time here.
func takes_time() -> bool:
	return not Run.has_schedule


# The turn is over. Every sentence takes time, unless it only took you somewhere.
func finish_turn() -> void:
	if not _is_free and takes_time():
		Run.use_sentence()
	_is_free = false
	_draw_now()


func _find_deed(change: Dictionary) -> Dictionary:
	for deed: Dictionary in deeds():
		if deed["node"] == change.get("node") and deed["to"] == change.get("to"):
			return deed
	return {}


func _deed(node: String, to: String, means: String, do: Callable) -> Dictionary:
	return { "node": node, "to": to, "means": means, "do": do }


func _phrase(phrase_name: String, says: Array, detail: String = "") -> Dictionary:
	return { "name": phrase_name, "detail": detail, "says": says }


func _costs(what: String) -> String:
	return "%d energy" % Run.cost(what) if Run.cost(what) > 0 else ""


func _going_to(places: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for place: String in places:
		if place == "interview" and not Run.has_cashier:
			continue
		result.append(_deed("player", "goes_" + place, "the player " + GOING[place]["means"], _go.bind(place)))
	return result


func _phrases_for_going_to(places: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for place: String in places:
		if _is_time_for(place):
			result.append(_phrase(GOING[place]["name"], GOING[place]["says"], _about_going_to(place)))
	return result


# You can go to bed at any time, and to the cafeteria before it opens. The list only has
# them once it's evening or time for lunch.
func _is_time_for(place: String) -> bool:
	var block: int = Run.life["block"]
	if (place == "cafeteria" and block < Run.MIDDAY) or (place == "bed" and block < Run.EVENING):
		return false
	return Run.why_not_go(place).is_empty()


func _about_going_to(place: String) -> String:
	var about: PackedStringArray = []
	if place == "work":
		about.append("Starts at 10:00" if Run.life["block"] < Run.MIDDAY else "Until 14:00")
	elif place == "interview":
		about.append("Starts at 14:00")
	elif place == "home" and Run.basket_total() > 0:
		about.append("$%d for your basket" % Run.basket_total())
	if Run.COSTS.has(place) and Run.cost(place) > 0:
		about.append(_costs(place))
	return ", ".join(about)


func _go(place: String) -> String:
	var why_not: String = Run.why_not_go(place)
	if why_not.is_empty():
		Run.go(place)
		_is_free = true
	return why_not


# Never the same one twice in a row.
func _play_one_of(sounds: Array[AudioStream], player: AudioStreamPlayer) -> void:
	player.stream = sounds.filter(func(sound: AudioStream) -> bool: return sound != player.stream).pick_random()
	player.play()


func _tell(what: String) -> void:
	_news.append(what)


# What's true right now, for the LLM. A place adds what's there.
func describe() -> PackedStringArray:
	var life: Dictionary = Run.life
	var gender: String = "non-binary" if life["gender"] == "nonbinary" else life["gender"]
	return PackedStringArray([
		"It's %s in the %s on day %d of the player's new life." % [Run.clock(), Run.BLOCKS[life["block"]], life["day"]],
		"The player is %s, has $%d and works as a %s." % [gender + (" and " + _how_hungry() if Run.has_hunger else ""), life["money"], life["job"]],
	])


# After eating, for the LLM.
func _how_you_feel() -> String:
	return "is %s now" % _how_hungry() if Run.has_hunger else "feels better now"


func _how_hungry() -> String:
	if Run.life["hunger"] > Run.HUNGRY:
		return "very hungry"
	return "a little hungry" if Run.life["hunger"] > 2 else "full"


# The food in this place, for the LLM: "canned soup (die Suppe)".
func _in_both(item: String) -> String:
	return "%s (%s %s)" % [Food.english(item), Food.ALL[item]["article"], Food.ALL[item]["noun"]]


# In the pictures of Heimatlos, the eyes called 50 are on the left and the ones called 100
# on the right.
func _eyes_column() -> int:
	return 1 if Run.life["eyes"] == 100 else 0


# The guard doesn't have the red vest.
func _has_vest() -> bool:
	return Run.life["job"] != "guard"


# Puts a picture of the food into the parent, standing on this point.
func _stand(parent: Node2D, picture: Texture2D, at: Vector2) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = picture
	sprite.material = Palette.material_in(walls)
	sprite.centered = false
	sprite.position = (at - Vector2(picture.get_width() / 2.0, picture.get_height())).floor()
	parent.add_child(sprite)
	return sprite


func _clear(parent: Node2D) -> void:
	for old: Node in parent.get_children():
		old.free()


# Once you've gone somewhere else, you still see it as you left it, until it's dark. See darkness.gd.
func is_left() -> bool:
	return Run.life.get("place") != _here


func _draw_now() -> void:
	if is_inside_tree() and Run.exists() and not is_left():
		draw()
