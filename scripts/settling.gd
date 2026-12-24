class_name Settling
extends RefCounted
## How a world gets lived in. An animal lays floors in the places it likes, goes far out to begin again where nobody
## has been, takes up what it once gave up on, and builds on to old things it loves.

const KINDS := ["floor", "leave", "finish", "extend", "runner"]
const STATES := ["leave"]                      # standing somewhere
const GOING := ["floor_go", "floor", "leave_go", "runner_go", "runner"]
const SPEED := 9.0                             # tiles a second
const ADDS := ["on top", "on top", "all over", "all over", "with wings", "on wheels", "on legs", "tower"]

var counts := {}              # what it has done so far, for the checks

var _m: CatMind
var _since := {}
var _part := {}
var _order: Array = []        # tiles, in the order they're laid
var _done := 0.0
var _hums := 0
var _corner := 0.0            # as far as it goes before it turns, in metres
var _hall := {}               # the carpet it is unrolling


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


func _ago(kind: String) -> float:
	return _f().age - _since.get(kind, 0.0)


func wish(w: Dictionary) -> void:
	var f := _f()
	var up := func(v: float) -> float: return maxf(v, 0.0)
	if _m.job.is_empty() and _ago("floor") > 240.0 and not _bare_place().is_empty():
		w.floor = (6.0 if _begun(_bare_place()) else 2.8) * (1.0 + clampf(_ago("floor") / Feelings.LONG_AGO, 0.0, 1.5)) * up.call(0.7 + 0.3 * f.who.patient + 0.3 * f.now.calm)
	if _m.job.is_empty() and _ago("runner") > (600.0 if _m.whose == "cat" else 300.0) and not (_m.whose == "cat" and _m._world.friend) and (not _unfinished_hall().is_empty() or not _m._world.halls.worth_it(_m._order).is_empty()):
		w.runner = 2.6 * (1.0 + clampf(_ago("runner") / Feelings.LONG_AGO, 0.0, 1.5)) * up.call(0.7 + 0.5 * f.who.tidy + 0.2 * f.now.calm)
	var ruin := _ruin() if _ago("finish") > 240.0 else {}
	if not ruin.is_empty() and (_ago("finish") > 900.0 and f.now.joy > -0.1 or ruin.has("for_you")):
		w.finish = (7.0 if ruin.has("for_you") else 1.7) * (1.0 + clampf(_ago("finish") / Feelings.LONG_AGO, 0.0, 2.0)) * up.call(0.5 + 0.5 * f.who.patient + 0.4 * f.now.pride + 0.3 * f.now.joy)
	if _ago("extend") > 1300.0 and not _loved().is_empty():
		w.extend = 1.6 * (1.0 + clampf(_ago("extend") / Feelings.LONG_AGO, 0.0, 2.0)) * up.call(0.6 + 0.6 * f.now.interest + 0.3 * f.who.playful)
	# It needs a change: everything here is known, or somebody hurt it, or it simply wonders what is out there.
	if _ago("leave") > 9000.0 and _m._order.my_parts().size() >= 5 and not _m._world.strain.is_full and not _m._around_player(8.0):
		w.leave = 1.4 * up.call(0.35 + 0.5 * f.who.open - 0.5 * f.now.interest + 0.5 * f.you.hurt + 0.4 * f.them.hurt)


## False if it comes to nothing.
func start(what: String) -> bool:
	_since[what] = _f().age
	match what:
		"floor":
			_part = _bare_place()
			if _part.is_empty():
				return false
			if not _begun(_part):
				_plan()
			_order = Flooring.order_of(_part.floor, Order.door(_part))
			_m._world.floors.hold(_part.floor)
			var door := _m._world.ground.nearest_free(Order.door(_part))
			if _m._world.ground.path(_m._here(), door).is_empty(): # there is another way in
				door = _m._world.ground.nearest_free(Order.area(_part).get_center())
			_go("floor_go", door)
		"leave":
			_part = _m._order.start_far(_m._rng)
			if _part.is_empty():
				return false
			_go("leave_go", Order.door(_part))
		"runner":
			_hall = _unfinished_hall()
			if _hall.is_empty():
				var ends := _m._world.halls.worth_it(_m._order)
				var plan := _m._world.halls.plan(ends[0], ends[1], _m._order, _m._rng) if not ends.is_empty() else {}
				if plan.is_empty():
					return false
				_m._world.halls.add(plan)
				if plan.runs.is_empty():
					return false # there is one already, it only had to notice
				_hall = plan
			_go("runner_go", Halls.at_length(_hall, _hall.laid)[0])
		"finish": return _take_up_again(_ruin())
		"extend": return _build_on(_loved())
	counts[what] = counts.get(what, 0) + 1
	return true


