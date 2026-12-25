class_name Buildings
extends Node3D
## Everything the raccoon has built, is building, or was asked for. A building is a plan (see blueprint.gd) and how far it has
## come. Changing one is the same work as making one: what isn't in the new plan comes down, what is new goes up.
##   {"id", "part": place it stands around, or "hall", "plan": what stands, {} for nothing yet, "next": what it will be, "step": blocks done,
##    "phase": see PHASES, "stakes", "name", "for": what it is for, "born", "wished": by whom, "visits"}

const PHASES := ["survey", "drawing", "work", "inspect", "open", "done"]
const MOST := 80
const NOTE := 0.2              # metres that stay free beside a wall
const ROPE := Color("ffcf4d")

var list: Array[Dictionary] = []
var requests: Array[Dictionary] = [] # {"for", "by", "at"}

var ways := Skyways.new()
var moving := Movers.new()
var machines := Machines.new() # what turns, lifts, throws, swings and rings

var _world: World
var _shown := {}               # id -> Shown
var _of_part := {}             # id of a place -> building


func setup(world: World) -> void:
	_world = world
	ways.setup(world)
	moving.setup(world)
	machines.setup(world)
	add_child(machines)


func by_id(id: int) -> Dictionary:
	for b in list:
		if int(b.id) == id:
			return b
	return {}


## The building around a place, or nothing.
func of_part(id: int) -> Dictionary:
	return _of_part.get(id, {})


func of_hall(id: int) -> Dictionary:
	for b in list:
		if int(b.get("hall", 0)) == id:
			return b
	return {}


## What stands there, or what will.
static func plan_of(b: Dictionary) -> Dictionary:
	return b.next if b.has("next") else b.plan


func unfinished() -> Dictionary:
	var first := {}
	for b in list:
		if b.phase != "done" and not b.has("yours"): # you build that one yourself, see your_sites.gd
			if plan_of(b).kind == "street": # the way there before the house
				return b
			if first.is_empty():
				first = b
	return first


func done() -> Array[Dictionary]:
	return list.filter(func(b: Dictionary) -> bool: return b.phase == "done")


## The word for a building in what somebody said, or "".
static func kind_in(words: String) -> String:
	var hit := Pastime._match("(?i)\\b(?:" + Talking.BUILDINGS + ")\\b").search_all(words)
	return hit[-1].get_string().to_lower() if not hit.is_empty() else ""


## Whose roof is over that spot, or nothing.
func around(p: Vector2) -> Dictionary:
	for b in list:
		var plan := plan_of(b)
		if plan.kind == "house" and Blueprint.area_of(plan).has_point(p):
			return b
	return {}


## The floor under somebody's feet: 0 is the ground.
func floor_at(p: Vector3) -> float:
	var deck := machines.floor_at(p)
	if deck > 0.0:
		return deck
	if p.y > 6.0:
		return ways.floor_at(p)
	for b in list:
		if not b.plan.is_empty() and (b.plan.kind == "raised" or b.plan.kind == "house" and not b.plan.get("loft", {}).is_empty()) and Blueprint.area_of(b.plan).has_point(Vector2(p.x, p.z)):
			return Blueprint.floor_at(b.plan, p)
	return ways.floor_at(p) if not ways.is_empty() else 0.0


## Where the floor there takes whoever stands on it, in metres a second.
func push(p: Vector3) -> Vector3:
	return moving.push(p) + machines.push(p)


## How far behind a big canvas the wall is that it can hang on. 0 if there is none.
func wall_behind(item: Dictionary) -> float:
	var b := of_part(int(item.get("part", -1)))
	if b.is_empty() or b.phase != "done" or b.plan.get("kind", "") != "house" or b.plan.has("bent") or item.has("lifted"): # nothing hangs on a bent wall
		return 0.0
	var area := Blueprint.area_of(b.plan)
	var from := World.spot_of(item) - area.get_center()
	var back := Vector2(0, 1).rotated(-int(item.turn) * PI * 0.5)
	for run: Array in Blueprint.runs_of(b.plan):
		if Blueprint.out_of(int(run[0])).dot(back) < 0.9:
			continue
		var at := from.dot(Blueprint.along(int(run[0])))
		var wide := World.size_of(item).dot(Blueprint.along(int(run[0])).abs()) * 0.5
		var far := (area.size * 0.5).dot(back.abs()) - Blueprint.EDGE - Blueprint.THICK * 0.5 - from.dot(back)
		if at - wide >= run[1] - 0.1 and at + wide <= run[2] + 0.1 and far > 0.0 and far < 0.8:
			return maxf(far - 0.06, 0.01)
	return 0.0


## Too tall for what is above it there?
func too_low(part: int, here: Rect2, tall: float) -> bool:
	var b := of_part(part)
	if b.is_empty():
		return false
	var plan := plan_of(b)
	return not plan.get("loft", {}).is_empty() and tall > Blueprint.LOFT - 0.3 and Blueprint.loft_area(plan).intersects(here)


# --- Making a plan that can stand there ----------------------------------------------------

## A house around a place, the way it is now. The door and every other way in stay open, and so does whatever stands in the way.
func plan_house(p: Dictionary, manner: Dictionary, rng: RandomNumberGenerator, sort := "", quirks: Array = []) -> Dictionary:
	var plan := {"kind": "house", "area": p.area.duplicate(), "seed": rng.randi() % 1000000, "manner": manner.duplicate(true), "openings": openings_of(p), "gaps": [],
		"sort": sort if sort != "" else Blueprint.SORTS[rng.randi() % Blueprint.SORTS.size()], "loft": {}, "quirks": quirks.duplicate(), "ridge": rng.randi() % 2}
	plan.gaps = _gaps(plan, p)
	return plan


func openings_of(p: Dictionary) -> Array:
	return _world.halls.openings_of(p).map(func(o: Vector2) -> Array: return [snappedf(o.x, 0.001), snappedf(o.y, 0.001)])


## Where something else stands in the line of a wall.
func _gaps(plan: Dictionary, p: Dictionary) -> Array:
	var out := []
	var area := Blueprint.area_of(plan)
	if plan.sort == "studio": # one side is open to everything
		var door := Blueprint.side_of(area, Vector2(plan.openings[0][0], plan.openings[0][1]))
		var side := (door + 1 + int(plan.seed) % 3) % 4
		var long := area.size.dot(Blueprint.along(side).abs()) * 0.5
		out.append([side, -long + 1.6, long - 1.6])
	var mine := old_walls(p).map(func(i: Dictionary) -> Rect2: return World.area_of(i))
	if not of_part(int(p.id)).is_empty():
		mine.append_array(_shown[int(of_part(int(p.id)).id)].plots)
	for side in 4:
		var d := Blueprint.out_of(side)
		var a := Blueprint.along(side)
		var c := area.get_center()
		var half := area.size.dot(d.abs()) * 0.5
		var long := area.size.dot(a.abs()) * 0.5
		var line := Rect2(c + d * (half - Blueprint.EDGE) - a * long, Vector2.ZERO).expand(c + d * (half - Blueprint.EDGE) + a * long).grow(0.2)
		for plot in _world.ground.plots_near(line):
			if plot[1] or mine.any(func(r: Rect2) -> bool: return r.is_equal_approx(plot[0])):
				continue
			var from: float = (plot[0].position - c).dot(a)
			var to: float = (plot[0].end - c).dot(a)
			out.append([side, snappedf(maxf(minf(from, to) - 0.75, -long + 0.5), 0.01), snappedf(minf(maxf(from, to) + 0.75, long - 0.5), 0.01)])
	return out


## Walls, fences and pillars from before there was a builder.
func old_walls(p: Dictionary) -> Array[Dictionary]:
	return _world.order.furnishings(p).filter(func(i: Dictionary) -> bool: return i.kind in ["wall", "window", "low wall", "hedge", "posts", "stones", "pillar", "lights"])


