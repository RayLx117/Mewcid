extends Node3D
## Look-test scene: moves the cat and camera, and feeds the filter shaders.
##
## Render layers: 1 = ordinary world, 2 = filter data (hidden mask cameras only),
## 3 = plain white cat (main camera, only while the filter is off).

const LAYER_WORLD := 1
const LAYER_MASK := 2
const LAYER_WHITE := 4

const DEFAULTS := {
	"block_size": 0.046,
	"patch_size": 0.3,
	"color_spread": 0.42,
	"color_mix": 0.2,
	"shift_speed": 0.5,
	"move_shift": 0.6,
	"body_lock": 0.85,
	"brightness": 0.95,
	"glow": 0.5,
	"reflection": 0.6,
	"glitch": 0.5,
	"fringe": 0.5,
}

var settings := DEFAULTS.duplicate()
var filter_enabled := true
var auto_walk := false
var yaw := 0.5
var pitch := 0.13
var zoom := 5.6

var _time := 0.0
var _motion := 0.0
var _velocity := Vector3.ZERO
var _last_yaw := yaw

@onready var cat: MewCat = $Cat
@onready var camera: Camera3D = $Camera
@onready var overlay: MeshInstance3D = $Camera/FilterOverlay
@onready var mask_view: SubViewport = $MaskView
@onready var mask_cam: Camera3D = $MaskView/Camera
@onready var mirror_view: SubViewport = $MirrorView
@onready var mirror_cam: Camera3D = $MirrorView/Camera
@onready var floor_mat: ShaderMaterial = $Floor.material_override
@onready var overlay_mat: ShaderMaterial = overlay.material_override
@onready var finish: ColorRect = $Finish/Rect
@onready var env: Environment = $WorldEnvironment.environment


func _ready() -> void:
	overlay_mat.set_shader_parameter("mask_tex", mask_view.get_texture())
	floor_mat.set_shader_parameter("mirror_tex", mirror_view.get_texture())
	mask_cam.cull_mask = LAYER_MASK
	mirror_cam.cull_mask = LAYER_MASK
	get_viewport().size_changed.connect(_resize_masks)
	_resize_masks()
	apply_settings()
	set_filter(true)
	_update_camera()


func set_filter(on: bool) -> void:
	filter_enabled = on
	overlay.visible = on
	finish.visible = on
	camera.cull_mask = LAYER_WORLD if on else LAYER_WORLD | LAYER_WHITE
	RenderingServer.global_shader_parameter_set("filter_on", 1.0 if on else 0.0)


func apply_settings() -> void:
	for key: String in ["patch_size", "color_spread", "color_mix", "body_lock", "brightness"]:
		RenderingServer.global_shader_parameter_set(key, settings[key])
	env.glow_intensity = settings.glow
	env.glow_enabled = settings.glow > 0.01
	floor_mat.set_shader_parameter("reflection", settings.reflection)
	overlay_mat.set_shader_parameter("glitch", settings.glitch)
	finish.material.set_shader_parameter("glitch", settings.glitch)
	finish.material.set_shader_parameter("fringe", settings.fringe)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		yaw -= event.relative.x * 0.006
		pitch = clampf(pitch + event.relative.y * 0.005, 0.02, 1.35)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(zoom * 0.92, 2.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(zoom * 1.08, 25.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F: set_filter(not filter_enabled)
			KEY_H: $Panel.visible = not $Panel.visible
			KEY_E: auto_walk = not auto_walk


func _process(delta: float) -> void:
	_move_cat(delta)
	_update_camera()

	_time += delta * settings.shift_speed
	var camera_turn := absf(yaw - _last_yaw)
	_last_yaw = yaw
	_motion += (_velocity.length() * delta + camera_turn) * settings.move_shift
	RenderingServer.global_shader_parameter_set("fx_time", _time)
	RenderingServer.global_shader_parameter_set("fx_motion", _motion)
	finish.material.set_shader_parameter("t", _time)


func _move_cat(delta: float) -> void:
	var input := Vector2(
		float(_key(KEY_D) or _key(KEY_RIGHT)) - float(_key(KEY_A) or _key(KEY_LEFT)),
		float(_key(KEY_S) or _key(KEY_DOWN)) - float(_key(KEY_W) or _key(KEY_UP)))
	var target := Vector3.ZERO
	if input != Vector2.ZERO:
		auto_walk = false
		var dir := input.normalized()
		target = Vector3(dir.x, 0, dir.y).rotated(Vector3.UP, yaw) * 2.4
	elif auto_walk:
		target = -cat.global_basis.z.rotated(Vector3.UP, 0.1) * 1.8
	_velocity = _velocity.lerp(target, 1.0 - exp(-8.0 * delta))
	cat.position += _velocity * delta
	cat.speed = _velocity.length()
	if cat.speed > 0.1:
		var facing := atan2(-_velocity.x, -_velocity.z)
		cat.rotation.y = lerp_angle(cat.rotation.y, facing, 1.0 - exp(-7.0 * delta))


func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)


func _update_camera() -> void:
	var focus := cat.position + Vector3(0, 1.3, 0)
	var back := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -pitch).rotated(Vector3.UP, yaw)
	var pos := focus + back * zoom
	pos.y = maxf(pos.y, 0.15)
	camera.look_at_from_position(pos, focus)

	mask_cam.global_transform = camera.global_transform
	# Same view reflected in the floor. Flipping local Y keeps it a valid
	# rotation; floor.gdshader flips the picture back.
	var mirror := Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3.ZERO)
	var flip := Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3.ZERO)
	mirror_cam.global_transform = mirror * camera.global_transform * flip
	for cam: Camera3D in [mask_cam, mirror_cam]:
		cam.fov = camera.fov
		cam.near = camera.near
		cam.far = camera.far

	# Blocks have a real-world size, so the cat keeps the same detail at any distance.
	# The grid is pinned to the cat, so blocks don't crawl when it crosses the screen.
	var anchor := cat.global_position + Vector3(0, 1, 0)
	var depth := maxf(-(camera.global_transform.affine_inverse() * anchor).z, 0.5)
	var height := float(mask_view.size.y)
	var px: float = settings.block_size * height * 0.5 / tan(deg_to_rad(camera.fov) * 0.5) / depth
	var to_pixels := height / get_viewport().get_visible_rect().size.y
	RenderingServer.global_shader_parameter_set("block_px", maxf(px, 2.0))
	RenderingServer.global_shader_parameter_set("block_origin", camera.unproject_position(anchor) * to_pixels)


func _resize_masks() -> void:
	var size := get_window().size.max(Vector2i(16, 16))
	mask_view.size = size
	mirror_view.size = size
