class_name Menu
extends CanvasLayer
## The way in, and the menu while you play. In front of the game there is no picture of it: it's the world itself, going on
## with its life, with a camera that keeps somebody company. From there you walk in. The settings are the same in both.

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
	["W A S D", "walk"], ["Shift", "run"], ["Space", "jump"], ["E", "pick up, meet somebody, use"], ["Click", "place what you hold, if it's green"], ["E, held", "build what a blue plan shows"], ["R", "turn it"], ["Right click, held", "throw it"], ["1 to 5, wheel", "what is in your hand"], ["Enter", "talk"], ["creator, ...", "in the chat: ask for something new"],
	["R, empty hand", "read about it"], ["T", "touch a thing"], ["G", "do with it what they learned"], ["B", "build with blocks, B again when done"], ["C", "draw, C again when done"], ["Click, wheel", "while you build or draw: put, color"], ["X", "take away something you made"],
	["F5", "see yourself: from behind, from the front, with your own eyes"], ["Ctrl, wheel", "how far behind"], ["F2", "only a camera that follows them, and back"], ["F3", "what they feel"], ["F", "the plain models"], ["F11", "full screen"], ["Drop a file on the window", "a present"],
]
const SECTIONS := [["sound", "Sound"], ["picture", "Picture"], ["controls", "Controls"], ["animals", "The animals"], ["creator", "Link an AI"], ["game", "The game"]]
const SIZES := [["Small", 80], ["Medium", 200], ["Large", 450], ["No end", 0]] # how many things belong in a world
const MINT := Color("7fe0d0")
const INK := Color("e9f1ff")
const DARK := Color("0d1426")
const LEFT := 64.0
const WIDE := 560.0
const COMPANY := 45.0             # seconds with one of them, before it goes to the other
const QUOTE := 9.0                # and with one thought

static var first := DisplayServer.get_name() != "headless" # start here. Once you've walked in, a new world opens right away

static var arrives := false        # you chose another world, and it opens now
var front := false                # before you walk in, and not only a menu in the middle of it
var page := "first"

var mirror: MirrorRoom             # while you choose what you look like
var _sliders := {}
var _pages := {}
var _wakes: Array[Callable] = []  # brings what is shown up to date
var _lists := {}                  # page -> its Items, for the arrow keys
var _name: Name
var _shade: TextureRect
var _dim: ColorRect
var _back: Item
var _title: Label
var _quote: Label
var _version: Label
var _curtain: ColorRect
var _said := ""
var _next_quote := 0.0
var _next_one := COMPANY
var _going := false
var _link_box: VBoxContainer
var _look := 0.0                  # until it looks again whether Claude Code is there now


@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 6 # not through the filter: this is for reading
	_shade = TextureRect.new() # dark where the words are, clear where the world is
	var fall := GradientTexture2D.new()
	fall.gradient = Gradient.new()
	fall.gradient.set_color(0, Color(0.035, 0.045, 0.09, 0.9))
	fall.gradient.set_color(1, Color(0.035, 0.045, 0.09, 0.0))
	fall.height = 1
	_shade.texture = fall
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.anchor_bottom = 1.0
	_shade.offset_right = 720.0
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_dim = ColorRect.new()
	_dim.color = Color(0.035, 0.045, 0.09, 0.78)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	_name = Name.new()
	_name.position = Vector2(LEFT, 58)
	add_child(_name)
	_first_page()
	_settings_pages()
	_quote = SoftUi.label(null, 20, 0.8)
	_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quote.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_quote.offset_left = LEFT
	_quote.offset_right = LEFT + 520.0
	_quote.offset_top = -150.0
	_quote.offset_bottom = -44.0
	add_child(_quote)
	_version = SoftUi.label(null, 20, 0.45)
	_version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_version.position -= Vector2(28, 24)
	add_child(_version)
	var above := CanvasLayer.new() # it also hides what is only just waking up
	above.layer = 40
	add_child(above)
	_curtain = ColorRect.new()
	_curtain.color = DARK
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.visible = false
	above.add_child(_curtain)
	main.ready.connect(func() -> void: # these need the world
		_link_part(_link_box)
		_creator_page(_pages.creator.get_child(0))
		_bring_up_to_date()
		if arrives:
			arrives = false
			_lift_the_curtain(), CONNECT_ONE_SHOT)
	turn_to("first")
	visibility_changed.connect(func() -> void:
		if visible:
			turn_to("first")
			_bring_up_to_date()
		elif is_instance_valid(main.world) and main.is_node_ready():
			main.keep_settings())


# --- In front of the game ----------------------------------------------------------------------

## The world goes on, you aren't in it yet, and somebody is in the picture.
func open_front(from_dark := false) -> void:
	front = true
	_going = false
	main.watching.aside = 0.32
	if not main.watching.on:
		visible = false # it doesn't start behind a menu
		main.watching.start(true)
	_next_one = COMPANY
	_next_quote = 0.0
	_quote.text = ""
	main.show_menu(true)
	turn_to("first")
	_bring_up_to_date()
	if from_dark:
		_lift_the_curtain()


