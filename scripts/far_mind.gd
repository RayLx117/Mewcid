class_name FarMind
extends Node
## The clever one for talking. When you linked an AI for the creator (creator.gd), the hard questions in a talk can go there,
## too: who the animal is, what is around it, what you said and everything it could do about it. Back comes what it says and
## what it does, as one line of JSON (data/talk_guide.md). The game still looks at every deed before it happens.
##
## With Claude Code one quiet session stays open while you talk, so an answer takes a few seconds, not a start of the
## program. It has no tools, sees no files and keeps nothing. With a key it's one request at a time.

const GUIDE := "res://data/talk_guide.md"
const PATIENCE := 20.0
const TURNS := 24               # then a fresh one, so it stays quick
const IDLE := 420.0             # seconds without a word until it's closed
const MOST_A_DAY := 300
const WHEN := ["Off", "Hard ones", "Always"]

## Automatic checks answer for it: func(asked) -> Dictionary.
static var pretend: Callable
static var unseen := false      # also without a window, to check the way there

var when := 1                   # one of WHEN
var last_took := 0.0
var asked := 0
var answered := 0
var note := ""

var _creator: Creator
var _pipe: FileAccess
var _errors: FileAccess
var _pid := 0
var _turns := 0
var _quiet := 0.0
var _heard := PackedByteArray()
var _now := {}                  # {"done", "since", "asked"}
var _until := 0.0
var _today := {"day": "", "n": 0}
var _http := HTTPRequest.new()


func setup(creator: Creator) -> void:
	_creator = creator


func _ready() -> void:
	name = "FarMind"
	add_child(_http)
	_http.timeout = PATIENCE
	_http.request_completed.connect(_api_said)


func _exit_tree() -> void:
	close()


## Is there one, and is it allowed to help?
func is_there() -> bool:
	if when == 0:
		return false
	if pretend.is_valid():
		return true
	return _creator != null and _creator.settings.way != "" and _creator.is_linked() and (_creator.settings.way == "key" or _creator.signed != "no") and Time.get_unix_time_from_system() > _until and (unseen or DisplayServer.get_name() != "headless") and _left() > 0


func _left() -> int:
	return MOST_A_DAY - (_today.n if _today.day == Time.get_date_string_from_system() else 0)


func is_busy() -> bool:
	return not _now.is_empty()


static func guide() -> String:
	return FileAccess.get_file_as_string(GUIDE)


## done gets a Dictionary, empty if nothing came of it.
func ask(question: String, done: Callable) -> void:
	if pretend.is_valid():
		done.call(pretend.call(question))
		return
	if not is_there() or is_busy():
		done.call({})
		return
	var day := Time.get_date_string_from_system()
	if _today.day != day:
		_today = {"day": day, "n": 0}
	_today.n += 1
	asked += 1
	_now = {"done": done, "since": Time.get_ticks_msec()}
	if _creator.settings.way == "key":
		_ask_api(question)
	elif not send(question):
		_over({}, "Claude Code didn't start")


# --- Claude Code, kept open ------------------------------------------------------------------------

func words(folder: String) -> PackedStringArray:
	return ["-p", "--input-format=stream-json", "--output-format=stream-json", "--verbose", "--model=opus", "--effort=low", "--tools=", "--strict-mcp-config", "--setting-sources=", "--no-session-persistence", "--system-prompt-file=" + folder.path_join("talk.md")]


func send(question: String) -> bool:
	if _pid != 0 and (_turns >= TURNS or not OS.is_process_running(_pid)):
		close()
	if _pid == 0:
		var folder := _creator._all.folder
		DirAccess.make_dir_recursive_absolute(folder)
		var file := FileAccess.open(folder.path_join("talk.md"), FileAccess.WRITE)
		if file == null:
			return false
		file.store_string(guide())
		file.close()
		var opened := OS.execute_with_pipe(_creator._exe, words(folder), false)
		if opened.is_empty():
			return false
		_pipe = opened.stdio
		_errors = opened.stderr
		_pid = opened.pid
		_turns = 0
		_heard.clear()
	_turns += 1
	_quiet = 0.0
	_pipe.store_buffer((JSON.stringify({"type": "user", "message": {"role": "user", "content": question}}) + "\n").to_utf8_buffer())
	_pipe.flush()
	return true


