class_name FineSkin
extends RefCounted
## What a thing made of cubes looks like from outside, in cubes that are a lot smaller. The big cubes stay what the thing is: what gets
## carried, placed, counted, walked around and thought about. Its skin is what one sees: the same 3D model, cut a second time, very finely.
## If there is no model, the big cubes get rounded off instead.
##
## A skin belongs to its big cubes, word for word, so whoever has those finds it (see key_of). It wears the thing's own six colors, each a bit
## darker or lighter, so a thing that is painted anew stays painted.
##
## {"k": small cubes along a big one, "x", "z": where its corner is, "bytes": five for each cube one can see: x, y, z, tone, which sides}
## tone: four for each color. sides: a bit for each of Design.DIRECTIONS.

const TIMES := 5                # small cubes along a big one, cut from a model
const ROUND := 3                # and if there are only the big ones
const LEVELS := [-0.17, -0.055, 0.05, 0.16]
const NEAR := 24.0              # metres. From further away nobody can tell
const KEEPS := 80               # skins that nobody wears yet
const FILES := 1500             # on the disk
const LONG := 244               # small cubes along the longest side of something huge

static var _fresh := {}         # key -> skin, cut just now
static var _none := {}          # key -> true: there is no file
static var _meshes := {}        # key and colors -> WeakRef of the mesh
static var _lock := Mutex.new()
static var _busy := 0
static var _rests := false      # there's no world open right now
static var _todo: Array[Callable] = []
static var _asked := {}         # models that were fetched once more in this session
static var _later := {}         # key -> how to cut it, as soon as somebody wants to see it


static func key_of(recipe: Dictionary) -> String:
	if recipe.get("cubes") is String:
		return recipe.cubes.md5_text()
	return JSON.stringify([recipe.get("parts"), recipe.get("loose")]).md5_text()


# --- Cutting --------------------------------------------------------------------------------------------

## cells: small cube -> color, from the same model as the big ones. low: the lowest row. big: the big cubes as they stand now. six: its colors.
static func cut(cells: Dictionary, k: int, big: Dictionary, six: Array) -> Dictionary:
	if cells.is_empty() or big.is_empty():
		return {}
	var lowest := 9999
	for c: Vector3i in cells:
		lowest = mini(lowest, c.y)
	var tinted: bool = cells.values()[0].a > 0.0
	var tones := {}
	var paints: Array[Color] = []
	paints.assign(six.map(func(c: Variant) -> Color: return Color(str(c))))
	var known := {}
	var under := {}
	var least := 9999
	for c: Vector3i in big:
		least = mini(least, c.y)
	for c: Vector3i in cells:
		var at := Vector3i(c.x, c.y - lowest, c.z)
		var home := Vector3i(roundi(float(at.x) / k), at.y / k + least, roundi(float(at.z) / k))
		under[home] = true
		if not tinted:
			tones[at] = clampi(int(big.get(home, big.get(home + Vector3i.DOWN, 0))), 0, 5) * 4 + 1
			continue
		var mine: Color = cells[c]
		var sum := mine * 2.0
		var much := 2.0
		for d in Design.DIRECTIONS: # a bit like what's around it, so there are surfaces and no speckles
			var there: Variant = cells.get(c + d)
			if there != null and absf(there.r - mine.r) + absf(there.g - mine.g) + absf(there.b - mine.b) < 0.3:
				sum += there
				much += 1.0
		var t := (Vector3(sum.r, sum.g, sum.b) / much * 31.0).round()
		if not known.has(t):
			known[t] = _tone(ShapeReader._brighter(Color(t.x / 31.0, t.y / 31.0, t.z / 31.0)), paints)
		tones[at] = known[t]
	var calm := {}
	for c: Vector3i in tones: # one alone takes after the others
		var mine: int = tones[c]
		var other := -1
		var alone := true
		for d in Design.DIRECTIONS:
			var there: int = tones.get(c + d, -1)
			if there == mine:
				alone = false
				break
			if there >= 0:
				other = there
		calm[c] = other if alone and other >= 0 else mine
	for c: Vector3i in big: # what somebody put under it so that it stands, or to hold it together
		if not under.has(c):
			var open := false
			for d in Design.DIRECTIONS:
				open = open or not big.has(c + d)
			if open and not _is_in_it(c, k, least, tones):
				for x in k:
					for y in k:
						for z in k:
							calm[Vector3i(c.x * k + x - k / 2, (c.y - least) * k + y, c.z * k + z - k / 2)] = clampi(int(big[c]), 0, 5) * 4 + 1
	return _shell(calm, k)


