class_name ModelLibrary
extends Control
## Everything there is of one word, from all the places that share 3D models, on one wall to scroll through: each with a picture, its name
## and where it's from. You take one, and the printer cuts it into cubes.
##
## A pick: as in model_hunt.gd, and "thumb": the address of a picture of it, "from": which place, or "special": something else one could
## do with that word. "rooms": its name says that one can go inside. Where a place has no pictures, the model itself is fetched and shown in cubes.

const PLACES := ["Sketchfab", "Smithsonian", "Gazebo", "BlenderKit", "Poly Haven", "Amazon", "OpenGameArt", "3D Scans", "Zenodo", "3DMR", "NASA", "Mint", "Wikimedia"]
## Where one has to look oneself: they want no programs, but in the browser here one can walk in like anybody. What one downloads there
## goes to the printer.
const DOORS := [["Thingiverse", "https://www.thingiverse.com/search?q=%s&type=things&sort=relevant"], ["Printables", "https://www.printables.com/search/models?q=%s"], ["MakerWorld", "https://makerworld.com/en/search/models?keyword=%s"],
	["Thangs", "https://thangs.com/search/%s?scope=all"], ["MyMiniFactory", "https://www.myminifactory.com/search/?query=%s"], ["Cults", "https://cults3d.com/en/search?q=%s&only_free=true"], ["Poly Pizza", "https://poly.pizza/search/%s"],
	["Free3D", "https://free3d.com/3d-models/%s"], ["CGTrader", "https://www.cgtrader.com/free-3d-models?keywords=%s"], ["TurboSquid", "https://www.turbosquid.com/Search/3D-Models/free/%s"], ["3D Warehouse", "https://3dwarehouse.sketchup.com/search/models?q=%s"], ["NIH 3D", "https://3d.nih.gov/discover?search=%s"]]
## Many build houses for games, with everything inside. They call them like this. See walk_in.gd
const WITH_ROOMS := ["%s with interior", "enterable %s", "%s interior"]
const ROOMY := "(?i)\\b(interiors?|enter(?:able)?|walk-?in|inside|furnished|explorable|rooms?)\\b"
## What only stands in one of them.
const FURNITURE := "(?i)\\b(signs?|signpost|mugs?|tools?|furniture|tables?|chairs?|benche?s?|props?|doors?|lamps?|lanterns?|barrels?|kit ?bash|textures?|characters?|beds?|stools?|shelf|shelves|windows?)\\b"
const MUSEUM := "https://3d-api.si.edu/content/document/"
const PICTURES := ["https://media.sketchfab.com/", "https://upload.wikimedia.org/wikipedia/commons/", MUSEUM] # they only come from here
const AT_ONCE := 4               # pictures on their way
const SMALL := 3 * 1024 * 1024   # bytes, for a picture
const LIGHT := 9 * 1024 * 1024   # and for a model that is only fetched to be looked at
const IN_ONE := 12               # models it asks about in one go
const ACROSS := 4
const CARD := Vector2(262, 212)
const SHOT := Vector2i(250, 152)
const KEPT := 160

signal taken(pick: Dictionary)
signal left

static var _shots := {}          # address -> Texture2D, or null where there is none

var word := ""
var picks: Array[Dictionary] = []
var only := ""                   # one of PLACES, or "" for all
var buildings := false           # only what one can live in

var _world: World
var _desk: Desktop
var _says: Label
var _scroll: ScrollContainer
var _grid: GridContainer
var _chips := {}
var _tabs := {}
var _firsts := []
var _row: HFlowContainer
var _wide := Vector2.ZERO
var _open := 0                   # questions nobody has answered yet
var _next := ""                  # where Sketchfab goes on
var _had := {}
var _later := []
var _loaders: Array[HTTPRequest] = []
var _drawing := false
var _view: CubeShot