func _lift_the_curtain() -> void:
	_curtain.visible = true
	_curtain.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(0.5)
	t.tween_property(_curtain, "modulate:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: _curtain.visible = false)


## From beside them into your own eyes. Near by it flies, from further off it blinks.
func walk_in() -> void:
	if not front or _going:
		return
	_going = true
	first = false
	main.world.entered = true
	main.world.is_new = false
	var far: bool = main.watching.on and main.watching._cam.global_position.distance_to(main.world.you_were if main.world.you_were.is_finite() else Vector3.ZERO) > Watching.JUMPS
	if far and DisplayServer.get_name() != "headless":
		_curtain.visible = true
		_curtain.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(_curtain, "modulate:a", 1.0, 0.45)
		t.tween_callback(_is_in)
		t.tween_property(_curtain, "modulate:a", 0.0, 0.8)
		t.tween_callback(func() -> void: _curtain.visible = false)
	else:
		_is_in()


func _is_in() -> void:
	front = false
	_going = false
	main.watching.aside = 0.0
	main.show_menu(false)
	main.watching.stop()


func _process(delta: float) -> void:
	if visible and page in ["creator", "new"] and main.is_node_ready(): # you may be installing it or signing in right now
		_look -= delta
		if _look <= 0.0:
			_look = 3.0
			var creator: Creator = main.world.creator
			if creator.settings.way == "session" and creator.signed != "yes":
				if creator._exe == "":
					creator.find_claude()
				creator.look_who_is_signed_in()
				_bring_up_to_date()
	if not visible or not front:
		return
	_next_one -= delta
	if _next_one <= 0.0:
		_next_one = COMPANY
		main.watching.turn_to(1)
		_next_quote = minf(_next_quote, 1.0)
	_next_quote -= delta
	if _next_quote <= 0.0:
		_next_quote = QUOTE
		_quote_somebody()


## What the one in the picture thought last.
func _quote_somebody() -> void:
	var m: CatMind = main.watching._mind() if main.watching.on else main.mind
	if m == null or m.feelings.notes.is_empty():
		return
	var says := "\"%s\"\n- the %s" % [str(m.feelings.notes[-1].text), m.whose]
	if says == _said and _quote.text != "":
		return
	_said = says
	var t := create_tween()
	t.tween_property(_quote, "modulate:a", 0.0, 0.5)
	t.tween_callback(func() -> void: _quote.text = says)
	t.tween_property(_quote, "modulate:a", 1.0, 0.9)


## The room where you choose what you look like, in front of everything else. then gets what you chose.
func who_are_you(now: Dictionary, finish: String, then: Callable) -> void:
	if is_instance_valid(mirror):
		return
	mirror = MirrorRoom.new(now, finish)
	offset = Vector2(0, 20000) # it's still open, only somewhere else
	main.add_child(mirror)
	var close := func() -> void:
		var old := mirror
		mirror = null
		old.give_back()
		main.remove_child(old)
		old.queue_free()
		offset = Vector2.ZERO
	mirror.left.connect(close)
	mirror.done.connect(func(look: Dictionary) -> void:
		close.call()
		then.call(look))


# --- Pages ---------------------------------------------------------------------------------------

func turn_to(to: String) -> void:
	page = {"keys": "controls"}.get(to, to)
	var inside := not page in ["first", "worlds", "new"]
	_look = 0.0
	for name: String in _pages:
		_pages[name].visible = name == page
	_lists.first.visible = page == "first"
	_lists.sections.visible = inside
	_back.visible = page != "first"
	_title.visible = page in ["worlds", "new"]
	_title.text = "A new world" if page == "new" else "Worlds"
	_dim.visible = page != "first"
	_dim.color.a = 0.82
	_shade.visible = page == "first"
	_name.dot = 10.0 if page == "first" and front else 5.0
	_quote.visible = front and page == "first"
	_version.visible = page == "first"
	for one: Item in _lists.sections.get_children():
		one.here = one.name == page or (page == "look" and one.name == "picture")
	for list: VBoxContainer in [_lists.first, _lists.sections]:
		for one: Item in list.get_children():
			one.lit = false
	_place()
	_bring_up_to_date()


## One step back from here.
func _before() -> String:
	return "picture" if page == "look" else ("worlds" if page == "new" and (main.world.entered or _has_worlds()) else "first")


func _has_worlds() -> bool:
	return not World.earlier_ones().is_empty()


## The list is where there is room for it, whatever the window is like.
func _place() -> void:
	var first_one: VBoxContainer = _lists.first
	first_one.position = Vector2(LEFT - Item.EDGE, 190.0 if front else 130.0)


func _bring_up_to_date() -> void:
	if not main.is_node_ready():
		return
	for wake in _wakes:
		wake.call()


func _list(name: String, at: Vector2, gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = at
	v.add_theme_constant_override("separation", gap)
	add_child(v)
	_lists[name] = v
	return v


func _item(list: VBoxContainer, text: String, tall: int, then: Callable) -> Item:
	var i := Item.new(text, tall)
	i.chosen.connect(then)
	i.pointed.connect(func() -> void:
		for other: Item in list.get_children():
			other.lit = other == i)
	list.add_child(i)
	return i


func _first_page() -> void:
	var list := _list("first", Vector2(LEFT, 190), 4)
	var on := _item(list, "Continue", 40, func() -> void:
		if front and not main.world.entered:
			turn_to("new")
		elif front:
			walk_in()
		else:
			main.show_menu(false))
	var worlds := _item(list, "Worlds", 40, func() -> void: turn_to("worlds"))
	var you := _item(list, "Your look", 40, func() -> void:
		who_are_you(main.player.body.worn(), "Done", func(look: Dictionary) -> void:
			main.player.body.turn_into(look)
			main.world.save(false)))
	_item(list, "Settings", 40, func() -> void: turn_to("sound"))
	var wishes := _item(list, "Wishes", 40, func() -> void: turn_to("creator"))
	var out := _item(list, "Main menu", 40, func() -> void:
		main.world.save(false)
		open_front())
	var leave := _item(list, "Leave", 40, func() -> void: main.leave())
	_wakes.append(func() -> void:
		on.text = "New world" if front and not main.world.entered else "Continue"
		worlds.visible = front and (main.world.entered or _has_worlds())
		out.visible = not front
		you.visible = main.world.entered
		leave.text = "Leave" if front else "Save and leave"
		var open: int = (main.world.creator.waiting("waiting") + main.world.creator.waiting("heavy")).size()
		wishes.visible = open > 0
		wishes.text = "They wish for something (%d)" % open
		_version.text = main.updates.short())


func _settings_pages() -> void:
	_back = Item.new("Back", 20)
	_back.position = Vector2(LEFT - Item.EDGE, 124)
	_back.chosen.connect(func() -> void: turn_to(_before()))
	_back.pointed.connect(func() -> void: _back.lit = true)
	add_child(_back)
	_title = SoftUi.label(null, 30)
	_title.text = "Worlds"
	_title.position = Vector2(LEFT, 172)
	add_child(_title)
	var list := _list("sections", Vector2(LEFT - Item.EDGE, 172), 2)
	for row: Array in SECTIONS:
		var one := _item(list, row[1], 30, func() -> void: turn_to(row[0]))
		one.name = row[0]
	for name: String in ["sound", "picture", "look", "controls", "animals", "creator", "game", "worlds"]:
		var room := ScrollContainer.new()
		room.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		room.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		room.offset_left = 340.0 if name != "worlds" else LEFT
		room.offset_right = room.offset_left + WIDE + 24.0
		room.offset_top = 178.0 if name != "worlds" else 224.0
		room.offset_bottom = -40.0
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 14)
		room.add_child(box)
		add_child(room)
		_pages[name] = room
	_sound_page(_pages.sound.get_child(0))
	_picture_page(_pages.picture.get_child(0))
	_look_page(_pages.look.get_child(0))
	_controls_page(_pages.controls.get_child(0))
	_animals_page(_pages.animals.get_child(0))
	_game_page(_pages.game.get_child(0))
	_worlds_page(_pages.worlds.get_child(0))
	_new_page()


func _put(key: String, v: float) -> void:
	main.settings[key] = v
	main.apply_settings()


static func _percent(v: float) -> String:
	return "%d %%" % roundi(v * 100.0)


static func _times(v: float) -> String:
	return "x %.1f" % v


func _sound_page(box: VBoxContainer) -> void:
	_slider(box, "Everything", 0.0, 1.0, func() -> float: return main.world.sounds.volume, func(v: float) -> void:
		main.world.sounds.volume = v
		main.world.sounds.cube(main.world.viewer()), _percent)
	_slider(box, "Music", 0.0, 1.0, func() -> float: return main.world.sounds.music, func(v: float) -> void: main.world.sounds.music = v, _percent)
	_slider(box, "The computer", 0.0, 1.0, func() -> float: return Speaker.volume, func(v: float) -> void: Speaker.volume = v, _percent)
	_wrapped(box, "Videos and everything else they (or you) open on it. It gets quieter when you walk away.", 0.8)


func _picture_page(box: VBoxContainer) -> void:
	_tick(box, "Full screen", func() -> bool: return main.is_full(), func(on: bool) -> void: main.set_full(on))
	_tick(box, "Lighter picture", func() -> bool: return main.settings.light > 0.5, func(on: bool) -> void:
		main.settings.lit = 1.0
		_put("light", float(on)), "For a slower computer")
	_tick(box, "At most 60 pictures a second", func() -> bool: return main.settings.calm > 0.5, func(on: bool) -> void: _put("calm", float(on)), "Quieter, and a laptop lasts longer")
	_gap(box)
	for def: Array in SLIDERS:
		if def[0] in ["brightness", "glow", "reflection", "fringe"]:
			_slider(box, def[1], def[2], def[3], func() -> float: return main.settings[def[0]], func(v: float) -> void: _put(def[0], v), func(v: float) -> String: return _percent(v / main.DEFAULTS[def[0]]))
	_gap(box)
	_small(box, "Every little thing about the look", func() -> void: turn_to("look"))


func _look_page(box: VBoxContainer) -> void:
	for def: Array in SLIDERS:
		var key: String = def[0]
		_sliders[key] = _slider(box, def[1], def[2], def[3], func() -> float: return main.settings[key], func(v: float) -> void: _put(key, v), func(v: float) -> String: return "%.3f" % v)
	var row := _row(box)
	var copy := _small(row, "Copy settings", Callable())
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(JSON.stringify(main.settings, "  "))
		copy.text = "Copied!"
		await get_tree().create_timer(1.2).timeout
		copy.text = "Copy settings")
	_small(row, "As it was", func() -> void:
		for key: String in _sliders:
			_sliders[key].value = main.DEFAULTS[key])


