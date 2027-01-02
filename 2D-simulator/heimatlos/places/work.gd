extends LifeScene
# Work at the supermarket, where every customer needs the right words from you. Whoever gets them
# pays, and then the next one comes.
#
# This is what jobs are built on. What's special about the greeter is in greeter.gd.

# Who comes. "expects" is what fits. "scene" is what you read when they come,
# with what they have on because of it. Everyone who leaves has a full shopping bag.
const PEOPLE: Dictionary = {
	"arrives": {
		"expects": ["hello", "good_morning", "good_day"],
		"scene": {
			"A customer comes in.": [],
			"An old man comes in.": ["flat_cap"],
			"A customer comes in and looks at you.": [],
		},
		"thanks": ["The greeting comes right back to you.", "The customer smiles and goes in.", "You get a nod and a smile."],
	},
	"leaves": {
		"expects": ["goodbye"],
		"scene": {
			"A customer leaves with a full bag.": ["shopping_bag"],
			"An old woman is on her way out.": ["headscarf", "shopping_bag"],
			"A customer has everything and goes to the door.": ["shopping_bag"],
		},
		"thanks": ["The customer waves and leaves.", "The customer smiles on the way out."],
	},
}
# What a text can call someone, and who that is. Everyone else can be anybody.
const WHO: Dictionary = { "man": "male", "boy": "male", "woman": "female" }

# What you can say, and what that means for the LLM.
const GREETINGS: Array[String] = ["hello", "good_morning", "good_day", "good_evening", "goodbye", "you_are_welcome"]
const MEANS: Dictionary = {
	"hello": "a greeting for any time of the day, like \"Hallo\", \"Willkommen\" or \"Kann ich Ihnen helfen?\"",
	"good_morning": "good morning",
	"good_day": "good day, like \"Guten Tag\"",
	"good_evening": "good evening or good night",
	"goodbye": "goodbye, or a wish for the way, like \"Auf Wiedersehen\" or \"Schönen Tag noch\"",
	"compliment": "a compliment about what the customer wears or carries, like \"Super Hut!\"",
	"you_are_welcome": "you're welcome, like \"Bitte schön\", \"Gern geschehen\" or \"Kein Problem\"",
}
# What the list has. It's everything you say, whoever is in front of you.
const PHRASES: Dictionary = {
	"Say hello": ["Guten Tag!", "Hallo!", "Herzlich willkommen!"],
	"Say goodbye": ["Tschüss!", "Auf Wiedersehen!", "Schönen Tag noch!"],
}

# How the last customer reacted.
var _reaction: String = ""
var _was_right: bool = false


func _ready() -> void:
	super()
	hints = "The player works at the door of a supermarket and says something to the customer in front of them."
	if _is_serving():
		_get_ready()


# You've just got there, and the shift hasn't started yet.
func _get_ready() -> void:
	pass


func _is_serving() -> bool:
	return Run.life["block"] == Run.MIDDAY and Run.sentences_left() > Run.LUNCH_SENTENCES


func _is_lunch() -> bool:
	return Run.life["block"] == Run.MIDDAY and not _is_serving() and not Run.has_second_shift()


# With a schedule, the day goes on by itself after a shift, unless it was the end of your life.
func leads_to() -> String:
	return Run.next_place() if Run.has_schedule and not _is_serving() and not Run.is_over() else ""


# Which of the PEOPLE can come right now.
func _coming() -> Array:
	return PEOPLE.keys()


# What you can read when one of them comes, and who that is, see roll() in person.gd.

func _texts(kind: String) -> Array:
	return PEOPLE[kind]["scene"].keys()


func _roll(kind: String, scene: String) -> Dictionary:
	return Person.roll(PEOPLE[kind]["scene"][scene], who_is(scene))


func _next_person() -> void:
	var before: Dictionary = Run.life["person"]
	var kind: String = _coming().pick_random()
	var texts: Array = _texts(kind)
	var scenes: Array = texts.filter(func(text: String) -> bool:
		return text != before.get("scene") or texts.size() == 1)
	var scene: String = scenes.pick_random()
	Run.life["person"] = _roll(kind, scene)
	Run.life["person"].merge({ "kind": kind, "scene": scene })


