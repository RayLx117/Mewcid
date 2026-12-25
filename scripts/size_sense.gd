class_name SizeSense
extends RefCounted
## How big such a thing really is. A lighthouse is as high as ten houses, a teapot fits into two paws, and somebody who builds one has
## to know that: made small, a lighthouse loses its windows, its railing and everything else that makes it one.
##
## Where that comes from, one after the other: what they read about it ("typically 20 to 40 metres tall"), the encyclopedia, a
## question to the search engine, the small model on this computer, and last, what such things mostly are. What came out stays with the card
## (Cards.scraps_of(name).big), as {"m": metres, "way": "high" or "long", "from": "read", "asked", "thought" or "kind"}.
##
## What is done with it: cube_of (small things have small cubes, so nothing gets lost), is_big (then the raccoon builds it out of
## thousands of blocks, see real_thing.gd).

const BIG := 3.4                   # metres here. What's bigger than that doesn't come out of two paws
const LEAST := 0.6                 # nobody would find a ring
const TRUE_UP_TO := 24.0           # what's bigger gets a bit less big than it is, or it would hide the sky
const HIGHEST := 44.0
const WIDEST := 22.0
const UNIT := {"mm": 0.001, "cm": 0.01, "m": 1.0, "km": 1000.0, "in": 0.0254, "ft": 0.3048, "yd": 0.9144}
const NUMBER := "(\\d{1,3}(?:,\\d{3})+(?:\\.\\d+)?|\\d+(?:\\.\\d+)?)"
const HIGH := "tall|tallest|high|height|stands?|standing|upright|towers?|rises?"
const LONG := "long|length|wide|width|across|diameter|wingspan|wing span|lengths"
const OTHER := "deep|depth|thick\\w*|above|altitude|elevation|away|apart|distance|per|speed|range|visible|seen|focal|dive\\w*|jump\\w*|leap\\w*|fl(?:y|ies|ew)|run\\w*|swim\\w*|depths?|from the|radius|sea level|deck|draft|beam|resolution|wavelength|caliber|calibre|gauge|walls?|every|tail|tongue|eggs?|legs?|horns?|trunk|teeth|tusks?|ears?|blades?|base"
## The last way, when nobody knows: what such things mostly are. [words for the kind, metres, which way]. The first that fits.
const KINDS := [
	["toy|miniature|figurine|doll|action figure|rubber duck", 0.2, "high"], ["skyscraper", 150.0, "high"], ["lighthouse|tower|cathedral|monument|obelisk|minaret|windmill|chimney|crane|rocket|launch vehicle|wind turbine", 28.0, "high"],
	["castle|palace|temple|church|mosque|stadium|fortress|building|bridge|house|mill|barn|pyramid|structure", 12.0, "high"],
	["ship|ocean liner|submarine|ferry|warship", 60.0, "long"], ["airliner|airplane|aeroplane|aircraft|airship|locomotive|train", 18.0, "long"], ["boat|yacht|bus|truck|lorry|tank|helicopter|tractor|tram", 8.0, "long"],
	["motorcycle|motorbike|bicycle|scooter", 2.0, "long"], ["car|automobile|van|vehicle|carriage|wagon", 4.4, "long"],
	["whale", 14.0, "long"], ["dinosaur", 8.0, "long"], ["dragon", 9.0, "long"], ["elephant", 3.2, "high"], ["giraffe", 5.0, "high"], ["shark|crocodile|alligator", 3.6, "long"], ["horse|cow|bull|bear|camel|moose|bison", 1.8, "high"],
	["insect|beetle|butterfly|ant|bee|spider|snail", 0.04, "long"], ["palm|tree|conifer", 14.0, "high"], ["cactus|shrub|bush", 2.0, "high"], ["flower|mushroom|fungus|herb|succulent|houseplant", 0.35, "high"],
	["bird|parrot|owl|duck|penguin|rabbit|cat|lizard|frog|turtle|fish|rodent|reptile|amphibian", 0.5, "long"], ["dog|fox|wolf|goat|sheep|pig|monkey|big cat|lion|tiger", 1.2, "long"],
	["piano|bed|sofa|couch|wardrobe|cupboard", 1.7, "long"], ["chair|table|desk|armchair|stool|bench|stove|refrigerator|washing machine|drum kit", 1.0, "high"],
	["knight|samurai|warrior|wizard|robot|person|human|soldier|statue|skeleton|astronaut", 1.8, "high"], ["guitar|cello|violin|harp|instrument|accordion|trumpet|saxophone", 0.95, "long"],
	["ring|coin|button|thimble|acorn|marble|dice", 0.03, "long"], ["cup|mug|glass|egg|cupcake|cookie|taco|sandwich|mouse|chess piece|candle", 0.1, "high"], ["phone booth|telephone booth|telephone box|vending machine|grandfather clock|door", 2.3, "high"],
	["fruit|vegetable|bread|cake|dish|food|dessert|bottle|gramophone|phonograph|typewriter|sewing machine|lantern|vase|basket|teapot|bowl|toy|tool|lamp|clock|telephone|camera|radio|helmet|hat|shoe|boot|book|device|gadget", 0.28, "high"], ["animal|mammal|creature", 1.2, "long"],
]

