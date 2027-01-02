class_name LifeScene
extends BaseScene
# What home, work, the cafeteria and the store share. In scenes 1 to 3 whatever you say becomes
# true. Here you're in the scene yourself, and a sentence is something you do.
#
# So instead of rules about things, a place has deeds. Each one is something you can do
# there:
#   node, to    what the LLM picks for it, like "apple" and "eaten"
#   means       what it is in plain words, for the LLM
#   do          what happens. It returns "" when you did it, and otherwise why not
# phrases() is a list to look up how to say them. It's only there to be read: whatever you
# type goes to the LLM.
# Run knows everything that's true about the life, so a place keeps nothing itself.

# The shift is over, for whatever reason. end_of_shift() in work.gd shows what comes of it, and that's
# when you're paid.
signal shift_over

# The part of a room that's always on a wide screen, the same for every place. A phone is
# narrower, so there every place has its own part, with what matters. That starts above the
# ceiling, because the buttons cover the top.
const WIDE: Rect2 = Rect2(-2, 1, 100, 62)

const SCENES: Dictionary = {
	"home": "res://heimatlos/places/home.tscn",
	"cafeteria": "res://heimatlos/places/cafeteria.tscn",
	"store": "res://heimatlos/places/store.tscn",
}
# What work looks like for each job.
const JOBS: Dictionary = {
	"greeter": "res://heimatlos/places/greeter.tscn",
	"waiter": "res://heimatlos/places/waiter.tscn",
}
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
	"bed": {
		"means": "goes to bed or to sleep",
		"name": "Go to bed",
		"says": ["Ich gehe ins Bett.", "Ich gehe schlafen.", "Ich muss ins Bett."],
	},
}
# What the LLM picks for food that isn't there, so it doesn't pick something else instead.
const OTHER_FOOD: String = "other_food"
# "the" for every form of "a", with the same gender and case.
const THE_FOR_A: Dictionary = {
	"ein": ["der", "das"], "eine": ["die"], "einen": ["den"], "einem": ["dem"], "einer": ["der"], "eines": ["des"],
}

# Which one of the walls in palette.gd this place has.
var walls: String = ""
# Where the picture ends on the left and on the right. The screen fills this in.
var edges: Vector2 = Vector2(WIDE.position.x, WIDE.end.x)
# How dark everything is around what stays bright, from 0 to 1.
var dark: float = 0

# Runs the scripted parts of a place, see director.gd. The screen fills this in too.
var director: Node
# What you did with this sentence, for the text.
var _news: Array[String] = []
# Whether you ate something with this sentence.
var has_eaten: bool = false
# Which place this is, see "place" in run.gd.
var _here: String = Run.life.get("place", "")


# The place you're in now.
static func file_now() -> String:
	return JOBS[Run.life["job"]] if Run.life["place"] == "work" else SCENES[Run.life["place"]]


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
#   detail   what else is good to know, like "Starts at 10:00", or ""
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


# You've just got here, or you continue a saved life here. If the place starts with a sequence, it runs it
# now, see director.gd.
func arrive() -> void:
	pass


# What you read then, if it doesn't.
func opening() -> String:
	return ""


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


# Whether time passes here even though there's no timer to see.
func time_goes_on() -> bool:
	return false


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


# What someone else says to you, in a speech bubble over them until you say something: { "says", "at" }. "at" is
# where they are in the picture. When nobody does, it's {}.
func heard() -> Dictionary:
	return {}


# Whether what you've read before stays there, above the newest text. Only a wide screen has room for that.
func keeps_text() -> bool:
	return true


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
# everything goes dark but that, what it's "about", the list with the phrases and what you answer with.
# With "needs", nothing else works until you hit that, and most of the time everything else goes dark:
# "answer" for what you answer with, "phrases" for the list with the phrases, "phrasebook" for the same
# with what it's about bright too, "next" for Next, with the timer, "arrow" for the arrow to the right,
# where it stays bright, "shortcut" for one of the shortcuts(), or "health" for Next, with the bar
# with your health. The text for those last three is next to them. With "is_at_next", the text is at
# Next. With "stays", it's still there while the list with the phrases is open. With "is_text_bright",
# the text and the bar with your health stay bright too. Without any help, it's {}. While a sequence is
# running, the director has the tip.
func tip() -> Dictionary:
	return {}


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


# Whether what you said counts, even if the grammar check found something. "Ich nehme eine Suppe" is as good
# as "Ich nehme die Suppe", but the LLM reads "die Suppe", and can take that for the only right way.
func forgives(sentence: String, correction: String = "") -> bool:
	return _only_swaps_articles(sentence, correction)


