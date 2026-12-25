class_name ModelHunt
extends RefCounted
## How an animal gets the real 3D shape of a thing from the internet, the way a person would: it types the word into a site full of
## 3D models, looks along what comes up, takes the one that is really that, and carries the shape home, where it becomes cubes.
## Nothing of this is in the game: every search happens when somebody wants to know. If one place has nothing, it's on to the next.
##
##  1. Sketchfab: the search page, or what it says when a program asks. Only what everybody may use (CC BY, CC0). Whose it is stays with it.
##  2. The files themselves lie in Objaverse, a public library on Hugging Face with 800,000 of those. It says at once which ones it has.
##  3. All the other places in model_sites.gd and the Smithsonian. If Sketchfab had enough, only two of them, by chance, so that not
##     everything comes from the same place. If it had nothing, all of them.
##  4. Wikimedia Commons.
##  5. The shelf (model_shelf.gd): always there, always tidy, but small.
## Then the same for what it is a kind of: a beagle is a dog.
##
## A pick: {"name", "file": address, "page": where one can look at it, "credit", "off": how far off the name is, "uid"}

const SEARCH := "https://sketchfab.com/search?features=downloadable&q=%s&type=models"
const MODEL := "https://sketchfab.com/3d-models/"
const STORE := "https://huggingface.co/datasets/allenai/objaverse/resolve/main/"
const GOOD := 1.6                  # what's worse than that is something else
const ENOUGH := 24.0e6            # bytes, to look at a few of one thing
const TRIES := 5                   # files it takes home at most, to see what such a thing mostly looks like
const ALIKE := 0.16                # so close to the others is close enough
const LEVELS := 12
const SOME := 4                    # and it looks along the results until it has that many to choose from
const AT_ONCE := 6                 # so many it asks for in one go
const BIGGEST := 14.0e6            # bytes; the others take too long
const NOISE := " 3d model models modell lowpoly poly low high highpoly hd free download downloadable rigged rig animated animation anim game ready asset assets prop props pbr scan scanned photogrammetry blender maya zbrush final test version ver new updated wip textured untextured texture textures stylized stylised stylize realistic real cartoon cute simple basic retopo sculpt sculpted unity unreal ue4 obj fbx glb gltf stl vr ar print printable the a an my of "
## What the shelves there are called, for the sorts of things in ModelShelf.SORTS.
const SHELVES := {"animal": ["animals-pets", "characters-creatures", "nature-plants"], "grows": ["nature-plants", "food-drink"], "rides": ["cars-vehicles", "science-technology"], "building": ["architecture", "places-travel", "cultural-heritage-history"],
	"plays": ["sports-fitness", "furniture-home"], "runs": ["electronics-gadgets", "science-technology"], "music": ["music", "furniture-home"]}


static var nothing := {}          # names nobody has one of, so they aren't looked for over and over
static var _unsure := {}          # and those where a place didn't answer, so one can't know


## The page to look at for a word.
static func page_for(name: String) -> String:
	return SEARCH % " ".join(PackedStringArray(ModelShelf.words_of(name.get_slice("(", 0)))).uri_encode()


## The models a page shows: [{"uid", "name"}], in the order they are on it.
static func seen_on(page: Page) -> Array:
	var out := []
	var had := {}
	for t: Dictionary in page.things:
		var hit := Pastime._match("sketchfab\\.com/3d-models/([a-z0-9-]*?)-?([0-9a-f]{32})(?:$|[?#/])").search(str(t.get("to", "")))
		if hit and not had.has(hit.get_string(2)):
			had[hit.get_string(2)] = true
			out.append({"uid": hit.get_string(2), "name": hit.get_string(1).replace("-", " ")})
	return out


## done gets the picks, best first, or []. seen: what it saw on the page already.
static func look(world: World, name: String, what: String, done: Callable, seen := []) -> void:
	var names := [name]
	if ModelShelf.sort_of(what) != "" or Errand.kind_of(name, what) == "thing":
		for other: String in ModelShelf.like_names(name, what):
			if not names.has(other) and names.size() < 3:
				names.append(other)
	_look_for(world, names, 0, what, seen, done)


