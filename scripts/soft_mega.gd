class_name SoftMega
extends RefCounted
## What makes something enormous soft. mega.gd knows how it stands and how one gets around in it; this only says that none of it has a corner:
## the middle grows out of the ground like a trunk and opens again at the top, floors flow out of it like the edge of a wave, the ways between
## the towers bend, and whatever holds it is round. Nothing of it is a finished form, only numbers that come from him or from the shape of a
## thing he looked at (shape_of.gd).
##
## The skin of an idea: {"of": what it's from or "", "flare": how it stands in the ground, "cap": how it opens at the top,
## "profile": six times how thick, 1 in the middle, "folds": the outline of its floors, [[how often, how deep, where], ...],
## "flutes": the same for the trunk, one of them, "turn": how much that turns on the way up, "under": how far a floor reaches down into
## the trunk, "bend": how much its streets do, "pods": how many of the houses are round, "saw": [what he'd say about the thing]}

const SIDES := 14
const LIP := [[-0.95, -1.12], [-0.12, -0.8], [0.15, -0.1], [0.0, 0.95]] # the edge of a floor, from under it to where one leans on it: [out, up]


static func skin(shape: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out := {"of": "", "flare": snappedf(rng.randf_range(0.25, 0.85), 0.01), "cap": snappedf(rng.randf_range(0.0, 0.5), 0.01), "profile": [], "folds": [], "flutes": [rng.randi_range(2, 6), snappedf(rng.randf_range(0.0, 0.13), 0.01), snappedf(rng.randf() * TAU, 0.01)],
		"turn": snappedf(rng.randf_range(-2.6, 2.6), 0.01), "under": snappedf(rng.randf_range(0.45, 1.0), 0.01), "bend": snappedf(rng.randf_range(-1.0, 1.0), 0.01), "pods": snappedf(rng.randf_range(0.3, 1.0), 0.01), "saw": []}
	var at := 1.0
	for i in 6:
		out.profile.append(snappedf(at, 0.01))
		at = clampf(at + rng.randf_range(-0.17, 0.14), 0.7, 1.25)
	var k := rng.randi_range(2, 4)
	var deep := rng.randf_range(0.05, 0.17)
	for i in rng.randi_range(1, 3): # a slow one, and quicker ones that are smaller
		out.folds.append([k, snappedf(deep, 0.001), snappedf(rng.randf() * TAU, 0.01)])
		k += rng.randi_range(1, 3)
		deep *= rng.randf_range(0.3, 0.6)
	if shape.is_empty():
		return out
	out.of = shape.get("of", "")
	out.saw = shape.get("saw", []).slice(0, 2)
	if shape.has("profile"): # that's for a house, which is as wide as it's high. This is a tower: it only remembers it
		var most: float = shape.profile.slice(0, 5).max()
		for i in 5:
			out.profile[i] = snappedf(clampf(0.72 + 0.52 * shape.profile[i] / maxf(most, 0.01), 0.7, 1.25), 0.01)
		out.profile[5] = out.profile[4]
	if shape.has("folds") and not shape.folds.is_empty():
		out.folds = shape.folds.slice(0, 3).map(func(f: Array) -> Array: return [clampi(int(f[0]), 2, 12), snappedf(clampf(f[1] * 1.5, 0.03, 0.2), 0.001), snappedf(f[2], 0.01)])
		out.flutes = [clampi(int(shape.folds[0][0]), 2, 6), 0.11, snappedf(shape.folds[0][2], 0.01)]
	elif shape.get("by", {}).get("profile", "") == "model": # it's round, so this is, too
		out.folds = [[2, 0.03, 0.0]]
		out.flutes[1] = 0.0
	if shape.has("twist"):
		out.turn = snappedf(clampf(shape.twist * 1.6, -5.0, 5.0), 0.01)
	if shape.has("flat") or shape.has("petals"):
		out.cap = snappedf(rng.randf_range(0.3, 0.6), 0.01)
	_calm(out)
	return out


## All folds together never cut a floor to pieces.
static func _calm(s: Dictionary) -> void:
	var all := wave(s)
	if all > 0.24:
		for f: Array in s.folds:
			f[1] = snappedf(f[1] * 0.24 / all, 0.001)


static func changed(s: Dictionary, rng: RandomNumberGenerator) -> void:
	match rng.randi() % 5:
		0: s.flare = snappedf(clampf(s.flare * rng.randf_range(0.6, 1.5), 0.1, 1.0), 0.01)
		1: s.cap = snappedf(clampf(s.cap + rng.randf_range(-0.25, 0.25), 0.0, 0.6), 0.01)
		2: s.bend = snappedf(rng.randf_range(-1.0, 1.0), 0.01)
		3:
			for f: Array in s.folds:
				f[1] = snappedf(f[1] * rng.randf_range(0.7, 1.35), 0.001)
			_calm(s)
		_: s.turn = snappedf(clampf(s.turn + rng.randf_range(-1.2, 1.2), -5.0, 5.0), 0.01)


static func is_sound(s: Variant) -> bool:
	if not s is Dictionary or not s.get("of") is String or not s.get("saw") is Array or not s.saw.all(func(v: Variant) -> bool: return v is String):
		return false
	var num := func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)
	for row: Array in [["flare", 0.0, 1.2], ["cap", 0.0, 0.8], ["turn", -8.0, 8.0], ["under", 0.0, 1.0], ["bend", -1.0, 1.0], ["pods", 0.0, 1.0]]:
		if not num.call(s.get(row[0])) or s[row[0]] < row[1] or s[row[0]] > row[2]:
			return false
	if not s.get("profile") is Array or s.profile.size() != 6 or not s.profile.all(num) or s.profile.min() < 0.5 or s.profile.max() > 1.5:
		return false
	var fold := func(f: Variant) -> bool: return f is Array and f.size() == 3 and f.all(num) and f[0] >= 1 and f[0] <= 16 and absf(f[1]) <= 0.3
	return s.get("folds") is Array and s.folds.size() <= 4 and s.folds.all(fold) and wave(s) <= 0.3 and fold.call(s.get("flutes"))


