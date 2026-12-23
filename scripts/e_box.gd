class_name EBox
extends CanvasLayer
## A small box with an E in it, on whatever you could do something with right now: pick up a thing, meet one of the
## animals, sit down at the computer, open the notebook. This is the only place that decides what E does.

const SIDE := 44.0
const CELLS := 12
const EDGE := 90.0              # it stays this far from the edges of the screen

var now := {}                   # {"kind", "at", "then"}, or nothing
var _box: SoftUi.Block
var _pop := 0.0
var _where := Vector2.ZERO
var _line: Array[ColorRect] = [] # how far something of yours has come
var _says: Label
var _down := false              # your finger is on it
var _doing := {}                # the site you're building at. You may look around while you do
var is_held := func() -> bool: return Input.is_physical_key_pressed(KEY_E) # the checks have no fingers

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 2
	process_priority = 60
	_box = SoftUi.Block.new(Vector2.ONE * SIDE, ["4c63a8", "7a5aac", "3f8aa8"], 4.0)
	_box.pivot_offset = Vector2.ONE * SIDE * 0.5
	_box.light_up(1.0)
	_box.there = 1.0
	add_child(_box)
	var l := SoftUi.label(_box, 20, 1.0)
	l.text = "E"
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for i in CELLS:
		var c := ColorRect.new()
		c.size = Vector2(10, 10)
		c.position = Vector2((SIDE - CELLS * 13.0 + 3.0) * 0.5 + i * 13.0, SIDE + 10.0)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(c)
		_line.append(c)
	_says = SoftUi.label(_box, 20, 0.95)
	_says.text = "hold"
	_says.position = Vector2(SIDE * 0.5 - 60.0, -32.0)
	_says.custom_minimum_size = Vector2(120, 0)


func look() -> Dictionary:
	var journal: Node = main.get_node("Journal")
	if journal._open or not main.carrying.is_free():
		return {}
	var eye: Camera3D = main.player.camera
	for m: CatMind in main.world.minds():
		if not m._with_you.holds_out().is_empty(): # a present, right in front of you
			var at: Vector3 = m._hold.node.global_position + Vector3(0, 0.25, 0)
			if eye.global_position.distance_to(at) < 4.0 and (-eye.global_basis.z).dot((at - eye.global_position).normalized()) > 0.8:
				return {"kind": "gift", "at": at, "then": func() -> void: main.carrying.take_from(m)}
	var over: Dictionary = main.hands._over
	if not over.is_empty():
		var who: CatMind = over.who
		return {"kind": "animal", "at": who.cat.global_position + Vector3(0, 2.0, 0), "then": func() -> void: main.wheel.open(who)}
	var item: Dictionary = main.carrying.aimed()
	if World.is_handy(item):
		return {"kind": "thing", "at": World.middle_of(item), "then": func() -> void: main.carrying.pick_up(item)}
	var out: Dictionary = _at_the_printer(eye)
	if not out.is_empty():
		return out
	var target: Dictionary = journal._target
	if target.has("computer") or target.has("notebook"):
		return {"kind": "place", "at": target.get("spot", Vector3.INF), "then": journal.open}
	var site: Dictionary = main.world.sites.aimed(eye.global_position, -eye.global_basis.z)
	if not site.is_empty():
		return {"kind": "site", "at": site.at, "then": func() -> void: start(site), "site": site}
	return {}


## Something lies in it for you. Or you want something to.
func _at_the_printer(eye: Camera3D) -> Dictionary:
	var printer: Printer = main.world.printer
	var at := printer.tray_at()
	if eye.global_position.distance_to(at) > 3.0 or (-eye.global_basis.z).dot((at - eye.global_position).normalized()) < 0.86:
		return {}
	return {"kind": "printer", "at": at + Vector3(0, 0.35, 0), "then": func() -> void:
		if printer.tray.is_empty():
			if printer.queue.is_empty():
				main.get_node("Journal").sit_down(0, "printer")
			return
		var from := printer.top()
		var item := printer.tray[-1]
		if main.carrying.take_sheet(item, from):
			printer.take()
			main.carrying.tell("click where it should stand" if item.type == "plan" else "a picture for you", 3.5)}


## Your finger stays on it now.
func start(site: Dictionary) -> void:
	_down = true
	_doing = site


## As long as it does, it gets built.
func _keep_building(delta: float) -> void:
	var sites: YourSites = main.world.sites
	if not _down:
		return
	var eye: Vector3 = main.player.camera.global_position
	var area := sites.area_of(_doing)
	var there := Vector2(eye.x, eye.z).clamp(area.position, area.end)
	if not is_held.call() or not main.carrying.is_free() or there.distance_to(Vector2(eye.x, eye.z)) > YourSites.FAR + 2.0 or not sites.build(_doing, delta):
		_down = false
		_doing = {}
		sites.let_go()
		return
	# Both your hands are in it.
	var eyes: Transform3D = main.player.camera.global_transform
	var t := Time.get_ticks_msec() * 0.013
	for k in 2:
		var up := maxf(sin(t + k * PI), 0.0)
		main.player.body.reach(k, eyes * Vector3(-0.24 + 0.48 * k, -0.24 + 0.13 * up, -0.5 - 0.16 * up), eyes.basis * Basis.from_euler(Vector3(-0.35 + 0.5 * up, 0, 0)), 0.35, 18.0)


## False if there was nothing to do.
func press() -> bool:
	var what := look()
	if what.is_empty():
		return false
	what.then.call()
	return true


func _process(delta: float) -> void:
	var was: String = now.get("kind", "")
	_keep_building(delta)
	now = look() if main.world.abilities.run_of("you") == null else {}
	if _down: # wherever you look, it's about that one
		var middle: Vector2 = main.world.sites.area_of(_doing).get_center()
		now = {"kind": "site", "at": _doing.at if _doing.has("at") else Vector3(middle.x, 1.0, middle.y), "site": _doing, "then": func() -> void: pass}
	var site: Dictionary = now.get("site", {})
	var share: float = main.world.sites.share(site) if not site.is_empty() else 0.0
	_says.visible = not site.is_empty() and not _down
	for i in CELLS:
		_line[i].visible = not site.is_empty()
		_line[i].color = Color("e9f1ff") if share * CELLS > i + 0.02 else Color(0.16, 0.24, 0.45, 0.75)
	_pop = move_toward(_pop, 0.0 if now.is_empty() else 1.0, delta * 7.0)
	_box.visible = _pop > 0.0 and not main.panel.visible and not main.player.seated
	_box.scale = Vector2.ONE * (0.4 + 0.6 * _pop + 0.18 * sin(_pop * PI))
	_box.modulate.a = _pop
	if now.is_empty():
		return
	var eye: Camera3D = main.player.camera
	var wide := get_viewport().get_visible_rect().size
	var to := wide * 0.5
	if now.at.is_finite() and not eye.is_position_behind(now.at):
		to = eye.unproject_position(now.at)
	to = to.clamp(Vector2.ONE * EDGE, wide - Vector2(EDGE, EDGE + 60.0))
	_where = to if was != now.kind else _where.lerp(to, 1.0 - exp(-18.0 * delta))
	_box.position = (_where - Vector2.ONE * SIDE * 0.5).round()
