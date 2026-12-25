class_name Garden
extends RefCounted
## What the raccoon makes of open ground: a plan (kept with the world) becomes lawns, hedges, trees, water and flower beds,
## in the same blocks as his buildings, so they are measured, drawn, built and changed the same way (see blueprint.gd).
## A plan: {"kind": "garden", "area", "seed", "manner", "openings": ways in, "style": see STYLES, "grown": 0 to 1, "quirks",
##   "figure"...: a statue, as over a door}
## The ground is cut into squares of half a tile. First every square gets a use, then the uses become blocks.

enum { LAWN, PATH, BED, WATER, HEDGE, GRAVEL, MOSS, SOIL, NOTHING }

const STYLES := ["parterre", "wild", "zen", "orchard", "square", "vegetables", "maze"]
const PLACES := ["parterre", "wild", "zen", "orchard", "square", "vegetables", "maze", Monument.STYLE] # the last one is built around something big
const TREES := ["round", "cone", "poplar", "cloud", "blossom"]
const CELL := 0.85
const MOST := 1700             # blocks, without what stands on a big pedestal
const NAMES := {"parterre": ["the flower garden", "the four gardens"], "wild": ["the wild garden", "the meadow"], "zen": ["the stone garden", "the sand garden"], "orchard": ["the orchard", "the fruit garden"],
	"square": ["the square", "the little square"], "vegetables": ["the vegetable garden", "the kitchen garden"], "maze": ["the maze", "the hedge maze"], "monument": ["the big one"]}


static func _size(plan: Dictionary) -> Vector2i:
	return Vector2i((Vector2(plan.area[2], plan.area[3]) / CELL).round())


static func _spot(size: Vector2i, c: Vector2) -> Vector2: # the middle of a square, from the middle of it all
	return (c + Vector2(0.5, 0.5) - Vector2(size) * 0.5) * CELL


