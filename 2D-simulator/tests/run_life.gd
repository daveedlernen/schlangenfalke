extends SceneTree
# Checks the rules of a life, and plays whole lives, without the LLM:
#   godot --headless --path 2D-simulator -s tests/run_life.gd
#
# With LIVES=200 in the environment it also plays that many lives for each kind of
# player, and prints how long they last. That's for trying out other numbers in run.gd.

var run: Node
var place: Node = null
var total: int = 0
var wrong: int = 0

# How the player types: how often a sentence is right, and how often right after a
# correction.
var skill: float = 1.0
var skill_after: float = 1.0


func _init() -> void:
	# Run only exists once the first frame starts.
	_start.call_deferred()


func _start() -> void:
	await process_frame
	run = root.get_node("Run")
	run.saves = false
	_test_two_sides_of_the_coin()
	_test_food()
	_test_time()
	_test_work()
	_test_store()
	_test_night()
	_test_better_job()
	_test_reading()
	_test_saving()
	if OS.has_environment("LIVES"):
		_try_players(OS.get_environment("LIVES").to_int())
	if place != null:
		place.free()
	print("\n%d of %d right" % [total - wrong, total])
	quit(1 if wrong > 0 else 0)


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
		place = load("res://scenes/%s.tscn" % run.life["place"]).instantiate()
		root.add_child(place)


# A sentence without a mistake. Returns why it wasn't possible, or "".
func _do(node: String, to: String) -> String:
	var before: String = run.life["place"]
	var result: Dictionary = place.apply([{ "node": node, "to": to }])
	place.finish_turn()
	if run.life["place"] != before:
		_open_place()
	return result["refused"]


func _make_mistake() -> void:
	var before: String = run.life["place"]
	place.apply_mistake()
	place.finish_turn()
	if run.life["place"] != before:
		_open_place()


# Tries until the sentence is right, or until the time in this place is up.
func _try(node: String, to: String) -> bool:
	var before: String = run.life["place"]
	var block: int = run.life["block"]
	var chance: float = skill
	while run.life["place"] == before and run.life["block"] == block:
		if randf() < chance:
			return _do(node, to).is_empty()
		_make_mistake()
		chance = skill_after
	return false


func _is_at(where: String) -> bool:
	return run.life["place"] == where


# What the customer in front of you needs.
func _serve() -> void:
	if randf() < skill:
		var kind: String = run.life["person"]["kind"]
		var expected: Array = place.PEOPLE[kind]["expects"]
		_do("customer", "good_day" if "good_day" in expected else expected[0])
	else:
		_make_mistake()


# One day of a player who does everything there is to do. Returns the days they lived
# if they don't wake up again, and otherwise 0.
func _play_day(goes_to_work: bool) -> int:
	if run.life["hunger"] >= 2:
		for item: String in ["apple", "tuna"]:
			if _is_at("home") and run.has(item):
				_try("apple" if item == "apple" else "tuna", "eaten")
				break
	if goes_to_work and _is_at("home") and run.life["block"] <= run.MIDDAY:
		_do("player", "goes_work")
		while _is_at("work") and place._is_serving():
			_serve()
	if run.life["block"] <= run.MIDDAY and run.why_not_go("cafeteria").is_empty():
		_do("player", "goes_cafeteria")
		_try("soup", "ordered")
	if run.life["block"] < run.EVENING and run.why_not_go("store").is_empty():
		_do("player", "goes_store")
		_shop()
	while run.life["block"] < run.EVENING:
		_do("player", "waits" if _is_at("home") else "goes_home")
	if _is_at("home") and run.has("sausage") and run.life["energy"] > 0:
		_try("sausage", "cooked")
	while _is_at("home") and run.life["hunger"] + run.BLOCK_HUNGER > run.HUNGRY:
		if run.life["pan"] > 0:
			_try("sausage", "eaten")
		elif run.has("tuna") or run.has("apple"):
			_try("tuna" if run.has("tuna") else "apple", "eaten")
		else:
			break
	if _is_at("home") and run.life["energy"] > 0:
		_try("cat", "has_company")
	if _is_at("home"):
		_do("player", "goes_bed")
	var days: int = run.sleep()
	if days == 0:
		_open_place()
	return days


