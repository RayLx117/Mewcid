class_name Monument
extends RefCounted
## What the raccoon builds that nobody can live in: statues as high as houses, fountains, columns, arches, and now and then
## something that is only how he feels. It stands in the middle of a paved place of its own, which is a garden like any other
## (see garden.gd, style "monument"), so it's measured, drawn, built, changed and saved like everything of his.
##
## None of it is a finished model. A page or your words say which form it has, how high it is and what it's made of (read),
## whatever anybody here has a shape for can stand on top, at any size, and his mood bends it (felt).
##
## The work, kept in the plan as "work": {"form": see FORMS, "tall": metres, "steps", "bowls", "jets", "matter": see MATTERS,
##   "way": how it is bent, see WAYS, "cubes": the figure (packed as in design.gd), "colors", "of": what it shows}

const STYLE := "monument"
const FORMS := ["statue", "fountain", "column", "obelisk", "arch", "feeling", "machine"]
const MATTERS := {"as it is": "", "stone": "a7a49c", "marble": "e6e2da", "bronze": "8a6a45", "copper": "6fa892", "gold": "d9b04a", "iron": "5a5e68", "patchwork": ""}
## turn: how often it winds around itself on the way up. slices: how much of it is air. lean and wave: metres. stretch: how much higher than wide.
const WAYS := {"turn": [-1.5, 1.5], "slices": [0.0, 0.5], "lean": [-1.6, 1.6], "wave": [0.0, 0.9], "stretch": [0.7, 1.6], "arms": [1.0, 6.0], "taper": [0.0, 0.95], "swell": [-0.6, 0.9], "glow": [0.0, 1.0]}
const TALL := [2.5, 15.0]
const MOST := 900                 # blocks of a figure
const ALONE := 2400               # and of one of yours, that is nothing but the figure, see plan_sheet.gd
const CUBES := 24000              # small ones in the biggest of them, see real_thing.gd
const LONG := 5                   # cubes in one block
## Words for what he makes. In what order: the first form that a title names, then the one a page names most.
const WORDS := {
	"machine": Machine.ABOUT,
	"fountain": "fountains?|water ?jets?|water feature",
	"obelisk": "obelisks?|needle|steles?|stelae|menhirs?|standing stones?|monoliths?",
	"arch": "triumphal arch(?:es)?|arch(?:es)?|gateways?|torii",
	"column": "columns?|pillars?|totem poles?|victory column",
	"feeling": "abstract (?:art|sculpture)|kinetic sculpture|land art|installation art|environmental sculpture",
	"statue": "statues?|sculptures?|coloss(?:us|i|al)|monuments?|memorials?|busts?|figures?|topiary|giant|landmark",
}
const MADE_OF := {"bronze": "bronze", "copper": "copper|verdigris", "gold": "gold|golden|gilded", "marble": "marble|alabaster", "stone": "stone|granite|limestone|sandstone|concrete|rock", "iron": "iron|steel|metal", "patchwork": "mosaic|tiles?|colou?rful|patchwork"}
## The word in what you ask for.
const ORDERS := {"statue": "statue", "sculpture": "statue", "monument": "statue", "colossus": "statue", "memorial": "statue", "totem pole": "column", "column": "column", "obelisk": "obelisk", "fountain": "fountain", "arch": "arch"}


static func form_of(building: String) -> String:
	return ORDERS.get(building, "machine" if Machine.is_order(building) else "")


# --- Where the ideas come from ---------------------------------------------------------------

