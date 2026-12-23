class_name Ambience
extends Node3D
## What you hear when nothing special happens: the low hum of the tower, steps, purring, and now and then a few slow
## notes. Those come from tunes the animals found on the web. As long as they have found none, it's the little tune
## that belongs to this cat alone.

const PADS := 16
const COMES := 16.0             # seconds until all of the building song is there
const GOES := 24.0
const ENTERS := [0.0, 0.2, 0.46, 0.72] # when each of its layers comes in
const SAD := [0, 3, 5, 7, 10]

var humming := {}             # who is humming right now

var _world: World
var _drone := AudioStreamPlayer.new()
var _tower := AudioStreamPlayer3D.new()
var _pads: Array[AudioStreamPlayer] = []
var _next := 0
var _piece: Array = []        # what is still to come of the piece in the air, see music.gd
var _at := 0.0
var _last_kind := ""
var _wait := 14.0
var _band := AudioStreamPlayer.new()
var _built := 0.0             # how much of the building song is there
var _wanted := 0.0
var _since_built := 1e6
var _song_of := 0
var _baking := -1
var _walked := {}             # who -> metres since the last step
var _were := {}               # who -> where
var _purrs := {}              # who -> player
var _until_hum := {}
var _pressed := Vector2i.MAX  # the tile you're standing on


func setup(world: World) -> void:
	_world = world


func _ready() -> void:
	for p in PADS:
		_pads.append(AudioStreamPlayer.new())
		add_child(_pads[-1])
	add_child(_drone)
	add_child(_band)
	_drone.volume_db = -80.0
	_tower.unit_size = 2.6
	_tower.max_distance = 22.0
	_tower.volume_db = -80.0
	add_child(_tower)


func _process(delta: float) -> void:
	if _world.sounds.is_off() or _world.away or _world.mind == null:
		_hush()
		return
	_loops()
	var loud := _world.sounds.volume
	_drone.volume_db = linear_to_db(maxf(loud * _world.sounds.music * 0.10, 0.0001))
	_tower.volume_db = linear_to_db(maxf(loud * 0.22, 0.0001))
	_music(delta)
	_steps("you", _world.player.position, _world.player.stride(), 0.13, 0.5)
	_your_tiles()
	for who in _minds():
		_steps(who.whose, who.cat.position, 0.34, 0.05 if who.whose == "cat" else 0.07, 0.0)
		_purr(who, delta)
		_hum(who, delta)


func _minds() -> Array[CatMind]:
	var out: Array[CatMind] = [_world.mind]
	if _world.friend:
		out.append(_world.friend)
	return out


func _hush() -> void:
	_drone.volume_db = -80.0
	_tower.volume_db = -80.0
	_band.volume_db = -80.0
	for who: String in _purrs:
		_purrs[who].volume_db = -80.0


func _loops() -> void:
	if _drone.stream == null and not _drone.has_meta("asked"):
		_drone.set_meta("asked", true)
		_world.sounds.have("drone room", Sounds._bake_drone.bind([[55.0, 0.5, 1.0], [82.4, 0.3, 2.0], [110.3, 0.16, 3.0], [164.8, 0.05, 1.0]], 7.0), func(s: AudioStreamWAV) -> void:
			_drone.stream = s
			_drone.play())
		_world.sounds.have("drone tower", Sounds._bake_drone.bind([[98.0, 0.4, 2.0], [147.0, 0.2, 1.0], [392.0, 0.045, 3.0], [1176.0, 0.012, 5.0]], 5.0), func(s: AudioStreamWAV) -> void:
			_tower.stream = s
			_tower.position = Vector3(0, 1.6, 0)
			_tower.play())


# --- The notes in the air ---------------------------------------------------------------------

## The tune that belongs to somebody. Nobody else has this one, and it never changes.
static func own_tune(seed_value: int, sad := false) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := []
	var at := rng.randi_range(0, 4)
	for i in 7:
		var up: int = (SAD if sad else Sounds.SCALE)[posmod(at, 5)] + 12 * floori(at / 5.0)
		out.append([float(up), [1.0, 1.0, 1.5, 2.0, 0.5][rng.randi() % 5]])
		at = clampi(at + [-2, -1, -1, 1, 1, 2, 3][rng.randi() % 7], -2, 8)
	out[-1][1] = 3.0
	return out


## Everything they know by heart.
func known_tunes(who := "") -> Array:
	var out := []
	for item in _world.items:
		if item.get("tune") is Array and (who == "" or World.maker_of(item) == who):
			out.append(item.tune)
	return out


func _seed_of(who: String) -> int:
	return hash("%s %s" % [who, _world.style])


