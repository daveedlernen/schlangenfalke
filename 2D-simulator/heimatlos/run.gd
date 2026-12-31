extends Node
# The life you're in: the day, the clock, your money, your hunger, your energy, your
# health and what you own. The numbers of the game are at the top of this file, except
# for the food, which is in food.gd. Only this file changes a life. A place asks whether something is allowed, and then
# tells this file that you did it.

const BLOCKS: Array[String] = ["morning", "midday", "afternoon", "evening"]
const MIDDAY: int = 1
const AFTERNOON: int = 2
const EVENING: int = 3

# Every waking block lasts four hours, starting at 6:00. A sentence uses up 24
# minutes, right or wrong.
const SENTENCES: int = 10
const MINUTES: int = 24
const FIRST_HOUR: int = 6
# With a schedule the time only depends on the place, and at home on whether you've been out yet.
const MORNING_TIME: String = "06:00"
const TIMES: Dictionary = {
	"work": "10:00", "cafeteria": "14:00", "store": "15:00", "home": "18:00", "bed": "18:00",
}
# Where you go from each place, see next_place(). From home it's work in the morning and bed in the
# evening.
const NEXT: Dictionary = { "work": "cafeteria", "cafeteria": "store", "store": "home" }
# As a greeter you go back to work after the cafeteria, and only then to the store.
const SECOND_SHIFT_TIMES: Dictionary = { "work": "15:00", "store": "17:00" }
# The end of the midday block is lunch, or two more customers.
const LUNCH_SENTENCES: int = 2
# The greeter's shift until lunch, in real seconds. Customers keep coming until it's over.
const SHIFT_SECONDS: float = 120
# The same for a shift with the short levels, see LAST_SHORT_LEVEL in rules.gd.
const SHORT_SHIFT_SECONDS: float = 60

const STIPEND: int = 2
# What a customer who got the right words pays you.
const WAGES: Dictionary = { "greeter": 1, "guard": 1, "cashier": 2 }
# And what a compliment that fits brings the greeter on top of that.
const EXTRA_WAGE: int = 1

const START_HUNGER: int = 4
const BLOCK_HUNGER: int = 2
const NIGHT_HUNGER: int = 2
const MAX_HUNGER: int = 10
# Going to bed with more than this is a hungry night.
const HUNGRY: int = 5

const START_HEALTH: int = 4
const MAX_HEALTH: int = 5
const BASE_ENERGY: int = 4
const MAX_ENERGY: int = 10
const COSTS: Dictionary = {
	"work": 4, "interview": 2, "store": 1, "cook": 1, "cat": 1, "book": 1, "ad": 1, "apply": 1,
}

const SOUP: int = 4
# Every week, food costs $1 more and the soup fills you up 1 less.
const WEEK: int = 7

const ADS: int = 3
const QUESTIONS: int = 8
const RIGHT_ANSWERS: int = 6

const SAVED_NAME: String = "heimatlos_life"
const SAVED_FILE: String = "user://life.json"   # only used outside a browser

const TOO_TIRED: String = "You're too tired for that today."

# Empty when there's no life. new_life() shows what's in it.
var life: Dictionary = {}
# Off in the tests, so they don't touch your own life.
var saves: bool = true
# The job as a cashier is a placeholder, together with what leads to it: the job ads, the
# application and the interview. All of it still works, but while this is off nobody gets there.
var has_cashier: bool = false
# Working through lunch. It still works too, but while this is off you can't pick it, because
# it isn't an interesting choice yet.
var has_overtime: bool = false
# Every day is the same: home, work, cafeteria, work, store, home, bed. Once you've gone to work, the
# day takes you to the next place by itself, and sentences take no time. While this is off you go
# where you want, every sentence takes time, places have opening hours, and you can wait.
var has_schedule: bool = true
# Every week, food gets more expensive and the soup fills you up less, see WEEK.
var has_weekly_prices: bool = false
# The cat and the book cost energy and are good for your health. While this is off you can
# still spend time with them, but it doesn't do anything.
var has_comfort: bool = false
# Work and most other things cost energy, and without enough of it you're too tired.
var has_energy: bool = false
# You get hungry during the day, and going to bed hungry takes 1 health. While this is off, every
# shift as a greeter takes 1, and anything you eat gives 1 back.
var has_hunger: bool = false
# The job as a security guard. While this is off, everyone is a greeter.
var has_guard: bool = false
# Every new life has all the tutorials again. While this is off, each of them is only there once ever.
var repeats_tips: bool = true
# Whether the list with the phrases at home also has the book and the way to work. Both still work
# while this is off.
var lists_all_phrases: bool = false
# A life from the debug list. It's never saved, and yours comes back after it.
var is_made_up: bool = false
# What save() has saved, or "" without a life.
var _saved: String = ""


