extends Node
# Talks to OpenRouter. Every game uses it. The requests are:
#   check_key         does this key work?
#   check_worker      does the Worker work, if there is one?
#   transcribe        what you said into the mic, as text
#   speak             a sentence out loud, as sound
#   chat              the next answer in a conversation. The text games use this one
# And for the games with pictures:
#   check_sentence    the correction and the change, together
#   write_text        the line you read, after Godot has applied the rules

const OPENROUTER: String = "https://openrouter.ai/api/v1"
const CHAT: String = "/chat/completions"
# Returns info about the key it's called with. It doesn't use a model.
const KEY_INFO: String = "/key"
const MODEL: String = "google/gemma-4-26b-a4b-it"
const TRANSCRIBE: String = "/audio/transcriptions"
const SPEAK: String = "/audio/speech"
const VOICE_MODEL: String = "qwen/qwen-audio-3.1-tts-flash"
# Five of the model's voices speak German, and Lerche is the only one that's made for it.
const VOICE: String = "qwen-audio-3.1-tts-flash-lerche_de"
# How many words Scribe takes in one key term.
const MOST_WORDS: int = 5

# What the LLM picks when a sentence is about something that isn't in the scene.
# Without it, it uses the cat when the sentence is about a horse.
const NOT_LISTED: String = "not listed"

const KEY_REFUSED: String = "This key doesn't work."
const KEY_STOPPED: String = "Your key has stopped working. You can enter another one on the main menu."
const UNREACHABLE: String = "Couldn't reach OpenRouter."
const WORKER_UNREACHABLE: String = "Couldn't reach the Worker."
const PASSWORD_STOPPED: String = "The Worker doesn't accept your password anymore. You can enter the new one on the Worker's page."


# Returns "" when the key works, and otherwise what's wrong.
func check_key(key: String) -> String:
	var reply: Dictionary = await _request(OPENROUTER + KEY_INFO, key, HTTPClient.METHOD_GET, "")
	return reply["error"]


# Returns "" when the Worker accepts the password and its keys work, and otherwise what's wrong.
func check_worker() -> String:
	var reply: Dictionary = await _request(Settings.worker + KEY_INFO, Settings.password, HTTPClient.METHOD_GET, "")
	if reply["error"] == KEY_REFUSED:
		return PASSWORD_STOPPED
	if reply["error"] == UNREACHABLE:
		return WORKER_UNREACHABLE
	if not reply["error"].is_empty():
		return reply["error"]
	for key: Dictionary in reply["body"].get("keys", []):
		if not key["problem"].is_empty():
			return key["problem"]
	return ""


# "wav" is a WAV file in base64, and "language" is what you talk in, like "de". "expected" is
# what you'll probably say. When the model isn't sure what it heard, it leans toward that.
# Returns { "error", "text" }.
func transcribe(wav: String, language: String = Settings.input_language, expected: PackedStringArray = []) -> Dictionary:
	var model: Dictionary = Settings.SPEECH_MODELS[Settings.speech_model]
	var body: Dictionary = {
		"model": model["id"],
		"input_audio": { "data": wav, "format": "wav" },
		# Without this it guesses, and it can take a short German sentence for English.
		"language": language,
		# DeepInfra cuts the recording up at every pause and guesses each piece by itself.
		"provider": { "ignore": ["deepinfra"] },
	}
	var terms: PackedStringArray = key_terms(expected)
	if model.has("key_terms") and not terms.is_empty():
		body["keyterms"] = terms
	var reply: Dictionary = await _request_with_saved_key(TRANSCRIBE, JSON.stringify(body))
	if not reply["error"].is_empty():
		return reply
	var text: String = only_words(str(reply["body"].get("text", "")))
	if text.is_empty():
		return { "error": "Didn't hear any words." }
	return { "error": "", "text": without_foreign_accents(text, language) }


