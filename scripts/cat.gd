class_name MewCat
extends SoftThing
## The white cat model, its walk, and the colour patches painted on each part.
## The block look itself is made by the shaders; see shaders/look.gdshaderinc.

const EYE_SHADER := preload("res://shaders/eye.gdshader")
## Radians of leg swing per metre walked; matched to leg length so paws don't skate.
const STRIDE_RATE := 4.6

# Render layers, see scripts/block_filter.gd.
const EYE_MODEL_LAYERS := 4 | 16
const EYE_LAYER := 8

# Colours are sampled from the reference picture. Each patch is
# [centre, half size, colour] inside the part's box, where every side is at -1 or 1.
# x: 1 is the cat's right, -1 its left.  y: 1 is up.  z: -1 is the front.
# Later patches sit on top of earlier ones.
const HEAD_PAINT := ["9be1d2", [
	[Vector3(1.0, -0.1, 0.1), Vector3(0.22, 1.2, 1.2), "4d86c4"],
	[Vector3(0.68, -0.25, -0.6), Vector3(0.18, 0.7, 0.6), "6fcbd8"],
	[Vector3(0.2, -0.6, -0.6), Vector3(0.3, 0.5, 0.6), "acdcc0"],
	[Vector3(-0.3, 0.0, 0.0), Vector3(0.24, 1.2, 1.2), "b4da84"],
	[Vector3(-0.78, 0.0, 0.0), Vector3(0.36, 1.2, 1.2), "dcd277"],
	[Vector3(-0.15, 0.9, 0.0), Vector3(0.3, 0.3, 1.2), "8fe0c4"],
	[Vector3(0.62, 0.85, 0.0), Vector3(0.45, 0.32, 1.2), "5b7fd0"],
	[Vector3(-0.85, -0.75, -0.4), Vector3(0.32, 0.42, 0.9), "dc9a62"],
	[Vector3(-1.05, 0.05, 0.2), Vector3(0.16, 1.2, 0.98), "de8660"],
	[Vector3(-1.05, -0.2, 0.75), Vector3(0.3, 0.8, 0.42), "d35c52"],
	[Vector3(-1.05, -0.2, 0.9), Vector3(0.3, 0.32, 0.3), "d8468a"],
	[Vector3(0.1, 0.1, 1.05), Vector3(0.55, 0.7, 0.2), "a868c4"],
	[Vector3(0.55, -0.5, 1.05), Vector3(0.5, 0.5, 0.2), "6f8fd6"],
]]
const MUZZLE_PAINT := ["84d8d4", [
	[Vector3(-0.6, 0.0, 0.0), Vector3(0.5, 1.2, 1.2), "a6dcc4"],
]]
const EAR_RIGHT_PAINT := ["b78fd4", [
	[Vector3(-0.45, -0.45, 0.0), Vector3(0.6, 0.6, 1.2), "7a4c9c"],
	[Vector3(0.6, 0.4, 0.0), Vector3(0.4, 0.7, 1.2), "cf9fe0"],
]]
const EAR_LEFT_PAINT := ["dc98d0", [
	[Vector3(-0.5, -0.7, 0.0), Vector3(0.55, 0.42, 1.2), "b4504c"],
	[Vector3(0.5, -0.5, 0.0), Vector3(0.4, 0.6, 1.2), "e6b4d8"],
]]
const BODY_PAINT := ["dea2df", [
	[Vector3(0.0, 0.1, 0.1), Vector3(1.2, 0.35, 1.2), "e08cb0"],
	[Vector3(0.0, -0.45, 0.0), Vector3(1.2, 0.5, 1.2), "cb60c6"],
	[Vector3(0.75, 0.6, -0.8), Vector3(0.45, 0.6, 0.5), "de97db"],
	[Vector3(-0.1, 0.72, -0.85), Vector3(0.52, 0.45, 0.5), "e4dab0"],
	[Vector3(0.75, -0.2, -0.6), Vector3(0.45, 0.35, 0.7), "cc5cae"],
	[Vector3(-1.0, -0.4, -0.35), Vector3(0.5, 0.55, 0.7), "c95cc8"],
	[Vector3(0.8, -0.8, -0.4), Vector3(0.45, 0.4, 0.9), "9560be"],
	[Vector3(-0.9, 0.7, 0.45), Vector3(0.4, 0.6, 0.7), "dea8e2"],
	[Vector3(-0.9, -0.4, 0.42), Vector3(0.4, 0.75, 0.18), "8fded8"],
	[Vector3(-0.8, -0.35, 0.92), Vector3(0.6, 0.7, 0.32), "da6e58"],
	[Vector3(0.7, 0.0, 0.8), Vector3(0.5, 0.6, 0.4), "6f9ada"],
	[Vector3(0.0, 0.9, 0.2), Vector3(0.6, 0.4, 0.5), "e8c0a0"],
]]
const LEG_FRONT_RIGHT_PAINT := ["5b83c9", [
	[Vector3(0.0, 0.95, 0.0), Vector3(1.4, 0.35, 1.4), "9560be"],
	[Vector3(0.0, 0.3, 0.0), Vector3(1.4, 0.32, 1.4), "4b68c0"],
	[Vector3(0.0, -0.5, 0.0), Vector3(1.4, 0.32, 1.4), "7fd8dc"],
	[Vector3(0.0, -1.0, 0.0), Vector3(1.4, 0.24, 1.4), "b4d4e0"],
]]
const LEG_FRONT_LEFT_PAINT := ["b9d67d", [
	[Vector3(0.0, 0.75, 0.0), Vector3(1.4, 0.5, 1.4), "e27c5a"],
	[Vector3(0.0, -0.45, 0.0), Vector3(1.4, 0.3, 1.4), "dfdc9c"],
	[Vector3(0.0, -0.95, 0.0), Vector3(1.4, 0.3, 1.4), "e6dec6"],
]]
const LEG_BACK_RIGHT_PAINT := ["86e2dc", [
	[Vector3(0.0, 0.9, 0.0), Vector3(1.4, 0.25, 1.4), "96d4d0"],
	[Vector3(0.0, -0.85, 0.0), Vector3(1.4, 0.4, 1.4), "dcdfe6"],
]]
const LEG_BACK_LEFT_PAINT := ["e2c868", [
	[Vector3(0.0, 0.7, 0.0), Vector3(1.4, 0.55, 1.4), "da7258"],
	[Vector3(0.0, -0.55, 0.0), Vector3(1.4, 0.24, 1.4), "92d2d0"],
	[Vector3(0.0, -1.0, 0.0), Vector3(1.4, 0.24, 1.4), "dccfc8"],
]]
const TAIL_PAINT := ["b264c4", [
	[Vector3(0.0, -0.95, 0.0), Vector3(1.6, 0.18, 1.6), "de7858"],
	[Vector3(0.0, 0.0, 0.0), Vector3(1.6, 0.14, 1.6), "d29ad4"],
	[Vector3(0.0, 0.24, 0.0), Vector3(1.6, 0.13, 1.6), "e6e09a"],
	[Vector3(0.0, 0.5, 0.0), Vector3(1.6, 0.15, 1.6), "badc82"],
	[Vector3(0.0, 0.78, 0.0), Vector3(1.6, 0.14, 1.6), "72ccc4"],
	[Vector3(-0.8, 0.62, 0.0), Vector3(0.7, 0.16, 1.6), "5cb8b4"],
	[Vector3(-0.7, 0.9, 0.0), Vector3(0.8, 0.1, 1.6), "b478cc"],
	[Vector3(0.6, 1.0, 0.0), Vector3(0.7, 0.12, 1.6), "86d8dc"],
]]

