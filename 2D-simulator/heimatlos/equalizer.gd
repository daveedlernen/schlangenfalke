extends Control
# The squares next to the big button in voice mode, which show that the mic hears you. Every
# row is a pitch, with the high ones at the top, and it fills up from the left when that
# pitch gets louder.

const ROWS: int = 6
const COLUMNS: int = 3
const SQUARE: Vector2 = Vector2(5, 5)
const STEP: Vector2 = Vector2(13, 19)   # from one square to the next
const FULL_SIZE: Vector2 = STEP * Vector2(COLUMNS - 1, ROWS - 1) + SQUARE
const LIT: Color = Color("fbf0d2")
const UNLIT: Color = Color("38262a")
# How long a square takes to light up and to go out, in seconds.
const ATTACK: float = 0.08
const DECAY: float = 0.08

# How long a row waits between one square and the next on its way down.
const FALL: float = 0.085
# How often the mic listens, see watchPitches() in mic.gd.
const LISTENS_EVERY: float = 0.05

# How loud every row is, from the top, like "001232". See mic.gd.
var pitches: String = ""
# How many squares are lit in every row. It goes up right away, and down one by one.
var lit: PackedInt32Array = []
# How long every row has been waiting for its next square to go out.
var waited: PackedFloat32Array = []
# How far each square has lit up, from 0 to 1, row by row.
var glow: PackedFloat32Array = []


func _ready() -> void:
	size = FULL_SIZE
	lit.resize(ROWS)
	waited.resize(ROWS)
	glow.resize(ROWS * COLUMNS)
	set_process(false)
	Mic.pitches_changed.connect(show_pitches)


# "" turns all of them off at once.
func show_pitches(new_pitches: String) -> void:
	if new_pitches == pitches:
		return
	pitches = new_pitches
	for row: int in ROWS:
		var heard: int = pitches.substr(row, 1).to_int()
		if heard >= lit[row] or pitches.is_empty():
			lit[row] = heard
	set_process(true)


# Only runs until every square is where it should be.
func _process(delta: float) -> void:
	var is_done: bool = true
	for row: int in ROWS:
		if lit[row] > pitches.substr(row, 1).to_int():
			waited[row] += delta
			if waited[row] >= FALL - delta / 2:   # the nearest frame
				waited[row] -= FALL
				lit[row] -= 1
			is_done = false
		else:
			waited[row] = LISTENS_EVERY   # when it gets quiet, that was sometime since the last time
		for column: int in COLUMNS:
			var i: int = row * COLUMNS + column
			var goal: float = 1.0 if column < lit[row] else 0.0
			glow[i] = move_toward(glow[i], goal, delta / (ATTACK if goal == 1 else DECAY))
			is_done = is_done and glow[i] == goal
	set_process(not is_done)
	queue_redraw()


func _draw() -> void:
	for row: int in ROWS:
		for column: int in COLUMNS:
			var color: Color = UNLIT.lerp(LIT, smoothstep(0, 1, glow[row * COLUMNS + column]))
			draw_rect(Rect2(STEP * Vector2(column, row), SQUARE), color)
