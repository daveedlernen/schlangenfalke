extends "res://heimatlos/places/work.gd"
# The waiter's work, in a restaurant with a few tables and a kitchen. German is the controls: you say what
# you do, and then Heimatlos does it. You can't tap anything.
#
# A shift takes two minutes. A customer sits down, you go there, and they order. In the kitchen you tell the
# cook what to make. Once the bell rings, you take the food and bring it to the table. Nothing tells you who
# ordered what. If you forget, you can ask again, but then there's no tip.
#
# You can say one thing after the other, and then a short way is enough, like "Ich nehme den Fisch" and
# "Tisch links!" Or you say all of it in one sentence, like "Ich gehe zur Küche und bringe den Fisch zum
# Tisch links." But then nothing can be missing. Without the kitchen you get there with empty hands.
#
# A mistake stops you, and you read what's right. Only "Links" isn't a mistake, but it's short. That's enough if you
# don't know any German, and not if you know some, see judge().
#
# Nobody hears where you're going. Only what you say to the cook is in a speech bubble, and for that Heimatlos turns
# to the kitchen.
#
# Food that gets old, and food for the wrong customer, costs you the tip or even money. When the time is up, the
# shift is over right away, see end_of_shift() in work.gd. Every shift is the next one of the LEVELS.

# Where you can go. For another table, add it here:
#   table   where it stands in the picture: the middle of its feet. The kitchen doesn't have one
#   name    what the list calls it
#   line    what you read once you're there
#   says    how the list says that you go there
#   also    other ways to say it, as examples for the LLM and for the speech model
const PLACES: Dictionary = {
	"table_left": {
		"table": Vector2(2, 93),
		"name": "the table on the left",
		"line": "You're at the table on the left.",
		"says": ["Ich gehe zum Tisch links."],
		"also": ["Tisch links", "der linke Tisch", "der erste Tisch", "Tisch eins"],
	},
	"table_middle": {
		"table": Vector2(53, 93),
		"name": "the table in the middle",
		"line": "You're at the table in the middle.",
		"says": ["Ich gehe zum Tisch in der Mitte."],
		"also": ["Tisch in der Mitte", "der mittlere Tisch", "der zweite Tisch", "Tisch zwei"],
	},
	"table_right": {
		"table": Vector2(104, 93),
		"name": "the table on the right",
		"line": "You're at the table on the right.",
		"says": ["Ich gehe zum Tisch rechts."],
		"also": ["Tisch rechts", "der rechte Tisch", "der dritte Tisch", "Tisch drei"],
	},
	"kitchen": {
		"name": "the kitchen",
		"line": "You're in the kitchen.",
		"says": ["Ich gehe in die Küche."],
		"also": ["In die Küche", "Zur Küche", "Zurück zum Koch"],
	},
}

# What people order, by chance. For another one, add it here:
#   german    with its article, the way you order it
#   seconds   how long the cook needs for it
#   old       what it is once it has been standing around for too long
#   picture   the one in images/
const FOODS: Dictionary = {
	"fish": { "german": "den Fisch", "seconds": 16, "old": "cold", "picture": "food/fish" },
	"soup": { "german": "die Suppe", "seconds": 12, "old": "cold", "picture": "soup" },
	"chicken": { "german": "das Hähnchen", "seconds": 20, "old": "cold", "picture": "food/chicken" },
	"salad": { "german": "den Salat", "seconds": 8, "old": "wilted", "picture": "salad" },
}

# What customers say when they order, when they get it, and when it's something else.
const ORDERS: Array[String] = ["Ich möchte %s, bitte.", "Ich nehme %s, bitte.", "Für mich %s, bitte."]
# What you can say to them, just to be nice, and what they say then. Anything like that works.
const NICE_WORDS: Array[String] = ["Gerne!", "Sehr gerne!", "Kommt sofort!", "Alles klar!", "Guten Appetit!"]
const GLAD: Array[String] = ["Danke!", "Super!", "Prima!"]
const THANKS: Array[String] = ["Danke schön!", "Vielen Dank!", "Super, danke!", "Lecker, danke!"]
const NOT_MINE: String = "Das habe ich nicht bestellt."
const LOOKS_GOOD: String = "Oh, das sieht gut aus!"

