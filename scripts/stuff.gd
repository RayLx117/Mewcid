class_name Stuff
extends RefCounted
## What something is made of. A page says so in passing ("a marble is a small ball made of glass"), and then the thing
## here is as heavy, as bouncy, as slippery and as easily broken as that. One feels it on the small ones that fall out
## when it's touched, and in every test with small copies of it.
## {"of": what a page called it, "heavy": g/cm3, "bounce": 0 to 1, "grip": 0 to 1, "breaks": 0 to 1, "rings": 0 to 1}

const RANGES := {"heavy": [0.00005, 23.0], "bounce": [0.0, 0.95], "grip": [0.0, 1.0], "breaks": [0.0, 1.0], "rings": [0.0, 1.0]}
const AIR := 0.0012            # lighter than this goes up
## What the words mean, for what a page doesn't say itself: heavy, bounce, grip, breaks, rings.
const KNOWN := {
	"glass|crystal|quartz|obsidian": [2.5, 0.25, 0.35, 0.9, 0.9],
	"ice|frozen water": [0.92, 0.15, 0.03, 0.7, 0.4],
	"porcelain|ceramics?|clay|earthenware|stoneware|terracotta": [2.3, 0.15, 0.5, 0.85, 0.6],
	"egg ?shell|sugar|chalk|biscuit": [1.6, 0.05, 0.6, 0.95, 0.1],
	"stone|rock|granite|marble|limestone|sandstone|basalt|brick|concrete": [2.6, 0.12, 0.7, 0.15, 0.2],
	"gold|platinum": [19.3, 0.08, 0.45, 0.0, 0.7],
	"lead": [11.3, 0.02, 0.6, 0.0, 0.1],
	"silver|copper|bronze|brass": [9.0, 0.2, 0.45, 0.0, 1.0],
	"iron|steel|metal|tin|nickel": [7.8, 0.3, 0.45, 0.0, 0.85],
	"aluminium|aluminum|titanium": [2.8, 0.25, 0.45, 0.0, 0.7],
	"cork|balsa": [0.2, 0.45, 0.75, 0.0, 0.0],
	"wood|wooden|timber|bamboo|oak|pine|ebony": [0.65, 0.3, 0.6, 0.0, 0.25],
	"rubber|latex|silicone": [1.1, 0.88, 0.95, 0.0, 0.0],
	"plastic|nylon|vinyl|celluloid": [1.1, 0.55, 0.4, 0.0, 0.15],
	"foam|sponge|polystyrene|marshmallow": [0.05, 0.4, 0.9, 0.0, 0.0],
	"wool|cotton|cloth|fabric|silk|felt|fur|linen|yarn|feathers?": [0.15, 0.08, 0.9, 0.0, 0.0],
	"paper|cardboard|papier-mache": [0.3, 0.12, 0.6, 0.0, 0.0],
	"leather": [0.9, 0.2, 0.8, 0.0, 0.0],
	"jelly|gelatine?|gel": [1.05, 0.7, 0.3, 0.0, 0.0],
	"wax|soap|butter|chocolate|cheese|dough|bread": [0.95, 0.08, 0.4, 0.1, 0.0],
	"bone|horn|ivory|shell|coral": [1.8, 0.25, 0.5, 0.2, 0.4],
	"helium|hydrogen|hot air": [0.0002, 0.7, 0.4, 0.0, 0.0],
}
const DENSE := {"g/cm3": 1.0, "g/cm³": 1.0, "g/ml": 1.0, "g/cc": 1.0, "grams per cubic centimetre": 1.0, "grams per cubic centimeter": 1.0, "kg/m3": 0.001, "kg/m³": 0.001, "kilograms per cubic metre": 0.001, "kilograms per cubic meter": 0.001}


# --- Reading -------------------------------------------------------------------------------

