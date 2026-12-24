class_name Tongue
extends RefCounted
## How to talk to you. Each time it says something and you are near, it watches what you do: answer, come closer, stay, walk off. From
## that a small net learns which kind of words work on you: short ones or long ones, questions, jokes, about you, about itself, loud
## or sleepy, and how they begin. Nobody told it what you like. With somebody else it would talk differently.

const TONES := ["happy", "sad", "angry", "scared", "sleepy", "surprise", "idea", "question"]
const BEGINS := 12              # places for how a sentence begins
const LEARNS := 0.09
const WAITS := 22.0             # so long it waits for what you do
const KNOWS := 14               # so much it must have said before that changes how it talks
const NAMES := {"short": "short things", "long": "long things", "asks": "questions", "you": "things about you", "me": "things about itself", "laughs": "silly things", "happy": "happy things", "sad": "sad things", "angry": "angry things", "scared": "scared things", "sleepy": "sleepy things", "surprise": "surprised things", "idea": "ideas"}

var said := 0
var _w := PackedFloat32Array()
var _waiting := {}              # {"in", "left", "good", "far"}


func _init() -> void:
	_w.resize(size())


static func size() -> int:
	return 6 + TONES.size() + BEGINS + 1


static func _kinds() -> Array:
	return ["short", "long", "asks", "you", "me", "laughs"] + TONES


static func marks(text: String, tone: String) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(size())
	var low := " %s " % text.to_lower().replace("?", " ?").replace(".", " ").replace(",", " ")
	var many := low.split(" ", false).size()
	x[0] = 1.0 if many <= 5 else 0.0
	x[1] = clampf((many - 9) / 8.0, 0.0, 1.0)
	x[2] = 1.0 if text.contains("?") else 0.0
	x[3] = 1.0 if low.contains(" you ") or low.contains(" your ") or low.contains(" we ") else 0.0
	x[4] = 1.0 if low.contains(" i ") or low.contains(" my ") else 0.0
	x[5] = 1.0 if text.contains("!") or low.contains(" haha") or low.contains(" hehe") else 0.0
	var t := TONES.find(tone)
	if t >= 0:
		x[6 + t] = 1.0
	x[6 + TONES.size() + absi(hash(" ".join(low.split(" ", false).slice(0, 2)))) % BEGINS] = 0.7
	x[-1] = 1.0
	return x


## How well it thinks this goes down with you, -1 to 1.
func expects(text: String, tone := "") -> float:
	var x := marks(text, tone)
	var sum := 0.0
	for i in x.size():
		sum += _w[i] * x[i]
	return tanh(sum)


## It said this to you, far: how far away you are.
func says(text: String, tone: String, far: float) -> void:
	settles()
	_waiting = {"in": marks(text, tone), "left": WAITS, "good": 0.0, "far": far}


## You did something about it.
func you_did(how_good: float) -> void:
	if not _waiting.is_empty():
		_waiting.good = clampf(_waiting.good + how_good, -1.0, 1.0)


## far: how far away you are now.
func tick(delta: float, far: float) -> void:
	if _waiting.is_empty():
		return
	_waiting.left -= delta
	if _waiting.left > 0.0:
		return
	if far > _waiting.far + 5.0:
		you_did(-0.6)
	elif far < _waiting.far - 1.5:
		you_did(0.35)
	settles()


## That was what you did about it.
func settles() -> void:
	if _waiting.is_empty():
		return
	var x: PackedFloat32Array = _waiting["in"]
	var good: float = _waiting.good if _waiting.good != 0.0 else -0.1
	_waiting = {}
	var sum := 0.0
	for i in x.size():
		sum += _w[i] * x[i]
	var says_now := tanh(sum)
	var push := (good - says_now) * (1.0 - says_now * says_now) * LEARNS
	for i in x.size():
		_w[i] = _w[i] * 0.9995 + push * x[i]
	said += 1


## Out of several ways to say it, the ones that suit you better come up more often. All of them still do.
func one_of(ways: Array, chance: float) -> String:
	var sure := clampf(float(said - KNOWS) / 40.0, 0.0, 1.0)
	var sum := 0.0
	var pulls := ways.map(func(w: String) -> float: return exp(2.5 * sure * expects(w)))
	for p: float in pulls:
		sum += p
	var r := chance * sum
	for i in ways.size():
		r -= pulls[i]
		if r <= 0.0:
			return ways[i]
	return ways[-1]


## What it found out about talking to you: [kinds that work, kinds that don't], as it would call them.
func knows() -> Array:
	var kinds := _kinds()
	var works := []
	var fails := []
	if said < KNOWS:
		return [works, fails]
	for i in kinds.size():
		if NAMES.has(kinds[i]):
			if _w[i] > 0.12:
				works.append([kinds[i], _w[i]])
			elif _w[i] < -0.12:
				fails.append([kinds[i], -_w[i]])
	for list: Array in [works, fails]:
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return [works.map(func(r: Array) -> String: return NAMES[r[0]]), fails.map(func(r: Array) -> String: return NAMES[r[0]])]


func to_data() -> Dictionary:
	return {"w": Array(_w).map(func(v: float) -> float: return snappedf(v, 0.001)), "said": said}


func from_data(d: Variant) -> void:
	if d is Dictionary and d.get("w") is Array and d.w.size() == size() and d.w.all(func(v: Variant) -> bool: return v is float and is_finite(v) and absf(v) < 50.0) and d.get("said") is float:
		_w = PackedFloat32Array(d.w)
		said = clampi(int(d.said), 0, 1000000)
