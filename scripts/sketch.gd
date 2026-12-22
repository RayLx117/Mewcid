class_name Sketch
extends RefCounted
## Freehand drawing. Takes any small picture, finds its shapes, and redraws them as the
## cat's own strokes: a loose outline, hatching in each colour, then darker lines on top.
## Nothing is copied over directly, so everything it draws is in its own hand.

## One stroke: points in picture pixels, how wide, and its colour.
class Stroke:
	var points: PackedVector2Array = []
	var width := 1.0
	var color := Color.BLACK
	var strength := 1.0

var strokes: Array[Stroke] = []

var _w := 0
var _h := 0
var _labels: PackedInt32Array = []
var _style := {}
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()


## Each cat draws in its own way, chosen once when its world begins.
static func random_style(rng: RandomNumberGenerator) -> Dictionary:
	return {
		"wobble": rng.randf_range(0.35, 1.3),   # shaky or sure
		"gap": rng.randf_range(1.3, 2.5),       # how far apart hatching lines are
		"angle": rng.randf_range(0.0, PI),      # direction of the hatching
		"turn": rng.randf_range(0.2, 0.9),      # how much that changes per colour
		"line": rng.randf_range(0.8, 1.7),      # outline thickness
		"careless": rng.randf_range(0.0, 0.16), # strokes left out or running over
	}


## The picture is redrawn using only these colours. See-through parts are left empty.
static func from_image(picture: Image, colors: Array[Color], ink: Color, style: Dictionary, drawing_seed: int) -> Sketch:
	var s := Sketch.new()
	s._w = picture.get_width()
	s._h = picture.get_height()
	s._style = style
	s._rng.seed = drawing_seed
	s._noise.seed = drawing_seed
	s._noise.frequency = 0.09
	s._labels.resize(s._w * s._h)
	for y in s._h:
		for x in s._w:
			var c := picture.get_pixel(x, y)
			var best := -1
			if c.a > 0.5:
				var closest := INF
				for i in colors.size():
					var d := Vector3(c.r - colors[i].r, c.g - colors[i].g, c.b - colors[i].b).length_squared()
					if d < closest:
						closest = d
						best = i
			s._labels[y * s._w + x] = best
	s._draw(colors, ink)
	return s


## What a design looks like from the front, as a small picture.
static func picture_of(design: Design, colors: Array[Color], width: int, height: int) -> Image:
	var picture := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	var front := {}
	for c: Vector3i in design.cells:
		var key := Vector2i(c.x, c.y)
		if not front.has(key) or c.z < front[key].z:
			front[key] = c
	var room := Vector2(width, height) * 0.84
	var zoom := minf(room.x / design.size.x, room.y / design.size.y)
	var corner := Vector2(width - design.size.x * zoom, height - design.size.y * zoom) * 0.5
	for y in height:
		for x in width:
			var p := (Vector2(x + 0.5, y + 0.5) - corner) / zoom
			var key := Vector2i(design.low.x + design.size.x - 1 - int(floor(p.x)), design.low.y + design.size.y - 1 - int(floor(p.y)))
			if front.has(key):
				picture.set_pixel(x, y, colors[design.cells[front[key]]])
	return picture


func total_length() -> float:
	var sum := 0.0
	for s in strokes:
		for i in s.points.size() - 1:
			sum += s.points[i].distance_to(s.points[i + 1])
	return sum


func _draw(colors: Array[Color], ink: Color) -> void:
	var whole := func(i: int) -> bool: return i >= 0
	# A pale first guess at the outline.
	for loop in _outlines(whole):
		_add_line(loop, 0.8, ink, 0.3, 1.7)
	# Fill each colour with hatching.
	for label in colors.size():
		_hatch(label, colors[label])
	# Inner shapes, then the outline again, darker and surer.
	for label in colors.size():
		for loop in _outlines(func(i: int) -> bool: return i == label):
			if loop.size() > 6:
				_add_line(loop, _style.line * 0.6, colors[label].lerp(ink, 0.65), 0.7, 0.8)
	for loop in _outlines(whole):
		_add_line(loop, _style.line, ink, 0.95, 0.7)