# In seconds: how long food can stand in the kitchen until it's old, and until the cook throws it out.
const GETS_OLD: float = 30
const THROWN_OUT: float = 60
# The levels of your first shifts, from level 1 on. Every shift after these is like the last one.
#   seconds   how long the next customer waits for the last one who came. If that one is done before, the next one
#             comes after NEXT_CUSTOMER. INF is for always waiting until then
#   most      how many there can be at once. Whoever has their food doesn't count
#   orders    which of the FOODS they order. The cook also makes the others
const LEVELS: Array[Dictionary] = [
	{ "seconds": INF, "most": 1, "orders": ["salad", "soup"] },
	{ "seconds": 60.0, "most": 2, "orders": ["salad", "soup", "fish", "chicken"] },
	{ "seconds": 30.0, "most": 3, "orders": ["salad", "soup", "fish", "chicken"] },
	{ "seconds": 30.0, "most": 3, "orders": ["salad", "soup", "fish", "chicken"] },
]
# When the first customer comes, and how long it takes at least after someone is done or a table is free.
const FIRST_CUSTOMER: float = 2
const NEXT_CUSTOMER: float = 4
# How long someone eats.
const EATING: float = 5
# How long Heimatlos looks at the kitchen for an order.
const ORDERING: float = 3
# How likely it is that someone eats what they didn't order.
const EATS_ANYTHING: float = 0.5

# How much bigger the people are here than in their pictures, see _people_scale().
const PEOPLE: float = 1.5

# From the feet of a table: where its chair stands, where the hands of whoever sits there are, where the plate
# is, and where Heimatlos's feet are next to it.
const TO_CHAIR: Vector2 = Vector2(0, -25)
const TO_CUSTOMER: Vector2 = Vector2(0, -22)
const TO_PLATE: Vector2 = Vector2(0, -17)
const TO_HEIMATLOS: Vector2 = Vector2(-20, -6)
# Where Heimatlos's feet are in the kitchen, and where the first plates stand. There's no room for more. The first
# one is between Heimatlos and whoever sits at the table on the right, so you can always see it from the kitchen.
const IN_KITCHEN: Vector2 = Vector2(70, 62)
const READY_AT: Array[Vector2] = [Vector2(87, 47), Vector2(113, 47), Vector2(100, 47)]
# The rows in Heimatlos's picture.
enum Pose { AT_TABLE, WITH_PLATE, TO_YOU, TO_KITCHEN }
# In each of them: where the feet are, where the plate in the hand is, and everything but the shadow.
const FEET: Vector2 = Vector2(9, 32)
const PLATE: Vector2 = Vector2(19.5, 19)
const HEIMATLOS: Rect2 = Rect2(2, 0, 13, 32)
# And in a customer's picture: where the hands are, and the head and the body.
const HANDS: Vector2 = Vector2(9, 25)
const CUSTOMER: Rect2 = Rect2(2, -2, 14, 24)

# With only these words, you've said where something is, but not what. Umlauts are written like in "zurueck".
const ONLY_WHERE: Array[String] = [
	"links", "rechts", "mitte", "linke", "linken", "rechte", "rechten", "mittlere", "mittleren",
	"erste", "ersten", "zweite", "zweiten", "dritte", "dritten", "letzte", "letzten", "eins", "zwei", "drei",
	"der", "die", "das", "den", "dem", "in", "im", "zu", "zum", "zur", "nach", "und", "dann",
]
const WHY_TOO_SHORT: String = "Say that you mean the table."

@export var table: Texture2D
@export var chair: Texture2D
@export var plate: Texture2D
# What you hear on the way, the same as in the foyer.
@export var footstep_sounds: Array[AudioStream]
# And when someone gets the right food, or the wrong one.
@export var right_sounds: Array[AudioStream]
@export var wrong_sounds: Array[AudioStream]

