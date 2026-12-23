class_name Music
extends RefCounted
## Writes the music of this place. There are two kinds. Quiet pieces, a few notes with a lot of air between them: they are lists
## of notes, and ambience.gd plays them one by one. And the song that is there while the raccoon builds something big:
## that has a beat, so all of it is worked out at once, in four layers that can come and go on their own.
##
## Nothing here is a recording. The tunes in it are the ones they brought home from the web, or their own.

const KINDS := ["tune", "drift", "answer", "box", "stroll"]
## Chords that follow each other well: half steps above the ground note.
const WAYS := [
	[[0, 7, 14, 16], [9, 12, 16, 19], [5, 12, 16, 19], [7, 12, 14, 19]],
	[[5, 12, 16, 21], [4, 7, 12, 19], [2, 9, 12, 17], [7, 12, 14, 17]],
	[[0, 7, 12, 16], [10, 14, 17, 19], [5, 9, 12, 19], [0, 7, 14, 16]],
	[[0, 7, 11, 16], [4, 11, 14, 19], [5, 12, 16, 21], [5, 8, 12, 19]],
	[[9, 12, 16, 23], [5, 12, 16, 19], [0, 7, 14, 16], [7, 11, 14, 21]],
]
const LAYERS := 4               # ground, wood, taps, tune
const BARS := 16


# --- Quiet pieces -------------------------------------------------------------------------------

## A list of [seconds, half steps, how loud, "pad" or "bell", how long], in order. tune is [[half step, how long]], see tune.gd.
static func piece(kind: String, tune: Array, rng: RandomNumberGenerator, joy := 0.0) -> Array:
	var out := []
	var low := _low_of(tune, joy)
	var notes: Array = tune.filter(func(n: Array) -> bool: return n[0] != Tune.REST)
	if notes.is_empty():
		return out
	var way: Array = WAYS[rng.randi() % WAYS.size()]
	var ground: float = -12.0 + rng.randi_range(-3, 4)
	var at := 0.0
	match kind:
		"drift": # slow clouds of three or four notes
			for i in rng.randi_range(5, 8):
				var chord: Array = way[i % way.size()]
				for k in chord.size():
					out.append([at + k * rng.randf_range(0.35, 0.8), ground + chord[k], 0.62 - 0.08 * k, "pad", 5.5])
				if rng.randf() < 0.6:
					out.append([at + rng.randf_range(2.6, 4.0), ground + 24.0 + chord[rng.randi() % 3], 0.2, "bell", 2.6])
				at += rng.randf_range(4.6, 6.0)
		"answer": # somebody says something, and from further away it comes back
			var said: Array = notes.slice(0, rng.randi_range(4, 6))
			for turn in 3:
				var up: float = [0.0, 12.0, -5.0][turn]
				for n: Array in said:
					out.append([at, n[0] + low + up, [0.75, 0.32, 0.55][turn], "bell" if turn == 1 else "pad", 3.2])
					at += clampf(n[1], 0.5, 2.0) * 0.95
				out.append([at - 0.4, said[0][0] + low - 12.0, 0.5, "pad", 5.0])
				at += rng.randf_range(1.6, 2.6)
		"box": # a music box that runs down
			for i in notes.slice(0, 14).size():
				out.append([at, notes[i][0] + low + 12.0, 0.42, "bell", 2.2])
				if i % 4 == 0:
					out.append([at, notes[i][0] + low - 5.0, 0.24, "bell", 2.6])
					out.append([at + 0.05, notes[i][0] + low - 12.0, 0.36, "pad", 5.0])
				at += clampf(notes[i][1], 0.5, 1.5) * lerpf(0.5, 1.15, pow(i / 14.0, 2.0))
		"stroll": # hands in the pockets
			for bar in rng.randi_range(6, 9):
				var chord: Array = way[bar % way.size()]
				out.append([at, ground + chord[0], 0.55, "pad", 4.0])
				for k in [0, 1, 2, 3, 2, 1]:
					if rng.randf() < 0.82:
						out.append([at + 0.02, ground + 12.0 + chord[k], 0.2 + 0.06 * float(k == 0), "bell", 1.5])
					at += 0.44
				if bar % 2 == 1:
					var n: Array = notes[bar % notes.size()]
					out.append([at - 1.3, _into_scale(n[0]) + ground + 24.0, 0.24, "bell", 2.4])
		_: # only the tune
			for n: Array in tune:
				if n[0] != Tune.REST:
					out.append([at, n[0] + low, 0.8, "pad", 3.2])
					if rng.randf() < 0.22:
						out.append([at, n[0] + low - 12.0, 0.5, "pad", 3.2])
				at += clampf(n[1], 0.5, 3.0) * 1.2
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


