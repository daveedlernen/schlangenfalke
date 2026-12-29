extends Node
# Everything that only matters when the simulator runs in a browser: pasting,
# the phone's keyboard, and remembering things between visits.

# Set once at startup. Anything that has to differ in a browser checks this.
var in_browser: bool = OS.has_feature("web")

# Have to stay in variables, or the browser loses the callbacks.
var _paste_callback: JavaScriptObject
var _clipboard_callback: JavaScriptObject
var _resize_callback: JavaScriptObject

signal visible_area_changed
signal pasted


func _ready() -> void:
	if not in_browser:
		return
	# The tab says which branch this is, like in the address. export_presets.cfg does the same
	# while the page loads.
	get_window().title = folder().get_file()
	_set_up_paste()
	_resize_callback = JavaScriptBridge.create_callback(_on_visible_area_changed)
	var viewport: JavaScriptObject = JavaScriptBridge.get_interface("window").visualViewport
	viewport.addEventListener("resize", _resize_callback)
	viewport.addEventListener("scroll", _resize_callback)


# Godot's web build catches Ctrl+V before the browser can act on it, and LineEdit
# then pastes an old, usually empty, clipboard. This hides Ctrl+V (Cmd+V) from
# Godot, so the browser sends its normal paste event, and puts that text in the box.
func _set_up_paste() -> void:
	JavaScriptBridge.eval("""
		window.addEventListener("keydown", (event) => {
			if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === "v") {
				event.stopImmediatePropagation();
			}
		}, true);
	""", true)
	JavaScriptBridge.eval("""
		window.readClipboard = (question, use) => {
			const ask = () => use(prompt(question) ?? "");
			if (!navigator.clipboard?.readText) return ask();
			navigator.clipboard.readText().then(use, async () => {
				const allowed = await navigator.permissions.query({ name: "clipboard-read" }).catch(() => null);
				if (allowed?.state === "denied") ask();
			});
		};
	""", true)
	_paste_callback = JavaScriptBridge.create_callback(_on_paste)
	JavaScriptBridge.get_interface("window").addEventListener("paste", _paste_callback)


func _on_paste(args: Array) -> void:
	var event: JavaScriptObject = args[0]
	event.preventDefault()

	var box: LineEdit = get_viewport().gui_get_focus_owner() as LineEdit
	if box == null or not box.editable:
		return
	_insert(box, str(event.clipboardData.getData("text")))


# For a button that pastes. This has to be called during a tap, or the browser doesn't
# let the game read what you've copied. Some browsers ask you first. In one that never lets
# the game read it, you get the browser's own dialog, where you can paste.
func paste_into(box: LineEdit) -> void:
	if not in_browser:
		_insert(box, DisplayServer.clipboard_get())
		return
	_clipboard_callback = JavaScriptBridge.create_callback(func(args: Array) -> void:
		if is_instance_valid(box):
			_insert(box, str(args[0]))
			set_keyboard_text(box.text))
	JavaScriptBridge.get_interface("window").readClipboard("Paste it here", _clipboard_callback)


func _insert(box: LineEdit, new_text: String) -> void:
	if box.has_selection():
		var from: int = box.get_selection_from_column()
		box.delete_text(from, box.get_selection_to_column())
		box.caret_column = from
	box.insert_text_at_caret(new_text.strip_escapes())
	box.text_changed.emit(box.text)   # inserting from code doesn't send this
	pasted.emit()


func _on_visible_area_changed(_args: Array) -> void:
	visible_area_changed.emit()


# The part of the page you can see. A phone's keyboard covers the bottom of the
# page without making the page smaller, so the window's size isn't enough.
func visible_area(window_size: Vector2) -> Rect2:
	if not in_browser:
		return Rect2(Vector2.ZERO, window_size)
	var viewport: JavaScriptObject = JavaScriptBridge.get_interface("window").visualViewport
	var top: float = float(viewport.offsetTop)
	return Rect2(0, top, window_size.x, minf(float(viewport.height), window_size.y - top))


# A tap on the game closes the phone's keyboard, because Godot gives the focus to the canvas
# with every tap. This stops that until it's called with false, so the game decides when the
# keyboard closes.
func hold_keyboard(hold: bool) -> void:
	if in_browser:
		JavaScriptBridge.eval("""{
			const canvas = document.querySelector("canvas");
			if (%s) canvas.focus = () => {
				if (document.activeElement.tagName !== "INPUT") HTMLElement.prototype.focus.call(canvas);
			}; else delete canvas.focus;
		}""" % hold)


# The browser's keyboard remembers what you've typed until it closes. While it stays open,
# it has to know when the text in the box is a different one.
func set_keyboard_text(text: String) -> void:
	if in_browser:
		JavaScriptBridge.eval("""
			for (const input of document.querySelectorAll("input")) input.value = %s;
		""" % JSON.stringify(text))


# A phone only offers Paste on the browser's own text boxes, and the boxes here
# are drawn by Godot. This opens the browser's own dialog instead.
# Returns "" for Cancel, and for OK with nothing in it.
func ask(question: String) -> String:
	var answer: Variant = JavaScriptBridge.get_interface("window").prompt(question)
	return "" if answer == null else str(answer).strip_edges()


# "sessionStorage" lasts through a refresh and is erased when the tab is closed.
# "localStorage" stays until the browser's data is cleared.
func load_text(storage: String, item: String) -> String:
	var saved: Variant = JavaScriptBridge.get_interface(storage).getItem(item)
	return "" if saved == null else str(saved)


func save_text(storage: String, item: String, text: String) -> void:
	if text.is_empty():
		JavaScriptBridge.get_interface(storage).removeItem(item)
	else:
		JavaScriptBridge.get_interface(storage).setItem(item, text)


# What's after the # in the address, like "#worker=...&password=...". It's taken out of the
# address, so it isn't there when you copy the address or show somebody the screen.
func take_from_address() -> Dictionary:
	var parts: Dictionary = {}
	for part: String in str(JavaScriptBridge.get_interface("location").hash).trim_prefix("#").split("&", false):
		parts[part.get_slice("=", 0)] = part.get_slice("=", 1).uri_decode()
	if not parts.is_empty():
		JavaScriptBridge.eval("history.replaceState(null, '', location.pathname + location.search)")
	return parts


# The folder the page is in, like "/schlangenfalke/dev/".
func folder() -> String:
	return str(JavaScriptBridge.get_interface("location").pathname).get_base_dir()


# The flag for everything that's only there for testing: the debug list on the main menu, and
# the rows in the Menu that start with "Debug". Every branch has its own page. The one of
# master is for everybody, so it's off there. It's on everywhere else, like on dev.
func has_debug() -> bool:
	return not (in_browser and folder().get_file() == "main")