# Whether whoever is in front of you is still there for your next sentence.
func _stays() -> bool:
	return false


# "male" for "An old man comes in.", or "" if the text doesn't say.
static func who_is(scene: String) -> String:
	for word: String in scene.split(" "):
		if WHO.has(word):
			return WHO[word]
	return ""


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_serving():
		for said: String in _words():
			result.append(_deed("customer", said, "the player tells the customer " + MEANS[said], _say.bind(said)))
		return result
	if Run.has_schedule:
		return result
	result.append_array(_going_to(["cafeteria", "store", "home"]))
	return result


func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_serving():
		for phrase_name: String in PHRASES:
			result.append(_phrase(phrase_name, PHRASES[phrase_name]))
		return result
	if Run.has_schedule:
		return result
	result.append_array(_phrases_for_going_to(["cafeteria", "store", "home"]))
	return result


# What the LLM can tell apart, from MEANS.
func _words() -> Array:
	return GREETINGS


# What's right for the customer in front of you, from MEANS.
func right_words() -> Array:
	return PEOPLE[Run.life["person"]["kind"]]["expects"]


func _say(said: String) -> String:
	var person: Dictionary = Run.life["person"]
	if _fits(said):
		Run.earn(_extra_for(said))
		_was_right = true
		_reaction = PEOPLE[person["kind"]]["thanks"].pick_random()
	elif said in ["good_morning", "good_evening"] and person["kind"] == "arrives":
		_reaction = "The customer looks at the clock. It's %s." % Run.clock()
	else:
		_reaction = _confusion()
	return ""


# What the customer pays on top of your wage.
func _extra_for(_said: String) -> int:
	return 0


func _fits(said: String) -> bool:
	if said == "good_morning" and Run.clock() >= "12:00":
		return false
	return said in right_words()


func _confusion() -> String:
	return "The customer looks confused and walks on."


# "Guten Tag, willkommen!" says two things, but it's still one customer. What fits counts.
func apply(changes: Array) -> Dictionary:
	_reaction = ""
	if not _is_serving():
		return super(changes)
	_reaction = _confusion()
	_was_right = false
	var fitting: Array = changes.filter(func(change: Dictionary) -> bool: return _fits(change["to"]))
	return super((fitting if not fitting.is_empty() else changes).slice(0, 1))


# Someone who gets a wrong sentence walks on without paying.
func apply_mistake() -> Dictionary:
	_reaction = _confusion() if _is_serving() else "You stay where you are."
	return super()


func line(result: Dictionary, _had_mistake: bool) -> String:
	return result["refused"] if _reaction.is_empty() else _reaction


# A shift is a number of customers, also with a schedule. The greeter has a timer instead.
func takes_time() -> bool:
	return super() or _is_serving()


func finish_turn() -> void:
	var was_serving: bool = _is_serving()
	super()
	if Run.life["place"] == "work" and _is_serving():
		if not _stays():
			_next_person()
	elif was_serving:
		Run.life["person"] = {}
	_draw_now()


func opening() -> String:
	return what_is_next()


func what_is_next() -> String:
	if _is_serving():
		return Run.life["person"]["scene"]
	if Run.has_schedule:
		return "Time to go to the cafeteria." if Run.next_place() == "cafeteria" else "Time to go shopping."
	if Run.life["day"] == 1 and _is_lunch():
		return "Time to go to the cafeteria."
	return "Where do you go?"


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	if _is_serving():
		# The first line has the time, and then "Guten Morgen!" at 10:00 is a mistake for the
		# LLM. The customers look at the clock themselves, see _fits().
		lines.remove_at(0)
	lines.append("The player is at work, at the door of the supermarket.")
	if not _is_serving():
		lines.append("The player's shift is over.")
	lines.append(what_is_next())
	return lines
