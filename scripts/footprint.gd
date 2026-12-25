class_name Footprint
extends RefCounted
## How a real building stands on the ground: OpenStreetMap knows the outline of most of them, often every part with its height, its floors,
## its roof and its colors. What comes out is an "outline" survey in metres, see measured.gd. (c) OpenStreetMap contributors, ODbL.

const THANKS := "outline: © OpenStreetMap contributors"
const LEVEL := 3.4               # metres, if somebody only counted the floors
const REACH := 130.0             # metres around the spot
const ROOFS := {"gabled": "gabled", "half-hipped": "hipped", "hipped": "hipped", "pyramidal": "pyramidal", "cone": "pyramidal", "spherical": "dome", "dome": "dome", "onion": "onion", "skillion": "skillion", "round": "round", "mansard": "mansard", "gambrel": "mansard", "saltbox": "gabled", "sawtooth": "gabled", "flat": "flat"}


## What an article knows about where it is and how high. done gets {"title", "at": [latitude, longitude], "item"} or {}.
static func where(world: World, name: String, done: Callable) -> void:
	world.services.ask("place", name, func(found: Dictionary) -> void:
		var asked := _words(name)
		for p: Dictionary in found.get("places", []): # "cottage" isn't Dove Cottage
			var its := _words(p.title)
			var same := its.filter(func(w: String) -> bool: return asked.has(w)).size()
			if p.has("at") and same >= asked.size() * 0.5 and same > its.size() * 0.5:
				done.call(p)
				return
		done.call({}))


static func _words(text: String) -> Array:
	return Array(Gate.plain(text).to_lower().replace("-", " ").replace("'", "").replace(",", " ").replace("(", " ").replace(")", " ").split(" ", false)).filter(func(w: String) -> bool: return w.length() > 2 and not w in ["the", "and", "building", "house", "tower", "church", "photo", "wikipedia"])


## The whole way: a name, or a place on a map. done gets a survey (with "title", "tall", "wide") or {}.
static func find(world: World, name: String, done: Callable) -> void:
	where(world, name, func(p: Dictionary) -> void:
		if p.is_empty():
			done.call({})
		else:
			at(world, p.at[0], p.at[1], p, done))


static func at(world: World, latitude: float, longitude: float, known: Dictionary, done: Callable) -> void:
	world.services.ask("houses", "%.5f,%.5f" % [latitude, longitude], func(found: Dictionary) -> void:
		if found.is_empty():
			done.call({})
			return
		var out := survey(found, latitude, longitude, known.get("item", ""))
		if not out.is_empty():
			out.title = known.get("title", out.name)
		done.call(out))


## Only what is needed of an answer: {"parts": [{"tags", "outer": [ring], "inner": [ring]}]}, a ring is [[latitude, longitude], ...].
static func read(said: Variant) -> Dictionary:
	var out := []
	for e: Dictionary in Services._list(said, "elements"):
		var tags := Services._dict(e, "tags")
		if not tags.has("building") and not tags.has("building:part"):
			continue
		var kept := {}
		for key: String in ["building", "building:part", "height", "min_height", "building:height", "building:levels", "building:min_level", "roof:shape", "roof:height", "roof:levels", "building:colour", "building:material", "roof:colour", "roof:material", "wikidata", "name"]:
			if tags.get(key) is String:
				kept[key] = Services.words(tags[key], 60)
		var outer := []
		var inner := []
		if e.get("type") == "way":
			outer = _rings([_line(e.get("geometry"))])
		elif e.get("type") == "relation":
			var members := Services._list(e, "members")
			outer = _rings(members.filter(func(m: Dictionary) -> bool: return m.get("role") in ["outer", "outline", ""]).map(func(m: Dictionary) -> Array: return _line(m.get("geometry"))))
			inner = _rings(members.filter(func(m: Dictionary) -> bool: return m.get("role") == "inner").map(func(m: Dictionary) -> Array: return _line(m.get("geometry"))))
		if not outer.is_empty():
			out.append({"tags": kept, "outer": outer, "inner": inner})
		if out.size() >= 900:
			break
	return {"parts": out} if not out.is_empty() else {}


