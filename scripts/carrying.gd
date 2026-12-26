class_name Carrying
extends CanvasLayer
## What you carry: five places, one of them in your hand. Finished things that aren't too big can be picked up (they
## get small when you do), put down somewhere else, thrown, or given to somebody. See World.is_handy().

const REACH := 3.3
const FULL := 0.9               # seconds you hold the button for the furthest throw
const FAR := 5.0                # how far away from you something can be put
const SHOWN := 0.25             # metres, the longest side of what is in your hand

var chosen := 0
var loose: Array[Dictionary] = [] # what flies: {"item", "body", "age", "still"}

var plan := {}                  # where it would stand now: {"spot", "turn", "ok"}, and "on" and "up" if that is on top of something. Or nothing
var turned := 0                 # quarter turns, with R

var _holo: MeshInstance3D       # and what that looks like
var _holo_of := {}
var _big: MultiMeshInstance3D   # the same for a building plan of something you can walk around in
var _checked := {}              # the last place looked at, and since when
var _held: Node3D               # what you see in your hand
var _held_item := {}
var _in := 0.0                  # 0 to 1: how far it has come up into your view
var _flights: Array[Dictionary] = []
var _to_hand := {}              # the flight that ends in your hand
var _charge := -1.0
var _throw := 0.0               # your arm, after a throw
var _slots: Array[SoftUi.Block] = []
var _icons: Array[TextureRect] = []
var _shown_in: Array = [{}, {}, {}, {}, {}]
var _hint: Label
var _hint_left := 0.0
var _dot: ColorRect
var _bright := 0.0

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 2
	process_priority = 40
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.position.y -= 18
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	for i in World.POCKETS:
		var slot := SoftUi.Block.new(Vector2(64, 64))
		row.add_child(slot)
		var icon := TextureRect.new()
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.position = Vector2(8, 8)
		icon.size = Vector2(48, 48)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		var number := SoftUi.label(slot, 20, 0.45)
		number.text = str(i + 1)
		number.position = Vector2(9, 5)
		_slots.append(slot)
		_icons.append(icon)
	_hint = SoftUi.label(self)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.position.y -= 158
	_dot = ColorRect.new()
	_dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dot)
	var ground := StaticBody3D.new() # so that nothing you throw falls out of the world
	ground.collision_layer = Play.LAYER
	ground.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	main.world.add_child(ground)


func held() -> Dictionary:
	return main.world.pocket[chosen]


func is_free() -> bool:
	return not main.panel.visible and not main.player.seated and not main.hands.is_busy() and not main.world.away and not main.wheel.is_open() \
			and not main.chat.is_open() and not main.get_node("Journal")._open and main.hands._pet == null and main.world.abilities.run_of("you") == null and not main.player.carried


## The thing in the middle of your view, if it's close enough. Nothing, if it's none of those that can be carried.
func aimed(reach := REACH) -> Dictionary:
	var eye: Camera3D = main.player.camera
	var from := eye.global_position
	var along := -eye.global_basis.z
	var best := {}
	var near := reach
	for item: Dictionary in main.world.items_in(Rect2(from.x, from.z, 0, 0).grow(reach + 0.5)):
		var area := World.area_of(item)
		var hit: Variant = AABB(Vector3(area.position.x, item.get("up", 0.0), area.position.y), Vector3(area.size.x, item.tall if item.type == "piece" else Stacking.size_of(item).y, area.size.y)).grow(0.04).intersects_ray(from, along)
		if hit is Vector3 and from.distance_to(hit) < near:
			near = from.distance_to(hit)
			best = item
	if not best.is_empty(): # not through a wall
		var look := PhysicsRayQueryParameters3D.create(from, from + along * maxf(near - 0.05, 0.01), 1)
		if not main.get_world_3d().direct_space_state.intersect_ray(look).is_empty():
			return {}
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not is_free():
		_charge = -1.0
		return
	var used := true
	if event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP when event.pressed: choose(chosen - 1)
			MOUSE_BUTTON_WHEEL_DOWN when event.pressed: choose(chosen + 1)
			MOUSE_BUTTON_LEFT when event.pressed:
				used = not held().is_empty() and not plan.is_empty()
				var why: String = plan.get("why", "")
				if used and not put_down():
					main.world.sounds.step(main.player.position, 0.35, 0.5)
					if why != "":
						tell(why)
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					_charge = 0.0 if not held().is_empty() and _to_hand.is_empty() else -1.0
				elif _charge >= 0.0:
					var far := _charge
					_charge = -1.0
					if far >= 0.28:
						throw(minf(far / FULL, 1.0))
			_: used = false
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode >= KEY_1 and event.physical_keycode < KEY_1 + World.POCKETS \
			and main.hands.question.get("kind", "") != "pick" and main.get_node("Journal").about_you() == null:
		choose(event.physical_keycode - KEY_1)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R and not held().is_empty():
		turned = posmod(turned + 1, 4)
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_charge = -1.0


