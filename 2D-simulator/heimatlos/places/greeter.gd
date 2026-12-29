extends "res://heimatlos/places/work.gd"
# The greeter's work, inside the supermarket. The door is on the left and the shelves are
# on the right, so you can tell from where someone stands whether they're coming in or
# leaving. You hear the footsteps of everyone who comes up to you, and also the door when
# someone comes in, but not when they leave.
#
# A shift takes two real minutes, and customers keep coming until it's over. So a sentence
# doesn't use up any time here. Instead, the clock goes 24 minutes further every 15 seconds.
#
# Every screen is a still picture. After the one with a customer in front of you comes one
# with the same customer going, and what they thought of your words. Then you go on to the
# next customer. The time doesn't wait for that.
#
# The first customer after a new rule doesn't go until you've got it right. The very first time,
# that's a tutorial: you read what to say, and that or one of the other ways in the list with the
# phrases is right. The time stands still until then, and after that you read about that list. In a later life you can say
# anything that fits, and the time stands still from your first wrong sentence.
#
# What you have to say gets harder from shift to shift, see rules.gd. When there's a new rule in
# the middle of a shift, everything stops until you've read it.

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

# How many real seconds the 24 minutes of a sentence take.
const STEP: float = Run.SHIFT_SECONDS / (Run.SENTENCES - Run.LUNCH_SENTENCES)
# How many seconds Heimatlos is alone after Start, before the first customer.
const ALONE: float = 1.5

# What the LLM can tell apart once it matters what exactly you say.
const EXACT_WORDS: Array[String] = ["rule_words", "other_greeting"]
# How likely it is that someone wears a hat or, once there is one, the one thing.
const WITH_SPECIAL: float = 0.5
# And how likely each of the things is that no rule asks about.
const WITH_BACKGROUND: float = 0.35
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
# What you read once you've got a tutorial right, or "": that there are other ways to say it.
var _other_ways: String = ""
# Whoever comes next wears this, a hat or the one thing. "" is neither.
var _special: String = ""
# How many seconds ago the clock went further.
var _since_step: float = 0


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
	match Rules.level():
		1:
			return {
				"title": "Your shift as a greeter",
				"text": "You put on the red vest and stand at the door of the supermarket.\n" + _in_words(parts[0]["rules"][0]),
			}
		2:
			return {
				"title": "A new rule",
				"text": "Some customers are done with their shopping and want to leave.\n" + _in_words(parts[0]["rules"][1]),
				"button": "Continue",
			}
		3:
			return {
				"title": "Your second day as a greeter",
				"text": "From today, it matters what people wear.",
				"rules": parts,
			}
	var newest: Array[Dictionary] = [{ "title": "", "rules": [parts[0]["rules"][-1]] }]
	return {
		"title": "A new rule",
		"text": "One thing now has words of its own.",
		"rules": newest,
		"button": "Continue",
	}


func _in_words(rule: Dictionary) -> String:
	return "§ %d  %s" % [rule["number"], rule["text"]]


# From the level with a new rule on, there's also how to say that.
func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = super()
	if _is_serving() and Rules.has_things():
		result.append(_phrase("Compliment a hat", Rules.HAT_WAYS))
	if _is_serving() and Rules.has_item():
		result.append(_phrase("Compliment a %s" % Person.THINGS[Rules.item()]["noun"], Rules.ways(Rules.item())))
	return result


# Also every compliment there is, not only the ones for the rules you have.
func expected() -> PackedStringArray:
	var result: PackedStringArray = super()
	if _is_serving():
		result.append_array(Rules.HAT_WAYS)
		for thing: String in Rules.ITEMS:
			result.append_array(Rules.ways(thing))
	return result


# Heimatlos is alone until you hit Start, also when you come back to a saved life.
func _get_ready() -> void:
	Run.life["person"] = {}
	_draw_now()


func begin() -> void:
	get_tree().create_timer(ALONE).timeout.connect(_first_person)


func _first_person() -> void:
	_is_first = Rules.has_new_rules()
	_next_person()
	_is_first = false
	_draw_now()
	went_on.emit()


