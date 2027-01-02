class_name Rules
# The rules for the greeter. They get harder from level 1 to level 4:
#   1  hello to everyone who comes in
#   2  and goodbye to everyone who leaves
#   3  and extra money for a compliment for whoever wears a hat, coming in or leaving, like "Super Hut!"
#   4  and for whoever wears one certain thing, like "Schöner Rucksack!"
# Any hello and any goodbye is right, whatever someone wears. A compliment has to be one of the
# ways() to say it or one of your own that names the thing, see names_thing_of(), alone or with a hello
# or a goodbye. No rule says so, but any other nice word is as good as a hello.
#
# Which thing that is, is by chance, and it stays the same for a whole life, see roll(). So
# this file has no rules for a life itself. Run.life["rules"] has them.

const LAST_LEVEL: int = 4
# Up to this level the timer only has half as long.
const LAST_SHORT_LEVEL: int = 2
# The levels of your first shifts. A shift with two of them has one for each half, and between
# them the time stands still while you read the new rule. Every shift after these has the last
# level all the way through.
const SHIFTS: Array[Array] = [[1, 2], [3, 4]]
# From this level on, there's extra money for what someone wears.
const FIRST_WITH_THINGS: int = 3
# And from this one on, there's also the one thing.
const FIRST_WITH_ITEM: int = 4

# What the greeter's customers wear: hats, the things that can be the one thing, and what no rule
# ever asks about. Nobody has two things from the same row, see THINGS in person.gd. Only the earrings
# go with anything, also with a hat.
const HATS: Array[String] = ["baseball_cap", "beret", "bowler", "flat_cap"]
const ITEMS: Array[String] = ["backpack", "handbag", "skateboard"]
const BACKGROUND: Array[String] = [
	"round_glasses", "choker", "tie", "neckerchief", "hair_bow", "flower", "headscarf", "headband",
]
const WITH_ANYTHING: String = "earrings"
# What the rulebook shows for all hats.
const HAT_PICTURE: String = "bowler"

# The compliments. The first one is the one you learn first, see tutorial().
const HAT_WAYS: Array[String] = ["Super Hut!", "Ich liebe deinen Hut!", "Toller Hut!"]
const ITEM_WAYS: Dictionary = {
	"der": ["Schöner %s!", "Toller %s!", "Ich liebe deinen %s!"],
	"die": ["Schöne %s!", "Tolle %s!", "Ich liebe deine %s!"],
	"das": ["Schönes %s!", "Tolles %s!", "Ich liebe dein %s!"],
}
# What you can call everything a customer can have in a compliment of your own. A longer word for it ends
# like this too, like "Baskenmütze" or "Handtasche".
const NAMES: Dictionary = {
	# There can be extra money for these.
	"hat": ["Hut", "Mütze", "Kappe", "Cap", "Barett", "Melone"], "backpack": ["Rucksack"], "handbag": ["Tasche"], "skateboard": ["Board"],
	# And never for these.
	"round_glasses": ["Brille"], "choker": ["Choker", "Halsband", "Kette"], "tie": ["Krawatte", "Schlips"],
	"neckerchief": ["Tuch", "Schal"], "hair_bow": ["Schleife"], "flower": ["Blume"], "headscarf": ["Tuch"],
	"headband": ["Stirnband", "Haarband"], "earrings": ["Ohrringe", "Ohrringen", "Ohrring"],
	"shopping_bag": ["Tasche", "Tüte", "Beutel"],
}

# What you read in a tutorial if you know some German.
const YOUR_OWN_WAY: String = "Check the phrasebook for suggestions, but try saying it your own way!"
const MORE_SUGGESTIONS: String = "Check the phrasebook for more suggestions."
# And what everyone reads.
const HELLO: String = "A customer is coming in, greet them by saying hello."
const GOODBYE: String = "A customer is leaving, say goodbye to them."
const TIMER: Dictionary = {
	"text": "You have 30 seconds to say hello to as many customers as you can.", "says": "", "needs": "next",
}


