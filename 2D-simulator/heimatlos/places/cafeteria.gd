extends LifeScene
# The public cafeteria. The soup is free, and someone next to you always has a question.

# Each question comes with two answers for the list.
const QUESTIONS: Dictionary = {
	"Bist du neu hier?": ["Ja, ich bin neu hier.", "Nein, ich wohne schon lange hier."],
	"Schmeckt dir die Suppe?": ["Ja, sie schmeckt gut.", "Nein, sie schmeckt mir nicht."],
	"Wo arbeitest du?": ["Ich arbeite im Supermarkt.", "Ich arbeite hier in der Stadt."],
	"Woher kommst du?": ["Ich komme aus dem Ausland.", "Ich komme von weit her."],
	"Hast du heute viel zu tun?": ["Ja, sehr viel.", "Nein, nicht viel."],
	"Wohnst du allein?": ["Ja, ich wohne allein.", "Nein, ich wohne mit einer Katze."],
	"Was machst du heute Abend?": ["Heute Abend lese ich ein Buch.", "Ich bleibe zu Hause."],
}

# Where the others sit, left and right of you.
const SEATS: Array[Vector2] = [
	Vector2(-40, 23), Vector2(-17, 23), Vector2(6, 23), Vector2(52, 23), Vector2(75, 23), Vector2(98, 23),
]

# The neighbour's question comes with your soup.
var _neighbour_asks: bool = false


func _init() -> void:
	super()
	hints = "The cafeteria has only one dish, a soup. It's free, and any polite or simple way of asking for it counts as ordering it. Anything else that's said to someone here is said to the neighbour."
	text_hints = "When the player talks to the neighbour, the neighbour answers in one short, simple German sentence in „…“ and says du. Write only that answer and who says it, like: „Ich auch!“ says the person next to you."


func _ready() -> void:
	super()
	var today: Dictionary = Run.life["today"]
	if not today.has("table"):
		today["table"] = _pick_table()
	_draw_now()


# Different people every day, and never the same coat side by side.
func _pick_table() -> Array:
	var table: Array = []
	for i: int in SEATS.size():
		var coats: Array = Person.COATS.filter(func(coat: String) -> bool:
			return table.is_empty() or coat != table[-1]["look"])
		var person: Dictionary = Person.roll()
		person["look"] = coats.pick_random()
		table.append(person)
	return table


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_open():
		result = [
			_deed("soup", "ordered", "the player asks for the soup or something to eat", _order),
			_deed("neighbour", "talked_to", "the player says something to the person next to them, or answers them", _talk),
		]
	result.append_array(_going_to(["store", "interview", "home"]))
	return result


func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_open():
		if Run.life["today"]["soup"]:
			result.append(_phrase("Answer your neighbor", QUESTIONS[_question()]))
		else:
			result.append(_phrase("Ask for the soup", ["Eine Suppe, bitte.", "Ich möchte eine Suppe.", "Ich hätte gern eine Suppe."]))
	result.append_array(_phrases_for_going_to(["store", "interview", "home"]))
	return result


func _is_open() -> bool:
	return Run.life["block"] == Run.MIDDAY


func _order() -> String:
	if Run.life["today"]["soup"]:
		return "There's one bowl of soup for everyone, and the player has had it."
	Run.eat_soup()
	_neighbour_asks = true
	_tell("The player gets a bowl of soup and is %s now." % _how_hungry())
	return ""


func _talk() -> String:
	_tell("The player says that to the person next to them, who answers.")
	return ""


func line(result: Dictionary, had_mistake: bool) -> String:
	if had_mistake:
		return "The person next to you didn't get that." if Run.life["today"]["soup"] else "You don't get any soup yet."
	if _is_open() and Run.life["today"]["soup"] and result["happened"].size() == 1 and "bowl" in result["happened"][0]:
		var thin: Array[String] = ["", " It's thinner than last week.", " It's mostly water.", " It's water with a carrot in it."]
		return "You get a bowl of soup.%s" % (thin[mini(Run.weeks(), 3)])
	return ""


func opening() -> String:
	if not _is_open():
		return what_is_next()
	if Run.life["today"]["soup"]:
		return "You're in the public cafeteria, and your bowl is empty."
	return "Everyone sits at one long table in the public cafeteria. There's soup today, and it's free."


func what_is_next() -> String:
	var asks: bool = _neighbour_asks
	_neighbour_asks = false
	if not _is_open():
		return "The cafeteria is closed now. Where do you go?"
	return "„%s“ asks the person next to you." % _question() if asks else ""


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	if not _is_open():
		lines.append("The player is in front of the public cafeteria, which is closed now.")
		return lines
	lines.append("The player is in the public cafeteria, at a long table with other people from the town.")
	if Run.life["today"]["soup"]:
		lines.append("The player has eaten the soup.")
		lines.append("The person next to the player asked: „%s“" % _question())
	else:
		lines.append("The player hasn't got any soup yet.")
	return lines


func _question() -> String:
	return QUESTIONS.keys()[(Run.life["day"] - 1) % QUESTIONS.size()]


func draw() -> void:
	$Soup.visible = Run.life["today"]["soup"]
	_clear($Others)
	var table: Array = Run.life["today"].get("table", [])
	for i: int in table.size():
		var person: Person = Person.new()
		person.position = SEATS[i]
		$Others.add_child(person)
		person.dress("front", table[i]["look"], table[i]["wears"])
