class_name Study
extends RefCounted
## He looks at a building somebody else made and takes it apart in his head: not "a Colosseum", but "it goes round, it's hollow, eighty arches
## around, three times on top of each other". Out of a description or a picture comes a list of masses, and raised.gd puts any such list
## together so that it holds and lines up. There is no building in here, only what words and outlines mean.
##
## A study: {"of", "parts": [mass, ...] (the first is the body), "colors": [main, second, trim, accent] or [], "saw": [in his own words, ...]}
## A mass, all sizes in real metres, 0 is "nobody said":
##   "is": the word for it, "n": corners (0 round), "w","d","h", "levels", "taper": how wide its top is, "bow": 1 bulges like a dome, -1 curves in,
##   "ridge": how long the line is it closes to, "step": built in steps, "hollow": how much of the middle is open, "seats": steps inside,
##   "bays": how often it repeats around, "hole": [wide, high, arch 0..1] shares of a bay, "from": first level with holes, "piers": half columns 0..1,
##   "free": stands on columns, "net": lattice, "teeth": battlements, "flare": eaves, "lean": degrees, "twist": turns on the way up,
##   "on": number of the mass it belongs to, "at": see PLACES, "count", "tint": color or ""

const PLACES := ["top", "corners", "ends", "front", "sides", "around", "under", "middle", "between"]
const NUMBERS := {"one": 1, "single": 1, "two": 2, "twin": 2, "pair": 2, "both": 2, "double": 2, "three": 3, "triple": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13,
	"fourteen": 14, "fifteen": 15, "sixteen": 16, "eighteen": 18, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "eighty": 80, "hundred": 100}
const RANGES := {"n": [0, 12], "w": [0.0, 3000.0], "d": [0.0, 3000.0], "h": [0.0, 1000.0], "levels": [1, 40], "taper": [0.0, 1.8], "bow": [-1.0, 1.4], "ridge": [0.0, 1.0], "step": [0.0, 1.0], "hollow": [0.0, 0.85], "seats": [0.0, 1.0],
	"bays": [0, 200], "from": [0, 20], "piers": [0.0, 1.0], "free": [0.0, 1.0], "net": [0.0, 1.0], "teeth": [0.0, 1.0], "flare": [0.0, 1.0], "lean": [0.0, 20.0], "twist": [-2.0, 2.0], "on": [-1, 20], "count": [1, 24]}
const MOST := 14

## What a word for a part of a building says about its shape. The size and everything else it gets from what stands around it.
const NOUNS := [
	["domes?|cupolas?", "dome", {"n": 0, "taper": 0.0, "bow": 1.0, "at": "top"}],
	["minarets?|turrets?|pinnacles?", "turret", {"n": 0, "taper": 0.8, "at": "corners"}],
	["spires?|steeples?|needles?", "spire", {"n": 4, "taper": 0.0, "bow": -0.4, "at": "top"}],
	["(?:bell |clock |corner |main |central |stone |church |water )?towers?|belfry|campanile|keep|donjon", "tower", {"n": 4, "taper": 0.92, "at": "corners"}],
	["lantern|cella", "lantern", {"n": 0, "at": "top", "hole": [0.5, 0.7, 0.5]}],
	["porticos?|porticoes|porch|pronaos", "porch", {"n": 4, "free": 1.0, "at": "front"}],
	["pediments?|gables?", "gable", {"n": 4, "taper": 0.0, "ridge": 1.0, "at": "top"}],
	["(?:roof|roofs|rooftop)", "roof", {"n": -1, "taper": 0.0, "at": "top", "flare": 0.5}],
	["legs?|pylons?|piers|pillars supporting", "leg", {"n": 4, "taper": 0.6, "at": "corners"}],
	["wings?|aisles?|transepts?", "wing", {"n": 4, "at": "sides"}],
	["platforms?|plinth|podium|pedestal|terrace base|base platform|stylobate", "platform", {"n": -1, "at": "under"}],
	["stairways?|staircases?|stairs|flights? of steps", "stairs", {"n": 4, "at": "sides"}],
	["walkways?|spans?|skybridges?|footbridges?", "span", {"n": 4, "at": "between"}],
	["cones?", "cone", {"n": 0, "taper": 0.0, "at": "top"}],
]
const BODY := "(?i)\\b(?:building|structure|monument|temple|church|cathedral|mosque|palace|mausoleum|tomb|castle|amphitheat(?:re|er)|theat(?:re|er)|stadium|arena|museum|bridge|tower|lighthouse|pyramid|hall|library|house|fortress|fort|villa|pavilion|pagoda|shrine|skyscraper|rotunda|façade|facade|exterior|outer wall|it)\\b"
const SHAPES := [["ellip\\w+|oval", 0, 0.82], ["circular|round|cylindrical|cylinder|drum|rotunda|spherical|ring-shaped", 0, 1.0], ["octagon\\w*|eight-sided", 8, 1.0], ["hexagon\\w*|six-sided", 6, 1.0], ["pentagon\\w*|five-sided", 5, 1.0],
	["triangular (?:plan|base|floor|building|footprint)|three-sided", 3, 1.0], ["square", 4, 1.0], ["rectang\\w+|oblong", 4, 0.62]]
