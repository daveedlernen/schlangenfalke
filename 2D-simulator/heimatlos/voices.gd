class_name Voices
# Who says the German in the phrase menu. Every phrase has one man and one woman, who were picked
# by chance once and stay the same. Male Heimatlos hears the man and female Heimatlos the woman.
# For nonbinary Heimatlos it's one of the two, and that was picked by chance too.
#
# voices.txt has them for each phrase. The recordings are in a folder for each voice, and
# voice-scripts/record.py makes them, see voice-scripts/README.md.

const FOLDER: String = "res://heimatlos/voices/"
const WHO: Dictionary = { "male": "man", "female": "woman" }

# From voices.txt: { "Ich warte.": { "man": "Hendrik", "woman": "Birgit", "nonbinary": "man" }, … }
static var _phrases: Dictionary = {}


# Returns the name of the voice that says it to this Heimatlos, like "Hendrik".
static func who_says(says: String) -> String:
	var voices: Dictionary = _of(says)
	return voices[WHO.get(Run.life["gender"], voices["nonbinary"])]


# Returns null when that voice has no recording of it.
static func recording(says: String, voice: String) -> AudioStream:
	var file: String = "%s%s/%s.mp3" % [FOLDER, voice, file_name(says)]
	return load(file) if ResourceLoader.exists(file) else null


# "Ich öffne den Kühlschrank." is "ich_oeffne_den_kuehlschrank".
static func file_name(says: String) -> String:
	says = says.to_lower()
	for letter: Array in [["ä", "ae"], ["ö", "oe"], ["ü", "ue"], ["ß", "ss"]]:
		says = says.replace(letter[0], letter[1])
	return RegEx.create_from_string("[^a-z0-9]+").sub(says, " ", true).strip_edges().replace(" ", "_")


# A phrase that isn't in voices.txt has the voices of another one, and always of the same one.
static func _of(says: String) -> Dictionary:
	if _phrases.is_empty():
		for line: String in FileAccess.get_file_as_string(FOLDER + "voices.txt").split("\n", false):
			var names: PackedStringArray = line.get_slice(": ", 0).split(", ")
			_phrases[line.trim_prefix(line.get_slice(": ", 0) + ": ")] = { "man": names[0], "woman": names[1], "nonbinary": names[2] }
	return _phrases.get(says, _phrases.values()[hash(says) % _phrases.size()])
