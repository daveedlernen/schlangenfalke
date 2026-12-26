class_name Person
extends Node2D
# A skeleton with a coat and things to wear. Everyone at the door and in the cafeteria is
# one of these. The pictures of the things are images/wear/<view>/<name>.png. They're
# all the same size and fit over the same skeleton, so any of them go together.

const COATS: Array[String] = ["plum", "teal", "rust", "forest"]

# What there is to wear. Nobody has two things from the same row.
const WEAR: Dictionary = {
	"head": [
		"beanie", "flat_cap", "baseball_cap", "bowler", "straw_hat", "sun_hat", "beret", "fur_hat", "headscarf",
		"bike_helmet", "hair_bow", "flower", "headphones",
	],
	"eyes": ["round_glasses", "sunglasses", "monocle", "eye_patch"],
	"mouth": ["moustache", "beard", "pipe"],
	"neck": ["scarf", "tie", "bow_tie", "necklace", "apron"],
	"hand": ["backpack", "handbag", "briefcase", "umbrella", "cane", "balloon", "shopping_bag"],
}
# These are only on someone's head once in a while.
const RARE_HATS: Array[String] = [
	"top_hat", "tirol_hat", "cowboy_hat", "chef_hat", "hard_hat", "crown", "party_hat", "santa_hat",
]
const RARE: float = 0.15
# How many people wear something from each row.
const CHANCES: Dictionary = { "head": 0.65, "eyes": 0.35, "mouth": 0.3, "neck": 0.35, "hand": 0.4 }
# A full shopping bag always means that someone is leaving, so nobody has one by chance.
const NEVER_BY_CHANCE: Array[String] = ["shopping_bag"]

# Where the skeleton is in the pictures of the things. On the side they look to the right,
# and a customer looks to the left, so those are turned around.
const SKELETON: Dictionary = { "front": Vector2(18, 20), "side": Vector2(19, 20) }


# Someone with these things, and by chance some others that go with them. A text that
# already says who it is, like an old woman, doesn't get a beard by chance.
static func pick_clothes(wears: Array = []) -> Array:
	var result: Array = wears.duplicate()
	for row: String in WEAR:
		var options: Array = WEAR[row]
		if row == "head" and randf() < RARE:
			options = RARE_HATS
		if row == "mouth" and not wears.is_empty() or _row_is_taken(row, wears) or randf() >= CHANCES[row]:
			continue
		result.append(options.filter(func(thing: String) -> bool: return not thing in NEVER_BY_CHANCE).pick_random())
	return result


static func _row_is_taken(row: String, wears: Array) -> bool:
	return wears.any(func(thing: String) -> bool:
		return thing in WEAR[row] or (row == "head" and thing in RARE_HATS))


func dress(view: String, coat: String, wears: Array) -> void:
	for old: Node in get_children():
		old.free()
	_add("res://heimatlos/images/person_%s%s.png" % ["front_" if view == "front" else "", coat], Vector2.ZERO, false)
	for thing: String in wears:
		_add("res://heimatlos/images/wear/%s/%s.png" % [view, thing], -SKELETON[view], view == "side")


func _add(file: String, at: Vector2, turned: bool) -> void:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = load(file)
	sprite.centered = false
	sprite.position = at
	sprite.flip_h = turned
	add_child(sprite)
