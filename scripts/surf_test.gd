class_name SurfTest
extends Node
## Mewcid.exe -- --surf-test="kite|skipping stones|" --minutes=15
## A world of its own that is thrown away afterwards, in which both of them do nothing but surf: one subject after the other, and
## for an empty one whatever they feel like. Everything they do there is in user://surf_test/log.txt, with a picture of every page,
## and what came of each subject is in user://surf_test/report.txt. Then the game closes by itself.

const PLACE := "user://surf_test"
const PATIENT := 25.0             # then it drops what it has in its paws

static var subjects := PackedStringArray()
static var minutes := 15.0

var _main: Node
var _next := 0
var _now := {}                    # who -> {"of", "at", "desk"}
var _since := {}                  # who -> how long it hasn't been at the keys
var _report: Array = []
var _over := 0.0
var _slow := 0.0
var _frames := 0


## Has to be there before the world is.
static func is_wanted() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--surf-test"):
			subjects = a.get_slice("=", 1).split("|") if a.contains("=") else PackedStringArray([""])
			return true
	return false


static func prepare() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--minutes="):
			minutes = clampf(a.get_slice("=", 1).to_float(), 1.0, 240.0)
	DirAccess.make_dir_recursive_absolute(PLACE + "/world")
	for place: String in [PLACE, PLACE + "/world"]:
		for name in DirAccess.get_files_at(place):
			DirAccess.remove_absolute(place.path_join(name))
	World.folder = PLACE + "/world"
	Menu.first = false
	SurfLog.to = PLACE + "/log.txt"
	SurfLog.pictures = PLACE


func _init(main: Node) -> void:
	_main = main


func _process(delta: float) -> void:
	_over += delta
	_frames += 1
	_slow = maxf(_slow, delta if _over > 20.0 else 0.0)
	var world: World = _main.world
	if not world.web.is_there():
		_finish("there is no browser in this copy")
		return
	if world.brain.state == "waking" and _over < 1200.0: # the real one should think
		minutes += delta / 60.0
		return
	var left := false
	for m: CatMind in world.minds():
		m.feelings.now.energy = maxf(m.feelings.now.energy, 0.3)
		var is_there := m.doing in ["tap_go", "tap_up", "tap", "tap_down"]
		if is_there:
			_since[m.whose] = 0.0
			if m._desk and _now.has(m.whose):
				_now[m.whose].desk = m._desk
			left = true
			continue
		if _now.has(m.whose):
			_came_back(m, _now[m.whose])
			_now.erase(m.whose)
		if _next >= subjects.size() or not world.web.has_room(m.whose):
			continue
		left = true
		_since[m.whose] = _since.get(m.whose, 0.0) + delta
		if m.is_free_for_you() or _since[m.whose] > PATIENT:
			if not m.job.is_empty():
				Deeds.drop_job(m)
			_now[m.whose] = {"of": subjects[_next].strip_edges(), "at": _over, "desk": null}
			_next += 1
			m.go_surfing(_now[m.whose].of)
	if not left and _next >= subjects.size() or _over > minutes * 60.0:
		for m: CatMind in world.minds():
			if _now.has(m.whose):
				_came_back(m, _now[m.whose])
		_finish("everything was looked at" if not left else "the time was up")


func _came_back(m: CatMind, one: Dictionary) -> void:
	var s: Surfing = one.desk
	var e := m.errand
	var came := {}
	if e.of != "" and (one.of == "" or e.of.to_lower() == one.of.to_lower()):
		came = e.came
	else:
		for p: Dictionary in e.past:
			if came.is_empty() and p.of.to_lower() == one.of.to_lower():
				came = p.came
	_report.append("%s, %s: %d s, %d pages: %s\n    came of it: %s\n    can be made now: %s | liked most: %s | wants to know: %s" % [m.whose,
			one.of if one.of != "" else "(what it felt like)", roundi(_over - one.at), s.pages if s else 0, " > ".join(PackedStringArray(s.path)) if s else "never got there",
			came, Cards.can_make(one.of) if one.of != "" else e.got, s.best.get("title", "nothing") if s else "", m.curious.asks_for])


func _finish(why: String) -> void:
	set_process(false)
	var world: World = _main.world
	var file := FileAccess.open(PLACE + "/report.txt", FileAccess.WRITE)
	if file:
		file.store_line("Version %s. %s after %.1f minutes. Model: %s (asked %d, answered %d). %.0f pictures a second, the longest took %.2f s." % [
				_main.updates.mine.number, why, _over / 60.0, world.brain.how_it_is(), world.brain.asked, world.brain.answered, _frames / maxf(_over, 1.0), _slow])
		for line: String in _report:
			file.store_line("\n" + line)
		file.close()
	SurfLog.say("test", "END", why)
	world.mind = null # nothing of this is kept
	get_tree().quit()