const MATTERS := {"travertine": "d9cbb0", "limestone": "d8cdb4", "sandstone": "cfa878", "marble": "ece8df", "granite": "a8a29c", "basalt": "5c5a5c", "brick": "a8604a", "bricks": "a8604a", "concrete": "b8b4ac", "stone": "b4ac9e", "stucco": "e4dccb", "plaster": "ece6da",
	"iron": "7a5f4c", "steel": "8f98a2", "copper": "6fae96", "bronze": "8f7048", "gold": "dcb455", "golden": "dcb455", "gilded": "dcb455", "glass": "8fb4c4", "wood": "8c6242", "wooden": "8c6242", "timber": "8c6242", "adobe": "c08a5e", "tuff": "a08e74", "slate": "55606c",
	"terracotta": "c06c48", "lead": "7c8288", "ice": "cfe6f2", "snow": "f2f6fa", "bamboo": "b8a45a", "thatch": "b89a5c", "thatched": "b89a5c", "ivory": "f0ead8", "jade": "5ea888"}
const TINTS := {"white": "ecebe6", "red": "b0483e", "blue": "4f78b0", "green": "5e9468", "yellow": "dcbc55", "black": "2e2e34", "grey": "8e9094", "gray": "8e9094", "pink": "d497a8", "orange": "d08046", "brown": "80583e", "purple": "7c5fa0", "turquoise": "52aaa8", "cream": "ebdfc6", "silver": "b0b6be", "beige": "d6c6a6"}
const UNITS := "(?:metres?|meters?|m|feet|foot|ft|storeys)"


static func mass(more := {}) -> Dictionary:
	return {"is": "body", "n": 4, "w": 0.0, "d": 0.0, "h": 0.0, "levels": 1, "taper": 1.0, "bow": 0.0, "ridge": 0.0, "step": 0.0, "hollow": 0.0, "seats": 0.0, "bays": 0, "hole": [], "from": 0, "piers": 0.0, "free": 0.0, "net": 0.0, "teeth": 0.0,
		"flare": 0.0, "lean": 0.0, "twist": 0.0, "on": 0, "at": "middle", "count": 1, "tint": ""}.merged(more, true)


static func _is(pattern: String, text: String) -> bool:
	return Pastime._match("(?i)\\b(?:" + pattern + ")\\b").search(text) != null


# --- Reading ------------------------------------------------------------------------------------------------------

## Out of what a page says. {} if it isn't about how something is built, or says too little of it.
static func read(text: String, title: String) -> Dictionary:
	var name := Gate.cut(title.get_slice(" - ", 0).get_slice(" (", 0).get_slice(" | ", 0).get_slice(", ", 0).strip_edges(), 40)
	var body := mass({"on": -1, "n": -1})
	var parts: Array = [body]
	var saw := []
	var facts := 0
	var is_tower := _is("tower|lighthouse|campanile|minaret|obelisk|skyscraper|pagoda", name)
	var before: Dictionary = body
	for line: String in _sentences(text.left(9000)):
		var said := line.to_lower()
		# Whom is this about? A part of it if one is named, otherwise the whole thing.
		var cuts := _clauses(said)
		var here: Dictionary = body
		for i in cuts.size():
			var clause: String = cuts[i]
			var found := _part_in(clause, is_tower)
			if _is("this|these|their|its|they|each|which|them", clause.left(24)) and found.is_empty() and i == 0 and _is("they|these|their|each", clause.left(24)):
				here = before
			elif not found.is_empty():
				here = _one_more(parts, found, clause)
				if here.is_empty():
					here = body
					continue
				facts += int(here.get("new", 0))
				if here.get("new", 0) == 1:
					saw.append(_called(here))
				here.erase("new")
			elif Pastime._match(BODY).search(clause) and i == 0:
				here = body
			facts += _shape(clause, here, here == body, saw)
			facts += _sizes(clause, here, body)
			facts += _rhythm(clause, here, body, parts, saw)
			_matter(clause, here, body)
			before = here
	if parts.size() > MOST:
		parts.resize(MOST)
	if facts < 3:
		return {}
	var out := {"of": name if name != "" else "that building", "parts": parts, "colors": [], "saw": saw}
	_settle(out)
	return out if is_sound(out) else {}


static func _sentences(text: String) -> Array:
	var plain := RegEx.create_from_string("\\[[^\\]]*\\]").sub(text, "", true)
	plain = RegEx.create_from_string("(\\d),(\\d{3})").sub(plain, "$1$2", true)
	plain = RegEx.create_from_string("\\s+").sub(plain, " ", true)
	plain = plain.replace("approximately ", "").replace("about ", "").replace("nearly ", "").replace("around ", "around ").replace("roughly ", "").replace("some ", "")
	var out := []
	for s in RegEx.create_from_string("[^.!?\\n]+(?:\\.\\d[^.!?\\n]*)*").search_all(plain):
		if s.get_string().length() > 12:
			out.append(s.get_string().strip_edges())
	return out.slice(0, 80)


