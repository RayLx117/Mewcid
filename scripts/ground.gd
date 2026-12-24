class_name Ground
extends RefCounted
## Knows what stands where. Nothing gets built without a plot from here, which is what
## keeps pieces from overlapping, blocking a way through, or trapping anyone.
##
## The world has no edge. This only covers the part in use, and grows when that fills up.

const CELL := 0.5
const GROW := 12.0        # metres added on every side at a time
const TILE := 10.0        # plots are looked up by square tiles, so more of them costs nothing
const BODY := 0.62        # how much room the cat needs around it
const GAP := 1.5          # always left free between two plots

## How far it reaches from the middle, for now.
var extent := 30.0
var changes := 0               # goes up whenever a way could have opened or closed

var _grid := AStarGrid2D.new()
var _tiles := {}               # Vector2i -> plots touching it: [area, walk over, passable gap]
var _worn := {}
var _paved := {}               # Vector2i cells with a path on them
var _carpets := {}             # and with a carpet: how many
var _moving := {}              # cells of floor that moves: nobody just walks along there, see Movers.quicker
var _closed := {}              # corners nobody could get out of again: how many times closed


func _init() -> void:
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_rebuild()


func _rebuild() -> void:
	var cells := int(extent / CELL)
	_grid.region = Rect2i(-cells, -cells, cells * 2 + 1, cells * 2 + 1)
	_grid.update()
	_grid.fill_weight_scale_region(_grid.region, 1.35) # paths are nicer to walk on
	for c: Vector2i in _worn:
		if _grid.region.has_point(c):
			_grid.set_point_weight_scale(c, 1.12)
	for c: Vector2i in _paved.keys() + _carpets.keys():
		if _grid.region.has_point(c):
			_grid.set_point_weight_scale(c, 1.0)
	for c: Vector2i in _moving:
		if _grid.region.has_point(c):
			_grid.set_point_weight_scale(c, 1.6)
	for plot: Array in all_plots():
		if not plot[1]:
			_grid.fill_solid_region(_cells(plot[0].grow(BODY)), true)
	for c: Vector2i in _closed:
		if _grid.region.has_point(c):
			_grid.set_point_solid(c, true)


## In one go, however far it has to reach: every rebuild takes a moment.
func grow(to := 0.0) -> void:
	extent += GROW
	while extent < to:
		extent += GROW
	_rebuild()


## walk_over: can be walked on. gap: room kept free around it.
func add(area: Rect2, walk_over := false, gap := GAP) -> void:
	var far := maxf(maxf(-area.position.x, -area.position.y), maxf(area.end.x, area.end.y)) + 1.0
	if far > extent and not walk_over:
		grow(far)
	var plot := [area, walk_over, gap]
	changes += 1
	for t in _tiles_of(area):
		if not _tiles.has(t):
			_tiles[t] = []
		_tiles[t].append(plot)
	if not walk_over:
		_grid.fill_solid_region(_cells(area.grow(BODY)), true)


## Takes a plot away again. False if there is none like it.
func remove(area: Rect2) -> bool:
	var found := []
	changes += 1
	for t in _tiles_of(area):
		for plot: Array in _tiles.get(t, []):
			if found.is_empty() and plot[0].is_equal_approx(area):
				found = plot
		if not found.is_empty() and _tiles.has(t):
			_tiles[t] = _tiles[t].filter(func(p: Array) -> bool: return not is_same(p, found))
	if found.is_empty():
		return false
	if not found[1]:
		_grid.fill_solid_region(_cells(area.grow(BODY)), false)
		for plot in plots_near(area.grow(BODY * 2.0 + CELL)):
			if not plot[1]:
				_grid.fill_solid_region(_cells(plot[0].grow(BODY)), true)
		for c: Vector2i in _closed:
			_grid.set_point_solid(c, true)
	return true


## Corners that walls have cut off: free, but with no way in from there. Every one of them within an area.
func cut_off(area: Rect2, from: Vector2) -> Array[Vector2i]:
	var cells := _cells(area)
	var reached := _flood(_cell(nearest_free(from)), Rect2i(), cells.grow(24))
	var out: Array[Vector2i] = []
	for x in range(cells.position.x, cells.end.x):
		for y in range(cells.position.y, cells.end.y):
			var c := Vector2i(x, y)
			if not _grid.is_point_solid(c) and not reached.has(c):
				out.append(c)
	return out


