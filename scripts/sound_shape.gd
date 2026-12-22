class_name SoundShape
extends RefCounted
## What a sound looks like: it stands upright like something turned on a lathe. It begins at the bottom and
## ends at the top. Where it was loud, or high, it is wide.

const TALL := 24
const WIDE := 8.0


## data: a recording, as sounds.gd keeps it (8 bits, one after the other). Empty if there's nothing to see.
static func of_recording(data: PackedByteArray, name: String, colors: Array) -> Dictionary:
	if data.size() < TALL * 8:
		return {}
	var loud: Array[float] = []
	var high: Array[float] = []
	var each := data.size() / TALL
	for y in TALL:
		var sum := 0.0
		var turns := 0
		var before := 0
		for i in range(y * each, (y + 1) * each):
			var v := data.decode_s8(i)
			sum += v * v
			if v != 0:
				turns += int(before != 0 and signi(v) != before)
				before = signi(v)
		loud.append(sqrt(sum / each))
		high.append(float(turns) / each)
	return _turned(loud, high, name, colors)


## tune: as in tune.gd. Long notes are thick rings, and a rest is a thin place.
static func of_tune(tune: Array, name: String, colors: Array) -> Dictionary:
	var long := 0.0
	var low := INF
	for n: Array in tune:
		long += n[1]
		if n[0] != Tune.REST:
			low = minf(low, n[0])
	if long <= 0.0 or low == INF:
		return {}
	var wide: Array[float] = []
	var high: Array[float] = []
	var at := 0
	var until: float = tune[0][1]
	for y in TALL:
		var now := (y + 0.5) / TALL * long
		while until < now and at < tune.size() - 1:
			at += 1
			until += tune[at][1]
		var rest: bool = tune[at][0] == Tune.REST
		wide.append(0.0 if rest else tune[at][0] - low + 3.0)
		high.append(0.0 if rest else tune[at][0] - low)
	return _turned(wide, high, name, colors)


static func _turned(wide: Array[float], high: Array[float], name: String, colors: Array) -> Dictionary:
	var most: float = wide.max()
	var least: float = high.min()
	var top: float = high.max()
	if most <= 0.0:
		return {}
	var cells := {}
	for y in TALL:
		var r := maxf(roundf(wide[y] / most * WIDE), 1.0)
		var color := clampi(int((high[y] - least) / maxf(top - least, 0.0001) * 5.99), 0, 5)
		var reach := ceili(r)
		for x in range(-reach, reach + 1):
			for z in range(-reach, reach + 1):
				if x * x + z * z <= (r + 0.4) * (r + 0.4):
					cells[Vector3i(x, y + 1, z)] = color
	for x in range(-5, 6): # something to stand on
		for z in range(-5, 6):
			if x * x + z * z <= 30:
				cells[Vector3i(x, 0, z)] = 3
	return Design.settled(cells, name, colors)