# Where you are, one of the PLACES.
var _at: String = "kitchen"
# Who sits at which table, like "table_left":
#   person    see roll() in person.gd
#   order     one of the FOODS
#   state     "new" until they've ordered, then "waiting", and then "eating"
#   has_tip   whether there's still a tip for you
#   food      what they're eating
#   seconds   and for how long
var _customers: Dictionary = {}
# The food in the kitchen: { "food", "cooking", "standing" }. "cooking" is how many seconds it still needs, and
# "standing" is how many it has been ready for.
var _dishes: Array[Dictionary] = []
# The one you're holding, or {}. It gets old in your hands too.
var _in_hand: Dictionary = {}
# The last one who came, and how long it takes until the next one does.
var _newest: Dictionary = {}
var _until_customer: float = FIRST_CUSTOMER
# For the end of the shift: how many got their food, how many of them gave you a tip, and how much food nobody paid for.
var _served: int = 0
var _tips: int = 0
var _wasted: int = 0
# You've hit Start.
var _has_started: bool = false
# Your last sentence, what you read about it, and who ordered with it.
var _sentence: String = ""
var _story: String = ""
var _has_just_ordered: String = ""
# What's in the speech bubble: { "says", "who" }, or {}. "who" is the table of a customer, or "you" for an order.
var _heard: Dictionary = {}
var _still_ordering: float = 0   # in seconds


func _init() -> void:
	super()
	walls = "restaurant"
	hints = """The player gets around by saying where to go. Just the name of a place counts too, like "Tisch links!" or "der erste Tisch".
- With more than one thing in a sentence, list all of them, in the order they happen.
- Bringing food to a table is two things: first the player takes the food, and then the player goes to the table. "Ich bringe den Fisch zum Tisch links" is takes_fish and goes_to_table_left.
- The kitchen only counts if the sentence says it. "Ich gehe zur Küche und bringe den Fisch zum Tisch links" is goes_to_kitchen, takes_fish and goes_to_table_left.
- "Einmal den Fisch, bitte!" is an order for the cook, and "Ich nehme den Fisch" means taking it."""


func _ready() -> void:
	for place: Dictionary in PLACES.values():
		if place.has("table"):
			_stand($Tables, chair, place["table"] + TO_CHAIR)
			_stand($Tables, table, place["table"])
	super()


func arrive() -> void:
	director.run(start_shift)


func start_shift() -> void:
	await director.show_popup({
		"title": "Your shift as a waiter",
		"text": "You tie on the brown apron. A table pays $%d, and if everything is right, there's a $%d tip. Wasted food costs you $%d." % [Run.WAGES["waiter"], Run.TIP, Run.WASTED_FOOD],
	})
	_has_started = true
	director.show("Say in German where you want to go.")


# What you can do

func can_talk() -> bool:
	return _has_started and _is_serving()


func is_timed() -> bool:
	return _is_serving()


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not _is_serving():
		return result
	for place: String in PLACES:
		var means: String = "the player goes to %s, also just \"%s\"" % [PLACES[place]["name"], "\", \"".join(PLACES[place]["also"])]
		result.append(_deed("player", "goes_to_" + place, means, _go_to.bind(place)))
	for food: String in FOODS:
		var german: String = FOODS[food]["german"]
		result.append(_deed("player", "takes_" + food, "the player takes, carries or brings the %s (%s)" % [food, german], _take.bind(food)))
		result.append(_deed("cook", "makes_" + food, "the player tells the cook to make the %s, like \"Einmal %s, bitte!\"" % [food, german], _tell_cook.bind(food)))
	result.append(_deed("customer", "asked", "the player asks the customer what they want or what they ordered, like \"Was möchten Sie?\" or \"Was war das noch mal?\"", _ask_again))
	result.append(_deed("customer", "answered", "the player says something nice to the customer, like \"%s\"" % "\", \"".join(NICE_WORDS), _be_nice))
	return result


