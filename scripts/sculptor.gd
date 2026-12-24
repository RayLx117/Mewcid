class_name Sculptor
extends RefCounted
## Something it likes and has no shape for. It tries to make one anyway, before it settles for a painting:
##  0. from a model of it that somebody made for everyone (model_shelf.gd),
##  1. from a picture, if the thing stands clear in it,
##  2. from the shape it is most like, bent and added to. The small model says which (brain.gd),
##  3. from the first word in what it read that has a shape,
##  4. from the picture as it is, with the light parts standing out.
## What comes out is a card like any other, so it can be built, drawn, acted and dreamed about.

const TINTS := {"red": "d8504a", "orange": "e08a45", "yellow": "e6c34f", "green": "62a860", "dark green": "3c6b4a", "blue": "4f7fd0", "light blue": "8cc4e4", "purple": "8e66c4", "pink": "e69ab8", "brown": "8a6248", "tan": "cdb089", "white": "ece6da", "grey": "8f929c", "black": "34303c", "gold": "d9ae4e", "silver": "b9c1cc", "teal": "4aa39c"}
const SHAPES := ["box", "ball", "cone", "tube"]
const NOT_A_SHAPE := ["idea", "knot", "spiral", "blocks"]
const REMEMBERS := 300            # of those it gave up on

static var gave_up := {}          # what couldn't be made round, so it isn't tried over and over


static var made_after := {}       # name -> the picture it was made after, only in practice mode

## Is there any sense in trying?
static func could_try(title: String, what: String) -> bool:
	var name := title.to_lower()
	return title.length() in range(3, 41) and Cards.named(title) == "" and not Cards.can_make(name) and not gave_up.has(name) and Gate.kind_words(title + ". " + what) and Roller.is_something({"name": title, "is": what})


## picture: a piece of the page, or null. done gets the name it can be made by, or "" when nothing worked.
static func attempt(world: World, who: String, title: String, what: String, text: String, picture: Image, done: Callable) -> void:
	var clean := Gate.plain(Gate.opening(title, text))
	var model := ModelShelf.find(title, what, world.rng)
	if model.is_empty():
		model = ModelShelf.find_like(title, what if what != "" else Surfing.meaning(clean, title), world.rng)
	if not model.is_empty():
		ModelShelf.bring(world, model, title, func(solid: Dictionary) -> void:
			var name := as_model(title, what, clean, solid)
			if name != "":
				done.call(name)
			else:
				_by_itself(world, who, title, what, clean, picture, done))
		return
	_by_itself(world, who, title, what, clean, picture, done)


static func _by_itself(world: World, who: String, title: String, what: String, clean: String, picture: Image, done: Callable) -> void:
	var work := func() -> Dictionary: return ShapeReader.from_picture(picture, title) if picture else {}
	var then := func(solid: Dictionary) -> void:
		var name := _as_card(title, what, clean, solid)
		if name != "":
			_remember_picture(name, picture)
			done.call(name)
			return
		world.brain.ask(who, asked(title, what, clean), form(), func(answer: Dictionary) -> void:
			var got := _as_card(title, what, clean, from_answer(answer, title))
			if got == "":
				got = _as_card(title, what, clean, from_words(title, what + ". " + clean, picture))
			if got != "" or picture == null:
				_finish(title, got, done)
				return
			_aside(func() -> Dictionary: return ShapeReader.relief_of(picture, title), func(flat: Dictionary) -> void:
				_finish(title, _as_card(title, what, clean, flat), done)))
	_aside(work, then)


static func _remember_picture(name: String, picture: Image) -> void:
	if SurfTest.is_wanted():
		made_after[name] = picture


static func _finish(title: String, name: String, done: Callable) -> void:
	if name == "":
		if gave_up.size() > REMEMBERS:
			gave_up.clear()
		gave_up[title.to_lower()] = true
	done.call(name)


## Takes a moment, so it's worked out on the side.
static func _aside(work: Callable, then: Callable) -> void:
	if Services.pretend:
		then.call(work.call())
	else:
		WorkerThreadPool.add_task(func() -> void: then.bind(work.call()).call_deferred())


## The same, but it may know the thing already, only not how it really looks.
static func as_model(title: String, what: String, clean: String, solid: Dictionary) -> String:
	var known := Cards.named(title)
	if known == "":
		return _as_card(title, what, clean, solid)
	if solid.is_empty() or not wants_model(known):
		return known
	var card: Dictionary = Cards.of(known).duplicate(true)
	var form := form_of(solid)
	if form == "" or solid.get("colors", []).size() != 6:
		return known
	card.colors = solid.colors.duplicate()
	card.vision = {"how": Vision.YOURS, "base": known, "form": form, "colors": card.colors.duplicate()}
	if Cards.is_sound(card) and Design.from_recipe(Vision.build(card.vision, known)).problem == "":
		Cards.learn(card)
	return known


