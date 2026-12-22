class_name YourHands
extends CanvasLayer
## What you can do here with your own hands: build with soft blocks (B), draw (C), and answer when one of the
## animals asks you something. What you make becomes a thing in this world like any other. Nobody tells the animals
## what it is; they have to look.

signal made(item: Dictionary)

const BRICK := 3                 # cubes along one side of a block
const SIDE := BRICK * Design.CUBE
const HALF := 4                  # blocks from the middle to the edge
const HIGH := 10
const MOST := 200
const REACH := 5.0
const PAINTS := ["c4523f", "ecc07c", "5f9160", "3f70b4", "7a5aac", "efe8d6"]
const INKS := ["2a2440", "c4523f", "d9a441", "5f9160", "3f70b4", "7a5aac"]
const FRESH := {"at": [0.0, 0.0], "turn": 0, "care": 1.0, "fondness": 0.5, "placed": 0, "by": "you"}

var doing := ""                  # "build", "draw" or nothing
var bricks := {}                 # Vector3i -> color
var color := 0
var last := Vector3i.MAX         # where the newest block is
var board: CanvasBoard
var question := {}               # what somebody wants to know from you, see with_you.gd
var asker: WithYou

var petting: CatMind             # whose fur your hand is on
var _over := {}                  # who you could touch now
var _hand: Palm
var _hand_was := Vector3.INF
var _hand_speed := 0.0

var _base: Node3D
var _nodes := {}
var _ghost: MeshInstance3D
var _aim := Vector3i.MAX
var _against := Vector3i.MAX     # the block you're pointing at
var _ink: Image
var _pen := Vector2.INF
var _width := 2.2
var _eyes_were := Transform3D.IDENTITY
var _line: Label
var _asks: Label
var _dots: HBoxContainer
var _field: LineEdit

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 2
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.position.y -= 158 # the hint about what you look at is below that
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	_asks = _label(box, 20)
	_field = LineEdit.new()
	_field.max_length = 24
	_field.placeholder_text = "a word"
	_field.custom_minimum_size = Vector2(260, 0)
	_field.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_field.visible = false
	_field.text_submitted.connect(_typed)
	box.add_child(_field)
	_dots = HBoxContainer.new()
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_dots)
	_line = _label(box, 15)


func _label(parent: Node, size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12, 0.8))
	l.add_theme_constant_override("outline_size", 7)
	parent.add_child(l)
	return l


func is_busy() -> bool:
	return doing != ""


## Where it happens, for someone who wants to watch.
func spot() -> Vector2:
	var n: Node3D = _base if doing == "build" else board
	return Vector2(n.position.x, n.position.z) if n else Vector2.INF


func _process(delta: float) -> void:
	_reach_out(delta)
	if not _petition().is_empty() and question.is_empty() and not main.panel.visible and not main.player.seated:
		_shown[int(_petition().id)] = _shown.get(int(_petition().id), 0.0) + delta
	var quiet: bool = main.panel.visible or main.player.seated and doing != "draw" and not _field.visible
	visible = not quiet
	_asks.text = _asked()
	if doing == "build":
		_take_aim()
	_line.text = {"build": "Click  put      Right click  take away      Wheel  color      B  finished", "draw": "Hold  draw      Right  rub out      Wheel  color      C  finished"}.get(doing, "Hold the left button and move:  your hand" if not _over.is_empty() and petting == null and _strokes < 40.0 else "")


func _unhandled_input(event: InputEvent) -> void:
	if main.panel.visible or _field.visible or main.get_node("Journal").about_you() != null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if doing != "draw" and main.player.seated:
			return
		match event.physical_keycode:
			KEY_B:
				if doing == "build":
					finish()
				elif doing == "":
					start_building()
			KEY_C:
				if doing == "draw":
					finish()
				elif doing == "":
					start_drawing()
			KEY_ESCAPE:
				if doing != "draw":
					return
				finish()
			KEY_G:
				if not try_it_too():
					return
			KEY_X:
				if doing != "" or not take_away(main.get_node("Journal")._target.get("item", {})):
					return
			_:
				if not _answer_key(event.physical_keycode):
					return
		get_viewport().set_input_as_handled()
	elif doing == "build" and event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		match event.button_index:
			MOUSE_BUTTON_LEFT: put(_aim)
			MOUSE_BUTTON_RIGHT: take(_against)
			MOUSE_BUTTON_WHEEL_UP: choose(color + 1)
			MOUSE_BUTTON_WHEEL_DOWN: choose(color - 1)
		get_viewport().set_input_as_handled()
	elif doing == "draw" and event is InputEventMouse:
		_draw_with(event)
		get_viewport().set_input_as_handled()


