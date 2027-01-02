class_name Palette
# The colors of the genders and of the red vest, in every version that you can pick in the
# Menu. "Muted" is a part of the way to Grimbo, by Acid Burritos:
# https://lospec.com/palette-list/grimbo
#
# What people wear and the price tags get their color from here. Other pictures with these
# colors, like the packages and the baskets, are drawn in the ORIGINAL ones, and
# palette.gdshader shows them in the picked ones. So every picture is only there once.
#
# The rooms work the same way. They're drawn in grays, and every place shows them in the
# shades of its own wall color, see WALLS.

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

# The wall color of every place. All the other shades there, like the floor, the furniture
# and the shadows, come from this one color. So to try another one, change it here.
const WALLS: Dictionary = {
	"home": "7c8fa3",
	"greeter": "7c86a4",   # the entrance of the store
	"store": "7c86a4",
	"cafeteria": "7c7da4",
	"restaurant": "8c7ca4",
	"prison": "7c7da4",
	"release": "7c7da4",
}
# These are other places in the dark. "end" is home at night, when the life is over.
const IN_THE_DARK: Dictionary = {
	"end": "home",
}

# The grays that the rooms are drawn in, from dark to light. The third one is the wall, and
# the last one is the lightest, like the clock or the inside of the fridge.
const GRAYS: Array[String] = ["303030", "585858", "808080", "a8a8a8", "d0d0d0"]
# What these five are in the store. In every other place they're as far from the wall in hue,
# saturation and brightness as they are here.
const IN_THE_STORE: Array[String] = ["414968", "5e6686", "7c86a4", "a3abc5", "c9cede"]
const WALL: int = 2
# In the dark, the first four are this much closer to NIGHT. The floor in front of the open
# fridge has a gray of its own, and is only a bit closer to NIGHT than the wall by day.
const NIGHT: Color = Color("0c0f1a")
const DARK: float = 0.52
const LIT: float = 0.25
const LIT_GRAY: String = "6c6c6c"

# The pictures of a place that aren't in one of its scenes: the ones on the cards of the menu
# and on the pages of a life.
const PICTURES: Dictionary = {
	"small_home": "home",
	"small_greeter": "greeter",
	"small_waiter": "restaurant",
	"small": "prison",
	"wide": "prison",
	"cell": "prison",
	"office": "release",
	"end": "end",
}

const SHADER: Shader = preload("res://heimatlos/palette.gdshader")

# The version that you picked. The Menu saves it in the settings.
static var picked: String = "muted"
# One for each place, see material_in().
static var _materials: Dictionary = {}


# From now on, everything that's drawn has these colors. The pictures change right away.
static func use(version: String) -> void:
	picked = version
	for place: String in _materials:
		_paint(place)


# What every picture in this place needs, except for the people. See person.gd for them.
static func material_in(place: String) -> ShaderMaterial:
	if not _materials.has(place):
		_materials[place] = ShaderMaterial.new()
		_materials[place].shader = SHADER
		_paint(place)
	return _materials[place]


# The same for one of the PICTURES. Any other picture doesn't need a material.
static func material_for(picture: Texture2D) -> ShaderMaterial:
	var file: String = picture.resource_path if picture != null else ""
	var name: String = file.get_file().get_basename()
	if not file.begins_with("res://heimatlos/images/") or not PICTURES.has(name):
		return null
	return material_in(PICTURES[name])


# The colors of the GRAYS in this place, and the one of LIT_GRAY after them.
static func shades(place: String) -> Array[Color]:
	var is_dark: bool = IN_THE_DARK.has(place)
	var wall: Color = Color(WALLS[IN_THE_DARK[place] if is_dark else place])
	var store: Color = Color(IN_THE_STORE[WALL])
	var result: Array[Color] = []
	for in_the_store: String in IN_THE_STORE:
		var shade: Color = Color(in_the_store)
		result.append(_rounded(Color.from_hsv(
				fposmod(shade.h - store.h + wall.h, 1),
				minf(shade.s * wall.s / store.s, 1),
				minf(shade.v * wall.v / store.v, 1))))
	result.append(_rounded(wall.lerp(NIGHT, LIT)))
	if is_dark:
		for i: int in 4:
			result[i] = _rounded(result[i].lerp(NIGHT, DARK))
	return result


# The shadow under someone's feet.
static func shadow_in(place: String) -> Color:
	return shades(place)[0]


# The color and its other shade for "der", "die", "das" or "plural". For more than one
# gender, like "der/das", it's these two for the left half, and then two for the right half.
static func of(article: String) -> Array[Color]:
	var colors: Dictionary = ALL[picked]
	var result: Array[Color] = []
	for part: String in article.split("/"):
		for color: String in colors.get("more than one", colors[part]) if "/" in article else colors[part]:
			result.append(Color(color))
	return result


static func _paint(place: String) -> void:
	var shown: Dictionary = ALL[ALL[picked].get("pictures", picked)]
	var grays: PackedColorArray = PackedColorArray((GRAYS + [LIT_GRAY]).map(func(gray: String) -> Color: return Color(gray)))
	_materials[place].set_shader_parameter("drawn", _all_in(ALL[ORIGINAL]) + grays)
	_materials[place].set_shader_parameter("shown", _all_in(shown) + PackedColorArray(shades(place)))


# The nearest color that a screen can show.
static func _rounded(color: Color) -> Color:
	return Color(color.to_html(false))


static func _all_in(version: Dictionary) -> PackedColorArray:
	var result: PackedColorArray = []
	for thing: String in ["der", "die", "das", "plural", "more than one", "vest"]:
		for color: String in version[thing]:
			result.append(Color(color))
	return result
