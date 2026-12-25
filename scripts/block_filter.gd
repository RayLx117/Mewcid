class_name BlockFilter
extends Node
## Turns every SoftThing into soft colour blocks, plus its reflection in the floor.
## See shaders/look.gdshaderinc for the steps.
##
## Render layers: 1 = environment, 2 = painted things (hidden cameras only),
## 4 = plain white things (filter off), 8 = eyes (filter on), 16 = reflections only.

const LAYER_WORLD := 1
const LAYER_PAINT := 2
const LAYER_WHITE := 4
const LAYER_EYES := 8
const LAYER_REFLECTION := 16
const LAYER_PORTRAIT := 512       # nothing is on it, but cameras that take pictures say so with it, see portrait.gd

const ATLAS_SIZE := 1024
const MAX_THINGS := 62 # ids are 6 bits; 0 is nothing and 63 is the environment
## Blocks are never smaller or larger than this many per screen height.
const MOST_ROWS := 260.0
const FEWEST_ROWS := 24.0

var block_size := 0.05
var enabled := true:
	set = set_enabled

var _views: Array[SubViewport] = [] # what the camera sees, and the same mirrored in the floor
var _cameras: Array[Camera3D] = []
var _materials: Array[ShaderMaterial] = []
var _atlas := SubViewport.new()
var _rects: Array[ColorRect] = []
var _sprites: Array[MeshInstance3D] = []
var _quad := QuadMesh.new()


func _ready() -> void:
	process_priority = 100 # after everything has moved
	_quad.size = Vector2(2, 2)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	for mirrored: bool in [false, true]:
		var view := SubViewport.new()
		view.use_hdr_2d = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		var cam := Camera3D.new()
		cam.environment = env
		cam.cull_mask = LAYER_PAINT | LAYER_REFLECTION if mirrored else LAYER_PAINT
		view.add_child(cam)
		_views.append(view)
		_cameras.append(cam)
	_atlas.size = Vector2i(ATLAS_SIZE, ATLAS_SIZE)
	_atlas.disable_3d = true
	_atlas.transparent_bg = true
	_atlas.use_hdr_2d = true
	_atlas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_atlas)
	for i in 2:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/soft_draw.gdshader")
		mat.render_priority = -2 if i == 1 else 0
		mat.set_shader_parameter("mirrored", i == 1)
		mat.set_shader_parameter("mask_tex", _views[i].get_texture())
		mat.set_shader_parameter("atlas_tex", _atlas.get_texture())
		_materials.append(mat)
	get_window().size_changed.connect(_resize)
	_resize()


func painted_picture() -> Texture2D:
	return _views[0].get_texture()


func mirrored_picture() -> Texture2D:
	return _views[1].get_texture()


func set_look(rim: float, glitch: float, reflection: float) -> void:
	for mat in _materials:
		mat.set_shader_parameter("rim", rim)
		mat.set_shader_parameter("glitch", glitch)
	_materials[1].set_shader_parameter("strength", reflection)


func set_enabled(on: bool) -> void:
	enabled = on
	var camera := get_viewport().get_camera_3d()
	camera.cull_mask = LAYER_WORLD | (LAYER_EYES if on else LAYER_WHITE)


## 1 is every dot of the window. The world behind it has to be drawn at the same scale.
var fine := 1.0:
	set(value):
		if fine != value:
			fine = value
			if not _views.is_empty():
				_resize()


func _resize() -> void:
	for view in _views:
		view.size = Vector2i(Vector2(get_window().size) * fine).max(Vector2i(16, 16))


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# The same view reflected in the floor. Flipping local Y keeps it a valid
	# rotation; the shaders flip the picture back.
	var flip := Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3.ZERO)
	_cameras[0].global_transform = camera.global_transform
	_cameras[1].global_transform = flip * camera.global_transform * flip
	for cam in _cameras:
		cam.fov = camera.fov
		cam.near = camera.near
		cam.far = camera.far

	var entries: Array[Dictionary] = []
	if enabled:
		var things := _numbered_things()
		# If everything doesn't fit in the atlas, use slightly bigger blocks.
		var coarser := 1.0
		var finest := 0.0
		for attempt in 16:
			entries.clear()
			for thing in things:
				for mirror in 2:
					if mirror == 1 or not thing.reflection_only:
						_add_entry(entries, thing, mirror, coarser, finest)
			if _pack(entries):
				break
			if finest < 1.0:
				finest = maxf(finest * 1.5, 0.3)
			else:
				coarser *= 1.25
	_show(entries)


