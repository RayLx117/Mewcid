class_name ShapeFiles
extends RefCounted
## 3D models don't always come as one file. Often it's a box with a lot in it: the shape here, its colors there, and the pictures that go
## on it in a folder. This opens such boxes, finds the shape somebody meant in them, and puts together what belongs together.
## What it understands: zip files, glTF with its parts beside it, OBJ with its materials, Collada and FBX. Besides those, whatever
## shape_reader.gd can read. Everything is only read here, nothing in a box ever gets run or written to a disk.
##
## A parcel: many files as one, so that they can be kept and passed on like any other file. "MEWP", then [which one it is, {path: bytes},
## which way is up].

const MARK := "MEWP"
const KINDS := {"glb": 0.0, "gltf": 0.1, "obj": 0.3, "fbx": 0.4, "dae": 0.5, "stl": 0.8} # the best first
const WITH_IT := ["mtl", "bin", "png", "jpg", "jpeg", "webp"]
const MOST_FILES := 6000
const ONE := 64 * 1024 * 1024       # bytes, once it is unpacked
const ALL := 128 * 1024 * 1024
const NODES := 4000
const PICTURES := 24

var names := PackedStringArray()
var up := "y"
var main := ""
var _bytes := {}                    # path -> what is in it
var _packed := {}                   # path -> [where, how, bytes packed, bytes unpacked, check]
var _zip := PackedByteArray()
var _sum := 0


static func is_box(bytes: PackedByteArray) -> bool:
	return bytes.size() > 30 and (bytes.slice(0, 4).get_string_from_ascii() == MARK or bytes.decode_u32(0) == 0x04034B50)


static func parcel(which: String, files: Dictionary, upward := "y") -> PackedByteArray:
	return MARK.to_ascii_buffer() + var_to_bytes([which, files, upward])


## words: what somebody looks for. A box can hold a hundred things, a castle and all its towers.
static func opened(bytes: PackedByteArray, words := []) -> ShapeFiles:
	var box := ShapeFiles.new()
	if bytes.size() > 4 and bytes.slice(0, 4).get_string_from_ascii() == MARK:
		var said: Variant = bytes_to_var(bytes.slice(4))
		if not said is Array or said.size() != 3 or not said[1] is Dictionary:
			return null
		for path: Variant in said[1]:
			if path is String and said[1][path] is PackedByteArray:
				box._bytes[path] = said[1][path]
				box.names.append(path)
		box.main = str(said[0])
		box.up = str(said[2])
	elif not box._read_list(bytes):
		return null
	if not box.names.has(box.main):
		box.main = box.best(words)
	return box if box.main != "" else null


## The list of what's in a zip stands at its end.
func _read_list(bytes: PackedByteArray) -> bool:
	var at := bytes.size() - 22
	while at >= 0 and at > bytes.size() - 66000 and bytes.decode_u32(at) != 0x06054B50:
		at -= 1
	if at < 0 or bytes.decode_u32(at) != 0x06054B50:
		return false
	var many := mini(bytes.decode_u16(at + 10), MOST_FILES)
	at = bytes.decode_u32(at + 16)
	_zip = bytes
	for i in many:
		if at + 46 > bytes.size() or bytes.decode_u32(at) != 0x02014B50:
			break
		var long := bytes.decode_u16(at + 28)
		var name := bytes.slice(at + 46, at + 46 + long).get_string_from_utf8().replace("\\", "/")
		var size := bytes.decode_u32(at + 24)
		if name != "" and not name.ends_with("/") and not name.contains("__MACOSX") and size <= ONE:
			_packed[name] = [bytes.decode_u32(at + 42), bytes.decode_u16(at + 10), bytes.decode_u32(at + 20), size, bytes.decode_u32(at + 16)]
			names.append(name)
		at += 46 + long + bytes.decode_u16(at + 30) + bytes.decode_u16(at + 32)
	return not names.is_empty()


