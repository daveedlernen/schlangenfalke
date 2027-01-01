extends Control
# The screen of a life in Heimatlos: the place you're in, how you're doing, what you can
# say, the text and the box you type in. This is also where a turn happens, from your
# sentence to the line you read. Unlike in the 2D simulator, time passes and you go
# places. Time only passes when you say something, except in a place with a timer.
# The mic puts what you say in the box, so you can fix it before you send it. It's sent right
# away if you hit Send while you talk, or if you've picked that in the Menu.
# In voice mode there's no box. You hold a big button while you talk, and what you say is
# sent when you let go. A small button brings the box back for one sentence.

# Your evening is over, and you go to bed, or your life is over.
signal day_over
# You've hit Next while end_shift() waits for it.
signal next_hit

const STATUS_HEIGHT: float = 78
# How much room the Menu button takes up on a phone. It's in main.gd.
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
# How much the letters grow with every notch of the mouse wheel, as a part of their normal size.
const LETTER_STEP: float = 0.1
# How many seconds you read what you think on your way out, see parting_thought() in places/life_scene.gd.
const TIME_TO_READ: float = 3
# In seconds: how long after the health is gone at the end of a shift you read why. The strip
# already waits Status.AFTER before that.
const HEALTH_NOTE_DELAY: float = 0.5
# The letters on a label in a dark color, and how small the ones on any label can get.
const TAG_LETTERS: Color = Color("fbf0d2")
const SMALLEST_TAG: int = 10

@onready var picture: Control = $Picture
@onready var tags: Control = $Tags
@onready var darkness: ColorRect = $Darkness
@onready var arrows: Array[Button] = [$Left, $Right]
@onready var side: Panel = $Side
@onready var behind_menu: ColorRect = $BehindMenu
@onready var bottom: ColorRect = $Bottom
@onready var equalizer: Control = $Equalizer
@onready var text: TurnList = $Text
@onready var box: LineEdit = $Sentence
@onready var talk_button: Button = $Talk
@onready var keyboard_button: Button = $Keyboard
@onready var send_button: Button = $Send
@onready var status: Control = $Status
@onready var stats_menu: Control = $StatsMenu
@onready var phrase_menu: Control = $PhraseMenu
@onready var rulebook: Control = $Rulebook
@onready var tip: Control = $Tip
@onready var paste_button: Button = $PasteButton
@onready var popup: Control = $Popup
@onready var bubble: Control = $SpeechBubble
@onready var timer: Control = $Timer
@onready var spotlight: ColorRect = $Spotlight
@onready var shortcut: Control = $Shortcut
@onready var behind_text: ColorRect = $BehindText
@onready var page_turn: AudioStreamPlayer = $PageTurn

var scene: LifeScene
var wide: bool = true
var busy: bool = false
var is_bedtime: bool = false
# Your shift is over, and your money is still going up, or you've eaten, and your health is. Next only
# works after that, so you don't miss it when you were just about to hit Send.
var is_counting: bool = false
# You're on the way to another place, and it's getting dark or light again. Nothing else works.
var is_leaving: bool = false
# end_shift() is going on, and Next is for that.
var is_ending_shift: bool = false
# The last few sentences, so the LLM knows who "sie" is.
var before: PackedStringArray = []
# Whether you've said something since you got here.
var has_talked: bool = false
# Whether the finger went down on something that leaves the keyboard open.
var keeps_keyboard: bool = false
# What was in the box before you tapped the mic. It comes back if talking fails.
var text_before_talking: String = ""
# What the mic is doing, like "Listening…".
var talk_status: String = ""
# You've hit Send while you were talking.
var sends_what_you_say: bool = false
# In voice mode, you've brought the box back to type a sentence.
var is_typing: bool = false
# What you have to do before anything else works, or "": "answer" while a tip has something to say,
# or what else tip() in places/life_scene.gd needs.
var needs: String = ""


