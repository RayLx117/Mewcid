class_name Player
extends CharacterBody3D
## You, in first person: walk with WASD, run with Shift, jump with Space, look with the mouse.

const CAN := {"walk": [2.6, 0.5, 9.0], "run": [5.8, 1.0, 16.0], "jump": [4.1, 0.0, 12.0]} # as it is, and what the creator may make of it
const LOOK_SPEED := 0.0022

## At the keys of the computer: letters are letters now, not steps.
var seated := false
var carried := false          # something you sit on moves you, see kit.gd
var look_speed := 1.0         # how quick the mouse is, from the menu
var gentle := 1.0             # less while your hand is on somebody

const LATE := 0.12            # seconds in which a jump still counts, too early or too late
const VIEW := 62.0

var can := {"walk": CAN.walk[0], "run": CAN.run[0], "jump": CAN.jump[0]}
var runs := 0.0               # 0 to 1
var up := 0.0                 # how fast you're going up, or down
var floors: Callable          # how high the floor is at a spot, see buildings.gd
var belts: Callable           # where the floor carries you, in metres a second, see movers.gd
var decks: Callable             # the machine under a point, see Machines.under
var _was_thrown := false
var _taken := Vector3.ZERO
var field: LawField           # where you are now, things may move differently
var pitch := 0.0:
	set(value):
		pitch = clampf(value, -1.45, 1.45)
		if is_node_ready():
			camera.rotation.x = pitch

var _on_something := false
var _fell := 0.0              # how fast you came down
var _stood := 0.0             # seconds since you last stood on something
var _wants := 9.0             # and since you pressed the key
var _held_key := false
var _bob := 0.0
var _dip := 0.0               # your knees, after a landing
var _dip_speed := 0.0
var _steps := 0.0
var _rest := Vector3.ZERO     # where your eyes are when you just stand there
var _glide: Tween             # while they go somewhere else, or come back

@onready var camera: Camera3D = $Camera
@onready var body: PlayerBody = $Body


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING # the ground is flat for now
	_rest.x = camera.position.x
	_rest.z = camera.position.z
	if _rest.y == 0.0:
		_rest.y = camera.position.y
	else: # your body was there first
		camera.position.y = _rest.y


## Where your eyes are, from what you look like.
func stands_tall(high: float) -> void:
	if camera == null: # nobody is here yet
		_rest.y = high
		return
	if is_equal_approx(_rest.y, high):
		return
	camera.position.y += high - _rest.y
	_rest.y = high


## Your eyes go close to something: a screen, a sheet of paper. to: global.
func lean_in(to: Transform3D, long: float) -> void:
	if _glide:
		_glide.kill()
	_glide = create_tween().set_trans(Tween.TRANS_SINE)
	_glide.tween_property(camera, "global_transform", to, long)


## And back to where they belong, however far they had come.
func lean_back(long := 0.4) -> void:
	if _glide:
		_glide.kill()
	var from := camera.transform
	_glide = create_tween().set_trans(Tween.TRANS_SINE)
	_glide.tween_method(func(t: float) -> void:
		camera.transform = from.interpolate_with(Transform3D(Basis.from_euler(Vector3(pitch, 0, 0)), _rest + Vector3(0, _bob, 0)), t), 0.0, 1.0, long)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * LOOK_SPEED * look_speed * gentle
		pitch -= event.relative.y * LOOK_SPEED * look_speed * gentle


## Something threw you up, that many metres.
func thrown(high: float) -> void:
	if seated or carried:
		return
	up = sqrt(2.0 * 9.81 * high)
	_was_thrown = true
	position.y += 0.03


