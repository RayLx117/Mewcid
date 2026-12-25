class_name VoxelPiece
extends SoftThing
## Something made of cubes, whole or part-way built.

const RECENT := 60 # cubes added since the big mesh was last remade

## Set while simulating without pictures, for automatic checks.
static var skip_meshes := false

var design: Design
var placed := 0

var _colors := {}
var _mesh := ArrayMesh.new()
var _recent_mesh := ArrayMesh.new()
var _baked := 0
var _body := StaticBody3D.new()
var _moving := Node3D.new()   # what you see of it; it can move while the solid part stays put
var _moved := false
var _tint := Color(0, 0, 0, 0)

var _ready_made := {}
var _six: Array[Color] = []
var _fine: MeshInstance3D      # what one sees from nearby, see fine_skin.gd
var _fine_for := 0             # 1: while it is being built, 2: for good
var _big: Array[MeshInstance3D] = []

static var _open_shader: Shader


## colors: four main ones and two accents. ready_made: from prepare(), which can run on another thread.
func _init(from: Design, colors: Array[Color], paint_seed: int, ready_made := {}) -> void:
	design = from
	_six = colors
	_seed = float(paint_seed % 97)
	_ready_made = ready_made
	_colors = ready_made.paint if ready_made.has("paint") else choose_colors(design, colors, paint_seed)


## All the slow parts of showing a finished piece.
static func prepare(from: Design, colors: Array[Color], paint_seed: int, count: int) -> Dictionary:
	var paint := choose_colors(from, colors, paint_seed)
	return {"paint": paint, "count": count, "faces": faces_of(from, paint, 0, count), "boxes": boxes_of(from, count)}


func _ready() -> void:
	var half := design.metres() * 0.5
	bounds = AABB(Vector3(-half.x, 0, -half.z), half * 2.0)
	add_child(_moving)
	for mesh: ArrayMesh in [_mesh, _recent_mesh]:
		var mi := _add_mesh(_moving, Vector3.ZERO, mesh, BODY_LAYERS)
		_big.append(mi)
		mi.material_override.set_shader_parameter("cube_colors", true)
		mi.material_override.set_shader_parameter("seed", _seed)
	add_child(_body)
	super()
	_bake()
	_dress()


func place(count: int) -> void:
	placed = clampi(count, 0, design.order.size())
	if not is_node_ready() or skip_meshes:
		return
	if placed < _baked or placed - _baked > RECENT or placed == design.order.size():
		_bake()
	else:
		_recent_mesh.clear_surfaces()
		if placed > _baked:
			_recent_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, build_mesh(_baked, placed))
	_dress()


## Its fine skin comes a moment later. Until then one sees the big cubes, and from far away always.
func _dress() -> void:
	if skip_meshes or placed == 0 or reflection_only or design.slice < 2:
		return
	var want := 2 if placed == design.order.size() else 1
	if _fine:
		_fine.set_instance_shader_parameter("placed", float(placed) if _fine_for == 1 else 1000000.0)
	if want == _fine_for:
		return
	_fine_for = want
	FineSkin.mesh_for(design, _six, want == 1, _puts_on.bind(want))


## The same skin, but another one is there now: somebody found the model it was made from.
func dress_again() -> void:
	_fine_for = 0
	_dress()


func _puts_on(mesh: ArrayMesh, what: int) -> void:
	if what != _fine_for or not is_instance_valid(_moving) or is_queued_for_deletion():
		return
	if _fine == null:
		_fine = _add_mesh(_moving, Vector3.ZERO, mesh, BODY_LAYERS)
		_fine.material_override.set_shader_parameter("cube_colors", true)
		_fine.material_override.set_shader_parameter("seed", _seed)
		_fine.set_instance_shader_parameter("vivid", vivid)
		_fine.set_instance_shader_parameter("thing_id", thing_id)
		_fine.set_instance_shader_parameter("tint", _tint)
		if plain:
			_fine.layers = 1
		_fine.visibility_range_end = FineSkin.NEAR
		for mi in _big:
			mi.visibility_range_begin = FineSkin.NEAR
	_fine.mesh = mesh
	fineness = clampf(design.cube / design.slice / 0.05, 0.16, 1.0)
	if _open_shader == null: # one looks into it while it isn't closed yet
		_open_shader = Shader.new()
		_open_shader.code = PAINT_SHADER.code.replace("render_mode unshaded", "render_mode cull_disabled, unshaded")
	_fine.material_override.shader = _open_shader if what == 1 else PAINT_SHADER
	_fine.set_instance_shader_parameter("placed", float(placed) if what == 1 else 1000000.0)