## Whatever they learned to do with this thing, you can do, too. The same key ends it.
func try_it_too() -> bool:
	var all: Abilities = main.world.abilities
	var run := all.run_of("you")
	if run:
		all.end(run)
		return true
	if all.guest_run("you"):
		all.guest_run("you").kit._leave()
		return true
	if doing == "" and all.room_for_you():
		all.room_for_you().kit._join("you")
		return true
	var item: Dictionary = main.get_node("Journal")._target.get("item", {})
	var can := all.for_thing(item) if not item.is_empty() else []
	return doing == "" and not can.is_empty() and all.begin(can[0], "you", item) != null


func choose(to: int) -> void:
	color = posmod(to, 6)
	for d in _dots.get_children():
		d.queue_free()
	if doing == "":
		return
	var all: Array = PAINTS if doing == "build" else INKS
	for i in 6:
		_dot(Color(all[i]), i == color)
	if _ghost:
		_ghost.material_override.albedo_color = Color(Color(PAINTS[color]), 0.45)


func _dot(c: Color, big: bool) -> void:
	var r := ColorRect.new()
	r.color = c
	r.custom_minimum_size = Vector2.ONE * (24 if big else 13)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.add_child(r)


# --- Your hand -----------------------------------------------------------------------------

const ARM := 2.35                # metres
var _strokes := 0.0              # seconds so far; then you know how it works

## Point at one of them from close by and hold the left button. Your hand goes where you look.
func _reach_out(delta: float) -> void:
	_over = {}
	var free: bool = doing == "" and not main.panel.visible and not main.player.seated and not main.world.away and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if free:
		_over = whom(main.player.camera.global_position, -main.player.camera.global_basis.z)
	var holds: bool = not _over.is_empty() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	stroke(_over if holds else {}, delta)


func whom(from: Vector3, along: Vector3) -> Dictionary:
	var best := {}
	for who: CatMind in [main.mind, main.world.friend]:
		if who and who.cat.position.distance_to(main.player.position) < 4.0:
			var hit: Dictionary = who.cat.part_under(from, along)
			if not hit.is_empty() and hit.far < ARM and (best.is_empty() or hit.far < best.far):
				best = hit
				best.who = who
	return best


func stroke(at: Dictionary, delta: float) -> void:
	if at.is_empty():
		if petting:
			petting.cat.nuzzle = Vector3.INF
			petting = null
		main.player.gentle = 1.0
		_hand_was = Vector3.INF
		_hand_speed = 0.0
		if _hand and _hand.visible:
			_hand.leave(main.player.camera, delta)
		return
	var who: CatMind = at.who
	var on_it: Vector3 = who.cat.to_local(at.at)
	if petting != who:
		_hand_was = Vector3.INF
	petting = who
	if _hand_was.is_finite() and delta > 0.0:
		_hand_speed = lerpf(_hand_speed, minf(on_it.distance_to(_hand_was) / delta, 3.0), 1.0 - exp(-6.0 * delta))
	_hand_was = on_it
	_strokes += delta
	main.player.gentle = 0.42
	who.cat.nuzzle = at.at
	who.petting.touch(at.part, _hand_speed, delta)
	if _hand == null:
		_hand = Palm.new()
		main.world.add_child(_hand)
	_hand.lie_on(at.at, main.player.camera, who.petting.is_on(), delta)


