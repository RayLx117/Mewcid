class_name ShapeReader
extends RefCounted
## Turns shapes from outside into cubes: 3D models (GLB, STL, OBJ), pictures of things, and the height of
## the ground somewhere. Everything ends as a recipe like the ones the cat makes itself, so it can be built, drawn, moved
## and brought to life like anything else.
##
## It reads the files itself instead of handing them to the engine: only points, triangles and colors are taken,
## with limits on everything. Slow enough that it belongs on another thread.

const WIDE := 23
const TALL := 27
const MOST_TRIANGLES := 90000
const MOST_POINTS := 900000
const MOST_DUST := 400000

static var why_not := ""        # why the last one didn't work, in the cat's words


# --- 3D models ------------------------------------------------------------------------------

## bytes: the file. colors: six to use if it has none of its own.
static func from_model(bytes: PackedByteArray, name: String, colors: Array, finely := true) -> Dictionary:
	why_not = ""
	var soup := triangles_of(bytes)
	if soup.is_empty() or soup.points.size() < 12:
		if why_not == "":
			why_not = "I couldn't read its shape."
		return {}
	return from_triangles(_broadside(soup), soup.colors, name, colors, soup)


## Turned so that its long side is the one you see.
static func _broadside(soup: Dictionary) -> PackedVector3Array:
	var points: PackedVector3Array = soup.points
	var box := AABB()
	var begun := false
	for p in points:
		if p.is_finite() and p.length_squared() < 1e18:
			box = box.expand(p) if begun else AABB(p, Vector3.ZERO)
			begun = true
	if box.size.z <= box.size.x * 1.25:
		return points
	var turned := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	if soup.has("dust"):
		soup.dust = turned * (soup.dust as PackedVector3Array)
	return turned * points