func _next_person() -> void:
	_is_going = false
	super()
	if _is_first:
		Run.life["person"]["is_first"] = true
		if Run.needs_tip(_tip_now()):
			Run.life["person"]["tutorial"] = Rules.tutorial()
	_is_in_door = _is_coming("arrives")
	_play_one_of(footstep_sounds, $FootstepSound)
	if _is_in_door:
		$DoorSound.play()


# The new rule of a level is always for one kind of customer: first for the ones who come in, and
# on the next level for the ones who leave.
func _coming() -> Array:
	if _is_first:
		return ["arrives"] if Rules.level() in [1, 3] else ["leaves"]
	return ["arrives"] if Rules.level() == 1 else super()


# Once hats matter, whoever wears one has nothing else on, apart from the BACKGROUND and the bag of
# someone who leaves, and the same goes for the one thing. So their text can't say anything about that
# either. Nobody else wears these. The first customer on a level wears what's new on it.
func _texts(kind: String) -> Array:
	_special = ""
	if not Rules.has_things():
		return super(kind)
	if _is_first:
		_special = "item" if Rules.has_item() else "hat"
	elif randf() < WITH_SPECIAL:
		_special = ["hat", "item"].pick_random() if Rules.has_item() else "hat"
	return super(kind).filter(func(text: String) -> bool:
		var says: Array = PEOPLE[kind]["scene"][text]
		if not _special.is_empty():
			return says in [[], [BAG]] and who_is(text).is_empty()
		return not says.any(_is_special))


func _is_special(thing: String) -> bool:
	return Rules.has_things() and thing in Rules.HATS or Rules.has_item() and thing == Rules.item()


func _roll(kind: String, scene: String) -> Dictionary:
	var person: Dictionary = _dress(kind, scene)
	for thing: String in Rules.BACKGROUND:
		if randf() < WITH_BACKGROUND:
			person["wears"].push_front(thing)   # so that a headscarf covers the earrings
	return person


func _dress(kind: String, scene: String) -> Dictionary:
	var told: Array = PEOPLE[kind]["scene"][scene]
	var person: Dictionary = Person.roll(told, who_is(scene), Rules.HATS + Rules.ITEMS)
	if _special == "hat":
		var hats: Array = Rules.HATS.filter(func(hat: String) -> bool:
			return Person._can_wear(hat, person["gender"]))
		person["wears"] = told + [hats.pick_random()]
	elif _special == "item":
		while not Person._can_wear(Rules.item(), person["gender"]):
			person = Person.roll(told, who_is(scene), Rules.HATS + Rules.ITEMS)
		person["wears"] = told + [Rules.item()]
	else:
		person["wears"] = person["wears"].filter(func(thing: String) -> bool: return not _is_special(thing))
	return person


# The compliments that are right for the customer in front of you, or none.
func _wanted() -> Array:
	return Rules.ways_for(Run.life["person"])


# What you learn from the customer in front of you, see tutorial() in rules.gd, or {}.
func _tutorial() -> Dictionary:
	return Run.life["person"].get("tutorial", {})


# Whether only certain words are right for the customer in front of you.
func _is_exact() -> bool:
	return _is_serving() and not (_wanted().is_empty() and _tutorial().is_empty())


# In a tutorial, a hello or a goodbye can have more around it, like "Hallo, guten Tag!"
func _are_right_words(sentence: String) -> bool:
	if not _wanted().is_empty():
		return Rules.says(sentence, _wanted())
	return Rules.has_one_of(sentence, PHRASES["Say hello" if _is_coming("arrives") else "Say goodbye"])


func _words() -> Array:
	return EXACT_WORDS if _is_exact() else super()


func right_words() -> Array:
	return ["rule_words"] if _is_exact() else super()


# For the first customer after a new rule, the rule that's for them is marked.
func rulebook() -> Array[Dictionary]:
	var parts: Array[Dictionary] = Rules.rulebook()
	if _is_new_rule_for_them():
		for part: Dictionary in parts:
			for rule: Dictionary in part["rules"]:
				rule["is_marked"] = rule["detail"] == _wanted()[0]
	return parts


# Whether whoever is in front of you is the first one after a new rule, and it's one with words of
# its own.
func _is_new_rule_for_them() -> bool:
	return _is_serving() and Run.life["person"].get("is_first", false) and not _wanted().is_empty()