## The big cubes and the small ones don't end at the same spot: is there anything of it within that big one after all?
static func _is_in_it(c: Vector3i, k: int, least: int, tones: Dictionary) -> bool:
	for y in range(-(k / 2), k / 2 + 1):
		for x in range(-(k / 2) - 1, k / 2 + 2):
			for z in range(-(k / 2) - 1, k / 2 + 2):
				if tones.has(Vector3i(c.x * k + x, (c.y - least) * k + y, c.z * k + z)):
					return true
	return false


static func _tone(c: Color, paints: Array[Color]) -> int:
	var best := 0
	var least := INF
	for i in paints.size():
		var far := Pixels._far(c, paints[i])
		if far < least:
			least = far
			best = i
	var more := c.get_luminance() - paints[best].get_luminance()
	return best * 4 + (0 if more < -0.1 else 1 if more < 0.01 else 2 if more < 0.11 else 3)


## Something huge: nobody carries it in big cubes, so its small ones only need its colors. shape: what it looks like in fewer cubes, see
## ShapeReader.fine. cells: small cube -> color.
static func cut_huge(cells: Dictionary, shape: Dictionary) -> Dictionary:
	if cells.is_empty():
		return {}
	var paints: Array[Color] = []
	paints.assign(shape.colors.map(func(c: Variant) -> Color: return Color(str(c))))
	var tinted: bool = cells.values()[0].a > 0.0
	var tones := {}
	if tinted:
		var known := {}
		for c: Vector3i in cells:
			var mine: Color = cells[c]
			var t := (Vector3(mine.r, mine.g, mine.b) * 31.0).round()
			if not known.has(t):
				known[t] = _tone(ShapeReader._brighter(Color(t.x / 31.0, t.y / 31.0, t.z / 31.0)), paints)
			tones[c] = known[t]
	else: # it takes them from where the same spot is on the other one
		var low := Vector3i.MAX
		var top := Vector3i.MIN
		for c: Vector3i in cells:
			low = low.min(c)
			top = top.max(c)
		var from := Design.unpacked(shape.cubes, Monument.CUBES)
		var first := Vector3i.MAX
		for c: Vector3i in from:
			first = first.min(c)
		var by := Vector3(shape.size[0], shape.size[1], shape.size[2]) / Vector3(top - low + Vector3i.ONE)
		for c: Vector3i in cells:
			var home := first + Vector3i(((Vector3(c - low) + Vector3.ONE * 0.5) * by).floor())
			var color: int = from.get(home, -1)
			for d in Design.DIRECTIONS:
				if color >= 0:
					break
				color = from.get(home + d, -1)
			tones[c] = clampi(color, 0, 5) * 4 + 1
	return _shell(tones, 4)


## Every two cubes along are one.
static func halved(skin: Dictionary) -> Dictionary:
	if skin.is_empty():
		return {}
	var tones := {}
	var bytes: PackedByteArray = skin.bytes
	for i in range(0, bytes.size(), 5):
		tones[Vector3i(bytes[i] / 2, bytes[i + 1] / 2, bytes[i + 2] / 2)] = bytes[i + 3]
	return _shell(tones, 4)


