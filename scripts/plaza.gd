class_name Plaza
extends RefCounted
## What stands around the edge of the middle, if nobody asked for anything else: benches that follow its curve and look to the middle, and
## planters with flowers at both sides of every road, square to it and never in it. The same on all four sides, so it's one place and not
## a heap of things. All of it wears the colors of this world, and the light runs along under the seats.
##
## Things from out there only stand here if somebody asked for them, see rim.gd. Then they take the place of the benches.
##
## In a plan they are posts, [x, y, kind]: 6 is a planter, 7.2 a bench that covers 0.2 of the circle's angle, 8 a planter with a round bush, 8.5 a lamp.

const WAYS := ["long", "pair", "beds", "steps"]
const PLANTER := 6.0
const BENCH := 7.0
const BUSH := 8.0
const LAMP := 8.5
const WIDE := 1.05              # metres, a planter
const HIGH := 0.52
const DEEP := {"long": 0.62, "pair": 0.62, "beds": 1.12, "steps": 1.06} # from the front of a bench to what is behind it


static func is_one(kind: float) -> bool:
	return kind >= PLANTER and kind < 9.0


## Lamps stand between two benches, so there have to be two.
static func way_of(look: Dictionary) -> String:
	return "pair" if look.get("lamps", 0.0) > 0.0 else look.get("rim", "long")


## All four sides: [[x, y, kind], ...] from the computer.
static func places(look: Dictionary) -> Array:
	var out := []
	var half := WayLook.road_of(look) * 0.5
	var far := WayLook.middle_of(look)
	for i in 4:
		var ends := []                                 # the angles where the planters end
		for s: float in [-1.0, 1.0]:
			var d := Blueprint.out_of(i if s < 0.0 else (i + 1) % 4)
			var e := Blueprint.out_of((i + 1) % 4 if s < 0.0 else i)
			var p := _beside(look, d, e, half, far)
			if p.is_finite():
				out.append([p.x, p.y, PLANTER])
				ends.append([p, d])
		if ends.size() < 2:
			continue
		var a: float = (ends[0][0] as Vector2).angle()
		var b: float = a + angle_difference(a, (ends[1][0] as Vector2).angle())
		if b < a:
			var t := a
			a = b
			b = t
		out.append_array(_between(look, a, b, far))
	return out


## The spot for a planter beside a road, as far out as all of it still stands on the middle.
static func _beside(look: Dictionary, d: Vector2, e: Vector2, half: float, far: float) -> Vector2:
	var r := far
	while r > far * 0.55:
		var p := d * r + e * (half + 0.14 + WIDE * 0.5)
		var fits := true
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				var q := p + d * x * (WIDE * 0.5 + 0.1) + e * y * (WIDE * 0.5 + 0.05)
				fits = fits and q.length() < far * WayLook.outline(look, q.angle()) - 0.05
		if fits:
			return Vector2(snappedf(p.x, 0.01), snappedf(p.y, 0.01))
		r -= 0.05
	return Vector2.INF


## How far out something this deep can stand between two angles without reaching over the edge: the middle of it.
static func _reach(look: Dictionary, a: float, b: float, far: float, deep: float) -> float:
	var r := far
	for k in 9:
		r = minf(r, far * WayLook.outline(look, lerpf(a, b, k / 8.0)))
	return r - 0.16 - deep * 0.5


