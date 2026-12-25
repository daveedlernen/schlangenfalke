extends LifeScene
# The shelves and your basket. There's different food every day. The labels leave out the
# article, and something only goes into the basket when you name it with the right one.

const ARTICLES: Dictionary = {
	"der": ["der", "den", "ein", "einen"],
	"die": ["die", "eine"],
	"das": ["das", "ein"],
}
# Where things stand on the three shelves: the middle of each one, at its bottom. On a
# phone the menu button covers the top right.
const PLACES: Array[Vector2] = [
	Vector2(13, 16), Vector2(39, 16),
	Vector2(13, 37), Vector2(39, 37), Vector2(65, 37),
	Vector2(13, 58), Vector2(39, 58), Vector2(65, 58),
]
const SHELF_WIDTH: int = 25
# The things in the basket stick out of it by this much.
const BASKET: Rect2 = Rect2(26, 70, 28, 12)
const STICKS_OUT: int = 8


func _init() -> void:
	super()
	hints = "The store has only what's on the shelves today. Wanting, taking or buying something puts it in the basket. If the player wants two of something, list it twice. Paying means leaving the store, so that's going home."
	text_hints = "The player is shopping. Prices are only in whole dollars."


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: String in Run.life["stock"]:
		result.append(_deed(item, "in_basket", "the player takes, wants or buys the %s" % _in_both(item), _take.bind(item)))
		result.append(_deed(item, "back_on_shelf", "the player puts the %s back or doesn't want it" % Food.english(item), _put_back.bind(item)))
	result.append(_deed(OTHER_FOOD, "in_basket", "the player takes, wants or buys anything that isn't in this list", _miss))
	result.append_array(_going_to(["cafeteria", "interview", "home"]))
	return result


func _take(item: String) -> String:
	var left: int = Run.life["money"] - Run.basket_total()
	if Run.price(item) > left:
		return "It's $%d for the %s, and you have $%d left." % [Run.price(item), Food.english(item), left]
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
	return "You take a basket and look at the shelves. You have $%d." % Run.life["money"]


func what_is_next() -> String:
	return ""


# "der Apfel" and "einen Apfel, bitte" don't need the LLM.
func read(sentence: String) -> Dictionary:
	var words_typed: PackedStringArray = _bare(sentence).split(" ", false)
	if words_typed.size() > 1 and words_typed[-1].to_lower() == "bitte":
		words_typed.remove_at(words_typed.size() - 1)
	if words_typed.is_empty() or words_typed.size() > 2:
		return {}
	for item: String in Food.ALL:
		var food: Dictionary = Food.ALL[item]
		var noun: String = food["noun"]
		if words_typed[-1].to_lower() != noun.to_lower():
			continue
		var node: String = item if item in Run.life["stock"] else OTHER_FOOD
		var right: String = "%s %s" % [food["article"], noun]
		if words_typed.size() == 1:
			return _read_as(node, "in_basket", right, "%s is %s, so it needs „%s“." % [noun, Food.gender(item), food["article"]])
		var article: String = words_typed[0].to_lower()
		if not article in (["die"] if food.has("plural") else ARTICLES[food["article"]]):
			return _read_as(node, "in_basket", right, "%s is %s." % [noun, Food.gender(item)])
		if words_typed[-1] != noun:
			return _read_as(node, "in_basket", "%s %s" % [article, noun], CAPITALS)
		return _read_as(node, "in_basket")
	return {}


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


func tags() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var items: Array = _on_shelves()
	for i: int in items.size():
		result.append({ "text": "%s  $%d" % [Food.ALL[items[i]]["noun"], Run.price(items[i])], "at": PLACES[i] + Vector2(0, 2.5) })
	if Run.basket_total() > 0:
		result.append({ "text": "$%d" % Run.basket_total(), "at": Vector2(BASKET.get_center().x, 76) })
	return result


func draw() -> void:
	_clear($OnShelves)
	var items: Array = _on_shelves()
	for i: int in items.size():
		var picture: Texture2D = Food.picture(items[i])
		if picture.get_width() * 2 + 1 <= SHELF_WIDTH:
			var step: Vector2 = Vector2((picture.get_width() + 1) / 2.0, 0)
			_stand($OnShelves, picture, PLACES[i] - step)
			_stand($OnShelves, picture, PLACES[i] + step)
		else:
			_stand($OnShelves, picture, PLACES[i])
	_clear($InBasket)
	var basket: Array = Run.life["basket"].keys()
	for i: int in basket.size():
		var picture: Texture2D = Food.picture(basket[i])
		var x: float = BASKET.position.x + BASKET.size.x * (i + 0.5) / basket.size()
		_stand($InBasket, picture, Vector2(x, BASKET.position.y - STICKS_OUT + picture.get_height()))
