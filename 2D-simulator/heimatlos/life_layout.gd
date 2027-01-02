extends Node
# Where everything on the life screen goes, and how big it is. There are three ways:
#   on a wide screen     the text is next to the picture, and the box is below both
#   on a phone           the text is below the picture, and the box below that
#   on a phone with the  the same, but with a darker part at the bottom instead of the box. That's for
#   big button           voice mode
# What's there at all, and what the buttons say, is in life_screen.gd.

const STATUS_HEIGHT: float = 78
# How much room the Menu button takes up on a phone. It's in menu/settings_menu.gd.
const MENU_WIDTH: float = 120
# How much room the text gets on a phone at least, however short it is. That way the picture
# doesn't change its size with every sentence. Long text gets smaller letters.
const TEXT_HEIGHT: float = 140
# The same against the clock in voice mode, where there's less to read.
const TIMED_TEXT_HEIGHT: float = 100
# In voice mode, the big button is in a darker part at the bottom. This is how tall that is at
# least. On a wide screen it's also a part of the screen's height, up to a limit.
const BOTTOM_HEIGHT: float = 200
const BOTTOM_PART: float = 0.3
const TALLEST_BOTTOM: float = 280
# The big button gets smaller if there isn't this much room between it and what's around it.
const BIG_BUTTON_SIZE: float = 143
const BIG_BUTTON_GAP: float = 8

@onready var screen: Control = get_parent()   # life_screen.gd
@onready var director: Node = $"../Director"
@onready var picture: Control = $"../Picture"
@onready var tags: Control = $"../Tags"
@onready var darkness: ColorRect = $"../Darkness"
@onready var arrows: Array[Button] = [$"../Left", $"../Right"]
@onready var side: Panel = $"../Side"
@onready var behind_menu: ColorRect = $"../BehindMenu"
@onready var behind_text: ColorRect = $"../BehindText"
@onready var bottom: ColorRect = $"../Bottom"
@onready var equalizer: Control = $"../Equalizer"
@onready var text: TurnList = $"../Text"
@onready var box: LineEdit = $"../Sentence"
@onready var talk_button: Button = $"../Talk"
@onready var keyboard_button: Button = $"../Keyboard"
@onready var send_button: Button = $"../Send"
@onready var paste_button: Button = $"../PasteButton"
@onready var status: Control = $"../Status"
@onready var stats_menu: Control = $"../StatsMenu"
@onready var phrase_menu: Control = $"../PhraseMenu"
@onready var rulebook: Control = $"../Rulebook"
@onready var tip: Control = $"../Tip"
@onready var timer: Control = $"../Timer"
@onready var popup: Control = $"../Popup"
@onready var bubble: Control = $"../SpeechBubble"
@onready var shortcut: Control = $"../Shortcut"

var scene: LifeScene
var wide: bool = true
var has_big_button: bool = false
var size: Vector2
# The strip with the day and your money isn't there against the clock.
var status_height: float


func place_all(new_scene: LifeScene, is_wide: bool, with_big_button: bool) -> void:
	scene = new_scene
	wide = is_wide
	has_big_button = with_big_button
	size = screen.size
	status_height = 0.0 if scene.is_timed() else STATUS_HEIGHT
	if wide:
		_wide_screen()
	elif has_big_button:
		_phone_with_big_button()
	else:
		_phone()
	_place_behind_text()
	paste_button.layout()
	_fit_scene()
	_place_over_picture()
	_place_help()
	place_bubble()
	tags.size = picture.size
	darkness.size = picture.size


