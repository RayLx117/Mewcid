class_name Eye
extends NerveNet
## What it finds beautiful about a building. Born with a little taste of its own, and then it learns by looking at people who look:
## which ones you stand in front of, walk into, climb or praise, and which ones you say something bad about. The raccoon draws a few
## of everything and builds the one his eye likes best, so in time his city turns into what is loved here. The cat has an
## eye, too, and tells him what it thinks. Nobody told either of them what good architecture is.

const CELLS := 9
const KNOWS := 8                # so much it must have seen before anybody asks it
## What it sees, and how it calls that.
const SEES := ["round", "free", "huge", "tower", "stacked", "portal", "oriel", "roof", "gable", "dome", "pagoda", "flat", "barrel", "open", "arch", "columns", "garden", "work",
	"halo", "leap", "terrace", "hang", "veil", "ribbon", "lean", "reach", "gather", "hall", "span"]
const MUCH := ["high", "glass", "green", "bright", "colorful", "warm", "wide"]
const NAMES := {"round": "soft, round ones", "free": "ones without a straight wall", "huge": "enormous ones", "tower": "ones with a tower", "stacked": "ones that go up in steps", "portal": "ones with a big door", "oriel": "ones with a window that sticks out", "roof": "ones with a lot going on on the roof",
	"gable": "ones with a gable", "dome": "domes", "pagoda": "roofs that curl up", "flat": "flat roofs", "barrel": "round roofs", "open": "ones without a roof", "arch": "arches", "columns": "columns", "garden": "gardens", "work": "statues and fountains", "halo": "rings", "leap": "big arches", "terrace": "terraces", "hang": "things that hang",
	"veil": "nets", "ribbon": "ways that wind up", "lean": "ones that lean", "reach": "floors that reach far out", "gather": "waists", "hall": "closed halls", "span": "bridges", "high": "high ones", "glass": "a lot of glass", "green": "green ones", "bright": "bright ones", "colorful": "colorful ones", "warm": "warm colors", "wide": "wide ones"}

var seen := 0
var _known: Array = [[], []]
var _known_at := -1


func _init(number := 0) -> void:
	super(size(), CELLS, hash("eye %d" % number))


static func size() -> int:
	return SEES.size() + MUCH.size() + 1


## What there is to see in a plan, as numbers.
static func of(plan: Dictionary) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(size())
	x[-1] = 1.0
	var has := {}
	var kind: String = plan.get("kind", "")
	if kind == "mega":
		has.huge = true
		var idea: Dictionary = plan.get("idea", {})
		for m: Array in idea.get("moves", []):
			has[m[0]] = true
		if idea.has("skin"):
			has.round = true
	elif plan.has("work"):
		has.work = true
	elif kind == "raised":
		var body: Dictionary = plan.study.parts[0]
		has.huge = true
		for row: Array in [["round", body.n < 3], ["tower", body.h > body.w * 1.5], ["open", body.hollow > 0.0], ["veil", body.net > 0.0], ["columns", body.free > 0.0], ["lean", body.lean > 0.0], ["terrace", body.step > 0.0], ["stacked", body.levels > 2],
				["dome", plan.study.parts.any(func(p: Dictionary) -> bool: return p["is"] == "dome")], ["gable", plan.study.parts.any(func(p: Dictionary) -> bool: return p["is"] == "gable" or p.ridge > 0.0)], ["pagoda", body.flare > 0.0], ["arch", not body.hole.is_empty() and body.hole[2] > 0.0]]:
			if row[1]:
				has[row[0]] = true
	elif kind == "garden":
		has.garden = true
	else:
		if plan.has("bent"):
			has["round" if plan.bent.get("idea", "") != "free" else "free"] = true
		var front: Dictionary = plan.get("front", {})
		if not front.is_empty():
			has[front.get("lead", "")] = true
	var m: Dictionary = plan.get("manner", {})
	if kind == "house" and not plan.has("bent"):
		has[m.get("roof", "")] = true
	if m.get("opening", "square") != "square":
		has.arch = true
	if m.get("columns", "none") != "none":
		has.columns = true
	for name: String in has:
		var i := SEES.find(name)
		if i >= 0:
			x[i] = 1.0
	var bright := 0.0
	var strong := 0.0
	var warm := 0.0
	var colors: Array = m.get("colors", [])
	for c: Variant in colors:
		var color := Color(c) if c is String else (c as Color)
		bright += color.get_luminance() / colors.size()
		strong += color.s / colors.size()
		warm += (color.r - color.b) / colors.size()
	var area: Array = plan.get("area", [0.0, 0.0, 8.0, 8.0])
	var high: float = 1.0 if kind in ["mega", "raised", "measured"] else clampf((int(plan.get("rise", 0)) + (1 if not plan.get("loft", {}).is_empty() else 0)) / 3.0, 0.0, 1.0)
	var from := SEES.size()
	for v: float in [high, float(m.get("windows", 0.4)), float(m.get("green", 0.0)), bright, strong, warm, clampf(minf(area[2], area[3]) / 20.0, 0.0, 1.0)]:
		x[from] = clampf(v, -1.0, 1.0)
		from += 1
	return x


func sure() -> float:
	return clampf(float(seen - 2) / KNOWS, 0.0, 1.0)


## How beautiful it finds this, -1 to 1.
func finds(plan: Dictionary) -> float:
	return says(of(plan))


## Somebody liked it, or didn't: -1 to 1.
func hears(plan: Dictionary, how_much: float, rng: RandomNumberGenerator = null) -> void:
	lives(of(plan), clampf(how_much, -1.0, 1.0), rng)
	seen += 1


## What it has come to love and what not, in its own names: [loved, not loved].
func knows() -> Array:
	var out := [[], []]
	if seen < KNOWS:
		return out
	if _known_at == seen:
		return _known
	for i in SEES.size() + MUCH.size():
		var sum := 0.0
		var many := 0
		for k in range(_lived.size() - 1, -1, -1): # the same thing, once with it and once without
			if many == 5: # the latest ones are enough
				break
			var one: Array = _lived[k]
			if one[0][i] > 0.35:
				var with_it := says(one[0])
				var bare: PackedFloat32Array = one[0].duplicate()
				bare[i] = 0.0
				sum += with_it - says(bare)
				many += 1
		if many >= 2 and absf(sum / many) > 0.1:
			out[0 if sum > 0.0 else 1].append([(SEES + MUCH)[i], absf(sum / many)])
	for k in 2:
		out[k].sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		out[k] = out[k].map(func(r: Array) -> String: return NAMES[r[0]])
	_known = out
	_known_at = seen
	return out


func to_data() -> Dictionary:
	return super().merged({"seen": seen})


func from_data(d: Variant) -> bool:
	if not super(d):
		return false
	seen = clampi(int(d.seen), 0, 1000000) if is_number(d.get("seen")) or d.get("seen") is float and is_finite(d.seen) else 0
	return true