## Where another part of it may begin. Commas inside of numbers and sizes stay.
static func _clauses(said: String) -> Array:
	var cut := RegEx.create_from_string("(?:[,;:]\\s+(?!\\d)|\\s+(?=(?:with|topped by|topped with|crowned by|crowned with|surmounted by|surrounded by|flanked by|supported by|supporting|resting on|rests on|stands on|standing on|joined by|connected by|linked by|and (?:a|an|the|four|two|three|six|eight|its|by))\\b))").sub(said, "\n", true)
	return Array(cut.split("\n", false)).filter(func(c: String) -> bool: return c.strip_edges().length() > 2)


## Which part of a building is this clause about? [what, the word that was said, defaults, how many] or [].
static func _part_in(clause: String, is_tower: bool) -> Array:
	var best := []
	var first := 1 << 20
	for row: Array in NOUNS:
		var hit := Pastime._match("(?i)\\b(?:" + row[0] + ")\\b").search(clause)
		if hit == null or hit.get_start() >= first:
			continue
		if row[1] == "tower" and is_tower and not _is("towers|bell tower|small|corner|two|four", clause):
			continue
		if row[1] in ["leg", "span"] and _is("arch(?:es)? (?:span|between)|life ?span", clause):
			continue
		if row[1] == "roof" and _is("no roof|roofless|without a roof|open roof|roof(?:s)? (?:was|were) (?:lost|destroyed)", clause):
			continue
		first = hit.get_start()
		best = [row[1], hit.get_string().to_lower(), row[2], _count_before(clause, hit.get_start()), clause.substr(maxi(first - 40, 0), mini(first, 40))]
	return best


static func _count_before(clause: String, at: int) -> int:
	var words := clause.left(at).split(" ", false)
	for i in range(words.size() - 1, maxi(words.size() - 5, -1), -1):
		var w := words[i].trim_suffix(",")
		if w.is_valid_int() and int(w) < 400:
			return int(w)
		if NUMBERS.has(w):
			return NUMBERS[w]
		if w in ["a", "an", "the", "of", "by"] and i < words.size() - 2:
			break
	return 0


## The same part again, or a new one: "a large dome", then "four smaller domes". {} if there's no room for more.
static func _one_more(parts: Array, found: Array, clause: String) -> Dictionary:
	var size := 0.5 if _is("small(?:er)?|minor|little|lesser", found[4]) else (1.0 if not _is("large(?:st)?|great|huge|main|central|big(?:gest)?|massive|giant", found[4]) else 1.5)
	var plural: bool = found[1].ends_with("s") and not found[1] in ["stairs"] or found[3] > 1
	for p: Dictionary in parts:
		if p["is"] == found[0] and (absf(p.get("big", 1.0) - size) < 0.4 or found[3] == 0) and (found[3] == 0 or found[3] == p.count or p.count == 1 and p.get("vague", false)):
			if found[3] > 1:
				p.count = found[3]
				p.erase("vague")
			return p
	if parts.size() >= MOST:
		return {}
	var p := mass(found[2])
	p["is"] = found[0]
	p.big = size
	p.count = clampi(found[3], 1, 24) if found[3] > 0 else (4 if plural and p.at == "corners" else (2 if plural and p.at in ["sides", "ends"] else 1))
	if plural and found[3] == 0:
		p.vague = true
	if found[0] == "tower" and p.count == 1:
		p.at = "top" if _is("central|on top|above|over|crossing|topped|crowned|surmounted", clause) else "front"
	elif p.count == 2 and p.at == "corners":
		p.at = "ends"
	elif found[0] == "dome" and p.count > 1:
		p.at = "around"
	if _is("(?:at|on|in|marking|mark) (?:each|the|its|all|every)?(?: of the| four)* ?corners?", clause):
		p.at = "corners"
		p.count = maxi(p.count, 4) if p.count != 1 or plural else 4
	elif _is("either side|both sides|flanked by|flanking|each side", clause) and p.count < 3:
		p.at = "sides"
		p.count = 2
	elif _is("in front|front|entrance|west(?:ern)? (?:end|front)|facade", clause) and not p.at in ["top", "under"] and p.count < 3:
		p.at = "front" if p.count == 1 else "ends"
	p.new = 1
	parts.append(p)
	return p


# --- What the words around it say ---------------------------------------------------------------------------------