func _controls_page(box: VBoxContainer) -> void:
	_slider(box, "Mouse speed", 0.2, 3.0, func() -> float: return main.settings.mouse, func(v: float) -> void: _put("mouse", v), _times)
	_gap(box)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for row: Array in KEYS:
		_label(grid, row[0], 20, 1.0)
		_label(grid, row[1], 20, 0.65)


func _animals_page(box: VBoxContainer) -> void:
	_slider(box, "Their pace", 0.25, 12.0, func() -> float: return main.settings.pace, func(v: float) -> void: _put("pace", v), _times)
	_tick(box, "Show what they are doing", func() -> bool: return main.settings.doings > 0.5, func(on: bool) -> void: _put("doings", float(on)), "Two small lines in the corner")
	_gap(box)
	var web := _tick(box, "Internet", func() -> bool: return main.world.web.on, func(on: bool) -> void: main.world.web.on = on, "They surf the real web on the big computer")
	_search_row(box, "They search with", "their_search", Web.THEIRS)
	_search_row(box, "You search with", "your_search", Web.SEARCH.keys())
	_search_row(box, "They ask it in a talk", "clever_talk", AskWeb.WHEN)
	var talk := _wrapped(box, "", 0.95)
	_wakes.append(func() -> void: talk.text = main.world.ask_web.how_it_is() + ".")
	_tick(box, "Safe search", func() -> bool: return main.settings.safe_search > 0.5, func(on: bool) -> void: _put("safe_search", float(on)), "The search engine's own filter, for all three of you")
	_gap(box)
	var how := _tick(box, "Thinking model", func() -> bool: return main.world.brain.on, func(on: bool) -> void:
		main.world.brain.on = on
		if on:
			main.world.brain.wake()
		else:
			main.world.brain.sleep(), " ")
	_wakes.append(func() -> void:
		web.text = "Internet" if Web.exists() else "Internet (%s)" % Web.why_not()
		how.get_meta("more").text = "A small AI on this computer: " + main.world.brain.how_it_is())