func close() -> void:
	if _pipe:
		_pipe.close()
	if _errors:
		_errors.close()
	_pipe = null
	_errors = null
	if _pid != 0 and OS.is_process_running(_pid):
		OS.kill(_pid)
	_pid = 0


func _process(delta: float) -> void:
	if _pid != 0:
		_listen()
		_quiet += delta
		if _now.is_empty() and _quiet > IDLE:
			close()
	if not _now.is_empty() and Time.get_ticks_msec() - _now.since > PATIENCE * 1000.0:
		close()
		_over({}, "it took too long")


func _listen() -> void:
	if _errors:
		_errors.get_buffer(4096) # nobody reads that, but it mustn't fill up
	for i in 16:
		var some := _pipe.get_buffer(8192)
		if some.is_empty():
			break
		_heard.append_array(some)
	var end := _heard.find(10)
	while end >= 0:
		var line := _heard.slice(0, end).get_string_from_utf8()
		_heard = _heard.slice(end + 1)
		end = _heard.find(10)
		if line.contains("\"result\""):
			_said(Services.parse(line))
	if not _now.is_empty() and not OS.is_process_running(_pid):
		close()
		_over({}, "Claude Code went away. Is it signed in?")


func _said(line: Variant) -> void:
	if not line is Dictionary or line.get("type") != "result":
		return
	if line.get("is_error") == true:
		var why: Array = Creator._why(str(line.get("result", "")))
		_until = Time.get_unix_time_from_system() + why[1]
		close()
		_over({}, why[0])
		return
	_over(read(str(line.get("result", ""))))


## The JSON in what it wrote, or {}.
static func read(text: String) -> Dictionary:
	var from := text.find("{")
	var to := text.rfind("}")
	var got: Variant = JSON.parse_string(text.substr(from, to - from + 1)) if from >= 0 and to > from else null
	return got if got is Dictionary else {}


func _over(answer: Dictionary, why := "") -> void:
	if _now.is_empty():
		return
	var done: Callable = _now.done
	last_took = (Time.get_ticks_msec() - _now.since) * 0.001
	_now = {}
	note = why
	answered += int(not answer.is_empty())
	if done.is_valid():
		done.call(answer)


# --- With a key --------------------------------------------------------------------------------------

func _ask_api(question: String) -> void:
	var key := FileAccess.get_file_as_string(Creator.KEY).strip_edges()
	var body := {"model": Creator.MODEL, "max_tokens": 1500, "output_config": {"effort": "low"}, "fallbacks": "default",
		"system": [{"type": "text", "text": guide(), "cache_control": {"type": "ephemeral"}}], "messages": [{"role": "user", "content": question}]}
	if _http.request(Creator.API, ["content-type: application/json", "x-api-key: " + key, "anthropic-version: 2026-10-21", "anthropic-beta: server-side-fallback-2026-07-01"], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		_over({}, "the Claude API can't be reached")


func _api_said(went: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var said: Variant = JSON.parse_string(body.get_string_from_utf8())
	if went != HTTPRequest.RESULT_SUCCESS or code != 200 or not said is Dictionary:
		_until = Time.get_unix_time_from_system() + (3600.0 if code in [400, 401, 403] else 120.0)
		_over({}, "the Claude API didn't answer (%d)" % code)
		return
	var text := ""
	if said.get("stop_reason") == "end_turn" and said.get("content") is Array:
		for block: Variant in said.content:
			if block is Dictionary and block.get("type") == "text":
				text += str(block.get("text", ""))
	_over(read(text))


## In words, for the menu.
func how_it_is() -> String:
	if when == 0:
		return "They only think with what is on this computer"
	if _creator == null or not _creator.is_linked():
		return "Nobody is linked yet"
	if note != "":
		return note
	return "What you type to them goes to your linked Claude" + (", last answer after %.1f s" % last_took if last_took > 0.0 else "")
