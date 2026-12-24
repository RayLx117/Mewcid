class_name Bonds
extends Node3D
## Things that have to do with each other. When both are here, a small one of the first comes out and goes to the
## other one: around and around, or for a visit, or after it, and it ducks. Then it goes home again. Nobody placed them for
## that, and if the other one is missing, somebody might want to make it.

signal met(item: Dictionary, other: Dictionary)

const MOST := 6                # small ones on their way at the same time
const REACH := 46.0            # metres to the other one
const SEEN := 34.0             # only where you or an animal could see it
const TALL := 0.6
const LOOKS := 1.0             # seconds between two looks around


class Small extends Node3D:
	var item: Dictionary       # the thing that has the bond
	var home: Dictionary       # where it comes out
	var to: Dictionary
	var how := ""
	var where := "out"         # out, there, back
	var way: PackedVector2Array = []
	var time := 0.0
	var left := 0.0
	var size := 0.0            # comes out small, goes in small
	var over := 0.0
	var angle := 0.0
	var act := {}
	var look: VoxelPiece

	func here() -> Vector2:
		return Vector2(position.x, position.z)


var all: Array[Small] = []
var times := {}                # item id -> how often they have met since the game began

var _world: World
var _next := {}                # item id -> when the next one goes, in seconds of this run
var _clock := 0.0
var _look := 0.0
var _rng := RandomNumberGenerator.new()


func setup(world: World) -> void:
	_world = world


## The nearest one of what it belongs with, or {}.
func other_of(item: Dictionary) -> Dictionary:
	var name: String = item.bond["with"]
	var best := {}
	var near := REACH
	var here := World.spot_of(item)
	for other: Dictionary in _world.items_in(Rect2(here, Vector2.ZERO).grow(REACH)):
		if other.type == "piece" and not other.has("unfinished") and not other.has("lifted") and not is_same(other, item) and is_one(other, name) and World.spot_of(other).distance_to(here) < near:
			near = World.spot_of(other).distance_to(here)
			best = other
	return best


## A barn owl is an owl, too.
static func is_one(item: Dictionary, name: String) -> bool:
	var its := World.name_of(item).to_lower()
	name = name.to_lower()
	return its == name or its.ends_with(" " + name) or Cards.of(World.name_of(item)).get("plan", "") == name


func _process(delta: float) -> void:
	tick(minf(delta, 0.1))


func tick(delta: float) -> void:
	_clock += delta
	_look -= delta
	if _look <= 0.0 and _world and _world.player:
		_look = LOOKS
		_who_goes()
	for s: Small in all.duplicate():
		_live(s, delta)


func _who_goes() -> void:
	if all.size() >= MOST or _world.away:
		return
	var eyes := _world.walkers()
	var could := []
	for item: Dictionary in _world.items:
		if item.has("bond") and not item.has("lifted") and _next.get(int(item.id), 0.0) <= _clock and eyes.any(func(e: Vector2) -> bool: return e.distance_to(World.spot_of(item)) < SEEN) and not all.any(func(s: Small) -> bool: return is_same(s.item, item)):
			could.append(item)
	if could.is_empty():
		return
	var item: Dictionary = could[_rng.randi() % could.size()]
	_next[int(item.id)] = _clock + _rng.randf_range(35.0, 100.0)
	var other := other_of(item)
	if not other.is_empty():
		go(item, other)


func go(item: Dictionary, other: Dictionary) -> Small:
	var s := Small.new()
	s.item = item
	s.how = item.bond.how
	var turned: bool = Bond.HOWS[s.how].get("comes", false)
	s.home = other if turned else item
	s.to = item if turned else other
	s.how = {"flee": "chase", "host": "visit"}.get(s.how, s.how)
	var name := World.name_of(s.home)
	s.act = Cards.act_of(name)
	if s.act.has("moves"):
		s.act = Acting.made_of(Cards.of(name).get("doing", []), name.hash())
	s.time = _rng.randf() * 10.0
	s.angle = _rng.randf() * TAU
	if s.how == "circle" or Visitors.flies(name):
		s.over = clampf(s.to.get("tall", 1.0) * 0.6, 0.8, 2.6)
	if not VoxelPiece.skip_meshes:
		var design := World.design_of(s.home.recipe)
		s.look = VoxelPiece.new(design, Design.colors_of(s.home), name.hash())
		s.look.placed = design.order.size()
		s.look._body.collision_layer = 0
		s.look._body.collision_mask = 0
		s.look.scale = Vector3.ONE * TALL / (maxi(design.size.y, maxi(design.size.x, design.size.z)) * design.cube)
		s.add_child(s.look)
	var from := _edge(s.home, World.spot_of(s.to))
	s.position = Vector3(from.x, s.over, from.y)
	s.scale = Vector3.ONE * 0.02
	s.way = _path(s, from, _edge(s.to, from))
	all.append(s)
	add_child(s)
	return s


