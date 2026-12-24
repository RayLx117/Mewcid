class_name Skyways
extends RefCounted
## Every way of the city as one: carpets, streets, bridges, roads that wind up a tower, floors high in the air, lifts.
## Whoever asks about a spot hears what it is made for, not only that something is there. So a thing that comes later (a car, a
## train, a skateboard, a river, a parade) finds out by itself where it can go, how fast, how steep it gets and where it leads:
##
##   {"on": "ground" | "street" | "ramp" | "bridge" | "ring" | "link" | "floor" | "lift", "y": how high, "up": which way is up there,
##    "along": which way it runs, "wide": metres, "left", "right": metres to each edge, "steep": rise for each metre, "grip": 0 to 1,
##    "push": where it carries whoever stands there, in metres a second (see Movers), "carries": what may use it (see USES), "air": metres of room above it, "strong": tons it holds, "ahead": the way from here on, "name"}
##
## Ways are always wide enough, never steep, never blocked and always lead somewhere: Mega takes care of that when it draws them.

const CELL := 6.0
const STEP := 0.62             # what a foot gets up
## What the kinds of ways are good for. More uses can come later: whoever makes one asks can(), and gets an answer for any word.
const USES := {
	"street": {"wide": 3.0, "steep": 0.3, "carries": ["walk", "run", "roll", "ride", "drive", "pull", "parade", "rail", "water"], "strong": 60.0, "grip": 0.9},
	"ramp": {"carries": ["walk", "run", "roll", "ride", "drive", "pull", "rail", "slide", "water"], "strong": 30.0, "grip": 0.95},
	"bridge": {"carries": ["walk", "run", "roll", "ride", "drive", "pull", "parade", "rail"], "strong": 40.0, "grip": 0.95},
	"ring": {"carries": ["walk", "run", "roll", "ride", "drive", "pull", "parade", "rail", "race"], "strong": 40.0, "grip": 0.95},
	"link": {"carries": ["walk", "run", "roll"], "strong": 4.0, "grip": 0.95},
	"floor": {"carries": ["walk", "run", "roll", "ride", "drive", "build", "land", "plant"], "strong": 80.0, "grip": 0.9},
	"lift": {"carries": ["walk", "roll", "lift"], "strong": 6.0, "grip": 1.0},
	"ground": {"carries": ["walk", "run", "roll", "ride", "drive", "pull", "parade", "build", "land", "plant"], "strong": 1000.0, "grip": 0.7},
}
const NEEDS := {"drive": 2.6, "race": 4.0, "parade": 4.0, "rail": 2.2, "ride": 1.4, "pull": 2.0, "land": 6.0} # metres, at least

var lifts: Array[Dictionary] = []  # {"of": id of the building, "at": Vector2, "stops", "y", "goes_to", "waits", "node"}
var changes := 0

var _world: World
var _big: Array[Dictionary] = []   # {"b", "form", "at": Vector3, "area": Rect2, "cells": {Vector2i: [[way, index], ...]}}
var _net := Net.new()
var _kind := {}                    # point of the net -> "lift" for the ones one is carried between
var _ends: Array[int] = []         # points on the ground


## Along a belt one is quicker. Straight ahead is never shorter than this thinks, so it always finds the best way.
class Net extends AStar3D:
	var quick := {}                # points on a belt -> how many times as fast one is there

	func _compute_cost(a: int, b: int) -> float:
		var far := get_point_position(a).distance_to(get_point_position(b))
		return far / quick[a] if quick.has(a) and quick.has(b) else far

	func _estimate_cost(a: int, b: int) -> float:
		return get_point_position(a).distance_to(get_point_position(b)) * (0.35 if not quick.is_empty() else 1.0)


func setup(world: World) -> void:
	_world = world


