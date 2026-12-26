class_name Updates
extends Node
## New versions of the game come in by themselves. Every few minutes this asks if there is one, fetches it, and when you
## aren't in the middle of something it saves the world, steps aside for a few seconds and starts again as the new version.
## If a new version doesn't get going, the one before comes back and that one is never tried again.
##
## Only the game's own part (Mewcid.pck) changes this way. It comes from the project's own page over https and has to be
## exactly the file that was announced. The folder "update" next to the game is where it's put, and whoever may write there
## (you, or a helper working on this computer) can also leave a version, or a small note with something to do.

signal changed

const FROM := "https://github.com/RayLx117/Mewcid/releases/download/newest/"
const EVERY := 170.0
const ALIVE_AFTER := 8.0       # seconds a version has to last to count as working
const QUIET := 15.0            # seconds without you doing anything
const PATIENCE := 600.0        # after this long it doesn't wait for a quiet moment, only until you aren't using something
const BIGGEST := 400000000
## One harmless question for every place the game asks things, to see which of them answer from here.
const QUESTIONS := {"weather": "52.5,13.4", "sea": "54.0,8.0", "where": "Lisbon", "shaking": "", "sunstorm": "", "station": "", "seen": "Vulpes vulpes", "edits": "",
	"sound": "blackbird", "recording": "rain", "model": "teapot", "model_too": "teapot", "tunes": "the butterfly", "tune": "10"}

## Hears what goes wrong, for whoever looks after the game.
class Ears extends Logger:
	var heard: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, why: String, _editor: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == ErrorType.ERROR_TYPE_WARNING:
			return
		_lock.lock()
		heard.append("%s (%s:%d)" % [why if why != "" else code, file.get_file(), line])
		if heard.size() > 30:
			heard.pop_front()
		_lock.unlock()

	func all() -> Array[String]:
		_lock.lock()
		var out := heard.duplicate()
		_lock.unlock()
		return out


static var ears: Ears

var mine := {"number": 0, "parts": ""}   # this version
var ready_one := {}                       # the one that is waiting in the folder
var bigger := false                       # there is a version that needs more than this
var folder := ""                          # "" if this copy can't change itself
var note := ""
var leaving := false

var _main: Node
var _ask: HTTPRequest
var _next := 6.0
var _coming := {}
var _ran := 0.0
var _quiet := 0.0
var _waited := 0.0
var _tell := 0.0
var _loudest := -80.0
var _tried := {}


func setup(main: Node) -> void:
	_main = main
	name = "Updates"
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/version.json")) if FileAccess.file_exists("res://data/version.json") else null
	if d is Dictionary:
		mine = {"number": int(d.get("number", 0)), "parts": str(d.get("parts", ""))}
	var by_itself := DisplayServer.get_name() != "headless" and not OS.has_feature("editor")
	if mine.number <= 0 or not (by_itself or OS.get_cmdline_user_args().has("--updates")):
		return
	var beside := OS.get_executable_path().get_base_dir().path_join("update")
	if DirAccess.make_dir_recursive_absolute(beside) != OK or not _put(beside.path_join("state.json"), "{}"):
		note = "this folder can't be written to"
		return
	folder = beside
	if ears == null:
		ears = Ears.new()
		OS.add_logger(ears)
	_ask = HTTPRequest.new()
	_ask.use_threads = true
	_ask.timeout = 30.0
	_ask.max_redirects = 6
	_ask.request_completed.connect(_answered)
	add_child(_ask)


func is_on() -> bool:
	return folder != ""


func short() -> String:
	return "version %d" % mine.number if mine.number > 0 else "made by hand"


func how_it_is() -> String:
	if mine.number <= 0:
		return "This copy was put together by hand."
	var out := "Version %d. " % mine.number
	if note != "":
		return out + note[0].to_upper() + note.substr(1) + "."
	if bigger:
		return out + "There is a new one that needs a fresh download."
	if not ready_one.is_empty():
		return out + "Version %d is here and comes in when you take a break." % ready_one.number
	return out + ("A new one is on its way." if not _coming.is_empty() else "There is nothing newer.")


