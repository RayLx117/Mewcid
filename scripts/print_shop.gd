class_name PrintShop
extends Control
## The printer's window on the desktop. Something comes in: a piece of a page, a 3D file, a word, a file from outside, or something that
## stands here already. Then you say what it should be (a picture on paper, a thing, something huge, a house), how big, and what it's called.

const MADE := {"picture": "a picture", "thing": "a thing", "giant": "something huge", "house": "a house"}
const BIG := ["small", "medium", "big"]
const LEFT := 456.0
const WAITS := "Bring me something: a picture or a 3D file from a page, a word, or a file dropped onto the game."

var from := {}                  # {"image", "recipe", "name"}: at least one of the first two
var made := "thing"
var big := 1
var item := {}                  # what would be printed now

var _desk: Desktop
var _world: World
var _name: LineEdit
var _says: Label
var _facts: Label
var _word: LineEdit
var _kinds := {}
var _sizes: Array[Button] = []
var _print: Button
var _show: TextureRect
var _view: SubViewport
var _turning: Node3D
var _paper: TextureRect
var _list: ScrollContainer
var _again: HBoxContainer
var _number := 1
var _asked := 0                 # only the last thing you wanted counts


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
	_title("where from", x, 14)
	_desk._spots["from a page"] = _desk._button(self, "from a page", Rect2(x, 42, 190, 42), func() -> void: _desk.web.pick_something())
	_desk._spots["what stands here"] = _desk._button(self, "what stands here", Rect2(x + 200, 42, 236, 42), _show_what_stands_here)
	_word = _desk._line("", "or type a word", func(text: String) -> void: look_for(text), self)
	_word.position = Vector2(x + 446, 42)
	_word.size = Vector2(wide - 446, 42)
	_says = SoftUi.label(self, 20, 0.8)
	_says.position = Vector2(x, 94)
	_says.size = Vector2(wide, 52)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.text = WAITS
	_title("what should it be?", x, 160)
	var at := x
	for kind: String in MADE:
		var w: float = {"picture": 126, "thing": 108, "giant": 204, "house": 120}[kind]
		_kinds[kind] = _desk._button(self, MADE[kind], Rect2(at, 188, w, 46), func() -> void: _choose(kind))
		_desk._spots[kind] = _kinds[kind]
		at += w + 10.0
	_title("how big?", x, 250)
	for i in 3:
		_sizes.append(_desk._button(self, BIG[i], Rect2(x + i * 136, 278, 126, 46), func() -> void: _choose(made, i)))
		_desk._spots[BIG[i]] = _sizes[i]
	_print = _desk._button(self, "print", Rect2(x, 352, 270, 70), print_it, 40)
	_desk._spots["print"] = _print
	_title("once more", x, 448)
	_again = HBoxContainer.new()
	_again.position = Vector2(x, 476)
	_again.size = Vector2(wide, 92)
	_again.add_theme_constant_override("separation", 12)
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
		if recipe.is_empty():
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
func take_model(bytes: PackedByteArray, name: String) -> void:
	_asked += 1
	var mine := _asked
	name = PlanSheet.called(name.get_basename().replace("_", " ").replace("-", " ") if name.contains(".") or name.contains("_") else name)
	say("Counting its corners...")
	var plain := SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false))
	_work(func() -> Array: return [ShapeReader.from_model(bytes, name, plain), ShapeReader.why_not], func(recipe: Dictionary, why: String) -> void:
		if mine == _asked:
			take_shape(recipe, name, "A real 3D file. It looks right from every side." if not recipe.is_empty() else ("I can't read that one. " + why).strip_edges()))


func take_shape(recipe: Dictionary, name: String, how: String) -> void:
	say(how)
	if recipe.is_empty():
		return
	_number = randi() % 100000
	from = {"image": null, "recipe": recipe, "name": PlanSheet.called(name)}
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


## Any file: a picture or a shape.
func take_file(bytes: PackedByteArray, file: String, name := "") -> void:
	if name.strip_edges().length() < 3 or name.is_valid_int():
		name = file.get_basename().replace("_", " ").replace("-", " ")
	var picture := ShapeReader.picture_from(bytes)
	if picture:
		take_picture(picture, name)
	else:
		take_model(bytes, name)


## A word: the shape of it, wherever there is one.
func look_for(text: String) -> void:
	var name := text.strip_edges().to_lower().trim_prefix("a ").trim_prefix("an ").trim_prefix("the ")
	if name.length() < 2:
		return
	_asked += 1
	var mine := _asked
	var model := ModelShelf.find(name)
	var known := func() -> void:
		if Cards.can_make(name) or Show.get_to_know(name):
			take_shape(Cards.recipe(name), name, "I know that one.")
		else:
			say("I've never seen one. Look for a picture of it, and press the printer in the bar.")
			_desk.open_app("browser")
			_desk.web.open(Web.pictures_of(name, "you"))
	if model.is_empty() or not _world.web.on:
		known.call()
		return
	say("There is a real one on the shelf. Wait...")
	ModelShelf.bring(_world, model, name, func(recipe: Dictionary) -> void:
		if not is_instance_valid(self) or mine != _asked:
			return
		if recipe.is_empty():
			known.call()
		else:
			take_shape(recipe, name, "A real one, from a shelf of 3D models."))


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