## The same in fewer cubes: by of them where there was one. Whatever is most in a spot is what it becomes. half: where a big cube begins, so
## that the small ones still fill it, see mesh_for.
static func fewer(skin: Dictionary, by: float, half := false) -> Dictionary:
	if skin.is_empty() or by >= 0.999:
		return skin
	var from := Vector3.ONE * 0.5
	var k := maxi(roundi(skin.k * by), 1)
	if half:
		from += Vector3(skin.x + (skin.k - 1) * 0.5, 0, skin.z + (skin.k - 1) * 0.5)
	var votes := {}
	var bytes: PackedByteArray = skin.bytes
	for i in range(0, bytes.size(), 5):
		var c := Vector3i(((Vector3(bytes[i], bytes[i + 1], bytes[i + 2]) + from) * by).floor())
		var v := Vector4i(c.x, c.y, c.z, bytes[i + 3])
		votes[v] = votes.get(v, 0) + 1
	var tones := {}
	var most := {}
	for v: Vector4i in votes:
		var c := Vector3i(v.x, v.y, v.z)
		if votes[v] > most.get(c, 0):
			most[c] = votes[v]
			tones[c] = v.w
	var out := _shell(tones, 4)
	if half and not out.is_empty():
		out.k = k
		out.x -= (k - 1) * 0.5
		out.z -= (k - 1) * 0.5
		out.by = skin.get("by", 1.0)
	return out


## Only big cubes there are: their steps become curves.
static func rounded(big: Dictionary, K := ROUND) -> Dictionary:
	var least := 9999
	for c: Vector3i in big:
		least = mini(least, c.y)
	var out := {}
	for c: Vector3i in big:
		var open := false
		var near := PackedByteArray()
		near.resize(27)
		for i in 27:
			var there := big.has(c + Vector3i(i % 3 - 1, i / 3 % 3 - 1, i / 9 - 1)) or c.y + i / 3 % 3 - 1 < least # the ground holds it
			near[i] = int(there)
			open = open or not there
		if not open:
			continue
		var tone: int = clampi(int(big[c]), 0, 5) * 4 + 1
		for x in K:
			for y in K:
				for z in K:
					var p := (Vector3(x, y, z) + Vector3.ONE * 0.5) / K - Vector3.ONE * 0.5
					var full := 0.0
					for j in 8:
						var sx := int(signf(p.x)) if j & 1 else 0
						var sy := int(signf(p.y)) if j & 2 else 0
						var sz := int(signf(p.z)) if j & 4 else 0
						if near[sx + 1 + (sy + 1) * 3 + (sz + 1) * 9]:
							full += (absf(p.x) if j & 1 else 1.0 - absf(p.x)) * (absf(p.y) if j & 2 else 1.0 - absf(p.y)) * (absf(p.z) if j & 4 else 1.0 - absf(p.z))
					if full > 0.44:
						out[Vector3i(c.x * K + x - K / 2, (c.y - least) * K + y, c.z * K + z - K / 2)] = tone
	return _shell(out, K)