static func _between(look: Dictionary, a: float, b: float, far: float) -> Array:
	var out := []
	var things := row_of(look)
	var way := way_of(look)
	var deep: float = DEEP[way]
	var r := _reach(look, a, b, far, deep)
	var room := (WIDE * 0.72 + 0.35) / r               # a planter stands across, and one wants to walk past it
	a += room
	b -= room
	if b - a < 1.2 / r:
		return out
	var mid := (a + b) * 0.5
	if things.is_empty():
		var parts := [[a, b]] if way != "pair" else [[a, mid - (WIDE * 0.5 + 0.3) / r], [mid + (WIDE * 0.5 + 0.3) / r, b]]
		if way == "pair":
			var q := Vector2.from_angle(mid) * (_reach(look, mid, mid, far, WIDE * 1.25))
			out.append([snappedf(q.x, 0.01), snappedf(q.y, 0.01), LAMP if look.get("lamps", 0.0) > 0.0 else BUSH])
		for part: Array in parts:
			var span := clampf(part[1] - part[0], 0.0, 0.95)
			if span * r > 1.0:
				var p := Vector2.from_angle((part[0] + part[1]) * 0.5) * r
				out.append([snappedf(p.x, 0.001), snappedf(p.y, 0.001), BENCH + snappedf(span, 0.001)])
		return out
	# What you asked for, in a row with even gaps, the left half the same as the right one.
	var free := (b - a) * r
	var row := []
	var long := 0.0
	for n in 7:
		var k := things[(n / 2) % things.size()] as Array
		if long + k[1] * 2.0 + 0.45 > free and n > 0:
			break
		if n % 2 == 0:
			row.insert(row.size() / 2, k)
		else:
			row.insert((row.size() + 1) / 2, k)
		long += k[1] * 2.0 + 0.45
	row = _mirrored(row)
	long = row.reduce(func(sum: float, k: Array) -> float: return sum + k[1] * 2.0, 0.0)
	var gap := (free - long) / (row.size() + 1)
	var at := -free * 0.5 + gap
	for j in row.size():
		var k: Array = row[j]
		var angle: float = mid + (at + k[1]) / r
		at += k[1] * 2.0 + gap
		var p := Vector2.from_angle(angle) * _reach(look, angle, angle, far, k[1] * 2.0)
		out.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01), k[0] + (0.1 * mini(j, row.size() - 1 - j) if k[2] else 0.0)])
	return out


## The same from the left and from the right.
static func _mirrored(row: Array) -> Array:
	var out := row.duplicate()
	for j in row.size() / 2:
		out[row.size() - 1 - j] = out[j]
	return out


## What you asked for: [[kind, half of how wide, whether it can have another color], ...]
static func row_of(look: Dictionary) -> Array:
	var out := []
	for i in look.figures.size():
		if look.figures[i].has("tall"):
			out.append([20.0 + i, Rim.half_of(look.figures[i]), look.figures[i].get("paint", false)])
	return out


# --- Out of blocks ----------------------------------------------------------------------------------------

static func wood(look: Dictionary) -> Color:
	var c := Color(str(look.accent)).lerp(Color(str(look.stuff)), 0.35)
	if look.moves in ["still", "breathe", "flicker"]: # a quiet place has wood, a loud one doesn't
		c = Color("a4703f").lerp(c, 0.25)
	var on := Color(str(look.ground[0])).get_luminance()
	if absf(c.get_luminance() - on) < 0.12: # one has to see it on its ground
		c = c.lightened(0.28) if on < 0.45 else c.darkened(0.3)
	return c


static func _stone(look: Dictionary) -> Color:
	var c := Color(str(look.stuff)).lerp(Color(str(look.ground[1])), 0.25)
	var on := Color(str(look.ground[0])).get_luminance()
	return c if absf(c.get_luminance() - on) > 0.08 else (c.lightened(0.16) if on < 0.45 else c.darkened(0.22))


## p from the middle of the plan, off: from the computer to there.
static func blocks(out: Array, look: Dictionary, p: Vector2, kind: float, off: Vector2, side: int) -> void:
	if kind < BENCH:
		_planter(out, look, p, side, false)
	elif kind < BUSH:
		_bench(out, look, p + off, kind - BENCH, off, side)
	elif kind < LAMP:
		_planter(out, look, p, side, true, (p + off).angle())
	else:
		_lamp(out, look, p, (p + off).angle(), side)


