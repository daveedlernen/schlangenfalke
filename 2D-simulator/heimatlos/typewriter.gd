extends Node
# The noise on every key when you type in a life. You pick which one from the Menu, see
# typewriter_page.gd.
#
# Each one is a folder in sounds/typewriter/ with five clacks that differ a little, so
# that fast typing doesn't sound like one sound on repeat.

# From dull to bright.
const NAMES: Dictionary = {
	"pillow": "Pillow",
	"house_slippers": "House slippers",
	"office_typewriter": "Office typewriter",
	"cornflakes": "Cornflakes",
	"rattletrap": "Rattletrap",
	"candlelight": "Candlelight",
	"deep_pixel": "Deep pixel",
	"gravel": "Gravel",
	"lamplight": "Lamplight",
	"daybreak": "Daybreak",
	"travel_typewriter": "Travel typewriter",
	"touch_of_bright": "A touch of bright",
	"eggshells": "Eggshells",
	"half_and_half": "Half and half",
	"fresh_snow": "Fresh snow",
	"pebble": "Pebble",
	"sparks": "Sparks",
	"arcade": "Arcade",
}
const CLACKS: int = 5

# One for each clack, so that a fast one doesn't cut off the one before it.
var players: Array[AudioStreamPlayer] = []
var last: int = 0


func _ready() -> void:
	for i: int in CLACKS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
	use(Settings.typewriter)


func use(typewriter: String) -> void:
	for i: int in CLACKS:
		players[i].stream = load("res://heimatlos/sounds/typewriter/%s/%d.wav" % [typewriter, i + 1])


# Never the same one twice in a row.
func clack() -> void:
	last = (last + randi_range(1, CLACKS - 1)) % CLACKS
	players[last].play()


func listen_to(box: LineEdit) -> void:
	box.text_changed.connect(func(_text: String) -> void: clack())
	box.text_submitted.connect(func(_text: String) -> void: clack())
