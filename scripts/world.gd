class_name World
extends Node3D
## Everything the cat has made: remembers it, shows it, and saves it.

const VERSION := 1
const SAVE_EVERY := 30.0
const BACKUPS := 3
const PODIUM_BELOW := 1.7 # pieces shorter than this get a podium

## Automatic checks use their own folder, so they never touch a real world.
static var folder := "user://world"

var ground := Ground.new()
var items: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var style := {}
var order: Order          # which parts the world has, and what goes where
var tiles := Tiles.new()  # what of it is shown
var strain := Strain.new()
var kept: Array = []      # what it took apart, remembered in a few words each
var known := {} # what the cat has learned from its experiments, see play.gd
var feelings: Feelings
var switchboard := Switchboard.new()
var days := Days.new()
var puzzle := WordPuzzle.new()
var trail: Array = []     # what it looked up: {"name", "how", "liking", "day"}, oldest first
var player: Node3D
var cat: MewCat
var mind: CatMind
var computer: Computer

var _by_id := {}
var _wear := {}           # Vector2i cells of floor -> how worn, 0 to 1
var _saving := -1
var _map := []
var _map_at := -99.0
static var _designs := {}
var _since_save := 0.0
var _saves := 0


## Call once, after the scene is ready.
func setup(the_player: Node3D, the_cat: MewCat, the_mind: CatMind) -> void:
	player = the_player
	cat = the_cat
	mind = the_mind
	for solid: Node3D in get_tree().get_nodes_in_group("solids"):
		var area: Rect2 = solid.ground_area()
		if area.has_area():
			ground.add(area, solid is Furniture and solid.kind == "rug")
		if solid is Computer:
			computer = solid
			computer.screen.things = _for_the_map
			computer.screen.puzzle = puzzle
	if computer:
		for open: Rect2 in computer.open_ground():
			ground.add(open, true)
	tiles.setup(self)
	add_child(tiles)
	add_child(strain)
	add_child(switchboard)
	if not _load():
		Cards.from_data(null)
		rng.randomize()
		style = Sketch.random_style(rng)
		feelings = Feelings.newborn(rng)
		order = Order.newborn(self, rng)
		feelings.write("I woke up here. It's empty. I could put something in it.")
		mind.begin({})
	puzzle.turn(Days.day_number())
	save()