## Only what air from outside gets to, and which of its sides. Air goes through empty space in big steps, and in small ones where something is.
static func _shell(tones: Dictionary, k: int) -> Dictionary:
	if tones.is_empty():
		return {}
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for c: Vector3i in tones:
		low = low.min(c)
		high = high.max(c)
	if high.x - low.x > 250 or high.y - low.y > 250 or high.z - low.z > 250:
		return {}
	var from := low - Vector3i.ONE * k                    # one big step of air all around
	var n := Vector3i(((high - from) / k)) + Vector3i.ONE * 2
	var wide := n * k
	var small := PackedByteArray()                        # 0 nothing known, 1 air, 2 something
	small.resize(wide.x * wide.y * wide.z)
	var blocks := PackedByteArray()                       # the same in big steps
	blocks.resize(n.x * n.y * n.z)
	var slab := wide.x * wide.y
	for c: Vector3i in tones:
		var p := c - from
		small[p.x + wide.x * p.y + slab * p.z] = 2
		blocks[p.x / k + n.x * (p.y / k + n.y * (p.z / k))] = 2
	var steps := PackedInt32Array([1, -1, n.x, -n.x, n.x * n.y, -n.x * n.y])
	var todo := PackedInt32Array([0])
	blocks[0] = 1
	var seeds := PackedInt32Array()
	while not todo.is_empty():
		var at := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		var x := at % n.x
		var y := at / n.x % n.y
		var z := at / (n.x * n.y)
		for s in 6:
			if s == 0 and x == n.x - 1 or s == 1 and x == 0 or s == 2 and y == n.y - 1 or s == 3 and y == 0 or s == 4 and z == n.z - 1 or s == 5 and z == 0:
				continue
			var next := at + steps[s]
			if blocks[next] == 0:
				blocks[next] = 1
				todo.append(next)
			elif blocks[next] == 2: # in it goes on in small ones
				var d: Vector3i = Design.DIRECTIONS[s]
				var axis := s / 2
				var b := Vector3i(x, y, z) + d
				for u in k:
					for v in k:
						var q := b * k
						q[axis] += 0 if d[axis] > 0 else k - 1
						q[(axis + 1) % 3] += u
						q[(axis + 2) % 3] += v
						var i := q.x + wide.x * q.y + slab * q.z
						if small[i] == 0:
							small[i] = 1
							seeds.append(i)
	steps = PackedInt32Array([1, -1, wide.x, -wide.x, slab, -slab])
	while not seeds.is_empty():
		var at := seeds[seeds.size() - 1]
		seeds.resize(seeds.size() - 1)
		for s in 6:
			var next := at + steps[s]
			if small[next] == 0 and blocks[next % wide.x / k + n.x * (next / wide.x % wide.y / k + n.y * (next / slab / k))] == 2:
				small[next] = 1
				seeds.append(next)
	var bytes := PackedByteArray()
	for c: Vector3i in tones:
		var p := c - from
		var at := p.x + wide.x * p.y + slab * p.z
		var sides := 0
		for s in 6:
			var next := at + steps[s]
			if small[next] == 1 or small[next] == 0 and blocks[next % wide.x / k + n.x * (next / wide.x % wide.y / k + n.y * (next / slab / k))] == 1:
				sides |= 1 << s
		if sides:
			bytes.append_array([c.x - low.x, c.y - low.y, c.z - low.z, tones[c], sides])
	return {"k": k, "x": low.x, "z": low.z, "bytes": bytes}


# --- Keeping ----------------------------------------------------------------------------------------------

static func _path(key: String) -> String:
	return World.folder.path_join("skins").path_join(key + ".skin")


## Just cut. It is only written down if somebody really wears it.
static func remember(key: String, skin: Dictionary) -> void:
	if skin.is_empty():
		return
	_lock.lock()
	_fresh.erase(key)
	_fresh[key] = skin
	_none.erase(key)
	while _fresh.size() > KEEPS:
		_fresh.erase(_fresh.keys()[0])
	_lock.unlock()


## Its big cubes were made fewer, by so much. The skin stays.
static func also(key: String, was: String, by: float) -> void:
	_lock.lock()
	var skin: Dictionary = _fresh.get(was, {}).duplicate()
	_lock.unlock()
	skin.erase("kept")
	if not skin.is_empty():
		skin.by = skin.get("by", 1.0) * by
	remember(key, skin)


static func has(key: String) -> bool:
	_lock.lock()
	var there := _fresh.has(key)
	_lock.unlock()
	return there or FileAccess.file_exists(_path(key))


