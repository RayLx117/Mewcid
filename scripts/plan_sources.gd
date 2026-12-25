class_name PlanSources
extends RefCounted
## Everything there is to build one building from: its real outline on the map, a drawn floor plan, a 3D model, what is written about it, a
## picture. Each comes when it comes. ready is called after every one: ready(which, what), and at last ready("", {}).
##
## which: "drawing", "outline", "model", "words", "picture", "shape". what: {"survey"} for measured.gd or {"study"} for raised.gd.

const ORDER := ["drawing", "rooms", "outline", "model", "words", "picture", "shape"] # the best first
const NAMES := {"rooms": "3D model with rooms", "drawing": "floor plan", "outline": "real outline", "model": "3D model", "words": "description", "picture": "picture", "shape": "its shape"}
const FINE := 88                 # cubes along the longest side


## from: as in print_shop.gd. work: how to do something heavy on the side, work.call(does, done).
static func find(world: World, from: Dictionary, work: Callable, ready: Callable) -> void:
	var name: String = from.get("name", "")
	var left := [1]
	var one := func(which: String, what: Dictionary) -> void:
		if not what.is_empty():
			ready.call(which, what)
		left[0] -= 1
		if left[0] == 0:
			ready.call("", {})
	var image: Image = from.get("image")
	var has_name := name.length() > 2 and not name in ["something", "your present"] and Gate.kind_words(name)
	if image:
		left[0] += 2
		work.call(func() -> Array: return [FloorPlan.read(image), Study.see(image, name)], func(plan: Dictionary, study: Dictionary) -> void:
			one.call("drawing", {"survey": plan} if not plan.is_empty() else {})
			one.call("picture", {"study": study} if is_a_study(study) else {}))
	if from.has("at") and world.web.on:
		left[0] += 1
		Footprint.at(world, from.at[0], from.at[1], {}, func(survey: Dictionary) -> void: one.call("outline", {"survey": survey} if not survey.is_empty() else {}))
	elif has_name and world.web.on:
		left[0] += 2
		Footprint.find(world, name, func(survey: Dictionary) -> void: one.call("outline", {"survey": survey} if not survey.is_empty() else {}))
		world.services.ask("article", name, func(got: Dictionary) -> void:
			var study := Study.read(got.get("text", ""), name) if got.has("text") else {}
			one.call("words", {"study": study} if is_a_study(study) else {}))
	if from.get("bytes") is PackedByteArray:
		left[0] += 1
		var bytes: PackedByteArray = from.bytes
		var six := SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false))
		work.call(func() -> Array: return [WalkIn.read(bytes, six)], func(shape: Dictionary) -> void: one.call("rooms", {"survey": shape.merged({"from": "model"})} if not shape.is_empty() else {}))
	if from.get("bytes") is PackedByteArray or from.get("word", false) and world.web.on:
		left[0] += 1
		fine(world, from, work, func(shape: Dictionary) -> void: one.call("model", as_model(shape, name)))
	elif image or not from.get("recipe", {}).is_empty():
		left[0] += 1
		fine(world, from, work, func(shape: Dictionary) -> void: one.call("shape", as_model(shape, name)))
	one.call("", {})


static func is_a_study(s: Dictionary) -> bool:
	return not s.is_empty() and (s.parts.size() > 1 or s.parts[0].bays > 0 or s.parts[0].h > 0.0 or s.parts[0].n != 4)


static func as_model(shape: Dictionary, name: String) -> Dictionary:
	if shape.is_empty() or mini(shape.size[0], shape.size[2]) < maxi(shape.size[0], maxi(shape.size[1], shape.size[2])) * 0.2: # nobody fits into a plate
		return {}
	var size := SizeSense.of(name)
	if size.is_empty() or size.m < 5.0 or size.m > 400.0: # nobody lives in a teapot. But one could
		size = {"m": 16.0, "way": "high" if shape.size[1] > maxi(shape.size[0], shape.size[2]) else "long"}
	return {"survey": {"from": "model", "cubes": shape.cubes, "size": shape.size, "m": size.m, "way": size.way, "colors": shape.colors}}


