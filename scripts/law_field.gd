class_name LawField
extends Area3D
## A small piece of the world where things move the way they do somewhere else. What a page said about
## a place or a stuff becomes how it feels to be next to this thing:
## {"gravity": m/s2, "thick": 0 air to 1 honey, "wind": m/s, "bounce": 0 to 1}, each only if it's known.

const WIDE := 4.5              # metres around the thing
const HIGH := 5.0
const FLECKS := 22             # little bits in the air that show what it's like in there
const RANGES := {"gravity": [0.02, 300.0], "thick": [0.05, 1.0], "wind": [2.0, 700.0], "bounce": [0.2, 0.97]}
const SPEEDS := {"km/h": 0.2778, "kph": 0.2778, "kilometres per hour": 0.2778, "kilometers per hour": 0.2778, "mph": 0.447, "miles per hour": 0.447, "m/s": 1.0, "metres per second": 1.0, "meters per second": 1.0, "knots": 0.5144}
const THICK := {"honey|syrup|treacle|molasses|tar": 0.95, "slime|mud|gel|jelly": 0.75, "underwater|under water|seafloor|sea floor|deep sea|ocean floor": 0.5, "thick atmosphere|dense atmosphere|thick air|dense air|viscous": 0.4}

var law := {}
var _flecks: MultiMeshInstance3D
var _at: PackedVector3Array = []
var _wind := Vector3.ZERO
var _clock := 0.0


# --- Reading -------------------------------------------------------------------------------

## What a text says about how things move there. Often nothing.
static func in_text(text: String) -> Dictionary:
	var out := {}
	var g := Reader.gravity_in(text)
	if g > 0.0:
		out.gravity = g
	var hit := Reader._match("(?i)\\b(?:winds?|gusts?)\\b[^.\\n]{0,70}?(\\d[\\d,]*(?:\\.\\d+)?) ?(km/h|kph|kilomet(?:re|er)s per hour|mph|miles per hour|m/s|met(?:re|er)s per second|knots)\\b", text)
	if hit:
		out.wind = Reader._figure(hit.get_string(1)) * SPEEDS[hit.get_string(2).to_lower()]
	hit = Reader._match("(?i)\\bbounc(?:e|es|ing)\\b[^.\\n]{0,40}?(\\d{2}) ?(?:%|percent)", text)
	if hit:
		out.bounce = float(hit.get_string(1)) / 100.0
	elif _count("bouncy|springy|elastic|rubbery|rubber|trampoline", text) >= 2:
		out.bounce = 0.8
	for words: String in THICK:
		if _count(words, text) >= 2:
			out.thick = THICK[words]
			break
	for key: String in out.keys():
		if not (out[key] >= RANGES[key][0] and out[key] <= RANGES[key][1]):
			out.erase(key)
	return out


static func _count(words: String, text: String) -> int:
	return RegEx.create_from_string("(?i)\\b(?:%s)\\b" % words).search_all(text).size()


static func is_sound(d: Variant) -> bool:
	if not d is Dictionary or d.is_empty():
		return false
	for key: Variant in d:
		if not RANGES.has(key) or not d[key] is float or not (d[key] >= RANGES[key][0] and d[key] <= RANGES[key][1]):
			return false
	return true


## "things fall slowly, and there's a wind"
static func told(d: Dictionary) -> String:
	var parts := PackedStringArray()
	if d.has("gravity"):
		parts.append("things fall " + ("slowly" if d.gravity < 9.0 else ("hard" if d.gravity > 10.6 else "like always")))
	if d.has("thick"):
		parts.append("the air is thick" + (" like honey" if d.thick > 0.9 else (" like water" if d.thick > 0.45 and d.thick < 0.6 else "")))
	if d.has("wind"):
		parts.append("there's a wind" + (" that never stops" if d.wind < 40.0 else " you have to hold on in"))
	if d.has("bounce"):
		parts.append("everything bounces")
	return " and ".join(parts)


# --- Being it ------------------------------------------------------------------------------

