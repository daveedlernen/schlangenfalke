extends "res://heimatlos/places/work.gd"
# The greeter's work, inside the supermarket. The door is on the left and the shelves are
# on the right, so you can tell from where someone stands whether they're coming in or
# leaving. You hear the footsteps of everyone who comes up to you, and also the door when
# someone comes in, but not when they leave.
#
# A shift takes two real minutes, and customers keep coming until it's over. So a sentence
# doesn't use up any time here. Instead, the clock goes 24 minutes further every 15 seconds.
#
# Every screen is a still picture. After the one with a customer in front of you comes one
# with the same customer going, and what they thought of your words. Then you go on to the
# next customer. The time doesn't wait for that.

# Where things are, on a phone and on a wide screen.
const DOOR_AT: Array[Vector2] = [Vector2(0, 8), Vector2(-20, 8)]
const IN_DOOR_AT: Array[int] = [4, -17]   # someone who has just come in
const ARRIVES_AT: Array[int] = [4, -2]
const LEAVES_AT: Array[int] = [54, 61]
const FLOOR: int = 28   # where a person's picture starts, so that they stand on the floor
const PERSON_WIDTH: int = 19
const DOOR_WIDTH: int = 26

# How many real seconds the 24 minutes of a sentence take.
const STEP: float = Run.SHIFT_SECONDS / (Run.SENTENCES - Run.LUNCH_SENTENCES)
# How many seconds Heimatlos is alone after Start, before the first customer.
const ALONE: float = 1.5

# The room, on a phone and on a wide screen.
@export var rooms: Array[Texture2D]
@export var from_the_front: Texture2D
@export var door_shut: Texture2D
@export var door_open: Texture2D
# What you hear when someone comes up to you, and after the right and the wrong words.
@export var footstep_sounds: Array[AudioStream]
@export var right_sounds: Array[AudioStream]
@export var wrong_sounds: Array[AudioStream]

# The customer has heard your words and is going.
var _is_going: bool = false
# Someone has just come in, and the door is still open.
var _is_in_door: bool = false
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
	_is_going = false
	super()
	_is_in_door = _is_coming("arrives")
	_play_one_of(footstep_sounds, $FootstepSound)
	if _is_in_door:
		$DoorSound.play()


func start_turn() -> void:
	_is_in_door = false
	_draw_now()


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
	_is_going = false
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


# After whoever is in front of you, or after whoever is going.
func looks_right() -> bool:
	return _is_coming("arrives") == _is_going


func has_speech_bubble() -> bool:
	return _is_serving()


func is_timed() -> bool:
	return _is_serving()


func is_feedback() -> bool:
	return _is_going


func opening() -> String:
	return what_is_next()


func what_is_next() -> String:
	return super() if can_talk() else ""


func apply(changes: Array) -> Dictionary:
	var was_serving: bool = _is_serving()
	var result: Dictionary = super(changes)
	if was_serving:
		_let_go(_was_right)
	return result


func apply_mistake() -> Dictionary:
	if _is_serving():
		_let_go(false)
	return super()


func _let_go(was_right: bool) -> void:
	_play_one_of(right_sounds if was_right else wrong_sounds, $Sound)
	_is_going = true
	Run.save()
	_draw_now()


# Never the same one twice in a row.
func _play_one_of(sounds: Array[AudioStream], player: AudioStreamPlayer) -> void:
	player.stream = sounds.filter(func(sound: AudioStream) -> bool: return sound != player.stream).pick_random()
	player.play()


func draw() -> void:
	$Room.texture = rooms[1 if wide else 0]
	$Door.position = DOOR_AT[1 if wide else 0]
	var person: Dictionary = Run.life["person"]
	$Heimatlos.texture = from_the_front if person.is_empty() else greeter
	$Heimatlos.flip_h = not looks_right()
	$Customer.visible = not person.is_empty()
	if $Customer.visible:
		$Customer.dress("side", person["look"], person.get("wears", []))
		_place_customer()
	$Door.texture = door_open if _is_in_door or (_is_going and _is_coming("leaves")) else door_shut


func _is_coming(kind: String) -> bool:
	return Run.life["person"].get("kind") == kind


func _place_customer() -> void:
	var size_now: int = 1 if wide else 0
	var x: float
	if _is_going:
		x = _where_they_go()
	elif _is_coming("arrives"):
		x = (IN_DOOR_AT if _is_in_door else ARRIVES_AT)[size_now]
	else:
		x = LEAVES_AT[size_now]
	_place($Customer, x, _is_coming("arrives"))


# Half out of the picture, or in the door if that's further in.
func _where_they_go() -> float:
	if _is_coming("arrives"):
		return edges.y - PERSON_WIDTH / 2.0
	var door: float = DOOR_AT[1 if wide else 0].x
	var outside: float = edges.x - PERSON_WIDTH / 2.0
	return outside if outside > door - DOOR_WIDTH / 2.0 else door


# In the pictures everyone looks to the left, so whoever goes to the right is turned around.
func _place(someone: Node2D, x: float, goes_right: bool) -> void:
	someone.scale.x = -1 if goes_right else 1
	someone.position = Vector2(floorf(x) + (PERSON_WIDTH if goes_right else 0), FLOOR)
