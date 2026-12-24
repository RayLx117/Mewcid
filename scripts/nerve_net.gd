class_name NerveNet
extends RefCounted
## A small net of nerves: some numbers go in, a few cells in the middle, one answer from -1 to 1 comes out. It learns by being told how it
## really was, a little each time, and keeps what it lived through to go through it again. Used by gut.gd and eye.gd.

const LEARNS := 0.12
const LIVED := 160              # so many things it remembers well enough to go through them again
const AGAIN := 6                # each time something ends, it also thinks of so many others

var ins := 0
var middle := 0
var _in: Array = []             # weights from what goes in to the middle, a row for each in the middle
var _out := PackedFloat32Array()  # and from the middle to the end
var _lived: Array = []          # [what went in, how it was]


func _init(many_in: int, many_middle: int, born: int) -> void:
	ins = many_in
	middle = many_middle
	var rng := RandomNumberGenerator.new()
	rng.seed = born
	for i in middle:
		var row := PackedFloat32Array()
		for k in ins:
			row.append(rng.randfn(0.0, 0.35))
		_in.append(row)
		_out.append(rng.randfn(0.0, 0.1))
	_out.append(0.0)


func _middle(x: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for row: PackedFloat32Array in _in:
		var sum := 0.0
		for i in x.size():
			sum += row[i] * x[i]
		out.append(tanh(sum))
	return out


func _end(mid: PackedFloat32Array) -> float:
	var sum := _out[middle]
	for i in middle:
		sum += _out[i] * mid[i]
	return tanh(sum)


func says(x: PackedFloat32Array) -> float:
	return _end(_middle(x))


## Bends towards how it really was. Returns how far off it had been.
func learn(x: PackedFloat32Array, was: float, much := 1.0) -> float:
	var mid := _middle(x)
	var said := _end(mid)
	var wrong := was - said
	var push := wrong * (1.0 - said * said) * LEARNS * much
	for i in middle:
		var back := push * _out[i] * (1.0 - mid[i] * mid[i])
		_out[i] += push * mid[i]
		var row: PackedFloat32Array = _in[i]
		for k in x.size():
			row[k] += back * x[k]
		_in[i] = row
	_out[middle] += push
	return wrong


## It lived through this, and a few older things come to its mind along with it. Without those it would only ever know what was last.
func lives(x: PackedFloat32Array, was: float, rng: RandomNumberGenerator = null) -> float:
	var wrong := learn(x, was)
	_lived.append([x, was])
	if _lived.size() > LIVED:
		_lived.remove_at(rng.randi() % (LIVED / 2) if rng else 0)
	goes_through(AGAIN, rng)
	return wrong


## Asleep, too: it goes through what it lived, and that's when most of it sinks in.
func goes_through(many: int, rng: RandomNumberGenerator = null) -> void:
	for i in mini(many, _lived.size() * 4):
		var one: Array = _lived[(rng.randi() if rng else randi()) % _lived.size()]
		learn(one[0], one[1])


func to_data() -> Dictionary:
	return {"in": _in.map(_short), "out": _short(_out), "lived": _lived.map(func(one: Array) -> Array: return [_short(one[0]), snappedf(one[1], 0.001)])}


static func _short(row: PackedFloat32Array) -> Array:
	return Array(row).map(func(v: float) -> float: return snappedf(v, 0.001))


static func is_number(v: Variant) -> bool:
	return v is float and is_finite(v) and absf(v) < 100.0


## How often something happened, or when. That can be a lot.
static func is_count(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v) and v >= 0.0 and v < 1e9


## false if that isn't one of this kind. It stays as it was born, then.
func from_data(d: Variant) -> bool:
	if not d is Dictionary or not d.get("in") is Array or d["in"].size() != middle or not d.get("out") is Array or d.out.size() != middle + 1:
		return false
	var fits := func(row: Variant) -> bool: return row is Array and row.size() == ins and row.all(is_number)
	if not d["in"].all(fits) or not d.out.all(is_number):
		return false
	_in = d["in"].map(func(row: Array) -> PackedFloat32Array: return PackedFloat32Array(row))
	_out = PackedFloat32Array(d.out)
	_lived = []
	for one: Variant in d.lived if d.get("lived") is Array else []:
		if one is Array and one.size() == 2 and fits.call(one[0]) and is_number(one[1]) and _lived.size() < LIVED:
			_lived.append([PackedFloat32Array(one[0]), one[1]])
	return true
