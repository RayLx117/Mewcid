extends Node3D
## The world: connects the player, the cat and the filter, and holds the look settings.

const DEFAULTS := {
	"pace": 1.0,
	"their_search": 0.0,
	"your_search": 2.0,
	"safe_search": 0.0,
	"clever_talk": 1.0,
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
	"calm": 0.0,
	"doings": 1.0,
	"lit": 0.0,                 # it was made lighter by itself once, or you have chosen
}
const KEPT := "user://settings.json"
const LINE_SPEED := 0.5

var settings := DEFAULTS.duplicate()

var hands: YourHands
var carrying: Carrying
var wheel: Wheel
var chat: Chat
var e_box: EBox
var asking: Asking
var watching: Watching
var third: ThirdView
var updates := Updates.new()

var _time := 0.0
var _slow_for := 0.0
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


func _enter_tree() -> void:
	Ahead.begin()
	Cards.born_with = Services.pretend # out there it finds everything itself
	if SurfTest.is_wanted():
		SurfTest.prepare()
	if OS.has_feature("template") and DisplayServer.get_name() != "headless":
		World.live_beside(OS.get_executable_path().get_base_dir())
	PixelFont.put_everywhere()
	_fit_the_words()
	get_window().size_changed.connect(_fit_the_words)


## What is in front of the picture is as big on every screen. Only in half steps: the dots of the letters are two
## wide, so they stay straight.
func _fit_the_words() -> void:
	var step := maxf(1.0, floorf(get_window().size.y / 720.0 * 2.0) * 0.5)
	if get_window().content_scale_factor != step:
		get_window().content_scale_factor = step


func _ready() -> void:
	floor_mat.set_shader_parameter("mirror_mask", filter.mirrored_picture())
	floor_mat.set_shader_parameter("laid_floors", world.floors.texture)
	cat.set_mask(filter.painted_picture())
	world.setup(player, cat, mind)
	hands = YourHands.new()
	hands.name = "Hands"
	add_child(hands)
	carrying = Carrying.new()
	carrying.name = "Carrying"
	add_child(carrying)
	wheel = Wheel.new()
	wheel.name = "Wheel"
	add_child(wheel)
	chat = Chat.new()
	chat.name = "Chat"
	add_child(chat)
	asking = Asking.new()
	asking.name = "Asking"
	add_child(asking)
	add_child(Doings.new())
	world.asking = asking
	e_box = EBox.new()
	e_box.name = "EBox"
	add_child(e_box)
	watching = Watching.new()
	watching.name = "Watching"
	add_child(watching)
	third = ThirdView.new()
	third.name = "Third"
	add_child(third)
	_remember_settings()
	apply_settings()
	set_filter(true)
	show_menu(false)
	updates.setup(self)
	add_child(updates)
	if SurfTest.is_wanted():
		add_child(SurfTest.new(self))
	updates.come_back()
	if world.away:
		var time := Away.new(self, world.gone_for)
		time.over.connect(func() -> void:
			VoxelPiece.skip_meshes = false
			if get_tree().current_scene == self:
				get_tree().reload_current_scene())
		add_child(time)
	elif Menu.first:
		panel.open_front(true)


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
		if was.get("sound") is float and was.get("music") is float: # as loud as it was, in every world
			world.sounds.volume = was.sound
			world.sounds.music = was.music
		if was.get("computer_sound") is float:
			Speaker.volume = was.computer_sound
		if was.get("full") == true:
			set_full(true)
	else:
		keep_settings()


func keep_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var file := FileAccess.open(KEPT, FileAccess.WRITE)
	if file:
		var all := settings.duplicate()
		all.full = is_full()
		all.look = 2
		all.sound = world.sounds.volume
		all.music = world.sounds.music
		all.computer_sound = Speaker.volume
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
	Web.yours_is = Web.SEARCH.keys()[clampi(int(settings.your_search), 0, 2)]
	Web.careful = settings.safe_search > 0.5
	Web.theirs = Web.THEIRS[clampi(int(settings.their_search), 0, 1)]
	world.ask_web.when = clampi(int(settings.clever_talk), 0, 2)
	Engine.max_fps = 60 if settings.calm > 0.5 else 0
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
	if player.seated and not watching.on:
		return
	if panel.front:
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
	var eye := world.viewer()
	floor_mesh.position = Vector3(eye.x, 0, eye.z) # it never ends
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
	_fringe = lerpf(_fringe, 0.3 if (player.seated and not watching.on) or (panel.visible and not panel.front) or $Journal._open else 1.0, 1.0 - exp(-4.0 * delta))
	finish.material.set_shader_parameter("fringe", settings.fringe * _fringe)
	finish.material.set_shader_parameter("mood", _mood)
	world.computer.mood = Color(_mood.r, _mood.g, _mood.b, minf(_mood.a * 1.6, 0.75))
	RenderingServer.global_shader_parameter_set("fx_time", _time)
	RenderingServer.global_shader_parameter_set("shift_time", _shift_time)
	finish.material.set_shader_parameter("t", _time)
	_goes_easy(delta)


## A computer that can't keep up gets the lighter picture, once. If you don't like that, it stays as you want it.
func _goes_easy(delta: float) -> void:
	if settings.lit > 0.5 or world.away or DisplayServer.get_name() == "headless":
		return
	_slow_for = _slow_for + delta if world.strain.is_slow else 0.0
	if _slow_for < 12.0:
		return
	settings.lit = 1.0
	if settings.light < 0.5:
		settings.light = 1.0
		apply_settings()
		chat._put("", "This computer has a lot to do, so the picture is a little lighter now. You can change that in the menu under Picture.")
	keep_settings()
