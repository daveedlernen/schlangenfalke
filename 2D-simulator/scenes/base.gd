class_name BaseScene
extends Node2D
# What every scene shares: what's true right now, and the one function that can
# change it. A scene that extends this adds its own list of rules, its start and
# its pictures.
#
# Each thing in the scene (a "node" in the prompts) has a Sprite2D with its name.
# Each place it can be is a marker under Spots called <thing>_<place>. The
# choices the LLM gets are read from those markers, so it can't ask for a place
# that isn't drawn. A scene can also have SpotsWide, with the same markers in other
# positions, if things should be further apart on a wide screen.

# The parts of the picture that have to fit on a wide and on a tall screen.
@export var view_wide: Rect2
@export var view_tall: Rect2

var wide: bool = true

# What's true right now, like { "cat": { "location": "floor", "state": "awake" } }
var now: Dictionary = {}

# What you last saw of each thing. It's the same as "now", except for what's hidden.
var seen: Dictionary = {}
var out_of_sight: Array = []   # what's hidden right now, like [["cat", "state"]]

# Filled in by each scene.
var start: Dictionary = {}    # what "now" is when the scene opens
# What else can be true about each thing besides where it is, like
# { "cat": { "state": ["awake", "asleep"] } }
var states: Dictionary = {}
# The states only a rule's "then" can set, like "dead". The LLM never gets them,
# so nobody can just declare them.
var only_rules: Array = []
var unsaid: Array = []        # states not worth mentioning, like "dry"
# How to say each place and state, for the LLM. A change that needs its own words
# can have them too, like "dead to awake".
var words: Dictionary = {}
var hints: String = ""        # what the LLM has to know about words like "the door"
var text_hints: String = ""   # what it has to know to write the text
# Which files in prompts/ the scene uses.
var check_prompt: String = "check"
var text_prompt: String = "text"
# Whether the LLM has to tell a question apart, because a question changes nothing.
var tells_questions: bool = true
# Each rule is a change with its conditions and its outcome:
#   node, to    the change, like "cat" and ["floor", "windowsill"]
#   only_if     (optional) conditions. Each one returns "" when it's met, and
#               otherwise what's in the way
#   then        (optional) returns what else changes, like [["cat", "dead"]]
var rules: Array[Dictionary] = []


func _ready() -> void:
	now = start.duplicate(true)
	seen = start.duplicate(true)
	_draw_now()


# The screen calls this whenever its layout changes.
func set_wide(is_wide: bool) -> void:
	wide = is_wide
	_draw_now()


func input_language() -> String:
	return Settings.input_language


func output_language() -> String:
	return Settings.output_language


# A scene replaces this if it can read some sentences without the LLM. It returns the
# same as Llm.check_sentence, or {} when the LLM has to read the sentence.
func read(_sentence: String) -> Dictionary:
	return {}


# Everything the LLM can set, like { "apple": ["on_table", "floor"] }
func choices() -> Dictionary:
	var result: Dictionary = {}
	for node: String in start:
		var values: Array = []
		for marker: Node in $Spots.get_children():
			if marker.name.begins_with(node + "_"):
				values.append(str(marker.name).trim_prefix(node + "_"))
		for kind: String in states.get(node, {}):
			for value: String in states[node][kind]:
				if not value in only_rules:
					values.append(value)
		result[node] = values
	return result


# The same as a list for the prompt, with what each one means.
func choice_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	var all: Dictionary = choices()
	for node: String in all:
		for value: String in all[node]:
			lines.append("- %s, %s: the %s is %s" % [node, value, node, words[value]])
	return lines


# Goes through the changes in order and stops at the first one that isn't
# allowed. Returns what happened, what you can see again, and why it stopped if it
# did.
func apply(changes: Array) -> Dictionary:
	var happened: Array[String] = []
	var revealed: Array[String] = []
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

		now[node][_kind(node, to)] = to
		var rule: Dictionary = _find_rule(node, to)
		if rule.has("then"):
			for also: Array in rule["then"].call():
				now[also[0]][_kind(also[0], also[1])] = also[1]
		_look(node, happened, revealed)

	_draw_now()
	return { "happened": happened, "revealed": revealed, "refused": refused }


# What happens when the sentence had a mistake. It returns the same as apply().
func apply_mistake() -> Dictionary:
	return { "happened": [], "revealed": [], "refused": "" }


# The next few are for the places in a life. See scenes/life.gd.

func opening() -> String:
	return ""


func line(_result: Dictionary, _had_mistake: bool) -> String:
	return ""


