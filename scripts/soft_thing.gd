class_name SoftThing
extends Node3D
## Anything drawn as soft colour blocks: the cat and everything it makes.
## Build the model from _box() parts, then BlockFilter (scripts/block_filter.gd) draws it.

const PAINT_SHADER := preload("res://shaders/soft_paint.gdshader")
const BODY_LAYERS := 2 | 4 # painted for the filter, and plain for when it is off
const REFLECTION_LAYER := 16

## Only the cat wears every colour. Everything else belongs to one small family,
## so things look different from each other and the cat stands out.
const FAMILIES := {
	"ember": ["c4523f", "e08a58", "ecc07c", "8e3c4c"],
	"moss": ["5f9160", "98ba6c", "d6d694", "3f6e66"],
	"tide": ["3f70b4", "62b2ca", "b0e0da", "35508e"],
	"dusk": ["7a5aac", "b27ec4", "e4aecb", "4d468c"],
	"bone": ["cfc4a8", "ab9c86", "efe8d6", "857c74"],
}

## 1 is full glowing colour, 0 is faded and gray with just a hint of colour.
@export_range(0.0, 1.0) var vivid := 1.0:
	set(value):
		vivid = value
		_set_on_meshes("vivid", value)

## Set by BlockFilter.
var thing_id := 0:
	set(value):
		if thing_id == value:
			return
		thing_id = value
		_set_on_meshes("thing_id", value)

## Drawn directly, without the filter. Set by BlockFilter when too many things are in view.
var plain := false:
	set(value):
		if plain == value or reflection_only:
			return
		plain = value
		for mi in _meshes:
			if mi.layers & 2 or mi.layers == 1:
				mi.layers = 1 if plain else BODY_LAYERS

## Close to your eyes, blocks have to be smaller than out there, or a hand would be three of them.
var grain := 1.0
## And how small they are if it's a thing with fine cubes, see fine_skin.gd. If there isn't room for all of them, these give way first.
var fineness := 1.0

## The space the whole model needs, in its own coordinates, including movement.
var bounds := AABB()
## Seen in the floor but not directly. Used for the player's own body.
var reflection_only := false

var _seed := 0.0
var _meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	if not bounds.has_volume():
		for mi in _meshes:
			var box := _to_self(mi) * mi.get_aabb()
			bounds = box if not bounds.has_volume() else bounds.merge(box)
	vivid = vivid
	_set_on_meshes("thing_id", 0)
	add_to_group("soft_things")


## The block grid is pinned to this point, so blocks don't crawl over the model.
func anchor() -> Vector3:
	return global_transform * bounds.get_center()


## Brings any colour into this world's range, so that things from outside fit in while
## keeping the colours they are known for.
static func harmonize(c: Color) -> Color:
	var s := c.ok_hsl_s
	var l := clampf(c.ok_hsl_l, 0.3, 0.88)
	if s < 0.07:
		# Nothing here is plain gray, but stone should still look like stone: dark ones are slate, light ones cream.
		var t := (l - 0.3) / 0.58
		return Color.from_ok_hsl(0.7, lerpf(0.3, 0.14, t / 0.5), l) if t < 0.5 else Color.from_ok_hsl(0.19, lerpf(0.14, 0.34, (t - 0.5) / 0.5), l)
	return Color.from_ok_hsl(c.ok_hsl_h, clampf(maxf(s, remap(s, 0.07, 0.4, 0.22, 0.46)), 0.22, 0.82), l)


## Six colours from two families, for when the cat makes up its own.
static func family_colors(main: String, accent: String) -> Array[Color]:
	var out: Array[Color] = []
	for hex: String in FAMILIES[main] + FAMILIES[accent].slice(0, 2):
		out.append(Color(hex))
	return out


## A random paint job: one main colour, with a few large patches from the same family
## and now and then a small one from somewhere else.
static func auto_paint(rng: RandomNumberGenerator, family: String, main: int, patches := 5) -> Array:
	var colors: Array = FAMILIES[family]
	var list := []
	for i in patches:
		var color: String = colors[posmod(main + rng.randi_range(-1, 1), colors.size())]
		var big := lerpf(0.7, 0.3, float(i) / patches)
		if i == patches - 1 and rng.randf() < 0.35:
			var other: Array = FAMILIES.values()[rng.randi() % FAMILIES.size()]
			color = other[rng.randi() % other.size()]
			big = 0.25
		var center := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		var half := Vector3(big, big, big) * rng.randf_range(0.7, 1.3)
		half[rng.randi_range(0, 2)] *= 1.8
		list.append([center, half, color])
	return [colors[posmod(main, colors.size())], list]


func _set_on_meshes(key: StringName, value: Variant) -> void:
	for mi in _meshes:
		mi.set_instance_shader_parameter(key, value)


func _to_self(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != self:
		t = n.transform * t
		n = n.get_parent()
	return t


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


func _add_painted(parent: Node3D, pos: Vector3, mesh: Mesh, paint: Array, paint_box: AABB) -> void:
	var mi := _add_mesh(parent, pos, mesh, BODY_LAYERS)
	var to_box := Transform3D.IDENTITY
	if paint_box.has_volume():
		to_box = _to_self(mi)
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


func _add_mesh(parent: Node3D, pos: Vector3, mesh: Mesh, render_layers: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.layers = REFLECTION_LAYER if reflection_only else render_layers
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = PAINT_SHADER
	mi.material_override = mat
	parent.add_child(mi)
	_meshes.append(mi)
	return mi


func _rgb(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r, c.g, c.b)
