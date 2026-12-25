class_name WayLook
extends RefCounted
## How the middle of everything and all the ways out of it look in this world. There is no list of looks. A look is some numbers and
## colors: what shape the middle has, how the ground is cut and which waves run through its pattern, where light is and how it moves,
## how a thing is grown that stands beside it. Between a palm, a lantern, a crystal and something nobody has a word for there are only
## other numbers. So no two worlds begin the same.
##
## The numbers come from what you said, from words and pictures out there (each word that means something to somebody who builds changes
## a few of them), from a thinking model if there is one, and where nobody says anything, from luck. See city_look.gd for who asks whom.
##
## A look: {"name", "words", "ground": [two colors], "accent", "stuff", "plant": colors, "light": [1 to 4 colors],
##   "lay": "grid" | "rings", "tile", "long", "gap", "shift", "luck": the slabs, "waves": [[kind, how often, turn, how much], ...], "much",
##   "corners", "deep", "sharp", "turn": the shape of the middle, "swing", "bends", "narrow": the long ways,
##   "edge", "seams", "dots", "line": how much light is where, "moves": see MOVES, "pace", "bright",
##   "posts": [see POST, up to 4], "every": metres between them, "things": names of things that stand there, too, "figures": what those are made of,
##   and from pictures, if there were any: "print": {"n", "cells", "colors"}, the picture itself, laid in slabs, "outline": the shape of something as the shape of the middle}

const RANGES := {"tile": [0.85, 1.7], "long": [1.0, 3.0], "gap": [0.0, 0.16], "shift": [0.0, 0.5], "luck": [0.0, 1.0], "much": [0.0, 0.9],
	"corners": [0.0, 9.0], "deep": [0.0, 0.5], "sharp": [0.4, 3.0], "turn": [0.0, 1.0], "swing": [0.0, 1.0], "bends": [0.5, 3.0], "narrow": [0.7, 1.0],
	"edge": [0.0, 1.0], "seams": [0.0, 1.0], "dots": [0.0, 1.0], "line": [0.0, 1.0], "pace": [0.1, 1.0], "bright": [0.2, 1.0], "every": [3.2, 11.0]}
const LAYS := ["grid", "rings"]
const MOVES := ["still", "breathe", "run", "rainbow", "flicker"]
const CROWNS := ["none", "ball", "leaf", "frond", "spike", "disc", "box", "hoop"]
const KINDS := ["rings", "rays", "stripes", "luck", "checks", "diamonds", "spiral"]
## Something that stands beside a way: how high and thick, how it leans, what is on top of it and how that is spread.
const POST := {"tall": [0.4, 7.0], "thick": [0.05, 0.7], "lean": [-0.4, 0.4], "thin": [0.0, 0.9], "tiers": [1.0, 7.0], "arms": [1.0, 9.0], "reach": [0.1, 2.2], "fat": [0.05, 1.2],
	"droop": [-1.0, 1.0], "down": [0.0, 0.9], "bands": [0.0, 6.0], "glow": [0.0, 1.0], "often": [0.1, 1.0]}
const LIVES := 10.0            # as cover: light that lives, see building.gdshader
const MIDDLE := 11.9           # metres from the computer to the edge of the middle, at most
const END := 12.75              # and to where the ways begin

## Only plain language: what light does, what is round, what winds. What a "castle" or "neon city" looks like isn't in here and must
## never be: that comes from the pictures, shapes and pages he finds, see city_look.gd.
const WORDS := [
	["rgb|rainbow|multi-?colou?red|colou?r-?changing|every colou?r|all (?:the )?colou?rs", {"moves": "rainbow", "edge": 1.0}],
	["glow\\w*|luminous|light strips?|lit up|led|neon|illuminat\\w+", {"edge": 1.0, "bright": 1.0}], ["puls\\w+|breath\\w+", {"moves": "breathe"}],
	["(?:running|chasing) lights?|lights? (?:going|running|moving|flowing)", {"moves": "run", "line": 1.0}], ["flicker\\w*", {"moves": "flicker"}],
	["round|circular|circles?", {"corners": 0.0, "deep": 0.0, "lay": "rings"}], ["stars?|star-shaped", {"corners": 5.0, "deep": 0.35, "sharp": 0.6}], ["triang\\w+", {"corners": 3.0, "deep": 0.35, "sharp": 0.6}],
	["hexagon\\w*", {"corners": 6.0, "deep": 0.1, "sharp": 0.6}], ["wind(?:ing|y)|curv\\w+|meander\\w*|wavy|twist\\w*", {"swing": 1.0}], ["straight", {"swing": 0.0}],
	["chequered|checkered|checkerboard", {"waves": [[4, 0.5, 0.0, 1.0]], "much": 0.5, "luck": 0.0}], ["stripes?|striped", {"waves": [[2, 0.5, 0.15, 1.0]], "much": 0.45}], ["spirals?|swirl\\w*", {"waves": [[6, 0.35, 0.3, 1.0]], "much": 0.45, "lay": "rings"}],
	["(?:big|large|huge) (?:tiles?|slabs?|stones?)", {"tile": 1.7}], ["(?:small|little|tiny) (?:tiles?|slabs?|stones?)", {"tile": 0.85, "long": 1.0}], ["crowded|dense|full of|lots of", {"every": 3.4}], ["empty|sparse|few", {"every": 10.0}],
]
const COLORS := {"red": "e0413a", "blue": "3f74e0", "green": "4fa35a", "yellow": "f0cf4a", "white": "f0eee8", "pink": "f28ab8", "orange": "f08a3c", "purple": "8d5ad8", "violet": "8d5ad8", "turquoise": "3cc8c0", "teal": "2a9d96",
	"cyan": "38d6f0", "magenta": "e84fc0", "gold": "d9b24a", "golden": "d9b24a", "silver": "c3c9d2", "black": "17171c", "gray": "85888f", "grey": "85888f", "brown": "7c5c44", "cream": "ece0c4", "beige": "d8c7a4", "lime": "a4e03c", "mint": "a8e6c8", "navy": "22315e", "maroon": "6e2a34"}
const IS_LIGHT := "lights?|lines?|leds?|strips?|glow\\w*|lamps?|neon|lit|lighting|beams?|lanterns?"
const IS_GROUND := "roads?|paths?|streets?|grounds?|floors?|tiles?|sidewalks?|walkways?|pavements?|paving|ways?|plaza|square|lobby|stones?|bricks?|spawn"
const IS_PLANT := "trees?|plants?|lea(?:f|ves)|bush(?:es)?|flowers?|palms?|grass"
const IS_POST := "poles?|posts?|pillars?|columns?|fences?|signs?|statues?|benches|walls?"


# --- Where one comes from --------------------------------------------------------------------------

