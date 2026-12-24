class_name Stacking
extends RefCounted
## Things that stand on other things: a snail on a bench, a cup on a wall, an owl on an owl. Such a thing has "on", the
## number of what carries it, and "up", how high that is in metres. It takes no ground of its own. When what carries it
## goes away or changes, it comes down softly and stands beside.
##
## What is made of cubes carries on the cubes themselves, so nothing ever hangs in the air or stands in something.

const OVER := 0.35            # metres it may stick out over what it stands on
const HIGH := 3.0             # nothing gets put higher than this
const FEET := 0.28            # how much of its feet has to stand on something
const NEVER := ["making", "lifted", "unfinished", "law", "sky", "cells", "air"] # what can't carry anything
const STEP := 0.04

var on_top := {}              # id of what carries -> what stands on it
var changes := 0
var fallen := 0               # how often something came down, for the checks

var _world: World
var _off := {}                # ids of those that were moved along by what they stand on
static var _feet := {}        # kind of furniture -> its feet, see feet_of()


func _init(world: World) -> void:
	_world = world


static func can_carry(base: Dictionary) -> bool:
	if base.is_empty() or not base.type in ["piece", "furniture"] or NEVER.any(func(k: String) -> bool: return base.has(k)):
		return false
	return base.type == "piece" or not base.kind in ["rug", "bed", "easel", "notebook", "lamp", "lights", "sign", "blocks", "pillar", "posts"]


# --- Shapes ----------------------------------------------------------------------------------

## A thing as boxes, from the ground it stands on, before it is turned.
static func boxes_of(item: Dictionary) -> Array:
	match item.type:
		"piece":
			var design := World.design_of(item.recipe)
			return VoxelPiece.boxes_of(design, design.order.size())
		"drawing":
			var big := CanvasBoard.big_of(item)
			var half := CanvasBoard.SIZE * big * 0.5 + Vector2.ONE * 0.04
			var up := CanvasBoard.up_of(big)
			var leg := Vector3(0.09, up - half.y + 0.05, 0.42)
			return [AABB(Vector3(-half.x, up - half.y, -0.04), Vector3(half.x * 2.0, half.y * 2.0, 0.08)), AABB(Vector3(-0.5 * big - 0.045, 0, -0.18), leg), AABB(Vector3(0.5 * big - 0.045, 0, -0.18), leg)]
	return Furniture.plain_boxes(item.kind, Color.WHITE).map(func(b: Array) -> AABB: return b[0])


static func size_of(item: Dictionary) -> Vector3:
	if item.type == "piece":
		return World.design_of(item.recipe).metres()
	if item.type == "drawing":
		var big := CanvasBoard.big_of(item)
		return Vector3(1.4 * big, CanvasBoard.up_of(big) + 0.58 * big, 0.45)
	return Furniture.box_of(item.kind).size


## Every column of cubes seen from below: [middle x, lowest side, middle z] each. "many": how many of them touch the
## ground, "mid": where its weight is.
static func feet_of(item: Dictionary) -> Dictionary:
	if item.type == "piece":
		var design := World.design_of(item.recipe)
		if not design.has_meta("feet"):
			var low := {}
			var mid := Vector2.ZERO
			for c: Vector3i in design.order:
				var k := Vector2i(c.x - design.low.x, c.z - design.low.z)
				low[k] = mini(low.get(k, 99), c.y - design.low.y)
				mid += Vector2(k)
			var at := PackedVector3Array()
			var many := 0
			for k: Vector2i in low:
				at.append(Vector3((k.x + 0.5 - design.size.x * 0.5), low[k], (k.y + 0.5 - design.size.z * 0.5)) * design.cube)
				many += int(low[k] == 0)
			mid = (mid / design.order.size() + Vector2.ONE * 0.5 - Vector2(design.size.x, design.size.z) * 0.5) * design.cube
			design.set_meta("feet", {"at": at, "many": many, "mid": mid})
		return design.get_meta("feet")
	var name: String = item.get("kind", "drawing %.2f" % CanvasBoard.big_of(item))
	if not _feet.has(name):
		var size := size_of(item)
		var n := Vector2i((Vector2(size.x, size.z) / Design.CUBE - Vector2.ONE * 0.01).ceil())
		var at := PackedVector3Array()
		for x in n.x:
			for z in n.y:
				at.append(Vector3(x + 0.5 - n.x * 0.5, 0, z + 0.5 - n.y * 0.5) * Design.CUBE)
		_feet[name] = {"at": at, "many": at.size(), "mid": Vector2.ZERO}
	return _feet[name]


