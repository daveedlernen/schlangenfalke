extends LifeScene
# The door of the supermarket, where every customer needs the right words from you. The
# greeter says hello, goodbye and you're welcome, the guard shouts, and the cashier also
# says prices. Whoever gets the right words pays, and then the next one comes.

# Who comes for each job. "expects" is what fits. "scene" is what you read when they come,
# with what they have on because of it. Everyone who leaves has a full shopping bag.
const PEOPLE: Dictionary = {
	"arrives": {
		"expects": ["hello", "good_morning", "good_day"],
		"scene": {
			"A customer comes in.": [],
			"An old man comes in out of the rain.": ["flat_cap", "beard", "umbrella"],
			"A woman with a handbag comes in.": ["handbag"],
			"A customer comes in and looks at you.": [],
			"A student comes in with headphones on.": ["headphones", "backpack"],
		},
		"thanks": ["The greeting comes right back to you.", "The customer smiles and goes in.", "You get a nod and a smile."],
	},
	"leaves": {
		"expects": ["goodbye"],
		"scene": {
			"A customer leaves with a full bag.": ["shopping_bag"],
			"An old woman is on her way out.": ["headscarf", "shopping_bag"],
			"A customer has everything and goes to the door.": ["shopping_bag"],
		},
		"thanks": ["The customer waves and leaves.", "The customer smiles on the way out."],
	},
	"thanks": {
		"expects": ["you_are_welcome"],
		"scene": {
			"You hold the door for someone. „Danke schön!“": [],
			"You pick up a glove that someone dropped. „Vielen Dank!“": ["scarf"],
		},
		"thanks": ["A friendly nod.", "The customer smiles and goes on."],
	},
	"pays": {
		"expects": ["price"],
		"scene": { "The groceries come to $%d. The customer waits for the price.": [] },
		"thanks": ["The customer counts out the coins.", "The customer pays and packs up."],
	},
	"smokes": {
		"expects": ["no_smoking"],
		"scene": { "Someone lights a cigarette in the doorway.": ["beanie"], "A man walks in with a cigarette.": ["moustache"] },
		"thanks": ["The cigarette goes out."],
	},
	"runs": {
		"expects": ["no_running"],
		"scene": { "A boy runs through the door.": ["baseball_cap"], "Someone is running between the shelves.": [] },
		"thanks": ["The running stops."],
	},
	"takes photos": {
		"expects": ["no_photos"],
		"scene": { "Someone takes photos of the other customers.": [], "A tourist takes a photo of you.": ["straw_hat", "backpack"] },
		"thanks": ["The camera disappears into a pocket."],
	},
	"touches": {
		"expects": ["no_touching"],
		"scene": { "Someone puts both hands on the clean glass door.": [], "Someone reaches for the alarm button.": [] },
		"thanks": ["The hands go back into the pockets."],
	},
	"sneaks off": {
		"expects": ["stop"],
		"scene": {
			"Someone walks out without paying.": ["shopping_bag"],
			"Someone goes through the door for staff.": [],
			"A man climbs over the barrier.": [],
		},
		"thanks": ["The person stops and turns around."],
	},
}
const COMING: Dictionary = {
	"greeter": ["arrives", "leaves", "arrives", "thanks"],
	"guard": ["smokes", "runs", "takes photos", "touches", "sneaks off"],
	"cashier": ["arrives", "pays", "thanks", "pays", "leaves"],
}

