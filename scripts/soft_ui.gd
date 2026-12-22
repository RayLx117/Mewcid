class_name SoftUi
extends RefCounted
## Pieces of picture in front of the world, in the same blocks and letters as everything in it.

const SHADER := preload("res://shaders/soft_ui.gdshader")
const DIM := ["2b3558", "33305c", "26405a"]
const INK := Color("e9f1ff")


class Block extends ColorRect:
	var vivid := 0.0:
		set(v):
			vivid = v
			material.set_shader_parameter("vivid", v)
	var there := 0.8:
		set(v):
			there = v
			material.set_shader_parameter("there", v)
	var _goal := 0.0

	func _init(wide: Vector2, colors: Array = DIM, dot := 8.0) -> void:
		custom_minimum_size = wide
		size = wide
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		material = ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("size", wide)
		material.set_shader_parameter("block", dot)
		material.set_shader_parameter("seed", randf() * 9.0)
		paint(colors)

	func paint(colors: Array) -> void:
		for i in 3:
			material.set_shader_parameter(["one", "two", "three"][i], Color(str(colors[i % colors.size()])))

	func light_up(to: float) -> void:
		_goal = to

	func _process(delta: float) -> void:
		if absf(_goal - vivid) > 0.004:
			vivid = lerpf(vivid, _goal, 1.0 - exp(-12.0 * delta))


static func label(parent: Node, size := 20, strong := 0.95) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(INK, strong))
	l.add_theme_color_override("font_shadow_color", Color(0.03, 0.04, 0.09, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		parent.add_child(l)
	return l
