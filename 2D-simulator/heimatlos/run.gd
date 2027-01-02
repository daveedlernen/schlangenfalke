extends Node
# The life you're in: the day, the clock, your money, your health and what you own. The numbers of
# the game are at the top of this file, except for the food, which is in food.gd. Only this file
# changes a life. A place asks whether something is allowed, and then tells this file that you did it.

const BLOCKS: Array[String] = ["morning", "midday", "afternoon", "evening"]
const MORNING: int = 0
const MIDDAY: int = 1
const AFTERNOON: int = 2
const EVENING: int = 3

# Every day has the same stops, one after the other, and "block" is which of the BLOCKS that is. The
# time only depends on where you are. After work and after lunch the day takes you to the next stop by
# itself, and from home and from the store you say or tap that you go there.
const DAY: Array[Dictionary] = [
	{ "place": "home", "time": "06:00", "block": MORNING },
	{ "place": "work", "time": "10:00", "block": MIDDAY },
	{ "place": "cafeteria", "time": "14:00", "block": MIDDAY },
	{ "place": "work", "time": "15:00", "block": MIDDAY },
	{ "place": "store", "time": "17:00", "block": AFTERNOON },
	{ "place": "home", "time": "18:00", "block": EVENING },
	{ "place": "bed", "time": "18:00", "block": EVENING },
]
# A shift goes by in this many steps. In the first ones there can be another level after half of them.
const SHIFT_STEPS: int = 8
# A shift, in real seconds. Customers keep coming until it's over.
const SHIFT_SECONDS: float = 120
# The same for a greeter's shift with the short levels, see LAST_SHORT_LEVEL in rules.gd.
const SHORT_SHIFT_SECONDS: float = 60

const STIPEND: int = 2
# What a customer who got the right words or the right food pays you, for each job.
const WAGES: Dictionary = { "greeter": 1, "waiter": 8 }
# And what a compliment that fits brings the greeter on top of that.
const EXTRA_WAGE: int = 1
# What the waiter gets on top of it, and what food costs that nobody paid for.
const TIP: int = 2
const WASTED_FOOD: int = 6

const START_HEALTH: int = 4
const MAX_HEALTH: int = 5

const SAVED_NAME: String = "heimatlos_life"
const SAVED_FILE: String = "user://life.json"   # only used outside a browser

# Empty when there's no life. new_life() shows what's in it.
var life: Dictionary = {}
# Off in the tests, so they don't touch your own life.
var saves: bool = true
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
	life = _blank_life()
	life["knows_german"] = with_german
	life["gender"] = gender
	life["eyes"] = eyes if eyes > 0 else Person.eyes_of_heimatlos(gender)
	life["job"] = job
	life["stipend"] = stipend
	life["rules"] = Rules.roll()
	# A life from the debug list always has all of them.
	life["tips"] = [] if is_made_up or repeats_tips else Array(Settings.tips)
	_wake_up()
	save()


# Everything that's in a life. A saved one needs all of it too, see _can_go_on().
func _blank_life() -> Dictionary:
	return {
		"knows_german": false,   # what you picked in level_page.gd
		"gender": "",
		"eyes": 0,
		"job": "",
		"stipend": false,
		"day": 0,
		"block": 0,        # which of the BLOCKS it is
		"used": 0,         # how many of the SHIFT_STEPS are over
		"place": "home",   # one of the places in DAY
		"money": 0,
		"health": START_HEALTH,
		"fridge": { "apple": 1 },
		"fridge_open": true,
		"pan": {},         # what's cooked and ready to eat
		"stock": [],       # what the store has today
		"basket": {},
		"unpaid": 0,       # what you've earned in the shift that's going on, see end_shift()
		"greeted": 0,      # how many customers that was
		"compliments": 0,  # and how many of them paid extra
		"shifts": 0,       # how many you've started
		"rules": {},       # see roll() in rules.gd
		"tips": [],        # which ones you don't need anymore
		"listed": [],      # the names of the phrases you've seen in the list
		"looked_up": [],   # and of the ones you've clicked there
		"person": {},      # who's in front of you at work
		"today": _blank_day(),
	}


# What the page at the end of the day needs, and what you can only do once a day.
func _blank_day() -> Dictionary:
	return {
		"money": 0,        # what you woke up with
		"stipend": 0,
		"earned": 0,
		"bought": {},
		"worked": false,
		"soup": false,
		"cat": false,
		"book": false,
	}


# Whether you know some German. Without any, you read off everything you say for the first time. With
# some, the game's texts only tell you what to do, and your own German already counts in the tutorials.
func knows_german() -> bool:
	return life["knows_german"]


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
	life["today"] = _blank_day()
	life["today"]["money"] = life["money"]
	life["today"]["stipend"] = stipend
	life["day"] += 1
	life["block"] = MORNING
	life["used"] = 0
	life["place"] = "home"
	life["fridge_open"] = true
	life["stock"] = Food.pick_stock()
	life["money"] += stipend


