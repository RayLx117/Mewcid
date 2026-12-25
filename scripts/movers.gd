class_name Movers
extends RefCounted
## Floors that move. Whoever stands on one is carried along, whoever walks its way is as fast as both together, and whoever walks
## against it gets nowhere. They lie in the long streets and on the ways up his very big ones. What moves asks nobody who it is:
## you, the animals and loose things all go the same way.
##
## How he thinks about them, so that they are of use and not only fun:
##   keep right      one goes out and one comes back, each on the right-hand side of where it goes
##   slow, fast, slow  nobody is torn off their feet: they begin slowly, get fast, and slow down before the end
##   still where people cross  no belt in front of a door, where another street comes in, or where the road comes past a floor
##   where it's worth it  long ways that somebody really walks. He counts
##
## The animals know what these are for (see Riding), and when they have somewhere to go they work out which is quicker: on their own
## feet, or over to the belt, along with it, and back (see quicker).
##
## In a street plan: "belts": [[x from, y from, x to, y to, wide], ...], "drives": [[x, y, which way it faces], ...], where the machine
## stands that pulls it. In the plan of a very big one: "moving": true.

const SLOW := 0.8              # metres a second, at both ends
const FAST := 2.6
const EASY := 3.2              # metres from slow to fast
const UP := 1.9                # on the ways up it's always the same
const EDGE := 1.7              # metres at both ends of a street where nothing moves
const SHORT := 5.5             # not worth getting on
const WORTH := 90.0            # metres somebody has to have walked there
const ALONG := 3.0             # as cover: a floor that moves, see building.gdshader
const WHEEL := 4.0             # as cover: something that turns
const ORDERS := "moving (?:side ?)?(?:walks?|walkways?|floors?|paths?|pavements?|ways?|streets?|roads?|ramps?|belts?)|(?:auto|slide|speed) ?walks?|travel+ators?|people ?movers?|conveyor(?: ?belts?)?|escalators?|(?:side)?walks? that moves?|(?:floors?|walkways?|paths?|streets?) that moves?"

var belts: Array[Dictionary] = []  # {"of": id, "a", "b": Vector2, "dir", "long", "wide", "line"}
var lines: Array[Dictionary] = []  # belts one after the other, the same way: {"of", "a", "b", "dir", "wide", "belts": [...], "long", "name"}
var walked := {}                   # key of a street -> metres somebody walked along it
var rode := {}                     # who -> metres they were carried
var changes := 0

var _world: World
var _bodies: Node3D
var _known: Array[Rect2] = []      # what the ground knows about
var _next := 0.0
var _was := {}


func setup(world: World) -> void:
	_world = world


static func is_order(building: String) -> bool:
	return building != "" and Pastime._match("(?i)^(?:" + ORDERS + ")$").search(building) != null


## "Can you make the street move?" "I want one of those moving walkways." Not "how do they move".
static func wished(said: String) -> bool:
	if Pastime._match("(?i)\\b(?:don'?t|do not|never|how do(?:es)?|why|did you|who)\\b").search(said):
		return false
	var makes := "(?:make|build|add|put(?: in| down)?|lay|construct|create|install|want|need|have|get|give (?:me|us)|like|do)"
	if Pastime._match("(?i)\\b" + makes + "\\b[a-z0-9' ,-]{0,40}?\\b(?:" + ORDERS + ")\\b").search(said):
		return not Pastime._match("(?i)^i (?:really |do |also )*(?:like|love|have)\\b").search(said)
	return Pastime._match("(?i)\\b(?:make|let|have|get|turn)\\b (?:me |us )?(?:all |every |each |some )?(?:of )?(?:the |that |this |these |those |our |your |a )?(?:[a-z]+ ){0,2}(?:streets?|roads?|paths?|floors?|walkways?|ramps?|bridges?|lanes?|sidewalks?|spirals?)(?: up there| here| there| (?:on|of|in|to|up) (?:the|that|this|your|my) [a-z]+)?(?: to)? (?:move(?!\\w)|moving|carry|roll|go by (?:it|them)sel|walk|(?:run |go )?(?:faster|quicker)|into (?:an? )?(?:" + ORDERS + "))").search(said) != null


