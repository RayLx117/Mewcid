class_name Mega
extends RefCounted
## The very big things he builds: whole streets, squares and houses high up in the air, held by something you can see holding them.
## Nothing in here is a finished building. He knows why something big makes you stop and look, and works from that:
##
##   one move        the whole thing does one thing you can say in a sentence (it leaps, it gathers, it floats)
##   what holds it   every weight has a way down to the ground, and he shows it
##   sky inside      big holes make it bigger than walls do
##   small on big    a door, a lamp, a little house: only they tell your eye how big the rest is
##   the way up      a road you can follow with your eyes, and then with your feet
##   one leader      one part is the highest by far, the others answer
##   layers          something in front of something in front of something
##   quiet and loud  long plain parts, and all the detail in few places
##
## An idea is a list of moves, one after another, each one answering what is there already ("moves"). He draws many, looks at each
## from two sides (judge), throws most of them away, and changes the best one until it stops getting better (think). A line that he
## took from something (a back, a wing, a mountain) bends it, but nobody will find the thing itself in there.
##
## The plan: {"kind": "mega", "area", "seed", "manner", "openings": where one gets in, "idea": {"seed", "hubs", "moves": [...], "line": [...],
## "line_of", "crown", "wide", "steep", "skin": without corners, see soft_mega.gd, or not there}}. Everything else follows from it, always the same way: see Form.
## Every block has a tenth field here: how it is turned (Basis).

const BASIS := 9
const STOREY := 3.15
const CLEAR := 20.0            # nothing but feet below this: the city goes on underneath
const CELL := 4.0
const BAND := 9.0
const HEAD := 2.6              # metres of air over every way
const STEEPEST := 0.15
const MOVES := ["halo", "gather", "leap", "terrace", "hall", "reach", "span", "ribs", "drum", "ribbon", "lean", "hang", "veil"]
const CROWNS := ["needle", "hand", "lantern", "ring", "garden", "slant"]
const SOFT_CROWNS := ["bloom", "hand", "lantern", "ring", "garden", "bloom"]
const HOLDS := ["cage", "cables"]
const PANES := 2.0             # as cover: small windows all over, see building.gdshader


