@tool
class_name Computer
extends StaticBody3D
## The big computer in the middle of the world: a terminal on each side, a giant screen above each
## one, and a beam into the sky so it can be found from anywhere. How it works comes in step 5.

## One color per side, so you always know which side you're on: front (toward +z), right, back, left.
const SIDES: Array[Color] = [Color("ff8fc4"), Color("ffd36b"), Color("7fe3c4"), Color("8fb4ff")]
const BIG := Vector2(4.0, 2.4)     # metres
const SMALL := Vector2(1.12, 0.7)
const REACH := 2.4                 # from the middle to the edge of a keyboard
const TOP := 9.2                   # where the beam starts
const PLAZA := 3.6                 # kept open around it, and lanes in four directions
const LANE := 0.5

## What a face shows, see shaders/computer.gdshader.
enum {PLAIN, VENTS, STRIP, KEYS, LIGHTS}

var screen := ComputerScreen.new()

var _view := SubViewport.new()
var _halo: MeshInstance3D
var _st: SurfaceTool
var _side := 0


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("solids")
	_view.size = ComputerScreen.SIZE
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view, false, Node.INTERNAL_MODE_BACK)
	_view.add_child(screen)
	screen.changed.connect(func() -> void: _view.render_target_update_mode = SubViewport.UPDATE_ONCE)
	_build_body()
	_build_screens()
	_build_halo()
	_build_beam()
	# Its legs and consoles make a plus, and the middle is round.
	for size: Vector3 in [Vector3(1.6, 2.1, REACH * 2.0), Vector3(REACH * 2.0, 2.1, 1.6), Vector3(3.1, 2.1, 3.1)]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		shape.position.y = size.y * 0.5
		add_child(shape, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	_halo.rotation.y += delta * 0.12
	_halo.position.y = TOP + 0.35 + 0.08 * sin(Time.get_ticks_msec() * 0.0006)


func ground_area() -> Rect2:
	return Rect2(position.x - REACH, position.z - REACH, REACH * 2.0, REACH * 2.0)


## Ground that stays open, though anyone can walk on it.
func open_ground() -> Array[Rect2]:
	var far := Ground.EXTENT
	return [
		Rect2(position.x - PLAZA, position.z - PLAZA, PLAZA * 2.0, PLAZA * 2.0),
		Rect2(-far, position.z - LANE, far * 2.0, LANE * 2.0),
		Rect2(position.x - LANE, -far, LANE * 2.0, far * 2.0),
	]


# --- The body -----------------------------------------------------------------------------

func _build_body() -> void:
	_begin()
	# A round step, then a core full of little lights.
	_prism(2.12, 2.05, 0.0, 0.14, 0.42)
	_prism(1.86, 1.8, 0.14, 0.3, 0.55)
	_prism(1.82, 1.82, 0.075, 0.1, 1.0, STRIP)
	_prism(1.2, 0.92, 0.3, 3.1, 0.16, LIGHTS)
	for y: float in [0.3, 1.5, 2.7]:
		_prism(1.34 - y * 0.09, 1.31 - y * 0.09, y, y + 0.16, 0.5)
	# It widens under the big screens.
	_prism(1.02, 1.55, 3.1, 3.5, 0.4)
	_prism(1.6, 1.6, 3.5, 3.6, 1.0, STRIP)
	_prism(1.55, 2.2, 3.6, 3.86, 0.3, VENTS)
	_prism(2.0, 2.0, 3.86, 6.3, 0.12)
	# The roof, and the mast that carries the light.
	_prism(2.75, 1.5, 6.38, 6.85, 0.34)
	_prism(1.2, 0.8, 6.85, 7.35, 0.5)
	_prism(0.86, 0.86, 7.35, 7.42, 1.0, STRIP)
	_prism(0.5, 0.36, 7.42, 8.7, 0.22, LIGHTS)
	for y: float in [7.75, 8.15, 8.55]:
		_prism(0.62, 0.58, y, y + 0.1, 0.55)
	_prism(0.3, 0.2, 8.7, TOP, 1.0, STRIP)
	for side in 4:
		_side = side
		_build_console(Transform3D(Basis(Vector3.UP, side * PI * 0.5)))
	# Antennas, on one corner only. Someone added these later.
	_side = 1
	_beam(Vector3(1.0, 6.7, -1.1), Vector3(1.05, 8.9, -1.15), 0.05, 0.02, 0.6)
	_beam(Vector3(1.05, 8.9, -1.15), Vector3(1.05, 9.0, -1.15), 0.07, 0.07, 1.0, STRIP)
	_beam(Vector3(1.3, 6.7, -0.8), Vector3(1.36, 8.0, -0.84), 0.05, 0.02, 0.6)
	_beam(Vector3(1.36, 8.0, -0.84), Vector3(1.36, 8.08, -0.84), 0.06, 0.06, 1.0, STRIP)
	_finish("Body")


## One side: the desk with its screen, the big screen above, and the leg on the corner to its right.
func _build_console(turn: Transform3D) -> void:
	# The desk.
	_block(turn * _at(Vector3(0, 0.44, 1.68)), Vector3(1.16, 0.88, 0.86), 0.34, VENTS)
	_block(turn * _at(Vector3(0, 0.84, 1.8)), Vector3(1.5, 0.12, 1.06), 0.5)
	_block(turn * _at(Vector3(0, 0.76, 2.2)), Vector3(1.3, 0.035, 0.12), 1.0, STRIP)
	_block(turn * _at(Vector3(0, 0.94, 2.0), 0.2), Vector3(1.34, 0.07, 0.66), 0.62, PLAIN, KEYS)
	for x: float in [-0.71, 0.71]: # armrests
		_block(turn * _at(Vector3(x, 0.97, 1.92), 0.2), Vector3(0.09, 0.16, 0.84), 0.5)
	# The small screen, in a deep hood.
	var tilt := -0.16
	_block(turn * _at(Vector3(0, 1.55, 1.2), tilt), Vector3(1.3, 0.94, 0.62), 0.42)
	_block(turn * _at(Vector3(0, 2.0, 1.35), tilt + 0.1), Vector3(1.46, 0.09, 0.86), 0.58)
	for x: float in [-0.69, 0.69]:
		_block(turn * _at(Vector3(x, 1.55, 1.3), tilt), Vector3(0.09, 1.0, 0.72), 0.5)
	_block(turn * _at(Vector3(0, 1.1, 1.52), tilt), Vector3(1.26, 0.09, 0.14), 0.55, LIGHTS)
	_block(turn * _at(Vector3(0, 2.07, 1.5), tilt + 0.1), Vector3(0.9, 0.03, 0.04), 1.0, STRIP)
	# Cables from the hood up to the big screen.
	for x: float in [-0.42, -0.3, 0.38]:
		_beam(turn * Vector3(x, 1.98, 1.0), turn * Vector3(x * 1.2, 2.7, 1.22), 0.05, 0.05, 0.3)
		_beam(turn * Vector3(x * 1.2, 2.7, 1.22), turn * Vector3(x * 1.5, 3.7, 1.7), 0.05, 0.05, 0.3)
	# The big screen's case.
	var big := turn * _big_screen()
	_block(big * _at(Vector3(0, 0, -0.17)), Vector3(BIG.x + 0.24, BIG.y + 0.24, 0.26), 0.2)
	for y: float in [-1.0, 1.0]:
		_block(big * _at(Vector3(0, y * (BIG.y * 0.5 + 0.1), 0)), Vector3(BIG.x + 0.4, 0.18, 0.2), 0.48)
		_block(big * _at(Vector3(y * (BIG.x * 0.5 + 0.1), 0, 0)), Vector3(0.18, BIG.y + 0.1, 0.2), 0.48)
	_block(big * _at(Vector3(0, -BIG.y * 0.5 - 0.23, 0.02)), Vector3(2.6, 0.05, 0.08), 1.0, STRIP)
	_block(big * _at(Vector3(0, BIG.y * 0.5 + 0.28, -0.05)), Vector3(1.5, 0.2, 0.22), 0.4, LIGHTS)
	# The leg on the corner: out of the ground, in toward the core, out again to hold the screens.
	var corner := turn * Transform3D(Basis(Vector3.UP, PI * 0.25))
	_beam(corner * Vector3(0, 0, 2.42), corner * Vector3(0, 0.32, 2.3), 0.62, 0.5, 0.5)
	_beam(corner * Vector3(0, 0.2, 2.3), corner * Vector3(0, 2.9, 1.42), 0.36, 0.28, 0.4)
	_beam(corner * Vector3(0, 0.5, 2.42), corner * Vector3(0, 2.6, 1.72), 0.07, 0.07, 1.0, STRIP)
	_beam(corner * Vector3(0, 2.8, 1.38), corner * Vector3(0, 3.9, 2.75), 0.3, 0.26, 0.45)
	_beam(corner * Vector3(0, 3.6, 2.72), corner * Vector3(0, 6.5, 3.2), 0.3, 0.3, 0.42)
	_beam(corner * Vector3(0, 6.5, 3.2), corner * Vector3(0, 7.1, 3.0), 0.3, 0.06, 0.55)
	# Fins around the light.
	_beam(corner * Vector3(0, 6.9, 0.95), corner * Vector3(0, 8.5, 0.72), 0.16, 0.12, 0.45)
	_beam(corner * Vector3(0, 8.45, 0.72), corner * Vector3(0, TOP + 0.1, 0.4), 0.12, 0.04, 0.6)


static func _big_screen() -> Transform3D:
	return _at(Vector3(0, 5.1, 2.25), 0.13) # leans over you


static func _small_screen() -> Transform3D:
	return _at(Vector3(0, 1.55, 1.2), -0.16) * _at(Vector3(0, 0.02, 0.315))


static func _at(where: Vector3, lean := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, lean), where)


