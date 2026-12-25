extends Control
# The strip that shows the day, the time, your money and how you're doing.

const EMPTY: Color = Color("3a2a1e")
const ENERGY: Color = Color("cf8f1c")
const FED: Color = Color("8a9a4a")
const HUNGRY: Color = Color("c0392b")
const HEALTH: Color = Color("4f9a62")
const PALE: Color = Color("e6cd94")
const GAP: float = 14
const MARGIN: float = 16

@onready var time: Label = $Time
@onready var money: Label = $Money
@onready var meters: Array[Label] = [$Energy, $Hunger, $Gesundheit]


func _ready() -> void:
	resized.connect(_place)


func show_life() -> void:
	if not Run.exists():
		return
	var life: Dictionary = Run.life
	time.text = "Day %d · %s" % [life["day"], Run.clock()]
	money.text = "$%d" % life["money"]
	queue_redraw()


func _place() -> void:
	time.position = Vector2(MARGIN, 9)
	money.position = Vector2(size.x - MARGIN - money.size.x, 9)
	for i: int in 3:
		meters[i].position = Vector2(_meter(i).position.x, 35)
	queue_redraw()


# Where the bar of one meter goes.
func _meter(i: int) -> Rect2:
	var width: float = (size.x - MARGIN * 2 - GAP * 2) / 3
	return Rect2(MARGIN + i * (width + GAP), 58, width, 8)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0f080b"))
	if not Run.exists():
		return
	var life: Dictionary = Run.life
	_draw_meter(0, life["energy"], Run.MAX_ENERGY, func(_i: int) -> Color: return ENERGY)
	# The evening still makes you hungrier, so red at bedtime means a hungry night.
	var fed: int = Run.HUNGRY - Run.BLOCK_HUNGER
	_draw_meter(1, life["hunger"], Run.MAX_HUNGER, func(i: int) -> Color: return FED if i < fed else HUNGRY)
	_draw_meter(2, life["health"], Run.MAX_HEALTH, func(_i: int) -> Color: return HEALTH)


func _draw_meter(which: int, value: int, highest: int, color_of: Callable) -> void:
	var bar: Rect2 = _meter(which)
	var step: float = (bar.size.x + 2) / highest
	for i: int in highest:
		var from: float = roundf(bar.position.x + i * step)
		var to: float = roundf(bar.position.x + (i + 1) * step) - 2
		draw_rect(Rect2(from, bar.position.y, to - from, bar.size.y), color_of.call(i) if i < value else EMPTY)
