class_name PrintShop
extends Control
## The printer's window on the desktop. Something comes in: a piece of a page, a 3D file, a word, a file from outside, or something that
## stands here already. Then you say what it should be (a picture on paper, an object, a statue, a building, a house shaped like it), and
## everything that can be chosen about that. What a building is made from, see plan_sources.gd.

const MADE := {"picture": "on paper", "thing": "object", "statue": "statue", "building": "building", "house": "house of its shape"}
const BIG := ["small", "medium", "big", "huge", "gigantic", "gargantuan"]
const FINE := ["chunky", "fine", "very fine"]
const SLICES := ["blocky", "coarse", "medium", "fine", "finest"]
const ALONG := [24, 48, 84, 140, FineSkin.LONG] # small cubes along the longest side of a statue
const UNDER := ["the floor", "steps", "a pedestal"]
const ROOFS := {"": "its own", "flat": "flat", "gabled": "gabled", "hipped": "hipped", "pyramidal": "pointed", "mansard": "mansard", "dome": "a dome", "onion": "an onion", "round": "a barrel", "open": "none"}
const LEFT := 456.0
const WAITS := "Search for 3D models, or bring me something: a picture or a 3D file from a page, or a file dropped onto the game."

## {"image", "recipe", "name", "bytes": a 3D file, "word": you only typed it, "fine": see plan_sources.gd, "views": what a building could be
## made from, "looking"}: at least one of the first two, or a word
var from := {}
var made := "thing"
var want := {"size": 1, "detail": 2, "slice": 4, "matter": "as it is", "base": 0, "turn": 0, "view": "", "roof": "", "floors": 1, "paint": 0}
var item := {}                  # what would be printed now

var _desk: Desktop
var _world: World
var _name: LineEdit
var _says: Label
var _facts: Label
var _word: LineEdit
var _kinds := {}
var _rows: VBoxContainer         # what can be chosen
var _print: Button
var _show: TextureRect
var _view: SubViewport
var _turning: Node3D
var _paper: TextureRect
var _list: ScrollContainer
var library: ModelLibrary        # what there is of a word
var _others: Button             # back to it
var _again: HBoxContainer
var _number := 1
var _asked := 0                 # only the last thing you wanted counts
var _blocks: Array = []         # of what would be printed
var _slices: HBoxContainer      # the same thing cut coarsely, less coarsely, ... finely, side by side
var _sliced := ""               # what is on those


func _init(desk: Desktop, world: World) -> void:
	_desk = desk
	_world = world
	size = Vector2(Web.VIEW) - Vector2(0, 52)
	position = Vector2(0, 52)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_number = randi() % 100000
	var bed := ColorRect.new()
	bed.color = Color("0f1a33")
	bed.position = Vector2(20, 20)
	bed.size = Vector2(LEFT, LEFT)
	add_child(bed)
	_show = TextureRect.new()
	_show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_show.size = bed.size
	_show.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bed.add_child(_show)
	_paper = TextureRect.new()
	_paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paper.position = Vector2(20, 20)
	_paper.size = bed.size - Vector2(40, 40)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bed.add_child(_paper)
	_name = _desk._line("", "what is it called?", func(text: String) -> void: _call_it(text), self)
	_name.position = Vector2(20, LEFT + 32)
	_name.size = Vector2(LEFT, 40)
	_name.max_length = 28
	_name.focus_exited.connect(func() -> void: _call_it(_name.text))
	_facts = SoftUi.label(self, 20, 0.6)
	_facts.position = Vector2(20, LEFT + 82)
	_facts.size = Vector2(LEFT, 50)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var x := LEFT + 48.0
	var wide := size.x - x - 20.0
	_desk._spots["from a page"] = _desk._button(self, "from a page", Rect2(x, 20, 170, 42), func() -> void: _desk.web.pick_something())
	_desk._spots["what stands here"] = _desk._button(self, "what stands here", Rect2(x + 180, 20, 210, 42), _show_what_stands_here)
	_word = _desk._line("", "search 3D models", func(text: String) -> void: look_for(text), self)
	_word.position = Vector2(x + 400, 20)
	_word.size = Vector2(wide - 400, 42)
	_says = SoftUi.label(self, 20, 0.8)
	_says.position = Vector2(x, 72)
	_says.size = Vector2(wide, 76)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.text = WAITS
	_others = _desk._button(self, "", Rect2(x + wide - 210, 112, 210, 36), func() -> void: _show_the_wall(true))
	_others.visible = false
	_desk._spots["the others"] = _others
	var at := x
	for kind: String in MADE:
		var w: float = {"picture": 104, "thing": 90, "statue": 92, "building": 110, "house": 176}[kind]
		_kinds[kind] = _desk._button(self, MADE[kind], Rect2(at, 156, w, 46), func() -> void: _choose(kind))
		_desk._spots[kind] = _kinds[kind]
		at += w + 6.0
	_rows = VBoxContainer.new()
	_rows.position = Vector2(x, 216)
	_rows.size = Vector2(wide, 270)
	_rows.add_theme_constant_override("separation", 6)
	add_child(_rows)
	_print = _desk._button(self, "print", Rect2(x, size.y - 100, 250, 72), print_it, 40)
	_desk._spots["print"] = _print
	_title("once more", x + 270, size.y - 124)
	_again = HBoxContainer.new()
	_again.position = Vector2(x + 270, size.y - 100)
	_again.size = Vector2(wide - 270, 60)
	_again.add_theme_constant_override("separation", 6)
	add_child(_again)
	_show_the_last()
	_refresh()