## Nobody goes there until they're opened again.
func close(cells: Array[Vector2i]) -> void:
	changes += 1
	for c in cells:
		_closed[c] = _closed.get(c, 0) + 1
		if _grid.region.has_point(c):
			_grid.set_point_solid(c, true)


func open_up(cells: Array[Vector2i]) -> void:
	changes += 1
	for c in cells:
		_closed[c] = _closed.get(c, 1) - 1
		if _closed[c] <= 0:
			_closed.erase(c)
			var p := Vector2(c) * CELL
			if _grid.region.has_point(c) and not plots_near(Rect2(p, Vector2.ZERO).grow(BODY + CELL)).any(func(plot: Array) -> bool: return not plot[1] and _cells(plot[0].grow(BODY)).has_point(c)):
				_grid.set_point_solid(c, false)


## Every plot touching an area, each once.
func plots_near(area: Rect2) -> Array:
	var out := []
	for t in _tiles_of(area):
		for plot: Array in _tiles.get(t, []):
			if plot[0].intersects(area, true) and not out.any(func(p: Array) -> bool: return is_same(p, plot)):
				out.append(plot)
	return out


func all_plots() -> Array:
	var out := []
	for t: Vector2i in _tiles:
		for plot: Array in _tiles[t]:
			if _tiles_of(plot[0])[0] == t: # counted in its first tile only
				out.append(plot)
	return out


static func _tiles_of(area: Rect2) -> Array[Vector2i]:
	var from := Vector2i((area.position / TILE).floor())
	var to := Vector2i((area.end / TILE).floor())
	var out: Array[Vector2i] = []
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			out.append(Vector2i(x, y))
	return out


## True if nothing else is, or is reserved, within the usual gap.
func is_free(area: Rect2, less := 0.0) -> bool:
	if not Rect2(-extent, -extent, extent * 2, extent * 2).grow(-2.0).encloses(area):
		return false
	for t in _tiles_of(area.grow(GAP)):
		for plot: Array in _tiles.get(t, []):
			if plot[0].grow(maxf(plot[2] - less, 0.0)).intersects(area):
				return false
	return true


## True if nothing stands there. Streets, carpets and lawns are floor: they only keep their own things off those, you don't have to.
func is_bare(area: Rect2, gap := 0.0) -> bool:
	if not Rect2(-extent, -extent, extent * 2, extent * 2).grow(-2.0).encloses(area):
		return false
	return not plots_near(area.grow(gap)).any(func(plot: Array) -> bool: return not plot[1])


## True if building here leaves every way through open. If you can still get from any place
## next to the new thing to any other place next to it, then nobody is cut off. detour: how many cells the way about it may take.
func keeps_ways_open(area: Rect2, detour := 12) -> bool:
	var closed := _cells(area.grow(BODY))
	var rim: Array[Vector2i] = []
	var around := closed.grow(1)
	for x in range(around.position.x, around.end.x):
		for y in range(around.position.y, around.end.y):
			var c := Vector2i(x, y)
			if not closed.has_point(c) and _grid.region.has_point(c) and not _grid.is_point_solid(c):
				rim.append(c)
	if rim.is_empty():
		return false
	var wants := {}
	for c in rim:
		wants[c] = true
	_flood(rim[0], closed, closed.grow(detour), wants)
	return wants.is_empty()


## How many squares can be walked to from here.
func reachable(from: Vector2) -> int:
	return _flood(_cell(nearest_free(from)), Rect2i(), _grid.region).size()


## In the middle of a path, a street or a floor that moves. Things of theirs are better off beside it.
func is_on_a_way(area: Rect2) -> bool:
	var r := _cells(area)
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			var c := Vector2i(x, y)
			if _paved.has(c) or _moving.has(c):
				return true
	return false


func is_moving(p: Vector2) -> bool:
	return _moving.has(_cell(p))


## A free spot of this size, as near to a place as possible. Vector2.INF if there is none.
func find_plot(size: Vector2, near: Vector2, avoid: Array[Vector2], rng: RandomNumberGenerator) -> Vector2:
	for ring in 26:
		for i in 10:
			var reach := 1.5 + ring * 2.0
			var spot := near + Vector2.from_angle(rng.randf() * TAU) * reach * rng.randf_range(0.6, 1.1)
			spot = spot.snappedf(0.25)
			var area := Rect2(spot - size * 0.5, size)
			if not is_free(area) or ring < 18 and is_on_a_way(area) or Town.LOBBY.intersects(area):
				continue
			var crowded := false
			for p in avoid:
				crowded = crowded or area.grow(1.0).has_point(p)
			if not crowded and keeps_ways_open(area):
				return spot
		if ring == 16 and extent < 400.0:
			grow() # full; the world gets a little bigger
	return Vector2.INF


