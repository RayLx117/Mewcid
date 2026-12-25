class_name Services
extends Node
## Everything out there that has no page to look at, but does give answers: numbers, sounds, shapes, tunes, the
## height of the ground. An animal only says what it needs. Where that is asked is written down here:
## well-known, free, public places that need no account.
##
## An answer is only ever data. It has a size limit, is read for the few fields we expect, and the rest is
## thrown away. Slow and polite: one question at a time, a pause between them, a daily limit for each place, and a longer
## and longer rest for whoever says they're busy. What was found is kept, so nothing is asked twice.
## Nothing about you or this computer is sent, only the question.

const WHO := "VirtualPet/1.0 (Godot game; asks one thing at a time)"
const APART := 1.2              # seconds between questions
const SLOWLY := 7.0             # and for Wikipedia and its family, who ask programs to take it easy
const FAMILY := "wikimedia.org|wikipedia.org|wikidata.org|wiktionary.org"
const A_DAY := 600              # for each place
const PATIENCE := 15.0
const MOST := 20 * 1024 * 1024  # bytes in one answer
const KEEP_DAYS := 30.0
const KEEP_BYTES := 150 * 1024 * 1024

## Every building and every part of one around a place. See footprint.gd.
const HOUSES := "%5Bout%3Ajson%5D%5Btimeout%3A25%5D%3B%28way%28around%3A130%2C{0}%2C{1}%29%5Bbuilding%5D%3Brelation%28around%3A130%2C{0}%2C{1}%29%5Bbuilding%5D%3Bway%28around%3A130%2C{0}%2C{1}%29%5B%22building%3Apart%22%5D%3Brelation%28around%3A130%2C{0}%2C{1}%29%5B%22building%3Apart%22%5D%3B%29%3Bout%20tags%20geom%3B"