## desk: the one it is at, if it is at one.
func _init(desk: Desktop, world: World, wide: Vector2) -> void:
	_desk = desk
	_world = world
	size = wide
	var bed := ColorRect.new()
	bed.color = Color("131c36")
	bed.size = wide
	add_child(bed)
	_says = SoftUi.label(self, 20, 0.9)
	_says.position = Vector2(20, 18)
	_says.clip_text = true
	_says.size = Vector2(wide.x - 420, 30)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_wide = wide
	_row = HFlowContainer.new()
	_row.position = Vector2(16, 56)
	_row.size = Vector2(wide.x - 30, 38)
	_row.add_theme_constant_override("h_separation", 5)
	_row.add_theme_constant_override("v_separation", 5)
	add_child(_row)
	for place: String in ["all"] + PLACES:
		_chips[place] = Desktop.button_on(_row, place, Rect2(0, 0, 52, 36), func() -> void: show_only("" if place == "all" else place))
		_chips[place].clip_text = false
	_row.resized.connect(_make_way)
	for which: String in ["objects", "buildings"]:
		var at := wide.x - 390 + 142 * _tabs.size()
		_tabs[which] = Desktop.button_on(self, which, Rect2(at, 12, 136, 38), func() -> void: show_kind(which == "buildings"))
		if desk:
			desk._spots["search " + which] = _tabs[which]
	var back := Desktop.button_on(self, "back", Rect2(wide.x - 90, 12, 72, 38), func() -> void: left.emit())
	if desk:
		desk._spots["back to the printer"] = back
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(16, 100)
	_scroll.size = wide - Vector2(30, 108)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = ACROSS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	_scroll.add_child(_grid)
	var proxy := OS.get_environment("HTTPS_PROXY").trim_prefix("http://").trim_suffix("/")
	for i in AT_ONCE:
		var one := HTTPRequest.new()
		one.max_redirects = 0
		one.timeout = 25.0
		one.use_threads = true
		if proxy.get_slice_count(":") == 2 and not proxy.contains("@"): # as in services.gd
			one.set_https_proxy(proxy.get_slice(":", 0), int(proxy.get_slice(":", 1)))
		one.set_meta("free", true)
		add_child(one)
		_loaders.append(one)


# --- What there is ------------------------------------------------------------------------------

## firsts: what else one could do with it, see above.
func look_for(name: String, firsts: Array, only_buildings := buildings) -> void:
	word = name
	buildings = only_buildings
	_firsts = firsts
	picks.clear()
	_had.clear()
	_next = ""
	_open = 0
	for old in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	_scroll.scroll_vertical = 0
	only = ""
	for p: Dictionary in firsts:
		if not buildings or p.special != "known":
			_add(p)
	for place: String in _chips: # each comes once it has something
		_chips[place].visible = place == "all"
	if buildings:
		_later = []
		_look_for_buildings()
		_tell()
		return
	# What is known here comes at once.
	_later = ModelShelf.several(name, 30)
	_some_from_the_shelf(7)
	for row: Array in Ways.shapes_like(name, 12):
		_add({"name": row[0], "file": row[1], "page": "https://github.com/nasa/NASA-3D-Resources", "credit": "NASA", "off": 0.5, "from": "NASA"})
	if _world.web.on:
		_ask("sketch", name, _from_sketchfab)
		_ask("museum", name, _from_the_museum)
		_ask("sketch_liked", name, _from_sketchfab)
		for place: String in ModelSites.PLACES:
			_open += 1
			ModelSites.ask(_world, place, name, func(found: Array) -> void: _answered(name, func() -> void: _from_a_site(place, found), false), true)
		_ask("sketch_built", name, _from_sketchfab)
		_ask("model", name, _from_commons) # they want to be asked slowly, so they come last
	else:
		_some_from_the_shelf(99)
		_doors()
	_tell()


