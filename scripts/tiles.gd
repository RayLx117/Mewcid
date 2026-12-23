class_name Tiles
extends Node3D
## Shows only what is worth showing. The world is cut into square tiles. Near you every tile is
## shown in full; further away a whole tile is one simple mesh; beyond that nothing is drawn, and
## the thing is only remembered (and a dot on the map). The slow work is done on other threads,
## and only a little is added in each frame, so walking never stutters.

const SIZE := Ground.TILE
const NEAR := 24.0            # metres to where tiles stop being shown in full
const FAR := 72.0             # nothing is left of anything beyond this, see haze() in look.gdshaderinc
const LEAVE := 6.0            # a tile has to be this much further before it is let go
const AT_ONCE := 3            # threads at work

var items := {}               # Vector2i -> Array of things standing in that tile
var full := {}                # tiles shown in full

var _world: World
var _nodes := {}              # id -> node of a thing shown in full
var _far := {}                # Vector2i -> MeshInstance3D
var _paths := {}              # Vector2i -> MultiMeshInstance3D
var _stale := {}              # tiles whose far mesh is out of date
var _stale_paths := {}
var _simple := {}             # id -> simple shape: [middle, size, color] each
var _jobs := {}               # key -> {"task", "result", "tile" or "item"}
var _timer := 0.0
var _waiting := true          # something near you isn't there yet


func setup(world: World) -> void:
	_world = world


static func at(p: Vector2) -> Vector2i:
	return Vector2i((p / SIZE).floor())


static func away(tile: Vector2i, from: Vector2) -> float:
	return from.distance_to(from.clamp(Vector2(tile) * SIZE, Vector2(tile + Vector2i.ONE) * SIZE))


func add(item: Dictionary, node: Node3D = null) -> void:
	var t := at(World.spot_of(item))
	if not items.has(t):
		items[t] = []
	items[t].append(item)
	_stale[t] = true
	if node and (full.has(t) or not is_inside_tree()):
		_nodes[int(item.id)] = node
	elif node:
		node.queue_free()


## Takes a thing out of view. Returns its node if it had one and it should be kept.
func remove(item: Dictionary, keep_node := false) -> Node3D:
	var t := at(World.spot_of(item))
	if items.has(t):
		items[t] = items[t].filter(func(i: Dictionary) -> bool: return not is_same(i, item))
	_stale[t] = true
	var node: Node3D = _nodes.get(int(item.id))
	_nodes.erase(int(item.id))
	if node and not keep_node:
		node.queue_free()
		return null
	return node


## Draw it again: it has changed.
func refresh(item: Dictionary) -> void:
	_simple.erase(int(item.id))
	_stale[at(World.spot_of(item))] = true
	var node: Node3D = _nodes.get(int(item.id))
	if node is Furniture:
		node.text = item.get("text", "")
		node.color = Color(str(item.color))
	elif node:
		_start(int(item.id), {"item": item, "again": true}, _world.preparation(item))


## It stands somewhere else in its tile than when that was drawn from far away.
func moved(item: Dictionary) -> void:
	_stale[at(World.spot_of(item))] = true


func node_of(item: Dictionary) -> Node3D:
	return _nodes.get(int(item.id))


func shown_ids() -> Array:
	return _nodes.keys()


func shown() -> int:
	return _nodes.size()


func path_changed(cell: Vector2i) -> void:
	_stale_paths[at(Vector2(cell) * Ground.CELL)] = true


## Nothing left to load around you.
func is_settled() -> bool:
	return _jobs.is_empty() and not _waiting


func _process(delta: float) -> void:
	_finish_jobs(delta)
	_timer -= delta
	if _timer <= 0.0 or (_waiting and _jobs.size() < AT_ONCE):
		_timer = 0.25
		_look_around()


