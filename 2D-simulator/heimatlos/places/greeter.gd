extends "res://heimatlos/places/work.gd"
# The greeter's work, inside the supermarket. The door is on the left and the shelves are
# on the right, so you can tell from where someone stands whether they're coming in or
# leaving. You hear the footsteps of everyone who comes up to you, and also the door when
# someone comes in, but not when they leave.
#
# A shift takes two real minutes, or one with levels 1 and 2, and customers keep coming until it's
# over. So a sentence doesn't use up any time here. Instead, the clock goes 24 minutes further every
# 15 seconds, or every 7.5.
#
# Every screen is a still picture. After the one with a customer in front of you comes one
# with the same customer going, and what they thought of your words. Then you go on to the
# next customer. The time doesn't wait for that.
#
# The first customer after a new rule doesn't go until you've got it right. The very first time,
# that's a tutorial with one to three customers, see tutorial() in rules.gd. Each of them stays until
# you say what you read, or one of the other ways in the list with the phrases. If you know some German,
# anything that fits is right there too. There's no timer until it's over. In a later life you can say
# anything that fits, and the time stands still from your first wrong sentence.
#
# Any hello or goodbye that fits is right. A compliment that fits brings extra money, with one of
# them or alone. All of these always end with a "!", see as_meant(). If you know some German, a
# compliment can also be your own, as long as it names the right thing.
#
# There's more to say from shift to shift, see rules.gd. When there's a new rule in the middle of a
# shift, everything stops until you've read it.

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

# The customer has heard your words and is going.
var _is_going: bool = false
# Someone has just come in, and the door is still open.
var _is_in_door: bool = false
# This is the first customer since you've read a new rule, so it's one who needs it.
var _is_first: bool = false
# You're reading how your words went, and the customer is still there.
var _is_missed: bool = false
# Which customer of a tutorial this is, from 1 on, or 0 without one. A saved life doesn't have it, so
# when you come back in the middle, the tutorial starts over.
var _lesson: int = 0
# You've opened the list with the phrases since this customer came.
var _has_looked: bool = false
# Whoever comes next wears this, a hat or the one thing. "" is neither.
var _special: String = ""
# How many seconds ago the clock went further.
var _since_step: float = 0
# How the shift went that has just ended, see take_result().
var _result: Dictionary = {}
# You're reading that.
var _is_result: bool = false


func _init() -> void:
	super()
	walls = "greeter"
	view_wide = WIDE


func introduction() -> Dictionary:
	if not _is_serving():
		return {}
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


# On your first shift, the list comes with the first customer.
func has_phrases() -> bool:
	return not _is_serving() or Rules.level() > 1 or not Run.life["person"].is_empty()


# From the level with a new rule on, there's also how to say that: hello on level 1, goodbye on level 2,
# and then the compliments.
func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = super()
	if _is_serving():
		result = result.slice(0, Rules.level())
		if _has_one_way():
			result[-1]["says"] = result[-1]["says"].slice(0, 1)
	if _is_serving() and Rules.has_things():
		result.append(_phrase("Compliment a hat", Rules.HAT_WAYS))
	if _is_serving() and Rules.has_item():
		result.append(_phrase("Compliment a %s" % Person.THINGS[Rules.item()]["noun"], Rules.ways(Rules.item())))
	return result


# Without any German, a new greeting only has one way to say it until the second customer it's for.
func _has_one_way() -> bool:
	return not Run.knows_german() and not Rules.has_things() and Run.needs_tip(_tip_now()) and _lesson < 2


# Also what isn't in the list yet, and every compliment there is, not only the ones for the rules you have.
func expected() -> PackedStringArray:
	if not _is_serving():
		return super()
	return PackedStringArray(PHRASES["Say hello"] + PHRASES["Say goodbye"] + Rules.all_ways())


# Heimatlos is alone until you hit Start, also when you come back to a saved life.
func _get_ready() -> void:
	Run.life["person"] = {}
	_draw_now()


func begin() -> void:
	_is_first = Rules.has_new_rules()
	_lesson = 1 if _is_first and Run.needs_tip(_tip_now()) else 0
	get_tree().create_timer(ALONE).timeout.connect(_first_person)


func _first_person() -> void:
	_next_person()
	_is_first = false
	_draw_now()
	went_on.emit()


func _next_person() -> void:
	_is_going = false
	_has_looked = false
	super()
	if _is_first:
		Run.life["person"]["is_first"] = true
	if _lesson > 0:
		Run.life["person"]["tutorial"] = Rules.tutorial()[_lesson - 1]
	_is_in_door = _is_coming("arrives")
	_play_one_of(footstep_sounds, $FootstepSound)
	if _is_in_door:
		$DoorSound.play()


# This one is done. After the last one you know it for good.
func _finish_lesson() -> void:
	_lesson += 1
	if _lesson > Rules.tutorial().size():
		_lesson = 0
		Run.drop_tip(_tip_now())