static func _find(key: String) -> Dictionary:
	_lock.lock()
	var skin: Dictionary = _fresh.get(key, {})
	var none := _none.has(key)
	_lock.unlock()
	if not skin.is_empty():
		if not skin.has("kept"):
			_keep(key, skin)
		return skin
	if none and not _later.has(key):
		return {}
	var f := FileAccess.open_compressed(_path(key), FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(_path(key)) else null
	if f:
		var out := {"k": f.get_8(), "by": clampf(f.get_float(), 0.2, 1.0), "x": f.get_32() - 1000, "z": f.get_32() - 1000}
		var many := f.get_32()
		if out.k in [2, 3, 4, 5, 6, 7] and absi(out.x) < 999 and absi(out.z) < 999 and many < 4000000 and many % 5 == 0:
			out.bytes = f.get_buffer(many)
			if out.bytes.size() == many and many > 0:
				return out
	_lock.lock()
	var how: Callable = _later.get(key, Callable())
	_later.erase(key)
	_lock.unlock()
	if how.is_valid():
		var cut_now: Dictionary = how.call()
		if not cut_now.is_empty():
			_keep(key, cut_now)
			remember(key, cut_now)
			return cut_now
	_lock.lock()
	_none[key] = true
	_lock.unlock()
	return {}


## For something huge, which takes a moment: it's cut when somebody wants to see it. how gives the skin, on the side.
static func later(key: String, how: Callable) -> void:
	_lock.lock()
	_later.erase(key)
	_later[key] = how
	_none.erase(key)
	while _later.size() > 8:
		_later.erase(_later.keys()[0])
	_lock.unlock()


## So that it's still there tomorrow, even if nobody has looked at it yet.
static func make_ready(key: String) -> void:
	if is_key(key) and not Services.pretend:
		_todo.append(func() -> Array: return [_find(key)])
		_todo.append(func(_it: Array) -> void: pass)
		_next()


static func is_key(key: Variant) -> bool:
	return key is String and key.length() == 32 and key.is_valid_hex_number()


static func _keep(key: String, skin: Dictionary) -> void:
	skin.kept = true
	var folder := World.folder.path_join("skins")
	DirAccess.make_dir_recursive_absolute(folder)
	var names := DirAccess.get_files_at(folder)
	if names.size() > FILES: # the ones nobody looked at for the longest time. They can be cut again
		var by_age := Array(names)
		by_age.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(folder.path_join(a)) < FileAccess.get_modified_time(folder.path_join(b)))
		for name: String in by_age.slice(0, FILES / 6):
			if name.ends_with(".skin"):
				DirAccess.remove_absolute(folder.path_join(name))
	var f := FileAccess.open_compressed(_path(key), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f:
		f.store_8(skin.k)
		f.store_float(skin.get("by", 1.0))
		f.store_32(skin.x + 1000)
		f.store_32(skin.z + 1000)
		f.store_32(skin.bytes.size())
		f.store_buffer(skin.bytes)


# --- Wearing ------------------------------------------------------------------------------------------------

## done gets an ArrayMesh, now or a bit later. in_order: every corner knows with which big cube it comes, for something that is being built.
static func mesh_for(design: Design, colors: Array[Color], in_order: bool, done: Callable) -> void:
	if design.key == "" or design.problem != "" or colors.is_empty():
		return
	var name := "%s %s %.4f %s %d" % [design.key, "".join(PackedStringArray(colors.map(func(c: Color) -> String: return c.to_html(false)))), design.cube, in_order, design.slice]
	var had: ArrayMesh = _meshes[name].get_ref() if _meshes.has(name) else null
	if had:
		done.call(had)
		return
	_todo.append(func() -> Array:
		var skin := _find(design.key)
		if skin.is_empty():
			skin = rounded(design.cells)
		if design.slice < TIMES:
			skin = fewer(skin, minf(float(design.slice) / skin.get("k", 1), 1.0), true)
		if skin.is_empty():
			return []
		var unit: float = design.cube / skin.k * skin.get("by", 1.0)
		var half: float = (skin.k - 1) * 0.5
		return arrays(skin, colors, unit, Vector3((skin.x + half) * unit - (design.low.x + design.size.x * 0.5) * design.cube, 0.0, (skin.z + half) * unit - (design.low.z + design.size.z * 0.5) * design.cube), design if in_order else null))
	_todo.append(_made.bind(name, done))
	_next()


## The same for something big that isn't carried around: one metre along its longest side, its middle at 0 and its foot on the ground.
## much: 1 or 2, how fine, or how many small cubes there are along its longest side. cubes: what it looks like in big ones, if nobody has its skin.
static func figure(key: String, colors: Array[Color], much: int, cubes: String, done: Callable) -> void:
	if colors.is_empty() or not is_key(key) and cubes == "":
		return
	var name := "%s %s %d" % [key if is_key(key) else cubes.md5_text(), "".join(PackedStringArray(colors.map(func(c: Color) -> String: return c.to_html(false)))), much]
	var had: ArrayMesh = _meshes[name].get_ref() if _meshes.has(name) else null
	if had:
		done.call(had)
		return
	_todo.append(func() -> Array:
		var skin := _find(key) if is_key(key) else {}
		if skin.is_empty() and cubes != "":
			var cells := Design.unpacked(cubes, Monument.CUBES)
			var box := AABB()
			for c: Vector3i in cells:
				box = AABB(c, Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand(c)
			skin = rounded(cells, ROUND if box.get_longest_axis_size() < 78.0 else 2)
		elif much < 2:
			skin = halved(skin)
		if much > 2 and not skin.is_empty():
			skin = fewer(skin, float(much) / long_of(skin))
		if skin.is_empty():
			return []
		var top := Vector3i.ZERO
		var bytes: PackedByteArray = skin.bytes
		for i in range(0, bytes.size(), 5):
			top = top.max(Vector3i(bytes[i], bytes[i + 1], bytes[i + 2]))
		var size := Vector3(top + Vector3i.ONE)
		var unit := 1.0 / size[size.max_axis_index()]
		return arrays(skin, colors, unit, Vector3(-size.x * 0.5, 0.0, -size.z * 0.5) * unit, null))
	_todo.append(_made.bind(name, done))
	_next()


static func long_of(skin: Dictionary) -> int:
	var top := 0
	var bytes: PackedByteArray = skin.bytes
	for i in range(0, bytes.size(), 5):
		top = maxi(top, maxi(bytes[i], maxi(bytes[i + 1], bytes[i + 2])))
	return top + 1


static func _made(made: Array, name: String, done: Callable) -> void:
	var mesh: ArrayMesh = _meshes[name].get_ref() if _meshes.has(name) else null
	if mesh == null and not made.is_empty():
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
		_meshes[name] = weakref(mesh)
		if _meshes.size() > 400:
			for old: String in _meshes.keys():
				if _meshes[old].get_ref() == null:
					_meshes.erase(old)
	if mesh and done.is_valid():
		done.call(mesh)


## When a world closes. Godot never comes to an end if it's told to quit while there is still work waiting for a free processor (4.8:
## the window is gone, the program stays), so whatever waits is done first. The rest is cut when the next world opens.
static func rest(on: bool) -> void:
	_rests = on
	if on:
		WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func() -> void: pass))
	else:
		_next()


