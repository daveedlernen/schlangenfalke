class_name Rules
# The rules for the greeter. They get harder from level 1 to level 4:
#   1  hello to everyone who comes in
#   2  and goodbye to everyone who leaves
#   3  and "Super, Hut!" for whoever wears a hat, coming in or leaving
#   4  and "nice" with its name for whoever wears one certain thing, like "Schöne Brille!"
# Any hello and any goodbye is right. Only what the rules put in quotes has to be said in
# those words.
#
# Which thing that is, is by chance, and it stays the same for a whole life, see roll(). So
# this file has no rules for a life itself. Run.life["rules"] has them.

const LAST_LEVEL: int = 4
# The levels of your first shifts. A shift with two of them has one for each half, and between
# them the time stands still while you read the new rule. Every shift after these has the last
# level all the way through.
const SHIFTS: Array[Array] = [[1, 2], [3, 4]]
# From this level on, it matters what someone wears.
const FIRST_WITH_THINGS: int = 3
# And from this one on, there's also the one thing.
const FIRST_WITH_ITEM: int = 4
# "nice" for each gender.
const NICE: Dictionary = { "der": "Schöner", "die": "Schöne", "das": "Schönes", "plural": "Schöne" }
# The one thing can be worn here. Not what's in the hand, because everyone who leaves has a
# full bag in their arms.
const ITEM_ROWS: Array[String] = ["head", "eyes", "neck"]


# Caps count as hats. Helmets, headscarves and what's only in someone's hair don't.
const HATS: Array[String] = [
	"beanie", "baseball_cap", "beret", "fur_hat", "straw_hat", "sun_hat", "bowler", "flat_cap",
	"cowboy_hat", "party_hat", "chef_hat", "top_hat", "tirol_hat",
]
# What the rulebook shows for all of them.
const HAT_PICTURE: String = "straw_hat"
const SUPER: String = "Super, Hut!"


# The rules for a new life. No gender is special: first the gender of the one thing is picked,
# each as likely as the others, and then the thing. Other versions of the greeter look for
# "things".
static func roll() -> Dictionary:
	var gender: String = NICE.keys().pick_random()
	var item: String = Person.THINGS.keys().filter(func(thing: String) -> bool:
		var about: Dictionary = Person.THINGS[thing]
		return about["article"] == gender and about["row"] in ITEM_ROWS and not thing in HATS).pick_random()
	return { "things": [HAT_PICTURE], "item": item }


# Where you are

static func level() -> int:
	if not has_new_rules():
		return LAST_LEVEL
	var levels: Array = SHIFTS[Run.life["shifts"] - 1]
	return levels[-1] if Run.life["used"] >= steps_in_half() else levels[0]


# Whether this shift has something new.
static func has_new_rules() -> bool:
	return Run.life["shifts"] <= SHIFTS.size()


# Whether the break is still ahead of you.
static func is_before_break() -> bool:
	return has_new_rules() and SHIFTS[Run.life["shifts"] - 1].size() > 1 and Run.life["used"] < steps_in_half()


# A shift is as long as this many sentences somewhere else, see run.gd. This is half of it.
static func steps_in_half() -> int:
	return (Run.SENTENCES - Run.LUNCH_SENTENCES) / 2


static func has_things() -> bool:
	return level() >= FIRST_WITH_THINGS


static func has_hat(person: Dictionary) -> bool:
	return person.get("wears", []).any(func(thing: String) -> bool: return thing in HATS)


static func has_item() -> bool:
	return level() >= FIRST_WITH_ITEM


static func item() -> String:
	return Run.life["rules"]["item"]


static func item_phrase() -> String:
	return nice(item())[0]


# "Schöner Schal!", and both ways for something like "der/das Kaugummi".
static func nice(thing: String) -> PackedStringArray:
	var about: Dictionary = Person.THINGS[thing]
	var result: PackedStringArray = []
	for article: String in about["article"].split("/"):
		result.append("%s %s!" % [NICE[article], about["noun"]])
	return result


# The words someone has to hear exactly, or "" if any hello or goodbye will do.
static func phrase_for(person: Dictionary) -> String:
	if has_things() and has_hat(person):
		return SUPER
	if has_item() and item() in person.get("wears", []):
		return item_phrase()
	return ""


# Whether a sentence is those words and nothing more.
static func says(sentence: String, phrase: String) -> bool:
	return _letters(phrase) == _letters(sentence)


# Just the words, in lowercase. The voice input writes its own punctuation.
static func _letters(sentence: String) -> String:
	for mark: String in [",", ".", "!", "?"]:
		sentence = sentence.replace(mark, " ")
	return " ".join(sentence.to_lower().split(" ", false))


# The rulebook, as a list of parts: { "title", "rules" }. Each rule has:
#   number    the one after the §
#   picture   something to wear, or "arrives" or "leaves" for everyone who does that
#   text      what to do or to say
#   detail    who that's for, or ""
static func rulebook() -> Array[Dictionary]:
	var rules: Array = [
		_rule("arrives", "Say hello to everyone who comes in."),
		_rule("leaves", "Say goodbye to everyone who leaves."),
	]
	if has_things():
		rules.append(_rule(HAT_PICTURE, SUPER, "Any hat"))
	if has_item():
		rules.append(_rule(item(), item_phrase(), Person.THINGS[item()]["noun"]))
	rules = rules.slice(0, level())
	for i: int in rules.size():
		rules[i]["number"] = i + 1
	return [{ "title": "", "rules": rules }]


static func _rule(picture: String, text: String, detail: String = "") -> Dictionary:
	return { "picture": picture, "text": text, "detail": detail }
