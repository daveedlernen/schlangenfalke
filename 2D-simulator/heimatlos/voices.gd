class_name Voices
# Who says the German in the phrase menu. Every list in it has one man and one woman, who were
# picked by chance once and stay the same. Male Heimatlos hears the man and female Heimatlos the
# woman. For nonbinary Heimatlos it's one of the two, and that was picked by chance too.
#
# voices.txt has them for each list. The recordings are in man/ and woman/, and
# voice-scripts/record.py makes them, see voice-scripts/README.md.

const FOLDER: String = "res://heimatlos/voices/"

# From voices.txt: { "Go to bed": { "man": "Hendrik", "woman": "Birgit", "nonbinary": "man" }, … }
static var _lists: Dictionary = {}


# Whether a list is said by its "man" or its "woman".
static func who_says(list: String) -> String:
	var gender: String = Run.life["gender"]
	if gender == "nonbinary":
		return _of(list)["nonbinary"]
	return "woman" if gender == "female" else "man"


# "who" is "man" or "woman". Returns the name of the voice, like "Hendrik".
static func voice(list: String, who: String) -> String:
	return _of(list)[who]


# Returns null when there's no recording of it.
static func recording(says: String, who: String) -> AudioStream:
	var file: String = "%s%s/%s.mp3" % [FOLDER, who, file_name(says)]
	return load(file) if ResourceLoader.exists(file) else null


# "Ich öffne den Kühlschrank." is "ich_oeffne_den_kuehlschrank".
static func file_name(says: String) -> String:
	says = says.to_lower()
	for letter: Array in [["ä", "ae"], ["ö", "oe"], ["ü", "ue"], ["ß", "ss"]]:
		says = says.replace(letter[0], letter[1])
	return RegEx.create_from_string("[^a-z0-9]+").sub(says, " ", true).strip_edges().replace(" ", "_")


# A list that isn't in voices.txt yet has the voices of another one, and always of the same one.
static func _of(list: String) -> Dictionary:
	if _lists.is_empty():
		for line: String in FileAccess.get_file_as_string(FOLDER + "voices.txt").split("\n", false):
			var parts: PackedStringArray = line.split(": ")
			var names: PackedStringArray = parts[1].split(", ")
			_lists[parts[0]] = { "man": names[0], "woman": names[1], "nonbinary": names[2] }
	return _lists.get(list, _lists.values()[hash(list) % _lists.size()])