func _game_page(box: VBoxContainer) -> void:
	_label(box, "This world", 20, 0.55)
	var name := _field(_row(box), "its name", 330)
	name.text_changed.connect(func(to: String) -> void: main.world.called = to.strip_edges())
	_sizes(box, func() -> int: return main.world.strain.most, func(to: int) -> void: main.world.strain.most = to)
	_wakes.append(func() -> void:
		if not name.has_focus():
			name.text = main.world.called)
	_gap(box)
	var news := _tick(box, "New versions come in by themselves", func() -> bool: return main.settings.updates > 0.5, func(on: bool) -> void: _put("updates", float(on)), " ")
	_gap(box)
	_tick(box, "Mailbox for your own programs", func() -> bool: return main.world.mailbox.on, func(on: bool) -> void: main.world.mailbox.on = on, "Other programs on this computer can send something into the world")
	var where := _small(box, "Copy its address", func() -> void: DisplayServer.clipboard_set(main.world.mailbox.address()))
	_gap(box)
	_small(box, "Open the folder of your worlds", func() -> void: OS.shell_open(ProjectSettings.globalize_path(World.folder)))
	_wakes.append(func() -> void:
		news.get_meta("more").text = main.updates.how_it_is()
		where.visible = main.world.mailbox.is_open())


# --- Worlds --------------------------------------------------------------------------------------

func _worlds_page(box: VBoxContainer) -> void:
	_small(box, "Make a new world", func() -> void: turn_to("new"), 30)
	_gap(box)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 18)
	box.add_child(list)
	_wakes.append(func() -> void:
		if page != "worlds":
			return
		for old in list.get_children():
			old.queue_free()
		if main.world.entered:
			_world_row(list, {"file": "", "called": main.world.called, "when": "now", "things": main.world.items.size(), "loves": main.world.feelings.into if main.world.feelings.into != "" else main.world.feelings.obsession, "age": main.world.feelings.age})
		for w in World.earlier_ones():
			_world_row(list, w))


