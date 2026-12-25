class_name Blueprint
extends RefCounted
## Turns a plan (a few words and numbers, saved with the world) into the blocks of a building, always the same ones.
## A plan: {"kind": "house" | "arcade" | "garden" (see garden.gd) | "raised" (see raised.gd) | "measured" (see measured.gd) | "street" (see streets.gd), "area": [x, y, w, h], "seed", "manner": see manner.gd, "openings": [[x, y], ...] (the first is the door),
##   "gaps": [[side, from, to], ...] where something stands in the way of a wall, "sort": how closed it is, "loft": {} or {"side", "stair", "way"},
##   "rise": whole floors higher than usual, "top": "" | "turrets" | "clock", "quirks": [...], "thing": name of what it is for, "ridge": which way the roof runs}
## An arcade has "arches" and "wide" instead: arches over a carpet, or with "line" trees or lamps beside it.
##
## Everything is measured from the middle of the area. Side 0 looks to +x, 1 to +z, 2 to -x, 3 to -z.

enum { STAGE, AT, SIZE, COLOR, SHADE, LAMP, COVER, TURN, SIDE }

# STAGE is 0 to 6: plinth, frame, walls, openings, stairs, roof, finish
const SORTS := ["house", "house", "house", "studio", "pavilion", "court"]
const THICK := 0.26
const EDGE := 0.21             # from the edge of the area to the middle of a wall
const DOOR := 3.0              # metres
const LOFT := 2.88             # metres up
const DEEP := 3.2              # how far a loft reaches into the room
const STEPS := 12
const RUN := 0.38              # one step
const STAIR := 1.3             # how wide
const GLOW := Color("ffd9a0")
const FIGURE := 130            # blocks at most, for a picture or a figure


static func area_of(plan: Dictionary) -> Rect2:
	return Rect2(plan.area[0], plan.area[1], plan.area[2], plan.area[3])


static func out_of(side: int) -> Vector2:
	return [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][side]


static func along(side: int) -> Vector2:
	return [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT][side]


## A spot at a wall: t along it, off metres further out than the middle of the wall, y up.
static func _at(half: Vector2, side: int, t: float, y: float, off := 0.0) -> Vector3:
	var p := out_of(side) * (half.dot(out_of(side).abs()) - EDGE + off) + along(side) * t
	return Vector3(p.x, y, p.y)


static func _long(half: Vector2, side: int) -> float:
	return half.dot(along(side).abs()) - EDGE


static func side_of(area: Rect2, p: Vector2) -> int:
	var d := p - area.get_center()
	var half := area.size * 0.5
	var best := 0
	for i in 4:
		if d.dot(out_of(i)) - half.dot(out_of(i).abs()) > d.dot(out_of(best)) - half.dot(out_of(best).abs()):
			best = i
	return best


static func height_of(plan: Dictionary) -> float:
	if plan.kind == "mega":
		return Mega.form_of(plan).high
	if plan.kind == "raised":
		return Raised.height(plan)
	if plan.kind == "measured":
		return Measured.height(plan)
	if plan.has("bent"):
		return plan.bent.tall
	return 3.0 if plan.kind in ["garden", "street"] else plan.manner.high + (2.5 if not plan.get("loft", {}).is_empty() else 0.0) + LOFT * plan.get("rise", 0)


## Everything that stays open in a wall: [from, to, how high, shape].
static func holes(plan: Dictionary, side: int) -> Array:
	var area := area_of(plan)
	var out := []
	var high := height_of(plan)
	var door_high: float = minf(2.75, plan.manner.high - 0.2)
	for i in plan.openings.size():
		var p := Vector2(plan.openings[i][0], plan.openings[i][1])
		if side_of(area, p) == side:
			var t := (p - area.get_center()).dot(along(side))
			out.append([t - DOOR * 0.5, t + DOOR * 0.5, door_high, plan.manner.opening])
	for g: Array in plan.get("gaps", []):
		if int(g[0]) == side:
			out.append([float(g[1]), float(g[2]), high, "square"])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


## The pieces of wall that touch the ground: [side, from, to].
static func runs_of(plan: Dictionary) -> Array:
	if plan.has("bent"):
		return Grown.runs(plan)
	var out := []
	var half := area_of(plan).size * 0.5
	for side in 4:
		var from := -_long(half, side)
		var end := -from
		for h: Array in holes(plan, side):
			if h[0] - from > 0.3:
				out.append([side, from, h[0]])
			from = maxf(from, h[1])
		if end - from > 0.3:
			out.append([side, from, end])
	return out


## What nobody can walk through, on the ground.
static func solids(plan: Dictionary) -> Array[Rect2]:
	if plan.kind == "garden":
		return Garden.solids(plan)
	if plan.kind == "street":
		return Streets.solids(plan)
	if plan.kind == "mega":
		return Mega.solids(plan)
	if plan.kind == "raised":
		return Raised.solids(plan)
	if plan.kind == "measured":
		return Measured.solids(plan)
	if plan.has("bent"):
		return Grown.solids(plan)
	var out: Array[Rect2] = []
	if plan.kind == "arcade":
		for f: Array in arches(plan):
			for s: float in [-1.0, 1.0]:
				out.append(Rect2(f[0] + f[1].orthogonal() * s * (plan.wide * 0.5 + 0.2), Vector2.ZERO).grow(0.17))
		return out
	var area := area_of(plan)
	var half := area.size * 0.5
	for r: Array in runs_of(plan):
		var a := _at(half, r[0], r[1], 0.0)
		var b := _at(half, r[0], r[2], 0.0)
		out.append(Rect2(area.get_center() + Vector2(a.x, a.z), Vector2.ZERO).expand(area.get_center() + Vector2(b.x, b.z)).grow(THICK * 0.5))
	if not plan.get("loft", {}).is_empty():
		out.append(stair_area(plan))
		for p in _posts(plan):
			out.append(Rect2(area.get_center() + p, Vector2.ZERO).grow(0.13))
	return out


# --- Upstairs ------------------------------------------------------------------------------
# A second floor along one wall, and stairs along the next one that lead up to it.

static func _loft_turn(plan: Dictionary) -> Array: # [out of the wall it hangs on, out of the wall the stairs lean on]
	return [out_of(int(plan.loft.side)), out_of(int(plan.loft.stair))]


static func _box_between(area: Rect2, d: Vector2, from: float, to: float, e: Vector2, low: float, high: float) -> Rect2:
	var c := area.get_center()
	return Rect2(c + d * from + e * low, Vector2.ZERO).expand(c + d * to + e * high)


static func loft_area(plan: Dictionary) -> Rect2:
	var area := area_of(plan)
	var t := _loft_turn(plan)
	var hd: float = area.size.dot(t[0].abs()) * 0.5 - 0.35
	var he: float = area.size.dot(t[1].abs()) * 0.5 - 0.35
	return _box_between(area, t[0], hd - DEEP, hd, t[1], -he, he)


static func stair_area(plan: Dictionary) -> Rect2:
	var area := area_of(plan)
	var t := _loft_turn(plan)
	var hd: float = area.size.dot(t[0].abs()) * 0.5 - 0.35 - DEEP
	var he: float = area.size.dot(t[1].abs()) * 0.5 - 0.35
	return _box_between(area, t[0], hd - RUN * STEPS, hd, t[1], he - STAIR, he)


static func _posts(plan: Dictionary) -> Array[Vector2]:
	var area := area_of(plan)
	var t := _loft_turn(plan)
	var hd: float = area.size.dot(t[0].abs()) * 0.5 - 0.35 - DEEP + 0.15
	var he: float = area.size.dot(t[1].abs()) * 0.5 - 0.35
	return [t[0] * hd - t[1] * (he - 0.4), t[0] * hd + t[1] * (he - STAIR - 0.25)]


