class_name Visitors
extends Node3D
## Small visitors. Somewhere out there somebody sees an owl, or a site has something new, and a small one of it comes
## by here: out of the distance, once around the thing that called it and whatever else it finds interesting, and away
## again. Which ones, when and how often, only the world out there decides, see "call" in life.gd.

const MOST := 3                # at the same time
const APART := 360.0           # seconds between two of the same kind
const QUIET := 60.0            # and between any two
const FROM := 38.0             # metres
const TALL := 0.85
const KEPT := 80
const FLIERS := ["fly", "flutter", "hover", "glide"]


class Visitor extends Node3D:
	var about := ""            # what it is
	var from := ""             # where somebody saw it, in words
	var where := "come"        # come, look, leave
	var stops: Array[Vector2] = []
	var way: PackedVector2Array = []
	var pause := 0.0
	var waited := false        # a while longer, because nobody had time
	var over := 0.0            # how high it moves
	var act := {}
	var time := 0.0
	var home := Vector2.ZERO   # what it goes back to
	var greeted := {}
	var look: VoxelPiece

	func here() -> Vector2:
		return Vector2(position.x, position.z)


var all: Array[Visitor] = []
var book := {}                 # about -> {"times", "from", "met": {who: times}}

var _world: World
var _called := {}              # what -> when, in seconds of this run; "" is anyone
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func setup(world: World) -> void:
	_world = world


## A thing here called one. what: what happened out there, in words. about: what was seen, if not one of the same.
func come(item: Dictionary, what := "", about := "") -> bool:
	if about == "":
		about = World.name_of(item)
	if _world.away or all.size() >= MOST or _clock - _called.get(about, -INF) < APART or _clock - _called.get("", -INF) < QUIET or not Cards.can_make(about) or all.any(func(v: Visitor) -> bool: return v.about == about):
		return false
	_called[about] = _clock
	_called[""] = _clock
	var v := Visitor.new()
	v.about = about
	v.from = Gate.cut(what, 60)
	v.act = Cards.act_of(about)
	if v.act.has("moves"):
		v.act = Acting.made_of(Cards.of(about).get("doing", []), about.hash())
	v.time = _rng.randf() * 10.0
	if flies(about):
		v.over = 1.5
	elif "swim" in Cards.of(about).get("doing", []) or "sea" in Cards.tags_of(about):
		v.over = 0.7
	v.home = World.spot_of(item)
	var recipe := Cards.recipe(about)
	var design := World.design_of(recipe)
	v.look = VoxelPiece.new(design, Design.colors_of(recipe), recipe.name.hash())
	v.look.placed = design.order.size()
	v.look._body.collision_layer = 0
	v.look._body.collision_mask = 0
	v.look.scale = Vector3.ONE * TALL / (maxi(design.size.y, maxi(design.size.x, design.size.z)) * Design.CUBE)
	v.add_child(v.look)
	var side := Vector2.from_angle(_rng.randf() * TAU)
	v.position = _up(v.home + side * FROM, v.over)
	# Once around what called it, and then whatever else stands there.
	var area := World.area_of(item)
	v.stops.append(_world.ground.nearest_free(v.home + side * (area.size.length() * 0.5 + 0.9)))
	v.stops.append(_world.ground.nearest_free(v.home + side.rotated(2.2) * (area.size.length() * 0.5 + 0.9)))
	var near := _world.items_in(Rect2(v.home, Vector2.ZERO).grow(14.0))
	for i in mini(near.size(), _rng.randi_range(1, 3)):
		var other: Dictionary = near[_rng.randi() % near.size()]
		var away := (v.home - World.spot_of(other)).normalized() if World.spot_of(other).distance_to(v.home) > 0.5 else side
		v.stops.append(_world.ground.nearest_free(World.spot_of(other) + away * (World.area_of(other).size.length() * 0.5 + 0.8)))
	v.way = [v.stops.pop_front()]
	all.append(v)
	add_child(v)
	var row: Dictionary = book.get(about, {"times": 0, "from": "", "met": {}})
	row.times += 1
	if v.from != "":
		row.from = v.from
	book.erase(about)
	book[about] = row
	if book.size() > KEPT:
		book.erase(book.keys()[0])
	return true