## Houses, not what looks like one on a shelf: those with rooms first, then all the others, and what's on the maps of the world.
func _look_for_buildings() -> void:
	if not _world.web.on:
		_doors()
		return
	for how: String in WITH_ROOMS if not has_rooms(word) else ["%s"]:
		_ask("sketch_built", how % word, _from_sketchfab)
	var mine := word
	for place: String in ModelSites.PLACES:
		if ModelSites.PLACES[place][1] == "buildings" or place == "OpenGameArt":
			_open += 1
			ModelSites.ask(_world, place, mine, func(found: Array) -> void: _answered(mine, func() -> void: _from_a_site(place, found), true), true)
	if not has_rooms(word):
		_ask("sketch_built", word, _from_sketchfab)


static func has_rooms(name: String) -> bool:
	return Pastime._match(ROOMY).search(name) != null


## The other tab: the same word.
func show_kind(only_buildings: bool) -> void:
	if only_buildings != buildings:
		look_for(word, _firsts, only_buildings)


func _doors() -> void:
	for door: Array in DOORS:
		_add({"special": "door", "name": door[0], "from": "look there yourself", "at": door[1] % " ".join(PackedStringArray(ModelShelf.words_of(word))).uri_encode()})


## The chips take one row or two.
func _make_way() -> void:
	var down := _row.position.y + _row.size.y + 8.0
	_scroll.position.y = down
	_scroll.size.y = _wide.y - down - 8.0


## A few at first, so that the other places come soon, too. The rest once they have all said something.
func _some_from_the_shelf(most: int) -> void:
	for p: Dictionary in _later.slice(0, most):
		_add(p.merged({"from": "Mint", "credit": "Mint, CC0"}))
	_later = _later.slice(most)


func _ask(need: String, about: String, then: Callable) -> void:
	_open += 1
	var mine := word
	var kind := buildings
	_world.services.ask(need, about, func(found: Dictionary) -> void:
		if is_instance_valid(self):
			_answered(mine, func() -> void: then.call(found), kind), true)


## Somebody said something about that word.
func _answered(mine: String, then: Callable, kind := buildings) -> void:
	if mine != word or kind != buildings:
		return
	_open -= 1
	then.call()
	if _open == 0:
		_some_from_the_shelf(99)
		_doors()
	_tell()


func _from_a_site(place: String, found: Array) -> void:
	var most := 40 if place != "Amazon" else 16
	for i in mini(found.size(), most): # not sixteen beige ones, but some of every color
		var m: Dictionary = found[i * found.size() / mini(found.size(), most)]
		_add(m.merged({"from": place}, true))


func _from_sketchfab(found: Dictionary) -> void:
	if found.get("next", "") != "":
		_next = found.next
	var new: Array = found.get("models", []).filter(func(m: Dictionary) -> bool: return not _had.has(m.uid) and Gate.kind_words(m.name))
	for m: Dictionary in new:
		_had[m.uid] = true
	for at in range(0, new.size(), IN_ONE):
		var few := new.slice(at, at + IN_ONE)
		_ask("there", ",".join(PackedStringArray(few.map(func(m: Dictionary) -> String: return m.uid))), func(there: Dictionary) -> void:
			for m: Dictionary in few:
				var file: Array = there.get("files", {}).get(m.uid, [])
				if file.size() == 2 and file[1] > 800.0 and file[1] < Services.PICKED:
					_add({"name": m.name, "uid": m.uid, "file": ModelHunt.STORE + file[0], "page": ModelHunt.MODEL + m.uid, "credit": m.get("credit", "somebody on Sketchfab, CC BY"), "bytes": file[1], "thumb": m.get("thumb", ""), "from": "Sketchfab"}))


func _from_the_museum(found: Dictionary) -> void:
	var asked := ModelShelf.words_of(word)
	for m: Dictionary in found.get("models", []): # it finds everything that has one of the words anywhere
		if ModelShelf.words_of(m.name).any(func(w: String) -> bool: return asked.has(w)) or asked.size() == 1 and found.models.size() < 16:
			_add(m.merged({"from": "Smithsonian"}))


