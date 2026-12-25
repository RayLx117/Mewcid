class_name Raised
extends RefCounted
## Puts any study (see study.gd) up, out of blocks: walls that repeat a bay, courses that close, struts, columns, what stands on what.
## It knows how things hold and line up, and not one building. A plan has "study", "faces" (the side its face looks to) and otherwise what
## every other plan has. Built around the middle with its face to +z, and turned in the end.

const HEAD := 2.3              # below that nobody should have to duck
const CELL := 0.4
const MOST := 7000
const LAST := 6                # so many are remembered, because everybody asks for the same one a few times

static var _known := {}
static var _lock := Mutex.new()


## The masses with their place, in metres of the game: [mass, middle, y, turned around y, leans to]
static func placed(plan: Dictionary) -> Array:
	var s: Dictionary = plan.study
	var room := Vector2(plan.area[2], plan.area[3])
	if int(plan.faces) % 2 == 0:
		room = Vector2(room.y, room.x)
	room -= Vector2.ONE * 1.6
	var out := _spread(s, 1.0, 1.0)
	var box := _box(out)
	var by := minf(room.x / maxf(box.size.x, 0.1), room.y / maxf(box.size.y, 0.1))
	# Low and very wide things get higher than they are, or nobody fits through their arches.
	var body: Dictionary = s.parts[0]
	var level: float = body.h * by / body.levels
	var up := clampf(3.2 / maxf(level, 0.1), 1.0, 1.6) if body.taper > 0.4 else 1.0
	if body.h * by * up > plan.get("tall", 60.0):
		up = plan.get("tall", 60.0) / (body.h * by)
	out = _spread(s, by, by * up)
	box = _box(out)
	for r: Array in out:
		r[1] -= box.get_center()
	return out


static func _box(all: Array) -> Rect2:
	var box := Rect2()
	for r: Array in all:
		var half := Vector2(r[0].w, r[0].d) * 0.5 * maxf(1.0, r[0].taper) + Vector2.ONE * (0.8 if r[0].flare > 0.0 else 0.25)
		if r[0].twist != 0.0 and r[0].n > 2: # its corners swing out
			half = Vector2.ONE * half.length()
		if absf(sin(r[3])) > 0.5:
			half = Vector2(half.y, half.x)
		var one := Rect2(r[1] - half, half * 2.0)
		box = one if not box.has_area() else box.merge(one)
	return box


static func _spread(s: Dictionary, by: float, up: float) -> Array:
	var out := []
	var tops := {}
	var made := {}
	var legs := 0.0
	var plinth := {}
	for p: Dictionary in s.parts:
		if p["is"] == "leg" and s.parts[0].net == 0.0:
			legs = maxf(legs, p.h * up)
		if p.at == "under" and plinth.is_empty():
			plinth = p
	for i in s.parts.size():
		var p: Dictionary = s.parts[i].duplicate()
		p.w = maxf(p.w * by, 0.7)
		p.d = maxf(p.d * by, 0.7)
		p.h = maxf(p.h * up, 0.5)
		var ground: float = minf(plinth.h * up, 1.5) if not plinth.is_empty() else 0.0
		if i == 0:
			made[0] = [p, Vector2.ZERO, ground + legs]
			tops[0] = ground + legs + p.h
			out.append([p, Vector2.ZERO, ground + legs, 0.0, i])
			continue
		var on: Array = made[p.on]
		var under: Dictionary = on[0]
		var c: Vector2 = on[1]
		var y: float = on[2]
		var half := Vector2(under.w, under.d) * 0.5
		if p["is"] == "leg" and s.parts[0].net > 0.0: # its struts are its legs
			made[i] = on
			continue
		if p.at == "under":
			p.h = minf(p.h, 1.5)
			made[i] = [p, Vector2.ZERO, 0.0]
			out.append([p, Vector2.ZERO, 0.0, 0.0, i])
			continue
		if under.get("at", "") == "under":
			y = under.h
		var spots := []
		var n := int(p.count)
		match p.at:
			"top":
				y = on[2] + under.h
				var top := profile(under, 1.0)
				if n == 1:
					spots = [[c, 0.0]]
					var most := Vector2(under.w * top.x, under.d * top.y)
					if p["is"] != "roof" and most.x > 1.0 and not p.taper > 1.0: # nothing hangs over that wouldn't hold
						var much := minf(1.0, minf(most.x * 1.04 / p.w, most.y * 1.04 / p.d))
						if p["is"] != "gable":
							p.w *= much
							p.d *= much
				else:
					for k in n:
						spots.append([c + (Vector2.from_angle(TAU * (k + 0.5) / n) * half * 0.62), 0.0])
			"around":
				y = on[2] + under.h
				for k in n:
					spots.append([c + Vector2.from_angle(TAU * (k + 0.5) / n) * half * (0.78 if under.n != 4 else 1.0), 0.0])
			"corners":
				var into := half - Vector2(p.w, p.d) * (0.5 if p["is"] in ["leg"] or under.get("at", "") == "under" else 0.1)
				if p["is"] == "leg":
					y = ground
					p.h = legs + 0.05
				for k in n:
					var k4 := Vector2([1, -1, -1, 1][k % 4], [1, 1, -1, -1][k % 4])
					spots.append([c + (k4 * into if under.n in [3, 4] and n <= 4 else Vector2.from_angle(TAU * (k + 0.5) / n) * into), 0.0])
			"ends":
				var far: float = half.x * (0.46 if under["is"] == "deck" else 1.0) - (0.0 if under["is"] == "deck" else p.w * 0.35)
				for k in n:
					spots.append([c + Vector2(far * (1.0 - 2.0 * k / maxf(n - 1, 1)), 0.0 if under["is"] == "deck" else half.y - p.d * 0.35), 0.0])
				if n == 1:
					spots = [[c + Vector2(far, 0), 0.0]]
			"front":
				for k in n:
					spots.append([c + Vector2((k - (n - 1) * 0.5) * p.w * 1.1, half.y + p.d * 0.5 - minf(0.4 if under.n != 0 else under.d * 0.06, p.d * 0.4)), 0.0])
			"sides":
				if p["is"] == "stairs":
					var tip := profile(under, 0.97)
					for k in n: # the first one is in front
						var one := p.duplicate()
						var deep := k % 4 < 2
						one.reach = half.y if deep else half.x
						one.run = one.reach * (1.0 - (tip.y if deep else tip.x))
						one.h = under.h
						if under.step > 0.0: # over the edges of all the steps
							one.reach += one.run / under.levels
						one.w = minf(p.w, (under.w if deep else under.d) * 0.36)
						if one.run > one.h * 0.25: # not up a straight wall
							out.append([one, c, y, [PI * 1.5, PI * 0.5, 0.0, PI][k % 4], i])
				else:
					for k in n:
						var way := 1.0 if k % 2 == 0 else -1.0
						spots.append([c + Vector2(way * (half.x + p.w * 0.5 - minf(0.3 + (half.x * 0.1 if under.n == 0 else 0.0), p.w * 0.3)), (k / 2) * p.d * 1.1), 0.0])
			"between":
				y = (p.up * up) if p.up > 0.0 else on[2] + under.h * (1.0 if under["is"] == "deck" else 0.7)
				var two: Array = []
				for r: Array in out:
					if r[0].count == 2 and r[0].at in ["ends", "sides", "front"]:
						two.append(r)
				if two.size() >= 2:
					var a: Array = two[-2]
					var b: Array = two[-1]
					p.w = maxf(absf(a[1].x - b[1].x) - (a[0].w + b[0].w) * 0.5 + 0.3, 1.0)
					p.d = clampf(p.d, 0.9, a[0].d * 0.4)
					p.h = clampf(p.h, 0.4, 1.6)
					y = clampf(y, a[2] + a[0].h * 0.35, a[2] + a[0].h * 0.82)
					n = mini(n, 2)
					for k in n:
						spots.append([(a[1] + b[1]) * 0.5 + Vector2(0, (k - (n - 1) * 0.5) * a[0].d * 0.6), 0.0])
			_: # in the middle of it, and out at the top
				var tall: float = p.h
				y = on[2] + under.h
				p.h = maxf(tall - under.h, tall * 0.4)
				spots = [[c, 0.0]]
		for spot: Array in spots:
			out.append([p, spot[0], y, spot[1], i])
		made[i] = [p, spots[0][0] if not spots.is_empty() else c, y]
	return out


