class_name ModelSites
extends RefCounted
## All the other places out there that share 3D models with everybody and let a program ask: scans of real statues, household things that
## were scanned for robots, furniture, castles that somebody flew a drone around, buildings made for a map of the world, things for games.
## model_library.gd shows them all to you, model_hunt.gd lets the animals choose from them. Each place has its own way to be asked and
## its own way to hand over a model, and all of that is written down here and nowhere else.
##
## A pick is what model_hunt.gd says, with "thumb" and "from". Its "file" can be more than a file: a list of parts, or a page with the
## file somewhere on it. bring() knows how to get a whole model out of those.
##
## Places that want an account or don't let programs in are left alone: Thingiverse, Printables, MyMiniFactory, Cults, TurboSquid, CGTrader.

## Name of the place: [need in services.gd, what they mostly have]
const PLACES := {
	"Gazebo": ["fuel", "things"], "BlenderKit": ["kit", "things"], "Poly Haven": ["haven", "things"], "Amazon": ["", "things"],
	"OpenGameArt": ["oga", "things"], "3D Scans": ["scans", "statues"], "Zenodo": ["zenodo", "buildings"], "3DMR": ["osm3d", "buildings"],
}
const NEEDS := ["fuel", "kit", "haven", "oga", "scans", "zenodo", "osm3d", "osm3d_one"]
const FUEL := "https://fuel.gazebosim.org/1.0"
const KIT := "https://www.blenderkit.com/api/v1/downloads/"
const HAVEN := "https://api.polyhaven.com/files/"
const HAVEN_THUMBS := "https://cdn.polyhaven.com/asset_img/thumbs/"
const OGA := "https://opengameart.org/"
const SCANS := "https://threedscans.com/"
const ZENODO := "https://zenodo.org/api/records/"
const OSM := "https://3dmr.eu/api/model/"
const AMAZON := "https://amazon-berkeley-objects.s3.amazonaws.com/3dmodels/original/"
const LIST := "res://data/furniture.txt"      # what Amazon calls its things, made by tools/make_furniture.py
const FILES := [ZENODO, OSM, AMAZON]          # whole files that lie there just so
const THUMBS := [FUEL + "/", "https://public.blendkit.com/", "https://public.blenderkit.com/", HAVEN_THUMBS, OGA + "sites/default/files/", ZENODO]
const MOST := 48 * 1024 * 1024                # bytes, for all parts of one together
const PARTS := 24
const OGA_WAITS := 10.0                       # seconds between two questions, they ask for that
const FREE := "(?i)creative commons (?:attribution(?: |-)*(?:share ?alike)?(?: \\d.*)?$|zero|- public|attribution \\d|attribution - share|attribution-share)|public domain|cc0|^cc[ -]by(?:[ -]sa)?(?:[ -][\\d.]+)?$|^oga-by"

static var _furniture := []
static var _oga_at := 0.0


# --- Asking ---------------------------------------------------------------------------------------

## done gets picks. first: somebody sits there and waits.
static func ask(world: World, place: String, name: String, done: Callable, first := false) -> void:
	var words := ModelShelf.words_of(name.get_slice("(", 0))
	match place:
		"Amazon":
			done.call(_from_the_shop(words))
		"Poly Haven":
			world.services.ask("haven", "", func(found: Dictionary) -> void:
				done.call(found.get("models", []).filter(func(m: Dictionary) -> bool: return _is_about(words, m.name, m.get("words", "")))), first)
		"3DMR": # it only says numbers at first
			world.services.ask("osm3d", name, func(found: Dictionary) -> void: _one_by_one(world, found.get("ids", []).slice(0, 8), [], done, first), first)
		_:
			world.services.ask(PLACES[place][0], name, func(found: Dictionary) -> void:
				done.call(found.get("models", []).filter(func(m: Dictionary) -> bool: return _is_about(words, m.name, m.get("words", ""))).map(func(m: Dictionary) -> Dictionary:
					return m.merged({"file": m.file + "#" + "+".join(PackedStringArray(words))}, true) if place == "OpenGameArt" else m)), first)


static func _one_by_one(world: World, ids: Array, had: Array, done: Callable, first: bool) -> void:
	if ids.is_empty():
		done.call(had)
		return
	world.services.ask("osm3d_one", str(int(ids[0])), func(found: Dictionary) -> void:
		had.append_array(found.get("models", []))
		_one_by_one(world, ids.slice(1), had, done, first), first)