## Whether somebody speaks of one.
static func is_in(words: String) -> bool:
	return Pastime._match("(?i)\\b(?:" + ORDERS + ")\\b").search(words) != null


# --- Which ones there are -----------------------------------------------------------------------

## Something was finished, changed or taken away.
func renew() -> void:
	changes += 1
	belts.clear()
	lines.clear()
	for r in _known:
		_world.ground.moves(r, false)
	_known.clear()
	if _bodies:
		_bodies.queue_free()
		_bodies = null
	for b in _world.buildings.list:
		if b.phase != "done" or b.plan.is_empty() or b.plan.kind != "street" or b.plan.get("belts", []).is_empty():
			continue
		for q: Array in b.plan.belts:
			var one := {"of": int(b.id), "a": Vector2(q[0], q[1]), "b": Vector2(q[2], q[3]), "wide": float(q[4])}
			one.dir = (one.b - one.a).normalized()
			one.long = one.a.distance_to(one.b)
			one.line = -1
			for i in lines.size(): # the one it goes on from
				var l := lines[i]
				if l.of == one.of and l.dir.dot(one.dir) > 0.9 and absf((one.a - l.a).dot(l.dir.orthogonal())) < 0.3:
					one.line = i
			if one.line < 0:
				one.line = lines.size()
				lines.append({"of": one.of, "a": one.a, "b": one.b, "dir": one.dir, "wide": one.wide, "belts": [], "name": b.name})
			lines[one.line].belts.append(one)
			belts.append(one)
			var area := Rect2(one.a, Vector2.ZERO).expand(one.b).grow_individual(absf(one.dir.y) * one.wide * 0.5, absf(one.dir.x) * one.wide * 0.5, absf(one.dir.y) * one.wide * 0.5, absf(one.dir.x) * one.wide * 0.5)
			_known.append(area)
			_world.ground.moves(area, true)
	for l in lines:
		l.belts.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.a.dot(l.dir) < y.a.dot(l.dir))
		l.a = l.belts[0].a
		l.b = l.belts[-1].b
		l.long = l.a.distance_to(l.b)
	if not belts.is_empty():
		_hold_what_is_loose()
	_world.riders.begin.call_deferred()


## A ball rolls along, too.
func _hold_what_is_loose() -> void:
	_bodies = Node3D.new()
	_world.buildings.add_child(_bodies)
	for one in belts:
		var body := StaticBody3D.new()
		body.collision_layer = Play.LAYER
		body.collision_mask = 0
		body.constant_linear_velocity = Vector3(one.dir.x, 0, one.dir.y) * FAST
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(one.long if absf(one.dir.x) > 0.5 else one.wide, 0.3, one.wide if absf(one.dir.x) > 0.5 else one.long)
		body.add_child(shape)
		var mid: Vector2 = (one.a + one.b) * 0.5
		body.position = Vector3(mid.x, -0.13, mid.y)
		_bodies.add_child(body)


func is_empty() -> bool:
	return belts.is_empty() and not _world.buildings.ways.has_moving()


# --- What it does with whoever stands on it ----------------------------------------------------

static func _speed(at: float, long: float) -> float:
	return lerpf(SLOW, FAST, clampf(minf(at, long - at) / minf(EASY, long * 0.4), 0.0, 1.0))


## Where a spot is carried to, in metres a second. Nothing for the plain floor.
func push(p: Vector3) -> Vector3:
	if p.y > 1.0 or belts.is_empty():
		return _world.buildings.ways.push(p)
	var here := Vector2(p.x, p.z)
	for one in belts:
		var off: Vector2 = here - one.a
		var s: float = off.dot(one.dir)
		if s >= 0.0 and s <= one.long and absf(off.dot(one.dir.orthogonal())) <= one.wide * 0.5:
			var d: Vector2 = one.dir * _speed(s, one.long)
			return Vector3(d.x, 0, d.y)
	return _world.buildings.ways.push(p)


func on(p: Vector3) -> bool:
	return push(p) != Vector3.ZERO