func choose(which: int) -> void:
	which = posmod(which, World.POCKETS)
	_bright = 2.5
	if which != chosen:
		chosen = which
		if not _to_hand.is_empty():
			_land(_to_hand)
		main.world.sounds.step(main.player.position, 0.25, 0.9)


func tell(text: String, seconds := 2.2) -> void:
	_hint.text = text
	_hint_left = seconds


# --- Picking up ------------------------------------------------------------------------------

func pick_up(item: Dictionary) -> bool:
	if item.is_empty():
		return false
	var world: World = main.world
	if not World.is_handy(item):
		tell("that belongs right there" if item.type == "furniture" else ("too big to carry" if not item.has("unfinished") and not item.has("making") else "it isn't finished"))
		return true
	if world.is_in_use(item):
		tell("somebody is busy with it")
		return true
	var place := chosen
	if not world.pocket[place].is_empty():
		place = world.pocket.find_custom(func(p: Dictionary) -> bool: return p.is_empty())
	if place < 0:
		tell("your hands are full")
		return true
	for f: Dictionary in _flights.duplicate(): # you take it again before it even stood
		if f.has("item") and is_same(f.item, item):
			_flights = _flights.filter(func(o: Dictionary) -> bool: return not is_same(o, f))
			f.node.queue_free()
	for m in world.minds():
		m.sharing.you_took(item)
	var node := world.tiles.node_of(item)
	var from := node.global_transform if node else World.rest_of(item)
	var left := world.pocket_it(item, place)
	if left:
		left.queue_free()
	chosen = place
	_bright = 3.0
	world.sounds.cube(from.origin)
	_take_in_hand(from)
	return true


## One of them holds something out to you.
func take_from(who: CatMind) -> bool:
	if who._with_you.holds_out().is_empty():
		return false
	var world: World = main.world
	var place := chosen if world.pocket[chosen].is_empty() else world.pocket.find_custom(func(p: Dictionary) -> bool: return p.is_empty())
	if place < 0:
		tell("your hands are full")
		return true
	var node: Node3D = who._hold.node
	var item := who._with_you.taken()
	var from := node.global_transform
	item.at = [node.position.x, node.position.z]
	world.pocket_it(item, place)
	node.queue_free()
	chosen = place
	_bright = 3.0
	world.sounds.cube(from.origin)
	_take_in_hand(from)
	return true


## A sheet from the printer. from: where it lay.
func take_sheet(item: Dictionary, from: Transform3D) -> bool:
	var place := chosen
	if not held().is_empty():
		place = main.world.pocket.find_custom(func(p: Dictionary) -> bool: return p.is_empty())
	if place < 0:
		tell("your hands are full")
		return false
	if not item.has("id"):
		item.id = -9
	main.world.pocket[place] = item
	chosen = place
	_bright = 3.0
	_take_in_hand(from)
	return true


func _look_of(item: Dictionary) -> Node3D:
	if item.type == "plan":
		var sheet := PlanSheet.sheet(PlanSheet.drawn(item))
		main.world.add_child(sheet)
		return sheet
	if item.type != "piece":
		var node: Node3D = main.world.spawn(item)
		for body in node.find_children("*", "CollisionObject3D", true, false):
			body.collision_layer = 0
		node.remove_from_group("solids") # nobody has to walk around it
		return node
	var design := World.design_of(item.recipe)
	var piece := VoxelPiece.new(design, World.colors_of(item), int(item.seed))
	piece.placed = design.order.size()
	piece._body.collision_layer = 0
	piece._body.collision_mask = 0
	main.world.add_child(piece)
	return piece


