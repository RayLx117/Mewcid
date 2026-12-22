extends SceneTree
## Automatic checks that need no graphics. Prints FAIL lines and exits with 1 if any fail.
## godot --headless --path . --fixed-fps 30 --script tools/check.gd -- [things to make] [seed] [part]
## part is "quick", "web", "life", "order" or "saving"; without it everything runs. The parts can run side by side.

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
	Web.stand_in = func() -> Control: return StandInBrowser.new()
	_clear_folder()
	if part in ["", "quick"]:
		_check_designs(number)
		await _check_controls()
		await _check_physics(number)
		_check_feelings(number)
		await _check_noticing(number)
	if part in ["", "web"]:
		_check_cards(number)
		_check_gate()
		_check_days(number)
		_check_guessing(number)
		_check_pixels(number)
		_check_pages()
		await _check_surfing(number)
	if part in ["", "life"]:
		await _check_long_life(goal, number)
	if part in ["", "order"]:
		_check_ground(number)
		await _check_full_world(number)
	if part in ["", "saving"]:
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


# --- What it knows and finds --------------------------------------------------------------

func _check_cards(number: int) -> void:
	Cards.from_data(null)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var names := []
	for name: String in StandInBrowser.THINGS: # it only knows what it read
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
	for t: Array in [["Barn owl", "Species of owl", true], ["Battle of Hastings", "1066 battle", false], ["John Smith", "English footballer (born 1980)", false], ["Colt", "American gun company", false], ["Teapot", "Vessel for tea", true], ["Smallpox", "Infectious disease", false], ["Some film", "2009 film", false], ["Anything", "", false]]:
		_check(Gate.lets_in(t[0], t[1], "") == t[2], "the gate %s %s" % ["opens for" if t[2] else "stays shut for", t[0]], true)
	_check(not Gate.kind_words("It was used to kill rats.") and Gate.kind_words("It skilfully builds a nest."), "looks at whole words")
	_check(Gate.plain("Café (French: [kafe]) — “São” 5% & 6/7") == "Cafe - Sao 5 percent and 6 or 7", "plain text: " + Gate.plain("Café (French: [kafe]) — “São” 5% & 6/7"))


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
	for row: Array in [["https://en.wikipedia.org/wiki/Owl", true], ["https://xkcd.com/1", true], ["https://www.nytimes.com/games/wordle/index.html", true], ["http://plain.org/", false], ["javascript:alert(1)", false], ["file:///etc/passwd", false], ["https://192.168.1.1/", false], ["https://localhost/", false],
			["https://router.local/", false], ["https://mail.google.com/", false], ["https://x.com/a", false], ["https://www.paypal.com/", false], ["https://shop.org/checkout", false], ["https://site.org/login?next=a", false], ["https://site.org/tool.exe", false], ["https://deep.example.net/page", false], ["https://site.org/buy-a-gun", false], ["https://nice.org@mail.bad.org/", false]]:
		_check(web.may_go(row[0]) == row[1], "an animal %s to %s" % ["may go" if row[1] else "never goes", row[0]], true)
	_check(Web.site_of("accounts.google.com") == "google.com" and Web.site_of("a.b.co.uk") == "b.co.uk", "knows which site belongs to which")
	_check(Web.address_for("nasa.gov") == "https://nasa.gov" and Web.address_for("what is an owl?").begins_with(Web.HOME), "an address is an address, words are a question")
	web.free()
	for junk: String in ["", "[]", "{\"eyes\":1}", "{\"eyes\":1,\"size\":[1,2],\"things\":[5,{\"kind\":\"bomb\"}],\"tiles\":\"x\",\"title\":7}", "{\"eyes\":1,\"size\":[\"a\",null],\"text\":{},\"pictures\":[[]]}"]:
		var p := Page.from_message(junk)
		_check(p == null or (p.things.is_empty() and p.text.is_empty()), "nonsense from a page is turned down", true)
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
	var bad := StandInBrowser.visits.filter(func(u: String) -> bool: return u.contains("guns") or u.contains("login"))
	_check(bad.is_empty(), "never went where it shouldn't %s" % str(bad))
	# One puzzle after another.
	var won := 0
	world.web._idle = 999.0
	world.web._process(0.1)
	world.web._process(0.1)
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
	Brain.pretend = Callable()
	_check(asked[0] > 20 and ideas > 0, "the model chose %d times and had %d ideas" % [asked[0], ideas])
	bad = StandInBrowser.visits.filter(func(u: String) -> bool: return u.contains("gun") or u.contains("login") or u.contains("%3C"))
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