## Your right hand, in soft blocks.
class Palm extends SoftThing:
	var _fingers: Array[Node3D] = []
	var _time := 0.0

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		_box(self, Vector3(0, 0, 0.03), Vector3(0.17, 0.06, 0.19), 7.0, auto_paint(rng, "bone", 1))
		_box(self, Vector3(0.02, 0.01, 0.5), Vector3(0.115, 0.085, 0.84), 7.0, auto_paint(rng, "bone", 3))
		for i in 4:
			var f := _pivot(self, Vector3(-0.066 + i * 0.044, 0.0, -0.06))
			_box(f, Vector3(0, 0, -0.06), Vector3(0.036, 0.042, 0.15 if i in [1, 2] else 0.12), 6.0, auto_paint(rng, "bone", i))
			_fingers.append(f)
		var thumb := _pivot(self, Vector3(-0.09, 0.0, 0.05))
		thumb.rotation.y = 0.7
		_box(thumb, Vector3(0, 0, -0.05), Vector3(0.042, 0.045, 0.12), 6.0, auto_paint(rng, "bone", 2))
		bounds = AABB(Vector3(-0.18, -0.08, -0.24), Vector3(0.36, 0.2, 1.2))
		vivid = 0.75
		visible = false
		super()

	func lie_on(at: Vector3, eyes: Camera3D, rests: bool, delta: float) -> void:
		var toward := (eyes.global_position - at).normalized()
		var want := Transform3D(eyes.global_basis * Basis.from_euler(Vector3(0.62, 0.5, -0.15)), at + toward * (0.07 if rests else 0.16))
		if not visible:
			visible = true
			global_transform = Transform3D(want.basis, eyes.global_transform * Vector3(0.35, -0.5, -0.4))
		global_transform = global_transform.interpolate_with(want, 1.0 - exp(-14.0 * delta))
		_time += delta
		for i in 4:
			_fingers[i].rotation.x = -0.28 + 0.12 * sin(_time * 3.0 - i * 0.6)

	func leave(eyes: Camera3D, delta: float) -> void:
		var away := eyes.global_transform * Vector3(0.4, -0.75, -0.3)
		global_position = global_position.lerp(away, 1.0 - exp(-7.0 * delta))
		if global_position.distance_to(away) < 0.12:
			visible = false


# --- Building ------------------------------------------------------------------------------

func start_building() -> void:
	var player: Player = main.player
	var ahead := -Vector2(player.global_basis.z.x, player.global_basis.z.z).normalized()
	var at := (Vector2(player.position.x, player.position.z) + ahead * 2.6).snappedf(0.1)
	doing = "build"
	bricks = {}
	_nodes = {}
	last = Vector3i.MAX
	_base = Node3D.new()
	_base.position = Vector3(at.x, 0, at.y)
	main.world.add_child(_base)
	_ghost = MeshInstance3D.new()
	_ghost.mesh = BoxMesh.new()
	_ghost.mesh.size = Vector3.ONE * SIDE * 1.02
	_ghost.material_override = StandardMaterial3D.new()
	_ghost.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	_base.add_child(_ghost)
	choose(color)


static func middle_of(b: Vector3i) -> Vector3:
	return (Vector3(b) + Vector3(0.5, 0.5, 0.5)) * SIDE


## The block or the bit of floor in the middle of your view, and what would go there.
func _take_aim() -> void:
	var eye: Camera3D = main.player.camera
	var from: Vector3 = eye.global_position - _base.position
	var along: Vector3 = -eye.global_basis.z
	_aim = Vector3i.MAX
	_against = Vector3i.MAX
	var near := REACH
	for b: Vector3i in bricks:
		var box := AABB(Vector3(b) * SIDE, Vector3.ONE * SIDE)
		var hit: Variant = box.intersects_ray(from, along)
		if hit is Vector3 and from.distance_to(hit) < near:
			near = from.distance_to(hit)
			_against = b
			var out: Vector3 = (hit - box.get_center()) / SIDE
			var axis := out.abs().max_axis_index()
			var step := Vector3i.ZERO
			step[axis] = 1 if out[axis] > 0.0 else -1
			_aim = b + step
	if along.y < -0.02 and from.y / -along.y < near:
		_against = Vector3i.MAX
		var floor_ := from + along * (from.y / -along.y)
		_aim = Vector3i(floori(floor_.x / SIDE), 0, floori(floor_.z / SIDE))
	if not can_put(_aim):
		_aim = Vector3i.MAX
	_ghost.visible = _aim != Vector3i.MAX
	if _ghost.visible:
		_ghost.position = middle_of(_aim)


