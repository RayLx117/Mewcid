class_name Phrases
extends RefCounted
## More ways to say the same. What they say in the code has two or three ways each; data/phrases.txt gives each of those many more, in
## each one's own voice, so that nobody hears the same "okay." all evening. A line is found by its first way; {x} stands for a word in it.

const FILE := "res://data/phrases.txt"

static var _known := {}            # first way -> {"cat": [], "raccoon": []}
static var _forms: Array = []      # [RegEx, {"cat", "raccoon"}]: those with a word in them


static func blocks() -> Array:
	var out: Array = []
	var one := {}
	for line in FileAccess.get_file_as_string(FILE).split("\n", false):
		line = line.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("["):
			one = {"keys": Array(line.trim_prefix("[").trim_suffix("]").split(" || ")), "cat": [], "raccoon": []}
			out.append(one)
		elif line.begins_with("= "):
			one.cat.append_array(Array(line.substr(2).split("|")))
		elif line.begins_with("~ "):
			one.raccoon.append_array(Array(line.substr(2).split("|")))
		elif line.begins_with("* "):
			one.cat.append_array(Array(line.substr(2).split("|")))
			one.raccoon.append_array(Array(line.substr(2).split("|")))
	return out


static func _open() -> void:
	for one: Dictionary in blocks():
		for key: String in one.keys:
			if not key.contains("{"):
				_known[key] = one
				continue
			var form := "^"
			for part in RegEx.create_from_string("\\{[xy]\\}|[^{]+").search_all(key):
				var bit := part.get_string()
				form += "(?<%s>[^.?!]{1,40})" % bit[1] if bit.begins_with("{") else RegEx.create_from_string("([.?!+*()|\\[\\]\\\\^$])").sub(bit, "\\$1", true)
			_forms.append([RegEx.create_from_string(form + "$"), one])


## All ways to say it: those it came with ("|" between them), and the others.
static func of(text: String, whose: String) -> PackedStringArray:
	if _known.is_empty():
		_open()
	var out := text.split("|")
	var first := out[0]
	if _known.has(first):
		out.append_array(PackedStringArray(_known[first][whose]))
		return out
	for form: Array in _forms:
		var hit: RegExMatch = form[0].search(first)
		if hit:
			for way: String in form[1][whose]:
				for slot: String in hit.names:
					way = way.replace("{%s}" % slot, hit.get_string(slot))
				if way.length() <= 84:
					out.append(way)
			return out
	return out