static func _line(v: Variant) -> Array:
	var out := []
	for p: Variant in v if v is Array else []:
		if p is Dictionary and not is_nan(Services.number(p.get("lat"))) and not is_nan(Services.number(p.get("lon"))):
			out.append([snappedf(float(p.lat), 0.0000001), snappedf(float(p.lon), 0.0000001)])
	return out


## Lines that belong together end to end, until they close.
static func _rings(lines: Array) -> Array:
	var out := []
	var left := lines.filter(func(l: Array) -> bool: return l.size() > 1)
	while not left.is_empty():
		var ring: Array = left.pop_front().duplicate()
		var more := true
		while ring[0] != ring[-1] and more:
			more = false
			for l: Array in left:
				if l[0] == ring[-1] or l[-1] == ring[-1]:
					var on := l.duplicate()
					if l[0] != ring[-1]:
						on.reverse()
					ring.append_array(on.slice(1))
					left.erase(l)
					more = true
					break
		if ring[0] == ring[-1] and ring.size() > 3 and ring.size() < 1500:
			out.append(ring.slice(0, -1))
	return out


static func _metres(text: String) -> float:
	text = text.strip_edges().to_lower().replace(",", ".")
	if text == "":
		return -1.0
	if text.contains("'"):
		return text.get_slice("'", 0).to_float() * 0.3048 + text.get_slice("'", 1).to_float() * 0.0254
	var n := text.to_float()
	return n * 0.3048 if text.ends_with("ft") or text.ends_with("feet") else n


