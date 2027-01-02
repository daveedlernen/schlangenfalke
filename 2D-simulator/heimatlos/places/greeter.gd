extends "res://heimatlos/places/work.gd"
# The greeter's work, inside the supermarket. The door is on the left and the shelves are
# on the right, so you can tell from where someone stands whether they're coming in or
# leaving. You hear the footsteps of everyone who comes up to you, and also the door when
# someone comes in, but not when they leave.
#
# A shift takes two real minutes, or one with levels 1 and 2, and customers keep coming until it's
# over.
#
# Every screen is a still picture. After the one with a customer in front of you comes one
# with the same customer going, and what they thought of your words. Then you go on to the
# next customer. The time doesn't wait for that.
#
# The first customer after a new rule doesn't go until you've got it right. The very first time,
# that's a tutorial with one to three customers, see start_shift() here and tutorial() in rules.gd.
# Each of them stays until you say what you read, or one of the other ways in the list with the
# phrases. If you know some German, anything that fits is right there too. There's no timer until it's
# over. In a later life the time stands still from your first wrong sentence.
#
# After that, the list only has suggestions. Any hello or goodbye that fits is right, also in your own
# words. A compliment that fits brings extra money, with one of them or alone. It can be in your own
# words too, as long as it names the right thing. Any other nice word is worth as much as a hello. The
# game never tells you that. What the list has always ends with a "!", see as_meant().
#
# There's more to say from shift to shift, see rules.gd. When there's a new rule in the middle of a
# shift, everything stops until you've read it.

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
const MEANS: Dictionary = {
	"hello": "a greeting for any time of the day, like \"Hallo\", \"Willkommen\" or \"Kann ich Ihnen helfen?\"",
	"good_morning": "good morning",
	"good_day": "good day, like \"Guten Tag\"",
	"good_evening": "good evening or good night",
	"goodbye": "goodbye, or a wish for the way, like \"Auf Wiedersehen\" or \"Schönen Tag noch\"",
	"you_are_welcome": "you're welcome, like \"Bitte schön\", \"Gern geschehen\" or \"Kein Problem\"",
	# Also before there's a rule about compliments, because a nice word is always right, see understand().
	"compliment": "something nice about the customer or what they wear or carry, however it's said, like \"Super Hut!\", \"Ich mag deinen Hut\" or \"Du siehst toll aus\"",
}
# What the list has. It's everything you say, whoever is in front of you.
const PHRASES: Dictionary = {
	"Say hello": ["Guten Tag!", "Hallo!", "Herzlich willkommen!"],
	"Say goodbye": ["Tschüss!", "Auf Wiedersehen!", "Schönen Tag noch!"],
}

# A phone shows the side that Heimatlos looks at: the door or the shelves.
const DOOR_SIDE: Rect2 = Rect2(2, 0, 65, 64)
const SHELF_SIDE: Rect2 = Rect2(31, 0, 65, 64)

# Where people stand. A person's picture starts here, on the left and at the top.
const FLOOR: int = 26   # so that their feet are on the floor
const ALONE_AT: int = 38
const HEIMATLOS_AT: int = 41
const ARRIVES_AT: int = 5
const LEAVES_AT: int = 70
# Where Heimatlos is in the picture. From the side it's without the hand that waves.
const FROM_THE_FRONT: Rect2 = Rect2(2, 0, 21, 32)
const FROM_THE_SIDE: Rect2 = Rect2(10, 0, 14, 32)

# How many seconds Heimatlos is alone after Start, before the first customer.
const ALONE: float = 1.5

# More ways to say hello and goodbye than the list has, and what they are in MEANS.
const OTHER_GREETINGS: Dictionary = {
	"Willkommen": "hello", "Hi": "hello", "Hey": "hello", "Moin": "hello", "Servus": "hello", "Grüß Gott": "hello",
	"Guten Morgen": "good_morning", "Guten Abend": "good_evening", "Gute Nacht": "good_evening",
	"Wiedersehen": "goodbye", "Schönen Tag": "goodbye", "Ciao": "goodbye", "Bis bald": "goodbye",
}
# How likely it is that someone wears a hat or, once there is one, the one thing.
const WITH_SPECIAL: float = 0.5
# And how likely the earrings are.
const WITH_EARRINGS: float = 0.35
# What everyone who leaves has.
const BAG: String = "shopping_bag"

