class_name PieceShot
extends SubViewport
## Small pictures of the pieces of a character, for choosing: a hat on your head, shoes from the side. One after the other, and they
## are cut while the game goes on.

const WITH := {"eyes": ["head"], "mouth": ["head", "eyes"], "nose": ["head", "eyes"], "marks": ["head", "eyes"], "glasses": ["head", "eyes"], "beard": ["head", "eyes", "mouth"],
	"hair": ["head", "eyes"], "hat": ["head", "eyes", "hair"], "ears": ["head", "eyes"], "head": ["eyes"], "print": ["top"], "neck": ["top"], "back": ["top"], "tail": ["legs"], "legs": ["shoes"], "skin": ["head", "eyes"], "top": ["skin"]}
const FROM_BEHIND := ["back", "tail"]

var _todo: Array = []             # {"look", "slot", "done"}
var _busy := false
var _known := {}                  # what is on most pictures: the same head again and again
var _things := Node3D.new()
var _paint := StandardMaterial3D.new()


func _init(wide: Vector2i) -> void:
	size = wide
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c6d0f0")
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 205, 0)
	sun.light_energy = 0.75
	add_child(sun)
	add_child(Camera3D.new())
	add_child(_things)
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 0.9


## done gets a Texture2D, or null where nothing can be drawn. slot "": all of you.
func take(look: Dictionary, slot: String, done: Callable) -> void:
	_todo.append({"look": look, "slot": slot, "done": done})
	_next()


## Nobody looks at the ones that are still waiting any more.
func forget() -> void:
	_todo.clear()


func _next() -> void:
	if _busy or _todo.is_empty():
		return
	_busy = true
	var job: Dictionary = _todo.pop_front()
	if DisplayServer.get_name() == "headless":
		_busy = false
		job.done.call(null)
		return
	var look: Dictionary = job.look
	var slots: Array = Looks.KINDS.keys() if job.slot == "" else [job.slot] + WITH.get(job.slot, [])
	var known := _known
	var me := get_instance_id()
	FineSkin._todo.push_front(func(made: Array) -> void:
		var it := instance_from_id(me) as PieceShot
		if it and it.is_inside_tree():
			it._draw(made, job))
	FineSkin._todo.push_front(func() -> Array:
		var out := []
		var m := CutOut.measures(look.form)
		for slot: String in slots:
			var key := "" if slot == job.slot or job.slot == "" else var_to_str([slot, look.parts[slot], look.form, look.parts.skin, look.parts.head])
			if key != "" and known.has(key):
				out.append_array(known[key])
				continue
			var mine := []
			for piece: Dictionary in CutOut.pieces(slot, look):
				if piece.bone == "fist":
					continue
				var lists := CutOut.mesh_of(piece)
				if not lists.is_empty():
					mine.append([lists, _rest(piece.bone, piece.side, m, look), slot])
			out.append_array(mine)
			if key != "":
				known[key] = mine
		return out)
	FineSkin._next()


func _draw(made: Array, job: Dictionary) -> void:
	for old in _things.get_children():
		_things.remove_child(old)
		old.free()
	var box := AABB()
	for row: Array in made:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, row[0])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _paint
		mi.transform = row[1]
		_things.add_child(mi)
		if row[2] == job.slot or job.slot in ["", "eyes", "mouth", "nose", "marks", "glasses", "beard", "hair", "hat", "ears", "print", "neck"]:
			var one: AABB = mi.transform * mesh.get_aabb()
			box = one if not box.has_volume() else box.merge(one)
	if not box.has_volume():
		for mi: MeshInstance3D in _things.get_children():
			box = mi.transform * mi.mesh.get_aabb() if not box.has_volume() else box.merge(mi.transform * mi.mesh.get_aabb())
	var shot: Texture2D = null
	if box.has_volume():
		var cam: Camera3D = get_child(2)
		var way := Vector3(0.45, 0.22, -1.0) if not job.slot in FROM_BEHIND else Vector3(0.75, 0.3, 1.0)
		if job.slot in ["eyes", "mouth", "nose", "marks", "glasses", "beard"]:
			way = Vector3(0.18, 0.02, -1.0)
		elif job.slot == "shoes":
			way = Vector3(1.0, 0.5, -0.8)
		var round := maxf(box.size.y, maxf(box.size.x, box.size.z) * 0.95) * 0.5 + 0.02
		var far := round / tan(deg_to_rad(13.0)) + box.size.z * 0.3
		cam.fov = 28.0
		cam.near = far * 0.05
		cam.far = far * 3.0
		cam.look_at_from_position(box.get_center() + way.normalized() * far, box.get_center())
		render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		shot = ImageTexture.create_from_image(get_texture().get_image())
	if _known.size() > 60:
		_known.clear()
	_busy = false
	if job.done.is_valid():
		job.done.call(shot)
	_next()


## Where a piece is while you just stand there.
static func _rest(bone: String, side: float, m: Dictionary, look: Dictionary) -> Transform3D:
	var s: Vector3 = m.shoulder
	var arm := Vector3(side * (s.x + 0.02), m.waist + s.y, 0)
	match bone:
		"chest": return Transform3D(Basis.IDENTITY, Vector3(0, m.waist, 0))
		"head": return Transform3D(Basis.IDENTITY, Vector3(0, m.neck, 0))
		"eyes": return Transform3D(Basis.IDENTITY, Vector3(0, m.neck + roundi(CutOut.head_of(look).at.y / CutOut.U) * CutOut.U, 0))
		"back": return Transform3D(Basis.IDENTITY, Vector3(0, m.waist + m.torso * 0.86, m.half.z))
		"tail": return Transform3D(Basis.IDENTITY, Vector3(0, m.hip, m.half.z * 0.8))
		"arm": return Transform3D(Basis.IDENTITY, arm)
		"fore": return Transform3D(Basis.IDENTITY, arm - Vector3(0, m.upper, 0))
		"hand": return Transform3D(Basis(Vector3(0, 0, side), Vector3(side, 0, 0), Vector3(0, 1, 0)), arm - Vector3(0, m.upper + m.fore, 0))
		"leg": return Transform3D(Basis.IDENTITY, Vector3(side * m.hip_x, m.hip - 0.02, 0))
		"shin": return Transform3D(Basis.IDENTITY, Vector3(side * m.hip_x, m.hip - 0.02 - m.thigh, 0))
		"foot": return Transform3D(Basis.IDENTITY, Vector3(side * m.hip_x, 0.07, 0))
	return Transform3D(Basis.IDENTITY, Vector3(0, m.hip, 0))
