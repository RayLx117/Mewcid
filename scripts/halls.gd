class_name Halls
extends Node3D
## The ways between places that get walked most. Whoever walks them rolls out a long carpet there, and later stands a few
## things along it: lights, pillars, or walls that make it a real hallway. Nothing gets built on them.
##
## They aren't planned from above. They go where the animals went anyway.

const TOWER := -1              # what the middle of everything counts as, next to the ids of places
const TILE := Flooring.TILE * 4.0 # the big tiles of the floor. Carpets and places lie along their lines
const SHIFT := Flooring.SHIFT * 0.25
const WIDE := [3, 2]           # tiles across. The narrow one is for where the other doesn't fit
const INLET := TILE            # metres, the piece that leads in through a door
const LANE := Rect2(-3.995, -3.74, 8.5, 8.5) # what is kept free for the four ways out of the middle. How wide they are: WayLook.SIZES
const WALKS := 5.0             # how often a way has to be walked before it's worth a carpet
const SHORTEST := 5.0
const LONGEST := 42.0
const INSIDE := 2.4            # metres that stay open behind an opening that isn't the door
const APART := 3.2             # tiles between two places that can still open into each other
const MOST := 60
const BESIDE := [["lamp"], ["pillar"], ["wall", "window", "wall"], ["low wall", "lamp"], ["posts"], ["lights"], ["hedge", "lamp"], []]
const THIN := ["lamp", "pillar", "posts"] # may stand on the edge of the carpet itself

## {"id", "a", "b": places, "wide": metres, "runs": pieces of carpet, each its corners as [x, y, x, y ..], "doors": places it leads into,
##  "ins": openings it made itself, [place, x, y] each, "open": it is only the step from one place into the next,
##  "colors": three, "pattern", "beside": which of BESIDE, "laid": metres, "by"}
var list: Array[Dictionary] = []
var walks := {}                # "a b" -> how often lately

var _world: World
var _shown := {}               # id -> [MeshInstance3D, where it starts, where it ends], in metres of the whole
var _roll: MeshInstance3D      # what isn't unrolled yet


func setup(world: World) -> void:
	_world = world


# --- Where they go -------------------------------------------------------------------------

func place_at(p: Vector2) -> int:
	if maxf(absf(p.x), absf(p.y)) < Computer.PLAZA + 2.5:
		return TOWER
	for part in _world.order.parts:
		if Order.area(part).grow(1.6).has_point(p):
			return int(part.id)
	return -2


static func _key(a: int, b: int) -> String:
	return "%d %d" % [mini(a, b), maxi(a, b)]


## Somebody sets out from here to there.
func walked(from: Vector2, to: Vector2) -> void:
	var a := place_at(from)
	var b := place_at(to)
	if a == b or a == -2 or b == -2:
		return
	var key := _key(a, b)
	walks[key] = minf(walks.get(key, 0.0) + 1.0, 200.0)
	if walks.size() > 150: # what nobody walks any more is forgotten
		for k: String in walks.keys():
			walks[k] -= 1.0
			if walks[k] <= 0.0:
				walks.erase(k)


func between(a: int, b: int) -> Dictionary:
	for h in list:
		if _key(h.a, h.b) == _key(a, b):
			return h
	return {}


func by_id(id: int) -> Dictionary:
	for h in list:
		if int(h.id) == id:
			return h
	return {}


## The way that deserves a carpet most, to this animal: [a, b], or nothing.
func worth_it(order: Order) -> Array:
	var best := []
	var top := WALKS - 0.01
	if list.size() >= MOST:
		return []
	for key: String in walks:
		if walks[key] <= top:
			continue
		var a := int(key.get_slice(" ", 0))
		var b := int(key.get_slice(" ", 1))
		if not between(a, b).is_empty():
			continue
		var mine := false
		var there := true
		for id: int in [a, b]:
			var p := order.part(id)
			there = there and (id == TOWER and _world.friend == null or not p.is_empty()) # with a builder around, streets lead to the middle
			mine = mine or (not p.is_empty() and (Order.keeper_of(p) == order.whose or order.whose == "raccoon")) # carpets are his business
		if there and mine:
			top = walks[key]
			best = [a, b]
	return best


static func tile_of(p: Vector2) -> Vector2i:
	return Vector2i((p / TILE + SHIFT).floor())


static func corner_of(t: Vector2i) -> Vector2:
	return (Vector2(t) - SHIFT) * TILE


