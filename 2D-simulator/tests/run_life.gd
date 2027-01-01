extends SceneTree
# Checks the rules of a life, and plays whole lives, without the LLM:
#   godot --headless --path 2D-simulator -s tests/run_life.gd
#
# With LIVES=200 in the environment it also plays that many lives for each kind of
# player, and prints how long they last. That's for trying out other numbers in run.gd.
# PACE=8 lets them take 8 seconds for each customer as a greeter.

const ALL_TIPS: PackedStringArray = ["kitchen", "level_1", "level_2", "level_3", "level_4"]

var run: Node
var place: Node = null
var total: int = 0
var wrong: int = 0
# What the greeter's last shift brought, see pay_out() in places/life_scene.gd. On the real screen you're
# paid after you've read that the shift is over. Here it's right away.
var shift_result: Dictionary = {}

# How the player types: how often a sentence is right, and how often right after a
# correction.
var skill: float = 1.0
var skill_after: float = 1.0
# How many seconds a customer takes the greeter. With 15 there are 8 in a shift,
# and 4 in one with levels 1 and 2.
var pace: float = 15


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
	run.has_energy = true
	run.has_hunger = true
	_test_schedule()
	_test_second_shift()
	# All the others are about what the schedule switches off, too.
	_switch_all(true)
	_test_two_sides_of_the_coin()
	_test_food()
	_test_time()
	_test_work()
	_test_greeter()
	_test_rules()
	_test_levels()
	_test_tips()
	_test_kitchen()
	_test_highlights()
	_test_clothes()
	_test_debug()
	_test_sounds()
	_test_typewriters()
	_test_store()
	_test_rooms()
	_test_night()
	_test_pictures()
	_test_people()
	_test_colors()
	_test_placeholder()
	_test_better_job()
	_test_price()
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
		place.shift_over.connect(func() -> void: shift_result = place.pay_out())
		root.add_child(place)
		if not place.can_talk():
			place.begin()   # the greeter is alone until Start and a moment after
			place._first_person()


func _customer(kind: String) -> Dictionary:
	return { "kind": kind, "wears": ["beanie"], "eyes": 100, "bone": [-5, 0], "look": "plum", "scene": "", "price": 3 }


# A sentence without a mistake. Returns why it wasn't possible, or "".
func _do(node: String, to: String) -> String:
	var before: String = run.life["place"]
	if to.begins_with("goes_") and run.has_schedule and before in ["work", "cafeteria"]:
		_go_on()
		return ""
	var result: Dictionary = place.apply([{ "node": node, "to": to }])
	place.finish_turn()
	if run.life["place"] != before:
		_open_place()
	return result["refused"]


# With a schedule, Next takes you on once you're done. In the cafeteria, that's after your answer.
func _go_on() -> void:
	if _is_at("cafeteria") and place.leads_to().is_empty():
		if not run.life["today"]["soup"]:
			_do("soup", "ordered")
		place.what_is_next()
		_do("neighbour", "talked_to")
	run.go(place.leads_to())
	place.finish_turn()
	_open_place()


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
	# These players don't try again with the first customer after a new rule, or the ones who
	# never get it right would stand there forever.
	run.life["person"].erase("is_first")
	run.life["person"].erase("tutorial")
	if randf() < skill:
		var expected: Array = place.right_words()
		if run.life["person"]["kind"] == "pays":
			place.apply([{ "node": "customer", "to": "price", "number": run.life["person"]["price"] }])
			place.finish_turn()
		else:
			_do("customer", "good_day" if "good_day" in expected else expected[0])
	else:
		_make_mistake()
	_pass_time(pace)


# You read a new rule right away, and then the next one comes.
func _pass_time(seconds: float) -> void:
	place.pass_time(seconds)
	if not place.can_talk():
		place.begin()
		place._first_person()


# One day of a player who does everything there is to do. Returns the days they lived
# if they don't wake up again, and otherwise 0.
func _play_day(goes_to_work: bool) -> int:
	if run.life["hunger"] >= 2:
		if _is_at("home") and not _ready_to_eat().is_empty():
			_try(_ready_to_eat()[0], "eaten")
	if goes_to_work and _is_at("home") and run.life["block"] <= run.MIDDAY:
		_do("player", "goes_work")
		while _is_at("work") and place._is_serving():
			_serve()
	if run.life["block"] <= run.MIDDAY and run.why_not_go("cafeteria").is_empty():
		_do("player", "goes_cafeteria")
		_try("soup", "ordered")
	if _is_at("cafeteria") and run.has_schedule and run.next_place() == "work":
		_do("player", "goes_work")
		_do_shift()
	if run.life["block"] < run.EVENING and run.why_not_go("store").is_empty():
		_do("player", "goes_store")
		_shop()
	while run.life["block"] < run.EVENING:
		_do("player", "waits" if _is_at("home") else "goes_home")
	for item: String in run.life["fridge"].keys():
		if _is_at("home") and Food.is_raw(item) and run.life["energy"] > 0:
			_try(item, "cooked")
	while _is_at("home") and run.life["hunger"] + run.BLOCK_HUNGER > run.HUNGRY:
		if _ready_to_eat().is_empty():
			break
		_try(_ready_to_eat()[0], "eaten")
	if _is_at("home") and run.life["energy"] > 0:
		_try("cat", "has_company")
	if _is_at("home"):
		_do("player", "goes_bed")
	var days: int = run.sleep()
	if days == 0:
		_open_place()
	return days


# What fills you up the most comes first.
func _ready_to_eat() -> Array:
	var items: Array = run.life["pan"].keys()
	items.append_array(run.life["fridge"].keys().filter(func(item: String) -> bool: return not Food.is_raw(item)))
	items.sort_custom(func(a: String, b: String) -> bool: return Food.ALL[a]["fills"] > Food.ALL[b]["fills"])
	return items


# Buys what fills you up the most for the money, until it's enough for the evening.
func _shop() -> void:
	while _is_at("store"):
		var fills: int = 0
		var raw: int = 0
		for owned: Dictionary in [run.life["fridge"], run.life["basket"]]:
			for item: String in owned:
				raw += owned[item] if Food.is_raw(item) else 0
				fills += owned[item] * Food.ALL[item]["fills"]
		var evening: int = run.life["hunger"] + (run.EVENING + 1 - run.life["block"]) * run.BLOCK_HUNGER
		var best: String = ""
		for item: String in run.life["stock"]:
			if Food.is_raw(item) and run.life["energy"] <= raw:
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
	return float(Food.ALL[item]["fills"]) / run.price(item)