## The nearest things get a number and are filtered; any beyond the limit are drawn plainly.
func _numbered_things() -> Array[SoftThing]:
	var eye := get_viewport().get_camera_3d().global_position
	var things: Array[SoftThing] = []
	for thing: SoftThing in get_tree().get_nodes_in_group("soft_things"):
		if thing.is_visible_in_tree():
			things.append(thing)
		else:
			thing.thing_id = 0
	if things.size() > MAX_THINGS:
		things.sort_custom(func(a: SoftThing, b: SoftThing) -> bool:
			return a.global_position.distance_squared_to(eye) < b.global_position.distance_squared_to(eye))
	var used := {}
	for i in things.size():
		things[i].plain = i >= MAX_THINGS
		if things[i].plain:
			things[i].thing_id = 0
		used[things[i].thing_id] = true
	things.resize(mini(things.size(), MAX_THINGS))
	var next := 1
	for thing in things:
		if thing.thing_id == 0:
			while used.has(next):
				next += 1
			thing.thing_id = next
			used[next] = true
	return things


## Works out where a thing is on screen, and which blocks cover it.
func _add_entry(entries: Array[Dictionary], thing: SoftThing, mirror: int, coarser: float, finest := 0.0) -> void:
	var cam := _cameras[mirror]
	var screen := Vector2(_views[mirror].size)
	var focal := screen.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	var to_cam := cam.global_transform.affine_inverse()
	var to_thing := to_cam * thing.global_transform
	var area := Rect2()
	var behind := 0
	for i in 8:
		var p := to_thing * thing.bounds.get_endpoint(i)
		if p.z > -cam.near:
			behind += 1
			continue
		var at := screen * 0.5 + Vector2(p.x, -p.y) / -p.z * focal
		area = Rect2(at, Vector2.ZERO) if i == behind else area.expand(at)
	if behind == 8:
		return
	if behind > 0:
		area = Rect2(Vector2.ZERO, screen) # we're right up against it
	# Blocks have a real-world size, so a thing keeps the same detail at any distance.
	var anchor := to_cam * thing.anchor()
	var depth := maxf(-anchor.z, 0.4)
	var by := thing.grain * clampf(maxf(thing.fineness, finest) * (1.0 if mirror == 0 else 1.6), thing.fineness, 1.0)
	var px := clampf(block_size * by * focal / depth, screen.y / MOST_ROWS, screen.y / FEWEST_ROWS * by) * coarser
	area = area.grow(px).intersection(Rect2(Vector2.ZERO, screen))
	if not area.has_area():
		return
	var origin := screen * 0.5 + Vector2(anchor.x, -anchor.y) / depth * focal
	var first := ((area.position - origin) / px).floor() - Vector2.ONE
	var last := ((area.end - origin) / px).ceil() + Vector2.ONE
	entries.append({
		"thing": thing, "mirror": mirror, "first": first, "size": last - first,
		"grid": Vector4(origin.x, origin.y, px, depth),
	})


## Gives every entry its own place in the atlas, in rows. False if they don't fit.
func _pack(entries: Array[Dictionary]) -> bool:
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.size.y > b.size.y)
	var at := Vector2.ZERO
	var row := 0.0
	for e in entries:
		if at.x + e.size.x > ATLAS_SIZE:
			at = Vector2(0, at.y + row)
			row = 0.0
		if e.size.x > ATLAS_SIZE or at.y + e.size.y > ATLAS_SIZE:
			return false
		e.cell = Rect2(at, e.size)
		at.x += e.size.x
		row = maxf(row, e.size.y)
	return true


func _show(entries: Array[Dictionary]) -> void:
	while _rects.size() < entries.size():
		var new_rect := ColorRect.new()
		new_rect.material = ShaderMaterial.new()
		new_rect.material.shader = preload("res://shaders/blocks.gdshader")
		_atlas.add_child(new_rect)
		_rects.append(new_rect)
		var new_sprite := MeshInstance3D.new()
		new_sprite.mesh = _quad
		new_sprite.layers = LAYER_WORLD
		new_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		new_sprite.extra_cull_margin = 16384.0 # the shader places it on screen
		add_child(new_sprite)
		_sprites.append(new_sprite)
	for i in _rects.size():
		var used := i < entries.size()
		_rects[i].visible = used
		_sprites[i].visible = used
		if not used:
			continue
		var e := entries[i]
		var thing: SoftThing = e.thing
		var cell := Vector4(e.cell.position.x, e.cell.position.y, e.size.x, e.size.y)
		_rects[i].position = e.cell.position
		_rects[i].size = e.size
		var mat: ShaderMaterial = _rects[i].material
		mat.set_shader_parameter("mask_tex", _views[e.mirror].get_texture())
		mat.set_shader_parameter("screen_size", Vector2(_views[e.mirror].size))
		mat.set_shader_parameter("grid", e.grid)
		mat.set_shader_parameter("cell", cell)
		mat.set_shader_parameter("first", e.first)
		mat.set_shader_parameter("thing_id", thing.thing_id)
		mat.set_shader_parameter("vivid", thing.vivid)
		# Nearer things are drawn later, going by where the sprite node is.
		_sprites[i].global_position = thing.anchor()
		_sprites[i].material_override = _materials[e.mirror]
		_sprites[i].set_instance_shader_parameter("grid", e.grid)
		_sprites[i].set_instance_shader_parameter("cell", cell)
		_sprites[i].set_instance_shader_parameter("info", Vector4(e.first.x, e.first.y, thing.thing_id, thing.vivid))