func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not _is_serving():
		return result
	var ready: Array = _ready_food()
	if _at == "kitchen":
		result.append(_phrase("Tell the cook what to make", _level()["orders"].map(_order_for_cook)))
	if _in_hand.is_empty():
		for food: String in ready:
			if _at == "kitchen":
				result.append(_phrase("Take the " + food, ["Ich nehme %s." % FOODS[food]["german"]]))
			else:
				result.append(_phrase("Get the %s and bring it to a table" % food, ["Ich gehe zur Küche und bringe %s zum …" % FOODS[food]["german"]]))
	if _customers.get(_at, {}).get("state") == "waiting":
		result.append(_phrase("Ask again", ["Was möchten Sie?", "Was war das noch mal?"]))
	for place: String in PLACES:
		result.append(_phrase("Go to " + PLACES[place]["name"], PLACES[place]["says"]))
	return result


func _order_for_cook(food: String) -> String:
	return "Einmal %s, bitte!" % FOODS[food]["german"]


# It's always the same, so that it doesn't give away what's ready.
func expected() -> PackedStringArray:
	var result: PackedStringArray = ["Was möchten Sie?", "Was war das noch mal?"] + NICE_WORDS
	for place: Dictionary in PLACES.values():
		result.append_array(place["says"] + place["also"])
	for food: String in FOODS:
		result.append_array([_order_for_cook(food), "Ich nehme %s." % FOODS[food]["german"], "und bringe %s" % FOODS[food]["german"]])
	return result


# If you're already there, you don't walk, but it still counts as getting there.
func _go_to(place: String) -> String:
	if place != _at:
		_at = place
		_play_one_of(footstep_sounds, $FootstepSound)
	if place == "kitchen":
		_come_to_kitchen()
	else:
		_come_to_table(_customers.get(place, {}))
	return ""


func _come_to_kitchen() -> void:
	_story = PLACES["kitchen"]["line"]
	if not _in_hand.is_empty():
		_story = "You put the %s back." % _in_hand["food"]
		_dishes.append(_in_hand)
		_in_hand = {}


func _come_to_table(customer: Dictionary) -> void:
	match customer.get("state", ""):
		"":
			_story = PLACES[_at]["line"] + " Nobody is sitting here."
		"new":
			_take_order(customer)
		"waiting":
			if _in_hand.is_empty():
				_story = "You come with empty hands. The customer is still waiting."
			elif _in_hand["food"] == customer["order"]:
				_serve(customer)
			else:
				_bring_wrong_food(customer)
		"eating":
			_story = "The customer is still eating."


func _take_order(customer: Dictionary) -> void:
	customer["state"] = "waiting"
	_has_just_ordered = _at
	_hear(ORDERS.pick_random() % FOODS[customer["order"]]["german"])
	_story = "The customer wants the %s." % customer["order"]


func _serve(customer: Dictionary) -> void:
	var food: String = _in_hand["food"]
	_served += 1
	if _in_hand["standing"] >= GETS_OLD:
		_story = "The customer takes the %s, but it's %s. There's no tip." % [food, FOODS[food]["old"]]
	elif not customer["has_tip"]:
		_story = "The customer takes the %s. There's no tip." % food
	else:
		_tips += 1
		_story = "The customer takes the %s and gives you a tip." % food
	_hear(THANKS.pick_random())
	_play_one_of(right_sounds, $Sound)
	_let_eat(customer)


func _let_eat(customer: Dictionary) -> void:
	customer["state"] = "eating"
	customer["food"] = _in_hand["food"]
	customer["seconds"] = EATING
	_in_hand = {}
	_is_done(customer)


# They don't need you anymore. If it was the last one who came, or if someone is already waiting for room, the next
# one comes soon.
func _is_done(customer: Dictionary) -> void:
	if is_same(customer, _newest) or _until_customer <= 0:
		_until_customer = NEXT_CUSTOMER


# They send it back, and you still have it. Or they eat it, and then you pay for it, and whoever ordered it walks out.
func _bring_wrong_food(customer: Dictionary) -> void:
	var food: String = _in_hand["food"]
	customer["has_tip"] = false
	_play_one_of(wrong_sounds, $Sound)
	if randf() >= EATS_ANYTHING:
		_hear(NOT_MINE)
		_story = "The customer didn't order the %s, and now they're annoyed. You've lost your tip." % food
		return
	_hear(LOOKS_GOOD)
	_let_eat(customer)
	_wasted += 1
	_story = "The customer didn't order the %s, but eats it. It comes out of your paycheck." % food
	for place: String in _customers.keys():
		if _customers[place]["state"] == "waiting" and _customers[place]["order"] == food:
			_is_done(_customers[place])
			_customers.erase(place)
			_story += " Whoever ordered it, at %s, gets mad and walks out." % PLACES[place]["name"]
			return