func _world_row(list: VBoxContainer, w: Dictionary) -> void:
	var one := VBoxContainer.new()
	list.add_child(one)
	_label(one, w.called if w.called != "" else "A world without a name", 30, 1.0)
	_wrapped(one, ("You're in this one. " if w.file == "" else "Last there %s. " % w.when) + World.in_words(w.things, w.loves, w.age))
	var row := _row(one)
	_small(row, "Open", func() -> void:
		if w.file == "":
			walk_in()
			return
		first = false
		arrives = true
		main.world.go_to(w.file))
	var gone := _small(row, "Delete", Callable())
	_when_sure(gone, "Sure? Click again. It goes to this computer's trash", func() -> void:
		if w.file == "":
			first = true
			arrives = false
			main.world.delete_this()
			return
		World.throw_away(w.file)
		_bring_up_to_date())


## The second click counts.
func _when_sure(b: Button, asks: String, then: Callable) -> void:
	var says := b.text
	b.pressed.connect(func() -> void:
		if b.text == asks:
			then.call()
			return
		b.text = asks
		await get_tree().create_timer(4.0).timeout
		if is_instance_valid(b):
			b.text = says)


## What a new world is like, and who makes what they can't do there.
func _new_page() -> void:
	var room := Control.new()
	room.set_anchors_preset(Control.PRESET_FULL_RECT)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(room)
	_pages.new = room
	var box := VBoxContainer.new()
	box.position = Vector2(LEFT, 224)
	box.custom_minimum_size.x = 440
	box.add_theme_constant_override("separation", 12)
	room.add_child(box)
	var most := [SIZES[1][1]]
	_label(box, "Its name", 20, 0.55)
	var name := _field(box, "a name", 330)
	_gap(box)
	_label(box, "How big it may get", 20, 0.55)
	_sizes(box, func() -> int: return most[0], func(to: int) -> void: most[0] = to)
	var side := ScrollContainer.new()
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_left = 580.0
	side.offset_right = side.offset_left + WIDE + 24.0
	side.offset_top = 178.0
	side.offset_bottom = -40.0
	room.add_child(side)
	_link_box = VBoxContainer.new()
	_link_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_link_box.add_theme_constant_override("separation", 12)
	side.add_child(_link_box)
	var make := Item.new("Next: who are you?", 40)
	make.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	make.position = Vector2(LEFT - Item.EDGE, -96)
	make.pointed.connect(func() -> void: make.lit = true)
	make.chosen.connect(func() -> void:
		if main.world.creator.is_asking("hello"): # it's just saying hello
			return
		var called := name.text.strip_edges()
		who_are_you(Looks.last(), "Create this world", func(look: Dictionary) -> void:
			first = false
			arrives = true
			main.world.start_over(called, most[0], look)))
	room.add_child(make)
	_wakes.append(func() -> void:
		if page != "new":
			return
		if name.text == "" and not name.has_focus():
			name.text = "World %d" % (World.earlier_ones().size() + (2 if main.world.entered else 1))
		make.text = "One moment..." if main.world.creator.is_asking("hello") else "Next: who are you?")


func _search_row(box: Node, text: String, key: String, names: Array) -> void:
	var row := _row(box)
	row.add_theme_constant_override("separation", 8)
	_label(row, text).custom_minimum_size.x = 230
	var all: Array[Item] = []
	for n in names.size():
		var i := Item.new(names[n], 20)
		i.chosen.connect(func() -> void:
			_put(key, float(n))
			_bring_up_to_date())
		i.pointed.connect(func() -> void: i.lit = true)
		row.add_child(i)
		all.append(i)
	_wakes.append(func() -> void:
		for n in all.size():
			all[n].here = n == int(main.settings[key]))


func _sizes(box: Node, now: Callable, then: Callable) -> void:
	var row := _row(box)
	row.add_theme_constant_override("separation", 8)
	var all: Array[Item] = []
	for size: Array in SIZES:
		var i := Item.new(size[0], 20)
		i.chosen.connect(func() -> void:
			then.call(size[1])
			_bring_up_to_date())
		i.pointed.connect(func() -> void: i.lit = true)
		row.add_child(i)
		all.append(i)
	var says := _wrapped(box, "")
	says.custom_minimum_size.x = 420
	_wakes.append(func() -> void:
		for n in all.size():
			all[n].here = SIZES[n][1] == now.call()
		says.text = "They go on as long as this computer can carry it." if now.call() == 0 else "Up to about %d things. From there on they change, swap and take away instead of adding more and more." % now.call())


func _field(parent: Node, hint: String, wide: float) -> LineEdit:
	var f := LineEdit.new()
	f.custom_minimum_size.x = wide
	f.max_length = 40
	f.placeholder_text = hint
	f.text_submitted.connect(func(_t: String) -> void: f.release_focus())
	parent.add_child(f)
	return f


# --- What they wish for ------------------------------------------------------------------------

const SAID := {"waiting": "waits for your word", "sent": "is being made", "made": "it works", "heavy": "is a big one", "no": "no", "failed": "it doesn't hold together"}

