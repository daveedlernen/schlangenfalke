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

# Where the others sit, left and right of you, and where the bowl of each one is from there.
const SEATS: Array[Vector2] = [
	Vector2(-42, 21), Vector2(-22, 21), Vector2(-2, 21), Vector2(18, 21),
	Vector2(58, 21), Vector2(78, 21), Vector2(98, 21), Vector2(118, 21),
]
const BOWL_AT: Vector2 = Vector2(2, 19)
# The SEATS right next to you.
const NEXT_TO_YOU: Array[int] = [3, 4]
# What you read on the first day once your neighbour has asked you something, if you know some German.
const TIP: String = "There's no right answer here. You can say anything you want in German, in your own words!"
# What a phone shows: you and the ones next to you.
const YOUR_SIDE: Rect2 = Rect2(15, -5, 65, 69)

@export var bowl: Texture2D
# What you hear after a right and a wrong sentence, the same as at the door of the supermarket.
@export var right_sounds: Array[AudioStream]
@export var wrong_sounds: Array[AudioStream]

# When the sound after your sentence is over, on the clock of Time.get_ticks_msec().
var _sound_ends: float = 0
# The neighbour's question comes with your soup.
var _neighbour_asks: bool = false
# You've answered it.
var _has_answered: bool = false


func _init() -> void:
	super()
	walls = "cafeteria"
	view_tall = YOUR_SIDE
	hints = "The cafeteria has only one dish, a soup. It's free, and any polite or simple way of asking for it counts as ordering it. Anything else that's said to someone here is said to the neighbour."
	text_hints = "When the player talks to the neighbour, the neighbour answers in one short, simple German sentence in „…“ and says du. Write only that answer and who says it, like: „Ich auch!“ says the person next to you."


func _ready() -> void:
	super()
	var today: Dictionary = Run.life["today"]
	if today.get("table", []).size() != SEATS.size():
		today["table"] = SEATS.map(func(_seat: Vector2) -> Dictionary: return Person.roll())   # different people every day
	if not today.has("neighbour"):
		today["neighbour"] = NEXT_TO_YOU.pick_random()   # the seat of the one who talks to you
	_draw_now()


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_open():
		result = [
			_deed("soup", "ordered", "the player asks for the soup or something to eat", _order),
			_deed("neighbour", "talked_to", "the player says something to the person next to them, or answers them", _talk),
		]
	result.append_array(_going_to(_places()))
	return result


func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_open():
		if Run.life["today"]["soup"]:
			result.append(_phrase("Answer your neighbor", QUESTIONS[_question()]))
		else:
			result.append(_phrase("Ask for the soup", ["Eine Suppe, bitte.", "Ich möchte eine Suppe.", "Ich hätte gern eine Suppe."]))
	result.append_array(_phrases_for_going_to(_places()))
	return result


func tip() -> Dictionary:
	return { "text": TIP, "says": "", "stays": true } if _is_about_your_own_words() else {}


# Whether your neighbour waits for an answer on your first day, and you know some German. Then anything
# you say to them is right.
func _is_about_your_own_words() -> bool:
	return Run.knows_german() and Run.life["day"] == 1 and _is_open() and _has_asked() and not _has_answered


func understand(sentence: String, changes: Array) -> Array:
	if not _is_about_your_own_words():
		return super(sentence, changes)
	return [{ "node": "neighbour", "to": "talked_to" }]


# With a schedule, the day goes on by itself once you've answered your neighbour.
func leads_to() -> String:
	return Run.next_place() if Run.has_schedule and _has_answered else ""


func _places() -> Array[String]:
	if Run.has_schedule:
		return []
	return ["store", "interview", "home"]


func _is_open() -> bool:
	return Run.has_schedule or Run.life["block"] == Run.MIDDAY


# Going somewhere else is the only thing here that isn't talking to someone. It has a sound of its own.
func apply(changes: Array) -> Dictionary:
	var talks: bool = changes.any(func(change: Dictionary) -> bool:
		return change.get("node") in ["soup", "neighbour"] and not _find_deed(change).is_empty())
	var result: Dictionary = super(changes)
	if talks and Run.life["place"] == "cafeteria":
		_play_one_of(right_sounds, $Sound)
		_sound_ends = Time.get_ticks_msec() + $Sound.stream.get_length() * 1000
	return result


func apply_mistake() -> Dictionary:
	_play_one_of(wrong_sounds, $Sound)
	return super()


func sound_left() -> float:
	return maxf(0, _sound_ends - Time.get_ticks_msec()) / 1000


func _order() -> String:
	if Run.life["today"]["soup"]:
		return "There's one bowl of soup for everyone, and the player has had it."
	Run.eat_soup()
	has_eaten = true
	_neighbour_asks = true
	_tell("The player gets a bowl of soup and %s." % _how_you_feel())
	return ""


func _talk() -> String:
	_has_answered = _has_asked()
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


# From the question on, the neighbour looks at you.
func _has_asked() -> bool:
	return Run.life["today"]["soup"] and not _neighbour_asks


func draw() -> void:
	$Heimatlos.frame_coords = Vector2i(_eyes_column(), 0 if _has_vest() else 1)
	$Soup.visible = Run.life["today"]["soup"]
	_clear($Others)
	var table: Array = Run.life["today"].get("table", [])
	for i: int in table.size():
		var person: Person = Person.new()
		person.position = SEATS[i]
		$Others.add_child(person)
		var turns: bool = _has_asked() and i == Run.life["today"].get("neighbour")
		person.show_at_table(table[i], signf($Heimatlos.position.x - SEATS[i].x) if turns else 0.0)
		var soup: Sprite2D = Sprite2D.new()
		soup.texture = bowl
		soup.material = Palette.material_in(walls)
		soup.centered = false
		soup.position = SEATS[i] + BOWL_AT
		$Others.add_child(soup)