@export var door_shut: Texture2D
@export var door_open: Texture2D
# What you hear when someone comes up to you, and after the right and the wrong words.
@export var footstep_sounds: Array[AudioStream]
@export var right_sounds: Array[AudioStream]
@export var wrong_sounds: Array[AudioStream]

# How the last customer reacted.
var _reaction: String = ""
var _was_right: bool = false
# The customer has heard your words and is going.
var _is_going: bool = false
# Someone has just come in, and the door is still open.
var _is_in_door: bool = false
# This is the first customer since you've read a new rule, so it's one who needs it.
var _is_first: bool = false
# What you learn from this customer, one of the tutorial() in rules.gd, or {}.
var _lesson: Dictionary = {}
# Whoever comes next wears this, a hat or the one thing. "" is neither.
var _special: String = ""
# How many seconds the current one of the SHIFT_STEPS has been going on.
var _since_step: float = 0


func _init() -> void:
	super()
	walls = "greeter"
	view_wide = WIDE
	hints = "The player works at the door of a supermarket and says something to the customer in front of them."


func _ready() -> void:
	Run.life["person"] = {}   # you're alone until you hit Start, also when you come back to a saved life
	super()


func arrive() -> void:
	director.run(start_shift)


# The shift starts, or it goes on with a new rule. The first time there's a new rule, the first customers
# are there for you to learn it.
func start_shift() -> void:
	await director.show_popup(introduction())
	_is_first = Rules.has_new_rules()
	var tutorial: Array = Rules.tutorial() if _is_first and Run.needs_tip(_tip_now()) else []
	if not tutorial.is_empty():
		_lesson = tutorial[0]   # so the time already stands still
	await director.wait(ALONE)
	for lesson: Dictionary in tutorial:
		await learn_from_next_customer(lesson)
	if not tutorial.is_empty():
		_lesson = {}
		Run.drop_tip(_tip_now())   # now you know it for good
	if Run.life["person"].is_empty() or _is_going:
		next_customer()


# They stay until you've got it right. The one who shows you the timer also stays after that, and then the
# time starts.
func learn_from_next_customer(lesson: Dictionary) -> void:
	_lesson = lesson
	next_customer()
	if lesson == Rules.TIMER:
		await director.next(lesson)
		return
	if lesson.get("needs") == "phrases":
		await director.until_list_is_open(lesson)
	while not _is_going:
		await director.until_you_talk(_find_tip)
		await director.next()
		if not _is_going:
			director.show(what_is_next())


# After every other customer: you've read how they liked your words, and with Next comes the next one. The
# time doesn't wait for that, and once it's over, so is this.
func after_customer() -> void:
	await director.next()
	if _is_going:
		next_customer()
	else:
		director.show(what_is_next())


func next_customer() -> void:
	_next_person()
	_is_first = false
	_draw_now()   # a phone shows another part of the picture for them
	director.show(what_is_next())


# What you read in the popup before you start.
func introduction() -> Dictionary:
	if not Rules.has_new_rules():
		return {
			"title": "Your shift as a greeter",
			"text": "The rules are the same as last time. You can always check them in the rulebook.",
		}
	var parts: Array[Dictionary] = Rules.rulebook()
	var newest: Array[Dictionary] = [{ "title": "", "rules": [parts[0]["rules"][-1]] }]
	match Rules.level():
		1:
			return {
				"title": "Your shift as a greeter",
				"text": "You put on the red vest and stand at the door of the supermarket.",
				"rules": newest,
			}
		2:
			return {
				"title": "A new rule",
				"text": "Some customers are done with their shopping and want to leave.",
				"rules": newest,
				"button": "Continue",
			}
		3:
			return {
				"title": "Your second shift as a greeter",
				"text": "From now on, you can earn extra money with compliments.",
				"rules": newest,
			}
	return {
		"title": "A new rule",
		"text": "There's one more thing that earns you extra money.",
		"rules": newest,
		"button": "Continue",
	}


# When there's a new rule, the list only comes with the first customer. It already has how to say what you
# read about then.
func has_phrases() -> bool:
	return not _is_serving() or not Rules.has_new_rules() or not Run.life["person"].is_empty()


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_serving():
		for said: String in MEANS:
			result.append(_deed("customer", said, "the player tells the customer " + MEANS[said], _say.bind(said)))
	return result