## Out of nothing. Everything goes with everything else because the colors are one family.
static func born(rng: RandomNumberGenerator) -> Dictionary:
	var hue := rng.randf()
	var dark := rng.randf() < 0.45
	var shy := rng.randf_range(0.04, 0.4)
	var other: float = [0.5, 0.33, 0.08, 0.42, 0.17][rng.randi() % 5]
	var low := rng.randf_range(0.14, 0.32) if dark else rng.randf_range(0.5, 0.86)
	var look := {"name": "", "words": "", "ground": [_hsl(hue, shy, low), _hsl(hue + 0.03, shy, low * rng.randf_range(0.78, 0.94))], "accent": _hsl(hue + other, rng.randf_range(0.3, 0.85), rng.randf_range(0.4, 0.78)),
		"stuff": _hsl(hue + rng.randf_range(-0.1, 0.1), rng.randf_range(0.05, 0.5), rng.randf_range(0.2, 0.7)), "plant": _hsl(rng.randf_range(0.24, 0.42) if rng.randf() < 0.55 else rng.randf(), rng.randf_range(0.35, 0.8), rng.randf_range(0.45, 0.75)),
		"light": [], "lay": LAYS[rng.randi() % 2], "moves": MOVES[rng.randi() % MOVES.size()], "waves": [], "posts": [], "things": [], "figures": []}
	for i in rng.randi_range(1, 3):
		look.light.append(_hsl(hue + other + i * rng.randf_range(0.05, 0.3), rng.randf_range(0.6, 1.0), rng.randf_range(0.6, 0.8)))
	for field: String in RANGES:
		look[field] = snappedf(rng.randf_range(RANGES[field][0], RANGES[field][1]), 0.01)
	look.corners = float([0, 0, 3, 4, 4, 5, 6, 7, 8][rng.randi() % 9])
	look.long = float(rng.randi_range(1, 3))
	look.tile = [0.85, 0.85, 1.275, 1.7][rng.randi() % 4]
	look.gap *= rng.randf()
	for where: String in ["edge", "seams", "dots", "line"]: # light somewhere, but not everywhere
		if rng.randf() < 0.55:
			look[where] = 0.0
	if look.edge + look.seams + look.dots + look.line < 0.3:
		look[["edge", "dots", "line"][rng.randi() % 3]] = 1.0
	look.swing = look.swing if rng.randf() < 0.5 else 0.0
	for i in rng.randi_range(1, 3):
		look.waves.append(_wave(rng))
	for i in rng.randi_range(2, 3):
		look.posts.append(grown(rng, i == 0))
	return look


static func _hsl(h: float, s: float, l: float) -> String:
	return Color.from_ok_hsl(fposmod(h, 1.0), clampf(s, 0.0, 1.0), clampf(l, 0.05, 0.95)).to_html(false)


static func _wave(rng: RandomNumberGenerator) -> Array:
	var kind := rng.randi() % KINDS.size()
	return [float(kind), snappedf(rng.randf_range(0.12, 0.8), 0.01), snappedf(rng.randf(), 0.01), snappedf(rng.randf_range(0.4, 1.0), 0.01)]


## Something to stand there that nobody has a name for. light: it has to shine, there is always one that does.
static func grown(rng: RandomNumberGenerator, light := false) -> Dictionary:
	var out := {}
	for field: String in POST:
		out[field] = snappedf(rng.randf_range(POST[field][0], POST[field][1]), 0.01)
	out.tall = snappedf(rng.randf_range(0.8, 4.8), 0.01)
	out.thick = snappedf(0.08 + 0.4 * rng.randf() ** 2, 0.01)
	out.lean *= rng.randf() ** 2
	out.reach = snappedf(rng.randf_range(0.3, 1.0) * minf(out.tall * 0.6, 1.6), 0.01)
	out.crown = CROWNS[rng.randi_range(1, CROWNS.size() - 1)]
	out.of = "light" if light else ["plant", "plant", "accent", "stuff"][rng.randi() % 4]
	out.glow = snappedf(rng.randf_range(0.6, 1.0), 0.01) if light else (0.0 if rng.randf() < 0.75 else snappedf(rng.randf_range(0.2, 0.6), 0.01))
	out.bands = 0.0 if rng.randf() < 0.65 else out.bands
	return out


## What somebody said or wrote, and what in it means something for a way: only the fields it speaks of. title counts more.
static func read(text: String, title := "") -> Dictionary:
	var all := (title + ". " + title + ". " + text.left(16000)).to_lower()
	var votes := {}
	for row: Array in WORDS:
		var r := Pastime._match("(?i)\\b(?:%s)\\b" % row[0])
		var hits := r.search_all(all).size()
		if hits == 0:
			continue
		var often := float(mini(hits, 5)) + (6.0 if title != "" and r.search(title) else 0.0)
		for field: String in row[1]:
			var v: Dictionary = votes.get_or_add(field, {})
			var key := str(row[1][field])
			v[key] = [v.get(key, [0.0])[0] + often, row[1][field]]
	var out := {}
	for field: String in votes:
		var best: Array = [0.0]
		for v: Array in votes[field].values():
			if v[0] > best[0]:
				best = v
		out[field] = best[1].duplicate(true) if best[1] is Array else best[1]
	# "Black roads with red lines": a color belongs to what stands beside it.
	var named := "|".join(PackedStringArray(COLORS.keys()))
	var parts := []
	for part in Pastime._match("(?i)[^.,;:!?]+?(?= and (?:the|some|with) | with | but |[.,;:!?]|$)").search_all(all.left(1200)):
		var sides := part.get_string().split(" and ")
		var last := ""
		for side in sides: # "black roads and rgb lines" are two things, "black and white roads" is one
			if last != "" and _is_named(last) and _is_named(side):
				parts.append(last)
				last = side
			else:
				last = side if last == "" else last + " and " + side
		parts.append(last)
	for words: String in parts:
		var found := []
		for hit in Pastime._match("(?i)\\b(%s)(?:ish)?\\b" % named).search_all(words):
			found.append(COLORS[hit.get_string(1).to_lower()])
		if found.is_empty():
			continue
		if Pastime._match("(?i)\\b(?:%s)\\b" % IS_LIGHT).search(words):
			out.light = found.slice(0, 4)
			if not out.has("moves") or out.moves == "rainbow" and not Pastime._match("(?i)\\brgb|rainbow").search(words):
				out.moves = "still"
			out.edge = maxf(out.get("edge", 0.0), 1.0)
			out.bright = 1.0
		elif Pastime._match("(?i)\\b(?:%s)\\b" % IS_PLANT).search(words):
			out.plant = found[0]
		elif Pastime._match("(?i)\\b(?:%s)\\b" % IS_GROUND).search(words) or title != "" and not out.has("ground"):
			out.ground = [found[0], found[1] if found.size() > 1 else Color(found[0]).darkened(0.12).to_html(false)]
			if found.size() > 1:
				out.accent = found[1]
		elif Pastime._match("(?i)\\b(?:%s)\\b" % IS_POST).search(words):
			out.stuff = found[0]
		elif not out.has("accent"):
			out.accent = found[0]
	return out


## Whether it says which part it's about.
static func _is_named(words: String) -> bool:
	return Pastime._match("(?i)\\b(?:%s|%s|%s|%s)\\b" % [IS_LIGHT, IS_PLANT, IS_GROUND, IS_POST]).search(words) != null