func _hatch(label: int, color: Color) -> void:
	var angle: float = _style.angle + label * _style.turn
	var along := Vector2.from_angle(angle)
	var across := along.orthogonal()
	var middle := Vector2(_w, _h) * 0.5
	var reach := middle.length()
	var swirl: float = _style.get("swirl", 0.0) * 7.0 # learned from pictures, see hand.gd
	var dash: float = _style.get("dash", 0.0)
	var offset := -reach - swirl
	while offset < reach + swirl:
		var line: PackedVector2Array = []
		var from := 0.0
		var most := INF
		var t := -reach
		while t <= reach:
			var p := middle + across * (offset + swirl * sin(t * 0.11 + offset * 0.04 + label * 2.1)) + along * t
			var inside := _label_at(p) == label
			var ends := not line.is_empty() and (not inside or t - from > most)
			if ends:
				line.append(p)
				if t - from > 1.2 and _rng.randf() > _style.careless:
					var over: Vector2 = along * _rng.randf_range(-0.4, 0.5 + _style.careless * 9.0)
					var shade := color.lightened(_rng.randf() * 0.18) if _rng.randf() < 0.5 else color.darkened(_rng.randf() * 0.16)
					if dash > 0.0: # side by side, small ones may differ more
						shade = shade.lightened(_rng.randf() * 0.14) if _rng.randf() < 0.5 else shade.darkened(_rng.randf() * 0.14)
					else:
						line = [line[0] - over * 0.5, line[line.size() / 2] if swirl > 0.5 else line[0].lerp(p, 0.5), p + over]
					_add_line(line, _style.gap * 0.72, shade, 0.85, 0.7)
				line = []
			elif inside and (line.is_empty() or t - from > line.size() * 3.0):
				if line.is_empty():
					from = t
					most = dash * _rng.randf_range(0.7, 1.4) if dash > 0.0 else INF
				line.append(p)
			t += 0.6
		offset += _style.gap * _rng.randf_range(0.8, 1.2)


func _label_at(p: Vector2) -> int:
	var x := int(floor(p.x))
	var y := int(floor(p.y))
	return _labels[y * _w + x] if x >= 0 and y >= 0 and x < _w and y < _h else -1


## Closed lines around every area the test accepts.
func _outlines(test: Callable) -> Array[PackedVector2Array]:
	# Walk along pixel edges, keeping the area on the same side.
	var next := {}
	for y in _h:
		for x in _w:
			if not test.call(_labels[y * _w + x]):
				continue
			for side: Array in [[0, -1, 0, 0, 1, 0], [1, 0, 1, 0, 1, 1], [0, 1, 1, 1, 0, 1], [-1, 0, 0, 1, 0, 0]]:
				var nx: int = x + side[0]
				var ny: int = y + side[1]
				if nx < 0 or ny < 0 or nx >= _w or ny >= _h or not test.call(_labels[ny * _w + nx]):
					var from := Vector2i(x + side[2], y + side[3])
					if not next.has(from):
						next[from] = []
					next[from].append(Vector2i(x + side[4], y + side[5]))
	var loops: Array[PackedVector2Array] = []
	while not next.is_empty():
		var start: Vector2i = next.keys()[0]
		var at := start
		var loop: PackedVector2Array = []
		while next.has(at):
			loop.append(Vector2(at))
			var to: Vector2i = next[at].pop_back()
			if next[at].is_empty():
				next.erase(at)
			at = to
		if loop.size() >= 8:
			loops.append(_smooth(loop))
	return loops


func _smooth(loop: PackedVector2Array) -> PackedVector2Array:
	# Wide enough to turn stair-steps into curves, but gentler on small shapes.
	var n := loop.size()
	var reach := clampi(n / 14, 1, 5)
	var out: PackedVector2Array = []
	for i in range(0, n + 5, 2): # a little past the start, like a real pen
		var sum := Vector2.ZERO
		for k in range(-reach, reach + 1):
			sum += loop[posmod(i + k, n)]
		out.append(sum / (reach * 2 + 1))
	return out


func _add_line(points: PackedVector2Array, width: float, color: Color, strength: float, shake: float) -> void:
	var s := Stroke.new()
	s.width = maxf(width * _rng.randf_range(0.85, 1.15), 0.7)
	s.color = color
	s.strength = strength
	var where := _rng.randf() * 900.0
	var amount: float = _style.wobble * shake * 2.2
	for i in points.size():
		if i > 0:
			where += points[i].distance_to(points[i - 1])
		s.points.append(points[i] + Vector2(_noise.get_noise_1d(where), _noise.get_noise_1d(where + 5000.0)) * amount)
	strokes.append(s)
