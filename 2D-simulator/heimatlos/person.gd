class_name Person
extends Node2D
# A skeleton with things to wear. Everyone at the door and in the cafeteria is one of these.
#
# The greeter's customers and the people in the cafeteria have the new look, see show_person()
# and show_at_table(). The guard and the cashier still have the old one, see dress(). There,
# everyone has a coat, and the pictures of the things are images/wear/side/<name>.png. They're
# all the same size and fit over the same skeleton, so any of them go together.

const COATS: Array[String] = ["plum", "teal", "rust", "forest"]

# Everyone you meet is rolled by chance, see roll(). Whether someone is a man, a woman or
# non-binary is only about how they look, and nobody asks. 2 in 100 are non-binary, and the
# rest are men and women, half and half.
const NONBINARY: float = 0.02
# How tall people are on average, and how far apart they usually are, in centimeters.
const HEIGHTS: Dictionary = { "male": [175.3, 7.48], "female": [161.3, 6.9] }
# From this height up someone has the eyes called 100 and the taller head, and below it the
# eyes called 50. That's 100 for about 5 in 6 men, and 50 for about 5 in 6 women.
const TALL: float = 168.3

# The color of someone's bone is two steps, from -5 to 5: from warm to cool, and from dark
# to light. 0 is Heimatlos. Each step has the color of the bone and of its shadow.
const LAST_STEP: int = 5
# How far from Heimatlos people usually are. The last steps come up about 1 in 200 times.
const SPREAD: float = 1.75
const WARM_TO_COOL: Array[Array] = [
	["edd9a6", "bda87a"], ["efdfb5", "c0ae87"], ["f0e3c3", "c2b394"], ["f0e7d0", "c3b8a0"], ["efeadc", "c3bcab"],
	["ecedf0", "bec1ca"],
	["eaeefb", "bbc3dd"], ["e0e8fd", "b2bddb"], ["d5e1fe", "a7b4d8"], ["c9d9ff", "9babd5"], ["bcd0ff", "8ea1d0"],
]
const DARK_TO_LIGHT: Array[Array] = [
	["d9dbe1", "aeafb4"], ["dddfe4", "b1b2b6"], ["e1e2e7", "b4b5b9"], ["e4e6ea", "b6b8bb"], ["e8e9ed", "bababe"],
	["ecedf0", "bec1ca"],
	["f0f1f3", "c2c5ce"], ["f4f4f6", "c6c9d1"], ["f7f8f9", "cacdd4"], ["fbfbfc", "ced1d7"], ["ffffff", "d3d5da"],
]
# What's left of someone's own color, and what is added to the red, green and blue of the
# bone and of its shadow. In the end everyone is the same black.
const HEALTH: Dictionary = {
	"healthy": { "own": 1.0, "adds": [[0, 0, 0], [0, 0, 0]] },
	"sick": { "own": 0.8, "adds": [[-11, 6, -22], [-12, 7, -30]] },
	"dying": { "own": 0.4, "adds": [[0, 0, 0], [0, 0, 0]] },
	"dead": { "own": 0.0, "adds": [[0, 0, 0], [0, 0, 0]] },
}

