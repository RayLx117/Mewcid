class_name Grown
extends RefCounted
## Houses without hard corners. One skin that is wall and roof at once. None of them is kept in here: what's in here is what he has
## to know to draw one himself.
##
##   what must be true   it stands on its own feet, one can walk in and stand up inside, nothing is cut in half, nothing hangs in
##                       the air (flaws). Whatever isn't like that goes under the table. A ruin is the one exception, and it's one on purpose.
##   what is good        one knows it from far away, one thing talks and the rest is quiet, what belongs together goes together,
##                       and it isn't what he built yesterday (judge)
##   where it's from     a thing he saw, taken apart into what makes its shape (shape_of.gd), or soft edges, or nothing at all: then
##                       every number is his own
##
## He draws a stack, takes the best one, and changes it for as long as it gets better (think).
##
## In a plan: "bent": {"idea": a key of ROOTS, "thing", "soft" or "free", "of": which thing, "and": what else is in it, "n": 2 is an oval, more
## has corners, soft ones, "folds": [[how often around, how deep, where], ...], "at": where things begin, "profile": how wide it is at each of
## LEVELS, "tall": metres, "twist", "wave", "waves", "lean": [x, z], "point": 0 closes round, 1 to a point, "flat": a flat roof with a rolled edge,
## "lips": [[metres up, how far out, how often around, where], ...] brims that go around it, "skin", "ribs", "fork", "eye", "eyes", "rows", "tip",
## "bulbs": [[angle, how far up, how wide], ...] smaller ones that grow out of it, "petals", "open", "broken": how much of it is gone, "says"}.
## A spot on the skin is (a, s): the angle around the middle, and how many metres up along the skin.

const LEVELS := [0.0, 0.25, 0.5, 0.72, 0.9, 1.0]
const SKINS := ["smooth", "clean", "bands", "scales", "cells", "turf"]
const EYES := ["almond", "drop", "round", "slit", "ribbon"]
const ROWS := ["band", "spiral", "scatter", "great", "ribbon"]
const TIPS := ["none", "hole", "spire", "curl", "leaves"]
const DRAFTS := 30
const AROUND := 64             # steps along a long window, to each side
const AGAIN := 14               # and so often he changes the best one
const FINE := 220              # steps around
const LOW := 2.3               # below that nobody should have to duck
const THICK := 0.24

## What some words mean when somebody says them and he hasn't seen such a thing yet: [what it's like, the words, why it holds].
## By himself he never starts from these.
const ROOTS := {
	"shell": [{"point": 0.75, "n": 2.1, "lobes": 5, "deep": 0.09, "twist": 1.9, "profile": [1.0, 0.97, 0.8, 0.56, 0.3, 0.0], "skin": "smooth", "ribs": 7, "eye": "drop", "rows": "spiral", "tip": "curl", "high": 1.2},
		"(?:sea ?|snail )?shells?|nautilus|spirals?|snails?|conch|helix|helical|twist\\w*|swirl\\w*", "a shell grows by turning. so the walls go around until they're done, and never need a corner."],
	"egg": [{"bulbs": 3, "n": 2.0, "lobes": 0, "deep": 0.0, "profile": [1.0, 1.06, 1.0, 0.8, 0.5, 0.0], "skin": "smooth", "ribs": 0, "eye": "round", "rows": "scatter", "tip": "none", "high": 1.05},
		"eggs?|egg-?shaped|ovoid|pods?|blobs?|blobby|blobitecture|bubbles?|pebbles?|round|rounded|roundish|igloos?|spher\\w+|cocoons?", "an egg has no beams. you can push on it from everywhere and it only gets more sure of itself."],
	"bud": [{"point": 1.0, "petals": 6, "open": 1.0, "n": 2.2, "lobes": 6, "deep": 0.08, "twist": 0.6, "profile": [1.0, 1.08, 0.95, 0.64, 0.27, 0.0], "skin": "smooth", "ribs": 6, "eye": "almond", "rows": "band", "tip": "spire", "high": 1.45},
		"buds?|flowers?|flower-?shaped|petals?|tulips?|lotus|onion domes?|seeds?|acorns?|blossoms?", "every petal leans on the next one. if one gets tired, the others don't notice."],
	"hive": [{"point": 0.3, "n": 2.0, "lobes": 0, "deep": 0.0, "profile": [1.0, 1.01, 0.93, 0.76, 0.47, 0.12], "skin": "bands", "ribs": 0, "eye": "round", "rows": "spiral", "tip": "hole", "high": 1.3},
		"bee ?hives?|hives?|termites?|termite mounds?|mud (?:houses?|huts?|brick\\w*)|musgum|corbel\\w+|trull[oi]|nests?|honeycombs?", "ring on ring, each a bit smaller. nothing wants to fall in, because there's no in left to fall to."],
	"wave": [{"point": 0.3, "n": 2.7, "lobes": 0, "deep": 0.0, "wave": 0.26, "waves": 2, "lean": 0.4, "profile": [1.0, 0.98, 0.9, 0.73, 0.44, 0.0], "skin": "bands", "ribs": 0, "eye": "slit", "rows": "band", "tip": "none", "high": 1.0},
		"waves?|wavy|dunes?|undulat\\w+|rippl\\w+|melt\\w*", "a wavy sheet is stiff and a flat one flops. try it with paper. i did. a lot."],
	"cave": [{"bulbs": 2, "n": 2.5, "lobes": 3, "deep": 0.13, "wave": 0.1, "waves": 3, "profile": [1.0, 1.02, 0.94, 0.8, 0.52, 0.0], "skin": "cells", "ribs": 0, "eye": "round", "rows": "scatter", "tip": "hole", "high": 1.0},
		"caves?|caverns?|grotto(?:e?s)?|coral|rock-?cut|cave dwellings?|boulders?|lumpy|troglodyte|sponge", "water made the best rooms. it only took away what didn't hold, and what's left is the house."],
	"bone": [{"n": 2.3, "lobes": 4, "deep": 0.05, "profile": [1.0, 1.0, 0.92, 0.74, 0.44, 0.0], "skin": "smooth", "ribs": 9, "fork": true, "eye": "almond", "rows": "band", "tip": "none", "high": 1.15},
		"bones?|skeletons?|skeletal|ribs?|ribbed|rib ?cage|spines?|vertebra\\w*|gaud[ií]|casa batll[oó]|biomorph\\w+|zoomorph\\w+", "bones are thick where it's heavy and thin where it isn't. i didn't draw them. i asked where the weight goes."],
	"cap": [{"n": 2.0, "lobes": 0, "deep": 0.0, "profile": [1.0, 0.97, 0.98, 1.24, 0.92, 0.0], "skin": "smooth", "ribs": 8, "fork": true, "eye": "round", "rows": "band", "tip": "none", "high": 1.1},
		"mushrooms?|toadstools?|umbrellas?|jellyfish", "the roof is wider than the house, so the rain falls next to it. the ribs hold it up like fingers under a plate."],
	"tree": [{"bulbs": 3, "n": 2.2, "lobes": 5, "deep": 0.07, "profile": [1.0, 0.95, 0.88, 0.82, 0.6, 0.15], "skin": "smooth", "ribs": 5, "fork": true, "eye": "drop", "rows": "scatter", "tip": "leaves", "high": 1.5},
		"trees?|tree-?like|tree ?houses?|trunks?|roots?|branch\\w*|forests?|bamboo|living architecture|tree shaping|art nouveau|jugendstil|modernisme", "a trunk splits when it gets tired of carrying alone. mine do that too, right where the roof gets heavy."],
	"horn": [{"point": 0.9, "n": 3.6, "lobes": 0, "deep": 0.0, "twist": 1.5, "lean": 0.2, "profile": [1.0, 0.92, 0.79, 0.61, 0.36, 0.0], "skin": "bands", "ribs": 4, "eye": "slit", "rows": "spiral", "tip": "none", "high": 2.4},
		"horns?|tusks?|claws?|corkscrews?|unicorns?|narwhals?|twist(?:ed|ing|y) (?:tower|skyscraper|building)s?|turning torso|stalagmites?|icicles?", "it's wide where it stands and thin where the wind is. and it twists, so the wind never finds a flat side to push."],
	"hill": [{"n": 2.4, "lobes": 0, "deep": 0.0, "wave": 0.1, "waves": 1, "profile": [1.0, 0.97, 0.87, 0.69, 0.42, 0.0], "skin": "turf", "ribs": 0, "eye": "round", "rows": "great", "tip": "leaves", "high": 0.85},
		"hills?|hobbits?|earth-?sheltered|earth ?ships?|turf|sod|burrows?|mounds?|underground|green roofs?|grass roofs?", "the ground wanted to come along, so i let it. from the back nobody knows it's a house."],
	"cone": [{"point": 1.0, "n": 2.0, "lobes": 0, "deep": 0.0, "twist": 0.5, "profile": [1.0, 1.05, 0.94, 0.68, 0.36, 0.0], "skin": "scales", "ribs": 0, "eye": "almond", "rows": "scatter", "tip": "spire", "high": 1.4},
		"pine ?cones?|scales?|scaly|dragons?|armadillos?|pangolins?|fish-?scale\\w*|artichokes?|feathers?|fish|lizards?", "every scale covers the gap below it. so the rain walks down the outside and never finds the door."],
}
const ANY := "natural(?:ly)? shaped?|nature-?inspired|bio(?:mimicry|mimetic|philic)|grown|alive|living (?:building|house|thing)|not (?:so )?(?:square|boxy)|no(?:t? any)? corners|(?:without|less) corners|less (?:square|boxy)|free-?form|weird(?:ly)? shaped|unusual shape|expressionis[tm]\\w*|deconstructiv\\w+|parametric\\w*|alien"
const SOFT := "organic\\w*|soft(?:er|ly)?|smooth(?:er)?|(?:round(?:ed)?|curved) (?:corners?|edges?)|sleek|streamlin\\w+|aerodynamic|futuris\\w+|flow\\w*|fluid|liquid|curv(?:y|ed|es|ing|ier)|curvilinear|zaha|hadid|modern and round"
const BROKEN := "ruins?|ruined|broken|crumbl\\w+|abandoned|destroyed|collapsed|half gone|falling apart|post-?apocalyptic|wrecked|shattered"
const NOT := "square|boxy|box|rectangular|straight(?: walls)?|normal walls|with corners|angular|blocky"


## What the words want: {"is": they want one like this, "idea": which of ROOTS, or "", "of": the thing it should be like, or "", "soft", "broken", "not": they want corners}.
static func wish(words: String) -> Dictionary:
	var said := words.to_lower()
	var cut := YourWords._has("^(.*?)(?:\\b(?:for|about|with|where|that's for|full of)\\b|$)", said) # a house for a snail isn't one like a snail
	var mine := cut.get_string(1) if cut else said
	var like := YourWords._has("\\b(?:like|shaped like|looks? like|as|inspired by|shape of|based on)\\b(.*)$", said)
	if like:
		mine += " " + like.get_string(1)
	var how := YourWords._has("^(.*?)(?:\\b(?:for|about|where|that's for|full of)\\b|$)", said)
	var all := how.get_string(1) if how else said
	var out := {"is": YourWords._has("\\b(?:%s|%s|%s)\\b" % [ANY, SOFT, BROKEN], all) != null, "idea": "", "of": _thing_in(said), "soft": YourWords._has("\\b(?:%s)\\b" % SOFT, all) != null,
		"broken": YourWords._has("\\b(?:%s)\\b" % BROKEN, all) != null, "not": false}
	var first := 9999
	var long := 0
	for key: String in ROOTS:
		var m := YourWords._has("\\b(?:%s)(?:[- ](?:shaped|like))?\\b" % ROOTS[key][1], mine)
		if m and (m.get_start() < first or m.get_start() == first and m.get_string().length() > long): # "a twisted tower" says more than "twisted"
			first = m.get_start()
			long = m.get_string().length()
			out.idea = key
	if out.idea != "" or out.of != "":
		out["is"] = true
	if YourWords._has("\\b(?:%s)\\b" % NOT, mine) and not out.soft and out.idea == "" and out.of == "":
		out["is"] = false
		out.not = true
	return out


