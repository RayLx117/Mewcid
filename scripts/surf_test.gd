class_name SurfTest
extends Node
## Mewcid.exe -- --surf-test
## A world of its own, in which both of them do nothing but surf, one visit after the other, until the game is closed (or for
## --minutes=20). It is only for whoever works on the browser. It takes in new versions like any other game and then goes on.
## In user://surf_test:
##   todo.txt     write subjects in here while it runs, one in a line. They take the next one from it, and when nothing is in it,
##                they look for whatever they feel like. (--surf-test="kite|skipping stones" fills it at the start)
##   report.txt   what came of every visit
##   summary.txt  how it goes, in numbers
##   log.txt      every page, click and reason, and a picture of every page beside it

const PLACE := "user://surf_test"
const PATIENT := 25.0             # then it drops what it has in its paws

static var minutes := 0.0

var _main: Node
var _now := {}                    # who -> {"of", "at", "desk"}
var _since := {}                  # who -> how long it hasn't been at the keys
var _over := 0.0
var _slow := 0.0
var _frames := 0
var _nobody := 0.0                # seconds in which none of them was on the web
var _visits := 0
var _pages := 0
var _empty := 0                   # visits without a single page
var _asked_for := 0               # subjects from the list, and how many of them ended in something
var _got := 0
var _tell := 5.0


static func is_wanted() -> bool:
	return Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--surf-test"))


## Has to be there before the world is.
static func prepare() -> void:
	var all := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(PLACE + "/world")
	if not all.has("--fresh"): # that is the same run, with a new version
		for place: String in [PLACE, PLACE + "/world"]:
			for name in DirAccess.get_files_at(place):
				if name != "todo.txt":
					DirAccess.remove_absolute(place.path_join(name))
	for a in all:
		if a.begins_with("--minutes="):
			minutes = clampf(a.get_slice("=", 1).to_float(), 0.0, 6000.0)
		elif a.begins_with("--surf-test="):
			var file := FileAccess.open(PLACE + "/todo.txt", FileAccess.WRITE)
			if file:
				file.store_string("\n".join(a.trim_prefix("--surf-test=").split("|")))
	World.folder = PLACE + "/world"
	Menu.first = false
	SurfLog.to = PLACE + "/log.txt"
	SurfLog.pictures = PLACE


func _init(main: Node) -> void:
	_main = main


func _ready() -> void:
	_write("report.txt", "\n=== Version %s, %s" % [_main.updates.mine.number, Time.get_datetime_string_from_system()], true)


func _process(delta: float) -> void:
	_over += delta
	_frames += 1
	_slow = maxf(_slow, delta if _over > 20.0 else 0.0)
	_tell -= delta
	if _tell <= 0.0:
		_tell = 10.0
		_sum_up()
	var world: World = _main.world
	if not world.web.is_there():
		_finish("there is no browser in this copy")
		return
	if world.brain.state == "waking" and _over < 1200.0: # the real one should think
		return
	var anyone := false
	for m: CatMind in world.minds():
		m.feelings.now.energy = maxf(m.feelings.now.energy, 0.3)
		if m.doing in ["tap_go", "tap_up", "tap", "tap_down"]:
			_since[m.whose] = 0.0
			if m._desk and _now.has(m.whose):
				_now[m.whose].desk = m._desk
			anyone = anyone or m.doing == "tap"
			continue
		if _now.has(m.whose):
			_came_back(m, _now[m.whose])
			_now.erase(m.whose)
		if not world.web.has_room(m.whose):
			continue
		_since[m.whose] = _since.get(m.whose, 0.0) + delta
		if m.is_free_for_you() or _since[m.whose] > PATIENT:
			if not m.job.is_empty():
				Deeds.drop_job(m)
			var of := _next_one()
			_now[m.whose] = {"of": of, "at": _over, "desk": null}
			m.go_surfing(of)
	_nobody += delta * float(not anyone)
	if minutes > 0.0 and _over > minutes * 60.0:
		for m: CatMind in world.minds():
			if _now.has(m.whose):
				_came_back(m, _now[m.whose])
		_finish("the time was up")


## The next line of the list, or "" for whatever it feels like.
static func _next_one() -> String:
	var path := PLACE + "/todo.txt"
	if not FileAccess.file_exists(path):
		return ""
	var rows := Array(FileAccess.get_file_as_string(path).trim_prefix("\ufeff").split("\n")).map(func(s: String) -> String: return s.strip_edges()).filter(func(s: String) -> bool: return s != "")
	if rows.is_empty():
		return ""
	var one: String = rows.pop_front()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string("\n".join(PackedStringArray(rows)))
	return one.left(60)


func _came_back(m: CatMind, one: Dictionary) -> void:
	var s: Surfing = one.desk
	var e := m.errand
	var came := {}
	var got := ""
	if e.of != "" and (one.of == "" or e.of.to_lower() == one.of.to_lower()):
		came = e.came
		got = e.got
	else:
		for p: Dictionary in e.past:
			if came.is_empty() and p.of.to_lower() == one.of.to_lower():
				came = p.came
				got = p.got
	_visits += 1
	_pages += s.pages if s else 0
	_empty += int(s == null or s.pages == 0)
	if one.of != "":
		_asked_for += 1
		_got += int(came.get("know", "") != "")
	_write("report.txt", "\n%s %s, %s: %d s, %d pages: %s\n    came of it: %s\n    can be made now: \"%s\" | liked most: %s | wants to know: %s" % [Time.get_time_string_from_system(), m.whose,
			one.of if one.of != "" else "(what it felt like)", roundi(_over - one.at), s.pages if s else 0, " > ".join(PackedStringArray(s.path)) if s else "never got there",
			came, got, s.best.get("title", "nothing") if s else "", m.curious.asks_for], true)


func _sum_up() -> void:
	var brain: Brain = _main.world.brain
	var c := SurfLog.counts
	_write("summary.txt", "Version %s, running %.1f minutes, %.0f pictures a second, the longest took %.2f s.
Thinking model: %s. Asked %d times, %d answers fit.
%d visits, %d pages, %d visits without any page. Nobody was on the web for %.0f s of it.
Subjects from the list: %d, and it found out what it is for %d of them.
Pages weighed: %d, worth it: %d. Clicks and other choices: %d. Clicks that did nothing: %d. Pages that didn't come: %d. Stuck for 30 s: %d.
" % [_main.updates.mine.number, _over / 60.0, _frames / maxf(_over, 1.0), _slow, brain.how_it_is(), brain.asked, brain.answered, _visits, _pages, _empty, _nobody, _asked_for, _got,
			c.get("WEIGH", 0), c.get("worth", 0), c.get("DO", 0), c.get("MISS", 0), c.get("LOST", 0), c.get("STUCK", 0)])


static func _write(name: String, words: String, more := false) -> void:
	var path := PLACE.path_join(name)
	var file := FileAccess.open(path, FileAccess.READ_WRITE) if more and FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	if more:
		file.seek_end()
	file.store_line(words)


func _finish(why: String) -> void:
	set_process(false)
	_sum_up()
	_write("report.txt", "\n=== The end: " + why, true)
	_main.world.mind = null # nothing of this is kept
	get_tree().quit()
