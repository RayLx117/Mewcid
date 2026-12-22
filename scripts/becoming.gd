class_name Becoming
extends RefCounted
## What turns into what. A page says a caterpillar turns into a butterfly, or an acorn grows into an oak. A thing here
## can do that, too: it starts over as an egg, and then it takes its time, also while the game is closed.
## Only data: {"stages": [words], "own": which of them is the thing itself, "days": how long it takes out there, "because"}.

const MOST := 6
## Beginnings and in-betweens that have no page of their own most of the time: what they look like. "plan": a body it
## knows, or parts of its own. size: how big, against the grown one.
const FORMS := {
	"egg": {"size": 0.36, "parts": [{"shape": "ball", "at": [0, 0, 0], "size": [9, 12, 9], "color": 4}, {"shape": "ball", "at": [2, 7, 2], "size": [5, 3, 6], "color": 0}]},
	"seed": {"size": 0.26, "parts": [{"shape": "ball", "at": [0, 0, 0], "size": [9, 7, 7], "color": 3}, {"shape": "cone", "at": [0, 6, 0], "size": [5, 4, 5], "color": 0}]},
	"cocoon": {"size": 0.5, "parts": [{"shape": "tube", "at": [0, 0, 0], "size": [5, 2, 5], "color": 3}, {"shape": "ball", "at": [0, 1, 0], "size": [9, 15, 9], "color": 3}, {"shape": "tube", "at": [0, 6, 0], "size": [10, 2, 10], "color": 4}, {"shape": "tube", "at": [0, 10, 0], "size": [9, 1, 9], "color": 0}]},
	"sprout": {"size": 0.42, "parts": [{"shape": "ball", "at": [0, 0, 0], "size": [9, 3, 9], "color": 3}, {"shape": "tube", "at": [0, 2, 0], "size": [3, 10, 3], "color": 1}, {"shape": "ball", "at": [3, 9, 0], "size": [8, 4, 5], "color": 4}, {"shape": "ball", "at": [-3, 11, 0], "size": [8, 4, 5], "color": 2}]},
	"bud": {"size": 0.7, "parts": [{"shape": "ball", "at": [0, 0, 0], "size": [7, 3, 7], "color": 3}, {"shape": "tube", "at": [0, 2, 0], "size": [3, 13, 3], "color": 1}, {"shape": "ball", "at": [0, 13, 0], "size": [7, 9, 7], "color": 0}]},
	"larva": {"size": 0.75, "parts": [{"shape": "ball", "at": [-8, 0, 0], "size": [7, 7, 7], "color": 0}, {"shape": "ball", "at": [-3, 1, 0], "size": [7, 8, 7], "color": 1}, {"shape": "ball", "at": [2, 1, 0], "size": [7, 8, 7], "color": 2}, {"shape": "ball", "at": [6, 1, 0], "size": [7, 7, 7], "color": 1}, {"shape": "ball", "at": [9, 3, 0], "size": [8, 9, 8], "color": 4}, {"shape": "box", "at": [1, 0, 0], "size": [19, 2, 5], "color": 3}]},
	"tadpole": {"size": 0.4, "plan": "fish"},
	"nymph": {"size": 0.5, "plan": "insect"},
}
const SAME := {"pupa": "cocoon", "chrysalis": "cocoon", "imago": "adult", "seedling": "sprout", "sapling": "sprout", "shoot": "sprout", "caterpillar": "larva", "maggot": "larva", "grub": "larva", "polliwog": "tadpole", "froglet": "frog", "acorn": "seed", "kernel": "seed", "grain": "seed", "nut": "seed", "spore": "seed", "embryo": "egg", "roe": "egg", "mature": "adult", "maturity": "adult", "grown": "adult", "bulb": "seed", "blossom": "flower"}
const TURNS := "(?:hatch(?:es)? into|(?:turn|grow|develop|mature|transform|change|metamorphose|ripen|evolve)s? (?:slowly |later |finally |fully )?into|becomes?|grows? up to be)"
const NOT_SO := "(?i)\\b(?:not|never|people|human|company|city|town|war|king|queen|world|popular|famous|extinct|language)\\b"