func _ready() -> void:
	send_button.pressed.connect(_send)
	talk_button.changed.connect(_on_talking)
	talk_button.heard.connect(_on_heard)
	talk_button.failed.connect(_on_talk_failed)
	talk_button.went_back.connect(_stop_typing)
	keyboard_button.pressed.connect(_start_typing)
	picture.gui_input.connect(_on_picture_input)
	for arrow: Button in arrows:
		arrow.pressed.connect(_move.bind(arrow))
	box.text_submitted.connect(func(_text: String) -> void:
		if _can_type() or _is_reading():   # Enter goes on from there
			Typewriter.clack()
		_send())
	box.text_changed.connect(_on_typed)
	box.editing_toggled.connect(_on_box_opened)
	text.height_changed.connect(func() -> void: layout.call_deferred(wide))
	popup.started.connect(_start)
	rulebook.opened.connect(func() -> void: scene.read_rulebook())
	phrase_menu.opened.connect(func() -> void: scene.read_phrases())
	spotlight.pressed.connect(_on_pressed_in_dark)
	Web.hold_keyboard(true)
	_open_place()
	_add_next(text.new_turn(), scene.opening())
	_show_life()
	_focus_box()


func _exit_tree() -> void:
	Mic.keep_open(false)
	Llm.cancel()
	Web.hold_keyboard(false)
	DisplayServer.virtual_keyboard_hide()


# A phone's keyboard stays open when you hit a button next to the box. A tap anywhere else
# closes it. What counts is where the finger went down, because the box moves up when the
# keyboard opens.
# On a computer, Ctrl and the mouse wheel make the text bigger and smaller.
func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	if event.ctrl_pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			_resize_text(event)
		get_viewport().set_input_as_handled()
		return
	if event.pressed:
		keeps_keyboard = [box, send_button, paste_button].any(func(part: Control) -> bool:
			return part.visible and part.get_global_rect().has_point(event.position))
	elif not keeps_keyboard:
		_close_keyboard()


func _resize_text(event: InputEventMouseButton) -> void:
	# One notch is 3 in a browser and 1 outside it. A touchpad has a lot of small steps.
	var step: float = LETTER_STEP * minf(event.factor, 1)
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		step = -step
	Settings.letters = clampf(Settings.letters + step, TurnList.SMALLEST, TurnList.BIGGEST)
	Settings.save()
	layout(wide)


# The timer waits for you to read the popup, and for the LLM to read your sentence. It
# doesn't wait while you look at the phrases or the rulebook.
func _process(delta: float) -> void:
	stats_menu.visible = scene.is_timed() and not popup.visible and not is_leaving
	for arrow: Button in arrows:
		arrow.disabled = not _can_move()
	rulebook.visible = stats_menu.visible
	_show_help()
	timer.visible = scene.seconds_left() > 0 and not scene.is_timer_hidden() and not popup.visible and not is_leaving
	timer.show_running(not busy and not scene.is_clock_stopped() or needs == "next")
	if not timer.visible or busy:
		return
	var clock: String = Run.clock()
	scene.pass_time(delta)
	timer.show_seconds(scene.seconds_left())
	if Run.clock() != clock:
		_show_stats()
	if scene.seconds_left() <= 0 or popup.visible:   # your shift is over, or there's a new rule
		timer.hide()
		talk_button.cancel()
		_stop_talking("")


# While the list with the phrases is open, there's only room for a tip that stays, see tip() in
# places/life_scene.gd. But what was dark stays dark.
func _show_help() -> void:
	var has_room_for_tip: bool = not popup.visible and not busy and not is_leaving and not is_counting and not rulebook.is_open()
	var is_list_open: bool = phrase_menu.is_open()
	tip.make_room_for(phrase_menu.panel.get_rect() if is_list_open else Rect2())
	if has_room_for_tip and is_list_open and not needs.is_empty():
		if not tip.shown.get("stays", false):
			tip.show_tip({})
		return
	var help: Dictionary = scene.tip() if has_room_for_tip else {}
	if is_list_open and (help.has("needs") or not help.get("stays", false)):
		help = {}
	tip.show_tip(help)
	_set_needs(help.get("needs", "" if help.get("says", "").is_empty() else "answer"), help.get("is_text_bright", false))


# In the dark, a tap next to the open list closes it too, and so does typing once you've looked at it.
# It happens before the tap or the key does anything else, so that works right away if it's light again.
func _on_pressed_in_dark(event: InputEvent) -> void:
	if not phrase_menu.is_open():
		return
	var is_tap: bool = event is InputEventMouseButton or event is InputEventScreenTouch
	if is_tap and not phrase_menu.has_point(event.position) or needs == "phrases" and event is InputEventKey and event.unicode > 0:
		phrase_menu.close()
		_show_help()


