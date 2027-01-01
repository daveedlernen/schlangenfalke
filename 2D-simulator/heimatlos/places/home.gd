extends LifeScene
# Your house: the living room with the armchair, the book and the window with the cat, the kitchen
# with the fridge and the stove, the foyer with the front door, and your phone. The phone is only for
# the job ads, so it's off together with the cashier, see has_cashier in run.gd.
#
# You only see the room you're in. You stay where you did the last thing, and in the evening
# you sit down in the living room. The arrows take you from room to room.
#
# In the foyer hangs what you can tap to go somewhere: the vest for work, and from the second day on
# the bag for the store. Everything else there is only background.
#
# On your very first morning there's a tutorial. You read about the apple, you eat it, you read why
# you need money, and then you go to the foyer and tap the vest there.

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
# What you boil. Everything else that's raw goes in the pan.
const BOILED: Array[String] = ["noodles", "rice"]
# What a phone shows of the kitchen, for where you are, and of the other rooms.
const KITCHEN_ON_PHONE: Dictionary = { "fridge": Rect2(0, -5, 65, 69), "stove": Rect2(31, -5, 65, 69) }
const LIVING_ROOM_ON_PHONE: Rect2 = Rect2(8, -5, 65, 69)
const FOYER_ON_PHONE: Rect2 = Rect2(2.5, -5, 65, 69)
# The foyer is further to the left than the other rooms, so a wide screen shows another part of it.
const FOYER_WIDE: Rect2 = Rect2(-15, 1, 100, 62)
# The rooms from left to right.
const LIVING_ROOM: int = 0
const KITCHEN: int = 1
const FOYER: int = 2
# How far around something you can still tap it, in pixels of the drawing.
const TAP_MARGIN: float = 2
# What Settings.tips has for the tutorial.
const TIP: String = "kitchen"
# How many seconds you have for the first Next, until a tip tells you to hit it.
const PATIENCE: float = 10
# What you think on your way out, on that first morning.
const PARTING_THOUGHT: String = "You hope people smile back."
# What you say when you tap the vest, before that.
const VEST_PHRASE: String = "Ich hoffe, die Leute lächeln zurück."
# The two shelves in the fridge: the left end of each one, where the food has its feet.
const SHELVES: Array[Vector2] = [Vector2(11, 30), Vector2(11, 47)]
const SHELF_WIDTH: int = 25
# Where the food in the pan is: its middle, at the bottom.
const IN_PAN: Vector2 = Vector2(86.5, 28)

@export var kitchen_by_day: Texture2D
@export var kitchen_by_night: Texture2D
@export var living_room_by_day: Texture2D
@export var living_room_by_night: Texture2D
@export var foyer_by_day: Texture2D
@export var foyer_by_night: Texture2D
@export var fridge_open: Texture2D
@export var fridge_closed: Texture2D
# What you hear on your way to the foyer, the same as when someone comes up to the greeter.
@export var footstep_sounds: Array[AudioStream]

# Where you are: at the "fridge" or the "stove" in the kitchen, in the "armchair", or in the "foyer".
var _at: String = "fridge"
# What you're doing in the picture: "", "cooking", "reading" or "with the cat".
var _doing: String = ""
# A text that's ready, so the LLM doesn't write one: the ones about your phone, with German in them
# that has to stay the way it is, and the ones in the tutorial.
var _ready_text: String = ""
# Where you are in the tutorial, or "" without one:
#   "hungry"    you read about the apple, and hit Next
#   "eat"       you say that you eat it, and nothing else works. Without any German you have to look up
#               how to say that first
#   "eaten"     you've just said it
#   "full"      you read that you've eaten it, and then what your health is for, and hit Next
#   "costs"     you read that food costs money, and hit Next
#   "stipend"   you read what the government gives you, now you see your money, and you hit Next
#   "wage"      you read that you have to work, and hit Next
#   "leave"     you have to tap the arrow to the foyer
#   "door"      you read what goes through your head there, and hit Next
#   "outside"   the same
#   "greeter"   the same
#   "vest"      you have to tap the vest
#   "speaking"  you've tapped it and say your phrase, and hit Next
var _lesson: String = ""
var _time_moved_on: bool = false
# How many seconds you've been on the first screen of the tutorial.
var _waited: float = 0


