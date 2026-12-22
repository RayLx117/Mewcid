class_name Switchboard
extends Node
## The only way to the internet. The cat says what it needs, never where to get it: every address
## is written down here, all are well-known public collections that need no account, and an answer
## is only ever read, never run. Slow and polite: one question at a time, few a day, and everything
## it finds is kept, so the same thing is never asked twice.
##
## Nothing about you or your computer is sent: only the words of the question itself.

const WHO := "VirtualPet/1.0 (Godot game; one question at a time)"
const APART := 1.5              # seconds between questions
const A_DAY := 500
const PATIENCE := 12.0
const MOST := 4 * 1024 * 1024   # bytes in one answer
const KEEP_DAYS := 30.0
const KEEP_BYTES := 80 * 1024 * 1024

## need: [host, path before the question, path after it, days its answer stays good, name for the switch]
const LINES := {
	# An article: what it is, how it starts, a free picture.
	"article": ["en.wikipedia.org", "/w/api.php?action=query&format=json&formatversion=2&redirects=1&prop=extracts%7Cdescription%7Cpageimages%7Cpageprops&ppprop=disambiguation&exintro=1&explaintext=1&piprop=thumbnail&pithumbsize=330&pilicense=free&titles=", "", 30.0, "encyclopedia"],
	# Titles of pages like this one.
	"like": ["en.wikipedia.org", "/w/api.php?action=query&format=json&formatversion=2&prop=description&generator=search&gsrlimit=12&gsrsearch=morelike%3A", "", 30.0, "encyclopedia"],
	# Twenty pages at random.
	"any": ["en.wikipedia.org", "/w/api.php?action=query&format=json&formatversion=2&prop=description&generator=random&grnnamespace=0&grnlimit=20", "", 0.0, "encyclopedia"],
	# Old works of art with something in them.
	"art": ["collectionapi.metmuseum.org", "/public/collection/v1/search?hasImages=true&title=true&q=", "", 30.0, "museum"],
	"artwork": ["collectionapi.metmuseum.org", "/public/collection/v1/objects/", "", 30.0, "museum"],
	# Where the ground moved today.
	"shaking": ["earthquake.usgs.gov", "/earthquakes/feed/v1.0/summary/2.5_day.geojson", "", 0.1, "earth"],
}
## Pictures only come from where the services above keep theirs.
const PICTURES := ["upload.wikimedia.org", "thumb.wikimedia.org", "images.metmuseum.org"]
const SWITCHES := ["encyclopedia", "museum", "earth"]

## Automatic checks don't touch the internet. They may put answers here instead: {need: Callable}.
static var pretend := false
static var pretended := {}
static var folder := "user://found"

## Which are turned on, for the player to decide.
var on := {"encyclopedia": true, "museum": true, "earth": true}
var asked_today := 0
var trouble := ""               # why the last question got no answer
var last_answer_at := -1.0      # seconds since the start, -1 for never

var _waiting: Array = []        # [need, about, callback]
var _busy := false
var _http := HTTPRequest.new()
var _quiet_until := 0.0
var _setback := 60.0
var _next_at := 0.0
var _day := ""


func _ready() -> void:
	_http.max_redirects = 0 # an answer from somewhere else is no answer
	_http.timeout = PATIENCE
	_http.body_size_limit = MOST
	_http.use_threads = true
	add_child(_http)
	# Some networks only let programs out through a proxy.
	var proxy := OS.get_environment("HTTPS_PROXY").trim_prefix("http://").trim_suffix("/")
	if proxy.get_slice_count(":") == 2 and not proxy.contains("@"):
		_http.set_https_proxy(proxy.get_slice(":", 0), int(proxy.get_slice(":", 1)))
	if not pretend:
		DirAccess.make_dir_recursive_absolute(folder)
		WorkerThreadPool.add_task(_clear_old)


## Asks for something. done gets what came back, always, sooner or later: an empty dictionary if
## there was no answer.
func ask(need: String, about: String, done: Callable) -> void:
	if pretend:
		var found: Dictionary = pretended[need].call(about) if pretended.has(need) else {}
		done.call(found)
		return
	_waiting.append([need, about, done])


