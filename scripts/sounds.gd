class_name Sounds
extends Node3D
## Every sound in this world. They are made the way the pictures are: out of blocks. A tone goes up
## and down in steps, and a sound from outside is squared off until it belongs here.
##
## Each thing has a voice of its own, worked out from its colors and its size, so the same tune sounds different
## on a whale and on a teapot.

const RATE := 22050
const VOICES := 14            # at once
const SCALE := [0, 2, 4, 7, 9]   # five notes that go with each other, whatever happens
const LONGEST := 4.0          # seconds of a sound from outside

static var folder := "user://world/kept"

var volume := 0.7:
	set(value):
		volume = clampf(value, 0.0, 1.0)
var music := 0.5:             # the slow notes in the air
	set(value):
		music = clampf(value, 0.0, 1.0)
var played := 0               # how many so far, for checks

var _players: Array[AudioStreamPlayer3D] = []
var _next := 0
static var _tones := {}
var _kept := {}               # id -> AudioStreamWAV


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 3.2
		p.max_distance = 26.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
		p.attenuation_filter_cutoff_hz = 6500.0
		add_child(p)
		_players.append(p)


# --- Voices -------------------------------------------------------------------------------

## {"wood": how hollow, "bright": how sharp, "low": semitones, "long": seconds}
static func voice_of(item: Dictionary) -> Dictionary:
	var c := Order.tone_of(item) if item.has("colors") or item.has("color") else Color(0.5, 0.5, 0.6)
	var big: float = clampf(item.get("tall", 1.2), 0.3, 3.0)
	return {"wood": snappedf(clampf(1.0 - c.s, 0.0, 1.0), 0.25), "bright": snappedf(clampf(c.v, 0.1, 1.0), 0.25), "low": roundi(lerpf(12.0, -17.0, (big - 0.3) / 2.7)), "long": snappedf(lerpf(0.35, 1.1, (big - 0.3) / 2.7), 0.25)}


const CAT := {"wood": 0.25, "bright": 0.5, "low": 7, "long": 0.25}


static func tone(voice: Dictionary, hz: float, long: float) -> AudioStreamWAV:
	hz = clampf(hz, 28.0, 3200.0)
	var key := "%s %s %.1f %.2f" % [voice.wood, voice.bright, hz, long]
	if _tones.has(key):
		return _tones[key]
	return _keep_tone(key, _bake_tone(voice, hz, long))


static func _keep_tone(key: String, sound: AudioStreamWAV) -> AudioStreamWAV:
	if _tones.size() > 260:
		_tones.clear()
	_tones[key] = sound
	return sound


static func _bake_tone(voice: Dictionary, hz: float, long: float) -> AudioStreamWAV:
	var count := int(RATE * long)
	var data := PackedByteArray()
	data.resize(count * 2)
	var parts := []               # [times the pitch, how loud, how fast it fades]
	parts.append([1.0, 1.0, 3.2])
	parts.append([3.0 if voice.wood > 0.5 else 2.0, 0.34 * voice.bright, 6.0])
	parts.append([5.0 if voice.wood > 0.5 else 4.0, 0.2 * voice.bright, 10.0])
	parts.append([6.27, 0.13 * (1.0 - voice.wood), 16.0])
	for i in count:
		var t := float(i) / RATE
		var step := floorf(t * 40.0) / 40.0   # it fades in steps
		var v := 0.0
		for p: Array in parts:
			if p[0] * hz < RATE * 0.45:
				v += sin(TAU * hz * p[0] * t) * p[1] * exp(-step * p[2] / long * 0.9)
		v = roundf(v * 14.0) / 14.0 * 0.55     # and it is only so fine
		v *= minf(t * 180.0, 1.0) * minf((long - t) * 40.0, 1.0)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return _wav(data)


