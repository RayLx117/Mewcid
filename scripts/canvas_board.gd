class_name CanvasBoard
extends Node3D
## A canvas being drawn on, or a finished drawing. Faces -Z, like everything the cat makes.

const PIXELS := Vector2i(96, 80)
const SIZE := Vector2(1.3, 1.083) # metres
const UP := 1.225             # how high its middle is
const BIGGEST := 3.3          # times that size
const PAPERS: Array[Color] = [Color("cfc6b2"), Color("c9ccc8"), Color("2b2d42"), Color("d2bfae")]

## Dark ink on pale paper, pale ink on dark paper.
static func ink_for(paper: int) -> Color:
	return Color("2a2440") if PAPERS[posmod(paper, PAPERS.size())].get_luminance() > 0.3 else Color("ece4d2")


## How many times the usual size a drawing is.
static func big_of(item: Dictionary) -> float:
	return clampf(float(item.get("big", 1.0)), 0.5, BIGGEST)


## How high the middle of one hangs. Big ones begin near the ground, small ones are held up.
static func up_of(big: float) -> float:
	return maxf(UP, 0.55 + 0.58 * big)


var big := 1.0
var sketch: Sketch
## How much of the drawing is done, as a length in pixels.
var drawn := 0.0
var length := 0.0
## Where the pen is now, in this node's space.
var pen := Vector3.ZERO
var pen_color := Color.BLACK

var vivid := 1.0:
	set(value):
		vivid = value
		_quad.set_instance_shader_parameter("vivid", value)

var _ink := Image.create_empty(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGBAF)
var _texture := ImageTexture.create_from_image(_ink)
var _quad := MeshInstance3D.new()
var _stroke := 0
var _point := 0
var _along := 0.0
var _legs: Array[MeshInstance3D] = []
var _back := 0.0


## ready_ink: a finished drawing from ink_of(), which can run on another thread.
func _init(what: Sketch, paper: int, with_legs := false, ready_ink: Image = null, times := 1.0) -> void:
	big = times
	sketch = what
	if ready_ink:
		_ink = ready_ink
		_texture.set_image(_ink)
	if sketch:
		length = sketch.total_length()
	var mesh := QuadMesh.new()
	mesh.size = SIZE * big
	_quad.mesh = mesh
	_quad.rotation.y = PI
	_quad.position = Vector3(0, 0, -0.035)
	_quad.layers = 1 | 16
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/canvas.gdshader")
	mat.set_shader_parameter("ink", _texture)
	var c := PAPERS[posmod(paper, PAPERS.size())]
	mat.set_shader_parameter("paper", Vector3(c.r, c.g, c.b))
	_quad.material_override = mat
	add_child(_quad)
	_board(Vector3.ZERO, Vector3(SIZE.x * big + 0.08, SIZE.y * big + 0.08, 0.05), 0.75)
	if with_legs:
		add_legs()


## Onto the wall behind it, this many metres back, and without legs. 0: it stands by itself.
func hang(back: float) -> void:
	if is_equal_approx(back, _back) or _legs.is_empty():
		return
	for part in get_children():
		if part is Node3D and not _legs.has(part):
			part.position.z += back - _back
	for leg in _legs:
		leg.visible = back <= 0.0
	_back = back


func add_legs() -> void:
	for side: float in [-1.0, 1.0]:
		var up := up_of(big)
		var under := up - SIZE.y * 0.5 * big # from the ground to the canvas
		_legs.append(_board(Vector3(side * 0.5 * big, under * 0.5 - up, 0.03), Vector3(0.07, under, 0.07), 0.5))
		_legs.append(_board(Vector3(side * 0.5 * big, 0.025 - up, 0.03), Vector3(0.09, 0.05, 0.42), 0.5))


## Draws on for this many pixels of line. True when the drawing is finished.
func draw_on(amount: float) -> bool:
	while amount > 0.0 and _stroke < sketch.strokes.size():
		var s := sketch.strokes[_stroke]
		if _point >= s.points.size() - 1:
			_stroke += 1
			_point = 0
			_along = 0.0
			continue
		var a := s.points[_point]
		var b := s.points[_point + 1]
		var left := a.distance_to(b) - _along
		if left <= 0.0:
			_point += 1
			_along = 0.0
			continue
		var step := minf(minf(0.5, left), amount)
		_along += step
		amount -= step
		drawn += step
		var p := a.lerp(b, _along / maxf(a.distance_to(b), 0.001))
		_dab(_ink, p, s)
		pen = Vector3((0.5 - p.x / PIXELS.x) * SIZE.x * big, (0.5 - p.y / PIXELS.y) * SIZE.y * big, -0.1 + _back)
		pen_color = s.color
	return _stroke >= sketch.strokes.size()


## Another picture in place of this one, for the ones that move.
func show_picture(ink: Image) -> void:
	_texture.update(ink)


func show_ink() -> void:
	_texture.update(_ink)


## The whole drawing at once.
static func ink_of(what: Sketch) -> Image:
	var ink := Image.create_empty(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGBAF)
	for s in what.strokes:
		for i in s.points.size() - 1:
			var a := s.points[i]
			var b := s.points[i + 1]
			var steps := ceili(a.distance_to(b) / 0.5)
			for k in range(1, steps + 1):
				_dab(ink, a.lerp(b, float(k) / steps), s)
	return ink


static func _dab(ink: Image, p: Vector2, s: Sketch.Stroke) -> void:
	var r := s.width * 0.5
	for x in range(int(p.x - r - 1.0), int(p.x + r + 1.0) + 1):
		for y in range(int(p.y - r - 1.0), int(p.y + r + 1.0) + 1):
			if x < 0 or y < 0 or x >= PIXELS.x or y >= PIXELS.y:
				continue
			var a := clampf(r + 0.5 - Vector2(x + 0.5, y + 0.5).distance_to(p), 0.0, 1.0) * s.strength
			if a <= 0.0:
				continue
			var old := ink.get_pixel(x, y)
			a *= 0.55 # each spot gets a few dabs
			ink.set_pixel(x, y, Color(old.r * (1.0 - a) + s.color.r * a, old.g * (1.0 - a) + s.color.g * a,
					old.b * (1.0 - a) + s.color.b * a, old.a + (1.0 - old.a) * a))


func _board(at: Vector3, size: Vector3, shade: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.mesh.size = size
	mi.position = at
	mi.material_override = preload("res://scenes/solid.tres")
	mi.layers = 1 | 16
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("half_size", size * 0.5)
	mi.set_instance_shader_parameter("shade", shade)
	mi.set_instance_shader_parameter("tint", Vector3(0.6, 0.53, 0.45))
	mi.set_instance_shader_parameter("squares", 0.5)
	add_child(mi)
	return mi
