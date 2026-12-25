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
		"„Kassierer (m/w/d) gesucht. 10 bis 14 Uhr, 2 € pro Kunde. Auch ohne Erfahrung.“",
		"You could apply for this one.",
	],
]
# Where you stand. In the evening the cat is at the window.
const BY_DAY: Vector2 = Vector2(30, 28)
const BY_NIGHT: Vector2 = Vector2(46, 29)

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


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = [
		_deed("fridge", "open", "the player opens the fridge", _set_fridge.bind(true)),
		_deed("fridge", "closed", "the player closes the fridge", _set_fridge.bind(false)),
	]
	for item: String in Run.FOOD:
		result.append(_deed(item, "eaten", "the player eats the %s (%s)" % [item, NOUNS[item]["noun"]], _eat.bind(item)))
		result.append(_deed(item, "given_to_cat", "the player gives the %s to the cat" % item, _feed_cat.bind(item)))
	result.append_array([
		_deed("sausage", "cooked", "the player cooks, fries or heats the sausage", _cook),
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


# Returns "" when you can take it out of the fridge.
func _why_not_take(item: String) -> String:
	if not Run.has(item):
		return "There's no %s in the house." % item
	return "" if Run.life["fridge_open"] else "The fridge is closed."


func _eat(item: String) -> String:
	if item == "sausage" and Run.life["pan"] == 0:
		return "The sausage is raw. It has to be cooked first." if Run.has(item) else _why_not_take(item)
	if item != "sausage" and not _why_not_take(item).is_empty():
		return _why_not_take(item)
	Run.eat(item)
	_tell("The player eats the %s and is %s now." % [item, _how_hungry()])
	return ""


func _cook() -> String:
	if Run.life["pan"] > 0 and not Run.has("sausage"):
		return "The sausage is already cooked. It's in the pan."
	for why_not: String in [_why_not_take("sausage"), Run.why_not_spend("cook")]:
		if not why_not.is_empty():
			return why_not
	Run.cook()
	_doing = "cooking"
	_tell("The player cooks the sausage. It's in the pan now, ready to eat.")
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
	if item != "tuna":
		return "The cat sniffs at the %s and doesn't want it." % item
	Run.feed_cat()
	_doing = "with the cat"
	_tell("The cat eats the player's tuna and purrs. The player feels better.")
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
	var things: PackedStringArray = []
	for item: String in Run.life["fridge"]:
		things.append(_amount(item, Run.life["fridge"][item]))
	return "In the fridge: %s." % ", ".join(things)


func _amount(item: String, amount: int) -> String:
	if item == "tuna":
		return "a can of tuna" if amount == 1 else "%d cans of tuna" % amount
	if amount == 1:
		return "an apple" if item == "apple" else "a " + item
	return "%d %ss" % [amount, item]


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
	if Run.life["pan"] > 0:
		lines.append("There's a cooked sausage in the pan on the stove.")
	lines.append("The cat is sitting at the window." if _cat_is_here() else "The cat isn't here. It only comes in the evening.")
	lines.append("There's a book on top of the fridge, and nothing else in the house. The player has a phone.")
	return lines


func _cat_is_here() -> bool:
	return Run.life["block"] == Run.EVENING


func tags() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: String in Run.life["fridge"]:
		if Run.life["fridge_open"] and Run.life["fridge"][item] > 1:
			var sprite: Sprite2D = get_node(item)
			var corner: Vector2 = sprite.position + sprite.texture.get_size()
			result.append({ "text": "×%d" % Run.life["fridge"][item], "at": corner - Vector2(1, 2) })
	return result


func draw() -> void:
	var evening: bool = _cat_is_here()
	var is_open: bool = Run.life["fridge_open"]
	$Room.texture = room_by_night if evening else room_by_day
	$Fridge.texture = fridge_open if is_open else fridge_closed
	$Fridge.position.x = 0 if is_open else 2
	for item: String in Run.FOOD:
		get_node(item).visible = is_open and Run.has(item)
	$Pan.visible = Run.life["pan"] > 0
	$Cat.visible = evening
	$Heimatlos.position = BY_NIGHT if evening else BY_DAY
	$Heimatlos.texture = back if _doing in ["cooking", "with the cat"] else front
	$OpenBook.visible = _doing == "reading"
	$OpenBook.position = $Heimatlos.position + Vector2(1, 22)
	$Book.visible = not $OpenBook.visible


func apply(changes: Array) -> Dictionary:
	_doing = ""
	return super(changes)