static func _wav(data: PackedByteArray, loops := false) -> AudioStreamWAV:
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = RATE
	out.data = data
	if loops:
		out.loop_mode = AudioStreamWAV.LOOP_FORWARD
		out.loop_end = data.size() / 2
	return out


## A soft, long tone that swells and goes. The music of this place is made of these.
static func _bake_pad(hz: float, long: float) -> AudioStreamWAV:
	var count := int(RATE * long)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var step := floorf(t * 80.0) / 80.0
		var swell := pow(sin(PI * pow(clampf(step / long, 0.0, 1.0), 0.55)), 1.5)
		var v := sin(TAU * hz * t) + 0.45 * sin(TAU * hz * 1.003 * t) + 0.22 * sin(TAU * hz * 2.0 * t) + 0.07 * sin(TAU * hz * 3.0 * t)
		v = roundf(v * 0.4 * swell * 200.0) / 200.0
		v *= minf(t * 30.0, 1.0) * minf((long - t) * 20.0, 1.0)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	return _wav(data)


# --- Throats --------------------------------------------------------------------------------

const PITCH := {"cat": 540.0, "raccoon": 350.0}
const MOUTH := {"a": Vector2(850, 1500), "e": Vector2(520, 2100), "i": Vector2(330, 2600), "o": Vector2(470, 950), "u": Vector2(340, 750), "m": Vector2(280, 500)}
## seconds, pitch at the start, the middle and the end, the mouth from and to, flutters a second, breath
const CALLS := {
	"mew": [0.42, 1.0, 1.28, 0.86, "i", "a", 0.0, 0.05],
	"trill": [0.32, 0.9, 1.1, 1.5, "u", "i", 27.0, 0.03],
	"sigh": [0.75, 0.75, 0.6, 0.48, "a", "u", 0.0, 0.55],
	"squeak": [0.17, 1.6, 2.2, 1.9, "i", "i", 0.0, 0.1],
	"yawn": [0.95, 0.7, 1.1, 0.5, "i", "o", 0.0, 0.25],
	"huff": [0.2, 0.5, 0.46, 0.4, "o", "u", 0.0, 0.9],
	"hm": [0.45, 1.0, 1.0, 0.99, "m", "m", 0.0, 0.03],
	"ba": [0.085, 1.05, 1.0, 0.95, "m", "a", 0.0, 0.05],
	"bi": [0.075, 1.0, 1.08, 1.05, "m", "i", 0.0, 0.05],
	"bo": [0.095, 1.02, 0.98, 0.9, "m", "o", 0.0, 0.05],
	"be": [0.08, 1.0, 1.02, 0.98, "m", "e", 0.0, 0.05],
}
const TALKS := {"plain": 1.0, "idea": 1.14, "surprise": 1.42, "sad": 0.8, "angry": 0.9, "scared": 1.32, "happy": 1.2, "sleepy": 0.74}


static func _bake_call(who: String, what: String) -> AudioStreamWAV:
	var c: Array = CALLS[what]
	var long: float = c[0]
	var count := int(RATE * long)
	var data := PackedByteArray()
	data.resize(count * 2)
	var turn := 0.0
	var amps := PackedFloat32Array()
	amps.resize(14)
	var flutter: float = c[6] if who == "cat" else maxf(c[6], 0.0 if what == "hm" else 31.0)  # he churrs a little, whatever he says
	for i in count:
		var t := float(i) / count
		var up: float = lerpf(c[1], c[2], t * 2.0) if t < 0.5 else lerpf(c[2], c[3], t * 2.0 - 1.0)
		var hz: float = PITCH[who] * up
		turn += hz / RATE
		if i % 220 == 0: # the mouth moves in small steps
			var m: Vector2 = (MOUTH[c[4]] as Vector2).lerp(MOUTH[c[5]], smoothstep(0.1, 0.8, t))
			for k in amps.size():
				var f := hz * (k + 1)
				amps[k] = 0.0 if f > RATE * 0.42 else (exp(-pow((f - m.x) / 260.0, 2.0)) + 0.6 * exp(-pow((f - m.y) / 420.0, 2.0)) + 0.05) / sqrt(k + 1.0)
		var v := 0.0
		for k in amps.size():
			if amps[k] > 0.012:
				v += sin(TAU * turn * (k + 1)) * amps[k]
		v = lerpf(v * 0.62, (randf() - 0.5) * 0.9, c[7])
		if flutter > 0.0:
			v *= 0.62 + 0.38 * sin(TAU * flutter * t * long)
		v *= minf(t * long * 70.0, 1.0) * pow(1.0 - t, 0.6)
		data.encode_s16(i * 2, int(clampf(roundf(v * 26.0) / 26.0, -1.0, 1.0) * 26000.0))
	return _wav(data)


