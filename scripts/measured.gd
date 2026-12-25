class_name Measured
extends RefCounted
## A building after its measures: where its walls stand, how high they are, what roof sits on them. Where the measures come from doesn't
## matter here: a map of the real world (footprint.gd), the drawing of a floor plan (floor_plan.gd), a 3D model (shape_reader.gd).
## Out of that come walls of small blocks with windows in a rhythm, a door one can go through, bands, corners and a roof.
##
## A plan has "faces" (the side its door looks to), "grain" 0 to 2 (how small its blocks are), "hole": see Study, "colors": [walls, second,
## trim, roof], "size": [wide, deep], "door": [x, z] and "survey", all in metres of the game, from the middle, with the front towards +z:
##   {"from": "outline", "masses": [{"ring": [[x, z], ...], "inner": [ring, ...], "low", "high", "levels", "roof": see ROOFS, "rise", "tint", "top"}, ...]}
##   {"from": "plan", "wide", "deep" (cells), "cell", "cells": packed, see pack, "high", "floors", "roof", "rise"}
##   {"from": "model", "cubes": see Design.packed, "unit"}

const ROOFS := ["flat", "gabled", "hipped", "pyramidal", "dome", "onion", "skillion", "round", "mansard", "open"]
const GRAIN := [1.7, 0.95, 0.58]   # metres, how long one block of a wall is
const MOST := 14000
const STOREY := 2.7                # nobody wants to duck
const WAY := 2.2                   # how wide the way in is
const HEAD := 2.5
const THICK := 0.32
const WIDEST := 58.0
const HIGHEST := 60.0
const LONG := [15.0, 24.0, 36.0]   # small, medium, big: its longest side
const LAST := 6

enum { OUT, FLOOR, WALL, DOORWAY, WINDOW }

static var _known := {}
static var _lock := Mutex.new()


# --- Making a plan out of measures ---------------------------------------------------------------------------------------

## survey: as above, but in real metres ("cell" and "unit", too). size: 0 to 2, or 3 for as big as the real one. more: {"grain", "colors", "hole", "roof", "floors"}.
## {} if nothing can be made of it. The door looks to +z.
static func plan(survey: Dictionary, size: int, more: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var m := Manner.born(rng)
	var out := {"kind": "measured", "seed": rng.randi() % 1000000, "manner": m, "quirks": [], "faces": 1, "grain": clampi(more.get("grain", 1), 0, 2)}
	var s: Dictionary
	match survey.get("from"):
		"outline": s = _scaled(survey, size)
		"plan": s = _drawn_up(survey, size, more)
		"model": s = _opened(survey, size)
	if s.is_empty():
		return {}
	var colors: Array = more.get("colors", [])
	if colors.is_empty():
		colors = s.get("colors", [])
	if colors.size() < 4:
		colors = m.colors.duplicate()
	out.colors = colors.slice(0, 4)
	m.colors = out.colors.duplicate()
	var arch: float = {"arch": 0.5, "pointed": 0.95, "round": 0.5}.get(m.opening, 0.0)
	out.hole = more.get("hole", [snappedf(rng.randf_range(0.34, 0.56), 0.01), snappedf(rng.randf_range(0.55, 0.74), 0.01), arch])
	var roof: String = more.get("roof", "")
	if roof != "":
		for one: Dictionary in s.get("masses", [s]):
			if one.has("roof") and (one.get("low", 0.0) < 1.0 or roof == "open"):
				one.roof = roof
				one.rise = 0.0 if roof in ["flat", "open"] else maxf(one.rise, _usual_rise(one, roof))
	out.door = s.door
	out.survey = s
	for key: String in ["door", "colors", "size"]:
		s.erase(key)
	var box := _box_of(s)
	var tiles := Vector2(ceili((box.size.x + 1.8) / Halls.TILE), ceili((box.size.y + 1.8) / Halls.TILE)) * Halls.TILE
	var c := box.get_center()
	_shift(s, -c)
	out.door = [snappedf(out.door[0] - c.x, 0.01), snappedf(out.door[1] - c.y, 0.01)]
	out.size = [tiles.x, tiles.y]
	out.area = [-tiles.x * 0.5, -tiles.y * 0.5, tiles.x, tiles.y]
	out.openings = [[out.door[0], tiles.y * 0.5 + 0.5]]
	return out if is_sound(out) else {}


static func _usual_rise(one: Dictionary, roof: String) -> float:
	var box := _box_of({"masses": [one]}) if one.has("ring") else Rect2(0, 0, one.wide * one.cell, one.deep * one.cell)
	var half := minf(box.size.x, box.size.y) * 0.5
	return snappedf(half * {"gabled": 0.8, "hipped": 0.7, "pyramidal": 1.1, "dome": 0.95, "onion": 1.4, "skillion": 0.5, "round": 0.7, "mansard": 0.6}.get(roof, 0.0), 0.01)


static func _how_much(long: float, high: float, size: int) -> float:
	var by: float = LONG[size] / long if size < 3 else 1.0
	return minf(by, minf(WIDEST / long, HIGHEST / maxf(high, 0.1)))


static func _scaled(survey: Dictionary, size: int) -> Dictionary:
	var box := _box_of(survey)
	var high := 0.0
	for m: Dictionary in survey.masses:
		high = maxf(high, m.high + m.rise)
	if box.size.x < 0.5 or box.size.y < 0.5 or high < 0.5:
		return {}
	var by := _how_much(maxf(box.size.x, box.size.y), high, size)
	if maxf(box.size.x, box.size.y) < high * 0.5: # a tower is as big as it is high
		by = minf(by * 1.5 if size < 3 else by, HIGHEST / high)
		by = maxf(by, minf(5.4 / minf(box.size.x, box.size.y), HIGHEST / high))
	var out := []
	for m: Dictionary in survey.masses:
		var n := m.duplicate()
		n.ring = _simple(_times(m.ring, by))
		n.inner = m.inner.map(func(r: Array) -> Array: return _simple(_times(r, by))).filter(func(r: Array) -> bool: return r.size() > 2 and absf(_area(_flat(r))) > 5.0)
		n.low = snappedf(m.low * by, 0.01)
		n.high = snappedf(maxf(m.high * by, n.low + 0.2), 0.01)
		n.rise = snappedf(m.rise * by, 0.01)
		if n.ring.size() < 3 or absf(_area(_flat(n.ring))) < 0.35:
			continue
		if n.low < 0.6 and n.high < STOREY + 0.1 and out.is_empty():
			n.high = STOREY + 0.1
		var tall: float = n.high - n.low
		n.levels = clampi(int(m.levels) if m.levels > 0 else roundi(tall / 3.4), maxi(ceili(tall / 5.2), 1), maxi(int(tall / STOREY), 1))
		out.append(n)
	if out.is_empty():
		return {}
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(_area(_flat(a.ring))) * (a.high - a.low) > absf(_area(_flat(b.ring))) * (b.high - b.low))
	var s := {"from": "outline", "masses": out.slice(0, 70)}
	if survey.has("colors"):
		s.colors = survey.colors.duplicate()
	for turn in 4: # a way in, or the same from another side
		var door := _front_door(s)
		if door.size() == 2:
			s.door = door
			return s
		for m: Dictionary in s.masses:
			m.ring = m.ring.map(func(p: Array) -> Array: return [-p[1], p[0]])
			m.inner = m.inner.map(func(r: Array) -> Array: return r.map(func(p: Array) -> Array: return [-p[1], p[0]]))
	return {}


