extends Control
# A page with a title and cards to pick from. The main menu and the first page of every
# game look like this.

const CARD: PackedScene = preload("res://menu/menu_card.tscn")

# How big the wide pictures are, if the cards have them.
var wide_size: Vector2 = Vector2.ZERO
# How many cards without pictures are next to each other.
var name_columns: int = 1
# The card above all the others, or null.
var big_card: MenuCard = null
# The small button below all the cards, or null.
var small_button: Button = null

@onready var bar: TitleBar = $Bar
@onready var cards: GridContainer = $Cards


func set_title(title: String) -> void:
	$Bar.set_title(title)


# On a wide screen, cards with a wide picture show that one instead.
func add_card(card_name: String, picture: Texture2D, picked: Callable, wide_picture: Texture2D = null, type: StringName = &"CardButton") -> void:
	var card: MenuCard = _new_card(card_name, picked, type)
	card.small_picture = picture
	card.wide_picture = wide_picture
	if wide_picture != null:
		wide_size = wide_picture.get_size()
	$Cards.add_child(card)


# A card for a game without pictures. It has a few words in that place, or emoji. See
# menu_card.gd for "letter_size".
func add_word_card(card_name: String, words: String, small_words: String, letter_size: float, picked: Callable, type: StringName) -> void:
	var card: MenuCard = _new_card(card_name, picked, type)
	card.words = words
	card.small_words = small_words
	card.letter_size = letter_size
	$Cards.add_child(card)


# A card with only a name, and maybe a small note on the right.
func add_name(card_name: String, note: String, picked: Callable, is_on: bool = true) -> void:
	var card: MenuCard = _new_card(card_name, picked, &"CardButton")
	card.note = note
	if not is_on:
		card.ready.connect(card.set_grey.bind(true))
	$Cards.add_child(card)


# A card with a small picture above all the others, and as wide as all of them together.
func add_big_card(card_name: String, picture: Texture2D, picked: Callable) -> void:
	big_card = _new_card(card_name, picked, &"CardButton")
	big_card.small_picture = picture
	add_child(big_card)


# A button that doesn't open anything, so it looks like the ones in the games and not like a card.
func add_small_button(text: String, picked: Callable) -> void:
	small_button = Button.new()
	small_button.text = text
	small_button.focus_mode = Control.FOCUS_NONE
	small_button.pressed.connect(picked)
	add_child(small_button)


func _new_card(card_name: String, picked: Callable, type: StringName) -> MenuCard:
	var card: MenuCard = CARD.instantiate()
	card.theme_type_variation = type
	card.card_name = card_name
	card.pressed.connect(picked)
	return card


func _only_names() -> bool:
	return cards.get_children().all(func(card: MenuCard) -> bool: return not card.has_picture())


func layout(wide: bool) -> void:
	bar.layout(wide)
	if wide and wide_size != Vector2.ZERO:
		if size.y >= 500:
			_show_tiles()
		else:
			_show_rows(wide, 125, 18, 23, 2)   # a phone held sideways
	elif _only_names():
		# A phone held sideways has room for more of them next to each other.
		var is_low: bool = size.y < 500 and name_columns > 1
		var font_size: int = 24 if wide else 20
		if name_columns > 1:
			font_size = 21 if wide and not is_low else 17
		_show_rows(wide, 76 if wide else 64, 18 if wide else 12, font_size, name_columns * (2 if is_low else 1))
	elif wide:
		_show_rows(wide, 164, 28, 28)
	else:
		_show_rows(wide, 125 if size.x >= 350 else 86, 18, 23)   # room for the name on a small phone


# The cards below each other, with the name next to the picture.
func _show_rows(wide: bool, card_height: float, gap: float, font_size: int, columns: int = 1) -> void:
	var rows: int = ceili(cards.get_child_count() / float(columns))
	# Closer together in a low window, so that there's room for the names above the small button.
	var is_tight: bool = small_button != null and size.y < (800 if wide else 700)
	if is_tight:
		gap = 10 if wide else 8
	var gaps: float = gap * (rows - 1)
	var big_height: float = 0
	if big_card != null:
		big_height = minf(125, size.y * 0.2)
		big_card.show_as_row(big_height, 23, 18)
		gaps += gap
	var button_room: float = 0
	if small_button != null:
		button_room = 120 if wide and not is_tight else 80
	# Smaller on a phone held sideways, so every card fits.
	card_height = minf(card_height, (size.y - bar.size.y - big_height - gaps - 40 - button_room) / rows)
	for card: MenuCard in cards.get_children():
		card.show_as_row(card_height, font_size, 32 if wide and columns == 1 else 18)
	_place_cards(columns, gap, Vector2(minf(760, size.x - 64) if wide else size.x - 32, big_height + rows * card_height + gaps))
	if _only_names() or not wide:
		cards.position.y = minf(cards.position.y, bar.size.y + (40 if wide else 24))
	if big_card != null:
		big_card.position = cards.position
		big_card.size = Vector2(cards.size.x, big_height)
		cards.position.y += big_height + gap
		cards.size.y -= big_height + gap
	if small_button != null:
		small_button.add_theme_font_size_override("font_size", 18 if wide else 16)
		small_button.size = Vector2(210, 46) if wide else Vector2(184, 44)
		small_button.position = Vector2((size.x - small_button.size.x) / 2, cards.position.y + cards.size.y + (18 if is_tight else 34 if wide else 30))


# Two cards next to each other, with the wide pictures. One without a picture is as low as
# its name, below the others.
func _show_tiles() -> void:
	const GAP: float = 26
	var tiles: Array = cards.get_children().filter(func(card: MenuCard) -> bool: return card.has_picture())
	var rows: int = ceili(tiles.size() / 2.0)
	var picture: Vector2 = wide_size
	var names: float = 0.0 if tiles.size() == cards.get_child_count() else MenuCard.NAME_HEIGHT + GAP
	var room: Vector2 = Vector2(size.x - 102 - GAP, size.y - bar.size.y - 60 - GAP * (rows - 1) - names)
	room = room / Vector2(2, rows) - MenuCard.tile_size(Vector2.ZERO)
	var zoom: float = minf(minf(room.x / picture.x, room.y / picture.y), 4)
	# Whole pixels on the screen, like in the scenes, unless that makes it tiny.
	var density: float = get_window().content_scale_factor
	if zoom * density >= 2:
		zoom = floorf(zoom * density) / density
	for card: MenuCard in cards.get_children():
		if card.has_picture():
			card.show_as_tile(picture * zoom)
		else:
			card.show_as_row(MenuCard.NAME_HEIGHT, 26, 22)
	_place_cards(2, GAP, MenuCard.tile_size(picture * zoom) * Vector2(2, rows) + Vector2(GAP, GAP * (rows - 1) + names))


func _place_cards(columns: int, gap: float, all: Vector2) -> void:
	cards.columns = columns
	cards.add_theme_constant_override("h_separation", int(gap))
	cards.add_theme_constant_override("v_separation", int(gap))
	cards.size = all
	cards.position.x = (size.x - all.x) / 2
	cards.position.y = bar.size.y + clampf((size.y - bar.size.y - all.y) / 2, 12, 96)