## The way up: from the floor in front of the stairs to the far end of the loft. In the world.
static func way_up(plan: Dictionary) -> PackedVector3Array:
	var area := area_of(plan)
	var c := area.get_center()
	var t := _loft_turn(plan)
	var hd: float = area.size.dot(t[0].abs()) * 0.5 - 0.35 - DEEP
	var he: float = area.size.dot(t[1].abs()) * 0.5 - 0.35
	var lane: Vector2 = t[1] * (he - STAIR * 0.5)
	var out := PackedVector3Array()
	for p: Array in [[lane + t[0] * (hd - RUN * STEPS - 0.75), 0.0], [lane + t[0] * (hd - RUN * STEPS - 0.1), 0.0], [lane + t[0] * hd, LOFT], [lane + t[0] * (hd + DEEP * 0.5), LOFT], [t[0] * (hd + DEEP * 0.5), LOFT], [t[0] * (hd + DEEP * 0.45) - t[1] * (he - 1.3), LOFT]]:
		out.append(Vector3(c.x + p[0].x, p[1], c.y + p[0].y))
	return out


## How high the floor is there, for somebody whose feet are at p. 0 is the ground.
static func floor_at(plan: Dictionary, p: Vector3) -> float:
	if plan.kind == "raised":
		return Raised.floor_at(plan, p)
	if plan.kind == "measured":
		return 0.0
	if plan.get("loft", {}).is_empty():
		return 0.0
	var at := Vector2(p.x, p.z)
	if loft_area(plan).grow(0.12).has_point(at):
		return LOFT if p.y > LOFT - 0.5 else 0.0
	var stairs := stair_area(plan)
	if stairs.grow(0.05).has_point(at):
		var t := _loft_turn(plan)
		var area := area_of(plan)
		var hd: float = area.size.dot(t[0].abs()) * 0.5 - 0.35 - DEEP
		var up := LOFT * clampf(1.0 - (hd - (at - area.get_center()).dot(t[0])) / (RUN * STEPS), 0.0, 1.0)
		return up if p.y > up - 0.55 else 0.0
	return 0.0


## What somebody bumps into: [middle, size] of each box, from the middle of the area, and a Basis if it is turned.
static func bodies(plan: Dictionary) -> Array:
	var out := []
	var c := area_of(plan).get_center()
	if plan.kind == "garden":
		for row: Array in Garden.bodies(plan):
			if row[1] <= 0.0: # only kept free
				continue
			out.append([Vector3(row[0].get_center().x - c.x, row[1] * 0.5, row[0].get_center().y - c.y), Vector3(row[0].size.x, row[1], row[0].size.y)])
		return out
	if plan.kind == "raised":
		return Raised.bodies(plan)
	if plan.kind == "measured":
		return Measured.bodies(plan)
	if plan.kind in ["arcade", "street"]:
		var highs: Array = Streets.highs(plan) if plan.kind == "street" else []
		var all := solids(plan)
		for i in all.size():
			var r := all[i]
			var high: float = highs[i] if i < highs.size() else 2.8
			out.append([Vector3(r.get_center().x - c.x, high * 0.5, r.get_center().y - c.y), Vector3(r.size.x, high, r.size.y)])
		return out
	if plan.has("bent"):
		return Grown.bodies(plan)
	var high := height_of(plan)
	var half := area_of(plan).size * 0.5
	for r: Array in runs_of(plan):
		var a := _at(half, r[0], (r[1] + r[2]) * 0.5, high * 0.5)
		var long: float = r[2] - r[1] + (THICK if absf(r[1]) > _long(half, r[0]) - 0.1 or r[2] > _long(half, r[0]) - 0.1 else 0.0)
		out.append([a, Vector3(THICK, high, long) if int(r[0]) % 2 == 0 else Vector3(long, high, THICK)])
	if not plan.get("loft", {}).is_empty():
		var l := loft_area(plan)
		out.append([Vector3(l.get_center().x - c.x, LOFT - 0.14, l.get_center().y - c.y), Vector3(l.size.x, 0.2, l.size.y)])
		var t := _loft_turn(plan)
		var s := stair_area(plan)
		for i in STEPS: # a little lower than they look, so your feet find them
			var top := LOFT * (i + 1.0) / STEPS - 0.5
			if top <= 0.05:
				continue
			var mid: Vector2 = s.get_center() - c + t[0] * (i + 0.5 - STEPS * 0.5) * RUN
			var size: Vector2 = t[0].abs() * RUN + t[1].abs() * STAIR
			out.append([Vector3(mid.x, top * 0.5, mid.y), Vector3(size.x, top, size.y)])
		for p in _posts(plan):
			out.append([Vector3(p.x, LOFT * 0.5, p.y), Vector3(0.24, LOFT, 0.24)])
		for r: Rect2 in _rails(plan):
			out.append([Vector3(r.get_center().x - c.x, LOFT + 0.5, r.get_center().y - c.y), Vector3(r.size.x, 1.0, r.size.y)])
	return out


## Along the edge of the loft, but not where the stairs arrive.
static func _rails(plan: Dictionary) -> Array[Rect2]:
	var area := area_of(plan)
	var t := _loft_turn(plan)
	var hd: float = area.size.dot(t[0].abs()) * 0.5 - 0.35 - DEEP
	var he: float = area.size.dot(t[1].abs()) * 0.5 - 0.35
	return [_box_between(area, t[0], hd, hd + 0.08, t[1], -he, he - STAIR)]


# --- Blocks --------------------------------------------------------------------------------

static func _add(out: Array, stage: int, at: Vector3, size: Vector3, color: Color, shade := 0.75, lamp := 0.0, cover := false, turn := 0.0, side := 0) -> void:
	out.append([stage, at, size, color, shade, lamp, cover, turn, side])


static func _wide(side: int, thick: float, high: float, long: float) -> Vector3:
	return Vector3(thick, high, long) if side % 2 == 0 else Vector3(long, high, thick)


## All the blocks, in the order they go up.
static func blocks(plan: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.seed)
	var out := []
	if plan.kind == "arcade":
		_arcade(out, plan, rng)
		return out
	if plan.kind == "street":
		return _in_order(Streets.blocks(plan, rng))
	if plan.kind == "garden":
		return _in_order(Garden.blocks(plan, rng))
	if plan.kind == "mega":
		return Mega.blocks(plan)
	if plan.kind == "raised":
		return _in_order(Raised.blocks(plan))
	if plan.kind == "measured":
		return Measured.blocks(plan)
	if plan.has("bent"):
		return _in_order(Grown.blocks(plan))
	var m: Dictionary = plan.manner
	var colors: Array = m.colors.map(func(c: Variant) -> Color: return Manner.quiet(Color(str(c))))
	var half := area_of(plan).size * 0.5
	var high := height_of(plan)
	for side in 4:
		_wall(out, plan, side, half, high, colors, rng)
	_frame(out, plan, half, high, colors, rng)
	if not plan.get("loft", {}).is_empty():
		_loft(out, plan, colors)
	if plan.sort != "court":
		_roof(out, plan, half, high, colors, rng)
	_finish(out, plan, half, high, colors, rng)
	_greenery(out, plan, half, high, colors, rng)
	_top(out, plan, half, high, colors)
	if plan.has("front"):
		Front.blocks(out, plan, half, high, colors, rng)
	return _in_order(out)


static func _in_order(out: Array) -> Array:
	var order := []
	for i in out.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var x: Array = out[a]
		var y: Array = out[b]
		if x[STAGE] != y[STAGE]:
			return x[STAGE] < y[STAGE]
		if x[SIDE] != y[SIDE]:
			return x[SIDE] < y[SIDE]
		return a < b)
	return order.map(func(i: int) -> Array: return out[i])