## What a page says about how its thing comes to be, or {}.
static func in_text(title: String, text: String) -> Dictionary:
	var own := title.to_lower().get_slice(" (", 0)
	own = Bond.one(own.get_slice(" ", own.get_slice_count(" ") - 1))
	var chain := []
	var because := ""
	var days := 0.0
	var turns := {}
	var last := ""
	for s in Life.sentences(text.left(9000)):
		if s.length() < 14 or s.length() > 320 or Reader._match(NOT_SO, s) or not Gate.kind_words(s):
			continue
		var low := s.to_lower()
		var listed := Reader._match("\\b(?:stages?|phases?)\\b(?: of (?:its|their|the)? ?(?:life|growth|development|life cycle|metamorphosis))?[^.:;]{0,24}?(?::|,| are| of|\u2014| -|include)? (.{8,140})", low)
		if listed and chain.is_empty():
			var found := _names_in(listed.get_string(1), own)
			if found.size() >= 3:
				chain = found
				because = s
		var from := Reader._match("(.*?)\\b" + TURNS + " (.{3,60})", low)
		if from:
			var a := _names_in(from.get_string(1), own)
			var b := _names_in(from.get_string(2), own)
			var hatched := Reader._match("\\bhatch(?:es)? from (.{3,40})", low)
			if hatched:
				var e := _names_in(hatched.get_string(1), own)
				var who := _names_in(low.left(hatched.get_start()), own)
				if not e.is_empty() and not who.is_empty() and e[0] != who[-1]:
					turns[e[0]] = who[-1]
					a = who
			if not b.is_empty():
				var start: String = a[-1] if not a.is_empty() else last
				if start != "" and start != b[0]:
					turns[start] = b[0]
					last = b[0]
					because = s if because == "" else because
		if days <= 0.0:
			days = _days_in(low)
	if chain.is_empty() and not turns.is_empty():
		var first := ""
		for a: String in turns:
			if not turns.values().has(a):
				first = a
				break
		while first != "" and not chain.has(first) and chain.size() < MOST:
			chain.append(first)
			first = turns.get(first, "")
	if chain.has("adult"):
		chain = chain.slice(0, chain.find("adult"))
		chain.append(own)
	if chain.size() > 1 and not chain.has(own) and Reader._nouns.get(own, "").get_slice("|", 0) == chain[-1]:
		chain[-1] = own # a tulip is a flower
	if chain.size() < 2 or not chain.has(own):
		return {}
	chain = chain.slice(maxi(chain.find(own) - MOST + 1, 0), chain.find(own) + 1) if chain.find(own) > 0 else chain.slice(0, MOST)
	return {"stages": chain, "own": own, "days": days, "because": because.left(200)}


## The things named there that it can picture, in order.
static func _names_in(text: String, own: String) -> Array:
	Reader._begin()
	var out := []
	for w in Gate.plain(text).replace(",", " ").replace(".", " ").replace(";", " ").replace("-", " ").split(" ", false):
		var word: String = {"larvae": "larva", "pupae": "pupa", "chrysalises": "chrysalis", "chrysalides": "chrysalis"}.get(w, w if SAME.has(w) or FORMS.has(w) else Bond.one(w))
		var same: String = SAME.get(word, word)
		if word == own or FORMS.has(same) or same == "adult" or (Reader._nouns.has(word) and not word in Bond.VAGUE):
			word = "adult" if same == "adult" else word
			if not out.has(word):
				out.append(word)
	return out.slice(0, MOST)


static func _days_in(s: String) -> float:
	var hit := Reader._match("(?:takes?|lasts?|after|within|for)(?: \\w+){0,2} (\\d+)(?: ?(?:to|-|\u2013) ?\\d+)? (hour|day|week|month|year)s?\\b", s)
	return clampf(float(hit.get_string(1)) * {"hour": 0.042, "day": 1.0, "week": 7.0, "month": 30.0, "year": 365.0}[hit.get_string(2)], 0.0, 40000.0) if hit else 0.0