## A picture from one of the known places, as an Image, or null.
func ask_picture(address: String, done: Callable) -> void:
	if pretend:
		done.call(null)
		return
	_waiting.append(["picture", address, done])


## Is there any use in asking right now?
func is_there() -> bool:
	return not pretend and on.encyclopedia and _now() >= _quiet_until


func _now() -> float:
	return Time.get_ticks_msec() * 0.001


func _process(_delta: float) -> void:
	if _busy or _waiting.is_empty() or _now() < _next_at:
		return
	var today := Time.get_date_string_from_system()
	if today != _day:
		_day = today
		asked_today = 0
	var row: Array = _waiting.pop_front()
	_busy = true
	if row[0] == "picture":
		await _fetch_picture(row[1], row[2])
	else:
		await _fetch(row[0], row[1], row[2])
	_busy = false


func _fetch(need: String, about: String, done: Callable) -> void:
	var line: Array = LINES[need]
	var kept: Variant = _kept(need + ":" + about, line[3])
	if kept is Dictionary:
		_give(done, kept)
		return
	if not on[line[4]]:
		_give(done, {})
		return
	var body: Variant = await _bring("https://" + line[0] + line[1] + about.uri_encode() + line[2])
	var said: Variant = JSON.parse_string(body.get_string_from_utf8()) if body is PackedByteArray else null
	var found := {}
	if said is Dictionary:
		found = _read(need, said)
		if line[3] > 0.0 and not found.is_empty():
			_keep(need + ":" + about, JSON.stringify(found).to_utf8_buffer())
	_give(done, found)


func _fetch_picture(address: String, done: Callable) -> void:
	var host := address.trim_prefix("https://").get_slice("/", 0)
	if not address.begins_with("https://") or not PICTURES.has(host):
		_give(done, null)
		return
	var bytes := _kept_bytes(address, KEEP_DAYS)
	if bytes.is_empty():
		var body: Variant = await _bring(address)
		if not body is PackedByteArray:
			_give(done, null)
			return
		bytes = body
	var picture := picture_from(bytes)
	if picture:
		_keep(address, bytes)
	_give(done, picture)


## Only the kinds of picture we know, and only of a sensible size.
static func picture_from(bytes: PackedByteArray) -> Image:
	if bytes.size() < 32:
		return null
	var picture := Image.new()
	var error := ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0xFF and bytes[1] == 0xD8:
		error = picture.load_jpg_from_buffer(bytes)
	elif bytes[0] == 0x89 and bytes[1] == 0x50:
		error = picture.load_png_from_buffer(bytes)
	elif bytes.slice(8, 12).get_string_from_ascii() == "WEBP":
		error = picture.load_webp_from_buffer(bytes)
	if error != OK or picture.get_width() < 16 or picture.get_height() < 16 or picture.get_width() > 4096 or picture.get_height() > 4096:
		return null
	var big := maxi(picture.get_width(), picture.get_height())
	if big > 400:
		picture.resize(maxi(picture.get_width() * 400 / big, 1), maxi(picture.get_height() * 400 / big, 1), Image.INTERPOLATE_BILINEAR)
	picture.convert(Image.FORMAT_RGBA8)
	return picture


func _give(done: Callable, what: Variant) -> void:
	if done.is_valid():
		done.call(what)