## The one somebody stands on: a line, or nothing.
func line_at(p: Vector2, near := 0.0) -> Dictionary:
	for one in belts:
		var off: Vector2 = p - one.a
		if off.dot(one.dir) >= -near and off.dot(one.dir) <= one.long + near and absf(off.dot(one.dir.orthogonal())) <= one.wide * 0.5 + near:
			return lines[one.line]
	return {}


## Seconds from one spot of a line to another one, for somebody who walks along on it.
func seconds(l: Dictionary, from: float, to: float, walk: float) -> float:
	var out := 0.0
	var at := from
	while at < to - 0.01:
		var step := minf(1.0, to - at)
		var mid := at + step * 0.5
		var more := 0.0
		for one: Dictionary in l.belts:
			var s: float = mid - (one.a - l.a).dot(l.dir)
			if s >= 0.0 and s <= one.long:
				more = _speed(s, one.long)
		out += step / (walk + more)
		at += step
	return out


static func _long(way: PackedVector2Array, from: Vector2) -> float:
	var out := 0.0
	var at := from
	for p in way:
		out += at.distance_to(p)
		at = p
	return out


## Seconds on foot. Over a floor that goes the other way it takes longer, and with it, it's quicker.
func on_foot(way: PackedVector2Array, from: Vector2, walk: float) -> float:
	var out := 0.0
	var at := from
	for p in way:
		var far := at.distance_to(p)
		var n := maxi(ceili(far / 0.5), 1)
		var dir := (p - at) / maxf(far, 0.001)
		for i in n:
			var q := at.lerp(p, (i + 0.5) / n)
			var speed := walk
			if _world.ground.is_moving(q):
				var by := push(Vector3(q.x, 0, q.y))
				speed = maxf(walk + Vector2(by.x, by.z).dot(dir), 0.15)
			out += far / n / speed
		at = p
	return out


## Somebody wants to get from here to there and has found a way on foot. This is the quickest one there is: over one belt or over
## five of them, from one to the next, getting off early, or none at all.
## It looks at the stops first (both ends of every belt, and where one could get on or off in between) as if one could fly from one to
## the next, always goes on with what looks quickest, and only then works out how one really walks there. So it hardly has to look for ways.
func quicker(way: PackedVector2Array, from: Vector2, to: Vector2, walk: float) -> PackedVector2Array:
	if lines.is_empty() or way.is_empty():
		return way
	var most := on_foot(way, from, walk) * 0.95 # not for a second or two
	if most < SHORT / walk:
		return way
	var stops: Array = [[from, -1, 0.0], [to, -2, 0.0]] # [where, which line, how far along it]
	for i in lines.size():
		var l := lines[i]
		if (from.distance_to(_nearest(l, from)) + to.distance_to(_nearest(l, to))) / walk > most: # not even close
			continue
		var at: Array[float] = [-0.5, l.long + 0.5]
		for p: Vector2 in [from, to]:
			at.append((p - l.a).dot(l.dir))
		for o in lines:
			if not is_same(o, l) and o.of != l.of:
				for p: Vector2 in [o.a, o.b]:
					if p.distance_to(_nearest(l, p)) < 9.0:
						at.append((p - l.a).dot(l.dir))
		at.sort()
		var last := -9.0
		for s in at:
			if s >= -0.5 and s <= l.long + 0.5 and s - last > 0.8:
				stops.append([l.a + l.dir * s, i, s])
				last = s
	if stops.size() < 4:
		return way
	var open: Array = [[from.distance_to(to) / (walk + FAST), 0.0, 0, {}, PackedVector2Array(), true]] # [at least, so far, stop, where it came from, how, is that sure]
	var done := {}
	var looked := 0
	while not open.is_empty():
		var k := 0
		for i in open.size():
			if open[i][0] < open[k][0]:
				k = i
		var e: Array = open[k]
		open.remove_at(k)
		if e[0] >= most:
			return way
		if done.has(e[2]):
			continue
		var here: Array = stops[e[2]]
		if not e[5]: # is there really a way, and how long is it?
			var was: Vector2 = stops[e[3].stop][0]
			var steps := PackedVector2Array()
			if was.distance_to(here[0]) > 0.6 and not _world.ground.is_straight(was, here[0]):
				looked += 1
				if looked > 20:
					return way
				steps = _world.ground.path(was, here[0])
				if steps.is_empty():
					continue
			steps.append(here[0])
			var takes: float = e[3].time + on_foot(steps, was, walk)
			open.append([takes + here[0].distance_to(to) / (walk + FAST), takes, e[2], e[3], steps, true])
			continue
		var me := {"stop": e[2], "time": e[1], "from": e[3], "steps": e[4]}
		done[e[2]] = me
		if e[2] == 1:
			var out := PackedVector2Array()
			var one := me
			var rides := false
			while not one.is_empty():
				rides = rides or one.steps.size() == 1 and one.stop > 1
				var whole: PackedVector2Array = one.steps.duplicate()
				whole.append_array(out)
				out = whole
				one = one.from
			return out if rides else way
		for i in range(1, stops.size()):
			if done.has(i) or i == e[2]:
				continue
			var there: Array = stops[i]
			if there[1] == here[1]: # along on it
				if there[2] > here[2] + 0.5 and _world.ground.is_straight(here[0], there[0]):
					var takes: float = e[1] + seconds(lines[here[1]], here[2], there[2], walk)
					open.append([takes + there[0].distance_to(to) / (walk + FAST), takes, i, me, PackedVector2Array([there[0]]), true])
				continue
			var least: float = e[1] + here[0].distance_to(there[0]) / walk
			least += there[0].distance_to(to) / (walk + FAST)
			if least < most:
				open.append([least, e[1], i, me, PackedVector2Array(), false])
	return way