## Lower when it's sad, higher when it's glad, wherever the tune was written.
static func _low_of(tune: Array, joy: float) -> float:
	var middle := 0.0
	var many := 0
	for n: Array in tune:
		if n[0] != Tune.REST:
			middle += n[0]
			many += 1
	return roundf((-5.0 + 5.0 * joy - middle / maxi(many, 1)) / 12.0) * 12.0


static func _into_scale(n: float) -> float:
	var best := 0.0
	for s: int in Sounds.SCALE:
		if absf(fposmod(n, 12.0) - s) < absf(fposmod(n, 12.0) - best):
			best = s
	return best


## Struck, and left to ring: soft, without any edge.
static func bake_bell(hz: float, long: float) -> AudioStreamWAV:
	var count := int(Sounds.RATE * long)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / Sounds.RATE
		var v := sin(TAU * hz * t) * exp(-t * 2.6 / long * 2.0) + 0.24 * sin(TAU * hz * 2.0 * t) * exp(-t * 9.0 / long) + 0.1 * sin(TAU * hz * 3.98 * t) * exp(-t * 26.0 / long)
		v *= minf(t * 140.0, 1.0) * minf((long - t) * 8.0, 1.0)
		data.encode_s16(i * 2, int(clampf(roundf(v * 0.6 * 220.0) / 220.0, -1.0, 1.0) * 30000.0))
	return Sounds._wav(data)


# --- The song while something big goes up -----------------------------------------------------------

## Four layers of the same length that go round and belong together. Takes a second or two, so do it on another thread.
static func bake_song(seed_value: int, tune: Array) -> Array[AudioStreamWAV]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var beat := 60.0 / rng.randf_range(98.0, 110.0)
	var step := int(beat / 4.0 * Sounds.RATE)   # a sixteenth
	var total := step * 16 * BARS
	var root := float(rng.randi_range(-5, 5))
	var swing := int(step * rng.randf_range(0.0, 0.22))
	var first: Array = WAYS[rng.randi() % WAYS.size()]
	var other: Array = WAYS[(WAYS.find(first) + rng.randi_range(1, WAYS.size() - 1)) % WAYS.size()]
	var layers: Array[PackedFloat32Array] = []
	for i in LAYERS:
		var empty := PackedFloat32Array()
		empty.resize(total)
		layers.append(empty)
	var made := {}
	var strike := func(layer: int, at: int, voice: String, semitones: float, loud: float) -> void:
		var key := "%s %.0f" % [voice, semitones]
		if not made.has(key):
			made[key] = _voice(voice, Sounds.pitch(semitones), beat)
		_add(layers[layer], made[key], posmod(at, total), loud)
	# Which of the sixteen steps the wood plays on: as evenly as that many go into sixteen, turned a little.
	var many: int = [7, 9, 10, 11][rng.randi() % 4]
	var turned := rng.randi_range(0, 3) * 2
	var walks: Array = [[0, 2, 1, 3], [0, 1, 2, 3, 2, 1], [3, 1, 2, 0], [0, 3, 1, 2, 3]][rng.randi() % 4]
	var motif := _motif(tune, rng)
	var clicks := [rng.randi_range(5, 7), rng.randi_range(9, 11), rng.randi_range(13, 15)]
	var walked := 0
	for bar in BARS:
		var part := bar / 4                     # A A B A
		var chord: Array = (other if part == 2 else first)[bar % 4]
		var begins := bar * 16 * step
		for k in chord.size():
			strike.call(0, begins + k * step / 3, "pad", root - 12.0 + chord[k], 0.15)
		for b: Array in [[0, 0.5], [6, 0.3], [10, 0.36]] + ([[14, 0.25]] if bar % 4 == 3 else []):
			strike.call(0, begins + b[0] * step, "bass", root - 24.0 + chord[0] + (12.0 if chord[0] < 0 else 0.0), b[1])
		for s in 16:
			var at := begins + s * step + (swing if s % 2 == 1 else 0)
			if posmod((s + turned) * many, 16) < many:
				strike.call(1, at, "wood", root + chord[walks[walked % walks.size()] % chord.size()] + (12.0 if part == 2 and s % 8 == 0 else 0.0), 0.3 if s % 4 == 0 else 0.21)
				walked += 1
			if s % 2 == 0:
				strike.call(2, at, "shake", 0.0, 0.055 if s % 4 == 0 else 0.1)
			if s in [0, 8] or (s == 11 and bar % 2 == 1):
				strike.call(2, at, "thump", 0.0, 0.42 if s != 11 else 0.25)
			if s in clicks and (bar + s) % 3 != 0: # somebody hammers along
				strike.call(2, at, "knock", float(posmod(s * 5, 7)), 0.13)
		if bar % 2 == 0 and bar != 14:
			var up := 7.0 if part == 2 else 0.0
			for n: Array in motif:
				if n[0] < (32 if part != 1 else 24):
					strike.call(3, begins + n[0] * step + (swing if n[0] % 2 == 1 else 0), "bell", root + 12.0 + n[1] + (up if n[0] < 16 else 0.0), n[2])
	var out: Array[AudioStreamWAV] = []
	for l in layers:
		out.append(_finished(l))
	return out