## Who makes what isn't possible yet. The same in front of a new world and in the settings.
func _link_part(box: VBoxContainer) -> void:
	var creator: Creator = main.world.creator
	_label(box, "The creator", 30, 1.0)
	_wrapped(box, "Sooner or later they want to do something this world can't do yet. Then they ask the creator: an AI that writes what's missing, while the game runs. Who should that be?")
	var who := _row(box)
	who.add_theme_constant_override("separation", 8)
	var ways := {}
	for way: Array in [["session", "Claude Code"], ["key", "An API key"], ["", "Nobody yet"]]:
		var i := Item.new(way[1], 20)
		i.chosen.connect(func() -> void:
			creator.settings.way = way[0]
			creator.note = ""
			creator.find_claude()
			creator.keep()
			_look = 0.0
			_bring_up_to_date())
		i.pointed.connect(func() -> void: i.lit = true)
		who.add_child(i)
		ways[way[0]] = i
	# Claude Code, in three steps. What is done says so by itself.
	var session := VBoxContainer.new()
	session.add_theme_constant_override("separation", 10)
	box.add_child(session)
	var steps: Array[Label] = []
	var does: Array[HBoxContainer] = []
	for n in 3:
		steps.append(_label(session, "", 20, 1.0))
		var row := _row(session)
		does.append(row)
	_small(does[0], "Install it", creator.install)
	_small(does[0], "What is that?", func() -> void: OS.shell_open("https://code.claude.com/docs/en/overview"))
	_small(does[1], "Sign in", creator.sign_in)
	var start := _small(does[2], "Start the session", func() -> void:
		creator.begin_session()
		_bring_up_to_date())
	var hello := _wrapped(session, "", 0.95)
	var there := _row(session)
	_small(there, "Look into it", func() -> void: creator.open_session())
	_small(there, "In the Claude app", func() -> void: creator.open_session(true))
	var again := _small(there, "A fresh one", Callable())
	_when_sure(again, "Sure? It forgets the old one", func() -> void:
		creator.begin_session()
		_bring_up_to_date())
	# Your own key.
	var by_key := VBoxContainer.new()
	box.add_child(by_key)
	_wrapped(by_key, "Every wish is paid for with your own key from the Claude Console. It stays on this computer.")
	var key_row := _row(by_key)
	var field := LineEdit.new()
	field.secret = true
	field.custom_minimum_size.x = 230
	field.placeholder_text = "paste it here"
	key_row.add_child(field)
	_small(key_row, "Keep", func() -> void:
		creator.use_key(field.text)
		field.text = ""
		_bring_up_to_date())
	_small(key_row, "Get one", func() -> void: OS.shell_open("https://platform.claude.com/settings/keys"))
	var nobody := _wrapped(box, "They remember what they wished for. You can also copy a wish into any other AI and paste its answer, under Settings, Link an AI.")
	var note := _wrapped(box, "", 0.95)
	# How it goes.
	var rules := VBoxContainer.new()
	rules.add_theme_constant_override("separation", 10)
	box.add_child(rules)
	_tick(rules, "Light wishes: yes, always", func() -> bool: return creator.settings.auto, func(on: bool) -> void:
		creator.settings.auto = on
		creator.keep(), "Small things are sent and made by themselves. Otherwise you're asked each time, before anything is sent")
	_tick(rules, "Heavy wishes: yes, always", func() -> bool: return creator.settings.heavy, func(on: bool) -> void:
		creator.settings.heavy = on
		creator.keep(), "Whole mechanics take more of your Claude plan. Otherwise it says first what it would take, and waits for your yes")
	var most := _slider(rules, "Most a day", 1.0, 30.0, func() -> float: return creator.settings.limit, func(v: float) -> void: creator.settings.limit = roundi(v), func(v: float) -> String: return str(roundi(v)))
	most.step = 1.0
	most.drag_ended.connect(func(_c: bool) -> void: creator.keep())
	_wakes.append(func() -> void:
		var way: String = creator.settings.way
		for w: String in ways:
			ways[w].here = w == way
		session.visible = way == "session"
		by_key.visible = way == "key"
		nobody.visible = way == ""
		rules.visible = way != ""
		var here := creator._exe != ""
		var known := here and creator.signed == "yes"
		var runs := known and creator.has_session()
		_step(steps[0], 1, "Claude Code is on this computer" if here else "Get Claude Code, the program", here, true)
		_step(steps[1], 2, "You're signed in" if known else ("Looking if you're signed in..." if here and creator.signed == "" else "Sign in with your Claude account"), known, here)
		_step(steps[2], 3, "Its session is there" if runs else ("It wakes up..." if creator.is_asking("hello") else "Start the session this game writes to"), runs, known)
		does[0].visible = not here
		does[1].visible = here and creator.signed == "no"
		does[2].visible = known and not creator.has_session() and not creator.is_asking("hello")
		start.visible = does[2].visible
		hello.visible = runs
		hello.text = "\"%s\"" % creator._session.get("says", "")
		there.visible = runs
		key_row.visible = not creator.has_key() or field.text != ""
		note.text = _begin_big(creator.how_it_is()) + "." if creator.note != "" or way == "key" or not creator._busy.is_empty() else ""
		note.visible = note.text != "")


