class_name Festoons
extends Node3D
## Strings of small lights for a special day, see feast.gd. The raccoon hangs them up: from the computer to the posts around
## it, and along the roofs of what he built. They follow whatever stands there, and are gone the day after.
## list: {"of": "middle" or a building's id, "because", "colors"}

const STEP := 0.55              # from one light to the next
const SAG := 0.55
const MOST := 8
const YOU := "you"              # you asked for them. They hang until you want them down
const SEEN_FROM := 90.0
const LIGHTS := "
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
varying flat float when;
void vertex() { when = INSTANCE_CUSTOM.x; }
void fragment() {
	// Every third one is a little darker, and which ones these are wanders along the string.
	float turn = mod(when - floor(TIME * 1.4), 3.0);
	ALBEDO = COLOR.rgb * (when < 0.0 ? 1.0 : (turn < 1.0 ? 0.5 : 1.12));
}"

static var _look: ShaderMaterial

var list: Array = []

var _world: World
var _shown := {}                # of -> its node
var _wait := 0.0


func setup(world: World) -> void:
	_world = world


func _process(delta: float) -> void:
	for of: String in _shown:
		var node: MultiMeshInstance3D = _shown[of]
		if node.multimesh.visible_instance_count >= 0: # still being hung up
			node.set_meta("done", float(node.get_meta("done")) + delta / 6.0)
			node.multimesh.visible_instance_count = int(node.multimesh.instance_count * minf(node.get_meta("done"), 1.0)) if float(node.get_meta("done")) < 1.0 else -1
	_wait -= delta
	if _wait < 0.0:
		_wait = 2.0
		renew()


## What it hangs on may have been built anew, or be gone.
func renew() -> void:
	for s: Dictionary in list.duplicate():
		var of := str(s.of)
		if s.of is float or s.of is int:
			var b := _world.buildings.by_id(int(s.of))
			if b.is_empty():
				list.erase(s)
				_drop(of)
				continue
			if b.phase != "done":
				_drop(of)
				continue
			if _shown.has(of) and _shown[of].get_meta("from") == b.plan.get("seed", 0):
				continue
		elif _shown.has(of):
			continue
		_hang(s, false)


## What has no lights yet: the middle first, then the nearest roofs. Nothing if everything has some.
func bare_place(but: Array = []) -> Variant:
	var has := (list.map(func(s: Dictionary) -> Variant: return s.of) + but).map(func(of: Variant) -> String: return str(of))
	if has.size() >= MOST:
		return null
	if not has.has("middle") and _tops().size() >= 2:
		return "middle"
	var could := _world.buildings.done().filter(func(b: Dictionary) -> bool: return not has.has(str(int(b.id))) and b.plan.get("kind", "") in ["house", "raised", "measured"] and not _roof(b).is_empty())
	could.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _far(a) < _far(b))
	return int(could[0].id) if not could.is_empty() else null


## Where one stands to hang them up.
func stand_at(of: Variant) -> Vector2:
	if of is String:
		var c := _middle()
		return Vector2(c.x + 4.4, c.z + 4.4)
	var b := _world.buildings.by_id(int(of))
	var area := Blueprint.area_of(b.plan)
	return Town.door_of(_world, area)


func hang(of: Variant, because: String, colors: Array) -> void:
	list = list.filter(func(o: Dictionary) -> bool: return str(o.of) != str(of)) # new ones instead of the old ones
	var s := {"of": of, "because": because, "colors": colors}
	list.append(s)
	_hang(s, true)


func take_down(but := "") -> void:
	for s: Dictionary in list.duplicate():
		if s.because != YOU and (s.because != but or but == ""):
			list.erase(s)
			_drop(str(s.of))


## You want them down, all of them.
func clear() -> int:
	var n := list.size()
	for s: Dictionary in list:
		_drop(str(s.of))
	list.clear()
	return n


func _drop(of: String) -> void:
	if _shown.has(of):
		_shown[of].queue_free()
		_shown.erase(of)


func _far(b: Dictionary) -> float:
	return Blueprint.area_of(b.plan).get_center().length()


func _middle() -> Vector3:
	return _world.computer.position if _world.computer else Vector3.ZERO


## The tops of the posts around the computer.
func _tops() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for b in _world.buildings.done():
		if b.plan.get("key", "") != "lobby":
			continue
		var area := Blueprint.area_of(b.plan).get_center()
		var blocks := Blueprint.blocks(b.plan)
		for p: Array in b.plan.posts:
			var at := Vector2(p[0], p[1])
			var top := 0.0
			for k: Array in blocks:
				var spot: Vector3 = k[Blueprint.AT]
				if Vector2(spot.x + area.x, spot.z + area.y).distance_to(at) < 0.4:
					top = maxf(top, spot.y + k[Blueprint.SIZE].y * 0.5)
			if top > 1.5:
				out.append(Vector3(at.x, top, at.y))
	return out


