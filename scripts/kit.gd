class_name Kit
extends RefCounted
## Everything a new ability can use, and nothing else. An ability gets numbers, places and words from here, never a
## piece of the game itself, so nothing it does can break the world: whatever it moved is put back when it's over.
##
## Things of this world have numbers above 0, parts an ability made itself have numbers below 0.

const MOST_PARTS := 220         # that one ability may have around at once
const REACH := 400.0            # metres from where it started. His roads are long, and they go up
const SAID := 3                 # sentences written down in one go

var _world: World
var _all: Abilities
var _name := ""                 # of the ability
var _who := ""
var _mind: CatMind              # null if it's you
var _body: Node3D
var _about := {}                # the thing it's about, if there is one
var _age := 0.0
var _long := 45.0
var _from := Vector3.ZERO       # where it all began
var _held := {}                 # id -> node of things it has lifted off the ground
var _homes := {}                # id -> where they stood
var _parts := {}                # id -> node
var _next := -1
var _lift := 0.0
var _seat := false
var _carried := false           # you, on something that moves
var _angle := 0.0
var _want_look := Vector3.INF
var _goal := Vector3.INF
var _want := Vector3.INF
var _count := 0
var _since := 0                 # when this tick began
var _written := 0
var _pose_now := "stand"
var _deeds := 0                 # what it did that anybody could see
var _over := false
var _whom := ""        # who you picked for this, until they come
var _guest: Kit                 # somebody who does it too: a kit of its own, for its body only
var _guest_there := false
var _asked_at := -INF
var _place_free := Vector3.INF  # where somebody could join in, and since when nobody asked any more
var _free_until := -1.0
var _heard := {}                # what happened outside before this began


# --- Who, and where --------------------------------------------------------------------------

## "cat", "raccoon" or "you" (the player).
func who() -> String:
	return _who


## Where the one doing it is. y is how high.
func me() -> Vector3:
	return Vector3(_body.position.x, _body.position.y if _who == "you" and not _carried else _lift, _body.position.z)


## Which way they look. 0 is -Z.
func facing() -> float:
	return _angle if _who == "you" and _carried else _body.rotation.y


## The player and the other animal.
func you() -> Vector3:
	return _world.player.position


func other() -> Vector3:
	var o := _world.other_of(_who) if _who != "you" else _world.nearest_mind()
	return o.cat.position if o else Vector3(0, 0, 1e4)


func ahead(angle: float) -> Vector3:
	return Vector3(-sin(angle), 0, -cos(angle))


func angle_to(from: Vector3, to: Vector3) -> float:
	return atan2(from.x - to.x, from.z - to.z)


## Seconds since it started.
func time() -> float:
	return _age


## Time to stop: it had enough, or you pressed G. An ability has to look at this.
func done() -> bool:
	return _over or _age > _long


## Which way to steer: x is left (-1) or right (1), y is forward (1) or back (-1). For you it's the keys, an animal looks
## for a way of its own and keeps clear of things.
func steer() -> Vector2:
	if _who == "you":
		var p: Player = _world.player
		return Vector2(float(p._key(KEY_D) or p._key(KEY_RIGHT)) - float(p._key(KEY_A) or p._key(KEY_LEFT)),
				float(p._key(KEY_W) or p._key(KEY_UP)) - float(p._key(KEY_S) or p._key(KEY_DOWN)))
	return _own_way()


## Space, for you. An animal does it when it feels like it.
func jump() -> bool:
	return (_world.player as Player)._key(KEY_SPACE) if _who == "you" else chance() < 0.01


# --- Its body --------------------------------------------------------------------------------

## Puts them somewhere, right away: on a seat, in the air. For moving along with something.
func place(spot: Vector3, angle: float) -> void:
	if not _is_fine(spot):
		return
	_deeds += 1
	_goal = Vector3.INF
	_lift = clampf(spot.y, 0.0, 300.0)
	if _who == "you":
		_body.position = Vector3(spot.x, _lift, spot.z)
		if _carried: # your eyes go along, and can still look around
			_body.rotation.y += wrapf(angle - _angle, -PI, PI)
		_carried = true
		_body.carried = true
		_angle = angle
	else:
		_mind._walking = false
		_mind._velocity = Vector3.ZERO
		_mind.doing = "skill"
		_body.position.x = spot.x
		_body.position.z = spot.z
		_body.rotation.y = angle
		_set_pose()


