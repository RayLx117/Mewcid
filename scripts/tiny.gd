class_name Tiny
extends RefCounted
## Very small things that are only there to be pretty: flowers in the grass, pebbles, petals, sparks. Nobody runs into one, nobody can
## stand on one or pick it up, and the ground doesn't know about them. They lie along the edges of the ways and around the middle, and
## where it's green also here and there on the ground.
##
## How he decides whether something he finds is one of those: what is smaller than a hand, or what somebody calls little, tiny or small,
## isn't furniture. It gets strewn. Everything bigger stands at the edge and is really there, see rim.gd.
##
## In a look: "little": [{"of", "form", "colors", "tall", and for something with a shape of its own "cubes" and "dot"}, ...],
## "sown": how many along the edges, 0 to 1, "strewn": how many on the ground of the middle, 0 to 1

const MOST := 5
const HAND := 0.13             # metres. What's smaller isn't put up somewhere
const CUBES := 14              # in one with a shape of its own
const EVERY := 0.62            # metres along an edge
const SMALL := "(?i)\\b(?:little|tiny|small|mini|miniature|teeny|wee)\\s+(?:[a-z]+\\s+){0,2}?$"
## How something that small is put together. The words only say which of these ways it is.
const FORMS := {
	"flower": "flowers?|dais(?:y|ies)|roses?|tulips?|popp(?:y|ies)|dandelions?|lavender|violets|sunflowers?|blossoms?|bluebells?|lil(?:y|ies)|orchids?|daffodils?|marigolds?",
	"grass": "grass(?:es)?|weeds?|clovers?|ferns?|reeds?|wheat|sprouts?|herbs?", "mushroom": "mushrooms?|toadstools?|fung(?:i|us)", "pebble": "pebbles?|gravel|rubble|small (?:stones|rocks)",
	"flake": "(?:fallen |autumn |dead )?leaves|petals?|confetti|feathers?|snow(?:flakes?)?|glitter|sprinkles", "crystal": "crystals?|gems?|gemstones?|shards?|icicles?|quartz|amethysts?", "spark": "firefl(?:y|ies)|embers?|sparks?|glow ?worms?|candles?|tea ?lights?|fairy lights?"}
const TALL := {"flower": 0.26, "grass": 0.2, "mushroom": 0.2, "pebble": 0.09, "flake": 0.02, "crystal": 0.24, "spark": 0.12}
const GREEN := "(?i)\\b(?:green|grass\\w*|garden\\w*|meadows?|lawns?|forests?|jungle|woods|woodland|nature|natural|park|spring|cottage\\w*|fair(?:y|ies)|enchanted|overgrown|floral|botanical|field|prairie)\\b"
const NOT := "(?i)\\b(?:no|without|not|never|don'?t (?:want|put|add|like))\\s+(?:any |the |more |little |small |tiny )*$"


# --- Which ones ------------------------------------------------------------------------------------------