## They find a word anywhere. It should be in the name, or be what somebody says it is.
static func _is_about(words: Array, name: String, more := "") -> bool:
	var its := ModelShelf.words_of(split_up(name))
	if words.is_empty() or not Gate.kind_words(name):
		return false
	var all := its + ModelShelf.words_of(more)
	return words.all(func(w: String) -> bool: return all.has(w)) or its.has(words[-1]) and words.size() > 1 or its.has("".join(PackedStringArray(words)))


## "WoodenChair_02" is a wooden chair.
static func split_up(name: String) -> String:
	return Pastime._match("(?<=[a-z])(?=[A-Z])|[_-]+|(?<=[A-Za-z])(?=\\d)").sub(name, " ", true).strip_edges()


static func _from_the_shop(words: Array) -> Array:
	if _furniture.is_empty() and FileAccess.file_exists(LIST):
		for line in FileAccess.get_file_as_string(LIST).split("\n", false):
			var part := line.split("|")
			if part.size() == 2:
				_furniture.append([part[1], part[0], ModelShelf.words_of(part[1])])
	var out := []
	for row: Array in _furniture:
		if not words.is_empty() and words.all(func(w: String) -> bool: return row[2].has(w)):
			out.append({"name": row[0], "file": AMAZON + row[1], "page": "https://amazon-berkeley-objects.s3.amazonaws.com/index.html", "credit": "Amazon.com, CC BY 4.0", "off": 0.5, "from": "Amazon"})
	return out


# --- Understanding the answers ----------------------------------------------------------------------

static func is_free(license: Variant) -> bool:
	return license is String and Pastime._match("(?i)non-?commercial|no-?deriv|\\bn[cd]\\b").search(license) == null and Pastime._match(FREE).search(license.strip_edges()) != null


static func _pick(place: String, name: Variant, file: String, page: String, who: Variant, license: String, thumb := "", more := {}) -> Dictionary:
	var its := Services.words(name, 80) if name is String else ""
	if its == "" or not Gate.kind_words(its) or not Web._is_plain(file):
		return {}
	var by := Services.words(who, 50) if who is String else ""
	return {"name": its, "file": file, "page": page, "credit": "%s%s, %s" % [by + " on " if by != "" else "", place, license.left(24)], "off": 0.5, "thumb": thumb, "from": place}.merged(more)


static func _models(all: Array) -> Dictionary:
	all = all.filter(func(m: Dictionary) -> bool: return not m.is_empty())
	return {"models": all} if not all.is_empty() else {}


