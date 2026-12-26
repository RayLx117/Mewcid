class_name MirrorRoom
extends CanvasLayer
## Where you decide who you are: before a new world opens, and later from the menu whenever you like. You stand there in the same blocks
## as everything else, and every piece of you can be another one, in other colors, bigger or somewhere else, or something from the
## internet that is cut into cubes and put on you.

signal done(look: Dictionary)
signal left

const PLACE := Vector3(3000, 0, 3000) # far from everything
const LEFT := 40.0
const WIDE := 560.0
const TILE := Vector2(98, 112)
const LONG := {"head": 44, "hair": 44, "hat": 44, "back": 48, "tail": 40, "glasses": 44, "shoes": 34, "neck": 28}
const MOST := 5200                # blocks of something from the internet
const CLOSE := ["head", "ears", "eyes", "mouth", "nose", "marks", "glasses", "beard", "hair", "hat"]
const CALLED := {"skin": "skin", "ears": "ears", "form": "shape", "marks": "marks", "print": "print", "neck": "neck", "back": "back", "top": "top", "backwards cap": "cap back"}

static var keeps := "user://my_looks.json"

var look := {}
var slot := "head"
var group := "Body"
var figure: Figure

var _rng := RandomNumberGenerator.new()
var _before: Array = []           # looks you had, for going back
var _keep := {}                   # slots that stay when you roll
var _cam := Camera3D.new()
var _was: Camera3D
var _was_from := Vector3.INF
var _room := Node3D.new()
var _yaw := 0.35
var _near := 1.0
var _at := {"high": 0.9, "far": 4.0}
var _turning := false
var _all_of_you := false        # just rolled: you want to see everything
var _which := 0                   # the first or the second color
var _shots: PieceShot
var _library: ModelLibrary
var _asked := 0
var _late := 0.0                  # until the tiles are drawn in the new colors
var _sets: Array = []             # fields that show a number of the slot

var _ui: Control
var _groups: HBoxContainer
var _slots: HFlowContainer
var _scroll: ScrollContainer
var _tiles: GridContainer
var _tools: VBoxContainer
var _says: Label
var _words: LineEdit

@onready var main: Node3D = get_parent()


## from: how you look now. finish: what the button says that takes it.
func _init(from: Dictionary, finish: String) -> void:
	layer = 7
	_rng.randomize()
	look = Looks.checked(from) if not from.is_empty() else Looks.rolled(_rng)
	set_meta("finish", finish)


func _ready() -> void:
	process_priority = 95 # after the camera that follows them, before the blocks are drawn
	_shots = PieceShot.new(Vector2i(168, 168))
	add_child(_shots)
	add_child(_room)
	_room.position = PLACE
	for row: Array in [[Vector3(1.7, 0.1, 1.7), 0.35, 0.0], [Vector3(1.25, 0.08, 1.25), 0.62, 0.1]]:
		var step := MeshInstance3D.new()
		step.mesh = BoxMesh.new()
		step.mesh.size = row[0]
		step.position.y = row[2] + row[0].y * 0.5
		step.material_override = preload("res://scenes/solid.tres")
		step.layers = 1 | 16
		step.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		step.set_instance_shader_parameter("half_size", row[0] * 0.5)
		step.set_instance_shader_parameter("shade", row[1])
		_room.add_child(step)
	figure = Figure.new()
	figure.position.y = 0.18
	_room.add_child(figure)
	figure.put_on(look)
	add_child(_cam)
	_cam.near = 0.05
	_cam.far = 200.0
	_cam.fov = 34.0
	_was = get_viewport().get_camera_3d()
	_was_from = main.world.watched_from
	if _was:
		_cam.cull_mask = _was.cull_mask
	main.watching._have(_cam)
	_build()
	go_to("Body", "head")
	_look_there(1.0)