## What is in one of them, or nothing.
func bring(path: String) -> PackedByteArray:
	if _bytes.has(path):
		return _bytes[path]
	if not _packed.has(path):
		return PackedByteArray()
	var row: Array = _packed[path]
	_sum += int(row[3])
	if _sum > ALL or row[0] + 30 > _zip.size() or _zip.decode_u32(row[0]) != 0x04034B50:
		return PackedByteArray()
	var from: int = row[0] + 30 + _zip.decode_u16(row[0] + 26) + _zip.decode_u16(row[0] + 28)
	if from + row[2] > _zip.size():
		return PackedByteArray()
	var raw := _zip.slice(from, from + row[2])
	if row[1] == 8: # as gzip has it, only that has something before and after
		var wrap := PackedByteArray([31, 139, 8, 0, 0, 0, 0, 0, 0, 255])
		wrap.append_array(raw)
		var tail := PackedByteArray()
		tail.resize(8)
		tail.encode_u32(0, row[4])
		tail.encode_u32(4, row[3])
		wrap.append_array(tail)
		raw = wrap.decompress(row[3], FileAccess.COMPRESSION_GZIP) if row[3] > 0 else PackedByteArray()
	elif row[1] != 0:
		raw = PackedByteArray()
	_bytes[path] = raw
	return raw


## A file that another one speaks of, wherever it lies really. "" if it isn't there.
func beside(path: String, said: String) -> String:
	said = said.uri_decode().replace("\\", "/").trim_prefix("file://").strip_edges()
	var near := path.get_base_dir().path_join(said).simplify_path()
	if names.has(near):
		return near
	var last := said.get_file().to_lower()
	for name in names:
		if name.get_file().to_lower() == last:
			return name
	return ""


## The shape in it: the one that is called like what one looks for, and then the biggest.
func best(words := []) -> String:
	var top := ""
	var least := INF
	for name in names:
		var kind := name.get_extension().to_lower()
		if not KINDS.has(kind):
			continue
		var off: float = KINDS[kind]
		var its := ModelShelf.words_of(name.get_file().get_basename().replace("_", " ").replace("-", " "))
		if its.any(func(w: String) -> bool: return w.begins_with("col") and w.length() < 5 or w in ["collision", "collider", "hitbox", "lod1", "lod2", "lod3"]):
			off += 9.0
		if not words.is_empty():
			var hits := words.filter(func(w: String) -> bool: return its.has(w)).size()
			off -= 4.0 * hits / words.size() - 0.2 * maxi(its.size() - hits, 0)
		var size: int = _packed[name][3] if _packed.has(name) else _bytes[name].size()
		off -= log(maxf(size, 1.0)) * 0.12
		if off < least:
			least = off
			top = name
	return top


## As ShapeReader.triangles_of gives it.
func triangles() -> Dictionary:
	var bytes := bring(main)
	var out := {}
	match main.get_extension().to_lower():
		"gltf": out = _gltf(bytes)
		"obj": out = _obj(bytes.get_string_from_utf8())
		"dae": out = _collada(bytes)
		"fbx": out = _fbx(bytes)
		"glb": out = _gltf(bytes)
		_: out = ShapeReader.triangles_of(bytes) if not is_box(bytes) else {}
	if up == "z" and not out.is_empty() and not main.get_extension().to_lower() in ["dae", "stl"]: # those say so themselves
		out.points = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO) * (out.points as PackedVector3Array)
	return out


# --- glTF, with its parts beside it -------------------------------------------------------------

func _gltf(bytes: PackedByteArray) -> Dictionary:
	var plan: Variant = Services.parse(said_in("it.gltf" if main.get_extension().to_lower() != "glb" else main, bytes))
	if not plan is Dictionary:
		return {}
	var own := PackedByteArray() # what a glb brings along itself
	if bytes.size() > 20 and bytes.decode_u32(0) == 0x46546C67 and 28 + bytes.decode_u32(12) <= bytes.size():
		own = bytes.slice(28 + bytes.decode_u32(12), 28 + bytes.decode_u32(12) + bytes.decode_u32(20 + bytes.decode_u32(12)))
	var data := PackedByteArray()
	var begins := []
	for b: Dictionary in ShapeReader._all(plan, "buffers"):
		begins.append(data.size())
		data.append_array(_said(b.uri) if b.has("uri") else own)
		while data.size() % 4 != 0:
			data.append(0)
	var views := ShapeReader._all(plan, "bufferViews")
	for v: Dictionary in views:
		var which := int(ShapeReader._n(v.get("buffer"), 0))
		v.byteOffset = ShapeReader._n(v.get("byteOffset"), 0) + (begins[which] if which >= 0 and which < begins.size() else data.size())
	for i: Dictionary in ShapeReader._all(plan, "images"):
		if i.get("uri") is String:
			var picture := _said(i.uri)
			if not picture.is_empty() and data.size() + picture.size() < ALL:
				i.bufferView = float(views.size()) # as it is after reading it from text
				views.append({"byteOffset": float(data.size()), "byteLength": float(picture.size())})
				data.append_array(picture)
	plan.bufferViews = views
	return ShapeReader._scene(plan, data)