## What a page (or what you said) tells about such a thing: only what it says. {} if it isn't about one.
static func read(text: String, title: String) -> Dictionary:
	var said := (title + ". " + text.left(12000)).to_lower()
	var form := ""
	var most := 0
	for f: String in WORDS:
		if Pastime._match("(?i)\\b(?:%s)\\b" % WORDS[f]).search(title) and form == "":
			form = f
			most = 99
	if form == "":
		for f: String in WORDS:
			var n := Pastime._match("(?i)\\b(?:%s)\\b" % WORDS[f]).search_all(said).size()
			if n > most:
				most = n
				form = f
		if most < 4: # only mentioned
			return {}
	var out := {"form": form, "name": Gate.cut(Gate.plain(title), 40)}
	var top := 0
	for m: String in MADE_OF:
		var n := Pastime._match("(?i)\\b(?:%s)\\b" % MADE_OF[m]).search_all(said).size()
		if n > top:
			top = n
			out.matter = m
	var high := Manner._metres(said, "(?:high|tall|in height)")
	if high > 0.5: # a hundred metres are a lot, but not twenty times as much as five
		out.tall = clampf(2.5 + 2.4 * log(1.0 + high * 0.5), TALL[0], TALL[1])
	for row: Array in [["bowls", "bowls?|basins?|tiers?|tiered"], ["jets", "jets?|spouts?|nozzles?|sprays?"], ["steps", "steps|plinth|pedestal|terraces?"]]:
		var hits := Pastime._match("(?i)(?:\\b(two|three|four|five|six|eight|\\d{1,2})[ -](?:\\w+ )?)?\\b(?:%s)\\b" % row[1]).search_all(said)
		if not hits.is_empty():
			var many := 0
			for h in hits:
				many = maxi(many, {"two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "eight": 8}.get(h.get_string(1), h.get_string(1).to_int()))
			out[row[0]] = clampi(many if many > 0 else 2, 1, 8 if row[0] == "jets" else 4)
	if Pastime._match("(?i)\\b(?:spiral|twist\\w*|helix|helical|corkscrew)\\b").search(said):
		out.way = {"turn": 1.0}
	elif Pastime._match("(?i)\\b(?:lean\\w*|tilt\\w*)\\b").search(said):
		out.way = {"lean": 1.2}
	var of := shows(title + ". " + text.left(3000))
	if of != "":
		out.of = of
	if form == "machine":
		out.merge(Machine.read(said))
	return out


## "A giant statue of a sleeping cat", "in the shape of an egg": something there is a shape for, or "".
static func shows(said: String) -> String:
	Reader._begin()
	for hit in Pastime._match("(?i)\\b(?:statues?|sculptures?|figures?|depict(?:s|ing)|represent(?:s|ing)|shape|shaped like|looks like|topped by|in the form)(?: of)? (?:an? |the |two |three |four )?(?:giant |large |huge |colossal )?([a-z' -]{3,40})").search_all(said):
		for word in hit.get_string(1).to_lower().split(" ", false):
			for one: String in [word, word.trim_suffix("s")]:
				if one.length() > 2 and not Reader._match("^(?:%s)$" % "|".join(PackedStringArray(WORDS.values())), one) and (Cards.can_make(one) or Reader._nouns.has(one)):
					return one
	return ""


## Something that is only how it feels in there right now. Nobody could look this up.
static func felt(f: Feelings, rng: RandomNumberGenerator) -> Dictionary:
	var n: Dictionary = f.now
	var odd := func(much: float) -> float: return rng.randfn(0.0, much)
	return {"form": "feeling", "tall": clampf(7.0 + 3.0 * n.pride + 2.0 * n.energy + odd.call(2.0), 4.0, TALL[1]), "steps": rng.randi_range(1, 3), "matter": "patchwork" if n.joy > 0.35 else (["stone", "marble", "bronze", "copper", "iron"] as Array)[rng.randi() % 5],
		"way": {"turn": clampf(signf(rng.randf() - 0.5) * (0.35 + 0.9 * maxf(n.interest, 0.0)) + odd.call(0.25), -1.5, 1.5), # curious things wind
			"slices": clampf(0.18 - 0.3 * n.company + odd.call(0.12), 0.0, 0.5), # alone, there is air in it
			"lean": clampf(-1.2 * minf(n.calm, 0.0) * signf(rng.randf() - 0.5) + odd.call(0.35), -1.6, 1.6), # not calm, not straight
			"wave": clampf(0.25 + 0.45 * n.joy + odd.call(0.15), 0.0, 0.9), "stretch": clampf(1.0 + 0.4 * n.energy + odd.call(0.1), 0.7, 1.6),
			"arms": float(clampi(roundi(2.8 + 1.2 * f.who.open + odd.call(1.6)), 1, 6)), "taper": clampf(0.55 - 0.4 * n.pride + odd.call(0.2), 0.0, 0.95), # proud things don't get thin
			"swell": clampf(0.5 * n.joy + odd.call(0.3), -0.6, 0.9), "glow": clampf(0.3 + 0.5 * n.joy + odd.call(0.2), 0.0, 1.0)}}


## Why it looks like that, the way he would say it.
static func why(work: Dictionary) -> String:
	if work.form == "machine":
		return Senses._first(Machine.how(work))
	var w: Dictionary = work.get("way", {})
	var says := []
	if absf(w.get("turn", 0.0)) > 0.6:
		says.append("It turns, because I kept thinking.")
	if absf(w.get("lean", 0.0)) > 0.5:
		says.append("It leans. So did I.")
	if w.get("slices", 0.0) > 0.25:
		says.append("There's air in it. You can see through to the other side of it.")
	if w.get("wave", 0.0) > 0.5:
		says.append("It couldn't stand still.")
	if w.get("taper", 1.0) < 0.2:
		says.append("It's as wide on top as it is below. It isn't sorry.")
	return " ".join(PackedStringArray(says.slice(0, 2))) if not says.is_empty() else "It's straight and quiet. It was that kind of day."


## A whole work out of what he read or you said. idea: see read. of: what stands on it. "" for nothing.
static func made(idea: Dictionary, of: String, manner: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var form: String = idea.get("form", "statue")
	var way := {}
	for key: String in idea.get("way", {}):
		way[key] = idea.way[key]
	var work := {"form": form, "tall": idea.get("tall", rng.randf_range(4.5, 9.5)), "steps": idea.get("steps", rng.randi_range(1, 3)), "bowls": idea.get("bowls", rng.randi_range(1, 3)), "jets": idea.get("jets", rng.randi_range(3, 8)),
		"matter": idea.get("matter", ["as it is", "as it is", "stone", "bronze", "marble", "patchwork"][rng.randi() % 6]), "way": way, "of": ""}
	if of != "" and Show.get_to_know(of):
		put(work, Cards.recipe(of), of)
	if form == "machine":
		Machine.made(work, idea, idea.get("known", []), rng)
	if form == "statue" and not work.has("cubes"): # nobody knows what it should show. Then it shows that
		work.form = "obelisk" if manner.get("roof", "") == "flat" else "column"
	return work


## Puts something on it: any recipe, whatever size it had.
static func put(work: Dictionary, recipe: Dictionary, name: String, most := MOST) -> void:
	var d := Design.from_recipe(recipe)
	if d.problem != "":
		return
	for step in range(1, 7):
		var cells := {}
		for cube: Array in d.coarse(step):
			var p: Vector3 = (cube[0] / d.cube + Vector3(d.size.x, 0, d.size.z) * 0.5) / step - Vector3.ONE * 0.5
			cells[Vector3i(p.round())] = int(cube[2])
		if rows(cells).size() <= most:
			if cells.is_empty():
				return
			work.cubes = Design.packed(cells)
			work.colors = Design.colors_of(recipe).map(func(c: Color) -> String: return c.to_html(false))
			work.of = name
			if FineSkin.has(FineSkin.key_of(recipe)):
				work.skin = FineSkin.key_of(recipe)
			return


## Only what can be seen, in rows: [first cube, how many, color].
static func rows(cells: Dictionary) -> Array:
	var out := []
	var keys: Array = cells.keys()
	keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y < b.y if a.y != b.y else (a.z < b.z if a.z != b.z else a.x < b.x))
	for c: Vector3i in keys:
		if [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK].all(func(d: Vector3i) -> bool: return cells.has(c + d)):
			continue
		var last: Array = out[-1] if not out.is_empty() else []
		if not last.is_empty() and last[1] < LONG and last[2] == cells[c] and last[0] + Vector3i(last[1], 0, 0) == c:
			last[1] += 1
		else:
			out.append([c, 1, cells[c]])
	return out


# --- How big it is ---------------------------------------------------------------------------

## Half of what it takes up on the ground. A place for it has to be a good deal wider.
static func foot(work: Dictionary) -> float:
	if work.has("spread"):
		return maxf(work.spread[0], work.spread[1])
	match work.form:
		"machine": return Machine.foot(work)
		"fountain": return clampf(1.3 + work.tall * 0.2, 1.7, 3.2)
		"arch": return clampf(work.tall * 0.42, 1.9, 3.4)
		"column", "obelisk": return clampf(0.7 + work.tall * 0.1 + work.steps * 0.2, 1.0, 2.6)
	return clampf(0.9 + work.tall * 0.17 + work.steps * 0.15, 1.2, 3.3)


## How many tiles the place for it needs.
static func tiles(work: Dictionary) -> Vector2i:
	return Vector2i.ONE * (clampi(ceili((foot(work) * 2.0 + 2.8) / Halls.TILE), 4, 74) if work.has("spread") else clampi(ceili((foot(work) * 2.0 + 5.4) / Halls.TILE), 5, 8))


## [Rect2, how high], from the middle: what nobody walks through. One can walk through an arch.
static func bodies(work: Dictionary) -> Array:
	var r := foot(work)
	if work.has("spread") and work.tall > 9.0 and work.has("cubes"): # so big that one walks through between its legs
		return _feet(work)
	if work.has("spread"):
		return [[Rect2(-work.spread[0], -work.spread[1], work.spread[0] * 2.0, work.spread[1] * 2.0), float(work.tall)]]
	if work.form == "machine":
		return Machine.bodies(work)
	if work.form == "arch":
		var leg := r * 0.34
		return [[Rect2(-r, -leg, leg * 1.2, leg * 2.0), float(work.tall)], [Rect2(r - leg * 1.2, -leg, leg * 1.2, leg * 2.0), float(work.tall)]]
	return [[Rect2(-r, -r, r * 2.0, r * 2.0), minf(work.tall, 6.0)]]


static var _stands := {}           # what was worked out once

## What of it comes further down than somebody is high, in few boxes.
static func _feet(work: Dictionary) -> Array:
	var name := hash([work.cubes, work.tall, work.spread, work.get("base", 0)])
	if _stands.has(name):
		return _stands[name]
	var cells := Design.unpacked(work.cubes, CUBES)
	var low := Vector3i.MAX
	var top := Vector3i.MIN
	for c: Vector3i in cells:
		low = low.min(c)
		top = top.max(c)
	var size := Vector3(top - low + Vector3i.ONE)
	var around := 1.0 if int(work.get("base", 0)) == 0 else 1.18
	var unit: float = maxf(work.spread[0], work.spread[1]) * 2.0 / around / maxf(size.x, size.z)
	var under := high_of_base(int(work.get("base", 0)), maxf(work.spread[0], work.spread[1]) * 2.0 / around)
	var out := []
	if under > 0.0:
		out.append([Rect2(-work.spread[0], -work.spread[1], work.spread[0] * 2.0, work.spread[1] * 2.0), under])
	var step := maxi(ceili(maxf(size.x, size.z) / 26.0), 1)
	var there := {}
	for c: Vector3i in cells:
		if (c.y - low.y) * unit + under < 2.4:
			var p := Vector2i((c.x - low.x) / step, (c.z - low.z) / step)
			there[p] = maxf(there.get(p, 0.0), (c.y - low.y + 1) * unit + under)
	var spots := there.keys()
	spots.sort()
	for p: Vector2i in spots:
		if not there.has(p):
			continue
		var n := Vector2i.ONE
		while there.has(p + Vector2i(0, n.y)):
			n.y += 1
		while range(n.y).all(func(y: int) -> bool: return there.has(p + Vector2i(n.x, y))):
			n.x += 1
		var high := 0.0
		for x in n.x:
			for y in n.y:
				high = maxf(high, there[p + Vector2i(x, y)])
				there.erase(p + Vector2i(x, y))
		out.append([Rect2((Vector2(p * step) - Vector2(size.x, size.z) * 0.5) * unit, Vector2(n * step) * unit), high])
	if _stands.size() > 60:
		_stands.clear()
	_stands[name] = out
	return out


# --- Blocks ------------------------------------------------------------------------------------

static func matter_of(w: Dictionary, colors: Array) -> Color:
	return Color(MATTERS[w.matter]) if MATTERS[w.matter] != "" else colors[1].lerp(Color("b9b2a6"), 0.35)


static func blocks(out: Array, plan: Dictionary, colors: Array, pave: Color, rng: RandomNumberGenerator) -> void:
	var w: Dictionary = plan.work
	var r := foot(w)
	var tall: float = w.tall
	var base := matter_of(w, colors)
	var layer := [0] # what goes up first
	var part := func(p: Vector3, s: Vector3, c: Color, shade := 0.8, lamp := 0.0, stage := 1, turn := 0.0) -> void:
		Blueprint._add(out, stage, p, s, c, shade, lamp, false, turn, 60 + layer[0])
	var tint := func(c: Color) -> Color: return Color.from_ok_hsl(fposmod(rng.randf() * 0.25 + colors[3].ok_hsl_h, 1.0), 0.5, 0.66) if w.matter == "patchwork" else c.lightened(rng.randf() * 0.07)
	var water := Color.from_ok_hsl(0.56, 0.5, 0.55)
	var y := 0.05
	if w.has("alone"):
		var under := _base(part, w, base if MATTERS[w.matter] != "" else pave.lerp(Color(MATTERS.stone), 0.5), y)
		_figure(out, w, Vector3(0, y + under, 0), tall - under, r + 0.05, base, rng, layer[0], RealThing.MOST if w.has("real") else ALONE)
		return
	if w.form == "machine": # and what moves on it, see machines.gd
		Machine.blocks(w, colors, base, part)
		var perch := Machine.perch(w)
		if not perch.is_empty():
			_figure(out, w, perch[0], perch[1], perch[2], base, rng, 40, 300)
		return
	if w.form == "arch":
		var leg := r * 0.34
		var span := r - leg * 1.2
		var spring := tall * 0.52
		var n := maxi(roundi(spring / 0.6), 3)
		for i in n:
			layer[0] = i
			for s: float in [-1.0, 1.0]:
				for z: float in [-0.5, 0.5]:
					part.call(Vector3(s * (r - leg * 0.6), y + (i + 0.5) * spring / n, z * leg), Vector3(leg * (1.2 if i > 0 else 1.45), spring / n - 0.03, leg * (0.97 if i > 0 else 1.15)), tint.call(base), 0.7 + 0.1 * (i % 2), 0.0, 1 if i < 2 else 2)
		var stones := 11
		for i in stones: # the round part, stone by stone, from both sides to the middle
			var a := PI * (i + 0.5) / stones
			layer[0] = n + mini(i, stones - 1 - i)
			part.call(Vector3(cos(a) * (span + leg * 0.35), y + spring + sin(a) * (span + leg * 0.35), 0), Vector3(leg * 0.95, leg * 0.95, leg * 1.9), tint.call(base), 0.95 if i == stones / 2 else 0.78, 0.0, 3)
		var top := y + spring + span + leg * 0.7
		layer[0] = n + stones
		for i in 6:
			part.call(Vector3((i - 2.5) * r * 0.36, top + 0.2, 0), Vector3(r * 0.35, 0.4, leg * 2.2), tint.call(base), 0.9, 0.0, 5)
		_figure(out, w, Vector3(0, top + 0.4, 0), tall * 0.4, r * 0.8, base, rng, layer[0] + 1)
		return
	var steps := int(w.steps)
	for i in steps:
		var wide := (r - i * 0.24) * 2.0
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			part.call(Vector3(q.x * wide * 0.25, y + 0.13, q.y * wide * 0.25), Vector3(wide * 0.5 - 0.03, 0.26, wide * 0.5 - 0.03), pave.lerp(base, 0.4), 0.66 + 0.08 * (i % 2) + 0.03 * rng.randf(), 0.0, 0 if i == 0 else 1)
		y += 0.26
		layer[0] += 1
	var inner := r - (steps - 1) * 0.24
	match w.form:
		"fountain":
			var rim := inner * 0.96
			for i in 4: # the pool
				var d := Vector3(cos(i * PI * 0.5), 0, sin(i * PI * 0.5))
				part.call(d * (rim - 0.16) + Vector3(0, y + 0.22, 0), Vector3(0.32, 0.44, rim * 2.0) if i % 2 == 0 else Vector3(rim * 2.0, 0.44, 0.32), tint.call(base), 0.85)
			part.call(Vector3(0, y + 0.15, 0), Vector3(rim * 2.0 - 0.6, 0.26, rim * 2.0 - 0.6), water, 0.9, 0.35)
			var bowls := int(w.bowls)
			var shaft: float = tall * (0.62 if w.has("cubes") else 0.86) - 0.4
			var from := y + 0.2
			for i in bowls:
				layer[0] += 1
				var up := shaft / bowls
				var wide := rim * (1.15 - 0.3 * i) * 0.92 if bowls < 4 else rim * (1.1 - 0.24 * i) * 0.92
				var thick := lerpf(0.55, 0.26, i / maxf(bowls, 1.0))
				part.call(Vector3(0, from + up * 0.5, 0), Vector3(thick, up, thick), tint.call(base), 0.78, 0.0, 2)
				part.call(Vector3(0, from + up * 0.5, 0), Vector3(thick * 1.5, up * 0.16, thick * 1.5), tint.call(base), 0.92, 0.0, 2)
				from += up
				part.call(Vector3(0, from, 0), Vector3(wide * 0.7, 0.14, wide * 0.7), tint.call(base), 0.74, 0.0, 2)
				part.call(Vector3(0, from + 0.12, 0), Vector3(wide, 0.14, wide), tint.call(base), 0.94, 0.0, 2)
				part.call(Vector3(0, from + 0.2, 0), Vector3(wide - 0.2, 0.05, wide - 0.2), water.lightened(0.1), 1.0, 0.4, 6)
				for k in 4: # it runs over
					var d := Vector3(cos(k * PI * 0.5 + (i % 2) * PI * 0.25), 0, sin(k * PI * 0.5 + (i % 2) * PI * 0.25))
					part.call(d * wide * (0.52 if i % 2 == 0 else 0.7) + Vector3(0, from + 0.1 - up * 0.5 + (0.1 if i == 0 else 0.0), 0), Vector3(0.09, up - 0.1, 0.09), water.lightened(0.25), 1.05, 0.5, 6)
			layer[0] += 1
			for k in int(w.jets):
				var a := TAU * k / float(w.jets)
				var d := Vector3(cos(a), 0, sin(a))
				for i in 4: # from the rim to the middle, in a bow
					var t := (i + 0.5) / 4.0
					part.call(d * rim * lerpf(0.82, 0.3, t) + Vector3(0, y + 0.3 + sin(t * PI) * tall * 0.26, 0), Vector3(0.1, 0.24, 0.1), water.lightened(0.3), 1.08, 0.55, 6)
			if w.has("cubes"):
				_figure(out, w, Vector3(0, from + 0.2, 0), tall * 0.38, rim * 0.55, base, rng, layer[0] + 1)
			else:
				part.call(Vector3(0, from + 0.2 + tall * 0.07, 0), Vector3(0.14, tall * 0.14, 0.14), water.lightened(0.35), 1.1, 0.6, 6)
		"column":
			var up: float = tall * (0.6 if w.has("cubes") else 0.92)
			var wide := inner * 0.62
			var n := maxi(roundi(up / 0.7), 4)
			part.call(Vector3(0, y + 0.2, 0), Vector3(wide * 1.7, 0.4, wide * 1.7), tint.call(base), 0.72)
			for i in n:
				layer[0] += 1
				var t := (i + 0.5) / n
				var s := wide * (1.0 - 0.16 * t)
				_bent(part, w, Vector3(0, y + 0.4 + (up - 0.4) * t, 0), Vector3(s, (up - 0.4) / n - 0.03, s), tint.call(base), t, 0.7 + 0.08 * (i % 2), 2)
			layer[0] += 1
			var at := _moved(w, Vector3(0, y + up, 0), 1.0)
			part.call(at + Vector3(0, 0.12, 0), Vector3(wide * 1.35, 0.24, wide * 1.35), tint.call(base), 0.95, 0.0, 3)
			if w.has("cubes"):
				_figure(out, w, at + Vector3(0, 0.24, 0), tall * 0.38, inner, base, rng, layer[0] + 1)
			else:
				part.call(at + Vector3(0, 0.24 + wide * 0.35, 0), Vector3.ONE * wide * 0.7, Blueprint.GLOW, 0.95, 0.8, 5, PI * 0.25)
		"obelisk":
			var up := tall * 0.86
			var wide := inner * 0.72
			var n := maxi(roundi(up / 0.75), 4)
			for i in n:
				layer[0] += 1
				var t := (i + 0.5) / n
				var s := wide * (1.0 - 0.42 * t)
				_bent(part, w, Vector3(0, y + up * t, 0), Vector3(s, up / n - 0.02, s), tint.call(base), t, 0.72 + 0.06 * (i % 2), 2)
			for i in 3:
				layer[0] += 1
				var s := wide * 0.56 * (1.0 - 0.3 * i)
				part.call(_moved(w, Vector3(0, y + up + (i + 0.5) * tall * 0.045, 0), 1.0), Vector3(s, tall * 0.045, s), Color(MATTERS.gold), 0.95, 0.15, 5)
			if w.has("cubes"): # small ones of it, on every side
				for k in 4:
					var d := Vector3(cos(k * PI * 0.5), 0, sin(k * PI * 0.5)) * (inner * 0.74)
					_figure(out, w, d + Vector3(0, y, 0), minf(tall * 0.16, 1.2), inner * 0.24, base, rng, layer[0], 120)
		"feeling":
			_feeling(part, w, y, inner, tall - y, colors, tint, base, layer, rng)
			if w.has("cubes"):
				_figure(out, w, _moved(w, Vector3(0, y + (tall - y) * 0.98, 0), 1.0), tall * 0.24, inner * 0.6, base, rng, layer[0] + 1)
		_:
			var block := minf(tall * 0.16, 1.5)
			var wide := inner * 1.5
			part.call(Vector3(0, y + block * 0.5, 0), Vector3(wide * 0.86, block, wide * 0.86), tint.call(base), 0.7)
			part.call(Vector3(0, y + block + 0.09, 0), Vector3(wide, 0.18, wide), tint.call(base), 0.92)
			_figure(out, w, Vector3(0, y + block + 0.18, 0), tall - y - block - 0.18, inner * 1.15, base, rng, layer[0] + 1)


## Where something ends up that leans and swings. t: how far up it is.
static func _moved(w: Dictionary, p: Vector3, t: float) -> Vector3:
	var way: Dictionary = w.way
	return p + Vector3(way.get("lean", 0.0) * t * t, 0, 0) + Vector3(sin(t * TAU), 0, cos(t * TAU) - 1.0) * way.get("wave", 0.0) * 0.45


static func _bent(part: Callable, w: Dictionary, p: Vector3, s: Vector3, c: Color, t: float, shade: float, stage: int) -> void:
	var turn: float = w.way.get("turn", 0.0) * t * PI
	part.call(_moved(w, p, t), s, c, shade, 0.0, stage, turn if absf(turn) > 0.07 else 0.0)


## The figure, as high as there is room for it and not wider than wide on every side. His mood bends this, too.
static func _figure(out: Array, w: Dictionary, at: Vector3, high: float, wide: float, base: Color, rng: RandomNumberGenerator, first: int, most := MOST) -> void:
	if not w.has("cubes") or high < 0.3:
		return
	var cells := Design.unpacked(w.cubes, CUBES)
	if cells.is_empty():
		return
	var low: Vector3i = cells.keys()[0]
	var top := low
	for c: Vector3i in cells:
		low = low.min(c)
		top = top.max(c)
	var size := Vector3(top - low + Vector3i.ONE)
	var unit := minf(high / size.y, wide * 2.0 / maxf(size.x, size.z))
	var all := rows(cells)
	var every := ceili(all.size() / float(most))
	if every > 1: # from far away it's still that
		var few := {}
		for c: Vector3i in cells:
			few[Vector3i((Vector3(c - low) / every).floor())] = cells[c]
		cells = few
		all = rows(cells)
		low = Vector3i.ZERO
		unit *= every
		size /= every
	var colors: Array = w.colors.map(func(c: String) -> Color: return Color(c))
	var way: Dictionary = w.way
	var skin := {} # the same very finely, see fine_skin.gd. It comes out of these blocks from the bottom up
	if w.get("much", 2) > 0 and way.is_empty() and w.form != "feeling":
		var paints: Array[Color] = []
		for c: Color in colors:
			match w.matter:
				"as it is": paints.append(c)
				"patchwork": paints.append(Manner.quiet(c.lerp(Color.from_ok_hsl(rng.randf(), 0.5, 0.65), 0.4)))
				_: paints.append(Manner.quiet(base * (0.72 + 0.42 * c.get_luminance())))
		skin = {"key": w.get("skin", ""), "cubes": w.cubes, "colors": paints, "much": int(w.get("much", 2)), "at": at, "turned": Basis(Vector3.UP, -PI * 0.5 * int(w.get("turned", 0))), "long": unit * maxf(size.x, maxf(size.y, size.z))}
	for r: Array in all:
		var y: int = r[0].y - low.y
		var t := y / maxf(size.y, 1.0)
		var gone: float = way.get("slices", 0.0)
		if gone > 0.12 and y % 4 == 3 and w.form == "feeling":
			continue
		var p := Vector3(r[0].x - low.x + r[1] * 0.5 - size.x * 0.5, y + 0.5, r[0].z - low.z + 0.5 - size.z * 0.5) * unit
		var c: Color = colors[r[2] % colors.size()]
		var shade := 0.72 + 0.2 * t + 0.05 * rng.randf()
		match w.matter:
			"as it is": pass
			"patchwork": c = c.lerp(Color.from_ok_hsl(rng.randf(), 0.5, 0.65), 0.55)
			_: # one material, but what was dark on it stays darker
				shade *= 0.72 + 0.42 * c.get_luminance()
				c = base
		Blueprint._add(out, 5, at + p, Vector3(unit * r[1], unit, unit), Manner.quiet(c) if w.matter != "as it is" else c, shade, 0.06 if w.matter == "as it is" else 0.0, false, 0.0, 60 + first + y)
		if not skin.is_empty():
			out[-1].append_array([Basis(), 0.0, skin])


## What a figure of yours stands on, if you want it to stand on something: how high that is.
static func high_of_base(kind: int, wide: float) -> float:
	return [0.0, clampf(wide * 0.09, 0.3, 0.9), clampf(wide * 0.32, 0.8, 4.0)][kind]


static func _base(part: Callable, w: Dictionary, color: Color, y: float) -> float:
	var kind := int(w.get("base", 0))
	if kind == 0 or not w.has("spread"):
		return 0.0
	var wide := Vector2(w.spread[0], w.spread[1]) * 2.0
	var high := high_of_base(kind, maxf(wide.x, wide.y) / 1.18)
	var rows := [[0.0, 0.34, 1.0], [0.34, 0.67, 0.93], [0.67, 1.0, 0.86]] if kind == 1 else [[0.0, 0.14, 1.0], [0.14, 0.24, 0.92], [0.24, 0.8, 0.84], [0.8, 0.9, 0.9], [0.9, 1.0, 0.96]]
	for i in rows.size():
		var row: Array = rows[i]
		var size := wide * float(row[2])
		var tall: float = (row[1] - row[0]) * high
		var n := Vector2i(maxi(roundi(size.x / 1.1), 1), maxi(roundi(size.y / 1.1), 1))
		var lines := maxi(roundi(tall / 0.55), 1)
		for l in lines:
			for x in n.x:
				for z in n.y:
					if x > 0 and z > 0 and x < n.x - 1 and z < n.y - 1: # nobody sees in there
						continue
					var each := Vector3(size.x / n.x, tall / lines, size.y / n.y)
					part.call(Vector3((x + 0.5) * each.x - size.x * 0.5, y + row[0] * high + (l + 0.5) * each.y, (z + 0.5) * each.z - size.y * 0.5), each - Vector3.ONE * 0.02, color, 0.7 + 0.07 * ((x + z + l) % 2) + (0.1 if i in [1, 3] else 0.0), 0.0, 1)
		part.call(Vector3(0, y + (row[1]) * high - 0.02, 0), Vector3(size.x - 0.04, 0.04, size.y - 0.04), color, 0.84, 0.0, 1)
	return high


## Arms that go up around a middle, and what he felt decides how.
static func _feeling(part: Callable, w: Dictionary, y: float, wide: float, high: float, colors: Array, tint: Callable, base: Color, layer: Array, rng: RandomNumberGenerator) -> void:
	var way: Dictionary = w.way
	var arms := int(way.get("arms", 3.0))
	var n := clampi(roundi(high / 0.42), 10, 34)
	var skip: float = way.get("slices", 0.0)
	for i in n:
		layer[0] += 1
		var t := (i + 0.5) / n
		if skip > 0.05 and fposmod(i * skip, 1.0) < skip and i > 1 and i < n - 2: # air
			continue
		var r: float = wide * 0.72 * (1.0 - way.get("taper", 0.4) * t) * (1.0 + way.get("swell", 0.0) * sin(t * PI)) / sqrt(way.get("stretch", 1.0))
		var a0: float = way.get("turn", 0.0) * t * TAU
		var thick := maxf(r * (1.5 if arms < 2 else 1.15 / sqrt(arms) + 0.12), 0.16)
		for k in arms:
			var a := a0 + TAU * k / arms
			var off := Vector3(cos(a), 0, sin(a)) * (r * 0.72 if arms > 1 else 0.0)
			part.call(_moved(w, Vector3(0, y + high * t, 0), t) + off, Vector3(thick, high / n * 0.97, thick), tint.call(base) if k > 0 or w.matter == "patchwork" else colors[3], 0.68 + 0.28 * t, 0.0, 2 if t < 0.5 else 5, -a if absf(a) > 0.07 else 0.0)
	layer[0] += 1
	var g: float = way.get("glow", 0.4)
	part.call(_moved(w, Vector3(0, y + high + 0.1, 0), 1.0), Vector3.ONE * (0.3 + 0.5 * g) * minf(wide, 1.6) * 0.7, colors[3].lerp(Blueprint.GLOW, 0.5), 1.0, g, 5, rng.randf() + 0.1)


# --- Words -------------------------------------------------------------------------------------

static func told(work: Dictionary) -> String:
	if work.form == "machine":
		return Machine.told(work)
	var of: String = Feelings.a(work.of) if work.get("of", "") != "" else ""
	var high := "%d steps high" % roundi(work.tall / 0.7)
	match work.form:
		"fountain": return "%d bowls and water that goes up and comes down again%s" % [work.bowls, ", and %s on top" % of if of != "" else ""]
		"column": return "one leg, %s%s" % [high, ", and %s standing on it" % of if of != "" else ""]
		"obelisk": return "a point, %s" % high
		"arch": return "a door without a house, %s" % high
		"feeling": return "no name for what it is, %s" % high
	return "%s, %s, %s" % [of, high, "in all its colors" if work.matter == "as it is" else ("in every color there was" if work.matter == "patchwork" else "in %s" % work.matter)]


static func called(work: Dictionary, f: Feelings) -> String:
	if work.form == "machine":
		return Machine.called(work)
	var of: String = work.get("of", "")
	match work.form:
		"fountain": return "the %s fountain" % of if of != "" else "the fountain"
		"column": return "the %s column" % of if of != "" else "the column"
		"obelisk": return "the %s needle" % of if of != "" else "the needle"
		"arch": return "the %s arch" % of if of != "" else "the arch"
		"feeling":
			var most := "calm"
			for key: String in ["joy", "calm", "interest", "energy", "pride", "company"]:
				if absf(f.now[key]) > absf(f.now[most]):
					most = key
			return "%s, standing" % {"joy": ["sadness", "joy"], "calm": ["trouble", "quiet"], "interest": ["boredom", "wonder"], "energy": ["tired", "awake"], "pride": ["shy", "proud"], "company": ["alone", "together"]}[most][int(f.now[most] > 0.0)]
	return "the big %s" % of.trim_prefix("a ").trim_prefix("an ").trim_prefix("the ")


static func is_sound(w: Variant) -> bool:
	if not w is Dictionary or not FORMS.has(w.get("form")) or not MATTERS.has(w.get("matter")) or not w.get("way") is Dictionary or not w.get("of") is String:
		return false
	if w.form == "machine" and not Machine.is_sound(w):
		return false
	for row: Array in [["tall", TALL[0] if not w.has("real") else 0.5, TALL[1] if not w.has("real") else PlanSheet.HIGHEST + 0.1], ["steps", 1, 4], ["bowls", 1, 4], ["jets", 0, 8]]:
		if not (w.get(row[0]) is float or w.get(row[0]) is int) or not is_finite(w[row[0]]) or w[row[0]] < row[1] or w[row[0]] > row[2]:
			return false
	if w.has("base"):
		if not (w.base is float or w.base is int) or not int(w.base) in [0, 1, 2]:
			return false
		w.base = int(w.base)
	for row: Array in [["much", FineSkin.LONG], ["turned", 3]]:
		if w.has(row[0]):
			if not (w[row[0]] is float or w[row[0]] is int) or not int(w[row[0]]) in range(row[1] + 1):
				return false
			w[row[0]] = int(w[row[0]])
	if w.has("skin") and not FineSkin.is_key(w.skin):
		w.erase("skin")
	for key: Variant in w.way:
		if not WAYS.has(key) or not (w.way[key] is float or w.way[key] is int) or not is_finite(w.way[key]):
			return false
		w.way[key] = clampf(w.way[key], WAYS[key][0], WAYS[key][1])
	if w.has("spread") and not (w.spread is Array and w.spread.size() == 2 and w.spread.all(func(v: Variant) -> bool: return (v is float or v is int) and v > 0.0 and v <= (10.2 if not w.has("real") else PlanSheet.WIDEST * 0.51))) or w.has("alone") and not (w.has("cubes") and w.has("spread")):
		return false
	if w.has("cubes") and not (w.cubes is String and w.cubes.length() < (CUBES * 5 if w.has("real") else (90000 if w.has("alone") else 40000)) and w.get("colors") is Array and not w.colors.is_empty() and w.colors.size() <= 8 and w.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c))):
		return false
	return true


