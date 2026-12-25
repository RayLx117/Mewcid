class_name Design
extends RefCounted
## A thing made of cubes, worked out from a short recipe of simple shapes.
## Later the cat's AI will write recipes in this same format.
##
## A recipe is {"name": text, "parts": [part, ...]}. A part is one of:
##   {"shape": "box" | "ball" | "cone" | "tube", "at": [x, y, z], "size": [w, h, d], "color": 0-5}
##   {"shape": "line", "from": [x, y, z], "to": [x, y, z], "thick": 1, "color": 0-5}
## Units are cubes. x and z are measured from the middle, y from the ground up to the part's
## bottom. Use odd sizes for symmetry. Extras: "mirror": true also adds the part at -x,
## "carve": true removes instead of adding, "axis": "x" or "z" lays a cone or tube on its side.
## Colours 0-3 are the main ones, 4 and 5 the accents. "colors" in the recipe may name all
## six, fitting the subject; they are nudged to match this world.

## Or, for shapes from outside: "cubes": rows of cubes, packed into one text, see packed().

const CUBE := 0.1 # metres, for whatever nobody knows the real size of, see size_sense.gd
const MAX_SIZE := Vector3i(25, 30, 25)
const MIN_CUBES := 12
const MAX_CUBES := 6000

var title := ""
var cells := {}                 # Vector3i -> colour number, including hidden inside cubes
var order: Array[Vector3i] = [] # visible cubes, in the order to place them
var low := Vector3i.ZERO
var size := Vector3i.ZERO
var problem := ""               # empty if it can be built
var exact := false              # its colors are meant just so
var key := ""                   # which skin fits it, see fine_skin.gd
var slice := FineSkin.TIMES     # small cubes along each of its cubes, see fine_skin.gd. 1: none
var cube := CUBE                # how big its cubes are. A teapot has small ones


static func from_recipe(recipe: Dictionary) -> Design:
	var d := Design.new()
	d.title = str(recipe.get("name", "thing")).left(40)
	d.exact = _yes(recipe.get("exact"))
	d.cube = clampf(_number(recipe.get("cube"), CUBE), 0.02, 0.2)
	d.key = FineSkin.key_of(recipe)
	d.slice = clampi(int(_number(recipe.get("slice"), FineSkin.TIMES)), 1, FineSkin.TIMES)
	if recipe.get("cubes") is String: # something from outside, cube by cube
		d.cells = unpacked(recipe.cubes)
		d._finish()
		return d
	var parts: Variant = recipe.get("parts")
	if not parts is Array or parts.is_empty() or parts.size() > 80:
		d.problem = "has no usable parts"
		return d
	for part: Variant in parts:
		if not part is Dictionary:
			d.problem = "has a part that makes no sense"
			return d
		d._add_part(part, 1.0)
		if _yes(part.get("mirror")):
			d._add_part(part, -1.0)
	if _yes(recipe.get("loose")): # a piece of something bigger, see kit.gd
		d._as_it_is()
		return d
	d._finish()
	if _yes(recipe.get("flat")) and d.order.size() >= MIN_CUBES: # only for drawing, so it needn't stand up
		if d.problem.begins_with("has pieces") or d.problem.begins_with("would fall"):
			d.problem = ""
	return d


## Rows of cubes along x, five numbers each: x, y, z, how many, color.
static func packed(from: Dictionary) -> String:
	var bytes := PackedByteArray()
	var keys: Array = from.keys()
	keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.x < b.x if a.y == b.y and a.z == b.z else (a.z < b.z if a.y == b.y else a.y < b.y))
	var last := Vector3i.MAX
	for c: Vector3i in keys:
		var n := bytes.size()
		if n > 0 and c == last + Vector3i.RIGHT and bytes[n - 1] == from[c] and bytes[n - 2] < 255:
			bytes[n - 2] += 1
		else:
			bytes.append_array([c.x + 64, c.y + 64, c.z + 64, 1, from[c]])
		last = c
	return Marshalls.raw_to_base64(bytes)


static func unpacked(text: String, most := MAX_CUBES * 2) -> Dictionary:
	var out := {}
	if text.length() > most * 5:
		return out
	var bytes := Marshalls.base64_to_raw(text)
	for i in range(0, bytes.size() - 4, 5):
		for k in mini(bytes[i + 3], MAX_SIZE.x * 2):
			out[Vector3i(bytes[i] - 64 + k, bytes[i + 1] - 64, bytes[i + 2] - 64)] = mini(bytes[i + 4], 5)
		if out.size() > most:
			break
	return out