func _go(state: String, to: Vector2) -> void:
	_m.doing = state
	_m._go(_m._world.ground.nearest_free(to))


func next(doing: String) -> void:
	match doing:
		"floor_go":
			_done = _part.floor.laid
			_follow()
		"floor":
			if _done >= _order.size():
				_floor_is_done()
			else:
				_follow()
		"runner_go", "runner":
			if _hall.laid >= Halls.long_of(_hall) - 0.1 or not _m._world.halls.list.has(_hall):
				_hall_is_done()
				return
			# From corner to corner, right behind the roll.
			var s := 0.0
			var to := Vector2.INF
			for run: Array in _hall.runs:
				var points := Halls.corners(run)
				for i in points.size():
					s += points[i].distance_to(points[i - 1]) if i > 0 else 0.0
					if s > _hall.laid + 0.9 and not to.is_finite():
						to = points[i]
						_corner = s
			if not to.is_finite():
				_m._world.halls.unroll(_hall, INF)
				_hall_is_done()
				return
			_m.doing = "runner"
			_m._go(_m._world.ground.nearest_free(to))
			if doing == "runner" and _m._here().distance_to(to) < 1.4: # it's there, and the rest of the roll with it
				_m._world.halls.unroll(_hall, _corner)
		"leave_go":
			_m._be("leave", _m._rng.randf_range(9.0, 16.0))
			_f().feel("it went where nobody has been", {"interest": 0.45, "calm": 0.25, "safety": -0.08}, "I walked until the tower was small. Nobody has been here. I'm starting again from here.")
		_:
			_m._rest()


## The tiles come down around it while it walks along with them.
func tick(delta: float) -> void:
	if _m.doing == "runner" and not _hall.is_empty():
		_unroll()
		return
	if _m.doing != "floor" or _part.is_empty():
		return
	var before := int(_done)
	_done = minf(_done + delta * SPEED * _m._look.walk, _order.size())
	for i in range(before, int(_done)):
		_m._world.floors.lay(_part.floor, _order[i])
	_part.floor.laid = int(_done)
	_hums += int(_done) - before
	if _hums > 12:
		_hums = 0
		var at := Flooring.spot_of(Flooring.tile_at(_part.floor, _order[mini(int(_done), _order.size() - 1)]))
		_m._world.sounds.cube(Vector3(at.x, 0.0, at.y))


func to_data() -> Dictionary:
	return _since.duplicate()


func from_data(d: Variant) -> void:
	if d is Dictionary:
		for kind: String in KINDS:
			if d.get(kind) is float and is_finite(d[kind]):
				_since[kind] = d[kind]


func look_at() -> Vector3:
	if _m.doing == "leave":
		var a := _f().age * 0.35
		return _m.cat.position + Vector3(cos(a) * 9.0, 1.0, sin(a) * 9.0)
	return Vector3.INF


# --- Long carpets --------------------------------------------------------------------------

func _unfinished_hall() -> Dictionary:
	for h in _m._world.halls.list:
		if (h.by == _m.whose or _m.whose == "raccoon") and h.laid < Halls.long_of(h) - 0.1:
			return h
	return {}


## The roll goes ahead of it, a step away.
func _unroll() -> void:
	var here := _m._here()
	var to: float = _hall.laid
	for i in 12: # as far as it has come along
		var next := to + 0.1
		var spot: Vector2 = Halls.at_length(_hall, next)[0]
		if spot.distance_to(here) > 1.0:
			break
		to = next
	if to > _hall.laid:
		if floorf(to) != floorf(_hall.laid):
			_m._world.sounds.cube(Vector3(here.x, 0.0, here.y))
		_m._world.halls.unroll(_hall, to)


