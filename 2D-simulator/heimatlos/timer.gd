extends PanelContainer
# How much time is left, between the Phrases and the Menu buttons, in a place that has a
# timer. See seconds_left() in places/life_scene.gd.
#
# It has a z_index of 7 in timer.tscn, above the scene and below the list of phrases.

const WIDTH: float = 84

@onready var label: Label = $Label


func show_seconds(seconds: float) -> void:
	var whole: int = ceili(seconds)
	label.text = "%d:%02d" % [whole / 60, whole % 60]


# It's dark while it stands still.
func show_running(is_running: bool) -> void:
	label.modulate.a = 1.0 if is_running else 0.45


# "from" and "to" are where the space for it starts and ends.
func layout(from: float, to: float, at: Rect2) -> void:
	size = Vector2(minf(WIDTH, to - from - 8), at.size.y)
	position = Vector2(roundf((from + to - size.x) / 2), at.position.y)