## In and out, for as long as it likes.
static func _bake_purr(who: String) -> AudioStreamWAV:
	var long := 1.7
	var count := int(RATE * long)
	var data := PackedByteArray()
	data.resize(count * 2)
	var deep := 92.0 if who == "cat" else 150.0
	var turn := 0.0
	var soft := 0.0
	for i in count:
		var t := float(i) / RATE
		var is_in := t < 0.82
		var part := t / 0.82 if is_in else (t - 0.82) / 0.88
		turn += (27.0 if is_in else 22.5) * (1.0 if who == "cat" else 1.35) / RATE
		var beat := fposmod(turn, 1.0)
		soft = lerpf(soft, randf() - 0.5, 0.18)
		var v := exp(-beat * 5.5) * (sin(TAU * deep * t) + 0.5 * sin(TAU * deep * 2.0 * t) + soft * 1.8)
		v *= pow(sin(PI * part), 0.5) * (1.0 if is_in else 0.72)
		data.encode_s16(i * 2, int(clampf(roundf(v * 0.6 * 24.0) / 24.0, -1.0, 1.0) * 26000.0))
	return _wav(data, true)


## Four paws, or two feet: a soft knock.
static func _bake_step(hard: float) -> AudioStreamWAV:
	var count := int(RATE * 0.09)
	var data := PackedByteArray()
	data.resize(count * 2)
	var soft := 0.0
	for i in count:
		var t := float(i) / count
		soft = lerpf(soft, randf() - 0.5, lerpf(0.08, 0.4, hard))
		var v := soft * 2.2 * pow(1.0 - t, 3.0) + sin(TAU * lerpf(85.0, 190.0, hard) * t * 0.09) * 0.5 * pow(1.0 - t, 5.0)
		data.encode_s16(i * 2, int(clampf(roundf(v * 20.0) / 20.0, -1.0, 1.0) * 26000.0))
	return _wav(data)


## One key of a good keyboard: deep and soft, with something under it that swallows the click. Then it comes up again.
static func _bake_key(kind: String) -> AudioStreamWAV:
	var deep: float = {"space": 128.0, "enter": 146.0, "click": 330.0}.get(kind, 188.0) * randf_range(0.95, 1.05)
	var long := 0.17 if kind != "click" else 0.09
	var up := randf_range(0.072, 0.09) if kind != "click" else 0.05
	var count := int(RATE * long)
	var data := PackedByteArray()
	data.resize(count * 2)
	var soft := 0.0
	var softer := 0.0
	for i in count:
		var t := float(i) / RATE
		soft = lerpf(soft, randf() - 0.5, 0.34)
		softer = lerpf(softer, soft, 0.34)
		var v := (sin(TAU * deep * t) * 0.62 + sin(TAU * deep * 2.07 * t) * 0.2) * exp(-t * 46.0) + softer * 2.0 * exp(-t * 95.0)
		if t > up:
			v += (sin(TAU * deep * 2.6 * (t - up)) * 0.07 + softer * 0.55) * exp(-(t - up) * 120.0) * minf((t - up) * 900.0, 1.0)
		v *= minf(t * 520.0, 1.0) * minf((long - t) * 90.0, 1.0)
		data.encode_s16(i * 2, int(clampf(roundf(v * 160.0) / 160.0, -1.0, 1.0) * (30000.0 if kind != "click" else 17000.0)))
	return _wav(data)