# The rules for a new life. No gender is special: first the gender of the one thing is picked,
# each as likely as the others, and then the thing. Other versions of the greeter look for
# "things".
static func roll() -> Dictionary:
	var gender: String = ITEM_WAYS.keys().pick_random()
	var item: String = ITEMS.filter(func(thing: String) -> bool:
		return Person.THINGS[thing]["article"] == gender).pick_random()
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


static func steps_in_half() -> int:
	return Run.SHIFT_STEPS / 2


static func has_things() -> bool:
	return level() >= FIRST_WITH_THINGS


static func has_hat(person: Dictionary) -> bool:
	return person.get("wears", []).any(func(thing: String) -> bool: return thing in HATS)


static func has_item() -> bool:
	return level() >= FIRST_WITH_ITEM


static func item() -> String:
	return Run.life["rules"]["item"]


# How to compliment a hat or one of the ITEMS.
static func ways(thing: String) -> Array:
	if thing in HATS:
		return HAT_WAYS
	var about: Dictionary = Person.THINGS[thing]
	return ITEM_WAYS[about["article"]].map(func(way: String) -> String: return way % about["noun"])


# Every compliment there is, also the ones that nobody pays extra for in this life.
static func all_ways() -> Array:
	var result: Array = HAT_WAYS.duplicate()
	for thing: String in ITEMS:
		result.append_array(ways(thing))
	return result


# The compliments that someone pays extra for, or none.
static func ways_for(person: Dictionary) -> Array:
	if has_things() and has_hat(person):
		return HAT_WAYS
	if has_item() and item() in person.get("wears", []):
		return ways(item())
	return []


# Whether a sentence names what someone pays extra for, like "Dein Hut ist schön!"
static func names_thing_of(person: Dictionary, sentence: String) -> bool:
	return not ways_for(person).is_empty() and _names(sentence, "hat" if has_hat(person) else item())


# Whether a sentence is about something that a customer can have, but this one doesn't.
static func names_something_else(person: Dictionary, sentence: String) -> bool:
	var has: Array = person.get("wears", []).map(func(thing: String) -> String: return "hat" if thing in HATS else thing)
	var named: Array = NAMES.keys().filter(func(thing: String) -> bool: return _names(sentence, thing))
	return not named.is_empty() and not named.any(func(thing: String) -> bool: return thing in has)


# "thing" is one of NAMES.
static func _names(sentence: String, thing: String) -> bool:
	return Array(_letters(sentence).split(" ")).any(func(word: String) -> bool:
		return NAMES[thing].any(func(ending: String) -> bool: return word.ends_with(_letters(ending))))


# Whether a sentence is one of these phrases and nothing more.
static func says(sentence: String, phrases: Array) -> bool:
	return phrases.any(func(phrase: String) -> bool: return _letters(phrase) == _letters(sentence))


# Whether one of these phrases is somewhere in a sentence.
static func has_one_of(sentence: String, phrases: Array) -> bool:
	return phrases.any(func(phrase: String) -> bool:
		return (" %s " % _letters(phrase)) in (" %s " % _letters(sentence)))


# Whether a sentence is only these phrases, in any order.
static func is_made_of(sentence: String, phrases: Array) -> bool:
	var rest: String = _letters(sentence)
	for phrase: String in phrases:
		rest = rest.replace(_letters(phrase), "")
	return rest.strip_edges().is_empty()


# The same sentence with a "!" at the end of everything that has one of these phrases in it, like
# "Hallo! Super Hut!" for "Hallo. Super Hut" A "?" only stays if it isn't right after one of them.
static func as_exclamations(sentence: String, phrases: Array) -> String:
	var result: String = ""
	for part: RegExMatch in RegEx.create_from_string("[^.!?…]+[.!?…]*").search_all(sentence):
		var words: String = part.get_string().rstrip(".!?… ")
		var ends_with_one: bool = phrases.any(func(phrase: String) -> bool:
			return (" " + _letters(result + words)).ends_with(" " + _letters(phrase)))
		var is_exclamation: bool = ends_with_one or has_one_of(words, phrases) and not "?" in part.get_string()
		result += words.rstrip(",") + "!" if is_exclamation else part.get_string()
	return result