## Before it closes: the picture is the world's again.
func give_back() -> void:
	main.world.watched_from = _was_from if main.watching.on else Vector3.INF
	if is_instance_valid(_was) and _was.is_inside_tree() and _cam.current:
		main.watching._have(_was)


# --- What one sees of it ------------------------------------------------------------------------------

func _build() -> void:
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.gui_input.connect(_on_the_figure)
	add_child(_ui)
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.045, 0.09, 0.88)
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = LEFT + WIDE + 24.0
	_ui.add_child(shade)
	var title := SoftUi.label(_ui, 40)
	title.text = "Who are you?"
	title.position = Vector2(LEFT, 18)
	var back := Menu.Item.new("Back", 20)
	back.position = Vector2(LEFT + WIDE - 60, 26)
	back.chosen.connect(leave)
	back.pointed.connect(func() -> void: back.lit = true)
	_ui.add_child(back)
	_groups = HBoxContainer.new()
	_groups.position = Vector2(LEFT - Menu.Item.EDGE, 74)
	_ui.add_child(_groups)
	for name: String in Looks.GROUPS.keys() + ["Saved"]:
		var i := Menu.Item.new(name, 30)
		i.name = name
		i.chosen.connect(func() -> void: go_to(name, Looks.GROUPS[name][0] if Looks.GROUPS.has(name) else ""))
		i.pointed.connect(func() -> void: i.lit = true)
		_groups.add_child(i)
	_slots = HFlowContainer.new()
	_slots.position = Vector2(LEFT - Menu.Item.EDGE, 124)
	_slots.size = Vector2(WIDE + 20, 32)
	_ui.add_child(_slots)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_scroll.offset_left = LEFT
	_scroll.offset_right = LEFT + WIDE + 10.0
	_ui.add_child(_scroll)
	_tiles = GridContainer.new()
	_tiles.columns = 5
	_tiles.add_theme_constant_override("h_separation", 8)
	_tiles.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_tiles)
	_tools = VBoxContainer.new()
	_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tools.offset_left = LEFT
	_tools.offset_right = LEFT + WIDE
	_tools.offset_bottom = -22.0
	_tools.offset_top = -22.0
	_tools.add_theme_constant_override("separation", 8)
	_tools.resized.connect(_make_room)
	_ui.add_child(_tools)
	# On the other side: everything at once, and out of here.
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.position -= Vector2(28, 26)
	row.add_theme_constant_override("separation", 6)
	_ui.add_child(row)
	for one: Array in [["Undo", undo], ["Surprise me", roll], [get_meta("finish"), finish]]:
		var i := Menu.Item.new(one[0], 30 if one[0] != get_meta("finish") else 40)
		i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		i.chosen.connect(one[1])
		i.pointed.connect(func() -> void: i.lit = true)
		i.here = one[0] == get_meta("finish")
		row.add_child(i)
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.position += Vector2(-28, 24)
	_ui.add_child(top)
	_words = LineEdit.new()
	_words.custom_minimum_size = Vector2(470, 40)
	_words.placeholder_text = "or say it: a green robot with a red cape"
	_words.max_length = 160
	_words.text_submitted.connect(func(t: String) -> void:
		_words.release_focus()
		say_it(t))
	top.add_child(_words)
	_says = SoftUi.label(_ui, 20, 0.85)
	_says.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_says.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_says.position += Vector2(-28, 74)
	_says.text = "Drag to turn, wheel to come closer"


func _make_room() -> void:
	if _scroll == null or _tools == null:
		return
	var from := _slots.position.y + _slots.size.y + 10.0
	_scroll.offset_top = from
	_scroll.offset_bottom = -(_tools.size.y + 36.0)