# Away from the kitchen there's nothing to take, but you still do the rest of the sentence.
func _take(food: String) -> String:
	if _in_hand.get("food") == food:
		return ""
	if not _in_hand.is_empty():
		return "You already have the %s in your hands." % _in_hand["food"]
	if _at != "kitchen":
		_story = "The food is in the kitchen, and you aren't."
		return ""
	var fitting: Array = _dishes.filter(func(dish: Dictionary) -> bool: return dish["food"] == food)
	var ready: Array = fitting.filter(_is_ready)
	if ready.is_empty():
		return "There's no %s here." % food if fitting.is_empty() else "The %s isn't ready yet." % food
	_in_hand = ready[0]
	_dishes.erase(_in_hand)
	_story = "You take the %s." % food
	return ""


# The cook makes whatever you say, also if nobody has ordered it.
func _tell_cook(food: String) -> String:
	if _at != "kitchen":
		return "The cook can't hear you from here."
	_dishes.append({ "food": food, "cooking": float(FOODS[food]["seconds"]), "standing": 0.0 })
	_story = "The cook starts on the %s." % food
	return ""


# It doesn't cost you anything if they've only ordered with the same sentence.
func _ask_again() -> String:
	var customer: Dictionary = _customers.get(_at, {})
	if customer.is_empty():
		return "There's nobody here to ask."
	if customer["state"] == "eating":
		return "The customer already has their food."
	if customer["state"] == "new":   # you were already here when they sat down
		_take_order(customer)
	elif _has_just_ordered != _at:
		customer["has_tip"] = false
		_hear(ORDERS.pick_random() % FOODS[customer["order"]]["german"])
		_story = "The customer sighs. They want the %s. You've lost your tip." % customer["order"]
	return ""


# Without anybody there, it's as if you hadn't said it.
func _be_nice() -> String:
	var customer: Dictionary = _customers.get(_at, {})
	if customer.get("state") == "new":
		_take_order(customer)
	elif not customer.is_empty() and _has_just_ordered != _at:
		_hear(GLAD.pick_random())
		_story = "The customer smiles."
	return ""


func _hear(sentence: String) -> void:
	_heard = { "says": sentence, "who": _at }


func _is_ready(dish: Dictionary) -> bool:
	return dish["cooking"] <= 0


# Every food that's ready, once.
func _ready_food() -> Array:
	return FOODS.keys().filter(func(food: String) -> bool:
		return _dishes.any(func(dish: Dictionary) -> bool: return dish["food"] == food and _is_ready(dish)))


# What happens by itself

func pass_time(seconds: float) -> void:
	_since_step += seconds
	while _goes_to_next_step():
		pass
	if not _is_serving():
		_close()
		shift_over.emit()
		return
	var news: PackedStringArray = []
	for dish: Dictionary in _dishes.duplicate():
		news.append_array(_wait_with(dish, seconds))
	if not _in_hand.is_empty():
		news.append_array(_wait_with(_in_hand, seconds))
	for place: String in _customers.keys():
		if _customers[place]["state"] == "eating":
			_customers[place]["seconds"] -= seconds
			if _customers[place]["seconds"] <= 0:
				news.append(_let_go(place))
	_until_customer -= seconds
	if _until_customer <= 0 and _has_room():
		news.append(_seat_customer())
	if _is_ordering():
		_still_ordering -= seconds
		if _still_ordering <= 0:
			_heard = {}
			_draw_now()
	if not news.is_empty():
		_draw_now()
		director.news(" ".join(news))


# Whoever is still there leaves, and nobody pays for what's still in the kitchen.
func _close() -> void:
	_customers = {}
	_dishes = []
	_in_hand = {}
	_heard = {}
	_draw_now()