## Works out how it would lie, or nothing if it can't.
func plan(a: int, b: int, order: Order, rng: RandomNumberGenerator) -> Dictionary:
	walks.erase(_key(a, b)) # if it comes to nothing, it has to be walked again first
	var id := 1
	for h in list:
		id = maxi(id, int(h.id) + 1)
	var out := {"id": id, "a": a, "b": b, "wide": 0.0, "runs": [], "doors": [], "ins": [], "colors": _colors(a, b, order, rng), "pattern": rng.randi() % 5, "beside": _taste(order, rng), "laid": 0.0, "by": order.whose}
	var step := _step_across(a, b, order)
	if not step.is_empty():
		out.merge(step, true)
		return out
	for wide: int in WIDE:
		var points := _way(a, b, wide, order)
		var other := _shorter(a, b, wide, order, points)
		if not other.is_empty():
			points = other.points
			out.ins = other.ins
			out.used = [other.of] # it leaves that one by another side
		if points.is_empty():
			continue
		out.wide = wide * TILE
		if length_of(points) > minf(LONGEST, points[0].distance_to(points[-1]) * 2.5 + 12.0): # that isn't how anybody walks
			return {}
		out.runs = _fresh(points, out.wide)
		break
	if out.wide == 0.0:
		return {}
	for part: int in [a, b]:
		if part != TOWER and not out.get("used", []).has(part) and not list.any(func(h: Dictionary) -> bool: return h.doors.has(part)):
			out.doors.append(part)
	out.erase("used")
	return out


# --- Other ways in ---------------------------------------------------------------------------
# A place begins with one door. When a way would lead around half of it, whoever lives there opens another side, and
# two places next to each other can open into each other. Only where nothing stands, and from then on it stays open.

