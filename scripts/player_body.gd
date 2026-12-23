class_name PlayerBody
extends Node3D
## Your own body. You see your legs when you look down, your arms when they do something, and all of it in the floor.
## Plain and simple: tan arms, a light shirt, blue pants, black shoes. The creator can make something else of it.
##
## Whoever needs a hand asks for it with reach(), every frame. Left alone, the arms hang down and swing.

const LOOK := {"arms": "d4a578", "shirt": "e2d8c4", "pants": "3a63b2", "shoes": "17161d"}
const PLACES := ["hand", "foot", "head", "back"]
const MOST := 40
const BONE := 0.3             # half an arm, in metres
const EYES := 1.5

var speed := 0.0
var air := 0.0                # how far above the ground, 0 to 1
var colors := LOOK.duplicate()
var wears: Array = []         # {"where", "spot", "size", "color"}: whatever else you have on

var _me: Part                 # only in the floor: you never see your own head
var _low: Part
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _arms: Array[Arm] = []
var _want := [{}, {}]         # what each hand should do now
var _walk := 0.0
var _tuck := 0.0


class Part extends SoftThing:
	func shade(hex: String, rng: RandomNumberGenerator) -> Array:
		var c := Color(hex)
		var list := []
		for i in 3:
			var other := c.lightened(0.13) if i % 2 == 0 else c.darkened(0.16)
			list.append([Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)), Vector3.ONE * rng.randf_range(0.35, 0.7), other.to_html(false)])
		return [hex, list]

	func put_on(at: Node3D, wears: Array, where: String, mirrored: bool) -> void:
		for w: Dictionary in wears:
			if w.where == where:
				var spot := Vector3(w.spot[0] * (-1.0 if mirrored else 1.0), w.spot[1], w.spot[2])
				_box(at, spot, Vector3(w.size[0], w.size[1], w.size[2]), 8.0, [w.color, []])


## Two bones and a hand that finds its own way to wherever it should be.
class Arm extends Part:
	var side := 1.0
	var at := Vector3(0.3, -0.7, 0.0)     # the hand, seen from your eyes
	var turned := Quaternion.IDENTITY
	var grip := 0.0
	var hand := Transform3D.IDENTITY      # where it is now
	var _upper: Node3D
	var _lower: Node3D
	var _palm: Node3D
	var _fingers: Array[Node3D] = []

	func make(of: PlayerBody, which: float) -> void:
		side = which
		top_level = true
		grain = 0.36
		vivid = 0.85
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + int(which)
		_upper = _pivot(self, Vector3.ZERO)
		_box(_upper, Vector3(0, 0, -0.5), Vector3(0.1, 0.1, 1.08), 6.0, shade(of.colors.arms, rng))
		_box(_upper, Vector3(0, 0, -0.22), Vector3(0.145, 0.145, 0.62), 7.0, shade(of.colors.shirt, rng))
		_lower = _pivot(self, Vector3.ZERO)
		_box(_lower, Vector3(0, 0, -0.5), Vector3(0.09, 0.085, 1.1), 6.0, shade(of.colors.arms, rng))
		_palm = _pivot(self, Vector3.ZERO)
		_box(_palm, Vector3(0, 0, -0.045), Vector3(0.095, 0.042, 0.11), 7.0, shade(of.colors.arms, rng))
		for i in 4:
			var f := _pivot(_palm, Vector3(-0.036 + i * 0.024, 0.0, -0.095))
			_box(f, Vector3(0, 0, -0.034), Vector3(0.021, 0.024, 0.085 if i in [1, 2] else 0.07), 6.0, [of.colors.arms, []])
			_fingers.append(f)
		var thumb := _pivot(_palm, Vector3(-side * 0.046, 0.0, -0.03))
		thumb.rotation.y = side * 0.75
		_box(thumb, Vector3(0, 0, -0.03), Vector3(0.024, 0.026, 0.075), 6.0, [of.colors.arms, []])
		_fingers.append(thumb)
		put_on(_palm, of.wears, "hand", side < 0.0)
		bounds = AABB(Vector3.ONE * -0.1, Vector3.ONE * 0.2)

	func bend(shoulder: Vector3, to: Transform3D, out: Vector3) -> void:
		var way := to.origin - shoulder
		var far := maxf(way.length(), 0.02)
		var bone := maxf(BONE, far * 0.505) # it gets longer when it has to
		var middle := far * 0.5
		var off := (out - way / far * out.dot(way / far)).normalized() * sqrt(maxf(bone * bone - middle * middle, 0.0))
		var elbow := shoulder + way * 0.5 + off
		global_transform = Transform3D(Basis.IDENTITY, shoulder)
		_lay(_upper, Vector3.ZERO, elbow - shoulder)
		_lay(_lower, elbow - shoulder, to.origin - shoulder)
		_palm.transform = Transform3D(to.basis, way)
		hand = to
		for i in 5:
			_fingers[i].rotation.x = -grip * (1.25 if i < 4 else 0.5)
		var box := AABB(Vector3.ZERO, Vector3.ZERO).expand(elbow - shoulder).expand(way).expand(way - to.basis.z * 0.2)
		bounds = box.grow(0.11)

	func _lay(bone: Node3D, from: Vector3, to: Vector3) -> void:
		var d := to - from
		var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.BACK
		bone.transform = Transform3D(Basis.looking_at(d, up) * Basis.from_scale(Vector3(1, 1, d.length())), from)