func _play_life(stipend: bool, goes_to_work: bool, most_days: int = 60) -> int:
	_new_life(stipend)
	for day: int in most_days:
		var days: int = _play_day(goes_to_work)
		if days > 0:
			return days
	return most_days


# The tests

func _switch_all(on: bool) -> void:
	run.has_schedule = not on
	run.has_weekly_prices = on
	run.has_comfort = on
	run.has_energy = on
	run.has_hunger = on
	run.has_guard = on


func _list_of_places() -> Array:
	return _list().filter(func(phrase: String) -> bool: return phrase.begins_with("Go "))


# Without energy and hunger there's only health: a shift takes 1, and eating gives 1.
func _test_health() -> void:
	_new_life()
	_check("nothing costs energy", [_list().any(func(phrase: String) -> bool: return "energy" in phrase), run.cost("work")], [false, 0])
	_check("nobody is hungry", ["hungry" in "\n".join(place.describe()), "hungry" in place.opening()], [false, false])
	_check("you start with 4", run.life["health"], 4)
	_do("apple", "eaten")
	_check("the apple gives 1", run.life["health"], 5)
	_do("player", "goes_work")
	for i: int in 3:
		run.life["person"] = _customer("arrives")
		_do("customer", "hello")
	_check("the pay doesn't show yet", [run.life["money"], run.unpaid()], [5, 3])
	shift_result = {}
	_pass_time(30)
	_check("a new rule isn't the end of the shift", [run.life["health"], run.unpaid(), shift_result], [5, 3, {}])
	_pass_time(30)
	_check("the shift takes 1, and the pay is there", [run.life["health"], run.life["money"], run.unpaid()], [4, 5, 0])
	_check("you read how it went", shift_result, { "rows": [{ "name": "Customers greeted", "count": 3, "earned": 3 }], "earned": 3 })
	_check("and why your health went down", [place.is_feedback(), place.health_note()], [true, "Working reduces your health. Eat food to restore it."])
	_check("then it's time to go", place.what_is_next(), "Time to go to the cafeteria.")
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
		_pass_time(30)
	_check("one customer or none", shift_result, { "rows": [{ "name": "Customers greeted", "count": 0, "earned": 0 }], "earned": 0 })
	_check("at 0 your life is over, and you can't say anything", [run.is_over(), place.can_talk()], [true, false])
	_check("it was that many days", [run.end_life(), run.exists()], [4, false])

	var page: Control = load("res://heimatlos/life_page.tscn").instantiate()
	_check("everyone is a greeter", range(20).all(func(_i: int) -> bool: return page._roll_job() == "greeter"), true)
	page.free()
	_check("the guard is grey in the debug list", load("res://heimatlos/debug.gd").is_on("Security guard"), false)
	for used: int in [3, 8]:
		_new_life(true, "guard")
		_do("player", "goes_work")
		run.life["shifts"] = 6
		run.life["used"] = used
		run._update_old_life()
		_open_place()
		_check("a saved guard is a greeter, %d customers into a shift" % used, [run.life["job"], place._is_serving(), run.life["shifts"]], ["greeter", used == 3, 1 if used == 3 else 0])


# What the strip shows while a shift ends and after you've eaten.
func _test_strip() -> void:
	_new_life()
	run.life["money"] = 8
	run.life["health"] = 3
	var strip: Control = load("res://heimatlos/status.tscn").instantiate()
	root.add_child(strip)
	strip.size = Vector2(390, 78)
	_check("only health has a bar, over the whole width", [strip.meters.map(func(meter: Label) -> bool: return meter.visible), strip._meter(2).size.x], [[false, false, true], 358.0])
	Engine.time_scale = 2
	strip.show_earnings(7, true)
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
	for case: String in ["health", "hunger", "last"]:
		run.has_hunger = case == "hunger"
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
		screen._start()
		await screen.scene.went_on   # the first customer
		var money: String = screen.status.money.text
		var name: String = "the end of a shift (%s): " % case
		screen.scene.pass_time(30)
		_check(name + "first you read that it's over, and can hit Next", [_last_read(screen), screen.send_button.text, screen.send_button.disabled],
			["Your shift is over.", "Next", false])
		_check(name + "you aren't paid yet, and the strip is as it was", [run.unpaid(), run.life["health"], screen.status.money.text], [3, 1 if case == "last" else 4, money])
		screen._send()
		_check(name + "Next brings what you earned, and the money comes in", [_last_read(screen), run.unpaid(), screen.is_counting, screen.send_button.disabled], ["sums", 0, true, true])
		screen._send()
		_check(name + "Next doesn't work while it does", _last_read(screen), "sums")
		var could_go_on: bool = false
		while screen.is_counting:
			could_go_on = could_go_on or not screen.send_button.disabled
			await process_frame
		if case == "last":
			_check(name + "at the end of your life the health goes right away, without Next, and the day is over",
				[could_go_on, run.life["health"], days_over, _last_read(screen)], [false, 0, [true], "sums"])
		else:
			_check(name + "then you can hit Next", screen.send_button.disabled, false)
			screen._send()
			if case == "health":
				_check(name + "Next brings the health loss", [screen.is_counting, screen.send_button.disabled, _last_read(screen)], [true, true, "sums"])
				while screen.is_counting:
					await process_frame
				_check(name + "and why", [_last_read(screen), screen.send_button.disabled], ["Working reduces your health. Eat food to restore it.", false])
				screen._send()
			_check(name + "then it's time to go", [_last_read(screen), screen.is_ending_shift, screen.send_button.text], ["Time to go to the cafeteria.", false, "Next"])
			screen._send()
			_check(name + "and Next goes there", run.life["place"], "cafeteria")
			while screen.is_leaving:
				await process_frame
		await process_frame
		screen.free()
	run.has_hunger = false
	Engine.time_scale = 1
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
	for job: String in ["greeter", "guard"]:
		var name: String = "the schedule as a %s: " % job
		_new_life(true, job)
		run.life["energy"] = 0   # that doesn't stop you
		_check(name + "you can't wait", _list().any(func(phrase: String) -> bool: return phrase.begins_with("Wait")), false)
		for i: int in 30:
			_make_mistake()
		var steps: Array = []
		run.life["day"] = 2   # the first day is in _test_second_shift()
		var shifts: Array = ["work", "cafeteria", "work"] if job == "greeter" else ["work", "cafeteria"]
		for next: String in shifts + ["store", "home", "bed"]:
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
				var expected: int = 4 if run.life["shifts"] == 1 and job == "greeter" else 8
				_check(name + "there are %d customers" % expected, customers, expected)
			for i: int in 30:
				if next != "bed":
					_make_mistake()
		var second: Array = [["work", "15:00", 0], ["store", "17:00", 1]] if job == "greeter" else [["store", "15:00", 1]]
		_check(name + "one place after the other", steps,
			[["home", "06:00", 1], ["work", "10:00", 0], ["cafeteria", "14:00", 0]] + second + [["home", "18:00", 1]])
		_check(name + "a day makes you as hungry as before", [run.life["place"], run.life["hunger"]], ["bed", 4 + 4 * run.BLOCK_HUNGER - run.SOUP])
		run.sleep()
		_open_place()
		_check(name + "then it's morning again", [run.life["day"], run.life["place"], run.clock()], [3, "home", "06:00"])

	_new_life()
	run.life["day"] = 15
	_check("the prices stay the same", [run.price("apple"), run.soup_fills()], [Food.ALL["apple"]["price"], run.SOUP])
	run.life["block"] = run.EVENING
	_open_place()
	_check("the cat and the book are in the list", ["Spend time with the cat", "Read the book"].all(func(phrase: String) -> bool: return phrase in _list()), true)
	run.life["energy"] = 0
	_check("you can do both", [_do("cat", "has_company"), _do("book", "read")], ["", ""])
	run.life["hunger"] = 0
	_check("but they don't do anything", [run.life["energy"], run.health_after_night()], [0, run.life["health"]])

	for where: Array in [["home", run.MIDDAY], ["home", run.AFTERNOON], ["store", run.MIDDAY], ["cafeteria", run.AFTERNOON], ["work", run.AFTERNOON]]:
		_new_life()
		run.life["place"] = where[0]
		run.life["block"] = where[1]
		run.life["used"] = 9
		run._update_old_life()
		_open_place()
		for i: int in 5:
			if not _is_at("home"):
				_do("player", "goes_" + run.next_place())
		_check("a saved life at %s in block %d gets to the evening" % where, [run.life["block"], run.clock(), run.next_place()], [run.EVENING, "18:00", "bed"])

	var settings: Node = root.get_node("Settings")
	settings.tips = []
	_new_life()
	place.go_on()
	place.apply([{ "node": "apple", "to": "eaten" }])
	place.finish_turn()
	_open_place()
	_check("after the apple you can come back to the tutorial", [run.clock(), place.tip().get("needs"), place.opening()], ["06:00", "arrow", "It's a new day. The fridge is empty."])
	settings.tips = ALL_TIPS
	_check("every sentence right: alive after 14 days", _all_lives(true, true, 14), [14])


