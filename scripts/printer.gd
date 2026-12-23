class_name Printer
extends Node3D
## The printer in one corner of the big computer. What you made up your mind about in there comes out of it as a sheet: a picture, or
## a building plan (see plan_sheet.gd). It lies in the tray until somebody takes it.

const MOST := 6                 # sheets, waiting and lying there
const LONG := 3.2               # seconds for one
const CORNER := PI * 0.25       # between the front and the right side
const SLOT := Vector3(0, 1.0, 3.16)
const TRAY := Vector3(0, 0.905, 3.42)
const LAMPS: Array[Color] = [Color("ff8fc4"), Color("ffd36b"), Color("7fe3c4"), Color("8fb4ff")]

var queue: Array[Dictionary] = []
var tray: Array[Dictionary] = []
var printed := 0
var last: Array[Dictionary] = [] # what came out lately, to have it once more. Not kept with the world

var _world: World
var _sheets: Array[Node3D] = []
var _coming: Node3D
var _t := 0.0
var _tick := 0.0
var _lamps: Array[MeshInstance3D] = []


func setup(world: World) -> void:
	_world = world
	if world.computer:
		position = world.computer.position
	rotation.y = CORNER
	for i in 4:
		_lamps.append(Buildings.Site.box(self, Vector3(-0.42 + i * 0.1, 1.29, 3.13), Vector3(0.06, 0.06, 0.03), LAMPS[i], 0.3, 0.9))


## False if there's no room for one more.
func add(item: Dictionary) -> bool:
	if queue.size() + tray.size() >= MOST:
		return false
	queue.append(item)
	last = last.filter(func(o: Dictionary) -> bool: return World.name_of(o) != World.name_of(item) or o.get("as", "") != item.get("as", ""))
	last.push_front(item.duplicate(true))
	last = last.slice(0, 5)
	return true


func is_full() -> bool:
	return queue.size() + tray.size() >= MOST


## Where one stands to take something out of it.
func front() -> Vector3:
	return transform * (TRAY + Vector3(0, 0, 0.9))


func tray_at() -> Vector3:
	return transform * (TRAY + Vector3(0, 0.1, 0))


func take() -> Dictionary:
	if tray.is_empty():
		return {}
	var item: Dictionary = tray.pop_back()
	var node: Node3D = _sheets.pop_back()
	node.queue_free()
	return item


## The top one, in the world.
func top() -> Transform3D:
	return _sheets[-1].global_transform if not _sheets.is_empty() and _sheets[-1].is_inside_tree() else Transform3D(Basis(), tray_at())


static func picture_of(item: Dictionary) -> Image:
	if item.type == "plan":
		return PlanSheet.drawn(item)
	var ink := YourHands.picture_from(item.get("picture"))
	return ink if ink else Sketch.picture_of(World.design_of(item.recipe), World.colors_of(item), 48, 40)


func _lay(item: Dictionary, at: int) -> void:
	var s := PlanSheet.sheet(picture_of(item), 0.6)
	add_child(s)
	s.rotation = Vector3(PI * 0.5 - 0.1, PI, 0) # face up, its top to the slot
	s.rotate_y(0.05 * sin(at * 4.0))
	s.position = TRAY + Vector3(0.012 * (at % 3), 0.02 + 0.012 * at, 0.28)
	_sheets.append(s)


func _process(delta: float) -> void:
	for i in _lamps.size():
		_lamps[i].set_instance_shader_parameter("lamp", (0.4 + 0.6 * float(int(_t * 9.0) % 4 == i)) if not queue.is_empty() else (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004) if not tray.is_empty() else 0.15))
	if queue.is_empty():
		return
	var at := to_global(SLOT)
	if _coming == null:
		_coming = PlanSheet.sheet(picture_of(queue[0]), 0.6)
		add_child(_coming)
		_t = 0.0
		_world.sounds.key(at, "enter", 0.9)
	_t += delta
	_tick -= delta
	if _tick <= 0.0: # back and forth, a line at a time
		_tick = 0.11
		_world.sounds.note(at, {"wood": 0.2, "bright": 0.9, "low": 0, "long": 0.05}, 12.0 + 3.0 * (int(_t / 0.11) % 4) + 5.0 * (int(_t / 0.88) % 2), 0.05, 0.16)
	var out := floorf(minf(_t / LONG, 1.0) * 24.0) / 24.0
	_coming.rotation = Vector3(PI * 0.5 - 0.1, PI, 0)
	_coming.position = SLOT.lerp(TRAY + Vector3(0, 0.1, 0.28), out) + Vector3(0, 0, -0.5 * (1.0 - out))
	if _t >= LONG:
		_coming.queue_free()
		_coming = null
		var item: Dictionary = queue.pop_front()
		tray.append(item)
		_lay(item, tray.size() - 1)
		printed += 1
		for k in 3:
			_world.sounds.note(at, {"wood": 0.4, "bright": 0.8, "low": 0, "long": 0.3}, [7, 12, 16][k], 0.3, 0.35)


# --- Saving -----------------------------------------------------------------------------------

func to_data() -> Array:
	return (tray + queue).map(func(i: Dictionary) -> Dictionary: return i.duplicate())


func from_data(d: Variant) -> void:
	for item: Variant in (d as Array).slice(0, MOST) if d is Array else []:
		if World.is_sound(item) and item.type in ["plan", "drawing"]:
			tray.append(item)
			_lay(item, tray.size() - 1)