## Everything the idea comes to, in metres around its middle.
class Form:
	var idea: Dictionary
	var plan := {}                     # what it belongs to
	var rng := RandomNumberGenerator.new()
	var hubs: Array[Dictionary] = []   # {"at": Vector2, "a0", "a1": how thick, "high", "dir", "start", "coil": bool, "hold", "columns": first angle, "count"}
	var decks: Array[Dictionary] = []  # {"hub", "y", "in", "out", "off": Vector2, "wave", "waves", "turn", "land": angle, "cut": [middle, half], "hall": bool, "green"}
	var ways: Array[Dictionary] = []   # {"pts": PackedVector3Array, "wide", "kind": "ramp" | "bridge" | "link" | "ring", "ring": bool, "street": bool}
	var lifts: Array[Dictionary] = []  # {"at": Vector2, "stops": [y, ...], "turns": [angle, ...]}
	var sweeps: Array[Dictionary] = [] # {"pts", "from": Vector2, "to": Vector2 (thick), "kind": "leg" | "arch" | "rib" | "tie" | "finger" | "cable", "solid"}
	var small: Array[Dictionary] = []  # {"what", "at": Vector3, "turn", "size": Vector3, "n"}
	var doors: Array[Vector2] = []     # where one gets in
	var says: Array[String] = []       # why it is like that, in his words
	var high := 0.0

	func _init(from: Dictionary) -> void:
		idea = from
		rng.seed = int(idea.seed)
		_hubs()
		for m: Array in idea.moves:
			call("_" + str(m[0]), m)
		_links()
		_crown()
		if idea.has("skin"):
			says = SoftMega.says(idea.skin) + says
		_small()
		for h in hubs:
			high = maxf(high, h.high)
		for s in sweeps:
			for p: Vector3 in s.pts:
				high = maxf(high, p.y)

	## The line he took from somewhere, 0 to 1. t: 0 to 1.
	func line(t: float) -> float:
		var l: Array = idea.line
		var x := clampf(t, 0.0, 1.0) * (l.size() - 1)
		var i := mini(int(x), l.size() - 2)
		return lerpf(l[i], l[i + 1], smoothstep(0.0, 1.0, x - i))

	# --- What holds it -------------------------------------------------------------------

	func thick(h: Dictionary, y: float) -> float:
		var straight: float = lerpf(h.a0, h.a1, clampf(y / h.high, 0.0, 1.0))
		return SoftMega.trunk(idea.skin, straight, y, h.high) if idea.has("skin") else straight

	func coil_radius(h: Dictionary, y: float) -> float:
		return thick(h, y) * 1.082 + 0.35 + idea.wide * 0.5

	func inner(h: Dictionary, y: float) -> float:
		return coil_radius(h, y) + idea.wide * 0.5 + 0.05

	func _hubs() -> void:
		for i in idea.hubs.size():
			var q: Dictionary = idea.hubs[i]
			var h := {"at": Vector2(q.at[0], q.at[1]), "a0": q.thick, "a1": maxf(q.thick * q.taper, 2.6), "high": q.high, "dir": q.dir, "start": q.start, "coil": q.coil, "hold": q.hold, "count": 8 if q.thick < 4.6 else 10, "n": i}
			h.columns = h.start + PI / h.count
			hubs.append(h)
			_coil(h, q.floors)

	## The road up, around the middle, with a flat piece at every floor. The floors are where the road comes past between two columns.
	func _coil(h: Dictionary, floors: Array) -> void:
		var pts := PackedVector3Array()
		var a: float = h.start
		var y := 0.0
		var i := 0
		var flat := 0.0
		var gap: float = TAU / h.count
		var turned := 0.0
		pts.append(Vector3(0, 0, 0)) # filled in below
		while i < floors.size() and pts.size() < 1200:
			var r := coil_radius(h, y)
			pts.append(_on(h, a, r, y))
			var step := 1.25
			a += h.dir * step / r
			turned += step / r
			if flat > 0.0:
				flat -= step
				if flat <= 0.0:
					i += 1
				continue
			y += step * idea.steep
			if y >= floors[i]:
				var half := 2.6 / r
				# the middle of the flat piece belongs between two columns
				var there := fposmod((a + h.dir * half - h.start) / gap, 1.0)
				if minf(there, 1.0 - there) < 0.16 or y > floors[i] + 1.6:
					flat = 5.2
					_deck(h, y, a + h.dir * half)
		if pts.size() > 1:
			var into := Vector3(-sin(h.start) * h.dir, 0, cos(h.start) * h.dir)
			pts[0] = pts[1] - into * 2.6
			pts[0].y = 0.0
		if h.coil:
			ways.append({"pts": pts, "wide": idea.wide, "kind": "ramp", "hub": h.n})
			doors.append(Vector2(pts[0].x, pts[0].z))
		h.pts = pts

	func _on(h: Dictionary, a: float, r: float, y: float) -> Vector3:
		return Vector3(h.at.x + cos(a) * r, y, h.at.y + sin(a) * r)

	func _deck(h: Dictionary, y: float, land: float) -> void:
		var q: Dictionary = idea.hubs[h.n]
		var i := floors_of(h).size()
		var t: float = i / maxf(q.floors.size() - 1.0, 1.0)
		var ri := inner(h, y)
		var out: float = ri + 2.5 + q.reach * (0.35 + 0.65 * line(t))
		decks.append({"hub": h.n, "y": y, "in": ri, "out": out, "off": Vector2.ZERO, "wave": SoftMega.wave(idea.skin) if idea.has("skin") else q.wave, "waves": int(q.waves), "turn": q.start + i * q.twist, "land": land, "cut": [], "hall": false, "green": rng.randf() < 0.5, "i": i})

	func floors_of(h: Dictionary) -> Array:
		return decks.filter(func(d: Dictionary) -> bool: return d.hub == h.n)

	## How far a floor reaches in this direction.
	func reach(d: Dictionary, a: float) -> float:
		var r: float = d.out * (1.0 + d.wave * (SoftMega.outline(idea.skin, a - d.turn) if idea.has("skin") else cos(d.waves * (a - d.turn))))
		if idea.has("skin"): # one can always walk around on it
			r = maxf(r, d["in"] + 3.0)
		if d.off != Vector2.ZERO: # a round floor that isn't in the middle
			var u := Vector2.from_angle(a)
			var along: float = u.dot(d.off)
			var side: float = d.off.length_squared() - along * along
			r = maxf(along + sqrt(maxf(r * r - side, 0.0)), d["in"] + 1.6)
		if not d.cut.is_empty() and absf(angle_difference(a, d.cut[0])) < d.cut[1]:
			r = d["in"] + 2.8 if not idea.has("skin") else lerpf(r, minf(d["in"] + 2.8, r), smoothstep(0.0, 0.32, d.cut[1] - absf(angle_difference(a, d.cut[0]))))
		return r

	## Where one walks around on it: past the columns, and not at the edge.
	func walk(d: Dictionary, a: float) -> float:
		return d["in"] + minf(2.1, (reach(d, a) - d["in"]) * 0.58)

	func top_deck(h: Dictionary) -> Dictionary:
		var all := floors_of(h)
		return all[-1] if not all.is_empty() else {}

	# --- The moves -----------------------------------------------------------------------

	## A street that closes in a ring and hangs in the air around it, a little tilted.
	func _halo(m: Array) -> void:
		var h := hubs[0]
		var all := floors_of(h)
		var d: Dictionary = all[clampi(roundi(m[1] * (all.size() - 1)), 0, all.size() - 1)]
		var widest := 0.0
		for e in all:
			if absf(e.y - d.y) < 12.0:
				widest = maxf(widest, e.out * (1.0 + e.wave))
		var r: float = widest + 7.0 + m[2]
		for o in hubs:
			if o != h and absf(o.at.distance_to(h.at) - r) < inner(o, d.y) + 4.0: # not through another tower
				r = o.at.distance_to(h.at) + inner(o, d.y) + 6.0
		var tilt: float = m[3]
		var pts := PackedVector3Array()
		var n := maxi(roundi(TAU * r / 3.0), 24)
		for i in n:
			var a := TAU * i / n
			pts.append(_on(h, a, r, d.y + r * tilt * cos(a - m[4])))
		ways.append({"pts": pts, "wide": m[5], "kind": "ring", "ring": true, "street": m[5] > 8.0, "hub": h.n})
		for s: float in [PI * 0.5, -PI * 0.5]:
			_bridge(_on(h, m[4] + s, reach(d, m[4] + s) - 1.2, d.y), _on(h, m[4] + s, r - m[5] * 0.5 + 0.8, d.y), idea.wide)
		var top := Vector3(h.at.x, h.high - 1.0, h.at.y)
		if top.y > d.y + 14.0:
			for i in 16:
				var a := TAU * i / 16 + 0.1
				sweeps.append({"pts": PackedVector3Array([top + Vector3(cos(a), 0, sin(a)) * 0.9, _on(h, a, r + m[5] * 0.5 - 0.2, d.y + r * tilt * cos(a - m[4]) + 0.9)]), "from": Vector2.ONE * 0.13, "to": Vector2.ONE * 0.13, "kind": "cable", "solid": false})
			says.append("The ring doesn't stand on anything. It hangs, and you can count what it hangs from. Sixteen.")
		else:
			for i in 7:
				var a: float = TAU * (i + 0.5) / 7 + m[4]
				var foot := _on(h, a, inner(h, 0.0) + 1.6, d.y - 14.0)
				sweeps.append({"pts": _bow(foot, _on(h, a, r, d.y - 0.6 + r * tilt * cos(a - m[4])), -3.0, 6), "from": Vector2(0.9, 1.3), "to": Vector2(0.5, 0.6), "kind": "arm", "solid": false})
			says.append("The ring rests on seven arms. An odd number, so there's never one right across from another. It looks like it's turning.")

	## Many legs that lean in, almost meet, and open again.
	func _gather(m: Array) -> void:
		var h := hubs[0]
		var n := int(m[1])
		var neck: float = h.high * m[3]
		var tight: float = inner(h, neck) + 2.4
		for d in floors_of(h): # what is inside has to fit
			var t: float = d.y / h.high
			var room := _waist(m, h, t, tight)
			d.out = clampf(d.out, d["in"] + 3.0, maxf(room - 1.0, d["in"] + 3.0) / (1.0 + d.wave))
			d.off = Vector2.ZERO
		var twist: float = m[5]
		for i in n:
			var pts := PackedVector3Array()
			for k in 15:
				var t := k / 14.0
				pts.append(_on(h, TAU * i / n + h.columns + twist * t, _waist(m, h, t, tight), h.high * m[6] * t))
			sweeps.append({"pts": pts, "from": Vector2(2.3, 1.7), "to": Vector2(0.8, 0.7), "kind": "leg", "solid": true})
			if absf(twist) > 0.5: # and the same the other way around: a net
				var back := PackedVector3Array()
				for k in 15:
					var t := k / 14.0
					back.append(_on(h, TAU * i / n + h.columns - twist * t, _waist(m, h, t, tight), h.high * m[6] * t))
				sweeps.append({"pts": back, "from": Vector2(1.5, 1.2), "to": Vector2(0.6, 0.5), "kind": "leg", "solid": true})
		says.append("%s legs lean on each other. None of them could stand alone. That's why it looks like it's holding its breath." % ["", "", "", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"][clampi(n, 3, 9)])

	func _waist(m: Array, h: Dictionary, t: float, tight: float) -> float:
		var at: float = m[3] / m[6]
		var foot: float = tight + m[2]
		var top: float = tight + m[4]
		var r: float = lerpf(foot, tight, 1.0 - pow(1.0 - clampf(t / at, 0.0, 1.0), 2.0)) if t < at else lerpf(tight, top, pow((t - at) / maxf(1.0 - at, 0.01), 1.7))
		return maxf(r, inner(h, h.high * t) + 1.4)

	## One jump over everything.
	func _leap(m: Array) -> void:
		var h := hubs[0]
		var d := Vector2.from_angle(m[1])
		var c: Vector2 = h.at
		for o in hubs:
			c += (o.at - h.at) / hubs.size()
		var half: float = m[2]
		var top: float = h.high * m[3]
		var side := d.orthogonal()
		var twins := [-1.0, 1.0] if m[4] > 0.0 else [0.0]
		var hung := 0
		for s: float in twins:
			var pts := PackedVector3Array()
			for k in 25:
				var t := k / 24.0 * 2.0 - 1.0
				var p: Vector2 = c + d * half * t + side * s * m[4] * absf(t) # two that meet at the top
				pts.append(Vector3(p.x, top * (1.0 - pow(absf(t), 2.2)), p.y))
			sweeps.append({"pts": pts, "from": Vector2(3.4, 2.6), "to": Vector2(3.4, 2.6), "slim": 0.45, "kind": "arch", "solid": true})
			for k in range(5, 20): # what hangs from it
				var from := pts[k]
				for e in decks:
					var hub := hubs[e.hub]
					var a: float = (Vector2(from.x, from.z) - hub.at).angle()
					var to := _on(hub, a, reach(e, a) - 0.3, e.y + 0.4)
					if from.y > e.y + 9.0 and Vector2(from.x, from.z).distance_to(hub.at) > e["in"] + 2.0 and Vector2(to.x - from.x, to.z - from.z).length() < 7.0 and hung < 26:
						sweeps.append({"pts": PackedVector3Array([from, to]), "from": Vector2.ONE * 0.12, "to": Vector2.ONE * 0.12, "kind": "cable", "solid": false})
						hung += 1
						break
		says.append("One jump, %d steps from foot to foot. Everything else is what happens while it's in the air." % roundi(half * 2.0 / 0.7))

	## The floors get smaller on the way up, like a mountain, and one side of the mountain is missing.
	func _terrace(m: Array) -> void:
		var h: Dictionary = hubs[int(m[4]) % hubs.size()]
		var all := floors_of(h)
		for i in all.size():
			var d: Dictionary = all[i]
			var t: float = i / maxf(all.size() - 1.0, 1.0)
			d.out = lerpf(d["in"] + m[1], d["in"] + 4.0, pow(t, 0.8)) * lerpf(0.9, 1.1, line(t))
			d.cut = [m[2] + i * m[5], m[3]]
			d.green = true
		says.append("It's a mountain that nobody has to climb, because it stands on its toes. I took one slice out, so you can see how it works inside.")

	## Closed rooms as high as houses between two floors, like boxes that somebody pushed.
	func _hall(m: Array) -> void:
		var h: Dictionary = hubs[int(m[3]) % hubs.size()]
		var all := floors_of(h)
		var k := 0
		for i in all.size() - 1:
			if (i + int(m[1])) % int(m[2]) != 0:
				continue
			all[i].hall = true
			all[i + 1].out = maxf(all[i + 1].out, all[i].out * 0.94)
			k += 1
		if k > 0:
			says.append("Some of it is closed and some of it is only air. Your eye needs both, or it falls asleep.")

	## Floors that lean out, each one to another side, further than they should.
	func _reach(m: Array) -> void:
		var h: Dictionary = hubs[int(m[4]) % hubs.size()]
		var all := floors_of(h)
		for i in all.size():
			var d: Dictionary = all[i]
			if d.hall:
				continue
			var out: float = m[1] * (0.4 + 0.6 * line(i / maxf(all.size() - 1.0, 1.0)))
			d.off = Vector2.from_angle(m[2] + i * m[3]) * minf(out, d.out - d["in"] - 0.5)
			d.wave = 0.0
			# whatever hangs out that far is pulled back from above
			if h.high > d.y + 9.0 and d.off.length() > 3.0:
				for s: float in [-0.35, 0.0, 0.35]:
					var a: float = d.off.angle() + s
					sweeps.append({"pts": PackedVector3Array([Vector3(h.at.x, minf(d.y + 24.0, h.high - 0.5), h.at.y), _on(h, a, reach(d, a) - 0.4, d.y + 0.9)]), "from": Vector2.ONE * 0.16, "to": Vector2.ONE * 0.16, "kind": "cable", "solid": false})
		says.append("Every floor reaches out further than you'd like it to. On the other side something pulls. That's the whole trick: you can see that it should fall, and that it doesn't.")

	## A street from one tower to the next, high over the houses.
	func _span(m: Array) -> void:
		for i in range(1, hubs.size()):
			var a := hubs[i - 1] if m[3] < 0.5 else hubs[0]
			var b := hubs[i]
			var best := []
			for d in floors_of(a):
				for e in floors_of(b):
					var ang: float = (b.at - a.at).angle()
					var from := _on(a, ang, reach(d, ang) - 1.4, d.y)
					var to := _on(b, ang + PI, reach(e, ang + PI) - 1.4, e.y)
					var long := Vector2(from.x - to.x, from.z - to.z).length()
					if (b.at - a.at).length() > reach(d, ang) + reach(e, ang + PI) + 3.0 and absf(from.y - to.y) / long < 0.12:
						best.append([absf(from.y - to.y) - m[1] * minf(d.y, e.y) * 0.1, from, to])
			best.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
			var taken: Array[float] = []
			for row: Array in best:
				if taken.size() >= int(m[2]) or taken.any(func(y: float) -> bool: return absf(y - row[1].y) < 9.0):
					continue
				taken.append(row[1].y)
				var wide: float = 11.0 if taken.size() == 1 and m[4] > 0.4 else float(idea.wide) + 0.6
				var w := _bridge(row[1], row[2], wide)
				w.street = wide > 8.0
				# a bow under it, that carries it
				var low: Vector3 = row[1].lerp(row[2], 0.5)
				var deep: float = minf(Vector3(row[1]).distance_to(row[2]) * 0.24, low.y - 12.0)
				for s: float in [-1.0, 1.0]:
					var off := Vector3(row[2] - row[1]).cross(Vector3.UP).normalized() * s * wide * 0.36
					var pts := PackedVector3Array()
					for k in 13:
						var t := k / 12.0
						pts.append(_at(w.pts, t) + off + Vector3(0, -0.7 - deep * pow(absf(t * 2.0 - 1.0), 2.0), 0))
					sweeps.append({"pts": pts, "from": Vector2(0.9, 1.1), "to": Vector2(0.9, 1.1), "kind": "bow", "solid": false})
					for k in range(1, 12):
						var p: Vector3 = pts[k]
						var up: Vector3 = _at(w.pts, k / 12.0) + off + Vector3(0, -0.4, 0)
						if up.y - p.y > 1.0:
							sweeps.append({"pts": PackedVector3Array([p, up]), "from": Vector2.ONE * 0.28, "to": Vector2.ONE * 0.28, "kind": "post", "solid": false})
			if not taken.is_empty():
				says.append("Two towers are two towers. With a street between them they're one thing with a lot of sky in it.")

	static func _at(pts: PackedVector3Array, t: float) -> Vector3:
		var x := clampf(t, 0.0, 1.0) * (pts.size() - 1)
		var i := mini(int(x), pts.size() - 2)
		return pts[i].lerp(pts[i + 1], x - i)

	func _bridge(from: Vector3, to: Vector3, wide: float) -> Dictionary:
		var far := from.distance_to(to)
		var bend: float = far * 0.13 * idea.skin.bend if idea.has("skin") and far > 15.0 else 0.0
		var n := maxi(roundi(far / (3.0 if bend == 0.0 else 2.2)), 1)
		var side := (to - from).cross(Vector3.UP).normalized()
		var pts := PackedVector3Array()
		for i in n + 1: # it leaves and arrives straight, whatever it does on the way
			pts.append(from.lerp(to, i / float(n)) + side * bend * pow(sin(PI * i / n), 2.0))
		var w := {"pts": pts, "wide": wide, "kind": "bridge", "street": false}
		ways.append(w)
		return w

	## Frames in a row over a street, as high as the line says.
	func _ribs(m: Array) -> void:
		var best := {}
		for w in ways:
			if w.kind in ["bridge", "ring"] and (best.is_empty() or _long(w) > _long(best)):
				best = w
		if best.is_empty() or _long(best) < 16.0:
			return
		var pts: PackedVector3Array = best.pts
		var n: int = pts.size()
		var every := 1 if _long(best) < 60.0 else 2
		for i in range(0, n, every):
			var next := pts[(i + 1) % n] if best.get("ring", false) else pts[mini(i + 1, n - 1)]
			var last := pts[(i + n - 1) % n] if best.get("ring", false) else pts[maxi(i - 1, 0)]
			var side: Vector3 = (next - last).cross(Vector3.UP).normalized() * (best.wide * 0.5 + 0.5)
			var t := i / float(n)
			var tall: float = 4.2 + m[1] * line(1.0 - absf(t * 2.0 - 1.0) if best.get("ring", false) else t)
			var frame := PackedVector3Array()
			for k in 9:
				var a := PI * k / 8.0
				frame.append(pts[i] + side * cos(a) * (1.0 + m[2] * sin(a)) + Vector3(0, -0.6 + (tall + 0.6) * pow(sin(a), 0.75), 0))
			sweeps.append({"pts": frame, "from": Vector2(0.42, 0.6), "to": Vector2(0.42, 0.6), "kind": "rib", "solid": false})
		if idea.line_of != "":
			says.append("The ribs over the street have the back of %s. You won't see it. You'll only feel that something is right." % Feelings.a(idea.line_of))
		else:
			says.append("The same frame, over and over, and every one a little different. That's a rhythm. You walk faster in it.")

	## A second skin: fins around a tower that turn with the way up.
	func _drum(m: Array) -> void:
		var h: Dictionary = hubs[int(m[4]) % hubs.size()]
		var all := floors_of(h)
		if all.is_empty():
			return
		var n := int(m[1])
		var from: float = all[0].y
		var to: float = h.high * m[3]
		if to < from + 10.0:
			return
		for i in n:
			var pts := PackedVector3Array()
			for k in 11:
				var t := k / 10.0
				var y := lerpf(from, to, t)
				var r := inner(h, y) + 1.0
				for d in all:
					if absf(d.y - y) < 5.0:
						r = maxf(r, lerpf(d.out * (1.0 + d.wave), r, absf(d.y - y) / 5.0) + 0.3)
				pts.append(_on(h, TAU * i / n + m[2] * t, r, y))
			sweeps.append({"pts": pts, "from": Vector2(0.22, 1.1), "to": Vector2(0.22, 0.5), "kind": "fin", "solid": false})
		says.append("%d thin fins, and between them it's hollow. From the side it's a wall and from the front it isn't there." % n)

	## A net around a whole tower, from the ground to the top: every line swings to one neighbor and then to the other, so between them
	## it opens like eyes. Where a street wants to get in, it makes room.
	func _veil(m: Array) -> void:
		var h: Dictionary = hubs[int(m[6]) % hubs.size()]
		var all := floors_of(h)
		if all.is_empty():
			return
		var to: float = h.high * m[3]
		var n := int(m[1])
		var steps := maxi(roundi(to / 4.2), 12)
		var hull := PackedFloat32Array() # how far out everything inside reaches
		for k in steps + 1:
			var y := to * k / steps
			var r := inner(h, y) + 1.6
			for d in all:
				var near := 1.0 - absf(d.y - y) / 13.0
				if near > 0.0:
					r = maxf(r, lerpf(r, d.out * (1.0 + d.wave) + d.off.length() + 1.1, smoothstep(0.0, 0.62, near)))
			hull.append(r)
		var foot: float = hull[mini(int(all[0].y / to * steps), steps)] * m[4]
		for k in steps + 1:
			var y := to * k / steps
			if y < all[0].y - 2.0:
				hull[k] = lerpf(foot, hull[k], smoothstep(0.0, 1.0, y / (all[0].y - 2.0)))
			if m[5] > 0.0 and y > all[-1].y + 2.0: # and over the last floor it closes
				hull[k] = lerpf(hull[k], thick(h, to) - 0.2, smoothstep(0.0, 1.0, (y - all[-1].y - 2.0) / maxf(to - all[-1].y - 2.0, 1.0)))
		for i in n:
			var angles := PackedFloat32Array()
			for k in steps + 1:
				var t := k / float(steps)
				var y := to * t
				var r := (hull[maxi(k - 1, 0)] + hull[k] * 2.0 + hull[mini(k + 1, steps)]) * 0.25
				var a: float = TAU * (i + 0.5) / n + h.columns + m[7] * t + PI / n * 0.97 * sin(PI * m[2] * t + PI * 0.5) * (1.0 if i % 2 == 0 else -1.0)
				for w in ways:
					if w.kind != "bridge" or Vector2(w.pts[0].x, w.pts[0].z).distance_to(h.at) > r + w.wide and Vector2(w.pts[-1].x, w.pts[-1].z).distance_to(h.at) > r + w.wide:
						continue
					for p: Vector3 in w.pts: # where it comes through
						var v: Vector2 = Vector2(p.x, p.z) - h.at
						if absf(v.length() - r) < 2.4 and absf(p.y + 1.5 - y) < 12.0:
							var need: float = (w.wide * 0.5 + 2.1) / r * pow(cos(clampf((p.y + 1.5 - y) / 12.0, -1.0, 1.0) * PI * 0.5), 0.6)
							var off := angle_difference(v.angle(), a)
							if absf(off) < need:
								a = v.angle() + (need if off >= 0.0 else -need)
							break
				angles.append(a if k == 0 else angles[-1] + angle_difference(angles[-1], a))
			for turn in 4: # it bends, it never breaks
				var was := angles.duplicate()
				for k in range(1, steps):
					angles[k] = (was[k - 1] + was[k] * 2.0 + was[k + 1]) * 0.25
			var pts := PackedVector3Array()
			for k in steps + 1:
				pts.append(_on(h, angles[k], (hull[maxi(k - 1, 0)] + hull[k] * 2.0 + hull[mini(k + 1, steps)]) * 0.25, to * k / steps))
			sweeps.append({"pts": pts, "from": Vector2(1.7, 1.3), "to": Vector2(0.75, 0.6), "kind": "leg", "solid": true})
		says.append("%d lines go up around it. Each one leans to one neighbor and then to the other, and between them it opens like eyes. A net is mostly holes, and nothing falls through." % n)

	## A street that leaves one floor, goes once around everything out in the open, and comes back higher up.
	func _ribbon(m: Array) -> void:
		var h := hubs[0]
		var all := floors_of(h)
		if all.size() < 2:
			return
		var low := clampi(int(m[1] * (all.size() - 1)), 0, all.size() - 2)
		var from: Dictionary = all[low]
		var to: Dictionary = all[mini(low + int(m[2]), all.size() - 1)]
		var rise: float = to.y - from.y
		var wide: float = m[5]
		var widest := 0.0
		for d in all:
			if d.y > from.y - 3.0 and d.y < to.y + 8.0:
				widest = maxf(widest, d.out * (1.0 + d.wave) + d.off.length())
		for o in hubs:
			if o != h: # it goes through between them
				widest = minf(widest, maxf(o.at.distance_to(h.at) - inner(o, from.y) - wide - 12.0, from["in"] + 6.0))
		var r: float = widest + wide * 0.5 + 2.0 + m[3]
		var turns: float = maxf(rise / 0.105 / (TAU * r), 0.62) # as long as it takes, never steep
		if turns > 2.6:
			return
		var side: float = -h.dir
		var a0: float = m[4]
		var n := maxi(roundi(TAU * r * turns / 3.0), 12)
		var pts := PackedVector3Array()
		for i in n + 1:
			var t := i / float(n)
			var out := r * (1.0 + 0.16 * sin(t * PI) * line(t))
			var a := a0 + side * TAU * turns * t
			# at both ends it bends in toward the floor it belongs to
			var near: float = 1.0 - smoothstep(0.0, 0.14, minf(t, 1.0 - t))
			var home: float = reach(from, a0) - 1.0 if t < 0.5 else reach(to, a) - 1.0
			pts.append(_on(h, a, lerpf(out, home, near), lerpf(from.y, to.y, smoothstep(0.0, 1.0, t) * 0.25 + t * 0.75)))
		var w := {"pts": pts, "wide": wide, "kind": "bridge", "street": wide > 8.0, "loose": true}
		ways.append(w)
		for i in range(2, n - 1, 2): # an arm from the tower, or a cable from above
			var p := pts[i]
			var a := Vector2(p.x - h.at.x, p.z - h.at.y).angle()
			if h.high > p.y + 16.0:
				sweeps.append({"pts": PackedVector3Array([Vector3(h.at.x, minf(h.high - 0.5, p.y + 34.0), h.at.y), p + Vector3(cos(a), 0, sin(a)) * (wide * 0.5 - 0.1) + Vector3(0, 0.7, 0)]), "from": Vector2.ONE * 0.13, "to": Vector2.ONE * 0.13, "kind": "cable", "solid": false})
			elif i % 4 == 0:
				sweeps.append({"pts": _bow(_on(h, a, inner(h, p.y - 10.0) + 0.6, maxf(p.y - 11.0, 4.0)), p - Vector3(0, 0.5, 0), -2.0, 5), "from": Vector2(0.6, 1.0), "to": Vector2(0.4, 0.5), "kind": "arm", "solid": false})
		says.append("One street that can't decide where to go, so it goes around everything first. %d steps, and never steep. I like a road that shows you what you came for before you get there." % roundi(_long(w) / 0.7))

	## Whole houses that lean against the tower from far away.
	func _lean(m: Array) -> void:
		var h := hubs[0]
		var n := int(m[1])
		for i in n:
			var a: float = m[2] + TAU * i / n
			if hubs.size() > 1 and absf(angle_difference(a, (hubs[1].at - h.at).angle())) < 0.6:
				continue
			var foot := _on(h, a, inner(h, 0.0) + m[3], 0.0)
			var top := Vector3.INF
			for d in floors_of(h): # the highest floor that it reaches without going through another one
				var to := _on(h, a, reach(d, a) + 0.4, d.y - 0.6)
				var is_clear := true
				for e in floors_of(h):
					if e.y < d.y - 1.0:
						var p := foot.lerp(to, e.y / to.y)
						is_clear = is_clear and Vector2(p.x, p.z).distance_to(h.at) > reach(e, a) + 2.6
				if is_clear and d.y < h.high * m[4] and Vector2(foot.x - to.x, foot.z - to.z).length() > d.y * 0.2:
					top = to
			if not top.is_finite():
				continue
			var pts := PackedVector3Array()
			for k in 13:
				pts.append(foot.lerp(top, k / 12.0))
			sweeps.append({"pts": pts, "from": Vector2(5.4, 3.8), "to": Vector2(3.2, 2.4), "kind": "lean", "solid": true})
		says.append("They lean on it, and it leans back. If you took one away, I'd have to run.")

	## Towers that grow down instead of up, under a street in the air.
	func _hang(m: Array) -> void:
		var best := {}
		for w in ways:
			if w.kind == "ring" or w.get("loose", false):
				best = w
		var spots := []
		if not best.is_empty():
			var n: int = best.pts.size()
			var every := maxi(roundi(m[3] / 3.0), 2)
			for i in range(1, n - 1, every):
				spots.append([best.pts[i], best.pts[(i + 1) % n] - best.pts[i], best.wide * 0.8, i / float(n)])
		else:
			var h := hubs[0]
			var d: Dictionary = floors_of(h)[-1]
			for i in 14:
				var a := TAU * i / 14
				spots.append([_on(h, a, reach(d, a) - 2.4, d.y), Vector3(-sin(a), 0, cos(a)), 3.2, i / 14.0])
		var some := 0
		for q: Array in spots:
			var at: Vector3 = q[0]
			var free := at.y - 1.0
			for d in decks: # down to whatever is there
				if d.y < at.y - 2.0 and Vector2(at.x, at.z).distance_to(hubs[d.hub].at) < d.out * (1.0 + d.wave) + d.off.length() + 3.0:
					free = minf(free, at.y - d.y - 5.0)
			var deep: float = minf(m[1] * lerpf(0.25, 1.0, line(absf(q[3] * 2.0 - 1.0))), free - 17.0)
			if deep < 4.0:
				continue
			some += 1
			var wide: float = minf(q[2], 5.0)
			small.append({"what": "drop" if idea.has("skin") else "hanging", "at": at, "turn": atan2(q[1].x, q[1].z), "size": Vector3(wide, deep, wide * m[2]), "n": some})
		if some > 2:
			says.append("%d towers grow down instead of up. The top floor is the lowest one. If you live there, the ground is your sky." % some)

	static func _long(w: Dictionary) -> float:
		var s := 0.0
		for i in range(1, w.pts.size()):
			s += w.pts[i].distance_to(w.pts[i - 1])
		return s

	static func _bow(a: Vector3, b: Vector3, sag: float, n: int) -> PackedVector3Array:
		var out := PackedVector3Array()
		for i in n + 1:
			var t := i / float(n)
			out.append(a.lerp(b, t) + Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
		return out

	# --- Getting around ------------------------------------------------------------------

	## In the middle of every tower goes a lift. From every floor a small bridge leads over the road to it.
	func _links() -> void:
		for h in hubs:
			var stops := [0.0]
			var turns := []
			var first: float = h.start - h.dir * 0.95
			var r0 := inner(h, 0.0) + 1.5
			ways.append({"pts": PackedVector3Array([_on(h, first, r0, 0.0), _on(h, first, 1.3, 0.0)]), "wide": 2.3, "kind": "link", "hub": h.n})
			doors.append(Vector2(_on(h, first, r0, 0.0).x, _on(h, first, r0, 0.0).z))
			turns.append(first)
			for d in floors_of(h):
				var gap: float = TAU / h.count
				var a: float = d.land + PI
				a = h.columns + (roundf((a - h.columns) / gap - 0.5) + 0.5) * gap # between two columns
				ways.append({"pts": PackedVector3Array([_on(h, a, d["in"] + 0.6, d.y), _on(h, a, 1.3, d.y)]), "wide": 2.3, "kind": "link", "hub": h.n})
				stops.append(d.y)
				turns.append(a)
				d.link = a
			lifts.append({"at": h.at, "stops": stops, "turns": turns, "hub": h.n})
			if h.hold == "cables":
				var top := Vector3(h.at.x, h.high - 0.6, h.at.y)
				for d in floors_of(h):
					if top.y - d.y < 7.0:
						continue
					for i in 10:
						var a: float = TAU * i / 10 + d.i * 0.31
						sweeps.append({"pts": PackedVector3Array([top + Vector3(cos(a), -d.i * 0.5, sin(a)), _on(h, a, reach(d, a) - 0.35, d.y + 0.5)]), "from": Vector2.ONE * 0.11, "to": Vector2.ONE * 0.11, "kind": "cable", "solid": false})

	# --- Where it ends, and what lives on it -----------------------------------------------

	func _crown() -> void:
		for h in hubs:
			var top: float = h.high
			var a: float = thick(h, top)
			var others: Array = SOFT_CROWNS if idea.has("skin") else CROWNS
			var kind: String = idea.crown if h.n == 0 else others[(others.find(idea.crown) + h.n) % others.size()]
			var big: float = idea.hubs[h.n].crown
			match kind:
				"bloom":
					small.append({"what": "bloom", "at": Vector3(h.at.x, top - 0.6, h.at.y), "turn": h.start, "size": Vector3(a, big, a + big * 0.8), "n": int(idea.seed)})
				"needle":
					sweeps.append({"pts": PackedVector3Array([Vector3(h.at.x, top - 1.0, h.at.y), Vector3(h.at.x, top + big * 0.5, h.at.y), Vector3(h.at.x, top + big * 1.3, h.at.y)]), "from": Vector2.ONE * a * 1.1, "to": Vector2.ONE * 0.2, "kind": "finger", "solid": false})
				"hand", "lantern":
					var n := 6 if kind == "hand" else 10
					for i in n:
						var pts := PackedVector3Array()
						for k in 8:
							var t := k / 7.0
							var r: float = a * 1.05 + (big * 0.75 * t * t if kind == "hand" else a * 0.7 * sin(t * PI * 0.86))
							pts.append(_on(h, TAU * i / n + t * (0.5 if kind == "hand" else 0.9), r, top - 0.5 + big * t * (1.0 if kind == "hand" else 0.9)))
						sweeps.append({"pts": pts, "from": Vector2(0.8, 0.9) if kind == "hand" else Vector2(0.35, 0.5), "to": Vector2(0.25, 0.3), "kind": "finger", "solid": false})
					small.append({"what": "glow", "at": Vector3(h.at.x, top + big * 0.35, h.at.y), "turn": 0.4, "size": Vector3.ONE * a * (0.7 if kind == "hand" else 1.1), "n": 0})
				"ring":
					for j in 2:
						var pts := PackedVector3Array()
						for i in 21:
							var t := TAU * i / 20
							pts.append(Vector3(h.at.x, top + big * 0.62, h.at.y) + Vector3(cos(t) * big * 0.6, sin(t) * big * (0.62 if j == 0 else 0.3), sin(t) * big * (0.12 if j == 0 else 0.55)))
						sweeps.append({"pts": pts, "from": Vector2(0.7, 0.7) if j == 0 else Vector2(0.35, 0.35), "to": Vector2(0.7, 0.7) if j == 0 else Vector2(0.35, 0.35), "kind": "finger", "solid": false})
				"garden":
					small.append({"what": "big tree", "at": Vector3(h.at.x, top, h.at.y), "turn": 0.3, "size": Vector3(a * 1.5, big, a * 1.5), "n": 1})
				"slant":
					for i in 8:
						var t := TAU * (i + 0.5) / 8
						sweeps.append({"pts": PackedVector3Array([_on(h, t, a, top - 1.0), _on(h, t, a * 0.96, top + 1.0 + big * (0.5 + 0.5 * cos(t - h.start)))]), "from": Vector2(a * 0.78, 0.4), "to": Vector2(a * 0.7, 0.3), "kind": "finger", "solid": false})

	func _small() -> void:
		for d in decks:
			var h := hubs[d.hub]
			var ring := 0.0
			var a := 0.0
			var turn := rng.randf() * TAU
			while ring < TAU:
				a = turn + ring
				var out := reach(d, a)
				var room: float = out - d["in"]
				var wide := rng.randf_range(3.6, 5.2)
				var deep := rng.randf_range(3.4, 4.4)
				var r: float = out - deep * 0.5 - 1.5
				var free: bool = _is_free(h, d, a, wide / maxf(r, 1.0) * 0.6)
				if d.hall:
					if free and room > 6.5 and rng.randf() < 0.4:
						_tree(_on(h, a, d["in"] + 4.2, d.y))
					ring += 4.5 / out
				elif room > deep + 5.0 and free and rng.randf() < 0.78:
					small.append({"what": "house", "at": _on(h, a, r, d.y), "turn": -a - PI * 0.5, "size": Vector3(wide, rng.randf_range(2.7, 3.3) * (2.0 if rng.randf() < 0.35 else 1.0), deep), "n": rng.randi() % 997})
					_maybe_round()
					ring += (wide + rng.randf_range(1.2, 3.4)) / r
				else:
					if free and room > 4.9 and (d.green or rng.randf() < 0.35):
						_tree(_on(h, a, out - 1.5, d.y))
					ring += rng.randf_range(3.0, 5.0) / maxf(out, 4.0)
		for w in ways:
			if not w.get("street", false):
				continue
			var n: int = w.pts.size()
			for i in range(0 if w.get("ring", false) else 2, n if w.get("ring", false) else n - 2, 2):
				var p: Vector3 = w.pts[i]
				var next: Vector3 = w.pts[(i + 1) % n]
				var side := (next - p).cross(Vector3.UP).normalized()
				for s: float in [-1.0, 1.0]:
					var at: Vector3 = p + side * s * (w.wide * 0.5 - 1.75)
					if ways.any(func(o: Dictionary) -> bool: return not is_same(o, w) and (Vector3(o.pts[0]).distance_to(at) < 5.0 or Vector3(o.pts[-1]).distance_to(at) < 5.0)):
						continue
					if rng.randf() < 0.62:
						small.append({"what": "house", "at": at, "turn": atan2(side.x, side.z) + (PI if s > 0.0 else 0.0), "size": Vector3(rng.randf_range(3.6, 5.0), rng.randf_range(2.7, 3.2) * (2.0 if rng.randf() < 0.3 else 1.0), 2.9), "n": rng.randi() % 997})
						_maybe_round()
					elif rng.randf() < 0.7:
						_tree(at)

	func _maybe_round() -> void:
		if idea.has("skin") and rng.randf() < idea.skin.pods:
			small[-1].round = true

	func _tree(at: Vector3) -> void:
		small.append({"what": "tree", "at": at, "turn": rng.randf() * 1.5, "size": Vector3.ONE * rng.randf_range(0.8, 1.5), "n": rng.randi() % 5})

	## No house where somebody comes in.
	func _is_free(h: Dictionary, d: Dictionary, a: float, half: float) -> bool:
		if absf(angle_difference(a, d.land)) < half + 0.32 or absf(angle_difference(a, d.get("link", d.land))) < half + 0.2:
			return false
		for w in ways:
			if w.kind != "bridge":
				continue
			for p: Vector3 in [w.pts[0], w.pts[-1]]:
				var v: Vector2 = Vector2(p.x, p.z) - h.at
				if absf(p.y - d.y) < 1.5 and v.length() < d.out * 1.6 and absf(angle_difference(a, v.angle())) < half + (w.wide * 0.5 + 0.6) / maxf(v.length(), 1.0):
					return false
		return true

	# --- What can be walked on -------------------------------------------------------------

	## Floors of this deck under that spot?
	func on_deck(d: Dictionary, p: Vector2) -> bool:
		var v: Vector2 = p - hubs[d.hub].at
		var r: float = v.length()
		return r >= d["in"] - 0.15 and r <= d.out * 1.5 + d.off.length() + 1.0 and r <= reach(d, v.angle())


# --- An idea ------------------------------------------------------------------------------

## A first thought. All of it by chance, within what can stand.
static func thought(rng: RandomNumberGenerator, line: Array, line_of := "", likes := {}) -> Dictionary:
	var count: int = clampi(int(likes.hubs), 1, 3) if likes.has("hubs") else [1, 1, 2, 2, 3][rng.randi() % 5]
	var is_soft: bool = rng.randf() < likes.get("soft", 0.25)
	var idea := {"seed": rng.randi() % 1000000, "wide": snappedf(rng.randf_range(3.2, 4.0), 0.1), "steep": snappedf(rng.randf_range(0.125, STEEPEST), 0.005), "line": line, "line_of": line_of, "crown": CROWNS[rng.randi() % CROWNS.size()], "hubs": [], "moves": []}
	if is_soft:
		idea.skin = SoftMega.skin(likes.get("shape", {}), rng)
		idea.crown = SOFT_CROWNS[rng.randi() % SOFT_CROWNS.size()]
	var first := rng.randf() * TAU
	var tall := rng.randf_range(58.0, 118.0) if not likes.has("tall") else rng.randf_range(108.0, 128.0)
	for i in count:
		var at := Vector2.ZERO
		if i > 0:
			at = Vector2.from_angle(first + (i - 1) * rng.randf_range(1.6, 2.5)) * rng.randf_range(40.0, 54.0)
		var high: float = tall * [1.0, rng.randf_range(0.5, 0.72), rng.randf_range(0.36, 0.5)][i]
		high = maxf(high, 34.0)
		var thick: float = rng.randf_range(3.6, 5.0) * (1.0 if i == 0 else 0.88)
		var floors := []
		var y := rng.randf_range(CLEAR, CLEAR + 3.0)
		var step: float = rng.randf_range(7.0, 13.0) * maxf(high / 85.0, 1.0)
		while y < high - 5.0:
			floors.append(snappedf(y, 0.1))
			y += step * rng.randf_range(0.8, 1.25)
		idea.hubs.append({"at": [snappedf(at.x, 0.1), snappedf(at.y, 0.1)], "thick": snappedf(thick, 0.05), "taper": snappedf(rng.randf_range(0.62, 0.95), 0.01), "high": snappedf(high, 0.1), "dir": 1 if rng.randf() < 0.5 else -1, "start": snappedf(rng.randf() * TAU, 0.01), "coil": i == 0 or rng.randf() < 0.4,
			"hold": HOLDS[0] if rng.randf() < 0.65 else HOLDS[1], "floors": floors, "reach": snappedf(rng.randf_range(5.0, 15.0) * (1.0 if i == 0 else 0.75), 0.1), "wave": snappedf(maxf(rng.randf_range(-0.12, 0.2), 0.0), 0.01), "waves": rng.randi_range(3, 7), "twist": snappedf(rng.randf_range(0.0, 0.9), 0.01), "crown": snappedf(rng.randf_range(8.0, 17.0) * (1.0 if i == 0 else 0.6), 0.1)})
	if count > 1:
		idea.moves.append(_move("span", rng))
	var bag := MOVES.duplicate()
	bag.erase("span")
	for i in rng.randi_range(1, 3):
		var best := ""
		var most := -1.0
		for kind: String in bag:
			var w: float = rng.randf() * (1.0 + float(likes.get(kind, 0.0)) + (0.5 if is_soft and kind == "veil" else 0.0))
			if w > most:
				most = w
				best = kind
		bag.erase(best)
		for other: String in {"gather": ["reach", "halo", "drum", "terrace", "ribbon", "lean", "veil"], "reach": ["gather", "terrace", "drum", "veil"], "terrace": ["gather", "reach", "drum"], "drum": ["reach", "terrace", "gather", "veil"], "halo": ["gather", "ribbon"], "ribbon": ["gather", "halo", "veil"], "lean": ["gather", "leap", "veil"], "leap": ["lean"], "veil": ["gather", "reach", "drum", "ribbon", "lean"]}.get(best, []): # these two would argue
			bag.erase(other)
		idea.moves.append(_move(best, rng))
		if bag.is_empty():
			break
	idea.moves.sort_custom(func(a: Array, b: Array) -> bool: return ORDER.find(a[0]) < ORDER.find(b[0]))
	return idea

const ORDER := ["terrace", "gather", "hall", "reach", "halo", "ribbon", "span", "leap", "lean", "drum", "veil", "hang", "ribs"] # shapes first, then what holds on to them


static func _move(kind: String, rng: RandomNumberGenerator) -> Array:
	match kind:
		"halo": return [kind, snappedf(rng.randf_range(0.3, 1.0), 0.01), snappedf(rng.randf_range(0.0, 11.0), 0.1), snappedf(rng.randf_range(0.0, 0.09), 0.005), snappedf(rng.randf() * TAU, 0.01), snappedf([4.6, 5.4, 10.6][rng.randi() % 3], 0.1)]
		"gather": return [kind, rng.randi_range(5, 9), snappedf(rng.randf_range(9.0, 21.0), 0.1), snappedf(rng.randf_range(0.42, 0.68), 0.01), snappedf(rng.randf_range(4.0, 17.0), 0.1), snappedf([0.0, 0.35, 1.1, 1.6][rng.randi() % 4] * (1.0 if rng.randf() < 0.5 else -1.0), 0.01), snappedf(rng.randf_range(0.92, 1.12), 0.01)]
		"leap": return [kind, snappedf(rng.randf() * TAU, 0.01), snappedf(rng.randf_range(34.0, 56.0), 0.1), snappedf(rng.randf_range(0.8, 1.22), 0.01), snappedf([0.0, 9.0, 15.0][rng.randi() % 3], 0.1)]
		"terrace": return [kind, snappedf(rng.randf_range(13.0, 21.0), 0.1), snappedf(rng.randf() * TAU, 0.01), snappedf(rng.randf_range(0.35, 0.75), 0.01), 0, snappedf([0.0, 0.0, 0.3, 0.55][rng.randi() % 4], 0.01)]
		"hall": return [kind, rng.randi() % 3, rng.randi_range(2, 3), rng.randi() % 3]
		"reach": return [kind, snappedf(rng.randf_range(5.0, 13.0), 0.1), snappedf(rng.randf() * TAU, 0.01), snappedf([PI, 2.2, 0.8, PI * 0.5][rng.randi() % 4], 0.01), rng.randi() % 2]
		"span": return [kind, snappedf(rng.randf_range(-1.0, 1.0), 0.01), rng.randi_range(1, 3), snappedf(rng.randf(), 0.01), snappedf(rng.randf(), 0.01)]
		"ribs": return [kind, snappedf(rng.randf_range(4.0, 17.0), 0.1), snappedf(rng.randf_range(0.0, 0.5), 0.01)]
		"ribbon": return [kind, snappedf(rng.randf_range(0.0, 0.7), 0.01), rng.randi_range(1, 3), snappedf(rng.randf_range(1.0, 9.0), 0.1), snappedf(rng.randf() * TAU, 0.01), snappedf([5.0, 10.6, 10.6][rng.randi() % 3], 0.1)]
		"lean": return [kind, rng.randi_range(2, 4), snappedf(rng.randf() * TAU, 0.01), snappedf(rng.randf_range(22.0, 38.0), 0.1), snappedf(rng.randf_range(0.55, 0.85), 0.01)]
		"hang": return [kind, snappedf(rng.randf_range(9.0, 30.0), 0.1), snappedf(rng.randf_range(0.8, 1.6), 0.01), snappedf(rng.randf_range(6.0, 13.0), 0.1)]
		"veil": return [kind, rng.randi_range(4, 8) * 2, rng.randi_range(2, 5), snappedf(rng.randf_range(0.82, 0.97), 0.01), snappedf(rng.randf_range(0.75, 1.3), 0.01), 1.0 if rng.randf() < 0.6 else 0.0, rng.randi() % 2, snappedf(rng.randf_range(-0.9, 0.9), 0.01)]
		_: return ["drum", rng.randi_range(18, 36), snappedf(rng.randf_range(-2.2, 2.2), 0.01), snappedf(rng.randf_range(0.7, 0.98), 0.01), rng.randi() % 2]


## The same idea, a little different.
static func turned(idea: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out: Dictionary = idea.duplicate(true)
	match rng.randi() % 5:
		0:
			var i: int = rng.randi() % out.moves.size()
			out.moves[i] = _move(out.moves[i][0], rng)
		1:
			out.crown = (SOFT_CROWNS if out.has("skin") else CROWNS)[rng.randi() % CROWNS.size()]
			if out.has("skin"):
				SoftMega.changed(out.skin, rng)
		2:
			var h: Dictionary = out.hubs[rng.randi() % out.hubs.size()]
			h.reach = snappedf(clampf(h.reach * rng.randf_range(0.7, 1.4), 4.0, 17.0), 0.1)
			h.wave = snappedf(maxf(rng.randf_range(-0.12, 0.2), 0.0), 0.01)
		3:
			var h: Dictionary = out.hubs[0]
			h.taper = snappedf(rng.randf_range(0.62, 0.95), 0.01)
			h.crown = snappedf(rng.randf_range(8.0, 17.0), 0.1)
			h.hold = HOLDS[rng.randi() % 2]
		_:
			if out.hubs.size() > 1:
				var h: Dictionary = out.hubs[1 + rng.randi() % (out.hubs.size() - 1)]
				var at := Vector2(h.at[0], h.at[1]).rotated(rng.randf_range(-0.6, 0.6)) * rng.randf_range(0.9, 1.1)
				at = at.normalized() * clampf(at.length(), 40.0, 56.0)
				h.at = [snappedf(at.x, 0.1), snappedf(at.y, 0.1)]
			else:
				out.hubs[0].twist = snappedf(rng.randf_range(0.0, 0.9), 0.01)
	return out


## Many first thoughts, and then the best one again and again. likes: {move: how much}, from what he read. Returns the ideas worth having, best first.
static func think(rng: RandomNumberGenerator, line: Array, line_of := "", likes := {}, first := 14, again := 12) -> Array:
	var all := []
	for i in first:
		var idea := thought(rng, line, line_of, likes)
		all.append([judge(Form.new(idea)), idea])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0].all > b[0].all)
	for i in again:
		var from: Array = all[rng.randi() % mini(3, all.size())]
		var idea := turned(from[1], rng)
		var j := judge(Form.new(idea))
		if j.all > from[0].all:
			all[all.find(from)] = [j, idea]
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0].all > b[0].all)
	return all


