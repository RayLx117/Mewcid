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


## colors: four main ones and two accents.
func _init(from: Design, colors: Array[Color], paint_seed: int) -> void:
	design = from
	_seed = float(paint_seed % 97)
	_choose_colors(colors, paint_seed)


func _ready() -> void:
	var half := Vector3(design.size) * Design.CUBE * 0.5
	bounds = AABB(Vector3(-half.x, 0, -half.z), half * 2.0)
	for mesh: ArrayMesh in [_mesh, _recent_mesh]:
		var mi := _add_mesh(self, Vector3.ZERO, mesh, BODY_LAYERS)
		mi.material_override.set_shader_parameter("cube_colors", true)
		mi.material_override.set_shader_parameter("seed", _seed)
	add_child(_body)
	super()
	_bake()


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


## Middle of a cube, in this node's space.
func cube_position(index: int) -> Vector3:
	var c := design.order[clampi(index, 0, design.order.size() - 1)]
	return _corner(c) + Vector3.ONE * Design.CUBE * 0.5


func cube_color(index: int) -> Color:
	return _colors[design.order[clampi(index, 0, design.order.size() - 1)]]


## The outside faces of some of the cubes, as one mesh.
func build_mesh(from: int, count: int) -> Array:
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
		var at := _corner(c)
		for dir in Design.DIRECTIONS:
			var n := c + dir
			# Inside cubes are never placed, but once finished nobody can see that.
			if there.has(n) or (whole and design.cells.has(n)):
				continue
			var d := Vector3(dir)
			var u := Vector3(d.y, d.z, d.x)
			var v := d.cross(u)
			var mid := at + (Vector3.ONE + d) * 0.5 * Design.CUBE
			var first := verts.size()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				verts.append(mid + (u * corner.x + v * corner.y) * 0.5 * Design.CUBE)
				normals.append(d)
				colors.append(_colors[c])
			for k: int in [0, 2, 1, 0, 3, 2]:
				indices.append(first + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


func _corner(c: Vector3i) -> Vector3:
	var p := Vector3(c - design.low)
	return (p - Vector3(design.size.x, 0, design.size.z) * 0.5) * Design.CUBE


func _bake() -> void:
	if skip_meshes:
		return
	_baked = placed
	_recent_mesh.clear_surfaces()
	_mesh.clear_surfaces()
	if placed > 0:
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, build_mesh(0, placed))
	# Solid boxes for the player to bump into: one per band of rows.
	for child in _body.get_children():
		child.free()
	var bands := {}
	for i in placed:
		var c := design.order[i]
		var band := (c.y - design.low.y) / 4
		var box := AABB(_corner(c), Vector3.ONE * Design.CUBE)
		bands[band] = box if not bands.has(band) else bands[band].merge(box)
	for box: AABB in bands.values():
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box.size
		shape.position = box.get_center()
		_body.add_child(shape)


func _choose_colors(colors: Array[Color], paint_seed: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = paint_seed
	noise.frequency = 0.11
	for c in design.order:
		var number: int = design.cells[c]
		var chunk := Vector3(c - design.low).snappedf(3.0) # patches are rectangles, not camouflage
		var n := noise.get_noise_3d(chunk.x, chunk.y, chunk.z)
		var pick := number
		if number < 4 and absf(n) > 0.34: # patches of a neighbouring colour
			pick = posmod(number + (1 if n > 0.0 else -1), 4)
		var color := colors[pick]
		_colors[c] = color.lightened(n * 0.12) if n > 0.0 else color.darkened(-n * 0.16)
