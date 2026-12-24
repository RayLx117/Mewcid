class_name SurfTest
extends Node
## Mewcid.exe -- --surf-test
## A world of its own, in which both of them do nothing but surf, one visit after the other, until the game is closed (or for
## --minutes=20). It is only for whoever works on the browser. It takes in new versions like any other game and then goes on.
## In user://surf_test:
##   todo.txt     write subjects in here while it runs, one in a line. They take the next one from it, and when nothing is in it,
##                they look for whatever they feel like. (--surf-test="kite|skipping stones" fills it at the start)
##                "build: colosseum" is for the raccoon: he finds out how it is built. What he understood stands in the report, and
##                what he would put up from that is drawn into built_colosseum.jpg
##   talk.txt     write what you say to them in here, one in a line, "cat: hello" or "raccoon: hello"
##   talked.txt   what they answered, how long it took and where the words came from
##   report.txt   what came of every visit
##   summary.txt  how it goes, in numbers
##   log.txt      every page, click and reason, and a picture of every page beside it

const PLACE := "user://surf_test"
const PATIENT := 25.0             # then it drops what it has in its paws
const LISTENS := 26.0             # longer than that nobody waits for an answer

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
var _said := {}                   # what was said last: "to", "at", "from", "asked", "quiet"


static func is_wanted() -> bool:
	return Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--surf-test"))


## Has to be there before the world is.
static func prepare() -> void:
	var all := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(PLACE + "/world")
	if not all.has("--fresh"): # that is the same run, with a new version
		for place: String in [PLACE, PLACE + "/world"]:
			for name in DirAccess.get_files_at(place):
				if not name in ["todo.txt", "talk.txt"]:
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
	_talk(delta)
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
			var of := _next_one(m.whose == "raccoon")
			var to_build := of.trim_prefix("build:").strip_edges() if of.begins_with("build:") else ""
			if to_build != "":
				of = Drafting.question(to_build)
			_now[m.whose] = {"of": of, "at": _over, "desk": null, "build": to_build}
			m.go_surfing(of)
	_nobody += delta * float(not anyone)
	if minutes > 0.0 and _over > minutes * 60.0:
		for m: CatMind in world.minds():
			if _now.has(m.whose):
				_came_back(m, _now[m.whose])
		_finish("the time was up")


## The next line of the list, or "" for whatever it feels like.
static func _next_one(can_build := false) -> String:
	return _line_of("todo.txt", func(row: String) -> bool: return can_build or not row.begins_with("build:")).left(60)


## Takes the first line that is fine out of a file. "" if there is none.
static func _line_of(name: String, is_fine: Callable) -> String:
	var path := PLACE.path_join(name)
	if not FileAccess.file_exists(path):
		return ""
	var rows := Array(FileAccess.get_file_as_string(path).trim_prefix("\ufeff").split("\n")).map(func(s: String) -> String: return s.strip_edges()).filter(func(s: String) -> bool: return s != "")
	var at := -1
	for i in rows.size():
		if at < 0 and is_fine.call(rows[i]):
			at = i
	if at < 0:
		return ""
	var one: String = rows.pop_at(at)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string("\n".join(PackedStringArray(rows)))
	return one


## Says the next line of talk.txt to the one it is for, and writes down what comes back.
func _talk(delta: float) -> void:
	var world: World = _main.world
	if not _said.is_empty():
		var m: CatMind = _said.to
		var lines: Array = m.talking.lines
		_said.quiet += delta
		if lines.size() != _said.seen:
			_said.seen = lines.size()
			_said.quiet = 0.0
			if _said.took < 0.0 and lines[-1][0] != "you":
				_said.took = _over - _said.at
		if (_said.took < 0.0 or _said.quiet < 5.0) and _over - _said.at < LISTENS:
			return
		var words := PackedStringArray()
		for i in range(lines.size() - 1, -1, -1):
			if lines[i][0] == "you":
				break
			words.insert(0, str(lines[i][1]))
		_write("talked.txt", "you: %s\n%s: %s   (%s%s)" % [_said.words, m.whose, " // ".join(words) if not words.is_empty() else "NOTHING", "%.1f s" % _said.took if _said.took >= 0.0 else "no answer",
				", asked the web in %.1f s" % world.ask_web.last_took if world.ask_web.asked > _said.asked else ""], true)
		_said = {}
		return
	var line := _line_of("talk.txt", func(_row: String) -> bool: return true)
	if line == "":
		return
	var who: CatMind = world.friend if line.to_lower().begins_with("raccoon:") else world.mind
	var words := line.substr(line.find(":") + 1).strip_edges() if line.to_lower().begins_with("raccoon:") or line.to_lower().begins_with("cat:") else line
	who.talking.hear(words)
	_said = {"to": who, "words": words, "at": _over, "seen": who.talking.lines.size(), "asked": world.ask_web.asked, "quiet": 0.0, "took": -1.0}