## Walks there on its own feet. Then look at arrived().
func go(spot: Vector3) -> void:
	if not _is_fine(spot) or (_goal.is_finite() and _goal.distance_to(spot) < 0.4):
		return
	_goal = spot
	_deeds += 1
	if _mind:
		_lift = 0.0
		_set_pose()
		var free := _world.ground.nearest_free(Vector2(spot.x, spot.z))
		_mind.doing = "skill_go"
		_mind._go(free)


## True once they're there. You walk yourself, so for you it's true when you're close.
func arrived() -> bool:
	if not _goal.is_finite() or (_mind and not _mind._walking):
		return true
	return Vector2(me().x - _goal.x, me().z - _goal.z).length() < (1.0 if _mind else 4.0)


## "stand", "sit", "lie", "crouch", "lean", "stretch", "curl".
func pose(which: String) -> void:
	_pose_now = which
	_set_pose()


func turn_to(spot: Vector3) -> void:
	if _mind:
		_body.rotation.y = lerp_angle(_body.rotation.y, angle_to(me(), spot), 0.12)


func look_at(spot: Vector3) -> void:
	if _mind:
		_want_look = spot


## Paws on something.
func tap() -> void:
	_deeds += 1
	if _mind:
		_mind.cat.tap()
		_mind.cat.typing = 0.5


func hop() -> void:
	_deeds += 1
	if _mind:
		_mind.cat.hop = 1.0


# --- Together ----------------------------------------------------------------------------------

## There's room for one more, at that spot. Ask every frame while there is. "" until somebody is there, then who it is:
## the other animal if it isn't busy and feels like it, or you, if you're close and say so.
func invite(spot: Vector3) -> String:
	if not _is_fine(spot):
		return ""
	if _guest:
		if not _guest_there and _guest.arrived():
			_guest_there = true
			_guest.turn_to(me())
		return _guest._who if _guest_there else ""
	if _whom != "": # you asked this one
		var m: CatMind = _world.mind if _whom == "cat" else _world.friend
		_whom = ""
		if m and m != _mind and m.is_free_for_you():
			_join(m.whose)
			_guest.go(spot)
			return ""
	_place_free = spot
	_free_until = _age + 0.6
	if _asked_at == -INF: # if you stand right there, you may go first
		_asked_at = _age + (4.0 if _mind and you().distance_to(spot) < 6.0 else -10.0)
	if _age - _asked_at > 2.5:
		_asked_at = _age
		for m: CatMind in [_world.mind, _world.friend]:
			if m and m != _mind and m._wanting.comes_along(self):
				_join(m.whose)
				_guest.go(spot)
				break
	return ""


func friend_place(spot: Vector3, angle: float) -> void:
	if _guest:
		_guest_there = true
		_guest.place(spot, angle)


func friend_go(spot: Vector3) -> void:
	if _guest:
		_guest.go(spot)


func friend_pose(which: String) -> void:
	if _guest:
		_guest.pose(which)


func friend_at() -> Vector3:
	return _guest.me() if _guest else other()


func _has_room() -> bool:
	return _guest == null and _age <= _free_until


func _join(who_comes: String) -> void:
	_guest = Kit.new()
	_guest._world = _world
	_guest._all = _all
	_guest._name = _name
	_guest._who = who_comes
	_guest._mind = null if who_comes == "you" else (_world.mind if who_comes == "cat" else _world.friend)
	_guest._body = _world.player if who_comes == "you" else _guest._mind.cat
	_guest._from = _from
	_guest._angle = _guest._body.rotation.y
	_guest_there = who_comes == "you"
	if _guest._mind:
		_guest._mind.doing = "skill"


func _leave() -> void:
	if _guest:
		_guest._tidy_up()
		_guest = null
		_guest_there = false
		_asked_at = _age + 12.0


# --- Things of this world --------------------------------------------------------------------

## The thing this is about (the car, the horse), or 0.
func thing() -> int:
	return int(_about.get("id", 0))


## Every thing of that name around here, nearest first. "" is everything.
func things(name := "") -> Array:
	var out := []
	var here := Vector2(me().x, me().z)
	for item in _world.items_in(Rect2(here, Vector2.ZERO).grow(20.0)):
		if item.type == "piece" and not item.has("unfinished") and (name == "" or World.name_of(item).contains(name)):
			out.append(int(item.id))
	out.sort_custom(func(a: int, b: int) -> bool: return where(a).distance_to(me()) < where(b).distance_to(me()))
	return out


