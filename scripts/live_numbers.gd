class_name LiveNumbers
extends Node
## Numbers that keep changing, and things that keep happening: the wind in some town, the ground
## shaking somewhere, the moon, how hard this computer works, how the cat feels, somebody far away
## seeing an owl. Anything here can be wired to any of them, see life.gd.
##
## Far ones are only asked for while something here hangs on them, and never often.

## key: [what it's called, least, most, ask again after minutes, what it is asked from]. least and most are where
## "none of it" and "all of it" are, so every number is also a level from 0 to 1.
const FAR := {
	"wind": ["the wind", 0.0, 60.0, 15.0, "weather"],
	"rain": ["the rain", 0.0, 4.0, 15.0, "weather"],
	"heat": ["the warmth", -10.0, 35.0, 15.0, "weather"],
	"clouds": ["the clouds", 0.0, 100.0, 15.0, "weather"],
	"waves": ["the waves", 0.0, 4.0, 60.0, "sea"],
	"tide": ["the tide", -1.5, 1.5, 30.0, "sea"],
	"sunstorm": ["the storms on the sun", 0.0, 9.0, 60.0, "sunstorm"],
	"station": ["the space station coming by", 0.0, 1.0, 1.0, "station"],
}
## Things that happen.
const EVENTS := {
	"quake": ["the ground shakes somewhere", 10.0, "shaking"],
	"edit": ["someone changes a page in the big book", 1.5, "edits"],
	"seen": ["somebody sees one", 20.0, "seen"],
	"news": ["something new is there", 60.0, "news"],
	"mail": ["something comes in the mailbox", 0.0, ""],
	"hour": ["the clock strikes", 0.0, ""],
}
const NEAR := {
	"moon": "the moon", "sun": "the sun", "busy": "how hard this computer works", "joy": "how glad I am", "calm": "how calm I am",
	"interest": "how curious I am", "energy": "how awake I am", "company": "how much company I have", "you": "how fast you move",
}

## Where the weather comes from: [name, latitude, longitude]. A spot on the map nobody chose, until the
## cat finds a place it would rather hear about.
var place := ["my spot on the map", 0.0, 0.0]
var numbers := {}             # full key -> {"value", "at" (unix), "place"}
var counts := {}              # full key -> how many times it has happened
var latest := {}              # full key -> what the last one was, in words
var threads := Threads.new()  # numbers on pages, that nobody offers a service for
var heard_of := {}            # full key -> the things already counted

var _world: World
var _due := {}                # full key -> when to ask next
var _asking := {}
var _timer := 0.0


func setup(world: World) -> void:
	_world = world
	place = ["my spot on the map", snappedf(randf_range(-55.0, 65.0), 0.1), snappedf(randf_range(-180.0, 180.0), 0.1)]


## Somewhere it read about and liked. The wind that blows here comes from there now.
func listen_to(name: String, at: Array) -> void:
	place = [name.replace(",", "").replace("@", ""), at[0], at[1]]


## A key can say where or of what: "wind@Reykjavik,64.1,-21.9", "seen@Barn owl", "news@https://..."
static func base(key: String) -> String:
	return key.get_slice("@", 0)


static func about(key: String) -> String:
	return key.substr(key.find("@") + 1) if key.contains("@") else ""


static func exists(key: String) -> bool:
	var b := base(key)
	return FAR.has(b) or EVENTS.has(b) or NEAR.has(b) or b in ["note", "page"]


func name_of(key: String) -> String:
	var b := base(key)
	if b == "seen":
		return "somebody sees %s" % Feelings.a(about(key))
	if b == "news":
		return "there is something new on %s" % Page.host_of(about(key))
	if b == "page":
		return threads.name_of(about(key))
	if b == "note":
		return "the number \"%s\" from the mailbox" % about(key)
	if EVENTS.has(b):
		return EVENTS[b][0]
	if FAR.has(b):
		return FAR[b][0] + (" " + where_of(key) if FAR[b][4] in ["weather", "sea"] else "")
	return NEAR.get(b, key)


func where_of(key: String) -> String:
	var p := _place_of(key)
	return "at " + p[0]


func _place_of(key: String) -> Array:
	var a := about(key).split(",")
	return [a[0], float(a[1]), float(a[2])] if a.size() == 3 else place


## 0 to 1.
func level(key: String) -> float:
	var b := base(key)
	match b:
		"moon": return 1.0 - absf(Days.moon() * 2.0 - 1.0)
		"sun": return 1.0 - darkness()
		"busy": return clampf(_world.strain.now, 0.0, 1.0)
		"joy", "calm", "interest", "energy", "company": return _world.feelings.now[b] * 0.5 + 0.5
		"you": return clampf(_world.player.velocity.length() / 5.5, 0.0, 1.0) if _world.player is CharacterBody3D else 0.0
	if b == "page":
		want(key)
		return threads.level(about(key))
	if b == "note":
		return _world.mailbox.numbers.get(about(key), 0.0)
	if not FAR.has(b):
		return 0.0
	want(key)
	var row: Dictionary = numbers.get(key, {})
	return clampf(inverse_lerp(FAR[b][1], FAR[b][2], row.value), 0.0, 1.0) if row.has("value") else 0.0


func value(key: String) -> float:
	return numbers.get(key, {}).get("value", NAN)


func count_of(key: String) -> int:
	want(key)
	return counts.get(key, 0)


## Someone here depends on this one.
func want(key: String) -> void:
	if not _due.has(key):
		_due[key] = 0.0
		if base(key) == "page":
			threads.used[about(key)] = true