## A second floor, if there is room for its stairs. Changes the plan. False if there is none.
func add_loft(plan: Dictionary, part: Dictionary, rng: RandomNumberGenerator) -> bool:
	if plan.has("bent"):
		return false
	var door := Blueprint.side_of(Blueprint.area_of(plan), Vector2(plan.openings[0][0], plan.openings[0][1]))
	var own: Array = old_walls(part).map(func(i: Dictionary) -> Rect2: return World.area_of(i))
	if not of_part(int(part.id)).is_empty():
		own.append_array(_shown[int(of_part(int(part.id)).id)].plots)
	var could := []
	for side in 4:
		for stair: int in [(side + 1) % 4, (side + 3) % 4]:
			if side == door or plan.gaps.any(func(g: Array) -> bool: return int(g[0]) == stair or int(g[0]) == side):
				continue
			plan.loft = {"side": side, "stair": stair}
			var up := Blueprint.stair_area(plan)
			var free := func(r: Rect2) -> bool: return not _world.ground.plots_near(r).any(func(plot: Array) -> bool: return not own.any(func(o: Rect2) -> bool: return o.is_equal_approx(plot[0])) and (not plot[1] or not _is_rug(plot)))
			var foot := Blueprint.way_up(plan)[0]
			if not free.call(up.grow(0.25)) or _world.ground.plots_near(Rect2(Vector2(foot.x, foot.z), Vector2.ZERO).grow(0.7)).any(func(plot: Array) -> bool: return not plot[1] and not own.any(func(o: Rect2) -> bool: return o.is_equal_approx(plot[0]))):
				continue
			if Blueprint.solids(plan).slice(-2).any(func(r: Rect2) -> bool: return not free.call(r.grow(0.2))):
				continue
			if _world.items_in(Blueprint.loft_area(plan)).any(func(i: Dictionary) -> bool: return i.type != "furniture" and i.get("tall", 1.8) > Blueprint.LOFT - 0.3):
				continue
			could.append(plan.loft)
	plan.loft = could[rng.randi() % could.size()] if not could.is_empty() else {}
	return not could.is_empty()


func _is_rug(plot: Array) -> bool:
	return plot[2] >= Ground.GAP


## A garden on open ground. style: see Garden.STYLES, or what his manner says.
func plan_garden(p: Dictionary, manner: Dictionary, rng: RandomNumberGenerator, style := "") -> Dictionary:
	return {"kind": "garden", "area": p.area.duplicate(), "seed": rng.randi() % 1000000, "manner": manner.duplicate(true), "openings": openings_of(p), "quirks": [],
		"style": style if style != "" else manner.garden, "grown": 0.0}


## A table with the whole city on it, inside a building of his. False if there's no room for it.
func put_model(b: Dictionary) -> bool:
	var area := Blueprint.area_of(plan_of(b))
	for i in 40:
		var at := (area.get_center() + Vector2.from_angle(i * 2.4) * i * 0.07).snappedf(0.05)
		var r := Rect2(at, Vector2.ZERO).grow(Town.Model.WIDE * 0.5)
		if area.grow(-1.0).encloses(r) and _world.ground.is_free(r, 0.3) and _world.ground.keeps_ways_open(r, 30) and not _world.minds().any(func(m: CatMind) -> bool: return r.grow(0.8).has_point(m._here())):
			b.model = [at.x, at.y]
			_show(b)
			return true
	return false


## Where the table with the city is, or nothing.
func with_model() -> Dictionary:
	for b in list:
		if b.has("model") and b.phase == "done":
			return b
	return {}


## Everything in a garden grows a little.
func grow(b: Dictionary, much: float) -> void:
	var before := int(b.plan.grown * 5.0)
	b.plan.grown = minf(b.plan.grown + much, 1.0)
	if int(b.plan.grown * 5.0) != before and b.phase == "done":
		_show(b)


## Arches over a carpet that is there. Nothing if there's no room for them.
func plan_arcade(h: Dictionary, manner: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var plan := {"kind": "arcade", "seed": rng.randi() % 1000000, "manner": manner.duplicate(true), "quirks": [], "wide": h.wide, "arches": []}
	var box := Rect2()
	for run: Array in h.runs:
		var points := Halls.corners(run)
		for i in range(1, points.size()):
			var way := (points[i] - points[i - 1]).normalized()
			var long := points[i].distance_to(points[i - 1])
			var n := int((long - 1.6) / 3.4)
			for k in n + 1 if long > 3.4 else 0:
				var at := points[i - 1] + way * (long * 0.5 + (k - n * 0.5) * 3.4)
				var there := true
				for s: float in [-1.0, 1.0]:
					var foot := Rect2(at + way.orthogonal() * s * (h.wide * 0.5 + 0.2), Vector2.ZERO)
					there = there and not _world.ground.plots_near(foot.grow(0.65)).any(func(p: Array) -> bool: return not p[1]) and _world.ground.keeps_ways_open(foot.grow(0.17), 30) \
						and not _world.order.parts.any(func(p: Dictionary) -> bool: return Order.area(p).grow(0.3).intersects(foot.grow(0.17)) or _world.halls.openings_of(p).any(func(o: Vector2) -> bool: return o.distance_to(foot.position) < 2.6)) \
						and not _world.halls.list.any(func(o: Dictionary) -> bool: return not is_same(o, h) and Halls._rects(o).any(func(r: Rect2) -> bool: return r.grow(0.3).intersects(foot.grow(0.2)))) \
						and not Halls._rects(h).any(func(r: Rect2) -> bool: return r.grow(-0.02).intersects(foot.grow(0.17)))
				if there:
					plan.arches.append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), way.x, way.y])
					box = Rect2(at, Vector2.ZERO).grow(3.0) if not box.has_area() else box.merge(Rect2(at, Vector2.ZERO).grow(3.0))
	if plan.arches.size() < 2:
		return {}
	plan.area = [box.position.x, box.position.y, box.size.x, box.size.y]
	return plan


## The whole of it on trial: could everybody still get everywhere? Leaves the ground as it was.
func could_stand(plan: Dictionary, less: Array) -> bool:
	var ground := _world.ground
	var out: Array[Rect2] = []
	for r: Rect2 in less:
		if ground.remove(r):
			out.append(r)
	var more := Blueprint.solids(plan)
	for r in more:
		ground.add(r, false, NOTE)
	var ok := true
	if plan.kind == "house":
		var p := Vector2(plan.openings[0][0], plan.openings[0][1])
		var area := Blueprint.area_of(plan)
		var c := area.get_center()
		var out_there := p + (p - c).normalized().round() * 0.8
		var door := ground.path(ground.nearest_free(out_there), ground.nearest_free(p - (p - c).normalized().round() * 2.2))
		ok = not door.is_empty() and door[-1].distance_to(p) < 3.4 and ground.cut_off(area.grow(1.5), out_there).size() < 45
	elif plan.kind == "mega": # one gets to all its ways in, and nobody is shut out from anything
		var from := ground.nearest_free(Town.LOBBY.get_center() + Vector2(4.0, 4.0))
		var before := ground.reachable(from)
		ok = plan.openings.all(func(o: Array) -> bool:
			var free := ground.nearest_free(Vector2(o[0], o[1]))
			return free.is_finite() and free.distance_to(Vector2(o[0], o[1])) < 2.0 and not ground.path(from, free).is_empty()) and before > 200
	elif plan.kind in ["raised", "measured"]:
		var c := Blueprint.area_of(plan).get_center()
		var spots: Array = plan.openings.map(func(o: Array) -> Vector2: return ground.nearest_free(Vector2(o[0], o[1]) + (Vector2(o[0], o[1]) - c).normalized().round() * 0.8))
		ok = spots.all(func(s: Vector2) -> bool: return s.is_finite() and not ground.path(spots[0], s).is_empty())
	elif plan.kind == "garden": # from every way in one gets to every other
		var c := Blueprint.area_of(plan).get_center()
		var spots: Array = plan.openings.map(func(o: Array) -> Vector2: return ground.nearest_free(Vector2(o[0], o[1]) + (Vector2(o[0], o[1]) - c).normalized().round() * 0.8))
		var inside := ground.nearest_free(Vector2(plan.openings[0][0], plan.openings[0][1]) - (Vector2(plan.openings[0][0], plan.openings[0][1]) - c).normalized().round() * 2.4)
		ok = Blueprint.area_of(plan).has_point(inside) and spots.all(func(s: Vector2) -> bool: return s.is_finite() and not ground.path(s, inside).is_empty())
	for r in more:
		ground.remove(r)
	for r in out:
		ground.add(r)
	return ok