func go_to(to: String, what: String) -> void:
	group = to
	slot = what
	_which = 0
	_all_of_you = false
	for i: Menu.Item in _groups.get_children():
		i.here = i.name == to
		i.lit = false
	for old in _slots.get_children():
		_slots.remove_child(old)
		old.queue_free()
	for name: String in Looks.GROUPS.get(to, []):
		var i := Menu.Item.new(CALLED.get(name, name), 20)
		i.here = name == what
		i.chosen.connect(func() -> void: go_to(to, name))
		i.pointed.connect(func() -> void: i.lit = true)
		_slots.add_child(i)
	_fill_tiles()
	_fill_tools()
	_make_room.call_deferred()


func _fill_tiles() -> void:
	_shots.forget()
	for old in _tiles.get_children():
		_tiles.remove_child(old)
		old.queue_free()
	_scroll.scroll_vertical = 0
	if group == "Saved":
		_fill_saved()
		return
	if slot == "form":
		return
	for kind: String in Looks.KINDS[slot]:
		if kind == "model":
			continue
		_tile(kind, _with(kind), slot, func() -> void: choose(kind), look.parts[slot].kind == kind)
	if Looks.KINDS[slot].has("model"):
		if look.parts[slot].has("model"):
			_tile(look.parts[slot].model.name, _with("model"), slot, func() -> void: choose("model"), look.parts[slot].kind == "model")
			_tiles.move_child(_tiles.get_child(-1), 0)
		var more := _tile("online", {}, slot, func() -> void: search(CALLED.get(slot, slot)), false)
		more.get_meta("empty").text = "+"
		_tiles.move_child(more, 0)


func _with(kind: String) -> Dictionary:
	var other: Dictionary = look.duplicate(true)
	other.parts[slot].kind = kind
	return other