# Whether whoever comes next has to be someone the new rule is about.
func _is_about_new_rule() -> bool:
	return _is_first or _lesson > 0


# The new rule of a level is always for one kind of customer: first for the ones who come in, and
# on the next level for the ones who leave.
func _coming() -> Array:
	if _is_about_new_rule():
		return ["arrives"] if Rules.level() in [1, 3] else ["leaves"]
	return ["arrives"] if Rules.level() == 1 else super()


# Anyone can come twice in a row.
func _coming_after(_before: String) -> Array:
	return _coming()


# Once there's extra money for hats, whoever wears one has nothing else on, apart from the
# BACKGROUND, the earrings and the bag of someone who leaves, and the same goes for the one thing. So
# their text can't say anything about that either. Nobody else wears these. Whoever a new rule is about wears what's new on that level.
func _texts(kind: String) -> Array:
	_special = ""
	if not Rules.has_things():
		return super(kind)
	if _is_about_new_rule():
		_special = "item" if Rules.has_item() else "hat"
	elif randf() < WITH_SPECIAL:
		_special = ["hat", "item"].pick_random() if Rules.has_item() else "hat"
	return super(kind).filter(func(text: String) -> bool:
		var says: Array = PEOPLE[kind]["scene"][text]
		if not _special.is_empty():
			return says in [[], [BAG]] and who_is(text).is_empty()
		return not says.any(_is_special))


# Nobody wears a hat before there's a rule about them, and nobody has the one thing before that.
func _is_special(thing: String) -> bool:
	return thing in Rules.HATS or Rules.has_item() and thing == Rules.item()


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


# What you read about the customer in front of you, one of the tutorial() in rules.gd, or {}.
func _tutorial() -> Dictionary:
	return Run.life["person"].get("tutorial", {})


# What the list has to say to the customer in front of you, whatever they wear.
func _greetings() -> Array:
	return PHRASES["Say hello" if _is_coming("arrives") else "Say goodbye"]


# A hello, a goodbye and a compliment always end with a "!", like "Hallo!" for "Hallo" or "Hallo?" The
# voice input writes its own punctuation. A real question stays one, like "Kann ich Ihnen helfen?"
func as_meant(sentence: String) -> String:
	if not _is_serving():
		return sentence
	return Rules.as_exclamations(sentence, PHRASES["Say hello"] + PHRASES["Say goodbye"] + OTHER_GREETINGS.keys() + Rules.all_ways())


func _words() -> Array:
	return super() + (["compliment"] if Rules.has_things() else [])


func right_words() -> Array:
	return super() + (["compliment"] if not _wanted().is_empty() else [])


func _extra_for(said: String) -> int:
	return Run.EXTRA_WAGE if said == "compliment" else 0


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
	if not _is_serving():
		return {}
	if _is_going or _is_missed or Run.life["person"].is_empty():
		return {}
	if not _tutorial().is_empty():
		return _tutorial_now()
	if _is_new_rule_for_them() and not Run.life["person"].get("has_read", false):
		return { "text": "Check the rulebook to see what pays extra.", "says": "" }
	return {}


# Once you've looked at the list, there's nothing left to read, or what you've looked up.
func _tutorial_now() -> Dictionary:
	var after: Dictionary = _tutorial().get("after", {})
	if not _has_looked:
		return _tutorial()
	if _tutorial().get("needs") == "phrases":
		return {}
	if after.is_empty() or not after["phrase"] in Run.life.get("looked_up", []):
		return _tutorial()
	return { "text": "Say:", "says": after["says"] }


func highlights() -> Array[CanvasItem]:
	return [$Customer]


func new_phrase() -> String:
	return _tutorial().get("phrase", "")


func read_phrases() -> void:
	_has_looked = true


# Whether this customer is only there to show you the timer. You can't talk to them until you've
# hit Next, and then the time starts.
func _is_about_timer() -> bool:
	return _tutorial().get("needs") == "next"


func go_on() -> bool:
	if is_result():
		_is_result = false
		return true
	if not _is_about_timer():
		return false
	Run.life["person"].erase("tutorial")
	_finish_lesson()
	return true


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
	var steps: int = Run.sentences_left() - (0 if Run.life["overtime"] else Run.LUNCH_SENTENCES)
	if Rules.is_before_break():
		steps -= Rules.steps_in_half()
	return steps * _step() - _since_step


# How many real seconds the 24 minutes of a sentence take.
func _step() -> float:
	var shift: float = Run.SHORT_SHIFT_SECONDS if Rules.level() <= Rules.LAST_SHORT_LEVEL else Run.SHIFT_SECONDS
	return shift / (Run.SENTENCES - Run.LUNCH_SENTENCES)