static func _shape(clause: String, p: Dictionary, is_body: bool, saw: Array) -> int:
	var out := 0
	for row: Array in SHAPES:
		if _is(row[0], clause):
			if row[1] == 4 and row[2] == 1.0 and _is("square (?:met|feet|foot|ft|kilo|mile|m\\b)", clause):
				continue
			if is_body and p.has("sure") or _is("(?:%s) (?:arch\\w*|window|windows|opening|openings|column|columns|room|rooms|tiles?|stones?)" % row[0], clause):
				continue
			p.n = row[1]
			if row[2] < 1.0:
				p.long = row[2]
			if is_body:
				p.sure = true
				saw.append({0: "it goes round" if row[2] == 1.0 else "it goes round, but longer than wide", 4: "it has four corners", 3: "it has three corners"}.get(row[1], "it has %d corners" % row[1]))
			out += 1
			break
	for row: Array in [
			["taper\\w*|narrow(?:s|ing)|slop(?:es|ing) inwards?|decreas\\w+ in (?:size|width)|smaller (?:towards|toward|as|at) (?:the )?top", {"taper": 0.55}, "it gets thinner on its way up"],
			["wider (?:at|toward\\w*) (?:the |its )?top|widen\\w*|broader at the top|inverted", {"taper": 1.32}, "it's wider at the top than at the bottom"],
			["pyramid(?:al)?|four triangular (?:faces|sides)", {"taper": 0.0}, "all of it goes to one point"],
			["conical|cone-shaped", {"n": 0, "taper": 0.0}, "it's a cone"], ["onion(?:-shaped)?|bulbous", {"bow": 1.35}, "it bulges before it closes"],
			["hemispher\\w+|domed|vaulted", {"bow": 1.0}, ""], ["curv\\w+ inwards?|concave|flar(?:ed|ing) (?:base|legs)|curved (?:legs|piers|pillars)|sweep\\w*", {"bow": -0.7}, "it bends inwards"],
			["stepped|step pyramid|series of (?:square )?terraces|receding|set back|setbacks?|tiered|ziggurat|(?:rows? of|corbelled|corbeled) steps", {"step": 1.0}, "it goes up in steps"],
			["spiral\\w*|helical|twist\\w*", {"twist": 0.25}, "it turns on its way up"],
			["lattice\\w*|truss\\w*|(?:open|iron|steel) (?:framework|frame|girders)|open-?work", {"net": 1.0}, "one can see through it, it's all struts"],
			["battlements?|crenel\\w+|crenell\\w+|merlons?", {"teeth": 1.0}, "its edge has teeth"],
			["seat(?:s|ing)|spectators|grandstands?|cavea", {"seats": 1.0, "hollow": 0.5}, "people sat inside, all around"],
			["open[- ]air|courtyard|atrium|arena|open to the sky|cloister|no roof|roofless|hollow|oculus", {"hollow": 0.42}, "its middle is empty"],
			["(?:upturned|curved|curving|overhanging|deep|flared) eaves|eaves", {"flare": 1.0}, "its roofs stick out"]]:
		if not _is(row[0], clause):
			continue
		var fits: Dictionary = row[1]
		if fits.has("hollow") and not is_body and p["is"] != "body": # it's about the whole thing, wherever it's said
			continue
		if fits.has("hollow") and _is("oculus", clause):
			fits = {"eye": 1.0}
		if fits.get("bow", 0.0) > 0.0 and is_body or fits.has("flare") and not p["is"] in ["roof", "body"] or fits.has("teeth") and p["is"] in ["roof", "dome"]:
			continue
		if fits.get("taper", 1.0) == 0.0 and is_body and not _is("pyramid|cone", clause):
			continue
		if fits.has("taper") and fits.taper > 0.0 and p.taper == 0.0:
			continue
		p.merge(fits, true)
		if row[2] != "" and not saw.has(row[2]):
			saw.append(row[2])
		out += 1
	var leans := Pastime._match("(?i)(?:lean|tilt|inclin)\\w*[^.]{0,60}?(\\d+(?:\\.\\d+)?)\\s?(?:degrees?|°)").search(clause)
	if leans:
		p.lean = clampf(float(leans.get_string(1)), 0.0, 14.0)
		saw.append("it leans")
		out += 1
	elif _is("lean(?:s|ing)?|tilt(?:s|ed|ing)?", clause) and p.lean == 0.0:
		p.lean = 4.0
		saw.append("it leans")
		out += 1
	return out


## Numbers with a unit, and which way they go.
static func _sizes(clause: String, p: Dictionary, body: Dictionary) -> int:
	var out := 0
	var c := RegEx.create_from_string("\\([^)]*\\)").sub(clause, "", true) # the same in feet
	var by := Pastime._match("(\\d+(?:\\.\\d+)?)\\s*(%s)?\\s*(?:by|x|×)\\s*(\\d+(?:\\.\\d+)?)\\s*(%s)\\b" % [UNITS, UNITS]).search(c)
	if by:
		var unit := by.get_string(4)
		p.w = maxf(_metres(by.get_string(1), unit), _metres(by.get_string(3), unit))
		p.d = minf(_metres(by.get_string(1), unit), _metres(by.get_string(3), unit))
		return 1
	for hit in Pastime._match("(\\d+(?:\\.\\d+)?)[\\s-]*(%s)\\b" % UNITS).search_all(c):
		if hit.get_string(2) == "storeys":
			continue
		var m := _metres(hit.get_string(1), hit.get_string(2))
		if m <= 0.0 or m > 2500.0:
			continue
		var after := c.substr(hit.get_end(), 26)
		var ahead := c.substr(maxi(hit.get_start() - 26, 0), mini(hit.get_start(), 26))
		var way := ""
		if _is("^[\\s-]*(?:in )?(?:high|tall|height|above)", after):
			way = "h"
		elif _is("^[\\s-]*(?:in )?(?:long|length)", after):
			way = "w"
		elif _is("^[\\s-]*(?:in )?(?:wide|width|broad|deep)", after):
			way = "d"
		elif _is("^[\\s-]*(?:in )?(?:diameter|across|on each side|each side|per side|square|on a side)", after):
			way = "both"
		elif _is("(?:height|high|tall|rises?|rising|stands?|reach\\w*)(?: \\w+){0,3}\\s*$", ahead):
			way = "h"
		elif _is("(?:length|long)(?: \\w+){0,2}\\s*$", ahead):
			way = "w"
		elif _is("(?:width|wide)(?: \\w+){0,2}\\s*$", ahead):
			way = "d"
		elif _is("(?:diameter|side|sides|across|base)(?: \\w+){0,3}\\s*$", ahead):
			way = "both"
		if way == "":
			continue
		var to: Dictionary = p
		if way == "h" and p["is"] == "body" or p != body and m > maxf(body.h, 12.0) * 6.0:
			to = body
		if way == "both":
			if to.w > 0.0 and to == body:
				continue
			to.w = m
			to.d = m
		elif to[way] == 0.0 or way == "h" and to == body and m > to.h and _is("total|overall|tip|entire|whole", clause):
			to[way] = m
		out += 1
	return out


