extends Control
# The list of scenes, and the prompt that asks for the key. The scenes stay grey
# until OpenRouter has accepted the key.

signal scene_picked(file: String)
signal new_life_picked
signal life_picked
signal prompt_changed(open: bool)

@onready var header: ColorRect = $Header
@onready var title: Label = $Header/Title
@onready var list: VBoxContainer = $List
@onready var dim: ColorRect = $Dim
@onready var prompt: PanelContainer = $Prompt
@onready var key_box: LineEdit = $Prompt/Column/KeyBox
@onready var message: Label = $Prompt/Column/Message
@onready var use_button: Button = $Prompt/Column/Use


func _ready() -> void:
	$List/NewLife.pressed.connect(func() -> void: new_life_picked.emit())
	$List/Life.pressed.connect(func() -> void: life_picked.emit())
	$List/Life.visible = Run.exists()
	if Run.exists():
		$List/Life/Name.text = "Continue day %d" % Run.life["day"]
	$List/Scene1.pressed.connect(func() -> void: scene_picked.emit("res://scenes/scene_1.tscn"))
	$List/Scene2.pressed.connect(func() -> void: scene_picked.emit("res://scenes/scene_2.tscn"))
	$List/Scene3.pressed.connect(func() -> void: scene_picked.emit("res://scenes/scene_3.tscn"))
	use_button.pressed.connect(_use_key)
	key_box.text_submitted.connect(func(_text: String) -> void: _use_key())
	key_box.text_changed.connect(func(_text: String) -> void: message.hide())
	Web.pasted.connect(_use_key)   # a pasted key gets checked right away
	key_box.gui_input.connect(_on_key_box_input)
	# The box around the message grows by itself, but only shrinks when it's told to.
	$Prompt/Column.minimum_size_changed.connect(func() -> void: prompt.set_deferred("size", Vector2(prompt.size.x, 0)))

	_show_scenes()
	if Settings.key_works:
		return
	key_box.text = Settings.key
	if Settings.key.is_empty() or not Settings.key_problem.is_empty():
		_open_prompt(Settings.key_problem)
	else:
		_check(Settings.key)


func layout(wide: bool) -> void:
	header.offset_bottom = 84 if wide else 68
	title.offset_left = 32 if wide else 16
	title.add_theme_font_size_override("font_size", 30 if wide else 25)

	var gap: float = 28 if wide else 18
	var cards: int = list.get_children().filter(func(card: Button) -> bool: return card.visible).size()
	var gaps: float = gap * (cards - 1)
	# Smaller on a phone held sideways, so every scene fits.
	var picture: float = minf(156 if wide else 117, (size.y - header.offset_bottom - gaps - 40) / cards - 8)
	var height: float = cards * (picture + 8) + gaps
	list.add_theme_constant_override("separation", int(gap))
	list.size = Vector2(minf(760, size.x - 64) if wide else size.x - 32, height)
	list.position.x = (size.x - list.size.x) / 2
	var free: float = size.y - header.offset_bottom - height
	list.position.y = header.offset_bottom + (clampf(free / 2, 12, 96) if wide else 24.0)
	for card: Button in list.get_children():
		card.custom_minimum_size.y = picture + 8
		card.get_node("Picture").position = Vector2(4, 4)
		card.get_node("Picture").size = Vector2(picture, picture)
		card.get_node("Line").position = Vector2(4 + picture, 4)
		card.get_node("Line").size = Vector2(4, picture)
		var label: Label = card.get_node("Name")
		label.add_theme_font_size_override("font_size", 28 if wide else 23)
		label.position = Vector2(picture + 8 + (32 if wide else 20), 0)
		label.size.y = picture + 8

	prompt.size = Vector2(minf(460, size.x - 32), 0)
	prompt.position.x = (size.x - prompt.size.x) / 2
	prompt.position.y = maxf(16, (size.y - prompt.size.y) * 0.4)


func _show_scenes() -> void:
	for card: Button in list.get_children():
		card.disabled = not Settings.key_works
		for part: String in ["Picture", "Name"]:
			card.get_node(part).modulate.a = 1.0 if Settings.key_works else 0.4


func _open_prompt(problem: String) -> void:
	message.text = problem
	message.visible = not problem.is_empty()
	message.add_theme_color_override("font_color", Color("b3261e"))
	if prompt.visible:
		return
	dim.show()
	prompt.show()
	prompt_changed.emit(true)
	if not DisplayServer.is_touchscreen_available():
		key_box.grab_focus()
		key_box.select_all()


func _use_key() -> void:
	var key: String = key_box.text.strip_edges()
	if key.is_empty() or use_button.disabled:
		return
	message.text = "Checking..."
	message.add_theme_color_override("font_color", Color("5d4f33"))
	message.show()
	_check(key)


func _check(key: String) -> void:
	use_button.disabled = true
	key_box.editable = false
	var problem: String = await Llm.check_key(key)
	use_button.disabled = false
	key_box.editable = true
	if not problem.is_empty():
		_open_prompt(problem)
		return

	Settings.key = key
	Settings.key_works = true
	Settings.key_problem = ""
	Settings.save()
	dim.hide()
	prompt.hide()
	prompt_changed.emit(false)
	_show_scenes()


# On a phone, tapping the box opens the browser's own dialog, because that's the
# only place a phone offers Paste.
func _on_key_box_input(event: InputEvent) -> void:
	if not (Web.in_browser and event is InputEventScreenTouch and not event.pressed) or not key_box.editable:
		return
	var answer: String = Web.ask("OpenRouter key")
	key_box.release_focus()
	if not answer.is_empty():
		key_box.text = answer
		_use_key()
