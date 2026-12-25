class_name PlanSheet
extends RefCounted
## A building plan of yours: a blue sheet out of the printer, with something on it that isn't there yet. It lies in your pocket like
## any other thing. Where you put it down, that's where it gets built, see your_sites.gd.
## What's on it can come from anywhere: a picture on a page, a 3D file, a word, or something that stands here already.
##   {"type": "plan", "as": see KINDS, "recipe": its shape, "kind": its name, "colors", "seed", "next": a plan as in blueprint.gd for the
##    big ones, with its middle at 0 and its door towards +y}

const KINDS := ["thing", "giant", "house", "copy", "building"]
const SIZES := {"picture": [0.7, 1.0, 1.45], "giant": [4.0, 8.0, 15.0], "house": [7, 9, 11], "statue": [3.0, 7.0, 15.0, 30.0, 60.0, 120.0], "building": [0.72, 1.1, 1.6]}
const WIDEST := 120.0            # metres, a statue
const HIGHEST := 134.0
const PAPER := Color("2f5aa8")
const LINE := Color("dcebff")
const FRESH := {"type": "plan", "at": [0.0, 0.0], "turn": 0, "care": 1.0, "fondness": 0.5, "placed": 0, "by": "you"}
const DOOR := 1                  # the side the door is on, see Blueprint.out_of
const SPAN := 10.0               # metres, half of the widest giant


# --- Drawing one ---------------------------------------------------------------------------

## recipe: any shape there is. size: 0 to 2, or in metres and tiles if it's more. {} if nothing can be made of it.
static func made(kind: String, recipe: Dictionary, name: String, size := 1, number := 1) -> Dictionary:
	var design := World.design_of(recipe) if not recipe.is_empty() else null
	if design == null or design.problem != "":
		return {}
	name = called(name)
	var own := recipe.duplicate()
	own.name = name
	var item := FRESH.duplicate(true).merged({"as": kind, "kind": name, "recipe": own, "colors": Design.colors_of(recipe).map(func(c: Color) -> String: return c.to_html(false)), "seed": number % 97}, true)
	if item.colors.size() < 6:
		item.colors = SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false))
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	match kind:
		"thing": return item
		"giant": item.next = _giant(own, name, SIZES.giant[clampi(size, 0, 2)], rng)
		"house": item.next = _house(own, name, SIZES.house[clampi(size, 0, 2)], rng)
		_: return {}
	return item if Blueprint.is_sound(item.next) else {}


## A building that stands here, once more. {} if that one can't be had twice.
static func copy_of(b: Dictionary) -> Dictionary:
	var plan := Buildings.plan_of(b)
	if not can_copy(b):
		return {}
	var door := Vector2(plan.openings[0][0], plan.openings[0][1])
	plan = plan.duplicate(true)
	_move(plan, -Blueprint.area_of(plan).get_center())
	plan.openings = [plan.openings[0]]
	plan.erase("gaps")
	plan.gaps = []
	plan.door = Blueprint.side_of(Blueprint.area_of(Buildings.plan_of(b)), door)
	return FRESH.duplicate(true).merged({"as": "copy", "kind": called(b.name if b.name != "" else plan.kind), "colors": (plan.manner.colors + plan.manner.colors).slice(0, 6), "seed": int(plan.seed) % 97, "next": plan}, true)


static func can_copy(b: Dictionary) -> bool:
	var plan := Buildings.plan_of(b)
	return b.get("phase") == "done" and plan.get("kind") in ["house", "garden", "raised", "measured"] and plan.get("work", {}).get("form", "") != "machine"


static func called(name: String) -> String:
	name = Gate.cut(Gate.plain(name).strip_edges(), 28)
	return name if name.length() > 1 else "something"


static func _empty(kind: String, wide: float, deep: float, colors: Array, rng: RandomNumberGenerator) -> Dictionary:
	var m := Manner.born(rng)
	if colors.size() >= 4:
		m.colors = colors.slice(0, 4).map(func(c: Color) -> String: return c.to_html(false))
	return {"kind": kind, "area": [-wide * 0.5, -deep * 0.5, wide, deep], "seed": rng.randi() % 1000000, "manner": m, "openings": [[0.0, deep * 0.5 + 0.5]], "quirks": []}


## The thing itself, as high as a house or three. It stands on the ground, without a pedestal: it's not a statue of it, it's it.
static func _giant(recipe: Dictionary, name: String, tall: float, rng: RandomNumberGenerator) -> Dictionary:
	var work := {"form": "statue", "alone": true, "tall": tall, "steps": 1, "bowls": 1, "jets": 3, "matter": "as it is", "way": {}, "of": ""}
	Monument.put(work, recipe, name, Monument.ALONE)
	if not work.has("cubes"):
		return {}
	var size := Vector3(World.design_of(recipe).size)
	var by := minf(tall / size.y, SPAN * 2.0 / maxf(size.x, size.z)) # a snake isn't as high as it's long
	work.tall = clampf(size.y * by, Monument.TALL[0], Monument.TALL[1])
	by = work.tall / size.y
	if maxf(size.x, size.z) * by > SPAN * 2.0:
		return {}
	work.spread = [snappedf(size.x * by * 0.5, 0.01), snappedf(size.z * by * 0.5, 0.01)]
	return _around(work, Design.colors_of(recipe), rng)