## The longest wall that looks to the front and has nothing before it, as near the middle as it goes.
static func _front_door(s: Dictionary) -> Array:
	var mid := _box_of(s).get_center().x
	var rows := s.masses.filter(func(m: Dictionary) -> bool: return m.low < 0.6).map(func(m: Dictionary) -> PackedVector2Array: return _way_round(_flat(m.ring))) as Array
	var best := []
	var most := -INF
	for r: PackedVector2Array in rows:
		for i in r.size():
			var a := r[i]
			var b := r[(i + 1) % r.size()]
			var long := a.distance_to(b)
			var face := Vector2(b.y - a.y, a.x - b.x) / maxf(long, 0.001)
			if long < WAY + 0.5 or face.y < 0.55:
				continue
			var t := clampf((mid - a.x) / (b.x - a.x) if absf(b.x - a.x) > 0.01 else 0.5, (WAY * 0.5 + 0.2) / long, 1.0 - (WAY * 0.5 + 0.2) / long)
			var p := a.lerp(b, t)
			var hidden := false
			for q: PackedVector2Array in rows:
				for k in range(1, 40):
					hidden = hidden or Geometry2D.is_point_in_polygon(p + Vector2(0, 0.35 + k * 0.7), q)
			var much := minf(long, 9.0) - absf(p.x - mid) * 0.4 + p.y * 0.15 - 20.0 * float(hidden)
			if much > most:
				most = much
				best = [p.x, p.y]
	return best if most > -8.0 else []


static func _drawn_up(survey: Dictionary, size: int, more: Dictionary) -> Dictionary:
	var long: float = maxf(survey.wide, survey.deep) * survey.cell
	# A door on paper is 85 cm wide. Two animals and somebody with a teapot want more than that.
	var by := _how_much(long, 3.0, size) if size < 3 else minf(1.3, WIDEST / long)
	var s := {"from": "plan", "wide": int(survey.wide), "deep": int(survey.deep), "cell": snappedf(survey.cell * by, 0.0001), "high": 3.1, "floors": clampi(more.get("floors", 1), 1, 6), "roof": more.get("roof", "flat"), "rise": 0.0}
	if s.roof == "":
		s.roof = "flat"
	var cells := _wider(unpack(survey.cells, s.wide * s.deep), s)
	s.cells = pack(cells)
	s.rise = _usual_rise(s, s.roof)
	var door := _door_of(cells, s)
	if door.is_empty():
		return {}
	s.door = door
	return s


## Every doorway as wide as somebody needs it here.
static func _wider(cells: PackedByteArray, s: Dictionary) -> PackedByteArray:
	var w: int = s.wide
	var d: int = s.deep
	for g: Array in gaps(cells, w, d, DOORWAY):
		var r: Rect2i = g[0]
		var across: bool = g[1]
		var need := ceili((1.7 if not g[2] else 2.0) / s.cell) - (r.size.x if across else r.size.y)
		var side := 0
		var stuck := 0
		while need > 0 and stuck < 2:
			var line := []
			var beyond := []
			for k in (r.size.y if across else r.size.x):
				var p := Vector2i(r.position.x - 1 if side == 0 else r.end.x, r.position.y + k) if across else Vector2i(r.position.x + k, r.position.y - 1 if side == 0 else r.end.y)
				line.append(p)
				beyond.append(p + (Vector2i(-1 if side == 0 else 1, 0) if across else Vector2i(0, -1 if side == 0 else 1)))
			var is_wall := func(p: Vector2i) -> bool: return p.x > 0 and p.y > 0 and p.x < w - 1 and p.y < d - 1 and cells[p.x + p.y * w] == WALL
			if line.all(is_wall) and beyond.all(is_wall):
				for p: Vector2i in line:
					cells[p.x + p.y * w] = DOORWAY
				r = r.merge(Rect2i(line[0], Vector2i.ONE))
				need -= 1
				stuck = 0
			else:
				stuck += 1
			side = 1 - side
	return cells


## The way in from the front, or from wherever one gets in. The drawing gets turned by whoever read it.
static func _door_of(cells: PackedByteArray, s: Dictionary) -> Array:
	var best := []
	var most := -INF
	for g: Array in gaps(cells, s.wide, s.deep, DOORWAY):
		if not g[2]:
			continue
		var c: Vector2 = (Vector2(g[0].position) + Vector2(g[0].size) * 0.5) * s.cell
		var much: float = c.y + (6.0 if g[1] else 0.0) - absf(c.x - s.wide * s.cell * 0.5) * 0.2
		if much > most:
			most = much
			best = [c.x, c.y]
	return best


## Every gap in a wall: [its cells, does the wall run along x, does it lead outside].
static func gaps(cells: PackedByteArray, w: int, d: int, kind: int) -> Array:
	var out := []
	var seen := {}
	for y in d:
		for x in w:
			if cells[x + y * w] != kind or seen.has(Vector2i(x, y)):
				continue
			var r := Rect2i(x, y, 1, 1)
			var todo: Array[Vector2i] = [Vector2i(x, y)]
			seen[Vector2i(x, y)] = true
			var walls := Vector2i.ZERO
			var is_out := false
			while not todo.is_empty():
				var p: Vector2i = todo.pop_back()
				r = r.expand(p).merge(Rect2i(p, Vector2i.ONE))
				for q: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var n := p + q
					var there: int = cells[n.x + n.y * w] if n.x >= 0 and n.y >= 0 and n.x < w and n.y < d else int(OUT)
					if there == kind and not seen.has(n):
						seen[n] = true
						todo.append(n)
					elif there == WALL:
						walls += q.abs()
					elif there == OUT:
						is_out = true
			out.append([r, walls.x * r.size.x >= walls.y * r.size.y if walls != Vector2i.ZERO else r.size.x >= r.size.y, is_out])
	return out


static func pack(cells: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(cells.compress(FileAccess.COMPRESSION_DEFLATE))


static func unpack(text: String, many: int) -> PackedByteArray:
	if text.length() > 90000 or many < 16 or many > 90000:
		return PackedByteArray()
	return Marshalls.base64_to_raw(text).decompress(many, FileAccess.COMPRESSION_DEFLATE)


## A 3D model of a building with a way into it. survey: {"cubes", "size": in cubes, "m": how long or high it really is, "way"}
static func _opened(survey: Dictionary, size: int) -> Dictionary:
	var cells := Design.unpacked(survey.cubes, Monument.CUBES)
	if cells.size() < 60:
		return {}
	var box := Vector3(survey.size[0], survey.size[1], survey.size[2])
	var real: float = survey.m / (box.y if survey.way == "high" else maxf(box.x, box.z))
	var unit := real * _how_much(maxf(box.x, box.z) * real, box.y * real, size)
	if size < 3 and box.y > maxf(box.x, box.z):
		unit = minf(LONG[size] * 1.2 / box.y, WIDEST / maxf(box.x, box.z))
	unit = maxf(unit, 5.0 / maxf(minf(box.x, box.z), 1.0)) if size < 3 else unit
	unit = snappedf(minf(unit, minf(WIDEST / maxf(box.x, box.z), HIGHEST / box.y)), 0.0001)
	if survey.get("hollow", false): # it has rooms, see walk_in.gd
		var found := WalkIn.opened(cells, unit)
		if found.is_empty():
			return {}
		return {"from": "model", "hollow": true, "rooms": found.rooms, "cubes": Design.packed(found.cells), "unit": unit, "colors": survey.colors.duplicate(), "paint": survey.colors.duplicate(), "door": [found.door.x * unit, found.door.y * unit]}
	_without_floor(cells, unit)
	# The way in: where the front of it is nearest and in the middle.
	var front := {}
	for c: Vector3i in cells:
		if c.y * unit < HEAD and c.y * unit > 0.3:
			front[c.x] = maxi(front.get(c.x, -999), c.z)
	var half := ceili(WAY * 0.5 / unit)
	var best := 0
	var most := -INF
	for x: int in front:
		if range(x - half, x + half + 1).all(func(k: int) -> bool: return front.has(k)):
			var steps := 0.0
			for k in range(x - half, x + half + 1):
				steps = maxf(steps, absf(front[k] - front[x]))
			var much: float = -absf(x) * 0.5 + front[x] * 0.3 - steps * 1.5
			if much > most:
				most = much
				best = x
	if most == -INF:
		return {}
	var at: int = front[best]
	var high := ceili(HEAD / unit)
	var free := 0
	for z in range(at + 1, at - ceili(5.0 / unit), -1): # until one is through
		var had := false
		for x in range(best - half, best + half + 1):
			for y in range(0, high):
				had = cells.erase(Vector3i(x, y, z)) or had
		free = 0 if had else free + 1
		if free * unit > 0.8 and z < at:
			break
	return {"from": "model", "cubes": Design.packed(cells), "unit": unit, "colors": survey.colors.duplicate(), "paint": survey.colors.duplicate(), "door": [(best + 0.5) * unit, (at + 0.5) * unit]}


## Many models have a bottom. In there one walks on the ground instead, or one would have to climb in.
static func _without_floor(cells: Dictionary, unit: float) -> void:
	var low := Vector2i.MAX
	var top := Vector2i.MIN
	for c: Vector3i in cells:
		low = low.min(Vector2i(c.x, c.z))
		top = top.max(Vector2i(c.x, c.z))
	low -= Vector2i.ONE
	top += Vector2i.ONE
	var up := maxi(ceili(0.45 / unit), 1) # as high as such a bottom may be
	var out := {low: true}
	var todo: Array[Vector2i] = [low]
	while not todo.is_empty():
		var p: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := p + d
			if q.x >= low.x and q.y >= low.y and q.x <= top.x and q.y <= top.y and not out.has(q) and not cells.has(Vector3i(q.x, up, q.y)):
				out[q] = true
				todo.append(q)
	for x in range(low.x, top.x + 1):
		for z in range(low.y, top.y + 1):
			if not out.has(Vector2i(x, z)) and not cells.has(Vector3i(x, up, z)):
				for y in up:
					cells.erase(Vector3i(x, y, z))


# --- Lines and corners ------------------------------------------------------------------------------------------------------

static func _flat(ring: Array) -> PackedVector2Array:
	return PackedVector2Array(ring.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))