## "shaped like a teapot", "a teapot-shaped house": the teapot.
static func _thing_in(said: String) -> String:
	var m := YourWords._has("\\b(?:shaped|built|formed|looks?|looking|house|building|room|home|place|something|structure|tower|one) (?:exactly |just |a bit |kind of |sort of |kinda )?like (?:an? |some |the )?([a-z][a-z' -]{2,30}?)(?:[.,!?]|$| (?:and|but|with|for|please|that|which|where|because|in|on|next|near)\\b)", said)
	if m == null:
		m = YourWords._has("\\b(?:in the shape of|inspired by|based on|modell?ed (?:on|after)) (?:an? |some |the )?([a-z][a-z' -]{2,30}?)(?:[.,!?]|$| (?:and|but|with|for|please|that|which|where|because|in|on|next|near)\\b)", said)
	if m == null:
		m = YourWords._has("\\b([a-z]+(?: [a-z]+)?)[- ]shaped\\b", said)
	if m == null:
		return ""
	var what := RegEx.create_from_string("^(?:me|us|build|make|an?|the|big|huge|giant|small|tiny|little|really|very|cool|nice|new|weird|weirdly|oddly|strangely|unusual(?:ly)?|natural(?:ly)?|well|differently) ").sub(m.get_string(1).strip_edges() + " ", "").strip_edges()
	if what == "" or not Gate.kind_words(what) or YourWords._has("^(?:me|you|us|it|that|this|those|these|mine|yours|his|hers|him|her|them|one|ones|before|other\\w*|last|same|always|real|normal|different|weird|weirdly|oddly|strangely|unusual|unusually|natural|naturally|well|my|your|egg|ball|round)\\b|\\b(?:%s)$" % Talking.BUILDINGS, what):
		return ""
	return what


static func can_have(plan: Dictionary) -> bool:
	if plan.get("kind", "") != "house" or plan.get("sort", "") != "house" or plan.openings.is_empty() or not plan.get("gaps", []).is_empty() or not plan.get("loft", {}).is_empty() or plan.get("top", "") != "":
		return false
	var half := Blueprint.area_of(plan).size * 0.5
	return plan.openings.all(func(o: Array) -> bool: # a way in at a corner would miss it
		var p := Vector2(o[0], o[1])
		var side := Blueprint.side_of(Blueprint.area_of(plan), p)
		return absf((p - Blueprint.area_of(plan).get_center()).dot(Blueprint.along(side))) < half.dot(Blueprint.along(side).abs()) - 2.3)


# --- Thinking ------------------------------------------------------------------------------

## Draws a stack of them, keeps the best, and works on that one. wants: {"idea", "soft", "broken", "from": [shapes out of shape_of.gd, the first
## counts most]}, or only an idea. before: the ones he has built, so that it's none of them again.
static func think(plan: Dictionary, rng: RandomNumberGenerator, wants: Variant = {}, before: Array = []) -> Dictionary:
	var w: Dictionary = wants if wants is Dictionary else {"idea": wants}
	var best := {}
	var most := -INF
	var threw := {}
	for i in DRAFTS + AGAIN:
		var g := _draft(plan, rng, w) if i < DRAFTS or best.is_empty() else _nudged(plan, best, rng)
		var s := judge(plan, g) - _again(g, before) + (rng.randf() * 0.5 if i < DRAFTS else 0.0)
		if s <= most:
			continue
		var bad := flaws(plan, g)
		if bad != "" and (i < DRAFTS - 1 or not best.is_empty()):
			threw[bad] = threw.get(bad, 0) + 1
			continue
		most = s
		best = g
	best.threw = threw
	best.says = _says(best, w.get("from", []))
	best.erase("threw")
	return best


## Every number his own, within what a house can be.
static func _blank(plan: Dictionary, rng: RandomNumberGenerator, soft: bool) -> Dictionary:
	var g := {"idea": "soft" if soft else "free", "of": "", "and": "", "at": snappedf(rng.randf() * TAU, 0.01), "says": [], "folds": [], "bulbs": [], "lips": [], "broken": 0.0, "petals": 0, "fork": false, "ribs": 0,
		"open": snappedf(rng.randf_range(1.0, 1.8), 0.01), "waves": rng.randi_range(1, 3), "wave": 0.0, "twist": 0.0, "lean": [0.0, 0.0], "point": 0.0, "flat": 0.0, "tip": "none"}
	var way := Vector2.from_angle(rng.randf() * TAU)
	var maybe := func(chance: float, low: float, high: float) -> float: return snappedf(rng.randf_range(low, high), 0.001) if rng.randf() < chance else 0.0
	var p := [1.0]
	if soft:
		for row: Array in [[0.98, 1.07], [0.95, 1.08], [0.9, 1.03], [0.86, 1.0]]:
			p.append(p[-1] * rng.randf_range(row[0], row[1]))
		g.n = rng.randf_range(2.6, 5.5)
		g.flat = rng.randf_range(0.45, 1.0)
		g.high = rng.randf_range(0.55, 1.05)
		for i in rng.randi_range(0, 2):
			g.folds.append([rng.randi_range(2, 3 + i), snappedf(rng.randf_range(0.03, 0.095), 0.001), snappedf(rng.randf() * TAU, 0.01)])
		g.wave = maybe.call(0.45, 0.06, 0.2)
		g.waves = rng.randi_range(1, 2)
		way *= maybe.call(0.3, 0.05, 0.16)
		g.twist = maybe.call(0.3, 0.3, 1.0)
		g.skin = "clean" if rng.randf() < 0.75 else "smooth"
		g.rows = ["ribbon", "ribbon", "ribbon", "great", "band"][rng.randi() % 5]
		g.eye = "ribbon" if g.rows == "ribbon" else ["round", "drop"][rng.randi() % 2]
		g.brims = rng.randf() < 0.75
	else:
		for row: Array in [[0.9, 1.12], [0.8, 1.12], [0.66, 1.1], [0.4, 0.98]]:
			p.append(p[-1] * rng.randf_range(row[0], row[1]))
		g.n = rng.randf_range(2.0, 4.2)
		g.flat = maybe.call(0.3, 0.3, 1.0)
		g.point = maybe.call(0.5, 0.2, 1.0) if g.flat == 0.0 else 0.0
		g.high = rng.randf_range(0.6, 2.0)
		for i in rng.randi_range(0, 3):
			var k := rng.randi_range(2, 7)
			g.folds.append([k, snappedf(rng.randf_range(0.02, 0.3 / k), 0.001), snappedf(rng.randf() * TAU, 0.01)])
		g.wave = maybe.call(0.35, 0.08, 0.26)
		way *= maybe.call(0.35, 0.1, 0.38)
		g.twist = maybe.call(0.4, 0.4, 2.0)
		g.ribs = rng.randi_range(4, 10) if rng.randf() < 0.35 else 0
		g.fork = rng.randf() < 0.5
		g.skin = SKINS[rng.randi() % SKINS.size()]
		g.rows = ROWS[rng.randi() % ROWS.size()]
		g.eye = "ribbon" if g.rows == "ribbon" else EYES[rng.randi() % 4]
		g.tip = ["none", "none", "hole", "spire", "curl", "leaves"][rng.randi() % 6]
		g.brims = rng.randf() < 0.25
		for i in rng.randi_range(1, 3) if rng.randf() < 0.25 else 0:
			g.bulbs.append([snappedf(g.at + i * 2.1 + rng.randf_range(-0.5, 0.5), 0.01), snappedf(rng.randf_range(0.5, 0.92), 0.01), snappedf(rng.randf_range(0.26, 0.46) * (1.0 - 0.18 * i), 0.01)])
	p.append(0.0)
	g.profile = p
	g.lean = [way.x, way.y]
	g.eyes = rng.randi_range(4, 9) + 2 * int(plan.get("rise", 0))
	return g


static func _draft(plan: Dictionary, rng: RandomNumberGenerator, wants: Dictionary) -> Dictionary:
	var g := _blank(plan, rng, wants.get("soft", false))
	var idea: String = wants.get("idea", "")
	var all: Array = wants.get("from", []).duplicate()
	if ROOTS.has(idea):
		g.idea = idea
		var root := _as_shape(idea)
		if all.is_empty():
			all = [root]
		else: # he has seen a real one: that counts more than what the word says
			all[0] = ShapeOf.together(all[0], root)
	elif not all.is_empty():
		g.idea = "thing"
	if not all.is_empty():
		g.of = all[0].of
		_take(g, all[0], rng, 0.95 if g.idea != "thing" or not wants.get("soft", false) else 0.6)
	if all.size() > 1:
		g["and"] = all[1].of
		_take(g, all[1], rng, 0.3)
	if wants.get("broken", false):
		g.broken = snappedf(rng.randf_range(0.3, 0.6), 0.01)
	_settle(plan, g, rng)
	return g


static func _as_shape(idea: String) -> Dictionary:
	var a: Dictionary = ROOTS[idea][0]
	var out := {"of": "", "by": {}, "saw": []}
	for field: String in a:
		match field:
			"lobes":
				if a.lobes > 0:
					out.folds = [[a.lobes, a.deep * 0.5, 0.0]]
			"deep": pass
			"bulbs": out.bumps = [[0.0, 0.72, 0.4], [2.2, 0.85, 0.3]].slice(0, maxi(int(a.bulbs) - 1, 1))
			"high": out.high = (a.high - 0.55) / 0.6
			"lean": out.lean = [a.lean, 0.0]
			_: out[field] = a[field]
	for field: String in ShapeOf.FIELDS:
		if out.has(field):
			out.by[field] = "words"
	return out


## Something of a shape goes into it. Never quite the way it was.
static func _take(g: Dictionary, shape: Dictionary, rng: RandomNumberGenerator, chance: float) -> void:
	for field: String in ShapeOf.FIELDS:
		if not shape.has(field) or rng.randf() > chance:
			continue
		var v: Variant = shape[field]
		var off := rng.randf_range(0.88, 1.14)
		match field:
			"profile":
				for i in range(1, 5):
					g.profile[i] = v[i] * rng.randf_range(0.96, 1.04)
				if not shape.has("flat"):
					g.flat = 0.0
			"folds":
				g.folds = v.map(func(f: Array) -> Array: return [maxi(int(f[0]) + (rng.randi_range(-1, 1) if shape.by.get("folds") == "words" and int(f[0]) > 4 and shape.of == "" else 0), 2), f[1] * off, f[2] + (g.at if shape.by.get("folds") != "model" else 0.0)])
			"bumps":
				g.bulbs = v.map(func(b: Array) -> Array: return [b[0] + (g.at if shape.by.get("bumps") != "model" else 0.0), b[1], b[2] * off])
			"lean": g.lean = [v[0] * off, v[1] * off]
			"high", "wave", "point", "flat": g[field] = float(v) * off
			"n": g.n = float(v)
			"twist": g.twist = v * off * (1.0 if shape.by.get("twist") == "model" or rng.randf() < 0.5 else -1.0)
			"lips": g.brims = true
			"soft": pass
			_: g[field] = v
	if shape.has("eye") and not shape.has("rows") and g.rows == "ribbon":
		g.rows = "band"
	if shape.has("ribs") and not shape.has("fork"):
		g.fork = false
	if int(g.petals) > 0 and shape.has("petals"):
		g.petals = clampi(int(g.petals) + rng.randi_range(-1, 2), 4, 9)


## Makes the parts fit each other.
static func _settle(plan: Dictionary, g: Dictionary, rng: RandomNumberGenerator) -> void:
	var small := minf(plan.area[2], plan.area[3]) * 0.5
	g.tall = snappedf(clampf((plan.manner.high * 0.8 + small * 0.62) * clampf(0.55 + 0.6 * g.high, 0.8, 2.1) * rng.randf_range(0.92, 1.12), 4.2, 11.0) + Blueprint.LOFT * 0.95 * plan.get("rise", 0), 0.1)
	if g.flat > 0.0:
		g.tip = "hole" if g.tip == "hole" and g.flat < 0.8 else ("leaves" if g.tip == "leaves" else "none")
		g.point = 0.0
	if int(g.petals) > 0:
		g.tip = "spire" if g.tip == "spire" else "none"
		g.brims = false
		g.bulbs = []
	if g.eye == "ribbon" and g.rows != "ribbon":
		g.eye = "round"
	elif g.rows == "ribbon":
		g.eye = "ribbon"
	if g.brims:
		_brims(plan, g, rng)
	for i in range(1, 5): # nothing jumps out over somebody's head
		g.profile[i] = clampf(g.profile[i], 0.1, minf(1.3, g.profile[i - 1] + 0.24))
	for i in range(1, 4): # a thin neck gets stronger before anything sits on it
		g.profile[i] = maxf(g.profile[i], minf(maxf(g.profile[i + 1], g.profile[4]) / 1.24, g.profile[i - 1] + 0.24))
	g.small = snappedf(small, 0.01)
	is_sound(g)