# What each job says, and what that means for the LLM. It doesn't know what the groceries
# cost, so a wrong price doesn't look like a mistake to it.
const GREETINGS: Array[String] = ["hello", "good_morning", "good_day", "good_evening", "goodbye", "you_are_welcome"]
const WARNINGS: Array[String] = ["stop", "no_smoking", "no_running", "no_photos", "no_touching"]
const MEANS: Dictionary = {
	"hello": "a greeting for any time of the day, like \"Hallo\", \"Willkommen\" or \"Kann ich Ihnen helfen?\"",
	"good_morning": "good morning",
	"good_day": "good day, like \"Guten Tag\"",
	"good_evening": "good evening or good night",
	"goodbye": "goodbye, or a wish for the way, like \"Auf Wiedersehen\" or \"Schönen Tag noch\"",
	"you_are_welcome": "you're welcome, like \"Bitte schön\" or \"Gern geschehen\"",
	"price": "a price, whatever the number is, like \"Das macht vier Dollar\" or \"Zehn Dollar, bitte\"",
	"stop": "to stop, come back or pay first, like \"Halt!\", \"Stehen bleiben!\" or \"Sie haben nicht bezahlt!\"",
	"no_smoking": "not to smoke, or to put the cigarette out",
	"no_running": "not to run, or to slow down",
	"no_photos": "not to take photos, or to put the camera away",
	"no_touching": "not to touch it, or to keep the hands off",
}
# What the game understands without asking the LLM.
const PHRASES: Dictionary = {
	"hello": ["Hallo", "Willkommen", "Herzlich willkommen", "Grüß Gott"],
	"good_morning": ["Guten Morgen", "Morgen", "Schönen guten Morgen"],
	"good_day": ["Guten Tag", "Tag", "Schönen guten Tag", "Mahlzeit"],
	"good_evening": ["Guten Abend", "Gute Nacht"],
	"goodbye": [
		"Auf Wiedersehen", "Wiedersehen", "Tschüss", "Ciao", "Schönen Tag noch", "Einen schönen Tag noch",
		"Bis bald", "Bis zum nächsten Mal", "Auf Wiedersehen und einen schönen Tag noch",
	],
	"you_are_welcome": ["Bitte", "Bitte schön", "Bitteschön", "Bitte sehr", "Gern geschehen", "Gerne", "Gern", "Kein Problem"],
	"stop": ["Halt", "Stopp", "Stop", "Stehen bleiben", "Bleiben Sie stehen", "Halt stehen bleiben"],
	"no_smoking": ["Nicht rauchen", "Rauchen verboten", "Bitte nicht rauchen", "Hier nicht rauchen", "Machen Sie die Zigarette aus"],
	"no_running": ["Nicht rennen", "Nicht laufen", "Bitte nicht rennen", "Langsam", "Rennen verboten"],
	"no_photos": ["Nicht fotografieren", "Keine Fotos", "Bitte nicht fotografieren", "Fotografieren verboten", "Keine Fotos bitte"],
	"no_touching": ["Nicht anfassen", "Nicht berühren", "Bitte nicht anfassen", "Anfassen verboten", "Finger weg", "Hände weg"],
}
const PRICE_PHRASES: Array[String] = ["%s", "%s bitte", "Das macht %s", "Das macht %s bitte", "Das sind %s", "Das kostet %s"]
const NUMBERS: Array[String] = [
	"null", "ein", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf", "zwölf",
	"dreizehn", "vierzehn", "fünfzehn", "sechzehn", "siebzehn", "achtzehn", "neunzehn", "zwanzig",
]
# The money here is the Ausdollar, and most people just say Dollar.
const CURRENCY: Array[String] = ["Dollar", "Ausdollar"]

@export var greeter: Texture2D
@export var guard: Texture2D

# How the last customer reacted.
var _reaction: String = ""
# The number in the last sentence, or 0.
var _said_number: int = 0


func _ready() -> void:
	super()
	hints = "The player works at the door of a supermarket and says something to the customer in front of them."
	if Run.life["person"].is_empty() and _is_serving():
		_next_person()
		_draw_now()


func _is_serving() -> bool:
	var life: Dictionary = Run.life
	return life["block"] == Run.MIDDAY and (life["overtime"] or Run.sentences_left() > Run.LUNCH_SENTENCES)


func _is_lunch() -> bool:
	return Run.life["block"] == Run.MIDDAY and not _is_serving()


func _next_person() -> void:
	var before: Dictionary = Run.life["person"]
	var kinds: Array = COMING[Run.life["job"]].filter(func(kind: String) -> bool:
		return kind in ["arrives", "pays"] or kind != before.get("kind"))
	var looks: Array = Person.COATS.filter(func(look: String) -> bool: return look != before.get("look"))
	var kind: String = kinds.pick_random()
	var scenes: Array = PEOPLE[kind]["scene"].keys().filter(func(text: String) -> bool:
		return text != before.get("scene") or PEOPLE[kind]["scene"].size() == 1)
	var scene: String = scenes.pick_random()
	Run.life["person"] = {
		"kind": kind, "look": looks.pick_random(), "wears": Person.pick_clothes(PEOPLE[kind]["scene"][scene]),
		"scene": scene, "price": randi_range(3, 20),
	}


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_serving():
		var words_for_job: Array = WARNINGS if Run.life["job"] == "guard" else GREETINGS
		if Run.life["job"] == "cashier":
			words_for_job = words_for_job + ["price"]
		for said: String in words_for_job:
			result.append(_deed("customer", said, "the player tells the customer " + MEANS[said], _say.bind(said)))
		return result
	if _is_lunch():
		result.append(_deed("player", "works_on", "the player keeps working or works through lunch", _work_on))
	result.append_array(_going_to(["cafeteria", "store", "interview", "home"]))
	return result