# On the first day the greeter goes back to work after the cafeteria.
func _test_second_shift() -> void:
	var rules: GDScript = load("res://heimatlos/rules.gd")
	var settings: Node = root.get_node("Settings")
	settings.tips = ["kitchen", "level_1", "level_2", "level_3", "level_4"]
	_new_life()
	var steps: Array = []
	var levels: Array = []
	var energy: Array = []
	for next: String in ["work", "cafeteria", "work", "store", "home", "bed"]:
		_check("the first day: only %s is next" % next, [_list_of_places().size(), run.next_place()], [int(_is_at("home") or _is_at("store")), next])
		_do("player", "goes_" + next)
		steps.append([run.life["place"], run.clock()])
		energy.append(run.life["energy"])
		while _is_at("work") and place._is_serving():
			if not rules.level() in levels:
				levels.append(rules.level())
			_serve()
		if _is_at("work"):
			var is_second: bool = run.has_second_shift()
			_check("the first day: after shift %d" % run.life["shifts"], [place.what_is_next(), place.tip().is_empty()],
				["Time to go shopping." if is_second else "Time to go to the cafeteria.", true])
	settings.tips = ALL_TIPS
	_check("the first day: one place after the other", steps, [
		["work", "10:00"], ["cafeteria", "14:00"], ["work", "15:00"], ["store", "17:00"], ["home", "18:00"], ["bed", "18:00"]])
	_check("the first day: every level", levels, [1, 2, 3, 4])
	_check("the first day: the second shift costs no energy", energy, [4, 4, 4, 3, 3, 3])
	_check("the first day: and makes you no hungrier", run.life["hunger"], 4 + 4 * run.BLOCK_HUNGER - run.SOUP)
	_check("the first day: both shifts pay", run.life["today"]["earned"], 12)
	run.sleep()
	_open_place()
	_do("player", "goes_work")
	_check("the second day: all the rules from the start", [rules.level(), rules.has_new_rules()], [4, false])
	_do_shift()
	_do("player", "goes_cafeteria")
	_check("the second day: a second shift too", run.next_place(), "work")

	_new_life(true, "guard")
	_do("player", "goes_work")
	_do_shift()
	_do("player", "goes_cafeteria")
	_check("the guard has only one shift", run.next_place(), "store")

	# Saved in the store on the first day, before there was a second shift.
	_new_life()
	run.life["today"]["worked"] = true
	run.life["shifts"] = 1
	run.life["place"] = "store"
	run.life["block"] = run.AFTERNOON
	_open_place()
	for next: String in ["home", "bed"]:
		_do("player", "goes_" + next)
	run.sleep()
	_open_place()
	_do("player", "goes_work")
	_check("a saved life past the cafeteria has level 3 on day 2", [run.life["day"], rules.level()], [2, 3])
	# And in the cafeteria, with the time that the first shift left.
	_new_life()
	run.life["today"]["worked"] = true
	run.life["shifts"] = 1
	run.life["place"] = "cafeteria"
	run.life["block"] = run.MIDDAY
	run.life["used"] = 9
	_open_place()
	_do("player", "goes_work")
	_check("one in the cafeteria still has the whole second shift", [rules.level(), place._is_serving(), place.seconds_left()], [3, true, 60.0])

	var debug: GDScript = load("res://heimatlos/debug.gd")
	for level: int in [3, 4]:
		debug.start("Greeter, level %d" % level)
		_check("the debug list has level %d in the second shift" % level, [run.life["day"], run.clock(), rules.level(), run.next_place()], [1, "15:00", level, "store"])
	run.back_to_your_life()