static func _look_for(world: World, names: Array, at: int, what: String, seen: Array, done: Callable) -> void:
	if at >= names.size():
		done.call([])
		return
	if at == 0:
		_unsure.erase(names[0])
	var next := func(picks: Array) -> void:
		if picks.is_empty():
			_look_for(world, names, at + 1, what, [], done)
		else:
			for p: Dictionary in picks:
				p.off += at * 0.5
			done.call(_not_always_the_same(picks, world.rng))
	var ways := ["sketch", "sketch_liked"]
	if ModelShelf.sort_of(what) == "building":
		ways.push_front("sketch_built")
	_sketchfab(world, names[at], what, seen, ways, func(some: Array) -> void: _elsewhere(world, names[at], what, some, func(picks: Array) -> void:
		if not picks.is_empty():
			next.call(picks)
		else:
			_commons(world, names[at], func(shared: Array) -> void:
				if not shared.is_empty():
					next.call(shared)
					return
				var shelf := ModelShelf.find(names[at], what, world.rng)
				if not shelf.is_empty():
					shelf.credit = "Mint, CC0"
				next.call([] if shelf.is_empty() else [shelf]))))


## What the other places have. picks: what it has already.
static func _elsewhere(world: World, name: String, what: String, picks: Array, done: Callable) -> void:
	var sort := ModelShelf.sort_of(what)
	var asked := ModelShelf.words_of(name.get_slice("(", 0))
	var places: Array = ModelSites.PLACES.keys() + ["Smithsonian"]
	if picks.size() >= SOME:
		var fits := places.filter(func(p: String) -> bool: return (ModelSites.PLACES.get(p, ["", "statues"])[1] == "buildings") == (sort == "building"))
		places = []
		while places.size() < 2 and not fits.is_empty():
			places.append(fits.pop_at(world.rng.randi() % fits.size()))
	var open := [places.size()]
	var all := picks.duplicate()
	for place: String in places:
		var then := func(found: Array) -> void:
			for m: Dictionary in found:
				var off := fit(asked, {"name": ModelSites.split_up(m.name), "shelves": []}, sort) - 0.3 # somebody there looked through them
				if place == "Amazon": # nobody makes statues of a sofa for being a sofa, but as a sofa it's perfect
					off += 0.1
				if off <= GOOD and m.get("bytes", 0.0) < BIGGEST * 2.0:
					all.append(m.merged({"off": off, "for": name, "uid": m.file}, true))
			open[0] -= 1
			if open[0] == 0:
				all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.off < b.off)
				done.call(_from_everywhere(all))
		if place == "Smithsonian":
			world.services.ask("museum", name, func(found: Dictionary) -> void: then.call(found.get("models", [])))
		else:
			ModelSites.ask(world, place, name, then, true)
	if places.is_empty():
		done.call(picks)


## At most two in a row from one place, or a shop with forty sofas would be all there is.
static func _from_everywhere(all: Array) -> Array:
	var many := {}
	var out := []
	var rest := []
	for p: Dictionary in all:
		var from: String = p.get("from", "Sketchfab")
		many[from] = many.get(from, 0) + 1
		(out if from == "Sketchfab" or many[from] <= 2 else rest).append(p)
	return out + rest


static func _sketchfab(world: World, name: String, what: String, seen: Array, ways: Array, done: Callable, had := []) -> void:
	world.services.ask(ways[0], name, func(found: Dictionary) -> void:
		if world.services.unsure:
			_unsure[name] = true
		var asked := ModelShelf.words_of(name.get_slice("(", 0))
		var sort := ModelShelf.sort_of(what)
		var all: Array = seen + found.get("models", [])
		var best := {}
		for m: Dictionary in all:
			var off := fit(asked, m, sort)
			if off <= GOOD and (not best.has(m.uid) or best[m.uid].off > off):
				best[m.uid] = m.merged({"off": off, "page": MODEL + m.uid, "for": name}, true)
		var row := best.values()
		row.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.off < b.off)
		row = row.filter(func(m: Dictionary) -> bool: return not had.any(func(p: Dictionary) -> bool: return p.uid == m.uid))
		_which_are_there(world, row.slice(0, AT_ONCE * 4), func(picks: Array) -> void:
			if picks.size() < SOME and ways.size() > 1:
				_sketchfab(world, name, what, [], ways.slice(1), done, picks)
			else:
				picks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.off < b.off)
				done.call(picks), had))


