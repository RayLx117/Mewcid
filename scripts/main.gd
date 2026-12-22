extends Node3D
## The world: connects the player, the cat and the filter, and holds the look settings.

const DEFAULTS := {
	"pace": 1.0,
	"block_size": 0.05,
	"block_soft": 0.3,
	"shift_speed": 1.0,
	"move_boost": 0.5,
	"color_drift": 0.2,
	"patch_wander": 0.05,
	"brightness": 1.06,
	"dull_color": 0.32,
	"dull_light": 0.55,
	"quiet_squares": 1.0,
	"floor_light": 0.8,
	"rim": 0.3,
	"glow": 0.35,
	"reflection": 0.6,
	"glitch": 0.5,
	"fringe": 0.5,
}
const LINE_SPEED := 0.5

var settings := DEFAULTS.duplicate()

var hands: YourHands

var _time := 0.0
var _shift_time := 0.0
var _quick := 1.0
var _jitter := 1.0
var _mood := Color(1, 1, 1, 0)
var _fringe := 1.0

@onready var filter: BlockFilter = $BlockFilter
@onready var player: Player = $Player
@onready var cat: MewCat = $Cat
@onready var mind: CatMind = $Cat/Mind
@onready var world: World = $World
@onready var panel: CanvasLayer = $Panel
@onready var floor_mesh: MeshInstance3D = $Floor
@onready var floor_mat: ShaderMaterial = floor_mesh.material_override
@onready var backdrop: MeshInstance3D = $Player/Camera/Backdrop
@onready var finish: ColorRect = $Finish/Rect
@onready var env: Environment = $WorldEnvironment.environment


func _ready() -> void:
	floor_mat.set_shader_parameter("mirror_mask", filter.mirrored_picture())
	floor_mat.set_shader_parameter("laid_floors", world.floors.texture)
	cat.set_mask(filter.painted_picture())
	world.setup(player, cat, mind)
	hands = YourHands.new()
	hands.name = "Hands"
	add_child(hands)
	apply_settings()
	set_filter(true)
	show_menu(false)
	if world.away:
		var time := Away.new(self, world.gone_for)
		time.over.connect(func() -> void:
			VoxelPiece.skip_meshes = false
			if get_tree().current_scene == self:
				get_tree().reload_current_scene())
		add_child(time)


func set_filter(on: bool) -> void:
	filter.enabled = on
	finish.visible = on
	floor_mat.set_shader_parameter("filter_on", 1.0 if on else 0.0)


## The menu needs the mouse pointer; walking around needs it hidden.
func show_menu(on: bool) -> void:
	panel.visible = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func apply_settings() -> void:
	for key: String in ["block_soft", "color_drift", "patch_wander", "brightness", "dull_color", "dull_light", "quiet_squares"]:
		RenderingServer.global_shader_parameter_set(key, settings[key])
	env.glow_intensity = settings.glow
	env.glow_enabled = settings.glow > 0.01
	mind.pace = settings.pace
	filter.block_size = settings.block_size
	filter.set_look(settings.rim, settings.glitch, settings.reflection)
	floor_mat.set_shader_parameter("reflection", settings.reflection)
	floor_mat.set_shader_parameter("floor_light", settings.floor_light)
	backdrop.material_override.set_shader_parameter("glitch", settings.glitch)
	finish.material.set_shader_parameter("glitch", settings.glitch)
	finish.material.set_shader_parameter("fringe", settings.fringe)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if player.seated:
		return
	if event is InputEventMouseButton and event.pressed:
		show_menu(false)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F: set_filter(not filter.enabled)
			KEY_H, KEY_ESCAPE: show_menu(not panel.visible)


func _process(delta: float) -> void:
	_time += delta * LINE_SPEED
	floor_mesh.position = Vector3(player.position.x, 0, player.position.z) # it never ends
	# Slow shifting, only a little quicker while the cat walks.
	var walking := clampf(cat.speed / 1.6, 0.0, 1.0)
	# The cat's feelings reach a little way into the world around it.
	var look := world.feelings.look()
	_quick = lerpf(_quick, look.quick, 1.0 - exp(-0.7 * delta))
	_jitter = lerpf(_jitter, look.glitch, 1.0 - exp(-0.7 * delta))
	_mood = _mood.lerp(look.tint, 1.0 - exp(-0.3 * delta))
	_shift_time += delta * settings.shift_speed * _quick * (1.0 + settings.move_boost * walking)
	filter.set_look(settings.rim, settings.glitch * _jitter, settings.reflection)
	# Someone who is reading wants a calm picture.
	_fringe = lerpf(_fringe, 0.3 if player.seated else 1.0, 1.0 - exp(-4.0 * delta))
	finish.material.set_shader_parameter("fringe", settings.fringe * _fringe)
	finish.material.set_shader_parameter("mood", _mood)
	world.computer.mood = Color(_mood.r, _mood.g, _mood.b, minf(_mood.a * 1.6, 0.75))
	RenderingServer.global_shader_parameter_set("fx_time", _time)
	RenderingServer.global_shader_parameter_set("shift_time", _shift_time)
	finish.material.set_shader_parameter("t", _time)
