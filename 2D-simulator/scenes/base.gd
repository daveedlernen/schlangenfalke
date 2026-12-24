class_name BaseScene
extends Node2D
# What every scene shares: what's true right now, and the one function that can
# change it. A scene that extends this adds its own list of rules, its start and
# its pictures.
#
# Each thing in the scene (a "node" in the prompts) has a Sprite2D with its name.
# Each place it can be is a marker under Spots called <thing>_<place>. The
# choices the LLM gets are read from those markers, so it can't ask for a place
# that isn't drawn.

# The parts of the picture that have to fit on a wide and on a tall screen.
@export var view_wide: Rect2
@export var view_tall: Rect2

# What's true right now, like { "cat": { "location": "floor", "state": "awake" } }
var now: Dictionary = {}

# Filled in by each scene.
var start: Dictionary = {}    # what "now" is when the scene opens
var states: Dictionary = {}   # like { "cat": ["awake", "asleep"] }
var words: Dictionary = {}    # how to say each place and state, for the LLM
# Each rule is a change with a condition and an outcome:
#   node, to    the change, like "cat" and ["floor", "windowsill"]
#   only_if     returns true when the change is allowed
#   why_not     what to say when it isn't
#   then        (optional) returns what else changes, like [["dog", "dead"]]
var rules: Array[Dictionary] = []


func _ready() -> void:
	now = start.duplicate(true)
	_draw_now()


# Everything each thing can be set to, like { "apple": ["on_table", "floor"] }
func choices() -> Dictionary:
	var result: Dictionary = {}
	for node: String in start:
		var values: Array = []
		for marker: Node in $Spots.get_children():
			if marker.name.begins_with(node + "_"):
				values.append(str(marker.name).trim_prefix(node + "_"))
		values.append_array(states.get(node, []))
		result[node] = values
	return result


# Goes through the changes in order and stops at the first one that isn't
# allowed. Returns what happened, and why it stopped if it did.
func apply(changes: Array) -> Dictionary:
	var happened: PackedStringArray = []
	var refused: String = ""
	for change: Dictionary in changes:
		var node: String = str(change.get("node", ""))
		var to: String = str(change.get("to", ""))
		refused = _why_not(node, to)
		if not refused.is_empty():
			break
		if now[node][_kind(node, to)] == to:
			happened.append("The %s was already %s." % [node, words[to]])
			continue

		happened.append(_change(node, to))
		var rule: Dictionary = _find_rule(node, to)
		if rule.has("then"):
			for also: Array in rule["then"].call():
				happened.append(_change(also[0], also[1]))

	_draw_now()
	return { "happened": happened, "refused": refused }


# What's true right now in plain sentences, for the LLM.
func describe() -> PackedStringArray:
	var lines: PackedStringArray = []
	for node: String in now:
		var parts: PackedStringArray = []
		for kind: String in now[node]:
			parts.append(words[now[node][kind]])
		lines.append("The %s is %s." % [node, " and ".join(parts)])
	return lines


# Returns "" when the change is allowed, or when it's already true.
func _why_not(node: String, to: String) -> String:
	var rule: Dictionary = _find_rule(node, to)
	if rule.is_empty() or not (to in choices().get(node, [])):
		return "That isn't possible in this scene."
	if now[node][_kind(node, to)] == to or rule["only_if"].call():
		return ""
	return rule["why_not"]


func _find_rule(node: String, to: String) -> Dictionary:
	for rule: Dictionary in rules:
		if rule["node"] == node and to in rule["to"]:
			return rule
	return {}


func _change(node: String, to: String) -> String:
	var kind: String = _kind(node, to)
	var before: String = now[node][kind]
	now[node][kind] = to
	return "The %s was %s. Now it's %s." % [node, words[before], words[to]]


func _kind(node: String, to: String) -> String:
	return "state" if to in states.get(node, []) else "location"


func _draw_now() -> void:
	for node: String in now:
		var sprite: Sprite2D = get_node(node)
		var spot: Marker2D = $Spots.get_node("%s_%s" % [node, now[node]["location"]])
		sprite.texture = picture_of(node)
		# A spot marks the middle of the thing's bottom edge.
		var size: Vector2 = sprite.texture.get_size()
		sprite.offset = Vector2(-floorf(size.x / 2), -size.y)
		sprite.position = spot.position
		sprite.z_index = spot.z_index


# A scene replaces this if something in it has more than one picture.
func picture_of(node: String) -> Texture2D:
	return (get_node(node) as Sprite2D).texture
