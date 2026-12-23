class_name Manner
extends RefCounted
## A way of building: how high, what roof, what windows, which blocks, which colors. The raccoon begins with one that is
## his own and changes it with everything he reads or sees. Any page can teach him something: it is searched for words that
## mean something to a builder, for measures, materials and colors. A picture gives him its colors and its skyline.

const ROOFS := ["gable", "hip", "dome", "barrel", "pagoda", "saw", "butterfly", "flat", "open", "skyline"]
const OPENINGS := ["square", "arch", "pointed", "round"]
const PANES := ["none", "cross", "grid", "tall", "thing"]
const CROWNS := ["none", "battlements", "finials", "ridge"]
const COLUMNS := ["none", "row", "round"]
const RANGES := {"high": [2.9, 4.4], "steep": [0.15, 1.1], "windows": [0.0, 1.0], "eaves": [0.0, 0.85], "plinth": [0.15, 0.7], "mix": [0.0, 1.0], "bands": [0.0, 3.0], "wide": [0.45, 2.6], "tall": [0.22, 1.4], "green": [0.0, 1.0]}
const LISTS := {"roof": ROOFS, "opening": OPENINGS, "pane": PANES, "crown": CROWNS, "columns": COLUMNS, "garden": Garden.STYLES, "tree": Garden.TREES, "layout": Town.LAYOUTS, "paving": Streets.PAVINGS}

