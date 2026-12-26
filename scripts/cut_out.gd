class_name CutOut
extends RefCounted
## Cuts the pieces of a character (see looks.gd) out of small cubes. Every piece belongs to a bone and is made around that bone's joint,
## so a hat sits on any head and a sleeve fits any arm. All of this can run on another thread: what comes out are lists for a mesh.

const U := 0.016 # metres of one cube
const BONES := ["hips", "chest", "head", "eyes", "arm", "fore", "hand", "leg", "shin", "foot", "tail", "back"]
const PAIRS := ["arm", "fore", "hand", "fist", "leg", "shin", "foot"]

# What a cube is: one of six colors, in one of four shades.
const A := 2
const A_DEEP := 0
const A_SOFT := 1
const A_HIGH := 3
const B := 6
const B_DEEP := 4
const B_SOFT := 5
const B_HIGH := 7
const SKIN := 10
const SKIN_DEEP := 8
const SKIN_SOFT := 9
const MARK := 14
const BLACK := 17
const WHITE := 22
enum {PUT, UNDER, PAINT, CUT} # how it goes on what is there: over it, only where nothing is, only where something is, away with it


class Cells:
	var c := {}
	var clip := AABB()

	func _each(low: Vector3, high: Vector3) -> Array:
		if clip.has_volume():
			low = low.max(clip.position)
			high = high.min(clip.end)
		return [Vector3i((low / U).floor()), Vector3i((high / U).ceil())]

	func _do(at: Vector3i, what: int, how: int) -> void:
		match how:
			PUT: c[at] = what
			UNDER:
				if not c.has(at):
					c[at] = what
			PAINT:
				if c.has(at):
					c[at] = what
			CUT: c.erase(at)

	## e: 2 is a ball, 4 a pebble, 12 almost a box.
	func blob(at: Vector3, half: Vector3, what: int, e := 2.0, how := PUT) -> Cells:
		var r := _each(at - half, at + half)
		for x in range(r[0].x, r[1].x):
			var fx := pow(absf((x + 0.5) * U - at.x) / half.x, e)
			if fx > 1.0:
				continue
			for z in range(r[0].z, r[1].z):
				var fz := fx + pow(absf((z + 0.5) * U - at.z) / half.z, e)
				if fz > 1.0:
					continue
				for y in range(r[0].y, r[1].y):
					if fz + pow(absf((y + 0.5) * U - at.y) / half.y, e) <= 1.0:
						_do(Vector3i(x, y, z), what, how)
		return self

	func box(low: Vector3, high: Vector3, what: int, how := PUT) -> Cells:
		var r := _each(low, high)
		if how in [PAINT, CUT] and Vector3(r[1] - r[0]).x * Vector3(r[1] - r[0]).y * Vector3(r[1] - r[0]).z > c.size(): # look at what there is instead
			var end := (r[1] as Vector3i).max(r[0] + Vector3i.ONE)
			for at: Vector3i in c.keys():
				if at.x >= r[0].x and at.y >= r[0].y and at.z >= r[0].z and at.x < end.x and at.y < end.y and at.z < end.z:
					_do(at, what, how)
			return self
		for x in range(r[0].x, maxi(r[1].x, r[0].x + 1)):
			for y in range(r[0].y, maxi(r[1].y, r[0].y + 1)):
				for z in range(r[0].z, maxi(r[1].z, r[0].z + 1)):
					_do(Vector3i(x, y, z), what, how)
		return self

	## From one end to the other, as thick as said at both.
	func rod(from: Vector3, to: Vector3, thick: float, thin: float, what: int, how := PUT) -> Cells:
		var most := Vector3.ONE * maxf(thick, thin)
		var r := _each(from.min(to) - most, from.max(to) + most)
		var way := to - from
		var long := maxf(way.length_squared(), 0.000001)
		for x in range(r[0].x, r[1].x):
			for y in range(r[0].y, r[1].y):
				for z in range(r[0].z, r[1].z):
					var p := Vector3(x + 0.5, y + 0.5, z + 0.5) * U
					var t := clampf((p - from).dot(way) / long, 0.0, 1.0)
					if p.distance_squared_to(from + way * t) <= pow(lerpf(thick, thin, t), 2.0):
						_do(Vector3i(x, y, z), what, how)
		return self

	## A round thing standing up, whatever its outline is: [height, radius] from below to above.
	func turned(at: Vector3, outline: Array, what: int, deep := 1.0, how := PUT) -> Cells:
		for i in outline.size() - 1:
			var y0 := floori((at.y + outline[i][0]) / U)
			var y1 := ceili((at.y + outline[i + 1][0]) / U)
			for y in range(y0, maxi(y1, y0 + 1)):
				var t := clampf(((y + 0.5) * U - at.y - outline[i][0]) / maxf(outline[i + 1][0] - outline[i][0], 0.0001), 0.0, 1.0)
				var wide: float = lerpf(outline[i][1], outline[i + 1][1], t)
				var n := ceili(wide / U) + 1
				var mid := Vector2(at.x, at.z) / U
				for x in range(floori(mid.x) - n, floori(mid.x) + n + 1):
					for z in range(floori(mid.y) - n, floori(mid.y) + n + 1):
						if Vector2(((x + 0.5) * U - at.x) / maxf(wide, 0.001), ((z + 0.5) * U - at.z) / maxf(wide * deep, 0.001)).length_squared() <= 1.0:
							_do(Vector3i(x, y, z), what, how)
		return self

	## A ring lying flat, or standing up (upright) and seen from the front.
	func ring(at: Vector3, wide: float, thick: float, what: int, upright := false, deep := 1.0, how := PUT) -> Cells:
		var reach := wide + thick
		var half := Vector3(reach, reach, thick) if upright else Vector3(reach, thick, reach * deep)
		var r := _each(at - half, at + half)
		for x in range(r[0].x, r[1].x):
			for y in range(r[0].y, r[1].y):
				for z in range(r[0].z, r[1].z):
					var p := Vector3(x + 0.5, y + 0.5, z + 0.5) * U - at
					var flat := Vector2(p.x, p.y) if upright else Vector2(p.x, p.z / deep)
					if Vector2(flat.length() - wide, p.z if upright else p.y).length() <= thick:
						_do(Vector3i(x, y, z), what, how)
		return self

	func both(paint: Callable) -> Cells: # the same on the right and on the left
		paint.call(1.0)
		paint.call(-1.0)
		return self

	func add(other: Dictionary, how := PUT) -> Cells:
		for at: Vector3i in other:
			_do(at, other[at], how)
		return self


## How long and thick everything is, from Looks.FORM. Metres.
static func measures(form: Dictionary) -> Dictionary:
	var t: float = form.tall
	var w: float = form.wide
	var l: float = form.limbs
	var h: float = form.head
	var thick := lerpf(1.0, w, 0.35) * l
	var m := {"hip": 0.79 * t, "thigh": 0.37 * t, "shin": 0.42 * t, "waist": 0.80 * t, "torso": 0.50 * t, "half": Vector3(0.158 * w, 0.27 * t, 0.105 * lerpf(1.0, w, 0.9)),
		"neck": 1.31 * t, "head": Vector3(0.222, 0.215, 0.2) * h, "arm": 0.05 * thick, "leg": 0.068 * thick, "upper": 0.25 * t, "fore": 0.24 * t}
	m.hip_x = maxf(0.086 * w, m.leg * 1.2)
	m.shoulder = Vector3(m.half.x + m.arm * 0.5, m.torso - 0.055 * t, 0.0)
	m.tall = m.neck + m.head.y * 2.0
	return m


## The head itself: half its size, how round it is, and where its middle is above the neck.
static func head_of(look: Dictionary) -> Dictionary:
	var m := measures(look.form)
	var half: Vector3 = m.head
	var e := 3.2
	match look.parts.head.kind:
		"round", "pumpkin": e = 2.1
		"block": e = 14.0
		"television":
			e = 14.0
			half *= Vector3(1.2, 0.95, 0.95)
		"long": half *= Vector3(0.88, 1.2, 0.95)
		"wide": half *= Vector3(1.25, 0.88, 1.0)
		"egg":
			e = 2.3
			half *= Vector3(1.05, 1.2, 1.05)
		"heart": half *= Vector3(1.12, 1.05, 0.85)
		"skull": e = 2.6
	return {"half": half, "e": e, "at": Vector3(0, half.y * 0.96, 0)}


## All cubes of one slot: [{"bone", "cells", "colors", "side"}]. side: 1 right, -1 left, 0 for what there is one of.
static func pieces(slot: String, look: Dictionary) -> Array:
	var p: Dictionary = look.parts[slot]
	if p.kind == "none":
		return []
	var m := measures(look.form)
	var h := head_of(look)
	if p.kind == "model":
		return _from_model(slot, p, m, h)
	var out := {} # bone -> Cells
	match slot:
		"skin": _skin(out, m)
		"head": out.head = _head(p.kind, h)
		"ears": _ears(out, p.kind, h)
		"tail": _tail(out, p.kind, m)
		"eyes", "mouth", "nose", "marks", "glasses": _face(out, slot, p.kind, h, look)
		"beard": _beard(out, p.kind, h, look)
		"hair": _hair(out, p.kind, h)
		"hat": _hat(out, p.kind, h)
		"top", "print": _top(out, slot, p.kind, m, look)
		"neck": _neck(out, p.kind, m)
		"hands": _hands(out, p.kind, m)
		"legs": _legs(out, p.kind, m)
		"shoes": _shoes(out, p.kind, m)
		"back": _back(out, p.kind, m)
	var skin: Dictionary = look.parts.skin
	var colors: Array[Color] = [_with(p, 0), _with(p, 1), _with(skin, 0), _with(skin, 1), Color("1b1a22"), Color("f4f2ee")]
	var all := []
	for bone: String in out:
		if out[bone].c.is_empty():
			continue
		for side: float in [1.0, -1.0] if bone in PAIRS else [0.0]:
			var cells: Dictionary = out[bone].c
			if side < 0.0:
				var other := {}
				for c: Vector3i in cells:
					other[Vector3i(-1 - c.x, c.y, c.z)] = cells[c]
				cells = other
			if slot in ["skin", "head"] and skin.kind != "plain":
				cells = _patterned(cells, skin.kind, _spot_of(bone, m, side), slot == "head")
			all.append({"bone": bone, "side": side, "cells": cells, "colors": colors})
	return all


## fx goes along in the alpha of the color, see soft_paint.gdshader.
static func _with(p: Dictionary, i: int) -> Color:
	var c := Color(p.colors[i])
	c.a = 0.94 - 0.25 * p.fx
	return c


static func _spot_of(bone: String, m: Dictionary, side: float) -> Vector3:
	var s: Vector3 = m.shoulder
	match bone:
		"chest": return Vector3(0, m.waist, 0)
		"head", "eyes": return Vector3(0, m.neck, 0)
		"arm": return Vector3(side * s.x, m.waist + s.y, 0)
		"fore": return Vector3(side * s.x, m.waist + s.y - m.upper, 0)
		"leg": return Vector3(side * m.hip_x, m.hip, 0)
		"shin": return Vector3(side * m.hip_x, m.hip - m.thigh, 0)
		"foot": return Vector3(side * m.hip_x, 0, 0)
	return Vector3(0, m.hip, 0)


static func mesh_of(piece: Dictionary) -> Array:
	return FineSkin.arrays(_as_skin(piece.cells), piece.colors, piece.get("unit", U), _low(piece.cells) * float(piece.get("unit", U)), null)


static func _low(cells: Dictionary) -> Vector3:
	var low := Vector3i.MAX
	for c: Vector3i in cells:
		low = low.min(c)
	return Vector3(low)


static func _as_skin(cells: Dictionary) -> Dictionary:
	var low := Vector3i(_low(cells))
	var bytes := PackedByteArray()
	for c: Vector3i in cells:
		var open := 0
		for s in 6:
			if not cells.has(c + Design.DIRECTIONS[s]):
				open |= 1 << s
		if open:
			var at := c - low
			bytes.append_array([at.x, at.y, at.z, cells[c], open])
	return {"bytes": bytes, "k": 1, "x": 0, "z": 0}


# --- The body ----------------------------------------------------------------------------------------

static func _skin(out: Dictionary, m: Dictionary) -> void:
	var half: Vector3 = m.half
	var chest := Cells.new()
	chest.blob(Vector3(0, m.torso * 0.62, 0), Vector3(half.x, m.torso * 0.42, half.z), SKIN, 3.4)
	chest.blob(Vector3(0, m.torso * 0.22, 0), Vector3(half.x * 0.88, m.torso * 0.36, half.z * 0.95), SKIN, 3.2)
	chest.rod(Vector3(0, m.torso * 0.9, 0), Vector3(0, m.neck - m.waist + 0.05, 0), m.arm * 1.05, m.arm * 1.05, SKIN)
	out.chest = chest
	out.hips = Cells.new().blob(Vector3(0, 0.0, 0), Vector3(half.x * 0.86, 0.085, half.z * 0.88), SKIN, 3.4)
	var arm: float = m.arm
	out.arm = Cells.new().rod(Vector3.ZERO, Vector3(0, -m.upper, 0), arm, arm * 0.88, SKIN)
	out.fore = Cells.new().rod(Vector3.ZERO, Vector3(0, -m.fore, 0), arm * 0.9, arm * 0.76, SKIN)
	out.leg = Cells.new().rod(Vector3(0, -0.02, 0), Vector3(0, -m.thigh, 0), m.leg, m.leg * 0.86, SKIN)
	out.shin = Cells.new().rod(Vector3.ZERO, Vector3(0, -m.shin + 0.06, 0), m.leg * 0.86, m.leg * 0.68, SKIN)


