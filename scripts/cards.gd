class_name Cards
extends RefCounted
## What the cat knows about every subject, one understanding card for each, all in the same format:
## {name, grammar, title, plan, tags, doing, colors, stretch, fact, leads}. See reader.gd for how
## they're made. It found all of them on the web itself, and they are kept with the world.

const KEPT := 1200

## Only for checks, and for worlds from before: then it knows a few things without having found them.
static var born_with := true:
	set(yes):
		born_with = yes
		_cache.clear()
		_by_title.clear()

## What it found itself in this world: name -> card.
static var mine := {}

## What it could do with some of them: name -> what pages said about it that can become part of
## this world, see ways.gd. {"life", "needs", "at", "long", "law", "stuff", "luck", "air", "chart", "cells", "file", "news", "solid", "flip", "bond", "stages", "word"}, each only if it's known.
static var scraps := {}
const SCRAPS_KEPT := 300

static var _cache := {}
static var _by_title := {}     # small letters -> name


static func of(name: String) -> Dictionary:
	if mine.has(name):
		return mine[name]
	if _cache.has(name):
		return _cache[name]
	var card := {}
	if born_with and StarterDesigns.TAGS.has(name):
		card = {"name": name, "grammar": "s" if name.begins_with("stairs") else ("t" if name == "moon" else "c"), "title": StarterDesigns.TITLES.get(name, name.capitalize()),
			"plan": StarterDesigns.PLAN.get(name, name), "tags": StarterDesigns.TAGS[name], "doing": [], "fact": "", "leads": []} # a shape is all there is. The rest it has to find out
	if card.is_empty():
		return {}
	_cache[name] = card
	return card


## The card's name for a title, or "".
static func named(title: String) -> String:
	if _by_title.is_empty():
		if born_with:
			for r in StarterDesigns.LIST:
				_by_title[r.name] = r.name
		for name: String in mine:
			_by_title[name.to_lower()] = name
			_by_title[mine[name].title.to_lower()] = name
	return _by_title.get(title.to_lower(), "")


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
	if scraps_of(name).has("moves"): # it has seen how it really goes
		return {"moves": scraps_of(name).moves, "speed": 0.0}
	if Acting.ACTS.has(name):
		return Acting.ACTS[name]
	return Acting.made_of(of(name).get("doing", []), name.hash())


