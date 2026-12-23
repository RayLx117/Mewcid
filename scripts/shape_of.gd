class_name ShapeOf
extends RefCounted
## What makes the shape of a thing: any thing, out of a model somebody made of it, a picture of it, or the words of a page.
## Not the thing itself. Only what one could say about it with one's hands: how wide it is where, how high, what goes around it and
## how often, whether it turns, leans, has a bump. A house can have all of that and still be a house (grown.gd), and so can something
## very big (mega.gd). Whatever isn't in here he makes up himself.
##
## A shape: {"of": its name, "by": {field: "model" | "picture" | "words"}, "saw": [what he'd say about it], and any of these fields:
##   "profile"  how wide at each of Grown.LEVELS, 1 at the ground     "high"   how high, against how wide it stands
##   "folds"    [[how often around, how deep, where it begins], ...]   "n"      2 is round, more has corners, soft ones
##   "twist", "lean" [x, z], "wave", "waves", "point", "flat"          "bumps"  [[angle, how far up, how wide], ...]
##   "ribs", "fork", "skin", "eye", "rows", "tip", "petals", "lips", "soft"}

const FIELDS := ["profile", "high", "folds", "n", "twist", "lean", "wave", "waves", "point", "flat", "bumps", "ribs", "fork", "skin", "eye", "rows", "tip", "petals", "lips", "soft"]
const ROUND := 24              # looks at it from so many sides
const TRUST := {"model": 3, "picture": 2, "words": 1}
const COUNT := {"three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "twelve": 12}
const AROUND := "arms?|petals?|sides?|sided|lobes?|points?|pointed|segments?|legs?|rays?|fins?|sections?|fingers?|leaves|blades?|tentacles?|corners?|wings?|spokes?"

## Words that describe a shape, on a page about anything at all: [words, what they say about it, how he'd say it].
const WORDS := [
	["conical|cone-shaped|taper(?:s|ed|ing)?|narrows? (?:to|toward|at the top)", {"profile": [1.0, 0.92, 0.76, 0.55, 0.3, 0.0], "point": 0.8}, "it gets narrow on the way up"],
	["cylindrical|cylinders?|tubular|tube-shaped|barrel-shaped", {"profile": [1.0, 1.0, 1.0, 1.0, 0.97, 0.0], "flat": 0.6, "n": 2.0}, "it goes straight up"],
	["spherical|globular|globe-shaped|ball-shaped|orb|round body|rounded body", {"profile": [1.0, 1.1, 1.12, 0.96, 0.62, 0.0], "n": 2.0, "point": 0.0}, "it's round from every side"],
	["bulbous|swollen|pear-shaped|pot-?bellied|teardrop|drop-shaped", {"profile": [1.0, 1.12, 1.0, 0.66, 0.34, 0.0], "point": 0.5}, "it has a belly, and it's not ashamed of it"],
	["dome-shaped|domed|hemispher\\w+", {"profile": [1.0, 0.98, 0.88, 0.7, 0.44, 0.0], "high": 0.8}, "it closes like two hands"],
	["funnel-shaped|vase-shaped|goblet|flar(?:ed|es|ing)|wider at the top|umbrella-shaped|top-heavy", {"profile": [1.0, 0.95, 1.0, 1.2, 1.24, 0.0], "flat": 0.4}, "it's wider at the top than where it stands"],
	["slender|tall and (?:thin|narrow)|elongated|long neck|towering", {"high": 2.0}, "it's much higher than it's wide"],
	["flattened|disc-shaped|disk-shaped|squat|low and wide|flat-topped", {"high": 0.72, "flat": 0.9}, "it's flat and doesn't mind"],
	["spiral(?:s|ing|led)?|coil(?:s|ed)?|helical|helix|corkscrew|twist(?:s|ed|ing)", {"twist": 1.6, "rows": "spiral"}, "it turns while it grows"],
	["wavy|undulat\\w+|rippl\\w+|ruffled|billow\\w*", {"wave": 0.2, "waves": 3}, "its edge goes up and down"],
	["pleat(?:s|ed)|fold(?:s|ed)|scalloped|lobed|fluted", {"folds": [[7, 0.05, 0.0]]}, "it's folded, all the way around"],
	["crescent|curved to one side|leans?|leaning|arch(?:es|ed|ing) over|hooked|bent over", {"lean": [0.34, 0.0]}, "it leans to one side"],
	["triangular", {"folds": [[3, 0.09, 0.0]]}, "it has three sides"], ["pentagonal", {"folds": [[5, 0.05, 0.0]]}, "it has five sides"],
	["hexagonal|hexagons?", {"folds": [[6, 0.04, 0.0]], "skin": "cells"}, "it has six sides"], ["octagonal", {"folds": [[8, 0.03, 0.0]]}, "it has eight sides"],
	["star-shaped|radial symmetry|radially symmetrical", {"folds": [[5, 0.09, 0.0]]}, "everything goes out from the middle"],
	["rounded (?:corners|edges)|soft (?:corners|edges)|curved (?:corners|edges)|streamlin\\w+|aerodynamic|flowing lines|fluid (?:lines|forms?|shapes?)|sleek", {"n": 4.4, "flat": 0.8, "soft": 1.0}, "its corners are soft"],
	["ribbed|ridge[sd]?|striated|vein(?:s|ed)|groove[sd]?", {"ribs": 8}, "it has ribs, and one can see them"],
	["branch(?:es|ing|ed)|forked|antlers|boughs", {"ribs": 5, "fork": true}, "it splits on the way up"],
	["scales|scaly|overlapping|shingled|feathers|feathered|plated|armou?red", {"skin": "scales"}, "every piece covers the one below"],
	["layer(?:s|ed)|band(?:s|ed)|strip(?:es|ed|ey)|strata|stratified|concentric rings|terraced", {"skin": "bands", "lips": 2}, "it's made of layers"],
	["porous|spong(?:e|y)|honeycomb\\w*|bubbles|perforated|pitted|speckled|spotted|spots", {"skin": "cells", "rows": "scatter", "eye": "round"}, "it's full of small round places"],
	["moss|mossy|fuzzy|furry|grassy|hairy|fluffy|woolly", {"skin": "turf"}, "it's soft on the outside"],
	["hollow|open at the top|crater|chimney", {"tip": "hole"}, "it's open at the top"],
	["pointed|pointy|sharp tip|spiky|spikes?|spines|thorns?", {"point": 1.0, "tip": "spire"}, "it ends in a point"],
	["petals|unfurl\\w*|unfolds?|blossoms?|blooms?", {"petals": 6}, "it opens"],
	["clusters?|clustered|clumps?|bunch(?:es)?|colony|colonies|knobb?ly|lumpy|warty", {"bumps": [[0.6, 0.62, 0.34], [2.9, 0.82, 0.27]]}, "smaller ones grow on it"],
	["slits?|narrow openings", {"eye": "slit"}, "it has narrow eyes"], ["almond-shaped", {"eye": "almond"}, "its eyes are like almonds"],
]

static var _tests := []


## Out of a page about anything. {} when it says too little about how the thing is shaped.
static func from_words(text: String, title: String) -> Dictionary:
	if _tests.is_empty():
		for row: Array in WORDS:
			_tests.append(RegEx.create_from_string("\\b(?:%s)\\b" % row[0]))
	var all := (title + ". " + text.left(16000)).to_lower()
	var top := title.to_lower()
	var found := []
	for i in WORDS.size():
		var often: int = _tests[i].search_all(all).size() + (3 if _tests[i].search(top) else 0)
		if often >= 2:
			found.append([often, i])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out := {"of": Gate.cut(title, 40), "by": {}, "saw": []}
	var many := YourWords._has("\\b(%s|[3-9]|1[0-2])[- ](?:\\w+ )?(%s)\\b" % ["|".join(COUNT.keys()), AROUND], all)
	if many:
		var k: int = COUNT.get(many.get_string(1), many.get_string(1).to_int())
		out.folds = [[k, snappedf(clampf(0.36 / k, 0.03, 0.09), 0.001), 0.0]]
		out.saw.append("it has %s, so that's how often it goes in and out" % many.get_string())
	for hit: Array in found.slice(0, 6):
		var row: Array = WORDS[hit[1]]
		var new := false
		for field: String in row[1]:
			if not out.has(field):
				out[field] = row[1][field].duplicate(true) if row[1][field] is Array else row[1][field]
				new = true
		if new:
			out.saw.append(row[2])
	for field: String in FIELDS:
		if out.has(field):
			out.by[field] = "words"
	return out if out.by.size() >= 2 else {}


## Out of a thing made of cubes, which is what every model from the web becomes. {} when there's nothing to see in it.
static func from_cells(cells: Dictionary, name: String) -> Dictionary:
	if cells.size() < 14:
		return {}
	var low := Vector3i.MAX
	var top := Vector3i.MIN
	for c: Vector3i in cells:
		low = low.min(c)
		top = top.max(c)
	var tall := top.y - low.y + 1
	if tall < 3:
		return {}
	var middles := []
	var heaps := []
	for y in tall:
		middles.append(Vector2.ZERO)
		heaps.append([])
	for c: Vector3i in cells:
		middles[c.y - low.y] += Vector2(c.x, c.z)
		heaps[c.y - low.y].append(Vector2(c.x, c.z))
	# How far it goes to every side, layer by layer.
	var wide := []
	var sides := []
	for y in tall:
		if heaps[y].is_empty():
			middles[y] = middles[y - 1] if y > 0 else Vector2.ZERO
			wide.append(wide[-1] if y > 0 else 0.5)
			sides.append(sides[-1] if y > 0 else [])
			continue
		middles[y] /= float(heaps[y].size())
		var far := []
		for i in ROUND:
			var way := Vector2.from_angle(TAU * i / ROUND)
			var r := 0.5
			for p: Vector2 in heaps[y]:
				var d: Vector2 = p - middles[y]
				if absf(d.cross(way)) < 0.75 and d.dot(way) + 0.5 > r:
					r = d.dot(way) + 0.5
			far.append(r)
		sides.append(far)
		wide.append(_middle_of(far))
	var out := {"of": name, "by": {}, "saw": []}
	var base := _outline(out, wide)
	# What it does around itself, all layers together. The wide ones count more.
	var around := []
	for i in ROUND:
		var sum := 0.0
		var all := 0.0
		for y in tall:
			if not sides[y].is_empty():
				sum += sides[y][i]
				all += wide[y]
		around.append(sum / maxf(all, 0.01))
	var folds := []
	for k in range(2, 8):
		var v := _part(around, k)
		var deep: float = v.length() * (0.45 if k == 2 else 0.8)
		if deep > 0.025:
			folds.append([k, snappedf(minf(deep, 0.12), 0.001), snappedf(v.angle(), 0.01)])
	folds.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if not folds.is_empty():
		out.folds = folds.slice(0, 3)
		out.saw.append({2: "it's longer than it's wide", 3: "it has three sides, more or less", 4: "it has four sides, and none of them is straight"}.get(folds[0][0], "it goes in and out %d times around" % folds[0][0]))
		# The same fold somewhere else further up: it turns.
		var k: int = folds[0][0]
		if tall >= 6 and k > 2:
			var under := Vector2.ZERO
			var over := Vector2.ZERO
			for y in tall:
				if sides[y].is_empty():
					continue
				var v := _part(sides[y].map(func(r: float) -> float: return r / maxf(wide[y], 0.01)), k)
				if y < tall / 3:
					under += v
				elif y >= tall * 2 / 3:
					over += v
			if under.length() > 0.2 and over.length() > 0.2:
				var turned := under.angle_to(over) / k
				if absf(turned) > 0.12:
					out.twist = snappedf(clampf(turned * 2.5, -1.8, 1.8), 0.01)
					out.saw.append("its top looks another way than its foot")
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var third := maxi(tall / 3, 1)
	for y in third:
		from += middles[y] / float(third)
		to += middles[tall - 1 - y] / float(third)
	var off := (to - from) / (base * 2.0)
	if off.length() > 0.12:
		off = off.limit_length(0.36)
		out.lean = [snappedf(off.x, 0.01), snappedf(off.y, 0.01)]
		out.saw.append("its head isn't where its feet are")
	# A side where it sticks out much further than all around: a handle, a head, an arm.
	var bumps := []
	for y in range(tall / 5, tall):
		if sides[y].is_empty() or wide[y] < base * 0.3:
			continue
		for i in ROUND:
			var r: float = sides[y][i]
			if r > wide[y] * 1.55 and r >= sides[y][(i + 1) % ROUND] and r >= sides[y][i - 1]:
				var a := TAU * i / ROUND
				var up := (y + 0.5) / tall
				if not bumps.any(func(b: Array) -> bool: return absf(angle_difference(b[0], a)) < 0.9 and absf(b[1] - up) < 0.35):
					bumps.append([snappedf(a, 0.01), snappedf(clampf(up, 0.4, 0.92), 0.01), snappedf(clampf((r - wide[y]) / base * 0.4, 0.22, 0.42), 0.01)])
	if not bumps.is_empty():
		out.bumps = bumps.slice(0, 3)
		out.saw.append("something sticks out of its side" if bumps.size() == 1 else "things stick out of its sides")
	for field: String in FIELDS:
		if out.has(field):
			out.by[field] = "model"
	return out


## Out of a picture of one thing in front of something calm. {} when there's no telling where it ends.
static func from_picture(picture: Image, name: String) -> Dictionary:
	const S := 56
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
	var rim := []
	for i in S:
		rim.append_array([at.call(i, 0), at.call(0, i), at.call(S - 1, i)])
	var back := Vector3.ZERO
	for v: Vector3 in rim:
		back += v / rim.size()
	var calm := 0
	for v: Vector3 in rim:
		calm += int(v.distance_to(back) < 0.2)
	if calm < rim.size() * 0.84:
		return {}
	# The biggest thing that isn't background.
	var seen := {}
	var best := {}
	for y in S:
		for x in S:
			var first := Vector2i(x, y)
			if seen.has(first) or at.call(x, y).distance_to(back) < 0.2:
				continue
			var heap := {first: true}
			var open: Array[Vector2i] = [first]
			seen[first] = true
			while not open.is_empty():
				var c: Vector2i = open.pop_back()
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q := c + d
					if q.x < 0 or q.y < 0 or q.x >= S or q.y >= S or seen.has(q) or at.call(q.x, q.y).distance_to(back) < 0.2:
						continue
					seen[q] = true
					heap[q] = true
					open.append(q)
			if heap.size() > best.size():
				best = heap
	if best.size() < S * S * 0.08 or best.size() > S * S * 0.72:
		return {}
	var rows := {}
	for c: Vector2i in best:
		var r: Array = rows.get_or_add(c.y, [c.x, c.x])
		r[0] = mini(r[0], c.x)
		r[1] = maxi(r[1], c.x)
	var ys := rows.keys()
	ys.sort()
	ys.reverse() # from the ground up
	if ys.size() < 14:
		return {}
	var wide := ys.map(func(y: int) -> float: return (rows[y][1] - rows[y][0] + 1) * 0.5 * aspect)
	var out := {"of": name, "by": {}, "saw": []}
	var base := _outline(out, wide)
	var mid := func(from: int, to: int) -> float:
		var sum := 0.0
		for i in range(from, to):
			sum += (rows[ys[i]][0] + rows[ys[i]][1]) * 0.5 * aspect
		return sum / (to - from)
	var off: float = (mid.call(ys.size() * 2 / 3, ys.size()) - mid.call(0, ys.size() / 3)) / (base * 2.0)
	if absf(off) > 0.12:
		out.lean = [snappedf(clampf(off, -0.36, 0.36), 0.01), 0.0]
		out.saw.append("its head isn't where its feet are")
	for field: String in FIELDS:
		if out.has(field):
			out.by[field] = "picture"
	return out


## How wide it is on the way up, from how wide every row of it is, from the bottom to the top. Returns how wide it stands.
static func _outline(out: Dictionary, wide: Array) -> float:
	var n := wide.size()
	var most := 0.0
	for w: float in wide:
		most = maxf(most, w)
	var foot := 0.0
	var k := maxi(n / 5, 1)
	for i in k:
		foot = maxf(foot, wide[i])
	foot = maxf(foot, most * 0.62) # on legs or a stem: the house stands on more than that
	var line := []
	for level: float in Grown.LEVELS:
		var y := clampf(level * (n - 1), 0.0, n - 1.0)
		var sum := 0.0
		var all := 0.0
		for i in n: # what's around counts, too, or every single cube would be a dent
			var near := maxf(1.0 - absf(i - y) / maxf(n * 0.14, 0.8), 0.0)
			sum += wide[i] * near
			all += near
		var w := sum / maxf(all, 0.001) / foot
		line.append(snappedf(w if w <= 1.0 else 1.0 + 0.3 * tanh((w - 1.0) / 0.5), 0.001))
	line[0] = 1.0
	out.high = snappedf(clampf(n / (foot * 2.0), 0.6, 2.6), 0.01)
	var end: float = line[5]
	var under := maxf(wide[int(n * 0.72)], 0.01)
	out.flat = snappedf(clampf((wide[-1] / under - 0.66) * 3.4, 0.0, 1.0), 0.01) if end > 0.35 else 0.0
	out.point = snappedf(clampf(1.1 - line[4] * 1.7, 0.0, 1.0), 0.01) if out.flat == 0.0 else 0.0
	line[4] = maxf(line[4], 0.12)
	line[5] = 0.0
	out.profile = line
	var widest := 0
	for i in 5:
		if line[i] > line[widest] + 0.03:
			widest = i
	out.saw.append(["it's widest where it stands", "it's widest just above the ground", "it's widest half way up", "it's wider up there than down here", "it's widest at the very top"][widest])
	if out.flat > 0.3:
		out.saw.append("it stops all at once, with a flat top")
	elif line[4] < 0.4:
		out.saw.append("there's not much left of it at the top")
	return foot


## How much of something that happens k times around is in there, and where.
static func _part(around: Array, k: int) -> Vector2:
	var out := Vector2.ZERO
	for i in around.size():
		out += Vector2.from_angle(-TAU * i * k / around.size()) * float(around[i])
	return out * 2.0 / around.size()


static func _middle_of(all: Array) -> float:
	var sum := 0.0
	for v: float in all:
		sum += v
	return sum / all.size()


## Two looks at the same thing. A model knows more than a picture, a picture more than words.
static func together(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.is_empty() or b.is_empty():
		return b.duplicate(true) if a.is_empty() else a.duplicate(true)
	var out := a.duplicate(true)
	for field: String in b.by:
		if not out.by.has(field) or TRUST[b.by[field]] > TRUST[out.by[field]]:
			out[field] = b[field].duplicate(true) if b[field] is Array else b[field]
			out.by[field] = b.by[field]
	for one: String in b.saw:
		if not out.saw.has(one) and out.saw.size() < 6:
			out.saw.append(one)
	return out


## Of something anybody here knows how to build.
static func known(name: String) -> Dictionary:
	var card := name if Cards.can_make(name) else Cards.named(name)
	if card == "" or not Cards.can_make(card):
		return {}
	return from_cells(World.design_of(Cards.recipe(card)).cells, card)


static func is_sound(s: Variant) -> bool:
	if not s is Dictionary or not s.get("of") is String or not s.get("by") is Dictionary or not s.get("saw") is Array or not s.saw.all(func(v: Variant) -> bool: return v is String):
		return false
	for field: Variant in s.by:
		if not field in FIELDS or not s.has(field) or not TRUST.has(s.by[field]):
			return false
	var num := func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)
	var threes := func(v: Variant) -> bool: return v is Array and v.size() == 3 and v.all(num)
	for field: String in FIELDS:
		if not s.has(field):
			continue
		var v: Variant = s[field]
		match field:
			"profile":
				if not v is Array or v.size() != Grown.LEVELS.size() or not v.all(num): return false
			"folds", "bumps":
				if not v is Array or v.size() > 4 or not v.all(threes): return false
			"lean":
				if not v is Array or v.size() != 2 or not v.all(num): return false
			"fork":
				if not v is bool: return false
			"skin":
				if not Grown.SKINS.has(v): return false
			"eye":
				if not Grown.EYES.has(v): return false
			"rows":
				if not Grown.ROWS.has(v): return false
			"tip":
				if not Grown.TIPS.has(v): return false
			_:
				if not num.call(v): return false
	return true
