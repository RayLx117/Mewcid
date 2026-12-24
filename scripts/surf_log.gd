class_name SurfLog
extends RefCounted
## What the animals did on the web, line by line, for whoever looks after the game: where they were, what they could have
## clicked, what they took and why, what came of it, and how long everything took. It's a plain file next to the settings, it never
## leaves this computer, and what you look at yourself isn't in it.

const FILE := "user://surf_log.txt"
const LONG := 1500000             # then the old half goes into a second file

## A test run keeps its own, with a picture of every page.
static var to := FILE
static var pictures := ""
static var on := DisplayServer.get_name() != "headless"
static var lines := PackedStringArray()   # the last few, for checks
static var counts := {}                   # how often each of them happened

static var _file: FileAccess
static var _shot := 0


## what: one of BEGIN, PAGE, READ, DO, BACK, WEIGH, LOST, STEP, GOT, END. The rest is for people.
static func say(who: String, what: String, words: String) -> void:
	var line := "%s %-7s %-5s %s" % [Time.get_time_string_from_system(), who, what, words.replace("\n", " / ").left(1400)]
	lines.append(line)
	counts[what] = counts.get(what, 0) + 1
	if what == "WEIGH" and words.to_float() > 0.3:
		counts.worth = counts.get("worth", 0) + 1
	if lines.size() > 400:
		lines = lines.slice(200)
	if not on:
		return
	if _file == null or _file.get_path() != to:
		_file = FileAccess.open(to, FileAccess.READ_WRITE) if FileAccess.file_exists(to) else FileAccess.open(to, FileAccess.WRITE)
		if _file == null:
			on = false
			return
		_file.seek_end()
	if _file.get_length() > LONG:
		_file = null
		DirAccess.rename_absolute(to, to.get_basename() + "_before.txt")
		say(who, what, words)
		return
	_file.store_line(line)
	_file.flush()


## The page as it looks right now. Returns the name of the picture, or "".
static func shoot(who: String, web: Web) -> String:
	if pictures == "" or web.picture() == null:
		return ""
	var image := web.picture().get_image()
	if image == null or image.is_empty():
		return ""
	_shot = _shot % 400 + 1 # the oldest ones make room
	var name := "%03d_%s.jpg" % [_shot, who]
	image.convert(Image.FORMAT_RGB8)
	image.resize(960, 960 * image.get_height() / image.get_width())
	return name if image.save_jpg(pictures.path_join(name), 0.7) == OK else ""