static func small(item: Dictionary) -> float:
	if item.type == "plan":
		return 0.55
	var s := Stacking.size_of(item)
	return SHOWN / maxf(s.x, maxf(s.y, s.z))


func _take_in_hand(from := Transform3D()) -> void:
	if _held:
		_held.queue_free()
	_let_go()
	_held_item = held()
	if _held_item.is_empty():
		return
	_held = _look_of(_held_item)
	_in = 0.0
	if from != Transform3D():
		_in = 1.0
		_to_hand = {"node": _held, "from": from, "t": 0.0, "long": 0.42}
		_held.global_transform = from
		_flights.append(_to_hand)


## You may put something down in the same moment in which you took it out.
func _have_it_in_hand() -> void:
	if not is_same(_held_item, held()):
		_take_in_hand()


## It's out of your hand, also if it never quite got there.
func _let_go() -> void:
	_flights = _flights.filter(func(f: Dictionary) -> bool: return not is_same(f, _to_hand))
	_to_hand = {}
	_held = null
	_held_item = {}


## Where it lies in your hand.
func _in_hand() -> Transform3D:
	var palm: Transform3D = main.player.body.hand(1)
	var eyes: Basis = main.player.body.eyes().basis
	var by := small(_held_item)
	return Transform3D(eyes * Basis.from_euler(Vector3(0.12, 2.75, 0)) * Basis.from_scale(Vector3.ONE * by), palm.origin + eyes * Vector3(0.0, 0.028, -0.055))


# --- Putting down, throwing, giving ------------------------------------------------------------

## Where what you hold would stand, if you look at the ground somewhere near you.
func planned() -> Dictionary:
	var item := held()
	var eye: Camera3D = main.player.camera
	var along := -eye.global_basis.z
	if item.is_empty() or not is_free():
		return {}
	if item.type == "plan" and item.has("next"):
		return _planned_big(item, eye.global_position, along)
	var sheet := item
	if item.type == "plan": # what it will be is what needs the room
		item = PlanSheet.target_of(item)
	var up_there := {} if sheet.type == "plan" else _planned_on_top(item, eye.global_position, along)
	if not up_there.is_empty():
		return up_there
	var high := {} if sheet.type == "plan" else _planned_on_a_way(item, eye.global_position, along)
	if not high.is_empty():
		return high
	if along.y > -0.1 or eye.global_position.y > 6.0:
		return {}
	var you := Vector2(eye.global_position.x, eye.global_position.z)
	var flat := Vector2(along.x, along.z)
	var size := World.size_of(item)
	var ahead := clampf(eye.global_position.y / -along.y * flat.length(), maxf(size.x, size.y) * 0.5 + 0.5, FAR)
	var spot := (you + flat.normalized() * ahead).snappedf(0.1)
	var turn := posmod(World.turn_toward(spot, you) + turned, 4)
	return {"spot": spot, "turn": turn, "ok": _can_stand(item, spot, turn)}


## Something as big as a house stands on the lines of the floor, with its door to you.
func _planned_big(item: Dictionary, from: Vector3, along: Vector3) -> Dictionary:
	if along.y > 0.4 or from.y > 6.0:
		return {}
	var you := Vector2(from.x, from.z)
	var flat := Vector2(along.x, along.z)
	var side := (0 if flat.x < 0.0 else 2) if absf(flat.x) > absf(flat.y) else (1 if flat.y < 0.0 else 3)
	side = posmod(side + turned, 4)
	if item.as == "copy":
		side = int(item.next.get("door", PlanSheet.DOOR))
	var half := PlanSheet.size_of(item, side).dot(flat.normalized().abs()) * 0.5
	var ahead := clampf(from.y / -along.y * flat.length() if along.y < -0.02 else 99.0, half + 1.2, half + 9.0)
	var spot: Rect2 = main.world.sites.plot(item, you + flat.normalized() * ahead, side)
	var key := [spot, side]
	var now := Time.get_ticks_msec()
	if _checked.get("key") != key or not is_same(_checked.get("of"), item):
		_checked = {"key": key, "of": item, "at": now, "why": "?"}
	if _checked.why == "?" and now - _checked.at > 90 or not _checked.why in ["", "?"] and now - _checked.at > 2500: # it takes a moment, so not while you're still turning
		_checked.why = main.world.sites.could(item, spot, side)
		_checked.at = Time.get_ticks_msec()
	return {"spot": spot.get_center(), "turn": posmod(side - PlanSheet.DOOR, 4) if item.as != "copy" else 0, "ok": _checked.why == "", "why": _checked.why.replace("?", ""), "area": spot, "side": side}