## A mega structure stands now, or is gone.
func add(b: Dictionary) -> void:
	remove(int(b.id))
	var f := Mega.form_of(b.plan)
	var c := Blueprint.area_of(b.plan).get_center()
	var one := {"b": b, "form": f, "at": Vector3(c.x, 0, c.y), "area": Blueprint.area_of(b.plan), "cells": {}}
	for w in f.ways:
		w.belt = Movers.lanes(b.plan, w)
		var n: int = w.pts.size()
		for i in (n if w.get("ring", false) else n - 1):
			var p: Vector3 = w.pts[i]
			var q: Vector3 = w.pts[(i + 1) % n]
			var r := Rect2(p.x, p.z, 0, 0).expand(Vector2(q.x, q.z)).grow(w.wide * 0.5 + 0.2)
			for x in range(floori(r.position.x / CELL), floori(r.end.x / CELL) + 1):
				for y in range(floori(r.position.y / CELL), floori(r.end.y / CELL) + 1):
					var key := Vector2i(x, y)
					if not one.cells.has(key):
						one.cells[key] = []
					one.cells[key].append([w, i])
	for l in f.lifts:
		var stops: Array = l.stops.duplicate()
		lifts.append({"of": int(b.id), "at": c + l.at, "stops": stops, "y": 0.0, "goes_to": 0, "waits": 0.0, "up": true, "turns": l.turns})
	_big.append(one)
	_connect()


func remove(id: int) -> void:
	var before := _big.size()
	_big = _big.filter(func(o: Dictionary) -> bool: return int(o.b.id) != id)
	lifts = lifts.filter(func(l: Dictionary) -> bool: return l.of != id)
	if _big.size() != before:
		_connect()


func is_empty() -> bool:
	return _big.is_empty()


# --- What is under a foot -----------------------------------------------------------------

## The highest floor that is not above their feet: 0 is the ground.
func floor_at(p: Vector3) -> float:
	var best := 0.0
	for o in _big:
		if not o.area.has_point(Vector2(p.x, p.z)):
			continue
		var hit := _under(o, p)
		if not hit.is_empty():
			best = maxf(best, hit.y)
	for l in lifts:
		if absf(p.x - l.at.x) < 1.5 and absf(p.z - l.at.y) < 1.5 and l.y <= p.y + STEP:
			best = maxf(best, l.y + 0.02)
	return best


## {"y", "way" and "i" and "t", or "deck"}, or nothing.
func _under(o: Dictionary, p: Vector3) -> Dictionary:
	var v: Vector3 = p - o.at
	var best := {}
	for row: Array in o.cells.get(Vector2i((Vector2(v.x, v.z) / CELL).floor()), []):
		var w: Dictionary = row[0]
		var a: Vector3 = w.pts[row[1]]
		var b: Vector3 = w.pts[(row[1] + 1) % w.pts.size()]
		var d := Vector2(b.x - a.x, b.z - a.z)
		var long := d.length()
		if long < 0.01:
			continue
		d /= long
		var e := Vector2(v.x - a.x, v.z - a.z)
		var along := e.dot(d)
		if along < -0.35 or along > long + 0.35 or absf(e.dot(d.orthogonal())) > w.wide * 0.5:
			continue
		var y := lerpf(a.y, b.y, clampf(along / long, 0.0, 1.0))
		if y <= v.y + STEP and (best.is_empty() or y > best.y + 0.001):
			best = {"y": y, "way": w, "i": row[1], "t": along / long, "side": e.dot(d.orthogonal())}
	for d: Dictionary in o.form.decks:
		if d.y <= v.y + STEP and (best.is_empty() or d.y > best.y + 0.001) and o.form.on_deck(d, Vector2(v.x, v.z)):
			best = {"y": d.y, "deck": d}
	return best


## Which of his big ones that is there, how high, and which way is up: {"of", "y", "up"}, or nothing.
func whose(p: Vector3) -> Dictionary:
	for o in _big:
		if o.area.has_point(Vector2(p.x, p.z)):
			var hit := _under(o, p)
			if not hit.is_empty():
				var up := Vector3.UP
				if hit.has("way"):
					var a: Vector3 = hit.way.pts[hit.i]
					var along: Vector3 = (hit.way.pts[(hit.i + 1) % hit.way.pts.size()] - a).normalized()
					up = along.cross(Vector3.UP).cross(along).normalized()
				return {"of": int(o.b.id), "y": hit.y, "up": up}
	return {}


func has_moving() -> bool:
	return not _net.quick.is_empty()


## The belts up there, see Movers.push.
func push(p: Vector3) -> Vector3:
	if _net.quick.is_empty():
		return Vector3.ZERO
	for o in _big:
		if o.area.has_point(Vector2(p.x, p.z)):
			var hit := _under(o, p)
			if hit.has("way") and p.y - hit.y < 0.7:
				return _belt(hit)
	return Vector3.ZERO