func _title(text: String, x: float, y: float) -> void:
	var l := SoftUi.label(self, 20, 0.5)
	l.text = text
	l.position = Vector2(x, y)


# --- Something comes in ------------------------------------------------------------------------

func say(text: String) -> void:
	_says.text = text


## A piece of a page, or of any picture.
func take_picture(image: Image, name: String) -> void:
	if image == null:
		say("That was too small. Take a bigger one.")
		return
	_asked += 1
	var mine := _asked
	name = PlanSheet.called(name if name.strip_edges() != "" else "something")
	say("Looking at it from all sides...")
	var done := func(recipe: Dictionary, how: String) -> void:
		if mine != _asked:
			return
		_number = randi() % 100000
		from = {"image": image, "recipe": recipe, "name": name}
		if recipe.is_empty() and made != "building":
			made = "picture"
		_name.text = name
		say(how)
		_make()
	_work(func() -> Array: return read_picture(image, name), done)


## [recipe or {}, what became of it].
static func read_picture(image: Image, name: String) -> Array:
	var solid := ShapeReader.from_picture(image, name)
	if not solid.is_empty():
		return [solid, "I cut it out and gave it a back."]
	var relief := ShapeReader.relief_of(image, name)
	if not relief.is_empty():
		return [relief, "I couldn't tell where it ends, so I made the whole picture stand out."]
	var flat := Pixels.recipe_from(image, name)
	return [flat, "It's flat, but it stands." if not flat.is_empty() else "There is no shape in it. But I can print the picture."]


## A 3D file.
func take_model(bytes: PackedByteArray, name: String, more := {}, how := "A real 3D file. It looks right from every side.") -> void:
	_asked += 1
	var mine := _asked
	name = PlanSheet.called(name.get_basename().replace("_", " ").replace("-", " ") if name.contains(".") or name.contains("_") else name)
	say("Counting its corners...")
	var keep := bytes
	var plain := SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false))
	_work(func() -> Array: return [ShapeReader.from_model(bytes, name, plain), ShapeReader.why_not], func(recipe: Dictionary, why: String) -> void:
		if mine == _asked:
			take_shape(recipe, name, how if not recipe.is_empty() else ("I can't read that one. " + why).strip_edges(), {"bytes": keep}.merged(more)))


## more: what else is known about it, see from.
func take_shape(recipe: Dictionary, name: String, how: String, more := {}) -> void:
	say(how)
	if recipe.is_empty():
		return
	_number = randi() % 100000
	from = {"image": null, "recipe": recipe, "name": PlanSheet.called(name)}.merged(more, true)
	_name.text = from.name
	_make()


## The address of a 3D file on the page you were on.
func fetch(address: String, name: String) -> void:
	say("Fetching \"%s\"..." % name.left(30))
	_asked += 1
	var mine := _asked
	_world.services.fetch_picked(address, func(bytes: PackedByteArray) -> void:
		if not is_instance_valid(self) or mine != _asked:
			return
		if bytes.is_empty():
			say("They didn't give it to me. Download it yourself, and drop the file onto the game.")
			return
		take_file(bytes, address.get_slice("?", 0).get_file().uri_decode(), name))