## One over the door, one at every floor, and one that holds the roof. Each swings out where the one below doesn't.
static func _brims(plan: Dictionary, g: Dictionary, rng: RandomNumberGenerator) -> void:
	var up: float = maxf(minf(2.85, plan.manner.high) + 0.42, 3.15)
	var last: float = g.tall * (0.88 if g.flat > 0.0 else 0.62)
	var out := rng.randf_range(0.45, 1.25)
	var k := rng.randi_range(1, 3)
	var drift := rng.randf_range(0.4, 1.3) * (1.0 if rng.randf() < 0.5 else -1.0)
	g.lips = []
	while up < last - 1.6 or g.lips.is_empty():
		g.lips.append([up, out * rng.randf_range(0.8, 1.15), k, g.at + drift * g.lips.size()])
		up += 2.95
	if g.flat > 0.0 and last - g.lips[-1][0] > 1.4:
		g.lips.append([last, out * 0.8, k, g.at + drift * g.lips.size()])


## The same, a little different.
static func _nudged(plan: Dictionary, was: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var g := was.duplicate(true)
	for i in rng.randi_range(1, 3):
		match rng.randi() % 7:
			0: g.profile[rng.randi_range(1, 4)] *= rng.randf_range(0.9, 1.1)
			1: g.tall = clampf(g.tall * rng.randf_range(0.88, 1.14), 4.2, 20.0)
			2: g.twist *= rng.randf_range(0.6, 1.4)
			3: g.wave *= rng.randf_range(0.6, 1.4)
			4: g.lean = g.lean.map(func(v: float) -> float: return v * rng.randf_range(0.5, 1.2))
			5:
				if not g.folds.is_empty():
					g.folds[rng.randi() % g.folds.size()][1] *= rng.randf_range(0.6, 1.4)
			6: g.eyes = clampi(int(g.eyes) + rng.randi_range(-2, 2), 2, 16)
	for i in range(1, 5):
		g.profile[i] = clampf(g.profile[i], 0.1, minf(1.3, g.profile[i - 1] + 0.24))
	if not g.lips.is_empty() and absf(g.tall - was.tall) > 0.05:
		_brims(plan, g, rng)
	is_sound(g)
	return g


## From about -2 to 5. Every line is something one can see.
static func judge(plan: Dictionary, g: Dictionary) -> float:
	var small := minf(plan.area[2], plan.area[3]) * 0.5
	var s := 0.0
	# It carries itself: what sticks out has something under it, and it doesn't lean past its own feet.
	for i in range(1, LEVELS.size()):
		var out: float = (g.profile[i] - g.profile[i - 1]) * small / ((LEVELS[i] - LEVELS[i - 1]) * g.tall)
		s -= maxf(out - (0.75 if g.ribs > 0 else 0.35), 0.0) * 4.0
	s -= maxf(Vector2(g.lean[0], g.lean[1]).length() - 0.4, 0.0) * 6.0
	# The outline: one knows it from far away. Not a lump, not a needle.
	var up: float = g.tall / (small * 2.0)
	s += 0.8 - absf(clampf(up, 0.3, 2.4) - (0.95 + 0.35 * plan.get("rise", 0)))
	var says: float = absf(g.profile[1] - g.profile[3]) + absf(g.profile[3] - 0.8) * 1.5 + g.wave * 2.0 + Vector2(g.lean[0], g.lean[1]).length() * 1.5 + 0.5 * int(not g.lips.is_empty())
	for f: Array in g.folds:
		says += f[1] * 2.0
	s += 0.7 * minf(says, 1.0)
	# One thing talks. The others are quiet.
	var loud := int(folded(g) > 0.05) + int(absf(g.twist) > 0.9) + int(g.wave > 0.12) + int(g.skin in ["scales", "cells"]) + int(g.ribs > 5) + int(g.tip in ["curl", "spire"]) + int(g.petals > 0) + int(not g.bulbs.is_empty()) + int(not g.lips.is_empty())
	s += [-0.6, 0.6, 0.8, 0.3, -0.5, -1.2, -1.8, -2.5, -3.0, -3.0][loud]
	# What goes with what.
	s += 0.4 if g.ribs > 0 and g.rows == "band" else 0.0        # a window between each two of them
	s += 0.3 if absf(g.twist) > 0.9 and g.rows == "spiral" else 0.0
	s += 0.5 if g.rows == "ribbon" and not g.lips.is_empty() else 0.0 # glass, brim, glass, brim: that's a rhythm
	s += 0.2 if not g.lips.is_empty() and g.skin in ["clean", "smooth"] else 0.0
	s -= 0.6 if g.ribs > 0 and g.skin in ["scales", "turf"] else 0.0
	s -= 0.8 if g.ribs > 0 and (g.rows == "ribbon" or not g.lips.is_empty()) else 0.0 # they'd cut each other
	s -= 0.5 if g.skin == "turf" and g.tall > 8.0 else 0.0
	s -= 0.9 if g.skin in ["scales", "turf", "cells"] and (g.rows == "ribbon" or g.flat > 0.5 or not g.lips.is_empty()) else 0.0
	s -= 0.8 if g.petals > 0 and (g.ribs > 0 or not g.bulbs.is_empty()) else 0.0
	s -= 0.8 if not g.bulbs.is_empty() and not g.lips.is_empty() else 0.0
	s -= 0.6 if g.eye == "slit" and g.n < 2.4 else 0.0
	s += 0.25 if not g.folds.is_empty() and g.ribs == int(g.folds[0][0]) else 0.0 # a rib in every fold
	# How much of the ground is in it.
	s -= maxf(0.68 - room_in(plan, g), 0.0) * 6.0
	return s


## How deep it goes in and out around itself.
static func folded(g: Dictionary) -> float:
	var out := 0.0
	for f: Array in g.folds:
		if int(f[0]) > 2:
			out += f[1]
	return out


## How much of its area it takes up, 0 to 1.
static func room_in(plan: Dictionary, g: Dictionary) -> float:
	var p := {"area": plan.area, "bent": g}
	var sum := 0.0
	for i in 32:
		sum += Vector2(spot(p, TAU * i / 32.0, 0.0).x, spot(p, TAU * i / 32.0, 0.0).z).length_squared()
	return sum * PI / 32.0 / (plan.area[2] * plan.area[3])


## Not again what stands here already, and least of all the last one.
static func _again(g: Dictionary, before: Array) -> float:
	var out := 0.0
	for i in before.size():
		var b: Dictionary = before[i]
		var same := 0.35 * int(b.skin == g.skin) + 0.35 * int(b.rows == g.rows) + 0.3 * int(b.lips.is_empty() == g.lips.is_empty()) + 0.3 * int((b.ribs > 0) == (g.ribs > 0)) + 0.3 * int((b.flat > 0.0) == (g.flat > 0.0))
		same -= absf(b.profile[3] - g.profile[3]) + absf(b.profile[4] - g.profile[4]) + absf(b.tall - g.tall) * 0.1 + absf(absf(b.twist) - absf(g.twist)) * 0.3 + absf(folded(b) - folded(g)) * 3.0
		out = maxf(out, same * (1.0 if i == before.size() - 1 else 0.6))
	return maxf(out, 0.0)


## What would make it look broken, or be broken. In his words, "" if there's nothing.
static func flaws(plan: Dictionary, g: Dictionary) -> String:
	var p := plan.duplicate()
	p.bent = g
	var small := minf(plan.area[2], plan.area[3]) * 0.5
	# Its weight stands on its own feet.
	var heavy := 0.0
	var off := 0.0
	for i in 12:
		var y: float = g.tall * (i + 0.5) / 12.0
		var w := _wide_at(g, y)
		heavy += w
		off += w * Vector2(g.lean[0], g.lean[1]).length() * pow((i + 0.5) / 12.0, 1.6)
	if off / heavy > 0.17:
		return "would have fallen over"
	for i in range(1, 4): # what's above a waist isn't much wider than the waist
		for j in range(i + 1, 5):
			if g.profile[j] > maxf(g.profile[i] * 1.28, 0.0) and g.profile[i] < 0.9:
				return "had a neck too thin for their head"
	if room_in(plan, g) < 0.56:
		return "had no room in them"
	# The skin goes on from row to row, without a tear, and doesn't go out over the neighbours.
	var half := Vector2(plan.area[2], plan.area[3]) * 0.5
	var rows := _rows_of(p, 0.5)
	var last := PackedVector3Array()
	for k in range(0, rows.size(), 2):
		var line := PackedVector3Array()
		for i in 20:
			var q := spot(p, TAU * i / 20.0, rows[k][0])
			if absf(q.x) > half.x + 1.5 or absf(q.z) > half.y + 1.5:
				return "leaned on the neighbours"
			if not last.is_empty() and q.distance_to(last[i]) > rows[0][1] * 2.0 * 2.1:
				return "tore open when they turned"
			line.append(q)
		last = line
	for d: Array in doors(p):
		for x: float in [-d[2], d[2]]:
			var far := reach(p, d[0], d[1] + x, 1.2)
			if far < 0.0 or half.dot(Blueprint.out_of(d[0]).abs()) - far > 2.6:
				return "had the door in the air"
	var along := 0.0 # somebody wants to put something there
	for i in 48:
		var q := spot(p, TAU * i / 48.0, 1.3)
		var next := spot(p, TAU * (i + 1) / 48.0, 1.3)
		var d := (next - q).abs()
		if half.x - absf(q.x) < 1.5 and d.z > d.x or half.y - absf(q.z) < 1.5 and d.x > d.z:
			along += maxf(d.x, d.z)
	if along < (plan.area[2] + plan.area[3]) * 0.95:
		return "had no wall to put anything at"
	var places := 0
	for run: Array in runs(p):
		places += int((run[2] - run[1] + 0.2) / 1.7)
	if places < 4:
		return "had no wall to put anything at"
	if g.broken == 0.0 and eyes(p, _rows_of(p, 0.48)).size() < 2:
		return "had no eyes"
	for i in g.bulbs.size():
		for j in i:
			if absf(angle_difference(g.bulbs[i][0], g.bulbs[j][0])) * small < (g.bulbs[i][2] + g.bulbs[j][2]) * small * 0.9 and absf(g.bulbs[i][1] - g.bulbs[j][1]) * g.tall < (g.bulbs[i][2] + g.bulbs[j][2]) * small * 1.1:
				return "grew into themselves"
		if g.bulbs[i][2] * small * 1.4 > g.tall * 0.42:
			return "were carried by their own bump"
	return ""


## Something about it should be different. Keeps the rest.
static func changed(plan: Dictionary, words: String, rng: RandomNumberGenerator, from: Array = []) -> Dictionary:
	var g: Dictionary = plan.bent.duplicate(true)
	var asked := wish(words)
	if asked.idea != "" and asked.idea != g.idea or not from.is_empty() or asked["is"] and asked.idea == "" and not (asked.soft and g.idea == "soft") and not (asked.broken and not asked.soft):
		g = think(plan, rng, {"idea": asked.idea, "soft": asked.soft, "broken": asked.broken, "from": from}, [plan.bent])
	elif asked.broken:
		g.broken = clampf(g.broken + 0.35, 0.3, 0.65)
	elif YourWords._has("\\b(?:repair\\w*|fix\\w*|whole|restore\\w*|not (?:so )?(?:broken|ruined))\\b", words):
		g.broken = 0.0
	for row: Array in [["taller|higher|bigger|huge|tall|high|floors?|stor(?:y|ey|ies)", "tall", 1.35], ["lower|shorter|smaller|flatter|less (?:tall|high)", "tall", 0.75], ["twist\\w*|more spiral\\w*|swirl\\w*", "twist", 1.7],
			["wav(?:y|ier)|more flow\\w*|melt\\w*", "wave", 1.8], ["more windows|brighter|more light", "eyes", 1.6], ["less windows|fewer windows|darker", "eyes", 0.5],
			["softer|smoother|rounder|more round(?:ed)?|curvier", "n", 0.7], ["straighter|sharper|less round", "n", 1.4]]:
		if YourWords._has("\\b(?:%s)\\b" % row[0], words):
			g[row[1]] = g[row[1]] * row[2]
			if row[1] == "wave":
				g.wave = clampf(g.wave, 0.12, 0.3)
			elif row[1] == "twist":
				g.twist = clampf(g.twist, 0.9, 3.0) if g.twist >= 0.0 else clampf(g.twist, -3.0, -0.9)
	g.tall = snappedf(clampf(g.tall, 3.8, 20.0), 0.1)
	g.eyes = clampi(int(g.eyes), 1, 16)
	if YourWords._has("\\b(?:no|without|less) (?:brims?|balcon(?:y|ies)|ledges?|lips?)\\b", words):
		g.lips = []
	elif absf(g.tall - plan.bent.tall) > 0.05 and not g.lips.is_empty() or YourWords._has("\\b(?:brims?|balcon(?:y|ies)|ledges?|terraces?)\\b", words):
		_brims(plan, g, rng)
	is_sound(g)
	if g.says.is_empty() or g.idea != plan.bent.idea:
		g.says = _says(g, from)
	return g


static func _says(g: Dictionary, from: Array = []) -> Array:
	var out := []
	var saw: Array = from[0].saw if not from.is_empty() else []
	if g.of != "" and not saw.is_empty():
		out.append("i looked at %s until i knew why it looks like that. %s%s. so that's what this one does, too." % [Feelings.a(g.of.to_lower()), saw[0], ", and " + saw[1] if saw.size() > 1 else ""])
		out.append("it isn't %s. nobody could live in %s. it only knows what %s knows." % [Feelings.a(g.of.to_lower()), Feelings.a(g.of.to_lower()), Feelings.a(g.of.to_lower())])
	elif ROOTS.has(g.idea):
		out.append(ROOTS[g.idea][2])
	elif g.idea == "soft":
		out.append("wind doesn't like corners. eyes don't, either: they stop there. here nothing makes them stop.")
	else:
		out.append("it isn't like anything. i started with the ground and the weight, and asked what else has to be true. not much.")
	if g.broken > 0.0:
		out.append("it's broken on purpose. i built it whole in my head first and then let a few hundred years happen to it. what still stands is what was strong.")
	if g["and"] != "":
		out.append("and there's a little bit of %s in it. they met on my drawing table and got along." % Feelings.a(g["and"].to_lower()))
	if not g.lips.is_empty():
		out.append("the brims go around it like a slow wave, and each one swings out where the one below doesn't. so there's always shade somewhere.")
	if g.rows == "ribbon":
		out.append("the window just keeps going around. why would it stop? the view doesn't.")
	if g.flat > 0.4:
		out.append("the wall doesn't end at the roof. it rolls over and lies down.")
	if folded(g) > 0.05:
		out.append("it goes in and out on the way around. a folded sheet of paper can stand, a flat one can't.")
	if absf(g.twist) > 0.9:
		out.append("it turns while it goes up. so every window looks at a different piece of the city.")
	if g.wave > 0.1:
		out.append("the roof goes up and down. a straight edge would have cut the sky in half, and the sky didn't do anything.")
	if g.ribs > 0:
		out.append("i built the ribs first. they carry it. the skin only keeps the wind out.")
	if absf(g.lean[0]) + absf(g.lean[1]) > 0.25:
		out.append("it leans, but its middle still stands on its feet. i checked with a string and a stone.")
	if g.petals > 0:
		out.append("the petals keep the sun off the walls. they open at the top, because that's where the good weather is.")
	if not g.bulbs.is_empty():
		out.append("the small one%s on it grew there. one room had too many thoughts, so it got another one." % ("s" if g.bulbs.size() > 1 else ""))
	if g.rows == "spiral":
		out.append("the windows climb around it. the light in there walks up the wall all day.")
	if g.tip == "hole":
		out.append("there's a hole at the top. warm air goes out, and the sky gets to look in.")
	var threw: Dictionary = g.get("threw", {})
	if not threw.is_empty():
		var worst: String = threw.keys()[0]
		for bad: String in threw:
			if threw[bad] > threw[worst]:
				worst = bad
		var many: int = threw[worst]
		out.append("i drew %d of them. %s %s. those are under the table now." % [DRAFTS + AGAIN, "one" if many == 1 else str(many), worst.replace("had no room in them", "had no room in it").replace("themselves", "itself").replace("were carried", "was carried").replace("their", "its") if many == 1 else worst])
	else:
		out.append("i drew %d of them, and changed the best one until it stopped getting better." % DRAFTS)
	return out


static func _a(g: Dictionary) -> String:
	if g.of != "":
		return Feelings.a(g.of.to_lower())
	return {"egg": "an egg", "cap": "a mushroom", "cone": "a pine cone", "bone": "a rib cage", "hive": "a beehive", "soft": "a stone from a river", "free": "nothing i know"}.get(g.idea, "a " + g.idea)


## For his log: "... has walls like a shell".
static func told(g: Dictionary) -> String:
	var out := ""
	match g.idea:
		"soft": out = "soft corners everywhere%s" % (", and brims that swing around it" if not g.lips.is_empty() else "")
		"free": out = "a shape that isn't like anything. I made it up"
		"thing": out = "something of %s in how it's shaped" % _a(g)
		_: out = "no corners at all. It's built like %s" % _a(g)
	if g["and"] != "":
		out += ", with a little bit of %s in it" % Feelings.a(g["and"].to_lower())
	return out + (". Half of it is gone, on purpose" if g.broken > 0.0 else "")


## What a question about it gets for an answer, or "".
static func why(plan: Dictionary, said: String, cat := false) -> String:
	var g: Dictionary = plan.get("bent", {})
	if g.is_empty():
		return ""
	if YourWords._has("\\b(?:round|curv\\w+|organic|shape\\w*|corners?|look(?:s)? like|walls?|bent|wobbly|weird)\\b", said):
		return "it looks like %s. i walked around it twice to find the corner where i wanted to sit. there isn't one." % _a(g) if cat else g.says[0]
	if g.ribs > 0 and YourWords._has("\\b(?:ribs?|lines|beams?|branches|bones)\\b", said):
		return "they hold it up. he says it's like in me. i checked and i have some, too." if cat else "i built the ribs first. they carry it. the skin only keeps the wind out."
	if YourWords._has("\\b(?:windows?|eyes?|holes?)\\b", said):
		return "they look like eyes. friendly ones." if cat else "a hole in a bent wall wants to be round. corners are where cracks begin. so no corners in the windows either."
	if g.broken > 0.0 and YourWords._has("\\b(?:broken|ruin\\w*|gone|missing|half|old|crumbl\\w+|wrong|happened)\\b", said):
		return "it was like that when it was new. he did it on purpose. i asked twice." if cat else "it's broken on purpose. what still stands is what was strong. that's the honest part of a house."
	if not g.lips.is_empty() and YourWords._has("\\b(?:brims?|ledges?|balcon\\w+|lines|edges?|rings?)\\b", said):
		return "the edges are for looking at. i tried to get up there. they're for looking at." if cat else "each brim swings out where the one below doesn't. so there's always shade somewhere, and it never looks the same twice when you walk around it."
	if YourWords._has("\\b(?:stands?|hold|fall|safe|stable|stays? up|collapse)\\b", said):
		return "it won't fall. he jumped on it." if cat else g.says[0]
	if YourWords._has("\\b(?:roof|top|tip)\\b", said):
		return "where the wall stops and the roof starts? nobody knows. i asked it." if cat else "there's no roof. the wall just kept going until it met itself."
	return ""


static func is_sound(g: Variant) -> bool:
	if not g is Dictionary:
		return false
	if g.has("lobes") and not g.has("folds"): # from before
		g.merge({"folds": [[g.lobes, g.get("deep", 0.0) * 0.5, g.get("at", 0.0)]] if g.lobes > 0 else [], "lips": [], "flat": 0.0, "broken": 0.0, "of": "", "and": ""}, true)
	if not (ROOTS.has(g.get("idea")) or g.get("idea") in ["thing", "soft", "free"]) or not SKINS.has(g.get("skin")) or not EYES.has(g.get("eye")) or not ROWS.has(g.get("rows")) or not TIPS.has(g.get("tip")) or not g.get("fork") is bool or not g.get("and") is String or not g.get("of") is String:
		return false
	if not Gate.kind_words(g.of) or not Gate.kind_words(g["and"]):
		return false
	var num := func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)
	for key: String in ["n", "wave", "twist", "waves", "ribs", "eyes", "tall", "at", "point", "flat", "petals", "open", "broken"]:
		if not num.call(g.get(key)):
			return false
	if g.has("small") and not num.call(g.small):
		return false
	if not g.get("profile") is Array or g.profile.size() != LEVELS.size() or not g.profile.all(num) or not g.get("lean") is Array or g.lean.size() != 2 or not g.lean.all(num) or not g.get("says") is Array or not g.says.all(func(v: Variant) -> bool: return v is String):
		return false
	var rows := func(all: Variant, long: int, most: int) -> bool: return all is Array and all.size() <= most and all.all(func(v: Variant) -> bool: return v is Array and v.size() == long and v.all(num))
	if not rows.call(g.get("bulbs"), 3, 5) or not rows.call(g.get("folds"), 3, 4) or not rows.call(g.get("lips"), 4, 9):
		return false
	g.point = clampf(g.point, 0.0, 1.0)
	g.flat = clampf(g.flat, 0.0, 1.0)
	g.open = clampf(g.open, 0.0, 2.0)
	g.broken = clampf(g.broken, 0.0, 0.7)
	for key: String in ["waves", "ribs", "eyes", "petals"]:
		g[key] = clampi(int(g[key]), 0, 16)
	g.bulbs = g.bulbs.map(func(v: Array) -> Array: return [v[0], clampf(v[1], 0.2, 1.0), clampf(v[2], 0.15, 0.6)])
	g.profile = g.profile.map(func(v: float) -> float: return snappedf(clampf(v, 0.0, 1.35), 0.001))
	g.profile[0] = 1.0
	g.lean = g.lean.map(func(v: float) -> float: return snappedf(clampf(v, -0.6, 0.6), 0.01))
	var steep := 0.0
	g.folds = g.folds.map(func(f: Array) -> Array: return [clampi(int(f[0]), 2, 12), snappedf(clampf(f[1], 0.0, 0.14), 0.001), snappedf(f[2], 0.01)])
	for f: Array in g.folds:
		steep += f[0] * f[1]
	if steep > 0.46: # deeper, and somebody at the wall couldn't see the next bit of it
		for f: Array in g.folds:
			f[1] = snappedf(f[1] * 0.46 / steep, 0.001)
	g.twist = snappedf(clampf(g.twist, -3.2, 3.2), 0.01)
	g.n = snappedf(clampf(g.n, 2.0, 3.6 if absf(g.twist) > 0.4 else 6.0), 0.01)
	g.wave = snappedf(clampf(g.wave, 0.0, 0.3), 0.001)
	g.tall = snappedf(clampf(g.tall, 3.8, 22.0), 0.1)
	if g.has("small"): # a wave that's steeper than that is a tear
		g.wave = snappedf(minf(g.wave, 0.62 * g.small * maxf(g.profile[3], 0.25) / (g.tall * maxi(g.waves, 1))), 0.001)
	g.lips = g.lips.map(func(v: Array) -> Array: return [snappedf(clampf(v[0], 3.0, g.tall * 0.95), 0.01), snappedf(clampf(v[1], 0.2, 1.3), 0.01), clampi(int(v[2]), 0, 6), snappedf(v[3], 0.01)])
	# How much the folds stick out, so that it still stays inside of its area.
	var most := 1.0
	for i in 64:
		most = maxf(most, _fold_at(g, TAU * i / 64.0))
	g.room = 1.0 / most
	return true


