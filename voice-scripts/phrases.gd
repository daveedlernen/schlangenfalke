extends SceneTree
# Prints everything the phrase menu can have in it, as JSON, for record.py:
#   godot --headless --path 2D-simulator -s ../voice-scripts/phrases.gd
#
# It opens every place at every time of the day, with every food there is, and reads the list
# there, without the schedule. What else is switched off in run.gd isn't in it, and neither is the
# guard's work.

const PLACES: Array[String] = ["home", "work", "cafeteria", "store"]

var run: Node
# The name of each list, with the German in it and the file for each: { "Go to bed": { "Ich
# gehe schlafen.": "ich_gehe_schlafen", … }, … }
var lists: Dictionary = {}


func _init() -> void:
	# Run only exists once the first frame starts.
	_start.call_deferred()


func _start() -> void:
	await process_frame
	run = root.get_node("Run")
	run.saves = false
	run.has_schedule = false   # it would hide some of the places
	var food: GDScript = load("res://heimatlos/food.gd")
	var foods: Array = food.ALL.keys()
	run.new_life("nonbinary", "greeter", true)
	run.life["money"] = 100
	run.life["shifts"] = 100   # so that the greeter has every rule
	run.life["fridge"] = _one_of_each(foods)
	run.life["pan"] = _one_of_each(foods.filter(food.is_raw))
	run.life["basket"] = { foods[0]: 1 }
	for block: int in run.EVENING + 1:
		run.life["block"] = block
		for place: String in PLACES:
			run.life["place"] = place
			for is_later: bool in [false, true]:   # the fridge is open, and you've had your soup
				run.life["fridge_open"] = is_later
				run.life["today"]["soup"] = is_later
				_read()
	run.life["place"] = "cafeteria"
	run.life["block"] = run.MIDDAY
	for day: int in range(1, load("res://heimatlos/places/cafeteria.gd").QUESTIONS.size() + 1):
		run.life["day"] = day
		_read()
	run.life["place"] = "work"
	for item: String in load("res://heimatlos/rules.gd").ITEMS:
		run.life["rules"]["item"] = item
		_read()
	print(JSON.stringify({ "model": root.get_node("Llm").VOICE_MODEL, "lists": lists }, "", false))
	quit()


func _one_of_each(items: Array) -> Dictionary:
	var result: Dictionary = {}
	for item: String in items:
		result[item] = 1
	return result


func _read() -> void:
	# LifeScene itself needs Run, which doesn't exist yet when this file is read.
	var voices: GDScript = load("res://heimatlos/voices.gd")
	var place: Node = load(load("res://heimatlos/places/life_scene.gd").file_now()).instantiate()
	root.add_child(place)
	for phrase: Dictionary in place.phrases():
		var files: Dictionary = lists.get_or_add(phrase["name"], {})
		for german: String in phrase["says"]:
			files[german] = voices.file_name(german)
	place.free()
