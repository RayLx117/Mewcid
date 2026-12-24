class_name Order
extends RefCounted
## How the cat keeps its world in order: what belongs together, which parts the world has, what
## goes where in them, and how well it all sits. Every cat weighs these things differently, and what
## it turns out to enjoy slowly shifts the weights. A few dozen numbers, saved with the world.
##
## The parts are loose plots around the computer. The cat fills the near ones first.

const MARGIN := 1.6           # between two parts
const JOIN := 0.46            # how alike things must be to share a part
const FRONT := 3              # tiles before a door that no other place may take, so a wide carpet fits
const HOME := 0               # the part that was here from the start
const TRIES := 34
const EDGES := ["wall", "window", "lights"]
const WALL := 3.15            # metres of room one piece of wall takes
const BY_THE_WALL := ["shelf", "bed", "lamp", "bench", "easel", "notebook"]
const AROUND := ["bench", "stool", "lamp", "stool"] # what comes to a piece in the middle of a place
const FURTHEST := 100.0       # metres from the computer

## What makes things belong together, to this cat.
var wanted := []                 # where you want the next one, see Architect.near_of
var sorting := {"subject": 0.9, "color": 0.3, "kind": 0.3, "feeling": 0.2}
## What makes a spot feel right, -1 to 1 each.
var eye := {"near": 0.5, "line": 0.0, "middle": 0.0, "mirror": 0.0, "edge": 0.0, "room": 0.3, "color": 0.2, "view": 0.3, "door": 0.0}
var fence := "low wall"
## {"id", "name", "kind": "things" | "yard" | "home", "area": [x, y, w, h], "door": [x, y], "color", "why", "born", "looked", "way": bool}
var parts: Array[Dictionary] = []
var mess := 0.0               # how much it could be better, as far as it has looked

var whose := "cat"
var _world: World


static func newborn(world: World, rng: RandomNumberGenerator) -> Order:
	var o := Order.new()
	o._world = world
	for key: String in o.sorting:
		o.sorting[key] = clampf(o.sorting[key] + rng.randfn(0.0, 0.28), 0.05, 1.3)
	for key: String in o.eye:
		o.eye[key] = clampf(o.eye[key] + rng.randfn(0.0, 0.42), -1.0, 1.0)
	o.fence = ["low wall", "hedge", "posts", "stones"][rng.randi() % 4]
	if world.bare: # it asks for a home when it wants one, see architect.gd
		return o
	o.parts.append({"id": HOME, "name": "home", "kind": "home", "area": [-22.4, -13.1, 9.4, 10.6], "door": [-12.8, -4.4], "color": "8a7c92",
			"why": "This was here when I woke up.", "born": 0.0, "looked": 0.0, "way": false})
	return o


## Another animal's idea of order. The ground is shared, so both know all the places, but each only
## keeps its own.
static func beside(first: Order, who: String, rng: RandomNumberGenerator) -> Order:
	var o := newborn(first._world, rng)
	o.whose = who
	o.parts = first.parts
	if o.fence == first.fence:
		o.fence = ["low wall", "hedge", "posts", "stones"][(["low wall", "hedge", "posts", "stones"].find(first.fence) + 1 + rng.randi() % 3) % 4]
	return o


static func keeper_of(p: Dictionary) -> String:
	return p.get("by", "cat")


func my_parts() -> Array[Dictionary]:
	return parts.filter(func(p: Dictionary) -> bool: return keeper_of(p) == whose)


func _f() -> Feelings:
	return _world.feelings_of(whose)


func part(id: int) -> Dictionary:
	for p in parts:
		if int(p.id) == id:
			return p
	return {}


static func area(p: Dictionary) -> Rect2:
	return Rect2(p.area[0], p.area[1], p.area[2], p.area[3])


static func door(p: Dictionary) -> Vector2:
	return Vector2(p.door[0], p.door[1])


