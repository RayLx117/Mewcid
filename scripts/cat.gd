@tool
class_name MewCat
extends Node3D
## The white cat model, its walk, and the colour patches painted on each part.
## The block look itself is made by the shaders; see shaders/look.gdshaderinc.

const CAT_SHADER := preload("res://shaders/cat.gdshader")
const EYE_SHADER := preload("res://shaders/eye.gdshader")
## Radians of leg swing per metre walked; matched to leg length so paws don't skate.
const STRIDE_RATE := 4.6
const EYE_SIZE := Vector2(0.29, 0.115)

# Render layers, see scripts/main.gd.
const BODY_LAYERS := 2 | 4
const EYE_MODEL_LAYERS := 4 | 16
const EYE_LAYER := 8

# Colours are sampled from the reference picture. Each patch is
# [centre, half size, colour] inside the part's box, where every side is at -1 or 1.
# x: 1 is the cat's right, -1 its left.  y: 1 is up.  z: -1 is the front.
# Later patches sit on top of earlier ones.
const HEAD_PAINT := ["9be1d2", [
	[Vector3(1.0, -0.1, 0.1), Vector3(0.22, 1.2, 1.2), "4d86c4"],
	[Vector3(0.68, -0.25, -0.6), Vector3(0.18, 0.7, 0.6), "6fcbd8"],
	[Vector3(0.2, -0.6, -0.6), Vector3(0.3, 0.5, 0.6), "acdcc0"],
	[Vector3(-0.3, 0.0, 0.0), Vector3(0.24, 1.2, 1.2), "b4da84"],
	[Vector3(-0.78, 0.0, 0.0), Vector3(0.36, 1.2, 1.2), "dcd277"],
	[Vector3(-0.15, 0.9, 0.0), Vector3(0.3, 0.3, 1.2), "8fe0c4"],
	[Vector3(0.62, 0.85, 0.0), Vector3(0.45, 0.32, 1.2), "5b7fd0"],
	[Vector3(-0.85, -0.75, -0.4), Vector3(0.32, 0.42, 0.9), "dc9a62"],
	[Vector3(-1.05, 0.05, 0.2), Vector3(0.16, 1.2, 0.98), "de8660"],
	[Vector3(-1.05, -0.2, 0.75), Vector3(0.3, 0.8, 0.42), "d35c52"],
	[Vector3(-1.05, -0.2, 0.9), Vector3(0.3, 0.32, 0.3), "d8468a"],
	[Vector3(0.1, 0.1, 1.05), Vector3(0.55, 0.7, 0.2), "a868c4"],
	[Vector3(0.55, -0.5, 1.05), Vector3(0.5, 0.5, 0.2), "6f8fd6"],
]]
const MUZZLE_PAINT := ["84d8d4", [
	[Vector3(-0.6, 0.0, 0.0), Vector3(0.5, 1.2, 1.2), "a6dcc4"],
]]
const EAR_RIGHT_PAINT := ["b78fd4", [
	[Vector3(-0.45, -0.45, 0.0), Vector3(0.6, 0.6, 1.2), "7a4c9c"],
	[Vector3(0.6, 0.4, 0.0), Vector3(0.4, 0.7, 1.2), "cf9fe0"],
]]
const EAR_LEFT_PAINT := ["dc98d0", [
	[Vector3(-0.5, -0.7, 0.0), Vector3(0.55, 0.42, 1.2), "b4504c"],
	[Vector3(0.5, -0.5, 0.0), Vector3(0.4, 0.6, 1.2), "e6b4d8"],
]]
const BODY_PAINT := ["dea2df", [
	[Vector3(0.0, 0.1, 0.1), Vector3(1.2, 0.35, 1.2), "e08cb0"],
	[Vector3(0.0, -0.45, 0.0), Vector3(1.2, 0.5, 1.2), "cb60c6"],
	[Vector3(0.75, 0.6, -0.8), Vector3(0.45, 0.6, 0.5), "de97db"],
	[Vector3(-0.1, 0.72, -0.85), Vector3(0.52, 0.45, 0.5), "e4dab0"],
	[Vector3(0.75, -0.2, -0.6), Vector3(0.45, 0.35, 0.7), "cc5cae"],
	[Vector3(-1.0, -0.4, -0.35), Vector3(0.5, 0.55, 0.7), "c95cc8"],
	[Vector3(0.8, -0.8, -0.4), Vector3(0.45, 0.4, 0.9), "9560be"],
	[Vector3(-0.9, 0.7, 0.45), Vector3(0.4, 0.6, 0.7), "dea8e2"],
	[Vector3(-0.9, -0.4, 0.42), Vector3(0.4, 0.75, 0.18), "8fded8"],
	[Vector3(-0.8, -0.35, 0.92), Vector3(0.6, 0.7, 0.32), "da6e58"],
	[Vector3(0.7, 0.0, 0.8), Vector3(0.5, 0.6, 0.4), "6f9ada"],
	[Vector3(0.0, 0.9, 0.2), Vector3(0.6, 0.4, 0.5), "e8c0a0"],
]]
const LEG_FRONT_RIGHT_PAINT := ["5b83c9", [
	[Vector3(0.0, 0.95, 0.0), Vector3(1.4, 0.35, 1.4), "9560be"],
	[Vector3(0.0, 0.3, 0.0), Vector3(1.4, 0.32, 1.4), "4b68c0"],
	[Vector3(0.0, -0.5, 0.0), Vector3(1.4, 0.32, 1.4), "7fd8dc"],
	[Vector3(0.0, -1.0, 0.0), Vector3(1.4, 0.24, 1.4), "b4d4e0"],
]]
const LEG_FRONT_LEFT_PAINT := ["b9d67d", [
	[Vector3(0.0, 0.75, 0.0), Vector3(1.4, 0.5, 1.4), "e27c5a"],
	[Vector3(0.0, -0.45, 0.0), Vector3(1.4, 0.3, 1.4), "dfdc9c"],
	[Vector3(0.0, -0.95, 0.0), Vector3(1.4, 0.3, 1.4), "e6dec6"],
]]
const LEG_BACK_RIGHT_PAINT := ["86e2dc", [
	[Vector3(0.0, 0.9, 0.0), Vector3(1.4, 0.25, 1.4), "96d4d0"],
	[Vector3(0.0, -0.85, 0.0), Vector3(1.4, 0.4, 1.4), "dcdfe6"],
]]
const LEG_BACK_LEFT_PAINT := ["e2c868", [
	[Vector3(0.0, 0.7, 0.0), Vector3(1.4, 0.55, 1.4), "da7258"],
	[Vector3(0.0, -0.55, 0.0), Vector3(1.4, 0.24, 1.4), "92d2d0"],
	[Vector3(0.0, -1.0, 0.0), Vector3(1.4, 0.24, 1.4), "dccfc8"],
]]
const TAIL_PAINT := ["b264c4", [
	[Vector3(0.0, -0.95, 0.0), Vector3(1.6, 0.18, 1.6), "de7858"],
	[Vector3(0.0, 0.0, 0.0), Vector3(1.6, 0.14, 1.6), "d29ad4"],
	[Vector3(0.0, 0.24, 0.0), Vector3(1.6, 0.13, 1.6), "e6e09a"],
	[Vector3(0.0, 0.5, 0.0), Vector3(1.6, 0.15, 1.6), "badc82"],
	[Vector3(0.0, 0.78, 0.0), Vector3(1.6, 0.14, 1.6), "72ccc4"],
	[Vector3(-0.8, 0.62, 0.0), Vector3(0.7, 0.16, 1.6), "5cb8b4"],
	[Vector3(-0.7, 0.9, 0.0), Vector3(0.8, 0.1, 1.6), "b478cc"],
	[Vector3(0.6, 1.0, 0.0), Vector3(0.7, 0.12, 1.6), "86d8dc"],
]]

