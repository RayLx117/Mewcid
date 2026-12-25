class_name Chat
extends CanvasLayer
## Enter, and you can say something. Whoever is close enough hears it, or the one you call by name. What they answer
## stands here, too, in case you looked away. See talking.gd.

const HEARD := 14.0
const CALLED := 90.0            # metres their own name carries, and you, if nobody is closer
const KEPT := 7
const STAYS := 16.0             # seconds

var calling: Calling            # "creator, ..."
var to: CatMind                 # whom you picked in the wheel
var _field := LineEdit.new()
var _log := VBoxContainer.new()
var _lines: Array[Dictionary] = []
var _talked := -1e6             # when you said something last
var _time := 0.0
var _with: CatMind              # whom you talked with last
var _too := {}                  # the other one, who answers after this one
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


## Whether you write something, here or as an answer to one of them.
func is_open() -> bool:
	return _field.visible or main.asking.is_open()


func is_writing() -> bool:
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
	if not is_writing() or not event is InputEventKey or not event.pressed:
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


## Who hears that? Whoever you call by name, wherever it is. Then the one you were just talking with, then the one who is near.
## If nobody is, the nearest one hears that you say something, and comes.
func listener(text: String) -> CatMind:
	var named := _named_in(_plain_names(text))
	var best: CatMind
	var near := INF
	if named == "" and (to == null or to == _with) and is_instance_valid(_with) and _with.doing != "sleep" and _time - _talked < 90.0 and _with._here().distance_to(CatMind._flat(main.player.position)) < HEARD * 2.5:
		return _with # in the middle of a talk it stays the same one
	for m: CatMind in main.world.minds():
		var far: float = m._here().distance_to(CatMind._flat(main.player.position))
		if far > CALLED:
			continue
		if named == m.whose or named == "" and m == to and far < HEARD:
			return m
		if m.doing == "sleep":
			far += CALLED
		elif far < HEARD * 1.6 and m == _with and m.talking.now.is_open():
			far *= 0.05
		elif far < HEARD * 1.6 and m.talking.now.is_open():
			far = far * 0.4 - m.talking.now.turn * 1e-4
		if far < near:
			near = far
			best = m
	return best


## The names you gave them, as what they are: "mochi, come here" -> "cat, come here".
func _plain_names(text: String) -> String:
	for m: CatMind in main.world.minds():
		if m.given != "":
			text = RegEx.create_from_string("(?i)(?<!call you )(?<!name you )(?<!name is )\\b%s\\b(?! suits| fits)" % Senses._escaped(m.given)).sub(text, m.whose, true)
	return text


func _name_of(whose: String) -> String:
	for m: CatMind in main.world.minds():
		if m.whose == whose and m.given != "":
			return m.given
	return whose


## "Raccoon, ...", "hey cat", "what do you think, raccoon?" is said to him. "What does the raccoon think?" isn't.
static func _named_in(text: String) -> String:
	var said := text.to_lower().strip_edges()
	for row: Array in [["cat", "cat|kitty|kitten|kitty cat|mr\\.? cat"], ["raccoon", "raccoon|racoon|racoo?n|rac+oons?|rocky|trash panda|coon"]]:
		if RegEx.create_from_string("^(?:(?:hey|hi|hello|yo|ok|okay|so|and|psst|oh|good morning|good night|thanks|thank you|sorry|come here|no|yes|wait|excuse me)[, ]+)*(?:mr |little |my )?(?:%s)\\b(?!'s\\b| is\\b| was\\b| and\\b| has\\b| food\\b| or\\b| can\\b| said\\b| told\\b| looks\\b| does\\b| made\\b| likes\\b| does(?:n'?t)?\\b| are\\b)|(?:,|\\byou|\\bthanks|\\bthank you|\\bnight|\\bmorning|\\bhere|\\bsorry|\\bbye|\\bhey|\\bhi)[, ]+(?:little |my )?(?:%s)[ .!?]*$" % [row[1], row[1]]).search(said):
			return row[0]
	return ""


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
	if _answers_a_question(text, m) or main.asking.takes(text, m):
		return
	if (CityLook.is_about(text) or CityLook.wants_it_new(text)) and main.world.friend and _named_in(text) != "cat":
		var his: CatMind = main.world.friend
		if his._here().distance_to(CatMind._flat(main.player.position)) < CALLED and his.architect.city.wish(text):
			_with = his
			his.looks_at_you = 6.0
			return
	if m.doing == "sleep":
		_put("", "the %s is asleep" % m.whose)
	_with = m
	var beside: CatMind = main.world.other_of(m.whose)
	if beside:
		m.telling.overhears(beside.telling)
	m.talking.hear(_plain_names(text))
	if RegEx.create_from_string("(?i)\\b(?:both|you two|you guys|you all|y'?all|everyone|everybody|all of you|the two of you|cat and raccoon|raccoon and cat|hey guys|hi guys|hello guys|guys)\\b").search(text): # then the other one says something, too
		var o: CatMind = main.world.other_of(m.whose)
		if o and o._here().distance_to(CatMind._flat(main.player.position)) < HEARD * 1.6 and o.doing != "sleep":
			_too = {"who": o, "text": text, "first": m, "wait": 0.8}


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
	l.text = (_name_of(whose) + ":  " if whose != "" else "") + text
	l.add_theme_color_override("font_color", {"cat": Color("ffc9e2"), "raccoon": Color("a9e6d2"), "creator": Color("ffd36b"), "": Color("8f9cc4")}.get(whose, SoftUi.INK))
	_lines.append({"label": l, "at": _time})
	while _lines.size() > KEPT:
		_lines.pop_front().label.queue_free()


func _process(delta: float) -> void:
	_time += delta
	if not _too.is_empty() and not _too.first.talking.is_busy():
		_too.wait -= delta
		if _too.wait <= 0.0:
			var also := _too
			_too = {}
			also.who.talking.hear(also.text)
	visible = not main.panel.visible and not main.player.seated
	if is_writing():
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