# Buys what fills you up the most for the money, until it's enough for the evening.
func _shop() -> void:
	while _is_at("store"):
		var fills: int = 0
		for owned: Dictionary in [run.life["fridge"], run.life["basket"]]:
			for item: String in owned:
				fills += owned[item] * run.FOOD[item]["fills"]
		var evening: int = run.life["hunger"] + (run.EVENING + 1 - run.life["block"]) * run.BLOCK_HUNGER
		var best: String = ""
		for item: String in run.FOOD:
			if item == "sausage" and (run.life["energy"] < 1 or run.has(item) or run.life["basket"].has(item)):
				continue
			if run.basket_total() + run.price(item) > run.life["money"]:
				continue
			if best.is_empty() or _value(item) > _value(best):
				best = item
		if best.is_empty() or evening - fills <= run.HUNGRY or not _try(best, "in_basket"):
			break
	if _is_at("store"):
		_do("player", "goes_home")


func _value(item: String) -> float:
	return float(run.FOOD[item]["fills"]) / run.price(item)


func _play_life(stipend: bool, goes_to_work: bool, most_days: int = 60) -> int:
	_new_life(stipend)
	for day: int in most_days:
		var days: int = _play_day(goes_to_work)
		if days > 0:
			return days
	return most_days


# The tests

func _test_two_sides_of_the_coin() -> void:
	skill = 0.0
	skill_after = 0.0
	_check("no stipend and every sentence wrong: dead on day 3", _play_life(false, true), 3)
	skill = 1.0
	skill_after = 1.0
	_check("a stipend and no work: dead on day 3", _play_life(true, false), 3)
	_check("a stipend and every sentence right at work: alive after 14 days", _play_life(true, true, 14), 14)


func _test_food() -> void:
	_new_life()
	_check("a life starts with €1", run.life["money"], 1)
	_check("a life starts with 7 energy", run.life["energy"], 7)
	_do("apple", "eaten")
	_check("the apple takes off 2", run.life["hunger"], 2)
	_check("the apple is gone", _do("apple", "eaten"), "There's no apple in the house.")
	run.life["fridge"] = { "sausage": 1 }
	run.life["hunger"] = 9
	_check("a raw sausage can't be eaten", _do("sausage", "eaten"), "The sausage is raw. It has to be cooked first.")
	_do("fridge", "closed")
	_check("a closed fridge", _do("sausage", "cooked"), "The fridge is closed.")
	_do("fridge", "open")
	_do("sausage", "cooked")
	_check("cooking costs 1 energy", run.life["energy"], 6)
	_do("sausage", "eaten")
	_check("the sausage takes off 5", run.life["hunger"], 4)
	run.life["day"] = 8
	_check("in the second week an apple costs €3", run.price("apple"), 3)
	_check("in the second week the soup takes off 3", run.soup_fills(), 3)


func _test_time() -> void:
	_new_life()
	_check("the day starts at 6:00", run.clock(), "06:00")
	_make_mistake()
	_check("a mistake takes time", run.clock(), "06:24")
	for i: int in 9:
		_make_mistake()
	_check("after ten sentences it's midday", run.clock(), "10:00")
	_check("a block makes you 2 hungrier", run.life["hunger"], 6)
	_check("the store is open at midday", run.why_not_go("store"), "")
	_check("the cat only comes in the evening", _do("cat", "has_company"), "The cat isn't here. It only comes in the evening.")
	_do("player", "waits")
	_check("waiting ends the block", run.clock(), "14:00")
	_check("the shift is over", _do("player", "goes_work"), "It's too late. Your shift is from 10:00 to 14:00.")
	_do("player", "waits")
	_check("the store closes at 18:00", _do("player", "goes_store"), "The store is closed. It's open until 18:00.")
	for i: int in 9:
		_make_mistake()
	_check("the evening ends in bed", run.life["place"], "bed")