## What a shape says about itself in words, the other files it needs among them.
static func said_in(path: String, bytes: PackedByteArray) -> String:
	match path.get_extension().to_lower():
		"obj", "dae", "gltf", "mtl":
			return bytes.get_string_from_utf8()
		"glb":
			if bytes.size() > 20 and bytes.decode_u32(0) == 0x46546C67:
				return bytes.slice(20, mini(20 + bytes.decode_u32(12), bytes.size())).get_string_from_utf8()
	return ""


func _said(uri: Variant) -> PackedByteArray:
	if not uri is String:
		return PackedByteArray()
	if uri.begins_with("data:"):
		return Marshalls.base64_to_raw(uri.get_slice("base64,", 1)) if uri.contains("base64,") else PackedByteArray()
	return bring(beside(main, uri))


# --- One heap of triangles ----------------------------------------------------------------------

static func _heap() -> Dictionary:
	return {"points": PackedVector3Array(), "colors": PackedColorArray(), "spots": PackedVector2Array(), "which": PackedInt32Array(), "looks": [], "begins": PackedInt32Array()}


func _picture_look(said: String, had: Dictionary, out: Dictionary) -> int:
	var path := beside(main, said)
	if path == "":
		return -1
	if not had.has(path):
		had[path] = -1
		var picture := ShapeReader.picture_from(bring(path)) if had.size() <= PICTURES else null
		if picture:
			picture.resize(mini(picture.get_width(), 128), mini(picture.get_height(), 128), Image.INTERPOLATE_TRILINEAR)
			had[path] = out.looks.size()
			out.looks.append({"picture": picture, "holes": false})
	return had[path]


# --- OBJ, with its materials --------------------------------------------------------------------

func _obj(text: String) -> Dictionary:
	var out := _heap()
	var had := {}
	var stuff := {}
	var points := PackedVector3Array()
	var tints := PackedColorArray()
	var spots := PackedVector2Array()
	var now := {"color": Color(0, 0, 0, 0), "look": -1}
	var skip := maxi(ceili(text.count("\nf ") / float(ShapeReader.MOST_TRIANGLES)), 1)
	var face := 0
	for line in text.replace("\r", "").split("\n", false):
		var p := line.strip_edges().split(" ", false)
		if p.size() < 2:
			continue
		match p[0]:
			"v":
				if p.size() >= 4 and points.size() < ShapeReader.MOST_POINTS:
					points.append(Vector3(float(p[1]), float(p[2]), float(p[3])))
					if p.size() >= 7:
						tints.append(Color(float(p[4]), float(p[5]), float(p[6])))
			"vt":
				if spots.size() < ShapeReader.MOST_POINTS and p.size() >= 3:
					spots.append(Vector2(float(p[1]), 1.0 - float(p[2])))
			"mtllib":
				stuff.merge(_materials(bring(beside(main, line.strip_edges().substr(7))).get_string_from_utf8(), had, out))
			"usemtl":
				now = stuff.get(line.strip_edges().substr(7), {"color": Color(0.75, 0.75, 0.78), "look": -1})
			"o", "g":
				if out.points.size() > 0 and (out.begins.is_empty() or out.begins[-1] < out.points.size() / 3) and out.begins.size() < 200:
					out.begins.append(out.points.size() / 3)
			"f":
				face += 1
				if face % skip != 0 or out.points.size() >= ShapeReader.MOST_TRIANGLES * 4:
					continue
				var at := []
				for corner in p.slice(1, 33):
					var n := int(corner.get_slice("/", 0))
					var t := int(corner.get_slice("/", 1)) if corner.get_slice_count("/") > 1 else 0
					at.append([n - 1 if n > 0 else points.size() + n, t - 1 if t > 0 else (spots.size() + t if t < 0 else -1)])
				if at.any(func(a: Array) -> bool: return a[0] < 0 or a[0] >= points.size()):
					continue
				for i in range(1, at.size() - 1):
					var color: Color = now.color
					for c: Array in [at[0], at[i], at[i + 1]]:
						out.points.append(points[c[0]])
						out.spots.append(spots[c[1]] if c[1] >= 0 and c[1] < spots.size() else Vector2.ZERO)
					if color.a <= 0.0 and tints.size() == points.size():
						color = tints[at[0][0]]
					out.colors.append(color)
					out.which.append(now.look if at[0][1] >= 0 else -1)
	if out.points.size() > 0:
		out.begins.insert(0, 0)
	return out


