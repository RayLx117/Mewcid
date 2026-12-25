class_name Page
extends RefCounted
## What an animal sees of the web page in front of it. web/eyes.js sends it; a page could try to
## send something else, so only what looks right is taken.

var address := ""
var title := ""
var about := ""
var size := Vector2(Web.SIZE)
var own := Vector2.ZERO            # the same in the page's own dots
var down := 0.0            # how far it has scrolled
var tall := float(Web.SIZE.y)
var secret := false        # there is a password or a card number to fill in here
var writing := false       # the cursor is in a field
var things: Array[Dictionary] = []     # {"kind": link|button|field|canvas, "words", "at": Rect2, "to", "ad"}
var pictures: Array[Dictionary] = []   # {"words", "at", "to"}
var text: Array[Dictionary] = []       # {"words", "at", "big"}
var tiles: Array[Dictionary] = []      # {"letter", "how": -1 empty, 0 not in it, 1 elsewhere, 2 right, "at": Vector2}

var grid := {}             # a square of numbers: {"n", "at": middle of the first field, "step": Vector2, "cells": digits, "." for an empty one}
var fours: Array[Dictionary] = []      # words of which four each belong together: {"words", "at": Vector2, "on"}

var place: Array = []                  # [latitude, longitude], if it's about a place on Earth
var feeds: Array[String] = []          # where it tells what's new
var answer := ""          # what a search engine itself had to say about what was asked
var film := {}             # the biggest video on it: {"at", "runs", "rests" somebody has to press play, "over", "left" seconds, "quiet",
							# "ad" something paid for runs in front of it, "skip", "play", "words" the buttons for that, or an empty box, "says" what is spoken}
var tables := []           # lists of numbers: {"of", "rows": [[name, number as written]]}
var numbers: Array[Dictionary] = []    # {"label", "value"}: numbers that stand for something, see threads.gd
var files: Array[Dictionary] = []      # {"kind": shape|sound, "to", "words"}
var code: Array[String] = []           # text that is laid out letter by letter


## The page in a message from the browser, or null if it isn't one.
static var _by := Vector2.ONE     # dots of the screen for one of the page being read


static func from_message(message: String) -> Page:
	if message.length() > 400000 or not message.begins_with("{\"eyes\":1"):
		return null
	var d: Variant = JSON.parse_string(message)
	if not d is Dictionary or not d.get("size") is Array or d.size.size() != 2:
		return null
	var p := Page.new()
	p.address = _words(d.get("address"), 600)
	p.title = _words(d.get("title"), 160)
	p.about = _words(d.get("about"), 300)
	p.size = Vector2(_number(d.size[0]), _number(d.size[1])).clamp(Vector2(100, 100), Vector2(8000, 8000))
	# If Windows shows everything bigger, a page counts in bigger dots than the screen it's on. From here on there are only those of the screen.
	p.own = p.size
	_by = Vector2(Web.SIZE) / p.size if absf(p.size.x - Web.SIZE.x) > 3.0 else Vector2.ONE
	if _by != Vector2.ONE:
		p.size = Vector2(Web.SIZE)
	p.down = maxf(_number(d.get("down")) * _by.y, 0.0)
	p.tall = maxf(_number(d.get("tall")) * _by.y, p.size.y)
	p.answer = _words(d.get("answer"), 2600)
	p.secret = d.get("secret") == true
	p.writing = d.get("writing") == true
	for t: Dictionary in _list(d, "things", 90):
		if t.get("kind") in ["link", "button", "field", "canvas"]:
			p.things.append({"kind": t.kind, "words": _words(t.get("words"), 90), "at": _box(t.get("at")), "to": _words(t.get("to"), 400), "ad": t.get("ad") == true, "side": t.get("side") == true})
	for t: Dictionary in _list(d, "pictures", 16):
		p.pictures.append({"words": _words(t.get("words"), 140), "at": _box(t.get("at")), "to": _words(t.get("to"), 400)})
	var notes := RegEx.create_from_string("\\[(?:[a-z]|\\d{1,3}|note \\d+|citation needed)\\](?:: ?[\\d–-]+)?")
	for t: Dictionary in _list(d, "text", 24):
		# Without the little numbers of footnotes, and whole sentences only.
		var words := notes.sub(_words(t.get("words"), 1200), "", true)
		if words.length() > 1150:
			words = words.left(maxi(words.rfind(". ") + 1, 600))
		p.text.append({"words": words, "at": _box(t.get("at")), "big": t.get("big") == true})
	var tiles_in: Variant = d.get("tiles")
	if tiles_in is Array:
		for t: Variant in tiles_in.slice(0, 200):
			if t is Array and t.size() == 4 and t[0] is String and t[0].length() <= 1:
				p.tiles.append({"letter": t[0], "how": clampi(int(_number(t[1])), -1, 2), "at": Vector2(_number(t[2]), _number(t[3])) * _by})
	var square: Variant = d.get("grid")
	if square is Dictionary and square.get("n") in [4.0, 6.0, 9.0] and square.get("cells") is String and square.get("at") is Array and square.get("step") is Array and square.at.size() == 2 and square.step.size() == 2:
		var n := int(square.n)
		var fits: bool = square.cells.length() == n * n
		for letter: String in square.cells:
			fits = fits and (letter == "." or (letter >= "1" and letter <= str(n)))
		var step := Vector2(_number(square.step[0]), _number(square.step[1])) * _by
		if fits and step.x > 10.0 and step.y > 10.0:
			p.grid = {"n": n, "at": Vector2(_number(square.at[0]), _number(square.at[1])) * _by, "step": step, "cells": square.cells}
	var words_in: Variant = d.get("fours")
	if words_in is Array and words_in.size() <= 16 and words_in.size() % 4 == 0:
		for t: Variant in words_in:
			if t is Array and t.size() == 4 and t[0] is String:
				p.fours.append({"words": _words(t[0], 26), "at": Vector2(_number(t[1]), _number(t[2])) * _by, "on": t[3] == true})
	var at: Variant = d.get("place")
	if at is Array and at.size() == 2 and at[0] is float and at[1] is float and absf(at[0]) <= 90.0 and absf(at[1]) <= 180.0:
		p.place = at
	if d.get("film") is Dictionary and _box(d.film.get("at")).get_area() > 30000.0:
		p.film = {"at": _box(d.film.at), "runs": d.film.get("runs") == true, "left": clampf(_number(d.film.get("left")), 0.0, 36000.0), "quiet": d.film.get("quiet") == true,
				"rests": d.film.get("rests") == true, "over": d.film.get("over") == true, "ad": d.film.get("ad") == true, "past": clampf(_number(d.film.get("past")), 0.0, 86400.0), "says": _words(d.film.get("says"), 300),
				"skip": _box(d.film.get("skip")), "play": _box(d.film.get("play")), "words": _box(d.film.get("words"))}
	for t: Dictionary in _list(d, "tables", 3):
		var rows := []
		if t.get("rows") is Array:
			for r: Variant in t.rows.slice(0, 12):
				if r is Array and r.size() == 2:
					rows.append([_words(r[0], 60), _words(r[1], 60)])
		p.tables.append({"of": _words(t.get("of"), 60), "rows": rows})
	if d.get("numbers") is Array:
		for n: Variant in d.numbers.slice(0, 24):
			if n is Array and n.size() == 2:
				var label := Threads.label_of(_words(n[0], 60))
				var value := Threads.number_in(_words(n[1], 30))
				if label != "" and is_finite(value):
					p.numbers.append({"label": label, "value": value})
	for t: Dictionary in _list(d, "files", 12):
		if t.get("kind") in ["shape", "sound"] and _words(t.get("to"), 500).begins_with("https://"):
			p.files.append({"kind": t.kind, "to": _words(t.to, 500), "words": _words(t.get("words"), 80)})
	for key: String in ["feeds", "code"]:
		var list: Variant = d.get(key)
		if list is Array:
			for v: Variant in list.slice(0, 4):
				if v is String and (key == "code" or (v.begins_with("https://") and not v.contains("Special:") and not v.containsn("comments"))):
					(p.code if key == "code" else p.feeds).append(v.left(5000 if key == "code" else 400))
	return p


