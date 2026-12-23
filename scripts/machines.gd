class_name Machines
extends Node3D
## The machines that stand in the world, running. What moves in the picture and what moves whoever stands on it is the same thing: a deck is
## in one place now and was in another one a moment ago, and everybody on it goes the same way. So whatever he thinks up next works for you and for
## the animals alike.

const FAR := 75.0

var all: Array[Dictionary] = []  # {"id", "b", "w", "c": Vector3, "node", "parts": [{"p", "node", "was", "now"}], "t", "goes": 0 to 1, "press", "loaded", "beat", "rang", "born"}

var _world: World
var _delta := 0.016


func setup(world: World) -> void:
	_world = world


## After something was built, changed or torn down.
func renew() -> void:
	var left: Array[Dictionary] = []
	var had := {}
	for m in all:
		if _world.buildings.list.any(func(b: Dictionary) -> bool: return is_same(b, m.b) and _runs(b) and b.plan.work == m.w):
			left.append(m)
			had[m.id] = true
		else:
			m.node.queue_free()
	all = left
	for b in _world.buildings.list:
		if _runs(b) and not had.has(int(b.id)):
			_add(b)


static func _runs(b: Dictionary) -> bool:
	return b.phase == "done" and b.plan.get("work", {}).get("form", "") == "machine"


func _add(b: Dictionary) -> void:
	var w: Dictionary = b.plan.work
	var mid := Blueprint.area_of(b.plan).get_center()
	var node := Node3D.new()
	node.position = Vector3(mid.x, 0, mid.y)
	add_child(node)
	var colors: Array = b.plan.manner.colors.map(func(c: Variant) -> Color: return Manner.quiet(Color(str(c))))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(b.plan.seed)
	var parts := []
	for p: Dictionary in Machine.parts(w, colors, Monument.matter_of(w, colors), rng):
		var one := Node3D.new()
		if not VoxelPiece.skip_meshes:
			var i := MultiMeshInstance3D.new()
			i.multimesh = Buildings.Shown._multimesh(p.rows)
			i.material_override = preload("res://scenes/building.tres")
			i.layers = 1 | 16
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i.visibility_range_end = Tiles.FAR + 25.0
			one.add_child(i)
		node.add_child(one)
		var at := Machine.pose(p, w, 0.0, {})
		one.transform = at
		parts.append({"p": p, "node": one, "was": at, "now": at})
	all.append({"id": int(b.id), "b": b, "w": w.duplicate(true), "c": node.position, "node": node, "parts": parts, "t": 0.0, "goes": 0.0, "press": 0.0, "loaded": 0.0, "beat": -1, "rang": [9.0, 9.0, 9.0, 9.0, 9.0, 9.0], "born": 0.0})


func by_id(id: int) -> Dictionary:
	for m in all:
		if m.id == id:
			return m
	return {}


## The one that stands around there.
func at(p: Vector2, more := 1.5) -> Dictionary:
	var best := {}
	var near := INF
	for m in all:
		var far := Vector2(m.c.x, m.c.z).distance_to(p)
		if far < near and far < Machine.foot(m.w) + more:
			near = far
			best = m
	return best


static func deck_of(m: Dictionary) -> Dictionary:
	for one: Dictionary in m.parts:
		if one.p.has("deck"):
			return one
	return {}


## The deck under somebody: {"m", "one", "top"}. A deck higher up than a step isn't under anybody.
func under(p: Vector3, step := 0.6) -> Dictionary:
	for m in all:
		if absf(p.x - m.c.x) > 6.0 or absf(p.z - m.c.z) > 6.0:
			continue
		var one := deck_of(m)
		if one.is_empty():
			continue
		var d: Dictionary = one.p.deck
		var local: Vector3 = one.now.affine_inverse() * (p - m.c)
		if Vector2(local.x, local.z).length() > d.r if d.round else (absf(local.x) > d.r or absf(local.z) > d.get("long", d.r)):
			continue
		var top: float = (one.now * Vector3(local.x, d.top, local.z)).y
		if p.y > top - step:
			return {"m": m, "one": one, "top": top}
	return {}


func floor_at(p: Vector3) -> float:
	if all.is_empty():
		return 0.0
	var u := under(p)
	return u.top if not u.is_empty() else 0.0