## It isn't a sheet of paper any more, it's a place where something gets built.
func _put_plan(item: Dictionary, to: Dictionary) -> bool:
	var sites: YourSites = main.world.sites
	var site := {}
	if to.has("area"):
		site = sites.start_big(item, to.area, to.side)
	elif _can_stand(PlanSheet.target_of(item), to.spot, to.turn):
		site = sites.start_small(item, to.spot, to.turn)
	_checked = {}
	if site.is_empty():
		return false
	main.world.pocket[chosen] = {}
	if _held:
		_held.queue_free()
	_let_go()
	_throw = 0.35
	main.world.sounds.step(Vector3(to.spot.x, 0, to.spot.y), 0.4, 0.7)
	tell("hold E to build it", 3.5)
	return true


## On a ramp or a bridge of his. That's a floor, too.
func _planned_on_a_way(item: Dictionary, from: Vector3, along: Vector3) -> Dictionary:
	var riders: Riders = main.world.riders
	var there := riders.looked_at(from, along, FAR)
	if there.is_empty():
		return {}
	var you := Vector2(from.x, from.z)
	var size := World.size_of(item)
	var flat := Vector2(along.x, along.z).normalized()
	var spot: Vector2 = (you + flat * clampf(you.distance_to(there.spot), maxf(size.x, size.y) * 0.5 + 0.5, FAR)).snappedf(0.1)
	there = riders.place_on(spot, there.up)
	if there.is_empty():
		return {}
	there.turn = posmod(World.turn_toward(spot, you) + turned, 4)
	there.ok = riders.can_stand(item, spot, there.turn, there.up)
	return there


## If you look at the top of something: up there.
func _planned_on_top(item: Dictionary, from: Vector3, along: Vector3) -> Dictionary:
	var world: World = main.world
	var near := FAR
	var base := {}
	var found := {}
	var to := Vector2(from.x + along.x * FAR, from.z + along.z * FAR)
	for it: Dictionary in world.items_in(Rect2(from.x, from.z, 0, 0).expand(to)):
		var hit := Stacking.hit(it, from, along) if it.type in ["piece", "furniture"] and not it.has("lifted") else {}
		if not hit.is_empty() and from.distance_to(hit.at) < near:
			near = from.distance_to(hit.at)
			base = it
			found = hit
	if base.is_empty() or not found.top or not Stacking.can_carry(base) or world.is_in_use(base):
		return {}
	var turn := posmod(World.turn_toward(Vector2(found.at.x, found.at.z), Vector2(from.x, from.z)) + turned, 4)
	var spot := Stacking.snap(item, base, Vector2(found.at.x, found.at.z), turn)
	var key := [int(item.id), int(base.id), spot, turn, found.level]
	var now := Time.get_ticks_msec()
	if _checked.get("key") != key or now - _checked.at > 250:
		var look := PhysicsRayQueryParameters3D.create(from, from + along * maxf(near - 0.3, 0.01), 1)
		var there := world.stacks.fits(item, base, spot, turn, found.level)
		_checked = {"key": key, "at": now, "ok": there.ok and main.get_world_3d().direct_space_state.intersect_ray(look).is_empty(), "up": there.up}
	return {"spot": spot, "turn": turn, "ok": _checked.ok, "on": int(base.id), "up": _checked.up}