## Two at a time, so there is always a processor left for the game.
static func _next() -> void:
	while _busy < 2 and not _todo.is_empty() and not _rests:
		_busy += 1
		var work: Callable = _todo.pop_front()
		var then: Callable = _todo.pop_front()
		WorkerThreadPool.add_task(func() -> void: _finish.bind(work.call(), then).call_deferred())


static func _finish(made: Array, then: Callable) -> void:
	_busy -= 1
	then.call(made)
	_next()


## Things from before there were skins: the model such a thing came from is fetched once more, one at a time, the nearest first.
static func look_again(world: World) -> void:
	if _busy > 0 or not _todo.is_empty() or _asked.has("now") or Services.pretend or VoxelPiece.skip_meshes or not world.web.on:
		return
	var eye := world.get_viewport().get_camera_3d()
	if eye == null:
		return
	var best := {}
	var near := NEAR
	for item: Dictionary in world.items:
		if item.type != "piece" or item.has("making") or not item.get("recipe") is Dictionary or not item.recipe.get("cubes") is String or not item.has("at"):
			continue
		var far := Vector2(eye.global_position.x, eye.global_position.z).distance_to(Vector2(item.at[0], item.at[1]))
		if far >= near or _asked.has(item.recipe.cubes.hash()):
			continue
		var from: String = Cards.scraps_of(item.recipe.get("name", "")).get("model", "")
		if from == "" or has(key_of(item.recipe)):
			_asked[item.recipe.cubes.hash()] = true
			continue
		near = far
		best = item
	if best.is_empty():
		return
	_asked[best.recipe.cubes.hash()] = true
	_asked.now = true
	var key := key_of(best.recipe)
	ModelShelf.bring(world, {"file": Cards.scraps_of(best.recipe.name).model}, best.recipe.name, func(recipe: Dictionary) -> void:
		_asked.erase("now")
		if recipe.is_empty() or not is_instance_valid(world):
			return
		Sculptor.form_of(recipe) # a very fine one was made simpler before it was remembered
		if not has(key):
			return
		_meshes.clear()
		for node in world.find_children("*", "VoxelPiece", true, false):
			if node.design.key == key:
				node.dress_again())