func _init() -> void:
	super()
	walls = "home"
	hints = "Numbers count: for \"I cook two eggs\", list the same choice, \"cooked\", twice. Cooking something doesn't mean eating it."


func _ready() -> void:
	if _cat_is_here():
		_at = "armchair"
	else:
		_at = _place_in_kitchen()
	if Run.life["day"] == 1 and Run.life["block"] == 0 and Run.needs_tip(TIP):
		# Without the apple, you came back after you ate it.
		_lesson = "hungry" if Run.has("apple") else "leave"
	super()


func _process(delta: float) -> void:
	if _lesson == "hungry":
		_waited += delta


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
	])
	if not Run.has_schedule:
		result.append(_deed("player", "waits", "the player lets time pass, like \"Ich warte\" or \"Ich mache eine Pause\"", _wait))
	if Run.has_cashier:
		result.append_array([
			_deed("job_ad", "read", "the player reads a job ad or looks for a new job on the phone", _read_ad),
			_deed("application", "sent", "the player applies for the job or writes the application", _apply_for_job),
		])
	result.append_array(_going_to(["work", "cafeteria", "store", "interview", "bed"]))
	return result


func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not Run.life["fridge_open"]:
		result.append(_phrase("Open the fridge", ["Ich öffne den Kühlschrank.", "Ich mache den Kühlschrank auf."]))
	for item: String in _food_here():
		var food: String = Food.accusative(item)
		if _why_not_eat(item).is_empty():
			if item in Food.DRINKS:
				result.append(_phrase("Drink the %s" % Food.english(item), ["Ich trinke %s." % food, "Ich möchte %s trinken." % food]))
			else:
				var says: Array = ["Ich esse %s." % food]
				if item != "apple" or Run.knows_german():   # without any German, the first phrase has only one way
					says.append("Ich möchte %s essen." % food)
				result.append(_phrase("Eat the %s" % Food.english(item), says))
		if Food.is_raw(item) and _why_not_cook(item).is_empty():
			var ways: Array = ["Ich koche %s."] if item in BOILED else ["Ich brate %s.", "Ich koche %s."]
			result.append(_phrase("Cook the %s" % Food.english(item), ways.map(func(way: String) -> String: return way % food), _costs("cook")))
	if not _lesson.is_empty():   # nothing else works yet
		return result
	if _why_not_cat().is_empty():
		result.append(_phrase("Spend time with the cat", ["Ich streichle die Katze.", "Ich spiele mit der Katze."], _costs("cat")))
		for item: String in _food_here():
			if item in Food.CAT_LIKES and _why_not_take(item).is_empty():
				result.append(_phrase("Give the cat the %s" % Food.english(item), ["Ich gebe der Katze %s." % Food.accusative(item)], _costs("cat")))
	if Run.lists_all_phrases and _why_not_read_book().is_empty():
		result.append(_phrase("Read the book", ["Ich lese das Buch.", "Ich möchte das Buch lesen."], _costs("book")))
	# The phone waits until work is over.
	if Run.has_cashier and Run.life["block"] >= Run.AFTERNOON:
		if _why_not_read_ad().is_empty():
			result.append(_phrase("Read a job ad", ["Ich lese die Anzeige.", "Ich suche eine neue Arbeit."], _costs("ad")))
		if _why_not_apply().is_empty():
			result.append(_phrase("Apply for the job", ["Ich bewerbe mich.", "Ich bewerbe mich um die Stelle."], "Cashier, " + _costs("apply")))
	if Run.lists_all_phrases:
		result.append_array(_phrases_for_going_to(["work"]))
	result.append_array(_phrases_for_going_to(["cafeteria", "store", "interview", "bed"]))
	if Run.life["block"] < Run.EVENING and not Run.has_schedule:
		result.append(_phrase("Wait", ["Ich warte.", "Ich mache eine Pause."], "Until %s" % ["10:00", "14:00", "18:00"][Run.life["block"]]))
	return result