## Nothing in the way, nobody there, and nobody is locked in by it.
func _can_stand(item: Dictionary, spot: Vector2, turn: int) -> bool:
	var now := Time.get_ticks_msec()
	if _checked.get("spot") == spot and _checked.get("turn") == turn and _checked.get("id") == int(item.id) and now - _checked.at < 250:
		return _checked.ok
	var world: World = main.world
	var copy := item.duplicate()
	copy.at = [spot.x, spot.y]
	copy.turn = turn
	var area := World.area_of(copy)
	var you := Vector2(main.player.position.x, main.player.position.z)
	var ok: bool = world.ground.is_bare(area) and not (world.walkers() + [you]).any(func(p: Vector2) -> bool: return area.grow(0.3).has_point(p)) and world.ground.keeps_ways_open(area)
	_checked = {"spot": spot, "turn": turn, "id": int(item.id), "at": now, "ok": ok}
	return ok


func put_down() -> bool:
	var to := planned()
	var item := held()
	if item.get("type") == "plan":
		return not to.is_empty() and _put_plan(item, to)
	_checked = {}
	if to.is_empty() or not (planned().ok if to.has("on") or to.has("way") else _can_stand(item, to.spot, to.turn)):
		return false
	_have_it_in_hand()
	var from := _in_hand()
	main.world.pocket[chosen] = {}
	_let_go_of(item, _held, from, to.spot, to.turn, to)
	_let_go()
	_throw = 0.35
	return true


func _show_plan(delta: float) -> void:
	var over: bool = not main.hands._over.is_empty()
	plan = {} if over or _charge > 0.2 or not _to_hand.is_empty() else planned()
	if _big:
		_big.visible = false
	if plan.is_empty() or plan.has("area"):
		if _holo:
			_holo.visible = false
		if plan.has("area"):
			_show_big()
		return
	var item := held()
	if not is_same(_holo_of, item):
		_holo_of = item
		if _holo == null:
			_holo = MeshInstance3D.new()
			_holo.material_override = ShaderMaterial.new()
			_holo.material_override.shader = preload("res://shaders/hologram.gdshader")
			_holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_holo.material_override.set_shader_parameter("there", 1.0)
			_holo.visible = false
			main.world.add_child(_holo)
		_holo.mesh = _ghost_of(item)
	var to := Transform3D(Basis(Vector3.UP, plan.turn * PI * 0.5), Vector3(plan.spot.x, plan.get("up", 0.0) + item.get("podium", 0.0) + 0.01, plan.spot.y))
	if plan.has("lean"):
		to.basis = Basis(Quaternion(Vector3.UP, Vector3(plan.lean[0], plan.lean[1], plan.lean[2]).normalized())) * to.basis
	var mat: ShaderMaterial = _holo.material_override
	if not _holo.visible:
		_holo.transform = to
	_holo.visible = true
	_holo.transform = _holo.transform.interpolate_with(to, 1.0 - exp(-22.0 * delta))
	mat.set_shader_parameter("free", 1.0 if plan.ok else 0.0)


func _show_big() -> void:
	var item := held()
	if _big == null:
		_big = MultiMeshInstance3D.new()
		_big.material_override = ShaderMaterial.new()
		_big.material_override.shader = preload("res://shaders/hologram.gdshader")
		_big.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.world.add_child(_big)
	if not is_same(_holo_of, item):
		_holo_of = item
		_big.multimesh = Buildings.Shown._multimesh(PlanSheet.blocks_of(item)) if not VoxelPiece.skip_meshes else null
	_big.visible = true
	_big.transform = Transform3D(Basis(Vector3.UP, -plan.turn * PI * 0.5), Vector3(plan.spot.x, 0.01, plan.spot.y))
	_big.material_override.set_shader_parameter("free", 1.0 if plan.ok or plan.why == "" else 0.0)
	_big.material_override.set_shader_parameter("there", 0.72)


static func _ghost_of(item: Dictionary) -> Mesh:
	var mesh := ArrayMesh.new()
	if VoxelPiece.skip_meshes:
		return mesh
	if item.type == "plan":
		item = PlanSheet.target_of(item)
	if item.type == "piece":
		var design := World.design_of(item.recipe)
		var paint := {}
		for c: Vector3i in design.order:
			paint[c] = Color.WHITE
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, VoxelPiece.faces_of(design, paint, 0, design.order.size()))
		return mesh
	var all := SurfaceTool.new()
	for part: AABB in Stacking.boxes_of(item):
		var box := BoxMesh.new()
		box.size = part.size
		all.append_from(box, 0, Transform3D(Basis.IDENTITY, part.get_center()))
	return all.commit()