static func _times(ring: Array, by: float) -> Array:
	return ring.map(func(p: Array) -> Array: return [snappedf(p[0] * by, 0.01), snappedf(p[1] * by, 0.01)])


static func _area(r: PackedVector2Array) -> float:
	var sum := 0.0
	for i in r.size():
		sum += r[i].cross(r[(i + 1) % r.size()])
	return sum * 0.5


## So that outside is always on the same hand. An inner one goes the other way.
static func _way_round(r: PackedVector2Array, inner := false) -> PackedVector2Array:
	if (_area(r) < 0.0) != inner:
		r.reverse()
	return r


## Without corners nobody would see.
static func _simple(ring: Array, off := 0.12) -> Array:
	var r := _flat(ring)
	if r.size() > 3 and r[0].distance_to(r[-1]) < 0.05:
		r.remove_at(r.size() - 1)
	var changed := true
	while changed and r.size() > 3:
		changed = false
		for i in r.size():
			var a := r[posmod(i - 1, r.size())]
			var b := r[(i + 1) % r.size()]
			if r[i].distance_to(Geometry2D.get_closest_point_to_segment(r[i], a, b)) < off or r[i].distance_to(b) < 0.18:
				r.remove_at(i)
				changed = true
				break
	return Array(r).map(func(p: Vector2) -> Array: return [snappedf(p.x, 0.01), snappedf(p.y, 0.01)])


static func _box_of(s: Dictionary) -> Rect2:
	match s.get("from", "outline"):
		"plan":
			return Rect2(0, 0, s.wide * s.cell, s.deep * s.cell) if not s.has("off") else Rect2(s.off[0], s.off[1], s.wide * s.cell, s.deep * s.cell)
		"model":
			var low := Vector2i.MAX
			var top := Vector2i.MIN
			for c: Vector3i in Design.unpacked(s.cubes, Monument.CUBES):
				low = low.min(Vector2i(c.x, c.z))
				top = top.max(Vector2i(c.x, c.z))
			var off := Vector2(s.off[0], s.off[1]) if s.has("off") else Vector2.ZERO
			return Rect2(Vector2(low) * s.unit + off, Vector2(top - low + Vector2i.ONE) * s.unit)
	var box := Rect2()
	var begun := false
	for m: Dictionary in s.masses:
		for p: Array in m.ring:
			box = box.expand(Vector2(p[0], p[1])) if begun else Rect2(p[0], p[1], 0, 0)
			begun = true
	return box


static func _shift(s: Dictionary, by: Vector2) -> void:
	if s.from != "outline":
		s.off = [snappedf(by.x, 0.01), snappedf(by.y, 0.01)]
		return
	for m: Dictionary in s.masses:
		for r: Array in [m.ring] + m.inner:
			for p: Array in r:
				p[0] = snappedf(p[0] + by.x, 0.01)
				p[1] = snappedf(p[1] + by.y, 0.01)


# --- Blocks ---------------------------------------------------------------------------------------------------------------------

static func _key(plan: Dictionary) -> int:
	return hash([plan.survey, plan.faces, plan.grain, plan.seed, plan.colors, plan.hole, plan.door])


static func blocks(plan: Dictionary) -> Array:
	var key := _key(plan)
	_lock.lock()
	var had: Array = _known.get(key, [])
	_lock.unlock()
	if not had.is_empty():
		return had[0].duplicate()
	var out := _put_up(plan)
	_lock.lock()
	if _known.size() >= LAST:
		_known.erase(_known.keys()[0])
	_known[key] = [out, Raised._cells(out)]
	_lock.unlock()
	return out.duplicate()


static func _put_up(plan: Dictionary) -> Array:
	var c: Array = plan.colors.map(func(v: Variant) -> Color: return Manner.quiet(Color(str(v))))
	var g: float = GRAIN[int(plan.grain)]
	var s: Dictionary = plan.survey
	var out := []
	for attempt in 5: # if it's too much, it gets bigger blocks
		var rng := RandomNumberGenerator.new()
		rng.seed = int(plan.seed)
		out = []
		match s.from:
			"outline": _masses(out, plan, c, g, rng)
			"plan": _rooms(out, plan, c, g, rng)
			"model": _cubes(out, plan, c)
		if out.size() <= MOST:
			break
		g *= clampf(sqrt(out.size() / float(MOST)) * 1.06, 1.1, 2.0)
	if out.size() > MOST:
		out.resize(MOST)
	var way := Basis(Vector3.UP, [PI * 0.5, 0.0, -PI * 0.5, PI][int(plan.faces)])
	for k: Array in out:
		k[Blueprint.SIDE] = 60 + int(maxf(k[Blueprint.AT].y, 0.0) * 1.6) # from the ground up
		k[Blueprint.AT] = way * k[Blueprint.AT]
		k[Mega.BASIS] = way * k[Mega.BASIS]
	return Blueprint._in_order(out)


## A piece from a to b, seen from outside: how far its face stands out, and how thick it is behind that.
static func _piece(out: Array, stage: int, a: Vector2, b: Vector2, y0: float, y1: float, thick: float, off: float, color: Color, shade := 0.75, lamp := 0.0) -> void:
	var d := b - a
	var long := d.length()
	if long < 0.03 or y1 - y0 < 0.02:
		return
	var way := d / long
	var mid := (a + b) * 0.5 + Vector2(way.y, -way.x) * (off - thick * 0.5)
	var x := Vector3(way.x, 0, way.y)
	Grown._put(out, stage, Vector3(mid.x, (y0 + y1) * 0.5, mid.y), Vector3(long, y1 - y0, thick), Basis(x, Vector3.UP, x.cross(Vector3.UP)), color, shade, lamp)