func _do_shift() -> void:
	while place._is_serving():
		_serve()


func _test_two_sides_of_the_coin() -> void:
	# The store has other food every day, so each of these is ten lives.
	skill = 0.0
	skill_after = 0.0
	_check("no stipend and every sentence wrong: dead on day 4", _all_lives(false, true, 60), [4])
	skill = 1.0
	skill_after = 1.0
	_check("a stipend and no work: dead on day 6", _all_lives(true, false, 60), [6])
	_check("a stipend and every sentence right at work: alive after 14 days", _all_lives(true, true, 14), [14])


# How long ten lives last, each number once.
func _all_lives(stipend: bool, goes_to_work: bool, most_days: int) -> Array:
	var days: Dictionary = {}
	for i: int in 10:
		days[_play_life(stipend, goes_to_work, most_days)] = true
	return days.keys()


func _test_food() -> void:
	_new_life()
	_check("a life starts with $2", run.life["money"], 2)
	_check("a life starts with 8 energy", run.life["energy"], 8)
	_do("apple", "eaten")
	_check("the apple takes off 2", run.life["hunger"], 2)
	_check("the apple is gone", run.life["fridge"], {})
	run.life["fridge"] = { "sausage": 1 }
	run.life["hunger"] = 9
	_check("a raw sausage can't be eaten", _do("sausage", "eaten"), "You have to cook the sausage first.")
	_do("fridge", "closed")
	_check("a closed fridge", _do("sausage", "cooked"), "The fridge is closed.")
	_do("fridge", "open")
	_do("sausage", "cooked")
	_check("cooking costs 1 energy", run.life["energy"], 7)
	_do("sausage", "eaten")
	_check("the sausage takes off 5", run.life["hunger"], 4)
	run.life["day"] = 8
	_check("in the second week an apple costs $3", run.price("apple"), 3)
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
	run.has_overtime = true
	for job: String in ["greeter", "guard", "cashier"]:
		_new_life(true, job)
		_do("player", "goes_work")
		_check("%s: work costs 4 energy" % job, run.life["energy"], 4)
		var customers: int = 0
		while place._is_serving():
			_serve()
			customers += 1
		var expected: int = 4 if job == "greeter" else 8
		_check("%s: there are %d customers" % [job, expected], customers, expected)
		_check("%s: each one pays" % job, run.life["money"], 2 + expected * run.WAGES[job])
	_do("player", "works_on")
	while place._is_serving():
		_serve()
	_check("working through lunch is 2 more", run.life["money"], 2 + 10 * 2)
	_check("after that it's 14:00", run.clock(), "14:00")
	run.has_overtime = false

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
	run.life["used"] = 6
	run.life["person"] = _customer("arrives")
	_do("customer", "good_morning")
	_check("it isn't morning after 12:00", run.life["money"], 1)
	_check("lunch comes after that", place._is_serving(), true)


