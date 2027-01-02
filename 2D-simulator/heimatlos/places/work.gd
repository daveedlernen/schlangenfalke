extends LifeScene
# What every job has in common: a shift goes by in steps, and once it's over, you're paid. What you do
# there is in a file of its own for each job, like greeter.gd or waiter.gd.

# How many seconds the current one of the SHIFT_STEPS has been going on.
var _since_step: float = 0


func _ready() -> void:
	super()
	shift_over.connect(func() -> void: director.run(end_of_shift))


func _is_serving() -> bool:
	return Run.life["used"] < Run.SHIFT_STEPS


func seconds_left() -> float:
	return _steps_left() * _step() - _since_step if _is_serving() else 0.0


func _steps_left() -> int:
	return Run.SHIFT_STEPS - Run.life["used"]


# How many seconds each of the SHIFT_STEPS takes.
func _step() -> float:
	return Run.SHIFT_SECONDS / Run.SHIFT_STEPS


# Goes on to the next one if its time is up. Returns whether it was.
func _goes_to_next_step() -> bool:
	if not _is_serving() or _since_step < _step():
		return false
	_since_step -= _step()
	Run.use_step()
	return true


# The strip still shows your money and health from before, until you're paid. At the end of your life
# you don't hit Next after that. You see the health go right away, and that's all.
func end_of_shift() -> void:
	await director.read("Your shift is over.")
	await director.show_pay(pay_out())
	if Run.is_over():
		await director.show_health_loss()
		director.end_life()
		return
	await director.next()
	await director.show_health_loss()
	await director.read("Working reduces your health. Eat food to restore it.")
	await director.read(time_to_go())
	director.go_to(Run.next_places()[0])


# You're paid for the shift, and it takes health, see end_shift() in run.gd. Returns what you read about
# it: { "rows", "earned" }, see sum_list.gd.
func pay_out() -> Dictionary:
	return {}


func time_to_go() -> String:
	return "Time to go to the cafeteria." if Run.next_places()[0] == "cafeteria" else "Time to go shopping."