func _ready() -> void:
	_load()


func exists() -> bool:
	return not life.is_empty()


# "eyes" is 50 or 100. Without it, it's one that goes with the gender.
func new_life(gender: String, job: String, stipend: bool, eyes: int = 0, with_german: bool = false) -> void:
	life = {
		"knows_german": with_german,   # what you picked in level_page.gd
		"gender": gender,
		"eyes": eyes if eyes > 0 else Person.eyes_of_heimatlos(gender),
		"job": job,
		"stipend": stipend,
		"day": 0,
		"block": 0,        # which of the BLOCKS it is
		"used": 0,         # how many of its sentences are gone
		"place": "home",   # or work, cafeteria, store, interview, bed
		"money": 0,
		"hunger": START_HUNGER,
		"energy": 0,
		"health": START_HEALTH,
		"fridge": { "apple": 1 },
		"fridge_open": true,
		"pan": {},         # what's cooked and ready to eat
		"stock": [],       # what the store has today
		"basket": {},
		"ads": 0,          # how many job ads you've read
		"applied": false,
		"asked": 0,        # how far the interview is
		"right": 0,
		"overtime": false,
		"unpaid": 0,       # what you've earned in the shift that's going on, see end_shift()
		"greeted": 0,      # how many customers that was
		"compliments": 0,  # and how many of them paid extra
		"shifts": 0,       # how many you've started
		"rules": Rules.roll(),
		# Which tips you don't need anymore. A life from the debug list always has all of them.
		"tips": [] if is_made_up or repeats_tips else Array(Settings.tips),
		"listed": [],      # the names of the phrases you've seen in the list
		"looked_up": [],   # and of the ones you've clicked there
		"person": {},      # who's in front of you at work
		"today": {},
	}
	_wake_up()
	save()


# Whether you know some German. Without any, you read off everything you say for the first time. With
# some, the game's texts only tell you what to do, and more of your own German counts. A life from
# before you could pick that goes on without.
func knows_german() -> bool:
	return life.get("knows_german", false)


# What your health is called.
func health_name(in_german: bool = knows_german()) -> String:
	return "Gesundheit" if in_german else "Health"


func start_made_up_life(job: String) -> void:
	is_made_up = true
	new_life("nonbinary", job, true)


# Your own life, as it was when you got to the place you're in. So that place starts over.
func back_to_your_life() -> void:
	is_made_up = false
	life = {}
	_read(_saved)


func _wake_up() -> void:
	var stipend: int = STIPEND if life["stipend"] else 0
	# What the page at the end of the day needs, and what you can only do once a day.
	life["today"] = {
		"money": life["money"],
		"stipend": stipend,
		"earned": 0,
		"bought": {},
		"worked": false,
		"soup": false,
		"cat": false,
		"book": false,
	}
	life["day"] += 1
	life["block"] = 0
	life["used"] = 0
	life["place"] = "home"
	life["fridge_open"] = true
	life["overtime"] = false
	life["stock"] = Food.pick_stock()
	life["money"] += stipend
	life["energy"] = mini(MAX_ENERGY, BASE_ENERGY + life["health"])


# Time

func clock() -> String:
	if has_schedule:
		if _is_morning_at_home():
			return MORNING_TIME
		var times: Dictionary = TIMES.merged(SECOND_SHIFT_TIMES, true) if has_second_shift() else TIMES
		return times.get(life["place"], "")
	var minutes: int = (FIRST_HOUR + life["block"] * 4) * 60 + life["used"] * MINUTES
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func sentences_left() -> int:
	return SENTENCES - life["used"]


func use_sentence() -> void:
	life["used"] += 1
	if sentences_left() <= 0:
		next_block()


func _is_morning_at_home() -> bool:
	return life["place"] == "home" and life["block"] == 0