## The same out of many, one row on the other, and no two joints above each other.
static func _bricks(out: Array, a: Vector2, b: Vector2, y0: float, y1: float, thick: float, color: Color, g: float, row0 := 0) -> void:
	var long := a.distance_to(b)
	if long < 0.03 or y1 - y0 < 0.03:
		return
	var rows := maxi(roundi((y1 - y0) / (g * 0.52)), 1)
	var n := maxi(roundi(long / g), 1)
	var tall := (y1 - y0) / rows
	for r in rows:
		var odd := (r + row0) % 2 == 1 and n > 1
		var count := n + int(odd)
		for i in count:
			var u0 := (i - (0.5 if odd else 0.0)) / n
			var u1 := u0 + 1.0 / n
			var p := a.lerp(b, maxf(u0, 0.0))
			var q := a.lerp(b, minf(u1, 1.0))
			var luck := (hash(Vector3i(roundi(p.x * 37.0) + i * 7, r + roundi(y0 * 11.0), roundi(p.y * 41.0))) % 100) / 100.0
			var tint := color.lightened(0.07) if luck > 0.86 else (color.darkened(0.07) if luck < 0.12 else color)
			_piece(out, 2, p, q, y0 + r * tall, y0 + (r + 1) * tall, thick, 0.0, tint, 0.71 + 0.1 * luck)


# --- Masses -----------------------------------------------------------------------------------------------------------------------

static func _inside(m: Dictionary, p: Vector2) -> bool:
	if not (m.box as Rect2).has_point(p) or not Geometry2D.is_point_in_polygon(p, m.line):
		return false
	return not (m.lines as Array).any(func(r: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, r))


## Does another part of the building stand there at that height?
static func _covered(all: Array, i: int, p: Vector2, y: float) -> bool:
	for k in all.size():
		if k != i and all[k].low < y and all[k].high > y and _inside(all[k], p):
			return true
	return false


static func _masses(out: Array, plan: Dictionary, c: Array, g: float, rng: RandomNumberGenerator) -> void:
	var door := Vector2(plan.door[0], plan.door[1])
	var all: Array = plan.survey.masses.map(func(m: Dictionary) -> Dictionary:
		var n := m.duplicate()
		n.line = _way_round(_flat(m.ring))
		n.lines = m.inner.map(func(r: Array) -> PackedVector2Array: return _way_round(_flat(r), true))
		var box := Rect2(n.line[0], Vector2.ZERO)
		for p: Vector2 in n.line:
			box = box.expand(p)
		n.box = box.grow(0.01)
		return n)
	for i in all.size():
		var m: Dictionary = all[i]
		var wall: Color = Manner.quiet(Color(m.tint)) if m.tint != "" else c[0]
		var paint := [wall, c[1] if m.tint == "" else wall.darkened(0.16), c[2], Manner.quiet(Color(m.top)) if m.top != "" else c[3]]
		for r: PackedVector2Array in [m.line] + m.lines:
			for e in r.size():
				_edge(out, all, i, r[posmod(e - 1, r.size())], r[e], r[(e + 1) % r.size()], paint, plan, door, g, rng)
		_roof_on(out, all, i, paint, g)
	# What says "here"
	_portal(out, all, door, c)


static func _edge(out: Array, all: Array, i: int, before: Vector2, a: Vector2, b: Vector2, c: Array, plan: Dictionary, door: Vector2, g: float, rng: RandomNumberGenerator) -> void:
	var m: Dictionary = all[i]
	var long := a.distance_to(b)
	if long < 0.05:
		return
	var way := (b - a) / long
	var face := Vector2(way.y, -way.x)
	var levels := int(m.levels)
	var tall: float = (m.high - m.low) / levels
	var cut := clampf(tall * 0.09, 0.14, 0.34)
	var spans := [[0.0, long, false]]
	var at := (door - a).dot(way)
	if m.low < 0.6 and at > 0.0 and at < long and absf((door - a).dot(face)) < 0.45:
		spans = [[0.0, maxf(at - WAY * 0.5, 0.0), false], [maxf(at - WAY * 0.5, 0.0), minf(at + WAY * 0.5, long), true], [minf(at + WAY * 0.5, long), long, false]]
	var width := clampf(tall * 0.8, 1.7, 3.4)
	var hole: Array = plan.hole
	for span: Array in spans:
		var wide: float = span[1] - span[0]
		if wide < 0.03:
			continue
		var n: int = 1 if span[2] else maxi(roundi(wide / width), 1)
		for k in n:
			var p: Vector2 = a + way * (span[0] + wide * k / n)
			var q: Vector2 = a + way * (span[0] + wide * (k + 1) / n)
			var mid := (p + q) * 0.5
			for l in levels:
				var y0: float = m.low + l * tall
				var y1 := y0 + tall
				if _covered(all, i, mid + face * 0.3, (y0 + y1) * 0.5):
					continue
				var top := y1 - cut
				if span[2] and l == 0:
					_bricks(out, p, q, minf(HEAD, top), top, THICK, c[0], g)
				elif wide / n < 1.15 or tall < 1.9 or m.get("blank", false):
					_bricks(out, p, q, y0, top, THICK, c[0], g)
				else:
					_window(out, p, q, y0, top, hole, c, g, l == levels - 1 and levels > 1, rng)
				_piece(out, 6, p, q, top, y1, THICK + 0.1, 0.12 if l < levels - 1 else 0.2, c[2] if l == levels - 1 else c[1], 0.86)
				if l == levels - 1 and tall > 1.6:
					_piece(out, 6, p, q, y1 - 0.02, y1 + 0.14, THICK + 0.2, 0.32, c[2], 0.9)
				if l == 0 and m.low < 0.6 and not span[2]:
					_piece(out, 0, p, q, 0.0, 0.42, THICK, 0.12, c[1], 0.66)
	# A corner is where a wall shows how strong it is.
	var turn := (a - before).normalized().cross(way)
	if turn > 0.5 and long > 1.4 and m.high - m.low > 2.0 and not _covered(all, i, a + (face - way).normalized() * 0.4, m.low + 1.0):
		var step := clampf(g * 0.6, 0.34, 0.9)
		var rows := maxi(int((m.high - m.low - cut) / step), 1)
		for r in rows:
			var y: float = m.low + r * step
			var size := 0.62 if r % 2 == 0 else 0.44
			var p := a + (way - face) * (size * 0.5 - 0.1)
			Grown._put(out, 3, Vector3(p.x, y + step * 0.5, p.y), Vector3(size, step - 0.02, size), Basis(Vector3(way.x, 0, way.y), Vector3.UP, Vector3(way.x, 0, way.y).cross(Vector3.UP)), c[2].lerp(c[0], 0.25), 0.8 + 0.05 * (r % 2))