## A recipe for it that stands up and fits. It never comes out quite the same twice.
static func recipe(name: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := _recipe(name, rng)
	if not SizeSense.of(name).is_empty():
		var d := World.design_of(out)
		var cube := SizeSense.cube_of(name, d.size) if d.problem == "" else Design.CUBE
		if cube != Design.CUBE:
			out = out.duplicate()
			out.cube = cube
	return out


static func _recipe(name: String, rng: RandomNumberGenerator = null) -> Dictionary:
	if is_born(name):
		return StarterDesigns.varied(rng, [], name) if rng else StarterDesigns.named(name)
	var c := of(name)
	if c.is_empty():
		return StarterDesigns.varied(rng, []) if rng else StarterDesigns.LIST[0]
	if c.has("vision"): # it made that up
		var seen := Vision.build(c.vision, name, rng)
		if seen.is_empty() and rng:
			seen = Vision.build(c.vision, name)
		if not seen.is_empty():
			return seen
	var by := Vector3(c.stretch[0], c.stretch[1], c.stretch[2])
	if rng:
		by *= Vector3(rng.randf_range(0.93, 1.07), rng.randf_range(0.93, 1.07), rng.randf_range(0.93, 1.07))
	var out := rough(name, c.plan, c.colors, by)
	if rng:
		for part: Dictionary in out.parts:
			if rng.randf() < 0.06:
				part.color = rng.randi_range(0, 5)
	return Design.mended(out)


## What such things look like, roughly.
static func rough(name: String, plan: String, colors: Array, by := Vector3.ONE) -> Dictionary:
	if not StarterDesigns.TAGS.has(plan):
		return BodyPlans.recipe(name, plan, colors, by)
	var out := StarterDesigns.bent(plan, by)
	out.name = name
	out.colors = colors
	return out


static func is_born(name: String) -> bool:
	return born_with and StarterDesigns.TAGS.has(name) and not mine.has(name)


## A world from before still has some of the things it was born with then. Those it goes on knowing.
static func still_knows(names: Array) -> void:
	for name: String in names:
		if not born_with and StarterDesigns.TAGS.has(name) and not mine.has(name):
			born_with = true
			var card := of(name).duplicate(true)
			born_with = false
			card.plan = name
			learn(card.merged({"colors": StarterDesigns.named(name).colors.duplicate(), "stretch": [1.0, 1.0, 1.0]}))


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
	_by_title.clear()
	if mine.size() > KEPT:
		mine.erase(mine.keys()[0])


static func scraps_of(name: String) -> Dictionary:
	return scraps.get(name, {})


## Keeps whatever a page says about a thing that could be done here. Newer things add to older ones.
static func gather(name: String, page: Page, text: String) -> void:
	keep_scraps(name, scraps_in(page, text, scraps_of(name)))


static func scraps_in(page: Page, text: String, before := {}) -> Dictionary:
	var s: Dictionary = before.duplicate()
	var life := Life.from_text(text)
	if not life.is_empty():
		var had: Array = s.get("life", [])
		for r: Dictionary in life:
			had = had.filter(func(o: Dictionary) -> bool: return o["do"] != r["do"])
			had.append(r)
		s.life = had.slice(-Life.MOST_RULES)
	var needs := Life.needs_from(text)
	if not needs.is_empty():
		s.needs = needs
	var at := page.place if not page.place.is_empty() else Reader.place_in(text)
	if not at.is_empty():
		s.at = at
	var long := Reader.length_in(text)
	if long > 0.0:
		s.long = long
	var law := LawField.in_text(text)
	if not law.is_empty():
		s.law = s.get("law", {}).merged(law, true)
	var stuff := Stuff.in_text(Surfing.short_title(page.title), text)
	if not stuff.is_empty():
		s.stuff = stuff
	var luck := Luck.in_text(text)
	if not luck.is_empty():
		s.luck = luck
	var air := Air.in_text(page.title, text)
	if not air.is_empty():
		s.air = air
	var word := Reader.word_elsewhere(text)
	if not word.is_empty():
		s.word = word
	var stages := Becoming.in_text(Surfing.short_title(page.title), text)
	if not stages.is_empty():
		s.stages = stages
	var parts := Counting.in_text(Surfing.short_title(page.title), text)
	if not parts.is_empty():
		s.parts = parts
	var bond := Bond.in_text(Surfing.short_title(page.title), text)
	if not bond.is_empty():
		s.bond = bond
	var wants := Wants.in_text(Surfing.short_title(page.title), text)
	if not wants.is_empty():
		s.wants = wants
	var chart := Chart.in_page(page)
	if not chart.is_empty():
		s.chart = chart
	var cells := Automaton.from_text("\n".join(PackedStringArray(page.code)) + "\n" + text)
	if not cells.is_empty():
		s.cells = cells
	for f in page.files:
		if f.kind == "shape":
			s.file = f.to
	if not page.feeds.is_empty():
		s.news = page.feeds[0]
	return s


static func keep_scraps(name: String, s: Dictionary) -> void:
	if s.is_empty() or not scraps_are_sound(s):
		return
	scraps.erase(name)
	scraps[name] = s
	if scraps.size() > SCRAPS_KEPT:
		scraps.erase(scraps.keys()[0])


static func paints_are_sound(c: Variant) -> bool:
	return c is Array and c.size() == 6 and c.all(func(v: Variant) -> bool: return v is String and Color.html_is_valid(v))


static func scraps_are_sound(s: Variant) -> bool:
	if not s is Dictionary or (s.has("life") and not Life.is_sound(s.life)) or (s.has("needs") and not Life.needs_are_sound(s.needs)) or (s.has("cells") and not Automaton.is_sound(s.cells)) or (s.has("flip") and not Flipbook.is_sound(s.flip)) or (s.has("moves") and not Moves.is_sound(s.moves)) or (s.has("paints") and not paints_are_sound(s.paints)):
		return false
	if s.has("at") and not (s.at is Array and s.at.size() == 2 and s.at.all(func(v: Variant) -> bool: return v is float) and absf(s.at[0]) <= 90.0 and absf(s.at[1]) <= 180.0):
		return false
	if (s.has("long") and not (s.long is float and s.long > 0.0 and s.long < 1e6)) or (s.has("law") and not LawField.is_sound(s.law)):
		return false
	if (s.has("air") and not Air.is_sound(s.air)) or (s.has("chart") and not Chart.is_sound(s.chart)):
		return false
	if s.has("stages") and not Becoming.is_sound(s.stages):
		return false
	if s.has("stuff") and not Stuff.is_sound(s.stuff):
		return false
	if s.has("luck") and not Luck.is_sound(s.luck):
		return false
	if s.has("parts") and not Counting.is_sound(s.parts):
		return false
	if s.has("wants") and not Wants.all_sound(s.wants):
		return false
	if s.has("bond") and not Bond.all_sound(s.bond):
		return false
	if s.has("word") and not (s.word is Array and s.word.size() == 2 and s.word.all(func(v: Variant) -> bool: return v is String and v.length() >= 2 and v.length() <= 24 and Gate.kind_words(v))):
		return false
	if s.has("big") and not SizeSense.is_sound(s.big):
		return false
	for key: String in ["file", "news", "model"]:
		if s.has(key) and not (s[key] is String and s[key].begins_with("https://") and s[key].length() < 500):
			return false
	return not s.has("solid") or (s.solid is Dictionary and s.solid.get("cubes") is String and s.solid.get("colors") is Array and s.solid.colors.size() == 6 and s.solid.get("name") is String)


static func scraps_from_data(data: Variant) -> void:
	scraps = {}
	if data is Dictionary:
		for name: String in data:
			if scraps_are_sound(data[name]):
				scraps[name] = data[name]


## Takes only cards that make sense from a save.
static func from_data(data: Variant) -> void:
	mine = {}
	_by_title.clear()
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
	if c.has("vision") and not Vision.is_sound(c.vision):
		return false
	for v: Variant in c.stretch:
		if not (v is float or v is int) or v < 0.3 or v > 2.5:
			return false
	for list: Array in [c.tags, c.doing, c.leads]:
		if list.any(func(v: Variant) -> bool: return not v is String):
			return false
	return c.colors.all(func(v: Variant) -> bool: return v is String and Color.html_is_valid(v))


# --- In a sentence ------------------------------------------------------------------------

## "How the owl became a tower, the scene" is written on it. Nobody says it like that.
static func _spoken(name: String) -> String:
	return "the one called \"%s\"" % name.trim_suffix(", the scene").trim_suffix(", in pictures") if name.begins_with("How ") or name.begins_with("Why ") else name.trim_suffix(", the scene").trim_suffix(", in pictures")


static func _way(name: String) -> String:
	var c := of(name)
	if c.is_empty():
		for word: String in [" on ", " with ", " in ", " full of ", " made of ", " under ", " dressed as "]: # "dogs on a skateboard" are many
			if name.find(word) > 0:
				return _way(name.left(name.find(word)))
	if c.is_empty() and name.left(1) != name.left(1).to_lower(): # somewhere or someone with a name
		return "p"
	if c.is_empty() and (name.ends_with("ing") or RegEx.create_from_string("\\b(?:architecture|music|art|furniture|weather|food|photography|pottery|jewell?ery|history|lightning|machinery|bread|cheese|water|rice|sand|snow|ice|gold|silver|honey|milk|coffee|tea|sugar|chocolate|butter|pasta|spaghetti|sushi|grass|moss|seaweed|fog|smoke|rain|wool|chess|tennis|soccer|golf|hockey|poker|yoga|karate|judo|magic|math|poetry|amber|lava|ice cream|popcorn|cotton candy|broccoli|corn|jazz)$").search(name.to_lower())): # baking, sailing
		return "m"
	if not c.is_empty():
		return c.grammar
	if name.contains(" ") and name.get_slice(" ", 0).ends_with("ing") and name.get_slice(" ", 0).length() > 5 and not Kinds.is_a_thing(name) and not Kinds.is_a_thing(Kinds.one(name)) \
			and (name.ends_with("s") or RegEx.create_from_string("^\\w+ (?:an?|the|on|in|up|down|for|into|over|through|to|at|with|around)\\b").search(name)): # "throwing balls", "folding a sheet"
		return "m"
	const PAIRS := ["blocks", "pants", "jeans", "shorts", "trousers", "leggings", "tights", "overalls", "pajamas", "pyjamas", "glasses", "sunglasses", "goggles", "binoculars", "scissors", "pliers", "tweezers", "headphones", "earphones", "clothes", "groceries", "leftovers", "fries", "chips", "stairs", "taxes", "snacks", "shoes", "boots", "socks", "gloves", "slippers", "sneakers"]
	var last := name.get_slice(" ", name.get_slice_count(" ") - 1).to_lower()
	if PAIRS.has(last) or last.length() > 3 and last.ends_with("s") and not last.right(2) in ["ss", "us", "is", "as", "os"] and Kinds.one(last) != last: # "some pants", "nose drops"
		return "s"
	return "c"


static func a(name: String) -> String:
	name = _spoken(name)
	if name.begins_with("a ") or name.begins_with("an ") or name.begins_with("the ") or name.begins_with("some "):
		return name
	match _way(name):
		"m", "s": return name if name.get_slice(" ", 0).ends_with("ing") and name.contains(" ") else "some " + name
		"p": return name
		"t": return "the " + name
	var low := name.to_lower()
	var an := low[0] in "aeiou"
	for like: String in ["uni", "uku", "eu", "one-", "use", "ute", "ufo", "ure"]:
		an = an and not low.begins_with(like)
	return ("an " if an or low.begins_with("hour") or low.begins_with("heir") or low.begins_with("honest") else "a ") + name


## What came of it when somebody made something out of that: "a kite", but "something about tango", "something for christmas".
static func a_made(name: String) -> String:
	if Feast.is_called(name):
		return "something for " + name
	return "something about " + name if is_no_thing(name) else a(name)


## Tango, skateboarding, chess: one can dance, do or play that, and nobody can put it on a table.
static func is_no_thing(name: String) -> bool:
	if Pastime.is_doing(name, "") or Feast.is_called(name) or name.contains(" ") and name.ends_with("ing") and _way(name) == "m":
		return true
	var short := Takes.in_short(name) if not name.contains(" ") else ""
	return short.contains("dance") or short.contains("music") or short in ["a sport", "a game"] and _way(name) == "m"


static func the(name: String) -> String:
	name = _spoken(name)
	for word: String in ["a ", "an ", "some "]:
		name = name.trim_prefix(word)
	return name if _way(name) == "p" or name.begins_with("the ") else "the " + name


static func many(name: String) -> bool:
	return _way(name) == "s"


static func plural(name: String) -> String:
	for word: String in ["a ", "an "]:
		name = name.trim_prefix(word)
	for word: String in [" on ", " with ", " in ", " full of ", " dressed as ", " of ", " under ", " at ", " made ", " from ", " for "]: # "dog on a skateboard"
		if name.find(word) > 0:
			return plural(name.get_slice(word, 0)) + name.substr(name.find(word))
	if _way(name) != "c":
		return the(name) if _way(name) == "t" else name
	const ODD := {"mouse": "mice", "goose": "geese", "foot": "feet", "tooth": "teeth", "ox": "oxen", "man": "men", "woman": "women", "child": "children", "leaf": "leaves", "wolf": "wolves", "loaf": "loaves", "shelf": "shelves", "knife": "knives", "calf": "calves", "fish": "fish", "sheep": "sheep", "deer": "deer", "moose": "moose", "shrimp": "shrimp", "salmon": "salmon", "trout": "trout", "tuna": "tuna", "squid": "squid", "bison": "bison", "aircraft": "aircraft", "spacecraft": "spacecraft", "series": "series", "species": "species", "cactus": "cactuses", "volcano": "volcanoes", "tomato": "tomatoes", "potato": "potatoes", "hero": "heroes", "tornado": "tornadoes", "mosquito": "mosquitoes", "mango": "mangoes", "torpedo": "torpedoes", "wife": "wives", "life": "lives", "half": "halves", "elf": "elves", "thief": "thieves", "scarf": "scarves", "dwarf": "dwarves", "person": "people"}
	for end: String in ODD:
		if name == end or name.ends_with(" " + end) or (end.length() > 4 and name.ends_with(end)) or (end == "fish" and name.ends_with("fish")):
			return name.left(-end.length()) + ODD[end]
	if name.ends_with("y") and name.length() > 1 and not name[-2] in "aeiou":
		return name.left(-1) + "ies"
	for end: String in ["s", "x", "z", "ch", "sh"]:
		if name.ends_with(end):
			return name + "es"
	return name + "s"
