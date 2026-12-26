class_name ModelShelf
extends RefCounted
## A library of 3D models out there that everybody may use for anything (CC0): thousands of things, from an accordion to a
## zebra. Only their names are kept here (data/models.txt, made by tools/make_models.py). When somebody wants to know what
## a thing really looks like from all sides, this finds the right one, and its file is fetched and turned into cubes.

const LIST := "res://data/models.txt"
const FILES := "https://cdn.mint.gg/owned-artifacts/"
const PAGES := "https://mint.gg/free-3d-models/"
const GOOD := 2.0                  # what's worse than that is something else

## Words that say how one looks, not what it is.
const JUST_HOW := "cartoon low poly stylized realistic red orange yellow green blue purple pink brown tan white grey gray black gold golden silver teal beige turquoise colorful rainbow striped spotted wooden wood metal metallic steel iron brass copper bronze plastic glass ceramic clay stone marble leather wicker paper wool woven rubber concrete brick porcelain crystal old vintage retro classic modern antique traditional ancient simple basic plain small tiny little large big giant tall short long round square flat single whole fresh ripe raw cooked wild common pet garden potted baby adult young cute standard regular ordinary typical empty full open closed upright folding portable electric manual acoustic outdoor indoor rustic weathered worn abandoned rusty ornate decorative elegant luxury medieval victorian european american japanese chinese african indian asian northern southern eastern western"
## Words that may come after the name without making it something else: a garlic bulb is garlic, a sushi chef isn't sushi.
const STILL_IT := "model set wedge cone scoop glass wheel wreath seed pod plant flower flowers tree bulb toy cup mug piece stack cluster rock ball half bowl plate slice bottle box jar pot bunch loaf helix circle stand figure figurine statue ornament sculpture spring bush shrub cactus fruit vegetable instrument pair pile vine branch leaf blossom fish bird bear bug insect dog cat fossil hive shell crystal gemstone stone mineral roll bar block tool device game board animal creature monument structure ruins scene diorama arrangement basket tray platter dish bag case"
## What a description says about it, and which shelves that can be on.
const SORTS := {
	"animal": ["animal|mammal|bird|fish|insect|reptile|amphibian|species of (?!plant|flower|tree|grass|fung)|genus of (?!plant|flower|tree|grass|fung)|dinosaur|arachnid|spider|mollus[ck]|crustacean|rodent|marsupial|primate|whale|shark|butterfl|moth|beetle|frog|lizard|snake|dog breed|cat breed|breed of|cephalopod|invertebrate", ["Birds", "Farm animals", "Insects and bugs", "Pets", "Sea life", "Wild animals", "Dinosaurs and prehistoric animals"]],
	"grows": ["plant|flower|tree|shrub|fruit|vegetable|herb|fung|mushroom|grass|berry|food|dish|drink|beverage|bread|cake|dessert|sauce|cheese|pastry|soup|snack|cand(?:y|ies)|confection|sweet|noodle|cuisine|meal", ["Plants and flowers", "Trees", "Fruits and vegetables", "Food and drinks", "Garden and outdoor", "Rocks and nature props"]],
	"rides": ["vehicle|aircraft|airplane|car\\b|automobile|boat|ship|train|locomotive|bicycle|motorcycle|spacecraft|helicopter|submarine|truck", ["Aircraft and spacecraft", "Cars and road vehicles", "Boats and ships", "Trains and public transport", "Sports equipment", "Space and astronomy", "Construction and industrial"]],
	"building": ["building|tower|castle|temple|bridge|monument|dwelling|house|church|palace|shelter", ["Buildings and architecture", "Garden and outdoor", "Street and city props", "Medieval and fantasy props and weapons"]],
	"plays": ["sport|ball game|game\\b|toy|racket|martial", ["Sports equipment", "Toys and games", "Clothing, shoes and accessories"]],
	"runs": ["computer|electronic|pointing device|digital|video game|camera|audio", ["Electronics and gadgets", "Office and school supplies"]],
	"music": ["musical instrument|string instrument|wind instrument|percussion|idiophone|keyboard instrument", ["Musical instruments"]],
}
const ODD_ONES := {"knives": "knife", "leaves": "leaf", "mice": "mouse", "geese": "goose", "feet": "foot", "teeth": "tooth", "wolves": "wolf", "loaves": "loaf", "shelves": "shelf", "scarves": "scarf", "dice": "die", "people": "person", "men": "man", "women": "woman", "children": "child", "cacti": "cactus", "fungi": "fungus", "octopi": "octopus", "oxen": "ox", "calves": "calf", "halves": "half", "hooves": "hoof", "elves": "elf", "doughnut": "donut", "doughnuts": "donut", "hamburger": "burger", "aeroplane": "airplane", "aeroplanes": "airplane", "grey": "gray", "yoyo": "yo-yo"}
const SAME := {"television": "tv", "zeppelin": "airship", "blimp": "airship", "couch": "sofa", "automobile": "car", "bike": "bicycle", "hog": "pig", "rubik": "puzzle", "telephone": "phone", "photograph": "photo", "aircraft": "airplane", "motorbike": "motorcycle", "cooker": "stove", "spectacles": "glasses", "jumper": "sweater", "trainer": "sneaker"}
const ACCENTS := {"á": "a", "à": "a", "â": "a", "ä": "a", "ã": "a", "å": "a", "é": "e", "è": "e", "ê": "e", "ë": "e", "í": "i", "ì": "i", "î": "i", "ï": "i", "ó": "o", "ò": "o", "ô": "o", "ö": "o", "õ": "o", "ú": "u", "ù": "u", "û": "u", "ü": "u", "ñ": "n", "ç": "c", "ō": "o", "ū": "u"}
## Heads that say nothing about what somebody does when a page is full of them.
const EVERYWHERE := "container device equipment instrument object tool vessel item product hold set model kit man woman person player girl boy character piece machine house home building room book sign box table chair world light head hand face eye map key heart star sun moon ring model cell bar block case line ground letter stage bank school"