# --- Screens, halo and beam ---------------------------------------------------------------

func _build_screens() -> void:
	for side in 4:
		for big: bool in [true, false]:
			var mi := MeshInstance3D.new()
			mi.mesh = QuadMesh.new()
			mi.mesh.size = BIG if big else SMALL
			mi.transform = Transform3D(Basis(Vector3.UP, side * PI * 0.5)) * (_big_screen() if big else _small_screen())
			mi.material_override = ShaderMaterial.new()
			mi.material_override.shader = preload("res://shaders/computer_screen.gdshader")
			mi.material_override.set_shader_parameter("picture", _view.get_texture())
			var part := ComputerScreen.part(-1 if big else side)
			mi.material_override.set_shader_parameter("part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
			mi.material_override.set_shader_parameter("tint", SIDES[side])
			mi.layers = 1 | 16
			add_child(mi, false, Node.INTERNAL_MODE_BACK)


func _build_halo() -> void:
	_begin()
	for i in 8:
		if i % 4 == 3: # not quite closed, so you can see it turn
			continue
		var a := Vector3(0, 0, 1.15).rotated(Vector3.UP, i * TAU / 8.0 + 0.06)
		var b := Vector3(0, 0, 1.15).rotated(Vector3.UP, (i + 1) * TAU / 8.0 - 0.06)
		_side = i / 2
		_beam(a, b, 0.09, 0.09, 1.0, STRIP)
	_halo = _finish("Halo")


func _build_beam() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.mesh.size = Vector2(1.0, 150.0)
	mi.position.y = TOP - 0.2 + 75.0
	mi.material_override = ShaderMaterial.new()
	mi.material_override.shader = preload("res://shaders/beam.gdshader")
	mi.custom_aabb = AABB(Vector3(-3, -75, -3), Vector3(6, 150, 6))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi, false, Node.INTERNAL_MODE_BACK)


