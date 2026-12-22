@tool
class_name MewCat
extends Node3D
## Placeholder cat built from soft white shapes, with a simple walk.
## Every part is also covered in squares (scripts/squares.gd).

const CAT_SHADER := preload("res://shaders/cat.gdshader")
const FUR := 0
const EYE_WHITE := 1
const PUPIL := 2
const NOSE := 3

## Set by main.gd. Metres per second along the ground.
var speed := 0.0

var _legs: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _head: Node3D
var _body: Node3D
var _eyes: Array[Node3D] = []
var _walk := 0.0
var _time := 0.0
var _render_layers := 2 | 4
var _squares: Squares


func _ready() -> void:
	if Engine.is_editor_hint():
		_build()
		return
	_squares = Squares.new()
	add_child(_squares)
	_build()
	_squares.finish()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_walk += speed * delta * 3.6
	var stride := clampf(speed / 2.0, 0.0, 1.0)
	for i in _legs.size():
		var side := 0.0 if i == 0 or i == 3 else PI
		_legs[i].rotation.x = sin(_walk + side) * 0.5 * stride
	_body.position.y = sin(_time * 2.0) * 0.012 + absf(sin(_walk)) * 0.05 * stride
	_head.rotation = Vector3(sin(_time * 1.3) * 0.03, sin(_time * 0.6) * 0.12, sin(_time * 0.9) * 0.03)
	for i in _tail.size():
		_tail[i].rotation.z = sin(_time * 1.7 - i * 0.55) * 0.07
	var blink := 0.15 if fmod(_time, 4.3) > 4.15 else 1.0
	for eye in _eyes:
		eye.scale.y = blink


func set_masks(mask: Texture2D, mirror_mask: Texture2D) -> void:
	_squares.set_masks(mask, mirror_mask)


func apply_look(settings: Dictionary) -> void:
	_squares.apply_look(settings)


func _build() -> void:
	_body = _pivot(self, Vector3.ZERO)
	_part(_body, Vector3(0, 1.02, 0.12), Vector3(0.43, 0.42, 0.74), 2.8)
	_part(_body, Vector3(0, 1.1, -0.36), Vector3(0.4, 0.46, 0.34), 2.6) # chest

	for z: float in [-0.4, 0.62]:
		for x: float in [-0.25, 0.25]:
			var hip := _pivot(self, Vector3(x, 0.85, z))
			_part(hip, Vector3(0, -0.4, 0), Vector3(0.15, 0.45, 0.16), 3.5)
			_part(hip, Vector3(0, -0.77, -0.06), Vector3(0.155, 0.08, 0.21), 3.0) # paw
			_legs.append(hip)

	_head = _pivot(_body, Vector3(0, 1.45, -0.55))
	_part(_head, Vector3(0, 0.22, -0.12), Vector3(0.56, 0.4, 0.42), 3.6)
	_part(_head, Vector3(0, 0.08, -0.52), Vector3(0.21, 0.14, 0.13), 3.0) # muzzle
	_part(_head, Vector3(0, 0.14, -0.65), Vector3(0.06, 0.045, 0.04), 3.0, NOSE)
	for side: float in [-1.0, 1.0]:
		_ear(_head, Vector3(side * 0.37, 0.72, -0.08), side)
		var eye := _pivot(_head, Vector3(side * 0.27, 0.27, -0.5))
		_part(eye, Vector3.ZERO, Vector3(0.17, 0.062, 0.06), 8.0, EYE_WHITE)
		_part(eye, Vector3(0, 0, -0.03), Vector3(0.105, 0.066, 0.06), 8.0, PUPIL)
		_eyes.append(eye)

	var parent := _body
	var at := Vector3(0, 1.2, 0.78)
	for i in 8:
		var seg := _pivot(parent, at)
		if i == 0:
			seg.rotation.x = 0.12
		_part(seg, Vector3(0, 0.1, 0), Vector3(0.115, 0.17, 0.115), 3.0)
		_tail.append(seg)
		parent = seg
		at = Vector3(0, 0.2, 0)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## A rounded box / egg: roundness 2 is an ellipsoid, higher is boxier.
func _part(parent: Node3D, pos: Vector3, radii: Vector3, roundness: float, kind := FUR) -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 40
	sphere.rings = 20
	sphere.radius = 1.0
	sphere.height = 2.0
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in verts.size():
		var v := verts[i].normalized()
		var a := v.abs()
		var len_k := pow(pow(a.x, roundness) + pow(a.y, roundness) + pow(a.z, roundness), 1.0 / roundness)
		v /= len_k
		a = v.abs()
		var e := roundness - 1.0
		normals[i] = (Vector3(pow(a.x, e), pow(a.y, e), pow(a.z, e)) * v.sign() / radii).normalized()
		verts[i] = v * radii
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_add_mesh(parent, pos, mesh, kind)


func _ear(parent: Node3D, pos: Vector3, side: float) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.015
	cone.bottom_radius = 0.19
	cone.height = 0.36
	var ear := _pivot(parent, pos)
	ear.rotation.z = -side * 0.12
	_add_mesh(ear, Vector3.ZERO, cone, FUR, 0.12)


func _add_mesh(parent: Node3D, pos: Vector3, mesh: Mesh, kind: int, square_size := 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.layers = _render_layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var rest := Transform3D.IDENTITY
	var n: Node3D = mi
	while n != self:
		rest = n.transform * rest
		n = n.get_parent()
	var mat := ShaderMaterial.new()
	mat.shader = CAT_SHADER
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("rest_xform", rest)
	mi.material_override = mat
	var size := mesh.get_aabb().size
	var thinnest := minf(size.x, minf(size.y, size.z))
	mat.set_shader_parameter("shrink", 0.0 if square_size > 0.0 else minf(0.08, thinnest * 0.12))
	if _squares == null:
		return
	if kind == FUR:
		_squares.cover(mi, rest, square_size if square_size > 0.0 else clampf(thinnest * 0.62, 0.17, 0.32))
	else:
		var box := mesh.get_aabb()
		_squares.add_feature(mi, Vector3(0, 0, box.position.z), Vector2(box.size.x, box.size.y), kind)
