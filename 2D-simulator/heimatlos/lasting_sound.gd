class_name LastingSound
extends AudioStreamPlayer
# A sound that goes on when the screen it started on is gone.


static func play_one_of(sounds: Array[AudioStream], tree: SceneTree) -> void:
	var player: LastingSound = LastingSound.new()
	player.stream = sounds.pick_random()
	player.finished.connect(player.queue_free)
	tree.root.add_child(player)
	player.play()