## Makes loose cubes into something that stands here: right size, one piece, steady. Returns a recipe, or
## an empty one if nothing helps.
static func settled(from: Dictionary, name: String, colors: Array) -> Dictionary:
	var d := Design.new()
	d.cells = from.duplicate()
	for attempt in 5:
		d.order.clear()
		d.problem = ""
		var lowest := 999
		for c: Vector3i in d.cells:
			lowest = mini(lowest, c.y)
		var moved := {}
		for c: Vector3i in d.cells:
			moved[c - Vector3i(0, lowest, 0)] = d.cells[c]
		d.cells = moved
		d._finish()
		match d.problem:
			"":
				return {"name": name, "cubes": packed(d.cells), "colors": colors}
			"has pieces floating in the air":
				d._drop_crumbs()
				for part: Dictionary in d._stalks():
					d._add_part(part, 1.0)
			"would fall over":
				d._add_part(d._foot(), 1.0)
			_:
				break
	return {}


## Loose bits too small to matter.
func _drop_crumbs() -> void:
	var seen := {}
	for c: Vector3i in cells.keys():
		if seen.has(c) or not cells.has(c):
			continue
		var group: Array[Vector3i] = [c]
		seen[c] = true
		_spread(group, seen)
		if group.size() < maxi(cells.size() / 60, 3) and not group.any(func(g: Vector3i) -> bool: return g.y == low.y):
			for g in group:
				cells.erase(g)


## The same recipe, put right where it can be: shrunk until it fits, loose pieces held by a thin
## stalk, and a foot under anything that would fall over.
static func mended(recipe: Dictionary) -> Dictionary:
	var fixed := recipe.duplicate(true)
	if fixed.has("cubes"):
		return fixed
	for attempt in 6:
		var d := from_recipe(fixed)
		if d.problem == "" or d.cells.is_empty():
			break
		match d.problem:
			"is too big":
				var fit := Vector3(MAX_SIZE) / Vector3(d.size)
				_rescale(fixed, minf(minf(fit.x, fit.y), minf(fit.z, 0.97)) * 0.98)
			"needs too many cubes":
				_rescale(fixed, 0.8)
			"is too small to be anything":
				_rescale(fixed, 2.0)
			"has pieces floating in the air":
				fixed.parts.append_array(d._stalks())
			"would fall over":
				fixed.parts.append(d._foot())
			_:
				break
	return fixed


static func _rescale(recipe: Dictionary, by: float) -> void:
	for part: Dictionary in recipe.parts:
		for key: String in ["at", "from", "to"]:
			if part.has(key):
				var v := _vector(part[key]) * by
				part[key] = [roundi(v.x), roundi(v.y), roundi(v.z)]
		if part.has("size"):
			var v := _vector(part.size, 1.0)
			var out := []
			for i in 3:
				var n := maxi(floori(v[i] * by), 1)
				out.append(maxi(n - 1, 1) if n % 2 == 0 and int(v[i]) % 2 == 1 else n) # odd stays odd
			part.size = out


## Thin lines from every loose piece to what stands on the ground.
func _stalks() -> Array:
	var standing: Array[Vector3i] = []
	var seen := {}
	for c: Vector3i in cells:
		if c.y == low.y:
			standing.append(c)
			seen[c] = true
	_spread(standing, seen)
	var out := []
	for c: Vector3i in cells:
		if seen.has(c):
			continue
		var loose: Array[Vector3i] = [c]
		seen[c] = true
		_spread(loose, seen)
		var best := INF
		var from := c
		var to := standing[0]
		for a in range(0, loose.size(), maxi(loose.size() / 60, 1)):
			for b in range(0, standing.size(), maxi(standing.size() / 400, 1)):
				var far := Vector3(loose[a]).distance_squared_to(standing[b])
				if far < best:
					best = far
					from = loose[a]
					to = standing[b]
		out.append({"shape": "line", "from": [from.x, from.y, from.z], "to": [to.x, to.y, to.z], "thick": 1, "color": cells[from]})
	return out


## Adds every cube that can be reached from these, side to side.
func _spread(group: Array[Vector3i], seen: Dictionary) -> void:
	var i := 0
	while i < group.size():
		for dir in DIRECTIONS:
			var n := group[i] + dir
			if cells.has(n) and not seen.has(n):
				seen[n] = true
				group.append(n)
		i += 1


