class_name Ground
extends RefCounted
## Knows what stands where. Nothing gets built without a plot from here, which is what
## keeps pieces from overlapping, blocking a way through, or trapping anyone.

const CELL := 0.5
const EXTENT := 30.0      # the world is this many metres in every direction from the middle
const BODY := 0.62        # how much room the cat needs around it
const GAP := 1.5          # always left free between two plots

var _grid := AStarGrid2D.new()
var _walls: Array[Rect2] = []  # can't be walked through
var _plots: Array[Rect2] = []  # can't be built on (walls included)


func _init() -> void:
	var cells := int(EXTENT / CELL)
	_grid.region = Rect2i(-cells, -cells, cells * 2 + 1, cells * 2 + 1)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()


func add(area: Rect2, walk_over := false) -> void:
	_plots.append(area)
	if not walk_over:
		_walls.append(area)
		_grid.fill_solid_region(_cells(area.grow(BODY)), true)


## True if nothing else is, or is reserved, within the usual gap.
func is_free(area: Rect2) -> bool:
	if not Rect2(-EXTENT, -EXTENT, EXTENT * 2, EXTENT * 2).grow(-2.0).encloses(area):
		return false
	for plot in _plots:
		if plot.grow(GAP).intersects(area):
			return false
	return true


## True if building here leaves every way through open. If you can still get from any place
## next to the new thing to any other place next to it, then nobody is cut off.
func keeps_ways_open(area: Rect2) -> bool:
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
	var reached := _flood(rim[0], closed, closed.grow(12))
	for c in rim:
		if not reached.has(c):
			return false
	return true


## How many squares can be walked to from here.
func reachable(from: Vector2) -> int:
	return _flood(_cell(nearest_free(from)), Rect2i(), _grid.region).size()


## A free spot of this size, as near to a place as possible. Vector2.INF if there is none.
func find_plot(size: Vector2, near: Vector2, avoid: Array[Vector2], rng: RandomNumberGenerator) -> Vector2:
	for ring in 14:
		for i in 10:
			var reach := 1.5 + ring * 2.0
			var spot := near + Vector2.from_angle(rng.randf() * TAU) * reach * rng.randf_range(0.6, 1.1)
			spot = spot.snappedf(0.25)
			var area := Rect2(spot - size * 0.5, size)
			if not is_free(area):
				continue
			var crowded := false
			for p in avoid:
				crowded = crowded or area.grow(1.0).has_point(p)
			if not crowded and keeps_ways_open(area):
				return spot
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
	var points := _grid.get_point_path(_cell(nearest_free(from)), _cell(nearest_free(to)))
	for c in changed:
		_grid.set_point_solid(c, false)
	return points


func is_walkable(p: Vector2) -> bool:
	return not _grid.is_point_solid(_cell(p))


func nearest_free(p: Vector2) -> Vector2:
	var middle := _cell(p)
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
	for wall in _walls:
		if wall.intersects(area):
			return true
	return false


func _cell(p: Vector2) -> Vector2i:
	var r := _grid.region
	return Vector2i((p / CELL).round()).clamp(r.position, r.end - Vector2i.ONE)


func _cells(area: Rect2) -> Rect2i:
	var from := Vector2i((area.position / CELL).ceil())
	var to := Vector2i((area.end / CELL).floor())
	return Rect2i(from, to - from + Vector2i.ONE).intersection(_grid.region)


func _flood(start: Vector2i, closed: Rect2i, within: Rect2i) -> Dictionary:
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + dir
			if not seen.has(n) and within.has_point(n) and _grid.region.has_point(n) and not _grid.is_point_solid(n) and not closed.has_point(n):
				seen[n] = true
				todo.append(n)
	return seen