## A walkable route, or an empty one. "around" is something temporary to walk around.
func path(from: Vector2, to: Vector2, around := Vector2.INF) -> PackedVector2Array:
	var changed: Array[Vector2i] = []
	if around.is_finite():
		var r := _cells(Rect2(around, Vector2.ZERO).grow(1.0))
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				var c := Vector2i(x, y)
				if not _grid.is_point_solid(c):
					_grid.set_point_solid(c, true)
					changed.append(c)
	var points := _straighten(_grid.get_point_path(_cell(nearest_free(from)), _cell(nearest_free(to))))
	for c in changed:
		_grid.set_point_solid(c, false)
	return points


## Leaves out the corners nobody would walk: straight ahead where that's free, and no harder to walk on.
func _straighten(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var out := PackedVector2Array([points[0]])
	var i := 0
	while i < points.size() - 1:
		var best := i + 1
		var cost := 0.0
		for k in range(i + 1, mini(i + 25, points.size())):
			cost += points[k].distance_to(points[k - 1]) * _grid.get_point_weight_scale(_cell(points[k]))
			if k > i + 1:
				var line := _cost_of(points[i], points[k])
				if line <= cost * 1.03 + 0.05:
					best = k
		out.append(points[best])
		i = best
	return out


## What it takes to walk straight there. INF if something is in between.
func _cost_of(a: Vector2, b: Vector2) -> float:
	var n := maxi(ceili(a.distance_to(b) / (CELL * 0.4)), 1)
	var sum := 0.0
	for i in n + 1:
		var c := _cell(a.lerp(b, float(i) / n))
		if _grid.is_point_solid(c):
			return INF
		sum += _grid.get_point_weight_scale(c)
	return sum / (n + 1) * a.distance_to(b)


## Whether somebody can walk straight from one to the other.
func is_straight(a: Vector2, b: Vector2) -> bool:
	return is_finite(_cost_of(a, b))


## Whether nothing stands between two spots: no wall, no thing. What they stand in themselves doesn't count, and neither does "but".
func nothing_between(a: Vector2, b: Vector2, but := Rect2()) -> bool:
	for plot in plots_near(Rect2(a, Vector2.ZERO).expand(b).grow(0.01)):
		if not plot[1] and not plot[0].has_point(a) and not plot[0].is_equal_approx(but) and _crosses(plot[0], a, b):
			return false
	return true


static func _crosses(r: Rect2, a: Vector2, b: Vector2) -> bool:
	var from := 0.0
	var to := 1.0
	var way := b - a
	for i in 2:
		if absf(way[i]) < 0.0001:
			if a[i] < r.position[i] or a[i] > r.end[i]:
				return false
			continue
		var t1: float = (r.position[i] - a[i]) / way[i]
		var t2: float = (r.end[i] - a[i]) / way[i]
		from = maxf(from, minf(t1, t2))
		to = minf(to, maxf(t1, t2))
	return from <= to


func is_walkable(p: Vector2) -> bool:
	return not _grid.is_point_solid(_cell(p))


## The cells of a corner that has no way out, if somebody stands in one. Empty in the open.
func pocket(p: Vector2, most := 150) -> Dictionary:
	var from := _cell(p)
	var seen := {from: true}
	var next: Array[Vector2i] = [from]
	while not next.is_empty():
		var c: Vector2i = next.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var o := c + d
			if not seen.has(o) and _grid.region.has_point(o) and not _grid.is_point_solid(o):
				if seen.size() >= most:
					return {}
				seen[o] = true
				next.append(o)
	return seen


## The nearest spot outside of such a corner.
func way_out(p: Vector2, corner: Dictionary) -> Vector2:
	var best := Vector2.INF
	var middle := _cell(p)
	for r in range(1, 30):
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var c := middle + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and not corner.has(c) and _grid.region.has_point(c) and not _grid.is_point_solid(c) and Vector2(c).distance_to(Vector2(middle)) < best.distance_to(p) / CELL and pocket(Vector2(c) * CELL).is_empty():
					best = Vector2(c) * CELL
		if best.is_finite():
			return best
	return best


## Where one can stand, as near as possible. On this side of a wall, if there is room on this side.
func nearest_free(p: Vector2) -> Vector2:
	var middle := _cell(p)
	if not _grid.is_point_solid(middle):
		return Vector2(middle) * CELL
	for r in range(1, 7):
		var best := Vector2.INF
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var c := middle + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != r or not _grid.region.has_point(c) or _grid.is_point_solid(c):
					continue
				var at := Vector2(c) * CELL
				if (not best.is_finite() or at.distance_to(p) < best.distance_to(p)) and nothing_between(p, at):
					best = at
		if best.is_finite():
			return best
	for r in 40:
		var best := Vector2.INF
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var c := middle + Vector2i(x, y)
				if _grid.region.has_point(c) and not _grid.is_point_solid(c):
					var at := Vector2(c) * CELL
					if at.distance_to(p) < best.distance_to(p) or not best.is_finite():
						best = at
		if best.is_finite():
			return best
	return p


func random_place(near: Vector2, reach: float, rng: RandomNumberGenerator) -> Vector2:
	return nearest_free(near + Vector2.from_angle(rng.randf() * TAU) * reach * sqrt(rng.randf()))


func overlaps_a_wall(area: Rect2) -> bool:
	for plot in plots_near(area):
		if not plot[1] and plot[0].grow(-0.01).intersects(area):
			return true
	return false


## Distance to the nearest thing that can't be walked through, up to 5 metres.
func room_at(p: Vector2) -> float:
	var room := 5.0
	for plot in plots_near(Rect2(p, Vector2.ZERO).grow(5.0)):
		if not plot[1]:
			room = minf(room, p.distance_to(p.clamp(plot[0].position, plot[0].end)))
	return room


# --- Paths ---------------------------------------------------------------------------------

## A tidy way between two places: straight pieces, using paths that are already there.
func plan_way(from: Vector2, to: Vector2) -> Array[Vector2i]:
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	var cells := _grid.get_id_path(_cell(nearest_free(from)), _cell(nearest_free(to)))
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	return cells


## Soft to walk on.
func carpet(area: Rect2, there: bool) -> void:
	var r := _cells(area)
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			var c := Vector2i(x, y)
			_carpets[c] = _carpets.get(c, 0) + (1 if there else -1)
			if _carpets[c] <= 0:
				_carpets.erase(c)
			_weigh(c)


func _weigh(c: Vector2i) -> void:
	if _grid.region.has_point(c):
		_grid.set_point_weight_scale(c, 1.6 if _moving.has(c) else 1.0 if _paved.has(c) or _carpets.has(c) else (1.12 if _worn.has(c) else 1.35))


## The floor moves there, or not any more.
func moves(area: Rect2, there: bool) -> void:
	var r := _cells(area)
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			var c := Vector2i(x, y)
			if there:
				_moving[c] = true
			else:
				_moving.erase(c)
			_weigh(c)


func is_paved(c: Vector2i) -> bool:
	return _paved.has(c)


func paved() -> Array:
	return _paved.keys()


## Bare floor, but nicer to walk on than the rest.
func like_walking(c: Vector2i) -> void:
	_worn[c] = true
	if _grid.region.has_point(c) and not _paved.has(c):
		_weigh(c)


## A stone of path. Nothing gets built on it.
func pave(c: Vector2i) -> void:
	if _paved.has(c):
		return
	_paved[c] = true
	_weigh(c)
	add(Rect2(Vector2(c) * CELL, Vector2.ZERO).grow(CELL * 0.5), true, 0.7)


func _cell(p: Vector2) -> Vector2i:
	var r := _grid.region
	return Vector2i((p / CELL).round()).clamp(r.position, r.end - Vector2i.ONE)


func _cells(area: Rect2) -> Rect2i:
	var from := Vector2i((area.position / CELL).ceil())
	var to := Vector2i((area.end / CELL).floor())
	return Rect2i(from, to - from + Vector2i.ONE).intersection(_grid.region)


## wants: once it was at all of these (they are taken out of it), nobody needs to know the rest.
func _flood(start: Vector2i, closed: Rect2i, within: Rect2i, wants := {}) -> Dictionary:
	var seen := {start: true}
	var looks := not wants.is_empty()
	wants.erase(start)
	var todo: Array[Vector2i] = [start]
	var next := 0
	while next < todo.size() and not (looks and wants.is_empty()):
		var c := todo[next] # the nearest ones first
		next += 1
		for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + dir
			if not seen.has(n) and within.has_point(n) and _grid.region.has_point(n) and not _grid.is_point_solid(n) and not closed.has_point(n):
				seen[n] = true
				todo.append(n)
				if looks:
					wants.erase(n)
	return seen
