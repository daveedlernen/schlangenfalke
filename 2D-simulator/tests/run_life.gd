extends SceneTree
# Checks the rules of a life, and plays whole lives, without the LLM:
#   godot --headless --path 2D-simulator -s tests/run_life.gd
#
# With LIVES=200 in the environment it also plays that many lives for each kind of
# player, and prints how long they last. That's for trying out other numbers in run.gd.
# PACE=8 lets them take 8 seconds for each customer as a greeter.

const FAKE_LLM: String = """extends "res://shared/llm.gd"
var means: Array = []
var correction: String = ""

func check_sentence(_sentence: String, _before: PackedStringArray, _scene: BaseScene) -> Dictionary:
	return { "error": "", "correction": correction, "why": "", "set_node": means }

func write_text(_sentence: String, _had_mistake: bool, _result: Dictionary, _scene: BaseScene) -> Dictionary:
	return { "error": "", "text": "Written." }
"""
const ALL_TIPS: PackedStringArray = ["kitchen", "level_1", "level_2", "level_3", "level_4"]

var run: Node
var place: Node = null
var total: int = 0
var wrong: int = 0
var director: StandIn = StandIn.new()

# How the player types: how often a sentence is right, and how often right after a
# correction.
var skill: float = 1.0
var skill_after: float = 1.0
# How many seconds a customer takes the greeter. With 15 there are 8 in a shift,
# and 4 in one with levels 1 and 2.
var pace: float = 15


# Stands in for director.gd. It writes down every step of the last sequence and goes on by itself, so a
# sequence is over right away. Only it doesn't take you anywhere, see _go_on().
class StandIn extends Node:
	var steps: Array = []
	var goes_to: String = ""
	var place: Node = null   # where the sequence is
	var is_running: bool = false

	func run(sequence: Callable) -> void:
		steps = []
		goes_to = ""
		is_running = true
		sequence.call()
		is_running = false

	func show_popup(about: Dictionary) -> void:
		steps.append("popup: " + about["title"])

	func wait(_seconds: float) -> void:
		steps.append("a moment")

	func until_list_is_open(tip: Dictionary) -> void:
		steps.append("open the list: " + tip["text"])

	# Right at the first try.
	func until_you_talk(find_tip: Callable) -> void:
		var tip: Dictionary = find_tip.call()
		steps.append("say anything" if tip.is_empty() else ("say it: %s %s" % [tip["text"], tip["says"]]).strip_edges())
		place.start_turn()
		place.apply([{ "node": "customer", "to": place.right_words()[-1] }])

	func show(line: String) -> void:
		steps.append(line)

	func add(line: String) -> void:
		steps.append(line)

	func news(line: String) -> void:
		steps.append(line)

	func read(line: String, _late_tip: String = "") -> void:
		steps.append(line)

	func next(tip: Dictionary = {}) -> void:
		steps.append("Next" if tip.is_empty() else "Next: " + tip["text"])

	func say(sentence: String) -> void:
		steps.append("Heimatlos says: " + sentence)

	func think(line: String) -> void:
		steps.append("Heimatlos thinks: " + line)

	func tap(thing: Node2D, tip: String) -> void:
		steps.append("tap %s: %s" % [thing.name, tip])

	func tap_arrow(tip: String) -> void:
		steps.append("the arrow: " + tip)
		place.move(1)

	func until_looked_up(phrase_name: String, tip: String, _about: Array) -> void:
		steps.append("look up %s: %s" % [phrase_name, tip])

	func until_said(wanted: Dictionary, tip: Dictionary = {}, right: String = "", _wrong: String = "") -> void:
		steps.append("say it: %s %s" % [tip["text"], tip["says"]] if tip.has("text") else "say it: %s %s" % [wanted["node"], wanted["to"]])
		place.apply([wanted])
		if not right.is_empty():
			steps.append(right)

	func show_meal() -> void:
		steps.append("the meal")

	func hide_money() -> void:
		steps.append("you don't see your money yet")

	func show_money() -> void:
		steps.append("now you see it")

	func show_pay(pay: Dictionary) -> void:
		steps.append(pay)

	func show_health_loss() -> void:
		steps.append("the health is gone")

	func go_to(where: String) -> void:
		goes_to = where

	func go_to_work(_job: String) -> void:
		goes_to = "work"

	func is_about_words() -> bool:
		return false

	func end_life() -> void:
		steps.append("the life is over")


func _init() -> void:
	# Run only exists once the first frame starts.
	_start.call_deferred()


func _start() -> void:
	await process_frame
	run = root.get_node("Run")
	run.saves = false
	# The tutorials have a test of their own, and are over for all the others.
	run.repeats_tips = false
	run.lists_all_phrases = true
	root.get_node("Settings").tips = ALL_TIPS
	_test_health()
	await _test_strip()
	await _test_end_of_shift()
	await _test_director()
	await _test_first_morning()
	await _test_lunch_on_screen()
	_test_schedule()
	_test_second_shift()
	_test_lives()
	_test_food()
	_test_work()
	_test_greeter()
	_test_waiter()
	_test_waiter_round()
	_test_waiter_mistakes()
	_test_waiter_poses()
	_test_waiter_shift()
	_test_waiter_levels()
	_test_waiter_wrong_table()
	await _test_waiter_on_screen()
	await _test_waiter_shift_on_screen()
	_test_rules()
	_test_levels()
	_test_tips()
	await _test_tutorials_on_screen()
	_test_kitchen()
	_test_foyer()
	_test_lunch()
	await _test_highlights()
	_test_clothes()
	_test_debug()
	_test_sounds()
	_test_typewriters()
	_test_menu()
	_test_settings()
	_test_store()
	_test_rooms()
	_test_night()
	_test_pictures()
	_test_people()
	_test_colors()
	_test_phrases()
	_test_saying_phrases()
	_test_saving()
	_test_accents()
	_test_key_terms()
	if OS.has_environment("PACE"):
		pace = OS.get_environment("PACE").to_float()
	if OS.has_environment("LIVES"):
		_try_players(OS.get_environment("LIVES").to_int())
	if place != null:
		place.free()
	director.free()
	print("\n%d of %d right" % [total - wrong, total])
	quit(1 if wrong > 0 else 0)


# For what's rolled by chance.
func _check_near(what: String, is_now: float, should_be: float) -> void:
	_check(what, absf(is_now - should_be) < 4 * sqrt(should_be), true)


func _check(what: String, is_now: Variant, should_be: Variant) -> void:
	total += 1
	if is_now == should_be:
		print("ok     " + what)
	else:
		wrong += 1
		print("WRONG  %s\n       is %s and should be %s" % [what, is_now, should_be])


# Playing

func _new_life(stipend: bool = true, job: String = "greeter") -> void:
	run.new_life("nonbinary", job, stipend)
	_open_place()


func _open_place() -> void:
	if place != null:
		place.free()
		place = null
	if run.life["place"] != "bed":
		# LifeScene itself needs Run, which doesn't exist yet when this file is read.
		place = load(load("res://heimatlos/places/life_scene.gd").file_now()).instantiate()
		place.director = director
		director.place = place
		root.add_child(place)
		if _is_at("work"):
			place.arrive()   # the stand-in goes on until someone is there


# Goes on to the next time the day takes you there, past everything in between.
func _skip_to(where: String) -> void:
	run.go(run.next_places()[0])
	while not _is_at(where):
		run.go(run.next_places()[0])
	_open_place()


func _customer(kind: String) -> Dictionary:
	return { "kind": kind, "wears": ["beanie"], "eyes": 100, "bone": [-5, 0], "scene": "" }


# A sentence without a mistake. Returns why it wasn't possible, or "".
func _do(node: String, to: String) -> String:
	var before: String = run.life["place"]
	if to.begins_with("goes_") and before in ["work", "cafeteria"]:
		_go_on()
		return ""
	var result: Dictionary = place.apply([{ "node": node, "to": to }])
	place.finish_turn()
	if run.life["place"] != before:
		_open_place()
	return result["refused"]


# Takes you on to where the last sequence goes. In the cafeteria you have lunch first.
func _go_on() -> void:
	if _is_at("cafeteria"):
		place.arrive()
	run.go(director.goes_to)
	place.finish_turn()
	_open_place()


func _make_mistake() -> void:
	place.apply_mistake()
	place.finish_turn()


# Tries until the sentence is right.
func _try(node: String, to: String) -> void:
	var chance: float = skill
	while randf() >= chance:
		_make_mistake()
		chance = skill_after
	_do(node, to)


func _is_at(where: String) -> bool:
	return run.life["place"] == where


# What the customer in front of you needs.
func _serve() -> void:
	# These players don't try again with the first customer after a new rule, or the ones who
	# never get it right would stand there forever.
	run.life["person"].erase("is_first")
	if randf() < skill:
		var expected: Array = place.right_words()
		_do("customer", "good_day" if "good_day" in expected else expected[0])
	else:
		_make_mistake()
	place.pass_time(pace)


# One day of a player who eats as soon as it does something for their health. Returns the days they
# lived if a shift was the end of it, and otherwise 0.
func _play_day() -> int:
	_eat()
	for next: String in ["cafeteria", "store"]:
		_do("player", "goes_work")
		_do_shift()
		if run.is_over():
			return run.end_life()
		_do("player", "goes_" + next)
	_shop()
	_eat()
	_do("player", "goes_bed")
	run.sleep()
	_open_place()
	return 0


func _eat() -> void:
	while run.life["health"] < run.MAX_HEALTH and not run.life["fridge"].is_empty():
		var item: String = run.life["fridge"].keys()[0]
		if Food.is_raw(item):
			_try(item, "cooked")
		_try(item, "eaten")


# Buys the cheapest food, until it's enough to be healthy again.
func _shop() -> void:
	var stock: Array = run.life["stock"].duplicate()
	stock.sort_custom(func(a: String, b: String) -> bool: return run.price(a) < run.price(b))
	while run.life["health"] + _count(run.life["fridge"]) + _count(run.life["basket"]) < run.MAX_HEALTH:
		if run.basket_total() + run.price(stock[0]) > run.life["money"]:
			break
		_try(stock[0], "in_basket")
	_do("player", "goes_home")


func _count(food: Dictionary) -> int:
	return food.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0)


func _play_life(stipend: bool, most_days: int = 60) -> int:
	_new_life(stipend)
	for day: int in most_days:
		var days: int = _play_day()
		if days > 0:
			return days
	return most_days


# The tests

func _list_of_places() -> Array:
	return _list().filter(func(phrase: String) -> bool: return phrase.begins_with("Go "))


# A shift takes 1, and eating gives 1.
func _test_health() -> void:
	_new_life()
	_check("you start with 4", run.life["health"], 4)
	_do("apple", "eaten")
	_check("the apple gives 1", run.life["health"], 5)
	_do("player", "goes_work")
	for i: int in 3:
		run.life["person"] = _customer("arrives")
		_do("customer", "hello")
	_check("the pay doesn't show yet", [run.life["money"], run.unpaid()], [5, 3])
	place.pass_time(30)
	_check("a new rule isn't the end of the shift", [run.life["health"], run.unpaid(), director.steps[0]], [5, 3, "popup: A new rule"])
	place.pass_time(30)
	_check("the shift takes 1, and the pay is there", [run.life["health"], run.life["money"], run.unpaid()], [4, 5, 0])
	_check("the end of a shift", director.steps, [
		"Your shift is over.",
		{ "rows": [{ "name": "Customers greeted", "count": 3, "earned": 3 }], "earned": 3 },
		"Next",
		"the health is gone",
		"Working reduces your health. Eat food to restore it.",
		"Time to go to the cafeteria.",
	])
	_check("and then you go there", director.goes_to, "cafeteria")
	_do("player", "goes_cafeteria")
	_do("soup", "ordered")
	_check("the soup gives 1", run.life["health"], 5)
	run.life["health"] = 5
	run.life["fridge"] = { "apple": 1 }
	run.eat("apple")
	_check("5 is the most", run.life["health"], 5)
	run.sleep()
	_check("a night takes nothing", run.life["health"], 5)

	_new_life()
	run.life["day"] = 4
	run.life["health"] = 1
	_do("player", "goes_work")
	for i: int in 2:
		place.pass_time(30)
	_check("the end of a shift that's also the end of your life, without any customer", [director.steps, director.goes_to], [[
		"Your shift is over.",
		{ "rows": [{ "name": "Customers greeted", "count": 0, "earned": 0 }], "earned": 0 },
		"the health is gone",
		"the life is over",
	], ""])
	_check("at 0 your life is over, and you can't say anything", [run.is_over(), place.can_talk()], [true, false])
	_check("it was that many days", [run.end_life(), run.exists()], [4, false])


# What the strip shows while a shift ends and after you've eaten.
func _test_strip() -> void:
	_new_life()
	run.life["money"] = 8
	run.life["health"] = 3
	var strip: Control = load("res://heimatlos/status.tscn").instantiate()
	root.add_child(strip)
	strip.size = Vector2(390, 78)
	Engine.time_scale = 2
	strip.show_earnings(7)
	_check("first it's as it was", [strip.money.text, strip.blinking, strip.blink_color], ["$1", 3, strip.HEALTH])
	var colors: Array = []
	while strip._tween.is_running():
		if colors.is_empty() or colors[-1] != strip.blink_color:
			colors.append(strip.blink_color)
		await process_frame
	_check("the money comes in, and the health is still there", [strip.money.text, colors, strip.blinking, strip.blink_color], ["$8", [strip.HEALTH], 3, strip.HEALTH])
	strip.show_health_loss()
	colors = []
	while strip._tween.is_running():
		if colors.is_empty() or colors[-1] != strip.blink_color:
			colors.append(strip.blink_color)
		await process_frame
	_check("then it blinks yellow and is gone", colors, [strip.HEALTH, strip.LOST, strip.EMPTY, strip.LOST, strip.EMPTY, strip.LOST, strip.EMPTY])
	_check("and the money stays", strip.money.text, "$8")
	strip.show_meal(true, 0)
	await create_timer(3).timeout
	_check("a new part blinks and stays", [strip.blinking, strip.blink_color], [2, strip.HEALTH])
	Engine.time_scale = 1
	strip.free()


# On the real screen, the end of a greeter's shift is one step after the other: that it's over, what you
# earned, what it cost your health and why, and where to go. Each step waits for Next, or for the strip.
func _test_end_of_shift() -> void:
	Engine.time_scale = 4
	for case: String in ["health", "last"]:
		_new_life()
		_do("apple", "eaten")
		_do("player", "goes_work")
		run.life["used"] = 4   # the second half of the first shift
		run.life["health"] = 1 if case == "last" else 4
		run.life["unpaid"] = 3
		run.life["greeted"] = 3
		place.free()
		place = null
		var screen: Control = load("res://heimatlos/life_screen.tscn").instantiate()
		root.add_child(screen)
		screen.layout(true)
		var days_over: Array = []
		screen.day_over.connect(func() -> void: days_over.append(true))
		screen.popup.hide()
		screen.popup.started.emit()
		await _wait_for_customer()
		var money: String = screen.status.money.text
		var name: String = "the end of a shift (%s): " % case
		screen.scene.pass_time(30)
		_check(name + "first you read that it's over, and can hit Next", [_last_read(screen), screen.send_button.text, screen.send_button.disabled],
			["Your shift is over.", "Next", false])
		_check(name + "you aren't paid yet, and the strip is as it was", [run.unpaid(), run.life["health"], screen.status.money.text], [3, 1 if case == "last" else 4, money])
		screen._send()
		_check(name + "Next brings what you earned, and the money comes in", [_last_read(screen), run.unpaid(), screen.send_button.text, screen.send_button.disabled], ["sums", 0, "Next", true])
		screen._send()
		_check(name + "Next doesn't work while it does", _last_read(screen), "sums")
		while screen.send_button.disabled and days_over.is_empty():
			await process_frame
		if case == "last":
			_check(name + "at the end of your life the health goes right away, without Next, and the day is over",
				[screen.send_button.disabled, run.life["health"], days_over, _last_read(screen)], [true, 0, [true], "sums"])
		else:
			_check(name + "then you can hit Next", screen.send_button.disabled, false)
			screen._send()
			_check(name + "Next brings the health loss", [screen.send_button.text, screen.send_button.disabled, _last_read(screen)], ["Next", true, "sums"])
			while screen.send_button.disabled:
				await process_frame
			_check(name + "and why", [_last_read(screen), screen.send_button.disabled], ["Working reduces your health. Eat food to restore it.", false])
			screen._send()
			_check(name + "then it's time to go", [_last_read(screen), screen.send_button.text, screen.send_button.disabled], ["Time to go to the cafeteria.", "Next", false])
			screen._send()
			_check(name + "and Next goes there", run.life["place"], "cafeteria")
			var says: Dictionary = {}
			while screen.is_leaving:
				says[[screen.scene.is_left(), screen.send_button.text]] = true
				await process_frame
			_check(name + "it says Next until you see the next place, and that's it", [says.keys(), _last_read(screen).left(14)], [[[true, "Next"], [false, "Send"]], "Everyone sits "])
		await process_frame
		screen.free()
	Engine.time_scale = 1
	_new_life()