func _materials(text: String, had: Dictionary, out: Dictionary) -> Dictionary:
	var all := {}
	var one := {}
	for line in text.replace("\r", "").split("\n", false):
		line = line.strip_edges()
		var p := line.split(" ", false)
		if p.size() < 2:
			continue
		match p[0].to_lower():
			"newmtl":
				one = {"color": Color(0.75, 0.75, 0.78), "look": -1}
				all[line.substr(7)] = one
			"kd":
				if not one.is_empty() and p.size() >= 4 and one.look < 0:
					one.color = Color(float(p[1]), float(p[2]), float(p[3]))
			"map_kd":
				if not one.is_empty():
					one.look = _picture_look(line.substr(7), had, out)
					if one.look < 0:
						one.look = _picture_look(p[-1], had, out)
					if one.look >= 0:
						one.color = Color.WHITE
	return all


# --- Collada ------------------------------------------------------------------------------------

## The file as a tree: [name, {what it says about itself}, [what is in it], text]
static func _tree(bytes: PackedByteArray) -> Array:
	var x := XMLParser.new()
	if x.open_buffer(bytes) != OK:
		return []
	var top := ["", {}, [], ""]
	var row := [top]
	var many := 0
	while x.read() == OK and many < 200000:
		match x.get_node_type():
			XMLParser.NODE_ELEMENT:
				many += 1
				var one := [x.get_node_name(), {}, [], ""]
				for i in x.get_attribute_count():
					one[1][x.get_attribute_name(i)] = x.get_attribute_value(i)
				row[-1][2].append(one)
				if not x.is_empty() and row.size() < 60:
					row.append(one)
			XMLParser.NODE_TEXT:
				row[-1][3] += x.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				if row.size() > 1:
					row.pop_back()
	return top


static func _in(node: Array, name: String) -> Array:
	return node[2].filter(func(n: Array) -> bool: return n[0] == name) if node.size() == 4 else []


static func _first(node: Array, way: String) -> Array:
	for name in way.split("/"):
		var all := _in(node, name)
		if all.is_empty():
			return []
		node = all[0]
	return node


## However deep it lies.
static func _any(node: Array, name: String) -> Array:
	for n: Array in node[2]:
		if n[0] == name:
			return n
		var deeper := _any(n, name)
		if not deeper.is_empty():
			return deeper
	return []


static func _floats(node: Array) -> PackedFloat64Array:
	return node[3].replace("\n", " ").replace("\t", " ").replace("\r", " ").split_floats(" ", false) if node.size() == 4 else PackedFloat64Array()