func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseMotion and event.relative.length() < 2.0):
		_quiet = 0.0


func _process(delta: float) -> void:
	if folder == "" or leaving:
		return
	var before := _ran
	_ran += delta
	_quiet += delta
	_loudest = maxf(_loudest, AudioServer.get_bus_peak_volume_left_db(0, 0))
	if before < ALIVE_AFTER and _ran >= ALIVE_AFTER:
		is_alive()
	_tell -= delta
	if _tell <= 0.0:
		_tell = 2.0
		_look_in_the_folder()
		_say_how_it_goes()
	_next -= delta
	if _next <= 0.0:
		_next = EVERY
		if _main.settings.updates > 0.5 and ready_one.is_empty() and _coming.is_empty():
			_ask.timeout = 30.0
			_ask.body_size_limit = 100000
			_ask.download_file = ""
			_ask.request(FROM + "newest.json", ["User-Agent: Mewcid"])
	if not ready_one.is_empty() and _ran > ALIVE_AFTER:
		_waited += delta
		if ready_one.get("now", false) or (_main.settings.updates > 0.5 and _is_free() and (_quiet > QUIET or _waited > PATIENCE)):
			go()


## You aren't using the computer, building, typing, petting, riding or reading the menu, nothing is in the air, and nobody is writing an ability.
func _is_free() -> bool:
	return (not _main.player.seated or _main.watching.on) and not _main.hands.is_busy() and not _main.hands._field.visible and (not _main.panel.visible or _main.panel.front) and not is_instance_valid(_main.panel.mirror) and not _main.world.away and _main.world.creator._pid == 0 \
			and not _main.chat.is_open() and not _main.wheel.is_open() and _main.carrying.loose.is_empty() and _main.hands._pet == null and _main.world.abilities.run_of("you") == null and not _main.player.carried


func is_alive() -> void:
	if folder != "":
		_put(folder.path_join("alive"), str(mine.number))


# --- Is there a new one? -----------------------------------------------------------------------

static func is_sound(d: Variant) -> bool:
	return d is Dictionary and d.get("number") is float and d.number >= 1.0 and d.get("sha256") is String and RegEx.create_from_string("^[0-9a-f]{64}$").search(d.sha256) != null \
			and d.get("size") is float and d.size > 1000.0 and d.size < BIGGEST and d.get("parts") is String


func _is_bad(d: Dictionary) -> bool:
	var bad: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("bad.json"))) if FileAccess.file_exists(folder.path_join("bad.json")) else null
	return bad is Dictionary and bad.get("sha256") == d.sha256


func _answered(went: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var good := went == HTTPRequest.RESULT_SUCCESS and code == 200
	if _coming.is_empty():
		var d: Variant = JSON.parse_string(body.get_string_from_utf8()) if good and body.size() < 5000 else null
		if not is_sound(d) or int(d.number) <= mine.number or _is_bad(d):
			return
		bigger = d.parts != mine.parts
		changed.emit()
		if bigger:
			return
		_coming = d
		_ask.timeout = 900.0
		_ask.body_size_limit = int(d.size) + 1000
		_ask.download_file = folder.path_join("new.part")
		if _ask.request(FROM + "Mewcid-%d.pck" % int(d.number), ["User-Agent: Mewcid"]) != OK:
			_coming = {}
		return
	var d := _coming
	_coming = {}
	_ask.download_file = ""
	var part := folder.path_join("new.part")
	if good and DirAccess.rename_absolute(part, folder.path_join("new.pck")) == OK:
		_put(folder.path_join("new.json"), JSON.stringify(d))
	else:
		DirAccess.remove_absolute(part)
	_look_in_the_folder()
	changed.emit()


## A version that lies there, and notes.
func _look_in_the_folder() -> void:
	var says := folder.path_join("new.json")
	if ready_one.is_empty() and FileAccess.file_exists(says):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(says))
		var file := folder.path_join("new.pck")
		if is_sound(d) and int(d.number) != mine.number and not _is_bad(d) and FileAccess.file_exists(file) and FileAccess.get_sha256(file) == d.sha256:
			ready_one = d
			ready_one.number = int(d.number)
			changed.emit()
		elif FileAccess.get_modified_time(says) < Time.get_unix_time_from_system() - 60: # it isn't still being written
			DirAccess.remove_absolute(says)
			DirAccess.remove_absolute(file)
	var asked := folder.path_join("do.json")
	if FileAccess.file_exists(asked):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(asked))
		DirAccess.remove_absolute(asked)
		if d is Dictionary:
			_do(d)


