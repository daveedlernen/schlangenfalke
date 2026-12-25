extends LifeScene
# Your house: the fridge, the stove, the window with the cat, the book and your phone.

# The ads on your phone, one after the other, and what you think of each.
const ADS: Array[Array] = [
	[
		"„Lagerhelfer (m/w/d) gesucht. Nur nachts, von 22 bis 6 Uhr. Führerschein nötig.“",
		"You don't have a driver's license.",
	],
	[
		"„Küchenhilfe (m/w/d) gesucht. Montag bis Samstag, 10 bis 14 Uhr. Drei Jahre Erfahrung nötig.“",
		"You've never worked in a kitchen.",
	],
	[
		"„Kassierer (m/w/d) gesucht. 10 bis 14 Uhr, 2 $ pro Kunde. Auch ohne Erfahrung.“",
		"You could apply for this one.",
	],
]
# Where you stand. In the evening the cat is at the window.
const BY_DAY: Vector2 = Vector2(30, 28)
const BY_NIGHT: Vector2 = Vector2(46, 29)
# Where things stand in the fridge and in the pan: the middle of each one, at its bottom.
const IN_FRIDGE: Array[Vector2] = [Vector2(14.5, 64), Vector2(14.5, 48), Vector2(14.5, 32)]
const IN_PAN: Vector2 = Vector2(69.5, 41)

@export var room_by_day: Texture2D
@export var room_by_night: Texture2D
@export var fridge_open: Texture2D
@export var fridge_closed: Texture2D
@export var front: Texture2D
@export var back: Texture2D

# What you're doing in the picture: "", "cooking", "reading" or "with the cat".
var _doing: String = ""
# The text about your phone. It has German in it that has to stay the way it is.
var _phone_text: String = ""
var _time_moved_on: bool = false


func _init() -> void:
	super()
	hints = "Numbers count: for \"I cook two eggs\", list the same choice, \"cooked\", twice. Cooking something doesn't mean eating it."


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = [
		_deed("fridge", "open", "the player opens the fridge", _set_fridge.bind(true)),
		_deed("fridge", "closed", "the player closes the fridge", _set_fridge.bind(false)),
	]
	for item: String in _food_here():
		result.append(_deed(item, "eaten", "the player eats or drinks the %s" % _in_both(item), _eat.bind(item)))
		result.append(_deed(item, "given_to_cat", "the player gives the %s to the cat" % Food.english(item), _feed_cat.bind(item)))
		if Food.is_raw(item):
			result.append(_deed(item, "cooked", "the player cooks, fries or heats the %s" % Food.english(item), _cook.bind(item)))
	for to: String in ["eaten", "cooked", "given_to_cat"]:
		result.append(_deed(OTHER_FOOD, to, "the same with any food that isn't in this list", _miss))
	result.append_array([
		_deed("cat", "has_company", "the player pets the cat, plays with it, lets it in or talks to it", _be_with_cat),
		_deed("book", "read", "the player reads the book", _read_book),
		_deed("job_ad", "read", "the player reads a job ad or looks for a new job on the phone", _read_ad),
		_deed("application", "sent", "the player applies for the job or writes the application", _apply_for_job),
		_deed("player", "waits", "the player lets time pass, like \"Ich warte\" or \"Ich mache eine Pause\"", _wait),
	])
	result.append_array(_going_to(["work", "cafeteria", "store", "interview", "bed"]))
	return result


func _set_fridge(open: bool) -> String:
	if Run.life["fridge_open"] == open:
		return "The fridge is already %s." % ("open" if open else "closed")
	Run.life["fridge_open"] = open
	_tell("The player %s the fridge." % ("opens" if open else "closes"))
	return ""


# What's in the fridge or in the pan.
func _food_here() -> Array:
	var result: Array = Run.life["fridge"].keys()
	for item: String in Run.life["pan"]:
		if not item in result:
			result.append(item)
	return result


func _miss() -> String:
	return "There's nothing like that in the house."


# Returns "" when you can take it out of the fridge.
func _why_not_take(item: String) -> String:
	if not Run.has(item):
		return "You don't have %s in the house." % Food.amount(item, 1)
	return "" if Run.life["fridge_open"] else "The fridge is closed."