# On the real screen: one sequence at a time, and nothing is left of it once it's over or you've gone.
func _test_director() -> void:
	_new_life()
	place.free()
	place = null
	var screen: Control = load("res://heimatlos/life_screen.tscn").instantiate()
	root.add_child(screen)
	screen.layout(true)
	var done: Array = []
	var sequence: Callable = func(name: String) -> void:
		await screen.director.read(name + " 1")
		done.append(name + " 1")
		await screen.director.read(name + " 2")
		done.append(name + " 2")
	_check("the director: you're free before a sequence", [screen.director.is_running, screen.send_button.text], [false, "Send"])
	screen.director.run(sequence.bind("first"))
	_check("the director: then there's a line to read, and Next", [screen.director.is_running, _last_read(screen), screen.send_button.text, screen._can_type(), screen._can_move()], [true, "first 1", "Next", false, false])
	screen.director.happened(screen.director.For.STRIP)
	_check("the director: something it doesn't wait for changes nothing", _last_read(screen), "first 1")
	screen._send()
	_check("the director: Next brings the next line", [done, _last_read(screen)], [["first 1"], "first 2"])
	screen.director.run(sequence.bind("second"))
	_check("the director: another sequence drops this one", _last_read(screen), "second 1")
	screen._send()
	screen._send()
	_check("the director: and only that goes on", done, ["first 1", "second 1", "second 2"])
	_check("the director: when it's over you're free again", [screen.director.is_running, screen._can_type()], [false, true])
	screen.director.run(sequence.bind("third"))
	screen.free()
	await process_frame
	_check("the director: if you leave in the middle, nothing goes on", done.size(), 3)
	_new_life()


# What the last turn on the screen starts with, or "sums" for what you earned.
func _last_read(screen: Control) -> String:
	var turn: Node = screen.text.turns.get_child(-1)
	if turn.get_child_count() == 0:
		return ""
	var first: Node = turn.get_child(0)
	return first.text if first is RichTextLabel else "sums"


# Every day is the same, and the clock only goes on with the scene.
func _test_schedule() -> void:
	var name: String = "the schedule: "
	_new_life()
	_check(name + "you can't go anywhere but to work", _do("player", "goes_store"), "You can't go there now.")
	_check(name + "the cat only comes in the evening", _do("cat", "has_company"), "The cat isn't here. It only comes in the evening.")
	for i: int in 30:
		_make_mistake()
	var steps: Array = []
	run.life["day"] = 2   # the first day is in _test_second_shift()
	for next: String in ["work", "cafeteria", "work", "store", "home", "bed"]:
		steps.append([run.life["place"], run.clock(), _list_of_places().size()])
		for other: String in ["work", "cafeteria", "store", "home", "bed"]:
			if other != next and run.why_not_go(other).is_empty():
				steps.append("also " + other)
		_do("player", "goes_" + next)
		if next == "work":
			var customers: int = 0
			while place._is_serving():
				_serve()
				customers += 1
			var expected: int = 4 if run.life["shifts"] == 1 else 8
			_check(name + "there are %d customers" % expected, customers, expected)
		for i: int in 30:
			if next != "bed":
				_make_mistake()
	_check(name + "one place after the other", steps, [["home", "06:00", 1], ["work", "10:00", 0], ["cafeteria", "14:00", 0],
		["work", "15:00", 0], ["store", "17:00", 1], ["home", "18:00", 1]])
	_check(name + "the day ends in bed", run.life["place"], "bed")
	run.sleep()
	_open_place()
	_check(name + "then it's morning again", [run.life["day"], run.life["place"], run.clock()], [3, "home", "06:00"])

	_new_life()
	_skip_to("home")
	_check("the cat and the book are in the list", ["Spend time with the cat", "Read the book"].all(func(phrase: String) -> bool: return phrase in _list()), true)
	_check("you can do both", [_do("cat", "has_company"), _do("book", "read")], ["", ""])
	_check("but they don't do anything", run.life["health"], run.START_HEALTH)


# On the first day the greeter goes back to work after the cafeteria.
func _test_second_shift() -> void:
	var rules: GDScript = load("res://heimatlos/rules.gd")
	var settings: Node = root.get_node("Settings")
	settings.tips = ["kitchen", "level_1", "level_2", "level_3", "level_4"]
	_new_life()
	var steps: Array = []
	var levels: Array = []
	for next: String in ["work", "cafeteria", "work", "store", "home", "bed"]:
		_check("the first day: only %s is next" % next, [_list_of_places().size(), run.next_places()], [int(_is_at("home") or _is_at("store")), [next]])
		_do("player", "goes_" + next)
		steps.append([run.life["place"], run.clock()])
		while _is_at("work") and place._is_serving():
			if not rules.level() in levels:
				levels.append(rules.level())
			_serve()
		if _is_at("work"):
			var is_second: bool = run.life["shifts"] == 2
			_check("the first day: after shift %d" % run.life["shifts"], [place.time_to_go(), place.tip().is_empty()],
				["Time to go shopping." if is_second else "Time to go to the cafeteria.", true])
	settings.tips = ALL_TIPS
	_check("the first day: one place after the other", steps, [
		["work", "10:00"], ["cafeteria", "14:00"], ["work", "15:00"], ["store", "17:00"], ["home", "18:00"], ["bed", "18:00"]])
	_check("the first day: every level", levels, [1, 2, 3, 4])
	_check("the first day: each shift takes 1, and the soup gives 1 back", run.life["health"], run.START_HEALTH - 1)
	_check("the first day: both shifts pay", run.life["today"]["earned"], 12)
	run.sleep()
	_open_place()
	_do("player", "goes_work")
	_check("the second day: all the rules from the start", [rules.level(), rules.has_new_rules()], [4, false])
	_do_shift()
	_do("player", "goes_cafeteria")
	_check("the second day: a second shift too", run.next_places(), ["work"])

	var debug: GDScript = load("res://heimatlos/debug.gd")
	for level: int in [3, 4]:
		debug.start("Greeter, level %d" % level)
		_check("the debug list has level %d in the second shift" % level, [run.life["day"], run.clock(), rules.level(), run.next_places()], [1, "15:00", level, ["store"]])
	run.back_to_your_life()


func _do_shift() -> void:
	while place._is_serving():
		_serve()


# The store has other food every day, so each of these is ten lives.
func _test_lives() -> void:
	# Both shifts take 1 a day, and the soup gives 1 back.
	skill = 0.0
	_check("no stipend and no customer gets the right words: dead on day 5", _all_lives(false, 60), [5])
	_check("a stipend is enough for an apple a day: alive after 14 days", _all_lives(true, 14), [14])
	skill = 1.0
	_check("every sentence right: alive after 14 days", _all_lives(false, 14), [14])


# How long ten lives last, each number once.
func _all_lives(stipend: bool, most_days: int) -> Array:
	var days: Dictionary = {}
	for i: int in 10:
		days[_play_life(stipend, most_days)] = true
	return days.keys()


func _test_food() -> void:
	_new_life()
	_check("a life starts with $2", run.life["money"], 2)
	_do("apple", "eaten")
	_check("the apple is gone", run.life["fridge"], {})
	run.life["fridge"] = { "sausage": 1 }
	_check("a raw sausage can't be eaten", _do("sausage", "eaten"), "You have to cook the sausage first.")
	_do("fridge", "closed")
	_check("a closed fridge", _do("sausage", "cooked"), "The fridge is closed.")
	_do("fridge", "open")
	_do("sausage", "cooked")
	_check("a cooked one can", [_do("sausage", "eaten"), run.life["pan"]], ["", {}])


func _test_work() -> void:
	_new_life()
	_do("player", "goes_work")
	var customers: int = 0
	while place._is_serving():
		_serve()
		customers += 1
	_check("greeter: there are 4 customers", customers, 4)
	_check("greeter: each one pays", run.life["money"], 2 + 4 * run.WAGES["greeter"])

	_new_life()
	_do("player", "goes_work")
	_make_mistake()
	_check("a customer who gets a mistake doesn't pay", run.life["money"], 2)
	run.life["person"] = _customer("arrives")
	place.apply([{ "node": "customer", "to": "good_day" }, { "node": "customer", "to": "hello" }])
	_check("two greetings in one sentence pay once", run.life["money"], 3)
	run.life["money"] = 1
	run.life["person"] = _customer("leaves")
	_do("customer", "good_day")
	_check("a customer who gets the wrong words doesn't pay", run.life["money"], 1)
	run.life["person"] = _customer("arrives")
	_do("customer", "good_morning")
	_check("it's morning before 12:00", run.life["money"], 2)
	_skip_to("work")
	run.life["person"] = _customer("arrives")
	_do("customer", "good_morning")
	_check("but not after that", run.life["money"], 2)


func _test_greeter() -> void:
	_new_life()
	run.life["place"] = "work"
	run.life["block"] = run.MIDDAY
	run.life["shifts"] = 3
	place.free()
	place = load("res://heimatlos/places/greeter.tscn").instantiate()
	place.director = director
	root.add_child(place)
	_check("the greeter is alone until the first customer", [run.life["person"], place.can_talk(), place.opening()], [{}, false, ""])
	_check("and reads what to do", place.introduction()["title"], "Your shift as a greeter")
	_check("the screen holds still during the shift", place.is_timed(), true)
	place.arrive()
	_check("the LLM doesn't know what time it is", "\n".join(place.describe()).contains(run.clock()), false)
	_check("a shift takes 2 minutes", place.seconds_left(), 120.0)
	for i: int in 20:
		_do("customer", place.right_words()[0])
	_check("there are more than 8 customers", place._is_serving(), true)
	_check("and each one pays", run.life["money"], 22)
	_check("talking doesn't take any time", [run.clock(), place.seconds_left()], ["10:00", 120.0])
	for i: int in 60:
		place.pass_time(1)
	_check("the timer goes on by itself", [run.clock(), place.seconds_left()], ["10:00", 60.0])
	for i: int in 60:
		place.pass_time(1)
	_check("after 2 minutes it's lunch", [place.seconds_left(), run.life["person"], place.time_to_go()], [0.0, {}, "Time to go to the cafeteria."])
	_check("and everything is back to normal", place.is_timed(), false)

	_start_shift(1, true)
	var door: Sprite2D = place.get_node("Door")
	var sound: AudioStreamPlayer = place.get_node("DoorSound")
	var as_expected: bool = true
	for i: int in 40:
		sound.stop()
		place._next_person()
		place.draw()
		var comes_in: bool = run.life["person"]["kind"] == "arrives"
		as_expected = as_expected and sound.playing == comes_in and (door.texture == place.door_open) == comes_in
		place.start_turn()
		as_expected = as_expected and door.texture == place.door_shut
	_check("the door opens with a sound for someone who comes in, and shuts when you talk", as_expected, true)

	var customer: Node2D = place.get_node("Customer")
	run.life["person"] = _customer("arrives")
	place.start_turn()
	_check("you look at someone who comes in", [place._is_going, place.looks_right()], [false, false])
	_check("and a phone shows the door", place.view_tall, place.DOOR_SIDE)
	sound.stop()
	place.apply([{ "node": "customer", "to": "good_day" }])
	_check("then you see them go in, and look after them", [place._is_going, place.looks_right(), customer.visible, customer.position.x > place.edges.y, door.texture == place.door_shut], [true, true, true, true, true])
	_check("and a phone shows the shelves", place.view_tall, place.SHELF_SIDE)
	place.finish_turn()
	_check("before the next one comes", place._is_going, false)
	run.life["person"] = _customer("leaves")
	place.start_turn()
	sound.stop()
	place.apply_mistake()
	_check("someone who leaves stands in the open door, without the sound", [place._is_going, place.looks_right(), customer.position.x == place.ARRIVES_AT, door.texture == place.door_open, sound.playing], [true, false, true, true, false])
	_check("they have a body, arms and a hat", customer.get_child_count(), 3)
	var hat: Sprite2D = customer.get_child(2)
	_check("in their own colors", [hat.frame, hat.material.get_shader_parameter("bone").to_html(false), hat.material.get_shader_parameter("thing").to_html(false)], [1, "edd9a6", "90272d"])
	place.pass_time(120)
	_check("the time doesn't wait for you to go on", [place.time_to_go(), place.seconds_left(), run.life["person"]], ["Time to go to the cafeteria.", 0.0, {}])
	var eyes: Array = []
	for gender: String in ["male", "female"]:
		run.new_life(gender, "greeter", true)
		run.life["place"] = "work"
		place.draw()
		eyes.append([run.life["eyes"], place.get_node("Heimatlos").frame_coords.x])
	_check("Heimatlos has the eyes that go with their gender", eyes, [[100, 1], [50, 0]])


# "shift" is how many you've started with this one.
func _start_shift(shift: int, is_second_half: bool = false) -> void:
	_new_life()
	run.life["shifts"] = shift - 1
	run.go("work")
	run.life["used"] = 4 if is_second_half else 0
	_open_place()


# German is the controls: wherever you say you're going, Heimatlos is there.
func _test_waiter() -> void:
	_new_life(true, "waiter")
	run.go("work")
	_open_place()
	_check("the waiter starts in the kitchen", place._at, "kitchen")
	_check("nobody has to tap anything", [place.ways(), place.shortcuts()], [[], []])
	_check("the waiter's list", _list(), ["Tell the cook what to make", "Go to the table on the left", "Go to the table in the middle", "Go to the table on the right", "Go to the kitchen"])
	_check("there's a chair and a table for each of them", place.get_node("Tables").get_child_count(), 6)

	place.scale = Vector2(5, 5)   # as on a phone
	place.draw()
	var spots: Array = [place.where_you_are()]
	var read: Array = []
	for where: String in ["table_left", "table_middle", "table_right", "kitchen"]:
		read.append(_walk([where]))
		spots.append(place.where_you_are())
	_check("the waiter can go everywhere", read, ["You're at the table on the left. Nobody is sitting here.", "You're at the table in the middle. Nobody is sitting here.", "You're at the table on the right. Nobody is sitting here.", "You're in the kitchen."])
	_check("and is somewhere else each time", [spots[0] == spots[4], _without_doubles(spots).size()], [true, 4])
	_check("always inside of what a phone shows", spots.all(func(spot: Rect2) -> bool: return place.view_tall.encloses(spot)), true)
	_check("everyone is about one and a half times as big as in their picture, in whole pixels", place.get_node("Heimatlos").scale * 5, Vector2(8, 8))
	_check("two places in one sentence, one after the other", [_walk(["kitchen", "table_right"]), place._at], ["You're at the table on the right. Nobody is sitting here.", "table_right"])
	_check("a place you're already at doesn't stop the rest", [_walk(["table_right", "table_left"]), place._at], ["You're at the table on the left. Nobody is sitting here.", "table_left"])
	_check("anything else changes nothing", [_walk([]), place._at], ["You stay where you are.", "table_left"])

	# Only where it is, without what it is.
	for sentence: String in ["Links", "links!", "Nach rechts.", "Der erste", "In die Mitte", "Zwei"]:
		_check("too short: " + sentence, place._is_too_short(sentence), true)
	for sentence: String in ["Tisch links", "Der erste Tisch", "Küche", "Ich gehe nach links.", "Left", "Hm."]:
		_check("long enough: " + sentence, place._is_too_short(sentence), false)


# You say that you go to all of these. Returns what you read then.
func _walk(places: Array) -> String:
	return _say_all(places.map(func(where: String) -> String: return "player goes_to_" + where))


# One sentence with all of these deeds in it, like "player takes_fish". Returns what you read then.
func _say_all(all: Array) -> String:
	return place.line(place.apply(all.map(func(deed: String) -> Dictionary:
		return { "node": deed.get_slice(" ", 0), "to": deed.get_slice(" ", 1) })), false)


# One customer and one order, from sitting down to leaving.
func _test_waiter_round() -> void:
	_start_waiter("fish")
	_check("a customer sits down", director.steps, ["A customer sits down at the table on the left."])
	_check("nobody tells you what they want yet", [place.heard(), place.get_node("Customers").get_child_count()], [{}, 1])
	_check("they order once you're there", _walk(["table_left"]), "The customer wants the fish.")
	_check("and they do it in German", "den Fisch" in place.heard()["says"], true)
	_check("you can't tell the cook from there", _say_all(["cook makes_fish"]), "The cook can't hear you from here.")
	_check("after that, they're silent", place.heard(), {})
	_check("with empty hands you can only say hello", _walk(["table_left"]), "You come with empty hands. The customer is still waiting.")
	_check("in the kitchen the cook does", _say_all(["player goes_to_kitchen", "cook makes_fish"]), "The cook starts on the fish.")
	_check("it takes some time", _say_all(["player takes_fish"]), "The fish isn't ready yet.")
	_check("then the bell rings", _wait(16), "A bell rings. The fish is ready.")
	_check("and it's in the kitchen and in the list", [place.get_node("Counter").get_child_count(), "Take the fish" in _list()], [2, true])
	_check("behind whoever sits in front of it", place.get_node("Counter").get_index() < place.get_node("Customers").get_index(), true)
	_check("without taking it, you go there with empty hands", _walk(["table_left"]), "You come with empty hands. The customer is still waiting.")
	_check("and nothing is taken away from the kitchen", _say_all(["player takes_fish", "player goes_to_table_left"]), "You come with empty hands. The customer is still waiting.")
	_walk(["kitchen"])
	_check("you take it", [_say_all(["player takes_fish"]), place.get_node("InHand").get_child_count(), place.get_node("Heimatlos").frame_coords.y], ["You take the fish.", 2, 1])
	_check("and then the name of the table is enough", _walk(["table_left"]), "The customer takes the fish and gives you a tip.")
	_check("they thank you, and eat", [place.heard()["says"] in place.THANKS, place.get_node("InHand").get_child_count(), place.get_node("Counter").get_child_count(), place.get_node("Plates").get_child_count(), _walk(["table_left"])], [true, 0, 0, 2, "The customer is still eating."])
	_check("then they leave", [_wait(5), place.get_node("Customers").get_child_count()], ["The customer leaves.", 0])

	# All of it in one sentence.
	_start_waiter("soup")
	_walk(["table_left"])
	_say_all(["player goes_to_kitchen", "cook makes_soup", "player goes_to_table_left"])
	_wait(12)
	_check("one sentence does everything", [_say_all(["player goes_to_kitchen", "player takes_soup", "player goes_to_table_left"]), place._at], ["The customer takes the soup and gives you a tip.", "table_left"])


