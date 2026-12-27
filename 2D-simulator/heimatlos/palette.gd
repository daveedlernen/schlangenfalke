class_name Palette
# The colors of the genders and of the red vest, in every version that you can pick in the
# Menu. "Muted" is a part of the way to Grimbo, by Acid Burritos:
# https://lospec.com/palette-list/grimbo
#
# What people wear and the price tags get their color from here. Other pictures with these
# colors, like the packages and the baskets, are drawn in the ORIGINAL ones, and
# palette.gdshader shows them in the picked ones. So every picture is only there once.

const ORIGINAL: String = "original"
# The color of a thing is the gender of its German word, and the second one is its other
# shade. Only things have these colors, never people. What's plural, like die Handschuhe,
# and what has more than one correct gender, like der/das Joghurt, have their own.
#
# In color blind mode, something with more than one correct gender is half one color and half
# the other. That mode is only for what people wear and the price tags, and the "pictures"
# have the colors of another version there.
const ALL: Dictionary = {
	"muted": {
		"name": "Muted",
		"der": ["123656", "3b668f"],
		"die": ["90272d", "592028"],
		"das": ["31693f", "1c402c"],
		"plural": ["d8a443", "a56b32"],
		"more than one": ["66275c", "3f173c"],
		"vest": ["db5142", "992d38"],
	},
	ORIGINAL: {
		"name": "Original",
		"der": ["003153", "2c5f88"],
		"die": ["960018", "5f0a1c"],
		"das": ["00663a", "003d23"],
		"plural": ["d6910d", "95610b"],
		"more than one": ["620654", "3a0333"],
		"vest": ["e82630", "a4142c"],
	},
	"color_blind": {
		"name": "Color blind",
		"pictures": "muted",
		"der": ["4d33ff", "8f80ff"],
		"die": ["ff3333", "b02430"],
		"das": ["33ffeb", "1faa9e"],
		"plural": ["ffee33", "c4a51c"],
	},
}
# Every picture that isn't a person and has one of these colors has this material.
const MATERIAL: ShaderMaterial = preload("res://heimatlos/palette.tres")

# The version that you picked. The Menu saves it in the settings.
static var picked: String = "muted"


# From now on, everything that's drawn has these colors. The pictures change right away.
static func use(version: String) -> void:
	picked = version
	var shown: Dictionary = ALL[ALL[version].get("pictures", version)]
	MATERIAL.set_shader_parameter("drawn", _all_in(ALL[ORIGINAL]))
	MATERIAL.set_shader_parameter("shown", _all_in(shown))


# The color and its other shade for "der", "die", "das" or "plural". For more than one
# gender, like "der/das", it's these two for the left half, and then two for the right half.
static func of(article: String) -> Array[Color]:
	var colors: Dictionary = ALL[picked]
	var result: Array[Color] = []
	for part: String in article.split("/"):
		for color: String in colors.get("more than one", colors[part]) if "/" in article else colors[part]:
			result.append(Color(color))
	return result


static func _all_in(version: Dictionary) -> PackedColorArray:
	var result: PackedColorArray = []
	for thing: String in ["der", "die", "das", "plural", "more than one", "vest"]:
		for color: String in version[thing]:
			result.append(Color(color))
	return result