func name_of(id: int) -> String:
	var item := _world.by_id(id)
	return World.name_of(item) if not item.is_empty() else ""


## The middle of its underside, for things and for shapes made of cubes. For blocks and loose parts it's their middle.
func where(id: int) -> Vector3:
	if id < 0:
		return _part(id).position if _part(id) else Vector3.ZERO
	if _held.has(id):
		return _held[id].position
	var item := _world.by_id(id)
	return Vector3(item.at[0], item.get("podium", 0.0), item.at[1]) if not item.is_empty() else Vector3.ZERO


func turned(id: int) -> float:
	if id < 0:
		return _part(id).rotation.y if _part(id) else 0.0
	if _held.has(id):
		return _held[id].rotation.y
	return int(_world.by_id(id).get("turn", 0)) * PI * 0.5


## How wide (x), high (y) and long (z) it is, in metres.
func size(id: int) -> Vector3:
	if id < 0:
		return _part(id).get_meta("size") if _part(id) else Vector3.ONE
	var item := _world.by_id(id)
	if item.is_empty() or not item.has("recipe"):
		return Vector3.ONE
	return Vector3(World.design_of(item.recipe).size) * Design.CUBE


## Lifts a thing off the ground, so that move() works with it. Afterwards it goes back by itself.
func take(id: int) -> bool:
	if _held.has(id):
		return true
	var item := _world.by_id(id)
	if item.is_empty() or item.type != "piece" or item.has("lifted") or item.has("unfinished") or _held.size() > 5:
		return false
	_deeds += 1
	_homes[id] = World.place_of(item)
	item.lifted = true
	var node := _world.lift(item)
	for child in node.get_children():
		if child is Solid: # what it stands on stays behind
			child.visible = false
			for shape in child.find_children("*", "CollisionShape3D", true, false):
				shape.disabled = true
	for body in node.find_children("*", "StaticBody3D", true, false): # nobody gets pushed around by it
		body.collision_layer = 0
	node.position.y = float(_homes[id].up) if _homes[id].has("way") else 0.0
	_held[id] = node
	return true


## Moves something it took, or a part. tilt: x is nose up, y is leaning to the left.
func move(id: int, spot: Vector3, angle: float, tilt := Vector2.ZERO) -> void:
	var node: Node3D = _held.get(id, _parts.get(id))
	if node == null or not is_instance_valid(node) or not _is_fine(spot) or not is_finite(angle) or not tilt.is_finite():
		return
	_deeds += 1
	node.position = spot
	node.rotation = Vector3(tilt.x, angle, tilt.y)
	if node is RigidBody3D:
		node.linear_velocity = Vector3.ZERO
		node.angular_velocity = Vector3.ZERO


## Puts something it took down at a place. If there's no room, it goes close to it.
func put_down(id: int, spot: Vector3) -> void:
	if _held.has(id):
		_parks(id, spot)
		_put_back(id)


# --- Places ----------------------------------------------------------------------------------

func blocked(spot: Vector3, around := 0.5) -> bool:
	if not is_finite(spot.x) or not is_finite(spot.z):
		return true
	var p := Vector2(spot.x, spot.z)
	around = clampf(around, 0.05, 10.0)
	var high := floor_at(spot)
	if high > 0.3: # up on one of his ways: over the edge there's nothing
		for i in 8:
			var out := Vector2.from_angle(i * TAU / 8.0) * minf(around, 1.6)
			if absf(floor_at(Vector3(p.x + out.x, high + 0.2, p.y + out.y)) - high) > 0.6:
				return true
		return _world.riders._is_taken({}, Rect2(p, Vector2.ZERO).grow(around), high)
	return not _world.ground.is_bare(Rect2(p, Vector2.ZERO).grow(around))


## How high the floor is there: 0 on the ground, more on a ramp, a bridge or a floor of his. A bit over the spot doesn't matter.
func floor_at(spot: Vector3) -> float:
	return maxf(_world.buildings.floor_at(spot + Vector3(0, 0.15, 0)), 0.0) if spot.is_finite() else 0.0


## What kind of way that is: {"on": "ground", "street", "ramp", "bridge", "ring", "link", "floor" or "lift", "along": which way it
## goes, "wide", "left", "right": metres to its edges, "steep", "grip", "strong": tons, "air": metres of room over it,
## "carries": what may use it, "ahead": [Vector3] its middle from here on, "push": see moving(), "name"}
func way(spot: Vector3) -> Dictionary:
	return _world.buildings.ways.at(spot) if spot.is_finite() else {}