static func _marked(kind: String, p: Vector3) -> int:
	match kind:
		"light belly":
			return MARK if p.z < -0.02 and (p.x * p.x) / 0.0121 + pow(p.y - 1.0, 2.0) / 0.056 < 1.0 or p.z < -0.05 and p.y > 1.3 and absf(p.x) < 0.13 and p.y < 1.49 else -1
		"spots":
			var g := (p / 0.085).floor()
			var r := _any(g)
			return MARK if r < 0.6 and (p / 0.085 - g - Vector3.ONE * (0.4 + 0.2 * r)).length() < 0.36 else -1
		"stripes":
			return MARK if sin(p.y * 46.0 + absf(p.x) * 12.0 + sin(p.x * 31.0) * 0.5) > 0.42 and (p.z > -0.07 or absf(p.x) > 0.08) else -1
		"patches":
			return MARK if _any((p / 0.13 + Vector3(0.3, 0.1, 0.5)).floor()) < 0.34 else -1
		"scales":
			var row := floori(p.y / 0.04)
			var across := fposmod((p.x + p.z) / 0.055 + 0.5 * (row & 1), 1.0) - 0.5
			return MARK if fposmod(p.y / 0.04, 1.0) < 0.5 - 1.4 * absf(across) + 0.12 else -1
		"stars":
			var g := (p / 0.12).floor()
			var d := ((p / 0.12 - g - Vector3.ONE * 0.5) * 0.12 / U).round().abs()
			return MARK if _any(g) < 0.55 and d.x + d.y + d.z <= 2.0 and (d.x == 0.0 or d.y == 0.0) else -1
		"circuits":
			var a := (Vector3(p.x, p.y, 0) / 0.05).floor()
			var f := Vector2(fposmod(p.x, 0.05), fposmod(p.y, 0.05)) / U
			return MARK if (f.x < 1.0 and _any(a) < 0.55) or (f.y < 1.0 and _any(a + Vector3(7, 3, 1)) < 0.5) else -1
		"robot":
			if fposmod(p.y, 0.13) < U:
				return SKIN_DEEP
			return MARK if fposmod(p.y, 0.13) > 0.035 and fposmod(p.y, 0.13) < 0.035 + 1.5 * U and fposmod(p.x + 0.008, 0.08) < 1.2 * U else -1
		"half and half":
			return MARK if p.x > 0.0 else -1
	return -1


static func _any(g: Vector3) -> float:
	return fposmod(sin(g.x * 127.1 + g.y * 311.7 + g.z * 74.7) * 43758.5453, 1.0)


static func _patterned(cells: Dictionary, kind: String, spot: Vector3, is_head: bool) -> Dictionary:
	var out := {}
	for c: Vector3i in cells:
		var what: int = cells[c]
		if what == SKIN or (is_head and what == A):
			var other := _marked(kind, (Vector3(c) + Vector3.ONE * 0.5) * U + spot)
			what = other if other >= 0 else what
		out[c] = what
	return out


static func _head(kind: String, h: Dictionary) -> Cells:
	var o := Cells.new()
	var half: Vector3 = h.half
	var at: Vector3 = h.at
	match kind:
		"heart":
			for side: float in [1.0, -1.0]:
				o.blob(at + Vector3(side * half.x * 0.45, half.y * 0.35, 0), Vector3(half.x * 0.56, half.y * 0.62, half.z), A, 2.4)
			for i in 14:
				var t := i / 13.0
				o.blob(at + Vector3(0, half.y * (0.3 - 1.2 * t), 0), Vector3(half.x * (1.0 - 0.8 * t), half.y * 0.2, half.z * (1.0 - 0.25 * t)), A, 3.0)
		"egg":
			o.blob(at + Vector3(0, half.y * 0.25, 0), Vector3(half.x, half.y * 0.75, half.z), A, 2.2)
			o.blob(at, Vector3(half.x * 0.8, half.y, half.z * 0.85), A, 2.2)
		"pumpkin":
			for i in 8:
				var a := i * TAU / 8.0 + TAU / 16.0
				o.blob(at + Vector3(sin(a) * half.x * 0.48, 0, cos(a) * half.z * 0.48), Vector3(half.x * 0.56, half.y * 0.92, half.z * 0.56), A if i % 2 == 0 else A_SOFT, 2.2)
			o.rod(at + Vector3(0, half.y * 0.8, 0), at + Vector3(0.03, half.y * 1.25, 0), 0.03, 0.022, B)
		"television":
			o.blob(at, half, A, h.e)
			o.box(at + Vector3(-half.x * 0.82, -half.y * 0.72, -half.z), at + Vector3(half.x * 0.82, half.y * 0.8, -half.z + 0.03), B, PAINT)
			for side: float in [1.0, -1.0]:
				o.rod(at + Vector3(0, half.y, 0), at + Vector3(side * 0.12, half.y + 0.17, 0), 0.011, 0.009, B)
				o.blob(at + Vector3(side * 0.12, half.y + 0.18, 0), Vector3.ONE * 0.024, B_HIGH)
		"skull":
			o.blob(at + Vector3(0, half.y * 0.18, 0), Vector3(half.x, half.y * 0.82, half.z), A, 2.4)
			o.blob(at + Vector3(0, -half.y * 0.6, -half.z * 0.12), Vector3(half.x * 0.62, half.y * 0.42, half.z * 0.72), A, 5.0)
			for i in range(-3, 4):
				o.box(at + Vector3(i * 0.032 - 0.004, -half.y * 1.0, -half.z), at + Vector3(i * 0.032 + 0.004, -half.y * 0.66, 0), B, PAINT)
			o.box(at + Vector3(-0.02, -half.y * 0.34, -half.z * 1.1), at + Vector3(0.02, -half.y * 0.12, -half.z * 0.5), B, PAINT)
		_:
			o.blob(at, half, A, h.e)
	return o


## Where the front of the head is, looked at from the front: Vector2i -> z.
static func front_of(look: Dictionary) -> Dictionary:
	var out := {}
	var cells := {}
	var h := head_of(look)
	if look.parts.head.kind == "model":
		for p: Dictionary in _from_model("head", look.parts.head, measures(look.form), h):
			for c: Vector3i in p.cells: # its cubes are of another size
				var q := (Vector3(c) + Vector3.ONE * 0.5) * float(p.unit) / U
				for x in range(floori(q.x - 0.5 * p.unit / U), ceili(q.x + 0.5 * p.unit / U)):
					for y in range(floori(q.y - 0.5 * p.unit / U), ceili(q.y + 0.5 * p.unit / U)):
						cells[Vector3i(x, y, floori(q.z - 0.5 * p.unit / U))] = 1
	else:
		cells = _head(look.parts.head.kind, h).c
	for c: Vector3i in cells:
		var k := Vector2i(c.x, c.y)
		if c.z < out.get(k, 99):
			out[k] = c.z
	return out


## A small drawing on the front: one letter is one cube. at: its middle. raised: how many cubes it stands out.
static func _draw(o: Cells, front: Dictionary, art: Array, at: Vector2, ink: Dictionary, raised := 1, mirrored := false, deep := 1) -> void:
	var tall := art.size()
	var mid := Vector2i((at / U).round())
	for r in tall:
		var line: String = art[r]
		for i in line.length():
			if not ink.has(line[i]):
				continue
			var x := mid.x - line.length() / 2 + i
			var y := mid.y + tall / 2 - 1 - r
			if mirrored:
				x = -1 - x
			var k := Vector2i(x, y)
			if not front.has(k):
				continue
			for d in range(-deep + 1, raised + 1):
				o.c[Vector3i(x, y, front[k] - d)] = ink[line[i]]


static func _pair(o: Cells, front: Dictionary, art: Array, at: Vector2, ink: Dictionary, raised := 1) -> void:
	_draw(o, front, art, at, ink, raised)
	_draw(o, front, art, at, ink, raised, true)


const EYES := {
	"dots": [" ii ", "isii", "iiii", "iiii", " ii "],
	"round": [" wwww ", "wwiiww", "wiisiw", "wiiiiw", "wwiiww", " wwww "],
	"big": [" wwwwww ", "wwiiiiww", "wiissiiw", "wiissiiw", "wiibbiiw", "wiibbiiw", "wwiiiiww", " wwwwww "],
	"tall": [" iii ", "iissi", "iissi", "iiiii", "iiiii", "iiiii", "iiiii", " iii "],
	"sleepy": ["bbbbbb", "wiisiw", "wiiiiw", " wwww "],
	"happy": ["  ii  ", " iiii ", "ii  ii", "i    i"],
	"angry": ["b     ", "bbbb  ", "wiibbb", "wiisiw", " wiiw "],
	"sparkle": [" iiiiii ", "iissiiii", "iisssiii", "iiisiiii", "iiiiiiii", "ijjiisii", "ijjjjiii", " iiiiii "],
	"cat": ["  ii  ", " ibbi ", "iibbsi", "iibbii", "iibbii", " ibbi ", "  ii  "],
	"robot": ["gggggg", "gwwwwg", "gwggwg", "gwggwg", "gwwwwg", "gggggg"],
	"crosses": ["i   i", " i i ", "  i  ", " i i ", "i   i"],
	"buttons": [" iiii ", "iiiiii", "iibbii", "iibbii", "iiiiii", " iiii "],
	"spiral": [" iiiii ", "i     i", "i iii i", "i i i i", "i i   i", "i  iii "],
	"empty": [" iiiiii ", "iiiiiiii", "iiiiiiii", "iiiiiiii", "iiiiiii ", " iiiii  "],
}
const MOUTHS := {
	"smile": ["a      a", "aa    aa", " aaaaaa "],
	"grin": ["aaaaaaaaaa", "abbbbbbbba", " abbbbbba ", "  aaaaaa  "],
	"line": ["aaaaaa"],
	"open": [" aaaa ", "aaaaaa", "aakkaa", " kkkk "],
	"fangs": ["aaaaaaaaaa", " bb    bb ", " b      b "],
	"cat": ["a   aa   a", "a   aa   a", " aaa  aaa "],
	"sad": [" aaaaaa ", "aa    aa", "a      a"],
	"tongue": ["aaaaaaaa", " aappaa ", "   pp   ", "   pp   "],
	"tooth": ["aaaaaaaa", "   bb   ", "   bb   "],
	"stitches": ["b b b b b ", "aaaaaaaaaa", "b b b b b "],
	"crooked": ["      aa", "   aaaa ", "aaaa    "],
}
const PRINTS := {
	"heart": [" aa  aa ", "aaaaaaaa", "abaaaaaa", "aaaaaaaa", " aaaaaa ", "  aaaa  ", "   aa   "],
	"star": ["    aa    ", "    aa    ", "   aaaa   ", "aaaaaaaaaa", " aaaaaaaa ", "  aabbaa  ", "  aaaaaa  ", " aaa  aaa ", " aa    aa "],
	"bolt": ["    aaa ", "   aaa  ", "  aaa   ", " aaaaaa ", "   aaa  ", "  aaa   ", "  aa    ", "  a     "],
	"smile": ["  aaaa  ", " aaaaaa ", "aabaabaa", "aabaabaa", "aaaaaaaa", "abaaaaba", " abbbba ", "  aaaa  "],
	"skull": ["  aaaa  ", " aaaaaa ", "aabaabaa", "aabaabaa", "aaaaaaaa", " aaaaaa ", " a aa a ", " a aa a "],
	"wave": ["          ", "  aaaa    ", " aa  aa   ", "aa    aa a", "       aaa", "bbbb  bbbb", "  bbbb    "],
	"cross": ["  aa  ", "  aa  ", "aaaaaa", "aaaaaa", "  aa  ", "  aa  "],
}


