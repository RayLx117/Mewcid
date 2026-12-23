class_name Grown
extends RefCounted
## Houses without corners. One skin that is wall and roof at once, bent the way things are that nobody drew: shells, eggs, buds,
## bones, dunes. He starts from how such a thing holds itself up, mixes two of them, draws a stack and keeps the one that stands
## best and still looks like somebody lives in it.
##
## In a plan: "bent": {"idea", "and": what else is in it, "n": 2 is an oval, 4 nearly a square, "lobes", "deep", "at": where they begin,
## "profile": how wide it is at each of LEVELS, "tall": metres, "twist", "wave", "waves", "lean": [x, z], "skin", "ribs", "fork", "eye", "eyes", "rows",
## "tip", "point": 0 closes round, 1 to a point, "bulbs": [[angle, how far up, how wide], ...] smaller ones that grow out of it, "petals", "open", "says"}.
## A spot on the skin is (a, s): the angle around the middle, and how many metres up along the skin.

const LEVELS := [0.0, 0.25, 0.5, 0.72, 0.9, 1.0]
const SKINS := ["smooth", "bands", "scales", "cells", "turf"]
const EYES := ["almond", "drop", "round", "slit"]
const ROWS := ["band", "spiral", "scatter", "great"]
const TIPS := ["none", "hole", "spire", "curl", "leaves"]
const DRAFTS := 24
const FINE := 220              # steps around
const LOW := 2.3               # below that nobody should have to duck
const THICK := 0.24

## What he knows about things that grew: [what they are made of, words for it on a page or from you, why it holds].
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
		"waves?|wavy|flow\\w*|curv(?:y|ed|es|ing)|curvilinear|fluid|dunes?|undulat\\w+|streamlin\\w+|rippl\\w+|melt\\w*", "a wavy sheet is stiff and a flat one flops. try it with paper. i did. a lot."],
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
const ANY := "organic\\w*|natural(?:ly)? shaped?|nature-?inspired|bio(?:mimicry|mimetic|philic)|grown|alive|living (?:building|house|thing)|not (?:so )?(?:square|boxy)|no(?:t? any)? corners|(?:without|less) corners|less (?:square|boxy)|free-?form|weird(?:ly)? shaped|unusual shape|expressionis[tm]\\w*|deconstructiv\\w+|parametric\\w*|futuris\\w+|alien"
const NOT := "square|boxy|box|rectangular|straight(?: walls)?|normal walls|with corners|angular|blocky"


## What the words want: {"is": they want one like this, "idea": which, or "", "not": they want corners}.
static func wish(words: String) -> Dictionary:
	var said := words.to_lower()
	var cut := YourWords._has("^(.*?)(?:\\b(?:for|about|with|where|that's for|full of)\\b|$)", said) # a house for a snail isn't one like a snail
	var mine := cut.get_string(1) if cut else said
	var like := YourWords._has("\\b(?:like|shaped like|looks? like|as|inspired by)\\b(.*)$", said)
	if like:
		mine += " " + like.get_string(1)
	var out := {"is": YourWords._has("\\b(?:%s)\\b" % ANY, said) != null, "idea": "", "not": false}
	var first := 9999
	var long := 0
	for key: String in ROOTS:
		var m := YourWords._has("\\b(?:%s)(?:[- ](?:shaped|like))?\\b" % ROOTS[key][1], mine)
		if m and (m.get_start() < first or m.get_start() == first and m.get_string().length() > long): # "a twisted tower" says more than "twisted"
			first = m.get_start()
			long = m.get_string().length()
			out.idea = key
			out["is"] = true
	if not out["is"] and YourWords._has("\\b(?:%s)\\b" % NOT, mine):
		out.not = true
	return out


static func can_have(plan: Dictionary) -> bool:
	if plan.get("kind", "") != "house" or plan.get("sort", "") != "house" or plan.openings.is_empty() or not plan.get("gaps", []).is_empty() or not plan.get("loft", {}).is_empty() or plan.get("top", "") != "":
		return false
	var half := Blueprint.area_of(plan).size * 0.5
	return plan.openings.all(func(o: Array) -> bool: # a way in at a corner would miss it
		var p := Vector2(o[0], o[1])
		var side := Blueprint.side_of(Blueprint.area_of(plan), p)
		return absf((p - Blueprint.area_of(plan).get_center()).dot(Blueprint.along(side))) < half.dot(Blueprint.along(side).abs()) - 2.3)


