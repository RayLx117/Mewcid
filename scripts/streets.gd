class_name Streets
extends RefCounted
## Paved ways through the city. Around the computer he likes an open square, like a lobby: only ways, and a few small things.
## Four long streets run out of it, as far as anything stands beside them. From every door a side street leads to the next street
## there is. Beside them stand lamps and trees, where there is room. How they are paved is up to him.
## A plan: {"kind": "street", "area": around all of it, "seed", "manner", "runs": [[x, y, w, h], ...], "posts": [[x, y, see POSTS], ...], "key": which one it is,
##   "door": where a path to somebody's door begins, "cut": how much of its corners the lobby lacks, "middle": trees down the middle of a long one, "belts" and "drives": see Movers,
##   "look": how it all looks in this world, see WayLook. Older worlds have none, there it goes by his manner}

const T := Halls.TILE
const SIDE := 3.4              # metres, a side street
const FAR := 56.0
const PAVINGS := ["checks", "rings", "rays", "bands", "cobbles", "mosaic"]
enum { LAMP, TREE, PLANTER, BENCH, STONES }
const NAMES := ["the long way east", "the long way south", "the long way west", "the long way north"]


static func runs(plan: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r: Array in plan.runs:
		out.append(Rect2(r[0], r[1], r[2], r[3]))
	return out


## Everything that is a street already. to_meet: only what a path may lead to. The middle is round and has benches around it, so a path goes to a road.
static func all(world: World, to_meet := false) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for b in world.buildings.list:
		var plan := Buildings.plan_of(b)
		if plan.kind == "street" and not (to_meet and plan.key == "lobby" and plan.has("look")):
			out.append_array(runs(plan))
	return out


static func is_on(world: World, area: Rect2) -> bool:
	return all(world).any(func(r: Rect2) -> bool: return r.intersects(area))


## The next street that is missing, or nothing: {"key", "runs": [Rect2], "change": the one that gets longer}
static func missing(world: World) -> Dictionary:
	var there := all(world, true)
	var made := {}
	for b in world.buildings.list:
		var plan := Buildings.plan_of(b)
		if plan.kind == "street":
			made[plan.key] = b
	# First the middle, then the four long ones. Hardly anything can keep him from it.
	if not made.has("lobby"):
		return {"key": "lobby", "runs": [Town.LOBBY]}
	for i in 4:
		var lane := lane_of(world, i)
		var key := "long %d" % i
		if not made.has(key):
			return {"key": key, "runs": [lane]}
		var b: Dictionary = made[key]
		var now: Rect2 = runs(Buildings.plan_of(b))[0]
		if b.phase == "done" and lane.get_area() > now.get_area() + 5.0 * minf(lane.size.x, lane.size.y):
			return {"key": key, "runs": [lane.merge(now)], "change": b}
	var all_of_them := world.buildings.list.filter(func(b: Dictionary) -> bool: return b.has("built_by")) # yours first
	all_of_them.append_array(world.buildings.list.filter(func(b: Dictionary) -> bool: return not b.has("built_by")))
	for b: Dictionary in all_of_them:
		if b.has("part") and b.phase == "done" and not made.has("door %d" % int(b.part)) and world.feelings_of("raccoon").age - b.get("no_street", -1e5) > (300.0 if b.has("built_by") else 2000.0):
			var p := world.order.part(int(b.part))
			if p.is_empty():
				continue
			var way := from_door(world, p, there)
			if not way.is_empty():
				return {"key": "door %d" % int(b.part), "runs": way, "part": p}
			b.no_street = world.feelings_of("raccoon").age
	return {}


## What has to be there before a building goes up: the way to where its door will be, and before that more of the road, if it doesn't
## reach that far. {} if there is nothing to do, or no way at all.
static func before(world: World, p: Dictionary) -> Dictionary:
	var key := "door %d" % int(p.id)
	var lanes := {}
	for b in world.buildings.list:
		var plan := Buildings.plan_of(b)
		if plan.kind == "street":
			if plan.key == key:
				return {}
			lanes[plan.key] = b
	if not lanes.has("lobby"):
		return {}
	var there := all(world, true)
	var way := from_door(world, p, there)
	var long := long_of(way) if not way.is_empty() else INF
	if long < 10.0:
		return {"key": key, "runs": way, "part": p}
	for i in 4:
		var b: Dictionary = lanes.get("long %d" % i, {})
		if b.get("phase", "") != "done":
			continue
		var now: Rect2 = runs(b.plan)[0]
		var lane := lane_of(world, i).merge(now)
		if lane.get_area() > now.get_area() + 1.0:
			var more := there.duplicate()
			more.append(lane)
			var then := from_door(world, p, more)
			if not then.is_empty() and long_of(then) < long - 4.0: # rather more road than a path that runs beside where one should be
				return {"key": "long %d" % i, "runs": [lane], "change": b}
	return {"key": key, "runs": way, "part": p} if not way.is_empty() else {}


static func long_of(way: Array) -> float:
	return way.reduce(func(sum: float, r: Rect2) -> float: return sum + maxf(r.size.x, r.size.y), 0.0)


## The long way in one direction, as long as it should be now.
static func lane_of(world: World, i: int, look := {}) -> Rect2:
	var d := Blueprint.out_of(i)
	var lane := _wide_enough(world, i, look)
	var reach := 0.0
	for p in world.order.parts:
		var r := Order.area(p)
		if p.kind == "home" or r.get_center().dot(d) < 0.0:
			continue
		var beside := maxf((r.position - lane.end).dot(d.orthogonal().abs()), (lane.position - r.end).dot(d.orthogonal().abs()))
		if beside < 9.0 * T and not world.buildings.of_part(int(p.id)).is_empty():
			reach = maxf(reach, maxf(r.position.dot(d), r.end.dot(d)))
	var from := absf((Town.LOBBY.end if d.x + d.y > 0.0 else Town.LOBBY.position).dot(d))
	reach = maxf(reach, from + 8.0 * T) # even if nobody lives there yet
	reach = minf(from + ceilf((reach - from) / T) * T, FAR)
	var a := lane.get_center() * d.orthogonal().abs() + d * from
	var half := lane.size * 0.5 * d.orthogonal().abs()
	return Rect2(a - half, half * 2.0).merge(Rect2(a + d * (reach - from) - half, half * 2.0))


## As wide as it is already. A new one is as wide as the middle has it, so everything lines up.
static func _wide_enough(world: World, i: int, look := {}) -> Rect2:
	var d := Blueprint.out_of(i)
	var wide := 5.1
	if look.has("size"):
		wide = WayLook.SIZES[int(look.size)][0]
	else:
		for key: String in ["long %d" % i, "lobby"]:
			var b: int = world.buildings.list.find_custom(func(o: Dictionary) -> bool: return Buildings.plan_of(o).get("key", "") == key)
			if b >= 0:
				var plan := Buildings.plan_of(world.buildings.list[b])
				wide = runs(plan)[0].size.dot(d.orthogonal().abs()) if key != "lobby" else (WayLook.SIZES[int(plan.look.size)][0] if plan.has("look") and plan.look.has("size") else 5.1)
				break
	return Rect2(Halls.LANE.get_center(), Vector2.ZERO).grow(wide * 0.5)


## The size all four ways and the middle can have together: the one he wants, or a smaller one if something stands there from before.
static func fit_size(world: World, want: int) -> int:
	for size in range(want, 0, -1):
		var half: float = WayLook.SIZES[size][0] * 0.5
		var hub := Halls.LANE.get_center()
		var fits := true
		for i in 4:
			var d := Blueprint.out_of(i)
			var long := 12.8 + 8.0 * T
			for b in world.buildings.list:
				if Buildings.plan_of(b).get("key", "") == "long %d" % i:
					long = maxf(long, absf((runs(Buildings.plan_of(b))[0].get_center() - hub).dot(d)) * 2.0 - 12.8)
			var e := d.orthogonal().abs() * half
			var whole := Rect2(hub + d * 12.8 - e, e * 2.0).merge(Rect2(hub + d * long - e, e * 2.0)).grow(-0.05)
			fits = fits and not world.order.parts.any(func(p: Dictionary) -> bool: return Order.area(p).intersects(whole)) \
					and not world.buildings.list.any(func(b: Dictionary) -> bool: return Buildings.plan_of(b).kind != "street" and Blueprint.area_of(Buildings.plan_of(b)).intersects(whole))
		if fits:
			return size
	return 0


## A path that is done ends at a road. Nothing grows where one steps from one onto the other.
static func open_up(world: World, b: Dictionary) -> void:
	if not Buildings.plan_of(b).get("key", "").begins_with("door"):
		return
	for o in world.buildings.list:
		if o.phase == "done" and o.plan.get("kind", "") == "street" and not is_same(o, b) and o.plan.has("look") and not o.plan.look.get("little", []).is_empty():
			for r in runs(b.plan):
				var at := [snappedf(r.position.x, 0.01), snappedf(r.position.y, 0.01), snappedf(r.size.x, 0.01), snappedf(r.size.y, 0.01)]
				if Blueprint.area_of(o.plan).grow(1.0).intersects(r) and not o.plan.get("gaps", []).has(at):
					o.plan.gaps = o.plan.get("gaps", []) + [at]
					world.buildings._show(o)


static func _is_open(world: World, r: Rect2, own: Dictionary) -> bool:
	if world.order.parts.any(func(p: Dictionary) -> bool: return not is_same(p, own) and Order.area(p).grow(-0.05).intersects(r)):
		return false
	return not world.ground.plots_near(r.grow(-0.15)).any(func(plot: Array) -> bool: return not plot[1])


## Straight out of a door until there is a street, or once around a corner.
static func from_door(world: World, p: Dictionary, there: Array[Rect2]) -> Array:
	var area := Order.area(p)
	var door := Order.door(p)
	var d := Blueprint.out_of(Blueprint.side_of(area, door))
	var edge := door + d * ((area.get_center() - door).dot(d) + area.size.dot(d.abs()) * 0.5)
	var straight := _until(world, edge, d, SIDE, there, p)
	if straight.size.x > 0.0:
		return [straight]
	var best := []
	var short := INF
	for out: float in [2.0, 3.0, 4.0]:
		var stub := _strip(edge, d, out * T)
		if not _is_open(world, stub, p):
			break
		for side: float in [-1.0, 1.0]:
			var e := d.orthogonal() * side
			var turn := _until(world, edge + d * (out * T - SIDE * 0.5) + e * SIDE * 0.5, e, SIDE, there, p)
			var long := maxf(turn.size.x, turn.size.y) + out * T
			if turn.size.x > 0.0 and long < short:
				short = long
				best = [stub, turn]
	if best.is_empty():
		best = _twice_around(world, p, there, edge, d)
	return best


## Around two corners, if there is no easier way: out of the door, along the wall, and past the house.
static func _twice_around(world: World, p: Dictionary, there: Array[Rect2], edge: Vector2, d: Vector2) -> Array:
	var best := []
	var short := INF
	var out := 2.0 * T
	var stub := _strip(edge, d, out)
	if not _is_open(world, stub, p):
		return []
	for side: float in [-1.0, 1.0]:
		var e := d.orthogonal() * side
		var from := edge + d * (out - SIDE * 0.5) + e * SIDE * 0.5
		for i in range(1, 14):
			if not _is_open(world, _strip(from + e * (i - 1) * T, e, T), p):
				break
			var along := i * T
			for back: Vector2 in [d, -d]:
				var last := _until(world, from + e * (along - SIDE * 0.5) + back * SIDE * 0.5, back, SIDE, there, p)
				var long := along + maxf(last.size.x, last.size.y)
				if last.size.x > 0.0 and long < short and not Order.area(p).grow(-0.05).intersects(last):
					short = long
					best = [stub, _strip(from, e, along), last]
	return best


static func _strip(from: Vector2, d: Vector2, long: float) -> Rect2:
	var half := d.orthogonal().abs() * SIDE * 0.5
	return Rect2(from - half, half * 2.0).merge(Rect2(from + d * long - half, half * 2.0))


static func _until(world: World, from: Vector2, d: Vector2, _wide: float, there: Array[Rect2], p: Dictionary) -> Rect2:
	var long := 0.0
	while long < 40.0:
		long += 0.425
		var tip := _strip(from + d * (long - 0.4), d, 0.4)
		for r in there:
			if r.intersects(tip.grow(-0.02)):
				# Only if it opens into it with its whole width.
				var over := r.intersection(tip.grow_individual(absf(d.x), absf(d.y), absf(d.x), absf(d.y)))
				if long < 0.9 or over.size.dot(d.orthogonal().abs()) < SIDE * 0.6:
					return Rect2()
				var under := minf(r.size.dot(d.abs()) * 0.5, 1.7) if minf(r.size.x, r.size.y) > 5.0 else 0.0 # a bit of it lies under a big road, so there's no gap wherever that begins
				return _strip(from, d, long - 0.4 + maxf(((r.position if d.x + d.y > 0.0 else r.end) - from - d * (long - 0.4)).dot(d), 0.0) + under)
		if not _is_open(world, tip, p) or not there.has(Town.LOBBY) and Town.LOBBY.intersects(tip):
			return Rect2()
	return Rect2()


## What stands along it. Only where nothing is, and never before a door.
static func posts_for(world: World, about: Dictionary, manner: Dictionary, rng: RandomNumberGenerator, look := {}) -> Array:
	var out := []
	if not look.is_empty() and about.key == "lobby":
		var hub := Town.LOBBY.get_center()
		for q: Array in Plaza.places(look): # in an older world something may stand there already
			var at := hub + Vector2(q[0], q[1])
			var foot: Array[Rect2] = [Rect2(at, Vector2.ZERO).grow(0.3)]
			if Plaza.is_one(q[2]):
				foot = Plaza.solids(look, Vector2(q[0], q[1]), q[2])
			if foot.all(func(r: Rect2) -> bool: return world.ground.is_free(Rect2(r.position + (hub if Plaza.is_one(q[2]) else Vector2.ZERO), r.size), 1.0)):
				out.append([snappedf(at.x, 0.001), snappedf(at.y, 0.001), q[2]])
		return out
	if about.key == "lobby": # small things only, the same in all four corners
		var c := Town.LOBBY.get_center()
		var could := [[[7.0, 7.0, LAMP]], [[7.6, 7.6, PLANTER]], [[8.6, 4.6, BENCH], [4.6, 8.6, BENCH]], [[9.4, 9.4, STONES]], [[9.6, 5.6, LAMP], [5.6, 9.6, LAMP]], [[5.4, 5.4, PLANTER]], [[8.9, 8.9, TREE]]]
		var used: Array[Vector2] = []
		for i in rng.randi_range(2, 4):
			var pick: Array = could.pop_at(rng.randi() % could.size())
			if i == 0 and pick[0][2] != LAMP: # some light has to be
				pick = could.pop_at(0 if could[0][0][2] == LAMP else could.find_custom(func(o: Array) -> bool: return o[0][2] == LAMP))
			if pick.any(func(q: Array) -> bool: return used.any(func(u: Vector2) -> bool: return u.distance_to(Vector2(q[0], q[1])) < 1.7)):
				continue
			for q: Array in pick:
				used.append(Vector2(q[0], q[1]))
				for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
					var at := c + Vector2(q[0], q[1]) * s
					if world.ground.is_free(Rect2(at, Vector2.ZERO).grow(0.5), 1.0):
						out.append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), float(q[2])])
		return out
	if not look.is_empty(): # a road is a road. What stands around stands at the edge of the middle
		return out
	var streets := all(world)
	streets.append_array(about.runs)
	var big: bool = about.key.begins_with("long")
	var trees := clampf(manner.green + (0.3 if manner.layout == "avenue" else 0.0), 0.0, 0.85)
	for r: Rect2 in about.runs:
		var d := Vector2.RIGHT if r.size.x > r.size.y else Vector2.DOWN
		var long := r.size.dot(d)
		var n := maxi(int(long / float(look.get("every", 5.1))), 1)
		for i in n:
			for side: float in [-1.0, 1.0]:
				if not big and (i + int(side > 0.0)) % 2 == 1: # one side, then the other
					continue
				var at := r.get_center() + d * ((i + 0.5) / n - 0.5) * long + d.orthogonal() * side * (r.size.dot(d.orthogonal().abs()) * 0.5 + 0.45)
				var kind := WayLook.post_for(look, i, rng) if not look.is_empty() else 0.0
				var wide := WayLook.wide_of(look, kind) if not look.is_empty() else 0.0
				at += d.orthogonal() * side * maxf(wide - 0.25, 0.0)
				var foot := Rect2(at, Vector2.ZERO).grow(maxf(0.22, wide))
				if streets.any(func(o: Rect2) -> bool: return o.grow(0.1).intersects(foot)) or not world.ground.is_free(foot, 1.2) or not world.ground.keeps_ways_open(foot, 30) \
						or world.order.parts.any(func(p: Dictionary) -> bool: return Order.area(p).grow(0.5).intersects(foot) or world.halls.openings_of(p).any(func(o: Vector2) -> bool: return o.distance_to(at) < 2.8)) \
						or world.halls.list.any(func(h: Dictionary) -> bool: return Halls._rects(h).any(func(o: Rect2) -> bool: return o.grow(0.5).intersects(foot))):
					continue
				if kind > 0.0:
					out.append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), kind])
					continue
				out.append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), 1.0 if (i % 2 == 1 if trees > 0.4 else i % 4 == 1) and rng.randf() < trees + 0.3 else 0.0])
	return out


