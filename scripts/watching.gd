class_name Watching
extends CanvasLayer
## F5: you aren't somebody who stands around any more, only a camera. It goes after one of the animals and keeps both
## it and whatever it is busy with in the picture. Turn it and zoom it as you like; when you let go, it takes care of
## itself again. While you watch, you aren't there: they don't see you, and they do what they do when they're alone.

const WAYS := ["follow", "close", "from above", "its eyes", "free"]
enum {FOLLOW, CLOSE, ABOVE, EYES, FREE}

const VIEW := 50.0
const LET_GO := 4.0             # seconds without your hand on it
const NEAREST := {FOLLOW: 6.2, CLOSE: 2.0, ABOVE: 8.0}
const ROOM := {FOLLOW: 1.32, CLOSE: 1.12} # how much further back it stands than it has to
const DOWN := {FOLLOW: [-0.46, -0.64], CLOSE: [-0.28, -0.46]} # always from a bit above, looking down on them
const FURTHEST := 22.0
const HIGHEST := 60.0
const LOOK_EVERY := 0.35        # how often it looks for a better place to stand
const BETTER := 0.24            # and how much better that has to be
const DESK := Vector2(0.16, -0.2) # at the computer: a little beside its back, over its head
const JUMPS := 14.0             # further than this it doesn't fly, it's just there

var on := false
var aside := 0.0                # how far to the right of the middle it keeps them, as a part of the distance
var way := FOLLOW
var who := "cat"

var _cam: Camera3D
var _middle := Vector3.ZERO     # what is in the middle of the picture
var _middle_speed := Vector3.ZERO
var _far := 6.0
var _far_speed := 0.0
var _yaw := 0.0
var _yaw_speed := 0.0
var _pitch := -0.46
var _pitch_speed := 0.0
var _goal := Vector2(0.0, -0.46) # yaw and pitch it wants to have
var _closer := 1.0              # your wheel
var _hand := 0.0                # seconds until it takes over again
var _look := 0.0
var _stays := 0.0               # how long it has stood where it is: the longer, the sooner it moves
var _seen_at := Vector3.INF     # what has to stay in view
var _seen_wide := 1.5
var _seen_keep := 1.3
var _opened := 0.0
var _turned := Vector2.ZERO     # through its eyes, you can look around a little
var _from := Transform3D.IDENTITY
var _from_view := VIEW
var _in := 1.0                  # 0 to 1: how far it has come from there
var _leaving := false
var _quick := 1.0               # how fast the free one flies
var _flies := Vector3.ZERO

var _badge: HBoxContainer
var _says: Label
var _keys: VBoxContainer
var _rows: Array[Dictionary] = []
var _bar: HBoxContainer
var _name: Label
var _ends: Array[SoftUi.Block] = []

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 6 # not through the filter: this is for reading
	process_priority = 90 # when everything has moved, and before the blocks are drawn
	_cam = Camera3D.new()
	_cam.name = "Watcher"
	_cam.near = 0.08
	_cam.far = 200.0
	_cam.fov = VIEW
	add_child(_cam)
	_badge = _row(self, Control.PRESET_BOTTOM_RIGHT, Vector2(-26, -26))
	_says = SoftUi.label(_badge, 20)
	_key(_badge, "F5", 52.0)
	_keys = VBoxContainer.new()
	_keys.add_theme_constant_override("separation", 6)
	_keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.position += Vector2(26, -26)
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_keys)
	for i in WAYS.size():
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_keys.add_child(line)
		var key := _key(line, str(i + 1), 34.0)
		var l := SoftUi.label(line, 20)
		l.text = WAYS[i]
		_rows.append({"key": key, "label": l})
	var bottom := _row(self, Control.PRESET_CENTER_BOTTOM, Vector2(0, -26))
	_bar = bottom
	_ends.append(_key(bottom, "<", 44.0))
	_name = SoftUi.label(bottom, 30)
	_name.custom_minimum_size.x = 190
	_ends.append(_key(bottom, ">", 44.0))
	_show_words()


static func _row(parent: Node, where: Control.LayoutPreset, off: Vector2) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.set_anchors_and_offsets_preset(where)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH if where == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.position += off
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row