## said: what services.gd made of the answer. See PLACES.
static func read(need: String, said: Variant) -> Dictionary:
	var all := []
	match need:
		"fuel":
			for m: Variant in said if said is Array else []:
				if not m is Dictionary or not m.get("owner") is String or not m.get("name") is String or m.get("private") == true or not is_free(m.get("license_name")):
					continue
				var home := "%s/%s/models/%s" % [FUEL, m.owner.uri_encode(), m.name.uri_encode()]
				var thumb: Variant = m.get("thumbnail_url")
				if maxf(Services.number(m.get("filesize")), 0.0) > MOST * 2.0:
					continue
				all.append(_pick("Gazebo", split_up(m.name), home + "/tip/files", "https://app.gazebosim.org/%s/fuel/models/%s" % [m.owner.uri_encode(), m.name.uri_encode()], m.owner, _short(m.license_name),
					FUEL + thumb.uri_encode().replace("%2F", "/") if thumb is String and thumb.begins_with("/") else "", {"words": Services.words(m.get("description"), 200)}))
		"kit":
			for m in Services._list(said, "results"):
				var file := ""
				for f in Services._list(m, "files"):
					if f.get("fileType") in ["gltf", "gltf_godot"] and f.get("downloadUrl") is String and f.downloadUrl.begins_with(KIT) and (file == "" or f.fileType == "gltf_godot"): # they pack the other one very tightly
						file = f.downloadUrl
				if file == "" or m.get("isFree") != true or m.get("sexualizedContent") == true:
					continue
				var who := Services._dict(m, "author")
				all.append(_pick("BlenderKit", m.get("displayName", m.get("name")), file, "https://www.blenderkit.com/asset-gallery-detail/%s/" % str(m.get("assetBaseId", "")).uri_encode(), who.get("fullName"), "CC0" if m.get("license") == "cc_zero" else "Royalty Free",
					m.thumbnailSmallUrl if m.get("thumbnailSmallUrl") is String else ""))
		"haven":
			for id: Variant in said if said is Dictionary else {}:
				var m: Variant = said[id]
				if id is String and m is Dictionary and Pastime._match("^[A-Za-z0-9_-]+$").search(id):
					var whose := Services._dict(m, "authors")
					all.append(_pick("Poly Haven", m.get("name"), HAVEN + id, "https://polyhaven.com/a/" + id, whose.keys()[0] if not whose.is_empty() else "", "CC0", HAVEN_THUMBS + id + ".png?width=256&height=256",
						{"words": " ".join(PackedStringArray((m.get("tags", []) + m.get("categories", [])).filter(func(t: Variant) -> bool: return t is String))).left(300)}))
		"zenodo":
			for r in Services._list(Services._dict(said, "hits"), "hits"):
				var about := Services._dict(r, "metadata")
				var license := str(Services._dict(about, "license").get("id", ""))
				if not is_free(license.replace("-", " ").replace("cc zero", "cc0")):
					continue
				var file := {}
				var thumb := ""
				for f in Services._list(r, "files"):
					var at := str(Services._dict(f, "links").get("self", ""))
					var size := Services.number(f.get("size"))
					if not at.begins_with(ZENODO) or is_nan(size):
						continue
					match str(f.get("key", "")).get_extension().to_lower():
						"glb":
							if size < MOST and size > file.get("bytes", 0.0):
								file = {"at": at, "bytes": size}
						"jpg", "jpeg", "png":
							if size < 3.0e6 and size > 9000.0 and thumb == "":
								thumb = at
				var who := Services._list(about, "creators")
				if not file.is_empty():
					all.append(_pick("Zenodo", about.get("title"), file.at, "https://zenodo.org/records/%d" % int(maxf(Services.number(r.get("id")), 0.0)), who[0].get("name") if not who.is_empty() else "", license.to_upper().replace("-", " "), thumb, {"bytes": file.bytes, "words": " ".join(PackedStringArray((about.get("keywords", []) if about.get("keywords") is Array else []).filter(func(k: Variant) -> bool: return k is String))).left(300)}))
		"osm3d":
			var ids: Array = said.filter(func(n: Variant) -> bool: return n is float or n is int) if said is Array else []
			return {"ids": ids.slice(0, 40)} if not ids.is_empty() else {}
		"osm3d_one":
			if said is Dictionary and not is_nan(Services.number(said.get("id"))):
				var id := int(Services.number(said.id))
				all.append(_pick("3DMR", said.get("title"), OSM + str(id), "https://3dmr.eu/model/%d" % id, "", "CC0" if Services.number(said.get("license")) == 0.0 else "CC BY 4.0"))
		"scans":
			for p: Variant in said if said is Array else []:
				if p is Dictionary and p.get("link") is String and p.link.begins_with(SCANS):
					all.append(_pick("3D Scans", _unwrapped(Services._dict(p, "title").get("rendered")), p.link, p.link, "", "free of copyright"))
	return _models(all)


static func _unwrapped(text: Variant) -> String:
	if not text is String:
		return ""
	return Pastime._match("&#?\\w+;").sub(text.replace("&#8217;", "'").replace("&#8216;", "'").replace("&amp;", "and"), " ", true)


static func _short(license: String) -> String:
	return "CC0" if license.to_lower().contains("zero") or license.to_lower().contains("public") else ("CC BY-SA" if license.to_lower().contains("share") else "CC BY")


## What a page full of results on OpenGameArt shows.
static func from_page(text: String) -> Dictionary:
	var all := []
	for hit in Pastime._match("art-preview-title\"><a href=\"/(content/[a-z0-9_-]+)\">([^<]{1,120})</a>[\\s\\S]{0,900}?<img src='(https://opengameart\\.org/sites/default/files/[^'\\s]{1,300})'").search_all(text.left(400000)):
		if Pastime._match("(?i)\\b(?:kits?|packs?|sets?|assets|tile ?sets?|collection|bundle|pieces|parts|modular|sprites?)\\b|2d\\b").search(hit.get_string(2)) != null: # a hundred walls and towers, but no castle
			continue
		all.append(_pick("OpenGameArt", _unwrapped(hit.get_string(2)), OGA + hit.get_string(1), OGA + hit.get_string(1), "", "free", hit.get_string(3)))
	return _models(all)