## It knew only roughly what such a thing looks like, and has seen this one in a picture now. Every part takes the color that is at that
## place in the picture, and all of it gets as long or as tall as it is there. solid: the picture in cubes, see ShapeReader.from_picture.
static func after_picture(name: String, solid: Dictionary) -> bool:
	var card: Dictionary = Cards.of(name).duplicate(true)
	if solid.is_empty() or not card.has("colors") or card.has("vision") or card.plan in NOT_A_SHAPE:
		return false
	var there := Design.from_recipe(Design.mended(solid))
	var mine := Design.from_recipe(Design.mended(Cards.rough(name, card.plan, card.colors)))
	if there.problem != "" or mine.problem != "":
		return false
	var its := from_the_side(there)
	var own := from_the_side(mine)
	var turned := {}
	for p: Vector2i in its:
		turned[Vector2i(SIDE - 1 - p.x, p.y)] = its[p]
	if alike(own, turned) > alike(own, its): # it looks the other way
		its = turned
	var tints: Array = solid.colors.map(func(c: Variant) -> Color: return Color(str(c)))
	var same := alike(own, its)
	if same >= 0.45:
		var sums := {}
		for p: Vector2i in own:
			if its.has(p):
				var sum: Array = sums.get_or_add(own[p], [Color(0, 0, 0), 0])
				sum[0] += tints[its[p]]
				sum[1] += 1
		for slot: int in sums:
			if sums[slot][1] >= (4 if slot == 5 else 2): # an eye is too small to be sure
				var c: Color = sums[slot][0] / sums[slot][1]
				card.colors[slot] = Color(c.r, c.g, c.b).to_html(false)
		var longer: float = (float(there.size.x) / there.size.y) / maxf(float(mine.size.x) / mine.size.y, 0.05)
		var by := clampf(sqrt(longer), 0.72, 1.38)
		card.stretch = [snappedf(by, 0.01), snappedf(1.0 / by, 0.01), card.stretch[2]]
	else: # from the front, or from above: then it only knows what colors there are, and of which the most
		var most := func(of: Dictionary) -> Array:
			var many := {}
			for p: Vector2i in of:
				many[of[p]] = many.get(of[p], 0) + 1
			var all := many.keys()
			all.sort_custom(func(a: int, b: int) -> bool: return many[a] > many[b])
			return all
		var from: Array = most.call(its)
		var to: Array = most.call(own)
		for i in mini(mini(from.size(), to.size()), 3):
			card.colors[to[i]] = tints[from[i]].to_html(false)
	if not Cards.is_sound(card) or Design.from_recipe(Design.mended(Cards.rough(name, card.plan, card.colors, Vector3(card.stretch[0], card.stretch[1], card.stretch[2])))).problem != "":
		return false
	Cards.learn(card)
	return true


const SIDE := 14

## What one sees of it from the side it shows, in a field of 14 by 14: spot -> number of the color in front.
static func from_the_side(d: Design) -> Dictionary:
	var front := {}
	var out := {}
	for c: Vector3i in d.cells:
		var p := Vector2i(clampi(int((c.x - d.low.x) * SIDE / maxi(d.size.x, 1)), 0, SIDE - 1), clampi(int((c.y - d.low.y) * SIDE / maxi(d.size.y, 1)), 0, SIDE - 1))
		if not front.has(p) or c.z < front[p]:
			front[p] = c.z
			out[p] = d.cells[c]
	return out


## How much of both outlines is the same, 0 to 1.
static func alike(a: Dictionary, b: Dictionary) -> float:
	var both := 0
	for p: Vector2i in a:
		both += int(b.has(p))
	return float(both) / maxi(a.size() + b.size() - both, 1)


## It only knows roughly what kind of shape that has.
static func wants_model(name: String) -> bool:
	return not Cards.is_born(name) and not Cards.of(name).has("vision")


## In cubes, as it can be remembered. "" if there's nothing in it.
static func form_of(solid: Dictionary) -> String:
	var d := Design.from_recipe(Design.mended(solid))
	if d.problem != "":
		return ""
	var form := Design.packed(d.cells)
	return form if form.length() <= 19900 else Design.packed(d.scaled(0.75)) # too fine to be remembered


static func _as_card(title: String, what: String, clean: String, solid: Dictionary) -> String:
	if solid.is_empty():
		return ""
	var recipe := Design.mended(solid)
	var colors: Array = recipe.get("colors", [])
	var form := form_of(solid)
	if form == "":
		return ""
	if clean.contains(title.to_lower()) or (title.contains(" ") and title.substr(1) == title.substr(1).to_lower()): # Written like this on top of a page, but not a name
		title = title.to_lower()
	var card := Reader.card(title, solid.get("plan", "idea"), [], what, clean)
	if colors.size() == 6:
		card.colors = colors.duplicate()
	card.vision = {"how": Vision.YOURS, "base": card.name, "form": form, "colors": card.colors.duplicate()}
	if not Cards.is_sound(card) or Cards.can_make(card.name) or Design.from_recipe(Vision.build(card.vision, card.name)).problem != "":
		return ""
	Cards.learn(card)
	return card.name


# --- With the small model ------------------------------------------------------------------