# "language" is what the text is in, like "de". When a key has little credit left, OpenRouter
# refuses a second one of these while the first is on its way. See is_speaking().
# Returns { "error", "mp3" }.
func speak(text: String, language: String) -> Dictionary:
	var reply: Dictionary = await _request_with_saved_key(SPEAK, JSON.stringify({
		"model": VOICE_MODEL,
		"voice": VOICE,
		"input": text,
		"response_format": "mp3",
		# Without this it guesses, and it speaks other languages too.
		"provider": { "options": { "alibaba": { "language_hints": [language] } } },
	}))
	if not reply["error"].is_empty():
		return reply
	if reply["body"].get("sound", PackedByteArray()).is_empty():
		return { "error": "The voice sent back something unusable." }
	return { "error": "", "mp3": reply["body"]["sound"] }


# Whether a sound is on its way.
func is_speaking() -> bool:
	return get_children().any(func(http: Node) -> bool:
		return http.is_in_group(SPEAK) and not http.is_queued_for_deletion())


# The sentences the way the speech models take them: at most 5 words in each, and without the
# gap in ones like "Ich nehme den …". A longer sentence is cut into parts.
func key_terms(sentences: PackedStringArray) -> PackedStringArray:
	var terms: PackedStringArray = []
	for sentence: String in sentences:
		for part: String in sentence.split("…"):
			var words: PackedStringArray = part.strip_edges().rstrip(".!?").split(" ", false)
			var pieces: int = ceili(words.size() / float(MOST_WORDS))
			for i: int in pieces:
				var length: int = ceili(words.size() / float(pieces))
				var term: String = " ".join(words.slice(i * length, (i + 1) * length))
				if not terms.has(term):
					terms.append(term)
	return terms


# Takes away what you didn't say: dots, which are pauses, and sounds that the model describes,
# like "[Musik]", "(lacht)", "*klingelt*" or "♪". Returns "" if there's nothing else.
func only_words(text: String) -> String:
	text = text.replace("...", " ").replace("…", " ")
	text = RegEx.create_from_string("\\s*(\\[[^\\]]*\\]|\\([^)]*\\)|\\*[^*]*\\*|[♪♫]+)").sub(text, "", true)
	var has_words: bool = RegEx.create_from_string("[\\p{L}\\p{N}]").search(text) != null
	return " ".join(text.split(" ", false)) if has_words else ""


# The model knows about 100 languages, and even when it's told which one you talk in, it
# sometimes takes a letter from another one: "Halló". This takes away every accent that the
# language doesn't have, so that it's "Hallo".
func without_foreign_accents(text: String, language: String) -> String:
	var accents: String = Settings.LANGUAGES[language]["accents"]
	var result: String = ""
	for letter: String in text:
		var is_letter: bool = letter.to_lower() != letter.to_upper()   # and not something like "…"
		if is_letter and not accents.contains(letter.to_lower()):
			letter = TextServerManager.get_primary_interface().strip_diacritics(letter)
		result += letter
	return result


# Returns { "error", "correction", "why", "set_node" }.
# "correction" and "why" are "" when there's no mistake.
func check_sentence(sentence: String, before: PackedStringArray, scene: BaseScene) -> Dictionary:
	var choices: Dictionary = scene.choices()
	var values: Array = []
	for node: String in choices:
		for value: String in choices[node]:
			if not values.has(value):
				values.append(value)

	var change: Dictionary = {
		"node": { "type": "string", "enum": choices.keys() + [NOT_LISTED] },
		"to": { "type": "string", "enum": values + [NOT_LISTED] },
	}
	if scene.tells_numbers:
		change["number"] = { "type": "integer" }
	var answer: Dictionary = {
		"correction": { "type": "string" },
		"why": { "type": "string" },
		"kind": { "type": "string", "enum": ["asks", "says"] },
		"set_node": {
			"type": "array",
			"items": _object(change),
		},
	}
	if not scene.tells_questions:
		answer.erase("kind")
	var schema: Dictionary = _object(answer)
	var system: String = _prompt("check", scene, {
		"mistakes": _mistakes(scene.input_language()),
		"choices": "\n".join(scene.choice_lines()),
		"hints": scene.hints,
	})
	var user: String = "Scene now:\n%s\n\nSentences before this one (already checked, maybe in another language):\n%s\n\nNew sentence:\n%s" % [
		"\n".join(scene.describe()),
		"(none)" if before.is_empty() else "\n".join(before),
		sentence,
	]
	var reply: Dictionary = await _ask(system, user, "check", schema)
	if not reply["error"].is_empty():
		return reply

	var content: Dictionary = reply["content"]
	var changes: Array = []
	# Whatever you say becomes true. Only a question changes nothing.
	if content.get("kind") != "asks" and content.get("set_node") is Array:
		changes = content["set_node"].filter(func(change: Variant) -> bool:
			return change is Dictionary and change.get("to") in choices.get(change.get("node"), []))
	var correction: String = str(content.get("correction", "")).strip_edges()
	return {
		"error": "",
		# The same sentence back isn't a correction.
		"correction": "" if _bare(correction) == _bare(sentence) else correction,
		"why": str(content.get("why", "")).strip_edges(),
		"set_node": changes,
	}


