class_name Portrait
extends RefCounted
## A picture of a building that nobody has built yet. For a moment it stands far outside, where nobody can be, and a camera looks at it.

const OUTSIDE := Vector2(-900.0, -900.0)


## The picture, or null where nothing can be drawn. Wait for it.
static func of(world: World, plan: Dictionary, size := Vector2i(1280, 800)) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var there := Node3D.new()
	world.add_child(there)
	var shown := Buildings.Shown.new(world.buildings, {"id": -1, "plan": plan, "phase": "done", "step": 0, "name": ""})
	there.add_child(shown)
	shown.position = Vector3(OUTSIDE.x, 0.0, OUTSIDE.y)
	shown._instance(Buildings.Shown._multimesh(shown._keep)) # only what one sees of it: nothing out there has to be solid
	var area := Blueprint.area_of(plan)
	var floor_of_it := MeshInstance3D.new()
	floor_of_it.mesh = PlaneMesh.new()
	(floor_of_it.mesh as PlaneMesh).size = Vector2.ONE * maxf(area.size.x, area.size.y) * 8.0
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color("8f8ba6")
	plain.roughness = 1.0
	floor_of_it.material_override = plain
	floor_of_it.position = Vector3(OUTSIDE.x, -0.03, OUTSIDE.y)
	there.add_child(floor_of_it)
	var view := SubViewport.new()
	view.size = size
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.world_3d = world.get_world_3d()
	there.add_child(view)
	var eye := Camera3D.new()
	view.add_child(eye)
	var high := Blueprint.height_of(plan)
	var far := maxf(maxf(area.size.x, area.size.y), high * 1.25)
	var door := Vector2(plan.openings[0][0], plan.openings[0][1]) - area.get_center() if not plan.get("openings", []).is_empty() else Vector2(0, 1)
	var front := Vector2(signf(door.x), 0) if absf(door.x) / area.size.x > absf(door.y) / area.size.y else Vector2(0, 1.0 if door.y >= 0.0 else -1.0)
	var from := OUTSIDE + (front + front.orthogonal() * -0.62) * far
	eye.look_at_from_position(Vector3(from.x, high * 0.55 + 3.0, from.y), Vector3(OUTSIDE.x, high * 0.42, OUTSIDE.y))
	eye.far = far * 6.0
	for i in 6:
		await world.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	there.queue_free()
	return image