## {"points": three for every triangle, "colors": one for every triangle or none}. y is up.
static func triangles_of(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 84:
		return {}
	if ShapeFiles.is_box(bytes):
		var box := ShapeFiles.opened(bytes)
		return box.triangles() if box else {}
	if bytes.decode_u32(0) == 0x46546C67:
		return _glb(bytes)
	if bytes.size() >= 84 + 50 * bytes.decode_u32(80) and bytes.decode_u32(80) > 0 and bytes.decode_u32(80) < 20000000:
		return _stl(bytes)
	var head := bytes.slice(0, 4000).get_string_from_ascii()
	for row: Array in [["<COLLADA", "it.dae"], ["Kaydara FBX", "it.fbx"], ["\"asset\"", "it.gltf"]]:
		if head.contains(row[0]):
			return ShapeFiles.opened(ShapeFiles.parcel(row[1], {row[1]: bytes})).triangles()
	if head.strip_edges().begins_with("solid"):
		return _stl_text(bytes.get_string_from_ascii())
	if head.contains("\nv ") or head.begins_with("v "):
		return _obj(bytes.get_string_from_ascii())
	return {}


static func _stl(bytes: PackedByteArray) -> Dictionary:
	var count := bytes.decode_u32(80)
	var points := PackedVector3Array()
	var skip := maxi(ceili(float(count) / MOST_TRIANGLES), 1)
	for i in range(0, count, skip):
		var at := 84 + i * 50 + 12
		for k in 3:
			# Here z is up, and there is no color.
			points.append(Vector3(bytes.decode_float(at), bytes.decode_float(at + 8), -bytes.decode_float(at + 4)))
			at += 12
	return {"points": points, "colors": PackedColorArray(), "thin": skip}


static func _stl_text(text: String) -> Dictionary:
	var points := PackedVector3Array()
	for line in text.split("\n", false):
		line = line.strip_edges()
		if line.begins_with("vertex"):
			var p := line.split(" ", false)
			if p.size() == 4:
				points.append(Vector3(float(p[1]), float(p[3]), -float(p[2])))
		if points.size() >= MOST_TRIANGLES * 3:
			break
	points.resize(points.size() - points.size() % 3)
	return {"points": points, "colors": PackedColorArray()}


static func _obj(text: String) -> Dictionary:
	var all := PackedVector3Array()
	var points := PackedVector3Array()
	for line in text.split("\n", false):
		if line.begins_with("v "):
			var p := line.split(" ", false)
			if p.size() >= 4 and all.size() < MOST_POINTS:
				all.append(Vector3(float(p[1]), float(p[2]), float(p[3])))
		elif line.begins_with("f ") and points.size() < MOST_TRIANGLES * 3:
			var face := PackedInt32Array()
			for corner in line.strip_edges().substr(2).split(" ", false).slice(0, 32):
				var n := int(corner.get_slice("/", 0))
				face.append(n - 1 if n > 0 else all.size() + n)
			if Array(face).any(func(n: int) -> bool: return n < 0 or n >= all.size()):
				continue
			for i in range(1, face.size() - 1):
				points.append_array([all[face[0]], all[face[i]], all[face[i + 1]]])
	return {"points": points, "colors": PackedColorArray()}


# --- GLB ------------------------------------------------------------------------------------

static func _glb(bytes: PackedByteArray) -> Dictionary:
	var at := 12
	var plan: Variant = null
	var data := PackedByteArray()
	while at + 8 <= bytes.size():
		var length := bytes.decode_u32(at)
		var kind := bytes.decode_u32(at + 4)
		if at + 8 + length > bytes.size():
			return {}
		if kind == 0x4E4F534A and plan == null:
			plan = Services.parse(bytes.slice(at + 8, at + 8 + length).get_string_from_utf8())
		elif kind == 0x004E4942 and data.is_empty():
			data = bytes.slice(at + 8, at + 8 + length)
		at += 8 + length
	if not plan is Dictionary:
		return {}
	return _scene(plan, data)


static func _scene(plan: Dictionary, data: PackedByteArray) -> Dictionary:
	if data.is_empty():
		return {}
	for needed: Variant in plan.get("extensionsRequired", []) if plan.get("extensionsRequired") is Array else []:
		if str(needed).contains("draco") or str(needed).contains("meshopt"):
			why_not = "It's folded up too tightly. I don't know how to unfold it."
			return {}
	var out := {"points": PackedVector3Array(), "colors": PackedColorArray(), "spots": PackedVector2Array(), "which": PackedInt32Array(), "looks": [], "begins": PackedInt32Array()}
	var total := 0
	for m in _all(plan, "meshes"):
		for p in _all(m, "primitives"):
			total += int(_count_of(plan, p.get("indices", p.get("attributes", {}).get("POSITION") if p.get("attributes") is Dictionary else null))) / 3
	out.skip = maxi(ceili(float(total) / MOST_TRIANGLES), 1)
	if out.skip > 1: # the rest of them are too small to matter one by one, but together there would be holes
		out.dust = PackedVector3Array()
		out.dust_colors = PackedColorArray()
		out.dusty = maxi(ceili(float(total) / MOST_DUST), 1)
	out.pictures = {}
	out.bones = {}
	var scenes := _all(plan, "scenes")
	var roots: Array = []
	if not scenes.is_empty():
		var first: Variant = scenes[clampi(int(_n(plan.get("scene"), 0)), 0, scenes.size() - 1)].get("nodes")
		roots = first if first is Array else []
	for n: Variant in roots:
		_node(plan, data, int(_n(n, -1)), Transform3D.IDENTITY, 0, out)
	_without_a_sky(out)
	return out


## Some put a ball or a box around what they made, for the sky or the air. From outside one would only see that.
static func _without_a_sky(out: Dictionary) -> void:
	var points: PackedVector3Array = out.points
	for turn in 2:
		var begins: PackedInt32Array = out.begins
		if begins.size() < 2:
			return
		var boxes: Array[AABB] = []
		for k in begins.size():
			var to := begins[k + 1] if k + 1 < begins.size() else points.size() / 3
			var box := AABB(points[begins[k] * 3], Vector3.ZERO)
			for i in range(begins[k] * 3, to * 3):
				box = box.expand(points[i])
			boxes.append(box)
		var sky := -1
		for k in begins.size():
			var others := AABB()
			for o in begins.size():
				if o != k:
					others = boxes[o] if others.size == Vector3.ZERO else others.merge(boxes[o])
			var to := begins[k + 1] if k + 1 < begins.size() else points.size() / 3
			if not boxes[k].grow(boxes[k].size.length() * 0.01).encloses(others) or to - begins[k] < 12:
				continue
			# Is every bit of it just as far from the middle?
			var middle := boxes[k].get_center()
			var sum := 0.0
			var squares := 0.0
			var many := 0
			for i in range(begins[k] * 3, to * 3, maxi((to - begins[k]) / 400, 1)):
				var far := ((points[i] - middle) / boxes[k].size.max(Vector3.ONE * 1e-6)).length()
				sum += far
				squares += far * far
				many += 1
			var mean := sum / many
			if sqrt(maxf(squares / many - mean * mean, 0.0)) < mean * 0.05:
				sky = k
				break
		if sky < 0:
			return
		var from := begins[sky]
		var end := begins[sky + 1] if sky + 1 < begins.size() else points.size() / 3
		if points.size() / 3 - (end - from) < 100: # there's hardly anything else
			return
		out.erase("dust")
		points = points.slice(0, from * 3) + points.slice(end * 3)
		out.points = points
		out.spots = out.spots.slice(0, from * 3) + out.spots.slice(end * 3)
		out.colors = out.colors.slice(0, from) + out.colors.slice(end)
		out.which = out.which.slice(0, from) + out.which.slice(end)
		begins.remove_at(sky)
		for k in range(sky, begins.size()):
			begins[k] -= end - from
		out.begins = begins


static func _node(plan: Dictionary, data: PackedByteArray, index: int, over: Transform3D, deep: int, out: Dictionary) -> void:
	var nodes := _all(plan, "nodes")
	if index < 0 or index >= nodes.size() or deep > 24:
		return
	var n: Dictionary = nodes[index]
	var here := over * _place(n)
	var meshes := _all(plan, "meshes")
	var mesh := int(_n(n.get("mesh"), -1))
	if mesh >= 0 and mesh < meshes.size():
		var bones := _bones(plan, data, int(_n(n.get("skin"), -1)), out.bones)
		for p in _all(meshes[mesh], "primitives"):
			_primitive(plan, data, p, here, out, bones)
	if n.get("children") is Array:
		for c: Variant in n.children:
			_node(plan, data, int(_n(c, -1)), here, deep + 1, out)


## Something with bones is only in one piece, and the right way up, when every bone is where it belongs. One transform for each.
static func _bones(plan: Dictionary, data: PackedByteArray, skin: int, had: Dictionary) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var skins := _all(plan, "skins")
	if skin < 0 or skin >= skins.size() or not skins[skin].get("joints") is Array:
		return out
	if had.has(skin):
		return had[skin]
	if not had.has("all"):
		had.all = {}
		var over := {}
		var nodes := _all(plan, "nodes")
		for i in nodes.size():
			for c: Variant in nodes[i].get("children") if nodes[i].get("children") is Array else []:
				over[int(_n(c, -1))] = i
		for i in nodes.size():
			var here := _place(nodes[i])
			var up: int = over.get(i, -1)
			var steps := 0
			while up >= 0 and steps < 60:
				here = _place(nodes[up]) * here
				up = over.get(up, -1)
				steps += 1
			had.all[i] = here
	var back := _column(plan, data, skins[skin].get("inverseBindMatrices"), 16)
	for k: int in skins[skin].joints.size():
		var here: Transform3D = had.all.get(int(_n(skins[skin].joints[k], -1)), Transform3D.IDENTITY)
		out.append(here * _matrix(back.slice(k * 16, k * 16 + 16)) if back.size() >= k * 16 + 16 else here)
	had[skin] = out
	return out


static func _matrix(m: PackedFloat32Array) -> Transform3D:
	return Transform3D(Vector3(m[0], m[1], m[2]), Vector3(m[4], m[5], m[6]), Vector3(m[8], m[9], m[10]), Vector3(m[12], m[13], m[14]))


static func _place(n: Dictionary) -> Transform3D:
	var m := _numbers(n.get("matrix"), 16)
	if not m.is_empty():
		return _matrix(m)
	var t := _numbers(n.get("translation"), 3)
	var r := _numbers(n.get("rotation"), 4)
	var s := _numbers(n.get("scale"), 3)
	var turn := Basis.IDENTITY
	if not r.is_empty() and absf(Quaternion(r[0], r[1], r[2], r[3]).length() - 1.0) < 0.1:
		turn = Basis(Quaternion(r[0], r[1], r[2], r[3]).normalized())
	return Transform3D(turn * Basis.from_scale(Vector3(s[0], s[1], s[2]) if not s.is_empty() else Vector3.ONE), Vector3(t[0], t[1], t[2]) if not t.is_empty() else Vector3.ZERO)


static func _primitive(plan: Dictionary, data: PackedByteArray, p: Dictionary, here: Transform3D, out: Dictionary, bones: Array[Transform3D]) -> void:
	if int(_n(p.get("mode"), 4)) != 4 or not p.get("attributes") is Dictionary or out.points.size() > MOST_TRIANGLES * 4:
		return
	var where := _column(plan, data, p.attributes.get("POSITION"), 3)
	if where.is_empty():
		return
	var count := where.size() / 3
	var order := PackedInt32Array()
	if p.has("indices"):
		for v in _column(plan, data, p.indices, 1):
			order.append(int(v))
	else:
		for i in count:
			order.append(i)
	var look := _look_of(plan, data, int(_n(p.get("material"), -1)), out.pictures)
	if look.unseen:
		return
	var picture: Image = look.picture
	var spots := _column(plan, data, p.attributes.get("TEXCOORD_%d" % look.set), 2) if picture else PackedFloat32Array()
	var on_it := -1
	if picture and spots.size() == count * 2:
		on_it = out.looks.size()
		out.looks.append(look)
	# Colors that were painted right onto the points.
	var painted := _column(plan, data, p.attributes.get("COLOR_0"), 4)
	var each := 4
	if painted.is_empty():
		painted = _column(plan, data, p.attributes.get("COLOR_0"), 3)
		each = 3
	if painted.size() != count * each:
		painted.clear()
	# Which bone moves it most?
	var joints := _column(plan, data, p.attributes.get("JOINTS_0"), 4) if not bones.is_empty() else PackedFloat32Array()
	var pull := _column(plan, data, p.attributes.get("WEIGHTS_0"), 4) if not joints.is_empty() else PackedFloat32Array()
	var by_bone := joints.size() == count * 4 and pull.size() == count * 4
	var first: int = out.points.size() / 3
	# If there are too many, the small ones are left out. A big one would leave a hole.
	var left_out := PackedByteArray()
	left_out.resize(order.size() / 3)
	var small := 0.0
	if out.skip > 1:
		var box := AABB(Vector3(where[0], where[1], where[2]), Vector3.ZERO)
		for n in range(0, count, maxi(count / 3000, 1)):
			box = box.expand(Vector3(where[n * 3], where[n * 3 + 1], where[n * 3 + 2]))
		small = pow(box.get_longest_axis_size() / 300.0, 2.0)
	for i in range(0, order.size() - 2, 3):
		if i / 3 % int(out.skip) != 0:
			left_out[i / 3] = 1
			if out.points.size() > MOST_TRIANGLES * 6 or maxi(order[i], maxi(order[i + 1], order[i + 2])) >= count or mini(order[i], mini(order[i + 1], order[i + 2])) < 0:
				continue
			var one := Vector3(where[order[i] * 3], where[order[i] * 3 + 1], where[order[i] * 3 + 2])
			var two := Vector3(where[order[i + 1] * 3], where[order[i + 1] * 3 + 1], where[order[i + 1] * 3 + 2])
			var three := Vector3(where[order[i + 2] * 3], where[order[i + 2] * 3 + 1], where[order[i + 2] * 3 + 2])
			if one.distance_squared_to(two) < small and two.distance_squared_to(three) < small and three.distance_squared_to(one) < small:
				continue
			left_out[i / 3] = 0
		if maxi(order[i], maxi(order[i + 1], order[i + 2])) >= count or mini(order[i], mini(order[i + 1], order[i + 2])) < 0:
			continue
		var paint := Color(0, 0, 0)
		for k in 3:
			var n := order[i + k]
			var at := Vector3(where[n * 3], where[n * 3 + 1], where[n * 3 + 2])
			if by_bone:
				var most := 0
				for b in range(1, 4):
					if pull[n * 4 + b] > pull[n * 4 + most]:
						most = b
				var bone := int(joints[n * 4 + most])
				out.points.append(bones[bone] * at if bone >= 0 and bone < bones.size() else here * at)
			else:
				out.points.append(here * at)
			out.spots.append(Vector2(spots[n * 2], spots[n * 2 + 1]) if on_it >= 0 else Vector2.ZERO)
			if not painted.is_empty():
				paint += Color(painted[n * each], painted[n * each + 1], painted[n * each + 2])
		var color: Color = look.flat
		if not painted.is_empty():
			color *= Color(paint.r / 3.0, paint.g / 3.0, paint.b / 3.0).linear_to_srgb()
		color.a = 1.0
		out.colors.append(color)
		out.which.append(on_it)
	if out.points.size() / 3 > first:
		out.begins.append(first)
	if not out.has("dust"):
		return
	for i in range(0, order.size() - 2, 3 * int(out.dusty)):
		if left_out[i / 3] == 0 or maxi(order[i], maxi(order[i + 1], order[i + 2])) >= count or mini(order[i], mini(order[i + 1], order[i + 2])) < 0:
			continue
		var at := Vector3.ZERO
		var spot := Vector2.ZERO
		var paint := Color(0, 0, 0)
		for k in 3:
			var n := order[i + k]
			at += Vector3(where[n * 3], where[n * 3 + 1], where[n * 3 + 2])
			if on_it >= 0:
				spot += Vector2(spots[n * 2], spots[n * 2 + 1])
			if not painted.is_empty():
				paint += Color(painted[n * each], painted[n * each + 1], painted[n * each + 2])
		var color: Color = look.flat
		if not painted.is_empty():
			color *= Color(paint.r / 3.0, paint.g / 3.0, paint.b / 3.0).linear_to_srgb()
		if on_it >= 0 and spot.is_finite():
			var there := picture.get_pixel(int(fposmod(spot.x / 3.0, 1.0) * (picture.get_width() - 1)), int(fposmod(spot.y / 3.0, 1.0) * (picture.get_height() - 1)))
			if look.holes and there.a < 0.4:
				continue
			color *= there
		color.a = 1.0
		var to := here
		if by_bone:
			var n := order[i]
			var most := 0
			for b in range(1, 4):
				if pull[n * 4 + b] > pull[n * 4 + most]:
					most = b
			var bone := int(joints[n * 4 + most])
			if bone >= 0 and bone < bones.size():
				to = bones[bone]
		out.dust.append(to * (at / 3.0))
		out.dust_colors.append(color)


## What color is a material? {"flat", "picture", "set": which places on the picture, "holes": may parts of it be see-through, "unseen"}
static func _look_of(plan: Dictionary, data: PackedByteArray, which: int, had: Dictionary) -> Dictionary:
	var out := {"flat": Color(0.75, 0.75, 0.78), "picture": null, "set": 0, "holes": false, "unseen": false}
	var materials := _all(plan, "materials")
	if which < 0 or which >= materials.size():
		return out
	var m: Dictionary = materials[which]
	var plain: Dictionary = m.pbrMetallicRoughness if m.get("pbrMetallicRoughness") is Dictionary else {}
	var from: Variant = plain.get("baseColorTexture")
	var c := _numbers(plain.get("baseColorFactor"), 4)
	var older: Variant = m.extensions.get("KHR_materials_pbrSpecularGlossiness") if m.get("extensions") is Dictionary else null
	if older is Dictionary: # the way it was written down some years ago
		from = older.get("diffuseTexture", from)
		if not older.get("diffuseFactor") == null:
			c = _numbers(older.get("diffuseFactor"), 4)
	out.flat = Color.WHITE
	if not c.is_empty():
		out.flat = Color(c[0], c[1], c[2]).linear_to_srgb()
		out.flat.a = 1.0
	out.holes = m.get("alphaMode") in ["MASK", "BLEND"]
	if m.get("alphaMode") == "BLEND" and not c.is_empty() and c[3] < 0.3: # glass, or a shadow somebody put under it
		out.unseen = true
	# What glows, and is black otherwise, has the color it glows in.
	var glow := _numbers(m.get("emissiveFactor"), 3)
	if not glow.is_empty() and glow[0] + glow[1] + glow[2] > 0.3 and (out.flat.v < 0.12 or (from == null and m.get("emissiveTexture") is Dictionary)):
		out.flat = Color(glow[0], glow[1], glow[2]).linear_to_srgb().clamp()
		from = m.get("emissiveTexture")
	if from is Dictionary:
		out.picture = _picture(plan, data, int(_n(from.get("index"), -1)), had)
		out.set = clampi(int(_n(from.get("texCoord"), 0)), 0, 1)
	return out


## A column of numbers: the points, their order, or where they are on a picture.
static func _column(plan: Dictionary, data: PackedByteArray, index: Variant, wide: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var all := _all(plan, "accessors")
	var i := int(_n(index, -1))
	if i < 0 or i >= all.size():
		return out
	var a: Dictionary = all[i]
	var views := _all(plan, "bufferViews")
	var v := int(_n(a.get("bufferView"), -1))
	var count := int(_n(a.get("count"), 0))
	var kind := int(_n(a.get("componentType"), 0))
	var size: int = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}.get(kind, 0)
	if v < 0 or v >= views.size() or size == 0 or count <= 0 or count > MOST_POINTS * 3 or {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}.get(a.get("type"), 0) != wide:
		return out
	var from := int(_n(views[v].get("byteOffset"), 0)) + int(_n(a.get("byteOffset"), 0))
	var step := int(_n(views[v].get("byteStride"), 0))
	if step == 0:
		step = size * wide
	if from < 0 or step < size * wide or from + step * (count - 1) + size * wide > data.size():
		return out
	if kind == 5126 and step == size * wide:
		return data.slice(from, from + count * step).to_float32_array()
	var by := 1.0
	if a.get("normalized") == true:
		by = {5120: 127.0, 5121: 255.0, 5122: 32767.0, 5123: 65535.0}.get(kind, 1.0)
	out.resize(count * wide)
	for n in count:
		for k in wide:
			var at := from + n * step + k * size
			var value := 0.0
			match kind:
				5120: value = data.decode_s8(at)
				5121: value = data[at]
				5122: value = data.decode_s16(at)
				5123: value = data.decode_u16(at)
				5125: value = data.decode_u32(at)
				5126: value = data.decode_float(at)
			out[n * wide + k] = value / by
	return out


static func _picture(plan: Dictionary, data: PackedByteArray, texture: int, had: Dictionary) -> Image:
	if had.has(texture):
		return had[texture]
	had[texture] = null
	var textures := _all(plan, "textures")
	var images := _all(plan, "images")
	var views := _all(plan, "bufferViews")
	if texture < 0 or texture >= textures.size() or had.size() > 24:
		return null
	var source := int(_n(textures[texture].get("source"), -1))
	var webp: Variant = textures[texture].get("extensions")
	if webp is Dictionary and webp.get("EXT_texture_webp") is Dictionary:
		source = int(_n(webp.EXT_texture_webp.get("source"), source))
	if source < 0 or source >= images.size():
		return null
	var v := int(_n(images[source].get("bufferView"), -1))
	if v < 0 or v >= views.size():
		return null
	var from := int(_n(views[v].get("byteOffset"), 0))
	var picture := picture_from(data.slice(from, from + int(_n(views[v].get("byteLength"), 0))))
	if picture:
		picture.resize(mini(picture.get_width(), 128), mini(picture.get_height(), 128), Image.INTERPOLATE_TRILINEAR)
	had[texture] = picture
	return picture


## Only the kinds of picture we know, and only of a sensible size.
static func picture_from(bytes: PackedByteArray) -> Image:
	if bytes.size() < 32:
		return null
	var wide := size_of_picture(bytes) # first, because a small file can unfold into more than there is room for
	if wide.x < 1 or wide.y < 1 or wide.x > 8192 or wide.y > 8192:
		return null
	var picture := Image.new()
	var error := ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0xFF and bytes[1] == 0xD8:
		error = picture.load_jpg_from_buffer(bytes)
	elif bytes[0] == 0x89 and bytes[1] == 0x50:
		error = picture.load_png_from_buffer(bytes)
	elif bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		error = picture.load_webp_from_buffer(bytes)
	if error != OK or picture.is_empty() or picture.get_width() > 8192 or picture.get_height() > 8192:
		return null
	picture.convert(Image.FORMAT_RGBA8)
	return picture


## What the beginning of the file says about its size. Zero if it doesn't.
static func size_of_picture(b: PackedByteArray) -> Vector2i:
	if b[0] == 0x89:
		return Vector2i(_big(b, 16, 4), _big(b, 20, 4))
	if b[0] == 0xFF:
		var at := 2
		while at + 9 < b.size():
			if b[at] != 0xFF:
				return Vector2i.ZERO
			var kind := b[at + 1]
			if kind == 0xFF or kind == 0x01 or (kind >= 0xD0 and kind <= 0xD8):
				at += 1 if kind == 0xFF else 2
			elif kind >= 0xC0 and kind <= 0xCF and not kind in [0xC4, 0xC8, 0xCC]:
				return Vector2i(_big(b, at + 7, 2), _big(b, at + 5, 2))
			else:
				at += 2 + _big(b, at + 2, 2)
		return Vector2i.ZERO
	match b.slice(12, 16).get_string_from_ascii():
		"VP8 ": return Vector2i(b.decode_u16(26) & 0x3FFF, b.decode_u16(28) & 0x3FFF)
		"VP8L": return Vector2i((b.decode_u32(21) & 0x3FFF) + 1, ((b.decode_u32(21) >> 14) & 0x3FFF) + 1)
		"VP8X": return Vector2i((b.decode_u32(24) & 0xFFFFFF) + 1, (b.decode_u32(27) & 0xFFFFFF) + 1)
	return Vector2i.ZERO


static func _big(b: PackedByteArray, at: int, many: int) -> int:
	var out := 0
	for i in many:
		out = out << 8 | b[at + i]
	return out


static func _all(d: Dictionary, key: String) -> Array:
	var v: Variant = d.get(key)
	return v.map(func(e: Variant) -> Dictionary: return e if e is Dictionary else {}) if v is Array else []


static func _n(v: Variant, otherwise: float) -> float:
	return v if v is float and is_finite(v) and absf(v) < 1e9 else otherwise


static func _numbers(v: Variant, count: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if v is Array and v.size() == count and v.all(func(n: Variant) -> bool: return n is float and is_finite(n)):
		out = PackedFloat32Array(v)
	return out


static func _count_of(plan: Dictionary, index: Variant) -> float:
	var all: Variant = plan.get("accessors")
	var i := int(_n(index, -1))
	return _n(all[i].get("count"), 0) if all is Array and i >= 0 and i < all.size() and all[i] is Dictionary else 0.0


# --- Into cubes -----------------------------------------------------------------------------

## skin: where every corner lies on which picture, for models that have some (see _glb).
static func from_triangles(points: PackedVector3Array, tints: PackedColorArray, name: String, colors: Array, skin := {}, finely := true) -> Dictionary:
	var sums := _without_plate(points, tints, skin)
	if sums.is_empty():
		why_not = "There was nothing in it."
		return {}
	var out := _finished(sums.cells, name, colors)
	if not out.is_empty() and finely: # it gets a fine skin, too, see fine_skin.gd
		var small := _cubes_of(points, tints, skin, sums.get("above", -INF), Vector2(WIDE, TALL) * FineSkin.TIMES)
		if not small.is_empty():
			_wears(out, small.cells, FineSkin.TIMES)
	return out


## The same thing a lot finer, for whoever looks at it. sums as _cubes_of gives them.
static func _wears(recipe: Dictionary, sums: Dictionary, times: int) -> void:
	_drop_loose(sums)
	for c: Vector3i in sums:
		var t: Color = sums[c][0] / sums[c][1]
		sums[c] = t if t.a <= 0.0 else Color(t.r, t.g, t.b)
	FineSkin.remember(FineSkin.key_of(recipe), FineSkin.cut(sums, times, Design.unpacked(recipe.cubes), recipe.colors))


static func _without_plate(points: PackedVector3Array, tints: PackedColorArray, skin: Dictionary) -> Dictionary:
	var sums := _cubes_of(points, tints, skin, -INF)
	if sums.is_empty():
		return sums
	var plate := _plate(sums.cells)
	if plate > 0: # it stands on something flat that is much wider. Without that there is more of it to see
		var above: float = sums.low + (plate - 0.45) / sums.by
		var whole := _cubes_of(points, tints, skin, above)
		if not whole.is_empty() and whole.cells.size() > 60:
			whole.above = above
			return whole
	return sums


## The same for something that gets as big as it really is: a lot finer, and only what one sees from outside. long: cubes along its
## longest side. most: blocks it may take, see Monument.rows. {"cubes", "colors", "size"}, or {}.
static func fine(bytes: PackedByteArray, colors: Array, long: int, most: int) -> Dictionary:
	var got := triangles_of(bytes)
	if got.is_empty() or got.points.is_empty():
		return {}
	var points: PackedVector3Array = _broadside(got)
	var above: float = _without_plate(points, got.colors, got).get("above", -INF)
	for attempt in 5:
		var sums := _cubes_of(points, got.colors, got, above, Vector2(long, long))
		if sums.is_empty():
			return {}
		var cells := _only_outside(_off_the_ground(sums.cells))
		var flies := _drop_loose(cells)
		if cells.size() < 60:
			return {}
		var painted := _painted(cells, colors)
		var many := Monument.rows(painted.cells).size()
		if many <= most and painted.cells.size() < Monument.CUBES:
			var out := _on_the_ground(painted.cells, painted.colors)
			out.flies = flies
			out.skin = out.cubes.md5_text()
			var shape := out.duplicate()
			FineSkin.later(out.skin, func() -> Dictionary:
				var again := triangles_of(bytes)
				if again.is_empty():
					return {}
				var small := _cubes_of(_broadside(again), again.colors, again, above, Vector2.ONE * FineSkin.LONG)
				return _skin_of(small.cells, shape) if not small.is_empty() else {})
			return out
		long = maxi(int(long * clampf(sqrt(minf(float(most) / many, float(Monument.CUBES) / painted.cells.size())) * 0.98, 0.5, 0.95)), 20)
	return {}


static func _skin_of(sums: Dictionary, shape: Dictionary) -> Dictionary:
	sums = _off_the_ground(sums)
	_drop_loose(sums)
	for c: Vector3i in sums:
		var t: Color = sums[c][0] / sums[c][1]
		sums[c] = t if t.a <= 0.0 else Color(t.r, t.g, t.b)
	return FineSkin.cut_huge(sums, shape)


static func _on_the_ground(cells: Dictionary, colors: Array) -> Dictionary:
	var low := Vector3i.MAX
	var top := Vector3i.MIN
	for c: Vector3i in cells:
		low = low.min(c)
		top = top.max(c)
	var down := {}
	for c: Vector3i in cells:
		down[c - Vector3i((low.x + top.x) / 2, low.y, (low.z + top.z) / 2)] = cells[c]
	var size := top - low + Vector3i.ONE
	return {"cubes": Design.packed(down), "colors": colors, "size": [size.x, size.y, size.z], "many": down.size()}


## A picture of a thing, blown up like from_picture does it, but out of as many cubes as something huge deserves. As fine() gives it.
static func fine_picture(picture: Image, long: int, most: int) -> Dictionary:
	for attempt in 4:
		var by := float(long) / TALL
		var sums := _blown_up(picture, roundi(46 * by), roundi(WIDE * by), long, 7.0 * by)
		if sums.size() < 60:
			return {}
		var painted := _painted(_only_outside(sums), [])
		var many := Monument.rows(painted.cells).size()
		if many <= most and painted.cells.size() < Monument.CUBES:
			var out := _on_the_ground(painted.cells, painted.colors)
			out.skin = out.cubes.md5_text()
			var shape := out.duplicate()
			var from := picture.duplicate() as Image
			FineSkin.later(out.skin, func() -> Dictionary:
				var small := _blown_up(from, 46 * 6, WIDE * 6, TALL * 6, 7.0 * 6, true)
				return _skin_of(small, shape) if not small.is_empty() else {})
			return out
		long = maxi(int(long * clampf(sqrt(minf(float(most) / many, float(Monument.CUBES) / painted.cells.size())) * 0.98, 0.5, 0.95)), 20)
	return {}


## A shape there is only in big cubes, once more in small ones: what was a step becomes a curve. As fine() gives it.
static func finer(cells: Dictionary, colors: Array, long: int, most: int) -> Dictionary:
	if cells.is_empty():
		return {}
	var low := Vector3i.MAX
	var top := Vector3i.MIN
	for c: Vector3i in cells:
		low = low.min(c)
		top = top.max(c)
	var size := top - low + Vector3i.ONE
	var times := clampi(long / maxi(size.x, maxi(size.y, size.z)), 1, 5)
	while times > 1:
		var big := {}
		for c: Vector3i in cells:
			var skin := false # nothing changes deep inside
			for x in range(-1, 2):
				for y in range(-1, 2):
					for z in range(-1, 2):
						skin = skin or not cells.has(c + Vector3i(x, y, z))
			if not skin:
				continue
			for x in times:
				for y in times:
					for z in times:
						# How much of what's around this small spot is full?
						var p := (Vector3(x, y, z) + Vector3.ONE * 0.5) / times - Vector3.ONE * 0.5
						var full := 0.0
						for k in 8:
							var corner := Vector3i(int(signf(p.x)) if k & 1 else 0, int(signf(p.y)) if k & 2 else 0, int(signf(p.z)) if k & 4 else 0)
							var weight := (absf(p.x) if k & 1 else 1.0 - absf(p.x)) * (absf(p.y) if k & 2 else 1.0 - absf(p.y)) * (absf(p.z) if k & 4 else 1.0 - absf(p.z))
							if cells.has(c + corner) or c.y + corner.y < low.y: # the ground holds it
								full += weight
						if full > 0.44:
							big[(c - low) * times + Vector3i(x, y, z)] = cells[c]
		big = _only_outside_of(big, cells, low, times)
		if Monument.rows(big).size() <= most and big.size() < Monument.CUBES:
			return _on_the_ground(big, colors)
		times -= 1
	var plain := _only_outside(cells)
	return _on_the_ground(plain, colors) if plain.size() < Monument.CUBES else {}


## Only the skin was cut, so behind it is nothing. That's no outside.
static func _only_outside_of(big: Dictionary, cells: Dictionary, low: Vector3i, times: int) -> Dictionary:
	var out := {}
	for c: Vector3i in big:
		for d: Vector3i in Design.DIRECTIONS:
			if not big.has(c + d) and not (cells.has(low + Vector3i((Vector3(c + d) / times).floor())) and _is_deep(cells, low + Vector3i((Vector3(c + d) / times).floor()))):
				out[c] = big[c]
				break
	return out


static func _is_deep(cells: Dictionary, c: Vector3i) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				if not cells.has(c + Vector3i(x, y, z)):
					return false
	return true


## The same in cubes that are step times as big.
static func coarser(shape: Dictionary, step: int) -> Dictionary:
	if step < 2:
		return shape
	var votes := {}
	var from := Design.unpacked(shape.cubes, Monument.CUBES)
	for c: Vector3i in from:
		var p := Vector3i((Vector3(c) / step).floor())
		if not votes.has(p):
			votes[p] = PackedInt32Array([0, 0, 0, 0, 0, 0])
		votes[p][from[c]] += 1
	var out := {}
	for p: Vector3i in votes:
		var most := 0
		for i in 6:
			if votes[p][i] > votes[p][most]:
				most = i
		out[p] = most
	var less := _on_the_ground(out, shape.colors)
	if shape.has("skin"):
		less.skin = shape.skin
	return less


## What air from outside gets to. What is in there, floors, engines and all, nobody would see.
static func _only_outside(cells: Dictionary) -> Dictionary:
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for c: Vector3i in cells:
		low = low.min(c)
		high = high.max(c)
	low -= Vector3i.ONE
	high += Vector3i.ONE
	var wide := high - low + Vector3i.ONE
	var seen := PackedByteArray()
	seen.resize(wide.x * wide.y * wide.z)
	for c: Vector3i in cells:
		var p := c - low
		seen[p.x + wide.x * (p.y + wide.y * p.z)] = 2
	var steps := PackedInt32Array([1, -1, wide.x, -wide.x, wide.x * wide.y, -wide.x * wide.y])
	var todo := PackedInt32Array([0])
	seen[0] = 1
	var out := {}
	while not todo.is_empty():
		var at := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		var x := at % wide.x
		var y := (at / wide.x) % wide.y
		var z := at / (wide.x * wide.y)
		for k in 6:
			if k == 0 and x == wide.x - 1 or k == 1 and x == 0 or k == 2 and y == wide.y - 1 or k == 3 and y == 0 or k == 4 and z == wide.z - 1 or k == 5 and z == 0:
				continue
			var n := at + steps[k]
			if seen[n] == 0:
				seen[n] = 1
				todo.append(n)
			elif seen[n] == 2:
				seen[n] = 3
				var c := Vector3i(n % wide.x, (n / wide.x) % wide.y, n / (wide.x * wide.y)) + low
				out[c] = cells[c]
	return out


## Crumbs beside it go. What's bigger than a crumb belongs to it, even if one can't see what holds it: how much of the whole that is,
## 0 to 1. A wheel far up in the air means that something about this model is wrong.
static func _drop_loose(cells: Dictionary) -> float:
	var seen := {}
	var groups := []
	var most := 0
	for start: Vector3i in cells.keys():
		if seen.has(start):
			continue
		var group: Array[Vector3i] = [start]
		seen[start] = true
		var i := 0
		var low := start.y
		while i < group.size():
			var at := group[i]
			i += 1
			low = mini(low, at.y)
			for x in range(-1, 2):
				for y in range(-1, 2):
					for z in range(-1, 2):
						var n := at + Vector3i(x, y, z)
						if not seen.has(n) and cells.has(n):
							seen[n] = true
							group.append(n)
		groups.append([group, low])
		most = maxi(most, group.size())
	var all := cells.size()
	var ground := 1 << 30
	for g: Array in groups:
		if g[0].size() >= maxi(all / 40, 4):
			ground = mini(ground, g[1])
	var flies := 0
	for g: Array in groups:
		if g[0].size() < maxi(all / 40, 4):
			for c: Vector3i in g[0]:
				cells.erase(c)
		elif g[0].size() < most and g[1] > ground + 1:
			flies += g[0].size()
	return float(flies) / maxi(all, 1)


## A sea around a lighthouse, a meadow under a mill: flat, and a lot wider than what stands on it. That's not it.
static func _off_the_ground(cells: Dictionary) -> Dictionary:
	var rows := {}
	var top := 0
	var bottom := 1 << 30
	for c: Vector3i in cells:
		var at := Vector2i(c.x, c.z)
		var r: Array = rows.get(c.y, [at, at, 0])
		rows[c.y] = [at.min(r[0]), at.max(r[1]), r[2] + 1]
		top = maxi(top, c.y)
		bottom = mini(bottom, c.y)
	var cut := bottom
	var over := Vector2i.ZERO # how wide it is from here up
	for y in range(top, bottom - 1, -1):
		if not rows.has(y):
			continue
		var wide: Vector2i = rows[y][1] - rows[y][0] + Vector2i.ONE
		if y - bottom < (top - bottom) * 0.22 and top - y > maxi(over.x, over.y) * 0.45 and wide.x * wide.y > over.x * over.y * 2.2 and rows[y][2] > wide.x * wide.y * 0.35:
			cut = y + 1
			break
		over = over.max(wide)
	if cut == bottom:
		return cells
	var out := {}
	for c: Vector3i in cells:
		if c.y >= cut:
			out[c] = cells[c]
	return out if out.size() > 60 else cells


## Layers of a plate it stands on, or 0. A hat has a brim, too, but isn't tall on top of it.
static func _plate(cells: Dictionary) -> int:
	var low := {}
	var high := {}
	var many := {}
	var top := 0
	for c: Vector3i in cells:
		var at := Vector2i(c.x, c.z)
		low[c.y] = at.min(low.get(c.y, at))
		high[c.y] = at.max(high.get(c.y, at))
		many[c.y] = many.get(c.y, 0) + 1
		top = maxi(top, c.y)
	for thick in [1, 2, 3]:
		if not low.has(thick - 1) or not low.has(thick) or top - thick < 6:
			return 0
		var under: Vector2i = high[0] - low[0] + Vector2i.ONE
		if many[0] < under.x * under.y * 0.5:
			return 0
		var over := Vector2i.ONE
		for y in range(thick, top + 1):
			if low.has(y):
				over = over.max(high[y] - low[y] + Vector2i.ONE)
		if under.x * under.y > over.x * over.y * 2.8 and top - thick > maxi(under.x, under.y) * 0.4:
			return thick
	return 0


## {"cells": cell -> [sum of colors, how many], "low": where its bottom is, "by": cubes for each step of the model}
static func _cubes_of(points: PackedVector3Array, tints: PackedColorArray, skin: Dictionary, above: float, room := Vector2(WIDE, TALL)) -> Dictionary:
	# Its real size, leaving out points that lie astray.
	var box := AABB()
	var begun := false
	for i in points.size():
		var p := points[i]
		if p.y < above: # does the rest of it reach over the edge?
			var k := i - i % 3
			if k + 2 >= points.size() or maxf(points[k].y, maxf(points[k + 1].y, points[k + 2].y)) < above:
				continue
			p.y = above
		if p.is_finite() and p.length_squared() < 1e18:
			box = box.expand(p) if begun else AABB(p, Vector3.ZERO)
			begun = true
	var longest := maxf(maxf(box.size.x, box.size.z) / room.x, box.size.y / room.y)
	if not begun or longest <= 0.0:
		return {}
	var middle := box.position + Vector3(box.size.x * 0.5, 0.0, box.size.z * 0.5)
	# Flat ones, like maps, get their bumps made bigger. Otherwise there's nothing to see.
	var by := Vector3.ONE / longest
	var least := 6.0 * room.y / TALL
	if box.size.y > 0.0 and box.size.y * by.y < least and box.size.y < minf(box.size.x, box.size.z) * 0.3:
		by.y = least / box.size.y
	var most_steps := maxi(80 if room.x < 30.0 else 180, ceili(maxf(room.x, room.y) / 0.58))
	var which: PackedInt32Array = skin.get("which", PackedInt32Array())
	var spots: PackedVector2Array = skin.get("spots", PackedVector2Array())
	var sums := {}
	for i in range(0, points.size() - 2, 3):
		var a := (points[i] - middle) * by
		var b := (points[i + 1] - middle) * by
		var c := (points[i + 2] - middle) * by
		if not (a + b + c).is_finite() or maxf(a.y, maxf(b.y, c.y)) < -0.01:
			continue
		var tint := tints[i / 3] if i / 3 < tints.size() else Color(0, 0, 0, 0)
		var picture: Image = null
		var holes := false
		if i / 3 < which.size() and which[i / 3] >= 0:
			picture = skin.looks[which[i / 3]].picture
			holes = skin.looks[which[i / 3]].holes
		var along := ceili(maxf(a.distance_to(b), a.distance_to(c)) / 0.6)
		var across := ceili(b.distance_to(c) / 0.6)
		along = clampi(along, 1, most_steps)
		for u in along + 1:
			var one := a.lerp(b, float(u) / along)
			var two := a.lerp(c, float(u) / along)
			var steps := clampi(ceili(across * float(u) / along), 0, most_steps)
			for v in steps + 1:
				var at := one.lerp(two, float(v) / maxf(steps, 1.0))
				if at.y < -0.5:
					continue
				var its := tint
				if picture:
					# A little in from the edge, so that it isn't the color of what lies next to it on the picture
					var far := clampf(float(u) / along, 0.15, 0.9)
					var side := clampf(float(v) / maxf(steps, 1.0), 0.1, 0.9)
					var spot := spots[i] * (1.0 - far) + spots[i + 1] * (far * (1.0 - side)) + spots[i + 2] * (far * side)
					if spot.is_finite():
						its = picture.get_pixel(int(fposmod(spot.x, 1.0) * (picture.get_width() - 1)), int(fposmod(spot.y, 1.0) * (picture.get_height() - 1)))
						if holes and its.a < 0.4:
							continue
						its *= tint
						its.a = 1.0
				var cell := Vector3i(at.round())
				if not sums.has(cell):
					sums[cell] = [Color(0, 0, 0, 0), 0]
				sums[cell][0] += its
				sums[cell][1] += 1
	if room.x > 100.0 and skin.has("dust"):
		var dust: PackedVector3Array = skin.dust
		var within := box.grow(longest)
		for i in dust.size():
			if within.has_point(dust[i]) and dust[i].y >= above:
				var cell := Vector3i(((dust[i] - middle) * by).round())
				if not sums.has(cell):
					sums[cell] = [Color(0, 0, 0, 0), 0]
				sums[cell][0] += skin.dust_colors[i]
				sums[cell][1] += 1
	return {"cells": sums, "low": box.position.y, "by": by.y}


## sums: cell -> [sum of colors, how many]. No alpha means no color of its own.
static func _finished(sums: Dictionary, name: String, colors: Array) -> Dictionary:
	if sums.size() < Design.MIN_CUBES:
		why_not = "It came out as a speck."
		return {}
	var painted := _painted(sums, colors)
	var cells: Dictionary = painted.cells
	_fill_inside(cells)
	var out := Design.settled(cells, name, painted.colors)
	if out.is_empty():
		why_not = "It wouldn't stand up."
	return out


## {"cells": cell -> which color, "colors": six of them}
static func _painted(sums: Dictionary, colors: Array) -> Dictionary:
	var tinted: bool = sums.values()[0][0].a > 0.0
	var seen: Array[Color] = []
	var tones := {}
	var top := 0
	for c: Vector3i in sums:
		top = maxi(top, c.y)
		if tinted:
			var t: Color = sums[c][0] / sums[c][1]
			t.a = 1.0
			tones[c] = t
			seen.append(t)
	var six := colors
	var cells := {}
	if tinted:
		tones = _calm(tones)
		seen.assign(tones.values())
		if seen.size() > 1500:
			var fewer: Array[Color] = []
			for i in range(0, seen.size(), seen.size() / 1200):
				fewer.append(seen[i])
			seen = fewer
		var palette := Pixels.six_of(seen)
		six = palette.map(func(c: Color) -> String: return _brighter(c).to_html(false))
		for c: Vector3i in tones:
			cells[c] = Pixels._nearest(tones[c], palette)
		for turn in 2:
			cells = _in_patches(cells)
	else: # bands, from the ground up
		for c: Vector3i in sums:
			cells[c] = clampi(int(float(c.y) / (top + 1) * 4.0), 0, 3)
	return {"cells": cells, "colors": six}


## Every cube a bit like the ones around it, so there are surfaces and no speckles. Where two colors really meet, they stay apart.
static func _calm(tones: Dictionary) -> Dictionary:
	var out := {}
	for c: Vector3i in tones:
		var mine: Color = tones[c]
		var sum := mine * 2.0
		var much := 2.0
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					var there: Variant = tones.get(c + Vector3i(x, y, z))
					if there != null:
						var alike := exp(-14.0 * Pixels._far(mine, there))
						sum += there * alike
						much += alike
		out[c] = Color(sum.r / much, sum.g / much, sum.b / much)
	return out


## A cube with hardly any of its own color around it takes the color most of the others have.
static func _in_patches(cells: Dictionary) -> Dictionary:
	var out := {}
	for c: Vector3i in cells:
		var votes := PackedInt32Array([0, 0, 0, 0, 0, 0])
		var all := 0
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					var there: int = cells.get(c + Vector3i(x, y, z), -1)
					if there >= 0:
						votes[there] += 1
						all += 1
		var most := cells[c] as int
		for i in 6:
			if votes[i] > votes[most]:
				most = i
		out[c] = most if votes[cells[c]] * 3 < all else cells[c]
	return out


## The colors of this world are a bit happier than the ones out there.
static func _brighter(c: Color) -> Color:
	var light := clampf(0.12 + c.v * 0.95, 0.0, 1.0)
	return Color.from_hsv(c.h, minf(c.s * 1.35, 1.0), minf(light, lerpf(0.8, 1.0, clampf(c.s * 3.0, 0.0, 1.0)))) # white would glare in here


## Whatever can't be reached from outside is solid.
static func _fill_inside(cells: Dictionary) -> void:
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for c: Vector3i in cells:
		low = Vector3i(mini(low.x, c.x), mini(low.y, c.y), mini(low.z, c.z))
		high = Vector3i(maxi(high.x, c.x), maxi(high.y, c.y), maxi(high.z, c.z))
	low -= Vector3i.ONE
	high += Vector3i.ONE
	var open := {low: true}
	var todo: Array[Vector3i] = [low]
	while not todo.is_empty():
		var at: Vector3i = todo.pop_back()
		for dir in Design.DIRECTIONS:
			var n := at + dir
			if n.x < low.x or n.y < low.y or n.z < low.z or n.x > high.x or n.y > high.y or n.z > high.z or open.has(n) or cells.has(n):
				continue
			open[n] = true
			todo.append(n)
	var inside := []
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			for z in range(low.z, high.z + 1):
				var c := Vector3i(x, y, z)
				if not open.has(c) and not cells.has(c):
					inside.append(c)
	if cells.size() + inside.size() < Design.MAX_CUBES: # hollow is fine too
		for c: Vector3i in inside:
			cells[c] = 3


# --- Pictures -------------------------------------------------------------------------------

## A picture of a thing, blown up like a cushion. It has to stand clear of what's behind it.
static func from_picture(picture: Image, name: String) -> Dictionary:
	var sums := _blown_up(picture, 46, WIDE, TALL, 7.0)
	var out := _finished(sums, name, []) if not sums.is_empty() else {}
	if not out.is_empty() and not (Services.pretend and VoxelPiece.skip_meshes): # in a check nobody sees it
		var k := FineSkin.TIMES
		var small := _blown_up(picture, 46 * k, WIDE * k, TALL * k, 7.0 * k, true)
		if not small.is_empty():
			_wears(out, small, k)
	return out


## pixels: how many of the picture's it looks at, along its longer side. room: how many cubes there are across and up. fat: half as deep at most.
static func _blown_up(picture: Image, pixels: int, room_x: int, room_y: int, fat: float, hollow := false) -> Dictionary:
	why_not = "I can't tell what's the thing and what's behind it."
	if picture == null or picture.get_width() < 24 or picture.get_height() < 24:
		return {}
	var small := picture.duplicate() as Image
	small.convert(Image.FORMAT_RGBA8)
	var shape := float(small.get_height()) / small.get_width()
	var h := pixels if shape >= 1.0 else maxi(roundi(pixels * shape), 12)
	var w := maxi(roundi(h / shape), 12)
	small.resize(w, h, Image.INTERPOLATE_TRILINEAR)
	# What's behind is whatever the edge is mostly made of.
	var edge: Array[Color] = []
	for x in w:
		edge.append_array([small.get_pixel(x, 0), small.get_pixel(x, h - 1)])
	for y in h:
		edge.append_array([small.get_pixel(0, y), small.get_pixel(w - 1, y)])
	var clear := edge.filter(func(c: Color) -> bool: return c.a < 0.4).size() > edge.size() / 2
	var behind := Pixels.six_of(edge)
	var counts := [0, 0, 0, 0, 0, 0]
	for c in edge:
		counts[Pixels._nearest(c, behind)] += 1
	var backs := range(6).filter(func(i: int) -> bool: return counts[i] > edge.size() * 0.16).map(func(i: int) -> Color: return behind[i])
	var there := {}
	for y in h:
		for x in w:
			var c := small.get_pixel(x, y)
			if (c.a > 0.5) if clear else backs.all(func(b: Color) -> bool: return Pixels._far(c, b) > 0.035):
				there[Vector2i(x, y)] = true
	there = _biggest_blob(there)
	var share := float(there.size()) / (w * h)
	var touching := 0
	for p: Vector2i in there:
		touching += int(p.x == 0 or p.y == 0 or p.x == w - 1 or p.y == h - 1)
	if share < 0.07 or share > 0.8 or touching > (w + h) * 0.5:
		return {}
	why_not = ""
	# How far each spot is from the edge says how thick it is there.
	var deep := {}
	var ring: Array = there.keys().filter(func(p: Vector2i) -> bool: return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d: Vector2i) -> bool: return not there.has(p + d)))
	for p: Vector2i in ring:
		deep[p] = 1.0
	var step := 1.0
	while not ring.is_empty():
		step += 1.0
		var next := []
		for p: Vector2i in ring:
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if there.has(p + d) and not deep.has(p + d):
					deep[p + d] = step
					next.append(p + d)
		ring = next
	var low := Vector2i.MAX
	var high := Vector2i.MIN
	for p: Vector2i in there:
		low = Vector2i(mini(low.x, p.x), mini(low.y, p.y))
		high = Vector2i(maxi(high.x, p.x), maxi(high.y, p.y))
	var size := high - low + Vector2i.ONE
	var by := maxf(float(size.x) / room_x, float(size.y) / room_y)
	var sums := {}
	var most := minf(step / by, fat)
	for y in range(0, ceili(size.y / by)):
		for x in range(0, ceili(size.x / by)):
			var p := low + Vector2i(int((x + 0.5) * by), int((y + 0.5) * by))
			if not there.has(p):
				continue
			var d := minf(deep[p] / by, most)
			var thick := roundi(sqrt(maxf(most * most - (most - d) * (most - d), 0.0)) * 0.8)
			var tint := small.get_pixel(p.x, p.y)
			tint.a = 1.0
			for z in range(-thick, thick + 1):
				if hollow and absi(z) < thick - 5 and d >= 4.0: # nobody ever sees that
					continue
				# Mirrored, because it is looked at from its front, which is -z.
				sums[Vector3i(int(size.x / by * 0.5) - x, int(size.y / by) - y, z)] = [tint, 1]
	return sums