func can_put(b: Vector3i) -> bool:
	if doing != "build" or bricks.has(b) or bricks.size() >= MOST or b.x < -HALF or b.x >= HALF or b.z < -HALF or b.z >= HALF or b.y < 0 or b.y >= HIGH:
		return false
	if b.y > 0 and not Design.DIRECTIONS.any(func(d: Vector3i) -> bool: return bricks.has(b + d)):
		return false
	var at := Vector2(_base.position.x + (b.x + 0.5) * SIDE, _base.position.z + (b.z + 0.5) * SIDE)
	if main.world.ground.overlaps_a_wall(Rect2(at, Vector2.ZERO).grow(SIDE * 0.5)):
		return false
	return b.y > 6 or main.world.walkers().all(func(w: Vector2) -> bool: return w.distance_to(at) > 0.5)


func put(b: Vector3i, paint := -1) -> bool:
	if not can_put(b):
		return false
	bricks[b] = color if paint < 0 else paint
	last = b
	var d := Design.new()
	for i in BRICK ** 3:
		d.cells[Vector3i(i % 3 - 1, i / 3 % 3, i / 9 - 1)] = bricks[b]
	d.exact = true
	d._finish()
	var node := VoxelPiece.new(d, _paints(), b.x * 7 + b.y * 13 + b.z * 31)
	node.position = middle_of(b) - Vector3(0, SIDE * 0.5, 0)
	_base.add_child(node)
	node.place(99)
	_nodes[b] = node
	main.world.sounds.cube(_base.position + middle_of(b))
	return true


func take(b: Vector3i) -> void:
	if not bricks.has(b):
		return
	bricks.erase(b)
	_nodes[b].queue_free()
	_nodes.erase(b)
	main.world.sounds.cube(_base.position + middle_of(b))


static func _paints() -> Array[Color]:
	var out: Array[Color] = []
	for hex: String in PAINTS:
		out.append(Color(hex))
	return out


## Somebody helps: the same block on the other side. False if there is nothing to add.
func lend_a_paw() -> bool:
	if doing != "build" or not bricks.has(last):
		return false
	for other: Vector3i in [Vector3i(-1 - last.x, last.y, last.z), Vector3i(last.x, last.y, -1 - last.z), last + Vector3i.UP]:
		var paint: int = bricks[last]
		var was := last
		if put(other, paint):
			last = was
			return true
	return false


## The cubes of it, the lowest at the bottom and all of it around the middle. Second: how far it was off.
static func cells_of(from: Dictionary) -> Array:
	var low := Vector2i(99, 99)
	var high := Vector2i(-99, -99)
	for b: Vector3i in from:
		low = Vector2i(mini(low.x, b.x), mini(low.y, b.z))
		high = Vector2i(maxi(high.x, b.x), maxi(high.y, b.z))
	var out := {}
	var size := (high - low + Vector2i.ONE) * BRICK
	for b: Vector3i in from:
		for i in BRICK ** 3:
			out[Vector3i((b.x - low.x) * BRICK + i % 3 - size.x / 2, b.y * BRICK + i / 3 % 3, (b.z - low.y) * BRICK + i / 9 - size.y / 2)] = from[b]
	return [out, (Vector2(low) + Vector2(high) + Vector2.ONE) * 0.5 * SIDE]


# --- Drawing -------------------------------------------------------------------------------

func start_drawing() -> void:
	var player: Player = main.player
	var here := Vector2(player.position.x, player.position.z)
	var ahead := -Vector2(player.global_basis.z.x, player.global_basis.z.z).normalized()
	var at := (here + ahead * 1.9).snappedf(0.1)
	var item := {"type": "drawing", "at": [at.x, at.y], "turn": World.turn_toward(at, here)}
	if main.world.ground.overlaps_a_wall(World.area_of(item)):
		return
	doing = "draw"
	_ink = Image.create_empty(CanvasBoard.PIXELS.x, CanvasBoard.PIXELS.y, false, Image.FORMAT_RGBAF)
	board = CanvasBoard.new(null, 0, true, _ink)
	board.position = Vector3(at.x, 1.225, at.y)
	board.rotation.y = item.turn * PI * 0.5
	main.world.add_child(board)
	_pen = Vector2.INF
	player.seated = true
	player.body.visible = false
	_eyes_were = player.camera.transform
	var front := board.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.9 / tan(deg_to_rad(player.camera.fov) * 0.5) * 0.8))
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(player.camera, "global_transform", front, 0.5)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	choose(color)