## Something to look at, out of small cubes even if it's huge. fine: {"cubes", "colors", "size"} as from ShapeReader.fine. big: metres along its
## longest side. more: {"matter", "base": see Monument.high_of_base, "turn"}.
static func statue(fine: Dictionary, name: String, big: float, more := {}) -> Dictionary:
	if fine.is_empty():
		return {}
	var size := Vector3(fine.size[0], fine.size[1], fine.size[2])
	var quarter := posmod(more.get("turn", 0), 4)
	if quarter % 2 == 1:
		size = Vector3(size.z, size.y, size.x)
	var wide := maxf(size.x, size.z)
	var kind: int = more.get("base", 0)
	var by := minf(big / maxf(size.y, wide), minf(HIGHEST * 0.9 / size.y, WIDEST / (wide * (1.0 if kind == 0 else 1.18))))
	var under := Monument.high_of_base(kind, wide * by)
	if size.y * by + under < 0.55:
		return {}
	var around := 1.0 if kind == 0 else 1.18
	var work := {"form": "statue", "alone": true, "real": true, "tall": snappedf(minf(size.y * by + under, HIGHEST), 0.01), "steps": 1, "bowls": 1, "jets": 0, "matter": more.get("matter", "as it is"), "way": {}, "of": called(name), "base": kind,
		"cubes": fine.cubes if quarter == 0 else _turned(fine.cubes, quarter), "colors": fine.colors.duplicate(), "spread": [snappedf(size.x * by * around * 0.5, 0.01), snappedf(size.z * by * around * 0.5, 0.01)]}
	if FineSkin.is_key(fine.get("skin")):
		work.skin = fine.skin
		work.turned = quarter
	work.much = clampi(more.get("much", 2), 0, FineSkin.LONG)
	var sheet := of_work(work, name, fine.colors)
	return sheet if is_sound(sheet) else {}


## One goes in there: real walls, floors, windows and a roof. plan: what Measured.plan gave, or one out of a study.
static func building(plan: Dictionary, name: String) -> Dictionary:
	if plan.is_empty():
		return {}
	var from: Array = plan.colors if plan.has("colors") else (plan.study.colors if plan.get("study", {}).get("colors", []).size() == 4 else plan.manner.colors)
	var colors := (from + from).slice(0, 6).map(func(c: Variant) -> String: return Color(str(c)).to_html(false))
	var sheet := FRESH.duplicate(true).merged({"as": "building", "kind": called(name), "colors": colors, "seed": int(plan.seed) % 97, "next": plan}, true)
	return sheet if is_sound(sheet) else {}


## Out of what somebody read or saw, see study.gd. size: 0 to 2, or 3 for as big as it says there.
static func out_of_study(study: Dictionary, name: String, size: int, rng: RandomNumberGenerator, colors := []) -> Dictionary:
	if study.is_empty():
		return {}
	var m := Manner.born(rng)
	var own := Raised.finished(study, m)
	if not colors.is_empty():
		own.colors = colors.duplicate()
		for p: Dictionary in own.parts:
			p.tint = ""
	var box := Raised._box(Raised._spread(own, 1.0, 1.0)).size
	var tiles := Vector2(Raised.tiles(own))
	if size > 2:
		var by := minf(1.0, 56.0 / maxf(box.x, box.y))
		tiles = Vector2(ceilf((box.x * by + 1.6) / Halls.TILE), ceilf((box.y * by + 1.6) / Halls.TILE))
	else:
		tiles = (tiles * SIZES.building[size]).ceil()
	tiles = tiles.clamp(Vector2(5, 5), Vector2(34, 34))
	var area := tiles * Halls.TILE
	var plan := {"kind": "raised", "area": [-area.x * 0.5, -area.y * 0.5, area.x, area.y], "seed": rng.randi() % 1000000, "manner": m, "openings": [[0.0, area.y * 0.5 + 0.5]], "quirks": [], "study": own, "faces": DOOR}
	return building(plan, name)


## The place it stands on.
static func _around(work: Dictionary, colors: Array, rng: RandomNumberGenerator) -> Dictionary:
	var plan := _empty("garden", 0.0, 0.0, colors, rng)
	var wide := Monument.tiles(work).x * Halls.TILE
	plan.merge({"area": [-wide * 0.5, -wide * 0.5, wide, wide], "openings": [[0.0, wide * 0.5 + 0.5]], "style": Monument.STYLE, "grown": 1.0, "work": work}, true)
	return plan