func _test_work() -> void:
	for job: String in ["greeter", "guard", "cashier"]:
		_new_life(true, job)
		_do("player", "goes_work")
		_check("%s: work costs 4 energy" % job, run.life["energy"], 3)
		var customers: int = 0
		while place._is_serving():
			_serve()
			customers += 1
		_check("%s: there are 8 customers" % job, customers, 8)
		_check("%s: each one pays" % job, run.life["money"], 1 + 8 * run.WAGES[job])
	_do("player", "works_on")
	while place._is_serving():
		_serve()
	_check("working through lunch is 2 more", run.life["money"], 1 + 10 * 2)
	_check("after that it's 14:00", run.clock(), "14:00")

	_new_life()
	_do("player", "goes_work")
	_make_mistake()
	_check("a customer who gets a mistake doesn't pay", run.life["money"], 1)
	run.life["person"] = { "kind": "arrives", "look": "plum", "scene": "", "price": 3 }
	place.apply([{ "node": "customer", "to": "good_day" }, { "node": "customer", "to": "hello" }])
	_check("two greetings in one sentence pay once", run.life["money"], 2)
	run.life["money"] = 1
	run.life["person"] = { "kind": "leaves", "look": "plum", "scene": "", "price": 3 }
	_do("customer", "good_day")
	_check("a customer who gets the wrong words doesn't pay", run.life["money"], 1)
	run.life["used"] = 6
	run.life["person"] = { "kind": "arrives", "look": "plum", "scene": "", "price": 3 }
	_do("customer", "good_morning")
	_check("it isn't morning after 12:00", run.life["money"], 1)
	_check("lunch comes after that", place._is_serving(), true)


func _test_store() -> void:
	_new_life()
	run.life["money"] = 7
	run.life["block"] = run.AFTERNOON
	_do("player", "goes_store")
	_check("the store costs 1 energy", run.life["energy"], 6)
	_do("tuna", "in_basket")
	_check("the basket can't cost more than you have", _do("tuna", "in_basket"), "The tuna costs €4, and you have €3 left.")
	_do("apple", "in_basket")
	_do("apple", "back_on_shelf")
	_check("you only pay on the way out", run.life["money"], 7)
	_do("player", "goes_home")
	_check("the basket is paid for", run.life["money"], 3)
	_check("the food is in the fridge", run.life["fridge"], { "apple": 1, "tuna": 1 })
	_check("shopping takes the afternoon", run.clock(), "18:00")
	_do("player", "goes_bed")
	run.sleep()

	_open_place()
	_do("player", "waits")
	_do("player", "goes_store")
	_do("apple", "in_basket")
	while _is_at("store"):
		_make_mistake()
	_check("when the store closes you're at home", run.life["place"], "home")
	_check("and the basket is paid for", run.life["fridge"]["apple"], 2)


func _test_night() -> void:
	_new_life()
	run.life["block"] = run.EVENING
	run.life["hunger"] = 3
	_do("cat", "has_company")
	_check("the cat costs 1 energy", run.life["energy"], 6)
	_do("book", "read")
	_check("the book is for once a day", _do("book", "read"), "That's enough reading for today.")
	_do("player", "goes_bed")
	_check("the evening makes you 2 hungrier", run.life["hunger"], 5)
	run.sleep()
	_check("the cat and the book are good for you", run.life["health"], 5)
	_check("more Gesundheit is more energy", run.life["energy"], 9)
	_check("the night makes you 2 hungrier", run.life["hunger"], 7)
	_open_place()
	_do("player", "goes_bed")
	_check("sleeping all day makes you hungry", run.life["hunger"], 10)
	run.sleep()
	_check("a hungry night takes off 1", run.life["health"], 4)


