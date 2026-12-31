extends ColorRect
# The picture goes dark when you leave a place, and the next one comes back out of the dark. It takes
# a few steps, the way old games do it: with each one, every shade of the room becomes the next
# darker one. What isn't part of the room, like people, is gone last.
#
# It has a z_index of 6 in life_screen.tscn, above the things in a scene. The arrows have the same,
# and are above it because they come after it.

# How long you see each step, in seconds. It's slow at first and then faster, and the other way
# around when it gets light.
const EASE: Array[float] = [0.14, 0.11, 0.08, 0.05, 0.03]
# How long it stays dark.
const DARK: float = 0.18


# "walls" is one of the WALLS in palette.gd, or "" for a place without any.
func fall(walls: String) -> void:
	_use(walls)
	for i: int in EASE.size():
		_show_step(i + 1)
		await _wait(EASE[i])


func lift(walls: String) -> void:
	_use(walls)
	await _wait(DARK)
	for i: int in range(EASE.size() - 1, -1, -1):
		_show_step(i)
		if i > 0:
			await _wait(EASE[i])


func _use(walls: String) -> void:
	var shades: Array[Color] = Palette.shades(walls if not walls.is_empty() else "store")
	material.set_shader_parameter("shades", PackedColorArray(shades.slice(0, EASE.size())))
	material.set_shader_parameter("night", Palette.NIGHT)


func _show_step(step: int) -> void:
	visible = step > 0
	material.set_shader_parameter("step", step)


# A tween ends with the screen it's on, so nothing goes on after you've left.
func _wait(seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(seconds)
	await tween.finished
