class_name Rim
extends RefCounted
## Things you asked for that stand at the very edge of the middle: "with bean bags and arcade machines". Each is a real thing somebody made
## a model of, looks to the middle, and takes on the colors of the place a bit. If you ask for nothing, see plaza.gd.
##
## A thing: {"of": name, "dot": size of a cube, "cubes": [[x, y, z, color, how many of them side by side, and on top of each other], ...], "tall": metres along its longest side,
## "paint": whether somebody could have it in another color, too: a chair, but not a tree}

const MOST := 8                # different things in one place
const CUBES := 220             # pieces in one thing
const FINE := 22.0             # cubes along its longest side
const BESIDE := 0.45           # metres between two of them
## Shelves with something on them that can stand around outside. The rest are people, beasts, clothes, whole houses.
const FITS := ["Furniture", "Garden and outdoor", "Street and city props", "Electronics and gadgets", "Toys and games", "Plants and flowers", "Trees", "Rocks and nature props", "Medieval and fantasy props and weapons", "Sci-fi props",
	"Seasonal and celebration props", "Christmas and winter holiday", "Food and drinks", "Fruits and vegetables", "Camping and survival gear", "Musical instruments", "Sports equipment", "Space and astronomy", "Bathroom and household items", "Office and school supplies", "Kitchen and tableware", "Construction and industrial"]
const STANDS := ["Furniture", "Garden and outdoor", "Street and city props", "Trees", "Medieval and fantasy props and weapons", "Sci-fi props", "Seasonal and celebration props", "Construction and industrial", "Rocks and nature props"] # these stand by themselves, the others are small
const TOO_MUCH := "(?i)\\b(?:scenes?|diorama|rooms?|courts?|setup|set|pack|collection|kit|stadium|field|station|cafe|shop|store|house|castle)\\b"


# --- What it could be ----------------------------------------------------------------------------------

## What you want to have standing there: "with bean bags and arcade machines", "put some barrels around the edge". "A pirate harbor" is
## what it's about and no thing. What is there anyway, or belongs to the ground, isn't in it.
static func asked_for(words: String) -> String:
	var out: Array[String] = []
	for hit in Pastime._match("(?i)\\b(?:with|put|place|add|include|have|has|having|containing|full of|lots of|some|there (?:should be|are|is)|a few|surrounded by|decorated with|(?:and|also) (?:a|an|some))\\b ([^.;!?\\n]+)").search_all(words):
		for part in Pastime._match("(?i)(?:^|,|\\band\\b|\\bwith\\b|\\bor\\b|\\bplus\\b)([^,]+?)(?=,|\\band\\b|\\bwith\\b|\\bor\\b|\\bplus\\b|$)").search_all(hit.get_string(1)):
			var thing := Pastime._match("(?i)\\b(?:around|along|at|on|in|near|by|beside|next to|from|for|to|as|that|which|where|so|because|everywhere)\\b.*$").sub(part.get_string(1), "").strip_edges()
			thing = Pastime._match("(?i)^(?:(?:some|a few|a lot of|lots of|many|giant|huge|big|real|maybe|like|also|a|an|the|two|three|four)\\s+)+").sub(thing, "")
			if thing.length() > 2 and not Pastime._match("(?i)^(?:something|there|it|them|stuff|things|everything|that|this|here)$").search(thing) and not Pastime._match("(?i)\\b(?:%s|%s|%s|flowers?|planters?|bench(?:es)?|seats?|colou?rs?|theme|vibe|style|look|area|edges?|middle|rgb)\\b" % [WayLook.IS_GROUND, WayLook.IS_LIGHT, "little|tiny|mini"]).search(thing) and not out.has(thing):
				out.append(thing)
	return ", ".join(PackedStringArray(out))


## Things for a place that is about this, the best first. told: what the search engine said.
static func names_for(said: String, topic: String, told: String) -> Array[String]:
	var out: Array[String] = []
	var add := func(name: String) -> void:
		if name != "" and not Tiny.is_one(name) and not out.any(func(o: String) -> bool: return ModelShelf.words_of(o)[-1] == ModelShelf.words_of(name)[-1]):
			out.append(name)
	var words := ModelShelf.words_of(said)
	var both := {}
	for i in words.size() - 1: # you named it, so it's there. A bean bag is no bean
		if Pastime._match("(?i)^(?:little|tiny|small)$").search(words[i]): # that's for the ground, see tiny.gd
			both[words[i + 1]] = true
			if i + 2 < words.size():
				both[words[i + 2]] = true
			continue
		if not Pastime._match(CityLook.FILLER).search(words[i]) and words[i].length() > 2 and not both.has(words[i]):
			for m: Dictionary in ModelShelf.several("%s %s" % [words[i], words[i + 1]], 3):
				if m.shelf in FITS and not both.has(words[i]):
					add.call(m.name)
					both[words[i]] = true
					both[words[i + 1]] = true
	for row: Array in ModelShelf.things_in(said, 6):
		if not ModelShelf.words_of(row[0]).any(func(w: String) -> bool: return both.has(w)):
			add.call(_on_the_shelf(row[0]))
	var own: Array[String] = []
	for w: String in ModelShelf.words_of(topic):
		if w.length() < 4 or Pastime._match(CityLook.FILLER).search(w):
			continue
		for form: String in _forms(w):
			for m: Dictionary in ModelShelf.several(form, 40):
				if m.shelf in FITS and not Pastime._match(TOO_MUCH).search(m.name):
					own.append(m.name)
	var from_them: Array[String] = []
	for row: Array in ModelShelf.things_in(told, 14):
		var it := _on_the_shelf(row[0])
		if it != "":
			from_them.append(it)
	for list: Array[String] in [own, from_them]: # what stands by itself comes first
		var small := list.filter(func(n: String) -> bool: return not ModelShelf.find(n).get("shelf", "") in STANDS)
		var big := list.filter(func(n: String) -> bool: return not small.has(n))
		list.assign(big + small)
	for i in maxi(own.size(), from_them.size()): # by turns: what is called like it, and what one finds there
		if i < own.size():
			add.call(own[i])
		if i < from_them.size():
			add.call(from_them[i])
	return out