## How many cubes high each column goes, counted from a corner.
static func _tops(design: Design) -> Dictionary:
	if not design.has_meta("tops"):
		var top := {}
		for c: Vector3i in design.cells:
			var k := Vector2i(c.x - design.low.x, c.z - design.low.z)
			top[k] = maxi(top.get(k, 0), c.y - design.low.y + 1)
		design.set_meta("tops", top)
	return design.get_meta("tops")


static func _height_at(base: Dictionary, design: Design, p: Vector2) -> float:
	var k := Vector2i((p / design.cube + Vector2(design.size.x, design.size.z) * 0.5).floor())
	var top: int = _tops(design).get(k, 0)
	if top > 0:
		return base.podium + top * design.cube
	return base.podium if base.podium > 0.0 and Rect2(-design.footprint() * 0.5, design.footprint()).grow(0.15).has_point(p) else 0.0


## Quarter turns, the way a node turns.
static func _turned(p: Vector2, turn: int) -> Vector2:
	match posmod(turn, 4):
		1: return Vector2(p.y, -p.x)
		2: return -p
		3: return Vector2(-p.y, p.x)
	return p


# --- What would it be like up there? ----------------------------------------------------------

## Where a line of sight meets this thing: {"at", "level", "top"}, or nothing. top: it comes down on it from above, or
## close to its upper edge. level: how high that is over the ground the thing stands on.
static func hit(base: Dictionary, from: Vector3, along: Vector3) -> Dictionary:
	var origin := Vector3(base.at[0], base.get("up", 0.0), base.at[1])
	var turn := -int(base.turn)
	var f := _turned(Vector2(from.x - origin.x, from.z - origin.z), turn)
	var a := _turned(Vector2(along.x, along.z), turn)
	var eye := Vector3(f.x, from.y - origin.y, f.y)
	var way := Vector3(a.x, along.y, a.y)
	var found := Vector3.INF
	var level := 0.0
	var top := false
	if base.type == "furniture":
		var near := INF
		for box: AABB in boxes_of(base):
			var p: Variant = box.intersects_ray(eye, way)
			if p is Vector3 and eye.distance_to(p) < near:
				near = eye.distance_to(p)
				found = p
				level = box.end.y
				top = level - p.y < 0.13
	else:
		var design := World.design_of(base.recipe)
		var box := AABB(Vector3(-design.footprint().x * 0.5, 0, -design.footprint().y * 0.5), Vector3(design.footprint().x, design.height() + base.podium, design.footprint().y)).grow(0.001)
		var p: Variant = box.intersects_ray(eye, way)
		if not p is Vector3:
			return {}
		var step := way * STEP
		var at: Vector3 = p + step * 0.5
		while box.has_point(at):
			var high := _height_at(base, design, Vector2(at.x, at.z))
			if at.y <= high:
				found = at
				level = high
				top = high - at.y < 0.13
				break
			at += step
	if not found.is_finite():
		return {}
	var out := _turned(Vector2(found.x, found.z), int(base.turn))
	return {"at": Vector3(out.x + origin.x, found.y + origin.y, out.y + origin.z), "level": level, "top": top}