func _eat(item: String) -> String:
	if Food.is_raw(item) and not Run.life["pan"].has(item):
		return "You have to cook the %s first." % Food.english(item) if Run.has(item) else _why_not_take(item)
	if not Food.is_raw(item) and not _why_not_take(item).is_empty():
		return _why_not_take(item)
	Run.eat(item)
	_tell("The player has the %s and is %s now." % [Food.english(item), _how_hungry()])
	return ""


func _cook(item: String) -> String:
	if Run.life["pan"].has(item) and not Run.has(item):
		return "You've already cooked the %s. Look in the pan." % Food.english(item)
	for why_not: String in [_why_not_take(item), Run.why_not_spend("cook")]:
		if not why_not.is_empty():
			return why_not
	Run.cook(item)
	_doing = "cooking"
	_tell("The player cooks the %s. The food is in the pan now, ready to eat." % Food.english(item))
	return ""


func _why_not_cat() -> String:
	if not _cat_is_here():
		return "The cat isn't here. It only comes in the evening."
	if Run.life["today"]["cat"]:
		return "The cat has had enough for today. It wants to sleep."
	return Run.why_not_spend("cat")


func _be_with_cat() -> String:
	var why_not: String = _why_not_cat()
	if why_not.is_empty():
		Run.be_with_cat()
		_doing = "with the cat"
		_tell("The player spends time with the cat at the window. The cat likes it, and the player feels better.")
	return why_not


func _feed_cat(item: String) -> String:
	for why_not: String in [_why_not_take(item), _why_not_cat()]:
		if not why_not.is_empty():
			return why_not
	if not item in Food.CAT_LIKES:
		return "The cat sniffs at the %s and turns away." % Food.english(item)
	Run.feed_cat(item)
	_doing = "with the cat"
	_tell("The cat gets the player's %s and purrs. The player feels better." % Food.english(item))
	return ""


func _read_book() -> String:
	if Run.life["today"]["book"]:
		return "That's enough reading for today."
	var why_not: String = Run.why_not_spend("book")
	if why_not.is_empty():
		Run.read_book()
		_doing = "reading"
		_tell("The player reads the book for a while and feels better.")
	return why_not


func _read_ad() -> String:
	if Run.life["job"] == "cashier":
		return "There's no ad for anything better than the job as a cashier."
	if Run.life["applied"]:
		return "The player has already applied. The interview is at 14:00."
	if Run.life["ads"] >= Run.ADS:
		return "There are no new ads. The player can apply for the job as a cashier."
	var why_not: String = Run.why_not_spend("ad")
	if why_not.is_empty():
		_phone_text = "\n".join(ADS[Run.life["ads"]])
		Run.read_ad()
		_tell("The player reads a job ad.")
	return why_not


func _apply_for_job() -> String:
	if Run.life["job"] == "cashier":
		return "The player already has the job as a cashier."
	if Run.life["applied"]:
		return "The player has already applied. The interview is at 14:00."
	if Run.life["ads"] < Run.ADS:
		return "The player hasn't found an ad for a fitting job yet. There are more ads on the phone."
	var why_not: String = Run.why_not_spend("apply")
	if why_not.is_empty():
		Run.apply_for_job()
		_phone_text = "You send your application, and the answer comes right away. Your interview is %s at 14:00." % (
			"today" if Run.life["block"] < Run.AFTERNOON else "tomorrow")
		_tell("The player applies for the job as a cashier.")
	return why_not


func _wait() -> String:
	if Run.life["block"] == Run.EVENING:
		return "It's already evening. There's nothing left to wait for, only the bed."
	Run.next_block()
	_time_moved_on = true
	_is_free = true
	_tell("The player waits. It's %s now." % Run.clock())
	return ""


func finish_turn() -> void:
	var block: int = Run.life["block"]
	super()
	if Run.life["block"] != block:
		_time_moved_on = true


func line(_result: Dictionary, _had_mistake: bool) -> String:
	var text: String = _phone_text
	_phone_text = ""
	return text


func opening() -> String:
	_time_moved_on = false
	match Run.life["block"]:
		0:
			if Run.life["used"] > 0:
				return "It's %s. %s" % [Run.clock(), _whats_in_fridge()]
			if Run.life["day"] == 1:
				return "The house is empty, and you're hungry. There's one apple in the fridge."
			return "It's a new day. %s" % _whats_in_fridge()
		Run.EVENING:
			return "You're home, and it's getting dark. %s" % _where_is_cat()
	return "You're home. It's %s." % Run.clock()