static func asked(title: String, what: String, clean: String) -> String:
	return "You want to build a small statue of \"%s\"%s out of blocks, and you have never built one.\n%s\nWhich of the shapes you know comes closest to how it looks? If it can't be seen, like a feeling or an activity, take the thing people think of first. Say how it differs: taller, wider or deeper than that shape (1 is the same, 0.5 half, 2 double), its three main colors, and up to 6 parts to add. For the parts: the statue stands on the ground at x 0, y 0, z 0, it is about 16 wide and 18 tall, y goes up, the front is at z -6. \"both\" puts the part on both sides." % [title, " (%s)" % what if what != "" else "", Gate.cut(clean, 500)]


static func form() -> Dictionary:
	var number := func(low: float, high: float) -> Dictionary: return {"type": "integer", "minimum": low, "maximum": high}
	var tint := {"enum": TINTS.keys()}
	return {"type": "object", "required": ["like", "tall", "wide", "deep", "colors", "parts"], "properties": {
		"like": {"enum": shapes()},
		"tall": {"enum": [0.5, 0.75, 1, 1.25, 1.5, 2]}, "wide": {"enum": [0.5, 0.75, 1, 1.25, 1.5, 2]}, "deep": {"enum": [0.5, 0.75, 1, 1.25, 1.5, 2]},
		"colors": {"type": "array", "minItems": 3, "maxItems": 3, "items": tint},
		"parts": {"type": "array", "maxItems": 6, "items": {"type": "object", "additionalProperties": false, "required": ["shape", "x", "y", "z", "w", "h", "d", "color", "both"], "properties": {
			"shape": {"enum": SHAPES}, "x": number.call(-12, 12), "y": number.call(0, 26), "z": number.call(-10, 10), "w": number.call(1, 16), "h": number.call(1, 16), "d": number.call(1, 16), "color": number.call(0, 5), "both": {"type": "boolean"}}}}}}


static func shapes() -> Array:
	return BodyPlans.PLANS.keys().filter(func(p: String) -> bool: return not p in NOT_A_SHAPE)


## Whatever it said, only what makes sense is taken. {} if it didn't name a shape.
static func from_answer(answer: Dictionary, title: String) -> Dictionary:
	if not answer.get("like") is String or not BodyPlans.has(answer.like):
		return {}
	var tints: Array = answer.get("colors") if answer.get("colors") is Array else []
	tints = tints.filter(func(t: Variant) -> bool: return t is String and TINTS.has(t)).map(func(t: String) -> String: return TINTS[t])
	var colors := _six(tints, title.hash())
	var by := Vector3(_near(answer.get("wide")), _near(answer.get("tall")), _near(answer.get("deep")))
	var out := BodyPlans.recipe(title, answer.like, colors, by, title.hash())
	out.plan = answer.like
	var bare: Dictionary = out.duplicate(true)
	if answer.get("parts") is Array:
		for p: Variant in answer.parts.slice(0, 6):
			if not p is Dictionary or not p.get("shape") in SHAPES or not ["x", "y", "z", "w", "h", "d"].all(func(k: String) -> bool: return (p.get(k) is float or p.get(k) is int) and is_finite(p[k])):
				continue
			out.parts.append({"shape": p.shape, "at": [clampi(int(p.x), -12, 12), clampi(int(p.y), 0, 26), clampi(int(p.z), -10, 10)], "size": [clampi(int(p.w), 1, 16), clampi(int(p.h), 1, 16), clampi(int(p.d), 1, 16)], "color": clampi(int(p.color), 0, 5) if p.get("color") is float or p.get("color") is int else 1, "mirror": p.get("both") == true and int(p.x) != 0})
	var fixed := Design.mended(out)
	return fixed if Design.from_recipe(fixed).problem == "" else bare # the parts didn't work out


static func _near(v: Variant) -> float:
	return clampf(float(v), 0.5, 2.0) if (v is float or v is int) and is_finite(v) else 1.0


static func _six(tints: Array, twist: int) -> Array:
	if tints.is_empty():
		return Reader.colors("idea", "", twist)
	var out := []
	for i in 6:
		var c := Color(str(tints[i % tints.size()]))
		out.append((c if i < tints.size() else (c.darkened(0.22) if i % 2 else c.lightened(0.2))).to_html(false))
	return out


# --- Without ------------------------------------------------------------------------------

## The first thing with a shape in what it read. "Bird feeding" becomes a bird, "latte art" a cup.
static func from_words(title: String, text: String, picture: Image) -> Dictionary:
	for from: String in [title, text.left(420)]:
		for word in Gate.plain(from).to_lower().replace("-", " ").replace(",", " ").replace(".", " ").replace("(", " ").replace(")", " ").split(" ", false):
			var plan: String = Reader.plan_of_word(word)
			if plan != "" and BodyPlans.has(plan) and not plan in NOT_A_SHAPE:
				var colors: Array = Reader.colors_of_picture(picture) if picture else Reader.colors(plan, title + " " + text.left(500), title.hash())
				var by := Reader.stretch(plan, text.left(500), title.hash())
				var out := BodyPlans.recipe(title, plan, colors, Vector3(by[0], by[1], by[2]), title.hash())
				out.plan = plan
				return out
	return {}