# From the level with a new rule on, there's also how to say that: hello on level 1, goodbye on level 2,
# and then the compliments.
func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not _is_serving():
		return result
	for phrase_name: String in PHRASES.keys().slice(0, Rules.level()):
		result.append(_phrase(phrase_name, PHRASES[phrase_name]))
	if _has_one_way():
		result[-1]["says"] = result[-1]["says"].slice(0, 1)
	if Rules.has_things():
		result.append(_phrase("Compliment a hat", Rules.HAT_WAYS))
	if Rules.has_item():
		result.append(_phrase("Compliment a %s" % Person.THINGS[Rules.item()]["noun"], Rules.ways(Rules.item())))
	return result


# Without any German, a new greeting only has one way to say it until the second customer it's for.
func _has_one_way() -> bool:
	return (not Run.knows_german() and not Rules.has_things() and Run.needs_tip(_tip_now())
			and Rules.tutorial().find(_lesson) < 1)


# Also what isn't in the list yet, and every compliment there is, not only the ones for the rules you have.
func expected() -> PackedStringArray:
	if not _is_serving():
		return super()
	return PackedStringArray(PHRASES["Say hello"] + PHRASES["Say goodbye"] + Rules.all_ways())


func _next_person() -> void:
	_is_going = false
	var before: Dictionary = Run.life["person"]
	var kind: String = _coming().pick_random()
	var texts: Array = _texts(kind)
	var scenes: Array = texts.filter(func(text: String) -> bool:
		return text != before.get("scene") or texts.size() == 1)
	var scene: String = scenes.pick_random()
	Run.life["person"] = _roll(kind, scene)
	Run.life["person"].merge({ "kind": kind, "scene": scene })
	if _is_first:
		Run.life["person"]["is_first"] = true
	_is_in_door = _is_coming("arrives")
	_play_one_of(footstep_sounds, $FootstepSound)
	if _is_in_door:
		$DoorSound.play()


# "male" for "An old man comes in.", or "" if the text doesn't say.
static func who_is(scene: String) -> String:
	for word: String in scene.split(" "):
		if WHO.has(word):
			return WHO[word]
	return ""


# Whether whoever comes next has to be someone the new rule is about.
func _is_about_new_rule() -> bool:
	return _is_first or not _lesson.is_empty()


# Which of the PEOPLE can come right now. The new rule of a level is always for one kind of customer: first
# for the ones who come in, and on the next level for the ones who leave.
func _coming() -> Array:
	if _is_about_new_rule():
		return ["arrives"] if Rules.level() in [1, 3] else ["leaves"]
	return ["arrives"] if Rules.level() == 1 else PEOPLE.keys()


# What you can read when one of them comes. Once there's extra money for hats, whoever wears one has nothing else on, apart from the
# BACKGROUND, the earrings and the bag of someone who leaves, and the same goes for the one thing. So
# their text can't say anything about that either. Nobody else wears these. Whoever a new rule is about wears what's new on that level.
func _texts(kind: String) -> Array:
	var all: Array = PEOPLE[kind]["scene"].keys()
	_special = ""
	if not Rules.has_things():
		return all
	if _is_about_new_rule():
		_special = "item" if Rules.has_item() else "hat"
	elif randf() < WITH_SPECIAL:
		_special = ["hat", "item"].pick_random() if Rules.has_item() else "hat"
	return all.filter(func(text: String) -> bool:
		var says: Array = PEOPLE[kind]["scene"][text]
		if not _special.is_empty():
			return says in [[], [BAG]] and who_is(text).is_empty()
		return not says.any(_is_special))


# Nobody wears a hat before there's a rule about them, and nobody has the one thing before that.
func _is_special(thing: String) -> bool:
	return thing in Rules.HATS or Rules.has_item() and thing == Rules.item()


# Who that is, see roll() in person.gd.
func _roll(kind: String, scene: String) -> Dictionary:
	var person: Dictionary = _dress(kind, scene)
	if randf() < WITH_EARRINGS:
		person["wears"].push_front(Rules.WITH_ANYTHING)   # so that a headscarf covers them
	return person


func _dress(kind: String, scene: String) -> Dictionary:
	var told: Array = PEOPLE[kind]["scene"][scene]
	var person: Dictionary = Person.roll(told, who_is(scene), Rules.HATS + Rules.BACKGROUND)
	while _special == "item" and not Person._can_wear(Rules.item(), person["gender"]):
		person = Person.roll(told, who_is(scene), Rules.HATS + Rules.BACKGROUND)
	person["wears"] = person["wears"].filter(func(thing: String) -> bool:
		return not _is_special(thing) and not (_special == "hat" and Person.THINGS[thing]["row"] == "head"))
	if _special == "hat":
		person["wears"].append(Rules.HATS.filter(func(hat: String) -> bool:
			return Person._can_wear(hat, person["gender"])).pick_random())
	elif _special == "item":
		person["wears"].append(Rules.item())
	return person