## On cubes it stands cube on cube, so that the lines go on. Close to the edge it slides in a little.
static func snap(item: Dictionary, base: Dictionary, spot: Vector2, turn: int) -> Vector2:
	var at := World.spot_of(base)
	var size := size_of(item)
	var mine := Vector2(size.x, size.z) if posmod(turn - int(base.turn), 2) == 0 else Vector2(size.z, size.x)
	var under := size_of(base)
	var room := ((Vector2(under.x, under.z) - mine) * 0.5).max(Vector2.ZERO)
	var p := _turned(spot - at, -int(base.turn)).clamp(-room, room) # not over the edge, if there's room further in
	if base.type != "piece":
		return at + _turned(p.snappedf(0.05), int(base.turn))
	var off := (mine - World.design_of(base.recipe).footprint()) * 0.5
	return at + _turned((p - off).snappedf(World.design_of(base.recipe).cube) + off, int(base.turn))


## Let down there from above: {"ok", "up"}. up: over the ground that the base stands on. level: which board of a shelf.
static func rest(item: Dictionary, base: Dictionary, spot: Vector2, turn: int, level: float) -> Dictionary:
	var feet := feet_of(item)
	var rel := _turned(spot - World.spot_of(base), -int(base.turn))
	var way := turn - int(base.turn)
	var at: PackedVector3Array = feet.at
	var y := level
	var touching := 0
	var under := Rect2()
	if base.type == "piece":
		var design := World.design_of(base.recipe)
		var high := PackedFloat32Array()
		high.resize(at.size())
		y = 0.0
		for i in at.size():
			high[i] = _height_at(base, design, _turned(Vector2(at[i].x, at[i].z), way) + rel) - at[i].y
			y = maxf(y, high[i])
		for i in at.size():
			if at[i].y < 0.01 and high[i] > y - 0.01:
				var p := _turned(Vector2(at[i].x, at[i].z), way) + rel
				under = Rect2(p, Vector2.ZERO) if touching == 0 else under.expand(p)
				touching += 1
	else:
		var size := size_of(item)
		var half := (Vector2(size.x, size.z) if posmod(way, 2) == 0 else Vector2(size.z, size.x)) * 0.5
		var room := AABB(Vector3(rel.x - half.x, y + 0.01, rel.y - half.y), Vector3(half.x * 2.0, size.y - 0.02, half.y * 2.0))
		var boards := []
		for box: AABB in boxes_of(base):
			if box.intersects(room):
				return {"ok": false, "up": y}
			if absf(box.end.y - y) < 0.02:
				boards.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
		for foot in at:
			var p := _turned(Vector2(foot.x, foot.z), way) + rel
			if foot.y < 0.01 and boards.any(func(r: Rect2) -> bool: return r.has_point(p)):
				under = Rect2(p, Vector2.ZERO) if touching == 0 else under.expand(p)
				touching += 1
	var ok: bool = y > 0.05 and touching >= FEET * feet.many and under.grow(Design.CUBE * 0.5).has_point(_turned(feet.mid, way) + rel)
	return {"ok": ok, "up": y}


## Could it stand there, on that? {"ok", "up"}, up from the ground of the world.
func fits(item: Dictionary, base: Dictionary, spot: Vector2, turn: int, level: float) -> Dictionary:
	var out := rest(item, base, spot, turn, level)
	out.up = snappedf(out.up + base.get("up", 0.0), 0.001)
	if not out.ok:
		return out
	var size := size_of(item)
	var wide := Vector2(size.x, size.z) if turn % 2 == 0 else Vector2(size.z, size.x)
	var area := Rect2(spot - wide * 0.5, wide)
	out.ok = out.up <= HIGH and World.area_of(base).grow(OVER).encloses(area) and _is_clear(item, base, area, out.up, size.y)
	return out


## Nothing else is where it would be: not what stands there already, no wall, nobody's work.
func _is_clear(item: Dictionary, base: Dictionary, area: Rect2, up: float, tall: float) -> bool:
	var inner := area.grow(-0.03)
	for other in _world.items_in(area):
		if is_same(other, item) or is_same(other, base) or not other.has("on"):
			continue
		var top: float = other.up + size_of(other).y
		if World.area_of(other).intersects(inner) and other.up < up + tall - 0.02 and top > up + 0.02:
			return false
	var floor_ := World.area_of(foot_of(base))
	for plot in _world.ground.plots_near(inner):
		if not plot[1] and not plot[0].is_equal_approx(floor_):
			return false
	return true