func _tile(name: String, of: Dictionary, what: String, then: Callable, here: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TILE
	b.pressed.connect(then)
	_tiles.add_child(b)
	var empty := SoftUi.label(b, 40, 0.3)
	empty.text = "" if not of.is_empty() else "+"
	empty.position = Vector2(0, 24)
	empty.size = Vector2(TILE.x, 40)
	b.set_meta("empty", empty)
	var shot := TextureRect.new()
	shot.position = Vector2(7, 3)
	shot.size = Vector2(TILE.x - 14, 84)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(shot)
	var l := SoftUi.label(b, 20, 0.85)
	l.text = CALLED.get(name, name)
	l.position = Vector2(2, 85)
	l.size = Vector2(TILE.x - 4, 24)
	l.clip_text = true
	b.set_meta("name", name)
	b.set_meta("shot", shot)
	b.set_meta("label", l)
	_mark(b, here)
	if not of.is_empty():
		_draw_tile(b, of, what)
	return b


func _draw_tile(b: Button, of: Dictionary, what: String) -> void:
	var id := b.get_instance_id()
	_shots.take(of, what, func(t: Texture2D) -> void:
		var it := instance_from_id(id) as Button
		if it and t:
			(it.get_meta("shot") as TextureRect).texture = t)


func _mark(b: Button, here: bool) -> void:
	(b.get_meta("label") as Label).add_theme_color_override("font_color", Desktop.GOLD if here else SoftUi.INK)
	b.modulate = Color(1, 1, 1, 1.0 if here else 0.82)


func _mark_all() -> void:
	if group == "Saved" or slot == "form":
		return
	var p: Dictionary = look.parts[slot]
	var now: String = p.model.name if p.kind == "model" else p.kind
	for b: Button in _tiles.get_children():
		_mark(b, b.get_meta("name") == now)


# --- Colors and numbers ----------------------------------------------------------------------------------

func _fill_tools() -> void:
	for old in _tools.get_children():
		_tools.remove_child(old)
		old.queue_free()
	_sets.clear()
	if group == "Saved":
		_line_of(_tools, [["save how you look now", save_it]])
		return
	if slot == "form":
		for row: Array in [["tall", "how tall"], ["wide", "how wide"], ["head", "head"], ["limbs", "arms and legs"]]:
			var f: Array = Looks.FORM[row[0]]
			_number(row[1], f[0], f[2], func() -> float: return look.form[row[0]], func(v: float) -> void: look.form[row[0]] = v)
		_line_of(_tools, [["surprise me with this", func() -> void: roll_one("form")]])
		return
	var p: Dictionary = look.parts[slot]
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override("separation", 6)
	_tools.add_child(ways)
	for i in 2:
		var b := Menu.Item.new(Looks.COLORS[slot][i], 20)
		b.here = _which == i
		b.chosen.connect(func() -> void:
			_which = i
			_fill_tools())
		b.pointed.connect(func() -> void: b.lit = true)
		ways.add_child(b)
		var spot := ColorRect.new()
		spot.color = Color(p.colors[i])
		spot.custom_minimum_size = Vector2(26, 16)
		spot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ways.add_child(spot)
		spot.set_meta("which", i)
		_sets.append(func() -> void: spot.color = Color(look.parts[slot].colors[i]))
	if p.kind == "model":
		var own := Menu.Item.new("its own colors", 20)
		own.here = p.get("own") != false
		own.chosen.connect(func() -> void:
			_remember()
			look.parts[slot].own = look.parts[slot].get("own") == false
			own.here = look.parts[slot].own
			_changed())
		own.pointed.connect(func() -> void: own.lit = true)
		ways.add_child(own)
	var paints := GridContainer.new()
	paints.columns = 14
	paints.add_theme_constant_override("h_separation", 4)
	paints.add_theme_constant_override("v_separation", 4)
	_tools.add_child(paints)
	for hex: String in Looks.PAINTS:
		var c := ColorRect.new()
		c.color = Color(hex)
		c.custom_minimum_size = Vector2(35, 22)
		c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		c.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				_remember()
				paint(Color(hex)))
		paints.add_child(c)
	_number("any color", 0.0, 1.0, func() -> float: return Color(look.parts[slot].colors[_which]).ok_hsl_h, func(v: float) -> void:
		var c := Color(look.parts[slot].colors[_which])
		paint(Color.from_ok_hsl(minf(v, 0.999), maxf(c.ok_hsl_s, 0.35), clampf(c.ok_hsl_l, 0.2, 0.9)), false), true)
	_number("strong, light", 0.0, 1.0, func() -> float: return Color(look.parts[slot].colors[_which]).ok_hsl_s, func(v: float) -> void:
		var c := Color(look.parts[slot].colors[_which])
		paint(Color.from_ok_hsl(c.ok_hsl_h, v, clampf(c.ok_hsl_l, 0.04, 0.97)), false), false, [0.0, 1.0, func() -> float: return Color(look.parts[slot].colors[_which]).ok_hsl_l, func(v: float) -> void:
			var c := Color(look.parts[slot].colors[_which])
			paint(Color.from_ok_hsl(c.ok_hsl_h, c.ok_hsl_s, clampf(v, 0.04, 0.97)), false)])
	var fx := []
	for i in Looks.FX.size():
		fx.append([Looks.FX[i], func() -> void:
			_remember()
			look.parts[slot].fx = float(i)
			_fill_tools()
			_changed(), p.fx == i])
	_line_of(_tools, fx)
	if not slot in ["skin", "top", "print", "legs", "hands"]:
		_number("size, height", 0.5, 2.2, func() -> float: return look.parts[slot].size, func(v: float) -> void: look.parts[slot].size = v, false,
			[-0.3, 0.4, func() -> float: return look.parts[slot].up, func(v: float) -> void: look.parts[slot].up = v])
		_number("out, turned", -0.3, 0.3, func() -> float: return look.parts[slot].out, func(v: float) -> void: look.parts[slot].out = v, false,
			[-1.0, 1.0, func() -> float: return look.parts[slot].turn, func(v: float) -> void: look.parts[slot].turn = v])
	_line_of(_tools, [["surprise me with this", func() -> void: roll_one(slot)], ["keep this one", func() -> void:
		_keep[slot] = not _keep.get(slot, false)
		_fill_tools(), _keep.get(slot, false)]])