## Words that are nearly always something else in a sentence.
const NOT_THINGS := "doe row loop link video song needle room jump kind part way time day set run fly can saw match ring draw play use used make side end top stand step point space form cut line hand spring fall bank record change park play watch block train plane press present lead second minute order state wave bowl duck squash bat date palm pen park file rest post well mine band bow tie bar club court pitch gear track plate tank type current scale model fan case key note iron"

static var _all: Array = []         # [name, shelf, file, page, its words, everything after "with" left off]
static var _shelves := PackedStringArray()
static var _by_word := {}           # word -> which ones have it
static var _heads := {}             # one or two words -> is that a thing?
static var _how := {}
static var _still := {}
static var _word := RegEx.create_from_string("[a-z0-9][a-z0-9-]*")


static func _open() -> void:
	Ahead.wait()
	if not _all.is_empty():
		return
	for w in JUST_HOW.split(" ", false):
		_how[_one(w)] = true
	for w in STILL_IT.split(" ", false):
		_still[_one(w)] = true
	for line in FileAccess.get_file_as_string(LIST).split("\n", false):
		if line.begins_with("#"):
			_shelves = line.substr(1).split("|")
			continue
		var part := line.split("|")
		if part.size() != 4 or not Gate.kind_words(part[0]):
			continue
		var words := words_of(_core(part[0]))
		if words.is_empty():
			continue
		var at := _all.size()
		_all.append([part[0], int(part[1]), part[2], part[3], words])
		for w: String in words:
			if not _by_word.has(w):
				_by_word[w] = PackedInt32Array()
			_by_word[w].append(at)


## "Anime Girl in Kimono" is a girl, "Birthday Cake with Candles" is a cake.
static func _core(name: String) -> String:
	for between: String in [" with ", " in ", " on ", " and ", " from ", " for "]:
		if name.contains(between):
			name = name.get_slice(between, 0)
	if name.contains(" of ") and _still.has(_one(name.get_slice(" of ", 0).get_slice(" ", name.get_slice(" of ", 0).get_slice_count(" ") - 1).to_lower())): # a bunch of bananas
		name = name.get_slice(" of ", 1)
	return name


static func words_of(text: String) -> Array:
	text = text.to_lower()
	for a: String in ACCENTS:
		if text.contains(a):
			text = text.replace(a, ACCENTS[a])
	var out := []
	for w in _word.search_all(text.replace("'s", "").replace("'", "")):
		var one := _one(w.get_string())
		out.append(SAME.get(one, one))
	return out


## One of them, if it's many.
static func _one(w: String) -> String:
	if ODD_ONES.has(w):
		return ODD_ONES[w]
	if w.length() < 4 or not w.ends_with("s") or w.ends_with("ss") or w.ends_with("us") or w.ends_with("is"):
		return w
	if w.ends_with("ies") and w.length() > 5:
		return w.trim_suffix("ies") + "y"
	if w.ends_with("shes") or w.ends_with("ches") or w.ends_with("xes") or w.ends_with("sses"):
		return w.trim_suffix("es")
	return w.trim_suffix("s")


