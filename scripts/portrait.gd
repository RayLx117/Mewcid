class_name Portrait
extends RefCounted
## A picture of a building, built or only drawn. For a moment it stands in a small world of its own, where it is always day, and a camera
## looks at it.

const OUTSIDE := Vector2(-900.0, -900.0)


## The picture, or null where nothing can be drawn. Wait for it.
static func of(world: World, plan: Dictionary, size := Vector2i(1280, 800)) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var view := SubViewport.new() # with a day of its own: at night one would see nothing
	view.own_world_3d = true
	view.size = size
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	world.add_child(view)
	var there := Node3D.new()
	view.add_child(there)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("2a3560")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c3cdf0")
	env.environment.ambient_light_energy = 0.55
	view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	view.add_child(sun)
	var shown := Buildings.Shown.new(world.buildings, {"id": -1, "plan": plan, "phase": "done", "step": 0, "name": ""})
	there.add_child(shown)
	shown.position = Vector3(OUTSIDE.x, 0.0, OUTSIDE.y)
	shown._instance(Buildings.Shown._multimesh(shown._keep)) # only what one sees of it: nothing out there has to be solid
	var area := Blueprint.area_of(plan)
	var floor_of_it := MeshInstance3D.new()
	floor_of_it.mesh = PlaneMesh.new()
	(floor_of_it.mesh as PlaneMesh).size = Vector2.ONE * maxf(area.size.x, area.size.y) * 8.0
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color("6d7196")
	plain.roughness = 1.0
	floor_of_it.material_override = plain
	floor_of_it.position = Vector3(OUTSIDE.x, -0.03, OUTSIDE.y)
	there.add_child(floor_of_it)
	var eye := Camera3D.new()
	view.add_child(eye)
	eye.cull_mask = BlockFilter.LAYER_WORLD | BlockFilter.LAYER_WHITE | BlockFilter.LAYER_PORTRAIT # not what only the hidden cameras see
	var high := Blueprint.height_of(plan)
	var far := maxf(maxf(area.size.x, area.size.y), high * 1.25)
	var door := Vector2(plan.openings[0][0], plan.openings[0][1]) - area.get_center() if not plan.get("openings", []).is_empty() else Vector2(0, 1)
	var front := Vector2(signf(door.x), 0) if absf(door.x) / area.size.x > absf(door.y) / area.size.y else Vector2(0, 1.0 if door.y >= 0.0 else -1.0)
	var from := OUTSIDE + (front + front.orthogonal() * -0.62) * far
	eye.fov = 52.0 if plan.get("kind", "") in ["street", "garden"] else 66.0
	var up := high * 0.55 + 3.0 if plan.get("kind", "") != "street" else far * 0.62 # a floor is looked at from above
	eye.look_at_from_position(Vector3(from.x, up, from.y), Vector3(OUTSIDE.x, high * 0.4, OUTSIDE.y))
	eye.far = far * 6.0
	var side := Vector3(from.x - OUTSIDE.x, 0.0, from.y - OUTSIDE.y).normalized()
	sun.look_at_from_position(Vector3.ZERO, -(side.rotated(Vector3.UP, 0.7) + Vector3(0, 1.1, 0)))
	sun.directional_shadow_max_distance = far * 4.0
	for i in 6:
		await world.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	view.queue_free()
	return image