func _set_needs(now: String, is_text_bright: bool = false) -> void:
	if now == needs:
		return
	needs = now
	behind_text.visible = is_text_bright
	phrase_menu.mark(needs == "phrases")
	scene.set_dark(spotlight.color.a if needs in ["answer", "phrasebook"] else 0.0)
	match needs:
		"phrases":
			_close_keyboard()
			spotlight.show_only([phrase_menu, tip], [phrase_menu.button, phrase_menu.panel])
		"phrasebook":
			_close_keyboard()
			spotlight.show_only(scene.highlights() + [tip, phrase_menu], [phrase_menu.button, phrase_menu.panel])
		"shortcut":
			spotlight.show_only(scene.highlights() + [tip], [shortcut])
		"next":
			spotlight.show_only([timer, tip, send_button], [send_button], spotlight.Keys.ENTER)
		"health":
			spotlight.show_only([status.bars, status.health, tip, send_button], [send_button], spotlight.Keys.ENTER)
		"answer":
			var for_answer: Array = [box, talk_button, keyboard_button, send_button, paste_button]
			var to_read: Array = [behind_text, text, status] if is_text_bright else []
			spotlight.show_only(scene.highlights() + to_read + [tip, equalizer, phrase_menu] + for_answer,
				for_answer + [phrase_menu.button, phrase_menu.panel], spotlight.Keys.ALL, [rulebook, stats_menu])
		_:
			spotlight.show_only([])
	_show_whether_you_can_type()


# Against the clock you can't, from when you hit Send until what comes next. You also can't
# while you talk, or while everything is dark and you have to hit something else first.
func _can_type() -> bool:
	return not talk_button.is_talking and not is_leaving and not _is_reading() and not (busy and scene.is_timed()) and needs in ["", "answer"]


# Voice mode, unless you've brought the box back.
func _has_big_button() -> bool:
	return Settings.voice_mode and not is_typing and not is_bedtime


func _start_typing() -> void:
	is_typing = true
	layout(wide)
	box.grab_focus()   # on a phone this opens the keyboard


func _stop_typing() -> void:
	is_typing = false
	_close_keyboard()
	layout(wide)


func _on_typed(_text: String) -> void:
	if not _can_type():
		_set_box("")
		return
	Typewriter.clack()
	paste_button.hide()
	_close_menus()


# One turn. The correction and what you do come back together, the place decides what
# happens, and the text is written from that. From top to bottom, you see that text, the
# correction if there is one, what you typed, and what comes next. Against the clock, what
# comes next is on its own screen.
func _send() -> void:
	if is_leaving:
		return
	if is_bedtime:
		day_over.emit()
		return
	if _is_reading():
		if not is_counting:
			_next()
		return
	if talk_button.is_talking:
		if talk_button.has_started:
			sends_what_you_say = true
			talk_button.stop()
		return
	var sentence: String = scene.as_meant(box.text.strip_edges())
	if busy or sentence.is_empty() or not scene.can_talk():
		return
	var is_timed: bool = scene.is_timed()
	_set_busy(true)
	_set_box("")
	has_talked = true
	_show_hint()
	scene.start_turn()
	if scene.has_speech_bubble():
		_place_bubble()
		bubble.say(sentence)
	if wide:
		_close_keyboard()   # a phone held sideways has no room for the text next to it
	var turn: VBoxContainer = null if is_timed else _new_turn(sentence)
	var check: Dictionary = await Llm.check_sentence(sentence, before, scene)
	if is_timed:   # until now you still read who's in front of you
		turn = _new_turn(sentence)
	var output: RichTextLabel = turn.get_child(0)
	var typed: RichTextLabel = turn.get_child(1)
	if not check["error"].is_empty():
		text.show_problem(output, check["error"])
		if box.text.is_empty() and not _has_big_button():
			typed.hide()   # it goes back into the box
			_set_box(sentence)
		_set_busy(false)
		return

	if is_typing:
		_stop_typing()
	var had_mistake: bool = not check["correction"].is_empty() and not scene.forgives(sentence, check["correction"])
	var result: Dictionary
	var place: String = Run.life["place"]
	var health: int = Run.life["health"]
	if had_mistake:
		text.add_correction(turn, sentence, check["correction"], "" if is_timed else check["why"])
		turn.move_child(typed, -1)
		result = scene.apply_mistake()
	else:
		result = scene.apply(scene.understand(sentence, check["set_node"]))
		before.append(sentence)
		before = before.slice(-3)

	var has_eaten: bool = scene.has_eaten
	if Run.life["place"] != place:
		await _leave_place()
		if has_eaten and is_inside_tree():   # you aren't here anymore when you go to bed
			status.show_meal(false, 0)
	else:
		await _write(output, sentence, had_mistake, result)
		if _is_reading():
			_show_life()
			layout(wide)
		else:
			_finish_turn(turn)
		if has_eaten:
			status.show_meal(Run.life["health"] > health, scene.sound_left())
			if _is_reading():
				_wait_for_status()
	_set_busy(false)