static func _key(parent: Node, text: String, wide: float) -> SoftUi.Block:
	var tall := minf(wide, 44.0)
	var b := SoftUi.Block.new(Vector2(wide, tall), SoftUi.DIM, 4.0)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(b)
	var l := SoftUi.label(b, 20, 1.0)
	l.text = text
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return b


# --- In and out ----------------------------------------------------------------------------

func can_start() -> bool:
	var player: Player = main.player
	return not on and not player.seated and not player.carried and not main.world.away and not main.hands.is_busy() and not main.hands._field.visible \
			and not main.wheel.is_open() and not main.chat.is_open() and not main.panel.visible and main.world.abilities.run_of("you") == null


func start(at_once := false) -> bool:
	if not can_start():
		return false
	var player: Player = main.player
	var journal: Node = main.get_node("Journal")
	if journal._open:
		journal.close()
	main.hands.stop_petting()
	var eye := player.camera
	_from = eye.global_transform.orthonormalized()
	_from_view = eye.fov
	var world: World = main.world
	if _mind() == null:
		who = "cat"
	on = true
	_leaving = false
	world.you_were = player.position
	player.seated = true
	player.position = Vector3(5000, 0, 5000) # nobody is there
	player.body.visible = false
	_cam.cull_mask = eye.cull_mask
	_have(_cam)
	way = FOLLOW if way == FREE else way
	_begin_looking(at_once)
	_show_words()
	return true


func stop() -> void:
	if not on or _leaving:
		return
	var player: Player = main.player
	var world: World = main.world
	player.position = _free_spot(world.you_were)
	world.you_were = Vector3.INF
	world.watched_from = Vector3.INF
	_from = _cam.global_transform
	_from_view = _cam.fov
	_leaving = true
	_in = 0.0 if _from.origin.distance_to(player.camera.global_position) < JUMPS else 1.0
	_show_words()


func _is_back() -> void:
	var player: Player = main.player
	on = false
	_leaving = false
	_opened = 0.0
	RenderingServer.global_shader_parameter_set("look_through", Vector4.ZERO) # you see every wall again
	player.seated = false
	player.body.visible = true
	player.camera.cull_mask = _cam.cull_mask
	_have(player.camera)
	_show_words()


## The empty background hangs in front of whoever looks.
func _have(eye: Camera3D) -> void:
	main.backdrop.reparent(eye, false)
	eye.make_current()


## Where you stood, if nobody put something there in the meantime.
func _free_spot(at: Vector3) -> Vector3:
	var look := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.3
	look.shape = body
	look.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.95, 0))
	look.collision_mask = 5
	if main.get_world_3d().direct_space_state.intersect_shape(look, 1).is_empty():
		return at
	var free: Vector2 = main.world.ground.nearest_free(Vector2(at.x, at.z))
	return Vector3(free.x, 0, free.y) if free.is_finite() else at


func _mind() -> CatMind:
	for m: CatMind in main.world.minds():
		if m.whose == who:
			return m
	return null


## The other one.
func turn_to(step: int) -> void:
	var all: Array[CatMind] = main.world.minds()
	var at := all.find(_mind())
	var next := all[posmod(at + step, all.size())]
	if next.whose == who:
		return
	who = next.whose
	_from = _cam.global_transform
	_from_view = _cam.fov
	if way == FREE: # it goes there, and then you fly on from there
		var spot := _middle_of(next)
		_cam.global_position = spot - Basis.from_euler(Vector3(_pitch, _yaw, 0)) * Vector3.FORWARD * 6.0
		_cam.global_position.y = maxf(_cam.global_position.y, 0.6)
		_in = 1.0
	else:
		_begin_looking()
	_ends[0 if step < 0 else 1].vivid = 1.0
	_show_words()


func choose(which: int) -> void:
	if which < 0 or which >= WAYS.size() or which == way:
		return
	_from = _cam.global_transform
	_from_view = _cam.fov
	var was := way
	way = which
	if way == FREE:
		var turn := _cam.global_basis.get_euler()
		_yaw = turn.y
		_pitch = clampf(turn.x, -1.5, 1.5)
		_cam.global_transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, 0)), _cam.global_position)
		_in = 1.0
		_flies = Vector3.ZERO
	else:
		if was in [EYES, FREE]:
			var turn := _cam.global_basis.get_euler()
			_yaw = turn.y
		_begin_looking()
	_show_words()


