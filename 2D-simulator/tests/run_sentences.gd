extends SceneTree
# Runs every line of sentences.txt:
#   godot --headless --path 2D-simulator -s tests/run_sentences.gd
#
# Without a key it takes the changes from the file, so it only tests the rules.
# With a key in OPENROUTER_KEY it also asks the LLM, and tests what it answers.


func _init() -> void:
	# Llm and Settings only exist once the first frame starts.
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var llm: Node = root.get_node("Llm")
	var settings: Node = root.get_node("Settings")
	var key: String = OS.get_environment("OPENROUTER_KEY")
	var total: int = 0
	var wrong: int = 0
	var file: String = ""

	for line: String in FileAccess.get_file_as_string("res://tests/sentences.txt").split("\n"):
		if line.begins_with("== "):
			file = "res://2d_simulator/%s.tscn" % line.trim_prefix("== ")
			print("\n" + line)
		if line.is_empty() or line.begins_with("#") or line.begins_with("== "):
			continue
		var parts: PackedStringArray = line.split("|")
		for i: int in parts.size():
			parts[i] = parts[i].strip_edges()
		var scene: Node = load(file).instantiate()
		root.add_child(scene)
		scene.apply(_changes(parts[1]))

		var mistake: bool = parts[3] == "yes"
		var changes: Array = _changes(parts[4])
		var problems: PackedStringArray = []
		var text: String = ""
		var before: PackedStringArray = parts[6].split(" / ") if parts.size() > 6 else PackedStringArray()
		if not key.is_empty():
			settings.key = key
			settings.input_language = parts[0].get_slice(">", 0)
			settings.output_language = parts[0].get_slice(">", 1) if ">" in parts[0] else "en"
			var check: Dictionary = await llm.check_sentence(parts[2], before, scene)
			if not check["error"].is_empty():
				problems.append(check["error"])
			else:
				if check["correction"].is_empty() == mistake:
					problems.append("correction: '%s' (%s)" % [check["correction"], check["why"]])
				if str(check["set_node"]) != str(changes):
					problems.append("set_node: %s" % [check["set_node"]])
				mistake = not check["correction"].is_empty()
				changes = check["set_node"]

		var result: Dictionary = { "happened": [], "revealed": [], "refused": "" }
		if not mistake:
			result = scene.apply(changes)
		var either: Array = [parts[5].replace("awake/dead", "awake"), parts[5].replace("awake/dead", "dead")]
		if not _scene_now(scene) in either:
			problems.append("the scene is: %s" % _scene_now(scene))
		if not key.is_empty() and problems.is_empty():
			var written: Dictionary = await llm.write_text(parts[2], mistake, result, scene)
			text = "   -> " + (written["text"] if written["error"].is_empty() else written["error"])

		total += 1
		if problems.is_empty():
			print("ok     %s%s" % [parts[2], text])
		else:
			wrong += 1
			print("WRONG  %s\n       %s" % [parts[2], "\n       ".join(problems)])
		scene.free()

	print("\n%d of %d right" % [total - wrong, total])
	quit(1 if wrong > 0 else 0)


# "cat awake, cat on_table" as a list of changes.
func _changes(text: String) -> Array:
	var changes: Array = []
	if text != "-":
		for change: String in text.split(", "):
			changes.append({ "node": change.get_slice(" ", 0), "to": change.get_slice(" ", 1) })
	return changes


func _scene_now(scene: Node) -> String:
	var things: PackedStringArray = []
	for node: String in scene.now:
		things.append(node + " " + " ".join(scene.now[node].values()))
	return ", ".join(things)
