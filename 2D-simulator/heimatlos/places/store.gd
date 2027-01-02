extends LifeScene
# The shelves and your basket. There's different food every day. The labels leave out the
# article, and something only goes into the basket when you name it with the right one.

# Where things stand on the three shelves: the middle of each one, at its bottom.
const PLACES: Array[Vector2] = [
	Vector2(40, 16), Vector2(62, 16), Vector2(84, 16),
	Vector2(40, 34), Vector2(62, 34), Vector2(84, 34),
	Vector2(40, 53), Vector2(62, 53),
]
# On a wide screen the lowest shelf has more room, because the basket isn't in front of it.
const LOWEST_ON_WIDE: Array[Vector2] = [Vector2(45, 53), Vector2(79, 53)]
const COLUMN_WIDTH: int = 22
# A phone only shows the shelves, with the basket in front of them on the floor.
const SHELVES_SIDE: Rect2 = Rect2(28, -8, 69, 75)
# The part of the food that sticks out of the basket, for the one that Heimatlos carries and
# the one on the floor. The label with what it costs is on the front of the basket.
const IN_HAND: Rect2 = Rect2(17, 47, 12, 5)
const ON_FLOOR: Rect2 = Rect2(75, 52, 20, 6)
const TOTAL_AT: Dictionary = { true: Vector2(23, 55), false: Vector2(85, 62) }
# What takes you home, with everything in your basket.
const PAYING: String = "Ich möchte bezahlen."


func _init() -> void:
	super()
	walls = "store"
	view_tall = SHELVES_SIDE
	hints = "The store has only what's on the shelves today. Wanting, taking or buying something puts it in the basket. If the player wants two of something, list it twice. Just naming something with an article is enough, like \"der Apfel\", \"den Apfel, bitte\" or \"einen Apfel, bitte\", and all of them are correct. \"Ich nehme eine Suppe\" is as correct as \"Ich nehme die Suppe\". The labels leave out the article, so just the noun, like \"Apfel\", is a mistake, and the correction is \"der Apfel\". Paying means leaving the store, so that's going home."
	text_hints = "The player is shopping. Prices are only in whole dollars."


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: String in Run.life["stock"]:
		result.append(_deed(item, "in_basket", "the player takes, wants or buys the %s" % _in_both(item), _take.bind(item)))
		result.append(_deed(item, "back_on_shelf", "the player puts the %s back or doesn't want it" % Food.english(item), _put_back.bind(item)))
	result.append(_deed(OTHER_FOOD, "in_basket", "the player takes, wants or buys anything that isn't in this list", _miss))
	result.append_array(_going_to(["cafeteria", "home"]))
	return result


# The labels don't tell you the article, and neither does this.
func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var money: int = Run.life["money"] - Run.basket_total()
	if Run.life["stock"].any(func(item: String) -> bool: return Run.price(item) <= money):
		result.append(_phrase("Take something", ["Ich nehme den …", "Ich nehme die …", "Ich nehme das …"]))
	if not Run.life["basket"].is_empty():
		result.append(_phrase("Put something back", ["Ich lege den … zurück.", "Ich lege die … zurück.", "Ich lege das … zurück."]))
	result.append(_phrase("Check out", [PAYING], _about_going_to("home")))
	result.append_array(_phrases_for_going_to(["cafeteria", "home"]))
	return result


func _take(item: String) -> String:
	var left: int = Run.life["money"] - Run.basket_total()
	if Run.price(item) > left:
		return "It's $%d for the %s, and you have %s left." % [Run.price(item), Food.english(item), SumList.dollars(left)]
	Run.put_in_basket(item)
	_tell("You put the %s in your basket." % Food.english(item))
	return ""


func _put_back(item: String) -> String:
	if not Run.life["basket"].has(item):
		return "You don't have %s in your basket." % Food.amount(item, 1)
	Run.put_back(item)
	_tell("You put the %s back on the shelf." % Food.english(item))
	return ""