static func _face(out: Dictionary, slot: String, kind: String, h: Dictionary, look: Dictionary) -> void:
	var o := Cells.new()
	var front := front_of(look)
	var half: Vector3 = h.half
	var at: Vector3 = h.at
	var eye := Vector2(half.x * 0.42, at.y + half.y * 0.0)
	var low := Vector2(0, at.y - half.y * 0.42)
	match slot:
		"eyes":
			var ink := {"i": A, "w": B_HIGH, "b": BLACK, "s": WHITE, "j": A_HIGH, "g": BLACK, "k": BLACK}
			if kind == "robot":
				ink = {"w": A_HIGH, "g": B_DEEP}
			match kind:
				"cyclops": _draw(o, front, EYES.big, Vector2(0, eye.y + 0.02), ink, 2)
				"three":
					_pair(o, front, EYES.round, Vector2(half.x * 0.5, eye.y - 0.02), ink)
					_draw(o, front, EYES.round, Vector2(0, eye.y + half.y * 0.38), ink)
				"none": pass
				_: _pair(o, front, EYES[kind], eye, ink)
			var to := Vector3i(0, roundi(eye.y / U), 0)
			for c: Vector3i in o.c.keys():
				var what: int = o.c[c]
				o.c.erase(c)
				o.c[c - to + Vector3i(0, 1000, 0)] = what # not over one that hasn't been moved yet
			var moved := {}
			for c: Vector3i in o.c:
				moved[c - Vector3i(0, 1000, 0)] = o.c[c]
			o.c = moved
			out.eyes = o
			return
		"mouth":
			_draw(o, front, MOUTHS[kind], low, {"a": A, "b": B_HIGH, "k": A_DEEP, "p": B}, 1)
			if kind == "tongue":
				for c: Vector3i in o.c:
					if o.c[c] == B:
						o.c[c] = A_HIGH
		"nose":
			var z := float(front.get(Vector2i(0, roundi((at.y - half.y * 0.18) / U)), -8)) * U
			var tip := Vector3(0, at.y - half.y * 0.18, z)
			match kind:
				"button": o.blob(tip, Vector3(0.024, 0.018, 0.02), A, 3.0)
				"human":
					o.rod(tip + Vector3(0, 0.05, 0.004), tip + Vector3(0, 0, -0.018), 0.014, 0.024, A)
				"clown": o.blob(tip + Vector3(0, 0, -0.02), Vector3.ONE * 0.044, A, 2.0)
				"snout":
					o.blob(tip + Vector3(0, -0.028, -0.02), Vector3(0.078, 0.054, 0.075), A, 2.6)
					o.blob(tip + Vector3(0, 0.0, -0.088), Vector3(0.03, 0.022, 0.022), B if look.parts.nose.colors[1] != look.parts.nose.colors[0] else BLACK, 3.0)
				"pig":
					o.blob(tip + Vector3(0, -0.01, -0.02), Vector3(0.062, 0.046, 0.045), A_HIGH, 3.0)
					for side: float in [1.0, -1.0]:
						o.blob(tip + Vector3(side * 0.024, -0.01, -0.066), Vector3(0.011, 0.018, 0.016), B_DEEP, 3.0)
				"beak":
					o.rod(tip + Vector3(0, 0.0, 0.0), tip + Vector3(0, -0.02, -0.12), 0.05, 0.012, A)
					o.box(tip + Vector3(-0.06, -0.026, -0.14), tip + Vector3(0.06, -0.018, 0.0), B, PAINT)
				"long": o.rod(tip, tip + Vector3(0, -0.015, -0.17), 0.026, 0.018, A)
				"carrot":
					o.rod(tip, tip + Vector3(0, -0.01, -0.18), 0.032, 0.008, A)
					for i in 4:
						o.box(tip + Vector3(-0.04, -0.04, -0.03 - i * 0.04), tip + Vector3(0.0, 0.04, -0.022 - i * 0.04), B, PAINT)
		"marks":
			var ink := {"a": A, "b": B, "l": A_HIGH}
			match kind:
				"blush": _pair(o, front, ["aaaaa", "aaaaa", "aaaaa"], Vector2(half.x * 0.6, at.y - half.y * 0.26), ink, 0)
				"freckles": _pair(o, front, ["a  a ", "  a  ", "a   a"], Vector2(half.x * 0.52, at.y - half.y * 0.22), ink, 0)
				"scar": _draw(o, front, ["a  ", " a ", "aaa", " a ", "aaa", " a ", "  a"], Vector2(half.x * 0.62, eye.y - half.y * 0.02), ink, 1)
				"whiskers": _pair(o, front, ["   aa", "aaa  ", "     ", "aaaaa"], Vector2(half.x * 0.68, at.y - half.y * 0.32), ink)
				"paint": _pair(o, front, ["aaaaa", "     ", "bbbbb"], Vector2(half.x * 0.58, at.y - half.y * 0.28), ink, 0)
				"tears": _pair(o, front, [" a ", " a ", "ala", "ala", " a "], Vector2(half.x * 0.46, at.y - half.y * 0.38), ink)
				"mask":
					for k: Vector2i in front:
						var p := (Vector2(k) + Vector2.ONE * 0.5) * U
						var d := Vector2((absf(p.x) - half.x * 0.5) / (half.x * 0.52), (p.y - eye.y + absf(p.x) * 0.25 - 0.02) / (half.y * 0.32)).length()
						if d < 1.0:
							o.c[Vector3i(k.x, k.y, front[k])] = A
						elif d < 1.25:
							o.c[Vector3i(k.x, k.y, front[k])] = B
				"moon": _draw(o, front, [" aa ", "aa  ", "a   ", "aa  ", " aa "], Vector2(0, at.y + half.y * 0.55), ink)
				"bandage": _draw(o, front, ["  aa  ", "  aa  ", "aabbaa", "aabbaa", "  aa  ", "  aa  "], Vector2(half.x * 0.62, at.y - half.y * 0.28), ink)
		"glasses":
			var z := -half.z - 0.012
			for k in [-3, 0, 3]:
				z = minf(z, float(front.get(Vector2i(roundi(eye.x / U) + k, roundi(eye.y / U)), 0)) * U - 0.026)
			var temple := func(what: int) -> void:
				for side: float in [1.0, -1.0]:
					o.box(Vector3(side * (half.x + 0.008) - 0.008, eye.y - 0.004, z), Vector3(side * (half.x + 0.008) + 0.008, eye.y + 0.014, 0.01), what)
			var round_ones := kind in ["round", "goggles", "monocle"]
			match kind:
				"round", "square", "shades", "goggles", "red and blue", "hearts":
					var r := minf(half.x * 0.36, 0.085)
					for side: float in [1.0, -1.0]:
						var c := Vector3(side * eye.x, eye.y, z)
						if kind == "hearts":
							for dx: float in [-1.0, 1.0]:
								o.blob(c + Vector3(dx * r * 0.42, r * 0.25, 0), Vector3(r * 0.62, r * 0.62, 0.012), A, 2.0)
							o.rod(c + Vector3(0, r * 0.1, 0), c + Vector3(0, -r * 0.8, 0), r * 0.62, 0.012, A)
							var flat := {}
							for q: Vector3i in o.c:
								flat[Vector3i(q.x, q.y, roundi(z / U))] = A
							o.c = flat
						elif round_ones:
							if kind == "goggles":
								o.rod(c + Vector3(0, 0, 0.03), c - Vector3(0, 0, 0.012), r + 0.012, r + 0.012, A)
							else:
								o.ring(c, r, 0.011, A, true)
							if kind == "goggles":
								o.blob(c - Vector3(0, 0, 0.09), Vector3(r * 0.8, r * 0.8, 0.02), B, 2.0)
								o.box(Vector3(c.x - 0.2, c.y - 0.2, z - 0.03 - U), Vector3(c.x + 0.2, c.y + 0.2, z - 0.012), B, PAINT)
								for q: Vector3i in o.c.keys():
									if (q.z + 0.5) * U < z - 0.04:
										o.c.erase(q)
						else:
							o.box(c + Vector3(-r, -r * 0.7, -0.006), c + Vector3(r, r * 0.7, 0.008), A)
							var glass := B if kind == "shades" else (B if side > 0.0 else A_HIGH)
							if kind == "square":
								o.box(c + Vector3(-r + U, -r * 0.7 + U, -0.02), c + Vector3(r - U, r * 0.7 - U, 0.02), 0, CUT)
							elif kind == "shades":
								o.box(c + Vector3(-r + U, -r * 0.7 + U, -0.02), c + Vector3(r - U, r * 0.7 - U, 0.02), glass, PAINT)
							else:
								o.box(c + Vector3(-r + U, -r * 0.7 + U, -0.02), c + Vector3(r - U, r * 0.7 - U, 0.02), B_HIGH if side > 0.0 else 3, PAINT)
					o.box(Vector3(-eye.x + r - 0.01, eye.y, z), Vector3(eye.x - r + 0.01, eye.y + 0.014, z + 0.012), A)
					temple.call(A)
				"monocle":
					o.ring(Vector3(eye.x, eye.y, z), 0.062, 0.011, A, true)
					o.rod(Vector3(eye.x + 0.05, eye.y - 0.05, z), Vector3(half.x * 0.9, at.y - half.y * 0.9, z * 0.7), 0.009, 0.009, B)
				"visor":
					o.blob(Vector3(0, eye.y, 0), Vector3(half.x + 0.03, 0.06, -z + 0.012), A, 5.0)
					o.box(Vector3(-0.5, -0.5, 0.02), Vector3(0.5, 0.7, 0.6), 0, CUT)
					o.box(Vector3(-half.x * 0.86, eye.y - 0.022, -0.6), Vector3(half.x * 0.86, eye.y + 0.022, -half.z * 0.5), B_HIGH, PAINT)
				"patch":
					var c := Vector3(eye.x, eye.y, z)
					o.blob(c + Vector3(0, 0, 0.006), Vector3(0.062, 0.058, 0.016), A, 2.6)
					for i in 30:
						var x := lerpf(-half.x, half.x, i / 29.0)
						var y := eye.y + (x + half.x) * 0.0 + (x - eye.x) * 0.22 + 0.03
						var k := Vector2i(floori(x / U), floori(y / U))
						if front.has(k):
							o.c[Vector3i(k.x, k.y, front[k] - 1)] = B
	out.head = o


static func _ears(out: Dictionary, kind: String, h: Dictionary) -> void:
	var o := Cells.new()
	var half: Vector3 = h.half
	var at: Vector3 = h.at
	for s: float in [1.0, -1.0]:
		var side := at + Vector3(s * half.x, 0, 0.01)
		var top := at + Vector3(s * half.x * 0.62, half.y * 0.72, 0.02)
		match kind:
			"human":
				o.blob(side + Vector3(s * 0.008, -0.01, 0.0), Vector3(0.026, 0.05, 0.036), A, 2.4)
				o.blob(side + Vector3(s * 0.03, -0.01, -0.02), Vector3(0.012, 0.024, 0.016), B, 2.0, PAINT)
			"elf":
				o.rod(side + Vector3(-s * 0.01, -0.02, 0), side + Vector3(s * 0.12, 0.1, 0.03), 0.042, 0.01, A)
				o.rod(side + Vector3(s * 0.01, -0.01, -0.035), side + Vector3(s * 0.09, 0.075, -0.005), 0.016, 0.008, B, PAINT)
			"cat", "fox":
				var tall := 0.13 if kind == "cat" else 0.19
				for i in 12:
					var t := i / 11.0
					o.blob(top + Vector3(s * 0.02 * t, -0.03 + tall * t, 0.01), Vector3(0.068 * (1.0 - t) + 0.008, 0.016, 0.032 * (1.0 - t) + 0.01), A if t < 0.8 or kind == "cat" else B, 2.4)
					if t > 0.12 and t < 0.76:
						o.box(top + Vector3(s * 0.02 * t - 0.04 * (1.0 - t), -0.03 + tall * t - 0.008, -0.06), top + Vector3(s * 0.02 * t + 0.04 * (1.0 - t), -0.03 + tall * t + 0.008, -0.01), B, PAINT)
			"bear", "mouse":
				var r := 0.062 if kind == "bear" else 0.115
				var c := top + Vector3(s * r * 0.45, r * 0.5, 0.01)
				o.blob(c, Vector3(r, r, 0.03), A, 2.2)
				o.blob(c + Vector3(0, -0.004, -0.03), Vector3(r * 0.62, r * 0.62, 0.02), B, 2.0, PAINT)
			"bunny":
				var c := top + Vector3(-s * half.x * 0.2, 0.12, 0.01)
				o.blob(c, Vector3(0.045, 0.18, 0.028), A, 2.4)
				o.blob(c + Vector3(0, 0.0, -0.028), Vector3(0.024, 0.13, 0.018), B, 2.2, PAINT)
			"horns":
				o.rod(top + Vector3(0, -0.02, 0), top + Vector3(s * 0.06, 0.06, 0), 0.034, 0.026, A)
				o.rod(top + Vector3(s * 0.06, 0.06, 0), top + Vector3(s * 0.05, 0.15, 0.0), 0.026, 0.007, B)
			"ram":
				var last := side + Vector3(-s * 0.01, 0.09, 0.0)
				for i in 16:
					var a := i / 15.0 * 4.9
					var r := lerpf(0.095, 0.03, i / 15.0)
					var next := side + Vector3(s * (0.02 + 0.05 * i / 15.0), 0.0 + cos(a) * r, 0.03 + sin(a) * r)
					if i > 0:
						o.rod(last, next, lerpf(0.036, 0.016, i / 15.0), lerpf(0.036, 0.014, i / 15.0), A if i % 3 else B)
					last = next
			"antlers":
				var a := top + Vector3(s * 0.02, 0.0, 0.02)
				var b := a + Vector3(s * 0.09, 0.13, 0.02)
				var c := b + Vector3(s * 0.01, 0.15, 0.0)
				o.rod(a, b, 0.02, 0.018, A).rod(b, c, 0.018, 0.01, A)
				o.rod(a.lerp(b, 0.55), a.lerp(b, 0.55) + Vector3(-s * 0.01, 0.11, -0.03), 0.014, 0.008, A)
				o.rod(b, b + Vector3(s * 0.1, 0.07, 0.0), 0.015, 0.008, A)
				o.rod(b.lerp(c, 0.55), b.lerp(c, 0.55) + Vector3(-s * 0.06, 0.07, 0), 0.012, 0.008, B)
			"antennas":
				o.rod(top + Vector3(-s * 0.04, 0, 0), top + Vector3(s * 0.03, 0.17, -0.02), 0.011, 0.009, A)
				o.blob(top + Vector3(s * 0.03, 0.19, -0.02), Vector3.ONE * 0.032, B)
			"fins":
				for i in 5:
					var a := lerpf(-0.6, 0.9, i / 4.0)
					o.rod(side, side + Vector3(s * 0.13 * cos(a), 0.13 * sin(a), 0.06), 0.018, 0.012, A if i % 2 == 0 else B)
				o.blob(side + Vector3(s * 0.04, 0.01, 0.02), Vector3(0.05, 0.07, 0.014), B, 2.0, UNDER)
			"unicorn":
				if s > 0.0:
					for i in 12:
						var t := i / 11.0
						o.blob(at + Vector3(0, half.y * 0.8 + 0.23 * t, -half.z * (0.62 + 0.5 * t)), Vector3(0.034, 0.016, 0.034) * Vector3(1.1 - t, 1, 1.1 - t) + Vector3(0.003, 0, 0.003), A if i % 3 else B, 2.0)
				o.blob(top + Vector3(s * 0.02, 0.02, 0.05), Vector3(0.03, 0.05, 0.022), A, 2.2)
	out.head = o