## Where on the paper a line of sight ends.
func spot_on_paper(from: Vector3, along: Vector3) -> Vector2:
	var hit: Variant = Plane(-board.global_basis.z, board.global_position - board.global_basis.z * 0.035).intersects_ray(from, along)
	if hit == null:
		return Vector2.INF
	var p: Vector3 = board.global_transform.affine_inverse() * (hit as Vector3)
	return Vector2(0.5 - p.x / CanvasBoard.SIZE.x, 0.5 - p.y / CanvasBoard.SIZE.y) * Vector2(CanvasBoard.PIXELS)


func _draw_with(event: InputEventMouse) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		choose(color + (1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1))
		return
	var held: int = event.button_mask
	if held & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) == 0:
		_pen = Vector2.INF
		return
	var eye: Camera3D = main.player.camera
	draw_to(spot_on_paper(eye.project_ray_origin(event.position), eye.project_ray_normal(event.position)), held & MOUSE_BUTTON_MASK_RIGHT != 0)


func draw_to(p: Vector2, rub_out := false) -> void:
	if not p.is_finite():
		_pen = p
		return
	var from := _pen if _pen.is_finite() else p
	_pen = p
	var s := Sketch.Stroke.new()
	s.width = _width
	s.color = Color(INKS[color])
	s.strength = 1.0
	var steps := maxi(ceili(from.distance_to(p) / 0.5), 1)
	for k in range(1, mini(steps, 400) + 1):
		var at := from.lerp(p, float(k) / steps)
		if rub_out:
			for x in range(-3, 4):
				for y in range(-3, 4):
					var c := Vector2i(at) + Vector2i(x, y)
					if Rect2i(Vector2i.ZERO, CanvasBoard.PIXELS).has_point(c):
						_ink.set_pixelv(c, Color(0, 0, 0, 0))
		else:
			CanvasBoard._dab(_ink, at, s)
	board.show_picture(_ink)


static func picture_text(ink: Image) -> String:
	var small := ink.duplicate() as Image
	small.convert(Image.FORMAT_RGBA8)
	return Marshalls.raw_to_base64(small.save_png_to_buffer())


## Back from a save. null if it isn't a picture of the right size.
static func picture_from(text: Variant) -> Image:
	if not text is String or text.length() > 60000 or not text.begins_with("iVBORw0KGgo"):
		return null
	var ink := Image.new()
	if ink.load_png_from_buffer(Marshalls.base64_to_raw(text)) != OK or ink.get_size() != CanvasBoard.PIXELS:
		return null
	ink.convert(Image.FORMAT_RGBAF)
	return ink


# --- Finished ------------------------------------------------------------------------------

func finish() -> Dictionary:
	var was := doing
	var item := _built() if was == "build" else _drawn()
	doing = ""
	choose(color)
	if _base:
		_base.queue_free()
		_base = null
		_ghost = null
	if was == "draw":
		board.queue_free()
		board = null
		var player: Player = main.player
		player.seated = false
		player.body.visible = true
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(player.camera, "transform", _eyes_were, 0.4)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if item.is_empty():
		return item
	main.world.reserve(item)
	main.world.keep(item, main.world.spawn(item))
	made.emit(item)
	return item


func _built() -> Dictionary:
	if bricks.is_empty():
		return {}
	var row := cells_of(bricks)
	var recipe := Design.settled(row[0], "your thing", PAINTS)
	if recipe.is_empty():
		return {}
	recipe.exact = true
	var at: Vector2 = Vector2(_base.position.x, _base.position.z) + row[1]
	return FRESH.duplicate().merged({"type": "piece", "at": [at.x, at.y], "placed": 99999, "podium": 0.0, "seed": 7, "recipe": recipe, "colors": PAINTS.duplicate()}, true)