## The real sun where you are, going by the clock: 0 by day, 1 at night.
static func darkness() -> float:
	var h := Days.hour()
	return smoothstep(18.5, 21.0, h) if h > 12.0 else 1.0 - smoothstep(5.5, 7.5, h)


func happened(key: String, what := "") -> void:
	counts[key] = counts.get(key, 0) + 1
	if what != "":
		latest[key] = what


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or _world == null:
		return
	_timer = 1.0
	var hour := int(Days.hour())
	if counts.get("_hour", -1) != hour:
		if counts.has("_hour"):
			happened("hour", "%d o'clock" % hour)
		counts["_hour"] = hour
	var now := Time.get_unix_time_from_system()
	for key: String in _due:
		if _due[key] <= now and not _asking.has(key):
			_ask(key, now)


func _ask(key: String, now: float) -> void:
	var b := base(key)
	if b == "page":
		_ask_page(key, now)
		return
	var from := ""
	var every := 10.0
	if FAR.has(b):
		from = FAR[b][4]
		every = FAR[b][3]
	elif EVENTS.has(b):
		from = EVENTS[b][2]
		every = EVENTS[b][1]
	_due[key] = now + maxf(every, 0.5) * 60.0
	if from == "":
		_due[key] = INF
		return
	_asking[key] = true
	var asked := about(key)
	if from in ["weather", "sea"]:
		var p := _place_of(key)
		asked = "%.2f,%.2f" % [p[1], p[2]]
	_world.services.ask(from, asked, func(found: Dictionary) -> void: _heard_back(key, b, found))


## The same number again, if it can be read without going there. If not, someone has to go and look.
func _ask_page(key: String, now: float) -> void:
	var id := about(key)
	var t: Dictionary = threads.all.get(id, {})
	_due[key] = now + Threads.EVERY * 60.0
	if t.is_empty() or t.get("failed", 0) > 2:
		_due[key] = INF
		return
	_asking[key] = true
	_world.services.ask("page", t.address + "\n" + t.label, func(found: Dictionary) -> void:
		_asking.erase(key)
		if t.where == "":
			t.where = Threads.place_of(found, t.value)
		if not found.get(t.where) is float: # not in there, or not anymore
			t.failed = t.get("failed", 0) + 1
			t.where = ""
			return
		t.failed = 0
		var was: float = t.value
		moved(id, was, threads.note(id, found[t.where])))


## Somebody or something saw what it is now.
func moved(id: String, was: float, is_new: bool) -> void:
	if is_new:
		happened("page@" + id, "%s: %s, before it was %s" % [threads.all[id].label, _short(threads.all[id].value), _short(was)])


static func _short(v: float) -> String:
	return str(int(v)) if v == floorf(v) and absf(v) < 1e15 else str(snappedf(v, 0.01))


## Threads with something hanging on them that only a visit can bring up to date.
func to_visit(hours := 3.0) -> Array:
	var now := Time.get_unix_time_from_system()
	var out := []
	for id: String in threads.all:
		var t: Dictionary = threads.all[id]
		if _due.has("page@" + id) and t.where == "" and now - t.at > hours * 3600.0 and not out.has(t.address):
			out.append(t.address)
	return out


func _heard_back(key: String, b: String, found: Dictionary) -> void:
	_asking.erase(key)
	if found.is_empty():
		return
	if FAR.has(b):
		if b == "station" and found.has("at"): # nearer than a few thousand kilometres begins to count
			var a := Vector2(deg_to_rad(found.at[0]), deg_to_rad(found.at[1]))
			var p := _place_of(key)
			var h := Vector2(deg_to_rad(p[1]), deg_to_rad(p[2]))
			var apart := acos(clampf(sin(a.x) * sin(h.x) + cos(a.x) * cos(h.x) * cos(a.y - h.y), -1.0, 1.0)) * 6371.0
			found = {"station": clampf(1.0 - apart / 5000.0, 0.0, 1.0)}
		if found.get(b) is float:
			numbers[key] = {"value": found[b], "at": Time.get_unix_time_from_system()}
		return
	# Something counts as new if it wasn't there last time.
	var known: Dictionary = heard_of.get(key, {})
	var first := known.is_empty()
	var fresh := {}
	for row: Array in found.get("things", []):
		fresh[row[0]] = true
		if not first and not known.has(row[0]):
			happened(key, row[1])
	heard_of[key] = fresh if not fresh.is_empty() else known


## What it can hang something on, for someone who is choosing.
func all_near() -> Array:
	return NEAR.keys()


## Numbers other programs dropped in, and the mail itself.
func from_mailbox() -> Array:
	if not _world.mailbox.on:
		return []
	return ["mail"] + _world.mailbox.numbers.keys().map(func(n: String) -> String: return "note@" + n)


func to_data() -> Dictionary:
	return {"threads": threads.to_data(), "place": place, "numbers": numbers.duplicate(true), "latest": latest.duplicate()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	threads.from_data(d.get("threads"))
	if d.get("place") is Array and d.place.size() == 3 and d.place[0] is String and d.place[1] is float and d.place[2] is float:
		place = d.place
	if d.get("numbers") is Dictionary:
		for key: String in d.numbers:
			if d.numbers[key] is Dictionary and d.numbers[key].get("value") is float and exists(key):
				numbers[key] = d.numbers[key]
	if d.get("latest") is Dictionary:
		for key: String in d.latest:
			if d.latest[key] is String:
				latest[key] = d.latest[key].left(120)