## The sort of thing a description talks about, or "".
static func sort_of(what: String) -> String:
	for s: String in SORTS:
		if Pastime._match("(?i)\\b(?:" + SORTS[s][0] + ")").search(what) != null:
			return s
	return ""


## The one that is what somebody means, or {}: {"name", "file", "page", "shelf", "off": how far off it is, 0 is just that}.
## what: what a page or the roller said it is. rng: then it's not always the same one of several good ones.
static func find(name: String, what := "", rng: RandomNumberGenerator = null) -> Dictionary:
	_open()
	var asked := words_of(name.get_slice("(", 0))
	if asked.is_empty() or asked.size() > 5 or name.length() < 3:
		return {}
	var found := _best(asked, what, rng)
	if found.is_empty() and asked.size() == 2: # a bird house is a birdhouse, and the other way round
		found = _best([asked[0] + asked[1]], what, rng)
	return found


static func _best(asked: Array, what: String, rng: RandomNumberGenerator) -> Dictionary:
	var sort := sort_of(what)
	var fits: Array = SORTS[sort][1] if sort != "" else []
	var good := []
	var shelves := {}
	for at: int in _by_word.get(asked[-1], PackedInt32Array()):
		var its: Array = _all[at][4]
		var off := _off(asked, its)
		if off > GOOD:
			continue
		var shelf: String = _shelves[_all[at][1]]
		if sort != "":
			if fits.has(shelf):
				off -= 0.3
			elif SORTS.values().any(func(s: Array) -> bool: return s[1].has(shelf)): # that's the other thing with this name
				continue
		shelves[shelf] = shelves.get(shelf, 0) + 1
		good.append([off, at])
	if good.is_empty():
		return {}
	for g: Array in good: # where most of them are is what the word usually means
		g[0] += 0.4 * float(_shelves[_all[g[1]][1]].begins_with("Medical"))
		g[0] -= 0.4 * float(shelves[_shelves[_all[g[1]][1]]]) / good.size()
	good.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var near := good.filter(func(g: Array) -> bool: return g[0] < good[0][0] + 0.16)
	var pick: Array = near[rng.randi() % near.size()] if rng else good[0]
	return _told(pick[1], maxf(pick[0] + 0.4, 0.0))


## Everything there that has those words in its name, the nearest first.
static func several(name: String, most := 24) -> Array:
	_open()
	var asked := words_of(name.get_slice("(", 0))
	if asked.is_empty():
		return []
	var good := []
	for at: int in _by_word.get(asked[-1], PackedInt32Array()):
		var its: Array = _all[at][4]
		if asked.all(func(w: String) -> bool: return its.has(w)):
			good.append([_off(asked, its), its.size(), at])
	good.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and (a[1] < b[1] or a[1] == b[1] and a[2] < b[2]))
	return good.slice(0, most).map(func(g: Array) -> Dictionary: return _told(g[2], g[0]))


static func _told(at: int, off: float) -> Dictionary:
	var m: Array = _all[at]
	return {"name": m[0], "file": FILES + Marshalls.base64_to_raw(m[2].replace("-", "+").replace("_", "/") + "=").hex_encode(),
		"page": PAGES + (m[3] if m[3] != "" else RegEx.create_from_string("[^a-z0-9]+").sub(m[0].to_lower(), "-", true).trim_prefix("-").trim_suffix("-")), "shelf": _shelves[m[1]], "off": off}


## How far what it's called is from what was asked for.
static func _off(asked: Array, its: Array) -> float:
	var at := -1
	for i in range(its.size() - asked.size(), -1, -1):
		if its.slice(i, i + asked.size()) == asked:
			at = i
			break
	var off := 0.0
	if at < 0: # an origami paper crane is an origami crane
		if asked.size() < 2 or its.size() != asked.size() + 1 or its[-1] != asked[-1] or not asked.all(func(w: String) -> bool: return its.has(w)):
			return 9.0
		return 0.7
	for w: String in its.slice(0, at):
		off += (0.12 if w != "cartoon" else 0.06) if _how.has(w) else 0.75
	var after := its.slice(at + asked.size())
	for w: String in after:
		off += 0.5 if _still.has(w) else 3.0
	return off