## Set by main.gd. Metres per second along the ground.
var speed := 0.0

## Its build. Other animals that move the same way change these, see raccoon.gd.
var leg := 0.72                       # from the ground to the hips
var apart := 0.17                     # legs from the middle
var neck := Vector3(0, 1.2, -0.5)
var waddle := 0.0                     # how much it rolls from side to side as it walks
var stride_rate := STRIDE_RATE
## When it runs: metres from one jump to the next, how far apart the two paws of a pair come down, how much its back works, and where the tail goes.
var jump := 2.5
var one_two := 0.55
var hump := 0.11
var tail_back := 1.2
var _run := 0.0
var _bank := 0.0
var _faced := 0.0
var _hip_at: Array[float] = []
var eye_size := Vector2(0.29, 0.115)
var eye_dark := 0.66                  # how much of an eye is dark
var eye_sparkle := 0.0                # size of a tiny white dot on each eye

var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _head: Node3D
var _body: Node3D
var _eyes: Array[Node3D] = []
var _eye_material := ShaderMaterial.new()
var _walk := 0.0
var _time := 0.0
## Everything about the cat runs this many times faster. See the menu.
var pace := 1.0
## How high the floor under it is.
var level := 0.0
## Set to 1 for a happy little hop.
var hop := 0.0
## 0 to 1: holds its front right paw out.
var paw := 0.0
## 0 to 1: tilts its head this way and that, wondering.
var wonder := 0.0
## What the whole body does while acting: lift, roll, lean, crouch. See acting.gd.
var pose := Vector4.ZERO
## 0 to 1: tail and head hang.
var droop := 0.0
## 0 to 1: a bouncier walk and a livelier tail.
var spring := 0.0
var eyes := 1.0 # how wide open
var _wide := 1.0
var asleep := false
var purr := 0.0          # 0 to 1. Its eyes close and it leans into the hand
var fed_up := 0.0        # 0 to 1: the end of the tail starts to flick
var nuzzle := Vector3.INF # where your hand is
var _purr := 0.0
var _lean := Vector2.ZERO
## 0 to 1: up on its hind legs with its front paws on a keyboard.
var typing := 0.0
var _typing := 0.0
var _slid := 0.0
var _taps := Vector2.ZERO # left and right paw, 1 at the moment of a tap
var _left := false
var tint := Color(0, 0, 0, 0)
var _tint := Color(0, 0, 0, 0)
var _droop := 0.0
var _curl := 0.0 # 0 to 1: lying curled up
var _paw := 0.0
var _wonder := 0.0
var _pose := Vector4.ZERO
## The cat turns its head toward this point, in world space. INF means nothing.
var look_target := Vector3.INF
var _look := Vector2.ZERO


