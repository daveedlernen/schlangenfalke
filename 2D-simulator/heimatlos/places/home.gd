extends LifeScene
# Your house: the living room with the armchair, the book and the window with the cat, the kitchen
# with the fridge and the stove, and the foyer with the front door.
#
# You only see the room you're in. You stay where you did the last thing, and in the evening
# you sit down in the living room. The arrows take you from room to room.
#
# In the foyer hangs what you can tap to go somewhere: the vest for work, and from the second day on
# the bag for the store. Everything else there is only background.
#
# Your very first morning is a sequence, see first_morning().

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
# What Settings.tips has for the first morning.
const TIP: String = "kitchen"
const EMPTY_HOUSE: String = "The house is empty, and you don't feel your best. There's one apple in the fridge."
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

# What hangs in the foyer, in this order: the thing you can tap, what happens then, and what it is for
# the LLM.
@onready var hanging: Array[Dictionary] = [
	{ "thing": $Foyer/Vest, "tapped": click_vest, "is": "the red vest for work" },
	{ "thing": $Foyer/ShoppingBag, "tapped": click_bag, "is": "a shopping bag" },
]

# Where you are: at the "fridge" or the "stove" in the kitchen, in the "armchair", or in the "foyer".
var _at: String = "fridge"
# What you're doing in the picture: "", "cooking", "reading" or "with the cat".
var _doing: String = ""


func _init() -> void:
	super()
	walls = "home"
	hints = "Numbers count: for \"I cook two eggs\", list the same choice, \"cooked\", twice. Cooking something doesn't mean eating it."


func _ready() -> void:
	if _cat_is_here():
		_at = "armchair"
	else:
		_at = _place_in_kitchen()
	$Foyer/ShoppingBag.visible = Run.life["day"] > 1   # before that you haven't been to the store yet
	super()


func arrive() -> void:
	if is_first_morning():
		director.run(first_morning)


# It's over once you've tapped the vest.
func is_first_morning() -> bool:
	return Run.life["day"] == 1 and Run.life["block"] == Run.MORNING and Run.needs_tip(TIP)


# You eat the apple, you read why you need money, and then you go to the foyer and tap the vest there.
# If you know some German, you find the words for the apple yourself.
func first_morning() -> void:
	var fridge: Array = [$Kitchen/Fridge, $Kitchen/InFridge]
	var what_to_do: String = "Eat the apple. " + Rules.YOUR_OWN_WAY
	var what_to_say: String = ""
	director.hide_money()
	await director.read(EMPTY_HOUSE, "Click Next to\u00a0continue.")   # that space keeps the "to" with the last word
	if not Run.knows_german():
		await director.until_looked_up("Eat the apple", "To eat the apple, you need to check the phrasebook.", fridge)
		what_to_do = "Type or Say out loud:"
		what_to_say = "Ich esse den Apfel"
	await director.until_said({ "node": "apple", "to": "eaten" },
		{ "text": what_to_do, "says": what_to_say, "needs": "answer", "about": fridge, "is_text_bright": true },
		"You eat the apple. You feel better now.", "The apple is still in the fridge.")
	await director.show_meal()
	await director.next({
		"text": "Heimatlos dies if their health goes to 0.\nEating food restores health.", "says": "", "needs": "health",
	})

	await director.read("That was all the food you had. More of it costs money.")
	director.show_money()
	if Run.life["stipend"]:
		await director.read("The government gives you $%d a day." % Run.STIPEND)
		await director.read("For the rest, you have to go to work.")
	else:
		await director.read("The government gives you nothing.")
		await director.read("For money, you have to go to work.")

	await director.tap_arrow("Click to head to work.")
	await director.read("You're at the front door. You pause for a moment.")
	await director.read("You realize this is your first day out in a very long time.")
	await director.read("You're a greeter at a supermarket.")
	await director.tap($Foyer/Vest, "This is your greeter vest.\nClick it to go to work.")
	await click_vest()


func click_vest() -> void:
	if is_first_morning():
		await director.say("Ich hoffe, die Leute lächeln zurück.")
		await director.think("You hope people smile back.")
		Run.drop_tip(TIP)   # now you know all of this
	director.go_to_work("greeter")


func click_bag() -> void:
	director.go_to("store")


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
	result.append_array(_going_to(["work", "cafeteria", "store", "bed"]))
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
			result.append(_phrase("Cook the %s" % Food.english(item), ways.map(func(way: String) -> String: return way % food)))
	if is_first_morning():   # nothing else works yet
		return result
	if _why_not_cat().is_empty():
		result.append(_phrase("Spend time with the cat", ["Ich streichle die Katze.", "Ich spiele mit der Katze."]))
		for item: String in _food_here():
			if item in Food.CAT_LIKES and _why_not_take(item).is_empty():
				result.append(_phrase("Give the cat the %s" % Food.english(item), ["Ich gebe der Katze %s." % Food.accusative(item)]))
	if Run.lists_all_phrases and _why_not_read_book().is_empty():
		result.append(_phrase("Read the book", ["Ich lese das Buch.", "Ich möchte das Buch lesen."]))
	if Run.lists_all_phrases:
		result.append_array(_phrases_for_going_to(["work"]))
	result.append_array(_phrases_for_going_to(["cafeteria", "store", "bed"]))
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


# On your first morning you only have the list with the phrases while you need it.
func has_phrases() -> bool:
	return not is_first_morning() or director.is_about_words()


func ways() -> Array[int]:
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
		for hung: Dictionary in hanging:
			var thing: Sprite2D = hung["thing"]
			if thing.visible:
				result.append({
					"at": Rect2(thing.position, thing.texture.get_size()).grow(TAP_MARGIN), "thing": thing, "tapped": hung["tapped"],
				})
	return result


# Where Heimatlos's body is, so the bubble knows where the head is.
func where_you_are() -> Rect2:
	if _at != "foyer":
		return Rect2()
	return Rect2($Foyer/Heimatlos.position + Vector2(6, 3), Vector2(13, 34))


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
		_tell("The player has the %s and feels better now." % Food.english(item))
	return why_not


func _why_not_cook(item: String) -> String:
	if Run.life["pan"].has(item) and not Run.has(item):
		return "You've already cooked the %s. Look in the pan." % Food.english(item)
	return _why_not_take(item)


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
	return ""


func _be_with_cat() -> String:
	var why_not: String = _why_not_cat()
	if why_not.is_empty():
		Run.be_with_cat()
		_at = "armchair"
		_doing = "with the cat"
		_tell("The player spends time with the cat in the armchair. The cat likes it.")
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
	_tell("The cat gets the player's %s and purrs." % Food.english(item))
	return ""


func _why_not_read_book() -> String:
	return "That's enough reading for today." if Run.life["today"]["book"] else ""


func _read_book() -> String:
	var why_not: String = _why_not_read_book()
	if why_not.is_empty():
		Run.read_book()
		_at = "armchair"
		_doing = "reading"
		_tell("The player reads the book for a while.")
	return why_not


func apply(changes: Array) -> Dictionary:
	_doing = ""
	return super(changes)


func opening() -> String:
	if Run.life["block"] == Run.EVENING:
		return "You're home, and it's getting dark. %s" % _where_is_cat()
	if Run.life["day"] == 1 and Run.has("apple"):
		return EMPTY_HOUSE
	return "It's a new day. %s" % _whats_in_fridge()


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
	return lines


func _whats_in_foyer() -> String:
	var things: Array = ["the front door"]
	for hung: Dictionary in hanging:
		if hung["thing"].visible:
			things.append(hung["is"])
	return "%s and %s" % [", ".join(things.slice(0, -1)), things[-1]]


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