## need: [address with {0}, {1}... for the parts of the question, days an answer stays good]
const LINES := {
	"weather": ["https://api.open-meteo.com/v1/forecast?current=temperature_2m,precipitation,cloud_cover,wind_speed_10m,wind_direction_10m&latitude={0}&longitude={1}", 0.0],
	"sea": ["https://marine-api.open-meteo.com/v1/marine?current=wave_height,sea_level_height_msl&latitude={0}&longitude={1}", 0.0],
	"where": ["https://geocoding-api.open-meteo.com/v1/search?count=1&language=en&format=json&name={0}", 30.0],
	"shaking": ["https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/2.5_day.geojson", 0.0],
	"sunstorm": ["https://services.swpc.noaa.gov/products/noaa-planetary-k-index.json", 0.0],
	"station": ["https://api.wheretheiss.at/v1/satellites/25544", 0.0],
	"seen": ["https://api.inaturalist.org/v1/observations?order_by=created_at&per_page=10&quality_grade=research&taxon_name={0}", 0.0],
	"edits": ["https://en.wikipedia.org/w/api.php?action=query&format=json&formatversion=2&list=recentchanges&rcnamespace=0&rctype=edit%7Cnew&rcshow=!bot&rclimit=25&rcprop=title%7Cids", 0.0],
	"sound": ["https://commons.wikimedia.org/w/api.php?action=query&format=json&formatversion=2&generator=search&gsrnamespace=6&gsrlimit=12&gsrsearch=filetype%3Aaudio%20{0}&prop=imageinfo&iiprop=url%7Cmime%7Csize%7Cextmetadata&iiextmetadatafilter=LicenseShortName%7CArtist", 30.0],
	"recording": ["https://api.openverse.org/v1/audio/?license=cc0,by,by-sa&page_size=12&q={0}", 30.0],
	"model": ["https://commons.wikimedia.org/w/api.php?action=query&format=json&formatversion=2&generator=search&gsrnamespace=6&gsrlimit=20&gsrsearch=filetype%3A3d%20{0}&prop=imageinfo&iiurlwidth=320&iiprop=url%7Cmime%7Csize%7Cextmetadata&iiextmetadatafilter=LicenseShortName%7CArtist", 30.0],
	"model_too": ["https://commons.wikimedia.org/w/api.php?action=query&format=json&formatversion=2&generator=search&gsrnamespace=6&gsrlimit=20&gsrsearch={0}%20stl&prop=imageinfo&iiprop=url%7Cmime%7Csize%7Cextmetadata&iiextmetadatafilter=LicenseShortName%7CArtist", 30.0],
	"sketch": ["https://api.sketchfab.com/v3/search?q={0}&type=models&downloadable=true&count=24", 14.0],
	"sketch_page": ["https://api.sketchfab.com/v3/search?q={0}&type=models&downloadable=true&count=24&cursor={1}", 14.0],
	"museum": ["https://3d-api.si.edu/api/v1.0/content/file/search?q={0}&file_type=glb&usage=Download3D&rows=80", 30.0],
	"sketch_liked": ["https://api.sketchfab.com/v3/search?q={0}&type=models&downloadable=true&count=24&sort_by=-likeCount", 14.0],
	"sketch_built": ["https://api.sketchfab.com/v3/search?q={0}&type=models&downloadable=true&count=24&categories=architecture", 14.0],
	"fuel": ["https://fuel.gazebosim.org/1.0/models?q={0}&per_page=40", 30.0],
	"kit": ["https://www.blenderkit.com/api/v1/search/?query={0}+asset_type:model+is_free:true&page_size=30", 30.0],
	"haven": ["https://api.polyhaven.com/assets?type=models", 30.0],
	"oga": ["https://opengameart.org/art-search-advanced?keys={0}&field_art_type_tid%5B%5D=10", 30.0],
	"scans": ["https://threedscans.com/wp-json/wp/v2/posts?search={0}&per_page=20&_fields=id,link,title", 30.0],
	"zenodo": ["https://zenodo.org/api/records?q={0}&file_type=glb&size=20&sort=bestmatch", 30.0],
	"osm3d": ["https://3dmr.eu/api/search/title/{0}", 30.0],
	"osm3d_one": ["https://3dmr.eu/api/info/{0}", 30.0],
	"there": ["https://huggingface.co/api/datasets/allenai/objaverse/paths-info/main", 30.0],
	"roll_drawer": ["https://en.wikipedia.org/w/api.php?action=query&format=json&formatversion=2&list=categorymembers&cmprop=title&cmtype=page%7Csubcat&cmlimit=400&cmtitle=Category:{0}&cmstartsortkeyprefix={1}", 7.0],
	"roll_known": ["https://www.wikidata.org/w/api.php?action=wbgetentities&format=json&sites=enwiki&props=descriptions%7Csitelinks&languages=en&titles={0}", 7.0],
	"roll_day": ["https://en.wikipedia.org/api/rest_v1/feed/featured/{0}", 0.0],
	"article": ["https://en.wikipedia.org/w/api.php?action=query&format=json&formatversion=2&prop=extracts&explaintext=1&redirects=1&titles={0}", 30.0],
	"place": ["https://en.wikipedia.org/w/api.php?action=query&format=json&formatversion=2&generator=search&gsrlimit=5&gsrnamespace=0&prop=coordinates%7Cpageprops&ppprop=wikibase_item&colimit=5&gsrsearch={0}", 30.0],
	"houses": ["https://overpass-api.de/api/interpreter?data=" + HOUSES, 60.0],
	"tunes": ["https://thesession.org/tunes/search?format=json&q={0}", 30.0],
	"tune": ["https://thesession.org/tunes/{0}?format=json", 30.0],
}
## Files only come from these corners.
const FILES := [
	"https://raw.githubusercontent.com/nasa/NASA-3D-Resources/master/",
	"https://upload.wikimedia.org/wikipedia/commons/",
	"https://cdn.freesound.org/previews/",
	"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/",
	ModelShelf.FILES,
	ModelHunt.STORE,
	Web.LISTS,
	"https://3d-api.si.edu/content/document/",
	ModelSites.ZENODO,
	ModelSites.OSM,
	ModelSites.AMAZON,
]
const FREE := "(?i)^(?!.*\\b(?:nc|nd|noncommercial|noderiv\\w*)\\b)(cc0|public domain|pd|cc[ -]by([ -]sa)?([ -][\\d.]+)?|by|by-sa|pdm|no restrictions)"

## Hugging Face sends one on to where its files lie. Nobody else gets to do that.
const SENDS_ON := {"https://huggingface.co/": ".hf.co"}

## Automatic checks never touch the internet. They can put answers here: need -> func(about) -> Dictionary, "file" -> func(address) -> PackedByteArray.
static var pretend := false
var asleep := false             # while hours go by in seconds nobody asks the web anything
static var pretended := {}
static var folder := "user://found"

var web: Web                    # its switch is the switch for all of the internet
var _code := 0                  # how the last answer began
var trouble := ""               # why the last question got no answer
var unsure := false             # the last one couldn't be asked, so nothing came. That doesn't mean there is nothing