## What goes where: {"size", "use": one per square, "trees": [[spot, kind, size, odd]], "things": [[what, spot, turn]], "walls": thin hedges [Rect2]}
static func layout(plan: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.seed)
	var n := _size(plan)
	var use := PackedByteArray()
	use.resize(n.x * n.y)
	var out := {"size": n, "use": use, "trees": [], "things": [], "walls": []}
	var area := Rect2(plan.area[0], plan.area[1], plan.area[2], plan.area[3])
	var doors := []
	for o: Array in plan.openings:
		var at := ((Vector2(o[0], o[1]) - area.position) / CELL - Vector2(0.5, 0.5))
		doors.append(at.clamp(Vector2.ZERO, Vector2(n) - Vector2.ONE))
	var mid := (Vector2(n) - Vector2.ONE) * 0.5
	var main: String = plan.manner.get("tree", "round")
	var other: String = TREES[rng.randi() % TREES.size()]
	var put := func(x: int, y: int, what: int) -> void:
		if x >= 0 and y >= 0 and x < n.x and y < n.y:
			use[y * n.x + x] = what
	var get_use := func(x: int, y: int) -> int:
		return use[y * n.x + x] if x >= 0 and y >= 0 and x < n.x and y < n.y else -1
	var round_spot := func(c: Vector2, r: float, what: int, rough := 0.0) -> void:
		for y in n.y:
			for x in n.x:
				var d := Vector2(x, y).distance_to(c)
				var a := (Vector2(x, y) - c).angle()
				if d <= r * (1.0 + rough * sin(a * 3.0 + c.x) * 0.5 + rough * sin(a * 2.0 + c.y) * 0.5):
					put.call(x, y, what)
	# A way from a to b, three squares wide. bend: how far it swings to the side.
	var way := func(a: Vector2, b: Vector2, what: int, bend := 0.0, wide := 1.35) -> void:
		var long := a.distance_to(b)
		for i in int(long * 2.0) + 1:
			var t := i / maxf(long * 2.0, 1.0)
			round_spot.call(a.lerp(b, t) + (b - a).normalized().orthogonal() * sin(t * TAU) * bend, wide, what)
	var ways_in := func(to: Vector2, what: int, bend := 0.0) -> void:
		for d: Vector2 in doors:
			if bend == 0.0: # straight in, then a corner
				var turn := Vector2(d.x, to.y) if d.y <= 0.5 or d.y >= n.y - 1.5 else Vector2(to.x, d.y)
				way.call(d, turn, what)
				way.call(turn, to, what)
			else:
				way.call(d, to, what, bend)
	var is_near := func(c: Vector2, what: Array, far: float) -> bool:
		for y in range(floori(c.y - far), ceili(c.y + far) + 1):
			for x in range(floori(c.x - far), ceili(c.x + far) + 1):
				if Vector2(x, y).distance_to(c) <= far and what.has(get_use.call(x, y)):
					return true
		return false
	var tree := func(c: Vector2, kind: String, big: float) -> bool:
		if c.x < 0.6 or c.y < 0.6 or c.x > n.x - 1.6 or c.y > n.y - 1.6 or is_near.call(c, [PATH, WATER], 1.2) or out.trees.any(func(t: Array) -> bool: return t[0].distance_to(_spot(n, c)) < 2.1) or out.things.any(func(t: Array) -> bool: return t[1].distance_to(_spot(n, c)) < 1.9):
			return false
		out.trees.append([_spot(n, c), kind, big, rng.randf() < 0.08])
		return true
	match plan.style:
		Monument.STYLE: # a round plate of stone, and that's all it needs
			use.fill(NOTHING)
			out.use = use
			round_spot.call(mid, minf(mid.x, mid.y) + 0.5, PATH)
			out.things.append([Monument.STYLE, Vector2.ZERO, 0.0])
		"parterre": # everything is there twice, or four times
			for x in n.x:
				for y in n.y:
					if x == 0 or y == 0 or x == n.x - 1 or y == n.y - 1:
						put.call(x, y, HEDGE)
			var inset := rng.randi_range(1, 2)
			for x in range(2, n.x - 2):
				for y in range(2, n.y - 2):
					var q := Vector2(minf(x, n.x - 1 - x), minf(y, n.y - 1 - y))
					if q.x >= 2 + inset and q.y >= 2 + inset:
						put.call(x, y, BED if int(q.x + q.y) % 4 != 3 else LAWN)
			ways_in.call(mid, PATH)
			way.call(Vector2(mid.x, 1), Vector2(mid.x, n.y - 2), PATH)
			way.call(Vector2(1, mid.y), Vector2(n.x - 2, mid.y), PATH)
			round_spot.call(mid, 3.1, PATH)
			out.things.append(["statue" if plan.has("figure") else "fountain", Vector2.ZERO, 0.0])
			for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				tree.call(mid + s * (mid - Vector2(1.9, 1.9)), main if main != "round" else "cone", 0.8)
		"wild": # as if nobody had done anything. That's the most work
			var pond := mid + Vector2(rng.randf_range(-0.22, 0.22) * n.x, rng.randf_range(-0.22, 0.22) * n.y)
			var bench := mid + (mid - pond).normalized() * minf(mid.x, mid.y) * 0.45
			for i in rng.randi_range(3, 5):
				round_spot.call(Vector2(rng.randf() * n.x, rng.randf() * n.y), rng.randf_range(1.0, 2.1), BED, 0.5)
			round_spot.call(pond, clampf(minf(n.x, n.y) * 0.17, 1.8, 3.4), WATER, 0.35)
			for d: Vector2 in doors:
				way.call(d, d.lerp(bench, 0.98), PATH, rng.randf_range(-1.6, 1.6), 1.2)
			round_spot.call(bench, 1.6, PATH)
			out.things.append(["bench", _spot(n, bench), (pond - bench).angle()])
			for i in 60:
				if out.trees.size() < n.x * n.y / 34.0:
					tree.call(Vector2(rng.randf() * n.x, rng.randf() * n.y), main if rng.randf() < 0.7 else other, rng.randf_range(0.7, 1.35))
		"zen": # nothing much, but exactly there
			use.fill(GRAVEL)
			out.use = use
			var islands := []
			for i in 40:
				var c := Vector2(rng.randf_range(2.5, n.x - 3.5), rng.randf_range(2.5, n.y - 3.5))
				if islands.size() < 3 + n.x * n.y / 220.0 and islands.all(func(o: Vector2) -> bool: return o.distance_to(c) > 4.4) and doors.all(func(d: Vector2) -> bool: return Geometry2D.get_closest_point_to_segment(c, d, mid).distance_to(c) > 3.2):
					islands.append(c)
					round_spot.call(c, rng.randf_range(1.2, 1.9), MOSS, 0.3)
			for i in islands.size():
				if i == 0:
					out.trees.append([_spot(n, islands[i]), "cloud", 1.0, false])
				else:
					for k: int in [3, 1, 2][i % 3]: # stones only come in odd numbers, if you count all of them
						out.things.append(["stone", _spot(n, islands[i] + Vector2.from_angle(k * 2.3 + i) * (0.75 if k > 0 else 0.0)), rng.randf() + k])
			for d: Vector2 in doors:
				way.call(d, mid, PATH, 0.0, 0.8)
			out.things.append(["lantern", _spot(n, mid + Vector2(1.9, -1.6)), 0.0])
		"orchard":
			ways_in.call(mid, PATH)
			var gap := rng.randi_range(3, 4)
			for y in range(2, n.y - 1, gap):
				for x in range(2 + (int(y / float(gap)) % 2) * int(gap * 0.5), n.x - 1, gap):
					tree.call(Vector2(x, y), main if main in ["round", "blossom"] else "blossom", 0.85)
			round_spot.call(mid, 1.6, PATH)
			out.things.append(["bench", _spot(n, mid), rng.randi() % 4 * PI * 0.5])
		"square": # where all the ways meet
			use.fill(PATH)
			out.use = use
			for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var c := mid + s * (mid - Vector2(2.2, 2.2))
				for x in range(-1, 2):
					for y in range(-1, 2):
						put.call(roundi(c.x) + x, roundi(c.y) + y, SOIL)
				out.trees.append([_spot(n, c.round()), main, 1.0, false])
				out.things.append(["lamp", _spot(n, mid + s * 4.0), 0.0])
			for a in 4:
				var d := Vector2.from_angle(a * PI * 0.5)
				var at := mid + d * (mid - Vector2(1.0, 1.0))
				if doors.all(func(o: Vector2) -> bool: return o.distance_to(at) > 3.5):
					out.things.append(["bench", _spot(n, at), (-d).angle()])
			out.things.append(["statue" if plan.has("figure") else "fountain", Vector2.ZERO, 0.0])
		"vegetables":
			var along_x := absf(doors[0].x - mid.x) > absf(doors[0].y - mid.y)
			for x in range(1, n.x - 1):
				for y in range(1, n.y - 1):
					var row: int = x if along_x else y
					put.call(x, y, BED if posmod(row - 1, 5) < 2 else LAWN)
			ways_in.call(mid, PATH)
			way.call(Vector2(mid.x, 0.5) if along_x else Vector2(0.5, mid.y), Vector2(mid.x, n.y - 1.5) if along_x else Vector2(n.x - 1.5, mid.y), PATH, 0.0, 1.2)
			out.things.append(["scarecrow", _spot(n, mid + (Vector2(2.6, 2.6))), 0.4])
			tree.call(Vector2(1.6, 1.6), main, 0.9)
		"maze": # hedges between squares of two tiles, and one way through
			use.fill(GRAVEL)
			out.use = use
			var rooms := Vector2i(maxi(int(n.x * CELL / 2.55), 2), maxi(int(n.y * CELL / 2.55), 2))
			var each := Vector2(plan.area[2], plan.area[3]) / Vector2(rooms)
			var open := {}
			var start := Vector2i((Vector2(doors[0]) * CELL / each).floor()).clamp(Vector2i.ZERO, rooms - Vector2i.ONE)
			var been := {start: true}
			var trail: Array[Vector2i] = [start]
			while not trail.is_empty():
				var c: Vector2i = trail[-1]
				var next: Array[Vector2i] = []
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var o := c + d
					if Rect2i(Vector2i.ZERO, rooms).has_point(o) and not been.has(o):
						next.append(o)
				if next.is_empty():
					trail.pop_back()
					continue
				var o := next[rng.randi() % next.size()]
				open[[c, o]] = true
				open[[o, c]] = true
				been[o] = true
				trail.append(o)
			var half := Vector2(plan.area[2], plan.area[3]) * 0.5
			for x in rooms.x:
				for y in rooms.y:
					var c := Vector2i(x, y)
					var r := Rect2(Vector2(c) * each - half, each)
					for row: Array in [[Vector2i.RIGHT, Rect2(r.end.x, r.position.y, 0, r.size.y)], [Vector2i.DOWN, Rect2(r.position.x, r.end.y, r.size.x, 0)]]:
						if Rect2i(Vector2i.ZERO, rooms).has_point(c + row[0]) and not open.has([c, c + row[0]]) and rng.randf() > 0.12: # a few loops, so nobody is stuck behind somebody
							out.walls.append(row[1].grow(0.2))
			for side in 4: # and around it
				var d := Blueprint.out_of(side)
				var a := Blueprint.along(side)
				var long := half.dot(a.abs())
				var cut := []
				for o: Array in plan.openings:
					if Blueprint.side_of(area, Vector2(o[0], o[1])) == side:
						cut.append((Vector2(o[0], o[1]) - area.get_center()).dot(a))
				cut.sort()
				var from := -long
				for t: float in cut + [long + 1.5]:
					if t - 1.5 - from > 0.4:
						out.walls.append(Rect2(d * (half.dot(d.abs()) - 0.2) + a * from, Vector2.ZERO).expand(d * (half.dot(d.abs()) - 0.2) + a * minf(t - 1.5, long)).grow(0.2))
					from = t + 1.5
			var clear: Array[Rect2] = [] # nothing right behind a way in
			for o: Array in plan.openings:
				var into := -Blueprint.out_of(Blueprint.side_of(area, Vector2(o[0], o[1])))
				var foot := Vector2(o[0], o[1]) - area.get_center() + into * 0.9
				clear.append(Rect2(foot, Vector2.ZERO).expand(foot + into * 1.3).grow(0.75))
			out.walls = out.walls.filter(func(w: Rect2) -> bool: return not clear.any(func(r: Rect2) -> bool: return r.intersects(w)))
	# Every way in stays wide open.
	for d: Vector2 in doors:
		if not plan.style in ["zen", "maze", Monument.STYLE]:
			round_spot.call(d, 1.9, PATH)
		out.trees = out.trees.filter(func(t: Array) -> bool: return t[0].distance_to(_spot(n, d)) > 2.5)
		out.things = out.things.filter(func(t: Array) -> bool: return t[1].distance_to(_spot(n, d)) > 2.2)
	out.use = use
	return out