# The compliments that the customer in front of you pays extra for, or none.
func _wanted() -> Array:
	return Rules.ways_for(Run.life["person"])


# What the list has to say to the customer in front of you, whatever they wear.
func _greetings() -> Array:
	return PHRASES["Say hello" if _is_coming("arrives") else "Say goodbye"]


# And what's wrong for them, like "Tschüss!" for someone who comes in.
func _wrong_greetings() -> Array:
	return PHRASES["Say goodbye" if _is_coming("arrives") else "Say hello"]


# A hello, a goodbye and a compliment always end with a "!", like "Hallo!" for "Hallo" or "Hallo?" The
# voice input writes its own punctuation. A real question stays one, like "Kann ich Ihnen helfen?"
func as_meant(sentence: String) -> String:
	if not _is_serving():
		return sentence
	return Rules.as_exclamations(sentence, PHRASES["Say hello"] + PHRASES["Say goodbye"] + OTHER_GREETINGS.keys() + Rules.all_ways())


# What's right for the customer in front of you, from MEANS.
func right_words() -> Array:
	return PEOPLE[Run.life["person"]["kind"]]["expects"] + (["compliment"] if not _wanted().is_empty() else [])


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
func _extra_for(said: String) -> int:
	return Run.EXTRA_WAGE if said == "compliment" else 0


func _fits(said: String) -> bool:
	if said == "good_morning" and Run.clock() >= "12:00":
		return false
	return said in right_words()


# For the first customer after a new rule, the rule that's for them is marked.
func rulebook() -> Array[Dictionary]:
	var parts: Array[Dictionary] = Rules.rulebook()
	if _is_new_rule_for_them():
		for part: Dictionary in parts:
			for rule: Dictionary in part["rules"]:
				rule["is_marked"] = rule["picture"] == (Rules.HAT_PICTURE if _wanted() == Rules.HAT_WAYS else Rules.item())
	return parts


# Whether whoever is in front of you is the first one after a new rule, and it's one about
# compliments.
func _is_new_rule_for_them() -> bool:
	return _is_serving() and Run.life["person"].get("is_first", false) and not _wanted().is_empty()


func read_rulebook() -> void:
	if _is_new_rule_for_them():
		Run.life["person"]["has_read"] = true


func tip() -> Dictionary:
	if _is_new_rule_for_them() and not Run.life["person"].get("has_read", false):
		return { "text": "Check the rulebook to see what pays extra.", "says": "" }
	return {}


# What you read about this customer: nothing once you've opened the list for that, or how to say it once
# you've looked that up.
func _find_tip() -> Dictionary:
	var after: Dictionary = _lesson.get("after", {})
	if _lesson.get("needs") == "phrases":
		return {}
	var tip_now: Dictionary = _lesson.duplicate()
	if not after.is_empty() and after["phrase"] in Run.life["looked_up"]:
		tip_now = { "text": "Say:", "says": after["says"] }
	tip_now["about"] = [$Customer]
	return tip_now


func new_phrase() -> String:
	return "" if _is_going else _lesson.get("phrase", "")


func _tip_now() -> String:
	return "level_%d" % Rules.level()


func start_turn() -> void:
	_is_in_door = false
	_draw_now()


func can_talk() -> bool:
	return not Run.is_over() and (not _is_serving() or not Run.life["person"].is_empty())


func seconds_left() -> float:
	if not _is_serving():
		return 0
	var steps: int = Run.SHIFT_STEPS - Run.life["used"]
	if Rules.is_before_break():
		steps -= Rules.steps_in_half()
	return steps * _step() - _since_step


# How many seconds each of the SHIFT_STEPS takes.
func _step() -> float:
	var shift: float = Run.SHORT_SHIFT_SECONDS if Rules.level() <= Rules.LAST_SHORT_LEVEL else Run.SHIFT_SECONDS
	return shift / Run.SHIFT_STEPS


