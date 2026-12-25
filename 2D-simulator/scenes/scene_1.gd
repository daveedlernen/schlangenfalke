extends BaseScene
# The room with the cat, the table and the apple.

@export var cat_awake: Texture2D
@export var cat_asleep: Texture2D


func _init() -> void:
	start = {
		"cat": { "location": "floor", "state": "awake" },
		"apple": { "location": "on_table" },
	}
	states = { "cat": { "state": ["awake", "asleep"] } }
	words = {
		"floor": "on the floor",
		"windowsill": "on the windowsill, at the window",
		"on_table": "on the table",
		"under_table": "under the table",
		"awake": "awake",
		"asleep": "asleep",
	}
	hints = "The cat sits on the windowsill when it goes to the window."
	rules = [
		{
			"node": "cat", "to": ["floor", "windowsill", "on_table", "under_table"],
			"only_if": [_cat_is_awake],
		},
		{ "node": "cat", "to": ["asleep"] },
		{ "node": "cat", "to": ["awake"] },
		{
			"node": "apple", "to": ["floor"],
			"only_if": [_cat_is_awake, _cat_is_on_table],
		},
		{
			"node": "apple", "to": ["on_table"],
			"only_if": [_never],
		},
	]


func picture_of(node: String) -> Texture2D:
	if node == "cat":
		return cat_awake if now["cat"]["state"] == "awake" else cat_asleep
	return super(node)


func _cat_is_awake() -> String:
	return "" if now["cat"]["state"] == "awake" else "The cat is asleep. It has to wake up first."


func _cat_is_on_table() -> String:
	return "" if now["cat"]["location"] == "on_table" else "The cat isn't on the table, so it can't reach the apple."


func _never() -> String:
	return "The apple can't go back on the table."
