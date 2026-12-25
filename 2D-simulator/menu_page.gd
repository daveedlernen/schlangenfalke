extends Control
# A page with a title and cards to pick from. The main menu, the scenes of the 2D
# simulator and the lives of Heimatlos all look like this.

const CARD: PackedScene = preload("res://menu_card.tscn")

@onready var header: Panel = $Header
@onready var title: Label = $Header/Title
@onready var cards: GridContainer = $Cards


func set_title(new_title: String) -> void:
	$Header/Title.text = new_title


# On a wide screen, cards with a wide picture show that one instead.
func add_card(card_name: String, picture: Texture2D, picked: Callable, wide_picture: Texture2D = null, type: StringName = &"CardButton") -> void:
	var card: MenuCard = CARD.instantiate()
	card.theme_type_variation = type
	card.card_name = card_name
	card.small_picture = picture
	card.wide_picture = wide_picture
	card.pressed.connect(picked)
	$Cards.add_child(card)


func layout(wide: bool) -> void:
	header.offset_bottom = 84 if wide else 68
	title.offset_left = 32 if wide else 16
	title.add_theme_font_size_override("font_size", 30 if wide else 25)
	if wide and cards.get_child(0).wide_picture != null:
		_show_tiles()
	else:
		_show_rows(wide)


# The cards below each other.
func _show_rows(wide: bool) -> void:
	var gap: float = 28 if wide else 18
	var count: int = cards.get_child_count()
	var gaps: float = gap * (count - 1)
	var card_height: float = 164 if wide else 125 if size.x >= 350 else 86   # room for the name on a small phone
	# Smaller on a phone held sideways, so every card fits.
	card_height = minf(card_height, (size.y - header.offset_bottom - gaps - 40) / count)
	for card: MenuCard in cards.get_children():
		card.show_as_row(card_height, 28 if wide else 23, 32 if wide else 18)
	_place_cards(1, gap, Vector2(minf(760, size.x - 64) if wide else size.x - 32, count * card_height + gaps))
	if not wide:
		cards.position.y = header.offset_bottom + 24


# Two cards next to each other, with the wide pictures.
func _show_tiles() -> void:
	const GAP: float = 26
	var rows: int = ceili(cards.get_child_count() / 2.0)
	var picture: Vector2 = cards.get_child(0).wide_picture.get_size()   # they're all the same size
	var room: Vector2 = Vector2(size.x - 102 - GAP, size.y - header.offset_bottom - 60 - GAP * (rows - 1))
	room = room / Vector2(2, rows) - MenuCard.tile_size(Vector2.ZERO)
	var zoom: float = minf(minf(room.x / picture.x, room.y / picture.y), 4)
	# Whole pixels on the screen, like in the scenes, unless that makes it tiny.
	var density: float = get_window().content_scale_factor
	if zoom * density >= 2:
		zoom = floorf(zoom * density) / density
	for card: MenuCard in cards.get_children():
		card.show_as_tile(picture * zoom)
	_place_cards(2, GAP, MenuCard.tile_size(picture * zoom) * Vector2(2, rows) + Vector2(GAP, GAP * (rows - 1)))


func _place_cards(columns: int, gap: float, all: Vector2) -> void:
	cards.columns = columns
	cards.add_theme_constant_override("h_separation", int(gap))
	cards.add_theme_constant_override("v_separation", int(gap))
	cards.size = all
	cards.position.x = (size.x - all.x) / 2
	cards.position.y = header.offset_bottom + clampf((size.y - header.offset_bottom - all.y) / 2, 12, 96)
