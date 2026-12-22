extends CanvasLayer
## The menu. First what you need, and the sliders for the look one page further.

const SLIDERS := [
	["block_size", "Block size", 0.02, 0.12],
	["block_soft", "Block softness", 0.0, 1.0],
	["shift_speed", "Shift speed", 0.0, 4.0],
	["move_boost", "Faster when cat walks", 0.0, 3.0],
	["color_drift", "Color change", 0.0, 1.5],
	["patch_wander", "Patch movement", 0.0, 0.2],
	["brightness", "Brightness", 0.4, 1.6],
	["dull_color", "Dull things: color", 0.0, 1.0],
	["dull_light", "Dull things: brightness", 0.1, 1.0],
	["quiet_squares", "Furniture squares", 0.0, 3.0],
	["floor_light", "Floor brightness", 0.0, 1.5],
	["rim", "Edge light", 0.0, 1.0],
	["glow", "Glow", 0.0, 2.0],
	["reflection", "Floor reflection", 0.0, 1.0],
	["glitch", "Glitch lines", 0.0, 1.5],
	["fringe", "Color fringe", 0.0, 2.0],
]
const KEYS := [
	["W A S D", "walk"], ["Shift", "run"], ["Space", "jump"], ["Left button, held", "your hand, on an animal close by"],
	["E", "read, or use the computer"], ["T", "touch a thing"], ["B", "build with blocks"], ["C", "draw"], ["X", "take away something you made"],
	["F3", "what they feel"], ["F", "the plain models"], ["F11", "full screen"], ["Drop a file on the window", "a present"],
]
const INK := Color("e9f1ff")
const WIDE := 400.0

var _sliders := {}
var _pages := {}
var _wakes: Array[Callable] = []  # brings what is shown up to date

@onready var main: Node3D = get_parent()


func _ready() -> void:
	var shade := TextureRect.new() # dark where the words are, clear where the world is
	var fall := GradientTexture2D.new()
	fall.gradient = Gradient.new()
	fall.gradient.set_color(0, Color(0.035, 0.045, 0.09, 0.94))
	fall.gradient.set_color(1, Color(0.035, 0.045, 0.09, 0.0))
	fall.gradient.add_point(0.55, Color(0.035, 0.045, 0.09, 0.82))
	fall.width = 64
	fall.height = 1
	shade.texture = fall
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_bottom = 1.0
	shade.offset_right = WIDE * 1.75
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var column := VBoxContainer.new()
	column.anchor_bottom = 1.0
	column.offset_left = 44
	column.offset_right = 44 + WIDE
	column.offset_top = 36
	column.offset_bottom = -28
	column.add_theme_constant_override("separation", 22)
	add_child(column)
	column.add_child(Name.new())
	for page: String in ["first", "keys", "look"]:
		var room := ScrollContainer.new()
		room.size_flags_vertical = Control.SIZE_EXPAND_FILL
		room.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 9)
		room.add_child(box)
		column.add_child(room)
		_pages[page] = room
	_first_page(_pages.first.get_child(0))
	_keys_page(_pages.keys.get_child(0))
	_look_page(_pages.look.get_child(0))
	turn_to("first")
	visibility_changed.connect(func() -> void:
		if visible:
			turn_to("first")
			_bring_up_to_date()
		elif is_instance_valid(main.world) and main.is_node_ready():
			main.keep_settings())


func turn_to(page: String) -> void:
	for name: String in _pages:
		_pages[name].visible = name == page


func _bring_up_to_date() -> void:
	for wake in _wakes:
		wake.call()


# --- The first page --------------------------------------------------------------------------

func _first_page(box: VBoxContainer) -> void:
	_link(box, "Go on", func() -> void: main.show_menu(false))
	_gap(box)
	_slider(box, "Sound", 0.0, 1.0, func() -> float: return main.world.sounds.volume, func(v: float) -> void:
		main.world.sounds.volume = v
		main.world.sounds.cube(main.player.position))
	_slider(box, "Music", 0.0, 1.0, func() -> float: return main.world.sounds.music, func(v: float) -> void: main.world.sounds.music = v)
	_slider(box, "Mouse", 0.2, 3.0, func() -> float: return main.settings.mouse, func(v: float) -> void: _put("mouse", v))
	_slider(box, "Their pace", 0.25, 12.0, func() -> float: return main.settings.pace, func(v: float) -> void: _put("pace", v))
	_gap(box)
	_tick(box, "Full screen", func() -> bool: return main.is_full(), func(on: bool) -> void: main.set_full(on))
	_tick(box, "Lighter picture, for a slower computer", func() -> bool: return main.settings.light > 0.5, func(on: bool) -> void: _put("light", float(on)))
	var web := _tick(box, "Internet", func() -> bool: return main.world.web.on, func(on: bool) -> void: main.world.web.on = on)
	var brain := _tick(box, "Thinking model", func() -> bool: return main.world.brain.on, func(on: bool) -> void:
		main.world.brain.on = on
		if on:
			main.world.brain.wake()
		else:
			main.world.brain.sleep())
	var how := _label(box, "", 13, 0.55)
	var post := HBoxContainer.new()
	box.add_child(post)
	var where := Button.new()
	_tick(post, "Mailbox for your own programs", func() -> bool: return main.world.mailbox.on, func(on: bool) -> void:
		main.world.mailbox.on = on
		where.visible = main.world.mailbox.is_open())
	where.text = "Copy address"
	where.focus_mode = Control.FOCUS_NONE
	where.pressed.connect(func() -> void: DisplayServer.clipboard_set(main.world.mailbox.address()))
	post.add_child(where)
	_wakes.append(func() -> void:
		web.text = "Internet" if Web.exists() else "Internet (this copy has no browser in it)"
		how.text = "      The small AI on this computer: " + main.world.brain.how_it_is()
		how.visible = brain.button_pressed
		where.visible = main.world.mailbox.is_open())
	_gap(box)
	_link(box, "Keys", func() -> void: turn_to("keys"))
	_link(box, "The look", func() -> void: turn_to("look"))
	var fresh := _link(box, "Start a new world", Callable())
	fresh.pressed.connect(func() -> void:
		if fresh.text.begins_with("Sure"):
			main.world.start_over()
			return
		fresh.text = "Sure? The old one is kept as a file"
		await get_tree().create_timer(4.0).timeout
		fresh.text = "Start a new world")
	_link(box, "Save and leave", func() -> void: main.leave())


