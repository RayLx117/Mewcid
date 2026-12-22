class_name Moves
extends RefCounted
## How something moved on a page, as a path: where the moving part of the picture was, moment by moment, and how big.
## No idea what it was or why. But an animal can do the same with its body, and so can a thing it made.
## {"beat": seconds from one to the next, "path": [[right, up, size], ...]}, each about -1 to 1.

const MOST := 20
const LEAST := 6


## samples: small pictures of the same spot, beat seconds apart. Empty if nothing in particular moves there.
static func from_samples(samples: Array, beat: float) -> Dictionary:
	if samples.size() < LEAST or beat <= 0.0:
		return {}
	var small: Array[Image] = []
	var w := 24
	var h := clampi(roundi(w * float(samples[0].get_height()) / samples[0].get_width()), 6, 32)
	for s: Image in samples.slice(0, MOST):
		var p := s.duplicate() as Image
		p.convert(Image.FORMAT_RGB8)
		p.resize(w, h, Image.INTERPOLATE_BILINEAR)
		small.append(p)
	# What stays: for every spot the color it has most of the time. What differs from that is what moves.
	var stays: Array[Color] = []
	for y in h:
		for x in w:
			var r := []
			var g := []
			var b := []
			for p in small:
				var c := p.get_pixel(x, y)
				r.append(c.r)
				g.append(c.g)
				b.append(c.b)
			r.sort()
			g.sort()
			b.sort()
			stays.append(Color(r[r.size() / 2], g[g.size() / 2], b[b.size() / 2]))
	var path := []
	var seen := 0
	for p in small:
		var at := Vector2.ZERO
		var sum := 0.0
		for y in h:
			for x in w:
				var c := p.get_pixel(x, y)
				var k := stays[y * w + x]
				var off := maxf(absf(c.r - k.r) + absf(c.g - k.g) + absf(c.b - k.b) - 0.22, 0.0)
				at += Vector2(x + 0.5, y + 0.5) * off
				sum += off
		if sum < 0.6: # nothing to see in this one: it stays where it was
			path.append(path[-1].duplicate() if not path.is_empty() else [0.0, 0.0, 0.0])
			continue
		seen += 1
		at /= sum
		path.append([at.x / w * 2.0 - 1.0, 1.0 - at.y / h * 2.0, clampf(sum / (w * h) * 4.0, 0.0, 1.0)])
	if seen < LEAST - 1 or path.any(func(p: Array) -> bool: return p[2] > 0.95): # another picture altogether
		return {}
	# Around its own middle, and as big as it can.
	var middle := Vector2.ZERO
	for p: Array in path:
		middle += Vector2(p[0], p[1]) / path.size()
	var far := 0.0
	for p: Array in path:
		p[0] -= middle.x
		p[1] -= middle.y
		far = maxf(far, Vector2(p[0], p[1]).length())
	if far < 0.09:
		return {}
	for p: Array in path:
		p[0] = snappedf(p[0] / far, 0.01)
		p[1] = snappedf(p[1] / far, 0.01)
		p[2] = snappedf(p[2], 0.01)
	return {"beat": snappedf(clampf(beat, 0.08, 1.0), 0.01), "path": path}


static func is_sound(m: Variant) -> bool:
	if not m is Dictionary or not (m.get("beat") is float or m.get("beat") is int) or m.beat < 0.05 or m.beat > 1.0 or not m.get("path") is Array or m.path.size() < LEAST or m.path.size() > MOST:
		return false
	return m.path.all(func(p: Variant) -> bool: return p is Array and p.size() == 3 and p.all(func(v: Variant) -> bool: return (v is float or v is int) and absf(v) <= 1.5))


## Where it is at a moment: right, up, size. Forth and back again, so that it never jumps.
static func at(m: Dictionary, time: float) -> Vector3:
	var n: int = m.path.size() - 1
	var t := pingpong(time / m.beat, float(n))
	var i := mini(int(t), n - 1)
	var a: Array = m.path[i]
	var b: Array = m.path[i + 1]
	return Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), smoothstep(0.0, 1.0, t - i))


## In a few words: what it looks like.
static func told(m: Dictionary) -> String:
	var side := 0.0
	var up := 0.0
	for i in range(1, m.path.size()):
		side += absf(m.path[i][0] - m.path[i - 1][0])
		up += absf(m.path[i][1] - m.path[i - 1][1])
	var how := "from side to side" if side > up * 1.7 else ("up and down" if up > side * 1.7 else "around and around")
	return "it moves %s, just like I saw it" % how
