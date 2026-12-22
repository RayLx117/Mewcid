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
var area_center := Vector2(6.0, 6.0) # the part of the world it is working in now
var made_here := 0
var known := {} # what the cat has learned from its experiments, see play.gd
var feelings: Feelings
var player: Node3D
var cat: MewCat
var mind: CatMind
var computer: Computer

var _nodes: Array[Node3D] = []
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
	if computer:
		for open: Rect2 in computer.open_ground():
			ground.add(open, true)
	if not _load():
		rng.randomize()
		style = Sketch.random_style(rng)
		feelings = Feelings.newborn(rng)
		feelings.write("I woke up here. It's empty. I could put something in it.")
		mind.begin({})
	save()


func _process(delta: float) -> void:
	_since_save += delta
	if _since_save > SAVE_EVERY:
		save()
	# Things fade slowly toward how much the cat cares about them.
	for i in items.size():
		if "vivid" in _nodes[i]:
			_nodes[i].vivid = move_toward(_nodes[i].vivid, items[i].care, delta * 0.04)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and mind:
		save()


## Working out a design takes a moment, so recent ones are remembered.
static func design_of(recipe: Dictionary) -> Design:
	var key := recipe.hash()
	if not _designs.has(key):
		if _designs.size() > 40:
			_designs.clear()
		_designs[key] = Design.from_recipe(recipe)
	return _designs[key]


## The ground a thing takes up. "turn" is in quarter turns.
static func area_of(item: Dictionary) -> Rect2:
	var size := size_of(item)
	return Rect2(_spot(item) - size * 0.5, size)


static func size_of(item: Dictionary) -> Vector2:
	var size := Vector2.ONE
	match item.type:
		"piece":
			size = design_of(item.recipe).footprint()
			if item.podium > 0.0:
				size += Vector2(0.3, 0.3)
		"drawing": size = Vector2(1.4, 0.45)
		"furniture":
			var box := Furniture.box_of(item.kind)
			size = Vector2(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)) * 2.0
	return Vector2(size.y, size.x) if int(item.turn) % 2 == 1 else size


static func _spot(item: Dictionary) -> Vector2:
	return Vector2(item.at[0], item.at[1])


## Which way to turn a thing at "at" so that its front looks toward a point.
static func turn_toward(at: Vector2, point: Vector2) -> int:
	var d := point - at
	return posmod(roundi(atan2(-d.x, -d.y) / (PI * 0.5)), 4)


func reserve(item: Dictionary) -> void:
	ground.add(area_of(item), item.type == "furniture" and item.kind == "rug")


## Makes the thing visible. Returns the node to build on: a VoxelPiece, CanvasBoard or Furniture.
func spawn(item: Dictionary) -> Node3D:
	var node: Node3D
	var height := 0.0
	match item.type:
		"piece":
			var piece := VoxelPiece.new(design_of(item.recipe), _colors(item), int(item.seed))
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
			node = make_board(item, true)
			node.draw_on(INF)
			node.show_ink()
		"furniture":
			var f := Furniture.new()
			f.kind = item.kind
			f.color = Color(str(item.color))
			f.shown_parts = int(item.placed)
			node = f
	node.position = Vector3(item.at[0], height, item.at[1])
	node.rotation.y = int(item.turn) * PI * 0.5
	add_child(node)
	return node


func make_board(item: Dictionary, with_legs: bool) -> CanvasBoard:
	return CanvasBoard.new(make_sketch(item, design_of(item.recipe)), int(item.paper), with_legs)


## Takes a tenth of a second, so the cat works it out on another thread on its way to the easel.
func make_sketch(item: Dictionary, design: Design) -> Sketch:
	var colors := _colors(item)
	var picture := Sketch.picture_of(design, colors, CanvasBoard.PIXELS.x, CanvasBoard.PIXELS.y)
	return Sketch.from_image(picture, colors, CanvasBoard.ink_for(int(item.paper)), style, int(item.seed))


## Adds something finished (or given up on) to the world.
func keep(item: Dictionary, node: Node3D) -> void:
	# Older things lose a little of its attention each time, some more than others.
	for old in items:
		old.care = maxf(old.care * lerpf(0.9, 1.0, old.fondness), 0.15)
	items.append(item)
	_nodes.append(node)
	made_here += 1
	if made_here >= 7:
		_move_on()
	save()


func names_made(count: int) -> Array:
	var names := []
	for item in items.slice(-count):
		if item.has("recipe"):
			names.append(item.recipe.name)
	return names


func _move_on() -> void:
	made_here = 0
	for i in 40:
		var spot := area_center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(9.0, 14.0)
		if spot.length() < Ground.EXTENT - 7.0 and ground.is_walkable(spot):
			area_center = spot
			return


static func _colors(item: Dictionary) -> Array[Color]:
	var out: Array[Color] = []
	for hex: Variant in item.colors:
		out.append(Color(str(hex)))
	return out


# --- Saving -------------------------------------------------------------------------------

func save() -> void:
	_since_save = 0.0
	if mind == null:
		return
	var data := {
		"version": VERSION, "items": items, "style": style, "seed": rng.seed, "state": str(rng.state),
		"area": [area_center.x, area_center.y], "made_here": made_here, "known": known, "feelings": feelings.to_data(), "saved_at": Time.get_unix_time_from_system(),
		"job": mind.job,
		"cat": [cat.position.x, cat.position.z, cat.rotation.y],
		"player": [player.position.x, player.position.z, player.rotation.y],
	}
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
	if _saves % 20 == 0 and FileAccess.file_exists(_file(0)):
		for i in range(BACKUPS, 0, -1):
			if FileAccess.file_exists(_file(i - 1)):
				DirAccess.copy_absolute(_file(i - 1), _file(i))
	_saves += 1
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
		rng.seed = int(data.seed)
		rng.state = str(data.state).to_int()
		area_center = Vector2(data.area[0], data.area[1])
		made_here = int(data.made_here)
		known = data.known if data.get("known") is Dictionary else {}
		feelings = Feelings.newborn(rng)
		feelings.from_data(data.get("feelings"))
		for item: Variant in data.items:
			if is_sound(item) and _has_room(item):
				reserve(item)
				items.append(item)
				_nodes.append(spawn(item))
				if "vivid" in _nodes[-1]:
					_nodes[-1].vivid = item.care
			else:
				push_warning("Left out something from the save that doesn't make sense.")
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
	var spot := ground.find_plot(size_of(item), _spot(item), [], rng)
	if spot.is_finite():
		item.at = [spot.x, spot.y]
	return spot.is_finite()


## Where everything is, for the computer's map: [place, color, size in pixels].
func _for_the_map() -> Array:
	var out := []
	for item in items:
		var c := Color(str(item.colors[0])) if item.has("colors") else Color("6d7a99")
		out.append([_spot(item), c.lerp(Color("6d7a99"), 0.6 * (1.0 - item.care)), 3 if item.type == "piece" else 2])
	if cat:
		out.append([Vector2(cat.position.x, cat.position.z), Color.WHITE, 3])
	return out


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
			return design_of(item.recipe).problem == ""
		"furniture":
			return Furniture.PARTS.has(item.get("kind")) and item.has("color")
	return false