## Set by main.gd. Metres per second along the ground.
var speed := 0.0

var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _head: Node3D
var _body: Node3D
var _eyes: Array[Node3D] = []
var _eye_material := ShaderMaterial.new()
var _walk := 0.0
var _time := 0.0
var _seed := 0.0


func _ready() -> void:
	_eye_material.shader = EYE_SHADER
	_eye_material.set_shader_parameter("size", EYE_SIZE)
	_eye_material.render_priority = 100 # above the filter
	_build()


func set_mask(mask: Texture2D) -> void:
	_eye_material.set_shader_parameter("mask_tex", mask)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	_walk = fmod(_walk + speed * delta * STRIDE_RATE, TAU)
	var stride := clampf(speed / 1.6, 0.0, 1.0)
	for i in _hips.size():
		# Diagonal legs move together.
		var phase := _walk + (0.0 if i == 0 or i == 3 else PI)
		_hips[i].rotation.x = sin(phase) * 0.42 * stride
		_knees[i].rotation.x = -maxf(cos(phase), 0.0) * 0.75 * stride # lift on the way forward
	var bob := absf(cos(_walk)) * stride
	_body.position.y = sin(_time * 1.6) * 0.008 - 0.04 * stride + bob * 0.05
	_head.position.y = 1.2 - bob * 0.02
	_head.rotation = Vector3(
		sin(_time * 1.1) * 0.015 + sin(_walk * 2.0) * 0.03 * stride,
		sin(_time * 0.5) * 0.06 * (1.0 - stride * 0.7),
		0.0)
	for i in _tail.size():
		var idle := sin(_time * 1.2 - i * 0.45) * 0.028
		var walking := sin(_walk - i * 0.45) * 0.055
		_tail[i].rotation.z = lerpf(idle, walking, stride)
		_tail[i].rotation.x = 0.035 * stride
	var blink := 0.28 if fmod(_time, 4.7) > 4.56 else 1.0
	for eye in _eyes:
		eye.scale.y = blink