func _ready() -> void:
	process_priority = 50 # when everybody has said where the hands should be
	build()


static func is_sound(w: Variant) -> bool:
	return w is Dictionary and PLACES.has(w.get("where")) and w.get("color") is String and w.color.is_valid_html_color() \
			and ["spot", "size"].all(func(k: String) -> bool: return w.get(k) is Array and w[k].size() == 3 and w[k].all(func(v: Variant) -> bool: return v is float and absf(v) <= 1.5)) \
			and w.size.all(func(v: float) -> bool: return v >= 0.01)


func build() -> void:
	for old in get_children():
		old.queue_free()
	_legs.clear()
	_shins.clear()
	_arms.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	_me = Part.new()
	_me.reflection_only = true
	_me._box(_me, Vector3(0, 1.03, 0.06), Vector3(0.4, 0.56, 0.23), 8.0, _me.shade(colors.shirt, rng))
	_me._box(_me, Vector3(0, 1.5, 0.05), Vector3(0.32, 0.36, 0.3), 8.0, _me.shade(colors.arms, rng))
	_me._box(_me, Vector3(0, 1.63, 0.09), Vector3(0.34, 0.16, 0.32), 8.0, ["4b3427", []])
	var head := _me._pivot(_me, Vector3(0, 1.5, 0.05))
	_me.put_on(head, wears, "head", false)
	_me.put_on(_me._pivot(_me, Vector3(0, 1.1, 0.18)), wears, "back", false)
	_me.bounds = AABB(Vector3(-0.8, 0.3, -0.7), Vector3(1.6, 1.8, 1.6))
	_me.vivid = 0.6
	add_child(_me)
	_low = Part.new()
	_low.grain = 0.5
	_low.vivid = 0.85
	for side: float in [-1.0, 1.0]:
		var leg := _low._pivot(_low, Vector3(side * 0.105, 0.8, 0.1))
		_low._box(leg, Vector3(0, -0.19, 0), Vector3(0.18, 0.46, 0.2), 8.0, _low.shade(colors.pants, rng))
		var shin := _low._pivot(leg, Vector3(0, -0.38, 0))
		_low._box(shin, Vector3(0, -0.16, 0), Vector3(0.155, 0.38, 0.17), 8.0, _low.shade(colors.pants, rng))
		_low._box(shin, Vector3(0, -0.355, -0.065), Vector3(0.15, 0.13, 0.31), 5.0, _low.shade(colors.shoes, rng))
		_low._box(shin, Vector3(0, -0.41, -0.065), Vector3(0.16, 0.03, 0.325), 9.0, [Color(colors.shoes).lightened(0.35).to_html(false), []])
		_low.put_on(_low._pivot(shin, Vector3(0, -0.37, -0.065)), wears, "foot", side < 0.0)
		_legs.append(leg)
		_shins.append(shin)
	_low._box(_low, Vector3(0, 0.85, 0.1), Vector3(0.37, 0.2, 0.22), 8.0, _low.shade(colors.pants, rng))
	_low.bounds = AABB(Vector3(-0.3, -0.02, -0.5), Vector3(0.6, 1.0, 1.1))
	add_child(_low)
	for side: float in [-1.0, 1.0]:
		var arm := Arm.new()
		arm.make(self, side)
		add_child(arm)
		_arms.append(arm)