static func _tail(out: Dictionary, kind: String, m: Dictionary) -> void:
	var o := Cells.new()
	var from := Vector3(0, 0, 0) # the joint is at the back of the hips
	var line := []
	match kind:
		"cat": line = [[0.0, 0.0, 0.03, A], [-0.03, 0.12, 0.03, A], [0.03, 0.22, 0.029, A], [0.16, 0.27, 0.028, A], [0.28, 0.25, 0.026, A], [0.36, 0.2, 0.024, B]]
		"monkey": line = [[0.0, 0.0, 0.022, A], [-0.06, 0.14, 0.021, A], [0.02, 0.27, 0.02, A], [0.17, 0.3, 0.019, A], [0.25, 0.22, 0.018, A], [0.2, 0.15, 0.017, B], [0.14, 0.18, 0.016, B]]
		"fox", "raccoon": line = [[0.0, 0.02, 0.035, A], [-0.02, 0.12, 0.062, A], [0.02, 0.22, 0.082, A], [0.1, 0.31, 0.085, A], [0.2, 0.37, 0.07, A if kind == "raccoon" else B], [0.29, 0.38, 0.034, B]]
		"bunny": o.blob(from + Vector3(0, 0.01, 0.045), Vector3(0.062, 0.06, 0.056), A, 2.0)
		"lizard": line = [[0.0, 0.0, 0.06, A], [-0.14, 0.13, 0.05, A], [-0.3, 0.24, 0.038, A], [-0.42, 0.38, 0.026, A], [-0.44, 0.52, 0.012, B]]
		"dragon": line = [[0.0, 0.0, 0.075, A], [-0.12, 0.14, 0.064, A], [-0.24, 0.27, 0.05, A], [-0.28, 0.42, 0.036, A], [-0.2, 0.54, 0.022, A]]
		"devil": line = [[0.0, 0.0, 0.018, A], [-0.12, 0.13, 0.017, A], [-0.08, 0.27, 0.016, A], [0.08, 0.33, 0.015, A], [0.17, 0.3, 0.014, A]]
	for i in line.size() - 1:
		var a: Array = line[i]
		var b: Array = line[i + 1]
		o.rod(Vector3(0, a[0], a[1]), Vector3(0, b[0], b[1]), a[2], b[2], b[3])
	match kind:
		"raccoon":
			for c: Vector3i in o.c:
				if posmod(floori(((c.y * 0.8 + c.z) * U) / 0.055), 2) == 0:
					o.c[c] = B
		"dragon", "lizard":
			for i in (line.size() - 1) * 3 if kind == "dragon" else 0:
				var t := i / 3.0
				var a: Array = line[int(t)]
				var b: Array = line[int(t) + 1]
				var p := Vector3(0, lerpf(a[0], b[0], fmod(t, 1.0)), lerpf(a[1], b[1], fmod(t, 1.0)))
				o.rod(p, p + Vector3(0, a[2] + 0.05, 0.03), 0.018, 0.006, B)
			if kind == "dragon":
				o.rod(Vector3(0, -0.2, 0.54), Vector3(0, -0.1, 0.66), 0.045, 0.008, B)
		"devil":
			for s: float in [1.0, -1.0]:
				o.rod(Vector3(0, 0.17, 0.28), Vector3(s * 0.055, 0.17, 0.27), 0.018, 0.008, B)
			o.rod(Vector3(0, 0.17, 0.28), Vector3(0, 0.24, 0.33), 0.034, 0.006, B)
	out.tail = o


# --- Hair and hats ------------------------------------------------------------------------------------

## What covers the head, except the face. down: how far it comes down, 1 is the chin. fringe: how far over the forehead.
static func _cap(o: Cells, h: Dictionary, thick: float, down: float, fringe: float, what := A) -> void:
	var half: Vector3 = h.half + Vector3.ONE * thick
	var at: Vector3 = h.at
	var r := Vector3i((half / U).ceil())
	var mid := Vector3i((at / U).round())
	for x in range(-r.x, r.x):
		for y in range(-r.y, r.y):
			for z in range(-r.z, r.z):
				var p := Vector3(x + 0.5, y + 0.5, z + 0.5) * U
				var q := (p / half).abs()
				if pow(q.x, h.e) + pow(q.y, h.e) + pow(q.z, h.e) > 1.0:
					continue
				var line := lerpf(half.y * (0.62 - fringe), -half.y * down, smoothstep(-half.z * 0.55, half.z * 0.15, p.z))
				if p.y >= line:
					o.c[mid + Vector3i(x, y, z)] = what


static func _hair(out: Dictionary, kind: String, h: Dictionary) -> void:
	var o := Cells.new()
	var half: Vector3 = h.half
	var at: Vector3 = h.at
	var top := at + Vector3(0, half.y, 0)
	match kind:
		"buzz": _cap(o, h, 0.012, 0.25, -0.02)
		"short":
			_cap(o, h, 0.03, 0.35, 0.08)
			for i in range(-3, 4):
				o.rod(at + Vector3(i * half.x * 0.24, half.y * 0.86, -half.z * 0.72), at + Vector3(i * half.x * 0.26 + 0.015, half.y * (0.4 + 0.12 * (i & 1)), -half.z * 1.06), 0.03, 0.016, A if i & 1 else B)
		"side":
			_cap(o, h, 0.03, 0.35, 0.02)
			for i in 7:
				var t := i / 6.0
				o.rod(top + Vector3(half.x * 0.5, 0.0, -half.z * 0.5), at + Vector3(lerpf(half.x * 0.7, -half.x * 1.0, t), half.y * (0.62 - 0.35 * t), -half.z * (1.08 - 0.25 * t)), 0.04, 0.022, A if i % 3 else B)
		"messy":
			_cap(o, h, 0.03, 0.42, 0.06)
			for i in 34:
				var a := i * 2.4
				var up := 1.0 - i / 38.0
				var d := Vector3(cos(a) * sqrt(1.0 - up * up), up * 0.95 + 0.05, sin(a) * sqrt(1.0 - up * up))
				if d.z < -0.62 and d.y < 0.5:
					continue
				o.rod(at + d * half * 0.92, at + d * half * 1.12 + Vector3(sin(i * 5.0), 0.8 + sin(i * 3.0), cos(i * 7.0)) * 0.03, 0.034, 0.012, A if i % 3 else B)
		"spikes":
			_cap(o, h, 0.018, 0.35, 0.0)
			for i in 26:
				var a := i * 2.4
				var up := 1.0 - i / 30.0
				var d := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
				if d.z < -0.55 and d.y < 0.6:
					continue
				o.rod(at + d * half * 0.95, at + d * half * 0.95 + (d + Vector3(0, 0.35, 0.1)).normalized() * 0.13, 0.042, 0.006, A)
				o.rod(at + d * half * 0.95 + (d + Vector3(0, 0.35, 0.1)).normalized() * 0.09, at + d * half * 0.95 + (d + Vector3(0, 0.35, 0.1)).normalized() * 0.13, 0.018, 0.006, B, PAINT)
		"bob", "fringe", "long":
			var down := {"bob": 0.95, "fringe": 0.8, "long": 1.0}[kind] as float
			_cap(o, h, 0.035, down, 0.12 if kind != "fringe" else 0.42)
			if kind == "long":
				o.blob(at + Vector3(0, -half.y * 1.0, half.z * 0.55), Vector3(half.x * 1.06, half.y * 1.35, half.z * 0.62), A, 3.6, UNDER)
				o.box(at + Vector3(-0.5, -half.y * 2.5, -0.5), at + Vector3(0.5, -half.y * 1.95, 0.5), B, PAINT)
			elif kind == "bob":
				o.box(at + Vector3(-0.5, -half.y * 1.1, -0.5), at + Vector3(0.5, -half.y * 0.72, 0.5), B, PAINT)
			o.blob(at + Vector3(0, -half.y * 0.55, -half.z * 1.0), Vector3(half.x * 0.86, half.y * 1.05, half.z * 0.6), 0, 3.0, CUT)
			if kind == "fringe":
				_cap(o, {"half": half, "at": at, "e": h.e}, 0.03, -0.1, 0.42)
		"ponytail", "pigtails", "bun":
			_cap(o, h, 0.024, 0.45, 0.05)
			if kind == "ponytail":
				o.blob(at + Vector3(0, half.y * 0.6, half.z * 1.08), Vector3.ONE * 0.034, B)
				o.rod(at + Vector3(0, half.y * 0.6, half.z * 1.25), at + Vector3(0, -half.y * 0.3, half.z * 1.65), 0.058, 0.066, A)
				o.rod(at + Vector3(0, -half.y * 0.3, half.z * 1.65), at + Vector3(0, -half.y * 1.35, half.z * 1.45), 0.066, 0.014, A)
			elif kind == "pigtails":
				for s: float in [1.0, -1.0]:
					o.blob(at + Vector3(s * half.x * 1.06, half.y * 0.3, half.z * 0.3), Vector3.ONE * 0.034, B)
					o.rod(at + Vector3(s * half.x * 1.25, half.y * 0.22, half.z * 0.3), at + Vector3(s * half.x * 1.5, -half.y * 0.5, half.z * 0.2), 0.05, 0.056, A)
					o.rod(at + Vector3(s * half.x * 1.5, -half.y * 0.5, half.z * 0.2), at + Vector3(s * half.x * 1.35, -half.y * 1.3, half.z * 0.1), 0.056, 0.012, A)
			else:
				o.blob(top + Vector3(0, 0.055, half.z * 0.35), Vector3(0.09, 0.075, 0.09), A, 2.0)
				o.ring(top + Vector3(0, 0.005, half.z * 0.35), 0.062, 0.018, B)
		"afro":
			_cap(o, h, 0.14, 0.5, -0.05)
			_soften(o, 3)
		"curls":
			_cap(o, h, 0.03, 0.6, 0.06)
			for i in 60:
				var a := i * 2.4
				var up := 1.0 - i / 44.0
				var flat := sqrt(maxf(1.0 - up * up, 0.05))
				var d := Vector3(cos(a) * flat, up, sin(a) * flat)
				if d.z < -0.5 and d.y < 0.42:
					continue
				o.blob(at + d * half * 1.1, Vector3.ONE * 0.05, [A, A_SOFT, B][i % 3], 2.0)
		"mohawk":
			_cap(o, h, 0.008, 0.2, -0.05, A_DEEP)
			for i in 15:
				var a := lerpf(-1.05, 1.9, i / 14.0)
				var d := Vector3(0, cos(a), sin(a))
				var tall := 0.15 * sin(PI * clampf((i + 2) / 18.0, 0.0, 1.0)) + 0.04
				o.rod(at + d * half * 0.95, at + d * (half + Vector3.ONE * tall), 0.034, 0.02, A)
				o.rod(at + d * (half + Vector3.ONE * tall * 0.65), at + d * (half + Vector3.ONE * tall), 0.026, 0.02, B)
		"flat top":
			_cap(o, h, 0.018, 0.3, 0.0)
			o.blob(top + Vector3(0, 0.02, 0.0), Vector3(half.x * 0.96, 0.12, half.z * 0.98), A, 9.0)
			o.box(top + Vector3(-0.5, 0.11, -0.5), top + Vector3(0.5, 0.16, 0.5), B, PAINT)
		"flames":
			_cap(o, h, 0.02, 0.4, 0.05)
			for i in 26:
				var a := i * 2.4
				var r := sqrt(i / 26.0) * 0.95
				var foot := at + Vector3(cos(a) * r * half.x, half.y * sqrt(maxf(1.0 - r * r, 0.0)) * 0.9, sin(a) * r * half.z)
				var tall := 0.26 * (1.0 - r * 0.6) * (0.7 + 0.3 * sin(i * 4.0))
				o.rod(foot, foot + Vector3(sin(i * 3.0) * 0.03, tall * 0.55, 0.02), 0.045, 0.034, A)
				o.rod(foot + Vector3(sin(i * 3.0) * 0.03, tall * 0.55, 0.02), foot + Vector3(-sin(i * 3.0) * 0.02, tall, 0.03), 0.034, 0.007, B)
		"leaves":
			_cap(o, h, 0.02, 0.45, 0.04)
			for i in 40:
				var a := i * 2.4
				var up := 1.0 - i / 38.0
				var flat := sqrt(maxf(1.0 - up * up, 0.0))
				var d := Vector3(cos(a) * flat, up, sin(a) * flat)
				if d.z < -0.55 and d.y < 0.5:
					continue
				var c := at + d * half * 1.08
				o.blob(c, Vector3(0.045, 0.016, 0.03) if i % 2 else Vector3(0.026, 0.02, 0.048), [A, A_HIGH, A_SOFT, B][i % 4], 2.0)
				o.blob(c + d * 0.02, Vector3(0.026, 0.03, 0.02), [A, B][i % 2], 2.0)
	out.head = o