## The windows of a side: [middle, half width, low, high, shape].
static func windows(plan: Dictionary, side: int, half: Vector2) -> Array:
	var m: Dictionary = plan.manner
	if m.windows < 0.05 or plan.sort == "pavilion":
		return []
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.seed) + side * 77
	var loft: Dictionary = plan.get("loft", {})
	for r: Array in runs_of(plan):
		if int(r[0]) != side:
			continue
		var from: float = r[1] + 0.7
		var to: float = r[2] - 0.7
		if not loft.is_empty() and int(loft.stair) == side: # no window behind the stairs
			var s := stair_area(plan)
			var c := area_of(plan).get_center()
			for t: float in [(s.position - c).dot(along(side)), (s.end - c).dot(along(side))]:
				if t < (from + to) * 0.5:
					from = maxf(from, t if absf(t) < absf(from) else from)
			if to - from > 5.0:
				to = from + 4.0
		var room := to - from
		if room < 1.0:
			continue
		var wide := clampf(room * lerpf(0.3, 0.8, m.windows), 0.9, 2.5)
		var n := maxi(int(room / (wide + lerpf(1.6, 0.5, m.windows))), 1)
		wide = minf(wide, room / n - 0.4) if n > 1 else minf(wide, room)
		for i in n:
			if n > 2 and rng.randf() < 0.15:
				continue # he leaves one out
			var mid := from + room * (i + 0.5) / n
			var low := 0.95
			var top := minf(m.high - 0.35, 2.7)
			var shape: String = m.opening
			if shape == "round":
				var rad := minf(wide * 0.5, (top - low) * 0.5)
				out.append([mid, rad, (low + top) * 0.5 - rad, (low + top) * 0.5 + rad, "round"])
			else:
				out.append([mid, wide * 0.5, low, top, shape])
	var ground := out.duplicate()
	for i in int(not loft.is_empty()) + int(plan.get("rise", 0)): # and upstairs
		for w: Array in ground:
			out.append([w[0], w[1], w[2] + LOFT * (i + 1) + 0.05, minf(w[3] + LOFT * (i + 1) + 0.05, height_of(plan) - 0.25), w[4]])
	return out


## Half the width of an opening at a height, or -1 where it is closed.
static func _open_at(y: float, low: float, top: float, half: float, shape: String) -> float:
	if y < low or y > top:
		return -1.0
	match shape:
		"arch":
			var r := minf(half, (top - low) * 0.5)
			return half if y < top - r else half * sqrt(maxf(1.0 - pow((y - top + r) / r, 2.0), 0.0))
		"pointed":
			var r := minf(half * 1.3, (top - low) * 0.6)
			return half if y < top - r else half * (1.0 - pow((y - top + r) / r, 1.35))
		"round":
			var mid := (low + top) * 0.5
			var r := (top - low) * 0.5
			return half * sqrt(maxf(1.0 - pow((y - mid) / r, 2.0), 0.0)) if low > 0.3 else half * lerpf(1.0, sqrt(maxf(1.0 - pow(clampf((y - top * 0.45) / (top * 0.55), 0.0, 1.0), 2.0), 0.0)), 1.0)
	return half


static func _wall(out: Array, plan: Dictionary, side: int, half: Vector2, high: float, colors: Array, rng: RandomNumberGenerator) -> void:
	var m: Dictionary = plan.manner
	var long := _long(half, side)
	var doors := holes(plan, side)
	var glass := windows(plan, side, half)
	var tint: Color = colors[0]
	if plan.quirks.has("patchwork") and side == int(plan.seed) % 4:
		tint = colors[0].lerp(colors[3], 0.55)
	var odd := rng.randi_range(6, 60)
	# The low part that everything stands on.
	for r: Array in runs_of(plan):
		if int(r[0]) == side:
			var n := maxi(roundi((r[2] - r[1]) / 1.7), 1)
			for i in n:
				var piece: float = (r[2] - r[1]) / n
				_add(out, 0, _at(half, side, r[1] + piece * (i + 0.5), m.plinth * 0.5), _wide(side, THICK + 0.1, m.plinth, piece), colors[1].darkened(0.3), 0.55, 0.0, false, 0.0, side)
	var rows := maxi(roundi((high - m.plinth) / m.tall), 2)
	var tall: float = (high - m.plinth) / rows
	for row in rows:
		var y: float = m.plinth + tall * (row + 0.5)
		var shut := [] # what is open at this height: [from, to]
		for h: Array in doors:
			var w := _open_at(y, -1.0 if h[3] != "round" else 0.0, h[2], (h[1] - h[0]) * 0.5, h[3])
			if w > 0.02:
				shut.append([(h[0] + h[1]) * 0.5 - w, (h[0] + h[1]) * 0.5 + w])
		for g: Array in glass:
			var w := _open_at(y, g[2], g[3], g[1], g[4])
			if w > 0.05:
				shut.append([g[0] - w, g[0] + w])
		shut.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		if plan.sort == "pavilion" and y > m.plinth + 0.65 and y < high - 0.4: # only a low wall, and what carries the roof
			continue
		var t: float = -long - (m.wide * 0.5 if m.bond == 1 and row % 2 == 1 else 0.0) + rng.randf_range(-0.04, 0.04)
		while t < long:
			var from := maxf(t, -long)
			var to := minf(t + m.wide, long)
			t += m.wide
			if long - to < m.wide * 0.3: # no slivers at the end
				to = long
				t = long
			for s: Array in shut:
				if s[1] <= from or s[0] >= to:
					continue
				if s[0] - from > 0.07:
					_brick(out, plan, side, half, from, s[0], y, tall, tint, m, colors, rng, odd)
				from = maxf(from, s[1])
			if to - from > 0.07:
				_brick(out, plan, side, half, from, to, y, tall, tint, m, colors, rng, odd)
	for g: Array in glass:
		_window(out, plan, side, half, g, colors, rng)


static func _brick(out: Array, plan: Dictionary, side: int, half: Vector2, from: float, to: float, y: float, tall: float, tint: Color, m: Dictionary, colors: Array, rng: RandomNumberGenerator, odd: int) -> void:
	var c := tint.lerp(colors[1] if rng.randf() < 0.3 else tint.darkened(0.25), rng.randf() * 0.35 * m.mix)
	if plan.quirks.has("odd block") and out.size() % 97 == odd:
		c = colors[3]
	_add(out, 2, _at(half, side, (from + to) * 0.5, y, rng.randf_range(-0.012, 0.018) * m.mix), _wide(side, THICK, tall, to - from), c, 0.68 + rng.randf_range(-0.06, 0.06) * m.mix, 0.0, false, 0.0, side)


