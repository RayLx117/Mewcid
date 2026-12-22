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
	if _tones.size() > 220:
		_tones.clear()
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
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = RATE
	out.data = data
	_tones[key] = out
	return out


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
	if volume > 0.001 and not VoxelPiece.skip_meshes:
		play(at, tone(voice, pitch(semitones + voice.low), long if long > 0.0 else voice.long), loud)
	else:
		played += 1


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