## The one that stands there, with all its parts. item: its number in the big list of everything, if it's known.
static func survey(found: Dictionary, latitude: float, longitude: float, item := "") -> Dictionary:
	var flat := Vector2(111320.0 * cos(deg_to_rad(latitude)), -110570.0)
	var put := func(ring: Array) -> PackedVector2Array: return PackedVector2Array(ring.map(func(p: Array) -> Vector2: return Vector2(p[1] - longitude, p[0] - latitude) * flat))
	var all: Array = found.parts.map(func(p: Dictionary) -> Dictionary: return {"tags": p.tags, "outer": p.outer.map(put), "inner": p.inner.map(put)})
	var main := {}
	var near := INF
	for one: Dictionary in all:
		if not one.tags.has("building") or one.tags.building == "no":
			continue
		for r: PackedVector2Array in one.outer:
			var far := 0.0 if Geometry2D.is_point_in_polygon(Vector2.ZERO, r) else _far(r)
			if item != "" and one.tags.get("wikidata") == item:
				far = -1000.0
			elif item != "" and one.tags.has("wikidata"): # somebody else's
				far += 12.0
			far -= minf(sqrt(absf(Measured._area(r))) * 0.1, 8.0) # a kiosk beside it isn't it
			if far < near:
				near = far
				main = one
	if main.is_empty() or near > 45.0:
		return {}
	var around: Array = main.outer
	var parts := all.filter(func(one: Dictionary) -> bool:
		return one.tags.has("building:part") and one.tags["building:part"] != "no" and one.outer.any(func(r: PackedVector2Array) -> bool:
			var c := _middle(r)
			return around.any(func(o: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(c, o) or Geometry2D.is_point_in_polygon(r[0].lerp(c, 0.2), o))))
	var masses := []
	for one: Dictionary in parts:
		_mass(masses, one, {})
	# Its outline is only there for what nobody drew the parts of.
	var much := 0.0
	for m: Dictionary in masses:
		if m.low < 3.0:
			much += absf(Measured._area(m.line))
	var whole := 0.0
	for r: PackedVector2Array in around:
		whole += absf(Measured._area(r))
	if much < whole * 0.45:
		var highest: float = masses.reduce(func(most: float, m: Dictionary) -> float: return maxf(most, m.high + m.rise), 0.0)
		var own := []
		_mass(own, main, {} if masses.is_empty() else {"most": highest})
		masses.append_array(own)
	if masses.is_empty():
		return {}
	# Turned so that its longest wall runs along.
	var best := Vector2.RIGHT
	var long := 0.0
	for r: PackedVector2Array in around:
		for i in r.size():
			var d := r[(i + 1) % r.size()] - r[i]
			if d.length() > long:
				long = d.length()
				best = d / long
	var turn := -best.angle()
	var middle := Vector2.ZERO
	for r: PackedVector2Array in around:
		middle += _middle(r) / around.size()
	var out := []
	var tall := 0.0
	for m: Dictionary in masses:
		tall = maxf(tall, m.high + m.rise)
		var line := func(r: PackedVector2Array) -> Array: return Array(r).map(func(p: Vector2) -> Array:
			var q := (p - middle).rotated(turn)
			return [snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
		out.append({"ring": line.call(m.line), "inner": m.inner.map(line), "low": m.low, "high": m.high, "levels": m.levels, "roof": m.roof, "rise": m.rise, "tint": m.tint, "top": m.top})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(Measured._area(Measured._flat(a.ring))) > absf(Measured._area(Measured._flat(b.ring))))
	out = out.slice(0, 70)
	var box := Measured._box_of({"masses": out})
	return {"from": "outline", "masses": out, "tall": tall, "wide": maxf(box.size.x, box.size.y), "name": main.tags.get("name", ""), "guessed": not main.tags.has("height") and not main.tags.has("building:levels") and parts.is_empty()}


static func _far(r: PackedVector2Array) -> float:
	var out := INF
	for i in r.size():
		out = minf(out, Geometry2D.get_closest_point_to_segment(Vector2.ZERO, r[i], r[(i + 1) % r.size()]).length())
	return out


static func _middle(r: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in r:
		sum += p
	return sum / r.size()


static func _color(tags: Dictionary, what: String) -> String:
	var said: String = tags.get(what + ":colour", "").to_lower().replace(" ", "")
	if said != "":
		var c := Color.from_string(said, Color(0, 0, 0, 0))
		if c.a > 0.0:
			return c.to_html(false)
	var made: String = tags.get(what + ":material", "").to_lower()
	return {"roof_tiles": "b0583e", "slate": "5c6470", "metal": "8f98a2", "tar_paper": "4a4a50", "grass": "6a8f58", "plaster": "e4dccb", "sandstone": "cfa878", "limestone": "d8cdb4", "cement_block": "a8a6a0"}.get(made, Study.MATTERS.get(made, ""))


## more: {"most": it isn't higher than that}
static func _mass(out: Array, one: Dictionary, more: Dictionary) -> void:
	var t: Dictionary = one.tags
	var levels := maxf(t.get("building:levels", "").to_float(), 0.0)
	var under := maxf(t.get("building:min_level", "").to_float(), 0.0)
	var low := maxf(_metres(t.get("min_height", "")), 0.0)
	if low == 0.0 and under > 0.0:
		low = under * LEVEL
	var roof: String = ROOFS.get(t.get("roof:shape", "flat"), "flat")
	var top := _metres(t.get("height", t.get("building:height", "")))
	var box := Measured._box_of({"masses": [{"ring": Array(one.outer[0]).map(func(p: Vector2) -> Array: return [p.x, p.y])}]})
	var half := minf(box.size.x, box.size.y) * 0.5
	var rise := _metres(t.get("roof:height", ""))
	if rise < 0.0:
		rise = t.get("roof:levels", "").to_float() * LEVEL
		if rise <= 0.0 and roof != "flat":
			rise = half * {"gabled": 0.7, "hipped": 0.6, "pyramidal": 1.0, "dome": 1.0, "onion": 1.5, "skillion": 0.4, "round": 0.7, "mansard": 0.6}.get(roof, 0.0)
	if roof == "flat":
		rise = 0.0
	if top <= 0.0:
		top = levels * LEVEL + rise if levels > 0.0 else more.get("most", 0.0) * 0.6
		if top <= low:
			top = low + clampf(half * 1.1, 5.0, 11.0) + rise
	rise = minf(rise, top - low)
	for r: PackedVector2Array in one.outer:
		if r.size() < 3 or absf(Measured._area(r)) < 0.4:
			continue
		out.append({"line": r, "inner": one.inner.filter(func(i: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(_middle(i), r)), "low": snappedf(low, 0.01), "high": snappedf(maxf(top - rise, low + 0.1), 0.01), "rise": snappedf(rise, 0.01), "levels": maxi(int(levels - under), 0), "roof": roof, "tint": _color(t, "building"), "top": _color(t, "roof")})