# Where Heimatlos looks.
func _test_waiter_poses() -> void:
	_start_waiter("fish")
	var pose: Callable = func() -> int: return place.get_node("Heimatlos").frame_coords.y
	_check("in the kitchen Heimatlos looks at you", pose.call(), place.Pose.TO_YOU)
	_say_all(["cook makes_fish"])
	_check("for an order, at the kitchen", pose.call(), place.Pose.TO_KITCHEN)
	_wait(2)
	_check("for a moment", [pose.call(), place.heard().is_empty()], [place.Pose.TO_KITCHEN, false])
	_wait(1)
	_check("and then at you again", [pose.call(), place.heard()], [place.Pose.TO_YOU, {}])
	_say_all(["cook makes_soup"])
	_walk(["table_left"])
	_check("at a table, at whoever sits there", pose.call(), place.Pose.AT_TABLE)
	_wait(16)
	_say_all(["player goes_to_kitchen", "player takes_fish"])
	_check("with a plate, at where it goes", pose.call(), place.Pose.WITH_PLATE)


# What costs you the tip, or money.
func _test_waiter_mistakes() -> void:
	_start_waiter("chicken")
	_check("there's nobody to ask in the kitchen", _say_all(["customer asked"]), "There's nobody here to ask.")
	_check("asking with the same sentence doesn't cost anything", [_say_all(["player goes_to_table_left", "customer asked"]), place._customers["table_left"]["has_tip"]], ["The customer wants the chicken.", true])
	_check("asking again does", [_say_all(["customer asked"]), "das Hähnchen" in place.heard()["says"]], ["The customer sighs. They want the chicken. You've lost your tip.", true])
	_check("so there's none", _bring("chicken"), "The customer takes the chicken. There's no tip.")

	_start_waiter("chicken")
	_walk(["table_left"])
	_check("they like it if you say \"Gerne!\"", [_say_all(["customer answered"]), place.heard()["says"] in place.GLAD, place._customers["table_left"]["has_tip"]], ["The customer smiles.", true, true])
	_check("also on your way", [_say_all(["customer answered", "player goes_to_kitchen"]), place.heard()["says"] in place.GLAD], ["You're in the kitchen.", true])
	_check("without a customer, nobody hears it", [_say_all(["customer answered"]), place.heard()], ["You stay where you are.", {}])
	_check("and it doesn't get in the way of anything", _say_all(["customer answered", "cook makes_chicken"]), "The cook starts on the chicken.")
	for deed: String in ["asked", "answered"]:
		_start_waiter("chicken")
		place._at = "table_left"
		_check("whoever sits down where you already are, orders when they're %s" % deed, [_say_all(["customer " + deed]), place._customers["table_left"]["has_tip"], place._customers["table_left"]["state"]],
			["The customer wants the chicken.", true, "waiting"])
	_check("it's never a mistake", place.judge("Gerne", { "correction": "Gern!", "why": "", "set_node": [{ "node": "customer", "to": "answered" }] })["correction"], "")

	_start_waiter("salad")
	_walk(["table_left"])
	_until_they_send_it_back("soup")
	_check("the wrong food", place.heard()["says"], place.NOT_MINE)
	_check("you still have it", _say_all(["player goes_to_kitchen"]), "You put the soup back.")
	_check("and the right one is too late for a tip", _bring("salad"), "The customer takes the salad. There's no tip.")

	_start_waiter("fish")
	_walk(["table_left"])
	_say_all(["player goes_to_kitchen", "cook makes_fish"])
	_wait(16)
	_check("after 30 seconds it's cold", [_wait(29.5), _wait(0.5)], ["", "The fish is cold now."])
	_say_all(["player takes_fish"])
	_check("in your hands it stays cold", _walk(["table_left"]), "The customer takes the fish, but it's cold. There's no tip.")

	_start_waiter("fish")
	_say_all(["cook makes_fish"])
	_wait(16)
	_say_all(["player takes_fish"])
	_check("it also gets old in your hands, and then you have to throw it out", [_wait(30), _wait(30), place._in_hand, place.get_node("InHand").get_child_count()],
		["The fish is cold now.", "You have to throw the fish out. It comes out of your paycheck.", {}, 0])

	_start_waiter("fish")
	_say_all(["cook makes_salad", "cook makes_soup", "cook makes_soup"])
	_check("you can order food that nobody wants", place._dishes.size(), 3)
	_check("but after 60 seconds it's thrown out, and you pay for it", [_wait(8), _wait(30), _wait(30)],
		["A bell rings. The salad is ready.", "The salad is wilted now. A bell rings. The soup is ready. A bell rings. The soup is ready.",
		"The cook throws the salad out. It comes out of your paycheck. The soup is cold now. The soup is cold now."])
	_say_all(["player takes_soup"])
	_check("you can only hold one", _say_all(["player takes_soup", "player takes_fish"]), "You already have the soup in your hands.")
	_check("what isn't there", [_say_all(["player goes_to_kitchen", "player takes_fish"])], ["There's no fish here."])

	# What the speech model expects can't give anything away, and neither can the text on a wide screen.
	_start_waiter("fish")
	var before: PackedStringArray = place.expected()
	_walk(["table_left"])
	_check("nothing tells you who ordered what", [place.expected() == before, place.keeps_text(), _list().any(func(phrase: String) -> bool: return "fish" in phrase), "fish" in "".join(place.describe())], [true, false, false, false])

	# Many rounds, whoever comes.
	var tips: int = 0
	var orders: Dictionary = {}
	var tables: Dictionary = {}
	_start_waiter("fish")
	for i: int in 300:
		run.life["used"] = 0   # so the shift never ends
		place._seat_customer()
		var where: String = place._customers.keys()[0]
		tables[where] = true
		orders[place._customers[where]["order"]] = true
		_walk([where])
		_say_all(["player goes_to_kitchen"])
		if _bring(place._customers[where]["order"], where).ends_with("gives you a tip."):
			tips += 1
		place._customers.clear()
	_check("300 customers in a row, and each one gives you a tip", tips, 300)
	_check("at every table, and with every order", [tables.size(), orders.size()], [3, place.FOODS.size()])
	_check("nobody's food is left in the kitchen", place._dishes, [])


# A new shift, with only one customer, who's at the table on the left and wants this. It's level 2, because on
# level 1 nobody orders fish or chicken.
func _start_waiter(order: String) -> void:
	_start_waiter_level(2)
	_only_customer(order)


func _only_customer(order: String) -> void:
	while place._customers.get("table_left", {}).get("order") != order:
		place._customers.clear()
		director.steps = [place._seat_customer()]
	place._newest = {}   # so nobody comes after them
	place._until_customer = INF
	place._draw_now()


# The wrong food for the table on the left. They can also eat it, and then it starts over.
func _until_they_send_it_back(food: String) -> void:
	var order: String = place._customers["table_left"]["order"]
	while not _bring(food).ends_with("You've lost your tip."):
		place._customers.clear()
		_only_customer(order)
		_walk(["table_left"])


# When customers come, and how a shift ends.
func _test_waiter_shift() -> void:
	_new_life(true, "waiter")
	run.go("work")
	_open_place()
	_check("a waiter's shift starts with a popup", director.steps, ["popup: Your shift as a waiter", "Say in German where you want to go."])
	_check("it takes 2 minutes, against the clock, without any rules to look up", [place.seconds_left(), place.is_timed(), place.rulebook()], [120.0, true, []])
	_wait(70)
	_check("the time goes by", [place.seconds_left(), place._customers.size()], [50.0, 1])
	place._dishes.append({ "food": "fish", "cooking": 1000.0, "standing": 0.0 })
	place._in_hand = { "food": "soup", "cooking": 0.0, "standing": 0.0 }
	place._served = 3
	place._tips = 2
	place._wasted = 1
	_wait(50)
	_check("then it's over right away", [place.seconds_left(), place.is_timed(), place._customers, place._dishes, place._in_hand, place.can_talk(), _list()], [0.0, false, {}, [], {}, false, []])
	_check("you're paid for what you've done", [director.steps[0], director.steps[1]], ["Your shift is over.", { "rows": [
		{ "name": "Tables served", "count": 3, "earned": 24 }, { "name": "Tips", "count": 2, "earned": 4 }, { "name": "Wasted food", "count": 1, "earned": -6 },
	], "earned": 22 }])
	_check("it's in your pocket, and the shift took 1 health", [run.life["money"], run.life["today"]["earned"], run.life["health"]], [24, 22, 3])
	_check("and then you go on, like after any shift", director.goes_to, "cafeteria")
	_check("a life as a waiter can go on later", run._can_go_on(run.life), true)

	_new_life(true, "waiter")
	run.go("work")
	_open_place()
	place._wasted = 3
	_wait(120)
	_check("with too much wasted food you end up with less than nothing", [director.steps[1]["earned"], run.life["money"]], [-18, -16])
	_check("and it's written like that", [SumList.dollars(-16), SumList.dollars(0), SumList.dollars(7)], ["−$16", "$0", "$7"])
	run.life["stock"] = ["apple"]
	_skip_to("store")
	_do("apple", "in_basket")
	_check("then you can't buy anything", run.life["basket"], {})


# When the next customer comes, on each level.
func _test_waiter_levels() -> void:
	_start_waiter_level(1)
	_check("level 1: the first one comes after 2 seconds, and then nobody else", _came(100), [2])
	_check("only once they have their food, 4 seconds later", [_feed_newest(), _came(10)], [5, [4]])
	_check("whoever is still eating then leaves", place._customers.size(), 1)
	_lose_newest()
	_check("walking out counts too", _came(6), [4])

	_start_waiter_level(2)
	_check("level 2: if you're too slow, another one comes after 60 seconds", _came(70), [2, 62])
	_check("but never a third one", [_came(45), place._customers.size()], [[], 2])
	_start_waiter_level(2)
	_came(40)
	_check("if you're faster, they come after 4 seconds", [_feed_newest(), _came(30)], [5, [4]])
	_check("and the 60 seconds start again", _came(40), [34])
	_start_waiter_level(2)
	_came(65)
	var first: Dictionary = place._customers.values().filter(func(customer: Dictionary) -> bool: return not is_same(customer, place._newest))[0]
	_feed(first)
	_check("nobody comes for someone who took too long, because the next one is already there", _came(50), [])

	for level: int in [3, 4]:
		_start_waiter_level(level)
		_check("level %d: one comes every 30 seconds, until there are three" % level, [_came(110), place._customers.size()], [[2, 32, 62], 3])
		_feed(place._customers.values()[0])
		_check("then the next one comes soon after a table is free", [_came(5), _came(5)], [[], [3]])

	# Someone who's eating still has the table, but doesn't need you.
	_start_waiter_level(2)
	_came(62)
	for customer: Dictionary in place._customers.values():
		_feed(customer)
	_check("two are eating, and someone sits down at the third table", [_came(4), place._customers.size()], [[4], 3])

	# What they order, and what the list says for the cook.
	for level: int in range(1, 5):
		_start_waiter_level(level)
		var orders: Dictionary = {}
		for i: int in 200:
			place._customers.clear()
			place._seat_customer()
			orders[place._newest["order"]] = true
		var ordered: Array = orders.keys()
		ordered.sort()
		_check("level %d: what they order" % level, ordered, ["salad", "soup"] if level == 1 else ["chicken", "fish", "salad", "soup"])
		_check("level %d: it's what you can tell the cook" % level, place.phrases().filter(func(phrase: Dictionary) -> bool: return phrase["name"] == "Tell the cook what to make")[0]["says"],
			["Einmal den Salat, bitte!", "Einmal die Suppe, bitte!"] if level == 1 else ["Einmal den Salat, bitte!", "Einmal die Suppe, bitte!", "Einmal den Fisch, bitte!", "Einmal das Hähnchen, bitte!"])
	_start_waiter_level(1)
	place._until_customer = INF
	_check("on level 1, the cook also makes a fish", [_say_all(["cook makes_fish"]), _wait(16)], ["The cook starts on the fish.", "A bell rings. The fish is ready."])
	_wait(60)
	_check("but nobody wants it, so you pay for it", place._wasted, 1)
	_check("how long the cook needs", place.FOODS.keys().map(func(food: String) -> Array: return [food, place.FOODS[food]["seconds"]]), [["fish", 16], ["soup", 12], ["chicken", 20], ["salad", 8]])

	_new_life(true, "waiter")
	var levels: Array = []
	for shift: int in 6:
		run.life["shifts"] = shift
		run.life["place"] = "home"
		run.go("work")
		_open_place()
		levels.append(place.LEVELS.find(place._level()) + 1)   # 4 is the same as 3
	_check("every shift is the next level, and then it stays the same", levels, [1, 2, 3, 3, 3, 3])
	_check("there are four of them", place.LEVELS.size(), 4)


func _start_waiter_level(level: int) -> void:
	_new_life(true, "waiter")
	run.life["shifts"] = level - 1
	run.go("work")
	_open_place()


# In which of the next seconds someone sits down.
func _came(seconds: int) -> Array:
	var result: Array = []
	for second: int in range(1, seconds + 1):
		if "sits down" in _wait(1):
			result.append(second)
	return result


# Gives them what they ordered. Returns how long they'll eat.
func _feed(customer: Dictionary) -> int:
	customer["state"] = "waiting"
	place._in_hand = { "food": customer["order"], "cooking": 0.0, "standing": 0.0 }
	place._at = place._customers.find_key(customer)
	place._come_to_table(customer)
	return int(customer["seconds"])


func _feed_newest() -> int:
	return _feed(place._newest)


# Someone else eats their food, so they walk out.
func _lose_newest() -> void:
	var newest: Dictionary = place._newest
	newest["state"] = "waiting"
	var other: Dictionary = { "person": newest["person"], "order": "", "state": "waiting", "has_tip": true, "food": "", "seconds": 0.0 }
	place._customers[place._free_tables()[0]] = other
	while other["state"] != "eating":
		place._in_hand = { "food": newest["order"], "cooking": 0.0, "standing": 0.0 }
		place._come_to_table(other)


# The food for the wrong customer. Half of them eat it.
func _test_waiter_wrong_table() -> void:
	_new_life(true, "waiter")
	run.go("work")
	_open_place()
	place._until_customer = INF
	var eaten: int = 0
	var many: int = 1000
	var results: Dictionary = {}
	for i: int in many:
		run.life["used"] = 0
		place._customers = {
			"table_left": { "person": {}, "order": "fish", "state": "waiting", "has_tip": true, "food": "", "seconds": 0.0 },
			"table_right": { "person": {}, "order": "soup", "state": "waiting", "has_tip": true, "food": "", "seconds": 0.0 },
		}
		place._in_hand = { "food": "fish", "cooking": 0.0, "standing": 0.0 }
		place._wasted = 0
		place._at = "table_right"
		place._come_to_table(place._customers["table_right"])
		if place._wasted > 0:
			eaten += 1
		results[place._story] = [place._customers.keys(), place._customers["table_right"]["state"], place._customers["table_right"]["has_tip"], place._in_hand.is_empty(), place._wasted]
	_check_near("at the wrong table, half of them eat it", eaten, many / 2.0)
	_check("they send it back, or they eat it, you pay for it, and whoever ordered it walks out", results, {
		"The customer didn't order the fish, and now they're annoyed. You've lost your tip.": [["table_left", "table_right"], "waiting", false, false, 0],
		"The customer didn't order the fish, but eats it. It comes out of your paycheck. Whoever ordered it, at the table on the left, gets mad and walks out.": [["table_right"], "eating", false, true, 1],
	})
	place._customers.clear()
	_check("nobody has paid for any of that", [place._served, place._tips], [0, 0])


# The start and the end of a shift on the real screen, also with less than nothing.
func _test_waiter_shift_on_screen() -> void:
	for wasted: int in [1, 4]:
		_new_life(true, "waiter")
		run.go("work")
		var screen: Control = _open_screen()
		var name: String = "the waiter's shift on the screen (%d wasted): " % wasted
		_check(name + "a popup, and no clock yet", [screen.popup.visible, screen.popup.title.text, screen.timer.visible, screen.scene.can_talk()], [true, "Your shift as a waiter", false, false])
		screen.popup.hide()
		screen.popup.started.emit()
		await process_frame
		_check(name + "then it starts", [_last_read(screen), screen.timer.visible, screen.rulebook.visible, screen.status.visible, screen._can_type()], ["Say in German where you want to go.", true, false, false, true])
		screen.scene._served = 1
		screen.scene._wasted = wasted
		screen.scene._seat_customer()
		screen.scene._go_to(screen.scene._customers.keys()[0])
		screen._show_who_talks()
		_check(name + "a customer talks", screen.bubble.visible, true)
		run.life["used"] = run.SHIFT_STEPS - 1
		screen.scene._since_step = screen.scene._step() - 0.01
		while screen.scene.is_timed():
			await process_frame
		await process_frame
		_check(name + "and it's over", [_last_read(screen), screen.status.visible, screen.status.money.text], ["Your shift is over.", true, "$2"])
		_check(name + "nobody talks anymore", screen.bubble.visible, false)
		screen._send()
		_check(name + "you read what you've earned", _last_read(screen), "sums")
		while screen.send_button.disabled:
			await process_frame
		_check(name + "and the money is right", [screen.status.money.text, run.life["money"]], [["$4", 4], ["−$14", -14]][0 if wasted == 1 else 1])
		await _close_screen(screen)