func _build() -> void:
	_body = _pivot(self, Vector3.ZERO)
	var body_box := AABB(Vector3(-0.3, 0.54, -0.66), Vector3(0.6, 0.72, 1.28))
	_box(_body, body_box.get_center(), body_box.size, 9.0, BODY_PAINT)

	var leg_paint := [LEG_FRONT_LEFT_PAINT, LEG_FRONT_RIGHT_PAINT, LEG_BACK_LEFT_PAINT, LEG_BACK_RIGHT_PAINT]
	for z: float in [-0.55, 0.53]:
		for x: float in [-0.17, 0.17]:
			var paint: Array = leg_paint[_hips.size()]
			var hip := _pivot(self, Vector3(x, 0.72, z))
			# Front legs reach up over the chest, like in the reference.
			var top := 0.18 if z < 0.0 else 0.1
			var leg_box := AABB(Vector3(x - 0.14, 0.0, z - 0.2), Vector3(0.28, 0.72 + top, 0.36))
			_seed += 1.0
			_box(hip, Vector3(0, (top - 0.36) * 0.5, -0.02), Vector3(0.24, 0.36 + top, 0.24), 9.0, paint, leg_box)
			var knee := _pivot(hip, Vector3(0, -0.34, 0))
			_box(knee, Vector3(0, -0.16, 0), Vector3(0.19, 0.42, 0.18), 9.0, paint, leg_box)
			_box(knee, Vector3(0, -0.31, -0.04), Vector3(0.2, 0.12, 0.25), 7.0, paint, leg_box)
			_hips.append(hip)
			_knees.append(knee)

	_head = _pivot(_body, Vector3(0, 1.2, -0.5))
	_seed += 1.0
	_box(_head, Vector3(0, 0.34, -0.14), Vector3(0.96, 0.68, 0.72), 9.0, HEAD_PAINT)
	_seed += 1.0
	_box(_head, Vector3(0, 0.17, -0.48), Vector3(0.44, 0.24, 0.24), 8.0, MUZZLE_PAINT)
	_ear(Vector3(0.32, 0.66, -0.1), 1.0, EAR_RIGHT_PAINT)
	_ear(Vector3(-0.32, 0.66, -0.1), -1.0, EAR_LEFT_PAINT)
	for side: float in [-1.0, 1.0]:
		_eye(Vector3(side * 0.24, 0.35, -0.5))

	_seed += 1.0
	var parent := _body
	var at := Vector3(0, 1.12, 0.46)
	var tail_box := AABB(Vector3(-0.12, 1.12, 0.34), Vector3(0.24, 1.68, 0.24))
	for i in 7:
		var seg := _pivot(parent, at)
		_box(seg, Vector3(0, 0.12, 0), Vector3(0.24, 0.36 if i < 6 else 0.3, 0.24), 9.0, TAIL_PAINT, tail_box)
		_tail.append(seg)
		parent = seg
		at = Vector3(0, 0.235, 0)
	_box(parent, Vector3(0.05, 0.3, 0), Vector3(0.1, 0.16, 0.1), 9.0, TAIL_PAINT, tail_box)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## A box with softened corners. roundness 2 is an egg, higher is boxier.