## The spot next to a thing, on the side of somebody.
func _edge(item: Dictionary, side: Vector2, more := 0.45) -> Vector2:
	var at := World.spot_of(item)
	var dir := (side - at).normalized() if side.distance_to(at) > 0.1 else Vector2.RIGHT
	return at + dir * (World.area_of(item).size.length() * 0.5 + more)


func _path(s: Small, from: Vector2, to: Vector2) -> PackedVector2Array:
	if s.over > 0.0:
		return PackedVector2Array([to])
	var path := _world.ground.path(_world.ground.nearest_free(from), _world.ground.nearest_free(to))
	return path if not path.is_empty() else PackedVector2Array([to])


func _live(s: Small, delta: float) -> void:
	s.time += delta
	if _world.by_id(int(s.item.get("id", 0))).is_empty() or _world.by_id(int(s.to.id)).is_empty() or _world.by_id(int(s.home.id)).is_empty() or not s.item.has("bond"):
		s.where = "back"
		s.way = PackedVector2Array()
	var speed: float = clampf(s.act.get("speed", 0.8), 0.6, 1.6) * (1.5 if s.how == "chase" and s.where == "out" else 1.0)
	match s.where:
		"out", "back":
			var ends := s.where == "back" and s.way.is_empty()
			s.size = move_toward(s.size, 0.0 if ends else 1.0, delta * 1.4)
			if ends and s.size <= 0.0:
				all.erase(s)
				s.queue_free()
				return
			if not s.way.is_empty() and _walk(s, s.way[0], speed, delta):
				s.way.remove_at(0)
				if s.way.is_empty() and s.where == "out":
					_arrives(s)
		"there":
			s.size = move_toward(s.size, 1.0, delta * 1.4)
			s.left -= delta
			_is_there(s, speed, delta)
			if s.left <= 0.0:
				s.where = "back"
				s.way = _path(s, s.here(), _edge(s.home, s.here(), 0.2))
	var t: float = s.time * s.act.get("rate", 2.0)
	s.scale = Vector3.ONE * maxf(s.size, 0.02)
	s.position.y = s.over + (sin(t) * 0.12 if s.over > 0.0 else absf(sin(t)) * (0.05 + s.act.get("hops", 0.0)))
	if s.look:
		s.look.rotation = Vector3(sin(t * 0.7) * 0.06, sin(t) * 0.14, sin(t + 0.8) * 0.08)


## True when it's there.
func _walk(s: Small, to: Vector2, speed: float, delta: float) -> bool:
	var way := to - s.here()
	if way.length() < maxf(speed * delta, 0.1):
		return true
	var dir := way.normalized()
	var at := s.here() + dir * speed * delta
	s.position.x = at.x
	s.position.z = at.y
	s.rotation.y = lerp_angle(s.rotation.y, atan2(-dir.x, -dir.y), 1.0 - exp(-4.0 * delta))
	return false


func _arrives(s: Small) -> void:
	s.where = "there"
	s.left = {"circle": 40.0, "chase": 5.0, "visit": 9.0, "live": 24.0, "friend": 14.0}[s.how] * _rng.randf_range(0.8, 1.3)
	s.angle = (s.here() - World.spot_of(s.to)).angle()
	times[int(s.item.id)] = times.get(int(s.item.id), 0) + 1
	_world.life.feels(s.to, s.how)
	met.emit(s.item, s.to)


func _is_there(s: Small, speed: float, delta: float) -> void:
	var far := World.area_of(s.to).size.length() * 0.5
	match s.how:
		"circle":
			s.angle += delta * speed * 1.1 / (far + 0.9)
			_put(s, far + 0.9)
		"chase": # quickly around, once this way, once that way
			s.angle += delta * speed * 2.6 / (far + 0.6) * (1.0 if fmod(s.left, 3.2) > 1.3 else -1.0)
			_put(s, far + 0.6)
		"visit":
			s.angle += delta * 0.25
			_put(s, far + 0.35 + 0.15 * sin(s.time * 2.0))
		"friend":
			s.angle += delta * 0.5
			_put(s, far + 0.55)
	if int(s.left / 3.0) != int((s.left + delta) / 3.0):
		_world.life.feels(s.to, s.how)


func _put(s: Small, far: float) -> void:
	var was := s.here()
	var want := World.spot_of(s.to) + Vector2.from_angle(s.angle) * far
	var at := was.lerp(want, 0.2)
	s.position.x = at.x
	s.position.z = at.y
	if at.distance_to(was) > 0.002:
		var dir := (at - was).normalized()
		s.rotation.y = lerp_angle(s.rotation.y, atan2(-dir.x, -dir.y), 0.12)