## A sound that never ends: [[times a second, how loud, how often it swells in one round]]
static func _bake_drone(parts: Array, long: float) -> AudioStreamWAV:
	var count := int(RATE * long)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var v := 0.0
		for p: Array in parts:
			v += sin(TAU * roundf(p[0] * long) / long * t) * p[1] * (0.7 + 0.3 * sin(TAU * p[2] * t / long))
		data.encode_s16(i * 2, int(clampf(roundf(v * 500.0) / 500.0, -1.0, 1.0) * 26000.0))
	return _wav(data, true)


# --- Making them on the side ------------------------------------------------------------------

var _tasks := {}              # what is being made -> [task, who waits for it]


## Hands over a sound as soon as it's there. Making one takes a few milliseconds, so another thread does that.
func have(key: String, bake: Callable, then: Callable) -> void:
	if _tones.has(key):
		then.call(_tones[key])
	elif _tasks.has(key):
		_tasks[key][1].append(then)
	else:
		_tasks[key] = [-1, [then]]
		_tasks[key][0] = WorkerThreadPool.add_task(func() -> void: _is_made.call_deferred(key, bake.call()))


func _is_made(key: String, sound: AudioStreamWAV) -> void:
	if not _tasks.has(key):
		return
	WorkerThreadPool.wait_for_task_completion(_tasks[key][0])
	var waiting: Array = _tasks[key][1]
	_tasks.erase(key)
	_keep_tone(key, sound)
	for then: Callable in waiting:
		if then.is_valid():
			then.call(sound)


func _exit_tree() -> void:
	for key: String in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[key][0])
	_tasks.clear()


func is_off() -> bool:
	return volume <= 0.001 or VoxelPiece.skip_meshes


## A sound an animal makes without words.
func call_out(at: Vector3, who: String, what: String, loud := 1.0, speed := 1.0) -> void:
	if is_off():
		played += 1
		return
	have("call %s %s" % [who, what], _bake_call.bind(who, what), func(s: AudioStreamWAV) -> void: play(at, s, loud, speed))


## Its words, as sounds: one for every vowel or so, while the letters appear.
func speak(from: Node3D, who: String, text: String, tone: String) -> void:
	if is_off():
		return
	var vowels := []
	var plain := text.to_lower()
	for i in plain.length():
		if plain[i] in "aeiou" and (vowels.is_empty() or i - vowels[-1][0] > 1):
			vowels.append([i, {"a": "ba", "e": "be", "i": "bi", "o": "bo", "u": "bo"}[plain[i]]])
	var fast: float = Words.TONES[tone][2]
	var asks := plain.ends_with("?")
	var said := 0.0
	for v: Array in vowels.slice(0, 22):
		var wait: float = v[0] / fast - said
		if wait > 0.01:
			await get_tree().create_timer(wait).timeout
			if not is_instance_valid(from) or not from.is_inside_tree():
				return
		said = v[0] / fast
		var up: float = TALKS[tone] * (1.0 + 0.09 * sin(hash(text) % 100 + v[0] * 1.9)) * (1.0 + 0.3 * maxf(float(v[0]) / plain.length() - 0.6, 0.0) if asks else 1.0)
		call_out(from.position + Vector3(0, 1.2, 0), who, v[1], 0.42 if tone != "scared" else 0.28, up)


func step(at: Vector3, hard: float, loud: float) -> void:
	if is_off():
		return
	hard = snappedf(clampf(hard, 0.0, 1.0), 0.25)
	have("step %.2f %d" % [hard, randi() % 3], _bake_step.bind(hard), func(s: AudioStreamWAV) -> void: play(at, s, loud, randf_range(0.88, 1.14)))