static func _fold_at(g: Dictionary, a: float) -> float:
	var out := 1.0
	for f: Array in g.folds:
		out += f[1] * cos(f[0] * a + f[2])
	return out


# --- Its shape -----------------------------------------------------------------------------

## How wide it is at a height, 1 is at the ground.
static func _wide_at(g: Dictionary, y: float) -> float:
	var t := clampf(y / g.tall, 0.0, 1.0)
	var i := 0
	while i < LEVELS.size() - 2 and t > LEVELS[i + 1]:
		i += 1
	var p: Array = g.profile
	var w: float = (t - LEVELS[i]) / (LEVELS[i + 1] - LEVELS[i])
	var f: float
	if i == LEVELS.size() - 2 and g.flat > 0.0: # it rolls over the edge, and then it's a roof
		var roll := lerpf(0.75, 0.24, g.flat)
		f = p[i] * ((1.0 - roll * (1.0 - sqrt(maxf(1.0 - pow(w / 0.9, 2.0), 0.0)))) if w < 0.9 else (1.0 - roll) * (1.0 - w) * 10.0)
	elif i == LEVELS.size() - 2: # the last bit closes round
		f = lerpf(p[i + 1], p[i], lerpf(sqrt(maxf(1.0 - w * w, 0.0)), 1.0 - w, g.point))
	else:
		var before: float = p[maxi(i - 1, 0)]
		f = cubic_interpolate(p[i], p[i + 1], before, p[i + 2], w)
	if y < LOW:
		f = maxf(f, lerpf(1.0, 0.93, y / LOW))
	elif y < LOW + 1.0: # and no step where that ends
		f = maxf(f, lerpf(0.93, 0.0, pow((y - LOW) / 1.0, 2.0)) if f < 0.93 else 0.0)
	return f


