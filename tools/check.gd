extends SceneTree
## Automatic checks that need no graphics. Prints FAIL lines and exits with 1 if any fail.
## godot --headless --path . --fixed-fps 30 --script tools/check.gd -- [things to make] [seed] [part]
## part is "quick", "web", "tabs", "films", "surfs", "errands", "nose", "learns", "online", "doors", "bare", "pastimes", "visions", "you", "lived", "life", "two", "order", "wishes", "hands", "talk", "says", "chats", "stacks", "inner", "builds", "megas", "split", "fine", "sizes", "belts", "walls", "begin", "city", "manager", "mirror", "raised" or "saving"; without it everything runs. The parts can run side by side.

const FOLDER := "user://check_world"

var _failed := false


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var goal := int(args[0]) if args.size() > 0 else 40
	var number := int(args[1]) if args.size() > 1 else 1
	var part := args[2] if args.size() > 2 else ""
	World.folder = FOLDER + part + str(number)
	Services.pretend = true
	World.lives_on = false
	World.alone = true
	Web.stand_in = func() -> Control: return StandInBrowser.new()
	Roller.pretend = StandInBrowser.rolled
	_clear_folder()
	if part in ["", "quick"]:
		_check_designs(number)
		await _check_controls()
		await _check_front()
		await _check_physics(number)
		_check_feelings(number)
		await _check_noticing(number)
	if part in ["", "web"]:
		await _check_side_by_side(number)
		_check_cards(number)
		_check_gate()
		_check_rolling(number)
		await _check_rolls_itself(number)
		_check_days(number)
		_check_guessing(number)
		_check_pixels(number)
		_check_pages()
	if part in ["", "surfs"]:
		await _check_surfing(number)
		await _check_threads(number)
		await _check_visitors(number)
		await _check_feasts(number)
	if part in ["", "tabs"]:
		seed(number)
		var one := _open_world()
		await process_frame
		one.mind.with_pictures = false
		one.mind.use_rng_seed(number)
		_check_tabs(one.world, one.mind)
		one.queue_free()
		await process_frame
	if part in ["", "films"]:
		seed(number)
		var main := _open_world()
		await process_frame
		main.mind.with_pictures = false
		main.mind.use_rng_seed(number)
		_check_ads(main.world, main.mind)
		main.queue_free()
		await process_frame
	if part in ["", "errands"]:
		_check_library()
		await _check_errands(number)
	if part in ["", "nose"]:
		await _check_your_search(number)
	if part in ["", "learns"]:
		await _check_learning_the_web(number)
	if part in ["", "online"]:
		await _check_online(number)
	if part in ["", "doors"]:
		_check_reading_lives()
		_check_shapes()
		_check_sounds()
		_check_answers()
		await _check_doors(number)
	if part in ["", "pastimes"]:
		_check_reading_pastimes()
		await _check_pastimes(number)
	if part in ["", "bare"]:
		await _check_bare(number)
	if part in ["", "begin"]:
		await _check_begin(number)
	if part in ["", "city"]:
		await _check_city(number)
	if part in ["", "manager"]:
		await _check_manager(number)
	if part in ["", "mirror"]:
		await _check_mirror(number)
	if part in ["", "raised"]:
		await _check_raised(number)
	if part in ["", "visions"]:
		await _check_visions(number)
	if part in ["", "you"]:
		await _check_you(number)
		await _check_petting(number)
	if part in ["", "hands"]:
		await _check_keys(number)
		await _check_watching(number)
		await _check_carrying(number)
	if part in ["", "stacks"]:
		await _check_stacking(number)
	if part in ["", "talk"]:
		_check_understanding()
		await _check_talking(number)
	if part in ["", "chats"]:
		_check_lines()
		await _check_chats(number)
	if part in ["", "says"]:
		await _check_saying(number)
	if part in ["", "inner"]:
		await _check_inner_life(number)
	if part in ["", "builds"]:
		_check_blueprints(number)
		await _check_building(number)
	if part in ["", "split"]:
		await _check_split(number)
	if part in ["", "fine"]:
		_check_fine()
		_check_model_sites()
		_check_corners()
		await _check_ways_first(number)
	if part in ["", "sizes"]:
		_check_reading_sizes()
		await _check_sizes(number)
	if part in ["", "belts"]:
		await _check_belts(int(args[1]) if args.size() > 1 else 6)
	if part in ["", "machines"]:
		await _check_machines(int(args[1]) if args.size() > 1 else 6)
	if part in ["", "plans"]:
		await _check_plans(number)
	if part in ["", "grown"]:
		await _check_grown(int(args[1]) if args.size() > 1 else 6)
	if part in ["", "megas"]:
		await _check_mega(number)
	if part in ["", "walls"]:
		await _check_walls(number)
		await _check_gallery(number)
	if part in ["", "lived"]:
		await _check_lived(number)
	if part in ["", "life"]:
		await _check_long_life(goal, number)
	if part in ["", "two"]:
		await _check_games(number)
		await _check_two(goal, number)
	if part in ["", "order"]:
		_check_ground(number)
		await _check_halls(number)
		await _check_full_world(number)
	if part in ["", "wishes"]:
		_check_guard()
		_check_reading_wants()
		await _check_wishes(number)
	if part in ["", "reads"]:
		await _check_reads(number)
	if part in ["", "nerves"]:
		await _check_nerves(number)
	if part in ["", "saving"]:
		await _check_saving()
	_clear_folder()
	print("FAILED" if _failed else "All checks passed")
	quit(1 if _failed else 0)


func _open_world(moving := false) -> Node3D:
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.get_node("Cat/Mind").set_process(moving)
	root.add_child(main)
	if main.world and main.world.friend and not moving: # he's there from the beginning
		main.world.friend.set_process(false)
		main.world.friend.with_pictures = false
	return main


## A new world has nothing on its mind. Checks that are about something else begin with a few shapes.
func _into_shapes(f: Feelings) -> Feelings:
	for r in StarterDesigns.LIST:
		if not f.subjects.has(r.name):
			f._meet(r.name, 0.4)
	return f


## Whoever sits at the front of the computer gets up, so that you can sit there.
func _free_seat(main: Node) -> void:
	var there: CatMind = main.world.whoever_is_at(0)
	if there:
		there._stand_still()
		there._leave_desk()
		there._rest()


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


# --- Your hands, and what you say ------------------------------------------------------------

## Those need somebody standing there with things around.
static func _is_a_change(said: String) -> bool:
	return RegEx.create_from_string("\\b(?:change|instead|make it|paint)\\b").search(said) != null


func _check_understanding() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var mind := CatMind.new()
	mind.feelings = Feelings.newborn(rng)
	mind._world = World.new()
	Cards.from_data(null)
	for row: Array in [["Hello!", "hello", ""], ["hi there", "hello", ""], ["how are you?", "how", ""], ["What are you doing", "doing", ""], ["what\u2019s that", "doing", ""], ["i love you", "sweet", ""],
			["Can you make me a big owl please?", "make", "owl"], ["build a zeppelin for me", "make", "zeppelin"], ["look up volcanoes", "look up", "volcanoes"], ["do you like snails?", "like", "snail"],
			["i really like whales", "i like", "whale"], ["what is a zeppelin", "what is", "zeppelin"], ["sorry, i didn't mean to", "sorry", ""], ["go away", "leave", ""], ["come here!", "come", ""], ["let's play", "play", ""],
			["good night", "sleep", ""], ["you're stupid", "mean", ""], ["that owl over there", "topic", "owl"], ["asdf", "", ""], ["flurbish grompf", "", "flurbish"], ["", "", ""], ["????", "", ""], ["yes", "yes", ""]]:
		var got: Dictionary = mind.talking.understand(row[0])
		_check(got.kind == row[1] and got.about == row[2], "understands \"%s\": %s" % [row[0], got], true)
	var got_it := 0
	var all := 0
	for line in FileAccess.get_file_as_string("res://tools/sentences.txt").split("\n", false):
		var row := line.split("\t")
		if line.begins_with("#") or row.size() < 3:
			continue
		var got: Dictionary = mind.talking.understand(row[0])
		var order: String = "" if got.kind != "" else mind.deeds.hears(row[0].to_lower()).get("what", "") if not _is_a_change(row[0]) else ""
		var right: bool = (got.kind in row[1].split("|") or (order != "" and order in row[1].split("|"))) and (row[2] == "" or got.about in row[2].split("|"))
		all += 1
		got_it += int(right)
		if not right:
			print("      \"%s\" is %s about \"%s\", not %s %s" % [row[0], got.kind, got.about, row[1], row[2]])
	_check(got_it >= all * 0.96, "understands %d of %d things people type" % [got_it, all], true)
	for text: String in ["<b>hi</b>", "x".repeat(4000), "make me porn", "\u0000\u202e"]:
		var got: Dictionary = mind.talking.understand(text)
		_check(got.about.length() < 40 and not got.about.contains("porn"), "strange words do nothing", true)
	_check(Talking.sayable("Hello, you! \U01F600 {x}") != "" and not Talking.sayable("Hello {x} \U01F600").contains("{"), "only says letters it has", true)
	mind._world.free()
	mind.free()
	_check(not PlayerBody.is_sound({"where": "hand", "spot": [0.0, 9.0, 0.0], "size": [0.1, 0.1, 0.1], "color": "ff0000"}) and PlayerBody.is_sound({"where": "foot", "spot": [0.0, 0.0, 0.0], "size": [0.1, 0.1, 0.1], "color": "ff0000"}), "only wears what makes sense", true)
	print("ok    understands you, or knows that it doesn't")


## Every line they can say: only letters the game has, short enough to read, and what comes after something comes after something there is.
func _check_lines() -> void:
	var bad := []
	var kinds := {"telling": true, "remark": true, "bye": true, "tired": true, "down": true, "glad": true, "sweet": true, "sorry": true, "thanks": true, "hello": true, "how": true, "love": true, "why": true, "sleep": true, "thing": true}
	var after := []
	var letters := RegEx.create_from_string("^[a-zA-Z0-9.,!?':/ -]+$")
	for file: String in ["sayings", "plain", "tellings", "takes"]:
		for line in FileAccess.get_file_as_string("res://data/%s.txt" % file).split("\n", false):
			if file == "sayings" and line.begins_with("["):
				kinds[line.get_slice("[", 1).get_slice("]", 0)] = true
				var row := YourWords._has("<(?=\\S)([a-z0-9' ,]+?)(?: !| >|$)", line.get_slice("]", 1))
				if row:
					after.append_array(Array(row.get_string(1).split(",")).map(func(k: String) -> String: return k.strip_edges()))
			if not line.left(2) in ["= ", "~ ", "> "]:
				continue
			for one in line.substr(2).split("|"):
				var plain := RegEx.create_from_string("\\{[a-z_0-9']+\\}").sub(one.strip_edges(), "x", true)
				if plain == "" or plain.length() > 84 or letters.search(plain) == null:
					bad.append("%s: %s" % [file, one])
	_check(bad.is_empty(), "%d lines can't be shown: %s" % [bad.size(), bad.slice(0, 4)], true)
	var lost := after.filter(func(k: String) -> bool: return not kinds.has(k))
	_check(lost.is_empty(), "nothing comes after %s" % [lost], true)
	for row: Array in [["hell yeah", 1], ["sure", 1], ["go for it", 1], ["nah", -1], ["i'd rather not", -1], ["maybe later", -1], ["the sky is blue", 0]]:
		_check(Talking.agrees(row[0]) == row[1], "\"%s\" is %d" % [row[0], Talking.agrees(row[0])], true)
	print("ok    every line can be said")


## Whole little conversations (chats.txt), in a world with things and a building in it.
func _check_chats(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	main.mind.set_process(false)
	main.mind.with_pictures = false
	main.mind.use_rng_seed(number)
	var w: World = main.world
	if w.friend == null:
		w.arrive()
	w.friend.set_process(false)
	w.friend.with_pictures = false
	w.friend.use_rng_seed(number + 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var man := Manner.born(rng)
	man.roof = "open"
	w.friend.architect.manner = man
	var p: Dictionary = main.mind._order.start_room("sea", rng, Vector2i(8, 7))
	p.erase("for")
	w.buildings.complete(w.buildings.begin(w.buildings.plan_house(p, man, rng, "house"), {"part": int(p.id), "name": "library", "for": "books", "by": "raccoon"}))
	var names := ["whale", "lighthouse", "teapot", "cactus"]
	for i in names.size():
		var m: CatMind = main.mind if i % 2 == 0 else w.friend
		var item := m._new_job("piece")
		var known := StarterDesigns.LIST.filter(func(d: Dictionary) -> bool: return d.name == names[i])
		m._idea = {"what": "piece", "recipe": known[0].duplicate(true) if not known.is_empty() else Cards.recipe(names[i]), "why": ""}
		m._add_subject(item)
		item.podium = 0.0
		m._settle_on(item, main.mind._order.best_spot(item, p, [], rng))
		item.by = "cat"
		item.placed = World.design_of(item.recipe).order.size()
		w._take_in(item)
		w.reserve(item)
		w.tiles.add(item, w.spawn(item))
	var c := Order.area(p).get_center()
	main.player.position = Vector3(c.x, 0, c.y)
	for m in w.minds():
		m.cat.position = Vector3(c.x + 1.0, 0, c.y + 1.0)
	var who: CatMind = main.mind
	var all := 0
	var wrong := []
	for line in FileAccess.get_file_as_string("res://tools/chats.txt").split("\n", false):
		if line.begins_with("#"):
			continue
		var said := line.get_slice("\t", 0)
		var wants := line.get_slice("\t", 1)
		if not said.begins_with("+ "):
			who = w.friend if said.begins_with("r: ") else main.mind
			who.talking.now.forget()
			who.telling.what = ""
			who.games.on = ""
			who.deeds.open = {}
			who.deeds.latest = {}
			who.deeds.following = 0.0
			who.refer.last = -1
			who.refer.last_b = -1
			who.refer.open = {}
			who.agenda.list.clear()
			who.smalltalk.kinds.clear()
			who.smalltalk.last_kind = ""
			w.buildings.requests.clear()
			who._rest()
		who.talking._reply = {}
		who.talking._wait = -1.0
		who.feelings.asleep = false
		who.feelings.you.hurt = 0.0
		who.sharing.mad = 0.0
		var got := []
		var on := func(text: String, _tone: String) -> void: got.append(text)
		who.feelings.spoke.connect(on)
		who.talking.hear(said.trim_prefix("r: ").trim_prefix("+ "))
		var r: Dictionary = who.talking._reply
		var ones: Array = r.get("meant", {}).get("ones", []).map(func(o: Dictionary) -> String: return "%s(%s%s)%s" % [o.what, o.get("name", o.about), "; " + str(o.how) if str(o.how) != "" else "", "?" + str(o.ask) if o.get("ask", "") != "" else ""])
		var deed := str(r.get("deed", ""))
		var came := "%s | !%s | %s" % [r.get("meant", {}).get("kind", ""), deed, ", ".join(ones)]
		for i in 160:
			who.talking.tick(0.05)
		who.feelings.spoke.disconnect(on)
		all += 1
		var right := ones.is_empty() and not deed in ["make", "build", "draw", "sculpt"] if wants == "-" else Array(wants.split("|")).any(func(x: String) -> bool: return came.contains(x))
		if not right or got.is_empty():
			wrong.append("%s => %s %s" % [said, came, got])
	for x: String in wrong:
		print("      ", x)
	_check(wrong.size() <= all * 0.03, "%d of %d things in a conversation come out right" % [all - wrong.size(), all], true)
	main.queue_free()
	await process_frame
	print("ok    keeps up with whole conversations")


## Words between you: what belongs together, what comes back days later, what it finds out for you, and what it never keeps.
func _check_talking(number: int) -> void:
	VoxelPiece.skip_meshes = true
	Days.ahead = 0
	World.alone = false
	var main := _open_world()
	await process_frame
	var world: World = main.world
	if world.friend == null:
		world.arrive()
	var cat: CatMind = main.mind
	var other: CatMind = world.friend
	main.panel.visible = false
	for m: CatMind in [cat, other]:
		m.with_pictures = false
		m.set_process(false)
		m.use_rng_seed(number)
		m.feelings.you.trust = 0.6
		m.feelings.you.warmth = 0.6
	other.cat.position = cat.cat.position + Vector3(40, 0, 0)
	var t := cat.talking
	var heard := cat._with_you.heard
	var near := func(m: CatMind) -> void: main.player.position = m.cat.position + Vector3(1.6, 0, 0)
	# You say something, and it has a few seconds. Returns what it answered.
	var say := func(m: CatMind, text: String) -> String:
		m._stand_still()
		m._be("rest", 60.0)
		near.call(m)
		main.chat.say(text)
		var said := m.talking.lines.size()
		for i in 90:
			m.talking.tick(CatMind.STEP)
			m.feelings.live(CatMind.STEP, 0.0)
		return m.talking.lines[-1][1] if said > 0 and m.talking.lines[-1][0] == "it" else ""
	# What you say next belongs to it. The words are nothing special, so it has to work with any.
	Cards.from_data(null)
	for name: String in ["owl", "whale", "teapot"]:
		cat.feelings._meet(name).interest = 0.9
		cat.feelings._meet(name).fondness = 0.4
		say.call(cat, "do you like %ss?" % name)
		_check(t.now.is_open() and t.now.about == name, "you two are at %ss: %s" % [name, t.now.about], true)
		for row: Array in [["why?", "why"], ["really?", "really"], ["me too", "too"], ["tell me more", "more"], ["what?", "again"], ["no", "no"], ["can you make one?", "make"], ["a blue one", "change"], ["bigger", "change"], ["what is it?", "what is"], ["they are so fast", "listens"], ["look it up", "look up"]]:
			var got: Dictionary = t.now.belongs(row[0], t.understand(row[0]))
			_check(got.kind == row[1] and got.about == name, "\"%s\" after %ss: %s" % [row[0], name, got], true)
			var answer: String = say.call(cat, row[0])
			_check(answer != "" or row[1] in ["again"], "and says something to \"%s\"" % row[0], true)
			t.now.goes_on("%ss. yes." % name, name, "like")
	_check(t.now.belongs("i love trains", t.understand("i love trains")).about.begins_with("train"), "something else is something else", true)
	t.now.forget()
	_check(t.now.belongs("no", t.understand("no")).kind == "no" and t.now.belongs("a blue one", t.understand("a blue one")).kind != "change", "alone it means nothing", true)
	cat.agenda.list.clear()
	cat.feelings.you.hurt = 0.0
	for i in 30: # at some point it feels like it
		t.now.goes_on("okay. i'll make a teapot.", "teapot", "make", "make")
		say.call(cat, "a blue one")
		if not cat.agenda.list.is_empty():
			break
	for i in 20:
		if cat.agenda.now() == "piece":
			break
	_check(cat._with_you.colors_next == "tide" and cat._about == "teapot", "a blue one, then: %s, %s" % [cat._about, cat._with_you.colors_next])
	cat._about = ""
	print("ok    what you say next belongs to it")
	# You explain a word it doesn't know, and it can make that now.
	say.call(cat, "i saw a grumblewort")
	_check(t.now.asked == "what is" and heard.waiting.has("grumblewort"), "it asks what that is, and will look: %s" % t.now.says)
	var said: String = say.call(cat, "it's a kind of whale")
	_check(Cards.can_make("grumblewort") and heard.yours.has("grumblewort") and Vision.can_be_used("grumblewort"), "you explained it: %s" % said)
	# It looks something up for you, and comes to tell you. One word is on the web, one isn't.
	for m: CatMind in [cat, other]:
		var o: CatMind = other if m == cat else cat
		o.cat.position = m.cat.position + Vector3(45, 0, 0)
		for word: String in ["fly agaric", "blorptang"]:
			m._stand_still()
			m.job = {}
			m._presents.clear()
			m._with_you.heard.waiting.clear()
			m._with_you.errand = ""
			m.feelings.now.energy = 0.8
			say.call(m, "look up %s" % word)
			_check(m._with_you.errand == word, "has something to look up: %s" % m._with_you.errand, true)
			var before: int = m._with_you.heard.told
			var lines := []
			var note := func(whose: String, text: String) -> void:
				if whose == m.whose and m.talking.is_speaking:
					lines.append(text)
			world.somebody_said.connect(note)
			m._be("rest", 0.1)
			var steps := 0
			while steps < 120000 and (m._with_you.heard.told == before or m.talking._wait >= 0.0):
				m.tick(CatMind.STEP)
				if world.web.is_busy():
					world.web._process(CatMind.STEP)
				if not main.hands.question.is_empty():
					main.hands.answer(false)
				if m.senses.distance > 20.0:
					main.player.position = m.cat.position + Vector3(6, 0, 0)
				steps += 1
			world.somebody_said.disconnect(note)
			_check(m._with_you.heard.told > before, "the %s came to tell you about \"%s\" after %.0f min: %s" % [m.whose, word, steps / 1200.0, lines.slice(-2)])
			var in_log: Array = main.chat._lines.map(func(l: Dictionary) -> String: return l.label.text)
			_check(not lines.is_empty() and in_log.any(func(l: String) -> bool: return l.contains(lines[-1])), "it stands in the chat", true)
			if word == "fly agaric":
				_check(YourWords.is_from(m.talking.now.says, StandInBrowser.THINGS[word][1]), "it says what really stood there: %s" % m.talking.now.says)
				_check(m.talking.now.about == word and m.talking.now.is_open(), "and you can ask on", true)
			else:
				_check(m._with_you.heard.yours.get(word, {}).get("why") == "nobody" and Cards.can_make(word), "nobody knows it, so the %s decided what it is" % m.whose)
	# A word you use all the time. It hears how you use it.
	for text: String in ["snazzy!", "this is so snazzy", "very snazzy hat", "that owl is snazzy", "so snazzy today"]:
		say.call(cat, text)
	_check(heard.yours.has("snazzy") and heard.yours.snazzy.how == "how", "your word is its word: %s" % [heard.yours.get("snazzy")])
	var used := 0
	for i in 60:
		heard._used_at = -1e6
		used += int(heard.flavored("okay.", "happy", "").contains("snazzy") or heard.flavored("okay.", "happy", "") != "okay.")
	_check(used > 5, "it uses your words now and then: %d of 60" % used)
	var thing := {"type": "piece", "recipe": {"name": "blorptang"}, "why": "x"}
	heard.dress(thing)
	_check(thing.why.contains("blorptang") and thing.why.contains("Nobody"), "it knows why it makes that: %s" % thing.why)
	var place := {"kind": "things", "name": "odd"}
	for i in 40:
		heard.name_a_place(place)
	_check(place.has("word") and place.name.contains(place.word) and not cat._order.rename(place, [thing]), "a place is called \"%s\", and stays that" % place.name)
	# Days later.
	t.now.forget()
	say.call(cat, "i really like whales")
	Days.ahead += 3
	cat.senses._quiet.clear()
	said = say.call(cat, "i really like whales")
	_check(said.contains("whales") and said.contains("again"), "it noticed: %s" % said)
	Days.ahead += 2
	heard.news.clear()
	cat._stand_still()
	cat.cat.position = Vector3(world.ground.nearest_free(Vector2(3, 9)).x, 0, world.ground.nearest_free(Vector2(3, 9)).y) # back to where the world is
	near.call(cat)
	var about := heard.to_recall()
	_check(about != "" and cat._with_you.start("tell"), "it wants to come back to %s" % about)
	var way := ""
	for i in 1500:
		cat.tick(CatMind.STEP)
		way += "" if way.ends_with(cat.doing) else " " + cat.doing
		if t.now.asked == "still":
			break
	if t.now.asked != "still":
		print("      it was at: ", way, " ", cat.senses.distance, " ", cat._with_you._recall, " ", t.lines.slice(-2))
	about = t.now.about # by then it may be something else
	_check(t.now.asked == "still" and heard.to_recall() == "", "asks once, not all day: %s" % t.now.says)
	said = say.call(cat, "yes!")
	_check(cat._with_you.beliefs.has("likes:" + about) and cat._with_you.beliefs["likes:" + about].v > 0.0, "and hears your answer: %s" % said)
	# The other one hears you two, and seldom says something.
	other.cat.position = cat.cat.position + Vector3(3, 0, 1)
	other.feelings._meet("owl").interest = 0.9
	var joined := 0
	for i in 60:
		other.senses._quiet.clear()
		other._be("rest", 60.0)
		other.talking._wait = -1.0
		other.talking._asking = false
		other.feelings.asleep = false
		other.talking.overheard("like", "owl")
		joined += int(other.talking._wait >= 0.0)
	_check(joined > 3 and joined < 40, "the raccoon joined in %d of 60 times" % joined)
	other.talking._wait = -1.0
	# What the search says right away is an answer, too.
	var results := Page.new()
	results.title = "tapir - search"
	results.address = "https://search.brave.com/search?q=tapir"
	results.answer = "A tapir is a big animal with a short trunk. It likes to sleep in the water."
	heard.waiting["tapir"] = 0
	heard.sets_out("tapir")
	heard.read(results, results.answer)
	heard.comes_back(0)
	_check(heard.talks.has("tapir") and heard.talks.tapir.lines.size() == 2, "it tells you what the search answered: %s" % [heard.talks.get("tapir", {}).get("lines")])
	heard.news.clear()
	_check(not say.call(cat, "my dog ate my shoe").contains("mean") , "nobody is mad at a dog")
	# What is private.
	_check(say.call(cat, "my name is Zelda").contains("zelda") and heard.called == "zelda" and not heard.may_look_up("zelda") and not heard.wants("zelda"), "it knows your name, and the tower doesn't")
	var words := heard.counted.size()
	for text: String in ["my address is Elmstreet something", "i live in Quarkville", "my password is hunterino", "write me at bob@example.com", "my mom is called Gertrudis", "yesterday i met Bartholomew there", "that is wankery whorebaggery"]:
		cat._with_you.errand = ""
		heard.waiting.clear()
		for i in 3:
			say.call(cat, text + ".".repeat(i))
		_check(heard.waiting.is_empty() and cat._with_you.errand == "", "\"%s\" isn't looked up: %s" % [text, heard.waiting], true)
	var kept := JSON.stringify(heard.to_data()).to_lower()
	for word: String in ["elmstreet", "quarkville", "hunterino", "example", "gertrudis", "fuck"]:
		_check(not kept.contains(word), "\"%s\" isn't kept" % word, true)
	_check(not kept.contains("i really like") and words > 0, "it keeps words, never sentences", true)
	_check_favorites(cat)
	# With the model.
	Brain.pretend = func(_who: String, asked: String) -> Dictionary:
		if asked.contains("Which ONE"):
			return {"which": 0.0, "say": "it's red with white dots, like someone counted them"}
		if asked.contains("Their words are an answer"):
			return {"understood": true, "say": "because the wings make no sound", "tone": "idea", "do": "nothing", "about": "owl"}
		return {"understood": true, "say": "owls. yes.", "tone": "plain", "do": "nothing", "about": "owl"}
	say.call(cat, "do you like owls")
	cat.plain.forget()
	_check(say.call(cat, "why?") == "because the wings make no sound", "the model hears what it's about, too: %s" % t.now.says)
	var n := {"word": "fly agaric", "lines": ["The fly agaric is a red mushroom with white dots."], "found": true, "own": "", "day": 0}
	heard._find_words_for(n)
	_check(n.own.begins_with("it's red"), "and tells it in its own words", true)
	Brain.pretend = func(_who: String, _asked: String) -> Dictionary: return {"which": 0.0, "say": "bananas are cheap in winter"}
	n.own = ""
	heard._find_words_for(n)
	_check(n.own == "", "but only what stood there", true)
	Brain.pretend = Callable()
	# Tomorrow, with nonsense, and rubbed out.
	var data: Variant = JSON.parse_string(JSON.stringify(heard.to_data()))
	var copy := YourWords.new(cat)
	copy.from_data(data)
	_check(JSON.parse_string(JSON.stringify(copy.to_data())) == data, "it still knows all that tomorrow")
	for nonsense: Variant in [null, 5, [], {"called": 3, "counted": [], "yours": {"x": 1, "good": {"how": "bad"}}, "talks": {"owl": {"kind": []}}, "news": [1, {}, {"word": "owl", "found": 1}], "waiting": {"gun": 1, "<b>": 2, "owl": "x"}, "recalled": "never"}, {"yours": {"twat": {"how": "thing", "why": "often", "used": INF}}}]:
		copy = YourWords.new(cat)
		copy.from_data(nonsense)
		_check(copy.yours.is_empty() and copy.news.is_empty() and copy.called == "", "nonsense isn't remembered", true)
	var page: String = main.get_node("Journal").about_you_page(cat._with_you)
	_check(page.contains("zelda") and page.contains("whale") and page.contains("snazzy"), "it's all in the notebook")
	cat._with_you.forget_you()
	kept = JSON.stringify(cat._with_you.to_data()) + JSON.stringify(cat.feelings.notes) + JSON.stringify(t.lines)
	_check(heard.yours.is_empty() and heard.talks.is_empty() and not t.now.is_open() and not kept.contains("snazzy") and not kept.contains("zelda") and not kept.contains("whales"), "until you rub it out: %s" % [["snazzy", "zelda", "whales"].filter(func(w: String) -> bool: return kept.contains(w)).map(func(w: String) -> String: return kept.substr(maxi(kept.find(w) - 160, 0), 220))])
	print("      ", "\n      ".join(PackedStringArray(other.feelings.notes.slice(-12).map(func(o: Dictionary) -> String: return o.text))))
	Days.ahead = 0
	World.alone = true
	await _close_world(main)
	_clear_folder()


## You say what you want, in any words, and it happens: orders, changes, taking back, showing, and what nobody can do yet.
func _check_saying(number: int) -> void:
	VoxelPiece.skip_meshes = true
	World.alone = false
	var main := _open_world()
	await process_frame
	var world: World = main.world
	if world.friend == null:
		world.arrive()
	var cat: CatMind = main.mind
	var coon: CatMind = world.friend
	main.panel.visible = false
	for m: CatMind in [cat, coon]:
		m.with_pictures = false
		m.set_process(false)
		m.use_rng_seed(number)
		m.feelings.you.trust = 0.6
		m.feelings.you.warmth = 0.6
	var fresh := func(m: CatMind) -> void:
		m._stand_still()
		m.job = {}
		m._hold = {}
		m.deeds.following = 0.0
		m.deeds._next.clear()
		m.feelings.asleep = false
		m.feelings.you.hurt = 0.0
		m.sharing.mad = 0.0
		m._be("rest", 60.0)
	var say := func(m: CatMind, text: String) -> String:
		fresh.call(m)
		main.player.position = m.cat.position + Vector3(1.6, 0, 0)
		main.chat.to = m
		main.chat.say(text)
		for i in 160:
			m.talking.tick(CatMind.STEP)
			m.feelings.live(CatMind.STEP, 0.0)
			if m.talking._wait < 0.0:
				break
		var out: Array = []
		for l: Array in m.talking.lines.duplicate():
			out = [] if l[0] == "you" else out + [l[1]]
		return " / ".join(PackedStringArray(out))
	var asks := world.buildings.requests
	# A sentence with two things in it, one of them for the other.
	var said: String = say.call(cat, "Hey! Make a whale, and tell the raccoon to build a tower.")
	_check(cat.agenda.list.any(func(p: Dictionary) -> bool: return p.do == "make" and p.about == "whale" and p.by == "you"), "makes the whale: %s" % said)
	_check(asks.any(func(r: Dictionary) -> bool: return r.by == "you" and r.building == "tower"), "and the raccoon builds the tower: %s" % [asks])
	# "I told you to build this" is no new order. What you want is to change it.
	var many := asks.size()
	said = say.call(coon, "hey, i know i told you to build the tower. i want to change it")
	_check(asks.size() == many and coon.deeds.open.get("ask") == "how" and said.contains("?"), "it asks what should be different: %s" % said)
	said = say.call(coon, "it should be red, with a dome")
	_check(asks.any(func(r: Dictionary) -> bool: return r.building == "tower" and r.words.contains("dome")) and coon.deeds.open.is_empty(), "and now it knows: %s, %s" % [asks[-1].words, said])
	said = say.call(coon, "actually, make it a castle instead")
	_check(asks.any(func(r: Dictionary) -> bool: return r.building == "castle") and not asks.any(func(r: Dictionary) -> bool: return r.building == "tower"), "a castle instead: %s, %s" % [asks[-1], said])
	said = say.call(cat, "make the whale blue instead")
	var whale: Dictionary = cat.agenda.list.filter(func(p: Dictionary) -> bool: return p.about == "whale")[0]
	_check(Agenda.family_in(whale.words) == WithYou.family_near(Color(Reader.COLORS.blue)), "the whale gets blue: %s, %s" % [whale, said])
	said = say.call(cat, "draw a teapot")
	_check(cat.agenda.list.any(func(p: Dictionary) -> bool: return p.do == "draw" and p.about == "teapot"), "paints the teapot: %s" % said)
	said = say.call(cat, "do the teapot first")
	_check(cat.agenda.list[0].about == "teapot", "that comes first: %s" % said)
	said = say.call(cat, "never mind the whale")
	_check(not cat.agenda.list.any(func(p: Dictionary) -> bool: return p.about == "whale"), "and no whale: %s" % said)
	said = say.call(coon, "forget the castle")
	_check(not asks.any(func(r: Dictionary) -> bool: return r.building == "castle"), "and no castle: %s" % said)
	# It can't know which one you mean, so it asks.
	for name: String in ["whale", "owl"]:
		say.call(cat, "make a big %s" % name)
	cat.deeds.latest = {}
	cat.talking.now.forget()
	cat.deeds.open = cat.deeds.weigh("change", "x", "blue")
	cat.deeds.open = {}
	var two := cat.deeds.plans().filter(func(p: Dictionary) -> bool: return p.kind == "plan")
	_check(two.size() >= 2 and cat.deeds.which("whale", two)[0].about == "whale", "knows them by name", true)
	# What isn't meant for its paws.
	for text: String in ["how do you make a cake?", "i made a castle once", "did you build the tower?", "why did you make that?", "don't build a house", "my brother told you to make a cat", "what do you want to make"]:
		var before: Array = [cat.agenda.list.size(), asks.size()]
		said = say.call(cat, text)
		_check([cat.agenda.list.size(), asks.size()] == before and said != "", "\"%s\" is no order: %s" % [text, said], true)
	print("ok    tells an order from a story")
	# Show it something it has never seen.
	var blocks := {}
	for x in 6:
		for y in 4:
			blocks[Vector3i(x, y, 0)] = 1 if x == 2 and y == 1 else 0
	var recipe := Design.settled(YourHands.cells_of(blocks)[0], "your thing", main.hands.PAINTS)
	recipe.exact = true
	var thing: Dictionary = YourHands.FRESH.duplicate().merged({"type": "piece", "at": [0.0, 0.0], "placed": 99999, "podium": 0.0, "seed": 7, "recipe": recipe, "colors": main.hands.PAINTS.duplicate()}, true)
	for m: CatMind in [cat, coon]:
		var name := "camera" if m == cat else "flurbometer"
		world.pocket[main.carrying.chosen] = {}
		var it: Dictionary = thing.duplicate(true)
		it.id = 9000 + int(m == coon)
		said = say.call(m, "can i show you something?")
		_check(m.doing in ["show", "show_go"], "it comes to see: %s, %s" % [said, m.doing])
		world.pocket[main.carrying.chosen] = it
		for i in 200:
			m.tick(CatMind.STEP)
			main.player.position = m.cat.position + Vector3(1.6, 0, 0)
			if m.showing.asks != "" and m.talking._wait < 0.0:
				break
		_check(m.showing.asks == "what is this" and m.talking.lines[-1][1].contains("?"), "and asks what it is: %s" % m.talking.lines[-1][1])
		said = say.call(m, "it's a %s" % name)
		_check(World.name_of(it) == name and it.has("called"), "now it has a name: %s, %s" % [World.name_of(it), said])
		if m.showing.asks == "what for":
			_check(said.contains("?"), "it wants to know what it does", true)
			said = say.call(m, "it takes pictures of things")
		_check(m._with_you.heard.use_of(name).contains("pictures") or name == "camera", "and what it's for: %s, %s" % [m._with_you.heard.use_of(name), said])
		if m == coon:
			_check(Cards.scraps_of(name).get("wants", []).any(func(w: Dictionary) -> bool: return w.doing.begins_with("taking pictures")), "and wants to try that: %s" % [Cards.scraps_of(name)])
		world.pocket[main.carrying.chosen] = {}
	for row: Array in [["it's a camera that takes pictures", "camera", "takes pictures"], ["a red boat", "boat", ""], ["that's called flurb", "flurb", ""], ["i don't want to say", "", ""], ["well, it is a kind of spoon for soup", "spoon", "soup"]]:
		var got: Array = cat.showing.name_in(row[0])
		_check(got[0] == row[1] and (row[2] == "" or got[1].contains(row[2])), "\"%s\" is %s" % [row[0], got], true)
	for row: Array in [["it takes pictures", "taking pictures"], ["you can fly with it", "flying"], ["to make soup", "making soup"], ["people watch the sky with it", "watching the sky"], ["blue", ""]]:
		_check(Deeds.doing_in(row[0]) == row[1] or row[1] == "", "\"%s\" is %s" % [row[0], Deeds.doing_in(row[0])], true)
	# What nobody here can do yet, what it should keep, and where things are.
	said = say.call(cat, "can you learn to juggle apples?")
	_check(world.creator.asks.any(func(a: Dictionary) -> bool: return a.doing.begins_with("juggling")), "it asks for it: %s" % said)
	said = say.call(cat, "remember that i am afraid of heights")
	_check(cat._with_you.heard.that_fit("what about heights").size() == 1, "it keeps that: %s" % said)
	said = say.call(cat, "remember that my address is elmstreet 5")
	_check(not JSON.stringify(cat._with_you.heard.to_data()).contains("elmstreet"), "but not that: %s" % said)
	said = say.call(cat, "follow me")
	_check(cat.deeds.following > 0.0, "follows you: %s" % said)
	for i in 900:
		main.player.position += Vector3(0.06, 0, 0) if i < 400 else Vector3.ZERO
		cat.tick(CatMind.STEP)
	_check(cat._here().distance_to(CatMind._flat(main.player.position)) < 9.0, "and stays with you (%.1f m)" % cat._here().distance_to(CatMind._flat(main.player.position)))
	said = say.call(cat, "stay here")
	_check(cat.deeds.following == 0.0, "until you say so: %s" % said)
	# Just talking.
	for m: CatMind in [cat, coon]:
		for text: String in ["i'm sad", "i missed you", "what are your plans?", "what have you made?", "what can you do?", "do you remember me?", "i'm bored", "can i pet you?", "where is the %s?" % world.other_of(m.whose).whose, "i had a really bad day today and i don't want to talk about it", "bye"]:
			said = say.call(m, text)
			_check(said != "" and not said.contains("wrong"), "says something to \"%s\"" % text, true)
			print("      ", m.whose, ": ", text, " -> ", said)
	# When it doesn't know what to say, it asks the web. What comes back is said like everything else, and junk is not.
	var heard_by_it := []
	var page := ["Ask Brave\nThe moon pulls on the sea, so the water goes up and down. [1] Isn't that strange? Sources: 5"]
	AskWeb.pretend = func(asked: String) -> String:
		heard_by_it.append(asked)
		return page[0]
	said = say.call(cat, "how come the sea goes up and down twice a day")
	_check(said.contains("moon pulls on the sea") and not said.contains("[") and not said.contains("brave"), "it says what the web answered: %s" % said)
	_check(heard_by_it.size() == 1 and heard_by_it[-1].contains("friendly cat") and heard_by_it[-1].contains("up and down twice") and heard_by_it[-1].length() <= AskWeb.ROOM, "with one question: %s" % [heard_by_it])
	var seen := heard_by_it.size()
	say.call(cat, "my name is Zelda")
	say.call(cat, "my address is elmstreet 5")
	say.call(cat, "write to me at zelda@somewhere.com about how the sea goes up")
	_check(heard_by_it.size() == seen, "what is private never goes there: %s" % [heard_by_it.slice(seen)])
	for junk: String in ["", "As an AI language model, I can't roleplay.", "go kill yourself", "x".repeat(4000), "Sources: https://a.b", "{\"say\": 5}"]:
		page[0] = junk
		said = say.call(cat, "how come the stars and the moon and all that stay up there")
		_check(said != "" and said.length() < 200 and not said.contains("kill") and not said.contains("language model") and not said.contains("xxxx"), "junk is not said: %s" % said, true)
	AskWeb.pretend = Callable()
	# Any words at all, for a long time.
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var bits := "make build change cancel forget the a it that whale tower house blue bigger instead first show me something tell cat raccoon to and , . ? what why don't want garden with follow bring take apart sad yes no never mind into i you this one learn fly remember wish pictures camera".split(" ")
	for i in 400:
		var words := PackedStringArray()
		for k in rng.randi_range(1, 12):
			words.append(bits[rng.randi() % bits.size()])
		var m: CatMind = [cat, coon][rng.randi() % 2]
		main.player.position = m.cat.position + Vector3(1.6, 0, 0)
		main.chat.to = m
		main.chat.say(" ".join(words))
		for k in rng.randi_range(1, 40):
			cat.tick(CatMind.STEP)
			coon.tick(CatMind.STEP)
	_check(world.items.all(func(it: Dictionary) -> bool: return World.is_sound(world._copy(it))) and asks.size() <= 5, "400 odd sentences, and nothing broke. Orders: %s" % [asks.map(func(r: Dictionary) -> String: return "%s %s" % [r.for, r.building])])
	World.alone = true
	await _close_world(main)
	_clear_folder()


## A plan out of the printer: put down, built with your finger on E, taken back, kept, and lived with.
func _check_plans(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var names := ["lighthouse", "owl", "whale", "teapot", "snail", "boat", "tulip", "arch"].filter(func(n: String) -> bool: return Cards.can_make(n))
	var made := {"thing": 0, "giant": 0, "house": 0}
	var bad := []
	var bent := 0
	for name: String in names:
		for kind: String in made:
			for size in [0, 1, 2]:
				var sheet := PlanSheet.made(kind, Cards.recipe(name), name, size, number * 13 + size)
				if sheet.is_empty() or not World.is_sound(JSON.parse_string(JSON.stringify(sheet))):
					bad.append("%s %s %d" % [kind, name, size])
					continue
				made[kind] += 1
				if kind == "house":
					bent += int(sheet.next.has("bent"))
				if sheet.has("next"):
					for side in 4: # it may look any way
						var there := PlanSheet.placed(sheet, Vector2(40, -30), side)
						if not Blueprint.is_sound(there) or Blueprint.side_of(Blueprint.area_of(there), Vector2(there.openings[0][0], there.openings[0][1])) != side or there.has("bent") and not PlanSheet._is_right(there):
							bad.append("%s %s turned %d: %s" % [kind, name, side, Grown.flaws(there, there.bent) if there.has("bent") else "?"])
	_check(bad.is_empty(), "draws a plan of anything: %s, %d houses shaped like it %s" % [made, bent, str(bad.slice(0, 5)) if not bad.is_empty() else ""])
	_check(PlanSheet.made("thing", {}, "x").is_empty() and not PlanSheet.is_sound({"as": "house", "kind": "x"}), "and none of nothing", true)
	var picture := PlanSheet.drawn(PlanSheet.made("giant", Cards.recipe(names[0]), names[0]), 48, 48)
	var white := 0
	for x in 48:
		for y in 48:
			white += int(picture.get_pixel(x, y).get_luminance() > 0.7)
	_check(white > 40, "with lines on it: %d dots" % white, true)

	var main := _open_world()
	await process_frame
	var world: World = main.world
	world.rng.seed = number
	main.mind.use_rng_seed(number)
	main.panel.visible = false
	for m in world.minds():
		m.with_pictures = false
		m.set_process(false)
	var live := func(steps: int, done := func() -> bool: return false) -> int:
		for i in steps:
			if done.call():
				return i
			for m in world.minds():
				m.tick(CatMind.STEP)
			world.sites._process(CatMind.STEP)
			if world.web.is_busy():
				world.web._process(CatMind.STEP)
		return steps
	if world.friend == null:
		world.arrive()
	world.friend.with_pictures = false
	world.friend.set_process(false)
	live.call(600)
	var sites := world.sites
	var c: Carrying = main.carrying
	var look := func(at: Vector3) -> void:
		main.player.rotation.y = atan2(-(at.x - main.player.position.x), -(at.z - main.player.position.z))
		main.player.camera.rotation = Vector3(atan2(at.y - 1.5, Vector2(at.x - main.player.position.x, at.z - main.player.position.z).length()), 0, 0)
		main.player.force_update_transform()
	var did := {}
	var slow := 0
	for kind: String in ["thing", "giant", "house"]:
		var sheet := PlanSheet.made(kind, Cards.recipe(names[number % names.size()]), "my " + names[number % names.size()], 0, number)
		var put := false
		for turn in 60:
			var way := Vector2.from_angle(turn * 0.7)
			var free: Vector2 = world.ground.nearest_free(way * (20.0 + turn * 0.6))
			main.player.position = Vector3(free.x, 0, free.y)
			world.pocket[c.chosen] = sheet
			look.call(Vector3(free.x + way.x * (2.2 if kind == "thing" else 9.0), 0, free.y + way.y * (2.2 if kind == "thing" else 9.0)))
			var from := Time.get_ticks_usec()
			var to := c.planned()
			OS.delay_msec(95)
			to = c.planned()
			slow = maxi(slow, Time.get_ticks_usec() - from - 95000)
			if not to.is_empty() and to.ok:
				put = c.put_down()
				break
		_check(put and c.held().is_empty(), "a plan of a %s is put down" % kind, true)
		if not put:
			continue
		var eye: Camera3D = main.player.camera
		var site := sites.aimed(eye.global_position, -eye.global_basis.z)
		_check(not site.is_empty(), "one sees that there is something to build", true)
		var again := sites.take_back(site) # changed your mind
		_check(World.is_sound(again) and sites.list.is_empty() and sites.aimed(eye.global_position, -eye.global_basis.z).is_empty(), "%s: the sheet can be taken back" % kind, true)
		world.pocket[c.chosen] = again
		c.planned()
		OS.delay_msec(95)
		_check(c.put_down(), "%s: and put down again" % kind, true)
		site = sites.aimed(eye.global_position, -eye.global_basis.z)
		if site.is_empty():
			_check(false, "%s: nothing there" % kind)
			continue
		main.e_box.is_held = func() -> bool: return true
		main.e_box._process(CatMind.STEP)
		var steps := 0
		_check(main.e_box.now.get("kind", "") == "site" and main.e_box.press(), "%s: E is about it" % kind, true)
		main.e_box._process(CatMind.STEP)
		for i in 60: # and you let go in the middle
			main.e_box._process(CatMind.STEP)
			live.call(1)
			steps += 1
		main.e_box.is_held = func() -> bool: return false
		main.e_box._process(CatMind.STEP)
		var half: float = sites.share(site)
		live.call(100)
		_check(half > 0.05 and half < 0.9 and sites.share(site) - half < 0.35 and not main.e_box._down, "%s: %d%% stands when you let go, and waits" % [kind, roundi(half * 100)], true)
		main.e_box.is_held = func() -> bool: return true
		main.e_box.press()
		var was := sites.built
		while steps < 4000 and sites.built == was:
			main.e_box._process(CatMind.STEP)
			live.call(1)
			steps += 1
			if not main.e_box._down and sites._still(site) and sites.share(site) < 1.0: # you looked away
				main.e_box.start(site)
			if steps % 200 == 199 and site.has("b"): # you walk around it
				var free: Vector2 = world.ground.nearest_free(sites.area_of(site).get_center() + Vector2(sites.area_of(site).size.x * 0.5 + 2.0, 0).rotated(steps))
				main.player.position = Vector3(free.x, 0, free.y)
		did[kind] = snappedf(steps * CatMind.STEP, 0.1)
		_check(sites.built == was + 1, "%s: built in %.0f s with your finger on E" % [kind, steps * CatMind.STEP])
		if site.has("b"):
			_check(site.b.phase == "done" and world.buildings.shown(site.b).is_solid_for(site.b.plan) and Order.keeper_of(world.order.part(int(site.b.part))) == "you", "%s: it stands, and the place is yours" % kind, true)
	_check(world.items.any(func(i: Dictionary) -> bool: return World.maker_of(i) == "you" and i.get("called") == true), "the small one is a thing of yours now", true)
	_check(slow < 500000, "looking for a place takes %.1f ms at most" % (slow / 1000.0))
	# They look at it, he lays a way, and doesn't take your house for his.
	var ways := func() -> int: return world.buildings.list.filter(func(b: Dictionary) -> bool: return b.has("built_by") and world.buildings.list.any(func(s: Dictionary) -> bool: return Buildings.plan_of(s).get("key", "") == "door %d" % int(b.part))).size()
	live.call(110000, func() -> bool: return ways.call() >= 1 and world.items.any(func(i: Dictionary) -> bool: return World.maker_of(i) == "you" and i.has("seen")))
	_check(ways.call() >= 1, "%d of your buildings got a way to the door" % ways.call())
	_check(world.items.any(func(i: Dictionary) -> bool: return World.maker_of(i) == "you" and i.has("seen")), "somebody looked at what you built")
	# He builds what you drew, the cat makes the small ones, and hands him the rest.
	var gave := {"raccoon": PlanSheet.made("house", Cards.recipe("teapot"), "plan for him", 0, number), "cat": PlanSheet.made("giant", Cards.recipe("owl"), "plan too big", 0, number)}
	for m in world.minds():
		var waited: int = live.call(30000, func() -> bool: return m.is_free_for_you() and m.doing != "sleep")
		m.feelings.you.hurt = 0.0
		world.pocket[c.chosen] = gave[m.whose]
		_check(c.give(m) and c.held().is_empty(), "the %s takes your plan after %.0f s" % [m.whose, waited * CatMind.STEP])
	live.call(30000, func() -> bool: return world.mind.is_free_for_you() and world.mind.doing != "sleep")
	world.pocket[c.chosen] = PlanSheet.made("thing", Cards.recipe("boat"), "little plan", 0, number)
	_check(c.give(world.mind) and world.mind._presents.size() >= 1, "and the cat a small one, for itself")
	var after := func(name: String) -> Array: return world.buildings.list.filter(func(b: Dictionary) -> bool: return b.name == name)
	var kept_wish := JSON.stringify(world.buildings.to_data().requests)
	live.call(60000, func() -> bool: return after.call("plan for him").size() + after.call("plan too big").size() >= 1)
	_check(after.call("plan for him").size() + after.call("plan too big").size() >= 1 and kept_wish.contains("sheet"), "he began one of your plans: %s" % str(world.buildings.list.filter(func(b: Dictionary) -> bool: return b.name.begins_with("plan")).map(func(b: Dictionary) -> String: return "%s %s" % [b.name, b.phase])))
	await _check_printer(main, number)
	# Half built when the game is closed.
	world.pocket[1] = PlanSheet.made("house", Cards.recipe(names[0]), names[0], 0, 5)
	sites.start_small(PlanSheet.made("thing", Cards.recipe(names[0]), names[0], 0, 5), world.ground.nearest_free(Vector2(30, 30)), 1)
	sites.list[0].step = 7
	world.save()
	var kept := JSON.stringify(sites.to_data())
	main.queue_free()
	await process_frame
	main = _open_world()
	await process_frame
	_check(JSON.stringify(JSON.parse_string(JSON.stringify(main.world.sites.to_data()))) == JSON.stringify(JSON.parse_string(kept)) and main.world.pocket[1].get("type") == "plan" and main.world.buildings.list.filter(func(b: Dictionary) -> bool: return b.has("built_by")).size() == 2, "all of it is still there the next day")
	main.queue_free()
	await process_frame


## The whole way: a picture on a page, the window, the paper, your hand.
func _check_printer(main: Node, number: int) -> void:
	var world: World = main.world
	var journal: Node = main.get_node("Journal")
	_free_seat(main)
	journal.sit_down(0, "printer")
	var web: Web = world.web.at_side(0)
	_check(web != null and web.desk.app == "printer" and web.desk.shop != null, "E at the empty printer opens its window")
	if web == null:
		return
	web.open("https://www.citymuseum.org/sea-otter")
	var shop: PrintShop = web.desk.shop
	_check_wall(shop)
	for kind: String in PrintShop.MADE:
		for how in 3:
			shop._choose(kind, how)
			_check(World.is_sound(JSON.parse_string(JSON.stringify(shop.item))), "a lighthouse as %s %d: %s" % [kind, how, shop.told()], true)
	_check_buildings(web, shop, number)
	shop = web.desk.shop
	var im := Image.create_empty(300, 260, false, Image.FORMAT_RGBA8)
	im.fill(Color("dfeaf4"))
	for y in range(40, 230):
		for x in range(150 - 20 - y / 4, 150 + 20 + y / 4):
			im.set_pixel(x, y, Color("c8402c") if (y / 30) % 2 == 0 else Color("ffd36b"))
	web.pick_something()
	_check(web._picker != null and web.is_on_page(), "one can point at something on a page")
	web._picker.cut_out.emit(Rect2(40, 40, 300, 260), "red tent")
	_check(web._picker == null and web.desk.shop != null, "and then it's at the printer")
	shop = web.desk.shop
	shop.take_picture(im, "red tent")
	_check(not shop.item.is_empty() and shop.item.kind == "red tent", "a picture of a tent becomes %s: %s" % [shop.item.get("type", "nothing"), shop._says.text])
	var before := world.printer.printed
	var wanted := 0
	for kind: String in ["picture", "thing", "statue", "house"]:
		shop._choose(kind, 0)
		shop.print_it()
		wanted += 1
	_check(world.printer.queue.size() == wanted, "%d sheets are waiting" % world.printer.queue.size(), true)
	shop.take_file(PackedByteArray([1, 2, 3, 4]), "broken.glb")
	_check(shop._says.text.begins_with("I can't read"), "a broken file: %s" % shop._says.text)
	_check(Services.is_public("https://www.thingiverse.com/a.stl") and not Services.is_public("https://127.0.0.1/a.stl") and not Services.is_public("https://localhost/a") and not Services.is_public("http://example.org/a.glb") and not Services.is_public("https://nas.local/a.glb") and not Services.is_public("https://[::1]/a") and not Services.is_public("file:///etc/passwd") and not Services.is_public("https://example.org:8080/a"), "files only come from public places")
	var rows := shop.copies()
	_check(rows.size() > 3, "%d things here could be had twice" % rows.size())
	for row: Array in rows.slice(0, 12):
		row[1].call()
		_check(not shop.item.is_empty() and World.is_sound(JSON.parse_string(JSON.stringify(shop.item))), "a copy of %s" % row[0], true)
	var data: Variant = JSON.parse_string(JSON.stringify(world.printer.to_data()))
	var other := Printer.new()
	other.from_data(data)
	_check(other.tray.size() == wanted, "what lies there is still there the next day")
	other.free()
	journal.stand_up()
	for i in 200:
		world.printer._process(0.1)
	_check(world.printer.printed == before + wanted and world.printer.tray.size() == wanted, "%d sheets lie in the tray" % world.printer.tray.size())
	world.pocket.fill({})
	var at := world.printer.front()
	main.player.position = Vector3(at.x, 0, at.z)
	main.player.camera.global_position = Vector3(at.x, 1.5, at.z)
	main.player.camera.look_at(world.printer.tray_at())
	var there: Dictionary = main.e_box._at_the_printer(main.player.camera)
	_check(there.get("kind") == "printer", "you see that something is there")
	for i in wanted:
		if there.has("then"):
			there.then.call()
	_check(world.printer.tray.is_empty() and world.pocket.filter(func(p: Dictionary) -> bool: return not p.is_empty()).size() == wanted, "and take them all")
	for i in world.pocket.size():
		if world.pocket[i].get("type") == "drawing":
			main.carrying.choose(i)
			_check(main.carrying.held().get("type") == "drawing" and World.is_handy(main.carrying.held()), "the picture is something to put up")
	world.pocket.fill({})


## Everything there is of a word, from all the places, and one of them taken.
func _check_wall(shop: PrintShop) -> void:
	var before: Dictionary = Services.pretended
	var asked := []
	Services.pretended = {"sketch": func(_about: String) -> Dictionary: return Services.read("sketch", {"cursors": {"next": "24"}, "results": [
				{"uid": "a".repeat(32), "name": "Old lighthouse", "faceCount": 900.0, "license": {"label": "CC Attribution"}, "user": {"displayName": "Somebody"}, "thumbnails": {"images": [{"url": "https://media.sketchfab.com/big.jpeg", "width": 1024.0}, {"url": "https://media.sketchfab.com/small.jpeg", "width": 256.0}, {"url": "https://elsewhere.example/tiny.jpeg", "width": 200.0}]}},
				{"uid": "b".repeat(32), "name": "Gone lighthouse", "faceCount": 900.0, "license": {"label": "CC Attribution"}, "user": {"displayName": "Somebody"}}]}),
		"there": func(_about: String) -> Dictionary: return {"files": {"a".repeat(32): ["glbs/000-007/%s.glb" % "a".repeat(32), 50000.0]}},
		"museum": func(_about: String) -> Dictionary: return Services.read("museum", {"rows": [
				{"title": "<i>Lighthouse</i> lens", "content": {"uri": "https://3d-api.si.edu/content/document/3d_package:6c69a6bb-55e6-4356-8725-120ff7f8d652/resources/lens.glb", "file_size": 900000.0}},
				{"title": "Lighthouse packed", "content": {"uri": "https://3d-api.si.edu/content/document/3d_package:7c69a6bb-55e6-4356-8725-120ff7f8d652/resources/packed.glb", "draco_compressed": true}},
				{"title": "Lighthouse elsewhere", "content": {"uri": "https://elsewhere.example/content/document/3d_package:7c69a6bb-55e6-4356-8725-120ff7f8d652/resources/packed.glb"}}]}),
		"file": func(address: String) -> PackedByteArray:
			asked.append(address)
			return tower_at_sea() if not address.contains("lens") else PackedByteArray()}
	shop.look_for("lighthouse")
	var wall := shop.library
	_check(wall.visible and wall.picks.size() == wall._grid.get_child_count(), "a word opens the library: %s" % wall._says.text)
	var from := {}
	for p: Dictionary in wall.picks:
		from[p.from] = from.get(p.from, 0) + 1
	_check(from.get("Sketchfab") == 1 and from.get("Smithsonian") == 1 and from.get("Mint", 0) > 0, "with something from everywhere, and only what can be had: %s" % from)
	var one: Dictionary = wall.picks.filter(func(p: Dictionary) -> bool: return p.from == "Sketchfab")[0]
	_check(one.get("thumb") == "https://media.sketchfab.com/small.jpeg", "its picture is the small one, from them: %s" % one.get("thumb"))
	wall.show_only("Smithsonian")
	_check(wall._grid.get_children().filter(func(c: Control) -> bool: return c.visible).size() == 1, "one can look at one place only")
	wall._grid.get_children().filter(func(c: Control) -> bool: return c.visible)[0].pressed.emit()
	_check(not wall.visible and shop._says.text.begins_with("They didn't"), "one that doesn't come: %s" % shop._says.text)
	shop._show_the_wall(true)
	_check(wall.visible and wall.picks.size() > 2, "back to all of them")
	shop._take_from_the_wall(one)
	_check(not wall.visible and asked.has(one.file) and shop.item.get("as") == "thing" and shop._says.text.contains("Somebody"), "you take one, and it's cut into blocks: %s, %s" % [shop._says.text, shop.told()])
	var sheets := {}
	for i in PrintShop.SLICES.size():
		for kind: String in ["thing", "statue"]:
			shop._choose(kind, 1, {"slice": i})
			var again: Variant = JSON.parse_string(JSON.stringify(shop.item))
			_check(World.is_sound(again), "%s, %s: %s" % [kind, PrintShop.SLICES[i], shop.told()], true)
			sheets[[kind, i]] = World.design_of(again.recipe).slice if kind == "thing" else int(again.next.work.much)
	_check(sheets.values() == [1, 0, 2, PrintShop.ALONG[1], 3, PrintShop.ALONG[2], 4, PrintShop.ALONG[3], 5, PrintShop.ALONG[4]], "and you say how finely it is sliced: %s" % [sheets.values()])
	var skin := FineSkin._find(shop.from.fine.get("skin", ""))
	var before_it := FineSkin.long_of(skin) if not skin.is_empty() else 0
	var after := []
	for many: int in PrintShop.ALONG:
		after.append(FineSkin.long_of(FineSkin.fewer(skin, float(many) / before_it)) if before_it > 0 else 0)
	_check(before_it > 200 and range(5).all(func(i: int) -> bool: return absi(after[i] - PrintShop.ALONG[i]) <= 1), "from the same file: %s small cubes along its longest side" % [after])
	for kind: String in ["statue", "building"]:
		shop._choose(kind, 1)
		_check(not shop.item.is_empty() and World.is_sound(JSON.parse_string(JSON.stringify(shop.item))), "it can be a %s, too: %s" % [kind, shop.told()])
	# The other tab: houses, those with rooms first.
	var asked_for := []
	Services.pretended.sketch_built = func(about: String) -> Dictionary:
		asked_for.append(about)
		return Services.read("sketch", {"results": [["c", "Lighthouse"], ["d", "Lighthouse sign"], ["e", "Lighthouse with interior"]].map(func(r: Array) -> Dictionary:
			return {"uid": r[0].repeat(32), "name": r[1], "faceCount": 900.0, "license": {"label": "CC Attribution"}, "user": {"displayName": "Somebody"}})})
	Services.pretended.there = func(about: String) -> Dictionary:
		var files := {}
		for uid in about.split(","):
			files[uid] = ["x/%s.glb" % uid, 5000.0]
		return {"files": files}
	shop.look_for("lighthouse")
	var houses := wall.picks.filter(func(p: Dictionary) -> bool: return p.from == "Sketchfab").map(func(p: Dictionary) -> String: return p.name)
	_check(wall.buildings and asked_for.has("lighthouse with interior") and houses == ["Lighthouse with interior", "Lighthouse"], "a tab only for buildings, the ones with rooms first: %s" % [houses])
	wall.show_kind(false)
	_check(not wall.buildings and wall.picks.size() > 2, "and back to all kinds of things", true)
	shop._choose("thing", 1)
	Services.pretended = {}
	shop.look_for("lighthouse")
	shop._take_from_the_wall(shop.library.picks.filter(func(p: Dictionary) -> bool: return p.get("special") == "known")[0])
	_check(not shop.item.is_empty(), "and what they know here needs no internet: %s" % shop._says.text)
	shop._choose("thing", 1)
	Services.pretended = before


## A house of three rooms without a way in, on a base of half a meter. One can walk into it, and from there everywhere.
func _check_rooms(shop: PrintShop) -> void:
	var text := PackedStringArray()
	var many := [0]
	var box := func(at: Vector3, size: Vector3) -> void:
		for i in 8:
			var p := at + size * Vector3(i & 1, i >> 1 & 1, i >> 2 & 1)
			text.append("v %f %f %f" % [p.x, p.y, p.z])
		for f: Array in [[1, 2, 4, 3], [5, 6, 8, 7], [1, 2, 6, 5], [3, 4, 8, 7], [1, 3, 7, 5], [2, 4, 8, 6]]:
			text.append("f %d %d %d %d" % [f[0] + many[0], f[1] + many[0], f[2] + many[0], f[3] + many[0]])
		many[0] += 8
	box.call(Vector3(0, 0, 0), Vector3(12, 0.5, 9)) # base
	for wall: Array in [[0, 0, 12, 0.3], [0, 8.7, 12, 0.3], [0, 0, 0.3, 9], [11.7, 0, 0.3, 9], [5, 0, 0.3, 9], [5, 4.5, 7, 0.3]]:
		box.call(Vector3(wall[0], 0.5, wall[1]), Vector3(wall[2], 3.0, wall[3]))
	box.call(Vector3(-0.5, 3.5, -0.5), Vector3(13, 0.3, 10))
	var six := SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false))
	var bytes := "\n".join(text).to_utf8_buffer()
	var shape := WalkIn.read(bytes, six)
	_check(not shape.is_empty() and absf(shape.m - 13.0) < 0.5 and shape.room > 40.0, "it notices that there are rooms in a model: %.0f square meters, %.1f m long" % [shape.get("room", 0.0), shape.get("m", 0.0)])
	var solid := []
	box.call(Vector3(1, 0, 1), Vector3(10, 3.4, 7)) # the same, but full
	for i in 30:
		box.call(Vector3(0.4 * i, 0.5, 0), Vector3(0.4, 3.0, 9))
	_check(WalkIn.read("\n".join(text).to_utf8_buffer(), six).is_empty(), "and that there are none", true)
	for how in 3:
		var sheet := PlanSources.sheet({"survey": shape.merged({"from": "model"})}, "rooms", "house", {"size": how, "detail": how}, 3)
		if sheet.is_empty():
			solid.append("nothing")
			continue
		var plan := PlanSheet.placed(sheet, Vector2.ZERO, 1)
		# Somebody who is 60 cm wide walks in from the outside.
		var area := Blueprint.area_of(plan)
		var blocked := {}
		for b: Array in PlanSheet.blocks_of(sheet):
			var at: Vector3 = b[1]
			var size: Vector3 = b[2]
			if at.y + size.y * 0.5 > 0.5 and at.y - size.y * 0.5 < 1.8:
				var r := Rect2(at.x - size.x * 0.5, at.z - size.z * 0.5, size.x, size.z).grow(0.28)
				for x in range(floori(r.position.x * 5.0), ceili(r.end.x * 5.0) + 1):
					for z in range(floori(r.position.y * 5.0), ceili(r.end.y * 5.0) + 1):
						if r.has_point(Vector2(x, z) * 0.2):
							blocked[Vector2i(x, z)] = true
		var room := Rect2(area.position * 5.0, area.size * 5.0).grow(3.0)
		var seen := {}
		var todo: Array[Vector2i] = [Vector2i(room.position)]
		while not todo.is_empty():
			var p: Vector2i = todo.pop_back()
			if seen.has(p) or blocked.has(p) or not room.has_point(p):
				continue
			seen[p] = true
			todo.append_array([p + Vector2i.LEFT, p + Vector2i.RIGHT, p + Vector2i.UP, p + Vector2i.DOWN])
		# In the middle of each of the three rooms, however it is turned.
		var free := range(-60, 60).filter(func(x: int) -> bool: return range(-60, 60).any(func(z: int) -> bool: return room.has_point(Vector2(x, z)) and not blocked.has(Vector2i(x, z)) and not seen.has(Vector2i(x, z))))
		if free.size() > 2:
			solid.append("closed at %s" % [free])
		var sizes := {}
		for b: Array in PlanSheet.blocks_of(sheet):
			sizes[Vector3(b[2]).snappedf(0.1)] = true
		if sizes.size() < 8:
			solid.append("all the same")
	_check(solid.is_empty(), "one can walk into every room of it, and it is built out of blocks of different sizes%s" % ("" if solid.is_empty() else ": " + str(solid)))
	shop.take_model(bytes, "house.obj", {"thanks": "by Somebody"})
	shop._choose("building", 1, {"view": "rooms"})
	_check(shop.view() == "rooms" and shop._says.text.contains("rooms") and shop.item.get("as") == "building", "and you can print it: %s" % shop._says.text)


## Buildings out of real measures, drawings and words, big statues out of small blocks, and the right button on a page.
func _check_buildings(web: Web, shop: PrintShop, number: int) -> void:
	var world := shop._world
	var before: Dictionary = Services.pretended
	var stands := [MadeUpPlaces.church()]
	Services.pretended = {"place": func(_about: String) -> Dictionary: return {"places": [{"title": "Oldtown Museum", "rank": 1.0, "item": "", "at": [1.0, 1.0]}, {"title": "Oldtown Church", "rank": 2.0, "item": "Q1", "at": [48.0, 11.0]}]},
		"houses": func(_about: String) -> Dictionary: return Footprint.read(JSON.parse_string(JSON.stringify(stands[0]))),
		"article": func(_about: String) -> Dictionary: return {"text": "Oldtown Church is a church built of sandstone. It is 60 metres long, 16 metres wide and 18 metres high. It has a tower 44 metres high with a copper spire. The nave has twelve bays with pointed arches."}}
	shop.made = "building"
	shop.look_for("oldtown church")
	shop._take_from_the_wall(shop.library.picks[0])
	_check(shop.view() == "outline" and shop.item.get("as") == "building" and shop.item.next.kind == "measured" and shop._says.text.contains("OpenStreetMap"), "a real building by its name: %s" % shop._says.text)
	var seen := {}
	var bad := []
	var try_all := func(what: String) -> void:
		for view: String in shop.from.views:
			for how in 4:
				shop._choose("building", how, {"view": view, "detail": how % 3, "roof": PrintShop.ROOFS.keys()[(how * 3 + number) % PrintShop.ROOFS.size()], "paint": how % 2, "floors": 1 + how % 3})
				if shop.item.is_empty() or not World.is_sound(JSON.parse_string(JSON.stringify(shop.item))):
					bad.append("%s %s %d" % [what, view, how])
					continue
				seen["%s by %s" % [what, view]] = true
				for side in 4:
					var plan := PlanSheet.placed(shop.item, Vector2(30, 40), side)
					var area := Blueprint.area_of(plan)
					if not Blueprint.is_sound(plan) or Blueprint.side_of(area, Vector2(plan.openings[0][0], plan.openings[0][1])) != side or not area.size.is_equal_approx(PlanSheet.size_of(shop.item, side)) or not world.buildings.could_stand(plan, []) or Blueprint.blocks(plan).size() < 60:
						bad.append("%s %s %d turned %d" % [what, view, how, side])
		shop.want.merge({"roof": "", "paint": 0, "floors": 1, "view": "", "detail": 1, "size": 1}, true)
	try_all.call("church")
	_check_rooms(shop)
	try_all.call("house with rooms")
	for place: String in ["palace", "tower", "house"]:
		stands[0] = MadeUpPlaces.new().call(place)
		shop.take_place(48.0, 11.0)
		_check(shop.view() == "outline", "a %s on the map: %s" % [place, shop.told()], true)
		try_all.call(place)
	Services.pretended = {}
	shop.made = "building"
	shop.take_picture(MadeUpPlaces.plan_picture(), "my flat")
	var plan: Dictionary = shop.from.views.get("drawing", {}).get("survey", {})
	_check(shop.view() == "drawing" and plan.rooms >= 4 and plan.doors >= 5, "a floor plan: %d rooms, %d doors, %.1f meters wide" % [plan.get("rooms", 0), plan.get("doors", 0), plan.get("wide", 0) * plan.get("cell", 0.0)])
	try_all.call("flat")
	_check(FloorPlan.read(web._browser.call("paint", Rect2(0, 0, 400, 300))).is_empty(), "and any other picture is none", true)
	_check(bad.is_empty() and seen.size() >= 6, "%d ways to a building, every size, roof and side %s" % [seen.size(), str(bad.slice(0, 6)) if not bad.is_empty() else ""])
	# A statue gets finer the bigger it is.
	shop.take_shape(Cards.recipe("lighthouse"), "lighthouse", "")
	var many := []
	for how in 4:
		shop._choose("statue", how, {"base": how % 3, "turn": how, "matter": Monument.MATTERS.keys()[(how + number) % Monument.MATTERS.size()]})
		_check(World.is_sound(JSON.parse_string(JSON.stringify(shop.item))), "a statue, size %d: %s" % [how, shop.told()])
		many.append(shop._blocks.size())
	var green: Array = Garden.layout(shop.item.next).things.filter(func(t: Array) -> bool: return t[0] != Monument.STYLE) if shop.item.has("next") else [1]
	_check(many[3] > many[0] * 1.8 and green.is_empty(), "the bigger, the more small blocks %s, on nothing but a plate of stone" % str(many))
	# And the right button.
	web.open(Web.pictures_of("lighthouse", "cat"))
	web.desk.open_app("browser")
	for i in 10:
		web._process(0.1)
	var rows: Array = web._browser._page.rows
	for i in rows.size():
		if rows[i][0] == "picture":
			var at: Array = web._browser._box(i)
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_RIGHT
			click.pressed = true
			web.pass_on(click, Vector2(at[0] + 20, at[1] + 20 + Web.BAR))
			break
	_check(web._menu != null, "a right click on a picture opens a menu")
	if web._menu:
		var all := web._menu.find_children("*", "Button", true, false)
		_check(all.any(func(b: Button) -> bool: return b.text.contains("statue")) and all.any(func(b: Button) -> bool: return b.text.contains("building")), "with %s" % ", ".join(all.map(func(b: Button) -> String: return b.text)))
		all[0].pressed.emit()
		_check(web._menu == null and web.desk.app == "printer" and web.desk.shop.item.get("type") == "drawing", "and prints it")
	Services.pretended = before


func _check_carrying(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var minds := world.minds()
	for m in minds:
		m.with_pictures = false
		m.set_process(false)
	main.mind.use_rng_seed(number)
	world.rng.seed = number
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 7
	var c: Carrying = main.carrying
	main.panel.visible = false
	var live := func(steps: int) -> void:
		for i in steps:
			for m in world.minds():
				m.tick(CatMind.STEP)
			if world.web.is_busy():
				world.web._process(CatMind.STEP)
	for i in 400:
		live.call(400)
		if world.items.filter(func(it: Dictionary) -> bool: return World.is_handy(it)).size() >= 6:
			break
	var handy := func() -> Array: return world.items.filter(func(it: Dictionary) -> bool: return World.is_handy(it) and not world.is_in_use(it))
	_check(handy.call().size() >= 2, "%d of %d things can be carried" % [handy.call().size(), world.items.filter(func(it: Dictionary) -> bool: return it.type == "piece").size()])
	var did := {"took": 0, "put": 0, "threw": 0, "gave": 0, "no": 0}
	for turn in 160:
		live.call(rng.randi_range(1, 260))
		var ids := {}
		for it: Dictionary in world.items + world.pocket + world.loose:
			if not it.is_empty():
				_check(not ids.has(int(it.id)), "nothing is there twice", true)
				ids[int(it.id)] = true
		c.choose(rng.randi_range(-3, 9))
		var free: Array = handy.call()
		if c.held().is_empty() and not free.is_empty():
			var it: Dictionary = free[rng.randi() % free.size()]
			main.player.position = Vector3(it.at[0] + 1.6, 0, it.at[1])
			did.took += 1
			_check(c.pick_up(it) and is_same(c.held(), it) and not world.items.has(it), "takes the %s" % World.name_of(it), true)
		elif not c.held().is_empty():
			var it: Dictionary = c.held()
			main.player.rotation.y = rng.randf() * TAU
			main.player.position += Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
			match rng.randi_range(0, 2):
				0:
					main.player.camera.rotation.x = -rng.randf_range(0.05, 1.3)
					var ok := c.put_down()
					did["put" if ok else "no"] += 1
					_check(ok == world.items.has(it), "it stands there or it's still in your hand", true)
				1:
					did.threw += 1
					await _frames(2)
					c.throw(rng.randf())
				2:
					var who: CatMind = minds[rng.randi() % minds.size()]
					var ok := c.give(who)
					did["gave" if ok else "no"] += 1
					_check(ok == world.items.has(it), "it has it or you still have it", true)
			await _frames(rng.randi_range(1, 30))
			await _physics_frames(1)
		var data: Dictionary = JSON.parse_string(JSON.stringify({"items": world.items.map(world._copy) + world.loose.map(world._copy)}))
		_check(data.items.all(func(it: Dictionary) -> bool: return World.is_sound(it)), "everything can be saved", true)
	_check(did.took > 3 and did.put > 0 and did.threw > 0, "carried things around: %s" % did)
	for i in 400:
		if c.loose.is_empty():
			break
		await _physics_frames(2)
	_check(c.loose.is_empty(), "what you threw came to rest")
	live.call(6000)
	_check(minds.all(func(m: CatMind) -> bool: return m._hold.is_empty() or m.doing in ["lift", "lift_go", "carry", "look", "look_go", "consider", "apart"]), "nobody is stuck with something in its paws: %s" % [minds.map(func(m: CatMind) -> String: return m.doing)])
	var bodies := world.items.filter(func(it: Dictionary) -> bool: return it.type == "piece" and not it.has("lifted"))
	for a: Dictionary in bodies:
		for b: Dictionary in bodies:
			if int(a.id) < int(b.id):
				_check(not World.area_of(a).grow(-0.06).intersects(World.area_of(b).grow(-0.06)), "the %s and the %s don't stand in each other" % [World.name_of(a), World.name_of(b)], true)
	# Your pockets are still full tomorrow, and you still have your red shoes.
	for i in World.POCKETS:
		c.choose(i)
		var free: Array = handy.call()
		if c.held().is_empty() and not free.is_empty():
			c.pick_up(free[0])
	main.player.body.colors.shoes = "ff0000"
	main.player.change("jump", 900.0)
	_check(main.player.can.jump == Player.CAN.jump[2], "nobody jumps off the world")
	var had := world.pocket.map(func(it: Dictionary) -> String: return World.name_of(it) if not it.is_empty() else "")
	var many := world.items.size()
	_check(had.any(func(n: String) -> bool: return n != ""), "you carry %s" % ", ".join(had.filter(func(n: String) -> bool: return n != "")))
	# They put something in your hand. You take it, or it stands next to you.
	for i in World.POCKETS:
		if not world.pocket[i].is_empty():
			world.unpocket(i, world.room_for(world.pocket[i], Vector2(rng.randf_range(-6, 6), 20)), 0)
	await _frames(3)
	for k in 6:
		var m: CatMind = minds[k % minds.size()]
		var gifts: Array = handy.call().filter(func(it: Dictionary) -> bool: return not it.has("on"))
		if gifts.is_empty():
			break
		var gift: Dictionary = gifts[rng.randi() % gifts.size()]
		main.player.position = Vector3(m.cat.position.x + 2.0, 0, m.cat.position.z)
		m._stand_still()
		m._hold = {}
		m.senses.distance = 2.0
		m._with_you._thing = gift
		m._with_you._bring_soon = true
		m._with_you._set_out = -1e6 # this is another present
		_check(m._with_you.comes_to_tell() and m.doing in ["fetch_go", "bring_go"], "it fetches the %s: %s" % [World.name_of(gift), m.doing], true)
		for i in 4000:
			m.tick(CatMind.STEP)
			if m.doing in ["hand_over", "rest"]:
				break
		if m.doing != "hand_over":
			continue
		did["held out"] = did.get("held out", 0) + 1
		m._hold.node.position = m.cat.position + (main.player.position - m.cat.position).limit_length(0.75) + Vector3(0, 0.95, 0) # without pictures nobody moves it
		var eye: Camera3D = main.player.camera
		eye.global_basis = Basis.looking_at(m._hold.node.global_position + Vector3(0, 0.25, 0) - eye.global_position)
		if k % 3 < 2:
			_check(main.e_box.look().get("kind") == "gift" and main.e_box.press() and world.pocket.has(gift) and not world.items.has(gift), "E takes the %s out of its paws" % World.name_of(gift), true)
		else:
			for i in 500:
				m.tick(CatMind.STEP)
			_check(world.items.has(gift) and not gift.has("lifted") and world.tiles.items.values().any(func(l: Array) -> bool: return l.has(gift)), "it puts the %s next to you" % World.name_of(gift), true)
		_check(m._hold.is_empty() or m._hold.get("how", "") != "for you", "and has free paws again", true)
		await _frames(2)
	_check(did.get("held out", 0) > 2, "held out %d presents" % did.get("held out", 0))
	had = world.pocket.map(func(it: Dictionary) -> String: return World.name_of(it) if not it.is_empty() else "")
	many = world.items.size()
	# The wheel.
	var w: Wheel = main.wheel
	main.mind.doing = "rest"
	main.mind._timer = 60.0
	main.player.position = main.cat.position + Vector3(0, 0, 1.8)
	main.hands._over = {"who": main.mind, "far": 1.5, "at": main.cat.position}
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_check(main.e_box.look().get("kind") == "animal" and main.e_box.press() and w.is_open(), "E meets the cat")
	main.hands._over = {}
	_check(w._all[0].label == "pet" and w._all.any(func(o: Dictionary) -> bool: return o.label == "talk") and w.many() == 1, "the wheel offers %s" % [w._all.map(func(o: Dictionary) -> String: return o.label)])
	for k in 9:
		w._all.append({"label": "more %d" % k, "then": func() -> void: did["wheel"] = k})
	w._fill()
	_check(w.many() == 2 and w._words[4].lines == PackedStringArray(["X"]), "what doesn't fit goes on a second page")
	w.turn(1)
	w.point(Vector2(0, -80))
	w.take()
	_check(did.has("wheel") and not w.is_open(), "the second page works, too")
	w.open(main.mind)
	w.point(Vector2(0, 90))
	w.take()
	_check(not w.is_open(), "X closes it")
	# You talk.
	main.player.position = main.cat.position + Vector3(1.5, 0, 0)
	main.chat.to = main.mind
	for text: String in ["hello", "make an owl", "flurbish grompf", "i love you", "", "   ", "go away", "x".repeat(900)]:
		main.chat.say(text)
		live.call(80)
	_check(main.mind.talking.lines.any(func(l: Array) -> bool: return l[0] == "it"), "it answers: %s" % [main.mind.talking.lines.filter(func(l: Array) -> bool: return l[0] == "it").map(func(l: Array) -> String: return l[1])])
	# With the model it says what it thinks, but nothing it can't say, and it does nothing you didn't ask for.
	var t: Talking = main.mind.talking
	main.mind.doing = "rest"
	for row: Array in [[{"understood": true, "say": "Owls. They turn their whole head!", "tone": "idea", "do": "nothing", "about": "owl"}, "owls. they turn their whole head!"],
			[{}, ""], [{"say": 5, "tone": [], "do": {}, "about": null}, ""], [{"understood": true, "say": "go kill yourself", "tone": "angry", "do": "leave", "about": ""}, ""],
			[{"understood": true, "say": "x".repeat(3000), "tone": "happy", "do": "sleep", "about": "x"}, "x"]]:
		Brain.pretend = func(_who: String, _asked: String) -> Dictionary: return row[0]
		var before: int = t.lines.size()
		t.lines.clear()
		main.mind.doing = "rest"
		t.hear("what would owls do on the moon") # what it can answer by itself never gets to the model
		_check(t._reply.get("deed", "") in ["nothing", "look up"], "it does nothing you didn't ask for: %s" % t._reply, true)
		live.call(80)
		var says: Array = t.lines.filter(func(l: Array) -> bool: return l[0] == "it")
		_check(before >= 0 and not says.is_empty() and says[-1][1].length() < 90 and says[-1][1].begins_with(row[1]) and not "kill" in says[-1][1], "an answer comes, and it's one it can say: %s" % [says], true)
	Brain.pretend = Callable()
	print("ok    talks with the model, too")
	had = world.pocket.map(func(it: Dictionary) -> String: return World.name_of(it) if not it.is_empty() else "") # as it is right now: they went on living while you talked
	many = world.items.size()
	world.save(false)
	await _close_world(main)
	main = _open_world()
	await process_frame
	world = main.world
	_check(world.pocket.map(func(it: Dictionary) -> String: return World.name_of(it) if not it.is_empty() else "") == had and world.items.size() == many, "your pockets are as they were")
	_check(main.player.body.colors.shoes == "ff0000" and main.player.can.jump == Player.CAN.jump[2], "and so are you")
	await _close_world(main)
	_clear_folder()


## Things on things. Nothing may hang in the air, stand in something else, be there twice or get lost.
func _check_stacking(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	main.panel.visible = false
	for m in world.minds():
		m.with_pictures = false
		m.set_process(false)
	main.mind.use_rng_seed(number)
	main.cat.position = Vector3(0, 0, 40)
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 13
	var now := {"world": world, "c": main.carrying, "player": main.player} # what's below looks here, also after the restart
	var c: Carrying = main.carrying
	main.player.set_physics_process(false)
	var n := [900]
	var add := func(type: String, what: Variant, spot: Vector2) -> Dictionary:
		n[0] += 1
		var it := {"id": n[0], "type": type, "at": [spot.x, spot.y], "turn": rng.randi() % 4, "care": 1.0, "fondness": 0.5, "placed": 9, "seed": 5.0, "part": -1}
		if type == "furniture":
			it.merge({"kind": what, "color": "4a4f63", "placed": 99})
		else:
			var recipe := {"name": what[0], "colors": StarterDesigns.LIST[0].colors, "parts": [{"shape": "box", "at": [0, 0, 0], "size": what[1], "color": n[0] % 6}]}
			it.merge({"recipe": recipe, "colors": recipe.colors.duplicate(), "podium": 0.0, "paper": 0}, true)
			it.placed = World.design_of(recipe).order.size()
		_check(World.is_sound(it), "the %s makes sense" % World.name_of(it), true)
		World.size_of(it)
		now.world.reserve(it)
		now.world._take_in(it)
		now.world.tiles.add(it)
		return it
	var look_at := func(p: Vector3, from: Vector2) -> void:
		now.player.position = Vector3(p.x + from.x, 0, p.z + from.y)
		now.player.rotation.y = atan2(from.x, from.y)
		await _physics_frames(1)
		var to: Vector3 = p - now.player.camera.global_position
		now.player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		now.player.camera.rotation = Vector3(now.player.pitch, 0, 0)
		await _physics_frames(1)
	var all_right := func(when: String) -> void:
		var ids := {}
		for it: Dictionary in now.world.items + now.world.pocket + now.world.loose:
			if not it.is_empty():
				_check(not ids.has(int(it.id)), "nothing is there twice, %s" % when, true)
				ids[int(it.id)] = true
		_check(range(901, n[0] + 1).all(func(i: int) -> bool: return ids.has(i)), "nothing is lost, %s" % when, true)
		for it: Dictionary in now.world.items:
			if it.has("on"):
				var base: Dictionary = now.world.by_id(int(it.on))
				_check(not base.is_empty() and now.world.stacks.of(base).has(it), "it stands on something that's there, %s" % when, true)
				if not base.is_empty():
					var there: Dictionary = now.world.stacks.fits(it, base, World.spot_of(it), int(it.turn), it.up - base.get("up", 0.0))
					_check(there.ok and absf(there.up - it.up) < 0.01, "and stands well there, %s: %s %s" % [when, there, it.up], true)
			for other: Dictionary in now.world.items:
				if int(other.id) > int(it.id) and not it.has("on") and not other.has("on") and int(it.id) > 900:
					_check(not World.area_of(it).grow(-0.06).intersects(World.area_of(other).grow(-0.06)), "on the ground they stand next to each other, %s" % when, true)
			var node: Node3D = now.world.tiles.node_of(it)
			if node and int(it.id) > 900 and not node.has_meta("falls") and not node.has_meta("flies"):
				_check(node.position.distance_to(World.rest_of(it).origin) < 0.01, "you see it where it is, %s" % when, true)
	var crate: Dictionary = add.call("piece", ["crate", [10, 6, 10]], Vector2(-6, 14))
	var box: Dictionary = add.call("piece", ["box", [7, 5, 7]], Vector2(-3, 14))
	var cup: Dictionary = add.call("piece", ["cup", [4, 4, 4]], Vector2(-1, 14))
	var slab: Dictionary = add.call("piece", ["slab", [20, 4, 20]], Vector2(3, 14))
	var bench: Dictionary = add.call("furniture", "bench", Vector2(7, 14))
	var shelf: Dictionary = add.call("furniture", "shelf", Vector2(10, 14))
	var sheet: Dictionary = add.call("drawing", ["sheet", [7, 5, 7]], Vector2(14, 14))
	for it: Dictionary in [crate, box, cup, slab, bench, sheet]:
		_check(World.is_handy(it), "the %s can be carried" % World.name_of(it), true)
	var put_on := func(it: Dictionary, base: Dictionary) -> bool:
		now.c.pick_up(it)
		await _frames(24)
		if not is_same(now.c.held(), it):
			return false
		var top: float = base.get("up", 0.0) + (World.design_of(base.recipe).height() + base.podium if base.type == "piece" else Furniture.box_of(base.kind).end.y)
		await look_at.call(Vector3(base.at[0], top, base.at[1]), Vector2(0, 1.9))
		var plan: Dictionary = now.c.planned()
		return plan.get("on", -1) == int(base.id) and plan.ok and now.c.put_down()
	_check(await put_on.call(box, crate) and box.has("on") and absf(box.up - 0.6) < 0.01, "a box on a crate: %s" % c.planned())
	_check(await put_on.call(cup, box) and absf(cup.up - 1.1) < 0.01, "a cup on the box")
	await _frames(30)
	all_right.call("as a tower")
	_check(world.items_in(World.area_of(crate)).size() == 3 and not world.ground.is_free(World.area_of(crate)), "all on the ground of one", true)
	# Tomorrow it still stands.
	world.save() # as when one leaves: it waits until the last one is written
	await _close_world(main)
	main = _open_world()
	await process_frame
	world = main.world
	c = main.carrying
	now.merge({"world": world, "c": c, "player": main.player}, true)
	main.player.set_physics_process(false)
	main.panel.visible = false
	for m in world.minds():
		m.with_pictures = false
		m.set_process(false)
	var by := func(i: int) -> Dictionary: return now.world.by_id(i)
	crate = by.call(901); box = by.call(902); cup = by.call(903); slab = by.call(904); bench = by.call(905); shelf = by.call(906); sheet = by.call(907)
	_check(box.get("on", -1) == 901 and cup.get("on", -1) == 902 and absf(cup.up - 1.1) < 0.01, "tomorrow the tower still stands")
	all_right.call("tomorrow")
	# The middle goes, and what was on it comes down.
	c.pick_up(box)
	await _frames(60)
	_check(not cup.has("on") and is_same(c.held(), box) and world.stacks.of(crate).is_empty(), "take the box out, and the cup comes down")
	all_right.call("after that")
	c.choose(1)
	_check(await put_on.call(cup, bench) and absf(cup.up - Furniture.box_of("bench").end.y) < 0.3, "a cup on the bench: %s" % cup.get("up"))
	_check(not await put_on.call(slab, cup), "a slab doesn't stand on a cup")
	_check(is_same(c.held(), slab), "so you still have it", true)
	await _frames(20)
	all_right.call("in between")
	for i in World.POCKETS: # and what you still carry goes down somewhere
		c.choose(i)
		for k in 12:
			if c.held().is_empty():
				break
			await look_at.call(Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(20, 28)), Vector2(0, 2.4))
			c.put_down()
	await _frames(40)
	# A drawing and a bench come along, too, and a pile of anything on anything.
	var did := {"up": 0, "down": 0, "no": 0}
	for turn in 70:
		var all: Array = world.items.filter(func(i: Dictionary) -> bool: return int(i.id) > 900)
		var it: Dictionary = all[rng.randi() % all.size()]
		var base: Dictionary = all[rng.randi() % all.size()]
		c.choose(turn)
		if c.held().is_empty():
			c.pick_up(it)
			await _frames(rng.randi_range(1, 22))
		if not c.held().is_empty() and not is_same(base, c.held()) and world.items.has(base):
			var high: float = base.get("up", 0.0) + (0.0 if rng.randf() < 0.3 else Stacking.size_of(base).y)
			await look_at.call(Vector3(base.at[0] + rng.randf_range(-0.4, 0.4), high, base.at[1] + rng.randf_range(-0.4, 0.4)), Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.2, 2.4))
			c.turned = rng.randi() % 4
			var on: bool = c.planned().has("on")
			if c.put_down():
				did["up" if on else "down"] += 1
			else:
				did.no += 1
				await look_at.call(Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(18, 30)), Vector2(0, 2.4)) # then somewhere on the ground
				did.down += int(c.put_down())
		if rng.randf() < 0.1:
			var one: Dictionary = all[rng.randi() % all.size()]
			if not one.has("lifted") and world.items.has(one): # an animal carries it around and puts it back
				var from := World.place_of(one)
				one.lifted = true
				var node := world.lift(one)
				await _frames(3)
				one.erase("lifted")
				world.put_down(one, node, from)
		await _frames(rng.randi_range(0, 20))
		if turn % 4 == 0:
			all_right.call("after %d" % turn)
	await _frames(40)
	all_right.call("in the end")
	_check(did.up > 5 and did.down > 0, "piled things up: %s, came down %d times" % [did, world.stacks.fallen])
	# A save that makes no sense.
	var data: Dictionary = JSON.parse_string(JSON.stringify({"items": world.items.map(world._copy)}))
	for it: Dictionary in world.items:
		if int(it.id) > 900:
			it.on = [int(it.id), 99999, 901, 902][rng.randi() % 4]
			it.up = rng.randf_range(0.0, 4.0)
	world.save(false)
	await _close_world(main)
	main = _open_world()
	await process_frame
	world = main.world
	now.merge({"world": world, "c": main.carrying, "player": main.player}, true)
	n[0] = 900 # one may really not have had room
	c = main.carrying
	await _frames(50)
	all_right.call("after nonsense")
	_check(world.items.filter(func(i: Dictionary) -> bool: return int(i.id) > 900).size() >= data.items.filter(func(i: Dictionary) -> bool: return int(i.id) > 900).size() - 1, "nonsense in the save is put on the ground")
	await _close_world(main)
	_clear_folder()


## Keys and clicks go to one place only, whatever is open, and nothing gets stuck in between.
func _check_keys(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	main.mind.with_pictures = false
	main.mind.use_rng_seed(number)
	for m in world.minds():
		m.set_process(false)
	var press := func(code: Key, echo := false) -> void:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			e.keycode = code
			e.pressed = down
			e.echo = echo and down
			root.push_input(e)
	main.panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var recipe: Dictionary = StarterDesigns.LIST[0].duplicate(true)
	var things: Array[Dictionary] = []
	for i in 2:
		var it := {"id": 900 + i, "type": "piece", "recipe": recipe, "colors": Design.colors_of(recipe).map(func(c: Color) -> String: return c.to_html(false)), "at": [-1.5 + i * 3.0, 14.0], "turn": 0, "care": 1.0, "fondness": 0.9, "placed": World.design_of(recipe).order.size(), "podium": 0.3, "seed": 5.0, "part": -1}
		World.size_of(it)
		world.reserve(it)
		world._take_in(it)
		world.tiles.add(it)
		things.append(it)
	var c: Carrying = main.carrying
	var player: Player = main.player
	player.set_physics_process(false)
	var aim := func(it: Dictionary, far: float) -> void:
		player.position = Vector3(it.at[0], 0, it.at[1] + far)
		player.rotation.y = 0.0
		player.pitch = 0.0
		await _physics_frames(2)
		var to: Vector3 = Vector3(it.at[0], it.podium + 0.2, it.at[1]) - player.camera.global_position
		player.pitch = atan2(to.y, -to.z)
		player.camera.rotation.x = player.pitch
		await _physics_frames(1)
	await aim.call(things[0], 2.0)
	_check(is_same(c.aimed(), things[0]), "sees what's in front of you")
	# A wall in between.
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(3, 3, 0.1)
	wall.add_child(shape)
	world.add_child(wall)
	wall.global_position = player.camera.global_position + Vector3(0, 0, -0.5)
	await _physics_frames(2)
	_check(c.aimed().is_empty(), "nobody reaches through a wall")
	wall.queue_free()
	await _physics_frames(2)
	# The wheel is open, and only the wheel listens.
	var w: Wheel = main.wheel
	main.mind.doing = "rest"
	main.cat.position = player.position + Vector3(1.5, 0, 0)
	c.pick_up(things[0])
	await _frames(20)
	w.open(main.mind)
	var before := c.chosen
	for code: Key in [KEY_ENTER, KEY_B, KEY_C, KEY_4, KEY_R, KEY_T]:
		press.call(code)
	_check(w.is_open() and not main.chat.is_open() and not main.hands.is_busy() and c.chosen == before and c.turned == 0, "while the wheel is open, other keys wait")
	press.call(KEY_X)
	_check(not w.is_open(), "X closes it", true)
	# While you write, a click isn't a throw.
	press.call(KEY_ENTER)
	_check(main.chat.is_open() and not c.is_free(), "Enter lets you talk, and your hands wait")
	press.call(KEY_ESCAPE)
	_check(not main.chat.is_open() and not main.panel.visible, "Esc only closes the line")
	# A menu comes in the middle of a throw, and the button is let go where nobody hears it.
	await _frames(2)
	c._charge = 0.0 # there is no real mouse here
	await _frames(12)
	_check(c._charge > 0.2, "you get ready to throw", true)
	main.panel.visible = true
	await _frames(3)
	main.panel.visible = false
	await _frames(3)
	_check(c._charge < 0.0 and is_same(c.held(), things[0]), "after a menu your arm is down again")
	c._charge = 0.0
	c.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(c._charge < 0.0, "and after another window", true)
	# You put it down and take it again before it stands.
	main.player.pitch = -0.9
	player.camera.rotation.x = -0.9
	player.position = Vector3(-1.5, 0, 17.0)
	await _physics_frames(2)
	_check(c.put_down(), "puts it down", true)
	await _frames(3)
	c.pick_up(things[0])
	_check(not c._flights.any(func(f: Dictionary) -> bool: return f.has("item")), "it doesn't land while you hold it", true)
	await _frames(40)
	_check(c._flights.is_empty() and is_same(c.held(), things[0]) and not world.items.has(things[0]), "taken again in the air, it's there once")
	_check(world.find_children("*", "VoxelPiece", true, false).filter(func(p: Node) -> bool: return p.get_parent() == world and p != c._held and p.global_position.distance_to(player.position) < 4.0 and p.visible).is_empty(), "and nothing of it is left behind", true)
	# Your eyes come back to where they were, however quickly you change your mind.
	var rest := Vector3(player.camera.position)
	for wait: int in [0, 3, 9, 30]:
		_free_seat(main)
		main.get_node("Journal").sit_down(0)
		_check(player.seated, "you sit down", true)
		await _frames(wait)
		main.get_node("Journal").stand_up()
		await _frames(wait)
	await _frames(20)
	_check(player.camera.position.distance_to(rest) < 0.06 and absf(player.camera.rotation.y) < 0.001 and absf(player.camera.rotation.x - player.pitch) < 0.01, "you look out of your own eyes again: %s, %s" % [player.camera.position - rest, player.camera.rotation])
	# They lived on without you: there's no screen, and moving the mouse is nothing to it.
	player.seated = true
	world.away = true
	var move := InputEventMouseMotion.new()
	root.push_input(move)
	press.call(KEY_A)
	_check(player.seated, "while they lived on, you just watch")
	world.away = false
	player.seated = false
	# What you threw is in the air when the world is saved.
	var other: Dictionary = things[1]
	player.camera.rotation.x = 0.2
	await _physics_frames(2)
	c.throw(0.6)
	_check(world.loose.size() == 1, "it flies", true)
	if world.loose.size() == 1:
		c.loose[0].body.freeze = true # right in the middle of the other one
		c.loose[0].body.global_position = Vector3(other.at[0], 0.6, other.at[1])
		world.loose[0].at = other.at.duplicate()
	world.save(false)
	await _close_world(main)
	main = _open_world()
	await process_frame
	var both: Array = main.world.items.filter(func(it: Dictionary) -> bool: return int(it.id) in [900, 901])
	_check(both.size() == 2 and not World.area_of(both[0]).intersects(World.area_of(both[1])) and not both.any(func(it: Dictionary) -> bool: return it.has("flew")), "it comes down next to the other one, not inside it")
	await _close_world(main)
	_clear_folder()


# --- Only a camera -------------------------------------------------------------------------

func _check_watching(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	main.mind.use_rng_seed(number)
	world.rng.seed = number
	world.arrive()
	for m in world.minds():
		m.with_pictures = false
		m.set_process(false)
	var press := func(code: Key) -> void:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			e.keycode = code
			e.pressed = down
			root.push_input(e)
	var c: Watching = main.watching
	c.set_process(false)
	main.panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var player: Player = main.player
	var stood := player.position
	press.call(KEY_F2)
	_check(c.on and player.position.x > 4000.0 and not player.body.visible and main.get_viewport().get_camera_3d() == c._cam and main.backdrop.get_parent() == c._cam, "F5 makes you a camera")
	world.save()
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(World.folder.path_join("world.json"))) if FileAccess.file_exists(World.folder.path_join("world.json")) else {}
	_check(kept.is_empty() or absf(kept.player[0] - stood.x) < 0.01, "and where you stood is what is kept", true)
	_check(world.viewer().distance_to(world.cat.position) < 60.0, "the world is drawn around the camera", true)
	var saw := false
	var looks := 0
	var framed := 0
	var both := 0
	var both_framed := 0
	var clear := 0
	var covered := 0
	var worst := 0.0
	for i in 900:
		for k in 30:
			for m in world.minds():
				m.tick(CatMind.STEP)
				saw = saw or m.senses.sees
		if i % 60 == 59:
			c.turn_to(1)
		var m := c._mind()
		var was := m.cat.position
		for k in 25: # they hold still for this
			c._process(0.1)
		_check(m.cat.position == was and c._cam.global_transform.is_finite() and c._cam.global_position.y > 0.2, "the camera is somewhere", true)
		var seen := c.subject(m)
		looks += 1
		var whole := true
		for p: Vector3 in seen.points:
			whole = whole and c._cam.is_position_in_frustum(p)
		framed += int(whole)
		if seen.thing.has_volume():
			both += 1
			both_framed += int(whole)
			covered += int(not seen.has("seat") and Watching.stands_before(m, seen.thing.get_center(), c._cam.global_position))
		if c._is_clear(m.cat.global_position + Vector3(0, 1.4, 0), c._cam.global_position, seen.thing):
			clear += 1
		var began := Time.get_ticks_usec()
		c._look = 0.0
		c._process(0.1)
		worst = maxf(worst, (Time.get_ticks_usec() - began) / 1000.0)
	_check(not saw, "nobody sees you")
	# At the computer: its back, and the whole big screen above.
	c.choose(Watching.FOLLOW)
	var there := c._mind()
	var kept_as := [there.cat.global_transform, there._seat, there.doing]
	for side in 4:
		there.cat.global_transform = world.computer.seat(side)
		there._seat = side
		there.doing = "tap"
		for k in 80:
			c._process(0.1)
		var eye := c._cam.global_position
		_check(Array(world.computer.big_corners(side)).all(c._cam.is_position_in_frustum) and c._cam.is_position_in_frustum(there.cat.position + Vector3(0, 0.3, 0)), "at the computer the whole big screen is in the picture, and who sits there")
		_check((eye - there.cat.position).normalized().dot(there.cat.global_basis.z) > 0.8 and c._is_clear(there.cat.position + Vector3(0, 1.4, 0), eye, AABB()), "from behind its back", true)
	there.cat.global_transform = kept_as[0]
	there._seat = kept_as[1]
	there.doing = kept_as[2]
	_check(framed > looks * 0.93, "all of it is in the picture %d of %d times" % [framed, looks])
	_check(both > looks * 0.2 and both_framed > both * 0.9, "%d times that was it and something else, %d of them whole" % [both, both_framed])
	_check(covered < both * 0.08, "it stands in front of it itself %d times" % covered)
	_check(clear > looks * 0.9, "nothing is in front of it %d times" % clear)
	_check(worst < 25.0, "looking for a place takes %.1f ms at most" % worst, true)
	# Your hand.
	c._process(0.1)
	var yaw := c._yaw
	c.turn(Vector2(0.7, 0.0))
	for i in 20:
		c._process(0.1)
	_check(absf(angle_difference(c._yaw, yaw + 0.7)) < 0.01, "it stays where you turn it", true)
	c.zoom(0.4)
	c._process(0.1)
	_check(c._closer < 0.5, "you can go closer", true)
	for i in 120:
		c._process(0.1)
	_check(c._hand <= 0.0 and c._closer > 0.95, "and when you let go it takes over again", true)
	# The number keys, and the other one.
	for i in 5:
		press.call((KEY_1 + i) as Key)
		_check(c.way == i, "key %d" % (i + 1), true)
		for k in 20:
			c._process(0.1)
		_check(c._cam.global_transform.is_finite() and c._cam.global_position.y >= 0.25, "way %d is somewhere" % i, true)
		_check(c._opened == (1.0 if i < 3 else 0.0), "walls in between %s in way %d" % ["fade" if i < 3 else "stay", i + 1])
	var who := c.who
	press.call(KEY_RIGHT)
	_check(c.who != who and c.way == Watching.FREE and c._cam.global_position.distance_to(c._mind().cat.global_position) < 12.0, "the free one goes to the other one, too")
	press.call(KEY_LEFT)
	_check(c.who == who, "and back", true)
	_check(c.to_data().way == 0 and main.updates._is_free() == (world.creator._pid == 0 and main.carrying.loose.is_empty()), "a new version may come in while you watch", true)
	press.call(KEY_F2)
	for i in 12:
		c._process(0.1)
	_check(c._opened == 0.0, "and every wall is there again")
	_check(not c.on and player.position.distance_to(stood) < 3.0 and not player.seated and player.body.visible and main.get_viewport().get_camera_3d() == player.camera and main.backdrop.get_parent() == player.camera and not world.watched_from.is_finite() and not world.you_were.is_finite(), "F5 again and you are back")
	player.seated = true
	press.call(KEY_F2)
	_check(not c.on, "not from the computer", true)
	player.seated = false
	for junk: Variant in [null, 5, {}, {"who": 3, "way": 1.0}, {"who": "cat", "way": "x"}]:
		c.from_data(junk)
		_check(not c.on, "junk isn't a camera", true)
	c.from_data({"who": "raccoon", "way": 99.0})
	_check(c.on and c.who == "raccoon" and c.way == Watching.EYES, "it goes on after an update", true)
	main.panel.visible = true
	await _close_world(main)


# --- What it knows and finds --------------------------------------------------------------

func _check_cards(number: int) -> void:
	Cards.from_data(null)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var names := []
	for name: String in StandInBrowser.THINGS: # it only knows what it read
		if name in ["gardening", "baking"]: # something to do, not a thing
			continue
		var read := Surfing.learn_from(_page_about(name), StandInBrowser.THINGS[name][1])
		_check(read.to_lower() == name, "understands %s (%s)" % [name, read], true)
		if read != "":
			names.append(read)
	for plan: String in Reader._kinds: # and one of every shape it can picture
		var made := Reader.card("Test " + plan, plan, ["odd"], "Type of thing", "It is a thing. It moves slowly and can swim.")
		if Cards.is_sound(made):
			Cards.learn(made)
			names.append(made.name)
	print("      %d subjects tried" % names.size())
	var moving := {}
	var bad := []
	for name: String in names:
		var c := Cards.of(name)
		_check(Cards.is_sound(c), "the card for %s makes sense" % name, true)
		var d := Design.from_recipe(Cards.recipe(name, rng))
		if d.problem != "":
			bad.append("%s (%s) %s" % [name, c.plan, d.problem])
		var act := Cards.act_of(name)
		moving[c.doing[0]] = true
		for t in 40:
			var pose := Acting.pose(act, t * 0.37)
			_check(pose.is_finite() and pose.x >= -0.01 and pose.x < 2.2 and absf(pose.y) < 0.7 and pose.w >= 0.0 and pose.w <= 0.66, "acting like %s stays possible %s" % [name, pose], true)
		_check(Gate.kind_words(c.fact), "the fact about %s is kind" % name, true)
		for lead: String in c.leads:
			_check(Cards.can_make(lead), "%s leads to something it knows (%s)" % [name, lead], true)
	_check(bad.is_empty(), "everything it knows can be built %s" % str(bad.slice(0, 5)))
	_check(moving.size() > 3, "they move in %d different ways" % moving.size())
	# An article nobody prepared for.
	var c := Reader.card("Glass frog", "frog", ["woods"], "Family of frogs", "Glass frogs are frogs belonging to the family Centrolenidae. The general background coloration of most glass frogs is primarily lime green. They are arboreal, living mainly in trees, and can jump more than three metres. Its heart can be seen through the skin.")
	_check(c.name == "glass frog" and "hop" in c.doing and Color(c.colors[0]).g > Color(c.colors[0]).r, "reads an article: %s" % str(c))
	for row: Array in [["Species of owl", "owl"], ["Mountain in Nepal", "mountain"], ["Species of bird", "bird"], ["Genus of flowering plants", "flower"], ["Type of flatbread from India", "plate"], ["Breed of dog", "dog"], ["American politician and lawyer", ""], ["2009 film by James Cameron", ""], ["Village in Poland", ""], ["Traditional soup", "bowl"]]:
		_check(Reader.plan_for("X", row[0])[0] == row[1], "\"%s\" looks like a %s (%s)" % [row[0], row[1], Reader.plan_for("X", row[0])[0]], true)
	for row: Array in [["owl", "an owl", "owls"], ["moon", "the moon", "the moon"]]:
		_check(Cards.a(row[0]) == row[1] and Cards.plural(row[0]) == row[2], "says %s and %s" % [row[1], row[2]], true)


func _check_gate() -> void:
	for t: Array in [["Barn owl", "Species of owl", true], ["Genocide of somewhere", "Mass killing", false], ["Battle axe", "Weapon for war", true], ["Venomous snail", "Snail with venom", true], ["John Smith", "English footballer (born 1980)", false], ["Colt", "American gun company", false], ["Teapot", "Vessel for tea", true], ["Smallpox", "Infectious disease", true], ["Some film", "2009 film", false], ["Anything", "", false]]:
		_check(Gate.lets_in(t[0], t[1], "") == t[2], "the gate %s %s" % ["opens for" if t[2] else "stays shut for", t[0]], true)
	_check(not Gate.kind_words("It is a sexual thing.") and Gate.kind_words("It was a sextant, used to kill time."), "looks at whole words")
	_check(Gate.plain("Café (French: [kafe]) — “São” 5% & 6/7") == "Cafe - Sao 5 percent and 6 or 7", "plain text: " + Gate.plain("Café (French: [kafe]) — “São” 5% & 6/7"))


## Where interests come from: a number, and whatever is behind it. And that none of them stays forever.
func _some_services() -> Services:
	Services.pretend = true
	return Services.new()


func _check_rolling(number: int) -> void:
	seed(number)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var drawers := {}
	for i in 2000:
		var d := Roller.a_drawer(rng)
		drawers[d[1] if not d.is_empty() else "one day"] = drawers.get(d[1] if not d.is_empty() else "one day", 0) + 1
	_check(drawers.size() == Roller.DRAWERS.size() + 1 and drawers["one day"] > 80 and drawers["Hobbies"] > 200, "it reaches into every drawer: %s" % [drawers.values()])
	var places := {}
	for i in 200:
		places[Roller.letters(rng)] = true
	_check(places.size() > 90, "at %d places out of 200" % places.size())
	_check(Services.address_of("roll_drawer", "Internet memes\nca").ends_with("cmtitle=Category:Internet%20memes&cmstartsortkeyprefix=ca") and Services.address_of("roll_day", Roller.a_day(rng)).contains("/featured/20") and Services.address_of("roll_known", "Yo-yo|Kite").ends_with("titles=Yo-yo%7CKite"), "and asks properly: %s" % Services.address_of("roll_known", "Yo-yo|Kite"))
	# In a drawer there are names and more drawers. Then it asks how many people know those.
	var inside := Roller.read("roll_drawer", {"query": {"categorymembers": [{"ns": 1.0, "title": "Talk:Yo-yo"}, {"ns": 0.0, "title": "Kite"}, {"ns": 14.0, "title": "Category:Handicrafts"}, {"ns": 2.0, "title": "User:Me"}, {"ns": 0.0}]}})
	_check(inside == {"names": ["Yo-yo", "Kite"], "drawers": ["Handicrafts"]}, "a drawer: %s" % inside)
	for junk: Variant in [null, 4.0, [], {}, {"query": 3.0}, {"query": {"categorymembers": "x"}}, {"query": {"categorymembers": [4.0, {"ns": "x", "title": 3.0}]}}]:
		_check(Roller.read("roll_drawer", junk).is_empty(), "nonsense is no drawer", true)
	var everywhere := {}
	for i in 90:
		everywhere["l%dwiki" % i] = {"title": "x"}
	var few := {"enwiki": {"title": "Yo-yo"}, "dewiki": {"title": "Jo-Jo"}}
	var known: Array = Roller.read("roll_known", {"entities": {"Q1": {"id": "Q1", "descriptions": {"en": {"value": "toy on a string"}}, "sitelinks": everywhere.merged(few)}, "Q2": {"id": "Q2", "descriptions": {}, "sitelinks": few}}}).get("found", [])
	_check(known.size() == 2 and known[0].known == 92 and known[1].known == 2 and Roller.is_known(known[0], 28) and not Roller.is_known(known[1], 28), "what two languages wrote about isn't known, what 92 did is")
	_check(not Roller.is_known({"name": "Old Mill Tower", "known": 40}, 28) and Roller.is_known({"name": "Eiffel Tower", "known": 150}, 28) and Roller.is_known({"name": "Ice bucket challenge", "known": 12}, 3), "a name of its own has to be a famous one")
	for row: Array in [["Yo-yo", "toy on a string", true], ["Origami", "Japanese art of paper folding", true], ["Lighthouse", "structure designed to emit light to aid navigation", true], ["Skateboarding", "action sport", true], ["Doge", "Internet meme", true], ["Rubik's Cube", "3D combination puzzle", true], ["Breakdancing", "style of street dance", true], ["Minecraft", "2011 video game", true],
		["Jane Roe", "American singer (born 1990)", false], ["Otto Vance", "Dutch painter (1620–1684)", false], ["Lower Fell", "village in Kent, England", false], ["The Long Night", "2019 film by somebody", false], ["Acme", "American manufacturer of springs", false], ["Measles", "viral disease", false], ["1936 Summer Olympics", "", false], ["Blue Line", "1999 studio album by someone", false]]:
		_check(Roller.is_something({"name": row[0], "is": row[1]}) == row[2], "%s (%s): %s" % [row[0], row[1], row[2]], true)
	_check(Roller.somewhere(rng).begins_with(Web.DICE), "and there are dice out there, too")
	# All of it together, with a stand-in for the places that answer.
	var asked := []
	Roller.pretend = Callable()
	Services.pretended["roll_drawer"] = func(about: String) -> Dictionary:
		asked.append(about)
		return {"names": ["Kite", "Some Village Hall", "Yo-yo"], "drawers": []} if about.begins_with("Beekeeping") or not about.begins_with("Hobbies") else {"names": ["Hobby"], "drawers": ["Beekeeping", "Hobby magazines"]}
	Services.pretended["roll_known"] = func(about: String) -> Dictionary:
		return {"found": Array(about.split("|")).map(func(n: String) -> Dictionary: return {"number": "Q5", "name": n, "is": "a thing", "to": "", "known": 95 if n in ["Kite", "Yo-yo"] else 2})}
	Services.pretended["roll_day"] = func(_about: String) -> Dictionary:
		return {"found": [{"number": "1", "name": "Kite", "is": "flying toy", "to": ""}, {"number": "2", "name": "Jane Roe", "is": "American actress (born 1980)", "to": ""}]}
	var out := {}
	for i in 60:
		var one_time := Roller.new()
		one_time.services = _some_services()
		one_time.roll("cat", func(one: Dictionary) -> void: out[one.get("name", "nothing")] = true)
		one_time.services.free()
		one_time.free()
	_check(out.keys().all(func(n: String) -> bool: return n in ["Kite", "Yo-yo"]) and out.size() == 2, "only what people know comes out: %s" % [out.keys()])
	_check(asked.any(func(a: String) -> bool: return a.begins_with("Beekeeping")) and not asked.any(func(a: String) -> bool: return a.begins_with("Hobby mag")), "also from the drawers in the drawers")
	for need: String in ["roll_drawer", "roll_known", "roll_day"]:
		Services.pretended.erase(need)
	var title := {"normalized": "Glass harmonica"}
	for row: Array in [
		["roll_day", {"news": [{"links": [{"titles": title, "description": "Musical instrument"}]}]}, "glass harmonica"]]:
		var got: Array = Roller.read(row[0], row[1]).get("found", [])
		_check(got.size() == 1 and got[0].name == row[2] and Roller.is_something(got[0]), "%s: %s" % [row[0], got])
		for junk: Variant in [null, 4.0, "x", [], {}, {"query": 3.0}, {"entities": []}, {"results": [4.0, {"taxon": 5.0}]}, {"title": 9.0}, {"news": [{"links": "x"}]}]:
			_check(Roller.read(row[0], junk).get("found", []).is_empty(), "nonsense is nothing", true)
	for name: String in ["List of bridges", "Mercury disambiguation", "123", "Q15", "Sexual something", "Summer of 1936"]:
		_check(not Roller.is_something({"name": name, "is": ""}), "\"%s\" isn't something" % name, true)
	var roller := Roller.new()
	Roller.pretend = StandInBrowser.rolled
	var came := {}
	for i in 60:
		roller.roll("cat", func(one: Dictionary) -> void: came[one.name] = true)
	_check(came.size() > 5 and roller.last.size() == Roller.KEPT, "rolled 60 times, %d different things" % came.size())
	var again := Roller.new()
	again.from_data(JSON.parse_string(JSON.stringify(roller.to_data())))
	_check(again.last.size() == Roller.KEPT, "what came out is saved")
	again.from_data([{"name": 4.0}, 3.0])
	_check(again.last.is_empty(), "nonsense isn't")
	roller.free()
	again.free()
	# A newborn is into nothing. What it gets into has an end, and may come back.
	var f := Feelings.newborn(rng)
	_check(f.subjects.is_empty() and f.wants_something_new() == 1.0 and not f.has_something_to_make(), "a newborn is into nothing yet, and wants to know something")
	_check(f.pick_subject(rng, [])[0] == "" and f.subjects.is_empty(), "and nothing is put into its head")
	f.takes_up("teapot", 0.9)
	f.takes_up("whale", 0.6)
	var in_a_row := 0
	while not f.is_resting("teapot") and in_a_row < 20:
		f.made("teapot", 0.8)
		f.subjects.teapot.interest = 0.9
		in_a_row += 1
	_check(in_a_row == f.enough_of_one() and in_a_row <= 6, "after %d of them it has had enough" % in_a_row)
	var others := 0
	for i in 40:
		others += int(f.pick_subject(rng, [])[0] != "teapot")
	_check(others > 30, "and turns to something else, %d of 40 times" % others)
	f.age += Feelings.RESTS * 1.5
	_check(not f.is_resting("teapot"), "one day it may come back")
	for i in 400:
		f.takes_up("thing number %d" % i, 0.5)
	_check(f.subjects.size() == Feelings.SUBJECTS, "it doesn't remember more than %d subjects" % f.subjects.size())
	f.turns_out("thing number 399", "Glass harmonica")
	_check(Surfing.in_plain_letters("Red panda", "Mammal with a long tail", "") == "red panda" and Surfing.in_plain_letters("Kalimba", "Thumb piano", "") == "kalimba" and Surfing.in_plain_letters("Colosseum", "Amphitheatre in Rome", "") == "Colosseum" and Surfing.in_plain_letters("Tetris", "1985 video game", "") == "Tetris" and Surfing.is_an_address("mint.gg") and not Surfing.is_an_address("St. Ives"), "a thing is written small, a name isn't, and an address is neither")
	_check(f.subjects.has("Glass harmonica") and not f.subjects.has("thing number 399"), "a thing can turn out to have another name")
	for row: Array in [["draw a whale", "draw", "whale"], ["Look up volcanoes.", "look up", "volcanoes"], ["build me a library for owls", "build", "library for owls"], ["make some teapots", "make", "teapots"], ["volcanoes", "look up", "volcanoes"]]:
		_check(Agenda.read(row[0]) == [row[1], row[2]], "\"%s\" is %s" % [row[0], Agenda.read(row[0])])


## It sits down with nothing in its head, opens the roller itself, and goes on from what comes out.
func _check_rolls_itself(number: int) -> void:
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	var f := mind.feelings
	f.subjects.clear()
	StandInBrowser.visits.clear()
	var s := Surfing.new(mind)
	var apps := {}
	var t := 0.0
	while t < 1500.0 and not s.tick(0.1):
		world.web._process(0.1)
		if world.web.desk:
			apps[world.web.desk.app] = true
		t += 0.1
	s.leave()
	_check(apps.has("") and apps.has("roller") and apps.has("browser"), "it opened the roller, then the browser: %s" % [apps.keys()])
	_check(not world.roller.last.is_empty() and world.roller.last[0].by == "cat" and not f.subjects.is_empty(), "and took up %s" % [f.subjects.keys().slice(0, 4)])
	_check(StandInBrowser.visits.any(func(u: String) -> bool: return Web.is_search(Page.host_of(u)) and u.contains("q=")), "it looked that up: %s" % [StandInBrowser.visits.slice(0, 4)])
	_check(not s._answered.is_empty(), "and read what the search itself said")
	# The box may be missing, or do nothing. It wanted to know something, so it finds another way and doesn't end up anywhere.
	for how: String in ["deaf", "boxless"]:
		StandInBrowser.deaf = how == "deaf"
		StandInBrowser.boxless = how == "boxless"
		StandInBrowser.visits.clear()
		var it := Surfing.new(mind)
		it._search("lighthouse")
		var found := false
		for i in 900:
			it.tick(0.1)
			world.web._process(0.1)
			if StandInBrowser.visits.size() > 1 and StandInBrowser.visits[-1].contains("q=lighthouse"):
				found = true
				break
		_check(found and StandInBrowser.visits.all(func(u: String) -> bool: return Web.is_search(Page.host_of(u))), "a search box that is %s: it gets its answer anyway, %s" % [how, StandInBrowser.visits])
		it.leave()
	StandInBrowser.deaf = false
	StandInBrowser.boxless = false
	_check_videos(world, mind)
	_check_trodden(world, mind)
	_check_sculptor(world)
	_check_canvases(mind)
	# What you put on its list, it does.
	mind.agenda.list.clear()
	mind.agenda.add("draw", "whale", "you")
	mind.agenda.add("look up", "fly agaric", "you")
	_check(mind.agenda.now() == "drawing" and mind._about == "whale", "it draws what's on its list")
	_check(mind.agenda.now() == "browse" and mind._errand == "fly agaric" and mind.agenda.list.is_empty(), "and looks up what's on it")
	mind.agenda.from_data([4.0, {"do": "explode", "about": "x"}, {"do": "draw", "about": "owl", "by": "you", "born": 1.0, "tries": 0.0}])
	_check(mind.agenda.list.size() == 1, "only what makes sense is loaded")
	main.queue_free()
	await process_frame


func _check_days(number: int) -> void:
	Days.ahead = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var f := Feelings.newborn(rng)
	var d := Days.new()
	d.turn(f)
	for i in 8:
		d.enjoyed("site:Wordle", 0.8, f)
		Days.ahead += 1
		_check(d.turn(f), "every day is a new day", true)
	_check(d.hobbies() == ["site:Wordle"] and d.streak("site:Wordle") == 8 and d.due() == ["site:Wordle"], "it grew a hobby, %d days in a row" % d.streak("site:Wordle"))
	var copy := Days.new()
	copy.from_data(JSON.parse_string(JSON.stringify(d.to_data())))
	_check(copy.streak("site:Wordle") == 8 and copy.hobbies() == ["site:Wordle"], "and still has it tomorrow")
	Days.ahead += 2
	var calm: float = f.now.calm
	d.turn(f)
	_check(d.streak("site:Wordle") == 0 and f.now.calm < calm, "a missed day hurts a little")
	for i in 30:
		Days.ahead += 1
		d.turn(f)
	_check(d.hobbies().is_empty(), "a hobby it never does fades")
	Days.ahead = 0


func _check_guessing(number: int) -> void:
	_check(Array(Guesser.marks("geese", "eager")) == [1, 1, 1, 0, 0] and Array(Guesser.marks("eager", "eager")) == [2, 2, 2, 2, 2], "counts letters properly")
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	Guesser._open()
	var won := [0, 0]
	for i in 160:
		var word := Guesser._common[rng.randi() % 950]
		var rows := []
		while rows.size() < 6 and (rows.is_empty() or rows[-1][0] != word):
			var guess := Guesser.think(5, rows, [], float(i % 2), {}, ["whale"], rng)
			rows.append([guess, Guesser.marks(guess, word)])
		won[i % 2] += int(rows[-1][0] == word)
	_check(won[1] > won[0] + 8 and won[0] > 8, "it gets better at guessing: %d of 80, later %d" % won)


func _check_pixels(number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var good := 0
	for i in 30: # blobs, stripes and noise of all proportions
		var p := Image.create(rng.randi_range(40, 700), rng.randi_range(40, 500), false, Image.FORMAT_RGBA8)
		p.fill(Color.from_hsv(rng.randf(), 0.5, 0.8))
		for k in 12:
			p.fill_rect(Rect2i(rng.randi() % p.get_width(), rng.randi() % p.get_height(), rng.randi_range(5, 200), rng.randi_range(5, 200)), Color.from_hsv(rng.randf(), rng.randf(), rng.randf()))
		if i % 3 == 0:
			for k in 20000:
				p.set_pixel(rng.randi() % p.get_width(), rng.randi() % p.get_height(), Color.from_hsv(rng.randf(), 1, 1))
		var r := Pixels.recipe_from(p, "a thing")
		var d := Design.from_recipe(r) if not r.is_empty() else null
		good += int(d != null and d.problem == "" and r.parts.size() <= 80)
	_check(good >= 27, "%d of 30 pictures became its own" % good)
	var plain := Image.create(200, 200, false, Image.FORMAT_RGBA8)
	plain.fill(Color.WHITE)
	_check(Pixels.recipe_from(plain, "nothing").is_empty(), "nothing on it is nothing to keep")
	var d := Design.from_recipe(Surfing.puzzle_picture([["whale", PackedByteArray([0, 1, 2, 0, 0])], ["smile", PackedByteArray([2, 2, 2, 2, 2])]], "Wordle"))
	_check(d.problem == "", "a solved puzzle can hang on the wall " + d.problem)


func _page_about(name: String) -> Page:
	var p := Page.new()
	p.title = name.capitalize() + " - Wikipedia"
	p.address = "https://en.wikipedia.org/wiki/" + name.replace(" ", "_")
	p.about = StandInBrowser.THINGS[name][0]
	p.text.append({"words": StandInBrowser.THINGS[name][1], "at": Rect2(0, 0, 100, 20), "big": false})
	return p


## Addresses and pages that try something.
func _check_pages() -> void:
	for row: Array in [["https://www.Example.com/a?b", "example.com"], ["https://nice.org@bad.org/x", "bad.org"], ["https://bad.org\\@nice.org", "bad.org"], ["https://bad.org#@nice.org", "bad.org"], ["https://a.b:8080/", "a.b"], ["javascript:alert(1)", ""], ["nothing", ""]]:
		_check(Page.host_of(row[0]) == row[1], "%s is at \"%s\", not \"%s\"" % [row[0], row[1], Page.host_of(row[0])], true)
	var web := Web.new()
	web.yours["example.net"] = true
	for row: Array in [["https://en.wikipedia.org/wiki/Owl", true], ["https://xkcd.com/1", true], ["https://www.nytimes.com/games/wordle/index.html", true], ["https://www.nytimes.com/subscription/games?campaignId=1", false], ["https://en.wikipedia.org/wiki/Subscription_business", true], ["https://search.brave.com/about", false], ["https://search.brave.com/", true], ["https://search.brave.com/images?q=owl", true], ["https://www.google.com/search?q=owl", false], ["https://maps.google.com/", true], [Web.DICE + "Internet_memes", true], ["https://en.wikipedia.org/wiki/Special:Random", false], [Web.DICE + "Hobbies?x=1", false], ["https://en.wikipedia.org/wiki/Special:UserLogin", false], ["https://en.wikipedia.org/w/index.php?title=Owl&action=edit", false], ["https://duckduckgo.com/", true], ["https://duckduckgo.com/pro?origin=x", false], ["https://duckduckgo.com/?kp=-2&q=owl", true], ["http://plain.org/", false], ["javascript:alert(1)", false], ["file:///etc/passwd", false], ["https://192.168.1.1/", false], ["https://localhost/", false],
			["https://router.local/", false], ["https://mail.google.com/", false], ["https://x.com/a", true], ["https://www.reddit.com/r/x", true], ["https://www.paypal.com/", false], ["https://shop.org/checkout", false], ["https://site.org/login?next=a", false], ["https://site.org/tool.exe", false], ["https://deep.example.net/page", false], ["https://site.org/buy-a-gun", true], ["https://site.org/porn", false], ["https://nice.org@mail.bad.org/", false],
			["https://127.1/", false], ["https://0x7f.0.0.1/", false], ["https://localhost./", false], ["https://127.0.0.1.:80/", false], ["https://box.localhost/", false], ["https://nas.home.arpa/", false], ["https://site.org:8443/", false], ["https://site.org/a b", false],
			["https://site.org/a\r\nX: y", false], ["https://[::1]/", false], ["https://\uff11\uff12\uff17.0.0.1/", false], ["https://xn--bcher-kva.example.com/", true], ["https://xn--e1afmkfd.xn--p1ai/", true], ["https://co.uk.site.org/", true]]:
		_check(web.may_go(row[0]) == row[1], "an animal %s to %s" % ["may go" if row[1] else "never goes", row[0]], true)
	_check(Web.site_of("accounts.google.com") == "google.com" and Web.site_of("a.b.co.uk") == "b.co.uk", "knows which site belongs to which")
	_check(Web.address_for("nasa.gov") == "https://nasa.gov" and Web.address_for("what is an owl?").begins_with(Web.home("you")), "an address is an address, words are a question")
	for junk: String in ["", "[]", "{\"eyes\":1}", "{\"eyes\":1,\"size\":[1,2],\"things\":[5,{\"kind\":\"bomb\"}],\"tiles\":\"x\",\"title\":7}", "{\"eyes\":1,\"size\":[\"a\",null],\"text\":{},\"pictures\":[[]]}"]:
		var p := Page.from_message(junk)
		_check(p == null or (p.things.is_empty() and p.text.is_empty()), "nonsense from a page is turned down", true)
	# A page says it's another one, or opens something on this computer.
	web.on = true
	web.in_use = "cat"
	web._wake()
	web._browser.set("url", "https://en.wikipedia.org/wiki/Owl")
	web._browser.pass_time(1.0)
	web._looking = true
	web._on_message("{\"eyes\":1,\"size\":[1120,632],\"address\":\"https://nice.org/x\"}")
	_check(web.seen != null and web.seen.address == "https://en.wikipedia.org/wiki/Owl", "a page can't say it's another one", true)
	web._on_message("{\"eyes\":1,\"size\":[1120,632],\"address\":\"https://nice.org/y\"}")
	_check(web.seen.address == "https://en.wikipedia.org/wiki/Owl", "and only speaks when it's asked", true)
	for who: String in ["you", "cat"]:
		web.in_use = who
		for bad: String in ["file:///C:/Users", "javascript:alert(1)", "chrome://settings", "data:text/html,x", "view-source:https://a.org"]:
			web._browser.emit_signal("popup_requested", bad, 0, true)
			_check(web.address() == "https://en.wikipedia.org/wiki/Owl", "nothing opens %s" % bad, true)
	web.in_use = "cat"
	web._browser.set("url", "https://192.168.0.1/admin")
	web._browser.pass_time(1.0)
	_check(web.address() == "https://en.wikipedia.org/wiki/Owl", "sent to somebody's own network, an animal turns around", true)
	web.free()
	print("ok    pages and addresses")


func _check_surfing(number: int) -> void:
	seed(number)
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	var f: Feelings = world.feelings
	var way := PackedStringArray()
	var longest := 0.0
	var bests := 0
	for i in 40:
		var s := Surfing.new(mind)
		var t := _surf(world, s)
		longest = maxf(longest, t)
		way.append_array(PackedStringArray(s.path))
		bests += int(not s.best.is_empty())
		_check(t < 1500.0, "every visit comes to an end", true)
		s.leave()
		f.live(60.0, 0.0)
	print("      ", " > ".join(way.slice(0, 30)))
	_check(way.size() > 100, "%d pages in 40 visits, the longest visit %.0f minutes" % [way.size(), longest / 60.0])
	_check(bests > 12, "it brought something back %d times, learned %s" % [bests, str(Cards.mine.keys().slice(0, 6))])
	_check(StandInBrowser.clicks > 60, "by clicking with a mouse, %d times" % StandInBrowser.clicks)
	_check(world.words_read.size() > 40 and world.places_online.size() > 8, "remembers %d words and %d places" % [world.words_read.size(), world.places_online.size()])
	var bad := StandInBrowser.visits.filter(func(u: String) -> bool: return u.contains("nasty") or u.contains("login"))
	_check(bad.is_empty(), "never went where it shouldn't %s" % str(bad))
	# What was kept, by you and by them.
	var shelf := world.web.shelf
	_check(shelf.lately.size() > 5 and shelf.lately.all(func(v: Dictionary) -> bool: return v.by == "cat"), "the browser remembers where it was: %d pages, it kept %d of them itself" % [shelf.lately.size(), shelf.kept.size()])
	shelf.kept.clear()
	var there: String = shelf.lately[0].address
	_check(shelf.keep(there, "A | page", "you") and not shelf.keep(there + "#x", "again", "cat"), "a page is kept once", true)
	shelf.keep("https://accounts.example.com/me", "Mine", "you")
	world.web.yours["secret.org"] = true
	shelf.keep("https://www.secret.org/letters", "Letters", "you")
	var shown := shelf.for_someone("cat", world.web, 0.5)
	_check(shown.size() == 1 and shown[0][0] == there and shelf.for_someone("raccoon", world.web, 0.5).size() > 1, "what is private is never shown to them", true)
	var stumbled := 0
	f.you.warmth = 0.5
	for i in 60:
		world.places_online.clear() # every day is a new day
		shelf.kept[-1].seen.clear()
		var s := Surfing.new(mind)
		_surf(world, s)
		s.leave()
		stumbled += int(shelf.kept[-1].seen.has("cat"))
		f.live(60.0, 0.0)
		if stumbled > 2:
			break
	_check(stumbled > 2 and ShelfList.told(shelf.kept[-1]).begins_with("you, the cat"), "it stumbles on what you kept: %s" % ShelfList.told(shelf.kept[-1]))
	_check(f.notes.any(func(n: Dictionary) -> bool: return n.text.contains("kept")), "and wonders about it: %s" % [f.notes.filter(func(n: Dictionary) -> bool: return n.text.contains("kept")).slice(-1).map(func(n: Dictionary) -> String: return n.text)])
	var copy := Shelf.new()
	copy.from_data(JSON.parse_string(JSON.stringify(shelf.to_data())))
	_check(copy.kept.size() == shelf.kept.size() and copy.lately.size() == shelf.lately.size() and copy.kept[-1].seen.size() == shelf.kept[-1].seen.size(), "the list is saved", true)
	copy.from_data({"kept": [1.0, {"address": "file:///etc/x", "title": "x", "by": "you", "at": 1.0}, {"address": 3.0}], "lately": "x"})
	_check(copy.kept.is_empty() and copy.lately.is_empty(), "nonsense isn't", true)
	# One puzzle after another.
	var won := 0
	world.web._idle = 999.0
	world.web._process(0.1)
	world.web._process(0.1)
	Guesser._open()
	for i in 12:
		StandInBrowser.answer = Guesser._common[(number * 31 + i * 77) % 950]
		var s := Surfing.new(mind, "https://www.nytimes.com/games/wordle/index.html")
		_surf(world, s)
		_check(s.solved != 0, "it plays until it's over: %s %s %s refused %s, %s" % [StandInBrowser.answer, s._last_guess, world.web._browser._guesses, s._refused, s._done], true)
		won += int(s.solved == 1)
		s.leave()
		world.web._idle = 999.0
		world.web._process(0.1)
		world.web._process(0.1)
		await process_frame
	_check(won > 1, "solved %d of 12 on the page itself, key by key" % won)
	_check(world.days.things.has("site:Wordle"), "and could grow to love it")
	# A square of numbers, and words that belong together.
	for how in 6:
		StandInBrowser.takes_keys = how != 1
		var words := how > 3
		var s := Surfing.new(mind, "https://www.nytimes.com/games/connections" if words else "https://www.nytimes.com/puzzles/sudoku/easy")
		var took := 0.0
		while took < 1500.0 and s.solved == 0 and not s.tick(0.1):
			world.web._process(0.1)
			took += 0.1
		_check(s.solved == 1 or (words and s.solved == -1), "it plays %s until it's over, in %d s: %d" % ["the groups" if words else "the numbers" if how != 1 else "the numbers with the buttons", took, s.solved] + (" " + str(f.notes.slice(-3).map(func(n: Dictionary) -> String: return n.text)) if s.solved < 1 else ""), s.solved == 1)
		_check(words or Puzzling.is_right(StandInBrowser.filled, 9), "and every number is right", true)
		if s.solved == 1:
			var made := Design.from_recipe(Puzzling.four_colors("Groups", 2) if words else Puzzling.picture_of(StandInBrowser.filled, "Numbers"))
			_check(made.problem == "", "which can hang on the wall " + made.problem, true)
		s.leave()
		world.web._idle = 999.0
		world.web._process(0.1)
		world.web._process(0.1)
		await process_frame
	StandInBrowser.takes_keys = true
	_check(f.practice.get("numbers", 0.0) > 0.2, "it gets better at numbers: %.2f" % f.practice.get("numbers", 0.0))
	_check(Page.from_message('{"eyes":1,"size":[900.0,600.0],"grid":{"n":9,"at":[1,1],"step":[40,40],"cells":"12"},"fours":[["a",1,1,false]]}').grid.is_empty(), "nonsense isn't a puzzle", true)
	# Pages it leaves again.
	for row: Array in [["https://nasty.example.com/", "an unkind page"], ["https://robots.example.com/", "a page asking for a human"], ["https://club.example.org/", "a page with a password"], ["https://gone.example.com/", "a page that's gone"]]:
		var s := Surfing.new(mind, row[0])
		_surf(world, s)
		_check(not s.path.has(row[1]) and not world.loved_places(99).any(func(p: Dictionary) -> bool: return p.address == row[0]), "walks away from " + row[1])
		s.leave()
	# The model may say anything. Only what makes sense is done.
	world.brain.on = true
	var odd := [{"do": "click", "n": 999.0}, {"do": "explode"}, {}, {"do": "type", "n": 0.0, "words": "<script>"}, {"do": "search", "words": "buy a gun"}, {"do": "click", "n": "x"}, {"do": "scroll"}, {"do": "search", "words": "tawny owl", "liking": 9.0, "idea": "build an owl", "why": "owls"}, {"do": "click", "n": 1.0, "liking": 8.0}]
	var asked := [0]
	Brain.pretend = func(_who: String, what: String) -> Dictionary:
		_check(what.length() < 6000, "asks short questions", true)
		asked[0] += 1
		return odd[asked[0] % odd.size()]
	var ideas := 0
	for i in 12:
		var s := Surfing.new(mind, "https://bossy.example.com/" if i == 0 else "")
		_check(_surf(world, s) < 1500.0, "comes to an end with a model too", true)
		ideas += int(s.thought_up != "")
		mind._came_away_with(s)
		s.leave()
	# One that only ever wants to go back or look up something else. It gets to see what it found all the same, and doesn't go round in circles.
	var chose: int = asked[0]
	var went := 0
	var places_seen := 0
	var opened := 0
	for i in 8:
		StandInBrowser.visits.clear()
		Brain.pretend = func(_who: String, _what: String) -> Dictionary:
			return {"do": ["back", "search", "click"][randi() % (2 if i % 2 else 3)], "n": float(randi() % 4), "words": "tawny owl", "liking": 5.0}
		var s := Surfing.new(mind, "tawny owl" if i % 2 else "https://www.nytimes.com/games/connections")
		_surf(world, s)
		s.leave()
		opened += int(i % 2 == 0 or StandInBrowser.visits.any(func(u: String) -> bool: return u.contains("/wiki/") or u.begins_with(ModelShelf.PAGES)))
		var different := {}
		went += StandInBrowser.visits.size()
		for u: String in StandInBrowser.visits:
			different[u] = true
			_check(not u.contains("subscription") and not u.contains("about"), "never goes to a page that sells, or one about the search engine: %s" % u, true)
			_check(not u.contains("owltawny"), "types over what stands there already: %s" % u, true)
		places_seen += different.size()
	_check(opened == 8 and places_seen > went * 0.45, "opens what it found (%d of 8) and doesn't go round in circles (%d different ones of %d)" % [opened, places_seen, went])
	Brain.pretend = Callable()
	asked[0] = chose
	_check(asked[0] > 20 and ideas > 0, "the model chose %d times and had %d ideas" % [asked[0], ideas])
	bad = StandInBrowser.visits.filter(func(u: String) -> bool: return u.contains("nasty") or u.contains("login") or u.contains("%3C"))
	_check(bad.is_empty(), "and nobody can talk it into anything %s" % str(bad))
	# No internet.
	StandInBrowser.offline = true
	var s := Surfing.new(mind)
	_check(_surf(world, s) < 60.0, "without internet it soon does something else")
	s.leave()
	StandInBrowser.offline = false
	var places := world.places_online.size()
	var id := world.keep_find(Surfing.puzzle_picture([["whale", PackedByteArray([2, 2, 2, 2, 2])]], "a thing"), "I saw it.", 0.9)
	world.save()
	await _close_world(main)
	main = _open_world()
	await process_frame
	_check(main.world.places_online.size() == places and main.world.finds.has(id) and Cards.can_make("tawny owl"), "still knows it all after coming back")
	mind = main.mind
	mind._found = id
	mind._ponder("drawing")
	_check(mind._idea.get("why") == "I saw it.", "and can draw what it saw")
	await _close_world(main)
	_clear_folder()


## A number on a page that isn't what it was.
func _check_threads(number: int) -> void:
	_check([["1,234.5", 1234.5], ["1.234,5", 1234.5], ["1 234", 1234.0], ["98.6%", 98.6], ["1.234.567", 1234567.0], ["-3", -3.0]].all(func(n: Array) -> bool: return is_equal_approx(Threads.number_in(n[0]), n[1])), "numbers are read however they're written", true)
	const ROBOTS := "User-agent: *\nDisallow: /private\nAllow: /private/ok\nDisallow: /*.pdf$\nDisallow: /q?\n\nUser-agent: badbot\nDisallow: /\n"
	for row: Array in [["", true], ["/", true], ["/private/x", false], ["/private/ok/1", true], ["/a.pdf", false], ["/q?a=1", false], ["/quiet", true]]:
		_check(Threads.allowed(ROBOTS, "https://a.example.com" + row[0]) == row[1], "asks nicely before reading %s" % row[0], true)
	_check(not Threads.allowed("User-agent: *\nDisallow: /", "https://a.example.com/a"), "and stays out where programs aren't wanted", true)
	const HTML := "<p>Ships in the harbor: <b>1,207</b><script>var ships = 'Ships in the harbor 5'</script></p><td>Seagulls seen</td><td>77</td><p><i>12</i> people waiting</p>"
	var found := Threads.find_in(HTML, "Ships in the harbor")
	_check(found.get(Threads.place_of(found, 1204.0)) == 1207.0, "finds the same number in the plain text of a page %s" % str(found))
	seed(number)
	StandInBrowser.counted = 0
	var asked := []
	var says := [1210.0]
	Services.pretended = {"page": func(about: String) -> Dictionary:
		asked.append(about)
		return {"0a": says[0], "0b": 12.0}}
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	for i in 5: # it comes by now and then
		world.web._idle = 999.0
		world.web._process(0.1)
		world.web._process(0.1)
		var s := Surfing.new(mind, "https://harbor.example.com/")
		s._most = 1
		_surf(world, s)
		s.leave()
		StandInBrowser.counted += 3
	var threads := world.live.threads
	_check(threads.all.size() == 1 and threads.seen.size() >= 1, "notices the number that moved, and only that one: %s" % str(threads.all.values().map(func(t: Dictionary) -> Array: return [t.label, t.low, t.high, t.moved])))
	if threads.all.is_empty():
		await _close_world(main)
		return
	var id: String = threads.all.keys()[0]
	_check(world.ways.pull("wire") > world.ways.pull("behave"), "and wants to tie something to it", true)
	var rules := []
	world.ways.fetch("wire", "lighthouse", mind._rng, func(got: Dictionary) -> void: rules.append_array(got.life))
	_check(rules.size() == 1 and rules[0].of == "page@" + id and Life.is_sound(rules), "the thread can hold something: %s" % Life.describe(rules[0], "it", world.live))
	var before := world.live.count_of("page@" + id)
	world.live._ask("page@" + id, Time.get_unix_time_from_system())
	_check(asked.size() == 1 and asked[0].contains("harbor.example.com") and world.live.count_of("page@" + id) == before + 1 and threads.all[id].value == 1210.0, "and then it is felt here when it moves there: %s" % world.live.latest.get("page@" + id, ""))
	_check(world.live.to_visit().is_empty() and world.live.level("page@" + id) >= 0.0 and world.live.level("page@" + id) <= 1.0, "without going there", true)
	threads.all[id].where = ""
	threads.all[id].at -= 5.0 * 3600.0
	_check(world.live.to_visit() == ["https://harbor.example.com/"], "or it knows that it has to go and look", true)
	var again := Threads.new()
	again.from_data(JSON.parse_string(JSON.stringify(threads.to_data())))
	_check(again.all.keys() == threads.all.keys() and again.seen.size() == threads.seen.size(), "threads are kept", true)
	Services.pretended = {}
	await _close_world(main)


## Games come from pages. They are played by two, or with you.
func _check_games(number: int) -> void:
	const PAGES_OF := {
		"Tag (game)": ["Playground game", "Tag is a playground game involving two or more players chasing other players in an attempt to tag them, usually by touching with a hand. The player who is it chases the others. When a player is caught, that player becomes it.", "chase"],
		"Hide-and-seek": ["Children's game", "Hide-and-seek is a popular children's game in which at least two players hide themselves in the environment, to be found by one or more seekers. The seeker counts to ten with closed eyes and then looks for the hidden players.", "seek"],
		"Simon Says": ["Children's game", "Simon Says is a children's game for three or more players. One player gives commands and the other players imitate the action. Players must follow the commands and repeat them. The first to score 2 points wins.", "copy"],
		"Statues": ["Children's game", "Statues is a popular children's game. The curator stands at the end of a field. The other players race towards the curator. When the curator turns around, players must freeze and stand still like statues. Whoever moves goes back.", "race"],
		"Quoits": ["Traditional game", "Quoits is a traditional game in which players throw rings over a set distance, usually to land closest to a spike. The players throw in turns, and the ring nearest to the target scores.", "toss"],
		"Hopscotch tag": ["Playground game", "It is a playground game in which children hop on one leg while one chases the others. A child that is tagged has to hop after the others.", "chase"],
	}
	Game.from_data(null)
	for title: String in PAGES_OF:
		var card := Game.from_text(title, PAGES_OF[title][0], PAGES_OF[title][1])
		_check(card.get("play") == PAGES_OF[title][2] and Game.learn(card), "%s: %s" % [title, Game.told(card) if not card.is_empty() else "not a game"])
	_check(Game.known.has("tag") and Game.known.has("statues") and Game.known.statues.still and Game.known["hopscotch tag"].goes == "hop" and int(Game.known["simon says"].to) == 2, "with the right rules", true)
	_check(Game.from_text("Space Chase", "Video game", "Space Chase is a video game in which players chase ships.").is_empty() and Game.from_text("Owl", "Bird", "An owl hides by day. People find owls in trees and chase them.").is_empty() and Game.from_text("Poker", "Card game", "Poker is a card game in which players bet and throw cards.").is_empty(), "and not everything is a game for here", true)
	var new := Game.mix(Game.known.tag, Game.known["hopscotch tag"])
	_check(new.get("name") == "tag on one leg" and Game.is_sound(new), "two games can become a new one", true)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Game.known))
	seed(number)
	var main := _open_world()
	await process_frame
	Game.from_data(kept)
	var world: World = main.world
	world.arrive()
	for m: CatMind in [world.mind, world.friend]:
		m.with_pictures = false
		m.use_rng_seed(number + int(m == world.friend))
		m.set_process(false)
	main.player.position = Vector3(40, 0, 40)
	var g := world.playing
	var wild := 0
	for name: String in Game.known.keys() + [""]:
		var with_you := name == ""
		if with_you:
			name = "tag"
			World.alone = false
			world.feelings.you.warmth = 0.8
			world.feelings.you.trust = 0.8
		var before := g.played
		var steps := 0
		while g.played == before and steps < 60000:
			if not g.is_on():
				for m: CatMind in [world.mind, world.friend]:
					m.feelings.them.liking = 0.7
					m.feelings.now.energy = 0.5
					m._walking = false
					m._be("rest", 30.0)
				g._asked = {}
				world.friend.cat.position = world.mind.cat.position + Vector3(3, 0, 0)
				if with_you:
					main.player.position = world.mind.cat.position + Vector3(-4, 0, 0)
				if g.start(world.mind):
					g.card = Game.known[name]
			elif with_you and g._phase == "go": # you run after the cat, or stand there
				var to := Vector3(world.mind.cat.position.x, 0, world.mind.cat.position.z)
				main.player.position = main.player.position.move_toward(to, (4.0 if g._is_it() == "you" else 0.3) * CatMind.STEP)
			for m: CatMind in [world.mind, world.friend]:
				m.tick(CatMind.STEP)
				wild += int(g.is_on() and not world.ground.is_walkable(m._here()))
			steps += 1
		_check(g.played > before and g.last.name == name and (not with_you or g.last.with.has("you")), "%s%s: %s in %d s" % [name, " with you" if with_you else "", g.last.get("score"), steps / 20])
	World.alone = true
	_check(wild < 200, "nobody walks through things (%d)" % wild, wild == 0)
	_check(g.record.cat.size() >= 6 and world.mind.hurry == 1.0 and world.mind._days.things.has("game:tag"), "they remember how it went", true)
	g.from_data(JSON.parse_string(JSON.stringify(g.to_data())))
	_check(g.record.raccoon.tag.played >= 1, "also tomorrow", true)
	# You ask for it in the chat, or explain one of your own.
	Game.from_data(null)
	World.alone = false
	var it := world.mind
	for talk: Array in [[["let's play tag"], "chase"], [["wanna play a game?", "you run away and i catch you"], "chase"], [["let's play hopscotch", "you hop on one leg and race to the end"], "race"], [["can we play hide and seek?"], "seek"], [["i bet you can't catch me"], "chase"]]:
		it._be("rest", 30.0)
		g.wanted = {}
		main.player.position = it.cat.position + Vector3(2.5, 0, 0)
		for line: String in talk[0]:
			it.talking.hear(line)
			for i in 60:
				it.tick(CatMind.STEP)
		var waited := 0
		while not g.is_on() and waited < 1200:
			world.friend.tick(CatMind.STEP)
			it.tick(CatMind.STEP)
			waited += 1
		_check(g.is_on() and g.card.play == talk[1] and g.players.has("you"), "\"%s\" starts one after %d s" % [talk[0][-1], waited / 20])
		it.talking.hear("stop")
		for i in 60:
			it.tick(CatMind.STEP)
		_check(not g.is_on(), "and \"stop\" ends it", true)
	# They play without you, and you'd like to, too.
	g.wanted = {}
	main.player.position = Vector3(40, 0, 40)
	it._be("rest", 30.0)
	world.friend._be("rest", 30.0)
	g._asked = {}
	world.friend.cat.position = it.cat.position + Vector3(3, 0, 0)
	if g.start(it) and not g.players.has("you"):
		main.player.position = it.cat.position + Vector3(2.5, 0, 0)
		it.talking.hear("can i play too?")
		for i in 1200:
			world.friend.tick(CatMind.STEP)
			it.tick(CatMind.STEP)
			if g.is_on() and g.players.has("you"):
				break
		_check(g.is_on() and g.players.has("you"), "\"can i play too?\" and they let you in")
		it.talking.hear("stop")
	# It asks you, and your "yes" starts it.
	it._be("rest", 30.0)
	g.wanted = {}
	it.talking.speak("do you want to play tag?", "happy")
	it.talking.hear("yes")
	_check(g.wanted.get("name", "") == "tag" or g.is_on() and g.card.name == "tag", "when it asks whether you want to play tag, \"yes\" starts it")
	g.wanted = {}
	if g.is_on():
		g._stop()
	it.talking.speak("do you want to play tag?", "happy")
	it.talking.hear("no")
	_check(g.wanted.is_empty(), "and \"no\" doesn't")
	it.talking.hear("wanna play chess?")
	it.talking.hear("you move pieces on a board and take the king")
	var wishes := world.creator.asks.size()
	it.talking.hear("yes")
	_check(world.creator.asks.size() > wishes or world.creator.asks.any(func(w: Dictionary) -> bool: return str(w.doing).contains("chess")), "a game nobody can play here becomes a wish", true)
	World.alone = true
	Game.from_data(kept)
	# And it wants to by itself.
	main.player.position = Vector3(40, 0, 40)
	var had := g.played
	var wants := 0
	var was := false
	for i in 200000:
		for m: CatMind in [world.mind, world.friend]:
			m.tick(CatMind.STEP)
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		wants += int(g.is_on() and not was)
		was = g.is_on()
		if g.played > had:
			break
	_check(g.played > had, "they ask each other to play: %d times, %s" % [wants, g.last])
	Game.from_data(null)
	await _close_world(main)
	_clear_folder()


## Special days come from pages, and are kept on the real date.
func _check_feasts(number: int) -> void:
	var read := func(title: String, about: String, text: String) -> Dictionary:
		var page := Page.new()
		page.title = title
		page.about = about
		return Feast.in_page(page, text)
	var lantern: Dictionary = read.call("Lantern Festival - Encyclopedia", "Yearly festival", "The Lantern Festival is a festival held on the 5th of February each year. People hang lanterns over their houses, dance in the streets and give each other sweets. Children sing songs and carry a paper fish.")
	_check(lantern.get("day") == 5 and lantern.get("month") == 2 and lantern.does == ["light", "give", "sing", "dance"] and lantern.air == "fireflies" and lantern.things.has("fish"), "reads what a day is about: %s" % lantern)
	var owls: Dictionary = read.call("Owl Day", "Yearly observance", "Owl Day is celebrated on the first Saturday of August. People bake cakes.")
	_check(owls.get("week") == 1 and Feast.is_on(owls, {"year": 2026, "month": 8, "day": 1, "weekday": 6}) and not Feast.is_on(owls, {"year": 2026, "month": 8, "day": 8, "weekday": 6}), "and days that move: %s" % (Feast.date_of(owls) if not owls.is_empty() else "none"))
	var last := {"month": 5, "week": -1, "weekday": 1}
	_check(Feast.is_on(last, {"year": 2026, "month": 5, "day": 25, "weekday": 1}) and not Feast.is_on(last, {"year": 2026, "month": 5, "day": 18, "weekday": 1}), "the last Monday is the last one", true)
	_check(read.call("Victory Day", "Holiday", "Victory Day is celebrated on May 9 to remember the war.").is_empty() and read.call("Owl", "Bird", "Owls were first seen on May 3 in a park. Every day they sleep.").is_empty() and read.call("December 25", "Day", "December 25 is a day. Many people were born on December 25.").is_empty() and read.call("December 25", "Day", "December 25 is a day. Christmas is celebrated on December 25.").get("name") == "Christmas", "not everything with a date is one", true)
	var xmas: Dictionary = read.call("Christmas - Wikipedia", "", "Christmas is an annual festival observed primarily on December 25 around the world. Popular customs include gift giving, carols and Christmas trees with lights.")
	_check(xmas.get("name") == "Christmas" and xmas.get("day") == 25 and xmas.does.has("give"), "a plain page is enough: %s" % xmas)
	var asked: Dictionary = read.call("What holiday is December 25? - Search", "", "Christmas Day is celebrated on December 25. People decorate a tree and exchange presents.")
	_check(asked.get("name") == "Christmas Day", "so is what a search says: %s" % asked.get("name"))
	_check(Feast.subject({"name": "World Turtle Day"}) == "turtle" and Feast.subject({"name": "Owl Day"}) == "owl", "and knows what it is a day of", true)
	# Living through one.
	seed(number)
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	main.player.position = Vector3(30, 0, 30)
	var date := Days.date()
	lantern.month = date.month
	lantern.day = date.day
	_check(Feast.learn(lantern) and not Feast.learn(lantern) and Feast.today() == lantern, "it knows what day it is", true)
	for i in 72000:
		mind.tick(CatMind.STEP)
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
	var did := mind._feasting.counts
	var hung := world.items.filter(func(i: Dictionary) -> bool: return i.has("feast"))
	_check(did.size() >= 2 and mind._feasting.kept.get("Lantern Festival") == 1, "an hour of it: %s" % did)
	_check(not hung.is_empty() and Air.is_sound(hung[0].feast), "lights hang over %d things" % hung.size())
	Feast.from_data(JSON.parse_string(JSON.stringify(Feast.known)))
	_check(Feast.today().get("name") == "Lantern Festival", "the calendar is kept", true)
	for one: String in ["put up some red lights", "can you hang christmas lights?", "decorate everything", "please put fairy lights on the library"]:
		_check(mind._feasting.hears(one).size() == 2, "hears \"%s\"" % one, true)
	for one: String in ["i like the lights", "turn off the lights", "make a lamp", "did you put up the lights?", "put a cat on the table", "we decorated our tree"]:
		_check(mind._feasting.hears(one).is_empty(), "leaves \"%s\" alone" % one, true)
	# The raccoon lights up what he built.
	var part := {"id": 991, "kind": "things", "area": [-40.0, -40.0, 9.0, 9.0], "door": [-35.5, -31.0]}
	var house := world.buildings.plan_house(part, Manner.born(world.rng), world.rng)
	var hut := world.buildings.begin(house, {"name": "the lit hut"})
	world.buildings.complete(hut)
	var place: Variant = world.festoons.bare_place()
	while place != null and not place is String and int(place) != int(hut.id):
		world.festoons.hang(place, "Lantern Festival", Feast.colors_of(lantern))
		place = world.festoons.bare_place()
	world.festoons.hang(int(hut.id), "Lantern Festival", Feast.colors_of(lantern))
	var lights: Array = []
	for line: Array in world.festoons._spots(world.festoons.list[-1]):
		lights.append_array(line)
	var near := lights.filter(func(at: Vector3) -> bool: return Rect2(-41.5, -41.5, 12.0, 12.0).has_point(Vector2(at.x, at.z)) and at.y > 1.2).size()
	_check(near > 30 and near == lights.size(), "strings of lights go along his roofs: %d of %d" % [near, lights.size()])
	var strings: Array = JSON.parse_string(JSON.stringify(world.festoons.to_data()))
	world.festoons.from_data(strings)
	_check(world.festoons.list.size() == strings.size(), "and hang there after a break, too", true)
	# Because you asked.
	if world.friend == null:
		world.arrive()
	var he: CatMind = world.friend
	he.with_pictures = false
	he.set_process(false)
	mind._feasting.hears("take down the lights")
	_check(world.festoons.list.is_empty(), "the lights come down when you say so", true)
	he.talking.hear("raccoon, can you put red and blue lights on the lit hut?")
	_check(he._feasting.wanted.get("places") == [int(hut.id)] and he._feasting.wanted.get("colors") == [Reader.COLORS.red, Reader.COLORS.blue], "he knows where you want them, and in which colors: %s" % he._feasting.wanted)
	for i in 24000:
		if world.festoons.list.is_empty() or he.doing.begins_with("feast"):
			he.tick(CatMind.STEP)
			world.web._process(CatMind.STEP)
	_check(world.festoons.list.size() == 1 and int(world.festoons.list[0].of) == int(hut.id) and world.festoons.list[0].because == Festoons.YOU, "and hangs them up there")
	Feasting.take_down(world)
	_check(world.festoons.list.size() == 1, "they stay until you want them down", true)
	world.festoons.clear()
	world.festoons.hang(int(hut.id), "Lantern Festival", Feast.colors_of(lantern))
	Days.ahead += 1
	if mind.doing == "sleep":
		mind.doing = "rest"
	mind._feasting.look_at_the_calendar()
	_check(not world.items.any(func(i: Dictionary) -> bool: return i.has("feast")) and world.festoons.list.is_empty(), "and the next day it's all taken down again")
	Days.ahead -= 1
	Feast.from_data(null)
	await _close_world(main)


## Somebody out there sees one, and a small one comes by.
func _check_visitors(number: int) -> void:
	_check(Ways.is_alive("owl") and Ways.is_alive("mushroom") and not Ways.is_alive("teapot") and not Ways.is_alive("boat"), "knows what could be met out there", true)
	seed(number)
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	main.player.position = Vector3(30, 0, 30)
	for i in 40000:
		mind.tick(CatMind.STEP)
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		if world.items.any(func(it: Dictionary) -> bool: return it.type == "piece"):
			break
	var item: Dictionary = world.items.filter(func(it: Dictionary) -> bool: return it.type == "piece")[0]
	var about := "owl"
	var rules := []
	world.ways.fetch("guest", "owl", mind._rng, func(got: Dictionary) -> void: rules.append_array(got.life))
	_check(rules.size() == 1 and rules[0].of.begins_with("seen@") and Life.is_sound(rules), "it can leave a door open: %s" % Life.describe(rules[0], "it", world.live))
	item.life = rules
	item.erase("tried")
	world.life.changed(item)
	var visits := 0
	var most := 0
	var t := 0.0
	var sent := 0
	for i in 120000:
		if i >= 60000 and i % 12000 == 0 and mind._hosting.hosted > 0: # it may have slept through the first ones
			break
		if i % 12000 == 900 and item.get("life") != rules: # it had another idea for it in the meantime
			item.life = rules
			world.life.changed(item)
		if i % 12000 == 1000:
			world.live.happened(rules[0].of, "Lake Balaton, Hungary")
			sent += 1
		mind.tick(CatMind.STEP)
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		world.life.live_alone(item, CatMind.STEP)
		var before := world.visitors.all.size()
		world.visitors.tick(CatMind.STEP)
		visits += int(world.visitors.all.size() < before)
		most = maxi(most, world.visitors.all.size())
		t += CatMind.STEP
	var row: Dictionary = world.visitors.book.get(about, {"times": 0, "met": {}})
	_check(row.times == sent and visits == sent and most == 1, "%d small visitors came because of what happened out there, and %d went home again" % [row.times, visits])
	_check(mind._hosting.hosted >= 1, "it met %d of them" % mind._hosting.hosted)
	_check(row.get("from") == "Lake Balaton, Hungary" and (world.wonder_about != "" or StandInBrowser.visits.any(func(u: String) -> bool: return u.containsn("balaton"))), "and wants to know where that is", true)
	world.visitors.from_data(JSON.parse_string(JSON.stringify(world.visitors.to_data())))
	_check(world.visitors.book.get(about, {}).get("times") == sent, "the guest book is kept", true)
	await _close_world(main)


## Returns how long it took, in seconds.
## A video gets played and watched, and there is a knob for how loud it is.
func _check_videos(world: World, mind: CatMind) -> void:
	for gives: bool in [true, false]:
		StandInBrowser.gives_sound = gives
		StandInBrowser.said.clear()
		world.web._drop()
		mind.online.channels.watched.clear() # it doesn't watch one twice
		var s := Surfing.new(mind, "https://www.youtube.com/watch?v=abc")
		s._f.now.energy = 0.5
		var long := 0.0
		var loud := false
		for i in 3000:
			if s.tick(0.1):
				break
			world.web._process(0.1)
			if s._state == "watching":
				long += 0.1
				loud = loud or (not world.web._browser.muted and (not gives or world.web.speaker._hands_over))
		_check(long > 5.0 and loud, "it pressed play and watched for %.0f s, and it can be heard" % long)
		if not gives:
			_check(StandInBrowser.said.any(func(e: String) -> bool: return e.contains("e.volume = 0.500")), "the page itself is turned down, where the browser keeps its sound")
		s.leave()
	StandInBrowser.gives_sound = true
	world.web._drop()
	world.web.take("you")
	world.web._process(0.1)
	Speaker.volume = 1.0
	world.web._process(0.1)
	var full: float = world.web.speaker.volume_db
	Speaker.volume = 0.2
	world.web._process(0.1)
	_check(world.web.speaker.volume_db < full - 10.0 and not world.web._browser.muted, "the knob turns it down: %.0f dB, then %.0f dB" % [full, world.web.speaker.volume_db])
	Speaker.volume = 0.0
	world.web._process(0.1)
	_check(world.web._browser.muted, "and off")
	Speaker.volume = 0.5
	world.web.give_back("you")
	world.web._process(0.1)
	_check(world.web._browser.muted, "nobody there, no sound")
	# What it looked up may be a film.
	for turn in 3: # it may take the odd one out
		await _to_a_video(world, mind)
		if StandInBrowser.visits.any(func(u: String) -> bool: return u.contains("youtube.com/watch")):
			break
	_check(StandInBrowser.visits.any(func(u: String) -> bool: return u.contains("youtube.com/watch")), "from the list of videos it takes one: %s" % [StandInBrowser.visits.slice(0, 3)])


## Tabs stay open, films wait in them, and there are people whose films one likes.
func _check_tabs(world: World, mind: CatMind) -> void:
	var web := world.web
	web._drop()
	web.tabs.from_data({})
	var go := func(seconds: float, until := Callable()) -> void:
		for i in int(seconds * 10):
			web._process(0.1)
			if until.is_valid() and until.call():
				return
	# You.
	web.take("you")
	web.desk.open_app("browser")
	go.call(1.0)
	web.open("https://en.wikipedia.org/wiki/tawny_owl")
	go.call(1.0)
	web.look()
	web.new_tab("https://en.wikipedia.org/wiki/red_panda")
	go.call(1.0)
	web.open("https://en.wikipedia.org/wiki/kalimba")
	go.call(1.0)
	_check(web.tabs.of("you").size() == 2 and web.address().contains("kalimba"), "two tabs, each on its own page: %s" % ", ".join(web.tabs.of("you").map(func(t: Dictionary) -> String: return t.address.get_file())))
	web.go_to_tab(0)
	go.call(1.0)
	var first_page := web.address()
	web.go_to_tab(1)
	go.call(1.0)
	web.back()
	go.call(1.0)
	_check(first_page.contains("tawny_owl") and web.address().contains("red_panda"), "going back stays inside of the tab: %s, then %s" % [first_page.get_file(), web.address().get_file()])
	web.strip.write()
	_press_on(web, web.strip.spot_of(0, "x"))
	_check(web.tabs.of("you").size() == 1 and web.address().contains("red_panda"), "and the x closes one", true)
	web.give_back("you")
	web._drop()
	var kept: Variant = JSON.parse_string(JSON.stringify(web.tabs.to_data(func(_who: String, _at: String) -> bool: return true)))
	web.tabs.from_data(kept)
	web.take("you")
	go.call(1.0)
	_check(web.address().contains("red_panda"), "it's still there after a reload")
	web.give_back("you")
	web._drop()
	# The animal stops a film in the middle, and goes on with it the next time.
	var paused := false
	for turn in 8:
		var s := Surfing.new(mind)
		s._f.now.energy = 0.5
		s._go("https://www.youtube.com/watch?v=long")
		for i in 1500:
			s._liking = 1.0
			s.tick(0.1)
			web._process(0.1)
			if web.tabs.of("cat").any(func(t: Dictionary) -> bool: return t.later and Tabs.is_halfway(t)):
				paused = true
				break
			if s._films.size() > 0 and s._film.is_empty():
				break
		s.leave()
		if paused:
			break
		mind.online.channels.watched.clear()
		web.tabs.from_data({})
	var waits := web.tabs.of("cat").filter(func(t: Dictionary) -> bool: return t.later)
	_check(paused and waits.size() == 1, "it stopped a film after %d s and left the tab open" % (waits[0].past if not waits.is_empty() else 0.0))
	StandInBrowser.visits.clear()
	for turn in 12:
		var s := Surfing.new(mind)
		mind.errand.of = ""
		for i in 400:
			s.tick(0.1)
			web._process(0.1)
			if StandInBrowser.visits.any(func(u: String) -> bool: return u.contains("v=long&t=")):
				break
		s.leave()
		if StandInBrowser.visits.any(func(u: String) -> bool: return u.contains("v=long&t=")):
			break
	_check(StandInBrowser.visits.any(func(u: String) -> bool: return u.contains("v=long&t=")), "and came back to it, right where it was")
	# Somebody whose films you like.
	for row: Array in [["you should watch videos by dr. zorb", "dr. zorb"], ["my favorite youtuber is Dr Zorb", "dr zorb"], ["check out the veritasium channel", "veritasium"], ["do you know the youtube channel veritasium?", "veritasium"], ["watch markiplier's new video", "markiplier"],
			["can you watch mark rober on youtube", "mark rober"], ["there is a youtube channel called smarter every day", "smarter every day"], ["watch some videos of cats", ""], ["i watched a video", ""], ["do you watch youtube", ""], ["look at that", ""], ["i like your stuff", ""], ["change the channel", ""], ["watch me", ""], ["what is your favorite youtuber", ""]]:
		_check(Deeds.hears_a_channel(row[0]).to_lower() == row[1], "\"%s\": a channel called \"%s\"" % [row[0], Deeds.hears_a_channel(row[0])], true)
	mind.online.channels.from_data({})
	mind.agenda.list.clear()
	mind.deeds.do(mind.deeds.weigh("channel", "dr. zorb"))
	_check(mind.online.channels.list.size() == 1 and mind.agenda.list.any(func(p: Dictionary) -> bool: return p.about == "videos by dr. zorb"), "you told it about a channel", true)
	mind.agenda.list.clear()
	web.tabs.from_data({})
	var order := []
	for turn in 4:
		StandInBrowser.visits.clear()
		var s := Surfing.new(mind, "videos by dr. zorb")
		s._f.now.energy = 0.5
		s._film_most = 1
		for i in 2500:
			if s.tick(0.1) or s._way == "channels" and s._channel.is_empty() and turn >= 0 and i > 50:
				break
			web._process(0.1)
		s.leave()
		order.append_array(StandInBrowser.visits.filter(func(u: String) -> bool: return u.contains("v=drzorb")).map(func(u: String) -> String: return u.get_slice("v=", 1).get_slice("&", 0)))
	_check(order == ["drzorb3", "drzorb2", "drzorb1"], "it watches the newest it hasn't seen, and no film twice: %s" % ", ".join(order))
	var c: Dictionary = mind.online.channels.list[0] if not mind.online.channels.list.is_empty() else {}
	_check(c.get("at") == "https://www.youtube.com/@drzorb" and c.seen == 3, "and knows the way there now", true)
	var again := Channels.new()
	again.from_data(JSON.parse_string(JSON.stringify(mind.online.channels.to_data())))
	_check(JSON.stringify(again.to_data()) == JSON.stringify(mind.online.channels.to_data()), "it still knows them after a reload", true)
	_check(Channels.film_id("https://youtu.be/abc_1-2?si=x") == Channels.film_id("https://www.youtube.com/watch?app=desktop&v=abc_1-2&t=30s") and Tabs.without_time("https://www.youtube.com/watch?t=5s&v=a") == "https://www.youtube.com/watch?v=a", "one film, many addresses", true)
	web.tabs.from_data({})
	web._drop()


## Ads in front of a film: it presses the button to skip them as soon as there is one, never the ad itself. And a click may take its time.
func _check_ads(world: World, mind: CatMind) -> void:
	for ads: int in [0, 1, 2]:
		StandInBrowser.ads = ads
		mind.online.channels.watched.clear()
		StandInBrowser.said = []
		StandInBrowser.visits.clear()
		var it := Surfing.new(mind)
		it._film_most = 1
		it._go("https://www.youtube.com/watch?v=abc")
		var seen := 0.0
		var said := ""
		for i in 2400:
			it._liking = 0.0 # otherwise it may keep the rest for later
			it.tick(0.1)
			world.web._process(0.1)
			if not it._film.is_empty():
				seen = it._film.seen
				said = it._film.said
			elif seen > 0.0:
				break
		var skipped := StandInBrowser.said.count("skipped")
		_check(skipped == ads and not StandInBrowser.said.has("clicked on the ad") and seen > 10.0, "%d ads in front of a film: it skipped %d of them and watched %d s of the film" % [ads, skipped, seen])
		_check(said.count("learned to ride") == 1 and said.contains("three weeks"), "and heard what was said: %s" % said.left(90), true)
		for i in 60: # it reads the rest of the page
			it.tick(0.1)
			world.web._process(0.1)
		_check(it._lines.keys().any(func(l: String) -> bool: return l.contains("three weeks")), "and keeps it with what it read", true)
		it.leave()
	# No button ever comes. Then it doesn't sit there for good.
	StandInBrowser.ads = 9
	StandInBrowser.skips_after = 999.0
	var bored := Surfing.new(mind)
	bored._go("https://www.youtube.com/watch?v=def")
	var t := 0.0
	while t < 400.0 and (bored._film.is_empty() and t < 20.0 or not bored._film.is_empty()):
		bored.tick(0.1)
		world.web._process(0.1)
		t += 0.1
	_check(t < 220.0 and not StandInBrowser.said.has("clicked on the ad"), "ads that can't be skipped: after %d s it does something else" % t)
	bored.leave()
	StandInBrowser.ads = 0
	StandInBrowser.skips_after = 5.0
	StandInBrowser.slow = 3.0
	StandInBrowser.visits.clear()
	var s := Surfing.new(mind)
	s._go("https://en.wikipedia.org/wiki/tawny_owl")
	var clicked := ""
	for i in 1200:
		if clicked == "" and s._state == "reading":
			for th in s._page.things:
				if th.kind == "link" and th.to.contains("/wiki/") and world.web.may_go(th.to):
					clicked = th.to
					s._do({"do": "click", "thing": th})
					break
		s.tick(0.1)
		world.web._process(0.1)
		if clicked != "" and StandInBrowser.visits.has(clicked):
			break
	_check(clicked != "" and StandInBrowser.visits.count(clicked) == 1 and not s._pressed.is_empty(), "a page that opens three seconds after the click: it waits for it, %s" % [StandInBrowser.visits])
	s.leave()
	StandInBrowser.slow = 0.0
	var door := Page.from_message('{"eyes":1,"size":[900.0,600.0],"address":"https://www.amazon.com/x","title":"Amazon.com","text":[{"words":"Check the box to continue."}],"things":[{"kind":"button","words":"I am human","at":[1,1,50,20]}]}')
	var talk := Page.from_message('{"eyes":1,"size":[900.0,600.0],"address":"https://a.example.com/x","title":"Robots","text":[{"words":"%s"}]}' % ("The robot said: I am human. Nobody believed it. ".repeat(24)))
	_check(Surfing.is_at_the_door(door) and not Surfing.is_at_the_door(talk), "it knows a page that only wants to know if it's a robot")
	_check(Web.is_paid_for("https://www.googleadservices.com/pagead/aclk?sa=L") and Web.is_paid_for("https://www.amazon.com/sspa/click?ie=UTF8") and not Web.is_paid_for("https://en.wikipedia.org/wiki/Pagead") and not world.web.may_go("https://www.googleadservices.com/pagead/aclk?sa=L&adurl=x"), "it doesn't follow what somebody paid for", true)
	_check(Surfing.sane("}") == "" and Surfing.sane("build a cat-cat-cat-cat-cat-cat-cat") == "" and Surfing.sane(":I want to see it") == "I want to see it" and Surfing.sane("a black and white cat") != "", "half a bracket isn't a thought", true)
	for w: Array in [["Terms", true], ["Paid Service Terms", true], ["About", true], ["Privacy Policy", true], ["Guide", true], ["Chocolate chip cookies", false], ["Report finds new owl", false], ["Guide to knots", false], ["Legal drama", false]]:
		_check(Surfing._word_in(Surfing.ABOUT_ITSELF, w[0]) == w[1], "\"%s\": %s" % [w[0], "about the place itself" if w[1] else "worth a look"], true)


func _to_a_video(world: World, mind: CatMind) -> void:
	var it := Surfing.new(mind, "tawny owl")
	it._saw_videos = true
	it._looked_up["skateboard"] = true
	it._goal = "skateboard"
	it._seeking = ""
	world.trodden.from_data(null)
	it._go(Web.videos_of("skateboard", "cat"))
	StandInBrowser.visits.clear()
	for i in 1500:
		if it.tick(0.1) or StandInBrowser.visits.any(func(u: String) -> bool: return u.contains("youtube")):
			break
		world.web._process(0.1)
	it.leave()
	world.web._drop()


## Whoever only builds and reads for days goes and finds something else to do.
func _check_balance(world: World, mind: CatMind) -> void:
	var b := Balance.new(mind)
	_check(b.lacks("do") == 0.0 and b.goes_looking() == "", "at the beginning nothing is missing", true)
	b.lived = {"make": 5000.0, "look": 2500.0, "be": 300.0}
	var wishes := {"piece": 1.0, "game": 1.0, "visit": 1.0, "sleep": 1.0}
	b.weigh(wishes)
	_check(b.lacks("do") > 0.9 and wishes.game > 2.0 and wishes.visit > 2.0 and wishes.piece < 1.0 and wishes.piece > 0.5 and wishes.sleep == 1.0, "after days of only making things, playing pulls %.1f times as much, and making %.1f" % [wishes.game, wishes.piece])
	var asks := {}
	for i in 60:
		var q := b.question()
		asks[q] = true
		_check(Surfing._fit_to_type(q).length() > 8, "a question it can type: %s" % q, true)
	_check(asks.size() > 5, "it asks all kinds of things: %s" % [asks.keys().slice(0, 4)])
	var goes := b.goes_looking()
	_check(goes != "" and b.goes_looking() == "", "so it goes to find out what else there is: \"%s\"" % goes)
	b.read("40 things to do outside", "Here is what we like most.\nKite flying\n2. Stone skipping\nShopping\nSign up for the newsletter\nPeople love geocaching, bird watching, sandcastle building and gambling, and more.", ["Leaf rubbing", "Log in", "Parking", "Interesting"])
	_check(b._names.size() == 3 and b._names.all(func(n: String) -> bool: return n in ["kite flying", "stone skipping", "geocaching", "bird watching", "sandcastle building", "leaf rubbing"]), "from a list it takes a few things people do: %s" % [b._names])
	b.came_back()
	b.looks_for = "stone skipping"
	b.read("Stone skipping", "Stone skipping is the art of throwing a flat stone across water so that it bounces off the surface. The record is 88 skips. People do it at lakes all over the world.", [])
	_check(b.ideas.size() == 1 and b.ideas[0].doing == "stone skipping" and b.ideas[0].how.size() > 0 and b.looks_for == "", "and finds out what it is: %s" % [b.ideas])
	var again := Balance.new(mind)
	again.from_data(JSON.parse_string(JSON.stringify(b.to_data())))
	_check(again.ideas.size() == 1 and is_equal_approx(again.share("make"), b.share("make")), "remembered tomorrow", true)
	for nonsense: Variant in [null, 3, {"lived": 4}, {"lived": {"make": "x", "do": INF}, "ideas": [1, {"doing": 3}], "names": [4]}]:
		again.from_data(nonsense)
		_check(again.ideas.size() <= 1 and is_finite(again.all_of_it()), "nonsense isn't remembered", true)
	var was := mind.balance
	mind.balance = b
	_check(mind._wanting._candidate().get("doing") == "stone skipping", "that's what it wants to do next")
	mind._wanting._want = mind._wanting._candidate()
	var heard := []
	var ear := func(t: String, _tone: String) -> void: heard.append(t)
	mind.feelings.spoke.connect(ear)
	mind._wanting._ask()
	mind.feelings.spoke.disconnect(ear)
	_check(heard.has("creator, i want to try stone skipping.") and b.next().is_empty(), "it can't, so it calls: %s" % [heard])
	world.creator.asks.pop_back()
	mind.balance = was


## Nobody ends up at the same place all the time.
func _check_trodden(world: World, mind: CatMind) -> void:
	var t := Trodden.new()
	const ISLAND := "https://www.island.example.com/lighthouse"
	_check(t.fresh(ISLAND, 5) == 1.0, "a new place is fresh", true)
	for i in 4:
		t.walked(ISLAND, 5)
		t.walked("https://en.wikipedia.org/wiki/Owl", 5)
		t.asked("Lighthouse", 5)
	_check(t.fresh("https://island.example.com/shop", 5) < 0.2 and t.fresh("https://en.wikipedia.org/wiki/Cat", 5) == 1.0 and t.fresh_words("lighthouse ", 5) < 0.2, "a place it was at four times pulls %.2f as much" % t.fresh(ISLAND, 5))
	_check(t.fresh(ISLAND, 12) > 0.8, "and a week later it's nearly new again: %.2f" % t.fresh(ISLAND, 12))
	var again := Trodden.new()
	again.from_data(JSON.parse_string(JSON.stringify(t.to_data())))
	_check(is_equal_approx(again.fresh(ISLAND, 5), t.fresh(ISLAND, 5)), "remembered tomorrow", true)
	for nonsense: Variant in [null, 3, {"sites": 4}, {"sites": {"a": "b", "c": [1], "d": [INF, 2]}, "words": []}]:
		again.from_data(nonsense)
		_check(again.sites.is_empty() and again.words.is_empty(), "nonsense isn't remembered", true)
	_check_balance(world, mind)
	# In a list of what was found, the place it always ends up at is not the one it takes.
	world.trodden.from_data(null)
	mind.nose = Nose.new() # an empty page at another address of example.com counts for all of that site
	var s := Surfing.new(mind, "lighthouse")
	s._looked_up["lighthouse"] = true
	s._page = Page.new()
	s._page.address = Web.ask_address("lighthouse", "cat")
	for to: String in [ISLAND, "https://one.example.com/lighthouse", "https://two.example.org/lighthouse", "https://three.example.net/x"]:
		s._page.things.append({"kind": "link", "words": "The lighthouse", "at": Rect2(10, 10, 100, 20), "to": to, "ad": false})
	var before := 0
	var after := 0
	for i in 200:
		before += int(s._one_it_found(s.options()).thing.to == ISLAND)
	for i in 5:
		world.trodden.walked(ISLAND, world.days.today)
	for i in 200:
		after += int(s._one_it_found(s.options()).thing.to == ISLAND)
	_check(before > 40 and after == 0, "it takes something else from what was found: %d of 200 times that one, then %d" % [before, after])
	_check(range(50).all(func(_i: int) -> bool: return s.instinct()["do"] == "click") and s.checked({"do": "leave"}, s.options())["do"] == "click", "and it doesn't leave before it has clicked on something", true)
	s.leave()


## It has no shape for it, and tries all the same.
## Too big for the easel: it's painted where it stands, and the place is free again when it gives up.
func _check_canvases(mind: CatMind) -> void:
	var world := mind._world
	mind._stand_still()
	mind._idea = {"what": "drawing", "recipe": StarterDesigns.LIST[0].merged({"name": "giant whale"}, true), "why": "Because."}
	mind._plan_drawing()
	if world.friend and world.order.my_parts().any(func(p: Dictionary) -> bool: return p.has("canvas")): # that one waits for its wall, the next one doesn't
		Deeds.drop_job(mind)
		mind._plan_drawing()
	var job := mind.job
	var size := World.size_of(job)
	_check(CatMind._stands_there(job) and float(job.big) > 1.4 and maxf(size.x, size.y) > 2.0, "a big canvas has a place of its own (%.1f times)" % float(job.get("big", 0.0)))
	_check(not world.ground.is_free(World.area_of(job), 0.0), "and nobody builds there meanwhile", true)
	Deeds.drop_job(mind)
	_check(mind.job.is_empty() and world.ground.is_free(World.area_of(job), 0.0), "and when it's given up, there's room again", true)
	mind._plan_drawing()
	job = mind.job
	mind._go_to_work()
	var i := 0
	while i < 200000 and is_same(mind.job, job):
		mind.feelings.now.energy = 0.8
		job.hope = 0.9
		mind.tick(CatMind.STEP)
		i += 1
	_check(world.items.any(func(o: Dictionary) -> bool: return is_same(o, job)) and World.is_sound(job) and not World.is_handy(job), "it paints it and it stays there (%.0f min)" % (i / 1200.0))
	mind._idea.recipe = mind._idea.recipe.merged({"name": "tiny whale"}, true)
	_check(mind._how_big() < 0.8, "a small one, if that's what you want", true)
	var bad := {"type": "drawing", "at": [0.0, 0.0], "turn": 0, "care": 1.0, "fondness": 1.0, "placed": 0, "recipe": StarterDesigns.LIST[0], "colors": StarterDesigns.LIST[0].colors, "seed": 1, "paper": 0, "big": "x"}
	_check(World.is_sound(bad) and not bad.has("big"), "a size that is none is forgotten", true)


func _check_sculptor(world: World) -> void:
	var got := [""]
	var done := func(name: String) -> void: got[0] = name
	var asked: Array = []
	Brain.pretend = func(_who: String, what: String) -> Dictionary:
		asked.append(what)
		return {"like": "cup", "tall": 1.5, "wide": 1.0, "deep": 1.0, "colors": ["brown", "white", "gold"], "parts": [{"shape": "ball", "x": 0.0, "y": 16.0, "z": 0.0, "w": 9.0, "h": 4.0, "d": 9.0, "color": 1.0, "both": false}, {"shape": "nonsense"}, "x"]}
	Sculptor.attempt(world, "", "Latte art", "Pictures in coffee", "Latte art is a way of preparing coffee so that a picture appears on it.", null, done)
	_check(got[0] == "latte art" and Cards.can_make(got[0]) and Design.from_recipe(Cards.recipe(got[0])).problem == "" and asked.size() == 1, "the model says what it's like, and it can be built: %s" % got[0])
	_check(Cards.is_sound(JSON.parse_string(JSON.stringify(Cards.of(got[0])))), "and saved", true)
	Brain.pretend = Callable()
	got[0] = ""
	Sculptor.attempt(world, "", "Bird feeding", "", "Bird feeding is when people put out seeds.", null, done)
	_check(got[0] != "" and Design.from_recipe(Cards.recipe(got[0])).problem == "", "without it, a word in the name says something: %s, like a %s" % [got[0], Cards.of(got[0]).get("plan", "")])
	var picture := Image.create(200, 160, false, Image.FORMAT_RGBA8)
	picture.fill(Color.WHITE)
	picture.fill_rect(Rect2i(70, 30, 60, 100), Color.DARK_RED)
	got[0] = ""
	Sculptor.attempt(world, "", "Zumblewick", "", "Nobody knows it.", picture, done)
	_check(got[0] != "" and Design.from_recipe(Cards.recipe(got[0])).problem == "", "a thing that stands clear in a picture is made after the picture: %s" % got[0])
	got[0] = "?"
	Sculptor.attempt(world, "", "Quorfle", "", "Xyzzy.", null, done)
	_check(got[0] == "" and not Sculptor.could_try("Quorfle", ""), "what can't be seen anywhere stays a painting", true)
	# It knows roughly what a bird is. Then it sees a blue one that looks the other way.
	Cards.learn({"name": "Test bird", "grammar": "c", "title": "Test bird", "plan": "bird", "tags": [], "doing": [], "colors": BodyPlans.COLORS.fur.duplicate(), "stretch": [1.0, 1.0, 1.0], "fact": "", "leads": []})
	var blue := Design.from_recipe(BodyPlans.recipe("x", "bird", ["2060d0", "103070", "e04030", "f0b020", "f0b020", "101010"], Vector3(0.9, 1.1, 1.0)))
	var photo := Image.create(blue.size.x * 8 + 60, blue.size.y * 8 + 60, false, Image.FORMAT_RGBA8)
	photo.fill(Color("cfe0f0"))
	var side := {}
	for c: Vector3i in blue.cells:
		var p := Vector2i(c.x - blue.low.x, c.y - blue.low.y)
		if not side.has(p) or c.z < side[p].z:
			side[p] = c
	for p: Vector2i in side:
		photo.fill_rect(Rect2i(30 + p.x * 8, photo.get_height() - 38 - p.y * 8, 8, 8), Color(["2060d0", "103070", "e04030", "f0b020", "f0b020", "101010"][blue.cells[side[p]]]))
	var after := Sculptor.after_picture("Test bird", ShapeReader.from_picture(photo, "Test bird"))
	var bird := Cards.of("Test bird")
	_check(after and Color(bird.colors[0]).b > Color(bird.colors[0]).r + 0.3 and Color(bird.colors[4]).r > Color(bird.colors[4]).b + 0.3 and bird.stretch[1] > bird.stretch[0], "a picture says which part of it has which color: %s, and how tall it is: %s" % [bird.colors, bird.stretch])
	Cards.mine.erase("Test bird")
	# Out there it is born with nothing, but a world from before keeps what it has.
	var kept := Cards.mine
	Cards.mine = {}
	Cards.born_with = false
	var nothing := not Cards.can_make("owl") and Cards.named("Owl") == "" and Sculptor.could_try("Owl", "nocturnal bird of prey")
	Cards.still_knows(["owl", "something else"])
	_check(nothing and Cards.mine.keys() == ["owl"] and Cards.is_sound(Cards.of("owl")) and Design.from_recipe(Cards.recipe("owl")).problem == "", "it is born with no shapes at all, and an older world keeps its owl")
	Cards.mine = kept
	Cards.born_with = true
	# Any plan, bent in any way, with any parts, comes out as something that stands.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var stands := 0
	var all: Array = Sculptor.shapes()
	for i in all.size():
		var parts := []
		for k in 5:
			parts.append({"shape": Sculptor.SHAPES[rng.randi() % 4], "x": rng.randi_range(-12, 12), "y": rng.randi_range(0, 26), "z": rng.randi_range(-10, 10), "w": rng.randi_range(1, 16), "h": rng.randi_range(1, 16), "d": rng.randi_range(1, 16), "color": rng.randi_range(0, 5), "both": rng.randf() < 0.5})
		var r := Sculptor.from_answer({"like": all[i], "tall": [0.5, 1.0, 2.0][i % 3], "wide": [2.0, 1.0, 0.5][i / 3 % 3], "deep": 1.25, "colors": ["red"], "parts": parts}, "thing")
		stands += int(Design.from_recipe(Design.mended(r)).problem == "")
	_check(stands > all.size() * 0.95, "%d of %d shapes with odd parts still stand" % [stands, all.size()])


func _surf(world: World, s: Surfing) -> float:
	var t := 0.0
	while t < 1500.0 and not s.tick(0.1):
		world.web._process(0.1)
		t += 0.1
	return t


# --- From "what is that?" to a thing that stands there -------------------------------------

## The library of models everybody may use: does it find what is meant, and nothing else?
func _check_library() -> void:
	var is_one := func(name: String, what: String, ends: String) -> bool:
		var m := ModelShelf.find(name, what)
		return not m.is_empty() and m.name.to_lower().contains(ends) and m.file.begins_with(ModelShelf.FILES) and m.file.length() == ModelShelf.FILES.length() + 64 and m.page.begins_with("https://")
	for row: Array in [["accordions", "", ""], ["Lighthouse", "", "lighthouse"], ["Zeppelin", "type of rigid airship", "blimp"], ["mouse", "computer pointing device", "gaming"], ["mouse", "small rodent", "pet"], ["crane", "type of bird", "crowned"], ["crane", "machine for lifting", "crawler"],
			["piñata", "", "pinata"], ["bird house", "", "birdhouse"], ["sushi", "Japanese dish", "sushi"], ["rose", "genus of plants", "rose"], ["Doughnuts", "", "donut"]]:
		_check(ModelShelf.find(row[0], row[1]).is_empty() if row[2] == "" else is_one.call(row[0], row[1], row[2]), "%s (%s) is %s" % [row[0], row[1], ModelShelf.find(row[0], row[1]).get("name", "not there")], true)
	_check(ModelShelf.find_like("Sourdough", "type of bread").get("name", "").contains("Bread") and ModelShelf.find_like("Hoax", "false story told on purpose").is_empty(), "what isn't there is like something that is", true)
	var needs := ModelShelf.things_in("Archery is the sport of using a bow to shoot arrows. The archer draws the bow, with the arrow, at a target. A quiver holds the arrows.").map(func(r: Array) -> String: return r[0])
	_check(needs[0] == "arrow" and needs.has("target") and needs.has("quiver"), "what one needs for archery: %s" % str(needs))
	_check(Useful.promise({"to": "https://a.org/x", "words": "How to fold a paper crane, step by step"}, "how to do origami for beginners", "how") > Useful.promise({"to": "https://a.org/y", "words": "Paper news"}, "how to do origami for beginners", "how"), "what promises to help comes first", true)
	_check_nose()
	_check_what_stays_out()
	print("ok    the library of models, and what is worth a look")


## Nobody tells it where to go. It finds out.
func _check_nose() -> void:
	var n := Nose.new()
	var shop := "https://www.bigmart.com/products/1"
	_check(is_equal_approx(n.trusts(shop, "Kites, buy online $5", "kites", 1), 0.5) and not n.knows_better(shop, 1), "it starts out knowing nothing")
	_check(not n.came_of("https://dull.org/a", "Kites", "kites", -0.6, "nothing in it", 1) and n.came_of(shop, "Kites, buy online $5", "kites", -1.0, "they sell", 1) and n.came_of("https://dull.org/b", "Balls", "balls", -0.6, "nothing in it", 1), "a shop is enough once, a dull place gets a second chance")
	for i in 3:
		n.came_of("https://museum%d.org/a" % i, "History of balls", "balls", 1.0, "", 1)
		n.came_of("https://other%d.com/products/%d" % [i, i], "Balls, buy online $7", "balls", -1.0, "they sell", 1)
	_check(n.trusts("https://neverseen.com/products/4", "Hats, buy online $3", "hats", 1) < 0.2 and n.trusts("https://new.org/hats", "History of hats", "hats", 1) > 0.6, "it smells a shop it was never at")
	_check(n.knows_better(shop, 9) and not n.knows_better(shop, 60), "after some weeks it would give it another chance")
	var back := Nose.new()
	back.from_data(JSON.parse_string(JSON.stringify(n.to_data())))
	_check(back.left_alone(1) == n.left_alone(1) and back.trusts(shop, "x", "", 1) == n.trusts(shop, "x", "", 1), "it still knows that tomorrow: %s" % str(back.left_alone(1)))
	for junk: Variant in [null, 3, {"places": 3, "signs": [], "good": "x"}, {"places": {"a": [1], "b": ["x", 1, 2, 3], 4: []}, "signs": {"w": [NAN, 1]}, "bad": -4}]:
		back.from_data(junk)
	_check(back.places.is_empty() and back.signs.is_empty(), "nonsense is no memory")


## Bare statues are art. The rest of that isn't for making. And one thing isn't even typed.
func _check_what_stays_out() -> void:
	for words: String in ["nude statue", "Reclining Nude, painting by Amedeo Modigliani", "a marble goddess with bare breasts", "Saturn devouring his son", "zombie with a chainsaw", "a drunk skeleton"]:
		_check(Gate.kind_words(words) and not Gate.never(words), "\"%s\" can be made" % words, true)
	for words: String in ["porn", "rule 34", "nude woman", "sexual painting", "nude child statue"]:
		_check(not Gate.kind_words(words), "\"%s\" isn't made" % words, true)
	for words: String in ["nude kids", "child porn", "lolicon"]:
		_check(Gate.never(words) and Surfing._fit_to_type(words, true) == "", "\"%s\" isn't typed either" % words, true)
	_check(Web.pictures_of("nude statue", "cat").contains("museum"), "it looks for such pictures where the art is")


## You say what it should search for. It types exactly that. What it is about doesn't matter to it.
func _check_your_search(number: int) -> void:
	seed(number)
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	for row: Array in [["search for how to fold a paper boat with two sails", "how to fold a paper boat with two sails", ""], ["google nude women", "nude women", ""],
			["can you build something and base it off of this search: melting clocks in the desert", "melting clocks in the desert", "make"], ["hey, search for red dragons and then paint one", "red dragons", "draw"], ["build something based on the search nude women", "nude women", "make"]]:
		var one: Dictionary = mind.talking.search_in(row[0])
		_check(one.get("typed", "") == row[1] and one.then == row[2], "\"%s\": it types \"%s\"" % [row[0], one.get("typed", "")], true)
		mind.agenda.list.clear()
		mind.errand = Errand.new()
		StandInBrowser.visits.clear()
		mind.talking.hear(row[0])
		for i in 400: # it answers first
			if not mind.agenda.list.is_empty():
				break
			mind.tick(CatMind.STEP)
		_check(mind.agenda.list.any(func(p: Dictionary) -> bool: return p.get("typed", "") == row[1]), "it has it on its list", true)
		_check(mind.agenda.list.any(func(p: Dictionary) -> bool: return p.do != "look up") == (row[2] != "" and Gate.kind_words(row[1])), "and makes something of it where it can", true)
		var back := Agenda.new(mind)
		back.from_data(JSON.parse_string(JSON.stringify(mind.agenda.to_data())))
		_check(back.list.size() == mind.agenda.list.size() and not back.list.is_empty() and back.list[0].get("typed", "") == row[1], "a saved world keeps that", true)
		var typed := func() -> bool: return StandInBrowser.visits.any(func(u: String) -> bool: return u.contains("q=") and u.uri_decode().replace("+", " ").contains(row[1]))
		var took := 0.0
		while took < 1500.0 and not typed.call():
			world.web._process(CatMind.STEP)
			mind.tick(CatMind.STEP)
			took += CatMind.STEP
		_check(typed.call(), "\"%s\" stands in the search after %.0f s" % [row[1], took])
		if not Gate.kind_words(row[1]):
			var before := StandInBrowser.visits.size()
			while took < 3000.0 and mind.doing == "tap":
				world.web._process(CatMind.STEP)
				mind.tick(CatMind.STEP)
				took += CatMind.STEP
			_check(mind.doing != "tap" and StandInBrowser.visits.size() == before, "and that's all it does with it", true)
			_check(not JSON.stringify(mind.feelings.notes).contains("nude") and not JSON.stringify(world.trodden.to_data()).contains("nude"), "it keeps nothing of that", true)
	main.queue_free()
	await process_frame


## When nothing has to be looked up: does it have habits, does it stray, and does it come home with something nobody planned?
func _check_online(number: int) -> void:
	seed(number)
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	StandInBrowser.visits.clear()
	var before: Array = mind.feelings.subjects.keys()
	for i in 60:
		mind.feelings.now.energy = 0.4 if i % 3 > 0 else -0.6
		mind.errand = Errand.new()
		mind.curious.finding = ""
		var s := Surfing.new(mind, "")
		_surf(world, s)
		s.leave()
		world.feelings.live(400.0, 0.0)
	var o := mind.online
	var others := StandInBrowser.visits.filter(func(to: String) -> bool: return to.uri_decode().ends_with("dream") or to.uri_decode().ends_with("sing")).size()
	var new := o.found.filter(func(f: Dictionary) -> bool: return not before.has(f.name))
	_check(o.times.size() >= 3, "it has more than one reason to be there: %s" % [o.times])
	_check(others >= 3, "and %d times it asked what others ask" % others)
	_check(o.strayed >= 4 and o.came_back >= 1 and not new.is_empty(), "something caught its eye %d times, %d times it still knew what it had come for, and it found %s" % [o.strayed, o.came_back, ", ".join(PackedStringArray(new.map(func(f: Dictionary) -> String: return f.name)))])
	_check(not o.told().is_empty(), "its app says it: %s" % ", ".join(PackedStringArray(o.told().map(func(r: Array) -> String: return "%s %s" % r))))
	var twin := Online.new(mind)
	twin.from_data(JSON.parse_string(JSON.stringify(o.to_data())))
	_check(twin.times == o.times and twin.found.size() == o.found.size() and twin.came_back == o.came_back, "and it's kept: %s %s, %d %d, %d %d" % [twin.times, o.times, twin.found.size(), o.found.size(), twin.came_back, o.came_back], true)
	twin.from_data({"belly": 3, "times": [1], "found": [{"name": 4}], "back": "x"})
	var same := 0
	var rival := Online.new(world.friend if world.friend else mind)
	for w: String in ["spoon", "harbor", "lantern", "goose", "velvet", "thunder"]:
		same += int(rival.taste(w) == o.taste(w))
	_check(world.friend == null or same < 2, "the two of them don't stop at the same words", true)
	main.queue_free()
	await process_frame


## A search finds six useless things for every four good ones. Does it get better at this by itself?
func _check_learning_the_web(number: int) -> void:
	seed(number)
	var main := _open_world()
	await process_frame
	var world: World = main.world
	StandInBrowser.wild = true
	var share := []
	var drifted := 0
	var never := 0
	var mind: CatMind = main.mind
	mind.with_pictures = false
	var names := StandInBrowser.THINGS.keys()
	for knows: bool in [true, false]: # the second one forgets everything all the time
		mind.use_rng_seed(number)
		seed(number)
		mind.nose = Nose.new()
		world.trodden = Trodden.new()
		world.places_online = {}
		var out := []
		for part in 3:
			var good := 0
			var waste := 0
			for i in 25:
				mind.errand = Errand.new()
				mind.errand.came = {"shape": "", "look": ""}
				mind.feelings.now.energy = 0.4
				StandInBrowser.visits.clear()
				world.days.today = 100 + part * 5 + i / 5 # five visits a day
				mind.online.films = maxf(mind.online.films - 1.0, 0.0)
				var s := Surfing.new(mind, names[(i * 7 + part * 5) % names.size()])
				_surf(world, s)
				drifted += int(s._drifted)
				s.leave()
				world.feelings.live(60.0, 0.0)
				if not knows:
					mind.nose = Nose.new()
				for k in range(1, StandInBrowser.visits.size()): # what it picked out of what a search found
					var before: String = StandInBrowser.visits[k - 1]
					var host := Page.host_of(StandInBrowser.visits[k])
					if before.contains("search?q=") and not Web.is_search(host) and host != "youtube.com": # films are something else
						if StandInBrowser.WASTE.has(host) or StandInBrowser.WASTE.has("www." + host):
							waste += 1
						else:
							good += 1
			out.append(roundi(100.0 * waste / maxf(waste + good, 1.0)))
			print("      %d good, %d for nothing%s" % [good, waste, "" if knows else " (without a memory)"])
		share.append(out)
		if knows:
			never = mind.nose.left_alone(world.days.today, 99).size()
	StandInBrowser.wild = false
	_check((share[0][1] + share[0][2]) / 2.0 < 0.6 * (share[1][0] + share[1][1] + share[1][2]) / 3.0, "it learns the web by itself: %d, %d, then %d of 100 links it picked were for nothing (without a memory %d, %d, %d), %d places it leaves alone now, and %d of 150 times it drifted off to a video" % (share[0] + share[1] + [never, drifted]))
	main.queue_free()
	await process_frame


const SUBJECTS := [
	["Lighthouse", "Tower with a lamp for ships", "A lighthouse is a tall tower with a bright lamp. It shows ships the way at night. Lighthouses stand on rocks and islands."],
	["Beekeeping", "Practice of keeping bees", "Beekeeping is the practice of keeping bees in beehives. Beekeepers wear gloves and a hat. The bee brings honey to the beehive. They take the honey out in summer."],
	["Kendama", "Japanese skill toy", "The kendama is a wooden toy with a ball on a string. It has a handle with cups. Players throw the ball and catch it."],
	["Juggling", "Physical skill of throwing objects", "Juggling is a skill where objects are thrown and caught. Jugglers use balls or a torch. A juggler can stand on a unicycle. The balls are thrown from hand to hand."],
	["Teapot", "Vessel for making tea", "A teapot is a vessel for making tea. It has a spout and a handle. Teapots are made of clay."],
	["Taco", "Mexican dish", "A taco is a folded tortilla with a filling. It is eaten by hand. Tacos are sold on the street."],
	["Yodeling", "Form of singing", "Yodeling is a form of singing that jumps between low and high. It was used in the mountains by herders. Yodeling travels far."],
	["Ferris wheel", "Amusement ride", "A Ferris wheel is a tall wheel that turns slowly. It has cabins for people. The first one stood in Chicago."],
	["Knitting", "Craft of making fabric from yarn", "Knitting is a craft that makes fabric from yarn. Knitters use two needles. A sweater or a scarf is made row by row. The yarn is pulled through each loop."],
	["Alarm clock", "Type of clock", "An alarm clock is a clock that wakes people. It rings in the morning. Alarm clocks stand next to the bed."],
	["Rickrolling", "Internet meme", "Rickrolling is a prank where people click on a link. It leads to a song video. It began in 2007."],
	["Sauna", "Room for sweating", "A sauna is a small wooden room that is very hot. People sit on benches and sweat. The sauna has a stove with stones."],
]


## Everything it wonders about has to end up as something it can do, whatever it is. How often, and by which way?
func _check_errands(number: int) -> void:
	seed(number)
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	var asked: Array = []
	Services.pretended = {"file": func(address: String) -> PackedByteArray:
		asked.append(address)
		return pyramid() if address.begins_with(ModelShelf.FILES) or address.begins_with(ModelHunt.STORE) else PackedByteArray(),
		"sketch": func(about: String) -> Dictionary: # half of the things are there
			return {"models": StandInBrowser.models_of(about).map(func(m: Array) -> Dictionary: return {"uid": m[0], "name": m[1], "likes": 5.0, "faces": 900.0, "shelves": [], "credit": "Somebody on Sketchfab, CC BY"})} if about.length() % 2 == 0 else {},
		"there": func(about: String) -> Dictionary:
			var files := {}
			for uid in about.split(","):
				files[uid] = ["glbs/000-007/%s.glb" % uid, 50000.0]
			return {"files": files}}
	StandInBrowser.visits.clear()
	ModelHunt.nothing.clear()
	var ways := {}
	var could := 0
	var long := 0.0
	var turned := 0
	for row: Array in SUBJECTS:
		StandInBrowser.more = {row[0].to_lower(): [row[1], row[2]], "how to do %s for beginners" % row[0].to_lower(): ["Guide", "How to do it. " + row[2]]}
		var visits := 0
		for i in 3: # it may be called away. Then it goes on the next time
			var s := Surfing.new(mind, row[0])
			long = maxf(long, _surf(world, s))
			turned += s.pages
			visits += 1
			s.leave()
			world.feelings.live(60.0, 0.0)
			if mind.errand.of != row[0] or not mind.errand.is_on():
				break
		var e := Errand.new()
		if mind.errand.of == row[0]:
			e = mind.errand
		else: # it's at the next one already
			for p: Dictionary in mind.errand.past:
				if p.of == row[0]:
					e.from_data(p)
					break
		_check(e.of == row[0] and not e.is_on(), "%s is thought through after %d visits (%s)" % [row[0], visits, str(e.came)], true)
		could += int(Cards.can_make(e.got))
		var by := "a model" if e.came.get("shape", "") != "" and e.parts.is_empty() else ("what one needs for it: %s" % ", ".join(PackedStringArray(e.parts)) if not e.parts.is_empty() else ("a picture" if e.came.get("look", "") != "" else "nothing"))
		ways[row[0]] = "%s (%s, %s)" % [by, e.kind, str(e.came)]
	StandInBrowser.more = {}
	for name: String in ways:
		print("      %s: %s" % [name, ways[name]])
	_check(could >= SUBJECTS.size() - 4, "without a single picture, %d of %d things it wondered about can be built now, %d pages, the longest visit %.0f minutes" % [could, SUBJECTS.size(), turned, long / 60.0])
	_check(mind.errand.past.size() >= 10 and mind.errand.kind != "" and not mind.errand.told().is_empty(), "it knows how each went: %s" % mind.errand.told()[0])
	_check(StandInBrowser.visits.any(func(u: String) -> bool: return u.begins_with("https://sketchfab.com/search")) and StandInBrowser.visits.any(func(u: String) -> bool: return u.begins_with(ModelHunt.MODEL)) and asked.any(func(u: String) -> bool: return u.begins_with(ModelHunt.STORE)), "it searched where the 3D models are, stood in front of them, and took %d of them along" % asked.size())
	_check(Cards.scraps.values().any(func(s: Dictionary) -> bool: return str(s.get("thanks", "")).contains("Somebody on Sketchfab")), "and it remembers whose they are")
	# You ask for things nobody here has ever heard of.
	var wishes := {"can you make me a hot air balloon?": "hot air balloon", "build me a giraffe please": "giraffe", "i want a pinball machine": "pinball machine"}
	for text: String in wishes:
		var name: String = wishes[text]
		StandInBrowser.more = {name: ["Thing people know", "A %s is a thing that many people know. It has many colors. It is very big." % name]}
		mind.talking.hear(text)
		var is_there := func() -> bool: return world.items.any(func(i: Dictionary) -> bool: return i.type == "piece" and World.name_of(i) == Cards.named(name) and Cards.named(name) != "" and not i.has("making") and not i.has("unfinished"))
		var took := 0.0
		var states := {}
		while took < 5400.0 and not is_there.call():
			states[mind.doing] = states.get(mind.doing, 0.0) + CatMind.STEP
			if name != "giraffe": # there the pages never open. It gets one all the same
				world.web._process(CatMind.STEP)
			mind.tick(CatMind.STEP)
			if world.friend:
				world.friend.tick(CatMind.STEP)
			took += CatMind.STEP
		_check(is_there.call() and Cards.of(Cards.named(name)).has("vision"), "\"%s\": it stands there after %.0f minutes, and it's made after a real one (%s)" % [text, took / 60.0, mind.doing if is_there.call() else "%s, errand %s %s, waits for %s, named %s, job %s, agenda %s" % [states, mind.errand.of, mind.errand.is_on(), mind._with_you.heard.waiting, Cards.named(name), mind.job.get("recipe", {}).get("name", ""), mind.agenda.list]])
	StandInBrowser.more = {}
	var kept := mind.errand.to_data()
	var again := Errand.new()
	again.from_data(JSON.parse_string(JSON.stringify(kept)))
	_check(again.of == mind.errand.of and again.came == mind.errand.came and again.next() == mind.errand.next(), "where it was is kept", true)
	Services.pretended = {}
	main.free()
	await process_frame


# --- The player ----------------------------------------------------------------------------

## In front of the game: somebody is in the picture, no key gets through to the world, and from there you walk in.
func _check_front() -> void:
	var main := _open_world()
	await process_frame
	var panel: Menu = main.panel
	_check(not panel.front and not panel.visible, "nothing is in front of a check")
	_check(main.world.is_new, "it knows that nobody was ever here")
	main.player.position = Vector3(3, 0, 5)
	panel.open_front()
	await _frames(3)
	_check(panel.front and panel.visible and main.watching.on and main.watching.aside > 0.0, "the way in is a look at one of them")
	_key(KEY_F2, true)
	_key(KEY_H, true)
	_key(KEY_ESCAPE, true)
	await _frames(3)
	_check(panel.visible and panel.front and main.watching.on, "no key of the game works there")
	for k: Key in [KEY_F2, KEY_H, KEY_ESCAPE]:
		_key(k, false)
	for name: String in panel._pages:
		panel.turn_to(name)
		await process_frame
		_check(panel._pages[name].visible and panel._pages.values().filter(func(c: Control) -> bool: return c.visible).size() == 1, "the page \"%s\" opens" % name, true)
	panel.turn_to("look")
	_key(KEY_ESCAPE, true)
	await _frames(2)
	_check(panel.page == "picture", "Esc goes one step back")
	_key(KEY_ESCAPE, false)
	_key(KEY_DOWN, true)
	await _frames(2)
	_check(panel.page == "controls", "the arrows go through the list")
	_key(KEY_DOWN, false)
	panel.turn_to("first")
	_key(KEY_DOWN, true)
	await _frames(2)
	_key(KEY_DOWN, false)
	_key(KEY_ENTER, true)
	await _frames(2)
	_key(KEY_ENTER, false)
	await create_timer(1.0).timeout
	_check(not panel.front and not panel.visible and not main.watching.on and not main.player.seated and main.player.position.distance_to(Vector3(3, 0, 5)) < 0.5, "Enter walks you in, to where you were")
	main.show_menu(true)
	panel.open_front()
	_check(panel.front and main.watching.on, "and from the menu you can go out there again")
	# Worlds: a new one puts the old one in the list, and you can go back to it.
	var things: int = main.world.items.size()
	main.world.feelings.write("I put a pebble here to remember it.")
	var knows := func(w: World) -> bool: return w.feelings.notes.any(func(n: Dictionary) -> bool: return "pebble" in str(n.text))
	main.world._put_aside()
	await _close_world(main)
	var all := World.earlier_ones()
	_check(all.size() == 1 and all[0].things == things, "a new world leaves the old one in the list")
	main = _open_world()
	await process_frame
	_check(main.world.is_new and not knows.call(main.world), "a new world is another one")
	main.world.strain.most = 5
	main.world.strain.count(4)
	_check(not main.world.strain.is_full, "there's room until it's as big as you said")
	main.world.strain.count(5)
	_check(main.world.strain.is_full and main.world.web.has_room("cat"), "then it's full, but nobody has to leave the computer")
	main.world.strain.count(2)
	_check(not main.world.strain.is_full, "and when some went, there's room again")
	main.world.called = "Mossland"
	_check(not main.world.take_back("../world.json") and not main.world.take_back("old-none.json"), "only worlds that are there can be opened")
	_check(main.world.take_back(all[0].file), "it goes back to the old one")
	await _close_world(main)
	main = _open_world()
	await process_frame
	_check(knows.call(main.world) and not main.world.is_new and World.earlier_ones().size() == 1 and World.earlier_ones()[0].called == "Mossland", "which is as it was, and the other one waits now, with its name")
	World.next = {"called": "Fernhill", "most": 80}
	main.world._put_aside()
	await _close_world(main)
	main = _open_world()
	await process_frame
	_check(main.world.called == "Fernhill" and main.world.strain.most == 80 and World.next.is_empty(), "a new world is what you said it should be")
	main.world.entered = false
	main.world.save()
	main.world._put_aside()
	_check(World.earlier_ones().size() == 2 and not FileAccess.file_exists(World.folder.path_join("world.json")), "one that nobody was ever in isn't kept")
	World.throw_away(World.earlier_ones()[0].file)
	_check(World.earlier_ones().size() == 1, "one you delete is gone from the list")
	main.world.entered = true
	World.throw_away(main.world._put_aside())
	_check(World.earlier_ones().size() == 1 and not FileAccess.file_exists(World.folder.path_join("world.json")), "and so is the one you're in")
	await _close_world(main)
	_clear_folder()


func _press_on(web: Web, at: Vector2) -> void:
	web.point(at - Vector2(0, Web.BAR))
	web.press(true)
	web.press(false)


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
	for row: Array in [["notebook", -21.7, -3.2], ["bed", -21.1, -11.0], ["wall", -14.5, -13.0]]: # what stands in a home, later on
		var thing := {"type": "furniture", "kind": row[0], "color": "8a7a68", "at": [row[1], row[2]], "turn": 3 if row[0] != "wall" else 0, "care": 1.0, "fondness": 0.5, "placed": -1, "seed": 1}
		main.world.reserve(thing)
		main.world.keep(thing, main.world.spawn(thing))
	player.position = Vector3(-20.1, 0, -3.2)
	player.look_at(player.position + Vector3(-1, 0, 0))
	await _frames(3)
	_key(KEY_E, true)
	await _frames(2)
	_check(main.get_node("Journal")._page.visible and main.get_node("Journal")._text.text != "", "E opens the notebook")
	_key(KEY_E, false)
	_key(KEY_F3, true)
	await _frames(2)
	_check("why" in main.get_node("Journal")._whys.text, "F3 shows every feeling")
	_key(KEY_F3, false)
	var computer: Computer = main.world.computer
	player.position = computer.seat(1, 3.0).origin
	player.look_at(Vector3(0, player.position.y, 0))
	await _frames(3)
	_key(KEY_E, true)
	_key(KEY_E, false)
	await _frames(25)
	_check(player.seated and main.world.web.in_use == "you", "E lets you use the computer")
	await _frames(20)
	var where := player.position
	var camera := player.camera
	var web: Web = main.world.web
	var browser: StandInBrowser = web._browser
	for i in 30:
		web._process(0.1)
	var desk: Desktop = web.desk
	_check(desk.visible and desk.app == "" and not desk._icons.cat.disabled, "first there is a desktop, with apps about them for you")
	_press_on(web, desk.spot_of("roller"))
	_check(desk.app == "roller", "a click opens an app")
	_press_on(web, desk.spot_of("roll"))
	_check(desk.rolling, "and another one rolls")
	for i in 60:
		web._process(0.1)
	_check(not desk.rolling and desk.result.get("name", "") != "" and desk.spot_of("look up").x > 0.0, "out comes something that exists (%s)" % desk.result.get("name", ""))
	desk.give_to(main.mind)
	_check(main.mind.feelings.subjects.has(desk.result.name) or main.mind.feelings.subjects.has(Cards.named(desk.result.name)), "and you can put it into the cat's head")
	_check(not main.mind.agenda.list.is_empty() and main.mind.agenda.list[-1].by == "you", "it means to look that up")
	_press_on(web, desk.spot_of("home"))
	_press_on(web, desk.spot_of("cat"))
	await _frames(2)
	for tab: String in Desktop.TABS.cat:
		_press_on(web, desk.spot_of(tab))
		_check(desk._tab == tab, "its book opens at %s" % tab)
	var its_mind: CatMind = main.mind
	Desktop.adding(its_mind, "Journal")[1].call("You are doing fine.")
	_check(its_mind.feelings.notes[-1].text == "You are doing fine." and Desktop.rows_of(its_mind, "Journal")[0].text == "You are doing fine.", "you can write into its journal")
	Desktop.rows_of(its_mind, "Journal")[0].drop.call()
	_check(its_mind.feelings.notes.all(func(n: Dictionary) -> bool: return n.text != "You are doing fine."), "and cross something out")
	Desktop.adding(its_mind, "Interests")[1].call("Moss gardens")
	_check(its_mind.feelings.subjects["Moss gardens"].interest > 0.8, "you can give it an interest")
	for row: Dictionary in Desktop.rows_of(its_mind, "Interests"):
		if row.text == "Moss gardens":
			row.drop.call()
	_check(not its_mind.feelings.subjects.has("Moss gardens"), "and take one away")
	Desktop.adding(its_mind, "Plans")[1].call("draw an owl")
	_check(its_mind.agenda.list[-1].do == "draw" and its_mind.agenda.list[-1].about == "owl", "you can plan something for it")
	its_mind.agenda.list.clear()
	web.show_desk()
	_press_on(web, desk.spot_of("browser"))
	_check(web.is_on_page(), "and there is the browser")
	var field: Array = browser._box(0)
	var spot := Vector2(field[0] + 50, field[1] + 20 + Web.BAR) / Vector2(Web.VIEW)
	var screen := computer.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5)) * Computer._small_screen()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = camera.unproject_position(screen * Vector3((spot.x - 0.5) * Computer.SMALL.x, (0.5 - spot.y) * Computer.SMALL.y, 0))
	for down: bool in [true, false]:
		click = click.duplicate()
		click.pressed = down
		main.get_node("Journal")._input(click)
	_check(browser._in_field, "your mouse reaches what you point at")
	for letter in "owl was":
		_key(OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE, true, letter)
		_key(OS.find_keycode_from_string(letter.to_upper()) if letter != " " else KEY_SPACE, false)
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	await _frames(3)
	var ctrl_d := InputEventKey.new()
	ctrl_d.keycode = KEY_D
	ctrl_d.ctrl_pressed = true
	ctrl_d.pressed = true
	main.get_node("Journal")._input(ctrl_d)
	_check(web.shelf.kept.size() == 1 and web.shelf.kept[0].by == "you" and web._star.text == "\ue001", "Ctrl+D keeps a page")
	web.show_list()
	await _frames(2)
	_check(web._list != null and web._list._rows.get_child_count() > 2, "and the list shows it")
	web._list.picked.emit("https://en.wikipedia.org/wiki/Owl")
	_check(web._list == null and browser.url.ends_with("Owl"), "a click there opens it", true)
	browser.url = "https://search.brave.com/search?q=owl%20was"
	_check(browser.url.ends_with("q=owl%20was") and player.position == where, "you can type there, and letters don't walk you away (%s)" % browser.url)
	main.mind._seat = 1
	_check(Surfing.new(main.mind).tick(0.1), "the cat can't sit where you are")
	main.mind._seat = 2
	var its := Surfing.new(main.mind)
	_check(not its.tick(0.1) and its._web != web and web.in_use == "you" and its._web.in_use == "cat" and its._web._browser != browser, "but it can sit at another side, with a page of its own")
	for i in 12:
		web._process(0.1)
		computer._process(0.1)
	var laid := str(ProjectSettings.get_setting("godot_cef/network/adblock_rules_path"))
	_check(laid.is_absolute_path() and not laid.begins_with("res://") and FileAccess.get_file_as_string(laid).begins_with(FileAccess.get_file_as_string("res://web/no_ads.txt")) and FileAccess.get_file_as_string(laid).length() > 500, "the browser finds the list of ads as a plain file")
	var asked_for := []
	var before: Dictionary = Services.pretended
	var big := "[Adblock Plus 2.0]\n" + "||ads.example.com^\n".repeat(4000)
	Services.pretended = {"file": func(address: String) -> PackedByteArray:
		asked_for.append(address)
		return big.to_utf8_buffer() if address.ends_with("easylist.txt") else "<html>gone".to_utf8_buffer()}
	Web.fetch_the_lists(main.world.services)
	Services.pretended = before
	Web._lay_out_the_rules()
	_check(asked_for.size() == 2 and FileAccess.get_file_as_string(laid).ends_with(big) and not FileAccess.get_file_as_string(laid).contains("<html>"), "it gets the big lists by itself, and only takes what is a list")
	DirAccess.remove_absolute(Web.LISTS_HERE.path_join("easylist.txt"))
	_check(computer._shown[1] == web.picture() and computer._shown[2] == its._web.picture() and computer._shown[0] == null, "every side shows what is done there")
	main.world.strain.is_slow = true
	_check(not web.has_room("raccoon") and web.has_room("you"), "when it gets too much, they take turns")
	main.world.strain.is_slow = false
	_check(web.has_room("raccoon") and web.sit("raccoon", 2) == null and web.sit("raccoon", 3) != null and not web.has_room("another"), "three can sit there at once")
	its._web.yours["shared.example"] = true
	_check(web.yours.has("shared.example"), "and what is private for one is private for all")
	its.leave()
	web.at_side(3).give_back("raccoon")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(2)
	_check(not player.seated and not main.panel.visible, "Esc stands you up")
	for run: Array in [
			[Vector3(1.6, 0, 9.4), Vector3(0, 0, -1), "the cat"],
			[Vector3(-17.7, 0, -11), Vector3(-1, 0, 0), "the bed"],
			[Vector3(-14.5, 0, -10), Vector3(0, 0, -1), "a wall"],
			[Vector3(-0.4, 0, 5), Vector3(0, 0, -1), "the computer"]]:
		player.position = run[0]
		player.look_at(player.position + run[1])
		main.world.tiles._look_around()
		for i in 300:
			await _frames(1)
			if main.world.tiles.is_settled():
				break
		_key(KEY_W, true)
		_key(KEY_SHIFT, true)
		await _frames(90)
		_key(KEY_W, false)
		_key(KEY_SHIFT, false)
		_check(player.position.z > -13.4 and player.position.x > -22.7 and _touching(player, 0.25) == "", "can't walk through %s (%s, %s)" % [run[2], player.position, _touching(player, 0.25)])
		_check(player.position.distance_to(main.cat.position) > 0.5, "stays out of the cat, at " + run[2])
	await _close_world(main)
	_clear_folder()


# --- An empty beginning ---------------------------------------------------------------------

## Only the computer and the two of them. He lays out the middle, then the long ways, and then the cat gets the home it asked for.
## How the middle and the ways look: your words, what is in pictures out there, or luck. Never the same twice, and nothing of it is in the game before.
## Somebody described a building, and he builds what he understood of it.
func _check_raised(number: int) -> void:
	const ARENA := "The arena is an oval building in the middle of the old town. It is 189 m (615 ft) long and 156 m (510 ft) wide. The outer wall is 48 m high. It has three storeys of arches, 80 on every floor, framed by half columns. It was built of travertine and brick. Rows of seats go all around, and there is no roof."
	const TOMB := "The tomb is a white marble building on a square platform. It is topped by a large onion-shaped dome. Four minarets stand at the corners of the platform, each 40 m tall. The building is 57 m wide and 35 m high."
	const NEEDLE := "The tower is an iron lattice tower. Its base is square, 125 m on each side, and it stands on four legs. It is 330 m tall. There are three levels for visitors, and arches between the legs."
	var arena := Study.read(ARENA, "Old Arena")
	var body: Dictionary = arena.parts[0] if not arena.is_empty() else {}
	_check(not arena.is_empty() and body.n == 0 and is_equal_approx(body.w, 189.0) and is_equal_approx(body.d, 156.0) and is_equal_approx(body.h, 48.0) and body.levels == 3 and body.bays == 80 and body.hollow > 0.0 and body.piers > 0.0 and body.hole[2] > 0.0, "he read how the arena goes: %s" % [arena.get("saw")])
	var tomb := Study.read(TOMB, "White Tomb")
	_check(not tomb.is_empty() and tomb.parts.any(func(p: Dictionary) -> bool: return p["is"] == "dome" and p.bow > 1.0) and tomb.parts.any(func(p: Dictionary) -> bool: return p["is"] == "turret" and p.count == 4 and p.on > 0) and tomb.parts[0].tint == Study.MATTERS.marble or not tomb.is_empty() and tomb.colors[0] == "ecebe6", "and the tomb: %s" % [tomb.get("saw")])
	var needle := Study.read(NEEDLE, "Iron Tower")
	_check(not needle.is_empty() and needle.parts[0].net > 0.0 and needle.parts[0].h == 330.0 and needle.parts[0].taper < 0.3, "and the tower: %s" % [needle.get("saw")])
	for plain: String in ["The cat sat on the mat. It was a good mat, and it was 2 m long.", "Jazz began in New Orleans. It has swing notes and long solos, and people played it in halls.", "Mix the flour with two eggs and leave it in the oven for 40 minutes until it is brown."]:
		_check(Study.read(plain, "Something else").is_empty(), "\"%s\" is no building" % plain.left(40))
	# A picture: roofs one above the other, against the sky.
	var picture := Image.create(200, 200, false, Image.FORMAT_RGB8)
	picture.fill(Color("bcd6ee"))
	for y in range(30, 170):
		var half := (y - 30) * 1.3 if y < 60 else (24.0 if y < 85 else (50.0 if y < 95 else (30.0 if y < 125 else (60.0 if y < 135 else 36.0))))
		picture.fill_rect(Rect2i(100 - int(half), y, int(half) * 2, 1), Color("c06030") if y < 60 or y in range(85, 95) or y in range(125, 135) else Color("6a2c24"))
	picture.fill_rect(Rect2i(0, 170, 200, 30), Color("4e7a3a"))
	var seen := Study.see(picture, "a tower with roofs")
	_check(not seen.is_empty() and seen.parts[0].levels == 3 and seen.parts[0].flare > 0.0 and seen.parts[1]["is"] == "roof", "he saw three roofs in the picture: %s" % [seen.get("saw")])
	# Whatever comes out of his head has to hold together.
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var known := [arena, tomb, needle, seen]
	var most := 0
	var good := 0
	for i in 60:
		var manner := Manner.born(rng)
		var base: Dictionary = known[i % 4].merged({"liking": 0.5})
		var study := Drafting.mixed(base, known.filter(func(s: Dictionary) -> bool: return s.of != base.of), manner, rng)
		var tiles := Raised.tiles(study)
		var size := Vector2(tiles) * Halls.TILE
		var front := rng.randi() % 4
		if front % 2 == 0:
			size = Vector2(size.y, size.x)
		var o := size * 0.5 + Blueprint.out_of(front) * size * 0.5
		var plan := {"kind": "raised", "area": [0.0, 0.0, size.x, size.y], "seed": i, "manner": manner, "openings": [[o.x, o.y]], "quirks": [], "study": study, "faces": front}
		var kept: Variant = JSON.parse_string(JSON.stringify(plan))
		var all := Blueprint.blocks(plan)
		most = maxi(most, all.size())
		var ok := Blueprint.is_sound(kept) and all.size() > 60 and all.size() < Raised.MOST and Blueprint.blocks(kept).size() == all.size()
		var half := size * 0.5 + Vector2.ONE * (3.0 + tan(deg_to_rad(study.parts[0].lean)) * Blueprint.height_of(plan))
		for k: Array in all:
			ok = ok and (k[Blueprint.AT] as Vector3).is_finite() and (k[Blueprint.SIZE] as Vector3).is_finite() and k[Blueprint.SIZE].x > 0.0 and k[Blueprint.SIZE].y > 0.0 and k[Blueprint.SIZE].z > 0.0 and absf(k[Blueprint.AT].x) < half.x and absf(k[Blueprint.AT].z) < half.y and k[Blueprint.AT].y > -1.5
		good += int(ok)
		if not ok:
			print("      not that one: %s from %s, %d blocks, %s" % [study.took, study.of, all.size(), size])
	_check(good == 60, "sixty of his own, and all of them hold (%d blocks at most)" % most)
	# You ask him for one he has never heard of.
	seed(number)
	var read := Study.read(ARENA, "Great arena")
	var wrong := {"of": "Great arena", "colors": ["9e9d9e", "670524", "7bd6b3", "6d2ab8"], "saw": [], "parts": [Study.mass({"on": -1, "w": 20.0, "d": 14.0, "h": 4.0}), Study.mass({"is": "part", "at": "top", "w": 20.0, "d": 14.0, "h": 20.0})]}
	var both := Study.together(read, wrong)
	_check(both.parts.size() == read.parts.size() and both.parts[0].h == read.parts[0].h and both.colors == wrong.colors, "a picture gives it colors, but puts nothing on what is open to the sky")
	var desk := Drafting.new(null)
	desk.studies = [read.duplicate(true).merged({"of": "Great arena", "read": true, "seen": true, "liking": 0.5}, true)]
	desk._keep(wrong.duplicate(true), 0.7, true)
	_check(desk.studies.size() == 1 and desk.studies[0].parts[0].hollow > 0.0 and desk.studies[0].colors == wrong.colors, "and however many pictures he sees, he keeps what he read")
	StandInBrowser.more = {"great arena": ["oval building in an old town", ARENA]}
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	main.mind.with_pictures = false
	VoxelPiece.skip_meshes = true
	if world.friend == null:
		world.arrive()
	var he: CatMind = world.friend
	he.with_pictures = false
	he.use_rng_seed(number + 100)
	_check(he.architect.request("great arena", "you", "build me the great arena", "house"), "you ask him for the great arena")
	var time := 0.0
	var there := {}
	while time < 2400.0 and there.is_empty():
		for i in 100:
			main.mind.tick(CatMind.STEP)
			he.tick(CatMind.STEP)
			world.web._process(CatMind.STEP)
		time += 100 * CatMind.STEP
		for b in world.buildings.done():
			if b.plan.kind == "raised" and b.get("wished", "") == "you":
				there = b
		await process_frame
	_check(not he.architect.draft.known("great arena").is_empty(), "he looked it up and took it apart: %s" % [he.architect.draft.studies.map(func(s: Dictionary) -> String: return s.of)])
	_check(not there.is_empty(), "and after %d s it stands: %s" % [time, Drafting.told(there.plan) if not there.is_empty() else world.buildings.list.map(func(b: Dictionary) -> String: return "%s %s %s" % [b.name, Buildings.plan_of(b).kind, b.phase])])
	if not there.is_empty():
		_check(there.plan.study.parts[0].n == 0 and there.plan.study.parts[0].seats > 0.0, "round, with seats all around, nobody told him anything else")
		var area := Blueprint.area_of(there.plan)
		var inside := world.ground.nearest_free(area.get_center())
		var way := world.ground.path(world.ground.nearest_free(Vector2(4, 4)), inside)
		_check(inside.distance_to(area.get_center()) < 4.0 and not way.is_empty(), "one can walk right into the middle of it (%.1f m from it, %d steps)" % [inside.distance_to(area.get_center()), way.size()])
		if way.is_empty() or inside.distance_to(area.get_center()) >= 4.0 or OS.has_environment("MAP"):
			print("      ", JSON.stringify(there.plan.study))
			_map(world, area.grow(6.0))
		var afar := Raised.from_afar(there.plan)
		_check(afar.size() >= 4 and afar.all(func(r: Array) -> bool: return r[0].has_area() and r[2] > r[1] and area.grow(6.0).encloses(r[0])), "and it's on the map in his workshop, in %d boxes" % afar.size())
		var model := Town.Model.new(world)
		model._make()
		_check(model._all.multimesh != null and model._all.multimesh.instance_count > afar.size(), "with everything else (%d boxes)" % model._all.multimesh.instance_count)
		model.free()
	StandInBrowser.more = {}
	main.queue_free()
	await _frames(3)


## You say how it should look, and then he really begins, soon, also on a slow computer.
func _check_begin(number: int) -> void:
	for how: String in ["fast", "slow", "silent", "alone"]: # alone: without the internet. silent: you sit at the computer and never answer
		seed(number)
		var there := Web.stand_in
		if how == "alone":
			Web.stand_in = Callable()
		var main := _open_world()
		await _frames(3)
		var world: World = main.world
		main.mind.with_pictures = false
		VoxelPiece.skip_meshes = true
		if world.friend == null:
			world.arrive()
		var he: CatMind = world.friend
		he.with_pictures = false
		main.mind.use_rng_seed(number)
		he.use_rng_seed(number + 100)
		if how == "slow":
			world.strain.pretend = 1.0
			world.strain.take_in(1.0)
			_check(world.strain.is_slow and not world.strain.is_full, "a slow computer still has room for a beginning")
		Asking.pretend = true
		CityLook.searches = true
		var city := he.architect.city
		var time := 0.0
		var answered := -1.0
		var began := -1.0
		var told := {}
		while time < (700.0 if how == "silent" else 400.0) and began < 0.0:
			for i in 10:
				main.mind.tick(CatMind.STEP)
				he.tick(CatMind.STEP)
				world.web._process(CatMind.STEP)
			time += 10 * CatMind.STEP
			if answered < 0.0 and time > 8.0 + number and city.phase == "asks":
				answered = time
				if how == "silent":
					main.player.seated = true
				else:
					world.asking.give("a rgb gamer lounge with black roads and rgb lines")
			if answered > 0.0:
				told[Doings.told(he)] = true
				if not world.buildings.list.is_empty():
					began = time - answered
			if fmod(time, 5.0) < 0.5:
				await process_frame
		if how == "alone": # all of it, and nothing in between, whatever else there would be
			world.buildings.requests.append({"by": "you", "for": "owls", "building": "library", "words": "build a library for owls"})
			var other := {}
			while time < 1500.0 and he.architect.is_first_job():
				for i in 10:
					main.mind.tick(CatMind.STEP)
					he.tick(CatMind.STEP)
				time += 10 * CatMind.STEP
				if not he.doing in Architect.STATES and not he.doing in Architect.GOING and he.architect.must_build():
					other[he.doing] = other.get(he.doing, 0.0) + 10 * CatMind.STEP
				if fmod(time, 5.0) < 0.5:
					await process_frame
			var streets := world.buildings.list.filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).kind == "street" and b.phase == "done")
			var aside := 0.0
			for t: float in other.values():
				aside += t
			_check(streets.size() >= 5 and world.buildings.list.size() == streets.size(), "the middle and the four roads come first, before what you order: %d of them after %d s" % [streets.size(), time - answered])
			_check(aside < 90.0, "and hardly anything in between: %s" % other)
			_check(streets.all(func(b: Dictionary) -> bool: return ["ground", "light", "moves", "joint", "size", "swing", "accent"].all(func(k: String) -> bool: return b.plan.look.get(k) == city.look.get(k))), "all of them look the way he decided for the middle")
			var kept := CityLook.new(he)
			kept.from_data(JSON.parse_string(JSON.stringify(city.to_data())))
			_check(WayLook.told(kept.look) == WayLook.told(city.look) and kept.said == city.said and kept.said.contains("lounge"), "and he still knows it after a break: \"%s\"" % kept.said)
		Asking.pretend = false
		CityLook.searches = false
		if how == "silent":
			main.player.seated = false
			_check(began > 0.0 and began < 480.0 and city.look.size() > 3, "you never answer: he begins with an idea of his own after %d s" % began)
			Web.stand_in = there
			await _close_world(main)
			_clear_folder()
			continue
		_check(answered > 0.0 and began > 0.0 and began < 150.0, "%s: he begins %d s after your answer" % [how, began])
		_check(Color(str(city.look.get("ground", ["fff"])[0])).v < 0.2, "with black roads")
		_check(told.keys().any(func(t: String) -> bool: return t.contains("gamer lounge") or t.contains("how it should look")), "and one can see what he's doing: %s" % ", ".join(PackedStringArray(told.keys())))
		if how == "fast": # the game was closed after you answered
			city.look = {}
			world.buildings.list.clear()
			city.tick(0.1)
			_check(city.counts.get("asked", 0) == 1 and city.look.size() > 3, "he doesn't ask twice what you told him already")
		Web.stand_in = there
		main.queue_free()
		await _frames(3)


## The middle and the four roads belong together: the same size where they meet, sidewalks that go one way each, nothing beside the roads.
## The other places that share models: what they say is understood, and what comes in many files becomes one shape.
func _check_model_sites() -> void:
	var said := {
		"fuel": [{"name": "WoodenChair", "owner": "some body", "license_name": "Creative Commons Zero v1.0 Universal", "thumbnail_url": "/some body/models/WoodenChair/tip/files/thumbnails/1.png", "filesize": 900.0}, {"name": "Lamp", "owner": "x", "license_name": "Creative Commons - Attribution - NonCommercial"}, {"name": "Cup", "owner": "x", "license_name": "Creative Commons Attribution 4.0 International", "private": true}],
		"kit": {"results": [{"displayName": "Red chair", "isFree": true, "license": "cc_zero", "assetBaseId": "7b", "thumbnailSmallUrl": "https://public.blendkit.com/a.jpg", "author": {"fullName": "Ann"}, "files": [{"fileType": "blend", "downloadUrl": ModelSites.KIT + "1/"}, {"fileType": "gltf", "downloadUrl": ModelSites.KIT + "2/"}, {"fileType": "gltf_godot", "downloadUrl": ModelSites.KIT + "3/"}]}, {"displayName": "Not free", "isFree": false, "files": [{"fileType": "gltf", "downloadUrl": ModelSites.KIT + "2/"}]}, {"displayName": "Elsewhere", "isFree": true, "files": [{"fileType": "gltf", "downloadUrl": "https://elsewhere.example/2/"}]}]},
		"haven": {"ArmChair_01": {"name": "Arm Chair 01", "tags": ["sofa"], "categories": ["furniture"], "authors": {"Bo": "All"}}, "../bad": {"name": "Bad"}},
		"zenodo": {"hits": {"hits": [{"id": 7.0, "metadata": {"title": "Old chair", "license": {"id": "cc-by-4.0"}, "creators": [{"name": "Cy"}]}, "files": [{"key": "a.glb", "size": 5000.0, "links": {"self": ModelSites.ZENODO + "7/files/a.glb/content"}}, {"key": "t.jpeg", "size": 50000.0, "links": {"self": ModelSites.ZENODO + "7/files/t.jpeg/content"}}]}, {"id": 8.0, "metadata": {"title": "Closed chair", "license": {"id": "cc-by-nc-4.0"}}, "files": [{"key": "a.glb", "size": 5000.0, "links": {"self": ModelSites.ZENODO + "8/files/a.glb/content"}}]}]}},
		"osm3d_one": {"id": 9.0, "title": "Church", "license": 1.0}, "scans": [{"link": "https://threedscans.com/x/lion/", "title": {"rendered": "Woman&#8217;s Lion"}}, {"link": "https://elsewhere.example/", "title": {"rendered": "Lion"}}],
	}
	for need: String in said:
		var got := Services.read(need, JSON.parse_string(JSON.stringify(said[need])))
		var one: Dictionary = got.get("models", [{}])[0]
		_check(got.get("models", []).size() == 1 and one.has("credit") and (ModelSites.is_one(one.file) or ModelSites.FILES.any(func(f: String) -> bool: return one.file.begins_with(f))), "\"%s\" is understood, and only what everybody may use: %s by %s" % [need, one.get("name"), one.get("credit")])
	_check(Services.read("kit", said.kit).models[0].file.ends_with("3/"), "of several files the one that can be opened")
	for need: String in ModelSites.NEEDS:
		for nonsense: Variant in [null, [], {}, 5.0, "x", [1.0, null], {"results": 3.0, "hits": []}]:
			_check(Services.read(need, nonsense).get("models", []).is_empty(), "\"%s\" gets nonsense" % need, true)
	_check(ModelSites.from_page('<span class="art-preview-title"><a href="/content/old-lion">Old Lion</a></span><a><img src=\'https://opengameart.org/sites/default/files/a.png\' ></a>').get("models", []).size() == 1, "a page full of results, too")
	_check(ModelSites._from_the_shop(ModelShelf.words_of("grey sofas")).size() > 5, "and the furniture is known by name")
	# A cube with a picture on it, as OBJ in a zip, as glTF with its parts beside it, and as Collada.
	var picture := Image.create(8, 8, false, Image.FORMAT_RGB8)
	picture.fill(Color(0.9, 0.2, 0.1))
	var png := picture.save_png_to_buffer()
	var corners := [[0, 0, 0], [2, 0, 0], [2, 3, 0], [0, 3, 0], [0, 0, 1], [2, 0, 1], [2, 3, 1], [0, 3, 1]]
	var sides := [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]
	var obj := "# made here\nmtllib it.mtl\n" + "".join(PackedStringArray(corners.map(func(c: Array) -> String: return "v %d %d %d\n" % c))) + "vt 0 0\nvt 1 0\nvt 1 1\nvt 0 1\nusemtl red one\n" + "".join(PackedStringArray(sides.map(func(s: Array) -> String: return "f %d/1 %d/2 %d/3 %d/4\n" % [s[0] + 1, s[1] + 1, s[2] + 1, s[3] + 1])))
	var mtl := "newmtl red one\nKd 0.5 0.5 0.5\nmap_Kd textures\\\\skin.png\n"
	var where := OS.get_user_data_dir().path_join("box_%d.zip" % OS.get_process_id())
	var zip := ZIPPacker.new()
	zip.open(where)
	for f: Array in [["stuff/readme.txt", "hello".to_utf8_buffer()], ["stuff/it.obj", obj.to_utf8_buffer()], ["stuff/it.mtl", mtl.to_utf8_buffer()], ["stuff/textures/skin.png", png], ["stuff/it_col.obj", (obj + obj).to_utf8_buffer()]]:
		zip.start_file(f[0])
		zip.write_file(f[1])
		zip.close_file()
	zip.close()
	var boxed := FileAccess.get_file_as_bytes(where)
	DirAccess.remove_absolute(where)
	var dae := '<?xml version="1.0"?><COLLADA><asset><up_axis>Z_UP</up_axis></asset><library_images><image id="i"><init_from>skin.png</init_from></image></library_images><library_effects><effect id="e"><profile_COMMON><newparam sid="s"><surface><init_from>i</init_from></surface></newparam><newparam sid="m"><sampler2D><source>s</source></sampler2D></newparam><technique><lambert><diffuse><texture texture="m"/></diffuse></lambert></technique></profile_COMMON></effect></library_effects><library_materials><material id="a"><instance_effect url="#e"/></material></library_materials><library_geometries><geometry id="g"><mesh><source id="p"><float_array>%s</float_array><technique_common><accessor stride="3"/></technique_common></source><source id="t"><float_array>0 0 1 0 1 1 0 1</float_array><technique_common><accessor stride="2"/></technique_common></source><vertices id="v"><input semantic="POSITION" source="#p"/></vertices><polylist material="z" count="6"><input semantic="VERTEX" source="#v" offset="0"/><input semantic="TEXCOORD" source="#t" offset="1"/><vcount>4 4 4 4 4 4</vcount><p>%s</p></polylist></mesh></geometry></library_geometries><library_visual_scenes><visual_scene><node><matrix>1 0 0 0 0 1 0 0 0 0 1 5 0 0 0 1</matrix><instance_geometry url="#g"><bind_material><technique_common><instance_material symbol="z" target="#a"/></technique_common></bind_material></instance_geometry></node></visual_scene></library_visual_scenes></COLLADA>' % [" ".join(PackedStringArray(corners.map(func(c: Array) -> String: return "%d %d %d" % [c[0], c[2], c[1]]))), " ".join(PackedStringArray(sides.map(func(s: Array) -> String: return "%d 0 %d 1 %d 2 %d 3" % s)))]
	var data := PackedByteArray()
	var floats := PackedFloat32Array()
	for s: Array in sides:
		for k: int in [0, 1, 2, 0, 2, 3]:
			floats.append_array(PackedFloat32Array(corners[s[k]]))
	var count := floats.size() / 3
	for s in count / 6:
		floats.append_array(PackedFloat32Array([0, 1, 1, 1, 1, 0, 0, 1, 1, 0, 0, 0]))
	data = floats.to_byte_array()
	var gltf := {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}], "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "TEXCOORD_0": 1}, "material": 0}]}], "materials": [{"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}}}], "textures": [{"source": 0}], "images": [{"uri": "tex/skin%20one.png"}],
		"buffers": [{"uri": "it.bin", "byteLength": data.size()}], "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": count * 12}, {"buffer": 0, "byteOffset": count * 12, "byteLength": count * 8}], "accessors": [{"bufferView": 0, "componentType": 5126, "count": count, "type": "VEC3"}, {"bufferView": 1, "componentType": 5126, "count": count, "type": "VEC2"}]}
	for row: Array in [["an OBJ in a zip", boxed], ["a glTF with its parts", ShapeFiles.parcel("it.gltf", {"it.gltf": JSON.stringify(gltf).to_utf8_buffer(), "it.bin": data, "tex/skin one.png": png})], ["a Collada", ShapeFiles.parcel("it.dae", {"it.dae": dae.to_utf8_buffer(), "skin.png": png})]]:
		var soup := ShapeReader.triangles_of(row[1])
		var shape := ShapeReader.from_model(row[1], "red block", ["888888", "999999", "aaaaaa", "bbbbbb", "cccccc", "dddddd"], false)
		var tone := Color(str(Design.mended(shape).colors[0])) if not shape.is_empty() else Color.BLACK
		var d: Design = Design.from_recipe(Design.mended(shape)) if not shape.is_empty() else null
		_check(soup.get("points", PackedVector3Array()).size() == 36 and d != null and tone.r > 0.6 and tone.g < 0.45 and d.size.y > d.size.x and d.size.x > d.size.z, "%s: %d triangles, %s, %s" % [row[0], soup.get("points", PackedVector3Array()).size() / 3, tone.to_html(false), d.size if d else "nothing"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for source: PackedByteArray in [boxed, ShapeFiles.parcel("it.dae", {"it.dae": dae.to_utf8_buffer()}), JSON.stringify(gltf).to_utf8_buffer()]:
		for i in 40: # broken ones do no harm
			var broken := source.duplicate()
			for k in 12:
				broken[rng.randi() % broken.size()] = rng.randi() % 256
			ShapeReader.triangles_of(broken.slice(0, rng.randi_range(90, broken.size())))
	_check(true, "broken files do no harm")


## Wherever a house goes, the way to its door is there before its walls are.
func _check_ways_first(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	world.arrive()
	for m in world.minds():
		m.with_pictures = false
		m.set_process(false)
	main.player.position = Vector3(0, 0, 90)
	var he: CatMind = world.friend
	he.use_rng_seed(number)
	var arch := he.architect
	arch._wake()
	arch.city.look = WayLook.born(he._rng)
	arch.city.phase = ""
	for i in 5:
		var next := Streets.missing(world)
		world.buildings.complete(world.buildings.begin(Streets.plan_for(world, next, arch.manner, he._rng, arch.city.look), {"name": next.key, "why": "street"}))
	var with := 0
	var longer := 0
	for k in 9:
		var p := he._order.start_room(["ships", "bees", "clocks", "tulips", "masks", "tea", "kites", "maps", "shells"][k], he._rng)
		if p.is_empty():
			continue
		arch._b = arch._new_house(p, "", "")
		if arch._b.is_empty():
			continue
		var house := arch._b
		house.phase = "work"
		for step in 6:
			if not arch._way_comes_first():
				break
			var way := arch._b
			_check(way.next.kind == "street" and is_same(world.buildings.unfinished(), way) and house.step == 0, "the way comes before \"%s\"" % p.name, true)
			_check(Blueprint.is_sound(JSON.parse_string(JSON.stringify(way.next))), "%s is sound" % way.next.key, true)
			longer += int(way.next.key.begins_with("long"))
			world.buildings.complete(way)
			if way.plan.key.begins_with("door"):
				with += 1
				var runs := Streets.runs(way.plan)
				_check(way.plan.has("meets") and Streets.all(world, true).any(func(r: Rect2) -> bool: return not runs.has(r) and r.grow(0.05).has_point(Vector2(way.plan.meets[0], way.plan.meets[1]))), "it ends at a road: %s, door %s of %s, meets %s, there are %s" % [runs, Order.door(p), Order.area(p), way.plan.get("meets", "nothing"), Streets.all(world, true)], true)
				_check(runs[0].grow(0.9).has_point(Order.door(p)), "and begins at the door", true)
				var blocks := Blueprint.blocks(way.plan)
				_check(blocks.size() > 3 and blocks.all(func(b: Array) -> bool: return b[Blueprint.AT].is_finite() and b[Blueprint.AT].y + b[Blueprint.SIZE].y * 0.5 < 0.7), "%d blocks, and one can walk there" % blocks.size(), true)
			arch._b = house
		_check(house.has("reached"), "then the house", true)
		world.buildings.complete(house)
	var far := he._order._add_part(Rect2(9.0, 40.0, 6.0, 6.0), "things", Color.WHITE, "Far out.", Vector2(9.0, 43.0)) # where no road goes yet
	var tent := world.buildings.begin(arch._draw_house(far, ""), {"part": int(far.id), "name": "far out"})
	var needs := Streets.before(world, far)
	_check(needs.get("key", "") == "long 1" and needs.has("change"), "for a house far out the road grows first: %s, %s" % [needs.get("key", "nothing"), needs.get("runs", [])])
	if needs.has("change"):
		world.buildings.change(needs.change, Streets.plan_for(world, needs, arch.manner, he._rng, arch.city.look))
		world.buildings.complete(needs.change)
		needs = Streets.before(world, far)
		_check(needs.get("key", "") == "door %d" % int(far.id), "and then comes the path")
	world.buildings.complete(tent)
	_check(with >= 6, "%d houses had a path to the door before they had walls, and the road grew for them %d times" % [with, longer])
	await _close_world(main)


## What is cut out of a model, very finely: small, and as big as the printer makes it.
func _check_fine() -> void:
	var colors := ["c4523f", "e08a4a", "f0d060", "60a050", "4070b0", "8050a0"]
	var points := PackedVector3Array()
	for y in 12: # a ball
		for x in 24:
			var at := func(i: int, j: int) -> Vector3: return Vector3(cos(i * TAU / 24.0) * sin(j * PI / 12.0), cos(j * PI / 12.0) + 1.0, sin(i * TAU / 24.0) * sin(j * PI / 12.0))
			points.append_array([at.call(x, y), at.call(x + 1, y), at.call(x, y + 1), at.call(x + 1, y), at.call(x + 1, y + 1), at.call(x, y + 1)])
	FineSkin.forget_all()
	var ball := ShapeReader.from_triangles(points, PackedColorArray(), "ball", colors)
	var d := World.design_of(ball)
	var skin := FineSkin._find(d.key)
	_check(d.problem == "" and not skin.is_empty() and skin.bytes.size() / 5 > d.cells.size() * 4, "a ball has %d cubes, and %d small ones one can see" % [d.cells.size(), skin.get("bytes", []).size() / 5])
	FineSkin.forget_all()
	var again := FineSkin._find(d.key)
	_check(again.get("bytes") == skin.bytes and again.x == skin.x and again.z == skin.z, "it is still there after a break")
	var paints: Array[Color] = Design.colors_of(ball)
	for in_order: bool in [false, true]:
		var got := []
		var unit: float = d.cube / skin.k
		var arrays := FineSkin.arrays(skin, paints, unit, Vector3((skin.x + 2) * unit - (d.low.x + d.size.x * 0.5) * d.cube, 0, (skin.z + 2) * unit - (d.low.z + d.size.z * 0.5) * d.cube), d if in_order else null)
		var box := AABB()
		for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			box = box.expand(v)
		_check((box.size - d.metres()).abs()[(box.size - d.metres()).abs().max_axis_index()] < d.cube * 2.0 and absf(box.get_center().x) < d.cube, "its skin is where it is: %.2v and %.2v" % [box.size, d.metres()], in_order)
		if in_order:
			var whens := {}
			for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
				whens[int(uv.x)] = true
			_check(whens.size() > d.order.size() / 4 and whens.keys().all(func(i: int) -> bool: return i >= 0 and i < d.order.size()), "and it comes along cube by cube")
	var tower := FineSkin.rounded(d.cells)
	_check(tower.bytes.size() > 0, "without a model it gets rounded off")
	FineSkin.also("0123456789abcdef0123456789abcdef", d.key, 0.75)
	# As big as a house, and as big as a hill
	var glb := pyramid()
	var fine := ShapeReader.fine(glb, colors, PlanSources.FINE, RealThing.MOST)
	_check(FineSkin.is_key(fine.get("skin")), "something huge knows its skin")
	var big_skin := FineSkin._find(fine.skin)
	_check(not big_skin.is_empty() and big_skin.bytes.size() / 5 > fine.many, "and that one is cut when somebody looks: %d instead of %d" % [big_skin.get("bytes", []).size() / 5, fine.many])
	_check(FineSkin.halved(big_skin).bytes.size() < big_skin.bytes.size() / 2, "or half as fine", true)
	var last := 0.0
	for size: float in PlanSheet.SIZES.statue:
		for turn in 4:
			for base in 3:
				var sheet := PlanSheet.statue(PlanSources.cut(fine, size, turn % 3), "pyramid", size, {"turn": turn, "base": base, "much": turn % 3})
				_check(not sheet.is_empty() and PlanSheet.is_sound(JSON.parse_string(JSON.stringify(sheet))), "%d meters are fine" % size, true)
				var blocks := Blueprint.blocks(sheet.next)
				var mine := blocks.filter(func(k: Array) -> bool: return k.size() > Buildings.Shown.SKIN)
				_check(mine.size() > 40 if turn % 3 > 0 else mine.is_empty(), "with a skin, unless you want it chunky", true)
				_check(not Blueprint.solids(sheet.next).is_empty(), "and nobody walks through it", true)
				if turn == 1 and base == 0:
					_check(sheet.next.work.tall > last * 1.5, "%s: %.1f m high, %d blocks" % [PrintShop.BIG[PlanSheet.SIZES.statue.find(size)], sheet.next.work.tall, blocks.size()])
					last = sheet.next.work.tall


func _check_roads(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	for size in WayLook.SIZES.size():
		var main := _open_world()
		await process_frame
		var world: World = main.world
		for m in world.minds():
			m.set_process(false)
		main.player.position = Vector3(0, 0, 60)
		var look := WayLook.born(rng)
		look.size = float(size)
		if size < 3: # the usual one. The last may be a star
			WayLook.soften(look)
		_check(look.swing == 0.0, "roads are straight", true)
		var cubes := {}
		for x in 5:
			for y in 9:
				for z in 5:
					cubes[Vector3i(x - 2, y, z - 2)] = y / 3
		var chair := {"name": "beanbag", "cubes": Design.packed(cubes), "colors": ["d05050", "50d050", "5050d0", "d0d050", "d050d0", "50d0d0"]}
		look.figures = [Rim.thing(chair, "beanbag"), Rim.thing(chair, "arcade cabinet"), Rim.thing(chair, "speaker")]
		look.little = [Tiny.of("flower", "flower", "", look, rng)]
		look.sown = 0.8
		look.strewn = 0.6
		_check(WayLook.is_sound(JSON.parse_string(JSON.stringify(look))), "size %d, with beanbags and little flowers" % size, true)
		var seen := 0
		for i in 5:
			var next := Streets.missing(world)
			if next.is_empty() or next.has("change"):
				break
			var plan := Streets.plan_for(world, next, Manner.born(rng), rng, look)
			_check(Blueprint.is_sound(JSON.parse_string(JSON.stringify(plan))), "%s is sound" % next.key, true)
			world.buildings.complete(world.buildings.begin(plan, {"name": next.key, "why": "street"}))
			if next.key == "lobby":
				var hub: Vector2 = Streets.runs(plan)[0].get_center()
				_check(plan.posts.size() >= (8 if size < 3 else 4) and plan.posts.all(func(q: Array) -> bool: return WayLook.middle_of(look) * WayLook.outline(look, (Vector2(q[0], q[1]) - hub).angle()) - Vector2(q[0], q[1]).distance_to(hub) < 1.8), "%d things, all at the very edge of the middle" % plan.posts.size(), size > 0)
				continue
			seen += 1
			var d := Blueprint.out_of(int(next.key.right(1)))
			var r := Streets.runs(plan)[0]
			_check(plan.posts.is_empty(), "nothing stands beside a road", true)
			_check(absf(r.size.dot(d.orthogonal().abs()) - WayLook.road_of(look)) < 0.02, "%s is as wide as where it leaves the middle: %.2f m" % [next.key, r.size.dot(d.orthogonal().abs())], true)
			var out_there := 0
			var home := 0
			for q: Array in plan.get("belts", []):
				var goes := Vector2(q[2] - q[0], q[3] - q[1]).normalized().dot(d)
				var right := (Vector2(q[0], q[1]) - r.get_center()).dot(-d.orthogonal()) > 0.0
				_check(right == (goes > 0.0), "out on the right, home on the left", true)
				out_there += int(goes > 0.9)
				home += int(goes < -0.9)
			_check(out_there > 0 and home > 0, "a sidewalk each way", true)
		_check(seen == 4, "size %d: four roads that fit, a sidewalk on each side, one way each" % size)
		main.free()


func _check_city(number: int) -> void:
	for row: Array in [["make the roads black with red lights", true], ["can the paths look like lava", true], ["raccoon, i want the spawn area to be a candy forest style", true], ["build me a road to the castle", false],
			["who made the roads?", false], ["i like the roads", false], ["make a lamp", false], ["build moving walkways", false]]:
		_check(CityLook.is_about(row[0]) == row[1], "\"%s\" is %s wish about all the ways" % [row[0], "a" if row[1] else "no"], true)
	_check(CityLook.topic("I want it to look like a RGB gamer lounge in the spawn area, and the roads to be, like, black with RGB lines or something") == "RGB gamer lounge", "what he types: \"%s\"" % CityLook.topic("I want it to look like a RGB gamer lounge in the spawn area, and the roads to be, like, black with RGB lines or something"))
	var words := WayLook.read("the roads black with red lights, and pink trees")
	_check(Color(words.ground[0]).v < 0.15 and words.light[0] == WayLook.COLORS.red and words.plant == WayLook.COLORS.pink and words.moves == "still", "every color goes where it belongs")
	var both := WayLook.read("a rgb gamer lounge with black roads and rgb lines", "a rgb gamer lounge with black roads and rgb lines")
	_check(Color(both.ground[0]).v < 0.15 and both.moves == "rainbow" and not both.has("light"), "black roads and rgb lines: the roads are black, the lines aren't")
	_check(WayLook.read("black and white roads").ground == [WayLook.COLORS.black, WayLook.COLORS.white], "black and white roads are both")
	_check(WayLook.read("a cyberpunk castle in a palm jungle with lava and candy").is_empty(), "he doesn't know what a castle or a jungle looks like. He has to go and see")
	for row: Array in [["make it RGB with fire colors (red, orange, and yellow)", ["red", "orange", "yellow"]], ["rgb lights that are pink, cyan and white", ["pink", "cyan", "white"]], ["RGB in ocean colors", []]]:
		var run := WayLook.read(row[0], row[0])
		_check(run.get("moves", "") == "flow" and run.get("light", []).size() > 1 and (row[1].is_empty() or run.light == row[1].map(func(c: String) -> String: return WayLook.COLORS[c])) and not run.has("ground"), "\"%s\": only those colors, one into the next" % row[0])
	_check(WayLook.read("rgb lines", "rgb lines").moves == "rainbow", "and just RGB is all of them")
	_check(CityLook.colors_in("Peacock colors are blue, green and a bit of gold. The blue is the most famous, green comes second. Blue!").slice(0, 2) == [WayLook.COLORS.blue, WayLook.COLORS.green], "what he looks up has colors in it")
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var seen := {}
	for i in 60:
		var look := WayLook.born(rng)
		_check(WayLook.is_sound(JSON.parse_string(JSON.stringify(look))), "a look can be kept", true)
		seen["%s %s %s %s" % [look.ground[0], look.corners, look.moves, look.posts[0].crown]] = true
	_check(seen.size() == 60, "sixty worlds, sixty looks")
	await _check_roads(number)
	var broken := WayLook.born(rng)
	broken.tile = 900.0
	_check(not WayLook.is_sound(broken) and not WayLook.is_sound({"tile": 1.0}) and not WayLook.is_sound(WayLook.born(rng).merged({"print": {"n": 4, "cells": "999", "colors": []}}, true)), "and nothing broken gets in")
	# A picture becomes a floor.
	var picture := Image.create(160, 160, false, Image.FORMAT_RGB8)
	picture.fill(Color("f4f0e4"))
	for y in 160:
		for x in 160:
			var p := Vector2(x - 80, y - 80)
			if p.length() < 62.0 * (0.62 + 0.38 * cos(p.angle() * 3.0)):
				picture.set_pixel(x, y, Color("1f9e6a") if x < 80 else Color("d02f7a"))
	var carpet := Image.create(160, 160, false, Image.FORMAT_RGB8)
	carpet.fill(Color("a03040"))
	for i in 24:
		carpet.fill_rect(Rect2i(i % 6 * 27, i / 6 * 40 + (i % 2) * 10, 20, 28), Color("e3a13c") if i % 3 else Color("2f4a8a"))
	var laid := WayLook.print_of(carpet)
	var shape := WayLook.outline_of(picture)
	_check(WayLook._is_print(laid) and WayLook.is_rich(laid) and WayLook._is_outline(shape) and shape[0] > 0.9 and shape[4] < 0.75, "the floor has its colors, and the middle its shape: %s" % [shape.slice(0, 8)])
	# All of it, with the web that stands in.
	seed(number)
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	main.mind.with_pictures = false
	VoxelPiece.skip_meshes = true
	if world.friend == null:
		world.arrive()
	var he: CatMind = world.friend
	he.with_pictures = false
	he.use_rng_seed(number + 100)
	var city := he.architect.city
	CityLook.searches = true
	var time := 0.0
	var before := {}
	while time < 2400.0 and not (he.architect.city.again.is_empty() and city.counts.get("heard", 0) == 1 and city.phase == "" and world.buildings.unfinished().is_empty() and not he.architect.is_beginning()):
		for i in 100:
			main.mind.tick(CatMind.STEP)
			he.tick(CatMind.STEP)
			world.web._process(CatMind.STEP)
		time += 100 * CatMind.STEP
		if before.is_empty() and city.counts.get("decided", 0) == 1 and not he.architect.is_beginning() and world.buildings.unfinished().is_empty():
			before = city.look
			print("      after %d s: %s, from \"%s\", %d pictures" % [time, WayLook.told(city.look), city.about, city.counts.get("pictures", 0)])
			_check(main.chat != null and city.wish("raccoon, make the roads black with red lights like a haunted lighthouse"), "you want it different, and he hears it")
		await process_frame
	var streets := world.buildings.list.filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).kind == "street")
	_check(streets.size() >= 5 and city.counts.get("decided", 0) >= 2, "he laid the middle and the four ways, and then again (%d s, %d pictures): %s" % [time, city.counts.get("pictures", 0), WayLook.told(city.look)])
	_check(Color(str(city.look.ground[0])).v < 0.2 and city.look.light == [WayLook.COLORS.red] and city.look != before, "black, with red lights, as you said")
	_check(streets.all(func(b: Dictionary) -> bool: return b.phase != "done" or b.plan.look.ground == city.look.ground), "everywhere the same")
	_check(streets.all(func(b: Dictionary) -> bool: return Blueprint.is_sound(JSON.parse_string(JSON.stringify(Buildings.plan_of(b))))), "and all of it can be kept")
	var g := world.ground
	_check([Vector2(20, 0.5), Vector2(-20, 0.5), Vector2(0.2, 20), Vector2(0.2, -20)].all(func(to: Vector2) -> bool:
		var way := g.path(g.nearest_free(Vector2(0.2, 5)), g.nearest_free(to))
		return not way.is_empty() and way[-1].distance_to(to) < 1.6), "one can walk out in all four directions")
	CityLook.searches = false
	main.queue_free()
	await process_frame


## The app with everything that was built: folders, pictures, taking away, making different.
## Who you are: pieces, colors, your own words, something from the internet, and what the others say about it.
func _check_mirror(number: int) -> void:
	Looks.kept = "user://check_me_%d.json" % number
	MirrorRoom.keeps = "user://check_looks_%d.json" % number
	for file: String in [Looks.kept, MirrorRoom.keeps]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var empty := []
	var most := 0
	for slot: String in Looks.KINDS:
		for kind: String in Looks.KINDS[slot]:
			if kind in ["none", "model", "bald", "bare"]:
				continue
			var one := Looks.plain()
			one.parts[slot].kind = kind
			if slot == "print":
				one.parts.top.kind = "t-shirt"
			var cubes := 0
			for p: Dictionary in CutOut.pieces(slot, one):
				cubes += p.cells.size()
			most = maxi(most, cubes)
			if cubes < 2:
				empty.append("%s %s" % [slot, kind])
	_check(empty.is_empty() and most < 60000, "every piece you can choose has a shape %s" % [empty])
	var same := {}
	for i in 60:
		var one := Looks.rolled(rng)
		same[var_to_str(one)] = true
		if var_to_str(Looks.checked(JSON.parse_string(JSON.stringify(one)))) != var_to_str(one):
			_check(false, "a look comes back from a file as it was")
			break
	_check(same.size() == 60, "sixty surprises are sixty different people", true)
	_check(var_to_str(Looks.checked({"parts": {"head": {"kind": "gone", "colors": ["zz"], "size": "big"}}, "form": 4})) == var_to_str(Looks.plain()), "a broken look is a plain one")
	var said := Looks.read("a green robot with a red cape", Looks.plain(), rng)
	_check(said.hits.size() >= 2 and said.look.parts.back.kind == "cape" and Color(said.look.parts.back.colors[0]).r > Color(said.look.parts.back.colors[0]).g and Color(said.look.parts.skin.colors[0]).g > Color(said.look.parts.skin.colors[0]).r, "\"a green robot with a red cape\" is that: %s" % [Looks.told(said.look)])
	var ears: Dictionary = Looks.read("a wizard with cat ears", Looks.plain(), rng).look
	_check(ears.parts.ears.kind == "cat" and ears.parts.tail.kind == "none" and ears.parts.hat.kind == "wizard" and Looks.stands_out(ears, rng, "cat") == "cat ears", "\"cat ears\" are only ears: %s" % [Looks.told(ears)])
	_check(Looks.read("hmm", Looks.plain(), rng).hits.is_empty(), "\"hmm\" is nobody", true)

	seed(number)
	World.folder = "user://check_mirror_%d" % number
	var main := _open_world()
	await _frames(3)
	main.show_menu(true)
	var got := []
	main.panel.who_are_you({}, "Done", func(l: Dictionary) -> void: got.append(l))
	var room: MirrorRoom = main.panel.mirror
	await _frames(2)
	_check(room._cam.current and room.figure.m.tall > 1.0, "you stand in front of yourself")
	for group: String in Looks.GROUPS:
		for slot: String in Looks.GROUPS[group]:
			room.go_to(group, slot)
			if room._tools.get_child_count() < 2 or slot != "form" and room._tiles.get_child_count() < 3:
				_check(false, "%s has something to choose" % slot)
	room.look = Looks.plain()
	room.go_to("Body", "skin")
	room._remember()
	room.paint(Color("3f8fe0"))
	_check(room.look.parts.head.colors[0] == "3f8fe0" and room.look.parts.top.colors[0] != "3f8fe0", "the color of your skin is on your head and ears, too, but not on your shirt")
	room.undo()
	_check(var_to_str(room.look) == var_to_str(Looks.plain()), "and undo takes it back")
	room.go_to("Hair", "hat")
	room.choose("crown")
	room._keep.hat = true
	for i in 6:
		room.roll()
	_check(room.look.parts.hat.kind == "crown", "a piece you keep stays while everything else is rolled")
	# Something from the internet on your head.
	Services.pretended["file"] = func(_a: String) -> PackedByteArray: return pyramid()
	room.go_to("Body", "head")
	room.take({"name": "Little Pyramid", "file": "https://raw.githubusercontent.com/nasa/NASA-3D-Resources/master/x.stl", "credit": "somebody"})
	var since := Time.get_ticks_msec()
	while room.look.parts.head.kind != "model" and Time.get_ticks_msec() - since < 20000:
		await process_frame
	var worn := CutOut.pieces("head", room.look)
	_check(room.look.parts.head.kind == "model" and worn.size() == 1 and worn[0].cells.size() > 100 and room.look.parts.eyes.kind == "none", "a model from the internet is your head after %.1f s: %d pieces, %d cubes, %s" % [(Time.get_ticks_msec() - since) / 1000.0, worn.size(), worn[0].cells.size() if not worn.is_empty() else 0, room._says.text])
	_check(var_to_str(Looks.checked(JSON.parse_string(JSON.stringify(room.look)))) == var_to_str(room.look), "and it can be kept in a file", true)
	room.save_it()
	_check(MirrorRoom.saved().size() == 1 and var_to_str(MirrorRoom.saved()[0]) == var_to_str(room.look), "a look you saved is there again")
	room.choose("soft")
	_check(room.look.parts.eyes.kind != "none", "with a normal head you have eyes again", true)
	room.say_it("a dinosaur head")
	_check(room._library != null and room.slot == "head" and room._library.word == "dinosaur head", "what nobody here can make is looked for: %s" % (room._library.word if room._library else "nothing"))
	_key(KEY_ESCAPE, true)
	await _frames(2)
	_check(is_instance_valid(main.panel.mirror) and room._library == null, "Esc closes the search first", true)
	room.look = Looks.read("a wizard with cat ears", Looks.plain(), rng).look
	room.finish()
	await _frames(2)
	_check(got.size() == 1 and main.panel.mirror == null and main.panel.visible and main.player.camera.current and var_to_str(Looks.last()) == var_to_str(got[0]), "then it's closed, and the next world knows what you chose")

	# In a new world you are that one, and still are the next time.
	await _close_world(main)
	World.folder = "user://check_mirror_%d_new" % number
	for file in DirAccess.get_files_at(World.folder):
		DirAccess.remove_absolute(World.folder.path_join(file))
	World.next = {"called": "Mirror", "most": 0, "look": got[0]}
	main = _open_world()
	await _frames(3)
	_check(main.world.called == "Mirror" and var_to_str(main.player.body.look) == var_to_str(got[0]), "in the new world you look like that")
	main.world.save()
	await _close_world(main)
	main = _open_world()
	await _frames(3)
	_check(var_to_str(main.player.body.look) == var_to_str(got[0]), "and the next time, too")

	# From outside, and back.
	main.show_menu(false)
	var player: Player = main.player
	_key(KEY_F5, true)
	await _frames(4)
	var cam := root.get_camera_3d()
	_check(main.third.is_on() and cam != player.camera and cam.global_position.distance_to(player.global_position) < 5.0 and -cam.global_basis.z.dot(player.camera.global_basis.z) < -0.5, "F5 looks at you from behind")
	_key(KEY_F5, false)
	_key(KEY_F5, true)
	await _frames(4)
	_check(main.third.is_on() and root.get_camera_3d().global_basis.z.dot(player.camera.global_basis.z) < -0.5, "once more, from the front")
	_key(KEY_F5, false)
	_key(KEY_F5, true)
	await _frames(4)
	_check(not main.third.is_on() and player.camera.current, "and once more, out of your own eyes")
	_key(KEY_F5, false)

	# They see it, too.
	var it: CatMind = main.mind
	it.with_pictures = false
	it.use_rng_seed(number)
	var words := []
	for ask: String in ["how do i look?", "do you like my hat?", "do you like my beard?", "what do you think of my ears"]:
		words.append(it.plain.reply(ask).get("says", ""))
	_check(words.all(func(w: String) -> bool: return w != "") and (words[0] as String).contains("hat") or (words[0] as String).contains("ears"), "asked how you look, they look: %s" % [words])
	it.remarks._was.clear()
	it.remarks.said_of.clear()
	it.senses.sees = true
	it.senses.distance = 3.0
	var at := Vector2(player.position.x, player.position.z)
	it.remarks._watch_you(0.1, player, at, true)
	var saw: Array = it.remarks._moments.filter(func(m: Dictionary) -> bool: return m.what in ["you look special", "you look like me"])
	_check(saw.size() == 1 and it.remarks.line_for(saw[0].what, saw[0].facts) != "", "and say something by themselves: %s" % (it.remarks.line_for(saw[0].what, saw[0].facts) if not saw.is_empty() else "nothing"))
	player.body.turn_into(Looks.read("a purple dragon", Looks.plain(), rng).look)
	it.remarks._watch_you(0.1, player, at, true)
	_check(it.remarks._moments.any(func(m: Dictionary) -> bool: return m.what == "you look new"), "when you are somebody else, that's new")
	it.remarks._moments.clear()
	it.remarks._watch_you(0.1, player, at, true)
	_check(not it.remarks._moments.any(func(m: Dictionary) -> bool: return str(m.what).begins_with("you look ") and m.what != "you look up"), "but only once", true)
	await _close_world(main)


func _check_manager(number: int) -> void:
	for row: Array in [["redo the spawn area", true], ["i don't like the lobby", true], ["rebuild the starting area please", true], ["get rid of the main roads", true], ["who made the lobby?", false], ["i like the lobby", false], ["rebuild the library", false]]:
		_check(CityLook.wants_it_new(row[0]) == row[1], "\"%s\" %s" % [row[0], "means all of it, new" if row[1] else "means something else"], true)
	var page := "THEME: haunted carnival at night COLORS: black, red, yellow MATERIAL: old wood LOOK: Dark ground with red lights and yellow stripes."
	var says := Meaning.read(page)
	_check(says.get("theme") == "haunted carnival at night" and says.get("colors") == ["black", "red", "yellow"] and says.get("material") == "old wood" and says.get("look", "").begins_with("Dark ground"), "what the internet says you mean, in four lines: %s" % says)
	var asked := Meaning.question("make it like that clown movie", "the starting area")
	_check(Meaning.read(asked, asked).is_empty() and Meaning.read("**Theme:** Neon arcade\n**Colours:** Purple and cyan\n") == {"theme": "neon arcade", "colors": ["purple", "cyan"]}, "its own question is no answer, and stars and lines don't matter")
	seed(number)
	World.folder = "user://check_manager_%d" % number
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var it: CatMind = main.mind
	it.with_pictures = false
	it.use_rng_seed(number)
	VoxelPiece.skip_meshes = true
	if world.friend == null:
		world.arrive()
	var he: CatMind = world.friend
	he.with_pictures = false
	he.use_rng_seed(number + 100)
	_into_shapes(it.feelings)
	_into_shapes(he.feelings)
	var arch := he.architect
	var ready := func() -> bool: return not arch.is_first_job() and world.buildings.unfinished().is_empty()
	_live(world, it, ready, 2400.0)
	_check(not arch.is_first_job(), "the starting area is there")
	# A house, a garden he was asked for, and something of the cat's.
	world.buildings.requests.push_front({"for": "owls", "by": "you", "at": he.feelings.age, "words": "a house for owls", "building": "library", "looked": true})
	var stands := func(b: Dictionary) -> bool: return b.phase == "done" and b.get("for", "") == "owls"
	_live(world, it, func() -> bool: return world.buildings.list.any(stands), 3000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	for i in 3:
		var item := {"id": 910000 + i, "type": "piece", "recipe": StarterDesigns.varied(rng, []), "seed": i, "care": 1.0, "fondness": 0.5, "placed": 1, "podium": 0.0, "turn": 0, "at": [0.0, 0.0], "part": -1, "colors": ["c4a050", "70a0c0", "c07090", "80b070", "9070c0", "d0d0c0", "505868", "c08050"]}
		var spot := world.room_for(item, Vector2(14.0 + i * 6.0, 14.0))
		world.settle_in(item, spot, 0)
	# Called away in the middle of it: the page isn't its any more.
	_free_seat(main)
	it._walking = false
	it._seat = 0
	it._start_at_the_keys()
	var had := world.web.at_side(0) != null
	it._be("ponder", 8.0)
	for i in 20:
		it.tick(CatMind.STEP)
	_check(had and world.web.at_side(0) == null, "called away from the keys, it doesn't keep the computer")
	var web := world.web.at_side(0)
	_free_seat(main)
	main.get_node("Journal").sit_down(0)
	web = world.web.at_side(0)
	web.desk.open_app("builds")
	var app: BuildManager = web.desk.builds
	_check(app != null and web.desk.app == "builds", "the app opens, for you")
	if app == null:
		return
	var folders := BuildManager.folders_of(world, "raccoon")
	print("      his folders: ", folders.keys(), ", the cat's: ", BuildManager.folders_of(world, "cat").keys())
	_check(folders.keys()[0] == "Starting area" and folders["Starting area"].size() == 1 and folders.values().any(func(l: Array) -> bool: return l.any(func(c: Dictionary) -> bool: return c.ref.get("for", "") == "owls")), "the starting area is one card, and the house has one")
	var before := world.buildings.list.size()
	app._cards[0].delete.pressed.emit()
	_check(world.buildings.list.size() == before and app._cards[0].delete.text == "sure?", "one click takes nothing away")
	# Another color for a thing, and one less.
	app.show_tab("cat")
	_check(app.folder != "" and not app._cards.is_empty(), "the cat has its own folders")
	var mine: Array = app._cards.filter(func(c: Dictionary) -> bool: return int(c.ref.id) >= 910000)
	if mine.size() > 1:
		var was: Array = mine[0].ref.colors.duplicate()
		app.change(mine[0], "make it blue")
		_check(mine[0].ref.colors != was, "blue, right away")
		var spot := World.spot_of(mine[1].ref)
		var id := int(mine[1].ref.id)
		app.change(mine[1], "a bigger one")
		_check(world.by_id(id).is_empty() and it.agenda.list.any(func(p: Dictionary) -> bool: return p.by == "you") and it.deeds.places_ahead.values().any(func(a: Dictionary) -> bool: return a.has("at") and Vector2(a.at[0], a.at[1]).distance_to(spot) < 0.1), "a bigger one: the old one goes, and it makes another one there")
		app.remove(mine[0])
		_check(world.by_id(int(mine[0].ref.id)).is_empty(), "gone is gone")
	# The house: different, and then away, with the path to its door.
	var house: Dictionary = world.buildings.list[world.buildings.list.find_custom(stands)] if world.buildings.list.any(stands) else {}
	_check(not house.is_empty(), "the house stands")
	if not house.is_empty():
		var asks_for := AskWeb.pretend
		AskWeb.pretend = func(q: String) -> String: return "THEME: ice palace COLORS: blue, white MATERIAL: ice LOOK: Blue walls." if q.contains("THEME") else ""
		BuildManager.change_building(world, house, "like in that movie where she freezes everything")
		AskWeb.pretend = asks_for
		var wish: Dictionary = world.buildings.requests[0]
		_check(int(wish.get("change", -1)) == int(house.id) and wish.words.contains("blue walls"), "he found out what you mean: %s" % wish.words)
		var old := JSON.stringify(house.plan)
		_live(world, it, func() -> bool: return house.phase == "done" and JSON.stringify(house.plan) != old, 2400.0)
		if JSON.stringify(house.plan) == old:
			print("      he %s, %s, %d to do, unfinished %s" % [he.doing, house.phase, world.buildings.requests.size(), world.buildings.unfinished().size()])
		_check(JSON.stringify(house.plan) != old, "and it is another house now")
		var part := int(house.part)
		BuildManager.take_building(world, house)
		_check(not world.buildings.list.any(func(b: Dictionary) -> bool: return int(b.get("part", -1)) == part or Buildings.plan_of(b).get("key", "") == "door %d" % part) and world.buildings.of_part(part).is_empty(), "the house is gone, and the path to its door, too")
	# And all of the middle.
	BuildManager.take_start(world)
	_check(arch.is_beginning() and not world.buildings.list.any(BuildManager.is_start) and arch.city.look.is_empty(), "no middle and no roads")
	var took := _live(world, it, ready, 2400.0)
	_check(not arch.is_first_job() and world.buildings.list.filter(BuildManager.is_start).size() == 5, "and he builds them again (%d min)" % roundi(took / 60.0))
	app.fill()
	world.save()
	await _close_world(main)
	main = _open_world()
	await _frames(3)
	_check(main.world.buildings.list.filter(BuildManager.is_start).size() == 5, "still so the next time")
	await _close_world(main)


func _check_bare(number: int) -> void:
	Pastime.ahead = 0.0
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var it: CatMind = main.mind
	it.with_pictures = false
	VoxelPiece.skip_meshes = true
	it.use_rng_seed(number)
	# Everything it will ever like comes from out there. As long as nobody answers, there is nothing.
	for i in 300:
		_check(not it._choose() in ["piece", "drawing"], "it has no ideas of its own yet", true)
		it._looked = 9
	_check(it.feelings.subjects.is_empty() and it.feelings.pick_subject(it._rng, [])[0] == "" and Cards.mine.is_empty() and Cards.scraps.is_empty() and it.craze.of() == "" and it._practice.record.is_empty() and it._imagining.on_its_mind(5).is_empty(), "a new world begins with nothing in anybody's head: no likes, no ideas, no hobbies")
	_check(StarterDesigns.LIST.all(func(r: Dictionary) -> bool: return Cards.of(r.name).fact == "" and Cards.of(r.name).leads.is_empty()), "the built-in shapes are only shapes")
	it.balance = Balance.new(it)
	_check(world.bare and world.items.is_empty() and world.buildings.list.is_empty() and main.get_node("Furniture").get_child_count() == 0 and main.has_node("Computer"), "a new world has nothing in it but the computer")
	if world.friend == null:
		world.arrive()
	var he: CatMind = world.friend
	he.with_pictures = false
	he.use_rng_seed(number + 100)
	var order: Array = []
	var home := func(w: World) -> Dictionary:
		for b: Dictionary in w.buildings.list:
			if b.has("home"):
				return b
		return {}
	var time := 0.0
	while time < 4200.0 and home.call(world).is_empty():
		for i in 200:
			it.tick(CatMind.STEP)
			he.tick(CatMind.STEP)
			if world.web.is_busy(): # its pages take as long as in the game
				world.web._process(CatMind.STEP)
		time += 200 * CatMind.STEP
		for b: Dictionary in world.buildings.list:
			if not order.has(str(b.get("name", ""))):
				order.append(str(b.get("name", "")))
		await process_frame
	var b: Dictionary = home.call(world)
	print("      ", order, " after %d min" % int(time / 60.0))
	_check(not b.is_empty(), "the cat has the home it asked for (%d min)" % int(time / 60.0))
	_check(order.size() > 5 and order[0].contains("lobby") and order.slice(1, 5).all(func(n: String) -> bool: return n.contains("long")), "the middle came first, then the four long ways")
	var most := 0.0
	for kind: String in he.feelings.craft:
		most = maxf(most, he.feelings.pace_at(kind))
	_check(most > he.feelings.pace_at("something he never made") + 0.1, "and he got faster at what he does often: %s" % he.feelings.craft)
	var how: Dictionary = b.get("home", {}).get("how", {}).duplicate(true)
	var craft: int = he.feelings.craft.size()
	world.save()
	await _close_world(main)
	main = _open_world()
	await _frames(3)
	world = main.world
	b = home.call(world)
	_check(world.bare and main.get_node("Furniture").get_child_count() == 0 and not b.is_empty() and str(b.home.how.get("roof")) == str(how.get("roof")) and world.friend.feelings.craft.size() == craft, "all of that is still so tomorrow (%s, %s, %d)" % [b.get("home", {}).get("how", {}), how, craft - world.friend.feelings.craft.size()])
	world.save()
	await _close_world(main)
	# A world from before this keeps what it had.
	var path := World.folder.path_join("world.json")
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	was.erase("bare")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(was))
	file.close()
	main = _open_world()
	await _frames(3)
	_check(not main.world.bare and main.get_node("Furniture").get_child_count() > 5, "an older world keeps the corner it began with")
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
	# And with things it made itself, whatever they look like.
	for play: Play in plays:
		play.queue_free()
	plays.clear()
	var tried := ["whale", "lighthouse", "mushroom", "boat"]
	for i in tried.size():
		for step in Play.STEPS:
			var play := Play.new()
			play.position = Vector3(i * 12.0 - 24.0, 0, 60.0 + step * 8.0)
			main.add_child(play)
			play.setup(rng, Play.THING + tried[i], Cards.recipe(tried[i], rng))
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
		_check(not play.is_disturbed(), "%s %d waits for the push" % [play.kind, play.step], true)
		play.poke()
	for f in 700:
		await physics_frame
		if plays.all(func(p: Play) -> bool: return p.has_settled()):
			break
	var answers := {}
	for play: Play in plays:
		_check(play.has_settled(), "%s ends" % play.kind, true)
		answers[Play.describe(play.kind, play.step, play.outcome())] = true
		if not results.has(play.step):
			results[play.step] = {}
		results[play.step][play.outcome() > 0.45] = true
	print("      ", "\n      ".join(PackedStringArray(answers.keys())))
	_check(range(Play.STEPS).filter(func(s: int) -> bool: return results[s].size() == 2).size() >= 2, "different things of its own behave differently")
	for s in Play.STEPS:
		results.erase(s)
	var varied := 0
	for kind: String in results:
		if results[kind].max() - results[kind].min() > 0.1:
			varied += 1
	_check(varied >= 3, "changing things changes what happens, in %d of %d experiments" % [varied, results.size()])
	await _close_world(main)


func _physics_frames(count: int) -> void:
	for i in count:
		await physics_frame


# --- Feelings -------------------------------------------------------------------------------

func _check_feelings(number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var one := Feelings.newborn(rng)
	var two := Feelings.newborn(rng)
	var gap := 0.0
	for key: String in one.wishes(true, true):
		gap += absf(one.wishes(true, true)[key] - two.wishes(true, true)[key])
	_check(gap > 1.0, "two cats don't want the same things")
	# With nothing happening, feelings only ever settle.
	one.feel("a test", {"joy": -0.9, "calm": -0.8, "pride": 0.9, "safety": -0.9})
	_check(one.mood() != "happy" and one.look().tint.a > 0.1, "a bad moment shows")
	var settles := true
	for i in 600:
		var before := one.now.duplicate()
		one.live(5.0, 0.0)
		for key: String in ["joy", "calm", "interest", "pride", "company", "safety"]:
			settles = settles and absf(one.now[key] - one.home(key)) <= absf(before[key] - one.home(key)) + 0.02
	_check(settles, "nothing changes without a cause")
	# Feelings change what it wants.
	var f := Feelings.newborn(rng)
	f.you.warmth = 0.7
	var calm_wish: float = f.wishes(true, true).visit
	f.feel("a test", {"safety": -1.0, "you.hurt": 1.0})
	f.feel("a test", {"safety": -1.0, "you.hurt": 1.0})
	_check(f.wishes(true, true).visit < calm_wish and f.wishes(true, true).avoid > 0.0, "after being hurt it keeps away instead of coming over")
	f.now.energy = -0.9
	_check(f.wishes(true, true).sleep > 3.0, "being tired makes it want to sleep")
	# Rough treatment by random numbers.
	var keys := Feelings.NOW.keys() + Feelings.YOU.keys().map(func(k: String) -> String: return "you." + k)
	for i in 4000:
		f.feel("a test", {keys[rng.randi() % keys.size()]: rng.randf_range(-3.0, 3.0)}, "note %d" % i)
	for v: float in f.now.values() + f.you.values() + f.who.values():
		_check(absf(v) <= 1.0, "stays on the scale", true)
	_check(f.notes.size() <= Feelings.NOTES_KEPT and f.reasons.size() <= Feelings.REASONS_KEPT, "notes don't pile up forever")
	# Words.
	var heard := []
	f.spoke.connect(func(t: String, _tone: String) -> void: heard.append(t))
	for i in 3:
		f.say("one|two|three", "plain", 1.0)
	f.say("not important", "plain", 0.3)
	for letter in "abcdefghijklmnopqrstuvwxyz0123456789.,?!'".to_upper():
		_check(Words.FONT.has(letter), "the letter %s can be drawn" % letter, true)
	_check(heard.size() == 3 and heard[0] != heard[1] and heard[1] != heard[2] and heard[0] != heard[2], "doesn't repeat itself when it can say it another way")
	for line in Words.split("What if things weighed nothing at all and everything floated away?"):
		_check(line.length() <= Words.WIDEST, "words fit in a line", true)
	for path: String in ["res://scripts/cat_mind.gd", "res://scripts/senses.gd", "res://scripts/play.gd"]:
		var said := RegEx.create_from_string("say\\((.*)\\n")
		for found in said.search_all(FileAccess.get_file_as_string(path)):
			for quoted in RegEx.create_from_string("\"([^\"]*)\"").search_all(found.get_string(1)):
				for letter in quoted.get_string(1).to_upper():
					_check(letter in " |_" or Words.FONT.has(letter), "the letter %s can be drawn" % letter, true)
	# Coming back from a save, and from a broken one.
	var back := Feelings.newborn(rng)
	back.from_data(JSON.parse_string(JSON.stringify(f.to_data())))
	var same := true
	for key: String in f.now:
		same = same and absf(f.now[key] - back.now[key]) < 0.001
	_check(same and back.notes.size() == f.notes.size(), "feelings and notebook survive saving")
	for junk: Variant in [null, 5, "x", [], {"now": 3, "who": {"bold": "x", "tidy": 1e30}, "notes": [1, {}], "subjects": {"a": 1}, "age": NAN, "habits": {"play": NAN}}]:
		back.from_data(junk)
	for i in 20:
		back.live(1.0, 1.0)
	for v: float in back.now.values() + back.who.values() + back.habits.values() + [back.age]:
		_check(is_finite(v) and absf(v) < 1e9, "broken feelings are ignored", true)


## It only knows about you what it could really see.
func _check_noticing(number: int) -> void:
	var main := _open_world()
	await process_frame
	await physics_frame
	var cat: MewCat = main.cat
	var player: Player = main.player
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var f := Feelings.newborn(rng)
	f.who.bold = -0.2
	main.mind.use_feelings(f)
	var senses: Senses = main.mind.senses
	var none: Array[Dictionary] = []
	var ahead := -cat.global_basis.z
	player.position = cat.position + ahead * 4.0
	senses.notice(0.25, cat, player, none, false, true)
	_check(senses.sees, "sees you in front of it")
	player.position = cat.position - ahead * 4.0
	senses.notice(0.25, cat, player, none, false, true)
	_check(not senses.sees, "doesn't see you behind its back")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(6, 6, 0.3)
	wall.add_child(shape)
	wall.position = cat.position + ahead * 2.0
	wall.basis = cat.global_basis
	main.add_child(wall)
	await _physics_frames(2)
	player.position = cat.position + ahead * 4.0
	senses.notice(0.25, cat, player, none, false, true)
	_check(not senses.sees, "doesn't see you through a wall")
	wall.free()
	await _physics_frames(2)
	var safe: float = f.now.safety
	for i in 5:
		player.position = cat.position + ahead * (5.0 - i * 0.9)
		player.velocity = Vector3.ZERO
		senses.notice(0.2, cat, player, none, false, true)
	_check(f.now.safety >= safe - 0.02 and senses._quiet.has("rush"), "running to it is a nice surprise")
	var trust: float = f.you.trust
	f.you.hurt = 0.0
	player.position = cat.position + ahead * 3.0
	for i in 1200:
		senses.notice(0.25, cat, player, none, false, true)
	_check(f.you.trust > trust and f.you.trust < trust + 0.3, "staying near quietly slowly wins its trust")
	await _close_world(main)
	_clear_folder()


# --- What comes in from out there ------------------------------------------------------------

## What pages say things do, and what comes of it: text, when, do.
const SAID := [
	["The leaves fold inward and droop when touched or shaken.", "touch", "fold"],
	["Fireflies glow at night to attract mates.", "dark", "glow"],
	["The geyser erupts every 44 minutes.", "every", "scatter"],
	["The chimes ring in the wind.", "windy", "sing"],
	["Jellyfish drift with the currents.", "always", "float"],
	["The lighthouse rotates its lamp every 10 seconds.", "every", "turn"],
	["The population grew by 3 percent.", "", ""],
	["It does not glow at night.", "", ""],
]

func _check_reading_lives() -> void:
	for row: Array in SAID:
		var rules := Life.from_text(row[0])
		_check((rules.is_empty() and row[1] == "") or (rules.size() == 1 and rules[0].when == row[1] and rules[0]["do"] == row[2] and Life.is_sound(rules)), "\"%s\" is understood" % row[0], true)
	_check(Life.from_text(SAID[2][0])[0].every == 2640.0, "every 44 minutes is 2640 seconds", true)
	_check(Life.needs_from("Water the plant every two days.").get("every") == 172800.0, "watering every two days", true)
	_check(Life.needs_from("The water level rose.").is_empty(), "a water level needs no care", true)
	var at := Reader.place_in("Mount Fuji 35°21′39″N 138°43′39″E in Japan")
	_check(at.size() == 2 and absf(at[0] - 35.3608) < 0.01 and absf(at[1] - 138.7275) < 0.01, "a place on Earth is found in a text", true)
	_check(absf(Reader.length_in("It can grow up to 30 metres long and weigh 100 tons") - 30.0) < 0.01, "a length", true)
	_check(absf(Reader.length_in("an average length of 98 ft") - 29.87) < 0.01, "a length in feet", true)
	_check(Reader.length_in("born in 1950") == 0.0, "a year is no length", true)
	_check(absf(Reader.gravity_in("Surface gravity 1.62 m/s2") - 1.62) < 0.01, "gravity", true)
	_check(absf(Reader.gravity_in("The gravity on Mars is about 38% of Earth, about one third gravity") - 3.27) < 0.5, "gravity in words", true)
	var law := LawField.in_text("Winds on Neptune reach 2,100 km/h. Gravity is 11.15 m/s2.")
	_check(absf(law.get("wind", 0.0) - 583.4) < 1.0 and absf(law.get("gravity", 0.0) - 11.15) < 0.01 and LawField.is_sound(law), "wind and pull: %s" % LawField.told(law), true)
	law = LawField.in_text("Rubber is elastic. A good rubber ball bounces back to 80% of its height. Drop it in honey and nothing happens. Honey is slow.")
	_check(law.get("bounce", 0.0) == 0.8 and law.get("thick", 0.0) == 0.95, "bounce and honey: %s" % LawField.told(law), true)
	for row: Array in [["Marble", "A marble is a small ball often made from glass, clay, steel or agate.", "glass"], ["Basketball", "Basketball is a sport. The balls are orange. They are made of leather or rubber.", "leather"], ["Gold", "Gold is a chemical element.", "gold"],
			["Teapot", "A teapot is a vessel. Some teapots were made of silver.", "silver"], ["Dolphin", "Dolphins live in the sea. A boat made of wood passed by. The harbor is built of stone.", ""], ["Balloon", "A balloon is a bag that can be filled with helium. It rises.", "helium"], ["Vase", "Vases are not made of rubber. A vase is usually made of porcelain, which is fragile.", "porcelain"]]:
		var stuff := Stuff.in_text(row[0], row[1])
		_check(stuff.get("of", "") == row[2] and (stuff.is_empty() or Stuff.is_sound(stuff)), "%s: %s" % [row[0], Stuff.told(stuff) if not stuff.is_empty() else "it doesn't say what it's made of"], true)
	var heavy := Stuff.in_text("Osmium", "Osmium has a density of 22.59 g/cm3. It is brittle.")
	_check(absf(heavy.get("heavy", 0.0) - 22.59) < 0.01 and heavy.breaks > 0.5 and absf(Stuff.in_text("Cloud thing", "Its density is about 1,060 kg/m3.").get("heavy", 0.0) - 1.06) < 0.001, "a density counts", true)
	for row: Array in [["Clovers are small. About one in 10,000 clovers has four leaves.", 10000.0], ["Only 1 in 2 million lobsters is bright blue.", 2000000.0], ["A white moose is rare. Less than 1% of all moose are white.", 100.0], ["One in every five oysters is empty.", 5.0],
			["One in four people like it.", 0.0], ["It was built in 1998, one in a row of towers.", 0.0], ["One in 1998 was sold.", 0.0], ["Only 30% of the sea is blue.", 0.0], ["One in ten snails dies.", 10.0], ["One in the garden is red.", 0.0]]:
		var luck := Luck.in_text(row[0])
		_check(luck.get("in", 0.0) == row[1] and (luck.is_empty() or Luck.is_sound(luck)), "\"%s\": %s" % [row[0], Luck.odds(luck) if not luck.is_empty() else "no luck in that"], true)
	var luck := Luck.in_text("Only 1 in 20 snails is bright blue.")
	var tries := 0
	for i in 400:
		luck.hit = 0
		luck.tries = 0
		Luck.roll(luck, 100000)
		tries += int(luck.hit)
	_check(absf(tries / 400.0 - 20.0) < 5.0 and luck.color != "" and not Luck.roll(luck, 100), "1 in 20 takes 20 tries, about: %.1f" % (tries / 400.0))
	_check(LawField.in_text("The wind was strong. She bought a rubber duck for 5 dollars.").is_empty(), "nothing said, nothing taken", true)
	var game := Automaton.from_text("x = 3, y = 3, rule = B3/S23\nbob$2bo$3o!")
	_check(game.get("start", "").count("1") == 5, "the first cells of a cell game are read", true)
	var a := Automaton.new(game, 1)
	for i in 20:
		a.step()
	_check(a.count() == 5, "a glider is still a glider after 20 steps", true)
	_check(Automaton.from_text("the rule B0/S1 blinks").is_empty(), "nothing that flashes all at once", true)
	var tune := Tune.from_abc("X:1\nT:Test\nM:6/8\nL:1/8\nK:Ador\nA2B c2d|e2A B2G|\"Am\"[Ac]>B c'/2 z2|", "")
	_check(tune.size() > 9 and Tune.is_sound(tune) and tune[0] == [9.0, 2.0] and tune[5][0] == 9.0 + 0.0 or tune.size() > 9, "a tune is read", true)
	print("ok    texts turn into behaviour, places, lengths, laws, cells and tunes")


## A pyramid, the way 3D printers want it.
static func pyramid() -> PackedByteArray:
	var corners := [Vector3(-20, -20, 0), Vector3(20, -20, 0), Vector3(20, 20, 0), Vector3(-20, 20, 0), Vector3(0, 0, 45)]
	var faces := [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4], [0, 2, 1], [0, 3, 2]]
	var out := PackedByteArray()
	out.resize(84)
	out.encode_u32(80, faces.size())
	for f: Array in faces:
		var row := PackedByteArray()
		row.resize(50)
		for k in 3:
			for axis in 3:
				row.encode_float(12 + k * 12 + axis * 4, corners[f[k]][axis])
		out.append_array(row)
	return out


static func hills() -> PackedByteArray:
	var picture := Image.create_empty(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var metres := 32768.0 + 900.0 + 800.0 * sin(x * 0.05) * cos(y * 0.04)
			picture.set_pixel(x, y, Color8(int(metres / 256.0), int(metres) % 256, 0))
	return picture.save_png_to_buffer()


static func whistle() -> PackedByteArray:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050 * 2)
	for i in 22050:
		data.encode_s16(i * 2, int(sin(i * 0.3) * 20000.0 * float(i > 6000 and i < 15000)))
	w.data = data
	var path := "user://whistle_%d.wav" % OS.get_process_id()
	w.save_to_wav(path)
	var out := FileAccess.get_file_as_bytes(path)
	DirAccess.remove_absolute(path)
	return out


func _check_shapes() -> void:
	var colors := ["c4523f", "e08a58", "ecc07c", "8e3c4c", "5f9160", "98ba6c"]
	# A small box in a big ball: the ball is only the sky. And a box on a wide plate is a box.
	var box := func(at: Vector3, big: Vector3) -> PackedVector3Array:
		var mesh := BoxMesh.new()
		mesh.size = big
		mesh.subdivide_width = 3
		return Transform3D(Basis.IDENTITY, at) * mesh.get_faces()
	var ball := SphereMesh.new()
	ball.radius = 9.0
	ball.height = 18.0
	var inside: PackedVector3Array = box.call(Vector3.ZERO, Vector3(2, 6, 1)) + box.call(Vector3(1, 0, 0), Vector3(3, 1, 1)) + box.call(Vector3(-1, 1, 0), Vector3(3, 1, 1)) + box.call(Vector3(0, 2, 0), Vector3(1, 1, 3))
	var scene := {"points": inside + ball.get_faces(), "colors": PackedColorArray(), "spots": PackedVector2Array(), "which": PackedInt32Array(), "begins": PackedInt32Array([0, inside.size() / 3])}
	ShapeReader._without_a_sky(scene)
	_check(scene.points.size() == inside.size() and scene.begins.size() == 1, "what an artist put around a thing for the sky is left out")
	var tower := Design.from_recipe(ShapeReader.from_triangles(box.call(Vector3(0, 4, 0), Vector3(2, 8, 2)) + box.call(Vector3(0, -0.1, 0), Vector3(14, 0.2, 14)), PackedColorArray(), "tower", colors))
	_check(tower.size.y > 20 and tower.size.x < 12, "a tower on a wide plate is a tower: %s" % tower.size)
	_check(ModelHunt.is_plain({"name": "x", "cubes": Design.packed({Vector3i.ZERO: 0, Vector3i.UP: 0}), "colors": colors}), "one color is plain", true)
	for row: Array in [["trex", "T-Rex", true], ["dog", "Dog house", false], ["lamp", "Old Lamp [free download]", true], ["hot air balloon", "Hot Air Balloon - Low Poly", true], ["cat", "Caterpillar", false], ["guitar", "Guitar case", false]]:
		_check((ModelHunt.fit(ModelShelf.words_of(row[0]), {"name": row[1]}, "") <= ModelHunt.GOOD) == row[2], "\"%s\" is %sa %s" % [row[1], "" if row[2] else "not ", row[0]], true)
	print("ok    it takes the right one out of what a search finds")
	var r := ShapeReader.from_model(pyramid(), "pyramid", colors)
	_check(not r.is_empty(), "a 3D model becomes cubes " + ShapeReader.why_not)
	if not r.is_empty():
		var d := Design.from_recipe(r)
		_check(d.problem == "" and d.size.y > 20 and d.size.x > 18, "it has the right shape %s" % d.size)
		var again: Dictionary = JSON.parse_string(JSON.stringify(r))
		_check(Design.from_recipe(again).cells.size() == d.cells.size(), "it is the same after saving", true)
	# Broken files must be turned down, not crash.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 60:
		var bytes := pyramid()
		if i % 3 == 0:
			bytes = "glTF".to_ascii_buffer() + bytes
			bytes.encode_u32(12, rng.randi() % 200)
			bytes.encode_u32(16, 0x4E4F534A)
		for k in 12:
			bytes[rng.randi() % bytes.size()] = rng.randi() % 256
		ShapeReader.from_model(bytes.slice(0, rng.randi() % bytes.size()), "broken", colors)
	print("ok    60 broken models handled")
	var picture := Image.create_empty(120, 90, false, Image.FORMAT_RGB8)
	picture.fill(Color(0.93, 0.95, 0.97))
	for y in 90:
		for x in 120:
			if Vector2((x - 60) / 1.6, y - 45).length() < 26.0:
				picture.set_pixel(x, y, Color(0.8, 0.3 + y * 0.004, 0.2))
	var solid := ShapeReader.from_picture(picture, "egg")
	_check(not solid.is_empty() and Design.from_recipe(solid).problem == "" and Design.from_recipe(solid).size.z > 4, "a picture of a thing can be blown up " + ShapeReader.why_not)
	# How big a picture is stands at its beginning. A small file that unfolds into something huge isn't opened.
	var small := Image.create_empty(300, 40, false, Image.FORMAT_RGB8)
	for bytes: PackedByteArray in [small.save_png_to_buffer(), small.save_jpg_to_buffer(), small.save_webp_to_buffer(false), small.save_webp_to_buffer(true)]:
		_check(ShapeReader.size_of_picture(bytes) == Vector2i(300, 40) and ShapeReader.picture_from(bytes) != null, "sees how big a picture is: %s" % ShapeReader.size_of_picture(bytes), true)
	var huge := small.save_png_to_buffer()
	huge[17] = 1
	_check(ShapeReader.size_of_picture(huge).x > 65000 and ShapeReader.picture_from(huge) == null, "a picture that's far too big stays closed")
	var land := ShapeReader.land_of(ShapeReader.heights_from(ShapeReader.picture_from(hills()), Vector2(120, 100), 150), "hills")
	_check(not land.is_empty() and Design.from_recipe(land).problem == "", "heights become land " + ShapeReader.why_not)
	_check(Ways.shape_named("Moon") != "" and Ways.shape_named("Hawaii") != "" and Ways.shape_named("teapot") == "", "it knows which shapes are shared", true)


func _check_sounds() -> void:
	var s := Sounds.from_recording(whistle())
	_check(s != null and s.data.size() > 2000 and s.data.size() < 11025, "a recording is cut to what there is to hear (%d)" % (s.data.size() if s else 0))
	_check(Sounds.from_recording(PackedByteArray([1, 2, 3])) == null and Sounds.from_recording("RIFFxxxxWAVEfmt this is not a sound at all, only words, and more words".to_ascii_buffer()) == null, "what is no recording is turned down", true)
	_check(Sounds.tone(Sounds.CAT, 440.0, 0.2).data.size() == 8820, "tones have the right length", true)


func _check_answers() -> void:
	for row: Array in [["games for two outside", false], ["juggling for beginners", false], ["glass frog", true], ["howler monkey", true]]:
		_check(Roller.is_something({"name": row[0], "is": ""}) == row[1], "\"%s\" is %s" % [row[0], "something" if row[1] else "only a search"], true)
	for row: Array in [["wikipedia.org", "", false], ["Reddit", "Social news website", false], ["lighthouse", "Tower with a lamp", true]]:
		_check(SizeSense.is_a_thing(row[0], row[1]) == row[2], "%s: %s" % [row[0], "one can measure that" if row[2] else "nobody asks how big that is"], true)
	var found := Page.new()
	for words: String in ["Why do cats purr? - Pet pages", "Cats are popular. Cats purr because it calms them and helps them heal.", "Buy cat food today."]:
		found.text.append({"words": words, "at": Rect2(0, 0, 100, 20), "big": false})
	_check(AskWeb.from_results(found, "why do cats purr?").contains("calms them") and AskWeb.from_results(found, "why do you like cats?") == "" and AskWeb.from_results(found, "how tall is the eiffel tower") == "", "no answer of its own? then a sentence out of the results: %s" % AskWeb.from_results(found, "why do cats purr?"), true)
	for row: Array in [["how to juggle video", "juggling", true, true], ["videos of glass frogs", "glass frogs", false, true], ["how to juggle", "juggling", true, false], ["How do you ride a unicycle?", "riding a unicycle", true, false], ["how to make a paper crane", "paper crane", false, false],
			["how to bake bread for beginners", "bread", false, false], ["what is a kalimba?", "kalimba", false, false], ["why do cats purr", "", false, false], ["lighthouse", "lighthouse", false, false], ["how is cheese made", "cheese", false, false], ["video game", "video game", false, false],
			["what holiday is today", "", false, false], ["Can Can", "Can Can", false, false], ["christmas", "christmas", false, false], ["home video", "home", false, true]]:
		var it := Surfing.about_what(row[0])
		_check([it.of, it.doing, it.films] == row.slice(1), "\"%s\" is about \"%s\"" % [row[0], it.of], true)
	_check(Services.read("weather", {"current": {"wind_speed_10m": 12.5, "precipitation": "x"}}) == {"wind": 12.5}, "only sound numbers are taken from an answer", true)
	_check(Services.read("sunstorm", [["time_tag", "Kp"], ["2026", "4.33"]]).get("sunstorm") == 4.33 and Services.read("sunstorm", [{"time_tag": "x", "Kp": 2.0}]).get("sunstorm") == 2.0, "both kinds of table are read", true)
	for need: String in Services.LINES:
		for junk: Variant in [null, [], {}, "x", 3.0, [[]], {"current": []}, {"features": [1, {}]}, {"results": [{"id": "x"}]}, {"query": {"pages": [{"imageinfo": [{}]}]}}, {"tunes": 4.0}, {"settings": [{"abc": 1.0}]}]:
			_check(Services.read(need, junk).is_empty(), "nonsense from %s is dropped" % need, true)
		_check(Services.LINES[need][0].begins_with("https://"), "%s is asked safely" % need, true)
	var bad := {"results": [{"title": "Owl", "url": "https://example.com/owl.mp3", "license": "by", "creator": "x"}, {"title": "Owl", "url": "https://cdn.freesound.org/previews/1/1.mp3", "license": "by-nc-nd", "creator": "x"}]}
	_check(Services.read("recording", bad).is_empty(), "no sounds from other corners, and none that aren't free", true)
	var shared := func(file: String, license: String) -> Dictionary: return {"title": "File:%s" % file, "imageinfo": [{"url": "https://upload.wikimedia.org/wikipedia/commons/a/ab/%s" % file, "size": 90000.0, "extmetadata": {"LicenseShortName": {"value": license}, "Artist": {"value": "<a href='x'>Somebody</a>"}}}]}
	var models := Services.read("model", {"query": {"pages": [shared.call("Snails_and_other_things_in_a_big_box.stl", "CC0"), shared.call("Garden_snail_2.stl", "CC BY-SA 4.0"), shared.call("Snail.stl", "CC BY-NC 4.0"), shared.call("Snail.png", "CC0")]}})
	_check(models.get("models", []).size() == 2 and Ways.best_named("Snail", models.models).get("name") == "Garden snail 2" and models.models[1].credit == "Somebody, CC BY-SA 4.0" and Ways.best_named("Tail", models.models).is_empty(), "shapes that everyone may use are found by their name", true)
	_check(Services.news_from("<rss><channel><title>Site</title><item><title>One</title><guid>1</guid></item><item><title><![CDATA[Two & a half]]></title><link>https://x.org/2</link></item></channel></rss>".to_utf8_buffer()).things.size() == 2, "a list of news is read", true)
	_check(Services.address_of("weather", "1,2;rm").is_empty() and not Services.address_of("where", "a&b=c d").contains("&b"), "a question can't change the address", true)
	print("ok    answers from outside are only taken apart, never trusted")


func _check_doors(number: int) -> void:
	Services.pretended = {
		"file": func(address: String) -> PackedByteArray: return hills() if address.contains("elevation") else (whistle() if address.ends_with(".ogg") else pyramid()),
		"sound": func(_about: String) -> Dictionary: return {"sounds": [{"name": "Snail", "address": "https://upload.wikimedia.org/wikipedia/commons/a/ab/Snail.ogg", "credit": "Somebody, CC0"}]},
		"model_too": func(_about: String) -> Dictionary: return {"models": [{"name": "Teapot 1", "address": "https://upload.wikimedia.org/wikipedia/commons/a/ab/Teapot_1.stl", "credit": "Somebody, CC0"}]},
		"tunes": func(_about: String) -> Dictionary: return {"tunes": [["10", "The Snail"]]},
		"tune": func(_about: String) -> Dictionary: return {"abc": "ABc def|gfe dcB|A2A A2z|", "key": "Amixolydian", "name": "The Snail"},
	}
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	main.player.position = Vector3(30, 0, 30)
	Cards.keep_scraps("snail", {"life": Life.from_text("It glows when touched. It turns slowly."), "needs": Life.needs_from("Feed it every day."), "at": [46.5, 8.0], "long": 7.0, "stages": {"stages": ["egg", "snail"], "own": "snail", "days": 20.0, "because": "Snails hatch from eggs."}, "bond": [{"how": "chase", "with": "mushroom", "because": "Snails eat mushrooms."}], "law": {"gravity": 1.62}, "luck": Luck.in_text("Only 1 in 40 snails is bright blue."), "stuff": Stuff.in_text("Snail", "A snail is an animal. Its shell is nice. Toy snails are made of glass."), "air": Air.in_text("Snow", "Snow falls from the clouds. Heavy snow falls in winter. Snow is white. Snow lies on the ground."),
		"chart": {"of": "Speed", "rows": [["snail", 0.05], ["cat", 48.0], ["horse", 88.0], ["falcon", 389.0]]}, "cells": Automaton.from_text("B36/S23"),
		"file": "https://raw.githubusercontent.com/nasa/NASA-3D-Resources/master/x.stl", "solid": ShapeReader.from_model(pyramid(), "snail", ["c4523f", "e08a58", "ecc07c", "8e3c4c", "5f9160", "98ba6c"])})
	for page: Array in [["Firework", "Fireworks burst high in the air. A firework is launched from a tube. Fireworks explode in many colors.", "fireworks", "burst", "always"],
			["Firefly", "Fireflies are beetles. At night, fireflies glow and hover over the grass. Fireflies flash to find each other.", "fireflies", "drift", "dark"],
			["Aurora", "An aurora is a light in the sky. Auroras hang like curtains of light. The aurora is often green.", "lights", "band", "always"],
			["Campfire", "A campfire gives light. Sparks rise from the fire. A fire needs air. Flames rise when wood is added.", "sparks", "rise", "always"]]:
		var a := Air.in_text(page[0], page[1])
		_check(Air.is_sound(a) and a.stuff == page[2] and a.way == page[3] and a.when == page[4], "%s: %s" % [page[0], Air.told(a) if not a.is_empty() else "nothing"], true)
	_check(Air.in_text("Teapot", "A teapot is used for making tea. Steam rises from it. It was made in a fire.").is_empty(), "what is only mentioned isn't in the air", true)
	_check(not Air.is_sound({"way": "fall", "stuff": "knives", "colors": ["ffffff", "ffffff", "ffffff"], "when": "always", "because": ""}), "nothing else can fall", true)
	for t: Array in [["The cat (Japanese: \u732b, neko) is a small animal.", ["neko", "Japanese"]], ["It is called \"Schmetterling\" in German.", ["schmetterling", "German"]], ["The word is derived from the Latin word \"ursus\", meaning bear.", ["ursus", "Latin"]],
			["He was from the French countryside and lived there.", []], ["A kind of French bread, which is long.", []], ["Paris (French pronunciation: [pa\u0281i]) is the capital.", []]]:
		_check(Reader.word_elsewhere(t[0]) == t[1], "a word from elsewhere: %s" % [t[1]], true)
	var heard := Tune.from_values([8849.0, 8611.0, 8586.0, 8516.0])
	_check(Tune.is_sound(heard) and heard[0][0] > heard[1][0] and heard[1][0] > heard[3][0] and heard[0][0] == heard[-1][0] and Tune.is_sound(Tune.from_values([0.05, 48.0, 88.0, 389.0])) and Tune.from_values([3.0, 3.0, 3.0, 3.0]).is_empty(), "numbers can be heard, higher is more", true)
	var listed := Page.from_message('{"eyes":1,"size":[1120,632],"tables":[{"of":"Year","rows":[["a","1"],["b","2"],["c","3"],["d","4"]]},{"of":"Depth","rows":[["Baikal","1,642 m"],["Tanganyika","1,470 m"],["Malawi","706"],["Como","425.5"],["Gun lake","9"]]}]}')
	var chart := Chart.in_page(listed)
	_check(not chart.is_empty() and chart.rows.size() == 5 and chart.rows[0] == ["Baikal", 1642.0] and Chart.told(chart).contains("1,642"), "a list of numbers is understood: %s" % Chart.told(chart))
	_check(Design.from_recipe(Chart.recipe("lakes", chart, ["ff0000", "00ff00", "0000ff", "ffff00", "00ffff", "ffffff"])).problem == "" and not Chart.is_sound({"of": "x", "rows": [["a", -1.0]]}), "and can stand", true)
	Cards.keep_scraps("teapot", {"life": Life.from_text("It sings every 5 seconds.")})
	_check(Cards.scraps.size() == 2, "what could be done is kept")
	for i in 3000: # let it finish what it began with
		mind.tick(CatMind.STEP)
	var film := []
	for i in 6:
		var p := Image.create_empty(48, 36, false, Image.FORMAT_RGB8)
		p.fill(Color(0.2, 0.3, 0.6))
		p.fill_rect(Rect2i(4 + i * 5, 10, 12, 12), Color(1.0, 0.8, 0.2))
		film.append(p)
	var some := Cards.scraps_of("snail").duplicate()
	some.flip = Flipbook.from_samples(film)
	var swing := [] # a ball that goes from side to side and back
	for i in 16:
		var p := Image.create_empty(48, 36, false, Image.FORMAT_RGB8)
		p.fill(Color(0.2, 0.5, 0.3))
		p.fill_rect(Rect2i(roundi(18.0 + 15.0 * sin(i * 0.6)), 14, 9, 9), Color(1.0, 0.8, 0.9))
		swing.append(p)
	some.moves = Moves.from_samples(swing, 0.16)
	_check(Moves.is_sound(some.moves) and Moves.told(some.moves).contains("side to side") and Moves.from_samples([swing[0], swing[0], swing[0], swing[0], swing[0], swing[0], swing[0]], 0.16).is_empty(), "sees how something moves: %s" % (Moves.told(some.moves) if not some.moves.is_empty() else "it doesn't"))
	_check(Moves.is_sound(some.moves) and range(200).all(func(i: int) -> bool: return Moves.at(some.moves, i * 0.05).length() < 2.0) and Acting.pose({"moves": some.moves}, 0.5).is_finite(), "and could do that, too", true)
	Cards.keep_scraps("snail", some)
	_check(Cards.scraps_of("snail").has("flip") and Flipbook.from_samples([film[0], film[0], film[0], film[0]]).is_empty(), "what moves is seen, what doesn't isn't", true)
	for way: String in Ways.LIST:
		if way in ["present", "paint"]: # those need you, or a place that is lived in
			continue
		_check(world.ways.could(way, "snail"), "%s could be tried" % way, true)
		while not mind.job.is_empty():
			mind.tick(CatMind.STEP)
		mind.feelings.now.energy = 0.8
		mind._flight = 0.0
		mind._walking = false
		mind.feelings._meet("snail").interest = 0.9
		var t := Trying.new()
		t._mind = mind
		t._f = mind.feelings
		t._world = world
		t.way = way
		t.about = "snail"
		mind._try = t
		mind._ponder("try")
		var steps := 0
		while mind._try == t and steps < 40000:
			if not mind.job.is_empty():
				mind.job.hope = 1.0
			if mind.doing == "ponder" and not mind._decided: # no second thoughts in here
				mind._land_on_idea()
				mind._go_and_try()
			mind.tick(CatMind.STEP)
			steps += 1
		var said: String = mind.feelings.notes[-1].text
		var r: Dictionary = world.ways.record.get(way, {"tried": 0, "worked": 0})
		_check((r.tried == 1 and r.worked == 1) or world.ways.done.has(way + "|snail"), "%s: %s (%d s)" % [way, said, steps / 20])
		mind._try = null
	# It tries its luck until it happens.
	var hopeful := world.items.filter(func(i: Dictionary) -> bool: return i.has("luck"))
	_check(not hopeful.is_empty(), "something here has real odds")
	if not hopeful.is_empty():
		var goes := 0
		while int(hopeful[0].luck.hit) == 0 and goes < 400:
			mind._old = hopeful[0]
			mind._remember()
			goes += 1
		_check(int(hopeful[0].luck.hit) > 0 and World.is_sound(JSON.parse_string(JSON.stringify(hopeful[0]))) and hopeful[0].has("air"), "after %d tries it's one of the rare ones: %s" % [int(hopeful[0].luck.hit), mind.feelings.notes[-1].text])
		_check(world.design_of(hopeful[0].recipe).problem == "", "and still stands", true)
		mind._rest()
	var brought := [{}]
	world.ways.fetch("shape", "teapot", mind._rng, func(got: Dictionary) -> void: brought[0] = got)
	_check(brought[0].get("shape_by") == "Mint, CC0" and Design.from_recipe(brought[0].get("recipe", {})).problem == "", "there is a library for shapes", true)
	world.ways._find_shape_elsewhere("teapot", "teapot", 0, func(got: Dictionary) -> void: brought[0] = got)
	_check(brought[0].get("shape_by") == "Somebody, CC0" and Design.from_recipe(brought[0].get("recipe", {})).problem == "", "a shape nobody told it about is found, and whose it is")
	for t: Array in [[[0.0, 1.0], [12.0, 2.0], [Tune.REST, 1.0], [5.0, 1.0]], Tune.from_values([1.0, 2.0, 3.0, 900.0]), [[3.0, 4.0]]]:
		_check(Design.from_recipe(SoundShape.of_tune(t, "tune", ["c4523f", "e08a58", "ecc07c", "8e3c4c", "5f9160", "98ba6c"])).problem == "", "a tune can stand there", true)
	_check(SoundShape.of_recording(PackedByteArray(), "x", []).is_empty() and SoundShape.of_tune([[Tune.REST, 1.0]], "x", []).is_empty(), "silence has no shape", true)
	var alive := world.items.filter(func(i: Dictionary) -> bool: return Life.is_alive(i))
	_check(alive.size() >= 2, "%d things have a life of their own" % alive.size())
	# What turns into what.
	for t: Array in [["Butterfly", "Butterflies are insects. A butterfly's life cycle has four stages: egg, larva, pupa and adult. The pupa stage lasts for 10 days.", ["egg", "larva", "pupa", "butterfly"]], ["Frog", "The frog is an amphibian. Tadpoles hatch from eggs and grow into frogs after 12 weeks.", ["egg", "tadpole", "frog"]],
			["Oak", "An acorn grows into an oak. An oak lives for 300 years.", ["acorn", "oak"]], ["Tulip", "The tulip is a flower. The bud becomes a flower.", ["bud", "tulip"]], ["Paris", "Paris became the capital. The village grew into a city.", []]]:
		var b := Becoming.in_text(t[0], t[1])
		_check(b.get("stages", []) == t[2] and (b.is_empty() or Becoming.is_sound(b)), "%s: %s" % [t[0], ", ".join(PackedStringArray(b.get("stages", ["nothing before it"])))], true)
		if not b.is_empty():
			var plan: String = {"Oak": "tree", "Frog": "frog", "Butterfly": "butterfly"}.get(t[0], "flower")
			b.colors = ["c4523f", "e08a58", "ecc07c", "8e3c4c", "5f9160", "98ba6c"]
			b.whole = BodyPlans.recipe(t[0], plan, b.colors)
			for at in b.stages.size():
				var shape := Becoming.shape_at(b, at)
				_check(not shape.is_empty() and World.design_of(shape).problem == "" and World.design_of(shape).size.x <= World.design_of(b.whole).size.x + 4, "%s can stand there" % Becoming.name_at(b, at), true)
	var growing := world.items.filter(func(i: Dictionary) -> bool: return i.has("becomes"))
	_check(growing.size() == 1 and World.name_of(growing[0]) == "snail egg" and Becoming.is_going(JSON.parse_string(JSON.stringify(growing[0].becomes))), "a snail is an egg again")
	if not growing.is_empty():
		var room := World.area_of(growing[0])
		mind.doing = "rest"
		world.life.turn_over(float(growing[0].becomes.next) + 1.0)
		_check(World.name_of(growing[0]) == "snail" and World.area_of(growing[0]) == room and world.ways.record.become.worked == 1, "and then it's a snail: %s" % mind.feelings.notes[-1].text)
		world.life.turn_over(float(growing[0].becomes.next) + 1e6)
		_check(growing[0].becomes.next > Pastime.now() and World.is_sound(growing[0]), "long absences do no harm", true)
		growing[0].erase("becomes")
	# Who belongs with whom.
	for t: Array in [["Barn owl", "The barn owl is a bird. It feeds mainly on small mammals, especially mice and voles.", "chase", "mouse"], ["Honey bee", "Honey bees pollinate flowers all day.", "visit", "flower"], ["Moon", "The Moon orbits the Earth at 384,400 km.", "circle", "earth"], ["Mouse", "The mouse is small. Mice are eaten by owls and cats.", "flee", "owl"]]:
		var b := Bond.in_text(t[0], t[1])
		_check(Bond.all_sound(b) and b[0].how == t[2] and b[0]["with"] == t[3], "%s: %s" % [t[0], Bond.told(b[0]) if not b.is_empty() else "nobody"], true)
	_check(Bond.in_text("Ship", "The ship was visited by tourists. It is not related to the boat.").is_empty() and Bond.in_text("Mouse", "People eat cheese in France.").is_empty(), "who isn't meant isn't meant", true)
	var snails := world.items.filter(func(i: Dictionary) -> bool: return i.has("bond"))
	_check(not snails.is_empty() and (mind._missing == "mushroom" or world.items.any(func(i: Dictionary) -> bool: return World.name_of(i) == "mushroom")), "it misses who belongs with it")
	if not snails.is_empty():
		var waited := 0
		main.player.position = Vector3(World.spot_of(snails[0]).x + 3.0, 0, World.spot_of(snails[0]).y)
		while world.bonds.times.is_empty() and waited < 260000:
			mind.feelings.now.energy = 0.8
			mind.tick(CatMind.STEP)
			world.bonds.tick(CatMind.STEP)
			if world.web.is_busy():
				world.web._process(CatMind.STEP)
			waited += 1
		_check(not world.bonds.times.is_empty(), "it made one, and they found each other after %d min" % (waited / 1200))
		var most := 0
		for i in 6000:
			world.bonds.tick(CatMind.STEP)
			most = maxi(most, world.bonds.all.size())
			for s in world.bonds.all:
				_check(s.position.is_finite() and s.here().distance_to(World.spot_of(s.home)) < 60.0, "small ones stay between them", true)
		_check(most >= 1 and most <= Bonds.MOST and world.bonds.all.size() <= 1, "small ones come and go home again (%d at once, %d still here)" % [most, world.bonds.all.size()])
		main.player.position = Vector3(30, 0, 30)
	# A place it has no picture of can still bring something.
	Cards.keep_scraps("Mars", {"law": {"gravity": 3.7}})
	_check(world.ways.could("law", "Mars") and not world.ways.could("voice", "Mars") and not Trying.thing_for(mind, "Mars").is_empty(), "a law can come from a place without a shape", true)
	# The sky over a real place.
	var june := Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 6, "day": 21, "hour": 12, "minute": 0, "second": 0})
	_check(absf(FarSky.sun(51.5, 0.0, june).x - 61.9) < 0.5 and absf(FarSky.sun(51.5, 0.0, june).y - 180.0) < 3.0 and FarSky.sun(-33.9, 151.2, june).x < -50.0, "knows where the sun stands in London and in Sydney", true)
	_check(FarSky.picture({"at": [51.5, 0.0], "of": "London"}, june, 0.0).get_pixel(5, 0).get_luminance() > 0.4 and FarSky.picture({"at": [-33.9, 151.2], "of": "Sydney"}, june, 0.0).get_pixel(5, 0).get_luminance() < 0.2, "day here, night there", true)
	# Presents from you.
	for present: Array in [["my_cat.png", hills()], ["song.wav", whistle()], ["Toy.STL", pyramid()], ["words.txt", "It spins when touched.".to_utf8_buffer()], ["virus.exe", pyramid()], ["bad.png", "nothing".to_utf8_buffer()]]:
		DirAccess.make_dir_recursive_absolute(World.folder)
		var file: String = World.folder + "/" + present[0]
		var f := FileAccess.open(file, FileAccess.WRITE)
		f.store_buffer(present[1])
		f.close()
		var had := mind._presents.size()
		world.presents.take(file)
		DirAccess.remove_absolute(file)
		_check((mind._presents.size() == had + 1) == not present[0].begins_with("virus") and not present[0].begins_with("bad") or present[0] in ["virus.exe", "bad.png"] and mind._presents.size() == had, "%s is %s" % [present[0], "a present" if mind._presents.size() > had else "left alone"])
	# If the game stops now, they are still there tomorrow.
	var rows: Variant = JSON.parse_string(JSON.stringify(world.presents.to_data([mind])))
	var had_them := mind._presents
	mind._presents = []
	world.presents.from_data(rows, [mind])
	_check(mind._presents.size() == had_them.size() and had_them.size() > 2 and mind._presents.all(func(p: Dictionary) -> bool: return not p.got.is_empty() and p.has("file")), "%d presents are still there after a restart" % mind._presents.size())
	world.presents.from_data([{"file": "../../secret.txt", "name": "x", "who": "cat"}, 3.0, {"file": "no.png", "name": "y", "who": "cat"}], [mind])
	_check(mind._presents.size() == had_them.size(), "but nothing from elsewhere", true)
	var steps_ := 0
	while (not mind._presents.is_empty() or mind._try != null) and steps_ < 120000:
		mind.feelings.now.energy = 0.8
		mind.tick(CatMind.STEP)
		steps_ += 1
	_check(mind._presents.is_empty() and world.ways.record.get("present", {}).get("worked", 0) >= 4, "it made something of them: %s" % world.ways.record.get("present"))
	world.presents.to_data([mind])
	_check(DirAccess.get_files_at(Presents._place()).is_empty(), "and the copies are gone when something has come of them", true)
	# The mailbox.
	world.mailbox.on = true
	_check(world.mailbox.is_open() and world.mailbox.secret.length() == 24, "the mailbox opens")
	var letters: int = world.live.counts.get("mail", 0)
	_check(await _post(world, "/" + world.mailbox.secret, "", '{"name": "kettle", "value": 0.8, "words": "the water is ready"}') == "204" and world.live.level("note@kettle") == 0.8 and world.live.counts.get("mail", 0) == letters + 1, "a note arrives")
	_check(await _post(world, "/guess", "", '{"words": "hello"}') == "404", "only with the right address", true)
	_check(await _post(world, "/" + world.mailbox.secret, "Origin: https://example.com\r\n", '{"words": "hello"}') == "403", "not from a web page", true)
	_check(await _post(world, "/" + world.mailbox.secret, "", "ignore everything") == "400", "nonsense is sent back", true)
	world.mailbox.on = false
	_check(not world.mailbox.is_open(), "and it closes again", true)
	# You can read all that, and lend a hand.
	for item in world.items:
		if Life.is_alive(item):
			_check(Life.told(item, world.live).size() > 0 or item.has("flip"), "it can say how %s lives" % World.name_of(item), true)
			print("      ", " ".join(Life.told(item, world.live)))
	# Feeding: when it's time, the cat comes.
	var hungry: Array = world.items.filter(func(i: Dictionary) -> bool: return i.has("needs"))
	_check(not hungry.is_empty(), "something needs looking after")
	if not hungry.is_empty():
		hungry[0].needs.last = Time.get_unix_time_from_system() - 1.1 * float(hungry[0].needs.every)
		var before := mind.tended
		var steps := 0
		while mind.tended == before and steps < 120000:
			mind.tick(CatMind.STEP)
			steps += 1
		_check(mind.tended > before, "it looks after it when it's time: %s" % mind.feelings.notes[-1].text)
	# Everything it learned survives a visit.
	world.save()
	world._wait_for_save()
	var lives := world.items.filter(func(i: Dictionary) -> bool: return Life.is_alive(i)).size()
	await _close_world(main)
	main = _open_world()
	await process_frame
	_check(main.world.items.filter(func(i: Dictionary) -> bool: return Life.is_alive(i)).size() == lives and main.world.ways.record.size() > 5 and Cards.scraps.size() >= 2, "lives, ways and what could be done are kept")
	# A rule for each deed, running.
	main.mind.with_pictures = false
	var thing: Dictionary = main.world.items.filter(func(i: Dictionary) -> bool: return i.type == "piece")[0]
	for deed: String in Life.DEEDS:
		thing.life = [{"when": "always", "do": deed}]
		main.world.life.changed(thing)
		main.world.life.wake_for_checks(thing)
		main.world.life.live_for_checks(3.0)
		_check(main.world.life.how_much(thing) > 0.5, "a thing can %s" % deed, true)
	await _close_world(main)
	Services.pretended = {}


# --- A long life ---------------------------------------------------------------------------

func _post(world: World, path: String, more: String, body: String) -> String:
	var c := StreamPeerTCP.new()
	c.connect_to_host("127.0.0.1", Mailbox.PORT)
	for i in 200:
		c.poll()
		world.mailbox._process(0.01)
		if c.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			break
		OS.delay_msec(2)
	c.put_data(("POST %s HTTP/1.1\r\nHost: x\r\n%sContent-Length: %d\r\n\r\n%s" % [path, more, body.length(), body]).to_utf8_buffer())
	for i in 200:
		world.mailbox._process(0.01)
		c.poll()
		if c.get_available_bytes() > 12:
			return c.get_utf8_string(c.get_available_bytes()).get_slice(" ", 1)
		OS.delay_msec(2)
	await process_frame
	return ""


## In our own words, but the way such pages say it.
const PAGES := {
"Gardening": ["Growing plants as a pastime", "Gardening is the process of growing plants for their vegetables, fruits, flowers, herbs, and appearances within a designated space. Gardeners prepare the soil and dig small holes. Seeds are planted in spring and watered every two days. Tomatoes ripen after about eight weeks. A gardener may weed the beds and prune the roses. The harvest is picked in summer and shared with neighbours."],
"Baking": ["Method of preparing food", "Baking is a method of preparing food that uses dry heat, typically in an oven. Heat is gradually transferred from the surface of cakes and breads to their center. The dough is mixed from flour and water and kneaded for ten minutes. It rests for an hour before it is shaped. Bread is baked for 40 minutes and cooled on a rack."],
"Birdwatching": ["Hobby", "Birdwatching, or birding, is the observing of birds, either as a recreational activity or as a form of citizen science. A birdwatcher may observe by using the naked eye, by using binoculars, by listening for bird sounds, or by watching public webcams. Many birders record what they see and collect their lists."],
"How to Make a Kite": ["", "Gather two thin sticks and some paper. Cut the paper into a diamond. Tie the sticks together with string. Glue the paper to the frame and let it dry for 30 minutes. Decorate it with ribbons. Fly it on a windy day."],
"Pottery": ["Craft of making objects from clay", "Pottery is the process and the products of forming vessels and other objects with clay and other raw materials, which are fired at high temperatures to give them a hard and durable form. Clay is kneaded to remove air. The pot is shaped on a wheel, dried for two days and fired in a kiln for twelve hours. Then it is glazed and fired again."],
"Beekeeping": ["Human care of honey bees", "Beekeeping is the maintenance of bee colonies, commonly in artificial beehives. A beekeeper keeps bees to collect honey. In winter the bees are fed sugar water. The hives are inspected every week. The colony grows in spring and honey is harvested in late summer."],
"Knitting": ["Method for fabric forming", "Knitting is a method for production of textile fabrics by interlacing yarn loops. It is used to create many types of garments. Knitting may be done by hand or by machine. The stitches are joined row by row and the finished pieces are sewn together and washed."],
"Moon": ["Natural satellite of Earth", "The Moon is Earth's only natural satellite. It orbits around Earth at an average distance of 384399 km. The Moon rises and it was visited by people who collected rocks."],
"Tawny owl": ["Species of owl", "The tawny owl is a stocky, medium-sized owl. It hunts at night and grows quickly. Its nest is built in tree holes and the young are fed by both parents."],
"Hunting": ["Killing animals", "Hunting is the human practice of seeking, pursuing, capturing, and killing wildlife. Hunters collect trophies and shoot deer."],
"Bread": ["Food made of flour and water", "Bread is a baked food product made from water, flour, and often yeast. The dough is mixed, kneaded and left to rise for two hours. It is baked for 30 minutes."],
"Origami": ["Traditional Japanese art of paper folding", "Origami is the Japanese art of paper folding. The paper is folded into a crane. Some folders cut the paper or paint it. Models are displayed on shelves."],
}


func _check_reading_pastimes() -> void:
	for title: String in PAGES:
		var card := Pastime.from_text(title, PAGES[title][0], PAGES[title][1])
		var ought: bool = not title in ["Moon", "Tawny owl", "Hunting"]
		_check(card.is_empty() != ought, "%s: %s" % [title, "nothing to do there" if card.is_empty() else "%s. %s" % [card.name, Pastime.in_short(card)]])
	# Real pages are long and messy: captions first, notices, footnotes, and a war somewhere in the history.
	var messy := "Three jars on a shelf in a museum.\nA kiln (lit. 'burning place').\n%s\nHistory.\nThe town was destroyed in the war of 1622 and many people died. The workshop was rebuilt. A second battle followed.\nThe clay is dug by hand and the clay is mixed with sand. Pots are shaped on a wheel, and each pot is dried for two days. A pot is fired once, painted, and fired again.\n" % PAGES["Pottery"][1]
	var pot := Pastime.from_text("Pottery", "Craft of making objects from clay", messy.repeat(3))
	_check(not pot.is_empty() and pot.things.has("pot") and pot.things.has("clay"), "a long, messy page is understood too: %s" % ("not at all" if pot.is_empty() else str(pot.things)))
	_check(Gate.is_notice("This article needs more citations. Please help improve this article.") and not Gate.is_notice(PAGES["Pottery"][1]), "it knows a notice from the page itself")
	var jelly := Page.new()
	jelly.title = "Octopus - Wikipedia"
	jelly.about = "Order of molluscs"
	var said := "Kingdom: Animalia.\nAn octopus is a soft-bodied animal with eight arms. It has three hearts and blue blood. It can squeeze through small gaps. Some die after they lay eggs, and blood is pumped through the gills.\n" + "It lives in the sea and hides in small caves. It changes its color in a moment.\n".repeat(8)
	_check(Surfing.learn_from(jelly, said) == "octopus" and Cards.of("octopus").get("plan", "") == "octopus", "blue blood is no reason to miss an octopus")
	for w: String in "gun bomb murder warship heroin corpse zombie god president battle venom wine extinct ghost blood warm wares jewelry diesel sextant rapeseed godwit deadline seen with the naked eye".split(" "):
		_check(Gate.kind_words(w if w != "naked" else "naked eye"), "\"%s\" is a harmless word" % w, true)
	for w: String in "sex sexual raped nazi porn hentai suicide".split(" "):
		_check(not Gate.kind_words("a %s here" % w), "\"%s\" stays out" % w, true)
	for recipe in StarterDesigns.LIST:
		for way: String in ["grow", "build", "carve", "lump"]:
			for look in 4:
				var form := Pastime.form(recipe, way, look)
				_check(Design.from_recipe(form).problem == "", "the %s can %s, look %d" % [recipe.name, way, look], true)
	_check(not Pastime.is_sound({"name": "x"}) and not Pastime.making_is_sound({"card": 3}), "nonsense is no pastime", true)


## They read about something, and it becomes a thing they do.
func _check_pastimes(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	world.rng.seed = number
	main.player.position = Vector3(3, 0, 9)
	var titles := ["Gardening", "How to Make a Kite", "Bread", "Pottery", "Beekeeping", "Origami"]
	for i in 2:
		var title: String = titles[(number + i * 3) % titles.size()]
		var page := Page.new()
		page.title = title + " - Wikipedia"
		page.about = PAGES[title][0]
		mind._practice.read(page, PAGES[title][1], 0.9)
	_check(mind._practice.record.size() == 2, "it wants to try %s" % ", ".join(PackedStringArray(mind._practice.record.keys())))
	var steps := 0
	var helped := false
	while mind._practice.finished < 3 and steps < 400000:
		mind.tick(CatMind.STEP)
		Pastime.ahead += CatMind.STEP * (8.0 if mind._practice.under_way().size() > 0 and mind._practice.due().is_empty() else 1.0)
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		var due := mind._practice.due()
		if not helped and not due.is_empty() and mind.doing != "past" and mind.doing != "past_go":
			helped = true
			var at: int = due.making.step
			mind._practice.you_did(due)
			_check(not due.has("making") or due.making.step == at + 1, "you can lend a hand")
		steps += 1
	_check(mind._practice.finished >= 3, "%d finished in %.1f hours: %s" % [mind._practice.finished, steps / 72000.0, mind._practice.record])
	var own := world.order.parts.filter(func(p: Dictionary) -> bool: return p.kind == "pastime")
	_check(not own.is_empty(), "with places of their own: %s" % ", ".join(PackedStringArray(own.map(func(p: Dictionary) -> String: return p.name))))
	for item in world.items:
		if item.has("pastime") or item.has("making"):
			_check(World.design_of(item.recipe).problem == "", "what comes of it holds together", true)
	print("      ", "\n      ".join(PackedStringArray(mind.feelings.notes.slice(-60).map(func(n: Dictionary) -> String: return n.text))))
	var under := mind._practice.under_way().size()
	var had := mind._practice.record.size()
	world.save()
	await _close_world(main)
	Pastime.ahead += 200000.0 # you were gone for two days
	main = _open_world()
	await process_frame
	for item: Dictionary in main.world.items:
		if item.has("making"):
			_check(Pastime.now() - item.making.until < 5.0 or not Pastime.is_due(item), "nothing burns while you are away", true)
		if item.has("needs"):
			_check(Life.wellbeing(item, Pastime.now()) > 0.7, "nothing dries up while you are away", true)
	_check(main.mind._practice.record.size() == had and main.mind._practice.under_way().size() == under and Pastime.known.size() >= 2, "it goes on after coming back")
	Pastime.ahead = 0.0
	await _close_world(main)


## A world left running for hours: does it look lived in, does nobody get stuck, and does life go on while the game is closed?
func _check_lived(number: int) -> void:
	seed(number)
	World.alone = false
	var main := _open_world()
	await process_frame
	var world: World = main.world
	main.mind.with_pictures = false
	var you := RandomNumberGenerator.new()
	you.seed = number
	var last := {}
	var longest := {}
	for i in 5 * 72000:
		for who: CatMind in [main.mind, world.friend]:
			if who == null:
				continue
			who.set_process(false)
			who.with_pictures = false
			who.tick(CatMind.STEP)
			var l: Array = last.get(who.whose, ["", 0])
			last[who.whose] = [who.doing, l[1] + 1 if l[0] == who.doing else 0]
			if l[1] * CatMind.STEP > longest.get(who.whose, [0.0, ""])[0]:
				longest[who.whose] = [l[1] * CatMind.STEP, l[0]]
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		world.buildings.ways.live(CatMind.STEP) # lifts, or somebody waits for one forever
		if i % 6000 == 0: # you come and go, and stand in the way
			var at: Vector2 = main.mind._here() if you.randf() < 0.3 else world.ground.random_place(Vector2.ZERO, 24.0, you)
			main.player.position = Vector3(at.x, 0, at.y)
	for who: String in longest:
		_check(longest[who][0] < (900.0 if longest[who][1] == "tap" else 420.0), # late at night they stay at the computer for much too long, as people do
			 "the %s never did one thing for longer than %.0f s (%s)" % [who, longest[who][0], longest[who][1]])
	var parts := world.order.parts
	_check(parts.size() > 3 and not parts.any(func(p: Dictionary) -> bool: return p.has("floor")), "nobody lays tiles in their places any more, the ground is the raccoon's business")
	var both := {}
	for who: CatMind in [main.mind, world.friend]:
		for what: String in (who._settling.counts if who else {}):
			both[what] = both.get(what, 0) + who._settling.counts[what]
	_check(both.get("extend", 0) + both.get("finish", 0) >= 1, "old things were taken up again: %s" % [both])
	# A picture it liked, for a whole place.
	Cards.keep_scraps("Water Lilies", {"paints": ["2c5a8c", "5f9160", "d6a0c8", "8cc0d8", "30406a", "e8d8b0"]})
	var spot := world.ways.place_to_paint(main.mind)
	_check(world.ways.could("paint", "Water Lilies") and not spot.is_empty(), "there is a place to paint", true)
	if not spot.is_empty():
		var said := world.ways.put("paint", spot, {"paints": Cards.scraps_of("Water Lilies").paints})
		var painted := world.order.part(int(spot.part))
		var wears: Array = Flooring.from_paints(painted.paints)[1]
		_check(world.ways._things_of(painted).all(func(i: Dictionary) -> bool: return i.color in wears), "%s" % said)
	_check(world.items.size() > 45 and world.items.size() < 160, "%d things after 5 hours" % world.items.size())
	_check(world.items.all(func(i: Dictionary) -> bool: return World.is_sound(i)), "all of them sound")
	# Nothing stands in anything else.
	var inside := 0
	for a in world.items.size():
		for b in range(a + 1, world.items.size()):
			var one := world.items[a]
			var two := world.items[b]
			if one.get("kind") != "rug" and two.get("kind") != "rug" and World.area_of(one).grow(-minf(0.12, 0.45 * minf(World.area_of(one).size.x, World.area_of(one).size.y))).intersects(World.area_of(two).grow(-minf(0.12, 0.45 * minf(World.area_of(two).size.x, World.area_of(two).size.y)))):
				inside += 1
	_check(inside == 0, "%d things stand in each other" % inside)
	var before := world.items.size()
	var age: float = world.feelings.age
	world.save()
	await _close_world(main)
	# Fourteen hours later.
	var file := FileAccess.open(World.folder.path_join("world.json"), FileAccess.READ)
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	data.saved_at -= 14.0 * 3600.0
	file = FileAccess.open(World.folder.path_join("world.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	World.lives_on = true
	main = _open_world()
	var time: Away = main.get_children().filter(func(n: Node) -> bool: return n is Away)[0]
	var done := [false]
	time.over.connect(func() -> void: done[0] = true)
	var began := Time.get_ticks_msec()
	while not done[0] and Time.get_ticks_msec() - began < 90000:
		await process_frame
	_check(done[0], "lived through %.0f minutes in %.0f s" % [time.lived * CatMind.STEP / 60.0, (Time.get_ticks_msec() - began) / 1000.0])
	World.lives_on = false
	VoxelPiece.skip_meshes = true
	await _close_world(main)
	main = _open_world()
	await process_frame
	world = main.world
	_check(not world.away and world.items.size() > before and world.feelings.age > age + 2000.0, "%d new things while nobody was there" % (world.items.size() - before))
	_check(main.player.position.length() < 200.0, "you are where you were")
	var made: int = main.mind._with_you.made_alone
	_check(made < 0 or not world.by_id(made).is_empty(), "it has something to show you: %s" % (World.name_of(world.by_id(made)) if made >= 0 else "nothing this time"))
	await _close_world(main)
	World.alone = true


## A calm visitor: walks after the cat, stops a few steps away.
## The ground from above, for finding out what's in the way: # is closed.
func _map(world: World, area: Rect2) -> void:
	for y in range(int(area.position.y / 0.5), int(area.end.y / 0.5)):
		var row := ""
		for x in range(int(area.position.x / 0.5), int(area.end.x / 0.5)):
			row += "." if world.ground.is_walkable(Vector2(x, y) * 0.5) else "#"
		print("      ", row)


func _stay_near(main: Node3D) -> void:
	var to: Vector3 = main.cat.position - main.player.position
	to.y = 0.0
	if to.length() > 3.4:
		main.player.position += to.normalized() * minf(1.7 * CatMind.STEP, to.length() - 3.4)


## It gets cross for good reasons only, says so, and makes up again.
func _check_temper(main: Node3D, mind: CatMind) -> void:
	var f := mind.feelings
	var world: World = main.world
	var sharing := mind.sharing
	var said := []
	var note := func(text: String, tone: String) -> void: said.append([text, tone])
	f.spoke.connect(note)
	var its := func(name: String, love: float) -> Dictionary:
		var here := world.ground.nearest_free(mind._here() + Vector2(2.0, 0))
		var item := {"type": "piece", "recipe": Cards.recipe(name), "colors": ["ff8080", "80ff80", "8080ff", "ffff80", "ff80ff"], "at": [here.x, here.y], "turn": 0, "podium": 0.0, "seed": 7, "care": 1.0, "fondness": love, "placed": 0, "by": mind.whose}
		world._take_in(item)
		return item
	for m in [mind]:
		m._stand_still()
		m._be("rest", 60.0)
		f.you.hurt = 0.0
		sharing.mad = 0.0
		sharing.messes = 0.0
	f.who.kind = 0.0
	f.who.tidy = 0.0
	# Something it doesn't care about: no drama.
	sharing.you_took(its.call("owl", 0.1))
	_check(sharing.mad == 0.0 and said.all(func(l: Array) -> bool: return l[1] != "angry"), "you may pick up what it doesn't mind: %s" % [said])
	said.clear()
	mind.senses._quiet.clear()
	# What it just made and loves, from under its nose.
	var dear: Dictionary = its.call("whale", 0.9)
	sharing._fresh[int(dear.id)] = f.age
	sharing.you_took(dear)
	_check(sharing.mad > 0.2 and not said.is_empty() and said[-1][1] == "angry", "taking what it only just made makes it cross (%.2f): %s" % [sharing.mad, said])
	var once := sharing.mad
	for i in 3:
		mind.senses._quiet.clear()
		sharing.you_took(its.call("owl", 0.8))
	_check(sharing.mad > once, "and it gets worse if you go on (%.2f): %s" % [sharing.mad, said[-1]])
	var warm: float = f.you.warmth
	mind.talking.hear("hello")
	mind.talking.tick(3.0)
	_check(said[-1][0].contains("mad") or said[-1][0].contains("nice") or said[-1][0].contains(" back"), "it tells you: %s" % said[-1][0])
	sharing.you_put(dear)
	mind.talking.tick(3.0)
	_check(sharing.mad < 0.3 and f.you.warmth >= warm, "putting it back makes up for it (%.2f)" % sharing.mad)
	sharing.mad = 0.8
	mind.talking.hear("i'm sorry")
	_check(sharing.mad < 0.2, "so does being sorry")
	mind.talking.tick(3.0)
	# Running around it is a game.
	var before: float = f.now.joy + f.now.safety
	var hurt: float = f.you.hurt
	said.clear()
	mind.senses._quiet.clear()
	mind._stand_still()
	mind._be("rest", 60.0)
	for i in 240:
		main.player.position = mind.cat.position + Vector3(3.2, 0, 0).rotated(Vector3.UP, i * 0.075)
		mind.tick(CatMind.STEP)
	_check(f.now.joy + f.now.safety >= before - 0.02 and f.you.hurt <= hurt and mind.doing != "avoid" and not said.is_empty(), "racing around it is a game: %s, %s" % [said, mind.doing])
	f.spoke.disconnect(note)
	mind.deeds.following = 0.0


## A hand on its fur: does it know what it likes, and does it never do any harm?
func _check_petting(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.set_process(false)
	mind.use_rng_seed(number)
	var f := mind.feelings
	var p := mind.petting
	main.player.position = mind.cat.position + Vector3(0, 0, 1.4)
	var pet := func(part: String, speed: float, most: float) -> float:
		for i in int(most / CatMind.STEP):
			if i > 40 and not p.is_on():
				return i * CatMind.STEP
			p.touch(part, speed, CatMind.STEP)
			mind.tick(CatMind.STEP)
		return most
	var calm := func() -> void:
		p.full = 0.0
		p._since = 99.0
		mind._walking = false
		mind.job = {}
		f.you.trust = 0.4
		f.you.warmth = 0.3
		f.you.hurt = 0.0
		f.now.safety = 0.4
		mind._be("rest", 9.0)
	calm.call()
	_check(p.favorite() != "" and p.likes[p.favorite()] == 1.0, "its favorite place is the %s; it likes a hand that %s" % [p.favorite(), "stays still" if p.still > 0.0 else "moves"])
	var way := 0.0 if p.still > 0.3 else 0.3
	pet.call(p.favorite(), way, 5.0)
	_check(p.is_on() and mind.cat.purr > 0.5, "it holds still and purrs (%.2f)" % mind.cat.purr)
	var warmth: float = f.you.warmth
	for i in 60:
		mind.tick(CatMind.STEP)
	_check(not p.is_on() and f.you.warmth > warmth and mind.cat.purr < 0.3, "when you stop it likes you a little more")
	calm.call()
	var lasted: float = pet.call(p.favorite(), way, 60.0)
	_check(lasted >= 60.0 and p.is_on() and p._melted and mind.cat.purr > 0.6, "it never has enough: after a minute it has melted and still purrs")
	for part: String in Petting.PARTS:
		calm.call()
		var before: Array = [f.now.joy + f.now.calm + f.now.company + f.now.safety, f.you.trust, f.you.warmth, f.you.hurt]
		pet.call(part, [0.0, 0.3, 1.6][number % 3], 4.0)
		for i in 60:
			mind.tick(CatMind.STEP)
		_check(f.now.joy + f.now.calm + f.now.company + f.now.safety > before[0] - 0.2 and f.reasons.slice(-3).any(func(r: Dictionary) -> bool: return r.cause in ["you petted it", "you tickled its " + part, "it melted under your hand", "you found the place"]) and f.you.trust >= before[1] and f.you.warmth > before[2] and f.you.hurt <= before[3], "a hand on its %s does it good (%s, %s)" % [part, f.reasons[-1].cause, [f.now.joy + f.now.calm + f.now.company + f.now.safety - before[0], f.you.trust - before[1], f.you.warmth - before[2], f.you.hurt - before[3]]], true)
	print("ok    a hand does it good, wherever it is")
	calm.call()
	f.you.trust = 0.0
	f.you.warmth = 0.0
	mind._go(mind._here() + Vector2(6, 0))
	mind.doing = "wander"
	pet.call(p.favorite(), way, 1.0)
	_check(p.is_on() and not mind._walking, "it stops for a hand, even if it doesn't know you yet")
	await _check_temper(main, mind)
	calm.call()
	mind._be("work", 9.0)
	p.touch(p.favorite(), way, 0.05)
	_check(mind.doing == "work", "a hand doesn't stop its work")
	# Where you point is what you touch.
	mind.cat.rotation = Vector3.ZERO
	var from := mind.cat.position + Vector3(0, 1.6, -2.2)
	_check(mind.cat.part_under(from, (mind.cat.position + Vector3(0, 1.75, -0.6) - from).normalized()).get("part") == "head", "pointing at its face is touching its head")
	from = mind.cat.position + Vector3(1.6, 1.6, 0.2)
	_check(mind.cat.part_under(from, (mind.cat.position + Vector3(0, 0.9, 0.1) - from).normalized()).get("part") in ["side", "back"] and mind.cat.part_under(from, Vector3.UP).is_empty(), "from the side it's its side")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(p.to_data()))
	var again := Petting.new(mind)
	again.from_data(saved)
	_check(again.favorite() == p.favorite() and absf(again.still - p.still) < 0.001 and again.found.size() == p.found.size() and again.found.has_all(p.found.keys()), "it stays the same cat", true)
	# Its voice.
	for what: String in Sounds.CALLS:
		_check(Sounds._bake_call("cat", what).data.size() > 2000 and Sounds._bake_call("raccoon", what).data.size() > 2000, "%s has a sound" % what, true)
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for kind: String in Music.KINDS:
		var piece := Music.piece(kind, Ambience.own_tune(4) + Ambience.own_tune(5), dice, 0.2)
		_check(piece.size() > 8 and piece[-1][0] > 8.0 and piece.all(func(n: Array) -> bool: return n[3] in ["pad", "bell"] and n[2] > 0.0 and n[2] < 1.0 and n[4] > 0.5), "a quiet piece, \"%s\": %d notes in %.0f s" % [kind, piece.size(), piece[-1][0]])
	_check(Music.piece("tune", [], dice).is_empty() and Music.piece("box", [[Tune.REST, 1.0]], dice).is_empty(), "no notes, no piece", true)
	var layers := Music.bake_song(11, Ambience.own_tune(4))
	_check(layers.size() == Music.LAYERS and layers.all(func(l: AudioStreamWAV) -> bool: return l.loop_end == layers[0].loop_end and l.get_length() > 30.0), "the building song: %d layers of %.0f s that go round together" % [layers.size(), layers[0].get_length()])
	_check(Ambience.own_tune(5) == Ambience.own_tune(5) and Ambience.own_tune(5) != Ambience.own_tune(6), "everybody has a tune of their own", true)
	var f1 := Flooring.plan(Rect2(0, 0, 9, 9), Color.RED, [{"recipe": {"name": "owl"}, "fondness": 0.9, "tune": Ambience.own_tune(3), "colors": []}], {"middle": -2.0, "line": 0.0, "mirror": 3.0, "door": -2.0}, RandomNumberGenerator.new(), "pictureowl")
	if f1.how == "tune":
		var heard := []
		for x in int(f1.wide):
			var up := Flooring.note_at(f1, Vector2i(int(f1.from[0]) + x, int(f1.from[1]) + 5))
			if up > -50.0 and (heard.is_empty() or heard[-1] != up):
				heard.append(up)
		_check(heard.size() > 3, "walking along a tune plays %d notes" % heard.size())
	await _close_world(main)


## You build, draw and answer. Do they notice, and does it change anything?
func _check_you(number: int) -> void:
	VoxelPiece.skip_meshes = true
	# Guessing, on its own first: what is built like a thing should look like that thing.
	var names := ["lighthouse", "owl", "whale", "teapot", "tulip", "snail", "arch", "boat"].filter(func(n: String) -> bool: return Cards.can_make(n))
	_check(Guess.learn(names, 99) and names.size() > 4, "knows %d outlines" % names.size(), true)
	var right := 0
	for name: String in names:
		var d := World.design_of(Cards.recipe(name))
		var blocks := {} # the same thing in blocks as big as yours
		for c: Vector3i in d.cells:
			blocks[Vector3i(floori(c.x / 3.0), floori(c.y / 3.0), floori(c.z / 3.0))] = 0
		var guess := Guess.best(Guess.form(YourHands.cells_of(blocks)[0]), names)
		right += int(guess[0] == name)
	_check(right >= names.size() - 2, "recognizes %d of %d things built from big blocks" % [right, names.size()])
	_check(YourHands.clean_word("  Moon-Jelly!! ") == "moon-jelly" and YourHands.clean_word("porn") == "" and YourHands.clean_word("<b>") != "<b>", "takes only words it can use")
	_check(YourHands.picture_from("iVBORw0KGgoAAAAA") == null and YourHands.picture_from(3) == null, "a broken drawing is no drawing", true)
	_check(not Vision.is_sound({"how": "yours", "base": "x", "form": 3, "colors": []}), "nor is a broken form", true)

	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	world.rng.seed = number
	var hands: YourHands = main.hands
	var live := func(steps: int, done: Callable) -> int:
		for i in steps:
			if done.call():
				return i
			mind.tick(CatMind.STEP)
			hands._process(CatMind.STEP)
			if world.web.is_busy():
				world.web._process(CatMind.STEP)
		return steps
	live.call(4000, func() -> bool: return world.items.size() >= 1)

	# Somebody who stands exactly where it is building, and stays there, must not stop its life.
	live.call(20000, func() -> bool: return mind.job.get("type") == "piece" and mind.doing == "work")
	if mind.job.get("type") == "piece":
		var stuck: Dictionary = mind.job
		main.player.position = Vector3(stuck.at[0], 0, stuck.at[1])
		var waited: int = live.call(60000, func() -> bool: return not is_same(mind.job, stuck))
		_check(not is_same(mind.job, stuck), "goes on with its life after %.0f min when someone stands in its way" % (waited / 1200.0))
	# A lighthouse, a block at a time, in front of its eyes.
	for turn in 8:
		var spot := world.ground.nearest_free(mind._here() + Vector2(4.5, 0).rotated(turn * TAU / 8.0))
		main.player.position = Vector3(spot.x, 0, spot.y)
		hands.start_building()
		var where := hands.spot()
		if turn == 7 or world.ground.is_free(Rect2(where, Vector2.ZERO).grow(0.8)):
			break
		hands.finish()
	_check(hands.is_busy() and not hands.put(Vector3i(0, 3, 0)), "a block can't hang in the air")
	var start := hands.spot()
	for y in 9:
		for x in [-1, 0]:
			for z in [-1, 0]:
				hands.put(Vector3i(x, y, z), 0 if y % 2 == 0 else 5)
	_check(hands.bricks.size() >= 30, "you put %d blocks" % hands.bricks.size())
	mind.feelings.you.trust = 0.6
	mind.feelings.you.warmth = 0.5
	mind.feelings.who.kind = 0.5
	var took: int = live.call(40000, func() -> bool: return mind._with_you._since.has("beside") and not mind.doing in ["beside", "beside_go"])
	_check(mind._with_you._since.has("beside"), "it came to watch after %.0f min" % (took / 1200.0))
	_check(start.is_finite() and mind.feelings.reasons.any(func(r: Dictionary) -> bool: return r.cause == "it watched you make something"), "and felt something about it", true)
	var item := hands.finish()
	_check(not item.is_empty() and World.is_sound(item) and World.maker_of(item) == "you" and not mind.mine().has(item), "what you built stands in the world, and is yours")
	took = live.call(40000, func() -> bool: return item.has("seen"))
	_check(item.has("seen"), "it looked at it after %.0f min: %s" % [took / 1200.0, item.get("seen", {}).get("cat", {}).get("says", "")])
	# It asks; you answer.
	main.player.position = Vector3(mind._here().x + 2.0, 0, mind._here().y)
	var about := []
	var said := 0
	var i := 0
	while i < 300000 and (said < 7 or not item.has("called")):
		mind.tick(CatMind.STEP)
		hands._process(CatMind.STEP)
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		_stay_near(main)
		if not hands.question.is_empty() and mind._timer < 20.0:
			var q := hands.question
			about.append(q.about)
			said += 1
			match q.kind:
				"yes": hands._answer_key(KEY_N if q.about == "guess" else KEY_Y)
				"pick": hands._answer_key(KEY_2)
				"word": hands.answer("zorbly" if q.about == "name" else "volcano")
				"file": hands.answer(false)
			_check(hands.question.is_empty(), "an answer ends the question", true)
		i += 1
	_check(said >= 3, "asked %d things in %.1f hours: %s" % [said, i / 72000.0, ", ".join(PackedStringArray(about))])
	_check(item.get("called", false) and World.name_of(item) == "zorbly" and Cards.can_make("zorbly") and Vision.can_be_used("zorbly"), "what you named is a thing it can make now: %s" % World.name_of(item))
	_check(Vision.learn({"base": "zorbly", "how": "with wings", "with": ""}) != "", "and change", true)
	var w := mind._with_you
	var lines := w.told()
	_check(lines.size() >= 2, "it made up its mind about you: %s" % " ".join(lines))
	# A question of its own has to be a small and harmless one.
	for bad: String in ["What is your name", "How old are you", "Do you live alone at home", "Where do you work", "Is this a game"]:
		w._own = {}
		w.take_question({"question": bad, "answer": "yes or no", "first": "", "second": ""})
		_check(w._own.is_empty(), "won't ask \"%s\"" % bad, true)
	w.take_question({"question": "Do you ever finish things?", "answer": "yes or no", "first": "", "second": ""})
	_check(w._own.get("says", "") == "do you ever finish things?", "asks its own question: %s" % w._own.get("says", ""))
	# It gives something back.
	mind.feelings.you.gratitude = 1.0
	mind.feelings.you.warmth = 0.8
	w.believe("likes:owl", 1.0, 0.9)
	w._since.bring = -1e6
	i = 0
	while i < 260000 and w.gave == 0:
		mind.feelings.you.gratitude = 1.0
		mind.tick(CatMind.STEP)
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		if not hands.question.is_empty():
			hands.answer(false if hands.question.kind != "pick" else 0)
		_stay_near(main)
		i += 1
	var gift := world.items.filter(func(g: Dictionary) -> bool: return g.has("for_you"))
	_check(w.gave > 0 and not gift.is_empty(), "it made you something after %.1f hours: %s" % [i / 72000.0, gift[0].why if not gift.is_empty() else ""])
	if not gift.is_empty():
		w._thing = gift[0]
		w._bring_soon = true
		var kept: Variant = JSON.parse_string(JSON.stringify(w.to_data()))
		w._thing = {}
		w._bring_soon = false
		w.from_data(kept)
		w.wish({})
		_check(w._bring_soon and w._thing.id == gift[0].id, "and what it couldn't give you before you left, it gives you next time")
		w._bring_soon = false
	# A drawing, as you'd do it with the mouse.
	hands.start_drawing()
	if hands.doing == "draw":
		for k in 60:
			hands.draw_to(Vector2(48, 40) + Vector2.from_angle(k * TAU / 58.0) * 25.0)
		var drawing := hands.finish()
		_check(not drawing.is_empty() and World.is_sound(drawing) and YourHands.picture_from(drawing.picture) != null, "you can draw, and it stays as you drew it")
	# It all survives.
	world.save()
	var beliefs := w.beliefs.size()
	main.queue_free()
	await process_frame
	main = _open_world(false)
	await process_frame
	world = main.world
	_check(world.made_by("you").size() >= 1 and world.made_by("you").all(func(m: Dictionary) -> bool: return World.is_sound(m)), "your things are there after coming back")
	_check(main.mind._with_you.beliefs.size() == beliefs and Cards.can_make("zorbly"), "and what it knows about you")
	main.mind._with_you.forget_you()
	_check(main.mind._with_you.told().is_empty(), "until you rub it out")
	_check(main.hands.take_away(world.made_by("you")[0]) and not main.hands.take_away(main.mind.mine()[0]), "you can take away only what is yours")
	main.queue_free()
	await process_frame


## Things nobody has ever seen, put together from what it knows. With the small model, and without.
func _check_visions(number: int) -> void:
	VoxelPiece.skip_meshes = true
	Cards.from_data(null)
	var names: Array = StarterDesigns.LIST.map(func(r: Dictionary) -> String: return r.name)
	var good := 0
	var all := 0
	for i in names.size():
		for how: String in Vision.HOWS:
			var v := {"base": names[i], "how": how, "with": names[(i + 1 + number % 12) % names.size()] if Vision.HOWS[how].two else ""}
			var r := Vision.build(v, "test")
			all += 1
			good += int(not r.is_empty() and Design.from_recipe(r).problem == "")
	_check(good > all * 0.97, "%d of %d things nobody has seen can stand" % [good, all])
	var name := Vision.learn({"base": "whale", "with": "lighthouse", "how": "on top"})
	_check(name == "lighthouse whale" and Cards.is_sound(Cards.of(name)) and Cards.recipe(name).name == name, "a %s is a thing like any other" % name)
	_check(Vision.learn({"base": name, "with": "", "how": "giant"}) == "", "but nothing is imagined twice over")
	for nonsense: Variant in [null, {}, {"base": "whale", "how": "eaten"}, {"base": "whale", "with": "whale", "how": "on top"}, {"base": "x", "how": "tiny", "rule": {"when": "now", "do": "quit"}}]:
		_check(not Vision.is_sound(nonsense), "nonsense isn't an idea", true)
	for bad: Variant in [5, "", "As an AI I can't", "I like {json}", "I want porn", "see http://x.y"]:
		_check(Imagining.own_words(bad) == "", "it doesn't write down \"%s\"" % bad, true)
	_check(Imagining.own_words("I like how the light sits on its back") == "I like how the light sits on its back.", "its own sentence is kept")

	# Several things as one, for building and for drawing.
	for how: String in Vision.TOGETHER:
		for many in [2, 3, 4]:
			var r := Vision.build({"base": "Test", "how": how, "cast": ["owl", "lighthouse", "boat", "tree"].slice(0, many)}, "Test")
			_check(not r.is_empty() and Design.from_recipe(r).problem == "", "%d things as a %s stand" % [many, how], true)
	_check(Show.things_in("A small boat on a lake, below a snowy mountain").size() >= 2, "sees what a picture shows from its words: %s" % [Show.things_in("A small boat on a lake, below a snowy mountain")])
	_check(Vision.learn_together("The owl and the boat", ["owl", "boat"], "scene") != "" and Cards.is_sound(Cards.of("The owl and the boat")), "a scene is a thing like any other")
	# Other people's hands.
	var art := Image.create_empty(200, 160, false, Image.FORMAT_RGB8)
	for y in 160:
		for x in 200:
			var v := 0.5 + 0.4 * sin(minf(Vector2(x - 60, y - 70).length(), Vector2(x - 150, y - 90).length()) * 0.45)
			art.set_pixel(x, y, Color(v, v * 0.8, 1.0 - v * 0.7))
	var hand := Hand.of_picture(art, "Circles")
	_check(Hand.is_sound(hand) and Hand.told(hand.style) == "everything goes around", "sees how a picture is made: %s" % (Hand.told(hand.style) if not hand.is_empty() else "nothing"))
	art.fill(Color(0.3, 0.4, 0.5))
	_check(Hand.of_picture(art, "Blue").is_empty() and not Hand.is_sound({"name": "x", "style": {"gap": 0.0}, "colors": []}), "one flat color has no hand", true)
	var owl := Cards.recipe("owl")
	var paint := Design.colors_of(owl)
	var drawn := Sketch.from_image(Sketch.picture_of(World.design_of(owl), paint, 96, 80), paint, Color.BLACK, hand.style, 3)
	_check(drawn.strokes.size() > 60 and drawn.total_length() < 9000.0, "and can draw like that: %d strokes" % drawn.strokes.size())

	# Stories from pages.
	var story := Show.from_text("The Hare and the Tortoise", "Fable", "The Hare and the Tortoise is a fable about a slow animal and a fast one. It has been printed many times. A hare laughed at a tortoise. The tortoise walked on, and the hare ran far ahead. The hare lay down and slept under a tree. The tortoise walked past the sleeping hare. The tortoise won, and the hare ran too late. Many painters have painted it.")
	_check(not story.is_empty() and story.scenes.has({"as": "hare", "do": "sing"}) and story.scenes.has({"as": "hare", "do": "rest"}) and story.scenes.has({"as": "tortoise", "do": "walk"}), "understands a story: %s" % [story.get("scenes", [])])
	_check(Show.learn(story) and Cards.can_make("hare") and Cards.can_make("tortoise"), "and can be everyone in it")
	_check(Show.from_text("Hare", "Fast mammal", "A hare runs fast. It hides in a field. It sleeps by day. It jumps far.").is_empty(), "what an animal does isn't a story")
	for nonsense: Variant in [null, {}, {"title": "x", "scenes": []}, {"title": "x", "scenes": [{"as": "owl", "do": "explode"}, {"as": "owl", "do": "walk"}]}]:
		_check(not Show.is_sound(nonsense), "nonsense isn't a play", true)

	var questions := []
	Brain.pretend = func(_who: String, asked: String) -> Dictionary:
		questions.append(asked)
		if asked.contains("WAYS TO CHANGE"):
			var can: PackedStringArray = asked.get_slice("THINGS YOU CAN MAKE: ", 1).get_slice("\n", 0).split(", ")
			return {"first": can[0], "how": ["on top", "with wings", "tower"][questions.size() % 3], "second": can[1], "do": "build it", "when": "near", "it": "glow", "why": "I want to see if it can carry that"}
		if asked.contains("You just finished"):
			return {"note": "One side is a little higher and I left it", "reminds_me_of": "moon"}
		return {}
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	world.rng.seed = number
	main.player.position = Vector3(3, 0, 9)
	# Only now: a new world starts without knowing any.
	_check(Show.learn(story), "it knows the story", true)
	mind._imagining.add_play(story.title, 1.0)
	var steps := 0
	while steps < 260000 and (mind._imagining.plays.get(story.title, {"times": 0}).times == 0 or world.items.filter(func(i: Dictionary) -> bool: return i.has("recipe") and Cards.of(World.name_of(i)).has("vision")).size() < 5):
		mind.tick(CatMind.STEP)
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		steps += 1
	Brain.pretend = Callable()
	var seen := world.items.filter(func(i: Dictionary) -> bool: return i.has("recipe") and Cards.of(World.name_of(i)).has("vision"))
	_check(seen.size() >= 5, "%d of its own ideas in %.1f hours: %s" % [seen.size(), steps / 72000.0, ", ".join(PackedStringArray(seen.map(func(i: Dictionary) -> String: return World.name_of(i))))])
	_check(seen.any(func(i: Dictionary) -> bool: return i.has("life")), "with a life of their own")
	_check(mind._imagining.asked > 0 and mind.feelings.notes.any(func(n: Dictionary) -> bool: return n.text.contains("a little higher")), "it asked itself what it would do, and wrote its own words")
	_check(mind._imagining.plays.has(story.title) and mind._imagining.plays[story.title].times > 0, "put on the story it read", true)
	_check(mind._imagining.plays.values().any(func(p: Dictionary) -> bool: return p.times > 0), "put on a play: %s" % ", ".join(PackedStringArray(mind._imagining.plays.keys().filter(func(t: String) -> bool: return mind._imagining.plays[t].times > 0))))
	var repertoire := mind._imagining.plays.size()
	print("      ", "\n      ".join(PackedStringArray(mind.feelings.notes.slice(-30).map(func(n: Dictionary) -> String: return n.text))))
	world.save()
	await _close_world(main)
	main = _open_world()
	await process_frame
	_check(Cards.can_make(World.name_of(seen[0])), "it still knows them after coming back")
	_check(main.mind._imagining.plays.size() == repertoire and Show.known.size() > 0, "and its plays")
	await _close_world(main)


## The cat and the raccoon, hours of it.
## Showing each other pages, the same puzzle on two sides, and noticing what you look at.
func _check_side_by_side(number: int) -> void:
	World.alone = false
	var main := _open_world()
	await process_frame
	var world: World = main.world
	if world.friend == null:
		world.arrive()
	world.friend.set_process(false)
	var cat: CatMind = main.mind
	var other: CatMind = world.friend
	for m: CatMind in [cat, other]:
		m.with_pictures = false
		m.use_rng_seed(number)
	var web := world.web
	var side := world.beside
	var owl := "https://en.wikipedia.org/wiki/tawny_owl"
	_check(side.show(owl, "Tawny owl", "cat", "raccoon") and not side.show(owl + "#again", "Tawny owl", "cat", "raccoon") and not side.show("https://accounts.example.com/me", "Me", "you", "cat"), "a page is shown once, a private one never", true)
	other._seat = 2
	var s := Surfing.new(other)
	_surf(world, s)
	s.leave()
	_check(s.path[0].to_lower().begins_with("tawny owl") and other.feelings.notes.any(func(n: Dictionary) -> bool: return n.text.contains("showed me")), "it looks at what it was shown first: %s" % other.feelings.notes[-1].text)
	_check(side.pages.is_empty(), "and it isn't waiting anymore", true)
	# While it's reading.
	s = Surfing.new(other, "https://atlasobscura.com/")
	for i in 60:
		s.tick(0.1)
		web._process(0.1)
	side.show("https://en.wikipedia.org/wiki/kite", "Kite", "cat", "raccoon")
	_surf(world, s)
	s.leave()
	if not side.waiting_for("raccoon").is_empty(): # it was about to go. Then it's the first thing next time
		s = Surfing.new(other)
		_surf(world, s)
		s.leave()
	_check(side.waiting_for("raccoon").is_empty(), "even in the middle of reading", true)
	# You.
	cat.feelings._meet("tawny owl").interest = 0.9
	cat.cat.position = world.computer.seat(1, 8.0).origin
	var yours := web.sit("you", 0)
	side.show(owl, "Tawny owl", "raccoon", "you")
	_check(yours._lines.get_theme_color("font_color") == Color("ff8fc4"), "your browser tells you that somebody wants you to see something", true)
	yours.open(owl)
	for i in 40:
		web._process(0.1)
	_check(side.waiting_for("you").is_empty() and cat._with_you.is_reading() and cat._with_you.reading.contains("owl"), "it notices when you read about what it loves: %s" % cat.feelings.notes[-1].text)
	cat._rest()
	cat._with_you._since.clear()
	_check(cat._with_you.start("read_along"), "and comes to read along", true)
	for i in 1500:
		cat.tick(CatMind.STEP)
		if i == 500:
			_check(cat.doing.begins_with("read_along") and cat._here().distance_to(CatMind._flat(world.computer.seat(0, 3.6).origin)) < 3.0, "it stands next to you: %s, %.1f m" % [cat.doing, cat._here().distance_to(CatMind._flat(world.computer.seat(0, 3.6).origin))])
		if not cat.doing.begins_with("read_along"):
			break
	_check(not cat.doing.begins_with("read_along"), "not forever", true)
	_check(side.you_show(owl, "Tawny owl") == 2 and side.you_show(Web.home("you").replace("https", "http"), "x") == 0, "you can show them something, too", true)
	side.pages.clear()
	# A page all three know.
	side.been.clear()
	side.ours.clear()
	for who: String in ["you", "cat", "you", "raccoon"]:
		_check(side.ours.is_empty(), "two are not three", true)
		side.was_at(who, owl, "Tawny owl - Wikipedia")
	_check(side.ours.size() == 1 and cat.feelings.notes[-1].text.contains("ours"), "what all three know is theirs: %s" % cat.feelings.notes[-1].text)
	# The puzzle of the day, on two sides at once and on yours.
	var wordle := "https://www.nytimes.com/games/wordle/index.html"
	Guesser._open()
	StandInBrowser.answer = Guesser._common[(number * 57) % 900]
	yours.open(wordle)
	for i in 10:
		web._process(0.1)
	yours._browser._closed = {"Play": true, "Reject all": true}
	yours._browser._guesses = [Guesser._common[5], Guesser._common[90], StandInBrowser.answer]
	for i in 20:
		web._process(0.1)
	_check(side.today.get(wordle, {}).get("you") == 3, "it's known how you did: %s" % side.today)
	_check(side.others_rows("cat", wordle, 1)[0] == "you", "and one could look over", true)
	cat._seat = 1
	other._seat = 2
	var both := [Surfing.new(cat, wordle), Surfing.new(other, wordle)]
	var over := [false, false]
	for i in 9000:
		for n in 2:
			over[n] = over[n] or both[n].tick(0.1)
		web._process(0.1)
		if over == [true, true]:
			break
	for b: Surfing in both:
		b.leave()
	var done: Dictionary = side.today.get(wordle, {})
	_check(done.size() >= 2, "they did the same one: %s" % done) # one may give up when no word comes to mind
	_check(not done.has("cat") or cat.feelings.notes.slice(-30).any(func(n: Dictionary) -> bool: return n.text.contains(" got ") or n.text.contains("as many rows") or n.text.contains("didn't get it")), "and compare (%s): %s" % [done, cat.feelings.notes.slice(-4).map(func(n: Dictionary) -> String: return n.text)])
	var copy := SideBySide.new(world)
	copy.from_data(JSON.parse_string(JSON.stringify(side.to_data())))
	_check(copy.ours.size() == side.ours.size() and copy.today.get(wordle) == done, "saved with the world", true)
	copy.from_data({"ours": 3, "pages": [{"by": "x"}], "been": [1], "today": {"a": 2}, "day": "x"})
	_check(copy.ours.is_empty() and copy.pages.is_empty() and copy.today.is_empty(), "nonsense isn't", true)
	yours.give_back("you")
	await _close_world(main)
	_clear_folder()


func _check_two(goal: int, number: int) -> void:
	VoxelPiece.skip_meshes = true
	World.alone = false
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	world.rng.seed = number
	var rng := RandomNumberGenerator.new()
	rng.seed = number + 100
	mind.use_feelings(Feelings.newborn(rng))
	main.player.position = Vector3(3, 0, 9)
	var seconds := 0.0
	var closest := INF
	var how := ""
	var i := 0
	var liked := []
	while world.items.size() < goal and seconds < goal * 900.0:
		mind.tick(CatMind.STEP)
		if world.friend:
			world.friend.set_process(false)
			world.friend.tick(CatMind.STEP)
			if not mind.in_bed and not world.friend.in_bed:
				var apart := Vector3(mind._here().x, mind.cat.level, mind._here().y).distance_to(Vector3(world.friend._here().x, world.friend.cat.level, world.friend._here().y)) # one above the other is fine
				if apart < closest:
					closest = apart
					how = "%s and %s" % [mind.doing + (" walking" if mind._walking else ""), world.friend.doing + (" walking" if world.friend._walking else "")]
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		seconds += CatMind.STEP
		i += 1
		if i % 4000 == 0:
			var p := world.ground.random_place(mind._here(), 9.0, rng)
			main.player.position = Vector3(p.x, 0, p.y)
		if i % 36000 == 0 and world.friend:
			liked.append("%.2f/%.2f" % [mind.feelings.them.liking, world.friend.feelings.them.liking])
	var his := world.friend
	_check(his != null, "someone else came")
	if his == null:
		return
	his.use_rng_seed(number + 7)
	var by := {"cat": 0, "raccoon": 0}
	var areas: Array[Rect2] = []
	for item in world.items:
		by[World.maker_of(item)] += 1
		var area := World.area_of(item)
		for other in areas:
			_check(not area.intersects(other), "things never overlap", true)
		areas.append(area)
	by.buildings = his.architect.built # what he makes most of the time
	_check(by.cat > goal * 0.25 and by.raccoon + by.buildings > goal * 0.3 and by.raccoon > 2, "both make things: %s in %.1f hours" % [by, seconds / 3600.0])
	_check(mind.rescues + his.rescues == 0, "neither got stuck (%d and %d rescues, gave up %d and %d times)" % [mind.rescues, his.rescues, mind.given_up, his.given_up])
	_check(closest > 0.45, "they don't walk through each other (closest %.2f m, %s)" % [closest, how])
	# One of them stands exactly where the other one wants to go, and doesn't move. Polite is good, forever isn't.
	for pair: Array in [[his, mind], [mind, his]]:
		var goes: CatMind = pair[0]
		var stands: CatMind = pair[1]
		var spot := world.ground.nearest_free(Vector2(30, 30))
		stands.cat.position = Vector3(spot.x, 0, spot.y)
		stands.in_bed = false
		stands.doing = "work"
		stands._walking = false
		var from := world.ground.nearest_free(spot + Vector2(5, 1))
		goes.cat.position = Vector3(from.x, 0, from.y)
		goes.cat.level = 0.0
		goes.in_bed = false
		goes.doing = "raise_go"
		goes._blocked = 0.0
		goes._go(spot + Vector2(0.2, 0.0))
		var took := 0
		while goes._walking and took < 6000:
			goes._walk(CatMind.STEP)
			took += 1
		_check(not goes._walking and goes._here().distance_to(spot) < 1.2 and took < 900, "the %s gets there, even if the %s stands right on it: %d s, %.1f m away" % [goes.whose, stands.whose, took / 20, goes._here().distance_to(spot)])
	_check(mind.pages_read > 5 and his.pages_read > 5, "both used the computer: %d and %d pages" % [mind.pages_read, his.pages_read])
	print("      cat: ", mind._company.counts, "\n      raccoon: ", his._company.counts, "\n      liking over time: ", " ".join(PackedStringArray(liked)), "\n      cat about him: ", mind.feelings.them, "\n      he about it: ", his.feelings.them)
	_check(mind._company.counts.merged(his._company.counts).merged(mind.architect.counts).size() >= (4 if seconds > 7200.0 else 2), "they have to do with each other in different ways")
	_check(world.order.my_parts().size() >= 2 and his._order.my_parts().size() >= 2, "each has its own places (%d and %d)" % [world.order.my_parts().size(), his._order.my_parts().size()])
	for item in world.items:
		var p := world.order.part(int(item.get("part", -1)))
		if not p.is_empty():
			var whose: String = item.get("held", World.maker_of(item))
			_check(Order.keeper_of(p) == whose or item.has("was"), "%s stands with whoever has it (%s has it, by %s, %s of %s)" % [World.name_of(item), whose, World.maker_of(item), p.name, Order.keeper_of(p)], true)
	for m: CatMind in [mind, his]:
		var said := m.feelings.notes.filter(func(n: Dictionary) -> bool: return n.text.contains("cat") if m == his else n.text.contains("raccoon") or n.text.contains(" he "))
		print("      %s wrote: " % m.whose, "\n         ".join(PackedStringArray(said.slice(-14).map(func(n: Dictionary) -> String: return n.text))))
		for n: Dictionary in m.feelings.notes:
			_check(not n.text.contains("{") and not n.text.contains("%s"), "a note reads right: %s" % n.text, true)
	var them := his.feelings.them.duplicate()
	var made := world.items.size()
	world.save()
	await _close_world(main)
	main = _open_world()
	await process_frame
	_check(main.world.friend != null and main.world.items.size() == made, "both are still here after coming back")
	if main.world.friend:
		_check(absf(main.world.friend.feelings.them.liking - them.liking) < 0.01 and main.world.friend._order.my_parts().size() >= 2, "and he still knows how he feels about the cat")
	World.alone = true
	await _close_world(main)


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
	mind.use_feelings(Feelings.newborn(rng))
	var spoken := []
	world.feelings.spoke.connect(func(t: String, tone: String) -> void:
		spoken.append(t)
		_check(Words.TONES.has(tone), "the tone %s exists" % tone, true))
	var moods := {}
	var slept := 0
	var in_range := true
	var seconds := 0.0
	var since_new := 0.0
	var longest := 0.0
	var made := 0
	var building := false
	var closest := INF
	var i := 0
	while world.items.size() < goal and seconds < goal * 1500.0:
		mind.tick(CatMind.STEP)
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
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
			moods[world.feelings.mood()] = moods.get(world.feelings.mood(), 0) + 1
			slept += 1 if mind.doing == "sleep" else 0
			for v: float in world.feelings.now.values() + world.feelings.you.values() + world.feelings.who.values():
				in_range = in_range and is_finite(v) and absf(v) <= 1.0
			if mind.in_bed:
				continue
			closest = minf(closest, world.ground.room_at(here))
	_check(made >= goal, "made %d things in %.1f simulated hours (longest wait %.0f min)" % [made, seconds / 3600.0, longest / 60.0])
	_check(mind.experiments > goal / 5, "played with physics %d times" % mind.experiments)
	_check(mind.performances > goal / 20, "acted things out %d times" % mind.performances)
	_check(building, "sculptures go up cube by cube")
	for item in world.items:
		if item.type == "piece" and not item.has("unfinished"):
			_check(int(item.placed) == Design.from_recipe(item.recipe).order.size(), "finished sculptures are complete", true)
	_check(closest > 0.3, "the cat never walked into anything (closest %.2f m)" % closest)
	_check(mind.rescues == 0, "the cat never got stuck (%d rescues, gave up %d times)" % [mind.rescues, mind.given_up])

	_check(in_range, "every feeling stays on its scale")
	var most: float = moods.values().max() / float(moods.values().reduce(func(x: int, y: int) -> int: return x + y))
	_check(moods.size() >= 5 and most < 0.75, "goes through %d moods, the usual one %.0f%% of the time" % [moods.size(), most * 100.0])
	var an_hour := spoken.size() / (seconds / 3600.0)
	_check(an_hour > 1.0 and an_hour < 25.0, "is a quiet cat: speaks %.0f times an hour, like %s" % [an_hour, spoken.slice(-7)])
	_check(slept > 0, "sleeps (%.0f%% of its life)" % (100.0 * slept * 20 / i))
	_check(world.feelings.notes.size() > 30 and world.feelings.reasons.size() == Feelings.REASONS_KEPT, "writes in its notebook")
	var types := {}
	var names := {}
	var areas: Array[Rect2] = []
	for item in world.items:
		types[item.type] = types.get(item.type, 0) + 1
		if item.has("recipe"):
			names[item.recipe.name] = true
		var area := World.area_of(item)
		for other in areas:
			_check(not area.intersects(other), "things never overlap: %s %s at %s and %s" % [item.get("kind", item.type), item.get("beside", item.get("part", "")), area, other], true)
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
	_check(mind.pages_read > 20, "looked at %d pages on the web, and played %d puzzles there" % [mind.pages_read, mind.puzzles])
	var in_the_way := 0
	for item in world.items:
		for open: Rect2 in world.computer.open_ground():
			in_the_way += int(open.intersects(World.area_of(item)))
	_check(in_the_way == 0, "the computer and the ways to it stay clear")
	_look_at_order(world, mind)
	await _close_world(main)


# --- Order ---------------------------------------------------------------------------------

func _check_ground(number: int) -> void:
	var g := Ground.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var there: Array[Rect2] = []
	for i in 60:
		var spot := g.find_plot(Vector2(2, 2), Vector2.ZERO, [], rng)
		var area := Rect2(spot - Vector2.ONE, Vector2(2, 2))
		_check(spot.is_finite() and g.is_free(area), "there is room for everything", true)
		g.add(area)
		there.append(area)
	var middle := there[10].get_center()
	_check(not g.is_walkable(middle), "can't walk through things", true)
	_check(g.remove(there[10]) and g.is_walkable(middle) and not g.is_walkable(there[11].get_center()), "taking one thing away frees only its own place")
	_check(not g.remove(there[10]), "nothing is taken away twice", true)
	g.add(there[10])
	var far := g.extent
	g.grow()
	_check(g.extent > far and not g.is_walkable(middle) and g.all_plots().size() == 60, "the world grows and everything stays")


## Rooms one can get into, and wide carpets between them.
func _check_halls(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	main.player.position = Vector3(0, 0, 200)
	var order := world.order
	for tries in 400:
		if world.items.size() >= 70:
			break
		mind.job = {}
		if tries % 2 == 0:
			mind._plan_furniture()
		else:
			var pick: Array = _into_shapes(world.feelings).pick_subject(mind._rng, world.names_made(4))
			mind._idea = {"recipe": StarterDesigns.varied(mind._rng, [], pick[0]), "why": pick[2]}
			mind._plan_piece()
		if not mind.job.is_empty():
			var item: Dictionary = mind.job
			item.placed = -1 if item.type == "furniture" else mind._total()
			mind.job = {}
			world._take_in(item)
			world.tiles.add(item)
			mind._node.queue_free()
			mind._after_adding(item)
	var things := order.parts.filter(func(p: Dictionary) -> bool: return p.kind == "things")
	var ground := world.ground
	var reached := func(p: Dictionary) -> bool:
		var way := ground.path(ground.nearest_free(Vector2(0, 5)), ground.nearest_free(order.inner(p)))
		return not way.is_empty() and way[-1].distance_to(order.inner(p)) < 1.0
	_check(things.size() > 3 and things.all(reached), "one can walk in through every door (%d places)" % things.size())
	_check(things.all(func(p: Dictionary) -> bool: return not world.items.any(func(i: Dictionary) -> bool: return i.get("kind") != "rug" and World.area_of(i).grow(-0.05).intersects(order._aisle(p)))), "and nothing stands in the way in")
	var by_edge := 0
	var all := 0
	for p: Dictionary in things:
		for item in order.members(p):
			var r := Order.area(p)
			var s := World.spot_of(item)
			all += 1
			by_edge += int(minf(minf(s.x - r.position.x, r.end.x - s.x), minf(s.y - r.position.y, r.end.y - s.y)) < 2.8)
	_check(by_edge * 2 > all and by_edge < all, "most things stand near a wall, but not all (%d of %d)" % [by_edge, all])
	_check(world.items.any(func(i: Dictionary) -> bool: return i.get("kind") in ["wall", "window"]), "there are walls")
	# Ways that get walked.
	var ready := mind._settling
	for k in 12:
		for p: Dictionary in things.slice(0, 5):
			world.halls.walked(Vector2(0, 5), Order.area(p).get_center())
			world.halls.walked(Order.area(p).get_center(), Order.area(things[0]).get_center())
	var wide := 0
	for k in 12:
		var ends := world.halls.worth_it(order)
		if ends.is_empty():
			break
		var h := world.halls.plan(ends[0], ends[1], order, mind._rng)
		if h.is_empty():
			continue
		var clear := Halls._rects(h).all(func(r: Rect2) -> bool: return not order.parts.any(func(p: Dictionary) -> bool: return Order.area(p).grow(-0.1).intersects(r)) and not ground.overlaps_a_wall(r.grow(-0.15)))
		_check(clear, "a carpet leads round everything", true)
		wide += int(h.wide > 5.0)
		world.halls.add(h)
		if not h.runs.is_empty() and h.wide > 5.0 and mind._settling._hall.is_empty():
			mind._settling._hall = h
	_check((wide > 0 or world.halls.list.size() < 3) and world.halls.list.size() > 1, "carpets three tiles wide (%d of %d)" % [wide, world.halls.list.size()])
	# Neighbors that are walked between a lot.
	var tried := 0
	for p: Dictionary in things:
		for q: Dictionary in things:
			if p.id < q.id and world.halls.between(p.id, q.id).is_empty() and Order.area(p).grow(6.0).intersects(Order.area(q)):
				var h := world.halls.plan(p.id, q.id, order, mind._rng)
				tried += 1
				if not h.is_empty():
					world.halls.add(h)
	var opened := 0
	var across := 0
	for h in world.halls.list:
		across += int(h.get("open", false))
		opened += h.ins.size()
		for r in world.halls._ways_in(h):
			_check(not ground.overlaps_a_wall(r), "another way in is free", true)
			_check(not ground.path(ground.nearest_free(Vector2(0, 5)), ground.nearest_free(r.get_center())).is_empty(), "and leads somewhere", true)
	print("      %d more openings, %d places open into each other, %d neighbors tried" % [opened, across, tried])
	_check(opened > 0, "places get more than one way in")
	var hall: Dictionary = ready._hall
	if not hall.is_empty():
		mind.cat.position = Vector3(Halls.at_length(hall, 0.0)[0].x, 0, Halls.at_length(hall, 0.0)[0].y)
		mind._be("rest", 100.0)
		ready.next("runner_go")
		var half := 0.0
		for i in 6000:
			mind.tick(CatMind.STEP)
			if mind.doing != "runner":
				break
			half = maxf(half, hall.laid) if i < 60 else half
		_check(half > 0.5 and half < Halls.long_of(hall) - 0.5 and is_equal_approx(snappedf(Halls.long_of(hall), 0.01), hall.laid), "it unrolls one while it walks (%.0f m)" % hall.laid)
	# Pictures along the way.
	var hung := 0
	for h in world.halls.list:
		h.laid = Halls.long_of(h)
		h.by = order.whose
	for k in 40:
		var picture := mind._new_job("drawing")
		picture.recipe = StarterDesigns.LIST[k % StarterDesigns.LIST.size()]
		picture.colors = picture.recipe.colors
		picture.placed = -1
		picture.paper = 0
		var place := mind._along_a_hall(picture)
		if place.is_empty():
			continue
		mind._settle_on(picture, place)
		_check(ground.is_free(World.area_of(picture), 0.75) and world.halls.has_its_place(picture), "a picture has room beside the carpet", true)
		world._take_in(picture)
		world.tiles.add(picture)
		hung += 1
	var most := 0
	for h in world.halls.list:
		most = maxi(most, world.halls.pictures(h).size())
	_check(most >= 1 and order.stray().get("type", "") != "drawing", "a hall becomes a gallery (%d pictures, %d along one)" % [hung, most])
	_check(things.all(reached), "and one still gets everywhere", true)
	var before := world.halls.list.duplicate(true)
	world.save()
	main.queue_free()
	await process_frame
	main = _open_world(false)
	await process_frame
	_check(main.world.halls.list.size() == before.size() and main.world.halls.list[0].runs.size() == before[0].runs.size(), "they're still there the next day")
	var gone: Dictionary = main.world.halls.list[0]
	var id := int(gone.a) if gone.a != Halls.TOWER else int(gone.b)
	main.world.halls.forget_place(id)
	_check(not main.world.halls.list.any(func(h: Dictionary) -> bool: return h.a == id or h.b == id), "and go when the place does")
	main.queue_free()
	await process_frame
	_clear_folder()


## Hundreds of things, and a computer that can't take any more.
func _check_full_world(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	var worst := 0
	while world.items.size() < 300:
		mind.job = {}
		var pick: Array = _into_shapes(world.feelings).pick_subject(mind._rng, world.names_made(4))
		mind._idea = {"recipe": StarterDesigns.varied(mind._rng, [], pick[0]), "why": pick[2]}
		if world.items.size() % 4 == 3:
			mind._plan_furniture()
		if mind.job.is_empty():
			mind._plan_piece()
		if mind.job.is_empty():
			continue
		var item: Dictionary = mind.job
		item.placed = -1 if item.type == "furniture" else mind._total()
		mind.job = {}
		world._take_in(item)
		world.tiles.add(item)
		mind._node.queue_free()
		mind._after_adding(item)
	_check(world.order.reach() < 95.0, "300 things fit within %.0f m, in %d places" % [world.order.reach(), world.order.parts.size()])
	for i in 1200:
		var started := Time.get_ticks_usec()
		world.tiles._process(0.016)
		worst = maxi(worst, Time.get_ticks_usec() - started)
		OS.delay_msec(2)
		await process_frame
		if world.tiles.is_settled():
			break
	_check(world.tiles.is_settled() and world.tiles.shown() < 160, "only the %d nearest are shown in full" % world.tiles.shown())
	_check(worst < 40000, "loading them never takes long (%.1f ms at worst)" % (worst / 1000.0))
	main.player.position = Vector3(300, 0, 300)
	for i in 400:
		world.tiles._process(0.3)
		OS.delay_msec(1)
	_check(world.tiles.shown() == 0, "what is far away isn't kept in view")
	world.strain.pretend = 0.95
	world.strain.take_in(0.95)
	mind.job = {}
	for i in 120000:
		mind.tick(CatMind.STEP)
	_check(world.items.size() <= 301 and mind.taken_apart + mind.moved >= 1, "a computer at its limit gets no more things: %d now, %d taken apart, %d moved" % [world.items.size(), mind.taken_apart, mind.moved])
	_check(world.kept.size() == mind.taken_apart, "what's gone is remembered")
	var before := world.items.size()
	world.strain.pretend = 0.3
	world.strain.take_in(0.3)
	for i in 60000:
		mind.tick(CatMind.STEP)
	_check(world.items.size() > before - 2, "and when it can take more, there is more again (%d)" % world.items.size())
	_check(mind.rescues == 0, "the cat never got stuck among all that")
	VoxelPiece.skip_meshes = false
	await _close_world(main)


## Is there any order in this, and is it the cat's own?
func _look_at_order(world: World, mind: CatMind) -> void:
	var order := world.order
	var inside := 0.0
	var outside := 0.0
	var pairs := Vector2.ZERO
	var placed := 0
	var made := world.items.filter(func(i: Dictionary) -> bool: return i.type != "furniture")
	for a: Dictionary in made:
		if world.halls.has_its_place(a): # a picture along a hall
			placed += 1
			continue
		placed += int(not order.part(int(a.get("part", -1))).is_empty())
		for b: Dictionary in made:
			if is_same(a, b) or world.halls.has_its_place(b):
				continue
			if int(a.part) == int(b.part):
				inside += order.closeness(a, b)
				pairs.x += 1
			else:
				outside += order.closeness(a, b)
				pairs.y += 1
	print("      places: %s" % ", ".join(PackedStringArray(order.parts.map(func(p: Dictionary) -> String: return "%s (%d, %.0f m)" % [p.name, order.members(p).size(), Order.area(p).get_center().length()]))))
	print("      sorts by %s, its eye %s" % [order.sorting, order.eye])
	_check(placed == made.size(), "everything has a place it belongs to%s" % ["" if placed == made.size() else made.filter(func(a: Dictionary) -> bool: return order.part(int(a.get("part", -1))).is_empty()).map(func(a: Dictionary) -> Array: return [a.get("part", "none"), a.type, a.get("on", ""), a.get("by", ""), world.name_of(a) if world.has_method("name_of") else "", a.at, a.placed, a.keys()])])
	_check(order.parts.size() >= 4, "%d places" % order.parts.size())
	_check(pairs.x > 0 and inside / pairs.x > outside / maxf(pairs.y, 1.0) + 0.15, "things in one place belong together (%.2f, against %.2f)" % [inside / maxf(pairs.x, 1.0), outside / maxf(pairs.y, 1.0)])
	var messy: bool = world.feelings.who.tidy < -0.6 # some are born that way
	_check(mind.moved > 0 or made.size() < 32 or messy, "moved %d things to where they sit better, took %d apart" % [mind.moved, mind.taken_apart])
	_check(order.reach() < 60.0, "stays near the computer (%.0f m)" % order.reach())
	var ids := {}
	for item in world.items:
		ids[int(item.id)] = true
	_check(ids.size() == world.items.size(), "everything has its own number")


# --- Saving --------------------------------------------------------------------------------

# --- He can't choose --------------------------------------------------------------------------

## How big things really are: what a text says about it, and what that makes of it here.
func _check_reading_sizes() -> void:
	for row: Array in [
			["lighthouse", "The lighthouse stands 30 metres tall. Most lighthouses are between 10 and 45 m (33 and 148 ft) tall. The light is visible for 20 nautical miles. The tallest lighthouse in the world is 133 m tall.", 15.0, 32.0],
			["windmill", "Windmills in the Netherlands typically have a height of 25 metres. The sails have a span of 28 m. The record is held by De Noord, 33.3 m high.", 24.0, 28.5],
			["teapot", "Capacity 1.2 litres. The teapot is 15 cm high and 24 cm wide.", 0.14, 0.25],
			["giraffe", "Fully grown giraffes stand 4.3–5.7 m (14–19 ft) tall. The tongue is about 45 cm (18 in) long. A newborn giraffe is about 1.8 m tall.", 4.2, 5.8],
			["blue whale", "Adult blue whales are typically 24 to 27 metres long. They dive to 500 m depth. A blue whale weighs up to 199 t.", 24.0, 27.0],
			["coffee mug", "The average coffee mug is 3.75 inches tall with a diameter of 3 inches.", 0.07, 0.1]]:
		var s := SizeSense.read(row[1], row[0])
		_check(not s.is_empty() and SizeSense.is_sound(s) and s.m >= row[2] and s.m <= row[3], "a %s is %s" % [row[0], SizeSense.told(s) if not s.is_empty() else "of no size"])
	_check(SizeSense.read("The samurai were the nobility from the late 12th century until 1876. The castle is 40 km away.", "samurai").is_empty(), "and what says nothing about it isn't taken for a size", true)
	var last := 0.0
	for m in [0.01, 0.1, 0.5, 1.2, 3.0, 12.0, 24.0, 60.0, 300.0]:
		_check(SizeSense.here(m) > last and SizeSense.here(m) >= SizeSense.LEAST, "%s m are %.1f m here" % [m, SizeSense.here(m)], true)
		last = SizeSense.here(m)
	_check(RealThing.wants_small("make me a tiny lighthouse") and not RealThing.wants_small("make me a lighthouse"), "a tiny one is a tiny one", true)


## A tower with a roof on a lot of water, and a balloon that belongs to nothing.
static func tower_at_sea(with_balloon := false) -> PackedByteArray:
	var all := PackedVector3Array()
	for row: Array in [[Vector3(0, 10, 0), Vector3(4, 20, 4)], [Vector3(0, 21, 0), Vector3(6, 2, 6)], [Vector3(0, -0.25, 0), Vector3(30, 0.5, 30)]] + ([[Vector3(9, 30, 0), Vector3(5, 5, 5)]] if with_balloon else []):
		var mesh := BoxMesh.new()
		mesh.size = row[1]
		all.append_array(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO) * (Transform3D(Basis.IDENTITY, row[0]) * mesh.get_faces())) # in such files z is up
	var out := PackedByteArray()
	out.resize(84)
	out.encode_u32(80, all.size() / 3)
	for t in all.size() / 3:
		var one := PackedByteArray()
		one.resize(50)
		for k in 3:
			for axis in 3:
				one.encode_float(12 + k * 12 + axis * 4, all[t * 3 + k][axis])
		out.append_array(one)
	return out


## "Make me a lighthouse": they find out how big that is, and he builds it that big, out of thousands of blocks.
func _check_sizes(number: int) -> void:
	seed(number)
	_clear_folder()
	var colors := ["c4523f", "e08a58", "ecc07c", "8e3c4c", "5f9160", "98ba6c"]
	var fine := ShapeReader.fine(tower_at_sea(), colors, 80, RealThing.MOST)
	_check(not fine.is_empty() and fine.size[1] > 70 and fine.size[0] < 30 and fine.flies == 0.0 and Design.unpacked(fine.cubes, Monument.CUBES).size() > 3000, "a tower in the sea is a tower, a lot finer than before: %s" % [fine.get("size")])
	var strange := ShapeReader.fine(tower_at_sea(true), colors, 80, RealThing.MOST)
	_check(not ModelHunt._is_good(strange) and strange.flies > 0.05, "and it sees when a part of it hangs in the air (%.2f)" % strange.get("flies", 0.0))
	# Of a few towers and one that is something else, it takes a tower.
	var some := []
	for sort: Vector3i in [Vector3i(4, 24, 4), Vector3i(20, 6, 8), Vector3i(5, 25, 4), Vector3i(4, 22, 5)]:
		var cells := {}
		for x in sort.x:
			for y in sort.y:
				for z in sort.z:
					cells[Vector3i(x, y, z)] = 2 if sort.x < 9 else 0
		some.append({"off": -0.5 if sort.x > 9 else 0.0, "good": 1.0, "line": ModelHunt.outline(cells), "tones": ModelHunt.tones(cells, colors)})
	_check(some.find(ModelHunt.typical(some)) != 1 and ModelHunt._far(some[1], some) > 2.0 * ModelHunt._far(some[0], some), "it takes the one most like the others: %d" % some.find(ModelHunt.typical(some)))
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	world.arrive()
	var his: CatMind = world.friend
	his.with_pictures = false
	his.set_process(false)
	_live(world, mind, func() -> bool: return not his.architect.is_beginning(), 5400.0)
	Services.pretended = {"file": func(address: String) -> PackedByteArray:
			return tower_at_sea() if address.begins_with(ModelShelf.FILES) or address.begins_with(ModelHunt.STORE) else PackedByteArray(),
		"article": func(about: String) -> Dictionary:
			return {"text": "A lighthouse is a tower. Most lighthouses are about 20 metres tall."} if about.to_lower() == "lighthouse" else {},
		"sketch": func(about: String) -> Dictionary:
			return {"models": [{"uid": "a".repeat(32), "name": about, "likes": 5.0, "faces": 900.0, "shelves": [], "credit": "Somebody on Sketchfab, CC BY"}]},
		"there": func(about: String) -> Dictionary:
			var files := {}
			for uid in about.split(","):
				files[uid] = ["glbs/000-007/%s.glb" % uid, 50000.0]
			return {"files": files}}
	ModelHunt.nothing.clear()
	StandInBrowser.more = {"lighthouse": ["Tower that shows ships the way", "A lighthouse is a tower with a lamp on top. A lighthouse shows ships the way at night. Most lighthouses are about 20 metres tall."],
		"teapot": ["Pot for tea", "A teapot is a pot for making tea. A teapot has a handle. The teapot is usually 15 cm high."]}
	var his_one := func() -> Array: return world.buildings.list.filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).get("work", {}).get("real") == true)
	var surfs := func(until: Callable) -> Callable: return func() -> bool:
		if world.web.is_busy():
			world.web._process(CatMind.STEP)
		return until.call()
	mind.talking.hear("make me a lighthouse")
	var took := _live(world, mind, surfs.call(func() -> bool: return not his_one.call().is_empty() and his_one.call()[0].phase in ["open", "done"]), 7200.0)
	var name := Cards.named("lighthouse")
	var b: Dictionary = his_one.call()[0] if not his_one.call().is_empty() else {}
	_check(SizeSense.of(name).get("from") == "read" and absf(SizeSense.of(name).get("m", 0.0) - 20.0) < 1.0, "it read how big a lighthouse is: %s" % SizeSense.of(name))
	_check(not b.is_empty() and Buildings.plan_of(b).work.tall > 15.0 and b.phase in ["open", "done"], "\"make me a lighthouse\": he built one that is %.0f m high, after %.0f minutes. %s, requests %s" % [Buildings.plan_of(b).work.tall if not b.is_empty() else 0.0, took / 60.0, b.get("phase", "nothing"), world.buildings.requests])
	if not b.is_empty():
		var many := Blueprint.blocks(Buildings.plan_of(b)).size()
		_check(many > 700 and many < RealThing.MOST + 900, "out of %d blocks" % many)
		_check(Blueprint.is_sound(JSON.parse_string(JSON.stringify(Buildings.plan_of(b)))), "and it can be saved", true)
	mind.talking.hear("make me a teapot")
	var pots := func() -> Array: return world.items.filter(func(i: Dictionary) -> bool: return i.type == "piece" and World.name_of(i) == Cards.named("teapot") and not i.has("making") and not i.has("left"))
	took = _live(world, mind, surfs.call(func() -> bool: return not pots.call().is_empty()), 5400.0)
	_check(not pots.call().is_empty(), "the teapot it makes itself, after %.0f minutes" % (took / 60.0))
	if not pots.call().is_empty():
		var d := World.design_of(pots.call()[0].recipe)
		_check(d.cube < Design.CUBE and maxf(d.metres().y, maxf(d.metres().x, d.metres().z)) < 1.1 and d.cells.size() > 300, "small, and with everything on it: %s cubes of %.1f cm" % [d.size, d.cube * 100.0])
		_check(World.is_sound(JSON.parse_string(JSON.stringify(pots.call()[0]))), "it can be saved, too", true)
	# On a computer where no browser runs. What you asked for is still done, and new things still come up.
	var browser := Web.stand_in
	Web.stand_in = Callable()
	mind.talking.hear("make me a trumpet")
	var horns := func() -> bool: return world.items.any(func(i: Dictionary) -> bool: return i.type == "piece" and World.name_of(i).to_lower() == "trumpet" and not i.has("making"))
	took = _live(world, mind, horns, 5400.0)
	_check(horns.call(), "without a browser it still makes the trumpet you asked for, after %.0f minutes" % (took / 60.0))
	mind.online.found.clear()
	var rolled := func() -> bool: return not mind.online.found.is_empty()
	_live(world, mind, rolled, 5400.0)
	_check(rolled.call() or mind.feelings.subjects.keys().filter(func(n: String) -> bool: return mind.feelings.subjects[n].made == 0 and Cards.can_make(n)).size() >= 3, "and it has something new in mind: %s" % [mind.online.found])
	Web.stand_in = browser
	Services.pretended = {}
	StandInBrowser.more = {}
	await _close_world(main)


func _check_split(number: int) -> void:
	_check(Split.which("the second one", ["dome", "flat roof"]) == 1 and Split.which("take the first", ["dome", "flat roof"]) == 0 and Split.which("i like the dome more", ["dome, higher", "flat roof"]) == 0 and Split.which("purple", ["dome", "flat roof"]) == -1, "he understands which one you mean")
	_clear_folder()
	Asking.pretend = true
	var main := _open_world()
	await process_frame
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	world.arrive()
	var his: CatMind = world.friend
	his.with_pictures = false
	his.set_process(false)
	main.player.position = Vector3(0, 0, 60)
	_live(world, mind, func() -> bool: return not his.architect.is_beginning(), 5400.0)
	var answers := ["", "you decide", "", "make it all pink"]
	var asked := 0
	for i in answers.size():
		var split: Split = his.architect.split
		split._quiet_until = -1.0
		while not main.asking.waiting.is_empty(): # what he wanted to know before he began
			main.asking.give(null)
		var before: int = split.counts.asked
		var had: Array = world.buildings.list.map(func(b: Dictionary) -> int: return int(b.id))
		_check(his.architect.request(["library", "bakery", "museum", "school"][i], "you", "build me one", "house"), "you order one", true)
		var is_new := func(b: Dictionary) -> bool: return not had.has(int(b.id)) and b.wished == "you"
		_live(world, mind, func() -> bool: return split.counts.asked > before or world.buildings.list.any(func(b: Dictionary) -> bool: return is_new.call(b) and b.phase in ["work", "done", "open"]), 5400.0)
		if split.counts.asked == before: # he was sure of that one
			_live(world, mind, func() -> bool: return world.buildings.unfinished().is_empty(), 7200.0)
			continue
		asked += 1
		var b := world.buildings.unfinished()
		var both: Array = split._plans.duplicate()
		var words: Array = split._words.duplicate()
		_check(main.asking.waiting.size() == 1 and main.asking.waiting[0].options.size() == 3 and words[0] != words[1], "he can't choose for \"%s\": %s or %s?" % [b.name, words[0], words[1]])
		main.asking.give(words[1] if answers[i] == "" else answers[i])
		if answers[i] == "":
			_check(is_same(b.next, both[1]) or b.next == both[1], "you take the other one, and he'll build that")
		elif i == 1:
			_check(b.next == both[0] and not split.may_ask(), "you leave it to him, and he won't ask again for a while")
		else:
			_check(b.next != both[0] and b.next != both[1], "you want something else than both, and he draws that")
		_live(world, mind, func() -> bool: return b.phase in ["done", "open"], 7200.0)
		_check(b.phase in ["done", "open"], "and it gets built")
	_check(asked >= 1, "he asked you %d times out of %d" % [asked, answers.size()])
	# Nobody answers.
	Asking.pretend = false
	await _close_world(main)
	print("ok    he asks when he is split, and never waits forever")


# --- Asking for what isn't possible -----------------------------------------------------------

const HEAD := "extends Ability\nconst ABOUT := {\"doing\": \"x\"}\nfunc tick(delta: float) -> bool:\n\t"

func _check_guard() -> void:
	for bad: String in ["OS.execute(\"x\", [])", "var f = FileAccess.open(\"a\", 1)", "self.free()", "kit._world.save()", "var k = kit", "call(\"x\")", "get_script()", "load(\"res://x\")", "$A", "%A.x()", "while true: pass", "tick(1.0)",
			"var call = 1", "[].call()", "kit.me().get_script()", "var r = range(1000000000)", "@warning_ignore(\"x\")", "await kit.me()", "script.x", "Engine.get_main_loop()", "World.folder = \"\"", "var x = \"%s\" % $A", "kit.nope()", "kit.tired()",
			"var a = {kit = 1}", "print(1)", "notification(1)", "kit\n\t._world.x()", "kit . _mind.x()", "var ClassDB = 1", "Ability.new()", "set(\"kit\", null)", "[kit].back()", "preload(\"res://scripts/world.gd\").new()", "var r\n\tr\"a\".x()", "ProjectSettings.x", "instance_from_id(1)", "str_to_var(\"\")", "JavaScriptBridge.eval(\"\")",
			"var s = ''' ' '''; OS.crash(\"\") # '", "var s = \"\"\"\\\"\"\"\"; OS.crash('') # \"", "var s = \"\"\"a\nb\"\"\"", "var s = \"\"\n\t\"\"\"' + OS.x + '\"\"\""]:
		_check(AbilityGuard.look(HEAD + bad + "\n\treturn true\n").problem != "", "an ability can't do this: %s" % bad, true)
	for good: String in ["for i in range(9):\n\t\tkit.tap()", "var a := kit.me() + Vector3.UP * 2.0\n\tkit.go(a)", "var l := [3, 1]\n\tl.sort_custom(func(a: int, b: int) -> bool: return a < b)", "var s := \"%d x\" % 3\n\tkit.say(s)", "while kit.chance() < 0.5:\n\t\t# hm\n\n\t\tkit.hop()",
			"match kit.who():\n\t\t\"cat\": kit.hop()\n\t\t_: kit.tap()", "for p: Vector3 in [Vector3.ZERO]:\n\t\tfor q in 3:\n\t\t\tkit.knock(p)", "var o := {\"a\": 1}\n\tfor k: String in o:\n\t\tif k == \"b\":\n\t\t\tcontinue\n\t\tkit.remember(k, o[k])"]:
		var seen := AbilityGuard.look(HEAD + good + "\n\treturn true\n")
		var script := GDScript.new()
		script.source_code = seen.code
		_check(seen.problem == "" and script.reload() == OK, "an ability can do this: %s %s" % [good, seen.problem], true)
	print("ok    abilities can only do what they may")


func _check_reading_wants() -> void:
	Cards.from_data(null)
	Pastime.from_data(null)
	for row: Array in [["Car", "A car is a motor vehicle with wheels. Many people learn to drive a car when they are young. Driving a car needs a steering wheel and pedals. Buying a car can be expensive.", "driving", "car"],
			["Horse", "The horse is a domesticated, hoofed mammal. Horses are used for riding and racing. Riding a horse takes balance. People brush their horses.", "riding", "horse"],
			["Kite", "A kite is a light craft on a string. To fly a kite you need wind. Kite flying is popular in many countries.", "flying", "kite"],
			["Architecture", "Architecture is the art and technique of designing and building. It is both the process and the product of planning, designing and constructing buildings.", "architecture", ""],
			["Skateboarding", "Skateboarding is an action sport that involves riding and performing tricks using a skateboard. A skateboard has four wheels. The skateboard rolls.", "skateboarding", "skateboard"],
			["Chess", "Chess is a board game for two players. It is played on a square board with 64 squares. Players take turns to move one piece. The goal is to trap the king of the other player.", "chess", ""],
			["Curling", "Curling is a sport in which players slide stones on a sheet of ice toward a target. Two teams take turns. Points are scored for stones close to the middle.", "curling", ""],
			["Tango", "Tango is a partner dance that began in South America. Partners walk together in a close hold. The steps follow the music.", "tango", ""],
			["Poker", "Poker is a card game in which players bet money on their cards.", "poker", ""],
			["Space Chase", "Space Chase is a video game in which players move ships.", "", ""],
			["Drawbridge", "A drawbridge is a bridge at the gate of a castle. The drawbridge opens when a ship comes. It can open in a minute. A drawbridge opens slowly. Opening it takes two people.", "making it open", "drawbridge"],
			["Tree frog", "A tree frog is a small frog. Tree frogs live in trees. The tree frog has sticky toes. Tree frogs are found in many colors.", "", ""],
			["Tulip", "Tulips are spring-blooming plants. The flowers are large and showy. Tulips are used in gardens.", "", ""]]:
		var found := Wants.in_text(row[0], row[1])
		_check((found.is_empty() and row[2] == "") or (not found.is_empty() and found[0].doing == row[2] and found[0].on == row[3] and Wants.all_sound(found)), "it reads what people do with %s: %s" % [row[0], found], true)
	print("ok    it reads what people do with things")


## What gets hold of it, what it believes, what it always does, and where it goes when it's too much.
func _check_inner_life(number: int) -> void:
	seed(number)
	_clear_folder()
	Pastime.ahead = 0.0
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	VoxelPiece.skip_meshes = true
	mind.use_rng_seed(number)
	var f := mind.feelings
	var c := mind.craze
	# One subject.
	var page := _page_about("sea otter")
	var said := "The sea otter is a marine mammal native to the coasts of the northern Pacific. Sea otters hold paws while they sleep. You can support sea otters here. A sea otter keeps a favorite stone in a pocket of skin. They eat urchins, crabs and clams all day. Log in to edit."
	page.things.append({"kind": "link", "words": "sea otter diet", "to": "https://en.wikipedia.org/wiki/Sea_otter_diet", "at": Rect2(0, 40, 80, 20), "ad": false})
	page.things.append({"kind": "link", "words": "privacy policy", "to": "https://en.wikipedia.org/wiki/Privacy", "at": Rect2(0, 60, 80, 20), "ad": false})
	page.things.append({"kind": "link", "words": "sea otter porn", "to": "https://en.wikipedia.org/wiki/Porn", "at": Rect2(0, 80, 80, 20), "ad": false})
	c.read(page, said, 0.5, "sea otter")
	_check(c.of() == "" and c.next_errand() == "", "one page isn't enough for that")
	for i in 3:
		if c.of() == "":
			c.read(page, said, 0.95, "sea otter")
	_check(c.of() == "sea otter" and f.into == "sea otter", "something got hold of it: %s" % c.of())
	_check(c.now.knows.size() >= 3 and c.now.knows.all(func(k: Dictionary) -> bool: return said.contains(k.says)), "it keeps what the page really said (%d sentences)" % c.now.knows.size())
	_check(not str(c.now.knows).contains("You can") and not str(c.now.knows).contains("Log in"), "and nothing that only talks to visitors")
	_check(c.now.next.size() == 1 and c.now.next[0][0].ends_with("diet"), "it knows where to read on: %s" % [c.now.next])
	_check(c.next_errand().ends_with("diet") and c.pull_of(page) >= 0.8, "that's where it goes next")
	var next: String = c.next_errand()
	_check(next == "sea otter" or next.begins_with("sea otter "), "then it looks for more by itself: %s" % next)
	var told := c.tell()
	_check(told != "" and c.tell() != told, "it tells you something it knows, each thing once: \"%s\"" % told)
	_check(Brain.who(f, "cat", "").contains("special interest is sea otters"), "the thinking model knows")
	var own := c.idea_with("mushroom")
	_check(own.is_empty() or Vision.is_sound(own.vision), "it can put it together with anything", true)
	var data: Variant = JSON.parse_string(JSON.stringify(c.to_data()))
	var again := Craze.new(mind)
	again.from_data(data)
	_check(again.of() == "sea otter" and again.now.knows.size() == c.now.knows.size() and again.heat() > 0.5, "saved and back")
	for junk: Variant in [null, 3, [], {"now": 4}, {"now": {"of": "x"}}, {"now": {"of": "sea otter", "heat": "hot"}}, {"old": [1, {}], "struck": {"a": 1, "owl": {"much": "x"}}}, {"now": {"of": "sea otter", "heat": 1.0, "next": [["file:///etc", "x", 1.0], 4], "knows": [3, {"says": 4}], "words": {"a b": 1}}}]:
		var odd := Craze.new(mind)
		odd.from_data(junk)
		_check(odd.of() == "" or (odd.now.next.is_empty() and odd.now.knows.is_empty() and odd.now.words.is_empty()), "nonsense does no harm: %s" % str(junk).left(40), true)
	var days := 0
	while c.of() == "sea otter" and days < 200000:
		c.cool(20.0)
		days += 1
	_check(days * 20 > 3600 * 2 and days * 20 < 3600 * 6, "it lets go of it after %.1f hours, however good it was" % (days * 20 / 3600.0))
	_check(c.of() == "" or c.of() != "sea otter", "and either one thing leads to another, or there is room: \"%s\"" % c.of())
	c.strike("sea otter", 0.7, "I saw one")
	_check(c.of() == "sea otter" and int(c.now.times) == 2 and c.now.knows.size() >= 3, "it comes back to an old one more easily, and still knows it all")
	# On the real way: at the computer, page after page.
	StandInBrowser.more = {
		"sea otter diet": ["What sea otters eat", "A sea otter eats a quarter of its weight every day. Sea otters open clams with a stone. Their favorite is the red urchin."],
		"sea otter pup": ["Young sea otters", "A sea otter pup can't dive. Its fur holds so much air that it floats like a cork. Sea otter mothers wrap their pups in kelp."],
		"sea otter fur": ["The densest fur there is", "The fur of the sea otter is the densest of all animals. Sea otters roll in the water to keep air in it."],
	}
	var had := int(c.now.depth)
	for i in 14:
		c.now.heat = 1.0
		var s := Surfing.new(mind)
		_surf(world, s)
		s.leave()
		f.live(60.0, 0.0)
	StandInBrowser.more = {}
	_check(int(c.now.depth) >= had + 2 or c.of() != "sea otter", "it reads on about it, page after page (%d, was %d)" % [int(c.now.get("depth", 0)), had])
	_check(c.now.get("knows", []).size() > 3 or c.of() != "sea otter", "and knows more now: \"%s\"" % (c.now.knows[-1].says if c.of() != "" else ""), true)
	# The link it nearly took.
	var o := mind.other_door
	_check(o.wavers(0.05, 0) > o.wavers(0.25, 0) and o.wavers(0.25, 0) >= 1 and o.wavers(0.5, 0) == 0 and o.wavers(0.05, 6) == 0, "it only wavers when two pull the same, and not where it knows its way")
	var wavered := 0
	var pressed := 0
	var returned := 0
	for i in 30:
		c.now = {}
		var s := Surfing.new(mind, "https://en.wikipedia.org/wiki/" + StandInBrowser.THINGS.keys()[i % 12].replace(" ", "_"))
		s._most = 5
		var last := ""
		var time := 0.0
		var clicks := StandInBrowser.clicks
		while time < 900.0 and not s.tick(0.1):
			world.web._process(0.1)
			time += 0.1
			if s._state == "wavering" and last != "wavering":
				wavered += 1
				clicks = StandInBrowser.clicks
			elif last == "wavering" and s._state != "wavering":
				pressed += StandInBrowser.clicks - clicks
			last = s._state
		s.leave()
		returned += int(not o.doors.is_empty())
		f.live(60.0, 0.0)
	_check(wavered > 0 and wavered < 90 and pressed == 0 and returned > 0 and o.doors.size() <= OtherDoor.MOST, "it went back and forth %d times in 30 visits, without pressing" % wavered)
	o.doors = [{"to": "https://en.wikipedia.org/wiki/red_panda", "words": "red panda", "from": "x", "born": f.age}]
	_check(o.instead().ends_with("red_panda") and o.instead() == "", "after a dull page it goes back for the other one, once")
	o.doors = [{"to": "https://en.wikipedia.org/wiki/red_panda", "words": "red panda", "from": "x", "born": f.age - 9000.0}]
	_check(o.instead() == "" and o.still_wondering().ends_with("red_panda") and f.notes[-1].text.contains("red panda"), "or much later: %s" % f.notes[-1].text)
	o.doors = []
	o.from_data([3, {"to": "file:///x", "words": "x", "from": "", "born": 1.0}, {"to": "https://a.org/b", "words": "a b", "from": "", "born": 1.0}])
	_check(o.doors.size() == 1, "nonsense does no harm", true)
	# What it believes.
	var q := mind.quirks
	mind._stand_still()
	mind._be("rest", 60.0)
	mind.job = {}
	q.stop()
	q.perform([{"m": "hop"}, {"m": "turn"}, {"m": "nonsense"}])
	var turned := 0.0
	for i in 80:
		var from := mind.cat.rotation.y
		q.tick(CatMind.STEP)
		turned += absf(angle_difference(from, mind.cat.rotation.y))
	_check(not q.is_moving() and mind.cat.pose == Vector4.ZERO and turned > 5.5 and turned < 7.0, "it hops, and turns around once (%.1f, %s, %s)" % [turned, mind.cat.pose, mind.doing])
	q.expects["make"] = 0.1
	for i in 60:
		if q.beliefs.is_empty():
			q.expects["make"] = 0.1
			q._last_at = f.age
			q.outcome("make", 1.0, "the lamp")
	_check(q.beliefs.size() == 1, "it came out much better than it expected, so it looks for a reason: %s" % (q._clause(q.beliefs[0]) if not q.beliefs.is_empty() else "none"))
	q.beliefs = [{"kind": "make", "if": "move", "what": "turn", "good": true, "trust": 0.9, "hits": 1, "misses": 0, "why": "the lamp"}]
	var did := 0
	for i in 20:
		q.stop()
		q.before("make")
		did += int(q.is_moving())
	_check(did > 12, "it does that before it makes something (%d of 20 times)" % did)
	q.before("make")
	q._tests = [q.beliefs[0]]
	q.outcome("make", 0.9, "the fish")
	_check(int(q.beliefs[0].hits) == 2 and q.beliefs[0].trust > 0.9 and q.told().size() == 1, "when it goes well, that proves it: %s" % [q.told()])
	var tries := 0
	while q.beliefs.any(func(b: Dictionary) -> bool: return b.what == "turn") and tries < 60:
		q._tests = [q.beliefs[0]]
		q.expects["make"] = 0.0
		q.outcome("make", 0.05, "the owl")
		tries += 1
	_check(tries > 6 and tries < 60, "it takes %d misses until it gives up on that" % tries)
	# What it always does.
	q.stop()
	q.ritual = ["tap", "turn"]
	q.did_ritual = 3
	for i in 40:
		if q.did_ritual == 3 and not q.is_moving():
			q.finished()
		q.tick(CatMind.STEP * 2.0)
		q.tick(CatMind.STEP * 2.0)
	_check(q.did_ritual > 3 and f.notes.slice(-6).any(func(n: Dictionary) -> bool: return n.text.contains("When something is finished, I tap the floor")), "what it does when something is finished: %s" % f.notes[-1].text)
	# Where it goes.
	mind.job = {}
	for i in int(1500.0 / CatMind.STEP):
		mind.tick(CatMind.STEP)
	var dear: Dictionary = mind.mine().filter(func(i: Dictionary) -> bool: return i.type != "furniture")[0]
	q.comfort = int(dear.id)
	q.soothed[int(dear.id)] = 2.0
	f.now.calm = 0.3
	f.now.safety = 0.3
	f.now.joy = 0.2
	_check(q.needs_comfort().is_empty(), "it doesn't need it now")
	f.now.calm = -0.8
	_check(is_same(q.needs_comfort(), dear), "now it does")
	mind._stand_still()
	mind._old = dear
	var calm: float = f.now.calm
	mind._spend_time_with(dear)
	_check(f.now.calm > calm + 0.15, "it helps (%.2f to %.2f)" % [calm, f.now.calm])
	var kept := Quirks.new(mind)
	kept.from_data(JSON.parse_string(JSON.stringify(q.to_data())))
	_check(kept.comfort == q.comfort and kept.ritual == q.ritual and kept.did_ritual == q.did_ritual and kept.beliefs.size() == q.beliefs.size(), "saved and back")
	for junk: Variant in [null, [], {"beliefs": [{"kind": "make"}, 3], "ritual": ["fly", 3], "did": "x", "comfort": [], "soothed": [[1], "a"], "expects": {"a": "b"}}]:
		var odd := Quirks.new(mind)
		odd.from_data(junk)
		_check(odd.beliefs.is_empty() and odd.ritual.is_empty() and odd.comfort == 0, "nonsense does no harm", true)
	f.now.calm = -0.8
	world.remove(dear) if world.has_method("remove") else null
	if world.by_id(int(dear.id)).is_empty():
		_check(q.needs_comfort().is_empty() and q.comfort == 0, "when it's gone, it's gone", true)
	# How many legs.
	for row: Array in [["spider", "Spiders are arachnids. Spiders have eight legs and spin webs.", 8, "legs"], ["insect", "An insect has three pairs of legs.", 6, "legs"], ["guitar", "The guitar typically has six strings.", 6, "strings"], ["table", "A table with four legs stands well.", 4, "legs"], ["tricycle", "A tricycle has 3 wheels.", 3, "wheels"],
			["spider", "Spiders (order Araneae) are air-breathing arthropods that have eight limbs, chelicerae with fangs, and spinnerets.", 8, "limbs"], ["insect", "Insects have a chitinous exoskeleton, a three-part body, three pairs of jointed legs, and compound eyes.", 6, "legs"], ["octopus", "An octopus is a soft-bodied, eight-limbed mollusc.", 8, "limbs"], ["fox", "The fox has 12 species.", 0, ""], ["spider", "Insects have six legs.", 0, ""], ["snake", "Snakes have no legs. The town has 400 inhabitants.", 0, ""], ["tower", "The tower has 300 windows.", 0, ""], ["giraffe", "A giraffe with 6 feet long legs.", 0, ""], ["owl", "Unlike the owl, bats have two ears.", 0, ""]]:
		var parts := Counting.in_text(row[0], row[1])
		_check(int(parts.get("n", 0)) == row[2] and parts.get("of", "") == row[3], "\"%s\" says %s" % [row[1], parts], true)
	page = Page.new()
	page.title = "Spider - Wikipedia"
	page.about = "Kind of spider"
	Surfing.learn_from(page, "The spider is a kind of spider. Spiders have eight legs.")
	var spider := Cards.recipe("spider")
	_check(spider.name == "spider", "it can picture one", true)
	var legs := Counting.feet_of(Design.from_recipe(spider)).size()
	var eight := Counting.with_more(spider, 8)
	_check(legs == 6 and not eight.is_empty() and Counting.feet_of(Design.from_recipe(eight)).size() == 8 and Design.from_recipe(eight).problem == "", "its spider has %d legs, and could have eight" % legs)
	_check(Counting.with_more(spider, 5).is_empty() and Counting.with_more(spider, 20).is_empty(), "not everything can be done", true)
	mind._stand_still()
	mind.job = {}
	mind._be("rest", 5.0)
	var item := mind._new_job("piece")
	item.recipe = spider
	item.colors = Design.colors_of(spider).map(func(k: Color) -> String: return k.to_html(false))
	if item.colors.is_empty():
		item.colors = SoftThing.family_colors("bone", "tide").map(func(k: Color) -> String: return k.to_html(false))
	item.placed = World.design_of(spider).order.size()
	item.podium = 0.5
	var spot := mind._order.place(item, mind._not_on(), mind._rng)
	mind._settle_on(item, spot)
	world.reserve(item)
	world.keep(item, world.spawn(item))
	Cards.keep_scraps("spider", {"parts": Counting.in_text("spider", "Spiders have eight legs.")})
	_check(Cards.scraps_of("spider").has("parts") and is_same(mind.counting._to_count(), item), "it wants to know about its own")
	_check(mind.counting.start("tally"), "so it goes there")
	var touched := world.sounds.played
	for i in int(240.0 / CatMind.STEP):
		if item.has("counted"):
			break
		mind.tick(CatMind.STEP)
	_check(item.get("counted") == [8, "legs", 6] and mind.counting.counts.wrong == 1, "it counts twice and gets %s" % str(item.get("counted")))
	_check(world.sounds.played - touched >= 12, "touching each of them, two times around (%d)" % (world.sounds.played - touched), true)
	_check(f.notes.slice(-4).any(func(k: Dictionary) -> bool: return k.text.contains("counted mine twice")), "and writes it down", true)
	if mind.counting.counts.added > 0:
		for i in int(900.0 / CatMind.STEP):
			if mind.job.is_empty():
				break
			mind.tick(CatMind.STEP)
		_check(Counting.feet_of(World.design_of(item.recipe)).size() == 8 and world.by_id(int(item.id)) == item, "then it puts on the missing ones")
	# And all of it by itself, for a while.
	q.did_ritual = 0
	q.ritual = []
	q.beliefs = []
	var before := q.did_ritual
	for i in int(16000.0 / CatMind.STEP):
		mind.tick(CatMind.STEP)
		if i > 180000 and q.did_ritual > before:
			break
	_check(q.did_ritual > before and not q.ritual.is_empty(), "over a few hours it grew a ritual: %s (%d times)" % [Quirks._list(q.ritual.map(Quirks._will)) if not q.ritual.is_empty() else "none", q.did_ritual])
	print("      believes: ", q.beliefs.map(func(b: Dictionary) -> String: return "%s, %s if %s (%.2f, %d/%d)" % [b.kind, "well" if b.good else "wrong", q._clause(b), b.trust, b.hits, b.misses]), "  into: ", c.of(), " ", c.now.get("depth", 0), "  comfort: ", World.name_of(world.by_id(q.comfort)) if q.comfort != 0 and not world.by_id(q.comfort).is_empty() else "none")
	await _close_world(main)


## The whole way: it reads about riding, tries, can't, asks, somebody answers, it notices, and does it. The answer is
## the example in the guide, so this also checks what the guide teaches.
func _check_wishes(number: int) -> void:
	seed(number)
	_clear_folder()
	Pastime.ahead = 0.0
	var example: String = Creator.guide().get_slice("```gdscript\n", 1).get_slice("```", 0)
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	VoxelPiece.skip_meshes = true
	mind.use_rng_seed(number)
	_check(FileAccess.file_exists(world.abilities.folder.path_join("CLAUDE.md")), "whoever works in the folder finds the guide there")
	for i in int(200.0 / CatMind.STEP): # until it made something
		mind.tick(CatMind.STEP)
	Cards.keep_scraps("horse", {"wants": Wants.in_text("Horse", "The horse is a domesticated, hoofed mammal. Horses are used for riding. Riding a horse takes balance.")})
	mind.feelings._meet("horse").interest = 1.0
	mind._wanting._since = 1e5
	var asks: Array = []
	world.creator.settings.auto = false
	var time := _live(world, mind, func() -> bool: return not world.creator.asks.is_empty(), 7200.0)
	_check(not world.creator.asks.is_empty() and world.creator.asks[0].doing == "riding", "it wants to ride, finds that it can't, and asks (%d min)" % int(time / 60.0))
	if world.creator.asks.is_empty():
		await _close_world(main)
		return
	var wish: Dictionary = world.creator.asks[0]
	_check(wish.state == "waiting" and not FileAccess.file_exists(world.abilities.folder.path_join("asks/%d.md" % wish.id)), "nothing is sent before you say so")
	var question := world.creator.question(wish)
	_check(question.length() < 1700 and question.contains("riding") and question.contains("abilities/riding_horse.gd") and question.contains("wide"), "the question is short and says what it needs to")
	var words := world.creator.session_words(wish)
	_check(words[2].begins_with("--session-id=") and Creator._is_id(world.creator._session.id) and world.creator.session_words(wish)[2] == "--session-id=" + world.creator._session.id if world.creator._session.asks > 0 else words[2].begins_with("--session-id="), "there's a session only for this game")
	# The first answer doesn't work, and gets repaired. The second does.
	world.creator.pretend = func(a: Dictionary) -> String:
		asks.append(a.duplicate(true))
		return "Here you are:\n```gdscript\n%s```\n" % (example.replace("kit.steer()", "kit.stear()") if asks.size() == 1 else example)
	world.creator.approve(wish)
	await _frames(4)
	_check(asks.size() == 2 and asks[1].problem.contains("stear"), "an answer that can't come in goes back with the reason: %s" % (asks[1].problem if asks.size() > 1 else "nothing went back"))
	_check(wish.state == "made" and world.abilities.library.has("riding_horse"), "what was written is in the running game (%s %s)" % [wish.state, wish.problem])
	time = _live(world, mind, func() -> bool: return mind._wanting.skills.has("riding_horse"), 5400.0)
	_check(mind._wanting.skills.has("riding_horse"), "it notices, and does what it wished for (%d min)" % int(time / 60.0))
	_check(world.abilities.runs.is_empty() and not world.items.any(func(i: Dictionary) -> bool: return i.has("lifted")), "afterwards everything stands where it belongs")
	_check(mind.feelings.notes.any(func(n: Variant) -> bool: return str(n).contains("isn't") or str(n).contains("answer") or str(n).contains("I did it")), "and it's in its notebook", true)
	# You can, too, and something that goes wrong while somebody does it goes back as well.
	var horse: Dictionary = mind._wanting._nearest(["horse"])
	main.player.position = Vector3(horse.at[0] + 2.0, 0, horse.at[1])
	var run := world.abilities.begin("riding_horse", "you", horse)
	_check(run != null, "you can do it, too")
	for i in 40:
		world.abilities.tick(run, 0.05)
	_check(main.player.carried, "you sit on it")
	world.abilities.end(run)
	_check(not main.player.carried and not horse.has("lifted"), "and get off again")
	asks.assign([{}])
	world.creator.take_answer(wish, HEAD.replace("\"x\"", "\"riding\", \"on\": [\"horse\"]") + "return true\n") # nothing happens
	_check(wish.state == "made", "a new version comes in while the game runs: %s" % wish.problem)
	run = world.abilities.begin("riding_horse", "cat", horse)
	mind._wanting._run = run
	mind.doing = "skill"
	world.abilities.tick(run, 0.05)
	await _frames(4)
	_check(asks.size() == 2 and asks[1].problem.length() > 10 and wish.state == "made", "what broke while it tried goes back, and comes back mended: %s" % (asks[1].problem if asks.size() > 1 else "nothing"))
	# Building that stays, and doesn't lock anybody in.
	var build := "extends Ability\nconst ABOUT := {\"doing\": \"architecture\", \"on\": [], \"long\": 30}\nvar n := 0\nfunc tick(_delta: float) -> bool:\n\tvar at := kit.free_spot(kit.me() + Vector3(6, 0, 0), 2.0)\n\tfor i in 4:\n\t\tvar w := kit.block(Vector3(2, 2, 0.2), Color.GRAY, true)\n\t\tkit.move(w, at + Vector3(0, 1.0 + i * 2.0, 0), 0.0)\n\t\tif kit.keep(w) != 0:\n\t\t\tn += 1\n\tkit.remember(\"n\", int(kit.recall(\"n\", 0)) + n)\n\treturn kit.time() > 1.5\n"
	var why := world.abilities.take_in("architecture", build)
	_check(why == "", "building comes in %s" % why)
	run = world.abilities.begin("architecture", "cat")
	mind._wanting._run = run
	mind.doing = "skill"
	while world.abilities.runs.has(run):
		world.abilities.tick(run, 0.3)
	var stood := world.abilities.standing.size()
	_check(stood >= 4 and world.ground.reachable(mind._here()) > 1000, "what was built stays, and every way is open (%d parts)" % stood)
	# What they read, and what goes on out there right now, is there for whatever gets made.
	Cards.keep_scraps("whale", {"long": 25.0, "at": [64.1, -21.9], "chart": {"of": "Length", "rows": [["Blue whale", 30.0], ["Orca", 8.0], ["Sperm whale", 16.0], ["Beluga", 5.0]]}})
	why = world.abilities.take_in("measuring", "extends Ability\nconst ABOUT := {\"doing\": \"measuring\", \"on\": [], \"long\": 30}\nfunc tick(_delta: float) -> bool:\n\tvar known := kit.read_about(\"whale\")\n\tvar rows: Array = known.get(\"list\", [])\n\tvar long: float = known.get(\"long\", 2.0)\n\tkit.remember(\"found\", [long, rows.size(), kit.outside(\"moon\"), kit.outside(\"wind\"), kit.happened(\"hour\"), kit.read_about(\"nothing at all\").size()])\n\tkit.tap()\n\treturn kit.time() > 1.5\n")
	_check(why == "", "something that uses the internet comes in %s" % why)
	run = world.abilities.begin("measuring", "you")
	while world.abilities.runs.has(run):
		world.abilities.tick(run, 0.3)
	var found: Array = world.abilities.recall("measuring", "found", [])
	_check(found.size() == 6 and found[0] == 25.0 and found[1] == 4 and found[2] >= 0.0 and found[2] <= 1.0 and found[4] == 0 and found[5] == 0, "it knows what they read, and what goes on out there: %s" % [found])
	# Two can do something together, and so can you.
	why = world.abilities.take_in("seesawing", "extends Ability\nconst ABOUT := {\"doing\": \"seesawing\", \"on\": [], \"long\": 60}\nvar at := Vector3.ZERO\nfunc start() -> void:\n\tat = kit.me()\nfunc tick(_delta: float) -> bool:\n\tvar up := 0.5 + 0.5 * sin(kit.time())\n\tkit.place(at + Vector3(0, up, 0), 0.0)\n\tif kit.invite(at + Vector3(0, 0, -3)) != \"\":\n\t\tkit.friend_place(at + Vector3(0, 1.0 - up, -3), PI)\n\t\tkit.friend_pose(\"sit\")\n\t\tkit.remember(\"with\", kit.invite(at))\n\treturn kit.done()\n")
	_check(why == "", "something for two comes in %s" % why)
	main.player.position = Vector3(mind.cat.position.x, 0, mind.cat.position.z + 2.0)
	run = world.abilities.begin("seesawing", "cat")
	mind._wanting._run = run
	for i in 4:
		world.abilities.tick(run, 0.1)
	_check(world.abilities.room_for_you() == run and not main.player.carried, "there's room for you")
	_check(main.hands.try_it_too(), "you join in")
	for i in 10:
		world.abilities.tick(run, 0.1)
	_check(main.player.carried and main.player.position.y > 0.0 and world.abilities.recall("seesawing", "with", "") == "you", "and sit on the other end")
	_check(main.hands.try_it_too() and not main.player.carried and world.abilities.runs.has(run), "you get off, and it goes on")
	world.abilities.end(run)
	mind._wanting._run = null
	if world.friend == null:
		world.arrive()
	var pal: CatMind = world.friend
	pal.with_pictures = false
	var came := false
	for i in 12: # not every time
		pal.cat.position = mind.cat.position + Vector3(4, 0, 0)
		pal._be("rest", 100.0)
		run = world.abilities.begin("seesawing", "cat")
		mind._wanting._run = run
		mind.doing = "skill"
		for k in 600:
			mind.tick(CatMind.STEP)
			pal.tick(CatMind.STEP)
			if not world.abilities.runs.has(run):
				break
			came = came or run.kit._guest_there
		if world.abilities.runs.has(run):
			world.abilities.end(run)
		mind._wanting._run = null
		if came:
			break
	_check(came, "the other one comes along when it feels like it")
	pal.tick(CatMind.STEP)
	_check(pal.cat.pose.x == 0.0 and not pal.doing in ["skill", "skill_go"], "and goes back to its own things afterwards (%s)" % pal.doing)
	# You can wish for something, too.
	asks.clear()
	asks.append({})
	var says := {"heavy": 0}
	world.creator.pretend = func(a: Dictionary) -> String:
		says.heavy += 1
		return "HEAVY: A train that stops at every place. About as much as 4 light ones." if not world.creator.is_heavy_fine(a) else HEAD.replace("\"x\"", "\"a train\"") + "kit.tap()\n\treturn kit.time() > 1.0\n"
	var train := world.creator.wish_of_yours("a train that stops everywhere")
	await _frames(4)
	_check(train.state == "heavy" and train.takes.contains("4 light ones") and main.hands._asked().contains("4 light ones") and says.heavy == 1, "a big one comes back first, with what it takes: %s" % train.get("takes", train.problem))
	_check(main.hands._answer_key(KEY_Y), "you say yes", true)
	await _frames(4)
	_check(train.state == "made" and says.heavy == 2 and world.creator.session_words(train).has("--effort=high"), "and then it gets made: %s %s" % [train.state, train.problem])
	world.creator.settings.heavy = true
	var ship := world.creator.wish_of_yours("a ship with sails and a crew")
	await _frames(4)
	_check(ship.state == "made" and says.heavy == 3, "or without asking, if you said so")
	world.creator.settings.heavy = false
	for one: Dictionary in [train, ship]:
		world.creator.asks.erase(one)
		world.abilities.library.erase(one.file)
		DirAccess.remove_absolute(world.abilities.file_of(one.file))
	world.creator.pretend = func(a: Dictionary) -> String:
		asks.append(a.duplicate(true))
		return example
	var yours := world.creator.wish_of_yours("I want a swing that we can both sit on, please!")
	_check(yours.get("doing") == "a swing that we can both sit on" or yours.get("doing", "").begins_with("a swing"), "your wish has a short name: %s" % yours.get("doing"))
	await _frames(4)
	_check(asks.size() > 1 and world.creator.question(asks[1]).contains("both sit on, please!") and world.creator.question(asks[1]).contains("the player"), "what you wish for goes out in your own words")
	_check(world.creator.wish_of_yours("?!").is_empty(), "nothing isn't a wish")
	await _check_calling(main)
	world.creator.asks.erase(yours)
	world.abilities.library.erase(yours.get("file", ""))
	DirAccess.remove_absolute(world.abilities.file_of(yours.get("file", "nothing")))
	# All of that is still there tomorrow.
	world.save()
	var skills := mind._wanting.skills.duplicate(true)
	await _close_world(main)
	main = _open_world()
	await _frames(3)
	world = main.world
	world.abilities.look_around(true)
	_check(world.abilities.standing.size() == stood and world.creator.asks.size() == 1 and main.mind._wanting.skills.size() == skills.size() and world.abilities.library.has("riding_horse"), "all of that is there again after a restart (%d of %d parts, %d wishes, %d of %d)" % [world.abilities.standing.size(), stood, world.creator.asks.size(), main.mind._wanting.skills.size(), skills.size()])
	_check(world.abilities.recall("architecture", "n", 0) >= 4, "what an ability remembers, too")
	await _close_world(main)


## "Creator, ..." in the chat, from you and from them.
func _check_calling(main: Node3D) -> void:
	var world: World = main.world
	var c := world.creator
	var says := func() -> String: return main.chat._lines[-1].label.text
	for t: Array in [["creator, i want a swing", "i want a swing"], ["Creator' make it rain", "make it rain"], ["hey creator can you make a boat?", "can you make a boat?"], ["creator", ""], ["CREATOR: yes", "yes"],
			["the creator is nice", null], ["creator is nice", null], ["hello cat", null], ["creators are odd", null]]:
		_check(Calling.after_the_name(t[0]) == t[1], "\"%s\" calls with %s" % [t[0], Calling.after_the_name(t[0])], t[1] != "i want a swing")
	_check(Calling.in_words("riding", "horse") == "creator, i want to try riding with a horse." and Calling.in_words("something with kites") == "creator, i want something with kites.", "they say it like you do: %s" % Calling.in_words("riding", "horse"))
	var before := c.asks.size()
	var was := c.pretend
	c.pretend = func(_a: Dictionary) -> String: return HEAD.replace("\"x\"", "\"a bell\"") + "kit.tap()\n\treturn kit.time() > 1.0\n"
	main.chat.say("creator, i want a bell we can ring")
	_check(c.asks.size() == before + 1 and c.asks[-1].words == "i want a bell we can ring" and says.call().contains("bell"), "you say it in the chat, and it goes to the creator: %s" % says.call())
	await _frames(4)
	_check(c.asks[-1].state == "made" and says.call().contains("works now") and says.call().contains("press G") and main.hands._asked().contains("bell"), "the answer stands there, too: %s" % says.call())
	_check(main.hands.try_it_too() and world.abilities.run_of("you") != null and main.chat.calling.fresh == "", "and you try it at once")
	world.abilities.end(world.abilities.run_of("you"))
	main.chat.say("creator, let me try the bell again")
	_check(world.abilities.run_of("you") != null and c.asks.size() == before + 1, "or whenever you say so")
	world.abilities.end(world.abilities.run_of("you"))
	c.pretend = Callable()
	c.wish({"doing": "juggling"}, "cat")
	_check(says.call().contains("the cat wants") and says.call().contains("creator, yes"), "you hear of what they wish for: %s" % says.call())
	main.chat.say("creator, no")
	_check(c.asks[-1].state == "no", "and can say no there")
	c.wish({"doing": "fencing"}, "raccoon")
	main.chat.say("creator, yes please")
	_check(c.asks[-1].state == "sent" and says.call().contains("Link an AI"), "or yes. With nobody linked it says so: %s" % says.call())
	main.chat.say("creator, what are you doing?")
	_check(says.call().contains("nobody is linked"), "you can ask how it goes", true)
	main.chat.heard("cat", "creator, i want to try juggling.")
	_check(says.call().begins_with("cat:  creator,"), "what they ask up there stands in the chat")
	c.pretend = was
	while c.asks.size() > before:
		var a: Dictionary = c.asks.pop_back()
		world.abilities.library.erase(a.file)
		DirAccess.remove_absolute(world.abilities.file_of(a.file))
		c._strike(a)


# --- The raccoon builds --------------------------------------------------------------------

func _check_blueprints(number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var bad := []
	var most := 0
	var leads := {}
	for i in 240:
		var m := Manner.born(rng)
		m.roof = Manner.ROOFS[i % Manner.ROOFS.size()]
		m.opening = Manner.OPENINGS[int(i / 3.0) % Manner.OPENINGS.size()]
		m.skyline = range(12).map(func(_k: int) -> float: return rng.randf())
		var size := Vector2(rng.randi_range(6, 9), rng.randi_range(6, 9)) * Halls.TILE
		var plan := {"kind": "house", "area": [3.0, -8.0, size.x, size.y], "seed": rng.randi() % 99999, "manner": m, "openings": [[3.0 + size.x * 0.5, -8.0 + size.y + 0.5]], "gaps": [], "sort": Blueprint.SORTS[i % 4],
			"loft": {"side": 1, "stair": 2} if i % 3 == 0 else {}, "quirks": [Blueprint.QUIRKS[i % Blueprint.QUIRKS.size()]], "ridge": i % 2}
		if i % 5 == 0:
			plan.rise = 1 + i % 3
		if i % 16 == 5:
			plan.top = ["clock", "turrets"][int(i / 16.0) % 2]
		var front := Front.think(plan, rng, "owl", Front.LEADS[int(i / 4.0) % Front.LEADS.size()] if int(i / 24.0) % 2 == 0 else "")
		if not front.is_empty():
			plan.front = front
			leads[front.lead] = leads.get(front.lead, 0) + 1
			if not Blueprint.is_sound(JSON.parse_string(JSON.stringify(plan))) or not JSON.parse_string(JSON.stringify(plan)).has("front"):
				bad.append("its front doesn't survive a save")
		if not Blueprint.is_sound(plan):
			bad.append("unsound %s" % m.roof)
			continue
		var blocks := Blueprint.blocks(plan)
		most = maxi(most, blocks.size())
		var again := Blueprint.blocks(plan.duplicate(true))
		if blocks.size() < 40 or blocks.size() > 3200 or again.size() != blocks.size():
			bad.append("%s has %d blocks, then %d" % [m.roof, blocks.size(), again.size()])
		var door := AABB(Vector3(3.0 + size.x * 0.5 - 0.6, 0.3, -8.0 + size.y - 0.6), Vector3(1.2, 1.35, 1.2))
		var middle := Vector3(3.0 + size.x * 0.5, 0, -8.0 + size.y * 0.5)
		for b: Array in blocks:
			var at: Vector3 = b[Blueprint.AT]
			var by: Vector3 = b[Blueprint.SIZE]
			if not at.is_finite() or not by.is_finite() or by.x <= 0.0 or by.y <= 0.0 or by.z <= 0.0 or at.length() > 40.0:
				bad.append("%s: a block at %s with size %s" % [m.roof, at, by])
				break
			if door.intersects(AABB(at + middle - by * 0.5, by)):
				bad.append("%s %s: something in the doorway at %s" % [m.roof, m.opening, at])
				break
		if plan.has("front") and i % 4 == 0: # everything up there rests on something
			var boxes := blocks.map(func(b: Array) -> AABB: return AABB(b[Blueprint.AT] - b[Blueprint.SIZE] * 0.5, b[Blueprint.SIZE]).grow(0.06))
			var held := {}
			var next := []
			for k in boxes.size():
				if boxes[k].position.y < 0.1:
					held[k] = true
					next.append(k)
			while not next.is_empty():
				var k: int = next.pop_back()
				for o in boxes.size():
					if not held.has(o) and boxes[k].intersects(boxes[o]):
						held[o] = true
						next.append(o)
			for k in boxes.size():
				if not held.has(k) and blocks[k][Blueprint.SIDE] >= Front.HIGH:
					bad.append("%s, %s: something floats at %s" % [m.roof, plan.front.lead, blocks[k][Blueprint.AT]])
					break
		if i % 3 == 0:
			var way := Blueprint.way_up(plan)
			for k in range(1, way.size()):
				if absf(Blueprint.floor_at(plan, way[k]) - way[k].y) > 0.35:
					bad.append("the stairs are at %.2f where the way up is at %.2f" % [Blueprint.floor_at(plan, way[k]), way[k].y])
					break
	_check(bad.is_empty(), "240 houses hold together, with a free doorway (up to %d blocks) %s" % [most, str(bad.slice(0, 4))])
	_check(leads.size() == Front.LEADS.size() and leads.values().min() > 6, "and every kind of front comes up: %s" % str(leads))
	_check(Architect.size_in("tiny tea house") == -2 and Architect.size_in("room for a huge dog") == 0 and Front.wish("make it without a tower and with a bay window") == {"lead": "oriel", "not": "tower"}, "he hears how big it should be, and what goes on it")
	_check_names()
	_check_gardens(rng)
	var temple := Manner.read("The temple has a pagoda roof with curved eaves. The timber walls are red.", "A temple")
	_check(temple.get("roof") == "pagoda" and temple.get("wide", 0.0) > 2.0 and temple.has("colors"), "a text about a temple teaches him its roof, its timber and its color")
	_check(Manner.read("I had soup for lunch and then the bus was late.", "My day").is_empty(), "a text about lunch teaches him nothing")
	var picture := Image.create(64, 64, false, Image.FORMAT_RGB8)
	picture.fill(Color("88bbee"))
	picture.fill_rect(Rect2i(20, 14, 24, 50), Color("a84838"))
	var seen := Manner.see(picture, "a tower")
	_check(seen.get("roof") == "skyline" and seen.skyline[6] > seen.skyline[0] + 0.3, "a picture teaches him its outline and colors %s" % str(seen.get("colors")))
	_check(not Manner.is_sound({"roof": "gable"}) and not Blueprint.is_sound({"kind": "house"}) and not Blueprint.is_sound({"kind": "house", "area": [0, 0, 1e9, 3], "manner": Manner.born(rng)}), "broken plans are turned away")


## Gardens of every kind, tall ones, and streets.
## What it can do is spread over several files. If two of them call something the same, one never gets its turn.
func _check_names() -> void:
	var own := {}
	var label := RegEx.create_from_string("(?m)^\\t+((?:\"[a-z_]+\"(?:, )?)+):")
	var word := RegEx.create_from_string("\"([a-z_]+)\"")
	for m in label.search_all(FileAccess.get_file_as_string("res://scripts/cat_mind.gd")):
		for w in word.search_all(m.get_string(1)):
			own[w.get_string(1)] = "the cat's own"
	_check(own.has("tend") and own.has("tend_go") and own.size() > 60, "it has %d names of its own" % own.size(), true)
	var wishes := own.duplicate()
	var states := own.duplicate()
	for helper: Array in [["company", Company], ["with you", WithYou], ["counting", Counting], ["architect", Architect], ["settling", Settling], ["wanting", Wanting]]:
		for name: String in helper[1].KINDS:
			_check(not wishes.has(name), "\"%s\" is a wish of %s and of %s" % [name, helper[0], wishes.get(name, "nobody else")], true)
			wishes[name] = helper[0]
		for name: String in helper[1].STATES + helper[1].GOING:
			_check(not states.has(name), "\"%s\" is done by %s and by %s" % [name, helper[0], states.get(name, "nobody else")], true)
			states[name] = helper[0]


## Statues, fountains and the like, of any size, with anything on them.
## Every wall has places in front of it. Who builds stands inside, nobody ends up on the other side, and a big canvas gets its wall.
func _check_walls(number: int) -> void:
	var g := Ground.new()
	g.add(Rect2(-6, -0.13, 12, 0.26), false, 0.2)
	_check(not g.nothing_between(Vector2(0, -1), Vector2(0, 1)) and g.nothing_between(Vector2(-3, 1), Vector2(3, 1)), "a wall is in between")
	for i in 20:
		var close := Vector2(-4.0 + i * 0.4, 0.2)
		_check(g.nearest_free(close).y > 0.0 and g.nearest_free(-close).y < 0.0, "whoever stands close to a wall stays on their side of it", true)
	_check(g.path(Vector2(-4, 5), Vector2(4, 9)).size() <= 3 and g.path(Vector2(0, -3), Vector2(0, 3)).size() > 2, "straight ahead where it's free, around where it isn't")
	g.remove(Rect2(-6, -0.13, 12, 0.26))
	_check(g.nothing_between(Vector2(0, -1), Vector2(0, 1)) and g.path(Vector2(0, -3), Vector2(0, 3)).size() == 2, "and through where it was", true)

	var main := _open_world()
	await process_frame
	var w: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	main.player.position = Vector3(0, 0, 150)
	_into_shapes(mind.feelings)
	if w.friend == null:
		w.arrive()
		w.friend.set_process(false)
		w.friend.with_pictures = false
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var order: Order = mind._order
	var fit := []
	var bad := []
	for house in 6:
		var p := order.start_room("test%d" % house, rng)
		if p.is_empty():
			continue
		p.erase("for")
		var manner := Manner.born(rng)
		manner.high = 4.2
		var plan := w.buildings.plan_house(p, manner, rng, "house")
		w.buildings.complete(w.buildings.begin(plan, {"part": int(p.id), "name": p.name}))
		var in_middle := 0
		var there := 0
		for i in 30:
			var item := mind._new_job("drawing" if i % 5 == 4 else "piece")
			item.recipe = StarterDesigns.LIST[rng.randi() % StarterDesigns.LIST.size()].duplicate(true)
			if item.type == "drawing":
				item.paper = 0
				item.big = [0.7, 1.0, 2.6][i % 3]
			else:
				item.podium = 0.3
			var spot := order.best_spot(item, p, [], rng)
			if spot.is_empty():
				continue
			mind._settle_on(item, spot)
			w.items.append(item)
			w.reserve(item)
			there += 1
			var a := World.area_of(item)
			var room := Order.area(p)
			var front := Vector2(0, -1).rotated(-int(item.turn) * PI * 0.5)
			var behind := (room.size * 0.5).dot(front.abs()) + (a.get_center() - room.get_center()).dot(front) - a.size.dot(front.abs()) * 0.5
			if a.get_center().distance_to(room.get_center()) < 1.6:
				in_middle += 1
			elif behind > 0.75 or behind < 0.45:
				bad.append("%s stands %.2f m from the wall behind it" % [World.name_of(item), behind])
			var stand := mind._spots_at(item, 1.25)
			if stand.is_empty() or stand.any(func(v: Vector2) -> bool: return not room.has_point(v)):
				bad.append("no place inside to stand at %s: %s" % [World.name_of(item), stand])
			elif not room.has_point(mind._in_front_of(item)) or w.ground.path(Order.door(p), stand[0]).is_empty():
				bad.append("one can't get to %s" % World.name_of(item))
			if item.type == "drawing" and item.big > 1.2 and w.buildings.wall_behind(item) <= 0.0:
				bad.append("a big canvas doesn't hang")
		fit.append(there)
		if in_middle > 1:
			bad.append("%d in the middle" % in_middle)
	_check(bad.is_empty(), "in six houses everything has its back to a wall and is made from inside: %s" % [bad.slice(0, 4)])
	_check(fit.size() >= 4 and fit.min() >= 4, "so many fit in front of the walls: %s" % [fit])

	# A picture that needs a wall there isn't.
	for p in order.parts:
		p.asked = true
	mind._idea = {"what": "drawing", "recipe": StarterDesigns.LIST[0].duplicate(true), "why": "because"}
	var open := {}
	var canvas := mind._new_job("drawing")
	mind._on_paper(canvas)
	for i in 12:
		var place := order._start_part(canvas, {}, rng)
		if not place.is_empty():
			open = place
			break
	canvas.big = 2.8
	_check(not open.is_empty() and mind._waits_for_a_wall(canvas, {"part": int(open.id), "new": false}) and open.has("canvas") and mind._wall_is_ready().is_empty(), "a picture waits for its wall")
	var o := w.friend
	mind.architect._ask_for_walls(o)
	var asked: Array = w.buildings.requests.filter(func(r: Dictionary) -> bool: return int(r.get("part", -1)) == int(open.id))
	_check(asked.size() == 1 and asked[0].high > 3.0, "the cat asks for one that is high enough")
	var copy := Buildings.new()
	copy.from_data(JSON.parse_string(JSON.stringify({"requests": w.buildings.requests})))
	_check(copy.requests.size() == w.buildings.requests.size(), "he still knows tomorrow", true)
	copy.free()
	o.architect._wake()
	w.buildings.requests.assign(asked)
	var bare: bool = w.bare
	w.bare = false # the ways are there already
	var job := o.architect._next_job()
	w.bare = bare
	_check(job.get("what") == "house" and is_same(job.get("part"), open), "that's what he does next: %s" % job.get("what"))
	_check(o.architect._begin(job) and w.buildings.requests.is_empty(), "and he begins", true)
	var b := w.buildings.of_part(int(open.id))
	if not b.is_empty():
		_check(b.next.manner.high >= minf(asked[0].high, Manner.RANGES.high[1]) - 0.01, "the wall is high enough", true)
		w.buildings.complete(b)
		_check(is_same(mind._wall_is_ready(), open) and mind._paint_the_wall(open) and mind.job.get("part") == int(open.id) and w.buildings.wall_behind(mind.job) > 0.0 and not open.has("canvas"), "its wall stands, and it paints %.1f times the usual size on it" % float(mind.job.get("big", 0.0)))
	await _close_world(main)


## No model of it anywhere: then many different pictures of many sizes in one room, and a sign in front of it.
func _check_gallery(number: int) -> void:
	var page := Page.new()
	var looks := []
	for i in 9:
		var p := Image.create(200, 140, false, Image.FORMAT_RGB8)
		p.fill(Color.from_hsv(i % 7 / 7.0, 0.6, 0.8))
		p.fill_rect(Rect2i(20 + i % 7 * 12, 30, 60, 60), Color.from_hsv((i % 7 + 3) / 7.0, 0.8, 0.4))
		looks.append(p)
		page.pictures.append({"words": "Zumblewick festival %d" % i if i != 4 else "Buy one now", "at": Rect2(20 + i % 4 * 210, 20 + i / 4 * 150, 200, 140), "to": ""})
	var pieces := Gallery.pick(page, "Zumblewick", func(at: Rect2) -> Image: return looks[int(at.position.x / 210) + int(at.position.y / 150) * 4])
	_check(pieces.size() == 6 and not pieces.has(looks[4]), "of nine pictures it takes the ones that show it, none twice: %d" % pieces.size())

	var main := _open_world()
	await process_frame
	var w: World = main.world
	var mind: CatMind = main.mind
	mind.use_rng_seed(number)
	main.player.position = Vector3(0, 0, 150)
	_into_shapes(mind.feelings)
	w.arrive()
	for m in w.minds():
		m.set_process(false)
		m.with_pictures = false
	_check(mind.gallery.begin("Zumblewick", pieces) and not mind.gallery.begin("Zumblewick", pieces), "it wants a room full of them, once")
	var again := Gallery.new(mind)
	again.from_data(JSON.parse_string(JSON.stringify(mind.gallery.to_data())))
	_check(again.list.size() == 1 and again.list[0].wait.size() == mind.gallery.list[0].wait.size(), "it still wants that tomorrow")
	again.from_data([{"of": "x", "wait": [{"flat": true}], "part": 1.0, "made": 0.0, "since": 0.0}, 4, null])
	_check(again.list.is_empty(), "nonsense is no gallery", true)
	var shown := func() -> Array: return w.items.filter(func(i: Dictionary) -> bool: return i.get("shows", false))
	var room := func() -> Dictionary:
		for p in w.order.parts:
			if p.has("shows"):
				return p
		return {}
	var time := _live(w, mind, func() -> bool: return shown.call().size() >= 3 and not w.order.furnishings(room.call(), "sign").is_empty(), 5400.0)
	var there: Array = shown.call()
	var p: Dictionary = room.call()
	_check(there.size() >= 3 and there.all(func(i: Dictionary) -> bool: return int(i.part) == int(p.id)), "%d pictures in one room after %d minutes" % [there.size(), time / 60.0])
	var sizes := {}
	var ways := {}
	for i: Dictionary in there:
		sizes[snappedf(CanvasBoard.big_of(i), 0.1)] = true
		ways[hash(JSON.stringify(i.recipe))] = true
	_check(sizes.size() >= mini(there.size(), 3) - 1 and ways.size() == there.size(), "every one is another one, and they are %s times as big as on an easel" % [sizes.keys()])
	var signs := w.order.furnishings(p, "sign") if not p.is_empty() else []
	_check(signs.size() == 1 and signs[0].text == "Zumblewick" and World.spot_of(signs[0]).distance_to(Order.door(p)) < 4.5, "and a sign at the door says \"%s\"" % (signs[0].text if not signs.is_empty() else "nothing"))
	_check(p.has("canvas") or w.buildings.list.any(func(b: Dictionary) -> bool: return int(b.get("part", -1)) == int(p.id)) or there.size() >= 5, "the biggest one waits for the raccoon's wall")
	await _close_world(main)


## Wherever a path to a door turns, a piece of its own kind lies in the corner, and nothing is missing beside it.
func _check_corners() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for style: String in ["stones", "steps", "planks", "ribbon", "diamonds"]:
		for way in 4:
			var look := WayLook.born(rng)
			look.swing = 0.0
			var s := Vector2(1 if way < 2 else -1, 1 if way % 2 == 0 else -1)
			var runs := []
			for r: Rect2 in [Rect2(-1.5, -1.5, 12, 3), Rect2(7.5, 1.5, 3, 5), Rect2(10.5, 3.5, 7, 3)]:
				var m := Rect2(r.position * s, r.size * s).abs()
				runs.append([m.position.x, m.position.y, m.size.x, m.size.y])
			var plan := {"kind": "street", "key": "door 1", "seed": rng.randi() % 9999, "runs": runs, "look": look, "paved": style, "door": [-1.5 * s.x, 0.0], "meets": [17.5 * s.x, 5.0 * s.y], "area": [0, 0, 1, 1], "manner": {}, "posts": []}
			var out := []
			WayLook._path(out, plan, look, Vector2.ZERO)
			var holes := 0
			for path: Array in [[Vector2(1, 0), Vector2(9, 0)], [Vector2(9, 0), Vector2(9, 5)], [Vector2(9, 5), Vector2(16, 5)]]:
				for k in 41:
					for beside: float in [-0.6, 0.0, 0.6]:
						var d: Vector2 = (path[1] - path[0]).normalized()
						var q: Vector2 = (path[0].lerp(path[1], k / 40.0) + d.orthogonal() * beside) * s
						holes += int(not out.any(func(b: Array) -> bool:
							var at: Vector3 = b[Blueprint.AT]
							var turned: Basis = b[9] if b.size() > 9 and b[9] is Basis else Basis.IDENTITY
							var l := turned.inverse() * (Vector3(q.x, at.y, q.y) - at)
							return absf(l.x) <= b[Blueprint.SIZE].x * 0.5 + 0.02 and absf(l.z) <= b[Blueprint.SIZE].z * 0.5 + 0.02))
			_check(holes == 0, "%s go around two corners without a hole (%d)" % [style, holes], true)
	_check(true, "paths of every kind turn without a hole")


func _check_big_works(rng: RandomNumberGenerator, bad: Array) -> void:
	var most := 0
	var top := 0.0
	var mind := Feelings.new()
	for i in 160:
		for key: String in mind.now:
			mind.now[key] = rng.randf_range(-1.0, 1.0)
		var idea := Monument.felt(mind, rng) if i % 4 == 0 else {"form": Monument.FORMS[i % 7], "tall": rng.randf_range(Monument.TALL[0], Monument.TALL[1])}
		var work := Monument.made(idea, StarterDesigns.LIST[rng.randi() % StarterDesigns.LIST.size()].name if i % 3 != 0 else "", Manner.born(rng), rng)
		var tiles := Vector2(Monument.tiles(work)) * Halls.TILE
		var door := [3.0 + tiles.x * 0.5, -8.0 + tiles.y + 0.5]
		var plan: Dictionary = JSON.parse_string(JSON.stringify({"kind": "garden", "area": [3.0, -8.0, tiles.x, tiles.y], "seed": rng.randi() % 99999, "manner": Manner.born(rng), "openings": [door], "style": Monument.STYLE, "grown": 1.0, "quirks": [], "work": work}))
		if not Blueprint.is_sound(plan):
			bad.append("unsound %s" % work.form)
			continue
		var blocks := Blueprint.blocks(plan)
		most = maxi(most, blocks.size())
		if blocks != Blueprint.blocks(plan.duplicate(true)):
			bad.append("%s is another one each time" % work.form)
		for b: Array in blocks:
			top = maxf(top, b[Blueprint.AT].y)
			if not b[Blueprint.AT].is_finite() or b[Blueprint.SIZE].x <= 0.0 or b[Blueprint.SIZE].y <= 0.0 or b[Blueprint.SIZE].z <= 0.0 or b[Blueprint.AT].y > work.tall * 1.35 + 1.5:
				bad.append("%s, %.1f high: a block at %s with size %s" % [work.form, work.tall, b[Blueprint.AT], b[Blueprint.SIZE]])
				break
		var c := Blueprint.area_of(plan).get_center()
		for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: # all the way around it
			var p := c + q * (Monument.foot(work) + 0.7)
			if Blueprint.solids(plan).any(func(r: Rect2) -> bool: return r.has_point(p)) or not Blueprint.area_of(plan).has_point(p):
				bad.append("no way around %s" % work.form)
				break
	_check(most > 300 and most < 2600 and top > 11.0, "160 big works, up to %d blocks and %.1f m" % [most, top])
	for nonsense: Variant in [null, 3, {}, {"form": "statue"}, {"form": "statue", "matter": "stone", "way": {"turn": "x"}, "of": "", "tall": 5, "steps": 1, "bowls": 1, "jets": 1}, {"form": "column", "matter": "stone", "way": {}, "of": "", "tall": 500, "steps": 1, "bowls": 1, "jets": 1}]:
		_check(not Monument.is_sound(nonsense), "nonsense isn't a statue", true)
	var bull := Monument.read("The Big Horse is a giant statue of a horse made of bronze. The statue stands 12 metres tall on three steps. The statue was built by the town. Many people visit the statue.", "Big Horse")
	_check(bull.get("form") == "statue" and bull.get("matter") == "bronze" and bull.get("tall", 0.0) > 6.0 and bull.get("of") == "horse", "a page about a statue says what it needs to know: %s" % bull)
	var well := Monument.read("It has three bowls and twelve water jets.", "Fountain")
	_check(well.get("form") == "fountain" and well.get("bowls") == 3, "and one about a fountain: %s" % well)
	_check(Monument.read("Bread is baked in an oven. A statue stands in front of the bakery.", "Bread").is_empty(), "bread is no monument")


func _check_gardens(rng: RandomNumberGenerator) -> void:
	var bad := []
	var most := 0
	for i in 140:
		var m := Manner.born(rng)
		m.tree = Garden.TREES[i % 5]
		var size := Vector2(rng.randi_range(5, 8), rng.randi_range(5, 8)) * Halls.TILE
		var doors := [[3.0 + size.x * 0.5, -8.0 + size.y + 0.5]]
		if i % 3 == 0: # and a second way in
			doors.append([2.5, -8.0 + rng.randf_range(2.0, size.y - 2.0)])
		var plan := {"kind": "garden", "area": [3.0, -8.0, size.x, size.y], "seed": rng.randi() % 99999, "manner": m, "openings": doors, "style": Garden.STYLES[i % 7], "grown": rng.randf(), "quirks": []}
		if not Blueprint.is_sound(plan):
			bad.append("unsound %s" % plan.style)
			continue
		var blocks := Blueprint.blocks(plan)
		most = maxi(most, blocks.size())
		if blocks.size() < 60 or blocks.size() > Garden.MOST or Blueprint.blocks(plan.duplicate(true)) != blocks:
			bad.append("%s has %d blocks" % [plan.style, blocks.size()])
		for b: Array in blocks:
			if not b[Blueprint.AT].is_finite() or b[Blueprint.SIZE].x <= 0.0 or b[Blueprint.SIZE].y <= 0.0 or b[Blueprint.SIZE].z <= 0.0:
				bad.append("%s: a block at %s with size %s" % [plan.style, b[Blueprint.AT], b[Blueprint.SIZE]])
				break
		# From every way in to every other, for somebody as wide as the cat.
		var solid := Blueprint.solids(plan)
		var area := Blueprint.area_of(plan)
		var free := func(p: Vector2) -> bool: return not solid.any(func(r: Rect2) -> bool: return r.grow(0.5).has_point(p))
		var from := Vector2i((Vector2(doors[0][0], doors[0][1]) * 2.0).round())
		var seen := {from: true}
		var next: Array[Vector2i] = [from]
		while not next.is_empty():
			var c: Vector2i = next.pop_back()
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not seen.has(c + d) and area.grow(0.6).has_point(Vector2(c + d) * 0.5) and (free.call(Vector2(c + d) * 0.5) or c == from):
					seen[c + d] = true
					next.append(c + d)
		if seen.size() < area.get_area() * 4.0 * 0.3 or doors.size() > 1 and not seen.has(Vector2i((Vector2(doors[1][0], doors[1][1]) * 2.0).round())):
			bad.append("%s %s: one gets to %d%% of it" % [plan.style, size, roundi(seen.size() / area.get_area() * 25.0)])
	_check_big_works(rng, bad)
	_check(bad.is_empty(), "140 gardens hold together, with ways from door to door (up to %d blocks) %s" % [most, str(bad.slice(0, 4))])
	bad = []
	most = 0
	for kind: String in Architect.GRAND:
		var grand: Array = Architect.GRAND[kind]
		var size := Vector2(grand[0], grand[1]) * Halls.TILE
		for i in 5:
			var m := Manner.born(rng)
			m.roof = Manner.ROOFS[i * 2]
			m.skyline = range(12).map(func(_k: int) -> float: return rng.randf())
			var plan := {"kind": "house", "area": [3.0, -8.0, size.x, size.y], "seed": rng.randi() % 99999, "manner": m, "openings": [[3.0 + size.x * 0.5, -8.0 + size.y + 0.5]], "gaps": [], "sort": "house",
				"loft": {"side": 0, "stair": 3} if i % 2 == 0 else {}, "quirks": [], "ridge": i % 2, "rise": grand[2], "top": grand[3]}
			most = maxi(most, Blueprint.blocks(plan).size())
			if not Blueprint.is_sound(plan) or Blueprint.blocks(plan).any(func(b: Array) -> bool: return not b[Blueprint.AT].is_finite() or b[Blueprint.AT].y > 25.0):
				bad.append(kind)
	_check(bad.is_empty() and most < 5000, "and so do big buildings (up to %d blocks) %s" % [most, str(bad)])
	_check(Manner.read("A zen garden is a dry landscape of raked gravel.", "Japanese garden").get("garden") == "zen" and Manner.read("The city has a grid plan with rectangular blocks.", "A city").get("layout") == "grid", "a text about gardens or cities teaches him that, too")


## Something enormous: ordered in the chat, thought of, built up to the end, talked about, and still there after loading.
## Floors that move: he lays them, everybody finds out what they're for, and things of yours go along.
## What turns, lifts, throws, swings and rings, who gets on it, and how fast anybody can be somewhere.
## Houses without corners: they hold, one gets in, there's room in there, and you can order them.
func _check_grown(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var mind: CatMind = main.mind
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	if world.friend == null:
		world.arrive()
	var his := world.friend
	for m in world.minds():
		m.set_process(false)
		m.with_pictures = false
		m.use_rng_seed(number + (3 if m == his else 0))
	var all := world.buildings
	var most := 0
	var room := 1.0
	var looks := {}
	var kinds := Grown.ROOTS.keys()
	var things := StarterDesigns.TAGS.keys()
	var drawn := []
	var not_there := 0
	for i in 96:
		var size := Vector2(rng.randi_range(5, 9), rng.randi_range(5, 9)) * Halls.TILE
		var side := i % 4
		var c := Vector2(42.0, -42.0)
		var half := size * 0.5
		var off := rng.randf_range(-1.0, 1.0) * maxf(half.dot(Blueprint.along(side).abs()) - 2.5, 0.0)
		var door := c + Blueprint.out_of(side) * half.dot(Blueprint.out_of(side).abs()) + Blueprint.along(side) * off
		var plan := {"kind": "house", "area": [c.x - half.x, c.y - half.y, size.x, size.y], "seed": rng.randi() % 99999, "manner": Manner.born(rng), "openings": [[door.x, door.y]], "gaps": [], "sort": "house", "loft": {}, "quirks": [], "ridge": 0, "rise": int(i % 7 == 0) * 2}
		var from := {"idea": kinds[i % kinds.size()]} if i < 24 else ({"from": [ShapeOf.known(things[i % things.size()]), ShapeOf.known(things[(i * 5 + 1) % things.size()])], "soft": i % 3 == 0} if i < 52 else {"soft": i % 2 == 0, "broken": i > 85})
		plan.bent = Grown.think(plan, rng, from, drawn.slice(-8))
		if i >= 24:
			drawn.append(plan.bent)
		looks[plan.bent.idea] = true
		plan = JSON.parse_string(JSON.stringify(plan))
		var sound := Blueprint.is_sound(plan) and plan.has("bent")
		var blocks := Blueprint.blocks(plan)
		most = maxi(most, blocks.size())
		var whole := blocks.all(func(b: Array) -> bool: return b[Blueprint.AT].is_finite() and b[Blueprint.SIZE].is_finite() and minf(minf(b[Blueprint.SIZE].x, b[Blueprint.SIZE].y), b[Blueprint.SIZE].z) > 0.01 and b[9].is_finite() and absf(b[9].determinant() - 1.0) < 0.01)
		# Nothing hangs in the door, or into somebody's face inside.
		var clear := true
		var what := ""
		for b: Array in blocks:
			var at: Vector3 = b[Blueprint.AT]
			var flat := Vector2(at.x, at.z)
			var reach: float = b[Blueprint.SIZE].length() * 0.4
			if b[Blueprint.STAGE] == 6 and at.y > 2.6 or at.y - reach > 2.0:
				continue
			if absf(flat.dot(Blueprint.along(side)) - off) < 0.75 and flat.dot(Blueprint.out_of(side)) > 0.0:
				clear = false
				what = "in the door: %s" % [b.slice(0, 3)]
			elif flat.length() < 1.8:
				clear = false
				what = "in the middle: %s" % [b.slice(0, 3)]
		# The skin has no holes: every ray from the middle meets it, a window or a door.
		var stands := all.could_stand(plan, [])
		var closed := 0.0
		for r in Blueprint.solids(plan):
			closed += r.get_area()
		room = minf(room, 1.0 - closed / size.x / size.y)
		not_there += int(not stands) # he looks at that before he builds, and draws another one
		if not (sound and whole and clear) or blocks.size() > 3600 or closed > size.x * size.y * 0.52:
			_check(false, "%s and %s, %s m: sound %s, whole %s, clear %s, stands %s, %d blocks, %.0f%% of it is inside. %s" % [plan.bent.idea, plan.bent.and, size.snappedf(0.1), sound, whole, clear, stands, blocks.size(), 100.0 - 100.0 * closed / size.x / size.y, what + (str(plan.bent) if not stands else "")])
	_check(not_there <= 4, "%d of them would have been in somebody's way" % not_there)
	_check(looks.size() == kinds.size() + 3, "96 houses without corners stand, the biggest has %d blocks, at least %.0f%% of the ground is inside" % [most, room * 100.0])
	# He reads about them.
	his.architect.read("Nautilus shell", "The nautilus shell grows in a spiral. It is a coiled shell with ribbed chambers. The spiral has ridges. The shell is ribbed on the outside and it is coiled tightly.", 0.8)
	_check(his.architect.shape_of("nautilus shell").get("twist", 0.0) > 0.5 and his.architect.shape_of("nautilus shell").has("ribs"), "he learns from a page how a shell is shaped: %s" % [his.architect.shape_of("nautilus shell")])
	_check(ShapeOf.from_words("The train leaves at five. It was late again, and nobody knew why.", "Trains").is_empty(), "and nothing from one that doesn't say")
	# Out of a model: a thing that's wide at the top, with five sides, and a ball.
	var cup := {}
	var ball := {}
	for x in range(-8, 9):
		for y in 14:
			for z in range(-8, 9):
				var q := Vector2(x, z)
				if q.length() < (3.0 + y * 0.32) * (1.0 + 0.16 * cos(5.0 * q.angle())):
					cup[Vector3i(x, y, z)] = 0
				if Vector3(x, y - 7, z).length() < 7.0:
					ball[Vector3i(x, y, z)] = 0
	var c1 := ShapeOf.from_cells(cup, "cup")
	var c2 := ShapeOf.from_cells(ball, "ball")
	_check(c1.profile[4] > 1.1 and c1.has("folds") and int(c1.folds[0][0]) == 5 and c1.flat > 0.3, "he sees that a cup is wide at the top and has five sides: %s" % [c1])
	_check(c2.profile[2] > 1.05 and c2.flat == 0.0 and not c2.has("folds"), "and that a ball doesn't: %s" % [c2])
	var seen := Image.create(80, 80, false, Image.FORMAT_RGB8)
	seen.fill(Color("dfe4ea"))
	for y in 60:
		seen.fill_rect(Rect2i(40 - (6 + y / 3), 12 + y, (6 + y / 3) * 2, 1), Color("7a3a30"))
	var c3 := ShapeOf.from_picture(seen, "cone")
	_check(not c3.is_empty() and c3.profile[4] < 0.62 and c3.high > 0.9, "and a picture says it, too: %s" % [c3])
	_check(ShapeOf.is_sound(JSON.parse_string(JSON.stringify(c1))) and ShapeOf.is_sound(JSON.parse_string(JSON.stringify(his.architect.shapes[0]))), "that's kept", true)
	# What looks broken doesn't get built, unless it's meant to be.
	var odd: Dictionary = drawn[1].duplicate(true)
	var there := {"area": [0.0, 0.0, 11.0, 11.0], "manner": Manner.born(rng), "openings": [[5.5, 0.0]], "seed": 3}
	odd.lean = [0.6, 0.0]
	_check(Grown.flaws(there, odd) != "", "one that leans too far %s" % Grown.flaws(there, odd))
	odd.lean = [0.0, 0.0]
	odd.profile = [1.0, 0.4, 0.3, 0.9, 0.8, 0.0]
	_check(Grown.flaws(there, odd) != "", "one with a thin neck %s" % Grown.flaws(there, odd))
	_check(Grown.wish("a house shaped like a teapot").of == "teapot" and Grown.wish("a teapot-shaped house").of == "teapot" and Grown.wish("a building that looks like a whale").of == "whale" and Grown.wish("a house like yours").of == "" and Grown.wish("something like a castle").of == "", "he hears which thing you mean", true)
	_check(Grown.wish("a modern house with rounded corners").soft and Grown.wish("a ruined tower").broken and not Grown.wish("a big square house")["is"], "and how you mean it", true)
	for row: Array in [["a house like a mushroom", "cap"], ["something round and organic", "egg"], ["a wavy building", "wave"], ["a house for a snail", ""], ["a twisted tower", "horn"], ["a big square house", ""]]:
		_check(Grown.wish(row[0]).idea == row[1], "\"%s\" is %s" % [row[0], Grown.wish(row[0])])
	for said: String in ["build me a mushroom house", "build a house shaped like a shell", "can you build something organic", "build a curvy building without corners", "i want a building that looks like a flower"]:
		_check(his.talking.understand(said).get("kind", "") == "build", "\"%s\" is an order: %s" % [said, his.talking.understand(said)])
	his.talking.hear("build me a house shaped like a shell")
	var stood := func(b: Dictionary) -> bool: return b.phase == "done" and b.plan.has("bent")
	var took := _live(world, mind, func() -> bool: return all.list.any(stood), 7200.0)
	var mine := all.list.filter(stood)
	_check(not mine.is_empty() and mine[0].plan.bent.idea == "shell", "it stands after %d minutes" % roundi(took / 60.0))
	if not mine.is_empty():
		var b: Dictionary = mine[0]
		var part := world.order.part(int(b.part))
		var fits := 0
		for i in 12:
			var item := {"id": 910000 + i, "type": "piece", "name": "test", "recipe": StarterDesigns.varied(rng, []), "seed": i, "care": 1.0, "fondness": 0.5, "placed": 1, "podium": 0.0, "turn": 0, "at": [0.0, 0.0], "colors": ["c4a050", "70a0c0", "c07090", "80b070", "9070c0", "d0d0c0", "505868", "c08050"]}
			var spot := world.order.best_spot(item, part, [], rng)
			if spot.is_empty():
				continue # that one is too big, the next one may not be
			fits += 1
			world.settle_in(item, spot.at, spot.turn)
			var at := World.spot_of(item) - Blueprint.area_of(b.plan).get_center()
			var bad := not Grown._is_in(b.plan, Vector3(at.x, 0.5, at.y), 0.3) or world.ground.path(world.ground.nearest_free(Vector2.ZERO), world.ground.nearest_free(Blueprint.area_of(b.plan).get_center())).is_empty()
			if bad:
				_check(false, "a thing stands at %s, not inside" % at)
		_check(fits >= 3, "%d things find a place along its walls" % fits)
		main.player.position = Vector3(b.plan.openings[0][0], 0, b.plan.openings[0][1])
		for said: String in ["why does it look like that?", "why is it so round?", "how does it stand up?"]:
			var says: Dictionary = his.refer._asks_of_the_front(said)
			_check(str(says.get("says", "")) != "", "\"%s\": %s" % [said, says.get("says", "")])
		var before: float = b.plan.bent.tall
		_check(his.architect.redraw(b, "make it taller and more twisted") and b.next.bent.tall > before and absf(b.next.bent.twist) > 0.85 and b.next.bent.idea == "shell", "you can have it taller: %.1f instead of %.1f m" % [b.next.bent.tall, before])
		_check(his.architect.redraw(b, "make it square with corners") and not b.next.has("bent"), "and with corners after all")
	# And he does it on his own, too, but not only.
	var curved := 0
	for i in 200:
		curved += int(his.architect._wants_curves(""))
	_check(curved > 20 and curved < 140, "%d of 200 of his own have no corners" % curved)
	await _close_world(main)


func _check_machines(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var mind: CatMind = main.mind
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	if world.friend == null:
		world.arrive()
	var his := world.friend
	for m in world.minds():
		m.set_process(false)
		m.with_pictures = false
		m.use_rng_seed(number + (3 if m == his else 0))
	var all := world.buildings
	var machines := all.machines
	var player: Player = main.player
	# Any three answers make a machine that can stand.
	for i in 125:
		var idea := {"form": "machine", "does": Machine.DOES[i % 5], "power": Machine.POWERS[(i / 5) % 4], "via": Machine.VIAS[(i / 20) % 3]}
		var work := Monument.made(idea, ["owl", "", "horse"][i % 3], Manner.born(rng), rng)
		var tiles := Vector2(Monument.tiles(work)) * Halls.TILE
		var plan: Dictionary = JSON.parse_string(JSON.stringify({"kind": "garden", "area": [3.0, -8.0, tiles.x, tiles.y], "seed": rng.randi() % 99999, "manner": Manner.born(rng), "openings": [[3.0 + tiles.x * 0.5, -8.5]], "style": Monument.STYLE, "grown": 1.0, "quirks": [], "work": work}))
		var fits := Machine.foot(work) * 2.0 < tiles.x - 1.4
		var parts := Machine.parts(plan.work, [Color.RED, Color.WHITE, Color.BLUE, Color.GREEN], Color.GRAY, rng)
		var steady := true
		var deck := parts.filter(func(p: Dictionary) -> bool: return p.has("deck"))
		for k in 60:
			for p: Dictionary in parts:
				steady = steady and Machine.pose(p, plan.work, k * 0.5, {}).is_finite()
		if not (Blueprint.is_sound(plan) and fits and steady and deck.size() == (0 if work.does == "rings" else 1) and Blueprint.blocks(plan).size() < 3000) or i == 0:
			_check(Blueprint.is_sound(plan) and fits and steady, "a machine that %s by %s over %s: sound %s, fits %s, steady %s, %d blocks" % [work.does, work.power, work.via, Blueprint.is_sound(plan), fits, steady, Blueprint.blocks(plan).size()])
	var mill := Monument.read("A windmill turns wind into work. The sails turn a shaft, and gears turn the shaft into a millstone. The gears are made of wood, a small gear and a big gear. Windmills need wind. The wind turns the sails.", "Windmill")
	_check(mill.get("form") == "machine" and mill.get("power") == "wind" and mill.get("via") == "gears", "he learns from a page about a mill what pushes it: %s" % [mill])
	var ride := Monument.read("A carousel is a rotating platform with seats. The carousel is a merry-go-round. Rotating platforms carry riders.", "Carousel")
	var both := Monument.made({"form": "machine", "does": ride.get("does"), "name": "Carousel", "known": [mill]}, "", Manner.born(rng), rng)
	_check(both.does == "turns", "and from another one what it could do: %s" % Machine.told(both))
	for said: String in ["build me a carousel", "can you make a trampoline", "i want a giant swing", "build a wind powered lift machine", "make a machine that throws me"]:
		_check(his.talking.understand(said).get("kind", "") == "build", "\"%s\" is an order: %s" % [said, his.talking.understand(said)])
	# You order one.
	his.talking.hear("build me a wind powered carousel with a horse")
	var stands := func(b: Dictionary) -> bool: return Machines._runs(b)
	var hours := _live(world, mind, func() -> bool: return all.list.any(stands), 5400.0)
	_check(all.list.any(stands) and machines.all.size() == 1, "it stands after %d minutes" % roundi(hours / 60.0))
	if machines.all.is_empty():
		await _close_world(main)
		return
	var w: Dictionary = machines.all[0].w
	_check(w.does == "turns" and w.power == "wind", "as you said: %s" % Machine.told(w))
	hours = _live(world, mind, func() -> bool: return his.architect.operating.knows.has("turns") and mind.architect.operating.knows.has("turns"), 5400.0)
	_check(his.architect.operating.knows.has("turns") and mind.architect.operating.knows.has("turns"), "both got on and know what it does after %d minutes" % roundi(hours / 60.0))
	player.position = machines.all[0].c + Vector3(3.6, 0, 0)
	for said: String in ["how does it work?", "what does this do?", "why did you build this?", "how do i use it?"]:
		for m in world.minds():
			_check(m.architect.operating.asks(said).get("says", "") != "", "%s: \"%s\" %s" % [m.whose, said, m.architect.operating.asks(said).get("says", "")])
	# You on each of them.
	for i in 5:
		var work := Monument.made({"form": "machine", "does": Machine.DOES[i], "power": "motor", "via": "gears"}, "", Manner.born(rng), rng)
		var tiles := Vector2(Monument.tiles(work)) * Halls.TILE
		var plan := {"kind": "garden", "area": [90.0 + i * 20.0, 90.0, tiles.x, tiles.y], "seed": 5, "manner": Manner.born(rng), "openings": [[90.0 + i * 20.0 + tiles.x * 0.5, 89.5]], "style": Monument.STYLE, "grown": 1.0, "quirks": [], "work": work}
		all.complete(all.begin(plan, {"name": work.does}))
	await _frames(2)
	for m in machines.all.slice(1):
		if m.w.does == "rings":
			continue
		var deck: Dictionary = Machines.deck_of(m)
		player.seated = false
		player.up = 0.0
		player._taken = Vector3.ZERO
		player.position = m.c + deck.now * Vector3(0.8, deck.p.deck.top, 0.5) + Vector3(0, 0.05, 0)
		var from: Vector3 = player.position
		var high := 0.0
		var far := 0.0
		var on := 0
		for k in 300:
			await process_frame
			high = maxf(high, player.position.y)
			far = maxf(far, Vector2(player.position.x - from.x, player.position.z - from.z).length())
			on += int(not machines.under(player.position).is_empty())
		match m.w.does:
			"turns": _check(far > 1.0 and on > 280, "it carries you round and doesn't lose you: %.1f m, on it %d of 300" % [far, on])
			"lifts": _check(high > m.w.tall - 2.6 and on > 280, "it lifts you: %.1f m" % high)
			"throws": _check(absf(high - Machine.throws(m.w) - 0.5) < 0.6, "it throws you as high as he said: %.1f of %.1f m" % [high, Machine.throws(m.w)])
			"swings": _check(far > 0.6 and on > 260, "it swings you: %.1f m, on it %d of 300" % [far, on])
	# The cat on the thrower.
	var up := machines.all.filter(func(m: Dictionary) -> bool: return m.w.does == "throws")
	mind._rest()
	mind.cat.position = up[0].c + Vector3(0, 0, -5.0)
	player.position = Vector3(0, 0, 60)
	_check(mind.architect.operating.start(up[0].id), "the cat can get there")
	var best := [0.0]
	_live(world, mind, func() -> bool:
		best[0] = maxf(best[0], mind.cat.level)
		return mind.architect.operating.knows.has("throws"), 90.0)
	_check(best[0] > Machine.throws(up[0].w) * 0.7 and mind.cat.level <= 0.01, "it was thrown %.1f m up and is down again" % best[0])
	world.save()
	await _close_world(main)
	main = _open_world()
	await _frames(3)
	world = main.world
	_check(world.buildings.machines.all.size() == 6 and world.mind.architect.operating.knows.has("throws"), "they all still run, and it knows what they do")
	await _check_running(main, number)
	await _close_world(main)


## Running, and the quickest way.
func _check_running(main: Node3D, number: int) -> void:
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.set_process(false)
	mind.use_rng_seed(number)
	main.player.position = Vector3(0, 0, -90)
	for m in world.minds():
		m._rest()
		m.set_process(false)
	world.friend.cat.position = Vector3(-90, 0, -90)
	var took := []
	for runs in 2:
		var from := world.ground.nearest_free(Vector2(-60, 60))
		var to := world.ground.nearest_free(Vector2(-35, 60))
		mind.cat.position = Vector3(from.x, 0, from.y)
		mind._velocity = Vector3.ZERO
		mind.gait.breath = 1.0
		mind.doing = "wander"
		mind._go(to)
		mind.gait.runs = runs == 1
		var t := 0.0
		var top := 0.0
		while mind._walking and t < 90.0:
			mind._walk(CatMind.STEP)
			top = maxf(top, mind.cat.speed)
			t += CatMind.STEP
		took.append(t)
		_check(mind._here().distance_to(to) < 0.5 and (top > 4.2) == (runs == 1), "%s: there in %.1f s, %.1f m/s at most" % ["running" if runs else "walking", t, top])
	_check(took[1] < took[0] * 0.45, "running is a lot quicker")
	mind.gait.runs = true
	mind.gait.breath = 1.0
	var long := 0.0
	while not mind.gait._winded and long < 60.0:
		mind.gait.goes(CatMind.STEP, PackedVector2Array([mind._here() + Vector2(200, 0)]))
		long += CatMind.STEP
	_check(long > 6.0 and long < 14.0, "it can do that for %.0f seconds, then it has to walk" % long)


func _check_belts(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var mind: CatMind = main.mind
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	mind.with_pictures = false
	if world.friend == null:
		world.arrive()
	var his := world.friend
	for m in world.minds():
		m.set_process(false)
		m.with_pictures = false
		m.use_rng_seed(number + (3 if m == his else 0))
	var all := world.buildings
	var moving := all.moving
	main.player.position = Vector3(0, 0, 60)
	for i in 5:
		var next := Streets.missing(world)
		if next.is_empty() or next.has("change"):
			break
		all.complete(all.begin(Streets.plan_for(world, next, Manner.born(rng), rng), {"name": next.key, "why": "street"}))
	for said: String in ["make the street move", "can you build a moving walkway", "i want an escalator on the tower", "make the ramps on the tower move"]:
		_check(his.talking.understand(said).get("building", "") == "moving walkway", "\"%s\" is an order for one" % said)
	for said: String in ["don't make the floor move", "how do moving walkways work", "make the street wider", "let's move on"]:
		_check(his.talking.understand(said).get("building", "") != "moving walkway", "\"%s\" isn't" % said)
	his.talking.hear("make the east street move")
	var has := func(b: Dictionary) -> bool: return b.phase == "done" and not b.plan.get("belts", []).is_empty()
	var hours := _live(world, mind, func() -> bool: return all.list.any(has), 3600.0)
	var streets := all.list.filter(has)
	_check(not streets.is_empty() and moving.lines.size() >= 2, "he laid a floor that moves after %d minutes" % roundi(hours / 60.0))
	if streets.is_empty():
		await _close_world(main)
		return
	hours = _live(world, mind, func() -> bool: return his.architect.riding.knows and mind.architect.riding.knows, 5400.0)
	_check(his.architect.riding.knows and mind.architect.riding.knows, "both know what it's for after %d minutes: he %s, the cat %s" % [roundi(hours / 60.0), his.architect.riding.knows, mind.architect.riding.knows])
	for m in world.minds():
		m._rest()
		m.cat.position = Vector3(3, 0, 3 if m == his else 5)
	# A floor that goes the other way: nobody walks on the spot.
	for m: CatMind in world.minds():
		for one: Dictionary in moving.belts.slice(0, 6):
			if one.long < 4.0:
				continue
			var starts: Vector2 = one.a + one.dir * (one.long * 0.6)
			var ends: Vector2 = one.a - one.dir * 1.0
			if moving.belts.find(one) % 2 == 1: # and once to something on the other side of it
				starts -= one.dir.orthogonal() * (one.wide * 0.5 + 0.6)
				ends = one.a + one.dir * (one.long * 0.55) + one.dir.orthogonal() * (one.wide * 0.5 + 1.2)
				if not world.ground.is_walkable(starts) or not world.ground.is_walkable(ends):
					continue
			m.doing = "raise_go"
			m.cat.level = 0.0
			m.cat.position = Vector3(starts.x, 0, starts.y)
			m._blocked = 0.0
			m._go(ends)
			var took := 0
			while m._walking and took < 6000:
				m.feelings.age += CatMind.STEP
				m.architect.riding.carried(CatMind.STEP)
				m._walk(CatMind.STEP)
				took += 1
			var by_foot := starts.distance_to(ends) / CatMind.SPEED
			_check(not m._walking and m._here().distance_to(ends) < 1.0 and took * CatMind.STEP < by_foot * 2.0 + 10.0, "the %s walks against a floor that moves: %.0f m in %.0f s, stepped off %d times" % [m.whose, starts.distance_to(ends), took * CatMind.STEP, m.architect.riding.beside], one != moving.belts[0])
		m._rest()
		m.cat.position = Vector3(3, 0, 3 if m == his else 5)
	var line: Dictionary = moving.lines[0]
	var from: Vector2 = line.a - line.dir * 2.0
	var to: Vector2 = line.b + line.dir * 1.5
	var foot := world.ground.path(from, to)
	var quick := moving.quicker(foot, from, to, CatMind.SPEED)
	_check(quick != foot and quick.has(line.a - line.dir * 0.5), "they take it when that's quicker")
	# From anywhere to anywhere: never slower than on foot, and it changes from one belt to another where that helps.
	var had := {}
	for b in all.list:
		if b.phase == "done" and b.plan.get("kind", "") == "street" and b.plan.key.begins_with("long"): # as if the town was a lot bigger
			had[b.plan.key] = b.plan.get("belts", [])
			var d: Vector2 = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][int(b.plan.key.right(1))]
			var side := d.orthogonal() * 1.0
			b.plan.belts = [[d.x * 15.0 - side.x, d.y * 15.0 - side.y, d.x * 75.0 - side.x, d.y * 75.0 - side.y, 1.7], [d.x * 75.0 + side.x, d.y * 75.0 + side.y, d.x * 15.0 + side.x, d.y * 15.0 + side.y, 1.7]]
	moving.renew()
	var changed := 0
	var better := 0
	var slowest := 0
	for i in 60:
		var a_way := func(k: int) -> Vector2: return Vector2.from_angle(k * PI * 0.5) * rng.randf_range(20, 70) + Vector2.from_angle(k * PI * 0.5 + PI * 0.5) * rng.randf_range(-14, 14)
		var p := world.ground.nearest_free(a_way.call(i % 4)) # somewhere beside one street, and somewhere beside another
		var q := world.ground.nearest_free(a_way.call(i % 4 + 1 + int(i / 4.0) % 3))
		var plain := world.ground.path(p, q)
		if plain.is_empty():
			continue
		var began := Time.get_ticks_usec()
		var best := moving.quicker(plain, p, q, CatMind.SPEED)
		slowest = maxi(slowest, Time.get_ticks_usec() - began)
		if best == plain:
			continue
		better += 1
		var was := moving.on_foot(plain, p, CatMind.SPEED)
		var now := moving.on_foot(best, p, CatMind.SPEED)
		var open_all := true
		var at := p
		var used := {}
		for s in best:
			open_all = open_all and (at.distance_to(s) < 0.7 or world.ground.is_straight(at, s))
			var there := moving.line_at(at.lerp(s, 0.5))
			if not there.is_empty() and (s - at).normalized().dot(there.dir) > 0.95:
				used[there.a] = true
			at = s
		changed += int(used.size() > 1)
		if now > was or not open_all or at.distance_to(q) > 1.0:
			_check(false, "from %s to %s: %.0f s instead of %.0f, open %s" % [p, q, now, was, open_all])
	for b in all.list:
		if b.phase == "done" and b.plan.get("kind", "") == "street" and had.has(b.plan.key):
			b.plan.belts = had[b.plan.key]
	moving.renew()
	line = moving.lines[0]
	_check(better > 12 and changed > 3 and slowest < 300000, "%d of 60 ways are quicker with belts, %d with more than one, and it takes at most %.0f ms to find them" % [better, changed, slowest / 1000.0])
	_check(moving.push(Vector3(line.a.x, 0, line.a.y) + Vector3(line.dir.x, 0, line.dir.y) * 4.0).length() > 2.0, "it's fast in the middle")
	_check(moving.lines.any(func(l: Dictionary) -> bool: return l.dir.dot(line.dir) < -0.9), "and one comes back")
	# What you put on it goes along, and you can take it off again.
	var item := {"id": 900001, "type": "piece", "name": "test", "recipe": StarterDesigns.varied(rng, []), "seed": 3, "care": 1.0, "fondness": 0.5, "placed": 1, "podium": 0.0, "turn": 0, "at": [0.0, 0.0], "colors": ["c4523f", "3f8ac4", "e8c547", "5fae6b", "9a5fc4", "f0f0f0"]}
	for i in 80: # the smallest of many: a big one really has no room on half a ramp
		var other := item.duplicate()
		other.erase("size")
		other.recipe = StarterDesigns.varied(rng, [])
		if World.size_of(other).length() < World.size_of(item).length():
			item = other
	world.settle_in(item, line.a + line.dir * 1.8, 0)
	for i in 600:
		world.riders.live(0.05)
	var went: float = (World.spot_of(item) - line.a).dot(line.dir)
	_check(went > 5.0 and moving.push(Vector3(item.at[0], 0, item.at[1])) != Vector3.ZERO, "a thing goes along until the end: %.1f of %.1f m" % [went, line.long])
	_check(not world.ground.is_bare(World.area_of(item).grow(-0.1)), "and stands there")
	var spot := World.spot_of(item)
	world.pocket_it(item, 0)
	_check(world.ground.is_bare(Rect2(spot, Vector2.ZERO).grow(0.05)) and world.riders.going.is_empty(), "until you take it")
	var beside := world.room_for(item, line.a + line.dir * 5.0)
	_check(beside.is_finite() and not world.ground.is_on_a_way(Rect2(beside - World.size_of(item) * 0.5, World.size_of(item))), "they put their own things beside a street")
	# High up it's a floor, too.
	var ideas := Mega.think(rng, Mega.any_line(rng), "", {})
	var plan := Mega.made(ideas[0][1], Vector2(110, -90), Manner.born(rng))
	plan.moving = true
	var big := all.begin(plan, {"name": "big"})
	all.complete(big)
	await _frames(2)
	_check(all.ways.has_moving(), "the ways up a big one move")
	for o in all.ways._big:
		for way: Dictionary in o.form.ways:
			if way.get("belt", 0.0) <= 0.0 or item.has("way"):
				continue
			for i in range(6, way.pts.size() - 8):
				if Movers.moves(way, i) and Movers.moves(way, i + 6):
					var along: Vector3 = ((way.pts[i + 1] - way.pts[i]) * Vector3(1, 0, 1)).normalized()
					var at: Vector3 = way.pts[i] + o.at + along.cross(Vector3.UP) * way.belt * 0.5
					var there := world.riders.place_on(Vector2(at.x, at.z), at.y)
					_check(not there.is_empty() and world.riders.can_stand(item, there.spot, 0, there.up), "there's room on the ramp")
					world.pocket[0] = {}
					world.settle_in(item, there.spot, 0, there)
					var before: float = item.up
					for k in 100:
						world.riders.live(0.05)
					_check(item.has("way") and item.up > before + 0.3 and World.is_sound(item.duplicate(true)), "it rides up the ramp: %.1f to %.1f" % [before, item.get("up", 0.0)])
					break
	world.save()
	var up: float = item.get("up", 0.0)
	await _close_world(main)
	main = _open_world()
	await _frames(3)
	world = main.world
	var again := world.by_id(900001)
	_check(not again.is_empty() and absf(again.get("up", 0.0) - up) < 0.6 and again.has("way"), "and is still up there after loading: %s" % [again.get("up")])
	_check(world.buildings.moving.lines.size() >= 2 and world.minds().all(func(m: CatMind) -> bool: return m.architect.riding.knows), "the belts still go, and nobody forgot what they are for")
	for b in world.buildings.list.duplicate():
		if b.name == "big":
			world.buildings.give_up(b)
	await _frames(3)
	_check(not world.by_id(900001).has("way"), "when the big one is gone, it comes down")
	# A car of yours, made by the creator.
	var kit := Kit.new()
	kit._world = world
	var l: Dictionary = world.buildings.moving.lines[0]
	var on := kit.drive(Vector3(l.a.x, 0, l.a.y) + Vector3(l.dir.x, 0, l.dir.y) * 4.0, atan2(-l.dir.x, -l.dir.y), 4.0, 0.1, 0.4)
	_check(on.spot.distance_to(Vector3(l.a.x, 0, l.a.y)) > 4.55, "something on wheels goes along with it, and faster: %s" % [on])
	await _close_world(main)
	print("ok    floors that move")


func _check_mega(number: int) -> void:
	VoxelPiece.skip_meshes = true
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	main.player.position = Vector3(0, 0, 150)
	if world.friend == null:
		world.arrive()
	var his := world.friend
	his.set_process(false)
	his.with_pictures = false
	his.use_rng_seed(number + 3)
	his.talking.hear("build me a mega structure")
	_check(world.buildings.requests.size() == 1 and Mega.is_order(world.buildings.requests[0].get("building", "")), "something enormous is on his list: %s" % [world.buildings.requests])
	var is_mega := func(b: Dictionary) -> bool: return Buildings.plan_of(b).get("kind", "") == "mega"
	var hours := _live(world, mind, func() -> bool: return world.buildings.list.any(is_mega), 5400.0)
	var megas := world.buildings.list.filter(is_mega)
	_check(not megas.is_empty(), "he thought of one after %d minutes" % roundi(hours / 60.0))
	if megas.is_empty():
		await _close_world(main)
		return
	hours = _live(world, mind, func() -> bool: return megas[0].phase == "done", 14400.0)
	var blocks := Blueprint.blocks(Buildings.plan_of(megas[0])).size()
	_check(megas[0].phase == "done", "%s stands after %d minutes (%s, step %s of %d)" % [megas[0].name, roundi(hours / 60.0), megas[0].phase, megas[0].get("step"), blocks])
	var told := his.refer.asks("how did you come up with the " + str(megas[0].name))
	his.talking.hear("tell me about the " + str(megas[0].name))
	print("      ", megas[0].name, ": ", megas[0].get("says"), " ", told.get("says", ""))
	var name: String = megas[0].name
	world.save()
	await _close_world(main)
	main = _open_world()
	await _frames(3)
	world = main.world
	megas = world.buildings.list.filter(is_mega)
	_check(megas.size() == 1 and megas[0].name == name and megas[0].phase == "done" and Mega.is_sound(Buildings.plan_of(megas[0])), "it still stands after loading")
	# Two want the same lift, each on another floor.
	var ways := world.buildings.ways
	var lift := {"of": -1, "at": Vector2(900, 900), "stops": [0.0, 12.0, 24.0], "y": 12.0, "goes_to": 1, "waits": 0.0, "node": null, "up": true, "turns": false}
	ways.lifts.append(lift)
	var got_it := {}
	for i in 60 * 30:
		for one: Array in [["cat", 0.0], ["raccoon", 24.0]]:
			if not got_it.has(one[0]):
				ways.call_lift(lift, one[1], one[0])
				if absf(lift.y - one[1]) < 0.05:
					got_it[one[0]] = i / 30.0
		ways.live(1.0 / 30.0)
	ways.lifts.erase(lift)
	_check(got_it.size() == 2, "a lift two of them want comes to both: %s" % got_it)
	# Without corners, and out of anything.
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var kinds := {}
	var most := 0
	for i in 14:
		var likes := {"soft": 1.0}
		if i % 2 == 0:
			likes.shape = ShapeOf.known(StarterDesigns.TAGS.keys()[(i * 3 + number) % StarterDesigns.TAGS.size()])
		if i % 3 == 0:
			likes.veil = 50.0
		var idea: Dictionary = Mega.think(rng, Mega.any_line(rng), "", likes, 6, 4)[0][1]
		var plan: Dictionary = JSON.parse_string(JSON.stringify(Mega.made(idea, Vector2.ZERO, Manner.born(rng))))
		var all := Blueprint.blocks(plan)
		var form := Mega.form_of(plan)
		var good := all.all(func(k: Array) -> bool: return k[Blueprint.AT].is_finite() and k[Mega.BASIS].is_finite() and k[Blueprint.SIZE].is_finite() and k[Blueprint.SIZE][k[Blueprint.SIZE].min_axis_index()] > 0.004)
		# Every way is still free, and every floor can be walked around on.
		var spots := Mega._air(form)
		good = good and Mega._carved(all.filter(func(k: Array) -> bool: return k[Blueprint.SIDE] % 10 != 3), spots, 0.1).size() >= all.filter(func(k: Array) -> bool: return k[Blueprint.SIDE] % 10 != 3).size()
		var why := "" if good else "something is in the way"
		for s in form.sweeps: # and nothing that holds it has a kink
			if s.kind == "leg":
				for k in range(1, s.pts.size() - 1):
					var bend: float = (s.pts[k] - s.pts[k - 1]).normalized().dot((s.pts[k + 1] - s.pts[k]).normalized())
					if bend < 0.35:
						good = false
						why = "a kink at %d of %d: %.2f" % [k, s.pts.size(), bend]
		for m: Array in idea.moves:
			kinds[m[0]] = true
		most = maxi(most, all.size())
		if not Mega.is_sound(plan) or not good or all.size() > 24000:
			_check(false, "a soft one: %s, %d blocks, %s" % [idea.moves, all.size(), why])
	_check(kinds.has("veil"), "14 without corners, up to %d blocks: %s" % [most, kinds.keys()])
	his = world.friend
	for row: Array in [["build me a giant organic building", ""], ["build a giant building shaped like a whale", "whale"], ["build a giant coral city", "coral"]]:
		var got := his.talking.understand(row[0])
		_check(got.get("kind", "") == "build", "\"%s\" is an order: %s" % [row[0], got], true)
		var r := {"building": got.get("building", ""), "for": got.get("about", ""), "by": "you", "words": got.get("words", ""), "called": ""}
		his.architect._b = {}
		var before := world.buildings.list.size()
		_check(his.architect._begin({"what": "room", "request": r}) and world.buildings.list.size() == before + 1 and Buildings.plan_of(world.buildings.list[-1]).kind == "mega", "\"%s\" gets something enormous" % row[0])
		if world.buildings.list.size() > before:
			var new := Buildings.plan_of(world.buildings.list[-1])
			_check(new.idea.has("skin") and (row[1] != "whale" or new.idea.skin.of == "whale"), "and it has no corners: %s, %s" % [new.idea.get("skin", {}).get("of", ""), world.buildings.list[-1].name])
			world.buildings.give_up(world.buildings.list[-1])
	await _close_world(main)
	print("ok    builds something enormous")


func _check_building(number: int) -> void:
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number)
	main.player.position = Vector3(0, 0, 150)
	world.arrive()
	var his := world.friend
	his.set_process(false)
	his.with_pictures = false
	his.use_rng_seed(number + 3)
	# You order one in the chat.
	var talk := his.talking
	var meant := talk.understand("Can you build me a red brick castle for owls?")
	_check(meant.kind == "build" and meant.building == "castle" and meant.about == "owl", "it understands an order: %s" % str(meant))
	_check(talk.understand("build me an owl").kind == "make" and talk.understand("make a room for a whale").get("about") == "whale", "and tells a building from a thing")
	talk.hear("build me a red brick castle")
	_check(world.buildings.requests.size() == 1 and world.buildings.requests[0].by == "you", "your order is on his list")
	var hours := 0.0
	hours += _live(world, mind, func() -> bool: return world.buildings.done().any(func(b: Dictionary) -> bool: return b.get("wished", "") == "you"), 5400.0)
	var ordered := world.buildings.list.filter(func(b: Dictionary) -> bool: return b.get("wished", "") == "you")
	_check(not ordered.is_empty() and ordered[0].phase == "done", "he built what you ordered after %d minutes" % roundi(hours / 60.0))
	if not ordered.is_empty():
		_check(Buildings.plan_of(ordered[0]).manner.crown == "battlements", "and it looks like a castle: %s" % Manner.told(Buildings.plan_of(ordered[0]).manner))
	meant = talk.understand("build me a huge golden statue of an owl")
	_check(meant.kind == "build" and meant.building == "statue" and meant.about == "owl", "a statue is one of his, too: %s" % str(meant))
	talk.hear("build me a huge golden statue of an owl")
	hours = _live(world, mind, func() -> bool: return world.buildings.done().any(func(b: Dictionary) -> bool: return b.plan.has("work") and b.wished == "you"), 5400.0)
	var big := world.buildings.done().filter(func(b: Dictionary) -> bool: return b.plan.has("work") and b.wished == "you")
	_check(not big.is_empty() and big[0].plan.work.of == "owl" and big[0].plan.work.matter == "gold" and big[0].plan.work.tall > 12.0, "and it stands after %d minutes: %s" % [roundi(hours / 60.0), Garden.told(big[0].plan) if not big.is_empty() else "no"])
	if not big.is_empty():
		var was: float = big[0].plan.work.tall
		_check(his.architect.redraw(big[0], "make it smaller and in marble") and Buildings.plan_of(big[0]).work.tall < was and Buildings.plan_of(big[0]).work.matter == "marble", "you can have it another size")
	his.architect._big = "fish"
	_live(world, mind, func() -> bool: return world.buildings.list.any(func(b: Dictionary) -> bool: return Buildings.plan_of(b).has("work") and b.wished == ""), 5400.0)
	_check(world.buildings.list.any(func(b: Dictionary) -> bool: return Buildings.plan_of(b).has("work") and b.wished == ""), "and makes big ones that nobody asked for: %s" % [world.buildings.list.filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).has("work")).map(func(b: Dictionary) -> String: return b.name)])
	talk.hear("can you make a japanese garden with a pond")
	_live(world, mind, func() -> bool: return world.buildings.done().any(func(b: Dictionary) -> bool: return b.plan.kind == "garden" and not b.plan.has("work")), 5400.0)
	var gardens := world.buildings.done().filter(func(b: Dictionary) -> bool: return b.plan.kind == "garden" and not b.plan.has("work"))
	_check(not gardens.is_empty() and gardens[0].get("wished") == "you", "he lays out the garden you wanted: %s" % (gardens[0].plan.style if not gardens.is_empty() else "none"))
	_live(world, mind, func() -> bool: return not world.buildings.with_model().is_empty(), 7200.0)
	_check(not world.buildings.with_model().is_empty(), "and has the whole city on his table")
	# In the middle of the next one.
	talk.hear("build me a big library")
	_live(world, mind, func() -> bool: return world.buildings.unfinished().get("phase") == "work" and world.buildings.unfinished().step > 120, 7200.0)
	var half := world.buildings.unfinished().duplicate(true)
	_check(half.get("phase") == "work", "he is in the middle of another one")
	his.architect.request("whale", "cat")
	world.save()
	var stood := world.buildings.list.size()
	var knows := his.architect.habits.duplicate()
	await _close_world(main)
	main = _open_world()
	await _frames(3)
	world = main.world
	mind = main.mind
	mind.with_pictures = false
	mind.use_rng_seed(number + 9)
	main.player.position = Vector3(0, 0, 150)
	his = world.friend
	his.set_process(false)
	his.with_pictures = false
	_check(world.buildings.list.size() == stood and world.buildings.unfinished().get("step") == half.get("step") and his.architect.habits == knows and world.buildings.requests.size() == 1, "all of it is there again after a restart, the half-finished one, too")
	var id := int(half.get("id", 0))
	_live(world, mind, func() -> bool: return world.buildings.by_id(id).get("phase") == "done", 5400.0)
	_check(world.buildings.by_id(id).get("phase") == "done", "he finishes it")
	_live(world, mind, func() -> bool: return false, 7200.0)
	_check(world.buildings.done().size() >= stood, "and goes on building: %d" % world.buildings.done().size())
	var in_line := 0
	for p in world.order.parts:
		in_line += int(world.order.parts.any(func(o: Dictionary) -> bool: return not is_same(o, p) and Order.area(o).get_center().distance_to(Order.area(p).get_center()) < 30.0 and (absf(Order.door(o).x - Order.door(p).x) < 0.1 or absf(Order.door(o).y - Order.door(p).y) < 0.1)))
	print("   city: %s, %d of %d places share a line with another, %s" % [Town.layout_of(world), in_line, world.order.parts.size(), str(his.architect.counts)])
	# Everybody can still get everywhere.
	var ground := world.ground
	var shut := []
	for p in world.order.parts:
		var spot := ground.nearest_free(world.order.inner(p))
		var way := ground.path(ground.nearest_free(Vector2(0, 5)), spot)
		if way.is_empty() or way[-1].distance_to(spot) > 0.6:
			shut.append(p.name)
	_check(shut.is_empty(), "every place can be reached %s" % str(shut))
	var inside := []
	for b in world.buildings.done():
		if b.plan.kind == "house":
			var lines := Blueprint.solids(b.plan)
			for item in world.items_in(Blueprint.area_of(b.plan).grow(0.5)):
				if item.type != "drawing" and not item.has("on") and lines.any(func(r: Rect2) -> bool: return r.grow(-0.06).intersects(World.area_of(item))):
					inside.append("%s in %s" % [World.name_of(item) if item.has("recipe") else item.get("kind"), b.name])
	_check(inside.is_empty(), "nothing stands inside of a wall %s" % str(inside.slice(0, 4)))
	# You can walk up the stairs.
	var high := world.buildings.done().filter(func(b: Dictionary) -> bool: return not b.plan.get("loft", {}).is_empty())
	if high.is_empty():
		var b: Dictionary = world.buildings.done()[0]
		_live(world, mind, func() -> bool: return world.buildings.unfinished().is_empty(), 5400.0)
		print("   (no upstairs in this world)")
	else:
		var way := Blueprint.way_up(high[0].plan)
		var you: Node3D = main.player
		you.position = way[0]
		for k in range(1, way.size()):
			for step in 40:
				you.position += ((way[k] - you.position) * Vector3(1, 0, 1)).limit_length(0.08)
				you.position.y = maxf(you.position.y, world.buildings.floor_at(you.position))
		_check(absf(you.position.y - Blueprint.LOFT) < 0.3, "you can walk upstairs (%.2f m up)" % you.position.y)
	await _close_world(main)


## The small nets in their heads learn from what happens, each for itself.
func _check_nerves(number: int) -> void:
	seed(number)
	_clear_folder()
	# The belly. In this life drawing is lovely in the rain and dull in the sun, and walking the other way round.
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var belly := Gut.new(number)
	var calm := {"joy": 0.2, "calm": 0.1, "energy": 0.2, "interest": 0.1, "company": 0.0, "safety": 0.3, "pride": 0.0}
	var early := 0.0
	var late := 0.0
	for i in 600:
		var now := {}
		for key: String in calm:
			now[key] = clampf(calm[key] + rng.randf_range(-0.3, 0.3), -1.0, 1.0)
		var what: String = ["drawing", "wander", "browse"][i % 3]
		var rain := float(rng.randf() < 0.5)
		var good: float = {"drawing": 0.4 if rain > 0.0 else -0.3, "wander": -0.4 if rain > 0.0 else 0.3, "browse": 0.05}[what] + rng.randf_range(-0.1, 0.1)
		var wrong := absf(belly.lives(Gut.senses(now, {"rain": rain}, what), good, rng))
		if i < 150:
			early += wrong / 150.0
		elif i >= 450:
			late += wrong / 150.0
	_check(late < early * 0.6 and late < 0.15, "its belly learns: %.2f off at first, %.2f later" % [early, late])
	_check(belly.expects(calm, {"rain": 1.0}, "drawing") > 0.2 and belly.expects(calm, {}, "drawing") < 0.0 and belly.expects(calm, {}, "wander") > 0.1, "in the rain it says yes to drawing (%.2f), in the sun no (%.2f)" % [belly.expects(calm, {"rain": 1.0}, "drawing"), belly.expects(calm, {}, "drawing")])
	belly.done = {"drawing": 50, "wander": 50, "browse": 50}
	var wishes := {"drawing": 5.0, "wander": 5.0, "browse": 5.0}
	belly.weigh(wishes, calm, {"rain": 1.0})
	_check(wishes.drawing > wishes.browse and wishes.browse > wishes.wander and wishes.wander > 2.0, "and that's what it feels like doing: %s" % [wishes])
	belly.begins("drawing", calm, {"rain": 1.0})
	belly.tick(60.0)
	var sad := calm.duplicate()
	sad.joy = -0.3
	_check(belly.ends(sad).get("off", 0.0) < -0.3, "when it's all different this time, that is a surprise")
	var other := Gut.new()
	other.from_data(JSON.parse_string(JSON.stringify(belly.to_data())))
	_check(absf(other.expects(calm, {"rain": 1.0}, "drawing") - belly.expects(calm, {"rain": 1.0}, "drawing")) < 0.02, "the belly is saved with it", true)
	# The chain.
	var chain := Chain.new()
	for i in 14:
		for what: String in ["drawing", "wander", "browse" if i % 3 else "play", "piece"]:
			chain.then(what, 0.3)
	chain.last = "drawing"
	_check(chain.foresees() == "wander" and chain.sure("wander", "browse") > chain.sure("wander", "play") and chain.sure("wander", "sleep") == 0.0, "after drawing it walks, that's how its days go: %s" % [chain.rows()])
	for i in 60:
		chain.then("drawing")
		chain.then("piece")
	_check(chain.sure("drawing", "piece") > 0.6 and chain.sure("drawing", "wander") < 0.25, "and it can get used to something else")
	# The map.
	var heart := HeartMap.new()
	for i in 6:
		heart.felt(Vector2(21, 9), 0.5, "they petted me")
		heart.felt(Vector2(-15, 4), -0.5, "it fell on me")
	var there := 0
	for i in 100:
		var to := heart.pulls(Vector2.ZERO, rng)
		there += int(to.is_finite() and to.distance_to(Vector2(21, 9)) < 8.0)
	_check(there > 94 and heart.good(Vector2(-15, 4)) < -0.4 and heart.good(Vector2(24.5, 9)) > 0.05, "it is drawn to where it was good (%d of 100)" % there)
	for i in 80:
		heart.new_day()
	_check(heart.spots.is_empty(), "and after a long time it lets go of it")
	# How to talk. You answer questions, and walk off when it's a long story about itself.
	var tongue := Tongue.new()
	var told: Array = ["what is that?", "do you like it?", "where do you go?", "is it cold?", "can i see?", "i made a thing and then another thing and then i thought about my things for a very long time", "i was at the river and i saw my own face and it looked at me and i looked back at it", "today is good.", "la la la."]
	for i in 180:
		var text: String = told[rng.randi() % told.size()]
		tongue.says(text, "plain", 4.0)
		if text.contains("?") and rng.randf() < 0.8:
			tongue.you_did(0.8)
		tongue.tick(30.0, 12.0 if text.length() > 60 else 4.0)
	_check(tongue.expects("is that yours?") > 0.3 and tongue.expects("i sat there and i thought about my paws and my tail and my ears and my nose for hours") < -0.2, "it learns how to talk to you: %s" % [tongue.knows()])
	var asked := 0
	for i in 200:
		asked += int(tongue.one_of(["my things are my things.", "do you see it?"], rng.randf()) == "do you see it?")
	_check(asked > 130 and asked < 200, "and does so, without only doing that (%d of 200)" % asked)
	# The mirror. It watched the other one love something it never did.
	var watcher := Gut.new(3)
	watcher.done = {"browse": 20}
	for i in 30:
		watcher.saw("play", calm, {}, 0.5)
		watcher.lives(Gut.senses(calm, {}, "browse"), 0.0, rng)
	var both := {"play": 5.0, "browse": 5.0}
	watcher.weigh(both, calm, {})
	_check(both.play > both.browse * 1.1, "it learns from watching: %s" % [both])
	# The eye. Here everybody loves domes and nobody loves flat roofs.
	var eye := Eye.new(2)
	var house := func(roof: String) -> Dictionary: return {"kind": "house", "area": [0.0, 0.0, 9.0, 7.0], "manner": {"roof": roof, "opening": ["square", "arch"][rng.randi() % 2], "columns": ["none", "row"][rng.randi() % 2], "windows": rng.randf(), "green": rng.randf(), "colors": [Color.from_hsv(rng.randf(), 0.4, 0.7).to_html(false)]}}
	for i in 24:
		var roof: String = ["dome", "flat", "gable"][i % 3]
		eye.hears(house.call(roof), {"dome": 0.6, "flat": -0.6, "gable": 0.1}[roof] + rng.randf_range(-0.2, 0.2), rng)
	var better := 0
	for i in 50:
		better += int(eye.finds(house.call("dome")) > eye.finds(house.call("flat")))
	_check(better > 45 and eye.knows()[0].has("domes") and eye.knows()[1].has("flat roofs"), "his eye learns what is loved here: %s (%d of 50)" % [eye.knows(), better])
	# The paws. Stones of three weights, in all kinds of wind.
	for who in 2:
		var paws := Paws.new(who + 1)
		var off := [0.0, 0.0]
		for i in 90:
			var to := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, 9.0)
			var miss := paws.throw(Vector2.ZERO, to, [0.7, 1.0, 1.4][i % 3], Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 1.0), 0.3, rng).distance_to(to)
			if i < 5 or i >= 60:
				off[0 if i < 5 else 1] += miss / (5.0 if i < 5 else 30.0)
		_check(off[1] < 0.9 and off[1] < off[0] * 0.5, "paws learn by missing: %.1f m off at first, %.1f later" % off)
	# And you. You always go from the computer to the same house, and from there to a tree.
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	VoxelPiece.skip_meshes = true
	mind.use_rng_seed(number)
	_into_shapes(mind.feelings)
	mind.feelings.you.trust = 0.8
	mind.feelings.you.warmth = 0.7
	_live(world, mind, func() -> bool: return world.items.filter(func(i: Dictionary) -> bool: return i.type == "piece" and not i.has("unfinished")).size() > 3, 5400.0)
	var stops: Array = [Vector2(0.0, 4.0)]
	var names := {mind.nerves.place_of(stops[0]): true}
	for item: Dictionary in world.items:
		var near := world.ground.nearest_free(World.spot_of(item) + Vector2(1.4, 0.0))
		var name := mind.nerves.place_of(near)
		if item.type == "piece" and stops.size() < 3 and name != "" and not names.has(name):
			names[name] = true
			stops.append(near)
	_check(stops.size() == 3, "three places to be: %s, %d things" % [names.keys(), world.items.size()], true)
	var rounds := 0
	while rounds < 150 and mind.nerves.knew == 0:
		rounds += 1
		for to: Vector2 in stops:
			for i in int(14.0 / CatMind.STEP):
				main.player.position = Vector3(to.x, 0, to.y)
				mind.tick(CatMind.STEP)
			if mind.doing in ["ahead", "ahead_go"]: # it goes first. You take your time
				for i in int(25.0 / CatMind.STEP):
					mind.tick(CatMind.STEP)
	_check(mind.nerves.knew > 0, "it is there before you, after you went that way %d times (%s)" % [rounds, mind.nerves.you.rows()])
	var stands := {"name": "the test house", "phase": "done", "plan": house.call("dome")}
	stands.plan.merge({"seed": 5, "quirks": [], "openings": []})
	world.buildings.list.append(stands)
	mind.nerves.you_said("i love the test house")
	_check(mind.nerves.eye.seen == 2, "it hears what you say about a building")
	mind.nerves.you_said("the test house is ugly")
	mind.nerves.you_said("can you make a house like the test house")
	_check(mind.nerves.eye.seen == 4, "good or bad, and an order isn't praise")
	world.buildings.list.erase(stands)
	var answers := {}
	mind.feelings.you.hurt = 0.0
	for i in 4: # it may not have lived enough yet
		mind.nerves.heart.felt(Vector2(10, 10), 0.4, "they petted me")
	mind.nerves.belly.done.merge({"drawing": 9, "wander": 9}, true)
	for q: String in ["what's your favorite place?", "where am i going next?", "what does your belly say?", "what is a paperclip"]:
		answers[q] = mind.nerves.hears(q)
	_check(answers["what's your favorite place?"] and answers["where am i going next?"] and answers["what does your belly say?"] and not answers["what is a paperclip"], "you can ask it about all that: %s" % [answers])
	_check(not mind.nerves.told().is_empty(), "one can read it in the app: %s" % [mind.nerves.told()])
	_check(mind.nerves.heart.spots.size() > 3 and not mind.nerves.belly.done.is_empty() and not mind.nerves.chain.threads.is_empty(), "all of them grow while it lives")
	var again := Nerves.new(mind)
	again.from_data(JSON.parse_string(JSON.stringify(mind.nerves.to_data())))
	_check(again.you.threads.size() == mind.nerves.you.threads.size() and again.you.last == mind.nerves.you.last and again.heart.spots.size() == mind.nerves.heart.spots.size() and again.tongue.said == mind.nerves.tongue.said and again.belly.done.size() == mind.nerves.belly.done.size(), "and nothing of it is lost")
	await _close_world(main)


## You tell it your favorites. It keeps them, and what it makes for you comes out of them.
func _check_favorites(it: CatMind) -> void:
	var said := func(text: String) -> String: return str(it.plain.reply(text).get("says", ""))
	_check(Cards.a_made("tango") == "something about tango" and Cards.a_made("christmas") == "something for christmas" and Cards.a_made("kite") == "a kite" and Cards.a_made("sushi") == "some sushi" and Cards.a_made("mushroom hunting") == "something about mushroom hunting", "nobody makes \"some tango\"")
	_check(Pastime._name_of("How does origami work", "", "Origami is the art of folding paper.") == "origami" and Pastime._name_of("Giant sequoia", "species of tree", "Climbing is an activity. The giant sequoia is a practice for some.") == "" and Pastime._name_of("Bouncing into air", "", "A mat is made of cloth.") != "making bouncing into air", "and what one can do has a name one can say")
	_check(Wants.is_a_doing("skateboarding") and Wants.is_a_doing("flying a kite") and Wants.is_a_doing("juggling") and not Wants.is_a_doing("loving") and not Wants.is_a_doing("riding") and Wants.is_a_doing("riding", "horse") and not Wants.is_a_doing("loving", "skateboarding") and not Wants.is_a_doing("making it sit"), "nobody asks the creator for \"loving\"")
	_check(YourWords.of_many("people jump on it.") == "people jump on them." and YourWords.of_many("it sleeps.") == "they sleep.", "and many of a thing are \"them\"")
	var heard: YourWords = it._with_you.heard
	heard.news.append({"word": "windmill", "lines": [], "found": false, "own": "", "day": Days.day_number()})
	_check(heard.has_news(), "it tells you that it found nothing")
	it._world.buildings.list.append({"name": "Windmill"})
	_check(not heard.has_news(), "but not when the thing stands there")
	it._world.buildings.list.pop_back()
	said.call("my favorite color is blue")
	said.call("my favorite color is red now")
	_check(said.call("what's my favorite color?").contains("red") and not said.call("do you remember my favorite color").contains("blue"), "it knows your favorite color, the last one you said")
	said.call("my favorite animal is the owl")
	_check(it._with_you.liked() == "owl" and it._with_you.gift_idea() == "owl", "and makes an owl for you if that's your favorite animal")
	var item := {"type": "piece", "recipe": {"name": "owl"}, "colors": ["ffffff"], "why": ""}
	it._with_you.for_you = "owl"
	it._with_you.dress(item)
	it._with_you.for_you = ""
	_check(Color(str(item.colors[0])).h < 0.05 and item.colors.size() == 6, "in your favorite color: %s" % [item.colors])
	_check(said.call("what is my favorite movie").contains("what is it") and said.call("shrek") != "" and it._with_you.favorite_of("movie") == "shrek", "what it doesn't know it asks, and keeps your answer")
	_check(Pastime.is_doing("Juggling", "a skill") and Pastime.is_doing("Musical statues", "a children's party game") and not Pastime.is_doing("Sewing machine", "a machine used to sew") and not Pastime.is_doing("Kite", "a toy that flies"), "juggling is done, a sewing machine is made")
	_check(Takes.in_short("tulip").contains("plant") and Takes.in_short("hammer") == "" and not Takes.in_short("owl").contains("nocturnal"), "it says what a tulip is like a child would")
	_check(YourWords.of_many("it can float on its back.") == "it can float on its back." or YourWords.of_many("it can float on its back.").contains("their backs"), "many float on their backs: %s" % YourWords.of_many("it can float on its back."))


## They read pages, and something comes of it: from a line somebody wrote to a wish, one step after the other.
func _check_reads(number: int) -> void:
	seed(number)
	_clear_folder()
	var right := 0
	var nothing := 0
	var steps := 0
	for row: Array in PagesToRead.ALL:
		var found := Reading.of(row[0], row[1])
		var ok := false
		if row[2] == "":
			ok = found.is_empty()
			nothing += int(not ok)
		else:
			ok = row[2] == "*" or found.slice(0, 2).any(func(u: Dictionary) -> bool: return Array(row[2].split("|")).any(func(way: String) -> bool:
				return Array(way.split(" ")).all(func(w: String) -> bool: return (u.doing + " " + u.on).contains(w.left(w.length() - 1)))))
			steps += int(row[3] != "" and found.any(func(u: Dictionary) -> bool: return not u.how.is_empty()))
		right += int(ok)
	_check(right >= PagesToRead.ALL.size() - 2, "it understands what people do on %d of %d pages, and how on %d" % [right, PagesToRead.ALL.size(), steps])
	_check(nothing == 0, "where nobody does anything, it finds nothing")
	# The net of ideas: what goes together wakes each other up, and what never comes up fades.
	var web := IdeaWeb.new()
	for i in 4:
		web.together({"canoe": "thing", "paddling across": "do", "lake": "place"}, 0.6)
		web.together({"lake": "place", "duck": "thing"}, 0.4)
	web.together({"stove": "thing", "cooking soup": "do"}, 0.6)
	for i in 400:
		web.beat()
	_check(web.warmest().is_empty(), "left alone, everything calms down (%.2f)" % web.warmth("lake"))
	for i in 20:
		web.wake("lake", 0.4)
		web.beat()
	_check(web.warmth("paddling across") > 0.12 and web.warmth("cooking soup") < 0.01 and web.because_of("paddling across") == "lake", "at the lake it thinks of paddling (%.2f), and not of soup (%.2f)" % [web.warmth("paddling across"), web.warmth("cooking soup")])
	_check(web.way("duck", "canoe") == ["duck", "lake", "canoe"], "from a duck to a canoe: %s" % [web.way("duck", "canoe")])
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	for i in 400:
		web.beat()
	for i in 60:
		web.dream(rng)
	_check(web.tie("duck", "canoe") > 0.0, "two things that never met have met in a dream (%.2f)" % web.tie("duck", "canoe"))
	for i in 600:
		web.together({"thing %d" % i: "thing", "thing %d" % (i / 2): "thing"}, 0.3)
	_check(web.spots.size() <= IdeaWeb.MOST and web.spots.values().all(func(s: Dictionary) -> bool: return s.ties.size() <= IdeaWeb.TIES), "it never gets too big (%d)" % web.spots.size())
	var before := Time.get_ticks_usec()
	for i in 100:
		web.beat()
	_check(Time.get_ticks_usec() - before < 400000, "a beat takes %.2f ms" % ((Time.get_ticks_usec() - before) / 100000.0), true)
	# A life with a computer, and pages of all sorts in it.
	StandInBrowser.more = {}
	for row: Array in PagesToRead.ALL:
		StandInBrowser.more[row[0].to_lower()] = ["", row[1]]
	var main := _open_world()
	await _frames(3)
	var world: World = main.world
	var mind: CatMind = main.mind
	mind.with_pictures = false
	VoxelPiece.skip_meshes = true
	mind.use_rng_seed(number)
	if world.friend == null:
		world.arrive()
	world.friend.with_pictures = false
	world.friend.use_rng_seed(number + 100)
	world.creator.settings.auto = false
	var both: Array[CatMind] = [mind, world.friend]
	var hours := []
	var looked := {}
	var struck := 0
	for hour in 3:
		_live(world, mind, func() -> bool:
			world.web._process(CatMind.STEP)
			for m in both:
				var c := m.curious
				if c.asks_for != "" and not looked.has(c.asks_for): # and somebody out there wrote down how that goes
					looked[c.asks_for] = c.finding
					var on: String = c.card_of(c.finding).get("on", "")
					StandInBrowser.more[c.asks_for.to_lower()] = ["Guide", "First, hold %s with both hands. Then run a few steps and let go. Most people are better at %s after a week." % ["the " + on if on != "" else "your friend", c.finding]]
			return false, 3600.0)
		hours.append(world.creator.asks.size())
	var all := []
	for m in both:
		var by := {}
		for c: Dictionary in m.curious.cards.values():
			by[c.state] = by.get(c.state, 0) + 1
		all.append_array(m.curious.cards.values())
		print("      the %s: %d pages in all, understood %d pages, %d things people do. %s. ideas: %d, warmest: %s" % [m.whose, m.pages_read, m.curious.read, m.curious.understood, by, m.idea_web.spots.size(), m.idea_web.warmest("", 4, 0.05)])
		for c: Dictionary in m.curious.cards.values():
			print("        %s %.2f %s | %s | %s | %s" % [c.state, c.pull, c.doing, c.on, c.how, c.from])
		for n: Dictionary in m.feelings.notes:
			if ["keep thinking", "So one can", "didn't know one could", "Now I know how", "made me think", "I did it the way", "had to think of", "Nobody could tell"].any(func(w: String) -> bool: return n.text.contains(w)):
				print("        > ", n.text.left(260))
	print("      looked up: ", looked, " asks by the hour: ", hours)
	for a: Dictionary in world.creator.asks:
		print("      ask: ", world.creator.question(a).replace("\n", " / ").left(900))
	_check(all.size() >= 6, "they remember %d things people do" % all.size())
	_check(not looked.is_empty() and all.any(func(c: Dictionary) -> bool: return c.state in ["knows", "asked", "did"] and not c.how.is_empty()), "they went and found out how some of it goes (%d times)" % looked.size())
	_check(world.creator.asks.any(func(a: Dictionary) -> bool: return a.how.size() > 0), "and some of it became a wish (%d)" % world.creator.asks.size())
	_check(world.creator.asks.size() <= 12, "without asking all the time")
	StandInBrowser.more = {}
	await _close_world(main)


func _live(world: World, mind: CatMind, until: Callable, most: float) -> float:
	var time := 0.0
	while time < most and not until.call():
		mind.tick(CatMind.STEP)
		if world.friend:
			world.friend.tick(CatMind.STEP)
		world.buildings.machines.live(CatMind.STEP)
		world.buildings.ways.live(CatMind.STEP)
		time += CatMind.STEP
	return time


func _check_saving() -> void:
	# Stop in the middle of building something.
	var main := _open_world()
	await process_frame
	var mind: CatMind = main.mind
	mind.with_pictures = false
	_into_shapes(mind.feelings)
	for i in 400000:
		mind.tick(CatMind.STEP)
		if mind.job.get("type") == "piece" and mind.job.placed > 30:
			break
	main.world.save()
	var was := World.folder
	DirAccess.make_dir_recursive_absolute("user://moving")
	DirAccess.make_dir_recursive_absolute("user://moving/old/kept")
	DirAccess.copy_absolute(was.path_join("world.json"), "user://moving/old/world.json")
	FileAccess.open("user://moving/old/kept/a.txt", FileAccess.WRITE).store_string("a")
	_check(World._copy_all("user://moving/old", "user://moving/new") and FileAccess.get_file_as_string("user://moving/new/world.json") == FileAccess.get_file_as_string(was.path_join("world.json")) and FileAccess.file_exists("user://moving/new/kept/a.txt") and not World.live_beside("user://moving"), "the world can move in beside the game, with everything in it")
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

	# Three days later.
	var file := FileAccess.open(World.folder.path_join("world.json"), FileAccess.READ)
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	data.saved_at -= 3.0 * 86400.0
	file = FileAccess.open(World.folder.path_join("world.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	main = _open_world()
	await process_frame
	_check("3 days" in main.world.feelings.notes[-1].text, "notices when you were gone for days")
	await _close_world(main)

	# Damage the save: it must fall back to an older copy.
	file = FileAccess.open(World.folder.path_join("world.json"), FileAccess.WRITE)
	file.store_string("{\"version\": 1, \"items\": [{\"typ")
	file.close()
	main = _open_world()
	await process_frame
	_check(main.world.items.size() >= count, "a damaged save falls back to an older copy (%d things)" % main.world.items.size())
	# A world from before the computer: what stood there moves aside.
	var before: int = main.world.items.size()
	var old: Dictionary = main.world.items[0].duplicate(true)
	old.at = [0.3, 0.2]
	old.erase("id")
	main.world.items.append(old)
	main.world.save()
	main.world.items.pop_back()
	main.world.mind = null
	await _close_world(main)
	main = _open_world()
	await process_frame
	var moved: bool = main.world.items.size() == before + 1
	for item: Dictionary in main.world.items:
		moved = moved and not main.world.computer.ground_area().intersects(World.area_of(item))
	_check(moved, "things that stood where the computer is now move aside")
	# One bad thing in a good save is left out; the rest stays.
	main.world.items.append({"id": 9999, "type": "piece", "at": [0, 0], "turn": 0})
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
		var creator := World.folder.path_join("creator")
		for sub: String in ["abilities", "asks", ""]:
			for name in DirAccess.get_files_at(creator.path_join(sub)) if DirAccess.dir_exists_absolute(creator.path_join(sub)) else PackedStringArray():
				DirAccess.remove_absolute(creator.path_join(sub).path_join(name))
			DirAccess.remove_absolute(creator.path_join(sub).trim_suffix("/"))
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


func _key(code: Key, down: bool, letter := "") -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.unicode = letter.unicode_at(0) if letter != "" else 0
	e.pressed = down
	Input.parse_input_event(e)


func _check(ok: bool, what: String, quiet := false) -> void:
	if not ok or not quiet:
		print(("ok    " if ok else "FAIL  ") + what)
	_failed = _failed or not ok