func _wide_screen() -> void:
	var side_width: float = clampf(size.x / 4, 240, 380)
	picture.size = Vector2(size.x - side_width, size.y if has_big_button else size.y - 86)
	side.position = Vector2(picture.size.x, 0)
	side.size = Vector2(side_width, picture.size.y)
	status.position = Vector2(picture.size.x + 4, 76)
	status.size = Vector2(side_width - 4, STATUS_HEIGHT)
	text.position = Vector2(picture.size.x + 26, 84 + status_height)
	text.size = Vector2(side_width - 50, picture.size.y - text.position.y - 28)
	behind_menu.position = Vector2(picture.size.x + 4, 0)
	behind_menu.size = Vector2(side_width - 4, status.position.y if status.visible else text.position.y)
	box.position = Vector2(20, size.y - 68)
	box.size = Vector2(size.x - 20 - 14 - 50 - 10 - 104 - 20, 50)
	talk_button.position = Vector2(size.x - 184, size.y - 68)
	talk_button.size = Vector2(50, 50)
	send_button.position = Vector2(size.x - 124, size.y - 68)
	send_button.size = Vector2(104, 50)
	if not has_big_button:
		text.set_letters(Settings.letters)
		return
	var top: float = size.y - clampf(roundf(size.y * BOTTOM_PART), BOTTOM_HEIGHT, TALLEST_BOTTOM)
	top = maxf(top, text.position.y + 90)   # a phone held sideways needs room for the text
	text.size.y = top - 10 - text.position.y
	text.fit_letters(text.size, Settings.letters)
	_place_bottom(Rect2(picture.size.x + 4, top, side_width - 4, size.y - top))


func _phone() -> void:
	var send_width: float = 74 if scene.is_timed() or director.shows_next else 46
	var room: float = size.y - status_height - 60
	var picture_height: float = minf(size.x * 400 / 390, room - minf(TEXT_HEIGHT, room * 0.4))
	var text_height: float = room - picture_height
	text.fit_letters(Vector2(size.x - 32, text_height - 10), Settings.letters)
	_place_on_phone(picture_height, text_height)
	box.position = Vector2(12, text.position.y + text_height)
	box.size = Vector2(size.x - 12 - 8 - 46 - 8 - send_width - 12, 48)
	talk_button.position = Vector2(size.x - 12 - send_width - 8 - 46, box.position.y)
	talk_button.size = Vector2(46, 48)
	send_button.position = Vector2(size.x - 12 - send_width, box.position.y)
	send_button.size = Vector2(send_width, 48)


func _phone_with_big_button() -> void:
	var room: float = size.y - status_height - BOTTOM_HEIGHT
	var text_height: float = minf(TIMED_TEXT_HEIGHT if scene.is_timed() else TEXT_HEIGHT, room * 0.4)
	var picture_height: float = minf(size.x * 400 / 390, room - text_height)
	text_height += floorf((room - picture_height - text_height) / 2)   # the bottom gets the other half
	_place_on_phone(picture_height, text_height)
	text.fit_letters(text.size - Vector2(0, 10), Settings.letters)
	var top: float = text.position.y + text_height
	_place_bottom(Rect2(0, top, size.x, size.y - top))


# The picture, the strip and the text, from top to bottom.
func _place_on_phone(picture_height: float, text_height: float) -> void:
	picture.size = Vector2(size.x, picture_height)
	status.position = Vector2(0, picture_height)
	status.size = Vector2(size.x, STATUS_HEIGHT)
	text.position = Vector2(16, picture_height + status_height)
	text.size = Vector2(size.x - 32, text_height)


# The darker part of voice mode. The button that you hold while you talk is a bit above the
# middle, with the squares, the keyboard button and Next in the corners around it.
func _place_bottom(part: Rect2) -> void:
	bottom.position = part.position
	bottom.size = part.size
	keyboard_button.size = Vector2(54, 48)
	keyboard_button.position = Vector2(part.position.x + 12, part.end.y - 60)
	send_button.size = Vector2(74, 48)
	send_button.position = Vector2(part.end.x - 86, part.position.y + 10)
	equalizer.position = part.position + Vector2(23.5, 20)
	equalizer.visible = equalizer.position.y + equalizer.size.y < keyboard_button.position.y

	var middle: Vector2 = part.get_center() - Vector2(0, 5)
	var button_size: float = minf(BIG_BUTTON_SIZE, part.size.y - BIG_BUTTON_GAP * 2)
	for other: Control in [equalizer, keyboard_button, send_button]:
		if other == equalizer and not equalizer.visible or other == send_button and not scene.is_timed() and not director.shows_next:
			continue
		var nearest: Vector2 = middle.clamp(other.position, other.position + other.size)
		button_size = minf(button_size, (middle.distance_to(nearest) - BIG_BUTTON_GAP) * 2)
	talk_button.size = Vector2.ONE * button_size
	talk_button.position = middle - talk_button.size / 2