## Something it does of its own, see life.gd. glow: a color, and how much of it.
func move_like(at: Vector3, turned: Basis, glow: Color) -> void:
	if not _moved: # it needs more room now
		_moved = true
		var wide := maxf(maxf(bounds.size.x, bounds.size.z) * 1.45, 0.3)
		bounds = AABB(Vector3(-wide * 0.5, 0, -wide * 0.5), Vector3(wide, bounds.size.y * 1.15 + 0.5, wide))
	_moving.transform = Transform3D(turned, at)
	_tint = glow
	_set_on_meshes("tint", glow)


func still() -> void:
	if _moved:
		_moving.transform = Transform3D.IDENTITY
		_tint = Color(0, 0, 0, 0)
		_set_on_meshes("tint", Color(0, 0, 0, 0))


func is_moving() -> bool:
	return _moved and _moving.transform != Transform3D.IDENTITY


func moved_to() -> Transform3D:
	return _moving.transform


## Middle of a cube, in this node's space.
func cube_position(index: int) -> Vector3:
	var c := design.order[clampi(index, 0, design.order.size() - 1)]
	return _corner(design, c) + Vector3.ONE * design.cube * 0.5


func cube_color(index: int) -> Color:
	return _colors[design.order[clampi(index, 0, design.order.size() - 1)]]


## The outside faces of some of the cubes, as one mesh.
func build_mesh(from: int, count: int) -> Array:
	return faces_of(design, _colors, from, count)


static func faces_of(design: Design, paint: Dictionary, from: int, count: int) -> Array:
	var there := {}
	for i in count:
		there[design.order[i]] = true
	var whole := count >= design.order.size()
	var verts: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colors: PackedColorArray = []
	var indices: PackedInt32Array = []
	for i in range(from, count):
		var c := design.order[i]
		var at := _corner(design, c)
		for dir in Design.DIRECTIONS:
			var n := c + dir
			# Inside cubes are never placed, but once finished nobody can see that.
			if there.has(n) or (whole and design.cells.has(n)):
				continue
			var d := Vector3(dir)
			var u := Vector3(d.y, d.z, d.x)
			var v := d.cross(u)
			var mid := at + (Vector3.ONE + d) * 0.5 * design.cube
			var first := verts.size()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				verts.append(mid + (u * corner.x + v * corner.y) * 0.5 * design.cube)
				normals.append(d)
				colors.append(paint[c])
			for k: int in [0, 2, 1, 0, 3, 2]:
				indices.append(first + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


static func _corner(design: Design, c: Vector3i) -> Vector3:
	var p := Vector3(c - design.low)
	return (p - Vector3(design.size.x, 0, design.size.z) * 0.5) * design.cube


func _bake() -> void:
	if skip_meshes:
		return
	_baked = placed
	_recent_mesh.clear_surfaces()
	_mesh.clear_surfaces()
	if placed > 0:
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _ready_made.faces if _ready_made.get("count") == placed else build_mesh(0, placed))
	for child in _body.get_children():
		child.free()
	for box: AABB in _ready_made.boxes if _ready_made.get("count") == placed else boxes_of(design, placed):
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box.size
		shape.position = box.get_center()
		_body.add_child(shape)
	_ready_made = {}


## Solid boxes for the player to bump into: one per band of rows.
static func boxes_of(design: Design, count: int) -> Array:
	var bands := {}
	for i in count:
		var c := design.order[i]
		var band := (c.y - design.low.y) / 4
		var box := AABB(_corner(design, c), Vector3.ONE * design.cube)
		bands[band] = box if not bands.has(band) else bands[band].merge(box)
	return bands.values()


static func choose_colors(design: Design, colors: Array[Color], paint_seed: int) -> Dictionary:
	var paint := {}
	var noise := FastNoiseLite.new()
	noise.seed = paint_seed
	noise.frequency = 0.11
	for c in design.order:
		var number: int = design.cells[c]
		var chunk := Vector3(c - design.low).snappedf(3.0) # patches are rectangles, not camouflage
		var n := noise.get_noise_3d(chunk.x, chunk.y, chunk.z)
		var pick := number
		if number < 4 and absf(n) > 0.34 and not design.exact: # patches of a neighbouring colour
			pick = posmod(number + (1 if n > 0.0 else -1), 4)
		var color := colors[pick % colors.size()] # whoever chose too few still gets a whole thing
		paint[c] = color.lightened(n * 0.12) if n > 0.0 else color.darkened(-n * 0.16)
	return paint
