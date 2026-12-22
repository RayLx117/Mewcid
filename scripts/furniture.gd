@tool
class_name Furniture
extends StaticBody3D
## Furnishings in the quiet look: clean edges, one muted colour, faint squares, no glow.
## See shaders/solid.gdshader.

@export_enum("rug", "bed", "lamp", "bench", "shelf", "stool", "easel", "blocks", "notebook", "sign", "low wall", "hedge", "posts", "stones", "wall", "window", "pillar", "lights") var kind := "bench":
	set(value):
		kind = value
		_rebuild()
@export var color := Color("8a7a68"):
	set(value):
		color = value
		_rebuild()
## What it says, on a sign.
@export var text := "":
	set(value):
		text = value
		_rebuild()
## How visible the faint squares are.
@export_range(0.0, 1.0) var squares := 0.6:
	set(value):
		squares = value
		_rebuild()

## How many parts are there yet, while the cat is putting it together. -1 is all of them.
var shown_parts := -1:
	set(value):
		shown_parts = value
		_rebuild()

# Boxes as [centre, size, shade], in metres. y = 0 is the ground. A shade of 2 is lit up.
const PARTS := {
	"rug": [
		[Vector3(0, 0.012, 0), Vector3(3.4, 0.024, 2.6), 0.55],
		[Vector3(0, 0.02, 0), Vector3(3.0, 0.028, 2.2), 0.85],
	],
	"bed": [
		[Vector3(0, 0.14, 0), Vector3(1.9, 0.28, 1.5), 0.45],
		[Vector3(0, 0.32, 0.05), Vector3(1.6, 0.14, 1.2), 1.0],
		[Vector3(0, 0.46, -0.66), Vector3(1.9, 0.4, 0.18), 0.6],
		[Vector3(-0.86, 0.38, 0), Vector3(0.18, 0.26, 1.5), 0.6],
		[Vector3(0.86, 0.38, 0), Vector3(0.18, 0.26, 1.5), 0.6],
	],
	"lamp": [
		[Vector3(0, 0.03, 0), Vector3(0.44, 0.06, 0.44), 0.4],
		[Vector3(0, 0.8, 0), Vector3(0.06, 1.5, 0.06), 0.4],
		[Vector3(0, 1.72, 0), Vector3(0.42, 0.42, 0.42), 2.0],
	],
	"bench": [
		[Vector3(0, 0.78, 0), Vector3(2.4, 0.12, 0.9), 0.9],
		[Vector3(-1.05, 0.36, 0), Vector3(0.14, 0.72, 0.8), 0.55],
		[Vector3(1.05, 0.36, 0), Vector3(0.14, 0.72, 0.8), 0.55],
		[Vector3(0, 0.24, 0), Vector3(2.0, 0.08, 0.6), 0.65],
	],
	"shelf": [
		[Vector3(-0.8, 1.1, 0), Vector3(0.1, 2.2, 0.42), 0.55],
		[Vector3(0.8, 1.1, 0), Vector3(0.1, 2.2, 0.42), 0.55],
		[Vector3(0, 0.16, 0), Vector3(1.5, 0.08, 0.4), 0.85],
		[Vector3(0, 0.84, 0), Vector3(1.5, 0.08, 0.4), 0.85],
		[Vector3(0, 1.52, 0), Vector3(1.5, 0.08, 0.4), 0.85],
		[Vector3(0, 2.16, 0), Vector3(1.5, 0.08, 0.4), 0.85],
	],
	"stool": [
		[Vector3(0, 0.44, 0), Vector3(0.56, 0.12, 0.56), 1.0],
		[Vector3(0, 0.19, 0), Vector3(0.3, 0.38, 0.3), 0.5],
	],
	"easel": [
		[Vector3(-0.42, 0.75, 0.05), Vector3(0.08, 1.5, 0.08), 0.5],
		[Vector3(0.42, 0.75, 0.05), Vector3(0.08, 1.5, 0.08), 0.5],
		[Vector3(0, 0.62, -0.02), Vector3(1.2, 0.07, 0.2), 0.6],
		[Vector3(0, 1.22, -0.03), Vector3(1.3, 1.1, 0.06), 1.15],
	],
	"sign": [
		[Vector3(-0.5, 0.55, 0), Vector3(0.09, 1.1, 0.09), 0.5],
		[Vector3(0.5, 0.55, 0), Vector3(0.09, 1.1, 0.09), 0.5],
		[Vector3(0, 1.12, -0.02), Vector3(1.5, 0.62, 0.1), 0.42],
	],
	"low wall": [
		[Vector3(0, 0.25, 0), Vector3(2.2, 0.5, 0.26), 0.7],
		[Vector3(0, 0.54, 0), Vector3(2.34, 0.08, 0.36), 0.95],
	],
	"hedge": [
		[Vector3(-0.62, 0.36, 0), Vector3(0.9, 0.72, 0.5), 0.8],
		[Vector3(0.3, 0.3, 0.02), Vector3(0.94, 0.6, 0.54), 0.95],
		[Vector3(0.92, 0.4, 0), Vector3(0.5, 0.8, 0.46), 0.7],
	],
	"posts": [
		[Vector3(0, 0.4, 0), Vector3(0.24, 0.8, 0.24), 0.6],
		[Vector3(0, 0.88, 0), Vector3(0.2, 0.16, 0.2), 2.0],
	],
	"stones": [
		[Vector3(0, 0.22, 0), Vector3(0.66, 0.44, 0.52), 0.7],
		[Vector3(0.05, 0.54, 0.02), Vector3(0.44, 0.22, 0.38), 0.9],
		[Vector3(0.0, 0.72, 0.0), Vector3(0.24, 0.14, 0.24), 1.05],
	],
	"wall": [
		[Vector3(0, 1.2, 0), Vector3(3.0, 2.4, 0.2), 0.5],
		[Vector3(0, 0.12, 0), Vector3(3.08, 0.24, 0.28), 0.4],
		[Vector3(0, 2.44, 0), Vector3(3.12, 0.1, 0.32), 0.8],
	],
	"window": [
		[Vector3(0, 0.42, 0), Vector3(3.0, 0.84, 0.2), 0.5],
		[Vector3(-1.12, 1.42, 0), Vector3(0.76, 1.16, 0.2), 0.5],
		[Vector3(1.12, 1.42, 0), Vector3(0.76, 1.16, 0.2), 0.5],
		[Vector3(0, 2.2, 0), Vector3(3.0, 0.4, 0.2), 0.5],
		[Vector3(0, 0.88, 0), Vector3(1.6, 0.08, 0.36), 0.9],
		[Vector3(0, 1.42, 0), Vector3(0.06, 1.16, 0.08), 0.8],
		[Vector3(0, 2.44, 0), Vector3(3.12, 0.1, 0.32), 0.8],
	],
	"pillar": [
		[Vector3(0, 0.14, 0), Vector3(0.6, 0.28, 0.6), 0.45],
		[Vector3(0, 1.35, 0), Vector3(0.34, 2.2, 0.34), 0.7],
		[Vector3(0, 2.5, 0), Vector3(0.56, 0.12, 0.56), 0.9],
		[Vector3(0, 2.72, 0), Vector3(0.26, 0.26, 0.26), 2.0],
	],
	"lights": [
		[Vector3(-1.5, 1.15, 0), Vector3(0.1, 2.3, 0.1), 0.5],
		[Vector3(1.5, 1.15, 0), Vector3(0.1, 2.3, 0.1), 0.5],
		[Vector3(0, 2.2, 0), Vector3(2.9, 0.03, 0.03), 0.6],
		[Vector3(-1.05, 2.02, 0), Vector3(0.14, 0.2, 0.14), 2.0],
		[Vector3(-0.35, 1.94, 0), Vector3(0.14, 0.2, 0.14), 2.0],
		[Vector3(0.35, 1.94, 0), Vector3(0.14, 0.2, 0.14), 2.0],
		[Vector3(1.05, 2.02, 0), Vector3(0.14, 0.2, 0.14), 2.0],
	],
	"notebook": [
		[Vector3(0, 0.03, 0), Vector3(0.5, 0.06, 0.4), 0.4],
		[Vector3(0, 0.5, 0.02), Vector3(0.1, 0.92, 0.1), 0.5],
		[Vector3(0, 0.98, 0), Vector3(0.62, 0.05, 0.46), 0.6],
		[Vector3(-0.14, 1.03, 0), Vector3(0.26, 0.05, 0.38), 1.5],
		[Vector3(0.14, 1.03, 0), Vector3(0.26, 0.05, 0.38), 1.5],
	],
	"blocks": [
		[Vector3(0, 0.12, 0), Vector3(0.24, 0.24, 0.24), 1.0],
		[Vector3(0.3, 0.12, 0.06), Vector3(0.24, 0.24, 0.24), 0.7],
		[Vector3(-0.27, 0.12, 0.1), Vector3(0.24, 0.24, 0.24), 0.85],
		[Vector3(0.12, 0.36, 0.03), Vector3(0.24, 0.24, 0.24), 0.9],
		[Vector3(0.05, 0.12, 0.34), Vector3(0.24, 0.24, 0.24), 0.6],
	],
}


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("solids")
	_rebuild()