## He holds it at arm's length and looks at it from two sides. Everything 0 to 1.
static func judge(f: Form) -> Dictionary:
	const CELL := 2.0
	var sky := 0.0
	var lead := 0.0
	var edge := 0.0
	for turn: float in [0.0, PI * 0.5]:
		var u := Vector2.from_angle(turn)
		var cells := {}
		var put := func(p: Vector3, half: Vector2) -> void:
			var x := Vector2(p.x, p.z).dot(u)
			for i in range(floori((x - half.x) / CELL), floori((x + half.x) / CELL) + 1):
				for k in range(maxi(floori((p.y - half.y) / CELL), 0), floori((p.y + half.y) / CELL) + 1):
					cells[Vector2i(i, k)] = true
		for h in f.hubs:
			for k in int(h.high / CELL):
				put.call(Vector3(h.at.x, k * CELL + 1.0, h.at.y), Vector2(f.inner(h, k * CELL) + (0.7 if h.hold == "cage" else -idea_wide(f)), 1.0))
		for d in f.decks:
			for i in 16:
				var a := TAU * i / 16
				var r := f.reach(d, a)
				for q: float in [0.5, 1.0]:
					var p: Vector2 = f.hubs[d.hub].at + Vector2.from_angle(a) * r * q
					put.call(Vector3(p.x, d.y, p.y), Vector2(1.6, STOREY if d.hall else 0.8))
		for w in f.ways:
			if w.kind in ["bridge", "ring"]:
				for p: Vector3 in w.pts:
					put.call(p, Vector2(1.5, 0.8))
		for s in f.sweeps:
			if s.kind in ["cable", "post"]:
				continue
			for i in range(1, s.pts.size()):
				for q: float in [0.0, 0.5]:
					put.call(s.pts[i].lerp(s.pts[i - 1], q), Vector2(s.from.x, 1.0) * 0.5)
		var from := Vector2i(1 << 20, 0)
		var to := -from
		for c: Vector2i in cells:
			from = Vector2i(mini(from.x, c.x), 0)
			to = Vector2i(maxi(to.x, c.x), maxi(to.y, c.y))
		# Sky inside: empty cells with something above them and on both sides.
		var tops := PackedInt32Array()
		var inside := 0
		for x in range(from.x, to.x + 1):
			var top := -1
			for y in range(to.y, -1, -1):
				if cells.has(Vector2i(x, y)):
					top = y
					break
			tops.append(top)
			for y in top:
				if not cells.has(Vector2i(x, y)):
					inside += 1
		var share: float = inside / maxf(inside + cells.size(), 1.0)
		sky += 0.5 * (1.0 - absf(share - 0.5) / 0.5)
		# One leader: how much of it reaches up near the top.
		var high_ones := 0
		var steps := 0.0
		for i in tops.size():
			high_ones += int(tops[i] > to.y * 0.72)
			if i > 0:
				steps += minf(absf(tops[i] - tops[i - 1]) / maxf(to.y, 1.0), 0.5)
		var part := high_ones / maxf(tops.size(), 1.0)
		lead += 0.5 * (clampf(part / 0.1, 0.0, 1.0) if part < 0.1 else clampf(1.0 - (part - 0.22) / 0.5, 0.0, 1.0))
		edge += 0.5 * clampf(steps / 3.2, 0.0, 1.0)
	var road := 0.0
	var streets := 0
	for w in f.ways:
		road += Form._long(w)
		streets += int(w.get("street", false))
	var houses := f.small.filter(func(s: Dictionary) -> bool: return s.what == "house").size()
	var big := clampf(f.high / 115.0, 0.0, 1.0)
	var alive := clampf(houses / 26.0, 0.0, 1.0)
	var bold := clampf((f.idea.moves.size() - 1) * 0.4 + streets * 0.3, 0.0, 1.0)
	bold -= minf(clashes(f) * 0.4, 2.0)
	return {"sky": sky, "leader": lead, "outline": edge, "small": alive, "way": clampf(road / 900.0, 0.0, 1.0), "size": big, "bold": bold,
		"all": sky * 1.3 + lead * 0.9 + edge * 1.0 + alive * 0.9 + big * 0.6 + bold * 0.6 + clampf(road / 900.0, 0.0, 1.0) * 0.3}