static func _window(out: Array, plan: Dictionary, side: int, half: Vector2, g: Array, colors: Array, rng: RandomNumberGenerator) -> void:
	var m: Dictionary = plan.manner
	var crooked: bool = plan.quirks.has("crooked window") and side == (int(plan.seed) + 1) % 4 and rng.randf() < 0.7
	var drop := -0.1 if crooked else 0.0
	_add(out, 3, _at(half, side, g[0], g[2] - 0.04 + drop, 0.05), _wide(side, THICK + 0.2, 0.09, g[1] * 2.0 + 0.24), colors[1], 0.95, 0.0, false, 0.05 if crooked else 0.0, side)
	if g[4] == "square":
		_add(out, 3, _at(half, side, g[0], g[3] + 0.05 + drop, 0.03), _wide(side, THICK + 0.1, 0.12, g[1] * 2.0 + 0.24), colors[1], 0.9, 0.0, false, 0.0, side)
	var pane: String = m.pane
	if pane == "thing" and not plan.has("dots"):
		pane = "grid"
	if pane == "thing" and g[1] > 0.55:
		_glass_picture(out, plan, side, half, g)
		return
	var bars := []                # [across, up, long, high]
	var tall: float = g[3] - g[2]
	match pane:
		"cross": bars = [[0.0, 0.5, 0.05, tall], [0.0, 0.5, g[1] * 2.0, 0.05]]
		"tall": bars = [[-0.34, 0.5, 0.045, tall], [0.34, 0.5, 0.045, tall]]
		"grid":
			var n := clampi(roundi(g[1] * 2.0 / 0.5), 2, 5)
			for i in range(1, n):
				bars.append([i * 2.0 / n - 1.0, 0.5, 0.04, tall])
			for i in range(1, 4):
				bars.append([0.0, i / 4.0, g[1] * 2.0, 0.04])
	for b: Array in bars:
		var y: float = g[2] + tall * b[1]
		var t: float = b[0] * g[1]
		var size := Vector2(b[2], b[3])
		if g[4] != "square": # it ends where the arch does
			if b[2] > 0.1:
				size.x = maxf(_open_at(y, g[2], g[3], g[1], g[4]), 0.0) * 2.0
			else:
				var low := y
				var top := y
				while low > g[2] and _open_at(low, g[2], g[3], g[1], g[4]) > absf(t):
					low -= 0.08
				while top < g[3] and _open_at(top, g[2], g[3], g[1], g[4]) > absf(t):
					top += 0.08
				size.y = top - low
				y = (top + low) * 0.5
		if minf(size.x, size.y) > 0.02:
			_add(out, 3, _at(half, side, g[0] + t, y), _wide(side, 0.07, size.y, size.x), colors[1], 0.85, 0.0, false, 0.0, side)


## Colored glass: the thing this is for, block by block.
static func _glass_picture(out: Array, plan: Dictionary, side: int, half: Vector2, g: Array) -> void:
	var dots: Array = plan.dots # [x, y, color], -0.5 to 0.5 across, 0 to 1 up
	var step: float = plan.dot
	var tall: float = g[3] - g[2]
	var by := minf(tall * 0.86, g[1] * 1.8)
	for d: Array in dots:
		var t: float = d[0] * by
		var y: float = g[2] + (tall - by) * 0.5 + d[1] * by
		if _open_at(y, g[2], g[3], g[1], g[4]) < absf(t):
			continue
		_add(out, 3, _at(half, side, g[0] + t, y), _wide(side, 0.06, step * by * 0.97, step * by * 0.97), Color(str(d[2])), 0.95, 0.45, false, 0.0, side)


static func _frame(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array, rng: RandomNumberGenerator) -> void:
	var m: Dictionary = plan.manner
	for side in 4:
		var t := _long(half, side)
		var top := high
		if plan.quirks.has("one short corner") and side == int(plan.seed) % 4 and plan.sort != "house":
			top *= 0.6
		_add(out, 1, _at(half, side, t, top * 0.5), Vector3(0.42, top, 0.42), colors[1], 0.72, 0.0, false, 0.0, side)
		# A beam all the way round, with bands under it if he likes bands.
		var n := maxi(roundi(t * 2.0 / 2.6), 1)
		for i in n:
			_add(out, 1, _at(half, side, -t + t * 2.0 * (i + 0.5) / n, high - 0.1), _wide(side, THICK + 0.14, 0.2, t * 2.0 / n), colors[1], 0.82, 0.0, false, 0.0, side)
		for h: Array in holes(plan, side):
			if h[2] >= high - 0.01 or h[3] == "round":
				continue
			var up: float = h[2] if h[3] == "square" else h[2] - minf((h[1] - h[0]) * 0.5, h[2] * 0.5)
			for s: float in [h[0] - 0.09, h[1] + 0.09]:
				_add(out, 1, _at(half, side, s, up * 0.5), _wide(side, THICK + 0.16, up, 0.2), colors[1], 0.9, 0.0, false, 0.0, side)
			if h[3] == "square":
				_add(out, 1, _at(half, side, (h[0] + h[1]) * 0.5, h[2] + 0.09), _wide(side, THICK + 0.2, 0.2, h[1] - h[0] + 0.6), colors[1], 0.95, 0.0, false, 0.0, side)
		for r: Array in runs_of(plan):
			if int(r[0]) != side:
				continue
			if m.columns != "none" or plan.sort == "pavilion":
				var count := maxi(roundi((r[2] - r[1]) / 2.6), 1)
				for i in count + 1:
					var p: float = lerpf(r[1] + 0.12, r[2] - 0.12, i / float(count))
					if absf(p) > t - 0.4 or windows(plan, side, half).any(func(g: Array) -> bool: return absf(g[0] - p) < g[1] + 0.1):
						continue
					var wide := 0.3 if m.columns == "round" else 0.24
					_add(out, 1, _at(half, side, p, high * 0.5, 0.06), _wide(side, THICK + 0.16, high, wide), colors[1], 0.8, 0.0, false, 0.0, side)
					_add(out, 1, _at(half, side, p, high - 0.32, 0.08), _wide(side, THICK + 0.28, 0.16, wide + 0.18), colors[1], 0.95, 0.0, false, 0.0, side)
	for i in int(round(m.bands)):
		if plan.sort == "pavilion":
			break
		var y: float = high - 0.36 - i * 0.2
		for side in 4:
			for r: Array in runs_of(plan):
				if int(r[0]) == side and not windows(plan, side, half).any(func(g: Array) -> bool: return y > g[2] and y < g[3] + 0.1):
					_add(out, 3, _at(half, side, (r[1] + r[2]) * 0.5, y, 0.03), _wide(side, THICK + 0.05, 0.07, r[2] - r[1]), colors[3] if i == 1 else colors[1], 0.8, 0.0, false, 0.0, side)


static func _loft(out: Array, plan: Dictionary, colors: Array) -> void:
	var c := area_of(plan).get_center()
	var t := _loft_turn(plan)
	var l := loft_area(plan)
	var wood: Color = colors[2].lerp(Color("8f6c4e"), 0.5)
	var long: float = l.size.dot(t[1].abs())
	for p in _posts(plan):
		_add(out, 4, Vector3(p.x, LOFT * 0.5 - 0.1, p.y), Vector3(0.22, LOFT - 0.2, 0.22), colors[1], 0.7, 0.0, false, 0.0, 0)
	var n := roundi(long / 0.62)
	for i in n:
		var p: Vector2 = l.get_center() - c + t[1] * long * ((i + 0.5) / n - 0.5)
		var size: Vector2 = t[0].abs() * DEEP + t[1].abs() * long / n
		_add(out, 4, Vector3(p.x, LOFT - 0.08, p.y), Vector3(size.x, 0.16, size.y), wood, 0.68 + 0.1 * (i % 2), 0.0, false, 0.0, 2)
	var s := stair_area(plan)
	for i in STEPS:
		var top := LOFT * (i + 1.0) / STEPS
		var p: Vector2 = s.get_center() - c + t[0] * (i + 0.5 - STEPS * 0.5) * RUN
		var size: Vector2 = t[0].abs() * RUN + t[1].abs() * STAIR
		_add(out, 4, Vector3(p.x, top * 0.5, p.y), Vector3(size.x, top, size.y), wood.lerp(colors[1], 0.3), 0.6 + 0.09 * (i % 2), 0.0, false, 0.0, 1)
	for r: Rect2 in _rails(plan):
		var mid := r.get_center() - c
		var size: Vector2 = t[0].abs() * 0.08 + t[1].abs() * r.size.dot(t[1].abs())
		_add(out, 4, Vector3(mid.x, LOFT + 0.92, mid.y), Vector3(size.x, 0.09, size.y), colors[1], 0.95, 0.0, false, 0.0, 3)
		var posts := roundi(r.size.dot(t[1].abs()) / 0.55)
		for i in posts:
			var p: Vector2 = mid + t[1] * r.size.dot(t[1].abs()) * ((i + 0.5) / posts - 0.5)
			_add(out, 4, Vector3(p.x, LOFT + 0.44, p.y), Vector3(0.06, 0.88, 0.06), colors[1], 0.8, 0.0, false, 0.0, 3)