func _test_greeter() -> void:
	run.has_overtime = true
	_new_life()
	run.life["place"] = "work"
	run.life["block"] = run.MIDDAY
	run.life["shifts"] = 3
	place.free()
	place = load("res://heimatlos/places/greeter.tscn").instantiate()
	root.add_child(place)
	_check("the greeter is alone until the first customer", [run.life["person"], place.can_talk(), place.opening()], [{}, false, ""])
	_check("and reads what to do", place.introduction()["title"], "Your shift as a greeter")
	_check("the screen holds still during the shift", place.is_timed(), true)
	place.begin()
	place._first_person()
	_check("the LLM doesn't know what time it is", "\n".join(place.describe()).contains(run.clock()), false)
	_check("a shift takes 2 minutes", place.seconds_left(), 120.0)
	for i: int in 20:
		_do("customer", place.right_words()[0])
	_check("there are more than 8 customers", place._is_serving(), true)
	_check("and each one pays", run.life["money"], 22)
	_check("talking doesn't take any time", [run.clock(), place.seconds_left()], ["10:00", 120.0])
	for i: int in 60:
		place.pass_time(1)
	_check("the clock goes on by itself", [run.clock(), place.seconds_left()], ["11:36", 60.0])
	for i: int in 60:
		place.pass_time(1)
	_check("after 2 minutes it's lunch", [place.seconds_left(), run.life["person"], place.what_is_next()], [0.0, {}, "It's your lunch break. You can go to the cafeteria or keep working."])
	_check("and everything is back to normal", place.is_timed(), false)
	_do("player", "works_on")
	_check("working through lunch is 30 seconds more", place.seconds_left(), 30.0)
	place.pass_time(30)
	_check("then it's 14:00", [run.clock(), place.what_is_next()], ["14:00", "Where do you go?"])
	run.has_overtime = false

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
	_check("you look at someone who comes in", [place.is_feedback(), place.looks_right()], [false, false])
	_check("and a phone shows the door", place.view_tall, place.DOOR_SIDE)
	sound.stop()
	place.apply([{ "node": "customer", "to": "good_day" }])
	_check("then you see them go in, and look after them", [place.is_feedback(), place.looks_right(), customer.visible, customer.position.x > place.edges.y, door.texture == place.door_shut], [true, true, true, true, true])
	_check("and a phone shows the shelves", place.view_tall, place.SHELF_SIDE)
	place.finish_turn()
	_check("before the next one comes", place.is_feedback(), false)
	run.life["person"] = _customer("leaves")
	place.start_turn()
	sound.stop()
	place.apply_mistake()
	_check("someone who leaves stands in the open door, without the sound", [place.is_feedback(), place.looks_right(), customer.position.x == place.ARRIVES_AT, door.texture == place.door_open, sound.playing], [true, false, true, true, false])
	_check("they have a body, arms and a hat", customer.get_child_count(), 3)
	var hat: Sprite2D = customer.get_child(2)
	_check("in their own colors", [hat.frame, hat.material.get_shader_parameter("bone").to_html(false), hat.material.get_shader_parameter("thing").to_html(false)], [1, "edd9a6", "90272d"])
	place.pass_time(120)
	_check("the time doesn't wait for you to go on", [place.is_feedback(), place.seconds_left(), run.life["person"]], [false, 0.0, {}])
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
	run.life["block"] = run.MIDDAY
	run.life["used"] = 4 if is_second_half else 0
	_do("player", "goes_work")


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
	var said: Array = []
	_start_shift(1)
	run.life["rules"] = things.duplicate(true)
	place.stopped.connect(func() -> void: said.append("stopped"))
	_check("the first shift starts with level 1", [rules.level(), place.seconds_left(), place.introduction()["title"]], [1, 30.0, "Your shift as a greeter"])
	_check("where everyone comes in", _kinds(40), ["arrives"])
	_check("and any hello is right", _money_for(["good_day"], ["bowler"]), 1)
	place.pass_time(30)
	_check("then it stops for level 2", [rules.level(), place.seconds_left(), said], [2, 30.0, ["stopped"]])
	_check("with a new rule", [place.introduction()["title"], place.introduction()["button"]], ["A new rule", "Continue"])
	place.begin()
	place._first_person()
	_check("and first someone who leaves", run.life["person"]["kind"], "leaves")
	_check("after that there are both", _kinds(40), ["arrives", "leaves"])
	_check("in any order, also two who leave", _pairs(100), [["arrives", "arrives"], ["arrives", "leaves"], ["leaves", "arrives"], ["leaves", "leaves"]])
	_check("the rulebook has both rules", _rulebook(), ["", "Greet everyone who comes in.", "Say farewell to everyone who leaves."])
	place.pass_time(30)
	_check("then it's lunch", [place.is_timed(), place.what_is_next()], [false, "Time to go to the cafeteria."])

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
	var understood: Array = ["Super, Hut!", "toller hut", "Ich liebe deinen Hut.", "Hallo, super Hut!", "Hallo!", "Super Melone!", "Tschüss, super Hut!", "Super Hut?", "Hallo?"].map(func(sentence: String) -> Array:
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


# Each one is there once ever, and not once in every life.
func _test_tips() -> void:
	var settings: Node = root.get_node("Settings")
	var levels: Array = [
		{
			"wrong": "Tschüss!", "kind": "arrives", "phrase": "Say hello", "pays": 1,
			"right": ["Hallo!", "Guten Tag!", "Herzlich willkommen!", "Hallo, guten Tag!"],
			"first": "A customer is coming in, greet them by saying hello.",
			"then": "There are multiple ways to say hello, try them all!",
		},
		{
			"wrong": "Hallo!", "kind": "leaves", "phrase": "Say goodbye", "pays": 1,
			"right": ["Tschüss!", "Auf Wiedersehen!", "Schönen Tag noch!", "Tschüs!", "Tschuess, schoenen Tag noch"],
			"first": "A customer is leaving, say goodbye to them.",
			"then": "There are multiple ways to say goodbye, try them all!",
		},
		{
			"wrong": "Guten Tag!", "kind": "arrives", "phrase": "", "pays": 2,
			"right": ["Super Hut!", "Ich liebe deinen Hut!", "Toller Hut!", "super hut"],
			"first": "A hat pays $1 extra. Say:Super Hut!",
			"then": "Remember, you can find other ways to say it in the phrasebook.",
		},
		{
			"wrong": "Super Hut!", "kind": "leaves", "phrase": "", "pays": 2,
			"right": ["Schönes Skateboard!", "Tolles Skateboard!", "Ich liebe dein Skateboard!", "Schoenes Skateboard"],
			"first": "A Skateboard pays $1 extra. Say:Schönes Skateboard!",
			"then": "",
		},
	]
	for level: int in range(1, 5):
		var words: Dictionary = levels[level - 1]
		var tip_name: String = "level_%d" % level
		_start_tutorial(level)
		var seconds: float = _seconds_on(level)
		var name: String = "tutorial %d: " % level
		_check(name + "you read what to say", [place.tip().get("text") + place.tip().get("says"), place.tip().get("needs", "answer"), place.new_phrase()], [words["first"], "answer", ""])
		_check_lesson(name, words, 0)
		if words["then"].is_empty():
			_check(name + "after that it's over", [place.tip(), run.needs_tip(tip_name)], [{}, false])
		else:
			_check(name + "the next one is there for the other ways", place.tip().get("text"), words["then"])
			var is_dark: bool = not words["phrase"].is_empty()
			_check(name + "and you have to look them up, or not", [place.tip().get("needs", "") == "phrases", place.new_phrase()], [is_dark, words["phrase"]])
			_check(name + "it isn't over yet", run.needs_tip(tip_name), true)
			place.read_phrases()
			_check(name + "once you've looked, you can just talk", place.tip().is_empty(), is_dark)
			_check_lesson(name, words, 1)
		if level == 1:
			var before: Dictionary = run.life["person"]
			_check(name + "the third one shows you the timer", [place.tip().get("needs"), place.is_timer_hidden(), place.is_clock_stopped(), place.is_feedback()], ["next", false, true, true])
			_check(name + "with a text", place.tip().get("text"), "You have 30 seconds to say hello to as many customers as you can.")
			_check(name + "it still isn't over", run.needs_tip(tip_name), true)
			_check(name + "Next is only for that", [place.go_on(), run.life["person"] == before, place.is_feedback(), place.tip()], [true, true, false, {}])
		_check(name + "then there's a timer, and the time starts", [place.is_timer_hidden(), place.is_clock_stopped(), place.seconds_left()], [false, false, seconds])
		_check(name + "you know it for good", run.needs_tip(tip_name), false)
		place.pass_time(1)
		_check(name + "the time goes by", place.seconds_left(), seconds - 1)
		_check(name + "the next Next is a normal one", place.go_on(), false)
		for way: String in words["right"].slice(1):
			_start_tutorial(level)
			var money: int = run.life["money"]
			_say(way)
			_check(name + way, [run.life["money"] - money, place.is_feedback()], [words["pays"], true])

	_start_tutorial(1)
	_say("Hallo!")
	place.finish_turn()
	_open_place()
	_check("if you come back in the middle, it starts over", [place.tip().get("text"), place.is_timer_hidden()], [levels[0]["first"], true])
	place._get_ready()
	place.begin()
	_check("there's no timer before the first customer either", [place.is_timer_hidden(), place.is_clock_stopped(), place.tip()], [true, true, {}])

	settings.tips = ALL_TIPS
	_start_shift(1)
	_check("in the next life you know that", [place.tip(), "good_day" in place.right_words(), place.is_timer_hidden()], [{}, true, false])
	_start_shift(2)
	_check("but the rulebook still has a tip for a new rule", place.tip().get("text"), "Check the rulebook to see what pays extra.")
	_check("and nothing goes dark", place.tip().has("needs"), false)
	_check("you see the timer right away", [place.is_timer_hidden(), place.is_clock_stopped()], [false, false])
	_check("which is marked there", place.rulebook()[0]["rules"].map(func(rule: Dictionary) -> bool: return rule.get("is_marked", false)), [false, false, true])
	place.read_rulebook()
	_check("until you open it", place.tip(), {})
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
	run.life["block"] = run.MIDDAY
	_do("player", "goes_work")
	_check("then they come back in your life", place.tip().get("text"), levels[0]["first"])
	_new_life()
	_check("and in a new one", Array(ALL_TIPS).all(run.needs_tip), true)
	run.life = {}
	run.save()
	run.clear_tips()
	_check("you don't need a life for that", run.life, {})
	settings.tips = ALL_TIPS


# How long the timer has on a level.
func _seconds_on(level: int) -> float:
	return 30.0 if level <= 2 else 60.0


# One customer of a tutorial, who gets something wrong first, then a mistake, and then one of the
# right ways.
func _check_lesson(name: String, words: Dictionary, which: int) -> void:
	var tip: Dictionary = place.tip()
	var money: int = run.life["money"]
	var before: Dictionary = run.life["person"]
	name += "customer %d: " % (which + 1)
	_check(name + "it's someone the rule is about", before["kind"], words["kind"])
	place.pass_time(20)
	_check(name + "there's no timer, and the time stands still", [place.is_timer_hidden(), place.is_clock_stopped(), place.seconds_left()], [true, true, _seconds_on(load("res://heimatlos/rules.gd").level())])
	_say(words["wrong"])
	_check(name + "something else isn't enough", [run.life["money"] - money, place.is_feedback(), place.tip()], [0, true, {}])
	place.finish_turn()
	_check(name + "they're still there, with the tip", [run.life["person"] == before, place.tip()], [true, tip])
	place.apply_mistake()
	place.finish_turn()
	_check(name + "also after a mistake", [run.life["person"] == before, place.tip()], [true, tip])
	_say(words["right"][which])
	_check(name + "the right words count", run.life["money"] - money, words["pays"])
	_check(name + "you read how it went, still without a timer", [place.is_feedback(), place.tip(), place.is_timer_hidden(), place.is_clock_stopped()], [true, {}, true, true])
	_check(name + "and Next brings the next one", place.go_on(), false)
	place.finish_turn()
	_check(name + "who is someone else", run.life["person"] == before, false)


# Your very first morning.
func _test_kitchen() -> void:
	var settings: Node = root.get_node("Settings")
	settings.tips = []
	_new_life()
	_check("the kitchen: first there's only something to read", [place.is_feedback(), place.tip(), place.opening()], [true, {}, "The house is empty, and you're hungry. There's one apple in the fridge."])
	run.life["looked_up"] = ["Eat the apple"]
	_check("the kitchen: then you read what to say", [place.go_on(), place.is_feedback(), place.tip()], [true, false, { "text": "Type or Say out loud:", "says": "Ich esse den Apfel", "is_text_bright": true }])
	for change: Dictionary in [{ "node": "player", "to": "goes_work" }, { "node": "apple", "to": "given_to_cat" }, { "node": "fridge", "to": "closed" }]:
		var result: Dictionary = place.apply([change])
		_check("the kitchen: not %s" % change["to"], [place.line(result, false), run.life["place"], run.life["fridge_open"]], ["The apple is still in the fridge.", "home", true])
		place.finish_turn()
	place.line(place.apply_mistake(), true)
	place.finish_turn()
	_check("the kitchen: that takes no time", [run.clock(), place.tip().get("says")], ["06:00", "Ich esse den Apfel"])
	var eaten: Dictionary = place.apply([{ "node": "apple", "to": "eaten" }])
	_check("the kitchen: only eating the apple counts", [place.line(eaten, false), run.life["fridge"]], ["You eat the apple. You are full now.", {}])
	_check("the kitchen: and that's true", place._how_hungry(), "full")
	place.finish_turn()
	_check("the kitchen: you read that", [place.is_feedback(), place.tip(), run.clock()], [true, {}, "06:24"])
	_check("the kitchen: after three more texts you can only go to the foyer", [place.go_on() and place.go_on() and place.go_on() and place.go_on(), place.is_feedback(), place.tip().get("needs"), place.ways()], [true, false, "arrow", [1]])
	_open_place()
	_check("the kitchen: also if you come back", [place.tip().get("needs"), run.needs_tip("kitchen")], ["arrow", true])
	_check("the foyer: you read three texts", [place.move(1), place.go_on(), place.what_is_next(), place.go_on(), place.what_is_next(), place.is_feedback(), place.ways()],
		["You're at the front door. You pause for a moment.", true, "You realize this is your first day out in a very long time.", true, "You're a greeter at a supermarket.", true, []])
	_check("the foyer: then you have to tap the vest", [place.go_on(), place.is_feedback(), place.tip().get("needs"), place.shortcuts().size(), place.parting_thought()], [true, false, "shortcut", 1, "I hope people smile back."])
	_check("the foyer: which takes you to work, and it's over", [place.take_shortcut("work"), run.life["place"], run.needs_tip("kitchen")], ["", "work", false])
	settings.tips = ALL_TIPS
	_new_life()
	_check("the kitchen: in the next life you know that", [place.is_feedback(), place.tip()], [false, {}])
	run.start_made_up_life("greeter")
	_open_place()
	_check("the kitchen: the debug list still shows it", place.is_feedback(), true)
	run.back_to_your_life()
	settings.tips = []
	_new_life()
	run.life["day"] = 2
	_open_place()
	_check("the kitchen: it's only on the first day", [place.is_feedback(), place.tip()], [false, {}])
	settings.tips = ALL_TIPS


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
			screen._next()
		else:
			screen.popup.hide()
			screen._start()
			screen.scene._first_person()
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
		screen.free()
	settings.tips = ALL_TIPS


func _start_tutorial(level: int) -> void:
	root.get_node("Settings").tips = []
	_new_life()
	run.life["rules"]["item"] = "skateboard"
	run.life["shifts"] = (level - 1) / 2
	run.life["block"] = run.MIDDAY
	run.life["used"] = 0 if level % 2 == 1 else 4
	_do("player", "goes_work")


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

	_new_life()
	run.life["rules"] = { "things": ["straw_hat"], "item": "choker" }
	run._update_old_life()
	_check("a saved life gets one of the new things", run.life["rules"]["item"] in rules.ITEMS, true)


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
		"Greeter, level 1": "work 10:00", "Greeter, level 2": "work 11:36", "Greeter, level 3": "work 10:00",
		"Greeter, level 4": "work 11:36",
		"Security guard": "work 10:00", "Cashier": "work 10:00",
		"Cafeteria": "cafeteria 13:12", "Store": "store 14:00", "Interview": "interview 14:00",
		"Home, evening": "home 18:00", "End of the day": "bed 18:00", "End of the life": "show_life_over",
	})
	_check("with a picture for the big card", debug.picture(debug.FEATURED) != null, true)
	var levels: Array = range(1, 5).map(func(level: int) -> int:
		debug.start("Greeter, level %d" % level)
		return load("res://heimatlos/rules.gd").level())
	_check("also to each level of the greeter", levels, [1, 2, 3, 4])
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