func pay_out() -> Dictionary:
	var rows: Array = [{ "name": "Tables served", "count": _served, "earned": _served * Run.WAGES["waiter"] }]
	if _tips > 0:
		rows.append({ "name": "Tips", "count": _tips, "earned": _tips * Run.TIP })
	if _wasted > 0:
		rows.append({ "name": "Wasted food", "count": _wasted, "earned": -_wasted * Run.WASTED_FOOD })
	var earned: int = 0
	for row: Dictionary in rows:
		earned += row["earned"]
	Run.pay_waiter(earned)
	return { "rows": rows, "earned": earned }


func _is_ordering() -> bool:
	return _heard.get("who") == "you"


# It's cooking, or it's ready and gets old. Returns what you read about it, if there's anything.
func _wait_with(dish: Dictionary, seconds: float) -> PackedStringArray:
	var food: String = dish["food"]
	if not _is_ready(dish):
		dish["cooking"] -= seconds
		if not _is_ready(dish):
			return []
		$BellSound.play()
		return ["A bell rings. The %s is ready." % food]
	var before: float = dish["standing"]
	dish["standing"] += seconds
	if dish["standing"] >= THROWN_OUT:
		_wasted += 1
		if is_same(dish, _in_hand):
			_in_hand = {}
			return ["You have to throw the %s out. It comes out of your paycheck." % food]
		_dishes.erase(dish)
		return ["The cook throws the %s out. It comes out of your paycheck." % food]
	if before < GETS_OLD and dish["standing"] >= GETS_OLD:
		return ["The %s is %s now." % [food, FOODS[food]["old"]]]
	return []


func _level() -> Dictionary:
	return LEVELS[clampi(Run.life["shifts"], 1, LEVELS.size()) - 1]


func _has_room() -> bool:
	var need_you: Array = _customers.values().filter(func(customer: Dictionary) -> bool: return customer["state"] != "eating")
	return need_you.size() < _level()["most"] and not _free_tables().is_empty()


func _free_tables() -> Array:
	return PLACES.keys().filter(func(place: String) -> bool:
		return PLACES[place].has("table") and not _customers.has(place))


func _seat_customer() -> String:
	var place: String = _free_tables().pick_random()
	_customers[place] = { "person": Person.roll(), "order": _level()["orders"].pick_random(), "state": "new", "has_tip": true, "food": "", "seconds": 0.0 }
	_newest = _customers[place]
	_until_customer = _level()["seconds"]
	return "A customer sits down at %s." % PLACES[place]["name"]


func _let_go(place: String) -> String:
	_customers.erase(place)
	if _until_customer <= 0:
		_until_customer = NEXT_CUSTOMER
	if _heard.get("who") == place:
		_heard = {}
	return "The customer leaves."


# What you read and see

# What you've read and heard before this sentence is over now.
func _forget_last_sentence() -> void:
	_story = ""
	_has_just_ordered = ""
	_heard = {}


func understand(sentence: String, changes: Array) -> Array:
	_sentence = sentence
	return super(sentence, changes)


# If the whole sentence is for the cook, you say it out loud.
func apply(changes: Array) -> Dictionary:
	_forget_last_sentence()
	var result: Dictionary = super(changes)
	if not result["refused"].is_empty():
		_story = result["refused"]
	elif not changes.is_empty() and changes.all(func(change: Dictionary) -> bool: return change["node"] == "cook"):
		_heard = { "says": _sentence, "who": "you" }
		_still_ordering = ORDERING
		_draw_now()
	return result


func apply_mistake() -> Dictionary:
	_forget_last_sentence()
	return super()


# Only "Links" is enough if you don't know any German, and nobody corrects you. If you know some, it isn't, and you
# read what's missing. What the LLM thinks of it doesn't matter. It can also take something short for a mistake, like
# "Tisch links", so everything that's in our own lists is always right.
func judge(sentence: String, check: Dictionary) -> Dictionary:
	if Rules.says(sentence, expected()):
		check["correction"] = ""
		check["why"] = ""
	var tables: Array = check["set_node"].map(func(change: Dictionary) -> String:
		return change["to"].trim_prefix("goes_to_")).filter(func(place: String) -> bool: return PLACES.has(place))
	if _is_too_short(sentence) and not tables.is_empty():
		check["correction"] = " und ".join(tables.map(func(place: String) -> String: return PLACES[place]["also"][0])) if Run.knows_german() else ""
		check["why"] = WHY_TOO_SHORT if Run.knows_german() else ""
	return check