func _process(delta: float) -> void:
	_since_save += delta
	if _since_save > SAVE_EVERY:
		save(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and mind:
		save()
	elif what == NOTIFICATION_EXIT_TREE:
		_wait_for_save()


## Working out a design takes a moment, so recent ones are remembered.
static func design_of(recipe: Dictionary) -> Design:
	var key := recipe.hash()
	if not _designs.has(key):
		if _designs.size() > 40:
			_designs.clear()
		_designs[key] = Design.from_recipe(recipe)
	return _designs[key]


## Everything standing in an area, or partly in it.
func items_in(area: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var from := Tiles.at(area.position - Vector2.ONE * 2.0)
	var to := Tiles.at(area.end + Vector2.ONE * 2.0)
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for item: Dictionary in tiles.items.get(Vector2i(x, y), []):
				if area_of(item).intersects(area, true):
					out.append(item)
	return out


func by_id(id: int) -> Dictionary:
	return _by_id.get(id, {})


## The ground a thing takes up. "turn" is in quarter turns.
static func area_of(item: Dictionary) -> Rect2:
	var size := size_of(item)
	return Rect2(spot_of(item) - size * 0.5, size)


static func size_of(item: Dictionary) -> Vector2:
	var size := Vector2.ONE
	match item.type:
		"piece":
			if not item.has("size"): # worked out once, so a big world opens quickly
				var design := design_of(item.recipe)
				item.size = [design.footprint().x, design.footprint().y]
				item.tall = design.height() + item.podium
			size = Vector2(item.size[0], item.size[1])
			if item.podium > 0.0:
				size += Vector2(0.3, 0.3)
		"drawing": size = Vector2(1.4, 0.45)
		"furniture":
			var box := Furniture.box_of(item.kind)
			size = Vector2(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)) * 2.0
	return Vector2(size.y, size.x) if int(item.turn) % 2 == 1 else size


static func spot_of(item: Dictionary) -> Vector2:
	return Vector2(item.at[0], item.at[1])


## Which way to turn a thing at "at" so that its front looks toward a point.
static func turn_toward(at: Vector2, point: Vector2) -> int:
	var d := point - at
	return posmod(roundi(atan2(-d.x, -d.y) / (PI * 0.5)), 4)


func reserve(item: Dictionary) -> void:
	ground.add(area_of(item), item.type == "furniture" and item.kind == "rug")


## Makes the thing visible. Returns the node to build on: a VoxelPiece, CanvasBoard or Furniture.
## ready: the slow parts, if they were done before by preparation().
func spawn(item: Dictionary, ready := {}) -> Node3D:
	var node: Node3D
	var height := 0.0
	match item.type:
		"piece":
			var piece := VoxelPiece.new(ready.design if ready.has("design") else design_of(item.recipe), colors_of(item), int(item.seed), ready)
			piece.place(int(item.placed))
			height = item.podium
			if height > 0.0:
				var podium := Solid.new()
				var size := piece.design.footprint() + Vector2(0.3, 0.3)
				podium.size = Vector3(size.x, height, size.y)
				podium.shade = 0.55
				podium.position.y = -height
				piece.add_child(podium)
			node = piece
		"drawing":
			height = 1.225
			node = CanvasBoard.new(null, int(item.paper), true, ready.ink if ready.has("ink") else CanvasBoard.ink_of(make_sketch(item, design_of(item.recipe))))
		"furniture":
			var f := Furniture.new()
			f.kind = item.kind
			f.color = Color(str(item.color))
			f.text = item.get("text", "")
			f.shown_parts = int(item.placed)
			node = f
	node.position = Vector3(item.at[0], height, item.at[1])
	node.rotation.y = int(item.turn) * PI * 0.5
	add_child(node)
	return node


## What another thread can work out before a thing is shown.
func preparation(item: Dictionary) -> Callable:
	var copy := item.duplicate()
	if item.type == "furniture" or VoxelPiece.skip_meshes:
		return func() -> Dictionary: return {}
	return func() -> Dictionary:
		var design := Design.from_recipe(copy.recipe)
		if design.problem != "":
			return {"problem": design.problem}
		if copy.type == "drawing":
			return {"ink": CanvasBoard.ink_of(make_sketch(copy, design))}
		var out := VoxelPiece.prepare(design, colors_of(copy), int(copy.seed), clampi(int(copy.placed), 0, design.order.size()))
		out.design = design
		return out


## Takes a tenth of a second, so the cat works it out on another thread on its way to the easel.
func make_sketch(item: Dictionary, design: Design) -> Sketch:
	var colors := colors_of(item)
	var picture := Sketch.picture_of(design, colors, CanvasBoard.PIXELS.x, CanvasBoard.PIXELS.y)
	return Sketch.from_image(picture, colors, CanvasBoard.ink_for(int(item.paper)), style, int(item.seed))


## Adds something finished (or given up on) to the world.
func keep(item: Dictionary, node: Node3D) -> void:
	# Older things lose a little of its attention each time, some more than others.
	for old in items:
		old.care = maxf(old.care * lerpf(0.94, 1.0, old.fondness), 0.12 + 0.35 * old.fondness)
	_take_in(item)
	tiles.add(item, node)
	save(false)


func _take_in(item: Dictionary) -> void:
	if not item.has("id") or _by_id.has(int(item.id)):
		var id := 1
		while _by_id.has(id):
			id = maxi(id + 1, _by_id.size())
		item.id = id
	_by_id[int(item.id)] = item
	items.append(item)


## Takes something out of the world for good.
func forget(item: Dictionary) -> void:
	tiles.remove(item)
	ground.remove(area_of(item))
	_by_id.erase(int(item.id))
	for i in items.size():
		if is_same(items[i], item):
			items.remove_at(i)
			return


## Gone, but not forgotten: a few words about it stay.
func keep_in_mind(item: Dictionary) -> void:
	kept.append({"name": name_of(item), "type": item.type, "why": item.get("why", ""), "verdict": item.get("verdict", ""), "gone": feelings.age})
	if kept.size() > 300:
		kept.pop_front()


## Lifts something off the ground, to carry it. Returns its node.
func lift(item: Dictionary) -> Node3D:
	ground.remove(area_of(item))
	var node := tiles.remove(item, true)
	return node if node else spawn(item)


## Puts it down somewhere else, or back.
func put_down(item: Dictionary, node: Node3D, where: Dictionary) -> void:
	item.at = [where.at.x, where.at.y]
	item.turn = where.turn
	item.part = where.part
	reserve(item)
	node.position = Vector3(item.at[0], node.position.y, item.at[1])
	node.rotation = Vector3(0, int(item.turn) * PI * 0.5, 0)
	tiles.add(item, node)


# --- Paths ---------------------------------------------------------------------------------

## The floor remembers where the cat walks. After a while there is a path, and it likes to use it.
func wear(p: Vector2, amount: float) -> void:
	var c := Vector2i((p / Ground.CELL).round())
	var before: float = _wear.get(c, 0.0)
	if before >= 1.0 or ground.is_paved(c):
		return
	_wear[c] = minf(before + amount, 1.0)
	if floorf(before * 8.0) != floorf(_wear[c] * 8.0):
		tiles.path_changed(c)
	if before < 0.5 and _wear[c] >= 0.5:
		ground.like_walking(c)


func lay_stone(c: Vector2i) -> void:
	ground.pave(c)
	tiles.path_changed(c)


## For showing: [place, color with alpha for how much] of every bit of path.
func path_cells(area: Rect2) -> Array:
	var out := []
	var from := Vector2i((area.position / Ground.CELL).ceil())
	var to := Vector2i((area.end / Ground.CELL).ceil())
	for x in range(from.x, to.x):
		for y in range(from.y, to.y):
			var c := Vector2i(x, y)
			if ground.is_paved(c):
				out.append([Vector2(c) * Ground.CELL, Color(0.42, 0.43, 0.54, 0.86)])
			elif _wear.get(c, 0.0) > 0.12:
				out.append([Vector2(c) * Ground.CELL, Color(0.5, 0.52, 0.66, 0.34 * _wear[c])])
	return out


## It read about something. How it got there is worth remembering too.
func remember_page(name: String, how: String, liking: float) -> void:
	trail.append({"name": name, "how": how, "liking": snappedf(liking, 0.01), "day": days.today})
	if trail.size() > 300:
		trail.pop_front()


func names_made(count: int) -> Array:
	var names := []
	for item in items.slice(-count):
		if item.has("recipe"):
			names.append(item.recipe.name)
	return names


static func colors_of(item: Dictionary) -> Array[Color]:
	var out: Array[Color] = []
	for hex: Variant in item.colors:
		out.append(Color(str(hex)))
	return out


# --- Saving -------------------------------------------------------------------------------

## Copies what there is and writes it on another thread, so a big world doesn't make anything stop.
func save(wait := true) -> void:
	_since_save = 0.0
	if mind == null:
		return
	_wait_for_save()
	var wear_now := []
	for c: Vector2i in _wear:
		if _wear[c] > 0.05:
			wear_now.append_array([c.x, c.y, snappedf(_wear[c], 0.01)])
	var stones := []
	for c in ground.paved():
		stones.append_array([c.x, c.y])
	var data := {
		"version": VERSION, "items": items.map(func(i: Dictionary) -> Dictionary: return i.duplicate()), "style": style, "seed": rng.seed, "state": str(rng.state),
		"order": order.to_data().duplicate(true), "wear": wear_now, "stones": stones, "kept": kept.duplicate(),
		"cards": Cards.mine.duplicate(), "days": days.to_data().duplicate(true), "puzzle": puzzle.to_data().duplicate(true), "trail": trail.duplicate(), "lines": switchboard.on.duplicate(),
		"known": known.duplicate(true), "feelings": feelings.to_data().duplicate(true), "saved_at": Time.get_unix_time_from_system(),
		"job": mind.job.duplicate(),
		"cat": [cat.position.x, cat.position.z, cat.rotation.y],
		"player": [player.position.x, player.position.z, player.rotation.y],
	}
	var older := _saves % 20 == 0
	_saves += 1
	if wait:
		_write(data, older)
	else:
		_saving = WorkerThreadPool.add_task(_write.bind(data, older))


func _wait_for_save() -> void:
	if _saving >= 0:
		WorkerThreadPool.wait_for_task_completion(_saving)
		_saving = -1


func _write(data: Dictionary, older: bool) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	# Write to one side first, so a crash halfway can't damage the real file.
	var fresh := folder.path_join("world.new")
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the world: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))
	file.close()
	if _read(fresh).is_empty():
		push_warning("The save didn't read back properly, so the previous one was kept.")
		return
	# Keep some older copies: from the start of this visit, and every 20 saves after that.
	if older and FileAccess.file_exists(_file(0)):
		for i in range(BACKUPS, 0, -1):
			if FileAccess.file_exists(_file(i - 1)):
				DirAccess.copy_absolute(_file(i - 1), _file(i))
	DirAccess.rename_absolute(fresh, _file(0))


