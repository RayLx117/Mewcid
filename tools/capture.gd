extends SceneTree
## Saves pictures of the world, for checking the look without playing it.
## godot --path . --fixed-fps 30 --script tools/capture.gd -- <output folder> [shot ...]

## Each shot first lets the cat live for a while, very fast, in a folder of its own.

# at: where you stand, yaw: which way you face, look: up or down. Angles in degrees.
# things: how many things the cat has made already. job: what it is in the middle of, and
# how far. watch: stand and look at that work, from this far away.
const SHOTS := {
	"start": {},
	"computer": {"at": Vector3(6.4, 0, 12.5), "to": Vector3(0, 4.6, 0)},
	"computer_front": {"things": 8, "at": Vector3(-1.4, 0, 8.6), "to": Vector3(0, 3.9, 0)},
	"computer_map": {"things": 14, "at": Vector3(-0.7, 0, -3.6), "to": Vector3(0, 1.45, -1.5)},
	"computer_close": {"at": Vector3(-1.1, 0, 4.5), "to": Vector3(0.1, 1.35, 1.6)},
	"computer_up": {"at": Vector3(3.3, 0, 4.6), "to": Vector3(0, 6.4, 0)},
	"computer_far": {"things": 14, "at": Vector3(-23, 0, 21), "to": Vector3(0, 7.5, 0)},
	"computer_tap": {"things": 3, "tap": 2, "after": 34},
	"look_page": {"things": 6, "at": Vector3(-2.2, 0, 8.6), "to": Vector3(0, 3.9, 0), "page": "teapot"},
	"look_known": {"things": 6, "at": Vector3(-1.4, 0, 8.0), "to": Vector3(0, 3.9, 0), "page": "aloe vera", "line": 1},
	"look_live": {"at": Vector3(-1.4, 0, 8.0), "to": Vector3(0, 3.9, 0), "page": "Sea otter", "line": 1},
	"look_offers": {"things": 6, "at": Vector3(-1.4, 0, 8.0), "to": Vector3(0, 3.9, 0), "offers": true},
	"word_puzzle": {"at": Vector3(-1.4, 0, 8.0), "to": Vector3(0, 3.9, 0), "puzzle": 7},
	"your_puzzle": {"at": Vector3(2.75, 0, 0), "to": Vector3(1.5, 1.6, 0), "puzzle": 3, "yours": ["whale", "moist", "tiger"]},
	"computer_page": {"things": 8, "at": Vector3(-2.6, 0, 8.4), "to": Vector3(0, 3.7, 0), "page": "owl"},
	"menu": {"menu": true},
	"beside": {"at": Vector3(1.9, 0, 3.0), "yaw": -8.0, "look": -6.0},
	"plan": {"things": 2, "job": "piece", "done": 0.0, "watch": 4.6},
	"building": {"things": 3, "job": "piece", "done": 0.45, "watch": 4.6},
	"drawing": {"things": 1, "job": "drawing", "done": 0.6, "watch": 3.2},
	"making_furniture": {"things": 4, "job": "furniture", "done": 0.5, "watch": 4.0},
	"world": {"things": 14, "overview": 9.0},
	"world_white": {"things": 14, "overview": 9.0, "filter": false},
	"crowded": {"fill": 75, "things": 75, "overview": 13.0},
	# These need a world that has been lived in: set MEWCID_WORLD to its folder.
	"above": {"above": 34.0},
	"above_far": {"above": 75.0},
	"place": {"place": 1},
	"place2": {"place": 2},
	"place3": {"place": 3},
	"carry": {"carry": true},
	"yard": {"place": "yard"},
	"way": {"way": true},
	"hundreds": {"fill": 400, "things": 400, "overview": 13.0},
	"near_piece": {"things": 6, "near": "piece"},
	"near_drawing": {"things": 8, "near": "drawing"},
	"tower": {"things": 1, "play": "tower", "step": 3, "stage": "wonder"},
	"tower_falls": {"things": 1, "play": "tower", "step": 4, "stage": "watch", "after": 22},
	"dominoes": {"things": 1, "play": "dominoes", "step": 1, "stage": "watch", "after": 26},
	"roll": {"things": 1, "play": "roll", "step": 3, "stage": "watch", "after": 40},
	"drop": {"things": 1, "play": "drop", "step": 3, "stage": "watch", "after": 24},
	"drift": {"things": 1, "play": "drift", "step": 4, "stage": "watch", "after": 60},
	"act_whale": {"things": 2, "act": "whale", "after": 50},
	"act_snail": {"things": 2, "act": "snail", "after": 50},
	"happy": {"things": 3, "feel": {"joy": 0.8, "pride": 0.7, "interest": 0.5}, "portrait": 3.4},
	"sad": {"things": 3, "feel": {"joy": -0.85, "company": -0.8, "interest": -0.3}, "portrait": 3.4},
	"frustrated": {"things": 3, "feel": {"calm": -0.9, "joy": -0.1}, "portrait": 3.4},
	"bored": {"things": 3, "feel": {"interest": -0.95, "joy": 0.0}, "portrait": 3.4},
	"scared": {"things": 3, "feel": {"safety": -0.9, "calm": -0.2}, "portrait": 3.4},
	"thinking": {"things": 3, "ponder": "piece", "clear": 0.75, "portrait": 4.4},
	"unsure": {"things": 3, "ponder": "drawing", "clear": 0.15, "portrait": 4.4},
	"thinking_play": {"things": 3, "ponder": "play", "clear": 0.8, "portrait": 4.4},
	"talking": {"things": 3, "feel": {}, "portrait": 5.0, "say": [["what if it floated?", "idea"], ["it won't fall.", "plain"], ["nothing works.", "angry"], ["wait, what?", "surprise"]]},
	"talking_soft": {"things": 3, "feel": {}, "portrait": 5.0, "say": [["it's a heavy day.", "sad"], ["too close.", "scared"], ["so tired.", "sleepy"], ["i still like this one.", "happy"]]},
	"asleep": {"things": 6, "sleep": true},
	"notebook": {"things": 9, "at": Vector3(-11.5, 0, -3.2), "yaw": 90.0, "look": -20.0, "read": true},
	"notebook_stand": {"things": 3, "at": Vector3(-10.8, 0, -2.4), "yaw": 72.0, "look": -14.0},
	"story": {"things": 6, "near": "piece", "read": true},
	"meters": {"things": 9, "meters": true},
	"nap_corner": {"at": Vector3(-8.8, 0, -9.2), "yaw": 62.0, "look": -8.0},
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Switchboard.pretend = not OS.has_environment("MEWCID_ONLINE") # no bothering anyone for a picture
	var names: Array = args.slice(1) if args.size() > 1 else SHOTS.keys()
	World.folder = "user://capture_world_%d" % OS.get_process_id()
	for shot: String in names:
		var o: Dictionary = SHOTS[shot]
		if OS.has_environment("MEWCID_WORLD"):
			World.folder = OS.get_environment("MEWCID_WORLD")
		else:
			_clear()
		if o.has("things") and not OS.has_environment("MEWCID_WORLD"):
			await _live(o)
		var main: Node3D = load("res://scenes/main.tscn").instantiate()
		var started := Time.get_ticks_msec()
		root.add_child(main)
		await process_frame
		print("%s: %d things opened in %d ms" % [shot, main.world.items.size(), Time.get_ticks_msec() - started])
		main.player.position = o.get("at", main.player.position)
		main.player.rotation_degrees.y = o.get("yaw", main.player.rotation_degrees.y)
		main.player.pitch = deg_to_rad(o.get("look", 0.0))
		if o.has("watch"):
			# Let it walk back to its work and get going again.
			for i in 4000:
				main.mind.tick(CatMind.STEP)
				if main.mind._node and main.mind.doing in ["work", "draw"] and (o.job == "drawing" or main.mind._flight > 0.0):
					break
			for i in 8:
				main.mind.tick(CatMind.STEP)
			_stand_near(main, main.mind._node.global_position, o.watch)
		if o.has("overview"):
			var best := 0.0
			for i in 60: # wherever there is the most open space in front
				var spot: Vector2 = Vector2.from_angle(0.3 + i * 0.043) * o.overview
				var open := 9.0
				for item: Dictionary in main.world.items:
					open = minf(open, Vector2(item.at[0], item.at[1]).distance_to(spot * 0.85))
				if open > best and main.world.ground.is_walkable(spot):
					best = open
					main.player.position = Vector3(spot.x, 0, spot.y)
			_look(main.player, Vector3(0, 1.0, 0))
		if o.has("play"):
			var mind: CatMind = main.mind
			main.player.position = Vector3(20, 0, 20)
			mind._plan_play()
			mind._play.kind = o.play
			mind._play.step = o.step
			mind.set_process(false)
			for i in 9000: # no physics needed until the push
				if mind.doing == o.stage:
					break
				mind.tick(CatMind.STEP)
			mind.set_process(true)
			var play := mind._play
			main.player.position = play.global_transform * Vector3(-3.2, 0, 0.6)
			_look(main.player, play.global_transform * Vector3(0.2, 0.9, -1.2))
			await _frames(o.get("after", 1))
		if o.has("act"):
			var mind: CatMind = main.mind
			mind.acting_as = o.act
			mind._act = Acting.ACTS[o.act]
			mind._walking = false
			mind._be("act", 30.0)
			await _frames(o.after)
			_look(main.player, main.cat.position + Vector3.UP)
			main.player.position = main.cat.position + main.player.basis.z * 3.6
			_look(main.player, main.cat.position + Vector3.UP)
		if o.has("feel"):
			for key: String in o.feel:
				main.world.feelings.now[key] = o.feel[key]
			main.mind._look = main.world.feelings.look()
		if o.has("ponder"):
			main.mind._walking = false
			main.mind._ponder(o.ponder)
			main.mind._timer = 20.0
			main.mind.thought.make_up_mind()
		if o.has("sleep"):
			main.mind._go_to_bed()
			for i in 4000:
				main.mind.tick(CatMind.STEP)
				if main.mind.doing == "sleep":
					break
			main.mind._have_dream()
			main.player.position = Vector3(-9.6, 0, -9.3)
			_look(main.player, main.cat.position + Vector3(0, 1.2, 0))
			_pass(main, 110)
		if o.has("portrait"):
			if not o.has("ponder"):
				main.mind._walking = false
				main.mind._be("rest", 60.0)
				if o.feel.has("safety"):
					main.mind.set_process(false) # it would run away
			var side: Vector3 = main.cat.basis * Vector3(-0.75, 0, -0.65).normalized()
			main.player.position = main.cat.position + side * o.portrait
			_look(main.player, main.cat.position + Vector3(0, 1.75 if o.has("ponder") or o.has("say") else 1.2, 0))
			_pass(main, 100)
			main.mind.thought.clarity = o.get("clear", 0.0)
			for line: Array in o.get("say", []):
				main.mind.words.say(line[0], line[1])
				_pass(main, 34)
			_pass(main, 20)
		if o.has("near"):
			for item: Dictionary in main.world.items:
				if item.type == o.near:
					var front := Vector2(0, -1).rotated(-int(item.turn) * PI * 0.5) * 2.4
					main.player.position = Vector3(item.at[0] + front.x + front.y * 0.2, 0, item.at[1] + front.y - front.x * 0.2)
					_look(main.player, Vector3(item.at[0], 1.2, item.at[1]))
		if o.has("tap"):
			main.mind._walking = false
			main.mind._seat = o.tap
			main.cat.position = main.world.computer.seat(o.tap, 3.5).origin
			main.mind._get_up_on_it()
			_pass(main, 60 + o.after)
			var seat: Transform3D = main.world.computer.seat(o.tap)
			main.player.position = seat * Vector3(-3.4, 0, 1.5)
			_look(main.player, seat * Vector3(0, 1.7, -0.9))
		if o.has("to"):
			_look(main.player, o.to)
		if o.has("page"): # as it will look in step 5
			main.mind.set_process(false)
			var b := Browsing.new(main.mind, o.page)
			main.mind._desk = b
			main.mind._at_desk = "browse"
			for i in 4000:
				if b._state == "read" and b._timer < 1.0 and b._view.line >= o.get("line", 0):
					break
				b.tick(0.05)
				if not Switchboard.pretend and b._state == "wait": # a real answer takes real time
					await create_timer(0.05).timeout
				main.world.computer.screen._clock += 0.05
			await create_timer(0.4).timeout
			main.world.computer.screen._clock += 4.0
			b._timer = 60.0
		if o.has("offers"):
			var b := Browsing.new(main.mind)
			main.mind._desk = b
			b._timer = 60.0
		if o.has("puzzle"):
			var p: WordPuzzle = main.world.puzzle
			while p.its.size() < o.puzzle and not p.is_done(p.its):
				p.its.append(p.think(0.5, ["whale"], main.mind._rng))
			for g: String in o.get("yours", []):
				p.yours.append(g)
			main.world.computer.screen.bring_up({"kind": "puzzle"})
		if o.has("above"): # not something you can do in the game
			main.player.set_process(false)
			main.player.position = Vector3(0, o.above, o.above * 0.62)
			main.player.pitch = -1.05
			main.player.rotation.y = 0.0
		if o.has("place"):
			var parts: Array = main.world.order.parts.filter(func(p: Dictionary) -> bool: return p.kind == "yard" if o.place is String else p.kind == "things")
			parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return main.world.order.members(a).size() > main.world.order.members(b).size())
			var p: Dictionary = parts[0 if o.place is String else o.place - 1]
			var door := Order.door(p)
			var middle := Order.area(p).get_center()
			var back := door + (door - middle).normalized() * 3.2 + (door - middle).normalized().orthogonal() * 1.6
			main.player.position = Vector3(back.x, 0, back.y)
			_look(main.player, Vector3(middle.x, 1.0, middle.y))
		if o.has("carry"):
			var mind: CatMind = main.mind
			var pick: Dictionary = main.world.items.filter(func(i: Dictionary) -> bool: return i.type == "piece" and i.care > 0.5)[0]
			mind._walking = false
			mind.cat.position = Vector3(mind._in_front_of(pick).x, 0, mind._in_front_of(pick).y)
			main.player.position = mind.cat.position + Vector3(3, 0, 3)
			await _settle(main)
			mind._hold = {"item": pick, "from": {"at": World.spot_of(pick), "turn": int(pick.turn), "part": int(pick.part)}, "to": {"at": Vector2(3, 8), "turn": 0, "part": int(pick.part)}, "swapped": false}
			mind._lift()
			_pass(main, 190)
			main.player.position = mind.cat.position + mind.cat.basis * Vector3(-3.6, 0, -2.6)
			_look(main.player, mind.cat.position + Vector3(0, 1.9, 0))
		if o.has("way"):
			main.player.position = Vector3(1.0, 0, 13.0)
			_look(main.player, Vector3(-1.0, 2.0, 0))
		await _settle(main)
		main.set_filter(o.get("filter", true))
		main.show_menu(o.get("menu", false))
		await _frames(8)
		if o.has("read"):
			main.get_node("Journal").open()
			await _frames(3)
		if o.has("meters"):
			main.get_node("Journal")._meters.visible = true
			main.get_node("Journal")._whys.visible = true
			await _frames(3)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(shot + ".png"))
		main.queue_free()
		await process_frame
	_clear()
	quit()