## And what is so small that it only lies around: a "little seashell", an acorn. See tiny.gd. What that knows how to make isn't fetched.
static func small_for(said: String, told: String) -> Array[String]:
	var out: Array[String] = []
	for text: String in [said, told]:
		for hit in Pastime._match("(?i)\\b(?:little|tiny|small|mini) ([a-z]+(?: [a-z]+)?)").search_all(text.left(3000)) if text == said else []:
			var its := ModelShelf.things_in(hit.get_string(1), 1)
			if not its.is_empty():
				out.append(its[0][0])
		for row: Array in ModelShelf.things_in(text, 12):
			if Tiny.is_one(row[0]) and not out.has(row[0]):
				out.append(row[0])
	return out.filter(func(n: String) -> bool: return not Tiny.FORMS.values().any(func(f: String) -> bool: return Pastime._match("(?i)\\b(?:%s)\\b" % f).search(n) != null)).slice(0, 3)


## What somebody lists who was asked for things, and nobody here has on the shelf: "LED sign", "arcade cabinet". Those one has to look for.
static func unknown(told: String) -> Array[String]:
	var out: Array[String] = []
	for part in Pastime._match("(?:^|[\\n,;•:]|\\d\\.|\\band\\b|- )\\s*([A-Za-z][A-Za-z' -]{3,28}?)(?=\\s*(?:[,;.\\n(:]|\\band\\b|$))").search_all(told.left(3000)):
		var words := ModelShelf.words_of(part.get_string(1))
		var name := " ".join(PackedStringArray(words))
		if words.size() < 2 or words.size() > 3 or not Gate.kind_words(name) or out.has(name) or not ModelShelf.find(name).is_empty() or words.any(func(w: String) -> bool: return Pastime._match("(?i)^(?:the|a|an|of|for|with|to|is|are|you|your|can|that|this|in|on|or|as|it|they|these|such|like|theme|themed|plaza|area|space|list|thing|item|object|decoration|furniture)$").search(w) != null):
			continue
		out.append(name)
	return out


static func _on_the_shelf(name: String) -> String:
	var m := ModelShelf.find(name)
	return m.name if not m.is_empty() and m.shelf in FITS and not Pastime._match(TOO_MUCH).search(m.name) else ""


## A gamer has gaming things.
static func _forms(w: String) -> Array:
	var stem := w
	for end: String in ["ing", "er", "ed", "ey", "y", "e"]:
		if stem.length() - end.length() > 2 and stem.ends_with(end):
			stem = stem.trim_suffix(end)
			break
	var out := [w]
	if stem == w:
		return out
	for end: String in ["ing", "er", "e", "", "y"]:
		if not out.has(stem + end) and stem.length() > 2:
			out.append(stem + end)
	return out


## Fetches them, one after the other. got: one that came, or {} when that was all.
static func fetch(world: World, names: Array[String], got: Callable) -> void:
	if names.is_empty():
		got.call({})
		return
	var rest := names.slice(1)
	var m := ModelShelf.find(names[0])
	if m.is_empty():
		fetch(world, rest, got)
		return
	ModelShelf.bring(world, m, names[0], func(recipe: Dictionary) -> void:
		var it := thing(recipe, names[0], str(m.shelf))
		if not it.is_empty():
			got.call(it)
		fetch(world, rest, got))


# --- One of them ---------------------------------------------------------------------------------------

static func thing(recipe: Dictionary, name: String, shelf := "") -> Dictionary:
	if recipe.is_empty():
		return {}
	var d := Design.from_recipe(recipe)
	if d.problem != "" or d.cells.is_empty():
		return {}
	var colors := Design.colors_of(recipe)
	var step := maxi(ceili(maxi(d.size.x, maxi(d.size.y, d.size.z)) / FINE), 1)
	var rows := _rows(d.coarse(step), step * d.cube)
	while rows.size() > CUBES and step < 16:
		step += 1
		rows = _rows(d.coarse(step), step * d.cube)
	var big := maxf(maxf(d.size.x, d.size.y), d.size.z) * d.cube
	var out := {"of": name, "dot": snappedf(clampf(step * d.cube / big, 0.01, 0.9), 0.0001), "cubes": [], "tall": tall_of(name, shelf, d), "paint": not shelf in ["Trees", "Plants and flowers", "Rocks and nature props", "Fruits and vegetables", "Food and drinks"]}
	if FineSkin.has(FineSkin.key_of(recipe)):
		out.skin = FineSkin.key_of(recipe)
		out.six = colors.map(func(c: Color) -> String: return c.to_html(false))
	for r: Array in rows:
		var at: Vector3 = r[0] / big
		out.cubes.append([snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001), colors[r[1] % colors.size()].to_html(false), float(r[2]), float(r[3])])
	return out