func _foot() -> Dictionary:
	var weight := Vector3.ZERO
	for c: Vector3i in cells:
		weight += Vector3(c)
	weight /= cells.size()
	var on := Vector3.ZERO
	var count := 0
	for c: Vector3i in cells:
		if c.y == low.y:
			on += Vector3(c)
			count += 1
	on /= count
	# From where it stands to under its middle, and a bit more.
	var wide := Vector2(absf(weight.x - on.x) + 4.0, absf(weight.z - on.z) + 4.0)
	return {"shape": "box", "at": [roundi((weight.x + on.x) * 0.5), low.y, roundi((weight.z + on.z) * 0.5)],
			"size": [int(wide.x) | 1, 1, int(wide.y) | 1], "color": 3}


## The recipe's own six colours, or an empty list if it has none.
static func colors_of(recipe: Dictionary) -> Array[Color]:
	var out: Array[Color] = []
	var named: Variant = recipe.get("colors")
	if named is Array and named.size() >= 6:
		for i in 6:
			if not Color.html_is_valid(str(named[i])):
				return []
			out.append(SoftThing.harmonize(Color(str(named[i]))))
	return out


## Its cubes at another size, standing in the middle on the ground.
func scaled(by: float) -> Dictionary:
	var out := {}
	var to := Vector3i(clampi(roundi(size.x * by), 1, 25), clampi(roundi(size.y * by), 1, 30), clampi(roundi(size.z * by), 1, 25)).max(size.min(Vector3i(3, 3, 3)))
	for x in to.x:
		for y in to.y:
			for z in to.z:
				var from := low + Vector3i(int((x + 0.5) / to.x * size.x), int((y + 0.5) / to.y * size.y), int((z + 0.5) / to.z * size.z))
				if cells.has(from):
					out[Vector3i(x - to.x / 2, y, z - to.z / 2)] = cells[from]
	return out if by > 0.9 else _biggest_piece(out)


## Thin parts get lost when something shrinks. What they held up is left out, and the rest stands on the ground.
static func _biggest_piece(from: Dictionary) -> Dictionary:
	var seen := {}
	var best: Array[Vector3i] = []
	for start: Vector3i in from:
		if seen.has(start):
			continue
		var group: Array[Vector3i] = [start]
		seen[start] = true
		var i := 0
		while i < group.size():
			for d in DIRECTIONS:
				var c := group[i] + d
				if from.has(c) and not seen.has(c):
					seen[c] = true
					group.append(c)
			i += 1
		if group.size() > best.size():
			best = group
	var lowest := 99
	for c in best:
		lowest = mini(lowest, c.y)
	var out := {}
	for c in best:
		out[c - Vector3i(0, lowest, 0)] = from[c]
	return out


## Metres, before turning.
func footprint() -> Vector2:
	return Vector2(size.x, size.z) * cube


func metres() -> Vector3:
	return Vector3(size) * cube


## One big cube for every few small ones: [middle in metres, how big, color number] each.
func coarse(step: int) -> Array:
	var votes := {}
	for c in order:
		var p := Vector3i((Vector3(c - low) / step).floor())
		if not votes.has(p):
			votes[p] = [0, cells[c]]
		votes[p][0] += 1
	var out := []
	for p: Vector3i in votes:
		if votes[p][0] >= step:
			var mid := (Vector3(p) + Vector3.ONE * 0.5) * step - Vector3(size.x, 0, size.z) * 0.5
			out.append([mid * cube, step * cube, votes[p][1]])
	return out


func height() -> float:
	return size.y * cube


func _add_part(part: Dictionary, side: float) -> void:
	var color := clampi(int(_number(part.get("color"), 0.0)), 0, 5)
	var carve := _yes(part.get("carve"))
	var shape := str(part.get("shape", "box"))
	if shape == "line":
		var a := _vector(part.get("from"))
		var b := _vector(part.get("to"))
		var r := clampf(_number(part.get("thick"), 1.0), 1.0, 9.0) * 0.5
		var steps := int(clampf(a.distance_to(b), 1.0, 60.0) * 2.0)
		var last := Vector3i.MAX
		for i in steps + 1:
			var p := a.lerp(b, float(i) / steps)
			# One unbroken row of cubes along the middle, touching side to side.
			var c := Vector3i(Vector3(p.x * side, p.y, p.z).round())
			for axis in 3:
				if last != Vector3i.MAX and last[axis] != c[axis]:
					last[axis] = c[axis]
					if carve: cells.erase(last)
					else: cells[last] = color
			last = c
			if carve: cells.erase(c)
			else: cells[c] = color
			_fill(Vector3(p.x * side, p.y - r + 0.5, p.z), Vector3.ONE * r * 2.0, "ball", "y", color, carve)
		return
	var at := _vector(part.get("at"))
	at.x *= side
	_fill(at, _vector(part.get("size"), 1.0), shape, str(part.get("axis", "y")), color, carve)


