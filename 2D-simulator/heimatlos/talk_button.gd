extends Button
# The mic next to the box. The first tap starts listening. It stops by itself when you've
# finished talking, or with a second tap. What you said comes back as text.
# In voice mode it's a big round button instead, and it listens for as long as you hold it.

# What's going on now, like "Listening…".
signal changed(status: String)
signal heard(said: String)
# "problem" is "" if you let go before the mic was on.
signal failed(problem: String)
# See is_way_back.
signal went_back

# The big button waits in the middle of a light circle. While you hold it, it's as big as
# that circle, and it turns red when the mic is on.
const BIG_LIGHT: Color = Color("25171b")
const BIG_OFF: Color = Color("3a2521")   # while you can't talk
const BIG_READY: Color = Color("5f342a")
const BIG_LISTENING: Color = Color("d6483a")
const BIG_MIC: Color = Color("fbf0d2")
const BIG_MIC_OFF: Color = Color("7d6858")
# How big it is while it waits, as a part of the circle.
const WAITING_PART: float = 0.665
const GROW_TIME: float = 0.1625
const COLOR_TIME: float = 0.12
# Holding it for less time than this, in seconds, is only a tap by accident.
const SHORTEST_HOLD: float = 0.2
# The numbers in _draw_big() are for a circle that's this wide.
const BIG_SIZE: float = 168

# True from the tap until the text is there, or until it failed.
var is_talking: bool = false
var is_listening: bool = false
# False while the browser still asks whether the game can use the mic.
var has_started: bool = false
var held_since: float = 0   # in seconds
# The language you talk in, like "de".
var talk_language: String = ""
# What you'll probably say, see expected() in places/life_scene.gd.
var expected: PackedStringArray = []
# While this is false, you can't start talking.
var is_active: bool = true
# Whether it's the big button of voice mode.
var is_big: bool = false
# From 0, while the big button waits, to 1, while you hold it.
var grown: float = 0:
	set(new_grown):
		grown = new_grown
		queue_redraw()
var grows_to: float = 0
var face: Color = BIG_OFF:
	set(new_face):
		face = new_face
		queue_redraw()
var mic_color: Color = BIG_MIC_OFF
var _growing: Tween
var _coloring: Tween
# When you type a sentence in voice mode, a tap on the mic brings the big button back.
var is_way_back: bool = false


func _ready() -> void:
	pressed.connect(_on_pressed)
	button_down.connect(_on_hold)
	button_up.connect(_on_let_go)
	Mic.listening.connect(func() -> void: _show_talking("Listening…", true))
	Mic.recorded.connect(_on_recorded)
	Mic.failed.connect(_fail)


func _exit_tree() -> void:
	cancel()


func set_active(active: bool) -> void:
	is_active = active
	_update()


func set_big(big: bool) -> void:
	if big == is_big:
		return
	is_big = big
	_update()
	for tween: Tween in [_growing, _coloring]:   # it's there right away, and only changes from then on
		if tween != null:
			tween.custom_step(INF)


# Throws away what you've said so far. If it's already being transcribed, that request stops too.
func cancel() -> void:
	if is_talking:
		Mic.cancel()
		Llm.cancel()
		_stop()


# You've finished talking.
func stop() -> void:
	if is_listening:
		_show_talking("Transcribing…", false)
		Mic.stop()


func _start(silence: float) -> void:
	_show_talking("Waiting for the mic…", false)
	Mic.start(silence)


func _on_pressed() -> void:
	if is_big:
		return
	if is_way_back:
		went_back.emit()
	elif is_listening:
		stop()
	else:
		_start(Settings.silence)


func _on_hold() -> void:
	if is_big and not is_talking:
		held_since = Time.get_ticks_msec() / 1000.0
		_start(INF)   # you can take as long as you want to find the next word


# The first time, this is also what happens when the browser asks for the mic.
func _on_let_go() -> void:
	if not is_big or not is_talking:
		return
	var is_short: bool = Time.get_ticks_msec() / 1000.0 - held_since < SHORTEST_HOLD
	if is_listening and not is_short:
		stop()
	elif is_listening or not has_started:
		cancel()
		failed.emit("")


func _on_recorded(wav: String) -> void:
	_show_talking("Transcribing…", false)
	var reply: Dictionary = await Llm.transcribe(wav, talk_language, expected)
	if reply["error"].is_empty():
		_stop()
		heard.emit(reply["text"])
	else:
		_fail(reply["error"])