# --- Thinking ------------------------------------------------------------------------------

## Draws a stack of them and keeps the best. likes: what he read about or has built too often, by idea.
static func think(plan: Dictionary, rng: RandomNumberGenerator, wants := "", likes := {}) -> Dictionary:
	var best := {}
	var most := -INF
	for i in DRAFTS:
		var g := _draft(plan, rng, wants)
		var s := judge(plan, g) + clampf(float(likes.get(g.idea, 0.0)), -9.0, 0.7) + rng.randf() * 0.6
		if s > most:
			most = s
			best = g
	best.says = _says(best)
	return best


static func _draft(plan: Dictionary, rng: RandomNumberGenerator, wants: String) -> Dictionary:
	var keys := ROOTS.keys()
	var idea: String = wants if ROOTS.has(wants) else keys[rng.randi() % keys.size()]
	var other: String = keys[rng.randi() % keys.size()]
	var a: Dictionary = ROOTS[idea][0]
	var b: Dictionary = ROOTS[other][0]
	var much := rng.randf_range(0.12, 0.42) if other != idea else 0.0
	var g := {"idea": idea, "and": other if much > 0.2 else "", "at": snappedf(rng.randf() * TAU, 0.01), "says": []}
	for key: String in ["n", "deep", "wave", "twist"]:
		g[key] = snappedf(lerpf(a.get(key, 0.0), b.get(key, 0.0), much) * rng.randf_range(0.85, 1.2), 0.001)
	g.n = clampf(g.n, 2.0, 3.9)
	g.deep = clampf(g.deep, 0.0, 0.15)
	g.lobes = int(a.lobes) if int(a.lobes) > 0 else int(b.lobes)
	if g.lobes > 0:
		g.lobes = clampi(g.lobes + rng.randi_range(-1, 1), 2, 9)
	g.waves = int(a.get("waves", b.get("waves", 2)))
	if rng.randf() < 0.5:
		g.twist = -g.twist
	var way := Vector2.from_angle(rng.randf() * TAU) * lerpf(a.get("lean", 0.0), b.get("lean", 0.0), much) * rng.randf_range(0.7, 1.3)
	g.lean = [snappedf(way.x, 0.01), snappedf(way.y, 0.01)]
	g.profile = []
	for i in LEVELS.size():
		g.profile.append(snappedf(lerpf(a.profile[i], b.profile[i], much) * (1.0 if i in [0, 5] else rng.randf_range(0.95, 1.05)), 0.001))
	if g.profile[5] < 0.08:
		g.profile[5] = 0.0
	# From here on one of the two says how it is, half a hole isn't one.
	var of := func(key: String, less: Variant) -> Variant: return (b if rng.randf() < much else a).get(key, less)
	g.skin = of.call("skin", "smooth")
	g.ribs = int(of.call("ribs", 0))
	g.fork = of.call("fork", false)
	g.eye = of.call("eye", "round")
	g.rows = of.call("rows", "band")
	g.tip = a.tip if g.profile[5] == 0.0 or a.tip == "hole" else "hole"
	if g.profile[5] == 0.0 and g.tip == "hole":
		g.tip = "none"
	g.point = snappedf(lerpf(a.get("point", 0.0), b.get("point", 0.0), much), 0.01)
	g.petals = int(a.get("petals", b.get("petals", 0) if rng.randf() < much else 0))
	if g.petals > 0:
		g.petals = clampi(g.petals + rng.randi_range(-1, 2), 4, 9)
		g.tip = "spire" if rng.randf() < 0.4 else "none"
	g.open = snappedf(rng.randf_range(1.0, 1.8), 0.01)
	g.bulbs = []
	for i in rng.randi_range(1, int(a.bulbs)) if a.has("bulbs") else (1 if b.has("bulbs") and rng.randf() < much * 1.6 else 0):
		g.bulbs.append([snappedf(g.at + i * 2.1 + rng.randf_range(-0.5, 0.5), 0.01), snappedf(rng.randf_range(0.5, 0.92), 0.01), snappedf(rng.randf_range(0.26, 0.46) * (1.0 - 0.18 * i), 0.01)])
	g.eyes = rng.randi_range(4, 9) + 2 * int(plan.get("rise", 0))
	var small := minf(plan.area[2], plan.area[3]) * 0.5
	g.tall = snappedf(clampf((plan.manner.high * 0.8 + small * 0.62) * lerpf(a.high, b.high, much) * rng.randf_range(0.9, 1.15), 4.2, 11.0) + Blueprint.LOFT * 0.95 * plan.get("rise", 0), 0.1)
	return g


