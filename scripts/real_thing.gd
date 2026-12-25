class_name RealThing
extends RefCounted
## Something as big as it really is. Whoever wants a lighthouse gets one that is as high as a lighthouse: its 3D model is cut into
## cubes a second time, a lot finer than for something that comes out of two paws, and the raccoon builds it out of thousands of
## blocks, layer by layer, on a place of its own. How big it has to be he knows from size_sense.gd.
##
## Nothing of the model stays in the game but the blocks. If he needs it again, he gets it again.

const LONGEST := [48, 88]          # cubes along its longest side: for something as big as a car, and for the biggest
const MOST := 9000                 # blocks

## "make me a small lighthouse" is something for the cat.
const SMALL := "\\b(?:small|smaller|little|tiny|mini|miniature|toy|model of|figurine|baby|pocket|cute)\\b"


static func wants_small(words: String) -> bool:
	return YourWords._has(SMALL, words) != null


## How big he builds it: as you said, or as it is.
static func size_for(name: String, words: String) -> Dictionary:
	var size := SizeSense.of(name)
	var said := Manner._metres(words.to_lower(), "(?:high|tall|big|long|wide|in height)")
	if said > 0.5:
		return {"m": said, "way": "long" if YourWords._has("\\b(?:long|wide)\\b", words) else "high", "from": "read"}
	if size.is_empty():
		return {"m": 9.0, "way": "high", "from": "kind"}
	return size


## done gets the plan for it, as in plan_sheet.gd, or {}. what: what somebody said it is.
static func plan(world: World, name: String, what: String, words: String, done: Callable) -> void:
	SizeSense.find_out(world, name, what, Cards.fact_of(name), func(_size: Dictionary) -> void:
		var size := size_for(name, words)
		var long := lerpf(LONGEST[0], LONGEST[1], clampf(inverse_lerp(4.0, 30.0, SizeSense.here(size.m)), 0.0, 1.0))
		ModelHunt.bring_fine(world, name, what, roundi(long), MOST, func(shape: Dictionary, pick: Dictionary) -> void:
			var out := drawn(shape, name, size)
			if out.is_empty() and Cards.can_make(name): # nobody has it, so the one it has in its head has to do
				out = drawn(from_head(name), name, size)
			elif not out.is_empty():
				ModelHunt.thank(name, pick)
			_in_your_colors(out, words)
			done.call(out)))


## "A blue lighthouse": what was dark on it stays darker, and so on, but it's blue.
static func _in_your_colors(sheet: Dictionary, words: String) -> void:
	var family := Agenda.family_in(words)
	if sheet.is_empty() or family == "":
		return
	var paints := SoftThing.family_colors(family, family)
	paints.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	var out := []
	for c: String in sheet.next.work.colors:
		var old := Color(c)
		var new: Color = paints[clampi(roundi(old.get_luminance() * (paints.size() - 1)), 0, paints.size() - 1)]
		out.append(old.lerp(new, 0.8).to_html(false))
	sheet.next.work.colors = out
	sheet.colors = out.duplicate()


## The one it can build already, only bigger.
static func from_head(name: String) -> Dictionary:
	var recipe := Cards.recipe(name)
	var d := Design.from_recipe(recipe)
	var colors := Design.colors_of(recipe)
	if d.problem != "" or colors.size() < 6:
		return {}
	return {"cubes": Design.packed(d.cells), "size": [d.size.x, d.size.y, d.size.z], "colors": colors.map(func(c: Color) -> String: return c.to_html(false))}


static func smaller(sheet: Dictionary, by: float) -> Dictionary:
	var work: Dictionary = sheet.next.work.duplicate(true)
	work.tall = snappedf(work.tall * by, 0.01)
	work.spread = work.spread.map(func(v: float) -> float: return snappedf(v * by, 0.01))
	return PlanSheet.of_work(work, sheet.kind, sheet.colors)


## shape: {"cubes", "colors", "size": in cubes}, see ShapeReader.fine.
static func drawn(shape: Dictionary, name: String, size: Dictionary) -> Dictionary:
	if shape.is_empty():
		return {}
	var box := Vector3(shape.size[0], shape.size[1], shape.size[2])
	var by := SizeSense.step(size, box)
	by = minf(by, minf(SizeSense.HIGHEST / box.y, SizeSense.WIDEST / maxf(box.x, box.z)))
	var tall := maxf(box.y * by, 0.8)
	var work := {"form": "statue", "alone": true, "real": true, "tall": snappedf(tall, 0.01), "steps": 1, "bowls": 1, "jets": 0, "matter": "as it is", "way": {}, "of": name,
		"cubes": shape.cubes, "colors": shape.colors, "spread": [snappedf(box.x * by * 0.5, 0.01), snappedf(box.z * by * 0.5, 0.01)]}
	if FineSkin.is_key(shape.get("skin")):
		work.skin = shape.skin
	var sheet := PlanSheet.of_work(work, name, shape.colors)
	return sheet if PlanSheet.is_sound(sheet) else {}
