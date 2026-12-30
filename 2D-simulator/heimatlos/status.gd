extends Control
# The strip that shows the day, the time, your money and how you're doing. Energy and hunger are
# only there while they're on in run.gd.
#
# A part of your Gesundheit that you lose blinks yellow before it's gone, and a new one blinks green
# before it stays. Everything changes in hard steps, like the pixel art.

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
# In seconds: how long you see it as it was, each step of the blinking, each dollar, and what
# comes after that. A lot of dollars go faster.
const BEFORE: float = 0.6
const BLINK: float = 0.2
const BLINKS: int = 3
const DOLLAR: float = 0.16
const ALL_DOLLARS: float = 2.5
const AFTER: float = 0.5

@onready var time: Label = $Time
@onready var money: Label = $Money
@onready var meters: Array[Label] = [$Energy, $Hunger, $Gesundheit]

# The part of your Gesundheit that blinks, or -1, and its color right now.
var blinking: int = -1
var blink_color: Color = EMPTY
# The dollars that aren't in the number yet.
var missing: int = 0
var _tween: Tween = null


func _ready() -> void:
	resized.connect(_place)


func show_life() -> void:
	if not Run.exists():
		return
	var life: Dictionary = Run.life
	time.text = "Day %d · %s" % [life["day"], Run.clock()]
	_show_money()
	queue_redraw()


func _show_money() -> void:
	money.text = "$%d" % (Run.life["money"] - Run.unpaid() - missing)


# The shift is over. You've already lost the Gesundheit, and have the money.
func show_shift(earned: int, lost_health: bool) -> void:
	_start()
	missing = earned
	if lost_health:
		_blink(Run.life["health"], HEALTH, LOST, EMPTY)
	var pause: float = minf(DOLLAR, ALL_DOLLARS / maxi(earned, 1))
	for i: int in earned:
		_tween.tween_interval(pause)
		_tween.tween_callback(func() -> void:
			missing -= 1
			if Run.exists():
				_show_money())
	_tween.tween_interval(AFTER)
	_tween.tween_callback(finished.emit)
	show_life()


# You've eaten, and already have the Gesundheit.
func show_new_health() -> void:
	_start()
	_blink(Run.life["health"] - 1, EMPTY, HEALTH, HEALTH)
	show_life()


# What was still moving is done right away.
func _start() -> void:
	if _tween != null:
		_tween.kill()
	missing = 0
	blinking = -1
	_tween = create_tween()


func _blink(which: int, before: Color, color: Color, after: Color) -> void:
	blinking = which
	blink_color = before
	_tween.tween_interval(BEFORE)
	for i: int in BLINKS:
		for step: Color in [color, EMPTY]:
			_tween.tween_callback(_show_blink.bind(step))
			_tween.tween_interval(BLINK)
	_tween.tween_callback(_show_blink.bind(after))


func _show_blink(color: Color) -> void:
	blink_color = color
	queue_redraw()


func _place() -> void:
	time.position = Vector2(MARGIN, 9)
	money.position = Vector2(size.x - MARGIN - money.size.x, 1)
	for i: int in 3:
		meters[i].visible = i in _shown()
		if meters[i].visible:
			meters[i].position = Vector2(_meter(i).position.x, 35)
	queue_redraw()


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
		draw_rect(Rect2(from, bar.position.y, to - from, bar.size.y), color_of.call(i) if i < value else EMPTY)
