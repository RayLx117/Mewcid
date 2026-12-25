class_name CubeShot
extends SubViewport
## A small picture of a thing in cubes, the way it would stand here. One after the other. Nothing where nothing can be drawn.

signal is_free

var busy := false


func _init(wide: Vector2i) -> void:
	size = wide
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("1d2b52")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aebfe8")
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 20, 0)
	add_child(sun)
	add_child(Camera3D.new())
	var it := MultiMeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.9
	it.material_override = paint
	add_child(it)


## done gets a Texture2D or null.
func take(recipe: Dictionary, done: Callable, colors: Array = []) -> void:
	while busy:
		await is_free
	busy = true
	var shot: Texture2D = null
	var d: Design = Design.from_recipe(recipe) if not recipe.is_empty() else null
	if d and d.problem == "" and not d.cells.is_empty() and DisplayServer.get_name() != "headless":
		_put(d, colors if not colors.is_empty() else Design.colors_of(recipe))
		render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		shot = ImageTexture.create_from_image(get_texture().get_image())
	busy = false
	if done.is_valid():
		done.call(shot)
	is_free.emit()


func _put(d: Design, colors: Array) -> void:
	var keys: Array = d.cells.keys()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = keys.size()
	var box := AABB(Vector3(keys[0]), Vector3.ZERO)
	for i in keys.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(keys[i])))
		mm.set_instance_color(i, colors[clampi(int(d.cells[keys[i]]), 0, colors.size() - 1)])
		box = box.expand(Vector3(keys[i]))
	(get_child(3) as MultiMeshInstance3D).multimesh = mm
	var cam: Camera3D = get_child(2)
	var far := (box.size.length() * 0.5 + 1.0) / sin(deg_to_rad(18.0))
	var flat := box.size.z < 1.5 # a picture is looked at from the front
	cam.near = far * 0.05
	cam.far = far * 3.0
	cam.fov = 36.0
	cam.look_at_from_position(box.get_center() + (Vector3(0.12, 0.1, 1.0) if flat else Vector3(0.62, 0.42, 0.9)).normalized() * far, box.get_center())