var _waiting: Array = []        # [need or "file" or "feed", about or address, callback]
var _busy := false
var _http := HTTPRequest.new()
var _next_at := 0.0
var _family_at := 0.0
var _rest := {}                 # host -> [quiet until, how long next time]
var _asked := {}                # host -> how often today
var _day := ""
static var _free: RegEx


func _ready() -> void:
	_http.max_redirects = 0     # an answer from somewhere else is no answer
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


## done gets what came back, always, sooner or later: empty if there was no answer.
## about: the parts of the question, with commas in between where there are more.
## first: somebody sits there and waits for it.
func ask(need: String, about: String, done: Callable, first := false) -> void:
	if asleep:
		done.call({})
		return
	if pretend:
		done.call(pretended[need].call(about) if pretended.has(need) else {})
	elif first and need in ModelSites.NEEDS:
		_ask_beside(need, about, done)
	elif _waiting.size() > (40 if not first else 90):
		done.call({})
	elif first: # behind the others of that kind. Which of them can be had comes before anything else
		var at := 0
		while need != "there" and at < _waiting.size() and _waiting[at].size() > 3:
			at += 1
		_waiting.insert(at, [need, about, done, true])
	else:
		_waiting.append([need, about, done])


var _beside_at := {}            # host -> when it may be asked again

## Somebody sits there and waits, and every one of these lives somewhere else. So they can all be asked at once, each of them slowly.
func _ask_beside(need: String, about: String, done: Callable) -> void:
	var address := address_of(need, about)
	var host := Page.host_of(address)
	var kept := _kept(address, LINES[need][1])
	var found: Variant = parse(kept.get_string_from_utf8()) if not kept.is_empty() else null
	if found is Dictionary:
		_give(done, found)
		return
	found = {}
	if web.on and _now() >= _rest.get(host, [0.0])[0] and _asked.get(host, 0) < A_DAY:
		var at := maxf(_beside_at.get(host, 0.0), _now())
		_beside_at[host] = at + APART
		_asked[host] = _asked.get(host, 0) + 1
		if at > _now():
			await get_tree().create_timer(at - _now(), true, false, true).timeout
		var code := [0]
		var body := await ModelSites._load(self, address, MOST, code)
		if code[0] in [401, 403, 429, 500, 502, 503]:
			_rest[host] = [_now() + (21600.0 if code[0] < 429 else 90.0), 180.0]
		if not body.is_empty():
			found = ModelSites.from_page(body.get_string_from_utf8()) if need == "oga" else read(need, parse(body.get_string_from_utf8()))
			if not found.is_empty():
				_keep(address, JSON.stringify(found).to_utf8_buffer())
	_give(done, found)


## The bytes of a file from one of the known corners, or empty.
func ask_file(address: String, done: Callable) -> void:
	if asleep:
		done.call(PackedByteArray())
		return
	if pretend:
		done.call(pretended["file"].call(address) if pretended.has("file") else PackedByteArray())
	elif not (ModelSites.is_one(address) or FILES.any(func(f: String) -> bool: return address.begins_with(f))) or address.uri_decode().contains("..") or not Web._is_plain(address):
		done.call(PackedByteArray())
	else:
		_waiting.append(["file", address, done])


const PICKED := 48 * 1024 * 1024 # bytes, for a 3D file
var _picking: HTTPRequest

## A file you clicked on yourself, wherever it lies. It only gets read as a shape or a picture, never kept, never opened by anything else.
## Only from public places, and also when they send it on to somewhere else.
func fetch_picked(address: String, done: Callable) -> void:
	if pretend:
		done.call(pretended["file"].call(address) if pretended.has("file") else PackedByteArray())
		return
	if web and not web.on:
		done.call(PackedByteArray())
		return
	if ModelSites.is_one(address):
		done.call(await ModelSites.bring(self, address))
		return
	if _picking == null:
		_picking = HTTPRequest.new()
		_picking.max_redirects = 0
		_picking.timeout = 60.0
		_picking.body_size_limit = PICKED
		_picking.use_threads = true
		add_child(_picking)
		var proxy := OS.get_environment("HTTPS_PROXY").trim_prefix("http://").trim_suffix("/")
		if proxy.get_slice_count(":") == 2 and not proxy.contains("@"):
			_picking.set_https_proxy(proxy.get_slice(":", 0), int(proxy.get_slice(":", 1)))
	_picking.cancel_request()
	for hop in 6:
		if not is_public(address) or _picking.request(address, ["User-Agent: " + WHO]) != OK:
			break
		var r: Array = await _picking.request_completed
		if r[1] == 200 and r[0] == HTTPRequest.RESULT_SUCCESS:
			done.call(r[3])
			return
		var next := ""
		if r[1] in [301, 302, 303, 307, 308]:
			for header: String in r[2]:
				if header.to_lower().begins_with("location:"):
					next = header.substr(9).strip_edges()
		if next == "":
			break
		address = next if next.contains("://") else ("https:" + next if next.begins_with("//") else "https://" + address.get_slice("://", 1).get_slice("/", 0) + ("" if next.begins_with("/") else "/") + next)
	done.call(PackedByteArray())


