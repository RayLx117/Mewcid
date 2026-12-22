@tool
class_name Solid
extends StaticBody3D
## A plain box of the environment (wall, podium, step), standing on its own origin.

@export var size := Vector3.ONE:
	set(value):
		size = value
		_update()
## 0 is dark, 1 is light.
@export_range(0.0, 1.0) var shade := 0.4:
	set(value):
		shade = value
		_update()

var _mesh := MeshInstance3D.new()
var _shape := CollisionShape3D.new()


func _ready() -> void:
	add_to_group("solids")
	_mesh.mesh = BoxMesh.new()
	_mesh.material_override = preload("res://scenes/solid.tres")
	_mesh.layers = 1 | 16 # seen directly and in the floor, see scripts/block_filter.gd
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shape.shape = BoxShape3D.new()
	add_child(_mesh)
	add_child(_shape)
	_update()


## The ground it takes up, or nothing if you can walk underneath.
func ground_area() -> Rect2:
	if global_position.y > 2.5:
		return Rect2()
	var box := global_transform * AABB(Vector3(-size.x * 0.5, 0, -size.z * 0.5), size)
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func _update() -> void:
	if not is_node_ready() and _mesh.mesh == null:
		return
	_mesh.mesh.size = size
	_mesh.position.y = size.y * 0.5
	_mesh.set_instance_shader_parameter("half_size", size * 0.5)
	_mesh.set_instance_shader_parameter("shade", shade)
	_shape.shape.size = size
	_shape.position.y = size.y * 0.5