func _miss() -> String:
	return "The store doesn't have that today."


func line(result: Dictionary, had_mistake: bool) -> String:
	if had_mistake:
		return "Nothing goes into your basket."
	return " ".join(result["happened"] + ([result["refused"]] if not result["refused"].is_empty() else []))


func opening() -> String:
	return ("You take a basket and look at the shelves. You have %s.\n%s" % [SumList.dollars(Run.life["money"]), what_is_next()]).strip_edges()


func what_is_next() -> String:
	return "When you're ready to check out, say „%s“" % PAYING if Run.life["day"] == 1 else ""


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	lines.append("The player is in the supermarket, in front of the shelves.")
	var prices: PackedStringArray = []
	for item: String in Run.life["stock"]:
		prices.append("%s $%d" % [_in_both(item), Run.price(item)])
	lines.append("The shelves have only this today: %s." % ", ".join(prices))
	var basket: PackedStringArray = []
	for item: String in Run.life["basket"]:
		basket.append(Food.amount(item, Run.life["basket"][item]))
	lines.append("In the basket: %s, $%d altogether." % ["nothing" if basket.is_empty() else ", ".join(basket), Run.basket_total()])
	return lines


# The low top shelf gets what isn't tall.
func _on_shelves() -> Array:
	var result: Array = Run.life["stock"].duplicate()
	result.sort_custom(func(a: String, b: String) -> bool:
		return Food.picture(a).get_height() < Food.picture(b).get_height())
	return result


func _place_of(i: int) -> Vector2:
	var on_lowest: int = i - (PLACES.size() - LOWEST_ON_WIDE.size())
	return LOWEST_ON_WIDE[on_lowest] if wide and on_lowest >= 0 else PLACES[i]


func tags() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var items: Array = _on_shelves()
	for i: int in items.size():
		result.append({
			"text": "%s  $%d" % [Food.ALL[items[i]]["noun"], Run.price(items[i])], "at": _place_of(i) + Vector2(0, 2.5),
			"color": Food.color(items[i]), "width": COLUMN_WIDTH,
		})
	if Run.basket_total() > 0:
		result.append({ "text": "$%d" % Run.basket_total(), "at": TOTAL_AT[wide] })
	return result


func draw() -> void:
	_clear($OnShelves)
	var items: Array = _on_shelves()
	for i: int in items.size():
		var picture: Texture2D = Food.picture(items[i])
		if picture.get_width() * 2 + 1 < COLUMN_WIDTH:
			var step: Vector2 = Vector2((picture.get_width() + 1) / 2.0, 0)
			_stand($OnShelves, picture, _place_of(i) - step)
			_stand($OnShelves, picture, _place_of(i) + step)
		else:
			_stand($OnShelves, picture, _place_of(i))
	$InHand.visible = wide
	$OnFloor.visible = not wide
	$InHand/Heimatlos.frame_coords = Vector2i(_eyes_column(), 0)
	_fill($InHand/Food, IN_HAND)
	_fill($OnFloor/Food, ON_FLOOR)


# Puts what's in the basket next to each other, or over each other when it's a lot. Only the
# top of everything sticks out.
func _fill(food: Node2D, room: Rect2) -> void:
	_clear(food)
	var basket: Array = Run.life["basket"].keys()
	for i: int in basket.size():
		var picture: Texture2D = Food.picture(basket[i])
		var width: float = minf(picture.get_width(), room.size.x)
		var x: float = room.position.x + room.size.x * (i + 0.5) / basket.size() - width / 2
		var sprite: Sprite2D = _stand(food, picture, Vector2.ZERO)
		sprite.region_enabled = true
		sprite.region_rect = Rect2(floorf((picture.get_width() - width) / 2), 0, width, room.size.y)
		sprite.position = Vector2(clampf(x, room.position.x, room.end.x - width), room.position.y).floor()