# Makes the food and brings it there.
func _bring(food: String, where: String = "table_left") -> String:
	_say_all(["player goes_to_kitchen", "cook makes_" + food])
	_wait(place.FOODS[food]["seconds"])
	return _say_all(["player takes_" + food, "player goes_to_" + where])


# Returns what you read in the meantime.
func _wait(seconds: float) -> String:
	var already: int = director.steps.size()
	place.pass_time(seconds)
	return " ".join(director.steps.slice(already))


func _without_doubles(things: Array) -> Array:
	var result: Array = []
	for thing: Variant in things:
		if not thing in result:
			result.append(thing)
	return result


# The same on the real screen, also with a mistake.
func _test_waiter_on_screen() -> void:
	_new_life(true, "waiter")
	run.go("work")
	var screen: Control = _open_screen()
	var name: String = "the waiter on the screen: "
	screen.popup.hide()
	screen.popup.started.emit()
	screen.scene._until_customer = INF
	await process_frame
	_type(screen, "Tisch links!", [{ "node": "player", "to": "goes_to_table_left" }])
	_check(name + "you go there", [_all_read(screen)[-2], screen.scene._at], ["You're at the table on the left. Nobody is sitting here.", "table_left"])
	_type(screen, "Ich gehe zu das Küche.", [{ "node": "player", "to": "goes_to_kitchen" }], "Ich gehe zur Küche.")
	_check(name + "not with a mistake, but you see what's right", [_all_read(screen)[-3], screen.scene._at, _has_correction(screen)], ["You stay where you are.", "table_left", true])
	_type(screen, "In die Küche!", [{ "node": "player", "to": "goes_to_kitchen" }], "Ich gehe in die Küche.")
	_check(name + "what's in our list is right, whatever the LLM says", [_all_read(screen)[-2], screen.scene._at, _has_correction(screen)], ["You're in the kitchen.", "kitchen", false])
	_type(screen, "I go to the table on the left.", [{ "node": "player", "to": "goes_to_table_left" }], "Ich gehe zum Tisch links.")
	_check(name + "but not in English", [_all_read(screen)[-3], screen.scene._at, _has_correction(screen)], ["You stay where you are.", "kitchen", true])
	_check(name + "and you can go on", screen._can_type(), true)
	_check(name + "there's only the newest text", screen.text.turns.get_child_count(), 1)
	screen.scene._until_customer = 0
	while screen.scene._customers.is_empty():
		await process_frame
	var where: String = screen.scene._customers.keys()[0]
	_check(name + "someone sits down below what you've just read", [_all_read(screen)[-1], screen.bubble.visible], ["A customer sits down at %s." % screen.scene.PLACES[where]["name"], false])
	_type(screen, "Ich komme!", [{ "node": "player", "to": "goes_to_" + where }])
	_check(name + "their order is in a bubble over them", [screen.bubble.visible, screen.bubble.label.text, screen.bubble.head.x > screen.life_layout._where_you_are().end.x], [true, screen.scene.heard()["says"], true])
	_type(screen, "Hm.", [])
	_check(name + "until you say something else", screen.bubble.visible, false)
	_type(screen, "Ich gehe in die Küche.", [{ "node": "player", "to": "goes_to_kitchen" }])
	_check(name + "nobody hears where you go", screen.bubble.visible, false)
	_type(screen, "Einmal den Fisch, bitte!", [{ "node": "cook", "to": "makes_fish" }])
	_check(name + "but the cook hears you", [screen.bubble.visible, screen.bubble.label.text, screen.bubble.head.x < screen.life_layout._where_you_are().end.x], [true, "Einmal den Fisch, bitte!", true])
	var started: int = Time.get_ticks_msec()
	while screen.bubble.visible and Time.get_ticks_msec() < started + 3000:
		await process_frame
	_check(name + "only for a moment", [screen.bubble.visible, screen.scene._pose()], [false, screen.scene.Pose.TO_YOU])

	# Only "Links", without any German and with some.
	for knows_german: bool in [false, true]:
		run.life["knows_german"] = knows_german
		var who: String = "with some German: " if knows_german else "without any German: "
		_type(screen, "Tisch rechts", [{ "node": "player", "to": "goes_to_table_right" }])
		_type(screen, "Links", [{ "node": "player", "to": "goes_to_table_left" }], "Tisch links")
		_check(name + who + "\"Links\" when the LLM corrects it", [screen.scene._at, _has_correction(screen)], ["table_right", true] if knows_german else ["table_left", false])
		_type(screen, "Tisch rechts", [{ "node": "player", "to": "goes_to_table_right" }])
		_type(screen, "Links", [{ "node": "player", "to": "goes_to_table_left" }])
		_check(name + who + "and when it doesn't", [screen.scene._at, _has_correction(screen)], ["table_right", true] if knows_german else ["table_left", false])
	_check(name + "you read what's missing", _all_read(screen).slice(0, 2), ["You stay where you are.", "[b]Tisch[/b] [b]links[/b]"])
	_type(screen, "Ich gehe zu das Tisch links.", [{ "node": "player", "to": "goes_to_table_left" }], "Ich gehe zum Tisch links.")
	_check(name + "with some German, a mistake stops you too, and you read what's right", [screen.scene._at, _has_correction(screen)], ["table_right", true])
	# The tail of the bubble is always on your head, also on the left of a phone.
	screen.size = Vector2(390, 844)
	screen.layout(false)
	var tails: Array = screen.scene.PLACES.keys().filter(func(where: String) -> bool:
		screen.scene._go_to(where)
		screen.bubble.say("Ich gehe zum Tisch links.")
		screen.life_layout.place_bubble()
		var tail: float = screen.bubble.position.x + screen.bubble.tail_at
		return screen.bubble.position.x <= tail and absf(tail - screen.bubble.head.x) <= screen.bubble.block)
	_check(name + "the bubble is over your head everywhere", tails.size(), 4)
	await _close_screen(screen)


func _has_correction(screen: Control) -> bool:
	return screen.text.turns.get_child(-1).get_children().any(func(line: Control) -> bool:
		return line.get_theme_color("default_color") == TurnList.RED)


# The hats that count.
func _test_rules() -> void:
	var rules: GDScript = load("res://heimatlos/rules.gd")
	var person: GDScript = load("res://heimatlos/person.gd")
	_check("every hat is for the head", rules.HATS.all(func(hat: String) -> bool: return person.THINGS[hat]["row"] == "head"), true)
	_check("a headscarf isn't one", ["headscarf", "headband", "hair_bow"].any(func(thing: String) -> bool: return thing in rules.HATS), false)


# What comes up, from the first shift to the third.
func _test_levels() -> void:
	var rules: GDScript = load("res://heimatlos/rules.gd")
	var things: Dictionary = { "things": ["bowler"], "item": "backpack" }
	_start_shift(1)
	run.life["rules"] = things.duplicate(true)
	_check("the first shift starts with level 1", [rules.level(), place.seconds_left(), place.introduction()["title"]], [1, 30.0, "Your shift as a greeter"])
	_check("where everyone comes in", _kinds(40), ["arrives"])
	_check("and any hello is right", _money_for(["good_day"], ["bowler"]), 1)
	place.pass_time(30)
	_check("then it stops for level 2", [rules.level(), place.seconds_left(), director.steps.slice(0, 2)], [2, 30.0, ["popup: A new rule", "a moment"]])
	_check("with a new rule", [place.introduction()["title"], place.introduction()["button"]], ["A new rule", "Continue"])
	_check("and first someone who leaves", run.life["person"]["kind"], "leaves")
	_check("after that there are both", _kinds(40), ["arrives", "leaves"])
	_check("in any order, also two who leave", _pairs(100), [["arrives", "arrives"], ["arrives", "leaves"], ["leaves", "arrives"], ["leaves", "leaves"]])
	_check("the rulebook has both rules", _rulebook(), ["", "Greet everyone who comes in.", "Say farewell to everyone who leaves."])
	place.pass_time(30)
	_check("then it's lunch", [place.is_timed(), place.time_to_go()], [false, "Time to go to the cafeteria."])

	_new_life()
	run.life["shifts"] = 1
	run.life["rules"] = things.duplicate(true)
	_do("player", "goes_work")
	_check("the second shift starts with level 3", [rules.level(), place.seconds_left(), place.introduction()["title"]], [3, 60.0, "Your second shift as a greeter"])
	_check("first someone it's about", [run.life["person"]["kind"], rules.has_hat(run.life["person"])], ["arrives", true])
	_check("with the third rule", _rulebook(), ["", "Greet everyone who comes in.", "Say farewell to everyone who leaves.", "Compliment people on their hat for $1 extra."])
	_check("the list also has how to say that", _ways(), [place.PHRASES["Say hello"], place.PHRASES["Say goodbye"], ["Super Hut!", "Ich liebe deinen Hut!", "Toller Hut!"]])
	_check("some who come in wear it", _outfits_with(rules.HATS), [false, true])
	_check("Super for them, whatever the hat", ["bowler", "beret"].map(func(hat: String) -> bool: return "compliment" in _right_for("arrives", [hat])), [true, true])
	_check("but not for a headscarf", "compliment" in _right_for("arrives", ["headscarf"]), false)
	_check("a hello is enough", _money_for(["hello"], ["bowler"]), 1)
	_check("but Super pays more, and nothing without a hat", [_money_for(["compliment"], ["bowler"]), _money_for(["compliment"], [])], [2, 0])
	_check("any hello for everyone else", _money_for(["hello"], []), 1)
	var from_llm: Array = [{ "node": "customer", "to": "compliment" }]
	run.life["person"] = _customer("arrives")
	run.life["person"]["wears"] = ["bowler"]
	var understood: Array = ["Super, Hut!", "toller hut", "Ich liebe deinen Hut.", "Hallo, super Hut!", "Hallo!", "Super Brille!", "Tschüss, super Hut!", "Super Hut?", "Hallo?"].map(func(sentence: String) -> Array:
		return place.understand(sentence, from_llm).map(func(change: Dictionary) -> String: return change["to"]))
	_check("the game decides what's the right thing", understood, [["compliment"], ["compliment"], ["compliment"], ["compliment"], ["hello"], [], [], ["compliment"], ["hello"]])
	_check("however it's punctuated", ["Super, Hut.", "Super. Hut!", "super hut", "super hut?"].map(place.forgives), [true, true, true, true])
	_check("but not with other words", place.forgives("Super, Choker."), false)
	run.life["person"] = _customer("leaves")
	run.life["person"]["wears"] = ["shopping_bag", "bowler"]
	_check("Super for whoever leaves with a hat too", "compliment" in place.right_words(), true)
	run.life["person"]["wears"] = ["shopping_bag"]
	_check("and a goodbye without one", ["goodbye" in place.right_words(), "compliment" in place.right_words()], [true, false])
	_check("some who leave have a hat", _leaving_with(rules.HATS), [false, true])
	_check("the one thing doesn't count yet", "compliment" in _right_for("arrives", ["backpack"]), false)
	place.pass_time(60)
	_check("then comes level 4", [rules.level(), place.introduction()["title"], place.introduction()["button"]], [4, "A new rule", "Continue"])
	_check("with its rule", _rulebook(), ["", "Greet everyone who comes in.", "Say farewell to everyone who leaves.", "Compliment people on their hat for $1 extra.", "Compliment people on their Rucksack for $1 extra."])
	place._is_first = true
	place._next_person()
	place._is_first = false
	_check("first someone with the thing", run.life["person"]["wears"].has("backpack"), true)
	_check("some wear it", _outfits_with(["backpack"]), [false, true])
	_check("nice for it, coming in and leaving", ["compliment" in _right_for("arrives", ["backpack"]), "compliment" in _right_for("leaves", ["shopping_bag", "backpack"])], [true, true])
	_check("hats still count", "compliment" in _right_for("arrives", ["beret"]), true)
	run.life["person"] = _customer("arrives")
	run.life["person"]["wears"] = ["backpack"]
	_check("the right words, however punctuated", ["Schöner Rucksack!", "ich liebe, deinen rucksack.", "Schoener Rucksack", "Schöne Rucksack!", "Super, Hut!"].map(place.forgives), [true, true, true, false, false])
	_test_your_own_words()
	_check("they're in the list too", _ways()[-1], ["Schöner Rucksack!", "Toller Rucksack!", "Ich liebe deinen Rucksack!"])
	_check("nothing for a choker anymore", "compliment" in _right_for("arrives", ["choker"]), false)
	var others: Dictionary = {}
	for thing: String in rules.ITEMS:
		others[thing] = rules.ways(thing)[1]
	_check("the second one goes with each noun", others, {
		"backpack": "Toller Rucksack!", "handbag": "Tolle Handtasche!", "skateboard": "Tolles Skateboard!",
	})

	_start_shift(3)
	_check("the third shift is level 4 for two minutes", [rules.level(), place.seconds_left(), place.introduction().has("rules")], [4, 120.0, false])
	var is_fair: Dictionary = {}
	for i: int in 2000:
		var item: String = rules.roll()["item"]
		is_fair[load("res://heimatlos/person.gd").THINGS[item]["article"]] = not item in rules.HATS
	_check("the thing is never a hat and can be of any gender", [is_fair.size(), false in is_fair.values()], [3, false])
	_check("there's a name for everything they can have", (rules.ITEMS + rules.BACKGROUND + [rules.WITH_ANYTHING, place.BAG]).all(func(thing: String) -> bool: return thing in rules.NAMES), true)
	_test_nice_words()


# Any nice word is worth a hello, on every level, and only what a rule is about pays extra. A tutorial
# waits for what it's about.
func _test_nice_words() -> void:
	var nice: Array = [{ "node": "customer", "to": "compliment" }]
	for level: int in range(1, 5):
		for with_german: bool in [false, true]:
			_start_shift((level + 1) / 2, level % 2 == 0)
			run.life["rules"] = { "things": ["bowler"], "item": "backpack" }
			run.life["knows_german"] = with_german
			var name: String = "level %d with %s German: " % [level, "some" if with_german else "no"]
			var pays: Callable = func(sentence: String, wears: Array, kind: String = "arrives") -> int:
				var before: int = run.life["money"]
				run.life["person"] = _customer(kind)
				run.life["person"]["wears"] = wears
				place.apply(place.understand(sentence, nice))
				place.finish_turn()
				return run.life["money"] - before
			_check(name + "nice words pay like a hello", [
				pays.call("Coole Brille!", ["round_glasses"]), pays.call("Du siehst toll aus!", []), pays.call("Hallo, coole Brille!", ["round_glasses"]),
				pays.call("Schöne Ohrringe!", ["earrings", "bowler"]), pays.call("Coole Tüte!", ["shopping_bag"], "leaves"),
			], [1, 1, 1, 1, 1])
			_check(name + "but not about something they don't have, or with the wrong greeting", [
				pays.call("Ich mag deinen Hut!", ["round_glasses"]), pays.call("Coole Brille!", ["bowler"]),
				pays.call("Tschüss, coole Brille!", ["round_glasses"]), pays.call("Hallo, coole Brille!", ["round_glasses"], "leaves"),
			], [0, 0, 0, 0])
			_check(name + "what a rule is about pays extra", [pays.call("Ich mag deinen Hut!", ["bowler"]), pays.call("Ich mag deinen Rucksack!", ["backpack"])],
				[2 if level >= 3 else 1, 2 if level >= 4 else 1])
			_check(name + "nobody tells you", "\n".join(_rulebook()).contains("nice"), false)
			place._lesson = { "text": "" }
			_check(name + "in a tutorial they wait", [pays.call("Coole Brille!", ["round_glasses"]), place._is_going, place.line({}, false)], [0, false, "The customer is still waiting."])


# What isn't in the list counts too, whether you know some German or not. Only a tutorial without any
# German waits for what the list has. The LLM tells whether it's something nice.
func _test_your_own_words() -> void:
	var nice: Array = [{ "node": "customer", "to": "compliment" }]
	var lesson: Dictionary = place._lesson
	var thing: Array = run.life["person"]["wears"]
	var counts: Callable = func(sentence: String, means: Array) -> bool:
		return place.understand(sentence, means).any(func(change: Dictionary) -> bool: return place._fits(change["to"]))
	_check("the LLM knows what they wear", place.describe()[-1], "The customer wears or carries: Rucksack.")
	for with_german: bool in [false, true]:
		run.life["knows_german"] = with_german
		for in_tutorial: bool in [false, true]:
			place._lesson = { "text": "" } if in_tutorial else {}
			var name: String = "%s German%s: " % ["some" if with_german else "no", ", in a tutorial" if in_tutorial else ""]
			var all_count: bool = with_german or not in_tutorial
			run.life["person"]["wears"] = ["backpack"]
			_check(name + "what the list has", ["Schöner Rucksack!", "Hallo, toller Rucksack!"].map(counts.bind(nice)), [true, true])
			_check(name + "your own compliments", ["Ich mag deinen Rucksack.", "Dein Rucksack ist schön!", "Hallo, ich mag deinen Rucksack!"].map(counts.bind(nice)),
				[all_count, all_count, true if not in_tutorial else with_german])
			_check(name + "but not for something else, or with a goodbye", ["Ich mag deinen Hut.", "Tschüss, ich mag deinen Rucksack!"].map(counts.bind(nice)), [false, false])
			_check(name + "and only if it's nice", counts.call("Ich hasse deinen Rucksack.", []), false)
			run.life["person"]["wears"] = ["baseball_cap"]
			_check(name + "other words for a hat", ["Coole Cap!", "Ich mag deine Mütze."].map(counts.bind(nice)), [all_count, all_count])
			run.life["person"]["wears"] = []
			_check(name + "your own hello", counts.call("Hallöchen!", [{ "node": "customer", "to": "hello" }]), all_count)
	run.life["knows_german"] = false
	run.life["person"]["wears"] = thing
	place._lesson = lesson


