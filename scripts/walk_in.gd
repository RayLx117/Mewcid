class_name WalkIn
extends RefCounted
## A 3D model of a house that has rooms in it: out of a game, or because somebody liked furnishing. From outside it's a model like any
## other, but its walls are only walls. So it isn't cut into something to look at, but built: walls, floors and ceilings out of blocks of
## different sizes, as thick as they are, on the ground, with a way in and a way from room to room for somebody with a teapot.
##
## Whether there are rooms nobody has to say: they are where one stands on something, with walls on every side.

const LONG := 92                 # cells along its longest side
const CELLS := 23500             # see Monument.CUBES
const KNEE := 0.45               # metres: what's lower one steps over
const EYES := 1.9
const ROOM := 3.5                # square metres. Less is a cupboard
const LANE := 0.8                # metres to each side of the middle of a way
const LIFTS := [0.0, 0.3, 0.6, 0.9, 1.3, 1.8, 2.3] # how high its floor may lie over the ground around it


## {"cubes", "size", "colors", "m": metres along its longest side, "way", "hollow", "room": square metres} or {} if nobody could stand in it.
static func read(bytes: PackedByteArray, colors: Array) -> Dictionary:
	var got := ShapeReader.triangles_of(bytes)
	if got.is_empty() or got.points.is_empty():
		return {}
	var points: PackedVector3Array = got.points
	var above: float = ShapeReader._without_plate(points, got.colors, got).get("above", -INF)
	var long := LONG
	for attempt in 6:
		var sums := ShapeReader._cubes_of(points, got.colors, got, above, Vector2(long, long))
		if sums.is_empty():
			return {}
		var cells := ShapeReader._off_the_ground(sums.cells)
		ShapeReader._drop_loose(cells)
		if cells.size() < 200:
			return {}
		if cells.size() > CELLS:
			long = maxi(int(long * clampf(sqrt(float(CELLS) / cells.size()) * 0.98, 0.5, 0.95)), 24)
			continue
		var painted := ShapeReader._painted(cells, colors)
		var out := ShapeReader._on_the_ground(painted.cells, painted.colors)
		var real: float = long / sums.by # as long as whoever made it says. Some count in centimeters
		for by: float in [1.0, 0.01, 0.1, 0.0254, 0.3048, 10.0]:
			if real * by > 4.5 and real * by < 60.0:
				real *= by
				break
		if real < 4.5 or real > 60.0:
			real = 14.0
		var most: int = maxi(out.size[0], maxi(out.size[1], out.size[2]))
		out.merge({"m": real, "way": "high" if out.size[1] == most else "long", "hollow": true})
		var found := opened(Design.unpacked(out.cubes, Monument.CUBES), real / most)
		if found.is_empty():
			return {}
		out.room = found.room
		return out
	return {}


# --- Ways ---------------------------------------------------------------------------------------------------

## The same with its floor on the ground, a way in from +z, and every room to be had from there. unit: metres of a cell.
## {"cells", "door": Vector2 in cells, "room": square metres, "rooms"} or {}
static func opened(cells: Dictionary, unit: float) -> Dictionary:
	var best := {}
	var most := 0.0
	for lift: float in LIFTS:
		var up := roundi(lift / unit)
		if up > 0 and lift < unit * 0.6:
			continue
		var ground := Within.new(cells, unit, up)
		var good := ground.much * (0.35 + 0.65 * ground.floored) # under many a house it's hollow, too, and nobody made a floor there
		if good > most * 1.15 + 0.2:
			most = good
			best = {"much": ground.much, "ground": ground, "up": up}
	if best.is_empty() or best.much < ROOM:
		return {}
	var g: Within = best.ground
	var way: Dictionary = g.way_in()
	if way.is_empty():
		return {}
	var gone: Dictionary = g.lane(way)
	var rooms: int = g.connect_rooms(way, gone)
	var high := ceili(Measured.HEAD / unit)
	var out := {}
	for c: Vector3i in cells:
		var at := Vector3i(c.x, c.y - best.up, c.z)
		var p := Vector2i(c.x, c.z)
		if at.y < 0 or gone.has(p) and at.y > 0 and at.y < high:
			continue
		if at.y > 0 and at.y * unit < KNEE and not g.blocked.has(p) and not out.has(Vector3i(p.x, 0, p.y)): # its floor. It becomes a thin one, see Measured._cubes
			at.y = 0
		elif at.y > 0 and at.y * unit < KNEE and not g.blocked.has(p):
			out[Vector3i(p.x, 0, p.y)] = cells[c]
			continue
		out[at] = cells[c]
	var quarter: int = way.side
	var door: Vector2i = way.door
	if quarter > 0: # its front is +z from now on
		var turned := {}
		for c: Vector3i in out:
			var p := turn(Vector2i(c.x, c.z), quarter)
			turned[Vector3i(p.x, c.y, p.y)] = out[c]
		out = turned
		door = turn(door, quarter)
	return {"cells": out, "door": Vector2(door) + Vector2.ONE * 0.5, "room": g.much, "rooms": rooms}