func _look_around() -> void:
	var you := Vector2(_world.viewer().x, _world.viewer().z)
	var here := at(you)
	var reach := ceili(FAR / SIZE)
	for t: Vector2i in full.keys():
		if away(t, you) > NEAR + LEAVE and (_far_is_ready(t) or away(t, you) > FAR):
			full.erase(t)
			for item: Dictionary in items.get(t, []):
				if _nodes.has(int(item.id)):
					_nodes[int(item.id)].queue_free()
					_nodes.erase(int(item.id))
			if _far.has(t):
				_far[t].visible = true
	for t: Vector2i in _far.keys():
		if away(t, you) > FAR + SIZE:
			_far[t].queue_free()
			_far.erase(t)
			_stale[t] = true
	var tiles: Array[Vector2i] = []
	for x in range(here.x - reach, here.x + reach + 1):
		for y in range(here.y - reach, here.y + reach + 1):
			tiles.append(Vector2i(x, y))
	tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return away(a, you) < away(b, you))
	var paths := 0
	_waiting = false
	for t in tiles:
		var d := away(t, you)
		if d < FAR and _stale_paths.has(t):
			paths += 1
			if paths <= 2:
				_draw_paths(t)
			else:
				_waiting = true
		if not items.has(t):
			continue
		if d < NEAR:
			full[t] = true
		if full.has(t):
			var missing := false
			for item: Dictionary in items[t]:
				if not _nodes.has(int(item.id)):
					missing = true
					_waiting = true
					if _jobs.size() < AT_ONCE:
						_start(int(item.id), {"item": item}, _world.preparation(item))
			if not missing and _far.has(t):
				_far[t].visible = false
		if d < FAR and _stale.has(t) and (not full.has(t) or d > NEAR * 0.4):
			_waiting = true
			if _jobs.size() < AT_ONCE and not _jobs.has("far%s" % t):
				_stale.erase(t)
				_start("far%s" % t, {"tile": t}, _far_work(t))


func _far_is_ready(t: Vector2i) -> bool:
	return items.get(t, []).is_empty() or (_far.has(t) and not _jobs.has("far%s" % t))


## key: an id, or the name of a tile. work: a Callable that returns the result.
func _start(key: Variant, about: Dictionary, work: Callable) -> void:
	if _jobs.has(key):
		return
	_jobs[key] = about
	about.task = WorkerThreadPool.add_task(func() -> void: about.result = work.call())


func _finish_jobs(delta: float) -> void:
	var started := Time.get_ticks_usec()
	for key: Variant in _jobs.keys():
		var job: Dictionary = _jobs[key]
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		_jobs.erase(key)
		if job.has("item"):
			var item: Dictionary = job.item
			var t := at(World.spot_of(item))
			# It may have been moved or taken away in the meantime.
			if full.has(t) and items.get(t, []).any(func(i: Dictionary) -> bool: return is_same(i, item)) and (job.has("again") or not _nodes.has(int(item.id))):
				if _nodes.has(int(item.id)):
					_nodes[int(item.id)].queue_free() # the new look takes its place
					_nodes.erase(int(item.id))
				if job.result.has("problem"):
					_world.forget(item)
				else:
					_nodes[int(item.id)] = _world.spawn(item, job.result)
					if "vivid" in _nodes[int(item.id)]:
						_nodes[int(item.id)].vivid = item.care
		else:
			_show_far(job.tile, job.result)
		if Time.get_ticks_usec() - started > 4000:
			break # the rest can wait for the next frame
	for id: int in _nodes: # things fade slowly toward how much the cat cares about them
		if "vivid" in _nodes[id]:
			var item := _world.by_id(id)
			if not item.is_empty():
				_nodes[id].vivid = move_toward(_nodes[id].vivid, item.care, delta * 0.04)


# --- From far away -------------------------------------------------------------------------

func _far_work(t: Vector2i) -> Callable:
	var todo := []
	for item: Dictionary in items.get(t, []):
		todo.append([int(item.id), item.duplicate(), _simple.get(int(item.id), [])])
	var origin := (Vector2(t) + Vector2.ONE * 0.5) * SIZE
	return func() -> Dictionary: return _build_far(todo, Vector3(origin.x, 0, origin.y))


static func _build_far(todo: Array, origin: Vector3) -> Dictionary:
	var verts: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colors: PackedColorArray = []
	var indices: PackedInt32Array = []
	var simple := {}
	for row: Array in todo:
		var item: Dictionary = row[1]
		var shape: Array = row[2]
		if shape.is_empty():
			shape = simple_shape(item)
			simple[row[0]] = shape
		var turn := Basis(Vector3.UP, int(item.turn) * PI * 0.5)
		var at_item := Vector3(item.at[0], item.get("up", 0.0), item.at[1]) - origin
		for block: Array in shape:
			var half: Vector3 = block[1] * 0.5
			for dir in Design.DIRECTIONS:
				if dir.y < 0:
					continue
				var d := Vector3(dir)
				var u := Vector3(d.y, d.z, d.x)
				var v := d.cross(u)
				var first := verts.size()
				for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					verts.append(at_item + turn * (block[0] + (d + u * corner.x + v * corner.y) * half))
					normals.append(turn * d)
					colors.append(Color(block[2], item.care if item.type != "furniture" else 0.8))
				for k: int in [0, 2, 1, 0, 3, 2]:
					indices.append(first + k)
	var arrays := []
	if not verts.is_empty():
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
	return {"mesh": arrays, "simple": simple}


