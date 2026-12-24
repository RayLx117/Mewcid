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
##   "on": number of the mass it belongs to, "at": see PLACES, "count", "tint": color or "", "up": how high between two others

const PLACES := ["top", "corners", "ends", "front", "sides", "around", "under", "middle", "between"]
const NUMBERS := {"one": 1, "single": 1, "two": 2, "twin": 2, "pair": 2, "both": 2, "double": 2, "three": 3, "triple": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13,
	"fourteen": 14, "fifteen": 15, "sixteen": 16, "eighteen": 18, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "eighty": 80, "hundred": 100}
const RANGES := {"n": [0, 12], "w": [0.0, 3000.0], "d": [0.0, 3000.0], "h": [0.0, 1000.0], "levels": [1, 40], "taper": [0.0, 1.8], "bow": [-1.0, 1.4], "ridge": [0.0, 1.0], "step": [0.0, 1.0], "hollow": [0.0, 0.85], "seats": [0.0, 1.0],
	"bays": [0, 200], "from": [0, 20], "piers": [0.0, 1.0], "free": [0.0, 1.0], "net": [0.0, 1.0], "teeth": [0.0, 1.0], "flare": [0.0, 1.0], "lean": [0.0, 20.0], "twist": [-2.0, 2.0], "on": [-1, 20], "count": [1, 24], "up": [0.0, 1000.0]}
const MOST := 14