static func _biggest_blob(there: Dictionary) -> Dictionary:
	var best := {}
	var seen := {}
	for p: Vector2i in there:
		if seen.has(p):
			continue
		var blob := {p: true}
		seen[p] = true
		var todo := [p]
		while not todo.is_empty():
			var at: Vector2i = todo.pop_back()
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if there.has(at + d) and not seen.has(at + d):
					seen[at + d] = true
					blob[at + d] = true
					todo.append(at + d)
		if blob.size() > best.size():
			best = blob
	return best


## A picture as a wall one can feel: what's bright stands out.
static func relief_of(picture: Image, name: String) -> Dictionary:
	why_not = ""
	if picture == null or picture.get_width() < 24 or picture.get_height() < 24:
		why_not = "The picture was too small."
		return {}
	var small := picture.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	var shape := float(small.get_height()) / small.get_width()
	var w := WIDE if shape < 1.0 else maxi(int(24.0 / shape), 9)
	var h := clampi(roundi(w * shape), 9, 24)
	small.resize(w, h, Image.INTERPOLATE_TRILINEAR)
	var least := 1.0
	var most := 0.0
	for y in h:
		for x in w:
			var l := small.get_pixel(x, y).get_luminance()
			least = minf(least, l)
			most = maxf(most, l)
	if most - least < 0.12:
		why_not = "It was the same everywhere. There's nothing to feel."
		return {}
	var sums := {}
	for y in h:
		for x in w:
			var c := small.get_pixel(x, y)
			var out := roundi((c.get_luminance() - least) / (most - least) * 4.0)
			for z in range(-out, 3):
				sums[Vector3i((w - 1) / 2 - x, h - 1 - y, z)] = [c, 1]
	return _finished(sums, name, [])