func _hall_is_done() -> void:
	var f := _f()
	var names := []
	for id: int in [_hall.a, _hall.b]:
		var p := _m._order.part(id)
		names.append("the tower" if p.is_empty() else "\"%s\"" % p.name)
	if _hall.get("open", false):
		f.feel("it opened one place into the next", {"pride": 0.18, "calm": 0.2, "joy": 0.1}, "%s and %s were neighbors with their backs to each other. Now I can walk straight through.|There's an opening between %s and %s now. It feels bigger on both sides." % [names[0], names[1], names[0], names[1]])
	elif not _hall.get("ins", []).is_empty():
		f.feel("it opened another side", {"pride": 0.18, "calm": 0.2, "joy": 0.06}, "I always had to go around. So \"%s\" has a second way in now." % _m._order.part(int(_hall.ins[0][0])).get("name", "it"))
	else:
		f.feel("it rolled out a long carpet", {"pride": 0.2, "calm": 0.22, "joy": 0.08}, "I always walk from %s to %s. Now there's a carpet for that.|My feet knew the way from %s to %s already. The carpet only makes it true." % [names[0], names[1], names[0], names[1]])
	if f.now.joy > 0.25:
		f.say("it's so soft!|i like this carpet.", "happy", 0.4)
	_hall = {}
	_m._rest()


# --- Floors --------------------------------------------------------------------------------

func _begun(p: Dictionary) -> bool:
	return p.has("floor") and int(p.floor.laid) < Flooring.size_of(p.floor)


## The place that should get a floor next: one it began, or the one it loves most that has none. If all have one,
## maybe one it is tired of.
func _bare_place() -> Dictionary:
	var best := {}
	var top := 0.0
	for p in _m._order.my_parts():
		if _begun(p):
			return p
		if p.kind == "yard" or (p.has("floor") and _f().age - p.floor.get("since", 0.0) < 16000.0):
			continue
		var things := _m._order.members(p)
		if things.size() < 3 and p.kind != "home":
			continue
		var love := 0.6
		for item in things:
			love += item.fondness
		if p.has("floor"):
			love *= 0.25
		if love > top:
			top = love
			best = p
	return best


func _plan() -> void:
	var things: Array = _m._order.members(_part).filter(func(i: Dictionary) -> bool: return not i.has("unfinished"))
	things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fondness > b.fondness)
	things = things.slice(0, 4)
	# A picture it saw out there can lie on the ground as well as hang on a wall.
	var finds: Array = _m._world.finds.values()
	if not finds.is_empty():
		var find: Dictionary = finds[_m._rng.randi() % finds.size()]
		if find.get("recipe") is Dictionary and find.recipe.has("name"):
			things.append({"recipe": find.recipe, "fondness": find.get("liking", 0.3) - 0.6, "colors": find.recipe.get("colors", [])})
	var old: Dictionary = _part.get("floor", {})
	_part.floor = Flooring.plan(Order.area(_part), Color(str(_part.color)), things, _m._order.eye, _m._rng, "" if old.is_empty() else old.how + old.of)
	if _part.has("paints"):
		_part.floor.colors = Flooring.from_paints(_part.paints)[0]
	_part.floor.since = _f().age


func _follow() -> void:
	_m.doing = "floor"
	for ahead: int in [40, 15, 80, 120]:
		var tile: int = _order[mini(int(_done) + ahead, _order.size() - 1)]
		var spot := _m._world.ground.nearest_free(Flooring.spot_of(Flooring.tile_at(_part.floor, tile)))
		if not _m._world.ground.path(_m._here(), spot).is_empty():
			_m._go(spot)
			return
	_m._be("floor", 3.0) # it can't get to that corner. The tiles can


func _floor_is_done() -> void:
	var f := _f()
	_part.floor.laid = _order.size()
	f.feel("it laid a floor", {"pride": 0.25, "calm": 0.2, "joy": 0.12}, "\"%s\" has a floor now. %s" % [_part.name, Flooring.told(_part.floor)])
	if f.now.joy > 0.3:
		f.say("don't step on the lines! it's a game.|look at the floor! nice, right?", "happy", 0.4)
	_m._rest()