static func in_text(title: String, text: String) -> Dictionary:
	var out := {}
	var word := []
	var name := Reader._match("^[\\w' -]+$", title)
	# Only what is said of the thing itself: "Marbles are made of glass", not that somebody somewhere made something.
	var it := "(?:\\b%ss?\\b|\\bit|\\bthey|\\bthese)" % title.to_lower().trim_suffix("s") if name else "(?:\\bit|\\bthey)"
	for hit in RegEx.create_from_string("(?i)%s\\b[^.\\n]{0,80}?\\b(?:made|built|carved|cast|woven|formed|moulded|molded|blown|composed|consists?|filled)\\b(?: \\w+){0,3}? (?:of|from|out of|with|in) ([^.\\n]{2,70})" % it).search_all(text.left(20000)):
		if Reader._match("(?i)\\b(?:not|never|no longer|instead of|rather than)\\b", hit.get_string()) == null:
			word = _word_in("\\b(?:%s)\\b", hit.get_string(1))
			if not word.is_empty():
				break
	if word.is_empty():
		word = _word_in("^(?:%s)$", title.strip_edges())
	if not word.is_empty():
		var v: Array = KNOWN[word[1]]
		out = {"of": word[0].to_lower(), "heavy": v[0], "bounce": v[1], "grip": v[2], "breaks": v[3], "rings": v[4]}
	# What the page measured itself counts more.
	var hit := Reader._match("(?i)\\bdensity\\b[^.\\n]{0,50}?(\\d[\\d,]*(?:\\.\\d+)?) ?(g/cm3|g/cm³|g/ml|g/cc|grams per cubic centimet(?:re|er)|kg/m3|kg/m³|kilograms per cubic met(?:re|er))", text)
	if hit:
		var heavy := Reader._figure(hit.get_string(1)) * float(DENSE.get(hit.get_string(2).to_lower(), 0.0))
		if heavy >= RANGES.heavy[0] and heavy <= RANGES.heavy[1]:
			if out.is_empty():
				out = {"of": "", "bounce": 0.15, "grip": 0.6, "breaks": 0.0, "rings": 0.1}
			out.heavy = heavy
	if not out.is_empty():
		if LawField._count("brittle|fragile|shatters?", text) >= 1:
			out.breaks = maxf(out.breaks, 0.8)
		if LawField._count("slippery|slick", text) >= 1:
			out.grip = minf(out.grip, 0.05)
	return out


## The material that is named first: [the word, which of KNOWN], or nothing.
static func _word_in(how: String, text: String) -> Array:
	var best := []
	var first := 1 << 20
	for words: String in KNOWN:
		var hit := Reader._match("(?i)" + how % words, text)
		if hit and hit.get_start() < first:
			first = hit.get_start()
			best = [hit.get_string(), words]
	return best


static func is_sound(d: Variant) -> bool:
	if not d is Dictionary or d.size() != RANGES.size() + 1 or not d.get("of") is String or d.of.length() > 24:
		return false
	return RANGES.keys().all(func(key: String) -> bool: return d.get(key) is float and d[key] >= RANGES[key][0] and d[key] <= RANGES[key][1])


## "it's glass: it rings, and it breaks"
static func told(d: Dictionary) -> String:
	var does := PackedStringArray()
	if d.heavy < AIR:
		does.append("it's lighter than air")
	elif d.heavy > 6.0:
		does.append("it's heavy")
	elif d.heavy < 0.4:
		does.append("it weighs almost nothing")
	if d.bounce > 0.6:
		does.append("it bounces")
	if d.grip < 0.1:
		does.append("it slides away")
	if d.breaks > 0.6:
		does.append("it breaks")
	elif d.rings > 0.6:
		does.append("it rings")
	if does.is_empty():
		does.append("it falls with a thud")
	return ("it's %s: " % d.of if d.of != "" else "") + " and ".join(does)


# --- Being it ------------------------------------------------------------------------------

## Makes a loose thing behave like that. big: how many cubic metres it takes up, about.
static func give(body: RigidBody3D, d: Dictionary, big: float) -> void:
	body.mass = clampf(big * d.heavy * 25.0, 0.05, 40.0) # they are hollow, or nobody could push one
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = d.bounce
	body.physics_material_override.friction = d.grip
	body.linear_damp = 0.1 if d.heavy > 0.4 else (0.6 if d.heavy > AIR else 1.2)
	if d.heavy < AIR:
		body.gravity_scale = -0.12
	elif d.heavy < 0.12:
		body.gravity_scale = 0.45


## How it sounds when it hits something.
static func sound(sounds: Sounds, at: Vector3, d: Dictionary, hard: float) -> void:
	if d.rings > 0.3:
		sounds.note(at, {"wood": 0.0 if d.rings > 0.6 else 0.5, "bright": 1.0, "low": 12 if d.heavy < 4.0 else 0, "long": snappedf(lerpf(0.25, 1.1, d.rings), 0.25)}, Sounds.in_scale(randi() % 6), 0.0, clampf(hard * 0.6, 0.08, 0.6))
	else:
		sounds.step(at, clampf(hard * clampf(d.heavy, 0.3, 1.5), 0.05, 1.0), clampf(hard, 0.15, 0.9))