func _test_store() -> void:
	_new_life()
	run.life["money"] = 7
	run.life["block"] = run.AFTERNOON
	run.life["stock"] = ["apple", "cheese"]
	_do("player", "goes_store")
	_check("the store costs 1 energy", run.life["energy"], 7)
	_do("cheese", "in_basket")
	_check("the basket can't cost more than you have", _do("cheese", "in_basket"), "It's $4 for the cheese, and you have $3 left.")
	_do("apple", "in_basket")
	_do("apple", "back_on_shelf")
	_check("you only pay on the way out", run.life["money"], 7)
	_do("player", "goes_home")
	_check("the basket is paid for", run.life["money"], 3)
	_check("the food is in the fridge", run.life["fridge"], { "apple": 1, "cheese": 1 })
	_check("shopping takes the afternoon", run.clock(), "18:00")
	_do("player", "goes_bed")
	run.sleep()

	_open_place()
	_do("player", "waits")
	_do("player", "goes_store")
	run.life["stock"] = ["apple"]
	_do("apple", "in_basket")
	while _is_at("store"):
		_make_mistake()
	_check("when the store closes you're at home", run.life["place"], "home")
	_check("and the basket is paid for", run.life["fridge"]["apple"], 2)


# What the pictures of home, the store, the cafeteria and the interview show.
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
	run.life["block"] = run.AFTERNOON
	_do("fridge", "open")
	_do("player", "waits")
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

	run.life["block"] = run.AFTERNOON
	run.life["stock"] = ["apple", "milk", "egg", "eggs"]
	_do("player", "goes_store")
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
	for job: String in ["greeter", "guard"]:
		for where: String in ["store", "cafeteria", "interview"]:
			_new_life(true, job)
			run.life["place"] = where
			_open_place()
			vests.append(place.get_node("InHand/Heimatlos" if where == "store" else "Heimatlos").frame_coords.y)
	_check("everyone but the guard has the vest", vests, [0, 0, 0, 1, 1, 1])
	_new_life()
	run.life["block"] = run.MIDDAY
	run.life["place"] = "cafeteria"
	_open_place()
	_check("everyone in the cafeteria has a bowl, and you don't yet", [place.get_node("Others").get_child_count(), place.get_node("Soup").visible], [place.SEATS.size() * 2, false])
	_do("soup", "ordered")
	_check("until you ask for one", place.get_node("Soup").visible, true)
	run.new_life("nonbinary", "greeter", true, 100)
	_check("the eyes you saw in the prison stay", run.life["eyes"], 100)


