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
const STEPS := 5
const LAYER := 8
const LONGEST := 9.0 # seconds to watch

class Toy extends RigidBody3D:
	var look := SoftThing.new()
	var place := Transform3D.IDENTITY # where it belongs in the setup
	var target := true                # counts toward the outcome
	var from := Transform3D.IDENTITY
	var travel := -1.0                # 0 to 1 while the cat is moving it

	func _init(ball: bool, size: Vector3, paint: Array, seed_: float) -> void:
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
		collision_layer = LAYER
		collision_mask = 1 | 2 | 4 | LAYER # the player and the cat can bump into them
		linear_damp = 0.15
		angular_damp = 0.8 if ball else 0.3
		physics_material_override = PhysicsMaterial.new()
		physics_material_override.friction = 0.7
		physics_material_override.bounce = 0.12


## No physics or pictures, for fast automatic checks.
var pretend := false
var kind := ""
var step := 0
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


func setup(rng: RandomNumberGenerator, the_kind: String) -> void:
	_rng = rng
	kind = the_kind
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
static func most_curious(known: Dictionary, rng: RandomNumberGenerator, not_kind := "", only_kind := "") -> Array:
	var best := []
	var most := -1.0
	for which: String in KINDS:
		if which == not_kind or (only_kind != "" and which != only_kind):
			continue
		for i in STEPS:
			var c := curiosity(known, which, i) + rng.randf() * 0.5
			if c > most:
				most = c
				best = [which, i]
	return best


static func question(which: String, at: int) -> String:
	var amount: float = KINDS[which][at]
	match which:
		"tower": return "Would a tower of %d fall if I pushed it?" % int(amount)
		"dominoes": return "Do they still reach each other if they stand %s?" % ("further apart" if at > 2 else "closer together")
		"roll": return "What if the ramp were %s?" % ("higher" if at > 2 else "lower")
		"drop": return "What if the ball were %s?" % ("much heavier" if at > 2 else "lighter")
	return "What if nothing weighed anything?" if at == STEPS - 1 else "What if things were %s?" % ("lighter" if at > 1 else "heavier")


static func describe(which: String, result: float) -> String:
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
	while toys.size() > plan.size():
		var extra: Toy = toys.pop_back()
		extra.queue_free()
	for i in plan.size():
		var p: Dictionary = plan[i]
		if i >= toys.size():
			var paint := SoftThing.auto_paint(_rng, _families[i % 2], i, 3)
			var toy := Toy.new(p.get("ball", false), p.size, paint, i * 2.0)
			# New toys tumble into a heap beside the cat first.
			toy.position = Vector3(1.9 + _rng.randf_range(-0.3, 0.3), 0.6 + i * 0.35, -0.6 + _rng.randf_range(-0.3, 0.3))
			toys.append(toy)
			add_child(toy)
			_dropping = 1.6
		toys[i].place = p.at
		toys[i].target = p.get("target", true)
		toys[i].mass = p.get("mass", 1.0)
	_gravity = KINDS.drift[at] if kind == "drift" else 1.0
	for toy in toys:
		toy.gravity_scale = 1.0
		_queue.append(toy)


func _plan() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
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
		toy.look.scale = Vector3.ONE * maxf(1.0 - t, 0.02)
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
			toy.gravity_scale = _gravity if kind != "drift" else 1.0


func _is_held(toy: Toy) -> bool:
	return (kind == "roll" and toys.find(toy) < 2) or (kind == "drop" and toy == toys[-1])


## The push that starts it.
func poke() -> void:
	_watching = 0.0
	_settled = false
	if pretend:
		return
	var away := -global_basis.z
	match kind:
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
