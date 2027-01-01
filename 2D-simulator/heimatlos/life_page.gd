extends Control
# The pages of a life where you don't type anything: a new life, the release, the end of
# a day and the end of the life. Each one has a title, some rows and buttons, and most
# have a picture.

# The page is done, and the life goes on at home.
signal life_goes_on
# Your life is over, and you want another one.
signal wants_new_life

const GENDERS: Dictionary = { "female": "Female", "male": "Male", "nonbinary": "Non-binary" }
const JOBS: Dictionary = { "greeter": "Greeter", "guard": "Security guard" }

const CELL: Texture2D = preload("res://heimatlos/images/cell.png")
const OFFICE: Texture2D = preload("res://heimatlos/images/office.png")
const HOME: Texture2D = preload("res://heimatlos/images/end.png")
# What a phone shows of each picture.
const ON_PHONE: Dictionary = {
	CELL: Rect2(15, 0, 65, 64),
	OFFICE: Rect2(6, 0, 71, 64),
	HOME: Rect2(2, 0, 69, 64),
}
# The pictures with Heimatlos have one half for the eyes called 50 and one for the 100 ones.
const WITH_HEIMATLOS: Array[Texture2D] = [CELL, OFFICE]

# The button that every press on the pages for a new life sounds like, a little higher or lower.
@export var click_sounds: Array[AudioStream]

@onready var picture: Control = $Picture
@onready var drawing: Sprite2D = $Picture/Drawing
@onready var scroll: ScrollContainer = $Scroll
@onready var column: VBoxContainer = $Scroll/Column
@onready var click: AudioStreamPlayer = $Click

var wide: bool = true

# What the next life starts with. All of it is rolled, and you can change it.
var gender: String = GENDERS.keys().pick_random()
var eyes: int = Person.eyes_of_heimatlos(gender)
var job: String = _roll_job()
var stipend: bool = [true, false].pick_random()
# You've already picked this one, see level_page.gd.
var knows_german: bool = false


func _roll_job() -> String:
	return JOBS.keys().pick_random() if Run.has_guard else "greeter"


func show_new_life() -> void:
	_start_page(CELL, "Heimatlos im Ausland", &"PageTitle")
	var choices: HBoxContainer = HBoxContainer.new()
	choices.add_theme_constant_override("separation", 6)
	column.add_child(choices)
	var group: ButtonGroup = ButtonGroup.new()
	for which: String in GENDERS:
		var button: Button = Button.new()
		button.text = GENDERS[which]
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = which == gender
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 46
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(func() -> void:
			_play_click()
			_pick_gender(which))
		choices.add_child(button)
	_add_button("Start this life", func() -> void:
		_play_click()
		show_release())


func _play_click() -> void:
	click.stream = click_sounds.pick_random()
	click.play()


func _pick_gender(which: String) -> void:
	gender = which
	eyes = Person.eyes_of_heimatlos(gender)
	_show_eyes()


func _show_eyes() -> void:
	drawing.frame = 1 if eyes == 100 and drawing.hframes == 2 else 0


func show_release() -> void:
	_start_page(OFFICE, "Release form", &"PageTitle")
	var card: VBoxContainer = _add_card()
	var change_job: Callable = func() -> void:
		job = "guard" if job == "greeter" else "greeter"
		show_release()
	_add_row(card, "Job", JOBS[job], change_job if Run.has_guard else Callable())
	_add_row(card, "Shift", "10:00 to 14:00")
	_add_row(card, "Stipend", "$%d a day" % Run.STIPEND if stipend else "None", func() -> void:
		stipend = not stipend
		show_release())
	_add_row(card, "Currency", "Ausdollar (AUSD)")
	_add_row(card, Run.health_name(knows_german), "%d of %d" % [Run.START_HEALTH, Run.MAX_HEALTH])
	_add_row(card, "Bonus", "None")
	_add_button("Sign and leave", func() -> void:
		LastingSound.play_one_of(click_sounds, get_tree())
		Run.new_life(gender, job, stipend, eyes, knows_german)
		life_goes_on.emit())