## A spot on the middle of the skin, from the middle of the area.
static func spot(plan: Dictionary, a: float, y: float) -> Vector3:
	var g: Dictionary = plan.bent
	var h := Vector2(plan.area[2], plan.area[3]) * 0.5 - Vector2.ONE * Blueprint.EDGE
	var t := clampf(y / g.tall, 0.0, 1.0)
	var turned: float = g.twist * t
	var round_it := absf(h.x - h.y) < 0.12 * h.x # a long one only turns its folds, or it would stick out
	var b := a - turned if round_it else a
	var c := cos(b)
	var s := sin(b)
	var p := Vector2(c, s) * pow(pow(absf(c) / h.x, g.n) + pow(absf(s) / h.y, g.n), -1.0 / g.n)
	if round_it:
		p = p.rotated(turned)
	if not g.folds.is_empty():
		p *= _fold_at(g, a - turned) * g.room
	var f := _wide_at(g, y)
	p = p * f + Vector2(g.lean[0], g.lean[1]) * minf(h.x, h.y) * pow(t, 1.6)
	var up: float = y * (1.0 + g.wave * cos(g.waves * a + g.at) * smoothstep(0.25, 0.8, t) * minf(f * 1.6, 1.0))
	return Vector3(p.x, up, p.y)


## The skin's own directions there: x along it, y up along it, z out.
static func _on_it(plan: Dictionary, a: float, y: float) -> Basis:
	var e := 0.01
	var tall: float = plan.bent.tall
	var x := (spot(plan, a + e, y) - spot(plan, a - e, y)).normalized()
	var u := (spot(plan, a, minf(y + 0.015, tall)) - spot(plan, a, maxf(y - 0.015, 0.0)))
	u = (u - x * u.dot(x)).normalized()
	if u.length() < 0.5 or x.length() < 0.5:
		return Basis()
	return Basis(-x, u, (-x).cross(u))


## How far out the skin is on one side of the area, across from a spot on the wall line. -1 where it doesn't reach.
static func reach(plan: Dictionary, side: int, t: float, y := 0.0) -> float:
	var out := Blueprint.out_of(side)
	var along := Blueprint.along(side)
	var mid := side * PI * 0.5
	var lo := mid - PI * 0.5
	var hi := mid + PI * 0.5
	var at := func(a: float) -> float:
		var p := spot(plan, a, y)
		return Vector2(p.x, p.z).dot(along)
	if t <= at.call(lo) or t >= at.call(hi):
		return -1.0
	for i in 16:
		var m := (lo + hi) * 0.5
		if at.call(m) < t:
			lo = m
		else:
			hi = m
	var p := spot(plan, (lo + hi) * 0.5, y)
	return Vector2(p.x, p.z).dot(out)


## The same house, looking another way: turned by so much, from +x to +z. For one that is as long as it's wide.
static func turned(from: Dictionary, by: float) -> Dictionary:
	var g := from.duplicate(true)
	for f: Array in g.folds:
		f[2] = fposmod(f[2] - f[0] * by, TAU)
	for b: Array in g.bulbs:
		b[0] = fposmod(b[0] + by, TAU)
	for l: Array in g.lips:
		l[3] = fposmod(l[3] - l[2] * by, TAU)
	var way := Vector2(g.lean[0], g.lean[1]).rotated(by)
	g.lean = [way.x, way.y]
	g.at = fposmod(g.at - g.waves * by, TAU)
	return g


## The narrowest it is down where somebody walks.
static func _inside(plan: Dictionary, side: int, t: float) -> float:
	return minf(reach(plan, side, t, 0.0), reach(plan, side, t, 1.3))


## How much further in the skin is than the edge of the area, over a stretch of a side.
static func inset(plan: Dictionary, side: int, from: float, to: float) -> float:
	var half := Blueprint.area_of(plan).size.dot(Blueprint.out_of(side).abs()) * 0.5 - Blueprint.EDGE
	var most := 0.0
	for i in (7 if to > from else 1):
		var r := _inside(plan, side, lerpf(from, to, i / 6.0))
		most = maxf(most, half - r if r >= 0.0 else half)
	return most


## The ways in: [side, along it, half as wide, how high].
static func doors(plan: Dictionary) -> Array:
	var area := Blueprint.area_of(plan)
	return plan.openings.map(func(o: Array) -> Array:
		var p := Vector2(o[0], o[1])
		var side := Blueprint.side_of(area, p)
		return [side, (p - area.get_center()).dot(Blueprint.along(side)), Blueprint.DOOR * 0.5, minf(2.85, plan.manner.high)])


static func _is_door(all: Array, p: Vector3, more := 0.0) -> bool:
	for d: Array in all:
		var q := Vector2(p.x, p.z)
		if q.dot(Blueprint.out_of(d[0])) > 0.4 and absf(q.dot(Blueprint.along(d[0])) - d[1]) < Blueprint._open_at(p.y - more, -9.0, d[3], d[2], "arch") + more:
			return true
	return false


## The stretches of each side where the skin runs along it, so a thing can stand in front of it: [side, from, to].
static func runs(plan: Dictionary) -> Array:
	var out := []
	var all := doors(plan)
	for side in 4:
		var long := Blueprint.area_of(plan).size.dot(Blueprint.along(side).abs()) * 0.5
		var from := INF
		var t := -long
		while t <= long + 0.01:
			var ok := inset(plan, side, t, t) < 2.3 and not all.any(func(d: Array) -> bool: return d[0] == side and absf(t - d[1]) < d[2])
			if ok and from == INF:
				from = t
			if (not ok or t + 0.25 > long) and from != INF:
				if t - from > 0.6:
					out.append([side, from, t - 0.25])
				from = INF
			t += 0.25
	return out


## The line it draws on the ground, piece by piece, without the doors.
static func ring(plan: Dictionary, y := 0.0, n := 44) -> Array:
	var out := []
	var all := doors(plan)
	for i in n:
		var a := spot(plan, TAU * i / n, y)
		var b := spot(plan, TAU * (i + 1) / n, y)
		if not _is_door(all, Vector3((a.x + b.x) * 0.5, 0.5, (a.z + b.z) * 0.5), -0.15):
			out.append([Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z)])
	return out


## Everything in its area that isn't inside is a bed of plants and stones: nobody walks there. Strips, half a metre each.
static func solids(plan: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var area := Blueprint.area_of(plan)
	var c := area.get_center()
	var edge := area.size * 0.5 - Vector2.ONE * (Blueprint.EDGE - THICK * 0.5)
	var all := doors(plan)
	var n := ceili(edge.y * 2.0 / 0.5)
	for i in n:
		var z0 := -edge.y + edge.y * 2.0 * i / n
		var z1 := -edge.y + edge.y * 2.0 * (i + 1) / n
		for side: int in [0, 2]:
			var way := 1.0 if side == 0 else -1.0
			var from := edge.x
			for z: float in [z0, (z0 + z1) * 0.5, z1]:
				from = minf(from, maxf(_inside(plan, side, z * way), 0.0) - THICK * 0.5) # along() of the left side runs the other way
			from = maxf(from, 0.0)
			if all.any(func(d: Array) -> bool: return d[0] == side and absf((z0 + z1) * 0.5 * way - d[1]) < d[2]):
				continue
			var parts := [[from, edge.x]]
			for d: Array in all: # a way in from the top or the bottom goes through
				if d[0] % 2 == 1 and (z0 + z1) * (1.0 if d[0] == 1 else -1.0) > 0.0:
					var mid: float = d[1] * (-1.0 if d[0] == 1 else 1.0) * way
					var next := []
					for p: Array in parts:
						if mid + d[2] <= p[0] or mid - d[2] >= p[1]:
							next.append(p)
							continue
						if mid - d[2] - p[0] > 0.05:
							next.append([p[0], mid - d[2]])
						if p[1] - mid - d[2] > 0.05:
							next.append([mid + d[2], p[1]])
					parts = next
			for p: Array in parts:
				if p[1] - p[0] > 0.02:
					out.append(Rect2(c + Vector2(p[0] * way, z0), Vector2.ZERO).expand(c + Vector2(p[1] * way, z1)))
	return out


## [middle, size, turned] of each box somebody bumps into.
static func bodies(plan: Dictionary) -> Array:
	var out := []
	for r: Array in ring(plan, 1.2):
		var d: Vector3 = r[1] - r[0]
		out.append([(r[0] + r[1]) * 0.5 + Vector3(0, plan.bent.tall * 0.4, 0), Vector3(d.length() + 0.05, plan.bent.tall * 0.8, THICK), Basis(Vector3.UP, atan2(-d.z, d.x))])
	return out


# --- Blocks --------------------------------------------------------------------------------

static func _put(out: Array, stage: int, at: Vector3, size: Vector3, turned: Basis, color: Color, shade := 0.75, lamp := 0.0) -> void:
	out.append([stage, at, size, color, shade, lamp, false, 0.0, 0, turned.orthonormalized()])


## The skin from the ground to the top, cut into rows of the same height along it: [y in the middle, how tall the row is, metres up along the skin, y where it begins, y where it ends].
static func _rows_of(plan: Dictionary, tall: float) -> Array:
	var g: Dictionary = plan.bent
	var small := minf(plan.area[2], plan.area[3]) * 0.5
	var ys := [0.0]
	var ss := [0.0]
	var n := 160
	for i in range(1, n + 1):
		var y: float = g.tall * (1.0 - pow(1.0 - i / float(n), 1.6)) # finer where it closes
		var d := Vector2((_wide_at(g, y) - _wide_at(g, ys[-1])) * small, y - ys[-1]).length()
		ys.append(y)
		ss.append(ss[-1] + d)
	var many := maxi(roundi(ss[-1] / tall), 4)
	var out := []
	var k := 0
	var edge := 0.0
	for i in many * 2 + 1: # an edge, a middle, an edge
		var s: float = ss[-1] * i / (many * 2.0)
		while k < n - 1 and ss[k + 1] < s:
			k += 1
		var y := lerpf(ys[k], ys[k + 1], clampf((s - ss[k]) / maxf(ss[k + 1] - ss[k], 0.0001), 0.0, 1.0))
		if i % 2 == 1:
			out.append([y, ss[-1] / many, s, edge])
		else:
			edge = y
			if not out.is_empty():
				out[-1].append(y)
	return out


## The windows: [angle, metres up along the skin, half as wide, half as high].
static func eyes(plan: Dictionary, rows: Array) -> Array:
	var g: Dictionary = plan.bent
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.seed) + 5
	var out := []
	var all := doors(plan)
	var end: float = rows[-1][2] + rows[-1][1] * 0.5
	var y_of := func(s: float) -> float: return rows[clampi(int(s / rows[0][1]), 0, rows.size() - 1)][0]
	var could := []
	var many: int = g.eyes
	var w: float = {"almond": 0.85, "drop": 0.62, "round": 0.68, "slit": 0.36, "ribbon": 0.7}[g.eye]
	var h: float = {"almond": 0.62, "drop": 0.95, "round": 0.68, "slit": 1.15, "ribbon": 0.62}[g.eye]
	if g.rows == "great": # one big one across from the door, or over it, and a few small ones
		could.append([all[0][0] * PI * 0.5 + (0.0 if g.tall > 6.5 else PI), 5.0 if g.tall > 6.5 else 2.3, 1.5, 1.35])
	var under := func(s: float, high: float) -> bool: return g.lips.any(func(v: Array) -> bool: return absf(y_of.call(s) - v[0]) < high + 0.42) # a brim would cut it in half
	if g.rows == "ribbon":
		return _ribbons(plan, rows, all, h, y_of, under)
	match g.rows:
		"band":
			var floors := maxi(int((g.tall - 1.6) / 3.0), 1)
			var beat: int = g.ribs if g.ribs > 2 else maxi(many, 5)
			for f in floors:
				for i in beat:
					could.append([(i + 0.5) * TAU / beat + (g.at if g.ribs > 2 else 0.4), 1.9 + f * 2.9, w * (1.0 - 0.12 * f), h * (1.0 - 0.08 * f)])
		"spiral":
			for i in many + 3:
				var t := i / float(many + 2)
				could.append([g.at + i * 1.05 * (1.0 if g.twist >= 0.0 else -1.0), lerpf(1.6, end * 0.72, t), w * lerpf(1.05, 0.7, t), h * lerpf(1.05, 0.7, t)])
		_:
			for i in 60:
				var big := rng.randf_range(0.6, 1.25)
				could.append([rng.randf() * TAU, rng.randf_range(1.5, end * 0.68), w * big, h * big])
	for e: Array in could:
		var y: float = y_of.call(e[1])
		var p := spot(plan, e[0], y)
		if e[1] - e[3] < 0.75 or _is_door(all, Vector3(p.x, maxf(y - e[3], 0.0), p.z), e[2] + 0.55) or _wide_at(g, y) < 0.42 or under.call(e[1], e[3]) or _gone(g, e[0], y + e[3] + 0.5):
			continue
		if out.any(func(o: Array) -> bool: return spot(plan, o[0], y_of.call(o[1])).distance_to(p) < o[2] + e[2] + 0.75):
			continue
		if out.size() < (many + 4 if g.rows != "band" else 40):
			out.append(e)
	return out