func _line_of(to: Node, all: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	to.add_child(row)
	for one: Array in all:
		var i := Menu.Item.new(one[0], 20)
		i.here = one.size() > 2 and one[2]
		i.chosen.connect(one[1])
		i.pointed.connect(func() -> void: i.lit = true)
		row.add_child(i)


## One or two of them in a line. hues: behind it are all colors there are.
func _number(text: String, from: float, to: float, now: Callable, then: Callable, hues := false, second: Array = []) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_tools.add_child(row)
	var l := SoftUi.label(row, 20, 0.7)
	l.text = text
	l.custom_minimum_size.x = 150
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for one: Array in [[from, to, now, then]] + ([second] if not second.is_empty() else []):
		var s := HSlider.new()
		s.custom_minimum_size = Vector2(380 if second.is_empty() else 183, 0)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.focus_mode = Control.FOCUS_NONE
		s.scrollable = false
		s.min_value = one[0]
		s.max_value = one[1]
		s.step = 0.001
		s.value = one[2].call()
		if hues:
			var line := StyleBoxTexture.new()
			var g := GradientTexture2D.new()
			g.gradient = Gradient.new()
			g.gradient.offsets = range(9).map(func(i: int) -> float: return i / 8.0)
			g.gradient.colors = range(9).map(func(i: int) -> Color: return Color.from_ok_hsl(minf(i / 8.0, 0.999), 0.8, 0.65))
			g.height = 8
			line.texture = g
			line.content_margin_top = 5
			line.content_margin_bottom = 5
			s.add_theme_stylebox_override("slider", line)
			s.add_theme_stylebox_override("grabber_area", StyleBoxEmpty.new())
			s.add_theme_stylebox_override("grabber_area_highlight", StyleBoxEmpty.new())
		row.add_child(s)
		s.drag_started.connect(_remember)
		s.value_changed.connect(func(v: float) -> void:
			one[3].call(v)
			_changed())
		_sets.append(func() -> void: s.set_value_no_signal(one[2].call()))


## A color for the piece you're at. Whatever has the color of your skin keeps having it.
func paint(c: Color, tell := true) -> void:
	var hex := c.to_html(false)
	var old: String = look.parts[slot].colors[_which]
	look.parts[slot].colors[_which] = hex
	if slot == "skin" and _which == 0:
		for other: String in Looks.AS_SKIN:
			if look.parts[other].colors[0] == old:
				look.parts[other].colors[0] = hex
	if tell:
		_changed()


# --- What you do --------------------------------------------------------------------------------------------

func _remember() -> void:
	if _before.is_empty() or var_to_str(_before[-1]) != var_to_str(look):
		_before.append(look.duplicate(true))
		if _before.size() > 60:
			_before.pop_front()


## Something about you is different: on you at once, on the tiles a moment later.
func _changed() -> void:
	figure.put_on(look)
	for s: Callable in _sets:
		s.call()
	_mark_all()
	_late = 0.35


func choose(kind: String) -> void:
	_all_of_you = false
	_remember()
	look.parts[slot].kind = kind
	if slot == "head" and kind == "model": # it brings its own face
		for other: String in ["eyes", "mouth", "nose", "marks", "beard"]:
			look.parts[other].kind = "none"
	elif slot == "head" and look.parts.eyes.kind == "none":
		look.parts.eyes.kind = "round"
	_changed()
	_fill_tools()
	if slot in ["back", "tail"]:
		_yaw = lerp_angle(_yaw, PI - 0.7, 1.0)


func undo() -> void:
	if _before.is_empty():
		return
	look = _before.pop_back()
	_changed()
	_fill_tools()
	_fill_tiles()


func roll() -> void:
	_remember()
	look = Looks.rolled(_rng, look, _keep.keys().filter(func(s: String) -> bool: return _keep[s]))
	_changed()
	_fill_tools()
	_fill_tiles()
	_all_of_you = true
	figure.act(["wave", "cheer", "hop"][_rng.randi() % 3])
	_tell(_in_words())


func roll_one(what: String) -> void:
	_remember()
	var other := Looks.rolled(_rng)
	if what == "form":
		for key: String in Looks.FORM:
			look.form[key] = _rng.randf_range(lerpf(1.0, Looks.FORM[key][0], 0.8), lerpf(1.0, Looks.FORM[key][2], 0.8))
	else:
		var p: Dictionary = other.parts[what]
		var kinds: Array = Looks.KINDS[what].filter(func(k: String) -> bool: return not k in ["model", "none", look.parts[what].kind])
		p.kind = kinds[_rng.randi() % kinds.size()]
		if what in Looks.AS_SKIN:
			p.colors[0] = look.parts[what].colors[0]
		look.parts[what] = p
	_changed()
	_fill_tools()


## In your own words. What nobody here can make, it looks for.
func say_it(text: String) -> void:
	text = text.strip_edges()
	if text == "":
		return
	var got := Looks.read(text, look, _rng)
	var want := _missing(text)
	if not got.hits.is_empty():
		_remember()
		look = got.look
		_changed()
		_fill_tools()
		_fill_tiles()
		_all_of_you = true
		figure.act("hop")
		_tell(_in_words())
	if not want.is_empty():
		if slot != want[1]:
			for name: String in Looks.GROUPS:
				if Looks.GROUPS[name].has(want[1]):
					go_to(name, want[1])
		search(want[0])
	elif got.hits.is_empty():
		_tell("I don't know how to look like that. Try \"a dinosaur head\" or \"a red cape\".")


## "A dinosaur head": ["dinosaur head", "head"], if no piece here is like that.
func _missing(text: String) -> Array:
	var low := RegEx.create_from_string("[^a-z -]").sub(text.to_lower(), " ", true)
	for m in RegEx.create_from_string("\\b([a-z-]+(?: [a-z-]+)?) (head|hat|helmet|mask|hair|wig|shoes|boots|tail|wings|backpack|glasses|necklace)\\b").search_all(low):
		var words := Array(m.get_string(1).split(" ")).filter(func(w: String) -> bool: return not w in ["a", "an", "the", "with", "and", "my", "of", "have", "has", "big", "small", "huge", "tiny", "long", "short", "in", "wearing", "want", "i", "me", "give", "make", "no"] and not Reader.COLORS.has(w))
		var what: String = {"helmet": "hat", "mask": "head", "wig": "hair", "boots": "shoes", "wings": "back", "backpack": "back", "necklace": "neck"}.get(m.get_string(2), m.get_string(2))
		if words.is_empty() or Looks.KINDS[what].any(func(k: String) -> bool: return words.any(func(w: String) -> bool: return k.contains(w))) or Looks.WHOLE.has(words[-1]):
			continue
		return [" ".join(PackedStringArray(words)) + (" " + m.get_string(2)), what]
	return []


func _in_words() -> String:
	var all := Looks.told(look)
	return ", ".join(PackedStringArray(all.slice(0, 4))) if not all.is_empty() else ""


func _tell(text: String) -> void:
	_says.text = Gate.cut(text, 64)


func finish() -> void:
	Looks.remember(look)
	done.emit(look)


func leave() -> void:
	left.emit()


# --- Looks you keep --------------------------------------------------------------------------------------------

static func saved() -> Array:
	if not FileAccess.file_exists(keeps):
		return []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(keeps))
	return d.map(func(one: Variant) -> Dictionary: return Looks.checked(one)) if d is Array else []