# Moving around

func _room() -> int:
	match _at:
		"armchair":
			return LIVING_ROOM
		"foyer":
			return FOYER
	return KITCHEN


func _place_in_kitchen() -> String:
	return "stove" if not Run.life["pan"].is_empty() and not Run.life["fridge_open"] else "fridge"


# You don't have the list with the phrases until the tutorial gets to the first one.
func has_phrases() -> bool:
	return _lesson in ["", "eat"]


# In the tutorial you can only go to the foyer, and only once you know why.
func ways() -> Array[int]:
	if not _lesson.is_empty():
		return [1] if _lesson == "leave" else []
	match _room():
		LIVING_ROOM:
			return [1]
		FOYER:
			return [-1]
	return [-1, 1]


func move(way: int) -> String:
	_doing = ""
	if walks(way):
		_play_one_of(footstep_sounds, $FootstepSound)
	_at = ["armchair", _place_in_kitchen(), "foyer"][_room() + way]
	_draw_now()
	if _lesson == "leave":
		_lesson = "door"
		return "You're at the front door. You pause for a moment."
	match _room():
		LIVING_ROOM:
			return "You're in the living room."
		FOYER:
			return "You're at the front door."
	return _whats_in_fridge()


func walks(way: int) -> bool:
	return _room() + way == FOYER


func shortcuts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _room() == FOYER:
		for shortcut: Array in [[$Foyer/Vest, "work"], [$Foyer/ShoppingBag, "store"]]:
			var thing: Sprite2D = shortcut[0]
			if thing.visible:
				result.append({ "at": Rect2(thing.position, thing.texture.get_size()).grow(TAP_MARGIN), "place": shortcut[1] })
	return result


func vest_phrase() -> String:
	return VEST_PHRASE if _lesson == "vest" else ""


func set_speaking(speaking: bool) -> void:
	_lesson = "speaking" if speaking else "vest"


# Where Heimatlos's body is, so the bubble knows where the head is.
func where_you_are() -> Rect2:
	if _at != "foyer":
		return Rect2()
	return Rect2($Foyer/Heimatlos.position + Vector2(6, 3), Vector2(13, 34))


func parting_thought() -> String:
	return PARTING_THOUGHT if _lesson == "vest" else ""


func take_shortcut(place: String) -> String:
	if _lesson == "vest":   # that was the last step
		Run.drop_tip(TIP)
	return super(place)


# On the first day you haven't been to the store yet.
func _has_bag() -> bool:
	return Run.life["day"] > 1


func _set_fridge(open: bool) -> String:
	if Run.life["fridge_open"] == open:
		return "The fridge is already %s." % ("open" if open else "closed")
	Run.life["fridge_open"] = open
	_at = "fridge"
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


func _why_not_eat(item: String) -> String:
	if not Food.is_raw(item):
		return _why_not_take(item)
	if Run.life["pan"].has(item):
		return ""
	return "You have to cook the %s first." % Food.english(item) if Run.has(item) else _why_not_take(item)


func _eat(item: String) -> String:
	var why_not: String = _why_not_eat(item)
	if why_not.is_empty():
		Run.eat(item)
		has_eaten = true
		_at = "stove" if Food.is_raw(item) else "fridge"
		_tell("The player has the %s and %s." % [Food.english(item), _how_you_feel()])
	return why_not


func _why_not_cook(item: String) -> String:
	if Run.life["pan"].has(item) and not Run.has(item):
		return "You've already cooked the %s. Look in the pan." % Food.english(item)
	var why_not: String = _why_not_take(item)
	return why_not if not why_not.is_empty() else Run.why_not_spend("cook")