## Good for "drive", "race", "rail", "roll", "ride", "pull", "slide", "land"...? wide: metres it needs, tons: what it weighs.
func can_use(spot: Vector3, use: String, wide := 0.0, tons := 0.0) -> bool:
	return spot.is_finite() and _world.buildings.ways.can(spot, use, wide, tons)


## A way from here to there over streets, ramps and bridges, in points. Empty if there is none.
func way_to(from: Vector3, to: Vector3) -> Array:
	if not from.is_finite() or not to.is_finite():
		return []
	return _world.buildings.ways.route(from, to, false).map(func(row: Array) -> Vector3: return row[0])


## Where the floor carries whatever stands there, in metres a second. Nothing on a floor that stands still.
func moving(spot: Vector3) -> Vector3:
	return _world.buildings.moving.push(spot) if spot.is_finite() else Vector3.ZERO


## For everything with wheels, runners or feet: goes on from a spot, this far a second, the way it looks. It follows the slope, goes
## along with a floor that moves, and stops before a wall, a thing and an edge: {"spot", "tilt": for move(), "stuck"}
func drive(spot: Vector3, angle: float, speed: float, delta: float, around := 0.8) -> Dictionary:
	var out := {"spot": spot, "tilt": Vector2.ZERO, "stuck": false}
	if not spot.is_finite() or not is_finite(angle) or not is_finite(speed) or not is_finite(delta):
		return out
	var by := ahead(angle) * speed * delta + moving(spot) * delta
	for step: Vector3 in [by, Vector3(by.x, 0, 0), Vector3(0, 0, by.z)]: # along the edge, if it can't go straight on
		if step.length() < 0.0001:
			continue
		var to := spot + step
		# What it stands in already doesn't hold it.
		if not blocked(to, around) or blocked(spot, around) and not blocked(to + step.normalized() * around * 0.5, around * 0.5):
			to.y = floor_at(to)
			if absf(to.y - spot.y) < 0.75:
				out.spot = to
				break
	out.stuck = by.length() > 0.0001 and out.spot == spot
	var there: Vector3 = out.spot
	var nose := floor_at(there + ahead(angle) * 0.5)
	var tail := floor_at(there - ahead(angle) * 0.5)
	var side := ahead(angle - PI * 0.5) * 0.4
	if absf(nose - tail) < 0.6:
		out.tilt.x = atan2(nose - tail, 1.0)
	var lean := floor_at(there + side) - floor_at(there - side)
	if absf(lean) < 0.5:
		out.tilt.y = atan2(lean, 0.8)
	return out


## A free place near there.
func free_spot(near: Vector3, around := 1.0) -> Vector3:
	if not near.is_finite():
		near = _from
	for i in 14:
		var p := near + Vector3(between(-1, 1), 0, between(-1, 1)) * (float(i) * 0.7)
		if not blocked(p, around):
			return Vector3(p.x, 0, p.z)
	var free := _world.ground.nearest_free(Vector2(near.x, near.z))
	return Vector3(free.x, 0, free.y)


# --- Making parts ----------------------------------------------------------------------------

## A smooth block of any size: a wall, a roof, a ramp, a road, water. shine: 1 is a lamp.
func block(size_of_it: Vector3, color: Color, solid := false, shine := 0.0) -> int:
	size_of_it = size_of_it.abs().clamp(Vector3.ONE * 0.02, Vector3.ONE * 14.0)
	if not size_of_it.is_finite():
		return 0
	return _add_part(Abilities.slab(size_of_it, color, solid, shine), size_of_it)


## A shape made of cubes, like everything here. parts: [{"shape": "box" or "ball", "at": [x, y, z], "size": [x, y, z],
## "color": 0 to 5}], in cubes of 10 cm, at most 24 on a side. colors: six of them.
func shape(parts: Array, colors: Array) -> int:
	var recipe := _recipe("part", parts, colors, true)
	if recipe.is_empty():
		return 0
	var design := World.design_of(recipe)
	var piece := VoxelPiece.new(design, Design.colors_of(recipe), _count)
	piece.place(design.order.size())
	piece.set_meta("recipe", recipe)
	return _add_part(piece, Vector3(design.size) * Design.CUBE)