static func _belt(hit: Dictionary) -> Vector3:
	var w: Dictionary = hit.way
	if w.get("belt", 0.0) <= 0.0 or not Movers.moves(w, hit.i) or absf(hit.side) < 0.03 or absf(hit.side) > w.belt + 0.05:
		return Vector3.ZERO
	var along: Vector3 = w.pts[hit.i + 1] - w.pts[hit.i]
	var d := Vector2(along.x, along.z).normalized()
	var mid: float = w.belt * (0.5 if hit.side > 0.0 else -0.5) # it goes round the bend, so it holds you in the middle a little
	var to := d * Movers.UP * (1.0 if hit.side < 0.0 else -1.0) + d.orthogonal() * clampf((mid - hit.side) * 0.5, -0.4, 0.4) # keep right
	return Vector3(to.x, 0, to.y)


# --- What it is made for --------------------------------------------------------------------

## Everything there is to know about the ground at a spot, see above. far: how many metres of "ahead".
func at(p: Vector3, far := 12.0) -> Dictionary:
	for l in lifts:
		if absf(p.x - l.at.x) < 1.5 and absf(p.z - l.at.y) < 1.5 and absf(l.y - p.y) < 1.2:
			return _told("lift", l.y, Vector3.FORWARD, 3.0, Vector2(1.5, 1.5), 0.0, [], "a lift")
	for o in _big:
		if not o.area.has_point(Vector2(p.x, p.z)):
			continue
		var hit := _under(o, p + Vector3(0, 0.3, 0))
		if hit.is_empty() or p.y - hit.y > 3.0:
			continue
		if hit.has("deck"):
			var d: Dictionary = hit.deck
			var h: Dictionary = o.form.hubs[d.hub]
			var v: Vector2 = Vector2(p.x - o.at.x, p.z - o.at.z) - h.at
			var out: float = o.form.reach(d, v.angle())
			var round_it := v.orthogonal().normalized()
			return _told("floor", d.y, Vector3(round_it.x, 0, round_it.y), out - d["in"], Vector2(v.length() - d["in"], out - v.length()), 0.0, [], "%s, floor %d" % [o.b.name, int(d.i) + 1])
		var w: Dictionary = hit.way
		var n: int = w.pts.size()
		var a: Vector3 = w.pts[hit.i]
		var b: Vector3 = w.pts[(hit.i + 1) % n]
		var ahead := []
		var i: int = hit.i + 1
		var gone := 0.0
		while gone < far and (w.get("ring", false) or i < n):
			var q: Vector3 = w.pts[i % n]
			gone += q.distance_to(w.pts[(i - 1) % n])
			ahead.append(q + o.at)
			i += 1
			if i > hit.i + n:
				break
		var told := _told(w.kind, hit.y, (b - a).normalized(), w.wide, Vector2(w.wide * 0.5 + hit.side, w.wide * 0.5 - hit.side), (b.y - a.y) / maxf(Vector2(b.x - a.x, b.z - a.z).length(), 0.01), ahead, o.b.name)
		told.push = _belt(hit)
		return told
	var here := Vector2(p.x, p.z)
	for r in Streets.all(_world):
		if r.has_point(here) and p.y < 1.0:
			var long := r.size.x > r.size.y
			var to: float = r.end.x if long else r.end.y
			var ahead := []
			for k in range(1, int(far / 3.0) + 1):
				var q := (p.x if long else p.z) + k * 3.0
				if q < to:
					ahead.append(Vector3(q, 0, r.get_center().y) if long else Vector3(r.get_center().x, 0, q))
			var side: float = (here - r.get_center()).y if long else -(here - r.get_center()).x
			var wide: float = minf(r.size.x, r.size.y)
			var told := _told("street", 0.0, Vector3.RIGHT if long else Vector3.BACK, wide, Vector2(wide * 0.5 + side, wide * 0.5 - side), 0.0, ahead, "a street")
			told.push = _world.buildings.moving.push(p)
			return told
	return _told("ground", 0.0, Vector3.FORWARD, 100.0, Vector2(50, 50), 0.0, [], "the floor")


func _told(on: String, y: float, along: Vector3, wide: float, edges: Vector2, steep: float, ahead: Array, called: String) -> Dictionary:
	var kind: Dictionary = USES[on]
	return {"on": on, "y": y, "along": along, "up": along.cross(Vector3.UP).cross(along).normalized(), "wide": wide, "left": edges.x, "right": edges.y, "steep": steep, "grip": kind.grip, "strong": kind.strong,
		"carries": kind.carries.filter(func(u: String) -> bool: return wide >= NEEDS.get(u, 0.0)), "air": Mega.HEAD if on in ["ramp", "link", "lift"] else 6.0, "ahead": ahead, "name": called, "push": Vector3.ZERO}