# --- Roofs ---------------------------------------------------------------------------------

## How high a roof is above the walls, 0 to 1, that far in from the edge (0) to the middle (1). whole: from one edge to the other.
static func _rise(m: Dictionary, t: float, whole: float) -> float:
	match m.roof:
		"dome", "barrel": return sqrt(maxf(1.0 - (1.0 - t) * (1.0 - t), 0.0))
		"pagoda": return pow(t, 1.7)
		"saw": return fposmod(whole * 3.0, 1.0) * 0.55
		"butterfly": return (1.0 - t) * 0.5
		"skyline":
			var x := clampf(whole * 11.0, 0.0, 11.0)
			return lerpf(m.skyline[int(x)], m.skyline[mini(int(x) + 1, 11)], x - int(x)) * 0.9 + 0.06
	return t


static func _roof(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array, rng: RandomNumberGenerator) -> void:
	var m: Dictionary = plan.manner
	var e: float = m.eaves if not m.roof in ["dome", "barrel"] else minf(m.eaves, 0.22)
	var tint: Color = colors[2]
	var ridge := int(plan.get("ridge", 0)) % 2 # 0: the strips run along x
	var under: bool = plan.get("front", {}).get("mass", "") == "stacked" # another house stands on it
	var beam_side := 0
	if m.roof == "open" or m.roof == "flat" or under:
		var n := roundi((half.y if ridge == 0 else half.x) * 2.0 / (1.15 if m.roof == "open" else 1.7))
		for i in n:
			var p := ((i + 0.5) / n - 0.5) * 2.0
			for k in 4:
				var q := ((k + 0.5) / 4.0 - 0.5) * 2.0
				var a := Vector2(q * (half.x + e * 0.5), p * half.y) if ridge == 0 else Vector2(p * half.x, q * (half.y + e * 0.5))
				var len := (half.x if ridge == 0 else half.y) * 0.5 + e * 0.25
				if m.roof == "open" and not under:
					_add(out, 5, Vector3(a.x, high + 0.12, a.y), Vector3(len, 0.24, 0.16) if ridge == 0 else Vector3(0.16, 0.24, len), tint, 0.8, 0.0, true, 0.0, i)
				elif under or not (n > 4 and absf(p) < 0.34 and (k == 1 or k == 2)): # with a hole for the sky
					var s := Vector2(len, half.y * 2.0 / n) if ridge == 0 else Vector2(half.x * 2.0 / n, len)
					_add(out, 5, Vector3(a.x, high + 0.1, a.y), Vector3(s.x, 0.2, s.y), tint, 0.66 + 0.08 * ((i + k) % 2), 0.0, true, 0.0, i)
		return
	var rings: bool = m.roof in ["hip", "dome", "pagoda"]
	var span := minf(half.x, half.y) if rings else (half.y if ridge == 0 else half.x)
	var rise := clampf(span * m.steep, 0.6, 3.6)
	if rings:
		var n := clampi(roundi((span + e) / 0.6), 6, 11)
		var wide := (span + e) / n
		for i in n:
			var t := (i + 0.5) / n
			# Each ring reaches from the top of the one outside of it to its own height, so no sky shows in between.
			var y := high + (_rise(m, t - 1.0 / n, 0.0) * rise - 0.1 if i > 0 else 0.0)
			var next := high + _rise(m, t, 0.0) * rise + 0.1
			if m.roof == "pagoda" and i == 0:
				next += 0.14
			var x := half.x + e - wide * i
			var z := half.y + e - wide * i
			var tall := clampf(next - y, 0.16, 2.0)
			for side in 4:
				var reach := (z if side % 2 == 0 else x - wide)
				var pieces := maxi(roundi(reach * 2.0 / 2.6), 1)
				if reach < 0.05:
					continue
				for k in pieces:
					var q := ((k + 0.5) / pieces - 0.5) * 2.0 * reach
					var d := out_of(side) * ((x if side % 2 == 0 else z) - wide * 0.5) + along(side) * q
					_add(out, 5, Vector3(d.x, y + tall * 0.5, d.y), _wide(side, wide, tall, reach * 2.0 / pieces), tint.lerp(colors[0], 0.12 * ((i + k) % 2)), 0.62 + 0.03 * i, 0.0, true, 0.0, i)
		if m.crown != "none":
			_add(out, 5, Vector3(0, high + rise * 0.85 + 0.4, 0), Vector3(0.3, 0.8 + rise * 0.3, 0.3), colors[1], 0.9, 0.0, true, 0.0, 99)
		return
	var n := clampi(roundi((span + e) * 2.0 / 0.55), 12, 24)
	var long := (half.x if ridge == 0 else half.y) + e
	var before := 0.0
	for i in n:
		var whole := (i + 0.5) / n
		var t := 1.0 - absf(whole - 0.5) * 2.0
		var y := _rise(m, t, whole) * rise
		var beside := _rise(m, 1.0 - absf(whole + 1.0 / n - 0.5) * 2.0, minf(whole + 1.0 / n, 1.0)) * rise
		# Down to where its lower neighbour is, but never past the top of the walls.
		var step := clampf(y - minf(minf(beside if i < n - 1 else y, before if i > 0 else y), y) + 0.16, 0.16, y + 0.2)
		before = y
		var p := (whole - 0.5) * 2.0 * (span + e)
		for k in 5:
			var q := ((k + 0.5) / 5.0 - 0.5) * 2.0 * long
			var a := Vector2(q, p) if ridge == 0 else Vector2(p, q)
			var s := Vector2(long * 0.4, (span + e) * 2.0 / n) if ridge == 0 else Vector2((span + e) * 2.0 / n, long * 0.4)
			_add(out, 5, Vector3(a.x, high + y + 0.12 - step * 0.5 + 0.1, a.y), Vector3(s.x, step, s.y), tint.lerp(colors[0], 0.12 * ((i + k) % 2)), 0.6 + 0.16 * t, 0.0, true, 0.0, i)
		if absf(p) < span - 0.1 and y > 0.15: # the walls go up to it
			for s: float in [-1.0, 1.0]:
				var q := s * ((half.x if ridge == 0 else half.y) - EDGE)
				var a := Vector2(q, p) if ridge == 0 else Vector2(p, q)
				var size := (span + e) * 2.0 / n
				_add(out, 5, Vector3(a.x, high + y * 0.5, a.y), Vector3(THICK, y, size) if ridge == 0 else Vector3(size, y, THICK), colors[0].lerp(colors[1], 0.25), 0.7, 0.0, true, 0.0, beam_side + i)
	if m.crown == "ridge" and m.roof in ["gable", "barrel"]:
		for k in 7:
			var q := ((k + 0.5) / 7.0 - 0.5) * 2.0 * long
			_add(out, 5, Vector3(q, high + rise + 0.3, 0) if ridge == 0 else Vector3(0, high + rise + 0.3, q), Vector3(0.3, 0.26, 0.3), colors[3], 0.8, 0.0, true, 0.0, 99)


# --- The last things -----------------------------------------------------------------------