## What nobody told him he does himself, the way he builds everything: a wall wants a rhythm, a tower wants a top.
static func finished(study: Dictionary, manner: Dictionary) -> Dictionary:
	var out := study.duplicate(true)
	var arch: float = {"arch": 0.5, "pointed": 0.95, "round": 0.5}.get(manner.opening, 0.0)
	for i in out.parts.size():
		var p: Dictionary = out.parts[i]
		var stands: bool = p.taper >= 0.45 and p.net == 0.0 and not p["is"] in ["platform", "stairs", "span", "leg", "gable", "roof", "dome"]
		if not stands:
			continue
		if p.levels == 1 and p.free == 0.0 and p["is"] in ["body", "tower", "wing", "part"]:
			var whole: float = out.parts[0].w
			p.levels = clampi(roundi(p.h / maxf(whole * 0.17, 3.6)), 1, 7)
		if p.hole.is_empty() and p.get("blank", 0.0) == 0.0:
			var other: Array = out.parts[0].hole
			p.hole = other.duplicate() if not other.is_empty() else [0.4 if p["is"] != "turret" else 0.3, 0.68, arch]
			if p["is"] == "turret":
				p["from"] = p.levels
	return out


# --- Its outline ------------------------------------------------------------------------------------------------------

## How wide it still is at t of its height, across and deep.
static func profile(m: Dictionary, t: float) -> Vector2:
	var c := 1.0 - t
	if m.step > 0.0 and m.levels > 1:
		c = 1.0 - floorf(t * m.levels * 0.9999) / m.levels
	elif m.bow > 1.05: # an onion
		c = 1.0 + (m.bow - 1.0) * 0.55 * sin(t / 0.34 * PI * 0.5) if t < 0.34 else (1.0 + (m.bow - 1.0) * 0.55) * pow(maxf(cos((t - 0.34) / 0.66 * PI * 0.5), 0.0), 1.25)
	elif m.bow > 0.0:
		c = lerpf(1.0 - t, sqrt(maxf(1.0 - t * t, 0.0)), minf(m.bow, 1.0))
	elif m.bow < 0.0:
		c = pow(maxf(1.0 - t, 0.0), 1.0 - 2.4 * m.bow)
	var f: float = m.taper + (1.0 - m.taper) * c
	return Vector2(lerpf(f, 1.0, 0.0 if m.get("deep", false) else m.ridge), lerpf(f, 1.0, m.ridge if m.get("deep", false) else 0.0))


## Its corners at that height, k pieces if it's round.
static func outline(m: Dictionary, t: float, k: int, more := 0.0) -> PackedVector2Array:
	var f := profile(m, t)
	var half := Vector2(maxf(m.w * 0.5 * f.x + more, 0.02), maxf(m.d * 0.5 * f.y + more, 0.02))
	var out := PackedVector2Array()
	var turn: float = m.twist * TAU * t if m.n > 2 else 0.0
	if m.n == 4:
		out = [Vector2(half.x, -half.y), half, Vector2(-half.x, half.y), -half]
	else:
		var n: int = k if m.n < 3 else m.n
		var off := 0.0 if m.n < 3 else PI * 0.5 - PI / n # a flat side in front
		var far := Vector2.ZERO
		for i in n:
			out.append(Vector2.from_angle(TAU * i / n + off))
			far = far.max(out[i].abs())
		for i in n: # as wide and deep as it's meant to be, not a finger more
			out[i] = out[i] * half / (Vector2.ONE if m.n < 3 else far)
	if turn != 0.0:
		for i in out.size():
			out[i] = out[i].rotated(turn)
	return out


static func _segments(m: Dictionary, long := 1.3, most := 40) -> int:
	var around: float = PI * (m.w + m.d) * 0.5
	return clampi(roundi(around / long / 4.0) * 4, 8, most)


# --- One block ----------------------------------------------------------------------------------------------------------

## A piece of wall from a to b, seen from outside: how far its face stands out, how thick it is behind that.
static func _slab(out: Array, stage: int, a: Vector2, b: Vector2, from: float, to: float, thick: float, off: float, color: Color, shade := 0.75, lamp := 0.0) -> void:
	var d := b - a
	if d.length() < 0.03 or to - from < 0.02:
		return
	var way := d.normalized()
	var face := Vector2(way.y, -way.x)
	if face.dot(a + b) < 0.0 and (a + b).length() > 0.05:
		face = -face
	var mid := (a + b) * 0.5 + face * (off - thick * 0.5)
	Grown._put(out, stage, Vector3(mid.x, (from + to) * 0.5, mid.y), Vector3(d.length(), to - from, thick), Basis(Vector3(way.x, 0, way.y), Vector3.UP, Vector3(way.x, 0, way.y).cross(Vector3.UP)), color, shade, lamp)


static func _box_at(out: Array, stage: int, at: Vector3, size: Vector3, color: Color, turn := 0.0, shade := 0.75, lamp := 0.0) -> void:
	Grown._put(out, stage, at, size, Basis(Vector3.UP, turn), color, shade, lamp)


