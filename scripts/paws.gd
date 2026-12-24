class_name Paws
extends RefCounted
## What its arm knows about throwing. At first it has a wrong idea of how hard is hard, each in its own way. After every throw it sees
## where the thing came down, and knows one thing more: *that* hard gets it *there*. So it gets better by missing, and it learns
## what heavy things and wind do to a throw without anybody telling it that they do anything.

const LEARNS := 0.35
const KEEPS := 60

var hard := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0]) # how hard for: always, how far, how heavy, both, wind from the front
var aside := 0.0                # how much it aims against the wind from the side
var misses: Array = []          # how far off, the latest last
var first := 0.0                # and the first few of all, on average
var throws := 0


func _init(number := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("paws %d" % number)
	hard[1] = [0.55, 1.6][rng.randi() % 2] + rng.randf_range(-0.12, 0.12)
	hard[0] = rng.randf_range(-0.05, 0.05)


static func _sees(far: float, heavy: float, wind: float) -> PackedFloat32Array:
	return PackedFloat32Array([0.3, far / 6.0, heavy - 1.0, (heavy - 1.0) * far / 6.0, wind * far / 6.0])


func _how_hard(x: PackedFloat32Array) -> float:
	var sum := 0.0
	for i in x.size():
		sum += hard[i] * x[i]
	return clampf(sum, 0.1, 6.0)


## How a throw really goes. That is how the world is, it only finds out.
static func flies(push: float, aims: float, heavy: float, wind: Vector2) -> Vector2:
	var far := push * 6.0 / heavy * (1.0 - 0.3 * wind.x)
	return Vector2(far, aims + 0.12 * wind.y * far)


## It throws at something. from, to: on the ground. wind: what blows there. Returns where it comes down.
func throw(from: Vector2, to: Vector2, heavy: float, blows: Vector2, tremble: float, rng: RandomNumberGenerator) -> Vector2:
	var ahead := (to - from).normalized()
	var far := from.distance_to(to)
	var wind := Vector2(-blows.dot(ahead), blows.dot(ahead.orthogonal())) # from the front, from the side
	var push := _how_hard(_sees(far, heavy, wind.x)) * (1.0 + rng.randfn(0.0, 0.05 + 0.08 * tremble))
	var lands := flies(push, -aside * wind.y * far + rng.randfn(0.0, 0.12 + 0.2 * tremble), heavy, wind)
	# What it knows now: this hard, in this wind, gets something this heavy to there.
	var x := _sees(lands.x, heavy, wind.x)
	var wrong := push - _how_hard(x)
	var big := 0.05
	for v: float in x:
		big += v * v
	for i in x.size():
		hard[i] += LEARNS * wrong * x[i] / big
	if absf(wind.y) > 0.1:
		aside = clampf(aside + LEARNS * lands.y / (wind.y * maxf(far, 1.0)), -1.0, 1.0)
	var miss := Vector2(lands.x - far, lands.y).length()
	throws += 1
	if throws <= 4:
		first += miss / 4.0
	misses.append(snappedf(miss, 0.01))
	misses = misses.slice(-KEEPS)
	return from + ahead * lands.x + ahead.orthogonal() * lands.y


## How far off it is by now, or -1 if it hardly ever threw anything.
func off() -> float:
	var last := misses.slice(-6)
	return last.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / last.size() if throws >= 8 else -1.0


func to_data() -> Dictionary:
	return {"hard": Array(hard), "aside": aside, "misses": misses.duplicate(), "first": first, "throws": throws}


func from_data(d: Variant) -> void:
	if not d is Dictionary or not d.get("hard") is Array or d.hard.size() != hard.size() or not d.hard.all(NerveNet.is_number) or not d.get("misses") is Array or not d.misses.all(NerveNet.is_number):
		return
	hard = PackedFloat32Array(d.hard)
	aside = clampf(d.aside, -1.0, 1.0) if NerveNet.is_number(d.get("aside")) else 0.0
	misses = d.misses.slice(-KEEPS)
	first = d.first if NerveNet.is_number(d.get("first")) else 0.0
	throws = clampi(int(d.throws), 0, 1000000) if d.get("throws") is float and is_finite(d.throws) else 0
