class_name Play
extends Node3D
## Experiments with real physics. The cat wonders "what if...?", guesses, tries it, and
## compares. What it learns is kept, so it is curious about what it can't predict yet and
## bored by what it can.
##
## -Z points away from the cat, which stands at the origin.

## Each experiment has one thing the cat can change, from least to most.
const KINDS := {
	"tower": [3, 4, 5, 6, 8],               # how many blocks high, then a push
	"dominoes": [0.17, 0.29, 0.41, 0.53, 0.66], # how far apart
	"roll": [0.25, 0.5, 0.8, 1.1, 1.45],    # how high the ramp is, toward some pins
	"drop": [0.1, 0.6, 2.0, 6.0, 18.0],     # how heavy the ball is, onto a pile
	"drift": [1.0, 0.45, 0.18, 0.05, -0.03], # how strong gravity is, for a pushed tower
}
## The same with something it made itself: small copies of it, as solid as it is. The kind is "thing:" and its name.
## {"asks", "yes", "no"}: the question, and what happened if it did or didn't.
const TESTS := [
	{"asks": "Does %a fall over if I push it?", "yes": "%t falls over", "no": "%t stays standing"},
	{"asks": "Would %a go down a ramp by itself?", "yes": "%t goes all the way down", "no": "%t stays on the ramp"},
	{"asks": "If I drop %a, does it land on its feet?", "yes": "%t lands on its side", "no": "%t lands on its feet"},
	{"asks": "Can %s stand on each other?", "yes": "%s don't stay on each other", "no": "%s can stand on each other"},
	{"asks": "Where does %a go if nothing weighs anything?", "yes": "%t floats away", "no": "%t stays where it is"},
]
const THING := "thing:"
const STEPS := 5
const LAYER := 8
const LONGEST := 9.0 # seconds to watch

class Toy extends RigidBody3D:
	var look := SoftThing.new()
	var place := Transform3D.IDENTITY # where it belongs in the setup
	var target := true                # counts toward the outcome
	var from := Transform3D.IDENTITY
	var travel := -1.0                # 0 to 1 while the cat is moving it

	var full := 1.0                   # how big it looks

	## A small copy of something that's made of cubes.
	static func copy_of(recipe: Dictionary, tall: float) -> Toy:
		var design := World.design_of(recipe)
		var toy := Toy.new(false, Vector3.ZERO, [], 0.0)
		var by := tall / (maxi(design.size.y, maxi(design.size.x, design.size.z)) * Design.CUBE)
		toy.look.free()
		var piece := VoxelPiece.new(design, Design.colors_of(recipe), recipe.name.hash())
		piece.placed = design.order.size()
		piece._body.collision_layer = 0
		piece._body.collision_mask = 0
		piece.scale = Vector3.ONE * by
		var middle := design.size.y * Design.CUBE * 0.5 * by
		piece.position.y = -middle
		toy.look = piece
		toy.full = by
		toy.add_child(piece)
		for box: AABB in VoxelPiece.boxes_of(design, design.order.size()):
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			shape.shape.size = box.size * by
			shape.position = box.get_center() * by - Vector3(0, middle, 0)
			toy.add_child(shape)
		return toy

	func _init(ball: bool, size: Vector3, paint: Array, seed_: float) -> void:
		collision_layer = LAYER
		collision_mask = 1 | 2 | 4 | LAYER # the player and the cat can bump into them
		linear_damp = 0.15
		angular_damp = 0.8 if ball else 0.3
		physics_material_override = PhysicsMaterial.new()
		physics_material_override.friction = 0.7
		physics_material_override.bounce = 0.12
		if size == Vector3.ZERO:
			return
		var shape := CollisionShape3D.new()
		shape.shape = SphereShape3D.new() if ball else BoxShape3D.new()
		if ball:
			shape.shape.radius = size.x * 0.5
		else:
			shape.shape.size = size
		add_child(shape)
		look._seed = seed_
		look._box(look, Vector3.ZERO, size, 2.0 if ball else 16.0, paint)
		add_child(look)