# --- Land -----------------------------------------------------------------------------------

## heights: rows of metres above the sea, from north to south.
static func land_of(heights: Array, name: String) -> Dictionary:
	why_not = ""
	var least := INF
	var most := -INF
	for row: PackedFloat32Array in heights:
		for v in row:
			least = minf(least, v)
			most = maxf(most, v)
	if not is_finite(least) or most - least < 3.0:
		why_not = "It's completely flat there."
		return {}
	var n := heights.size()
	var side := 25
	var sums := {}
	var cells := {}
	var tall := clampf(4.0 + (most - least) / 160.0, 4.0, 15.0)
	for x in side:
		for z in side:
			# Averaged over its square.
			var sum := 0.0
			var count := 0
			for i in range(int(float(x) * n / side), maxi(int(float(x + 1) * n / side), int(float(x) * n / side) + 1)):
				for k in range(int(float(z) * n / side), maxi(int(float(z + 1) * n / side), int(float(z) * n / side) + 1)):
					sum += heights[k][i]
					count += 1
			var high := sum / count
			var up := roundi((high - least) / (most - least) * tall)
			for y in up + 1:
				# Sea, shore, green, brown, rock, snow.
				var level := (high - maxf(least, 0.0)) / maxf(most - maxf(least, 0.0), 1.0)
				var tone := 0 if high < 1.0 else (1 if level < 0.06 else (2 if level < 0.42 else (3 if level < 0.7 else (4 if level < 0.88 or most < 1200.0 else 5))))
				cells[Vector3i(x - side / 2, y, z - side / 2)] = tone if y == up else (3 if y > 0 else 4)
			sums[Vector2i(x, z)] = high
	return Design.settled(cells, name, ["4a7cc8", "e2cf9a", "6f9f5e", "8a6a4c", "7c7a86", "ece8f0"])