func _on_talking(status: String) -> void:
	if talk_status.is_empty():
		phrase_menu.hush()   # or the mic hears it
		text_before_talking = box.text
		_set_box("")
	talk_status = status
	_show_whether_you_can_type()
	_show_hint()


func _on_heard(said: String) -> void:
	var sends_now: bool = sends_what_you_say or Settings.send_speech or _has_big_button()
	_stop_talking(scene.as_meant(said.strip_edges()))
	if sends_now:
		_send()


func _on_talk_failed(problem: String) -> void:
	_stop_talking(text_before_talking)
	if problem.is_empty():
		return
	var turn: VBoxContainer = text.new_turn()
	text.show_problem(text.add_line(turn, "", TurnList.GREY, TurnList.OUTPUT_SIZE), problem)
	_add_next(turn, scene.what_is_next())   # so you still see who's in front of you


func _stop_talking(new_text: String) -> void:
	talk_status = ""
	sends_what_you_say = false
	_set_box(new_text)
	_show_whether_you_can_type()
	_show_hint()
	_focus_box()


func _new_turn(sentence: String) -> VBoxContainer:
	var turn: VBoxContainer = text.new_turn()
	text.add_line(turn, "…", TurnList.GREY, TurnList.OUTPUT_SIZE)
	text.add_line(turn, TurnList.plain(sentence), TurnList.LIGHT_GREY, TurnList.TYPED_SIZE, &"SansText").name = "Typed"
	return turn


# There's only something to read, and you hit Next to go on.
func _is_reading() -> bool:
	return is_ending_shift or scene.is_feedback()


# You've read the feedback, or whatever else there was.
func _next() -> void:
	if is_ending_shift:
		next_hit.emit()
		return
	if not scene.leads_to().is_empty():
		Run.go(scene.leads_to())
		_leave_place()
		return
	if scene.go_on():
		if _is_reading():
			_add_next(text.new_turn(), scene.what_is_next())
		_show_life()
		layout(wide)
	else:
		_finish_turn(text.new_turn())


# The text for what happened. A place has some of it ready.
func _write(output: RichTextLabel, sentence: String, had_mistake: bool, result: Dictionary) -> void:
	var line: String = scene.line(result, had_mistake)
	if line.is_empty():
		var written: Dictionary = await Llm.write_text(sentence, had_mistake, result, scene)
		if not written["error"].is_empty():
			text.show_problem(output, written["error"])
			return
		line = written["text"]
	text.show_text(output, line)


# You can't move around while anything else is going on.
func _can_move() -> bool:
	return not (busy or is_leaving or is_bedtime or popup.visible or talk_button.is_talking or _is_reading()) and needs in ["", "arrow", "shortcut"]


# You've tapped an arrow, and see another room of the same place.
func _move(arrow: Button) -> void:
	if not _can_move():
		return
	if not scene.walks(arrow.way):
		page_turn.play()
	var line: String = scene.move(arrow.way)
	_close_menus()
	text.clear()
	_add_next(text.new_turn(), line)
	_show_life()
	layout(wide)


# You've tapped something in the picture that takes you somewhere, like the vest.
func _on_picture_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT or not _can_move():
		return
	var at: Vector2 = (event.position - scene.position) / scene.scale
	for shortcut: Dictionary in scene.shortcuts():
		if shortcut["at"].has_point(at):
			_take_shortcut(shortcut["place"])
			return


func _take_shortcut(place: String) -> void:
	var phrase: String = scene.vest_phrase()
	if not phrase.is_empty():
		is_leaving = true   # so that Next only does what's below
		scene.set_speaking(true)
		text.clear()
		text.new_turn()   # the list can't be laid out with nothing in it
		layout(wide)
		bubble.say(phrase, true)
		await send_button.pressed
		is_leaving = false
		scene.set_speaking(false)
	var thought: String = scene.parting_thought()
	if not thought.is_empty():
		is_leaving = true
		_show_whether_you_can_type()
		text.clear()
		_add_next(text.new_turn(), thought)
		layout(wide)
		var pause: Tween = create_tween()   # it's gone too if you leave this screen
		pause.tween_interval(TIME_TO_READ)
		await pause.finished
		is_leaving = false
	var why_not: String = scene.take_shortcut(place)
	if why_not.is_empty():
		if is_typing:
			_stop_typing()
		_set_box("")
		bubble.hide()
		_leave_place()
		return
	text.clear()
	_add_next(text.new_turn(), why_not)
	layout(wide)