func _fill(at: Vector3, dims: Vector3, shape: String, axis: String, color: int, carve: bool) -> void:
	at = at.clamp(Vector3.ONE * -40.0, Vector3.ONE * 40.0)
	var half := dims.clamp(Vector3.ONE, Vector3.ONE * 40.0) * 0.5
	var mid := at + Vector3(0, half.y - 0.5, 0)
	var from := Vector3i((mid - half).floor())
	var to := Vector3i((mid + half).ceil())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for z in range(from.z, to.z + 1):
				var p := (Vector3(x, y, z) - mid) / half
				if absf(p.x) > 0.999 or absf(p.y) > 0.999 or absf(p.z) > 0.999:
					continue
				# q.y runs along the axis, q.x and q.z across it.
				var q := Vector3(p.y, p.x, p.z) if axis == "x" else (Vector3(p.x, p.z, p.y) if axis == "z" else p)
				var inside := true
				match shape:
					"ball": inside = p.length() <= 1.0
					"tube": inside = Vector2(q.x, q.z).length() <= 1.0
					"cone": inside = Vector2(q.x, q.z).length() <= 1.05 - (q.y + 1.0) * 0.5
				if inside:
					if carve:
						cells.erase(Vector3i(x, y, z))
					else:
						cells[Vector3i(x, y, z)] = color


## Needn't stand by itself or hang together.
func _as_it_is() -> void:
	if cells.is_empty() or cells.size() > MAX_CUBES:
		problem = "has no cubes" if cells.is_empty() else "needs too many cubes"
		return
	low = cells.keys()[0]
	var high := low
	for c: Vector3i in cells:
		low = Vector3i(mini(low.x, c.x), mini(low.y, c.y), mini(low.z, c.z))
		high = Vector3i(maxi(high.x, c.x), maxi(high.y, c.y), maxi(high.z, c.z))
	size = high - low + Vector3i.ONE
	if size.x > MAX_SIZE.x or size.y > MAX_SIZE.y or size.z > MAX_SIZE.z:
		problem = "is too big"
		return
	for c: Vector3i in cells:
		if not DIRECTIONS.all(func(d: Vector3i) -> bool: return cells.has(c + d)):
			order.append(c)


func _finish() -> void:
	for c: Vector3i in cells.keys():
		if c.y < 0:
			cells.erase(c) # below the ground
	if cells.size() < MIN_CUBES:
		problem = "is too small to be anything"
		return
	if cells.size() > MAX_CUBES:
		problem = "needs too many cubes"
		return
	low = cells.keys()[0]
	var high := low
	for c: Vector3i in cells:
		low = Vector3i(mini(low.x, c.x), mini(low.y, c.y), mini(low.z, c.z))
		high = Vector3i(maxi(high.x, c.x), maxi(high.y, c.y), maxi(high.z, c.z))
	size = high - low + Vector3i.ONE
	if size.x > MAX_SIZE.x or size.y > MAX_SIZE.y or size.z > MAX_SIZE.z:
		problem = "is too big"
		return

	# Grow it from the ground up, always taking the lowest cube that touches what's there.
	var rows: Array[Array] = []
	rows.resize(size.y)
	var seen := {}
	var base := Rect2()
	var weight := Vector2.ZERO
	for c: Vector3i in cells:
		weight += Vector2(c.x, c.z)
		if c.y == low.y:
			rows[0].append(c)
			var spot := Rect2(Vector2(c.x, c.z) - Vector2(0.5, 0.5), Vector2.ONE)
			base = spot if seen.is_empty() else base.merge(spot)
			seen[c] = true
	var row := 0
	while row < rows.size():
		if rows[row].is_empty():
			row += 1
			continue
		var c: Vector3i = rows[row].pop_back()
		var hidden := true
		for dir in DIRECTIONS:
			var n := c + dir
			if not cells.has(n):
				hidden = false
			elif not seen.has(n):
				seen[n] = true
				rows[n.y - low.y].append(n)
				row = mini(row, n.y - low.y)
		if not hidden:
			order.append(c)
	if seen.size() < cells.size():
		problem = "has pieces floating in the air"
	elif not base.grow(1.0).has_point(weight / cells.size()):
		problem = "would fall over"


const DIRECTIONS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]


static func _yes(v: Variant) -> bool:
	return v is bool and v


static func _number(v: Variant, otherwise: float) -> float:
	return float(v) if (v is float or v is int) and is_finite(v) else otherwise


static func _vector(v: Variant, otherwise := 0.0) -> Vector3:
	if not v is Array or v.size() < 3:
		return Vector3.ONE * otherwise
	return Vector3(_number(v[0], otherwise), _number(v[1], otherwise), _number(v[2], otherwise))