func _live(o: Dictionary) -> void:
	VoxelPiece.skip_meshes = true
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.get_node("Cat/Mind").set_process(false)
	root.add_child(main)
	await process_frame
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(int(o.get("seed", 7)))
	main.world.rng.seed = 7
	main.player.position = Vector3(20, 0, 20)
	while main.world.items.size() < o.get("fill", 0): # no waiting, just put things there
		mind.job = {}
		if main.world.items.size() % 3 == 2:
			mind._plan_furniture()
		if mind.job.is_empty():
			var pick: Array = main.world.feelings.pick_subject(mind._rng, main.world.names_made(4))
			mind._idea = {"recipe": StarterDesigns.varied(mind._rng, [], pick[0]), "why": pick[2]}
			mind._plan_piece()
		if mind.job.is_empty():
			continue
		mind.job.placed = -1 if mind.job.type == "furniture" else mind._total()
		mind._node.place(mind.job.placed) if mind.job.type == "piece" else null
		var item: Dictionary = mind.job
		mind.job = {}
		main.world.keep(item, mind._node)
		mind._after_adding(item)
	while true:
		mind.tick(CatMind.STEP)
		if main.world.items.size() < o.things:
			continue
		if not o.has("job"):
			break
		if mind.job.get("type") == o.job and mind.doing in ["work", "draw"] and mind._node and mind._flight <= 0.0:
			var total: float = mind._node.length if o.job == "drawing" else float(mind._total())
			if mind.job.placed >= total * o.done:
				break
	main.world.save()
	VoxelPiece.skip_meshes = false
	main.queue_free()
	await process_frame


