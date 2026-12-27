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

# The parts of the store that are always on the screen. A wide screen shows all of it. A phone
# shows the side that Heimatlos looks at: the door or the shelves.
const ALL: Rect2 = Rect2(-2, 1, 100, 62)
const DOOR_SIDE: Rect2 = Rect2(2, 0, 65, 64)
const SHELF_SIDE: Rect2 = Rect2(31, 0, 65, 64)

# Where people stand. A person's picture starts here, on the left and at the top.
const FLOOR: int = 26   # so that their feet are on the floor
const ALONE_AT: int = 38
const HEIMATLOS_AT: int = 41
const ARRIVES_AT: int = 5
const LEAVES_AT: int = 70
# Where Heimatlos is in the picture. From the side it's without the hand that waves.
const FROM_THE_FRONT: Rect2 = Rect2(2, 0, 21, 32)
const FROM_THE_SIDE: Rect2 = Rect2(10, 0, 14, 32)

# How many real seconds the 24 minutes of a sentence take.
const STEP: float = Run.SHIFT_SECONDS / (Run.SENTENCES - Run.LUNCH_SENTENCES)
# How many seconds Heimatlos is alone after Start, before the first customer.
const ALONE: float = 1.5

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


func _init() -> void:
	super()
	view_wide = ALL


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
	if Run.life["person"].is_empty():
		return Rect2(Vector2(ALONE_AT, FLOOR) + FROM_THE_FRONT.position, FROM_THE_FRONT.size)
	var x: float = Person.WIDTH - FROM_THE_SIDE.end.x if looks_right() else FROM_THE_SIDE.position.x
	return Rect2(Vector2(HEIMATLOS_AT + x, FLOOR), FROM_THE_SIDE.size)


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
	var person: Dictionary = Run.life["person"]
	var is_alone: bool = person.is_empty()
	view_tall = SHELF_SIDE if looks_right() and not is_alone else DOOR_SIDE
	$Heimatlos.frame_coords = Vector2i(1 if Run.life["eyes"] == 100 else 0, 0 if is_alone else 1)
	_place($Heimatlos, ALONE_AT if is_alone else HEIMATLOS_AT, looks_right() and not is_alone)
	$Customer.visible = not is_alone
	if $Customer.visible:
		$Customer.show_person(person)
		_place($Customer, _where_they_are(), _is_coming("arrives"))
	$Door.texture = door_open if _is_in_door or (_is_going and _is_coming("leaves")) else door_shut


func _is_coming(kind: String) -> bool:
	return Run.life["person"].get("kind") == kind


# Whoever comes in goes on to the shelves, half out of the picture, and whoever leaves is in
# the door after that.
func _where_they_are() -> float:
	if _is_coming("arrives"):
		return edges.y - Person.WIDTH / 2.0 if _is_going else float(ARRIVES_AT)
	return ARRIVES_AT if _is_going else LEAVES_AT


# In the pictures everyone looks to the left, so whoever looks to the right is turned around.
func _place(someone: Node2D, x: float, to_the_right: bool) -> void:
	someone.scale.x = -1 if to_the_right else 1
	someone.position = Vector2(floorf(x) + (Person.WIDTH if to_the_right else 0), FLOOR)