static func _bar(out: Array, stage: int, a: Vector3, b: Vector3, thick: float, color: Color, shade := 0.8) -> void:
	var d := b - a
	if d.length() < 0.05:
		return
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	Grown._put(out, stage, (a + b) * 0.5, Vector3(thick, d.length() + thick * 0.6, thick), Basis(x, y, x.cross(y)), color, shade)


static func _column(out: Array, at: Vector2, from: float, to: float, r: float, color: Color, trim: Color, turn := 0.0) -> void:
	var foot := minf(r * 0.7, 0.3)
	_box_at(out, 1, Vector3(at.x, from + foot * 0.5, at.y), Vector3(r * 2.7, foot, r * 2.7), trim, turn)
	_box_at(out, 1, Vector3(at.x, (from + to) * 0.5, at.y), Vector3(r * 1.85, to - from - foot * 2.0, r * 1.85), color, turn, 0.8)
	if r > 0.26:
		_box_at(out, 1, Vector3(at.x, (from + to) * 0.5, at.y), Vector3(r * 1.85, to - from - foot * 2.0, r * 1.85), color, turn + PI * 0.25, 0.74)
	_box_at(out, 1, Vector3(at.x, to - foot * 0.5, at.y), Vector3(r * 2.7, foot, r * 2.7), trim, turn)


# --- All of it ------------------------------------------------------------------------------------------------------------

static func _key(plan: Dictionary) -> int:
	return hash([plan.study, plan.area[2], plan.area[3], plan.faces, plan.openings, plan.seed, plan.get("tall", 0.0)])


static func blocks(plan: Dictionary) -> Array:
	var key := _key(plan)
	_lock.lock()
	var had: Array = _known.get(key, [])
	_lock.unlock()
	if not had.is_empty():
		return had[0].duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.seed)
	var out := []
	var colors := _colors(plan)
	var doors := _doors(plan)
	var s: Dictionary = plan.study
	var all := placed(plan)
	for r: Array in all:
		var m: Dictionary = r[0]
		var mine := []
		var c := colors.duplicate()
		if m.tint != "" and r[4] > 0:
			c[0] = Manner.quiet(Color(m.tint))
		m.crowned = all.any(func(q: Array) -> bool: return q[4] > 0 and int(q[0].on) == r[4] and q[0].at == "top" and q[0]["is"] in ["roof", "gable"])
		if m["is"] == "gable" and s.parts[m.on]["is"] == "porch":
			m.deep = true
		var ways := doors if r[4] == 0 else []
		if s.parts.any(func(q: Dictionary) -> bool: return q["is"] == "stairs" and q.on == 0): # up there, not in there
			ways = []
		_mass(mine, m, c, ways, rng)
		var lean: float = s.parts[0].lean if s.parts[0].lean > 0.0 else 0.0
		var turned := Basis(Vector3.UP, r[3])
		for k: Array in mine:
			k[Blueprint.AT] = turned * k[Blueprint.AT] + Vector3(r[1].x, r[2], r[1].y)
			k[Mega.BASIS] = turned * k[Mega.BASIS]
			if lean > 0.0 and m.at != "under":
				var tip := Basis(Vector3.BACK, -deg_to_rad(lean))
				k[Blueprint.AT] = tip * k[Blueprint.AT]
				k[Mega.BASIS] = tip * k[Mega.BASIS]
		out.append_array(mine)
	var way := Basis(Vector3.UP, [PI * 0.5, 0.0, -PI * 0.5, PI][int(plan.faces)])
	for k: Array in out:
		k[Blueprint.AT] = way * k[Blueprint.AT]
		k[Mega.BASIS] = way * k[Mega.BASIS]
	if out.size() > MOST:
		out.resize(MOST)
	var row := [out, _cells(out)]
	_lock.lock()
	if _known.size() >= LAST:
		_known.erase(_known.keys()[0])
	_known[key] = row
	_lock.unlock()
	return out.duplicate()


static func _colors(plan: Dictionary) -> Array:
	var from: Array = plan.study.colors if plan.study.colors.size() == 4 else plan.manner.colors
	return from.map(func(c: Variant) -> Color: return Manner.quiet(Color(str(c))))


## Which of its sides one can go in at, seen with its face to +z.
static func _doors(plan: Dictionary) -> Array:
	var out := []
	for o: Array in plan.openings:
		var side := Blueprint.side_of(Blueprint.area_of(plan), Vector2(o[0], o[1]))
		var here := posmod(side - int(plan.faces) + 1, 4)
		if not out.has(here):
			out.append(here)
	return out


static func _is_way(doors: Array, p: Vector2, wide := 1.0) -> bool:
	return doors.any(func(s: int) -> bool: return Blueprint.out_of(s).dot(p) > 0.0 and absf(Blueprint.along(s).dot(p)) < wide)


static func _mass(out: Array, m: Dictionary, c: Array, doors: Array, rng: RandomNumberGenerator) -> void:
	if m["is"] == "stairs":
		_stairs(out, m, c)
	elif m["is"] == "span":
		_span(out, m, c)
	elif m.at == "under":
		_platform(out, m, c)
	elif m.net > 0.0 and m.h > m.w * 0.6:
		_net(out, m, c)
	elif m.taper < 0.45:
		_closing(out, m, c, doors)
	else:
		_shell(out, m, c, doors, rng)


# --- Walls that repeat something --------------------------------------------------------------------------------------------