## The page has that picture bigger than one saw it.
func take_bigger(address: String, wide: int) -> void:
	var mine := _asked
	_world.services.fetch_picked(address, func(bytes: PackedByteArray) -> void:
		if not is_instance_valid(self) or mine != _asked or from.is_empty():
			return
		var picture := ShapeReader.picture_from(bytes) if not bytes.is_empty() else null
		if picture and picture.get_width() > wide * 1.25:
			take_picture(picture, from.name))


## A spot on a map, or a building somebody wrote a page about.
func take_place(latitude: float, longitude: float) -> void:
	_word_of("that building", {"at": [latitude, longitude]})


func build_that(name: String) -> void:
	_word_of(name, {"word": true})


func _word_of(name: String, more: Dictionary) -> void:
	_asked += 1
	_number = randi() % 100000
	made = "building"
	from = {"image": null, "recipe": {}, "name": PlanSheet.called(name)}.merged(more, true)
	_name.text = from.name
	_make()


## Any file: a picture or a shape.
func take_file(bytes: PackedByteArray, file: String, name := "") -> void:
	if name.strip_edges().length() < 3 or name.is_valid_int():
		name = file.get_basename().replace("_", " ").replace("-", " ")
	var picture := ShapeReader.picture_from(bytes)
	if picture:
		take_picture(picture, name)
	else:
		take_model(bytes, name)


## A word: everything there is of it, from all the places that share models, to choose from. See model_library.gd
func look_for(text: String) -> void:
	var name := text.strip_edges().to_lower().trim_prefix("a ").trim_prefix("an ").trim_prefix("the ")
	if name.length() < 2:
		return
	_asked += 1
	if library == null:
		library = ModelLibrary.new(_desk, _world, size)
		library.taken.connect(_take_from_the_wall)
		library.left.connect(func() -> void: _show_the_wall(false))
		add_child(library)
	var firsts := []
	if made == "building" or SizeSense.is_big(name):
		firsts.append({"special": "real", "name": "the real one", "from": "map, plans, descriptions"})
	if Cards.can_make(name) or Show.get_to_know(name):
		firsts.append({"special": "known", "name": name, "from": "they know that one here", "recipe": Cards.recipe(name)})
	if _world.web.on:
		firsts.append({"special": "picture", "name": "from a picture", "from": "look for one on the web"})
	library.look_for(name, firsts, made == "building" or library.buildings)
	_show_the_wall(true)


func _show_the_wall(on: bool) -> void:
	library.visible = on
	_others.visible = true
	_others.text = "all of \"%s\"" % Gate.cut(library.word, 14)
	if on:
		library.move_to_front()


## You took one.
func _take_from_the_wall(pick: Dictionary) -> void:
	_show_the_wall(false)
	var name := library.word
	match pick.get("special", ""):
		"real":
			build_that(name)
			return
		"known":
			_asked += 1
			take_shape(pick.recipe, name, "I know that one.", {"word": true})
			return
		"picture":
			say("Find a good picture of it, and press the printer in the bar.")
			_desk.open_app("browser")
			_desk.web.open(Web.pictures_of(name, "you"))
			return
		"door":
			say("Download the one you like. It comes here instead of into a folder.")
			_desk.open_app("browser")
			_desk.web.open(pick.at)
			return
	say("Fetching \"%s\"..." % Gate.cut(pick.name, 40))
	_asked += 1
	var mine := _asked
	_world.services.fetch_picked(pick.file, func(bytes: PackedByteArray) -> void:
		if not is_instance_valid(self) or mine != _asked:
			return
		if bytes.is_empty():
			say("They didn't give me that one. Take another.")
			return
		var thanks := "\"%s\" by %s" % [Gate.cut(pick.name, 50), pick.credit]
		if library.buildings: # built, not cut
			made = "building"
			want.view = "rooms" if pick.get("rooms", false) else ""
		take_model(bytes, name, {"thanks": thanks}, thanks + "."))


## Everything you could have twice.
func _show_what_stands_here() -> void:
	if _list:
		_list.queue_free()
		_list = null
		return
	_list = ScrollContainer.new()
	_list.position = Vector2(LEFT + 48, 90)
	_list.size = Vector2(size.x - LEFT - 68, size.y - 110)
	var bed := StyleBoxFlat.new()
	bed.bg_color = Color("18223c")
	_list.add_theme_stylebox_override("panel", bed)
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_list)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(rows)
	for row: Array in copies():
		var b := _desk._button(rows, row[0], Rect2(0, 0, 300, 40), func() -> void:
			_show_what_stands_here()
			row[1].call())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if rows.get_child_count() == 0:
		SoftUi.label(rows, 20, 0.6).text = "nothing yet"