## Only what one sees of it, and what lies together in one color is one piece. [[middle, color, how many, how many on top], ...]
static func _rows(cubes: Array, dot: float) -> Array:
	var there := {}
	var first := Vector3.ZERO if cubes.is_empty() else cubes[0][0] as Vector3
	for c: Array in cubes:
		there[Vector3i(((c[0] - first) / dot).round())] = c
	var seen := {}
	for p: Vector3i in there:
		if not [Vector3i.UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK].all(func(d: Vector3i) -> bool: return there.has(p + d)):
			seen[p] = there[p][2]
	var out := []
	var all := seen.keys()
	all.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y < b.y or a.y == b.y and (a.x < b.x or a.x == b.x and a.z < b.z))
	for p: Vector3i in all:
		if not seen.has(p):
			continue
		var color: int = seen[p]
		var n := 1
		while n < 30 and seen.get(p + Vector3i.RIGHT * n, -1) == color:
			n += 1
		var up := 1
		while up < 30 and range(n).all(func(i: int) -> bool: return seen.get(p + Vector3i(i, up, 0), -1) == color):
			up += 1
		for i in n:
			for j in up:
				seen.erase(p + Vector3i(i, j, 0))
		out.append([there[p][0] + Vector3(n - 1, up - 1, 0) * dot * 0.5, color, n, up])
	return out


## How big it stands there: as big as it really is, if they know, but nothing so small that nobody sees it, and nothing bigger than a tree.
static func tall_of(name: String, shelf: String, d: Design) -> float:
	var usual: float = {"Trees": 3.6, "Street and city props": 2.2, "Garden and outdoor": 1.7, "Furniture": 1.5, "Construction and industrial": 1.8, "Plants and flowers": 1.4, "Space and astronomy": 1.9}.get(shelf, 1.25)
	if shelf == "Furniture" and d.size.x > d.size.y * 1.3: # a desk, a sofa
		usual = 1.9
	var known := SizeSense.of(name)
	return snappedf(clampf(float(known.m) if known.has("m") else usual, 0.8, 4.2), 0.01)


## Half of what it takes on the ground.
static func half_of(f: Dictionary) -> float:
	if not f.has("tall"):
		return 0.52
	var far := 0.0
	for q: Array in f.cubes:
		far = maxf(far, maxf(absf(q[0]) + f.dot * (q[4] if q.size() > 4 else 1.0) * 0.5, absf(q[2]) + f.dot * 0.5))
	return clampf(far * f.tall, 0.25, 1.5)


## In another color. What is gray, black or white on it stays.
static func _painted(c: Color, with: Color) -> Color:
	return c if c.s < 0.22 or c.v < 0.12 else Color.from_hsv(with.h, lerpf(c.s, with.s, 0.6), c.v)


## which: 0 is the way it was found, 1, 2, 3 in one of the colors of this place.
static func blocks(out: Array, look: Dictionary, f: Dictionary, p: Vector2, side: int, which := 0) -> void:
	var paint := Color.WHITE
	if which > 0:
		var all: Array = [look.accent] + look.light
		paint = Color(str(all[(which - 1) % all.size()])) if look.moves != "rainbow" else Color.from_hsv(fposmod(0.13 + which * 0.29, 1.0), 0.8, 0.9)
	var turned := Basis(Vector3.UP, atan2(p.x, p.y)) # its front looks to the middle
	var skin := {}
	if FineSkin.is_key(f.get("skin")) and f.get("six") is Array and f.six.size() > 0 and f.six.all(func(c: Variant) -> bool: return c is String):
		var paints: Array[Color] = []
		for c: String in f.six:
			paints.append(Color(c) if which == 0 else _painted(Color(c), paint))
		skin = {"key": f.skin, "cubes": "", "colors": paints, "much": 2, "at": Vector3(p.x, 0.012, p.y), "turned": turned, "long": float(f.tall)}
	for q: Array in f.cubes:
		WayLook._put(out, 6, Vector3(p.x, 0.012, p.y) + turned * (Vector3(q[0], q[1], q[2]) * float(f.tall)), Vector3(q[4] if q.size() > 4 else 1.0, q[5] if q.size() > 5 else 1.0, 1.0) * float(f.dot) * float(f.tall) * 0.995, Color(str(q[3])) if which == 0 else _painted(Color(str(q[3])), paint), 0.86, 0.06, turned, side)
		if not skin.is_empty():
			out[-1].append_array([0.0, skin])
