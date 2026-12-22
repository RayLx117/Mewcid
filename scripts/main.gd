extends Node3D
## Look-test scene: moves the cat and camera, and feeds the filter shaders.
##
## Render layers: 1 = ordinary world, 2 = painted cat (hidden cameras only),
## 3 = plain white cat (filter off), 4 = eyes (filter on), 5 = eyes for the reflection.

const LAYER_WORLD := 1
const LAYER_PAINT := 2
const LAYER_WHITE := 4
const LAYER_EYES := 8
const LAYER_MIRROR_EYES := 16

const DEFAULTS := {
	"block_size": 0.05,
	"block_soft": 0.3,
	"shift_speed": 1.0,
	"move_boost": 0.5,
	"color_drift": 0.2,
	"patch_wander": 0.05,
	"brightness": 1.06,
	"rim": 0.3,
	"glow": 0.35,
	"reflection": 0.7,
	"glitch": 0.5,
	"fringe": 0.5,
}
const LINE_SPEED := 0.5
const MAX_BLOCK_ROWS := 260 # blocks never get smaller than this many per screen height

var settings := DEFAULTS.duplicate()
var filter_enabled := true
var auto_walk := false
var yaw := 0.0
var pitch := -0.112
var zoom := 8.8

var _time := 0.0
var _shift_time := 0.0
var _velocity := Vector3.ZERO

@onready var cat: MewCat = $Cat
@onready var camera: Camera3D = $Camera
@onready var filter_quad: MeshInstance3D = $Camera/Filter
@onready var filter_mat: ShaderMaterial = filter_quad.material_override
@onready var paint_view: SubViewport = $PaintView
@onready var paint_cam: Camera3D = $PaintView/Camera
@onready var blocks_view: SubViewport = $BlocksView
@onready var blocks_rect: ColorRect = $BlocksView/Rect
@onready var mirror_view: SubViewport = $MirrorView
@onready var mirror_cam: Camera3D = $MirrorView/Camera
@onready var mirror_blocks_view: SubViewport = $MirrorBlocksView
@onready var mirror_blocks_rect: ColorRect = $MirrorBlocksView/Rect
@onready var floor_mat: ShaderMaterial = $Floor.material_override
@onready var finish: ColorRect = $Finish/Rect
@onready var env: Environment = $WorldEnvironment.environment


func _ready() -> void:
	paint_cam.cull_mask = LAYER_PAINT
	mirror_cam.cull_mask = LAYER_PAINT | LAYER_MIRROR_EYES
	blocks_rect.material.set_shader_parameter("mask_tex", paint_view.get_texture())
	mirror_blocks_rect.material.set_shader_parameter("mask_tex", mirror_view.get_texture())
	filter_mat.set_shader_parameter("mask_tex", paint_view.get_texture())
	filter_mat.set_shader_parameter("blocks_tex", blocks_view.get_texture())
	floor_mat.set_shader_parameter("mirror_mask", mirror_view.get_texture())
	floor_mat.set_shader_parameter("mirror_blocks", mirror_blocks_view.get_texture())
	cat.set_mask(paint_view.get_texture())
	get_window().size_changed.connect(_resize_views)
	_resize_views()
	apply_settings()
	set_filter(true)
	_update_camera()


func set_filter(on: bool) -> void:
	filter_enabled = on
	filter_quad.visible = on
	finish.visible = on
	camera.cull_mask = LAYER_WORLD | (LAYER_EYES if on else LAYER_WHITE)
	floor_mat.set_shader_parameter("filter_on", 1.0 if on else 0.0)