## A picture of it: what there is most of becomes the ground, what stands out the pattern, what is strongest the light.
static func see(pictures: Array) -> Dictionary:
	var heaps := {}
	for picture: Image in pictures:
		var p := picture.duplicate() as Image
		if p.is_compressed():
			p.decompress()
		p.convert(Image.FORMAT_RGB8)
		p.resize(32, 32, Image.INTERPOLATE_LANCZOS)
		for y in 32:
			for x in 32:
				var c := p.get_pixel(x, y)
				var key := Vector3i((Vector3(c.r, c.g, c.b) * 5.0).round())
				var h: Array = heaps.get_or_add(key, [0.0, Vector3.ZERO])
				var worth := 0.25 if c.v > 0.95 and c.s < 0.05 else 1.0 # plain white is mostly paper
				h[0] += worth
				h[1] += Vector3(c.r, c.g, c.b) * worth
	var all := heaps.values()
	if all.size() < 3:
		return {}
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var colors: Array = all.map(func(h: Array) -> Color: return Color(h[1].x / h[0], h[1].y / h[0], h[1].z / h[0]))
	var ground: Color = colors[0]
	var second := ground.darkened(0.12)
	for c: Color in colors.slice(1, 8):
		if _apart(c, ground) < 0.45 and _apart(c, ground) > 0.08:
			second = c
			break
	var few := colors.slice(0, maxi(colors.size() / 2, 8))
	var strong := few.duplicate()
	strong.sort_custom(func(a: Color, b: Color) -> bool: return a.s * a.v > b.s * b.v)
	var light := []
	for c: Color in strong:
		var bright := Color.from_ok_hsl(c.ok_hsl_h, maxf(c.ok_hsl_s, 0.5), clampf(c.ok_hsl_l, 0.62, 0.82))
		if light.size() < 3 and light.all(func(o: Color) -> bool: return _apart(o, bright) > 0.3):
			light.append(bright)
	var accent: Color = strong[0]
	for c: Color in few:
		if _apart(c, ground) > _apart(accent, ground) + 0.25:
			accent = c
	var greens := few.filter(func(c: Color) -> bool: return c.s > 0.15 and c.h > 0.18 and c.h < 0.45)
	var out := {"ground": [ground.to_html(false), second.to_html(false)], "accent": accent.to_html(false), "stuff": (colors[1] as Color).to_html(false), "light": light.map(func(c: Color) -> String: return c.to_html(false)),
		"plant": (greens[0] if not greens.is_empty() else strong[mini(1, strong.size() - 1)] as Color).to_html(false)}
	if ground.v < 0.3 and strong[0].v > 0.7 and strong[0].s > 0.5: # something shines in the dark
		out.edge = 1.0
		out.bright = 1.0
	return out


## The picture as a floor: as many slabs as fit in the middle, each in one of its six main colors.
static func print_of(picture: Image) -> Dictionary:
	const N := 24
	var p := picture.duplicate() as Image
	if p.is_compressed():
		p.decompress()
	p.convert(Image.FORMAT_RGB8)
	var side := mini(p.get_width(), p.get_height()) # its middle, as a square
	p = p.get_region(Rect2i((p.get_width() - side) / 2, (p.get_height() - side) / 2, side, side))
	p.resize(N, N, Image.INTERPOLATE_LANCZOS)
	var all: Array[Color] = []
	for y in N:
		for x in N:
			all.append(p.get_pixel(x, y))
	var colors := Pixels.six_of(all)
	var cells := ""
	for c in all:
		cells += str(Pixels._nearest(c, colors))
	return {"n": N, "cells": cells, "colors": colors.map(func(c: Color) -> String: return c.to_html(false))}


## How much happens in it. A white wall is no floor.
static func is_rich(print: Dictionary) -> bool:
	var most := 0
	for i in 6:
		most = maxi(most, print.cells.count(str(i)))
	return most < print.cells.length() * 0.7


## The shape of what is in the picture, seen from its middle: how far it goes to 24 sides. [] if nothing stands clear.
static func outline_of(picture: Image) -> Array:
	const S := 40
	var p := picture.duplicate() as Image
	if p.is_compressed():
		p.decompress()
	p.convert(Image.FORMAT_RGBA8)
	p.resize(S, S, Image.INTERPOLATE_LANCZOS)
	var rim: Array[Color] = []
	for i in S:
		rim.append_array([p.get_pixel(i, 0), p.get_pixel(i, S - 1), p.get_pixel(0, i), p.get_pixel(S - 1, i)])
	var back := Color(0, 0, 0, 0)
	for c in rim:
		back += c / rim.size()
	if rim.filter(func(c: Color) -> bool: return _apart(c, back) < 0.22).size() < rim.size() * 0.75:
		return []
	var there := {}
	for y in S:
		for x in S:
			if _apart(p.get_pixel(x, y), back) > 0.24:
				there[Vector2i(x, y)] = true
	there = ShapeReader._biggest_blob(there)
	if there.size() < S * S * 0.08 or there.size() > S * S * 0.75:
		return []
	var mid := Vector2.ZERO
	for c: Vector2i in there:
		mid += Vector2(c) / there.size()
	var out := []
	var most := 0.01
	for i in 24:
		var way := Vector2.from_angle(TAU * i / 24.0)
		var far := 1.0
		for c: Vector2i in there:
			var d := Vector2(c) - mid
			if absf(d.cross(way)) < 1.0:
				far = maxf(far, d.dot(way))
		out.append(far)
		most = maxf(most, far)
	return out.map(func(r: float) -> float: return snappedf(clampf(r / most, 0.45, 1.0), 0.001))