func show_day_over() -> void:
	var life: Dictionary = Run.life
	var today: Dictionary = life["today"]
	_start_page(null, "Day %d" % life["day"], &"StoryTitle")

	var money: VBoxContainer = _add_card()
	if today["money"] > 0:
		_add_row(money, "From yesterday", "$%d" % today["money"])
	if today["stipend"] > 0:
		_add_row(money, "Stipend", "+ $%d" % today["stipend"])
	if today["worked"]:
		_add_row(money, "Work", "+ $%d" % today["earned"])
	for item: String in today["bought"]:
		_add_row(money, Food.ALL[item]["noun"], "− $%d" % today["bought"][item])
	_add_row(money, "Money now", "$%d" % life["money"])

	var night: VBoxContainer = _add_card()
	var health: String = Run.health_name()
	if Run.has_hunger:
		_add_row(night, "Hunger", "%d of %d" % [life["hunger"], Run.MAX_HUNGER])
	if Run.is_hungry_night():
		_add_row(night, "You go to bed hungry", "− 1 " + health)
	else:
		if today["cat"] and Run.has_comfort:
			_add_row(night, "Evening with the cat", "+ 1 " + health)
		if today["book"] and Run.has_comfort:
			_add_row(night, "Evening with the book", "+ 1 " + health)
	_add_row(night, health, "%d of %d" % [Run.health_after_night(), Run.MAX_HEALTH])

	_add_button("Go to sleep", func() -> void:
		var days: int = Run.sleep()
		if days > 0:
			show_life_over(days)
		else:
			life_goes_on.emit())


func show_life_over(days: int = Run.life["day"]) -> void:
	_start_page(HOME, "You lived %d %s." % [days, "day" if days == 1 else "days"], &"StoryTitle")
	_add_button("New life", func() -> void: wants_new_life.emit())


# The parts of a page

# A StoryTitle is part of the story, like a chapter heading, so it has the story's font.
func _start_page(image: Texture2D, title: String, type: StringName) -> void:
	for old: Node in column.get_children():
		column.remove_child(old)
		old.queue_free()
	drawing.texture = image
	drawing.material = Palette.material_for(image)
	drawing.frame = 0
	drawing.hframes = 2 if image in WITH_HEIMATLOS else 1
	_show_eyes()
	picture.visible = image != null
	var label: Label = Label.new()
	label.theme_type_variation = type
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	layout.call_deferred(wide)


func _add_card() -> VBoxContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = &"NotePanel"
	column.add_child(card)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	card.add_child(rows)
	return rows


# A name on the left and what it is on the right. With "change", there's a button that
# changes it.
func _add_row(card: VBoxContainer, row_name: String, value: String, change: Callable = Callable()) -> void:
	if card.get_child_count() > 0:
		var divider: ColorRect = ColorRect.new()
		divider.color = Color("c4a562")
		divider.custom_minimum_size.y = 2
		card.add_child(divider)
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size.y = 38
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var left: Label = Label.new()
	left.theme_type_variation = &"RowName"
	left.text = row_name
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var right: Label = Label.new()
	right.theme_type_variation = &"RowValue"
	right.text = value
	row.add_child(right)
	if change.is_valid():
		var button: Button = Button.new()
		button.text = "Change"
		button.custom_minimum_size.y = 44
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(func() -> void:
			_play_click()
			change.call())
		row.add_child(button)


func _add_button(label: String, pressed: Callable) -> void:
	var button: Button = Button.new()
	button.theme_type_variation = &"PrimaryButton"
	button.text = label
	button.custom_minimum_size.y = 56
	button.pressed.connect(pressed)
	column.add_child(button)


# Wide has the picture on the left. On a phone it's above the rest, as tall as there's
# room for.
func layout(is_wide: bool) -> void:
	wide = is_wide
	var has_picture: bool = drawing.texture != null
	var height: float = column.get_combined_minimum_size().y
	if wide:
		var column_width: float = 380
		picture.size = Vector2(size.x - column_width - 64, size.y)
		scroll.size = Vector2(column_width, minf(height, size.y - 96))
		scroll.position.x = size.x - column_width - 32 if has_picture else (size.x - column_width) / 2
		scroll.position.y = maxf(80, (size.y - scroll.size.y) / 2)
	else:
		var picture_height: float = 0
		if has_picture:
			picture_height = clampf(size.y - height - 40, 0, size.x * 400 / 390)
		picture.size = Vector2(size.x, picture_height)
		var top: float = maxf(picture_height, 0.0 if has_picture else 60.0)
		scroll.size = Vector2(size.x - 32, minf(height, size.y - top - 16))
		scroll.position = Vector2(16, top + maxf(8, (size.y - top - scroll.size.y) / 2))
	if has_picture:
		var view: Rect2 = LifeScene.WIDE if wide else ON_PHONE[drawing.texture]
		BaseScene.fit(drawing, view, picture.size, get_window().content_scale_factor)