## Quiet pieces, one now and then. While the raccoon's song is there, they wait.
func _music(delta: float) -> void:
	_song(delta)
	if not _piece.is_empty():
		_at += delta
		while not _piece.is_empty() and _piece[0][0] <= _at:
			var n: Array = _piece.pop_front()
			if _world.sounds.music > 0.001:
				_ring(n[3], Sounds.pitch(n[1]), n[2] * (1.0 - _built), n[4])
		if _piece.is_empty():
			_wait = randf_range(14.0, 38.0) # it needs the quiet around it
		return
	_wait -= delta
	if _wait > 0.0 or _built > 0.02:
		return
	var now: Dictionary = _world.feelings.now
	var known := known_tunes()
	var from: Array = own_tune(_seed_of("cat"), now.joy < -0.2) if known.is_empty() or randf() < 0.3 else known[randi() % known.size()]
	var first := 0 if from.size() < 14 else randi() % (from.size() - 10)
	var could: Array = Music.KINDS.filter(func(k: String) -> bool: return k != _last_kind)
	if now.joy < -0.2:
		could.erase("stroll")
	_last_kind = could[randi() % could.size()]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_piece = Music.piece(_last_kind, from.slice(first, first + randi_range(8, 14)), rng, now.joy)
	_at = 0.0


## You asked for something else.
func another() -> void:
	_piece = []
	_wait = 1.5


func _ring(kind: String, hz: float, loud: float, long: float) -> void:
	while hz > (900.0 if kind == "pad" else 1500.0):
		hz *= 0.5
	while hz < 60.0:
		hz *= 2.0
	_world.sounds.have("%s %.1f %.1f" % [kind, hz, long], Sounds._bake_pad.bind(hz, long) if kind == "pad" else Music.bake_bell.bind(hz, long), func(s: AudioStreamWAV) -> void:
		var p := _pads[_next]
		_next = (_next + 1) % PADS
		p.stream = s
		p.volume_db = linear_to_db(maxf(_world.sounds.volume * _world.sounds.music * loud * 0.3, 0.0001))
		p.play())


# --- While something big goes up ----------------------------------------------------------------

## It comes in one layer after the other, and goes the same way. He may stop for a cup of tea: then most of it waits with him.
func _song(delta: float) -> void:
	var how_much := 0.0
	var him: CatMind = _world.friend
	if him and him.architect:
		how_much = him.architect.is_at_something_big()
	if how_much > 0.0:
		_since_built = 0.0
		_wanted = how_much
	else:
		_since_built += delta
		if _since_built > 16.0: # not for every little pause
			_wanted = 0.0
	_built = move_toward(_built, _wanted, delta / (COMES if _wanted > _built else GOES))
	if _built <= 0.0:
		if _band.playing and _since_built > 60.0:
			_band.stop()
		elif _band.playing:
			_band.stream_paused = true
		return
	var site: Dictionary = him.architect.what_he_builds() if him else {}
	var about: int = hash([site.get("id", 0), site.get("name", ""), _world.style])
	if about != _song_of and not site.is_empty() and not _band.playing:
		_song_of = about
		var known := known_tunes("raccoon") + known_tunes()
		var tune: Array = own_tune(_seed_of("raccoon")) if known.is_empty() or about % 3 == 0 else known[absi(about) % known.size()]
		_baking = WorkerThreadPool.add_task(func() -> void: _song_is_there.call_deferred(Music.bake_song(about, tune)))
	if not _band.playing:
		return
	_band.stream_paused = false
	var far: float = him.cat.position.distance_to(_world.player.position) if him else 0.0
	var near := lerpf(1.0, 0.35, smoothstep(22.0, 70.0, far))
	_band.volume_db = linear_to_db(maxf(_world.sounds.volume * _world.sounds.music * near * 0.5 * smoothstep(0.0, 0.5, _built), 0.0001))
	var band: AudioStreamSynchronized = _band.stream
	for i in Music.LAYERS:
		var here := smoothstep(ENTERS[i], ENTERS[i] + 0.28, _built)
		band.set_sync_stream_volume(i, linear_to_db(maxf(here, 0.0001)))


func _song_is_there(layers: Array[AudioStreamWAV]) -> void:
	WorkerThreadPool.wait_for_task_completion(_baking)
	_baking = -1
	var band := AudioStreamSynchronized.new()
	band.stream_count = Music.LAYERS
	for i in Music.LAYERS:
		band.set_sync_stream(i, layers[i])
		band.set_sync_stream_volume(i, -80.0)
	_band.stream = band
	_band.volume_db = -80.0
	_band.play()