static func _metres(number: String, unit: String) -> float:
	return float(number) * (0.3048 if unit in ["feet", "foot", "ft"] else 1.0)


## What repeats: storeys, arches, windows, columns.
static func _rhythm(clause: String, p: Dictionary, body: Dictionary, parts: Array, saw: Array) -> int:
	var out := 0
	var levels := Pastime._match("(?i)\\b(\\w+)[ -](?:\\w+ ){0,2}?(?:storeys?|stories|story|storied|floors?|levels?|tiers?|terraces|platforms)\\b").search(clause)
	if levels:
		var n := _number(levels.get_string(1))
		if n > 1 and n <= 60:
			var to: Dictionary = p if p != body and p["is"] in ["tower", "roof"] else body
			if n > to.levels:
				to.levels = mini(n, 40)
				saw.append("%d floors on top of each other" % n)
				out += 1
	elif _is("(?:storey|story|floor|level)", clause):
		var nth := Pastime._match("(?i)\\b(second|third|fourth|fifth|sixth|top)[ -](?:storey|story|floor|level)").search(clause)
		if nth:
			body.levels = maxi(body.levels, {"second": 2, "third": 3, "fourth": 4, "fifth": 5, "sixth": 6}.get(nth.get_string(1).to_lower(), 1))
	var arches := Pastime._match("(?i)\\b(?:arch(?:es|ed)?|arcades?|archways?)\\b").search(clause)
	if arches and not _is("arch(?:es)? (?:were|was) (?:added|removed)|arch-?bishop", clause):
		var to: Dictionary = p if p["is"] in ["tower", "leg", "lantern", "porch"] else body
		var arch := 0.95 if _is("pointed|gothic|ogival|lancet|ogee", clause) else (0.25 if _is("flat|segmental|shallow", clause) else 0.5)
		if to.hole.is_empty() or to.hole[2] == 0.0:
			to.hole = [0.62, 0.8, arch]
			saw.append("arches, %s" % ("with a point" if arch > 0.6 else "round ones"))
			out += 1
		else:
			to.hole[2] = arch if arch != 0.5 else to.hole[2]
		var n := _count_before(clause, arches.get_start())
		if n > 3 and n > to.bays:
			to.bays = n
			saw.append("the same arch %d times" % n)
			out += 1
	var windows := Pastime._match("(?i)\\bwindows?\\b").search(clause)
	if windows:
		var to: Dictionary = p if p["is"] in ["tower", "dome", "lantern", "turret"] else body
		if to.hole.is_empty() and not _is("no windows|windowless|without windows|few windows", clause):
			to.hole = [0.24 if _is("narrow|slit|slender|small", clause) else (0.6 if _is("large|big|wide|panoramic|ribbon", clause) else 0.4), 0.45 if _is("small|round|rectangular", clause) else 0.62, 0.95 if _is("pointed|lancet|gothic", clause) else (0.5 if _is("arched|round", clause) else 0.0)]
			out += 1
		elif _is("no windows|windowless", clause):
			to.hole = []
		var n := _count_before(clause, windows.get_start())
		if n > 3 and to.bays == 0 and n < 120:
			to.bays = n
	var columns := Pastime._match("(?i)\\b(?:columns?|colonnades?|pillars?|pilasters?|half-columns?|peristyle)\\b").search(clause)
	if columns:
		var half := _is("half|engaged|pilasters?|framed|attached|decorat\\w+", clause)
		var to: Dictionary = p if p["is"] in ["porch", "tower", "lantern", "dome"] else body
		var n := _count_before(clause, columns.get_start())
		if half or not body.hole.is_empty() and to == body:
			if to.piers == 0.0:
				to.piers = 0.7
				saw.append("half a column between every two of them")
				out += 1
		elif to.free == 0.0:
			to.free = 1.0
			saw.append("it stands on columns")
			out += 1
		var sides := Pastime._match("(?i)(\\w+) (?:columns )?(?:on|at|along|across) (?:the |each )?(?:front|ends?|short)[^.]*?(\\w+) (?:columns )?(?:on|at|along) (?:the |each )?(?:long |flanks?|sides?)").search(clause)
		if sides and _number(sides.get_string(1)) > 2 and _number(sides.get_string(2)) > 2:
			to.bays = (_number(sides.get_string(1)) + _number(sides.get_string(2))) * 2 - 4
		elif n > 3 and n > to.bays:
			to.bays = n * (4 if _is("on each side|each side|per side", clause) else 1)
			to.front = n
			out += 1
	return out