## From about -2 to 4. Every line is something one can see, or something that would fall down.
static func judge(plan: Dictionary, g: Dictionary) -> float:
	var small := minf(plan.area[2], plan.area[3]) * 0.5
	var s := 0.0
	# It carries itself: what sticks out has something under it, and it doesn't lean past its own feet.
	for i in range(1, LEVELS.size()):
		var out: float = (g.profile[i] - g.profile[i - 1]) * small / ((LEVELS[i] - LEVELS[i - 1]) * g.tall)
		s -= maxf(out - (0.75 if g.ribs > 0 else 0.35), 0.0) * 4.0
	s -= maxf(Vector2(g.lean[0], g.lean[1]).length() - 0.42, 0.0) * 6.0
	# The outline: one knows it from far away. Not a lump, not a needle.
	var up: float = g.tall / (small * 2.0)
	s += 0.8 - absf(clampf(up, 0.3, 2.4) - (0.95 + 0.35 * plan.get("rise", 0)))
	s += 0.4 * minf(absf(g.profile[1] - g.profile[3]) + absf(g.profile[3] - 0.75) * 2.0, 1.0)
	# One thing talks. The others are quiet.
	var loud := int(g.deep > 0.06) + int(absf(g.twist) > 0.9) + int(g.wave > 0.12) + int(g.skin in ["scales", "cells"]) + int(g.ribs > 5) + int(g.tip in ["curl", "spire"]) + int(g.petals > 0) + int(not g.bulbs.is_empty())
	s += [-0.6, 0.6, 0.8, 0.3, -0.4, -1.0, -1.5][loud]
	# What goes with what.
	s += 0.4 if g.ribs > 0 and g.rows == "band" else 0.0        # a window between each two of them
	s += 0.3 if absf(g.twist) > 0.9 and g.rows == "spiral" else 0.0
	s -= 0.6 if g.ribs > 0 and g.skin in ["scales", "turf"] else 0.0
	s -= 0.5 if g.skin == "turf" and g.tall > 8.0 else 0.0
	s -= 0.8 if g.petals > 0 and (g.ribs > 0 or not g.bulbs.is_empty()) else 0.0
	s += 0.25 if g.lobes > 0 and g.ribs == g.lobes else 0.0     # a rib in every fold
	return s


## Something about it should be different. Keeps the rest.
static func changed(plan: Dictionary, words: String, rng: RandomNumberGenerator) -> Dictionary:
	var g: Dictionary = plan.bent.duplicate(true)
	var asked := wish(words)
	if asked.idea != "" and asked.idea != g.idea or asked["is"] and asked.idea == "":
		g = think(plan, rng, asked.idea, {g.idea: -2.0})
	for row: Array in [["taller|higher|bigger|huge|tall|high|floors?|stor(?:y|ey|ies)", "tall", 1.35], ["lower|shorter|smaller|flatter|less (?:tall|high)", "tall", 0.75], ["twist\\w*|more spiral\\w*|swirl\\w*", "twist", 1.7],
			["wav(?:y|ier)|more flow\\w*|curvier|melt\\w*", "wave", 1.8], ["more windows|brighter|more light", "eyes", 1.6], ["less windows|fewer windows|darker", "eyes", 0.5]]:
		if YourWords._has("\\b(?:%s)\\b" % row[0], words):
			g[row[1]] = g[row[1]] * row[2]
			if row[1] == "wave":
				g.wave = clampf(g.wave, 0.12, 0.3)
			elif row[1] == "twist":
				g.twist = clampf(g.twist, 0.9, 3.0) if g.twist >= 0.0 else clampf(g.twist, -3.0, -0.9)
	g.tall = snappedf(clampf(g.tall, 3.8, 20.0), 0.1)
	g.eyes = clampi(int(g.eyes), 1, 16)
	g.says = _says(g)
	return g


static func _says(g: Dictionary) -> Array:
	var out := [ROOTS[g.idea][2]]
	if g.and != "" and g.and != g.idea:
		out.append("it's mostly %s and a little bit %s. they met on my drawing table and got along." % [_a(g.idea), _a(g.and)])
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
	out.append("i drew %d of them, and not one had a corner. the ruler is under the table, thinking about what it did." % DRAFTS)
	return out


static func _a(idea: String) -> String:
	return {"egg": "an egg", "cap": "a mushroom", "cone": "a pine cone", "bone": "a rib cage", "hive": "a beehive"}.get(idea, "a " + idea)


