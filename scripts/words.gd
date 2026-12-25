class_name Words
extends Node3D
## What the cat says, in pixel letters above its head. New lines appear underneath and push
## the older ones up; each floats for a while and then crumbles away.

const SHADER := preload("res://shaders/words.gdshader")
const PIXEL := 0.026
const LINE := 10.0 * PIXEL
const WIDEST := 20         # letters in a line
const KEPT := 5            # lines at once
## How it sounds, shown as colour and movement: [number in the shader, size, letters a second, how fast it rises]
const TONES := {
	"plain": [0, 1.0, 16.0, 1.0],
	"idea": [1, 1.05, 13.0, 1.1],     # rainbow, rolling like a wave
	"surprise": [2, 1.35, 40.0, 1.5], # bursts out big and bright
	"sad": [3, 0.95, 7.0, 0.5],       # blue, slow, sagging
	"angry": [4, 1.1, 24.0, 0.9],     # red and shaking
	"scared": [5, 0.85, 26.0, 1.0],   # small, pale, trembling
	"happy": [6, 1.05, 16.0, 1.2],    # golden, bouncing
	"sleepy": [7, 0.9, 6.0, 0.6],     # dim, swaying
}
const HEARD := 16.0        # metres; further away you can't make it out

## 5 by 7 letters, one number per row from the top, leftmost pixel worth 16.
const FONT := {
	"A": [14, 17, 17, 31, 17, 17, 17], "B": [30, 17, 17, 30, 17, 17, 30], "C": [14, 17, 16, 16, 16, 17, 14],
	"D": [30, 17, 17, 17, 17, 17, 30], "E": [31, 16, 16, 30, 16, 16, 31], "F": [31, 16, 16, 30, 16, 16, 16],
	"G": [14, 17, 16, 23, 17, 17, 14], "H": [17, 17, 17, 31, 17, 17, 17], "I": [28, 8, 8, 8, 8, 8, 28],
	"J": [7, 2, 2, 2, 2, 18, 12], "K": [17, 18, 20, 24, 20, 18, 17], "L": [16, 16, 16, 16, 16, 16, 31],
	"M": [17, 27, 21, 21, 17, 17, 17], "N": [17, 25, 21, 19, 17, 17, 17], "O": [14, 17, 17, 17, 17, 17, 14],
	"P": [30, 17, 17, 30, 16, 16, 16], "Q": [14, 17, 17, 17, 21, 18, 13], "R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30], "T": [31, 4, 4, 4, 4, 4, 4], "U": [17, 17, 17, 17, 17, 17, 14],
	"V": [17, 17, 17, 17, 17, 10, 4], "W": [17, 17, 17, 21, 21, 27, 17], "X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4], "Z": [31, 1, 2, 4, 8, 16, 31],
	"0": [14, 17, 19, 21, 25, 17, 14], "1": [4, 12, 4, 4, 4, 4, 14], "2": [14, 17, 1, 2, 4, 8, 31],
	"3": [31, 2, 4, 2, 1, 17, 14], "4": [2, 6, 10, 18, 31, 2, 2], "5": [31, 16, 30, 1, 1, 17, 14],
	"6": [6, 8, 16, 30, 17, 17, 14], "7": [31, 1, 2, 4, 8, 8, 8], "8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 2, 12],
	".": [0, 0, 0, 0, 0, 24, 24], ",": [0, 0, 0, 0, 24, 8, 16], "!": [16, 16, 16, 16, 16, 0, 16],
	"?": [14, 17, 1, 2, 4, 0, 4], "'": [16, 16, 0, 0, 0, 0, 0], "-": [0, 0, 0, 28, 0, 0, 0], ":": [0, 24, 24, 0, 24, 24, 0],
}

## Where the newest line goes. Set every frame.
var place := Vector3.ZERO
var lines: Array = [] # oldest first: {node, mat, letters, shown, age, up, text, tone}

var _waiting: Array = [] # [text, tone]
var _scale := 1.0


func say(text: String, tone := "plain") -> void:
	if _waiting.size() < 5:
		for line in split(text):
			_waiting.append([line, tone])


