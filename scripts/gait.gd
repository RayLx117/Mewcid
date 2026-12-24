class_name Gait
extends RefCounted
## How fast an animal goes somewhere. Mostly it walks. When it wants to be there soon, it runs: a cat flat out and not for long, a raccoon
## slower, humping along, but for a good while. Then it's out of breath and has to walk until it has some again. It slows down before a
## corner and before it arrives, as anybody has to who is that fast. What the running looks like is in cat.gd.

const BUILD := {"cat": {"fast": 5.6, "breath": 9.0}, "raccoon": {"fast": 4.4, "breath": 16.0}} # metres a second, and for how many seconds
const BACK := 24.0             # seconds until it has all its breath again
const STARTS := 7.0            # how quickly it gets fast, and slow
const STOPS := 9.0
const FAR := 4.5               # metres that are worth it
## How much it wants to be there, by where it's off to. What isn't in here can wait a little.
const SOON := {"visit_go": 0.45, "follow_go": 0.75, "bring_go": 0.7, "fetch_go": 0.5, "feast_go": 0.8, "host_go": 0.6, "want_go": 0.45, "game_go": 0.6, "tap_go": 0.35, "check_go": 0.4, "revisit_go": 0.2, "knock_go": 0.4,
	"raise_go": 0.3, "ribbon_go": 0.5, "up_go": 0.2, "mech_go": 0.5, "play_go": 0.35, "show_go": 0.55, "lift_go": 0.35}
## Where nobody runs: it's about the way, or somebody has to keep up.
const SLOWLY := ["stroll_go", "lead_go", "bed_go", "ride_go", "ride_to", "ride_back", "pace", "look_on_go", "look_in_go", "admire", "pave", "pave_go", "measure_out", "tea_go", "water_go"]

var runs := false              # on this way
var breath := 1.0
var sprints := 0               # how often it ran
var _winded := false
var _now := 0.0                # metres a second it could go right now. 0: it's walking
var _zooms := false
var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


func fast() -> float:
	return BUILD["raccoon" if _m.whose == "raccoon" else "cat"].fast * clampf(0.8 + 0.2 * _m._look.walk, 0.85, 1.1)


func walks() -> float:
	return CatMind.SPEED * _m._look.walk * _m.hurry


## It sets out. Does it run?
func sets_out(to: Vector2) -> void:
	var far := _m._here().distance_to(to)
	var was := runs
	runs = false
	_zooms = false
	if far < FAR or SLOWLY.has(_m.doing) or _m.hurry != 1.0 or _winded:
		return
	runs = _m._rng.randf() < urge(far)
	if runs and _m.doing == "wander":
		_zooms = true
	if runs and not was:
		sprints += 1


## 0 to 1: how badly it wants to be there.
func urge(far: float) -> float:
	var f := _m.feelings
	var n: Dictionary = f.now
	var spirit: float = 0.3 * n.energy + 0.2 * n.joy + 0.15 * n.interest
	if n.safety < -0.25: # away from here
		return 1.0
	if _m.doing == "wander": # for no reason at all. Cats do that
		return clampf(spirit - 0.25, 0.0, 0.35) * (1.6 if _m.whose == "cat" else 0.6)
	var you := _m._player
	if _m.doing == "follow_go" and Vector2(you.velocity.x, you.velocity.z).length() > 3.4: # you run, so it runs
		return 1.0
	var soon: float = SOON.get(_m.doing, 0.1)
	if soon >= 0.2:
		soon += clampf((far - FAR) * 0.02, 0.0, 0.35)
	if _m.doing in ["visit_go", "follow_go"]:
		soon += 0.25 * f.you.warmth - 0.4 * f.you.hurt
	return clampf(soon + spirit - (0.3 if _m._carried != null else 0.0) - 0.35 * maxf(-n.energy, 0.0), 0.0, 1.0)