# --- Shapes -------------------------------------------------------------------------------
# Every face knows its own size in metres (UV, UV2) and what it is (color), so one material
# can draw panel edges, vents, keys and lights on all of them, in one go.

func _begin() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _finish(title: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = _st.commit()
	mi.material_override = ShaderMaterial.new()
	mi.material_override.shader = preload("res://shaders/computer.gdshader")
	mi.material_override.set_shader_parameter("sides", PackedColorArray(SIDES))
	mi.layers = 1 | 16 # seen directly and in the floor
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi, false, Node.INTERNAL_MODE_BACK)
	return mi


## a to d: bottom left, bottom right, top right, top left, seen from outside.
func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: float, kind := PLAIN) -> void:
	var low := a.distance_to(b) * 0.5
	var high := d.distance_to(c) * 0.5
	var tall := ((a + b) * 0.5).distance_to((c + d) * 0.5) * 0.5
	var normal := (b - a + c - d).cross(d - a + c - b).normalized()
	var points: Array[Vector3] = [a, b, c, d]
	var uv: Array[Vector2] = [Vector2(-low, -tall), Vector2(low, -tall), Vector2(high, tall), Vector2(-high, tall)]
	var half: Array[Vector2] = [Vector2(low, tall), Vector2(low, tall), Vector2(high, tall), Vector2(high, tall)]
	for i: int in [0, 2, 1, 0, 3, 2]:
		_st.set_normal(normal)
		_st.set_color(Color(shade, kind / 8.0, _side / 4.0))
		_st.set_uv(uv[i])
		_st.set_uv2(half[i])
		_st.add_vertex(points[i])