# What there is to wear, with its German noun. Nobody has two things from the same row.
# "article" is the color, see palette.gd. "who" is there if only men or only women have it. Non-binary people can have anything.
# The "rare" hats are only on someone's head once in a while, and what's "at_mouth" is held
# up so high that there's no room for something in the mouth.
const THINGS: Dictionary = {
	"beanie": { "row": "head", "article": "die", "noun": "Mütze" },
	"baseball_cap": { "row": "head", "article": "der", "noun": "Hut" },
	"beret": { "row": "head", "article": "der", "noun": "Hut" },
	"fur_hat": { "row": "head", "article": "die", "noun": "Pelzmütze" },
	"straw_hat": { "row": "head", "article": "der", "noun": "Strohhut" },
	"bike_helmet": { "row": "head", "article": "der", "noun": "Fahrradhelm" },
	"headphones": { "row": "head", "article": "der", "noun": "Kopfhörer" },
	"bowler": { "row": "head", "article": "der", "noun": "Hut", "who": "male" },
	"flat_cap": { "row": "head", "article": "der", "noun": "Hut", "who": "male" },
	"headscarf": { "row": "head", "article": "das", "noun": "Kopftuch", "who": "female" },
	"sun_hat": { "row": "head", "article": "der", "noun": "Sonnenhut", "who": "female" },
	"hair_bow": { "row": "head", "article": "die", "noun": "Haarschleife", "who": "female" },
	"flower": { "row": "head", "article": "die", "noun": "Blume", "who": "female" },
	"headband": { "row": "head", "article": "das", "noun": "Stirnband" },
	"earmuffs": { "row": "head", "article": "plural", "noun": "Ohrenschützer" },
	"earrings": { "row": "head", "article": "plural", "noun": "Ohrringe" },
	"tiara": { "row": "head", "article": "das", "noun": "Diadem", "who": "female" },
	"cowboy_hat": { "row": "head", "article": "der", "noun": "Cowboyhut", "rare": true },
	"hard_hat": { "row": "head", "article": "der", "noun": "Schutzhelm", "rare": true },
	"party_hat": { "row": "head", "article": "der", "noun": "Partyhut", "rare": true },
	"chef_hat": { "row": "head", "article": "die", "noun": "Kochmütze", "rare": true },
	"crown": { "row": "head", "article": "die", "noun": "Krone", "rare": true },
	"top_hat": { "row": "head", "article": "der", "noun": "Zylinder", "who": "male", "rare": true },
	"tirol_hat": { "row": "head", "article": "der", "noun": "Tirolerhut", "who": "male", "rare": true },

	"round_glasses": { "row": "eyes", "article": "die", "noun": "Brille" },
	"sunglasses": { "row": "eyes", "article": "die", "noun": "Sonnenbrille" },
	"eye_patch": { "row": "eyes", "article": "die", "noun": "Augenklappe" },
	"monocle": { "row": "eyes", "article": "das", "noun": "Monokel", "who": "male" },

	"pipe": { "row": "mouth", "article": "die", "noun": "Pfeife", "who": "male", "smokes": true },
	"cigarillo": { "row": "mouth", "article": "der/das", "noun": "Zigarillo", "smokes": true },
	"gum": { "row": "mouth", "article": "der/das", "noun": "Kaugummi" },

	"scarf": { "row": "neck", "article": "der", "noun": "Schal" },
	"neckerchief": { "row": "neck", "article": "das", "noun": "Halstuch" },
	"apron": { "row": "neck", "article": "die", "noun": "Schürze" },
	"choker": { "row": "neck", "article": "der", "noun": "Choker" },
	"tie": { "row": "neck", "article": "die", "noun": "Krawatte", "who": "male" },
	"bow_tie": { "row": "neck", "article": "die", "noun": "Fliege", "who": "male" },
	"necklace": { "row": "neck", "article": "die", "noun": "Halskette", "who": "female" },

	"backpack": { "row": "hand", "article": "der", "noun": "Rucksack" },
	"umbrella": { "row": "hand", "article": "der", "noun": "Regenschirm" },
	"cane": { "row": "hand", "article": "der", "noun": "Stock" },
	"balloon": { "row": "hand", "article": "der", "noun": "Luftballon" },
	"briefcase": { "row": "hand", "article": "die", "noun": "Aktentasche", "who": "male" },
	"handbag": { "row": "hand", "article": "die", "noun": "Handtasche", "who": "female" },
	"skateboard": { "row": "hand", "article": "das", "noun": "Skateboard" },
	"bracelet": { "row": "hand", "article": "das", "noun": "Armband" },
	"crutches": { "row": "hand", "article": "plural", "noun": "Krücken" },
	"balloons": { "row": "hand", "article": "plural", "noun": "Luftballons" },
	"book": { "row": "hand", "article": "das", "noun": "Buch", "at_mouth": true },
	"phone": { "row": "hand", "article": "das", "noun": "Handy", "at_mouth": true },
	"present": { "row": "hand", "article": "das", "noun": "Geschenk", "at_mouth": true },
	"gloves": { "row": "hand", "article": "plural", "noun": "Handschuhe", "at_mouth": true },
	"flowers": { "row": "hand", "article": "plural", "noun": "Blumen", "at_mouth": true },
	"yogurt": { "row": "hand", "article": "der/das", "noun": "Joghurt", "at_mouth": true },
	"scepter": { "row": "hand", "article": "der/das", "noun": "Zepter", "at_mouth": true },
	"lasso": { "row": "hand", "article": "der/das", "noun": "Lasso", "at_mouth": true },
	"cola": { "row": "hand", "article": "die/das", "noun": "Cola", "at_mouth": true },
	"cookie": { "row": "hand", "article": "der/das", "noun": "Keks", "at_mouth": true },
	"shopping_bag": { "row": "hand", "article": "die", "noun": "Einkaufstasche", "at_mouth": true },
}
# How many people wear something from each row, and how many of the hats are rare ones.
# The mouth is last because of what's "at_mouth".
const CHANCES: Dictionary = { "head": 0.65, "eyes": 0.35, "neck": 0.35, "hand": 0.4, "mouth": 0.3 }
const RARE: float = 0.15
# A full shopping bag always means that someone is leaving, so nobody has one by chance. The
# choker is only for the greeter's customers, and has no picture from the front. The chef's hat
# is kept for a job.
const NEVER_BY_CHANCE: Array[String] = ["shopping_bag", "choker", "chef_hat"]