func finish_turn() -> void:
	pass


func what_is_next() -> String:
	return ""


func tags() -> Array[Dictionary]:
	return []


func note() -> PackedStringArray:
	return []


# What's true right now in plain sentences, for the LLM. Where something is
# hidden, it only gets what's in the way.
func describe() -> PackedStringArray:
	var lines: PackedStringArray = []
	for node: String in now:
		var parts: PackedStringArray = []
		var hidden: PackedStringArray = []
		for kind: String in now[node]:
			if not hidden_by(node, kind).is_empty():
				hidden.append(hidden_by(node, kind))
			elif not now[node][kind] in unsaid:
				parts.append(words[now[node][kind]])
		lines.append("The %s is %s." % [node, " and ".join(parts)])
		lines.append_array(hidden)
	return lines


# A scene replaces this if something in it can be hidden, like a cat behind a
# closed door. Returns "" when you can see it, and otherwise what's in the way.
func hidden_by(_node: String, _kind: String) -> String:
	return ""


# Compares the scene with what you last saw, starting with the thing that was
# changed, and adds what's new to "happened". What's hidden is left out. Once you
# can see it again, "revealed" gets how it is, even if that's still the same.
func _look(changed: String, happened: Array[String], revealed: Array[String]) -> void:
	var nodes: Array = now.keys()
	nodes.erase(changed)
	nodes.push_front(changed)
	for node: String in nodes:
		for kind: String in now[node]:
			var was_hidden: bool = [node, kind] in out_of_sight
			if not hidden_by(node, kind).is_empty():
				if not was_hidden:
					out_of_sight.append([node, kind])
				continue
			var before: String = seen[node][kind]
			var after: String = now[node][kind]
			var after_words: String = words.get("%s to %s" % [before, after], words[after])
			if before != after:
				happened.append("The %s was %s. Now it's %s." % [node, words[before], after_words])
			elif was_hidden:
				happened.append("The %s is still %s." % [node, after_words])
			if was_hidden:
				revealed.append("The %s is %s%s." % [node, "still " if before == after else "", after_words])
				out_of_sight.erase([node, kind])
			seen[node][kind] = after


# Returns "" when the change is allowed, or when it's already true.
func _why_not(node: String, to: String) -> String:
	var rule: Dictionary = _find_rule(node, to)
	if rule.is_empty() or not (to in choices().get(node, [])):
		return "That isn't possible in this scene."
	var hidden: String = hidden_by(node, _kind(node, to))
	if not hidden.is_empty():
		return hidden + " Nobody can tell whether that happened."
	if now[node][_kind(node, to)] == to:
		return ""
	for condition: Callable in rule.get("only_if", []):
		var problem: String = condition.call()
		if not problem.is_empty():
			return problem
	return ""


func _find_rule(node: String, to: String) -> Dictionary:
	for rule: Dictionary in rules:
		if rule["node"] == node and to in rule["to"]:
			return rule
	return {}


func _kind(node: String, to: String) -> String:
	for kind: String in states.get(node, {}):
		if to in states[node][kind]:
			return kind
	return "location"


func _draw_now() -> void:
	var spots: Node = $SpotsWide if wide and has_node("SpotsWide") else $Spots
	for node: String in now:
		var sprite: Sprite2D = get_node(node)
		sprite.texture = picture_of(node)
		# Things that can't move, like a fridge, stay where the scene has them.
		if sprite.texture == null or not now[node].has("location"):
			continue
		var spot: Marker2D = spots.get_node("%s_%s" % [node, now[node]["location"]])
		# A spot marks the middle of the thing's bottom edge.
		var size: Vector2 = sprite.texture.get_size()
		sprite.offset = Vector2(-floorf(size.x / 2), -size.y)
		sprite.position = spot.position
		sprite.z_index = spot.z_index


# A scene replaces this if something in it has more than one picture. Returning
# null hides the thing.
func picture_of(node: String) -> Texture2D:
	return (get_node(node) as Sprite2D).texture


# Every pixel of the drawing covers a whole number of pixels on the screen, so
# they all stay the same size. The room continues past the edges of the view.
static func fit(drawing: Node2D, view: Rect2, space: Vector2, density: float) -> void:
	var fitting: float = minf(space.x / view.size.x, space.y / view.size.y)
	var zoom: float = maxf(floorf(fitting * density), 1) / density
	drawing.scale = Vector2(zoom, zoom)
	drawing.position = ((space / 2 - view.get_center() * zoom) * density).round() / density