## The same in fewer pieces, for a distance: [box, color] each.
static func plain_boxes(which: String, tint: Color) -> Array:
	var out := []
	for part: Array in PARTS[which]:
		var lit: bool = part[2] > 1.5
		out.append([AABB(part[0] - part[1] * 0.5, part[1]), Color("ffd9a0") if lit else tint * lerpf(0.5, 1.12, minf(part[2], 1.0))])
	return out


static func box_of(which: String) -> AABB:
	var all := AABB()
	for part: Array in PARTS[which]:
		var box := AABB(part[0] - part[1] * 0.5, part[1])
		all = box if not all.has_volume() else all.merge(box)
	return all


func ground_area() -> Rect2:
	var box := global_transform * box_of(kind)
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func _rebuild() -> void:
	if not is_node_ready():
		return
	for child in get_children(true):
		child.free()
	var number := 0.0
	for part: Array in PARTS[kind]:
		if shown_parts >= 0 and number >= shown_parts:
			break
		number += 1.0
		var size: Vector3 = part[1]
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.mesh.size = size
		mi.position = part[0]
		mi.material_override = preload("res://scenes/solid.tres")
		mi.layers = 1 | 16 # seen directly and in the floor, see scripts/block_filter.gd
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lit: bool = part[2] > 1.5
		var c := Color("ffd9a0") if lit else color
		mi.set_instance_shader_parameter("half_size", size * 0.5)
		mi.set_instance_shader_parameter("shade", minf(part[2], 1.2))
		mi.set_instance_shader_parameter("tint", Vector3(c.r, c.g, c.b))
		mi.set_instance_shader_parameter("squares", squares)
		mi.set_instance_shader_parameter("seed", number + float(get_index()) * 7.0)
		mi.set_instance_shader_parameter("lamp", 1.0 if lit else 0.0)
		add_child(mi, false, Node.INTERNAL_MODE_BACK)
		if kind == "sign" and number == 3.0:
			_letter(size)
		if size.y > 0.05: # you can walk over rugs
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = size
			shape.position = part[0]
			add_child(shape, false, Node.INTERNAL_MODE_BACK)


func _letter(board: Vector3) -> void:
	var lines := Words.split(text, 9)
	for i in lines.size():
		var mi := MeshInstance3D.new()
		mi.mesh = Words.build(lines[i])
		var scale_by := minf(1.0, (board.x - 0.16) / maxf(lines[i].length() * 6.0 * Words.PIXEL, 0.1))
		mi.scale = Vector3.ONE * scale_by
		mi.position = Vector3(0, PARTS.sign[2][0].y + (lines.size() * 0.5 - i - 1.0) * 0.25 + 0.035, -0.08)
		mi.rotation.y = PI
		mi.material_override = ShaderMaterial.new()
		mi.material_override.shader = preload("res://shaders/lettering.gdshader")
		mi.material_override.set_shader_parameter("ink", color.lightened(0.6))
		add_child(mi, false, Node.INTERNAL_MODE_BACK)