## What he understood of a building, and what would come out of it, as a picture. It stands far outside for that long.
func _show_building(name: String) -> void:
	var draft: Drafting = _main.world.friend.architect.draft
	var s := draft.known(name)
	if s.is_empty():
		_write("report.txt", "    building \"%s\": he found nothing about how it is built" % name, true)
		return
	_write("report.txt", "    building \"%s\": %s understood %d parts: %s" % [name, "from a picture," if s.get("seen", false) else "from words,", s.parts.size(), ", ".join(PackedStringArray(s.saw))], true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	var manner := Manner.born(rng)
	s = Raised.finished(s, manner)
	var size := Vector2(Raised.tiles(s)) * Halls.TILE
	var at := Vector2(-900.0, -900.0)
	var plan := {"kind": "raised", "area": [at.x - size.x * 0.5, at.y - size.y * 0.5, size.x, size.y], "seed": 7, "manner": manner, "openings": [[at.x, at.y + size.y * 0.5], [at.x, at.y - size.y * 0.5]], "quirks": [],
			"study": s, "faces": 1}
	var shown := Buildings.Shown.new(_main.world.buildings, {"id": -1, "plan": plan, "phase": "done", "step": 0, "name": name})
	_main.world.buildings.add_child(shown)
	shown.stand()
	var view := SubViewport.new()
	view.size = Vector2i(1280, 800)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.world_3d = _main.world.get_world_3d()
	add_child(view)
	var eye := Camera3D.new()
	view.add_child(eye)
	var high := Blueprint.height_of(plan)
	var far := maxf(maxf(size.x, size.y), high * 1.25)
	eye.look_at_from_position(Vector3(at.x + far * 0.62, high * 0.55 + 3.0, at.y + far), Vector3(at.x, high * 0.42, at.y))
	eye.far = far * 6.0
	for i in 8:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.save_jpg(PLACE.path_join("built_%s.jpg" % Gate.plain(name).to_lower().replace(" ", "_").left(30)), 0.85)
	view.queue_free()
	shown.leave()
	shown.queue_free()


## What would be built of it now, seen from its side, and beside it the picture it was made after, if there was one.
func _show_thing(name: String, photo: Image) -> void:
	var recipe := Cards.recipe(name)
	var d := Design.from_recipe(recipe)
	var tints := Design.colors_of(recipe)
	if d.problem != "" or tints.is_empty():
		return
	var dot := maxi(360 / maxi(d.size.y, 1), 2)
	var out := Image.create(maxi(d.size.x * dot + 40, 200) + 420, 400, false, Image.FORMAT_RGB8)
	out.fill(Color("f4f0ff"))
	var front := {}
	for c: Vector3i in d.cells:
		var p := Vector2i(d.size.x - 1 - (c.x - d.low.x), c.y - d.low.y)
		if not front.has(p) or c.z < front[p].z:
			front[p] = c
	for p: Vector2i in front:
		var behind := clampf((front[p].z - d.low.z) / float(maxi(d.size.z, 1)), 0.0, 1.0)
		out.fill_rect(Rect2i(20 + p.x * dot, 380 - (p.y + 1) * dot, dot, dot), tints[d.cells[front[p]]].darkened(behind * 0.35))
	if photo:
		var small := photo.duplicate() as Image
		small.convert(Image.FORMAT_RGB8)
		var by := minf(380.0 / small.get_width(), 360.0 / small.get_height())
		small.resize(maxi(int(small.get_width() * by), 1), maxi(int(small.get_height() * by), 1))
		out.blit_rect(small, Rect2i(Vector2i.ZERO, small.get_size()), Vector2i(out.get_width() - 400, 20))
	out.save_jpg(PLACE.path_join("thing_%s.jpg" % Gate.plain(name).to_lower().replace(" ", "_").left(30)), 0.9)


func _came_back(m: CatMind, one: Dictionary) -> void:
	var s: Surfing = one.desk
	var e := m.errand
	var came := {}
	var got := ""
	var of: String = one.build if one.get("build", "") != "" else one.of
	if e.of != "" and (of == "" or e.of.to_lower() == of.to_lower()):
		came = e.came
		got = e.got
	else:
		for p: Dictionary in e.past:
			if came.is_empty() and p.of.to_lower() == of.to_lower():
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
	if one.get("build", "") != "":
		_show_building(one.build)
	elif got != "" and Cards.can_make(got):
		_show_thing(got, Sculptor.made_after.get(got))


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
