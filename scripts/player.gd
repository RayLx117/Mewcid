class_name Player
extends CharacterBody3D
## You, in first person: walk with WASD, jump with Space, look with the mouse.

const WALK_SPEED := 2.6
const RUN_SPEED := 5.5
const LOOK_SPEED := 0.0022

## At the keys of the computer: letters are letters now, not steps.
var seated := false
var carried := false          # something you sit on moves you, see kit.gd
var look_speed := 1.0         # how quick the mouse is, from the menu
var gentle := 1.0             # less while your hand is on somebody

const JUMP := 3.3

var up := 0.0                 # how fast you're going up, or down
var field: LawField           # where you are now, things may move differently
var pitch := 0.0:
	set(value):
		pitch = clampf(value, -1.45, 1.45)
		if is_node_ready():
			camera.rotation.x = pitch

var _on_something := false
var _fell := 0.0              # how fast you came down

@onready var camera: Camera3D = $Camera
@onready var body: PlayerBody = $Body


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING # the ground is flat for now


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * LOOK_SPEED * look_speed * gentle
		pitch -= event.relative.y * LOOK_SPEED * look_speed * gentle


func _process(delta: float) -> void:
	if seated or carried:
		velocity = Vector3.ZERO
		body.speed = 0.0
		return
	var input := Vector2(
		float(_key(KEY_D) or _key(KEY_RIGHT)) - float(_key(KEY_A) or _key(KEY_LEFT)),
		float(_key(KEY_S) or _key(KEY_DOWN)) - float(_key(KEY_W) or _key(KEY_UP))).limit_length()
	var target := global_basis * Vector3(input.x, 0, input.y) * (RUN_SPEED if _key(KEY_SHIFT) else WALK_SPEED)
	var law := field.law if field and is_instance_valid(field) else {}
	var thick: float = law.get("thick", 0.0)
	velocity = velocity.lerp(target * (1.0 - 0.6 * thick), 1.0 - exp(-10.0 * delta))
	var stands := position.y <= 0.001 or _on_something
	if stands and _key(KEY_SPACE):
		up = JUMP
	elif not stands or up > 0.0:
		up -= law.get("gravity", 9.81) * delta
		up *= exp(-3.0 * thick * delta)
		_fell = minf(up, 0.0)
	elif law.has("bounce") and _fell < -0.9:
		up = -_fell * law.bounce
		_fell = 0.0
	else:
		up = -0.5 # keeps it on whatever it stands on
	velocity.y = up
	var walked := velocity
	if law.has("wind"):
		velocity += field.wind() * (0.55 if stands else 1.6)
	var before := position.y
	move_and_slide()
	_on_something = up < 0.0 and position.y > 0.001 and position.y > before + up * delta * 0.4
	if position.y <= 0.0 or (up > 0.0 and position.y <= before):
		up = minf(up, 0.0)
	position.y = maxf(position.y, 0.0)
	velocity = Vector3(walked.x, 0.0, walked.z)
	body.speed = velocity.length()


func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code) and not get_viewport().gui_get_focus_owner() is LineEdit # typing isn't walking
