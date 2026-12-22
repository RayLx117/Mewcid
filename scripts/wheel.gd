class_name Wheel
extends CanvasLayer
## E in front of one of them, and there is what you two could do: a ring with seven places and the way out at the
## bottom. Empty ones wait for whatever this world learns next; when there is more than fits, the mouse wheel turns to
## the next page. New abilities put themselves in here with "with": "animal", see abilities.gd.

const AROUND := 7
const SHADER := preload("res://shaders/wheel_ui.gdshader")
const DOTS := 78                # blocks across
const INNER := 0.20             # of all of it
const OUTER := 0.465
const ORDER := [0, 1, 7, 2, 6, 3, 5] # the top first; 4 is the bottom
const COLORS := [["7a5aac", "b27ec4", "4d468c"], ["3f70b4", "62b2ca", "35508e"], ["5f9160", "98ba6c", "3f6e66"], ["c4523f", "e08a58", "8e3c4c"]]

var who: CatMind
var page := 0
var chosen := -1                # a place around, 4 is out, -1 is nothing yet

var _all: Array[Dictionary] = []
var _ring := ColorRect.new()
var _light := PackedFloat32Array()
var _paint := PackedColorArray()
var _words: Array[SoftUi.Written] = []
var _name := SoftUi.Written.new()
var _pages: Label
var _middle := Control.new()
var _pointer := Vector2.ZERO
var _open := 0.0
var _across := 624.0            # pixels, by how big your window is
var _room := Vector2.ZERO       # and how big it was then

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 2
	visible = false
	_middle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_middle)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.material = ShaderMaterial.new()
	_ring.material.shader = SHADER
	_middle.add_child(_ring)
	_light.resize(8)
	_paint.resize(24)
	for i in 8:
		var l := SoftUi.Written.new()
		_middle.add_child(l)
		_words.append(l)
	_middle.add_child(_name)
	_pages = SoftUi.label(_middle, 20, 0.9)
	_pages.position = Vector2(-120, 38)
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
	_measure()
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
	_name.write("the " + who.whose, maxi(2, int(_across / 150.0)), func(half: Vector2) -> bool: return half.length() < INNER * _across - 14.0)
	_pages.text = "%d of %d" % [page + 1, many()] if many() > 1 else ""
	for i in 8:
		_write(i, "")
		_color(i, SoftUi.DIM)
	_write(4, "X")
	_color(4, COLORS[3])
	for n in AROUND:
		var k := page * AROUND + n
		if k < _all.size():
			_write(ORDER[n], _all[k].label.left(40))
			_color(ORDER[n], COLORS[k % 3])
	_ring.material.set_shader_parameter("colors", _paint)


## Tries the biggest letters first, and a little further out or in.
func _write(place: int, text: String) -> void:
	var way := Vector2.UP.rotated(place * TAU / 8.0)
	var from := INNER * _across
	var to := OUTER * _across
	var l := _words[place]
	var found := [way * lerpf(from, to, 0.52)]
	l.write(text, maxi(2, int(_across / 112.0)), func(half: Vector2) -> bool:
		for t: float in [0.52, 0.58, 0.64, 0.46, 0.7]:
			if fits(way * lerpf(from, to, t), half, place, from, to):
				found[0] = way * lerpf(from, to, t)
				return true
		return false)
	l.position = found[0].round()


## All four corners inside of that place, and not too close to its edge.
static func fits(at: Vector2, half: Vector2, place: int, from: float, to: float) -> bool:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := at + half * corner
		var off := absf(wrapf(p.angle() + PI * 0.5 - place * TAU / 8.0, -PI, PI))
		if p.length() > to - 10.0 or off > TAU / 16.0 or p.length() * sin(TAU / 16.0 - off) < 8.0:
			return false
	return (at.length() - absf(half.dot((at / at.length()).abs()))) > from + 6.0


func _measure() -> void:
	_room = get_viewport().get_visible_rect().size
	var dot := clampf(roundf(minf(_room.y * 0.74, _room.x * 0.9) / DOTS), 3.0, 24.0)
	_across = dot * DOTS
	_ring.size = Vector2.ONE * _across
	_ring.position = Vector2.ONE * _across * -0.5
	for of: Array in [["across", _across], ["block", dot], ["inner", INNER * _across], ["outer", OUTER * _across]]:
		_ring.material.set_shader_parameter(of[0], of[1])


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
	elif not event is InputEventKey or event.physical_keycode in [KEY_F11, KEY_F3]:
		return # and every other key has to wait. You can still walk
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and who:
		close()


func _process(delta: float) -> void:
	if who == null:
		return
	if _room != get_viewport().get_visible_rect().size:
		_measure()
		_fill()
	if not is_instance_valid(who) or main.panel.visible or main.player.seated or main.hands.is_busy() or main.chat.is_open() or who.cat.position.distance_to(main.player.position) > 5.0:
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