func apply_settings() -> void:
	for key: String in ["block_soft", "color_drift", "patch_wander", "brightness"]:
		RenderingServer.global_shader_parameter_set(key, settings[key])
	env.glow_intensity = settings.glow
	env.glow_enabled = settings.glow > 0.01
	floor_mat.set_shader_parameter("reflection", settings.reflection)
	filter_mat.set_shader_parameter("glitch", settings.glitch)
	filter_mat.set_shader_parameter("rim", settings.rim)
	finish.material.set_shader_parameter("glitch", settings.glitch)
	finish.material.set_shader_parameter("fringe", settings.fringe)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		yaw -= event.relative.x * 0.006
		pitch = clampf(pitch + event.relative.y * 0.005, -0.2, 1.35)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(zoom * 0.92, 4.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(zoom * 1.08, 40.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F: set_filter(not filter_enabled)
			KEY_H: $Panel.visible = not $Panel.visible
			KEY_E: auto_walk = not auto_walk


func _process(delta: float) -> void:
	_move_cat(delta)
	_update_camera()

	_time += delta * LINE_SPEED
	# Slow shifting, only a little quicker while walking.
	var walking := clampf(_velocity.length() / 1.6, 0.0, 1.0)
	_shift_time += delta * settings.shift_speed * (1.0 + settings.move_boost * walking)
	RenderingServer.global_shader_parameter_set("fx_time", _time)
	RenderingServer.global_shader_parameter_set("shift_time", _shift_time)
	finish.material.set_shader_parameter("t", _time)


func _move_cat(delta: float) -> void:
	var input := Vector2(
		float(_key(KEY_D) or _key(KEY_RIGHT)) - float(_key(KEY_A) or _key(KEY_LEFT)),
		float(_key(KEY_S) or _key(KEY_DOWN)) - float(_key(KEY_W) or _key(KEY_UP)))
	var target := Vector3.ZERO
	if input != Vector2.ZERO:
		auto_walk = false
		var dir := input.normalized()
		target = Vector3(dir.x, 0, dir.y).rotated(Vector3.UP, yaw) * 2.2
	elif auto_walk:
		target = -cat.global_basis.z.rotated(Vector3.UP, 0.1) * 1.6
	_velocity = _velocity.lerp(target, 1.0 - exp(-8.0 * delta))
	cat.position += _velocity * delta
	cat.speed = _velocity.length()
	if cat.speed > 0.1:
		var facing := atan2(-_velocity.x, -_velocity.z)
		cat.rotation.y = lerp_angle(cat.rotation.y, facing, 1.0 - exp(-7.0 * delta))


func _key(code: Key) -> bool:
	return Input.is_physical_key_pressed(code)


func _update_camera() -> void:
	var focus := cat.position + Vector3(0, 1.28, 0)
	var back := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -pitch).rotated(Vector3.UP, yaw)
	var pos := focus + back * zoom
	pos.y = maxf(pos.y, 0.25)
	camera.look_at_from_position(pos, focus)

	paint_cam.global_transform = camera.global_transform
	# Same view reflected in the floor. Flipping local Y keeps it a valid
	# rotation; floor.gdshader flips the picture back.
	var flip := Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3.ZERO)
	mirror_cam.global_transform = flip * camera.global_transform * flip
	for cam: Camera3D in [paint_cam, mirror_cam]:
		cam.fov = camera.fov
		cam.near = camera.near
		cam.far = camera.far

	# Blocks have a real-world size, so the cat keeps the same detail at any distance.
	# The grid is pinned to the cat, so blocks don't crawl when it crosses the screen.
	var anchor := cat.global_position + Vector3(0, 1, 0)
	var depth := maxf(-(camera.global_transform.affine_inverse() * anchor).z, 0.5)
	var height := float(get_window().size.y)
	var px: float = settings.block_size * height * 0.5 / tan(deg_to_rad(camera.fov) * 0.5) / depth
	var to_pixels := height / get_viewport().get_visible_rect().size.y
	RenderingServer.global_shader_parameter_set("block_px", maxf(px, height / MAX_BLOCK_ROWS))
	RenderingServer.global_shader_parameter_set("block_origin", camera.unproject_position(anchor) * to_pixels)
	filter_mat.set_shader_parameter("cat_dist", depth)


func _resize_views() -> void:
	var size := get_window().size.max(Vector2i(16, 16))
	for view: SubViewport in [paint_view, mirror_view]:
		view.size = size
	var blocks := Vector2i(MAX_BLOCK_ROWS * size.x / size.y + 3, MAX_BLOCK_ROWS + 3)
	for view: SubViewport in [blocks_view, mirror_blocks_view]:
		view.size = blocks
	for rect: ColorRect in [blocks_rect, mirror_blocks_rect]:
		rect.size = blocks
		rect.material.set_shader_parameter("screen_size", Vector2(size))
