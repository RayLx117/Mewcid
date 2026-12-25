class_name Channels
extends RefCounted
## People whose films it likes. You can tell it about some, by talking or in its app, and it finds others by itself. It looks for them, sees what
## is new there, and never clicks a film it has seen already.

const MOST := 14
const REMEMBERS := 600
const HALF_A_DAY := 43200.0

var list: Array[Dictionary] = []  # {"name", "at": address or "", "by": "you" or "self", "liking": 0 to 1, "last": when it looked in, "seen": films, "missing": how often it wasn't found}
var watched: Array = []           # films, the newest last

static var _film: RegEx
static var _home: RegEx


## The same film has many addresses. "" if that isn't a film.
static func film_id(url: String) -> String:
	if _film == null:
		_film = RegEx.create_from_string("^https://(?:(?:www\\.|m\\.|music\\.)?youtube\\.com/(?:watch\\?(?:[^#]*&)?v=|shorts/|live/|embed/)|youtu\\.be/)([A-Za-z0-9_-]{3,20})|^https://(?:www\\.|player\\.)?vimeo\\.com/(?:video/)?(\\d{4,})")
	var hit := _film.search(url)
	if hit == null:
		return ""
	return "yt:" + hit.get_string(1) if hit.get_string(1) != "" else "vi:" + hit.get_string(2)


## The front page of whoever makes films there, or "".
static func home_of(url: String) -> String:
	if _home == null:
		_home = RegEx.create_from_string("^https://(?:www\\.|m\\.)?youtube\\.com/(@[^/?#]+|channel/[^/?#]+|c/[^/?#]+|user/[^/?#]+)")
	var hit := _home.search(url)
	return "https://www.youtube.com/" + hit.get_string(1) if hit else ""


static func _plain(name: String) -> String:
	return RegEx.create_from_string("[^\\p{L}\\p{N}]").sub(name.to_lower().uri_decode(), "", true)


## How the link of a channel reads, without what stands around the name.
static func name_in(words: String, home: String) -> String:
	var name := RegEx.create_from_string("(?i)\\s*(?:@|•|\\||verified|official artist channel|\\d[\\d.,]*\\s*[kmb]?\\s*(?:subscribers|videos)).*$").sub(words.strip_edges(), "").strip_edges()
	return Gate.cut(Gate.plain(name if name.length() > 1 else home.get_file().trim_prefix("@")), 40)


func find(name: String) -> Dictionary:
	var key := _plain(name)
	for c in list:
		if _plain(c.name) == key or c.at != "" and _plain(c.at.get_file()) == key:
			return c
	return {}


func add(name: String, by: String, where := "") -> Dictionary:
	name = Gate.cut(Gate.plain(name.strip_edges().trim_prefix("@")), 40)
	if home_of(name) != "":
		where = home_of(name)
		name = where.get_file().trim_prefix("@")
	if _plain(name).length() < 2 or not Gate.kind_words(name):
		return {}
	var c := find(name)
	if not c.is_empty():
		if by == "you":
			c.merge({"by": "you", "liking": maxf(c.liking, 0.6), "missing": 0}, true)
		return c
	c = {"name": name, "at": where, "by": by, "liking": 0.65, "last": 0.0, "seen": 0, "missing": 0}
	list.push_front(c)
	if list.size() > MOST: # yours stay the longest
		var least := list.back() as Dictionary
		for o in list:
			if o.by != "you" and (least.by == "you" or o.liking < least.liking) and not is_same(o, c):
				least = o
		drop(least)
	return c


func drop(c: Dictionary) -> void:
	for i in list.size():
		if is_same(list[i], c):
			list.remove_at(i)
			return


## How much each pulls right now: what it likes, and where it hasn't looked in for a while. What you told it about comes first.
func pull_of(c: Dictionary) -> float:
	if c.missing > 1:
		return 0.0
	if c.last <= 0.0:
		return 2.5 if c.by == "you" else 0.8
	return c.liking * (1.3 if c.by == "you" else 1.0) * clampf((Time.get_unix_time_from_system() - c.last) / HALF_A_DAY, 0.0, 1.6)


func hunger() -> float:
	return list.reduce(func(most: float, c: Dictionary) -> float: return maxf(most, pull_of(c)), 0.0)


func next(rng: RandomNumberGenerator) -> Dictionary:
	var sum := 0.0
	for c in list:
		sum += pull_of(c)
	var r := rng.randf() * sum
	for c in list:
		r -= pull_of(c)
		if r <= 0.0 and sum > 0.0:
			return c
	return {}


func was_there(c: Dictionary, liking: float) -> void:
	c.seen += 1
	c.last = floorf(Time.get_unix_time_from_system())
	c.liking = snappedf(clampf(lerpf(c.liking, liking, 0.35), 0.05, 1.0), 0.01)
	if c.by != "you" and c.liking < 0.3: # not its thing any more
		drop(c)


func has_seen(url: String) -> bool:
	var id := film_id(url)
	return id != "" and watched.has(id)


func saw(url: String) -> void:
	var id := film_id(url)
	if id != "":
		watched.erase(id)
		watched.append(id)
		if watched.size() > REMEMBERS:
			watched = watched.slice(-REMEMBERS)


## On a page with things that can be clicked: the channel that is called like that, as [its address, its name], or [].
static func on_page(things: Array, name: String) -> Array:
	var key := _plain(name)
	var best := []
	var most := 0.0
	for t: Dictionary in things:
		var home := home_of(t.get("to", ""))
		if t.kind != "link" or home == "" or t.get("ad", false):
			continue
		var called := name_in(t.words, home)
		var a := _plain(called)
		var b := _plain(home.get_file())
		var fits := 3.0 if a == key or b == key else (2.0 if key.length() > 3 and (a.begins_with(key) or b.begins_with(key)) else (1.0 if key.length() > 3 and (a.contains(key) or b.contains(key) or a.length() > 4 and key.contains(a)) else 0.0))
		if fits > most:
			most = fits
			best = [home, called]
	return best


## The newest film there that it hasn't seen: on such a page they stand in order.
func newest(things: Array, but := []) -> Dictionary:
	var had := {}
	for url: String in but:
		had[film_id(url)] = true
	for t: Dictionary in things:
		var id := film_id(t.get("to", ""))
		if t.kind == "link" and id != "" and not had.has(id) and not t.get("ad", false) and not t.to.contains("/shorts/"):
			had[id] = true
			if not watched.has(id):
				return t
	return {}


# --- Saving --------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"list": list.duplicate(true), "watched": watched.duplicate()}


func from_data(d: Variant) -> void:
	list = []
	watched = []
	if not d is Dictionary:
		return
	for c: Variant in d.get("list") if d.get("list") is Array else []:
		if c is Dictionary and c.get("name") is String and Gate.kind_words(c.name) and c.get("at") is String and (c.at == "" or home_of(c.at) == c.at) and ["liking", "last", "seen", "missing"].all(func(k: String) -> bool: return (c.get(k) is float or c.get(k) is int) and is_finite(c[k])) and list.size() < MOST:
			list.append({"name": c.name.left(40), "at": c.at, "by": "you" if c.get("by") == "you" else "self", "liking": clampf(c.liking, 0.0, 1.0), "last": float(c.last), "seen": int(c.seen), "missing": int(c.missing)})
	for id: Variant in d.get("watched") if d.get("watched") is Array else []:
		if id is String and id.length() < 30 and watched.size() < REMEMBERS:
			watched.append(id)