# The pictures of the new look are images/people/<name>.png. A person is 24 pixels wide and 32
# tall and looks to the left, and there's more room around them for things that stick out.
# The left half is for the eyes called 50 and the right half for the ones called 100.
# What someone holds comes with the whole body, because that's different with a bag in both
# arms and with a hand in the air. The upper half is behind what's around the neck, and the
# lower half, with the arm, is in front of it.
# images/people/front/<name>.png is the same from the front, for someone at a table. They have
# their hands on it, so there's only what's on the head, over the eyes and around the neck.
# The greeter's ITEMS in rules.gd are there too, without a hand, for the rulebook. And
# images/people/with_bag/<name>.png is one of them on someone who also has a full shopping bag.
const WIDTH: int = 24
const ROOM: Vector2 = Vector2(12, 16)   # how much there is on the left and above
const EMPTY_HANDS: String = "empty"
const FRAME: Vector2 = Vector2(40, 50)   # one person in a picture
# Where the head ends in a picture from the front and in one from the side.
const FRONT_HEAD_ENDS: float = 29
const SIDE_HEAD_ENDS: float = 30
const HEAD_HEIGHT: int = 14   # without the body below it
# Someone with a full bag leans over it, so what's around the neck is this much further back.
const LEANS: Dictionary = { "shopping_bag": 3 }
const SHADER: Shader = preload("res://heimatlos/person.gdshader")

# Where the skeleton is in the old pictures of the things. They look to the right, and a
# customer looks to the left, so they're turned around.
const SKELETON: Vector2 = Vector2(19, 20)


# Someone new. If a text already says who it is or what they have on, that stays, and only
# the rest is by chance. "eyes" is 50 or 100, and "bone" is the two steps for bone_colors().
# "from" is all there is to wear by chance, if that isn't everything.
static func roll(wears: Array = [], gender: String = "", from: Array = []) -> Dictionary:
	var who: String = _pick_gender() if gender.is_empty() else gender
	return {
		"gender": who,
		"eyes": 100 if _pick_height(who) >= TALL else 50,
		"bone": [_pick_step(), _pick_step()],
		"wears": _pick_clothes(wears, who, not gender.is_empty(), from),
	}


# Heimatlos has the eyes that go with their gender, and either ones if they're non-binary.
static func eyes_of_heimatlos(gender: String) -> int:
	return { "male": 100, "female": 50 }.get(gender, [50, 100].pick_random())


# The color of the bone and of its shadow, for the two steps from roll().
static func bone_colors(steps: Array, health: String = "healthy") -> Array[Color]:
	var result: Array[Color] = []
	for part: int in 2:
		var warm: Color = Color(WARM_TO_COOL[steps[0] + LAST_STEP][part])
		var light: Color = Color(DARK_TO_LIGHT[steps[1] + LAST_STEP][part])
		var middle: Color = Color(WARM_TO_COOL[LAST_STEP][part])
		var color: Color = Color.BLACK
		for i: int in 3:
			var own: float = clampf(warm[i] + light[i] - middle[i], 0, 1) * 255
			color[i] = clampi(roundi(own * HEALTH[health]["own"]) + HEALTH[health]["adds"][part][i], 0, 255) / 255.0
		result.append(color)
	return result