# --- Their life ----------------------------------------------------------------------------

## Something new to build. about: "part" or "hall", "name", "for", "wished".
func begin(plan: Dictionary, about: Dictionary) -> Dictionary:
	var id := 1
	for b in list:
		id = maxi(id, int(b.id) + 1)
	var b := {"id": id, "plan": {}, "next": plan, "step": 0, "phase": "survey", "stakes": 0, "name": "", "for": "", "born": _world.feelings_of("raccoon").age, "visits": 0}
	b.merge(about, true)
	b.name = own_name(b.name)
	if b.has("part") and not _world.order.part(int(b.part)).is_empty():
		_world.order.part(int(b.part)).name = b.name
	list.append(b)
	_note(b)
	_show(b)
	return b


## Two libraries are "the library" and "the second library", or nobody knows which one is meant.
func own_name(name: String) -> String:
	const NTH := ["second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
	var taken := func(n: String) -> bool: return list.any(func(b: Dictionary) -> bool: return b.name.to_lower() == n.to_lower())
	if name == "" or name == "home" or not taken.call(name):
		return name
	var bare := name.trim_prefix("the ")
	for nth: String in NTH:
		if not taken.call("the %s %s" % [nth, bare]):
			return "the %s %s" % [nth, bare]
	return name


## The same building, but different.
func change(b: Dictionary, plan: Dictionary) -> void:
	b.next = plan
	b.step = 0
	b.phase = "drawing"
	_show(b)
	moving.renew()
	machines.renew()


func _note(b: Dictionary) -> void:
	if b.has("part"):
		_of_part[int(b.part)] = b


func shown(b: Dictionary) -> Shown:
	return _shown.get(int(b.id))


func _show(b: Dictionary) -> void:
	var before: Shown = _shown.get(int(b.id))
	if before:
		before.leave()
		before.queue_free()
	var s := Shown.new(self, b)
	_shown[int(b.id)] = s
	add_child(s)
	s.stand()


## Redrawn while it is only an idea.
func rethink(b: Dictionary, plan: Dictionary) -> void:
	b.next = plan
	_show(b)


## Nothing left to do. What was planned is what stands there now.
func complete(b: Dictionary) -> void:
	b.plan = b.next
	b.erase("next")
	b.step = 0
	b.phase = "done"
	_show(b)
	if b.plan.kind == "street":
		Streets.open_up(_world, b)
	moving.renew()
	machines.renew()


## Not built after all, or the place is gone.
func give_up(b: Dictionary) -> void:
	var s := shown(b)
	if s:
		s.leave()
		s.queue_free()
	_shown.erase(int(b.id))
	if not b.plan.is_empty() and b.has("next") and b.step == 0: # what stood there stays
		b.erase("next")
		b.phase = "done"
		_show(b)
		moving.renew()
		machines.renew()
		return
	if b.has("part"):
		_of_part.erase(int(b.part))
	list.erase(b)
	moving.renew()
	machines.renew()


func forget_place(part: int) -> void:
	var b := of_part(part)
	if not b.is_empty():
		b.plan = {}
		give_up(b)


func _process(delta: float) -> void:
	var from := _world.viewer()
	for s: Shown in _shown.values():
		s.live(delta, from)
	ways.live(delta)
	moving.live(delta)
	machines.live(delta)


# --- Saving --------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"list": list.duplicate(true), "requests": requests.duplicate(true), "walked": moving.to_data()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("requests") is Array:
		for r: Variant in d.requests:
			if r is Dictionary and r.get("for") is String and r.for.length() < 60 and r.get("by") is String:
				r.words = r.words if r.get("words") is String else ""
				r.building = r.building if r.get("building") is String else ""
				if r.has("change") and not (r.change is float or r.change is int):
					continue
				if r.has("home") and not Architect.is_a_home(r.home) or r.has("part") and not (r.part is float or r.part is int):
					continue
				if r.has("sheet") and not (r.sheet is Dictionary and r.sheet.has("next") and PlanSheet.is_sound(r.sheet)):
					continue
				if r.has("real") and not (r.real is String and Gate.kind_words(r.real)):
					continue
				if r.has("near") and not (r.near is Array and r.near.size() == 5 and r.near.all(func(n: Variant) -> bool: return (n is float or n is int) and is_finite(n))):
					r.erase("near")
				requests.append(r)
	if not d.get("list") is Array:
		return
	for b: Variant in d.list:
		if not b is Dictionary or not b.has_all(["id", "plan", "step", "phase"]) or not PHASES.has(b.phase) or (b.plan.is_empty() and not b.has("next") if b.plan is Dictionary else true):
			continue
		if not b.plan.is_empty() and not Blueprint.is_sound(b.plan) or b.has("next") and not Blueprint.is_sound(b.next) or not by_id(int(b.id)).is_empty():
			continue
		if b.has("part") and (_world.order.part(int(b.part)).is_empty() or _of_part.has(int(b.part))) or b.has("hall") and _world.halls.by_id(int(b.hall)).is_empty():
			continue
		if not b.has("next") and b.phase != "done":
			b.phase = "done"
		elif b.has("next") and b.phase == "done":
			b.phase = "drawing"
		if b.has("model") and not (b.model is Array and b.model.size() == 2 and b.model.all(func(v: Variant) -> bool: return v is float and is_finite(v)) and not b.plan.is_empty() and Blueprint.area_of(b.plan).has_point(Vector2(b.model[0], b.model[1]))):
			b.erase("model")
		if b.has("home") and not Architect.is_a_home(b.home):
			b.erase("home")
		if b.has("yours") and not b.has("next"):
			b.erase("yours")
		elif b.has("yours"):
			if not b.get("sheet") is Dictionary or not PlanSheet.KINDS.has(b.sheet.get("as")): # the plan is lost, so he may go on with it
				b.erase("yours")
			else:
				b.phase = "work"
		b.merge({"name": "", "for": "", "born": 0.0, "visits": 0, "stakes": 0, "words": "", "building": ""})
		list.append(b)
		_note(b)
		_show(b)
	moving.from_data(d.get("walked"))
	moving.renew()
	machines.renew()


# --- What one sees of it -------------------------------------------------------------------

class Shown extends Node3D:
	var b: Dictionary
	var plots: Array[Rect2] = []   # on the ground now
	var todo: Array = []           # blocks: first the ones that come down, then the ones that go up
	var gone := 0                  # how many of them come down
	var pile := Vector2.INF        # where the blocks lie
	var site: Site
	var _keep: Array = []          # blocks that stay as they are
	var _pockets: Array[Vector2i] = []
	var _of: Buildings
	var _mm: MultiMesh
	var _seen: MultiMeshInstance3D
	var _idea: MultiMeshInstance3D
	var _rest_of_it: MultiMeshInstance3D # what isn't there yet of one of yours: the last block first
	var _walls: StaticBody3D
	var _flying: Array = []        # [index, time, from where, comes down]
	var _solid_for := {}
	var _lifts: Array = []         # [see Skyways.lifts, its node]
	var _skins := {}               # what gets a fine skin: name -> {"what", "blocks": which of all of them, "node", ...}, see fine_skin.gd

	func _init(of: Buildings, building: Dictionary) -> void:
		_of = of
		b = building
		var area := Blueprint.area_of(Buildings.plan_of(b))
		position = Vector3(area.get_center().x, 0, area.get_center().y)
		var now: Array = Blueprint.blocks(b.plan) if not b.plan.is_empty() else []
		var then: Array = Blueprint.blocks(b.next) if b.has("next") else now
		if not b.has("next"):
			_keep = now
			return
		var had := {}
		for k: Array in now:
			had[_key(k)] = k
		var wants := {}
		for k: Array in then:
			wants[_key(k)] = true
		var down: Array = now.filter(func(k: Array) -> bool: return not wants.has(_key(k)))
		down.reverse()
		_keep = now.filter(func(k: Array) -> bool: return wants.has(_key(k)))
		gone = down.size()
		todo = down + then.filter(func(k: Array) -> bool: return not had.has(_key(k)))

	static func _key(k: Array) -> String:
		return "%.2v %.2v %s %.2f" % [k[Blueprint.AT], k[Blueprint.SIZE], k[Blueprint.COLOR].to_html(false), k[Blueprint.LAMP]]

	func stand() -> void:
		_mm = _multimesh(_keep + todo)
		_seen = _instance(_mm)
		_find_skins()
		for i in todo.size():
			if (i >= b.step) == (i >= gone): # not there yet, or not there any more
				_hide(i)
		# While old parts still come down, the old walls count. After that the new ones do.
		if not b.plan.is_empty() and b.step <= gone:
			make_solid(b.plan)
		elif b.has("next") and b.phase in ["work", "inspect", "open"] and b.step > gone:
			make_solid(b.next)
		if b.has("model") and not b.plan.is_empty():
			var model := Town.Model.new(_of._world)
			model.position = Vector3(b.model[0], 0, b.model[1]) - position
			add_child(model)
		if b.phase != "done":
			site = Site.new()
			add_child(site)
			site.setup(_of._world, b, self)
		if b.phase == "drawing":
			think()
		if b.has("yours") and b.has("next") and b.phase == "work":
			var last := todo.slice(gone)
			last.reverse()
			_rest_of_it = _instance(_multimesh(last))
			_rest_of_it.material_override = YourSites.blue()
			_rest_of_it.layers = 1
			_rest_of_it.multimesh.visible_instance_count = mini(left(), last.size())

	## What he sees in his head while he draws.
	func think() -> void:
		if _idea:
			return
		_idea = _instance(_multimesh(todo.slice(gone)))
		_idea.set_instance_shader_parameter("ghost", 0.02)
		_idea.layers = 1

	func _instance(mm: MultiMesh) -> MultiMeshInstance3D:
		var i := MultiMeshInstance3D.new()
		i.multimesh = mm
		i.material_override = preload("res://scenes/building.tres")
		i.layers = 1 | 16
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.visibility_range_end = Tiles.FAR + 25.0
		var area := Blueprint.area_of(Buildings.plan_of(b))
		if Buildings.plan_of(b).kind == "mega": # one sees it from everywhere
			i.visibility_range_end = 0.0
			i.set_instance_shader_parameter("grand", 1.0)
			var high := Blueprint.height_of(Buildings.plan_of(b)) + 6.0
			i.custom_aabb = AABB(Vector3(-area.size.x * 0.5, -0.5, -area.size.y * 0.5), Vector3(area.size.x, high, area.size.y))
			add_child(i)
			return i
		var tall := 26.0
		var plan := Buildings.plan_of(b)
		var huge: float = plan.work.tall if plan.kind == "garden" and plan.has("work") else 0.0
		if plan.kind in ["raised", "measured"] or huge > 14.0: # it's made to be seen from far away
			i.visibility_range_end = 0.0
			i.set_instance_shader_parameter("grand", 1.0)
			tall = maxf(maxf(Blueprint.height_of(plan), huge) + 6.0, 26.0)
		i.custom_aabb = AABB(Vector3(-area.size.x * 0.5 - 2.0, -0.1, -area.size.y * 0.5 - 2.0), Vector3(area.size.x + 4.0, tall, area.size.y + 4.0))
		add_child(i)
		return i

	const RUNS := Mega.BASIS + 1   # how fast it moves by itself, see Movers
	const SKIN := RUNS + 1         # what it belongs to, if that has a fine skin

	## Big things out of big blocks: as soon as a row of them is done, small ones come out of it. From far away the big ones are enough.
	func _find_skins() -> void:
		if VoxelPiece.skip_meshes:
			return
		var all := _keep + todo
		for i in all.size():
			if all[i].size() <= SKIN:
				continue
			var what: Dictionary = all[i][SKIN]
			var name := "%.2v %s %s" % [what.at, what.key, what.colors[0]]
			if not _skins.has(name):
				_skins[name] = {"what": what, "blocks": [], "goes": false, "node": null}
			_skins[name].blocks.append(i)
			if i >= _keep.size() and i < _keep.size() + gone:
				_skins[name].goes = true
		for name: String in _skins.keys():
			var s: Dictionary = _skins[name]
			if s.goes: # it falls apart in big pieces
				_skins.erase(name)
				continue
			var least := INF
			s.after = {}                 # block -> how low the lowest is that comes with it or later
			var order: Array = s.blocks.duplicate()
			order.reverse()
			for i: int in order:
				least = minf(least, _bottom(all[i]))
				s.after[i] = least
			s.tops = s.blocks.map(func(i: int) -> Array: return [_bottom(all[i]) + all[i][Blueprint.SIZE].y, i])
			s.tops.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			s.hidden = 0
			FineSkin.figure(s.what.key, s.what.colors, s.what.much, s.what.cubes, _puts_on.bind(name))

	static func _bottom(k: Array) -> float:
		return k[Blueprint.AT].y - k[Blueprint.SIZE].y * 0.5

	func _puts_on(mesh: ArrayMesh, name: String) -> void:
		if not _skins.has(name) or is_queued_for_deletion():
			return
		var s: Dictionary = _skins[name]
		var i := MeshInstance3D.new()
		i.mesh = mesh
		if _skin_paint == null:
			_skin_paint = ShaderMaterial.new()
			_skin_paint.shader = preload("res://shaders/fine.gdshader")
		i.material_override = _skin_paint
		i.layers = 1 | 16
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.transform = Transform3D(s.what.turned * Basis.from_scale(Vector3.ONE * s.what.long), s.what.at)
		add_child(i)
		s.node = i
		if _seen.visibility_range_end == 0.0:
			i.set_instance_shader_parameter("grand", 1.0)
		var far: float = maxf(s.what.long * 5.0, 30.0)
		if b.has("next"):
			_come_out(name)
		elif _seen.visibility_range_end == 0.0 or far < _seen.visibility_range_end: # the big ones are for whoever is far away
			i.visibility_range_end = far
			var mine: Array = s.blocks.map(func(k: int) -> Array: return _keep[k])
			var big := _instance(_multimesh(mine))
			big.visibility_range_begin = far
			big.visibility_range_begin_margin = 0.0
			for k: int in s.blocks:
				_mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -3, 0)))
		else:
			i.visibility_range_end = _seen.visibility_range_end
			for k: int in s.blocks:
				_mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -3, 0)))

	static var _skin_paint: ShaderMaterial

	## How high up it is finished.
	func _come_out(name: String) -> void:
		var s: Dictionary = _skins[name]
		if s.node == null:
			return
		var up := INF
		for row: Array in _flying:
			up = minf(up, s.after.get(_keep.size() + int(row[0]), INF))
		for i: int in range(_keep.size() + int(b.step), _keep.size() + todo.size()):
			if s.after.has(i):
				up = minf(up, s.after[i])
				break
		s.node.set_instance_shader_parameter("risen", minf(up - s.what.at.y, 100000.0))
		while s.hidden < s.tops.size() and s.tops[s.hidden][0] <= up + 0.001:
			_mm.set_instance_transform(s.tops[s.hidden][1], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -3, 0)))
			s.hidden += 1

	static func _multimesh(blocks: Array) -> MultiMesh:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = BoxMesh.new()
		mm.instance_count = blocks.size()
		for i in blocks.size():
			var k: Array = blocks[i]
			mm.set_instance_transform(i, rest(k))
			mm.set_instance_color(i, k[Blueprint.COLOR])
			mm.set_instance_custom_data(i, Color(minf(k[Blueprint.SHADE], 1.2), k[Blueprint.LAMP], float(k[Blueprint.COVER]), k[RUNS] if k.size() > RUNS else fposmod(hash(k[Blueprint.AT]) * 0.001, 90.0)))
		return mm

	static func rest(k: Array) -> Transform3D:
		if k.size() > Mega.BASIS:
			return Transform3D(k[Mega.BASIS] * Basis.from_scale(k[Blueprint.SIZE]), k[Blueprint.AT])
		var turn := Basis(Vector3.UP, k[Blueprint.TURN]) if absf(k[Blueprint.TURN]) > 0.06 or k[Blueprint.TURN] == 0.0 else Basis(Vector3(0, 0, 1) if k[Blueprint.SIZE].x > k[Blueprint.SIZE].z else Vector3(1, 0, 0), k[Blueprint.TURN])
		return Transform3D(turn * Basis.from_scale(k[Blueprint.SIZE]), k[Blueprint.AT])

	func _hide(i: int) -> void:
		_mm.set_instance_transform(_keep.size() + i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -3, 0)))

	func left() -> int:
		return todo.size() - int(b.step)

	## Where the next block goes, or comes from. In the world.
	func next_spot() -> Vector3:
		return position + todo[mini(int(b.step), todo.size() - 1)][Blueprint.AT]

	func stage() -> int:
		return todo[mini(int(b.step), todo.size() - 1)][Blueprint.STAGE] if not todo.is_empty() else 0

	## One block more. from: where it comes from, in the world.
	func do_one(from: Vector3) -> void:
		var i := int(b.step)
		if i >= todo.size():
			return
		b.step = i + 1
		if _rest_of_it:
			_rest_of_it.multimesh.visible_instance_count = mini(left(), _rest_of_it.multimesh.instance_count)
		_flying.append([i, 0.0, from - position, i < gone])
		if _flying.size() > 60: # nobody sees that many at once
			_arrive(_flying.pop_front())

	func _arrive(row: Array) -> void:
		if row[3]:
			_hide(row[0])
		else:
			_mm.set_instance_transform(_keep.size() + int(row[0]), rest(todo[row[0]]))
			if todo[row[0]].size() > SKIN:
				for name: String in _skins:
					if _skins[name].after.has(_keep.size() + int(row[0])):
						_flying.erase(row)
						_come_out(name)

	## One of the last blocks again: it wasn't straight.
	func redo(i: int, from: Vector3) -> void:
		_flying.append([i, 0.0, from - position, false])

	func live(delta: float, from: Vector3) -> void:
		var area := Blueprint.area_of(Buildings.plan_of(b))
		var near := Vector2(from.x, from.z).distance_to(Vector2(from.x, from.z).clamp(area.position, area.end))
		for row: Array in _flying.duplicate():
			row[1] += delta / 0.55
			var k: Array = todo[row[0]]
			if row[1] >= 1.0 or near > Tiles.FAR:
				_arrive(row)
				_flying.erase(row)
				continue
			var t: float = smoothstep(0.0, 1.0, row[1] if not row[3] else 1.0 - row[1])
			var at: Vector3 = row[2].lerp(k[Blueprint.AT], t) + Vector3(0, sin(t * PI) * (0.8 + 0.12 * row[2].distance_to(k[Blueprint.AT])), 0)
			var size: Vector3 = Vector3.ONE * 0.16
			size = size.min(k[Blueprint.SIZE]).lerp(k[Blueprint.SIZE], smoothstep(0.35, 1.0, t))
			_mm.set_instance_transform(_keep.size() + int(row[0]), Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), (1.0 - t) * 3.0) * Basis.from_scale(size), at))
		for row: Array in _lifts:
			row[1].position = Vector3(row[0].at.x - position.x, row[0].y, row[0].at.y - position.z)
		if site:
			site.live(delta)

	## How clear the idea is that floats over the ground.
	func show_idea(amount: float) -> void:
		if _idea:
			_idea.set_instance_shader_parameter("ghost", clampf(amount, 0.02, 1.0))
			if amount <= 0.0:
				_idea.queue_free()
				_idea = null

	func is_solid_for(plan: Dictionary) -> bool:
		return is_same(_solid_for, plan)

	## From now on nobody can walk through its walls.
	func make_solid(plan: Dictionary) -> void:
		let_through()
		_solid_for = plan
		var ground: Ground = _of._world.ground
		for r in Blueprint.solids(plan):
			ground.add(r, false, Buildings.NOTE)
			plots.append(r)
		if b.has("model"):
			var r := Rect2(b.model[0], b.model[1], 0, 0).grow(Town.Model.WIDE * 0.5)
			ground.add(r, false, Buildings.NOTE)
			plots.append(r)
		if plan.kind == "street":
			for r in Streets.runs(plan):
				ground.add(r, true, 0.3)
				plots.append(r)
		if plan.kind == "mega":
			for r in Mega.kept(plan):
				ground.add(r, true, 0.3)
				plots.append(r)
			_make_mega_solid(plan)
			return
		if plan.kind in ["house", "garden", "raised", "measured"]:
			var p := Vector2(plan.openings[0][0], plan.openings[0][1])
			_pockets = ground.cut_off(Blueprint.area_of(plan).grow(1.5), p + (p - Blueprint.area_of(plan).get_center()).normalized().round() * 0.8)
			ground.close(_pockets)
		_walls = StaticBody3D.new()
		var all := Blueprint.bodies(plan)
		if b.has("model"):
			all.append([Vector3(b.model[0], Town.Model.HIGH * 0.5, b.model[1]) - position, Vector3(Town.Model.WIDE, Town.Model.HIGH, Town.Model.WIDE)])
		for row: Array in all:
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = row[1]
			shape.transform = Transform3D(row[2] if row.size() > 2 else Basis(), row[0])
			_walls.add_child(shape)
		add_child(_walls)
		# Whoever stood in a corner that is closed now steps out of it.
		for m in _of._world.minds():
			if m.doing != "up" and not m.in_bed and not ground.is_walkable(m._here()) and plan.kind in ["house", "garden", "raised", "measured"] and Blueprint.area_of(plan).grow(1.0).has_point(m._here()):
				var free := ground.nearest_free(m._here())
				if free.is_finite():
					m.cat.position.x = free.x
					m.cat.position.z = free.y

	func _make_mega_solid(plan: Dictionary) -> void:
		if not b.has("next"): # one can only go up when it's finished
			_of.ways.add(b)
			for l in _of.ways.lifts:
				if l.of == int(b.id):
					_lifts.append([l, _lift()])
		_walls = StaticBody3D.new() # only holds the others
		add_child(_walls)
		var pieces := Mega.walls(plan, _keep + todo.slice(gone, maxi(int(b.step), gone)) if b.has("next") else _keep)
		for key: Vector3i in pieces:
			var body := StaticBody3D.new()
			for row: Array in pieces[key]:
				var shape := CollisionShape3D.new()
				shape.shape = BoxShape3D.new()
				shape.shape.size = row[1]
				shape.transform = Transform3D(row[2], row[0])
				body.add_child(shape)
			_walls.add_child(body)

	func _lift() -> Node3D:
		var n := Node3D.new()
		add_child(n)
		var c := Manner.quiet(Color(str(Buildings.plan_of(b).manner.colors[2])))
		Site.box(n, Vector3(0, -0.1, 0), Vector3(3.0, 0.2, 3.0), c, 0.0, 0.95)
		for q: Vector3 in [Vector3(1.42, 0, 0), Vector3(-1.42, 0, 0), Vector3(0, 0, 1.42), Vector3(0, 0, -1.42)]:
			Site.box(n, q + Vector3(0, 0.03, 0), Vector3(0.12, 0.05, 2.9) if q.x != 0.0 else Vector3(2.9, 0.05, 0.12), Blueprint.GLOW, 1.0)
		return n

	func let_through() -> void:
		_solid_for = {}
		for row: Array in _lifts:
			row[1].queue_free()
		_lifts.clear()
		_of.ways.remove(int(b.id))
		if not _pockets.is_empty():
			_of._world.ground.open_up(_pockets)
			_pockets = []
		for r in plots:
			_of._world.ground.remove(r)
		plots.clear()
		if _walls:
			_walls.queue_free()
			_walls = null

	func leave() -> void:
		let_through()
		if site:
			site.leave()


