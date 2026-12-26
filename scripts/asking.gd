class_name Asking
extends CanvasLayer
## Now and then one of them needs you: before the first stone, or when it can't decide between two things you asked for.
## A small line at the top says who waits, and Tab opens a box where you can write whatever you want. Nobody has to answer.
## Who doesn't gets something, too: they decide themselves when the time is over.
##
## A question: {"key", "who": "cat" or "raccoon", "text", "hint": in the empty box, "options": [words for buttons], "wait": seconds,
##   "pictures": [Image, one for each option], "opens": the box comes by itself, "done": gets what you wrote, or the words of an option, or null if you said nothing}

const MOST := 3
const WIDE := 760.0
const SHOT := Vector2(372, 233)

static var pretend := false     # for checks: somebody is there

var waiting: Array[Dictionary] = []
var answered := 0
var _box := Control.new()
var _panel: SoftUi.Block
var _strip: SoftUi.Block
var _says: Label
var _who: Label
var _text: Label
var _field := LineEdit.new()
var _row := HBoxContainer.new()
var _shots := HBoxContainer.new()
var _bar := ColorRect.new()
var _time := 0.0
var _touched := 0.0             # when you typed something last

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 7 # over everything that is for reading
	_strip = SoftUi.Block.new(Vector2(560, 44), ["4c63a8", "7a5aac", "3f8aa8"], 8.0)
	_strip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_strip.position = Vector2(-280, 22)
	add_child(_strip)
	_says = SoftUi.label(_strip, 20, 1.0)
	_says.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_STOP # a click beside it isn't one into the world
	_box.visible = false
	add_child(_box)
	_panel = SoftUi.Block.new(Vector2(WIDE, 252), SoftUi.DIM, 12.0)
	_panel.there = 0.94
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.position = Vector2(-WIDE * 0.5, 20)
	_box.add_child(_panel)
	_who = SoftUi.label(_panel, 20, 0.7)
	_who.position = Vector2(28, 16)
	_text = SoftUi.label(_panel, 20, 1.0)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.position = Vector2(28, 48)
	_text.size = Vector2(WIDE - 56, 76)
	_field.max_length = 300
	_field.position = Vector2(28, 132)
	_field.size = Vector2(WIDE - 56, 42)
	_field.text_submitted.connect(func(t: String) -> void:
		if t.strip_edges() != "":
			give(t.strip_edges()))
	_field.text_changed.connect(func(_t: String) -> void: _touched = _time)
	_panel.add_child(_field)
	_row.position = Vector2(28, 188)
	_row.size = Vector2(WIDE - 56, 40)
	_row.add_theme_constant_override("separation", 12)
	_panel.add_child(_row)
	_shots.position = Vector2(0, -SHOT.y - 16)
	_shots.add_theme_constant_override("separation", 16)
	_panel.add_child(_shots)
	_bar.color = Color("7fd6ff")
	_bar.position = Vector2(28, 240)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_bar)


func is_somebody_there() -> bool:
	return (DisplayServer.get_name() != "headless" or pretend) and not SurfTest.is_wanted() and not main.world.away


## Whether that line is up there now.
func is_calling() -> bool:
	return visible and _strip.visible


func is_open() -> bool:
	return _box.visible


## You are typing an answer right now.
func is_writing() -> bool:
	return is_open() and _field.text != "" and _time - _touched < 60.0


## false if too many of them want something already.
func ask(q: Dictionary) -> bool:
	if waiting.size() >= MOST or waiting.any(func(o: Dictionary) -> bool: return o.key == q.key):
		return false
	q.left = q.get("wait", 60.0)
	waiting.append(q)
	main.chat._put(q.who, q.text)
	var m := _mind_of(q.who)
	if m:
		m.feelings.say(q.text, "idea", 1.0)
		m.looks_at_you = 6.0
	return true


func _mind_of(who: String) -> CatMind:
	for m: CatMind in main.world.minds():
		if m.whose == who:
			return m
	return null


## That isn't asked anymore, and nobody hears an answer.
func drop(key: String) -> void:
	waiting = waiting.filter(func(q: Dictionary) -> bool: return q.key != key)
	if waiting.is_empty():
		close()


## Your answer to the first one. null: none.
func give(answer: Variant) -> void:
	if waiting.is_empty():
		return
	var q: Dictionary = waiting.pop_front()
	close()
	if answer is String:
		answered += 1
		main.chat._put("you", answer)
	if q.done.is_valid():
		q.done.call(answer)


## What you say in the chat may be meant for it. Only if it's no question of your own, and long enough to be one.
func takes(text: String, m: CatMind) -> bool:
	if waiting.is_empty() or m == null or waiting[0].who != m.whose or text.strip_edges().ends_with("?"):
		return false
	var said := Pastime._match("(?i)^(?:(?:hey |ok |okay )?(?:raccoon|cat)[, ]+)").sub(text.strip_edges(), "")
	var q: Dictionary = waiting[0]
	for o: String in q.get("options", []):
		if said.to_lower().contains(o.to_lower()):
			give(o)
			return true
	if q.has("fits") and q.fits.is_valid() and not q.fits.call(said):
		return false
	give(said)
	return true


func open() -> void:
	if waiting.is_empty() or not can_open():
		return
	var q := waiting[0]
	_who.text = "the %s wants to know" % q.who
	_text.text = q.text
	_field.text = ""
	_field.placeholder_text = q.get("hint", "write anything")
	for c in _row.get_children() + _shots.get_children():
		c.queue_free()
	for i in q.get("pictures", []).size():
		_picture(q.pictures[i], q.options[i])
	for o: String in q.get("options", []):
		_button(o, func() -> void: give(o))
	_button("not now", close)
	_box.visible = true
	_touched = _time
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Chat.keep_writing.call_deferred(_field)


func _button(words: String, then: Callable) -> void:
	var b := Button.new()
	b.text = "  %s  " % words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 38
	b.pressed.connect(then)
	_row.add_child(b)


func _picture(image: Image, words: String) -> void:
	var b := Button.new()
	b.custom_minimum_size = SHOT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: give(words))
	var shot := TextureRect.new()
	shot.texture = ImageTexture.create_from_image(image)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(shot)
	_shots.add_child(b)


func close() -> void:
	if not _box.visible:
		return
	_box.visible = false
	_field.release_focus()
	if not main.panel.visible and not main.player.seated:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func can_open() -> bool:
	return not main.panel.visible and not main.player.seated and not main.world.away and not main.wheel.is_open() and not main.chat.is_writing() and not main.hands.is_busy() and not main.get_node("Journal")._open and not main.watching.on


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if is_open() and event.physical_keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_TAB and not waiting.is_empty() and (is_open() or can_open()):
		if is_open():
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	var reads: bool = main.panel.visible or main.world.away
	visible = not reads
	_strip.visible = not waiting.is_empty() and not is_open()
	if waiting.is_empty():
		return
	if is_open() and reads:
		close()
	var q := waiting[0]
	if is_open():
		Chat.keep_writing(_field)
	if reads or main.player.seated: # you can't see it now
		return
	if q.get("opens", false) and can_open() and get_window().has_focus():
		q.opens = false
		open()
	if not is_open() or _field.text == "" and _time - _touched > 2.0: # nobody gets hurried while they write
		q.left -= delta
	_says.text = "the %s is waiting for your answer      Tab" % q.who
	_strip.light_up(0.55 + 0.45 * sin(_time * 3.0))
	_bar.size = Vector2((WIDE - 56.0) * clampf(q.left / q.get("wait", 60.0), 0.0, 1.0), 4)
	if q.left <= 0.0 and (not is_open() or _field.text == ""):
		give(null)