## What a word on a page means to somebody who builds: [words, what it changes, to what].
const WORDS := [
	["pagoda|curved eaves|upturned|japanese temple|chinese temple|shinto|sweeping roof", {"roof": "pagoda", "eaves": 0.8, "columns": "row"}],
	["dome|domed|cupola|igloo|yurt|observatory|beehive", {"roof": "dome", "opening": "arch"}],
	["barrel vault|vaulted|vault|hangar|quonset|tunnel|greenhouse", {"roof": "barrel", "opening": "arch"}],
	["gable|gabled|barn|cottage|farmhouse|chalet|pitched roof|thatch\\w*", {"roof": "gable", "steep": 0.8}],
	["hip roof|hipped|pyramid\\w*|bungalow|villa", {"roof": "hip", "steep": 0.6}],
	["sawtooth|factory|factories|mill|workshop|industrial", {"roof": "saw", "windows": 0.8, "pane": "grid"}],
	["butterfly roof|mid-century|googie", {"roof": "butterfly", "windows": 0.9}],
	["flat roof\\w*|modernis\\w+|bauhaus|minimalis\\w+|international style|adobe|pueblo|skyscraper", {"roof": "flat", "opening": "square", "crown": "none"}],
	["pergola|courtyard|cloister|open-air|open air|amphitheat\\w+", {"roof": "open", "columns": "row"}],
	["gothic|cathedral|spire|pointed arch\\w*|lancet", {"opening": "pointed", "high": 4.4, "steep": 1.1, "crown": "finials", "pane": "tall"}],
	["romanesque|roman|aqueduct|arcade|arches|archway|arch", {"opening": "arch"}],
	["moon gate|circular window|rose window|porthole|round window\\w*|circular", {"opening": "round"}],
	["castle|fortress|battlement\\w*|crenel\\w*|fort|citadel", {"crown": "battlements", "roof": "flat", "windows": 0.25, "high": 4.2}],
	["greek|classical|temple|column\\w*|colonnade|portico|doric|ionic|corinthian", {"columns": "row", "bands": 2.0}],
	["brutalis\\w+|concrete|monolith\\w*|slab", {"wide": 2.4, "tall": 1.2, "mix": 0.1, "colors": ["9a9a98", "82827f", "76777a", "b98a5e"]}],
	["brick\\w*|terracotta|masonry", {"wide": 0.8, "tall": 0.27, "mix": 0.7, "colors": ["a8604a", "d8c3a4", "6e4a44", "e0b08a"]}],
	["timber\\w*|half-timbered|log cabin|wooden|wood|cedar|oak|stave", {"wide": 2.6, "tall": 0.32, "mix": 0.55, "colors": ["96704e", "5f4532", "6a5a4c", "d3a76c"]}],
	["marble|whitewash\\w*|stucco|plaster|limewash\\w*|santorini|cycladic", {"wide": 1.6, "tall": 0.8, "mix": 0.15, "colors": ["dcd8d0", "b9c4cf", "6f93b8", "88aacb"]}],
	["stone\\w*|granite|limestone|sandstone|slate|basalt|boulder\\w*", {"wide": 1.1, "tall": 0.5, "mix": 0.8, "colors": ["8d8a86", "b3aca0", "5b6470", "c9b58f"]}],
	["glass|glazed|crystal palace|curtain wall|conservatory", {"windows": 1.0, "pane": "grid", "mix": 0.1}],
	["stained glass|mosaic", {"pane": "thing", "windows": 0.8}],
	["bamboo|reed\\w*|straw", {"wide": 0.45, "tall": 1.2, "mix": 0.6, "colors": ["b3a368", "8a7c48", "9c8a55", "d6c78a"]}],
	["mud brick|mud|earthen|rammed earth|clay", {"wide": 1.4, "tall": 0.4, "mix": 0.4, "colors": ["b08a64", "8f6a4a", "9d7550", "e0c49a"]}],
	["steel|iron|metal|copper", {"mix": 0.15, "colors": ["7f8c93", "4f5a63", "5f9c8a", "c98a55"]}],
	["overhang\\w*|eaves|veranda|porch", {"eaves": 0.85}],
	["low-slung|horizontal|prairie", {"high": 2.9, "steep": 0.3, "eaves": 0.85, "bands": 3.0, "wide": 2.2, "tall": 0.4}],
	["tall|towering|soaring|vertical", {"high": 4.4}],
	["ornament\\w*|ornate|baroque|decorat\\w+|rococo", {"crown": "finials", "bands": 3.0}],
	["steep", {"steep": 1.0}], ["plinth|raised|stilts|foundation", {"plinth": 0.6}],
	["lattice|shoji|screen", {"pane": "grid"}],
	["green roof|roof garden|living wall|vertical garden|ivy|climbing plants?|vines?|overgrown|sustainable|biophilic", {"green": 1.0}],
	["formal garden|parterre|topiary|versailles|knot garden|baroque garden|hedges", {"garden": "parterre"}],
	["landscape garden|english garden|park|parkland|meadow|woodland|lake|wildflowers?", {"garden": "wild", "green": 0.7}],
	["(?:bell |clock |corner |church |round )?towers?|turrets?|campanile|minarets?|steeples?|spires?", {"front": "tower"}], ["penthouses?|set-?backs?|stepped|tiered|roof terraces?|ziggurats?", {"front": "stacked"}],
	["gable front|gabled facade|pediments?|dutch gables?|stepped gables?", {"front": "gable"}], ["porticos?|portals?|grand entrance|propylaea|main entrance", {"front": "portal"}],
	["bay windows?|oriels?|oriel windows?|bow windows?|mashrabiya|balcon(?:y|ies)", {"front": "oriel"}], ["dormers?|cupolas?|roof lanterns?|skylights?|mansard", {"front": "roof"}],
	["zen garden|rock garden|dry landscape|karesansui|raked|moss garden|japanese garden", {"garden": "zen", "tree": "cloud"}],
	["pond", {"garden": "wild"}],
	["orchard|fruit trees?|cherry blossoms?|apple trees?", {"garden": "orchard", "tree": "blossom"}],
	["plaza|piazza|town square|public square|market square|fountain", {"garden": "square"}],
	["kitchen garden|vegetables?|allotment|raised beds?|vegetable garden", {"garden": "vegetables"}],
	["maze|labyrinth", {"garden": "maze"}],
	["cypress|cypresses|poplars?", {"tree": "poplar"}], ["pines?|firs?|spruces?|conifers?", {"tree": "cone"}], ["bonsai|juniper", {"tree": "cloud"}],
	["boulevards?|avenues?|grand axis|tree-lined|haussmann\\w*", {"layout": "avenue"}],
	["grid plan|street grid|city blocks?|gridiron|rectangular blocks", {"layout": "grid"}],
	["radial|concentric|ring roads?|star fort|circular city|ideal city", {"layout": "rings"}],
	["cobble\\w*|setts|old town", {"paving": "cobbles"}], ["mosaic|zellige|terrazzo|tessellat\\w+", {"paving": "mosaic"}], ["sunburst|radiating|compass rose|star-shaped", {"paving": "rays"}],
	["concentric|circular plaza|amphitheat\\w+", {"paving": "rings"}], ["striped|bands of|piazza del campo|parquet", {"paving": "bands"}], ["chequered|checkered|checkerboard|tiled floor", {"paving": "checks"}],
	["organic architecture|biomorph\\w+|biomim\\w+|blobitecture|free-?form|expressionist architecture|organic forms?|curvilinear|no straight lines|flowing (?:lines|forms|curves)", {"grown": ""}],
	["village green|garden city|hamlet|villages?|medieval town|clustered", {"layout": "village", "paving": "checks"}],
]
const PAINTS := {"red": "a8504a", "blue": "5878a8", "green": "6a8f68", "yellow": "d8b860", "white": "dcdad4", "pink": "c88a9c", "orange": "cc8450", "purple": "80669a", "turquoise": "62a8a4", "gold": "c9a24e", "golden": "c9a24e", "black": "3c3e48", "gray": "85888f", "grey": "85888f", "brown": "7c5c44", "cream": "ddd0b4", "ochre": "c08c4a"}