static func _keep_all(all: Array) -> void:
	var file := FileAccess.open(keeps, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(all))


func save_it() -> void:
	var all := saved()
	all.push_front(look.duplicate(true))
	_keep_all(all.slice(0, 30))
	_fill_tiles()
	_tell("Saved")


func _fill_saved() -> void:
	var all := saved()
	for i in all.size():
		var one: Dictionary = all[i]
		var name: String = (Looks.told(one) + ["plain"])[0]
		var b := _tile(name, one, "", func() -> void:
			_remember()
			look = one.duplicate(true)
			_changed(), false)
		var gone := Button.new()
		gone.text = "x"
		gone.flat = true
		gone.focus_mode = Control.FOCUS_NONE
		gone.position = Vector2(TILE.x - 26, 0)
		gone.size = Vector2(26, 26)
		gone.pressed.connect(func() -> void:
			var now := saved()
			now.remove_at(i)
			_keep_all(now)
			_fill_tiles())
		b.add_child(gone)


# --- From the internet ----------------------------------------------------------------------------------------

## Everything the sites that share models have of a word. What you take is cut and put on you.
func search(word: String) -> void:
	if not main.world.web.on:
		_tell("There is no internet here right now.")
		return
	_close_search()
	var bed := ColorRect.new()
	bed.color = Color(0.03, 0.04, 0.09, 0.96)
	bed.set_anchors_preset(Control.PRESET_FULL_RECT)
	bed.name = "Search"
	_ui.add_child(bed)
	var room := get_viewport().get_visible_rect().size
	var ask := LineEdit.new()
	ask.position = Vector2(56, 26)
	ask.size = Vector2(420, 40)
	ask.text = word
	ask.placeholder_text = "what should it be?"
	ask.max_length = 60
	bed.add_child(ask)
	var tip := SoftUi.label(bed, 20, 0.6)
	tip.text = "for your %s. Pick one, and it's cut into cubes" % CALLED.get(slot, slot)
	tip.position = Vector2(496, 34)
	_library = ModelLibrary.new(null, main.world, room - Vector2(112, 110))
	for tab: String in _library._tabs:
		_library._tabs[tab].visible = false
	_library.position = Vector2(40, 80)
	bed.add_child(_library)
	_library.taken.connect(take)
	_library.left.connect(_close_search)
	ask.text_submitted.connect(func(t: String) -> void:
		ask.release_focus()
		if t.strip_edges() != "":
			_library.look_for(t.strip_edges(), [], false))
	_library.look_for(word, [], false)
	ask.grab_focus()
	ask.select_all()


