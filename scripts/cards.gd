class_name Cards
extends RefCounted
## What the cat knows about every subject, one understanding card for each, all in the same format:
## {name, grammar, title, plan, tags, doing, colors, stretch, fact, leads}. See reader.gd for how
## they're made. The 14 starters have hand-written ones; thousands ship in data/subjects.txt, so it
## has a head full of things without any internet; and what it finds itself is kept with the world.

const FILE := "res://data/subjects.txt"
const KEPT := 1200

## What it found itself in this world: name -> card.
static var mine := {}

static var _cache := {}
static var _lines := {}        # name -> its line in the file
static var _by_title := {}
static var _names: PackedStringArray = []
static var _stages := {}       # tag -> names


static func _open() -> void:
	if not _lines.is_empty():
		return
	_lines[""] = ""
	for r in StarterDesigns.LIST:
		_by_title[r.name] = r.name
	var text := FileAccess.get_file_as_string(FILE)
	for line in text.split("\n", false):
		if line.begins_with("#"):
			continue
		var name := line.get_slice("\t", 0)
		_lines[name] = line
		_names.append(name)
		_by_title[name.to_lower()] = name
		var title := line.get_slice("\t", 1)
		if title != "":
			_by_title[title.to_lower()] = name


## The card, or nothing.
static func of(name: String) -> Dictionary:
	if mine.has(name):
		return mine[name]
	if _cache.has(name):
		return _cache[name]
	_open()
	var card := {}
	if StarterDesigns.TAGS.has(name):
		card = {"name": name, "grammar": "s" if name.begins_with("stairs") else ("t" if name == "moon" else "c"), "title": StarterDesigns.TITLES.get(name, name.capitalize()),
			"plan": StarterDesigns.PLAN.get(name, name), "tags": StarterDesigns.TAGS[name], "doing": [], "fact": StarterDesigns.FACTS[name], "leads": StarterDesigns.LINKS[name]}
	elif _lines.has(name):
		card = _parse(_lines[name])
	if card.is_empty():
		return {}
	if _cache.size() > 600:
		_cache.clear()
	_cache[name] = card
	return card


static func _parse(line: String) -> Dictionary:
	var f := line.split("\t")
	if f.size() < 10:
		return {}
	return {"name": f[0], "title": f[1] if f[1] != "" else f[0].left(1).to_upper() + f[0].substr(1), "grammar": f[2], "plan": f[3], "tags": Array(f[4].split(" ", false)),
		"doing": Array(f[5].split(" ", false)), "colors": Array(f[6].split(" ", false)), "stretch": Array(f[7].split_floats(" ")), "leads": Array(f[8].split(";", false)), "fact": f[9]}


## One line of the file, for tools/make_subjects.gd.
static func to_line(c: Dictionary) -> String:
	var usual: String = c.name.left(1).to_upper() + c.name.substr(1)
	return "\t".join(PackedStringArray([c.name, "" if c.title == usual else c.title, c.grammar, c.plan, " ".join(PackedStringArray(c.tags)), " ".join(PackedStringArray(c.doing)),
		" ".join(PackedStringArray(c.colors)), " ".join(PackedStringArray(c.stretch.map(func(v: float) -> String: return str(v)))), ";".join(PackedStringArray(c.leads)), c.fact]))


## The card's name for an article's title, or "".
static func named(title: String) -> String:
	_open()
	return _by_title.get(title.to_lower(), "")


static func count() -> int:
	_open()
	return _names.size()


static func all_names() -> PackedStringArray:
	_open()
	return _names


## Something it could look up without any reason at all.
static func any(rng: RandomNumberGenerator) -> String:
	_open()
	return _names[rng.randi() % _names.size()] if not _names.is_empty() else StarterDesigns.LIST[rng.randi() % StarterDesigns.LIST.size()].name


## Any thing that belongs with a tag.
static func any_of(tag: String, rng: RandomNumberGenerator) -> String:
	_open()
	if _stages.is_empty():
		for name in _names:
			for t in _lines[name].get_slice("\t", 4).split(" ", false):
				if not _stages.has(t):
					_stages[t] = PackedStringArray()
				_stages[t].append(name)
	var list: PackedStringArray = _stages.get(tag, PackedStringArray())
	return list[rng.randi() % list.size()] if not list.is_empty() else any(rng)


# --- Using what it knows ------------------------------------------------------------------

static func can_make(name: String) -> bool:
	return not of(name).is_empty()


static func tags_of(name: String) -> Array:
	return of(name).get("tags", [])


static func leads_of(name: String) -> Array:
	return of(name).get("leads", [])


static func fact_of(name: String) -> String:
	return of(name).get("fact", "")


static func act_of(name: String) -> Dictionary:
	if Acting.ACTS.has(name):
		return Acting.ACTS[name]
	return Acting.made_of(of(name).get("doing", []), name.hash())