# You're going somewhere else. The picture gets dark, and then you see the next place. You read what
# it's like there, and nothing from before.
func _leave_place() -> void:
	scene.finish_turn()
	Run.save()
	if Run.life["place"] == "bed":
		day_over.emit()
		return
	is_leaving = true
	send_button.disabled = true
	_close_menus()
	_show_whether_you_can_type()
	text.clear()
	var turn: VBoxContainer = text.new_turn()
	page_turn.play()
	await darkness.fall(scene.walls)
	_open_place()
	_show_life()
	layout(wide)
	await darkness.lift(scene.walls)
	is_leaving = false
	_introduce()
	_add_next(turn, scene.opening())
	send_button.disabled = busy
	_show_life()
	layout(wide)


# Time passes, and that can end the evening or close the place you're in. Then you're somewhere
# else, and you still read what happened with your sentence, but not the sentence.
func _finish_turn(turn: VBoxContainer) -> void:
	var place: String = Run.life["place"]
	scene.finish_turn()
	var next: String = scene.what_is_next()
	if Run.life["place"] == "bed":
		next = "It's 22:00, and you can't keep your eyes open."
		is_bedtime = true
	elif Run.life["place"] != place:
		Run.save()
		page_turn.play()
		_open_place()
		text.clear(turn)
		if turn.has_node("Typed"):
			turn.get_node("Typed").hide()
		next = scene.opening()
	_add_next(turn, next)
	_show_life()
	layout(wide)


# If you've just read the same, it isn't there twice.
func _add_next(turn: VBoxContainer, next: String) -> void:
	var is_there: bool = turn.get_child_count() > 0 and turn.get_child(0).text == next
	if not next.is_empty() and not is_there:
		text.add_line(turn, next, TurnList.PALE, TurnList.OUTPUT_SIZE)


# You've read the popup and hit Start.
func _start() -> void:
	scene.begin()
	_focus_box()


# There's a new rule in the middle of your shift, and you were probably typing.
func _stop() -> void:
	text.new_turn()
	box.release_focus()
	_close_menus()
	popup.open(scene.introduction(), true)
	_show_life()
	layout(wide)


func _close_menus() -> void:
	phrase_menu.close()
	stats_menu.close()
	rulebook.close()


# Something happened by itself, like someone coming in.
func _go_on() -> void:
	_read(scene.what_is_next())


# Your shift is over. Everything that comes of it happens here, one step after the other:
#   1. You read that it's over. The strip still shows your money and health from before.
#   2. Once you hit Next, you're paid. You see what you earned and the money come in.
#   3. Once you hit Next, you see the health that the shift took, and then read why. Without
#      hunger only, because with it a shift takes none.
#   4. Once you hit Next, you read what's next, like going to the cafeteria.
# At the end of your life there's no Next after 2. You see the health go right away, and that's all.
func end_shift() -> void:
	is_ending_shift = true
	_read("Your shift is over.")
	await next_hit
	var result: Dictionary = scene.pay_out()
	text.add_sums(text.new_turn(), result["rows"], result["earned"])
	_show_life()
	layout(wide)
	status.show_earnings(result["earned"], not Run.has_hunger)
	await _wait_for_status()
	if Run.is_over():
		status.show_health_loss()
		await _wait_for_status()
		day_over.emit()
		return
	if not Run.has_hunger:
		await next_hit
		status.show_health_loss()
		await _wait_for_status(HEALTH_NOTE_DELAY, _read.bind(scene.health_note()))
	await next_hit
	is_ending_shift = false
	_read(scene.what_is_next())


# Something new to read, on a turn of its own.
func _read(line: String) -> void:
	_add_next(text.new_turn(), line)
	_show_life()
	layout(wide)


# "then" comes after "wait" more seconds, while you still can't hit Next.
func _wait_for_status(wait: float = 0, then: Callable = Callable()) -> void:
	is_counting = true
	send_button.disabled = true
	await status.finished
	if wait > 0:
		await get_tree().create_timer(wait).timeout
	if then.is_valid():
		then.call()
	is_counting = false
	send_button.disabled = busy