## Something that falls, rolls and gets pushed. A ball if all sides are the same and round is true.
func loose(size_of_it: Vector3, color: Color, round_one := false, bounce := 0.3) -> int:
	size_of_it = size_of_it.abs().clamp(Vector3.ONE * 0.08, Vector3.ONE * 3.0)
	if not size_of_it.is_finite():
		return 0
	var toy := Play.Toy.new(round_one, size_of_it, [color.to_html(false), []], float(_count))
	toy.collision_mask = 1 | 2 | 4 | Play.LAYER
	toy.collision_layer = Play.LAYER | 1
	toy.physics_material_override.bounce = clampf(bounce, 0.0, 0.95)
	return _add_part(toy, size_of_it)


## Gives something loose a push, in metres a second.
func push(id: int, speed: Vector3) -> void:
	var node: Node3D = _parts.get(id)
	if node is RigidBody3D and speed.is_finite():
		_deeds += 1
		node.sleeping = false
		node.linear_velocity = speed.limit_length(25.0)


func speed_of(id: int) -> Vector3:
	var node: Node3D = _parts.get(id)
	return node.linear_velocity if node is RigidBody3D else Vector3.ZERO


func color(id: int, to: Color) -> void:
	var node: Node3D = _parts.get(id)
	if node:
		for mi in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
			mi.set_instance_shader_parameter("tint", Vector3(to.r, to.g, to.b))


func remove(id: int) -> void:
	if _parts.has(id):
		_parts[id].queue_free()
		_parts.erase(id)
	else:
		_all.take_down(id, _name)


## This part belongs to the world from now on, also tomorrow: a wall, a bridge, a goal. Returns its new number, or 0 if it
## can't stay there (it would lock somebody in, or there's no room left).
func keep(id: int) -> int:
	var node: Node3D = _parts.get(id)
	if node == null or node is RigidBody3D:
		return 0
	var kept := _all.keep_part(node, _name, _who)
	if kept != 0:
		_deeds += 1
		_parts.erase(id)
	return kept


## The numbers of what this ability has built here before.
func kept() -> Array:
	return _all.parts_of(_name)


## Makes a new thing for the world, out of cubes, which stays. For a harvest, a cake, a trophy.
func make(name: String, parts: Array, colors: Array, near: Vector3) -> int:
	name = Gate.cut(Gate.plain(name).to_lower(), 28)
	var recipe := _recipe(name, parts, colors)
	if recipe.is_empty() or name == "" or not Gate.kind_words(name) or _world.strain.is_full or _count > 12:
		return 0
	_count += 1
	_deeds += 1
	return _all.give_thing(recipe, Vector2(near.x, near.z), _who, _name)


# --- Being heard and seen --------------------------------------------------------------------

## A few words out loud. tone: "plain", "happy", "sad", "surprise", "idea", "angry", "scared", "sleepy".
func say(text: String, tone := "plain") -> void:
	if _mind and Gate.kind_words(text) and _mind.senses.ready_for("words in " + _name, 5.0):
		_mind.feelings.say(Abilities.sayable(text), tone if Words.TONES.has(tone) else "plain", 0.8)


## A line in its notebook, in its own words: "I drove. It only goes forward if I lean."
func write(text: String) -> void:
	if _mind and _written < SAID and Gate.kind_words(text):
		_written += 1
		_mind.feelings.write(Gate.cut(Gate.plain(text), 160))


## Changes how it feels, a little: {"joy": 0.2}. joy, calm, interest, energy, pride, company, safety; -0.3 to 0.3.
func feel(changes: Dictionary) -> void:
	if _mind == null or not _mind.senses.ready_for("feeling in " + _name, 4.0):
		return
	var fine := {}
	for key: Variant in changes:
		if Feelings.NOW.has(key) and (changes[key] is float or changes[key] is int):
			fine[key] = clampf(changes[key], -0.3, 0.3)
	_mind.feelings.feel(_name, fine)


## A note, in half steps from the middle one.
func note(steps: float, at: Vector3, loud := 0.6) -> void:
	if is_finite(steps) and at.is_finite():
		_deeds += 1
		_world.sounds.note(at, Sounds.CAT, clampf(steps, -36, 36), 0.0, clampf(loud, 0, 1))


## Something set down, a knock, a step. hard: 0 to 1.
func knock(at: Vector3, hard := 0.5) -> void:
	if at.is_finite():
		_world.sounds.step(at, hard, 0.8)


## A handful of small loose cubes: splashes, dust, sparks.
func burst(at: Vector3, color_of_it: Color, count := 8) -> void:
	if at.is_finite():
		_deeds += 1
		_all.burst(at, color_of_it, clampi(count, 1, 20))