## What stands on the ground, at the bottom of all this.
func foot_of(item: Dictionary) -> Dictionary:
	for i in 12:
		if not item.has("on"):
			break
		var below := _world.by_id(int(item.on))
		if below.is_empty():
			break
		item = below
	return item


## What carries something that came to rest at this height, or nothing. For what you throw.
func below(item: Dictionary, spot: Vector2, turn: int, high: float) -> Dictionary:
	for base in _world.items_in(Rect2(spot, Vector2.ZERO)):
		if not can_carry(base):
			continue
		var level: float = high - base.get("up", 0.0)
		if base.type == "furniture":
			var tops := boxes_of(base).map(func(b: AABB) -> float: return b.end.y)
			tops.sort_custom(func(a: float, b: float) -> bool: return absf(a - level) < absf(b - level))
			level = tops[0]
		for by: float in [0.0, 0.4, 0.8]:
			var to := snap(item, base, spot.lerp(World.spot_of(base), by), turn)
			var there := fits(item, base, to, turn, level)
			if there.ok and absf(there.up - high) < 0.3:
				return {"on": int(base.id), "up": there.up, "at": to, "turn": turn}
	return {}


# --- Up and down -----------------------------------------------------------------------------

## What stands on this.
func of(base: Dictionary) -> Array:
	return on_top.get(int(base.get("id", -1)), [])


func put(item: Dictionary, on: int, up: float) -> void:
	item.on = on
	item.up = up
	if not on_top.has(on):
		on_top[on] = []
	if not on_top[on].any(func(i: Dictionary) -> bool: return is_same(i, item)):
		on_top[on].append(item)
	changes += 1


## It doesn't stand on that any more, wherever it goes now.
func off(item: Dictionary) -> void:
	if not item.has("on"):
		return
	var on := int(item.on)
	item.erase("on")
	item.erase("up")
	_off.erase(int(item.id))
	if on_top.has(on):
		on_top[on] = on_top[on].filter(func(i: Dictionary) -> bool: return not is_same(i, item))
		if on_top[on].is_empty():
			on_top.erase(on)
	changes += 1


## An animal wants to put it back up. Is that still possible?
func still_goes(item: Dictionary, where: Dictionary) -> bool:
	var base := _world.by_id(int(where.on)) if where.has("on") else {}
	if not can_carry(base) or is_same(base, item):
		return false
	var there := fits(item, base, where.at, int(where.turn), where.up - base.get("up", 0.0))
	return there.ok and absf(there.up - where.up) < 0.02


## Whatever stands on this comes down.
func clear(base: Dictionary) -> void:
	for item: Dictionary in of(base).duplicate():
		come_down(item)


func come_down(item: Dictionary) -> void:
	var node := _world.tiles.remove(item, true)
	off(item)
	fallen += 1
	var here := World.spot_of(item)
	var spot := _world.room_for(item, here)
	if spot.is_finite():
		item.at = [spot.x, spot.y]
	var p := _world.order.part(int(item.get("part", -1))) if _world.order else {}
	if p.is_empty() or not Order.area(p).has_point(World.spot_of(item)):
		item.part = -1
	_world.reserve(item)
	_world.tiles.add(item, node)
	if node and _world.tiles.node_of(item) == node:
		_fall(item, node)
	for higher: Dictionary in of(item).duplicate(): # and the rest of the tower
		come_down(higher)


