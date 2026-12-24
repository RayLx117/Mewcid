class_name Vision
extends RefCounted
## Things nobody has ever seen: one known thing, changed, or two put together. It works with everything that has
## cubes, so whatever comes in from the web can be mixed with all the rest. A vision is only a few words:
##   {"base", "with", "how", "rule": {"when", "do"} or nothing}
## and is kept in the thing's understanding card, so it can be built again, drawn, grown or acted out like any other.

## two: it takes a second thing. asks: how it wonders about it. told: for the thinking model.
const HOWS := {
	"on top": {"two": true, "name": "%w %b", "asks": "What if %b carried %w on top?", "told": "a small second thing sits on top of the first"},
	"all over": {"two": true, "name": "%b full of %ws", "asks": "What if %ws grew all over %b?", "told": "many tiny second things grow all over the first"},
	"half and half": {"two": true, "name": "%b-%w", "asks": "What if it started as %b and ended as %w?", "told": "the lower half is the first thing, the upper half the second"},
	"dressed as": {"two": true, "name": "%b dressed as %w", "asks": "What if %b wanted to look like %w?", "told": "the first thing in the colors of the second"},
	"inside": {"two": false, "name": "%b in a box", "asks": "What if %b lived in a box and I could look in?", "told": "it sits in a room with one open side"},
	"tower": {"two": false, "name": "%b tower", "asks": "How many %bs can stand on each other?", "told": "three of it on top of each other, smaller and smaller"},
	"giant": {"two": false, "name": "giant %b", "asks": "What if %b were much too big?", "told": "as big as possible"},
	"tiny": {"two": false, "name": "tiny %b", "asks": "What if %b were so small that I could lose it?", "told": "very small"},
	"on legs": {"two": false, "name": "%b on legs", "asks": "What if %b could walk away?", "told": "it stands on four long legs"},
	"on wheels": {"two": false, "name": "%b on wheels", "asks": "What if %b had wheels?", "told": "it has four wheels"},
	"with wings": {"two": false, "name": "%b with wings", "asks": "What if %b had wings?", "told": "it has two wide wings"},
	"upside down": {"two": false, "name": "upside-down %b", "asks": "Is %b still %b if it stands on its head?", "told": "it stands on its head"},
	"half": {"two": false, "name": "half %b", "asks": "What is inside %b?", "told": "cut open, so you see inside"},
}
## The same with several things, from a story or from what a picture shows: {"how", "base": its name, "cast": two to four of them}.
const TOGETHER := {
	"scene": "standing together on a piece of ground",
	"strip": "one after the other, in little pictures",
}
## Or one that looks the way you built it: {"how", "base": its name, "form": cubes, "colors"}.
const YOURS := "yours"
const WORN := ["hat", "crown"]
const WHENS := ["never", "always", "touch", "near", "alone", "dark", "light", "windy", "rainy", "loud"]
const DEEDS := ["turn", "sway", "bounce", "float", "shake", "pulse", "glow", "grow", "sing", "scatter", "look", "warm"]


static func name_of(v: Dictionary) -> String:
	if TOGETHER.has(v.how) or v.how == YOURS:
		return v.base
	if v.how == "on top" and Cards.of(v.get("with", "")).get("plan", "") in WORN: # a frog with a hat, not a hat frog
		return "%s with %s" % [v.base, Cards.a(v.with)]
	return HOWS[v.how].name.replace("%ws", several(v.get("with", ""))).replace("%w", v.get("with", "")).replace("%bs", several(v.base)).replace("%b", v.base)


static func several(name: String) -> String:
	return Cards.plural(name) if name == "" or Cards._way(name) != "t" else name + "s"


static func question(v: Dictionary) -> String:
	if TOGETHER.has(v.how):
		return "What if all of them were here at once?" if v.how == "scene" else "What came first, and what came after that?"
	var with: String = v.get("with", "")
	return Senses._first(HOWS[v.how].asks.replace("%ws", several(with)).replace("%w", Cards.a(with) if with != "" else "").replace("%bs", several(v.base)).replace("%b", Cards.a(v.base)))


static func is_sound(v: Variant) -> bool:
	if v is Dictionary and v.get("how") == YOURS:
		return v.get("base") is String and v.base != "" and v.get("form") is String and v.form.length() < 20000 and v.get("colors") is Array and v.colors.size() == 6 and v.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c))
	if v is Dictionary and TOGETHER.has(v.get("how")):
		return v.get("base") is String and v.base != "" and v.get("cast") is Array and v.cast.size() >= 2 and v.cast.size() <= 4 and v.cast.all(func(n: Variant) -> bool: return n is String and n != "")
	if not v is Dictionary or not v.get("base") is String or v.base == "" or not HOWS.has(v.get("how")) or not v.get("with", "") is String:
		return false
	if HOWS[v.how].two and (v.get("with", "") == "" or v.with == v.base):
		return false
	return not v.has("rule") or (v.rule is Dictionary and WHENS.has(v.rule.get("when")) and v.rule.when != "never" and DEEDS.has(v.rule.get("do")))


