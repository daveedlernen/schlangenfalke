extends BaseScene
# The kitchen with the cat, the fridge, the sink and the apple.

@export var cat_awake: Texture2D
@export var cat_asleep: Texture2D
# In the sink and in the fridge the cat is smaller, so it fits.
@export var small_awake: Texture2D
@export var small_wet: Texture2D
@export var small_asleep: Texture2D
@export var small_dead: Texture2D
@export var sink_asleep: Texture2D
@export var fridge_open: Texture2D
@export var fridge_closed: Texture2D
@export var water: Texture2D
@export var water_on_cat: Texture2D

# How often the fridge was closed with the cat inside.
var times_shut: int = 0


func _init() -> void:
	start = {
		"cat": { "location": "floor", "state": "awake", "fur": "dry" },
		"fridge": { "state": "closed" },
		"water": { "state": "off" },
		"apple": { "location": "fridge" },
	}
	states = {
		"cat": { "state": ["awake", "asleep", "dead"], "fur": ["dry", "wet"] },
		"fridge": { "state": ["open", "closed"] },
		"water": { "state": ["running", "off"] },
	}
	only_rules = ["dead", "dry", "wet"]
	unsaid = ["dry"]
	words = {
		"floor": "on the floor",
		"counter": "on the counter",
		"sink": "in the sink",
		"fridge": "in the fridge",
		"awake": "awake",
		"asleep": "asleep",
		"dead": "dead",
		"dead to awake": "alive again",
		"awake to awake": "alive",
		"dry": "dry",
		"wet": "wet",
		"open": "open",
		"closed": "closed",
		"running": "running",
		"off": "off",
	}
	hints = "There's only one door, the fridge's. If the door opens or closes, the node is fridge. What gets out of the fridge ends up on the floor."
	rules = [
		{
			"node": "cat", "to": ["floor", "counter", "sink"],
			"only_if": [_cat_is_not_shut_in, _cat_is_awake],
			"then": _cat_gets_wet_or_dry,
		},
		{
			"node": "cat", "to": ["fridge"],
			"only_if": [_cat_is_awake, _fridge_is_open],
			"then": _cat_gets_wet_or_dry,
		},
		{
			"node": "cat", "to": ["asleep"],
			"only_if": [_cat_is_alive, _cat_is_dry],
		},
		{
			"node": "cat", "to": ["awake"],
			"only_if": [_cat_is_alive],
		},
		{
			"node": "water", "to": ["running", "off"],
			"then": _cat_gets_wet_or_dry,
		},
		{ "node": "fridge", "to": ["open"] },
		{
			"node": "fridge", "to": ["closed"],
			"then": _cat_is_shut_in,
		},
		{
			"node": "apple", "to": ["floor"],
			"only_if": [_cat_is_not_shut_in, _cat_is_awake, _cat_is_in_fridge],
		},
		{
			"node": "apple", "to": ["fridge"],
			"only_if": [_never],
		},
	]


func picture_of(node: String) -> Texture2D:
	var cat: Dictionary = now["cat"]
	match node:
		"cat":
			if cat["state"] == "dead":
				return small_dead
			if cat["location"] == "sink":
				if cat["fur"] == "wet":
					return small_wet
				return small_awake if cat["state"] == "awake" else sink_asleep
			if cat["location"] == "fridge":
				return small_awake if cat["state"] == "awake" else small_asleep
			return cat_awake if cat["state"] == "awake" else cat_asleep
		"fridge":
			return fridge_open if now["fridge"]["state"] == "open" else fridge_closed
		"water":
			if now["water"]["state"] == "off":
				return null
			return water_on_cat if cat["location"] == "sink" else water
	return super(node)


# With the door closed on the cat, nobody finds out how it is until it opens.
func hidden_by(node: String, kind: String) -> String:
	if node == "cat" and kind == "state" and _is_shut_in():
		return "The fridge is closed, so nobody knows how the cat is."
	return ""


func _is_shut_in() -> bool:
	return now["cat"]["location"] == "fridge" and now["fridge"]["state"] == "closed"


# Conditions

# This one goes before _cat_is_awake, which would give away how the cat is.
func _cat_is_not_shut_in() -> String:
	return "The fridge is closed, and the cat is inside." if _is_shut_in() else ""


func _cat_is_alive() -> String:
	return "The cat is dead." if now["cat"]["state"] == "dead" else ""


func _cat_is_awake() -> String:
	if now["cat"]["state"] == "asleep":
		return "The cat is asleep. It has to wake up first."
	return _cat_is_alive()


func _cat_is_dry() -> String:
	return "" if now["cat"]["fur"] == "dry" else "The cat can't sleep under running water."


func _fridge_is_open() -> String:
	return "" if now["fridge"]["state"] == "open" else "The fridge is closed."


func _cat_is_in_fridge() -> String:
	return "" if now["cat"]["location"] == "fridge" else "The cat isn't in the fridge, so it can't reach the apple."


func _never() -> String:
	return "The apple can't go back in the fridge."


# Outcomes

# Only the sink with the water running makes the cat wet, and that wakes it up.
func _cat_gets_wet_or_dry() -> Array:
	var under_water: bool = now["cat"]["location"] == "sink" and now["water"]["state"] == "running"
	if under_water and now["cat"]["fur"] == "dry":
		if now["cat"]["state"] == "asleep":
			return [["cat", "wet"], ["cat", "awake"]]
		return [["cat", "wet"]]
	if not under_water and now["cat"]["fur"] == "wet":
		return [["cat", "dry"]]
	return []


# Schrödinger's cat. The first time the door closes on the cat, it dies. The
# second time it comes back to life. After that it's a coin toss.
func _cat_is_shut_in() -> Array:
	if not _is_shut_in():
		return []
	times_shut += 1
	var lives: bool = times_shut == 2 or (times_shut > 2 and randi() % 2 == 0)
	if not lives:
		return [["cat", "dead"]]
	# If it was only asleep, it stays asleep.
	return [["cat", "awake"]] if now["cat"]["state"] == "dead" else []
