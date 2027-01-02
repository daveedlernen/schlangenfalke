extends "res://heimatlos/places/work.gd"
# The waiter's work, in a restaurant with a few tables and a kitchen. German is the controls: you say where
# you're going, and then Heimatlos is there. You can't tap a table.
#
# Any way of saying it is right, also a short one like "Tisch links!" With more than one place in a
# sentence, Heimatlos goes to all of them, one after the other. A mistake doesn't stop you, but you also
# read the correction. Only another language does, see counts_with_mistake().
#
# For now that's all there is. Nobody comes in, and the shift doesn't end.

# Where you can go. For another table, add it here:
#   table   where it stands in the picture: the middle of its feet. The kitchen doesn't have one
#   name    what the list calls it
#   line    what you read once you're there
#   says    how the list says that you go there
#   also    other ways to say it, as examples for the LLM and for the speech model
const PLACES: Dictionary = {
	"table_left": {
		"table": Vector2(15, 81),
		"name": "the table on the left",
		"line": "You're at the table on the left.",
		"says": ["Ich gehe zum Tisch links."],
		"also": ["Tisch links", "der linke Tisch", "der erste Tisch", "Tisch eins"],
	},
	"table_middle": {
		"table": Vector2(51, 81),
		"name": "the table in the middle",
		"line": "You're at the table in the middle.",
		"says": ["Ich gehe zum Tisch in der Mitte."],
		"also": ["Tisch in der Mitte", "der mittlere Tisch", "der zweite Tisch", "Tisch zwei"],
	},
	"table_right": {
		"table": Vector2(87, 81),
		"name": "the table on the right",
		"line": "You're at the table on the right.",
		"says": ["Ich gehe zum Tisch rechts."],
		"also": ["Tisch rechts", "der rechte Tisch", "der dritte Tisch", "Tisch drei"],
	},
	"kitchen": {
		"name": "the kitchen",
		"line": "You're in the kitchen.",
		"says": ["Ich gehe in die Küche."],
		"also": ["In die Küche", "Zur Küche", "Zurück zum Koch"],
	},
}
# From the feet of a table: where its chair stands, and where Heimatlos's picture starts next to it.
const TO_CHAIR: Vector2 = Vector2(0, -19)
const TO_HEIMATLOS: Vector2 = Vector2(-25, -37)
# The same for Heimatlos in the kitchen, but in the whole picture.
const IN_KITCHEN: Vector2 = Vector2(61, 24)
# Where Heimatlos is in that picture, without the shadow.
const HEIMATLOS: Rect2 = Rect2(2, 0, 13, 32)

# How much a word has to look like one in the correction to be German, from 0 to 1. "Kuche" is, and
# "kitchen" isn't.
const LOOKS_GERMAN: float = 0.5

@export var table: Texture2D
@export var chair: Texture2D
# What you hear on the way, the same as in the foyer.
@export var footstep_sounds: Array[AudioStream]

# Where you are, one of the PLACES.
var _at: String = "kitchen"


func _init() -> void:
	super()
	walls = "restaurant"
	hints = "The player gets around by saying where to go. Just the name of a place counts too, like \"Tisch links!\" or \"der erste Tisch\". With two places in one sentence, list both, in the order the player goes there."


func _ready() -> void:
	for place: Dictionary in PLACES.values():
		if place.has("table"):
			_stand($Tables, chair, place["table"] + TO_CHAIR)
			_stand($Tables, table, place["table"])
	super()


func opening() -> String:
	return "You tie on the brown apron. Say in German where you want to go."


func deeds() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for place: String in PLACES:
		var means: String = "the player goes to %s, also just \"%s\"" % [PLACES[place]["name"], "\", \"".join(PLACES[place]["also"])]
		result.append(_deed("player", "goes_to_" + place, means, _walk_to.bind(place)))
	return result


func phrases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for place: String in PLACES:
		result.append(_phrase("Go to " + PLACES[place]["name"], PLACES[place]["says"]))
	return result


func expected() -> PackedStringArray:
	var result: PackedStringArray = super()
	for place: Dictionary in PLACES.values():
		result.append_array(place["also"])
	return result


# If you're already there, you just stay, and the rest of the sentence still counts.
func _walk_to(place: String) -> String:
	if place != _at:
		_at = place
		_play_one_of(footstep_sounds, $FootstepSound)
	return ""


# The correction of a sentence in another language is a translation, so they hardly have a word in common.
func counts_with_mistake(sentence: String, correction: String) -> bool:
	var german: Array = Array(Rules._letters(correction).split(" "))
	var said: Array = Array(Rules._letters(sentence).split(" "))
	var in_german: Array = said.filter(func(word: String) -> bool:
		return german.any(func(other: String) -> bool: return word.similarity(other) >= LOOKS_GERMAN))
	return in_german.size() * 2 >= said.size()


func line(result: Dictionary, _had_mistake: bool) -> String:
	return "You stay where you are." if result.get("done", []).is_empty() else PLACES[_at]["line"]


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	lines.append("The player is at work in a restaurant. All the tables are in one row. The menu hangs on the wall behind the first one, and the last one is next to the kitchen.")
	lines.append(PLACES[_at]["line"].replace("You're", "The player is"))
	return lines


func has_speech_bubble() -> bool:
	return true


func where_you_are() -> Rect2:
	return Rect2(_heimatlos_at() + HEIMATLOS.position, HEIMATLOS.size)


func _heimatlos_at() -> Vector2:
	return PLACES[_at]["table"] + TO_HEIMATLOS if PLACES[_at].has("table") else IN_KITCHEN


func draw() -> void:
	$Heimatlos.frame = _eyes_column()
	$Heimatlos.position = _heimatlos_at()