# --- The site ------------------------------------------------------------------------------

## What stands around while something is being built: stakes with a string, a drawing on the ground, tape, cones, a sign,
## a pile of blocks, a crane for the roof, and at the end a ribbon across the door.
class Site extends Node3D:
	var pile_node := Node3D.new()
	var ribbon: Node3D
	var _b: Dictionary
	var _s: Shown
	var _world: World
	var _plan: Dictionary
	var _half: Vector2
	var _stakes: Array[Node3D] = []
	var _lines: Array[Node3D] = []
	var _sheet: Node3D
	var _sheet_lines: Array[Node3D] = []
	var _fence: Node3D
	var _crane: Node3D
	var _jib: Node3D
	var _rope: MeshInstance3D
	var _load: MeshInstance3D
	var _swing := 0.0
	var _taken: Array[Rect2] = []
	var _time := 0.0

	func setup(world: World, b: Dictionary, s: Shown) -> void:
		_world = world
		_b = b
		_s = s
		_plan = Buildings.plan_of(b)
		_half = Blueprint.area_of(_plan).size * 0.5
		for i in 4:
			var at := _corner(i)
			var stake := Node3D.new()
			stake.position = at
			box(stake, Vector3(0, 0.35, 0), Vector3(0.09, 0.7, 0.09), Color("a98760"))
			box(stake, Vector3(0, 0.66, 0), Vector3(0.12, 0.1, 0.12), Buildings.ROPE, 0.6)
			add_child(stake)
			_stakes.append(stake)
			var next := _corner((i + 1) % 4)
			var line := box(self, (at + next) * 0.5 + Vector3(0, 0.55, 0), (at - next).abs() + Vector3.ONE * 0.02 if _plan.kind != "mega" else Vector3(0.02, 0.02, at.distance_to(next)), Buildings.ROPE, 0.8)
			if _plan.kind == "mega":
				line.rotation.y = atan2(next.x - at.x, next.z - at.z)
			_lines.append(line)
		show_stakes(int(b.get("stakes", 0)))
		if b.phase in ["work", "inspect"]:
			fence_off()
		if b.phase == "open":
			hang_ribbon()

	func _corner(i: int) -> Vector3:
		if _plan.kind == "mega":
			var p := Mega.corners(_plan)[i] - Blueprint.area_of(_plan).get_center()
			return Vector3(p.x, 0, p.y)
		var c: Vector2 = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][i] * (_half - Vector2.ONE * Blueprint.EDGE)
		return Vector3(c.x, 0, c.y)

	static func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, lamp := 0.0, shade := 0.8) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.mesh.size = size
		mi.position = at
		mi.material_override = preload("res://scenes/solid.tres")
		mi.layers = 1 | 16
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter("half_size", size * 0.5)
		mi.set_instance_shader_parameter("shade", shade)
		mi.set_instance_shader_parameter("tint", Vector3(color.r, color.g, color.b))
		mi.set_instance_shader_parameter("squares", 0.25)
		mi.set_instance_shader_parameter("lamp", lamp)
		parent.add_child(mi)
		return mi

	func show_stakes(count: int) -> void:
		for i in 4:
			_stakes[i].visible = i < count and _b.phase in ["survey", "drawing", "work"] and _b.plan.is_empty()
			_lines[i].visible = i < count - 1 + int(count >= 4) and _b.phase in ["survey", "drawing", "work"] and _b.plan.is_empty()

	## The drawing: the walls from above, line by line. at: in the world.
	func draw_plan(at: Vector2, turn: float, amount: float) -> void:
		if _sheet == null:
			_sheet = Node3D.new()
			add_child(_sheet)
			_sheet.position = Vector3(at.x, 0, at.y) - _s.position
			_sheet.rotation.y = turn
			box(_sheet, Vector3(0, 0.012, 0), Vector3(1.9, 0.02, 1.5), Color("3f5f9c"), 0.35, 0.9)
			box(_sheet, Vector3(0.97, 0.05, 0), Vector3(0.1, 0.1, 1.54), Color("5876b4"), 0.2, 0.9)
			var by := 1.15 / maxf(_half.x, _half.y) * 0.5
			if _plan.kind == "house":
				if _plan.has("bent"):
					for r: Array in Grown.ring(_plan):
						var l := box(_sheet, (r[0] + r[1]) * 0.5 * by + Vector3(0, 0.03, 0), Vector3((r[1] - r[0]).length() * by + 0.01, 0.012, 0.03), Color("e8f0ff"), 1.0)
						l.rotation.y = atan2(-(r[1].z - r[0].z), r[1].x - r[0].x)
						_sheet_lines.append(l)
				for r: Array in [] if _plan.has("bent") else Blueprint.runs_of(_plan):
					var a := Blueprint._at(_half, r[0], r[1], 0.0) * by
					var z := Blueprint._at(_half, r[0], r[2], 0.0) * by
					_sheet_lines.append(box(_sheet, (a + z) * 0.5 + Vector3(0, 0.03, 0), (a - z).abs() + Vector3(0.03, 0.012, 0.03), Color("e8f0ff"), 1.0))
				if not _plan.get("loft", {}).is_empty():
					var c := Blueprint.area_of(_plan).get_center()
					for i in 6:
						var s := Blueprint.stair_area(_plan)
						var long := s.size.x > s.size.y
						var p := (s.position + s.size * (Vector2((i + 0.5) / 6.0, 0.5) if long else Vector2(0.5, (i + 0.5) / 6.0)) - c) * by
						_sheet_lines.append(box(_sheet, Vector3(p.x, 0.03, p.y), Vector3(0.015, 0.012, s.size.y * by) if long else Vector3(s.size.x * by, 0.012, 0.015), Color("ffd98a"), 1.0))
			elif _plan.kind == "garden": # a dot for each tree, a line for each hedge
				var l := Garden.layout(_plan)
				var ink := {Garden.PATH: Color("e8f0ff"), Garden.WATER: Color("8fd0ff"), Garden.HEDGE: Color("a8e8a0"), Garden.BED: Color("ffb8d0")}
				for r: Array in Garden._runs(l, 30):
					if ink.has(r[0]):
						var a := Garden._run_area(l, r)
						_sheet_lines.append(box(_sheet, Vector3(a.get_center().x * by, 0.03, a.get_center().y * by), Vector3(a.size.x * by - 0.004, 0.012, a.size.y * by - 0.012), ink[r[0]], 0.8))
				if _plan.has("work"):
					for row: Array in Monument.bodies(_plan.work):
						_sheet_lines.append(box(_sheet, Vector3(row[0].get_center().x * by, 0.04, row[0].get_center().y * by), Vector3(row[0].size.x * by, 0.02, row[0].size.y * by), Color("ffd98a"), 1.0))
				for w: Rect2 in l.walls:
					_sheet_lines.append(box(_sheet, Vector3(w.get_center().x * by, 0.03, w.get_center().y * by), Vector3(w.size.x * by + 0.01, 0.012, w.size.y * by + 0.01), ink[Garden.HEDGE], 0.9))
				for t: Array in l.trees:
					_sheet_lines.append(box(_sheet, Vector3(t[0].x * by, 0.045, t[0].y * by), Vector3(1.5 * by, 0.02, 1.5 * by), Color("7fd87a"), 1.0))
			elif _plan.kind == "street":
				for r in Streets.runs(_plan):
					var p := (r.get_center() - Blueprint.area_of(_plan).get_center()) * by
					for i in 12:
						var along := Vector2((i + 0.5) / 12.0 - 0.5, 0.0) if r.size.x > r.size.y else Vector2(0.0, (i + 0.5) / 12.0 - 0.5)
						var q := p + along * r.size * by
						_sheet_lines.append(box(_sheet, Vector3(q.x, 0.03, q.y), Vector3(maxf(r.size.x * by * (0.07 if along.x != 0.0 else 1.0), 0.03), 0.012, maxf(r.size.y * by * (0.07 if along.y != 0.0 else 1.0), 0.03)), Color("e8f0ff"), 1.0))
			elif _plan.kind in ["raised", "measured"]: # what touches the ground
				var all := Blueprint.solids(_plan)
				var c := Blueprint.area_of(_plan).get_center()
				for r: Rect2 in all.slice(0, 160):
					_sheet_lines.append(box(_sheet, Vector3((r.get_center().x - c.x) * by, 0.03, (r.get_center().y - c.y) * by), Vector3(r.size.x * by, 0.012, r.size.y * by), Color("e8f0ff"), 1.0))
			elif _plan.kind == "mega": # from the side: that's how one sees whether it works
				var form := Mega.form_of(_plan)
				by = 1.1 / maxf(maxf(_half.x * 2.0, form.high), 1.0)
				var line := func(p: Vector3, q: Vector3, ink: Color) -> void:
					var a := Vector3(p.x * by, 0.03, 0.62 - p.y * by)
					var z := Vector3(q.x * by, 0.03, 0.62 - q.y * by)
					if a.distance_to(z) > 0.004 and _sheet_lines.size() < 150:
						var l := box(_sheet, (a + z) * 0.5, Vector3(0.01, 0.012, a.distance_to(z)), ink, 1.0)
						l.rotation.y = atan2(z.x - a.x, z.z - a.z)
						_sheet_lines.append(l)
				for h in form.hubs:
					for q: float in [-1.0, 1.0]:
						line.call(Vector3(h.at.x + q * h.a0, 0, 0), Vector3(h.at.x + q * h.a1, h.high, 0), Color("e8f0ff"))
				for d in form.decks:
					var mid: float = form.hubs[d.hub].at.x
					line.call(Vector3(mid - form.reach(d, PI), d.y, 0), Vector3(mid + form.reach(d, 0.0), d.y, 0), Color("a8e8a0"))
				for w in form.ways:
					if w.kind in ["ring", "bridge"]:
						for i in range(0, w.pts.size() - 2, 2):
							line.call(w.pts[i], w.pts[i + 2], Color("ffd98a"))
				for sweep in form.sweeps:
					if sweep.kind in ["leg", "arch", "lean"]:
						for i in range(0, sweep.pts.size() - 2, 2):
							line.call(sweep.pts[i], sweep.pts[i + 2], Color("ffb8d0"))
			else:
				for a: Array in Blueprint.arches(_plan):
					var p: Vector2 = (a[0] - Blueprint.area_of(_plan).get_center()) * by
					var across: Vector2 = a[1].orthogonal() * _plan.wide * by
					_sheet_lines.append(box(_sheet, Vector3(p.x, 0.03, p.y), Vector3(absf(across.x) + 0.02, 0.012, absf(across.y) + 0.02), Color("e8f0ff"), 1.0))
		for i in _sheet_lines.size():
			_sheet_lines[i].visible = i < amount * _sheet_lines.size()

	func roll_up() -> void:
		if _sheet:
			_sheet.queue_free()
			_sheet = null
			_sheet_lines.clear()

	## Tape along the walls, cones at the corners, a sign, and the pile.
	func fence_off() -> void:
		if _fence:
			return
		_fence = Node3D.new()
		add_child(_fence)
		if _plan.kind == "house":
			if _plan.has("bent"):
				var ring := Grown.ring(_plan)
				for i in ring.size():
					var mid: Vector3 = (ring[i][0] + ring[i][1]) * 0.5
					var d: Vector3 = ring[i][1] - ring[i][0]
					var tape := box(_fence, mid * (1.0 + 0.42 / mid.length()) + Vector3(0, 0.62, 0), Vector3(d.length() * 1.06, 0.09, 0.02), Buildings.ROPE if i % 2 == 0 else Color("33343c"), 0.5 if i % 2 == 0 else 0.0)
					tape.rotation.y = atan2(-d.z, d.x)
					if i % 8 == 0:
						_cone(mid * (1.0 + 0.42 / mid.length()))
			for r: Array in [] if _plan.has("bent") else Blueprint.runs_of(_plan):
				var a := Blueprint._at(_half, r[0], r[1], 0.62, 0.42)
				var z := Blueprint._at(_half, r[0], r[2], 0.62, 0.42)
				var n := maxi(roundi((r[2] - r[1]) / 0.5), 1)
				for i in n:
					box(_fence, a.lerp(z, (i + 0.5) / n), (a - z).abs() / n + Vector3(0.02, 0.09, 0.02), Buildings.ROPE if i % 2 == 0 else Color("33343c"), 0.5 if i % 2 == 0 else 0.0)
				for p: Vector3 in [a, z]:
					_cone(p * Vector3(1, 0, 1))
			var door := Blueprint.side_of(Blueprint.area_of(_plan), Vector2(_plan.openings[0][0], _plan.openings[0][1]))
			var t := (Vector2(_plan.openings[0][0], _plan.openings[0][1]) - Blueprint.area_of(_plan).get_center()).dot(Blueprint.along(door))
			var sign := Furniture.new()
			sign.kind = "sign"
			sign.color = Color("c79a3c")
			sign.text = ["not yet", "wet paint", "mind head", "soon", "shh. work", "no lions"][int(_plan.seed) % 6]
			_fence.add_child(sign)
			sign.position = Blueprint._at(_half, door, t - Blueprint.DOOR * 0.5 - 1.5, 0.0, 0.5)
			var out := Blueprint.out_of(door)
			sign.rotation.y = atan2(-out.x, -out.y)
		elif _plan.kind in ["garden", "mega", "raised", "measured"]:
			for i in 4:
				_cone(_corner(i) * 1.04)
		elif _plan.kind == "street":
			var r := Streets.runs(_plan)[-1]
			for q: Vector2 in [r.position, r.end]:
				_cone(Vector3(q.x, 0, q.y) - _s.position)
		else:
			for a: Array in Blueprint.arches(_plan):
				for s: float in [-1.0, 1.0]:
					var p: Vector2 = a[0] + a[1].orthogonal() * s * (_plan.wide * 0.5 + 0.55) - Blueprint.area_of(_plan).get_center()
					_cone(Vector3(p.x, 0, p.y))
		_find_pile()

	func _cone(at: Vector3) -> void:
		for i in 4:
			box(_fence, at + Vector3(0, 0.05 + i * 0.13, 0), Vector3(0.34 - i * 0.08, 0.13, 0.34 - i * 0.08), Color("e8703c") if i != 2 else Color("f2ede4"), 0.25)

	## Where there is room beside it. The ground there is taken for as long as the work goes on.
	func _find_pile() -> void:
		var area := _yard()
		var spot := Vector2.INF
		for i in 24:
			var p := area.get_center() + Vector2.from_angle(i * TAU / 24.0 + int(_plan.seed)) * (area.size.length() * 0.5 + 1.2 + (i % 3) * 0.7)
			var r := Rect2(p, Vector2.ZERO).grow(0.75)
			if _world.ground.is_free(r, 0.9) and _world.ground.keeps_ways_open(r, 30) and not _world.minds().any(func(m: CatMind) -> bool: return r.grow(1.0).has_point(m._here())):
				spot = p
				break
		_s.pile = spot
		if spot == Vector2.INF:
			return
		var taken := Rect2(spot, Vector2.ZERO).grow(0.75)
		_world.ground.add(taken, false, 0.4)
		_taken.append(taken)
		add_child(pile_node)
		pile_node.position = Vector3(spot.x, 0, spot.y) - _s.position
		var rng := RandomNumberGenerator.new()
		rng.seed = int(_plan.seed)
		for i in 22:
			var c := Manner.quiet(Color(str(_plan.manner.colors[[0, 0, 1, 2][i % 4]])))
			var layer := int(i / 9.0)
			box(pile_node, Vector3((i % 3 - 1) * 0.42 + rng.randf_range(-0.04, 0.04), 0.12 + layer * 0.23, (int(i / 3.0) % 3 - 1) * 0.42), Vector3(0.38, 0.22, 0.38), c)

	## Where he works from: around all of it, or at the foot of the first tower if it's that big.
	func _yard() -> Rect2:
		return Rect2(Mega.hub_of(_plan), Vector2.ZERO).grow(Mega.form_of(_plan).inner(Mega.form_of(_plan).hubs[0], 0.0) + 1.0) if _plan.kind == "mega" else Blueprint.area_of(_plan)

	func set_left(share: float) -> void:
		var n := pile_node.get_child_count()
		for i in n:
			pile_node.get_child(i).visible = i < ceili(share * n)

	## A crane, for what is too high for him.
	func raise_crane() -> void:
		if _crane or not _plan.kind in ["house", "mega", "raised", "measured"] and _plan.get("work", {}).get("real") != true:
			return
		var area := _yard()
		var at := Vector2.INF
		for i in 12:
			var p := area.get_center() + Vector2.from_angle(i * TAU / 12.0 + 0.4) * (area.size.length() * 0.5 + 0.7)
			var r := Rect2(p, Vector2.ZERO).grow(0.45)
			if _world.ground.is_free(r, 0.9) and _world.ground.keeps_ways_open(r, 30) and not _world.minds().any(func(m: CatMind) -> bool: return r.grow(1.0).has_point(m._here())):
				at = p
				_world.ground.add(r, false, 0.4)
				_taken.append(r)
				break
		if not at.is_finite():
			return
		_crane = Node3D.new()
		add_child(_crane)
		_crane.position = Vector3(at.x, 0, at.y) - _s.position
		var high := Blueprint.height_of(_plan) + 5.0
		var yellow := Color("d9a83c")
		var little: bool = _plan.kind == "house" or _plan.has("work") and high < 20.0
		var piece := 0.8 if little else high / 44.0
		var strong := 1.0 if little else 3.4
		for i in ceili(high / piece):
			box(_crane, Vector3(0, piece * (i + 0.5), 0), Vector3(0.26 if i % 2 == 0 else 0.34, 0.0, 0.26 if i % 2 == 0 else 0.34) * strong + Vector3(0, piece * 0.98, 0), yellow, 0.1)
		box(_crane, Vector3(0, 0.15, 0), Vector3(0.9, 0.3, 0.9), Color("62656f"))
		_jib = Node3D.new()
		_jib.position.y = high
		_crane.add_child(_jib)
		var reach := Vector2(_crane.position.x, _crane.position.z).length() + 1.5
		if _plan.kind == "mega":
			reach = minf(_half.x * 1.2, 75.0)
		var part := 0.7 if little else reach / 30.0
		for i in ceili(reach / part):
			box(_jib, Vector3(0, 0, -part * (i + 0.5)), Vector3(0.2 * strong, (0.2 if i % 2 == 0 else 0.28) * strong, part * 0.97), yellow, 0.1)
		box(_jib, Vector3(0, -0.1, strong), Vector3(0.6, 0.6, 0.7) * strong, Color("62656f"))
		_rope = box(_jib, Vector3.ZERO, Vector3(0.03, 1.0, 0.03), Color("d8d8e0"))
		_load = box(_jib, Vector3.ZERO, Vector3(0.5, 0.2, 0.5), Manner.quiet(Color(str(_plan.manner.colors[2]))))

	func crane_tip() -> Vector3:
		return _load.global_position if _crane else Vector3.INF

	func hang_ribbon() -> void:
		if ribbon or _plan.kind != "house":
			return
		ribbon = Node3D.new()
		add_child(ribbon)
		var area := Blueprint.area_of(_plan)
		var p := Vector2(_plan.openings[0][0], _plan.openings[0][1])
		var door := Blueprint.side_of(area, p)
		var t := (p - area.get_center()).dot(Blueprint.along(door))
		for i in 9:
			var q := (i - 4) / 9.0
			box(ribbon, Blueprint._at(_half, door, t + q * Blueprint.DOOR, 0.95 - 0.16 * (1.0 - q * q * 4.0), 0.25), Blueprint._wide(door, 0.03, 0.16, Blueprint.DOOR / 9.0 + 0.02), Color("e0506a"), 0.4)
		for s: float in [-0.14, 0.14]:
			box(ribbon, Blueprint._at(_half, door, t + s, 0.84, 0.28), Blueprint._wide(door, 0.05, 0.24, 0.22), Color("f0788c"), 0.5)

	func live(delta: float) -> void:
		_time += delta
		if _crane:
			var to := _s.next_spot() - _crane.global_position
			var want := atan2(-to.x, -to.z)
			_jib.rotation.y = lerp_angle(_jib.rotation.y, want + 0.06 * sin(_time * 0.7), 1.0 - exp(-1.6 * delta))
			var far := clampf(Vector2(to.x, to.z).length(), 1.0, 30.0 if _plan.kind == "house" else 75.0)
			_swing = lerpf(_swing, far, 1.0 - exp(-1.6 * delta))
			var drop := clampf(_jib.position.y - to.y - 1.3, 0.5, 12.0 if _plan.kind == "house" else 140.0)
			_rope.position = Vector3(0.05 * sin(_time * 1.3), -drop * 0.5, -_swing)
			_rope.scale.y = drop
			_load.position = Vector3(0.08 * sin(_time * 1.3), -drop, -_swing)

	func take_down() -> void:
		for r in _taken:
			_world.ground.remove(r)
		_taken.clear()
		if _fence:
			_fence.queue_free()
			_fence = null
		if _crane:
			_crane.queue_free()
			_crane = null
		pile_node.visible = false
		for n in _stakes + _lines:
			n.visible = false

	func leave() -> void:
		for r in _taken:
			_world.ground.remove(r)
		_taken.clear()