## The one he is born with: nobody else's.
static func born(rng: RandomNumberGenerator) -> Dictionary:
	var hue := rng.randf()
	var m := {"name": "my own", "from": "", "high": rng.randf_range(3.0, 3.7), "roof": ROOFS[rng.randi() % 7], "steep": rng.randf_range(0.35, 0.85),
		"wide": rng.randf_range(0.8, 1.6), "tall": rng.randf_range(0.3, 0.62), "bond": rng.randi() % 2, "opening": OPENINGS[rng.randi() % 3], "windows": rng.randf_range(0.35, 0.8),
		"pane": PANES[rng.randi() % 5], "columns": COLUMNS[rng.randi() % 3], "eaves": rng.randf_range(0.2, 0.7), "bands": float(rng.randi() % 3),
		"crown": CROWNS[rng.randi() % 4], "plinth": rng.randf_range(0.2, 0.45), "mix": rng.randf_range(0.2, 0.7), "colors": [],
		"green": rng.randf_range(0.1, 0.8), "garden": Garden.STYLES[rng.randi() % 4], "tree": Garden.TREES[rng.randi() % 5], "layout": Town.LAYOUTS[rng.randi() % 4], "paving": Streets.PAVINGS[rng.randi() % Streets.PAVINGS.size()]}
	for row: Array in [[0.0, 0.16, 0.68], [0.08, 0.2, 0.8], [0.45, 0.26, 0.5], [0.55, 0.42, 0.68]]:
		m.colors.append(Color.from_ok_hsl(fposmod(hue + row[0], 1.0), row[1], row[2]).to_html(false))
	return m