# The colors of something to wear, see Palette.of().
static func colors_of(thing: String) -> Array[Color]:
	return Palette.of(THINGS[thing]["article"])


# Only the thing itself, for a list. It needs the material from paint(). It's from the front, but
# what's around the neck is from the side, because the table cuts off an apron in the front one.
static func picture_of(thing: String) -> AtlasTexture:
	var folder: String = "" if THINGS[thing]["row"] == "neck" else "front/"
	return _cut_out(load("res://heimatlos/images/people/%s%s.png" % [folder, thing]))


# Only the head of someone who looks to the left.
static func picture_of_head() -> AtlasTexture:
	return _cut_out(load("res://heimatlos/images/people/%s.png" % EMPTY_HANDS), HEAD_HEIGHT)


# What's in the left half of the picture, without the empty room around it.
static func _cut_out(picture: Texture2D, tallest: int = 1000) -> AtlasTexture:
	var half: Rect2i = Rect2i(0, 0, picture.get_width() / 2, picture.get_height())
	var used: Rect2i = picture.get_image().get_region(half).get_used_rect()
	used.size.y = mini(used.size.y, tallest)
	var result: AtlasTexture = AtlasTexture.new()
	result.atlas = picture
	result.region = used
	return result


# The colors of something to wear, for its picture.
static func paint(thing: String) -> ShaderMaterial:
	var result: ShaderMaterial = ShaderMaterial.new()
	result.shader = SHADER
	var colors: Array[Color] = colors_of(thing)
	result.set_shader_parameter("thing", colors[0])
	result.set_shader_parameter("thing_shade", colors[1])
	if colors.size() == 4:
		result.set_shader_parameter("other_half", colors[2])
		result.set_shader_parameter("other_half_shade", colors[3])
	return result


# Where the middle of a thing is in its picture, in pixels from the left. Its own two colors
# are the red and the dark red ones.
static func _middle_of(picture: Texture2D, column: int) -> float:
	var image: Image = picture.get_image()
	var width: int = image.get_width() / 2
	var columns: Array = range(column * width, (column + 1) * width).filter(func(x: int) -> bool:
		return range(image.get_height()).any(func(y: int) -> bool:
			var color: Color = image.get_pixel(x, y)
			return color.a > 0 and color.r > 0.4 and color.g + color.b == 0))
	return (columns[0] + columns[-1] + 1) / 2.0


static func _pick_gender() -> String:
	return "nonbinary" if randf() < NONBINARY else HEIGHTS.keys().pick_random()


# Non-binary people can be as tall as anyone.
static func _pick_height(gender: String) -> float:
	var height: Array = HEIGHTS[gender if HEIGHTS.has(gender) else HEIGHTS.keys().pick_random()]
	return randfn(height[0], height[1])


static func _pick_step() -> int:
	var step: int = roundi(randfn(0, SPREAD))
	return step if absi(step) <= LAST_STEP else _pick_step()


# If a text says who it is, like a boy or an old woman, they don't smoke by chance.
static func _pick_clothes(wears: Array, gender: String, is_told: bool, from: Array) -> Array:
	var result: Array = wears.duplicate()
	var things: Array = from
	if things.is_empty():
		things = THINGS.keys().filter(func(thing: String) -> bool: return not thing in NEVER_BY_CHANCE)
	var has_rare: bool = things.any(func(thing: String) -> bool: return THINGS[thing].has("rare"))
	for row: String in CHANCES:
		var is_taken: bool = result.any(func(thing: String) -> bool:
			return THINGS[thing]["row"] == row or row == "mouth" and THINGS[thing].has("at_mouth"))
		if is_taken or randf() >= CHANCES[row]:
			continue
		var is_rare: bool = has_rare and row == "head" and randf() < RARE
		var options: Array = things.filter(func(thing: String) -> bool:
			return THINGS[thing]["row"] == row and THINGS[thing].has("rare") == is_rare \
					and _can_wear(thing, gender) \
					and not (THINGS[thing].has("smokes") and (is_told or not wears.is_empty())))
		if not options.is_empty():
			result.append(options.pick_random())
	return result


static func _can_wear(thing: String, gender: String) -> bool:
	return gender == "nonbinary" or THINGS[thing].get("who", gender) == gender