static func _words(v: Variant, most: int) -> String:
	return v.left(most) if v is String else ""


static func _number(v: Variant) -> float:
	return v if v is float and is_finite(v) else 0.0


static func _box(v: Variant) -> Rect2:
	if not v is Array or v.size() != 4:
		return Rect2()
	return Rect2(Vector2(_number(v[0]), _number(v[1])) * _by, Vector2(maxf(_number(v[2]), 0.0), maxf(_number(v[3]), 0.0)) * _by)


static func _list(d: Dictionary, key: String, most: int) -> Array:
	var v: Variant = d.get(key)
	return v.slice(0, most).filter(func(t: Variant) -> bool: return t is Dictionary) if v is Array else []


func host() -> String:
	return host_of(address)


static func host_of(url: String) -> String:
	if not url.contains("://"):
		return ""
	var rest := url.get_slice("://", 1).replace("\\", "/")
	for end: String in ["/", "?", "#"]:
		rest = rest.get_slice(end, 0)
	if rest.contains("@"): # "https://nice.org@bad.org" goes to bad.org
		rest = rest.substr(rest.rfind("@") + 1)
	return rest.get_slice(":", 0).to_lower().trim_prefix("www.")


## Everything on the screen that can be read, in one piece.
func all_text() -> String:
	return "\n".join(PackedStringArray(text.map(func(t: Dictionary) -> String: return t.words)))


func at_the_end() -> bool:
	return down + size.y >= tall - 40.0


## The part of a thing you can really see.
func seen_part(at: Rect2) -> Rect2:
	return at.intersection(Rect2(Vector2.ZERO, size))


## Rows of letters, if this is that kind of puzzle: [[word so far, marks], ...], top to bottom.
func letter_rows() -> Array:
	var rows := {}
	for t in tiles:
		var y := roundi(t.at.y / 12.0)
		var row: Variant = rows.get(y, rows.get(y - 1, rows.get(y + 1)))
		if row == null:
			row = []
			rows[y] = row
		row.append(t)
	var keys := rows.keys()
	keys.sort()
	var out := []
	for y: int in keys:
		var row: Array = rows[y]
		row.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.x < b.at.x)
		if row.size() < 3 or row.size() > 12:
			continue
		var word := ""
		var marks := PackedByteArray()
		for t: Dictionary in row:
			word += t.letter
			marks.append(maxi(t.how, 0))
		out.append([word, marks, row.size(), row.any(func(t: Dictionary) -> bool: return t.how >= 0)])
	return out if out.size() >= 3 else []