func _exit_tree() -> void:
	if _baking >= 0:
		WorkerThreadPool.wait_for_task_completion(_baking)


# --- Steps ------------------------------------------------------------------------------------

func _steps(who: String, at: Vector3, stride: float, loud: float, hard: float) -> void:
	var was: Vector3 = _were.get(who, at)
	_were[who] = at
	var far := Vector2(at.x - was.x, at.z - was.z).length()
	if far > 2.0 or at.y > 0.25:
		return
	_walked[who] = _walked.get(who, 0.0) + far
	if _walked[who] > stride:
		_walked[who] = 0.0
		var spot := Vector2(at.x, at.z)
		var paved := _world.ground.is_paved(Vector2i((spot / Ground.CELL).round())) or not Flooring.under(_world.order.parts, spot).is_empty()
		_world.sounds.step(at, hard + (0.4 if paved else 0.0), loud)


## Somewhere the floor is a tune, written down. Walk over it and it plays.
func _your_tiles() -> void:
	var at := Vector2(_world.player.position.x, _world.player.position.z)
	var tile := Flooring.tile_under(at)
	if tile == _pressed or _world.player.position.y > 0.3:
		return
	_pressed = tile
	var f := Flooring.under(_world.order.parts, at)
	if f.get("how") != "tune":
		return
	var up := Flooring.note_at(f, tile)
	if up > -50.0:
		_world.sounds.note(_world.player.position, {"wood": 0.25, "bright": 0.75, "low": 0, "long": 0.75}, up, 0.75, 0.6)


# --- What comes out of them ---------------------------------------------------------------------

func _purr(who: CatMind, delta: float) -> void:
	var p: AudioStreamPlayer3D = _purrs.get(who.whose)
	if p == null:
		if who.cat.purr < 0.02:
			return
		p = AudioStreamPlayer3D.new()
		p.unit_size = 1.5
		p.max_distance = 9.0
		add_child(p)
		_purrs[who.whose] = p
		p.set_meta("loud", 0.0)
		_world.sounds.have("purr " + who.whose, Sounds._bake_purr.bind(who.whose), func(s: AudioStreamWAV) -> void:
			p.stream = s
			p.play())
	var loud: float = move_toward(p.get_meta("loud"), who.cat.purr, delta * 0.8)
	p.set_meta("loud", loud)
	p.position = who.cat.position + Vector3(0, 0.9, 0)
	p.pitch_scale = 0.94 + 0.12 * loud
	p.volume_db = linear_to_db(maxf(_world.sounds.volume * loud * 0.8, 0.0001))


## When its paws are busy and it's all right, it hums. Something it heard out there, or its own little tune.
func _hum(who: CatMind, delta: float) -> void:
	_until_hum[who.whose] = _until_hum.get(who.whose, randf_range(30.0, 90.0)) - delta
	if _until_hum[who.whose] > 0.0 or humming.has(who.whose):
		return
	_until_hum[who.whose] = randf_range(70.0, 200.0)
	var now: Dictionary = who.feelings.now
	if not who.doing in ["work", "draw", "floor", "pave", "carry", "tend", "wander"] or now.joy < 0.05 or now.calm < -0.1 or who.cat.position.distance_to(_world.player.position) > 18.0:
		return
	var known := known_tunes(who.whose)
	var tune: Array = own_tune(_seed_of(who.whose)) if known.is_empty() or randf() < 0.4 else known[randi() % known.size()]
	_sing(who, tune, 0.34, randi_range(5, 9))


## Not under its breath this time. A song for something.
func sing_aloud(who: CatMind) -> void:
	if humming.has(who.whose):
		return
	var known := known_tunes(who.whose)
	_sing(who, own_tune(_seed_of(who.whose)) if known.is_empty() else known[randi() % known.size()], 0.7, 16)


func _sing(who: CatMind, tune: Array, loud: float, many: int) -> void:
	humming[who.whose] = true
	var low := 0.0
	for n: Array in tune.slice(0, 9):
		if n[0] != Tune.REST:
			low = roundf((n[0] - 3.0) / 12.0) * 12.0
			break
	for n: Array in tune.slice(0, many):
		if not is_instance_valid(who) or who.words and not who.words.lines.is_empty() and who.words.lines[-1].age < 1.0: # it has something to say
			break
		if n[0] != Tune.REST:
			_world.sounds.call_out(who.cat.position + Vector3(0, 1.2, 0), who.whose, "hm", loud, clampf(pow(2.0, (n[0] - low - 5.0) / 12.0), 0.4, 2.2))
		await get_tree().create_timer(clampf(n[1], 0.5, 2.0) * 0.36).timeout
	humming.erase(who.whose)