func _collada(bytes: PackedByteArray) -> Dictionary:
	var top := _tree(bytes)
	var all := _first(top, "COLLADA") if not top.is_empty() else []
	if all.is_empty():
		return {}
	var out := _heap()
	var had := {}
	var pictures := {}
	for i: Array in _in(_first(all, "library_images"), "image"):
		var from := _any(i, "ref") # the newer way
		pictures[i[1].get("id", "")] = from[3] if not from.is_empty() else _first(i, "init_from")[3] if not _first(i, "init_from").is_empty() else ""
	var effects := {}
	for e: Array in _in(_first(all, "library_effects"), "effect"):
		var look := {"color": Color(0.75, 0.75, 0.78), "look": -1}
		var diffuse := _any(e, "diffuse")
		if not diffuse.is_empty():
			var c := _floats(_first(diffuse, "color"))
			if c.size() >= 3:
				look.color = Color(c[0], c[1], c[2])
			var texture := _first(diffuse, "texture")
			if not texture.is_empty():
				look.look = _picture_look(_picture_of(e, texture[1].get("texture", ""), pictures), had, out)
				if look.look >= 0:
					look.color = Color.WHITE
		effects[e[1].get("id", "")] = look
	var stuff := {}
	for m: Array in _in(_first(all, "library_materials"), "material"):
		stuff[m[1].get("id", "")] = effects.get(_first(m, "instance_effect")[1].get("url", "").trim_prefix("#") if not _first(m, "instance_effect").is_empty() else "", {})
	var shapes := {}
	for g: Array in _in(_first(all, "library_geometries"), "geometry"):
		shapes[g[1].get("id", "")] = _pieces(_first(g, "mesh"))
	for c: Array in _in(_first(all, "library_controllers"), "controller"): # something with bones. It stands the way it was made
		var skin := _first(c, "skin")
		if not skin.is_empty():
			shapes[c[1].get("id", "")] = shapes.get(skin[1].get("source", "").trim_prefix("#"), [])
	var library := {}
	for n: Array in _in(_first(all, "library_nodes"), "node"):
		library[n[1].get("id", "")] = n
	var upright := Transform3D.IDENTITY
	var says := _first(all, "asset/up_axis")
	var axis: String = says[3].strip_edges() if not says.is_empty() else "Y_UP"
	if axis == "Z_UP":
		upright.basis = Basis(Vector3.RIGHT, -PI * 0.5)
	elif axis == "X_UP":
		upright.basis = Basis(Vector3.BACK, PI * 0.5)
	var scene := _first(all, "library_visual_scenes/visual_scene")
	var seen := [0]
	for n: Array in _in(scene, "node"):
		_place(n, upright, shapes, stuff, library, out, seen, 0)
	if out.points.is_empty(): # nobody put anything anywhere
		for id: String in shapes:
			_lay(shapes[id], upright, {}, stuff, out)
	return out


static func _picture_of(effect: Array, name: String, pictures: Dictionary) -> String:
	for turn in 3: # from the sampler to its surface to the picture
		if pictures.has(name):
			return pictures[name]
		var next := ""
		for p: Array in _in(_first(effect, "profile_COMMON"), "newparam"):
			if p[1].get("sid", "") == name:
				for way: String in ["sampler2D/source", "surface/init_from", "sampler2D/instance_image"]:
					var found := _first(p, way)
					if not found.is_empty():
						next = found[3].strip_edges() if found[3].strip_edges() != "" else found[1].get("url", "").trim_prefix("#")
		if next == "":
			return name
		name = next
	return pictures.get(name, name)