static func wave(s: Dictionary) -> float:
	return s.folds.reduce(func(sum: float, f: Array) -> float: return sum + absf(f[1]), 0.0)


## -1 to 1: how far out the edge of a floor is in this direction.
static func outline(s: Dictionary, a: float) -> float:
	var out := 0.0
	for f: Array in s.folds:
		out += f[1] * cos(f[0] * a + f[2])
	return out / maxf(wave(s), 0.0001)


## How thick the middle is, if it would be `thick` without all this. y, high: metres.
static func trunk(s: Dictionary, thick: float, y: float, high: float) -> float:
	var t := clampf(y / high, 0.0, 1.0)
	var x := t * 5.0
	var i := mini(int(x), 4)
	var wide: float = cubic_interpolate(s.profile[i], s.profile[i + 1], s.profile[maxi(i - 1, 0)], s.profile[mini(i + 2, 5)], x - i)
	return maxf(thick * (wide + s.flare * 0.7 * exp(-y / 8.0) + s.cap * smoothstep(0.84, 1.0, t)), 2.6)


## Why it is like that, in his words.
static func says(s: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if s.of != "":
		out.append("I looked at %s until I knew why it looks like that.%s This is what's left when you take %s away." % [Feelings.a(s.of), " " + str(s.saw[0]).capitalize().left(1) + str(s.saw[0]).substr(1) + "." if not s.saw.is_empty() else "", "the %s" % s.of])
	out.append(["There's no corner on it anywhere. Wind goes around, and so do eyes.", "It isn't put together. It comes out of the ground once and is all one piece, up to the last edge.", "Every floor flows out of the middle. You can't say where the column stops and the ceiling begins. I can't, either."][absi(roundi(s.turn * 100.0)) % 3])
	if s.flare > 0.55:
		out.append("It's thick at the foot like an old tree. That's not for looks: down there it carries all of it.")
	return out


# --- Blocks --------------------------------------------------------------------------------

## A plate between two spots on a skin. along: from one to the next around it, up: how the skin goes there.
static func _plate(out: Array, stage: int, at: Vector3, along: Vector3, up: Vector3, size: Vector3, color: Color, shade: float, lamp := 0.0, cover := 0.0) -> void:
	var z := along.normalized()
	var x := up.cross(z).normalized()
	Mega._put(out, stage, at, size, color, shade, lamp, cover, Basis(x, z.cross(x), z))


## A skin that goes around something. spot: (angle, 0 to 1 from the bottom to the top) -> Vector3. color: (row, side, middle) -> [Color, shade, cover], or [] for a hole.
static func _around(out: Array, stage: int, spot: Callable, rows: int, sides: int, thick: float, color: Callable) -> void:
	var last := []
	for j in rows + 1:
		var line := []
		for i in sides:
			line.append(spot.call(TAU * i / sides, j / float(rows)))
		if j > 0:
			for i in sides:
				var k := (i + 1) % sides
				var low: Vector3 = (last[i] + last[k]) * 0.5
				var top: Vector3 = (line[i] + line[k]) * 0.5
				var mid := (low + top) * 0.5
				var look: Array = color.call(j - 1, i, mid)
				if look.is_empty():
					continue
				var wide := maxf(last[i].distance_to(last[k]), line[i].distance_to(line[k]))
				_plate(out, stage, mid, last[k] - last[i] + line[k] - line[i], top - low, Vector3(thick, low.distance_to(top) + thick * 0.4, wide + thick * 0.35), look[0], look[1], 0.0, look[2])
		last = line


static func core(out: Array, f: Mega.Form, h: Dictionary, tone: Callable, light: Callable, c: Array) -> void:
	var s: Dictionary = f.idea.skin
	var rows := ceili(h.high / Mega.STOREY)
	var spot := func(a: float, t: float) -> Vector3:
		var y: float = t * h.high
		var deep: float = s.flutes[1]
		return f._on(h, a, f.thick(h, y) * (1.0 - deep + deep * cos(s.flutes[0] * (a - s.turn * t) + s.flutes[2])) - 0.12, y)
	_around(out, 1, spot, rows, SIDES, 0.34, func(j: int, i: int, mid: Vector3) -> Array:
		var a := TAU * (i + 0.5) / SIDES
		var lit := sin(2.0 * (a - s.turn * 1.4 * j / rows) + j * 0.32) > -0.15 and j > 0 # windows go around it in two long bands
		return [tone.call(mid.y), light.call(mid.y) - (0.12 if lit else 0.0) + 0.05 * cos(a - h.start), Mega.PANES if lit else 0.0])
	var r: float = f.thick(h, h.high)
	for i in 3: # and it closes round
		for q in 4: # four long ones across each other are round
			var wide: float = r * [1.0, 0.8, 0.5][i]
			Mega._put(out, 5, Vector3(h.at.x, h.high + 0.1 + 0.28 * i, h.at.y), Vector3(wide * 1.85, 0.34 + 0.004 * q, wide * 0.77), tone.call(h.high), 0.95, 0.0, 0.0, Basis(Vector3.UP, h.start + q * PI * 0.25))
	if h.hold != "cage":
		return
	var top: float = f.top_deck(h).y if not f.top_deck(h).is_empty() else 0.0
	var n := ceili(top / (Mega.STOREY * 2.0))
	for i in n:
		var y0 := top * i / n
		var y1 := top * (i + 1) / n
		for k in h.count:
			var t: float = h.columns + TAU * k / h.count
			var p := f._on(h, t, f.inner(h, y0) + 0.55, y0)
			var q := f._on(h, t, f.inner(h, y1) + 0.55, y1)
			round_one(out, 1, (p + q) * 0.5, q - p, Vector2.ONE * lerpf(0.72, 0.42, y0 / maxf(top, 1.0)), p.distance_to(q) + 0.1, tone.call(y0), light.call(y0) + 0.05, Vector3(cos(t), 0, sin(t)))
			if i == 0:
				round_one(out, 0, p + Vector3(0, 0.2, 0), Vector3.UP, Vector2.ONE * 1.1, 0.4, tone.call(0.0), 0.5, Vector3(cos(t), 0, sin(t)))


## Something long without edges: two of them, one turned.
static func round_one(out: Array, stage: int, at: Vector3, way: Vector3, thick: Vector2, long: float, color: Color, shade: float, up := Vector3.UP, cover := 0.0) -> void:
	var b := Mega._along(way, up)
	Mega._put(out, stage, at, Vector3(thick.x, thick.y, long), color, shade, 0.0, cover, b)
	var m := (thick.x + thick.y) * 0.46
	Mega._put(out, stage, at, Vector3(m, m, long - 0.01) if absf(thick.x - thick.y) < 0.3 * thick.x else Vector3(thick.x * 0.72, thick.y * 1.22, long - 0.01), color, shade + 0.04, 0.0, cover, b * Basis(Vector3.BACK, PI * 0.25) if absf(thick.x - thick.y) < 0.3 * thick.x else b)


## A floor: it flows out of the middle, and its edge rolls up to something one can lean on.
static func deck(out: Array, f: Mega.Form, d: Dictionary, tone: Callable, light: Callable, c: Array) -> void:
	var h := f.hubs[d.hub]
	var s: Dictionary = f.idea.skin
	var n := clampi(roundi(TAU * d.out / 1.9), 20, 84)
	var stone: Color = tone.call(d.y)
	var bright: float = light.call(d.y)
	var ri: float = d["in"]
	var edge := []
	for i in n:
		edge.append(f._on(h, TAU * i / n, f.reach(d, TAU * i / n), 0.0))
	for i in n:
		var a := TAU * (i + 0.5) / n
		var p: Vector3 = edge[i]
		var q: Vector3 = edge[(i + 1) % n]
		var mid := (p + q) * 0.5
		var r := Vector2(mid.x, mid.z).distance_to(h.at)
		var face := Basis(Vector3.UP, -a + PI * 0.5)
		var side := func(at: float) -> float: return 2.0 * at * tan(PI / n) + 0.06
		var cut := ri + (r - ri) * 0.55
		var grass: bool = d.green and r - ri > 5.0 and not d.hall
		var ground := stone.lerp(c[3], 0.25)
		Mega._put(out, 2, f._on(h, a, (ri + cut) * 0.5, d.y - 0.2), Vector3(side.call(cut), 0.4, cut - ri + 0.04), ground, bright - 0.02, 0.0, 0.0, face)
		Mega._put(out, 2, f._on(h, a, (cut + r) * 0.5 - 0.1, d.y - 0.2), Vector3(side.call(r), 0.4, r - cut - 0.1), Color.from_ok_hsl(0.33, 0.4, 0.4) if grass else ground, 0.72 if grass else bright + 0.02, 0.0, 0.0, face)
		# the edge
		var way := (q - p).normalized()
		var away := way.cross(Vector3.UP)
		if away.dot(Vector3(cos(a), 0, sin(a))) < 0.0:
			away = -away
		var long := p.distance_to(q) + 0.16
		for k in LIP.size() - 1:
			var from: Vector3 = away * LIP[k][0] + Vector3(0, LIP[k][1], 0)
			var to: Vector3 = away * LIP[k + 1][0] + Vector3(0, LIP[k + 1][1], 0)
			_plate(out, 3 if k == 2 else 2, mid + Vector3(0, d.y, 0) + (from + to) * 0.5, way, to - from, Vector3(0.24, from.distance_to(to) + 0.1, long), stone, bright + [-0.08, 0.06, 0.12][k])
		_plate(out, 6, mid + Vector3(0, d.y, 0) + away * -0.02 + Vector3(0, 0.98, 0), way, Vector3.UP, Vector3(0.36, 0.14, long), stone.lerp(Color.WHITE, 0.25), bright + 0.16)
		_plate(out, 6, mid + Vector3(0, d.y, 0) + away * -0.4 + Vector3(0, -1.08, 0), way, Vector3.UP, Vector3(0.12, 0.1, long), Blueprint.GLOW, 1.0, 0.85)
	# Under it: the middle opens like a hand and becomes the floor.
	var below := 0.0
	for e in f.decks:
		if e.hub == d.hub and e.y < d.y - 0.5:
			below = maxf(below, e.y)
	var deep: float = clampf((d.y - below - 4.4) * s.under, 0.7, 8.5)
	var spot := func(a: float, t: float) -> Vector3:
		var r := f.reach(d, a) - 0.95
		return f._on(h, a, lerpf(ri + 0.3, maxf(r, ri + 1.0), t), d.y - 1.12 - deep * pow(1.0 - t, 2.3))
	_around(out, 2, spot, 4, maxi(n / 2, 14), 0.2, func(j: int, _i: int, _mid: Vector3) -> Array: return [stone.lerp(c[3], 0.12), bright - 0.22 + 0.045 * j, 0.0])
	if not d.hall:
		return
	for e in f.decks: # a closed one: its wall bends with the floor
		if e.hub != d.hub or e.i != d.i + 1:
			continue
		var tall: float = e.y - d.y - 1.1
		var floors := maxi(roundi(tall / Mega.STOREY), 1)
		var wall := func(a: float, t: float) -> Vector3:
			return f._on(h, a, lerpf(f.reach(d, a), f.reach(e, a), t) - 1.0, d.y + tall * t)
		var m := maxi(n * 2 / 3, 16)
		_around(out, 4, wall, floors, m, 0.32, func(j: int, i: int, _mid: Vector3) -> Array:
			return [] if j == 0 and i % 6 == 2 else [c[1].lerp(stone, 0.4), bright - 0.06, Mega.PANES if i % 6 != 5 else 0.0])


## A house without corners. The door is at its front (z).
static func pod(put: Callable, z: Vector3, n: int, c: Array) -> void:
	var walls: Color = [c[1], c[3], c[0].lerp(Color.WHITE, 0.3), c[2].lerp(c[3], 0.5)][n % 4]
	var roof: Color = c[2] if n % 3 != 0 else c[0]
	var out := []
	var tall := z.y + 0.9
	var rows := [0.0, minf(2.15 / tall, 0.62), 0.78, 0.93, 1.0]
	var spot := func(a: float, t: float) -> Vector3:
		var up: float = rows[roundi(t * 4.0)]
		var wide := sqrt(maxf(1.0 - pow(maxf(up - 0.3, 0.0) / 0.72, 2.0), 0.0)) * (0.94 + 0.06 * minf(up / 0.3, 1.0))
		return Vector3(cos(a) * z.x * 0.5 * wide, up * tall, sin(a) * z.z * 0.5 * wide)
	_around(out, 6, spot, 4, 8, 0.16, func(j: int, i: int, _mid: Vector3) -> Array:
		if j == 0 and i == 1:
			return []
		return [walls if j < 2 else roof, 0.8 + 0.03 * ((i + j) % 4), 0.0])
	for k: Array in out:
		put.call(k[Blueprint.AT], k[Blueprint.SIZE], k[Blueprint.COLOR], k[Blueprint.SHADE], 0.0, k[Mega.BASIS])
	for a: float in [PI * 0.125, PI * 0.875, PI * 1.375]:
		var at := Vector3(cos(a) * z.x * 0.5, 1.45, sin(a) * z.z * 0.5)
		put.call(at, Vector3(0.7, 0.7, 0.2), Blueprint.GLOW, 0.95, 0.8 if (n + int(a * 3.0)) % 3 != 0 else 0.25, Basis(Vector3.UP, PI * 0.5 - a))


## What it ends in, when it opens: one thin wall that goes out and has a wavy edge. size: how wide it begins, how high, how far it opens.
static func bloom(put: Callable, size: Vector3, n: int, c: Array) -> void:
	var out := []
	var petals := 3 + n % 5
	var spot := func(a: float, t: float) -> Vector3:
		var r: float = size.x + (size.z - size.x) * pow(t, 2.1) * (1.0 + 0.13 * cos(petals * a))
		return Vector3(cos(a) * r, size.y * t * (1.0 + 0.2 * t * cos(petals * a)), sin(a) * r)
	_around(out, 6, spot, 6, clampi(petals * 5, 20, 30), 0.26, func(j: int, _i: int, _mid: Vector3) -> Array: return [c[1].lerp(c[2], j / 6.0), 0.78 + 0.035 * j, 0.0])
	for k: Array in out:
		put.call(k[Blueprint.AT], k[Blueprint.SIZE], k[Blueprint.COLOR], k[Blueprint.SHADE], 0.0, k[Mega.BASIS])
	put.call(Vector3(0, size.y * 0.3, 0), Vector3.ONE * size.x * 0.9, Blueprint.GLOW, 1.0, 1.0, Basis(Vector3.UP, 0.4))
	put.call(Vector3(0, size.y * 0.3, 0), Vector3.ONE * size.x * 0.9, Blueprint.GLOW, 1.0, 1.0, Basis(Vector3(1, 0, 1).normalized(), 0.9))


## all: where put puts them. A house that hangs from a street and gets narrow toward its end, with a light in the tip. size: how wide, how far down, how deep.
static func drop(all: Array, put: Callable, size: Vector3, c: Array) -> void:
	var out := []
	var rows := maxi(roundi(size.y / 2.6), 4)
	var spot := func(a: float, t: float) -> Vector3: # from the tip up
		var wide := 0.12 + 0.88 * sin(minf(t * 1.15, 1.0) * PI * 0.5)
		return Vector3(cos(a) * size.x * 0.5 * wide, -0.5 - size.y * (1.0 - t), sin(a) * size.z * 0.5 * wide)
	_around(out, 6, spot, rows, 10, 0.24, func(j: int, i: int, _mid: Vector3) -> Array: return [c[0].lerp(c[1], j / float(rows)), 0.7 + 0.03 * (i % 3), Mega.PANES if j > 0 and (i + j) % 5 != 0 else 0.0])
	for k: Array in out:
		put.call(k[Blueprint.AT], k[Blueprint.SIZE], k[Blueprint.COLOR], k[Blueprint.SHADE], 0.0, k[Mega.BASIS])
		all[-1][Blueprint.COVER] = k[Blueprint.COVER]
	put.call(Vector3(0, -0.8 - size.y, 0), Vector3.ONE * size.x * 0.2, Blueprint.GLOW, 1.0, 0.9)