# --- From outside ----------------------------------------------------------------------------

const OUTSIDE := ["wind", "rain", "heat", "clouds", "waves", "tide", "sunstorm", "station", "moon", "sun"]
const HAPPENING := ["quake", "edit", "hour"]

## What they found out about something on the internet. Only what is known is in it, so: known.get("long", 2.0)
## "colors": [Color], "long": metres, "list": [[name, number]] and "list_of": what is counted, "place": [north, east],
## "wind": km/h and "gravity": m/s2 there, "before": what it was before it became that,
## "stuff": {"of": "glass", "heavy": g/cm3, "bounce", "grip", "breaks", "rings": 0 to 1}, "one_in": 10000.0 for something that rare, "lines": what a page said.
func read_about(name: String) -> Dictionary:
	var card := Cards.named(name)
	var s: Dictionary = Cards.scraps_of(name)
	if s.is_empty() and card != "":
		s = Cards.scraps_of(card)
	var out := {}
	var paints: Array = s.get("paints", Cards.of(card).get("colors", []) if card != "" else [])
	if not paints.is_empty():
		out.colors = paints.map(func(c: String) -> Color: return Color(c))
	if s.has("long"):
		out.long = s.long
	if s.has("chart"):
		out.list = s.chart.rows.duplicate(true)
		out.list_of = s.chart.of
	if s.has("at"):
		out.place = s.at.duplicate()
	for key: String in ["wind", "gravity"]:
		if s.get("law", {}).has(key):
			out[key] = float(s.law[key])
	if s.has("stuff"):
		out.stuff = s.stuff.duplicate()
	if s.has("luck"):
		out.one_in = float(s.luck["in"])
	if s.has("stages") and s.stages.get("stages") is Array:
		out.before = s.stages.stages.map(func(t: Variant) -> String: return str(t.get("name", "")) if t is Dictionary else str(t))
	var lines: Array[String] = []
	if card != "" and str(Cards.of(card).get("fact", "")) != "":
		lines.append(str(Cards.of(card).fact))
	for w: Dictionary in s.get("wants", []):
		for line: String in w.how:
			lines.append(line)
	if not lines.is_empty():
		out.lines = lines
	return out


## How much of it there is out there right now, 0 to 1. Real, and slowly changing.
func outside(what: String) -> float:
	return _world.live.level(what) if what in OUTSIDE else 0.0


## How often that happened out there since this began: "quake" somewhere on earth, "edit" somebody changed a page in
## the big encyclopedia, "hour" the clock struck.
func happened(what: String) -> int:
	if not what in HAPPENING:
		return 0
	var now := _world.live.count_of(what)
	if not _heard.has(what):
		_heard[what] = now
	return now - int(_heard[what])


# --- The player ------------------------------------------------------------------------------

## Other clothes, another color: "arms", "shirt", "pants", "shoes". It stays that way.
func dress(part: String, hex: Color) -> void:
	var body: PlayerBody = _world.player.body
	if PlayerBody.LOOK.has(part):
		body.colors[part] = hex.to_html(false)
		body.build()
		_deeds += 1


## Something to put on: "hand" (both), "foot" (both), "head" or "back". Metres, from the middle of that part.
func wear(where: String, spot: Vector3, size: Vector3, hex: Color) -> void:
	var body: PlayerBody = _world.player.body
	var one := {"where": where, "spot": [spot.x, spot.y, spot.z], "size": [size.x, size.y, size.z], "color": hex.to_html(false)}
	if PlayerBody.is_sound(one) and body.wears.size() < PlayerBody.MOST:
		body.wears.append(one)
		body.build()
		_deeds += 1


func undress(where := "") -> void:
	var body: PlayerBody = _world.player.body
	body.wears = body.wears.filter(func(w: Dictionary) -> bool: return where != "" and w.where != where)
	body.build()
	_deeds += 1


## How the player moves: "walk", "run" (metres a second) or "jump" (metres a second, upwards). Only within reason.
func change_player(what: String, to: float) -> void:
	(_world.player as Player).change(what, to)
	_deeds += 1


## What the player has in their hand: a thing, or 0. Not while it's put away.
func in_hand() -> int:
	var c: Carrying = _world.get_parent().get("carrying")
	return int(c.held().get("id", 0)) if c else 0


# --- Remembering -----------------------------------------------------------------------------

## Kept for next time, also when the game is closed. Numbers, words, true or false, and lists of them.
func remember(key: String, value: Variant) -> void:
	_all.remember(_name, key, value)