## A thing as a handful of blocks: [middle, size, color] each.
static func simple_shape(item: Dictionary) -> Array:
	var out := []
	match item.type:
		"piece":
			var design := Design.from_recipe(item.recipe)
			var paint := World.colors_of(item)
			var step := clampi(ceili(maxi(design.size.x, maxi(design.size.y, design.size.z)) / 7.0), 1, 4)
			for cube: Array in design.coarse(step):
				out.append([cube[0] + Vector3(0, item.podium, 0), Vector3.ONE * cube[1], paint[cube[2]]])
			if item.podium > 0.0:
				var size := (Vector2(item.size[0], item.size[1]) if item.has("making") and item.has("size") else design.footprint()) + Vector2(0.3, 0.3)
				out.append([Vector3(0, item.podium * 0.5, 0), Vector3(size.x, item.podium, size.y), Color(0.4, 0.42, 0.48)])
		"drawing":
			var paper: Color = CanvasBoard.PAPERS[posmod(int(item.paper), CanvasBoard.PAPERS.size())]
			var big := CanvasBoard.big_of(item)
			var up := CanvasBoard.up_of(big)
			out.append([Vector3(0, up, 0), Vector3(1.3 * big + 0.08, 1.08 * big + 0.08, 0.08), paper])
			var picture := Sketch.picture_of(Design.from_recipe(item.recipe), World.colors_of(item), 24, 20)
			picture.resize(6, 5, Image.INTERPOLATE_BILINEAR)
			for x in 6:
				for y in 5:
					var c := picture.get_pixel(x, y)
					if c.a > 0.4:
						out.append([Vector3((2.5 - x) * 0.21 * big, up + (2.0 - y) * 0.21 * big, -0.045), Vector3(0.21 * big, 0.21 * big, 0.03), Color(c, 1.0).lerp(paper, 0.25)])
		"furniture":
			for box: Array in Furniture.plain_boxes(item.kind, Color(str(item.color))):
				out.append([box[0].get_center(), box[0].size, box[1]])
	return out


func _show_far(t: Vector2i, result: Dictionary) -> void:
	_simple.merge(result.simple, true)
	if _far.has(t):
		_far[t].queue_free()
		_far.erase(t)
	if result.mesh.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = ArrayMesh.new()
	mi.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, result.mesh)
	mi.material_override = ShaderMaterial.new()
	mi.material_override.shader = preload("res://shaders/far.gdshader")
	mi.layers = 1 | 16
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3((t.x + 0.5) * SIZE, 0, (t.y + 0.5) * SIZE)
	add_child(mi)
	_far[t] = mi
	# Stays until everything in the tile is there in full.
	mi.visible = not full.has(t) or items[t].any(func(i: Dictionary) -> bool: return not _nodes.has(int(i.id)))


# --- Paths ---------------------------------------------------------------------------------

func _draw_paths(t: Vector2i) -> void:
	_stale_paths.erase(t)
	var cells: Array = _world.path_cells(Rect2(Vector2(t) * SIZE, Vector2.ONE * SIZE))
	if cells.is_empty():
		if _paths.has(t):
			_paths[t].queue_free()
			_paths.erase(t)
		return
	if not _paths.has(t):
		var made := MultiMeshInstance3D.new()
		made.material_override = ShaderMaterial.new()
		made.material_override.shader = preload("res://shaders/path.gdshader")
		made.material_override.render_priority = -2
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		made.layers = 1
		add_child(made)
		_paths[t] = made
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = PlaneMesh.new()
	mm.mesh.size = Vector2.ONE * Ground.CELL
	mm.instance_count = cells.size()
	for i in cells.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cells[i][0].x, 0.008, cells[i][0].y)))
		mm.set_instance_color(i, cells[i][1])
	_paths[t].multimesh = mm


func _exit_tree() -> void:
	for job: Dictionary in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(job.task)
	_jobs.clear()