static func forget_all() -> void:
	_asked.clear()
	_todo.clear()
	_fresh.clear()
	_none.clear()
	_later.clear()
	_meshes.clear()


## The skin as a mesh. Neighbors that look the same become one piece.
## unit: metres of a small cube. off: where the skin's corner is. design: only if it has to know with which big cube each spot comes.
static func arrays(skin: Dictionary, colors: Array[Color], unit: float, off: Vector3, design: Design) -> Array:
	if skin.is_empty():
		return []
	var in_order := design != null
	var k: int = skin.k
	var less: float = skin.get("by", 1.0) / k
	var paints: PackedColorArray = []
	for i in 24:
		var c := colors[(i / 4) % colors.size()]
		var by: float = LEVELS[i % 4]
		paints.append(c.lightened(by) if by > 0.0 else c.darkened(-by))
	var bytes: PackedByteArray = skin.bytes
	var many := bytes.size() / 5
	var when := PackedInt32Array()
	if in_order:
		var places := {}
		for i in design.order.size():
			places[design.order[i]] = i
		var known := {}
		when.resize(many)
		for i in many:
			var home := Vector3i(roundi(float(bytes[i * 5] + skin.x) * less), floori(bytes[i * 5 + 1] * less) + design.low.y, roundi(float(bytes[i * 5 + 2] + skin.z) * less))
			if not known.has(home):
				known[home] = _when(home, places)
			when[i] = known[home]
	var verts: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var tints: PackedColorArray = []
	var spots: PackedVector2Array = []
	var indices: PackedInt32Array = []
	for s in 6:
		var axis := s / 2
		var ua := (axis + 1) % 3
		var va := (axis + 2) % 3
		var d := Vector3(Design.DIRECTIONS[s])
		var faces := {}
		for i in many:
			if bytes[i * 5 + 4] & (1 << s):
				faces[bytes[i * 5 + axis] << 16 | bytes[i * 5 + va] << 8 | bytes[i * 5 + ua]] = bytes[i * 5 + 3] | ((when[i] + 1) << 8 if in_order else 0)
		for f: int in faces.keys():
			var what: int = faces.get(f, -1)
			if what < 0:
				continue
			var long := 1
			while faces.get(f + long, -1) == what and (f & 255) + long < 256:
				long += 1
			while faces.get(f - 1, -1) == what and (f & 255) > 0:
				f -= 1
				long += 1
			var high := 1
			while true:
				var row := f + high * 256
				var same := true
				for i in long:
					if faces.get(row + i, -1) != what:
						same = false
						break
				if not same:
					break
				high += 1
			for y in high:
				for i in long:
					faces.erase(f + y * 256 + i)
			var a := Vector3.ZERO
			a[axis] = (f >> 16) + (1 if s % 2 == 0 else 0)
			a[ua] = f & 255
			a[va] = f >> 8 & 255
			var u := Vector3.ZERO
			u[ua] = long * unit
			var v := Vector3.ZERO
			v[va] = high * unit
			a = a * unit + off
			var first := verts.size()
			verts.append_array([a, a + u, a + u + v, a + v])
			normals.append_array([d, d, d, d])
			var c := paints[(what & 255) % 24]
			tints.append_array([c, c, c, c])
			if in_order:
				var at := Vector2((what >> 8) - 1, 0)
				spots.append_array([at, at, at, at])
			if s % 2 == 0:
				indices.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
			else:
				indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	if verts.is_empty():
		return []
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = tints
	if in_order:
		out[Mesh.ARRAY_TEX_UV] = spots
	out[Mesh.ARRAY_INDEX] = indices
	return out


static func _when(home: Vector3i, places: Dictionary) -> int:
	if places.has(home):
		return places[home]
	var best := -1
	for far in [1, 2]:
		for x in range(-far, far + 1):
			for y in range(-far, far + 1):
				for z in range(-far, far + 1):
					best = maxi(best, places.get(home + Vector3i(x, y, z), -1))
		if best >= 0:
			return best
	return places.size() - 1