## The sheet for a work somebody has worked out already, see real_thing.gd.
static func of_work(work: Dictionary, name: String, colors: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = name.hash()
	var paint: Array = colors.map(func(c: Variant) -> Color: return Color(str(c)))
	return FRESH.duplicate(true).merged({"as": "giant", "kind": called(name), "colors": paint.map(func(c: Color) -> String: return c.to_html(false)), "seed": absi(name.hash()) % 97, "next": _around(work, paint, rng)}, true)


## One can walk into it, and it has the shape and the colors of the thing.
static func _house(recipe: Dictionary, name: String, tiles: int, rng: RandomNumberGenerator) -> Dictionary:
	var wide := tiles * Halls.TILE
	var colors := Design.colors_of(recipe)
	var plan := _empty("house", wide, wide, colors, rng)
	plan.merge({"gaps": [], "sort": "house", "loft": {}, "ridge": rng.randi() % 2, "rise": 0, "top": ""})
	var shape := ShapeOf.from_cells(World.design_of(recipe).cells, name)
	if not shape.is_empty() and Grown.can_have(plan):
		for i in 4:
			plan.bent = Grown.think(plan, rng, {"from": [shape]})
			if not plan.bent.is_empty() and _is_right(plan):
				break
	if not plan.has("bent") or plan.bent.is_empty() or not _is_right(plan):
		plan.erase("bent")
		var front := Front.think(plan, rng, name)
		if not front.is_empty():
			plan.front = front
	if not colors.is_empty():
		Blueprint.picture(plan, recipe, colors)
		plan.thing = name
	return plan


## Nothing about it would fall over or keep you out. That a cat finds no wall in it to put things at is your business.
static func _is_right(plan: Dictionary) -> bool:
	return Grown.flaws(plan, plan.bent) in ["", "had no wall to put anything at"]


# --- Putting it somewhere --------------------------------------------------------------------

static func _move(plan: Dictionary, by: Vector2) -> void:
	plan.area[0] += by.x
	plan.area[1] += by.y
	for o: Array in plan.openings:
		o[0] += by.x
		o[1] += by.y


## side: where its door looks to. What isn't square lies across then.
static func size_of(item: Dictionary, side := DOOR) -> Vector2:
	if not item.has("next"):
		return World.size_of(target_of(item))
	var size := Blueprint.area_of(item.next).size
	return Vector2(size.y, size.x) if item.as != "copy" and posmod(side - DOOR, 2) == 1 else size


## What stands there in the end, for a small one.
static func target_of(item: Dictionary) -> Dictionary:
	return {"type": "piece", "at": [0.0, 0.0], "turn": 0, "care": 1.0, "fondness": 0.5, "placed": 99999, "podium": 0.0, "by": "you", "id": -5, "seed": int(item.seed), "recipe": item.recipe, "colors": item.colors.duplicate()}


## The same plan around another middle, with the door on another side.
static func placed(item: Dictionary, middle: Vector2, side: int) -> Dictionary:
	var plan: Dictionary = item.next.duplicate(true)
	var quarter := posmod(side - DOOR, 4)
	if item.as != "copy" and plan.has("faces"): # the whole of it turns
		var way := Basis(Vector3.UP, [PI * 0.5, 0.0, -PI * 0.5, PI][side])
		var door := way * Vector3(plan.openings[0][0], 0, plan.openings[0][1])
		var size := size_of(item, side)
		plan.faces = side
		plan.openings = [[snappedf(door.x, 0.01), snappedf(door.z, 0.01)]]
		plan.area = [-size.x * 0.5, -size.y * 0.5, size.x, size.y]
	elif item.as != "copy" and quarter != 0: # a square stays a square, so only what's in it turns
		var half: float = plan.area[2] * 0.5 + 0.5
		var out := Blueprint.out_of(side)
		plan.openings = [[out.x * half, out.y * half]]
		if plan.has("bent"):
			plan.bent = Grown.turned(plan.bent, quarter * PI * 0.5)
			if not _is_right(plan): # it only works this way round: then only its door moves
				plan.bent = item.next.bent.duplicate(true)
		if plan.has("work"):
			plan.work.cubes = _turned(plan.work.cubes, quarter)
			if quarter % 2 == 1:
				plan.work.spread.reverse()
	_move(plan, middle)
	return plan


## Quarter turns, from +x to +z, as the sides are counted.
static func _turned(cubes: String, quarter: int) -> String:
	var out := {}
	var from := Design.unpacked(cubes, Monument.CUBES)
	for c: Vector3i in from:
		var p := c
		for i in quarter:
			p = Vector3i(-p.z, p.y, p.x)
		out[p] = from[c]
	return Design.packed(out)


# --- What one sees of it ---------------------------------------------------------------------

## All its blocks from its middle, as in blueprint.gd.
static func blocks_of(item: Dictionary) -> Array:
	if item.has("next"):
		return Blueprint.blocks(item.next)
	var out := []
	var design := World.design_of(item.recipe)
	var paint := VoxelPiece.choose_colors(design, colors_of(item), int(item.seed))
	for c in design.order:
		Blueprint._add(out, 5, VoxelPiece._corner(design, c) + Vector3.ONE * design.cube * 0.5, Vector3.ONE * design.cube, paint[c], 0.85)
	return out


static func colors_of(item: Dictionary) -> Array[Color]:
	var out: Array[Color] = []
	out.assign(item.colors.map(func(c: String) -> Color: return Color(c)))
	return out


## The thing from its front in white lines on blue, the way plans are drawn.
static func drawn(item: Dictionary, wide := 48, high := 48) -> Image:
	var out := Image.create_empty(wide, high, false, Image.FORMAT_RGBA8)
	out.fill(PAPER)
	for x in range(0, wide, 6):
		for y in high:
			out.set_pixel(x, y, PAPER.lightened(0.1))
	for y in range(0, high, 6):
		for x in wide:
			out.set_pixel(x, y, PAPER.lightened(0.1))
	var side := int(item.next.get("door", DOOR)) if item.has("next") else 3
	var right := -Blueprint.along(side) if side in [0, 3] else Blueprint.along(side)
	var there := {}
	var low := Vector2.INF
	var top := -Vector2.INF
	var rects := []
	for b: Array in blocks_of(item):
		var at: Vector3 = b[Blueprint.AT]
		var size: Vector3 = b[Blueprint.SIZE]
		if at.y + size.y * 0.5 < 0.12 and item.has("next"): # only the floor
			continue
		var half := absf(size.x * right.x) * 0.5 + absf(size.z * right.y) * 0.5
		var x := Vector2(at.x, at.z).dot(right)
		var r := Rect2(x - half, -at.y - size.y * 0.5, half * 2.0, size.y)
		rects.append([r, b[Blueprint.COLOR].get_luminance() * b[Blueprint.SHADE], Vector2(at.x, at.z).dot(Blueprint.out_of(side))])
		low = low.min(r.position)
		top = top.max(r.end)
	if rects.is_empty():
		return out
	rects.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var by := minf((wide - 8) / maxf(top.x - low.x, 0.01), (high - 8) / maxf(top.y - low.y, 0.01))
	var shift := Vector2(wide * 0.5 - (low.x + top.x) * 0.5 * by, high - 4 - top.y * by)
	for r: Array in rects:
		var a := Vector2i(((r[0] as Rect2).position * by + shift).floor())
		var z := Vector2i(((r[0] as Rect2).end * by + shift).ceil())
		for x in range(maxi(a.x, 0), mini(maxi(z.x, a.x + 1), wide)):
			for y in range(maxi(a.y, 0), mini(maxi(z.y, a.y + 1), high)):
				there[Vector2i(x, y)] = r[1]
	for p: Vector2i in there:
		var edge := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d: Vector2i) -> bool: return not there.has(p + d))
		out.set_pixelv(p, LINE if edge else PAPER.lerp(LINE, clampf(0.16 + 0.6 * there[p], 0.12, 0.8)))
	return out