## It starts from a good place right away, and only the way there is slow.
func _begin_looking(at_once := false) -> void:
	_hand = 0.0
	_closer = 1.0
	_turned = Vector2.ZERO
	_yaw_speed = 0.0
	_pitch_speed = 0.0
	_far_speed = 0.0
	_middle_speed = Vector3.ZERO
	var m := _mind()
	var seen := subject(m)
	_find_a_place(m, seen, true)
	_yaw = _goal.x
	_pitch = _goal.y
	var fit := fits(seen.points, Basis.from_euler(Vector3(_pitch, _yaw, 0)))
	_middle = fit.middle
	_far = _back_from(fit.far)
	_in = 1.0 if at_once or _from.origin.distance_to(_middle) > JUMPS else 0.0


# --- What it is about ----------------------------------------------------------------------

static func _middle_of(m: CatMind) -> Vector3:
	return m.cat.global_position + Vector3(0, 1.1, 0)


## {"points": what has to be in the picture, "thing": the box of what it's busy with or an empty one, "flat": it can
## only be seen from the front, "over": it needs room above its head}
func subject(m: CatMind) -> Dictionary:
	var cat: Node3D = m.cat
	var here := cat.global_position
	var ahead := -cat.global_basis.z
	var side := cat.global_basis.x
	var top := 2.0
	if way == FOLLOW and at_the_computer(m):
		return _at_work(m)
	if m.doing == "sleep":
		top = 1.2
	var over := m.with_pictures and (m.thought.visible or (m.words and not m.words.lines.is_empty()))
	var points := PackedVector3Array()
	if way == CLOSE:
		var head := here + Vector3(0, top * 0.72, 0) + ahead * 0.55
		for s: float in [-1.0, 1.0]:
			points.append(head + side * 0.5 * s + Vector3(0, 0.5, 0))
			points.append(head + side * 0.5 * s - Vector3(0, 0.45, 0))
		return {"points": points, "thing": AABB(), "flat": false}
	for s: float in [-1.0, 1.0]:
		points.append(here + side * 0.45 * s + ahead * 0.9)
		points.append(here + side * 0.45 * s - ahead * 0.9)
		points.append(here + side * 0.4 * s + ahead * 0.5 + Vector3(0, top, 0))
	if top > 1.5: # its tail, straight up
		points.append(here - ahead * 0.8 + Vector3(0, 2.95, 0))
	if over:
		var high := 3.5
		if m.words and not m.words.lines.is_empty(): # and for every line of it
			var line: Node3D = m.words.lines[0].node
			high = clampf(line.global_position.y - here.y + 0.35 * line.scale.y, 3.0, 5.0)
		points.append(here - ahead * 0.5 + Vector3(0, high, 0))
	var thing := busy_with(m)
	if thing.box.has_volume():
		for i in 8:
			points.append(thing.box.get_endpoint(i))
	return {"points": points, "thing": thing.box, "flat": thing.flat}


func at_the_computer(m: CatMind) -> bool:
	return m._seat >= 0 and m.doing in ["tap_up", "tap", "tap_down"]


## You stand behind it: its back, its paws on the keys, and the whole big screen above.
func _at_work(m: CatMind) -> Dictionary:
	var points := PackedVector3Array()
	var cat: Node3D = m.cat
	for s: float in [-1.0, 1.0]:
		points.append(cat.global_position + cat.global_basis.x * 0.7 * s + cat.global_basis.z * 0.9)
		points.append(cat.global_position + cat.global_basis.x * 0.6 * s + Vector3(0, 2.0, 0))
	points.append_array(main.world.computer.big_corners(m._seat))
	return {"points": points, "thing": busy_with(m).box, "flat": true, "seat": m._seat}