## Puts the current world aside (it isn't deleted) and starts an empty one.
func start_over() -> void:
	save()
	mind = null # so nothing saves over the new one
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	DirAccess.rename_absolute(_file(0), folder.path_join("old-%s.json" % stamp))
	for i in range(1, BACKUPS + 1):
		if FileAccess.file_exists(_file(i)):
			DirAccess.rename_absolute(_file(i), folder.path_join("old-%s.%d.json" % [stamp, i]))
	get_tree().reload_current_scene()


func _file(copy: int) -> String:
	return folder.path_join("world.json" if copy == 0 else "world.%d.json" % copy)


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data if json.data.get("version") == VERSION and json.data.get("items") is Array else {}


func _load() -> bool:
	for copy in BACKUPS + 1:
		var data := _read(_file(copy))
		if data.is_empty():
			if FileAccess.file_exists(_file(copy)):
				push_warning("%s is damaged; trying an older copy." % _file(copy))
				DirAccess.copy_absolute(_file(copy), _file(copy) + ".damaged")
			continue
		style = data.style
		Cards.from_data(data.get("cards"))
		days.from_data(data.get("days"))
		puzzle.from_data(data.get("puzzle"))
		if data.get("trail") is Array:
			trail = data.trail.filter(func(t: Variant) -> bool: return t is Dictionary and t.get("name") is String and t.has_all(["how", "liking", "day"]))
		if data.get("lines") is Dictionary:
			for key: String in switchboard.on:
				if data.lines.get(key) is bool:
					switchboard.on[key] = data.lines[key]
		rng.seed = int(data.seed)
		rng.state = str(data.state).to_int()
		known = data.known if data.get("known") is Dictionary else {}
		feelings = Feelings.newborn(rng)
		feelings.from_data(data.get("feelings"))
		order = Order.newborn(self, rng)
		order.from_data(data.get("order"))
		kept = data.kept if data.get("kept") is Array else []
		var worn: Array = data.wear if data.get("wear") is Array else []
		for i in range(0, worn.size() - 2, 3):
			wear(Vector2(worn[i], worn[i + 1]) * Ground.CELL, worn[i + 2])
		var stones: Array = data.stones if data.get("stones") is Array else []
		for i in range(0, stones.size() - 1, 2):
			lay_stone(Vector2i(int(stones[i]), int(stones[i + 1])))
		for item: Variant in data.items:
			if is_sound(item) and _has_room(item):
				reserve(item)
				_take_in(item)
				tiles.add(item)
			else:
				push_warning("Left out something from the save that doesn't make sense: %s" % str(item).left(300))
		var home := ground.nearest_free(Vector2(data.cat[0], data.cat[1]))
		cat.position = Vector3(home.x, 0, home.y)
		cat.rotation.y = data.cat[2]
		var you := ground.nearest_free(Vector2(data.player[0], data.player[1]))
		player.position = Vector3(you.x, 0, you.y)
		player.rotation.y = data.player[2]
		_time_away(float(data.saved_at) if data.get("saved_at") is float else INF)
		mind.begin(data.job if is_sound(data.job) and not ground.overlaps_a_wall(area_of(data.job)) else {})
		return true
	return false