# --- For whoever looks after it -------------------------------------------------------------------

func _say_how_it_goes() -> void:
	var world: World = _main.world
	var memory := OS.get_memory_info() # what the game itself takes isn't counted in a finished one
	var out := {"number": mine.number, "at": Time.get_datetime_string_from_system(), "running": snappedf(_ran, 0.1), "fps": Engine.get_frames_per_second(), "slowest_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1),
		"pc_memory_mb": roundi(memory.get("physical", 0) / 1048576.0), "pc_free_mb": roundi(memory.get("available", 0) / 1048576.0), "video_mb": roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		"items": world.items.size(), "full": world.strain.is_full, "browser": Web.exists(), "browser_note": "" if Web.exists() else Web.why_not(), "model": world.brain.how_it_is(), "thoughts": {"asked": world.brain.asked, "answered": world.brain.answered, "last": world.brain.last_said}, "note": note, "sound_db": snappedf(_loudest, 0.1), "screen": DisplayServer.get_name(), "errors": ears.all() if ears else [], "who": {}, "sides": {}}
	_loudest = -80.0
	for m in world.minds():
		out.who[m.whose] = {"doing": m.doing, "at": [snappedf(m._here().x, 0.1), snappedf(m._here().y, 0.1)], "pages": m.pages_read, "rescues": m.rescues}
	for w in world.web.pages():
		if w.in_use != "" and w.in_use != "you": # what you look at is nobody's business
			out.sides[w.side] = {"who": w.in_use, "address": w.address()}
	for m in world.minds():
		if m._desk: # what it did there, so it shows where it gets stuck
			out.who[m.whose].surfing = {"now": m._desk._state, "did": m._desk._done.slice(-5), "pages": m._desk.pages, "sees": m._desk.what_it_sees()}
	out.city = world.buildings.list.map(func(b: Dictionary) -> String: # what he has built, and how far along it is
		var plan := Buildings.plan_of(b)
		var r := Blueprint.area_of(plan)
		return "%s \"%s\" %s, %d x %d at %d, %d" % [plan.get("kind", "?"), str(b.name).left(40), b.phase, roundi(r.size.x), roundi(r.size.y), roundi(r.get_center().x), roundi(r.get_center().y)])
	_put(folder.path_join("state.json"), JSON.stringify(out, "  "))


func _do(d: Dictionary) -> void:
	if d.get("look") == true and (not _main.player.seated or _main.watching.on):
		await RenderingServer.frame_post_draw
		_main.get_viewport().get_texture().get_image().save_png(folder.path_join("look.png"))
	if d.get("try") is bool and d.try:
		_try_everything()
	if d.get("surf") is String:
		for m: CatMind in _main.world.minds():
			if m.whose == d.surf and m._can_surf():
				m.go_surfing(str(d.get("to", "")).left(300))
	if d.get("pace") is float:
		_main.settings.pace = clampf(d.pace, 0.25, 12.0)
		_main.apply_settings()
	if d.get("stand") is Array and d.stand.size() == 3 and d.stand.all(func(v: Variant) -> bool: return v is float) and not _main.player.seated:
		_main.player.position = Vector3(clampf(d.stand[0], -200.0, 200.0), 0.0, clampf(d.stand[1], -200.0, 200.0))
		_main.player.rotation.y = deg_to_rad(d.stand[2])


