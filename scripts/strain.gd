class_name Strain
extends Node
## How hard this computer is working to run the game, 0 to 1. Past FULL the cat stops adding to
## its world: it changes, moves and takes apart instead, and only makes something new where
## something old went. See CatMind._decide().

const FULL := 0.85
const EASY := 0.7             # it has to come down to this before the world counts as roomy again
const SLOW := 0.02            # how fast it believes a change, so one busy moment means nothing

var now := 0.0
var is_slow := false          # the computer has enough to do
var is_full := false          # that, or as many things as belong in this world are there
var pretend := -1.0           # for automatic checks

var most := 0:                # as many things as belong in this world, your choice when it was made. 0: as many as the computer can carry
	set(v):
		most = v
		count(_things)

const ALWAYS_THINGS := 40      # a world this empty has room even on a slow computer: it isn't slow because of them
const ALWAYS_BUILDINGS := 14

var buildings := Callable()    # how many there are

var _crowded := false
var _things := 0
var _views: Array[RID] = []
var _timer := 5.0             # starting up is always busy
var _began := 0
var _busy := 0.0              # milliseconds of our own work in each frame


## Runs first in every frame; the child runs last, so the time in between is ours.
func _ready() -> void:
	process_priority = -1000
	var last := Node.new()
	last.set_script(preload("res://scripts/strain_end.gd"))
	last.process_priority = 1000
	last.strain = self
	add_child(last)


func _process(delta: float) -> void:
	_began = Time.get_ticks_usec()
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	if _views.is_empty():
		_views = [get_viewport().get_viewport_rid()]
		for view: SubViewport in get_tree().root.find_children("*", "SubViewport", true, false):
			_views.append(view.get_viewport_rid())
		for view in _views:
			RenderingServer.viewport_set_measure_render_time(view, true)
	take_in(pretend if pretend >= 0.0 else _load())


func frame_done() -> void:
	_busy = lerpf(_busy, (Time.get_ticks_usec() - _began) / 1000.0, 0.1)


func take_in(level: float) -> void:
	now = lerpf(now, minf(level, 1.5), SLOW if pretend < 0.0 else 1.0)
	if now > FULL:
		is_slow = true
	elif now < EASY:
		is_slow = false
	_judge()


## How many things there are now. A few have to go before there's room again.
func count(things: int) -> void:
	_things = things
	if most <= 0 or things < most * 0.93:
		_crowded = false
	elif things >= most:
		_crowded = true
	_judge()


## Slow alone isn't full: whoever starts with nothing may always begin.
func _judge() -> void:
	is_full = _crowded or is_slow and (_things >= ALWAYS_THINGS or buildings.is_valid() and buildings.call() >= ALWAYS_BUILDINGS)


## The slower of the processor and the graphics card, as a share of the time there is for a frame.
func _load() -> float:
	if not get_window().has_focus():
		return now
	var rate := clampf(DisplayServer.screen_get_refresh_rate(), 30.0, 60.0) # 60 a second is plenty
	var cpu := _busy + RenderingServer.get_frame_setup_time_cpu()
	var gpu := 0.0
	for view in _views:
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
	var level := maxf(cpu, gpu) * rate / 1000.0
	# Whatever the clocks say, a picture that comes too slowly means it's too much.
	var fps := Engine.get_frames_per_second()
	if fps > 1.0 and fps < rate * 0.88:
		level = maxf(level, FULL * rate * 0.92 / fps)
	# The memory counts too, but only what this game takes.
	var memory := OS.get_memory_info()
	if memory.get("physical", -1) > 0:
		level = maxf(level, OS.get_static_memory_usage() / (memory.physical * 0.6))
	return level