func _ready() -> void:
	_eye_material.shader = EYE_SHADER
	_eye_material.set_shader_parameter("size", eye_size)
	_eye_material.set_shader_parameter("dark_part", eye_dark)
	_eye_material.set_shader_parameter("sparkle", eye_sparkle)
	_build()
	for hip in _hips:
		_hip_at.append(hip.position.z)
	bounds = AABB(Vector3(-0.75, 0.0, -1.15), Vector3(1.5, 2.95, 2.9))
	super()


func set_mask(mask: Texture2D) -> void:
	_eye_material.set_shader_parameter("mask_tex", mask)


## One paw comes down on the keys, then the other next time.
func tap() -> void:
	_left = not _left
	if _left:
		_taps.x = 1.0
	else:
		_taps.y = 1.0


func _process(delta: float) -> void:
	delta *= pace
	hop = maxf(hop - delta * 1.6, 0.0)
	_paw = lerpf(_paw, paw, 1.0 - exp(-9.0 * delta))
	_wonder = lerpf(_wonder, wonder, 1.0 - exp(-3.0 * delta))
	_pose = _pose.lerp(pose, 1.0 - exp(-6.0 * delta))
	position.y = level + absf(sin(hop * TAU)) * 0.14 + _pose.x
	rotation.z = _pose.y
	rotation.x = _pose.z
	# Getting up: the body tips back over the hind legs, which stay straight.
	_typing = lerpf(_typing, typing, 1.0 - exp(-4.5 * delta))
	_taps = (_taps - Vector2.ONE * delta * 5.0).max(Vector2.ZERO)
	var up := 0.75 * _typing
	rotation.x += up
	position.y += leg - (leg * cos(up) - 0.53 * sin(up))
	var slid := leg * sin(up) + 0.53 * cos(up) - 0.53
	position -= Vector3(sin(rotation.y), 0, cos(rotation.y)) * (slid - _slid) # so the hind paws stay put
	_slid = slid
	_curl = lerpf(_curl, 1.0 if asleep else 0.0, 1.0 - exp(-1.8 * delta))
	_wide = lerpf(_wide, eyes, 1.0 - exp(-2.0 * delta))
	_droop = lerpf(_droop, droop, 1.0 - exp(-1.2 * delta))
	_tint = _tint.lerp(tint, 1.0 - exp(-0.8 * delta))
	_set_on_meshes("tint", _tint)
	var fold := acos(clampf(1.0 - _pose.w / (leg - 0.04), 0.0, 1.0))
	_time += delta
	_run = lerpf(_run, smoothstep(2.3, 3.4, speed) * (1.0 - _curl), 1.0 - exp(-7.0 * delta))
	_walk = fmod(_walk + speed * delta * lerpf(stride_rate, TAU / jump, _run), TAU)
	var stride := clampf(speed / 1.6, 0.0, 1.0) * (1.0 - _run)
	for i in _hips.size():
		# Diagonal legs move together.
		var phase := _walk + (0.0 if i == 0 or i == 3 else PI)
		_hips[i].rotation.x = sin(phase) * 0.42 * stride + fold
		_hips[i].position.y = leg - _pose.w
		_knees[i].rotation.x = -maxf(cos(phase), 0.0) * 0.75 * stride - fold * 2.0 # lift on the way forward
		# Lying down: front legs stretched ahead, back legs tucked along the sides.
		var front := i < 2
		_hips[i].rotation.x = lerpf(_hips[i].rotation.x, 1.5, _curl)
		_knees[i].rotation.x *= 1.0 - _curl
		_hips[i].position.y -= _curl * (leg - 0.13)
		_hips[i].position.x = (1.0 if i % 2 == 1 else -1.0) * (apart if front else lerpf(apart, apart + 0.1, _curl))
	_hips[1].rotation.x += _paw * 1.25
	for i in 2:
		var hit := sin(_taps[i] * PI) * _typing # lifts, then comes down
		_hips[i].rotation.x += 0.1 * _typing + 0.42 * hit
		_knees[i].rotation.x -= 0.25 * hit
		_hips[i + 2].rotation.x -= up
	var bob := absf(cos(_walk)) * stride
	_body.position.y = sin(_time * 1.6) * 0.008 - 0.04 * stride + bob * (0.05 + spring * 0.05) - _pose.w - (leg - 0.22) * _curl
	_body.rotation.z = sin(_walk) * waddle * stride
	_body.scale.y = 1.0 + sin(_time * 1.3) * 0.02 * _curl # slow breathing
	_head.position = neck + Vector3(0, -bob * 0.02 - 0.5 * neck.y / 1.2 * _curl, -0.3 * _curl)
	_look = _look.lerp(_look_angles(), 1.0 - exp(-3.5 * delta))
	_head.rotation = Vector3(
		-up * 0.92 + sin(_time * 1.1) * 0.015 + sin(_walk * 2.0) * 0.03 * stride + _look.y - 0.32 * _droop * (1.0 - _curl),
		sin(_time * 0.5) * 0.06 * (1.0 - stride * 0.7) + _look.x,
		sin(_time * 0.9) * 0.3 * _wonder)
	_purr = lerpf(_purr, purr, 1.0 - exp(-3.0 * delta))
	var lean := Vector2.ZERO
	if nuzzle.is_finite() and _curl < 0.5:
		var to := to_local(nuzzle) - _head.position
		lean = Vector2(clampf(-to.x * 1.6, -0.4, 0.4), clampf(to.y - 0.3, -0.3, 0.3)) * _purr
	_lean = _lean.lerp(lean, 1.0 - exp(-4.0 * delta))
	_head.rotation += Vector3(_lean.y * 0.6, _lean.x * 0.35, _lean.x)
	_body.rotation.z += _lean.x * 0.12 + sin(_time * 75.0) * 0.004 * _purr
	_move_tail(stride, up)
	_sprint(delta)
	var blink := 0.28 if fmod(_time, 4.7) > 4.56 else 1.0
	for eye in _eyes:
		eye.scale.y = 0.12 if asleep else blink * _wide * lerpf(1.0, 0.62, _droop) * lerpf(1.0, 0.22, _purr)