## What a word for a part of a building says about its shape. The size and everything else it gets from what stands around it.
const NOUNS := [
	["domes?|cupolas?", "dome", {"n": 0, "taper": 0.0, "bow": 1.0, "at": "top"}],
	["minarets?|turrets?|pinnacles?", "turret", {"n": 0, "taper": 0.8, "at": "corners"}],
	["spires?|steeples?|needles?", "spire", {"n": 4, "taper": 0.0, "bow": -0.4, "at": "top"}],
	["(?:bell |clock |corner |main |central |stone |church |water )?towers?|belfry|campanile", "tower", {"n": 4, "taper": 0.92, "at": "corners"}],
	["(?:main |central |subsidiary )?keeps?|donjon", "tower", {"n": 4, "taper": 0.8, "at": "corners", "wide": 0.5}],
	["lantern", "lantern", {"n": 0, "at": "top", "hole": [0.5, 0.7, 0.5]}],
	["annex\\w*|extension|outbuildings?|side buildings?", "wing", {"n": 4, "at": "sides"}],
	["(?:small )?(?:temple|shrine|chapel|pavilion|kiosk|hut|house|(?:bell )?chamber)s?(?=[^,]* (?:on|at|sits on|stands on|crowns) (?:the |its )?(?:top|summit|roof|peak))", "little house", {"n": -1, "at": "top"}],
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
const SHAPES := [["ellip\\w+|oval", 0, 0.82], ["circular|round|cylindrical|cylinder|drum|spherical|ring-shaped", 0, 1.0], ["octagon\\w*|eight-sided", 8, 1.0], ["hexagon\\w*|six-sided", 6, 1.0], ["pentagon\\w*|five-sided", 5, 1.0],
	["triangular (?:plan|base|floor|building|footprint)|three-sided", 3, 1.0], ["square", 4, 1.0], ["rectang\\w+|oblong", 4, 0.62]]
const MATTERS := {"travertine": "d9cbb0", "limestone": "d8cdb4", "sandstone": "cfa878", "marble": "ece8df", "granite": "a8a29c", "basalt": "5c5a5c", "brick": "a8604a", "bricks": "a8604a", "concrete": "b8b4ac", "stone": "b4ac9e", "stucco": "e4dccb", "plaster": "ece6da",
	"iron": "7a5f4c", "steel": "8f98a2", "copper": "6fae96", "bronze": "8f7048", "gold": "dcb455", "golden": "dcb455", "gilded": "dcb455", "glass": "8fb4c4", "wood": "8c6242", "wooden": "8c6242", "timber": "8c6242", "adobe": "c08a5e", "tuff": "a08e74", "slate": "55606c",
	"terracotta": "c06c48", "lead": "7c8288", "ice": "cfe6f2", "snow": "f2f6fa", "bamboo": "b8a45a", "thatch": "b89a5c", "thatched": "b89a5c", "ivory": "f0ead8", "jade": "5ea888"}
const TINTS := {"white": "ecebe6", "red": "b0483e", "blue": "4f78b0", "green": "5e9468", "yellow": "dcbc55", "black": "2e2e34", "grey": "8e9094", "gray": "8e9094", "pink": "d497a8", "orange": "d08046", "brown": "80583e", "purple": "7c5fa0", "turquoise": "52aaa8", "cream": "ebdfc6", "silver": "b0b6be", "beige": "d6c6a6"}
const UNITS := "(?:metres?|meters?|m|feet|foot|ft|storeys)"


static func mass(more := {}) -> Dictionary:
	return {"is": "body", "n": 4, "w": 0.0, "d": 0.0, "h": 0.0, "levels": 1, "taper": 1.0, "bow": 0.0, "ridge": 0.0, "step": 0.0, "hollow": 0.0, "seats": 0.0, "bays": 0, "hole": [], "from": 0, "piers": 0.0, "free": 0.0, "net": 0.0, "teeth": 0.0,
		"flare": 0.0, "lean": 0.0, "twist": 0.0, "on": 0, "at": "middle", "count": 1, "tint": "", "up": 0.0}.merged(more, true)


## The same, but it may begin or end anywhere.
static func _near(pattern: String, text: String) -> bool:
	return Pastime._match("(?i)" + pattern).search(text) != null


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
	facts += _shape(name.replace("Leaning", ""), body, true, saw)
	for line: String in _sentences(text.left(9000)):
		var said := line
		if _near("^(?:the |this )?(?:complex|site|grounds|gardens?|city|area|inner|interior|king's|queen's|grand gallery)\\b", line) and not _is("dome|tower", line): # not about how the thing itself is built
			continue
		# Whom is this about? A part of it if one is named, otherwise the whole thing.
		var cuts := _clauses(said)
		var here: Dictionary = body
		const SMALL := "columns?|pillars?|statues?|rooms?|bells?|doors?|chambers?|oculus|ramp|openings?|windows?|entrances?|stairways?"
		var about_columns := _is(SMALL, cuts[0].left(30) if not cuts.is_empty() else "")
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
			if here != body and here["is"] == "wing" and i > 0 and found.is_empty() and Pastime._match(BODY).search(clause):
				here = body
			facts += _shape(clause, here, here == body, saw)
			about_columns = (about_columns or _is(SMALL, clause)) and not (i > 0 and _is("building|tower|structure|temple|church", clause.left(20)))
			if not (about_columns and (found.is_empty() or _is("openings?|windows?|doors?", clause)) and not _is("diameter and the height", clause)):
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
	plain = RegEx.create_from_string("\\d[\\d.,]*\\s+(?!m\\b|met|ft|feet|sq|tons?)(?:\\w+\\s+){1,2}\\((\\d[\\d.]*\\s*m)\\b[^)]*\\)").sub(plain, "$1", true) # in cubits, and then in metres
	plain = RegEx.create_from_string("\\([^)]*\\)").sub(plain, "", true) # the same in feet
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
		if row[1] == "tower" and is_tower and not _is("towers|corner|smaller", clause):
			continue
		if hit.get_start() > 0 and hit.get_string()[0] != hit.get_string()[0].to_lower(): # the North Platform is a name
			continue
		if row[1] == "gable" and _near("^ (?:end|wall|side)", clause.substr(hit.get_end())):
			continue
		if row[1] in ["leg", "span"] and _is("arch(?:es)? (?:span|between)|life ?span", clause):
			continue
		if row[1] == "roof" and _is("no (?:\\w+ )?roof|roofless|without a roof|open roof|original roof|former roof|roof(?:s)? (?:was|were) (?:lost|destroyed)", clause):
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
	if found[0] in ["roof", "gable", "platform"]:
		p.count = 1
	if plural and found[3] == 0:
		p.vague = true
	if found[0] == "tower" and p.count == 1:
		p.at = "top" if _is("central|on top|above|over|crossing|topped|crowned|surmounted", clause) else "front"
	elif p.count == 2 and p.at == "corners":
		p.at = "ends"
	elif found[0] == "dome" and p.count > 1:
		p.at = "around"
	var last: Dictionary = parts[-1]
	if p.at == "top" and last["is"] in ["porch", "tower", "turret", "little house"] and not _is("main|central|building|rotunda", clause):
		p.on = parts.size() - 1
	if _is("cent(?:re|er)|middle", clause) and not p.at in ["top", "under", "between"]:
		p.at = "middle"
	if _is("(?:at|on|in|marking|mark) (?:each|the|its|all|every)?(?: of the| four)* ?corners?", clause):
		p.at = "corners"
		p.count = maxi(p.count, 4) if p.count != 1 or plural else 4
		for i in parts.size():
			if parts[i]["is"] == "platform" and _is("corners? of the (?:plinth|platform|base|podium|terrace)", clause):
				p.on = i
	elif found[0] == "stairs" and _is("(?:each|all) of (?:the|its) (?:four )?(?:faces|sides)|(?:each|every) (?:side|face)|all four sides", clause):
		p.count = 4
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
			if not is_body and _is("plan|building|structure|except", clause) and row[1] != 4: # that's about all of it
				continue
			if is_body and p.has("sure") or _is("(?:%s) (?:\\w+ )?(?:arch\\w*|window|windows|opening|openings|column|columns|room|rooms|tiles?|stones?)" % row[0], clause):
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
			["amphitheat\\w+|stadium|bullring|coliseum", {"seats": 1.0, "hollow": 0.45}, "people sat inside, all around"], ["cube|cubic(?!\\s*met)", {"n": 4, "long": 0.99}, "it's a cube"], ["bowl-shaped|funnel-shaped", {"n": 0, "taper": 1.32}, "it's wider at the top than at the bottom"],
			["conical|cone-shaped", {"n": 0, "taper": 0.0}, "it's a cone"], ["onion(?:-shaped)?|bulbous", {"bow": 1.35}, "it bulges before it closes"],
			["hemispher\\w+|domed|vaulted", {"bow": 1.0}, ""], ["curv\\w+ inwards?|concave|flar(?:ed|ing) (?:base|legs)|curved (?:legs|piers|pillars)|sweep\\w*", {"bow": -0.7}, "it bends inwards"],
			["stepped|step pyramid|series of (?:square )?terraces|receding|set back|setbacks?|tiered|ziggurat|(?:rows? of|corbelled|corbeled) steps", {"step": 1.0}, "it goes up in steps"],
			["spiral\\w*|helical|twist\\w*", {"twist": 0.25}, "it turns on its way up"],
			["lattice\\w*|truss\\w*|(?:open|iron|steel) (?:framework|frame|girders)|open-?work", {"net": 1.0}, "one can see through it, it's all struts"],
			["battlements?|crenel\\w+|crenell\\w+|merlons?", {"teeth": 1.0}, "its edge has teeth"],
			["seat(?:s|ing)|spectators|grandstands?|cavea", {"seats": 1.0, "hollow": 0.5}, "people sat inside, all around"],
			["open[- ]air|courtyard|atrium|arena|open to the sky|cloister|no (?:\\w+ )?roof|roofless|hollow|oculus", {"hollow": 0.42}, "its middle is empty"],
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
	var c := clause
	var both := Pastime._match("(?i)(?:diameter|width) and (?:the )?height[^\\d]*(\\d+(?:\\.\\d+)?)\\s*(%s)\\b" % UNITS).search(c)
	if both:
		var m := _metres(both.get_string(1), both.get_string(2))
		body.merge({"w": m, "d": m, "h": m, "whole": true}, true)
		return 2
	if _is("oculus|ramp|corridors?|rooms?|doors?|entrances?|galler(?:y|ies)|windows?|elevators?|above (?:base|ground|sea) level|above the (?:river|sea|valley|water)", clause) and p["is"] != "span": # the size of something in it
		return 0
	if _is("columns?|pillars?|pilasters?", clause) and p == body and body.free == 0.0:
		return 0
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
		if _near("^[\\s-]*(?:in )?(?:high|tall|height|above)\\b", after):
			way = "h"
		elif _near("^[\\s-]*(?:in )?(?:long|length)\\b", after):
			way = "w"
		elif _near("^[\\s-]*(?:in )?(?:wide|width|broad|deep)\\b", after):
			way = "d"
		elif _near("^[\\s-]*(?:in )?(?:diameter|across|on each side|each side|per side|square|on a side)\\b", after):
			way = "both"
		elif _near("\\b(?:height|high|tall|rises?|rising|stands?|reach\\w*)(?: [\\w']+){0,3}\\s*$", ahead):
			way = "h"
		elif _near("\\b(?:length|long)(?: \\w+){0,2}\\s*$", ahead):
			way = "w"
		elif _near("\\b(?:width|wide)(?: \\w+){0,2}\\s*$", ahead):
			way = "d"
		elif _near("\\b(?:diameter|side|sides|across|base)(?: \\w+){0,3}\\s*$", ahead):
			way = "both"
		if way == "":
			continue
		var to: Dictionary = p
		if p["is"] == "span":
			p["up" if way == "h" else "gone"] = m
			out += 1
			continue
		if way == "both" and _is("columns?|pillars?", clause):
			continue
		if way == "h" and p["is"] == "body" or p != body and m > maxf(body.h, 12.0) * 6.0:
			to = body
		if way == "h" and to == body and _is("walls?|cornice|eaves", clause):
			body.wall = true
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
	var levels := Pastime._match("(?i)\\b(\\d+|" + "|".join(PackedStringArray(NUMBERS.keys())) + ")[ -](?:\\w+ ){0,2}?(?:storeys?|stories|story|storied|floors?|levels?|tiers?|terraces|platforms)\\b").search(clause)
	if levels:
		var n := _number(levels.get_string(1))
		if n > 1 and n <= 60:
			var to: Dictionary = p if p != body and p["is"] in ["tower", "roof", "wing"] else body
			if n > to.levels:
				to.levels = mini(n, 40)
				saw.append("%d floors on top of each other" % n)
				out += 1
	elif _is("(?:storey|story|floor|level)", clause):
		var nth := Pastime._match("(?i)\\b(second|third|fourth|fifth|sixth|top)[ -](?:storey|story|floor|level)").search(clause)
		if nth:
			body.levels = maxi(body.levels, {"second": 2, "third": 3, "fourth": 4, "fifth": 5, "sixth": 6}.get(nth.get_string(1).to_lower(), 1))
	if _is("attic", clause) and body.levels > 1 and not body.has("attic"):
		body.levels += 1
		body.attic = 1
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
		if n < 4:
			var each := Pastime._match("(?i)\\b(\\w+) (?:of them )?(?:on|in|at) (?:every|each) (?:floor|level|stor(?:e)?y|tier|row)").search(clause)
			n = _number(each.get_string(1)) if each else 0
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
			to.blank = 1.0
		var n := _count_before(clause, windows.get_start())
		if n > 3 and to.bays == 0 and n < 120:
			to.bays = n
	var columns := Pastime._match("(?i)\\b(?:columns?|colonnades?|pillars?|pilasters?|half-columns?|peristyle)\\b").search(clause)
	if columns:
		var half := _is("half|engaged|pilasters?|framed|attached|decorat\\w+|(?:at|on|in) (?:each|the|every|its)(?: four)? corners?", clause)
		var to: Dictionary = p if p["is"] in ["porch", "tower", "lantern", "dome"] else body
		for q: Dictionary in parts:
			if q["is"] == "porch" and _is("front|portico", clause):
				to = q
		var n := _count_before(clause, columns.get_start())
		if n == 0 and to["is"] == "porch":
			var in_front := Pastime._match("(?i)\\b(\\w+) (?:\\w+ )?(?:in|across|along) (?:the )?front").search(clause)
			n = _number(in_front.get_string(1)) if in_front else 0
		if half or not body.hole.is_empty() and to == body:
			if to.piers == 0.0:
				to.piers = 0.7
				saw.append("half a column between every two of them")
				out += 1
		elif to.free == 0.0:
			to.free = 1.0
			saw.append("it stands on columns")
			out += 1
		var sides := Pastime._match("(?i)(\\w+) (?:columns )?(?:on|at|along|across) (?:the |each )?(?:gable |narrow )?(?:front|ends?|short)[^.]*?(\\w+) (?:columns )?(?:on|at|along) (?:the |each )?(?:long |flanks?|sides?)").search(clause)
		if sides and _number(sides.get_string(1)) > 2 and _number(sides.get_string(2)) > 2:
			to.bays = (_number(sides.get_string(1)) + _number(sides.get_string(2))) * 2 - 4
		elif n > 3 and n > to.bays:
			to.bays = n * (4 if _is("on each side|each side|per side", clause) else 1)
			to["front"] = n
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
		if _is("(?:structure|building|tower|exterior|it|walls?|temple|material|materials) (?:is|was|are|were|has a)(?: \\w+){0,3} \\w+|(?:built|made|constructed|clad|faced|covered) (?:of|in|with|from)|(?:%s) (?:exterior|walls?|fa.ade|facade)" % "|".join(PackedStringArray(TINTS.keys())), clause) and not body.has("told"):
			if body.tint != tint:
				body.tint2 = body.tint
			body.tint = tint
			body.told = true
			return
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
	# The sky is what one gets to from the top without crossing an edge. How sharp an edge is differs from picture to picture: he looks three times
	# and keeps the look where most of the thing stands free.
	var rows := []
	for much: float in [0.05, 0.09, 0.14]:
		var one := _free_rows(at, much)
		if one.size() > rows.size() * 1.1 or one.size() > rows.size() * 0.8 and _tiers(_wide_of(one)).size() > maxi(_tiers(_wide_of(rows)).size(), 1):
			rows = one
	if rows.size() < 10:
		return {}
	var wide := _wide_of(rows)
	var foot := rows.size()
	var tiers := _tiers(wide)
	if tiers.size() > 1:
		return _of_tiers(p, rows, wide, tiers, aspect, name)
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


## [from, to, which row] of what stands free against the sky, from its tip down to where it meets the ground or something else.
static func _free_rows(at: Callable, much: float) -> Array:
	const S := 96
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
			if here.distance_to(at.call(q.x, q.y)) < much:
				sky[q] = true
				open.append(q)
	if sky.size() < S * S * 0.08 or sky.size() > S * S * 0.93:
		return []
	var peak := Vector2i(-1, S)
	for x in range(S / 8, S * 7 / 8):
		for y in range(1, S):
			if not sky.has(Vector2i(x, y)):
				if y < peak.y and not sky.has(Vector2i(x, mini(y + 2, S - 1))): # not a bird
					peak = Vector2i(x, y)
				break
	if peak.x < 0:
		return []
	var out := []
	var mid := float(peak.x)
	for y in range(peak.y, S):
		var a := roundi(mid)
		if sky.has(Vector2i(a, y)):
			if out.size() > 6:
				break
			continue
		var b := a
		while a > 0 and not sky.has(Vector2i(a - 1, y)):
			a -= 1
		while b < S - 1 and not sky.has(Vector2i(b + 1, y)):
			b += 1
		if a == 0 and b == S - 1:
			break
		if out.size() < 12:
			mid = lerpf(mid, (a + b) * 0.5, 0.3)
		var half := minf(mid - a, b - mid) # a tree on one side of it is no part of it
		if out.size() > 14 and half > 1.0 and half * 2.0 > out[-1][1] - out[-1][0] + S * 0.3: # and there the ground begins
			break
		if (a == 0 or b == S - 1) and half > S * 0.42:
			break
		out.append([roundi(mid - half), roundi(mid + half), y])
	return out


static func _wide_of(rows: Array) -> Array:
	return rows.map(func(r: Array) -> float: return float(r[1] - r[0] + 1))


## Where it's widest, again and again, from the tip down: roofs one above the other. [[row where it's widest, row where it's thin again], ...]
static func _tiers(wide: Array) -> Array:
	if wide.size() < 10:
		return []
	var most: float = wide.max()
	var out := []
	var top := 0
	var low := 0
	var grows := true
	for i in wide.size():
		if out.is_empty() and grows and wide[i] < most * 0.3: # what's on its tip
			continue
		if grows:
			if wide[i] > wide[top]:
				top = i
			elif wide[i] < wide[top] - maxf(most * 0.035, 1.9):
				grows = false
				low = i
		elif wide[i] < wide[low]:
			low = i
		elif wide[i] > wide[low] + maxf(most * 0.035, 1.9):
			out.append([top, low])
			grows = true
			top = i
	if not grows:
		out.append([top, low])
	return out if wide[low] > most * 0.35 else []


static func _of_tiers(p: Image, rows: Array, wide: Array, tiers: Array, aspect: float, name: String) -> Dictionary:
	var high: int = tiers[-1][1]
	var first: float = wide[tiers[0][1]]
	var last: float = wide[tiers[-1][1]]
	var metre := 24.0 / (maxf(last, first) * aspect)
	var roof: int = tiers[0][0]
	var body := mass({"on": -1, "w": last * aspect * metre, "h": (high - roof) * metre, "levels": tiers.size(), "taper": snappedf(clampf(first / last, 0.5, 1.2), 0.01), "flare": 1.0})
	body.d = body.w
	var over := mass({"is": "roof", "at": "top", "taper": 0.0, "bow": -0.3, "flare": 1.0, "w": wide[roof] * aspect * metre, "h": maxf(roof, 3) * metre})
	over.d = over.w
	var walls := mass()
	var tiles := mass()
	_colors_in(p, rows, tiers[0][1] - 1, tiers[0][1] + 2, walls)
	_colors_in(p, rows, maxi(roof - 5, 0), roof, tiles)
	body.tint = walls.tint
	over.tint = tiles.tint
	var wall := Color(walls.tint if walls.tint != "" else "b8b0a0")
	var top := Color(tiles.tint if tiles.tint != "" else "8a7060")
	var out := {"of": Gate.cut(name, 40) if name != "" else "the one in the picture", "parts": [body, over], "colors": [wall.to_html(false), wall.lerp(top, 0.5).to_html(false), wall.lightened(0.35).to_html(false), top.to_html(false)],
		"saw": ["wide, thin, wide, thin: %d roofs, one above the other" % tiers.size(), "the upper ones are smaller" if first < last * 0.95 else "they're all as wide"]}
	var keep: Array = out.colors
	_settle(out)
	out.colors = keep
	return out if is_sound(out) else {}


static func _colors_in(p: Image, rows: Array, to: int, from: int, m: Dictionary) -> void:
	var all: Array[Color] = []
	for i in range(to, from, maxi((from - to) / 10, 1)):
		for x in range(rows[i][0], rows[i][1] + 1, 3):
			all.append(p.get_pixel(x, rows[i][2]))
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
			var v: Vector3 = at.call(x, rows[i][2])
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
	for i in range(s.parts.size() - 1, 0, -1):
		if s.parts[i]["is"] == "gable":
			for q: Dictionary in s.parts:
				if q["is"] == "roof" and q.on == s.parts[i].on:
					q.ridge = 1.0
					_leave_out(s.parts, i)
					break
	var body: Dictionary = s.parts[0]
	var long: float = body.get("long", 0.0)
	if body.n < 0:
		body.n = 4
	if body.w == 0.0 and body.d > 0.0:
		body.w = body.d
		body.d = 0.0
	for i in range(s.parts.size() - 1, 0, -1): # what a bridge stands on is what a bridge is
		if s.parts[i]["is"] == "leg" and _is("bridge|viaduct|aqueduct", s.of):
			_leave_out(s.parts, i)
	var tallest := {}
	for p: Dictionary in s.parts.slice(1):
		if p.h > 0.0 and p["is"] in ["tower", "turret"] and (tallest.is_empty() or p.h > tallest.h):
			tallest = p
	if body.h == 0.0 and body.w == 0.0 and not tallest.is_empty(): # nobody said how big, but how high its tower is
		body.h = tallest.h * 0.36
		body.w = tallest.h * 1.15
	var thin: bool = body.lean > 0.0 or _is("tower|lighthouse|minaret|campanile|obelisk", s.of)
	var stack := 0.0 # how much of the height is what stands on it
	for p: Dictionary in s.parts.slice(1):
		if p.at == "top" and p.on == 0 and (p.h > 0.0 and p.h < body.h * 0.8 or body.has("whole") and p["is"] == "dome"):
			stack = maxf(stack, p.h if p.h > 0.0 else body.h * 0.5)
	if body.h > 0.0 and not body.has("wall") and stack > 0.0:
		body.h -= stack
	if body.has("whole"):
		for p: Dictionary in s.parts:
			if p["is"] == "dome" and p.w == 0.0:
				p.w = body.w * 0.92
				p.h = stack
	for p: Dictionary in s.parts.slice(1): # and the roof is in it, too
		if p["is"] in ["roof", "gable"] and p.on == 0 and p.h == 0.0 and body.h > 0.0 and not body.has("wall"):
			p.h = minf(body.h * 0.32, (body.d if body.d > 0.0 else body.w) * 0.34)
			body.h -= p.h
	if _is("bridge|viaduct|aqueduct", s.of): # long and thin, and one gets through underneath
		body["is"] = "deck"
		body.d = body.w * 0.06 if body.d == 0.0 else body.d
		body.h = body.w * 0.05 if body.h == 0.0 or body.h > body.w * 0.3 else body.h
		body.taper = 1.0
		if body.hole.is_empty() or body.free > 0.0:
			body.hole = [0.78, 0.8, 0.5]
		body.free = 0.0
	if body.w == 0.0:
		body.w = body.h * (0.3 if thin else 1.5) if body.h > 0.0 else 34.0
	if body.d == 0.0:
		body.d = body.w * (long if long > 0.0 else (1.0 if body.n != 4 or body.taper == 0.0 or thin else 0.72))
	if body.h == 0.0:
		body.h = maxf(body.levels * 4.2, body.w * (0.45 if body.taper > 0.0 else 0.65))
	if thin and body.h > 60.0 and body.w > body.h * 0.25 and body.taper == 1.0: # that wide at its foot and that high: further up it has to get thin
		body.taper = 0.09
		body.bow = -0.75
		s.saw.append("wide feet and a thin neck, or it would fall")
	if body.taper == 0.0 and s.parts.any(func(q: Dictionary) -> bool: return q.at == "top" and q.on == 0): # something stands up there
		body.taper = 0.28
	if body.taper < 0.4 and body.bow >= 0.0 and body.levels > 1 and body.step == 0.0:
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
		var share: float = {"dome": 0.62, "turret": 0.12, "spire": 0.24, "tower": 0.24, "lantern": 0.3, "porch": 0.6, "gable": 1.0, "roof": 1.0, "leg": 0.3, "wing": 0.5, "platform": 1.3, "stairs": 0.24, "span": 0.12, "cone": 0.7, "little house": 0.24 if not thin else 0.72}.get(p["is"], 0.5)
		if p["is"] in ["dome", "cone"] and p.count > 1:
			share = 0.2
		share = p.get("wide", share)
		if big != 1.0 and not p["is"] in ["roof", "gable", "platform"]:
			share *= 0.7 if big < 1.0 else 1.25
		if p.w == 0.0:
			var there: float = minf(under.w, under.d) * (clampf(under.taper, 0.06, 1.0) if p.at == "top" else 1.0)
			p.w = p.d if p.d > 0.0 else (under.w if p["is"] in ["roof", "gable", "platform", "wing"] else there) * share
			if p.h > 0.0 and p["is"] in ["dome", "turret", "tower", "spire"]: # as slim as such a thing is
				p.w = minf(p.w, p.h * {"dome": 1.5, "turret": 0.14, "tower": 0.6, "spire": 0.5}[p["is"]])
		if body["is"] == "deck" and p["is"] == "tower":
			p.w = maxf(p.w, body.d * 1.15)
		if p.d == 0.0:
			p.d = under.d * share if p["is"] in ["roof", "gable", "platform"] else p.w * (0.5 if p["is"] == "porch" else 1.0)
		if p.h == 0.0:
			p.h = {"dome": p.w * 0.55, "turret": body.h * 1.15, "spire": p.w * 2.4, "tower": body.h * (1.5 if body["is"] != "deck" else 4.0), "lantern": p.w * 0.9, "porch": body.h * 0.6, "gable": p.d * 0.32, "roof": minf(p.w, p.d) * 0.4, "leg": body.h * 0.4, "wing": body.h * 0.75,
				"platform": maxf(body.h * 0.08, 1.2), "stairs": body.h, "span": body.h * 0.08, "little house": body.h * 0.2, "cone": p.w * 0.9}.get(p["is"], p.w)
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
		for key: String in ["sure", "vague", "big", "long", "tint2", "new", "wall", "attic", "told", "gone", "wide", "whole"]:
			p.erase(key)
	s.saw = s.saw.slice(0, 10)


static func _leave_out(parts: Array, i: int) -> void:
	parts.remove_at(i)
	for q: Dictionary in parts:
		if q.on > i:
			q.on -= 1
		elif q.on == i:
			q.on = 0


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
			if RANGES[key][0] is int: # a file only knows numbers with a dot
				p[key] = int(p[key])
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
	var first: Dictionary = out.parts[0]
	var by: float = first.w / picture.parts[0].w
	var tall := 0.0
	for p: Dictionary in picture.parts:
		tall += p.h
	var slim: float = (tall / picture.parts[0].w) / maxf(first.h / first.w, 0.001) # how much slimmer it looks than he read
	# The words say how big, the picture says how it's stacked. Nothing is put on what's open to the sky, or taken from a picture of
	# something that can't be the same one.
	if out.parts.size() < 2 and picture.parts.size() > 1 and first.hollow == 0.0 and slim > 0.4 and slim < 2.5:
		for i in range(1, picture.parts.size()):
			var p: Dictionary = picture.parts[i].duplicate(true)
			p.w *= by
			p.d *= by
			p.h *= first.h / tall
			out.parts.append(p)
		first.h *= picture.parts[0].h / tall
	return out if is_sound(out) else words
