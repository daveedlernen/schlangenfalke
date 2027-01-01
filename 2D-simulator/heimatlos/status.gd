extends Control
# The strip that shows the day, the time, your money and how you're doing. Energy and hunger are
# only there while they're on in run.gd.
#
# A part of your health that you lose blinks yellow before it's gone, and a new one blinks green
# before it stays. Everything changes in hard steps, like the pixel art. You hear each of them
# start, every step of the money, and also the bite when you eat. The money also blinks when you see it
# for the first time ever.

# Nothing is moving anymore.
signal finished

const EMPTY: Color = Color("3a2a1e")
const ENERGY: Color = Color("cf8f1c")
const FED: Color = Color("8a9a4a")
const HUNGRY: Color = Color("c0392b")
const HEALTH: Color = Color("4f9a62")
const PALE: Color = Color("e6cd94")
const GAP: float = 14
const MARGIN: float = 16

const LOST: Color = Color("e3c12f")
# In seconds: how long you see it as it was, each step of the blinking, each step of the money,
# and what comes after that.
const BEFORE: float = 0.6
const BLINK: float = 0.2
const BLINKS: int = 3
const MONEY_STEP: float = 1.0 / 7
const AFTER: float = 0.5
# How many steps the money takes, however much it is. Only less than $7 takes a step for each dollar.
const MONEY_STEPS: int = 7

@export var bite_sounds: Array[AudioStream]

@onready var time: Label = $Time
@onready var money: Label = $Money
@onready var health: Label = $Health
@onready var meters: Array[Label] = [$Energy, $Hunger, health]
@onready var bars: Control = $Bars
@onready var bite: AudioStreamPlayer = $Bite
@onready var health_up: AudioStreamPlayer = $HealthUp
@onready var health_down: AudioStreamPlayer = $HealthDown
@onready var money_tick: AudioStreamPlayer = $MoneyTick

# The part of your health that blinks, or -1, and its color right now.
var blinking: int = -1
var blink_color: Color = EMPTY
# The dollars that aren't in the number yet.
var missing: int = 0
var _tween: Tween = null
var _money_tween: Tween = null
# Whether you see your money. When it's new, it blinks before it stays.
var has_money: bool = true:
	set(value):
		if value == has_money:
			return
		has_money = value
		if _money_tween != null:
			_money_tween.kill()
		money.hide()
		if has_money:
			_money_tween = create_tween()
			_money_tween.tween_interval(BEFORE)
			for i: int in BLINKS:
				_money_tween.tween_callback(money.show)
				_money_tween.tween_interval(BLINK)
				_money_tween.tween_callback(money.hide)
				_money_tween.tween_interval(BLINK)
			_money_tween.tween_callback(money.show)


func _ready() -> void:
	resized.connect(_place)
	bars.draw.connect(_draw_bars)


func show_life() -> void:
	if not Run.exists():
		return
	var life: Dictionary = Run.life
	time.text = "Day %d · %s" % [life["day"], Run.clock()]
	health.text = Run.health_name()
	_show_money()
	bars.queue_redraw()


func _show_money() -> void:
	money.text = "$%d" % (Run.life["money"] - Run.unpaid() - missing)


# The shift is over, and you see the money come in. If the shift cost you health, you've already lost
# it, but you still see it until show_health_loss().
func show_earnings(earned: int, lost_health: bool) -> void:
	_start()
	missing = earned
	if lost_health:
		blinking = Run.life["health"]
		blink_color = HEALTH
	_tween.tween_interval(BEFORE)
	var steps: int = mini(earned, MONEY_STEPS)
	for i: int in steps:
		_tween.tween_interval(MONEY_STEP)
		_tween.tween_callback(func() -> void:
			missing = earned - roundi(float(earned) * (i + 1) / steps)
			money_tick.play()
			if Run.exists():
				_show_money())
	_tween.tween_interval(AFTER)
	_tween.tween_callback(finished.emit)
	show_life()