static func _bench(out: Array, look: Dictionary, p: Vector2, span: float, off: Vector2, side: int) -> void:
	var way := way_of(look)
	var a := p.angle()
	var deep: float = DEEP[way]
	var front := p.length() - deep * 0.5
	var board := wood(look)
	var stone := _stone(look)
	var lit: bool = look.edge > 0.3
	# at: metres from its front, up, how deep, how high; pieces: how long one of them is along the curve
	var ring := func(at: float, up: float, size: Vector2, long: float, color: Color, shine: bool, full := 1.0, tip := 0.0) -> void:
		var r: float = front + at
		var n := maxi(roundi(span * r / long), 1)
		for k in n:
			var b: float = a + ((k + 0.5) / n - 0.5) * span
			var q := Vector2.from_angle(b) * r - off
			var piece := Vector3(size.x, size.y, span * r / n * full)
			var turned := Basis(Vector3.UP, -b) * Basis(Vector3.BACK, tip)
			if shine:
				WayLook._shine(out, look, Vector3(q.x, up, q.y), piece + Vector3(0, 0, 0.02), turned, side, b * 1.6, int(k * look.light.size() / float(n)))
			else:
				WayLook._put(out, 6, Vector3(q.x, up, q.y), piece, color.darkened(0.07 * (k % 2)) if full < 0.95 else color, 0.86, 0.0, turned, side, WayLook.WHOLE if full >= 1.0 else 0.0)
	var seat := func(at: float, high: float) -> void:
		ring.call(at + 0.29, (high - 0.09) * 0.5, Vector2(0.34, high - 0.09), 0.5, stone, false, 1.01)
		ring.call(at + 0.29, high - 0.07, Vector2(0.5, 0.05), 0.5, stone.darkened(0.25), false, 1.01)
		ring.call(at + 0.27, high - 0.02, Vector2(0.54, 0.055), 0.135, board, false, 0.88)
		if lit:
			ring.call(at + 0.05, high - 0.085, Vector2(0.03, 0.035), 0.5, board, true)
	seat.call(0.0, 0.46)
	match way:
		"steps":
			seat.call(0.5, 0.9)
		"beds":
			ring.call(0.82, 0.3, Vector2(0.5, 0.6), 0.5, stone, false, 1.01)
			ring.call(0.6, 0.62, Vector2(0.08, 0.05), 0.5, stone.lightened(0.12), false, 1.01)
			ring.call(1.05, 0.62, Vector2(0.08, 0.05), 0.5, stone.lightened(0.12), false, 1.01)
			ring.call(0.825, 0.605, Vector2(0.38, 0.03), 0.5, _soil(look), false, 1.01)
			var r := front + 0.825
			var n := roundi(span * r / 0.23)
			var luck := RandomNumberGenerator.new()
			luck.seed = side * 77 + 5
			for k in n:
				var q := Vector2.from_angle(a + ((k + 0.5) / n - 0.5) * span) * (r + luck.randf_range(-0.12, 0.12)) - off
				_flower(out, look, Vector3(q.x, 0.61, q.y), luck, side, k)
		_:
			for up: float in [0.66, 0.83]:
				ring.call(0.57, up, Vector2(0.05, 0.12), 0.5, board, false, 1.01, -0.12)
			var n := maxi(roundi(span * (front + 0.5) / 1.1), 1)
			for k in n + 1:
				var b := a + (float(k) / n - 0.5) * (span - 0.02)
				var q := Vector2.from_angle(b) * (front + 0.6) - off
				WayLook._put(out, 6, Vector3(q.x, 0.45, q.y), Vector3(0.07, 0.9, 0.08), stone.darkened(0.1), 0.86, 0.0, Basis(Vector3.UP, -b), side)
	for s: float in [-1.0, 1.0]: # both ends are closed
		var b := a + s * (span * 0.5 - 0.03 / front)
		var high: float = 0.62 if way in ["long", "pair"] else 0.5
		var q := Vector2.from_angle(b) * (front + 0.29) - off
		WayLook._put(out, 6, Vector3(q.x, high * 0.5, q.y), Vector3(0.6, high, 0.09), stone, 0.86, 0.0, Basis(Vector3.UP, -b), side)