static func idea_wide(f: Form) -> float:
	return f.idea.wide


# --- What he understands -------------------------------------------------------------------

## Why something big works. pattern: words that show somebody writes about it. moves: what he can do with that himself.
const REASONS := {
	"leap": ["\\b(?:arch(?:es|ed)?|vault(?:s|ed)?|single span|clear span|catenary|parabol\\w+|gateway)\\b", "it goes over everything in one jump, and all of its weight runs down the curve into two feet"],
	"halo": ["\\b(?:ring|rings|circular|orbit\\w*|halo|wheel|torus|loops?|rotunda|round)\\b", "a ring has no front and no end, so your eye never gets out of it"],
	"gather": ["\\b(?:lattice|hyperbol\\w+|diagrid|exoskeleton|converg\\w+|tripod|legs|buttress\\w*|pylons?|waist)\\b", "many thin ones carry it together, and you can see every one of them working"],
	"terrace": ["\\b(?:terrac\\w+|stepped|setbacks?|ziggurat|pyramid\\w*|hillside|mountains?|tiers?|tiered)\\b", "it gets smaller toward the top, so it looks even higher than it is"],
	"hall": ["\\b(?:atrium|volumes?|stacked|boxes|blocks|enclosed|great hall|chambers?|dense|walled)\\b", "closed parts make the open parts feel open"],
	"reach": ["\\b(?:cantilever\\w*|overhang\\w*|project(?:s|ing) (?:out|over)|jut\\w*|counterweight|balanc\\w+)\\b", "it reaches further than you think it can, and something on the other side pulls"],
	"span": ["\\b(?:bridges?|sky ?(?:bridge|walk|way)s?|viaducts?|aqueducts?|connected by|linked by|twin towers|towers)\\b", "the space between two things belongs to it as well"],
	"ribs": ["\\b(?:ribs?|ribbed|colonnad\\w+|nave|rhythm\\w*|repeat\\w*|frames?|skelet\\w+|spine|arcades?)\\b", "the same thing again and again, a little different every time, pulls you along"],
	"drum": ["\\b(?:fins?|louv\\w+|screens?|slender columns|facade|cylind\\w+|fluted|veil|curtain wall|twist\\w*)\\b", "from one side it's a wall and from the other it isn't there"],
	"ribbon": ["\\b(?:spiral\\w*|heli\\w*x|helical|ramps?|winding|corkscrew|serpentine|coil\\w*)\\b", "the way up is the building, and it shows you everything before you get there"],
	"veil": ["\\b(?:organic|biomorphic|cocoon|nets?|mesh|webs?|membrane|free-?form|curv\\w+|flowing|bones?|corals?|tangled|woven|weav\\w+|roots?)\\b", "thin lines that lean on each other are stronger than a thick wall, and you can look through them"],
	"lean": ["\\b(?:lean\\w*|inclin\\w+|tilt\\w*|slant\\w*|diagonal\\w*|prop(?:s|ped)?|raking)\\b", "it looks as if it's falling, and it has been doing that for years"],
	"hang": ["\\b(?:hang\\w*|hung|suspend\\w*|suspension|cables?|stalactites?|upside.?down|invert\\w+|dangl\\w+)\\b", "nothing holds it from below, and you feel that in your stomach"],
}
const HUGE := "(?i)\\b(?:mega ?structures?|skyscrapers?|tallest|largest|highest|longest|colossal|gigantic|enormous|monumental|storeys|stories|bridges?|towers?|cathedral|dam|stadium|engineer\\w*|architect\\w*|structur\\w+|\\d+ ?(?:m|metres|meters|ft|feet) (?:tall|high|long|wide|above))\\b"