static func _shell(out: Array, m: Dictionary, c: Array, doors: Array, rng: RandomNumberGenerator) -> void:
	var levels := int(m.levels)
	while levels > 1 and m.h / levels < 2.0: # floors nobody would fit in
		levels -= 1
	var tall: float = m.h / levels
	var rich: bool = not m.hole.is_empty()
	var free: bool = m.free > 0.0
	var around: float = PI * (m.w + m.d) * 0.5 if m.n < 3 else (m.w + m.d) * 2.0
	var least: float = clampf(tall * 0.62, 1.1 if m.w < 6.0 else 2.1, 5.0)
	var bays: int = int(m.bays) if m.bays > 0 else roundi(around / clampf(tall * 0.85, least, 6.0))
	bays = clampi(bays, 4, maxi(int(around / least), 4))
	if m.n < 3:
		bays = maxi(roundi(bays / 4.0) * 4, 8)
	var open: bool = m.hollow > 0.0 or m["is"] == "deck" or m.piers > 0.0 and rich and m.hole[2] > 0.0
	var thick := clampf(m.w * 0.03, 0.3, 0.8)
	var spiral: float = tall / bays if m.twist != 0.0 and m.n < 3 else 0.0
	var cut := maxf(0.16, minf(tall * 0.09, 0.4))
	var inner := 0.0
	if free:
		inner = minf(clampf(around / bays, 1.6, 3.0), minf(m.w, m.d) * 0.3)
	for l in levels:
		var t := (l + 0.5) / levels
		var y0 := l * tall
		var y1 := y0 + tall
		var line := outline(m, t, bays)
		var closed: bool = l < int(m.get("from", 0))
		if free and l == 0:
			_colonnade(out, m, line, bays, y0, y1 - cut * 2.2, c)
			for i in line.size():
				_slab(out, 2, line[i], line[(i + 1) % line.size()], y1 - cut * 2.2, y1, 0.7, 0.12, c[0], 0.8)
				_slab(out, 6, line[i], line[(i + 1) % line.size()], y1 - cut, y1, 0.9, 0.3, c[2], 0.85)
			if m["is"] == "porch" or minf(m.w, m.d) - inner * 2.0 < 2.4:
				continue
			line = outline(m, t, bays, -inner)
		var luck := rng.randf_range(-0.03, 0.03)
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			var long := a.distance_to(b)
			var per := 1
			if m.n >= 3:
				per = maxi(roundi(bays * long / (around if not free else maxf(around - inner * 8.0, 4.0))), 1)
				if per % 2 == 1 and l == 0 and _is_way(doors, (a + b) * 0.5, 0.4) and long / per < 2.6 and not free:
					per += 1
			var way := (b - a) / long
			var bay := long / per
			var lift := spiral * i
			for k in per:
				var from := a + way * bay * k
				_bay(out, m, c, from, from + way * bay, y0 + lift, y1 + lift, l, thick, open, closed or not rich, doors if l == 0 else [], cut, luck, rng)
			# What runs all around keeps it together.
			_slab(out, 6, a, b, y1 + lift - cut, y1 + lift, thick + 0.1, 0.12 + 0.1 * m.piers, c[2] if l == levels - 1 else c[1].lerp(c[0], 0.55), 0.86)
			if l == 0 and not _is_way(doors, (a + b) * 0.5, bay + 0.2) and per == 1:
				_slab(out, 0, a, b, 0.0, 0.3, thick + 0.1, 0.12, c[1], 0.65)
		if l < levels - 1 and spiral == 0.0: # where the next floor stands further in or out, something closes the gap
			var next := outline(m, (l + 1.5) / levels, bays)
			var gap := 0.0
			for i in line.size():
				gap = maxf(gap, line[i].distance_to(next[i]))
			if gap > thick * 0.6:
				var wide: PackedVector2Array = line if line[0].length() > next[0].length() else next
				for i in wide.size():
					_slab(out, 5, wide[i], wide[(i + 1) % wide.size()], y1 - cut * 0.7, y1 - 0.03, gap + thick, -0.04, c[1].lerp(c[0], 0.5), 0.72)
		if m.flare > 0.0 and (l < levels - 1 or not m.get("crowned", false)):
			_skirt(out, m, (l + 1.0) / levels, bays, y1, clampf(tall * 0.42, 0.6, 1.8), c)
	var last := outline(m, 1.0 - 0.5 / levels, bays)
	if m.hollow > 0.0:
		_middle(out, m, c, bays, levels, tall, doors)
	else:
		_cap(out, last, m.h - 0.12, 0.2, c[1].lerp(c[0], 0.4))
	if m.teeth > 0.0:
		_teeth(out, last, m.h, c)
	elif m.hollow == 0.0 and not m.get("crowned", false) and m["is"] in ["body", "wing"]: # a low edge around a flat roof
		for i in last.size():
			_slab(out, 6, last[i], last[(i + 1) % last.size()], m.h, m.h + 0.45, 0.25, 0.02, c[0], 0.8)


## One piece of the rhythm, from the middle of one pier to the middle of the next.
static func _bay(out: Array, m: Dictionary, c: Array, a: Vector2, b: Vector2, y0: float, y1: float, l: int, thick: float, open: bool, blank: bool, doors: Array, cut: float, luck: float, rng: RandomNumberGenerator) -> void:
	var way := (b - a).normalized()
	var bay := a.distance_to(b)
	var wall: Color = c[0].lightened(maxf(luck, 0.0)).darkened(maxf(-luck, 0.0))
	var mid := (a + b) * 0.5
	var top := y1 - cut
	var tall := top - y0
	var here := _is_way(doors, mid, bay * 0.5 + 0.05) or _is_way(doors, a, 0.1) or _is_way(doors, b, 0.1)
	if blank and not here:
		_slab(out, 2, a, b, y0, top, thick, 0.0, wall, 0.75 + luck)
		return
	var hole: Array = m.hole if not blank and not m.hole.is_empty() else [0.5, 0.78, 0.0]
	var w: float = bay * hole[0]
	var h: float = tall * hole[1]
	var sill: float = 0.0 if open or here else (tall - h) * 0.55
	if here:
		w = minf(maxf(w, 1.9), bay * 0.9)
		h = minf(maxf(h, HEAD + 0.1), tall - 0.05)
	if l == 0 and open:
		h = minf(maxf(h, HEAD), tall - 0.05)
	h = minf(h, tall - sill)
	var side := (bay - w) * 0.5
	var gone := [_is_way(doors, a, 0.1), _is_way(doors, b, 0.1)] # a pier would stand in the middle of the door
	for e in 2:
		if gone[e]:
			_slab(out, 2, a if e == 0 else b - way * side, a + way * side if e == 0 else b, y0 + sill + h, top, thick, 0.0, wall, 0.75 + luck)
			continue
		var p := a if e == 0 else b - way * side
		_slab(out, 2, p, p + way * side, y0, top, thick, 0.0, wall, 0.75 + luck)
	if sill > 0.05:
		_slab(out, 2, a + way * side, b - way * side, y0, y0 + sill, thick, 0.0, wall, 0.72)
		_slab(out, 6, a + way * (side - 0.06), b - way * (side - 0.06), y0 + sill - 0.08, y0 + sill + 0.04, thick, 0.1, c[2], 0.85)
	_slab(out, 2, a + way * side, b - way * side, y0 + sill + h, top, thick, 0.0, wall, 0.78)
	# The round or the point of it, in steps.
	if hole[2] > 0.0 and h > 0.9:
		var rise := minf(w * (0.5 if hole[2] <= 0.6 else 0.85) * minf(hole[2] * 2.0, 1.0), h * 0.6)
		var steps := 4 if w > 2.0 else 3
		for i in steps:
			var u0 := float(i) / steps
			var u := (i + 0.5) / steps
			var wide := sqrt(maxf(1.0 - u * u, 0.0)) if hole[2] <= 0.6 else 1.0 - pow(u, 1.6)
			var into := (1.0 - wide) * w * 0.5
			var y := y0 + sill + h - rise + rise * u0
			for e in 2:
				if gone[e] or into < 0.03:
					continue
				var p := a + way * side if e == 0 else b - way * (side + into)
				_slab(out, 3, p, p + way * into, y, y + rise / steps + 0.01, thick * 0.9, -0.02, wall, 0.7)
	if not open and not here:
		var lit := rng.randf() < 0.22
		_slab(out, 3, a + way * (side - 0.02), b - way * (side - 0.02), y0 + sill, y0 + sill + h, 0.08, -thick * 0.6, Blueprint.GLOW if lit else Color("3d4a60"), 0.7, 0.45 if lit else 0.0)
	if m.piers > 0.0 and not gone[0]:
		var r: float = clampf((bay - w) * 0.34, 0.12, 0.42) * (0.6 + 0.4 * m.piers)
		var half: Vector2 = way * r
		_slab(out, 4, a - half, a + half, y0 + 0.25, top - 0.2, 0.3, r * 0.9, c[2].lerp(c[0], 0.3), 0.85)
		_slab(out, 4, a - half * 1.35, a + half * 1.35, top - 0.2, top, 0.3, r * 0.9 + 0.08, c[2], 0.85)
		_slab(out, 4, a - half * 1.35, a + half * 1.35, y0, y0 + 0.25, 0.3, r * 0.9 + 0.08, c[2], 0.8)