## It gets as big as it was on the way there. on: {"on", "up"} if that is on top of something.
func _let_go_of(item: Dictionary, piece: Node3D, from: Transform3D, spot: Vector2, turn := -1, on := {}) -> void:
	var world: World = main.world
	var you := Vector2(main.player.position.x, main.player.position.z)
	var node := world.settle_in(item, spot, turn if turn >= 0 else World.turn_toward(spot, you), on)
	node.visible = false
	node.set_meta("flies", true)
	if piece is VoxelPiece:
		piece.grain = 1.0
	_flights.append({"node": piece, "from": from, "to": node.transform, "t": 0.0, "long": 0.45, "real": node, "item": item})


func _stands(f: Dictionary) -> void:
	var item: Dictionary = f.item
	var spot := World.spot_of(item)
	if is_instance_valid(f.node):
		f.node.queue_free()
	if is_instance_valid(f.real):
		f.real.visible = true
		f.real.remove_meta("flies")
	if item.has("stuff"):
		Stuff.sound(main.world.sounds, Vector3(spot.x, item.get("up", 0.0), spot.y), item.stuff, 0.5)
	else:
		main.world.sounds.cube(Vector3(spot.x, item.get("up", 0.0), spot.y))
	for m in main.world.minds():
		m.sharing.you_put(item)


func throw(power: float) -> void:
	_have_it_in_hand()
	var item := held()
	if item.is_empty() or _held == null:
		return
	if item.type != "piece":
		tell("that one doesn't fly")
		return
	var world: World = main.world
	var eye: Camera3D = main.player.camera
	var along := -eye.global_basis.z
	var size := World.design_of(item.recipe).metres()
	var big := maxf(size.x, maxf(size.y, size.z))
	var from := eye.global_position + along * (0.7 + big * 0.5) + Vector3(0, -0.1, 0)
	from.y = maxf(from.y, size.y * 0.5 + 0.05)
	var look := PhysicsRayQueryParameters3D.create(eye.global_position, from + along * big * 0.6, 1)
	if not main.get_world_3d().direct_space_state.intersect_ray(look).is_empty(): # right in front of a wall
		return
	world.pocket[chosen] = {}
	var body := Play.Toy.copy_of(item.recipe, big)
	var room := size.x * size.y * size.z * 0.4
	if item.has("stuff"):
		Stuff.give(body, item.stuff, room)
	else:
		body.mass = clampf(room * 12.0, 0.2, 12.0)
	body.collision_mask = 1 | 4 | Play.LAYER
	body.continuous_cd = true # it's quick, and walls are thin
	body.contact_monitor = true
	body.max_contacts_reported = 4
	world.add_child(body)
	body.global_position = from
	body.global_basis = Basis(Vector3.UP, main.player.rotation.y + PI)
	body.linear_velocity = (along + Vector3.UP * 0.22).normalized() * lerpf(3.5, 11.0, power) + main.player.velocity * 0.7
	body.angular_velocity = main.player.global_basis * Vector3(-2.5 * power, randf_range(-1, 1), randf_range(-0.6, 0.6))
	var look_of_it: SoftThing = body.look
	var full := look_of_it.scale
	var low := look_of_it.position
	var by := small(item) / full.x
	var grow := create_tween()
	grow.tween_method(func(t: float) -> void:
		if is_instance_valid(look_of_it):
			look_of_it.scale = full * lerpf(by, 1.0, t)
			look_of_it.position = low * lerpf(by, 1.0, t), 0.0, 1.0, 0.25)
	var one := {"item": item, "body": body, "age": 0.0, "still": 0.0}
	body.body_entered.connect(_hit.bind(one))
	loose.append(one)
	world.loose.append(item)
	_held.queue_free()
	_let_go()
	_throw = 1.0
	for m in world.minds():
		m.sharing.you_threw(item)