## said: what you want. about: what it's about. told: what the internet said about such a place.
static func found(said: String, about: String, told: String, look: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out := []
	var all := said + ". " + about
	var asked := false
	for form: String in FORMS:
		for hit in Pastime._match("(?i)\\b(?:%s)\\b" % FORMS[form]).search_all(all):
			var before := all.left(hit.get_start())
			if Pastime._match(NOT).search(before) or out.any(func(o: Dictionary) -> bool: return o.form == form):
				continue
			out.append(of(form, hit.get_string(), before.right(24), look, rng))
			asked = true
	var green := Pastime._match(GREEN).search(all) != null
	var refused := Pastime._match("(?i)\\b(?:no|without) (?:any )?(?:little |small |tiny )?(?:flowers|plants|decorations?|details?|things|stuff|objects)\\b").search(said) != null
	if refused:
		return {"little": [], "sown": 0.0, "strewn": 0.0}
	if green or asked: # and what the pages say grows or lies there, if they say it more than once
		for form: String in FORMS:
			var hits := Pastime._match("(?i)\\b(?:%s)\\b" % FORMS[form]).search_all(told.left(16000))
			if hits.size() > 1 and out.size() < 3 and not out.any(func(o: Dictionary) -> bool: return o.form == form):
				out.append(of(form, hits[0].get_string(), "", look, rng))
	if green:
		for form: String in ["flower", "grass"]:
			if out.size() < 3 and not out.any(func(o: Dictionary) -> bool: return o.form == form):
				out.append(of(form, form, "", look, rng))
	var floor_too: bool = green or asked and Pastime._match("(?i)\\b(?:here and there|everywhere|all over|scattered|sprinkled|strewn|covered|on the (?:ground|floor))\\b").search(said) != null
	return {"little": out.slice(0, MOST), "sown": 0.0 if out.is_empty() else snappedf(rng.randf_range(0.45, 0.8), 0.01), "strewn": snappedf(rng.randf_range(0.35, 0.7), 0.01) if floor_too and not out.is_empty() else 0.0}


static func of(form: String, name: String, before: String, look: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var colors := []
	for hit in Pastime._match("(?i)\\b(%s)\\b" % "|".join(PackedStringArray(WayLook.COLORS.keys()))).search_all(before.get_slice(",", before.get_slice_count(",") - 1)):
		colors.append(Color(WayLook.COLORS[hit.get_string(1).to_lower()]).to_html(false))
	if colors.is_empty():
		match form:
			"grass": colors = [Color(str(look.plant)).to_html(false)]
			"pebble": colors = [Color(str(look.stuff)).to_html(false)]
			"spark", "crystal": colors = look.light.slice(0, 3)
			_: # each world has its own
				var h := rng.randf()
				for i in 3:
					colors.append(WayLook._hsl(h + i * rng.randf_range(0.09, 0.3), rng.randf_range(0.6, 0.95), rng.randf_range(0.62, 0.86)))
	return {"of": name.to_lower(), "form": form, "colors": colors, "tall": snappedf(TALL[form] * rng.randf_range(0.85, 1.25), 0.01)}


## Something that was fetched and turned out to be this small. {} if it isn't.
static func from_thing(recipe: Dictionary, name: String) -> Dictionary:
	if recipe.is_empty():
		return {}
	var d := Design.from_recipe(recipe)
	if d.problem != "" or d.cells.is_empty():
		return {}
	var colors := Design.colors_of(recipe)
	var step := maxi(ceili(maxi(d.size.x, maxi(d.size.y, d.size.z)) / 5.0), 1)
	var rows := Rim._rows(d.coarse(step), step * d.cube)
	while rows.size() > CUBES and step < 40:
		step += 1
		rows = Rim._rows(d.coarse(step), step * d.cube)
	if rows.is_empty() or rows.size() > CUBES:
		return {}
	var big := maxf(maxf(d.size.x, d.size.y), d.size.z) * d.cube
	var out := {"of": name, "form": "own", "colors": [], "tall": 0.2, "dot": snappedf(clampf(step * d.cube / big, 0.01, 0.9), 0.0001), "cubes": []}
	for r: Array in rows:
		var at: Vector3 = r[0] / big
		out.cubes.append([snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001), colors[r[1] % colors.size()].to_html(false), float(r[2]), float(r[3])])
	out.colors = [out.cubes[0][3]]
	return out


## Whether something found out there belongs on the ground and not at the edge.
static func is_one(name: String, before := "") -> bool:
	if Pastime._match(SMALL).search(before):
		return true
	for form: String in FORMS:
		if form != "mushroom" and Pastime._match("(?i)^(?:[a-z]+ )*(?:%s)$" % FORMS[form]).search(name):
			return true
	var size := SizeSense.of(name)
	if size.is_empty():
		size = SizeSense.by_kind(name)
	return not size.is_empty() and float(size.m) <= HAND


static func is_sound(look: Dictionary) -> bool:
	if not look.has("little"):
		return true
	return look.little is Array and look.little.size() <= MOST and [look.get("sown"), look.get("strewn")].all(func(v: Variant) -> bool: return (v is float or v is int) and v >= 0.0 and v <= 1.0) \
			and look.little.all(func(o: Variant) -> bool: return o is Dictionary and o.get("of") is String and Gate.kind_words(o.of) and (FORMS.has(o.get("form")) or o.get("form") is String and o.form == "own" and WayLook._is_figure(o) and o.cubes.size() <= CUBES) \
			and o.get("colors") is Array and o.colors.size() > 0 and o.colors.size() < 9 and o.colors.all(WayLook._is_color) and (o.get("tall") is float or o.get("tall") is int) and o.tall > 0.0 and o.tall < 1.0)


# --- Where they are ------------------------------------------------------------------------------------------

## Along an edge. at: gives the edge itself for so many metres along it, and which way is outside: [Vector2, Vector2], or nothing.
static func along(out: Array, look: Dictionary, long: float, at: Callable, side: Callable, number: int) -> void:
	if look.get("little", []).is_empty() or look.sown <= 0.0:
		return
	for i in int(long / EVERY):
		var luck := RandomNumberGenerator.new()
		luck.seed = hash([number, i])
		if luck.randf() > look.sown:
			continue
		var s := (i + luck.randf_range(0.2, 0.8)) * EVERY
		var edge: Array = at.call(s)
		if edge.is_empty():
			continue
		put(out, look, edge[0] + edge[1] * luck.randf_range(0.2, 0.6), side.call(s), luck)


## On the ground, here and there.
static func strewn(out: Array, look: Dictionary, inside: Callable, reach: float, off: Vector2) -> void:
	if look.get("little", []).is_empty() or look.strewn <= 0.0:
		return
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([look.name, look.words, "strewn"])
	for i in int(130 * look.strewn):
		var p := Vector2.from_angle(luck.randf() * TAU) * reach * sqrt(luck.randf_range(0.09, 1.0))
		if inside.call(p):
			put(out, look, p - off, 120 + i % 9, luck)


static func put(out: Array, look: Dictionary, p: Vector2, side: int, luck: RandomNumberGenerator) -> void:
	var o: Dictionary = look.little[luck.randi() % look.little.size()]
	var t: float = o.tall * luck.randf_range(0.75, 1.2)
	var turned := Basis(Vector3.UP, luck.randf() * TAU)
	var color := Color(str(o.colors[luck.randi() % o.colors.size()]))
	var green := Color(str(look.plant)) if Color(str(look.plant)).h > 0.18 and Color(str(look.plant)).h < 0.5 else Color("5f9a52")
	var add := func(at: Vector3, size: Vector3, c: Color, shines := 0.0, more := Basis()) -> void:
		WayLook._put(out, 6, Vector3(p.x, 0.014, p.y) + turned * at, size, c, 0.86, shines, turned * more, side)
	match str(o.form):
		"flower":
			add.call(Vector3(0, t * 0.45, 0), Vector3(0.022, t * 0.9, 0.022), green)
			add.call(Vector3(0.03, t * 0.3, 0), Vector3(0.07, 0.014, 0.03), green, 0.0, Basis(Vector3.BACK, 0.5))
			add.call(Vector3(0, t * 0.92, 0), Vector3(0.15, 0.028, 0.055), color)
			add.call(Vector3(0, t * 0.92, 0), Vector3(0.055, 0.03, 0.15), color)
			add.call(Vector3(0, t * 0.92 + 0.02, 0), Vector3(0.05, 0.03, 0.05), Color("f6d458") if absf(color.h - 0.13) > 0.05 else Color("8a5a34"))
		"grass":
			for i in 3:
				var h := t * (1.0 - 0.25 * i)
				add.call(Vector3((i - 1) * 0.045, h * 0.48, (i % 2) * 0.03), Vector3(0.024, h, 0.024), color.lightened(0.08 * i), 0.0, Basis(Vector3.BACK, (1 - i) * 0.22))
		"mushroom":
			add.call(Vector3(0, t * 0.35, 0), Vector3(0.05, t * 0.7, 0.05), Color("efe6d2"))
			add.call(Vector3(0, t * 0.72, 0), Vector3(0.17, 0.05, 0.17), color)
			add.call(Vector3(0, t * 0.72 + 0.04, 0), Vector3(0.1, 0.045, 0.1), color)
		"pebble":
			add.call(Vector3(0, t * 0.4, 0), Vector3(t * 1.5, t * 0.8, t * 1.2), color)
			add.call(Vector3(t * 1.3, t * 0.25, t * 0.5), Vector3(t * 0.8, t * 0.5, t * 0.8), color.darkened(0.1))
		"flake": add.call(Vector3(0, 0.008, 0), Vector3(0.1, 0.012, 0.06), color, 0.0, Basis(Vector3.RIGHT, 0.12))
		"crystal":
			add.call(Vector3(0, t * 0.45, 0), Vector3(0.07, t, 0.07), color, 0.5, Basis(Vector3.BACK, 0.16))
			add.call(Vector3(0.06, t * 0.26, 0.03), Vector3(0.05, t * 0.6, 0.05), color, 0.5, Basis(Vector3.BACK, -0.4))
		"spark":
			add.call(Vector3(0, t * 0.5, 0), Vector3(0.018, t, 0.018), Color(str(look.stuff)))
			add.call(Vector3(0, t + 0.02, 0), Vector3(0.05, 0.05, 0.05), color, 0.95)
		"own":
			for q: Array in o.cubes:
				add.call(Vector3(q[0], q[1], q[2]) * t, Vector3(q[4], q[5], 1.0) * float(o.dot) * t, Color(str(q[3])))