func _stand_near(main: Node3D, what: Vector3, away: float) -> void:
	# Beside the line between the cat and its work, so both are in view.
	var to_cat: Vector3 = main.cat.position - what
	to_cat.y = 0
	var best := -1.0
	for turn: float in [1.05, -1.05, 1.4, -1.4, 0.8, -0.8]:
		var spot := Vector3(what.x, 0, what.z) + to_cat.normalized().rotated(Vector3.UP, turn) * away
		var open := 9.0
		for item: Dictionary in main.world.items: # not with something right in front of us
			open = minf(open, Vector2(item.at[0], item.at[1]).distance_to(Vector2(spot.x, spot.z)))
		if open > best + 0.5:
			best = open
			main.player.position = spot
	_look(main.player, Vector3(what.x, 1.0, what.z) + to_cat * 0.35)


func _look(player: Player, at: Vector3) -> void:
	var d := at - player.position - Vector3(0, 1.5, 0)
	player.rotation.y = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())


func _frames(count: int) -> void:
	for i in count:
		await process_frame


## Lets time pass without drawing, which is slow without a graphics card.
func _pass(main: Node3D, count: int) -> void:
	for i in count:
		for node: Node in [main.mind, main.cat, main]:
			node._process(1.0 / 30.0)


## Waits until everything around the player is there.
func _settle(main: Node3D) -> void:
	RenderingServer.render_loop_enabled = false
	for i in 3000:
		await process_frame
		if i > 20 and main.world.tiles.is_settled():
			break
	RenderingServer.render_loop_enabled = true


func _clear() -> void:
	if OS.has_environment("MEWCID_WORLD"):
		return
	if DirAccess.dir_exists_absolute(World.folder):
		for file in DirAccess.get_files_at(World.folder):
			DirAccess.remove_absolute(World.folder.path_join(file))
		DirAccess.remove_absolute(World.folder)
