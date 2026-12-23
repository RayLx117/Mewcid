class_name Raccoon
extends MewCat
## The raccoon: as colorful as the cat wherever a real one is gray, and black where a real one is
## black. Lower and rounder, with a waddle, a big ringed tail, and paws that are never still.
## It moves and shows its moods the same way the cat does, see cat.gd.

const BLACK := "0a0a10"
const MASK := "211f2b" # a touch lighter than his eyes, so they still show
const DARK := [BLACK, []]
const HAT := ["f6c02e", [[Vector3(0.0, 0.9, 0.0), Vector3(0.24, 0.8, 1.3), "fff0a8"]]]

const FACE_PAINT := ["8ed6cf", [
	[Vector3(0.62, 0.35, 0.0), Vector3(0.44, 0.9, 1.2), "6a9ad8"],
	[Vector3(-0.7, 0.35, 0.0), Vector3(0.38, 0.9, 1.2), "d8a0d6"],
	[Vector3(-0.2, 0.85, 0.0), Vector3(0.36, 0.34, 1.2), "e0d07c"],
	[Vector3(0.75, 0.9, 0.0), Vector3(0.36, 0.26, 1.2), "a47fd0"],
	[Vector3(1.0, -0.2, 0.3), Vector3(0.2, 0.7, 0.7), "5cb8b4"],
	[Vector3(-1.0, -0.2, 0.3), Vector3(0.2, 0.7, 0.7), "da6e8c"],
	# Under his chin, which the floor shows.
	[Vector3(0.0, -0.95, 0.0), Vector3(1.2, 0.3, 1.2), "e2946a"],
	[Vector3(0.65, -0.95, -0.55), Vector3(0.45, 0.32, 0.5), "7fd0dc"],
	[Vector3(-0.7, -0.95, 0.35), Vector3(0.4, 0.32, 0.5), "b4da84"],
	[Vector3(0.45, -0.95, 0.6), Vector3(0.45, 0.32, 0.4), "c874c8"],
	[Vector3(-0.6, -0.95, -0.75), Vector3(0.4, 0.32, 0.3), "e6dc8c"],
	# Light over the mask, which makes the black look blacker.
	[Vector3(0.52, 0.52, -1.0), Vector3(0.42, 0.13, 0.5), "b8f0e0"],
	[Vector3(-0.52, 0.52, -1.0), Vector3(0.42, 0.13, 0.5), "f6bcd8"],
	# The mask: around each eye, sagging outward like bags, and a stripe down the nose.
	[Vector3(0.52, 0.02, -1.0), Vector3(0.38, 0.4, 0.6), MASK],
	[Vector3(-0.52, 0.02, -1.0), Vector3(0.38, 0.4, 0.6), MASK],
	[Vector3(0.78, -0.26, -1.0), Vector3(0.24, 0.36, 0.85), MASK],
	[Vector3(-0.78, -0.26, -1.0), Vector3(0.24, 0.36, 0.85), MASK],
	[Vector3(0.0, 0.35, -1.0), Vector3(0.09, 0.6, 0.4), MASK],
]]
const SNOUT_PAINT := ["a6e4d0", [
	[Vector3(0.7, 0.3, 0.0), Vector3(0.45, 0.8, 1.2), "8cc4ee"],
	[Vector3(-0.7, 0.2, 0.0), Vector3(0.45, 0.9, 1.2), "f2b0cc"],
	[Vector3(-0.2, -0.8, -0.3), Vector3(0.5, 0.5, 0.7), "f0dc8e"],
	[Vector3(0.6, -0.8, 0.3), Vector3(0.45, 0.5, 0.7), "c79ae2"],
	[Vector3(0.0, 0.9, 0.3), Vector3(0.28, 0.4, 0.8), BLACK],
]]
const CHEEK_RIGHT_PAINT := ["9fe0c8", [
	[Vector3(0.0, 0.6, 0.0), Vector3(1.2, 0.5, 1.2), "7fbcea"],
	[Vector3(0.0, -0.7, 0.4), Vector3(1.2, 0.5, 0.8), "bb93e0"],
]]
const CHEEK_LEFT_PAINT := ["f0a8c8", [
	[Vector3(0.0, 0.6, 0.0), Vector3(1.2, 0.5, 1.2), "eecf82"],
	[Vector3(0.0, -0.7, 0.4), Vector3(1.2, 0.5, 0.8), "ea8f74"],
]]
const EAR_RIGHT := ["8fb8ee", [
	[Vector3(-0.7, -0.2, 0.0), Vector3(0.6, 0.8, 1.2), "8fe0cc"],
	[Vector3(0.2, 0.9, 0.0), Vector3(0.7, 0.45, 1.2), "b794e4"],
]]
const EAR_LEFT := ["f0a4cc", [
	[Vector3(0.7, -0.2, 0.0), Vector3(0.6, 0.8, 1.2), "f0d684"],
	[Vector3(-0.2, 0.9, 0.0), Vector3(0.7, 0.45, 1.2), "ee9274"],
]]
const BACK_PAINT := ["9fd8b0", [
	[Vector3(0.0, 0.8, -0.2), Vector3(0.7, 0.4, 0.5), "7fb4e4"],
	[Vector3(0.7, 0.2, -0.6), Vector3(0.5, 0.7, 0.4), "5f86d0"],
	[Vector3(-0.7, 0.2, -0.6), Vector3(0.5, 0.7, 0.4), "c874c8"],
	[Vector3(0.0, 0.75, 0.55), Vector3(1.2, 0.5, 0.35), "b088d8"],
	[Vector3(0.9, -0.1, 0.2), Vector3(0.4, 0.6, 0.35), "6fcfd2"],
	[Vector3(-0.9, -0.1, 0.2), Vector3(0.4, 0.6, 0.35), "e6d488"],
	[Vector3(0.8, 0.0, 0.85), Vector3(0.5, 0.7, 0.3), "a8d47c"],
	[Vector3(-0.8, 0.0, 0.85), Vector3(0.5, 0.7, 0.3), "e08a62"],
	# His belly, in the floor.
	[Vector3(0.0, -0.8, 0.0), Vector3(1.2, 0.35, 1.2), "e8a8c4"],
	[Vector3(-0.5, -0.85, -0.3), Vector3(0.6, 0.35, 0.3), "8fdcd4"],
	[Vector3(0.6, -0.85, 0.15), Vector3(0.5, 0.35, 0.3), "ecc87e"],
	[Vector3(-0.3, -0.85, 0.65), Vector3(0.6, 0.35, 0.3), "a58ce0"],
	# His chest.
	[Vector3(0.3, 0.1, -1.0), Vector3(0.5, 0.5, 0.2), "a6e4d0"],
	[Vector3(-0.35, -0.3, -1.0), Vector3(0.45, 0.6, 0.2), "f2c08c"],
]]
## Each stripe of his tail: what's underneath, then a patch on every side.
const TAIL_COLORS: Array[Array] = [
	["b088d8", "7fc8e8", "ec94c0", "8fdcb0"], ["86d0dc", "a8dc80", "8a9ce8", "f0d684"],
	["f0d684", "ee9c70", "a4e0a8", "f0a0c8"], ["ec94a8", "c48ce4", "f2c878", "88cce8"],
]
const LEG_COLORS: Array[Array] = [["e6d488", "f0a07c"], ["6f9ada", "8fdcd4"], ["dc8a68", "e8a0cc"], ["8fd6b4", "9c8ce0"]]