func pass_time(seconds: float) -> void:
	if is_clock_stopped():
		return
	var is_before_break: bool = Rules.is_before_break()
	_since_step += seconds
	while _is_serving() and _since_step >= _step():
		_since_step -= _step()
		Run.use_sentence()
		if is_before_break and not Rules.is_before_break():
			_stop()
			stopped.emit()
			return
	if not _is_serving():
		_result = Run.end_shift()
		_stop()
		went_on.emit()


func take_result() -> Dictionary:
	if _result.is_empty():
		return {}
	var compliments: int = _result["compliments"]
	var extra: int = compliments * Run.EXTRA_WAGE
	var earned: int = _result["earned"]
	var rows: Array = [{ "name": "Customers greeted", "count": _result["greeted"], "earned": earned - extra }]
	if compliments > 0:
		rows.append({ "name": "Compliments", "count": compliments, "earned": extra })
	_result = {}
	_is_result = true
	return { "rows": rows, "earned": earned }


# At the end of your life there's nothing to go on to.
func is_result() -> bool:
	return _is_result and not Run.is_over()


# It's time for the break or the end of the shift. Whoever is still there goes on without a word
# from you.
func _stop() -> void:
	_since_step = 0
	_is_going = false
	Run.life["person"] = {}
	_draw_now()


func finish_turn() -> void:
	_is_missed = false
	if _is_going and _lesson > 0:
		_finish_lesson()
	if _is_serving():
		_is_free = true
	super()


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


func is_feedback() -> bool:
	return _is_going or _is_missed or _is_about_timer() or is_result() or super()


func opening() -> String:
	return what_is_next()


func what_is_next() -> String:
	return super() if can_talk() else ""


# Only the game decides whether a compliment fits. The LLM would let any thing you name count, and
# it can miss the hello next to a compliment. If it's one of your own, the LLM decides whether it's a
# compliment, and the game whether it names the right thing. In a tutorial, only what the list has is
# right, unless you know some German, and if it's about a compliment, a hello isn't enough.
func understand(sentence: String, changes: Array) -> Array:
	if not _is_serving():
		return changes
	var is_tutorial: bool = not _tutorial().is_empty()
	var said: Array = []
	if (not is_tutorial or Run.knows_german()) and not Rules.is_made_of(sentence, Rules.all_ways()):
		said = changes.filter(func(change: Dictionary) -> bool: return change["to"] != "compliment")
		if Rules.has_one_of(sentence, Rules.all_ways()):
			said += _other_greetings_in(sentence)
	if Rules.has_one_of(sentence, _greetings()):
		said.append({ "node": "customer", "to": "hello" if _is_coming("arrives") else "goodbye" })
	var is_greeting: bool = said.any(func(change: Dictionary) -> bool: return _fits(change["to"]))
	var is_your_own: bool = Run.knows_german() and Rules.names_thing_of(Run.life["person"], sentence) and changes.any(
		func(change: Dictionary) -> bool: return change["to"] == "compliment")
	if Rules.says(sentence, _wanted()) or is_greeting and Rules.has_one_of(sentence, _wanted()) or is_your_own:
		return [{ "node": "customer", "to": "compliment" }]
	return [] if is_tutorial and not _wanted().is_empty() else said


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
		return not _tutorial().is_empty() and Rules.has_one_of(sentence, _greetings())
	return Rules.has_one_of(sentence, _wanted()) and Rules.is_made_of(sentence, _wanted() + _greetings())


func _without_marks(sentence: String) -> String:
	for mark: String in [",", ".", "!"]:
		sentence = sentence.replace(mark, " ")
	sentence = " ".join(sentence.split(" ", false))
	return sentence.left(1).to_lower() + sentence.substr(1)


func apply(changes: Array) -> Dictionary:
	var was_serving: bool = _is_serving()
	var result: Dictionary = super(changes)
	if was_serving:
		_let_go(_was_right)
	return result


func apply_mistake() -> Dictionary:
	if _is_serving():
		_let_go(false)
	return super()


func _let_go(was_right: bool) -> void:
	_play_one_of(right_sounds if was_right else wrong_sounds, $Sound)
	if not was_right and (Run.life["person"].get("is_first", false) or not _tutorial().is_empty()):
		Run.life["person"]["is_missed"] = true
		_is_missed = true
	else:
		Run.life["person"].erase("tutorial")
		Run.life["person"].erase("is_missed")
		_is_going = true
	_draw_now()


func is_clock_stopped() -> bool:
	return _lesson > 0 or _stays()


func is_timer_hidden() -> bool:
	return _lesson > 0 and not _is_about_timer()


func _stays() -> bool:
	return Run.life["person"].get("is_missed", false) or not _tutorial().is_empty()


func _confusion() -> String:
	if not _tutorial().is_empty():
		return "The customer is still waiting."
	return "The customer looks confused." if Run.life["person"].get("is_first", false) else super()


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