# --- What you say about it ---------------------------------------------------------------------

## "A huge golden statue": how high, and of what. Only what you said.
static func asked(words: String, before := 0.0) -> Dictionary:
	var out := {}
	var said := words.to_lower()
	var high := Manner._metres(said, "(?:high|tall|big|statue|fountain|in height)")
	if high > 0.5:
		out.tall = clampf(high, TALL[0], TALL[1])
	elif YourWords._has("\\b(?:gigantic|colossal|enormous|massive|giant|huge|as (?:big|high|tall) as (?:you can|possible))\\b", said):
		out.tall = maxf(12.5, before * 1.4)
	elif before > 0.0 and YourWords._has("\\b(?:bigger|taller|higher|larger)\\b", said):
		out.tall = before * 1.4
	elif before > 0.0 and YourWords._has("\\b(?:smaller|shorter|lower)\\b", said):
		out.tall = before * 0.65
	elif YourWords._has("\\b(?:big|large|tall|high)\\b", said):
		out.tall = maxf(9.0, before * 1.2)
	elif YourWords._has("\\b(?:small|little|tiny|mini)\\b", said):
		out.tall = 3.0
	if out.has("tall"):
		out.tall = clampf(out.tall, TALL[0], TALL[1])
	for m: String in MADE_OF:
		if YourWords._has("\\b(?:%s)\\b" % MADE_OF[m], said):
			out.matter = m
	if YourWords._has("\\b(?:spiral|twist\\w*|spinning)\\b", said):
		out.way = {"turn": 1.0}
	elif YourWords._has("\\b(?:lean\\w*|crooked|tilt\\w*)\\b", said):
		out.way = {"lean": 1.2}
	return out