## Something may stand here now that didn't when the world was saved. Then it moves over.
func _has_room(item: Dictionary) -> bool:
	if not ground.overlaps_a_wall(area_of(item)):
		return true
	var spot := ground.find_plot(size_of(item), spot_of(item), [], rng)
	if spot.is_finite():
		item.at = [spot.x, spot.y]
	return spot.is_finite()


## Everything there is, for the computer's map: {"things": [[place, color, size in pixels]], "parts":
## [[area, color]], "reach": metres to the furthest}.
func _for_the_map() -> Dictionary:
	if Time.get_ticks_msec() * 0.001 - _map_at > 3.0:
		_map_at = Time.get_ticks_msec() * 0.001
		_map = []
		for item in items:
			if item.type != "furniture":
				_map.append([spot_of(item), Color(str(item.colors[0])).lerp(Color("6d7a99"), 0.6 * (1.0 - item.care)), 3 if item.type == "piece" else 2])
	var things := _map.duplicate()
	things.append([Vector2(cat.position.x, cat.position.z), Color.WHITE, 3])
	return {"things": things, "parts": order.parts.map(func(p: Dictionary) -> Array: return [Order.area(p), Color(str(p.color))]), "reach": order.reach()}


## It noticed you were gone.
func _time_away(since: float) -> void:
	var hours := (Time.get_unix_time_from_system() - since) / 3600.0
	if not hours > 0.5:
		return
	var much := minf(hours / 48.0, 1.0)
	var warm: float = feelings.you.warmth
	feelings.now.energy = 0.8 # it slept
	feelings.you.missing = clampf(feelings.you.missing + much * (0.2 + warm), 0.0, 1.0)
	var how_long := "a few hours" if hours < 20.0 else ("a day" if hours < 36.0 else "%d days" % roundi(hours / 24.0))
	feelings.feel("nobody came for " + how_long, {"company": -0.15 - 0.5 * much * (0.4 + warm)}, "Nobody came for %s. I had a long sleep." % how_long)


static func name_of(item: Dictionary) -> String:
	return str(item.recipe.name) if item.has("recipe") else str(item.kind)


## Checks a thing from a save (or, later, from the AI) before it is trusted.
static func is_sound(item: Variant) -> bool:
	if not item is Dictionary or not item.get("at") is Array or item.at.size() != 2:
		return false
	for key: String in ["turn", "care", "fondness", "placed"]:
		if not (item.get(key) is float or item.get(key) is int):
			return false
	match item.get("type"):
		"piece", "drawing":
			if not item.get("recipe") is Dictionary or not item.get("colors") is Array or item.colors.size() < 6 or not item.has("seed"):
				return false
			if not item.has("podium" if item.type == "piece" else "paper"):
				return false
			if item.type == "piece" and item.recipe.has("flat"):
				return false
			# One with a known size was built before; anything wrong with it shows when it's needed.
			return item.has("size") or design_of(item.recipe).problem == ""
		"furniture":
			return Furniture.PARTS.has(item.get("kind")) and item.has("color")
	return false
