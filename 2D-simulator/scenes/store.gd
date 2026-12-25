extends LifeScene
# The shelves and your basket. The labels leave out the article, and something only goes
# into the basket when you name it with the right one.

const ARTICLES: Dictionary = {
	"der": ["der", "den", "ein", "einen"],
	"die": ["die", "eine"],
	"das": ["das", "ein"],
}
# Where the labels are, on the shelf under each thing.
const LABELS: Dictionary = {
	"apple": Vector2(19, 29), "sausage": Vector2(59, 29), "tuna": Vector2(38, 57),
}

var _text: String = ""


func _init() -> void:
	super()
	hints = "The store has only apples, sausages and tuna. Wanting, taking or buying something puts it in the basket. Paying means leaving the store, so that's going home."
	text_hints = "The player is shopping. Prices are only in whole euros."


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: String in Run.FOOD:
		result.append(_deed(item, "in_basket", "the player takes, wants or buys the %s (%s)" % [item, NOUNS[item]["noun"]], _take.bind(item)))
		result.append(_deed(item, "back_on_shelf", "the player puts the %s back or doesn't want it" % item, _put_back.bind(item)))
	result.append_array(_going_to(["cafeteria", "interview", "home"]))
	return result


func _take(item: String) -> String:
	if Run.basket_total() + Run.price(item) > Run.life["money"]:
		_text = "The %s costs €%d, and you have €%d left." % [item, Run.price(item), Run.life["money"] - Run.basket_total()]
		return _text
	Run.put_in_basket(item)
	_text = "The %s goes into your basket." % item
	_tell(_text)
	return ""


func _put_back(item: String) -> String:
	if not Run.life["basket"].has(item):
		return "There's no %s in the basket." % item
	Run.put_back(item)
	_text = "You put the %s back on the shelf." % item
	_tell(_text)
	return ""


func apply(changes: Array) -> Dictionary:
	_text = ""
	return super(changes)


func line(result: Dictionary, had_mistake: bool) -> String:
	if had_mistake:
		return "Nothing goes into your basket."
	return _text if result["happened"].size() < 2 else " ".join(result["happened"])


func opening() -> String:
	return "You take a basket. You have €%d." % Run.life["money"]


func what_is_next() -> String:
	return ""


# "der Apfel" and "einen Apfel, bitte" don't need the LLM.
func read(sentence: String) -> Dictionary:
	var words_typed: PackedStringArray = _bare(sentence).split(" ", false)
	if words_typed.size() > 1 and words_typed[-1].to_lower() == "bitte":
		words_typed.remove_at(words_typed.size() - 1)
	if words_typed.is_empty() or words_typed.size() > 2:
		return {}
	for item: String in Run.FOOD:
		var noun: String = NOUNS[item]["noun"]
		if words_typed[-1].to_lower() != noun.to_lower():
			continue
		var right: String = "%s %s" % [NOUNS[item]["article"], noun]
		if words_typed.size() == 1:
			return _read_as(item, "in_basket", right, "%s is %s, so it needs „%s“." % [noun, NOUNS[item]["gender"], NOUNS[item]["article"]])
		var article: String = words_typed[0].to_lower()
		if not article in ARTICLES[NOUNS[item]["article"]]:
			return _read_as(item, "in_basket", right, "%s is %s." % [noun, NOUNS[item]["gender"]])
		if words_typed[-1] != noun:
			return _read_as(item, "in_basket", "%s %s" % [article, noun], CAPITALS)
		return _read_as(item, "in_basket")
	return {}


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	lines.append("The player is in the supermarket, in front of the shelves.")
	for item: String in Run.FOOD:
		lines.append("One %s costs €%d." % [item, Run.price(item)])
	var basket: PackedStringArray = []
	for item: String in Run.life["basket"]:
		basket.append("%d × %s" % [Run.life["basket"][item], item])
	lines.append("In the basket: %s, €%d altogether." % ["nothing" if basket.is_empty() else ", ".join(basket), Run.basket_total()])
	return lines


func tags() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: String in LABELS:
		result.append({ "text": "%s  €%d" % [NOUNS[item]["noun"], Run.price(item)], "at": LABELS[item] })
	if Run.basket_total() > 0:
		result.append({ "text": "€%d" % Run.basket_total(), "at": Vector2(39, 76) })
	return result


func draw() -> void:
	for item: String in Run.FOOD:
		get_node(item).visible = Run.life["basket"].has(item)