## Takes the hard corners off.
static func _soften(o: Cells, seed_of: int) -> void:
	for c: Vector3i in o.c.keys():
		if _any(Vector3(c) + Vector3.ONE * seed_of) < 0.3:
			var open := 0
			for d: Vector3i in Design.DIRECTIONS:
				open += 0 if o.c.has(c + d) else 1
			if open >= 1:
				o.c[c] = A_SOFT


static func _hat(out: Dictionary, kind: String, h: Dictionary) -> void:
	var o := Cells.new()
	var half: Vector3 = h.half
	var at: Vector3 = h.at
	var wide := maxf(half.x, half.z) + 0.034 # around the head
	var deep := (half.z + 0.034) / (half.x + 0.034)
	var sits := at + Vector3(0, half.y * 0.5, 0)
	var top := at + Vector3(0, half.y, 0)
	var rise := half.y * 0.5
	var fits := func(what: int, thick: float) -> void: # a shell that has the shape of the head, whatever that is
		o.clip = AABB(sits - Vector3(1, 0, 1), Vector3(2, 1, 2))
		o.blob(at, half + Vector3.ONE * thick, what, h.e)
		o.clip = AABB()
	match kind:
		"cap", "backwards cap":
			fits.call(A, 0.036)
			var to := -1.0 if kind == "cap" else 1.0
			o.blob(sits + Vector3(0, 0.012, to * half.z * 1.1), Vector3(half.x * 0.78, 0.016, half.z * 0.72), B, 2.6, UNDER)
			o.blob(top + Vector3(0, 0.04, 0), Vector3(0.02, 0.014, 0.02), B)
			if kind == "backwards cap":
				o.blob(sits + Vector3(0, 0.03, -half.z - 0.03), Vector3(half.x * 0.42, 0.045, 0.03), 0, 2.0, CUT)
		"beanie":
			fits.call(A, 0.045)
			o.clip = AABB(sits - Vector3(1, 0.01, 1), Vector3(2, 0.07, 2))
			o.blob(at, half + Vector3.ONE * 0.06, B, h.e)
			o.clip = AABB()
			for c: Vector3i in o.c:
				if o.c[c] == B and (c.x + c.z) % 3 == 0:
					o.c[c] = B_DEEP
			o.blob(top + Vector3(0, 0.08, 0), Vector3.ONE * 0.05, B_HIGH)
		"top hat":
			o.turned(sits, [[0.0, wide * 1.42], [0.02, wide * 1.42]], A, deep)
			o.turned(sits, [[0.0, wide * 0.98], [0.3, wide * 1.06]], A, deep)
			o.turned(sits, [[0.025, wide * 1.03], [0.075, wide * 1.03]], B, deep)
		"wizard":
			o.turned(sits, [[0.0, wide * 1.5], [0.022, wide * 1.45]], A, deep)
			var last := sits
			for i in 9:
				var t := (i + 1) / 9.0
				var next := sits + Vector3(0.09 * t * t, 0.42 * t, 0.1 * t * t)
				o.rod(last, next, wide * (1.0 - (t - 1.0 / 9.0)) * 0.98 + 0.01, wide * (1.0 - t) * 0.98 + 0.012, A)
				last = next
			o.box(sits - Vector3(1, 0.4, 1), sits + Vector3(1, -0.004, 1), 0, CUT)
			o.box(sits + Vector3(-wide * 1.05, 0.026, -1), sits + Vector3(wide * 1.05, 0.07, 1), B, PAINT)
			for c: Vector3i in o.c:
				var g := (Vector3(c) * U / 0.09).floor()
				var d := (Vector3(c) - (g + Vector3.ONE * 0.5) * 0.09 / U).abs().round()
				if o.c[c] == A and c.y * U > sits.y + 0.09 and _any(g) < 0.5 and minf(d.x + d.y, minf(d.z + d.y, d.x + d.z)) <= 1.0:
					o.c[c] = B
		"crown":
			o.turned(sits + Vector3(0, half.y * 0.12, 0), [[0.0, wide * 0.98], [0.075, wide * 1.02]], A, deep)
			for i in 8:
				var a := i * TAU / 8.0
				var foot := sits + Vector3(sin(a) * wide * 0.96, half.y * 0.12 + 0.07, -cos(a) * wide * deep * 0.96)
				o.rod(foot, foot + Vector3(0, 0.075, 0), 0.03, 0.008, A)
				o.blob(foot + Vector3(0, 0.085, 0), Vector3.ONE * 0.016, B_HIGH)
				o.blob(foot + Vector3(sin(a) * 0.012, -0.03, -cos(a) * 0.012), Vector3.ONE * 0.02, B)
			o.turned(sits + Vector3(0, half.y * 0.12, 0), [[0.0, wide * 0.86], [0.2, wide * 0.86]], 0, deep, CUT)
		"helmet":
			o.blob(at + Vector3(0, 0.01, 0), half + Vector3.ONE * 0.06, A, h.e)
			o.blob(at + Vector3(0, -half.y * 0.12, -half.z), Vector3(half.x * 0.82, half.y * 0.6, half.z * 0.95), 0, 4.0, CUT)
			o.box(at + Vector3(-1, -half.y * 1.6, -1), at + Vector3(1, -half.y * 0.86, 1), 0, CUT)
			o.box(at + Vector3(-0.02, half.y * 0.4, -1), at + Vector3(0.02, half.y * 2.0, 1), B, PAINT)
			o.blob(at + Vector3(0, half.y * 1.1, 0.02), Vector3(0.022, half.y * 0.35, half.z * 0.95), B, 2.2, UNDER)
		"headphones":
			o.ring(at + Vector3(0, 0.0, 0), half.x + 0.04, 0.02, A, true)
			o.box(at + Vector3(-1, -1, -1), at + Vector3(1, -0.01, 1), 0, CUT)
			for s: float in [1.0, -1.0]:
				o.blob(at + Vector3(s * (half.x + 0.03), -0.01, 0.0), Vector3(0.036, 0.075, 0.075), A, 3.0)
				o.blob(at + Vector3(s * (half.x + 0.062), -0.01, 0.0), Vector3(0.018, 0.05, 0.05), B, 2.4)
		"bow":
			var c := top + Vector3(half.x * 0.45, 0.0, -half.z * 0.2)
			for s: float in [1.0, -1.0]:
				o.rod(c, c + Vector3(s * 0.1, 0.03, 0), 0.016, 0.058, A)
				o.rod(c + Vector3(s * 0.03, 0.01, -0.02), c + Vector3(s * 0.085, 0.025, -0.045), 0.01, 0.024, B, PAINT)
			o.blob(c, Vector3(0.028, 0.032, 0.036), B, 3.0)
		"halo": o.ring(top + Vector3(0, 0.12, 0), 0.13, 0.02, A)
		"flower":
			var c := top + Vector3(half.x * 0.5, 0.0, -half.z * 0.4)
			for i in 6:
				var a := i * TAU / 6.0
				o.blob(c + Vector3(cos(a) * 0.055, 0.01, sin(a) * 0.055), Vector3(0.036, 0.02, 0.036), A if i % 2 else A_HIGH, 2.0)
			o.blob(c + Vector3(0, 0.018, 0), Vector3(0.032, 0.024, 0.032), B)
		"party":
			for i in 18:
				var t := i / 17.0
				o.turned(top + Vector3(0, -0.03 + 0.27 * t, 0), [[0.0, 0.11 * (1.0 - t) + 0.01], [0.016, 0.11 * (1.0 - t) + 0.01]], A if (i / 3) % 2 == 0 else B)
			o.blob(top + Vector3(0, 0.27, 0), Vector3.ONE * 0.036, B_HIGH)
		"cowboy":
			var r := wide * 1.62
			for x in range(-ceili(r / U), ceili(r / U)):
				for z in range(-ceili(r / U), ceili(r / U)):
					var p := Vector2((x + 0.5) * U / r, (z + 0.5) * U / (r * 0.92))
					if p.length() < 1.0:
						var y := roundi((sits.y + 0.09 * p.x * p.x * p.x * p.x + 0.05 * p.x * p.x) / U)
						o.c[Vector3i(x, y, z)] = A
						o.c[Vector3i(x, y + 1, z)] = A
			o.turned(sits, [[0.0, wide], [0.12, wide * 0.92], [0.19, wide * 0.72]], A, deep)
			o.blob(sits + Vector3(0, 0.21, 0), Vector3(0.036, 0.05, wide * 0.8), 0, 2.0, CUT)
			o.turned(sits, [[0.02, wide * 1.03], [0.055, wide * 1.02]], B, deep)
		"chef":
			o.turned(sits, [[0.0, wide], [0.11, wide]], B, deep)
			for i in 7:
				var a := i * TAU / 7.0
				o.blob(sits + Vector3(cos(a) * wide * 0.62, 0.19, sin(a) * wide * 0.6), Vector3(0.12, 0.1, 0.12), A if i % 2 else A_SOFT, 2.0)
			o.blob(sits + Vector3(0, 0.24, 0), Vector3(wide * 0.8, 0.08, wide * 0.8), A, 2.0)
		"cone":
			o.box(top + Vector3(-0.17, -0.05, -0.17), top + Vector3(0.17, -0.025, 0.17), A)
			for i in 22:
				var t := i / 21.0
				o.turned(top + Vector3(0, -0.02 + 0.34 * t, 0), [[0.0, 0.125 * (1.0 - t) + 0.018], [0.016, 0.125 * (1.0 - t) + 0.018]], B if t > 0.3 and t < 0.48 or t > 0.66 and t < 0.8 else A)
		"propeller":
			fits.call(A, 0.036)
			for c: Vector3i in o.c:
				if posmod(floori(atan2(c.x + 0.5, c.z + 0.5) / TAU * 8.0), 2) == 0:
					o.c[c] = B
			o.rod(top + Vector3(0, 0.03, 0), top + Vector3(0, 0.1, 0), 0.012, 0.012, BLACK)
			for s: float in [1.0, -1.0]:
				o.blob(top + Vector3(s * 0.09, 0.105, 0), Vector3(0.085, 0.012, 0.032), A if s > 0.0 else B, 3.0)
		"plant":
			o.rod(top + Vector3(0, -0.02, 0), top + Vector3(0.01, 0.12, 0), 0.013, 0.011, B)
			for s: float in [1.0, -1.0]:
				o.rod(top + Vector3(0.01, 0.12, 0), top + Vector3(s * 0.1, 0.19, 0), 0.014, 0.036, A)
				o.blob(top + Vector3(s * 0.105, 0.195, 0), Vector3(0.055, 0.02, 0.04), A_HIGH)
		"mushroom":
			o.turned(sits, [[0.0, wide * 1.5], [0.06, wide * 1.62], [0.14, wide * 1.4], [0.22, wide * 0.95], [0.26, wide * 0.4]], A, deep)
			o.turned(sits, [[-0.001, wide * 1.35], [0.012, wide * 1.35]], B, deep)
			for i in 11:
				var a := i * 2.4
				var r := wide * (0.35 + 1.1 * fmod(i * 0.37, 1.0))
				o.blob(sits + Vector3(cos(a) * r, 0.27 - 0.17 * pow(r / (wide * 1.5), 2.0), sin(a) * r), Vector3(0.045, 0.05, 0.045), B, 2.0, PAINT)
	out.head = o