## How many metres an angle is from the middle of a window, and the other way around.
static func _off(e: Array, rate: Variant, a: float) -> float:
	var d := angle_difference(e[0], a)
	if rate is float:
		return d * rate
	var i := (d / PI + 1.0) * AROUND
	var k := clampi(int(i), 0, AROUND * 2 - 1)
	return lerpf(rate[k], rate[k + 1], i - k)


static func _there(e: Array, rate: Variant, off: float) -> float:
	if rate is float:
		return e[0] + off / rate
	var k := 0
	while k < AROUND * 2 - 1 and rate[k + 1] < off:
		k += 1
	return e[0] + PI * ((k + clampf((off - rate[k]) / maxf(rate[k + 1] - rate[k], 0.0001), 0.0, 1.0)) / AROUND - 1.0)


## Windows that go around it, one long piece after the other, and stop where there's a door.
static func _ribbons(plan: Dictionary, rows: Array, all: Array, h: float, y_of: Callable, under: Callable) -> Array:
	var g: Dictionary = plan.bent
	var out := []
	var floors: Array = [1.72]
	if not g.lips.is_empty():
		for i in g.lips.size():
			var next: float = g.lips[i + 1][0] if i + 1 < g.lips.size() else g.tall * 0.86
			if next - g.lips[i][0] > 2.1:
				floors.append((g.lips[i][0] + next) * 0.5)
	else:
		for i in range(1, 6):
			floors.append(1.72 + i * 2.95)
	const N := 96
	for f in floors.size():
		var s: float = floors[f]
		for row: Array in rows: # that high up is so far along the skin
			if row[0] <= floors[f]:
				s = row[2]
		var y: float = y_of.call(s)
		if y > g.tall * 0.84 or under.call(s, h) or _wide_at(g, y) < 0.5:
			continue
		var free := []
		for i in N:
			var a := TAU * i / N
			var p := spot(plan, a, y)
			free.append(not _is_door(all, Vector3(p.x, maxf(y - h, 0.0), p.z), 0.75) and not _gone(g, a, y + h + 0.5))
		var from := free.find(false)
		var round_it := from < 0
		from = maxi(from, 0)
		if round_it:
			from = roundi(fposmod(g.at + f * 1.3, TAU) / TAU * N)
		var i := 0
		while i < N:
			var n := 0
			var long := 0.0
			var line := [0.0]
			while i + n < N and free[(from + i + n) % N]:
				long += spot(plan, TAU * (from + i + n) / N, y).distance_to(spot(plan, TAU * (from + i + n + 1) / N, y))
				n += 1
				line.append(long)
			if long > 2.6:
				var pieces := maxi(roundi(long / clampf(plan.area[2] * 0.95, 5.0, 11.0)), 1) # a pillar now and then, or the wall above has nothing to stand on
				for k in pieces:
					var wide := long / pieces - 0.95
					if wide > 1.4:
						var mid := long * (k + 0.5) / pieces
						var at := 0
						while at < n - 1 and line[at + 1] < mid:
							at += 1
						out.append([TAU * (from + i + at + (mid - line[at]) / maxf(line[at + 1] - line[at], 0.001)) / N, s, wide * 0.5, h])
			i += maxi(n, 1)
	return out


## Half the width of a window at a height above its middle.
static func _eye_at(shape: String, w: float, h: float, up: float) -> float:
	var v := up / h
	if absf(v) >= 1.0:
		return -1.0
	match shape:
		"almond": return w * (1.0 - v * v)
		"drop": return w * sqrt(1.0 - v * v) * (1.0 - 0.45 * v)
		"slit": return w * pow(1.0 - absf(v), 0.4)
		"ribbon": return w - h + sqrt(maxf(h * h - up * up, 0.0))
	return w * sqrt(1.0 - v * v)


## A ruin: what was up there isn't anymore. It goes down in steps, the way things break, and lower on one side.
static func _gone(g: Dictionary, a: float, y: float) -> bool:
	if g.broken <= 0.0:
		return false
	return y > g.tall * (1.0 - g.broken * (0.62 + 0.38 * cos(a - g.at)) - 0.05 * sin(roundf(a * 3.5) * 2.3 + g.at) - 0.03 * sin(roundf(a * 9.0) * 1.7))


static func blocks(plan: Dictionary) -> Array:
	var g: Dictionary = plan.bent
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.seed)
	var c: Array = plan.manner.colors.map(func(v: Variant) -> Color: return Manner.quiet(Color(str(v))))
	if g.skin == "turf":
		var green := Color.from_ok_hsl(0.3 + 0.08 * (fposmod(g.at, 1.0) - 0.5), 0.42, 0.52)
		c = [c[0].lerp(green, 0.8), c[1], green.lightened(0.08), c[3]]
	var out := []
	var small := minf(plan.area[2], plan.area[3]) * 0.5
	var rows := _rows_of(plan, clampf(plan.manner.tall, 0.4, 0.52) + maxf(small - 4.0, 0.0) * 0.022)
	var end: float = rows[-1][2] + rows[-1][1] * 0.5
	var all := doors(plan)
	var see := eyes(plan, rows)
	var wide: float = clampf(plan.manner.wide, 0.7, 1.15)
	var step := TAU / FINE
	# How a window's angle turns into metres.
	var rate := []
	for e: Array in see:
		var y: float = rows[clampi(int(e[1] / rows[0][1]), 0, rows.size() - 1)][0]
		if g.eye != "ribbon":
			rate.append(spot(plan, e[0] + 0.02, y).distance_to(spot(plan, e[0] - 0.02, y)) / 0.04)
			continue
		var far := PackedFloat32Array() # a long one goes around bends, so step by step: how many metres from its middle, at each of so many angles
		far.resize(AROUND * 2 + 1)
		for way: int in [-1, 1]:
			var last := spot(plan, e[0], y)
			for i in range(1, AROUND + 1):
				var next := spot(plan, e[0] + way * PI * i / AROUND, y)
				far[AROUND + way * i] = far[AROUND + way * (i - 1)] + way * last.distance_to(next)
				last = next
		rate.append(far)
	for k in rows.size():
		var y: float = rows[k][0]
		var tall: float = rows[k][1]
		var s: float = rows[k][2]
		var line := PackedVector3Array()
		var what := PackedInt32Array() # -2 a door, -1 skin, or which window
		for i in FINE:
			var a := (i + 0.5) * step
			var p := spot(plan, a, y)
			line.append(p)
			var is_it := -2 if _is_door(all, p) or _gone(g, a, y) else -1
			for j in see.size():
				if absf(s - see[j][1]) < see[j][3] and absf(_off(see[j], rate[j], a)) < _eye_at(g.eye, see[j][2], see[j][3], s - see[j][1]) and is_it != -2:
					is_it = j
			what.append(is_it)
		# From one change to the next.
		var begin := 0
		for i in FINE:
			if what[i] != what[i - 1]:
				begin = i
				break
		var i := 0
		while i < FINE:
			var kind := what[(begin + i) % FINE]
			var n := 0
			var long := 0.0
			while i + n < FINE and what[(begin + i + n) % FINE] == kind:
				long += line[(begin + i + n) % FINE].distance_to(line[(begin + i + n + 1) % FINE])
				n += 1
			if kind != -2:
				_stretch(out, plan, (begin + i) * step, n * step, long, y, rows[k], s / end, k, kind >= 0, wide, c, rng)
			i += n
	if g.broken == 0.0:
		_closed(out, plan, rows, c)
	else:
		_rubble(out, plan, all, c, rng)
	_lips(out, plan, all, c, rng)
	_ribs(out, plan, rows, all, see, rate, c)
	_rims(out, plan, rows, see, rate, c)
	_mouths(out, plan, all, c)
	_petals(out, plan, all, c)
	for v: Array in g.bulbs if g.broken == 0.0 else []:
		_bulb(out, plan, v, c)
	_foot(out, plan, c, rng)
	_beds(out, plan, all, c, rng)
	if g.broken == 0.0:
		_tip(out, plan, c, rng)
		_lamps(out, plan, c)
	return out


## A brim around it: a soft lip in three pieces, one on top of the other, and something green on it where it's wide.
static func _lips(out: Array, plan: Dictionary, all: Array, c: Array, rng: RandomNumberGenerator) -> void:
	var g: Dictionary = plan.bent
	for v: Array in g.lips:
		var n := 0
		var long := 0.0
		for i in 24:
			long += spot(plan, TAU * i / 24.0, v[0]).distance_to(spot(plan, TAU * (i + 1) / 24.0, v[0]))
		n = clampi(roundi(long / 0.86), 20, 64)
		var line := []
		for i in n + 1:
			var a := TAU * i / n
			var z := _on_it(plan, a, v[0]).z
			z = Vector3(z.x, 0, z.z).normalized()
			line.append([spot(plan, a, v[0]), z, maxf(v[1] * (0.62 + 0.38 * cos(v[2] * a + v[3])) if v[2] > 0 else v[1], 0.16)])
		for i in n:
			var a := TAU * (i + 0.5) / n
			if _gone(g, a, v[0] + 0.3):
				continue
			var p: Vector3 = (line[i][0] + line[i + 1][0]) * 0.5
			var z: Vector3 = (line[i][1] + line[i + 1][1]).normalized()
			var far: float = (line[i][2] + line[i + 1][2]) * 0.5
			var q: Vector3 = line[i + 1][0] + line[i + 1][1] * line[i + 1][2] - line[i][0] - line[i][1] * line[i][2]
			var x := q.normalized()
			var out_there := x.cross(Vector3.UP).normalized()
			if out_there.dot(z) < 0.0:
				out_there = -out_there
				x = -x
			var up_there := out_there.cross(x) # it goes up and down with the wave
			if up_there.y < 0.0:
				x = -x
				up_there = -up_there
			var b := Basis(x, up_there, out_there)
			var wide := q.length() + 0.05
			var color: Color = c[1].lightened(0.08)
			_put(out, 4, p + z * (far * 0.5 - 0.1), Vector3(wide, 0.26, far + 0.2), b, color, 0.9)
			_put(out, 4, p + z * (far * 0.5 - 0.16), Vector3(wide, 0.44, maxf(far + 0.02, 0.1)), b, color, 0.86)
			_put(out, 4, p + z * (far - 0.02), Vector3(wide, 0.2, 0.2), b * Basis(Vector3.RIGHT, PI * 0.25), color, 0.93)
			if far > 0.55 and plan.manner.green > 0.4 and rng.randf() < 0.3 and g.broken < 0.1:
				var big := rng.randf_range(0.26, 0.5)
				_put(out, 6, p + z * (far - 0.3) + Vector3(0, 0.2 + big * 0.35, 0), Vector3(big, big * 0.8, big), Basis(Vector3.UP, rng.randf() * TAU), Color.from_ok_hsl(0.33 + rng.randf_range(-0.04, 0.05), 0.4, rng.randf_range(0.42, 0.58)), 0.8)