static func _which_are_there(world: World, row: Array, done: Callable, had := []) -> void:
	if row.is_empty() or had.size() >= SOME:
		done.call(had)
		return
	var few := row.slice(0, AT_ONCE)
	world.services.ask("there", ",".join(PackedStringArray(few.map(func(m: Dictionary) -> String: return m.uid))), func(found: Dictionary) -> void:
		if world.services.unsure:
			for m: Dictionary in few:
				_unsure[m["for"]] = true
		var picks := had.duplicate()
		for m: Dictionary in few:
			var there: Array = found.get("files", {}).get(m.uid, [])
			if there.size() == 2 and there[1] > 3000.0 and there[1] < BIGGEST:
				picks.append({"name": m.name, "uid": m.uid, "file": STORE + there[0], "page": m.page, "credit": m.get("credit", "somebody on Sketchfab, CC BY"), "off": m.off, "bytes": there[1]})
		_which_are_there(world, row.slice(AT_ONCE), done, picks))


static func _commons(world: World, name: String, done: Callable) -> void:
	world.services.ask("model", name, func(found: Dictionary) -> void:
		var pick := Ways.best_named(name, found.get("models", []))
		done.call([] if pick.is_empty() else [{"name": pick.name, "file": pick.address, "page": "https://commons.wikimedia.org/wiki/File:" + pick.address.get_file(), "credit": pick.credit, "off": 0.6}]))


## Where a few are just as good, it isn't the same one in every world.
static func _not_always_the_same(picks: Array, rng: RandomNumberGenerator) -> Array:
	var good := picks.filter(func(p: Dictionary) -> bool: return p.off < picks[0].off + 0.3)
	var first: Dictionary = good[rng.randi() % good.size()]
	return [first] + picks.filter(func(p: Dictionary) -> bool: return not is_same(p, first))


## How far one is from what was asked for: its name first, then on which shelf it stands, how many people liked it, and whether it's a
## good size to look at. 0 is just that.
static func fit(asked: Array, m: Dictionary, sort: String) -> float:
	var title: String = m.name.to_lower()
	for cut: String in [" - ", " | ", " by ", " // "]:
		title = title.get_slice(cut, 0)
	title = Pastime._match("[\\[(][^\\])]*[\\])]").sub(title, " ", true).replace("_", " ")
	var its := ModelShelf.words_of(title).filter(func(w: String) -> bool: return (asked.has(w) or not NOISE.contains(" %s " % w)) and not w.is_valid_int())
	if asked.is_empty() or its.is_empty() or not Gate.kind_words(m.name):
		return 9.0
	var off := ModelShelf._off(asked, its)
	if off >= 9.0 and "".join(PackedStringArray(its)).replace("-", "") == "".join(PackedStringArray(asked)).replace("-", ""): # "trex", "T-Rex" and "t rex" are one animal
		off = 0.1
	if off > GOOD + 1.0:
		return 9.0
	if m.has("likes"):
		off -= minf(log(1.0 + m.likes) * 0.09, 0.6)
		off += 0.4 * float(m.faces > 400000.0) + 0.3 * float(m.faces < 60.0)
	if sort != "" and not m.get("shelves", []).is_empty():
		off += -0.15 if m.shelves.any(func(s: String) -> bool: return SHELVES[sort].has(s)) else 0.9
	return off


## The whole way without a page: finds it, carries it home and learns it. done gets the name it can be made by, or "".
static func know(world: World, name: String, what: String, text: String, done: Callable, again := true) -> void:
	if nothing.has(name.to_lower()):
		done.call("")
		return
	bring(world, name, what, func(solid: Dictionary, pick: Dictionary) -> void:
		var got := Sculptor.as_model(name, what, text, solid) if not solid.is_empty() else ""
		if got != "":
			thank(got, pick)
			SizeSense.find_out(world, got, what, text, func(_size: Dictionary) -> void: pass)
		elif world.web.on and _unsure.has(name): # they were busy. It asks once more when they had their rest
			var pause := maxf(world.services.rests("https://api.sketchfab.com/"), world.services.rests(STORE)) + 2.0
			if again and pause < 130.0 and not Services.pretend:
				await world.get_tree().create_timer(pause, true, false, true).timeout
				know(world, name, what, text, done, false)
				return
		elif world.web.on:
			nothing[name.to_lower()] = true
		done.call(got))