# The only place you can go to with a schedule.
func next_place() -> String:
	if life["place"] == "home":
		return "work" if _is_morning_at_home() else "bed"
	if life["place"] == "cafeteria" and _is_second_shift_next():
		return "work"
	if life["place"] == "work" and has_second_shift():
		return "store"
	return NEXT.get(life["place"], "home")


# Whether you've started your second shift today.
func has_second_shift() -> bool:
	return life["today"].get("second_shift", false)


func _is_second_shift_next() -> bool:
	return (has_schedule and life["job"] == "greeter" and life["block"] == MIDDAY
			and life["today"]["worked"] and not has_second_shift())


# When the evening is over you're in bed, wherever you were.
func next_block() -> void:
	life["used"] = 0
	_get_hungry(BLOCK_HUNGER)
	if life["block"] == EVENING:
		life["place"] = "bed"
		return
	life["block"] += 1
	if life["block"] == EVENING and life["place"] != "home":
		_come_home()


func weeks() -> int:
	if not has_weekly_prices:
		return 0
	return (life["day"] - 1) / WEEK


func _get_hungry(amount: int) -> void:
	if not has_hunger:
		return
	life["hunger"] = mini(MAX_HUNGER, life["hunger"] + amount)


# Going places. This never uses up a sentence.

func why_not_go(place: String) -> String:
	if has_schedule:   # being too tired doesn't stop you, or you'd be stuck
		return "" if place == next_place() else "You can't go there now."
	var block: int = life["block"]
	match place:
		"work":
			if life["today"]["worked"]:
				return "You've already worked today."
			if block > MIDDAY or (block == MIDDAY and sentences_left() <= LUNCH_SENTENCES):
				return "It's too late. Your shift is from 10:00 to 14:00."
		"cafeteria":
			if block > MIDDAY:
				return "The cafeteria only serves lunch, until 14:00."
			if life["today"]["soup"]:
				return "You've already had your soup today."
		"store":
			if block == 0:
				return "The store isn't open yet. It opens at 10:00."
			if block == EVENING:
				return "The store is closed. It's open until 18:00."
		"interview":
			if not has_cashier or not life["applied"]:
				return "Nobody has invited you to an interview."
			if block > AFTERNOON or (block == AFTERNOON and sentences_left() < QUESTIONS):
				return "It's too late. The interview was at 14:00."
		"bed":
			if life["place"] != "home":
				return "Your bed is at home."
	return why_not_spend(place) if COSTS.has(place) else ""


func go(place: String) -> void:
	var from: String = life["place"]
	match place:
		"home":
			_come_home()
			if has_schedule:
				_skip_to_evening()
				return
			# Shopping and the interview take up the whole afternoon.
			if life["block"] == AFTERNOON and from in ["store", "interview"]:
				next_block()
			elif life["block"] == MIDDAY and from in ["work", "cafeteria"]:
				next_block()
			return
		"bed":
			while life["place"] != "bed":
				next_block()
			return
		"work", "cafeteria":
			if life["block"] == 0:
				next_block()
		"store":
			if has_schedule and life["block"] == MIDDAY:
				next_block()
		"interview":
			while life["block"] < AFTERNOON:
				next_block()
	if COSTS.has(place):
		_spend(place)
	if place == "work":
		if _is_second_shift_next():
			life["today"]["second_shift"] = true
			if sentences_left() <= LUNCH_SENTENCES:   # the first shift is over
				life["used"] = 0
		life["today"]["worked"] = true
		life["shifts"] += 1
	if place == "interview":
		life["asked"] = 0
		life["right"] = 0
	life["place"] = place


func _come_home() -> void:
	_pay()
	life["place"] = "home"
	life["fridge_open"] = true


func _skip_to_evening() -> void:
	while life["block"] < EVENING:
		next_block()


# Energy

func cost(of: String) -> int:
	if not has_energy:
		return 0
	if of == "work" and _is_second_shift_next():
		return 0
	return 0 if of in ["cat", "book"] and not has_comfort else COSTS[of]


func why_not_spend(on: String) -> String:
	return "" if life["energy"] >= cost(on) else TOO_TIRED


func _spend(on: String) -> void:
	life["energy"] = maxi(0, life["energy"] - cost(on))


# Food

func price(item: String) -> int:
	return Food.ALL[item]["price"] + weeks()


func soup_fills() -> int:
	return maxi(0, SOUP - weeks())


func has(item: String) -> bool:
	return life["fridge"].has(item)