## For his log: "... has walls like a shell".
static func told(g: Dictionary) -> String:
	return "no corners at all. It's built like %s%s" % [_a(g.idea), " with something of %s in it" % _a(g.and) if g.and != "" and g.and != g.idea else ""]


## What a question about it gets for an answer, or "".
static func why(plan: Dictionary, said: String, cat := false) -> String:
	var g: Dictionary = plan.get("bent", {})
	if g.is_empty():
		return ""
	if YourWords._has("\\b(?:round|curv\\w+|organic|shape\\w*|corners?|look(?:s)? like|walls?|bent|wobbly|weird)\\b", said):
		return "it looks like %s. i walked around it twice to find the corner where i wanted to sit. there isn't one." % _a(g.idea) if cat else g.says[0]
	if g.ribs > 0 and YourWords._has("\\b(?:ribs?|lines|beams?|branches|bones)\\b", said):
		return "they hold it up. he says it's like in me. i checked and i have some, too." if cat else "i built the ribs first. they carry it. the skin only keeps the wind out."
	if YourWords._has("\\b(?:windows?|eyes?|holes?)\\b", said):
		return "they look like eyes. friendly ones." if cat else "a hole in a bent wall wants to be round. corners are where cracks begin. so no corners in the windows either."
	if YourWords._has("\\b(?:stands?|hold|fall|safe|stable|stays? up|collapse)\\b", said):
		return "it won't fall. he jumped on it." if cat else g.says[0]
	if YourWords._has("\\b(?:roof|top|tip)\\b", said):
		return "where the wall stops and the roof starts? nobody knows. i asked it." if cat else "there's no roof. the wall just kept going until it met itself."
	return ""


static func is_sound(g: Variant) -> bool:
	if not g is Dictionary or not ROOTS.has(g.get("idea")) or not SKINS.has(g.get("skin")) or not EYES.has(g.get("eye")) or not ROWS.has(g.get("rows")) or not TIPS.has(g.get("tip")) or not g.get("fork") is bool or not g.get("and") is String:
		return false
	var num := func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)
	for key: String in ["n", "deep", "wave", "twist", "lobes", "waves", "ribs", "eyes", "tall", "at", "point", "petals", "open"]:
		if not num.call(g.get(key)):
			return false
	if not g.get("profile") is Array or g.profile.size() != LEVELS.size() or not g.profile.all(num) or not g.get("lean") is Array or g.lean.size() != 2 or not g.lean.all(num) or not g.get("says") is Array or g.says.is_empty() or not g.says.all(func(v: Variant) -> bool: return v is String):
		return false
	if not g.get("bulbs") is Array or g.bulbs.size() > 5 or not g.bulbs.all(func(v: Variant) -> bool: return v is Array and v.size() == 3 and v.all(num) and v[1] > 0.0 and v[1] <= 1.0 and v[2] > 0.0 and v[2] < 0.7):
		return false
	g.point = clampf(g.point, 0.0, 1.0)
	g.open = clampf(g.open, 0.0, 2.0)
	for key: String in ["lobes", "waves", "ribs", "eyes", "petals"]:
		g[key] = clampi(int(g[key]), 0, 16)
	g.profile = g.profile.map(func(v: float) -> float: return clampf(v, 0.0, 1.35))
	g.profile[0] = 1.0
	g.n = clampf(g.n, 2.0, 4.0)
	g.deep = clampf(g.deep, 0.0, 0.2)
	g.wave = clampf(g.wave, 0.0, 0.3)
	g.twist = clampf(g.twist, -3.2, 3.2)
	g.tall = clampf(g.tall, 3.8, 22.0)
	return true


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
	if i == LEVELS.size() - 2: # the last bit closes round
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
	if g.lobes > 0:
		p *= 1.0 - g.deep * (0.5 - 0.5 * cos(g.lobes * (a - turned) + g.at))
	var f := _wide_at(g, y)
	p = p * f + Vector2(g.lean[0], g.lean[1]) * minf(h.x, h.y) * pow(t, 1.6)
	var up: float = y * (1.0 + g.wave * cos(g.waves * a + g.at) * smoothstep(0.25, 0.8, t) * minf(f * 1.6, 1.0))
	return Vector3(p.x, up, p.y)


