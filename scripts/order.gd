class_name Order
extends RefCounted
## How the cat keeps its world in order: what belongs together, which parts the world has, what
## goes where in them, and how well it all sits. Every cat weighs these things differently, and what
## it turns out to enjoy slowly shifts the weights. A few dozen numbers, saved with the world.
##
## The parts are loose plots around the computer. The cat fills the near ones first.

const MARGIN := 1.6           # between two parts
const JOIN := 0.46            # how alike things must be to share a part
const LANE_ROOM := 1.7        # from the middle of the ways out from the computer
const HOME := 0               # the part that was here from the start
const TRIES := 34
const EDGES := ["wall", "window", "lights"]
const FURTHEST := 100.0       # metres from the computer

## What makes things belong together, to this cat.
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
	o.parts.append({"id": HOME, "name": "home", "kind": "home", "area": [-13.9, -13.1, 9.4, 10.6], "door": [-4.3, -4.4], "color": "8a7c92",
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
	for p in own:
		if p.kind == "things":
			var fits := belongs(item, p)
			if p.get("far", false) and _f().age - p.born < 7000.0 and rng.randf() < 0.65: # that's where it lives now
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
		parts.erase(fresh)
		return {}
	spot.belongs = 0.5
	spot.new = true
	return spot


## The spot in a part that feels most right to this cat, out of a handful it can picture.
func best_spot(item: Dictionary, p: Dictionary, avoid: Array, rng: RandomNumberGenerator) -> Dictionary:
	var room := area(p).grow(-0.5)
	var size := World.size_of(item)
	size = Vector2.ONE * maxf(size.x, size.y)
	var others := members(p).filter(func(o: Dictionary) -> bool: return not is_same(o, item))
	var middle := room.get_center()
	var spots: Array[Vector2] = [middle]
	for i in TRIES:
		spots.append(room.position + Vector2(rng.randf(), rng.randf()) * room.size)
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
			var look_at := door(p) if eye.door > -0.1 or others.is_empty() else middle
			return {"part": int(p.id), "at": row[1], "turn": World.turn_toward(row[1], look_at + Vector2(0.05, 0.0)), "score": row[0], "why": _why(item, row[1], p, others), "new": false}
	return {}


## [score, spot] for each spot with enough room, best first.
func _good_spots(item: Dictionary, p: Dictionary, others: Array, spots: Array[Vector2], size: Vector2, avoid: Array, rng: RandomNumberGenerator) -> Array:
	var room := area(p).grow(-0.5)
	var good := []
	for spot in spots:
		spot = spot.snappedf(0.25)
		var here := Rect2(spot - size * 0.5, size)
		if not room.encloses(here) or not _world.ground.is_free(here):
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
	return sum / total * 1.4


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
	return float(item.get("tall", 1.7))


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
	var size := snappedf(rng.randf_range(9.5, 12.5), 0.5)
	var spot := find_plot(Vector2(size, size), item, full, rng)
	if spot.size.x <= 0.0:
		return {}
	var why := "I'm starting something new here."
	if not full.is_empty():
		why = "There's no room left at %s, so I'm going on here." % full.name
	elif spot.get_center().length() < 14.0:
		why = "It's close to the tower. I like to see it from here."
	var p := _add_part(spot, "things", tone_of(item), why)
	rename(p, [item])
	return p


func start_yard(rng: RandomNumberGenerator) -> Dictionary:
	var spot := find_plot(Vector2(9.0, 9.0), {}, {}, rng)
	if spot.size.x <= 0.0:
		return {}
	var p := _add_part(spot, "yard", Color("c9a24e"), "I need an empty place to knock things over.")
	p.name = "try things"
	_world.ground.add(spot.grow(-0.8), true, 0.3)
	return p


## A place for something it does again and again, called after that.
func start_place(name: String, rng: RandomNumberGenerator) -> Dictionary:
	var size := snappedf(rng.randf_range(9.0, 11.0), 0.5)
	var spot := find_plot(Vector2(size, size), {}, {}, rng)
	if spot.size.x <= 0.0:
		return {}
	var p := _add_part(spot, "pastime", Color.from_ok_hsl(rng.randf(), 0.55, 0.62), "This place is for %s." % name)
	p.name = Gate.cut(name, 22)
	p.pastime = name
	return p


## Somewhere nobody has been, well past everything else. It doesn't lay a way there and tells nobody.
func start_far(rng: RandomNumberGenerator) -> Dictionary:
	var size := Vector2.ONE * snappedf(rng.randf_range(10.0, 12.5), 0.5)
	var best := Rect2()
	var top := 0.0
	for i in 60:
		var c := (Vector2.from_angle(rng.randf() * TAU) * (reach() + rng.randf_range(12.0, 24.0))).snappedf(0.5)
		var spot := Rect2(c - size * 0.5, size)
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


func _add_part(spot: Rect2, kind: String, color: Color, why: String) -> Dictionary:
	var id := 1
	for p in parts:
		id = maxi(id, int(p.id) + 1)
	# The door is on the side of the nearest way out from the computer.
	var c := spot.get_center()
	var at := Vector2(spot.position.x if c.x > 0.0 else spot.end.x, c.y) if absf(c.x) < absf(c.y) else Vector2(c.x, spot.position.y if c.y > 0.0 else spot.end.y)
	at += (at - c).normalized() * 0.5
	var p := {"id": id, "name": "", "kind": kind, "area": [spot.position.x, spot.position.y, spot.size.x, spot.size.y], "door": [at.x, at.y],
			"color": color.to_html(false), "why": why, "born": _f().age, "looked": _f().age, "way": false}
	if whose != "cat":
		p.by = whose
	parts.append(p)
	while reach() > _world.ground.extent - 4.0:
		_world.ground.grow()
	return p


## A loose plot: as near to the computer as there is room, but with a mind of its own about it.
func find_plot(size: Vector2, item: Dictionary, beside: Dictionary, rng: RandomNumberGenerator) -> Rect2:
	var reach := 15.0
	for p in parts:
		reach = maxf(reach, area(p).get_center().length() + 4.0)
	for attempt in 14:
		var best := Rect2()
		var top := -INF
		for i in 70:
			var c := (Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8.0, reach)).snappedf(0.5)
			var spot := Rect2(c - size * 0.5, size)
			if not _plot_is_free(spot):
				continue
			var score := -c.length() * 0.16 + rng.randf() * 0.5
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


func _plot_is_free(spot: Rect2) -> bool:
	if Rect2(-LANE_ROOM, -1e4, LANE_ROOM * 2.0, 2e4).intersects(spot) or Rect2(-1e4, -LANE_ROOM, 2e4, LANE_ROOM * 2.0).intersects(spot):
		return false
	for p in parts:
		if area(p).grow(MARGIN).intersects(spot):
			return false
	# Old things may stand here from before there was any order, but not many, and no walls.
	var taken := 0.0
	for plot in _world.ground.plots_near(spot):
		if not plot[1]:
			taken += plot[0].get_area()
	return taken < 2.5


## A part is called after what its things have in common. Returns true if the name changed.
func rename(p: Dictionary, things: Array = []) -> bool:
	if p.kind != "things":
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
	var names: Array = StarterDesigns.PLACES.get(theme, [theme, theme + " things", "mostly " + theme, "all " + theme, "so " + theme])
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
	var n := members(p).size()
	if furnishings(p, "sign").is_empty() and (n >= 2 or p.kind != "things"):
		return "sign"
	if p.kind == "home":
		return ""
	if p.get("far", false) and n >= 1: # it stays the night out there
		for need: String in ["bed", "lamp"]:
			if furnishings(p, need).is_empty():
				return need
	if is_room(p):
		var walls := furnishings(p, "wall").size() + furnishings(p, "window").size()
		if n >= 3 and walls < 5:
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
	return p.kind == "things" and 0.45 * eye.edge - 0.35 * eye.room - 0.25 * eye.view + 0.27 + (hash("%s %s" % [p.id, whose]) % 100 - 50) * 0.016 > 0.0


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
		if not crowded and _world.ground.is_free(spot, 0.75) and _world.ground.keeps_ways_open(spot):
			return {"part": int(p.id), "at": at, "turn": trial.turn, "why": "", "score": 0.0, "new": false}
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
		count += int(furnishings(p, "sign").is_empty()) + int(p.kind != "home" and members(p).size() >= 3 and (furnishings(p, "wall").size() + furnishings(p, "window").size() if is_room(p) else furnishings(p, fence).size()) < 3)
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
		if item.type != "furniture" and part(int(item.get("part", -1))).is_empty():
			return item
	return {}


## Could it stand somewhere better? Returns the better place and how much better, or nothing.
func improve(item: Dictionary, avoid: Array, rng: RandomNumberGenerator) -> Dictionary:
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
			parts.erase(p)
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
			elif p is Dictionary and int(p.get("id", -1)) == HOME:
				parts[0].way = p.get("way", false) == true
				if p.has("floor"):
					parts[0].floor = p.floor
				if p.has("paints"):
					parts[0].paints = p.paints
	for p in parts:
		if p.kind == "yard":
			_world.ground.add(area(p).grow(-0.8), true, 0.3)
		if p.has("paints") and not Cards.paints_are_sound(p.paints):
			p.erase("paints")
		if p.has("floor") and not Flooring.is_sound(p.floor):
			p.erase("floor")
		elif p.has("floor"):
			_world.floors.lay_all(p.floor, door(p))