## Returns how long it took, in seconds.
func _surf(world: World, s: Surfing) -> float:
	var t := 0.0
	while t < 1500.0 and not s.tick(0.1):
		world.web._process(0.1)
		t += 0.1
	return t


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
	player.position = Vector3(-11.6, 0, -3.2)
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
	_check(browser.url.ends_with("?q=owl%20was") and player.position == where, "you can type there, and letters don't walk you away (%s)" % browser.url)
	_check(not Surfing.new(main.mind).tick(0.1) == false, "the cat waits while you're there")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await _frames(2)
	_check(not player.seated and not main.panel.visible, "Esc stands you up")
	for run: Array in [
			[Vector3(1.6, 0, 9.4), Vector3(0, 0, -1), "the cat"],
			[Vector3(-9.2, 0, -11), Vector3(-1, 0, 0), "the bed"],
			[Vector3(-6, 0, -10), Vector3(0, 0, -1), "a wall"],
			[Vector3(-0.4, 0, 5), Vector3(0, 0, -1), "the computer"]]:
		player.position = run[0]
		player.look_at(player.position + run[1])
		_key(KEY_W, true)
		_key(KEY_SHIFT, true)
		await _frames(90)
		_key(KEY_W, false)
		_key(KEY_SHIFT, false)
		_check(player.position.z > -13.4 and player.position.x > -14.2 and _touching(player, 0.25) == "", "can't walk through " + run[2])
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
	for fact: String in StarterDesigns.FACTS.values():
		for letter in fact.to_upper().replace("/", " "):
			_check(letter == " " or Words.FONT.has(letter), "the letter %s can be drawn" % letter, true)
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
	_check(f.now.safety < safe - 0.3, "running at it startles it")
	var trust: float = f.you.trust
	f.you.hurt = 0.0
	player.position = cat.position + ahead * 3.0
	for i in 1200:
		senses.notice(0.25, cat, player, none, false, true)
	_check(f.you.trust > trust and f.you.trust < trust + 0.3, "staying near quietly slowly wins its trust")
	await _close_world(main)
	_clear_folder()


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
		if world.web.in_use != "":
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
		var pick: Array = world.feelings.pick_subject(mind._rng, world.names_made(4))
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
	_check(world.items.size() <= 301 and mind.taken_apart >= 2, "a computer at its limit gets no more things: %d now, %d taken apart, %d moved" % [world.items.size(), mind.taken_apart, mind.moved])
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
		placed += int(not order.part(int(a.get("part", -1))).is_empty())
		for b: Dictionary in made:
			if is_same(a, b):
				continue
			if int(a.part) == int(b.part):
				inside += order.closeness(a, b)
				pairs.x += 1
			else:
				outside += order.closeness(a, b)
				pairs.y += 1
	print("      places: %s" % ", ".join(PackedStringArray(order.parts.map(func(p: Dictionary) -> String: return "%s (%d, %.0f m)" % [p.name, order.members(p).size(), Order.area(p).get_center().length()]))))
	print("      sorts by %s, its eye %s" % [order.sorting, order.eye])
	_check(placed == made.size(), "everything has a place it belongs to")
	_check(order.parts.size() >= 4, "%d places" % order.parts.size())
	_check(pairs.x > 0 and inside / pairs.x > outside / maxf(pairs.y, 1.0) + 0.15, "things in one place belong together (%.2f, against %.2f)" % [inside / maxf(pairs.x, 1.0), outside / maxf(pairs.y, 1.0)])
	_check(mind.moved > 0 or made.size() < 32, "moved %d things to where they sit better, took %d apart" % [mind.moved, mind.taken_apart])
	_check(order.parts.filter(func(p: Dictionary) -> bool: return p.way).size() >= order.parts.size() / 2, "paths lead to its places (%d stones)" % world.ground.paved().size())
	_check(order.reach() < 60.0, "stays near the computer (%.0f m)" % order.reach())
	var ids := {}
	for item in world.items:
		ids[int(item.id)] = true
	_check(ids.size() == world.items.size(), "everything has its own number")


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