static func _number(word: String) -> int:
	return int(word) if word.is_valid_int() else NUMBERS.get(word.to_lower(), 0)


static func _matter(clause: String, p: Dictionary, body: Dictionary) -> void:
	var tint := ""
	for w in Gate.plain(clause).split(" ", false):
		var word := w.trim_suffix(",").trim_suffix("-clad").trim_suffix("-coloured").trim_suffix("-colored")
		if TINTS.has(word) and not clause.contains("%s sea" % word) and not clause.contains("%s cross" % word):
			tint = TINTS[word]
			break
		if MATTERS.has(word) and tint == "":
			tint = MATTERS[word]
	if tint == "":
		return
	if p != body and p.tint == "":
		p.tint = tint
	elif p == body:
		if body.tint == "":
			body.tint = tint
		elif body.tint != tint and body.get("tint2", "") == "":
			body.tint2 = tint


static func _called(p: Dictionary) -> String:
	var where: String = {"top": "on top", "corners": "at the corners", "ends": "at both ends", "front": "in front", "sides": "on the sides", "around": "all around the top", "under": "under all of it", "between": "from one to the other"}.get(p.at, "")
	return "%s %s %s" % ["one" if p.count == 1 else str(p.count), p["is"] if p.count == 1 or p["is"] == "stairs" else p["is"] + "s", where]


# --- Out of a picture --------------------------------------------------------------------------------------------------

## The outline against the sky, cut where it gets wider or thinner all at once: every piece is a mass, with its own color, and what repeats in it is its rhythm.
static func see(picture: Image, name: String) -> Dictionary:
	const S := 96
	if picture == null or picture.is_empty():
		return {}
	var p := picture.duplicate() as Image
	if p.is_compressed():
		p.decompress()
	p.convert(Image.FORMAT_RGBA8)
	var aspect := float(p.get_width()) / p.get_height()
	p.resize(S, S, Image.INTERPOLATE_LANCZOS)
	var at := func(x: int, y: int) -> Vector3:
		var c := p.get_pixel(x, y)
		return Vector3(c.r, c.g, c.b).lerp(Vector3.ONE, 1.0 - c.a)
	# The sky is what one gets to from the top without crossing an edge.
	var sky := {}
	var open: Array[Vector2i] = []
	for x in S:
		sky[Vector2i(x, 0)] = true
		open.append(Vector2i(x, 0))
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		var here: Vector3 = at.call(c.x, c.y)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
			var q := c + d
			if q.x < 0 or q.y < 0 or q.x >= S or q.y >= S or sky.has(q):
				continue
			if here.distance_to(at.call(q.x, q.y)) < 0.045:
				sky[q] = true
				open.append(q)
	if sky.size() < S * S * 0.1 or sky.size() > S * S * 0.9:
		return {}
	# How wide it is, row by row, from its middle.
	var tall := PackedInt32Array()
	for x in S:
		var y := 0
		while y < S and sky.has(Vector2i(x, y)):
			y += 1
		tall.append(S - y)
	var peak := 0
	for x in S:
		if tall[x] > tall[peak] and x > S / 8 and x < S * 7 / 8:
			peak = x
	var top := S - tall[peak]
	var rows := []
	for y in range(top, S):
		var a := peak
		var b := peak
		while a > 0 and S - tall[a - 1] <= y:
			a -= 1
		while b < S - 1 and S - tall[b + 1] <= y:
			b += 1
		rows.append([a, b])
	var wide := rows.map(func(r: Array) -> float: return float(r[1] - r[0] + 1))
	# The ground begins where it suddenly goes from one side of the picture to the other.
	var foot := rows.size()
	for i in range(rows.size() / 4, rows.size()):
		if wide[i] > S * 0.93 and i > 0 and wide[i - 1] < S * 0.8 or rows[i][0] == 0 and rows[i][1] == S - 1:
			foot = maxi(i, rows.size() / 3)
			break
	if foot < 10:
		return {}
	var cuts := [0]
	for i in range(3, foot - 3):
		var up: float = (wide[i - 1] + wide[i - 2] + wide[i - 3]) / 3.0
		var down: float = (wide[i] + wide[i + 1] + wide[i + 2]) / 3.0
		if (down > up * 1.28 + 2.0 or up > down * 1.28 + 2.0) and i - cuts[-1] > 4:
			cuts.append(i)
	cuts.append(foot)
	while cuts.size() > 7: # the thinnest one goes
		var least := 1
		for i in range(1, cuts.size() - 1):
			if cuts[i + 1] - cuts[i - 1] < cuts[least + 1] - cuts[least - 1]:
				least = i
		cuts.remove_at(least)
	var most := 1.0
	for i in foot:
		most = maxf(most, wide[i])
	var metre := 30.0 / (most * aspect) # nobody knows how big it is. Say it's as wide as a big house is long
	var parts := []
	for k in range(cuts.size() - 1, 0, -1): # from the ground up
		var from: int = cuts[k]
		var to: int = cuts[k - 1]
		var low: float = wide[from - 1]
		var high: float = wide[to]
		var mid: float = wide[(from + to) / 2]
		var base := maxf(maxf(low, high), mid)
		var m := mass({"is": "body" if parts.is_empty() else "part", "n": 4, "w": base * aspect * metre, "h": (from - to) * metre, "taper": snappedf(clampf(high / maxf(low, 1.0), 0.0, 1.5), 0.01), "on": parts.size() - 1, "at": "top" if not parts.is_empty() else "middle"})
		m.d = m.w * (0.7 if parts.is_empty() else 1.0) if parts.is_empty() else parts[0].d * m.w / parts[0].w
		var straight := (low + high) * 0.5
		m.bow = snappedf(clampf((mid - straight) / maxf(absf(low - high) * 0.35, 3.0), -0.8, 1.0), 0.01) if absf(low - high) > 4.0 else 0.0
		if m.taper < 0.3 and k == 1:
			m.taper = 0.0
		if m.bow > 0.45 and m.taper < 0.5:
			m.n = 0
		_colors_in(p, rows, to, from, m)
		_rhythm_in(at, rows, to, from, m)
		if parts.size() > 1 and m.taper < 0.6 and parts[-1].taper > 0.8 and m.w > parts[-1].w * 1.15:
			m.flare = 0.8
		parts.append(m)
	var out := {"of": Gate.cut(name, 40) if name != "" else "the one in the picture", "parts": parts, "colors": [], "saw": ["it's %d pieces on top of each other" % parts.size() if parts.size() > 1 else "it's one piece", "%s than wide" % ("higher" if foot > most * aspect else "less high")]}
	if parts[0].bays > 0:
		out.saw.append("something repeats %d times next to each other" % (parts[0].bays / 4))
	_settle(out)
	return out if is_sound(out) else {}