## [name, what happens] each: the buildings, then the things that are loved most.
func copies() -> Array:
	var out := []
	for b in _world.buildings.list:
		if PlanSheet.can_copy(b):
			out.append(["building: %s" % (b.name if b.name != "" else b.plan.kind), func() -> void:
				_asked += 1
				from = {}
				item = PlanSheet.copy_of(b)
				_name.text = item.get("kind", "")
				say("The same once more. It stands the same way round as the first.")
				_refresh()])
	var things := _world.items.filter(func(i: Dictionary) -> bool: return i.type == "piece" and not i.has("making") and not i.has("unfinished"))
	things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fondness > b.fondness)
	for i: Dictionary in things.slice(0, 40):
		out.append([World.name_of(i), func() -> void:
			var r: Dictionary = i.recipe.duplicate()
			r.colors = i.colors.duplicate()
			take_shape(r, World.name_of(i), "The same once more. Or a big one, or one to live in.")])
	return out


## Reading a shape can take a moment, so it happens on the side.
func _work(does: Callable, done: Callable) -> void:
	if Services.pretend:
		done.callv(does.call())
		return
	WorkerThreadPool.add_task(func() -> void:
		var out: Array = does.call()
		(func() -> void:
			if is_instance_valid(self):
				done.callv(out)).call_deferred())


# --- What it becomes ---------------------------------------------------------------------------

func _call_it(text: String) -> void:
	if item.is_empty() or text.strip_edges() == "":
		return
	var name := PlanSheet.called(text)
	if not from.is_empty():
		from.name = name
	item.kind = name
	if item.has("recipe"):
		item.recipe = item.recipe.duplicate()
		item.recipe.name = name


## how: how big, 0 is small. more: anything else of want.
func _choose(kind: String, how := -1, more := {}) -> void:
	if made != kind or more.has("view"):
		say("")
	made = kind
	want.merge(more, true)
	if how >= 0:
		want.size = how
	if from.get("word", false) and from.recipe.is_empty() and kind != "building": # now it does need a shape
		look_for(from.name)
		return
	_make()


## Everything below is made again after every change. What takes long happens on the side, and calls this once more.
func _make() -> void:
	item = {}
	if from.is_empty():
		_refresh()
		return
	var mine := _asked
	match made:
		"picture":
			item = a_picture()
		"thing", "house":
			item = PlanSheet.made(made, from.recipe, from.name, mini(want.size, 2), _number)
			if made == "thing" and not item.is_empty() and slice() < SLICES.size() - 1:
				item.recipe.slice = slice() + 1
		"statue":
			if not from.has("fine"):
				if from.get("no_fine", false):
					say("I can't tell what shape that has.")
				else:
					say("Cutting it into small blocks...")
					var it := from
					PlanSources.fine(_world, it, _work, func(shape: Dictionary) -> void:
						it.no_fine = shape.is_empty()
						if mine == _asked and is_same(it, from) and made == "statue":
							if not shape.is_empty():
								say(it.get("thanks", "It gets more detail the bigger it is."))
							_make())
				if not from.has("fine"):
					_refresh()
					return
			var big := how_big()
			var along: int = ALONG[slice()]
			item = PlanSheet.statue(PlanSources.cut(from.fine, big, mini(slice(), 2), along), from.name, big, want.merged({"much": along if slice() > 0 else 0}))
		"building":
			if not from.has("views"):
				_find_views()
			var which := view()
			if which != "":
				_say_what_from()
				item = PlanSources.sheet(from.views[which], which, from.name, want, _number, from.views.get("picture", {}))
				if item.is_empty():
					say("No door fits into that. Choose something else it could be made from, or a house of its shape.")
	if item.is_empty() and made in ["thing", "house", "statue"]:
		say("That shape doesn't work for this. Try something else.")
	_refresh()


## How finely it gets cut, 0 to 4.
func slice() -> int:
	return clampi(want.slice, 0, SLICES.size() - 1)


## Metres along its longest side.
func how_big() -> float:
	if want.size < BIG.size() or SizeSense.of(from.name).is_empty():
		return PlanSheet.SIZES.statue[mini(want.size, BIG.size() - 1)]
	var box := Vector3(from.fine.size[0], from.fine.size[1], from.fine.size[2])
	return SizeSense.step(SizeSense.of(from.name), box) * maxf(box.x, maxf(box.y, box.z))