const THICK: Array[float] = [0.27, 0.32, 0.36, 0.38, 0.38, 0.36, 0.32, 0.24]
const LONG := 0.17

## 0 to 1: sits up and rubs its paws together, the way raccoons do.
var rub := 0.0
## 0 to 1: nose to the ground, sniffing.
var sniff := 0.0
## On his head while he builds.
var hat := false
var _hat: Node3D
var _rub := 0.0
var _sniff := 0.0


func _init() -> void:
	leg = 0.46
	apart = 0.2
	neck = Vector3(0, 0.84, -0.56)
	waddle = 0.085
	stride_rate = 6.6
	jump = 1.75 # he bounds: all fours nearly together, back round, bottom up
	one_two = 0.25
	hump = 0.2
	tail_back = -0.5
	eye_size = Vector2(0.2, 0.2)
	eye_dark = 1.4 # all black, except for one tiny sparkle
	eye_sparkle = 0.045


func _ready() -> void:
	super()
	bounds = AABB(Vector3(-0.8, 0.0, -1.3), Vector3(1.6, 2.2, 3.2))


func _process(delta: float) -> void:
	_hat.visible = hat
	_rub = lerpf(_rub, rub, 1.0 - exp(-4.0 * delta * pace))
	_sniff = lerpf(_sniff, sniff, 1.0 - exp(-4.0 * delta * pace))
	var typed := typing
	typing = maxf(typing, rub) # both are done sitting up
	super(delta)
	typing = typed
	if _rub > 0.01:
		# Paws together in front of the chest, one over the other and back.
		for i in 2:
			var side := 1.0 if i == 1 else -1.0
			var over := sin(_time * 9.0) * 0.13 * side
			_hips[i].rotation.x = lerpf(_hips[i].rotation.x, 0.42 + over, _rub)
			_hips[i].rotation.z = -side * 0.34 * _rub
			_knees[i].rotation.x = lerpf(_knees[i].rotation.x, 0.5 - over * 0.6, _rub)
	else:
		_hips[0].rotation.z = 0.0
		_hips[1].rotation.z = 0.0
	_head.rotation.x -= _sniff * (0.5 + 0.035 * sin(_time * 14.0))
	_head.position.y -= 0.14 * _sniff
	_head.rotation.z += sin(_walk) * 0.05 * clampf(speed / 1.6, 0.0, 1.0)


