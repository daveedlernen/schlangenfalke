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
# step has an "await" in front of it, apart from the last one, which takes you somewhere else.
#
# Only this file knows whether a sequence is running and what it's waiting for, so the rest of the screen
# asks here. But it doesn't know which one that is. When no sequence is running, you're free to do what
# you want in the scene.
#
# If you leave in the middle, a sequence just stops, because this is a part of the screen. You're back
# where you were saved then, and it starts over.

# What the current step was waiting for has happened.
signal _step_done

# What a step can wait for: Next, the strip with your money and health, or only some time.
enum For { NOTHING, NEXT, STRIP, TIME }

# In seconds: how long after the health is gone you read on. The strip already waits Status.AFTER
# before that.
const AFTER_HEALTH_LOSS: float = 0.5

@onready var screen: Control = get_parent()   # life_screen.gd
@onready var text: TurnList = $"../Text"
@onready var status: Control = $"../Status"

var is_running: bool = false
var waits_for: For = For.NOTHING
# Whether the button at the bottom says Next. It also does while the strip moves, but then it doesn't
# work, so you don't miss anything when you were just about to hit it.
var shows_next: bool = false
var _pause: Tween = null


func _ready() -> void:
	status.finished.connect(happened.bind(For.STRIP))


# If there's another one running, it's dropped.
func run(sequence: Callable) -> void:
	drop()
	is_running = true
	await sequence.call()
	if not screen.is_leaving:   # otherwise it's over once you see the next place
		drop()


# Nothing that waits for a step goes on after this.
func drop() -> void:
	for waiting: Dictionary in _step_done.get_connections():
		_step_done.disconnect(waiting["callable"])
	if _pause != null:
		_pause.kill()
	is_running = false
	waits_for = For.NOTHING
	shows_next = false


# The screen says what has happened, and here it only matters if a step waits for that.
func happened(what: For) -> void:
	if what != waits_for:
		return
	waits_for = For.NOTHING
	_step_done.emit()


# You see Next, but have to wait until you can hit it.
func is_next_blocked() -> bool:
	return shows_next and waits_for != For.NEXT


func _wait_for(what: For) -> void:
	waits_for = what
	screen.show_whether_you_can_send()
	await _step_done


func _wait(seconds: float) -> void:
	_pause = create_tween()
	_pause.tween_interval(seconds)
	_pause.tween_callback(happened.bind(For.TIME))
	await _wait_for(For.TIME)


# The steps

# Shows a line and waits for Next.
func read(line: String) -> void:
	shows_next = true
	screen.show_line(line)
	await next()


# Only waits for Next.
func next() -> void:
	shows_next = true
	await _wait_for(For.NEXT)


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


# Takes you there right away.
func go_to(place: String) -> void:
	Run.go(place)
	screen.leave_place()


# The same when your life is over.
func end_life() -> void:
	screen.day_over.emit()