static func _colors_in(p: Image, rows: Array, to: int, from: int, m: Dictionary) -> void:
	var all: Array[Color] = []
	var top: int = p.get_height() - rows.size()
	for i in range(to, from, maxi((from - to) / 10, 1)):
		for x in range(rows[i][0], rows[i][1] + 1, 3):
			all.append(p.get_pixel(x, i + top))
	if all.size() < 6:
		return
	var six := Pixels.six_of(all)
	var counts := [0, 0, 0, 0, 0, 0]
	for c in all:
		counts[Pixels._nearest(c, six)] += 1
	var order := range(6)
	order.sort_custom(func(a: int, b: int) -> bool: return counts[a] * (0.35 + six[a].v) > counts[b] * (0.35 + six[b].v)) # shadows are no color of the wall
	m.tint = six[order[0]].to_html(false)
	if m["is"] == "body":
		m.tint2 = six[order[1]].to_html(false)


## How often dark and light change along it: windows, columns, arches, whatever it is.
static func _rhythm_in(at: Callable, rows: Array, to: int, from: int, m: Dictionary) -> void:
	var top := 96 - rows.size()
	var best := 0.0
	for i in range(to + 1, from - 1, 2):
		var a: int = rows[i][0] + 2
		var b: int = rows[i][1] - 2
		var n := b - a
		if n < 18:
			continue
		var line := PackedFloat32Array()
		var mean := 0.0
		for x in range(a, b):
			var v: Vector3 = at.call(x, i + top)
			line.append((v.x + v.y + v.z) / 3.0)
			mean += line[-1] / n
		var power := 0.0001
		for v in line:
			power += (v - mean) * (v - mean)
		if power / n < 0.002:
			continue
		for lag in range(4, n / 3):
			var sum := 0.0
			for x in n - lag:
				sum += (line[x] - mean) * (line[x + lag] - mean)
			var r := sum / power * n / (n - lag)
			if r > best and r > 0.32:
				best = r
				m.bays = clampi(roundi(float(n) / lag), 3, 30) * 4
				var dark := 0
				for v in line:
					dark += int(v < mean - 0.03)
				m.hole = [snappedf(clampf(float(dark) / n, 0.25, 0.7), 0.01), 0.68, 0.0]


# --- So that it can be built ----------------------------------------------------------------------------------------------