## The box around whatever it has its mind on, if that is close by.
func busy_with(m: CatMind) -> Dictionary:
	var out := {"box": AABB(), "flat": false}
	var world: World = main.world
	var here := m.cat.global_position
	if m._seat >= 0 and m.doing in ["tap_up", "tap", "tap_down"]:
		out.box = AABB(world.computer.face_of(m._seat), Vector3.ZERO).grow(0.55)
		out.flat = true
		return out
	var item := {}
	if m._node and is_instance_valid(m._node) and m._node.is_inside_tree() and m.doing in ["imagine", "go", "work", "draw", "admire", "floor", "hang"]:
		var at := m._node.global_position
		if at.distance_to(here) > 9.0:
			return out
		if m.job.get("type", "") == "piece":
			item = m.job
		else:
			out.box = AABB(at + Vector3(0, 0.1, 0), Vector3.ZERO).grow(0.6)
			out.flat = m.job.get("type", "") == "drawing"
			return out
	else:
		var look: Vector3 = m.cat.look_target
		if not look.is_finite() or look.distance_to(here) > 8.0:
			if m._play and is_instance_valid(m._play):
				look = m._play.global_position + Vector3(0, 0.5, 0)
			else:
				return out
		for other: CatMind in world.minds(): # it is about somebody
			if other != m and look.distance_to(_middle_of(other)) < 1.7:
				out.box = AABB(other.cat.global_position + Vector3(-0.7, 0, -0.7), Vector3(1.4, 2.0, 1.4))
				return out
		var near := INF
		for one: Dictionary in world.items_in(Rect2(look.x, look.z, 0, 0).grow(0.4)):
			var d := World.middle_of(one).distance_to(look)
			if d < near:
				near = d
				item = one
		if item.is_empty():
			out.box = AABB(look, Vector3.ZERO).grow(0.35)
			return out
	var area := World.area_of(item)
	var top: float = maxf(item.get("tall", 0.0), Stacking.size_of(item).y + item.get("podium", 0.0) if item.has("recipe") else 0.6)
	out.box = AABB(Vector3(area.position.x, item.get("up", 0.0), area.position.y), Vector3(area.size.x, minf(top, 6.0), area.size.y))
	if out.box.get_center().distance_to(here) > 11.0:
		out.box = AABB()
	return out


# --- Where to stand ------------------------------------------------------------------------

## The nearest place, looking this way, from which all of it is in the picture. More room is kept free at the bottom.
func fits(points: PackedVector3Array, turn: Basis) -> Dictionary:
	var wide := get_viewport().get_visible_rect().size
	var up := tan(deg_to_rad(VIEW) * 0.5)
	var right := up * maxf(wide.x / maxf(wide.y, 1.0), 0.6) * 0.8
	var over := up * 0.86
	var under := up * 0.68
	var back := turn.inverse()
	var a := Vector2(-INF, -INF)
	var b := Vector2(-INF, -INF)
	for p in points:
		var q := back * p
		a = a.max(Vector2(q.z + q.x / right, q.z + q.y / over))
		b = b.max(Vector2(q.z - q.x / right, q.z - q.y / under))
	var x := right * (a.x - b.x) * 0.5
	var y := (a.y - b.y) / (1.0 / over + 1.0 / under)
	var eye := maxf((a.x + b.x) * 0.5, a.y - y / over)
	var depth := 0.0
	for p in points:
		depth += (back * p).z / points.size()
	return {"middle": turn * Vector3(x, y, depth), "far": maxf(eye - depth, 0.5)}


func _back_from(far: float) -> float:
	return clampf(far * ROOM.get(way, 1.0), NEAREST.get(way, 1.0), FURTHEST)


## How much of it you'd see from there, and how well. About 0 to 1.
func how_good(m: CatMind, seen: Dictionary, yaw: float, pitch: float) -> float:
	var turn := Basis.from_euler(Vector3(pitch, yaw, 0))
	var fit := fits(seen.points, turn)
	var eye: Vector3 = fit.middle + turn.z * _back_from(fit.far) * _closer
	if eye.y < 0.35:
		return -1.0
	var good := 0.0
	var head := m.cat.global_position + Vector3(0, 1.5 if m.doing != "sleep" else 0.8, 0) - m.cat.global_basis.z * 0.5
	good += 0.55 if _is_clear(head, eye, seen.thing) else 0.25 # one can look through, but nothing in between is better
	var to_eye := Vector2(eye.x - head.x, eye.z - head.z).normalized()
	var faces := Vector2(-m.cat.global_basis.z.x, -m.cat.global_basis.z.z).normalized()
	if seen.thing.has_volume():
		var middle: Vector3 = seen.thing.get_center()
		good += 0.3 if _is_clear(middle, eye, seen.thing) else 0.0
		var to_it := Vector2(middle.x - head.x, middle.z - head.z)
		if to_it.length() > 0.2:
			# From the side you see both. What is flat, you see over its shoulder.
			var angle := absf(to_eye.angle_to(to_it.normalized()))
			good += 0.5 * (1.0 - absf(angle - (2.45 if seen.flat else 1.25)) / PI)
		if stands_before(m, middle, eye):
			good -= 0.35
	else:
		good += 0.3
		if m._walking: # beside it, a little behind
			good += 0.2 * (1.0 - absf(absf(to_eye.angle_to(faces)) - 1.9) / PI)
		else:
			good += 0.3 * (1.0 - absf(absf(to_eye.angle_to(faces)) - 0.6) / PI)
	good -= 0.1 * absf(pitch - DOWN.get(way, [pitch])[0])
	return good