## Running isn't walking faster. Both front paws reach out together, both hind paws push off together, one a moment before the other,
## and in between it flies: once stretched long, once folded up under itself. The back works like a spring.
func _sprint(delta: float) -> void:
	_bank = lerpf(_bank, clampf(wrapf(rotation.y - _faced, -PI, PI) / maxf(delta, 0.001) * 0.07, -0.22, 0.22), 1.0 - exp(-6.0 * delta))
	_faced = rotation.y
	if _run < 0.01:
		for i in _hips.size():
			_hips[i].position.z = _hip_at[i]
		_body.scale.z = 1.0
		_body.rotation.x = 0.0
		return
	var long := sin(_walk) * _run # 1: stretched out. -1: folded up
	var pitch := sin(_walk + 0.7) * hump * _run
	var air := (absf(sin(_walk)) * 0.15 - 0.09) * _run
	for i in _hips.size():
		var front := i < 2
		var at := _walk + (one_two * 0.5 if i % 2 == 0 else -one_two * 0.5) + (0.0 if front else PI * 0.92)
		_hips[i].rotation.x = lerpf(_hips[i].rotation.x, sin(at) * (0.95 if front else 0.85) + (0.12 if front else -0.08), _run)
		_knees[i].rotation.x = lerpf(_knees[i].rotation.x, -maxf(cos(at), 0.0) * 1.35, _run) # folded on the way forward
		_hips[i].position.z = _hip_at[i] * (1.0 + 0.13 * long)
		_hips[i].position.y -= _hip_at[i] * sin(pitch)
	position.y += air
	rotation.z += _bank * _run
	_body.scale.z = 1.0 + 0.13 * long
	_body.rotation.x = pitch
	_head.position += Vector3(0, -0.16, -0.1) * _run
	_head.rotation.x -= pitch * 0.9 - 0.06 * _run # its eyes stay where it's going
	_tail[0].rotation.x += tail_back * _run
	for i in _tail.size():
		_tail[i].rotation.x += sin(_walk - 0.6 - i * 0.45) * 0.09 * _run