# For when everything but the text goes dark. It has the same color as what's behind the text anyway.
func _place_behind_text() -> void:
	behind_text.color = side.get_theme_stylebox("panel").bg_color if wide else screen.get_theme_color("background", "Screen")
	behind_text.position = Vector2(picture.size.x + 4 if wide else 0.0, status.position.y)
	var text_end: float = bottom.position.y if has_big_button else picture.size.y - 4 if wide else box.position.y
	behind_text.size = Vector2(size.x - behind_text.position.x, text_end - behind_text.position.y)


func _fit_scene() -> void:
	BaseScene.fit(scene, scene.view_wide if wide else scene.view_tall, picture.size, get_window().content_scale_factor)
	scene.edges = Vector2(-scene.position.x, picture.size.x - scene.position.x) / scene.scale.x
	scene.set_wide(wide)


# The buttons in the corners of the picture, with what opens from them.
func _place_over_picture() -> void:
	phrase_menu.layout(wide, picture.size.y)
	stats_menu.layout(wide, picture.size.y)
	rulebook.layout(wide, _phrases_button(), size.y)
	var margin: float = phrase_menu.button.position.x
	for arrow: Button in arrows:
		arrow.size = Vector2.ONE * arrow.SIZE
		arrow.position = Vector2(margin if arrow.way < 0 else picture.size.x - margin - arrow.SIZE, picture.size.y - margin - arrow.SIZE)


# The tip, the timer and the popup.
func _place_help() -> void:
	tip.next = Rect2(send_button.position, send_button.size)
	tip.lowest = size.y
	tip.arrow = Rect2(arrows[1].position, arrows[1].size)
	for awaited: Dictionary in scene.shortcuts().filter(func(other: Dictionary) -> bool: return other["thing"] == director.thing):
		shortcut.position = scene.position + awaited["at"].position * scene.scale
		shortcut.size = awaited["at"].size * scene.scale
	tip.shortcut = Rect2(shortcut.position, shortcut.size)
	tip.health = Rect2(status.position + status.health.position, Vector2(status.size.x, status.size.y - status.health.position.y))
	if scene.is_timed():
		tip.layout(Rect2(rulebook.button.position, rulebook.button.size), picture.size, _where_you_are().position.y)
	else:   # there's no button with the rulebook, and nobody to read about
		tip.layout(Rect2(rulebook.button.position - Vector2(tip.GAP, 0), Vector2.ZERO), picture.size, picture.size.y)

	# On a phone the Menu button is next to the one with the phrases, and on a wide screen that's over the text.
	var phrases: Rect2 = _phrases_button()
	if wide:
		var right_of_you: float = _where_you_are().end.x
		timer.layout(0, picture.size.x, phrases)
		popup.layout(true, Rect2(right_of_you, 0, picture.size.x - right_of_you, picture.size.y), size.y - popup.MARGIN)
	else:
		timer.layout(phrases.end.x, size.x - MENU_WIDTH, phrases)
		popup.layout(false, Rect2(0, picture.size.y, size.x, size.y - picture.size.y), size.y - phrases.end.y - popup.MARGIN / 2)


# Over your head or over someone else's, and between the buttons. If they're below the one with the rulebook, it's
# only over their head.
func place_bubble() -> void:
	var heard: Dictionary = {} if screen.busy else scene.heard()
	var who: Rect2 = _where_you_are() if heard.is_empty() else _in_picture(heard["at"])
	var head: Vector2 = Vector2(who.get_center().x, who.position.y)
	var margin: float = bubble.MARGIN
	var left: float = rulebook.button.position.x + rulebook.button.size.x + margin
	if head.x < left:
		left = margin
	bubble.layout(wide, head, scene.looks_right(), scene.scale.x, Rect2(left, _phrases_button().end.y, picture.size.x - margin - left, 0))


func _phrases_button() -> Rect2:
	return Rect2(phrase_menu.button.position, phrase_menu.button.size)


func _where_you_are() -> Rect2:
	return _in_picture(scene.where_you_are())


# From the place to the screen.
func _in_picture(part: Rect2) -> Rect2:
	return Rect2(scene.position + part.position * scene.scale, part.size * scene.scale)