static func turn(p: Vector2i, quarters: int) -> Vector2i:
	for i in quarters:
		p = Vector2i(-p.y, p.x)
	return p


## What it's like to walk around in there.
class Within:
	var unit: float
	var blocked := {}            # one bumps into something there
	var room := {}               # one stands in a room there
	var much := 0.0              # square metres of that
	var floored := 0.0           # on how much of it there is something to stand on
	var low := Vector2i.MAX
	var top := Vector2i.MIN

	func _init(cells: Dictionary, metres: float, up: int) -> void:
		unit = metres
		var knee := maxi(ceili(KNEE / unit), 1)
		var eyes := maxi(int(EYES / unit), knee + 1)
		var roofed := {}
		var under := {}
		for c: Vector3i in cells:
			var y := c.y - up
			var p := Vector2i(c.x, c.z)
			low = low.min(p)
			top = top.max(p)
			if y >= knee and y <= eyes:
				blocked[p] = true
			elif y > eyes:
				roofed[p] = true
			elif y < knee and y * unit > -0.35:
				under[p] = true
		# Walls on every side of it?
		var seen := {}
		for turned in 2:
			var a := low if turned == 0 else Vector2i(low.y, low.x)
			var b := top if turned == 0 else Vector2i(top.y, top.x)
			for line in range(a.y, b.y + 1):
				var first := 1 << 30
				var last := -(1 << 30)
				for i in range(a.x, b.x + 1):
					if blocked.has(Vector2i(i, line) if turned == 0 else Vector2i(line, i)):
						first = mini(first, i)
						last = maxi(last, i)
				for i in range(first + 1, last):
					var p := Vector2i(i, line) if turned == 0 else Vector2i(line, i)
					if not blocked.has(p):
						seen[p] = seen.get(p, 0) + 1
		var wide := {}
		for p: Vector2i in seen:
			if seen[p] == 2 and roofed.has(p):
				wide[p] = true
		# Only where one can turn around.
		var r := maxi(int(0.55 / unit), 1)
		for p: Vector2i in wide:
			if [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)].all(func(d: Vector2i) -> bool: return not blocked.has(p + d) and wide.has(p + d)):
				room[p] = true
		much = room.size() * unit * unit
		floored = room.keys().filter(func(p: Vector2i) -> bool: return under.has(p)).size() / maxf(room.size(), 1.0)


	## From which side the fewest things are in the way: {"side": quarter turns until it's the front, "door": Vector2i, "from", "to", "along"}
	func way_in() -> Dictionary:
		var best := {}
		var least := INF
		var half := maxi(roundi(Measured.WAY * 0.5 / unit), 1)
		for side in 4: # from +z, +x, -z, -x
			var into: Vector2i = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0)][side]
			var across := Vector2i(absi(into.y), absi(into.x))
			var span := (top - low) * across
			var middle := low.x + top.x if across.x else low.y + top.y
			for k in range(half, span.x + span.y - half + 1):
				var from := Vector2i(low.x + k if across.x else (top.x if into.x < 0 else low.x), low.y + k if across.y else (top.y if into.y < 0 else low.y))
				var p := from
				var cost := 0.0
				var door := Vector2i.MAX
				var deep := 0
				while p.x >= low.x and p.y >= low.y and p.x <= top.x and p.y <= top.y and cost < least:
					if room.has(p):
						if door == Vector2i.MAX: # it stands open, so the way in is where the roof begins
							door = p
						cost += deep * unit * 0.12 + absf((p.x if across.x else p.y) * 2.0 - middle) * 0.5 * unit * 0.12 + (0.0 if side == 0 else 0.9)
						if cost < least:
							least = cost
							best = {"side": side, "door": door, "from": from, "to": p, "across": across, "half": half}
						break
					for s in range(-half, half + 1):
						if blocked.has(p + across * s):
							cost += unit * (1.0 if absi(s) < half else 0.5)
							if door == Vector2i.MAX and absi(s) < half:
								door = p
					p += into
					deep += 1
		if not best.is_empty():
			best.side = [0, 1, 2, 3][best.side]
		return best


	## What has to go for that.
	func lane(way: Dictionary) -> Dictionary:
		var gone := {}
		var step: Vector2i = (way.to - way.from).sign()
		var p: Vector2i = way.from
		for i in 400:
			for s in range(-way.half, way.half + 1):
				gone[p + way.across * s] = true
			if p == way.to:
				break
			p += step
		return gone


	## The shortest way to every room that one can't get to yet, through walls if it has to be. How many rooms there are in the end.
	func connect_rooms(way: Dictionary, gone: Dictionary) -> int:
		var had := {}
		var rooms := 1
		var wide := ceili(LANE / unit)
		var fresh: Array[Vector2i] = [way.to]
		var fits := func(p: Vector2i) -> bool: # somebody fits through there
			for x: int in [-1, 0, 1]:
				for y: int in [-1, 0, 1]:
					var q := p + Vector2i(x, y) * maxi(roundi(0.5 / unit), 1)
					if blocked.has(q) and not gone.has(q):
						return false
			return true
		for attempt in 14:
			while not fresh.is_empty():
				var p: Vector2i = fresh.pop_back()
				if had.has(p):
					continue
				had[p] = true
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q := p + d
					if not had.has(q) and room.has(q) or gone.has(q) and not had.has(q) or not had.has(q) and _is_within(q) and fits.call(q):
						fresh.append(q)
			var rest := {}
			for p: Vector2i in room:
				if not had.has(p):
					rest[p] = true
			for p: Vector2i in rest.keys(): # cupboards don't count
				if not rest.has(p):
					continue
				var group: Array[Vector2i] = [p]
				rest.erase(p)
				var i := 0
				while i < group.size():
					for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						if rest.erase(group[i] + d):
							group.append(group[i] + d)
					i += 1
				if group.size() * unit * unit > ROOM * 0.5:
					for q in group:
						rest[q] = true
					break
				for q in group:
					had[q] = true
			if rest.is_empty():
				break
			var path := _path(had, rest)
			if path.is_empty():
				break
			for p: Vector2i in path:
				for x in range(-wide, wide + 1):
					for y in range(-wide, wide + 1):
						if Vector2(x, y).length() * unit <= LANE and _is_within(p + Vector2i(x, y)):
							gone[p + Vector2i(x, y)] = true
				had.erase(p)
				fresh.append(p)
			rooms += 1
		return rooms


	## Not through the outer walls: only where walls are on both sides.
	func _is_within(p: Vector2i) -> bool:
		return p.x > low.x + 1 and p.y > low.y + 1 and p.x < top.x - 1 and p.y < top.y - 1


	func _path(from: Dictionary, to: Dictionary) -> Array:
		var cost := {}
		var back := {}
		var rows: Array = [[]] # by what it costs so far
		for p: Vector2i in from:
			if room.has(p):
				cost[p] = 0
				rows[0].append(p)
		var at := 0
		while at < rows.size():
			var i := 0
			while i < rows[at].size():
				var p: Vector2i = rows[at][i]
				i += 1
				if cost[p] < at:
					continue
				if to.has(p):
					var out := []
					while back.has(p):
						out.append(p)
						p = back[p]
					return out
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q := p + d
					if not _is_within(q):
						continue
					var much: int = at + (8 if blocked.has(q) else 1 if room.has(q) else 2)
					if much < cost.get(q, 1 << 30) and much < 400:
						cost[q] = much
						back[q] = p
						while rows.size() <= much:
							rows.append([])
						rows[much].append(q)
			at += 1
		return []
