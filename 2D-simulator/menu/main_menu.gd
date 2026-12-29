extends Control
# The first page: a card for each game, and the prompt that asks for the key. The cards
# stay grey until OpenRouter has accepted the key. With a Worker there's no prompt, unless
# something's wrong with it.

signal schlangenfalke_picked
signal text_simulator_picked
signal heimatlos_picked
signal simulator_picked
signal debug_picked
signal prompt_changed(open: bool)

@onready var page: Control = $Page
@onready var dim: ColorRect = $Dim
@onready var prompt: PanelContainer = $Prompt
@onready var key_box: LineEdit = $Prompt/Column/KeyBox
@onready var message: Label = $Prompt/Column/Message
@onready var use_button: Button = $Prompt/Column/Use


func _ready() -> void:
	page.set_title("Main menu")
	page.add_word_card("Schlangenfalke", "🐍🥚", "", 0.34, schlangenfalke_picked.emit, &"SchlangenfalkeCard")
	page.add_word_card("Text simulator", "It's raining.", "Es regnet.", 0.162, text_simulator_picked.emit, &"TextSimulatorCard")
	page.add_card("2D simulator", preload("res://2d_simulator/images/scene_3_small.png"), simulator_picked.emit, preload("res://2d_simulator/images/scenes_wide.png"))
	page.add_card("Heimatlos", preload("res://heimatlos/images/small.png"), heimatlos_picked.emit, preload("res://heimatlos/images/wide.png"), &"HeimatlosCard")
	if Web.has_debug():
		page.add_name("Debug", "", debug_picked.emit)
	use_button.pressed.connect(_use_key)
	key_box.text_submitted.connect(func(_text: String) -> void: _use_key())
	key_box.text_changed.connect(func(_text: String) -> void: message.hide())
	Web.pasted.connect(_use_key)   # a pasted key gets checked right away
	key_box.gui_input.connect(_on_key_box_input)
	# The box around the message grows by itself, but only shrinks when it's told to.
	$Prompt/Column.minimum_size_changed.connect(func() -> void: prompt.set_deferred("size", Vector2(prompt.size.x, 0)))

	_show_cards()
	if Settings.key_works:
		return
	key_box.text = Settings.key
	if not Settings.worker.is_empty():
		_check_worker()
	elif Settings.key.is_empty() or not Settings.key_problem.is_empty():
		_open_prompt(Settings.key_problem)
	else:
		_check(Settings.key)


func layout(wide: bool) -> void:
	page.layout(wide)
	prompt.size = Vector2(minf(460, size.x - 32), 0)
	prompt.position.x = (size.x - prompt.size.x) / 2
	prompt.position.y = maxf(16, (size.y - prompt.size.y) * 0.4)


func _show_cards() -> void:
	for card: MenuCard in page.cards.get_children():
		card.set_grey(not Settings.key_works)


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


func _check_worker() -> void:
	var problem: String = await Llm.check_worker()
	if not problem.is_empty():
		_open_prompt(problem)
		return
	Settings.key_works = true
	_show_cards()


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
	Settings.worker = ""   # until the next visit, which tries the Worker again
	Settings.key_works = true
	Settings.key_problem = ""
	Settings.save()
	dim.hide()
	prompt.hide()
	prompt_changed.emit(false)
	_show_cards()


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