## What came down lies where it fell: at the foot of the side that's gone. Nobody clears it away, but the way in stays free.
static func _rubble(out: Array, plan: Dictionary, all: Array, c: Array, rng: RandomNumberGenerator) -> void:
	var g: Dictionary = plan.bent
	for i in 34:
		var a: float = g.at + rng.randf_range(-1.0, 1.0) * rng.randf_range(0.3, 1.5)
		var p := spot(plan, a, 0.0)
		var z := Vector3(p.x, 0, p.z).normalized()
		var big := rng.randf_range(0.25, 0.7)
		var at := p + z * rng.randf_range(-0.25, 0.4)
		if _is_door(all, Vector3(at.x, 0.5, at.z), 0.9):
			continue
		_put(out, 6, Vector3(at.x, big * 0.28 + maxf(rng.randf_range(-0.3, 0.35), 0.0), at.z), Vector3(big * 1.3, big * 0.7, big * 0.9), Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))), c[0].lerp(c[1], rng.randf() * 0.6).darkened(0.1), 0.66)
	for i in 12: # and what grows where nobody walks anymore
		var a: float = g.at + rng.randf_range(-1.8, 1.8)
		var p := spot(plan, a, 0.0)
		var z := Vector3(p.x, 0, p.z).normalized()
		if _is_door(all, Vector3(p.x, 0.5, p.z), 0.9):
			continue
		for k in rng.randi_range(2, 7):
			var y := k * 0.42 + 0.2
			if _gone(g, a, y + 0.4):
				break
			_put(out, 6, spot(plan, a + sin(k * 1.7) * 0.03, y) + z * 0.18, Vector3(0.42, 0.48, 0.2) * rng.randf_range(0.8, 1.3), _on_it(plan, a, y), Color.from_ok_hsl(0.34 + rng.randf_range(-0.03, 0.03), 0.4, rng.randf_range(0.38, 0.52)), 0.72)


## One stretch of a row: skin, or glass.
static func _stretch(out: Array, plan: Dictionary, from: float, over: float, long: float, y: float, edges: Array, t: float, row: int, glass: bool, wide: float, c: Array, rng: RandomNumberGenerator) -> void:
	var g: Dictionary = plan.bent
	var n := maxi(roundi(long / (wide if not glass else 0.7)), 1)
	var off := 0.5 if row % 2 == 1 and over > TAU - 0.1 else 0.0
	for i in n:
		var a := from + over * (i + 0.5 + off) / n
		var b := _on_it(plan, a, y)
		var p := spot(plan, a, y)
		var tall := spot(plan, a, edges[3]).distance_to(spot(plan, a, edges[4])) # where the roof goes up in a wave they're further apart
		var size := Vector3(spot(plan, a - over * 0.5 / n, y).distance_to(spot(plan, a + over * 0.5 / n, y)) + 0.12, tall + 0.1, THICK)
		if glass:
			_put(out, 3, p - b.z * 0.07, Vector3(size.x, size.y, 0.07), b, Blueprint.GLOW.lerp(c[3], 0.12 + 0.3 * float((row + i) % 2)), 0.9, 0.8)
			continue
		var color: Color = c[0]
		match g.skin:
			"clean": # hardly anything: the shape does the talking
				color = c[0].lerp(c[1], 0.45).lightened(0.1).lerp(c[2], smoothstep(0.0, 1.0, t) * 0.18)
			"bands":
				var band := sin(y * 2.3 + sin(a * 2.0 + g.at) * 1.1 + sin(a * 3.0) * 0.5)
				color = c[0].lerp(c[1], smoothstep(0.1, 0.5, band) * 0.75).lerp(c[3], smoothstep(0.86, 0.94, band) * 0.6)
			"scales":
				color = c[0].lerp(c[2], clampf(t * 1.25 + rng.randf_range(-0.16, 0.16), 0.0, 1.0))
			"cells":
				color = c[0].lerp(c[1], rng.randf() * 0.5).lerp(c[2], smoothstep(0.55, 0.95, t) * 0.5)
				if rng.randf() < 0.05:
					color = c[3]
			_:
				var patch := sin(p.x * 0.7 + g.at) * sin(p.y * 0.9 + p.z * 0.4) + 0.5 * sin(p.z * 1.1 - p.x * 0.5 + g.at * 3.0) # wide and soft, like on a stone
				color = c[0].lerp(c[1], clampf(0.18 + patch * 0.32, 0.0, 0.6)).lerp(c[2], smoothstep(0.45, 1.0, t) * 0.75)
		var shade := 0.72 + rng.randf_range(-0.04, 0.04) + 0.1 * t
		if g.skin == "scales": # each leans over the one below
			b = b * Basis(Vector3.RIGHT, -0.24)
			size = Vector3(maxf(size.x - 0.07, 0.05), size.y + 0.13, size.z)
			size.z = 0.17
		elif g.skin == "cells":
			p += b.z * rng.randf_range(-0.03, 0.08)
			size = Vector3(maxf(size.x - 0.05, 0.05), size.y - 0.03, size.z)
		_put(out, 2 if t < 0.55 else 5, p, size, b, color, shade)
		if g.skin == "turf" and t > 0.12 and rng.randf() < 0.16: # what grows on it
			_put(out, 6, p + b.z * 0.2, Vector3(0.28, 0.3, 0.28) * rng.randf_range(0.6, 1.2), Basis(Vector3.UP, rng.randf() * TAU), c[2].darkened(0.12) if rng.randf() < 0.75 else c[3].lightened(0.15), 0.8)


## Where the rows have met.
static func _closed(out: Array, plan: Dictionary, rows: Array, c: Array) -> void:
	var g: Dictionary = plan.bent
	var y: float = rows[-1][0]
	var p := (spot(plan, 0.0, g.tall) + spot(plan, PI, g.tall)) * 0.5
	var r := spot(plan, 0.0, y).distance_to(spot(plan, PI, y)) * 0.5
	if g.tip == "hole":
		for i in 3: # a lid of glass, like slices
			_put(out, 3, p + Vector3(0, -0.02 - i * 0.004, 0), Vector3(r * 1.75, 0.06, r * 0.72), Basis(Vector3.UP, i * PI / 3.0), Blueprint.GLOW.lerp(c[3], 0.15), 0.9, 0.7)
		for i in 10:
			var a := i * TAU / 10.0
			_put(out, 5, p + Vector3(cos(a) * r, 0.05, sin(a) * r), Vector3(r * 0.68, 0.26, 0.24), Basis(Vector3.UP, -a - PI * 0.5), c[1], 0.8)
		return
	for i in 2:
		_put(out, 5, p + Vector3(0, -0.05 - i * 0.01, 0), Vector3(r * 1.5, 0.2, r * 1.5), Basis(Vector3.UP, i * PI * 0.25), c[0].lerp(c[2], 0.75), 0.84)


static func _is_open(plan: Dictionary, a: float, s: float, p: Vector3, all: Array, see: Array, rate: Array, more: float) -> bool:
	if _is_door(all, p, more):
		return true
	for j in see.size():
		if absf(s - see[j][1]) < see[j][3] + more and absf(_off(see[j], rate[j], a)) < _eye_at(plan.bent.eye, see[j][2] + more, see[j][3] + more, s - see[j][1]):
			return true
	return false


## What carries it. Thick at the ground, and it splits where it gets heavy.
static func _ribs(out: Array, plan: Dictionary, rows: Array, all: Array, see: Array, rate: Array, c: Array) -> void:
	var g: Dictionary = plan.bent
	if g.ribs <= 0:
		return
	var end: float = rows[-1][2]
	var split := 0.42 if g.fork else 2.0
	for i in int(g.ribs):
		for arm: float in ([-1.0, 1.0] if g.fork else [0.0]):
			var last := Vector3.INF
			for row: Array in rows:
				var t: float = row[2] / end
				if t > 0.93 or arm == 1.0 and t < split or g.broken > 0.0 and t > 1.0 - g.broken * 0.5: # they're the last thing that falls
					continue
				var a: float = g.at + i * TAU / g.ribs + g.twist * (row[0] / g.tall) + arm * maxf(t - split, 0.0) * 1.15 * PI / g.ribs / (1.0 - split)
				var b := _on_it(plan, a, row[0])
				var p := spot(plan, a, row[0]) + b.z * 0.04
				if last != Vector3.INF and not _is_open(plan, a, row[2], p, all, see, rate, 0.2):
					var up := (p - last).normalized()
					var x := up.cross(b.z).normalized()
					var fat := lerpf(0.42, 0.2, t) * (0.8 if t > split else 1.0)
					_put(out, 1, (p + last) * 0.5, Vector3(fat, p.distance_to(last) + 0.1, 0.54), Basis(x, up, x.cross(up)), c[1].lerp(c[3], 0.25), 0.88)
				last = p


## A soft edge around every window.
static func _rims(out: Array, plan: Dictionary, rows: Array, see: Array, rate: Array, c: Array) -> void:
	var tall: float = rows[0][1]
	var y_of := func(s: float) -> float:
		var k := clampf(s / tall - 0.5, 0.0, rows.size() - 1.001)
		return lerpf(rows[int(k)][0], rows[int(k) + 1][0], fposmod(k, 1.0))
	for j in see.size():
		var e: Array = see[j]
		var line := PackedVector3Array()
		if plan.bent.eye == "ribbon": # along the bottom, around the end, back along the top
			var far: float = e[2] - e[3]
			var along := maxi(roundi(far * 2.0 / 0.6), 1)
			for half: float in [-1.0, 1.0]:
				for i in along:
					line.append(spot(plan, _there(e, rate[j], half * far * (1.0 - 2.0 * i / along)), y_of.call(e[1] + half * e[3])))
				for i in 5:
					var q := PI * i / 5.0
					line.append(spot(plan, _there(e, rate[j], -half * (far + sin(q) * e[3])), y_of.call(e[1] + half * cos(q) * e[3])))
		var n := clampi(roundi((e[2] + e[3]) * 9.0), 10, 26) if line.is_empty() else 0
		for i in n:
			var q := i * TAU / n
			var up: float = sin(q) * e[3] * 0.999
			var w: float = maxf(_eye_at(plan.bent.eye, e[2], e[3], up), 0.0) * signf(cos(q)) if absf(cos(q)) > 0.01 else 0.0
			line.append(spot(plan, _there(e, rate[j], w), y_of.call(e[1] + up)))
		n = line.size()
		for i in n:
			var p := (line[i] + line[(i + 1) % n]) * 0.5
			var d := line[(i + 1) % n] - line[i]
			if d.length() < 0.02:
				continue
			var z := _on_it(plan, atan2(p.z, p.x) if plan.bent.eye == "ribbon" and Vector2(plan.bent.lean[0], plan.bent.lean[1]).length() < 0.2 else e[0], y_of.call(e[1])).z
			var x := d.normalized()
			z = (z - x * z.dot(x)).normalized()
			_put(out, 3, p + z * 0.02, Vector3(d.length() + 0.1, 0.15, 0.46), Basis(x, z.cross(x), z), c[1].lightened(0.06), 0.9)


## A door is a mouth: a thick soft lip, further out than the skin.
static func _mouths(out: Array, plan: Dictionary, all: Array, c: Array) -> void:
	for d: Array in all:
		var line := []
		var top: float = d[3]
		var r: float = minf(d[2], top * 0.5)
		for i in 4:
			line.append(Vector2(-d[2], (top - r) * i / 3.0))
		for i in range(1, 9):
			var q := PI - i * PI / 8.0
			line.append(Vector2(cos(q) * d[2], top - r + sin(q) * r))
		for i in range(1, 4):
			line.append(Vector2(d[2], (top - r) * (1.0 - i / 3.0)))
		var o := Blueprint.out_of(d[0])
		var s := Blueprint.along(d[0])
		var half := Blueprint.area_of(plan).size.dot(o.abs()) * 0.5
		var far := []
		for p: Vector2 in line:
			var f := reach(plan, d[0], d[1] + p.x, p.y)
			far.append(clampf(f + 0.16, 0.0, half + 0.25) if f >= 0.0 else half - 0.5)
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var m := (a + b) * 0.5
			var at: Vector2 = s * (d[1] + m.x) + o * (far[i] + far[i + 1]) * 0.5
			var x := Vector3(s.x * (b.x - a.x), b.y - a.y, s.y * (b.x - a.x)).normalized()
			var z := Vector3(o.x, 0, o.y)
			var y := z.cross(x)
			_put(out, 3, Vector3(at.x, m.y, at.y) + y * 0.1, Vector3(a.distance_to(b) + 0.12, 0.3, 0.62), Basis(x, y, z), c[3].lerp(c[1], 0.45) if i % 2 == 0 else c[1], 0.86)
		var above: Vector2 = s * d[1] + o * (far[line.size() / 2] + 0.36)
		_put(out, 6, Vector3(above.x, top + 0.12, above.y), Vector3(0.24, 0.24, 0.16), Basis(Vector3.UP, atan2(o.x, o.y)), Blueprint.GLOW, 1.0, 1.0)


