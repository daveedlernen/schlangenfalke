extends LifeScene
# The interview for the job as a cashier. An answer counts when it has no mistake and
# answers the question.

# Each question comes with two answers for the list.
const QUESTIONS: Dictionary = {
	"Wie heißen Sie?": ["Ich heiße …", "Mein Name ist …"],
	"Woher kommen Sie?": ["Ich komme aus dem Ausland.", "Ich komme von weit her."],
	"Was machen Sie im Moment?": ["Ich arbeite hier im Supermarkt.", "Ich lerne Deutsch."],
	"Warum möchten Sie hier arbeiten?": ["Ich arbeite gern mit Menschen.", "Ich möchte mehr Geld verdienen."],
	"Sprechen Sie Englisch?": ["Ja, ich spreche Englisch.", "Nein, leider nicht."],
	"Können Sie auch am Samstag arbeiten?": ["Ja, das ist kein Problem.", "Ja, sehr gern."],
	"Wann können Sie anfangen?": ["Ich kann morgen anfangen.", "Ich kann sofort anfangen."],
	"Was machen Sie in Ihrer Freizeit?": ["Ich lese gern.", "Ich spiele mit der Katze."],
}

# What a phone shows. There Heimatlos sits closer to the desk.
const BOTH_OF_YOU: Rect2 = Rect2(13, -5, 73, 69)
const SEAT_AT: Dictionary = { true: 4, false: 12 }

# What the manager can say to a good answer.
const PRAISE: Array[String] = ["„Gut“, says the manager.", "„Sehr schön“, says the manager."]

var _text: String = ""


func _init() -> void:
	super()
	walls = "interview"
	view_tall = BOTH_OF_YOU
	hints = "The player is in a job interview. Any answer that makes sense for the manager's question counts, whether it's true or not, and a short one like „Ja, gern.“ is enough for a yes or no question."


func _is_over() -> bool:
	return Run.life["asked"] >= Run.QUESTIONS


func deeds() -> Array[Dictionary]:
	if _is_over():
		return _going_to(["store", "home"])
	return [_deed("question", "answered", "the sentence answers the question „%s“" % _question(), _answer)]


func phrases() -> Array[Dictionary]:
	if _is_over():
		return _phrases_for_going_to(["store", "home"])
	return [_phrase("Answer the question", QUESTIONS[_question()])]


func _question() -> String:
	return QUESTIONS.keys()[Run.life["asked"]]


func _answer() -> String:
	_text = (["The manager nods and writes something down.", "The manager smiles."] + PRAISE).pick_random()
	_finish(true)
	return ""


func apply(changes: Array) -> Dictionary:
	_text = ""
	var was_over: bool = _is_over()
	# Two sentences can both answer the question, but it's still one answer.
	var result: Dictionary = super(changes if was_over else changes.slice(0, 1))
	if _text.is_empty() and not was_over:
		_text = "The manager waits, but that doesn't answer the question."
		_finish(false)
	return result


func apply_mistake() -> Dictionary:
	_text = "The manager raises an eyebrow and writes something down."
	if not _is_over():
		_finish(false)
	return super()


func _finish(was_right: bool) -> void:
	if not Run.answer(was_right):
		return
	_text += "\nYou answered %d of %d questions well. " % [Run.life["right"], Run.QUESTIONS]
	if Run.was_hired():
		_text += "The job as a cashier is yours, and you start tomorrow. A customer pays you $%d there." % Run.WAGES["cashier"]
	else:
		_text += "It takes %d, so you don't get the job. You can apply again." % Run.RIGHT_ANSWERS


func line(result: Dictionary, _had_mistake: bool) -> String:
	return _text if not _text.is_empty() else result["refused"]


func speaker() -> Dictionary:
	return { "voice": Voices.MANAGER, "how": Voices.STRICT }


func next_lines() -> PackedStringArray:
	if _is_over():
		return []
	var left: Array = QUESTIONS.keys().slice(Run.life["asked"] + 1, Run.QUESTIONS)
	return PackedStringArray(left.slice(0, 1)) + Voices.spoken(" ".join(PRAISE))


func opening() -> String:
	if _is_over():
		return "The interview is over. Where do you go?"
	return "The manager of the supermarket has %d questions for you.\n%s" % [Run.QUESTIONS, what_is_next()]


func what_is_next() -> String:
	return "Where do you go?" if _is_over() else "„%s“" % _question()


func describe() -> PackedStringArray:
	var lines: PackedStringArray = super()
	lines.append("The player is in the office of the supermarket's manager, for an interview.")
	lines.append("The interview is over." if _is_over() else "The manager asks: „%s“" % _question())
	return lines


func draw() -> void:
	$Heimatlos.frame_coords = Vector2i(_eyes_column(), 0 if _has_vest() else 1)
	$Heimatlos.position.x = SEAT_AT[wide]