static func _colonnade(out: Array, m: Dictionary, line: PackedVector2Array, bays: int, y0: float, y1: float, c: Array) -> void:
	var around := 0.0
	for i in line.size():
		around += line[i].distance_to(line[(i + 1) % line.size()])
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var long := a.distance_to(b)
		var per := 1
		if m.n >= 3:
			var gaps: int = maxi(roundi(bays * long / around), 1)
			if m.get("front", 0) > 1 and (absf((b - a).normalized().y) > 0.9 if m["is"] == "body" and m.w > m.d else absf((b - a).normalized().x) > 0.9):
				gaps = int(m.front) - 1
			per = clampi(gaps, 1, maxi(int(long / 1.9), 1))
		if m["is"] == "porch" and (a.y + b.y) * 0.5 < -m.d * 0.4: # that's where the house is
			continue
		var r := clampf(minf(long / per * 0.17, (y1 - y0) * 0.075), 0.13, 0.75)
		for k in per + int(m["is"] == "porch" and i == line.size() - 1):
			var p := a + (b - a) * k / per
			p -= p.normalized() * r
			_column(out, p, y0, y1, r, c[0].lightened(0.06), c[2], 0.0 if m.n >= 3 else -p.angle())


## A roof between two floors, or the edge of the last one: it goes out and down.
static func _skirt(out: Array, m: Dictionary, t: float, bays: int, y: float, much: float, c: Array) -> void:
	for i in 3:
		var line := outline(m, minf(t, 0.999), bays, much * (1.0 - i * 0.33))
		for k in line.size():
			_slab(out, 5, line[k], line[(k + 1) % line.size()], y - 0.1 + i * 0.17, y + 0.09 + i * 0.17, much * 0.6 + 0.3, 0.0, c[3].lerp(c[1], 0.35 + 0.12 * i), 0.7)


static func _teeth(out: Array, line: PackedVector2Array, y: float, c: Array) -> void:
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var long := a.distance_to(b)
		_slab(out, 6, a, b, y, y + 0.35, 0.35, 0.1, c[0], 0.75)
		var n := maxi(roundi(long / 1.3), 1)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var half := (b - a) / long * minf(long / n * 0.28, 0.4)
			_slab(out, 6, p - half, p + half, y + 0.35, y + 0.95, 0.35, 0.1, c[0], 0.82)


## A flat lid over anything that isn't hollow: strips, each as long as the shape is there.
static func _cap(out: Array, line: PackedVector2Array, y: float, thick: float, color: Color) -> void:
	var low := INF
	var high := -INF
	for p in line:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	var n := clampi(roundi((high - low) / 0.9), 1, 40) if line.size() != 4 or absf(line[0].x - line[1].x) > 0.1 else 1
	var deep := (high - low) / n
	for i in n:
		var z := low + (i + 0.5) * deep
		var from := INF
		var to := -INF
		for k in line.size():
			var a := line[k]
			var b := line[(k + 1) % line.size()]
			if (a.y - z) * (b.y - z) <= 0.0 and absf(a.y - b.y) > 0.001:
				var x := lerpf(a.x, b.x, (z - a.y) / (b.y - a.y))
				from = minf(from, x)
				to = maxf(to, x)
		if to - from > 0.1:
			_box_at(out, 5, Vector3((from + to) * 0.5, y, z), Vector3(to - from - 0.1, thick, deep + 0.005), color)


## Open in the middle: people on steps all around, or a yard with a wall of its own.
static func _middle(out: Array, m: Dictionary, c: Array, bays: int, levels: int, tall: float, doors: Array) -> void:
	var wide := minf(m.w, m.d) * 0.5
	var from: float = wide * m.hollow
	var ring: float = wide - from
	if ring < 1.2:
		return
	var k := maxi(bays, 12) if m.n < 3 else 0
	if k > 36:
		k = int(k / 2.0)
	if m.seats > 0.0:
		var rows := clampi(roundi(ring / 0.95), 3, 12)
		var high: float = m.h * 0.8
		for r in rows:
			var u := (r + 1.0) / rows
			var y := lerpf(1.0, high, pow(u, 1.12))
			var y0 := lerpf(0.0, high, pow(u - 1.0 / rows, 1.12)) if r > 0 else 0.0
			var line := outline(m, 0.0, k, -ring * (1.0 - u))
			for i in line.size():
				var a := line[i]
				var b := line[(i + 1) % line.size()]
				var bits := maxi(int(a.distance_to(b) / 3.0), 1) if m.n >= 3 else 1
				for j in bits:
					var p := a.lerp(b, float(j) / bits)
					var q := a.lerp(b, (j + 1.0) / bits)
					if y0 < HEAD + 0.3 and (_is_way(doors, (p + q) * 0.5, 1.5) or _is_way(doors, p, 0.9) or _is_way(doors, q, 0.9)):
						if y > HEAD + 0.5:
							_slab(out, 4, p, q, HEAD + 0.3, y, ring / rows + 0.1, 0.0, c[1].lerp(c[0], 0.6), 0.8)
						continue
					_slab(out, 4, p, q, maxf(y0 - 0.2, 0.0), y, ring / rows + 0.1, 0.0, c[1].lerp(c[0], 0.45 + 0.25 * (r % 2)), 0.72 + 0.1 * u)
		return
	var inside := m.duplicate()
	inside.w = m.w - ring * 2.0
	inside.d = m.d - ring * 2.0
	for l in levels:
		var line := outline(inside, 0.0, k)
		var top := outline(m, (l + 0.5) / levels, k, -ring * 0.5)
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			var n := maxi(roundi(a.distance_to(b) / 2.6), 1)
			for j in n + 1:
				if j < n or m.n >= 3:
					var p := a.lerp(b, float(j) / n)
					if l > 0 or not _is_way(doors, p, 1.0):
						_box_at(out, 1, Vector3(p.x, (l + 0.5) * tall - 0.1, p.y), Vector3(0.4, tall - 0.2, 0.4), c[2], -p.angle())
			_slab(out, 6, a, b, (l + 1) * tall - 0.3, (l + 1) * tall, 0.5, 0.0, c[1], 0.8)
			_slab(out, 5, top[i], top[(i + 1) % top.size()], (l + 1) * tall - 0.2, (l + 1) * tall - 0.02, ring, ring * 0.5 - 0.1, c[1].lerp(c[0], 0.5), 0.7)