## A heavy, bushy tail: out behind, down, and up again at the tip.
func _move_tail(stride: float, up: float) -> void:
	const REST: Array[float] = [1.95, 0.12, 0.05, -0.1, -0.2, -0.22, -0.2, -0.15]
	for i in _tail.size():
		var sway := sin(_time * (0.9 + spring) - i * 0.5) * (0.03 + 0.03 * spring) * (1.0 - _droop * 0.7)
		var walking := sin(_walk - i * 0.4) * 0.05
		_tail[i].rotation.z = lerpf(sway, walking, stride) + 0.3 * _curl
		_tail[i].rotation.x = REST[i]
		if i == 0:
			# Held off the ground, whatever the body does.
			_tail[i].rotation.x += 0.18 * _droop - 0.62 * up - 0.08 * stride
		else:
			_tail[i].rotation.x += 0.05 * _droop - 0.04 * _rub


func _build() -> void:
	_body = _pivot(self, Vector3.ZERO)
	# A low chest and a high, round back.
	var body_box := AABB(Vector3(-0.38, 0.3, -0.66), Vector3(0.76, 0.86, 1.32))
	_box(_body, Vector3(0, 0.62, -0.2), Vector3(0.64, 0.6, 0.9), 6.0, BACK_PAINT, body_box)
	_box(_body, Vector3(0, 0.7, 0.2), Vector3(0.76, 0.76, 0.9), 5.0, BACK_PAINT, body_box)

	for z: float in [-0.46, 0.46]:
		for x: float in [-apart, apart]:
			var hip := _pivot(self, Vector3(x, leg, z))
			_seed += 1.0
			var back := z > 0.0
			_box(hip, Vector3(0, -0.02, 0), Vector3(0.27, 0.4, 0.3 if back else 0.26), 6.0, [LEG_COLORS[_hips.size()][0], [
					[Vector3(0.0, -0.4, 0.0), Vector3(1.4, 0.45, 1.4), LEG_COLORS[_hips.size()][1]]]])
			var knee := _pivot(hip, Vector3(0, -0.2, 0))
			_box(knee, Vector3(0, -0.12, 0), Vector3(0.2, 0.28, 0.2), 8.0, DARK)
			_box(knee, Vector3(0, -0.2, -0.06), Vector3(0.23, 0.12, 0.3), 6.0, DARK)
			_hips.append(hip)
			_knees.append(knee)

	_head = _pivot(_body, neck)
	_seed += 1.0
	_box(_head, Vector3(0, 0.3, -0.14), Vector3(1.0, 0.62, 0.66), 7.0, FACE_PAINT)
	_seed += 1.0
	# A long nose, thinner toward the tip.
	_box(_head, Vector3(0, 0.14, -0.52), Vector3(0.42, 0.26, 0.3), 6.0, SNOUT_PAINT)
	_box(_head, Vector3(0, 0.13, -0.7), Vector3(0.28, 0.19, 0.2), 6.0, SNOUT_PAINT)
	_box(_head, Vector3(0, 0.2, -0.81), Vector3(0.15, 0.11, 0.09), 5.0, DARK)
	for side: float in [-1.0, 1.0]:
		_seed += 1.0
		_box(_head, Vector3(side * 0.5, 0.14, -0.1), Vector3(0.15, 0.28, 0.32), 6.0, CHEEK_RIGHT_PAINT if side > 0.0 else CHEEK_LEFT_PAINT)
		# Small round ears, black inside a pale edge.
		var ear := _pivot(_head, Vector3(side * 0.36, 0.63, -0.06))
		ear.rotation.z = -side * 0.22
		_box(ear, Vector3(0, 0.08, 0), Vector3(0.28, 0.27, 0.13), 4.0, EAR_RIGHT if side > 0.0 else EAR_LEFT)
		_box(ear, Vector3(0, 0.05, -0.06), Vector3(0.15, 0.17, 0.05), 4.0, DARK)
		_eye(Vector3(side * 0.25, 0.32, -0.47))
	_hat = _pivot(_head, Vector3(0, 0.6, -0.12))
	_box(_hat, Vector3(0, 0.04, -0.02), Vector3(0.86, 0.09, 0.84), 5.0, HAT)
	_box(_hat, Vector3(0, 0.16, 0.0), Vector3(0.6, 0.3, 0.6), 4.0, HAT)
	_hat.visible = false

	var parent := _body
	var at := Vector3(0, 0.84, 0.56)
	for i in THICK.size():
		var ring := _pivot(parent, at)
		_seed += 1.0
		var paint: Array = DARK if i % 2 == 1 else _stripe(TAIL_COLORS[i / 2], i)
		_box(ring, Vector3(0, LONG * 0.5, 0), Vector3(THICK[i], LONG * 1.25, THICK[i]), 6.0, paint)
		_tail.append(ring)
		parent = ring
		at = Vector3(0, LONG, 0)


static func _stripe(colors: Array, turn: int) -> Array:
	var patches := []
	for side in 3:
		var out := Vector2.from_angle(side * TAU / 3.0 + turn * 0.7)
		patches.append([Vector3(out.x * 0.9, 0.35 * (side - 1), out.y * 0.9), Vector3(0.62, 0.75, 0.62), colors[side + 1]])
	return [colors[0], patches]
