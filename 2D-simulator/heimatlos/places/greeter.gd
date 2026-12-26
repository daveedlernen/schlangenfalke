extends "res://heimatlos/places/work.gd"
# The greeter's work, inside the supermarket. The door is on the left and the shelves are
# on the right, so you can tell from where someone walks whether they're coming in or
# leaving. You also hear the door when someone comes in, but not when they leave.
#
# A shift takes two real minutes, and customers keep coming until it's over. So a sentence
# doesn't use up any time here. Instead, the clock goes 24 minutes further every 15 seconds.
#
# While the next customer comes, you still see the last one on their way out of the
# picture: "Customer" is the one in front of you, and "Gone" is the one before.

# Where things are, on a phone and on a wide screen.
const DOOR_AT: Array[Vector2] = [Vector2(0, 8), Vector2(-20, 8)]
const ARRIVES_AT: Array[int] = [4, -2]
const LEAVES_AT: Array[int] = [54, 61]
const FLOOR: int = 28   # where a person's picture starts, so that they stand on the floor
const PERSON_WIDTH: int = 19
const DOOR_WIDTH: int = 26

# How many seconds someone walks, how long the next one waits after the last one goes, and
# how long the door stays open behind someone who came in.
const WALK: float = 0.6
const WAIT: float = 0.4
const SHUT: float = 0.2

# How many real seconds the 24 minutes of a sentence take.
const STEP: float = Run.SHIFT_SECONDS / (Run.SENTENCES - Run.LUNCH_SENTENCES)
# How many seconds Heimatlos is alone after Start, before the first customer.
const ALONE: float = 1.5

# The room, on a phone and on a wide screen.
@export var rooms: Array[Texture2D]
@export var from_the_front: Texture2D
@export var door_shut: Texture2D
@export var door_open: Texture2D
# What you hear after the right and the wrong words.
@export var right_sounds: Array[AudioStream]
@export var wrong_sounds: Array[AudioStream]

# The customer before this one, like Run.life["person"], or {}.
var _gone: Dictionary = {}
# How many seconds ago that one went.
var _since: float = 0
# How many seconds ago the clock went further.
var _since_step: float = 0


func introduction() -> Dictionary:
	if not _is_serving():
		return {}
	return {
		"title": "Your shift as a greeter",
		"text": "You put on the red vest and stand at the door of the supermarket.\n"
				+ "Say hello to everyone who comes in, and goodbye to everyone who leaves.",
	}


# Heimatlos is alone until you hit Start, also when you come back to a saved life.
func _get_ready() -> void:
	Run.life["person"] = {}
	_draw_now()


func begin() -> void:
	get_tree().create_timer(ALONE).timeout.connect(_first_person)


func _first_person() -> void:
	_next_person()
	_draw_now()
	went_on.emit()


func _next_person() -> void:
	_gone = Run.life["person"]
	_since = 0
	super()


func _process(delta: float) -> void:
	var before: float = _since
	_since += delta
	if before > _time_until_next() + WALK + SHUT:
		return   # everyone is where they should be
	if _is_coming("arrives") and before <= _time_until_next() and _since > _time_until_next():
		$DoorSound.play()
	_place_people()


func can_talk() -> bool:
	return not _is_serving() or not Run.life["person"].is_empty()


func seconds_left() -> float:
	if not _is_serving():
		return 0
	var steps: int = Run.sentences_left() - (0 if Run.life["overtime"] else Run.LUNCH_SENTENCES)
	return steps * STEP - _since_step


func pass_time(seconds: float) -> void:
	_since_step += seconds
	while _is_serving() and _since_step >= STEP:
		_since_step -= STEP
		Run.use_sentence()
	if not _is_serving():
		_end_shift()


# Whoever is still there goes on without a word from you.
func _end_shift() -> void:
	_since_step = 0
	_gone = Run.life["person"]
	_since = 0
	Run.life["person"] = {}
	Run.save()
	_draw_now()
	went_on.emit()


func finish_turn() -> void:
	if _is_serving():
		_is_free = true
	super()