func eat(item: String) -> void:
	_take(life["pan"] if Food.is_raw(item) else life["fridge"], item)
	_get_full(Food.ALL[item]["fills"])


func cook(item: String) -> void:
	_spend("cook")
	_take(life["fridge"], item)
	life["pan"][item] = life["pan"].get(item, 0) + 1


func eat_soup() -> void:
	life["today"]["soup"] = true
	_get_full(soup_fills())


func _get_full(amount: int) -> void:
	if has_hunger:
		life["hunger"] = maxi(0, life["hunger"] - amount)
	else:
		life["health"] = mini(MAX_HEALTH, life["health"] + 1)


# The store

func basket_total() -> int:
	var total: int = 0
	for item: String in life["basket"]:
		total += life["basket"][item] * price(item)
	return total


func put_in_basket(item: String) -> void:
	life["basket"][item] = life["basket"].get(item, 0) + 1


func put_back(item: String) -> void:
	_take(life["basket"], item)


# Whatever is in the basket is paid for on the way out.
func _pay() -> void:
	life["money"] -= basket_total()
	for item: String in life["basket"]:
		var amount: int = life["basket"][item]
		life["fridge"][item] = life["fridge"].get(item, 0) + amount
		var bought: Dictionary = life["today"]["bought"]
		bought[item] = bought.get(item, 0) + amount * price(item)
	life["basket"] = {}


func _take(from: Dictionary, item: String) -> void:
	from[item] -= 1
	if from[item] <= 0:
		from.erase(item)


# Work

func earn(extra: int = 0) -> void:
	var wage: int = WAGES[life["job"]] + extra
	life["money"] += wage
	life["today"]["earned"] += wage
	if life["job"] == "greeter":
		life["unpaid"] = unpaid() + wage
		life["greeted"] = life.get("greeted", 0) + 1
		if extra > 0:
			life["compliments"] = life.get("compliments", 0) + 1


# You already have this money, but you only see it once the shift is over.
func unpaid() -> int:
	return life.get("unpaid", 0)


# The greeter's shift is over. Returns how many customers got the right words, how many of them paid
# extra for a compliment, and what you've earned with that. It takes health, and that can be the end of your life, see is_over().
func end_shift() -> Dictionary:
	var result: Dictionary = {
		"greeted": life.get("greeted", 0), "compliments": life.get("compliments", 0), "earned": unpaid(),
	}
	life["unpaid"] = 0
	life["greeted"] = 0
	life["compliments"] = 0
	if not has_hunger:
		life["health"] -= 1
	return result


# "level_1" to "level_4", see begin() in places/greeter.gd.
func needs_tip(tip: String) -> bool:
	return not tip in life["tips"]


func drop_tip(tip: String) -> void:
	if not needs_tip(tip):
		return
	life["tips"].append(tip)


# From now on you've had them in any life.
func _save_tips() -> void:
	var is_new: bool = false
	for tip: String in life.get("tips", []):
		if not tip in Settings.tips:
			Settings.tips.append(tip)
			is_new = true
	if is_new:
		Settings.save()


# As if you'd never had any, for trying them out. The rest of your life stays as it is.
func clear_tips() -> void:
	back_to_your_life()
	Settings.tips = []
	if not life.is_empty():
		life["tips"] = []
	if saves:
		Settings.save()
		save()


# The evening

func be_with_cat() -> void:
	_spend("cat")
	life["today"]["cat"] = true


func feed_cat(item: String) -> void:
	_take(life["fridge"], item)
	be_with_cat()


func read_book() -> void:
	_spend("book")
	life["today"]["book"] = true


# A better job

func read_ad() -> void:
	_spend("ad")
	life["ads"] += 1


func apply_for_job() -> void:
	_spend("apply")
	life["applied"] = true


# Returns true when that was the last question.
func answer(was_right: bool) -> bool:
	life["asked"] += 1
	if was_right:
		life["right"] += 1
	if life["asked"] < QUESTIONS:
		return false
	life["applied"] = false
	if was_hired():
		life["job"] = "cashier"
	return true


func was_hired() -> bool:
	return life["right"] >= RIGHT_ANSWERS


# The night

func is_hungry_night() -> bool:
	return has_hunger and life["hunger"] > HUNGRY