# The new look, from the side, for someone from roll(). The shadow on the floor has the color
# of the place, see shadow_in() in palette.gd.
func show_person(person: Dictionary, shadow: Color) -> void:
	for old: Node in get_children():
		old.free()
	var wears: Array = person["wears"]
	var in_hand: Array = wears.filter(func(thing: String) -> bool: return THINGS[thing]["row"] == "hand")
	var body: String = EMPTY_HANDS if in_hand.is_empty() else in_hand[0]
	_put(body, person, 2, 0).material.set_shader_parameter("floor_shadow", shadow)
	for thing: String in wears:
		if THINGS[thing]["row"] == "neck":
			_put(thing, person).position.x += LEANS.get(body, 0)
	_put(body, person, 2, 1)
	for thing: String in in_hand.slice(1):
		_put(thing, person, 1, 0, "with_bag/")
	for row: String in ["eyes", "mouth", "head"]:
		for thing: String in wears:
			if THINGS[thing]["row"] == row:
				_put(thing, person)


# The new look, from the front, for someone from roll() who sits at a table. The table hides
# everything below the hands. With "turns", only the head is from the side: -1 looks to the left
# and 1 to the right.
func show_at_table(person: Dictionary, turns: float = 0) -> void:
	for old: Node in get_children():
		old.free()
	var body: Sprite2D = _put(EMPTY_HANDS, person, 1, 0, "front/")
	if turns != 0:
		_cut(body, FRONT_HEAD_ENDS, FRAME.y)
		var head: Sprite2D = _put(EMPTY_HANDS, person)
		_cut(head, 0, SIDE_HEAD_ENDS)
		_turn_head(head, turns)
	for row: String in ["neck", "eyes", "head"]:
		for thing: String in person["wears"]:
			if THINGS[thing]["row"] != row:
				continue
			if turns != 0 and row != "neck":
				_turn_head(_put(thing, person), turns)
			else:
				_put(thing, person, 1, 0, "front/")


# Only these rows of the picture, up to the last one.
func _cut(sprite: Sprite2D, first: float, last: float) -> void:
	var column: int = sprite.frame_coords.x
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.region_enabled = true
	sprite.region_rect = Rect2(column * FRAME.x, first, FRAME.x, last - first)
	sprite.position.y += first


# Puts something from the side, which looks to the left, on the neck of someone from the front.
# The neck is one pixel higher there.
func _turn_head(sprite: Sprite2D, turns: float) -> void:
	sprite.flip_h = turns > 0
	sprite.position += Vector2(5 if turns > 0 else -2, FRONT_HEAD_ENDS - SIDE_HEAD_ENDS)


func _put(thing: String, person: Dictionary, halves: int = 1, half: int = 0, folder: String = "") -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = load("res://heimatlos/images/people/%s%s.png" % [folder, thing])
	sprite.hframes = 2
	sprite.vframes = halves
	sprite.frame_coords = Vector2i(1 if person["eyes"] == 100 else 0, half)
	sprite.centered = false
	sprite.position = -ROOM
	var colors: ShaderMaterial = ShaderMaterial.new()
	colors.shader = SHADER
	if thing != EMPTY_HANDS:
		colors = paint(thing)
		if "/" in THINGS[thing]["article"]:
			colors.set_shader_parameter("middle", _middle_of(sprite.texture, sprite.frame_coords.x))
	var bone: Array[Color] = bone_colors(person["bone"])
	colors.set_shader_parameter("bone", bone[0])
	colors.set_shader_parameter("bone_shadow", bone[1])
	sprite.material = colors
	add_child(sprite)
	return sprite


# The old look. The newer things don't have a picture there.
func dress(coat: String, wears: Array) -> void:
	for old: Node in get_children():
		old.free()
	_add("res://heimatlos/images/person_%s.png" % coat, Vector2.ZERO, false)
	for thing: String in wears:
		var file: String = "res://heimatlos/images/wear/side/%s.png" % thing
		if ResourceLoader.exists(file):
			_add(file, -SKELETON, true)


func _add(file: String, at: Vector2, turned: bool) -> void:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = load(file)
	sprite.centered = false
	sprite.position = at
	sprite.flip_h = turned
	add_child(sprite)