# After that, the health that the shift took blinks yellow and is gone.
func show_health_loss() -> void:
	_start()
	_blink(Run.life["health"], HEALTH, LOST, EMPTY, health_down)
	_tween.tween_interval(AFTER)
	_tween.tween_callback(finished.emit)
	show_life()


# You've eaten. The bite comes after "wait" seconds, once whatever you still hear is over. If you got
# any health, you already have it, and it doesn't blink before the bite is over.
func show_meal(got_health: bool, wait: float) -> void:
	_start()
	bite.stream = bite_sounds.pick_random()
	if wait > 0:
		_tween.tween_interval(wait)
	_tween.tween_callback(bite.play)
	if got_health:
		_blink(Run.life["health"] - 1, EMPTY, HEALTH, HEALTH, health_up, maxf(BEFORE - wait, bite.stream.get_length()))
	_tween.tween_interval(AFTER)
	_tween.tween_callback(finished.emit)
	show_life()


# What was still moving is done right away.
func _start() -> void:
	if _tween != null:
		_tween.kill()
	missing = 0
	blinking = -1
	_tween = create_tween()


func _blink(which: int, before: Color, color: Color, after: Color, sound: AudioStreamPlayer, wait: float = BEFORE) -> void:
	blinking = which
	blink_color = before
	_tween.tween_interval(wait)
	_tween.tween_callback(sound.play)
	for i: int in BLINKS:
		for step: Color in [color, EMPTY]:
			_tween.tween_callback(_show_blink.bind(step))
			_tween.tween_interval(BLINK)
	_tween.tween_callback(_show_blink.bind(after))


func _show_blink(color: Color) -> void:
	blink_color = color
	bars.queue_redraw()


func _place() -> void:
	time.position = Vector2(MARGIN, 9)
	money.position = Vector2(size.x - MARGIN - money.size.x, 1)
	for i: int in 3:
		meters[i].visible = i in _shown()
		if meters[i].visible:
			meters[i].position = Vector2(_meter(i).position.x, 35)
	bars.queue_redraw()


func _shown() -> Array[int]:
	var result: Array[int] = []
	if Run.has_energy:
		result.append(0)
	if Run.has_hunger:
		result.append(1)
	result.append(2)
	return result


# Where the bar of one meter goes.
func _meter(i: int) -> Rect2:
	var count: int = _shown().size()
	var width: float = (size.x - MARGIN * 2 - GAP * (count - 1)) / count
	return Rect2(MARGIN + _shown().find(i) * (width + GAP), 58, width, 8)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0f080b"))


# They're on their own, so that they can stay bright while the rest is dark.
func _draw_bars() -> void:
	if not Run.exists():
		return
	var life: Dictionary = Run.life
	if Run.has_energy:
		_draw_meter(0, life["energy"], Run.MAX_ENERGY, func(_i: int) -> Color: return ENERGY)
	if Run.has_hunger:
		# The evening still makes you hungrier, so red at bedtime means a hungry night.
		var fed: int = Run.HUNGRY - Run.BLOCK_HUNGER
		_draw_meter(1, life["hunger"], Run.MAX_HUNGER, func(i: int) -> Color: return FED if i < fed else HUNGRY)
	var highest: int = maxi(life["health"], blinking + 1)
	_draw_meter(2, highest, Run.MAX_HEALTH, func(i: int) -> Color: return blink_color if i == blinking else HEALTH)


func _draw_meter(which: int, value: int, highest: int, color_of: Callable) -> void:
	var bar: Rect2 = _meter(which)
	var step: float = (bar.size.x + 2) / highest
	for i: int in highest:
		var from: float = roundf(bar.position.x + i * step)
		var to: float = roundf(bar.position.x + (i + 1) * step) - 2
		bars.draw_rect(Rect2(from, bar.position.y, to - from, bar.size.y), color_of.call(i) if i < value else EMPTY)