static func _finish(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array, rng: RandomNumberGenerator) -> void:
	var m: Dictionary = plan.manner
	var door := side_of(area_of(plan), Vector2(plan.openings[0][0], plan.openings[0][1]))
	var c := area_of(plan).get_center()
	var t := (Vector2(plan.openings[0][0], plan.openings[0][1]) - c).dot(along(door))
	if m.crown == "battlements" and plan.get("front", {}).get("mass", "") != "stacked" and m.roof in ["flat", "open"] or plan.sort == "court" and m.crown != "none":
		for side in 4:
			var long := _long(half, side)
			var n := roundi(long * 2.0 / 1.1)
			for i in n:
				_add(out, 6, _at(half, side, -long + long * 2.0 * (i + 0.5) / n, high + 0.42), _wide(side, THICK + 0.06, 0.44, 0.55), colors[0], 0.8, 0.0, true, 0.0, side)
	if m.crown == "finials":
		for side in 4:
			var at := _at(half, side, _long(half, side), high)
			for i in 3:
				_add(out, 6, at + Vector3(0, 0.2 + i * 0.36, 0), Vector3(0.34 - i * 0.1, 0.4, 0.34 - i * 0.1), colors[1], 0.9, 0.0, false, 0.0, side)
	# Light inside, and one at the door.
	if plan.sort != "court":
		var hang := high - (0.75 if plan.get("loft", {}).is_empty() else 0.6)
		var lamps := 5 if plan.quirks.has("too many lamps") else 1
		for i in lamps:
			var at := Vector2.ZERO if lamps == 1 else Vector2.from_angle(i * TAU / lamps) * 2.2
			var low := hang - (0.0 if lamps == 1 else 0.3 * (i % 3))
			_add(out, 6, Vector3(at.x, (low + high) * 0.5 + 0.2, at.y), Vector3(0.03, high - low + 0.2, 0.03), colors[1], 0.5, 0.0, true, 0.0, 4)
			_add(out, 6, Vector3(at.x, low, at.y), Vector3(0.34, 0.34, 0.34), GLOW, 1.0, 1.0, false, 0.0, 4)
		if lamps == 1:
			for a: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
				_add(out, 6, Vector3(0, high - 0.05, 0), Vector3(half.x * 2.0 - 0.5 if a.x > 0 else 0.14, 0.14, half.y * 2.0 - 0.5 if a.y > 0 else 0.14), colors[1], 0.55, 0.0, true, 0.0, 4)
	for s: float in [-1.0, 1.0]:
		_add(out, 6, _at(half, door, t + s * (DOOR * 0.5 + 0.35), 2.0, 0.22), Vector3(0.2, 0.28, 0.2), GLOW, 1.0, 1.0, false, 0.0, 4)
		if (m.eaves > 0.3 or rng.randf() < 0.5) and plan.get("front", {}).get("door", "") != "portal": # something green beside the door
			var box := _at(half, door, t + s * (DOOR * 0.5 + 1.15), 0.16, 0.36)
			_add(out, 6, box, _wide(door, 0.34, 0.32, 1.1), colors[2], 0.6, 0.0, false, 0.0, 5)
			for i in 3:
				_add(out, 6, box + Vector3(along(door).x, 0, along(door).y) * (i - 1) * 0.34 + Vector3(0, 0.26 + 0.07 * rng.randf(), 0), Vector3(0.3, 0.26 + 0.2 * rng.randf(), 0.3), Color("6f9a72").lerp(colors[3], 0.5 if i == 1 else 0.1), 0.85, 0.0, false, 0.0, 5)
	# His mark, low beside the door: a paw.
	var paw := _at(half, door, t + DOOR * 0.5 + 0.42, 0.62, THICK * 0.5)
	var side_way := Vector3(along(door).x, 0, along(door).y)
	_add(out, 6, paw, _wide(door, 0.03, 0.1, 0.12), colors[3], 1.0, 0.3, false, 0.0, 6)
	for i in 4:
		_add(out, 6, paw + side_way * (i - 1.5) * 0.055 + Vector3(0, 0.09 + (0.025 if i in [1, 2] else 0.0), 0), _wide(door, 0.03, 0.045, 0.04), colors[3], 1.0, 0.3, false, 0.0, 6)
	# What it is for, over the door.
	if plan.has("figure"):
		var foot := _at(half, door, t, high + (0.05 if m.roof in ["flat", "open"] or plan.sort == "court" else 0.1), 0.32)
		_add(out, 6, foot - Vector3(0, 0.12, 0), _wide(door, 0.9, 0.12, 1.5), colors[1], 0.9, 0.0, false, 0.0, 7)
		var turn := Basis(Vector3.UP, atan2(-out_of(door).x, -out_of(door).y))
		for f: Array in plan.figure:
			_add(out, 6, foot + turn * (Vector3(f[0], f[1], f[2]) * 1.35), Vector3.ONE * float(plan.dot3) * 1.33, Color(str(f[3])), 0.8, 0.12, false, atan2(-out_of(door).x, -out_of(door).y), 7)
	_oddities(out, plan, half, high, colors, rng, door)


## Flower beds along the walls, ivy that has already begun, and grass where a flat roof would only be a flat roof.
static func _greenery(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array, rng: RandomNumberGenerator) -> void:
	var much: float = plan.manner.get("green", 0.0)
	if much < 0.25:
		return
	var leaf := Color.from_ok_hsl(0.35, 0.38, 0.52)
	for r: Array in runs_of(plan):
		var side := int(r[0])
		var long: float = r[2] - r[1] - 1.6
		if long < 1.2 or rng.randf() > much + 0.15:
			continue
		var mid: float = (r[1] + r[2]) * 0.5
		var n := int(long / 0.45)
		_add(out, 6, _at(half, side, mid, 0.08, 0.36), _wide(side, 0.36, 0.16, long), Color("5d4a3c"), 0.6, 0.0, false, 0.0, 30 + side)
		for i in n:
			var t := mid + ((i + 0.5) / n - 0.5) * long
			var tall := 0.2 + 0.22 * rng.randf()
			_add(out, 6, _at(half, side, t, 0.14 + tall * 0.5, 0.36), Vector3(0.26, tall, 0.26), leaf, 0.72 + 0.1 * rng.randf(), 0.0, false, 0.0, 30 + side)
			if i % 2 == int(plan.seed) % 2:
				_add(out, 6, _at(half, side, t, 0.2 + tall, 0.36), Vector3(0.2, 0.12, 0.2), colors[3] if i % 4 < 2 else Color("e8dfc8"), 0.98, 0.08, false, 0.0, 30 + side)
		if much > 0.55 and rng.randf() < much: # ivy, from one end
			var from: float = r[1] + 0.3 if rng.randf() < 0.5 else r[2] - 0.3
			var into := 1.0 if from < mid else -1.0
			var y := 0.3
			while y < high * lerpf(0.4, 1.0, much):
				_add(out, 6, _at(half, side, from + into * rng.randf_range(0.0, 0.5), y, THICK * 0.5 + 0.06), _wide(side, 0.1, 0.36, rng.randf_range(0.35, 0.85)), leaf.darkened(0.08), 0.7 + 0.12 * rng.randf(), 0.0, false, 0.0, 34 + side)
				y += 0.34
	if plan.manner.roof == "flat" and plan.get("front", {}).get("mass", "") != "stacked" and much > 0.4 and plan.sort in ["house", "studio"] and plan.get("top", "") != "clock":
		for x: float in [-1.0, 1.0]: # around the hole for the sky
			_add(out, 6, Vector3(x * half.x * 0.72, high + 0.25, 0), Vector3(half.x * 0.46, 0.12, half.y * 1.8), leaf, 0.78, 0.0, true, 0.0, 40)
			for z: float in [-0.6, 0.05, 0.6]:
				var s := 0.4 + 0.5 * rng.randf()
				_add(out, 6, Vector3(x * half.x * (0.68 + 0.1 * rng.randf()), high + 0.3 + s * 0.5, z * half.y), Vector3(s, s, s), leaf.lightened(0.1) if z != 0.05 else colors[3], 0.85, 0.0, true, 0.0, 41)