## One of the free height pictures: metres = red * 256 + green + blue / 256 - 32768.
static func heights_from(picture: Image, middle: Vector2, wide: int) -> Array:
	var out := []
	if picture == null or picture.get_width() != 256 or picture.get_height() != 256:
		return out
	var left := clampi(int(middle.x) - wide / 2, 0, 256 - wide)
	var top := clampi(int(middle.y) - wide / 2, 0, 256 - wide)
	for y in wide:
		var row := PackedFloat32Array()
		for x in wide:
			var c := picture.get_pixel(left + x, top + y)
			row.append(c.r8 * 256.0 + c.g8 + c.b8 / 256.0 - 32768.0)
		out.append(row)
	return out


## Which of those pictures shows a place, and where on it: [address, pixel].
static func land_tile(latitude: float, longitude: float, zoom := 10) -> Array:
	latitude = clampf(latitude, -84.0, 84.0)
	var n := pow(2.0, zoom)
	var x := (longitude + 180.0) / 360.0 * n
	var r := deg_to_rad(latitude)
	var y := (1.0 - log(tan(r) + 1.0 / cos(r)) / PI) * 0.5 * n
	return ["https://s3.amazonaws.com/elevation-tiles-prod/terrarium/%d/%d/%d.png" % [zoom, int(x), int(y)], Vector2(fposmod(x, 1.0), fposmod(y, 1.0)) * 256.0]
