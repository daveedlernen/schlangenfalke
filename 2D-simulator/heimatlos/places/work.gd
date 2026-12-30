extends LifeScene
# Work at the supermarket, where every customer needs the right words from you. The greeter
# says hello and goodbye, the guard shouts, and the cashier also says you're welcome and
# prices. Whoever gets the right words pays, and then the next one comes.
#
# This is the door, for the guard and the cashier. What's different for the greeter is in
# greeter.gd.

# Who comes for each job. "expects" is what fits. "scene" is what you read when they come,
# with what they have on because of it. Everyone who leaves has a full shopping bag.
const PEOPLE: Dictionary = {
	"arrives": {
		"expects": ["hello", "good_morning", "good_day"],
		"scene": {
			"A customer comes in.": [],
			"An old man comes in.": ["flat_cap"],
			"A customer comes in and looks at you.": [],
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
		"scene": { "Someone lights a cigarette in the doorway.": ["beanie"], "A man walks in with a cigarette.": [] },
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
# What a text can call someone, and who that is. Everyone else can be anybody.
const WHO: Dictionary = { "man": "male", "boy": "male", "woman": "female" }
const COMING: Dictionary = {
	"greeter": ["arrives", "leaves"],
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
	"compliment": "a compliment about what the customer wears or carries, like \"Super Hut!\"",
	"you_are_welcome": "you're welcome, like \"Bitte schön\", \"Gern geschehen\" or \"Kein Problem\"",
	"price": "a price. \"number\" is what the player says, like 4 for \"Das macht vier Dollar\". Otherwise \"number\" is 0",
	"stop": "to stop, come back or pay first, like \"Halt!\", \"Stehen bleiben!\" or \"Sie haben nicht bezahlt!\"",
	"no_smoking": "not to smoke, or to put the cigarette out",
	"no_running": "not to run, or to slow down",
	"no_photos": "not to take photos, or to put the camera away",
	"no_touching": "not to touch it, or to keep the hands off",
}
# What the list has for each job. At the door it has everything your job says, whoever is
# in front of you.
const SAYS: Dictionary = {
	"greeter": ["Say hello", "Say goodbye"],
	"guard": [
		"Tell them to stop", "Tell them not to smoke", "Tell them not to run",
		"Tell them not to take photos", "Tell them not to touch that",
	],
	"cashier": ["Say hello", "Say the price", "Say goodbye", "Say you're welcome"],
}
const PHRASES: Dictionary = {
	"Say hello": ["Guten Tag!", "Hallo!", "Herzlich willkommen!"],
	"Say the price": ["Das macht … Dollar.", "… Dollar, bitte."],
	"Say goodbye": ["Auf Wiedersehen!", "Tschüss!", "Schönen Tag noch!"],
	"Say you're welcome": ["Bitte schön!", "Gern geschehen!", "Kein Problem!"],
	"Tell them to stop": ["Halt!", "Stehen bleiben!"],
	"Tell them not to smoke": ["Nicht rauchen!", "Rauchen verboten!", "Machen Sie die Zigarette aus!"],
	"Tell them not to run": ["Nicht rennen!", "Bitte nicht rennen!"],
	"Tell them not to take photos": ["Keine Fotos!", "Nicht fotografieren!"],
	"Tell them not to touch that": ["Nicht anfassen!", "Finger weg!"],
}

# The parts of the door that are always on the screen.
const DOOR_ON_WIDE: Rect2 = Rect2(-15, 2, 108, 78)
const DOOR_ON_PHONE: Rect2 = Rect2(0, 0, 78, 80)

# What Settings.tips has for your very first lunch break, see _has_to_eat().
const TIP: String = "lunch"

@export var greeter: Texture2D
@export var guard: Texture2D

# How the last customer reacted.
var _reaction: String = ""
var _was_right: bool = false
# The price you just said.
var _said_price: int = 0


func _init() -> void:
	super()
	view_wide = DOOR_ON_WIDE
	view_tall = DOOR_ON_PHONE


func _ready() -> void:
	super()
	hints = "The player works at the door of a supermarket and says something to the customer in front of them."
	tells_numbers = Run.life["job"] == "cashier" and _is_serving()
	if _is_serving():
		_get_ready()


# Someone is already in front of you when you get there.
func _get_ready() -> void:
	if Run.life["person"].is_empty():
		_next_person()
		_draw_now()


func _is_serving() -> bool:
	var life: Dictionary = Run.life
	return life["block"] == Run.MIDDAY and (life["overtime"] or Run.sentences_left() > Run.LUNCH_SENTENCES)


func _is_lunch() -> bool:
	return Run.life["block"] == Run.MIDDAY and not _is_serving() and not Run.has_second_shift()


# On your first day, your first lunch break is a tutorial: the time stands still until you go to
# the cafeteria, and you can't do anything else.
func _has_to_eat() -> bool:
	return _is_lunch() and Run.life["day"] == 1 and Run.needs_tip(TIP)


func tip() -> Dictionary:
	if not _has_to_eat():
		return {}
	return { "text": "Remember, the phrasebook shows you where you can go and what you can do there.", "says": "" }


# Which of the PEOPLE can come right now.
func _coming() -> Array:
	return COMING[Run.life["job"]]


# Only the ones who come in or pay can come twice in a row.
func _coming_after(before: String) -> Array:
	return _coming().filter(func(kind: String) -> bool: return kind in ["arrives", "pays"] or kind != before)


# What you can read when one of them comes, and who that is, see roll() in person.gd.

func _texts(kind: String) -> Array:
	return PEOPLE[kind]["scene"].keys()


func _roll(kind: String, scene: String) -> Dictionary:
	return Person.roll(PEOPLE[kind]["scene"][scene], who_is(scene))


func _next_person() -> void:
	var before: Dictionary = Run.life["person"]
	var looks: Array = Person.COATS.filter(func(look: String) -> bool: return look != before.get("look"))
	var kind: String = _coming_after(before.get("kind", "")).pick_random()
	var texts: Array = _texts(kind)
	var scenes: Array = texts.filter(func(text: String) -> bool:
		return text != before.get("scene") or texts.size() == 1)
	var scene: String = scenes.pick_random()
	Run.life["person"] = _roll(kind, scene)
	Run.life["person"].merge({
		"kind": kind, "look": looks.pick_random(), "scene": scene, "price": randi_range(3, 20),
	})


# Whether whoever is in front of you is still there for your next sentence.
func _stays() -> bool:
	return false


# "male" for "An old man comes in.", or "" if the text doesn't say.
static func who_is(scene: String) -> String:
	for word: String in scene.split(" "):
		if WHO.has(word):
			return WHO[word]
	return ""


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_serving():
		for said: String in _words():
			result.append(_deed("customer", said, "the player tells the customer " + MEANS[said], _say.bind(said)))
		return result
	if _has_to_eat():
		return _going_to(["cafeteria"])
	if _is_lunch() and Run.has_overtime:
		result.append(_deed("player", "works_on", "the player keeps working or works through lunch", _work_on))
	result.append_array(_going_to(["cafeteria", "store", "interview", "home"]))
	return result


func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _is_serving():
		for phrase_name: String in SAYS[Run.life["job"]]:
			result.append(_phrase(phrase_name, PHRASES[phrase_name]))
		return result
	if _has_to_eat():
		return _phrases_for_going_to(["cafeteria"])
	if _is_lunch() and Run.has_overtime:
		result.append(_phrase("Keep working", ["Ich arbeite weiter.", "Ich mache keine Pause."], "Until 14:00"))
	result.append_array(_phrases_for_going_to(["cafeteria", "store", "interview", "home"]))
	return result


# What the LLM can tell apart, from MEANS.
func _words() -> Array:
	if Run.life["job"] == "cashier":
		return GREETINGS + ["price"]
	return WARNINGS if Run.life["job"] == "guard" else GREETINGS


# What's right for the customer in front of you, from MEANS.
func right_words() -> Array:
	return PEOPLE[Run.life["person"]["kind"]]["expects"]


func _say(said: String) -> String:
	var person: Dictionary = Run.life["person"]
	if _fits(said):
		Run.earn(_extra_for(said))
		_was_right = true
		_reaction = PEOPLE[person["kind"]]["thanks"].pick_random()
	elif said in ["good_morning", "good_evening"] and person["kind"] == "arrives":
		_reaction = "The customer looks at the clock. It's %s." % Run.clock()
	elif said == "price" and person["kind"] == "pays":
		_reaction = "The customer looks at the $%d on the till and shakes their head." % person["price"]
	else:
		_reaction = _confusion()
	return ""


# What the customer pays on top of your wage.
func _extra_for(_said: String) -> int:
	return 0


func _fits(said: String) -> bool:
	var person: Dictionary = Run.life["person"]
	if said == "good_morning" and Run.clock() >= "12:00":
		return false
	if said == "price" and _said_price != person["price"]:
		return false
	return said in right_words()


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
	if _has_to_eat():
		var result: Dictionary = super(changes)
		if Run.life["place"] == "work":
			return apply_mistake()
		Run.drop_tip(TIP)
		return result
	if not _is_serving():
		return super(changes)
	_reaction = _confusion()
	_was_right = false
	for change: Dictionary in changes:
		if change["to"] == "price":
			_said_price = int(change.get("number", 0))
	var fitting: Array = changes.filter(func(change: Dictionary) -> bool: return _fits(change["to"]))
	if fitting.is_empty():
		fitting = changes.filter(func(change: Dictionary) -> bool: return change["to"] == "price")
	return super((fitting if not fitting.is_empty() else changes).slice(0, 1))


# Someone who gets a wrong sentence walks on without paying.
func apply_mistake() -> Dictionary:
	_reaction = _confusion() if _is_serving() else "You stay where you are."
	if _has_to_eat():
		_reaction = what_is_next()
		_is_free = true
	return super()


func line(result: Dictionary, _had_mistake: bool) -> String:
	return result["refused"] if _reaction.is_empty() else _reaction


# A shift is a number of customers, also with a schedule. The greeter has a timer instead.
func takes_time() -> bool:
	return super() or _is_serving()


func finish_turn() -> void:
	var was_serving: bool = _is_serving()
	super()
	if Run.life["place"] == "work" and _is_serving():
		if not _stays():
			_next_person()
	elif was_serving:
		Run.life["person"] = {}
	Run.save()
	_draw_now()


func opening() -> String:
	if not _is_serving():
		return what_is_next()
	var starts: Dictionary = {
		"guard": "You put on the cap and stand at the door. When someone does something wrong, you shout.",
		"cashier": "You sit down at the till. Every customer needs the right words from you.",
	}
	return "%s\n%s" % [starts[Run.life["job"]], what_is_next()]


func what_is_next() -> String:
	if _is_serving():
		var person: Dictionary = Run.life["person"]
		var text: String = person["scene"]
		return text % person["price"] if text.contains("%d") else text
	if _is_lunch() and Run.has_overtime and not _has_to_eat():
		return "It's your lunch break. You can go to the cafeteria or keep working."
	if Run.life["day"] == 1 and _is_lunch():
		return "Time to go to the cafeteria."
	if Run.life["day"] == 1 and Run.has_second_shift():
		return "Time to go shopping."
	return "Where do you go?"


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	if _is_serving():
		# The first line has the time, and then "Guten Morgen!" at 10:00 is a mistake for the
		# LLM. The customers look at the clock themselves, see _fits().
		lines.remove_at(0)
	lines.append("The player is at work, at the door of the supermarket.")
	if _is_serving() and Run.life["person"]["kind"] == "pays":
		lines.append("The customer has put everything on the till and waits for the player to say a price.")
	else:
		if not _is_serving():
			lines.append("The player's shift is over.")
		lines.append(what_is_next())
	return lines


func draw() -> void:
	$Heimatlos.texture = guard if Run.life["job"] == "guard" else greeter
	$Heimatlos.position.y = 77 - $Heimatlos.texture.get_height()
	$Till.visible = Run.life["job"] == "cashier"
	$Customer.visible = _is_serving() and not Run.life["person"].is_empty()
	if $Customer.visible:
		$Customer.dress(Run.life["person"]["look"], Run.life["person"].get("wears", []))