static func _apart(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


## A look with something new in it. What isn't spoken of stays. Anything that comes from outside goes through here.
static func with(base: Dictionary, new: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for field: String in new:
		var v: Variant = new[field]
		if RANGES.has(field) and (v is float or v is int) and is_finite(v):
			out[field] = clampf(float(v), RANGES[field][0], RANGES[field][1])
		elif field in ["accent", "stuff", "plant"] and _is_color(v):
			out[field] = Color(v).to_html(false)
		elif field == "ground" and v is Array and v.size() > 0 and v.all(_is_color):
			out.ground = [Color(v[0]).to_html(false), (Color(v[1]) if v.size() > 1 else Color(v[0]).darkened(0.12)).to_html(false)]
		elif field == "light" and v is Array and v.size() > 0 and v.all(_is_color):
			out.light = v.slice(0, 4).map(func(c: String) -> String: return Color(c).to_html(false))
		elif field == "lay" and v in LAYS or field == "moves" and v in MOVES:
			out[field] = v
		elif field == "waves" and v is Array:
			var waves: Array = v.filter(_is_wave).slice(0, 3)
			if not waves.is_empty():
				out.waves = waves.duplicate(true)
		elif field == "posts" and v is Array:
			var posts := []
			for p: Variant in v.slice(0, 4):
				if p is Dictionary:
					posts.append(_whole(p, base.posts[posts.size() % base.posts.size()] if not base.get("posts", []).is_empty() else {}))
			if not posts.is_empty():
				if not posts.any(func(p: Dictionary) -> bool: return p.glow > 0.3): # some light has to be, and it's one of his own
					posts.append_array(base.posts.filter(func(p: Dictionary) -> bool: return p.glow > 0.3).slice(0, 1))
				out.posts = posts.slice(0, 4)
		elif field == "print" and _is_print(v) or field == "outline" and _is_outline(v):
			out[field] = v.duplicate(true)
		elif field in ["name", "words"] and v is String:
			out[field] = Gate.cut(Gate.plain(v), 160 if field == "words" else 40)
		elif field == "things" and v is Array:
			out.things = v.filter(func(t: Variant) -> bool: return t is String and t.length() > 2 and t.length() < 40 and Gate.kind_words(t)).slice(0, 3)
	if new.has("ground"): # what nobody named goes with what somebody did
		var g := Color(out.ground[0])
		if not new.has("accent"):
			var other := Color(out.light[0]) if out.get("light", []).size() > 0 else g
			out.accent = g.lerp(other, 0.16).lightened(0.05).to_html(false) if g.v < 0.4 else Color.from_ok_hsl(g.ok_hsl_h, g.ok_hsl_s, clampf(g.ok_hsl_l * 0.72, 0.1, 0.9)).to_html(false)
		if not new.has("stuff"):
			out.stuff = g.lightened(0.14).to_html(false) if g.v < 0.4 else Color.from_ok_hsl(g.ok_hsl_h + 0.02, g.ok_hsl_s, clampf(g.ok_hsl_l * 0.5, 0.1, 0.8)).to_html(false)
		if out.has("print") and not new.has("print"): # the picture is still in it, in your color
			out.print.colors = out.print.colors.map(func(c: Variant) -> String: return g.lerp(Color(str(c)), 0.2).to_html(false))
	if new.has("corners"): # you said what shape
		out.erase("outline")
	return out


static func _is_print(v: Variant) -> bool:
	return v is Dictionary and (v.get("n") is int or v.get("n") is float) and v.n > 3 and v.n < 41 and v.get("cells") is String and v.cells.length() == int(v.n) ** 2 and Pastime._match("^[0-5]+$").search(v.cells) != null \
			and v.get("colors") is Array and v.colors.size() == 6 and v.colors.all(_is_color)


static func _is_outline(v: Variant) -> bool:
	return v is Array and v.size() == 24 and v.all(func(r: Variant) -> bool: return (r is float or r is int) and r >= 0.4 and r <= 1.0)


## The rest of what somebody only began to describe: plain and upright.
static func _whole(p: Dictionary, _was: Dictionary) -> Dictionary:
	var out := {"tall": 2.6, "thick": 0.2, "lean": 0.0, "thin": 0.2, "tiers": 1.0, "arms": 4.0, "reach": 0.5, "fat": 0.5, "droop": 0.0, "down": 0.3, "bands": 0.0, "glow": 0.0, "often": 0.6, "crown": "ball", "of": "stuff"}
	for field: String in POST:
		if (p.get(field) is float or p.get(field) is int) and is_finite(p[field]):
			out[field] = clampf(float(p[field]), POST[field][0], POST[field][1])
	out.crown = p.crown if p.get("crown") in CROWNS else out.crown
	out.of = p.of if p.get("of") in ["plant", "accent", "stuff", "light", "ground"] else out.of
	return out


static func _is_color(c: Variant) -> bool:
	return c is String and Color.html_is_valid(c)


static func _is_wave(w: Variant) -> bool:
	return w is Array and w.size() == 4 and w.all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)) and w[0] >= 0 and w[0] < KINDS.size() and w[1] > 0.0 and w[1] <= 2.0 and absf(w[2]) <= 1.0 and absf(w[3]) <= 1.0


## Nothing broken comes in from a save.
static func is_sound(look: Variant) -> bool:
	if not look is Dictionary or not RANGES.keys().all(func(f: String) -> bool: return (look.get(f) is float or look.get(f) is int) and is_finite(look[f]) and look[f] >= RANGES[f][0] - 0.01 and look[f] <= RANGES[f][1] + 0.01):
		return false
	if not (look.get("ground") is Array and look.ground.size() == 2 and look.ground.all(_is_color) and look.get("light") is Array and look.light.size() > 0 and look.light.size() < 5 and look.light.all(_is_color) and ["accent", "stuff", "plant"].all(func(f: String) -> bool: return _is_color(look.get(f)))):
		return false
	if not (look.get("lay") in LAYS and look.get("moves") in MOVES and look.get("waves") is Array and look.waves.size() < 4 and look.waves.all(_is_wave) and look.get("name") is String and look.get("words") is String and Gate.kind_words(look.name)):
		return false
	if not (look.get("posts") is Array and look.posts.size() > 0 and look.posts.size() < 5 and look.posts.all(func(p: Variant) -> bool: return p is Dictionary and p.get("crown") in CROWNS and p.get("of") is String and POST.keys().all(func(f: String) -> bool: return (p.get(f) is float or p.get(f) is int) and p[f] >= POST[f][0] - 0.01 and p[f] <= POST[f][1] + 0.01))):
		return false
	if look.has("print") and not _is_print(look.print) or look.has("outline") and not _is_outline(look.outline):
		return false
	return look.get("things") is Array and look.things.all(func(t: Variant) -> bool: return t is String and Gate.kind_words(t)) and look.get("figures") is Array and look.figures.size() < 4 and look.figures.all(_is_figure)


static func _is_figure(f: Variant) -> bool:
	return f is Dictionary and f.get("of") is String and (f.get("dot") is float or f.get("dot") is int) and f.dot > 0.0 and f.dot < 1.0 and f.get("cubes") is Array and f.cubes.size() <= Blueprint.FIGURE \
			and f.cubes.all(func(q: Variant) -> bool: return q is Array and q.size() == 4 and [0, 1, 2].all(func(i: int) -> bool: return (q[i] is float or q[i] is int) and absf(q[i]) < 2.0) and _is_color(q[3]))


# --- For a thinking model ----------------------------------------------------------------------------

## What it has to fill in, so that it can say anything a look can be.
static func form() -> Dictionary:
	var number := func(range: Array) -> Dictionary: return {"type": "number", "minimum": range[0], "maximum": range[1]}
	var color := {"type": "string", "pattern": "^[0-9a-f]{6}$"}
	var post := {"crown": {"type": "string", "enum": CROWNS}, "of": {"type": "string", "enum": ["plant", "accent", "stuff", "light"]}}
	for field: String in ["tall", "thick", "lean", "tiers", "arms", "reach", "fat", "droop", "glow"]:
		post[field] = number.call(POST[field])
	var all := {"name": {"type": "string", "maxLength": 32}, "ground": {"type": "array", "items": color, "minItems": 2, "maxItems": 2}, "accent": color, "stuff": color, "plant": color, "light": {"type": "array", "items": color, "minItems": 1, "maxItems": 3},
		"moves": {"type": "string", "enum": MOVES}, "lay": {"type": "string", "enum": LAYS}, "posts": {"type": "array", "minItems": 1, "maxItems": 3, "items": {"type": "object", "properties": post, "required": post.keys()}},
		"things": {"type": "array", "maxItems": 3, "items": {"type": "string", "maxLength": 24}}}
	for field: String in ["tile", "long", "luck", "corners", "deep", "swing", "edge", "seams", "dots", "line", "bright", "much"]:
		all[field] = number.call(RANGES[field])
	return {"type": "object", "properties": all, "required": all.keys()}


static func asked(words: String) -> String:
	return "You design the ground of a small world: a square in the middle and four long roads. It should look like this: \"%s\".\nColors are six letters like ff8800. ground: two colors of the slabs. accent: the pattern. stuff: poles and stone. plant: leaves. light: colors of the lights. moves: how the lights move (rainbow is changing colors, run is light that runs along the road). tile: metres, long: how many times longer than wide, luck: 0 is exact, 1 is old and uneven. corners: of the square, 0 is round, deep: 0 is full, 0.5 a sharp star. swing: 0 is a straight road, 1 winds. edge, seams, dots, line: how much light is at the edges, between the slabs, as dots, down the middle. posts: what stands beside the roads (tall in metres; crown is the top: leaf is a tree, frond a palm, spike a crystal, disc a pine or a mushroom, box a lantern, ball a globe, hoop a ring; droop 1 hangs, -1 stands up; glow 1 is a lamp). things: up to three real things that should stand there, each one word or two, or none.\nMake it bold, and exactly what the words say." % words