func _init(what: Dictionary, seed_ := 0) -> void:
	law = what
	collision_layer = 0
	collision_mask = Play.LAYER
	if law.has("gravity"):
		gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
		gravity = law.gravity
	if law.has("thick"):
		linear_damp_space_override = Area3D.SPACE_OVERRIDE_REPLACE
		linear_damp = law.thick * 7.0
		angular_damp_space_override = Area3D.SPACE_OVERRIDE_REPLACE
		angular_damp = law.thick * 5.0
	if law.has("wind"):
		# A real storm would leave nothing standing, so it's felt, not suffered.
		_wind = Vector3.RIGHT.rotated(Vector3.UP, float(seed_ % 628) / 100.0) * wind_force(law.wind)
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = WIDE
	shape.shape.height = 16.0
	add_child(shape)
	if law.has("bounce"):
		body_entered.connect(func(b: Node3D) -> void:
			if b is RigidBody3D and b.physics_material_override:
				b.set_meta("bounce_was", b.physics_material_override.bounce)
				b.physics_material_override.bounce = law.bounce)
		body_exited.connect(func(b: Node3D) -> void:
			if b is RigidBody3D and b.physics_material_override and b.has_meta("bounce_was"):
				b.physics_material_override.bounce = b.get_meta("bounce_was"))


## Metres per second per second, for the wind a page told of.
static func wind_force(speed: float) -> float:
	return clampf(log(1.0 + speed / 6.0) * 1.1, 0.3, 4.5)


func wind() -> Vector3:
	return _wind * (0.75 + 0.25 * sin(_clock * 1.7) * sin(_clock * 0.61))


func _physics_process(delta: float) -> void:
	_clock += delta
	if law.has("wind"):
		for b in get_overlapping_bodies():
			if b is RigidBody3D and not b.freeze:
				b.apply_central_force(wind() * b.mass)


func _process(delta: float) -> void:
	if VoxelPiece.skip_meshes:
		return
	var eye := get_viewport().get_camera_3d()
	var near := eye != null and eye.global_position.distance_to(global_position) < 26.0
	if _flecks == null:
		if not near:
			return
		_make_flecks()
	_flecks.visible = near
	if not near:
		return
	# They fall as things fall here, only much slower, so you can see it before you jump.
	var fall: float = -clampf(sqrt(law.get("gravity", 1.2)) * 0.16, 0.03, 1.6) * (1.0 - 0.7 * law.get("thick", 0.0))
	var blow := wind() * 0.8
	for i in _at.size():
		var p := _at[i]
		p += Vector3(blow.x + sin(_clock * 0.7 + i) * 0.06, fall, blow.z + cos(_clock * 0.6 + i * 2.0) * 0.06) * delta
		if law.has("bounce"):
			p.y = maxf(p.y, 0.0)
		if p.y < 0.05 or Vector2(p.x, p.z).length() > WIDE:
			var out := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * WIDE
			if blow.length() > 0.3 and Vector2(p.x, p.z).length() > WIDE: # in again where the wind comes from
				out = -Vector2(p.x, p.z).limit_length(WIDE * 0.98)
			p = Vector3(out.x, HIGH if p.y < 0.05 else p.y, out.y)
		_at[i] = p
		var size := 0.7 + 0.5 * fmod(i * 0.37, 1.0)
		var fade := clampf(minf(p.y, HIGH - p.y) * 1.6, 0.0, 1.0) * clampf((WIDE - Vector2(p.x, p.z).length()) * 2.0, 0.0, 1.0)
		var up: float = absf(sin(_clock * 2.2 + i)) * law.get("bounce", 0.0) * 0.8
		_flecks.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size * fade, 0.001)), p + Vector3(0, up, 0)))


func _make_flecks() -> void:
	_flecks = MultiMeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.055
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("9aa6d8") if not law.has("thick") else Color("7fc4cf")
	mesh.material = mat
	_flecks.multimesh = MultiMesh.new()
	_flecks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_flecks.multimesh.mesh = mesh
	_flecks.multimesh.instance_count = FLECKS
	_flecks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flecks.custom_aabb = AABB(Vector3(-WIDE, 0, -WIDE), Vector3(WIDE * 2, HIGH + 1, WIDE * 2))
	add_child(_flecks)
	for i in FLECKS:
		var out := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * WIDE
		_at.append(Vector3(out.x, randf() * HIGH, out.y))
