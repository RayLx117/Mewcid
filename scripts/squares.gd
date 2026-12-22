@tool
class_name Squares
extends MultiMeshInstance3D
## A cloud of camera-facing squares pinned to the surface of a model.
## Call cover() for each mesh (size = typical square, in metres), then finish() once. Squares follow their mesh as it
## animates; "strays" follow with a delay, so the model slides away from them.

const SHADER := preload("res://shaders/squares.gdshader")
const STRIDE := 20 # floats per square: 12 transform, 4 colour, 4 custom
const STRAY_CHANCE := 0.13
const MAX_TRAIL := 0.5 # metres

var _nodes: Array[Node3D] = []
var _local_pos: PackedVector3Array = []
var _local_normal: PackedVector3Array = []
var _delay: PackedFloat32Array = [] # seconds, before the "lag" setting
var _trail_pos: PackedVector3Array = []
var _records: Array[Dictionary] = []
var _buffer: PackedFloat32Array = []
var _lag := 0.5
var _rng := RandomNumberGenerator.new()
var _material := ShaderMaterial.new()


func _init() -> void:
	_rng.seed = 7
	top_level = true
	layers = 8
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	_material.shader = SHADER
	material_override = _material


## Scatter squares over a mesh. rest places the mesh on the resting body (for colour).
func cover(node: MeshInstance3D, rest: Transform3D, size: float) -> void:
	var faces := node.mesh.get_faces()
	var sums: PackedFloat32Array = []
	var area := 0.0
	for i in range(0, faces.size(), 3):
		area += (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).length() * 0.5
		sums.append(area)
	var count := clampi(int(area / (size * size) * 3.0), 10, 260)
	var placed: PackedVector3Array = []
	for n in count:
		# Best of several tries, to spread squares evenly.
		var best_pos := Vector3.ZERO
		var best_normal := Vector3.UP
		var best_gap := -1.0
		for attempt in 6:
			var t := mini(sums.bsearch(_rng.randf() * area), sums.size() - 1) * 3
			var u := _rng.randf()
			var v := _rng.randf()
			if u + v > 1.0:
				u = 1.0 - u
				v = 1.0 - v
			var ab := faces[t + 1] - faces[t]
			var ac := faces[t + 2] - faces[t]
			var pos := faces[t] + ab * u + ac * v
			var gap := INF
			for other in placed:
				gap = minf(gap, pos.distance_squared_to(other))
			if gap > best_gap:
				best_gap = gap
				best_pos = pos
				best_normal = ac.cross(ab).normalized() # Godot winds faces clockwise
		placed.append(best_pos)
		var is_stray := _rng.randf() < STRAY_CHANCE
		_records.append({
			"node": node, "pos": best_pos, "normal": best_normal, "rest": rest * best_pos,
			"size": size, "kind": 0, "stray": 1.0 if is_stray else 0.0,
			"delay": _rng.randf_range(0.1, 0.32) if is_stray else 0.0,
			"box": Vector2.ZERO,
			# Strays go underneath, then big squares, then small ones on top.
			"order": (0.0 if is_stray else 1.0) - size + _rng.randf() * 0.5,
		})


## A crisp rectangle drawn on top of the fur: eyes and nose.
func add_feature(node: Node3D, pos: Vector3, box: Vector2, kind: int) -> void:
	_records.append({
		"node": node, "pos": pos, "normal": Vector3.FORWARD, "rest": Vector3.ZERO,
		"size": 0.0, "kind": kind, "stray": 0.0, "delay": 0.0, "box": box,
		"order": 10.0 + kind,
	})


func finish() -> void:
	_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = _records.size()
	_buffer.resize(_records.size() * STRIDE)
	for i in _records.size():
		var r := _records[i]
		_nodes.append(r.node)
		_local_pos.append(r.pos)
		_local_normal.append(r.normal)
		_delay.append(r.delay)
		_trail_pos.append(r.node.global_transform * r.pos)
		var o := i * STRIDE
		_buffer[o + 2] = r.box.x
		_buffer[o + 6] = r.box.y
		_buffer[o + 12] = r.rest.x
		_buffer[o + 13] = r.rest.y
		_buffer[o + 14] = r.rest.z
		_buffer[o + 15] = 1.0
		_buffer[o + 16] = _rng.randf()
		_buffer[o + 17] = r.kind
		_buffer[o + 18] = r.size
		_buffer[o + 19] = r.stray
	_records.clear()
	process_priority = 10 # after the cat has moved


func set_masks(mask: Texture2D, mirror_mask: Texture2D) -> void:
	_material.set_shader_parameter("mask_tex", mask)
	_material.set_shader_parameter("mirror_mask", mirror_mask)


func apply_look(settings: Dictionary) -> void:
	_lag = settings.lag
	for key: String in ["square_size", "opacity", "softness", "stray"]:
		_material.set_shader_parameter(key, settings[key])


func _process(delta: float) -> void:
	if multimesh == null:
		return
	var node: Node3D = null
	var xform := Transform3D.IDENTITY
	var cache := {}
	for i in _nodes.size():
		if _nodes[i] != node:
			node = _nodes[i]
			if not cache.has(node):
				cache[node] = node.global_transform
			xform = cache[node]
		var pos := xform * _local_pos[i]
		var normal := xform.basis * _local_normal[i]
		var delay := _delay[i] * _lag
		if delay > 0.001:
			var trailing := _trail_pos[i].lerp(pos, 1.0 - exp(-delta / delay))
			pos += (trailing - pos).limit_length(MAX_TRAIL)
		_trail_pos[i] = pos
		var o := i * STRIDE
		_buffer[o] = normal.x
		_buffer[o + 4] = normal.y
		_buffer[o + 8] = normal.z
		_buffer[o + 3] = pos.x
		_buffer[o + 7] = pos.y
		_buffer[o + 11] = pos.z
	multimesh.buffer = _buffer