## What the building is made from now: what you chose, or the best there is.
func view() -> String:
	var views: Dictionary = from.get("views", {})
	if views.has(want.view):
		return want.view
	for which: String in PlanSources.ORDER:
		if views.has(which) and not (which == "drawing" and (views.drawing.survey.rooms < 2 or views.drawing.survey.doors < 2)):
			return which
	return views.keys()[0] if not views.is_empty() else ""


func _find_views() -> void:
	from.views = {}
	from.looking = true
	say("Looking for its real measures: the map, plans, models, what is written about it...")
	var it := from
	var mine := _asked
	PlanSources.find(_world, it, _work, func(which: String, what: Dictionary) -> void:
		if which == "":
			it.looking = false
		else:
			it.views[which] = what
			if which == "outline" and it.has("at") and what.survey.get("title", "") != "":
				it.name = PlanSheet.called(what.survey.title)
				if is_same(it, from):
					_name.text = it.name
		if mine != _asked or not is_same(it, from) or made != "building":
			return
		_say_what_from()
		_make())


func _say_what_from() -> void:
	match view():
		"":
			if not from.get("looking", false):
				say("I found nothing to build it from. Bring me a picture of it, or its floor plan.")
		"drawing": say("I read the floor plan: every wall, door and window stays where it is.")
		"outline":
			var s: Dictionary = from.views.outline.survey
			say("The real \"%s\": %d meters long and %s. (%s)" % [s.get("title", from.name), roundi(s.wide), "nobody wrote down how high, so I guessed" if s.guessed else "%d high" % roundi(s.tall), Footprint.THANKS])
		"rooms": say("There are rooms in that model%s. I build it wall by wall, so you can walk in." % (": " + from.thanks if from.has("thanks") else ""))
		"model": say("After a 3D model%s, with a door in it." % (": " + from.thanks if from.has("thanks") else ""))
		"words": say("After what is written about it.")
		"picture": say("After the picture: how wide, how high, and what repeats.")
		"shape": say("Its own shape, with a door in it.")


## The picture as it was, on a stand.
func a_picture() -> Dictionary:
	var image: Image = from.image
	var recipe: Dictionary = Pixels.recipe_from(image, from.name) if image else from.recipe
	if recipe.is_empty():
		return {}
	recipe = recipe.duplicate()
	recipe.name = from.name
	var out := YourHands.FRESH.duplicate(true).merged({"type": "drawing", "kind": from.name, "paper": 0, "seed": 7, "recipe": recipe, "colors": Design.colors_of(recipe).map(func(c: Color) -> String: return c.to_html(false)), "big": PlanSheet.SIZES.picture[mini(want.size, 2)], "called": true}, true)
	if image == null:
		image = Sketch.picture_of(World.design_of(recipe), PlanSheet.colors_of(out), CanvasBoard.PIXELS.x, CanvasBoard.PIXELS.y)
	var text := YourHands.picture_text(on_paper(image))
	if text.length() < 60000:
		out.picture = text
	return out if World.is_sound(out) else {}


## As big as it gets without cutting anything off.
static func on_paper(image: Image) -> Image:
	var small := image.duplicate() as Image
	if small.is_compressed():
		small.decompress()
	small.convert(Image.FORMAT_RGBA8)
	var by := minf(float(CanvasBoard.PIXELS.x) / small.get_width(), float(CanvasBoard.PIXELS.y) / small.get_height())
	small.resize(maxi(roundi(small.get_width() * by), 1), maxi(roundi(small.get_height() * by), 1), Image.INTERPOLATE_TRILINEAR)
	var out := Image.create_empty(CanvasBoard.PIXELS.x, CanvasBoard.PIXELS.y, false, Image.FORMAT_RGBA8)
	out.blit_rect(small, Rect2i(Vector2i.ZERO, small.get_size()), (CanvasBoard.PIXELS - small.get_size()) / 2)
	return out


func _refresh() -> void:
	for kind: String in _kinds:
		_kinds[kind].add_theme_color_override("font_color", Desktop.GOLD if kind == made else Desktop.INK)
		_kinds[kind].disabled = not from.is_empty() and not from.get("word", false) and (kind in ["thing", "house"] and from.recipe.is_empty() or kind == "statue" and from.recipe.is_empty() and from.get("no_fine", from.image == null))
	_show_rows()
	_print.disabled = item.is_empty() or _world.printer.is_full()
	_print.text = "it's full" if _world.printer.is_full() else "print"
	_blocks = PlanSheet.blocks_of(item) if not item.is_empty() and item.type == "plan" else []
	_facts.text = told()
	_preview()