static func _window(out: Array, a: Vector2, b: Vector2, y0: float, top: float, hole: Array, c: Array, g: float, is_top: bool, rng: RandomNumberGenerator) -> void:
	var bay := a.distance_to(b)
	var way := (b - a) / bay
	var tall := top - y0
	var w := clampf(bay * hole[0], 0.7, bay - 0.5)
	var h := clampf(tall * hole[1] * (0.9 if is_top else 1.0), 0.8, tall - 0.5)
	var sill := (tall - h) * 0.52
	var side := (bay - w) * 0.5
	var p := a + way * side
	var q := b - way * side
	_bricks(out, a, p, y0, top, THICK, c[0], g)
	_bricks(out, q, b, y0, top, THICK, c[0], g)
	_bricks(out, p, q, y0, y0 + sill, THICK, c[0], g)
	_bricks(out, p, q, y0 + sill + h, top, THICK, c[0], g)
	var from := y0 + sill
	if hole[2] > 0.0 and h > 1.0: # its round or pointed top, in steps
		var rise := minf(w * (0.5 if hole[2] <= 0.6 else 0.8), h * 0.5)
		var steps := clampi(roundi(3.0 / maxf(g, 0.5)), 2, 5)
		for i in steps:
			var u := (i + 0.5) / steps
			var into := (1.0 - (sqrt(maxf(1.0 - u * u, 0.0)) if hole[2] <= 0.6 else 1.0 - pow(u, 1.6))) * w * 0.5
			var y := from + h - rise + rise * i / steps
			if into > 0.03:
				_piece(out, 3, p, p + way * into, y, y + rise / steps, THICK * 0.9, -0.02, c[0], 0.72)
				_piece(out, 3, q - way * into, q, y, y + rise / steps, THICK * 0.9, -0.02, c[0], 0.72)
	var lit := rng.randf() < 0.24
	_piece(out, 3, p, q, from, from + h, 0.07, -0.2, Blueprint.GLOW if lit else Color("3d4a60"), 0.7, 0.45 if lit else 0.0)
	_piece(out, 6, p - way * 0.12, q + way * 0.12, from - 0.12, from + 0.02, THICK * 0.8, 0.13, c[2], 0.88)
	if g < 1.5: # a frame, and a bar in the middle
		if hole[2] == 0.0:
			_piece(out, 6, p - way * 0.1, q + way * 0.1, from + h, from + h + 0.16, THICK * 0.7, 0.1, c[2], 0.86)
		for e: Vector2 in [p, q]:
			_piece(out, 6, e - way * 0.07, e + way * 0.07, from, from + h - (0.0 if hole[2] == 0.0 else w * 0.4), THICK * 0.6, 0.05, c[2], 0.82)
		var mid := (p + q) * 0.5
		_piece(out, 6, mid - way * 0.035, mid + way * 0.035, from, from + h, 0.08, -0.14, c[2], 0.8)
		if h > 1.5 and g < 0.8:
			_piece(out, 6, p, q, from + h * 0.55, from + h * 0.55 + 0.07, 0.08, -0.14, c[2], 0.8)


## Posts, a lintel and two lamps where one goes in.
static func _portal(out: Array, all: Array, door: Vector2, c: Array) -> void:
	for m: Dictionary in all:
		if m.low > 0.6:
			continue
		var r: PackedVector2Array = m.line
		for i in r.size():
			var a := r[i]
			var b := r[(i + 1) % r.size()]
			if Geometry2D.get_closest_point_to_segment(door, a, b).distance_to(door) < 0.05 and a.distance_to(b) > WAY:
				_frame(out, door, (b - a).normalized(), m.high - m.low, c)
				return


static func _frame(out: Array, door: Vector2, way: Vector2, high: float, c: Array) -> void:
	var over := minf(HEAD, high - 0.3)
	for e: float in [-1.0, 1.0]:
		var p := door + way * e * (WAY * 0.5 + 0.12)
		_piece(out, 3, p - way * 0.17, p + way * 0.17, 0.0, over, 0.5, 0.28, c[2], 0.88)
		_piece(out, 3, p - way * 0.24, p + way * 0.24, 0.0, 0.3, 0.6, 0.35, c[1], 0.75)
		_piece(out, 6, p - way * 0.08, p + way * 0.08, over - 0.75, over - 0.45, 0.14, 0.44, Blueprint.GLOW, 0.95, 0.8)
	_piece(out, 3, door - way * (WAY * 0.5 + 0.45), door + way * (WAY * 0.5 + 0.45), over, over + 0.3, 0.7, 0.42, c[2], 0.92)
	_piece(out, 6, door - way * (WAY * 0.5 + 0.2), door + way * (WAY * 0.5 + 0.2), over + 0.3, over + 0.5, 0.5, 0.3, c[1], 0.86)


# --- Roofs ---------------------------------------------------------------------------------------------------------------------------
# Every roof is a hill over a net of fields: how high it is there depends on how far the edge is.

static func _roof_on(out: Array, all: Array, i: int, c: Array, g: float) -> void:
	var m: Dictionary = all[i]
	if m.roof == "open":
		return
	var line: PackedVector2Array = m.line
	var best := 0
	for e in line.size():
		if line[e].distance_to(line[(e + 1) % line.size()]) > line[best].distance_to(line[(best + 1) % line.size()]):
			best = e
	var x := (line[(best + 1) % line.size()] - line[best]).normalized()
	var y := Vector2(-x.y, x.x)
	var low := Vector2.INF
	var top := -Vector2.INF
	for p in line:
		var q := Vector2(p.dot(x), p.dot(y))
		low = low.min(q)
		top = top.max(q)
	var size := top - low
	if size.y > size.x * 1.02: # the ridge runs along the longer side
		var had := x
		x = y
		y = -had
		var l := low
		low = Vector2(l.y, -top.x)
		top = Vector2(top.y, -l.x)
		size = top - low
	var f := clampf(g * 0.62, 0.3, 1.2)
	if m.roof == "flat" or m.rise < 0.3:
		f = maxf(f, 0.6)
	f = maxf(f, sqrt(size.x * size.y / 3000.0))
	var n := Vector2i(maxi(roundi(size.x / f), 1), maxi(roundi(size.y / f), 1))
	var step := size / Vector2(n)
	var lines: Array = [line] + m.lines
	var there := {}
	for u in n.x:
		for v in n.y:
			var q := low + (Vector2(u, v) + Vector2.ONE * 0.5) * step
			var p := x * q.x + y * q.y
			if _inside(m, p):
				var far := INF
				if m.roof != "flat":
					for r: PackedVector2Array in lines:
						for e in r.size():
							far = minf(far, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, r[e], r[(e + 1) % r.size()])))
				there[Vector2i(u, v)] = sqrt(far) if far < INF else 0.0
	_hill(out, there, n, step, func(u: float, v: float) -> Vector2: return x * (low.x + u * step.x) + y * (low.y + v * step.y), Basis(Vector3(x.x, 0, x.y), Vector3.UP, Vector3(x.x, 0, x.y).cross(Vector3.UP)),
		m.high, m.roof, m.rise, c, func(p: Vector2) -> bool: return _covered(all, i, p, m.high + 0.3))
	if m.roof == "flat" and m.high - m.low > 2.0: # a low edge around it
		for r: PackedVector2Array in lines:
			for e in r.size():
				var a := r[e]
				var b := r[(e + 1) % r.size()]
				var way := (b - a).normalized()
				if not _covered(all, i, (a + b) * 0.5 + Vector2(way.y, -way.x) * 0.3, m.high + 0.3) and not _covered(all, i, (a + b) * 0.5 - Vector2(way.y, -way.x) * 0.3, m.high + 0.3):
					_piece(out, 6, a, b, m.high + 0.14, m.high + 0.55, 0.26, 0.0, c[0], 0.8)
	if m.rise > 1.6 and m.roof in ["dome", "onion", "pyramidal"]:
		var p := Vector2.ZERO
		var most := -1.0
		for k: Vector2i in there:
			if there[k] > most:
				most = there[k]
				var q := low + (Vector2(k) + Vector2.ONE * 0.5) * step
				p = x * q.x + y * q.y
		var thin := clampf(minf(size.x, size.y) * 0.03, 0.08, 0.3)
		var over: float = m.high + m.rise
		Grown._put(out, 6, Vector3(p.x, over + thin * 3.0, p.y), Vector3(thin, thin * 8.0, thin), Basis(), c[2], 0.95)
		Grown._put(out, 6, Vector3(p.x, over + thin * 2.0, p.y), Vector3.ONE * thin * 2.4, Basis(Vector3.UP, PI * 0.25), c[2], 0.95)