func pass_time(seconds: float) -> void:
	if is_clock_stopped():
		return
	var is_before_break: bool = Rules.is_before_break()
	_since_step += seconds
	while _is_serving() and _since_step >= _step():
		_since_step -= _step()
		Run.use_step()
		if is_before_break and not Rules.is_before_break():
			_stop()
			director.run(start_shift)
			return
	if not _is_serving():
		_stop()
		shift_over.emit()


func pay_out() -> Dictionary:
	var result: Dictionary = Run.end_shift()
	var compliments: int = result["compliments"]
	var extra: int = compliments * Run.EXTRA_WAGE
	var earned: int = result["earned"]
	var rows: Array = [{ "name": "Customers greeted", "count": result["greeted"], "earned": earned - extra }]
	if compliments > 0:
		rows.append({ "name": "Compliments", "count": compliments, "earned": extra })
	return { "rows": rows, "earned": earned }


# It's time for the break or the end of the shift. Whoever is still there goes on without a word
# from you.
func _stop() -> void:
	_since_step = 0
	_is_going = false
	Run.life["person"] = {}
	_draw_now()


func finish_turn() -> void:
	super()
	if _is_serving() and not director.is_running:
		director.run(after_customer)


func line(_result: Dictionary, _had_mistake: bool) -> String:
	return _reaction


func what_is_next() -> String:
	return Run.life["person"].get("scene", "")


# Without what they have on, "Ich mag deinen Rucksack" would be about something that isn't there.
func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	# The first line has the time, and then "Guten Morgen!" at 10:00 is a mistake for the LLM. The
	# customers look at the clock themselves, see _fits().
	lines.remove_at(0)
	lines.append("The player is at work, at the door of the supermarket.")
	lines.append(what_is_next())
	var wears: Array = Run.life["person"].get("wears", [])
	if _is_serving() and not wears.is_empty():
		lines.append("The customer wears or carries: %s." % ", ".join(wears.map(func(thing: String) -> String:
			return Person.THINGS[thing]["noun"])))
	return lines


func where_you_are() -> Rect2:
	if Run.life["person"].is_empty():
		return Rect2(Vector2(ALONE_AT, FLOOR) + FROM_THE_FRONT.position, FROM_THE_FRONT.size)
	var x: float = Person.WIDTH - FROM_THE_SIDE.end.x if looks_right() else FROM_THE_SIDE.position.x
	return Rect2(Vector2(HEIMATLOS_AT + x, FLOOR), FROM_THE_SIDE.size)


# After whoever is in front of you, or after whoever is going.
func looks_right() -> bool:
	return _is_coming("arrives") == _is_going


func has_speech_bubble() -> bool:
	return _is_serving()


func is_timed() -> bool:
	return _is_serving()


# Only the game decides whether a compliment fits. The LLM would let any thing you name count, and
# it can miss the hello next to a compliment. If it's one of your own, the LLM decides whether it's a
# compliment, and the game whether it names the right thing. The wrong greeting next to it is still
# wrong.
#
# A compliment that nobody pays extra for, like "Coole Brille!", is as good as a hello or a goodbye, as long
# as they have what it names.
#
# A tutorial is stricter, because you're learning something there. Without any German, only what the list
# has is right. A nice word isn't enough, and if it's about a compliment, neither is a hello.
func understand(sentence: String, changes: Array) -> Array:
	if not _is_serving():
		return changes
	var is_tutorial: bool = not _lesson.is_empty()
	var your_own_counts: bool = not is_tutorial or Run.knows_german()
	var greeting: Dictionary = { "node": "customer", "to": "hello" if _is_coming("arrives") else "goodbye" }
	var said: Array = []
	if your_own_counts and not Rules.is_made_of(sentence, Rules.all_ways()):
		said = changes.filter(func(change: Dictionary) -> bool: return change["to"] != "compliment")
		if Rules.has_one_of(sentence, Rules.all_ways()):
			said += _other_greetings_in(sentence)
	if Rules.has_one_of(sentence, _greetings()):
		said.append(greeting)
	var is_greeting: bool = said.any(func(change: Dictionary) -> bool: return _fits(change["to"]))
	var is_nice: bool = (your_own_counts and not Rules.has_one_of(sentence, _wrong_greetings())
			and changes.any(func(change: Dictionary) -> bool: return change["to"] == "compliment"))
	if (Rules.says(sentence, _wanted()) or is_greeting and Rules.has_one_of(sentence, _wanted())
			or is_nice and Rules.names_thing_of(Run.life["person"], sentence)):
		return [{ "node": "customer", "to": "compliment" }]
	if is_tutorial:
		return said if _wanted().is_empty() else []
	if is_nice and not is_greeting and not Rules.names_something_else(Run.life["person"], sentence):
		return [greeting]
	return said