func _test_night() -> void:
	_new_life()
	run.life["block"] = run.EVENING
	run.life["hunger"] = 3
	_do("cat", "has_company")
	_check("the cat costs 1 energy", run.life["energy"], 7)
	_do("book", "read")
	_check("the book is for once a day", _do("book", "read"), "That's enough reading for today.")
	_do("player", "goes_bed")
	_check("the evening makes you 2 hungrier", run.life["hunger"], 5)
	run.sleep()
	_check("the cat and the book are good for you", run.life["health"], 5)
	_check("more health is more energy", run.life["energy"], 9)
	_check("the night makes you 2 hungrier", run.life["hunger"], 7)
	_open_place()
	_do("player", "goes_bed")
	_check("sleeping all day makes you hungry", run.life["hunger"], 10)
	run.sleep()
	_check("a hungry night takes off 1", run.life["health"], 4)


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

	var work: GDScript = load("res://heimatlos/places/work.gd")
	for text: Array in [["An old man comes in.", "male"], ["An old woman is on her way out.", "female"],
			["A boy runs through the door.", "male"], ["A customer comes in.", ""]]:
		_check("who it is: " + text[0], work.who_is(text[0]), text[1])
	var wrong_people: Array = []
	for kind: String in work.PEOPLE:
		for scene: String in work.PEOPLE[kind]["scene"]:
			for i: int in 50:
				var wears: Array = work.PEOPLE[kind]["scene"][scene]
				var someone: Dictionary = person.roll(wears, work.who_is(scene))
				if not wears.all(func(thing: String) -> bool: return thing in someone["wears"]) \
						or not work.who_is(scene) in ["", someone["gender"]] \
						or "pipe" in someone["wears"] and not (wears.is_empty() and work.who_is(scene).is_empty()):
					wrong_people.append(scene)
	_check("and the people fit the texts", wrong_people, [])
	randomize()


# The cashier is off, with everything that leads there. The tests after this one switch it on,
# so that it still works when it's needed.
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