# The cat and the book only help if you don't go to bed hungry.
func health_after_night() -> int:
	if is_hungry_night():
		return life["health"] - 1
	var gained: int = int(life["today"]["cat"]) + int(life["today"]["book"]) if has_comfort else 0
	return mini(MAX_HEALTH, life["health"] + gained)


func is_over() -> bool:
	return exists() and life["health"] <= 0


# Returns how many days you lived.
func end_life() -> int:
	var days: int = life["day"]
	if saves and not is_made_up:
		_save_tips()
	life = {}
	save()
	return days


# Returns how many days you lived if you don't wake up again, and otherwise 0.
func sleep() -> int:
	life["health"] = health_after_night()
	if is_over():
		return end_life()
	_get_hungry(NIGHT_HUNGER)
	_wake_up()
	save()
	return 0


# Saving. It's only saved when you get to a place, together with the tips. So when you come back in
# the middle of one, it starts over. In a browser every branch's page shares the same storage, so the
# name has the page's folder in it.

func save() -> void:
	if is_made_up:
		return
	_saved = "" if life.is_empty() else JSON.stringify(life)
	if not saves:
		return
	_save_tips()
	if Web.in_browser:
		Web.save_text("localStorage", SAVED_NAME + Web.folder(), _saved)
		return
	var file: FileAccess = FileAccess.open(SAVED_FILE, FileAccess.WRITE)
	if file != null:
		file.store_string(_saved)


func _load() -> void:
	if Web.in_browser:
		_saved = Web.load_text("localStorage", SAVED_NAME + Web.folder())
	elif FileAccess.file_exists(SAVED_FILE):
		_saved = FileAccess.get_file_as_string(SAVED_FILE)
	_read(_saved)


func _read(text: String) -> void:
	if text.is_empty():
		return
	var saved: Variant = JSON.parse_string(text)
	if saved is Dictionary and saved.has("today"):
		life = _whole_numbers(saved)
		_update_old_life()


# A life that was saved when there were only apples, tuna and sausages, before Heimatlos had
# their own eyes, or before the greeter had levels. Whoever was the cashier, or on the way
# there, is a greeter while that's off.
func _update_old_life() -> void:
	if not has_cashier:
		life["applied"] = false
		if life["job"] == "cashier":
			life["job"] = "greeter"
			life["person"] = {}
		if life["place"] == "interview":
			life["place"] = "home"
	if life["job"] == "guard" and not has_guard:
		_become_greeter()
	if not life.has("stock"):
		life["stock"] = Food.pick_stock()
	if not life.has("eyes"):
		life["eyes"] = Person.eyes_of_heimatlos(life["gender"])
	if not life.has("rules"):
		life["shifts"] = 1 if life["today"]["worked"] else 0
		life["rules"] = Rules.roll()
		life["tips"] = Array(Settings.tips)
	# Another version of the greeter had no thing of its own, or one that isn't there anymore.
	if not life["rules"].get("item", "") in Rules.ITEMS:
		life["rules"] = Rules.roll()
	if life["pan"] is int:
		life["pan"] = { "sausage": life["pan"] } if life["pan"] > 0 else {}
	# Some food isn't in the game anymore.
	for food: Dictionary in [life["fridge"], life["pan"], life["basket"], life["today"]["bought"]]:
		for item: String in food.keys():
			if not Food.ALL.has(item):
				food.erase(item)
	life["stock"] = life["stock"].filter(func(item: String) -> bool: return Food.ALL.has(item))
	if life["person"].has("scene"):
		life["person"]["scene"] = life["person"]["scene"].replace("€", "$")
	# With a schedule you're only at home in the morning and in the evening.
	if has_schedule and life["place"] == "home" and life["block"] > 0:
		_skip_to_evening()


# A guard goes on as a greeter who has never worked, also in the middle of a shift.
func _become_greeter() -> void:
	life["job"] = "greeter"
	life["person"] = {}
	life["shifts"] = 0
	if life["place"] == "work" and life["block"] == MIDDAY and sentences_left() > LUNCH_SENTENCES:
		life["shifts"] = 1
		life["used"] = 0


# JSON turns every number into a float, and there are only whole ones in a life.
func _whole_numbers(value: Variant) -> Variant:
	if value is float:
		return int(value)
	if value is Dictionary:
		for key: Variant in value:
			value[key] = _whole_numbers(value[key])
	if value is Array:
		for i: int in value.size():
			value[i] = _whole_numbers(value[i])
	return value
