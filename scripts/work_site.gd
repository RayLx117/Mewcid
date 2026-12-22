class_name WorkSite
extends Node3D
## Shows that something is being made here: a glowing outline on the ground, a faint ghost
## of the plan, and a pile of cubes waiting to be used.

## A small thing that floats through the air to where the cat wants it.
class Carried extends SoftThing:
	func _ready() -> void:
		_box(self, Vector3.ZERO, Vector3.ONE * 0.15, 24.0, ["ffffff", []])
		bounds = AABB(Vector3.ONE * -0.14, Vector3.ONE * 0.28)
		super()

	func set_color(c: Color) -> void:
		for mi in _meshes:
			mi.material_override.set_shader_parameter("base_color", Vector3(c.r, c.g, c.b))


class Pile extends SoftThing:
	const SPOTS: Array[Vector3] = [
		Vector3(0, 0, 0), Vector3(0.2, 0, 0.06), Vector3(-0.17, 0, 0.1), Vector3(0.05, 0, -0.2),
		Vector3(0.1, 0.17, 0.0), Vector3(-0.1, 0.17, 0.02), Vector3(0.02, 0.34, 0.0)]
	var colors: Array[Color] = []

	func _ready() -> void:
		for i in SPOTS.size():
			_seed = i * 3.0
			_box(self, SPOTS[i] + Vector3(0, 0.08, 0), Vector3.ONE * 0.16, 24.0, [colors[i % colors.size()].to_html(false), []])
		super()

	func set_left(share: float) -> void:
		for i in _meshes.size():
			_meshes[i].visible = share > float(i) / _meshes.size()


var pile := Pile.new()

var _ghost: MeshInstance3D
var _sides: Array[MeshInstance3D] = []


## area is where the thing will stand. pile_at is on the ground, just outside it.
func setup(area: Rect2, colors: Array[Color], pile_at: Vector2) -> void:
	position = Vector3(area.get_center().x, 0, area.get_center().y)
	var half := area.size * 0.5 + Vector2.ONE * 0.2
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = colors[0].lightened(0.35)
	glow.albedo_color.a = 0.75
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.render_priority = -1
	for i in 4:
		var side := MeshInstance3D.new()
		side.mesh = BoxMesh.new()
		var along_x := i % 2 == 0
		side.mesh.size = Vector3(half.x * 2 if along_x else 0.035, 0.012, 0.035 if along_x else half.y * 2)
		side.position = Vector3(0, 0.01, half.y * (1 if i == 0 else -1)) if along_x else Vector3(half.x * (1 if i == 1 else -1), 0.01, 0)
		side.material_override = glow
		side.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		side.visible = false
		add_child(side)
		_sides.append(side)
	pile.colors = colors
	pile.position = Vector3(pile_at.x, 0, pile_at.y) - position
	add_child(pile)
	pile.set_left(0.0)


func show_sides(count: int) -> void:
	for i in 4:
		_sides[i].visible = i < count


func show_ghost(piece: VoxelPiece, amount: float) -> void:
	if _ghost == null:
		_ghost = MeshInstance3D.new()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece.build_mesh(0, piece.design.order.size()))
		_ghost.mesh = mesh
		_ghost.material_override = preload("res://scenes/ghost.tres")
		_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.add_child(_ghost)
	_ghost.set_instance_shader_parameter("amount", amount)


func set_progress(piece: VoxelPiece) -> void:
	pile.set_left(1.0 - float(piece.placed) / piece.design.order.size())
	if _ghost and piece.placed > 0:
		_ghost.set_instance_shader_parameter("built_to", piece.cube_position(piece.placed - 1).y - 0.1)


func finish() -> void:
	if _ghost:
		_ghost.queue_free()
	queue_free()