static var _rough := {}            # name -> what it would guess
static var _asking := {}           # name -> those who wait for the same answer


# --- What is known -------------------------------------------------------------------------------

## {"m", "way", "from"}, or {}.
static func of(name: String) -> Dictionary:
	var big: Dictionary = Cards.scraps_of(name).get("big", {})
	if not big.is_empty():
		return big
	var v: Dictionary = Cards.of(name).get("vision", {}) if Cards.of(name).get("vision") is Dictionary else {}
	if v.get("how", "") != Vision.YOURS and v.get("base", "") != "" and v.base != name: # a tiny teapot is even smaller
		var its: Dictionary = Cards.scraps_of(v.base).get("big", {})
		if not its.is_empty():
			return {"m": its.m * {"giant": 2.0, "tiny": 0.4, "tower": 1.5}.get(v.how, 1.0), "way": its.way, "from": its.from}
	return {}


static func keep(name: String, size: Dictionary) -> void:
	if size.is_empty() or name == "" or RANK.find(of(name).get("from", "kind")) > RANK.find(size.from):
		return
	var s := Cards.scraps_of(name).duplicate()
	s.big = size
	Cards.keep_scraps(name, s)

const RANK := ["kind", "thought", "asked", "read"]


static func is_sound(s: Variant) -> bool:
	return s is Dictionary and s.get("m") is float and s.m > 0.0005 and s.m < 5000.0 and s.get("way") in ["high", "long"] and s.get("from") in RANK


## "about 30 metres tall"
static func told(size: Dictionary) -> String:
	var m: float = size.m
	var words := "%d meters" % roundi(m) if m >= 9.5 else (("%.1f meters" % m).replace(".0 ", " ") if m >= 1.0 else ("%d centimeters" % maxi(roundi(m * 100.0), 1) if m >= 0.01 else "%d millimeters" % maxi(roundi(m * 1000.0), 1)))
	return "about %s %s" % ["1 meter" if words == "1 meters" else words, "tall" if size.way == "high" else "long"]


# --- What it is here -------------------------------------------------------------------------------

## How long something is here that is that long out there: small things a bit bigger, very big ones a bit less big, and the rest just so.
static func here(metres: float) -> float:
	if metres < 1.2:
		return LEAST + (1.2 - LEAST) * pow(metres / 1.2, 0.7)
	return metres if metres < TRUE_UP_TO else TRUE_UP_TO * pow(metres / TRUE_UP_TO, 0.35)


## box: its shape, in any unit. How many metres one of those is, here.
static func step(size: Dictionary, box: Vector3) -> float:
	var known := box.y if size.way == "high" else maxf(box.x, box.z)
	if size.way == "long" and box.y > known * 1.6: # it stands up in this one
		known = box.y
	var most := maxf(box.y, maxf(box.x, box.z))
	return here(size.m / maxf(known, 0.001) * most) / most


static func is_big(name: String, shape := Vector3.ZERO) -> bool:
	var size := of(name)
	return not size.is_empty() and (here(size.m) if shape == Vector3.ZERO else step(size, shape) * maxf(shape.y, maxf(shape.x, shape.z))) > BIG


## How big the cubes are out of which somebody makes one with their paws. What would be too big gets a model that's as big as it can be.
static func cube_of(name: String, shape: Vector3i) -> float:
	var size := of(name)
	if size.is_empty(): # nobody looked it up yet, so it goes by what such things mostly are
		if not _rough.has(name):
			_rough[name] = by_kind(name, Cards.fact_of(name))
		size = _rough[name]
	return clampf(snappedf(step(size, Vector3(shape)), 0.002), 0.02, 0.12) if not size.is_empty() and not is_big(name, Vector3(shape)) else Design.CUBE