# A sentence without what never counts as a mistake: commas, the period, and a
# lowercase first letter.
func _bare(sentence: String) -> String:
	sentence = sentence.replace(",", "").trim_suffix(".")
	return sentence.left(1).to_lower() + sentence.substr(1)


# "result" is what BaseScene.apply returned. Returns { "error", "text" }.
func write_text(sentence: String, had_mistake: bool, result: Dictionary, scene: BaseScene) -> Dictionary:
	var happened: String = "Nothing changed."
	if not result["happened"].is_empty():
		happened = "\n".join(result["happened"])
	var user: String = "The player typed:\n%s\n\nMistake in the sentence: %s\n\nWhat happened:\n%s\n\nNot allowed:\n%s\n\nScene now:\n%s" % [
		sentence,
		"yes, so the game didn't act on it" if had_mistake else "no",
		happened,
		"(nothing was refused)" if result["refused"].is_empty() else result["refused"],
		"\n".join(scene.describe()),
	]
	if not result["revealed"].is_empty():
		user += "\n\nThis was hidden until now, so be sure to say it:\n%s" % "\n".join(result["revealed"])
	if not scene.out_of_sight.is_empty():
		user += "\n\nWhat nobody knows, you don't know either. Don't answer yes or no about it, and don't say that anything happened to it."
	var schema: Dictionary = _object({ "text": { "type": "string" } })
	var reply: Dictionary = await _ask(_prompt("text", scene, { "hints": scene.text_hints }), user, "text", schema)
	if not reply["error"].is_empty():
		return reply
	return { "error": "", "text": str(reply["content"].get("text", "")).strip_edges() }


func _object(properties: Dictionary) -> Dictionary:
	return {
		"type": "object",
		"properties": properties,
		"required": properties.keys(),
		"additionalProperties": false,
	}


# One of the scene's prompts, "check" or "text", with its {blanks} filled in.
func _prompt(file: String, scene: BaseScene, blanks: Dictionary) -> String:
	var text: String = FileAccess.get_file_as_string("%s/%s.txt" % [scene.prompts, file])
	blanks["input"] = Settings.LANGUAGES[scene.input_language()]["english"]
	blanks["output"] = Settings.LANGUAGES[scene.output_language()]["english"]
	return text.format(blanks).strip_edges()


# What counts as a mistake in this language.
func _mistakes(language: String) -> String:
	for part: String in ("\n" + FileAccess.get_file_as_string("res://shared/mistakes.txt")).split("\n== "):
		if part.begins_with(language + "\n"):
			return part.trim_prefix(language + "\n").strip_edges()
	return ""


func _ask(system: String, user: String, schema_name: String, schema: Dictionary) -> Dictionary:
	return await chat([
		{ "role": "system", "content": system },
		{ "role": "user", "content": user },
	], schema_name, schema)