static func is_sound(b: Variant) -> bool:
	return b is Dictionary and b.get("stages") is Array and b.stages.size() >= 2 and b.stages.size() <= MOST and b.stages.all(func(w: Variant) -> bool: return w is String and w.length() >= 2 and w.length() <= 30 and Gate.kind_words(w)) and b.get("own") is String and b.stages.has(b.own) and (b.get("days") is float or b.get("days") is int) and b.get("because") is String and b.because.length() <= 200


## The same on a thing that is at it.
static func is_going(b: Variant) -> bool:
	return is_sound(b) and (b.get("at") is float or b.get("at") is int) and b.at >= 0 and b.at < b.stages.size() and (b.get("next") is float or b.get("next") is int) and b.get("whole") is Dictionary and b.whole.has("name") and b.get("colors") is Array and b.colors.size() == 6


## How long one stage takes here, in seconds. Slow things take longer, but nobody has a hundred years.
static func span(b: Dictionary) -> float:
	return clampf(700.0 + 420.0 * log(1.0 + float(b.days)), 700.0, 5200.0)


## What it's called while it is one of these. "a butterfly egg", "a caterpillar"
static func name_at(b: Dictionary, at: int) -> String:
	var word: String = b.stages[at]
	if word == b.own:
		return b.whole.name
	return "%s %s" % [b.whole.name, word] if FORMS.has(word) or word in ["pupa", "seedling", "bulb"] else word


## Its shape at that point, never bigger than the grown one.
static func shape_at(b: Dictionary, at: int) -> Dictionary:
	var word: String = b.stages[at]
	if name_at(b, at) == b.whole.name:
		return b.whole
	var whole := World.design_of(b.whole)
	var name := name_at(b, at)
	var form: Dictionary = FORMS.get(word, FORMS.get(SAME.get(word, ""), {}))
	var recipe := {}
	var known := Cards.named(word)
	if known != "" and not form.has("parts"):
		recipe = Cards.recipe(known)
	elif form.has("parts"):
		recipe = {"name": name, "parts": form.parts.duplicate(true), "colors": b.colors}
	else:
		Reader._begin()
		recipe = BodyPlans.recipe(name, form.get("plan", Reader._nouns.get(word, "egg|").get_slice("|", 0)), b.colors)
	var design := World.design_of(recipe)
	if design.problem != "":
		return {}
	var cells := {}
	var its_size := design.size
	if (design.size.x < design.size.z) != (whole.size.x < whole.size.z) and design.size.x != design.size.z: # the long way where there's room for it
		for c: Vector3i in design.cells:
			cells[Vector3i(c.z, c.y, -c.x)] = design.cells[c]
		design = Design.new()
		design.cells = cells
		design._finish()
		its_size = design.size
	var most := maxf(maxf(whole.size.x, whole.size.y), whole.size.z)
	var its := maxf(maxf(its_size.x, its_size.y), its_size.z)
	var by: float = most / its * form.get("size", lerpf(0.4, 0.9, float(at) / b.stages.size()))
	by = minf(by, minf((whole.size.x + 2) / float(its_size.x), (whole.size.z + 2) / float(its_size.z)))
	by = maxf(by, 5.0 / its)
	if by < 0.97 or by > 1.03 or not cells.is_empty():
		recipe = {}
		for more: float in [1.0, 1.3, 1.7]: # thin ones can't be that small
			if recipe.is_empty():
				recipe = Design.settled(design.scaled(minf(by * more, 1.6)), name, b.colors)
	return recipe if not recipe.is_empty() and World.design_of(recipe).problem == "" else {}


static func told(b: Dictionary) -> String:
	return "%s, one after the other" % ", then ".join(PackedStringArray(b.stages))