func _close_search() -> void:
	var old := _ui.get_node_or_null("Search")
	if old:
		_ui.remove_child(old)
		old.queue_free()
	_library = null


func take(pick: Dictionary) -> void:
	if not pick.has("file"):
		return # a door to a site: that one opens at the computer
	_close_search()
	_tell("Fetching \"%s\"..." % Gate.cut(pick.name, 40))
	_asked += 1
	var mine := _asked
	var to := slot
	main.world.services.fetch_picked(pick.file, func(bytes: PackedByteArray) -> void:
		if is_instance_valid(self) and mine == _asked:
			if bytes.is_empty():
				_tell("They didn't give me that one. Take another.")
			else:
				put_model_on(bytes, pick, to))


## Cut on another processor, then it's on you.
func put_model_on(bytes: PackedByteArray, pick: Dictionary, to: String) -> void:
	_tell("Cutting it...")
	var me := get_instance_id()
	FineSkin._todo.push_front(func(made: Array) -> void:
		var it := instance_from_id(me) as MirrorRoom
		if it:
			it._is_cut(made, pick, to))
	FineSkin._todo.push_front(func() -> Array: return [ShapeReader.fine(bytes, Looks.PAINTS.slice(10, 16), LONG.get(to, 40), MOST)])
	FineSkin._next()