## A real name out there, behind a lock. No numbers, and nothing of your own house.
static func is_public(address: String) -> bool:
	return address.begins_with("https://") and address.length() < 4000 and Web._is_plain(address) and Pastime._match(Web.OUT_THERE).search(address.get_slice("://", 1).get_slice("/", 0).get_slice("?", 0).get_slice("#", 0).get_slice(":", 0).to_lower()) != null


func _now() -> float:
	return Time.get_ticks_msec() * 0.001


func _process(_delta: float) -> void:
	if _busy or _waiting.is_empty() or _now() < _next_at:
		return
	var today := Time.get_date_string_from_system()
	if today != _day:
		_day = today
		_asked = {}
	_busy = true
	var row: Array = _waiting.pop_front()
	if row[0] == "file":
		await _fetch_file(row[1], row[2])
	else:
		await _fetch(row[0], row[1], row[2])
	_busy = false


static func address_of(need: String, about: String) -> String:
	var out: String = LINES[need][0] if LINES.has(need) else ""
	if need in ["news", "page"]:
		return about.get_slice("\n", 0)
	if need == "roll_drawer":
		return out.replace("{0}", about.get_slice("\n", 0).left(120).uri_encode()).replace("{1}", about.get_slice("\n", 1).left(4).uri_encode())
	if need == "sketch_page":
		var to := about.get_slice("\n", 1)
		return out.replace("{0}", about.get_slice("\n", 0).left(80).uri_encode()).replace("{1}", to.left(80).uri_encode()) if to != "" else ""
	if out.contains("{1}"):
		var parts := about.split(",")
		if parts.size() != 2 or not parts[0].is_valid_float() or not parts[1].is_valid_float():
			return ""
		return out.replace("{0}", parts[0]).replace("{1}", parts[1])
	if need.begins_with("roll_"): # see roller.gd
		return out.replace("{0}", about.left(1400).uri_encode().replace("%2F", "/"))
	return out.replace("{0}", about.left(80).uri_encode())


func _fetch(need: String, about: String, done: Callable) -> void:
	var address := address_of(need, about)
	var days: float = LINES[need][1] if LINES.has(need) else 0.0
	# News comes from wherever an animal liked to read, so it has to be somewhere it may go.
	if address == "" or (need in ["news", "page"] and (web == null or not web.may_go(address))):
		_give(done, {})
		return
	if need == "page":
		_give(done, await _read_number(address, about.get_slice("\n", 1)))
		return
	var asks := ""
	var key := address
	if need == "there": # many questions in one
		asks = paths_asked(about)
		key = "%s#%s" % [address, about]
	var kept := _kept(key, days)
	if not kept.is_empty():
		var before: Variant = parse(kept.get_string_from_utf8())
		if before is Dictionary:
			unsure = false
			_give(done, before)
			return
	var body := await _bring(address, "application/rss+xml, application/atom+xml" if need == "news" else "application/json", asks)
	unsure = body.is_empty() and trouble != "nothing there"
	var found := {}
	if need == "news":
		found = news_from(body)
	elif need == "oga":
		found = ModelSites.from_page(body.get_string_from_utf8())
	elif not body.is_empty():
		found = read(need, parse(body.get_string_from_utf8()))
	if days > 0.0 and not found.is_empty():
		_keep(key, JSON.stringify(found).to_utf8_buffer())
	_give(done, found)