## Whose it is stays with it, for whoever looks at the thing.
static func thank(name: String, pick: Dictionary) -> void:
	if name != "" and not pick.is_empty() and Cards.of(name).has("vision"):
		var s := Cards.scraps_of(name).duplicate()
		s.thanks = ("\"%s\" by %s" % [Services.words(pick.name, 60), pick.credit]).left(180)
		if pick.get("page", "").begins_with("https://"):
			s.thanks_at = pick.page.left(300)
		if pick.get("file", "").begins_with("https://"):
			s.model = pick.file.left(400)
		Cards.keep_scraps(name, s)


## The shape itself. done gets the recipe and the pick it came from, or {} and {}. first: picks it has already.
static func bring(world: World, name: String, what: String, done: Callable, first := []) -> void:
	if first.is_empty():
		look(world, name, what, func(picks: Array) -> void: _take(world, name, picks.slice(0, TRIES * 2), {}, done))
	else:
		_take(world, name, first.slice(0, TRIES * 2), {}, done)


## The same thing once more, but in a lot more cubes, for something that gets as big as it is out there. The one it has already, if
## there is one. done gets {"cubes", "colors", "size"} and the pick, or {} and {}.
static func bring_fine(world: World, name: String, what: String, long: int, most: int, done: Callable) -> void:
	var fine := {"long": long, "most": most}
	var s := Cards.scraps_of(name)
	if s.get("model", "") != "":
		var it := {"name": name, "file": s.model, "page": s.get("thanks_at", ""), "credit": "", "off": 0.0}
		ModelShelf.bring(world, it, name, func(shape: Dictionary) -> void:
			if _is_good(shape):
				done.call(shape, {})
			else: # good enough small. That big one sees what's wrong with it
				look(world, name, what, func(picks: Array) -> void: _take(world, name, picks.slice(0, TRIES * 2), fine, done, [] if shape.is_empty() else [_seen(shape, {})])), fine)
		return
	look(world, name, what, func(picks: Array) -> void: _take(world, name, picks.slice(0, TRIES * 2), fine, done))


## Out there are odd ones, too: a lighthouse with a face, half a windmill, a rocket for a cartoon mouse. Whoever looks at a few of them sees
## what such a thing mostly looks like. So it takes some home, and builds the one that is most like the others.
static func _take(world: World, name: String, picks: Array, fine: Dictionary, done: Callable, had := []) -> void:
	if picks.is_empty() or had.size() >= TRIES: # what didn't come doesn't count
		var one := typical(had)
		done.call(one.get("shape", {}), one.get("pick", {}))
		return
	ModelShelf.bring(world, picks[0], name, func(shape: Dictionary) -> void:
		if not shape.is_empty() and (not fine.is_empty() or is_something(shape)):
			had.append(_seen(shape, picks[0]))
			var one := typical(had)
			var heavy: float = had.reduce(func(sum: float, h: Dictionary) -> float: return sum + h.pick.get("bytes", 0.0), 0.0)
			if one.good > 0.9 and (had.size() >= 3 and _far(one, had) < ALIKE or heavy > ENOUGH): # they all look like that
				done.call(one.shape, one.pick)
				return
		_take(world, name, picks.slice(1), fine, done, had), fine)


static func _seen(shape: Dictionary, pick: Dictionary) -> Dictionary:
	var cells: Dictionary = Design.unpacked(shape.cubes, Monument.CUBES) if shape.has("flies") else Design.from_recipe(Design.mended(shape)).cells
	return {"shape": shape, "pick": pick, "off": pick.get("off", 0.0), "line": outline(cells), "tones": tones(cells, shape.colors), "good": _good(shape) if shape.has("flies") else (0.65 if is_plain(shape) else 1.0)}


## Of a few, the one most like all the others. {} if there is none.
static func typical(had: Array) -> Dictionary:
	var best := {}
	var top := -INF
	for one: Dictionary in had:
		var worth: float = one.good - 0.35 * one.off - 2.0 * _far(one, had)
		if worth > top:
			top = worth
			best = one
	return best