func _cook(item: String) -> String:
	var why_not: String = _why_not_cook(item)
	if why_not.is_empty():
		Run.cook(item)
		_at = "stove"
		_doing = "cooking"
		_tell("The player cooks the %s. The food is in the pan now, ready to eat." % Food.english(item))
	return why_not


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
		_at = "armchair"
		_doing = "with the cat"
		_tell("The player spends time with the cat in the armchair. The cat likes it%s." % (", and the player feels better" if Run.has_comfort else ""))
	return why_not


func _feed_cat(item: String) -> String:
	for why_not: String in [_why_not_take(item), _why_not_cat()]:
		if not why_not.is_empty():
			return why_not
	if not item in Food.CAT_LIKES:
		return "The cat sniffs at the %s and turns away." % Food.english(item)
	Run.feed_cat(item)
	_at = "armchair"
	_doing = "with the cat"
	_tell("The cat gets the player's %s and purrs.%s" % [Food.english(item), " The player feels better." if Run.has_comfort else ""])
	return ""


func _why_not_read_book() -> String:
	return "That's enough reading for today." if Run.life["today"]["book"] else Run.why_not_spend("book")


func _read_book() -> String:
	var why_not: String = _why_not_read_book()
	if why_not.is_empty():
		Run.read_book()
		_at = "armchair"
		_doing = "reading"
		_tell("The player reads the book for a while%s." % (" and feels better" if Run.has_comfort else ""))
	return why_not


func _why_not_read_ad() -> String:
	if Run.life["job"] == "cashier":
		return "There's no ad for anything better than the job as a cashier."
	if Run.life["applied"]:
		return "The player has already applied. The interview is at 14:00."
	if Run.life["ads"] >= Run.ADS:
		return "There are no new ads. The player can apply for the job as a cashier."
	return Run.why_not_spend("ad")


func _read_ad() -> String:
	var why_not: String = _why_not_read_ad()
	if why_not.is_empty():
		_ready_text = "\n".join(ADS[Run.life["ads"]])
		Run.read_ad()
		_tell("The player reads a job ad.")
	return why_not


func _why_not_apply() -> String:
	if Run.life["job"] == "cashier":
		return "The player already has the job as a cashier."
	if Run.life["applied"]:
		return "The player has already applied. The interview is at 14:00."
	if Run.life["ads"] < Run.ADS:
		return "The player hasn't found an ad for a fitting job yet. There are more ads on the phone."
	return Run.why_not_spend("apply")


func _apply_for_job() -> String:
	var why_not: String = _why_not_apply()
	if why_not.is_empty():
		Run.apply_for_job()
		_ready_text = "You send your application, and the answer comes right away. Your interview is %s at 14:00." % (
			"today" if Run.life["block"] < Run.AFTERNOON else "tomorrow")
		_tell("The player applies for the job as a cashier.")
	return why_not


func _wait() -> String:
	if Run.life["block"] == Run.EVENING:
		return "It's already evening. There's nothing left to wait for, only the bed."
	Run.next_block()
	_time_moves_on()
	_is_free = true
	_tell("The player waits. It's %s now." % Run.clock())
	return ""


# In the tutorial, only eating the apple counts. Until then the time stands still.
func apply(changes: Array) -> Dictionary:
	_doing = ""
	if _lesson != "eat":
		return super(changes)
	var eats: Array = changes.filter(func(change: Dictionary) -> bool:
		return change.get("node") == "apple" and change.get("to") == "eaten")
	if eats.is_empty():
		return apply_mistake()
	_lesson = "eaten"
	_ready_text = "You eat the apple. %s" % ("You are full now." if Run.has_hunger else "You feel better now.")
	return super(eats.slice(0, 1))


func apply_mistake() -> Dictionary:
	if _lesson == "eat":
		_is_free = true
		_ready_text = "The apple is still in the fridge."
	return super()