static func _step(l: Label, number: int, says: String, done: bool, next: bool) -> void:
	l.text = "%d   %s" % [number, says]
	l.add_theme_color_override("font_color", MINT if done else Color(INK, 0.95 if next else 0.4))


func _creator_page(box: VBoxContainer) -> void:
	var creator: Creator = main.world.creator
	_link_part(box)
	_gap(box)
	_label(box, "Wishes", 30, 1.0)
	var how := _wrapped(box, "", 0.95)
	_wrapped(box, "You can ask the creator as well: for something to do, a thing, or a whole mechanic. In the chat, begin with \"creator,\" and say what you want. Or write it here.")
	var yours := HBoxContainer.new()
	yours.add_theme_constant_override("separation", 14)
	box.add_child(yours)
	var wish := LineEdit.new()
	wish.custom_minimum_size.x = WIDE - 90
	wish.max_length = 500
	wish.placeholder_text = "a swing we can sit on"
	yours.add_child(wish)
	var ask := func() -> void:
		if not creator.wish_of_yours(wish.text).is_empty():
			wish.text = ""
	wish.text_submitted.connect(func(_t: String) -> void: ask.call())
	_small(yours, "Ask", ask)
	_gap(box)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	box.add_child(list)
	_gap(box)
	_small(box, "Open the folder", func() -> void: OS.shell_show_in_file_manager(creator._all.folder))
	var fill := func() -> void:
		how.text = _begin_big(creator.how_it_is()) + ".  %d of %d today." % [creator._today.sent if creator._today.day == Time.get_date_string_from_system() else 0, creator.settings.limit]
		for old in list.get_children():
			old.queue_free()
		for a: Dictionary in creator.asks.slice(-14):
			_wish_row(list, a)
			list.move_child(list.get_child(-1), 0)
	_wakes.append(fill)
	creator.changed.connect(func() -> void:
		if visible:
			_bring_up_to_date())


func _wish_row(list: VBoxContainer, a: Dictionary) -> void:
	var creator: Creator = main.world.creator
	var one := VBoxContainer.new()
	list.add_child(one)
	_label(one, "%s%s" % [a.doing, "  with a " + a.on if a.on != "" and not a.doing.contains(a.on) else ""], 20, 1.0)
	_wrapped(one, "%s   -   %s%s" % [Creator.names(a.by), SAID[a.state], ":  " + a.problem.left(160) if a.problem != "" else (":  " + a.takes if a.state == "heavy" else "")])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	one.add_child(row)
	if a.state in ["waiting", "heavy", "no", "failed"]:
		_small(row, "Make it" if a.state in ["waiting", "heavy"] else "Try again", func() -> void: creator.approve(a))
	if a.state in ["waiting", "heavy"]:
		_small(row, "No", func() -> void: creator.decline(a))
	if a.state != "made":
		_small(row, "Copy for another AI", func() -> void: DisplayServer.clipboard_set(creator.question_for_anyone(a)))
		_small(row, "Paste its answer", func() -> void: creator.take_answer(a, DisplayServer.clipboard_get()))


static func _begin_big(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


func _wrapped(parent: Node, text: String, strong := 0.6) -> Label:
	var l := _label(parent, text, 20, strong)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDE - 20
	return l


# --- Parts ------------------------------------------------------------------------------------

func _gap(parent: Node) -> void:
	var g := Control.new()
	g.custom_minimum_size.y = 6
	parent.add_child(g)


func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	parent.add_child(row)
	return row


func _label(parent: Node, text: String, size := 20, strong := 0.9) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(INK, strong))
	parent.add_child(l)
	return l


func _small(parent: Node, text: String, then: Callable, big := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", big)
	b.add_theme_color_override("font_color", Color(MINT, 0.9))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if then.is_valid():
		b.pressed.connect(then)
	parent.add_child(b)
	return b


## says: what is written behind it, from its value.
func _slider(parent: Node, text: String, from: float, to: float, now: Callable, then: Callable, says: Callable) -> HSlider:
	var row := _row(parent)
	var l := _label(row, text)
	l.custom_minimum_size.x = 230
	var s := HSlider.new()
	s.custom_minimum_size = Vector2(210, 0)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE # keep arrow keys for walking
	s.scrollable = false              # the wheel moves the page
	s.min_value = from
	s.max_value = to
	s.step = 0.001
	row.add_child(s)
	var number := _label(row, "", 20, 0.6)
	s.value_changed.connect(func(v: float) -> void:
		number.text = says.call(v)
		then.call(v))
	_wakes.append(func() -> void:
		s.set_value_no_signal(now.call())
		number.text = says.call(s.value))
	return s


static var _box_picture: ImageTexture

static func _empty_box() -> Texture2D:
	if _box_picture == null:
		var i := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
		i.fill_rect(Rect2i(1, 1, 14, 14), Color(1, 1, 1, 0.55))
		i.fill_rect(Rect2i(2, 2, 12, 12), Color(1, 1, 1, 0.06))
		_box_picture = ImageTexture.create_from_image(i)
	return _box_picture


## more: a line below it.
func _tick(parent: Node, text: String, now: Callable, then: Callable, more := "") -> CheckBox:
	var both := VBoxContainer.new()
	both.add_theme_constant_override("separation", 0)
	parent.add_child(both)
	var t := CheckBox.new()
	t.text = text
	t.focus_mode = Control.FOCUS_NONE
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color(INK, 0.95))
	t.add_theme_color_override("checkbox_unchecked_color", Color(INK, 0.9))
	t.add_theme_icon_override("unchecked", _empty_box())
	t.toggled.connect(func(on: bool) -> void:
		then.call(on)
		_bring_up_to_date())
	_wakes.append(func() -> void: t.set_pressed_no_signal(now.call()))
	both.add_child(t)
	if more != "":
		var room := MarginContainer.new()
		room.add_theme_constant_override("margin_left", 30)
		both.add_child(room)
		t.set_meta("more", _wrapped(room, more, 0.55))
	return t


