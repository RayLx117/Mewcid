extends SceneTree
## Checks the way to Claude Code and back: is it found, does it start in the right folder with the right words, does the
## answer come into the running game? With a stand-in (stand_in_claude.cs), so nobody's account is used.
## godot --headless --path . --script tools/check_session.gd

func _initialize() -> void:
	_run()


func _run() -> void:
	World.folder = "user://it's a session check"
	Services.pretend = true
	World.lives_on = false
	World.alone = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("Cat/Mind").set_process(false)
	root.add_child(main)
	for i in 3:
		await process_frame
	var answer := FileAccess.open(OS.get_environment("STAND_IN_ANSWER"), FileAccess.WRITE)
	answer.store_string(FileAccess.get_file_as_string("res://data/creator_guide.md").get_slice("```gdscript", 1).get_slice("```", 0).strip_edges() + "\n")
	answer.close()
	var creator: Creator = main.world.creator
	creator._all.folder = ProjectSettings.globalize_path(creator._all.folder)
	creator._lay_out()
	var ok := _say("Claude Code is found", creator.find_claude() != "")
	creator.look_who_is_signed_in()
	var since := Time.get_ticks_msec()
	while creator.signed == "" and Time.get_ticks_msec() - since < 60000:
		await process_frame
	ok = _say("it knows that somebody is signed in", creator.signed == "yes" and not FileAccess.file_exists(creator._all.folder.path_join("aside_signed.json"))) and ok
	creator.begin_session("It's a \"check\"")
	while creator.is_asking("hello") and Time.get_ticks_msec() - since < 120000:
		await process_frame
	ok = _say("a session begins and says hello (%s)" % creator._session.get("says", creator.note), creator.has_session() and creator.settings.way == "session") and ok
	var ask := creator.wish({"doing": "riding", "on": "horse", "how": ["Horses are used for riding."], "from": "Horse"}, "cat")
	creator.approve(ask)
	var began := Time.get_ticks_msec()
	while ask.state == "sent" and creator.note == "" and Time.get_ticks_msec() - began < 90000:
		await process_frame
	print("      %s, %s, %.1f s, %s" % [ask.state, creator.how_it_is(), (Time.get_ticks_msec() - began) / 1000.0, ask.problem])
	ok = _say("it answers, and the ability is in the running game", ask.state == "made" and creator._all.library.has(ask.file)) and ok
	var log := FileAccess.get_file_as_string(OS.get_environment("STAND_IN_LOG")).replace("\r", "").split("\n", false)
	print("      ", log)
	ok = _say("it works in the creator folder", log.size() > 0 and log[0].replace("\\", "/").to_lower() == creator._all.folder.to_lower()) and ok
	var heard := Array(log.slice(1)).filter(func(w: String) -> bool: return not w.begins_with("stdin:")).map(_without_number)
	ok = _say("every word arrives whole", heard == Array(creator.session_words(ask)).map(_without_number)) and ok
	# The other way: a session that stays open while you talk.
	FarMind.unseen = true
	var far: FarMind = main.world.far_mind
	for i in 3:
		var got := [null]
		var question := "They say: \"caf\u00e9 %d\"\nAnd a second line. " % i + "long ".repeat(400 * i)
		began = Time.get_ticks_msec()
		far.ask(question, func(a: Dictionary) -> void: got[0] = a)
		while got[0] == null and Time.get_ticks_msec() - began < 30000:
			await process_frame
		var line := JSON.stringify({"type": "user", "message": {"role": "user", "content": question}})
		var want := "%d letters, turn %d, %d in the guide" % [line.length(), i + 1, FarMind.guide().replace("\r", "").length()]
		ok = _say("talking, line %d: %s (%.1f s) %s" % [i + 1, got[0], (Time.get_ticks_msec() - began) / 1000.0, far.note], got[0] is Dictionary and got[0].get("say") == want) and ok
	var pid := far._pid
	far.close()
	OS.delay_msec(500)
	ok = _say("and it's closed when you leave", pid != 0 and not OS.is_process_running(pid)) and ok
	quit(0 if ok else 1)


## The session has another number each time, and the next wish goes on in the same one.
func _without_number(word: String) -> String:
	return "session" if word.begins_with("--session-id=") or word.begins_with("--resume=") else word


func _say(what: String, good: bool) -> bool:
	print("ok    " if good else "FAIL  ", what)
	return good