## there: field -> how far the edge is. at: where a field lies, also halves of one.
static func _hill(out: Array, there: Dictionary, n: Vector2i, step: Vector2, at: Callable, turned: Basis, from: float, roof: String, rise: float, c: Array, covered: Callable) -> void:
	if there.is_empty():
		return
	var most := 0.01
	for k: Vector2i in there:
		most = maxf(most, there[k])
	most += minf(step.x, step.y) * 0.5
	var half := n.y * step.y * 0.5
	var high := {}
	for k: Vector2i in there:
		var side := absf((k.y + 0.5) * step.y - half) / half
		var d: float = there[k] / most
		var h := 0.0
		match roof:
			"gabled": h = 1.0 - side
			"hipped": h = minf(there[k] / maxf(half, 0.1), 1.0)
			"pyramidal": h = d
			"dome": h = sqrt(maxf(1.0 - (1.0 - d) * (1.0 - d), 0.0))
			"onion": h = 0.72 * sqrt(maxf(1.0 - (1.0 - d) * (1.0 - d), 0.0)) + 0.28 * pow(d, 5.0)
			"skillion": h = (k.y + 0.5) / n.y
			"round": h = sqrt(maxf(1.0 - side * side, 0.0))
			"mansard": h = 0.85 * minf(d / 0.3, 1.0) + 0.15 * d
		high[k] = snappedf(h * rise, 0.05)
	var is_flat := roof == "flat" or rise < 0.3
	var tile: Color = c[3] if not is_flat else c[1].lerp(c[0], 0.4)
	var long := 4 if not is_flat else 6
	for v in n.y:
		var run := 0
		var last := []
		for u in n.x + 1:
			var k := Vector2i(u, v)
			var row := []
			if high.has(k):
				var h: float = high[k]
				var under := h
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					under = minf(under, high.get(k + d, 0.0))
				if not covered.call(at.call(u + 0.5, v + 0.5)):
					row = [h, maxf(under - 0.12, -0.02) if h - under > 0.05 else h - 0.2]
			if not last.is_empty() and (row != last or run >= long):
				_field(out, at.call(u - run * 0.5, v + 0.5), Vector3(run * step.x, 0, step.y), from, last, turned, tile.darkened(0.06 * (v % 2)) if not is_flat else tile, 0.74 + 0.05 * ((v + u / long) % 2))
				run = 0
			last = row
			run = run + 1 if not row.is_empty() else 0


static func _field(out: Array, p: Vector2, size: Vector3, from: float, row: Array, turned: Basis, color: Color, shade: float) -> void:
	var low: float = minf(row[1], row[0] - 0.16)
	Grown._put(out, 5, Vector3(p.x, from + (low + row[0]) * 0.5 + 0.1, p.y), Vector3(size.x + 0.01, row[0] - low, size.z + 0.01), turned, color, shade)


# --- Rooms out of a drawing --------------------------------------------------------------------------------------------------------------

static func _rooms(out: Array, plan: Dictionary, c: Array, g: float, rng: RandomNumberGenerator) -> void:
	var s: Dictionary = plan.survey
	var w: int = s.wide
	var d: int = s.deep
	var cells := unpack(s.cells, w * d)
	if cells.size() != w * d:
		return
	var by: float = s.cell
	var off := Vector2(s.off[0], s.off[1])
	var high: float = s.high
	var walls := _rects(cells, w, d, WALL)
	var lit := {}
	for l in int(s.floors):
		var y := l * high
		var last: bool = l == int(s.floors) - 1
		for r: Rect2i in walls:
			_block_wall(out, r, by, off, y, y + high - 0.24, c[0], g, l)
			_box(out, 6, r, by, off, y + high - 0.24, y + high, c[2] if last else c[1], 0.86, 0.08)
			if l == 0:
				_box(out, 0, r, by, off, 0.0, 0.2, c[1], 0.66, 0.05)
		for g2: Array in gaps(cells, w, d, DOORWAY):
			var r: Rect2i = g2[0]
			if l > 0 and g2[2]: # up there it's a window
				_pane(out, r, g2[1], by, off, y, high, c, g, rng)
				continue
			_block_wall(out, r, by, off, y + HEAD, y + high - 0.24, c[0], g, l)
			_box(out, 6, r, by, off, y + high - 0.24, y + high, c[2] if last else c[1], 0.86, 0.08)
			_box(out, 3, r, by, off, y + HEAD - 0.12, y + HEAD + 0.04, c[2], 0.9, 0.05)
		for g2: Array in gaps(cells, w, d, WINDOW):
			_pane(out, g2[0], g2[1], by, off, y, high, c, g, rng)
	# Every room has a floor of its own, a little.
	var rooms := _rooms_in(cells, w, d)
	var tones := [c[1], c[3], c[0], c[2]]
	for i in rooms.size():
		var mark := PackedByteArray()
		mark.resize(w * d)
		for k: int in rooms[i]:
			mark[k] = 1
		for r: Rect2i in _rects(mark, w, d, 1, maxi(roundi(1.6 / by), 2)):
			var tone: Color = (tones[i % 4] as Color).lerp(Color("8a8278"), 0.45)
			_box(out, 0, r, by, off, 0.0, 0.05, tone, 0.6 + 0.05 * ((r.position.x / maxi(roundi(1.6 / by), 2) + r.position.y / maxi(roundi(1.6 / by), 2)) % 2), -0.01)
	lit.clear()
	if s.roof != "open":
		var f := clampf(g * 0.7, 0.4, 1.2)
		var long := Vector2(w, d) * by
		f = maxf(f, sqrt(long.x * long.y / 3000.0))
		var n := Vector2i(maxi(roundi(long.x / f), 1), maxi(roundi(long.y / f), 1))
		var step := long / Vector2(n)
		var side := long.y > long.x # the ridge along the longer side
		if side:
			n = Vector2i(n.y, n.x)
			step = Vector2(step.y, step.x)
		var there := {}
		for u in n.x:
			for v in n.y:
				var p := Vector2((u + 0.5) * step.x, (v + 0.5) * step.y) / by
				if side:
					p = Vector2(p.y, p.x)
				if cells[mini(int(p.x), w - 1) + mini(int(p.y), d - 1) * w] != OUT:
					there[Vector2i(u, v)] = 0.0
		_far_from_the_edge(there, step)
		var turned := Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(0, 0, 1).cross(Vector3.UP)) if side else Basis(Vector3.RIGHT, Vector3.UP, Vector3.RIGHT.cross(Vector3.UP))
		_hill(out, there, n, step, func(u: float, v: float) -> Vector2: return off + (Vector2(v * step.y, u * step.x) if side else Vector2(u * step.x, v * step.y)), turned, high * int(s.floors), s.roof, s.rise, c, func(_p: Vector2) -> bool: return false)
	var door := Vector2(plan.door[0], plan.door[1])
	for g2: Array in gaps(cells, w, d, DOORWAY):
		var mid: Vector2 = (Vector2(g2[0].position) + Vector2(g2[0].size) * 0.5) * by + off
		if mid.distance_to(door) < 0.1 and g2[1]:
			var face: float = 1.0 if door.y > 0.0 else -1.0
			for e: float in [-1.0, 1.0]:
				var p := door + Vector2(e * (g2[0].size.x * by * 0.5 + 0.16), face * (g2[0].size.y * by * 0.5 + 0.1))
				Grown._put(out, 3, Vector3(p.x, HEAD * 0.5, p.y), Vector3(0.32, HEAD, 0.3), Basis(), c[2], 0.88)
				Grown._put(out, 6, Vector3(p.x, HEAD - 0.6, p.y + face * 0.2), Vector3(0.16, 0.3, 0.14), Basis(), Blueprint.GLOW, 0.95, 0.8)
			Grown._put(out, 3, Vector3(door.x, HEAD + 0.15, door.y + face * (g2[0].size.y * by * 0.5 + 0.3)), Vector3(g2[0].size.x * by + 0.9, 0.26, 0.9), Basis(), c[2], 0.92)


## How many steps it is to the edge, for every field.
static func _far_from_the_edge(there: Dictionary, step: Vector2) -> void:
	var ring: Array = there.keys().filter(func(p: Vector2i) -> bool: return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(q: Vector2i) -> bool: return not there.has(p + q)))
	var far := minf(step.x, step.y) * 0.5
	var seen := {}
	for p: Vector2i in ring:
		seen[p] = true
		there[p] = far
	while not ring.is_empty():
		far += minf(step.x, step.y)
		var next := []
		for p: Vector2i in ring:
			for x in range(-1, 2):
				for y in range(-1, 2):
					var q := p + Vector2i(x, y)
					if there.has(q) and not seen.has(q):
						seen[q] = true
						there[q] = far
						next.append(q)
		ring = next


