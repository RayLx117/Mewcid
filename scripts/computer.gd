@tool
class_name Computer
extends StaticBody3D
## The big computer in the middle of the world: a terminal on each side, a giant screen above each
## one, and a beam into the sky so it can be found from anywhere. It shows the time (computer_screen.gd)
## until someone uses it, and then the web (web.gd).

## One color per side, so you always know which side you're on: front (toward +z), right, back, left.
const SIDES: Array[Color] = [Color("ff8fc4"), Color("ffd36b"), Color("7fe3c4"), Color("8fb4ff")]
const BIG := Vector2(4.0, 2.4)     # metres
const SMALL := Vector2(1.12, 0.7)
const HEAD_LOW := 2.12
const HEAD_HIGH := 2.5
const REACH := 2.4                 # from the middle to the edge of a keyboard
const TOP := 9.2                   # where the beam starts
const PLAZA := 3.6                 # kept open around it, and lanes in four directions
const LANE := 0.5

## What a face shows, see shaders/computer.gdshader.
enum {PLAIN, KEYS, LIGHTS, NONE}

var screen := ComputerScreen.new()
var web: Web

## 1 when the cat just found something wonderful in there; it fades by itself.
var wonder := 0.0
var mood := Color(1, 1, 1, 0)

var _light: ShaderMaterial
var _glow := 0.0
var _view := SubViewport.new()
var _halo: ComputerLights
var _st: SurfaceTool
var _side := 0
var _screens: Array[ShaderMaterial] = []
var _on_web: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _shown: Array = [null, null, null, null]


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
	_build_lights()
	_build_beam()
	# Its legs and consoles make a plus, around a square middle.
	for size: Vector3 in [Vector3(1.6, 2.1, REACH * 2.0), Vector3(REACH * 2.0, 2.1, 1.6), Vector3(3.5, 2.1, 3.5)]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		shape.position.y = size.y * 0.5
		add_child(shape, false, Node.INTERNAL_MODE_BACK)
	var printer := CollisionShape3D.new()
	printer.shape = BoxShape3D.new()
	printer.shape.size = Vector3(1.3, 1.5, 1.55)
	printer.transform = Transform3D(Basis(Vector3.UP, Printer.CORNER), Basis(Vector3.UP, Printer.CORNER) * Vector3(0, 0.75, 3.15))
	add_child(printer, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	wonder = move_toward(wonder, 0.0, delta * 0.12)
	_glow = lerpf(_glow, wonder, 1.0 - exp(-3.0 * delta))
	_light.set_shader_parameter("wonder", _glow)
	_light.set_shader_parameter("mood", mood)
	_show_web(delta)
	_halo.rotation.y += delta * 0.12
	_halo.position.y = TOP + 0.5 + 0.08 * sin(Time.get_ticks_msec() * 0.0006)


## Whoever sits at a side has their page on the screens there. The other sides go on showing the time.
func _show_web(delta: float) -> void:
	for side in 4:
		var there: Web = web.at_side(side) if web else null
		var page: Texture2D = there.picture() if there and there.is_open() else null
		if page == null and _on_web[side] <= 0.0 and _shown[side] == null:
			continue
		_on_web[side] = move_toward(_on_web[side], 1.0 if page else 0.0, delta * 1.8)
		var paw := Vector3(-1, -1, 0)
		if page and there.in_use != "you":
			paw = Vector3(there.pointer.x / Web.VIEW.x, (there.pointer.y + Web.BAR) / Web.VIEW.y, float(there.is_pressing()))
		if page:
			_shown[side] = page
		elif _on_web[side] <= 0.0 or not is_instance_valid(_shown[side]):
			_shown[side] = null
			_on_web[side] = 0.0
		for m: ShaderMaterial in [_screens[side * 2], _screens[side * 2 + 1]]:
			m.set_shader_parameter("page", _shown[side])
			m.set_shader_parameter("web", _on_web[side])
			m.set_shader_parameter("paw", paw)


## Where your eyes are when you use a side yourself: close, straight at the small screen.
func close_up(side: int, fov: float) -> Transform3D:
	var at := global_transform * Transform3D(Basis(Vector3.UP, side * PI * 0.5)) * _small_screen()
	return Transform3D(at.basis, at.origin + at.basis.z * (SMALL.y * 0.54 / tan(deg_to_rad(fov) * 0.5)))


## The corners of the giant screen above a side.
func big_corners(side: int) -> PackedVector3Array:
	var at := global_transform * Transform3D(Basis(Vector3.UP, side * PI * 0.5)) * _big_screen()
	var out := PackedVector3Array()
	for x: float in [-0.5, 0.5]:
		for y: float in [-0.5, 0.5]:
			out.append(at * Vector3(BIG.x * x, BIG.y * y, 0))
	return out


## Which spot of the page a line of sight hits, from (0, 0) to (1, 1) on the small screen of a side.
func spot_on_screen(side: int, from: Vector3, along: Vector3) -> Vector2:
	var at := global_transform * Transform3D(Basis(Vector3.UP, side * PI * 0.5)) * _small_screen()
	var hit: Variant = Plane(at.basis.z, at.origin).intersects_ray(from, along)
	if hit == null:
		return Vector2(-1, -1)
	var p: Vector3 = at.affine_inverse() * (hit as Vector3)
	return Vector2(p.x / SMALL.x + 0.5, 0.5 - p.y / SMALL.y)


func ground_area() -> Rect2:
	return Rect2(position.x - REACH, position.z - REACH, REACH * 2.0, REACH * 2.0)


## Where to stand to use a side: right at the keyboard, facing it.
func seat(side: int, away := 3.2) -> Transform3D:
	var turn := Basis(Vector3.UP, side * PI * 0.5)
	return Transform3D(turn, position + turn.z * away)


## Where to look when sitting there.
func face_of(side: int) -> Vector3:
	return position + Basis(Vector3.UP, side * PI * 0.5) * Vector3(0, 1.6, 1.5)


## Ground that stays open, though anyone can walk on it.
func open_ground() -> Array[Rect2]:
	var far := 200.0
	return [
		Rect2(position.x - PLAZA, position.z - PLAZA, PLAZA * 2.0, PLAZA * 2.0),
		Rect2(-far, position.z - LANE, far * 2.0, LANE * 2.0),
		Rect2(position.x - LANE, -far, LANE * 2.0, far * 2.0),
	]


# --- The body -----------------------------------------------------------------------------
# A few big, plain blocks. The bars of light are soft blocks like the cat, see computer_lights.gd.

func _build_body() -> void:
	_begin()
	_prism(4, 1.75, 1.75, 0.0, 0.3, 0.42)
	_prism(4, 0.95, 0.95, 0.3, 3.3, 0.16, LIGHTS)
	# The head: one big block, wider at the top so the screens lean over you.
	_prism(4, 0.95, 1.9, 3.3, 3.75, 0.3)
	_prism(4, HEAD_LOW, HEAD_HIGH, 3.75, 6.75, 0.34)
	_prism(4, HEAD_HIGH + 0.14, HEAD_HIGH + 0.14, 6.75, 7.0, 0.5)
	# Three steps up to the light.
	_prism(4, 1.3, 1.3, 7.0, 7.5, 0.4)
	_prism(4, 0.75, 0.75, 7.5, 8.1, 0.46)
	_prism(4, 0.36, 0.36, 8.1, 8.7, 0.52)
	for side in 4:
		_side = side
		var turn := Transform3D(Basis(Vector3.UP, side * PI * 0.5))
		_block(turn * _at(Vector3(0, 0.45, 1.6)), Vector3(1.3, 0.9, 1.0), 0.3)
		_block(turn * _at(Vector3(0, 0.93, 1.92), 0.16), Vector3(1.6, 0.14, 0.9), 0.55, PLAIN, KEYS)
		_block(turn * _at(Vector3(0, 1.6, 1.2), -0.14), Vector3(1.5, 1.08, 0.7), 0.44)
		# A leg on each corner, thick and straight.
		var corner := turn * Transform3D(Basis(Vector3.UP, PI * 0.25))
		_beam(corner * Vector3(0, 0, 2.75), corner * Vector3(0, 3.6, 1.75), 0.55, 0.4, 0.4)
	_side = 0 # the printer, in the corner between the front and the right side, see printer.gd
	var there := Transform3D(Basis(Vector3.UP, Printer.CORNER))
	_block(there * _at(Vector3(0, 0.42, 2.84)), Vector3(1.24, 0.84, 0.8), 0.34, LIGHTS)
	_block(there * _at(Vector3(0, 1.2, 2.72), 0.06), Vector3(1.3, 0.42, 0.9), 0.52)
	_block(there * _at(Vector3(0, 0.99, 2.82)), Vector3(0.86, 0.1, 0.68), 0.12)
	_block(there * _at(Vector3(0, 0.87, 3.44), 0.05), Vector3(0.94, 0.05, 1.0), 0.46)
	for s: float in [-0.49, 0.49]:
		_block(there * _at(Vector3(s, 0.93, 3.44), 0.05), Vector3(0.05, 0.12, 1.0), 0.56)
	_finish("Body")


## The bars of light: [from, to, how thick].
static func bars() -> Array:
	var out := []
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		var corner := Basis(Vector3.UP, (side + 0.5) * PI * 0.5)
		out.append([corner * Vector3(0, 0.75, 2.8), corner * Vector3(0, 3.0, 2.17), 0.2])
		out.append([turn * Vector3(-1.6, 3.72, 2.02), turn * Vector3(1.6, 3.72, 2.02), 0.2])
	out.append([Vector3(0, 8.7, 0), Vector3(0, TOP, 0), 0.36])
	return out


static func _big_screen() -> Transform3D:
	var lean := atan2(HEAD_HIGH - HEAD_LOW, 3.0)
	return _at(Vector3(0, 5.3, lerpf(HEAD_LOW, HEAD_HIGH, 1.55 / 3.0) + 0.02), lean)


static func _small_screen() -> Transform3D:
	return _at(Vector3(0, 1.6, 1.2), -0.14) * _at(Vector3(0, 0.0, 0.36))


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
			mi.material_override.set_shader_parameter("tint", SIDES[side])
			_screens.append(mi.material_override)
			mi.layers = 1 | 16
			add_child(mi, false, Node.INTERNAL_MODE_BACK)


func _build_lights() -> void:
	var lights := ComputerLights.new()
	for bar: Array in bars():
		lights.bar(bar[0], bar[1], bar[2])
	add_child(lights, false, Node.INTERNAL_MODE_BACK)
	_halo = ComputerLights.new()
	for i in 6:
		var a := Vector3(0, 0, 1.3).rotated(Vector3.UP, i * TAU / 6.0 + 0.12)
		var b := Vector3(0, 0, 1.3).rotated(Vector3.UP, (i + 1) * TAU / 6.0 - 0.12)
		_halo.bar(a, b, 0.17)
	add_child(_halo, false, Node.INTERNAL_MODE_BACK)


func _build_beam() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.mesh.size = Vector2(1.0, 150.0)
	mi.position.y = TOP - 0.2 + 75.0
	mi.material_override = ShaderMaterial.new()
	mi.material_override.shader = preload("res://shaders/beam.gdshader")
	_light = mi.material_override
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
		_st.set_color(Color(shade, kind / 4.0, _side / 4.0))
		_st.set_uv(uv[i])
		_st.set_uv2(half[i])
		_st.add_vertex(points[i])


## A block with this many sides, narrower or wider at the top. Sizes are from the middle to a side.
func _prism(sides: int, low: float, high: float, from: float, to: float, shade: float, kind := PLAIN) -> void:
	for i in sides:
		var a := Vector3(0, 0, 1).rotated(Vector3.UP, (i - 0.5) * TAU / sides) / cos(PI / sides)
		var b := Vector3(0, 0, 1).rotated(Vector3.UP, (i + 0.5) * TAU / sides) / cos(PI / sides)
		var up := Vector3(0, to, 0)
		var down := Vector3(0, from, 0)
		_side = i * 4 / sides
		_face(a * low + down, b * low + down, b * high + up, a * high + up, shade, kind)
		_face(a * high + up, b * high + up, up, up, shade, NONE)
		_face(b * low + down, a * low + down, down, down, shade * 0.6, NONE)


## A box. "front" is what the side facing out shows, "above" the top.
func _block(at: Transform3D, size: Vector3, shade: float, front := PLAIN, above := PLAIN) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for i in 8:
		p.append(at * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	_face(p[4], p[5], p[7], p[6], shade, front)
	_face(p[1], p[0], p[2], p[3], shade)
	_face(p[5], p[1], p[3], p[7], shade)
	_face(p[0], p[4], p[6], p[2], shade)
	_face(p[6], p[7], p[3], p[2], shade, above)
	_face(p[0], p[1], p[5], p[4], shade)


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