# --- Keys ----------------------------------------------------------------------------------------

## In front of the game nothing else hears the keys. The arrows go through the list, Esc one step back.
func _input(event: InputEvent) -> void:
	if not visible or is_instance_valid(mirror) or not event is InputEventKey or not event.pressed:
		return
	var key: Key = event.physical_keycode
	if key == KEY_F11 or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var list: VBoxContainer = _lists.first if page == "first" else _lists.sections
	if key == KEY_ESCAPE and page != "first":
		turn_to(_before())
	elif key in [KEY_UP, KEY_DOWN] and not page in ["worlds", "new"]:
		var all := list.get_children().filter(func(i: Item) -> bool: return i.visible)
		var at := all.find_custom(func(i: Item) -> bool: return i.lit or (page != "first" and i.here))
		var to: Item = all[posmod(at + (1 if key == KEY_DOWN else -1), all.size()) if at >= 0 else 0]
		if page == "first":
			for i: Item in all:
				i.lit = i == to
		else:
			turn_to(to.name)
	elif key in [KEY_ENTER, KEY_KP_ENTER] and not event.echo and page == "first" and list.get_children().any(func(i: Item) -> bool: return i.visible and i.lit):
		for i: Item in list.get_children():
			if i.visible and i.lit:
				i.chosen.emit()
				break
	elif not front:
		return
	get_viewport().set_input_as_handled()


## One line you can choose. When it's the one, soft blocks light up behind it.
class Item extends Control:
	signal chosen
	signal pointed
	const EDGE := 14.0
	var text := "":
		set(v):
			if text != v:
				text = v
				_fit()
	var lit := false
	var here := false               # the page you're on
	var _tall := 40
	var _block: SoftUi.Block
	var _on := 0.0

	func _init(says: String, tall: int) -> void:
		_tall = tall
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var hue := randf()
		_block = SoftUi.Block.new(Vector2.ONE, range(3).map(func(i: int) -> String: return Color.from_ok_hsl(fposmod(hue + i * 0.11, 1.0), 0.75, 0.78).to_html(false)), tall / 5.0)
		_block.show_behind_parent = true
		_block.there = 0.0
		_block.vivid = 1.0
		_block.light_up(1.0)
		add_child(_block)
		text = says
		mouse_entered.connect(func() -> void: pointed.emit())
		mouse_exited.connect(func() -> void: lit = false)

	func _fit() -> void:
		var dot := _tall / float(PixelFont.TALL)
		var wide := PixelFont.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tall).x + EDGE * 2.0
		var grid := dot * 2.0
		custom_minimum_size = Vector2(ceilf(wide / grid) * grid, dot * 12.0)
		size = custom_minimum_size
		_block.custom_minimum_size = Vector2.ZERO
		_block.size = size
		_block.material.set_shader_parameter("size", size)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			chosen.emit()

	func _process(delta: float) -> void:
		var to := 1.0 if lit or here else 0.0
		if absf(_on - to) > 0.002:
			_on = lerpf(_on, to, 1.0 - exp(-14.0 * delta))
			_block.there = _on * 0.95
			queue_redraw()

	func _draw() -> void:
		var dot := _tall / float(PixelFont.TALL)
		var font := PixelFont.font()
		var at := Vector2(EDGE, dot * (PixelFont.UP + 1.5)).round()
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tall, INK.lerp(Color("141a2e"), smoothstep(0.3, 0.8, _on)))


## The name of it, in the same letters the cat uses, slowly changing color.
class Name extends Control:
	var dot := 5.0:
		set(v):
			dot = v
			custom_minimum_size = Vector2(40, 8) * dot
			size = custom_minimum_size
			queue_redraw()
	var _time := 0.0

	func _ready() -> void:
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
						draw_rect(Rect2((x + bit) * dot, y * dot, dot, dot), Color.from_ok_hsl(hue, 0.72, 0.72))
			x += wide + 1