## paint_box (in resting body space) lets several parts share one paint job.
func _box(parent: Node3D, pos: Vector3, size: Vector3, roundness: float, paint: Array, paint_box := AABB()) -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 48
	sphere.rings = 24
	sphere.radius = 1.0
	sphere.height = 2.0
	var half := size * 0.5
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var e := roundness - 1.0
	for i in verts.size():
		var a := verts[i].abs()
		var v := verts[i] / pow(pow(a.x, roundness) + pow(a.y, roundness) + pow(a.z, roundness), 1.0 / roundness)
		a = v.abs()
		normals[i] = (Vector3(pow(a.x, e), pow(a.y, e), pow(a.z, e)) * v.sign() / half).normalized()
		verts[i] = v * half
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_add_painted(parent, pos, mesh, paint, paint_box)


## A triangular wedge whose outer edge is nearly upright.
func _ear(pos: Vector3, side: float, paint: Array) -> void:
	_seed += 1.0
	var prism := PrismMesh.new()
	prism.size = Vector3(0.31, 0.42, 0.16)
	prism.left_to_right = 0.76 if side > 0.0 else 0.24
	_add_painted(_head, pos + Vector3(0, 0.17, 0), prism, paint, AABB())


func _add_painted(parent: Node3D, pos: Vector3, mesh: Mesh, paint: Array, paint_box: AABB) -> void:
	var mi := _add_mesh(parent, pos, mesh, BODY_LAYERS)
	var to_box := Transform3D.IDENTITY
	if paint_box.has_volume():
		var n: Node3D = mi
		while n != self:
			to_box = n.transform * to_box
			n = n.get_parent()
	else:
		paint_box = mesh.get_aabb()
	var half := paint_box.size * 0.5
	to_box = Transform3D(Basis.from_scale(Vector3.ONE / half), -paint_box.get_center() / half) * to_box
	var centers: PackedVector3Array = []
	var halves: PackedVector3Array = []
	var colors: PackedVector3Array = []
	for p: Array in paint[1]:
		centers.append(p[0])
		halves.append(p[1])
		colors.append(_rgb(p[2]))
	var mat: ShaderMaterial = mi.material_override
	mat.set_shader_parameter("to_paint", to_box)
	mat.set_shader_parameter("paint_size", half)
	mat.set_shader_parameter("base_color", _rgb(paint[0]))
	mat.set_shader_parameter("patch_count", centers.size())
	mat.set_shader_parameter("patch_center", centers)
	mat.set_shader_parameter("patch_half", halves)
	mat.set_shader_parameter("patch_color", colors)
	mat.set_shader_parameter("seed", _seed)


func _eye(pos: Vector3) -> void:
	var eye := _pivot(_head, pos)
	_eyes.append(eye)
	# Drawn crisply over the filter...
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mi := _add_mesh(eye, Vector3.ZERO, quad, EYE_LAYER)
	mi.material_override = _eye_material
	mi.extra_cull_margin = 1.0
	# ...and as plain boxes for the white model and the floor reflection.
	for part: Array in [[Vector3(EYE_SIZE.x, EYE_SIZE.y, 0.03), 0.92], [Vector3(EYE_SIZE.x * 0.66, EYE_SIZE.y, 0.05), 0.2]]:
		var box := BoxMesh.new()
		box.size = part[0]
		var m := _add_mesh(eye, Vector3.ZERO, box, EYE_MODEL_LAYERS)
		m.material_override.set_shader_parameter("base_color", Vector3.ONE * part[1])
		m.material_override.set_shader_parameter("dark", part[1] < 0.5)


func _add_mesh(parent: Node3D, pos: Vector3, mesh: Mesh, render_layers: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.layers = render_layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = CAT_SHADER
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _rgb(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r, c.g, c.b)
