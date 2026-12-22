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
	"reflection": 0.27,
	"glitch": 0.5,
	"fringe": 0.5,
	"mouse": 1.0,
	"light": 0.0,
	"updates": 1.0,
}
const KEPT := "user://settings.json"
const LINE_SPEED := 0.5

var settings := DEFAULTS.duplicate()

var hands: YourHands
var updates := Updates.new()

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
	_remember_settings()
	apply_settings()
	set_filter(true)
	show_menu(false)
	updates.setup(self)
	add_child(updates)
	updates.come_back()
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


# --- Your own settings, the same in every world ---------------------------------------------------

func _remember_settings() -> void:
	if DisplayServer.get_name() == "headless": # checks start from the same place every time
		return
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(KEPT)) if FileAccess.file_exists(KEPT) else null
	if was is Dictionary:
		for key: String in DEFAULTS:
			if was.get(key) is float and is_finite(was[key]):
				settings[key] = clampf(was[key], 0.0, 12.0)
		if not was.has("look"): # kept before the floor became less of a mirror
			settings.reflection = DEFAULTS.reflection
		settings.pace = maxf(settings.pace, 0.25)
		settings.block_size = clampf(settings.block_size, 0.02, 0.12)
		if was.get("full") == true:
			set_full(true)
	else:
		_say_hello()


func keep_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var file := FileAccess.open(KEPT, FileAccess.WRITE)
	if file:
		var all := settings.duplicate()
		all.full = is_full()
		all.look = 2
		file.store_string(JSON.stringify(all, "  "))


func is_full() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


func set_full(on: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED


func leave() -> void:
	updates.is_alive()
	keep_settings()
	world.save()
	world.mind = null # so nothing saves again on the way out
	get_tree().quit()


## Only the very first time.
func _say_hello() -> void:
	var l := Label.new()
	l.text = "W A S D  walk          Mouse  look around          H  menu"
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12, 0.8))
	l.add_theme_constant_override("outline_size", 7)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 60)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hands.add_child(l)
	l.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(l, "modulate:a", 0.95, 1.5).set_delay(1.0)
	t.tween_interval(11.0)
	t.tween_property(l, "modulate:a", 0.0, 2.0)
	t.tween_callback(l.queue_free)
	keep_settings()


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
	player.look_speed = settings.mouse
	filter.fine = 0.7 if settings.light > 0.5 else 1.0
	get_viewport().scaling_3d_scale = filter.fine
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
			KEY_F11: set_full(not is_full())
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
