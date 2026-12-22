class_name Flipbook
extends RefCounted
## Something that moved on a page, kept as a few small pictures in six colors, one after the other.
## {"w", "h", "colors", "frames": texts with one digit for each square}

const WIDE := 24
const MOST := 8
const LEAST_CHANGE := 0.02       # how much of it has to be different to count as moving


## samples: the same part of the page, a moment apart. Empty if nothing in it moves.
static func from_samples(samples: Array) -> Dictionary:
	if samples.size() < 3:
		return {}
	var shape: float = float(samples[0].get_height()) / samples[0].get_width()
	var w := WIDE if shape < 0.83 else maxi(roundi(20.0 / shape), 8)
	var h := clampi(roundi(w * shape), 6, 20)
	var all: Array[Color] = []
	var small: Array[Image] = []
	for s: Image in samples:
		var p := s.duplicate() as Image
		p.convert(Image.FORMAT_RGB8)
		p.resize(w, h, Image.INTERPOLATE_TRILINEAR)
		small.append(p)
		for y in range(0, h, 2):
			for x in range(0, w, 2):
				all.append(p.get_pixel(x, y))
	var palette := Pixels.six_of(all)
	var frames := []
	for p in small:
		var row := ""
		for y in h:
			for x in w:
				row += str(Pixels._nearest(p.get_pixel(x, y), palette))
		if frames.is_empty() or _apart(frames[-1], row) > LEAST_CHANGE:
			frames.append(row)
		if frames.size() >= MOST:
			break
	if frames.size() < 3:
		return {}
	return {"w": w, "h": h, "colors": palette.map(func(c: Color) -> String: return c.to_html(false)), "frames": frames}


static func _apart(a: String, b: String) -> float:
	var n := 0
	for i in a.length():
		n += int(a[i] != b[i])
	return float(n) / a.length()


static func is_sound(f: Variant) -> bool:
	if not f is Dictionary or not (f.get("w") is float or f.get("w") is int) or not (f.get("h") is float or f.get("h") is int) or not f.get("frames") is Array or not f.get("colors") is Array:
		return false
	if f.w < 4 or f.h < 4 or f.w > WIDE or f.h > 24 or f.colors.size() != 6 or f.frames.size() < 2 or f.frames.size() > MOST:
		return false
	return f.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c)) and f.frames.all(func(r: Variant) -> bool: return r is String and r.length() == int(f.w) * int(f.h) and r.is_valid_int())


static func picture(f: Dictionary, n: int, colors: Array) -> Image:
	var p := Image.create_empty(int(f.w), int(f.h), false, Image.FORMAT_RGB8)
	var row: String = f.frames[n % f.frames.size()]
	for i in row.length():
		p.set_pixel(i % int(f.w), i / int(f.w), Color(str(colors[int(row[i])])))
	return p


## The first picture, as something to draw.
static func recipe(f: Dictionary, name: String) -> Dictionary:
	return Pixels.recipe_from(_big(picture(f, 0, f.colors)), name)


static func _big(p: Image) -> Image:
	p.resize(p.get_width() * 3, p.get_height() * 3, Image.INTERPOLATE_NEAREST)
	return p


## One picture as ink for a canvas.
static func ink(f: Dictionary, n: int, colors: Array) -> Image:
	var p := picture(f, n, colors)
	var room := CanvasBoard.PIXELS - Vector2i(10, 10)
	var by := mini(room.x / p.get_width(), room.y / p.get_height())
	p.resize(p.get_width() * by, p.get_height() * by, Image.INTERPOLATE_NEAREST)
	p.convert(Image.FORMAT_RGBAF)
	var out := Image.create_empty(CanvasBoard.PIXELS.x, CanvasBoard.PIXELS.y, false, Image.FORMAT_RGBAF)
	out.blit_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), (CanvasBoard.PIXELS - p.get_size()) / 2)
	return out
