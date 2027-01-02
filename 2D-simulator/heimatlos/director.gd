extends Node
# Runs the sequences. A sequence is a scripted part of a scene, like the end of a shift, and everything
# in it happens in a strict order. Each one is a function in the place it belongs to, and you read it
# from top to bottom:
#
#	func end_of_shift() -> void:
#		await director.read("Your shift is over.")
#		await director.show_pay(pay_out())
#		...
#
# run() starts one. What it's made of are the steps below, from read() on. Each step is over once you've
# hit Next, or whatever else it waits for, and only then comes the next line of the sequence. So every
# step that takes time has an "await" in front of it. The ones that don't are at the end of this file.
#
# Only this file knows whether a sequence is running and what it's waiting for, so the rest of the screen
# asks here, see allows(). But it doesn't know which one that is. When no sequence is running, you're free
# to do what you want in the scene.
#
# If you leave in the middle, a sequence just stops, because this is a part of the screen. You're back
# where you were saved then, and it starts over.

# What the current step was waiting for has happened.
signal _step_done

# What a step can wait for: Next, the strip with your money and health, only some time, something you
# say, the list with the phrases, a phrase you look up there, the arrow, something you tap in the picture,
# or the button in the popup.
enum For { NOTHING, NEXT, STRIP, TIME, WORDS, LIST, LOOKUP, ARROW, THING, START }

# In seconds: how long after the health is gone you read on. The strip already waits Status.AFTER
# before that.
const AFTER_HEALTH_LOSS: float = 0.5
# How long you see what you think.
const THINKING: float = 3
# How long you have for Next, until a tip tells you to hit it.
const PATIENCE: float = 10

@onready var screen: Control = get_parent()   # life_screen.gd
@onready var text: TurnList = $"../Text"
@onready var status: Control = $"../Status"
@onready var bubble: Control = $"../SpeechBubble"
@onready var phrase_menu: Control = $"../PhraseMenu"

var is_running: bool = false
var waits_for: For = For.NOTHING
# Whether the button at the bottom says Next. It also does while the strip moves, but then it doesn't
# work, so you don't miss anything when you were just about to hit it.
var shows_next: bool = false
# Help for what you have to do now, or {}, see tip() in places/life_scene.gd.
var tip: Dictionary = {}
# What you have to tap in the picture.
var thing: Node2D = null
# You can already type, but not send it yet.
var lets_type: bool = false
# What until_said() waits for, or {} for anything, whether you've just said it, and what you read then or
# otherwise.
var _wanted: Dictionary = {}
var _is_said: bool = false
var _right: String = ""
var _wrong: String = ""
# Which phrase you have to look up.
var _phrase: String = ""
# What the tip is, for one that can change once you've looked something up.
var _find_tip: Callable = Callable()
var _clock: Tween = null


func _ready() -> void:
	status.finished.connect(happened.bind(For.STRIP))
	phrase_menu.opened.connect(happened.bind(For.LIST))
	phrase_menu.looked_up.connect(func(phrase_name: String) -> void:
		if phrase_name == _phrase:
			happened(For.LOOKUP)
		elif waits_for == For.WORDS and _find_tip.is_valid():
			tip = _find_tip.call())


# If there's another one running, it's dropped.
func run(sequence: Callable) -> void:
	drop()
	is_running = true
	await sequence.call()
	# If it has taken you somewhere else, it's over once you see that place.
	if not screen.is_leaving and screen.is_inside_tree():
		drop()
		screen.refresh()


# Nothing that waits for a step goes on after this.
func drop() -> void:
	for waiting: Dictionary in _step_done.get_connections():
		_step_done.disconnect(waiting["callable"])
	_stop_clock()
	is_running = false
	waits_for = For.NOTHING
	shows_next = false
	lets_type = false
	tip = {}
	_is_said = false


# The screen says what has happened, and here it only matters if a step waits for that.
func happened(what: For) -> void:
	if what != waits_for:
		return
	waits_for = For.NOTHING
	lets_type = false
	_stop_clock()
	_step_done.emit()


# Whether something works now. While a sequence is running, only what it waits for does.
func allows(what: For) -> bool:
	return not is_running or waits_for == what or what == For.WORDS and lets_type


# You see Next, but have to wait until you can hit it.
func is_next_blocked() -> bool:
	return shows_next and waits_for != For.NEXT


# Whether you need the list with the phrases now.
func is_about_words() -> bool:
	return waits_for in [For.WORDS, For.LOOKUP]


# Where the arrows can take you, see ways() in places/life_scene.gd.
func ways() -> Array[int]:
	if not is_running:
		return screen.scene.ways()
	var result: Array[int] = []
	if waits_for == For.ARROW:
		result.append(1)
	return result


# You've said something that means all this. Returns what of it counts.
func sift(changes: Array) -> Array:
	if waits_for != For.WORDS or _wrong.is_empty():
		return changes
	return changes.filter(_is_wanted).slice(0, 1)


# And this is what you've really done with it.
func hear(done: Array) -> void:
	_is_said = waits_for == For.WORDS and (_wanted.is_empty() or done.any(_is_wanted))


func _is_wanted(change: Dictionary) -> bool:
	return change.get("node") == _wanted["node"] and change.get("to") == _wanted["to"]


# What you read about what you've just said, or "" if the place or the LLM knows that.
func line() -> String:
	if waits_for != For.WORDS:
		return ""
	return _right if _is_said else _wrong


# You've read that, and the turn is over.
func finish_turn() -> void:
	if _is_said:
		_is_said = false
		happened(For.WORDS)


func tap_on(tapped: Node2D) -> void:
	if tapped == thing:
		happened(For.THING)