func _from_commons(found: Dictionary) -> void:
	for m: Dictionary in found.get("models", []):
		_add({"name": m.name, "file": m.address, "page": "https://commons.wikimedia.org/wiki/File:" + m.address.get_file(), "credit": m.credit, "thumb": m.get("thumb", ""), "from": "Wikimedia"})


func _tell() -> void:
	var many := picks.filter(func(p: Dictionary) -> bool: return not p.has("special") and (only == "" or p.from == only)).size()
	_says.text = "\"%s\": %d%s" % [Gate.cut(word, 22), many, "" if _open == 0 else ", looking..."]
	if _open == 0 and many == 0:
		_says.text = "Nobody shares a \"%s\"." % Gate.cut(word, 22) if only == "" else "None from %s." % only
	for which: String in _tabs:
		_tabs[which].add_theme_color_override("font_color", Desktop.GOLD if (which == "buildings") == buildings else Desktop.INK)
	for place: String in _chips:
		_chips[place].visible = place == "all" or picks.any(func(p: Dictionary) -> bool: return p.from == place and not p.has("special"))
		_chips[place].add_theme_color_override("font_color", Desktop.GOLD if place == (only if only != "" else "all") else Desktop.INK)


func show_only(place: String) -> void:
	only = place
	for i in picks.size():
		_grid.get_child(i).visible = only == "" or picks[i].from == only
	_scroll.scroll_vertical = 0
	_tell()


