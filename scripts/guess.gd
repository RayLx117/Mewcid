class_name Guess
extends RefCounted
## What does this look like? Compares the outline of something you built or drew with everything an animal can
## picture. It is often wrong, as anybody would be, and then it asks.

const N := 9

static var _forms := {}       # name -> [solid outline, flat outline, how tall for its width]


## Fills a few more outlines in. Call it now and then; true when all of these are known.
static func learn(names: Array, most := 1) -> bool:
	for name: String in names:
		if _forms.has(name):
			continue
		if most <= 0:
			return false
		most -= 1
		var d := Design.from_recipe(Cards.recipe(name)) if Cards.can_make(name) else null
		_forms[name] = form(d.cells) if d and d.problem == "" else []
	return true


static func form(cells: Dictionary) -> Array:
	if cells.is_empty():
		return []
	var low := Vector3i(999, 999, 999)
	var high := -low
	for c: Vector3i in cells:
		low = Vector3i(mini(low.x, c.x), mini(low.y, c.y), mini(low.z, c.z))
		high = Vector3i(maxi(high.x, c.x), maxi(high.y, c.y), maxi(high.z, c.z))
	var size := high - low + Vector3i.ONE
	# Everything is seen in a box as tall as it is, or as wide: the proportions stay.
	var step := maxf(size.y, maxf(size.x, size.z)) / N
	var middle := Vector3(low) + Vector3(size) * 0.5
	var solid := PackedByteArray()
	solid.resize(N * N * N)
	var flat := PackedByteArray()
	flat.resize(N * N)
	# Asked from the grid's side, so that few big cubes fill it as well as many small ones.
	for y in N:
		for x in N:
			for z in N:
				var c := Vector3i((Vector3((x + 0.5 - N * 0.5) * step + middle.x, (y + 0.5) * step + low.y, (z + 0.5 - N * 0.5) * step + middle.z)).floor())
				if cells.has(c):
					solid[(y * N + z) * N + x] = 1
					flat[y * N + x] = 1
	return [solid, flat, float(size.y) / maxf(size.x, size.z)]


static func form_of_drawing(ink: Image) -> Array:
	var box := ink.get_used_rect()
	if box.size.x < 6 or box.size.y < 6:
		return []
	var step := maxf(box.size.x, box.size.y) / N
	var flat := PackedByteArray()
	flat.resize(N * N)
	for y in N:
		# Only an outline is often drawn, so what's between two lines counts as filled.
		var first := N
		var last := -1
		for x in N:
			if _inked(ink, Rect2(box.get_center().x + (x - N * 0.5) * step, box.end.y - (y + 1) * step, step, step)):
				first = mini(first, x)
				last = x
		for x in range(first, last + 1):
			flat[y * N + x] = 1
	return [PackedByteArray(), flat, float(box.size.y) / box.size.x]


static func _inked(ink: Image, r: Rect2) -> bool:
	for y in range(maxi(floori(r.position.y), 0), mini(ceili(r.end.y), ink.get_height())):
		for x in range(maxi(floori(r.position.x), 0), mini(ceili(r.end.x), ink.get_width())):
			if ink.get_pixel(x, y).a > 0.35:
				return true
	return false


## [name, how much it looks like that from 0 to 1]. On its mind means it sees it everywhere.
static func best(mine: Array, names: Array, on_mind := []) -> Array:
	var out := ["", 0.0]
	if mine.is_empty():
		return out
	for name: String in names:
		var other: Array = _forms.get(name, [])
		if other.is_empty():
			continue
		var same := 0.0
		if mine[0].is_empty():
			same = maxf(_overlap(mine[1], other[1], N, false), _overlap(mine[1], other[1], N, true))
		else:
			for turn in 4:
				same = maxf(same, _overlap_solid(mine[0], other[0], turn))
			same = same * 0.75 + 0.25 * _overlap(mine[1], other[1], N, false)
		same *= 1.0 - minf(absf(log(mine[2] / maxf(other[2], 0.05))) * 0.25, 0.5)
		if on_mind.has(name):
			same += 0.05
		if same > out[1]:
			out = [name, minf(same, 1.0)]
	return out


static func _overlap(a: PackedByteArray, b: PackedByteArray, wide: int, mirrored: bool) -> float:
	var both := 0
	var any := 0
	for i in a.size():
		var k := i if not mirrored else (i / wide) * wide + wide - 1 - i % wide
		both += a[i] & b[k]
		any += a[i] | b[k]
	return float(both) / maxi(any, 1)


static func _overlap_solid(a: PackedByteArray, b: PackedByteArray, turn: int) -> float:
	var both := 0
	var any := 0
	var i := 0
	for y in N:
		for z in N:
			for x in N:
				var tx := x
				var tz := z
				match turn:
					1:
						tx = N - 1 - z
						tz = x
					2:
						tx = N - 1 - x
						tz = N - 1 - z
					3:
						tx = z
						tz = N - 1 - x
				var k := (y * N + tz) * N + tx
				both += a[i] & b[k]
				any += a[i] | b[k]
				i += 1
	return float(both) / maxi(any, 1)