static func plan_for(world: World, about: Dictionary, manner: Dictionary, rng: RandomNumberGenerator, look := {}) -> Dictionary:
	var box: Rect2 = about.runs[0]
	for r: Rect2 in about.runs:
		box = box.merge(r)
	var before: Dictionary = about.change.plan if about.has("change") else {}
	var plan := {"kind": "street", "key": about.key, "area": [box.position.x, box.position.y, box.size.x, box.size.y], "seed": before.get("seed", rng.randi() % 1000000), "manner": before.get("manner", manner).duplicate(true), "quirks": [],
		"runs": about.runs.map(func(r: Rect2) -> Array: return [r.position.x, r.position.y, r.size.x, r.size.y]), "posts": []}
	if not before.is_empty(): # the rest of it looks like the beginning
		look = before.get("look", {})
	if not look.is_empty():
		plan.look = look.duplicate(true)
		if about.key != "lobby": # what stands around the middle isn't needed here
			plan.look.figures = []
			plan.look.strewn = 0.0
		if plan.look.has("size"): # the middle says how wide everything is
			var hub: int = world.buildings.list.find_custom(func(o: Dictionary) -> bool: return Buildings.plan_of(o).get("key", "") == "lobby")
			var its: Dictionary = Buildings.plan_of(world.buildings.list[hub]).get("look", {}) if hub >= 0 else {}
			plan.look.size = float(fit_size(world, int(look.size))) if about.key == "lobby" else float(its.get("size", look.size))
	if about.has("part"): # where it begins
		var place := Order.area(about.part)
		var out := Blueprint.out_of(Blueprint.side_of(place, Order.door(about.part)))
		var begins := Order.door(about.part) + out * ((place.get_center() - Order.door(about.part)).dot(out) + place.size.dot(out.abs()) * 0.5)
		plan.door = [begins.x, begins.y]
		var last: Rect2 = about.runs[-1]
		var goes: Vector2 = WayLook._leads(about.runs[-2], last) if about.runs.size() > 1 else out # at the end
		var flat := goes.x != 0.0
		var from: Vector2 = about.runs[-2].get_center() if about.runs.size() > 1 else begins
		var tip := last.get_center() + goes * last.size * 0.5
		for r in all(world, true):
			if r.grow(0.06).has_point(tip) and not about.runs.has(r):
				var near := from.clamp(r.position, r.end)
				plan.meets = [near.x, last.get_center().y] if flat else [last.get_center().x, near.y]
				break
	if about.key == "lobby":
		plan.cut = [0, 0, 2, 3, 4][rng.randi() % 5]
	elif about.key.begins_with("long"):
		plan.middle = before.get("middle", 1.0 if rng.randf() < 0.25 else 0.0)
	plan.posts = (before.get("posts", []) if look.is_empty() or about.key == "lobby" else []) + posts_for(world, about, plan.manner, rng, plan.get("look", {}))
	if before.has("gaps"):
		plan.gaps = before.gaps.duplicate(true)
	if not before.get("belts", []).is_empty(): # and what moves in it gets longer, too
		plan.drives = before.get("drives", []).duplicate(true)
		plan = Movers.into(world, plan) if not Movers.belts_for(world, plan).is_empty() else plan
	elif about.key.begins_with("long") and Movers.has_sidewalks(plan): # its sidewalks move from the first day on
		var moves := Movers.into(world, plan)
		plan = moves if not moves.is_empty() else plan
	return plan