## Somebody types. what: the letter, "enter", "space", or "click" for the mouse.
func key(at: Vector3, what := "a", loud := 0.8) -> void:
	if is_off():
		played += 1
		return
	var kind := "space" if what == " " else (what if what in ["space", "enter", "click"] else "letter")
	have("key %s %d" % [kind, randi() % (6 if kind == "letter" else 2)], _bake_key.bind(kind), func(s: AudioStreamWAV) -> void: play(at, s, loud * randf_range(0.8, 1.0), randf_range(0.95, 1.05)))


static func pitch(semitones: float) -> float:
	return 261.6 * pow(2.0, semitones / 12.0)


## A step of the five notes, any number up or down.
static func in_scale(n: int) -> int:
	return SCALE[posmod(n, 5)] + 12 * floori(n / 5.0)


# --- Playing ------------------------------------------------------------------------------

func play(at: Vector3, stream: AudioStream, loud := 1.0, speed := 1.0) -> void:
	played += 1
	if volume <= 0.001 or VoxelPiece.skip_meshes or stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.position = at
	p.stream = stream
	p.volume_db = linear_to_db(volume * loud * 0.5)
	p.pitch_scale = clampf(speed, 0.2, 4.0)
	p.play()


func note(at: Vector3, voice: Dictionary, semitones: float, long := 0.0, loud := 1.0) -> void:
	if is_off():
		played += 1
		return
	var hz := clampf(pitch(semitones + voice.low), 28.0, 3200.0)
	var lasts: float = long if long > 0.0 else voice.long
	have("%s %s %.1f %.2f" % [voice.wood, voice.bright, hz, lasts], _bake_tone.bind(voice, hz, lasts), func(s: AudioStreamWAV) -> void: play(at, s, loud))


## Whatever a thing has for a voice: a sound it was given, or a note or two of its own.
func sing(at: Vector3, item: Dictionary, hz := 0.0) -> void:
	if item.has("voice"):
		play(at, kept(item.voice), 0.9)
		return
	var voice := voice_of(item)
	if item.has("tune"):
		_play_tune(at, voice, item.tune)
		return
	if hz > 27.0: # it hums at the very pitch it has out there
		play(at, tone(voice, hz, 0.9), 0.7)
		return
	var n := absi(hash([item.get("id", 0), played / 3])) % 6
	note(at, voice, in_scale(n))
	if n % 2 == 0:
		get_tree().create_timer(0.22).timeout.connect(func() -> void: note(at, voice, in_scale(n + 2), 0.0, 0.8))


## Singing a tune takes a while. A thing sings one at a time.
var _singing := {}

func _play_tune(at: Vector3, voice: Dictionary, tune: Array) -> void:
	var where := at.snappedf(0.5)
	if _singing.has(where):
		return
	played += 1
	if volume <= 0.001 or VoxelPiece.skip_meshes:
		return
	_singing[where] = true
	voice = voice.duplicate()
	voice.low = clampi(voice.low, -12, 12)
	for n: Array in tune:
		if n[0] != Tune.REST:
			note(at, voice, n[0], clampf(n[1] * 0.22, 0.2, 1.2), 0.9)
		await get_tree().create_timer(n[1] * 0.21).timeout
	_singing.erase(where)


func is_singing(at: Vector3) -> bool:
	return _singing.has(at.snappedf(0.5))


# --- Sounds from outside --------------------------------------------------------------------