func _move_tail(stride: float, up: float) -> void:
	for i in _tail.size():
		var idle := sin(_time * (1.2 + spring) - i * 0.45) * (0.028 + 0.03 * spring) * (1.0 - _droop * 0.7)
		var walking := sin(_walk - i * 0.45) * 0.055
		_tail[i].rotation.z = lerpf(idle, walking, stride)
		_tail[i].rotation.x = 0.035 * stride + 0.33 * _droop * (1.0 - _curl)
		if i >= 3: # only the end of it, quick and hard
			_tail[i].rotation.z += signf(sin(_time * 5.2)) * smoothstep(0.35, 0.9, absf(sin(_time * 5.2))) * 0.3 * fed_up
		if i == 0:
			_tail[i].rotation.x += 2.25 * _curl - up * 0.55
		elif i == 1:
			_tail[i].rotation.x -= 0.68 * _curl
		else:
			_tail[i].rotation.z += 0.46 * _curl


func _look_angles() -> Vector2:
	if not look_target.is_finite():
		return Vector2.ZERO
	var to := to_local(look_target) - (neck + Vector3(0, 0.35, 0))
	var turn := atan2(-to.x, -to.z)
	if absf(turn) > 1.9:
		return Vector2.ZERO # behind it
	var tilt := atan2(to.y, Vector2(to.x, to.z).length())
	return Vector2(clampf(turn, -0.85, 0.85), clampf(tilt, -0.3, 0.45))


func _build() -> void:
	_body = _pivot(self, Vector3.ZERO)
	var body_box := AABB(Vector3(-0.3, 0.54, -0.66), Vector3(0.6, 0.72, 1.28))
	_box(_body, body_box.get_center(), body_box.size, 9.0, BODY_PAINT)

	var leg_paint := [LEG_FRONT_LEFT_PAINT, LEG_FRONT_RIGHT_PAINT, LEG_BACK_LEFT_PAINT, LEG_BACK_RIGHT_PAINT]
	for z: float in [-0.55, 0.53]:
		for x: float in [-0.17, 0.17]:
			var paint: Array = leg_paint[_hips.size()]
			var hip := _pivot(self, Vector3(x, 0.72, z))
			# Front legs reach up over the chest, like in the reference.
			var top := 0.18 if z < 0.0 else 0.1
			var leg_box := AABB(Vector3(x - 0.14, 0.0, z - 0.2), Vector3(0.28, 0.72 + top, 0.36))
			_seed += 1.0
			_box(hip, Vector3(0, (top - 0.36) * 0.5, -0.02), Vector3(0.24, 0.36 + top, 0.24), 9.0, paint, leg_box)
			var knee := _pivot(hip, Vector3(0, -0.34, 0))
			_box(knee, Vector3(0, -0.16, 0), Vector3(0.19, 0.42, 0.18), 9.0, paint, leg_box)
			_box(knee, Vector3(0, -0.31, -0.04), Vector3(0.2, 0.12, 0.25), 7.0, paint, leg_box)
			_hips.append(hip)
			_knees.append(knee)

	_head = _pivot(_body, Vector3(0, 1.2, -0.5))
	_seed += 1.0
	_box(_head, Vector3(0, 0.34, -0.14), Vector3(0.96, 0.68, 0.72), 9.0, HEAD_PAINT)
	_seed += 1.0
	_box(_head, Vector3(0, 0.17, -0.48), Vector3(0.44, 0.24, 0.24), 8.0, MUZZLE_PAINT)
	_ear(Vector3(0.32, 0.66, -0.1), 1.0, EAR_RIGHT_PAINT)
	_ear(Vector3(-0.32, 0.66, -0.1), -1.0, EAR_LEFT_PAINT)
	for side: float in [-1.0, 1.0]:
		_eye(Vector3(side * 0.24, 0.35, -0.5))

	_seed += 1.0
	var parent := _body
	var at := Vector3(0, 1.12, 0.46)
	var tail_box := AABB(Vector3(-0.12, 1.12, 0.34), Vector3(0.24, 1.68, 0.24))
	for i in 7:
		var seg := _pivot(parent, at)
		_box(seg, Vector3(0, 0.12, 0), Vector3(0.24, 0.36 if i < 6 else 0.3, 0.24), 9.0, TAIL_PAINT, tail_box)
		_tail.append(seg)
		parent = seg
		at = Vector3(0, 0.235, 0)
	_box(parent, Vector3(0.05, 0.3, 0), Vector3(0.1, 0.16, 0.1), 9.0, TAIL_PAINT, tail_box)


