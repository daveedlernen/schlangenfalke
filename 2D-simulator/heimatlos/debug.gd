extends RefCounted
# Shortcuts for trying things out, so that you don't have to play up to them. Each one
# starts with a made-up life, and your own life stays as it is.
#
# The list is a card on the main menu of every page except /main/.

# What's being worked on right now. It's the big card at the top, with a picture.
const FEATURED: String = "Greeter, level 1"

# What each one starts with:
#   job      otherwise you're a greeter
#   life     what's different from a new life, see new_life() in run.gd
#   today    the same for what happened today
#   goes     where you go after that, see go() in run.gd
#   page     one of the pages in life_page.gd
#   picture  every one can have it, but only the big card shows it
#   is_placeholder   it's grey in the list while the cashier is off, see has_cashier in run.gd.
#                    The guard is grey while has_guard is off
const SCENES: Dictionary = {
	"Prison": { "page": "show_new_life", "picture": "small" },
	"Release form": { "page": "show_release" },
	"Home, morning": { "picture": "small_home" },
	"Greeter, level 1": { "goes": "work", "picture": "small_greeter" },
	"Greeter, level 2": { "life": { "block": 1, "used": 4 }, "goes": "work" },
	"Greeter, level 3": {
		"life": { "shifts": 1, "block": 1, "place": "cafeteria" }, "today": { "worked": true, "soup": true }, "goes": "work",
	},
	"Greeter, level 4": {
		"life": { "shifts": 1, "block": 1, "used": 4, "place": "cafeteria" }, "today": { "worked": true, "soup": true }, "goes": "work",
	},
	"Security guard": { "job": "guard", "goes": "work" },
	"Cashier": { "job": "cashier", "goes": "work", "is_placeholder": true },
	"Cafeteria": { "life": { "block": 1, "used": 8, "hunger": 7 }, "goes": "cafeteria" },
	"Store": { "life": { "block": 2, "money": 15 }, "goes": "store" },
	"Interview": { "life": { "applied": true }, "goes": "interview", "is_placeholder": true },
	"Home, evening": { "life": { "block": 3, "hunger": 7, "fridge": { "apple": 1, "bread": 1, "sausage": 1 } } },
	"End of the day": {
		"life": { "day": 4, "block": 3, "money": 12, "hunger": 3, "place": "bed" },
		"today": { "money": 6, "worked": true, "earned": 9, "bought": { "bread": 4 }, "cat": true },
	},
	"End of the life": { "life": { "day": 12 }, "page": "show_life_over" },
}


# After this, Run has the made-up life. Returns the page to show, or "" for the place
# you're in.
static func start(scene_name: String) -> String:
	var scene: Dictionary = SCENES[scene_name]
	Run.start_made_up_life(scene.get("job", "greeter"))
	Run.life.merge(scene.get("life", {}).duplicate(true), true)
	Run.life["today"].merge(scene.get("today", {}).duplicate(true), true)
	if scene.has("goes"):
		Run.go(scene["goes"])
	return scene.get("page", "")


static func is_on(scene_name: String) -> bool:
	if SCENES[scene_name].get("job", "") == "guard":
		return Run.has_guard
	return Run.has_cashier or not SCENES[scene_name].has("is_placeholder")


static func picture(scene_name: String) -> Texture2D:
	return load("res://heimatlos/images/%s.png" % SCENES[scene_name]["picture"])