## Turns a recording into a sound of this world, or gives back null if there is nothing in it.
## Only the kinds we know, and only a few seconds. Runs on any thread.
static func from_recording(bytes: PackedByteArray) -> AudioStreamWAV:
	if bytes.size() < 64 or bytes.size() > 12 * 1024 * 1024:
		return null
	var stream: AudioStream
	var head := bytes.slice(0, 12).get_string_from_ascii()
	if head.begins_with("OggS"):
		stream = AudioStreamOggVorbis.load_from_buffer(bytes)
	elif head.begins_with("RIFF"):
		stream = AudioStreamWAV.load_from_buffer(bytes)
	elif head.begins_with("ID3") or (bytes[0] == 0xFF and bytes[1] & 0xE0 == 0xE0):
		stream = AudioStreamMP3.load_from_buffer(bytes)
	if stream == null:
		return null
	var from := stream.instantiate_playback()
	if from == null:
		return null
	var rate := AudioServer.get_mix_rate()
	from.start(0.0)
	var samples := PackedFloat32Array()
	var most := int(rate * 20.0) # look for something to hear in the first seconds
	while samples.size() < most:
		var some := from.mix_audio(1.0, 4096)
		if some.is_empty():
			break
		for s in some:
			samples.append((s.x + s.y) * 0.5)
		if not from.is_playing():
			break
	return blocky(samples, rate)


## Finds the liveliest few seconds, and squares them off.
static func blocky(samples: PackedFloat32Array, rate: float) -> AudioStreamWAV:
	var chunk := maxi(int(rate * 0.05), 1)
	var loud := PackedFloat32Array()
	var top := 0.0
	for i in range(0, samples.size() - chunk + 1, chunk):
		var most := 0.0
		for k in chunk:
			most = maxf(most, absf(samples[i + k]))
		loud.append(most)
		top = maxf(top, most)
	if top < 0.004 or loud.size() < 3:
		return null
	var start := 0
	while start < loud.size() and loud[start] < top * 0.22:
		start += 1
	var last := mini(start + int(LONGEST / 0.05), loud.size())
	# It ends where it goes quiet for a while, if it does.
	var quiet := 0
	for i in range(start, last):
		quiet = quiet + 1 if loud[i] < top * 0.07 else 0
		if quiet >= 8 and i - start > 12:
			last = i - 5
			break
	var step := rate / 11025.0
	var count := int((last - start) * chunk / step)
	if count < 600:
		return null
	var data := PackedByteArray()
	data.resize(count)
	var smooth := 0.0
	for i in count:
		var at := start * chunk + int(i * step)
		var v := (samples[at] + samples[mini(at + 1, samples.size() - 1)]) * 0.5 / top
		smooth = lerpf(smooth, v, 0.7)
		var fade := minf(i / 200.0, 1.0) * minf((count - i) / 900.0, 1.0)
		data.encode_s8(i, int(roundf(clampf(smooth, -1.0, 1.0) * 22.0) / 22.0 * fade * 110.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_8_BITS
	out.mix_rate = 11025
	out.data = data
	return out


func keep(sound: AudioStreamWAV) -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	var id := "s%d" % int(Time.get_unix_time_from_system() * 1000.0)
	while FileAccess.file_exists(folder.path_join(id)):
		id += "b"
	var file := FileAccess.open(folder.path_join(id), FileAccess.WRITE)
	if file == null:
		return ""
	file.store_buffer(sound.data)
	file.close()
	_kept[id] = sound
	return id


func kept(id: String) -> AudioStreamWAV:
	if not _kept.has(id):
		var data := PackedByteArray()
		if id.is_valid_ascii_identifier() and FileAccess.file_exists(folder.path_join(id)):
			data = FileAccess.get_file_as_bytes(folder.path_join(id)).slice(0, 60000)
		if data.is_empty():
			return null
		var sound := AudioStreamWAV.new()
		sound.format = AudioStreamWAV.FORMAT_8_BITS
		sound.mix_rate = 11025
		sound.data = data
		_kept[id] = sound
	return _kept[id]


# --- Small sounds of things being done --------------------------------------------------------

## A cube is set down: higher up, higher tone.
func cube(at: Vector3) -> void:
	note(at, {"wood": 1.0, "bright": 0.5, "low": 0, "long": 0.12}, in_scale(int(at.y * 5.0) + 3), 0.12, 0.35)