## The sheet, a little rolled at the ends. Its front is -z, like that of everything here.
static func sheet(picture: Image, wide := 0.62) -> Node3D:
	var node := Node3D.new()
	var high := wide * picture.get_height() / picture.get_width()
	var paper := MeshInstance3D.new()
	paper.mesh = QuadMesh.new()
	paper.mesh.size = Vector2(wide, high)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = ImageTexture.create_from_image(picture)
	mat.albedo_color = Color(0.92, 0.92, 0.92)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.material_override = mat
	paper.layers = 1 | 16
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper.rotation.y = PI
	paper.position.y = high * 0.5
	node.add_child(paper)
	return node


# --- Saving ------------------------------------------------------------------------------------

static func is_sound(item: Dictionary) -> bool:
	if not KINDS.has(item.get("as")) or not item.get("kind") is String or item.kind.length() > 60 or not (item.get("seed") is float or item.get("seed") is int):
		return false
	if not item.get("colors") is Array or item.colors.size() < 4 or not item.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c)):
		return false
	if item.has("recipe") and (not item.recipe is Dictionary or World.design_of(item.recipe).problem != ""):
		return false
	if item.as == "thing":
		return item.has("recipe") and item.colors.size() >= 6
	if not Blueprint.is_sound(item.get("next")):
		return false
	return item.next.kind in ["raised", "measured"] or item.next.kind in ["house", "garden"] and (item.as == "copy" or is_equal_approx(item.next.area[2], item.next.area[3]))