## What a text can teach a builder: only the things it speaks of, each with the words that said so. Empty if nothing.
static func read(text: String, title: String) -> Dictionary:
	var all := (title + ". " + title + ". " + text.left(24000)).to_lower()
	var votes := {}               # field -> {value as text -> [how often, value, word]}
	for row: Array in WORDS:
		var r := RegEx.create_from_string("\\b(?:%s)\\b" % row[0])
		var found := r.search_all(all)
		if found.is_empty():
			continue
		var often := float(found.size()) + (6.0 if r.search(title.to_lower()) else 0.0)
		for field: String in row[1]:
			var v: Dictionary = votes.get_or_add(field, {})
			var key := str(row[1][field])
			var before: Array = v.get(key, [0.0, row[1][field], found[0].get_string()])
			before[0] += often
			v[key] = before
	for key: String in Grown.ROOTS: # and whether it looks like something that grew
		var r := RegEx.create_from_string("\\b(?:%s)\\b" % Grown.ROOTS[key][1])
		var often := r.search_all(all).size() + (6 if r.search(title.to_lower()) else 0)
		if often >= 5:
			votes.get_or_add("grown", {})[key] = [float(often), key, r.search(all).get_string()]
	var out := {}
	var why := {}
	for field: String in votes:
		var best: Array = [0.0]
		for v: Array in votes[field].values():
			if v[0] > best[0]:
				best = v
		out[field] = best[1].duplicate() if best[1] is Array else best[1]
		why[field] = best[2]
	# Colors it names near a word for a wall or a roof.
	var paint := RegEx.create_from_string("\\b(%s)\\b[\\w ,-]{0,24}?\\b(walls?|roofs?|tiles?|facades?|façades?|bricks?|stones?|doors?|shutters|painted|columns?|domes?|houses?|buildings?)\\b" % "|".join(PAINTS.keys()))
	for hit in paint.search_all(all).slice(0, 6):
		var where: int = {"r": 2, "d": 3, "s": 3, "c": 1, "t": 2}.get(hit.get_string(2).left(1), 0)
		if not out.has("colors"):
			out.colors = []
		while out.colors.size() < 4:
			out.colors.append("")
		out.colors[where] = PAINTS[hit.get_string(1)]
		why.colors = hit.get_string()
	# Measures: how high such a thing is, next to how wide.
	var high := _metres(all, "(?:high|tall|in height)")
	var wide := _metres(all, "(?:wide|long|across|in diameter|in width|in length)")
	if high > 1.5 and wide > 1.5:
		out.high = clampf(10.0 * high / wide, RANGES.high[0], RANGES.high[1])
		why.high = "%s metres high, %s metres wide" % [String.num(high, 1), String.num(wide, 1)]
	if out.is_empty() or out.size() == 1 and out.has("front"): # a tower alone can be anything
		return {}
	out.name = Gate.cut(title, 40)
	out.why = why
	return out


static func _metres(text: String, what: String) -> float:
	var r := RegEx.create_from_string("(\\d{1,4}(?:[.,]\\d+)?)[ -]?(m|metres?|meters?|ft|feet|foot)\\b(?: \\([^)]{1,20}\\))? " + what)
	var hit := r.search(text)
	if hit == null:
		return 0.0
	return hit.get_string(1).replace(",", ".").to_float() * (0.3048 if hit.get_string(2).begins_with("f") else 1.0)


## A picture of anything: what stands out against its sky becomes a skyline, and its colors become walls, trim and roof.
static func see(picture: Image, title: String) -> Dictionary:
	if picture == null or picture.is_empty():
		return {}
	var p := picture.duplicate() as Image
	if p.is_compressed():
		p.decompress()
	p.convert(Image.FORMAT_RGBA8)
	p.resize(48, 48, Image.INTERPOLATE_LANCZOS)
	var sky := Vector3.ZERO
	for x in 48:
		var c := p.get_pixel(x, 0 if x % 2 == 0 else 1)
		sky += Vector3(c.r, c.g, c.b) / 48.0
	var tops: Array[float] = []
	var seen := []                # [color as vector, how high up]
	for x in 48:
		var top := 48
		for y in 47:
			var c := p.get_pixel(x, y)
			var d := p.get_pixel(x, y + 1)
			if c.a > 0.5 and Vector3(c.r, c.g, c.b).distance_to(sky) > 0.22 and Vector3(d.r, d.g, d.b).distance_to(sky) > 0.22:
				top = y
				break
		tops.append(1.0 - top / 48.0)
		for y in range(top, 46, 2):
			var c := p.get_pixel(x, y)
			seen.append([Vector3(c.r, c.g, c.b), 1.0 - y / 48.0])
	if seen.size() < 60:
		return {}
	var out := {"name": Gate.cut(title, 40), "why": {"colors": "its colors"}, "colors": _four_colors(seen)}
	var low := 1.0
	var tall := 0.0
	for t in tops:
		low = minf(low, t)
		tall = maxf(tall, t)
	if tall - low > 0.12 and tall < 0.98:
		var line := []
		for i in 12:
			var most := 0.0
			for k in 4:
				most += tops[i * 4 + k] * 0.25
			line.append(snappedf((most - low) / (tall - low), 0.01))
		out.roof = "skyline"
		out.skyline = line
		out.steep = clampf((tall - low) * 1.3, 0.3, 1.1)
		out.why.roof = "the line it makes against the sky"
	return out