## The bytes at an address, or null and a reason.
func _bring(address: String) -> Variant:
	if _now() < _quiet_until:
		return null
	if asked_today >= A_DAY:
		trouble = "that's enough for one day"
		return null
	asked_today += 1
	_next_at = _now() + APART
	if _http.request(address, ["User-Agent: " + WHO, "Accept: application/json, image/*"]) != OK:
		trouble = "couldn't ask"
		return null
	var r: Array = await _http.request_completed
	_next_at = _now() + APART
	var code: int = r[1]
	if r[0] == HTTPRequest.RESULT_SUCCESS and code == 200:
		trouble = ""
		_setback = 60.0
		last_answer_at = _now()
		return r[3]
	if code in [429, 500, 502, 503]:
		# Asked too much, or they're busy. Leave them alone, longer each time.
		trouble = "they need a rest"
		for header: String in r[2]:
			if header.to_lower().begins_with("retry-after:"):
				_setback = maxf(_setback, float(header.get_slice(":", 1).strip_edges()))
		_quiet_until = _now() + _setback
		_setback = minf(_setback * 2.0, 3600.0)
	elif code == 0:
		trouble = "nobody answers"
		_quiet_until = _now() + 90.0
	else:
		trouble = "nothing there"
	return null


# --- Reading the answers ------------------------------------------------------------------
# Whatever comes back, only the parts we expect are taken, and only if they're what we expect.

static func _read(need: String, said: Dictionary) -> Dictionary:
	match need:
		"article":
			for page: Dictionary in _pages(said):
				if page.get("missing", false) or page.has("pageprops"):
					return {}
				var picture: Variant = page.get("thumbnail")
				return {"title": _text(page, "title"), "description": _text(page, "description"), "text": _text(page, "extract").left(4000),
					"picture": _text(picture, "source") if picture is Dictionary else ""}
		"like", "any":
			var out := []
			for page: Dictionary in _pages(said):
				out.append([_text(page, "title"), _text(page, "description")])
			return {"pages": out} if not out.is_empty() else {}
		"art":
			var ids: Variant = said.get("objectIDs")
			if ids is Array:
				return {"ids": ids.slice(0, 40).filter(func(i: Variant) -> bool: return i is float).map(func(i: float) -> int: return int(i))}
		"artwork":
			if said.get("isPublicDomain") != true or _text(said, "primaryImageSmall") == "":
				return {}
			var tags: Variant = said.get("tags")
			var about := ""
			if tags is Array:
				for t: Variant in tags:
					if t is Dictionary:
						about += " " + _text(t, "term")
			return {"title": _text(said, "title"), "by": _text(said, "artistDisplayName"), "when": _text(said, "objectDate"), "kind": _text(said, "classification"), "about": about, "picture": _text(said, "primaryImageSmall")}
		"shaking":
			var out := []
			var all: Variant = said.get("features")
			if all is Array:
				for f: Variant in all:
					if f is Dictionary and f.get("properties") is Dictionary and f.properties.get("mag") is float:
						out.append([f.properties.mag, _text(f.properties, "place")])
			return {"places": out}
	return {}


static func _pages(said: Dictionary) -> Array:
	var q: Variant = said.get("query")
	if q is Dictionary and q.get("pages") is Array:
		return q.pages.filter(func(p: Variant) -> bool: return p is Dictionary)
	return []


static func _text(from: Dictionary, key: String) -> String:
	var v: Variant = from.get(key)
	return v if v is String else ""


# --- Keeping what was found ---------------------------------------------------------------

func _place_of(what: String) -> String:
	return folder.path_join(what.sha256_text().left(32))


func _keep(what: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(_place_of(what), FileAccess.WRITE)
	if file:
		file.store_buffer(bytes)


func _kept_bytes(what: String, days: float) -> PackedByteArray:
	var place := _place_of(what)
	if days <= 0.0 or not FileAccess.file_exists(place) or Time.get_unix_time_from_system() - FileAccess.get_modified_time(place) > days * 86400.0:
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(place)


func _kept(what: String, days: float) -> Variant:
	var bytes := _kept_bytes(what, days)
	return JSON.parse_string(bytes.get_string_from_utf8()) if not bytes.is_empty() else null


static func _clear_old() -> void:
	var files := []
	var all := 0
	for name in DirAccess.get_files_at(folder):
		var place := folder.path_join(name)
		var size := FileAccess.get_file_as_bytes(place).size()
		files.append([FileAccess.get_modified_time(place), size, place])
		all += size
	files.sort()
	for f: Array in files:
		if all < KEEP_BYTES:
			break
		DirAccess.remove_absolute(f[2])
		all -= f[1]