static func _nearest(l: Dictionary, p: Vector2) -> Vector2:
	return l.a + l.dir * clampf((p - l.a).dot(l.dir), 0.0, l.long)


## Once a moment: who walks where, so that he knows which street is worth it.
func live(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.5
	for m in _world.minds():
		_count(m.whose, m._here(), m.cat.level < 1.0)
	if _world.player:
		_count("you", Vector2(_world.player.position.x, _world.player.position.z), _world.player.position.y < 1.0)


func _count(who: String, here: Vector2, down: bool) -> void:
	var before: Vector2 = _was.get(who, here)
	_was[who] = here
	var far := here - before
	if not down or far.length() < 0.2 or far.length() > 6.0:
		return
	for b in _world.buildings.list:
		if b.phase != "done" or b.plan.is_empty() or b.plan.kind != "street" or not b.plan.key.begins_with("long"):
			continue
		var r: Array = b.plan.runs[0]
		if Rect2(r[0], r[1], r[2], r[3]).has_point(here):
			walked[b.plan.key] = minf(walked.get(b.plan.key, 0.0) + absf(far.x if r[2] > r[3] else far.y), 9999.0)
			return


# --- Where he puts them ------------------------------------------------------------------------

## A road that has sidewalks. One that winds is for walking slowly.
static func has_sidewalks(plan: Dictionary) -> bool:
	return _long_one(plan) and plan.has("look") and WayLook.walk_of(plan.look) > 0.0


static func _long_one(plan: Dictionary) -> bool:
	return plan.kind == "street" and plan.key.begins_with("long")


## The belts a long street should have the way everything stands now. Nothing if none would be long enough.
static func belts_for(world: World, plan: Dictionary) -> Array:
	if not _long_one(plan):
		return []
	var r := Streets.runs(plan)[0]
	var i := int(plan.key.right(1))
	var d := Blueprint.out_of(i)                       # away from the middle
	var right := -d.orthogonal()
	var long := r.size.dot(d.abs())
	var wide := r.size.dot(right.abs())
	var lane := (wide - 0.3) / 3.0
	var rows := [[1.0, lane, lane - 0.06, 1.0], [-1.0, lane, lane - 0.06, -1.0]] # [which side, how far from the middle, how wide, 1 is away from the middle]
	var walk := WayLook.walk_of(plan.look) if plan.has("look") else 0.0
	if walk > 0.0: # each sidewalk goes one way, like the cars on a road: out on the right, home on the left
		rows = [[1.0, (wide - walk) * 0.5, walk - 0.34, 1.0], [-1.0, (wide - walk) * 0.5, walk - 0.34, -1.0]]
	var start := r.get_center() - d * long * 0.5
	var out := []
	for row: Array in rows:
		var side: float = row[0]
		var closed := []                               # [from, to] where people cross
		var edge := r.get_center() + right * side * wide * 0.5
		var strip := Rect2(edge - d * long * 0.5, Vector2.ZERO).expand(edge + d * long * 0.5).grow(0.25)
		for o in Streets.all(world):
			if not o.is_equal_approx(r) and o.intersects(strip) and not o.grow(0.01).encloses(r) and not r.grow(0.3).encloses(o):
				closed.append(_between(o, start, d))
		for h in world.halls.list:
			for o in Halls._rects(h):
				if o.intersects(strip):
					closed.append(_between(o, start, d))
		for p in world.order.parts:
			for door: Vector2 in world.halls.openings_of(p):
				var off := door - start
				if absf((door - edge).dot(right)) < 3.4 and off.dot(d) > 0.0 and off.dot(d) < long:
					closed.append([off.dot(d) - 1.5, off.dot(d) + 1.5])
		closed.append([long - EDGE, long + 99.0])
		closed.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		var at := EDGE if walk <= 0.0 else 0.3 # those begin right where the middle ends
		var mid := right * side * float(row[1])
		for c: Array in closed:
			if c[0] - 0.3 - at >= SHORT:
				var a := start + mid + d * at
				var b: Vector2 = start + mid + d * (c[0] - 0.3)
				if row[3] < 0.0:
					var t := a
					a = b
					b = t
				out.append([snappedf(a.x, 0.01), snappedf(a.y, 0.01), snappedf(b.x, 0.01), snappedf(b.y, 0.01), snappedf(row[2], 0.01)])
			at = maxf(at, c[1] + 0.3)
	return out


static func _between(o: Rect2, start: Vector2, d: Vector2) -> Array:
	var x := (o.position - start).dot(d)
	var y := (o.end - start).dot(d)
	return [minf(x, y), maxf(x, y)]


## The machines that pull them stand beside the street, where nothing else is. One for each direction, if there's room.
static func drives_for(world: World, plan: Dictionary) -> Array:
	var out := []
	var r := Streets.runs(plan)[0]
	var had := {}
	for q: Array in plan.belts:
		var a := Vector2(q[0], q[1])
		var d := (Vector2(q[2], q[3]) - a).normalized()
		if had.has(d.round()):
			continue
		var away := -d.orthogonal() # its street ends on the right
		var half := r.size.dot(away.abs()) * 0.5
		for far: float in [0.6, 1.8, 3.0, 4.4]:
			var at := a + d * far
			at += away * (half + 0.5 - (at - r.get_center()).dot(away))
			var foot := Rect2(at, Vector2.ZERO).grow(0.36)
			if plan.posts.any(func(p: Array) -> bool: return Vector2(p[0], p[1]).distance_to(at) < 1.1) or not world.ground.is_free(foot, 1.2) or not world.ground.keeps_ways_open(foot, 30) \
					or Streets.all(world).any(func(o: Rect2) -> bool: return o.grow(-0.1).intersects(foot)) or world.order.parts.any(func(p: Dictionary) -> bool: return Order.area(p).grow(0.5).intersects(foot)):
				continue
			out.append([snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf((-away).angle(), 0.01)])
			had[d.round()] = true
			break
	return out


## The same street, with belts in it. Nothing if it isn't worth it.
static func into(world: World, plan: Dictionary) -> Dictionary:
	var out := plan.duplicate(true)
	out.belts = belts_for(world, plan)
	out.erase("drives")
	if out.belts.is_empty():
		return {}
	if plan.has("look"): # nothing stands beside a road
		return out
	out.drives = plan.drives.duplicate(true) if not plan.get("drives", []).is_empty() else drives_for(world, out)
	return out


static func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		for k in 5:
			if absf(a[i][k] - b[i][k]) > 0.1:
				return false
	return true


## The street that should get some, or whose belts are in somebody's way by now. asked: what is known about it doesn't matter.
func wanted(asked := false) -> Dictionary:
	var best := {}
	var most := WORTH if not asked else -1.0
	for b in _world.buildings.done():
		if not _long_one(b.plan):
			continue
		var has: Array = b.plan.get("belts", [])
		if not has.is_empty():
			if _world.feelings_of("raccoon").age - b.get("changed", b.born) > 600.0 and not _same(has, belts_for(_world, b.plan)):
				return b
			continue
		var often: float = walked.get(b.plan.key, 0.0)
		if often > most and not belts_for(_world, b.plan).is_empty():
			most = often
			best = b
	if best.is_empty() and _world.friend and _world.friend.architect.riding.knows: # the ways up a very big one, if he knows by now how good that is
		for b in _world.buildings.done():
			if b.plan.kind == "mega" and not b.plan.get("moving", false):
				return b
	return best


# --- What one sees ---------------------------------------------------------------------------

static func _row(out: Array, stage: int, at: Vector3, size: Vector3, color: Color, shade: float, lamp: float, cover: float, side: int, turned_as: Basis, runs: float) -> void:
	out.append([stage, at, size, color, shade, lamp, cover, 0.0, side, turned_as, runs])


## The belts of a street, from the middle of its area.
static func blocks(out: Array, plan: Dictionary, colors: Array) -> void:
	var c := Blueprint.area_of(plan).get_center()
	var dark: Color = Color("3d3f4a").lerp(colors[2], 0.22)
	var points := 0.0          # what color the arrows have: 0 is warm light, otherwise a place in the rainbow
	var cover := ALONG
	var glow := Blueprint.GLOW
	if plan.has("look"): # made of the same as the road, but one sees where it is
		dark = WayLook.walk_color(plan.look).darkened(0.12)
		glow = Color(str(plan.look.light[0]))
		points = 0.02 + 0.97 * fposmod(glow.h - 0.98, 1.0) if glow.s > 0.2 else 0.0
		cover = ALONG + ({"rainbow": 0.2, "flow": 0.4}.get(plan.look.moves, 0.0) as float)
	for i in plan.belts.size():
		var q: Array = plan.belts[i]
		var a := Vector2(q[0], q[1]) - c
		var b := Vector2(q[2], q[3]) - c
		var d := (b - a).normalized()
		var long := a.distance_to(b)
		var turned_as := Mega._along(Vector3(d.x, 0, d.y))
		var ease := minf(EASY, long * 0.4)
		var parts := [[0.0, ease * 0.5, 1.1], [ease * 0.5, ease, 1.9]]
		var n := maxi(roundi((long - ease * 2.0) / 5.1), 1)
		for k in n:
			parts.append([lerpf(ease, long - ease, float(k) / n), lerpf(ease, long - ease, float(k + 1) / n), FAST])
		parts.append_array([[long - ease, long - ease * 0.5, 1.9], [long - ease * 0.5, long, 1.1]])
		for p: Array in parts:
			var mid: Vector2 = a + d * (p[0] + p[1]) * 0.5
			_row(out, 5, Vector3(mid.x, 0.011, mid.y), Vector3(q[4], 0.026, p[1] - p[0] - 0.02), dark, 0.8, points, cover, i, turned_as, p[2])
		for e: Array in [[a - d * 0.1, 1.0], [b + d * 0.1, 0.8]]: # where one gets on, and off
			_row(out, 5, Vector3(e[0].x, 0.02, e[0].y), Vector3(q[4], 0.044, 0.2), colors[1], 0.95, 0.0, 0.0, i, turned_as, 0.0)
			_row(out, 6, Vector3(e[0].x, 0.026, e[0].y), Vector3(q[4] - 0.3, 0.044, 0.05), glow, e[1], 0.9, 0.0, i, turned_as, 0.0)
	for i in plan.get("drives", []).size():
		var q: Array = plan.drives[i]
		drive(out, Vector3(q[0] - c.x, 0, q[1] - c.y), q[2], colors, 20 + i)


## The machine that pulls it: a small house for the motor, a big wheel, and a small one that turns the big one. angle: where it looks.
static func drive(out: Array, at: Vector3, angle: float, colors: Array, side: int) -> void:
	var f := Vector3(cos(angle), 0, sin(angle))
	var u := f.cross(Vector3.UP)
	_row(out, 6, at + Vector3(0, 0.1, 0), Vector3(0.84, 0.2, 0.6), colors[1].darkened(0.3), 0.6, 0.0, 0.0, side, Mega._along(f), 0.0)
	_row(out, 6, at - f * 0.08 + Vector3(0, 0.55, 0), Vector3(0.7, 0.7, 0.36), colors[2], 0.72, 0.0, 0.0, side, Mega._along(f), 0.0)
	_row(out, 6, at - f * 0.08 + Vector3(0, 0.94, 0), Vector3(0.78, 0.09, 0.44), colors[1], 0.9, 0.0, 0.0, side, Mega._along(f), 0.0)
	_row(out, 6, at - f * 0.08 + Vector3(0, 1.04, 0), Vector3(0.14, 0.12, 0.14), Blueprint.GLOW, 1.0, 0.9, 0.0, side, Mega._along(f), 0.0)
	wheel(out, at + f * 0.15 + u * 0.1 + Vector3(0, 0.52, 0), f, 0.27, 0.08, 8, 2.2, colors[1], colors[3], side)
	wheel(out, at + f * 0.15 - u * 0.27 + Vector3(0, 0.76, 0), f, 0.14, 0.08, 4, -4.4, colors[3], colors[1], side)


## A wheel with teeth. axis: what it turns around, runs: how fast, in radians a second. One that touches it has to turn the other way.
static func wheel(out: Array, at: Vector3, axis: Vector3, radius: float, thick: float, teeth: int, runs: float, color: Color, hub: Color, side: int) -> void:
	var flat := Mega._along(axis)
	for i in maxi(teeth / 2, 2):
		var t := PI * i / maxi(teeth / 2, 2)
		var turned_as := flat * Basis(Vector3(0, 0, 1), t)
		_row(out, 6, at, Vector3(radius * 2.0, radius * 0.5, thick), color, 0.8, 0.0, WHEEL, side, turned_as, runs)
	_row(out, 6, at + axis * thick * 0.6, Vector3(radius * 0.6, radius * 0.6, thick * 0.6), hub, 0.95, 0.0, WHEEL, side, flat, runs)


static func solids(plan: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for q: Array in plan.get("drives", []):
		out.append(Rect2(q[0], q[1], 0, 0).grow(0.36))
	return out


static func is_sound(p: Dictionary) -> bool:
	for key: Array in [["belts", 5], ["drives", 3]]:
		if p.has(key[0]) and not (p[key[0]] is Array and p[key[0]].size() < 40 and p[key[0]].all(func(r: Variant) -> bool: return r is Array and r.size() == key[1] and r.all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v) and absf(v) < 2000.0))):
			return false
	return p.get("belts", []).all(func(r: Array) -> bool: return Vector2(r[0], r[1]).distance_to(Vector2(r[2], r[3])) > 2.0 and r[4] > 0.5 and r[4] < 6.0)


