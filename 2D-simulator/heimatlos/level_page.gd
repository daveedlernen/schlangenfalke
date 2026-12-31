extends Control
# The very first page of a new life: whether you know any German. A life with some German has more of
# it, and leaves more of what you say to you, see knows_german() in run.gd.

# You've picked one of them.
signal picked(knows_german: bool)

# Like Voice and Text in mode_page.gd.
const WIDTH: float = 342
const HEIGHT: float = 100
const GAP: float = 12

@onready var levels: Array[Button] = [$None, $Some]


func _ready() -> void:
	levels[0].pressed.connect(func() -> void: picked.emit(false))
	levels[1].pressed.connect(func() -> void: picked.emit(true))


func layout(_is_wide: bool) -> void:
	var corner: Vector2 = ((size - Vector2(WIDTH, HEIGHT * 2 + GAP)) / 2).round()
	for i: int in 2:
		levels[i].position = corner + Vector2(0, i * (HEIGHT + GAP))
		levels[i].size = Vector2(WIDTH, HEIGHT)