## A thin one, with its light looking down on the benches at both sides.
static func _lamp(out: Array, look: Dictionary, p: Vector2, a: float, side: int) -> void:
	var stone := _stone(look)
	var turned := Basis(Vector3.UP, -a)
	for row: Array in [[0.05, 0.1, 0.46], [0.14, 0.09, 0.32], [1.35, 2.5, 0.1], [2.62, 0.08, 0.2]]:
		WayLook._put(out, 6, Vector3(p.x, row[0], p.y), Vector3(row[2], row[1], row[2]), stone.darkened(0.12), 0.86, 0.0, turned, side)
	WayLook._put(out, 6, Vector3(p.x, 2.72, p.y), Vector3(0.14, 0.08, 2.0), stone.darkened(0.12), 0.86, 0.0, turned, side)
	WayLook._shine(out, look, Vector3(p.x, 2.66, p.y), Vector3(0.09, 0.05, 1.9), turned, side, 0.0)
	for s: float in [-1.0, 1.0]:
		var q := turned * Vector3(0, 0, s * 0.86)
		WayLook._shine(out, look, Vector3(p.x + q.x, 2.5, p.y + q.z), Vector3(0.2, 0.22, 0.2), turned, side, 0.3 * s, 1)


static func _soil(look: Dictionary) -> Color:
	return Color("4a3a33").lerp(Color(str(look.stuff)).darkened(0.5), 0.3)


static func _planter(out: Array, look: Dictionary, p: Vector2, side: int, bush: bool, turn := 0.0) -> void:
	var stone := _stone(look)
	var turned := Basis(Vector3.UP, -turn)
	var put := func(at: Vector3, size: Vector3, color: Color) -> void: WayLook._put(out, 6, Vector3(p.x, 0, p.y) + turned * at, size, color, 0.86, 0.0, turned, side)
	put.call(Vector3(0, 0.03, 0), Vector3(WIDE - 0.16, 0.06, WIDE - 0.16), stone.darkened(0.4))
	put.call(Vector3(0, 0.06 + (HIGH - 0.1) * 0.5, 0), Vector3(WIDE - 0.06, HIGH - 0.1, WIDE - 0.06), stone)
	for k in 4:
		var d := Vector2.from_angle(k * PI * 0.5) * (WIDE * 0.5 - 0.06)
		var size := Vector3(0.12, 0.07, WIDE) if k % 2 == 0 else Vector3(WIDE - 0.24, 0.07, 0.12)
		put.call(Vector3(d.x, HIGH, d.y), size, stone.lightened(0.14))
		if look.edge > 0.3:
			var l := Vector2.from_angle(k * PI * 0.5) * (WIDE * 0.5 - 0.03)
			WayLook._shine(out, look, Vector3(p.x, 0, p.y) + turned * Vector3(l.x, 0.09, l.y), Vector3(0.03, 0.04, WIDE - 0.03) if k % 2 == 0 else Vector3(WIDE - 0.03, 0.04, 0.03), turned, side, k * 0.25, k)
	put.call(Vector3(0, HIGH - 0.02, 0), Vector3(WIDE - 0.22, 0.05, WIDE - 0.22), _soil(look))
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Vector2i((p.abs() * 4.0).round())) # all of them alike, as a gardener would have it
	if bush:
		var green := _green(look)
		put.call(Vector3(0, HIGH + 0.16, 0), Vector3(0.1, 0.36, 0.1), _soil(look).lightened(0.12))
		for k in 7: # a ball, out of boxes that are turned
			var t := k / 6.0 * 2.0 - 1.0
			var r := sqrt(maxf(1.0 - t * t * 0.92, 0.05)) * 0.5
			for z in 2:
				WayLook._put(out, 6, Vector3(p.x, HIGH + 0.72 + t * 0.44, p.y), Vector3(r * 1.62, 0.15, r * 1.62), green.lightened(0.05 + 0.05 * k * float(z)).darkened(0.12 * (1 - z)), 0.88, 0.0, Basis(Vector3.UP, z * PI * 0.25 + k * 0.2), side)
		for k in 9:
			var dir := Vector3.UP.rotated(Vector3.BACK, luck.randf_range(0.5, 1.9)).rotated(Vector3.UP, k * TAU / 9.0 * 2.0)
			_head(out, look, Vector3(p.x, HIGH + 0.72, p.y) + dir * 0.47, WayLook._up_along(dir), k, side, 0.8)
		return
	var n := 4
	for x in n:
		for y in n:
			var at := Vector2(x - 1.5, y - 1.5) * 0.205 + Vector2(luck.randf_range(-0.04, 0.04), luck.randf_range(-0.04, 0.04))
			_flower(out, look, Vector3(p.x + at.x, HIGH, p.y + at.y), luck, side, x + y * 3)