func recall(key: String, otherwise: Variant) -> Variant:
	return _all.recall(_name, key, otherwise)


func chance() -> float:
	return _world.rng.randf()


func between(a: float, b: float) -> float:
	return _world.rng.randf_range(a, b)


# --- Finding a way ---------------------------------------------------------------------------

var _back := 0.0                # until when it goes backwards
var _side := 1.0
var _since_want := 0.0
var _stuck_at := Vector3.INF
var _stuck_since := 0.0

## Like somebody at a wheel: a place to go to, the freest way that leads there, and back a bit when it's stuck.
func _own_way() -> Vector2:
	var here := me()
	if _age > _long - 9.0:
		_want = _from
	elif not _want.is_finite() or here.distance_to(_want) < 2.5 or _age - _since_want > 14.0:
		_since_want = _age
		_want = free_spot(_from + Vector3(between(-15, 15), 0, between(-15, 15)), 1.8)
	if not _stuck_at.is_finite() or here.distance_to(_stuck_at) > 0.6:
		_stuck_at = here
		_stuck_since = _age
	if _age < _back:
		return Vector2(_side, -1.0)
	if _age - _stuck_since > 1.8:
		_back = _age + between(1.0, 2.0)
		_side = -1.0 if chance() < 0.5 else 1.0
		_stuck_since = _age + 2.0
		return Vector2(_side, -1.0)
	var to := angle_to(here, _want)
	var best := 0.0
	var most := -INF
	for off: float in [0.0, 0.35, -0.35, 0.75, -0.75, 1.3, -1.3, 2.0, -2.0, 2.8, -2.8]:
		var clear := 0.0
		for far: float in [1.4, 2.6, 3.9, 5.2]:
			if blocked(here + ahead(facing() + off) * far, 1.2):
				break
			clear = far
		var good := clear - absf(wrapf(facing() + off - to, -PI, PI)) * 0.9 - absf(off) * 0.35
		if good > most:
			most = good
			best = off
	return Vector2(clampf(-best * 1.7, -1.0, 1.0), clampf(1.1 - 0.3 * absf(best), 0.4, 1.0))


## Where it stands from now on.
func _parks(id: int, spot: Vector3) -> void:
	_homes[id].at = Vector2(spot.x, spot.z)
	for key: String in ["way", "up", "on"]:
		_homes[id].erase(key)
	var high := _world.riders.place_on(_homes[id].at, spot.y) if spot.y > 0.25 else {}
	if not high.is_empty():
		_homes[id].way = high.way
		_homes[id].up = high.up


# --- Behind it -------------------------------------------------------------------------------

## Put into every loop by guard.gd: nothing may go round and round forever.
func tired() -> bool:
	return Time.get_ticks_usec() - _since > 12000


func _part(id: int) -> Node3D:
	var node: Variant = _parts.get(id, _all.standing.get(id))
	return node if is_instance_valid(node) else null


func _is_fine(spot: Vector3) -> bool:
	return spot.is_finite() and Vector2(spot.x - _from.x, spot.z - _from.z).length() < REACH and absf(spot.y) < 320.0


func _recipe(name: String, parts: Array, colors: Array, loose_one := false) -> Dictionary:
	# Here "at" is the corner with the smallest numbers. Inside the game it's the middle of the underside.
	var mine := []
	var lowest := INF
	for p: Variant in parts:
		if p is Dictionary and p.get("at") is Array and p.at.size() == 3:
			lowest = minf(lowest, float(p.at[1]) if p.at[1] is float or p.at[1] is int else 0.0)
	for p: Variant in parts:
		if not (p is Dictionary and p.get("at") is Array and p.get("size") is Array and p.at.size() == 3 and p.size.size() == 3 and (p.at + p.size).all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v))):
			_all.complain(_name, "a part of %s needs \"at\" and \"size\", three numbers each" % name)
			return {}
		var q: Dictionary = p.duplicate(true)
		var big := Vector3(maxf(roundf(p.size[0]), 1), maxf(roundf(p.size[1]), 1), maxf(roundf(p.size[2]), 1))
		q.size = [big.x, big.y, big.z]
		q.at = [roundf(p.at[0]) + (big.x - 1.0) * 0.5, roundf(p.at[1] - lowest), roundf(p.at[2]) + (big.z - 1.0) * 0.5]
		mine.append(q)
	parts = mine
	var six := []
	for c: Variant in colors:
		six.append(c.to_html(false) if c is Color else (str(c) if Color.html_is_valid(str(c)) else "c4523f"))
	while six.size() < 6:
		six.append(six[six.size() % maxi(colors.size(), 1)] if not six.is_empty() else "c4523f")
	var recipe := {"name": name, "parts": parts, "colors": six.slice(0, 6)}
	if loose_one:
		recipe.loose = true
	var problem := World.design_of(recipe).problem
	if problem != "":
		_all.complain(_name, "%s %s" % [name, problem])
		return {}
	return recipe