## The shape of it in as many cubes as something huge deserves: {"cubes", "colors", "size"} or {}. It is only worked out once.
static func fine(world: World, from: Dictionary, work: Callable, done: Callable) -> void:
	if from.has("fine"):
		done.call(from.fine)
		return
	var image: Image = from.get("image")
	var recipe: Dictionary = from.get("recipe", {})
	var had := func() -> Dictionary: # what there is only in big cubes
		if recipe.is_empty():
			return {}
		var d := Design.from_recipe(recipe)
		var colors := Design.colors_of(recipe).map(func(c: Color) -> String: return c.to_html(false))
		return ShapeReader.finer(d.cells, colors, FINE, RealThing.MOST) if d.problem == "" and colors.size() >= 6 else {}
	var keep := func(shape: Dictionary) -> void:
		if not shape.is_empty():
			from.fine = shape
		done.call(shape)
	if from.get("bytes") is PackedByteArray:
		var six := SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false))
		var bytes: PackedByteArray = from.bytes
		work.call(func() -> Array:
			var shape := ShapeReader.fine(bytes, six, FINE, RealThing.MOST)
			return [shape if not shape.is_empty() else had.call()], keep)
	elif from.get("word", false) and world.web.on:
		ModelHunt.bring_fine(world, from.name, "", FINE, RealThing.MOST, func(shape: Dictionary, pick: Dictionary) -> void:
			if shape.is_empty() and recipe.is_empty() and Cards.can_make(from.name):
				recipe = Cards.recipe(from.name)
			if not pick.is_empty():
				from.thanks = "\"%s\" by %s" % [pick.get("name", from.name), pick.get("credit", "")]
			keep.call(shape if not shape.is_empty() else had.call()))
	else:
		work.call(func() -> Array:
			var shape := ShapeReader.fine_picture(image, 72, RealThing.MOST) if image else {}
			return [shape if not shape.is_empty() else had.call()], keep)


## As many cubes as something that big needs: the bigger it gets, the more of what's on it one can see. detail: 0 to 2.
## along: never more than so many.
static func cut(shape: Dictionary, big: float, detail: int, along := FINE) -> Dictionary:
	if shape.is_empty():
		return {}
	var most: int = maxi(shape.size[0], maxi(shape.size[1], shape.size[2]))
	var wanted := clampf(maxf(big / [0.8, 0.4, 0.2][detail], [14.0, 24.0, 40.0][detail]), 10.0, minf(along, FINE))
	return ShapeReader.coarser(shape, maxi(roundi(most / wanted), 1))


## The sheet for it, or {}. want: {"size": 0 to 3, "detail", "roof", "floors", "paint"}.
static func sheet(what: Dictionary, which: String, name: String, want: Dictionary, number: int, seen := {}) -> Dictionary:
	want = want.merged({"size": mini(want.size, 3)}, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var others := []
	if want.get("paint", 0) > 0:
		var dice := RandomNumberGenerator.new()
		dice.seed = number * 31 + int(want.paint)
		others = Manner.born(dice).colors.slice(0, 4)
	if what.has("study"):
		return PlanSheet.out_of_study(what.study, name, want.size, rng, others)
	var survey: Dictionary = what.survey
	var more := {"grain": want.detail, "roof": want.get("roof", ""), "floors": want.get("floors", 1), "colors": others}
	if which == "outline":
		if not others.is_empty():
			survey = survey.duplicate(true)
			for m: Dictionary in survey.masses:
				m.tint = ""
				m.top = ""
		elif survey.masses.all(func(m: Dictionary) -> bool: return m.tint == "") and seen.get("study", {}).get("colors", []).size() == 4: # the picture knows
			more.colors = seen.study.colors
	elif survey["from"] == "model" and not survey.get("hollow", false):
		survey = survey.duplicate()
		var long: float = Measured.LONG[want.size] if want.size < 3 else survey.m
		var shape := cut(survey, long, want.detail)
		survey.merge(shape, true)
	return PlanSheet.building(Measured.plan(survey, want.size, more, rng), name)