## What the flowers of this world look like: the colors go with everything else.
static func petals(look: Dictionary, number: int) -> Color:
	var all := [Color(str(look.accent))]
	for c: String in look.light.slice(0, 3):
		all.append(Color(c))
	all.append(Color(str(look.accent)).lightened(0.4))
	return all[number % all.size()]


## Leaves are green, more or less.
static func _green(look: Dictionary) -> Color:
	return Color(str(look.plant)).lerp(Color("4f9a48"), 0.6)


static func _flower(out: Array, look: Dictionary, at: Vector3, luck: RandomNumberGenerator, side: int, number: int) -> void:
	var green := _green(look)
	var high := luck.randf_range(0.2, 0.46)
	var turn := luck.randf() * TAU
	var lean := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, luck.randf_range(0.0, 0.22))
	WayLook._put(out, 6, at + lean * Vector3(0, high * 0.5, 0), Vector3(0.025, high, 0.025), green.darkened(0.12), 0.88, 0.0, lean, side)
	for k in 2:
		var leaf := Basis(Vector3.UP, turn + k * 2.6 + 0.5) * Basis(Vector3.BACK, 0.75)
		WayLook._put(out, 6, at + leaf * Vector3(0, 0.1, 0), Vector3(0.025, 0.24, 0.075), green.lightened(0.08 * k), 0.88, 0.0, leaf, side)
	if number % 5 == 4: # a bud
		WayLook._put(out, 6, at + lean * Vector3(0, high + 0.03, 0), Vector3(0.06, 0.09, 0.06), petals(look, number), 0.92, 0.05, lean, side)
	else:
		_head(out, look, at + lean * Vector3(0, high + 0.02, 0), lean, number, side, 1.0)


static func _head(out: Array, look: Dictionary, at: Vector3, turned: Basis, number: int, side: int, by: float) -> void:
	var c := petals(look, number)
	for k in 2:
		WayLook._put(out, 6, at, Vector3(0.21, 0.035, 0.075) * by if k == 0 else Vector3(0.075, 0.035, 0.21) * by, c.lightened(0.06 * k), 0.95, 0.12, turned, side)
	WayLook._put(out, 6, at, Vector3(0.12, 0.028, 0.12) * by, c.darkened(0.08), 0.95, 0.1, turned * Basis(Vector3.UP, PI * 0.25), side)
	WayLook._put(out, 6, at + turned * Vector3(0, 0.022, 0) * by, Vector3(0.06, 0.03, 0.06) * by, Color("f6d86a") if c.h > 0.2 or c.h < 0.08 or c.s < 0.3 else Color("6a4630"), 0.95, 0.1, turned, side)


## Where nobody can walk through it. p from the computer.
static func solids(look: Dictionary, p: Vector2, kind: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if kind < BENCH or kind >= BUSH:
		out.append(Rect2(p, Vector2.ZERO).grow(WIDE * 0.5 if kind < LAMP else 0.2))
		return out
	var deep: float = DEEP[way_of(look)]
	var span := kind - BENCH
	var n := maxi(ceili(span * p.length() / 0.7), 1)
	for k in n:
		out.append(Rect2(Vector2.from_angle(p.angle() + ((k + 0.5) / n - 0.5) * span) * p.length(), Vector2.ZERO).grow(deep * 0.5 + 0.02))
	return out


## How high one has to climb to stand on it.
static func high_of(kind: float) -> float:
	return HIGH if kind < BENCH else 0.46 if kind < BUSH else 1.7 if kind < LAMP else 2.8


static func told(look: Dictionary) -> String:
	if not row_of(look).is_empty():
		return ", ".join(PackedStringArray(look.figures.map(func(f: Dictionary) -> String: return f.of.to_lower()))) + " around the edge"
	return {"long": "a round bench on every side", "pair": "two benches on every side and a %s between them" % ("lamp" if look.get("lamps", 0.0) > 0.0 else "round bush"), "beds": "benches with a bed of flowers behind them", "steps": "seats in two rows, like in a theater"}[way_of(look)] + ", and flowers beside every road"