## Only what isn't imagined itself, or names would never end.
static func can_be_used(name: String) -> bool:
	return Cards.can_make(name) and Cards.of(name).get("vision", {"how": YOURS}).how == YOURS


## Something nobody here had heard of until you built it and said what it is.
static func learn_form(name: String, recipe: Dictionary) -> bool:
	var v := {"how": YOURS, "base": name, "form": recipe.get("cubes", ""), "colors": recipe.colors.duplicate()}
	if not is_sound(v) or not Gate.kind_words(name) or Design.from_recipe(recipe).problem != "":
		return false
	Cards.learn({"name": name, "grammar": "", "title": name.capitalize(), "plan": "idea", "tags": [], "doing": [], "colors": v.colors, "stretch": [1.0, 1.0, 1.0], "fact": "", "leads": [], "vision": v})
	return Cards.can_make(name)


## Several things as one: a scene to build, or a story in little pictures to draw. Returns its name, or "".
static func learn_together(name: String, cast: Array, how: String) -> String:
	cast = cast.filter(can_be_used)
	var v := {"base": Gate.cut(name, 44), "how": how, "cast": cast.slice(0, 4)}
	if not is_sound(v) or not Gate.kind_words(name):
		return ""
	if Cards.can_make(v.base): # the same story once built and once drawn, or a thing of that name
		if Cards.of(v.base).get("vision", {}).get("how", "") != how:
			v.base = Gate.cut(v.base, 34) + (", the scene" if how == "scene" else ", in pictures")
		if Cards.can_make(v.base):
			return v.base
	var made := _build_together(v, v.base, null)
	if made.is_empty():
		return ""
	var one := Cards.of(cast[0])
	Cards.learn({"name": v.base, "grammar": "p", "title": v.base, "plan": one.plan, "tags": one.get("tags", []).slice(0, 2), "doing": one.get("doing", []).slice(0, 2),
		"colors": made.colors, "stretch": [1.0, 1.0, 1.0], "fact": "", "leads": v.cast.slice(0, 4), "vision": v})
	return v.base