# --- In words ----------------------------------------------------------------------------------------

static func told(look: Dictionary) -> String:
	var c := int(look.corners)
	var shape: String = "round" if c < 2 or look.deep < 0.04 else ("a star with %d points" % c if look.deep > 0.28 and look.sharp < 1.2 else ("a flower with %d petals" % c if look.sharp >= 1.2 else "a middle with %d corners" % c))
	var light: String = {"still": "quiet light", "breathe": "light that breathes", "run": "light that runs away from the middle", "rainbow": "light in every color there is", "flicker": "light like fire"}[look.moves]
	return "%s, %s ground, %s" % [shape, color_name(Color(str(look.ground[0]))), light]


static func color_name(c: Color) -> String:
	var best := ""
	var near := 9.0
	for name: String in COLORS:
		var far := _apart(Color(COLORS[name]), c)
		if far < near:
			near = far
			best = name
	return best


# --- What it looks like --------------------------------------------------------------------------------

## How far the middle reaches in one direction, 0 to 1.
static func outline(look: Dictionary, angle: float) -> float:
	if look.has("outline"):
		var at := fposmod(angle, TAU) / TAU * 24.0
		return lerpf(look.outline[int(at) % 24], look.outline[(int(at) + 1) % 24], smoothstep(0.0, 1.0, fposmod(at, 1.0)))
	if look.corners < 2.0:
		return 1.0
	var w: float = 0.5 - 0.5 * cos(angle * roundf(look.corners) + look.turn * TAU)
	return 1.0 - look.deep * pow(w, look.sharp)


## 0 to 1: whether a spot is part of the pattern, before anybody decides how much of it there is. p in metres from the computer.
static func pattern(look: Dictionary, p: Vector2) -> float:
	var sum := 0.0
	var whole := 0.0
	for w: Array in look.waves:
		var often: float = w[1]
		var turn: float = w[2]
		var v := 0.0
		match int(w[0]):
			0: v = cos((p.length() * often + turn) * TAU * 0.5)
			1: v = cos(p.angle() * roundf(4.0 + often * 16.0) + turn * TAU)
			2: v = cos(p.rotated(turn * PI).x * often * TAU * 0.5)
			3: v = float(absi(hash(Vector2i((p * (0.4 + often)).round()) + Vector2i(roundi(turn * 90.0), 0))) % 200) * 0.01 - 1.0
			4: v = 1.0 if posmod(floori(p.x * often + 0.01) + floori(p.y * often + 0.01), 2) == 0 else -1.0
			5: v = cos((absf(p.x) + absf(p.y)) * often * PI + turn * TAU)
			6: v = cos(p.length() * often * PI + p.angle() * roundf(1.0 + turn * 5.0))
		sum += v * w[3]
		whole += absf(w[3])
	return 0.5 + 0.5 * sum / maxf(whole, 0.01)


static func _put(out: Array, stage: int, at: Vector3, size: Vector3, color: Color, shade: float, lamp: float, turned: Basis, side: int, cover := 0.0, phase := 0.0) -> void:
	out.append([stage, at, size, color, shade, lamp, cover, 0.0, side, turned, phase] if cover > 0.0 else [stage, at, size, color, shade, lamp, false, 0.0, side, turned])


## A piece of light. phase: where it is along its way, so that what runs knows where to.
static func _shine(out: Array, look: Dictionary, at: Vector3, size: Vector3, turned: Basis, side: int, phase: float, which := 0) -> void:
	var color := Color(str(look.light[which % look.light.size()]))
	_put(out, 5, at, size, color, 0.55 + 0.45 * look.bright, 0.5 + 0.5 * look.bright, turned, side, LIVES + MOVES.find(look.moves) + 0.24 * look.pace, fposmod(phase, 1.0))


## One slab, with its part of the pattern.
static func _slab(out: Array, look: Dictionary, at: Vector2, size: Vector2, angle: float, side: int, from: Vector2) -> void:
	var p := at + from
	var luck := float(absi(hash(Vector2i((p * 4.0).round()))) % 100) * 0.01
	var on: bool = pattern(look, p) < look.much
	var color := Color(str(look.accent)) if on else Color(str(look.ground[int(luck * 7.0) % 2 if look.luck > 0.5 else posmod(side, 2)]))
	if look.has("print"): # once over the whole middle, and mirrored on and on from there
		var n := int(look.print.n)
		var u := Vector2i(int(pingpong((p.x + END) / (END * 2.0), 1.0) * n * 0.9999), int(pingpong((p.y + END) / (END * 2.0), 1.0) * n * 0.9999))
		color = Color(str(look.print.colors[int(look.print.cells[u.y * n + u.x])]))
	var uneven: float = (luck - 0.5) * look.luck
	_put(out, 0, Vector3(at.x, 0.007 + 0.012 * maxf(uneven, 0.0), at.y), Vector3(maxf(size.x - look.gap, 0.1), 0.014 + 0.024 * maxf(uneven, 0.0), maxf(size.y - look.gap, 0.1)), color, 0.78 + 0.3 * uneven, 0.0, Basis(Vector3.UP, angle + 0.06 * uneven), side)


## All of it. c: the middle of the plan, everything is measured from there.
static func blocks(plan: Dictionary) -> Array:
	var out := []
	var look: Dictionary = plan.look
	var c := Blueprint.area_of(plan).get_center()
	var hub := Halls.LANE.get_center()
	if plan.key == "lobby":
		_middle(out, look, c - hub)
	else:
		var n := 0
		for r in Streets.runs(plan):
			n += _way(out, plan, look, r, c, hub, n)
	if plan.has("belts"):
		Movers.blocks(out, plan, [Color(str(look.ground[0])), Color(str(look.ground[1])), Color(str(look.stuff)), Color(str(look.accent))])
	for i in plan.posts.size():
		var p := Vector2(plan.posts[i][0], plan.posts[i][1]) - c
		var from := out.size()
		var kind := int(plan.posts[i][2])
		if kind >= 20 and kind - 20 < look.figures.size():
			_figure(out, look, look.figures[kind - 20], p, i)
		else:
			post(out, Vector3(p.x, 0, p.y), look, look.posts[posmod(kind - 10, look.posts.size())], i, hash(plan.posts[i]))
		for k in range(from, out.size()):
			out[k][Blueprint.STAGE] = 6
			out[k][Blueprint.SIDE] = i
	return out