## This hand (0 left, 1 right) should be there, for this frame. turned: fingers to -Z, the back of the hand up.
## grip: 0 is flat, 1 is a fist.
func reach(which: int, at: Vector3, turned: Basis, grip := 0.2, quick := 13.0) -> void:
	_want[which] = {"at": at, "turned": turned.orthonormalized().get_rotation_quaternion(), "grip": grip, "quick": quick}


func hand(which: int) -> Transform3D:
	return _arms[which].hand


func _process(delta: float) -> void:
	_walk = fmod(_walk + speed * delta * PI / (get_parent() as Player).stride(), TAU)
	_tuck = lerpf(_tuck, 1.0 if air > 0.05 else 0.0, 1.0 - exp(-9.0 * delta))
	var swing := sin(_walk) * (0.5 if speed < 4.0 else 0.8) * clampf(speed / 2.0, 0.0, 1.0) * (1.0 - _tuck)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = swing * side + _tuck * (0.75 if i == 0 else 0.35)
		_shins[i].rotation.x = -maxf(cos(_walk) * side, 0.0) * 0.8 * clampf(speed / 3.0, 0.0, 1.0) * (1.0 - _tuck) - _tuck * (1.1 if i == 0 else 0.7)
	if not is_visible_in_tree():
		_want = [{}, {}]
		return
	var eyes: Transform3D = (get_parent() as Player).camera.global_transform
	for i in 2:
		var arm := _arms[i]
		var side := arm.side
		var shoulder := global_transform * Vector3(side * 0.25, 1.24, 0.09)
		var w: Dictionary = _want[i]
		_want[i] = {}
		if w.is_empty():
			var s := swing * side
			var hangs := global_transform * Vector3(side * 0.31, 0.7 + absf(s) * 0.05, 0.06 - s * 0.35)
			var turned := (global_basis * Basis.from_euler(Vector3(-1.35 + s * 0.5, 0, side * 1.3))).orthonormalized()
			var fast := smoothstep(4.0, 5.4, speed) * (1.0 - _tuck)
			if fast > 0.0: # running, they come up in front of you
				hangs = hangs.lerp(eyes * Vector3(side * 0.3, -0.33 + s * 0.09, -0.4 - s * 0.16), fast)
				turned = Basis(turned.get_rotation_quaternion().slerp((eyes.basis * Basis.from_euler(Vector3(0.5, side * 0.35, side * 1.2))).orthonormalized().get_rotation_quaternion(), fast))
			w = {"at": hangs, "turned": turned.get_rotation_quaternion(), "grip": 0.25 + 0.6 * fast, "quick": 16.0}
		var near := 1.0 - exp(-w.quick * delta)
		var back := eyes.affine_inverse()
		arm.at = arm.at.lerp(back * (w.at as Vector3), near)
		arm.turned = arm.turned.slerp((back.basis * Basis(w.turned as Quaternion)).orthonormalized().get_rotation_quaternion(), near)
		arm.grip = lerpf(arm.grip, w.grip, near)
		arm.bend(shoulder, Transform3D(eyes.basis.orthonormalized() * Basis(arm.turned), eyes * arm.at), global_basis * Vector3(side * 0.55, -0.7, 0.45))