## What a page about something big teaches him: not how it looks, but why it works. {"name", "moves": {move: how much}, "because"}, or nothing.
static func understood(text: String, title: String) -> Dictionary:
	if Pastime._match(HUGE).search_all(text + " " + title).size() < 3:
		return {}
	var moves := {}
	var best := ""
	for kind: String in REASONS:
		var n := Pastime._match("(?i)" + REASONS[kind][0]).search_all(text).size() + 3 * Pastime._match("(?i)" + REASONS[kind][0]).search_all(title).size()
		if n > 0:
			moves[kind] = snappedf(minf(n / 3.0, 3.0), 0.1)
			if best == "" or moves[kind] > moves[best]:
				best = kind
	if best == "" or moves[best] < 0.6:
		return {}
	return {"name": Gate.cut(Gate.plain(title), 40), "moves": moves, "because": REASONS[best][1]}


static func is_understood(u: Variant) -> bool:
	return u is Dictionary and u.get("name") is String and u.get("because") is String and u.get("moves") is Dictionary and u.moves.keys().all(func(k: Variant) -> bool: return REASONS.has(k)) and u.moves.values().all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v))


## Words for something this big, when somebody orders one.
const ORDERS := "mega ?(?:structures?|builds?|build|city|tower|cities|buildings?)|sky ?(?:city|bridge|scraper city|scraper|street|town|village)|(?:flying|floating|hanging|vertical) (?:city|town|village|street|garden)|(?:city|town|village|street) in the (?:sky|air|clouds)|arcology|space elevator|(?:tower|stairs|stairway|bridge|road) to (?:the )?(?:sky|clouds?|heaven|moon|stars|space)|super ?(?:structure|tower)|giant (?:city|bridge|structure)|(?:giant|gigantic|huge|enormous|massive|colossal|mega) (?:organic|curv\\w+|soft\\w*|round\\w*|flowing|futuristic|twist\\w+|natural|biomorphic|alien) (?:\\w+ )?(?:structures?|builds?|buildings?|city|towers?|things?|skyscrapers?)|(?:giant|gigantic|enormous|massive|colossal) (?:builds?|structures?|\\w+ city)"


static func is_order(building: String) -> bool:
	return building != "" and Pastime._match("(?i)^(?:" + ORDERS + "|bridge)$").search(building) != null