func _add_part(node: Node3D, its_size: Vector3) -> int:
	if _parts.size() >= MOST_PARTS:
		node.free()
		return 0
	_count += 1
	node.set_meta("size", its_size)
	_all.add_child(node)
	if node is Node3D:
		node.position = me()
	var id := _next
	_next -= 1
	_parts[id] = node
	return id


func _set_pose() -> void:
	if _mind:
		var leg := _mind.cat.leg
		_mind.cat.pose = {"sit": Vector4(_lift, 0, 0.32, 0.12), "lie": Vector4(_lift, 0, 0, leg - 0.2), "crouch": Vector4(_lift, 0, 0, 0.28), "lean": Vector4(_lift, 0.22, 0, 0),
				"stretch": Vector4(_lift, 0, -0.3, 0.1), "curl": Vector4(_lift, 0, 0, leg - 0.2)}.get(_pose_now, Vector4(_lift, 0, 0, 0))


func _put_back(id: int) -> void:
	var node: Node3D = _held[id]
	var home: Dictionary = _homes[id]
	_held.erase(id)
	_homes.erase(id)
	var item := _world.by_id(id)
	if item.is_empty() or not is_instance_valid(node):
		return
	var spot: Vector2 = home.at
	var size_now := World.size_of(item)
	var up_there := _world.stacks.still_goes(item, home) # on top of something
	if home.has("way"): # on one of his
		var there := _world.riders.place_on(spot, home.up)
		up_there = not there.is_empty() and _world.riders.can_stand(item, spot, int(home.turn), there.up)
	if not up_there and (not (_world.ground.is_bare(Rect2(spot - size_now * 0.5, size_now)) if _who == "you" else _world.ground.is_free(Rect2(spot - size_now * 0.5, size_now), Ground.GAP - 0.4)) or _is_somebody_at(spot, size_now)):
		spot = _world.ground.find_plot(size_now, spot, _world.walkers(), _world.rng)
		if not spot.is_finite():
			spot = home.at
	for child in node.get_children():
		if child is Solid:
			child.visible = true
			for shape_of_it in child.find_children("*", "CollisionShape3D", true, false):
				shape_of_it.disabled = false
	for body in node.find_children("*", "StaticBody3D", true, false):
		body.collision_layer = 1
	item.erase("lifted")
	node.position.y = item.get("podium", 0.0)
	_world.put_down(item, node, home if up_there else {"at": spot, "turn": home.turn, "part": home.part})


func _is_somebody_at(spot: Vector2, size_now: Vector2) -> bool:
	return _world.walkers().any(func(p: Vector2) -> bool: return Rect2(spot - size_now * 0.5, size_now).grow(0.5).has_point(p))


## Everything goes back to where it was.
func _tidy_up() -> void:
	_leave()
	for id: int in _held.keys():
		var stands: Node3D = _held[id]
		if _who == "you" and is_instance_valid(stands) and Vector2(stands.position.x, stands.position.z).distance_to(_homes[id].at) > 1.0 and absf(stands.position.y - floor_at(stands.position)) < 0.4:
			_homes[id].turn = posmod(roundi(stands.rotation.y / (PI * 0.5)), 4) # you parked it there
			_parks(id, stands.position)
		_put_back(id)
	for node: Node3D in _parts.values():
		if is_instance_valid(node):
			node.queue_free()
	_parts.clear()
	var free := _world.ground.nearest_free(Vector2(_body.position.x, _body.position.z))
	if _mind:
		_mind.cat.pose = Vector4.ZERO
		_mind.cat.typing = 0.0
		if not _world.ground.is_walkable(Vector2(_body.position.x, _body.position.z)):
			_body.position = Vector3(free.x, 0, free.y)
	else:
		_body.carried = false
		_carried = false
		if _body.position.y < 1.0 and not _world.ground.is_walkable(Vector2(_body.position.x, _body.position.z)):
			_body.position = Vector3(free.x, 0, free.y)