# --- On the ways up ----------------------------------------------------------------------------

## How wide the two belts on a way of a very big one are, each. 0: this one stands still.
static func lanes(plan: Dictionary, w: Dictionary) -> float:
	if not plan.get("moving", false) or not w.kind in ["ramp", "bridge"] or w.pts.size() < 8:
		return 0.0
	return minf((w.wide - 0.5) * 0.5, 1.8)


## Whether the floor moves on that piece of it: not where the road comes past a floor, and not at the ends.
static func moves(w: Dictionary, i: int) -> bool:
	if i < 2 or i > w.pts.size() - 4:
		return false
	return w.kind != "ramp" or absf(w.pts[i + 1].y - w.pts[i].y) > 0.01


## In a few words, for his notebook.
static func told(plan: Dictionary) -> String:
	var long := 0.0
	for q: Array in plan.get("belts", []):
		long += Vector2(q[0], q[1]).distance_to(Vector2(q[2], q[3]))
	return "%d steps of floor that walks by itself" % roundi(long / 0.7)


func to_data() -> Dictionary:
	return walked.duplicate()


func from_data(d: Variant) -> void:
	if d is Dictionary:
		for k: Variant in d:
			if k is String and k.begins_with("long") and (d[k] is float or d[k] is int) and is_finite(d[k]):
				walked[k] = clampf(d[k], 0.0, 9999.0)