# So you can type right away, and Enter sends it. With a touchscreen, focusing the box would
# open the keyboard.
func _focus_box() -> void:
	if not popup.visible and not _has_big_button() and not DisplayServer.is_touchscreen_available():
		box.grab_focus()


func _close_keyboard() -> void:
	if DisplayServer.is_touchscreen_available():
		box.release_focus()


# Without this there's no cursor on a phone, because the browser has the focus while the
# keyboard is open.
# In voice mode, closing the keyboard without a sentence brings the big button back.
func _on_box_opened(is_open: bool) -> void:
	box.caret_force_displayed = is_open and DisplayServer.is_touchscreen_available()
	if not is_open and is_typing and not busy and box.text.is_empty():
		is_typing = false
		layout.call_deferred(wide)


func _set_box(new_text: String) -> void:
	box.text = new_text
	box.caret_column = new_text.length()
	Web.set_keyboard_text(new_text)


# Shows the place you're in now.
func _open_place() -> void:
	if scene != null:
		picture.remove_child(scene)
		scene.queue_free()
	scene = load(LifeScene.file_now()).instantiate()
	scene.went_on.connect(_go_on)
	scene.stopped.connect(_stop)
	scene.shift_over.connect(end_shift)
	talk_button.talk_language = scene.input_language()
	picture.add_child(scene)
	_close_menus()
	if not is_leaving:
		_introduce()
	before.clear()
	has_talked = false


# What you read before you start there, if there's anything.
func _introduce() -> void:
	popup.open(scene.introduction())
	if popup.visible:
		_close_keyboard()   # there's nothing to type yet


func _show_stats() -> void:
	status.has_money = scene.shows_money()
	status.show_life()
	stats_menu.show_life()


func _show_life() -> void:
	_show_stats()
	phrase_menu.visible = not is_bedtime and scene.has_phrases()
	phrase_menu.show_phrases(scene.phrases(), scene.new_phrase())
	talk_button.expected = scene.expected()
	rulebook.show_rules(scene.rulebook())
	_show_tags()


# A label that has to fit in a width gets smaller letters until it does.
func _show_tags() -> void:
	if scene.is_left():
		return
	for old: Node in tags.get_children():
		old.free()
	for tag: Dictionary in scene.tags():
		var label: Label = Label.new()
		label.theme_type_variation = &"Tag"
		label.text = tag["text"]
		tags.add_child(label)
		if tag.has("color"):
			_color_tag(label, tag["color"])
		var letters: int = clampi(roundi(scene.scale.x * 2.2), 12, 19) if wide else 14   # on a wide phone the picture is small
		label.add_theme_font_size_override("font_size", letters)
		while tag.has("width") and label.get_minimum_size().x > tag["width"] * scene.scale.x and letters > SMALLEST_TAG:
			letters -= 1
			label.add_theme_font_size_override("font_size", letters)
		label.size = Vector2.ZERO
		label.position = (scene.position + tag["at"] * scene.scale - label.size / 2).round()


func _color_tag(label: Label, color: Color) -> void:
	var paper: StyleBoxFlat = label.get_theme_stylebox("normal").duplicate()
	paper.bg_color = color
	label.add_theme_stylebox_override("normal", paper)
	if color.srgb_to_linear().get_luminance() < 0.18:   # darker than this, light letters are easier to read
		label.add_theme_color_override("font_color", TAG_LETTERS)


func _where_you_are() -> Rect2:
	var you: Rect2 = scene.where_you_are()
	return Rect2(scene.position + you.position * scene.scale, you.size * scene.scale)


func _place_bubble() -> void:
	var you: Rect2 = _where_you_are()
	var head: Vector2 = Vector2(you.get_center().x, you.position.y)
	var margin: float = bubble.MARGIN
	var top: float = phrase_menu.button.position.y + phrase_menu.button.size.y
	var left: float = rulebook.button.position.x + rulebook.button.size.x + margin
	bubble.layout(wide, head, scene.looks_right(), scene.scale.x, Rect2(left, top, picture.size.x - margin - left, 0))


func _set_busy(now_busy: bool) -> void:
	busy = now_busy
	send_button.disabled = busy or is_counting
	_show_whether_you_can_type()
	if not busy:
		bubble.hide()