func _is_cut(made: Array, pick: Dictionary, to: String) -> void:
	var got: Dictionary = made[0]
	if got.is_empty():
		_tell("There's no shape in that one. Take another.")
		return
	var six: Array = got.colors.map(func(c: Variant) -> String: return Color(c).to_html(false))
	while six.size() < 6:
		six.append(six[-1])
	_remember()
	look.parts[to].model = {"cubes": got.cubes, "colors": six.slice(0, 6), "name": Gate.cut(str(pick.get("name", "from the internet")), 24), "credit": Gate.cut(str(pick.get("credit", "")), 80)}
	look.parts[to].own = true
	for key: String in Looks.FIT:
		look.parts[to][key] = Looks.FIT[key][1]
	if to == slot:
		choose("model")
		_before.pop_back() # it was one thing, not two
		_fill_tiles()
	else:
		look.parts[to].kind = "model"
		_changed()
	var credit := str(pick.get("credit", ""))
	_tell("\"%s\"%s" % [Gate.cut(str(pick.get("name", "")), 34), " by " + Gate.cut(credit, 30) if credit != "" else ""])


# --- Looking at yourself ---------------------------------------------------------------------------------------

func _on_the_figure(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_turning = e.pressed
			if e.pressed and _words.has_focus():
				_words.release_focus()
		elif e.pressed and e.position.x > LEFT + WIDE and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_near = maxf(_near * 0.9, 0.35)
		elif e.pressed and e.position.x > LEFT + WIDE and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_near = minf(_near / 0.9, 2.2)
	elif e is InputEventMouseMotion and _turning:
		_yaw = wrapf(_yaw + e.relative.x * 0.011, -PI, PI)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if _ui.has_node("Search"):
			_close_search()
		else:
			leave()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and not get_viewport().gui_get_focus_owner() is LineEdit and event.physical_keycode != KEY_F11:
		get_viewport().set_input_as_handled() # nobody else hears the keys


func _process(delta: float) -> void:
	figure.rotation.y = lerp_angle(figure.rotation.y, PI + _yaw, 1.0 - exp(-10.0 * delta))
	figure.pose(delta, 1.5)
	RenderingServer.global_shader_parameter_set("look_through", Vector4.ZERO)
	_look_there(1.0 - exp(-6.0 * delta))
	main.world.watched_from = _cam.global_position
	if _late > 0.0:
		_late -= delta
		if _late <= 0.0 and group != "Saved" and slot != "form":
			_shots.forget()
			for b: Button in _tiles.get_children():
				if not b.has_meta("name") or b.get_meta("name") == "online":
					continue
				var kind: String = b.get_meta("name")
				_draw_tile(b, _with(kind if Looks.KINDS[slot].has(kind) else "model"), slot)


## The piece you're at is in the middle of what's free beside the list.
func _look_there(near: float) -> void:
	var m := figure.m
	var high: float = m.tall * 0.57
	var far: float = maxf(m.tall, 1.3) * 2.6
	if _all_of_you:
		pass
	elif slot in CLOSE and group != "Saved":
		high = m.neck + m.head.y * (1.05 if slot != "hat" else 1.5)
		far = 2.45 * maxf(look.form.head, 0.9)
	elif slot in ["top", "print", "neck"]:
		high = m.waist + m.torso * 0.6
		far = 2.7
	elif slot in ["legs", "tail"]:
		high = m.hip * 0.75
		far = 2.9
	elif slot == "shoes":
		high = 0.2
		far = 1.7
	elif slot == "hands":
		high = m.hip
		far = 2.3
	_at.high = lerpf(_at.high, high + figure.position.y, near)
	_at.far = lerpf(_at.far, far * _near, near)
	var room := get_viewport().get_visible_rect().size
	var free := (LEFT + WIDE + 24.0 + room.x) * 0.5 / room.x - 0.5 # where the middle of it is, from the middle of the window
	var aside := free * 2.0 * tan(deg_to_rad(_cam.fov) * 0.5) * room.x / room.y * float(_at.far)
	_cam.global_position = PLACE + Vector3(-aside, _at.high + 0.05 * _at.far, _at.far)
	_cam.global_basis = Basis.from_euler(Vector3(-atan2(0.05, 1.0), 0, 0))