## Is its own back between you and what it does?
static func stands_before(m: CatMind, thing: Vector3, eye: Vector3) -> bool:
	for along: float in [-0.5, 0.0, 0.5]:
		var at := m.cat.global_position - m.cat.global_basis.z * along + Vector3(0, 1.0 + 0.3 * maxf(along, 0.0), 0)
		var on := Geometry3D.get_closest_point_to_segment(at, eye, thing)
		if on.distance_to(at) < 0.62 and on.distance_to(thing) > 0.3:
			return true
	return false


## Is there nothing in between? The thing itself doesn't count.
func _is_clear(from: Vector3, eye: Vector3, thing: AABB) -> bool:
	var look := PhysicsRayQueryParameters3D.create(from, eye, 1)
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(look)
	if hit.is_empty():
		return true
	return thing.has_volume() and thing.grow(0.25).has_point(from) and thing.grow(0.25).has_point(hit.position) and main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, hit.position, 1)).get("position", eye).distance_to(hit.position) < 1.5


func _find_a_place(m: CatMind, seen: Dictionary, fresh := false) -> void:
	if seen.has("seat"):
		_goal = Vector2(_yaw + angle_difference(_yaw, seen.seat * PI * 0.5 + DESK.x), DESK.y)
		_stays = 0.0
		return
	if way == ABOVE:
		_goal = Vector2(_yaw if not fresh else roundf(_yaw / (PI * 0.5)) * PI * 0.5, -1.25)
		return
	var now := -1.0 if fresh else how_good(m, seen, _yaw, _pitch)
	var best := now
	var to := Vector2(_yaw, _pitch)
	for i in 16:
		for pitch: float in DOWN.get(way, DOWN[FOLLOW]):
			var yaw := i * TAU / 16.0
			var good := how_good(m, seen, yaw, pitch) - 0.12 * absf(angle_difference(_yaw, yaw)) / PI
			if good > best:
				best = good
				to = Vector2(yaw, pitch)
	if fresh or best > now + 0.07 + BETTER * exp(-_stays / 5.0):
		_stays = 0.0
		_goal = Vector2(_yaw + angle_difference(_yaw, to.x), to.y)


## Goes there without a jolt, and arrives without going past it.
static func spring(at: float, speed: float, goal: float, long: float, delta: float) -> Vector2:
	var w := 2.0 / long
	var x := w * delta
	var fade := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var off := at - goal
	var push := (speed + w * off) * delta
	return Vector2(goal + (off + push) * fade, (speed - w * push) * fade)


func _process(delta: float) -> void:
	var shown: bool = not main.panel.visible and not main.world.away and (on or not main.player.seated)
	visible = shown
	if not on:
		return
	delta = minf(delta, 0.1)
	if _leaving:
		_in = minf(_in + delta / 0.5, 1.0)
		_open_the_view(_mind(), delta)
		_put(main.player.camera.global_transform, main.player.VIEW)
		if _in >= 1.0:
			_is_back()
		return
	var m := _mind()
	if m == null:
		who = "cat"
		m = _mind()
	_in = minf(_in + delta / 0.7, 1.0)
	_steer(delta)
	match way:
		FREE: pass
		EYES: _put(_through_its_eyes(m, delta), 70.0)
		_: _put(_follow(m, delta), VIEW)
	main.world.watched_from = _cam.global_position
	_open_the_view(m, delta)