## What makes a building one that you find your way by.
static func _top(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	match plan.get("top", ""):
		"turrets":
			for i in 4:
				var at := Vector3([1.0, -1.0, -1.0, 1.0][i] * (half.x - EDGE), 0, [1.0, 1.0, -1.0, -1.0][i] * (half.y - EDGE))
				var from := high - 1.5
				for k in 3: # they grow out of the corner
					_add(out, 5, at + Vector3(0, from - 0.2 + k * 0.26, 0), Vector3(0.7 + k * 0.3, 0.27, 0.7 + k * 0.3), colors[1], 0.7 + 0.06 * k, 0.0, false, 0.0, 50 + i)
				for k in 6:
					_add(out, 5, at + Vector3(0, from + 0.75 + k * 0.5, 0), Vector3(1.24, 0.49, 1.24), colors[0], 0.7 + 0.07 * (k % 2), 0.0, false, 0.0, 50 + i)
				_add(out, 5, at + Vector3(0, from + 2.6, 0), Vector3(1.28, 0.5, 0.26), GLOW, 1.0, 0.8, false, 0.0, 50 + i)
				_add(out, 5, at + Vector3(0, from + 2.6, 0), Vector3(0.26, 0.5, 1.28), GLOW, 1.0, 0.8, false, 0.0, 50 + i)
				var y := from + 3.55
				if plan.manner.crown == "battlements":
					_add(out, 5, at + Vector3(0, y, 0), Vector3(1.5, 0.22, 1.5), colors[1], 0.9, 0.0, false, 0.0, 50 + i)
					for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
						_add(out, 5, at + Vector3(q.x * 0.55, y + 0.3, q.y * 0.55), Vector3(0.38, 0.4, 0.38), colors[0], 0.85, 0.0, false, 0.0, 50 + i)
				else:
					for k in 5:
						_add(out, 5, at + Vector3(0, y + k * 0.36, 0), Vector3(1.6 - k * 0.34, 0.37, 1.6 - k * 0.34), colors[2], 0.7 + 0.05 * k, 0.0, false, 0.0, 50 + i)
				_add(out, 6, at + Vector3(0, y + 2.1, 0), Vector3(0.06, 1.2, 0.06), colors[1], 0.9, 0.0, false, 0.0, 50 + i)
				_add(out, 6, at + Vector3(0.28, y + 2.5, 0), Vector3(0.5, 0.3, 0.04), colors[3], 1.0, 0.15, false, 0.0, 50 + i)
		"clock":
			for k in 6:
				_add(out, 5, Vector3(0, high + 0.5 + k * 0.7, 0), Vector3(2.6, 0.69, 2.6), colors[0], 0.7 + 0.07 * (k % 2), 0.0, false, 0.0, 50)
			for k: float in [0.2, 2.6, 4.35]:
				_add(out, 5, Vector3(0, high + k, 0), Vector3(2.9, 0.2, 2.9), colors[1], 0.95, 0.0, false, 0.0, 51)
			for side in 4:
				var o := Vector3(out_of(side).x, 0, out_of(side).y)
				var a := Vector3(along(side).x, 0, along(side).y)
				_add(out, 6, Vector3(0, high + 3.45, 0) + o * 1.31, _wide(side, 0.08, 1.3, 1.3), GLOW, 1.0, 0.75, false, 0.0, 52)
				_add(out, 6, Vector3(0, high + 3.62, 0) + o * 1.37, _wide(side, 0.05, 0.44, 0.09), colors[2].darkened(0.4), 0.5, 0.0, false, 0.0, 53)
				_add(out, 6, Vector3(0, high + 3.45, 0) + o * 1.37 + a * 0.16, _wide(side, 0.05, 0.09, 0.36), colors[2].darkened(0.4), 0.5, 0.0, false, 0.0, 53)
				_add(out, 6, Vector3(0, high + 1.4, 0) + o * 1.31, _wide(side, 0.06, 1.0, 0.5), GLOW, 1.0, 0.6, false, 0.0, 52)
			for k in 7:
				_add(out, 5, Vector3(0, high + 4.7 + k * 0.42, 0), Vector3(3.0 - k * 0.42, 0.43, 3.0 - k * 0.42), colors[2], 0.68 + 0.04 * k, 0.0, false, 0.0, 54)
			_add(out, 6, Vector3(0, high + 8.0, 0), Vector3(0.09, 1.1, 0.09), colors[1], 0.95, 0.0, false, 0.0, 55)
			_add(out, 6, Vector3(0, high + 8.6, 0), Vector3(0.3, 0.3, 0.3), GLOW, 1.0, 1.0, false, 0.0, 55)


## What nobody asked for. Each raccoon has a few of his own.
const QUIRKS := ["crooked window", "odd block", "mouse door", "door to nowhere", "stairs to nowhere", "patchwork", "too many lamps", "one short corner"]

static func _oddities(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array, rng: RandomNumberGenerator, door: int) -> void:
	var c := area_of(plan).get_center()
	for q: String in plan.quirks:
		if not q in ["mouse door", "door to nowhere", "stairs to nowhere"]:
			continue
		var runs := runs_of(plan).filter(func(r: Array) -> bool: return r[2] - r[1] > 2.6 and (q == "mouse door" or int(r[0]) != door))
		if runs.is_empty():
			continue
		var r: Array = runs[(hash(q) + int(plan.seed)) % runs.size()]
		var side := int(r[0])
		var t := lerpf(r[1] + 1.0, r[2] - 1.0, rng.randf())
		match q:
			"mouse door":
				_add(out, 6, _at(half, side, t, 0.19, THICK * 0.5 + 0.05), _wide(side, 0.03, 0.34, 0.26), GLOW, 1.0, 0.8, false, 0.0, 8)
				_add(out, 6, _at(half, side, t, 0.4, THICK * 0.5 + 0.06), _wide(side, 0.07, 0.07, 0.42), colors[3], 0.9, 0.0, false, 0.0, 8)
				for s: float in [-0.17, 0.17]:
					_add(out, 6, _at(half, side, t + s, 0.19, THICK * 0.5 + 0.06), _wide(side, 0.07, 0.38, 0.06), colors[3], 0.9, 0.0, false, 0.0, 8)
			"door to nowhere":
				_add(out, 6, _at(half, side, t, 1.0, THICK * 0.5 + 0.03), _wide(side, 0.05, 1.9, 1.0), colors[3], 0.7, 0.0, false, 0.0, 8)
				_add(out, 6, _at(half, side, t + 0.36, 1.0, THICK * 0.5 + 0.08), Vector3(0.08, 0.08, 0.08), GLOW, 1.0, 0.8, false, 0.0, 8)
				_add(out, 6, _at(half, side, t, 2.02, THICK * 0.5 + 0.05), _wide(side, 0.12, 0.12, 1.3), colors[1], 0.95, 0.0, false, 0.0, 8)
			"stairs to nowhere":
				for i in 4:
					_add(out, 6, _at(half, side, t + i * 0.3 - 0.45, 0.13 * (i + 1), THICK * 0.5 + 0.2), _wide(side, 0.36, 0.26 * (i + 1), 0.3), colors[1], 0.65 + 0.06 * i, 0.0, false, 0.0, 8)


# --- Arches over a carpet ------------------------------------------------------------------

## Where the arches stand: [middle, direction]. In the world.
static func arches(plan: Dictionary) -> Array:
	var out := []
	for a: Array in plan.arches:
		out.append([Vector2(a[0], a[1]), Vector2(a[2], a[3])])
	return out


static func _arcade(out: Array, plan: Dictionary, rng: RandomNumberGenerator) -> void:
	var m: Dictionary = plan.manner
	var colors: Array = m.colors.map(func(c: Variant) -> Color: return Manner.quiet(Color(str(c))))
	var c := area_of(plan).get_center()
	var reach: float = plan.wide * 0.5 + 0.2
	var all := arches(plan)
	for i in all.size():
		var mid: Vector2 = all[i][0] - c
		var way: Vector2 = all[i][1]
		var side := 0 if absf(way.x) > 0.5 else 1 # like a wall that looks along the way
		var across := way.orthogonal()
		var up := 2.5
		if plan.get("line", "") != "": # trees or lamps along the street instead
			for s: float in [-1.0, 1.0]:
				var p := mid + across * s * reach
				if plan.line == "lamps" or i % 2 == 1:
					Garden.lamp_post(out, Vector3(p.x, 0, p.y), colors, i)
				else:
					_add(out, 0, Vector3(p.x, 0.16, p.y), Vector3(0.6, 0.32, 0.6), colors[1], 0.75, 0.0, false, 0.0, i)
					Garden.tree(out, Vector3(p.x, 0.25, p.y), m.get("tree", "round"), 0.78, plan, false, rng, i * 1000)
			continue
		for s: float in [-1.0, 1.0]:
			var p := mid + across * s * reach
			_add(out, 0, Vector3(p.x, 0.12, p.y), Vector3(0.5, 0.24, 0.5), colors[1].darkened(0.2), 0.6, 0.0, false, 0.0, i)
			for k in 4:
				_add(out, 1, Vector3(p.x, 0.24 + (k + 0.5) * (up - 0.24) / 4.0, p.y), Vector3(0.32, (up - 0.24) / 4.0, 0.32), colors[0].lerp(colors[1], 0.3 * (k % 2)), 0.75, 0.0, false, 0.0, i)
			_add(out, 1, Vector3(p.x, up + 0.07, p.y), Vector3(0.48, 0.14, 0.48), colors[1], 0.95, 0.0, false, 0.0, i)
		var n := 12
		for k in n:
			var q := ((k + 0.5) / n - 0.5) * 2.0
			var y := up + 0.14
			match m.opening:
				"arch", "round": y += sqrt(1.0 - q * q * 0.96) * reach * 0.55
				"pointed": y += (1.0 - pow(absf(q), 1.5)) * reach * 0.8
				_: y += 0.16
			var p := mid + across * q * reach
			_add(out, 2, Vector3(p.x, y, p.y), _wide(side, 0.3, 0.34 if m.opening == "square" else 0.3 + absf(q) * 0.3, reach * 2.0 / n + 0.02), colors[2 if k % 2 == 0 else 0], 0.78, 0.0, false, 0.0, i)
		if i % 2 == 0:
			var lamp := up + 0.14 + (0.0 if m.opening == "square" else reach * 0.36)
			_add(out, 6, Vector3(mid.x, lamp, mid.y), Vector3(0.24, 0.28, 0.24), GLOW, 1.0, 1.0, false, 0.0, i)
	if m.roof in ["open", "gable", "barrel", "flat"] and plan.get("line", "") == "": # slats from arch to arch
		for i in all.size() - 1:
			var a: Vector2 = all[i][0] - c
			var b: Vector2 = all[i + 1][0] - c
			var way: Vector2 = (b - a).normalized()
			if absf(way.dot(all[i][1])) < 0.99 or a.distance_to(b) > 5.0:
				continue
			for s: float in [-1.0, 0.0, 1.0]:
				var y := 2.9
				if m.opening != "square":
					y = 2.64 + (reach * (0.55 if m.opening != "pointed" else 0.8) if s == 0.0 else 0.3) + 0.22
				var p := (a + b) * 0.5 + way.orthogonal() * s * reach
				_add(out, 5, Vector3(p.x, y, p.y), Vector3(absf(way.x) * a.distance_to(b) + 0.12, 0.12, absf(way.y) * a.distance_to(b) + 0.12), colors[2], 0.7, 0.0, true, 0.0, i)
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[SIDE] < y[SIDE] if x[SIDE] != y[SIDE] else x[STAGE] < y[STAGE]) # arch by arch