## The triangles of one shape: [[points, spots or none, name of its material], ...]
static func _pieces(mesh: Array) -> Array:
	var made := []
	if mesh.is_empty():
		return made
	var columns := {}
	for s: Array in _in(mesh, "source"):
		var a := _any(s, "accessor")
		columns[s[1].get("id", "")] = [_floats(_first(s, "float_array")), maxi(int(a[1].get("stride", "3")), 1) if not a.is_empty() else 3, int(a[1].get("offset", "0")) if not a.is_empty() else 0]
	var corners := {}
	for v: Array in _in(mesh, "vertices"):
		for i: Array in _in(v, "input"):
			if i[1].get("semantic", "") == "POSITION":
				corners[v[1].get("id", "")] = i[1].get("source", "").trim_prefix("#")
	for kind: String in ["triangles", "polylist", "polygons"]:
		for t: Array in _in(mesh, kind):
			var where := []
			var spot := []
			var wide := 1
			var at := [0, 0]
			for i: Array in _in(t, "input"):
				var from: String = i[1].get("source", "").trim_prefix("#")
				var off := int(i[1].get("offset", "0"))
				wide = maxi(wide, off + 1)
				match i[1].get("semantic", ""):
					"VERTEX":
						where = columns.get(corners.get(from, from), [])
						at[0] = off
					"TEXCOORD":
						if spot.is_empty():
							spot = columns.get(from, [])
							at[1] = off
			if where.is_empty() or wide > 16:
				continue
			var order := PackedInt32Array()
			var rows := PackedInt32Array()
			for p: Array in _in(t, "p"):
				var few := PackedInt32Array(Array(p[3].replace("\n", " ").replace("\t", " ").replace("\r", " ").split(" ", false)).map(func(n: String) -> int: return int(n)))
				if kind == "polygons":
					rows.append(few.size() / wide)
				order.append_array(few)
			if kind == "polylist":
				for n in _floats(_first(t, "vcount")):
					rows.append(int(n))
			elif kind == "triangles":
				rows.resize(order.size() / wide / 3)
				rows.fill(3)
			var skip := maxi(ceili(rows.size() / float(ShapeReader.MOST_TRIANGLES)), 1)
			var points := PackedVector3Array()
			var spots := PackedVector2Array()
			var from := 0
			for r in rows.size():
				var n := rows[r]
				if n >= 3 and n < 64 and r % skip == 0 and (from + n) * wide <= order.size():
					for k in range(1, n - 1):
						for c: int in [0, k, k + 1]:
							points.append(_three(where, order[(from + c) * wide + at[0]]))
							if not spot.is_empty():
								spots.append(_two(spot, order[(from + c) * wide + at[1]]))
				from += n
			made.append([points, spots, t[1].get("material", "")])
	return made


static func _three(column: Array, n: int) -> Vector3:
	var from: int = column[2] + n * column[1]
	return Vector3(column[0][from], column[0][from + 1], column[0][from + 2]) if n >= 0 and column[1] >= 3 and from + 2 < column[0].size() else Vector3(NAN, NAN, NAN)


static func _two(column: Array, n: int) -> Vector2:
	var from: int = column[2] + n * column[1]
	return Vector2(column[0][from], 1.0 - column[0][from + 1]) if n >= 0 and column[1] >= 2 and from + 1 < column[0].size() else Vector2.ZERO


static func _place(n: Array, over: Transform3D, shapes: Dictionary, stuff: Dictionary, library: Dictionary, out: Dictionary, seen: Array, deep: int) -> void:
	seen[0] += 1
	if deep > 40 or seen[0] > NODES:
		return
	var here := over
	for step: Array in n[2]:
		var f := _floats(step) if step[0] in ["matrix", "translate", "rotate", "scale"] else PackedFloat64Array()
		match step[0]:
			"matrix":
				if f.size() == 16:
					here *= Transform3D(Basis(Vector3(f[0], f[4], f[8]), Vector3(f[1], f[5], f[9]), Vector3(f[2], f[6], f[10])), Vector3(f[3], f[7], f[11]))
			"translate":
				if f.size() == 3:
					here *= Transform3D(Basis(), Vector3(f[0], f[1], f[2]))
			"rotate":
				if f.size() == 4 and Vector3(f[0], f[1], f[2]).length() > 0.001:
					here *= Transform3D(Basis(Vector3(f[0], f[1], f[2]).normalized(), deg_to_rad(f[3])), Vector3.ZERO)
			"scale":
				if f.size() == 3:
					here *= Transform3D(Basis.from_scale(Vector3(f[0], f[1], f[2])), Vector3.ZERO)
	for kind: String in ["instance_geometry", "instance_controller"]:
		for i: Array in _in(n, kind):
			var bound := {}
			var common := _first(i, "bind_material/technique_common")
			for m: Array in _in(common, "instance_material"):
				bound[m[1].get("symbol", "")] = m[1].get("target", "").trim_prefix("#")
			_lay(shapes.get(i[1].get("url", "").trim_prefix("#"), []), here, bound, stuff, out)
	for i: Array in _in(n, "instance_node"):
		var other: Array = library.get(i[1].get("url", "").trim_prefix("#"), [])
		if not other.is_empty():
			_place(other, here, shapes, stuff, library, out, seen, deep + 1)
	for child: Array in _in(n, "node"):
		_place(child, here, shapes, stuff, library, out, seen, deep + 1)