## Where a deck takes whoever stands on it, in metres a second.
func push(p: Vector3) -> Vector3:
	if all.is_empty():
		return Vector3.ZERO
	var u := under(p)
	if u.is_empty() or p.y > u.top + 0.4:
		return Vector3.ZERO
	var there: Vector3 = u.one.now * (u.one.was.affine_inverse() * (p - u.m.c)) - (p - u.m.c)
	return Vector3(there.x, 0.0, there.z) / maxf(_delta, 0.001)


## How far the deck turned a moment ago.
static func turned(on: Dictionary) -> float:
	return (on.one.now.basis * on.one.was.basis.inverse()).get_euler().y if on.one.p.deck.round else 0.0


## Can one get on, or off, right now?
static func is_ready(m: Dictionary) -> bool:
	match m.w.does:
		"lifts": return Machine.risen(m.w, m.t) < 0.02
		"swings": return absf(Machine.leaned(m.w, m.t)) * m.get("swing", 1.0) < 0.12
	return true


func _somebody_on(m: Dictionary) -> bool:
	if _world.player and not _world.player.seated:
		var u := under(_world.player.position)
		if not u.is_empty() and is_same(u.m, m) and _world.player.position.y < u.top + 0.35:
			return true
	return _world.minds().any(func(one: CatMind) -> bool: return one.architect.operating.is_on(m))


func live(delta: float) -> void:
	if all.is_empty() or delta <= 0.0:
		return
	_delta = delta
	var from := _world.viewer()
	for m in all:
		m.born += delta
		var on := _somebody_on(m)
		var wants := 1.0
		if m.w.power == "weight" and not on and (m.w.does != "lifts" or Machine.risen(m.w, m.t) < 0.01):
			wants = 0.0
		elif m.w.power == "wind": # it breathes
			wants = 0.86 + 0.14 * sin(m.born * 0.31 + m.id) * sin(m.born * 0.13)
		m.goes = move_toward(m.goes, wants, delta * 0.45)
		m.swing = m.goes
		m.t += delta * (m.goes if m.w.does != "swings" else 1.0) # a swing that is pushed less doesn't get slower, only smaller
		for i in 6:
			m.rang[i] += delta
		if m.w.does == "throws":
			_spring(m, on, delta)
		elif m.w.does == "rings":
			_ring(m)
		var near: bool = from.distance_to(m.c) < FAR
		for one: Dictionary in m.parts:
			if not near and not one.p.has("deck"):
				continue
			one.was = one.now
			one.now = Machine.pose(one.p, m.w, m.t, m)
			if near:
				one.node.transform = one.now if m.born > 1.0 else one.now.scaled_local(Vector3.ONE * maxf(ease(minf(m.born, 1.0), 0.3), 0.01))


## It waits a moment, goes down, and lets go.
func _spring(m: Dictionary, on: bool, delta: float) -> void:
	m.loaded = m.loaded + delta if on else 0.0
	if m.loaded <= 0.0:
		m.press = move_toward(m.press, 0.0, delta * 7.0)
		return
	m.press = smoothstep(0.35, 0.95, m.loaded)
	if m.loaded < 1.05:
		return
	m.loaded = 0.0
	m.press = 0.0
	var high := Machine.throws(m.w)
	var u := under(_world.player.position) if _world.player else {}
	if not u.is_empty() and is_same(u.m, m) and _world.player.position.y < u.top + 0.4:
		_world.player.thrown(high)
	for one in _world.minds():
		if one.architect.operating.is_on(m):
			one.architect.operating.thrown(high)
	_world.sounds.cube(m.c)
	_world.sounds.note(m.c + Vector3(0, 1, 0), {"wood": 0.5, "bright": 0.75, "low": -6}, 4.0, 0.6)


func _ring(m: Dictionary) -> void:
	var beat := floori(m.t / Machine.BEAT)
	if beat == m.beat:
		return
	m.beat = beat
	var which := int(m.w.tune[posmod(beat, 12)])
	if which < 0 or m.goes < 0.1:
		return
	m.rang[which] = 0.0
	if _world.player and m.c.distance_to(_world.player.position) < 30.0:
		_world.sounds.note(m.c + Vector3(0, m.w.tall - 1.0, 0), {"wood": 0.0, "bright": 1.0, "low": 5}, [0, 2, 4, 7, 9, 12][which], 1.4, 0.5)