func _hit(what: Node, one: Dictionary) -> void:
	var body: RigidBody3D = one.body
	var hard := body.linear_velocity.length() / 7.0
	if hard < 0.06 or one.age - one.get("heard", -1.0) < 0.09:
		return
	one.heard = one.age
	if one.item.has("stuff"):
		Stuff.sound(main.world.sounds, body.global_position, one.item.stuff, hard)
	else:
		main.world.sounds.step(body.global_position, clampf(hard, 0.05, 1.0), 0.5)
	if what is CollisionObject3D and what.collision_layer & 4 and not one.has("hit") and hard > 0.25:
		one.hit = true
		for m in main.world.minds():
			if m.cat == what or m.cat.is_ancestor_of(what):
				m.sharing.you_hit_it(one.item, hard)


func _watch_loose(delta: float) -> void:
	for one: Dictionary in loose.duplicate():
		var body: RigidBody3D = one.body
		one.age += delta
		one.item.at = [body.global_position.x, body.global_position.z]
		one.still = one.still + delta if body.linear_velocity.length() < 0.15 and body.angular_velocity.length() < 0.4 else 0.0
		if one.still < 0.3 and one.age < 6.0:
			continue
		loose.erase(one)
		main.world.loose.erase(one.item)
		var here := Vector2(one.item.at[0], one.item.at[1])
		var you := Vector2(main.player.position.x, main.player.position.z)
		var on: Dictionary = main.world.stacks.below(one.item, here, World.turn_toward(here, you), body.global_position.y - World.design_of(one.item.recipe).height() * 0.5) if body.global_position.y > 0.3 else {}
		var spot: Vector2 = on.at if not on.is_empty() else here
		if on.is_empty() and body.global_position.y > 0.6: # on one of his ways
			var way: Dictionary = main.world.riders.place_on(here, body.global_position.y - 0.3)
			if not way.is_empty() and main.world.riders.can_stand(one.item, here, World.turn_toward(here, you), way.up):
				on = way
		if on.is_empty():
			spot = main.world.room_for(one.item, here, true)
		if not spot.is_finite(): # nowhere at all: back to you
			var place: int = main.world.pocket.find_custom(func(p: Dictionary) -> bool: return p.is_empty())
			if place >= 0:
				main.world.pocket[place] = one.item
				body.queue_free()
				continue
			spot = here
		var piece: VoxelPiece = body.look
		var from := piece.global_transform
		piece.reparent(main.world)
		body.queue_free()
		_let_go_of(one.item, piece, from, spot, on.get("turn", -1), on)


## They decide whether they take it.
func give(who: CatMind) -> bool:
	var item := held()
	if item.is_empty() or not who.sharing.takes(item):
		return false
	_have_it_in_hand()
	var from := _in_hand()
	main.world.pocket[chosen] = {}
	if _held:
		_held.queue_free()
	_let_go()
	who.sharing.receive(item, from)
	_throw = 0.5
	return true


# --- What you see --------------------------------------------------------------------------------

func _land(f: Dictionary) -> void:
	_flights = _flights.filter(func(o: Dictionary) -> bool: return not is_same(o, f))
	if is_same(f, _to_hand):
		_to_hand = {}
	if f.has("item"):
		_stands(f)


func _process(delta: float) -> void:
	var free := is_free()
	visible = not main.panel.visible and not main.player.seated and not main.world.away
	_watch_loose(delta)
	if not free: # a menu came in between
		_charge = -1.0
	if _charge >= 0.0:
		_charge += delta
	_throw = maxf(_throw - delta * 3.0, 0.0)
	_have_it_in_hand()
	_in = minf(_in + delta * 3.5, 1.0)
	_move_hand(free)
	for f: Dictionary in _flights.duplicate():
		f.t = minf(f.t + delta / f.long, 1.0)
		var t := smoothstep(0.0, 1.0, f.t)
		var to: Transform3D = _in_hand() if not f.has("to") else (f.real.transform if is_instance_valid(f.real) else f.to)
		if is_instance_valid(f.node):
			f.node.global_transform = (f.from as Transform3D).interpolate_with(to, t)
			f.node.global_position.y += sin(t * PI) * 0.16
			if not f.has("to") and f.node is VoxelPiece:
				f.node.grain = lerpf(1.0, 0.36, t)
		if f.t >= 1.0:
			_land(f)
	if _held and _to_hand.is_empty():
		_held.visible = main.player.body.is_visible_in_tree() and main.hands._pet == null # you pet with an empty hand
		_held.global_transform = _in_hand()
		if _held is VoxelPiece:
			_held.grain = 0.36
	_show_plan(delta)
	_show_places(delta)
	_dot.visible = free and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var can_do: bool = not main.e_box.now.is_empty()
	var side := 8.0 if can_do else 4.0
	_dot.size = Vector2.ONE * side
	_dot.position = (get_viewport().get_visible_rect().size - _dot.size) * 0.5
	_dot.color = Color(1, 1, 1, 0.85 if can_do else 0.3)
	_hint_left -= delta
	_hint.visible = _hint_left > 0.0