# Returns { "error", "content", "written" }. "content" fits the schema, and "written" is the
# same before it's taken apart, for the next request of a conversation.
func chat(messages: Array, schema_name: String, schema: Dictionary, temperature: float = 0) -> Dictionary:
	var body: String = JSON.stringify({
		"model": MODEL,
		"temperature": temperature,
		"provider": { "require_parameters": true },
		"response_format": {
			"type": "json_schema",
			"json_schema": { "name": schema_name, "strict": true, "schema": schema },
		},
		"messages": messages,
	}, "", false)   # false keeps the schema in order, so the correction comes first
	var reply: Dictionary = await _request_with_saved_key(CHAT, body)
	if not reply["error"].is_empty():
		return reply

	var written: String = ""
	var choices: Variant = reply["body"].get("choices")
	if choices is Array and not choices.is_empty() and choices[0] is Dictionary:
		var message: Variant = choices[0].get("message")
		if message is Dictionary and message.get("content") is String:
			written = message["content"]
	var content: Variant = JSON.parse_string(written)
	if content is Dictionary:
		return { "error": "", "content": content, "written": written }
	print("Unusable reply: ", reply["body"])
	return { "error": "The LLM sent back something unusable." }


# Drops the request that's still going, if there is one. Whatever was waiting for
# its answer stops there.
func cancel() -> void:
	for http: Node in get_children():
		http.queue_free()


# "path" is what to ask OpenRouter for, like CHAT. The Worker has the same paths.
# Returns { "error", "body" }.
func _request_with_saved_key(path: String, body: String) -> Dictionary:
	if not Settings.worker.is_empty():
		var answer: Dictionary = await _request(Settings.worker + path, Settings.password, HTTPClient.METHOD_POST, body)
		if answer["error"] == KEY_REFUSED:
			Settings.key_works = false   # the main menu asks the Worker again
			return { "error": PASSWORD_STOPPED }
		return { "error": WORKER_UNREACHABLE } if answer["error"] == UNREACHABLE else answer

	var reply: Dictionary = await _request(OPENROUTER + path, Settings.key, HTTPClient.METHOD_POST, body)
	if reply["error"] == KEY_REFUSED:
		Settings.key_works = false
		Settings.key_problem = KEY_REFUSED
		return { "error": KEY_STOPPED }
	return reply


# Returns { "error", "body" }. If the reply is sound and not JSON, the body is { "sound" }.
func _request(url: String, key: String, method: HTTPClient.Method, body: String) -> Dictionary:
	var headers: PackedStringArray = ["Authorization: Bearer " + key]
	if not body.is_empty():
		headers.append("Content-Type: application/json")

	var http: HTTPRequest = HTTPRequest.new()
	http.timeout = 45.0
	if Web.in_browser:
		# The browser unzips replies itself, and Godot fails when it tries again.
		http.accept_gzip = false
	if url.ends_with(SPEAK):
		http.add_to_group(SPEAK)
	add_child(http)
	if http.request(url, headers, method, body) != OK:
		http.queue_free()
		return { "error": UNREACHABLE }

	var reply: Array = await http.request_completed
	http.queue_free()
	var result: int = reply[0]
	var code: int = reply[1]
	if result != HTTPRequest.RESULT_SUCCESS:
		return { "error": UNREACHABLE }
	# In a browser there's no space after the colon.
	if code == 200 and "\n".join(reply[2]).to_lower().replace(" ", "").contains("content-type:audio/"):
		return { "error": "", "body": { "sound": reply[3] } }

	var parsed: Variant = JSON.parse_string((reply[3] as PackedByteArray).get_string_from_utf8())
	if code == 401:   # from the Worker it's about the password
		return { "error": KEY_REFUSED }
	if parsed is Dictionary and parsed.has("worker"):
		return { "error": str(parsed["worker"]) }
	if code == 402:
		return { "error": "This key is out of credits." }
	if code == 429:
		return { "error": "OpenRouter is busy right now." }
	if code != 200 or not parsed is Dictionary:
		print("Error %d: %s" % [code, parsed])
		return { "error": "OpenRouter sent back error %d." % code }
	return { "error": "", "body": parsed }
