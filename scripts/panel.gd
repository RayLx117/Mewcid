extends CanvasLayer
## Slider panel for tuning the look live.

const SLIDERS := [
	["pace", "Cat's pace", 0.25, 12.0],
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

var _sliders := {}

@onready var main: Node3D = get_parent()


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.self_modulate = Color(1, 1, 1, 0.85)
	add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	margin.add_child(box)
	_label(box, "WASD  walk      Shift  run      Space  jump      Mouse  look\nE  read, or use the computer      F  filter on/off\nB  build      C  draw      T  touch\nDrop a picture, sound or 3D model on the window: a present\nClick the world, or press H or Esc, to go back")

	var grid := GridContainer.new()
	grid.columns = 3
	box.add_child(grid)
	for def: Array in SLIDERS:
		var key: String = def[0]
		_label(grid, def[1])
		var s := HSlider.new()
		s.custom_minimum_size = Vector2(130, 0)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.focus_mode = Control.FOCUS_NONE # keep arrow keys for walking
		s.min_value = def[2]
		s.max_value = def[3]
		s.step = 0.001
		s.value = main.settings[key]
		grid.add_child(s)
		var number := _label(grid, "%.3f" % s.value)
		s.value_changed.connect(func(v: float) -> void:
			main.settings[key] = v
			number.text = "%.3f" % v
			main.apply_settings())
		_sliders[key] = s

	_label(grid, "Sound")
	var loud := HSlider.new()
	loud.custom_minimum_size = Vector2(130, 0)
	loud.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	loud.focus_mode = Control.FOCUS_NONE
	loud.max_value = 1.0
	loud.step = 0.01
	loud.value = 0.7
	grid.add_child(loud)
	_label(grid, "")
	loud.value_changed.connect(func(v: float) -> void:
		main.world.sounds.volume = v
		main.world.sounds.cube(main.player.position))

	# The web, and the small model that thinks. It runs on this computer and sends nothing anywhere.
	var web := _tick(box, "Internet")
	web.toggled.connect(func(on: bool) -> void: main.world.web.on = on)
	var post := HBoxContainer.new()
	box.add_child(post)
	var mail := _tick(post, "Mailbox for your own programs")
	var where := _button(post, "Copy address")
	where.visible = false
	mail.toggled.connect(func(on: bool) -> void:
		main.world.mailbox.on = on
		where.visible = main.world.mailbox.is_open())
	where.pressed.connect(func() -> void: DisplayServer.clipboard_set(main.world.mailbox.address()))
	var line := HBoxContainer.new()
	box.add_child(line)
	var brain := _tick(line, "Thinking model")
	brain.toggled.connect(func(on: bool) -> void:
		main.world.brain.on = on
		if on:
			main.world.brain.wake()
		else:
			main.world.brain.sleep())
	var how := _label(line, "")
	visibility_changed.connect(func() -> void:
		if visible:
			mail.set_pressed_no_signal(main.world.mailbox.on)
			where.visible = main.world.mailbox.is_open()
			loud.set_value_no_signal(main.world.sounds.volume)
			web.set_pressed_no_signal(main.world.web.on)
			web.text = "Internet" if Web.exists() else "Internet (this copy has no browser in it)"
			brain.set_pressed_no_signal(main.world.brain.on)
			how.text = main.world.brain.how_it_is())

	var row := HBoxContainer.new()
	box.add_child(row)
	var copy := _button(row, "Copy settings")
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(JSON.stringify(main.settings, "  "))
		copy.text = "Copied!"
		await get_tree().create_timer(1.2).timeout
		copy.text = "Copy settings")
	_button(row, "Reset").pressed.connect(func() -> void:
		for key: String in _sliders:
			_sliders[key].value = main.DEFAULTS[key])
	var fresh := _button(box, "Start a new world")
	fresh.pressed.connect(func() -> void:
		if fresh.text.begins_with("Sure"):
			main.world.start_over()
			return
		fresh.text = "Sure? The old one is kept as a file"
		await get_tree().create_timer(4.0).timeout
		fresh.text = "Start a new world")


func _tick(parent: Node, text: String) -> CheckBox:
	var t := CheckBox.new()
	t.text = text
	t.focus_mode = Control.FOCUS_NONE
	t.add_theme_font_size_override("font_size", 13)
	parent.add_child(t)
	return t


func _label(parent: Node, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	return b