## What stands for a thing: a flat picture of it for a window, and a small figure for over the door.
static func picture(plan: Dictionary, recipe: Dictionary, colors: Array[Color]) -> void:
	var design := Design.from_recipe(recipe)
	if design.problem != "":
		return
	var step := clampi(ceili(maxi(design.size.x, maxi(design.size.y, design.size.z)) / 9.0), 1, 6)
	var cubes := design.coarse(step)
	while cubes.size() > FIGURE and step < 8:
		step += 1
		cubes = design.coarse(step)
	var big := maxf(maxf(design.size.x, design.size.y), design.size.z) * design.cube
	var flat := {}
	plan.figure = []
	for cube: Array in cubes:
		var at: Vector3 = cube[0] / big
		var c := colors[cube[2] % colors.size()].to_html(false)
		plan.figure.append([snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001), c])
		var key := Vector2i(roundi(at.x * 1000.0), roundi(at.y * 1000.0))
		if not flat.has(key) or at.z < flat[key][0]: # its front looks to -z
			flat[key] = [at.z, c]
	plan.dot3 = snappedf(step * design.cube / big, 0.0001)
	plan.dot = plan.dot3
	plan.dots = []
	for key: Vector2i in flat:
		plan.dots.append([key.x / 1000.0, key.y / 1000.0, flat[key][1]])


static func is_sound(p: Variant) -> bool:
	if not p is Dictionary or not p.get("area") is Array or p.area.size() != 4 or not p.area.all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)) or not Manner.is_sound(p.get("manner")):
		return false
	p.quirks = p.quirks.filter(func(q: Variant) -> bool: return q is String) if p.get("quirks") is Array else []
	if not (p.get("seed") is float or p.get("seed") is int):
		return false
	var rows := func(list: Variant, n: int) -> bool: return list is Array and list.all(func(r: Variant) -> bool: return r is Array and r.size() == n and r.all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)))
	if p.get("kind") == "arcade":
		return rows.call(p.get("arches"), 4) and (p.get("wide") is float or p.get("wide") is int) and p.wide > 1.0 and p.wide < 9.0
	if p.get("kind") == "street":
		return Streets.is_sound(p)
	if not rows.call(p.get("openings"), 2) or p.openings.is_empty():
		return false
	if p.has("figure") and not (p.figure is Array and p.figure.size() <= FIGURE and p.get("dots") is Array and p.has_all(["dot", "dot3"])):
		p.erase("figure")
		p.erase("dots")
	if p.get("kind") == "garden":
		return Garden.is_sound(p)
	if p.get("kind") == "mega":
		return Mega.is_sound(p)
	if p.get("kind") == "raised":
		return Raised.is_sound(p)
	if p.get("kind") == "measured":
		return Measured.is_sound(p)
	p.rise = clampi(int(p.rise), 0, 3) if p.get("rise") is float or p.get("rise") is int else 0
	if p.get("kind") != "house" or not SORTS.has(p.get("sort")) or not rows.call(p.get("gaps", []), 3) or p.area[2] < 5.0 or p.area[3] < 5.0 or p.area[2] > 30.0 or p.area[3] > 30.0:
		return false
	if p.has("bent") and not (Grown.is_sound(p.bent) and Grown.can_have(p)):
		p.erase("bent")
	if p.has("front") and not (Front.can_have(p) and Front.is_sound(p.front)):
		p.erase("front")
	var loft: Variant = p.get("loft", {})
	if not loft is Dictionary or (not loft.is_empty() and not (loft.has_all(["side", "stair"]) and int(loft.side) in [0, 1, 2, 3] and int(loft.stair) in [0, 1, 2, 3] and (int(loft.side) + int(loft.stair)) % 2 == 1)):
		return false
	return true