func tip() -> Dictionary:
	match _lesson:
		"hungry":
			if _waited >= PATIENCE:
				# The space before the last word keeps the "to" with it.
				return { "text": "Click Next to\u00a0continue.", "says": "", "needs": "next", "is_at_next": true }
		"eat":
			if Run.knows_german():
				return { "text": "Eat the apple. " + Rules.YOUR_OWN_WAY, "says": "", "needs": "answer", "is_text_bright": true }
			if not "Eat the apple" in Run.life.get("looked_up", []):
				return { "text": "To eat the apple, you need to check the phrasebook.", "says": "", "needs": "phrasebook" }
			return { "text": "Type or Say out loud:", "says": "Ich esse den Apfel", "is_text_bright": true }
		"full":
			if not Run.has_hunger:   # with that, the apple does nothing for your health
				return { "text": "Heimatlos dies if their health goes to 0.\nEating food restores health.", "says": "", "needs": "health" }
		"leave":
			return { "text": "Click to head to work.", "says": "", "needs": "arrow" }
		"vest":
			return { "text": "This is your greeter vest.\nClick it to go to work.", "says": "", "needs": "shortcut" }
	return {}


func highlights() -> Array[CanvasItem]:
	return [$Foyer/Vest] if _lesson == "vest" else [$Kitchen/Fridge, $Kitchen/InFridge]


func is_feedback() -> bool:
	return _lesson in ["hungry", "full", "costs", "stipend", "wage", "door", "outside", "greeter", "speaking"]


func go_on() -> bool:
	_lesson = {
		"hungry": "eat", "full": "costs", "costs": "stipend", "stipend": "wage", "wage": "leave",
		"door": "outside", "outside": "greeter", "greeter": "vest",
	}[_lesson]
	return true


func shows_money() -> bool:
	return not _lesson in ["hungry", "eat", "eaten", "full", "costs"]


func finish_turn() -> void:
	if _lesson == "eaten":
		_lesson = "full"
	var block: int = Run.life["block"]
	super()
	if Run.life["block"] != block:
		_time_moves_on()
		_draw_now()


func _time_moves_on() -> void:
	_time_moved_on = true
	if _cat_is_here():
		_at = "armchair"


func line(_result: Dictionary, _had_mistake: bool) -> String:
	var text: String = _ready_text
	_ready_text = ""
	return text


func opening() -> String:
	_time_moved_on = false
	match Run.life["block"]:
		0:
			if Run.life["used"] > 0:
				return "It's %s. %s" % [Run.clock(), _whats_in_fridge()]
			if Run.life["day"] == 1 and Run.has("apple"):
				return "The house is empty, and %s. There's one apple in the fridge." % ("you're hungry" if Run.has_hunger else "you don't feel your best")
			return "It's a new day. %s" % _whats_in_fridge()
		Run.EVENING:
			return "You're home, and it's getting dark. %s" % _where_is_cat()
	return "You're home. It's %s." % Run.clock()


func what_is_next() -> String:
	match _lesson:
		"costs":
			return "That was all the food you had. More of it costs money."
		"stipend":
			return "The government gives you $%d a day." % Run.STIPEND if Run.life["stipend"] else "The government gives you nothing."
		"wage":
			return "For the rest, you have to go to work." if Run.life["stipend"] else "For money, you have to go to work."
		"outside":
			return "You realize this is your first day out in a very long time."
		"greeter":
			return "You're a greeter at a supermarket."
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


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	lines.append("The player is at home.")
	lines.append("The fridge is %s. %s" % ["open" if Run.life["fridge_open"] else "closed", _whats_in_fridge()])
	if not Run.life["pan"].is_empty():
		lines.append("Cooked and ready to eat in the pan on the stove: %s." % _list(Run.life["pan"]))
	lines.append("The cat is sitting at the window." if _cat_is_here() else "The cat isn't here. It only comes in the evening.")
	lines.append("The house has a living room with an armchair and a book on the table, a kitchen with a fridge and a stove, and a foyer with %s. There's nothing else in it." % _whats_in_foyer())
	if Run.has_cashier:
		lines.append("The player has a phone.")
	return lines


func _whats_in_foyer() -> String:
	var things: PackedStringArray = ["the front door"]
	if _has_vest():
		things.append("the red vest for work")
	if _has_bag():
		things.append("a shopping bag")
	return " and ".join(things) if things.size() < 3 else "%s, %s and %s" % Array(things)