func _other_greetings_in(sentence: String) -> Array:
	return OTHER_GREETINGS.keys().filter(func(greeting: String) -> bool:
		return Rules.has_one_of(sentence, [greeting])).map(func(greeting: String) -> Dictionary:
			return { "node": "customer", "to": OTHER_GREETINGS[greeting] })


# "Hallo" and "Hallo." are as good as "Hallo!" The right compliment is never a mistake, and neither
# is what the list has in a tutorial.
func forgives(sentence: String, correction: String = "") -> bool:
	if not _is_serving():
		return false
	if _without_marks(sentence) == _without_marks(correction):
		return true
	if _wanted().is_empty():
		return not _lesson.is_empty() and Rules.has_one_of(sentence, _greetings())
	return Rules.has_one_of(sentence, _wanted()) and Rules.is_made_of(sentence, _wanted() + _greetings())


func _without_marks(sentence: String) -> String:
	for mark: String in [",", ".", "!"]:
		sentence = sentence.replace(mark, " ")
	sentence = " ".join(sentence.split(" ", false))
	return sentence.left(1).to_lower() + sentence.substr(1)


# "Guten Tag, willkommen!" says two things, but it's still one customer. What fits counts.
func apply(changes: Array) -> Dictionary:
	var was_serving: bool = _is_serving()
	_reaction = _confusion()
	_was_right = false
	var fitting: Array = changes.filter(func(change: Dictionary) -> bool: return _fits(change["to"]))
	var result: Dictionary = super((fitting if not fitting.is_empty() else changes).slice(0, 1))
	if was_serving:
		_let_go(_was_right)
	return result


# Someone who gets a wrong sentence walks on without paying.
func apply_mistake() -> Dictionary:
	if _is_serving():
		_let_go(false)
	_reaction = _confusion()
	return super()


func _let_go(was_right: bool) -> void:
	_play_one_of(right_sounds if was_right else wrong_sounds, $Sound)
	if not was_right and (Run.life["person"].get("is_first", false) or not _lesson.is_empty()):
		Run.life["person"]["is_missed"] = true
	else:
		Run.life["person"].erase("is_missed")
		_is_going = true
	_draw_now()


func is_clock_stopped() -> bool:
	return not _lesson.is_empty() or Run.life["person"].get("is_missed", false)


func is_timer_hidden() -> bool:
	return not _lesson.is_empty() and _lesson != Rules.TIMER


func _confusion() -> String:
	if not _lesson.is_empty():
		return "The customer is still waiting."
	return "The customer looks confused." if Run.life["person"].get("is_first", false) else "The customer looks confused and walks on."


func draw() -> void:
	var person: Dictionary = Run.life["person"]
	var is_alone: bool = person.is_empty()
	view_tall = SHELF_SIDE if looks_right() and not is_alone else DOOR_SIDE
	$Heimatlos.frame_coords = Vector2i(1 if Run.life["eyes"] == 100 else 0, 0 if is_alone else 1)
	_place($Heimatlos, ALONE_AT if is_alone else HEIMATLOS_AT, looks_right() and not is_alone)
	$Customer.visible = not is_alone
	if $Customer.visible:
		# The shadow is on the floor, so it isn't highlighted with the customer.
		$Customer.show_person(person, Palette.shadow_in(walls).darkened(dark))
		_place($Customer, _where_they_are(), _is_coming("arrives"))
	$Door.texture = door_open if _is_in_door or (_is_going and _is_coming("leaves")) else door_shut


func _is_coming(kind: String) -> bool:
	return Run.life["person"].get("kind") == kind


# Whoever comes in goes on to the shelves, half out of the picture, and whoever leaves is in
# the door after that.
func _where_they_are() -> float:
	if _is_coming("arrives"):
		return edges.y - Person.WIDTH / 2.0 if _is_going else float(ARRIVES_AT)
	return ARRIVES_AT if _is_going else LEAVES_AT


# In the pictures everyone looks to the left, so whoever looks to the right is turned around.
func _place(someone: Node2D, x: float, to_the_right: bool) -> void:
	someone.scale.x = -1 if to_the_right else 1
	someone.position = Vector2(floorf(x) + (Person.WIDTH if to_the_right else 0), FLOOR)