## Eight sides, narrower or wider at the top. Glowing ones take the color of the side they face.
func _prism(low: float, high: float, from: float, to: float, shade: float, kind := PLAIN) -> void:
	for i in 8:
		var a := Vector3(0, 0, 1).rotated(Vector3.UP, (i - 0.5) * TAU / 8.0) / cos(PI / 8.0)
		var b := Vector3(0, 0, 1).rotated(Vector3.UP, (i + 0.5) * TAU / 8.0) / cos(PI / 8.0)
		var up := Vector3(0, to, 0)
		var down := Vector3(0, from, 0)
		_side = (i / 2) % 4
		_face(a * low + down, b * low + down, b * high + up, a * high + up, shade, kind)
		_face(a * high + up, b * high + up, up, up, shade, PLAIN if kind != STRIP else STRIP)
		_face(b * low + down, a * low + down, down, down, shade * 0.6)


## A box. "front" is what the side facing out shows, "above" the top.
func _block(at: Transform3D, size: Vector3, shade: float, front := PLAIN, above := PLAIN) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for i in 8:
		p.append(at * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	var rest := STRIP if front == STRIP else PLAIN
	_face(p[4], p[5], p[7], p[6], shade, front)
	_face(p[1], p[0], p[2], p[3], shade, rest)
	_face(p[5], p[1], p[3], p[7], shade, rest)
	_face(p[0], p[4], p[6], p[2], shade, rest)
	_face(p[6], p[7], p[3], p[2], shade, above if above != PLAIN else rest)
	_face(p[0], p[1], p[5], p[4], shade, rest)


## A square bar from one point to another.
func _beam(from: Vector3, to: Vector3, low: float, high: float, shade: float, kind := PLAIN) -> void:
	var along := (to - from).normalized()
	var out := Vector3((from.x + to.x), 0, (from.z + to.z)).normalized()
	var x := out.cross(along).normalized()
	var z := along.cross(x).normalized() * -1.0
	var ring: Array[Vector3] = []
	for end: Array in [[from, low * 0.5], [to, high * 0.5]]:
		for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			ring.append(end[0] + (x * c.x - z * c.y) * end[1])
	for i in 4:
		var n := (i + 1) % 4
		_face(ring[i], ring[n], ring[n + 4], ring[i + 4], shade, kind)
	_face(ring[4], ring[5], ring[6], ring[7], shade, kind)
	_face(ring[3], ring[2], ring[1], ring[0], shade, kind)
