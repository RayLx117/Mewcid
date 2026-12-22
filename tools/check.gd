extends SceneTree
## Automatic checks that need no graphics. Prints FAIL lines and exits with 1 if any fail.
## godot --headless --path . --fixed-fps 30 --script tools/check.gd -- [things to make] [seed]

const FOLDER := "user://check_world"

var _failed := false


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var goal := int(args[0]) if args.size() > 0 else 40
	var number := int(args[1]) if args.size() > 1 else 1
	World.folder = FOLDER + str(number)
	_clear_folder()
	_check_designs(number)
	await _check_controls()
	await _check_physics(number)
	await _check_long_life(goal, number)
	await _check_saving()
	_clear_folder()
	print("FAILED" if _failed else "All checks passed")
	quit(1 if _failed else 0)


func _open_world(moving := false) -> Node3D:
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.get_node("Cat/Mind").set_process(moving)
	root.add_child(main)
	return main


func _close_world(main: Node3D) -> void:
	main.queue_free()
	await process_frame


# --- Designs -------------------------------------------------------------------------------

func _check_designs(number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	for recipe in StarterDesigns.LIST:
		var d := Design.from_recipe(recipe)
		_check(d.problem == "", "the %s can be built %s" % [recipe.name, d.problem], true)
		_check(Design.colors_of(recipe).size() == 6, "the %s has colours" % recipe.name, true)
	for i in 60:
		_check(Design.from_recipe(StarterDesigns.varied(rng, [])).problem == "", "variations can be built", true)
	# Nonsense must be turned down, not crash or hang.
	var junk := [null, -5, 1e30, NAN, "x", [], [1, 2], [1, "a", {}], {}, true, [999, 999, 999], [3, 3, 3], [0, 0, 0], "ball", "line"]
	var accepted := 0
	for i in 400:
		var parts := []
		for k in rng.randi_range(0, 4):
			var part := {}
			for key: String in ["shape", "at", "size", "from", "to", "thick", "color", "mirror", "carve", "axis"]:
				if rng.randf() < 0.7:
					part[key] = junk[rng.randi() % junk.size()]
			parts.append(part if rng.randf() < 0.9 else junk[rng.randi() % junk.size()])
		var d := Design.from_recipe({"name": junk[rng.randi() % junk.size()], "parts": parts if rng.randf() < 0.95 else junk[rng.randi() % junk.size()]})
		if d.problem == "":
			accepted += 1
			_check(d.order.size() > 0 and d.size.x <= 25 and d.size.y <= 30 and d.size.z <= 25, "accepted designs are buildable", true)
	print("ok    400 nonsense designs handled (%d were buildable after all)" % accepted)


# --- The player ----------------------------------------------------------------------------

func _check_controls() -> void:
	var main := _open_world()
	await process_frame
	var player: Player = main.player
	var start := player.position
	_key(KEY_W, true)
	await _frames(20)
	_key(KEY_W, false)
	_check(player.position.z < start.z - 0.5, "W walks forward")
	await _frames(20)
	_check(player.velocity.length() < 0.05, "stops when W is released")
	player.pitch = 9.0
	_check(player.pitch < 1.5, "can't look past straight up")
	_key(KEY_H, true)
	await _frames(2)
	_check(main.panel.visible, "H opens the menu")
	_key(KEY_H, false)
	_key(KEY_ESCAPE, true)
	await _frames(2)
	_check(not main.panel.visible, "Esc closes the menu")
	_key(KEY_ESCAPE, false)
	_key(KEY_F, true)
	await _frames(2)
	_check(not main.filter.enabled, "F turns the filter off")
	_key(KEY_F, false)
	for run: Array in [
			[Vector3(0, 0, 3), Vector3(0, 0, -1), "the cat"],
			[Vector3(-3.0, 0, -3.4), Vector3(-1, 0, 0), "the bed"],
			[Vector3(1.8, 0, -4), Vector3(0, 0, -1), "a wall"]]:
		player.position = run[0]
		player.look_at(player.position + run[1])
		_key(KEY_W, true)
		_key(KEY_SHIFT, true)
		await _frames(90)
		_key(KEY_W, false)
		_key(KEY_SHIFT, false)
		_check(player.position.z > -8.0 and player.position.x > -8.0 and _touching(player, 0.25) == "", "can't walk through " + run[2])
		_check(player.position.distance_to(main.cat.position) > 0.5, "stays out of the cat, at " + run[2])
	await _close_world(main)
	_clear_folder()


# --- Physics --------------------------------------------------------------------------------

## The real thing, not pretend: does what the cat changes actually change what happens?
func _check_physics(number: int) -> void:
	var main := _open_world()
	await process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var known := {}
	var kinds := Play.KINDS.keys()
	var results := {}
	var plays := []
	# All at once, far apart.
	for i in kinds.size():
		for step: int in [0, 2, 4]:
			var play := Play.new()
			play.position = Vector3(i * 12.0 - 24.0, 0, 60.0 + step * 6.0)
			main.add_child(play)
			play.setup(rng, kinds[i])
			play.arrange(step)
			plays.append(play)
	for f in 600:
		await physics_frame
		for play: Play in plays:
			play.tick(1.0 / 30.0)
		if plays.all(func(p: Play) -> bool: return p.is_arranged()):
			break
	for play: Play in plays:
		play.let_go()
	await _physics_frames(60)
	for play: Play in plays:
		_check(not play.is_disturbed(), "%s %d stands up by itself" % [play.kind, play.step], true)
		play.poke()
	for f in 700:
		await physics_frame
		if plays.all(func(p: Play) -> bool: return p.has_settled()):
			break
	for play: Play in plays:
		_check(play.has_settled(), "%s ends" % play.kind, true)
		if not results.has(play.kind):
			results[play.kind] = []
		results[play.kind].append(snappedf(play.outcome(), 0.01))
		var before := Play.curiosity(known, play.kind, play.step)
		for k in 4:
			Play.learn(known, play.kind, play.step, play.outcome())
		_check(Play.curiosity(known, play.kind, play.step) < before, "gets bored of what it can predict", true)
	print("      outcomes at low, middle, high: ", results)
	var varied := 0
	for kind: String in results:
		if results[kind].max() - results[kind].min() > 0.1:
			varied += 1
	_check(varied >= 3, "changing things changes what happens, in %d of %d experiments" % [varied, results.size()])
	await _close_world(main)


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


# --- A long life ---------------------------------------------------------------------------

func _check_long_life(goal: int, number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	var cat: MewCat = main.cat
	mind.with_pictures = false
	mind.use_rng_seed(number)
	world.rng.seed = number
	var rng := RandomNumberGenerator.new()
	rng.seed = number + 100
	var seconds := 0.0
	var since_new := 0.0
	var longest := 0.0
	var made := 0
	var building := false
	var closest := INF
	var i := 0
	while world.items.size() < goal and seconds < goal * 1500.0:
		mind.tick(CatMind.STEP)
		seconds += CatMind.STEP
		since_new += CatMind.STEP
		if mind.job.get("type") == "piece" and mind.job.placed > 30:
			building = true
		i += 1
		if world.items.size() > made:
			made = world.items.size()
			longest = maxf(longest, since_new)
			since_new = 0.0
		if i % 4000 == 0: # the player keeps turning up, sometimes right in the way
			var near := Vector2(cat.position.x, cat.position.z) if rng.randf() < 0.6 else Vector2.ZERO
			var p := world.ground.random_place(near, 5.0, rng)
			main.player.position = Vector3(p.x, 0, p.y)
		if i % 20 == 0:
			var here := Vector2(cat.position.x, cat.position.z)
			for wall in world.ground._walls:
				closest = minf(closest, here.distance_to(here.clamp(wall.position, wall.end)))
	_check(made >= goal, "made %d things in %.1f simulated hours (longest wait %.0f min)" % [made, seconds / 3600.0, longest / 60.0])
	_check(mind.experiments > goal / 5, "played with physics %d times" % mind.experiments)
	_check(mind.performances > goal / 20, "acted things out %d times" % mind.performances)
	_check(building, "sculptures go up cube by cube")
	for item in world.items:
		if item.type == "piece" and item.care > 0.12 + 0.001:
			_check(int(item.placed) == Design.from_recipe(item.recipe).order.size(), "finished sculptures are complete", true)
	_check(closest > 0.3, "the cat never walked into anything (closest %.2f m)" % closest)
	_check(mind.rescues == 0, "the cat never got stuck (%d rescues, gave up %d times)" % [mind.rescues, mind.given_up])

	var types := {}
	var names := {}
	var areas: Array[Rect2] = []
	for item in world.items:
		types[item.type] = types.get(item.type, 0) + 1
		if item.has("recipe"):
			names[item.recipe.name] = true
		var area := World.area_of(item)
		for other in areas:
			_check(not area.intersects(other), "things never overlap", true)
		areas.append(area)
	_check(types.size() == 3, "makes different kinds of things: %s, %d subjects" % [types, names.size()])
	# From where the cat is, it must be able to reach the front of everything it made.
	var cut_off := 0
	for item in world.items:
		var area := World.area_of(item)
		var front := Vector2(0, -1).rotated(-int(item.turn) * PI * 0.5)
		var spot := world.ground.nearest_free(area.get_center() + front * (area.size.length() * 0.5 + 0.8))
		if world.ground.path(Vector2(cat.position.x, cat.position.z), spot).is_empty():
			cut_off += 1
	_check(cut_off == 0, "everything can still be walked up to")
	await _close_world(main)


# --- Saving --------------------------------------------------------------------------------

func _check_saving() -> void:
	# Stop in the middle of building something.
	var main := _open_world()
	await process_frame
	var mind: CatMind = main.mind
	mind.with_pictures = false
	for i in 400000:
		mind.tick(CatMind.STEP)
		if mind.job.get("type") == "piece" and mind.job.placed > 30:
			break
	main.world.save()
	var count: int = main.world.items.size()
	var job: Dictionary = mind.job.duplicate(true)
	_check(job.get("type") == "piece", "stopped halfway through a %s" % job.get("recipe", {}).get("name"))
	await _close_world(main)

	main = _open_world()
	await process_frame
	_check(main.world.items.size() == count, "all %d things are still there after coming back" % count)
	_check(int(main.mind.job.get("placed", -1)) == int(job.placed), "it carries on where it left off")
	main.mind.with_pictures = false
	for i in 400000:
		main.mind.tick(CatMind.STEP)
		if main.world.items.size() > count:
			break
	_check(main.world.items.size() == count + 1 and main.world.items[-1].seed == job.seed, "and finishes it")
	main.world.save()
	await _close_world(main)

	# Damage the save: it must fall back to an older copy.
	var file := FileAccess.open(World.folder.path_join("world.json"), FileAccess.WRITE)
	file.store_string("{\"version\": 1, \"items\": [{\"typ")
	file.close()
	main = _open_world()
	await process_frame
	_check(main.world.items.size() >= count, "a damaged save falls back to an older copy (%d things)" % main.world.items.size())
	# One bad thing in a good save is left out; the rest stays.
	main.world.items.append({"type": "piece", "at": [0, 0], "turn": 0})
	var good: int = main.world.items.size() - 1
	main.world.save()
	main.world.items.pop_back()
	main.world.mind = null
	await _close_world(main)
	main = _open_world()
	await process_frame
	_check(main.world.items.size() == good, "one broken thing doesn't spoil the rest")
	await _close_world(main)


# --- Helpers -------------------------------------------------------------------------------

func _clear_folder() -> void:
	# Only ever the checks' own folder.
	if World.folder.begins_with(FOLDER) and DirAccess.dir_exists_absolute(World.folder):
		for name in DirAccess.get_files_at(World.folder):
			DirAccess.remove_absolute(World.folder.path_join(name))
		DirAccess.remove_absolute(World.folder)


func _touching(node: Node3D, radius: float) -> String:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = SphereShape3D.new()
	query.shape.radius = radius
	query.transform.origin = node.global_position + Vector3(0, radius + 0.1, 0)
	query.collision_mask = 1
	var hits := node.get_world_3d().direct_space_state.intersect_shape(query, 1)
	return "" if hits.is_empty() else String(hits[0].collider.name)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _check(ok: bool, what: String, quiet := false) -> void:
	if not ok or not quiet:
		print(("ok    " if ok else "FAIL  ") + what)
	_failed = _failed or not ok