## No physics or pictures, for fast automatic checks.
var pretend := false
var kind := ""
var step := 0
var stuff := {} # what that is made of, if that's known
var thing := {} # the recipe of what it tries this with, if it made that itself
var toys: Array[Toy] = []

var _rng: RandomNumberGenerator
var _queue: Array[Toy] = []
var _dropping := 0.0
var _watching := -1.0
var _settled := false
var _gravity := 1.0
var _packing := false
var _pusher: Toy
var _families: Array = []


func setup(rng: RandomNumberGenerator, the_kind: String, recipe := {}) -> void:
	_rng = rng
	kind = the_kind
	thing = recipe
	var names := SoftThing.FAMILIES.keys()
	for i in 2:
		_families.append(names[rng.randi() % names.size()])
	if pretend:
		return
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = LAYER
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	add_child(floor_body)


# --- What the cat knows --------------------------------------------------------------------

static func is_kind(which: String) -> bool:
	return KINDS.has(which) or which.begins_with(THING)


static func is_a_thing(which: String) -> bool:
	return which.begins_with(THING)


## known: {kind: [[expected outcome, times tried, last surprise] for each step]}
static func expected(known: Dictionary, which: String, at: int) -> float:
	var rows: Array = known.get(which, [])
	var guess := 0.5
	var nearest := 99
	for i in rows.size(): # if it hasn't tried this, it goes by the closest thing it has
		if rows[i][1] > 0 and absi(i - at) < nearest:
			nearest = absi(i - at)
			guess = rows[i][0]
	return guess


## Returns how surprising the outcome was, 0 to 1.
static func learn(known: Dictionary, which: String, at: int, outcome: float) -> float:
	if not known.has(which) or known[which].size() != STEPS:
		known[which] = []
		for i in STEPS:
			known[which].append([0.5, 0, 0.0])
	var guess := expected(known, which, at)
	var row: Array = known[which][at]
	row[1] = int(row[1]) + 1
	row[0] = lerpf(guess, outcome, maxf(1.0 / row[1], 0.3))
	row[2] = absf(outcome - guess)
	return row[2]


static func curiosity(known: Dictionary, which: String, at: int) -> float:
	var rows: Array = known.get(which, [])
	if rows.size() != STEPS:
		return 1.0
	return 1.0 / (1.0 + rows[at][1]) + rows[at][2] * 0.8


## The most interesting thing to try, with some whim in it.
static func most_curious(known: Dictionary, rng: RandomNumberGenerator, not_kind := "", only_kind := "", things: Array = []) -> Array:
	var best := []
	var most := -1.0
	var kinds := KINDS.keys() + things
	if only_kind != "" and not kinds.has(only_kind):
		kinds.append(only_kind)
	for which: String in kinds:
		if which == not_kind or (only_kind != "" and which != only_kind):
			continue
		for i in STEPS:
			var c := curiosity(known, which, i) + rng.randf() * 0.5
			if c > most:
				most = c
				best = [which, i]
	return best


static func _about(which: String, text: String) -> String:
	var name := which.trim_prefix(THING)
	return text.replace("%a", Cards.a(name)).replace("%t", Cards.the(name)).replace("%s", Vision.several(name))


static func question(which: String, at: int) -> String:
	if is_a_thing(which):
		return Senses._first(_about(which, TESTS[at].asks))
	var amount: float = KINDS[which][at]
	match which:
		"tower": return "Would a tower of %d fall if I pushed it?" % int(amount)
		"dominoes": return "Do they still reach each other if they stand %s?" % ("further apart" if at > 2 else "closer together")
		"roll": return "What if the ramp were %s?" % ("higher" if at > 2 else "lower")
		"drop": return "What if the ball were %s?" % ("much heavier" if at > 2 else "lighter")
	return "What if nothing weighed anything?" if at == STEPS - 1 else "What if things were %s?" % ("lighter" if at > 1 else "heavier")