func _test_placeholder() -> void:
	_new_life()
	run.life["block"] = run.EVENING
	run.life["applied"] = true
	run.life["ads"] = run.ADS
	var nodes: Array = place.deeds().map(func(deed: Dictionary) -> String: return "%s %s" % [deed["node"], deed["to"]])
	_check("there's no job ad, application or interview", ["job_ad read", "application sent", "player goes_interview"].filter(func(deed: String) -> bool: return deed in nodes), [])
	_check("and not in the list", _list(), ["Eat the apple", "Spend time with the cat (1 energy)", "Read the book (1 energy)", "Go to bed"])
	_check("nobody invites you", run.why_not_go("interview"), "Nobody has invited you to an interview.")
	var debug: GDScript = load("res://heimatlos/debug.gd")
	_check("they're grey in the debug list", debug.SCENES.keys().filter(func(scene_name: String) -> bool: return not debug.is_on(scene_name)), ["Cashier", "Interview"])
	run.life["job"] = "cashier"
	run.life["place"] = "interview"
	run._update_old_life()
	_check("a saved cashier goes on as a greeter at home", [run.life["job"], run.life["place"], run.life["applied"]], ["greeter", "home", false])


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

	# Every place, on every kind of day.
	var too_long: Array = []
	var without: Array = []
	run.has_cashier = true
	for job: String in ["greeter", "guard", "cashier"]:
		_new_life(true, job)
		for where: String in ["home", "work", "cafeteria", "store", "interview"]:
			for block: int in [run.MIDDAY, run.AFTERNOON]:
				run.life["place"] = where
				run.life["block"] = block
				_open_place()
				terms = llm.key_terms(place.expected())
				too_long.append_array(Array(terms).filter(func(term: String) -> bool:
					return term.split(" ").size() > 5 or term.length() > 50 or term.is_empty()))
				if terms.is_empty() and not place.phrases().is_empty():
					without.append(where)
	run.has_cashier = false
	_check("no term is too long for Scribe", too_long, [])
	_check("every place with phrases has a list", without, [])


func _test_better_job() -> void:
	run.has_cashier = true
	_new_life()
	run.life["block"] = run.EVENING
	_check("you can't apply without an ad", _do("application", "sent").is_empty(), false)
	for i: int in 3:
		_do("job_ad", "read")
	_do("application", "sent")
	_check("three ads and an application cost 4 energy", run.life["energy"], 4)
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
	run.has_cashier = false


func _test_price() -> void:
	_new_life(true, "cashier")
	_do("player", "goes_work")
	_check("the right price", _paid_after(["price"], 7), true)
	_check("a wrong price", _paid_after(["price"], 8), false)
	_check("the customer looks at the till", place.line({ "refused": "" }, false), "The customer looks at the $7 on the till and shakes their head.")
	_check("a greeting and the right price", _paid_after(["good_day", "price"], 7), true)
	_check("a greeting and a wrong price", _paid_after(["good_day", "price"], 5), false)
	_check("the customer looks at the till again", place.line({ "refused": "" }, false), "The customer looks at the $7 on the till and shakes their head.")
	_check("only a greeting", _paid_after(["good_day"], 0), false)
	run.life["person"] = { "kind": "arrives", "look": "plum", "scene": "", "price": 7 }
	place.apply([{ "node": "customer", "to": "price", "number": 7 }])
	_check("a price for someone who just came in", place.line({ "refused": "" }, false), "The customer looks confused and walks on.")


# Whether the customer at the till pays their $7.
func _paid_after(said: Array, number: int) -> bool:
	run.life["person"] = { "kind": "pays", "look": "plum", "scene": "The groceries come to $%d.", "price": 7 }
	var before: int = run.life["money"]
	place.apply(said.map(func(to: String) -> Dictionary: return { "node": "customer", "to": to, "number": number }))
	return run.life["money"] > before


# What's in the list with the phrases.
func _test_phrases() -> void:
	_new_life()
	_check("the first morning", _list(), [
		"Eat the apple", "Read the book (1 energy)", "Go to work (Starts at 10:00, 4 energy)", "Wait (Until 10:00)",
	])
	_do("fridge", "closed")
	_check("a closed fridge comes first", _list()[0], "Open the fridge")
	_do("player", "goes_work")
	_check("the greeter", _list(), ["Say hello"])
	while place._is_serving():
		_serve()
	_check("the lunch break", _list(), ["Go to the cafeteria", "Go shopping (1 energy)", "Go home"])
	run.has_overtime = true
	_check("with overtime", _list()[0], "Keep working (Until 14:00)")
	run.has_overtime = false
	_do("player", "goes_cafeteria")
	_check("the cafeteria", _list(), ["Ask for the soup", "Go shopping (1 energy)", "Go home"])
	_do("soup", "ordered")
	_check("after the soup", _list()[0], "Answer your neighbor")
	run.life["stock"] = ["apple", "cheese"]
	_do("player", "goes_store")
	_check("the store", _list(), ["Take something", "Check out", "Go home"])
	run.life["money"] = 4
	_do("cheese", "in_basket")
	_check("with an empty wallet and a full basket", _list(), ["Put something back", "Check out ($4 for your basket)", "Go home ($4 for your basket)"])
	_do("player", "goes_home")
	run.life["fridge"] = { "ham": 1, "sausage": 1, "milk": 1 }
	_check("the evening", _list(), [
		"Eat the ham", "Cook the sausage (1 energy)", "Drink the milk", "Spend time with the cat (1 energy)",
		"Give the cat the ham (1 energy)", "Give the cat the milk (1 energy)", "Read the book (1 energy)",
		"Go to bed",
	])
	run.has_cashier = true
	_check("with the job ads", _list()[-2], "Read a job ad (1 energy)")
	run.life["energy"] = 0
	_check("without energy", _list(), ["Eat the ham", "Drink the milk", "Go to bed"])
	run.life["energy"] = 5
	run.life["ads"] = run.ADS
	_check("after the last ad", _list()[-2], "Apply for the job (Cashier, 1 energy)")
	_new_life()
	run.life["applied"] = true
	_check("the day of the interview", _list()[-2], "Go to the interview (Starts at 14:00, 2 energy)")
	run.has_cashier = false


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
	_new_life()
	run.life.erase("stock")
	run.life["pan"] = 1
	run.life["today"]["worked"] = true
	for key: String in ["rules", "shifts", "tips"]:
		run.life.erase(key)
	run._update_old_life()
	_check("a life from before the levels goes on with the next one", [run.life["shifts"], run.life["rules"]["things"].size()], [1, 1])
	run.life["today"]["worked"] = false
	_check("a life from before there was more food goes on", [run.life["stock"].size(), run.life["pan"]], [8, { "sausage": 1 }])
	run.life["stock"] = ["apple", "tuna"]
	run.life["fridge"] = { "apple": 1, "water": 2 }
	run.life["pan"] = { "sausage": 1, "meat": 1 }
	run.life["basket"] = { "muesli": 1 }
	run.life["today"]["bought"] = { "croissant": 2, "bread": 4 }
	run._update_old_life()
	_check("food that isn't in the game anymore is gone from a saved life", [run.life["stock"], run.life["fridge"], run.life["pan"], run.life["basket"], run.life["today"]["bought"]],
			[["apple"], { "apple": 1 }, { "sausage": 1 }, {}, { "bread": 4 }])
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
