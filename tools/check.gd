extends SceneTree
## Automatic checks that need no graphics. Prints FAIL lines and exits with 1 if any fail.
## godot --headless --path . --fixed-fps 30 --script tools/check.gd

var _failed := false


func _initialize() -> void:
	_run()


func _run() -> void:
	seed(12345)
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var player: Player = main.player
	var cat: MewCat = main.cat

	# Walking, looking and the menu.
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
	main.set_filter(true)

	# Running into the cat, a podium and a wall.
	main.get_node("Cat/Stroll").active = false
	for run: Array in [
			[Vector3(0, 0, 3), Vector3(0, 0, -1), "the cat"],
			[Vector3(-3.4, 0, -2), Vector3(0, 0, -1), "a podium"],
			[Vector3(1.8, 0, -4), Vector3(0, 0, -1), "a wall"]]:
		player.position = run[0]
		player.look_at(player.position + run[1])
		_key(KEY_W, true)
		_key(KEY_SHIFT, true)
		await _frames(90)
		_key(KEY_W, false)
		_key(KEY_SHIFT, false)
		_check(player.position.z > -8.0 and _touching(player, 0.25) == "", "can't walk through " + run[2])
		_check(player.position.distance_to(cat.position) > 0.5, "stays out of the cat, at " + run[2])

	# Twenty minutes of strolling, with the player standing in different places.
	main.get_node("Cat/Stroll").active = true
	var walked := 0.0
	var longest_rest := 0.0
	var rest := 0.0
	var last := cat.position
	for i in 36000:
		if i % 3000 == 0:
			player.position = Vector3(randf_range(-4, 4), 0, randf_range(2, 5))
		await process_frame
		walked += cat.position.distance_to(last)
		rest = 0.0 if cat.speed > 0.2 else rest + 1.0 / 30.0
		longest_rest = maxf(longest_rest, rest)
		last = cat.position
		if i % 15 == 0:
			var hit := _touching(cat, 0.35)
			if hit != "":
				_check(false, "the cat walked into %s at %s" % [hit, cat.position])
				break
	_check(walked > 150.0, "the cat keeps strolling (%.0f m, longest rest %.0f s)" % [walked, longest_rest])
	_check(longest_rest < 60.0, "the cat never gets stuck")

	print("FAILED" if _failed else "All checks passed")
	quit(1 if _failed else 0)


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


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	_failed = _failed or not ok