## What can be chosen about it.
func _show_rows() -> void:
	for old in _rows.get_children():
		_rows.remove_child(old)
		if old != _slices:
			old.queue_free()
	if from.is_empty(): # a copy, or nothing yet
		return
	match made:
		"picture":
			_row("how big", BIG.slice(0, 3), "size")
		"house":
			_row("how big", BIG.slice(0, 3), "size")
		"thing":
			_show_slices()
		"statue":
			var sizes := BIG.duplicate()
			if not SizeSense.of(from.name).is_empty():
				sizes.append("like a real one")
			_row("how big", sizes, "size")
			_show_slices()
			_row("made of", Monument.MATTERS.keys(), "matter", Monument.MATTERS.keys())
			_row("stands on", UNDER, "base")
			_row("looks", ["to the front", "left", "back", "right"], "turn")
		"building":
			var views: Dictionary = from.get("views", {})
			var there := PlanSources.ORDER.filter(func(v: String) -> bool: return views.has(v))
			if not there.is_empty():
				_row("made from", there.map(func(v: String) -> String: return PlanSources.NAMES[v]), "view", there, view())
			_row("how big", BIG.slice(0, 3) + ["like the real one"], "size")
			var measured: bool = view() != "" and views[view()].has("survey")
			if measured:
				_row("blocks", FINE, "detail")
				if views[view()].survey["from"] != "model":
					_row("roof", ROOFS.values(), "roof", ROOFS.keys())
			if view() == "drawing":
				_row("floors", ["1", "2", "3", "4"], "floors", [1, 2, 3, 4])
			_row("colors", ["its own", "others"], "paint", [0, 1], mini(want.paint, 1), true)
	if made in ["house", "building"] and not item.is_empty():
		var b := _desk._button(_rows.get_child(-1), "another one", Rect2(0, 0, 136, 38), another_one)
		_desk._spots["another one"] = b


## All the ways it can be sliced, next to each other. Click one and the big one is cut like that.
func _show_slices() -> void:
	var what := _figure()
	if what.is_empty():
		return
	var name := "%s %s %s %s" % [made, what.key, what.colors, what.cubes.length()]
	if _slices == null or name != _sliced:
		if _slices:
			_slices.queue_free()
		_sliced = name
		_slices = HBoxContainer.new()
		_slices.add_theme_constant_override("separation", 5)
		var l := SoftUi.label(_slices, 20, 0.6)
		l.text = "sliced"
		l.custom_minimum_size = Vector2(98, 38)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		for i in SLICES.size():
			var b := _desk._button(_slices, SLICES[i], Rect2(0, 0, 91, 92), func() -> void: _choose(made, -1, {"slice": i}))
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			b.tooltip_text = "%d cubes along its longest side" % what.along[i]
			_desk._spots[SLICES[i]] = b
			if VoxelPiece.skip_meshes:
				continue
			var small := _stage(Vector2i(160, 116))
			small.render_target_update_mode = SubViewport.UPDATE_DISABLED
			b.add_child(small)
			b.icon = small.get_texture()
			var id := small.get_instance_id()
			FineSkin.figure(what.key, what.colors, what.along[i], what.cubes, func(mesh: ArrayMesh) -> void:
				var there := instance_from_id(id) as SubViewport
				if there == null:
					return
				var one := MeshInstance3D.new()
				one.mesh = mesh
				one.material_override = _paint()
				one.rotation.y = -0.5
				there.add_child(one)
				_look_at(there, mesh.get_aabb(), 0.66)
				if there.is_inside_tree(): # its camera has to be there first
					await there.get_tree().process_frame
				there = instance_from_id(id) as SubViewport
				if there:
					there.render_target_update_mode = SubViewport.UPDATE_ONCE)
	_rows.add_child(_slices)
	for i in SLICES.size():
		_slices.get_child(i + 1).add_theme_color_override("font_color", Desktop.GOLD if i == slice() else Desktop.INK)


## What gets sliced: {"key", "colors", "cubes": what it looks like in big ones, "along": small cubes along its longest side for each of SLICES}
func _figure() -> Dictionary:
	var paints: Array[Color] = []
	if made == "statue":
		if not from.has("fine"):
			return {}
		paints.assign(from.fine.colors.map(func(c: Variant) -> Color: return Color(str(c))))
		return {"key": from.fine.get("skin", ""), "colors": paints, "cubes": from.fine.cubes, "along": ALONG}
	if from.recipe.is_empty():
		return {}
	var design := World.design_of(from.recipe)
	if design.problem != "":
		return {}
	paints.assign(Design.colors_of(from.recipe))
	var long := maxi(design.size.x, maxi(design.size.y, design.size.z))
	return {"key": design.key, "colors": paints, "cubes": Design.packed(design.cells), "along": range(1, SLICES.size() + 1).map(func(k: int) -> int: return long * k)}


