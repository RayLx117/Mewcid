class_name Player
extends CharacterBody3D
## You, in first person: walk with WASD, jump with Space, look with the mouse.

const WALK_SPEED := 2.6
const RUN_SPEED := 5.5
const LOOK_SPEED := 0.0022

## At the keys of the computer: letters are letters now, not steps.
var seated := false

const JUMP := 3.3

var up := 0.0                 # how fast you're going up, or down
var gravity := 9.81           # here; some things bring their own
var pitch := 0.0:
	set(value):
		pitch = clampf(value, -1.45, 1.45)
		if is_node_ready():
			camera.rotation.x = pitch

var _on_something := false

@onready var camera: Camera3D = $Camera
@onready var body: PlayerBody = $Body


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING # the ground is flat for now


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * LOOK_SPEED
		pitch -= event.relative.y * LOOK_SPEED


func _process(delta: float) -> void:
	if seated:
		velocity = Vector3.ZERO
		body.speed = 0.0
		return
	var input := Vector2(
		float(_key(KEY_D) or _key(KEY_RIGHT)) - float(_key(KEY_A) or _key(KEY_LEFT)),
		float(_key(KEY_S) or _key(KEY_DOWN)) - float(_key(KEY_W) or _key(KEY_UP))).limit_length()
	var target := global_basis * Vector3(input.x, 0, input.y) * (RUN_SPEED if _key(KEY_SHIFT) else WALK_SPEED)
	velocity = velocity.lerp(target, 1.0 - exp(-10.0 * delta))
	var stands := position.y <= 0.001 or _on_something
	if stands and _key(KEY_SPACE):
		up = JUMP
	elif not stands or up > 0.0:
		up -= gravity * delta
	else:
		up = -0.5 # keeps it on whatever it stands on
	velocity.y = up
	var before := position.y
	move_and_slide()
	_on_something = up < 0.0 and position.y > 0.001 and position.y > before + up * delta * 0.4
	if position.y <= 0.0 or (up > 0.0 and position.y <= before):
		up = minf(up, 0.0)
	position.y = maxf(position.y, 0.0)
	velocity.y = 0.0
	body.speed = velocity.length()


func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)