## The numbers next to some words in the plain text of a page, if the site doesn't mind programs reading it.
func _read_number(address: String, label: String) -> Dictionary:
	var home := "https://" + address.get_slice("://", 1).get_slice("/", 0) + "/robots.txt"
	var robots := _kept(home, 7.0)
	if robots.is_empty():
		robots = await _bring(home, "text/plain")
		if robots.is_empty():
			if _code < 400 or _code >= 500 or _code == 429: # nobody said anything, so better not
				return {}
			robots = "User-agent: *\nAllow: /".to_utf8_buffer() # there is no such page, so nobody minds
		_keep(home, robots.slice(0, 200000))
	if not Threads.allowed(robots.get_string_from_utf8(), address):
		trouble = "they'd rather not be read by programs"
		return {}
	while _now() < _next_at:
		await get_tree().process_frame
	var body := await _bring(address, "text/html")
	if body.is_empty() or body.size() > 3 * 1024 * 1024:
		return {}
	var out := {}
	var text := body.get_string_from_utf8()
	var task := WorkerThreadPool.add_task(func() -> void: out.merge(Threads.find_in(text, label)))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return out


func _fetch_file(address: String, done: Callable) -> void:
	var bytes := _kept(address, KEEP_DAYS)
	if bytes.is_empty():
		bytes = await _bring(address, "*/*") if not ModelSites.is_one(address) else await ModelSites.bring(self, address)
		if not bytes.is_empty():
			_keep(address, bytes)
	_give(done, bytes)


func _give(done: Callable, what: Variant) -> void:
	if done.is_valid():
		done.call(what)


## Seconds until the place at this address may be asked again.
func rests(address: String) -> float:
	return maxf(_rest.get(Page.host_of(address), [0.0])[0] - _now(), 0.0)


## Where in the library a model lies isn't known, only that it's in one of its 160 rooms. It answers with the ones that are there.
static func paths_asked(uids: String) -> String:
	var paths := PackedStringArray()
	for uid in uids.split(",", false):
		for room in 160:
			paths.append("glbs/000-%03d/%s.glb" % [room, uid])
	return JSON.stringify({"paths": paths})


## asks: what is sent along, if it's more than an address.
func _bring(address: String, kinds: String, asks := "") -> PackedByteArray:
	var host := Page.host_of(address)
	if web and not web.on:
		trouble = "the internet is switched off"
		return PackedByteArray()
	if _now() < _rest.get(host, [0.0])[0]:
		return PackedByteArray()
	if _asked.get(host, 0) >= A_DAY:
		trouble = "that's enough for one day"
		return PackedByteArray()
	var kin := Array(FAMILY.split("|")).any(func(f: String) -> bool: return host == f or host.ends_with("." + f))
	if kin and _now() < _family_at:
		await get_tree().create_timer(_family_at - _now(), true, false, true).timeout
	_asked[host] = _asked.get(host, 0) + 1
	_code = 0
	_next_at = _now() + APART
	var heads := ["User-Agent: " + WHO, "Accept: " + kinds]
	if asks != "":
		heads.append("Content-Type: application/json")
	if _http.request(address, heads, HTTPClient.METHOD_GET if asks == "" else HTTPClient.METHOD_POST, asks) != OK:
		trouble = "couldn't ask"
		return PackedByteArray()
	var r: Array = await _http.request_completed
	_next_at = _now() + APART
	if kin:
		_family_at = _now() + SLOWLY
	for home: String in SENDS_ON:
		if r[1] in [302, 307] and address.begins_with(home):
			for header: String in r[2]:
				var to := header.substr(9).strip_edges()
				if header.to_lower().begins_with("location:") and to.begins_with("https://") and Page.host_of(to).ends_with(SENDS_ON[home]) and Web._is_plain(to) and _http.request(to, ["User-Agent: " + WHO]) == OK:
					r = await _http.request_completed
					break
	var code: int = r[1]
	_code = code
	if r[0] == HTTPRequest.RESULT_SUCCESS and code == 200:
		trouble = ""
		_rest.erase(host)
		return r[3]
	var pause: float = _rest.get(host, [0.0, 45.0])[1]
	if code in [429, 500, 502, 503]:
		# Asked too much, or they're busy. Leave them alone, longer each time.
		trouble = "they need a rest"
		for header: String in r[2]:
			if header.to_lower().begins_with("retry-after:"):
				pause = maxf(pause, float(header.get_slice(":", 1).strip_edges()))
		_rest[host] = [_now() + pause, minf(pause * 3.0, 21600.0)]
	elif code in [401, 403, 410]: # they'd rather not
		trouble = "they don't want to"
		_rest[host] = [_now() + 21600.0, 21600.0]
	elif code == 0:
		trouble = "nobody answers"
		_rest[host] = [_now() + pause, minf(pause * 2.0, 3600.0)]
	else:
		trouble = "nothing there"
	return PackedByteArray()