# --- What closes on its way up ------------------------------------------------------------------------------------------------

static func _closing(out: Array, m: Dictionary, c: Array, doors: Array) -> void:
	var steps: bool = m.step > 0.0 and m.levels > 1
	var rows: int = clampi(int(m.levels), 2, 24) if steps else clampi(roundi(m.h / clampf(m.h / 14.0, 0.22, 0.62)), 5, 44)
	var k := _segments(m, 1.25, 32)
	var tall: float = m.h / rows
	var roof: bool = m["is"] in ["roof", "gable", "dome", "spire", "cone"]
	var base: Color = c[0] if m.tint != "" or m["is"] in ["body", "part"] else (c[3].lerp(c[0], 0.25) if roof else c[0])
	if m["is"] == "gable":
		base = c[0]
	if m["is"] == "dome" and m.hole.size() == 3 and m.h > 3.0: # windows around its foot
		var drum := Study.mass(m.merged({"taper": 1.0, "bow": 0.0, "is": "lantern", "h": m.h * 0.28, "levels": 1, "tint": ""}, true))
		_shell(out, drum, c, [], RandomNumberGenerator.new())
		var rest := m.duplicate()
		rest.hole = []
		rest.h = m.h * 0.8
		var over := []
		_closing(over, rest, c, [])
		for b: Array in over:
			b[Blueprint.AT].y += m.h * 0.28
		out.append_array(over)
		return
	for r in rows:
		var t := float(r) / rows
		var line := outline(m, t + (0.0 if steps else 0.35 / rows), k)
		var next := outline(m, minf((r + 1.35) / rows, 1.0), k)
		var gap := 0.0
		for i in line.size():
			gap = maxf(gap, line[i].distance_to(next[i]))
		if m.get("eye", 0.0) > 0.0 and t > 0.9:
			break
		var y := r * tall
		if absf(line[0].x) + absf(line[0].y) < 0.25 and line.size() > 2:
			_box_at(out, 5, Vector3(0, y + tall * 0.5, 0), Vector3(0.3, tall, 0.3), c[2])
			continue
		var color := base.lerp(c[1], 0.12 * (r % 2)) if not roof else base.darkened(0.05 * (r % 2))
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			var long := a.distance_to(b)
			var bits := maxi(roundi(long / 5.0), 1) if long > 7.0 else 1
			var shade := 0.74 + 0.05 * ((r + i) % 2)
			for j in bits:
				var p := a.lerp(b, float(j) / bits)
				var q := a.lerp(b, (j + 1.0) / bits)
				if y < HEAD + 0.4 and _is_way(doors, (p + q) * 0.5, long / bits * 0.5 + 1.4):
					for e in 2: # left and right of the way in
						var x := (p if e == 0 else q)
						var side := Blueprint.along(0 if absf((p + q).x) > absf((p + q).y) else 1).abs()
						var away: float = absf(x.dot(side))
						if away > 1.4:
							_slab(out, 2, x, x.lerp(q if e == 0 else p, (away - 1.4) / maxf(p.distance_to(q), 0.01)), y, y + tall, gap + 0.35, 0.0, color, shade)
					continue
				_slab(out, 5 if roof else 2, p, q, y, y + tall + 0.01, gap + 0.35, 0.0, color, shade)
			if steps:
				_slab(out, 6, a, b, y + tall - minf(tall * 0.2, 0.25), y + tall + 0.02, 0.4, 0.09, c[2], 0.85)
			elif roof and r == 0 and m["is"] != "dome":
				_slab(out, 6, a, b, y - 0.12, y + 0.12, 0.6, 0.3 + 0.5 * m.flare, c[2], 0.82)
	var last := outline(m, 0.999, k)
	if absf(last[0].x) > 0.6:
		_cap(out, last, m.h - 0.1, 0.2, c[1])
	elif m["is"] in ["dome", "spire", "cone"] or m.bow > 1.0:
		_box_at(out, 6, Vector3(0, m.h + m.w * 0.07, 0), Vector3(m.w * 0.022 + 0.06, m.w * 0.16, m.w * 0.022 + 0.06), c[2], 0.0, 0.9)
		_box_at(out, 6, Vector3(0, m.h + m.w * 0.05, 0), Vector3.ONE * (m.w * 0.05 + 0.08), c[2], PI * 0.25, 0.9)
	for s: int in doors: # a frame, so one sees where it goes in
		var o := Blueprint.out_of(s) * Vector2(m.w, m.d) * 0.5
		var side := Blueprint.along(s)
		for e: float in [-1.0, 1.0]:
			_slab(out, 3, o + side * e * 1.7 - side * 0.3, o + side * e * 1.7 + side * 0.3, 0.0, HEAD + 0.5, 1.6, 0.25, c[2], 0.85)
		_slab(out, 3, o - side * 2.2, o + side * 2.2, HEAD + 0.5, HEAD + 1.0, 1.9, 0.35, c[2], 0.85)


# --- Struts ----------------------------------------------------------------------------------------------------------------------

