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


## Big words with a line around them. As big as they can be where they have to fit.
class Written extends Control:
	const INSIDE := Color("33363f")
	const AROUND := Color("f7f9ff")
	var lines := PackedStringArray()
	var big := 1                    # how many pixels a dot is

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## fits: gets half the width and half the height, and says if that much room is there.
	func write(text: String, biggest: int, fits: Callable) -> void:
		lines = PackedStringArray()
		big = 1
		for at_size in range(biggest, 0, -1):
			for many in range(1, 5):
				var way := broken(text, many)
				if way.size() == many and fits.call(room(way, at_size) * 0.5):
					lines = way
					big = at_size
					queue_redraw()
					return
		if text != "":
			lines = broken(text, 3)
		queue_redraw()

	## The words on so many lines, as even as it gets.
	static func broken(text: String, many: int) -> PackedStringArray:
		var words := text.split(" ", false)
		if many <= 1 or words.size() < many:
			return PackedStringArray([" ".join(words)]) if not words.is_empty() else PackedStringArray()
		var best := PackedStringArray()
		var least := 1 << 20
		for first in range(1, words.size() - many + 2):
			var way := PackedStringArray([" ".join(words.slice(0, first))])
			way.append_array(broken(" ".join(words.slice(first)), many - 1))
			var longest := 0
			for l in way:
				longest = maxi(longest, l.length())
			if longest < least:
				least = longest
				best = way
		return best

	static func room(way: PackedStringArray, at_size: int) -> Vector2:
		var wide := 0.0
		for l in way:
			wide = maxf(wide, PixelFont.font().get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelFont.TALL * at_size).x)
		return Vector2(wide + 4.0, (way.size() * PixelFont.TALL - 1) * at_size + 4.0)

	func _draw() -> void:
		var font := PixelFont.font()
		var tall := PixelFont.TALL * big
		var line := maxi(1, big / 2)
		var top := -room(lines, big).y * 0.5 + 2.0
		for i in lines.size():
			var wide := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
			var at := Vector2(-wide * 0.5, top + i * tall + PixelFont.UP * big).round()
			for x: int in [-1, 0, 1]:
				for y: int in [-1, 0, 1]:
					if x != 0 or y != 0:
						draw_string(font, at + Vector2(x, y) * line, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tall, AROUND)
			draw_string(font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tall, INSIDE)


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