func _fall(item: Dictionary, node: Node3D) -> void:
	still(node)
	var from := node.position
	var to := World.rest_of(item)
	node.rotation = to.basis.get_euler()
	if not node.is_inside_tree():
		node.transform = to
		return
	var tween := node.create_tween()
	node.set_meta("falls", tween)
	tween.tween_method(func(t: float) -> void:
		var flat := from.lerp(to.origin, smoothstep(0.0, 0.8, t))
		# Down, and once more a little up.
		var high := 1.0 - minf(t / 0.7, 1.0) ** 2.0 if t < 0.7 else sin((t - 0.7) / 0.3 * PI) * 0.06
		node.position = Vector3(flat.x, lerpf(to.origin.y, maxf(from.y, to.origin.y) + 0.12 * sin(minf(t, 0.7) / 0.7 * PI), high), flat.z), 0.0, 1.0, 0.6)
	tween.tween_callback(func() -> void:
		node.position = to.origin
		node.remove_meta("falls")
		if item.has("stuff"):
			Stuff.sound(_world.sounds, node.position, item.stuff, 0.4)
		else:
			_world.sounds.cube(node.position))


## Somebody takes it now, so it stops falling.
static func still(node: Node3D) -> void:
	if node and node.has_meta("falls"):
		node.get_meta("falls").kill()
		node.remove_meta("falls")


## It has another shape now. What stands on it stands a little higher or lower, or it comes down.
func after_change(base: Dictionary) -> void:
	if base.has("on"):
		_look_again(base)
	for item: Dictionary in of(base).duplicate():
		_look_again(item)


func _look_again(item: Dictionary) -> void:
	var base := _world.by_id(int(item.on))
	var there := fits(item, base, World.spot_of(item), int(item.turn), item.up - base.get("up", 0.0)) if can_carry(base) else {"ok": false}
	if not there.ok:
		come_down(item)
		return
	if absf(there.up - item.up) < 0.001:
		return
	item.up = there.up
	changes += 1
	var node := _world.tiles.node_of(item)
	if node:
		node.position.y = World.rest_of(item).origin.y
	for higher: Dictionary in of(item).duplicate():
		_look_again(higher)


## After loading: from the bottom up, everything has to stand on something that is really there.
func begin() -> void:
	on_top = {}
	var all := _world.items.filter(func(i: Dictionary) -> bool: return i.has("on"))
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.up < b.up)
	var good := {}
	var bad := []
	for item: Dictionary in all:
		var base := _world.by_id(int(item.on))
		var there := {"ok": false}
		if can_carry(base) and not is_same(base, item) and (not base.has("on") or good.has(int(base.id))):
			there = fits(item, base, World.spot_of(item), int(item.turn), item.up - base.get("up", 0.0))
		if there.ok and absf(there.up - item.up) < 0.5:
			put(item, int(base.id), there.up)
			good[int(item.id)] = true
		else:
			bad.append(item)
			item.up = -99.0 # so that it's in nobody's way until it has come down
	for item: Dictionary in bad:
		come_down(item)


## Some things turn, bounce or sway. What stands on them goes along.
func ride() -> void:
	if on_top.is_empty():
		return
	var ids := on_top.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return _world.by_id(a).get("up", 0.0) < _world.by_id(b).get("up", 0.0))
	for id: int in ids:
		var base := _world.by_id(id)
		var node := _world.tiles.node_of(base) if not base.is_empty() else null
		if node == null:
			continue
		var moves: bool = _off.has(id) or (node is VoxelPiece and node.is_moving())
		if not moves and not on_top[id].any(func(i: Dictionary) -> bool: return _off.has(int(i.id))):
			continue
		var now: Transform3D = node.transform * (node.moved_to() if node is VoxelPiece else Transform3D.IDENTITY)
		var calm := World.rest_of(base)
		var by := now * calm.affine_inverse()
		for item: Dictionary in on_top[id]:
			var rider := _world.tiles.node_of(item)
			if rider == null or rider.has_meta("flies") or rider.has_meta("falls"):
				continue
			var to := World.rest_of(item)
			if moves:
				rider.transform = Transform3D((by.basis * to.basis).orthonormalized(), by * to.origin)
				_off[int(item.id)] = true
			else:
				rider.transform = to
				_off.erase(int(item.id))