func _process(delta: float) -> void:
	if seated or carried:
		velocity = Vector3.ZERO
		body.speed = 0.0
		runs = 0.0
		camera.fov = VIEW
		return
	var input := Vector2(
		float(_key(KEY_D) or _key(KEY_RIGHT)) - float(_key(KEY_A) or _key(KEY_LEFT)),
		float(_key(KEY_S) or _key(KEY_DOWN)) - float(_key(KEY_W) or _key(KEY_UP))).limit_length()
	var target: Vector3 = global_basis * Vector3(input.x, 0, input.y) * (can.run if _key(KEY_SHIFT) and input.y < 0.5 else can.walk)
	var law := field.law if field and is_instance_valid(field) else {}
	var thick: float = law.get("thick", 0.0)
	var stands := position.y <= 0.001 or _on_something
	velocity = velocity.lerp(target * (1.0 - 0.6 * thick), 1.0 - exp(-(10.0 if stands else 3.5) * delta)) # in the air you can only steer a little
	runs = move_toward(runs, 1.0 if _key(KEY_SHIFT) and velocity.length() > can.walk * 1.15 else 0.0, delta * 4.0)
	_stood = 0.0 if stands else _stood + delta
	var pressed := _key(KEY_SPACE)
	_wants = 0.0 if pressed and (not _held_key or stands and up <= 0.0) else _wants + delta
	_held_key = pressed
	if _wants < LATE and _stood < LATE and up <= 0.0:
		up = can.jump
		_stood = LATE
		_wants = LATE
		_dip_speed += 0.5
	elif not stands or up > 0.0:
		# Let go early and it's a small jump.
		up -= law.get("gravity", 9.81) * (1.7 if up > 0.0 and not pressed and law.is_empty() and not _was_thrown else 1.0) * delta
		up *= exp(-3.0 * thick * delta)
		_fell = minf(up, 0.0)
	elif law.has("bounce") and _fell < -0.9:
		up = -_fell * law.bounce
		_fell = 0.0
	else:
		up = -0.5 # keeps it on whatever it stands on
	var level := 0.0 # upstairs, or on the way there
	if is_inside_tree() and floors.is_valid():
		level = floors.call(position)
		if level > 0.0 and up <= 0.0 and position.y < level + 0.25:
			up = 0.0
	if up <= 0.0:
		_was_thrown = false
	velocity.y = up
	var walked := velocity
	var deck: Dictionary = decks.call(position) if decks.is_valid() and is_inside_tree() and up <= 0.0 else {}
	var along: Vector3 = belts.call(position) if stands and belts.is_valid() and is_inside_tree() else Vector3.ZERO
	if not deck.is_empty() and stands: # a machine doesn't slip away under you, and it turns you, too
		_taken = along
		rotation.y += Machines.turned(deck)
	else:
		_taken = _taken.lerp(along, 1.0 - exp(-7.0 * delta)) if stands else _taken # it takes you along, and you keep that when you jump
	velocity += _taken
	if law.has("wind"):
		velocity += field.wind() * (0.55 if stands else 1.6)
	var before := position.y
	move_and_slide()
	_on_something = up < 0.0 and position.y > 0.001 and position.y > before + up * delta * 0.4
	if level > 0.0 or (floors.is_valid() and position.y > 0.05):
		var now: float = floors.call(position)
		level = now if now > level or position.y >= level or floors.call(Vector3(position.x, maxf(before, level), position.z)) < level - 0.7 else level # however fast you fall, you land
		if level > 0.0 and up <= 0.0 and position.y < level + 0.25:
			position.y = move_toward(position.y, level, delta * 9.0) if position.y > level else level
			_on_something = true
			up = 0.0
	if position.y <= 0.0 or (up > 0.0 and position.y <= before):
		up = minf(up, 0.0)
	position.y = maxf(position.y, 0.0)
	velocity = Vector3(walked.x, 0.0, walked.z)
	body.speed = velocity.length()
	body.air = 0.0 if position.y <= 0.001 or _on_something else minf(position.y, 1.0)
	_move_your_eyes(delta, stands, before)


## Metres from one foot to the next. Walking is about two steps a second, running twice that.
func stride() -> float:
	return lerpf(1.5, 1.67, runs)


## Your head goes up and down a little with every step, down with a landing, and running makes the world wider.
func _move_your_eyes(delta: float, stood: bool, before: float) -> void:
	var stands := position.y <= 0.001 or _on_something
	if stands and not stood:
		_dip_speed -= clampf((before - position.y) / maxf(delta, 0.001), 0.0, 9.0) * 0.28
	_dip_speed += (-140.0 * _dip - 17.0 * _dip_speed) * minf(delta, 0.03)
	_dip = clampf(_dip + _dip_speed * minf(delta, 0.03), -0.3, 0.12)
	_steps = fmod(_steps + body.speed * delta * PI / stride(), TAU)
	var want := _dip + (sin(_steps * 2.0) * (0.012 + 0.02 * runs) * clampf(body.speed / 2.0, 0.0, 1.0) if stands else 0.0)
	if _glide == null or not _glide.is_running():
		camera.position.y += want - _bob
	_bob = want
	camera.fov = lerpf(camera.fov, VIEW + 9.0 * runs, 1.0 - exp(-7.0 * delta))


## Whatever the creator made different about you.
func to_data() -> Dictionary:
	return {"can": can.duplicate(), "colors": body.colors.duplicate(), "wears": body.wears.duplicate(true), "look": body.look.duplicate(true)}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	for key: String in CAN:
		if d.get("can") is Dictionary and d.can.get(key) is float:
			change(key, d.can[key])
	for part: String in PlayerBody.LOOK:
		if d.get("colors") is Dictionary and d.colors.get(part) is String:
			body.colors[part] = Color.from_string(d.colors[part], Color(PlayerBody.LOOK[part])).to_html(false)
	for one: Variant in d.wears if d.get("wears") is Array else []:
		if PlayerBody.is_sound(one):
			body.wears.append(one)
	if d.get("look") is Dictionary:
		body.look = Looks.checked(d.look)
	body.build()


func change(key: String, to: float) -> void:
	if CAN.has(key) and is_finite(to):
		can[key] = clampf(to, CAN[key][1], CAN[key][2])


func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code) and not get_viewport().gui_get_focus_owner() is LineEdit # typing isn't walking