static func _middle(out: Array, look: Dictionary, off: Vector2) -> void:
	var half: float = Halls.LANE.size.x * 0.5
	var in_a_lane := func(p: Vector2) -> bool: return (absf(p.x) < half or absf(p.y) < half) and maxf(absf(p.x), absf(p.y)) < END
	var shape := func(p: Vector2) -> bool: return p.length() < MIDDLE * outline(look, p.angle())
	var inside := func(p: Vector2) -> bool: return shape.call(p) or in_a_lane.call(p)
	var t: float = look.tile
	if look.lay == "rings":
		var r := 1.35 + t * 0.5
		var ring := 0
		while r + t * 0.4 < MIDDLE:
			var n := maxi(roundi(TAU * r / (t * look.long)), 6)
			for i in n:
				var a: float = (i + (0.5 if ring % 2 == 1 else 0.0) * look.shift * 2.0) * TAU / n
				var p := Vector2.from_angle(a) * r
				if shape.call(p + p.normalized() * t * 0.2):
					_slab(out, look, p - off, Vector2(t, TAU * r / n), -a, ring * 8 + int(fposmod(a, TAU) / TAU * 8.0), off)
			r += t
			ring += 1
		for i in 4: # and from there straight on to the ways
			var d := Blueprint.out_of(i)
			var across := maxi(roundi(half * 2.0 / t), 1)
			for k in across:
				var e := d.orthogonal() * ((k + 0.5) / across - 0.5) * half * 2.0
				var s := 1.4
				while s < END and shape.call(d * s + e):
					s += 0.2
				s = maxf(s - 0.35, 1.4)
				var n := maxi(roundi((END - s) / t), 1)
				for j in n:
					var p := d * (s + (j + 0.5) * (END - s) / n) + e
					_slab(out, look, p - off, Vector2((END - s) / n, half * 2.0 / across), -d.angle(), 130 + j, off)
	else:
		var long: float = t * look.long
		var rows := ceili(END / t - 0.5)
		for y in range(-rows, rows + 1):
			var x: float = -12.6 + (look.shift * long if posmod(y, 2) == 1 else 0.0)
			while x < 12.5:
				var slab := Rect2(x, (y - 0.5) * t, long, t).intersection(Rect2(-END, -END, END * 2.0, END * 2.0))
				var p := slab.get_center()
				x += long
				if slab.size.x > 0.15 and slab.size.y > 0.15:
					_cut(out, look, slab, inside, int(p.length() / 1.7) * 8 + int(fposmod(p.angle(), TAU) / TAU * 8.0), off, 3)
	if look.edge > 0.3: # its outline, where no way goes out, and both sides of those
		for i in 4:
			var d := Blueprint.out_of(i)
			for s: float in [-1.0, 1.0]:
				var e := d.orthogonal() * s * half
				var from := END - 0.85
				while from > 1.5 and not shape.call(d * from + e):
					var p := d * (from + 0.425) + e - off
					_shine(out, look, Vector3(p.x, 0.03, p.y), Vector3(0.87, 0.05, 0.05 + 0.08 * look.edge), Basis(Vector3.UP, -d.angle()), 102, from * 0.06, 0 if s < 0.0 else 1)
					from -= 0.85
		var n := 108
		for i in n:
			var a := i * TAU / n
			var p := Vector2.from_angle(a) * MIDDLE * outline(look, a)
			var q := Vector2.from_angle(a + TAU / n) * MIDDLE * outline(look, a + TAU / n)
			if in_a_lane.call((p + q) * 0.5):
				continue
			var mid := (p + q) * 0.5 - off
			_shine(out, look, Vector3(mid.x, 0.03, mid.y), Vector3(p.distance_to(q) + 0.04, 0.05, 0.07 + 0.07 * look.edge), Basis(Vector3.UP, -(q - p).angle()), 90 + int(i / 9.0), float(i) / n * maxf(roundf(look.corners), 3.0), int(i * look.light.size() / float(n)))
	if look.seams > 0.3: # rings of light in the ground
		var r := 3.2
		var k := 0
		while r < MIDDLE - 0.6:
			var n := maxi(roundi(TAU * r / 1.3), 8)
			for i in n:
				var a := i * TAU / n
				if r < MIDDLE * outline(look, a) - 0.4:
					var p := Vector2.from_angle(a) * r - off
					_shine(out, look, Vector3(p.x, 0.022, p.y), Vector3(0.06, 0.02, TAU * r / n * (0.98 if look.seams > 0.7 else 0.55)), Basis(Vector3.UP, -a), 100 + k, r * 0.12, k)
			r += 6.4 - 3.6 * look.seams
			k += 1
	if look.dots > 0.3:
		var n := maxi(roundi(look.corners), 3) * 2
		for k in 3:
			for i in n:
				var a: float = (i + 0.5 * (k % 2)) * TAU / n - look.turn * TAU / maxf(roundf(look.corners), 3.0)
				var p := Vector2.from_angle(a) * (4.2 + k * 2.6)
				if inside.call(p):
					p -= off
					_shine(out, look, Vector3(p.x, 0.024, p.y), Vector3(0.24, 0.024, 0.24), Basis(Vector3.UP, a), 110 + k, float(i) / n + k * 0.2, i)


## A slab that lies across the edge gets cut, twice as fine every time.
static func _cut(out: Array, look: Dictionary, slab: Rect2, inside: Callable, side: int, off: Vector2, more: int) -> void:
	var p := slab.get_center()
	var n := 0
	for corner: Vector2 in [slab.position, slab.end, Vector2(slab.end.x, slab.position.y), Vector2(slab.position.x, slab.end.y)]:
		n += int(inside.call(corner.lerp(p, 0.06)) and corner.length() > 1.3)
	if n == 4 or n > 0 and more == 0:
		if n == 4 or inside.call(p):
			_slab(out, look, p - off, slab.size, 0.0, side, off)
	elif n > 0 or more == 3 and slab.size.x > 3.0:
		var wide := slab.size.x > slab.size.y
		var a := slab
		a.size = slab.size * (Vector2(0.5, 1.0) if wide else Vector2(1.0, 0.5))
		var b := a
		b.position += slab.size * (Vector2(0.5, 0.0) if wide else Vector2(0.0, 0.5))
		_cut(out, look, a, inside, side, off, more - 1)
		_cut(out, look, b, inside, side, off, more - 1)