## What stands in a part, furnishings left out.
func members(p: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in _world.items_in(area(p).grow(1.0)):
		if int(item.get("part", -1)) == int(p.id) and item.type != "furniture":
			out.append(item)
	return out


func furnishings(p: Dictionary, kind := "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in _world.items_in(area(p).grow(2.5)):
		if int(item.get("part", -1)) == int(p.id) and item.type == "furniture" and (kind == "" or item.kind == kind):
			out.append(item)
	return out


## Metres from the computer to the far side of the furthest part.
func reach() -> float:
	var far := 22.0
	for p in parts:
		var a := area(p)
		far = maxf(far, maxf(maxf(absf(a.position.x), absf(a.end.x)), maxf(absf(a.position.y), absf(a.end.y))))
	return far


# --- What belongs together -----------------------------------------------------------------

## 0 to 1.
func closeness(a: Dictionary, b: Dictionary) -> float:
	var sum := 0.0
	var total := 0.0
	for key: String in sorting:
		total += sorting[key]
		sum += sorting[key] * _alike(key, a, b)
	return sum / total


static func _alike(key: String, a: Dictionary, b: Dictionary) -> float:
	match key:
		"subject": return related(World.name_of(a), World.name_of(b))
		"color":
			var x := tone_of(a)
			var y := tone_of(b)
			var turn := absf(angle_difference(x.h * TAU, y.h * TAU)) / PI
			return clampf(1.0 - turn * 2.6 * minf(x.s, y.s) * 1.8 - absf(x.v - y.v) * 0.7, 0.0, 1.0)
		"kind": return 1.0 if a.type == b.type else 0.0
		"feeling": return clampf(1.0 - absf(a.fondness - b.fondness) * 2.2, 0.0, 1.0)
	return 0.0


static func related(one: String, two: String) -> float:
	return Cards.related(one, two)


static func tone_of(item: Dictionary) -> Color:
	if item.has("color"):
		return Color(str(item.color))
	var sum := Color(0, 0, 0)
	for i in 3:
		sum += Color(str(item.colors[i])) / 3.0
	return sum


func belongs(item: Dictionary, p: Dictionary) -> float:
	var all: Array[float] = []
	for other in members(p):
		if not is_same(other, item):
			all.append(closeness(item, other))
	if all.is_empty():
		return 0.0
	all.sort()
	all.reverse()
	var sum := 0.0
	var n := mini(all.size(), 3) # a few good friends are enough
	for i in n:
		sum += all[i] / n
	return sum


## How much this has in common with whatever happens to be here.
func usual(item: Dictionary) -> float:
	var sum := 0.0
	var n := 0
	var all := _world.made_by(whose)
	for i in range(0, all.size(), maxi(all.size() / 40, 1)):
		var other := all[i]
		if other.type != "furniture" and not is_same(other, item):
			sum += closeness(item, other)
			n += 1
	return sum / n if n > 5 else 0.0


# --- Where something goes ------------------------------------------------------------------

## Finds a place for something: {"part", "at", "turn", "score", "why", "new"}, or nothing if
## there is no room at all. Doesn't change the thing itself, but may add a part to the world.
func place(item: Dictionary, avoid: Array, rng: RandomNumberGenerator, may_start := true) -> Dictionary:
	var ranked := []
	# The more places there are, the less picky it gets about starting yet another.
	# But sharing a part has to mean more to this cat than any two things here have in common anyway.
	var own := my_parts()
	var enough := maxf(maxf(JOIN, usual(item) + 0.08) - 0.012 * maxf(own.size() - 8.0, 0.0), 0.3)
	# While there are places with hardly anything in them, those get filled first.
	var young := own.filter(func(p: Dictionary) -> bool: return p.kind == "things" and members(p).size() < 4).size()
	enough = maxf(enough - 0.07 * maxf(young - 1.0, 0.0), 0.22)
	for p in own:
		if p.kind == "things":
			var fits := belongs(item, p) + (0.12 if has_walls(p) and goes_by_the_wall(item) else 0.0)
			if p.has("for") and related(p.for, World.name_of(item)) > 0.5: # that's what the room is for
				ranked.append([1.6 + fits * 0.2, p])
			elif p.get("far", false) and _f().age - p.born < 7000.0 and rng.randf() < 0.65: # that's where it lives now
				ranked.append([2.0, p])
			elif fits >= enough:
				ranked.append([fits, p])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var full := {}
	for row: Array in ranked.slice(0, 5):
		var spot := best_spot(item, row[1], avoid, rng)
		if not spot.is_empty():
			spot.belongs = row[0]
			return spot
		if full.is_empty():
			full = row[1]
	if not may_start:
		return {}
	var fresh := _start_part(item, full, rng)
	if fresh.is_empty():
		return {}
	var spot := best_spot(item, fresh, avoid, rng)
	if spot.is_empty():
		_drop(fresh)
		return {}
	spot.belongs = 0.5
	spot.new = true
	return spot


# --- Places along the walls ----------------------------------------------------------------
# Every wall has places in front of it that nobody sees: that's where things go. Their back is to the wall, they look into
# the room, and whoever makes one stands in front of it, inside.

const OFF_THE_WALL := 0.6     # metres from the edge of a place to the back of a thing

## What belongs in front of a wall.
static func goes_by_the_wall(item: Dictionary) -> bool:
	return item.type != "furniture" or item.kind in BY_THE_WALL


func has_walls(p: Dictionary) -> bool:
	var b := _world.buildings.of_part(int(p.get("id", -1)))
	return not b.is_empty() and Buildings.plan_of(b).get("kind", "") == "house"


## The stretches of wall in a place, or where they would be: [side, from, to], see Blueprint.
func walls_of(p: Dictionary) -> Array:
	var b := _world.buildings.of_part(int(p.id))
	var plan := Buildings.plan_of(b) if not b.is_empty() else {}
	if plan.get("kind", "") != "house":
		plan = {"kind": "house", "area": p.area, "openings": _world.buildings.openings_of(p), "gaps": [], "manner": {"high": 3.0, "opening": "square"}}
	return Blueprint.runs_of(plan)


## The free places along the walls that this fits in, best first: [score, spot, turn, size].
func slots(item: Dictionary, p: Dictionary, avoid: Array, rng: RandomNumberGenerator) -> Array:
	var others := members(p).filter(func(o: Dictionary) -> bool: return not is_same(o, item))
	var straight := item.duplicate()
	straight.turn = 0
	var size := World.size_of(straight) # as seen from the front
	var room := area(p)
	var c := room.get_center()
	var corner := room.size * 0.5
	var out := []
	var plan := Buildings.plan_of(_world.buildings.of_part(int(p.id))) if not _world.buildings.of_part(int(p.id)).is_empty() else {}
	for run: Array in walls_of(p):
		var back := Blueprint.out_of(int(run[0]))
		var along := Blueprint.along(int(run[0]))
		var end := corner.dot(along.abs()) - 0.5
		var from: float = run[1] + (0.45 if absf(run[1]) > end else 0.7) + size.x * 0.5 # not right behind a door
		var to: float = run[2] - (0.45 if absf(run[2]) > end else 0.7) - size.x * 0.5
		if to < from:
			continue
		var at := [from, to, (from + to) * 0.5]
		var t := from + 0.5
		while t < to:
			at.append(t)
			t += 0.5
		for o: Dictionary in others: # right beside what is there already, so there's room for more
			var beside: float = (World.spot_of(o) - c).dot(along)
			var wide := World.size_of(o).dot(along.abs())
			for s: float in [-1.0, 1.0]:
				at.append(beside + s * ((wide + size.x) * 0.5 + Ground.GAP + 0.05))
		for k: float in at:
			if k < from - 0.01 or k > to + 0.01:
				continue
			var spot := (c + back * (corner.dot(back.abs()) - OFF_THE_WALL - size.y * 0.5 - (Grown.inset(plan, int(run[0]), k - size.x * 0.5 - 0.45, k + size.x * 0.5 + 0.45) if plan.has("bent") else 0.0)) + along * k).snappedf(0.05)
			var turn := World.turn_toward(spot, spot - back * 5.0)
			var takes := Vector2(size.y, size.x) if turn % 2 == 1 else size
			var here := Rect2(spot - takes * 0.5, takes)
			if not _world.ground.is_free(here) or _world.buildings.too_low(int(p.id), here, height_of(item)) \
					or not _world.ground.is_walkable(spot - back * (size.y * 0.5 + 1.25)) or avoid.any(func(a: Vector2) -> bool: return here.grow(1.0).has_point(a)):
				continue
			var score := judge_spot(item, spot, p, others) + rng.randf() * 0.1
			if size.x > 2.2: # something wide has a wall to itself
				score += 0.5 - absf(k - (run[1] + run[2]) * 0.5) * 0.15
			out.append([score, spot, turn, takes])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out


## This one could be what the middle of the place is about.
func _is_for_the_middle(item: Dictionary, p: Dictionary, others: Array) -> bool:
	return item.type == "piece" and has_a_middle(p) and centerpiece(p).is_empty() \
			and others.filter(func(o: Dictionary) -> bool: return o.get("fondness", 0.0) > item.get("fondness", 0.0) + 0.05).size() <= others.size() / 4


## The spot in a part that feels most right to this cat, out of a handful it can picture.
func best_spot(item: Dictionary, p: Dictionary, avoid: Array, rng: RandomNumberGenerator) -> Dictionary:
	var room := area(p).grow(-0.5)
	var size := World.size_of(item)
	size = Vector2.ONE * maxf(size.x, size.y)
	var others := members(p).filter(func(o: Dictionary) -> bool: return not is_same(o, item))
	var middle := room.get_center()
	if p.kind in ["things", "home"] and goes_by_the_wall(item):
		if _is_for_the_middle(item, p, others):
			for row: Array in _good_spots(item, p, others, [middle, middle + Vector2(0.75, 0), middle - Vector2(0.75, 0), middle + Vector2(0, 0.75), middle - Vector2(0, 0.75)] as Array[Vector2], size, avoid, rng):
				if _world.ground.keeps_ways_open(Rect2(row[1] - size * 0.5, size)):
					return {"part": int(p.id), "at": row[1], "turn": World.turn_toward(row[1], _facing(item, row[1], p, others) + Vector2(0.05, 0.0)), "score": row[0], "why": _why(item, row[1], p, others), "new": false}
		if has_walls(p) or posmod(int(item.get("seed", 1)), 9) != 0: # out in the open it now and then puts one where it likes
			for row: Array in slots(item, p, avoid, rng).slice(0, 8):
				if _world.ground.keeps_ways_open(Rect2(row[1] - row[3] * 0.5, row[3])):
					return {"part": int(p.id), "at": row[1], "turn": row[2], "score": row[0], "why": _why(item, row[1], p, others), "new": false}
			if has_walls(p) and item.type != "furniture": # every wall is full
				return {}
	var spots: Array[Vector2] = [middle]
	for i in TRIES:
		spots.append(room.position + Vector2(rng.randf(), rng.randf()) * room.size)
	for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: # along the walls
		for i in 3:
			spots.append(middle + side * (room.size * 0.5 - size * 0.5 - Vector2.ONE * rng.randf_range(0.3, 0.9)) + side.orthogonal() * room.size * rng.randf_range(-0.42, 0.42))
	for o: Dictionary in others: # in line with something, or as its mirror image
		var at := World.spot_of(o)
		var step := (World.size_of(o) + size) * 0.5 + Vector2.ONE * (Ground.GAP + 0.1)
		spots.append_array([at + Vector2(step.x, 0), at - Vector2(step.x, 0), at + Vector2(0, step.y), at - Vector2(0, step.y)])
		spots.append(Vector2(middle.x * 2.0 - at.x, at.y))
		spots.append(Vector2(at.x, middle.y * 2.0 - at.y))
	var good := _good_spots(item, p, others, spots, size, avoid, rng)
	if good.is_empty(): # not at a glance, so it looks properly
		spots.clear()
		for x in int(room.size.x - size.x) + 1:
			for y in int(room.size.y - size.y) + 1:
				spots.append(room.position + size * 0.5 + Vector2(x, y))
		good = _good_spots(item, p, others, spots, size, avoid, rng)
	for row: Array in good.slice(0, 5):
		if _world.ground.keeps_ways_open(Rect2(row[1] - size * 0.5, size)):
			return {"part": int(p.id), "at": row[1], "turn": World.turn_toward(row[1], _facing(item, row[1], p, others) + Vector2(0.05, 0.0)), "score": row[0], "why": _why(item, row[1], p, others), "new": false}
	return {}


## [score, spot] for each spot with enough room, best first.
func _good_spots(item: Dictionary, p: Dictionary, others: Array, spots: Array[Vector2], size: Vector2, avoid: Array, rng: RandomNumberGenerator) -> Array:
	var room := area(p).grow(-0.5)
	var good := []
	for spot in spots:
		spot = spot.snappedf(0.25)
		var here := Rect2(spot - size * 0.5, size)
		if not room.encloses(here) or not _world.ground.is_free(here) or _world.buildings.too_low(int(p.id), here, height_of(item)):
			continue
		var crowded := false
		for a: Vector2 in avoid:
			crowded = crowded or here.grow(1.0).has_point(a)
		if not crowded:
			good.append([judge_spot(item, spot, p, others) + rng.randf() * 0.04, spot])
	good.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return good


## About -1 to 1.
func judge_spot(item: Dictionary, spot: Vector2, p: Dictionary, others: Array) -> float:
	var facts := facts_of(item, spot, p, others)
	var sum := 0.0
	var total := 0.001
	for key: String in facts:
		sum += eye[key] * (facts[key] - 0.35)
		total += absf(eye[key])
	return sum / total * 1.4 + sense(item, spot, p, others) * (_habit() if _world.buildings.of_part(int(p.id)).is_empty() else 1.6)


# --- What makes a place easy to be in ------------------------------------------------------
# Loose rules. How much they count depends on how tidy an animal is, every place has its own way with them, and now
# and then a thing stands somewhere against all of them.

func _habit() -> float:
	return clampf(0.75 + 0.5 * _f().who.get("tidy", 0.0), 0.2, 1.25)


## A number from 0 to 1 that a place keeps for good, a different one for each question.
static func _own(p: Dictionary, about: String) -> float:
	return (hash("%s %s %s" % [p.id, p.get("born", 0.0), about]) & 0xffff) / 65535.0


## Some places are about the one thing in their middle. The others keep it open.
static func has_a_middle(p: Dictionary) -> bool:
	return _own(p, "middle") < 0.6


## The piece that stands in the middle, if there is one.
func centerpiece(p: Dictionary) -> Dictionary:
	var c := area(p).get_center()
	var best := {}
	for item in members(p):
		if item.type == "piece" and World.spot_of(item).distance_to(c) < 1.6 and (best.is_empty() or World.spot_of(item).distance_to(c) < World.spot_of(best).distance_to(c)):
			best = item
	return best


## -1 to 1: does it stand where one would expect it? Pictures and pieces near a wall, looking in. The one that matters most
## in the middle, with room to walk around it. Nothing in front of the way in.
func sense(item: Dictionary, spot: Vector2, p: Dictionary, others: Array) -> float:
	if not p.kind in ["things", "home"] or posmod(int(item.get("seed", 1)), 9) == 0 and _world.buildings.of_part(int(p.id)).is_empty(): # this one it puts where it likes
		return 0.0
	var room := area(p)
	var c := room.get_center()
	var size := World.size_of(item)
	var wide := maxf(size.x, size.y) * 0.5
	var to_wall := minf(minf(spot.x - room.position.x, room.end.x - spot.x), minf(spot.y - room.position.y, room.end.y - spot.y)) - wide
	var to_middle := spot.distance_to(c)
	var middle_is: Variant = null
	var better := 0
	for o: Dictionary in others:
		if o.type == "piece" and World.spot_of(o).distance_to(c) < 1.6:
			middle_is = o
		better += int(o.get("fondness", 0.0) > item.get("fondness", 0.0) + 0.05)
	var kind: String = item.get("kind", "")
	if item.type == "piece" and has_a_middle(p) and middle_is == null and better <= others.size() / 4:
		return 1.4 - clampf(to_middle / 2.0, 0.0, 2.0)
	if kind == "rug":
		return 0.6 - to_middle * 0.25
	var out := 0.0
	if item.type != "furniture" or kind in BY_THE_WALL:
		var walled := 1.0 if is_room(p) else 0.6 # an open place has edges, too, but nothing to lean on
		out += walled * (0.65 - clampf(absf(to_wall - 0.5) - 0.4, 0.0, 3.0) * 0.6)
	if middle_is != null: # one wants to walk around that
		var clear := to_middle - wide - maxf(World.size_of(middle_is).x, World.size_of(middle_is).y) * 0.5
		out -= clampf(2.0 - clear, 0.0, 1.0) * 0.8
	elif to_middle < 2.2 + wide: # an open middle is worth something as well
		out -= 0.6
	return clampf(out, -1.0, 1.0)


## Which way something looks: what stands at a wall looks into the room, the rest to whoever comes in.
func _facing(item: Dictionary, spot: Vector2, p: Dictionary, others: Array) -> Vector2:
	var room := area(p)
	var c := room.get_center()
	var size := World.size_of(item)
	if p.kind in ["things", "home"] and spot.distance_to(c) > 2.0:
		var best := INF
		var into := c
		for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var away: float = (room.size * 0.5).dot(side.abs()) - (spot - c).dot(side)
			if away < best:
				best = away
				into = spot - side * 5.0
		if best - maxf(size.x, size.y) * 0.5 < 1.4:
			return into
	return door(p) if eye.door > -0.1 or others.is_empty() else c


## Where the way in ends, inside: before the middle, so there is room for something to walk up to.
func inner(p: Dictionary) -> Vector2:
	var c := area(p).get_center()
	var way := door(p) - c
	if p.has("aisle"):
		return door(p) - way.normalized() * p.aisle
	return door(p) - way.normalized() * minf(way.length() - 1.5, 2.0)


## The way in stays open: from in front of the door to well inside. A bit wider here, a bit narrower there.
func _aisle(p: Dictionary) -> Rect2:
	return Rect2(door(p) + (door(p) - area(p).get_center()).normalized() * 0.6, Vector2.ZERO).expand(inner(p)).grow(lerpf(0.88, 1.15, _own(p, "aisle")))


func _drop(p: Dictionary) -> void:
	parts.erase(p)
	if p.has("aisle"):
		_world.ground.remove(_aisle(p))


## What there is to say about a spot, 0 to 1 each.
func facts_of(item: Dictionary, spot: Vector2, p: Dictionary, others: Array) -> Dictionary:
	var room := area(p)
	var middle := room.get_center()
	var half := room.size.x * 0.5
	var near := 0.0
	var line := 0.0
	var mirror := 0.0
	var color := 0.5
	var nearest := 6.0
	var in_front := 0.0
	var tall := height_of(item)
	var to_door := door(p) - spot
	for o: Dictionary in others:
		var at := World.spot_of(o)
		var away := at.distance_to(spot)
		near = maxf(near, closeness(item, o) * clampf(1.4 - away * 0.16, 0.0, 1.0))
		if minf(absf(at.x - spot.x), absf(at.y - spot.y)) < 0.13:
			line = maxf(line, clampf(1.5 - away * 0.13, 0.0, 1.0))
		if Vector2(middle.x * 2.0 - at.x, at.y).distance_to(spot) < 0.4 or Vector2(at.x, middle.y * 2.0 - at.y).distance_to(spot) < 0.4:
			mirror = 1.0
		if away < nearest:
			nearest = away
			color = _alike("color", item, o)
		# Something low behind something tall can't be seen from the door.
		if to_door.normalized().dot((at - spot).normalized()) > 0.85 and away < to_door.length():
			in_front = maxf(in_front, clampf(height_of(o) - tall * 0.8, 0.0, 1.5) / 1.5)
	return {
		"near": near, "line": line, "mirror": mirror, "color": color,
		"middle": clampf(1.0 - spot.distance_to(middle) / half, 0.0, 1.0),
		"edge": clampf(maxf(absf(spot.x - middle.x), absf(spot.y - middle.y)) / half, 0.0, 1.0),
		"room": clampf((nearest - 1.5) / 4.0, 0.0, 1.0),
		"view": 1.0 - in_front,
		"door": clampf(1.0 - to_door.length() / (half * 2.2), 0.0, 1.0),
	}


static func height_of(item: Dictionary) -> float:
	return Stacking.size_of(item).y if item.has("big") else float(item.get("tall", 1.7))


## It noticed that it likes (or doesn't like) how something sits. Its eye learns from that.
func learn(item: Dictionary, delight: float) -> void:
	var p := part(int(item.get("part", -1)))
	if p.is_empty() or p.kind != "things":
		return
	var others := members(p).filter(func(o: Dictionary) -> bool: return not is_same(o, item))
	var facts := facts_of(item, World.spot_of(item), p, others)
	for key: String in facts:
		eye[key] = clampf(eye[key] + (facts[key] - 0.4) * delight * 0.05, -1.0, 1.0)


func _why(item: Dictionary, spot: Vector2, p: Dictionary, others: Array) -> String:
	if others.is_empty():
		return p.why
	var friend: Dictionary = others[0]
	for o: Dictionary in others:
		if closeness(item, o) - World.spot_of(o).distance_to(spot) * 0.05 > closeness(item, friend) - World.spot_of(friend).distance_to(spot) * 0.05:
			friend = o
	var strongest := "subject"
	for key: String in sorting:
		if sorting[key] * _alike(key, item, friend) > sorting[strongest] * _alike(strongest, item, friend):
			strongest = key
	var name := Feelings.the(World.name_of(friend))
	match strongest:
		"subject": return "It belongs with %s." % name if World.name_of(friend) != World.name_of(item) else "There is another one like it here."
		"color": return "The colors go with %s." % name
		"kind": return "I keep the drawings together." if item.type == "drawing" else "It stands with the other things I built."
	return "It feels the same as %s." % name if item.fondness > 0.4 else "This is where I put the ones I'm not sure about."


# --- New parts -----------------------------------------------------------------------------

func _start_part(item: Dictionary, full: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var size: int = [6, 6, 7, 7][rng.randi() % 4]
	var longer: int = [0, 1, 1, 2][rng.randi() % 4] if size < 7 else 0 # hardly any place is quite square
	var wanted := (Vector2(size + longer, size) if rng.randf() < 0.5 else Vector2(size, size + longer)) * Halls.TILE
	var beside := _next_door(full, wanted, rng)
	var spot: Rect2 = beside[0] if not beside.is_empty() else find_plot(wanted, item, full, rng)
	if spot.size.x <= 0.0:
		return {}
	var why := "I'm starting something new here."
	if not full.is_empty():
		why = "There's no room left at %s, so I'm going on here." % full.name
		if not beside.is_empty():
			why = "\"%s\" is full, so it gets another room right beside it." % full.name
	elif spot.get_center().length() < 14.0:
		why = "It's close to the tower. I like to see it from here."
	var p := _add_part(spot, "things", tone_of(item), why, beside[1] if not beside.is_empty() else Vector2.INF)
	if not beside.is_empty():
		var step := _world.halls.plan(int(full.id), int(p.id), self, rng)
		if step.get("open", false):
			_world.halls.add(step) # nothing gets in the way there. The carpet is rolled out later
	rename(p, [item])
	return p


## The next room of a place that is full: right beside it, where the two can open into each other. [area, door], or nothing.
func _next_door(full: Dictionary, size: Vector2, rng: RandomNumberGenerator) -> Array:
	if full.is_empty() or full.kind != "things" or keeper_of(full) != whose:
		return []
	var r := area(full)
	var could := []
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if side == Halls._out_of(full, door(full)):
			continue
		var along := side.orthogonal().abs()
		for off in range(-3, 4):
			var from := r.position + side * (r.size if side.x + side.y > 0.0 else size) + side * Halls.TILE + along * off * Halls.TILE
			var spot := Rect2(from, size)
			var c := spot.get_center()
			for face: Vector2 in [(_door_of(spot) - c).normalized().round(), Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				var at := c + face * (size * 0.5 + Vector2.ONE * 0.5)
				if face != -side and _plot_is_free(spot, at) and _world.halls.could_step(full, spot):
					could.append([spot, at])
					break
	return could[rng.randi() % could.size()] if not could.is_empty() else []


## Open ground for the one who makes gardens.
func start_garden(name: String, tiles: Vector2i, rng: RandomNumberGenerator) -> Dictionary:
	var spot := find_plot(Vector2(tiles) * Halls.TILE, {}, {}, rng, true)
	if spot.size.x <= 0.0:
		return {}
	var p := _add_part(spot, "garden", Color("7fa070"), "Nobody lives here. That's the idea.")
	p.name = Gate.cut(name, 22)
	return p


func start_yard(rng: RandomNumberGenerator) -> Dictionary:
	var spot := find_plot(Vector2.ONE * 5.0 * Halls.TILE, {}, {}, rng)
	if spot.size.x <= 0.0:
		return {}
	var p := _add_part(spot, "yard", Color("c9a24e"), "I need an empty place to knock things over.")
	p.name = "try things"
	_world.ground.add(spot.grow(-0.8), true, 0.3)
	return p


## A place for something it does again and again, called after that.
func start_place(name: String, rng: RandomNumberGenerator) -> Dictionary:
	var spot := find_plot(Vector2.ONE * 6.0 * Halls.TILE, {}, {}, rng)
	if spot.size.x <= 0.0:
		return {}
	var p := _add_part(spot, "pastime", Color.from_ok_hsl(rng.randf(), 0.55, 0.62), "This place is for %s." % name)
	p.name = Gate.cut(name, 22)
	p.pastime = name
	return p


## Somewhere nobody has been, well past everything else. It doesn't lay a way there and tells nobody.
func start_far(rng: RandomNumberGenerator) -> Dictionary:
	var size := Vector2.ONE * rng.randi_range(6, 7) * Halls.TILE
	var best := Rect2()
	var top := 0.0
	for i in 60:
		var c := Vector2.from_angle(rng.randf() * TAU) * (reach() + rng.randf_range(12.0, 24.0))
		var spot := _on_the_lines(c, size)
		if c.length() > FURTHEST or not _plot_is_free(spot):
			continue
		var lonely := INF
		for p in parts:
			lonely = minf(lonely, area(p).get_center().distance_to(c))
		if lonely > maxf(top, 22.0):
			top = lonely
			best = spot
	if best.size.x <= 0.0:
		return {}
	var p := _add_part(best, "things", Color.from_ok_hsl(rng.randf(), 0.45, 0.6), "Nobody has been out here. I can start again.")
	p.name = ["far out", "elsewhere", "the other place", "away from it all"][rng.randi() % 4]
	p.far = true
	p.way = true
	return p


func _add_part(spot: Rect2, kind: String, color: Color, why: String, way_in := Vector2.INF) -> Dictionary:
	var id := 1
	for p in parts:
		id = maxi(id, int(p.id) + 1)
	var c := spot.get_center()
	var at := way_in if way_in.is_finite() else _door_of(spot)
	var p := {"id": id, "name": "", "kind": kind, "area": [spot.position.x, spot.position.y, spot.size.x, spot.size.y], "door": [at.x, at.y],
			"color": color.to_html(false), "why": why, "born": _f().age, "looked": _f().age, "way": false}
	if whose != "cat":
		p.by = whose
	parts.append(p)
	if kind in ["things", "home"]:
		p.aisle = snappedf(at.distance_to(c) - rng_of(p).randf_range(2.6, 3.4), 0.05)
		_world.ground.add(_aisle(p), true, 0.35)
	if reach() > _world.ground.extent - 4.0:
		_world.ground.grow(reach() + 4.0)
	return p


## A room somebody asked for, called after what it is for. The raccoon puts the walls around it.
func start_room(what: String, rng: RandomNumberGenerator, tiles := Vector2i.ZERO) -> Dictionary:
	if tiles == Vector2i.ZERO:
		tiles = Vector2i(rng.randi_range(6, 7), rng.randi_range(6, 7))
	var spot := find_plot(Vector2(tiles) * Halls.TILE, {}, {}, rng)
	if spot.size.x <= 0.0:
		return {}
	var p := _add_part(spot, "things", Color.from_ok_hsl(rng.randf(), 0.5, 0.62), "This room is for %s." % what)
	var bare := what.trim_prefix("a ").trim_prefix("an ").trim_prefix("the ")
	p.name = [Gate.cut(bare, 17) + " room", Gate.cut(bare, 16) + " house", Gate.cut(bare, 17) + " hall", Gate.cut("all the " + Cards.plural(bare), 24)][rng.randi() % 4]
	p.word = what
	p.for = what
	return p


## Where it wants to live. wish: see Architect.home_wish.
func start_home(wish: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var spot := Rect2()
	for less in 3:
		spot = find_plot(Vector2(maxi(int(wish.tiles[0]) - less, 5), maxi(int(wish.tiles[1]) - less, 5)) * Halls.TILE, {}, {}, rng)
		if spot.size.x > 0.0:
			break
	if spot.size.x <= 0.0:
		return {}
	var p := _add_part(spot, "home", Color.from_ok_hsl(wish.hue, 0.35, 0.6), "This is where I live. I said how it has to be.")
	p.name = "home"
	p.wants = wish.things.duplicate()
	return p


## What is still missing in its home, as a kind of furniture. Nothing goes in before the walls stand.
func _home_lacks(p: Dictionary) -> String:
	var b := _world.buildings.of_part(int(p.id))
	if not p.get("wants") is Array or b.is_empty() or b.phase != "done":
		return ""
	for need: Variant in p.wants:
		if need is String and Furniture.PARTS.has(need) and furnishings(p, need).is_empty():
			return need
	return ""


static func rng_of(p: Dictionary) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %s" % [p.id, p.born])
	return r


## Places lie along the lines of the floor, so a carpet fits between them.
static func _on_the_lines(c: Vector2, size: Vector2) -> Rect2:
	return Rect2(Halls.corner_of(Vector2i(((c - size * 0.5) / Halls.TILE + Halls.SHIFT).round())), size)


## Where you said: next to the library, behind it, over here. The nearest that's free, and not at the other end of the world.
func _plot_near(size: Vector2, rng: RandomNumberGenerator) -> Rect2:
	var at := Vector2(wanted[0], wanted[1])
	var way := Vector2(wanted[3], wanted[4])
	var close := float(wanted[2]) + maxf(size.x, size.y) * 0.5
	var best := Rect2()
	var top := INF
	for i in 400:
		var angle := way.angle() + rng.randfn(0.0, 0.5) if way != Vector2.ZERO and i < 250 else rng.randf() * TAU
		var spot := _on_the_lines(at + Vector2.from_angle(angle) * (close + rng.randf() * (4.0 + i * 0.05)), size)
		var c := spot.get_center()
		var score := c.distance_to(at) + (0.0 if way == Vector2.ZERO else 9.0 * (1.0 - way.dot((c - at).normalized())))
		if score < top and _plot_is_free(spot):
			top = score
			best = spot
	return best


## A loose plot: as near to the computer as there is room, but with a mind of its own about it.
func find_plot(size: Vector2, item: Dictionary, beside: Dictionary, rng: RandomNumberGenerator, green := false) -> Rect2:
	var reach := 25.0
	for p in parts:
		reach = maxf(reach, area(p).get_center().length() + 4.0)
	if not wanted.is_empty():
		var there := _plot_near(size, rng)
		if there.size.x > 0.0:
			return there
	for attempt in 14:
		var best := Rect2()
		var top := -INF
		for i in 70:
			var c := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(Town.LOBBY.size.x * 0.5, reach)
			if i % 2 == 1: # where a city would go on
				var idea := Town.idea(_world, parts, size, rng)
				c = idea if idea.is_finite() else c
			var spot := _on_the_lines(c, size)
			c = spot.get_center()
			if not _plot_is_free(spot):
				continue
			var score := -c.length() * 0.16 + rng.randf() * 0.5 + Town.fits(_world, parts, spot, _door_of(spot), green)
			if not item.is_empty():
				# On the side of the computer whose color it matches, and close to its relatives.
				var side := posmod(roundi(atan2(c.x, c.y) / (PI * 0.5)), 4)
				score += 0.9 * sorting.color * (1.0 - absf(angle_difference(Computer.SIDES[side].h * TAU, tone_of(item).h * TAU)) / PI)
				for p in parts:
					var away := area(p).get_center().distance_to(c)
					if away > 18.0:
						continue
					if keeper_of(p) != whose: # neighbors, but not too close
						score -= 0.7 * (1.0 - away / 18.0)
					elif p.kind == "things":
						score += 0.8 * belongs(item, p) * (1.0 - away / 18.0)
			if not beside.is_empty():
				score -= area(beside).get_center().distance_to(c) * 0.09
			if score > top:
				top = score
				best = spot
		if top > -INF:
			return best
		reach += 5.0 # everything near is taken, so it goes a little further
	return Rect2()


## The door is on the side of the nearest way out from the computer, or on the street.
func _door_of(spot: Rect2) -> Vector2:
	if Town.layout_of(_world) != "":
		return Town.door_of(_world, spot)
	var c := spot.get_center()
	var at := Vector2(spot.position.x if c.x > 0.0 else spot.end.x, c.y) if absf(c.x) < absf(c.y) else Vector2(c.x, spot.position.y if c.y > 0.0 else spot.end.y)
	return at + (at - c).normalized() * 0.5


## What has to stay open before a door.
static func _front(spot: Rect2, at: Vector2) -> Rect2:
	var side := (at - spot.get_center()).normalized().round()
	return Rect2(spot.position + side * (spot.size if side.x + side.y > 0.0 else Vector2.ONE * FRONT * Halls.TILE), spot.size * side.orthogonal().abs() + side.abs() * FRONT * Halls.TILE).grow(-0.05)


func _plot_is_free(spot: Rect2, way_in := Vector2.INF) -> bool:
	var lane := Halls.LANE.grow(-0.05)
	if Rect2(lane.position.x, -1e4, lane.size.x, 2e4).intersects(spot) or Rect2(-1e4, lane.position.y, 2e4, lane.size.y).intersects(spot):
		return false
	if Town.LOBBY.intersects(spot):
		return false
	var before := _front(spot, way_in if way_in.is_finite() else _door_of(spot))
	for p in parts:
		if area(p).grow(MARGIN).intersects(spot) or area(p).intersects(before) or _front(area(p), door(p)).intersects(spot):
			return false
	for h in _world.halls.list:
		if Halls._rects(h).any(func(r: Rect2) -> bool: return r.grow(-0.05).intersects(spot)):
			return false
	if Streets.is_on(_world, spot.grow(0.7)):
		return false
	# Old things may stand here from before there was any order, but not many, and no walls.
	var taken := 0.0
	for plot in _world.ground.plots_near(spot):
		if not plot[1]:
			taken += plot[0].get_area()
	return taken < 2.5


## A part is called after what its things have in common. Returns true if the name changed.
func rename(p: Dictionary, things: Array = []) -> bool:
	if p.kind != "things" or p.has("word"): # it's called after a word of yours, whatever is in it
		return false
	if things.is_empty():
		things = members(p)
	if things.is_empty():
		return false
	var before: String = p.name
	var n := float(things.size())
	var tags := {}
	var drawings := 0.0
	var fond := 0.0
	var sum := Color(0, 0, 0)
	for item: Dictionary in things:
		for tag: String in Cards.tags_of(World.name_of(item)):
			tags[tag] = tags.get(tag, 0) + 1
		drawings += 1.0 if item.type == "drawing" else 0.0
		fond += item.fondness / n
		sum += tone_of(item) / n
	var best := ""
	for tag: String in tags:
		if best == "" or tags[tag] > tags[best]:
			best = tag
	var theme := best if best != "" else "odd"
	if drawings / n > 0.75 and n >= 3.0:
		theme = "drawings"
	elif best != "" and tags[best] / n > 0.6:
		pass
	elif fond < 0.3 and n >= 3.0:
		theme = "unsure"
	elif sum.s > 0.22 and sorting.color > 0.35:
		theme = color_word(sum)
	p.color = sum.to_html(false)
	if p.get("theme") == theme:
		return false
	p.theme = theme
	var names: Array = StarterDesigns.PLACES.get(theme, ["the %s room" % theme, "the second %s room" % theme, "the third %s room" % theme, "the fourth %s room" % theme, "the big %s room" % theme])
	var same := {} # four owls: that's the owl room
	for item: Dictionary in things:
		same[World.name_of(item)] = same.get(World.name_of(item), 0) + 1
	for of_it: String in same:
		if same[of_it] >= 3 and same[of_it] / n > 0.5 and of_it.length() < 18 and of_it == of_it.to_lower():
			names = ["the %s room" % of_it] + names
	p.name = names[-1]
	for name: String in names: # no two alike
		if not parts.any(func(o: Dictionary) -> bool: return not is_same(o, p) and o.name == name):
			p.name = name
			break
	return before != p.name


static func color_word(c: Color) -> String:
	var h := c.h * 360.0
	for row: Array in [[18, "red"], [45, "orange"], [68, "yellow"], [165, "green"], [200, "sea green"], [255, "blue"], [295, "purple"], [340, "pink"], [361, "red"]]:
		if h < row[0]:
			return row[1]
	return "gray"


# --- What needs doing ----------------------------------------------------------------------

## What a part still lacks, as a kind of furniture, or "".
func lacks(p: Dictionary, rng: RandomNumberGenerator) -> String:
	if p.kind == "garden": # everything in there is his
		return ""
	if p.kind == "home" and p.has("wants") and _home_lacks(p) != "":
		return _home_lacks(p)
	var n := members(p).size()
	var builder := _has_a_builder()
	if furnishings(p, "sign").is_empty() and (n >= 2 or p.kind != "things"):
		return "sign"
	if p.kind == "home":
		return ""
	if p.get("far", false) and n >= 1: # it stays the night out there
		for need: String in ["bed", "lamp"]:
			if furnishings(p, need).is_empty():
				return need
	# Something in the middle wants company: somewhere to sit, a light on it. In turn with the walls.
	var around := _around(p).size()
	if n >= 2 and around < mini(n - 1, _seats(p)) and (builder or not is_room(p) or furnishings(p, "wall").size() + furnishings(p, "window").size() > around * 2) and not p.get("sat", false) and not centerpiece(p).is_empty():
		return AROUND[(around + int(_own(p, "first") * 4.0)) % AROUND.size()]
	if builder: # walls, doors and pillars are the raccoon's business
		pass
	elif is_room(p):
		var walls := furnishings(p, "wall").size() + furnishings(p, "window").size()
		if wants_walls(p):
			return "window" if (walls + int(p.id)) % 2 == 1 else "wall"
		if n >= 4 and furnishings(p, "pillar").size() < 2:
			return "pillar"
	elif n >= 3 or p.kind == "yard":
		if furnishings(p, fence).size() < (6 if fence == "posts" or fence == "stones" else 4):
			return fence
		if n >= 5 and furnishings(p, "lights").size() < 2:
			return "lights"
	if n >= 3 and furnishings(p, "lamp").is_empty():
		return "lamp"
	if n >= 4 and furnishings(p, "bench").is_empty():
		return "bench"
	return ["stool", "blocks", "shelf", "rug", "bed"][rng.randi() % 5] if n >= 5 and furnishings(p).size() < 9 else ""


## Some places want walls around them, others want to stay open. That depends on who made them, and a little on the place.
func is_room(p: Dictionary) -> bool:
	if not _world.buildings.of_part(int(p.id)).is_empty():
		return true
	return p.kind == "things" and 0.45 * eye.edge - 0.35 * eye.room - 0.25 * eye.view + 0.27 + (hash("%s %s" % [p.id, whose]) % 100 - 50) * 0.016 > 0.0


func _has_a_builder() -> bool:
	return _world.friend != null


## A place that is meant to be a room, has things in it, and still lets everything in.
func wants_walls(p: Dictionary) -> bool:
	if _has_a_builder():
		return false
	var n := members(p).size()
	return is_room(p) and n >= 3 and not p.get("walled", false) and furnishings(p, "wall").size() + furnishings(p, "window").size() < mini(2 + n, int(wall_spots(p).size() * 0.85))


## What has come to the piece in the middle.
func _around(p: Dictionary) -> Array:
	var c := area(p).get_center()
	return furnishings(p).filter(func(i: Dictionary) -> bool: return i.kind in AROUND and World.spot_of(i).distance_to(c) < 4.4)


static func _seats(p: Dictionary) -> int:
	return 2 + int(_own(p, "seats") * 2.6)


## Where a wall could stand, as [spot, side]: one next to the other along the edges, but not at the door. Every place leaves
## out a few of its own, so you can look in, or slip through.
func wall_spots(p: Dictionary) -> Array:
	var room := area(p)
	var c := room.get_center()
	var out := (door(p) - c).normalized().round()
	var r := rng_of(p)
	var open_side := r.randi() % 8 # one place in two has one side that stays open for the most part
	var rows := []
	for i in 4:
		var side := Vector2.from_angle(i * PI * 0.5).round()
		var along := side.orthogonal()
		var half := (room.size * 0.5).dot(side.abs())
		var long := room.size.dot(along.abs())
		var n := int(long / WALL)
		var shift := (long - n * WALL) * r.randf_range(-0.4, 0.4)
		for k in n:
			var at := (k - (n - 1) * 0.5) * WALL + shift
			var skip := r.randf() < (0.7 if i == open_side and side != out else 0.1)
			if side == out and absf(at) < WALL * 0.5 + 1.0: # the door: its two neighbors come close to it, but no closer
				continue
			if not skip:
				rows.append([c + side * (half - 0.2) + along * at, side])
	return rows


## Walls may touch each other, nothing else may.
func _wall_is_free(spot: Rect2, p: Dictionary) -> bool:
	var walls: Array = (furnishings(p, "wall") + furnishings(p, "window")).map(func(i: Dictionary) -> Rect2: return World.area_of(i))
	for plot in _world.ground.plots_near(spot.grow(Ground.GAP)):
		var room: float = -0.12 if walls.any(func(w: Rect2) -> bool: return w.is_equal_approx(plot[0])) else maxf(plot[2] - 0.75, 0.0)
		if plot[0].grow(room).intersects(spot):
			return false
	return true


## Where a furnishing goes: signs by the door, fences along the edge, the rest inside.
func furnish_spot(item: Dictionary, p: Dictionary, avoid: Array, rng: RandomNumberGenerator) -> Dictionary:
	var room := area(p)
	var c := room.get_center()
	var out := (door(p) - c).normalized().snappedf(1.0)
	if absf(out.x) > 0.5 and absf(out.y) > 0.5:
		out.y = 0.0
	var along := Vector2(-out.y, out.x)
	var rows := [] # [spot, look at]
	if item.kind == "sign":
		for d: float in [1.3, -1.3, 1.8, -1.8, 2.4, -2.4, 3.2, -3.2]:
			for back: float in [0.1, 0.6, -0.4]:
				rows.append([door(p) + along * d - out * back, door(p) + along * d + out * 9.0])
	elif item.kind == "pillar":
		for d: float in [1.9, -1.9, 2.2, -2.2, 2.6, -2.6]:
			for back: float in [0.6, 0.9, 0.3]:
				rows.append([door(p) + along * d - out * back, door(p) + along * d + out * 9.0])
	elif item.kind in ["wall", "window"]:
		var slots := wall_spots(p)
		slots.shuffle() # which of them comes first says nothing about how it looks in the end
		for slot: Array in slots:
			rows.append([slot[0], slot[0] + slot[1] * 9.0])
	elif item.kind in AROUND and not centerpiece(p).is_empty() and _around(p).size() < _seats(p):
		var middle := centerpiece(p)
		var at := World.spot_of(middle)
		var far := maxf(World.size_of(middle).x, World.size_of(middle).y) * 0.5 + 1.15 + Furniture.box_of(item.kind).size.z * 0.5
		var turned := rng.randf() * TAU if _own(p, "round") < 0.4 else rng.randi() % 4 * PI * 0.5
		for i in 16:
			var d := Vector2.from_angle(turned + i * PI * 0.5 + (i / 4) * PI * 0.25 * 0.7)
			if d.dot(out) < 0.8: # not where one comes in
				rows.append([at + d * (far + rng.randf() * 0.35), at])
	elif item.kind == fence or item.kind in EDGES:
		var half := room.size * 0.5
		for i in 40:
			var side := Vector2.from_angle((rng.randi() % 4) * PI * 0.5).snappedf(1.0)
			if side == out and rng.randf() < 0.6:
				continue
			var edge: Vector2 = c + side * (half - Vector2.ONE * 0.2) + Vector2(-side.y, side.x) * half * ([-0.8, -0.35, 0.0, 0.35, 0.8][rng.randi() % 5] if item.kind == fence else [-0.66, -0.62, 0.0, 0.62, 0.66][rng.randi() % 5])
			if edge.distance_to(door(p)) > 2.4:
				rows.append([edge, edge + side * 9.0])
	else:
		var spot := best_spot(item, p, avoid, rng)
		return spot
	for row: Array in rows:
		var trial := item.duplicate()
		var at: Vector2 = row[0].snappedf(0.05)
		trial.at = [at.x, at.y]
		trial.turn = World.turn_toward(at, row[1])
		var spot := World.area_of(trial)
		var crowded := false
		for a: Vector2 in avoid:
			crowded = crowded or spot.grow(0.8).has_point(a)
		var is_wall: bool = item.kind in ["wall", "window"]
		if not crowded and (_wall_is_free(spot, p) if is_wall else _world.ground.is_free(spot, 0.75)) and _world.ground.keeps_ways_open(spot, 44 if is_wall else 12):
			return {"part": int(p.id), "at": at, "turn": trial.turn, "why": "", "score": 0.0, "new": false}
	if item.kind in ["wall", "window"]:
		p.walled = true # as closed as it will ever be
	elif item.kind in AROUND:
		p.sat = true
	return {}


## What it can picture that would belong in a place like this, but isn't there. Needs a start: at
## least half of it. Returns ["-"] for a place that isn't about any one thing.
func missing(p: Dictionary) -> Array:
	var here := {}
	for item in members(p):
		here[World.name_of(item)] = true
	var tag: String = p.get("theme", "")
	var all := _f().subjects.keys().filter(func(name: String) -> bool: return Cards.tags_of(name).has(tag))
	var out := all.filter(func(name: String) -> bool: return not here.has(name))
	return out if not all.is_empty() and out.size() * 2 <= all.size() else ["-"]


## How many things its places are still missing to look like places.
func bare() -> int:
	var count := 0
	for p in my_parts():
		if p.kind == "garden":
			continue
		count += (3 if p.kind == "home" and _home_lacks(p) != "" else 0) + int(furnishings(p, "sign").is_empty()) + int(p.kind != "home" and members(p).size() >= 3 and not _has_a_builder() and (furnishings(p, "wall").size() + furnishings(p, "window").size() if is_room(p) else furnishings(p, fence).size()) < 3)
	return count


## How much there is to put in order, 0 to 1.
func untidy() -> float:
	if not needs_way().is_empty():
		return 1.0
	if _world.strain.is_full:
		return 0.8
	if not stray().is_empty():
		return 0.7
	return mess * 0.8 + (0.25 if my_parts().size() > 2 else 0.0)


## Its world seen from above, as something it can draw.
func map_recipe() -> Dictionary:
	var zoom := 11.0 / reach()
	var made: Array = []
	var colors: Array[String] = []
	var y := func(z: float) -> int: return clampi(roundi(11.0 - z * zoom), 0, 22)
	for a: Array in [[[0, 0, 0], [0, 22, 0]], [[-11, 11, 0], [11, 11, 0]]]:
		made.append({"shape": "line", "from": a[0], "to": a[1], "thick": 1, "color": 4})
	for i in parts.size():
		var spot := area(parts[i])
		var size := (spot.size * zoom).round().max(Vector2.ONE * 2.0)
		var x := clampi(-roundi(spot.get_center().x * zoom), -11 + int(size.x) / 2, 11 - int(size.x) / 2)
		if colors.size() < 4:
			colors.append(parts[i].color)
		# Mirrored, because a drawing is looked at from its front.
		made.append({"shape": "box", "at": [x, clampi(y.call(spot.end.y), 0, 22 - int(size.y)), 0], "size": [int(size.x), int(size.y), 1], "color": i % 4})
	while colors.size() < 4:
		colors.append("8f8fb0")
	made.append({"shape": "box", "at": [0, 10, 0], "size": [3, 3, 1], "color": 5})
	return {"name": "whole place", "flat": true, "colors": colors + ["9aa0b8", "f4f0ff"], "parts": made}


## A part that isn't connected to the computer yet.
func needs_way() -> Dictionary:
	for p in my_parts():
		if not p.way and (p.kind != "things" or members(p).size() >= 2):
			return p
	return {}


## The part it hasn't looked over for longest.
func to_look_over() -> Dictionary:
	var best := {}
	for p in my_parts():
		if p.kind == "things" and members(p).size() >= 3 and (best.is_empty() or p.looked < best.looked):
			best = p
	return best


## Something that has no place in all this yet.
func stray() -> Dictionary:
	for item in _world.made_by(whose):
		if item.type != "furniture" and item.get("let_be", 0.0) < Pastime.now() and part(int(item.get("part", -1))).is_empty() and not _world.halls.has_its_place(item):
			return item
	return {}


## Could it stand somewhere better? Returns the better place and how much better, or nothing.
func improve(item: Dictionary, avoid: Array, rng: RandomNumberGenerator) -> Dictionary:
	if _world.halls.has_its_place(item):
		return {}
	var p := part(int(item.get("part", -1)))
	var here := World.area_of(item)
	if not _world.ground.remove(here):
		return {}
	var now := -0.9
	if not p.is_empty():
		var others := members(p).filter(func(o: Dictionary) -> bool: return not is_same(o, item))
		now = belongs(item, p) * 1.5 + judge_spot(item, World.spot_of(item), p, others) if not others.is_empty() else 0.3
	var better := place(item, avoid, rng, p.is_empty())
	_world.ground.add(here)
	if better.is_empty():
		return {}
	better.gain = better.belongs * 1.5 + better.score - now
	return better


## Forgets parts that have been empty for a while. Returns their furnishings.
func clear_empty() -> Array[Dictionary]:
	var left: Array[Dictionary] = []
	for p: Dictionary in my_parts():
		if p.kind == "things" and members(p).is_empty() and _f().age - p.born > 1500.0:
			left.append_array(furnishings(p))
			if (p.has("for") or p.has("canvas")) and _f().age - p.born < 9000.0: # somebody asked for that
				continue
			left.append_array(_world.halls.forget_place(int(p.id)))
			_world.buildings.forget_place(int(p.id))
			_drop(p)
	return left


# --- Saving --------------------------------------------------------------------------------

func to_data() -> Dictionary:
	var d := {"sorting": sorting, "eye": eye, "fence": fence, "mess": mess}
	if whose == "cat": # with the places of both
		d.parts = parts
	return d


## Anything missing or broken keeps the value it was born with.
func from_data(data: Variant) -> void:
	if not data is Dictionary:
		return
	for pair: Array in [["sorting", sorting], ["eye", eye]]:
		var saved: Variant = data.get(pair[0])
		if saved is Dictionary:
			for key: String in pair[1]:
				if saved.get(key) is float and is_finite(saved[key]):
					pair[1][key] = clampf(saved[key], -1.0, 1.3)
	if ["low wall", "hedge", "posts", "stones"].has(data.get("fence")):
		fence = data.fence
	if data.get("mess") is float:
		mess = data.mess
	if whose == "cat" and data.get("parts") is Array:
		for p: Variant in data.parts:
			if p is Dictionary and p.get("area") is Array and p.area.size() == 4 and p.get("door") is Array and p.has_all(["id", "name", "kind", "color", "why", "born", "looked", "way"]) and part(int(p.id)).is_empty():
				parts.append(p)
			elif p is Dictionary and int(p.get("id", -1)) == HOME and not parts.is_empty():
				parts[0].way = p.get("way", false) == true
				if p.has("floor"):
					parts[0].floor = p.floor
				if p.has("paints"):
					parts[0].paints = p.paints
	for p in parts:
		if p.kind == "yard":
			_world.ground.add(area(p).grow(-0.8), true, 0.3)
		if p.has("aisle"):
			if p.aisle is float and p.aisle > 0.2 and p.aisle < 9.0:
				_world.ground.add(_aisle(p), true, 0.35)
			else:
				p.erase("aisle")
		if p.has("canvas") and not (World.is_sound(p.canvas) and p.canvas.get("type") == "drawing" and p.canvas.has("paper") and p.get("since") is float):
			p.erase("canvas")
		if p.has("paints") and not Cards.paints_are_sound(p.paints):
			p.erase("paints")
		if p.has("floor") and not Flooring.is_sound(p.floor):
			p.erase("floor")
		elif p.has("floor"):
			_world.floors.lay_all(p.floor, door(p))