## Everywhere one can walk into a place: the door first.
func openings_of(p: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = [Order.door(p)]
	for h in list:
		for row: Array in h.get("ins", []):
			if int(row[0]) == int(p.id):
				out.append(Vector2(row[1], row[2]))
	return out


## Which way is out, at an opening.
static func _out_of(p: Dictionary, at: Vector2) -> Vector2:
	var r := Order.area(p)
	var best := Vector2.UP
	var top := INF
	for row: Array in [[Vector2.LEFT, r.position.x - at.x], [Vector2.RIGHT, at.x - r.end.x], [Vector2.UP, r.position.y - at.y], [Vector2.DOWN, at.y - r.end.y]]:
		if absf(row[1] - 0.5) < top:
			top = absf(row[1] - 0.5)
			best = row[0]
	return best


static func _way_in(p: Dictionary, at: Vector2) -> Rect2:
	return _inward(-_out_of(p, at), at)


static func _inward(into: Vector2, at: Vector2) -> Rect2:
	return Rect2(at, Vector2.ZERO).expand(at + into * (0.5 + INSIDE)).grow(0.85)


func _can_open(p: Dictionary, at: Vector2) -> bool:
	return _is_open(-_out_of(p, at), at)


func _is_open(into: Vector2, at: Vector2) -> bool:
	return not _world.ground.plots_near(_inward(into, at).grow(0.3)).any(func(plot: Array) -> bool: return not plot[1] and plot[2] != Buildings.NOTE) # the raccoon can cut a door into a wall of his


## Where another opening could be on that side: in the middle or a few tiles from it.
func _could_open(p: Dictionary, side: Vector2) -> Vector2:
	var r := Order.area(p)
	var middle := r.get_center() + side * (r.size * 0.5 + Vector2.ONE * 0.5)
	for off: int in [0, 1, -1, 2, -2]:
		var at := middle + side.orthogonal().abs() * off * TILE
		if absf((at - r.get_center()).dot(side.orthogonal())) < r.size.dot(side.orthogonal().abs()) * 0.5 - TILE * 1.4 and _can_open(p, at):
			return at
	return Vector2.INF


## Another opening, if that saves a good part of the way: {"points", "ins"}, or nothing.
func _shorter(a: int, b: int, wide: int, order: Order, usual: PackedVector2Array) -> Dictionary:
	var best := {}
	var top := length_of(usual) * 0.65 if not usual.is_empty() else LONGEST
	for pair: Array in [[a, b], [b, a]]:
		var p := order.part(pair[0])
		if p.is_empty():
			continue
		var other := order.part(pair[1])
		var to := (Order.area(other).get_center() if not other.is_empty() else Vector2.ZERO) - Order.area(p).get_center()
		var known := openings_of(p)
		var tries := []
		for at in known.slice(1):
			if _out_of(p, at).dot(to) > 0.0:
				tries.append([at, false])
		for side: Vector2 in [Vector2(signf(to.x), 0), Vector2(0, signf(to.y))]:
			if side != Vector2.ZERO and absf(to.dot(side)) > to.length() * 0.35 and known.size() < 4 and not known.any(func(k: Vector2) -> bool: return _out_of(p, k) == side):
				var at := _could_open(p, side)
				if at.is_finite():
					tries.append([at, true])
		for row: Array in tries:
			var points := _way(a, b, wide, order, {pair[0]: row[0]})
			if not points.is_empty() and length_of(points) < top:
				top = length_of(points)
				best = {"points": points, "of": pair[0], "ins": [[pair[0], snappedf(row[0].x, 0.001), snappedf(row[0].y, 0.001)]] if row[1] else []}
	return best


## Two places right beside each other, with nothing in between: they open into each other.
func _step_across(a: int, b: int, order: Order) -> Dictionary:
	var p := order.part(a)
	var q := order.part(b)
	if p.is_empty() or q.is_empty():
		return {}
	return _step_between(p, Order.area(p), q, Order.area(q), order)


## Would a new place there open into this one?
func could_step(p: Dictionary, spot: Rect2) -> bool:
	return not _step_between(p, Order.area(p), {}, spot, _world.order).is_empty()


func _step_between(p: Dictionary, r: Rect2, q: Dictionary, s: Rect2, order: Order) -> Dictionary:
	var a := int(p.id)
	var b := int(q.get("id", -5)) # -5: it isn't there yet
	var wide: float = WIDE[1] * TILE
	for i in 2: # beside each other, or one behind the other
		var first := r if r.position[i] < s.position[i] else s
		var second := s if r.position[i] < s.position[i] else r
		var from := first.end[i]
		var to := second.position[i]
		var low := maxf(r.position[1 - i], s.position[1 - i])
		var high := minf(r.end[1 - i], s.end[1 - i])
		if to - from < 0.5 or to - from > APART * TILE or high - low < wide - 0.05:
			continue
		var spots := []
		for k in roundi((high - low - wide) / TILE) + 1:
			spots.append(low + wide * 0.5 + k * TILE)
		spots.sort_custom(func(x: float, y: float) -> bool: return absf(x - (low + high) * 0.5) < absf(y - (low + high) * 0.5))
		for across: float in spots:
			var one := Vector2(from, across) if i == 0 else Vector2(across, from)
			var two := Vector2(to, across) if i == 0 else Vector2(across, to)
			var way := (two - one).normalized()
			var gap := Rect2(one, Vector2.ZERO).expand(two).grow_individual(way.y * wide * 0.5, way.x * wide * 0.5, way.y * wide * 0.5, way.x * wide * 0.5).grow(-0.05)
			if order.parts.any(func(o: Dictionary) -> bool: return Order.area(o).intersects(gap)) or list.any(func(h: Dictionary) -> bool: return _rects(h).any(func(o: Rect2) -> bool: return o.intersects(gap))) \
					or _world.ground.plots_near(gap).any(func(plot: Array) -> bool: return not plot[1]):
				continue
			var left := one + way * 0.5
			var right := two - way * 0.5
			if not _is_open(way * -1.0, left) or not _is_open(way, right):
				continue
			return {"wide": wide, "open": true, "runs": [[snappedf(one.x, 0.001), snappedf(one.y, 0.001), snappedf(two.x, 0.001), snappedf(two.y, 0.001)]],
				"ins": [[a if first == r else b, snappedf(left.x, 0.001), snappedf(left.y, 0.001)], [b if first == r else a, snappedf(right.x, 0.001), snappedf(right.y, 0.001)]]}
	return {}


## The middle line of a way, tile by tile, so that this many tiles are free all along. With few corners, along carpets that
## are there already, and never through a place.
func _way(a: int, b: int, wide: int, order: Order, through := {}) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	var far := ceili((_world.order.reach() + 14.0) / TILE)
	grid.region = Rect2i(-far, -far, far * 2 + 1, far * 2 + 1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.update()
	grid.fill_weight_scale_region(grid.region, 1.7)
	# A tile here stands for the block that begins with it.
	var back := wide - 1
	for h in list:
		for r in _rects(h):
			grid.fill_weight_scale_region(_tiles_in(r, 0).intersection(grid.region), 1.0)
	var closed: Array[Rect2] = []
	for p in order.parts:
		closed.append(Order.area(p))
	for plot in _world.ground.all_plots():
		if not plot[1]:
			closed.append(plot[0])
	closed.append(Rect2(-Computer.PLAZA, -Computer.PLAZA, Computer.PLAZA * 2.0, Computer.PLAZA * 2.0))
	for r in closed:
		grid.fill_solid_region(_tiles_in(r, back).intersection(grid.region), true)
	var ends: Array[Vector2i] = []
	for pair: Array in [[a, b], [b, a]]:
		var p := order.part(pair[0])
		var tile := Vector2i.MAX
		if p.is_empty():
			var door: Vector2 = through.get(pair[1], Order.door(order.part(pair[1])))
			var side := Vector2(0, signf(door.y)) if absf(door.y) > absf(door.x) else Vector2(signf(door.x), 0)
			tile = _beside_line(side * Computer.PLAZA, side, wide, grid)
		else:
			var at: Vector2 = through.get(pair[0], Order.door(p))
			var side := _out_of(p, at)
			tile = _beside_line(at - side * 0.5, side, wide, grid)
		if tile == Vector2i.MAX:
			return []
		ends.append(tile)
	var tiles := grid.get_id_path(ends[0], ends[1])
	if tiles.is_empty():
		return []
	tiles = _straighter(tiles, grid)
	var points: PackedVector2Array = []
	for t in tiles:
		_put(points, corner_of(t) + Vector2.ONE * wide * TILE * 0.5)
	if points.size() < 2: # two doors that look at each other
		return PackedVector2Array([points[0] - Vector2(wide * TILE * 0.5, 0), points[0] + Vector2(wide * TILE * 0.5, 0)])
	# The ends reach to the edge of their block.
	points[0] -= (points[1] - points[0]).normalized() * wide * TILE * 0.5
	points[-1] += (points[-1] - points[-2]).normalized() * wide * TILE * 0.5
	return points


## Every tile an area touches, and as many before it.
static func _tiles_in(r: Rect2, before: int) -> Rect2i:
	var from := tile_of(r.position + Vector2.ONE * 0.12) - Vector2i.ONE * before
	return Rect2i(from, tile_of(r.end - Vector2.ONE * 0.12) - from + Vector2i.ONE)


## The free block right in front of a door, or one a little further along.
func _beside_line(at: Vector2, side: Vector2, wide: int, grid: AStarGrid2D) -> Vector2i:
	var middle := at + side * wide * TILE * 0.5
	var first := Vector2i(((middle - Vector2.ONE * wide * TILE * 0.5) / TILE + SHIFT).round())
	var along := Vector2i(side.orthogonal().round())
	for away: Vector2i in [Vector2i.ZERO, along, -along, Vector2i(side), Vector2i(side) + along, Vector2i(side) - along]:
		var t := first + away
		if grid.region.has_point(t) and not grid.is_point_solid(t):
			return t
	return Vector2i.MAX


## From each corner as far ahead as one straight piece, or two with a corner between them, can reach.
func _straighter(tiles: Array[Vector2i], grid: AStarGrid2D) -> Array[Vector2i]:
	var out: Array[Vector2i] = [tiles[0]]
	var i := 0
	while i < tiles.size() - 1:
		var best := i + 1
		var corner := tiles[i]
		for j in range(tiles.size() - 1, i + 1, -1):
			var a := tiles[i]
			var b := tiles[j]
			var before := _cost(tiles.slice(i, j + 1), grid)
			for c: Vector2i in [Vector2i(b.x, a.y), Vector2i(a.x, b.y)]:
				if best == i + 1 and _is_clear(a, c, grid) and _is_clear(c, b, grid) and _cost(_line(a, c) + _line(c, b), grid) < before * 1.25 + 2.0:
					corner = c
					best = j
			if best > i + 1:
				break
		if corner != tiles[i]:
			out.append(corner)
		out.append(tiles[best])
		i = best
	return out


static func _line(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var step := (b - a).sign()
	while a != b:
		a += step
		out.append(a)
	return out


static func _cost(tiles: Array[Vector2i], grid: AStarGrid2D) -> float:
	var sum := 0.0
	for t in tiles:
		sum += grid.get_point_weight_scale(t)
	return sum


static func _is_clear(a: Vector2i, b: Vector2i, grid: AStarGrid2D) -> bool:
	return _line(a, b).all(func(t: Vector2i) -> bool: return not grid.is_point_solid(t))


## What goes along it. Whoever likes edges builds walls, whoever likes to see far leaves it open.
func _taste(order: Order, rng: RandomNumberGenerator) -> int:
	var all := []
	var sum := 0.0
	for i in BESIDE.size():
		var walled: bool = BESIDE[i].has("wall")
		var w := maxf(0.6 + order.eye.edge * 1.4 - order.eye.view * 0.5, 0.05) if walled else (maxf(0.5 + order.eye.room * 0.6, 0.1) if BESIDE[i].is_empty() else 0.7)
		all.append(w)
		sum += w
	var r := rng.randf() * sum
	for i in all.size():
		r -= all[i]
		if r <= 0.0:
			return i
	return 0


## In the colors of the places it joins, but quiet.
func _colors(a: int, b: int, order: Order, rng: RandomNumberGenerator) -> Array:
	var out := []
	for id: int in [a, b]:
		var p := order.part(id)
		out.append(Color(str(p.color)) if not p.is_empty() else Color.from_ok_hsl(rng.randf(), 0.4, 0.5))
	return [_cloth(out[1], 0.44), _cloth(out[0], 0.58), _cloth(out[1].lerp(out[0], 0.5), 0.79)]


static func _cloth(c: Color, light: float) -> String:
	return Color.from_ok_hsl(c.ok_hsl_h, clampf(c.ok_hsl_s * 0.55, 0.12, 0.36), light).to_html(false)


static func length_of(points: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, points.size()):
		sum += points[i].distance_to(points[i - 1])
	return sum


static func corners(run: Array) -> PackedVector2Array:
	var out: PackedVector2Array = []
	for i in range(0, run.size() - 1, 2):
		out.append(Vector2(run[i], run[i + 1]))
	return out


## The whole of it, one piece after the other.
static func long_of(h: Dictionary) -> float:
	var sum := 0.0
	for run: Array in h.runs:
		sum += length_of(corners(run))
	return sum


## Where it is that far along: [spot, direction].
static func at_length(h: Dictionary, s: float) -> Array:
	var out := [Vector2.ZERO, Vector2.DOWN]
	for run: Array in h.runs:
		var points := corners(run)
		var long := length_of(points)
		out = [spot_along(points, s), heading_along(points, s)]
		if s <= long:
			break
		s -= long
	return out


static func _put(out: PackedVector2Array, p: Vector2) -> void:
	if not out.is_empty() and out[-1].distance_to(p) < 0.02:
		return
	if out.size() > 1:
		var before := out[-1] - out[-2]
		var now := p - out[-1]
		if absf(before.cross(now)) < 0.001: # straight on, or straight back
			out[-1] = p
			if out[-1].distance_to(out[-2]) < 0.02:
				out.remove_at(out.size() - 1)
			return
	out.append(p)


## Where another carpet lies already, it doesn't need a second one. What is left, in pieces.
func _fresh(points: PackedVector2Array, wide: float) -> Array:
	var long := length_of(points)
	var out := []
	var from := -1.0
	var s := 0.0
	while s <= long + 0.01:
		var there := covered(spot_along(points, s))
		if not there and from < 0.0:
			from = s
		if from >= 0.0 and (there or s >= long - 0.01):
			var to := s if not there else s - TILE * 0.25
			if to - from > (wide * 0.7 if from > 0.0 or to < long - 0.1 else SHORTEST - 0.1):
				out.append(_cut(points, from, to))
			from = -1.0
		s += TILE * 0.25
	return out


static func _cut(points: PackedVector2Array, from: float, to: float) -> Array:
	var some: PackedVector2Array = [spot_along(points, from)]
	var s := 0.0
	for i in range(1, points.size()):
		s += points[i].distance_to(points[i - 1])
		if s > from + 0.02 and s < to - 0.02:
			some.append(points[i])
	some.append(spot_along(points, to))
	var flat := []
	for p in some:
		flat.append_array([snappedf(p.x, 0.001), snappedf(p.y, 0.001)])
	return flat


func covered(p: Vector2) -> bool:
	return list.any(func(h: Dictionary) -> bool: return _rects(h).any(func(r: Rect2) -> bool: return r.has_point(p)))


static func spot_along(points: PackedVector2Array, s: float) -> Vector2:
	for i in range(1, points.size()):
		var piece := points[i].distance_to(points[i - 1])
		if s <= piece or i == points.size() - 1:
			return points[i - 1].lerp(points[i], clampf(s / maxf(piece, 0.001), 0.0, 1.0))
		s -= piece
	return points[0] if not points.is_empty() else Vector2.ZERO


static func heading_along(points: PackedVector2Array, s: float) -> Vector2:
	for i in range(1, points.size()):
		var piece := points[i].distance_to(points[i - 1])
		if s <= piece or i == points.size() - 1:
			return (points[i] - points[i - 1]).normalized()
		s -= piece
	return Vector2.DOWN


# --- Laying it -----------------------------------------------------------------------------

func add(h: Dictionary) -> void:
	list.append(h)
	for r in _rects(h):
		_world.ground.add(r, true, 0.3)
		_world.ground.carpet(r, true)
	for r in _ways_in(h):
		_world.ground.add(r, true, 0.35)
	_show(h)


## Rolls it up again.
func take_up(h: Dictionary) -> void:
	for r in _rects(h):
		_world.ground.remove(r)
		_world.ground.carpet(r, false)
	for r in _ways_in(h):
		_world.ground.remove(r)
	for row: Array in _shown.get(int(h.id), []):
		row[0].queue_free()
	_shown.erase(int(h.id))
	list.erase(h)


func _ways_in(h: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for row: Array in h.get("ins", []):
		var p := _world.order.part(int(row[0]))
		if not p.is_empty():
			out.append(_way_in(p, Vector2(row[1], row[2])))
	return out


## A place is gone, and the ways to it with it. Returns what stood along them.
func forget_place(id: int) -> Array[Dictionary]:
	var left: Array[Dictionary] = []
	for h: Dictionary in list.duplicate():
		if int(h.a) == id or int(h.b) == id:
			left.append_array(beside(h))
			take_up(h)
	return left


static func _rects(h: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for run: Array in h.runs:
		var points := corners(run)
		for i in range(1, points.size()):
			var r := Rect2(points[i - 1], Vector2.ZERO).expand(points[i])
			var side: Vector2 = Vector2(0, 1) if absf(points[i].x - points[i - 1].x) > absf(points[i].y - points[i - 1].y) else Vector2(1, 0)
			r = r.grow_individual(side.x * h.wide * 0.5, side.y * h.wide * 0.5, side.x * h.wide * 0.5, side.y * h.wide * 0.5)
			# A corner is half in one piece and half in the other.
			var way: Vector2 = (points[i] - points[i - 1]).normalized() * h.wide * 0.5
			if i < points.size() - 1:
				r = r.expand(r.get_center() + way * (1.0 + r.size.dot(way.abs().normalized()) / h.wide))
			if i > 1:
				r = r.expand(r.get_center() - way * (1.0 + r.size.dot(way.abs().normalized()) / h.wide))
			out.append(r)
	return out


func unroll(h: Dictionary, to: float) -> void:
	var long := long_of(h)
	h.laid = snappedf(clampf(to, 0.0, long), 0.01)
	for row: Array in _shown.get(int(h.id), []):
		row[0].material_override.set_shader_parameter("laid", h.laid - row[1])
	var left: float = long - h.laid
	if left < 0.05 or not is_inside_tree():
		if _roll:
			_roll.queue_free()
			_roll = null
		return
	if _roll == null:
		_roll = MeshInstance3D.new()
		_roll.mesh = BoxMesh.new()
		_roll.material_override = preload("res://scenes/solid.tres")
		_roll.layers = 1 | 16
		_roll.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_roll.set_instance_shader_parameter("shade", 0.75)
		_roll.set_instance_shader_parameter("squares", 0.6)
		add_child(_roll)
	var thick := 0.14 + 0.07 * sqrt(left)
	var at := at_length(h, h.laid)
	var c := Color(str(h.colors[1]))
	_roll.mesh.size = Vector3(h.wide, thick, thick)
	_roll.set_instance_shader_parameter("half_size", _roll.mesh.size * 0.5)
	_roll.set_instance_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	_roll.position = Vector3(at[0].x, thick * 0.6, at[0].y)
	_roll.rotation = Vector3(-h.laid / (thick * 0.5), atan2(-at[1].x, -at[1].y), 0)


func _show(h: Dictionary) -> void:
	var rows := []
	var s := 0.0
	for run: Array in h.runs:
		var points := corners(run)
		var long := length_of(points)
		rows.append([_strip(h, points, h.wide, 0.022 + 0.0022 * (int(h.id) % 5)), s, s + long]) # where two cross, one lies on top
		s += long
	for id: Variant in h.doors: # these come with the end that leads there
		var p := _world.order.part(int(id))
		if p.is_empty():
			continue
		var side := (Order.door(p) - Order.area(p).get_center()).normalized()
		rows.append([_strip(h, PackedVector2Array([Order.door(p) - side * 0.45, _world.order.inner(p)]), INLET, 0.018), 0.0 if int(id) == int(h.a) else maxf(s - 0.2, 0.0), s])
	for row: Array in h.get("ins", []):
		var p := _world.order.part(int(row[0]))
		if p.is_empty():
			continue
		var at := Vector2(row[1], row[2])
		var side := _out_of(p, at)
		rows.append([_strip(h, PackedVector2Array([at - side * 0.45, at - side * (0.5 + INSIDE)]), INLET, 0.018), 0.0 if int(row[0]) == int(h.a) else maxf(s - 0.2, 0.0), s])
	for row: Array in rows:
		row[0].material_override.set_shader_parameter("laid", h.laid - row[1] if s > 0.0 else 1000.0)
	_shown[int(h.id)] = rows


func _strip(h: Dictionary, points: PackedVector2Array, wide: float, height: float) -> MeshInstance3D:
	var half := wide * 0.5
	var verts: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	var normals: PackedVector3Array = []
	var order: PackedInt32Array = []
	var s := 0.0
	# A corner belongs to both pieces, so the pattern turns with it.
	for i in range(1, points.size()):
		var way := (points[i] - points[i - 1]).normalized()
		var side := Vector2(-way.y, way.x)
		var piece := points[i].distance_to(points[i - 1])
		var first := verts.size()
		for at: int in [i - 1, i]:
			var bend := 0.0 # how far the mitre reaches, for the left edge
			if at > 0 and at < points.size() - 1:
				bend = (points[at] - points[at - 1]).normalized().cross((points[at + 1] - points[at]).normalized())
			for left: float in [-1.0, 1.0]:
				var on: float = -bend * left * half * (1.0 if at == i else -1.0)
				var p := points[at] + side * left * half + way * on
				verts.append(Vector3(p.x, 0.0, p.y))
				uvs.append(Vector2(left * half, s + (piece if at == i else 0.0) + on))
				normals.append(Vector3.UP)
		order.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])
		s += piece
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	var mi := MeshInstance3D.new()
	mi.mesh = ArrayMesh.new()
	mi.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/runner.gdshader")
	for i in 3:
		look.set_shader_parameter(["edge_color", "main_color", "mark_color"][i], Color(str(h.colors[i])))
	look.set_shader_parameter("wide", wide)
	look.set_shader_parameter("long", s)
	look.set_shader_parameter("grain", 1.0 if wide < 2.0 else 2.0)
	look.set_shader_parameter("pattern", int(h.pattern))
	look.set_shader_parameter("seed", float(int(h.id) % 50))
	mi.material_override = look
	mi.position.y = height
	mi.layers = 1
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = Tiles.FAR + 40.0
	add_child(mi)
	return mi


# --- What stands along it ------------------------------------------------------------------

func beside(h: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in _rects(h):
		for item in _world.items_in(r.grow(2.0)):
			if int(item.get("hall", 0)) == int(h.id) and not out.has(item):
				out.append(item)
	return out


## A hall that could do with something along it, for this animal: {"hall", "kind"}, or nothing.
func lacks(whose: String) -> Dictionary:
	for h in list:
		if (h.by != whose and whose != "raccoon") or h.get("full", false) or h.runs.is_empty() or not _world.buildings.of_hall(int(h.id)).is_empty():
			continue
		var long := long_of(h)
		var kinds: Array = BESIDE[int(h.beside)]
		var n := beside(h).filter(func(i: Dictionary) -> bool: return i.type == "furniture").size()
		if kinds.is_empty() or h.laid < long - 0.1 or long < 7.0 or n >= mini(2 + int(long / (3.2 if kinds.has("wall") else 5.0)), 9):
			continue
		return {"hall": h, "kind": kinds[n % kinds.size()]}
	return {}


## Pictures along a way: which hall of this animal's could take one more. One it has begun with comes first.
func gallery_for(whose: String, rng: RandomNumberGenerator) -> Dictionary:
	var could := []
	for h in list:
		var long := long_of(h)
		if h.by != whose or h.get("full", false) or h.runs.is_empty() or h.laid < long - 0.1 or long < 9.0:
			continue
		var n := pictures(h).size()
		if n >= mini(int(long / 3.0), 10):
			continue
		if n > 0:
			return h
		could.append(h)
	return could[rng.randi() % could.size()] if not could.is_empty() else {}


func pictures(h: Dictionary) -> Array[Dictionary]:
	return beside(h).filter(func(i: Dictionary) -> bool: return i.type == "drawing")


## Does it stand along a hall, so that it has its place although it's in none?
func has_its_place(item: Dictionary) -> bool:
	return item.type != "furniture" and item.has("hall") and not by_id(int(item.hall)).is_empty()


## Where a hall goes, in words.
func goes_to(h: Dictionary) -> String:
	for id: int in [h.b, h.a]:
		var p := _world.order.part(id)
		if not p.is_empty():
			return p.name
	return "the tower"


## Beside the carpet, now left, now right, not too even. Where there's no room beside it, thin things stand on its edge.
func spot_beside(item: Dictionary, h: Dictionary, avoid: Array, rng: RandomNumberGenerator) -> Dictionary:
	var long := long_of(h)
	var deep := Furniture.box_of(item.kind).size.z if item.type == "furniture" else World.size_of(item.merged({"turn": 0}, true)).y
	for i in 30:
		var along := at_length(h, rng.randf_range(1.0, long - 1.0))
		var way: Vector2 = along[1]
		var side := Vector2(-way.y, way.x) * (1.0 if (i + int(h.id) + beside(h).size()) % 2 == 0 else -1.0)
		var on_it: bool = i >= 14 and item.get("kind", "") in THIN
		var off: float = h.wide * 0.5 + (0.45 + deep * 0.5 if not on_it else -0.4)
		var at: Vector2 = (along[0] + side * off).snappedf(0.05)
		if _world.order.parts.any(func(p: Dictionary) -> bool: return Order.area(p).grow(0.3).has_point(at) or openings_of(p).any(func(o: Vector2) -> bool: return o.distance_to(at) < 2.4)):
			continue # that's for the place to say
		if list.any(func(o: Dictionary) -> bool: return _rects(o).any(func(r: Rect2) -> bool: return r.grow(-0.7).has_point(at))):
			continue # in a corner or a crossing it would stand in the way
		var trial := item.duplicate()
		trial.at = [at.x, at.y]
		trial.turn = World.turn_toward(at, at - side)
		var spot := World.area_of(trial)
		if avoid.any(func(a: Vector2) -> bool: return spot.grow(0.8).has_point(a)):
			continue
		var free := _world.ground.is_free(spot, 0.75)
		if on_it:
			free = not _world.ground.plots_near(spot.grow(1.0)).any(func(plot: Array) -> bool: return not plot[1])
		if free and _world.ground.keeps_ways_open(spot, 40):
			return {"part": -1, "at": at, "turn": trial.turn, "why": "", "score": 0.0, "new": false}
	if item.type == "furniture":
		h.full = true # nothing fits any more
	return {}


# --- Saving --------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"list": list.duplicate(true), "walks": walks.duplicate()}


static func is_sound(h: Variant) -> bool:
	if not h is Dictionary or not h.get("runs") is Array or h.runs.size() > 20 or not h.get("doors") is Array or not h.get("colors") is Array or h.colors.size() != 3 or not h.get("by") is String:
		return false
	for key: String in ["id", "a", "b", "pattern", "beside", "laid", "wide"]:
		if not (h.get(key) is float or h.get(key) is int) or not is_finite(h[key]):
			return false
	for run: Variant in h.runs:
		if not run is Array or run.size() < 4 or run.size() > 100 or run.size() % 2 != 0 or not run.all(func(v: Variant) -> bool: return (v is float or v is int) and absf(v) < 1000.0):
			return false
	if not h.get("ins", []) is Array or h.get("ins", []).size() > 2 or not h.get("ins", []).all(func(row: Variant) -> bool: return row is Array and row.size() == 3 and row.all(func(v: Variant) -> bool: return (v is float or v is int) and absf(v) < 1000.0)):
		return false
	return h.beside >= 0 and h.beside < BESIDE.size() and h.wide >= 1.0 and h.wide <= 8.0 and h.doors.all(func(v: Variant) -> bool: return v is float or v is int) \
			and h.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c))


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("walks") is Dictionary:
		for key: Variant in d.walks:
			if key is String and d.walks[key] is float and is_finite(d.walks[key]):
				walks[key] = d.walks[key]
	if d.get("list") is Array:
		for h: Variant in d.list.slice(0, MOST):
			if is_sound(h) and by_id(int(h.id)).is_empty():
				for key: String in ["id", "a", "b", "pattern", "beside"]:
					h[key] = int(h[key])
				h.doors = h.doors.map(func(v: Variant) -> int: return int(v))
				add(h)