static func describe(which: String, at: int, result: float) -> String:
	if is_a_thing(which):
		return _about(which, TESTS[at].yes if result > 0.45 else TESTS[at].no)
	if which == "drift":
		return "it floated away" if result > 0.8 else ("it fell slowly" if result > 0.3 else "it fell like always")
	return "everything came down" if result > 0.8 else ("half of it fell" if result > 0.3 else ("only a little fell" if result > 0.05 else "nothing fell"))


# --- Setting up ----------------------------------------------------------------------------

## Puts the toys in place for this step, fetching or putting away toys as needed.
func arrange(at: int) -> void:
	step = at
	_watching = -1.0
	if pretend:
		return
	var plan := _plan()
	if is_a_thing(kind):
		# Every one of these is another setup.
		for i in range(toys.size() - 1, -1, -1):
			if i >= plan.size() or plan[i].has("copy") != (toys[i].look is VoxelPiece):
				toys.pop_at(i).queue_free()
	while toys.size() > plan.size():
		var extra: Toy = toys.pop_back()
		extra.queue_free()
	for i in plan.size():
		var p: Dictionary = plan[i]
		if i >= toys.size():
			var paint := SoftThing.auto_paint(_rng, _families[i % 2], i, 3)
			var toy := Toy.copy_of(thing, p.copy) if p.has("copy") else Toy.new(p.get("ball", false), p.size, paint, i * 2.0)
			# New toys tumble into a heap beside the cat first.
			toy.position = Vector3(1.9 + _rng.randf_range(-0.3, 0.3), 0.6 + i * 0.35, -0.6 + _rng.randf_range(-0.3, 0.3))
			toys.append(toy)
			add_child(toy)
			_dropping = 1.6
		toys[i].place = p.at
		toys[i].target = p.get("target", true)
		toys[i].mass = p.get("mass", 1.0)
		if p.has("copy") and not stuff.is_empty():
			Stuff.give(toys[i], stuff, 0.09)
	_gravity = KINDS.drift[at] if kind == "drift" else (-0.02 if is_a_thing(kind) and at == 4 else 1.0)
	for toy in toys:
		toy.gravity_scale = 1.0 if stuff.is_empty() or not toy.look is VoxelPiece else toy.gravity_scale
		_queue.append(toy)


func _plan() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if is_a_thing(kind):
		return _plan_thing()
	var amount: float = KINDS[kind][step]
	match kind:
		"tower", "drift":
			var side := 0.36
			for i in (5 if kind == "drift" else int(amount)):
				var at := Vector3(_rng.randf_range(-0.015, 0.015), side * (i + 0.5), -1.25 + _rng.randf_range(-0.015, 0.015))
				out.append({"size": Vector3.ONE * side, "at": Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12)), at)})
		"dominoes":
			var at := Vector3(0, 0.3, -1.2)
			var turn := 0.0
			for i in 8:
				out.append({"size": Vector3(0.32, 0.6, 0.1), "at": Transform3D(Basis(Vector3.UP, turn), at)})
				turn += 0.07
				at += Vector3(0, 0, -amount - 0.05).rotated(Vector3.UP, turn)
		"roll":
			var run := 1.7
			var tilt := asin(amount / 2.1)
			var middle := Vector3(0, amount * 0.5 + 0.02, -1.1 - run * 0.5)
			out.append({"size": Vector3(0.7, 0.08, 2.1), "at": Transform3D(Basis(Vector3.RIGHT, -tilt), middle), "target": false, "fixed": true})
			var top := middle + Basis(Vector3.RIGHT, -tilt) * Vector3(0, 0.23, 0.85)
			out.append({"ball": true, "size": Vector3.ONE * 0.44, "at": Transform3D(Basis.IDENTITY, top + Vector3(0, 0.04, 0)), "target": false, "mass": 4.0})
			for row in 3:
				for k in row + 1:
					out.append({"size": Vector3(0.15, 0.5, 0.15), "mass": 0.3,
							"at": Transform3D(Basis.IDENTITY, Vector3((k - row * 0.5) * 0.3, 0.25, -3.5 - row * 0.26))})
		"drop":
			for row in 3:
				for k in 3 - row:
					out.append({"size": Vector3(0.42, 0.32, 0.32), "mass": 0.3, "at": Transform3D(Basis.IDENTITY, Vector3((k - (2 - row) * 0.5) * 0.45, 0.16 + row * 0.32, -1.7))})
			out.append({"ball": true, "size": Vector3.ONE * 0.44, "at": Transform3D(Basis.IDENTITY, Vector3(0.16, 3.0, -1.7)), "target": false, "mass": amount})
	return out