## Whatever nobody said follows from the rest: a dome is about as wide as what it stands on, a tower is higher than the house beside it.
static func _settle(s: Dictionary) -> void:
	var body: Dictionary = s.parts[0]
	var long: float = body.get("long", 0.0)
	if body.n < 0:
		body.n = 4
	if body.w == 0.0 and body.d > 0.0:
		body.w = body.d
		body.d = 0.0
	var thin: bool = body.lean > 0.0 or s.parts.size() < 3 and _is("tower|lighthouse|minaret|campanile|obelisk", s.of)
	if body.w == 0.0:
		body.w = body.h * (0.3 if thin else 1.5) if body.h > 0.0 else 34.0
	if body.d == 0.0:
		body.d = body.w * (long if long > 0.0 else (1.0 if body.n != 4 or body.taper == 0.0 or thin else 0.72))
	if body.h == 0.0:
		body.h = maxf(body.levels * 4.2, body.w * (0.45 if body.taper > 0.0 else 0.65))
	if body.taper == 0.0 and body.levels > 1 and body.step == 0.0:
		body.step = 1.0
	if body.seats > 0.0:
		body.hollow = maxf(body.hollow, 0.45)
	var legs := false
	for i in range(1, s.parts.size()):
		var p: Dictionary = s.parts[i]
		p.on = clampi(int(p.on), 0, i - 1)
		var under: Dictionary = s.parts[p.on]
		var big: float = p.get("big", 1.0)
		if p.n < 0:
			p.n = body.n
		var share: float = {"dome": 0.62, "turret": 0.12, "spire": 0.24, "tower": 0.24, "lantern": 0.3, "porch": 0.6, "gable": 1.0, "roof": 1.0, "leg": 0.3, "wing": 0.5, "platform": 1.3, "stairs": 0.24, "span": 0.12, "cone": 0.7}.get(p["is"], 0.5)
		if p["is"] in ["dome", "cone"] and p.count > 1:
			share = 0.2
		if big != 1.0 and not p["is"] in ["roof", "gable", "platform"]:
			share *= 0.7 if big < 1.0 else 1.25
		if p.w == 0.0:
			p.w = p.d if p.d > 0.0 else (under.w if p["is"] in ["roof", "gable", "platform", "wing"] else minf(under.w, under.d)) * share
		if p.d == 0.0:
			p.d = under.d * share if p["is"] in ["roof", "gable", "platform"] else p.w * (0.5 if p["is"] == "porch" else 1.0)
		if p.h == 0.0:
			p.h = {"dome": p.w * 0.55, "turret": body.h * 1.15, "spire": p.w * 2.4, "tower": body.h * 1.5, "lantern": p.w * 0.9, "porch": body.h * 0.6, "gable": p.d * 0.32, "roof": minf(p.w, p.d) * 0.4, "leg": body.h * 0.4, "wing": body.h * 0.75,
				"platform": maxf(body.h * 0.08, 1.2), "stairs": body.h, "span": body.h * 0.08, "cone": p.w * 0.9}.get(p["is"], p.w)
		elif p.h > body.h * 0.9 and p["is"] in ["dome", "spire", "roof"]: # that was how high it reaches
			p.h = maxf(p.h - body.h, p.w * 0.5)
		if p["is"] == "roof" and body.levels > 2 and p.flare >= 1.0:
			body.flare = 1.0
		legs = legs or p["is"] == "leg"
	if body.free > 0.0 and body.bays == 0:
		body.bays = 28
	# Colors: the body's, then whatever else was named.
	var colors := []
	for c: Variant in [body.tint, body.get("tint2", "")] + s.parts.slice(1).map(func(q: Dictionary) -> String: return q.tint):
		if c is String and c != "" and not colors.has(c):
			colors.append(c)
	if not colors.is_empty():
		var base := Color(str(colors[0]))
		var more := [base.darkened(0.22), base.lightened(0.28), base.darkened(0.45)]
		while colors.size() < 4:
			colors.append((more[colors.size() - 1] as Color).to_html(false))
	s.colors = colors.slice(0, 4)
	for p: Dictionary in s.parts:
		for key: String in ["sure", "vague", "big", "long", "tint2", "new"]:
			p.erase(key)
	s.saw = s.saw.slice(0, 10)


static func is_sound(s: Variant) -> bool:
	if not s is Dictionary or not s.get("of") is String or not s.get("parts") is Array or s.parts.is_empty() or s.parts.size() > MOST or not s.get("colors") is Array or not s.get("saw") is Array:
		return false
	for i in s.parts.size():
		var p: Variant = s.parts[i]
		if not p is Dictionary or not p.get("is") is String or not p.get("at") in PLACES or not p.get("tint") is String or not p.get("hole") is Array:
			return false
		for key: String in RANGES:
			if not (p.get(key) is float or p.get(key) is int) or not is_finite(p[key]) or p[key] < RANGES[key][0] or p[key] > RANGES[key][1]:
				return false
		if p.w <= 0.0 or p.d <= 0.0 or p.h <= 0.0 or p.on >= i and i > 0 or p.tint != "" and not Color.html_is_valid(p.tint):
			return false
		if not p.hole.is_empty() and (p.hole.size() != 3 or not p.hole.all(func(v: Variant) -> bool: return (v is float or v is int) and v >= 0.0 and v <= 1.0)):
			return false
	return s.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c)) and s.saw.all(func(w: Variant) -> bool: return w is String)


## Both say something about the same thing: words know numbers, pictures know outlines and colors.
static func together(words: Dictionary, picture: Dictionary) -> Dictionary:
	if words.is_empty() or picture.is_empty():
		return picture if words.is_empty() else words
	var out := words.duplicate(true)
	if not picture.colors.is_empty():
		out.colors = picture.colors.duplicate()
		out.parts[0].tint = picture.colors[0]
	if out.parts.size() < 2 and picture.parts.size() > 1: # the words say how big, the picture says how it's stacked
		var by: float = out.parts[0].w / picture.parts[0].w
		var first: Dictionary = out.parts[0]
		var tall := 0.0
		for p: Dictionary in picture.parts:
			tall += p.h
		for i in range(1, picture.parts.size()):
			var p: Dictionary = picture.parts[i].duplicate(true)
			p.w *= by
			p.d *= by
			p.h *= first.h / tall
			out.parts.append(p)
		first.h *= picture.parts[0].h / tall
	return out if is_sound(out) else words