func _choose(kind: String, how := -1) -> void:
	if from.is_empty():
		return
	made = kind
	if how >= 0:
		big = how
	_make()


func _make() -> void:
	item = {}
	if not from.is_empty():
		item = a_picture() if made == "picture" else PlanSheet.made(made, from.recipe, from.name, big, _number)
		if item.is_empty() and made != "picture":
			say("That shape doesn't work for this. Try something else.")
	_refresh()


## The picture as it was, on a stand.
func a_picture() -> Dictionary:
	var image: Image = from.image
	var recipe: Dictionary = Pixels.recipe_from(image, from.name) if image else from.recipe
	if recipe.is_empty():
		return {}
	recipe = recipe.duplicate()
	recipe.name = from.name
	var out := YourHands.FRESH.duplicate(true).merged({"type": "drawing", "kind": from.name, "paper": 0, "seed": 7, "recipe": recipe, "colors": Design.colors_of(recipe).map(func(c: Color) -> String: return c.to_html(false)), "big": PlanSheet.SIZES.picture[big], "called": true}, true)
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
		_kinds[kind].add_theme_color_override("font_color", Desktop.GOLD if kind == made and not from.is_empty() else Desktop.INK)
		_kinds[kind].disabled = from.is_empty() or kind != "picture" and from.recipe.is_empty()
	for i in 3:
		_sizes[i].add_theme_color_override("font_color", Desktop.GOLD if i == big else Desktop.INK)
		_sizes[i].disabled = from.is_empty() or made == "thing"
	_print.disabled = item.is_empty() or _world.printer.is_full()
	_print.text = "it's full" if _world.printer.is_full() else "print"
	_facts.text = told()
	_preview()


func told() -> String:
	if item.is_empty():
		return ""
	if item.type == "drawing":
		return "%.1f metres wide, on a stand" % (1.4 * item.big)
	var blocks := PlanSheet.blocks_of(item)
	var box := AABB()
	var begun := false
	for b: Array in blocks:
		var one := AABB(b[Blueprint.AT] - b[Blueprint.SIZE] * 0.5, b[Blueprint.SIZE])
		if item.as == "giant" and one.end.y < 0.2: # what it stands on
			continue
		box = box.merge(one) if begun else one
		begun = true
	return "%.1f metres wide, %.1f high, %d blocks" % [maxf(box.size.x, box.size.z), box.end.y, blocks.size()]


func print_it() -> void:
	if item.is_empty():
		return
	_call_it(_name.text)
	if not _world.printer.add(item.duplicate(true)):
		say("The tray is full. Take something out first.")
		return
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
		b.custom_minimum_size = Vector2(92, 92)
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
	if item.is_empty() or VoxelPiece.skip_meshes:
		return
	if item.type == "drawing":
		_paper.texture = ImageTexture.create_from_image(Printer.picture_of(item))
		return
	if _view == null:
		_view = SubViewport.new()
		_view.size = Vector2i(int(LEFT), int(LEFT))
		_view.own_world_3d = true
		_view.msaa_3d = Viewport.MSAA_4X
		_view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
		add_child(_view)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color("16305e")
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("aebfe8")
		env.environment.ambient_light_energy = 0.55
		_view.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-42, -38, 0)
		sun.light_energy = 0.95
		_view.add_child(sun)
		_view.add_child(Camera3D.new())
		_show.texture = _view.get_texture()
	_show.visible = true
	_turning = Node3D.new()
	_view.add_child(_turning)
	var blocks := PlanSheet.blocks_of(item)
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
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	mi.material_override = mat
	_turning.add_child(mi)
	var floor_of_it := MeshInstance3D.new()
	floor_of_it.mesh = PlaneMesh.new()
	floor_of_it.mesh.size = Vector2.ONE * maxf(box.size.x, box.size.z) * 1.35
	floor_of_it.position.y = -0.02
	var blue := StandardMaterial3D.new()
	blue.albedo_color = PlanSheet.PAPER
	blue.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_of_it.material_override = blue
	_turning.add_child(floor_of_it)
	var cam: Camera3D = _view.get_child(2)
	var far := box.size.length() * 0.5 / sin(deg_to_rad(20.0)) * 1.02
	cam.fov = 40.0
	cam.near = far * 0.02
	cam.far = far * 4.0
	var mid := box.get_center()
	cam.position = Vector3(0, mid.y, 0) + Vector3(0, 0.42, 0.9).normalized() * far
	cam.look_at_from_position(cam.position, Vector3(0, mid.y, 0))
	_turning.rotation.y = PI + 0.5 if not item.has("next") else -0.5


func _process(delta: float) -> void:
	if _turning:
		_turning.rotation.y += delta * 0.45
	if Engine.get_process_frames() % 20 == 0:
		var full: bool = _world.printer.is_full()
		if full != (_print.text != "print"):
			_refresh()