static func _beard(out: Dictionary, kind: String, h: Dictionary, look: Dictionary) -> void:
	var o := Cells.new()
	var half: Vector3 = h.half
	var at: Vector3 = h.at
	var front := front_of(look)
	var mouth := at.y - half.y * 0.42
	var lip := Vector3(0, mouth + 0.036, float(front.get(Vector2i(0, roundi((mouth + 0.036) / U)), -10)) * U)
	var chin := at + Vector3(0, -half.y * 0.92, -half.z * 0.62)
	if kind in ["stubble", "full", "long"]:
		for k: Vector2i in front:
			var p := (Vector2(k) + Vector2.ONE * 0.5) * U
			var hole := absf(p.x) < half.x * 0.36 and absf(p.y - mouth) < 0.022
			if p.y < at.y - half.y * 0.2 - (half.y * 0.1 if absf(p.x) < half.x * 0.5 else 0.0) and not hole:
				if kind == "stubble":
					if (k.x + k.y) & 1:
						o.c[Vector3i(k.x, k.y, front[k])] = A
				else:
					for d in 3:
						o.c[Vector3i(k.x, k.y, front[k] - d)] = A
	match kind:
		"mustache", "handlebar":
			for s: float in [1.0, -1.0]:
				o.rod(lip + Vector3(s * 0.012, 0, 0), lip + Vector3(s * 0.075, -0.012, 0.012), 0.02, 0.011, A)
				if kind == "handlebar":
					o.rod(lip + Vector3(s * 0.075, -0.012, 0.012), lip + Vector3(s * 0.115, 0.03, 0.015), 0.012, 0.008, B)
		"goatee": o.rod(chin + Vector3(0, 0.03, -0.03), chin + Vector3(0, -0.05, -0.05), 0.036, 0.012, A)
		"full": o.blob(chin + Vector3(0, -0.02, 0.0), Vector3(half.x * 0.62, 0.06, 0.09), A, 2.4)
		"long":
			for i in range(-4, 5):
				var drop := 0.34 - absf(i) * 0.045
				o.rod(chin + Vector3(i * 0.026, 0.03, -0.01), chin + Vector3(i * 0.014, -drop, -0.05), 0.03, 0.012, A if i & 1 else B)
	out.head = o


# --- Clothes -------------------------------------------------------------------------------------------

static func _shirt(m: Dictionary, over: float, what: int, down := 0.0) -> Cells:
	var half: Vector3 = m.half
	var o := Cells.new()
	o.blob(Vector3(0, m.torso * 0.6, 0), Vector3(half.x + over, m.torso * 0.45, half.z + over), what, 3.4)
	o.blob(Vector3(0, m.torso * 0.17 - down * 0.5, 0), Vector3(half.x * 0.96 + over, m.torso * 0.36 + down * 0.5, half.z + over), what, 6.0) # it hangs over the pants
	return o


static func _sleeves(out: Dictionary, m: Dictionary, over: float, long: float, what: int, cuff := -1) -> void:
	var arm: float = m.arm
	out.arm = Cells.new().rod(Vector3(0, 0.0, 0), Vector3(0, -m.upper * minf(long, 1.0), 0), arm + over * 1.15, arm * lerpf(1.0, 0.9, minf(long, 1.0)) + over, what)
	if long > 1.0:
		var to: float = -m.fore * (long - 1.0)
		out.fore = Cells.new().rod(Vector3.ZERO, Vector3(0, to, 0), arm * 0.9 + over, arm * 0.78 + over, what)
		if cuff >= 0:
			out.fore.box(Vector3(-1, to - 0.1, -1), Vector3(1, to + 0.012, 1), cuff, PAINT)
	elif cuff >= 0:
		out.arm.box(Vector3(-1, -1, -1), Vector3(1, -m.upper * long + 0.006, 1), cuff, PAINT)


## A skirt or the lower part of a robe, around both legs.
static func _bell(m: Dictionary, long: float, wide: float, what: int, hem: int) -> Cells:
	var half: Vector3 = m.half
	var o := Cells.new()
	var n := ceili(long / U)
	for i in n:
		var t := float(i) / n
		var r := lerpf(half.x + 0.02, half.x + wide, t)
		var deep := lerpf((half.z + 0.022) / (half.x + 0.02), 0.86, t)
		var y := -i * U
		o.turned(Vector3(0, y + 0.04, 0), [[0.0, r], [U, r]], hem if i >= n - 2 else what, deep)
		if i > 3:
			o.turned(Vector3(0, y + 0.04, 0), [[0.0, r - 0.034], [U, r - 0.034]], 0, deep, CUT)
	return o


static func _top(out: Dictionary, slot: String, kind: String, m: Dictionary, look: Dictionary) -> void:
	var half: Vector3 = m.half
	var top: float = m.torso
	if slot == "print":
		_print(out, kind, m, look)
		return
	if kind == "bare":
		return
	var over := 0.017
	match kind:
		"t-shirt":
			out.chest = _shirt(m, over, A)
			_sleeves(out, m, over, 0.55, A, B)
			out.chest.ring(Vector3(0, top * 0.985, 0), m.arm * 1.35, 0.018, B)
		"stripes":
			out.chest = _shirt(m, over, A)
			_sleeves(out, m, over, 1.9, A)
			for bone: String in ["chest", "arm", "fore"]:
				for c: Vector3i in out[bone].c:
					if posmod(c.y + (2 if bone == "arm" else 0), 7) < 3:
						out[bone].c[c] = B
		"sweater":
			over = 0.026
			out.chest = _shirt(m, over, A)
			_sleeves(out, m, over, 1.92, A, B)
			out.chest.ring(Vector3(0, top * 1.0, 0), m.arm * 1.4, 0.026, B)
			out.chest.box(Vector3(-1, -top * 0.3, -1), Vector3(1, -top * 0.1, 1), B, PAINT)
			for c: Vector3i in out.chest.c:
				if out.chest.c[c] == A and c.x % 4 == 0:
					out.chest.c[c] = A_SOFT
		"hoodie":
			over = 0.026
			out.chest = _shirt(m, over, A)
			_sleeves(out, m, over, 1.92, A, B)
			out.chest.box(Vector3(-half.x * 0.55, top * 0.06, -1), Vector3(half.x * 0.55, top * 0.28, 0), A_DEEP, PAINT)
			out.chest.ring(Vector3(0, top * 0.98, 0.035), m.arm * 2.0, 0.036, A_HIGH, false, 1.15)
			out.chest.blob(Vector3(0, top * 0.88, half.z + 0.035), Vector3(half.x * 0.62, 0.08, 0.05), A_SOFT, 2.4)
			for s: float in [1.0, -1.0]:
				out.chest.rod(Vector3(s * 0.034, top * 0.92, -half.z - 0.024), Vector3(s * 0.04, top * 0.66, -half.z - over - 0.006), 0.009, 0.009, B)
		"jacket", "suit":
			over = 0.026
			out.chest = _shirt(m, over, A, 0.03)
			_sleeves(out, m, over, 1.92, A, B if kind == "suit" else A_DEEP)
			for c: Vector3i in out.chest.c: # what is worn under it
				var p := (Vector3(c) + Vector3.ONE * 0.5) * U
				var open: float = 0.018 + maxf(p.y - top * (0.42 if kind == "suit" else 0.1), 0.0) * 0.36
				if p.z < -half.z * 0.35:
					if absf(p.x) < open:
						out.chest.c[c] = B if kind == "jacket" else WHITE
					elif absf(p.x) < open + 0.03:
						out.chest.c[c] = A_HIGH if kind == "suit" else A_DEEP
			if kind == "suit":
				out.chest.rod(Vector3(0, top * 0.92, -half.z - 0.024), Vector3(0, top * 0.46, -half.z - 0.034), 0.014, 0.022, B)
			else:
				out.chest.ring(Vector3(0, top * 0.97, 0.01), m.arm * 1.6, 0.03, A_DEEP)
		"tank top":
			out.chest = _shirt(m, over, A)
			for s: float in [1.0, -1.0]:
				out.chest.blob(Vector3(s * (half.x + 0.03), top * 0.93, 0), Vector3(half.x * 0.5, top * 0.24, 0.3), 0, 2.4, CUT)
			out.chest.blob(Vector3(0, top * 1.02, -half.z), Vector3(half.x * 0.42, top * 0.2, 0.12), 0, 2.0, CUT)
			out.chest.box(Vector3(-1, -1, -1), Vector3(1, -top * 0.08, 1), B, PAINT)
		"dress":
			out.chest = _shirt(m, over, A)
			_sleeves(out, m, over + 0.01, 0.32, A, B)
			out.hips = _bell(m, m.thigh * 1.05, 0.15 * look.form.wide, A, B)
			out.chest.box(Vector3(-1, -top * 0.06, -1), Vector3(1, top * 0.06, 1), B, PAINT)
		"robe":
			out.chest = _shirt(m, 0.03, A)
			_sleeves(out, m, 0.034, 1.9, A, B)
			out.hips = _bell(m, m.hip - 0.09, 0.12 * look.form.wide, A, B)
			out.chest.box(Vector3(-0.02, -1, -1), Vector3(0.02, 1, 0), B, PAINT)
			out.hips.box(Vector3(-0.02, -1, -1), Vector3(0.02, 1, -half.z * 0.5), B, PAINT)
			out.chest.box(Vector3(-1, 0.0, -1), Vector3(1, 0.034, 1), B, PAINT)
		"armor":
			over = 0.034
			out.chest = _shirt(m, over, A)
			_sleeves(out, m, 0.02, 1.9, B)
			out.fore = Cells.new().rod(Vector3(0, -0.03, 0), Vector3(0, -m.fore * 0.85, 0), m.arm + 0.024, m.arm * 0.8 + 0.024, A)
			out.arm.blob(Vector3(0.01, 0.0, 0), Vector3(m.arm + 0.052, 0.075, m.arm + 0.055), A, 3.0)
			out.arm.box(Vector3(-1, -0.075, -1), Vector3(1, -0.05, 1), B_HIGH, PAINT)
			for c: Vector3i in out.chest.c:
				var y := (c.y + 0.5) * U
				if y < top * 0.36 and posmod(c.y, 5) == 0 or c.x in [-1, 0] and y > top * 0.36:
					out.chest.c[c] = B
				elif y > top * 0.36 and y < top * 0.36 + U:
					out.chest.c[c] = B
		"overalls":
			out.chest = _shirt(m, over, B)
			_sleeves(out, m, over, 1.5, B, B_DEEP)
			var bib := _shirt(m, over + 0.014, A)
			for c: Vector3i in bib.c:
				var p := (Vector3(c) + Vector3.ONE * 0.5) * U
				if p.y < top * 0.3 or (p.z < 0.0 and absf(p.x) < half.x * 0.62 and p.y < top * 0.72) or absf(absf(p.x) - half.x * 0.52) < 0.02 and p.y > top * 0.3:
					out.chest.c[c] = A
			for s: float in [1.0, -1.0]:
				out.chest.blob(Vector3(s * half.x * 0.52, top * 0.7, -half.z - over - 0.012), Vector3(0.02, 0.02, 0.018), WHITE)
			out.chest.box(Vector3(-half.x * 0.3, top * 0.4, -1), Vector3(half.x * 0.3, top * 0.56, -half.z * 0.6), A_DEEP, PAINT)


static func _print(out: Dictionary, kind: String, m: Dictionary, look: Dictionary) -> void:
	if look.parts.top.kind in ["bare", "suit", "jacket"]:
		return
	var worn := {}
	_top(worn, "top", look.parts.top.kind, m, look)
	var front := {}
	for c: Vector3i in worn.chest.c:
		var k := Vector2i(c.x, c.y)
		if c.z < front.get(k, 99):
			front[k] = c.z
	var o := Cells.new()
	var mid := Vector2(0, m.torso * 0.6)
	match kind:
		"stripe", "check", "dots":
			for c: Vector3i in worn.chest.c:
				if kind == "stripe" and absf((c.y + 0.5) * U - mid.y) < 0.04:
					o.c[c] = A if absf((c.y + 0.5) * U - mid.y) < 0.024 else B
				elif kind == "check" and (posmod(floori(c.x / 4.0), 2) == posmod(floori(c.y / 4.0), 2)):
					o.c[c] = A
				elif kind == "dots" and posmod(c.y, 6) < 2 and posmod(c.x + c.z + 3 * (posmod(floori(c.y / 6.0), 2)), 6) < 2:
					o.c[c] = A if posmod(floori(c.y / 6.0), 2) == 0 else B
			var over := {}
			for c: Vector3i in o.c: # one cube further out, so it's in front of the cloth
				var bare := false
				for d: Vector3i in Design.DIRECTIONS:
					if not worn.chest.c.has(c + d):
						bare = true
						if d.y == 0:
							over[c + d] = o.c[c]
			o.c = over
		"number":
			var art := [" aaaaa  aaaaaa", "     a       a", "     a      a ", "  aaaa     a  ", "     a    a   ", "     a   a    ", " aaaaa  a     "]
			_draw(o, front, art, mid, {"a": A}, 1)
		_:
			_draw(o, front, PRINTS[kind], mid, {"a": A, "b": B}, 1)
	out.chest = o