func where_you_are() -> Rect2:
	return Rect2($Heimatlos.position, from_the_front.get_size())


func looks_right() -> bool:
	return not _is_coming("arrives")


func has_speech_bubble() -> bool:
	return _is_serving()


func hides_stats() -> bool:
	return true


func opening() -> String:
	return what_is_next()


func what_is_next() -> String:
	return super() if can_talk() else ""


func apply(changes: Array) -> Dictionary:
	var was_serving: bool = _is_serving()
	var result: Dictionary = super(changes)
	if was_serving:
		_play_one_of(right_sounds if _was_right else wrong_sounds)
	return result


func apply_mistake() -> Dictionary:
	if _is_serving():
		_play_one_of(wrong_sounds)
	return super()


# Never the same one twice in a row.
func _play_one_of(sounds: Array[AudioStream]) -> void:
	$Sound.stream = sounds.filter(func(sound: AudioStream) -> bool: return sound != $Sound.stream).pick_random()
	$Sound.play()


func draw() -> void:
	$Room.texture = rooms[1 if wide else 0]
	$Door.position = DOOR_AT[1 if wide else 0]
	var person: Dictionary = Run.life["person"]
	$Heimatlos.texture = from_the_front if person.is_empty() else greeter
	$Heimatlos.flip_h = not looks_right()
	if not person.is_empty():
		$Customer.dress("side", person["look"], person.get("wears", []))
	if not _gone.is_empty():
		$Gone.dress("side", _gone["look"], _gone.get("wears", []))
	_place_people()


func _is_coming(kind: String) -> bool:
	return Run.life["person"].get("kind") == kind


# When the last one goes out through the door, the next one can only come in after that.
func _time_until_next() -> float:
	if _gone.is_empty():
		return 0
	return WALK if _gone["kind"] == "leaves" and _is_coming("arrives") else WAIT


# Where everyone is at this moment, and whether the door is open.
func _place_people() -> void:
	var size_now: int = 1 if wide else 0
	var door: float = DOOR_AT[size_now].x
	var came: float = (_since - _time_until_next()) / WALK
	$Customer.visible = not Run.life["person"].is_empty() and came > 0
	if _is_coming("arrives"):
		_walk($Customer, door, ARRIVES_AT[size_now], came)
	else:
		_walk($Customer, edges.y, LEAVES_AT[size_now], came)

	# The last one stays in the corner of your eye, half out of the picture. But if there's
	# nobody else, or someone needs the door, they're gone.
	var went: float = _since / WALK
	var has_left: bool = _gone.get("kind") == "leaves"
	var stays: bool = not Run.life["person"].is_empty() and not (has_left and _is_coming("arrives"))
	$Gone.visible = not _gone.is_empty() and (went < 1 or stays)
	if has_left:
		var outside: float = edges.x - PERSON_WIDTH / 2.0
		_walk($Gone, LEAVES_AT[size_now], outside if outside > door - DOOR_WIDTH / 2.0 else door, went)
	else:
		_walk($Gone, ARRIVES_AT[size_now], edges.y - PERSON_WIDTH / 2.0, went)

	var is_coming_in: bool = _is_coming("arrives") and came > 0 and came < 1 + SHUT / WALK
	var is_going_out: bool = $Gone.visible and has_left and $Gone.position.x < door + DOOR_WIDTH
	$Door.texture = door_open if is_coming_in or is_going_out else door_shut


# Someone who is this far (0 to 1) on the way from one place to the other. In the pictures
# everyone looks to the left, so whoever goes to the right is turned around.
func _walk(someone: Node2D, from: float, to: float, how_far: float) -> void:
	var x: float = floorf(lerpf(from, to, clampf(how_far, 0, 1)))
	var goes_right: bool = to > from
	var step: int = posmod(int(x) / 4, 2) if how_far > 0 and how_far < 1 else 0
	someone.scale.x = -1 if goes_right else 1
	someone.position = Vector2(x + PERSON_WIDTH if goes_right else x, FLOOR - step)