static func _net(out: Array, m: Dictionary, c: Array) -> void:
	var rows := clampi(roundi(m.h / maxf(m.w * 0.22, 1.6)), 6, 13)
	var n: int = maxi(m.n, 4) if m.n > 0 else 8
	var fat := clampf(m.w * 0.018, 0.13, 0.5)
	var splits: bool = m.taper < 0.5 or m.free > 0.0
	var decks := []
	for l in int(m.levels):
		decks.append(roundi(rows * [0.2, 0.42, 0.85, 0.65, 0.95, 0.3, 0.75][l % 7]) if m.levels > 1 else rows)
	var at := func(face: int, u: float, r: int) -> Vector3: # u from -1 to 1 along that face
		var line := outline(m, pow(float(r) / rows, 1.12), n)
		var p := line[face].lerp(line[(face + 1) % line.size()], (u + 1.0) * 0.5)
		return Vector3(p.x, pow(float(r) / rows, 1.12) * m.h, p.y)
	var sides := outline(m, 0.0, n).size()
	for f in sides:
		for r in rows:
			var q0 := lerpf(0.42, 1.0, clampf(float(r) / rows / 0.4, 0.0, 1.0)) if splits else 1.0 # how much of the side its two legs take
			var q1 := lerpf(0.42, 1.0, clampf(float(r + 1) / rows / 0.4, 0.0, 1.0)) if splits else 1.0
			var thin := fat * lerpf(1.0, 0.5, float(r) / rows)
			_bar(out, 1, at.call(f, -1.0, r), at.call(f, -1.0, r + 1), thin * 1.5, c[0], 0.72)
			var color: Color = c[0].lerp(c[2], 0.25 * float(r) / rows)
			if q0 >= 0.99:
				_bar(out, 2, at.call(f, -1.0, r), at.call(f, 1.0, r + 1), thin * 0.7, color)
				_bar(out, 2, at.call(f, 1.0, r), at.call(f, -1.0, r + 1), thin * 0.7, color)
				_bar(out, 2, at.call(f, -1.0, r + 1), at.call(f, 1.0, r + 1), thin * 0.8, color)
				continue
			for e: float in [-1.0, 1.0]:
				_bar(out, 1, at.call(f, e * (1.0 - q0), r), at.call(f, e * (1.0 - q1), r + 1), thin * 1.2, c[0], 0.74)
				_bar(out, 2, at.call(f, e, r), at.call(f, e * (1.0 - q1), r + 1), thin * 0.7, color)
				_bar(out, 2, at.call(f, e * (1.0 - q0), r), at.call(f, e, r + 1), thin * 0.7, color)
				_bar(out, 2, at.call(f, e, r + 1), at.call(f, e * (1.0 - q1), r + 1), thin * 0.8, color)
		if splits: # an arch from one leg to the other
			var top: Vector3 = at.call(f, 0.0, maxi(decks.min(), 1))
			var before := Vector3.INF
			for i in 13:
				var u := i / 6.0 - 1.0
				var high: float = top.y * 0.96 * sqrt(maxf(1.0 - u * u * 0.98, 0.0))
				var t := pow(clampf(high / m.h, 0.0, 1.0), 1.0 / 1.12)
				var line := outline(m, clampf(high / m.h, 0.0, 1.0), n)
				var p := line[f].lerp(line[(f + 1) % line.size()], (u * 0.62 + 1.0) * 0.5)
				var here := Vector3(p.x, high, p.y)
				if before.is_finite():
					_bar(out, 3, before, here, fat * 0.9, c[2])
				before = here
	for r: int in decks:
		if r <= 0 or r > rows:
			continue
		var y: float = pow(float(r) / rows, 1.12) * m.h
		var line := outline(m, y / m.h, n, 0.25 + fat)
		for i in line.size():
			_slab(out, 4, line[i], line[(i + 1) % line.size()], y - 0.15, y + maxf(fat, 0.25), minf(line[i].length() * 0.5, 2.2), 0.1, c[1], 0.8)
			_slab(out, 6, line[i], line[(i + 1) % line.size()], y + maxf(fat, 0.25) + 0.35, y + maxf(fat, 0.25) + 0.45, 0.1, 0.1, c[2], 0.85)


# --- The small ones ----------------------------------------------------------------------------------------------------------------

## Up along what it leans on. m.h is how high, the mass it belongs to gave it its slope.
static func _stairs(out: Array, m: Dictionary, c: Array) -> void:
	var run: float = m.get("run", 0.0)
	var from: float = m.get("reach", m.d)
	var n := clampi(roundi(m.h / 0.32), 4, 40)
	for i in n:
		var u := (i + 0.5) / n
		var x := lerpf(from + 0.9, from - run + 0.3, u)
		_box_at(out, 4, Vector3(x - 0.45, (i + 1.0) * m.h / n * 0.5, 0), Vector3(run / n + 0.95, (i + 1.0) * m.h / n, m.w * 0.72), c[1].lerp(c[0], 0.4 + 0.2 * (i % 2)))
	for e: float in [-1.0, 1.0]:
		_bar(out, 6, Vector3(from + 0.9, 0.2, e * m.w * 0.42), Vector3(from - run + 0.3, m.h + 0.2, e * m.w * 0.42), 0.55, c[2])


static func _span(out: Array, m: Dictionary, c: Array) -> void:
	_box_at(out, 4, Vector3.ZERO, Vector3(m.w, 0.3, m.d), c[1])
	for e: float in [-1.0, 1.0]:
		_box_at(out, 6, Vector3(0, 1.0, e * m.d * 0.5), Vector3(m.w, 0.14, 0.14), c[0])
		var n := maxi(roundi(m.w / 1.2), 2)
		for i in n:
			var a := Vector3(-m.w * 0.5 + m.w * i / n, 0.1 if i % 2 == 0 else 1.0, e * m.d * 0.5)
			var b := Vector3(-m.w * 0.5 + m.w * (i + 1) / n, 1.0 if i % 2 == 0 else 0.1, e * m.d * 0.5)
			_bar(out, 6, a, b, 0.09, c[2])


const RISE := 0.26

static func _platform(out: Array, m: Dictionary, c: Array) -> void:
	var n := maxi(roundi(m.h / RISE), 1)
	var k := _segments(m, 1.6, 40)
	for i in n:
		var line := outline(m.merged({"taper": 1.0, "step": 0.0}, true), 0.0, k, -i * 0.34)
		for j in line.size():
			_slab(out, 0, line[j], line[(j + 1) % line.size()], i * m.h / n, (i + 1) * m.h / n, 0.6, 0.0, c[1].lerp(c[2], 0.2 * (i % 2)), 0.72)
	_cap(out, outline(m.merged({"taper": 1.0, "step": 0.0}, true), 0.0, k, -(n - 1) * 0.34 - 0.3), m.h - 0.1, 0.2, c[1].lerp(c[0], 0.4))


# --- For everybody else -------------------------------------------------------------------------------------------------------------