# --- Reading it --------------------------------------------------------------------------------------

## What a text says about how big it is. {} if it doesn't.
static func read(text: String, name: String) -> Dictionary:
	var word := ""
	for w in name.to_lower().split(" ", false):
		word = w if w.length() >= word.length() else word # the last long one, that's the thing itself
	word = word.trim_suffix("s") if word.length() > 4 else word
	var found := {"high": [], "long": []}
	var r := Pastime._match("(?i)(?<![\\d.,/$£€-])%s(?:\\s*(?:-|–|—|to|and|or)\\s*%s)?[\\s-]*(mm|millimet(?:re|er)s?|cm|centimet(?:re|er)s?|km|kilomet(?:re|er)s?|m|met(?:re|er)s?|in(?=[ .)](?:tall|long|high|wide|in (?:height|length))|\\))|inch(?:es)?|ft|feet|foot|yd|yards?|[\"″](?= ?(?:tall|long|high|wide)))(?![a-z²³2/])" % [NUMBER, NUMBER])
	for line in _lines(text):
		var hits := r.search_all(line)
		if hits.is_empty():
			continue
		var low := line.to_lower()
		var about := 1.0 if low.contains(word) else (0.6 if Pastime._match("^(?:it|they|its|their|these|those|most|some|adults?|males?|females?|the average|average|typical)\\b").search(low) else 0.25)
		if Pastime._match("\\b(?:average|typical\\w*|usual\\w*|normal\\w*|generally|most|commonly|standard|adults?|full[- ]grown|grow(?:s|n)? (?:to|up to)|often)\\b").search(low):
			about *= 3.0
		if Pastime._match("\\b(?:record|tallest|largest|longest|biggest|smallest|shortest|world's|oldest|ever|newborn|baby|babies|calf|calves|young|juveniles?|hatchlings?|miniature|model|replica|dwarf)\\b").search(low):
			about *= 0.3
		for hit in hits:
			var unit := hit.get_string(3).to_lower()
			var by: float = UNIT[_unit(unit)]
			var a := hit.get_string(1).replace(",", "").to_float() * by
			var b := hit.get_string(2).replace(",", "").to_float() * by
			var m := sqrt(a * b) if a > 0.0 and b > a and b < a * 60.0 else maxf(a, b)
			if m < 0.0008 or m > 2000.0:
				continue
			# The word that says which way it was measured: right behind it, or before it
			var behind := low.substr(hit.get_end(), 34).get_slice(";", 0)
			var before := low.substr(maxi(hit.get_start() - 42, 0), mini(42, hit.get_start()))
			var way := ""
			var next := Pastime._match("\\b(?:(%s)|(%s)|(%s))\\b" % [HIGH, LONG, OTHER]).search(behind)
			if next and next.get_start() < 26:
				way = "high" if next.get_string(1) != "" else ("long" if next.get_string(2) != "" else "no")
			if way == "" or way == "no" and next.get_start() > 6:
				var all := Pastime._match("\\b(?:(%s)|(%s)|(%s))\\b" % [HIGH, LONG, OTHER]).search_all(before)
				if not all.is_empty():
					way = "high" if all[-1].get_string(1) != "" else ("long" if all[-1].get_string(2) != "" else "no")
				elif way == "" and Pastime._match("\\b(?:size|sizes|grow\\w*|reach\\w*|measur\\w*|big|large)\\b").search(before):
					way = "long"
			if way in ["high", "long"]:
				found[way].append([m, about])
	var best := {}
	var most := 0.5
	for way: String in found:
		var sum := 0.0
		for f: Array in found[way]:
			sum += f[1]
		if sum > most:
			most = sum
			best = {"m": _middle(found[way], sum), "way": way, "from": "read"}
	return best


## The one in the middle, where the ones that count more take more room.
static func _middle(all: Array, sum: float) -> float:
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var so_far := 0.0
	for f: Array in all:
		so_far += f[1]
		if so_far >= sum * 0.5:
			return snappedf(f[0], 0.001)
	return snappedf(all[-1][0], 0.001)


static func _unit(u: String) -> String:
	if u.begins_with("mm") or u.begins_with("milli"):
		return "mm"
	if u.begins_with("cm") or u.begins_with("centi"):
		return "cm"
	if u.begins_with("km") or u.begins_with("kilo"):
		return "km"
	if u.begins_with("m"):
		return "m"
	if u.begins_with("f"):
		return "ft"
	return "yd" if u.begins_with("y") else "in"