static func _lay(pieces: Array, here: Transform3D, bound: Dictionary, stuff: Dictionary, out: Dictionary) -> void:
	for piece: Array in pieces:
		var points: PackedVector3Array = piece[0]
		if points.is_empty() or out.points.size() + points.size() > ShapeReader.MOST_TRIANGLES * 9:
			continue
		var look: Dictionary = stuff.get(bound.get(piece[2], piece[2]), {})
		out.begins.append(out.points.size() / 3)
		out.points.append_array(here * points)
		var spots: PackedVector2Array = piece[1]
		var has := spots.size() == points.size()
		if not has:
			spots = PackedVector2Array()
			spots.resize(points.size())
		out.spots.append_array(spots)
		var tints := PackedColorArray()
		tints.resize(points.size() / 3)
		tints.fill(look.get("color", Color(0.75, 0.75, 0.78)))
		out.colors.append_array(tints)
		var which := PackedInt32Array()
		which.resize(points.size() / 3)
		which.fill(look.get("look", -1) if has else -1)
		out.which.append_array(which)


# --- FBX ----------------------------------------------------------------------------------------

func _fbx(bytes: PackedByteArray) -> Dictionary:
	var state := FBXState.new()
	if FBXDocument.new().append_from_buffer(bytes, "", state) != OK:
		return {}
	var out := _heap()
	var had := {}
	var nodes := state.get_nodes()
	var meshes := state.get_meshes()
	for i in mini(nodes.size(), NODES):
		var node: GLTFNode = nodes[i]
		if node.mesh < 0 or node.mesh >= meshes.size() or meshes[node.mesh].mesh == null:
			continue
		var here := node.xform
		var over := node.parent
		var deep := 0
		while over >= 0 and over < nodes.size() and deep < 60:
			here = nodes[over].xform * here
			over = nodes[over].parent
			deep += 1
		var mesh: ImporterMesh = meshes[node.mesh].mesh
		for s in mesh.get_surface_count():
			if mesh.get_surface_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var a := mesh.get_surface_arrays(s)
			var from: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var spots: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var order: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(from.size()))
			var look := {"color": Color(0.75, 0.75, 0.78), "look": -1}
			var m := mesh.get_surface_material(s) as BaseMaterial3D
			if m:
				look.color = m.albedo_color
				look.color.a = 1.0
				if m.albedo_texture and spots.size() == from.size():
					if not had.has(m.albedo_texture) and had.size() < PICTURES:
						had[m.albedo_texture] = -1
						var picture := m.albedo_texture.get_image()
						if picture and not picture.is_empty() and (not picture.is_compressed() or picture.decompress() == OK):
							picture.convert(Image.FORMAT_RGBA8)
							picture.resize(mini(picture.get_width(), 128), mini(picture.get_height(), 128), Image.INTERPOLATE_TRILINEAR)
							had[m.albedo_texture] = out.looks.size()
							out.looks.append({"picture": picture, "holes": false})
					look.look = had.get(m.albedo_texture, -1)
				elif m.albedo_texture == null:
					for name in names: # it lies beside it, under another name than it was told
						if m.resource_name != "" and name.get_extension().to_lower() in ["png", "jpg", "jpeg"] and name.get_file().to_lower().begins_with(m.resource_name.to_lower()):
							look.look = _picture_look(name, had, out)
							break
			var points := PackedVector3Array()
			var its := PackedVector2Array()
			var skip := maxi(ceili(order.size() / 3.0 / ShapeReader.MOST_TRIANGLES), 1)
			for t in range(0, order.size() - 2, 3 * skip):
				for k in [0, 2, 1]:
					var n := order[t + k]
					points.append(from[n] if n < from.size() else Vector3(NAN, NAN, NAN))
					if n < spots.size():
						its.append(spots[n])
			_lay([[points, its, "it"]], here, {}, {"it": look}, out)
	return out