## What it does on the whole way, about, in metres a second. That's what it reckons with when it looks for the quickest one.
func on_average(far: float) -> float:
	if not runs or _winded or far <= 0.1:
		return walks()
	var b: Dictionary = BUILD["raccoon" if _m.whose == "raccoon" else "cat"]
	var quick := minf(far, breath * b.breath * fast())
	return far / (quick / fast() + (far - quick) / walks())


## Every step on its way. How fast it goes, in metres a second.
func goes(delta: float, route: PackedVector2Array) -> float:
	var slow := walks()
	if not runs or _m.hurry != 1.0:
		_now = maxf(_now - STOPS * delta, 0.0)
		_breathes(delta)
		return maxf(slow, _now)
	var to := fast()
	if _winded:
		to = slow
		_breathes(delta)
	else:
		var here := _m._here()
		var left := 0.0
		for i in mini(route.size(), 4): # as fast as it can still stop, or turn
			left += here.distance_to(route[i])
			var turn := PI
			if i + 1 < route.size():
				turn = absf((route[i] - here).angle_to(route[i + 1] - route[i]))
			var there := lerpf(fast(), slow, clampf((turn - 0.15) / 0.8, 0.0, 1.0))
			to = minf(to, sqrt(there * there + 2.0 * STOPS * 0.75 * maxf(left - 0.25, 0.0)))
			here = route[i]
		if _m.senses.distance < 2.2: # not into your legs
			to = minf(to, slow * 1.5)
		if _now > slow * 1.4:
			breath -= delta / BUILD["raccoon" if _m.whose == "raccoon" else "cat"].breath
			if breath <= 0.0:
				breath = 0.0
				_winded = true
				_m.feelings.now.energy = maxf(_m.feelings.now.energy - 0.03, -1.0)
				_out_of_breath()
	_now = move_toward(maxf(_now, slow * 0.8), maxf(to, slow), delta * (STARTS if to > _now else STOPS))
	return maxf(_now, slow)


func is_fast() -> bool:
	return _now > walks() * 1.4


## Not on its way: it stands, and gets its breath back.
func rests(delta: float) -> void:
	if _now > 0.0 and _zooms and is_fast():
		_zoomed()
	_now = 0.0
	_breathes(delta)


## It ran into something.
func bumps() -> void:
	_now = 0.0


func _breathes(delta: float) -> void:
	breath = minf(breath + delta / BACK, 1.0)
	if breath > 0.55:
		_winded = false


func _out_of_breath() -> void:
	if _m.senses.distance < 9.0 and _m.senses.ready_for("out of breath", 240.0):
		_m.feelings.say("wait, i'm tired.|phew, i need a break." if _m.whose == "cat" else "phew! i have short legs.|wait for me! i can't run that long.", "plain", 0.6)


func _zoomed() -> void:
	_zooms = false
	if _m.whose == "cat" and _m.senses.ready_for("it just ran", 900.0):
		_m.feelings.feel("it ran for no reason", {"joy": 0.15, "energy": -0.03}, "I had to run. There was nothing there and nothing behind me. My legs had an idea and I went with them.|I ran from there to here as fast as I could. Nobody asked. It was important.")


## The same on the ways high up, where it goes from point to point: [[Vector3, is that a lift], ...]
func up_there(delta: float, path: Array, i: int, slow: float) -> float:
	var left := 0.0
	var at := Vector3(_m.cat.position.x, _m.cat.level, _m.cat.position.z)
	for k in range(i, mini(i + 8, path.size())):
		if path[k][1]:
			break
		left += at.distance_to(path[k][0])
		at = path[k][0]
	var to := slow
	if left > 5.0 and not _winded and (runs or path.size() - i > 14 and breath > 0.9):
		runs = true
		to = fast() * 0.8
		breath -= delta / BUILD["raccoon" if _m.whose == "raccoon" else "cat"].breath
		_winded = breath <= 0.0
	else:
		_breathes(delta)
	_now = move_toward(maxf(_now, slow), to, delta * (STARTS if to > _now else STOPS))
	return _now