func _wait_for(what: For, new_tip: Dictionary = {}) -> void:
	waits_for = what
	tip = new_tip
	screen.show_whether_you_can_send()
	await _step_done


# The same for anything but Next.
func _ask_for(what: For, new_tip: Dictionary) -> void:
	shows_next = false
	waits_for = what
	if not phrase_menu.is_open():   # an open list stays the way it is
		screen.refresh()
	await _wait_for(what, new_tip)


func _wait(seconds: float) -> void:
	_after(seconds, happened.bind(For.TIME))
	await _wait_for(For.TIME)


func _after(seconds: float, what: Callable) -> void:
	_stop_clock()
	_clock = create_tween()
	_clock.tween_interval(seconds)
	_clock.tween_callback(what)


func _stop_clock() -> void:
	if _clock != null:
		_clock.kill()


# The steps

# Shows a line and waits for Next. If you don't find that, there can be a tip after a while.
func read(new_line: String, late_tip: String = "") -> void:
	shows_next = true
	screen.show_line(new_line)
	if not late_tip.is_empty():
		_after(PATIENCE, func() -> void:
			tip = { "text": late_tip, "says": "", "needs": "next", "is_at_next": true })
	await next()


# Only waits for Next.
func next(new_tip: Dictionary = {}) -> void:
	if not shows_next:
		shows_next = true
		screen.refresh()
	await _wait_for(For.NEXT, new_tip)


# Heimatlos says it in a speech bubble, and it waits for Next. The bubble stays until you go.
func say(sentence: String) -> void:
	shows_next = true
	text.clear()
	text.new_turn()   # the list can't be laid out with nothing in it
	screen.refresh()
	bubble.say(sentence, true)
	await next()


# Shows a line for a moment.
func think(new_line: String) -> void:
	shows_next = false
	text.clear()
	screen.show_line(new_line)
	await _wait(THINKING)


# Waits until you tap something in the picture, one of the shortcuts() of a place.
func tap(new_thing: Node2D, new_tip: String) -> void:
	thing = new_thing
	await _ask_for(For.THING, { "text": new_tip, "says": "", "needs": "shortcut", "about": [thing] })


# Waits until you tap the arrow to the right.
func tap_arrow(new_tip: String) -> void:
	await _ask_for(For.ARROW, { "text": new_tip, "says": "", "needs": "arrow" })


# Waits until you've looked up a phrase in the list. What it's about stays bright.
func until_looked_up(phrase_name: String, new_tip: String, about: Array) -> void:
	_phrase = phrase_name
	await _ask_for(For.LOOKUP, { "text": new_tip, "says": "", "needs": "phrasebook", "about": about })


# Waits until you've said this, like { "node": "apple", "to": "eaten" }, one of the deeds() of a place.
# "right" is what you read then. With "wrong", nothing else counts, and that's what you read instead.
# Without them, you can also say anything else in the meantime, and it's the same as always.
func until_said(wanted: Dictionary, new_tip: Dictionary = {}, right: String = "", wrong: String = "") -> void:
	_wanted = wanted
	_right = right
	_wrong = wrong
	_is_said = false
	_find_tip = Callable()
	await _ask_for(For.WORDS, new_tip)


# Waits until you've said something, right or wrong. "find_tip" returns the tip, and it's asked again
# once you've looked up a phrase.
func until_you_talk(find_tip: Callable) -> void:
	_wanted = {}
	_right = ""
	_wrong = ""
	_is_said = false
	_find_tip = find_tip
	await _ask_for(For.WORDS, find_tip.call())


# Waits until you've opened the list with the phrases.
func until_list_is_open(new_tip: Dictionary) -> void:
	await _ask_for(For.LIST, new_tip)


# Shows a popup, see popup.gd, and waits until you hit the button in it.
func show_popup(about: Dictionary) -> void:
	shows_next = false
	lets_type = true
	screen.open_popup(about)
	await _wait_for(For.START)


# Nothing happens for a moment, but you can already type.
func wait(seconds: float) -> void:
	lets_type = true
	await _wait(seconds)


# You've just eaten something, and the strip shows that by itself. This waits until it's over.
func show_meal() -> void:
	shows_next = true
	screen.refresh()
	await _wait_for(For.STRIP)


# What you earned, as a list, and the money coming in on the strip. "pay" is what pay_out() in
# places/work.gd returns.
func show_pay(pay: Dictionary) -> void:
	text.add_sums(text.new_turn(), pay["rows"], pay["earned"])
	screen.refresh()
	status.show_earnings(pay["earned"])
	await _wait_for(For.STRIP)


# The health that a shift took.
func show_health_loss() -> void:
	status.show_health_loss()
	await _wait_for(For.STRIP)
	if not Run.is_over():
		await _wait(AFTER_HEALTH_LOSS)


# The steps that don't take any time

# Shows a line, and goes on right away.
func show(new_line: String) -> void:
	screen.show_line(new_line)


# The same, right below what you've just read.
func add(new_line: String) -> void:
	screen.add_line(new_line)


# Something happens around you. It doesn't need a sequence, and it doesn't stop what you're doing.
func news(new_line: String) -> void:
	screen.show_news(new_line)


# Until you know about your money, it isn't on the strip. Then it blinks before it stays.
func hide_money() -> void:
	status.has_money = false


func show_money() -> void:
	status.has_money = true


# Takes you there, or you read why not.
func go_to(place: String) -> void:
	var why_not: String = Run.why_not_go(place)
	if not why_not.is_empty():
		text.clear()
		screen.show_line(why_not)
		return
	Run.go(place)
	bubble.hide()
	screen.leave_place()


func go_to_work(job: String) -> void:
	if Run.why_not_go("work").is_empty():
		Run.life["job"] = job
	go_to("work")


func end_life() -> void:
	screen.day_over.emit()