## Leaves around it that stand close at the ground and open at the top.
static func _petals(out: Array, plan: Dictionary, all: Array, c: Array) -> void:
	var g: Dictionary = plan.bent
	if g.petals <= 0:
		return
	var small := minf(plan.area[2], plan.area[3]) * 0.5
	for ring_of in 2: # the inner ones are taller and stand in the gaps
		var top: float = g.tall * (0.74 if ring_of == 0 else 0.98)
		var opens: float = g.open * small * (0.36 if ring_of == 0 else 0.22)
		var at := func(mid: float, off: float, t: float) -> Vector3: # off: -1 and 1 are its edges
			var wide: float = PI / g.petals * (1.12 if ring_of == 0 else 0.8) * pow(sin(PI * clampf(0.3 + 0.7 * t, 0.0, 1.0)), 0.65) # from a broad foot to a tip
			var a := mid + wide * off
			var skin := spot(plan, a, top * t)
			return skin + Vector3(cos(mid), 0, sin(mid)) * (opens * pow(t, 3.2)) + Vector3(cos(a), 0, sin(a)) * (0.18 + 0.08 * (1 - ring_of) + 0.14 * (1.0 - off * off))
		for i in int(g.petals):
			var mid: float = g.at + (i + 0.5 * ring_of) * TAU / g.petals
			var line := [0.0]
			while line[-1] < 1.0: # even steps along it, however far it leans out
				var t: float = line[-1]
				line.append(minf(t + 0.5 / maxf(at.call(mid, 0.0, minf(t + 0.02, 1.0)).distance_to(at.call(mid, 0.0, t)) / (minf(t + 0.02, 1.0) - t), 1.0), 1.0))
			for k in line.size() - 1:
				var t: float = (line[k] + line[k + 1]) * 0.5
				var parts := clampi(roundi(at.call(mid, -1.0, t).distance_to(at.call(mid, 1.0, t)) / 0.85), 1, 6)
				for j in parts:
					var l: Vector3 = at.call(mid, j * 2.0 / parts - 1.0, t)
					var m: Vector3 = at.call(mid, (j + 1) * 2.0 / parts - 1.0, t)
					var off := (j + 0.5) * 2.0 / parts - 1.0
					var low: Vector3 = at.call(mid, off, line[k])
					var high: Vector3 = at.call(mid, off, line[k + 1])
					if _is_door(all, (low + high) * 0.5, 0.4):
						continue
					var x := (l - m).normalized()
					var u := high - low
					u = (u - x * u.dot(x)).normalized()
					_put(out, 5, (low + high) * 0.5, Vector3(l.distance_to(m) + 0.06, low.distance_to(high) + 0.07, 0.15), Basis(x, u, x.cross(u)), c[0].lerp(c[3], 0.25 + 0.6 * t).lightened(0.05 * ring_of), 0.76 + 0.12 * t)


## A smaller one that grew out of the big one, with its own window.
static func _bulb(out: Array, plan: Dictionary, v: Array, c: Array) -> void:
	var g: Dictionary = plan.bent
	var r: float = minf(plan.area[2], plan.area[3]) * 0.5 * v[2]
	var y: float = maxf(g.tall * v[1], 3.3 + r)
	var skin := spot(plan, v[0], minf(y, g.tall * 0.97))
	var way := _on_it(plan, v[0], minf(y, g.tall * 0.9)).z
	var flat := Vector3(way.x, 0, way.z).normalized()
	var m := Vector3(skin.x, y, skin.z) - flat * r * 0.04 # it grew out of it, so half of it is still in there
	var high := r * 1.2
	var rows := maxi(roundi(PI * r / 0.42), 6)
	for k in rows:
		var q := PI * (k + 0.5) / rows - PI * 0.5
		var w := cos(q) * r
		var n := maxi(roundi(TAU * w / 0.62), 4)
		for i in n:
			var a := (i + 0.5 * (k % 2)) * TAU / n
			var d := Vector3(cos(a) * cos(q), sin(q), sin(a) * cos(q))
			var tall := high * (1.0 if q < 0.0 else 1.45) # an egg, not a ball
			var p := m + d * Vector3(r, tall, r)
			if p.y < g.tall and _is_in(plan, p, 0.25):
				continue
			var z := (d / Vector3(r, tall, r)).normalized()
			var x := Vector3.UP.cross(z).normalized()
			var size := Vector3(TAU * w / n + 0.06, PI * (r + tall) * 0.52 / rows + 0.06, 0.2)
			var off := Vector2(angle_difference(a, atan2(flat.z, flat.x)) * r, sin(q) * tall).length()
			if off < r * 0.5:
				_put(out, 5, p - z * 0.05, size, Basis(x, z.cross(x), z), Blueprint.GLOW, 0.9, 0.8)
			else:
				_put(out, 5, p, size, Basis(x, z.cross(x), z), c[0].lerp(c[3], 0.4).lerp(c[2], 0.25 + 0.3 * sin(q)), 0.78)
	var eye := r * 0.52
	var side := Vector3.UP.cross(flat)
	for i in 14: # and the edge of its window
		var q := (i + 0.5) * TAU / 14.0
		var up := sin(q) * eye
		var out_there := cos(q) * eye
		var deep := sqrt(maxf(1.0 - pow(out_there / r, 2.0) - pow(up / (high * (1.0 if up < 0.0 else 1.45)), 2.0), 0.05)) * r
		var x := (side * -sin(q) + Vector3.UP * cos(q)).normalized()
		_put(out, 5, m + side * out_there + Vector3.UP * up + flat * (deep + 0.05), Vector3(eye * TAU / 14.0 + 0.08, 0.15, 0.3), Basis(x, flat.cross(x), flat), c[1].lightened(0.06), 0.9)


## Is that inside of the skin, by more than this much?
static func _is_in(plan: Dictionary, p: Vector3, more: float) -> bool:
	var g: Dictionary = plan.bent
	var a := spot(plan, 0.0, p.y)
	var b := spot(plan, PI, p.y)
	var c := (a + b) * 0.5
	var q := atan2(p.z - c.z, p.x - c.x)
	var at := spot(plan, q, p.y)
	return Vector2(p.x - c.x, p.z - c.z).length() < Vector2(at.x - c.x, at.z - c.z).length() - more


## It doesn't stand on the ground, it comes out of it.
static func _foot(out: Array, plan: Dictionary, c: Array, rng: RandomNumberGenerator) -> void:
	for r: Array in ring(plan, 0.0, 40):
		var d: Vector3 = r[1] - r[0]
		var x := d.normalized()
		var z := x.cross(Vector3.UP)
		if z.dot(r[0]) < 0.0:
			z = -z
		var b := Basis(x, Vector3.UP, x.cross(Vector3.UP)) * Basis(Vector3.RIGHT, 0.5 if x.cross(Vector3.UP).dot(z) < 0.0 else -0.5)
		_put(out, 0, (r[0] + r[1]) * 0.5 + z * 0.12 + Vector3(0, 0.14, 0), Vector3(d.length() + 0.12, rng.randf_range(0.42, 0.6), 0.3), b, c[1].darkened(0.28), 0.56)


static func _tip(out: Array, plan: Dictionary, c: Array, rng: RandomNumberGenerator) -> void:
	var g: Dictionary = plan.bent
	var p := (spot(plan, 0.0, g.tall) + spot(plan, PI, g.tall)) * 0.5
	match g.tip:
		"spire":
			for i in 7:
				var w := lerpf(0.55, 0.1, i / 6.0)
				_put(out, 6, p + Vector3(sin(i * 0.5) * 0.06, 0.12 + i * 0.3, 0), Vector3(w, 0.34, w), Basis(Vector3.UP, i * 0.42), c[2].lerp(c[3], i / 6.0), 0.86)
			_put(out, 6, p + Vector3(0.0, 2.28, 0), Vector3(0.2, 0.2, 0.2), Basis(Vector3.UP, 0.6), Blueprint.GLOW, 1.0, 1.0)
		"curl": # it goes on turning after there's no more house
			var way := Vector3(cos(g.at), 0, sin(g.at))
			var at := p
			var lean := PI * 0.5
			for i in 16:
				var w := lerpf(0.62, 0.16, i / 15.0)
				var d := way * cos(lean) + Vector3.UP * sin(lean)
				var side := Vector3.UP.cross(way)
				_put(out, 6, at + d * w * 0.4, Vector3(w, w * 0.95, w * 0.9), Basis(side.cross(d) * -1.0, d, side), c[2].lerp(c[3], i / 18.0), 0.86)
				at += d * w * 0.74
				lean -= 0.12 + i * 0.036
		"leaves":
			for i in 22:
				var q := rng.randf() * TAU
				var far := sqrt(rng.randf()) * minf(g.tall * 0.2, 1.7)
				_put(out, 6, p + Vector3(cos(q) * far, rng.randf_range(0.1, 0.9) - far * 0.3, sin(q) * far), Vector3(0.7, 0.45, 0.7) * rng.randf_range(0.6, 1.2), Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)),
					Color.from_ok_hsl(0.32 + rng.randf_range(-0.03, 0.05), 0.42, rng.randf_range(0.42, 0.6)), 0.8)


## The leftover corners of its place: stones and low green things, so the ground belongs to it.
static func _beds(out: Array, plan: Dictionary, all: Array, c: Array, rng: RandomNumberGenerator) -> void:
	var half := Blueprint.area_of(plan).size * 0.5
	var green: float = plan.manner.green
	var x := -half.x + 0.45
	while x < half.x - 0.3:
		var z := -half.y + 0.45
		while z < half.y - 0.3:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2))
			z += 0.8
			var side := 0 if p.x > 0.0 else 2
			var r := reach(plan, side, p.dot(Blueprint.along(side)), 0.3)
			if absf(p.x) - r < 0.55 or all.any(func(d: Array) -> bool: return p.dot(Blueprint.out_of(d[0])) > 0.0 and absf(p.dot(Blueprint.along(d[0])) - d[1]) < d[2] + 0.4):
				continue
			var end := reach(plan, 1 if p.y > 0.0 else 3, p.dot(Blueprint.along(1 if p.y > 0.0 else 3)), 0.3)
			if absf(p.y) - end < 0.55:
				continue
			var turn := Basis(Vector3.UP, rng.randf() * TAU)
			if rng.randf() < 0.25 + green * 0.6:
				var big := rng.randf_range(0.5, 1.0)
				var leaf := Color.from_ok_hsl(0.33 + rng.randf_range(-0.05, 0.05), 0.4, rng.randf_range(0.4, 0.58))
				_put(out, 6, Vector3(p.x, big * 0.3, p.y), Vector3(big, big * 0.62, big), turn, leaf, 0.76)
				_put(out, 6, Vector3(p.x, big * 0.66, p.y), Vector3(big, big * 0.5, big) * 0.66, turn * Basis(Vector3.UP, 0.7), leaf.lightened(0.1), 0.82)
				if rng.randf() < 0.3:
					_put(out, 6, Vector3(p.x, big * 0.98, p.y), Vector3.ONE * 0.17, turn, c[3].lightened(0.2), 0.95)
			else:
				var big := rng.randf_range(0.35, 0.85)
				_put(out, 6, Vector3(p.x, big * 0.22, p.y), Vector3(big, big * 0.55, big * 0.8), turn * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), c[1].darkened(0.22), 0.66)
		x += 0.8


## Drops of light on strings, from the highest point.
static func _lamps(out: Array, plan: Dictionary, c: Array) -> void:
	var g: Dictionary = plan.bent
	var p := (spot(plan, 0.0, g.tall) + spot(plan, PI, g.tall)) * 0.5
	for i in 3:
		var a: float = g.at + i * TAU / 3.0
		var low: float = maxf(g.tall * 0.5, 2.9) + i * 0.45
		var at := Vector3(p.x * 0.6 + cos(a) * 0.5, 0, p.z * 0.6 + sin(a) * 0.5)
		var high: float = g.tall * 0.95
		_put(out, 6, at + Vector3(0, (low + high) * 0.5, 0), Vector3(0.04, high - low, 0.04), Basis(), c[1].darkened(0.4), 0.5)
		_put(out, 6, at + Vector3(0, low, 0), Vector3(0.26, 0.36, 0.26), Basis(Vector3.UP, a), Blueprint.GLOW, 1.0, 1.0)