# Just the words, in lowercase. The voice input writes its own punctuation. Not everyone has an
# "ü" to type, and "Tschüs" is right too.
static func _letters(sentence: String) -> String:
	for mark: String in [",", ".", "!", "?"]:
		sentence = sentence.replace(mark, " ")
	sentence = sentence.to_lower()
	for letter: Array in [["ä", "ae"], ["ö", "oe"], ["ü", "ue"], ["ß", "ss"]]:
		sentence = sentence.replace(letter[0], letter[1])
	return " ".join(Array(sentence.split(" ", false)).map(func(word: String) -> String:
		return "tschuess" if word == "tschues" else word))


# What you learn on a level, with one customer after the other. Until it's over there's no timer,
# and everyone who comes is someone the new rule is about. For each customer there's a tip, see
# tip() in places/life_scene.gd. It can also have the "phrase" that's marked in the list, and what you
# read "after" you've looked up a phrase there: { "phrase", "says" }.
static func tutorial() -> Array[Dictionary]:
	return _tutorial_with_german() if Run.knows_german() else _tutorial_without_german()


# You read off everything you say for the first time.
static func _tutorial_without_german() -> Array[Dictionary]:
	match level():
		1:
			return [
				_greet(HELLO, { "phrase": "Say hello", "says": "Guten Tag!" }),
				_look_up("There are multiple ways to say hello, try them all!", "Say hello"),
				TIMER,
			]
		2:
			return [
				_greet(GOODBYE, { "phrase": "Say goodbye", "says": "Tschüss!" }),
				_look_up("There are multiple ways to say goodbye, try them all!", "Say goodbye"),
			]
		3:
			return [
				{ "text": "A hat pays $%d extra. Say:" % Run.EXTRA_WAGE, "says": HAT_WAYS[0] },
				{ "text": "Remember, you can find other ways to say it in the phrasebook.", "says": "" },
			]
	return [{ "text": "A %s pays $%d extra. Say:" % [Person.THINGS[item()]["noun"], Run.EXTRA_WAGE], "says": ways(item())[0] }]


# You only read what to do, and find the words yourself.
static func _tutorial_with_german() -> Array[Dictionary]:
	match level():
		1:
			return [_greet(HELLO), { "text": YOUR_OWN_WAY, "says": "" }, TIMER]
		2:
			return [_greet(GOODBYE), { "text": MORE_SUGGESTIONS, "says": "" }]
		3:
			return [_compliment("hat"), { "text": MORE_SUGGESTIONS, "says": "" }]
	return [_compliment(item())]


static func _greet(text: String, after: Dictionary = {}) -> Dictionary:
	return { "text": text, "says": "", "needs": "answer", "after": after }


static func _look_up(text: String, phrase: String) -> Dictionary:
	return { "text": text, "says": "", "needs": "phrases", "phrase": phrase, "stays": true }


static func _compliment(thing: String) -> Dictionary:
	return { "text": "A %s pays $%d extra. Say something nice about it." % [thing, Run.EXTRA_WAGE], "says": "", "needs": "answer" }


# The rulebook, as a list of parts: { "title", "rules" }. Each rule has:
#   number    the one after the §
#   picture   something to wear, or "arrives" or "leaves" for everyone who does that
#   text      what to do or to say
#   detail    the words for that, or ""
static func rulebook() -> Array[Dictionary]:
	var rules: Array = [
		_rule("arrives", "Greet everyone who comes in."),
		_rule("leaves", "Say farewell to everyone who leaves."),
	]
	if has_things():
		rules.append(_rule(HAT_PICTURE, "Compliment people on their hat for $%d extra." % Run.EXTRA_WAGE, _words_for(HAT_WAYS)))
	if has_item():
		rules.append(_rule(item(), "Compliment people on their %s for $%d extra." % [Person.THINGS[item()]["noun"], Run.EXTRA_WAGE], _words_for(ways(item()))))
	rules = rules.slice(0, level())
	for i: int in rules.size():
		rules[i]["number"] = i + 1
	return [{ "title": "", "rules": rules }]


# If you know some German, you find the words yourself.
static func _words_for(compliments: Array) -> String:
	return "" if Run.knows_german() else compliments[0]


static func _rule(picture: String, text: String, detail: String = "") -> Dictionary:
	return { "picture": picture, "text": text, "detail": detail }