## Breaks a sentence into lines between words.
static func split(text: String, widest := WIDEST) -> PackedStringArray:
	if text.contains("/"):
		var all: PackedStringArray = []
		for part in text.split("/", false):
			all.append_array(split(part, widest))
		return all
	var out: PackedStringArray = []
	var line := ""
	for word in text.to_upper().split(" ", false):
		if line != "" and line.length() + word.length() + 1 > widest:
			out.append(line)
			line = ""
		line += ("" if line == "" else " ") + word
	if line != "":
		out.append(line)
	return out


func advance(you: Vector3, delta: float) -> void:
	var away := place.distance_to(you)
	_scale = clampf(away / 4.5, 0.75, 2.2) # stays readable from across the room
	var heard := 1.0 - smoothstep(HEARD * 0.75, HEARD, away)
	if not _waiting.is_empty() and (lines.is_empty() or lines[-1].shown >= lines[-1].letters):
		_add(_waiting[0][0], _waiting[0][1])
		_waiting.remove_at(0)
	var floor_y := -INF
	for i in range(lines.size() - 1, -1, -1): # from the newest up
		var l: Dictionary = lines[i]
		var under := lines.size() - 1 - i
		var tone: Array = TONES[l.tone]
		l.shown += delta * tone[2]
		l.age += delta * (3.0 if under >= KEPT else 1.0)
		l.rise += delta * 0.075 * tone[3]
		l.up = lerpf(l.up, under * LINE, 1.0 - exp(-7.0 * delta))
		# Never closer than a line to the one below, whatever their speeds.
		l.rise = maxf(l.rise, floor_y - l.up)
		floor_y = l.up + l.rise + LINE * tone[1]
		# Moves a whole pixel at a time.
		var up := snappedf(l.up + l.rise, PIXEL) * _scale
		l.node.global_position = place + Vector3(0, up, 0)
		l.node.scale = Vector3.ONE * _scale * tone[1]
		var stays: float = 4.0 + l.letters / float(tone[2])
		var fade := clampf((l.age - stays) / 2.2, 0.0, 1.0)
		l.mat.set_shader_parameter("shown", l.shown)
		l.mat.set_shader_parameter("fade", fade)
		l.mat.set_shader_parameter("age", l.age)
		l.mat.set_shader_parameter("quiet", heard * maxf(1.0 - under * 0.13, 0.4))
		if fade >= 1.0:
			l.node.queue_free()
			lines.remove_at(i)


func _add(text: String, tone: String) -> void:
	var node := MeshInstance3D.new()
	node.mesh = build(text)
	node.layers = 1
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 3.0
	node.ignore_occlusion_culling = true
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = 100 # what is said is in front of everything
	mat.set_shader_parameter("tone", TONES[tone][0])
	node.material_override = mat
	add_child(node)
	lines.append({"node": node, "mat": mat, "letters": text.length(), "shown": 0.0, "age": 0.0, "up": -LINE * 0.5, "rise": 0.0, "text": text, "tone": tone})


## One small square per pixel, with a bigger dark one behind it, centred.
static func build(text: String) -> ArrayMesh:
	var dots: Array[Vector3] = [] # x, y, which letter
	var x := 0
	var middles: PackedFloat32Array = []
	for i in text.length():
		var rows: Array = FONT.get(text[i], [])
		var wide := 2
		for y in rows.size():
			for bit in 5:
				if int(rows[y]) & (16 >> bit):
					dots.append(Vector3(x + bit, -y, i))
					wide = maxi(wide, bit + 1)
		middles.append(x + wide * 0.5)
		x += wide + 1
	var verts: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	var shadows: PackedVector2Array = []
	var indices: PackedInt32Array = []
	for shadow: float in [1.0, 0.0]:
		for d in dots:
			var at := Vector2(d.x - x * 0.5, d.y + 7.0)
			var chance := fposmod(sin(d.x * 12.99 + d.y * 78.23) * 43758.5, 1.0)
			var first := verts.size()
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := (at + (corner * 2.8 - Vector2.ONE * 0.9 if shadow else corner)) * PIXEL
				verts.append(Vector3(p.x, p.y, 0.0))
				uvs.append(Vector2(d.z, chance))
				shadows.append(Vector2(shadow, (middles[int(d.z)] - x * 0.5) * PIXEL))
			for k: int in [0, 1, 2, 0, 2, 3]:
				indices.append(first + k)
	var mesh := ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = shadows
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