# --- Getting a whole one ------------------------------------------------------------------------------

## Is that an address only this here knows how to follow?
static func is_one(address: String) -> bool:
	return address.begins_with(FUEL + "/") and address.ends_with("/files") or [KIT, HAVEN, OGA + "content/"].any(func(f: String) -> bool: return address.begins_with(f)) or address.begins_with(SCANS) and not address.contains("/wp-")


## Everything that belongs to it, as one: see shape_files.gd. Empty if it can't be had.
static func bring(on: Node, address: String) -> PackedByteArray:
	if not Web._is_plain(address) or address.uri_decode().contains(".."):
		return PackedByteArray()
	if address.begins_with(FUEL):
		return await _from_a_list(on, address)
	if address.begins_with(KIT):
		var said: Variant = Services.parse((await _load(on, address + "?scene_uuid=" + _any_number(), 200000)).get_string_from_utf8())
		var to: String = said.filePath if said is Dictionary and said.get("filePath") is String else ""
		return await _load(on, to, MOST) if Pastime._match("^https://assets\\.blend(?:er)?kit\\.com/").search(to) else PackedByteArray()
	if address.begins_with(HAVEN):
		return await _from_haven(on, address)
	if address.begins_with(OGA):
		return await _from_a_page(on, address.get_slice("#", 0), "href=\"(https://opengameart\\.org/sites/default/files/[^\"\\s]{1,300}\\.(?:zip|glb|gltf|obj|fbx|dae|stl))\"", address.get_slice("#", 1).split("+", false) if address.contains("#") else PackedStringArray())
	return await _from_a_page(on, address, "(?i)href=['\"](https://threedscans\\.com/wp-content/uploads/[^'\"\\s]{1,300}\\.(?:zip|stl|obj))['\"]", PackedStringArray())


## It only wants to tell one visitor from the next, so every time is another one.
static func _any_number() -> String:
	var h := Crypto.new().generate_random_bytes(16).hex_encode()
	return "%s-%s-4%s-a%s-%s" % [h.left(8), h.substr(8, 4), h.substr(13, 3), h.substr(17, 3), h.substr(20, 12)]


static func _from_a_list(on: Node, address: String) -> PackedByteArray:
	var said: Variant = Services.parse((await _load(on, address, 2000000)).get_string_from_utf8())
	var there := []
	_all_in(said.get("file_tree") if said is Dictionary else null, there, 0)
	var meshes := there.filter(func(p: String) -> bool: return ShapeFiles.KINDS.has(p.get_extension().to_lower()))
	if meshes.is_empty():
		return PackedByteArray()
	var box := ShapeFiles.new()
	for p: String in meshes:
		box._bytes[p] = PackedByteArray()
		box.names.append(p)
	var which := box.best()
	var files := {which: await _load(on, address + _coded(which), MOST)}
	if files[which].is_empty():
		return PackedByteArray()
	# Only what the shape speaks of, or what comes along with it.
	var text := ShapeFiles.said_in(which, files[which])
	var sum: int = files[which].size()
	for turn in 2: # the shape speaks of its materials, and those of the pictures
		for p: String in there:
			if files.size() < PARTS and sum < MOST and not files.has(p) and p.get_extension().to_lower() in ShapeFiles.WITH_IT and text.contains(p.get_file()):
				files[p] = await _load(on, address + _coded(p), MOST - sum)
				sum += files[p].size()
				if p.get_extension().to_lower() == "mtl":
					text += ShapeFiles.said_in(p, files[p])
	return ShapeFiles.parcel(which, files, "z")


static func _coded(path: String) -> String:
	return path.uri_encode().replace("%2F", "/")


static func _all_in(tree: Variant, out: Array, deep: int) -> void:
	for f: Variant in tree if tree is Array else []:
		if not f is Dictionary or out.size() > 400 or deep > 8:
			continue
		if f.get("children") is Array:
			_all_in(f.children, out, deep + 1)
		elif f.get("path") is String and f.path.begins_with("/") and not f.path.contains(".."):
			out.append(f.path)