## What the words of an order want from it: {move: how much, "hubs", "tall"}.
static func asked(words: String) -> Dictionary:
	var out := {}
	for kind: String in REASONS:
		if Pastime._match("(?i)" + REASONS[kind][0]).search(words):
			out[kind] = 50.0
	if Pastime._match("(?i)\\bbridge|two towers|twin").search(words):
		out.hubs = 2
	if Pastime._match("(?i)sky ?scraper(?! city)|\\b(?:one|single) tower|elevator|(?:tower|stair\\w*|road) to|mega ?tower|super ?tower").search(words):
		out.hubs = 1
	if Pastime._match("(?i)sky ?scraper").search(words):
		out.hall = 50.0
	if Pastime._match("(?i)garden|trees|green").search(words):
		out.terrace = 20.0
	if Pastime._match("(?i)as (?:high|tall|big) as|highest|tallest|to (?:the )?(?:sky|clouds?|heaven|moon|stars|space)|elevator|so (?:high|tall)|(?:super|really|very) (?:high|tall|big)|huge|giant|massive").search(words):
		out.tall = 1
	return out


# --- The line of something ------------------------------------------------------------------

## The outline of a thing, from left to right: how high it is there, 0 to 1. design: made of cubes, as {Vector3i: ...}.
static func line_from(cells: Dictionary, count := 9) -> Array:
	var low := Vector3i.MAX
	var top := -Vector3i.MAX
	for c: Vector3i in cells:
		low = low.min(c)
		top = top.max(c)
	if cells.is_empty() or top.y - low.y < 2:
		return []
	var along := 0 if top.x - low.x >= top.z - low.z else 2 # its long side
	var out := []
	for i in count:
		out.append(0.0)
	for c: Vector3i in cells:
		var t: float = (c[along] - low[along]) / maxf(top[along] - low[along], 1.0)
		var i := clampi(roundi(t * (count - 1)), 0, count - 1)
		out[i] = maxf(out[i], snappedf((c.y - low.y + 1.0) / (top.y - low.y + 1.0), 0.01))
	return out


## A line of his own.
static func any_line(rng: RandomNumberGenerator, count := 9) -> Array:
	var out := []
	var a := rng.randf_range(0.0, TAU)
	var f := rng.randf_range(0.4, 1.3)
	for i in count:
		out.append(snappedf(clampf(0.55 + 0.4 * sin(a + f * TAU * i / (count - 1.0)) + rng.randf_range(-0.1, 0.1), 0.1, 1.0), 0.01))
	return out


# --- The plan ------------------------------------------------------------------------------

static var _known := {}        # "seed ..." -> Form, the last few


static func form_of(plan: Dictionary) -> Form:
	var key := hash(var_to_str(plan.idea))
	if not _known.has(key):
		if _known.size() > 5:
			_known.erase(_known.keys()[0])
		_known[key] = Form.new(plan.idea)
	_known[key].plan = plan
	return _known[key]


## Around everything, with the middle where the idea has it: [x, y, w, h].
static func bounds(f: Form) -> Rect2:
	var r := Rect2(f.hubs[0].at, Vector2.ZERO)
	for h in f.hubs:
		r = r.merge(Rect2(h.at, Vector2.ZERO).grow(f.inner(h, 0.0) + 2.0))
	for d in f.decks:
		r = r.merge(Rect2(f.hubs[d.hub].at + d.off, Vector2.ZERO).grow(d.out * (1.0 + d.wave) + 1.0))
	for w in f.ways:
		for p: Vector3 in w.pts:
			r = r.expand(Vector2(p.x, p.z))
	for s in f.sweeps:
		for p: Vector3 in s.pts:
			r = r.expand(Vector2(p.x, p.z))
	var far := maxf(maxf(absf(r.position.x), absf(r.end.x)), maxf(absf(r.position.y), absf(r.end.y))) + 1.0
	return Rect2(-Vector2.ONE * far, Vector2.ONE * far * 2.0) # the middle of the plan is the middle of the idea


## What touches the ground: [[Rect2, can one walk there], ...], around its middle.
static func footprint(f: Form) -> Array:
	var out := []
	for h in f.hubs:
		var a := f.thick(h, 0.0)
		out.append([Rect2(h.at, Vector2.ZERO).grow(f.inner(h, 0.0) + 1.6), true])
		# the walls of the middle: a ring with one way in, so four pieces
		for q in _core_walls(f, h):
			out.append([q, false])
		if h.hold == "cage":
			for i in h.count:
				var p := f._on(h, h.columns + TAU * i / h.count, f.inner(h, 0.0) + 0.55, 0.0)
				out.append([Rect2(Vector2(p.x, p.z), Vector2.ZERO).grow(0.42), false])
		if h.coil: # under the first part of the road nobody fits
			for p: Vector3 in h.pts:
				if p.y > 0.4 and p.y < 2.2:
					out.append([Rect2(Vector2(p.x, p.z), Vector2.ZERO).grow(f.idea.wide * 0.36), false])
	for s in f.sweeps:
		if not s.solid:
			continue
		for i in range(1, s.pts.size()):
			var a: Vector3 = s.pts[i - 1]
			var b: Vector3 = s.pts[i]
			if minf(a.y, b.y) > 16.0:
				continue
			var n := maxi(ceili(a.distance_to(b) / 2.0), 1)
			for k in n:
				var p := a.lerp(b, (k + 0.5) / n)
				if p.y < 16.0:
					out.append([Rect2(Vector2(p.x, p.z), Vector2.ZERO).grow(maxf(s.from.x, s.from.y) * (0.5 if not f.idea.has("skin") else 0.72) + 0.2), p.y > 3.4])
	return out


static func _core_walls(f: Form, h: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var a := f.thick(h, 0.0)
	var into: float = h.start - h.dir * 0.95
	for i in 24:
		var t := TAU * i / 24
		if absf(angle_difference(t, into)) > 0.42:
			out.append(Rect2(h.at + Vector2.from_angle(t) * a, Vector2.ZERO).grow(0.35))
	return out


static func solids(plan: Dictionary) -> Array[Rect2]:
	var c := Blueprint.area_of(plan).get_center()
	var out: Array[Rect2] = []
	for row: Array in footprint(form_of(plan)):
		if not row[1]:
			out.append(Rect2(row[0].position + c, row[0].size))
	return out


## Ground that has to stay free of buildings, but can be walked on.
static func kept(plan: Dictionary) -> Array[Rect2]:
	var c := Blueprint.area_of(plan).get_center()
	var out: Array[Rect2] = []
	for row: Array in footprint(form_of(plan)):
		if row[1]:
			out.append(Rect2(row[0].position + c, row[0].size))
	return out


static func made(idea: Dictionary, at: Vector2, manner: Dictionary) -> Dictionary:
	var f := Form.new(idea)
	var r := bounds(f)
	return {"kind": "mega", "area": [at.x + r.position.x, at.y + r.position.y, r.size.x, r.size.y], "seed": idea.seed, "manner": manner, "quirks": [], "idea": idea,
		"openings": f.doors.map(func(d: Vector2) -> Array: return [snappedf(at.x + d.x, 0.01), snappedf(at.y + d.y, 0.01)])}


static func is_sound(p: Dictionary) -> bool:
	var i: Variant = p.get("idea")
	if p.has("moving") and not p.moving is bool:
		return false
	if not i is Dictionary or not i.has_all(["seed", "wide", "steep", "line", "line_of", "crown", "hubs", "moves"]) or not (CROWNS.has(i.crown) or SOFT_CROWNS.has(i.crown)) or i.has("skin") and not SoftMega.is_sound(i.skin) or not i.line_of is String:
		return false
	var number := func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)
	if not number.call(i.seed) or not number.call(i.wide) or not number.call(i.steep) or i.wide < 2.5 or i.wide > 6.0 or i.steep < 0.08 or i.steep > 0.2:
		return false
	if not i.line is Array or i.line.size() < 2 or i.line.size() > 40 or not i.line.all(number) or not i.hubs is Array or i.hubs.is_empty() or i.hubs.size() > 4 or not i.moves is Array or i.moves.size() > 6:
		return false
	for h: Variant in i.hubs:
		if not h is Dictionary or not h.get("at") is Array or h.at.size() != 2 or not h.at.all(number) or not h.get("floors") is Array or h.floors.is_empty() or h.floors.size() > 18 or not h.floors.all(number) or not HOLDS.has(h.get("hold")) or not h.get("coil") is bool:
			return false
		for key: String in ["thick", "taper", "high", "dir", "start", "reach", "wave", "waves", "twist", "crown"]:
			if not number.call(h.get(key)):
				return false
		if h.thick < 2.5 or h.thick > 8.0 or h.high < 20.0 or h.high > 140.0 or absf(h.dir) != 1 or h.reach > 30.0:
			return false
	var rng := RandomNumberGenerator.new()
	for m: Variant in i.moves:
		if not m is Array or m.is_empty() or not MOVES.has(m[0]) or m.size() != _move(m[0], rng).size() or not m.slice(1).all(number):
			return false
	return true


# --- Blocks --------------------------------------------------------------------------------

static func _put(out: Array, stage: int, at: Vector3, size: Vector3, color: Color, shade: float, lamp: float, cover: float, turned_as: Basis) -> void:
	out.append([stage, at, size, color, shade, lamp, cover, 0.0, roundi(at.y * 2.0), turned_as])


## Its long side goes along the way.
static func _along(way: Vector3, up := Vector3.UP) -> Basis:
	var z := way.normalized()
	var x := up.cross(z)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, z.cross(x), z)


static func blocks(plan: Dictionary) -> Array:
	var f := form_of(plan)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.seed)
	var c: Array = plan.manner.colors.map(func(v: Variant) -> Color: return Manner.quiet(Color(str(v))))
	var tone := func(y: float) -> Color: return c[0].lerp(c[1], clampf(y / maxf(f.high, 1.0), 0.0, 1.0) * 0.8) # from one color into the other, on the way up
	var light := func(y: float) -> float: return lerpf(0.5, 0.92, clampf(y / maxf(f.high, 1.0), 0.0, 1.0))
	var out := []
	for h in f.hubs:
		_core(out, f, h, tone, light, c)
	for s in f.sweeps:
		_sweep(out, f, s, tone, light, c)
	for d in f.decks:
		_floor(out, f, d, tone, light, c, rng)
	for s in f.small:
		_little(out, s, c, rng)
	var slabs := []
	var rails := []
	for w in f.ways:
		_road(slabs, rails, f, w, tone, light, c)
	var spots := _air(f)
	out = _carved(out, spots, 0.42)
	out.append_array(_carved(rails, spots, 0.12))
	out.append_array(slabs)
	# It grows from the bottom to the top, and every piece of it is finished, with its houses and lamps, before the next one goes on.
	var last := maxi(ceili(f.high / BAND), 1)
	for k: Array in out:
		var top: float = k[Blueprint.AT].y + absf(k[BASIS].z.y) * k[Blueprint.SIZE].z * 0.5 if k[Blueprint.SIZE].z > 6.0 else k[Blueprint.AT].y # what hangs needs something to hang from
		var band := clampi(int(top / BAND), 0, last - 1)
		k[Blueprint.SIDE] = band * 10 + int(k[Blueprint.STAGE])
		k[Blueprint.STAGE] = int(band * 6.0 / last)
	return Blueprint._in_order(out)


static func _core(out: Array, f: Form, h: Dictionary, tone: Callable, light: Callable, c: Array) -> void:
	if f.idea.has("skin"):
		SoftMega.core(out, f, h, tone, light, c)
		return
	var storeys := ceili(h.high / STOREY)
	for i in storeys:
		var y0 := i * STOREY
		var y1 := minf(y0 + STOREY, h.high)
		var mid := (y0 + y1) * 0.5
		var a := f.thick(h, mid)
		var wide := 2.0 * a * tan(PI / 8.0)
		for k in 8:
			var t: float = h.start + TAU * k / 8
			var face := Basis(Vector3.UP, -t + PI * 0.5)
			_put(out, 1, f._on(h, t, a - 0.18, mid), Vector3(wide - 0.3, y1 - y0, 0.3), tone.call(mid), light.call(mid) - 0.12, 0.0, PANES, face)
			var e := t + PI / 8
			_put(out, 1, f._on(h, e, a * 1.082 - 0.12, mid), Vector3(0.55, y1 - y0 + 0.02, 0.55), tone.call(mid), light.call(mid) + 0.08, 0.0, 0.0, Basis(Vector3.UP, -e))
		if i % 3 == 2:
			for k in 8:
				var t: float = h.start + TAU * k / 8
				_put(out, 1, f._on(h, t, a, y1), Vector3(wide + 0.1, 0.35, 0.5), tone.call(mid), light.call(mid) + 0.12, 0.0, 0.0, Basis(Vector3.UP, -t + PI * 0.5))
	_put(out, 5, Vector3(h.at.x, h.high + 0.1, h.at.y), Vector3(f.thick(h, h.high) * 1.9, 0.3, f.thick(h, h.high) * 1.9), tone.call(h.high), 0.95, 0.0, 0.0, Basis(Vector3.UP, h.start))
	if h.hold != "cage":
		return
	var top: float = f.top_deck(h).y if not f.top_deck(h).is_empty() else 0.0
	var n := ceili(top / (STOREY * 2.0))
	for i in n:
		var y0 := top * i / n
		var y1 := top * (i + 1) / n
		for k in h.count:
			var t: float = h.columns + TAU * k / h.count
			var p := f._on(h, t, f.inner(h, y0) + 0.55, y0)
			var q := f._on(h, t, f.inner(h, y1) + 0.55, y1)
			var strong := lerpf(0.75, 0.45, y0 / maxf(top, 1.0))
			_put(out, 1, (p + q) * 0.5, Vector3(strong, strong, p.distance_to(q)), tone.call(y0), light.call(y0) + 0.05, 0.0, 0.0, _along(q - p, Vector3(cos(t), 0, sin(t))))
			if i == 0:
				_put(out, 0, p + Vector3(0, 0.2, 0), Vector3(1.1, 0.4, 1.1), tone.call(0.0), 0.5, 0.0, 0.0, Basis(Vector3.UP, -t))


