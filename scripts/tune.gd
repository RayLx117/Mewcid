class_name Tune
extends RefCounted
## Melodies, the way people write them down online (ABC notation), turned into steps anyone here can
## sing: [semitones from middle C, how long], a rest is [REST, how long].

const REST := -99.0
const MOST := 72
const STEPS := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
const SHARPS := ["F", "C", "G", "D", "A", "E", "B"]
const KEYS := {"C": 0, "G": 1, "D": 2, "A": 3, "E": 4, "B": 5, "F#": 6, "C#": 7, "F": -1, "BB": -2, "EB": -3, "AB": -4, "DB": -5, "GB": -6, "CB": -7, "D#": 9, "G#": 8, "A#": 10}
const MODES := {"min": -3, "m": -3, "aeo": -3, "dor": -2, "mix": -1, "phr": -4, "lyd": 1, "loc": -5, "maj": 0, "ion": 0}


## The first part of a tune, or empty if it isn't one. Lengths are in quarter seconds or so.
static func from_abc(text: String, key := "") -> Array:
	var out := []
	var signature := _signature(key)
	for line in text.replace("!", "\n").replace("\\n", "\n").split("\n", false):
		line = line.strip_edges()
		if line.length() > 1 and line[1] == ":" and line[0].to_upper() != line[0].to_lower():
			if line[0] == "K":
				signature = _signature(line.substr(2))
			continue
		_read(line.get_slice("%", 0), signature, out)
		if out.size() >= MOST:
			break
	return out.slice(0, MOST) if out.filter(func(n: Array) -> bool: return n[0] != REST).size() >= 6 else []


## Anything that has more and less in it, as notes: higher is more. There and back again, so it ends where it began.
## Numbers that are far apart are heard by how many times bigger they are, like the ear does it anyway.
static func from_values(values: Array) -> Array:
	if values.size() < 4:
		return []
	var least := INF
	var most := -INF
	for v: float in values:
		least = minf(least, v)
		most = maxf(most, v)
	if most <= least:
		return []
	var far := least > 0.0 and most / least > 12.0
	var out := []
	for v: float in values.slice(0, MOST / 2):
		var t := log(v / least) / log(most / least) if far else (v - least) / (most - least)
		var step := roundi(t * 9.0)
		out.append([float(Sounds.SCALE[step % 5] + 12 * (step / 5)), 1.0 if v < most else 2.0])
	for i in range(out.size() - 2, -1, -1):
		out.append(out[i].duplicate())
	out[-1][1] = 3.0
	return out


## The colors of a picture: red is low, violet is high.
static func from_paints(paints: Array) -> Array:
	return from_values(paints.map(func(c: Variant) -> float: return Color(str(c)).h + 0.3 * Color(str(c)).v))


## A movement: up is up.
static func from_moves(m: Dictionary) -> Array:
	return from_values(range(12).map(func(i: int) -> float: return Moves.at(m, i * 0.28).y + 0.4 * Moves.at(m, i * 0.28).x))


static func _signature(key: String) -> Dictionary:
	var hit := RegEx.create_from_string("(?i)^\\s*([A-G][#b]?)\\s*([a-z]*)").search(key)
	var out := {}
	if hit == null:
		return out
	var n: int = KEYS.get(hit.get_string(1).to_upper(), 0) + MODES.get(hit.get_string(2).to_lower().left(3) if hit.get_string(2) != "m" else "m", 0)
	for i in mini(absi(n), 7):
		out[SHARPS[i] if n > 0 else SHARPS[6 - i]] = 1 if n > 0 else -1
	return out


static var _note: RegEx

static func _read(line: String, signature: Dictionary, out: Array) -> void:
	if _note == null:
		_note = RegEx.create_from_string("\"[^\"]*\"|\\[[A-Za-z]:[^\\]]*\\]|(\\[)?([_^=]{0,2})([A-Ga-gzx])([,']*)(\\d*)(/*)(\\d*)([^\\]\\[|\"]*?\\])?|\\|")
	var here := {} # sharps and flats last until the end of the bar
	for hit in _note.search_all(line):
		if hit.get_string() == "|":
			here = {}
		var letter := hit.get_string(3)
		if letter == "" or out.size() >= MOST:
			continue
		var long := float(hit.get_string(5)) if hit.get_string(5) != "" else 1.0
		if hit.get_string(6) != "":
			long /= float(hit.get_string(7)) if hit.get_string(7) != "" else pow(2.0, hit.get_string(6).length())
		long = clampf(long, 0.25, 8.0)
		if letter in "zx":
			out.append([REST, long])
			continue
		var up := letter.to_upper()
		var sharp := hit.get_string(2)
		if sharp != "":
			here[up + hit.get_string(4)] = sharp.count("^") - sharp.count("_")
		var step: float = STEPS[up] + here.get(up + hit.get_string(4), signature.get(up, 0)) + (12 if letter != up else 0)
		step += 12.0 * (hit.get_string(4).count("'") - hit.get_string(4).count(","))
		out.append([step, long])


static func is_sound(t: Variant) -> bool:
	return t is Array and not t.is_empty() and t.size() <= MOST and t.all(func(n: Variant) -> bool:
		return n is Array and n.size() == 2 and (n[0] is float or n[0] is int) and (n[1] is float or n[1] is int) and absf(n[0]) < 100.0 and n[1] > 0.0 and n[1] <= 8.0)