## Wall, trim, roof and accent out of everything seen: what there is most of, the lightest, what is at the top, the strongest.
static func _four_colors(seen: Array) -> Array:
	var heaps := {}
	for row: Array in seen:
		var key := Vector3i((row[0] * 5.0).round())
		var h: Array = heaps.get_or_add(key, [0, Vector3.ZERO, 0.0])
		h[0] += 1
		h[1] += row[0]
		h[2] += row[1]
	var all := heaps.values().filter(func(h: Array) -> bool: return h[0] >= seen.size() * 0.015)
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var colors := all.map(func(h: Array) -> Color: return Color(h[1].x / h[0], h[1].y / h[0], h[1].z / h[0]))
	var pick := [0, 0, 0, 0]
	for i in all.size():
		if colors[i].v - colors[i].s * 0.4 > colors[pick[1]].v - colors[pick[1]].s * 0.4:
			pick[1] = i
		if all[i][2] / all[i][0] > all[pick[2]][2] / all[pick[2]][0] and i > 0 or pick[2] == 0:
			pick[2] = i
		if colors[i].s * colors[i].v > colors[pick[3]].s * colors[pick[3]].v:
			pick[3] = i
	return pick.map(func(i: int) -> String: return quiet(colors[i]).to_html(false))


## Buildings stay in the background, whatever color they have.
static func quiet(c: Color) -> Color:
	return Color.from_ok_hsl(c.ok_hsl_h, minf(c.ok_hsl_s, 0.5), clampf(c.ok_hsl_l, 0.34, 0.84))


## A manner with something new in it. much: how much of the new, 0 to 1.
static func with(base: Dictionary, new: Dictionary, much: float, rng: RandomNumberGenerator) -> Dictionary:
	var out := base.duplicate(true)
	for field: String in new:
		if RANGES.has(field) and out.has(field):
			out[field] = lerpf(out[field], new[field], much)
		elif field == "colors":
			for i in 4:
				if new.colors[i] != "":
					out.colors[i] = Color(str(out.colors[i])).lerp(Color(str(new.colors[i])), maxf(much, 0.5)).to_html(false)
		elif (LISTS.has(field) or field == "skyline") and rng.randf() < much + 0.25:
			out[field] = new[field]
	if out.roof == "skyline" and not out.has("skyline"):
		out.roof = "gable"
	if new.get("name", "") != "":
		out.from = new.name
	return out


## Nothing broken comes in from a save.
static func is_sound(m: Variant) -> bool:
	if not m is Dictionary or not m.get("colors") is Array or m.colors.size() != 4 or not m.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c)):
		return false
	m.merge({"green": 0.3, "garden": "wild", "tree": "round", "layout": "village"}) # from before he knew about gardens and cities
	for field: String in LISTS:
		if not LISTS[field].has(m.get(field)):
			return false
	for field: String in RANGES:
		if not (m.get(field) is float or m.get(field) is int) or not is_finite(m[field]):
			return false
		m[field] = clampf(m[field], RANGES[field][0], RANGES[field][1])
	if m.roof == "skyline" and not (m.get("skyline") is Array and m.skyline.size() == 12 and m.skyline.all(func(v: Variant) -> bool: return v is float or v is int)):
		return false
	m.bond = int(m.get("bond", 1))
	return true


## In a few words, for his log.
static func told(m: Dictionary) -> String:
	var roof: String = {"gable": "a pointed roof", "hip": "a roof with four sides", "dome": "a dome", "barrel": "a round roof", "pagoda": "a roof that curls up", "saw": "a roof like a saw", "butterfly": "a roof like two wings", "flat": "a flat roof", "open": "only beams on top", "skyline": "a roof like the line in that picture"}[m.roof]
	var ways: String = {"square": "straight doors", "arch": "arches", "pointed": "pointed arches", "round": "a round door"}[m.opening]
	return "%s and %s" % [roof, ways]