func _cat_is_here() -> bool:
	return Run.life["block"] == Run.EVENING


# Where the food stands in the fridge: the middle of each thing, at its bottom. The fridge
# only shows as much as there's room for on its shelves.
func _in_fridge() -> Dictionary:
	var shelves: Array[Array] = []
	for shelf: Vector2 in SHELVES:
		shelves.append([])
	for item: String in Run.life["fridge"]:
		for shelf: Array in shelves:
			if _width_of(shelf + [item]) <= SHELF_WIDTH:
				shelf.append(item)
				break
	var result: Dictionary = {}
	for i: int in shelves.size():
		var gap: float = float(SHELF_WIDTH - _width_of(shelves[i])) / (shelves[i].size() + 1)
		var x: float = SHELVES[i].x
		for item: String in shelves[i]:
			var width: int = Food.picture(item).get_width()
			result[item] = Vector2(x + gap + width / 2.0, SHELVES[i].y)
			x += gap + width
	return result


func _width_of(items: Array) -> int:
	return items.reduce(func(width: int, item: String) -> int: return width + Food.picture(item).get_width(), 0)


func tags() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not Run.life["fridge_open"] or _room() != KITCHEN:
		return result
	var places: Dictionary = _in_fridge()
	for item: String in places:
		if Run.life["fridge"][item] > 1:
			result.append({ "text": "×%d" % Run.life["fridge"][item], "at": places[item] + Vector2(0, 2) })
	var left_out: int = Run.life["fridge"].size() - places.size()
	if left_out > 0:
		result.append({ "text": "+%d more" % left_out, "at": Vector2(23.5, 55) })
	return result


func draw() -> void:
	var evening: bool = _cat_is_here()
	var room: int = _room()
	$LivingRoom.visible = room == LIVING_ROOM
	$Kitchen.visible = room == KITCHEN
	$Foyer.visible = room == FOYER
	view_wide = FOYER_WIDE if room == FOYER else WIDE
	match room:
		LIVING_ROOM:
			view_tall = LIVING_ROOM_ON_PHONE
			$Room.texture = living_room_by_night if evening else living_room_by_day
			$LivingRoom/Cat.visible = evening and _doing != "with the cat"
			$LivingRoom/Book.visible = _doing != "reading"
			$LivingRoom/Heimatlos.frame_coords = Vector2i(_eyes_column(), maxi(["", "reading", "with the cat"].find(_doing), 0))
		KITCHEN:
			view_tall = KITCHEN_ON_PHONE[_at]
			$Room.texture = kitchen_by_night if evening else kitchen_by_day
			_draw_fridge()
			_draw_pan()
			$Kitchen/Heimatlos.frame_coords = Vector2i(_eyes_column(), 1 if _doing == "cooking" else 0)
		FOYER:
			view_tall = FOYER_ON_PHONE
			$Room.texture = foyer_by_night if evening else foyer_by_day
			$Foyer/Vest.visible = _has_vest()
			$Foyer/ShoppingBag.visible = _has_bag()
			$Foyer/Heimatlos.frame_coords = Vector2i(_eyes_column(), 1)


func _draw_fridge() -> void:
	var is_open: bool = Run.life["fridge_open"]
	$Kitchen/Fridge.texture = fridge_open if is_open else fridge_closed
	_clear($Kitchen/InFridge)
	if is_open:
		var places: Dictionary = _in_fridge()
		for item: String in places:
			_stand($Kitchen/InFridge, Food.picture(item), places[item])


# The last thing you cooked is on top.
func _draw_pan() -> void:
	var pan: Node2D = $Kitchen/Pan
	pan.visible = not Run.life["pan"].is_empty()
	_clear(pan.get_node("Food"))
	if pan.visible:
		var item: String = Run.life["pan"].keys()[-1]
		var picture: Texture2D = Food.picture(Food.COOKED.get(item, item))
		_stand(pan.get_node("Food"), picture, IN_PAN - pan.position)
		pan.get_node("Steam").position.y = IN_PAN.y - pan.position.y - picture.get_height() - 8