# Whether people who leave come up with and without one of these.
func _leaving_with(things: Array) -> Array:
	var found: Dictionary = {}
	for i: int in 100:
		place._next_person()
		if run.life["person"]["kind"] == "leaves":
			found[run.life["person"]["wears"].any(func(thing: String) -> bool: return thing in things)] = true
	var result: Array = found.keys()
	result.sort()
	return result


# Whether people who come in come up with and without one of these.
func _outfits_with(things: Array) -> Array:
	var found: Dictionary = {}
	for i: int in 100:
		place._next_person()
		if run.life["person"]["kind"] == "arrives":
			found[run.life["person"]["wears"].any(func(thing: String) -> bool: return thing in things)] = true
	var result: Array = found.keys()
	result.sort()
	return result


# Who comes up in this many tries.
func _kinds(tries: int) -> Array:
	var kinds: Dictionary = {}
	for i: int in tries:
		place._next_person()
		kinds[run.life["person"]["kind"]] = true
	var result: Array = kinds.keys()
	result.sort()
	return result


# Who comes after whom.
func _pairs(tries: int) -> Array:
	var pairs: Dictionary = {}
	for i: int in tries:
		var before: String = run.life["person"]["kind"]
		place._next_person()
		pairs[[before, run.life["person"]["kind"]]] = true
	var result: Array = pairs.keys()
	result.sort()
	return result


func _right_for(kind: String, wears: Array) -> Array:
	run.life["person"] = _customer(kind)
	run.life["person"]["wears"] = wears
	return place.right_words()


# What someone who comes in pays for these words.
func _money_for(words: Array, wears: Array) -> int:
	var before: int = run.life["money"]
	run.life["person"] = _customer("arrives")
	run.life["person"]["wears"] = wears
	place.apply(words.map(func(to: String) -> Dictionary: return { "node": "customer", "to": to }))
	place.finish_turn()
	return run.life["money"] - before


func _rulebook() -> Array:
	var result: Array = []
	for part: Dictionary in place.rulebook():
		result.append(part["title"])
		result.append_array(part["rules"].map(func(rule: Dictionary) -> String: return rule["text"]))
	return result


func _ways() -> Array:
	return place.phrases().map(func(phrase: Dictionary) -> Array: return phrase["says"])


# What each tutorial is about: who it's for, something wrong, all the ways that are right, and what they pay.
const LESSONS: Array[Dictionary] = [
	{
		"kind": "arrives", "wrong": "Tschüss!", "pays": 1,
		"right": ["Hallo!", "Guten Tag!", "Herzlich willkommen!", "Hallo, guten Tag!"],
	},
	{
		"kind": "leaves", "wrong": "Hallo!", "pays": 1,
		"right": ["Tschüss!", "Auf Wiedersehen!", "Schönen Tag noch!", "Tschüs!", "Tschuess, schoenen Tag noch"],
	},
	{
		"kind": "arrives", "wrong": "Guten Tag!", "pays": 2,
		"right": ["Super Hut!", "Ich liebe deinen Hut!", "Toller Hut!", "super hut"],
	},
	{
		"kind": "leaves", "wrong": "Super Hut!", "pays": 2,
		"right": ["Schönes Skateboard!", "Tolles Skateboard!", "Ich liebe dein Skateboard!", "Schoenes Skateboard"],
	},
]


# Each one is there once ever, and not once in every life.
func _test_tips() -> void:
	var rules: GDScript = load("res://heimatlos/rules.gd")
	var settings: Node = root.get_node("Settings")
	_check_tutorial(1, false, [
		"popup: Your shift as a greeter", "a moment",
		"say it: A customer is coming in, greet them by saying hello.", "Next",
		"open the list: There are multiple ways to say hello, try them all!", "say anything", "Next",
		"Next: You have 30 seconds to say hello to as many customers as you can.",
	])
	_check_tutorial(2, false, [
		"popup: A new rule", "a moment",
		"say it: A customer is leaving, say goodbye to them.", "Next",
		"open the list: There are multiple ways to say goodbye, try them all!", "say anything", "Next",
	])
	_check_tutorial(3, false, [
		"popup: Your second shift as a greeter", "a moment",
		"say it: A hat pays $1 extra. Say: Super Hut!", "Next",
		"say it: Remember, you can find other ways to say it in the phrasebook.", "Next",
	])
	_check_tutorial(4, false, [
		"popup: A new rule", "a moment",
		"say it: A Skateboard pays $1 extra. Say: Schönes Skateboard!", "Next",
	])
	_check_tutorial(1, true, [
		"popup: Your shift as a greeter", "a moment",
		"say it: A customer is coming in, greet them by saying hello.", "Next",
		"say it: Check the phrasebook for suggestions, but try saying it your own way!", "Next",
		"Next: You have 30 seconds to say hello to as many customers as you can.",
	])
	_check_tutorial(3, true, [
		"popup: Your second shift as a greeter", "a moment",
		"say it: A hat pays $1 extra. Say something nice about it.", "Next",
		"say it: Check the phrasebook for more suggestions.", "Next",
	])

	for level: int in range(1, 5):
		var words: Dictionary = LESSONS[level - 1]
		for way: String in [words["wrong"]] + words["right"]:
			_start_tutorial(level)
			_open_place()
			place._lesson = rules.tutorial()[0]
			place._next_person()
			var money: int = run.life["money"]
			_say(way)
			var is_right: bool = way != words["wrong"]
			_check("tutorial %d: %s" % [level, way], [run.life["person"]["kind"], run.life["money"] - money, place._is_going], [words["kind"], words["pays"] if is_right else 0, is_right])

	settings.tips = ALL_TIPS
	_start_shift(1)
	_check("in the next life you know that", [director.steps.slice(0, 2), director.steps.size(), place.tip(), place.is_timer_hidden(), place.is_clock_stopped()],
		[["popup: Your shift as a greeter", "a moment"], 3, {}, false, false])
	_start_shift(2)
	_check("but the rulebook still has a tip for a new rule", place.tip().get("text"), "Check the rulebook to see what pays extra.")
	_check("and nothing goes dark", place.tip().has("needs"), false)
	_check("you see the timer right away", [place.is_timer_hidden(), place.is_clock_stopped()], [false, false])
	_check("which is marked there", place.rulebook()[0]["rules"].map(func(rule: Dictionary) -> bool: return rule.get("is_marked", false)), [false, false, true])
	place.read_rulebook()
	_check("until you open it", place.tip(), {})
	var first: Dictionary = run.life["person"]
	_make_mistake()
	_check("the first customer after a new rule stays, and the time stands still", [run.life["person"] == first, place.is_clock_stopped()], [true, true])
	_do("customer", "hello")
	_check("until you get it right", [run.life["person"] == first, place.is_clock_stopped()], [false, false])
	run.start_made_up_life("greeter")
	_check("the debug list still shows them", run.needs_tip("level_1"), true)
	run.back_to_your_life()

	_new_life()
	run.life["money"] = 77
	var expected: Dictionary = run.life.duplicate(true)
	expected["tips"] = []
	run.save()
	_check("before you clear them, you know them all", run.life["tips"], Array(ALL_TIPS))
	run.clear_tips()
	_check("clearing them changes nothing else in your life", run.life, expected)
	_do("player", "goes_work")
	_check("then they come back in your life", director.steps.has("say it: A customer is coming in, greet them by saying hello."), true)
	_new_life()
	_check("and in a new one", Array(ALL_TIPS).all(run.needs_tip), true)
	run.life = {}
	run.save()
	run.clear_tips()
	_check("you don't need a life for that", run.life, {})
	settings.tips = ALL_TIPS


# What you read and do in a tutorial, apart from who comes. After that you know it for good.
func _check_tutorial(level: int, with_german: bool, steps: Array) -> void:
	_start_tutorial(level, with_german)
	_open_place()
	var name: String = "tutorial %d%s" % [level, " with some German" if with_german else ""]
	var people: Dictionary = load("res://heimatlos/places/greeter.gd").PEOPLE
	_check(name, director.steps.filter(func(step: Variant) -> bool:
		return not people.values().any(func(kind: Dictionary) -> bool: return kind["scene"].has(step))), steps)
	_check(name + ": then it's over, and the time starts", [run.needs_tip("level_%d" % level), place.is_timer_hidden(), place.is_clock_stopped(), place.seconds_left(), run.life["person"].is_empty()],
		[false, false, false, _seconds_on(level), false])


# The same on the real screen, where you get a few things wrong first.
func _test_tutorials_on_screen() -> void:
	var settings: Node = root.get_node("Settings")
	for level: int in range(1, 5):
		var name: String = "tutorial %d on the screen: " % level
		var phrase: String = ["Say hello", "Say goodbye", "", ""][level - 1]
		_start_tutorial(level)
		run.save()
		var screen: Control = _open_screen()
		screen.popup.hide()
		screen.popup.started.emit()
		_check(name + "before the first customer there's no timer, and you can type, but not send it",
			[screen.scene.is_timer_hidden(), screen.scene.is_clock_stopped(), screen._can_type(), screen.scene.can_talk()], [true, true, true, false])
		_check(name + "and no phrasebook yet", screen.phrase_menu.visible, false)
		await _wait_for_customer()
		_check(name + "it comes with the first customer and what you read about them", [screen.phrase_menu.visible, screen.director.tip.is_empty()], [true, false])
		await _check_customer(screen, name + "customer 1: ", level, 0)
		if level == 4:
			_check(name + "then it's over", [screen.director.is_running, run.needs_tip("level_4")], [false, false])
		else:
			if not phrase.is_empty():
				_check(name + "then you have to open the list", [screen.director.tip["needs"], screen.scene.new_phrase(), screen._can_type()], ["phrases", phrase, false])
				screen.phrase_menu.button.button_pressed = true
				_check(name + "once you have, there's nothing left to read", [screen.director.tip, screen.scene.new_phrase()], [{}, phrase])
				screen.phrase_menu.close()
			await _check_customer(screen, name + "customer 2: ", level, 1)
		if level == 1:
			var before: Dictionary = run.life["person"]
			_check(name + "the third one shows you the timer", [screen.director.tip["needs"], screen.scene.is_timer_hidden(), screen.scene.is_clock_stopped(), screen.send_button.text], ["next", false, true, "Next"])
			screen._send()
			screen._process(0)
			_check(name + "and stays when the time starts", [run.life["person"] == before, screen.scene.is_clock_stopped(), screen._can_type()], [true, false, true])
		_check(name + "after that you're free", [screen.director.is_running, screen.send_button.text], [false, "Send"])
		await _close_screen(screen)

	# A new rule in the middle of a shift, while the phrasebook is open.
	for level: int in [2, 4]:
		var name: String = "level %d in the middle of a shift: " % level
		_start_tutorial(level - 1)
		run.life["tips"] = ["level_%d" % (level - 1)]
		run.save()
		var screen: Control = _open_screen()
		screen.popup.hide()
		screen.popup.started.emit()
		await _wait_for_customer()
		screen.phrase_menu.button.button_pressed = true
		_check(name + "the phrasebook is open", [screen.phrase_menu.visible, screen.phrase_menu.is_open()], [true, true])
		screen.scene.pass_time(_seconds_on(level))
		_check(name + "with the new rule it's gone", [screen.popup.visible, screen.phrase_menu.visible, screen.phrase_menu.is_open()], [true, false, false])
		screen.popup.hide()
		screen.popup.started.emit()
		_check(name + "also before the first customer", screen.phrase_menu.visible, false)
		await _wait_for_customer()
		_check(name + "and then it's back", [screen.phrase_menu.visible, screen.phrase_menu.is_open(), screen.director.tip.is_empty()], [true, false, false])
		await _close_screen(screen)

	# Looking up what to say, and leaving in the middle.
	_start_tutorial(1)
	run.save()
	var screen: Control = _open_screen()
	screen.popup.hide()
	screen.popup.started.emit()
	await _wait_for_customer()
	screen.phrase_menu._pick("Say hello")
	_check("tutorial 1 on the screen: once you've looked it up, you read what to say", [screen.director.tip["text"], screen.director.tip["says"]], ["Say:", "Guten Tag!"])
	_type(screen, "Tschüss!", [])
	screen._send()
	_check("tutorial 1 on the screen: and still after something wrong", screen.director.tip["says"], "Guten Tag!")
	_type(screen, "Guten Tag!", [])
	screen._send()
	for i: int in 2:
		await process_frame
	screen.free()
	run.back_to_your_life()
	screen = _open_screen()
	screen.popup.hide()
	screen.popup.started.emit()
	await _wait_for_customer()
	_check("tutorial 1 on the screen: if you come back in the middle, it starts over", screen.director.tip["text"], "A customer is coming in, greet them by saying hello.")
	await _close_screen(screen)

	settings.tips = ALL_TIPS
	await _test_customers_on_screen()


# One customer of a tutorial, who gets something wrong first, then a mistake, and then one of the right ways.
func _check_customer(screen: Control, name: String, level: int, which: int) -> void:
	var words: Dictionary = LESSONS[level - 1]
	var tip: Dictionary = screen.director.tip
	var money: int = run.life["money"]
	var before: Dictionary = run.life["person"]
	_check(name + "it's someone the rule is about", before["kind"], words["kind"])
	screen.scene.pass_time(20)
	_check(name + "there's no timer, and the time stands still", [screen.scene.is_timer_hidden(), screen.scene.seconds_left()], [true, _seconds_on(level)])
	_type(screen, words["wrong"], [])
	_check(name + "something else isn't enough", [_last_read(screen), run.life["money"] - money, screen.send_button.text, screen.director.tip], ["The customer is still waiting.", 0, "Next", {}])
	screen._send()
	_check(name + "they're still there, with the tip", [run.life["person"] == before, _last_read(screen), screen.director.tip], [true, before["scene"], tip])
	_type(screen, words["right"][0], [], "Another way.")
	screen._send()
	_check(name + "a mistake isn't enough either, unless the game knows better", run.life["person"] == before, run.life["money"] == money)
	if run.life["person"] == before:
		_type(screen, words["right"][which], [])
		_check(name + "the right words count", [run.life["money"] - money, screen.send_button.text, screen.scene.is_timer_hidden()], [words["pays"], "Next", true])
		screen._send()
	_check(name + "and Next brings someone else", run.life["person"] == before, false)
	await process_frame


# Every other customer: you read how they liked it, and the time doesn't wait for Next.
func _test_customers_on_screen() -> void:
	_new_life()
	run.life["shifts"] = 4
	run.go("work")
	var screen: Control = _open_screen()
	_check("at work on the screen: first a popup", [screen.popup.visible, screen.popup.title.text, run.life["person"]], [true, "Your shift as a greeter", {}])
	_check("at work on the screen: without a new rule, the phrasebook is always there", screen.phrase_menu.visible, true)
	screen.popup.hide()
	screen.popup.started.emit()
	await _wait_for_customer()
	var first: Dictionary = run.life["person"]
	_check("at work on the screen: then someone comes, and you're free", [_last_read(screen), screen.director.is_running, screen._can_type()], [first["scene"], false, true])
	_type(screen, "Hm.", [])
	_check("at work on the screen: you read how they liked it", [_last_read(screen), screen.send_button.text, screen._can_type(), run.life["person"] == first], ["The customer looks confused and walks on.", "Next", false, true])
	_check("at work on the screen: and the time goes on", screen.scene.is_clock_stopped(), false)
	screen._send()
	_check("at work on the screen: Next brings the next one", [run.life["person"] == first, _last_read(screen) == run.life["person"]["scene"], screen._can_type()], [false, true, true])
	_type(screen, "Hm.", [])
	screen.scene.pass_time(200)
	_check("at work on the screen: when the time is up, the end of the shift takes over", [_last_read(screen), run.life["person"]], ["Your shift is over.", {}])
	screen._send()
	_check("at work on the screen: and nobody comes after that", [_last_read(screen), run.life["person"]], ["sums", {}])
	await _close_screen(screen)

	# A new rule comes in the middle of a shift, also while you read.
	_new_life()
	run.go("work")
	screen = _open_screen()
	screen.popup.hide()
	screen.popup.started.emit()
	await _wait_for_customer()
	_type(screen, "Hallo!", [])
	screen.scene.pass_time(31)
	_check("a new rule on the screen: it comes right away", [screen.popup.visible, screen.popup.title.text, run.life["person"]], [true, "A new rule", {}])
	screen.popup.hide()
	screen.popup.started.emit()
	await _wait_for_customer()
	_check("a new rule on the screen: then someone it's about", [run.life["person"]["kind"], screen._can_type()], ["leaves", true])
	await _close_screen(screen)


# You hit Start, and then you're alone for a moment.
func _wait_for_customer() -> void:
	while run.life["person"].is_empty():
		await process_frame


# How long the timer has on a level.
func _seconds_on(level: int) -> float:
	return 30.0 if level <= 2 else 60.0