## The same with other dice.
func another_one() -> void:
	_number = randi() % 100000
	_make()


## words to click, or one word with an arrow on each side if they are too many. again: clicking it once more gives another one.
func _row(title: String, words: Array, key: String, values := [], now: Variant = null, again := false) -> void:
	if values.is_empty():
		values = range(words.size())
	var is_now: int = values.find(now if now != null else want[key])
	if is_now < 0: # there is no such choice here
		is_now = clampi(int(want[key]), 0, values.size() - 1) if want[key] is int else 0
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 5)
	_rows.add_child(line)
	var l := SoftUi.label(line, 20, 0.6)
	l.text = title
	l.custom_minimum_size = Vector2(98, 38)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var letters: int = words.reduce(func(sum: int, w: String) -> int: return sum + w.length() + 3, 0)
	if letters > 56:
		for step: int in [-1, 0, 1]:
			var b := _desk._button(line, ["<", words[is_now], ">"][step + 1], Rect2(0, 0, 220 if step == 0 else 44, 38), func() -> void: _choose(made, -1, {key: values[posmod(is_now + (step if step != 0 else 1), values.size())]}))
			if step == 0:
				b.add_theme_color_override("font_color", Desktop.GOLD)
			else:
				_desk._spots["%s %s" % [title, "<" if step < 0 else ">"]] = b
		return
	for i in words.size():
		var b := _desk._button(line, words[i], Rect2(0, 0, maxf(words[i].length() * 9.4 + 22.0, 44.0), 38), func() -> void: _choose(made, -1, {key: (int(want[key]) + 1 if again and values[i] != values[0] else values[i])}))
		b.add_theme_color_override("font_color", Desktop.GOLD if i == is_now else Desktop.INK)
		_desk._spots[words[i]] = b


func told() -> String:
	if item.is_empty():
		return ""
	if item.type == "drawing":
		return "%.1f meters wide, on a stand" % (1.4 * item.big)
	var box := AABB()
	var begun := false
	for b: Array in _blocks:
		var one := AABB(b[Blueprint.AT] - b[Blueprint.SIZE] * 0.5, b[Blueprint.SIZE])
		if item.as != "thing" and one.end.y < 0.2: # what it stands on
			continue
		box = box.merge(one) if begun else one
		begun = true
	var what := _figure() if made in ["thing", "statue"] and not from.is_empty() else {}
	if what.is_empty():
		return "%.1f meters wide, %.1f high, %d blocks" % [maxf(box.size.x, box.size.z), box.end.y, _blocks.size()]
	var small: float = box.get_longest_axis_size() / what.along[slice()] * 100.0
	return "%.1f meters wide, %.1f high, cut into %d cubes along its longest side, %s cm each" % [maxf(box.size.x, box.size.z), box.end.y, what.along[slice()], ("%.1f" if small < 3.0 else "%.0f") % small]


func print_it() -> void:
	if item.is_empty():
		return
	_call_it(_name.text)
	if not _world.printer.add(item.duplicate(true)):
		say("The tray is full. Take something out first.")
		return
	FineSkin.make_ready(item.get("next", {}).get("work", {}).get("skin", ""))
	_number = randi() % 100000
	say("It's coming out at the corner of the computer. Get up with Esc and take it with E." if item.type == "drawing" else "Your plan is coming out at the corner of the computer. Take it with E, put it where you want it, and hold E to build.")
	_show_the_last()
	_refresh()


func _show_the_last() -> void:
	for old in _again.get_children():
		old.queue_free()
	for one: Dictionary in _world.printer.last:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(60, 60)
		b.icon = ImageTexture.create_from_image(Printer.picture_of(one))
		b.expand_icon = true
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.tooltip_text = World.name_of(one)
		b.pressed.connect(func() -> void:
			_asked += 1
			from = {}
			item = one.duplicate(true)
			_name.text = World.name_of(one)
			say("Once more, then.")
			_refresh())
		_again.add_child(b)


# --- Seeing it first ---------------------------------------------------------------------------