static func _from_haven(on: Node, address: String) -> PackedByteArray:
	var said: Variant = Services.parse((await _load(on, address, 4000000)).get_string_from_utf8())
	var it := Services._dict(Services._dict(Services._dict(said, "gltf"), "1k"), "gltf")
	var files := {"it.gltf": await _load(on, str(it.get("url", "")), MOST)}
	var sum := 0
	var others := Services._dict(it, "include")
	for path: String in others:
		if files.size() > PARTS or not others[path] is Dictionary or Pastime._match("(?i)_(?:nor|arm|rough|metal|ao|disp|spec|bump)[_a-z]*_1k\\.").search(path): # how it shines and how rough it is, nobody sees on cubes
			continue
		files[path] = await _load(on, str(others[path].get("url", "")), MOST - sum)
		sum += files[path].size()
	return ShapeFiles.parcel("it.gltf", files) if not files["it.gltf"].is_empty() else PackedByteArray()


static func _from_a_page(on: Node, address: String, link: String, words: PackedStringArray) -> PackedByteArray:
	if address.begins_with(OGA):
		var now := Time.get_ticks_msec() * 0.001
		var pause := maxf(_oga_at - now, 0.0)
		_oga_at = now + pause + OGA_WAITS
		if pause > 0.0:
			await on.get_tree().create_timer(pause, true, false, true).timeout
	var text := (await _load(on, address, 3000000)).get_string_from_utf8()
	var hits := Pastime._match(link).search_all(text).map(func(h: RegExMatch) -> String: return h.get_string(1))
	if hits.is_empty() or address.begins_with(OGA) and not Pastime._match("license-name'>([^<]+)<").search_all(text).any(func(h: RegExMatch) -> bool: return is_free(h.get_string(1).replace("CC-", "CC ").replace("-", " ").replace("OGA BY", "oga-by"))):
		return PackedByteArray()
	# The one that is called like it, and a shape rather than a box.
	hits.sort_custom(func(a: String, b: String) -> bool: return _worth(a, words) > _worth(b, words))
	var got := await _load(on, hits[0], MOST)
	if ShapeFiles.is_box(got):
		var box := ShapeFiles.opened(got, Array(words))
		if box == null:
			return PackedByteArray()
		# Of a hundred things in it only the one somebody wants, with what belongs to it.
		var files := {box.main: box.bring(box.main)}
		var speaks := ShapeFiles.said_in(box.main, files[box.main])
		for turn in 2:
			for p in box.names:
				if files.size() < PARTS and not files.has(p) and p.get_extension().to_lower() in ShapeFiles.WITH_IT and (speaks.contains(p.get_file()) or speaks == "" and p.get_base_dir() == box.main.get_base_dir()):
					files[p] = box.bring(p)
					if p.get_extension().to_lower() == "mtl":
						speaks += ShapeFiles.said_in(p, files[p])
		return ShapeFiles.parcel(box.main, files)
	return got


static func _worth(address: String, words: PackedStringArray) -> float:
	var its := ModelShelf.words_of(address.get_file().get_basename().replace("_", " ").replace("-", " "))
	return Array(words).filter(func(w: String) -> bool: return its.has(w)).size() + {"glb": 0.6, "gltf": 0.1, "zip": 0.5, "fbx": 0.4, "obj": 0.3}.get(address.get_extension().to_lower(), 0.0)


## One file from a place it knows.
static func _load(on: Node, address: String, most: int, code := []) -> PackedByteArray:
	if not Services.is_public(address) or most < 1000:
		return PackedByteArray()
	var one := HTTPRequest.new()
	one.max_redirects = 0
	one.timeout = 60.0
	one.body_size_limit = most
	one.use_threads = true
	var proxy := OS.get_environment("HTTPS_PROXY").trim_prefix("http://").trim_suffix("/")
	if proxy.get_slice_count(":") == 2 and not proxy.contains("@"): # as in services.gd
		one.set_https_proxy(proxy.get_slice(":", 0), int(proxy.get_slice(":", 1)))
	on.add_child(one)
	var out := PackedByteArray()
	if one.request(address, ["User-Agent: " + Services.WHO]) == OK:
		var r: Array = await one.request_completed
		if not code.is_empty():
			code[0] = r[1]
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
			out = r[3]
	one.queue_free()
	return out
