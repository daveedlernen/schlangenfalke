class_name Rooms
extends RefCounted

# The whole "map" as data. Add a room = add an entry. That's it.
const DEFINITIONS: Dictionary = {
	
	"cave_0": {
		"opening_file": "res://rooms/cave_0.txt",
		"total_eggs": 1,
		#"exits": { "passage": "cave_2" },        # exit name "exits": { "passage": "cave_2" }-> destination room id
	},
	"cave_1": {
		"opening_file": "res://rooms/cave_1.txt",
		"total_eggs": 2,
		#"exits": { "passage": "cave_2" },        # exit name "exits": { "passage": "cave_2" }-> destination room id
	},
	"cave_2": {
		"opening_file": "res://rooms/cave_2.txt",
		"total_eggs": 1,
		#"exits": { "passage": "cave_1" },        # can go back
	},
}

const STARTING_ROOM: String = "cave_0"