# --- Reading the answers --------------------------------------------------------------------
# Only what we expect is taken, and only if it is what we expect. Numbers may come as text.

## Like JSON.parse_string, but quiet when it's nonsense.
static func parse(text: String) -> Variant:
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null


static func number(v: Variant) -> float:
	if v is float or v is int:
		return float(v) if is_finite(v) else NAN
	return float(v) if v is String and v.is_valid_float() else NAN


static func words(v: Variant, most := 120) -> String:
	return Gate.plain(v).left(most) if v is String else ""


static func _dict(v: Variant, key: String) -> Dictionary:
	return v[key] if v is Dictionary and v.get(key) is Dictionary else {}


static func _list(v: Variant, key: String) -> Array:
	return v[key].filter(func(e: Variant) -> bool: return e is Dictionary) if v is Dictionary and v.get(key) is Array else []


static func read(need: String, said: Variant) -> Dictionary:
	var out := {}
	if need.begins_with("roll_"):
		return Roller.read(need, said)
	if need in ["fuel", "kit", "haven", "scans", "zenodo", "osm3d", "osm3d_one"]:
		return ModelSites.read(need, said)
	match need:
		"article": # what an encyclopedia says about it, only the words
			for p: Dictionary in _list(_dict(said, "query"), "pages"):
				if p.get("extract") is String and p.extract.length() > 40:
					return {"text": p.extract.left(40000)}
		"place":
			var all := []
			for p: Dictionary in _list(_dict(said, "query"), "pages"):
				var one := {"title": words(p.get("title"), 80), "rank": number(p.get("index")), "item": words(_dict(p, "pageprops").get("wikibase_item"), 20)}
				if one.title == "":
					continue
				if is_nan(one.rank):
					one.rank = 99.0
				for c in _list(p, "coordinates"):
					if not is_nan(number(c.get("lat"))) and not is_nan(number(c.get("lon"))):
						one.at = [number(c.lat), number(c.lon)]
				all.append(one)
			all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank < b.rank)
			return {"places": all} if not all.is_empty() else {}
		"houses":
			return Footprint.read(said)
		"weather", "sea":
			var now := _dict(said, "current")
			for row: Array in [["wind", "wind_speed_10m"], ["rain", "precipitation"], ["heat", "temperature_2m"], ["clouds", "cloud_cover"], ["from", "wind_direction_10m"], ["waves", "wave_height"], ["tide", "sea_level_height_msl"]]:
				var n := number(now.get(row[1]))
				if not is_nan(n):
					out[row[0]] = n
		"where":
			for p: Dictionary in _list(said, "results"):
				if not is_nan(number(p.get("latitude"))) and not is_nan(number(p.get("longitude"))) and p.get("name") is String:
					return {"name": words(p.name, 40), "at": [number(p.latitude), number(p.longitude)]}
		"shaking":
			var things := []
			for f in _list(said, "features"):
				var about := _dict(f, "properties")
				if f.get("id") is String and not is_nan(number(about.get("mag"))):
					things.append([f.id, words(about.get("place"))])
			return {"things": things} if not things.is_empty() else {}
		"sunstorm":
			# A table with its names on top, or a list of rows that each say their names.
			if said is Array and not said.is_empty():
				var last: Variant = said[-1]
				var n := NAN
				if last is Dictionary:
					n = number(last.get("Kp", last.get("kp_index", last.get("kp"))))
				elif last is Array and last.size() > 1:
					n = number(last[1])
				if not is_nan(n):
					return {"sunstorm": n}
		"station":
			if said is Dictionary:
				var at := Vector2(number(said.get("latitude")), number(said.get("longitude")))
				if at.is_finite():
					return {"at": [at.x, at.y]}
		"seen":
			var things := []
			for o in _list(said, "results"):
				if not is_nan(number(o.get("id"))):
					things.append([str(int(number(o.id))), words(o.get("place_guess"))])
			return {"things": things} if not things.is_empty() else {}
		"edits":
			var things := []
			for e in _list(_dict(said, "query"), "recentchanges"):
				if e.get("title") is String and not is_nan(number(e.get("revid"))):
					things.append([str(int(number(e.revid))), words(e.title) if Gate.kind_words(e.title) else ""])
			return {"things": things} if not things.is_empty() else {}
		"sound":
			var all := []
			for p in _list(_dict(said, "query"), "pages"):
				for i in _list(p, "imageinfo"):
					var more := _dict(i, "extmetadata")
					all.append(_sound(p.get("title"), i.get("url"), _dict(more, "LicenseShortName").get("value"), _dict(more, "Artist").get("value"), number(i.get("size"))))
			return _sounds(all)
		"model", "model_too":
			var all := []
			for p in _list(_dict(said, "query"), "pages"):
				for i in _list(p, "imageinfo"):
					var more := _dict(i, "extmetadata")
					var one := _shared(p.get("title"), i.get("url"), _dict(more, "LicenseShortName").get("value"), _dict(more, "Artist").get("value"), number(i.get("size")), ["stl"])
					if not one.is_empty() and i.get("thumburl") is String and i.thumburl.begins_with("https://upload.wikimedia.org/wikipedia/commons/"):
						one.thumb = i.thumburl
					all.append(one)
			all = all.filter(func(s: Dictionary) -> bool: return not s.is_empty())
			return {"models": all} if not all.is_empty() else {}
		"sketch", "sketch_liked", "sketch_page", "sketch_built":
			var all := []
			for m in _list(said, "results"):
				var whose := words(_dict(m, "user").get("displayName", _dict(m, "user").get("username")), 50)
				var license := str(_dict(m, "license").get("label", "")).to_lower()
				var by := "CC0" if license.contains("cc0") or license.contains("public domain") else ("CC BY" if license.contains("attribution") and not license.contains("non") and not license.contains("nod") and not license.contains("no d") else "")
				if by == "" or m.get("isAgeRestricted") == true or not m.get("uid") is String or Pastime._match("^[0-9a-f]{32}$").search(m.uid) == null:
					continue
				all.append({"uid": m.uid, "name": words(m.get("name"), 80), "likes": maxf(number(m.get("likeCount")), 0.0), "faces": maxf(number(m.get("faceCount")), 0.0), "credit": "%s on Sketchfab, %s" % [whose, by],
					"shelves": _list(m, "categories").map(func(c: Dictionary) -> String: return str(c.get("slug", c.get("name", ""))).to_lower())})
				var wide := 0.0
				for t in _list(_dict(m, "thumbnails"), "images"): # the smallest that is big enough
					if t.get("url") is String and t.url.begins_with("https://media.sketchfab.com/") and number(t.get("width")) > 199.0 and (wide == 0.0 or number(t.width) < wide):
						wide = number(t.width)
						all[-1].thumb = t.url
			if all.is_empty():
				return {}
			var on: Variant = _dict(said, "cursors").get("next")
			return {"models": all, "next": on.left(80) if on is String else ""}
		"museum":
			var best := {} # each of them comes in a few sizes
			for r in _list(said, "rows"):
				var c := _dict(r, "content")
				var file := str(c.get("uri", ""))
				var box := Pastime._match("^https://3d-api\\.si\\.edu/content/document/3d_package:[0-9a-f-]{36}/").search(file)
				var heavy := number(c.get("file_size"))
				if box == null or c.get("draco_compressed") == true or file.contains("draco") or not file.ends_with(".glb") or not r.get("title") is String or is_finite(heavy) and heavy > PICKED:
					continue
				var name := words(RegEx.create_from_string("<[^>]*>").sub(r.title, "", true), 80)
				if name == "" or not Gate.kind_words(name):
					continue
				var had: Dictionary = best.get(box.get_string(), {})
				if had.is_empty() or is_finite(heavy) and heavy < had.get("bytes", INF):
					best[box.get_string()] = {"name": name, "file": file, "page": "https://3d.si.edu/", "credit": "Smithsonian Institution, CC0", "off": 0.5, "thumb": box.get_string() + "scene-image-low.jpg"}
					if is_finite(heavy):
						best[box.get_string()].bytes = heavy
			return {"models": best.values()} if not best.is_empty() else {}
		"there":
			var files := {}
			for f: Variant in said if said is Array else []:
				if f is Dictionary and f.get("path") is String and Pastime._match("^glbs/000-\\d{3}/[0-9a-f]{32}\\.glb$").search(f.path):
					files[f.path.get_file().get_basename()] = [f.path, maxf(number(f.get("size")), 0.0)]
			return {"files": files} if not files.is_empty() else {}
		"recording":
			var all := []
			for a in _list(said, "results"):
				all.append(_sound(a.get("title"), a.get("url"), a.get("license"), a.get("creator"), 0.0))
			return _sounds(all)
		"tunes":
			var all := []
			for t in _list(said, "tunes"):
				if not is_nan(number(t.get("id"))) and Gate.kind_words(words(t.get("name"))):
					all.append([str(int(number(t.id))), words(t.get("name"), 60)])
			return {"tunes": all.slice(0, 12)} if not all.is_empty() else {}
		"tune":
			for s in _list(said, "settings"):
				if s.get("abc") is String and s.abc.length() < 6000:
					return {"name": words(said.get("name"), 60), "abc": s.abc, "key": words(s.get("key"), 12), "type": words(said.get("type"), 20)}
	return out


