class_name Chat
extends CanvasLayer
## Enter, and you can say something. Whoever is close enough hears it, or the one you call by name. What they answer
## stands here, too, in case you looked away. See talking.gd.

const HEARD := 14.0
const KEPT := 7
const STAYS := 16.0             # seconds

var calling: Calling            # "creator, ..."
var to: CatMind                 # whom you picked in the wheel
var _field := LineEdit.new()
var _log := VBoxContainer.new()
var _lines: Array[Dictionary] = []
var _talked := -1e6             # when you said something last
var _time := 0.0
var _fresh := false             # nothing written yet

@onready var main: Node3D = get_parent()


func _ready() -> void:
	main.world.somebody_said.connect(heard)
	calling = Calling.new(main, _put)
	layer = 6 # not through the filter: this is for reading
	_field.max_length = 160
	_field.placeholder_text = "say something"
	_field.visible = false
	_field.anchor_top = 1.0
	_field.anchor_bottom = 1.0
	_field.offset_left = 28
	_field.offset_right = 28 + 560
	_field.offset_top = -136
	_field.offset_bottom = -96
	_field.text_submitted.connect(func(text: String) -> void:
		close()
		say(text))
	add_child(_field)
	_log.anchor_top = 1.0
	_log.anchor_bottom = 1.0
	_log.offset_left = 30
	_log.offset_right = 600
	_log.offset_bottom = -148
	_log.offset_top = -148
	_log.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_log.add_theme_constant_override("separation", 4)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_log)


func is_open() -> bool:
	return _field.visible


func open(m: CatMind = null) -> void:
	to = m
	_field.text = ""
	_field.placeholder_text = "say something to the " + m.whose if m else "say something, or:  creator, i want ..."
	_field.visible = true
	_fresh = true
	keep_writing.call_deferred(_field)


## The cursor stays in there, also after Tab, or if you were walking with the arrow keys.
static func keep_writing(field: LineEdit) -> void:
	if field.is_visible_in_tree() and field.get_window().has_focus() and not field.is_editing():
		field.grab_focus()
		field.edit()


func close() -> void:
	_field.visible = false
	_field.release_focus()


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed:
		return
	if event.physical_keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif _fresh and event.echo: # still the key that opened it
		get_viewport().set_input_as_handled()
	else:
		_fresh = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and not is_open() \
			and not main.panel.visible and not main.player.seated and not main.world.away and not main.wheel.is_open() and not main.hands.is_busy() and main.hands.question.get("kind", "") != "word":
		open()
		get_viewport().set_input_as_handled()


## Who hears that?
func listener(text: String) -> CatMind:
	var words := " " + text.to_lower() + " "
	var best: CatMind
	var near := HEARD
	for m: CatMind in main.world.minds():
		var far: float = m._here().distance_to(CatMind._flat(main.player.position))
		if far > HEARD * 1.6:
			continue
		if m == to and far < HEARD or (words.contains(m.whose) and not words.contains("the " + m.whose)):
			return m
		# Whoever you were just talking with is the one you mean, even if the other stands closer.
		if m.talking.now.is_open():
			far = far * 0.2 - m.talking.now.turn * 1e-4
		if far < near:
			near = far
			best = m
	return best


func say(text: String) -> void:
	text = text.strip_edges()
	if text == "":
		return
	_put("you", text)
	_talked = _time
	var rest: Variant = Calling.after_the_name(text)
	if rest != null:
		for near: CatMind in main.world.minds(): # they know who that is
			if near._here().distance_to(CatMind._flat(main.player.position)) < HEARD:
				near.looks_at_you = 4.0
		calling.hear(rest)
		return
	var m := listener(text)
	if m == null:
		_put("", "nobody is close enough to hear that")
		return
	if _answers_a_question(text, m):
		return
	if m.doing == "sleep":
		_put("", "the %s is asleep" % m.whose)
	m.talking.hear(text)


## If one of them just asked you something, that may be the answer.
func _answers_a_question(text: String, m: CatMind) -> bool:
	var hands: YourHands = main.hands
	if hands.question.is_empty() or hands.asker != m._with_you:
		return false
	var said := text.to_lower()
	match hands.question.kind:
		"yes":
			var meant: String = m.talking.understand(text).kind
			if meant in ["yes", "no"]:
				hands.answer(meant == "yes")
				return true
		"pick":
			for i in hands.question.options.size():
				if said.contains(str(hands.question.options[i]).to_lower()):
					hands.answer(i)
					return true
		"word":
			if Exchange._is(Exchange.DONT_KNOW, said.rstrip("?!., ")):
				hands.answer(false)
				return true
			var word := YourHands.clean_word(text)
			if word.contains(" "): # "it's a boat"
				word = m.talking._thing_in(said).get_slice(" ", m.talking._thing_in(said).get_slice_count(" ") - 1)
			if word != "" and not word.contains(" ") and not YourWords.is_rude(word):
				hands.answer(word)
				return true
	return false


## Something one of them said. Only what it says to you, or while you two are talking; the rest stands above their heads.
func heard(whose: String, text: String) -> void:
	var to_you: bool = main.world.minds().any(func(m: CatMind) -> bool: return m.whose == whose and m.talking.is_speaking)
	if to_you or _time - _talked < 45.0 or Calling.after_the_name(text) != null:
		_put(whose, text)


func _put(whose: String, text: String) -> void:
	var l := SoftUi.label(_log, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560
	l.text = (whose + ":  " if whose != "" else "") + text
	l.add_theme_color_override("font_color", {"cat": Color("ffc9e2"), "raccoon": Color("a9e6d2"), "creator": Color("ffd36b"), "": Color("8f9cc4")}.get(whose, SoftUi.INK))
	_lines.append({"label": l, "at": _time})
	while _lines.size() > KEPT:
		_lines.pop_front().label.queue_free()


func _process(delta: float) -> void:
	_time += delta
	visible = not main.panel.visible and not main.player.seated
	if is_open():
		if visible:
			keep_writing(_field)
		else:
			close()
	for l: Dictionary in _lines.duplicate():
		var old: float = _time - l.at
		l.label.modulate.a = 1.0 if is_open() else clampf((STAYS - old) / 2.0, 0.0, 1.0)
		if old > STAYS * 3.0:
			l.label.queue_free()
			_lines.erase(l)