## Could something of this kind use it? For a word nobody has thought of yet it depends on the room, the weight and how steep it is.
func can(p: Vector3, use: String, wide := 0.0, tons := 0.0) -> bool:
	var s := at(p)
	if wide > s.wide or tons > s.strong:
		return false
	var known: bool = USES.values().any(func(k: Dictionary) -> bool: return k.carries.has(use))
	return s.carries.has(use) if known else s.wide >= 2.0 and absf(s.steep) < 0.2


# --- From one place to another ----------------------------------------------------------------

## One net out of all of it. Every way ends on a floor, on another way or on the ground.
func _connect() -> void:
	changes += 1
	_net.clear()
	_net.quick.clear()
	_kind.clear()
	_ends.clear()
	var id := 0
	for o in _big:
		var f: Mega.Form = o.form
		var rings := []            # [deck, [ids]]
		for d in f.decks:
			var ids := []
			var h: Dictionary = f.hubs[d.hub]
			var n := 36
			for i in n:
				var a := TAU * i / n
				_net.add_point(id, f._on(h, a, f.walk(d, a), d.y) + o.at)
				ids.append(id)
				if i > 0:
					_net.connect_points(id - 1, id)
				id += 1
			_net.connect_points(ids[0], ids[-1])
			rings.append([d, ids])
		var chains := []
		for w in f.ways:
			var ids := []
			for i in w.pts.size():
				if w.pts.size() > 40 and i % 2 == 1 and i < w.pts.size() - 1 and not w.get("ring", false):
					continue
				_net.add_point(id, w.pts[i] + o.at)
				if w.get("belt", 0.0) > 0.0 and Movers.moves(w, i):
					_net.quick[id] = 1.0 + Movers.UP / 1.4
				if not ids.is_empty():
					_net.connect_points(ids[-1], id)
				ids.append(id)
				id += 1
			if w.get("ring", false):
				_net.connect_points(ids[0], ids[-1])
			chains.append([w, ids])
			if w.pts[0].y < 0.3:
				_ends.append(ids[0])
		# ends of ways: onto a floor, or onto another way
		for row: Array in chains:
			var w: Dictionary = row[0]
			for e: int in ([row[1][0], row[1][-1]] if w.kind != "ramp" and not w.get("ring", false) else []):
				var p := _net.get_point_position(e)
				var best := -1
				var near := 7.0
				for q in rings:
					if absf(q[0].y + o.at.y - p.y) < 0.8:
						for k: int in q[1]:
							var far := _net.get_point_position(k).distance_to(p)
							if far < near:
								near = far
								best = k
				for other: Array in chains:
					if other[0].get("ring", false) and w.kind == "bridge":
						for k: int in other[1]:
							var far := _net.get_point_position(k).distance_to(p)
							if far < near:
								near = far
								best = k
				if best >= 0:
					_net.connect_points(e, best)
			if w.kind == "ramp": # it comes past every floor
				for q in rings:
					if q[0].hub != w.hub:
						continue
					var there: Vector3 = f._on(f.hubs[w.hub], q[0].land, f.coil_radius(f.hubs[w.hub], q[0].y), q[0].y) + o.at
					_net.connect_points(_nearest(row[1], there), _nearest(q[1], f._on(f.hubs[w.hub], q[0].land, q[0]["in"] + 1.0, q[0].y) + o.at))
		for l in f.lifts:
			var last := -1
			for y: float in l.stops:
				_net.add_point(id, Vector3(l.at.x, y, l.at.y) + o.at, 1.0)
				_kind[id] = true
				if last >= 0:
					_net.connect_points(last, id)
				last = id
				for row: Array in chains:
					if row[0].kind == "link" and absf(row[0].pts[1].y - y) < 0.2 and Vector2(row[0].pts[1].x, row[0].pts[1].z).distance_to(l.at) < 2.0:
						_net.connect_points(id, row[1][-1])
				id += 1


func _nearest(ids: Array, p: Vector3) -> int:
	var best: int = ids[0]
	for i: int in ids:
		if _net.get_point_position(i).distance_squared_to(p) < _net.get_point_position(best).distance_squared_to(p):
			best = i
	return best


