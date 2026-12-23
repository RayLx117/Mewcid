class_name Riders
extends RefCounted
## Things on his ways. A way is a floor like any other: whatever you put down there stands there, also high up on a bridge or a
## ramp, where it leans with the slope. On a floor that moves it goes along, as you would, until the belt ends or something stands
## in front of it. You can take it off again at any time, also while it goes past.
##
## High up a thing has "way": the building it stands on, "up": how high, and "lean": which way is up there, if that isn't straight up.
## It takes no room down on the ground.

const LONG := 40.0             # metres one sees far enough to put something there; only the first few count
const NEAR := 0.12             # metres that stay between two of them

var going: Array[Dictionary] = []  # {"item", "goes": is it moving now, "waits": seconds until it looks again}
var carried := 0.0                 # metres, all together

var _world: World


func _init(world: World) -> void:
	_world = world


func _push(p: Vector2, y: float) -> Vector3:
	return _world.buildings.moving.push(Vector3(p.x, y + 0.1, p.y))


# --- Where something can stand up there --------------------------------------------------------

## Where a look meets a way that's off the ground: {"spot", "up", "way", "lean"}, or nothing.
func looked_at(from: Vector3, along: Vector3, far: float) -> Dictionary:
	var ways := _world.buildings.ways
	if ways.is_empty() or along.y > -0.02:
		return {}
	var t := 0.2
	while t < far + 1.5:
		var p := from + along * t
		var y := ways.floor_at(p)
		if y > 0.25 and p.y <= y + 0.05:
			return place_on(Vector2(p.x, p.z), y)
		if p.y < 0.05:
			return {}
		t += 0.12
	return {}


## The place there is on a way at this spot, a bit over or under this height.
func place_on(spot: Vector2, y: float) -> Dictionary:
	var ways := _world.buildings.ways
	var found := ways.whose(Vector3(spot.x, y, spot.y))
	if found.is_empty() or absf(found.y - y) > 0.6:
		return {}
	var out := {"spot": spot, "up": snappedf(found.y, 0.001), "way": found.of}
	if found.up.y < 0.9995:
		out.lean = [snappedf(found.up.x, 0.001), snappedf(found.up.y, 0.001), snappedf(found.up.z, 0.001)]
	return out


## Is there floor under all of it, and nothing else there?
func can_stand(item: Dictionary, spot: Vector2, turn: int, up: float) -> bool:
	var copy := item.duplicate()
	copy.at = [spot.x, spot.y]
	copy.turn = turn
	var area := World.area_of(copy)
	var ways := _world.buildings.ways
	for c: Vector2 in [area.position, area.end, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.position.y)]:
		if absf(ways.floor_at(Vector3(c.x, up + 0.1, c.y)) - up) > 0.5:
			return false
	return not _is_taken(item, area.grow(NEAR * 0.5), up)


func _is_taken(item: Dictionary, area: Rect2, up: float) -> bool:
	for other in _world.items_in(area):
		if not is_same(other, item) and absf(other.get("up", 0.0) - up) < 1.2 and not _carries(item, other):
			return true
	return false


func _carries(item: Dictionary, other: Dictionary) -> bool:
	var i := 0
	while other.has("on") and i < 12:
		if int(other.on) == int(item.get("id", -1)):
			return true
		other = _world.by_id(int(other.on))
		i += 1
	return false


# --- Going along -------------------------------------------------------------------------------

## It was put down. If the floor moves there, it goes along.
func look_at(item: Dictionary) -> void:
	if item.has("on") or item.type == "furniture" and not item.kind in World.MOVABLE:
		return
	if _push(World.spot_of(item), item.get("up", 0.0)) != Vector3.ZERO and not going.any(func(g: Dictionary) -> bool: return is_same(g.item, item)):
		going.append({"item": item, "goes": false, "waits": 0.5})


## Somebody takes it. It may be anywhere by now.
func let_go(item: Dictionary) -> void:
	for g in going:
		if is_same(g.item, item):
			going.erase(g)
			return


## Is it on its way right now? Then it has no room of its own on the ground.
func goes(item: Dictionary) -> bool:
	return going.any(func(g: Dictionary) -> bool: return g.goes and is_same(g.item, item))