func _test_better_job() -> void:
	_new_life()
	run.life["block"] = run.EVENING
	_check("you can't apply without an ad", _do("application", "sent").is_empty(), false)
	for i: int in 3:
		_do("job_ad", "read")
	_do("application", "sent")
	_check("three ads and an application cost 4 energy", run.life["energy"], 3)
	_do("player", "goes_bed")
	run.sleep()
	_open_place()
	_do("player", "goes_interview")
	_check("the interview is at 14:00", run.clock(), "14:00")
	for i: int in 2:
		_make_mistake()
	for i: int in 6:
		_do("question", "answered")
	_check("the interview is over", run.life["asked"], 8)
	_check("6 of 8 is enough", run.life["job"], "cashier")
	_check("there's time for the store", _do("player", "goes_store"), "")

	_new_life()
	run.life["applied"] = true
	_do("player", "goes_interview")
	for i: int in 3:
		_make_mistake()
	for i: int in 5:
		_do("question", "answered")
	_check("5 of 8 isn't", run.life["job"], "greeter")
	_check("you have to apply again", run.life["applied"], false)


func _test_reading() -> void:
	_new_life()
	_do("player", "goes_work")
	_check("Guten Morgen!", _said("Guten Morgen!"), ["good_morning", ""])
	_check("guten Tag", _said("guten Tag"), ["good_day", ""])
	_check("guten morgen", _said("guten morgen"), ["good_morning", "Guten Morgen!"])
	_check("Guten Tag, wie geht's?", _said("Guten Tag, wie geht's?"), [])
	_new_life(true, "guard")
	_do("player", "goes_work")
	_check("HALT!", _said("HALT!"), ["stop", ""])
	_check("Nicht Rauchen!", _said("Nicht Rauchen!"), ["no_smoking", "Nicht rauchen!"])
	_new_life(true, "cashier")
	_do("player", "goes_work")
	run.life["person"] = { "kind": "pays", "look": "plum", "scene": "", "price": 7 }
	_check("Das macht sieben Euro.", _said("Das macht sieben Euro."), ["right_price", ""])
	_check("Acht Euro, bitte.", _said("Acht Euro, bitte."), ["wrong_price", ""])
	run.life["block"] = run.AFTERNOON
	_do("player", "goes_store")
	_check("der Apfel", _said("der Apfel"), ["in_basket", ""])
	_check("Einen Thunfisch, bitte.", _said("Einen Thunfisch, bitte."), ["in_basket", ""])
	_check("die Apfel", _said("die Apfel"), ["in_basket", "der Apfel"])
	_check("Wurst", _said("Wurst"), ["in_basket", "die Wurst"])
	_check("die wurst", _said("die wurst"), ["in_basket", "die Wurst"])
	_check("Ich nehme den Apfel.", _said("Ich nehme den Apfel."), [])


# What the game understands and its correction, or [] when the LLM has to read it.
func _said(sentence: String) -> Array:
	var check: Dictionary = place.read(sentence)
	return [] if check.is_empty() else [check["set_node"][0]["to"], check["correction"]]


func _test_saving() -> void:
	_new_life()
	_do("player", "goes_work")
	var saved: Variant = JSON.parse_string(JSON.stringify(run.life))
	_check("a saved life is the same afterwards", run._whole_numbers(saved), run.life)


func _try_players(lives: int) -> void:
	print("\nHow many days they live: the shortest tenth, the middle, the longest tenth")
	for percent: int in [40, 50, 70, 90]:
		skill = percent / 100.0
		skill_after = minf(0.95, skill + 0.3)
		var days: Array = range(lives).map(func(_i: int) -> int: return _play_life(true, true))
		days.sort()
		print("%d%% right: %d, %d, %d" % [percent, days[lives / 10], days[lives / 2], days[lives * 9 / 10]])