# What the LLM found in a sentence, see check_sentence() in shared/llm.gd. A place can know better.
func judge(_sentence: String, check: Dictionary) -> Dictionary:
	return check


# Whether you still do what you said, even though it has a mistake. You read the correction either way.
func counts_with_mistake(_sentence: String, _correction: String) -> bool:
	return false


# Whether two sentences are the same, apart from "ein" in one and "der" in the other, with the same gender
# and case. "ein Suppe" and "eine Trauben" are still mistakes.
func _only_swaps_articles(one: String, other: String) -> bool:
	var words: Array = [one, other].map(func(sentence: String) -> PackedStringArray:
		for mark: String in [",", ".", "!", "?"]:
			sentence = sentence.replace(mark, " ")
		return sentence.split(" ", false))
	if words[0].size() != words[1].size():
		return false
	for i: int in words[0].size():
		var pair: Array = [words[0][i], words[1][i]]
		if i == 0:   # the first letter of a sentence can be lowercase
			pair = pair.map(func(word: String) -> String: return word.left(1).to_lower() + word.substr(1))
		if pair[0] == pair[1]:
			continue
		var is_same_form: bool = pair[1] in THE_FOR_A.get(pair[0], []) or pair[0] in THE_FOR_A.get(pair[1], [])
		if not is_same_form or Array(words[0].slice(i + 1)).any(Food.is_plural_noun):
			return false
	return true


# What a sentence means, as a list of changes for apply(). They come from the LLM, and a place can
# know better.
func understand(_sentence: String, changes: Array) -> Array:
	return changes


# Whether the time stands still for now, in a place that has a timer.
func is_clock_stopped() -> bool:
	return false


# Whether you don't see the timer yet, in a place that has one.
func is_timer_hidden() -> bool:
	return false


# The text for what you just did, when it doesn't take an LLM to write it. Otherwise "".
func line(_result: Dictionary, _had_mistake: bool) -> String:
	return ""


# What you read after that, like the next customer coming in.
func what_is_next() -> String:
	return ""


# Where the arrows can take you, in a place with more than one room: -1 is the room on the left, and
# 1 the one on the right.
func ways() -> Array[int]:
	return []


# You've tapped one of them. Returns what you read in the other room.
func move(_way: int) -> String:
	return ""


# Whether you hear your steps on the way there, and not the page that turns.
func walks(_way: int) -> bool:
	return false


# What you can tap in the picture: where it is, like Rect2(5, 11, 10, 12), which "thing" that is, and the
# function that runs when you've "tapped" it.
func shortcuts() -> Array[Dictionary]:
	return []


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
# when you've gone somewhere else. "done" has the changes that did happen.
func apply(changes: Array) -> Dictionary:
	_news = []
	has_eaten = false
	var refused: String = ""
	var done: Array = []
	var place: String = Run.life["place"]
	for change: Dictionary in changes:
		var deed: Dictionary = _find_deed(change)
		if deed.is_empty():
			continue
		refused = deed["do"].call()
		if refused.is_empty():
			done.append(change)
		if not refused.is_empty() or Run.life["place"] != place:
			break
	_draw_now()
	return { "happened": _news.duplicate(), "revealed": [], "refused": refused, "done": done }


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


# The turn is over.
func finish_turn() -> void:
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


func _going_to(places: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for place: String in places:
		result.append(_deed("player", "goes_" + place, "the player " + GOING[place]["means"], _go.bind(place)))
	return result


func _phrases_for_going_to(places: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for place: String in places:
		if Run.why_not_go(place).is_empty():
			result.append(_phrase(GOING[place]["name"], GOING[place]["says"], _about_going_to(place)))
	return result


func _about_going_to(place: String) -> String:
	var about: PackedStringArray = []
	if place == "work":
		about.append("Starts at 10:00")
	elif place == "home" and Run.basket_total() > 0:
		about.append("$%d for your basket" % Run.basket_total())
	return ", ".join(about)


func _go(place: String) -> String:
	var why_not: String = Run.why_not_go(place)
	if why_not.is_empty():
		Run.go(place)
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
		"The player is %s, has $%d and works as a %s." % [gender, life["money"], life["job"]],
	])


# The food in this place, for the LLM: "canned soup (die Suppe)".
func _in_both(item: String) -> String:
	return "%s (%s %s)" % [Food.english(item), Food.ALL[item]["article"], Food.ALL[item]["noun"]]


# In the pictures of Heimatlos, the eyes called 50 are on the left and the ones called 100
# on the right.
func _eyes_column() -> int:
	return 1 if Run.life["eyes"] == 100 else 0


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