static func _box(out: Array, stage: int, r: Rect2i, by: float, off: Vector2, y0: float, y1: float, color: Color, shade: float, more := 0.0) -> void:
	var p := (Vector2(r.position) + Vector2(r.size) * 0.5) * by + off
	Grown._put(out, stage, Vector3(p.x, (y0 + y1) * 0.5, p.y), Vector3(r.size.x * by + more * 2.0, y1 - y0, r.size.y * by + more * 2.0), Basis(), color, shade)


static func _block_wall(out: Array, r: Rect2i, by: float, off: Vector2, y0: float, y1: float, color: Color, g: float, row0: int) -> void:
	var p := Vector2(r.position) * by + off
	var size := Vector2(r.size) * by
	if size.x >= size.y:
		_bricks(out, p + Vector2(size.x, size.y), p + Vector2(0, size.y), y0, y1, size.y, color, g, row0)
	else:
		_bricks(out, p + Vector2(size.x, 0), p + Vector2(size.x, size.y), y0, y1, size.x, color, g, row0)


static func _pane(out: Array, r: Rect2i, across: bool, by: float, off: Vector2, y: float, high: float, c: Array, g: float, rng: RandomNumberGenerator) -> void:
	_block_wall(out, r, by, off, y, y + 0.8, c[0], g, 0)
	_block_wall(out, r, by, off, y + 2.3, y + high - 0.24, c[0], g, 0)
	_box(out, 6, r, by, off, y + high - 0.24, y + high, c[1], 0.86, 0.08)
	_box(out, 6, r, by, off, y + 0.76, y + 0.86, c[2], 0.9, 0.08)
	var lit := rng.randf() < 0.3
	var p := (Vector2(r.position) + Vector2(r.size) * 0.5) * by + off
	var size := Vector2(r.size) * by
	Grown._put(out, 3, Vector3(p.x, y + 1.56, p.y), Vector3(size.x if across else 0.07, 1.46, 0.07 if across else size.y), Basis(), Blueprint.GLOW if lit else Color("6d8298"), 0.75, 0.4 if lit else 0.05)
	var long := size.x if across else size.y
	var bars := maxi(roundi(long / 1.1), 1)
	for i in range(1, bars):
		var q := p + (Vector2.RIGHT if across else Vector2.DOWN) * long * (float(i) / bars - 0.5)
		Grown._put(out, 6, Vector3(q.x, y + 1.56, q.y), Vector3(0.08, 1.46, 0.12) if across else Vector3(0.12, 1.46, 0.08), Basis(), c[2], 0.85)


## The same cells in as few boxes as it goes. most: none is longer than that.
static func _rects(cells: PackedByteArray, w: int, d: int, kind: int, most := 9999) -> Array:
	var out := []
	var done := PackedByteArray()
	done.resize(w * d)
	for y in d:
		for x in w:
			if cells[x + y * w] != kind or done[x + y * w] == 1:
				continue
			var a := 0
			while x + a < w and a < most and cells[x + a + y * w] == kind and done[x + a + y * w] == 0 and (a == 0 or most == 9999 or (x + a) % most != 0):
				a += 1
			var b := 0
			while y + b < d and b < most and cells[x + (y + b) * w] == kind and done[x + (y + b) * w] == 0 and (b == 0 or most == 9999 or (y + b) % most != 0):
				b += 1
			# Along the wall first, whichever way it runs
			var r := Rect2i(x, y, a, 1) if a >= b else Rect2i(x, y, 1, b)
			var more := true
			while more:
				more = false
				if r.size.x >= r.size.y and r.end.y < d and r.size.y < most and (most == 9999 or r.end.y % most != 0):
					more = range(r.position.x, r.end.x).all(func(k: int) -> bool: return cells[k + r.end.y * w] == kind and done[k + r.end.y * w] == 0)
					r.size.y += int(more)
				elif r.size.x < r.size.y and r.end.x < w and r.size.x < most and (most == 9999 or r.end.x % most != 0):
					more = range(r.position.y, r.end.y).all(func(k: int) -> bool: return cells[r.end.x + k * w] == kind and done[r.end.x + k * w] == 0)
					r.size.x += int(more)
			for i in range(r.position.x, r.end.x):
				for k in range(r.position.y, r.end.y):
					done[i + k * w] = 1
			out.append(r)
	return out


static func _rooms_in(cells: PackedByteArray, w: int, d: int) -> Array:
	var out := []
	var seen := PackedByteArray()
	seen.resize(w * d)
	for start in w * d:
		if cells[start] != FLOOR or seen[start] == 1:
			continue
		var room := PackedInt32Array([start])
		seen[start] = 1
		var i := 0
		while i < room.size():
			var at := room[i]
			i += 1
			var x := at % w
			for n: int in [at - 1 if x > 0 else -1, at + 1 if x < w - 1 else -1, at - w, at + w]:
				if n >= 0 and n < w * d and seen[n] == 0 and cells[n] == FLOOR:
					seen[n] = 1
					room.append(n)
		if room.size() > 12:
			out.append(room)
	return out


# --- Cubes of a model -----------------------------------------------------------------------------------------------------------------------

static func _cubes(out: Array, plan: Dictionary, c: Array) -> void:
	var s: Dictionary = plan.survey
	var cells := Design.unpacked(s.cubes, Monument.CUBES)
	var u: float = s.unit
	var off := Vector3(s.off[0], 0, s.off[1])
	var paint: Array = s.paint.map(func(v: String) -> Color: return Color(v))
	if plan.colors != s.paint.slice(0, 4): # you wanted others: what was dark stays dark
		var order := range(paint.size())
		order.sort_custom(func(a: int, b: int) -> bool: return paint[a].get_luminance() < paint[b].get_luminance())
		var four := c.duplicate()
		four.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
		for i in order.size():
			paint[order[i]] = four[i * 4 / order.size()]
	var top := 1
	for k: Vector3i in cells:
		top = maxi(top, k.y)
	if s.get("hollow", false):
		var long: float = GRAIN[int(plan.grain)]
		for r: Array in _in_blocks(cells, maxi(roundi(long * 1.5 / u), 1), maxi(roundi(long * 0.6 / u), 1)):
			var size := Vector3(r[1]) * u
			var at := (Vector3(r[0]) + Vector3(r[1]) * 0.5) * u + off
			if r[0].y == 0 and r[3]: # what one walks on
				size.y = 0.07
				at.y = 0.035
			var luck := (hash(r[0]) % 100) / 100.0
			Grown._put(out, 2 if r[0].y < top * 0.7 else 5, at, size, Basis(), paint[r[2] % paint.size()], 0.72 + 0.14 * r[0].y / top + 0.07 * luck, 0.04)
		_frame(out, Vector2(plan.door[0], plan.door[1]), Vector2.LEFT, HEAD + 1.0, c)
		return
	for r: Array in Monument.rows(cells):
		var at := Vector3(r[0].x + r[1] * 0.5, r[0].y + 0.5, r[0].z + 0.5) * u + off
		var luck := (hash(r[0]) % 100) / 100.0
		Grown._put(out, 2 if r[0].y < top * 0.7 else 5, at, Vector3(u * r[1], u, u), Basis(), paint[r[2] % paint.size()], 0.72 + 0.14 * r[0].y / top + 0.05 * luck, 0.04)
	_frame(out, Vector2(plan.door[0], plan.door[1]), Vector2.LEFT, HEAD + 1.0, c)