static func _sweep(out: Array, f: Form, s: Dictionary, tone: Callable, light: Callable, c: Array) -> void:
	var n: int = s.pts.size() - 1
	var stage: int = {"leg": 1, "arch": 1, "lean": 1, "arm": 2, "bow": 3, "post": 3, "rib": 4, "fin": 4}.get(s.kind, 5)
	for i in n:
		var a: Vector3 = s.pts[i]
		var b: Vector3 = s.pts[i + 1]
		var t := (i + 0.5) / n
		var thick: Vector2 = s.from.lerp(s.to, t)
		if s.has("slim"): # strong at its feet, thin at the top
			thick *= lerpf(1.0, s.slim, 1.0 - absf(t * 2.0 - 1.0))
		var mid := (a + b) * 0.5
		var hub: Vector2 = f.hubs[0].at
		for e in f.hubs:
			if e.at.distance_to(Vector2(mid.x, mid.z)) < hub.distance_to(Vector2(mid.x, mid.z)):
				hub = e.at
		var up := Vector3(mid.x - hub.x, 0, mid.z - hub.y)
		if s.kind in ["bow", "rib", "post"] or up.length() < 0.5:
			up = Vector3.UP if absf((b - a).normalized().y) < 0.9 else Vector3.RIGHT
		var turned_as := _along(b - a, up)
		var long := a.distance_to(b) + minf(thick.x, thick.y) * 0.35
		if f.idea.has("skin") and s.kind in ["leg", "arch", "lean", "finger", "rib", "arm", "bow"]:
			if s.solid: # and it stands in the ground like something that grew there
				thick *= 1.0 + 0.45 * exp(-mid.y / 4.0)
			SoftMega.round_one(out, stage, mid, b - a, thick, long, tone.call(f.high) if s.kind == "finger" else (c[2].lerp(tone.call(mid.y), 0.35) if s.kind == "rib" else tone.call(mid.y)), light.call(mid.y) + 0.03, up, PANES if s.kind == "lean" else 0.0)
			if s.kind in ["leg", "arch"] and thick.x > 0.9:
				_put(out, 6, mid + turned_as.y * (thick.y * 0.62 + 0.01), Vector3(0.16, 0.06, long * 0.9), Blueprint.GLOW.lerp(c[2], 0.35), 0.9, 0.75, 0.0, turned_as)
			continue
		match s.kind:
			"cable":
				_put(out, stage, mid, Vector3(thick.x, thick.y, a.distance_to(b)), c[2].lerp(Color.WHITE, 0.35), 0.8, 0.12, 0.0, turned_as)
			"leg", "arch":
				_put(out, stage, mid, Vector3(thick.x, thick.y, long), tone.call(mid.y), light.call(mid.y) + 0.04, 0.0, 0.0, turned_as)
				# a groove of light in its back, so one sees the line of it at night and from far away
				if thick.x > 0.9:
					_put(out, 6, mid + turned_as.y * (thick.y * 0.5 + 0.01), Vector3(0.16, 0.06, long * 0.86), Blueprint.GLOW.lerp(c[2], 0.35), 0.9, 0.75, 0.0, turned_as)
			"lean":
				_put(out, stage, mid, Vector3(thick.x, thick.y, a.distance_to(b) + 0.02), tone.call(mid.y), light.call(mid.y) - 0.04, 0.0, PANES, turned_as)
				for q: float in [-1.0, 1.0]:
					for r: float in [-1.0, 1.0]:
						_put(out, stage, mid + turned_as.x * q * thick.x * 0.5 + turned_as.y * r * thick.y * 0.5, Vector3(0.45, 0.45, long), tone.call(mid.y), light.call(mid.y) + 0.12, 0.0, 0.0, turned_as)
				if i % 2 == 1:
					_put(out, stage, b, Vector3(thick.x + 0.5, thick.y + 0.5, 0.35), tone.call(mid.y), light.call(mid.y) + 0.14, 0.0, 0.0, turned_as)
			"finger", "rib", "fin":
				_put(out, stage, mid, Vector3(thick.x, thick.y, long), tone.call(f.high) if s.kind == "finger" else c[2].lerp(tone.call(mid.y), 0.35), light.call(mid.y) + 0.06, 0.0, 0.0, turned_as)
			_:
				_put(out, stage, mid, Vector3(thick.x, thick.y, long), tone.call(mid.y), light.call(mid.y) - 0.02, 0.0, 0.0, turned_as)


static func _floor(out: Array, f: Form, d: Dictionary, tone: Callable, light: Callable, c: Array, rng: RandomNumberGenerator) -> void:
	if f.idea.has("skin"):
		SoftMega.deck(out, f, d, tone, light, c)
		return
	var h := f.hubs[d.hub]
	var n := clampi(roundi(TAU * d.out / 2.6), 16, 64)
	var stone: Color = tone.call(d.y)
	var bright: float = light.call(d.y)
	for i in n:
		var a := TAU * (i + 0.5) / n
		var r := f.reach(d, a)
		var ri: float = d["in"]
		var face := Basis(Vector3.UP, -a + PI * 0.5) # x along the edge, z outward
		var side := func(at: float) -> float: return 2.0 * at * tan(PI / n) + 0.06
		var cut := ri + (r - ri) * 0.55
		var edge := f.reach(d, a + TAU / n) + f.reach(d, a - TAU / n) - 2.0 * r
		_put(out, 2, f._on(h, a, (ri + cut) * 0.5, d.y - 0.2), Vector3(side.call(cut), 0.4, cut - ri + 0.04), stone.lerp(c[3], 0.25), bright - 0.02, 0.0, 0.0, face)
		var grass: bool = d.green and r - ri > 5.0 and not d.hall
		_put(out, 2, f._on(h, a, (cut + r) * 0.5, d.y - 0.2), Vector3(side.call(r), 0.4, r - cut + 0.04), Color.from_ok_hsl(0.33, 0.4, 0.4) if grass else stone.lerp(c[3], 0.25), 0.72 if grass else bright + 0.02, 0.0, 0.0, face)
		# the rim: thick, a line of light under it, and a wall one can lean on
		_put(out, 2, f._on(h, a, r - 0.15, d.y - 0.45), Vector3(side.call(r) + 0.1, 0.95, 0.5), stone, bright + 0.1, 0.0, 0.0, face)
		_put(out, 6, f._on(h, a, r + 0.06, d.y - 0.8), Vector3(side.call(r), 0.09, 0.14), Blueprint.GLOW, 1.0, 0.85, 0.0, face)
		if not d.hall or edge > 2.0:
			_put(out, 3, f._on(h, a, r - 0.2, d.y + 0.5), Vector3(side.call(r), 1.0, 0.16), stone, bright + 0.04, 0.0, 0.0, face)
		# under it: ribs that get thinner toward the edge
		if i % 3 == 0:
			var from := f._on(h, a, ri + 0.4, d.y - 1.5)
			var to := f._on(h, a, r - 0.6, d.y - 0.75)
			if from.distance_to(to) > 2.0:
				_put(out, 2, (from + to) * 0.5, Vector3(0.45, 1.1, from.distance_to(to)), stone, bright - 0.14, 0.0, 0.0, _along(to - from))
		if d.hall:
			var next: Dictionary = {}
			for e in f.decks:
				if e.hub == d.hub and e.i == d.i + 1:
					next = e
			if next.is_empty():
				continue
			var tall: float = next.y - d.y - 0.9
			var floors := maxi(roundi(tall / STOREY), 1)
			var wall := minf(r, f.reach(next, a)) - 0.75
			for k in floors:
				if k == 0 and i % 4 == 1: # a gate
					continue
				var y: float = d.y + tall * (k + 0.5) / floors
				_put(out, 4, f._on(h, a, wall, y), Vector3(side.call(wall), tall / floors - 0.12, 0.35), c[1].lerp(stone, 0.4), bright - 0.06, 0.0, PANES, face)
			if i % 2 == 0:
				var t := a - PI / n
				_put(out, 4, f._on(h, t, wall / cos(PI / n) + 0.12, d.y + tall * 0.5), Vector3(0.5, tall, 0.7), stone, bright + 0.1, 0.0, 0.0, Basis(Vector3.UP, -t + PI * 0.5))


## The way: a slab, a kerb with a light in it, and a wall to lean on where it goes down.
static func _road(out: Array, rails: Array, f: Form, w: Dictionary, tone: Callable, light: Callable, c: Array) -> void:
	var n: int = w.pts.size()
	var ring: bool = w.get("ring", false)
	var half: float = w.wide * 0.5
	for i in (n if ring else n - 1):
		var a: Vector3 = w.pts[i]
		var b: Vector3 = w.pts[(i + 1) % n]
		var mid := (a + b) * 0.5
		var turned_as := _along(b - a)
		var long := a.distance_to(b) + 0.12
		var stone: Color = c[3].lerp(tone.call(mid.y), 0.35)
		if mid.y < 0.05 and w.kind == "link":
			_put(out, 3, mid + Vector3(0, 0.02, 0), Vector3(w.wide, 0.04, long), stone, 0.8, 0.0, 0.0, turned_as)
			continue
		_put(out, 3, mid - turned_as.y * 0.17, Vector3(w.wide, 0.34, long), stone, light.call(mid.y) + (0.05 if i % 2 == 0 else 0.0), 0.0, 0.0, turned_as)
		if w.kind == "link":
			for s: float in [-1.0, 1.0]:
				_put(rails, 3, mid + turned_as.x * s * half + Vector3(0, 0.45, 0), Vector3(0.1, 0.9, long), stone, 0.85, 0.0, 0.0, turned_as)
			continue
		if w.get("street", false) and i % 2 == 0: # the road in the middle of a street
			_put(out, 3, mid + turned_as.y * 0.012, Vector3(0.14, 0.02, long * 0.7), Blueprint.GLOW, 0.9, 0.5, 0.0, turned_as)
		var belt: float = Movers.lanes(f.plan, w)
		if belt > 0.0 and Movers.moves(w, i): # keep right: one goes there, one comes back
			for s: float in [1.0, -1.0]:
				_put(out, 3, mid - turned_as.x * s * (belt * 0.5 + 0.05) + turned_as.y * 0.014, Vector3(belt - 0.04, 0.03, long - 0.1), Color("3d3f4a").lerp(stone, 0.22), 0.8, 0.0, Movers.ALONG, _along((b - a) * s))
				out[-1].append(Movers.UP)
		var hub: Vector2 = f.hubs[w.get("hub", 0)].at
		if w.kind == "bridge" and (_inside(f, a) or _inside(f, b)): # it's on a floor already
			continue
		for s: float in [-1.0, 1.0]:
			var p := mid + turned_as.x * s * (half - 0.08)
			if w.kind == "ramp" and _opens(f, w, p, mid, hub):
				continue
			if w.kind == "ring" and _bridge_ends(f, p, w.wide):
				continue
			_put(rails, 3, p + Vector3(0, 0.42, 0), Vector3(0.14, 0.95, long), stone, light.call(mid.y) + 0.08, 0.0, 0.0, turned_as)
			var outer: bool = Vector2(p.x, p.z).distance_to(hub) > Vector2(mid.x, mid.z).distance_to(hub) or w.kind == "bridge"
			if outer:
				_put(rails, 6, p + turned_as.x * s * 0.1 + Vector3(0, 0.05, 0), Vector3(0.08, 0.12, long), Blueprint.GLOW, 1.0, 0.95, 0.0, turned_as)


## Where the road comes past a floor there's no wall between them.
static func _opens(f: Form, w: Dictionary, p: Vector3, mid: Vector3, hub: Vector2) -> bool:
	if mid.y < 0.35:
		return true
	if Vector2(p.x, p.z).distance_to(hub) < Vector2(mid.x, mid.z).distance_to(hub):
		return false
	for d in f.decks:
		if d.hub == w.hub and absf(d.y - mid.y) < 0.12:
			return true
	return false


static func _inside(f: Form, p: Vector3) -> bool:
	return f.decks.any(func(d: Dictionary) -> bool: return absf(d.y - p.y) < 1.2 and f.on_deck(d, Vector2(p.x, p.z)))