## A recipe for it that stands up and fits. It never comes out quite the same twice.
static func recipe(name: String, rng: RandomNumberGenerator = null) -> Dictionary:
	if StarterDesigns.TAGS.has(name):
		return StarterDesigns.varied(rng, [], name) if rng else StarterDesigns.named(name)
	var c := of(name)
	if c.is_empty():
		return StarterDesigns.varied(rng, []) if rng else StarterDesigns.LIST[0]
	var by := Vector3(c.stretch[0], c.stretch[1], c.stretch[2])
	if rng:
		by *= Vector3(rng.randf_range(0.93, 1.07), rng.randf_range(0.93, 1.07), rng.randf_range(0.93, 1.07))
	var out := {}
	if StarterDesigns.TAGS.has(c.plan): # it's shaped like one of the first things it knew
		out = StarterDesigns.bent(c.plan, by)
		out.name = name
		out.colors = c.colors
	else:
		out = BodyPlans.recipe(name, c.plan, c.colors, by)
	if rng:
		for part: Dictionary in out.parts:
			if rng.randf() < 0.06:
				part.color = rng.randi_range(0, 5)
	return Design.mended(out)


## How much two things have to do with each other, 0 to 1.
static func related(one: String, two: String) -> float:
	if one == two:
		return 1.0
	var a := of(one)
	var b := of(two)
	if a.is_empty() or b.is_empty():
		return 0.0
	var best := 0.75 if a.leads.has(two) or b.leads.has(one) else 0.0
	for tag: String in a.tags:
		if b.tags.has(tag):
			best = maxf(best, 0.85)
	return maxf(best, 0.8 if a.plan == b.plan else 0.0)


## It understood something new.
static func learn(card: Dictionary) -> void:
	mine[card.name] = card
	_cache.erase(card.name)
	if mine.size() > KEPT:
		mine.erase(mine.keys()[0])


## Takes only cards that make sense from a save.
static func from_data(data: Variant) -> void:
	mine = {}
	_cache.clear()
	if not data is Dictionary:
		return
	for name: Variant in data:
		if is_sound(data[name]) and data[name].name == name:
			mine[name] = data[name]


static func is_sound(c: Variant) -> bool:
	if not c is Dictionary or not c.has_all(["name", "grammar", "title", "plan", "tags", "doing", "colors", "stretch", "fact", "leads"]):
		return false
	for key: String in ["name", "grammar", "title", "plan", "fact"]:
		if not c[key] is String or c[key].length() > 160:
			return false
	for key: String in ["tags", "doing", "colors", "stretch", "leads"]:
		if not c[key] is Array or c[key].size() > 12:
			return false
	if c.name == "" or c.name.length() > 48 or not (BodyPlans.has(c.plan) or StarterDesigns.TAGS.has(c.plan)) or c.colors.size() != 6 or c.stretch.size() != 3:
		return false
	for v: Variant in c.stretch:
		if not (v is float or v is int) or v < 0.3 or v > 2.5:
			return false
	for list: Array in [c.tags, c.doing, c.leads]:
		if list.any(func(v: Variant) -> bool: return not v is String):
			return false
	return c.colors.all(func(v: Variant) -> bool: return v is String and Color.html_is_valid(v))


# --- In a sentence ------------------------------------------------------------------------

static func _way(name: String) -> String:
	var c := of(name)
	return c.grammar if not c.is_empty() else ("s" if name == "blocks" else "c")


static func a(name: String) -> String:
	match _way(name):
		"m", "s": return "some " + name
		"p": return name
		"t": return "the " + name
	var low := name.to_lower()
	var an := low[0] in "aeiou"
	for like: String in ["uni", "uku", "eu", "one-", "use", "ute", "ufo", "ure"]:
		an = an and not low.begins_with(like)
	return ("an " if an or low.begins_with("hour") or low.begins_with("heir") or low.begins_with("honest") else "a ") + name


static func the(name: String) -> String:
	return name if _way(name) == "p" else "the " + name


static func many(name: String) -> bool:
	return _way(name) == "s"


static func plural(name: String) -> String:
	if _way(name) != "c":
		return the(name) if _way(name) == "t" else name
	const ODD := {"mouse": "mice", "goose": "geese", "foot": "feet", "tooth": "teeth", "ox": "oxen", "man": "men", "woman": "women", "child": "children", "leaf": "leaves", "wolf": "wolves", "loaf": "loaves", "shelf": "shelves", "knife": "knives", "calf": "calves", "fish": "fish", "sheep": "sheep", "deer": "deer", "moose": "moose", "shrimp": "shrimp", "salmon": "salmon", "trout": "trout", "tuna": "tuna", "squid": "squid", "bison": "bison", "aircraft": "aircraft", "spacecraft": "spacecraft", "series": "series", "species": "species", "cactus": "cactuses"}
	for end: String in ODD:
		if name == end or name.ends_with(" " + end) or (end.length() > 4 and name.ends_with(end)) or (end == "fish" and name.ends_with("fish")):
			return name.left(-end.length()) + ODD[end]
	if name.ends_with("y") and name.length() > 1 and not name[-2] in "aeiou":
		return name.left(-1) + "ies"
	for end: String in ["s", "x", "z", "ch", "sh"]:
		if name.ends_with(end):
			return name + "es"
	return name + "s"
