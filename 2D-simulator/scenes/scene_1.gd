extends BaseScene
# The room with the cat, the table and the apple.

@export var cat_awake: Texture2D
@export var cat_asleep: Texture2D


func _init() -> void:
	start = {
		"cat": { "location": "floor", "state": "awake" },
		"apple": { "location": "on_table" },
	}
	states = { "cat": ["awake", "asleep"] }
	words = {
		"floor": "on the floor",
		"windowsill": "on the windowsill, at the window",
		"on_table": "on the table",
		"under_table": "under the table",
		"awake": "awake",
		"asleep": "asleep",
	}
	rules = [
		{
			"node": "cat", "to": ["floor", "windowsill", "on_table", "under_table"],
			"only_if": func() -> bool: return _cat_is("awake"),
			"why_not": "The cat is asleep. It has to wake up first.",
		},
		{
			"node": "cat", "to": ["asleep"],
			"only_if": func() -> bool: return _cat_is("awake"),
			"why_not": "The cat is already asleep.",
		},
		{
			"node": "cat", "to": ["awake"],
			"only_if": func() -> bool: return _cat_is("asleep"),
			"why_not": "The cat is already awake.",
		},
		{
			"node": "apple", "to": ["floor"],
			"only_if": func() -> bool: return _cat_is("awake") and now["cat"]["location"] == "on_table",
			"why_not": "The cat has to be on the table and awake to knock the apple off.",
		},
		{
			"node": "apple", "to": ["on_table"],
			"only_if": func() -> bool: return false,
			"why_not": "The apple can't go back on the table.",
		},
	]


func picture_of(node: String) -> Texture2D:
	if node == "cat":
		return cat_asleep if _cat_is("asleep") else cat_awake
	return super(node)


func _cat_is(state: String) -> bool:
	return now["cat"]["state"] == state