## Whatever stands between the camera and the one it follows lets you look through. seen_at, opened: where, and how much.
func _open_the_view(m: CatMind, delta: float) -> void:
	var want := 1.0 if m and on and not _leaving and way in [FOLLOW, CLOSE, ABOVE] else 0.0
	_opened = move_toward(_opened, want, delta * 1.8)
	if m:
		var at := _middle_of(m)
		var wide := 1.5
		var keep := 1.3
		var thing: AABB = subject(m).thing
		if thing.has_volume() and way != CLOSE: # and what it's busy with
			var to := thing.get_center().lerp(at, 0.5)
			wide = clampf(at.distance_to(thing.get_center()) * 0.5 + 1.2, 1.5, 3.0)
			keep = maxf(keep, 0.5 * thing.size.length() + 0.5 * at.distance_to(thing.get_center()) + 0.3)
			at = to
		if way == FOLLOW and at_the_computer(m): # the big screen, too
			at = _middle_of(m) + Vector3(0, 2.2, 0)
			wide = 4.2
			keep = 1.3
		if way == ABOVE: # the whole room
			wide = 4.6
		var near := 1.0 - exp(-4.0 * delta)
		_seen_at = _seen_at.lerp(at, near) if _seen_at.is_finite() and _seen_at.distance_to(at) < 12.0 else at
		_seen_wide = lerpf(_seen_wide, wide, near)
		_seen_keep = lerpf(_seen_keep, keep, near)
	var t := smoothstep(0.0, 1.0, _opened)
	RenderingServer.global_shader_parameter_set("look_through", Vector4(_seen_at.x, _seen_at.y, _seen_at.z, t) if t > 0.0 else Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("look_size", _seen_wide)
	RenderingServer.global_shader_parameter_set("look_keep", _seen_keep)


func _put(to: Transform3D, view: float) -> void:
	var t := smoothstep(0.0, 1.0, _in)
	_cam.global_transform = _from.interpolate_with(to.orthonormalized(), t) if t < 1.0 else to.orthonormalized()
	_cam.fov = lerpf(_from_view, view, t)


func _follow(m: CatMind, delta: float) -> Transform3D:
	var seen := subject(m)
	_look -= delta
	if _hand > 0.0:
		_hand -= delta
		_goal = Vector2(_yaw, _pitch)
		_yaw_speed = 0.0
		_pitch_speed = 0.0
	else:
		_closer = lerpf(_closer, maxf(_closer, 1.0), 1.0 - exp(-1.2 * delta)) # further away it may stay
		_stays += delta
		if _look <= 0.0:
			_look = LOOK_EVERY
			_find_a_place(m, seen)
		var y := spring(_yaw, _yaw_speed, _goal.x, 0.9, delta)
		_yaw = y.x
		_yaw_speed = y.y
		var p := spring(_pitch, _pitch_speed, _goal.y, 0.9, delta)
		_pitch = p.x
		_pitch_speed = p.y
	var turn := Basis.from_euler(Vector3(_pitch, _yaw, 0))
	var fit := fits(seen.points, turn)
	for i in 3:
		var s := spring(_middle[i], _middle_speed[i], fit.middle[i], 0.45, delta)
		_middle[i] = s.x
		_middle_speed[i] = s.y
	var d := spring(_far, _far_speed, _back_from(fit.far), 0.7, delta)
	_far = d.x
	_far_speed = d.y
	# Walls and roofs in between open up by themselves, see in_the_way() in look.gdshaderinc. Only never under the floor.
	var eye := _middle + turn.z * _far * _closer
	eye -= turn.x * aside * _far * _closer * 1.2
	eye.y = maxf(eye.y, 0.3)
	return Transform3D(turn, eye)


func _through_its_eyes(m: CatMind, delta: float) -> Transform3D:
	_hand = maxf(_hand - delta, 0.0)
	if _hand <= 0.0:
		_turned = _turned.lerp(Vector2.ZERO, 1.0 - exp(-2.0 * delta))
	var head: Node3D = m.cat._head
	var at := head.global_position - m.cat.global_basis.z.normalized() * (0.62 if m.whose == "cat" else 0.98) + Vector3(0, 0.25, 0)
	var along := -m.cat.global_basis.z
	var look: Vector3 = m.cat.look_target
	if look.is_finite() and look.distance_to(at) > 0.4 and look.distance_to(at) < 30.0 and (look - at).normalized().dot(along) > -0.2:
		along = (look - at).normalized()
	var yaw := atan2(-along.x, -along.z)
	var pitch := clampf(asin(clampf(along.y, -1.0, 1.0)), -1.0, 0.8)
	_yaw = lerp_angle(_yaw, yaw, 1.0 - exp(-5.0 * delta))
	_pitch = lerpf(_pitch, pitch, 1.0 - exp(-5.0 * delta))
	return Transform3D(Basis.from_euler(Vector3(clampf(_pitch + _turned.y, -1.4, 1.4), _yaw + _turned.x, 0)), at)


# --- Your hand on it -----------------------------------------------------------------------

func _down(code: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(code) else 0.0


## The letters do what the mouse does, too. The free one flies with them.
func _steer(delta: float) -> void:
	if main.panel.visible:
		return
	var x := _down(KEY_D) - _down(KEY_A)
	var y := _down(KEY_W) - _down(KEY_S)
	if way != FREE:
		if x != 0.0:
			turn(Vector2(-x * 1.6 * delta, 0.0))
		if y != 0.0:
			zoom(exp(-y * 1.1 * delta))
		return
	var up := maxf(_down(KEY_SPACE), _down(KEY_E)) - maxf(_down(KEY_CTRL), _down(KEY_Q))
	var want := _cam.global_basis * Vector3(x, 0, -y) + Vector3(0, up, 0)
	want = want.limit_length() * 5.0 * _quick * (3.0 if _down(KEY_SHIFT) > 0.0 else 1.0)
	_flies = _flies.lerp(want, 1.0 - exp(-7.0 * delta))
	var at := _cam.global_position + _flies * delta
	var reach: float = main.world.ground.extent + 30.0
	_cam.global_position = Vector3(clampf(at.x, -reach, reach), clampf(at.y, 0.3, HIGHEST), clampf(at.z, -reach, reach))
	_cam.fov = lerpf(_cam.fov, 58.0, 1.0 - exp(-4.0 * delta))


func turn(by: Vector2) -> void:
	_hand = LET_GO
	match way:
		FREE:
			_yaw += by.x
			_pitch = clampf(_pitch + by.y, -1.5, 1.5)
			_cam.global_basis = Basis.from_euler(Vector3(_pitch, _yaw, 0))
		EYES:
			_turned = (_turned + by).clamp(Vector2(-1.9, -1.0), Vector2(1.9, 1.0))
		_:
			_yaw += by.x
			_pitch = clampf(_pitch + by.y, -1.45, 0.25)


func zoom(by: float) -> void:
	if way == FREE:
		_quick = clampf(_quick / by, 0.2, 5.0)
	elif way != EYES:
		_hand = LET_GO
		_closer = clampf(_closer * by, 0.3, 3.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F5:
		if on:
			stop()
		else:
			start()
		get_viewport().set_input_as_handled()
		return
	if not on or _leaving or main.panel.visible:
		return
	var used := true
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(-event.relative * Player.LOOK_SPEED * main.player.look_speed)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom(0.88)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom(1.0 / 0.88)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: choose(event.physical_keycode - KEY_1)
			KEY_LEFT, KEY_COMMA: turn_to(-1)
			KEY_RIGHT, KEY_PERIOD: turn_to(1)
			_: used = false
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


# --- What is written there -----------------------------------------------------------------

func _show_words() -> void:
	var now := on and not _leaving
	_says.text = "camera" if now else "player"
	_keys.visible = now
	_bar.visible = now
	_name.text = who
	for i in _rows.size():
		_rows[i].key.light_up(1.0 if i == way else 0.0)
		_rows[i].label.modulate.a = 1.0 if i == way else 0.75
	for end in _ends:
		end.modulate.a = 1.0 if main.world.friend else 0.35


## Kept while a new version comes in, so you go on watching.
func to_data() -> Dictionary:
	return {"who": who, "way": FOLLOW if way == FREE else way} if on and not _leaving else {}


func from_data(d: Variant) -> void:
	if not d is Dictionary or not d.get("who") is String or not (d.get("way") is float or d.get("way") is int):
		return
	who = "raccoon" if d.who == "raccoon" else "cat"
	way = clampi(int(d.way), 0, EYES)
	start(true)