## One stretch of a way, from the middle outward. Returns how many steps it had.
static func _way(out: Array, plan: Dictionary, look: Dictionary, r: Rect2, c: Vector2, hub: Vector2, begun: int) -> int:
	var d := Vector2.RIGHT if r.size.x > r.size.y else Vector2.DOWN
	if (r.get_center() - hub).dot(d) < 0.0: # outward, so a longer one keeps its stones
		d = -d
	var e := d.orthogonal()
	var long := r.size.dot(d.abs())
	var wide := r.size.dot(e.abs())
	var start := r.get_center() - d * long * 0.5
	var big: bool = plan.key.begins_with("long") and plan.get("belts", []).is_empty()
	# It may wind, as far as there is room. Where a belt runs it can't.
	var own: float = wide * (look.narrow - 0.22 * look.swing if big else 1.0)
	var room := (wide - own) * 0.5
	var lead := (start - hub).dot(d)
	var aside := func(s: float) -> float: return room * sin((s + lead) / 20.0 * TAU * look.bends + look.turn * TAU) * smoothstep(0.0, 6.0, s) if big else 0.0
	var t: float = look.tile
	var winds: bool = big and look.swing > 0.15 and room > 0.2
	var step: float = t if look.long < 1.5 or not big else t * look.long
	if winds: # short ones, so it doesn't look broken
		step = 0.85
	var steps := maxi(ceili(long / step), 1)
	var across := maxi(roundi(own / t), 1)
	var turn := -d.angle()
	for i in steps:
		var a := i * step
		var b := minf(a + step, long)
		if b - a < 0.1:
			continue
		var side := begun + i
		for k in across:
			var push: float = look.shift * step * (k % 2) if big and look.long > 1.5 and not winds else 0.0
			var s := minf((a + b) * 0.5 + push, long - (b - a) * 0.5)
			var lies := turn + (atan2(aside.call(s + 0.3) - aside.call(s - 0.3), 0.6) if winds else 0.0)
			var p: Vector2 = start + d * s + e * (((k + 0.5) / across - 0.5) * own + aside.call(s))
			_slab(out, look, p - c, Vector2(b - a + (0.06 if winds else 0.0), own / across), lies, side, c - hub)
	var pieces := maxi(ceili(long / 1.7), 1)
	for i in pieces:
		var s0 := long * i / pieces
		var s1 := long * (i + 1) / pieces
		var o0: float = aside.call(s0)
		var o1: float = aside.call(s1)
		var mid := start + d * (s0 + s1) * 0.5 + e * (o0 + o1) * 0.5 - c
		var angle := turn + atan2(o1 - o0, s1 - s0)
		var phase := (lead + s0) * 0.06
		var side := begun + int(i * float(steps) / pieces)
		var piece := Vector2(s1 - s0, o1 - o0).length() + 0.03
		for s: float in [-1.0, 1.0]:
			var p := mid + e * s * (own * 0.5 + 0.02)
			if look.edge > 0.3:
				_shine(out, look, Vector3(p.x, 0.03, p.y), Vector3(piece, 0.05, 0.05 + 0.08 * look.edge), Basis(Vector3.UP, angle), side, phase, 0 if s < 0.0 else 1)
			else:
				_put(out, 0, Vector3(p.x, 0.02, p.y), Vector3(piece, 0.045, 0.14), Color(str(look.stuff)), 0.8, 0.0, Basis(Vector3.UP, angle), side)
		if big and look.line > 0.3 and (look.line > 0.75 or i % 3 == 1):
			_shine(out, look, Vector3(mid.x, 0.024, mid.y), Vector3(piece if look.line > 0.75 else 0.8, 0.024, 0.05 + 0.08 * look.line), Basis(Vector3.UP, angle), side, phase, 2)
		if look.seams > 0.3 and i % maxi(roundi(5.0 - 4.0 * look.seams), 1) == 0 and i > 0:
			var p := start + d * s0 + e * o0 - c
			_shine(out, look, Vector3(p.x, 0.022, p.y), Vector3(0.05, 0.02, own * 0.96), Basis(Vector3.UP, turn), side, phase, i)
		if look.dots > 0.3 and i % 2 == 0:
			for s: float in [-1.0, 1.0]:
				var p := mid + e * s * own * 0.32
				_shine(out, look, Vector3(p.x, 0.024, p.y), Vector3(0.18, 0.022, 0.18), Basis(Vector3.UP, turn + PI * 0.25), side, phase, i)
	return steps