# --- Old things ----------------------------------------------------------------------------

func _ruin() -> Dictionary:
	for item in _m.mine(): # what was meant for you doesn't lie there for long
		if item.has("unfinished") and item.has("for_you") and item.type == "piece" and not item.has("lifted") and _f().age - item.get("left_at", -1e6) > 240.0:
			return item
	for item in _m.mine():
		if item.has("unfinished") and item.type == "piece" and not item.has("lifted") and _f().age - item.get("left_at", -1e6) > 2400.0 and _f().subjects.get(World.name_of(item), {}).get("fondness", 0.0) > -0.6:
			return item
	return {}


## It knows more now than it did then.
func _take_up_again(item: Dictionary) -> bool:
	if item.is_empty() or not _make_job_of(item, item.recipe, int(item.placed)):
		return false
	counts.finish = counts.get("finish", 0) + 1
	item.erase("unfinished")
	item.hope = 0.85
	item.again = true
	_f().feel("it took up something it had given up on", {"pride": 0.12, "interest": 0.2}, "I left %s like that a long time ago. I think I know now how it goes on." % Cards.the(World.name_of(item)))
	_m._go_to_work()
	return true


func _loved() -> Dictionary:
	var best := {}
	for item in _m.mine():
		if item.type == "piece" and item.fondness > 0.6 and item.has("recipe") and not item.has("was_once") and Vision.can_be_used(World.name_of(item)) \
				and not ["unfinished", "making", "needs", "map", "law", "stuff", "luck", "cells", "flip", "moves", "sky", "chart", "against", "for_you", "lifted", "life", "becomes", "bond"].any(func(k: String) -> bool: return item.has(k)) \
				and (best.is_empty() or item.fondness + 0.1 * (int(item.id) % 7) > best.fondness + 0.1 * (int(best.id) % 7)):
			best = item
	return best


## It was finished. Then it looked at it again.
func _build_on(item: Dictionary) -> bool:
	if item.is_empty():
		return false
	var was := World.name_of(item)
	var how: String = ADDS[_m._rng.randi() % ADDS.size()]
	var v := {"base": was, "how": how}
	if Vision.HOWS[how].two:
		var others: Array = _m._imagining.on_its_mind(8).filter(func(n: String) -> bool: return n != was and Vision.can_be_used(n))
		if others.is_empty():
			return false
		v.with = others[_m._rng.randi() % others.size()]
	var name := Vision.learn(v)
	if name == "":
		return false
	var recipe := Cards.recipe(name)
	var cubes := World.design_of(recipe).order.size()
	if not _make_job_of(item, recipe, cubes * 2 / 5):
		return false
	counts.extend = counts.get("extend", 0) + 1
	item.was_once = was
	item.hope = 0.8
	item.colors = Design.colors_of(recipe).map(func(c: Color) -> String: return c.to_html(false))
	_f()._meet(name)
	_f().feel("it built on to something it loves", {"interest": 0.25, "joy": 0.1}, "%s was finished. Then I looked at it again. %s" % [Senses._first(Cards.the(was)), Vision.question(v)])
	_m._go_to_work()
	return true


## Something that stands there becomes what it's working on. False if it no longer fits where it is.
func _make_job_of(item: Dictionary, recipe: Dictionary, placed: int) -> bool:
	if item.has("on"): # up there is no room to build
		return false
	var trial := item.duplicate()
	trial.recipe = recipe
	var ground: Ground = _m._world.ground
	var old := World.area_of(item)
	ground.remove(old)
	var fits := ground.is_free(World.area_of(trial)) and ground.keeps_ways_open(World.area_of(trial))
	ground.add(old)
	if not fits or _m._others().any(func(p: Vector2) -> bool: return World.area_of(trial).grow(0.6).has_point(p)):
		return false
	_m._world.forget(item)
	item.recipe = recipe
	item.placed = placed
	_m.job = item
	_m._world.reserve(item)
	_m._count = 0
	_m._open_site()
	return true