func _say(said: String) -> String:
	var person: Dictionary = Run.life["person"]
	if _fits(said):
		Run.earn()
		_reaction = PEOPLE[person["kind"]]["thanks"].pick_random()
	elif said in ["good_morning", "good_evening"] and person["kind"] == "arrives":
		_reaction = "The customer looks at the clock. It's %s." % Run.clock()
	elif said == "price" and person["kind"] == "pays":
		_reaction = "The customer looks at the $%d on the till and shakes their head." % person["price"]
	else:
		_reaction = _confusion()
	return ""


func _fits(said: String) -> bool:
	if said == "good_morning" and Run.clock() >= "12:00":
		return false
	if said == "price" and _said_number != Run.life["person"]["price"]:
		return false
	return said in PEOPLE[Run.life["person"]["kind"]]["expects"]


func _confusion() -> String:
	if Run.life["job"] == "guard":
		return "The person looks at you and carries on."
	return "The customer looks confused and walks on."


func _work_on() -> String:
	Run.life["overtime"] = true
	_is_free = true
	_reaction = "You skip lunch and stay at the door."
	return ""


# "Guten Tag, willkommen!" says two things, but it's still one customer. What fits counts,
# and after that the price.
func apply(changes: Array) -> Dictionary:
	_reaction = ""
	if not _is_serving():
		return super(changes)
	_reaction = _confusion()
	var fitting: Array = changes.filter(func(change: Dictionary) -> bool: return _fits(change["to"]))
	if fitting.is_empty():
		fitting = changes.filter(func(change: Dictionary) -> bool: return change["to"] == "price")
	return super((fitting if not fitting.is_empty() else changes).slice(0, 1))


# Someone who gets a wrong sentence walks on without paying.
func apply_mistake() -> Dictionary:
	_reaction = _confusion() if _is_serving() else "You stay where you are."
	return super()


func line(result: Dictionary, _had_mistake: bool) -> String:
	return result["refused"] if _reaction.is_empty() else _reaction


func finish_turn() -> void:
	var was_serving: bool = _is_serving()
	super()
	if Run.life["place"] == "work" and _is_serving():
		_next_person()
	elif was_serving:
		Run.life["person"] = {}
	Run.save()
	_draw_now()


func opening() -> String:
	if not _is_serving():
		return what_is_next()
	var starts: Dictionary = {
		"greeter": "You put on the red vest and stand at the door. Every customer needs the right words from you.",
		"guard": "You put on the cap and stand at the door. When someone does something wrong, you shout.",
		"cashier": "You sit down at the till. Every customer needs the right words from you.",
	}
	return "%s\n%s" % [starts[Run.life["job"]], what_is_next()]


func what_is_next() -> String:
	if _is_serving():
		var person: Dictionary = Run.life["person"]
		var text: String = person["scene"]
		return text % person["price"] if text.contains("%d") else text
	if _is_lunch():
		return "It's your lunch break. You can go to the cafeteria or keep working."
	return "Your shift is over. Where do you go?"


func read(sentence: String) -> Dictionary:
	if not _is_serving():
		return {}
	_said_number = _number_in(sentence)
	var known: Dictionary = PHRASES.duplicate()
	known["price"] = []
	for number: String in [str(_said_number)] + ([NUMBERS[_said_number]] if _said_number < NUMBERS.size() else []):
		for currency: String in CURRENCY:
			for phrase: String in PRICE_PHRASES:
				known["price"].append(phrase % ("%s %s" % [number, currency]))
	var offered: Array = choices()["customer"]
	for said: String in known:
		if not said in offered:
			continue
		for phrase: String in known[said]:
			match compare(sentence, phrase):
				"same":
					return _read_as("customer", said)
				"case":
					return _read_as("customer", said, phrase + ("." if said == "price" else "!"), CAPITALS)
	return {}


# The number in front of "Dollar", or else the last one in the sentence.
func _number_in(sentence: String) -> int:
	var number: int = 0
	for word: String in _bare(sentence.replace("$", " ")).to_lower().split(" ", false):
		if number > 0 and word in ["dollar", "ausdollar"]:
			break
		if word.is_valid_int():
			number = word.to_int()
		elif word in NUMBERS:
			number = NUMBERS.find(word)
	return number


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	lines.append("The player is at work, at the door of the supermarket.")
	if _is_serving() and Run.life["person"]["kind"] == "pays":
		lines.append("The customer has put everything on the till and waits for the player to say a price.")
	else:
		lines.append(what_is_next())
	return lines


func draw() -> void:
	$Heimatlos.texture = guard if Run.life["job"] == "guard" else greeter
	$Heimatlos.position.y = 77 - $Heimatlos.texture.get_height()
	$Till.visible = Run.life["job"] == "cashier"
	$Customer.visible = _is_serving() and not Run.life["person"].is_empty()
	if $Customer.visible:
		$Customer.dress("side", Run.life["person"]["look"], Run.life["person"].get("wears", []))