func _drawn() -> Dictionary:
	var used := _ink.get_used_rect()
	if used.size.x < 6 or used.size.y < 6:
		return {}
	var on_paper := Image.create_empty(CanvasBoard.PIXELS.x, CanvasBoard.PIXELS.y, false, Image.FORMAT_RGBAF)
	on_paper.fill(CanvasBoard.PAPERS[0])
	on_paper.blend_rect(_ink, Rect2i(Vector2i.ZERO, CanvasBoard.PIXELS), Vector2i.ZERO)
	var recipe := Pixels.recipe_from(on_paper.get_region(used.grow(3).intersection(Rect2i(Vector2i.ZERO, CanvasBoard.PIXELS))), "your drawing")
	if recipe.is_empty() or World.design_of(recipe).problem != "":
		return {}
	return FRESH.duplicate().merged({"type": "drawing", "at": [board.position.x, board.position.z], "turn": World.turn_toward(Vector2(board.position.x, board.position.z), Vector2(main.player.position.x, main.player.position.z)),
			"paper": 0, "seed": 7, "recipe": recipe, "colors": recipe.colors, "picture": picture_text(_ink)}, true)


## Only what you made yourself.
func take_away(item: Dictionary) -> bool:
	if item.is_empty() or World.maker_of(item) != "you":
		return false
	main.world.forget(item)
	return true


# --- Answering -----------------------------------------------------------------------------

var _shown := {}                 # wish -> how long you could see it, in seconds

## A wish of theirs that needs your word first, see creator.gd. After a while it only waits in the menu.
func _petition() -> Dictionary:
	for a: Dictionary in main.world.creator.waiting("waiting"):
		if _shown.get(int(a.id), 0.0) < 40.0:
			return a
	return {}


func _asked() -> String:
	if _field.visible or doing == "draw":
		return ""
	if main.world.abilities.run_of("you"):
		return "W A S D   steer            G   enough"
	if main.world.abilities.guest_run("you"):
		return "G   enough"
	if question.is_empty() and main.world.abilities.room_for_you():
		return "G   join in"
	if question.is_empty():
		var a := _petition()
		return "The %s wants to try %s, and it can't be done here yet.\nY   ask the creator            N   no" % [Creator.names(a.by).trim_prefix("the "), a.doing] if not a.is_empty() else ""
	match question.kind:
		"yes": return "Y   yes            N   no"
		"pick":
			var out := PackedStringArray()
			for i in question.options.size():
				out.append("%d   %s" % [i + 1, question.options[i]])
			return "            ".join(out)
		"word": return "Enter   say a word            N   no"
		"file": return "drop a file on the window            N   no"
	return ""


func _answer_key(key: int) -> bool:
	if doing == "draw":
		return false
	if question.is_empty():
		var a := _petition()
		if a.is_empty() or not key in [KEY_Y, KEY_N]:
			return false
		if key == KEY_N:
			main.world.creator.decline(a)
			return true
		main.world.creator.approve(a)
		if not main.world.creator.is_linked():
			main.show_menu(true)
			main.panel.turn_to("creator")
		return true
	if key == KEY_N and question.kind != "pick":
		answer(false)
	elif key == KEY_Y and question.kind == "yes":
		answer(true)
	elif question.kind == "pick" and key >= KEY_1 and key < KEY_1 + question.options.size():
		answer(key - KEY_1)
	elif question.kind == "word" and key in [KEY_ENTER, KEY_KP_ENTER]:
		_field.text = ""
		_field.visible = true
		main.player.seated = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_field.grab_focus.call_deferred()
	else:
		return false
	return true


func _typed(text: String) -> void:
	_field.visible = false
	_field.release_focus()
	main.player.seated = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var word := clean_word(text)
	if word != "":
		answer(word)
	elif text.strip_edges() == "":
		answer(false)


## A word it can use: only letters, and nothing that has no place here.
static func clean_word(text: String) -> String:
	var word := Gate.plain(text).strip_edges().to_lower()
	word = RegEx.create_from_string("[^a-z' -]").sub(word, "", true).strip_edges().left(24)
	return word if word.length() > 1 and Gate.kind_words(word) else ""


func ask(who: WithYou, q: Dictionary) -> bool:
	if not question.is_empty() or doing == "draw":
		return false
	question = q
	asker = who
	return true


func answer(a: Variant) -> void:
	var who := asker
	var q := question
	question = {}
	asker = null
	if who:
		who.answered(q, a)


func stop_asking(who: WithYou) -> void:
	if asker != who:
		return
	question = {}
	asker = null
	if _field.visible: # you were too slow, and it left
		_typed("")