static func _neck(out: Dictionary, kind: String, m: Dictionary) -> void:
	var o := Cells.new()
	var half: Vector3 = m.half
	var y: float = m.torso * 0.985
	var r: float = m.arm * 1.6
	var z := -half.z - 0.036
	match kind:
		"scarf":
			o.ring(Vector3(0, y + 0.012, 0), r * 1.12, 0.036, A)
			o.rod(Vector3(0.06, y, z * 0.8), Vector3(0.075, m.torso * 0.42, z - 0.012), 0.036, 0.034, A)
			for c: Vector3i in o.c:
				if posmod(c.y + absi(c.x) / 3, 9) < 3:
					o.c[c] = B
		"tie":
			o.ring(Vector3(0, y, 0), r, 0.014, B)
			o.rod(Vector3(0, y - 0.02, z), Vector3(0, y - 0.03, z), 0.026, 0.02, A)
			o.rod(Vector3(0, y - 0.05, z - 0.002), Vector3(0, m.torso * 0.36, z - 0.008), 0.016, 0.034, A)
			for c: Vector3i in o.c:
				if o.c[c] == A and posmod(c.y + c.x, 6) < 2:
					o.c[c] = B
		"bow tie":
			for s: float in [1.0, -1.0]:
				o.rod(Vector3(0, y - 0.022, z), Vector3(s * 0.075, y - 0.022, z), 0.013, 0.044, A)
			o.blob(Vector3(0, y - 0.022, z - 0.006), Vector3(0.02, 0.024, 0.026), B, 3.0)
		"necklace":
			for i in 22:
				var t := (i / 21.0 - 0.5) * 2.0
				o.blob(Vector3(t * r * 1.3, y - 0.12 * (1.0 - t * t), lerpf(z, 0.0, t * t)), Vector3.ONE * 0.013, A)
			o.blob(Vector3(0, y - 0.135, z), Vector3(0.028, 0.032, 0.018), B, 2.4)
		"collar and bell":
			o.ring(Vector3(0, y + 0.01, 0), r, 0.021, A)
			o.blob(Vector3(0, y - 0.03, -r - 0.024), Vector3.ONE * 0.034, B)
			o.box(Vector3(-0.024, y - 0.05, -r - 0.1), Vector3(0.024, y - 0.036, -r - 0.03), B_DEEP, PAINT)
		"bandana":
			o.ring(Vector3(0, y + 0.004, 0), r * 1.06, 0.026, A)
			for i in 9:
				var t := i / 8.0
				o.box(Vector3(-0.1 * (1.0 - t) - 0.004, y - 0.12 * t - 0.02, z - 0.004), Vector3(0.1 * (1.0 - t) + 0.004, y - 0.12 * t, z + 0.02), A if i % 3 else B)
		"medal":
			for s: float in [1.0, -1.0]:
				o.rod(Vector3(s * r * 0.9, y, -0.02), Vector3(0, m.torso * 0.62, z), 0.016, 0.016, A)
			o.rod(Vector3(0, m.torso * 0.54, z), Vector3(0, m.torso * 0.54, z - 0.014), 0.045, 0.045, B)
			o.blob(Vector3(0, m.torso * 0.54, z - 0.05), Vector3(0.022, 0.022, 0.03), B_HIGH, 2.0, PAINT)
	out.chest = o


## Fingers to -Z, the back of the hand up: it's the right one.
static func _hands(out: Dictionary, kind: String, m: Dictionary) -> void:
	var o := Cells.new()
	var by := clampf(m.arm / 0.05, 0.8, 1.5)
	var palm := Vector3(0.042, 0.026, 0.05) * by
	var fingers := func(what: int, thick: float, long: float) -> void:
		for i in 4:
			var x := (-0.032 + i * 0.0213) * by
			o.rod(Vector3(x, 0, -0.07 * by), Vector3(x, -0.006, -(0.07 + long * (1.0 if i in [1, 2] else 0.82)) * by), thick, thick * 0.9, what)
		o.rod(Vector3(-0.03, 0, -0.03) * by, Vector3(-0.062, -0.006, -0.075) * by, thick * 1.1, thick, what)
	match kind:
		"mittens":
			o.blob(Vector3(0, 0, -0.07) * by, Vector3(0.056, 0.04, 0.075) * by, A, 2.6)
			o.rod(Vector3(-0.03, 0, -0.04) * by, Vector3(-0.07, 0, -0.08) * by, 0.026, 0.022, A)
			o.rod(Vector3(0, 0, 0.02), Vector3(0, 0, -0.01), 0.052 * by, 0.052 * by, B)
		_:
			o.blob(Vector3(0, 0, -0.045) * by, palm, A, 3.2)
			fingers.call(A, 0.0125 * by, 0.055)
	match kind:
		"gloves": o.rod(Vector3(0, 0, 0.03), Vector3(0, 0, -0.002), 0.05 * by, 0.047 * by, B)
		"fingerless":
			o.blob(Vector3(0, 0, -0.04) * by, palm + Vector3.ONE * 0.008, B, 3.2)
		"claws":
			for i in 4:
				var x := (-0.032 + i * 0.0213) * by
				o.rod(Vector3(x, 0, -0.12) * Vector3(1, 1, by), Vector3(x, -0.03, -0.17 * by), 0.012, 0.005, B)
		"robot":
			o.rod(Vector3(0, 0, 0.03), Vector3(0, 0, 0.0), 0.05 * by, 0.05 * by, B)
			for c: Vector3i in o.c:
				if posmod(c.z, 4) == 0 and c.z < -4:
					o.c[c] = B
	out.hand = o
	var fist := Cells.new() # the same one, closed
	for c: Vector3i in o.c:
		if (c.z + 0.5) * U > -0.075 * by:
			fist.c[c] = o.c[c]
	if kind == "mittens":
		fist.blob(Vector3(0, -0.02, -0.055) * by, Vector3(0.054, 0.05, 0.05) * by, A, 3.0)
	else:
		for i in 4:
			var x := (-0.032 + i * 0.0213) * by
			fist.rod(Vector3(x, -0.004, -0.085 * by), Vector3(x, -0.05 * by, -0.085 * by), 0.0135 * by, 0.0125 * by, A if i & 1 else A_SOFT)
			fist.rod(Vector3(x, -0.05 * by, -0.085 * by), Vector3(x, -0.045 * by, -0.04 * by), 0.0125 * by, 0.012 * by, A if i & 1 else A_SOFT)
		fist.rod(Vector3(-0.03, -0.01, -0.035) * by, Vector3(-0.02, -0.055, -0.085) * by, 0.0145 * by, 0.013 * by, A)
	out.fist = fist


static func _legs(out: Dictionary, kind: String, m: Dictionary) -> void:
	var half: Vector3 = m.half
	var leg: float = m.leg
	if kind == "bare":
		out.hips = Cells.new().blob(Vector3(0, 0.0, 0), Vector3(half.x * 0.88 + 0.01, 0.09, half.z * 0.9 + 0.01), A, 3.4)
		return
	var over := {"wide": 0.03, "sweatpants": 0.024, "skirt": 0.012, "armor": 0.018}.get(kind, 0.015) as float
	out.hips = Cells.new().blob(Vector3(0, 0.005, 0), Vector3(half.x * 0.88 + over * 0.7, 0.1, half.z * 0.9 + over * 0.6), A, 3.6)
	if kind == "skirt":
		out.hips = _bell(m, m.thigh * 0.72, 0.12, A, B)
		for c: Vector3i in out.hips.c:
			if posmod(floori(atan2(c.x + 0.5, c.z + 0.5) / TAU * 22.0), 2) == 0 and out.hips.c[c] == A:
				out.hips.c[c] = A_SOFT
		return
	var thigh := Cells.new()
	var long: float = m.thigh * (0.62 if kind == "shorts" else 1.0)
	thigh.rod(Vector3(0, -0.02, 0), Vector3(0, -long, 0), leg + over, leg * (1.0 if kind == "wide" else 0.88) + over, A)
	out.leg = thigh
	if kind == "shorts":
		thigh.box(Vector3(-1, -1, -1), Vector3(1, -long - 0.03, 1), B, PAINT)
	else:
		var to: float = -m.shin + 0.1
		var end := leg * 0.7 + over
		if kind == "wide":
			end = leg * 1.2 + over
		out.shin = Cells.new().rod(Vector3.ZERO, Vector3(0, to, 0), leg * (1.0 if kind == "wide" else 0.88) + over, end, A)
		match kind:
			"jeans":
				out.shin.box(Vector3(-1, to - 0.1, -1), Vector3(1, to - 0.03, 1), B, PAINT)
				for bone: String in ["leg", "shin"]:
					for c: Vector3i in out[bone].c:
						if c.z in [-1, 0] and c.x > 0:
							out[bone].c[c] = B
				out.hips.box(Vector3(-1, 0.06, -1), Vector3(1, 0.075, 1), B, PAINT)
			"sweatpants":
				out.shin.box(Vector3(-1, to - 0.1, -1), Vector3(1, to - 0.02, 1), B, PAINT)
				for bone: String in ["leg", "shin"]:
					for c: Vector3i in out[bone].c:
						if absi(c.z) in [1, 2] and c.x > 0:
							out[bone].c[c] = B
			"armor":
				out.shin = Cells.new().rod(Vector3(0, -0.02, 0), Vector3(0, to, 0), leg * 0.88 + 0.028, leg * 0.7 + 0.03, A)
				out.shin.blob(Vector3(0, 0.0, -leg - 0.01), Vector3(0.05, 0.055, 0.036), B, 2.6)
				out.leg.box(Vector3(-1, -m.thigh * 0.6, -1), Vector3(1, -m.thigh * 0.56, 1), B, PAINT)
			"wide": out.shin.box(Vector3(-1, -1, -1), Vector3(1, to - end + 0.05, 1), B, PAINT)
		if kind != "armor": # cut straight at the bottom, not round
			out.shin.box(Vector3(-1, -2, -1), Vector3(1, to - 0.055, 1), 0, CUT)
	if kind == "pants":
		out.hips.box(Vector3(-1, 0.055, -1), Vector3(1, 0.08, 1), B, PAINT)
		out.hips.blob(Vector3(0, 0.066, -half.z - 0.016), Vector3(0.022, 0.016, 0.02), WHITE, 4.0, PAINT)


## The joint is at the ankle, 0.07 above the ground.
static func _shoes(out: Dictionary, kind: String, m: Dictionary) -> void:
	var o := Cells.new()
	var by: float = clampf(m.leg / 0.068, 0.8, 1.4)
	var g := -0.07 # the ground
	var wide := 0.062 * by
	var long := 0.125 * by
	var mid := Vector3(0, g + 0.042, -0.05 * by)
	o.clip = AABB(Vector3(-1, g, -1), Vector3(2, 1, 2))
	var sole := func(what: int, tall: float, more := 0.008) -> void:
		o.blob(Vector3(mid.x, g + tall * 0.5, mid.z), Vector3(wide + more, tall * 0.6, long + more), what, 3.2)
	match kind:
		"bare":
			o.blob(Vector3(0, g + 0.022, mid.z), Vector3(wide * 0.86, 0.036, long * 0.92), A, 2.6)
			o.rod(Vector3(0, 0.03, 0), Vector3(0, g + 0.03, 0.0), m.leg * 0.66, m.leg * 0.72, A)
			for i in 4:
				o.blob(Vector3((-0.034 + i * 0.022) * by, g + 0.014, mid.z - long * 0.92), Vector3(0.012, 0.014, 0.018), A)
		"paws":
			o.blob(Vector3(0, g + 0.036, mid.z), Vector3(wide * 1.15, 0.046, long * 0.95), A, 2.6)
			o.rod(Vector3(0, 0.03, 0), Vector3(0, g + 0.04, 0.0), m.leg * 0.72, m.leg * 0.8, A)
			for i in 3:
				o.blob(Vector3((i - 1) * 0.04 * by, g + 0.03, mid.z - long * 0.9), Vector3(0.024, 0.028, 0.03), B)
		"hooves":
			o.rod(Vector3(0, 0.04, 0), Vector3(0, g + 0.05, -0.01), m.leg * 0.7, m.leg * 0.85, B)
			o.turned(Vector3(0, g, -0.02), [[0.0, wide * 1.05], [0.055, wide * 0.85]], A, 1.15)
			o.box(Vector3(-0.007, g, -0.2), Vector3(0.007, g + 0.05, -0.04), A_DEEP, PAINT)
		"slippers":
			o.blob(mid, Vector3(wide * 1.15, 0.05, long * 1.02), A, 2.4)
			sole.call(B, 0.018, 0.004)
			o.blob(mid + Vector3(0, 0.05, -0.04), Vector3.ONE * 0.034, B_HIGH)
		_:
			o.blob(mid, Vector3(wide, 0.052, long), A, 3.0)
			o.rod(Vector3(0, 0.02 if kind == "sneakers" else 0.05, 0.005), Vector3(0, g + 0.03, 0.005), wide * 0.92, wide * 0.98, A)
			if kind in ["boots", "high tops"]:
				o.rod(Vector3(0, 0.1 if kind == "boots" else 0.05, 0.004), Vector3(0, 0.0, 0.004), wide * 0.98, wide * 0.94, A)
				o.box(Vector3(-1, 0.14 if kind == "boots" else 0.085, -1), Vector3(1, 1, 1), 0, CUT)
				o.box(Vector3(-1, 0.12 if kind == "boots" else 0.068, -1), Vector3(1, 1, 1), B, PAINT)
			else:
				o.box(Vector3(-1, 0.04, -1), Vector3(1, 1, 1), 0, CUT)
			sole.call(B, 0.026 if kind != "boots" else 0.034)
			if kind != "boots":
				for i in 3:
					o.box(Vector3(-0.028, g + 0.05 + i * 0.012, -0.055 - i * -0.022 - 0.02), Vector3(0.028, g + 0.13, -0.05 - i * -0.022 - 0.02), B, PAINT)
				o.blob(Vector3(0, g + 0.03, mid.z - long), Vector3(wide * 0.8, 0.026, 0.036), B, 2.6, PAINT)
			if kind == "skates":
				o.clip = AABB(Vector3(-1, g - 0.05, -1), Vector3(2, 1, 2))
				for z: float in [0.03, -0.12]:
					o.rod(Vector3(-0.036, g - 0.02, z), Vector3(0.036, g - 0.02, z), 0.026, 0.026, B_DEEP)
	out.foot = o