## How many ways come too close to each other without meeting.
static func clashes(f: Form) -> int:
	var out := 0
	for i in f.ways.size():
		var w := f.ways[i]
		if not w.kind in ["bridge", "ring"]:
			continue
		for k in i:
			var o := f.ways[k]
			if not o.kind in ["bridge", "ring"] or not (w.get("loose", false) or o.get("loose", false)):
				continue
			for a: int in range(1, w.pts.size() - 1):
				var p: Vector3 = w.pts[a]
				for q: Vector3 in o.pts:
					if absf(p.y - q.y) < 3.4 and Vector2(p.x - q.x, p.z - q.z).length() < (w.wide + o.wide) * 0.5 + 0.5:
						out += 1
	return out


static func _bridge_ends(f: Form, p: Vector3, _wide: float) -> bool:
	for w in f.ways:
		if w.kind == "bridge":
			for e: Vector3 in [w.pts[0], w.pts[-1]]:
				if e.distance_to(p) < w.wide * 0.5 + 0.9:
					return true
	return false


## Houses, trees, lamps: only they say how big the rest is.
static func _little(out: Array, s: Dictionary, c: Array, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, s.turn)
	var z: Vector3 = s.size
	var put := func(p: Vector3, size: Vector3, color: Color, shade: float, lamp := 0.0, turned_as := Basis()) -> void:
		_put(out, 6, s.at + b * p, size, color, shade, lamp, 0.0, b * turned_as)
	match "pod" if s.get("round", false) else s.what:
		"pod": SoftMega.pod(put, z, s.n, c)
		"bloom": SoftMega.bloom(put, z, s.n, c)
		"drop": SoftMega.drop(out, put, z, c)
		"house":
			var walls: Color = [c[1], c[3], c[0].lerp(Color.WHITE, 0.3), c[2].lerp(c[3], 0.5)][s.n % 4]
			var roof: Color = c[2] if s.n % 3 != 0 else c[0]
			var t := 0.16
			put.call(Vector3(0, z.y * 0.5, -z.z * 0.5), Vector3(z.x, z.y, t), walls, 0.86)
			for q: float in [-1.0, 1.0]:
				put.call(Vector3(q * z.x * 0.5, z.y * 0.5, 0), Vector3(t, z.y, z.z), walls, 0.8)
				put.call(Vector3(q * (z.x * 0.25 + 0.3), z.y * 0.5, z.z * 0.5), Vector3(z.x * 0.5 - 0.6, z.y, t), walls, 0.92)
				put.call(Vector3(q * (z.x * 0.25 + 0.32), 1.5, z.z * 0.5 + 0.03), Vector3(0.62, 0.8, t), Blueprint.GLOW, 0.95, 0.8 if (s.n + int(q)) % 3 != 0 else 0.25)
				if z.y > 4.0:
					put.call(Vector3(q * (z.x * 0.25 + 0.1), z.y - 1.4, z.z * 0.5 + 0.03), Vector3(0.62, 0.8, t), Blueprint.GLOW, 0.95, 0.8 if s.n % 2 == 0 else 0.2)
			put.call(Vector3(0, (z.y + 2.2) * 0.5, z.z * 0.5), Vector3(1.24, z.y - 2.2, t), walls, 0.92)
			if s.n % 5 == 0: # a flat one, with something green on it
				put.call(Vector3(0, z.y + 0.08, 0), Vector3(z.x + 0.4, 0.2, z.z + 0.4), roof, 0.9)
				put.call(Vector3(z.x * 0.2, z.y + 0.45, 0), Vector3(1.2, 0.6, 1.2), Color.from_ok_hsl(0.33, 0.45, 0.45), 0.85)
			else:
				var up: float = 0.62 + (s.n % 4) * 0.09
				var long := z.z * 0.5 / cos(up) + 0.35
				for q: float in [-1.0, 1.0]:
					put.call(Vector3(0, z.y + tan(up) * z.z * 0.25 - 0.02, q * z.z * 0.25), Vector3(z.x + 0.5, 0.16, long), roof, 0.9 if q > 0.0 else 0.75, 0.0, Basis(Vector3.RIGHT, q * up))
				for k in 3: # what's under it, on both sides
					var part := (k + 0.5) / 3.0
					for q: float in [-1.0, 1.0]:
						put.call(Vector3(q * z.x * 0.5, z.y + tan(up) * z.z * 0.5 * part * 0.96, 0), Vector3(t, tan(up) * z.z / 6.0, z.z * (1.0 - part)), walls, 0.84)
				if s.n % 2 == 0:
					put.call(Vector3(z.x * 0.28, z.y + tan(up) * z.z * 0.5 + 0.2, -z.z * 0.12), Vector3(0.4, 1.1, 0.4), c[0], 0.6)
		"tree":
			var k: float = z.x
			var leaf := Color.from_ok_hsl(0.3 + 0.02 * s.n, 0.45, 0.42).lerp(c[2], 0.18 if s.n > 3 else 0.0)
			put.call(Vector3(0, 0.7 * k, 0), Vector3(0.22, 1.4, 0.22) * k, Color("6b5444"), 0.7)
			put.call(Vector3(0, 1.75 * k, 0), Vector3(1.5, 1.1, 1.5) * k, leaf, 0.78)
			put.call(Vector3(0.1, 2.55 * k, 0.05) , Vector3(1.0, 0.8, 1.0) * k, leaf, 0.95, 0.0, Basis(Vector3.UP, 0.5))
		"big tree":
			var trunk := Color("6b5444")
			put.call(Vector3(0, z.y * 0.25, 0), Vector3(z.x * 0.22, z.y * 0.5, z.x * 0.22), trunk, 0.7)
			for i in 9:
				var t := i * 2.4
				var r: float = z.x * (0.5 if i < 6 else 0.2)
				put.call(Vector3(cos(t) * r, z.y * (0.45 + 0.055 * i), sin(t) * r), Vector3.ONE * z.x * (0.75 - 0.04 * i), Color.from_ok_hsl(0.32 + 0.01 * (i % 3), 0.45, 0.42), 0.68 + 0.035 * i, 0.0, Basis(Vector3.UP, t))
		"hanging":
			var parts := maxi(roundi(z.y / 6.3), 1)
			for i in parts:
				var k := 1.0 - 0.16 * i * (3.0 / maxf(parts, 3.0))
				var tall := z.y / parts
				put.call(Vector3(0, -0.6 - tall * (i + 0.5), 0), Vector3(z.x * k, tall - 0.25, z.z * k), c[0].lerp(c[1], 0.5), 0.72, 0.0)
				out[-1][Blueprint.COVER] = PANES
				put.call(Vector3(0, -0.6 - tall * i - 0.1, 0), Vector3(z.x * k + 0.4, 0.28, z.z * k + 0.4), c[1], 0.92)
			put.call(Vector3(0, -0.7 - z.y, 0), Vector3(z.x * 0.4, 0.5, z.z * 0.4), Blueprint.GLOW, 1.0, 0.9)
			put.call(Vector3(0, -1.6 - z.y, 0), Vector3(0.14, 1.6, 0.14), c[2], 0.8)
		"glow":
			put.call(Vector3.ZERO, z, Blueprint.GLOW, 1.0, 1.0)


## Where there has to be air: over every way, and once around on every floor.
static func _air(f: Form) -> Dictionary:
	var spots := {}
	for w in f.ways:
		var n: int = w.pts.size()
		var road: float = w.wide if not w.get("street", false) else 4.4
		for i in (n if w.get("ring", false) else n - 1):
			var a: Vector3 = w.pts[i]
			var b: Vector3 = w.pts[(i + 1) % n]
			var across := (b - a).cross(Vector3.UP).normalized() * (road * 0.5 - 0.35)
			var k := maxi(ceili(a.distance_to(b) / 0.8), 1)
			for j in k + 1:
				var p := a.lerp(b, j / float(k))
				for s: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					for y: float in [0.35, 1.3, HEAD - 0.1]:
						var q := p + across * s + Vector3(0, y, 0)
						var key := Vector3i((q / CELL).floor())
						if not spots.has(key):
							spots[key] = []
						spots[key].append(q)
	for d in f.decks: # and once around on every floor
		for i in 72:
			var a := TAU * i / 72
			for r: float in [-0.4, 0.4]:
				for y: float in [0.35, 1.3, 2.1]:
					var q := f._on(f.hubs[d.hub], a, f.walk(d, a) + r, d.y + y)
					var key := Vector3i((q / CELL).floor())
					if not spots.has(key):
						spots[key] = []
					spots[key].append(q)
	return spots


## Whatever stands in a way is taken out again: nothing he builds may block a road. thin: how thick something counts at least.
static func _carved(all: Array, spots: Dictionary, thin: float) -> Array:
	return all.filter(func(k: Array) -> bool:
		var half: Vector3 = k[Blueprint.SIZE] * 0.5
		var turned_as: Basis = k[BASIS]
		var at: Vector3 = k[Blueprint.AT]
		var reach := (turned_as.x * half.x).abs() + (turned_as.y * half.y).abs() + (turned_as.z * half.z).abs()
		var low := Vector3i(((at - reach) / CELL).floor())
		var top := Vector3i(((at + reach) / CELL).floor())
		if (top.x - low.x + 1) * (top.y - low.y + 1) * (top.z - low.z + 1) > 60: # a cable is thin and long
			return true
		for x in range(low.x, top.x + 1):
			for y in range(low.y, top.y + 1):
				for z in range(low.z, top.z + 1):
					for q: Vector3 in spots.get(Vector3i(x, y, z), []):
						var v := (q - at) * turned_as # into its own room
						if absf(v.x) < maxf(half.x + 0.05, thin) and absf(v.y) < half.y + 0.05 and absf(v.z) < maxf(half.z + 0.05, thin):
							return false
		return true)


## Whether somebody would walk into it: walls and columns, not floors, roofs and cables.
static func is_wall(k: Array) -> bool:
	var s: Vector3 = k[Blueprint.SIZE]
	return s.y >= 0.75 and k[Blueprint.LAMP] <= 0.0 and minf(s.x, s.z) >= 0.09 and maxf(s.x, s.z) >= 0.3 and k[Blueprint.SIDE] % 10 != 2


## Boxes to bump into, in pieces of the city so that there's never much to look through: {Vector3i: [[at, size, basis], ...]}
static func walls(plan: Dictionary, all: Array) -> Dictionary:
	var out := {}
	for k: Array in all:
		if is_wall(k):
			var key := Vector3i((k[Blueprint.AT] / 14.0).floor())
			if not out.has(key):
				out[key] = []
			out[key].append([k[Blueprint.AT], k[Blueprint.SIZE], k[BASIS]])
	return out


# --- Finding room for it -----------------------------------------------------------------------

## The city goes on underneath, so only its feet need room. Where they'd all have some, or Vector2.INF. near: what it should stand around.
static func spot_for(world: World, f: Form, near: Vector2, rng: RandomNumberGenerator) -> Vector2:
	var feet := footprint(f)
	var ground := world.ground
	var reach := 0.0
	for r: Array in feet:
		reach = maxf(reach, maxf(maxf(-r[0].position.x, -r[0].position.y), maxf(r[0].end.x, r[0].end.y)))
	if ground.extent < reach + 75.0: # the world is as big as it has to be
		ground.grow(reach + 75.0)
	for i in 700: # further and further out
		var at := near + Vector2.from_angle(rng.randf() * TAU) * (18.0 + i * 0.2)
		at = Vector2(Halls.corner_of(Vector2i((at / Halls.TILE).round())))
		if feet.any(func(r: Array) -> bool: return Rect2(r[0].position + at, r[0].size).intersects(Town.LOBBY.grow(3.0))):
			continue
		if not feet.all(func(r: Array) -> bool: return ground.is_free(Rect2(r[0].position + at, r[0].size), 0.9)):
			continue
		var is_open := true # the four long ways stay open, however far they get one day
		for r: Array in feet:
			if not r[1] and (absf(r[0].get_center().x + at.x) < 6.0 or absf(r[0].get_center().y + at.y) < 6.0):
				is_open = false
				break
		if is_open:
			return at
	return Vector2.INF


## The middle of its first tower, in the world.
static func hub_of(plan: Dictionary) -> Vector2:
	return Blueprint.area_of(plan).get_center() + form_of(plan).hubs[0].at


## Four spots he puts a stake at: the ways in, and the feet that are the furthest out.
static func corners(plan: Dictionary) -> Array[Vector2]:
	var c := Blueprint.area_of(plan).get_center()
	var out: Array[Vector2] = []
	for r in solids(plan):
		var p := r.get_center()
		if out.size() < 4 and out.all(func(q: Vector2) -> bool: return q.distance_to(p) > 9.0):
			out.append(p)
	for i in 4:
		if out.size() < 4:
			out.append(c + Vector2.from_angle(i * PI * 0.5 + 0.7) * 9.5)
	return out
