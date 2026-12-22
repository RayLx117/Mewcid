class_name Wheel
extends CanvasLayer
## E in front of one of them, and there is what you two could do: a ring with seven places and the way out at the
## bottom. Empty ones wait for whatever this world learns next; when there is more than fits, the mouse wheel turns to
## the next page. New abilities put themselves in here with "with": "animal", see abilities.gd.

const AROUND := 7
const SHADER := preload("res://shaders/wheel_ui.gdshader")
const ACROSS := 480.0           # pixels
const MIDDLE := 160.0           # where the words are, from the middle of it
const WORD := Vector2(108, 60)
const ORDER := [0, 1, 7, 2, 6, 3, 5] # the top first; 4 is the bottom
const COLORS := [["7a5aac", "b27ec4", "4d468c"], ["3f70b4", "62b2ca", "35508e"], ["5f9160", "98ba6c", "3f6e66"], ["c4523f", "e08a58", "8e3c4c"]]

var who: CatMind
var page := 0
var chosen := -1                # a place around, 4 is out, -1 is nothing yet

var _all: Array[Dictionary] = []
var _ring := ColorRect.new()
var _light := PackedFloat32Array()
var _paint := PackedColorArray()
var _words: Array[Label] = []
var _name: Label
var _pages: Label
var _middle := Control.new()
var _pointer := Vector2.ZERO
var _open := 0.0

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 2
	visible = false
	_middle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_middle)
	_ring.size = Vector2.ONE * ACROSS
	_ring.position = Vector2.ONE * ACROSS * -0.5
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.material = ShaderMaterial.new()
	_ring.material.shader = SHADER
	_middle.add_child(_ring)
	_light.resize(8)
	_paint.resize(24)
	for i in 8:
		var l := SoftUi.label(_middle)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size = WORD
		l.position = Vector2.UP.rotated(i * TAU / 8.0) * MIDDLE - WORD * 0.5
		_words.append(l)
	_name = SoftUi.label(_middle, 20)
	_name.position = Vector2(-120, -18)
	_name.size.x = 240
	_pages = SoftUi.label(_middle, 10, 0.7)
	_pages.position = Vector2(-120, 10)
	_pages.size.x = 240


func is_open() -> bool:
	return who != null


## What the two of you could do now: {"label", "then"}.
func choices(m: CatMind) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"label": "pet", "then": func() -> void: main.hands.pet(m)}]
	if not main.carrying.held().is_empty():
		out.append({"label": "give", "then": func() -> void: main.carrying.give(m)})
	out.append({"label": "talk", "then": func() -> void: main.chat.open(m)})
	var all: Abilities = main.world.abilities
	if all.room_for_you():
		out.append({"label": "join in", "then": func() -> void: main.hands.try_it_too()})
	for name: String in all.library:
		if all.about(name).get("with", "") == "animal":
			out.append({"label": str(all.about(name).doing), "then": func() -> void: all.begin(name, "you", {}, m.whose)})
	return out


func open(m: CatMind) -> void:
	who = m
	_all = choices(m)
	page = 0
	chosen = -1
	_pointer = Vector2.ZERO
	_open = 0.0
	visible = true
	m.looks_at_you = 4.0
	if m.doing in ["wander", "visit_go"] and m.is_free_for_you(): # it waits for what you want
		m._stand_still()
		m._be("rest", 6.0)
	main.world.sounds.step(main.player.position, 0.3, 0.9)
	_fill()


func close() -> void:
	who = null
	visible = false


func many() -> int:
	return maxi(ceili(_all.size() / float(AROUND)), 1)


func _fill() -> void:
	_name.text = "the " + who.whose
	_pages.text = "%d of %d" % [page + 1, many()] if many() > 1 else ""
	for i in 8:
		_words[i].text = ""
		_color(i, SoftUi.DIM)
	_words[4].text = "X"
	_color(4, COLORS[3])
	for n in AROUND:
		var k := page * AROUND + n
		if k < _all.size():
			_words[ORDER[n]].text = _all[k].label.left(40)
			_words[ORDER[n]].add_theme_font_size_override("font_size", 20 if _all[k].label.length() < 18 else 10)
			_color(ORDER[n], COLORS[k % 3])
	_ring.material.set_shader_parameter("colors", _paint)


func _color(place: int, three: Array) -> void:
	for i in 3:
		_paint[place * 3 + i] = Color(str(three[i]))


func at(place: int) -> Dictionary:
	var n := ORDER.find(place)
	var k := page * AROUND + n
	return _all[k] if n >= 0 and k < _all.size() else {}


func turn(by: int) -> void:
	if many() > 1:
		page = posmod(page + by, many())
		_fill()


## Takes what the pointer is on.
func take() -> void:
	var what := at(chosen) if chosen >= 0 else {}
	if chosen >= 0 and chosen != 4 and what.is_empty():
		return # an empty place: nothing yet
	if chosen < 0:
		return
	close()
	if not what.is_empty():
		what.then.call()


func point(by: Vector2) -> void:
	_pointer = (_pointer + by).limit_length(120.0)
	if _pointer.length() < 32.0:
		chosen = -1
		return
	chosen = posmod(roundi((_pointer.angle() + PI * 0.5) / (TAU / 8.0)), 8)


func _input(event: InputEvent) -> void:
	if who == null:
		return
	if event is InputEventMouseMotion:
		point(event.relative)
	elif event is InputEventMouseButton:
		if event.pressed:
			match event.button_index:
				MOUSE_BUTTON_LEFT: take()
				MOUSE_BUTTON_RIGHT: close()
				MOUSE_BUTTON_WHEEL_UP: turn(-1)
				MOUSE_BUTTON_WHEEL_DOWN: turn(1)
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_ESCAPE, KEY_X]:
		close()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		if chosen < 0:
			close()
		else:
			take()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if who == null:
		return
	if not is_instance_valid(who) or main.panel.visible or main.player.seated or who.cat.position.distance_to(main.player.position) > 5.0:
		close()
		return
	who.looks_at_you = maxf(who.looks_at_you, 0.5)
	if who.doing == "rest":
		who._timer = maxf(who._timer, 1.0)
	_open = minf(_open + delta * 6.0, 1.0)
	var out := 1.0 - pow(1.0 - _open, 3.0)
	for i in 8:
		var empty := i != 4 and at(i).is_empty()
		_light[i] = lerpf(_light[i], 1.0 if i == chosen and not empty else (0.0 if empty else 0.5), 1.0 - exp(-16.0 * delta))
		_words[i].modulate.a = out
	_middle.scale = Vector2.ONE * lerpf(0.55, 1.0, out)
	_ring.material.set_shader_parameter("light", _light)
	_ring.material.set_shader_parameter("there", out)