## Asks every place one thing and lets the model think once. What came of it is written into tried.json as it comes in.
func _try_everything() -> void:
	_tried = {"at": Time.get_datetime_string_from_system(), "answers": {}, "thought": "no model awake"}
	var world: World = _main.world
	var began := Time.get_ticks_msec()
	for need: String in QUESTIONS:
		_tried.answers[need] = "waiting"
		world.services.ask(need, QUESTIONS[need], func(found: Dictionary) -> void:
			_tried.answers[need] = {"good": not found.is_empty(), "after_s": snappedf((Time.get_ticks_msec() - began) / 1000.0, 0.1), "trouble": "" if not found.is_empty() else world.services.trouble, "found": JSON.stringify(found).left(300)}
			_put(folder.path_join("tried.json"), JSON.stringify(_tried, "  ")))
	if world.brain.is_there():
		_tried.thought = "waiting"
		var form := {"type": "object", "properties": {"pick": {"type": "string", "enum": ["fox", "teapot", "rain"]}}, "required": ["pick"]}
		world.brain.ask(Brain.who(_main.mind.feelings, "cat", "You sit in front of three pictures."), "Which one do you want to look at: fox, teapot or rain?", form, func(said: Dictionary) -> void:
			_tried.thought = {"said": said, "took_s": snappedf(world.brain.last_took, 0.1)}
			_put(folder.path_join("tried.json"), JSON.stringify(_tried, "  ")))
	_put(folder.path_join("tried.json"), JSON.stringify(_tried, "  "))


# --- Stepping aside -------------------------------------------------------------------------------

func go() -> void:
	leaving = true
	var window := _main.get_window()
	_put(folder.path_join("window.json"), JSON.stringify({"at": [window.position.x, window.position.y], "size": [window.size.x, window.size.y], "mode": window.mode, "caught": Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "front": _main.panel.front, "watching": _main.watching.to_data() if not _main.panel.front else {}}))
	if DisplayServer.get_name() != "headless":
		_main.hands.add_child(_curtain("something new comes in. back in a moment."))
		await get_tree().create_timer(1.6).timeout
	var words := swap_words(OS.get_process_id(), OS.get_executable_path(), folder)
	if words.is_empty() or OS.create_process(words[0], words.slice(1)) <= 0:
		leaving = false
		note = "the new version couldn't be put in place"
		ready_one = {}
		return
	_main.leave()


static func _curtain(says: String) -> Control:
	var l := Label.new()
	l.text = says
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12, 0.8))
	l.add_theme_constant_override("outline_size", 7)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 60)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	return l


