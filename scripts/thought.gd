class_name Thought
extends SoftThing
## The blurry shape above the cat's head. A hint of what is on its mind, never a label:
## a rough outline that comes and goes, and gets clearer as it makes up its mind.

const CUBES := 9    # across the longest side
const CUBE := 0.085
const REDRAW := 0.28 # seconds between changes

## Shapes for thoughts that aren't sculptures. Same format as designs.
const SIGNS := {
	"tower": [["box", 0, 0, 0, 5, 5, 5, 0], ["box", 0, 5, 0, 5, 5, 5, 1], ["box", 1, 10, 0, 5, 5, 5, 2], ["box", 0, 15, 0, 5, 5, 5, 0]],
	"dominoes": [["box", -9, 0, 0, 2, 9, 5, 0], ["box", -4, 0, 0, 2, 9, 5, 1], ["box", 1, 0, 0, 2, 9, 5, 2], ["box", 6, 0, 0, 2, 9, 5, 0]],
	"roll": [["box", -6, 0, 0, 4, 9, 4, 1], ["box", -2, 0, 0, 4, 6, 4, 1], ["box", 2, 0, 0, 4, 3, 4, 1], ["ball", -6, 9, 0, 6, 6, 6, 0]],
	"drop": [["ball", 0, 12, 0, 8, 8, 8, 0], ["box", -4, 0, 0, 5, 4, 5, 1], ["box", 4, 0, 0, 5, 4, 5, 2]],
	"drift": [["box", -6, 2, 0, 5, 5, 5, 0], ["box", 1, 8, 0, 5, 5, 5, 1], ["box", 7, 14, 0, 5, 5, 5, 2]],
	"you": [["box", 0, 0, 0, 5, 9, 4, 1], ["ball", 0, 9, 0, 7, 7, 7, 0]],
	"home": [["box", 0, 0, 0, 13, 8, 9, 1], ["box", 0, 8, 0, 9, 3, 9, 0], ["box", 0, 11, 0, 5, 3, 9, 0]],
	"sleep": [["tube", 0, 0, 0, 17, 17, 5, 2], ["cut", 5, 3, 0, 15, 15, 9, 2]],
}

var clarity := 0.0
var showing := false

var _shapes: Array = []  # each a Dictionary: Vector3i -> colour
var _current := 0
var _mesh := ArrayMesh.new()
var _timer := 0.0
var _swap := 0.0
var _sway := 0.0
var _presence := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	bounds = AABB(Vector3.ONE * -0.62, Vector3.ONE * 1.24)
	var mi := _add_mesh(self, Vector3.ZERO, _mesh, BODY_LAYERS)
	mi.material_override.set_shader_parameter("cube_colors", true)
	super()
	visible = false


## Up to two things: torn between them, it flickers from one to the other.
func think_of(shapes: Array) -> void:
	_shapes = shapes.filter(func(s: Dictionary) -> bool: return not s.is_empty())
	_current = 0
	_swap = 1.6
	clarity = 0.1
	showing = not _shapes.is_empty()
	_timer = 0.0


func make_up_mind() -> void:
	if _shapes.size() > 1:
		_shapes = [_shapes[0]]
		_current = 0


func forget() -> void:
	showing = false


static func from_design(design: Design, colors: Array[Color]) -> Dictionary:
	var longest := maxi(design.size.x, maxi(design.size.y, design.size.z))
	var f := maxf(float(longest) / CUBES, 1.0)
	var votes := {}
	for c: Vector3i in design.cells:
		var p := Vector3i((Vector3(c - design.low) / f).floor())
		if not votes.has(p):
			votes[p] = [0, design.cells[c]]
		votes[p][0] += 1
	var out := {}
	var middle := Vector3i((Vector3(design.size) / f * 0.5).floor())
	for p: Vector3i in votes:
		if votes[p][0] > f * f * f * 0.3:
			out[p - middle] = colors[votes[p][1]]
	return out


static func from_sign(name: String, colors: Array[Color]) -> Dictionary:
	var parts := []
	for row: Array in SIGNS.get(name, []):
		var part := {"shape": "tube" if row[0] == "cut" else row[0], "at": [row[1], row[2], row[3]], "size": [row[4], row[5], row[6]], "color": row[7]}
		if row[0] in ["tube", "cut"]:
			part.axis = "z"
		if row[0] == "cut":
			part.carve = true
		parts.append(part)
	return {} if parts.is_empty() else from_design(Design.from_recipe({"name": name, "parts": parts}), colors)


## Follows its place above the head loosely, like something on a string.
func follow(place: Vector3, you: Vector3, delta: float) -> void:
	if not visible:
		global_position = place
	global_position = global_position.lerp(place, 1.0 - exp(-2.6 * delta))
	# Sways, but keeps its good side toward you.
	_sway += delta * 0.6
	rotation.y = lerp_angle(rotation.y, atan2(place.x - you.x, place.z - you.z) + PI + sin(_sway) * 0.45, 1.0 - exp(-2.0 * delta))
	_presence = move_toward(_presence, 1.0 if showing else 0.0, delta * 0.7)
	visible = _presence > 0.02
	if not visible:
		return
	_swap -= delta
	if _swap <= 0.0 and _shapes.size() > 1:
		_current = 1 - _current
		_swap = _rng.randf_range(0.9, 2.2)
		clarity *= 0.6
	_timer -= delta
	if _timer <= 0.0:
		_timer = REDRAW
		_draw()


func _draw() -> void:
	_mesh.clear_surfaces()
	if _shapes.is_empty():
		return
	var shape: Dictionary = _shapes[_current]
	var there := {}
	var share := _presence * lerpf(0.2, 1.0, smoothstep(0.0, 0.8, clarity))
	for p: Vector3i in shape:
		if _rng.randf() < share:
			there[p] = true
	var verts: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colors: PackedColorArray = []
	var indices: PackedInt32Array = []
	var loose := (1.0 - smoothstep(0.0, 0.8, clarity)) * 2.4
	for p: Vector3i in there:
		var off := Vector3(_rng.randf() - 0.5, _rng.randf() - 0.5, _rng.randf() - 0.5) * loose
		var c: Color = (shape[p] as Color).lerp(Color(0.86, 0.9, 1.0), lerpf(0.6, 0.12, clarity))
		for dir in Design.DIRECTIONS:
			if there.has(p + dir) and loose < 0.25:
				continue
			var d := Vector3(dir)
			var u := Vector3(d.y, d.z, d.x)
			var v := d.cross(u)
			var first := verts.size()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				verts.append((Vector3(p) + off + (d + u * corner.x + v * corner.y) * 0.5) * CUBE)
				normals.append(d)
				colors.append(c)
			for k: int in [0, 2, 1, 0, 3, 2]:
				indices.append(first + k)
	if verts.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
