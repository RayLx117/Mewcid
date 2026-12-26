class_name ThirdView
extends Node
## You from outside: F5 goes from your own eyes to behind you, then to in front of you, and back. While you walk your body turns to where
## you go; while you stand, you can look at yourself from every side. Whatever needs your own eyes (the computer, building, drawing, the
## camera that follows them) has them, and afterwards you're outside again.

const WAYS := ["yours", "behind", "front"]
const FAR := 2.75
const SHOULDER := 0.42            # it looks past you, not at the back of your head
const NEAREST := 0.55             # closer than that you'd only be in the way

var way := 0

var _cam: Camera3D
var _far := FAR
var _aims := 6.0                  # metres to what your own eyes look at
var _more := 1.0                  # what you did with ctrl and the wheel

@onready var main: Node3D = get_parent()


func _ready() -> void:
	process_priority = 60 # after you have moved, before the blocks are drawn
	_cam = Camera3D.new()
	_cam.name = "Behind"
	_cam.near = 0.08
	_cam.far = 200.0
	add_child(_cam)


func is_on() -> bool:
	return _cam.current


func turn(to := -1) -> void:
	way = posmod(way + 1, WAYS.size()) if to < 0 else to
	_far = 0.5


## Your own eyes aren't needed for anything else.
func _can() -> bool:
	var player: Player = main.player
	return way > 0 and not player.seated and not main.watching.on and player.body.visible and not main.panel.front and (player.camera.current or _cam.current)


func _process(delta: float) -> void:
	var on := _can()
	if on != _cam.current:
		if on:
			_cam.cull_mask = main.player.camera.cull_mask
			_far = 0.5
			main.watching._have(_cam)
		elif _cam.current:
			main.player.camera.cull_mask = _cam.cull_mask
			main.watching._have(main.player.camera)
		main.player.body.see_from_outside(on)
	if on:
		_follow(delta)


func _follow(delta: float) -> void:
	var player: Player = main.player
	var eye := player.camera.global_transform.orthonormalized()
	var tall: float = player.body.figure.m.tall / 1.74
	var head := eye.origin + Vector3(0, 0.24 * tall, 0)
	var look := -eye.basis.z
	var space := player.get_world_3d().direct_space_state
	var ask := PhysicsRayQueryParameters3D.create(eye.origin, eye.origin + look * 30.0, 5, [player.get_rid()])
	var hit := space.intersect_ray(ask)
	_aims = lerpf(_aims, clampf(eye.origin.distance_to(hit.position) if hit else 12.0, 1.6, 12.0), 1.0 - exp(-8.0 * delta))
	var back := way == 1
	var to := (-look if back else look) * FAR * tall * _more + (eye.basis.x * SHOULDER * minf(_more, 1.0) if back else Vector3.ZERO)
	var free := to.length()
	ask = PhysicsRayQueryParameters3D.create(head, head + to.normalized() * (free + 0.25), 5, [player.get_rid()])
	hit = space.intersect_ray(ask)
	if hit:
		free = maxf(head.distance_to(hit.position) - 0.25, 0.1)
	_far = minf(_far, free) if free < _far else lerpf(_far, free, 1.0 - exp(-7.0 * delta)) # in at once, out slowly
	var at := head + to.normalized() * _far
	at.y = maxf(at.y, 0.15)
	_cam.global_position = at
	_cam.look_at(eye.origin + look * _aims if back else head - Vector3(0, 0.3, 0), Vector3.UP if absf(look.y) < 0.995 else eye.basis.y)
	_cam.fov = player.camera.fov
	player.body.figure.visible = _far > NEAREST


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F5:
		if main.panel.front or main.watching.on or main.player.seated:
			return
		turn()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.ctrl_pressed and _cam.current and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_more = clampf(_more * (0.88 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.88), 0.45, 3.0)
		get_viewport().set_input_as_handled()