## What somebody pointing at it would touch: {"part", "at", "far"}, or nothing. See petting.gd.
func part_under(from: Vector3, along: Vector3) -> Dictionary:
	var best := {}
	var boxes := [[_head, AABB(Vector3(-0.5, -0.02, -0.66), Vector3(1.0, 0.7, 0.88)), "head"], [_head, AABB(Vector3(0.14, 0.62, -0.24), Vector3(0.36, 0.46, 0.28)), "right ear"],
		[_head, AABB(Vector3(-0.5, 0.62, -0.24), Vector3(0.36, 0.46, 0.28)), "left ear"], [_body, AABB(Vector3(-0.38, 0.5, -0.66), Vector3(0.76, 0.76, 1.3)), "side"]]
	for i in _tail.size():
		boxes.append([_tail[i], AABB(Vector3(-0.17, -0.05, -0.17), Vector3(0.34, 0.36, 0.34)), "tail"])
	for i in _hips.size():
		boxes.append([_hips[i], AABB(Vector3(-0.15, -leg, -0.2), Vector3(0.3, leg, 0.36)), "paws"])
	for b: Array in boxes:
		var back: Transform3D = (b[0] as Node3D).global_transform.affine_inverse()
		var hit: Variant = (b[1] as AABB).intersects_ray(back * from, back.basis * along)
		if hit == null:
			continue
		var p: Vector3 = hit
		var at: Vector3 = (b[0] as Node3D).global_transform * p
		var far := at.distance_to(from)
		if not best.is_empty() and far >= best.far:
			continue
		var part: String = b[2]
		if part == "head" and p.y < 0.24:
			part = "chin"
		elif part == "side":
			part = "back" if p.y > 1.14 else ("belly" if p.y < 0.62 else "side")
		best = {"part": part, "at": at, "far": far}
	return best


## A triangular wedge whose outer edge is nearly upright.
func _ear(pos: Vector3, side: float, paint: Array) -> void:
	_seed += 1.0
	var prism := PrismMesh.new()
	prism.size = Vector3(0.31, 0.42, 0.16)
	prism.left_to_right = 0.76 if side > 0.0 else 0.24
	_add_painted(_head, pos + Vector3(0, 0.17, 0), prism, paint, AABB())


func _eye(pos: Vector3) -> void:
	var eye := _pivot(_head, pos)
	_eyes.append(eye)
	# Drawn crisply over the filter...
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mi := _add_mesh(eye, Vector3.ZERO, quad, EYE_LAYER)
	mi.material_override = _eye_material
	mi.extra_cull_margin = 1.0
	mi.sorting_offset = 0.8 # drawn after the body's blocks
	# ...and as plain boxes for the white model and the floor reflection.
	for part: Array in [[Vector3(eye_size.x, eye_size.y, 0.03), 0.92], [Vector3(eye_size.x * minf(eye_dark, 1.06), eye_size.y * (1.06 if eye_dark > 1.0 else 1.0), 0.05), 0.2]]:
		var box := BoxMesh.new()
		box.size = part[0]
		var m := _add_mesh(eye, Vector3.ZERO, box, EYE_MODEL_LAYERS)
		m.material_override.set_shader_parameter("base_color", Vector3.ONE * part[1])
		m.material_override.set_shader_parameter("dark", part[1] < 0.5)