func what_is_next() -> String:
	if not _time_moved_on:
		return ""
	_time_moved_on = false
	match Run.life["block"]:
		Run.MIDDAY:
			return "It's 10:00. Your shift is starting."
		Run.EVENING:
			return "It's 18:00 and getting dark. %s" % _where_is_cat()
	return "It's %s." % Run.clock()


func _where_is_cat() -> String:
	return "A cat is sitting at the window." if Run.life["day"] == 1 else "The cat is at the window again."


func _whats_in_fridge() -> String:
	if Run.life["fridge"].is_empty():
		return "The fridge is empty."
	return "In the fridge: %s." % _list(Run.life["fridge"])


func _list(food: Dictionary) -> String:
	var things: PackedStringArray = []
	for item: String in food:
		things.append(Food.amount(item, food[item]))
	return ", ".join(things)


func note() -> PackedStringArray:
	var life: Dictionary = Run.life
	var jobs: Dictionary = { "greeter": "Greeter", "guard": "Security guard", "cashier": "Cashier" }
	if life["applied"] and life["block"] < Run.AFTERNOON:
		return ["Interview at 14:00", "Cashier at the supermarket"]
	if life["block"] == 0:
		return ["Work starts at 10:00", "%s at the supermarket" % jobs[life["job"]]]
	if life["block"] == Run.EVENING and life["job"] != "cashier" and not life["applied"]:
		if life["ads"] < Run.ADS:
			return ["New job ad", "Reading it takes 1 energy"]
		return ["You can apply now", "Cashier at the supermarket"]
	return []


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	lines.append("The player is at home.")
	lines.append("The fridge is %s. %s" % ["open" if Run.life["fridge_open"] else "closed", _whats_in_fridge()])
	if not Run.life["pan"].is_empty():
		lines.append("Cooked and ready to eat in the pan on the stove: %s." % _list(Run.life["pan"]))
	lines.append("The cat is sitting at the window." if _cat_is_here() else "The cat isn't here. It only comes in the evening.")
	lines.append("There's a book on top of the fridge, and nothing else in the house. The player has a phone.")
	return lines


func _cat_is_here() -> bool:
	return Run.life["block"] == Run.EVENING


func tags() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not Run.life["fridge_open"]:
		return result
	var items: Array = Run.life["fridge"].keys()
	for i: int in mini(items.size(), IN_FRIDGE.size()):
		if Run.life["fridge"][items[i]] > 1:
			result.append({ "text": "×%d" % Run.life["fridge"][items[i]], "at": IN_FRIDGE[i] + Vector2(6, -2) })
	# The fridge only shows three kinds of food.
	if items.size() > IN_FRIDGE.size():
		result.append({ "text": "+%d more" % (items.size() - IN_FRIDGE.size()), "at": Vector2(14.5, 67) })
	return result


func draw() -> void:
	var evening: bool = _cat_is_here()
	var is_open: bool = Run.life["fridge_open"]
	$Room.texture = room_by_night if evening else room_by_day
	$Fridge.texture = fridge_open if is_open else fridge_closed
	$Fridge.position.x = 0 if is_open else 2
	_clear($InFridge)
	var items: Array = Run.life["fridge"].keys() if is_open else []
	for i: int in mini(items.size(), IN_FRIDGE.size()):
		_stand($InFridge, Food.picture(items[i]), IN_FRIDGE[i])
	_draw_pan()
	$Cat.visible = evening
	$Heimatlos.position = BY_NIGHT if evening else BY_DAY
	$Heimatlos.texture = back if _doing in ["cooking", "with the cat"] else front
	$OpenBook.visible = _doing == "reading"
	$OpenBook.position = $Heimatlos.position + Vector2(1, 22)
	$Book.visible = not $OpenBook.visible


# The last thing you cooked is on top.
func _draw_pan() -> void:
	$Pan.visible = not Run.life["pan"].is_empty()
	_clear($Pan/Food)
	if $Pan.visible:
		var item: String = Run.life["pan"].keys()[-1]
		var picture: Texture2D = Food.picture(Food.COOKED.get(item, item))
		_stand($Pan/Food, picture, IN_PAN - $Pan.position)
		$Pan/Steam.position.y = IN_PAN.y - $Pan.position.y - picture.get_height() - 8


func apply(changes: Array) -> Dictionary:
	_doing = ""
	return super(changes)