## The same cells in as few blocks as it goes, big ones in the middle of a wall and small ones where something ends: [first cell, how many
## each way, color, is it only floor]. long: the most along the ground, high: the most upwards.
static func _in_blocks(cells: Dictionary, long: int, high: int) -> Array:
	var out := []
	var left := cells.duplicate()
	var keys: Array = cells.keys()
	keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y < b.y if a.y != b.y else (a.z < b.z if a.z != b.z else a.x < b.x))
	var is_flat := func(c: Vector3i) -> bool: return c.y == 0 and not cells.has(c + Vector3i.UP)
	for c: Vector3i in keys:
		if not left.has(c):
			continue
		var color: int = cells[c]
		var flat: bool = is_flat.call(c)
		var size := Vector3i.ONE
		var row := posmod(c.y / maxi(high, 1), 2) # like bricks, every other row begins with a half one
		for axis: int in ([0, 2] if left.get(c + Vector3i.RIGHT, -1) == color else [2, 0]) + [1]:
			if axis == 1 and flat:
				continue
			var most := long if axis != 1 else high
			if axis != 1 and size.x * size.z == 1 and row == 1 and not left.has(c - (Vector3i.RIGHT if axis == 0 else Vector3i.BACK)) and not cells.has(c - (Vector3i.RIGHT if axis == 0 else Vector3i.BACK)):
				most = maxi(long / 2, 1)
			while size[axis] < most:
				var face := size
				face[axis] = 1
				var from := c
				from[axis] += size[axis]
				var fits := true
				for x in face.x:
					for y in face.y:
						for z in face.z:
							var q := from + Vector3i(x, y, z)
							if left.get(q, -1) != color or is_flat.call(q) != flat:
								fits = false
								break
						if not fits:
							break
					if not fits:
						break
				if not fits:
					break
				size[axis] += 1
		for x in size.x:
			for y in size.y:
				for z in size.z:
					left.erase(c + Vector3i(x, y, z))
		out.append([c, size, color, flat])
	return out


# --- For everybody else ------------------------------------------------------------------------------------------------------------------------

static func _runs(plan: Dictionary) -> Array:
	var key := _key(plan)
	_lock.lock()
	var had: Array = _known.get(key, [])
	_lock.unlock()
	if had.is_empty():
		var all := blocks(plan)
		had = [all, Raised._cells(all)]
	if had.size() < 3:
		had.append(Raised._boxes(had[1]))
	return had[2]


static func solids(plan: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var c := Blueprint.area_of(plan).get_center()
	for r: Rect2i in _runs(plan):
		out.append(Rect2(c + Vector2(r.position) * Raised.CELL, Vector2(r.size) * Raised.CELL))
	return out


static func bodies(plan: Dictionary) -> Array:
	return _runs(plan).map(func(r: Rect2i) -> Array:
		var mid := (Vector2(r.position) + Vector2(r.size) * 0.5) * Raised.CELL
		return [Vector3(mid.x, 1.7, mid.y), Vector3(r.size.x * Raised.CELL, 3.4, r.size.y * Raised.CELL)])


static func height(plan: Dictionary) -> float:
	var s: Dictionary = plan.survey
	match s.from:
		"plan": return s.high * int(s.floors) + s.rise
		"model":
			var top := 0
			for c: Vector3i in Design.unpacked(s.cubes, Monument.CUBES):
				top = maxi(top, c.y)
			return (top + 1) * s.unit
	return s.masses.reduce(func(most: float, m: Dictionary) -> float: return maxf(most, m.high + m.rise), 1.0)


## As it looks from far away, in a few boxes: [ground, from, to, which color]
static func from_afar(plan: Dictionary) -> Array:
	var c := Blueprint.area_of(plan).get_center()
	var s: Dictionary = plan.survey
	var way := Basis(Vector3.UP, [PI * 0.5, 0.0, -PI * 0.5, PI][int(plan.faces)])
	var put := func(r: Rect2) -> Rect2:
		var a := way * Vector3(r.position.x, 0, r.position.y)
		var b := way * Vector3(r.end.x, 0, r.end.y)
		return Rect2(c + Vector2(a.x, a.z), Vector2.ZERO).expand(c + Vector2(b.x, b.z))
	if s.from != "outline":
		var box := _box_of(s)
		return [[put.call(box.grow(-0.4)), 0.0, height(plan) * (0.8 if s.from == "model" else 1.0), 0]]
	var out := []
	for m: Dictionary in s.masses.slice(0, 30):
		var box := _box_of({"masses": [m]})
		out.append([put.call(box), m.low, m.high, 0])
		if m.rise > 0.5:
			out.append([put.call(box.grow(-minf(box.size.x, box.size.y) * 0.22)), m.high, m.high + m.rise * 0.8, 3])
	return out


static func told(plan: Dictionary) -> String:
	match plan.survey.from:
		"plan": return "every wall where the drawing has one"
		"model": return "after a model, with a way into it" if not plan.survey.get("hollow", false) else "after a model, with rooms in it"
	return "after its real measures"


static func _is_ring(r: Variant) -> bool:
	return r is Array and r.size() >= 3 and r.size() <= 400 and r.all(func(p: Variant) -> bool: return p is Array and p.size() == 2 and p.all(func(v: Variant) -> bool: return (v is float or v is int) and absf(v) < 60.0))


static func is_sound(p: Dictionary) -> bool:
	if not (p.get("faces") is int or p.get("faces") is float) or not (p.get("grain") is int or p.get("grain") is float) or not p.get("survey") is Dictionary:
		return false
	p.faces = int(p.faces)
	p.grain = int(p.grain)
	if not p.faces in [0, 1, 2, 3] or not p.grain in [0, 1, 2] or p.area[2] < 4.0 or p.area[3] < 4.0 or p.area[2] > 64.0 or p.area[3] > 64.0:
		return false
	var numbers := func(list: Variant, n: int, most: float) -> bool: return list is Array and list.size() == n and list.all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v) and absf(v) <= most)
	if not numbers.call(p.get("door"), 2, 60.0) or not numbers.call(p.get("hole"), 3, 1.0) or not numbers.call(p.get("size"), 2, 64.0):
		return false
	if not p.get("colors") is Array or p.colors.size() != 4 or not p.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c)):
		return false
	var s: Dictionary = p.survey
	match s.get("from"):
		"outline":
			if not s.get("masses") is Array or s.masses.is_empty() or s.masses.size() > 70:
				return false
			for m: Variant in s.masses:
				if not m is Dictionary or not _is_ring(m.get("ring")) or not m.get("inner") is Array or not m.inner.all(_is_ring) or not ROOFS.has(m.get("roof")) or not numbers.call([m.get("low"), m.get("high"), m.get("rise"), m.get("levels")], 4, 90.0):
					return false
				if m.low < 0.0 or m.high <= m.low or m.rise < 0.0 or m.levels < 1 or not [m.get("tint"), m.get("top")].all(func(c: Variant) -> bool: return c is String and (c == "" or Color.html_is_valid(c))):
					return false
			return true
		"plan":
			return numbers.call([s.get("wide"), s.get("deep"), s.get("cell"), s.get("high"), s.get("floors"), s.get("rise")], 6, 400.0) and s.wide >= 8 and s.deep >= 8 and s.cell > 0.005 and s.cell < 3.0 and s.high >= 2.4 and s.high < 8.0 and s.floors >= 1 and s.floors <= 6 \
				and s.rise >= 0.0 and s.rise < 40.0 and ROOFS.has(s.get("roof")) and s.get("cells") is String and s.cells.length() < 90000 and int(s.wide) * int(s.deep) < 90000 and numbers.call(s.get("off", [0.0, 0.0]), 2, 60.0)
		"model":
			return s.get("cubes") is String and s.cubes.length() < Monument.CUBES * 5 and (s.get("unit") is float) and s.unit > 0.01 and s.unit < 3.0 and numbers.call(s.get("off", [0.0, 0.0]), 2, 60.0) and s.get("paint") is Array and s.paint.size() in range(1, 9) and s.paint.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c))
	return false