## The ways have changed. What stood on one that's gone comes down.
func begin() -> void:
	for item in _world.items.duplicate():
		if item.has("way"):
			var there := place_on(World.spot_of(item), item.up)
			if there.is_empty():
				item.erase("way")
				item.erase("lean")
				let_go(item)
				item.on = -1 # nothing, and that's what it falls from
				_world.stacks.come_down(item)
				continue
			_stand(item, there)
		look_at(item)


static func _stand(item: Dictionary, there: Dictionary) -> void:
	item.way = there.way
	item.up = there.up
	if there.has("lean"):
		item.lean = there.lean
	else:
		item.erase("lean")


func live(delta: float) -> void:
	for g in going.duplicate():
		if g.waits > 0.0:
			g.waits -= delta
			continue
		_carry(g, minf(delta, 0.1))


func _carry(g: Dictionary, delta: float) -> void:
	var item: Dictionary = g.item
	if not is_same(_world.by_id(int(item.id)), item) or item.has("lifted") or item.has("on"):
		going.erase(g)
		return
	var here := World.spot_of(item)
	var up: float = item.get("up", 0.0)
	var push := _push(here, up)
	var node := _world.tiles.node_of(item)
	if push == Vector3.ZERO:
		_stop(g)
		going.erase(g)
		return
	if _world.is_in_use(item) or node and (node.has_meta("flies") or node.has_meta("falls")):
		g.waits = 0.4
		return
	var d := Vector2(push.x, push.z).normalized()
	var size := World.size_of(item)
	var half := size.dot(d.abs()) * 0.5
	var step := Vector2(push.x, push.z) * delta
	# In front of it the belt has to go on, and nothing may be there.
	var nose := here + d * (half + 0.05)
	var next_up: float = up
	if item.has("way"):
		next_up = _world.buildings.ways.floor_at(Vector3(here.x + step.x, up + 0.1, here.y + step.y))
	if _push(nose, _world.buildings.ways.floor_at(Vector3(nose.x, up + 0.1, nose.y)) if item.has("way") else 0.0).dot(push) <= 0.0:
		_stop(g)
		going.erase(g)
		return
	var front := Rect2(here + d * half - d.abs().orthogonal().abs() * size * 0.5, Vector2.ZERO).expand(here + d * (half + NEAR + 0.05) + d.abs().orthogonal().abs() * size * 0.5) if absf(d.x) > 0.98 or absf(d.y) > 0.98 else Rect2(nose, Vector2.ZERO).grow(0.2)
	if _is_taken(item, front, up) or _somebody_at(front, up):
		_stop(g)
		return
	if not g.goes:
		g.goes = true
		_world.life.changed(item)
		if not item.has("way"):
			_world.ground.remove(World.area_of(item))
	_shift(item, step, next_up - up)
	carried += step.length()


## It doesn't run anybody over.
func _somebody_at(front: Rect2, up: float) -> bool:
	var area := front.grow(0.22)
	var you := _world.player.position
	return area.has_point(Vector2(you.x, you.z)) and absf(you.y - up) < 1.4 or _world.minds().any(func(m: CatMind) -> bool: return area.has_point(m._here()) and absf(m.cat.position.y - up) < 1.4)


func _shift(item: Dictionary, step: Vector2, higher: float) -> void:
	var was := Tiles.at(World.spot_of(item))
	var to := World.spot_of(item) + step
	if Tiles.at(to) != was: # it goes over into the next tile
		var node := _world.tiles.remove(item, true)
		item.at = [to.x, to.y]
		_world.tiles.add(item, node)
	else:
		item.at = [to.x, to.y]
	if item.has("way"):
		var there := place_on(to, item.up + higher)
		if not there.is_empty():
			_stand(item, there)
	elif item.has("up"):
		item.up += higher
	var seen := _world.tiles.node_of(item)
	if seen:
		seen.transform = World.rest_of(item)
	for on_it: Dictionary in _world.stacks.of(item):
		_shift(on_it, step, higher)


## It stands still now, and takes up room again.
func _stop(g: Dictionary) -> void:
	g.waits = 0.5
	if not g.goes:
		return
	g.goes = false
	if not g.item.has("way"):
		_world.ground.add(World.area_of(g.item))
	_world.tiles.moved(g.item)