# The day

func clock() -> String:
	return DAY[_stop()]["time"]


# Which of the stops in DAY you're at. You're at home and at work twice.
func _stop() -> int:
	var here: Array = range(DAY.size()).filter(func(i: int) -> bool: return DAY[i]["place"] == life["place"])
	var is_second_time: bool = life["block"] == EVENING if life["place"] == "home" else life["today"].get("second_shift", false)
	return here[-1] if is_second_time else here[0]


# Where you can go from here. For now that's always one place, and none once you're in bed.
func next_places() -> Array[String]:
	var result: Array[String] = []
	if _stop() + 1 < DAY.size():
		result.append(DAY[_stop() + 1]["place"])
	return result


func why_not_go(place: String) -> String:
	return "" if place in next_places() else "You can't go there now."


# You go to one of the next_places().
func go(place: String) -> void:
	var stop: int = DAY.find_custom(func(other: Dictionary) -> bool: return other["place"] == place, _stop() + 1)
	match place:
		"home":
			_pay()
			life["fridge_open"] = true
		"work":
			if life["today"]["worked"]:
				life["today"]["second_shift"] = true
			life["today"]["worked"] = true
			life["shifts"] += 1
			life["used"] = 0
	life["place"] = place
	life["block"] = DAY[stop]["block"]


# The next of the SHIFT_STEPS.
func use_step() -> void:
	life["used"] += 1


# Food

func price(item: String) -> int:
	return Food.ALL[item]["price"]


func has(item: String) -> bool:
	return life["fridge"].has(item)


func eat(item: String) -> void:
	_take(life["pan"] if Food.is_raw(item) else life["fridge"], item)
	_restore_health()


func cook(item: String) -> void:
	_take(life["fridge"], item)
	life["pan"][item] = life["pan"].get(item, 0) + 1


func eat_soup() -> void:
	life["today"]["soup"] = true
	_restore_health()


# Anything you eat gives 1 back.
func _restore_health() -> void:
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
		life["unpaid"] += wage
		life["greeted"] += 1
		if extra > 0:
			life["compliments"] += 1


# You already have this money, but you only see it once the shift is over.
func unpaid() -> int:
	return life["unpaid"]


# The greeter's shift is over. Returns how many customers got the right words, how many of them paid
# extra for a compliment, and what you've earned with that. It takes 1 health, and that can be the end
# of your life, see is_over().
func end_shift() -> Dictionary:
	var result: Dictionary = {
		"greeted": life["greeted"], "compliments": life["compliments"], "earned": life["unpaid"],
	}
	life["unpaid"] = 0
	life["greeted"] = 0
	life["compliments"] = 0
	life["health"] -= 1
	return result


# The same for the waiter, who counts everything until then. It can also be less than 0, and then it comes out of
# the money you have. So you can have less than 0 too.
func pay_waiter(earned: int) -> void:
	life["money"] += earned
	life["today"]["earned"] += earned
	life["health"] -= 1


# "kitchen", see first_morning() in places/home.gd, or "level_1" to "level_4", see start_shift() in
# places/greeter.gd.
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
	life["today"]["cat"] = true


func feed_cat(item: String) -> void:
	_take(life["fridge"], item)
	be_with_cat()


func read_book() -> void:
	life["today"]["book"] = true


# The night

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


func sleep() -> void:
	_wake_up()
	save()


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
	var saved: Variant = _whole_numbers(JSON.parse_string(text))
	if saved is Dictionary and _can_go_on(saved):
		life = saved


# Whether the game can go on with a saved life. One from an older version can miss something, or have
# a job, a place or food that's gone. Then it's as if there was none.
func _can_go_on(saved: Dictionary) -> bool:
	if not _has_all(saved, _blank_life()) or not _has_all(saved["today"], _blank_day()):
		return false
	var food: Array = saved["stock"].duplicate()
	for some: Dictionary in [saved["fridge"], saved["pan"], saved["basket"], saved["today"]["bought"]]:
		food.append_array(some.keys())
	return (WAGES.has(saved["job"])
			and DAY.any(func(stop: Dictionary) -> bool: return stop["place"] == saved["place"])
			and food.all(func(item: String) -> bool: return Food.ALL.has(item))
			and saved["rules"].get("item") in Rules.ITEMS)


# Whether everything that's in "needed" is there too, and of the same kind.
func _has_all(saved: Dictionary, needed: Dictionary) -> bool:
	return needed.keys().all(func(key: String) -> bool: return typeof(saved.get(key)) == typeof(needed[key]))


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