func read_rulebook() -> void:
	if _is_new_rule_for_them():
		Run.life["person"]["has_read"] = true


func tip() -> Dictionary:
	if _is_serving() and _is_going and not _other_ways.is_empty():
		return { "text": _other_ways, "says": "", "marks_phrases": true }
	if not _is_serving() or is_feedback() or Run.life["person"].is_empty():
		return {}
	if not _tutorial().is_empty():
		return { "text": _tutorial()["text"], "says": _tutorial()["says"], "marks_phrases": true }
	if _is_new_rule_for_them() and not Run.life["person"].get("has_read", false):
		return { "text": "Check the rulebook to see what to say.", "says": "" }
	return {}


func _tip_now() -> String:
	return "level_%d" % Rules.level()


func start_turn() -> void:
	_is_in_door = false
	_draw_now()


func can_talk() -> bool:
	return not _is_serving() or not Run.life["person"].is_empty()


func seconds_left() -> float:
	if not _is_serving():
		return 0
	var steps: int = Run.sentences_left() - (0 if Run.life["overtime"] else Run.LUNCH_SENTENCES)
	if Rules.is_before_break():
		steps -= Rules.steps_in_half()
	return steps * STEP - _since_step


func pass_time(seconds: float) -> void:
	if _stays():
		return
	var is_before_break: bool = Rules.is_before_break()
	_since_step += seconds
	while _is_serving() and _since_step >= STEP:
		_since_step -= STEP
		Run.use_sentence()
		if is_before_break and not Rules.is_before_break():
			_stop()
			stopped.emit()
			return
	if not _is_serving():
		_stop()
		went_on.emit()


# It's time for the break or the end of the shift. Whoever is still there goes on without a word
# from you.
func _stop() -> void:
	_since_step = 0
	_is_going = false
	_other_ways = ""
	Run.life["person"] = {}
	Run.save()
	_draw_now()


func finish_turn() -> void:
	_is_missed = false
	_other_ways = ""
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
	return _is_going or _is_missed


func opening() -> String:
	return what_is_next()


func what_is_next() -> String:
	return super() if can_talk() else ""


# For whoever has to hear certain words, only the game decides whether that's what you said.
# The LLM would let any thing you name count.
func understand(sentence: String, changes: Array) -> Array:
	if _is_exact():
		return [{ "node": "customer", "to": "rule_words" if _are_right_words(sentence) else "other_greeting" }]
	return changes


# The right words are never a mistake, however they're punctuated.
func forgives(sentence: String) -> bool:
	return _is_exact() and _are_right_words(sentence)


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
	if not was_right and Run.life["person"].get("is_first", false):
		Run.life["person"]["is_missed"] = true
		_is_missed = true
	else:
		if not _tutorial().is_empty():
			_other_ways = _tutorial()["others"]
			Run.drop_tip(_tip_now())
			Run.life["person"].erase("tutorial")
		Run.life["person"].erase("is_missed")
		_is_going = true
	Run.save()
	_draw_now()


func is_clock_stopped() -> bool:
	return _stays()


func _stays() -> bool:
	return Run.life["person"].get("is_missed", false) or not _tutorial().is_empty()


func _confusion() -> String:
	if not _tutorial().is_empty():
		return "The customer is still waiting."
	return "The customer looks confused." if Run.life["person"].get("is_first", false) else super()


# Never the same one twice in a row.
func _play_one_of(sounds: Array[AudioStream], player: AudioStreamPlayer) -> void:
	player.stream = sounds.filter(func(sound: AudioStream) -> bool: return sound != player.stream).pick_random()
	player.play()


func draw() -> void:
	var person: Dictionary = Run.life["person"]
	var is_alone: bool = person.is_empty()
	view_tall = SHELF_SIDE if looks_right() and not is_alone else DOOR_SIDE
	$Heimatlos.frame_coords = Vector2i(1 if Run.life["eyes"] == 100 else 0, 0 if is_alone else 1)
	_place($Heimatlos, ALONE_AT if is_alone else HEIMATLOS_AT, looks_right() and not is_alone)
	$Customer.visible = not is_alone
	if $Customer.visible:
		$Customer.show_person(person, Palette.shadow_in(walls))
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