func _fail(problem: String) -> void:
	_stop()
	failed.emit(problem)


func _show_talking(status: String, now_listening: bool) -> void:
	is_talking = true
	is_listening = now_listening
	has_started = has_started or now_listening
	_update()
	changed.emit(status)


func _stop() -> void:
	is_talking = false
	is_listening = false
	has_started = false
	_update()


func _update() -> void:
	# Turning it off while you hold it would lose the moment when you let go.
	var is_held: bool = is_big and not has_started
	disabled = not is_listening and not is_held if is_talking else not is_active
	if is_big:
		_grow_to(1.0 if is_talking and not disabled else 0.0)
		_color(BIG_OFF if disabled else BIG_LISTENING if is_listening else BIG_READY)
	queue_redraw()


func _grow_to(end: float) -> void:
	if end == grows_to:
		return
	grows_to = end
	if _growing != null:
		_growing.kill()
	_growing = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_growing.tween_property(self, "grown", end, GROW_TIME)


func _color(new_face: Color) -> void:
	if _coloring != null:
		_coloring.kill()
	_coloring = create_tween().set_parallel()
	# It only turns red when it's done growing.
	var is_growing: bool = is_listening and _growing != null and _growing.is_running()
	var wait: float = GROW_TIME - _growing.get_total_elapsed_time() if is_growing else 0.0
	_coloring.tween_property(self, "face", new_face, COLOR_TIME).set_delay(wait)
	_coloring.tween_property(self, "mic_color", BIG_MIC_OFF if disabled else BIG_MIC, COLOR_TIME)


# The whole light circle counts, but not the corners around it.
func _has_point(point: Vector2) -> bool:
	if is_big:
		return point.distance_to(size / 2) <= size.x / 2
	return Rect2(Vector2.ZERO, size).has_point(point)


# A mic made of blocks, like the rest of the pixel art. While it listens, it's a red square
# that stops it.
func _draw() -> void:
	if is_big:
		_draw_big()
		return
	if is_listening:
		draw_rect(Rect2((size / 2 - Vector2(8, 8)).floor(), Vector2(16, 16)), TurnList.RED)
		return
	var color: Color = get_theme_color("font_disabled_color" if disabled else "font_color")
	var corner: Vector2 = (size / 2 - Vector2(7, 12)).floor()
	for part: Rect2 in [
		Rect2(2, 0, 3, 7),   # the mic
		Rect2(0, 4, 1, 4), Rect2(6, 4, 1, 4), Rect2(1, 8, 5, 1),   # the holder
		Rect2(3, 9, 1, 2), Rect2(1, 11, 5, 1),   # the stand
	]:
		draw_rect(Rect2(corner + part.position * 2, part.size * 2), color)


# This one is smooth, because it's too big for blocks.
func _draw_big() -> void:
	draw_set_transform(size / 2, 0, size / BIG_SIZE)
	var radius: float = BIG_SIZE / 2
	var circle: Rect2 = Rect2(Vector2.ONE * -radius, Vector2.ONE * BIG_SIZE)
	if grown < 1:
		_draw_round(self, circle, radius, BIG_LIGHT)
	draw_set_transform(size / 2, 0, size / BIG_SIZE * lerpf(WAITING_PART, 1, grown))
	_draw_round(self, circle, radius, face)
	draw_mic(self, mic_color)


# Voice on the page where you pick voice or text has the same one.
static func draw_mic(on: CanvasItem, color: Color) -> void:
	_draw_round(on, Rect2(-19, -54, 38, 66), 19, color)   # the mic
	on.draw_arc(Vector2(0, -7), 33, 0, PI, 48, color, 7, true)   # the holder
	for x: float in [-33.0, 33.0]:
		_draw_round(on, Rect2(x - 3.5, -15, 7, 11), 3, color)
	_draw_round(on, Rect2(-3.5, 24, 7, 22), 0, color)   # the stand
	_draw_round(on, Rect2(-21, 42, 42, 7), 3, color)


static func _draw_round(on: CanvasItem, rect: Rect2, radius: float, color: Color) -> void:
	var shape: StyleBoxFlat = StyleBoxFlat.new()
	shape.bg_color = color
	shape.set_corner_radius_all(roundi(radius))
	shape.corner_detail = 20
	on.draw_style_box(shape, rect)