## Whatever stands where somebody would walk, in squares.
static func _cells(all: Array) -> Dictionary:
	var out := {}
	for k: Array in all:
		var size: Vector3 = k[Blueprint.SIZE]
		var at: Vector3 = k[Blueprint.AT]
		var b: Basis = k[Mega.BASIS]
		var tall := absf(b.x.y) * size.x * 0.5 + absf(b.y.y) * size.y * 0.5 + absf(b.z.y) * size.z * 0.5
		if at.y - tall > 2.05 or at.y + tall < 0.4 or k[Blueprint.STAGE] == 0 and tall < 0.4:
			continue
		var nx := maxi(ceili(size.x / 0.3), 1)
		var ny := maxi(ceili(size.y / 0.3), 1)
		var nz := maxi(ceili(size.z / 0.3), 1)
		for x in nx + 1:
			for z in nz + 1:
				for y in ny + 1:
					var p := at + b * (Vector3(float(x) / nx - 0.5, float(y) / ny - 0.5, float(z) / nz - 0.5) * size * 0.98)
					if p.y > 0.45 and p.y < 2.05:
						out[Vector2i((Vector2(p.x, p.z) / CELL).floor())] = true
						break
	return out


static func _runs(plan: Dictionary) -> Array:
	var key := _key(plan)
	_lock.lock()
	var had: Array = _known.get(key, [])
	_lock.unlock()
	if had.is_empty():
		var all := blocks(plan)
		had = [all, _cells(all)]
	if had.size() < 3:
		had.append(_boxes(had[1]))
	return had[2]


## The same squares in a few boxes.
static func _boxes(cells: Dictionary) -> Array:
	var out := []
	var rows := {}
	for c: Vector2i in cells:
		if not rows.has(c.y):
			rows[c.y] = []
		rows[c.y].append(c.x)
	var open := {}
	var ys := rows.keys()
	ys.sort()
	for y: int in ys:
		var xs: Array = rows[y]
		xs.sort()
		var runs := []
		for x: int in xs:
			if not runs.is_empty() and runs[-1].y == x:
				runs[-1].y = x + 1
			else:
				runs.append(Vector2i(x, x + 1))
		var next := {}
		for r: Vector2i in runs: # the same as in the row before: one bigger box
			if open.has(r) and open[r].end.y == y:
				open[r].size.y += 1
				next[r] = open[r]
			else:
				next[r] = Rect2i(r.x, y, r.y - r.x, 1)
		for r: Vector2i in open:
			if not next.has(r) or next[r].position != open[r].position:
				out.append(open[r])
		open = next
	out.append_array(open.values())
	return out


static func solids(plan: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var c := Blueprint.area_of(plan).get_center()
	for r: Rect2i in _runs(plan):
		out.append(Rect2(c + Vector2(r.position) * CELL, Vector2(r.size) * CELL))
	return out


static func bodies(plan: Dictionary) -> Array:
	return _runs(plan).map(func(r: Rect2i) -> Array:
		var mid := Vector2(r.get_center()) if false else (Vector2(r.position) + Vector2(r.size) * 0.5) * CELL
		return [Vector3(mid.x, 1.7, mid.y), Vector3(r.size.x * CELL, 3.4, r.size.y * CELL)])


## As it looks from far away, in a few boxes: [ground, from, to, which color]
static func from_afar(plan: Dictionary) -> Array:
	var out := []
	var c := Blueprint.area_of(plan).get_center()
	var way := Basis(Vector3.UP, [PI * 0.5, 0.0, -PI * 0.5, PI][int(plan.faces)])
	for r: Array in placed(plan):
		var m: Dictionary = r[0]
		var n := 1 if m.taper > 0.95 and m.bow == 0.0 else 4
		var q := way * Vector3(r[1].x, 0, r[1].y)
		var across := (way * Basis(Vector3.UP, r[3])) * Vector3(1, 0, 0)
		for i in n:
			var half := profile(m, (i + 0.5) / n) * Vector2(m.w, m.d) * 0.5
			if absf(across.z) > 0.7:
				half = Vector2(half.y, half.x)
			var box := Rect2(c + Vector2(q.x, q.z) - half, half * 2.0)
			var low: float = r[2] + m.h * i / n
			var high: float = r[2] + m.h * (i + 1) / n
			if m.hollow > 0.0: # one sees into it from above
				var t: float = minf(half.x, half.y) * (1.0 - m.hollow)
				for side: Rect2 in [Rect2(box.position, Vector2(box.size.x, t)), Rect2(box.position + Vector2(0, box.size.y - t), Vector2(box.size.x, t)),
						Rect2(box.position + Vector2(0, t), Vector2(t, box.size.y - 2.0 * t)), Rect2(box.position + Vector2(box.size.x - t, t), Vector2(t, box.size.y - 2.0 * t))]:
					out.append([side, low, high, 0])
			else:
				out.append([box, low, high, 0 if r[4] == 0 else (2 if m["is"] in ["roof", "gable"] else 1)])
	return out


static func height(plan: Dictionary) -> float:
	var out := 1.0
	for r: Array in placed(plan):
		out = maxf(out, r[2] + r[0].h)
	return out


## Up the steps of what it stands on.
static func floor_at(plan: Dictionary, p: Vector3) -> float:
	for q: Dictionary in plan.study.parts:
		if q.at != "under":
			continue
		var at := (Vector2(p.x, p.z) - Blueprint.area_of(plan).get_center()).rotated([PI * 0.5, 0.0, -PI * 0.5, PI][int(plan.faces)])
		for r: Array in placed(plan):
			if r[0].at != "under":
				continue
			var m: Dictionary = r[0]
			var d: Vector2 = at - r[1]
			var far: float = minf(m.w * 0.5 - absf(d.x), m.d * 0.5 - absf(d.y)) if m.n == 4 else (1.0 - (d / Vector2(m.w * 0.5, m.d * 0.5)).length()) * minf(m.w, m.d) * 0.5
			if far <= 0.0:
				return 0.0
			var n := maxi(roundi(m.h / RISE), 1)
			return minf(floorf(far / 0.34) + 1.0, n) * m.h / n
	return 0.0


## How many tiles he needs for it.
static func tiles(study: Dictionary, big := 1.0) -> Vector2i:
	var box := _box(_spread(study, 1.0, 1.0))
	var long := maxf(box.size.x, box.size.y)
	var short := minf(box.size.x, box.size.y)
	var much := clampf(pow(long, 0.5) * 3.2 * big, 19.0, 40.0) # really big things are bigger than big ones, but not a hundred times
	if long < 28.0:
		much = clampf(long * big, 13.0, 28.0)
	return Vector2i(ceili((much + 1.6) / Halls.TILE), ceili((much * maxf(short / long, 0.3) + 1.6) / Halls.TILE))


static func is_sound(p: Dictionary) -> bool:
	p.faces = int(p.faces) if p.get("faces") is float else p.get("faces")
	return Study.is_sound(p.get("study")) and (p.get("faces") is int or p.get("faces") is float) and int(p.faces) in [0, 1, 2, 3] and p.area[2] >= 6.0 and p.area[3] >= 6.0 and p.area[2] <= 60.0 and p.area[3] <= 60.0