## Furniture from the front, for its place down there.
static func _drawn(kind: String) -> Image:
	var out := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	var all := Furniture.box_of(kind)
	var by := 22.0 / maxf(all.size.x, all.size.y)
	var parts := Furniture.plain_boxes(kind, Color("aab4cc"))
	parts.sort_custom(func(a: Array, b: Array) -> bool: return a[0].position.z > b[0].position.z)
	for part: Array in parts:
		var box: AABB = part[0]
		var from := Vector2(12.0 + (box.position.x - all.get_center().x) * by, 23.0 - (box.end.y - all.position.y) * by)
		out.fill_rect(Rect2i(Vector2i(from.round()), Vector2i((Vector2(box.size.x, box.size.y) * by).round()).max(Vector2i.ONE)), part[1])
	return out


## Your right hand holds it up a little, reaches out for what you take, and swings when you throw.
func _move_hand(free: bool) -> void:
	var body: PlayerBody = main.player.body
	var eyes: Transform3D = main.player.camera.global_transform
	if held().is_empty() and _throw <= 0.0:
		return
	if not free and main.hands._pet:
		return
	var up := sin(body.figure._walk * 2.0) * 0.006 * clampf(body.speed, 0.0, 3.0)
	var back := clampf(_charge / FULL, 0.0, 1.0) if _charge > 0.2 else 0.0
	var at := Vector3(0.27, -0.25 + up - 0.32 * (1.0 - smoothstep(0.0, 1.0, _in)), -0.5)
	at += Vector3(0.06, 0.1, 0.26) * back
	at = at.lerp(Vector3(0.12, -0.12, -0.85), sin(minf(_throw, 1.0) * PI))
	var palm := Basis.from_euler(Vector3(0.25, 0.3, PI)) # palm up
	if not _to_hand.is_empty() and _to_hand.t < 0.5:
		var way: Vector3 = eyes.affine_inverse() * (_to_hand.from as Transform3D).origin
		at = way.limit_length(1.0) + Vector3(0, 0.1, 0)
		palm = Basis.from_euler(Vector3(-0.3, 0.1, 0.0))
	body.reach(1, eyes * at, eyes.basis * palm, 0.45, 15.0, _throw <= 0.0 and _charge <= 0.2 and _to_hand.is_empty())


func _show_places(delta: float) -> void:
	_bright = maxf(_bright - delta, 0.0)
	for i in World.POCKETS:
		var item: Dictionary = main.world.pocket[i]
		if not is_same(_shown_in[i], item):
			_shown_in[i] = item
			_icons[i].texture = null
			_slots[i].paint(SoftUi.DIM)
			if not item.is_empty():
				var colors: Array[Color] = [Color("7f8fb0"), Color("6b7a9e"), Color("8a97b8")]
				if item.has("recipe"):
					colors = World.colors_of(item)
				if item.type == "plan":
					_icons[i].texture = ImageTexture.create_from_image(PlanSheet.drawn(item, 32, 32))
					_slots[i].paint(["24427c", "2b4f94", "1f3a70"])
					continue
				_icons[i].texture = ImageTexture.create_from_image(Sketch.picture_of(World.design_of(item.recipe), colors, 24, 24) if item.has("recipe") else _drawn(item.kind))
				_slots[i].paint([colors[0].darkened(0.45).to_html(false), colors[1].darkened(0.5).to_html(false), colors[2].darkened(0.4).to_html(false)])
		_slots[i].light_up(0.95 if i == chosen else (0.35 if not item.is_empty() else 0.1))
		_slots[i].there = 0.85 if i == chosen or not item.is_empty() or _bright > 0.0 else 0.45