## Toys: one, or three on each other. On the ramp and in the air, the last one is held until the cat lets go.
func _plan_thing() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var size := Vector3(World.design_of(thing).size)
	var tall := size.y / maxf(size.y, maxf(size.x, size.z))
	match step:
		1:
			var tilt := asin(0.9 / 2.1)
			var middle := Vector3(0, 0.47, -1.95)
			out.append({"size": Vector3(0.9, 0.08, 2.1), "at": Transform3D(Basis(Vector3.RIGHT, -tilt), middle), "target": false})
			var top := middle + Basis(Vector3.RIGHT, -tilt) * Vector3(0, 0.05 + tall * 0.3, 0.7)
			out.append({"copy": 0.6, "at": Transform3D(Basis(Vector3.RIGHT, -tilt), top)})
		2: out.append({"copy": 0.75, "at": Transform3D(Basis(Vector3(1, 0, 0.6).normalized(), 0.5), Vector3(0, 2.4, -1.7))})
		3:
			for i in 3:
				out.append({"copy": 0.6, "at": Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2)), Vector3(0, 0.6 * tall * (i + 0.5) + i * 0.01, -1.4))})
		_: out.append({"copy": 0.85, "at": Transform3D(Basis.IDENTITY, Vector3(0, 0.425 * tall, -1.4))})
	return out


func is_arranged() -> bool:
	return _queue.is_empty()


func tick(delta: float) -> void:
	if pretend:
		return
	if _dropping > 0.0:
		_dropping -= delta
		return
	if _queue.is_empty():
		return
	var toy := _queue[0]
	if toy.travel < 0.0:
		toy.freeze = true
		toy.from = toy.transform
		toy.travel = 0.0
	toy.travel = minf(toy.travel + delta / 0.8, 1.0)
	var t := smoothstep(0.0, 1.0, toy.travel)
	var lift := Vector3(0, sin(t * PI) * 0.6, 0)
	toy.transform = Transform3D(Basis(toy.from.basis.get_rotation_quaternion().slerp(toy.place.basis.get_rotation_quaternion(), t)),
			toy.from.origin.lerp(toy.place.origin, t) + lift)
	if _packing:
		toy.look.scale = Vector3.ONE * maxf(1.0 - t, 0.02) * toy.full
	if toy.travel >= 1.0:
		toy.travel = -1.0
		_queue.pop_front()
		if _packing:
			toy.visible = false


## Where the cat should be looking while it sets up. INF if nothing is moving.
func busy_spot() -> Vector3:
	return _queue[0].global_position if not _queue.is_empty() and _dropping <= 0.0 else Vector3.INF


func middle() -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for toy in toys:
		if toy.target:
			sum += toy.global_position
			count += 1
	return sum / count if count > 0 else global_transform * Vector3(0, 0.6, -1.3)


# --- Trying it -----------------------------------------------------------------------------

## Lets the toys stand on their own. Anything the cat holds stays held until poke().
func let_go() -> void:
	for toy in toys:
		if not _is_held(toy):
			toy.freeze = false
			toy.gravity_scale = 1.0