static func flies(about: String) -> bool:
	return Cards.of(about).get("doing", []).any(func(d: String) -> bool: return d in FLIERS) or "sky" in Cards.tags_of(about) or Cards.of(about).get("plan", "") == "owl"


static func _up(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	_clock += delta
	for v in all.duplicate():
		_live(v, delta)


func _live(v: Visitor, delta: float) -> void:
	v.time += delta
	if v.pause > 0.0:
		v.pause -= delta
		if v.pause <= 0.0:
			_on(v)
	elif v.way.is_empty():
		if v.where == "leave":
			all.erase(v)
			v.queue_free()
			return
		v.where = "look"
		v.pause = _rng.randf_range(8.0, 20.0)
	var pace := 0.0
	if not v.way.is_empty():
		var to := v.way[0] - v.here()
		var speed: float = clampf(v.act.get("speed", 0.7), 0.35, 1.5) * (1.0 if v.where == "look" else 1.9)
		pace = speed
		if to.length() < maxf(speed * delta, 0.12):
			v.way.remove_at(0)
		else:
			var dir := to.normalized()
			var step := v.here() + dir * speed * delta
			v.position = _up(step, v.position.y)
			v.rotation.y = lerp_angle(v.rotation.y, atan2(-dir.x, -dir.y), 1.0 - exp(-3.5 * delta))
	# It moves the way the big ones do.
	var t: float = v.time * v.act.get("rate", 2.0)
	var busy := 1.0 if pace > 0.0 or v.over > 0.0 else 0.25
	v.position.y = v.over + (sin(t) * (0.06 + 0.5 * v.act.get("bob", 0.1)) if v.over > 0.0 else 0.0) + absf(sin(t)) * (v.act.get("hops", 0.0) + (0.05 if v.over <= 0.0 else 0.0)) * busy
	v.look.rotation = Vector3(sin(t * 0.7) * 0.06, sin(t) * 0.14 * minf(v.act.get("weave", 0.4), 1.6), sin(t + 0.8) * (0.05 + v.act.get("roll", 0.05))) * busy


func _on(v: Visitor) -> void:
	if v.stops.is_empty() and v.greeted.is_empty() and not v.waited:
		v.waited = true
		v.pause = _rng.randf_range(60.0, 110.0)
		return
	if v.stops.is_empty():
		v.where = "leave"
		v.way = [v.here() + (v.here() - v.home).normalized().rotated(_rng.randf_range(-0.6, 0.6)) * FROM if v.here().distance_to(v.home) > 0.3 else v.here() + Vector2(FROM, 0)]
		return
	var to: Vector2 = v.stops.pop_front()
	var path := _world.ground.path(v.here(), to)
	v.way = path if not path.is_empty() else PackedVector2Array([to])


## The nearest one that has arrived, for somebody who hasn't met it yet.
func for_whom(who: String, at: Vector2, reach: float) -> Visitor:
	var best: Visitor
	for v in all:
		if v.where == "look" and not v.greeted.has(who) and v.here().distance_to(at) < reach and (best == null or v.here().distance_to(at) < best.here().distance_to(at)):
			best = v
	return best


func met(v: Visitor, who: String) -> int:
	v.greeted[who] = true
	var row: Dictionary = book.get(v.about, {"times": 1, "from": v.from, "met": {}})
	row.met[who] = int(row.met.get(who, 0)) + 1
	return row.met[who]


# --- Keeping --------------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return book.duplicate(true)


func from_data(d: Variant) -> void:
	book = {}
	if not d is Dictionary:
		return
	for about: Variant in d:
		var row: Variant = d[about]
		if about is String and row is Dictionary and (row.get("times") is float or row.get("times") is int) and row.get("from") is String and row.get("met") is Dictionary and book.size() < KEPT:
			var met_by := {}
			for who: String in ["cat", "raccoon"]:
				if row.met.get(who) is float or row.met.get(who) is int:
					met_by[who] = int(row.met[who])
			book[about] = {"times": int(row.times), "from": row.from.left(60), "met": met_by}
