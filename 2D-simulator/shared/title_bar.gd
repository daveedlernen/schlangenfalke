class_name TitleBar
extends Panel
# The bar on top of a page, with its title. The Menu button is on top of it, see settings_menu.gd.

@onready var title: Label = $Title


func set_title(new_title: String) -> void:
	$Title.text = new_title


func layout(wide: bool) -> void:
	size.y = 84 if wide else 68
	title.offset_left = 32 if wide else 16
	title.add_theme_font_size_override("font_size", 30 if wide else 25 if size.x >= 350 else 22)
