class_name Pixels
extends RefCounted
## Turns a picture it saw into one of its own: few colors, big squares. Comes out as a recipe, so it
## can be drawn, hung up and kept like everything else here.

const WIDE := 21
const MOST_PARTS := 76


static func recipe_from(picture: Image, name: String) -> Dictionary:
	if picture == null or picture.get_width() < 16 or picture.get_height() < 16:
		return {}
	var small := picture.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	var shape := float(small.get_height()) / small.get_width()
	var w := WIDE if shape <= 1.15 else roundi(23.0 / shape)
	w = maxi(w - (1 - w % 2), 7)
	var h := clampi(roundi(w * shape), 7, 24)
	# Smaller and smaller until few enough pieces are left: fine detail goes first.
	for attempt in 8:
		var tiny := small.duplicate() as Image
		tiny.resize(w, h, Image.INTERPOLATE_TRILINEAR if small.get_width() > w * 2 else Image.INTERPOLATE_BILINEAR)
		var palette := _palette(tiny)
		var grid := _numbered(tiny, palette)
		for i in attempt + 1:
			grid = _calmer(grid, w, h)
		var parts := _boxes(grid, w, h)
		if parts.size() <= MOST_PARTS:
			var seen := {}
			for n in grid:
				seen[n] = true
			if seen.size() < 2: # one flat color is no picture
				return {}
			return {"name": name, "flat": true, "colors": palette.map(func(c: Color) -> String: return c.to_html(false)), "parts": parts}
		if attempt == 7: # too busy to the end. The biggest pieces have to do.
			var rest := parts.slice(1)
			rest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.size[0] * a.size[1] > b.size[0] * b.size[1])
			return {"name": name, "flat": true, "colors": palette.map(func(c: Color) -> String: return c.to_html(false)), "parts": [parts[0]] + rest.slice(0, MOST_PARTS - 1)}
		if attempt % 2 == 1:
			w = maxi(w - 2, 7)
			h = clampi(roundi(w * shape), 6, 24)
	return {}


## Six colors that say most about it. Each new one is the one that was missing most.
static func _palette(p: Image) -> Array:
	var all: Array[Color] = []
	for y in p.get_height():
		for x in p.get_width():
			all.append(p.get_pixel(x, y))
	return six_of(all)


static func six_of(all: Array[Color]) -> Array:
	var middle := Color(0, 0, 0)
	for c in all:
		middle += c / all.size()
	var out: Array = [all[0]]
	for c in all:
		if _far(c, middle) < _far(out[0], middle):
			out[0] = c
	while out.size() < 6:
		var best := all[0]
		var top := -1.0
		for c in all:
			var near := INF
			for o: Color in out:
				near = minf(near, _far(c, o))
			if near > top:
				top = near
				best = c
		out.append(best)
	for turn in 5:
		var sums := PackedColorArray()
		var counts := PackedInt32Array()
		sums.resize(6)
		sums.fill(Color(0, 0, 0, 0))
		counts.resize(6)
		for c in all:
			var n := _nearest(c, out)
			sums[n] += c
			counts[n] += 1
		for i in 6:
			if counts[i] > 0:
				out[i] = Color(sums[i].r / counts[i], sums[i].g / counts[i], sums[i].b / counts[i])
	return out


static func _far(a: Color, b: Color) -> float:
	return (a.r - b.r) ** 2 * 0.9 + (a.g - b.g) ** 2 * 1.3 + (a.b - b.b) ** 2 * 0.7


static func _nearest(c: Color, palette: Array) -> int:
	var best := 0
	for i in range(1, palette.size()):
		if _far(c, palette[i]) < _far(c, palette[best]):
			best = i
	return best


static func _numbered(p: Image, palette: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for y in p.get_height():
		for x in p.get_width():
			out.append(_nearest(p.get_pixel(x, y), palette))
	return out


## A square that stands alone takes on what is around it.
static func _calmer(grid: PackedInt32Array, w: int, h: int) -> PackedInt32Array:
	var out := grid.duplicate()
	for y in h:
		for x in w:
			var count := {}
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var at := Vector2i(x, y) + d
				if at.x >= 0 and at.y >= 0 and at.x < w and at.y < h:
					var n := grid[at.y * w + at.x]
					count[n] = count.get(n, 0) + 1
			var me := grid[y * w + x]
			for n: int in count:
				if count[n] >= 3 and count.get(me, 0) <= 1 and n != me:
					out[y * w + x] = n
	return out


## Fits boxes over the squares, big ones first. The commonest color is one sheet behind it all.
static func _boxes(grid: PackedInt32Array, w: int, h: int) -> Array:
	var count := {}
	for n in grid:
		count[n] = count.get(n, 0) + 1
	var back := grid[0]
	for n: int in count:
		if count[n] > count[back]:
			back = n
	var parts := [_box(0, 0, w, h, back, w, h)]
	var done := PackedByteArray()
	done.resize(grid.size())
	for i in grid.size():
		done[i] = int(grid[i] == back)
	for y in h:
		for x in w:
			if done[y * w + x]:
				continue
			var n := grid[y * w + x]
			var wide := 1
			while x + wide < w and grid[y * w + x + wide] == n and not done[y * w + x + wide]:
				wide += 1
			var high := 1
			while y + high < h:
				var fits := true
				for i in wide:
					fits = fits and grid[(y + high) * w + x + i] == n and not done[(y + high) * w + x + i]
				if not fits:
					break
				high += 1
			for j in high:
				for i in wide:
					done[(y + j) * w + x + i] = 1
			parts.append(_box(x, y, wide, high, n, w, h))
			if parts.size() > MOST_PARTS * 4:
				return parts
	return parts


## Mirrored, because a drawing is looked at from its front.
static func _box(x: int, y: int, wide: int, high: int, color: int, w: int, h: int) -> Dictionary:
	var left := (w - 1) / 2 - x - (wide - 1)
	return {"shape": "box", "at": [left + (wide - 1) * 0.5, h - y - high, 0], "size": [wide, high, 1], "color": color}