# Your very first morning, without and with some German.
func _test_kitchen() -> void:
	var settings: Node = root.get_node("Settings")
	settings.tips = []
	_new_life()
	place.arrive()
	_check("the first morning", director.steps, [
		"you don't see your money yet",
		"The house is empty, and you don't feel your best. There's one apple in the fridge.",
		"look up Eat the apple: To eat the apple, you need to check the phrasebook.",
		"say it: Type or Say out loud: Ich esse den Apfel",
		"You eat the apple. You feel better now.",
		"the meal",
		"Next: Heimatlos dies if their health goes to 0.\nEating food restores health.",
		"That was all the food you had. More of it costs money.",
		"now you see it",
		"The government gives you $2 a day.",
		"For the rest, you have to go to work.",
		"the arrow: Click to head to work.",
		"You're at the front door. You pause for a moment.",
		"You realize this is your first day out in a very long time.",
		"You're a greeter at a supermarket.",
		"tap Vest: This is your greeter vest.\nClick it to go to work.",
		"Heimatlos says: Ich hoffe, die Leute lächeln zurück.",
		"Heimatlos thinks: You hope people smile back.",
	])
	_check("the first morning: then you go to work, and it's over", [director.goes_to, place.is_first_morning(), run.needs_tip("kitchen")], ["work", false, false])
	_check("the first morning: you've eaten the apple", [run.life["fridge"], run.life["health"]], [{}, run.MAX_HEALTH])
	run.back_to_your_life()
	_open_place()
	_check("the first morning: if you leave in the middle, it starts over", [place.is_first_morning(), run.life["fridge"]], [true, { "apple": 1 }])

	run.new_life("female", "greeter", false, 0, true)
	_open_place()
	place.arrive()
	_check("the first morning with some German: you find the words yourself", director.steps.slice(1, 5), [
		"The house is empty, and you don't feel your best. There's one apple in the fridge.",
		"say it: Eat the apple. Check the phrasebook for suggestions, but try saying it your own way! ",
		"You eat the apple. You feel better now.",
		"the meal",
	])
	_check("the first morning without a stipend", director.steps.slice(8, 10), ["The government gives you nothing.", "For money, you have to go to work."])

	_new_life()
	_check("the first morning: nothing else is in the list", [_list(), place.has_phrases()], [["Eat the apple"], false])
	_skip_to("home")
	director.run(place.click_vest)
	_check("in the evening the vest is only a vest", [place.is_first_morning(), director.steps, director.goes_to], [false, [], "work"])
	settings.tips = ALL_TIPS
	_new_life()
	_check("in the next life you know all that", place.is_first_morning(), false)
	run.start_made_up_life("greeter")
	_open_place()
	_check("but the debug list still shows it", place.is_first_morning(), true)
	run.back_to_your_life()


# What you can tap in the foyer, and what the LLM knows about it.
func _test_foyer() -> void:
	_new_life()
	_check("nothing to tap in the kitchen", place.shortcuts(), [])
	place.move(1)
	_check("the vest hangs in the foyer", place.shortcuts().map(func(shortcut: Dictionary) -> String: return shortcut["thing"].name), ["Vest"])
	_check("the LLM knows that", "a foyer with the front door and the red vest for work." in "\n".join(place.describe()), true)
	run.life["day"] = 2
	_open_place()
	place.move(1)
	_check("from the second day on, the shopping bag too", place.shortcuts().map(func(shortcut: Dictionary) -> String: return shortcut["thing"].name), ["Vest", "ShoppingBag"])
	_check("the LLM knows that too", "a foyer with the front door, the red vest for work and a shopping bag." in "\n".join(place.describe()), true)
	var goes_to: Array = []
	for shortcut: Dictionary in place.shortcuts():
		director.run(shortcut["tapped"])
		goes_to.append(director.goes_to)
	_check("they take you to work and to the store", goes_to, ["work", "store"])


func _test_lunch() -> void:
	_new_life()
	_skip_to("cafeteria")
	place.arrive()
	_check("lunch", director.steps, [
		"Everyone sits at one long table in the public cafeteria. There's soup today, and it's free.",
		"say it: soup ordered",
		"„Bist du neu hier?“ asks the person next to you.",
		"say it: neighbour talked_to",
		"Next",
	])
	_check("lunch: then you go back to work", director.goes_to, "work")
	_check("lunch: the soup gives 1", [run.life["health"], run.life["today"]["soup"]], [run.START_HEALTH + 1, true])
	_check("lunch: every day has another question", range(1, 9).map(func(day: int) -> bool:
		run.life["day"] = day
		return place._question() == place.QUESTIONS.keys()[(day - 1) % 7]).has(false), false)
	_check("lunch: one bowl for everyone", place.apply([{ "node": "soup", "to": "ordered" }, { "node": "neighbour", "to": "talked_to" }]),
		{ "happened": [], "revealed": [], "refused": "There's one bowl of soup for everyone, and the player has had it.", "done": [] })

	# With some German, any answer on the first day is right.
	for day: int in [1, 2]:
		run.new_life("female", "greeter", true, 0, true)
		_skip_to("cafeteria")
		run.life["day"] = day
		var anything: Array = [{ "node": "player", "to": "goes_home" }]
		var before: Array = place.understand("Das Wetter ist schön.", anything)
		place.arrive()
		var answer: Array = [{ "node": "neighbour", "to": "talked_to" }] if day == 1 else anything
		_check("lunch with some German, day %d" % day, [before, place.understand("Das Wetter ist schön.", anything), director.steps[3]],
			[anything, answer, "say it: %s " % place.TIP if day == 1 else "say it: neighbour talked_to"])


# The same on the real screen: you can say other things in between, but only the right ones go on.
func _test_lunch_on_screen() -> void:
	_new_life()
	_skip_to("cafeteria")
	var screen: Control = _open_screen()
	var soup: Dictionary = { "node": "soup", "to": "ordered" }
	var answer: Dictionary = { "node": "neighbour", "to": "talked_to" }
	var asked: Callable = func() -> bool: return _all_read(screen).has("„Bist du neu hier?“ asks the person next to you.")
	_check("lunch on the screen: you can talk right away", [_last_read(screen), screen._can_type(), screen.send_button.text],
		["Everyone sits at one long table in the public cafeteria. There's soup today, and it's free.", true, "Send"])
	_type(screen, "Hallo!", [answer])
	_check("lunch on the screen: talking to someone isn't an answer yet", [_last_read(screen), asked.call(), screen._can_type()], ["Written.", false, true])
	_type(screen, "Eine Suppe! Ich bin neu.", [soup, answer])
	_check("lunch on the screen: nor is it together with the soup", [asked.call(), screen._can_type(), screen.scene._has_asked], [true, true, true])
	_type(screen, "Noch eine Suppe! Ich bin neu.", [soup, answer])
	_check("lunch on the screen: nor after something that isn't possible", screen._can_type(), true)
	_type(screen, "Ja, ich bin neu hier.", [answer])
	_check("lunch on the screen: but this is one", [_last_read(screen), screen._can_type(), screen.send_button.text], ["Written.", false, "Next"])
	screen._send()
	_check("lunch on the screen: and Next takes you to work", [run.life["place"], run.clock()], ["work", "15:00"])
	await _close_screen(screen)


# The screen of the life you have now, with an LLM that always understands you. Time goes by faster.
func _open_screen() -> Control:
	if place != null:
		place.free()
		place = null
	var fake: GDScript = GDScript.new()
	fake.source_code = FAKE_LLM
	fake.reload()
	root.get_node("Llm").set_script(fake)
	Engine.time_scale = 4
	var screen: Control = load("res://heimatlos/life_screen.tscn").instantiate()
	root.add_child(screen)
	screen.layout(true)
	return screen


func _close_screen(screen: Control) -> void:
	for i: int in 2:   # the text scrolls a frame later
		await process_frame
	screen.free()
	root.get_node("Llm").set_script(load("res://shared/llm.gd"))
	Engine.time_scale = 1
	_new_life()


func _all_read(screen: Control) -> Array:
	return screen.text.turns.find_children("*", "RichTextLabel", true, false).map(func(line: Node) -> String: return line.text)


# The same first morning on the real screen.
func _test_first_morning() -> void:
	var settings: Node = root.get_node("Settings")
	settings.tips = []
	_new_life()
	var screen: Control = _open_screen()
	var name: String = "the first morning on the screen: "
	_check(name + "a text, Next, and no money", [_last_read(screen), screen.send_button.text, screen.status.money.visible, screen.phrase_menu.visible],
		["The house is empty, and you don't feel your best. There's one apple in the fridge.", "Next", false, false])
	screen._send()
	_type(screen, "Ich esse den Apfel.", [{ "node": "apple", "to": "eaten" }])
	_check(name + "before you've looked it up, saying it does nothing", [run.life["fridge"], screen.phrase_menu.visible], [{ "apple": 1 }, true])
	screen.phrase_menu._pick("Eat the apple")
	_type(screen, "Ich gehe zur Arbeit.", [{ "node": "player", "to": "goes_work" }])
	_check(name + "nothing else counts", [_last_read(screen), run.life["place"]], ["The apple is still in the fridge.", "home"])
	_type(screen, "Ich esse den Apfel.", [{ "node": "apple", "to": "eaten" }])
	_check(name + "but this does, and then you have to wait for Next", [_last_read(screen), run.life["fridge"], screen.send_button.text, screen.send_button.disabled],
		["You eat the apple. You feel better now.", {}, "Next", true])
	while screen.send_button.disabled:
		await process_frame
	_check(name + "a tip about your health", screen.director.tip["needs"], "health")
	screen._send()
	screen._send()
	_check(name + "the money comes with its text", [_last_read(screen), screen.status.has_money], ["The government gives you $2 a day.", true])
	screen._send()
	screen._tap({ "thing": screen.scene.get_node("Foyer/Vest") })
	screen._send()
	_check(name + "only the arrow to the right works", [screen.arrows.map(func(arrow: Button) -> bool: return arrow.visible), screen._can_type(), screen.send_button.text], [[false, true], false, "Send"])
	screen._move(screen.arrows[1])
	_check(name + "it takes you to the door", _last_read(screen), "You're at the front door. You pause for a moment.")
	for i: int in 3:
		screen._send()
	_check(name + "where only the vest works", [screen.arrows.map(func(arrow: Button) -> bool: return arrow.visible), screen._can_type(), screen.director.thing.name], [[false, false], false, &"Vest"])
	screen._tap(screen.scene.shortcuts()[0])
	_check(name + "you say something in a bubble", [screen.bubble.visible, screen.bubble.label.text, screen.send_button.text], [true, "Ich hoffe, die Leute lächeln zurück.", "Next"])
	screen.box.text_submitted.emit("")
	_check(name + "Enter goes on from there", [_last_read(screen), screen.send_button.text], ["You hope people smile back.", "Send"])
	screen._send()
	_check(name + "then you have to wait", run.life["place"], "home")
	while run.life["place"] == "home" or screen.is_leaving:
		await process_frame
	_check(name + "and go to work", [run.life["place"], screen.bubble.visible, screen.popup.title.text], ["work", false, "Your shift as a greeter"])
	await _close_screen(screen)

	_skip_to("home")
	screen = _open_screen()
	for i: int in 2:
		screen._move(screen.arrows[1])
	screen._tap(screen.scene.shortcuts()[0])
	_check("in the evening the vest doesn't take you anywhere", [_last_read(screen), run.life["place"], screen.director.is_running], ["You can't go there now.", "home", false])
	settings.tips = ALL_TIPS
	await _close_screen(screen)


# You type this on the real screen and send it, and that's what the LLM makes of it.
func _type(screen: Control, sentence: String, means: Array, correction: String = "") -> void:
	root.get_node("Llm").means = means
	root.get_node("Llm").correction = correction
	screen.box.text = sentence
	screen._send()


# On the real screen: while you read what to say, only that, what it's about and what you answer with
# are bright, and nothing else works.
func _test_highlights() -> void:
	var settings: Node = root.get_node("Settings")
	for level: int in [0, 1, 2, 3, 4]:   # 0 is the kitchen
		if level == 0:
			settings.tips = []
			_new_life()
		else:
			_start_tutorial(level)
		var screen: Control = load("res://heimatlos/life_screen.tscn").instantiate()
		root.add_child(screen)
		screen.layout(true)
		var name: String = "the highlights in the kitchen: " if level == 0 else "the highlights on level %d: " % level
		if level == 0:
			screen._process(0)
			_check("on a screen with only Next, the box has no text cursor", screen.box.get_cursor_shape(), Control.CURSOR_ARROW)
			screen._send()
		else:
			screen.popup.hide()
			screen.popup.started.emit()
			await _wait_for_customer()
		screen._process(0)
		var bright: Array = screen.spotlight.parts.filter(func(part: CanvasItem) -> bool:
			return part is Node2D)
		_check(name + "what's bright in the picture", bright.map(func(part: Node) -> String: return part.name),
			["Fridge", "InFridge"] if level == 0 else ["Customer"])
		_check(name + "you can type, but not before you've looked up the apple", screen.box.get_cursor_shape(), Control.CURSOR_ARROW if level == 0 else Control.CURSOR_IBEAM)
		_check(name + "you can open the phrases", screen.phrase_menu.button in screen.spotlight.working, true)
		screen._set_busy(true)
		screen._process(0)
		_check(name + "it's bright again once you've said something", screen.spotlight.visible, false)
		for i: int in 2:
			await process_frame
		screen.free()
	settings.tips = ALL_TIPS


# Only the life, before you get there.
func _start_tutorial(level: int, with_german: bool = false) -> void:
	root.get_node("Settings").tips = []
	run.new_life("nonbinary", "greeter", true, 0, with_german)
	run.life["rules"]["item"] = "skateboard"
	run.life["shifts"] = (level - 1) / 2
	run.go("work")
	run.life["used"] = 0 if level % 2 == 1 else 4


# Something you type, without the LLM.
func _say(sentence: String) -> void:
	place.start_turn()
	place.apply(place.understand(sentence, []))


# What the greeter's customers wear, and that it's only for them.
func _test_clothes() -> void:
	var rules: GDScript = load("res://heimatlos/rules.gd")
	var person: GDScript = load("res://heimatlos/person.gd")
	for shift: int in [1, 2, 3]:
		for item: String in rules.ITEMS:
			_start_shift(shift, true)
			run.life["rules"]["item"] = item
			var name: String = "shift %d with the %s: " % [shift, item]
			var allowed: Array = rules.BACKGROUND + [rules.WITH_ANYTHING, "shopping_bag"]
			if shift > 1:   # level 4, and before that it's level 2, without hats
				allowed += rules.HATS + [item]
			var worn: Dictionary = {}
			var many: int = 3000
			var hats: int = 0
			var hats_with: Dictionary = { "round_glasses": 0, "earrings": 0 }
			var clashes: Array = []
			for i: int in many:
				place._next_person()
				var wears: Array = run.life["person"]["wears"]
				var has_hat: bool = rules.has_hat(run.life["person"])
				hats += 1 if has_hat else 0
				for thing: String in wears:
					worn[thing] = worn.get(thing, 0) + 1
					if has_hat and thing in hats_with:
						hats_with[thing] += 1
				for row: String in ["head", "eyes", "neck"]:
					var in_row: Array = wears.filter(func(thing: String) -> bool:
						return thing != rules.WITH_ANYTHING and person.THINGS[thing]["row"] == row)
					if in_row.size() > 1:
						clashes.append(in_row)
			var found: Array = worn.keys()
			found.sort()
			allowed.sort()
			_check(name + "they wear what's on the list, and nothing else", found, allowed)
			_check(name + "never two things in the same place", clashes, [])
			for thing: String in hats_with:
				_check_near(name + "%s, whoever it is" % thing, worn[thing], many * place.WITH_EARRINGS)
				if shift > 1:
					_check_near(name + "%s, also with a hat" % thing, hats_with[thing], hats * place.WITH_EARRINGS)
	_start_shift(3)
	run.life["person"] = _customer("leaves")
	run.life["person"]["wears"] = ["shopping_bag", "skateboard"]
	place._draw_now()
	var pictures: Array = place.get_node("Customer").get_children().map(func(part: Sprite2D) -> String:
		return part.texture.resource_path.trim_prefix("res://heimatlos/images/people/"))
	_check("whoever leaves carries both", pictures, ["shopping_bag.png", "shopping_bag.png", "with_bag/skateboard.png"])
	var by_others: Dictionary = {}
	for i: int in 3000:
		for thing: String in person.roll()["wears"]:
			by_others[thing] = true
	_check("everyone else has everything but the choker, the bag and the chef's hat", by_others.size(), person.THINGS.size() - 3)


func _test_debug() -> void:
	var debug: GDScript = load("res://heimatlos/debug.gd")
	_new_life()
	run.life["money"] = 77
	var yours: Dictionary = run.life
	var places: Dictionary = {}
	for scene_name: String in debug.SCENES:
		var page: String = debug.start(scene_name)
		places[scene_name] = page if not page.is_empty() else "%s %s" % [run.life["place"], run.clock()]
		_open_place()
		run.save()
	_check("the debug list takes you everywhere", places, {
		"Prison": "show_new_life", "Release form": "show_release", "Home, morning": "home 06:00",
		"Greeter, level 1": "work 10:00", "Greeter, level 2": "work 10:00", "Greeter, level 3": "work 15:00",
		"Greeter, level 4": "work 15:00", "Waiter, level 1": "work 10:00", "Waiter, level 2": "work 15:00",
		"Waiter, level 3": "work 10:00", "Waiter, level 4": "work 15:00", "Waiter, normal": "work 10:00",
		"Cafeteria": "cafeteria 14:00", "Store": "store 17:00",
		"Home, evening": "home 18:00", "End of the day": "bed 18:00", "End of the life": "show_life_over",
	})
	_check("with a picture for the big card", debug.picture(debug.FEATURED) != null, true)
	var levels: Array = range(1, 5).map(func(level: int) -> int:
		debug.start("Greeter, level %d" % level)
		return load("res://heimatlos/rules.gd").level())
	_check("also to each level of the greeter", levels, [1, 2, 3, 4])
	levels = range(1, 5).map(func(level: int) -> int:
		debug.start("Waiter, level %d" % level)
		return run.life["shifts"])
	_check("and of the waiter", levels, [1, 2, 3, 4])
	var jobs: Array = ["Greeter, level 1", "Waiter, level 1", "Waiter, normal"].map(func(scene_name: String) -> Array:
		debug.start(scene_name)
		return [run.life["job"], run.knows_german()])
	_check("and to both jobs, without any German and with some", jobs, [["greeter", false], ["waiter", false], ["waiter", true]])
	_check("in a life that isn't yours", [run.is_made_up, run.life["money"] == yours["money"]], [true, false])
	run.back_to_your_life()
	_check("and that ends on the main menu", run.is_made_up, false)


