class_name Ambience
extends Node3D
## What you hear when nothing special happens: the low hum of the tower, steps, purring, and now and then a few slow
## notes. Those come from tunes the animals found on the web. As long as they have found none, it's the little tune
## that belongs to this cat alone.

const PADS := 5
const SAD := [0, 3, 5, 7, 10]

var humming := {}             # who is humming right now

var _world: World
var _drone := AudioStreamPlayer.new()
var _tower := AudioStreamPlayer3D.new()
var _pads: Array[AudioStreamPlayer] = []
var _next := 0
var _tune: Array = []         # what is still to come of the tune in the air
var _low := 0.0
var _wait := 14.0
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
	_steps("you", _world.player.position, 0.75, 0.13, 0.5)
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


func _music(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var now: Dictionary = _world.feelings.now
	if _tune.is_empty():
		var known := known_tunes()
		var from: Array = own_tune(_seed_of("cat"), now.joy < -0.2) if known.is_empty() or randf() < 0.3 else known[randi() % known.size()]
		var first := 0 if from.size() < 12 else randi() % (from.size() - 8)
		_tune = from.slice(first, first + randi_range(6, 12))
		var middle := 0.0
		var many := 0
		for n: Array in _tune:
			if n[0] != Tune.REST:
				middle += n[0]
				many += 1
		# Lower when it's sad, higher when it's glad, wherever the tune was written.
		_low = roundf((-5.0 + 5.0 * now.joy - middle / maxi(many, 1)) / 12.0) * 12.0
		_wait = 0.2
		return
	var n: Array = _tune.pop_front()
	var slow := 1.35 - 0.35 * clampf(now.interest, -1.0, 1.0)
	if n[0] != Tune.REST and _world.sounds.music > 0.001:
		_pad(Sounds.pitch(n[0] + _low), 0.8 - 0.3 * maxf(-now.joy, 0.0))
		if randf() < 0.22:
			_pad(Sounds.pitch(n[0] + _low - 12.0), 0.5)
	_wait = clampf(n[1], 0.5, 3.0) * slow
	if _tune.is_empty():
		_wait = randf_range(18.0, 55.0) # mostly it's quiet


func _pad(hz: float, loud: float) -> void:
	hz = clampf(hz, 60.0, 900.0)
	_world.sounds.have("pad %.1f" % hz, Sounds._bake_pad.bind(hz, 3.2), func(s: AudioStreamWAV) -> void:
		var p := _pads[_next]
		_next = (_next + 1) % PADS
		p.stream = s
		p.volume_db = linear_to_db(maxf(_world.sounds.volume * _world.sounds.music * loud * 0.3, 0.0001))
		p.play())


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