func _show_whether_you_can_type() -> void:
	box.theme_type_variation = &"" if _can_type() else &"InertBox"
	box.mouse_default_cursor_shape = CURSOR_IBEAM if _can_type() else CURSOR_ARROW
	paste_button.set_active(_can_type())
	# A tap would open the phone's keyboard. If that's already open, it stays open for what comes next.
	var ignores_taps: bool = not _can_type() and DisplayServer.is_touchscreen_available()
	box.mouse_filter = MOUSE_FILTER_IGNORE if ignores_taps else MOUSE_FILTER_STOP
	# Words for nobody would wait in the box, but with the big button there isn't one.
	var is_heard: bool = scene.can_talk() or not _has_big_button()
	talk_button.set_active(_can_type() and not busy and is_heard)
	keyboard_button.disabled = busy or not _can_type()
	if not talk_button.is_listening:
		equalizer.show_pitches("")


# Before the first sentence against the clock, it says what the box is for. While you talk,
# it says what the mic is doing.
func _show_hint() -> void:
	if not talk_status.is_empty():
		box.placeholder_text = talk_status
		return
	box.placeholder_text = "Type your response here" if scene.is_timed() and not has_talked else ""


func layout(is_wide: bool) -> void:
	wide = is_wide
	var is_timed: bool = scene.is_timed()
	text.set_wide(wide)
	side.visible = wide
	behind_menu.visible = wide
	var is_feedback: bool = _is_reading()
	send_button.text = "Go to bed" if is_bedtime else "Next" if is_feedback else "Send" if wide or is_timed else "↑"
	send_button.theme_type_variation = &"NextButton" if is_feedback else &"SendButton"
	send_button.add_theme_font_size_override("font_size", 18 if wide or is_bedtime else 16 if is_timed or is_feedback else 24)
	box.add_theme_font_size_override("font_size", 21 if wide else 16)
	is_typing = is_typing and Settings.voice_mode
	Mic.keep_open(Settings.voice_mode)
	var has_big_button: bool = _has_big_button()
	if has_big_button != talk_button.is_big and talk_button.is_talking:
		talk_button.cancel()
		_stop_talking(text_before_talking)
	talk_button.set_big(has_big_button)
	talk_button.is_way_back = is_typing
	talk_button.theme_type_variation = &"BigTalkButton" if has_big_button else &"SendButton"
	talk_button.visible = not is_bedtime
	box.visible = not has_big_button and not is_bedtime
	for part: Control in [bottom, equalizer, keyboard_button]:
		part.visible = has_big_button
	send_button.visible = not has_big_button or is_feedback
	_show_whether_you_can_type()
	_show_hint()
	status.visible = not is_timed or is_leaving   # so you see that it's later
	var status_height: float = 0.0 if is_timed else STATUS_HEIGHT

	if wide:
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
		if has_big_button:
			var top: float = size.y - clampf(roundf(size.y * BOTTOM_PART), BOTTOM_HEIGHT, TALLEST_BOTTOM)
			top = maxf(top, text.position.y + 90)   # a phone held sideways needs room for the text
			text.size.y = top - 10 - text.position.y
			text.fit_letters(text.size, Settings.letters)
			_layout_bottom(Rect2(picture.size.x + 4, top, side_width - 4, size.y - top))
		else:
			text.set_letters(Settings.letters)
	elif has_big_button:
		var room: float = size.y - status_height - BOTTOM_HEIGHT
		var text_height: float = minf(TIMED_TEXT_HEIGHT if is_timed else TEXT_HEIGHT, room * 0.4)
		var picture_height: float = minf(size.x * 400 / 390, room - text_height)
		text_height += floorf((room - picture_height - text_height) / 2)   # the bottom gets the other half
		picture.size = Vector2(size.x, picture_height)
		status.position = Vector2(0, picture_height)
		status.size = Vector2(size.x, STATUS_HEIGHT)
		text.position = Vector2(16, picture_height + status_height)
		text.size = Vector2(size.x - 32, text_height)
		text.fit_letters(text.size - Vector2(0, 10), Settings.letters)
		var top: float = text.position.y + text_height
		_layout_bottom(Rect2(0, top, size.x, size.y - top))
	else:
		var send_width: float = 74 if is_timed or is_feedback else 46
		var room: float = size.y - status_height - 60
		var picture_height: float = minf(size.x * 400 / 390, room - minf(TEXT_HEIGHT, room * 0.4))
		var text_height: float = room - picture_height
		text.fit_letters(Vector2(size.x - 32, text_height - 10), Settings.letters)
		picture.size = Vector2(size.x, picture_height)
		status.position = Vector2(0, picture_height)
		status.size = Vector2(size.x, STATUS_HEIGHT)
		text.position = Vector2(16, picture_height + status_height)
		text.size = Vector2(size.x - 32, text_height)
		box.position = Vector2(12, text.position.y + text_height)
		box.size = Vector2(size.x - 12 - 8 - 46 - 8 - send_width - 12, 48)
		talk_button.position = Vector2(size.x - 12 - send_width - 8 - 46, box.position.y)
		talk_button.size = Vector2(46, 48)
		send_button.position = Vector2(size.x - 12 - send_width, box.position.y)
		send_button.size = Vector2(send_width, 48)
	# The same color as what's behind the text anyway.
	behind_text.color = side.get_theme_stylebox("panel").bg_color if wide else get_theme_color("background", "Screen")
	behind_text.position = Vector2(picture.size.x + 4 if wide else 0.0, status.position.y)
	var text_end: float = bottom.position.y if has_big_button else picture.size.y - 4 if wide else box.position.y
	behind_text.size = Vector2(size.x - behind_text.position.x, text_end - behind_text.position.y)
	paste_button.layout()
	if is_bedtime:
		send_button.position.x = box.position.x
		send_button.size.x = size.x - box.position.x * 2
	BaseScene.fit(scene, scene.view_wide if wide else scene.view_tall, picture.size, get_window().content_scale_factor)
	scene.edges = Vector2(-scene.position.x, picture.size.x - scene.position.x) / scene.scale.x
	scene.set_wide(wide)
	phrase_menu.layout(wide, picture.size.y)
	stats_menu.layout(wide, picture.size.y)
	# On a phone the Menu button is next to it, and on a wide screen that's over the text.
	var phrases: Rect2 = Rect2(phrase_menu.button.position, phrase_menu.button.size)
	rulebook.layout(wide, phrases, size.y)
	for arrow: Button in arrows:
		arrow.visible = arrow.way in scene.ways() and not is_bedtime
		arrow.size = Vector2.ONE * arrow.SIZE
		var margin: float = phrase_menu.button.position.x
		arrow.position = Vector2(margin if arrow.way < 0 else picture.size.x - margin - arrow.SIZE, picture.size.y - margin - arrow.SIZE)
	tip.next = Rect2(send_button.position, send_button.size)
	tip.lowest = size.y
	tip.arrow = Rect2(arrows[1].position, arrows[1].size)
	for first: Dictionary in scene.shortcuts().slice(0, 1):
		shortcut.position = scene.position + first["at"].position * scene.scale
		shortcut.size = first["at"].size * scene.scale
	tip.shortcut = Rect2(shortcut.position, shortcut.size)
	tip.health = Rect2(status.position + status.health.position, Vector2(status.size.x, status.size.y - status.health.position.y))
	if is_timed:
		tip.layout(Rect2(rulebook.button.position, rulebook.button.size), picture.size, _where_you_are().position.y)
	else:   # there's no button with the rulebook, and nobody to read about
		tip.layout(Rect2(rulebook.button.position - Vector2(tip.GAP, 0), Vector2.ZERO), picture.size, picture.size.y)
	if wide:
		timer.layout(0, picture.size.x, phrases)
	else:
		timer.layout(phrases.end.x, size.x - MENU_WIDTH, phrases)
	var right_of_you: float = _where_you_are().end.x
	var below_picture: Rect2 = Rect2(0, picture.size.y, size.x, size.y - picture.size.y)
	if wide:
		popup.layout(true, Rect2(right_of_you, 0, picture.size.x - right_of_you, picture.size.y), size.y - popup.MARGIN)
	else:
		popup.layout(false, below_picture, size.y - phrases.end.y - popup.MARGIN / 2)
	_place_bubble()
	tags.size = picture.size
	darkness.size = picture.size
	_show_tags()


# The darker part of voice mode. The button that you hold while you talk is a bit above the
# middle, with the squares, the keyboard button and Next in the corners around it.
func _layout_bottom(part: Rect2) -> void:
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
		if other == equalizer and not equalizer.visible or other == send_button and not scene.is_timed() and not _is_reading():
			continue
		var nearest: Vector2 = middle.clamp(other.position, other.position + other.size)
		button_size = minf(button_size, (middle.distance_to(nearest) - BIG_BUTTON_GAP) * 2)
	talk_button.size = Vector2.ONE * button_size
	talk_button.position = middle - talk_button.size / 2