func _test_sounds() -> void:
	_new_life()
	_do("player", "goes_work")
	var heard: Dictionary = { "right": [], "wrong": [] }
	var last: AudioStream = null
	var repeated: bool = false
	for i: int in 200:
		run.life["person"] = _customer("arrives")
		var said: String = ["good_day", "goodbye", ""].pick_random()
		if said.is_empty():
			place.apply_mistake()
		else:
			place.apply([{ "node": "customer", "to": said }])
		var sound: AudioStream = place.get_node("Sound").stream
		var kind: String = "right" if said == "good_day" else "wrong"
		if not sound in heard[kind]:
			heard[kind].append(sound)
		repeated = repeated or sound == last
		last = sound
	_check("four sounds for the right words", heard["right"].size() == 4 and heard["right"].all(func(sound: AudioStream) -> bool: return sound in place.right_sounds), true)
	_check("five sounds for the wrong ones", heard["wrong"].size() == 5 and heard["wrong"].all(func(sound: AudioStream) -> bool: return sound in place.wrong_sounds), true)
	_check("never the same one twice in a row", repeated, false)

	var player: AudioStreamPlayer = place.get_node("FootstepSound")
	var steps: Array = []
	var always: bool = true
	repeated = false
	for i: int in 100:
		last = player.stream
		player.stop()
		place._next_person()
		always = always and player.playing
		repeated = repeated or player.stream == last
		if not player.stream in steps:
			steps.append(player.stream)
	_check("footsteps for everyone who comes up to you, of six kinds", [always, steps.size(), repeated], [true, 6, false])


func _test_typewriters() -> void:
	var typewriter: Node = root.get_node("Typewriter")
	var names: Array = typewriter.NAMES.keys()
	var folders: Array = Array(DirAccess.get_directories_at("res://heimatlos/sounds/typewriter"))
	names.sort()
	folders.sort()
	_check("every typewriter has a folder with sounds", folders, names)
	_check("and a name of its own", range(names.size()).all(func(i: int) -> bool: return typewriter.NAMES.values().count(typewriter.NAMES.values()[i]) == 1), true)
	var missing: Array = []
	for which: String in names:
		typewriter.use(which)
		var clacks: Array = typewriter.players.map(func(player: AudioStreamPlayer) -> AudioStream: return player.stream)
		if null in clacks or clacks.any(func(clack: AudioStream) -> bool: return clacks.count(clack) > 1):
			missing.append(which)
	_check("with five different clacks", missing, [])
	typewriter.use(root.get_node("Settings").typewriter)
	var heard: Array = []
	for i: int in 200:
		typewriter.clack()
		heard.append(typewriter.last)
	_check("never the same clack twice in a row", range(1, 200).any(func(i: int) -> bool: return heard[i] == heard[i - 1]), false)
	_check("all five get heard", range(5).all(func(i: int) -> bool: return i in heard), true)


# The table of the Menu, and where each row is.
func _test_menu() -> void:
	var settings: Node = root.get_node("Settings")
	var menu: Control = load("res://menu/settings_menu.tscn").instantiate()
	root.add_child(menu)
	var wrong: Array = []
	for entry: Dictionary in menu.entries.values():
		if not entry.has("setting"):
			continue
		var value: Variant = settings.get(entry["setting"])
		if value == null or not (entry["options"].has(value) if entry.has("options") else value is bool):
			wrong.append(entry["text"])
	_check("every setting in the Menu exists, and you can pick what it is now", wrong, [])
	menu.button.button_pressed = true
	_check("each row shows what you've picked", menu.entries.keys().filter(func(row: Button) -> bool:
		return row.has_node("Picked")).map(func(row: Button) -> bool: return row.get_node("Picked").text.is_empty()).has(true), false)
	var rows: Dictionary = {}
	for where: String in ["main menu", "simulator", "heimatlos", "story", "other"]:
		menu.show_rows(where)
		rows[where] = menu.entries.keys().filter(func(row: Button) -> bool: return row.visible).map(func(row: Button) -> String: return row.text)
	var simulator: Array = ["Input language:", "Output language:", "Send speech right away:", "Stop after silence:", "Debug: speech"]
	_check("every screen has its own rows", rows, {
		"main menu": simulator, "simulator": simulator + ["Main menu"],
		"heimatlos": ["Send speech right away:", "Stop after silence:", "Debug: speech", "Voice mode:", "Colors:", "Typewriter:", "Main menu"],
		"story": ["Debug: Skar attacks", "Main menu"], "other": ["Main menu"],
	})
	menu.free()


# What's saved comes back the same, and nonsense changes nothing. Your own settings aren't touched.
func _test_settings() -> void:
	var settings: Node = root.get_node("Settings")
	var names: Array = settings._all_saved().keys()
	var now: Callable = func() -> Array: return names.map(func(name: String) -> Variant: return settings.get(name))
	var yours: Array = now.call()
	var others: Array = ["fr", "tl", true, 4, "qwen", true, "gravel", "color_blind", 1.3, PackedStringArray(["kitchen", "level_1"]), "a key"]
	_check("every setting that's saved exists", yours.has(null), false)
	for i: int in names.size():
		settings.set(names[i], others[i])
	var file: ConfigFile = settings.as_file()
	var texts: Array = names.map(func(name: String) -> String: return settings._as_text(settings.get(name)))
	for i: int in names.size():
		settings.set(names[i], yours[i])
	settings.take_from(file)
	_check("the settings in the file come back", now.call(), others)
	for i: int in names.size():
		settings.set(names[i], yours[i])
		settings._take(names[i], settings._all_saved()[names[i]], texts[i])
	_check("the ones in a browser too", now.call(), others)
	for text: String in ["", "nonsense"]:
		for name: String in ["input_language", "silence", "speech_model", "typewriter", "colors", "letters"]:
			settings._take(name, settings._all_saved()[name], text)
	_check("and nonsense doesn't change them", now.call(), others)
	settings._take("voice_mode", {}, "off")
	_check("off is saved too, so a setting can also be on by default", [settings._as_text(false), settings.voice_mode], ["off", false])
	for i: int in names.size():
		settings.set(names[i], yours[i])


func _test_store() -> void:
	_new_life()
	run.life["money"] = 7
	run.life["stock"] = ["apple", "cheese"]
	_skip_to("store")
	_do("cheese", "in_basket")
	_check("the basket can't cost more than you have", _do("cheese", "in_basket"), "It's $4 for the cheese, and you have $3 left.")
	_do("apple", "in_basket")
	_do("apple", "back_on_shelf")
	_check("you only pay on the way out", run.life["money"], 7)
	_do("player", "goes_home")
	_check("the basket is paid for", run.life["money"], 3)
	_check("the food is in the fridge", run.life["fridge"], { "apple": 1, "cheese": 1 })
	_check("shopping takes the afternoon", run.clock(), "18:00")

	_new_life()
	_skip_to("store")
	_check("eine Suppe is as good as die Suppe", [
		["Ich nehme eine Suppe.", "Ich nehme die Suppe."], ["ich nehme einen Apfel", "Ich nehme den Apfel."], ["Ein Brot, bitte!", "Das Brot, bitte."],
		["Ich nehme die Suppe.", "Ich nehme eine Suppe."],
	].map(func(pair: Array) -> bool: return place.forgives(pair[0], pair[1])), [true, true, true, true])
	_check("but the gender and the case have to be right", [
		["Ich nehme ein Suppe.", "Ich nehme die Suppe."], ["Ich nehme ein Apfel.", "Ich nehme den Apfel."], ["Ich nehme der Apfel.", "Ich nehme den Apfel."],
		["Ich nehme eine Trauben.", "Ich nehme die Trauben."], ["Suppe", "die Suppe"], ["Ich nehmen eine Suppe.", "Ich nehme die Suppe."],
	].map(func(pair: Array) -> bool: return place.forgives(pair[0], pair[1])), [false, false, false, false, false, false])


# What the pictures of home, the store and the cafeteria show.
func _test_rooms() -> void:
	_new_life()
	run.life["money"] = 20
	run.life["fridge"] = { "apple": 2, "egg": 1, "sausage": 1 }
	place.draw()
	var kitchen: Node2D = place.get_node("Kitchen")
	var living_room: Node2D = place.get_node("LivingRoom")
	_check("the morning starts at the open fridge", [kitchen.visible, living_room.visible, kitchen.get_node("InFridge").get_child_count()], [true, false, 3])
	_check("with a label for what you have two of", place.tags().map(func(tag: Dictionary) -> String: return tag["text"]), ["×2"])
	_do("sausage", "cooked")
	_check("you cook at the stove", [kitchen.get_node("Heimatlos").frame_coords.y, kitchen.get_node("Pan").visible, place.view_tall == place.KITCHEN_ON_PHONE["stove"]], [1, true, true])
	_do("fridge", "closed")
	_check("a closed fridge shows nothing", [kitchen.get_node("InFridge").get_child_count(), place.tags()], [0, []])
	_do("book", "read")
	_check("you read in the living room", [living_room.visible, living_room.get_node("Heimatlos").frame_coords.y, living_room.get_node("Book").visible, living_room.get_node("Cat").visible], [true, 1, false, false])
	_skip_to("home")
	kitchen = place.get_node("Kitchen")
	living_room = place.get_node("LivingRoom")
	_check("in the evening you sit there with the cat at the window", [living_room.visible, living_room.get_node("Heimatlos").frame_coords.y, living_room.get_node("Cat").visible], [true, 0, true])
	_do("cat", "has_company")
	_check("and then the cat is on your lap", [living_room.get_node("Heimatlos").frame_coords.y, living_room.get_node("Cat").visible], [2, false])
	_do("apple", "eaten")
	_check("eating takes you back to the kitchen", kitchen.visible, true)

	run.life["fridge"] = {}
	for item: String in Food.ALL:
		run.life["fridge"][item] = 1
	var places: Dictionary = place._in_fridge()
	_check("a full fridge says how much more there is", place.tags().map(func(tag: Dictionary) -> String: return tag["text"]), ["+%d more" % (Food.ALL.size() - places.size())])
	_check("and nothing sticks out of it", places.keys().all(func(item: String) -> bool:
		var half: float = Food.picture(item).get_width() / 2.0
		return places[item].x - half >= place.SHELVES[0].x and places[item].x + half <= place.SHELVES[0].x + place.SHELF_WIDTH), true)

	_new_life()
	run.life["money"] = 20
	run.life["stock"] = ["apple", "milk", "egg", "eggs"]
	_skip_to("store")
	var colors: Dictionary = {}
	for tag: Dictionary in place.tags():
		colors[tag["text"]] = tag["color"].to_html(false)
	_check("the labels have the color of the gender", colors, { "Apfel  $2": "123656", "Milch  $3": "90272d", "Ei  $2": "31693f", "Eier  $5": "d8a443" })
	_do("apple", "in_basket")
	_do("milk", "in_basket")
	for is_wide: bool in [true, false]:
		place.set_wide(is_wide)
		var basket: Node2D = place.get_node("InHand" if is_wide else "OnFloor")
		_check("the basket %s" % ("is in your hand" if is_wide else "is on the floor on a phone"), [basket.visible, basket.get_node("Food").get_child_count(), place.tags()[-1]["at"] == place.TOTAL_AT[is_wide]], [true, 2, true])

	var vests: Array = []
	for where: String in ["store", "cafeteria"]:
		_new_life()
		_skip_to(where)
		vests.append(place.get_node("InHand/Heimatlos" if where == "store" else "Heimatlos").frame_coords.y)
	_check("you have the vest on", vests, [0, 0])
	_new_life()
	_skip_to("cafeteria")
	_check("everyone in the cafeteria has a bowl, and you don't yet", [place.get_node("Others").get_child_count(), place.get_node("Soup").visible], [place.SEATS.size() * 2, false])
	_do("soup", "ordered")
	_check("until you ask for one", place.get_node("Soup").visible, true)
	run.new_life("nonbinary", "greeter", true, 100)
	_check("the eyes you saw in the prison stay", run.life["eyes"], 100)


func _test_night() -> void:
	_new_life()
	_skip_to("home")
	_do("book", "read")
	_check("the book is for once a day", _do("book", "read"), "That's enough reading for today.")
	_do("player", "goes_bed")
	run.sleep()
	_open_place()
	_check("but the next day you can again", _do("book", "read"), "")


func _test_pictures() -> void:
	var missing: Array = []
	for item: String in Food.ALL.keys() + Food.COOKED.values():
		if not ResourceLoader.exists("res://heimatlos/images/food/%s.png" % item):
			missing.append(item)
	# These need the autoloads too, so they can't be named here.
	var person: GDScript = load("res://heimatlos/person.gd")
	var things: Array = person.THINGS.keys()
	for thing: String in things + [person.EMPTY_HANDS]:
		if not ResourceLoader.exists("res://heimatlos/images/people/%s.png" % thing):
			missing.append(thing)
		if (thing == person.EMPTY_HANDS or person.THINGS[thing]["row"] in ["head", "eyes", "neck"]) \
				and not thing in person.NEVER_BY_CHANCE \
				and not ResourceLoader.exists("res://heimatlos/images/people/front/%s.png" % thing):
			missing.append(thing + " from the front")
	for thing: String in load("res://heimatlos/rules.gd").ITEMS:
		for folder: String in ["front", "with_bag"]:
			if not ResourceLoader.exists("res://heimatlos/images/people/%s/%s.png" % [folder, thing]):
				missing.append("%s in %s" % [thing, folder])
	_check("everything has a picture", missing, [])

	_new_life()
	_do("player", "goes_work")
	var unknown: Array = []
	for kind: String in place.PEOPLE:
		for scene: String in place.PEOPLE[kind]["scene"]:
			for thing: String in place.PEOPLE[kind]["scene"][scene]:
				if not thing in things:
					unknown.append(thing)
	_check("the texts only mention clothes that exist", unknown, [])

	var sold: Dictionary = {}
	var sizes: Dictionary = {}
	for i: int in 500:
		var stock: Array = Food.pick_stock()
		sizes[stock.size()] = true
		for item: String in stock:
			sold[item] = true
	_check("the store sells everything at some point", sold.size(), Food.ALL.size())
	_check("and always eight things a day", sizes.keys(), [8])


# Rolls so many people that chance hardly matters, always the same ones.
func _test_people() -> void:
	seed(1)
	var person: GDScript = load("res://heimatlos/person.gd")
	var many: int = 20000
	var genders: Dictionary = { "male": 0, "female": 0, "nonbinary": 0 }
	var tall: Dictionary = genders.duplicate()
	var worn: Dictionary = { "male": {}, "female": {}, "nonbinary": {} }
	var rows: Dictionary = {}
	var rare: int = 0
	var steps: Dictionary = {}
	var is_doubled: bool = false
	var free_mouths: int = 0
	var full_mouths: int = 0
	for i: int in many:
		var someone: Dictionary = person.roll()
		var gender: String = someone["gender"]
		genders[gender] += 1
		if someone["eyes"] == 100:
			tall[gender] += 1
		for step: int in someone["bone"]:
			steps[step] = steps.get(step, 0) + 1
		var taken: Array = []
		for thing: String in someone["wears"]:
			var row: String = person.THINGS[thing]["row"]
			is_doubled = is_doubled or row in taken
			taken.append(row)
			rows[row] = rows.get(row, 0) + 1
			rare += 1 if person.THINGS[thing].has("rare") else 0
			worn[gender][thing] = true
		if someone["wears"].any(func(thing: String) -> bool: return person.THINGS[thing].has("at_mouth")):
			full_mouths += 1 if "mouth" in taken else 0
		else:
			free_mouths += 1
	_check_near("2% are non-binary", genders["nonbinary"], many * 0.02)
	_check_near("the rest are men and women, half and half", genders["male"], many * 0.49)
	_check_near("5 in 6 men have the 100 eyes", tall["male"], genders["male"] * 0.825)
	_check_near("5 in 6 women have the 50 eyes", genders["female"] - tall["female"], genders["female"] * 0.845)
	_check_near("non-binary people have either", tall["nonbinary"], genders["nonbinary"] * 0.49)
	_check_near("the head has something as often as it should", rows["head"], many * person.CHANCES["head"])
	_check_near("and the eyes", rows["eyes"], many * person.CHANCES["eyes"])
	_check_near("and the neck", rows["neck"], many * person.CHANCES["neck"])
	_check_near("and the hand", rows["hand"], many * person.CHANCES["hand"])
	_check_near("and the mouth, if nothing is held up to it", rows["mouth"], free_mouths * person.CHANCES["mouth"])
	_check("and never if something is", full_mouths, 0)
	_check_near("few hats are rare ones", rare, rows["head"] * person.RARE)
	_check("nobody has two things in the same place", is_doubled, false)

	var by_chance: Array = person.THINGS.keys().filter(func(thing: String) -> bool: return not thing in person.NEVER_BY_CHANCE)
	for gender: String in worn:
		var can_have: Array = by_chance.filter(func(thing: String) -> bool:
			return gender == "nonbinary" or person.THINGS[thing].get("who", gender) == gender)
		var has: Array = worn[gender].keys()
		can_have.sort()
		has.sort()
		_check("%s: everything they can wear, and nothing else" % gender, has, can_have)

	_check("there are 11 steps of bone color", steps.size(), 11)
	_check_near("Heimatlos's step comes up the most", steps[0], many * 2 * 0.225)
	_check("a far end hardly ever does", steps[-5] + steps[5] < many * 2 * 0.015, true)
	var bone: Callable = func(warm: int, light: int, health: String) -> Array:
		return person.bone_colors([warm, light], health).map(func(color: Color) -> String: return color.to_html(false))
	_check("the middle is Heimatlos", bone.call(0, 0, "healthy"), ["ecedf0", "bec1ca"])
	_check("the warmest", bone.call(-5, 0, "healthy"), ["edd9a6", "bda87a"])
	_check("both steps are added", bone.call(-2, -1, "healthy"), ["ece3cd", "bfb194"])
	_check("sick", bone.call(0, 0, "sick"), ["b2c4aa", "8ca184"])
	_check("dying", bone.call(0, 0, "dying"), ["5e5f60", "4c4d51"])
	_check("everyone is the same when they're dead", bone.call(5, 5, "dead"), ["000000", "000000"])

	var greeter: GDScript = load("res://heimatlos/places/greeter.gd")
	for text: Array in [["An old man comes in.", "male"], ["An old woman is on her way out.", "female"],
			["A boy runs through the door.", "male"], ["A customer comes in.", ""]]:
		_check("who it is: " + text[0], greeter.who_is(text[0]), text[1])
	var wrong_people: Array = []
	for kind: String in greeter.PEOPLE:
		for scene: String in greeter.PEOPLE[kind]["scene"]:
			for i: int in 50:
				var wears: Array = greeter.PEOPLE[kind]["scene"][scene]
				var someone: Dictionary = person.roll(wears, greeter.who_is(scene))
				if not wears.all(func(thing: String) -> bool: return thing in someone["wears"]) \
						or not greeter.who_is(scene) in ["", someone["gender"]] \
						or "pipe" in someone["wears"] and not (wears.is_empty() and greeter.who_is(scene).is_empty()):
					wrong_people.append(scene)
	_check("and the people fit the texts", wrong_people, [])
	randomize()