## Runs of the same use along x, not longer than most: [use, x, y, how many].
static func _runs(l: Dictionary, most: int) -> Array:
	var out := []
	var n: Vector2i = l.size
	for y in n.y:
		var x := 0
		while x < n.x:
			var u: int = l.use[y * n.x + x]
			var k := 1
			while x + k < n.x and l.use[y * n.x + x + k] == u and k < most:
				k += 1
			out.append([u, x, y, k])
			x += k
	return out


static func _run_area(l: Dictionary, r: Array) -> Rect2:
	var a := _spot(l.size, Vector2(r[1], r[2])) - Vector2.ONE * CELL * 0.5
	return Rect2(a, Vector2(r[3] * CELL, CELL))


const ROOM := {"fountain": 1.15, "statue": 0.75, "bench": 0.62, "lamp": 0.2, "lantern": 0.3, "stone": 0.42, "scarecrow": 0.3}

## What nobody walks through, in the world: [Rect2, how high].
static func bodies(plan: Dictionary) -> Array:
	var l := layout(plan)
	var c := Rect2(plan.area[0], plan.area[1], plan.area[2], plan.area[3]).get_center()
	var out := []
	for r: Array in _runs(l, 100):
		if r[0] == HEDGE or r[0] == WATER:
			var a := _run_area(l, r)
			out.append([Rect2(a.position + c, a.size).grow(-0.12 if r[0] == HEDGE else -0.02), 0.95 if r[0] == HEDGE else 0.25])
	for w: Rect2 in l.walls:
		out.append([Rect2(w.position + c, w.size), 1.35])
	for t: Array in l.trees:
		out.append([Rect2(c + t[0], Vector2.ZERO).grow(0.2), 2.4])
	for t: Array in l.things:
		if t[0] == Monument.STYLE:
			for row: Array in Monument.bodies(plan.work):
				out.append([Rect2(row[0].position + c, row[0].size), row[1]])
			continue
		out.append([Rect2(c + t[1], Vector2.ZERO).grow(ROOM[t[0]]), 0.5 if t[0] in ["bench", "stone"] else 1.6])
	return out