## The joint is between the shoulders, on the back.
static func _back(out: Dictionary, kind: String, m: Dictionary) -> void:
	var o := Cells.new()
	var half: Vector3 = m.half
	var t: float = m.torso
	var on := 0.03
	match kind:
		"backpack":
			o.blob(Vector3(0, -t * 0.32, on + 0.075), Vector3(half.x * 0.82, t * 0.4, 0.085), A, 4.0)
			o.blob(Vector3(0, -t * 0.5, on + 0.16), Vector3(half.x * 0.56, t * 0.18, 0.04), B, 4.0)
			o.blob(Vector3(0, t * 0.1, on + 0.06), Vector3(0.036, 0.03, 0.02), B, 3.0)
			for s: float in [1.0, -1.0]:
				o.rod(Vector3(s * half.x * 0.55, t * 0.04, on), Vector3(s * half.x * 0.55, -0.02, -half.z * 2.0 - 0.05), 0.02, 0.02, B)
				o.rod(Vector3(s * half.x * 0.55, -0.02, -half.z * 2.0 - 0.05), Vector3(s * half.x * 0.62, -t * 0.4, -half.z * 2.0 - 0.045), 0.02, 0.018, B)
		"cape":
			var n := ceili(m.hip * 1.35 / U)
			for i in n:
				var f := float(i) / n
				var w := lerpf(half.x * 0.95, half.x * 1.7, f)
				for x in range(-ceili(w / U), ceili(w / U)):
					var z := on + 0.012 + 0.13 * f * f + 0.018 * f * sin(x * 0.75)
					for d in 2:
						o.c[Vector3i(x, roundi(t * 0.09 / U) - i, floori(z / U) + d)] = B if i >= n - 3 else (A if d == 1 else A_DEEP)
			for s: float in [1.0, -1.0]:
				o.blob(Vector3(s * half.x * 0.7, t * 0.06, -half.z * 0.9), Vector3(0.036, 0.034, half.z * 1.2), A, 2.6)
			o.rod(Vector3(-half.x * 0.7, t * 0.04, -half.z * 2.0 - 0.036), Vector3(half.x * 0.7, t * 0.04, -half.z * 2.0 - 0.036), 0.013, 0.013, B)
		"wings":
			for s: float in [1.0, -1.0]:
				var root := Vector3(s * 0.05, -0.04, on)
				var bend := Vector3(s * 0.34, 0.2, on + 0.09)
				o.rod(root, bend, 0.036, 0.032, A)
				for i in 9:
					var f := i / 8.0
					var a := root.lerp(bend, 0.2 + 0.8 * f)
					var to := a + Vector3(s * (0.03 + 0.3 * f), -(0.24 + 0.12 * sin(f * PI)) + 0.12 * f, 0.03)
					o.rod(a, to, 0.036, 0.016, A if i % 2 else A_HIGH)
					o.blob(to, Vector3(0.022, 0.03, 0.014), B)
		"bat wings":
			for s: float in [1.0, -1.0]:
				var root := Vector3(s * 0.05, -0.04, on)
				var elbow := Vector3(s * 0.32, 0.24, on + 0.08)
				var tips := [Vector3(s * 0.66, 0.1, on + 0.14), Vector3(s * 0.52, -0.2, on + 0.14), Vector3(s * 0.3, -0.32, on + 0.12), Vector3(s * 0.08, -0.3, on + 0.06)]
				for i in 3:
					for k in 26: # the skin between the bones
						var a: Vector3 = tips[i].lerp(tips[i + 1], k / 25.0)
						a = a.lerp(elbow, 0.16 * sin(k / 25.0 * PI))
						o.rod(elbow if i < 3 else root, a, 0.009, 0.009, B)
				for k in 20:
					o.rod(root, elbow.lerp(tips[3], k / 19.0), 0.009, 0.009, B)
				o.rod(root, elbow, 0.03, 0.026, A)
				for tip: Vector3 in tips:
					o.rod(elbow, tip, 0.019, 0.01, A)
				o.rod(elbow, elbow + Vector3(0, 0.07, 0), 0.02, 0.006, A)
		"butterfly":
			for s: float in [1.0, -1.0]:
				for row: Array in [[0.29, 0.15, 0.25, 0.22], [0.2, -0.2, 0.17, 0.17]]:
					for x in range(0, 44):
						for y in range(-34, 30):
							var p := Vector2((x + 0.5) * U, (y + 0.5) * U)
							var d := Vector2((p.x - row[0]) / row[2], (p.y - row[1] - (p.x - row[0]) * 0.25) / row[3]).length()
							if d < 1.0:
								var z := floori((on + 0.02 + p.x * 0.3) / U)
								var spot := Vector2((p.x - row[0] * 1.1) / row[2], (p.y - row[1]) / row[3]).length() < 0.36
								o.c[Vector3i(x if s > 0.0 else -1 - x, y, z)] = BLACK if d > 0.86 else (B if spot else A)
			o.rod(Vector3(0, 0.05, on), Vector3(0, -0.24, on), 0.028, 0.02, BLACK)
		"shell":
			o.blob(Vector3(0, -t * 0.32, on), Vector3(half.x * 1.22, t * 0.56, 0.17), A, 2.2)
			o.box(Vector3(-1, -2, -1), Vector3(1, 1, on - 0.02), 0, CUT)
			o.ring(Vector3(0, -t * 0.32, on), t * 0.5, 0.024, B, true)
			for c: Vector3i in o.c:
				if o.c[c] == A:
					var p := (Vector3(c) + Vector3.ONE * 0.5) * U + Vector3(0, t * 0.32, 0)
					var row := floori(p.y / 0.1)
					var fx := fposmod(p.x / 0.12 + 0.5 * (row & 1), 1.0) * 0.12
					if fposmod(p.y, 0.1) < U or fx < U:
						o.c[c] = A_DEEP
		"jetpack":
			for s: float in [1.0, -1.0]:
				o.rod(Vector3(s * 0.075, -0.02, on + 0.07), Vector3(s * 0.075, -t * 0.62, on + 0.07), 0.064, 0.064, A)
				o.rod(Vector3(s * 0.075, 0.03, on + 0.07), Vector3(s * 0.075, 0.1, on + 0.07), 0.05, 0.01, B)
				o.turned(Vector3(s * 0.075, -t * 0.62 - 0.12, on + 0.07), [[0.0, 0.062], [0.06, 0.036]], B_DEEP)
				o.box(Vector3(s * 0.075 - 0.1, -t * 0.3, -1), Vector3(s * 0.075 + 0.1, -t * 0.3 + 0.03, 1), B, PAINT)
			o.box(Vector3(-0.04, -t * 0.45, on + 0.02), Vector3(0.04, -t * 0.1, on + 0.1), B)
		"sword":
			var a := Vector3(half.x * 0.95, 0.2, on + 0.03)
			var b := Vector3(-half.x * 1.1, -t * 0.95, on + 0.03)
			var way := (b - a).normalized()
			o.rod(a + way * 0.17, b, 0.036, 0.036, B)
			o.rod(a, a + way * 0.14, 0.018, 0.018, B_DEEP)
			var cross := Vector3(-way.y, way.x, 0)
			o.rod(a + way * 0.15 - cross * 0.09, a + way * 0.15 + cross * 0.09, 0.018, 0.018, A)
			o.blob(a - way * 0.02, Vector3.ONE * 0.028, A)
			o.rod(Vector3(half.x * 0.8, 0.03, on), Vector3(-half.x * 0.8, -t * 0.7, on), 0.016, 0.016, B_DEEP, UNDER)
	out.back = o


# --- Something from the internet ----------------------------------------------------------------------------

## A model that was cut into cubes takes the place of a piece: as big as what belongs there, and in the middle of it.
static func _from_model(slot: String, p: Dictionary, m: Dictionary, h: Dictionary) -> Array:
	var got := Design.unpacked(p.model.cubes, 60000)
	if got.is_empty():
		return []
	var low := Vector3i.MAX
	var top := Vector3i.MIN
	for c: Vector3i in got:
		low = low.min(c)
		top = top.max(c)
	var size := Vector3(top - low + Vector3i.ONE)
	var half: Vector3 = h.half
	var at: Vector3 = h.at
	var body: Vector3 = m.half
	var spot := Vector3.ZERO    # where its middle goes, from the joint
	var unit := 0.01
	var bone := "head"
	match slot:
		"head":
			unit = minf(half.y * 2.7 / size.y, half.x * 3.8 / maxf(size.x, size.z))
			spot = Vector3(0, size.y * unit * 0.5 - 0.02, 0)
		"hair":
			unit = half.x * 2.35 / maxf(size.x, size.z)
			spot = Vector3(0, at.y + half.y * 0.55, 0.01)
		"hat":
			unit = minf(half.x * 2.5 / maxf(size.x, size.z), 0.42 / size.y)
			spot = Vector3(0, at.y + half.y * 0.72 + size.y * unit * 0.5, 0)
		"glasses":
			unit = half.x * 2.1 / size.x
			spot = Vector3(0, at.y, -half.z - 0.01)
		"neck":
			bone = "chest"
			unit = 0.2 / maxf(size.x, size.y)
			spot = Vector3(0, m.torso * 0.72, -body.z - 0.03 - size.z * unit * 0.4)
		"shoes":
			bone = "foot"
			unit = 0.3 / maxf(size.x, size.z)
			spot = Vector3(0, -0.07 + size.y * unit * 0.5, -0.05)
		"tail":
			bone = "tail"
			unit = 0.45 / maxf(size.x, maxf(size.y, size.z))
			spot = Vector3(0, 0, size.z * unit * 0.45)
		"back":
			bone = "back"
			unit = minf(0.6 / size.y, 1.1 / size.x)
			spot = Vector3(0, -m.torso * 0.3, 0.02 + size.z * unit * 0.45)
	var middle := Vector3(low) + size * 0.5
	var colors: Array[Color] = []
	for i in 6:
		var c := Color(p.model.colors[i])
		if p.get("own") == false: # as light as it was, in your colors
			c = Color(p.colors[1]).lerp(Color(p.colors[0]), clampf(remap(c.get_luminance(), 0.15, 0.6, 0.0, 1.0), 0.0, 1.0)).lightened(clampf(c.get_luminance() - 0.6, 0.0, 0.3))
		c.a = 0.94 - 0.25 * p.fx
		colors.append(c)
	var out := []
	for side: float in [1.0, -1.0] if bone in PAIRS else [0.0]:
		var cells := {}
		for c: Vector3i in got:
			var q := Vector3i(((Vector3(c) + Vector3.ONE * 0.5 - middle) * Vector3(-1, 1, -1) + spot / unit).floor()) # they look the other way
			cells[q if side >= 0.0 else Vector3i(-1 - q.x, q.y, q.z)] = int(got[c]) * 4 + 2
		out.append({"bone": bone, "side": side, "cells": cells, "colors": colors, "unit": unit})
	return out