## How far it is from all the others, on the whole.
static func _far(one: Dictionary, had: Array) -> float:
	var sum := 0.0
	for other: Dictionary in had:
		sum += apart(one.line, other.line) + 0.15 * apart(one.tones, other.tones)
	return sum / maxf(had.size() - 1, 1.0)


## How much of it is dark, grey, white, red, orange, yellow, green, blue or purple.
static func tones(cells: Dictionary, colors: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(10)
	for n: int in cells.values():
		var c := Color(str(colors[clampi(n, 0, colors.size() - 1)]))
		var which := 3 + int(fposmod(c.h * 6.0 + 0.4, 6.0))
		if c.v < 0.22 or c.s < 0.2:
			which = 0 if c.v < 0.3 else (1 if c.v < 0.66 else 2)
		out[which] += 1.0 / cells.size()
	return out


## How wide it is, and how full, from the bottom to the top, whichever way it's turned and however big it is.
static func outline(cells: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(LEVELS * 3 + 1)
	if cells.is_empty():
		return out
	var low := Vector3i.MAX
	var high := Vector3i.MIN
	for c: Vector3i in cells:
		low = low.min(c)
		high = high.max(c)
	var size := high - low + Vector3i.ONE
	var most := float(maxi(size.x, maxi(size.y, size.z)))
	var from := []
	for i in LEVELS:
		from.append([Vector2i.MAX, Vector2i.MIN, 0])
	for c: Vector3i in cells:
		var row: Array = from[mini(int((c.y - low.y) / most * LEVELS), LEVELS - 1)]
		row[0] = row[0].min(Vector2i(c.x, c.z))
		row[1] = row[1].max(Vector2i(c.x, c.z))
		row[2] += 1
	for i in LEVELS:
		if from[i][2] > 0:
			var wide: Vector2i = from[i][1] - from[i][0] + Vector2i.ONE
			out[i] = maxi(wide.x, wide.y) / most
			out[LEVELS + i] = mini(wide.x, wide.y) / most
			out[LEVELS * 2 + i] = minf(sqrt(from[i][2] / (most * most * most / LEVELS)), 1.0)
	out[-1] = size.y / most
	return out


static func apart(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var sum := 0.0
	for i in a.size() - 1:
		sum += absf(a[i] - b[i])
	return sum / (a.size() - 1) + 0.25 * absf(a[-1] - b[-1]) if a.size() > 10 else sum * 0.5


static func _is_good(shape: Dictionary) -> bool:
	return _good(shape) > 0.9


## Parts of it hang in the air, or it has only one color, or it's hardly more than a stick.
static func _good(shape: Dictionary) -> float:
	if shape.is_empty():
		return -9.0
	var tones: Array = shape.colors.map(func(c: Variant) -> Color: return Color(str(c)))
	var apart := 0.0
	for c: Color in tones:
		apart = maxf(apart, Pixels._far(c, tones[0]))
	return 1.0 - 2.5 * shape.flies - (0.35 if apart < 0.03 else 0.0) - (0.3 if shape.many < 500 else 0.0)


## Hardly more than one color on it, like something fresh out of a printer.
static func is_plain(solid: Dictionary) -> bool:
	var cells: Dictionary = Design.from_recipe(Design.mended(solid)).cells
	var many := PackedInt32Array([0, 0, 0, 0, 0, 0])
	for c: int in cells.values():
		many[clampi(c, 0, 5)] += 1
	var tones: Array = solid.colors.map(func(c: Variant) -> Color: return Color(str(c)))
	var main := Array(many).find(Array(many).max())
	var other := 0
	for i in 6:
		if Pixels._far(tones[i], tones[main]) > 0.03:
			other += many[i]
	return other < cells.size() * 0.06


## Did a thing come out of it, or only a floor, a crumb or a wall?
static func is_something(solid: Dictionary) -> bool:
	var d := Design.from_recipe(Design.mended(solid))
	if d.problem != "" or d.cells.size() < 40:
		return false
	var full := float(d.cells.size()) / maxf(d.size.x * d.size.y * d.size.z, 1.0)
	return not (full > 0.97 and d.cells.size() > 400) # a solid block is a room seen from outside
