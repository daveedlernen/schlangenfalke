extends BaseScene
# The field with the cat on the left, the dog on the right and one apple.

@export var cat_awake: Texture2D
@export var cat_asleep: Texture2D
@export var dog_awake: Texture2D
@export var dog_asleep: Texture2D


func _init() -> void:
	start = {
		"cat": { "location": "left", "state": "awake" },
		"dog": { "location": "right", "state": "awake" },
		"apple": { "location": "with_cat" },
	}
	states = {
		"cat": { "state": ["awake", "asleep"] },
		"dog": { "state": ["awake", "asleep"] },
		# These are places without a marker, so the apple isn't drawn there.
		"apple": { "location": ["eaten_by_cat", "eaten_by_dog"] },
	}
	words = {
		"left": "on the left side of the field",
		"right": "on the right side of the field",
		"awake": "awake",
		"asleep": "asleep",
		"with_cat": "next to the cat",
		"with_dog": "next to the dog",
		"eaten_by_cat": "gone, because the cat ate it",
		"eaten_by_dog": "gone, because the dog ate it",
	}
	hints = "Whoever has, takes, steals or gets the apple is the one it's next to. It's only eaten if the sentence says so. If the sentence is only about eating, list only that. The cat and the dog can't go anywhere, so if one of them goes to the other, \"to\" is \"not listed\". Doing something doesn't wake anyone up."
	rules = [
		{ "node": "cat", "to": ["left", "awake", "asleep"] },
		{ "node": "dog", "to": ["right", "awake", "asleep"] },
		{
			"node": "apple", "to": ["with_cat", "with_dog"],
			"only_if": [_apple_is_there, _is_awake.bind("cat"), _is_awake.bind("dog")],
		},
		{
			"node": "apple", "to": ["eaten_by_cat"],
			"only_if": [_apple_is_there, _is_awake.bind("cat"), _has_apple.bind("cat")],
		},
		{
			"node": "apple", "to": ["eaten_by_dog"],
			"only_if": [_apple_is_there, _is_awake.bind("dog"), _has_apple.bind("dog")],
		},
	]


func picture_of(node: String) -> Texture2D:
	match node:
		"cat":
			return cat_awake if now["cat"]["state"] == "awake" else cat_asleep
		"dog":
			return dog_awake if now["dog"]["state"] == "awake" else dog_asleep
		"apple":
			return null if _is_eaten() else super(node)
	return super(node)


func _is_eaten() -> bool:
	return now["apple"]["location"] in ["eaten_by_cat", "eaten_by_dog"]


func _apple_is_there() -> String:
	return "The apple is %s." % words[now["apple"]["location"]] if _is_eaten() else ""


func _is_awake(animal: String) -> String:
	return "" if now[animal]["state"] == "awake" else "The %s is asleep. It has to wake up first." % animal


func _has_apple(animal: String) -> String:
	return "" if now["apple"]["location"] == "with_" + animal else "The %s doesn't have the apple." % animal