static func _lines(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for part in text.left(40000).split("\n", false):
		var from := 0
		for hit in Pastime._match("[.!?]\\s+(?=[A-Z\\[(])").search_all(part):
			out.append(part.substr(from, hit.get_end() - from))
			from = hit.get_end()
		out.append(part.substr(from))
	return out


## What such things mostly are. The word itself counts more than what somebody said about it.
static func by_kind(name: String, what := "") -> Dictionary:
	for words: String in [name.to_lower(), what.to_lower().left(90)]:
		for row: Array in KINDS:
			if words != "" and Pastime._match("(?i)\\b(?:%s)s?\\b" % row[0]).search(words):
				return {"m": row[1], "way": row[2], "from": "kind"}
	return {}


# --- Finding out ----------------------------------------------------------------------------------------

static func question(name: String) -> String:
	return "how big is a real %s in meters" % name.to_lower().replace(",", " ")


## Something one could stand next to. what: what it is, as far as somebody knows.
static func is_a_thing(name: String, what := "") -> bool:
	if Surfing.is_an_address(name) or name.split(" ", false).size() > 5 or Pastime._match("(?i)^(?:how|why|what|when|where|who|which)\\b|\\b(?:videos?|tutorials?|songs?|recipes?|music|history of|theory)\\b").search(name):
		return false
	return Pastime._match("(?i)\\b(?:holidays?|festivals?|celebrations?|skills?|sports?|games?|events?|genres?|songs?|albums?|films?|movies?|series|theor(?:y|ies)|concepts?|activit(?:y|ies)|processe?s?|languages?|religions?|eras?|periods?|battles?|wars?|emotions?|feelings?|colou?rs?|techniques?|professions?|phenomen(?:on|a)|diseases?|websites?|web ?pages?|platforms?|software|apps?|search engines?|compan(?:y|ies)|brands?|channels?|newspapers?|magazines?|encyclop(?:a?edia)s?|organi[sz]ations?|teams?|bands?|singers?|actors?|actress(?:es)?|writers?|politicians?|memes?|words?|names?|days?|months?|years?)\\b").search(what.get_slice(".", 0).left(90)) == null


## done gets it, or {} if nobody has an idea. text: what was read about it already.
static func find_out(world: World, name: String, what: String, text: String, done: Callable) -> void:
	var known := of(name)
	if known.get("from", "kind") != "kind":
		done.call(known)
		return
	var says := read(text, name)
	if not says.is_empty():
		keep(name, says)
		done.call(says)
		return
	if not is_a_thing(name, what if what != "" else Cards.fact_of(name)): # nobody can put a ruler to christmas
		done.call({})
		return
	if _asking.has(name):
		_asking[name].append(done)
		return
	_asking[name] = [done]
	var form := {"type": "object", "additionalProperties": false, "required": ["measure", "meters"], "properties": {"measure": {"enum": ["high", "long"]}, "meters": {"type": "number", "minimum": 0.002, "maximum": 900}}}
	world.services.ask("article", name, func(got: Dictionary) -> void:
		var stands := read(str(got.get("text", "")), name)
		if not stands.is_empty():
			_knows(name, stands)
			return
		world.ask_web.look_up(question(name), func(answer: String) -> void:
			var a := read(answer, name)
			if not a.is_empty():
				a.from = "asked"
				_knows(name, a)
				return
			world.brain.ask("You know how big things are in real life. Answer only with the form.", "How big is a normal %s%s? Its height or its length in meters." % [name, " (%s)" % what.left(90) if what != "" else ""], form,
				func(says: Dictionary) -> void: _knows(name, _if_likely(says, by_kind(name, what))))))


## A small model says strange things now and then. What's far off from what such things mostly are isn't taken.
static func _if_likely(says: Dictionary, kind: Dictionary) -> Dictionary:
	var m: float = float(says.meters) if says.get("meters") is float or says.get("meters") is int else 0.0
	if m > 0.001 and says.get("measure") in ["high", "long"] and (kind.is_empty() or absf(log(m / kind.m)) < log(9.0)):
		return {"m": snappedf(m, 0.001), "way": says.measure, "from": "thought"}
	return kind


static func _knows(name: String, size: Dictionary) -> void:
	keep(name, size)
	var all: Array = _asking.get(name, [])
	_asking.erase(name)
	for done: Callable in all:
		if done.is_valid():
			done.call(size)