## The skin's own directions there: x along it, y up along it, z out.
static func _on_it(plan: Dictionary, a: float, y: float) -> Basis:
	var e := 0.01
	var tall: float = plan.bent.tall
	var x := (spot(plan, a + e, y) - spot(plan, a - e, y)).normalized()
	var u := (spot(plan, a, minf(y + 0.05, tall)) - spot(plan, a, maxf(y - 0.05, 0.0)))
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


## The narrowest it is down where somebody walks.
static func _inside(plan: Dictionary, side: int, t: float) -> float:
	return minf(reach(plan, side, t, 0.0), reach(plan, side, t, 1.3))


## How much further in the skin is than the edge of the area, over a stretch of a side.
static func inset(plan: Dictionary, side: int, from: float, to: float) -> float:
	var half := Blueprint.area_of(plan).size.dot(Blueprint.out_of(side).abs()) * 0.5 - Blueprint.EDGE
	var most := 0.0
	for i in 7:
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
	var w: float = {"almond": 0.85, "drop": 0.62, "round": 0.68, "slit": 0.36}[g.eye]
	var h: float = {"almond": 0.62, "drop": 0.95, "round": 0.68, "slit": 1.15}[g.eye]
	if g.rows == "great": # one big one across from the door, or over it, and a few small ones
		could.append([all[0][0] * PI * 0.5 + (0.0 if g.tall > 6.5 else PI), 5.0 if g.tall > 6.5 else 2.3, 1.5, 1.35])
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
		if e[1] - e[3] < 0.75 or _is_door(all, Vector3(p.x, maxf(y - e[3], 0.0), p.z), e[2] + 0.55) or _wide_at(g, y) < 0.42:
			continue
		if out.any(func(o: Array) -> bool: return spot(plan, o[0], y_of.call(o[1])).distance_to(p) < o[2] + e[2] + 0.75):
			continue
		if out.size() < (many + 4 if g.rows != "band" else 40):
			out.append(e)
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
	return w * sqrt(1.0 - v * v)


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
	var rows := _rows_of(plan, clampf(plan.manner.tall, 0.4, 0.52) + small * 0.008)
	var end: float = rows[-1][2] + rows[-1][1] * 0.5
	var all := doors(plan)
	var see := eyes(plan, rows)
	var wide: float = clampf(plan.manner.wide, 0.7, 1.15)
	var step := TAU / FINE
	# How a window's angle turns into metres.
	var rate := []
	for e: Array in see:
		var y: float = rows[clampi(int(e[1] / rows[0][1]), 0, rows.size() - 1)][0]
		rate.append(spot(plan, e[0] + 0.02, y).distance_to(spot(plan, e[0] - 0.02, y)) / 0.04)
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
			var is_it := -2 if _is_door(all, p) else -1
			for j in see.size():
				if absf(s - see[j][1]) < see[j][3] and absf(angle_difference(a, see[j][0])) * rate[j] < _eye_at(g.eye, see[j][2], see[j][3], s - see[j][1]):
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
	_closed(out, plan, rows, c)
	_ribs(out, plan, rows, all, see, rate, c)
	_rims(out, plan, rows, see, rate, c)
	_mouths(out, plan, all, c)
	_petals(out, plan, all, c)
	for v: Array in g.bulbs:
		_bulb(out, plan, v, c)
	_foot(out, plan, c, rng)
	_tip(out, plan, c, rng)
	_beds(out, plan, all, c, rng)
	_lamps(out, plan, c)
	return out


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
		if absf(s - see[j][1]) < see[j][3] + more and absf(angle_difference(a, see[j][0])) * rate[j] < _eye_at(plan.bent.eye, see[j][2] + more, see[j][3] + more, s - see[j][1]):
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
				if t > 0.93 or arm == 1.0 and t < split:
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
		var n := clampi(roundi((e[2] + e[3]) * 9.0), 10, 26)
		for i in n:
			var q := i * TAU / n
			var up: float = sin(q) * e[3] * 0.999
			var w: float = maxf(_eye_at(plan.bent.eye, e[2], e[3], up), 0.0) * signf(cos(q)) if absf(cos(q)) > 0.01 else 0.0
			line.append(spot(plan, e[0] + w / rate[j], y_of.call(e[1] + up)))
		for i in n:
			var p := (line[i] + line[(i + 1) % n]) * 0.5
			var d := line[(i + 1) % n] - line[i]
			if d.length() < 0.02:
				continue
			var z := _on_it(plan, e[0], y_of.call(e[1])).z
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
	var m := Vector3(skin.x, y, skin.z) + flat * r * 0.3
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