static func solids(plan: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for row: Array in bodies(plan):
		out.append(row[0])
	return out


# --- Blocks --------------------------------------------------------------------------------

static func _leaf(plan: Dictionary, luck: float) -> Color:
	var base := Color.from_ok_hsl(0.36 + 0.05 * sin(int(plan.seed) * 0.7), 0.4, 0.55)
	return base.lerp(Color.from_ok_hsl(0.28, 0.42, 0.62), luck)


## A round gray plate. The rows are thin, so the edge is round as well.
static func _plate(out: Array, r: float, rng: RandomNumberGenerator) -> void:
	var rows := clampi(roundi(r * 2.0 / 0.35), 12, 30)
	var thin := r * 2.0 / rows
	for i in rows:
		var z := (i + 0.5) * thin - r
		var half := sqrt(maxf(r * r - z * z, 0.0))
		var parts := maxi(roundi(half * 2.0 / maxf(r * 0.3, 0.9)), 1)
		for k in parts:
			var wide := half * 2.0 / parts
			Blueprint._add(out, 1, Vector3((k + 0.5) * wide - half, 0.03, z), Vector3(wide, 0.06, thin), Color("8f939c"), 0.62 + 0.05 * ((k + int(i / 3.0)) % 2) + 0.02 * rng.randf(), 0.0, false, 0.0, i)


static func blocks(plan: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	var l := layout(plan)
	var n: Vector2i = l.size
	var m: Dictionary = plan.manner
	var colors: Array = m.colors.map(func(c: Variant) -> Color: return Manner.quiet(Color(str(c))))
	var grass := Color.from_ok_hsl(0.35, 0.36, 0.5)
	var petals: Array[Color] = [colors[3], Color.from_ok_hsl(fposmod(colors[3].ok_hsl_h + 0.12, 1.0), 0.55, 0.72), Color("e8dfc8"), Color.from_ok_hsl(fposmod(colors[3].ok_hsl_h + 0.5, 1.0), 0.5, 0.7)]
	var pave: Color = colors[1].lerp(Color("b9b2a6"), 0.55)
	var stripes := int(plan.seed) % 2 == 0
	if plan.style == Monument.STYLE:
		_plate(out, minf(plan.area[2], plan.area[3]) * 0.5, rng)
	for r: Array in ([] if plan.style == Monument.STYLE else _runs(l, 3)):
		var a := _run_area(l, r)
		var at := Vector3(a.get_center().x, 0, a.get_center().y)
		var row := int(r[2])
		match r[0]:
			LAWN: # mown up and down
				var light: float = 0.74 + 0.07 * (int(row / 2.0) % 2) if stripes else 0.74 + 0.05 * rng.randf()
				Blueprint._add(out, 0, at + Vector3(0, 0.03, 0), Vector3(a.size.x, 0.06, a.size.y), grass, light, 0.0, false, 0.0, row)
				if rng.randf() < 0.1:
					Blueprint._add(out, 6, at + Vector3(rng.randf_range(-0.3, 0.3), 0.11, rng.randf_range(-0.3, 0.3)), Vector3(0.1, 0.12, 0.1), petals[rng.randi() % 4], 1.0, 0.1, false, 0.0, row)
			PATH:
				for k in int(r[3]):
					Blueprint._add(out, 1, Vector3(a.position.x + (k + 0.5) * CELL, 0.025, at.z), Vector3(CELL - 0.05, 0.05, CELL - 0.05), pave, 0.62 + 0.13 * ((int(r[1]) + k + row) % 2) + 0.04 * rng.randf(), 0.0, false, 0.0, row)
			GRAVEL:
				Blueprint._add(out, 0, at + Vector3(0, 0.02, 0), Vector3(a.size.x, 0.04, a.size.y), Color("cbc6ba"), 0.78, 0.0, false, 0.0, row)
				if plan.style == "zen": # raked
					for k in 2:
						Blueprint._add(out, 6, at + Vector3(0, 0.05, (k - 0.5) * CELL * 0.5), Vector3(a.size.x, 0.03, 0.09), Color("dcd8cd"), 0.95, 0.0, false, 0.0, row)
			MOSS:
				Blueprint._add(out, 0, at + Vector3(0, 0.08, 0), Vector3(a.size.x, 0.16, a.size.y), Color.from_ok_hsl(0.33, 0.42, 0.42), 0.75 + 0.06 * rng.randf(), 0.0, false, 0.0, row)
			SOIL:
				Blueprint._add(out, 0, at + Vector3(0, 0.05, 0), Vector3(a.size.x, 0.1, a.size.y), Color("5d4a3c"), 0.6, 0.0, false, 0.0, row)
			WATER:
				Blueprint._add(out, 0, at + Vector3(0, 0.035, 0), Vector3(a.size.x, 0.07, a.size.y), Color.from_ok_hsl(0.56, 0.5, 0.42), 0.8 + 0.12 * rng.randf(), 0.25, false, 0.0, row)
				if rng.randf() < 0.22: # a leaf on the water
					Blueprint._add(out, 6, at + Vector3(rng.randf_range(-0.2, 0.2), 0.085, 0), Vector3(0.3, 0.03, 0.26), grass, 0.95, 0.0, false, 0.0, row)
			HEDGE:
				Blueprint._add(out, 2, at + Vector3(0, 0.45, 0), Vector3(a.size.x - 0.02, 0.9, CELL * 0.72) if r[3] > 1 else Vector3(CELL * 0.72, 0.9, CELL + 0.02), _leaf(plan, 0.1), 0.66 + 0.06 * rng.randf(), 0.0, false, 0.0, row)
				Blueprint._add(out, 2, at + Vector3(0, 0.93, 0), Vector3(a.size.x - 0.1, 0.08, CELL * 0.6) if r[3] > 1 else Vector3(CELL * 0.6, 0.08, CELL), _leaf(plan, 0.4), 0.85, 0.0, false, 0.0, row)
			BED:
				Blueprint._add(out, 0, at + Vector3(0, 0.06, 0), Vector3(a.size.x, 0.12, a.size.y), Color("5d4a3c"), 0.62, 0.0, false, 0.0, row)
				for k in int(r[3]):
					var x := int(r[1]) + k
					var kind := (int(minf(x, n.x - 1 - x) + minf(row, n.y - 1 - row)) if plan.style == "parterre" else (int((x if int(plan.seed) % 2 == 0 else row) / 5.0) if plan.style == "vegetables" else rng.randi())) % 4
					var tall: float = [0.3, 0.42, 0.24, 0.55][kind] * lerpf(0.5, 1.0, plan.grown)
					for f in (1 if n.x * n.y > 500 else 2):
						var p := Vector3(a.position.x + (k + 0.3 + 0.4 * f) * CELL, 0.12, at.z + (0.18 if f == 0 else -0.18) + rng.randf_range(-0.05, 0.05))
						Blueprint._add(out, 6, p + Vector3(0, tall * 0.4, 0), Vector3(0.22, tall * 0.8, 0.22), _leaf(plan, 0.3), 0.75, 0.0, false, 0.0, row)
						Blueprint._add(out, 6, p + Vector3(0, tall * 0.8 + 0.05, 0), Vector3(0.24, 0.13, 0.24), petals[kind], 0.98, 0.08, false, 0.0, row)
	for w: Rect2 in l.walls:
		var c := w.get_center()
		var long := maxf(w.size.x, w.size.y)
		var parts := maxi(roundi(long / 1.3), 1)
		for k in parts:
			var t := (k + 0.5) / parts - 0.5
			var at := Vector3(c.x + (t * long if w.size.x > w.size.y else 0.0), 0.66, c.y + (t * long if w.size.y >= w.size.x else 0.0))
			var size := Vector3(long / parts, 1.32, w.size.y) if w.size.x > w.size.y else Vector3(w.size.x, 1.32, long / parts)
			Blueprint._add(out, 2, at, size, _leaf(plan, 0.15 * (k % 2)), 0.66 + 0.06 * rng.randf(), 0.0, false, 0.0, roundi(c.y))
			Blueprint._add(out, 2, at + Vector3(0, 0.7, 0), size * Vector3(0.96, 0, 0.96) + Vector3(0, 0.09, 0) - Vector3(0.05, 0, 0.05), _leaf(plan, 0.5), 0.88, 0.0, false, 0.0, roundi(c.y))
	for t: Array in l.things:
		if t[0] == Monument.STYLE:
			Monument.blocks(out, plan, colors, pave, rng)
			continue
		_thing(out, plan, t, colors, pave)
	for t: Array in l.trees:
		tree(out, Vector3(t[0].x, 0.05, t[0].y), t[1], t[2] * lerpf(0.5, 1.0, plan.grown), plan, t[3], rng)
	return out


## One tree. at: its foot, from the middle of the area. big: 1 is about four metres.
static func tree(out: Array, at: Vector3, kind: String, big: float, plan: Dictionary, odd: bool, rng: RandomNumberGenerator, side := 90) -> void:
	var bark := Color("74563f")
	var leaf := _leaf(plan, rng.randf() * 0.5)
	if kind == "blossom":
		leaf = Color.from_ok_hsl(0.98 if int(plan.seed) % 3 != 0 else 0.12, 0.5, 0.78)
	if odd: # there's always one
		leaf = Color.from_ok_hsl(rng.randf(), 0.5, 0.68)
	side += roundi(at.x * 3.0 + at.z)
	var part := func(p: Vector3, s: Vector3, c: Color, shade: float, stage: int) -> void:
		Blueprint._add(out, stage, at + p * big, s * big, c, shade, 0.0, stage == 5, 0.0, side)
	match kind:
		"cone":
			part.call(Vector3(0, 0.3, 0), Vector3(0.28, 0.6, 0.28), bark, 0.7, 2)
			for i in 6:
				var w := 1.9 - i * 0.31
				part.call(Vector3(0, 0.75 + i * 0.55, 0), Vector3(w, 0.5, w), leaf.darkened(0.12), 0.66 + 0.05 * i, 5)
		"poplar":
			part.call(Vector3(0, 0.35, 0), Vector3(0.26, 0.7, 0.26), bark, 0.7, 2)
			for i in 5:
				var w: float = [0.75, 1.05, 1.1, 0.85, 0.45][i]
				part.call(Vector3((i % 2) * 0.08 - 0.04, 1.1 + i * 0.85, 0), Vector3(w, 0.86, w), leaf, 0.68 + 0.05 * i, 5)
		"cloud": # cut for a hundred years, or since Tuesday
			var lean := rng.randf_range(-0.35, 0.35)
			for i in 4:
				part.call(Vector3(lean * i * 0.7, 0.35 + i * 0.6, sin(i * 1.7) * 0.16), Vector3(0.26 - i * 0.03, 0.66, 0.26 - i * 0.03), bark, 0.7, 2)
			for i in 5:
				var a := i * 2.4
				var far := 0.95 if i < 4 else 0.0
				var p := Vector3(lean * (1.0 + i * 0.35) + cos(a) * far, 1.35 + i * 0.36, sin(a) * far)
				part.call(p, Vector3(1.25, 0.26, 1.1), leaf, 0.7, 5)
				part.call(p + Vector3(0, 0.2, 0), Vector3(0.85, 0.16, 0.75), leaf.lightened(0.1), 0.9, 5)
		_:
			part.call(Vector3(0, 0.8, 0), Vector3(0.3, 1.6, 0.3), bark, 0.7, 2)
			part.call(Vector3(0.28, 1.5, 0.1), Vector3(0.5, 0.14, 0.14), bark, 0.7, 2)
			for row: Array in [[Vector3(0, 2.3, 0), Vector3(1.9, 1.1, 1.9)], [Vector3(0, 2.35, 0), Vector3(2.4, 0.7, 1.3)], [Vector3(0, 2.25, 0), Vector3(1.3, 0.75, 2.4)], [Vector3(0.1, 3.05, -0.1), Vector3(1.3, 0.6, 1.3)], [Vector3(-0.55, 2.75, 0.5), Vector3(0.9, 0.7, 0.9)], [Vector3(0.65, 1.95, 0.6), Vector3(0.8, 0.6, 0.8)], [Vector3(0.5, 2.8, -0.55), Vector3(0.8, 0.6, 0.8)]]:
				part.call(row[0], row[1], leaf.lightened(0.08 * rng.randf()), 0.7 + 0.06 * row[0].y - 0.1, 5)


static func _thing(out: Array, plan: Dictionary, t: Array, colors: Array, pave: Color) -> void:
	var at := Vector3(t[1].x, 0.05, t[1].y)
	var side := 60 + roundi(at.x + at.z * 2.0)
	var part := func(p: Vector3, s: Vector3, c: Color, shade := 0.8, lamp := 0.0, stage := 6, turn := 0.0) -> void:
		Blueprint._add(out, stage, at + p, s, c, shade, lamp, false, turn, side)
	match t[0]:
		"fountain":
			part.call(Vector3(0, 0.14, 0), Vector3(2.3, 0.28, 2.3), pave, 0.7, 0.0, 1)
			for i in 4:
				var d := Vector3(cos(i * PI * 0.5), 0, sin(i * PI * 0.5))
				part.call(d * 1.02 + Vector3(0, 0.36, 0), Vector3(0.26, 0.28, 2.3) if i % 2 == 0 else Vector3(2.3, 0.28, 0.26), colors[1], 0.9, 0.0, 1)
			part.call(Vector3(0, 0.33, 0), Vector3(1.8, 0.1, 1.8), Color.from_ok_hsl(0.56, 0.5, 0.5), 0.95, 0.35)
			part.call(Vector3(0, 0.75, 0), Vector3(0.36, 0.9, 0.36), colors[1], 0.85, 0.0, 1)
			part.call(Vector3(0, 1.22, 0), Vector3(1.0, 0.12, 1.0), colors[1], 0.95, 0.0, 1)
			part.call(Vector3(0, 1.3, 0), Vector3(0.8, 0.06, 0.8), Color.from_ok_hsl(0.56, 0.5, 0.6), 1.0, 0.4)
			for i in 4:
				var d := Vector3(cos(i * PI * 0.5 + 0.78), 0, sin(i * PI * 0.5 + 0.78))
				part.call(d * 0.55 + Vector3(0, 0.82, 0), Vector3(0.07, 0.85, 0.07), Color.from_ok_hsl(0.55, 0.45, 0.72), 1.05, 0.5)
			part.call(Vector3(0, 1.6, 0), Vector3(0.12, 0.6, 0.12), Color.from_ok_hsl(0.55, 0.45, 0.75), 1.05, 0.5)
		"statue":
			part.call(Vector3(0, 0.15, 0), Vector3(1.5, 0.3, 1.5), pave, 0.7, 0.0, 1)
			part.call(Vector3(0, 0.7, 0), Vector3(1.0, 0.8, 1.0), colors[0], 0.75, 0.0, 1)
			part.call(Vector3(0, 1.15, 0), Vector3(1.25, 0.14, 1.25), colors[1], 0.95, 0.0, 1)
			if plan.has("figure"):
				for f: Array in plan.figure:
					part.call(Vector3(0, 1.22, 0) + Vector3(f[0], f[1], f[2]) * 1.9, Vector3.ONE * float(plan.dot3) * 1.88, Color(str(f[3])), 0.8, 0.1)
		"bench":
			var turn := -roundf(t[2] / (PI * 0.5)) * PI * 0.5
			var b := Basis(Vector3.UP, turn)
			for row: Array in [[Vector3(0, 0.42, 0), Vector3(0.5, 0.09, 1.5)], [Vector3(-0.24, 0.75, 0), Vector3(0.08, 0.4, 1.5)], [Vector3(0, 0.2, 0.55), Vector3(0.42, 0.38, 0.12)], [Vector3(0, 0.2, -0.55), Vector3(0.42, 0.38, 0.12)]]:
				var s: Vector3 = (b * row[1]).abs()
				part.call(b * row[0], s, colors[2].lerp(Color("9a7450"), 0.5), 0.8)
		"lamp":
			lamp_post(out, at, colors, side)
		"lantern":
			for row: Array in [[0.14, 0.5, 0.28, 0.0], [0.5, 0.2, 0.45, 0.0], [0.8, 0.5, 0.14, 0.0], [0.98, 0.32, 0.24, 1.0], [1.18, 0.64, 0.14, 0.0], [1.3, 0.26, 0.12, 0.0]]:
				part.call(Vector3(0, row[0], 0), Vector3(row[1], row[2], row[1]), Blueprint.GLOW if row[3] > 0.0 else Color("8b8d92"), 0.75, row[3])
		"stone":
			var k: float = 0.7 + 0.5 * fposmod(t[2] * 1.7, 1.0)
			part.call(Vector3(0, 0.3 * k, 0), Vector3(0.75, 0.6 * k, 0.6), Color("7d8088"), 0.66, 0.0, 1)
			part.call(Vector3(0.06, 0.72 * k, 0.02), Vector3(0.5, 0.42 * k, 0.42), Color("8b8e96"), 0.8, 0.0, 1)
		"scarecrow":
			part.call(Vector3(0, 0.75, 0), Vector3(0.1, 1.5, 0.1), Color("8a6a4c"))
			part.call(Vector3(0, 1.1, 0), Vector3(1.3, 0.1, 0.1), Color("8a6a4c"))
			part.call(Vector3(0, 0.98, 0), Vector3(0.6, 0.6, 0.26), colors[3], 0.8)
			part.call(Vector3(0, 1.55, 0), Vector3(0.36, 0.36, 0.34), Color("d8c08a"), 0.9)
			part.call(Vector3(0, 1.76, 0), Vector3(0.66, 0.06, 0.62), Color("6a5648"), 0.7)
			part.call(Vector3(0, 1.88, 0), Vector3(0.34, 0.2, 0.32), Color("6a5648"), 0.75)


static func lamp_post(out: Array, at: Vector3, colors: Array, side: int) -> void:
	for row: Array in [[0.12, 0.34, 0.24, 0.0], [1.25, 0.11, 2.1, 0.0], [2.36, 0.4, 0.08, 0.0], [2.56, 0.28, 0.32, 1.0], [2.78, 0.44, 0.1, 0.0]]:
		Blueprint._add(out, 6, at + Vector3(0, row[0], 0), Vector3(row[1], row[2], row[1]), Blueprint.GLOW if row[3] > 0.0 else colors[2].lerp(Color("4a4d57"), 0.6), 0.7, row[3], false, 0.0, side)


static func told(plan: Dictionary) -> String:
	if plan.style == Monument.STYLE:
		return Monument.told(plan.work)
	return {"parterre": "hedges with corners, and everything twice", "wild": "a pond and trees wherever trees want to be", "zen": "raked stones and one tree that was asked first", "orchard": "trees that stand in line",
		"square": "stone, four trees and a middle", "vegetables": "rows of things you can eat, in theory", "maze": "hedges and only one way that's right"}[plan.style]


static func is_sound(p: Dictionary) -> bool:
	return PLACES.has(p.get("style")) and (p.style != Monument.STYLE or Monument.is_sound(p.get("work"))) and (p.get("grown") is float or p.get("grown") is int) and p.grown >= 0.0 and p.grown <= 1.0 and p.area[2] >= 6.0 and p.area[3] >= 6.0 and p.area[2] <= (34.0 if p.style != Monument.STYLE else 128.0) and p.area[3] <= (34.0 if p.style != Monument.STYLE else 128.0)