static func _sound(title: Variant, url: Variant, license: Variant, by: Variant, size: float) -> Dictionary:
	return _shared(title, url, license, by, size, ["ogg", "oga", "mp3", "wav"])


## A file somebody shares, if everyone may use it, with whose it is.
static func _shared(title: Variant, url: Variant, license: Variant, by: Variant, size: float, kinds: Array) -> Dictionary:
	if _free == null:
		_free = RegEx.create_from_string(FREE)
	if not title is String or not url is String or not license is String or _free.search(license.strip_edges()) == null or not Gate.kind_words(title) or size > MOST:
		return {}
	if not FILES.any(func(f: String) -> bool: return url.begins_with(f)) or not url.get_slice("?", 0).get_extension().to_lower() in kinds:
		return {}
	var who := RegEx.create_from_string("<[^>]*>").sub(by, "", true) if by is String else ""
	return {"name": words(title.trim_prefix("File:").get_basename().replace("_", " "), 60), "address": url, "credit": ("%s, %s" % [words(who, 50), license.left(20)]).trim_prefix(", ")}


static func _sounds(all: Array) -> Dictionary:
	all = all.filter(func(s: Dictionary) -> bool: return not s.is_empty())
	return {"sounds": all} if not all.is_empty() else {}


## What's new on a site, from its own list of news (RSS or Atom).
static func news_from(body: PackedByteArray) -> Dictionary:
	if body.is_empty() or body.size() > 2 * 1024 * 1024:
		return {}
	var x := XMLParser.new()
	if x.open_buffer(body) != OK:
		return {}
	var things := []
	var inside := false
	var tag := ""
	var one := {}
	while x.read() == OK and things.size() < 30:
		match x.get_node_type():
			XMLParser.NODE_ELEMENT:
				tag = x.get_node_name().to_lower()
				if tag in ["item", "entry"]:
					inside = true
					one = {}
				if x.is_empty():
					tag = ""
			XMLParser.NODE_TEXT, XMLParser.NODE_CDATA:
				var said := x.get_node_name() if x.get_node_type() == XMLParser.NODE_CDATA else x.get_node_data()
				if inside and tag in ["title", "guid", "id", "link"] and said.strip_edges() != "":
					one[tag] = one.get(tag, "") + said.strip_edges()
			XMLParser.NODE_ELEMENT_END:
				if x.get_node_name().to_lower() in ["item", "entry"]:
					inside = false
					var id: String = one.get("guid", one.get("id", one.get("link", one.get("title", ""))))
					if id != "":
						things.append([id.left(200), words(one.get("title")) if Gate.kind_words(one.get("title", "")) else ""])
				tag = ""
	return {"things": things} if not things.is_empty() else {}


# --- Keeping -------------------------------------------------------------------------------

static func _path(key: String) -> String:
	return folder.path_join(key.sha256_text().left(32))


static func _kept(key: String, days: float) -> PackedByteArray:
	var path := _path(key)
	if days <= 0.0 or not FileAccess.file_exists(path) or Time.get_unix_time_from_system() - FileAccess.get_modified_time(path) > days * 86400.0:
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(path)


static func _keep(key: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(_path(key), FileAccess.WRITE)
	if file:
		file.store_buffer(bytes)


## Old answers go, and more if there are too many.
static func _clear_old() -> void:
	var all := []
	for name in DirAccess.get_files_at(folder):
		var path := folder.path_join(name)
		all.append([FileAccess.get_modified_time(path), FileAccess.get_size(path), path])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var sum := 0
	for row: Array in all:
		sum += row[1]
		if sum > KEEP_BYTES or Time.get_unix_time_from_system() - row[0] > KEEP_DAYS * 86400.0:
			DirAccess.remove_absolute(row[2])