func _is_held(toy: Toy) -> bool:
	if is_a_thing(kind):
		return step == 1 or (step in [2, 3] and toy == toys[-1])
	return (kind == "roll" and toys.find(toy) < 2) or (kind == "drop" and toy == toys[-1])


## The push that starts it.
func poke() -> void:
	_watching = 0.0
	_settled = false
	if pretend:
		return
	var away := -global_basis.z
	match "thing" if is_a_thing(kind) else kind:
		"thing":
			toys[-1].freeze = false
			for toy in toys:
				toy.gravity_scale = _gravity
				toy.sleeping = false
			if step == 0 or step == 4:
				toys[0].apply_impulse(away * _rng.randf_range(1.5, 2.4), Vector3(0, 0.22, 0))
			elif step == 1:
				toys[1].apply_impulse(away * 0.4)
			elif step == 2:
				toys[0].apply_torque_impulse(Vector3(_rng.randf_range(-0.1, 0.1), 0, _rng.randf_range(-0.1, 0.1)))
		"tower", "drift":
			for toy in toys:
				toy.gravity_scale = _gravity
				toy.sleeping = false
			var toy := toys[mini(toys.size() / 2, 3)] # as high as a paw reaches
			toy.apply_impulse(away * _rng.randf_range(3.4, 5.5) + global_basis.x * _rng.randf_range(-0.5, 0.5), Vector3(0, 0.1, 0))
		"dominoes":
			toys[0].apply_impulse(away * 0.9, Vector3(0, 0.25, 0))
		"roll":
			toys[1].freeze = false
			toys[1].apply_impulse(away * 1.6)
		"drop":
			toys[-1].freeze = false


func _physics_process(delta: float) -> void:
	if _watching < 0.0:
		return
	_watching += delta
	var fastest := 0.0
	for toy in toys:
		if not toy.freeze:
			fastest = maxf(fastest, maxf(toy.linear_velocity.length(), toy.angular_velocity.length() * 0.3))
	if (_watching > 1.6 and fastest < 0.06) or _watching > LONGEST:
		_settled = true


func has_settled() -> bool:
	return _settled or pretend


## 0: nothing happened. 1: everything went everywhere.
func outcome() -> float:
	if pretend:
		return clampf([0.3, 0.5, 0.7, 0.9, 0.2][step] + _rng.randf_range(-0.2, 0.2), 0.0, 1.0)
	if is_a_thing(kind):
		var toy := toys[-1]
		var fell := toy.basis.y.y < 0.6
		var far := toy.position.distance_to(toy.place.origin)
		match step:
			0, 2: return 1.0 if fell else 0.0
			1, 4: return clampf(far / 1.5, 0.0, 1.0)
		return 1.0 if fell or far > 0.3 else 0.0
	var sum := 0.0
	var count := 0
	for toy in toys:
		if toy.target:
			count += 1
			var moved := toy.position.distance_to(toy.place.origin)
			if kind == "drift":
				sum += clampf(moved / 2.5, 0.0, 1.0)
			elif moved > 0.22 or toy.basis.y.dot(toy.place.basis.y) < 0.75:
				sum += 1.0
	return sum / maxf(count, 1.0)


## Someone else knocked it over before the cat could try.
func is_disturbed() -> bool:
	if is_a_thing(kind) and is_arranged() and _watching < 0.0 and not pretend:
		return toys.any(func(t: Toy) -> bool: return not _is_held(t) and (t.position.distance_to(t.place.origin) > 0.45 or t.basis.y.dot(t.place.basis.y) < 0.0))
	return not pretend and is_arranged() and _watching < 0.0 and outcome() > 0.05


## Puts everything away. Free this node once is_arranged() is true again.
func pack_up() -> void:
	_packing = true
	_watching = -1.0
	_queue.clear()
	for toy in toys:
		toy.travel = -1.0
		toy.place = Transform3D(Basis.IDENTITY, Vector3(1.9, 0.2, -0.6))
		_queue.append(toy)