func _test_colors() -> void:
	var person: GDScript = load("res://heimatlos/person.gd")
	var food: GDScript = load("res://heimatlos/food.gd")
	var palette: GDScript = load("res://heimatlos/palette.gd")
	var in_words: Callable = func(colors: Array) -> Array: return colors.map(func(color: Color) -> String: return color.to_html(false))
	var painted: Callable = func(from: String) -> Array: return in_words.call(Array(palette.material_in("store").get_shader_parameter(from)))
	for test: Array in [
			["muted", ["90272d", "592028"], ["66275c", "3f173c", "66275c", "3f173c"], "31693f", "db5142"],
			["original", ["960018", "5f0a1c"], ["620654", "3a0333", "620654", "3a0333"], "00663a", "e82630"],
			["color_blind", ["ff3333", "b02430"], ["4d33ff", "8f80ff", "33ffeb", "1faa9e"], "33ffeb", "db5142"]]:
		palette.use(test[0])
		_check("%s: die Blume" % test[0], in_words.call(person.colors_of("flower")), test[1])
		_check("%s: der/das Joghurt" % test[0], in_words.call(person.colors_of("yogurt")), test[2])
		_check("%s: the price tag of das Brot" % test[0], food.color("bread").to_html(false), test[3])
		_check("%s: the pictures are drawn in the original colors" % test[0], [painted.call("drawn")[0], painted.call("drawn")[10]], ["003153", "e82630"])
		_check("%s: and the vest is shown in this one" % test[0], painted.call("shown")[10], test[4])
	palette.use("muted")

	# The rooms are drawn in grays, and all their shades come from the wall color.
	for test: Array in [
			["home", ["415267", "5e6f85", "7c8fa3", "a3b2c4", "c8d2dd"]],
			["greeter", ["414968", "5e6686", "7c86a4", "a3abc5", "c9cede"]],
			["prison", ["424168", "5f5e86", "7c7da4", "a3a3c5", "c9c9de"]],
			["restaurant", ["524168", "705e86", "8c7ca4", "b1a3c5"]],
			["end", ["252f3f", "333d4d", "424c5c", "545d6c", "c8d2dd", "606f81"]]]:
		_check("the shades of the walls: %s" % test[0], in_words.call(palette.shades(test[0])).slice(0, test[1].size()), test[1])
	var without_file: Array = palette.PICTURES.keys().filter(func(picture: String) -> bool:
		return palette.material_for(load("res://heimatlos/images/%s.png" % picture)) == null)
	_check("the pictures on the cards and pages have the colors of their place", without_file, [])
	_check("and a picture of another game doesn't", palette.material_for(null), null)

	var without_middle: Array = []
	for thing: String in person.THINGS:
		if "/" in person.THINGS[thing]["article"]:
			for column: int in 2:
				var picture: Texture2D = load("res://heimatlos/images/people/%s.png" % thing)
				var middle: float = person._middle_of(picture, column) - column * picture.get_width() / 2.0
				if middle <= 0 or middle >= picture.get_width() / 2.0:
					without_middle.append(thing)
	_check("every thing with more than one gender has two halves", without_middle, [])


func _test_accents() -> void:
	var llm: Node = root.get_node("Llm")
	_check("no sounds", llm.only_words("[Musik] Auf... Wiedersehen (lacht), der Herr [Türklingel]!"), "Auf Wiedersehen, der Herr!")
	_check("only sounds", llm.only_words("[Musik]. ♪ (Glocke läutet) *klingelt*"), "")
	_check("a number is a word", llm.only_words("20"), "20")
	_check("no accent that German doesn't have", llm.without_foreign_accents("Halló, Señor Dvořák! HALLÓ!", "de"), "Hallo, Senor Dvorak! HALLO!")
	_check("the ones it has stay", llm.without_foreign_accents("Schöne Grüße, Ärzte im Café – „tschüß“ für 3 €…", "de"), "Schöne Grüße, Ärzte im Café – „tschüß“ für 3 €…")
	_check("every language has its own", llm.without_foreign_accents("Señor, ¿está aquí?", "es"), "Señor, ¿está aquí?")


# What the speech model is told to expect.
func _test_key_terms() -> void:
	var llm: Node = root.get_node("Llm")
	_check("a short sentence stays whole", llm.key_terms(["Ich hätte gern eine Suppe."]), PackedStringArray(["Ich hätte gern eine Suppe"]))
	_check("a long one is cut in two", llm.key_terms(["Nein, ich wohne mit einer Katze."]), PackedStringArray(["Nein, ich wohne", "mit einer Katze"]))
	_check("only the words around a gap", llm.key_terms(["Das macht … Dollar.", "Ich nehme den …"]), PackedStringArray(["Das macht", "Dollar", "Ich nehme den"]))
	_check("nothing twice", llm.key_terms(["Hallo!", "Hallo."]), PackedStringArray(["Hallo"]))

	_new_life()
	_do("player", "goes_work")
	var terms: PackedStringArray = llm.key_terms(place.expected())
	for term: String in ["Guten Tag", "Auf Wiedersehen", "Super Hut", "Toller Hut", "Ich liebe deinen Hut", "Schöner Rucksack", "Ich liebe deine Handtasche", "Schönes Skateboard"]:
		_check("the greeter's list has " + term, terms.has(term), true)
	var things: Dictionary = load("res://heimatlos/person.gd").THINGS
	_check("and everything else the rules can ask for", load("res://heimatlos/rules.gd").ITEMS.all(func(thing: String) -> bool:
		return Array(terms).any(func(term: String) -> bool: return term.ends_with(" " + things[thing]["noun"]))), true)
	run.life["person"] = _customer("leaves")
	_check("the same for every customer", llm.key_terms(place.expected()), terms)

	# Every place of a day.
	var too_long: Array = []
	var without: Array = []
	_new_life()
	while not _is_at("bed"):
		terms = llm.key_terms(place.expected())
		too_long.append_array(Array(terms).filter(func(term: String) -> bool:
			return term.split(" ").size() > 5 or term.length() > 50 or term.is_empty()))
		if terms.is_empty() and not place.phrases().is_empty():
			without.append(run.life["place"])
		_skip_to(run.next_places()[0])
	_check("no term is too long for Scribe", too_long, [])
	_check("every place with phrases has a list", without, [])


# What's in the list with the phrases.
func _test_phrases() -> void:
	_new_life()
	_check("the first morning", _list(), [
		"Eat the apple", "Read the book", "Go to work (Starts at 10:00)",
	])
	_do("fridge", "closed")
	_check("a closed fridge comes first", _list()[0], "Open the fridge")
	_do("player", "goes_work")
	_check("the greeter", _list(), ["Say hello"])
	while place._is_serving():
		_serve()
	_check("there's nothing to say after a shift", _list(), [])
	_do("player", "goes_cafeteria")
	_check("the cafeteria", _list(), ["Ask for the soup"])
	_do("soup", "ordered")
	_check("after the soup", _list(), ["Answer your neighbor"])
	run.life["stock"] = ["apple", "cheese"]
	_skip_to("store")
	_check("the store", _list(), ["Take something", "Check out", "Go home"])
	run.life["money"] = 4
	_do("cheese", "in_basket")
	_check("with an empty wallet and a full basket", _list(), ["Put something back", "Check out ($4 for your basket)", "Go home ($4 for your basket)"])
	_do("player", "goes_home")
	run.life["fridge"] = { "ham": 1, "sausage": 1, "milk": 1 }
	_check("the evening", _list(), [
		"Eat the ham", "Cook the sausage", "Drink the milk", "Spend time with the cat",
		"Give the cat the ham", "Give the cat the milk", "Read the book", "Go to bed",
	])


func _list() -> Array:
	return place.phrases().map(func(phrase: Dictionary) -> String:
		return phrase["name"] if phrase["detail"].is_empty() else "%s (%s)" % [phrase["name"], phrase["detail"]])


# A tap on the German copies it, or says it out loud in voice mode. The sound is already there,
# so nothing is asked for.
func _test_saying_phrases() -> void:
	var settings: Node = root.get_node("Settings")
	var llm: Node = root.get_node("Llm")
	var voice_mode_before: bool = settings.voice_mode
	var menu: Control = load("res://heimatlos/phrase_menu.tscn").instantiate()
	root.add_child(menu)
	# This one needs Run, which doesn't exist yet when this file is read.
	var voices: GDScript = load("res://heimatlos/voices.gd")
	_new_life()
	run.life["gender"] = "male"
	var says: Array = ["Eine Suppe, bitte.", "Ich möchte eine Suppe."]
	var men: Array = says.map(func(german: String) -> String: return voices._of(german)["man"])
	var women: Array = says.map(func(german: String) -> String: return voices._of(german)["woman"])
	menu.show_phrases([{ "name": "Ask for the soup", "detail": "", "says": says }] as Array[Dictionary])
	menu.button.button_pressed = true

	menu.show_phrases([{ "name": "Ask for the soup", "detail": "", "says": says }, { "name": "Go home", "detail": "", "says": [] }] as Array[Dictionary], "Go home")
	menu._pick("")
	var types: Array = menu.rows.find_children("*", "Button", true, false).map(func(row: Button) -> StringName: return row.theme_type_variation)
	_check("a new phrase is gold in the list", types, [&"PhraseRow", &"NewPhraseRow"])
	menu.show_phrases([{ "name": "Ask for the soup", "detail": "", "says": says }] as Array[Dictionary])

	menu.mark(true)
	_check("a text can turn the button gold", menu.button.theme_type_variation, &"GoldButton")
	menu.mark(false)
	_check("and it turns brown again", menu.button.theme_type_variation, &"")

	settings.voice_mode = false
	_tap_german(menu, 0)
	_check("a tap copies", [menu.copied, menu.said], [says[0], ""])
	settings.voice_mode = true
	_tap_german(menu, 0)
	_check("and says it in voice mode, in a man's voice", [menu.copied, menu.said, menu.said_by, menu.voice.stream], ["", says[0], men[0], voices.recording(says[0], men[0])])
	_tap_german(menu, 1)
	_check("another tap says that one", [menu.said, menu.voice.stream], [says[1], voices.recording(says[1], men[1])])
	_check("in another voice", men[0] != men[1], true)
	run.life["gender"] = "female"
	_tap_german(menu, 1)
	_check("a woman hears a woman", [menu.said_by, menu.voice.stream], [women[1], voices.recording(says[1], women[1])])
	_check("and they're recordings", [menu.voice.stream != null, llm.get_child_count()], [true, 0])
	menu.voice.finished.emit()
	_check("once the voice is done, no speaker is dark", menu.said, "")
	_tap_german(menu, 1)
	menu.hush()
	_check("the mic stops it", [menu.said, menu.voice.playing], ["", false])

	says = ["Ich nehme die Suppe.", "Ich will eine Suppe."]
	menu.show_phrases([{ "name": "Ask for the soup", "detail": "", "says": says }] as Array[Dictionary])
	_check("a new phrase isn't recorded", voices.recording(says[0], voices.who_says(says[0])), null)
	_tap_german(menu, 0)
	_tap_german(menu, 0)
	_check("two taps ask for a new sound once", [menu.said, llm.is_speaking(), llm.get_child_count()], [says[0], true, 1])
	_tap_german(menu, 1)
	_check("another new one waits for it", [menu.said, llm.get_child_count()], [says[1], 1])
	_check("in a woman's voice", menu.said_by, voices._of(says[1])["woman"])
	llm.cancel()
	_check("and can be asked for again after a cancel", llm.is_speaking(), false)
	menu.heard.clear()
	menu.free()
	settings.voice_mode = voice_mode_before

	_check("file names have no umlauts", voices.file_name("Ich lege den … zurück."), "ich_lege_den_zurueck")
	run.life["gender"] = "nonbinary"
	var phrases: Array = voices._phrases.keys()
	var heard: Array = phrases.map(voices.who_says)
	_check("nonbinary Heimatlos hears men and women", ["man", "woman"].map(func(who: String) -> bool:
		return phrases.any(func(german: String) -> bool: return voices.who_says(german) == voices._of(german)[who])), [true, true])
	_check("and always the same one for a phrase", phrases.map(voices.who_says), heard)
	var missing: Array = []
	run.life["block"] = run.EVENING
	run.life["fridge"] = { "milk": 1, "fish": 1, "noodles": 1 }
	run.life["pan"] = { "sausage": 1 }
	for phrase: Dictionary in place.phrases():
		for german: String in phrase["says"]:
			for who: String in ["man", "woman"]:
				if voices.recording(german, voices._of(german)[who]) == null:
					missing.append(german)
	_check("everything you can say in the evening is recorded", missing, [])


func _tap_german(menu: Control, index: int) -> void:
	menu._pick("Ask for the soup")
	var german: Array = menu.rows.find_children("*", "Button", true, false).filter(func(row: Button) -> bool:
		return row.theme_type_variation == &"GermanRow")
	german[index].pressed.emit()


func _test_saving() -> void:
	# A day and a half, with something in the basket, in the pan and in the fridge.
	_new_life()
	run.life["money"] = 20
	run.life["stock"] = ["bread", "sausage", "sausage"]
	var changed: Array = []
	for stop: int in 10:
		var before: Dictionary = run.life.duplicate(true)
		if _after_loading(before) != before:
			changed.append("%s %s" % [before["place"], run.clock() if run.exists() else "is gone"])
			run.life = before
		if _is_at("bed"):
			run.sleep()
			_open_place()
			continue
		if _is_at("store"):
			_do("bread", "in_basket")
			_do("sausage", "in_basket")
		elif _is_at("home") and run.has("sausage"):
			_do("sausage", "cooked")
		_skip_to(run.next_places()[0])
	_check("a saved life is the same afterwards, wherever you are", changed, [])

	var life: Dictionary = run.life.duplicate(true)
	var still_there: Array = []
	for key: String in run._blank_life():
		var without: Dictionary = life.duplicate(true)
		without.erase(key)
		if not _after_loading(without).is_empty():
			still_there.append(key)
	for key: String in run._blank_day():
		var without: Dictionary = life.duplicate(true)
		without["today"].erase(key)
		if not _after_loading(without).is_empty():
			still_there.append("today: " + key)
	_check("one that misses anything is ignored", still_there, [])
	for gone: Dictionary in [
			{ "job": "cashier" }, { "job": "guard" }, { "place": "interview" }, { "pan": 1 }, { "stock": ["apple", "tuna"] },
			{ "fridge": { "water": 2 } }, { "basket": { "muesli": 1 } }, { "rules": { "things": ["straw_hat"], "item": "choker" } }]:
		_check("one with something that's gone is ignored: %s" % [gone], _after_loading(life.merged(gone, true)), {})
	run._read("[1, 2]")
	_check("so is anything that isn't a life", run.life, {})
	_check("and this one is fine", _after_loading(life), life)


# The life you have when this one was saved, or {} if it's ignored.
func _after_loading(life: Dictionary) -> Dictionary:
	run.life = {}
	run._read(JSON.stringify(life))
	return run.life


func _try_players(lives: int) -> void:
	print("\nHow many days they live: the shortest tenth, the middle, the longest tenth")
	for percent: int in [40, 50, 70, 90]:
		skill = percent / 100.0
		skill_after = minf(0.95, skill + 0.3)
		var days: Array = range(lives).map(func(_i: int) -> int: return _play_life(true))
		days.sort()
		print("%d%% right: %d, %d, %d" % [percent, days[lives / 10], days[lives / 2], days[lives * 9 / 10]])