## Lines along the upper edge of what stands there, one for every side: whatever its shape is.
func _roof(b: Dictionary) -> Array:
	var c := Blueprint.area_of(b.plan).get_center()
	var there := _world.buildings.shown(b)
	var blocks: Array = there._keep if there and not there._keep.is_empty() else Blueprint.blocks(b.plan) # they are at hand already
	blocks = blocks.filter(func(k: Array) -> bool: return k[Blueprint.AT].y >= 1.6)
	var out := []
	for side in 4:
		var d := Blueprint.out_of(side)
		var e := Vector2(d.y, d.x).abs()
		var bins := {} # how far out the building goes here, and how high it is there
		for turn in 2:
			for k: Array in blocks:
				var at: Vector3 = k[Blueprint.AT]
				var size: Vector3 = k[Blueprint.SIZE]
				var flat := Vector2(at.x, at.z)
				var reach := flat.dot(d) + Vector2(size.x, size.z).dot(d.abs()) * 0.5
				var half := Vector2(size.x, size.z).dot(e) * 0.5
				for i in range(ceili((flat.dot(e) - half) / STEP - 0.01), floori((flat.dot(e) + half) / STEP + 0.01) + 1):
					if turn == 0:
						var row: Vector2 = bins.get(i, Vector2(-INF, 0.0))
						bins[i] = Vector2(maxf(row.x, reach), 0.0)
					elif reach > bins[i].x - 0.7:
						bins[i].y = maxf(bins[i].y, at.y + size.y * 0.5)
		var line := []
		var all := bins.keys()
		all.sort()
		for i: int in all:
			var row: Vector2 = bins[i]
			var p := d * (row.x + 0.07) + e * i * STEP
			var here := Vector3(p.x + c.x, minf(row.y, 14.0) - 0.08, p.y + c.y)
			if not line.is_empty() and line[-1].distance_to(here) > 1.9: # around a corner it begins anew
				if line.size() > 3:
					out.append(line)
				line = []
			line.append(here)
		if line.size() > 3:
			out.append(line)
	return out


## All the lights of one string: [where, number].
func _spots(s: Dictionary) -> Array:
	var out := []
	if s.of is String:
		var c := _middle()
		for top in _tops():
			var to := Vector2(top.x - c.x, top.z - c.z)
			var from := c + Vector3(clampf(to.x, -2.5, 2.5), 6.85, clampf(to.y, -2.5, 2.5))
			var n := maxi(int(from.distance_to(top) / STEP), 4)
			var line := []
			for i in n + 1:
				var t := float(i) / n
				line.append(from.lerp(top, t) + Vector3.DOWN * SAG * 1.6 * 4.0 * t * (1.0 - t))
			out.append(line)
		return out
	var b := _world.buildings.by_id(int(s.of))
	for line: Array in _roof(b):
		for i in line.size(): # it hangs down a little between every fourth
			line[i] += Vector3.DOWN * SAG * 0.4 * sin(PI * (i % 4) / 4.0)
		out.append(line)
	return out


func _hang(s: Dictionary, slowly: bool) -> void:
	var of := str(s.of)
	_drop(of)
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = Shader.new()
		_look.shader.code = LIGHTS
	var rows := [] # [transform, color, number]
	var at := 0
	for line: Array in _spots(s):
		for i in line.size():
			rows.append([Transform3D(Basis.from_euler(Vector3(0.6, i * 1.1, 0.5)).scaled(Vector3.ONE * 0.13), line[i] + Vector3.DOWN * 0.07), Color(str(s.colors[at % s.colors.size()])), float(at)])
			at += 1
			if i > 0:
				var way: Vector3 = line[i] - line[i - 1]
				var long := way.length()
				if long > 0.01:
					var up := Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT
					rows.append([Transform3D(Basis.looking_at(way, up) * Basis.from_scale(Vector3(0.025, 0.025, long)), (line[i] + line[i - 1]) * 0.5), Color("20242e"), -1.0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i, rows[i][0])
		mm.set_instance_color(i, rows[i][1])
		mm.set_instance_custom_data(i, Color(rows[i][2], 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 1 | 16
	node.visibility_range_end = SEEN_FROM
	node.set_meta("done", 0.0)
	node.set_meta("from", _world.buildings.by_id(int(s.of)).plan.get("seed", 0) if not s.of is String else 0)
	mm.visible_instance_count = 0 if slowly else -1
	add_child(node)
	_shown[of] = node


func to_data() -> Array:
	return list.duplicate(true)


func from_data(d: Variant) -> void:
	clear()
	if d is Array:
		for s: Variant in d.slice(0, MOST):
			if s is Dictionary and (s.get("of") is float or s.get("of") is int or (s.get("of") is String and s.of == "middle")) and s.get("because") is String \
					and s.get("colors") is Array and not s.colors.is_empty() and s.colors.size() <= 6 and s.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c)):
				list.append({"of": s.of if s.of is String else int(s.of), "because": s.because, "colors": s.colors.duplicate()})
