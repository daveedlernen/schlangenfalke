extends RefCounted
# Shortcuts for trying things out, so that you don't have to play up to them. Each one
# starts with a made-up life, and your own life stays as it is.
#
# The list is a card on the main menu of every page except /main/.

# What's being worked on right now. It's the big card at the top, with a picture.
const FEATURED: String = "Waiter, level 1"

# What each one starts with:
#   job      one of the JOBS in life_scene.gd, if it isn't the greeter
#   goes     where you've been since you woke up, one place after the other, see DAY in run.gd
#   life     what else is different from a new life, see new_life() in run.gd
#   today    the same for what happened today
#   page     one of the pages in life_page.gd
#   picture  every one can have it, but only the big card shows it
const SCENES: Dictionary = {
	"Prison": { "page": "show_new_life", "picture": "small" },
	"Release form": { "page": "show_release" },
	"Home, morning": { "picture": "small_home" },
	"Greeter, level 1": { "goes": ["work"], "picture": "small_greeter" },
	"Greeter, level 2": { "goes": ["work"], "life": { "used": 4 } },
	"Greeter, level 3": { "goes": ["work", "cafeteria", "work"], "today": { "soup": true } },
	"Greeter, level 4": { "goes": ["work", "cafeteria", "work"], "life": { "used": 4 }, "today": { "soup": true } },
	"Waiter, level 1": { "job": "waiter", "goes": ["work"], "picture": "small_waiter" },
	"Waiter, level 2": { "job": "waiter", "goes": ["work", "cafeteria", "work"], "today": { "soup": true } },
	"Waiter, level 3": { "job": "waiter", "goes": ["work"], "life": { "day": 2, "shifts": 3 } },
	"Waiter, level 4": { "job": "waiter", "goes": ["work", "cafeteria", "work"], "life": { "day": 2, "shifts": 4 }, "today": { "soup": true } },
	"Waiter, normal": { "job": "waiter", "goes": ["work"], "life": { "knows_german": true } },
	"Cafeteria": { "goes": ["work", "cafeteria"] },
	"Store": { "goes": ["work", "cafeteria", "work", "store"], "life": { "money": 15 } },
	"Home, evening": { "life": { "block": 3, "fridge": { "apple": 1, "bread": 1, "sausage": 1 } } },
	"End of the day": {
		"life": { "day": 4, "block": 3, "money": 12, "place": "bed" },
		"today": { "money": 6, "worked": true, "earned": 9, "bought": { "bread": 4 }, "cat": true },
	},
	"End of the life": { "life": { "day": 12 }, "page": "show_life_over" },
}


# After this, Run has the made-up life. Returns the page to show, or "" for the place
# you're in.
static func start(scene_name: String) -> String:
	var scene: Dictionary = SCENES[scene_name]
	Run.start_made_up_life(scene.get("job", "greeter"))
	for place: String in scene.get("goes", []):
		Run.go(place)
	Run.life.merge(scene.get("life", {}).duplicate(true), true)
	Run.life["today"].merge(scene.get("today", {}).duplicate(true), true)
	return scene.get("page", "")


static func picture(scene_name: String) -> Texture2D:
	return load("res://heimatlos/images/%s.png" % SCENES[scene_name]["picture"])
