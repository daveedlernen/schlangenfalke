extends "res://heimatlos/places/work.gd"
# The greeter's work, inside the supermarket. The door is on the left and the shelves are
# on the right, so you can tell from where someone is and where they look whether they're
# coming in or leaving.

# Where things are, on a phone and on a wide screen.
const DOOR_AT: Array[Vector2] = [Vector2(0, 8), Vector2(-20, 8)]
const ARRIVES_AT: Array[int] = [4, -2]
const LEAVES_AT: Array[int] = [54, 61]
const FLOOR: int = 28   # where a person's picture starts, so that they stand on the floor
const PERSON_WIDTH: int = 19
# How many seconds Heimatlos is alone after Start, before the first customer.
const ALONE: float = 1.5

# The room, on a phone and on a wide screen.
@export var rooms: Array[Texture2D]
@export var from_the_front: Texture2D
# What you hear after the right and the wrong words.
@export var right_sounds: Array[AudioStream]
@export var wrong_sounds: Array[AudioStream]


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


func can_talk() -> bool:
	return not _is_serving() or not Run.life["person"].is_empty()


func right_of_you() -> float:
	return $Heimatlos.position.x + from_the_front.get_width()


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
	var size_now: int = 1 if wide else 0
	$Room.texture = rooms[size_now]
	$Door.position = DOOR_AT[size_now]
	var person: Dictionary = Run.life["person"]
	$Customer.visible = _is_serving() and not person.is_empty()
	if not $Customer.visible:
		$Heimatlos.texture = from_the_front
		$Heimatlos.flip_h = false
		return
	var is_leaving: bool = person["kind"] == "leaves"
	$Heimatlos.texture = greeter
	$Heimatlos.flip_h = not is_leaving
	$Customer.dress("side", person["look"], person.get("wears", []))
	_stand_at($Customer, LEAVES_AT[size_now] if is_leaving else ARRIVES_AT[size_now], is_leaving)


# In the pictures everyone looks to the left, so whoever goes to the right is turned around.
func _stand_at(someone: Node2D, x: int, to_the_left: bool) -> void:
	someone.scale.x = 1 if to_the_left else -1
	someone.position = Vector2(x if to_the_left else x + PERSON_WIDTH, FLOOR)