static func _build_together(v: Dictionary, name: String, rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	var all: Array[Color] = [Color("7f9a72"), Color("a9b98a"), Color("cfc4a8"), Color("4d5a78"), Color("efe8d6"), Color("d8c08a")]
	var many: int = v.cast.size()
	var strip: bool = v.how == "strip"
	# Where each one stands: what is big at the back, the rest in front of it. Or each in its own little picture.
	var spots: Array = [[Vector3i(-5, 0, 3), Vector3i(5, 0, -4)], [Vector3i(0, 0, 5), Vector3i(-6, 0, -4), Vector3i(6, 0, -4)], [Vector3i(-6, 0, 5), Vector3i(6, 0, 5), Vector3i(-6, 0, -5), Vector3i(6, 0, -5)]][many - 2]
	var behind := 2 if many == 4 else 1
	var tall := {}
	for name_ in v.cast:
		if not Cards.can_make(name_):
			return {}
		tall[name_] = World.design_of(Cards.recipe(name_)).size.y + (20 if Cards.tags_of(name_).any(func(t: String) -> bool: return t in ["town", "woods", "stone"]) and not Reader.kind_of(Cards.of(name_).plan)[1] in ["fur", "feather"] else 0)
	var by_size: Array = v.cast.duplicate()
	by_size.sort_custom(func(a: String, b: String) -> bool: return tall[a] > tall[b])
	for i in many:
		var place := by_size.find(v.cast[i])
		var r := Cards.recipe(v.cast[i], rng)
		var d := Design.from_recipe(r)
		var colors := Design.colors_of(r)
		if d.problem != "" or colors.is_empty():
			return {}
		var most := 9.0 if strip else (14.0 if place < behind else 10.0)
		var small := d.scaled(minf((9.0 if strip else (18.0 if place < behind else 10.0)) / d.size.y, most / maxi(d.size.x, d.size.z)))
		# Of six colors, the three it has most of.
		var used := _by_use(small)
		var from := all.size()
		for k: int in used.slice(0, 3):
			all.append(colors[k])
		var at: Vector3i = spots[place] if not strip else Vector3i(6 - (i % 2) * 12, 2 if many <= 2 or i >= 2 else 14, 1)
		for c: Vector3i in small:
			var to := c + at + Vector3i(0, 0 if strip else 2, 0)
			if to.y < 30:
				out[to] = from + mini(used.find(small[c]), 2)
	if strip:
		var rows := 1 if many <= 2 else 2
		for x in range(-12, 13):
			for y in range(0, rows * 12 + 1):
				if absi(x) == 12 or x == 0 or y % 12 == 0:
					out[Vector3i(x, y, -5)] = 3
				out[Vector3i(x, y, 6)] = 4 # paper behind it
	else:
		for x in range(-12, 13):
			for z in range(-11, 12):
				if x * x / 156.0 + z * z / 132.0 <= 1.0:
					out[Vector3i(x, 0, z)] = 5
					out[Vector3i(x, 1, z)] = 1 if (x / 4 + z / 3 + 40) % 3 == 0 else 0
	var order := _by_use(out)
	return Design.settled(out, name, _nearest_six(out, all, order))


## Six colors for all of it: first the ones there are most of, but nobody may end up without any of their own.
static func _nearest_six(cells: Dictionary, all: Array[Color], order: Array) -> Array:
	var kept := []
	for i: int in order: # one for each of them, and one for the ground
		if kept.size() < 6 and not kept.any(func(k: int) -> bool: return (k < 6 and i < 6) or (k >= 6 and i >= 6 and (k - 6) / 3 == (i - 6) / 3)):
			kept.append(i)
	for i: int in order:
		if kept.size() < 6 and not kept.has(i) and kept.all(func(k: int) -> bool: return _far(all[k], all[i]) > 0.25):
			kept.append(i)
	for i: int in order:
		if kept.size() < 6 and not kept.has(i):
			kept.append(i)
	var to := {}
	for i: int in order:
		var best := 0
		for k in kept.size():
			if _far(all[i], all[kept[k]]) < _far(all[i], all[kept[best]]):
				best = k
		to[i] = best
	for c: Vector3i in cells:
		cells[c] = to[cells[c]]
	var paint := kept.map(func(i: int) -> String: return all[i].to_html(false))
	while paint.size() < 6:
		paint.append(paint[paint.size() % kept.size()])
	return paint


static func _far(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


## Makes it something it knows, and returns its name. "" if it can't be.
static func learn(v: Dictionary) -> String:
	if not is_sound(v) or not can_be_used(v.base) or (HOWS[v.how].two and not can_be_used(v.with)):
		return ""
	var name := name_of(v)
	if name.length() > 46:
		return ""
	if Cards.can_make(name):
		return name
	var one := Cards.of(v.base)
	var two := Cards.of(v.with) if HOWS[v.how].two else {}
	var made := build(v, name, null)
	if made.is_empty():
		return ""
	var doing: Array = one.get("doing", []).slice(0, 2) + two.get("doing", []).slice(0, 1) + {"with wings": ["fly"], "on wheels": ["drive"], "on legs": ["walk"], "upside down": ["sway"]}.get(v.how, [])
	Cards.learn({"name": name, "grammar": one.get("grammar", "c") if one.get("grammar", "c") in ["c", "m"] else "c", "title": name, "plan": one.plan, "tags": one.get("tags", []).slice(0, 2) + two.get("tags", []).slice(0, 1), "doing": doing,
		"colors": made.colors, "stretch": [1.0, 1.0, 1.0], "fact": "", "leads": [v.base] + ([v.with] if not two.is_empty() else []), "vision": v})
	return name


# --- In cubes ----------------------------------------------------------------------------------

## A recipe for it, or {} if nothing comes of it.
static func build(v: Dictionary, name: String, rng: RandomNumberGenerator = null) -> Dictionary:
	if v.how == YOURS:
		return {"name": name, "cubes": v.form, "colors": v.colors.duplicate()}
	if TOGETHER.has(v.how):
		return _build_together(v, name, rng)
	if not Cards.can_make(v.base):
		return {}
	var r := Cards.recipe(v.base, rng)
	var a := Design.from_recipe(r)
	var colors := Design.colors_of(r)
	if a.problem != "" or colors.is_empty():
		return {}
	var out := {}
	var b: Design = null
	var other: Array[Color] = []
	if HOWS[v.how].two:
		if not Cards.can_make(v.with):
			return {}
		var s := Cards.recipe(v.with, rng)
		b = Design.from_recipe(s)
		other = Design.colors_of(s)
		if b.problem != "" or other.is_empty():
			return {}
	var tall := a.size.y
	var wide := maxi(a.size.x, a.size.z)
	match v.how:
		"on top":
			var fit := minf(1.0, minf(17.0 / tall, 21.0 / wide))
			out = a.scaled(fit)
			var small := b.scaled(minf(12.0 / b.size.y, 0.65 * wide * fit / maxf(maxi(b.size.x, b.size.z), 1.0) + 0.12))
			out = _onto(out, _with_colors(small, 6), _top_of(out))
		"all over":
			var fit := minf(1.0, minf(22.0 / tall, 17.0 / wide))
			out = a.scaled(fit)
			var small := _with_colors(b.scaled(6.5 / maxi(b.size.y, maxi(b.size.x, b.size.z))), 6)
			var tops := _surface(out)
			var used: Array[Vector3i] = []
			for i in tops.size() * 2: # spread out, the same every time for the same name
				var at: Vector3i = tops[(i * 7919 + name.hash()) % tops.size()]
				if used.size() < 7 and used.all(func(u: Vector3i) -> bool: return Vector2(u.x - at.x, u.z - at.z).length() > 4.5):
					used.append(at)
			for at in used:
				out = _onto(out, small, at)
		"half and half":
			var h := mini(maxi(tall, 12), 26)
			var low := a.scaled(float(h) / tall)
			var high := _with_colors(b.scaled(minf(float(h) / b.size.y, 25.0 / maxi(b.size.x, b.size.z))), 6)
			for c: Vector3i in low:
				if c.y < h / 2:
					out[c] = low[c]
			for c: Vector3i in high:
				if c.y >= h / 2:
					out[c] = high[c]
		"dressed as":
			# Most of one gets the color there is most of in the other, and so on.
			out = a.scaled(1.0)
			var mine := _by_use(out)
			var theirs := _by_use(b.cells)
			for c: Vector3i in out:
				var at := mine.find(out[c])
				# Bands of its pattern, too.
				out[c] = 6 + int(theirs[(at + int(posmod(c.y, 6) == 0)) % theirs.size()])
		"inside":
			var small := a.scaled(minf(11.0 / tall, 11.0 / wide))
			for x in range(-7, 8):
				for y in range(0, 15):
					for z in range(-6, 7):
						if absi(x) == 7 or y == 0 or y == 14 or z == 6:
							out[Vector3i(x, y, z)] = 3 if int(absi(x) == 7) + int(y in [0, 14]) + int(absi(z) == 6) > 1 else 1
			for c: Vector3i in small:
				out[c + Vector3i.UP] = small[c]
		"tower":
			var by := minf(13.0 / tall, 1.0)
			out = a.scaled(by)
			for less: float in [0.75, 0.55]:
				out = _onto(out, a.scaled(by * less), _top_of(out))
		"giant":
			out = a.scaled(minf(minf(30.0 / tall, 25.0 / wide), 1.7))
		"tiny":
			out = a.scaled(maxf(5.0 / tall, 0.3))
		"on legs":
			var up := a.scaled(minf(1.0, 20.0 / tall))
			for c: Vector3i in up:
				out[c + Vector3i(0, 8, 0)] = up[c]
			for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var under := _lowest_near(out, corner * wide * 0.22)
				for y in range(0, under.y):
					out[Vector3i(under.x, y, under.z)] = 3
				for foot: Vector3i in [Vector3i.ZERO, Vector3i(int(corner.x), 0, 0), Vector3i(0, 0, int(corner.y))]:
					out[Vector3i(under.x, 0, under.z) + foot] = 3
		"on wheels":
			var up := a.scaled(minf(1.0, minf(25.0 / tall, 19.0 / maxi(a.size.z, 1))))
			var half := 2
			for c: Vector3i in up:
				out[c + Vector3i(0, 4, 0)] = up[c]
				if c.y < 3:
					half = maxi(half, absi(c.z))
			var apart := maxi(int(a.size.x * 0.3), 4)
			for x: int in [-apart, apart]:
				for z in range(-half - 1, half + 2):
					out[Vector3i(x, 3, z)] = 3
				for side: int in [-half - 2, half + 2]:
					for dx in range(-3, 4):
						for dy in range(-3, 4):
							if dx * dx + dy * dy <= 11:
								out[Vector3i(x + dx, 3 + dy, side)] = 2 if dx * dx + dy * dy <= 1 else 3
			for x in range(-apart, apart + 1):
				for z in range(-1, 2):
					out[Vector3i(x, 4, z)] = 3
		"with wings":
			out = a.scaled(minf(1.0, minf(24.0 / tall, 19.0 / wide)))
			var at := int(_height(out) * 0.55)
			for side: int in [-1, 1]:
				var from := 0
				for c: Vector3i in out.keys():
					if c.y == at and absi(c.x) < 2:
						from = maxi(from, c.z * side)
				for i in range(0, 12 - from):
					var chord := int(5.0 * (1.0 - float(i) / 13.0)) + 1
					for x in range(-chord / 2 - 1, chord / 2 + 1):
						out[Vector3i(x, at + i / 3, (from + i) * side)] = 2 if i % 3 else 1
		"upside down":
			for c: Vector3i in a.cells:
				out[Vector3i(c.x, a.low.y + tall - 1 - c.y, c.z)] = a.cells[c]
		"half":
			var to := a.low.z + a.size.z / 2
			for c: Vector3i in a.cells:
				if c.z >= to:
					var edge := c.z == to and [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN].all(func(d: Vector3i) -> bool: return a.cells.has(c + d))
					out[c] = (2 if (c.x * c.x + (c.y - tall / 2) * (c.y - tall / 2)) % 9 > 2 else 4) if edge else a.cells[c]
	var paint := _six(out, colors, other)
	return Design.settled(out, name, paint)


## Room for both palettes: the colors there are most of, and everything else as the nearest of these.
static func _six(cells: Dictionary, one: Array[Color], two: Array[Color]) -> Array:
	var all := one + two
	while all.size() < 12:
		all.append(all[all.size() % one.size()])
	var order := _by_use(cells)
	var kept: Array = order.slice(0, 6)
	# Whatever is small, like an eye or a flower, must not lose all its colors.
	if not two.is_empty() and kept.filter(func(i: int) -> bool: return i >= 6).size() < 2:
		var more := order.filter(func(i: int) -> bool: return i >= 6).slice(0, 2)
		if order.size() > 6:
			kept = order.filter(func(i: int) -> bool: return i < 6).slice(0, 6 - more.size()) + more
	var to := {}
	for i: int in order:
		var best := 0
		for k in kept.size():
			var a: Color = all[i]
			var b: Color = all[kept[k]]
			var c: Color = all[kept[best]]
			if _far(a, b) < _far(a, c):
				best = k
		to[i] = kept.find(i) if kept.has(i) else best
	for c: Vector3i in cells:
		cells[c] = to[cells[c]]
	var paint := kept.map(func(i: int) -> String: return all[i].to_html(false))
	while paint.size() < 6:
		paint.append(paint[paint.size() % kept.size()])
	return paint


static func _by_use(cells: Dictionary) -> Array:
	var count := {}
	for c: Vector3i in cells:
		count[cells[c]] = count.get(cells[c], 0) + 1
	var order := count.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return count[a] > count[b])
	return order


static func _with_colors(cells: Dictionary, more: int) -> Dictionary:
	var out := {}
	for c: Vector3i in cells:
		out[c] = cells[c] + more
	return out


static func _height(cells: Dictionary) -> int:
	var top := 0
	for c: Vector3i in cells:
		top = maxi(top, c.y + 1)
	return top


## The cube to stand on: high up, and near the middle.
static func _top_of(cells: Dictionary) -> Vector3i:
	var best := Vector3i.ZERO
	var most := -INF
	for c: Vector3i in cells:
		if not cells.has(c + Vector3i.UP):
			var worth := c.y - 0.6 * Vector2(c.x, c.z).length()
			if worth > most:
				most = worth
				best = c
	return best


## Every cube with nothing above it.
static func _surface(cells: Dictionary) -> Array[Vector3i]:
	var top := {}
	for c: Vector3i in cells:
		var key := Vector2i(c.x, c.z)
		if not top.has(key) or c.y > top[key].y:
			top[key] = c
	var out: Array[Vector3i] = []
	out.assign(top.values())
	return out


static func _onto(cells: Dictionary, small: Dictionary, at: Vector3i) -> Dictionary:
	var foot := Vector3i(99, 0, 99)
	for c: Vector3i in small:
		if c.y == 0 and absi(c.x) + absi(c.z) < absi(foot.x) + absi(foot.z):
			foot = c
	for c: Vector3i in small:
		var to := at + Vector3i(c.x - foot.x, c.y + 1, c.z - foot.z)
		if to.y < 30:
			cells[to] = small[c]
	return cells


static func _lowest_near(cells: Dictionary, at: Vector2) -> Vector3i:
	var best := Vector3i(0, 8, 0)
	var least := INF
	for c: Vector3i in cells:
		if c.y >= 8 and not cells.has(c + Vector3i.DOWN):
			var far := Vector2(c.x, c.z).distance_to(at) + 0.6 * (c.y - 8)
			if far < least:
				least = far
				best = c
	return best