static func solids(plan: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var hub := Town.LOBBY.get_center()
	for p: Array in plan.posts:
		if Plaza.is_one(p[2]):
			for r in Plaza.solids(plan.look, Vector2(p[0], p[1]) - hub, p[2]):
				out.append(Rect2(r.position + hub, r.size))
			continue
		out.append(Rect2(p[0], p[1], 0, 0).grow(WayLook.wide_of(plan.look, p[2]) if p[2] >= 10.0 else [0.17, 0.17, 0.4, 0.55, 0.4][int(p[2])]))
	out.append_array(Movers.solids(plan))
	return out


## How light a slab is, and how much of another color it has. at: in tiles, from the middle of everything.
static func _tone(paving: String, at: Vector2, number: int) -> Vector2:
	var ring := maxf(absf(at.x), absf(at.y))
	var luck := (absi(hash(at.round() * 7.0 + Vector2(number, 0))) % 100) * 0.01
	match paving:
		"rings": return Vector2(0.62 + 0.1 * (int(at.length() + 0.5) % 2), 0.55 if int(at.length() + 0.5) % 4 == 2 else 0.0)
		"rays": return Vector2(0.66 + 0.08 * int(sin(at.angle() * 12.0 + 0.4) > 0.0), 0.45 if sin(at.angle() * 6.0 + 0.4) > 0.55 else 0.0)
		"bands": return Vector2(0.64 + 0.07 * (posmod(int(at.x + at.y + 100.0), 2)), 0.5 if posmod(int(ring + 0.5), 3) == 0 else 0.0)
		"cobbles": return Vector2(0.58 + 0.16 * luck, 0.12 * luck)
		"mosaic": return Vector2(0.64 + 0.1 * luck, 0.75 * float(luck > 0.62))
	return Vector2(0.62 + 0.1 * (posmod(int(floorf(at.x) + floorf(at.y)), 2)), 0.0)


static func _slab(out: Array, plan: Dictionary, at: Vector2, size: Vector2, colors: Array, side: int) -> void:
	var stone := Color("8e8b93").lerp(colors[0], 0.25)
	var c := Blueprint.area_of(plan).get_center()
	var paving: String = plan.manner.get("paving", "checks")
	var small: int = 2 if paving in ["cobbles", "mosaic"] else 1
	for x in small:
		for y in small:
			var p := at + (Vector2(x + 0.5, y + 0.5) / small - Vector2(0.5, 0.5)) * size
			var t := _tone(paving, (p - Halls.LANE.get_center()) / T * small, int(plan.seed) % 90)
			var part := size / small - Vector2.ONE * 0.05
			Blueprint._add(out, 0, Vector3(p.x - c.x, 0.006, p.y - c.y), Vector3(part.x, 0.012, part.y), stone.lerp(colors[[2, 3][int(plan.seed) % 2]], t.y * 0.6), t.x, 0.0, false, 0.0, side)


## Slab by slab, from the middle outward.
static func blocks(plan: Dictionary, rng: RandomNumberGenerator) -> Array:
	if plan.has("look"):
		return WayLook.blocks(plan)
	var out := []
	var m: Dictionary = plan.manner
	var colors: Array = m.colors.map(func(c: Variant) -> Color: return Manner.quiet(Color(str(c))))
	var c := Blueprint.area_of(plan).get_center()
	var n := 0
	if plan.key == "lobby":
		var r := runs(plan)[0]
		var many := roundi(r.size.x / T)
		var cut: int = int(plan.get("cut", 0))
		for x in many:
			for y in many:
				var from_corner := mini(x, many - 1 - x) + mini(y, many - 1 - y)
				var at := r.position + Vector2(x + 0.5, y + 0.5) * T
				var ring := maxf(absf(at.x - c.x), absf(at.y - c.y))
				if from_corner < cut or ring < 1.2:
					continue
				_slab(out, plan, at, Vector2.ONE * T, colors, int(ring / T) * 8 + int((at - c).angle() / TAU * 8.0 + 4.0))
				if (x + y) % 7 == 3 and ring > 4.0 and absf(at.x - c.x) > 3.0 and absf(at.y - c.y) > 3.0 and int(plan.seed) % 3 != 0: # a light in the ground
					Blueprint._add(out, 5, Vector3(at.x - c.x + T * 0.5, 0.014, at.y - c.y + T * 0.5), Vector3(0.2, 0.012, 0.2), Blueprint.GLOW, 1.0, 0.8, false, 0.0, int(ring))
	for r in runs(plan) if plan.key != "lobby" else ([] as Array[Rect2]):
		var d := Vector2.RIGHT if r.size.x > r.size.y else Vector2.DOWN
		var e := d.orthogonal().abs()
		var long := r.size.dot(d)
		var wide := r.size.dot(e)
		var steps := maxi(ceili(long / T), 1)
		var lanes := roundi(wide / T)
		var back: bool = r.get_center().dot(d) < 0.0 and plan.key.begins_with("long") # outward from the middle, so a longer one keeps its stones
		for i in steps:
			var a := i * T
			var b := minf(a + T, long)
			if b - a < 0.1:
				continue
			var t := (a + b) * 0.5 - long * 0.5
			var mid := r.get_center() + d * (-t if back else t)
			for k in lanes:
				_slab(out, plan, mid + e * ((k + 0.5) / lanes - 0.5) * (wide - 0.3), d * (b - a) + e * (wide - 0.3) / lanes, colors, n + i)
			mid -= c
			for s: float in [-1.0, 1.0]: # the curb
				var p := mid + e * s * (wide * 0.5 - 0.09)
				var size := d * (b - a) + e * 0.16
				Blueprint._add(out, 0, Vector3(p.x, 0.02, p.y), Vector3(size.x, 0.04, size.y), colors[1], 0.88, 0.0, false, 0.0, n + i)
			if lanes == 3 and plan.get("middle", 0.0) > 0.5: # a green line down the middle, low enough to step over
				Blueprint._add(out, 0, Vector3(mid.x, 0.03, mid.y), Vector3(absf(d.x) * (b - a) + e.x * 0.5, 0.05, absf(d.y) * (b - a) + e.y * 0.5), Color.from_ok_hsl(0.35, 0.36, 0.5), 0.75, 0.0, false, 0.0, n + i)
			elif lanes == 3 and i % 3 == 1:
				Blueprint._add(out, 0, Vector3(mid.x, 0.014, mid.y), Vector3(absf(d.x) * 0.8 + e.x * 0.14, 0.008, absf(d.y) * 0.8 + e.y * 0.14), Blueprint.GLOW, 0.9, 0.55, false, 0.0, n + i)
		n += steps
	if plan.has("belts"):
		Movers.blocks(out, plan, colors)
	for i in plan.posts.size():
		var p := Vector2(plan.posts[i][0], plan.posts[i][1]) - c
		var from := out.size()
		var kind := int(plan.posts[i][2])
		if kind == LAMP:
			Garden.lamp_post(out, Vector3(p.x, 0, p.y), colors, i)
		elif kind == BENCH:
			Garden._thing(out, plan, ["bench", p, (-p).angle()], colors, colors[1])
		elif kind == STONES:
			Garden._thing(out, plan, ["stone", p, 0.3 * i], colors, colors[1])
		elif kind == PLANTER:
			Blueprint._add(out, 6, Vector3(p.x, 0.2, p.y), Vector3(0.8, 0.4, 0.8), colors[1], 0.78, 0.0, false, 0.0, i)
			for q: Vector2 in [Vector2(0.18, 0.18), Vector2(-0.18, 0.18), Vector2(-0.18, -0.18), Vector2(0.18, -0.18)]:
				var tall := 0.25 + 0.2 * absf(sin(q.angle() * 3.0 + i))
				Blueprint._add(out, 6, Vector3(p.x + q.x, 0.4 + tall * 0.5, p.y + q.y), Vector3(0.32, tall, 0.32), Garden._leaf(plan, 0.3), 0.78, 0.0, false, 0.0, i)
				Blueprint._add(out, 6, Vector3(p.x + q.x, 0.44 + tall, p.y + q.y), Vector3(0.24, 0.12, 0.24), colors[3] if q.x > 0.0 else Color("e8dfc8"), 0.98, 0.1, false, 0.0, i)
		else:
			Blueprint._add(out, 6, Vector3(p.x, 0.16, p.y), Vector3(0.62, 0.32, 0.62), colors[1], 0.75, 0.0, false, 0.0, i)
			var own := RandomNumberGenerator.new()
			own.seed = hash(plan.posts[i])
			Garden.tree(out, Vector3(p.x, 0.25, p.y), m.get("tree", "round"), 0.8, plan, false, own, i)
		for k in range(from, out.size()): # one after the other
			out[k][Blueprint.STAGE] = 6
			out[k][Blueprint.SIDE] = i
	return out


## How high what stands there is, in the order of solids: one can sit on a bench.
static func highs(plan: Dictionary) -> Array[float]:
	var out: Array[float] = []
	for p: Array in plan.posts:
		if Plaza.is_one(p[2]):
			for r in Plaza.solids(plan.look, Vector2(p[0], p[1]) - Town.LOBBY.get_center(), p[2]):
				out.append(Plaza.high_of(p[2]))
		else:
			out.append(2.8)
	return out


static func is_sound(p: Dictionary) -> bool:
	var rows := func(list: Variant, n: int) -> bool: return list is Array and list.size() < 200 and list.all(func(r: Variant) -> bool: return r is Array and r.size() == n and r.all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)))
	if p.has("gaps") and not rows.call(p.gaps, 4) or p.has("door") and not rows.call([p.door], 2) or p.has("meets") and not rows.call([p.meets], 2):
		return false
	if p.has("look") and not WayLook.is_sound(p.look):
		return false
	return Movers.is_sound(p) and p.get("key") is String and rows.call(p.get("runs"), 4) and not p.runs.is_empty() and p.posts.all(func(r: Array) -> bool: return r[2] >= 0.0 and (r[2] < 5.0 or p.has("look") and Plaza.is_one(r[2]) or p.has("look") and r[2] >= 10.0 and r[2] < 20.0 + p.look.figures.size())) and p.runs.all(func(r: Array) -> bool: return r[2] > 0.0 and r[3] > 0.0 and r[2] < 80.0 and r[3] < 80.0) and rows.call(p.get("posts"), 3)