## The way there, from the ground or from up here: [[spot, by lift], ...]. lift: whether they'd take one. Nothing if there is none.
func route(from: Vector3, to: Vector3, lift := true) -> Array:
	if _net.get_point_count() == 0:
		return []
	for id: int in _kind:
		_net.set_point_disabled(id, not lift)
	var a := -1
	if from.y < 0.5: # up from the nearest way in
		for e in _ends:
			if a < 0 or _net.get_point_position(e).distance_to(from) < _net.get_point_position(a).distance_to(from):
				a = e
		var best := INF
		for e in _ends: # and to the tower it's on, if there are more
			var there := _net.get_closest_point(to)
			var ids := _net.get_id_path(e, there)
			if ids.is_empty():
				continue
			var long := _net.get_point_position(e).distance_to(from)
			if long < best:
				best = long
				a = e
	else:
		a = _net.get_closest_point(from)
	var b := _net.get_closest_point(to)
	if a < 0 or b < 0:
		return []
	var out := []
	var ids := _net.get_id_path(a, b)
	for i in ids.size():
		var p := _net.get_point_position(ids[i])
		if _net.quick.has(ids[i]): # keep right, that's the side that goes there
			var way := _net.get_point_position(ids[mini(i + 1, ids.size() - 1)]) - _net.get_point_position(ids[maxi(i - 1, 0)])
			p += Vector3(way.x, 0, way.z).normalized().cross(Vector3.UP) * 0.8
		out.append([p, _kind.has(ids[i])])
	return out


## Somewhere up there worth going to: the edge of a floor, or a street in the air. In the world.
func view(b: Dictionary, rng: RandomNumberGenerator) -> Vector3:
	for o in _big:
		if int(o.b.id) != int(b.id):
			continue
		var f: Mega.Form = o.form
		var d: Dictionary = f.decks[rng.randi() % f.decks.size()]
		var a := rng.randf() * TAU
		return f._on(f.hubs[d.hub], a, f.reach(d, a) - 1.0, d.y) + o.at
	return Vector3.INF


# --- Lifts --------------------------------------------------------------------------------------

func lift_at(p: Vector3) -> Dictionary:
	for l in lifts:
		if Vector2(p.x, p.z).distance_to(l.at) < 5.0:
			return l
	return {}


## who: somebody who needs it for longer than a moment. Whoever stands in it goes first, then whoever called first. If two call it
## to their own floor all the time, it hangs between them.
func call_lift(l: Dictionary, y: float, who := "", inside := false) -> void:
	if who != "":
		var other: Array = l.get("for", [])
		if not other.is_empty() and other[0] != who and other[2] > 0.0 and (other[1] or not inside):
			return
		l.for = [who, inside, 1.0]
	for i in l.stops.size():
		if absf(l.stops[i] - y) < 0.5:
			l.goes_to = i


## They come when somebody waits, and go on when somebody stands in them.
func live(delta: float) -> void:
	if lifts.is_empty():
		return
	var you: Vector3 = _world.player.position if _world.player else Vector3(0, -99, 0)
	for l in lifts:
		if l.has("for"):
			l.for[2] -= delta
		var to: float = l.stops[l.goes_to]
		if absf(to - l.y) > 0.001:
			var left := absf(to - l.y)
			l.speed = move_toward(l.get("speed", 0.0), clampf(left * 1.4, 0.35, 7.0), delta * 5.0)
			l.y = move_toward(l.y, to, l.speed * delta)
			l.waits = 0.0
			continue
		l.speed = 0.0
		l.waits += delta
		var off := Vector2(you.x, you.z).distance_to(l.at)
		var inside: bool = absf(you.x - l.at.x) < 1.35 and absf(you.z - l.at.y) < 1.35 and absf(you.y - l.y) < 0.6
		if inside and l.waits > 1.6:
			var n: int = l.stops.size()
			if l.goes_to >= n - 1:
				l.up = false
			elif l.goes_to <= 0:
				l.up = true
			l.goes_to = clampi(l.goes_to + (1 if l.up else -1), 0, n - 1)
		elif not inside and off < 8.0 and l.waits > 1.0:
			for i in l.stops.size():
				if absf(l.stops[i] - you.y) < 1.0 and i != l.goes_to and off < 5.0:
					l.goes_to = i