## A short phrase over two bars, from the tune it is given: [[sixteenth, half step, how loud]].
static func _motif(tune: Array, rng: RandomNumberGenerator) -> Array:
	var notes: Array = tune.filter(func(n: Array) -> bool: return n[0] != Tune.REST)
	var spots := [0, 3, 6, 8, 11, 14, 16, 19, 22, 24, 27]
	var out := []
	var first := rng.randi_range(0, maxi(notes.size() - 8, 0))
	for i in spots.size():
		if notes.is_empty() or (i % 3 == 2 and rng.randf() < 0.45) or rng.randf() < 0.14:
			continue
		out.append([spots[i], _into_scale(notes[(first + i) % notes.size()][0]) + (12.0 if rng.randf() < 0.15 else 0.0), 0.26 if spots[i] % 8 == 0 else 0.2])
	return out


static func _voice(what: String, hz: float, beat: float) -> PackedFloat32Array:
	var long: float = {"pad": beat * 4.6, "bass": beat * 1.4, "wood": 0.42, "bell": 1.3, "shake": 0.06, "thump": 0.24, "knock": 0.07}[what]
	var out := PackedFloat32Array()
	out.resize(int(Sounds.RATE * long))
	var soft := 0.0
	var before := 0.0
	var turn := 0.0
	for i in out.size():
		var t := float(i) / Sounds.RATE
		var v := 0.0
		match what:
			"pad": v = (sin(TAU * hz * t) + 0.5 * sin(TAU * hz * 1.004 * t) + 0.2 * sin(TAU * hz * 2.0 * t)) * pow(sin(PI * pow(t / long, 0.5)), 1.3)
			"bass": v = (sin(TAU * hz * t) + 0.3 * sin(TAU * hz * 2.0 * t) * exp(-t * 7.0)) * exp(-t * 3.4) * minf(t * 160.0, 1.0)
			"wood": v = (sin(TAU * hz * t) * exp(-t * 11.0) + 0.3 * sin(TAU * hz * 3.93 * t) * exp(-t * 34.0)) * minf(t * 500.0, 1.0)
			"bell": v = (sin(TAU * hz * t) * exp(-t * 4.2) + 0.2 * sin(TAU * hz * 2.0 * t) * exp(-t * 8.0)) * minf(t * 220.0, 1.0)
			"thump":
				turn += (48.0 + 70.0 * exp(-t * 34.0)) / Sounds.RATE
				v = sin(TAU * turn) * exp(-t * 14.0) * minf(t * 400.0, 1.0)
			"shake":
				soft = lerpf(soft, randf() - 0.5, 0.55)
				v = (soft - before) * 2.2 * sin(PI * t / long)
				before = soft
			"knock":
				soft = lerpf(soft, randf() - 0.5, 0.35)
				v = (sin(TAU * (520.0 + 38.0 * hz / 261.6) * t) + soft) * exp(-t * 70.0) * minf(t * 900.0, 1.0)
		out[i] = v * minf((long - t) * 60.0, 1.0)
	return out


static func _add(to: PackedFloat32Array, sound: PackedFloat32Array, at: int, loud: float) -> void:
	var size := to.size()
	for i in sound.size():
		var k := at + i
		if k >= size:           # what still rings at the end is heard at the beginning
			k -= size
		to[k] += sound[i] * loud


static func _finished(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := samples[i]
		data.encode_s16(i * 2, int(roundf(v / (1.0 + 0.35 * absf(v)) * 220.0) / 220.0 * 30000.0) if absf(v) < 1.6 else int(signf(v) * 30000.0))
	return Sounds._wav(data, true)