## One more on the wall.
func _add(p: Dictionary) -> void:
	if picks.any(func(o: Dictionary) -> bool: return o.has("file") and o.file == p.get("file", "") or p.has("at") and o.get("at", "") == p.at):
		return
	if buildings and not p.has("special"):
		if has_rooms(p.name):
			p.rooms = true
		elif Pastime._match(FURNITURE).search(p.name) != null and Pastime._match(FURNITURE).search(word) == null:
			return
	# The ones to walk into come first.
	var at := picks.size()
	while p.get("rooms", false) and at > 0 and not picks[at - 1].has("special") and not picks[at - 1].get("rooms", false):
		at -= 1
	# Then those that are called like all of the word, not only a part of it: a "dinosaur head" before a "horse head".
	if not buildings and not p.has("special"):
		var asked := ModelShelf.words_of(word)
		var has := ModelShelf.words_of(p.name)
		p.fits = asked.filter(func(w: String) -> bool: return has.has(w) or has.any(func(o: String) -> bool: return w.length() > 3 and o.length() > 3 and (o.begins_with(w) or w.begins_with(o)))).size()
		if asked.size() > 1:
			while at > 0 and picks[at - 1].get("fits", 99) < p.fits:
				at -= 1
	picks.insert(at, p)
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = CARD
	card.pressed.connect(func() -> void: taken.emit(p))
	card.visible = only == "" or p.from == only
	_grid.add_child(card)
	_grid.move_child(card, at)
	var shot := TextureRect.new()
	shot.position = Vector2(6, 6)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shot.size = SHOT
	shot.clip_contents = true
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(shot)
	card.set_meta("shot", shot)
	var empty := SoftUi.label(card, 40, 0.25)
	empty.text = "..." if not p.has("special") else {"real": "?", "known": "!", "picture": "+", "door": ">"}.get(p.special, "")
	empty.position = Vector2(6, 50)
	empty.size = Vector2(SHOT.x, 60)
	card.set_meta("empty", empty)
	for row: Array in [[p.name, 160, 0.95], ["rooms inside, " + p.from if p.get("rooms", false) else p.from, 184, 0.5]]:
		var l := SoftUi.label(card, 20, row[2])
		l.text = row[0]
		l.position = Vector2(8, row[1])
		l.clip_text = true
		l.size = Vector2(CARD.x - 16, 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


# --- What they look like --------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if not is_visible_in_tree() or Services.pretend:
		return
	var from := _scroll.scroll_vertical - CARD.y
	var to := _scroll.scroll_vertical + _scroll.size.y + CARD.y
	for i in picks.size():
		var card: Control = _grid.get_child(i)
		if card.has_meta("asked") or not card.visible or card.position.y + CARD.y < from or card.position.y > to:
			continue
		if not _get_picture(picks[i], card):
			break # all hands are full
	# Near the end there may be more of it.
	if _next != "" and _open == 0 and only in ["", "Sketchfab"] and picks.size() < 400 and _scroll.scroll_vertical + _scroll.size.y > _grid.size.y - CARD.y * 1.5:
		var at := _next
		_next = ""
		_ask("sketch_page", word + "\n" + at, _from_sketchfab)
		_tell()


static func _is_ours(address: String, places: Array) -> bool:
	return places.any(func(f: String) -> bool: return address.begins_with(f)) and not address.uri_decode().contains("..") and Web._is_plain(address)


## false if there's no hand free for it.
func _get_picture(p: Dictionary, card: Control) -> bool:
	if p.has("recipe"):
		if _drawing:
			return false
		card.set_meta("asked", true)
		_build_it(p.recipe, card, "")
		return true
	var thumb: String = p.get("thumb", "")
	var address: String = thumb if thumb != "" else p.get("file", "")
	if thumb == "" and p.get("from") in ["3D Scans"]: # those are huge
		address = ""
	if address == "" or p.get("bytes", 0.0) > LIGHT and thumb == "":
		card.set_meta("asked", true)
		_hang(card, null)
		return true
	if _shots.has(address):
		card.set_meta("asked", true)
		_hang(card, _shots[address])
		return true
	if thumb == "" and _drawing:
		return false
	var hands := _loaders.filter(func(l: HTTPRequest) -> bool: return l.get_meta("free"))
	if hands.is_empty() or not _world.web.on:
		return false
	card.set_meta("asked", true)
	if not _is_ours(address, PICTURES + ModelSites.THUMBS if thumb != "" else Services.FILES):
		_hang(card, null)
		return true
	_drawing = _drawing or thumb == ""
	_fetch(hands[0], address, card, thumb == "")
	return true


func _fetch(hand: HTTPRequest, address: String, card: Control, is_model: bool) -> void:
	hand.set_meta("free", false)
	hand.body_size_limit = LIGHT if is_model else SMALL
	var bytes := PackedByteArray()
	if hand.request(address, ["User-Agent: " + Services.WHO]) == OK:
		var r: Array = await hand.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
			bytes = r[3]
	hand.set_meta("free", true)
	if not is_model:
		var picture := ShapeReader.picture_from(bytes)
		_remember(address, ImageTexture.create_from_image(picture) if picture else null)
		_hang(card, _shots[address])
		return
	if bytes.is_empty():
		_drawing = false
		_remember(address, null)
		_hang(card, null)
		return
	var six := SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false))
	WorkerThreadPool.add_task(func() -> void:
		var recipe := ShapeReader.from_model(bytes, "shape", six, false)
		(func() -> void:
			if is_instance_valid(self):
				_build_it(recipe, card, address)).call_deferred())


static func _remember(address: String, shot: Texture2D) -> void:
	_shots[address] = shot
	if _shots.size() > KEPT:
		_shots.erase(_shots.keys()[0])


func _hang(card: Variant, shot: Texture2D) -> void:
	if not is_instance_valid(card) or not card.has_meta("shot"): # the wall is about something else by now
		return
	card.get_meta("shot").texture = shot
	card.get_meta("empty").visible = shot == null
	if shot == null and card.get_meta("empty").text == "...":
		card.get_meta("empty").text = "no picture"


## In cubes, the way it would stand here.
func _build_it(recipe: Dictionary, card: Variant, address: String) -> void:
	_drawing = true
	if _view == null:
		_view = CubeShot.new(SHOT)
		add_child(_view)
	_view.take(recipe, func(shot: Texture2D) -> void:
		if address != "":
			_remember(address, shot)
		if is_instance_valid(self):
			_hang(card, shot)
			_drawing = false)