## What waits until the game is gone (one that doesn't get to an end is stopped, its world is saved by then), puts the new file in place, starts it, and undoes that if it doesn't get going.
static func swap_words(pid: int, exe: String, where: String) -> PackedStringArray:
	var pack := exe.get_basename() + ".pck"
	var again := PackedStringArray(["--headless"] if DisplayServer.get_name() == "headless" else []) + PackedStringArray(["--"]) + PackedStringArray(Array(OS.get_cmdline_user_args()).filter(func(w: String) -> bool: return w == "--updates" or w.begins_with("--minutes="))) + PackedStringArray(["--surf-test"] if SurfTest.is_wanted() else []) + PackedStringArray(["--fresh"]) # what it was to look up has blanks in it, that is in a file
	if OS.get_name() == "Windows":
		var q := func(s: String) -> String: return "'" + s.replace("/", "\\").replace("'", "''") + "'"
		var line := """
$ErrorActionPreference = 'SilentlyContinue'
$exe = %s; $pack = %s; $in = %s
function Put($from) { foreach ($i in 1..40) { try { Copy-Item -LiteralPath $from -Destination $pack -Force -ErrorAction Stop; return $true } catch { Start-Sleep -Milliseconds 500 } }; return $false }
function Go { Start-Process -FilePath $exe -ArgumentList %s -WorkingDirectory (Split-Path $exe) -PassThru }
Wait-Process -Id %d -Timeout 30
$old = Get-Process -Id %d
if ($old -and $old.Path -eq $exe) { 'stuck' | Out-File (Join-Path $in 'stuck.txt'); Stop-Process -Id $old.Id -Force; Start-Sleep 2; if (Get-Process -Id $old.Id) { exit } }
Start-Sleep 1
Set-Location -LiteralPath $in
Remove-Item alive
Copy-Item -LiteralPath $pack -Destination before.pck -Force
if (-not (Put (Join-Path $in 'new.pck'))) { [void](Put (Join-Path $in 'before.pck')); Move-Item new.json bad.json -Force; [void](Go); exit }
$game = Go
foreach ($i in 1..240) { if ((Test-Path alive) -or $game.HasExited) { break }; Start-Sleep -Milliseconds 500 }
if (Test-Path alive) { Remove-Item new.json, new.pck; exit }
if (-not $game.HasExited) { Stop-Process -Id $game.Id -Force; Start-Sleep 2 }
Move-Item new.json bad.json -Force
Remove-Item new.pck
if (Put (Join-Path $in 'before.pck')) { [void](Go) }
""" % [q.call(exe), q.call(pack), q.call(where), ", ".join(PackedStringArray(Array(again).map(q))), pid, pid]
		return ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command", line]
	if OS.get_name() == "Linux":
		var q := func(s: String) -> String: return "'" + s.replace("'", "'\\''") + "'"
		var line := """
exe=%s; pack=%s; cd %s || exit
go() { "$exe" %s > /dev/null 2>&1 & game=$!; }
old=%d
for i in $(seq 60); do kill -0 $old 2>/dev/null || break; sleep 0.5; done
if [ "$(readlink /proc/$old/exe 2>/dev/null)" = "$(readlink -f "$exe")" ]; then echo stuck > stuck.txt; kill -9 $old; sleep 1; fi
rm -f alive; cp "$pack" before.pck; cp new.pck "$pack"
go
for i in $(seq 240); do [ -e alive ] && break; kill -0 $game 2>/dev/null || break; sleep 0.5; done
if [ -e alive ]; then rm -f new.json new.pck; exit; fi
kill -9 $game 2>/dev/null
mv new.json bad.json; rm -f new.pck; cp before.pck "$pack"; go
""" % [q.call(exe), q.call(pack), q.call(where), " ".join(PackedStringArray(Array(again).map(q))), pid]
		return ["/bin/sh", "-c", "(%s) &" % line]
	return []


## After a change: the window goes back to where it was, and they feel that something is different.
func come_back() -> void:
	if not OS.get_cmdline_user_args().has("--fresh") or folder == "":
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("window.json"))) if FileAccess.file_exists(folder.path_join("window.json")) else null
	if d is Dictionary and DisplayServer.get_name() != "headless":
		var window := _main.get_window()
		if d.get("mode") is float and int(d.mode) == Window.MODE_WINDOWED and d.get("at") is Array and d.get("size") is Array and d.at.size() == 2 and d.size.size() == 2:
			window.size = Vector2i(clampi(int(d.size[0]), 320, 8000), clampi(int(d.size[1]), 240, 8000))
			window.position = Vector2i(int(d.at[0]), int(d.at[1]))
		elif d.get("mode") is float and int(d.mode) in [Window.MODE_MINIMIZED, Window.MODE_MAXIMIZED]:
			window.mode = int(d.mode) as Window.Mode
		if d.get("front") != true: # you were in there already
			Menu.first = false
		if d.get("caught") != true:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_main.watching.from_data(d.get("watching"))
	for m: CatMind in _main.world.minds():
		m.feelings.feel("the world blinked", {"interest": 0.12, "calm": -0.03}, "Everything went dark for a moment. Then it was back. Something is different. I'll find out what.")


static func _put(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true