## Is that what people call a thing, word for word? "Hot air balloon" is, "big red balloon" isn't.
static func is_called(name: String) -> bool:
	_open()
	var asked := words_of(name)
	if asked.size() < 2 or _how.has(asked[0]):
		return false
	return Array(_by_word.get(asked[-1], PackedInt32Array())).any(func(at: int) -> bool: return _all[at][4].slice(-asked.size()) == asked and _all[at][4].slice(0, -asked.size()).all(func(w: String) -> bool: return _how.has(w)))


## It isn't there under its name. But a beagle is a dog, and what a page says first about it says so.
static func find_like(name: String, what: String, rng: RandomNumberGenerator = null) -> Dictionary:
	for other: String in like_names(name, what):
		var found := _best(words_of(other), what, rng) if words_of(name).slice(-1) == words_of(other) else find(other, what, rng)
		if not found.is_empty() and (words_of(name).slice(-1) != words_of(other) or found.off < 1.0):
			found.off += 0.5
			return found
	return {}


## What it is a kind of, the closest first: an alarm clock is a clock, a beagle is a "small hunting dog" and a dog.
static func like_names(name: String, what: String) -> Array:
	_open()
	var out := []
	var own := words_of(name)
	if own.size() > 1 and sort_of(what) != "" and not _dull(own.slice(-1)):
		out.append(own[-1])
	var text := Gate.plain(what).to_lower()
	var hit := Pastime._match("(?i)\\b(?:type|kind|form|breed|species|variety|style|sort|genus|family) of ([a-z' -]{3,50})").search(text)
	var from := hit.get_string(1) if hit else text
	from = Pastime._match("(?i)\\s*(?:[,.;:(]|\\b(?:in|from|that|which|with|used|made|for|of|by|on|native|played|worn|found|consisting|containing|where|and|or)\\b).*$").sub(from, "")
	var words := words_of(from)
	for many in [3, 2, 1]:
		if words.size() >= many and not _dull(words.slice(-many)):
			out.append(" ".join(PackedStringArray(words.slice(-many))))
	return out


static func _dull(head: Array) -> bool:
	if head.size() > 1 and not head.slice(0, -1).all(func(w: String) -> bool: return _how.has(w)):
		return false
	return ((" " + EVERYWHERE + " ").contains(" %s " % head[-1]) or _still.has(head[-1]) or _how.has(head[-1]))


## The things a text talks about that one could build, what it says most first: [[name, how often], ...]. That's how one
## finds out what it takes for something people do: a page about beekeeping is full of bees and hives.
static func things_in(text: String, most := 6) -> Array:
	_open()
	var words := words_of(text.left(12000))
	var counts := {}
	var i := 0
	while i < words.size():
		var on := 1
		for many in [2, 1]:
			var head: Array = words.slice(i, i + many)
			if head.size() == many and _is_a_thing(" ".join(PackedStringArray(head))):
				counts[" ".join(PackedStringArray(head))] = counts.get(" ".join(PackedStringArray(head)), 0) + 1
				on = many
				break
		i += on
	var out := []
	for head: String in counts:
		out.append([head, counts[head]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out.slice(0, most)


static func _is_a_thing(head: String) -> bool:
	if not _heads.has(head):
		var words := head.split(" ")
		var it: bool = words[-1].length() > 2 and not words[-1].is_valid_int() and not (words.size() == 1 and (_dull(Array(words)) or (" " + NOT_THINGS + " ").contains(" " + head + " ")))
		if it:
			var found := _best(Array(words), "", null)
			it = not found.is_empty() and found.off < 1.0
		_heads[head] = it
	return _heads[head]


# --- Getting it -------------------------------------------------------------------------------

## done gets a recipe, or {}.
## fine: {"long", "most"} for something that gets as big as it really is, see ShapeReader.fine
static func bring(world: World, model: Dictionary, name: String, done: Callable, fine := {}) -> void:
	world.services.ask_file(model.file, func(bytes: PackedByteArray) -> void:
		if bytes.is_empty():
			done.call({})
			return
		var six := SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false))
		var work := func() -> Dictionary: return ShapeReader.from_model(bytes, name, six, not (Services.pretend and VoxelPiece.skip_meshes)) if fine.is_empty() else ShapeReader.fine(bytes, six, fine.long, fine.most)
		if Services.pretend:
			done.call(work.call())
		else:
			WorkerThreadPool.add_task(func() -> void: done.bind(work.call()).call_deferred()))