## Something that stands there. From a palm to a street lamp it's the same few steps: up, and then out.
static func post(out: Array, at: Vector3, look: Dictionary, g: Dictionary, side: int, number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var own := rng.randf_range(0.9, 1.1) if g.of == "plant" else 1.0
	var tall: float = g.tall * own
	var way := Vector2.from_angle(rng.randf() * TAU if g.of == "plant" else 0.0)
	var stem := Color(str(look.stuff)) if g.of != "plant" else Color("74563f").lerp(Color(str(look.stuff)), 0.35)
	var top_color: Color = Color(str(look.light[posmod(side, look.light.size())])) if g.of == "light" else Color(str(look.get(g.of, look.stuff) if g.of != "ground" else look.ground[1]))
	var phase := fposmod((absf(at.x) + absf(at.z)) * 0.06, 1.0)
	var lives := LIVES + MOVES.find(look.moves) + 0.24 * float(look.pace)
	var put := func(p: Vector3, size: Vector3, c: Color, shade: float, shines: float, turned := Basis()) -> void:
		if shines > 0.05:
			_put(out, 6, at + p, size, c, 0.55 + 0.45 * shines, 0.4 + 0.6 * shines, turned, side, lives, phase + p.y * 0.05)
		else:
			_put(out, 6, at + p, size, c, shade, 0.0, turned, side)
	if g.thick < 0.3 and g.of != "plant":
		put.call(Vector3(0, 0.07, 0), Vector3(maxf(g.thick * 2.2, 0.26), 0.14, maxf(g.thick * 2.2, 0.26)), stem.darkened(0.1), 0.75, 0.0)
	var parts := clampi(ceili(tall / 0.7), 1, 7) if absf(g.lean) > 0.03 or g.thin > 0.3 or g.bands >= 1.0 else 1
	var bend := func(y: float) -> Vector3: return Vector3(way.x, 0, way.y) * g.lean * tall * pow(clampf(y / tall, 0.0, 1.0), 1.7) + Vector3(0, y, 0)
	for i in parts:
		var a := tall * i / parts
		var b := tall * (i + 1) / parts
		var w: float = g.thick * (1.0 - g.thin * (i + 0.5) / parts)
		var from: Vector3 = bend.call(a)
		var to: Vector3 = bend.call(b)
		var lit: bool = g.bands >= 1.0 and i % maxi(roundi(parts / g.bands), 1) == 0
		put.call((from + to) * 0.5, Vector3(w, from.distance_to(to) + 0.03, w), top_color if lit else stem, 0.76, maxf(g.glow, 0.4) if lit else 0.0, _up_along(to - from))
	var top: Vector3 = bend.call(tall)
	if g.glow > 0.3 and g.of == "light" and not look.figures.is_empty(): # the thing he found, made of light, instead of a bulb
		var f: Dictionary = look.figures[0]
		var big := clampf(0.55 + g.fat * 0.4, 0.6, 1.0)
		for q: Array in f.cubes:
			put.call(top + Vector3(q[0], q[1] + 0.02, q[2]) * big, Vector3.ONE * float(f.dot) * big * 0.98, Color(str(q[3])).lerp(top_color, 0.45), 0.9, g.glow)
		return
	match str(g.crown):
		"ball":
			for s: Vector3 in [Vector3(1.0, 0.62, 0.62), Vector3(0.62, 1.0, 0.62), Vector3(0.62, 0.62, 1.0), Vector3.ONE * 0.82]:
				put.call(top + Vector3(0, g.fat * 0.4, 0), s * maxf(g.fat, 0.2), top_color, 0.85, g.glow)
		"box":
			var w: float = clampf(g.fat, 0.18, 0.7)
			put.call(top + Vector3(0, 0.04, 0), Vector3(w * 1.2, 0.07, w * 1.2), stem, 0.7, 0.0)
			put.call(top + Vector3(0, 0.07 + w * 0.6, 0), Vector3(w, w * 1.15, w), top_color, 0.9, maxf(g.glow, 0.3))
			put.call(top + Vector3(0, 0.11 + w * 1.2, 0), Vector3(w * 1.35, 0.08, w * 1.35), stem, 0.75, 0.0)
		"disc":
			var tiers := clampi(roundi(g.tiers), 1, 7)
			for i in tiers:
				var part := float(i) / maxi(tiers - 1, 1)
				var y: float = tall * (1.0 - g.down * (1.0 - part)) if tiers > 1 else tall
				var w: float = g.reach * 2.0 * (1.0 - 0.8 * part if tiers > 2 else (1.0 if i == 0 else 0.62))
				var high: float = minf(tall * g.down / tiers * 0.9 if tiers > 2 else 0.24, 0.6)
				var p: Vector3 = bend.call(y)
				put.call(p + Vector3(0, 0.2 * i if tiers <= 2 else 0.0, 0), Vector3(w, high, w * 0.72), top_color, 0.68 + 0.06 * i, g.glow)
				put.call(p + Vector3(0, 0.2 * i + 0.01 if tiers <= 2 else 0.01, 0), Vector3(w * 0.72, high, w), top_color, 0.7 + 0.06 * i, g.glow)
		"leaf":
			var arms := clampi(roundi(g.arms), 2, 8)
			put.call(top + Vector3(0, g.fat * 0.42, 0), Vector3(1.1, 0.8, 1.1) * g.fat, top_color.lightened(0.07), 0.86, g.glow)
			for i in arms:
				var a := i * 2.4 + rng.randf() * 0.5
				var s: float = g.fat * rng.randf_range(0.8, 1.15)
				put.call(top + Vector3(cos(a) * g.reach, -0.25 * g.droop + 0.24 * (i % 3) - 0.1, sin(a) * g.reach), Vector3(s, s * 0.68, s), top_color.lerp(top_color.lightened(0.16), rng.randf()), 0.68 + 0.05 * (i % 3), g.glow)
		"frond", "spike", "hoop":
			var arms := clampi(roundi(g.arms), 2, 9)
			if g.crown == "hoop" and arms > 5: # a ring that stands
				var turned := Basis(Vector3.UP, atan2(at.x, at.z))
				for i in 12:
					var a := (i + 0.5) * TAU / 12.0
					var p := Vector3(cos(a) * g.reach, sin(a) * g.reach, 0)
					put.call(top + Vector3(0, g.reach, 0) + turned * p, Vector3(g.fat * 0.6, g.reach * 0.55, g.fat * 0.6), top_color, 0.85, g.glow, turned * Basis(Vector3.BACK, a))
				return
			for i in arms:
				var a := (i + rng.randf() * 0.3) * TAU / arms
				var out_there := Vector3(cos(a), 0, sin(a))
				if g.crown == "hoop": # an arm that goes out and up, like a cactus has
					var low: Vector3 = bend.call(tall * (0.4 + 0.2 * (i % 2)))
					put.call(low + out_there * g.reach * 0.5, Vector3(g.reach, g.fat, g.fat), top_color, 0.72, g.glow, Basis(Vector3.UP, -a))
					put.call(low + out_there * g.reach + Vector3(0, tall * 0.2, 0), Vector3(g.fat, tall * 0.4 + g.fat, g.fat), top_color, 0.8, g.glow)
				elif g.crown == "spike": # stands up out of it, each as long as it likes
					var long: float = g.reach * rng.randf_range(0.6, 1.2)
					var dir := (out_there * (1.0 + minf(g.droop, 0.0) * 0.8) + Vector3(0, 0.7 - g.droop, 0)).normalized()
					put.call(top + dir * long * 0.4, Vector3(g.fat * 0.7, long, g.fat * 0.7), top_color.lerp(top_color.lightened(0.25), rng.randf()), 0.8, g.glow, _up_along(dir))
				else: # a leaf in three pieces, each hanging more than the one before
					var p := top
					for k in 3:
						var fall: float = g.droop * (0.1 + 0.55 * k) - 0.18 * (1 - k)
						var dir := (out_there - Vector3(0, fall, 0)).normalized()
						var long: float = g.reach / 3.0 * 1.12
						put.call(p + dir * long * 0.5, Vector3(g.fat * (1.0 - 0.28 * k), long + 0.04, 0.07), top_color.lerp(top_color.darkened(0.15), 0.3 * k), 0.82 - 0.05 * k, g.glow, _up_along(dir, a))
						p += dir * long


## Something long that points somewhere: its y goes there.
static func _up_along(dir: Vector3, _turn := 0.0) -> Basis:
	var y := dir.normalized()
	if absf(y.y) > 0.999:
		return Basis()
	var x := Vector3.UP.cross(y).normalized()
	return Basis(x, y, x.cross(y))


## A real thing out there, as high as a person and a bit.
static func _figure(out: Array, look: Dictionary, f: Dictionary, p: Vector2, side: int) -> void:
	_put(out, 6, Vector3(p.x, 0.11, p.y), Vector3(1.0, 0.22, 1.0), Color(str(look.stuff)), 0.75, 0.0, Basis(), side)
	var turned := Basis(Vector3.UP, roundf(atan2(p.x, p.y) / (PI * 0.5)) * PI * 0.5)
	for q: Array in f.cubes:
		_put(out, 6, Vector3(p.x, 0.22, p.y) + turned * (Vector3(q[0], q[1], q[2]) * 1.9), Vector3.ONE * float(f.dot) * 1.88, Color(str(q[3])), 0.85, 0.08, turned, side)


## What a thing looks like as one of these, or {} if nobody knows yet.
static func figure_of(name: String) -> Dictionary:
	if not Cards.can_make(name) or Cards.is_born(name): # what he was born with is no idea
		return {}
	return figure_from(Cards.recipe(name), name)


static func figure_from(recipe: Dictionary, name: String) -> Dictionary:
	if recipe.is_empty():
		return {}
	var plan := {}
	Blueprint.picture(plan, recipe, Design.colors_of(recipe))
	return {"of": name, "dot": plan.dot3, "cubes": plan.figure} if not plan.get("figure", []).is_empty() else {}


# --- Where things stand -----------------------------------------------------------------------------------

## In the middle: the same in every direction, and never in a way.
static func posts_in_the_middle(world: World, look: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	var hub := Halls.LANE.get_center()
	var n: int = clampi(roundi(look.corners), 4, 8) if look.corners >= 2.0 else [4, 8, 6][rng.randi() % 3]
	var used: Array[Vector2] = []
	var rows := []
	for i in mini(look.posts.size(), 3 if look.figures.is_empty() else 1):
		rows.append(10 + i)
	for i in look.figures.size():
		rows.append(20 + i)
	rows = rows.slice(0, 4)
	for k in rows.size():
		var r: float = [9.6, 6.6, 11.0, 8.2][k]
		var many: int = mini(n, 4) if rows[k] >= 20 else n
		for i in many:
			var a: float = (i + 0.5) * TAU / many + (0.32 * (1.0 if i % 2 == 0 else -1.0) if k % 2 == 1 else 0.0)
			var p := Vector2.from_angle(a) * minf(r, MIDDLE * outline(look, a) - 0.5)
			if p.length() < 4.6 or minf(absf(p.x), absf(p.y)) < Halls.LANE.size.x * 0.5 + 0.55 or used.any(func(u: Vector2) -> bool: return u.distance_to(p) < 1.9):
				continue
			if world.ground.is_free(Rect2(hub + p, Vector2.ZERO).grow(0.5), 1.0):
				used.append(p)
				out.append([snappedf(hub.x + p.x, 0.01), snappedf(hub.y + p.y, 0.01), float(rows[k])])
	return out


## Beside a way it's this one now. i counts along it.
static func post_for(look: Dictionary, i: int, rng: RandomNumberGenerator) -> float:
	if not look.figures.is_empty() and i % 2 == 1:
		return 20.0 + (i / 2) % look.figures.size()
	if i % 2 == 0: # what shines comes first, and again and again
		for k in look.posts.size():
			if look.posts[k].glow > 0.3:
				return 10.0 + k
	return 10.0 + (i / 2 + 1) % look.posts.size()


static func wide_of(look: Dictionary, kind: float) -> float:
	return 0.52 if kind >= 20.0 else clampf(look.posts[posmod(int(kind) - 10, look.posts.size())].thick * 0.6, 0.17, 0.42)