func _preview() -> void:
	_paper.texture = null
	_show.visible = false
	if _turning:
		_turning.queue_free()
		_turning = null
	if item.is_empty() or VoxelPiece.skip_meshes or item.type == "plan" and _blocks.is_empty():
		return
	if item.type == "drawing":
		_paper.texture = ImageTexture.create_from_image(Printer.picture_of(item))
		return
	if _view == null:
		_view = _stage(Vector2i(int(LEFT), int(LEFT)))
		_view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
		add_child(_view)
		_show.texture = _view.get_texture()
	_show.visible = true
	_turning = Node3D.new()
	_view.add_child(_turning)
	var blocks := _blocks
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = blocks.size()
	var box := AABB(blocks[0][Blueprint.AT], Vector3.ZERO)
	for i in blocks.size():
		var k: Array = blocks[i]
		mm.set_instance_transform(i, Buildings.Shown.rest(k))
		mm.set_instance_color(i, k[Blueprint.COLOR] * (0.75 + 0.3 * k[Blueprint.SHADE]))
		box = box.expand(k[Blueprint.AT] + k[Blueprint.SIZE] * 0.5).expand(k[Blueprint.AT] - k[Blueprint.SIZE] * 0.5)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _paint()
	_turning.add_child(mi)
	_put_skin_on(blocks, mm)
	var floor_of_it := MeshInstance3D.new()
	floor_of_it.mesh = PlaneMesh.new()
	floor_of_it.mesh.size = Vector2.ONE * maxf(box.size.x, box.size.z) * 1.35
	floor_of_it.position.y = -0.02
	var blue := StandardMaterial3D.new()
	blue.albedo_color = PlanSheet.PAPER
	blue.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_of_it.material_override = blue
	_turning.add_child(floor_of_it)
	_look_at(_view, box, 1.02)
	_turning.rotation.y = PI + 0.5 if not item.has("next") else -0.5


## A small world to look at one thing in.
static func _stage(wide: Vector2i) -> SubViewport:
	var out := SubViewport.new()
	out.size = wide
	out.own_world_3d = true
	out.msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("16305e")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aebfe8")
	env.environment.ambient_light_energy = 0.55
	out.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_energy = 0.95
	out.add_child(sun)
	out.add_child(Camera3D.new())
	return out


static func _look_at(view: SubViewport, box: AABB, room: float) -> void:
	var cam: Camera3D = view.get_child(2)
	var far := box.size.length() * 0.5 / sin(deg_to_rad(20.0)) * room
	cam.fov = 40.0
	cam.near = far * 0.02
	cam.far = far * 4.0
	var mid := Vector3(0, box.get_center().y, 0)
	cam.transform = Transform3D(Basis(), mid + Vector3(0, 0.42, 0.9).normalized() * far).looking_at(mid)


static func _paint() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	return mat


## As finely as it will really be, a moment later.
func _put_skin_on(blocks: Array, mm: MultiMesh) -> void:
	var skin := {}
	var gone := []
	for i in blocks.size():
		if blocks[i].size() > Buildings.Shown.SKIN:
			skin = blocks[i][Buildings.Shown.SKIN]
			gone.append(i)
	if skin.is_empty() and item.as == "thing" and int(item.recipe.get("slice", 9)) > 1:
		var design := World.design_of(item.recipe)
		var long := maxi(design.size.x, maxi(design.size.y, design.size.z))
		skin = {"key": design.key, "cubes": Design.packed(design.cells), "colors": PlanSheet.colors_of(item), "much": long * design.slice, "at": Vector3.ZERO, "turned": Basis(), "long": long * design.cube}
		gone = range(blocks.size())
	if skin.is_empty():
		return
	var id := _turning.get_instance_id()
	FineSkin.figure(skin.key, skin.colors, skin.much, skin.cubes, func(mesh: ArrayMesh) -> void:
		var stand := instance_from_id(id) as Node3D
		if stand == null or stand != _turning:
			return
		for i: int in gone:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -0.1, 0)))
		var one := MeshInstance3D.new()
		one.mesh = mesh
		one.material_override = _paint()
		one.transform = Transform3D(skin.turned * Basis.from_scale(Vector3.ONE * skin.long), skin.at)
		stand.add_child(one))


func _process(delta: float) -> void:
	if _turning:
		_turning.rotation.y += delta * 0.45
	if Engine.get_process_frames() % 20 == 0:
		var full: bool = _world.printer.is_full()
		if full != (_print.text != "print"):
			_refresh()