func _put(key: String, v: float) -> void:
	main.settings[key] = v
	main.apply_settings()


# --- The other pages ---------------------------------------------------------------------------

func _keys_page(box: VBoxContainer) -> void:
	_link(box, "Back", func() -> void: turn_to("first"))
	_gap(box)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 9)
	box.add_child(grid)
	for row: Array in KEYS:
		_label(grid, row[0], 15, 1.0)
		_label(grid, row[1], 15, 0.65)


func _look_page(box: VBoxContainer) -> void:
	_link(box, "Back", func() -> void: turn_to("first"))
	_gap(box)
	for def: Array in SLIDERS:
		var key: String = def[0]
		_sliders[key] = _slider(box, def[1], def[2], def[3], func() -> float: return main.settings[key], func(v: float) -> void: _put(key, v), true)
	var row := HBoxContainer.new()
	box.add_child(row)
	var copy := _link(row, "Copy settings", Callable())
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(JSON.stringify(main.settings, "  "))
		copy.text = "Copied!"
		await get_tree().create_timer(1.2).timeout
		copy.text = "Copy settings")
	_link(row, "      Reset", func() -> void:
		for key: String in _sliders:
			_sliders[key].value = main.DEFAULTS[key])


# --- Parts ------------------------------------------------------------------------------------

func _gap(parent: Node) -> void:
	var g := Control.new()
	g.custom_minimum_size.y = 6
	parent.add_child(g)


func _label(parent: Node, text: String, size := 15, strong := 0.85) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(INK, strong))
	parent.add_child(l)
	return l


func _link(parent: Node, text: String, then: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", Color(INK, 0.88))
	b.add_theme_color_override("font_hover_color", Color("7fe0d0"))
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if then.is_valid():
		b.pressed.connect(then)
	parent.add_child(b)
	return b


func _slider(parent: Node, text: String, from: float, to: float, now: Callable, then: Callable, exact := false) -> HSlider:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var l := _label(row, text)
	l.custom_minimum_size.x = 185 if exact else 110
	var s := HSlider.new()
	s.custom_minimum_size = Vector2(150, 0)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE # keep arrow keys for walking
	s.scrollable = false              # the wheel moves the page
	s.min_value = from
	s.max_value = to
	s.step = 0.001
	row.add_child(s)
	var number := _label(row, "", 13, 0.55 if exact else 0.0)
	s.value_changed.connect(func(v: float) -> void:
		number.text = "  %.3f" % v
		then.call(v))
	_wakes.append(func() -> void:
		s.set_value_no_signal(now.call())
		number.text = "  %.3f" % s.value)
	return s


static var _box_picture: ImageTexture

static func _empty_box() -> Texture2D:
	if _box_picture == null:
		var i := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
		i.fill_rect(Rect2i(1, 1, 14, 14), Color(1, 1, 1, 0.55))
		i.fill_rect(Rect2i(2, 2, 12, 12), Color(1, 1, 1, 0.06))
		_box_picture = ImageTexture.create_from_image(i)
	return _box_picture


func _tick(parent: Node, text: String, now: Callable, then: Callable) -> CheckBox:
	var t := CheckBox.new()
	t.text = text
	t.focus_mode = Control.FOCUS_NONE
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", Color(INK, 0.85))
	t.add_theme_color_override("checkbox_unchecked_color", Color(INK, 0.9))
	t.add_theme_icon_override("unchecked", _empty_box())
	t.toggled.connect(func(on: bool) -> void:
		then.call(on)
		_bring_up_to_date())
	_wakes.append(func() -> void: t.set_pressed_no_signal(now.call()))
	parent.add_child(t)
	return t


## The name of it, in the same letters the cat uses, slowly changing color.
class Name extends Control:
	const DOT := 5.0
	var _time := 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 8 * DOT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_time += delta
			if fposmod(_time, 0.1) < delta:
				queue_redraw()

	func _draw() -> void:
		var x := 0
		for letter in "MEWCID":
			var rows: Array = Words.FONT[letter]
			var wide := 0
			for y in rows.size():
				for bit in 5:
					if int(rows[y]) & (16 >> bit):
						wide = maxi(wide, bit + 1)
						var hue := fposmod((x + bit) * 0.021 + (y / 3) * 0.05 + _time * 0.012, 1.0)
						draw_rect(Rect2((x + bit) * DOT, y * DOT, DOT, DOT), Color.from_ok_hsl(hue, 0.72, 0.72))
			x += wide + 1