func _is_too_short(sentence: String) -> bool:
	return Array(Rules._letters(sentence).split(" ")).all(func(word: String) -> bool: return word in ONLY_WHERE)


func line(_result: Dictionary, _had_mistake: bool) -> String:
	return "You stay where you are." if _story.is_empty() else _story


# Or you could read who ordered what, on a wide screen.
func keeps_text() -> bool:
	return false


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	lines.append("The player is at work in a restaurant. All the tables are in one row. The menu hangs on the wall behind the first one, and the last one is next to the kitchen.")
	lines.append(PLACES[_at]["line"].replace("You're", "The player is"))
	if not _in_hand.is_empty():
		lines.append("The player is holding the %s." % _in_hand["food"])
	if not _ready_food().is_empty():
		lines.append("Ready in the kitchen: %s." % ", ".join(_ready_food()))
	return lines


func where_you_are() -> Rect2:
	return _part_of(HEIMATLOS, FEET, _heimatlos_at())


func heard() -> Dictionary:
	if _heard.is_empty():
		return {}
	return { "says": _heard["says"], "at": where_you_are() if _is_ordering() else _part_of(CUSTOMER, HANDS, PLACES[_heard["who"]]["table"] + TO_CUSTOMER) }


# Where the feet are.
func _heimatlos_at() -> Vector2:
	return PLACES[_at]["table"] + TO_HEIMATLOS if PLACES[_at].has("table") else IN_KITCHEN


# How many of the screen's pixels one pixel of the drawing covers.
func _pixel() -> float:
	return scale.x * get_window().content_scale_factor


# PEOPLE, but a bit more or less, so that their pixels also cover a whole number on the screen. Otherwise some of
# them would be bigger than others.
func _people_scale() -> float:
	return roundf(_pixel() * PEOPLE) / _pixel()


# Puts a person so that this point of their picture, like their feet, is where it should be.
func _place(someone: Node2D, point: Vector2, at: Vector2) -> void:
	someone.scale = Vector2.ONE * _people_scale()
	someone.position = ((at - point * _people_scale()) * _pixel()).round() / _pixel()


# The same for a part of their picture, like their head and their body.
func _part_of(part: Rect2, point: Vector2, at: Vector2) -> Rect2:
	return Rect2(at + (part.position - point) * _people_scale(), part.size * _people_scale())


func _pose() -> Pose:
	if not _in_hand.is_empty():
		return Pose.WITH_PLATE
	if _at != "kitchen":
		return Pose.AT_TABLE
	return Pose.TO_KITCHEN if _is_ordering() else Pose.TO_YOU


func draw() -> void:
	$Heimatlos.frame_coords = Vector2i(_eyes_column(), _pose())
	_place($Heimatlos, FEET, _heimatlos_at())
	_clear($InHand)
	if not _in_hand.is_empty():
		_put_plate($InHand, _in_hand["food"], _heimatlos_at() + (PLATE - FEET) * _people_scale())

	_clear($Counter)
	_clear($Customers)
	_clear($Plates)
	for place: String in _customers:
		var customer: Dictionary = _customers[place]
		var person: Person = Person.new()
		_place(person, HANDS, PLACES[place]["table"] + TO_CUSTOMER)
		$Customers.add_child(person)
		person.show_at_table(customer["person"])
		if customer["state"] == "eating":
			_put_plate($Plates, customer["food"], PLACES[place]["table"] + TO_PLATE)
	var ready: Array = _dishes.filter(_is_ready)
	for i: int in mini(ready.size(), READY_AT.size()):
		_put_plate($Counter, ready[i]["food"], READY_AT[i])


# "at" is the middle of it, at the bottom.
func _put_plate(parent: Node2D, food: String, at: Vector2) -> void:
	_stand(parent, plate, at)
	_stand(parent, load("res://heimatlos/images/%s.png" % FOODS[food]["picture"]), at - Vector2(0, plate.get_height()))
