extends Button
# In voice mode, this brings the text box back, so that you can type one sentence.


# A keyboard made of blocks, like the rest of the pixel art.
func _draw() -> void:
	var color: Color = get_theme_color("font_disabled_color" if disabled else "font_color")
	var corner: Vector2 = (size / 2 - Vector2(14, 9)).floor()
	for part: Rect2 in [
		Rect2(0, 0, 14, 1), Rect2(0, 8, 14, 1), Rect2(0, 1, 1, 7), Rect2(13, 1, 1, 7),   # the edge
		Rect2(2, 2, 1, 1), Rect2(4, 2, 1, 1), Rect2(6, 2, 1, 1), Rect2(8, 2, 1, 1), Rect2(10, 2, 2, 1),
		Rect2(2, 4, 2, 1), Rect2(5, 4, 1, 1), Rect2(7, 4, 1, 1), Rect2(9, 4, 1, 1), Rect2(11, 4, 1, 1),
		Rect2(4, 6, 6, 1),   # the space bar
	]:
		draw_rect(Rect2(corner + part.position * 2, part.size * 2), color)
