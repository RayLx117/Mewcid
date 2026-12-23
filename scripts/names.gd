class_name Names
extends RefCounted
## First names many people have, so that "i'm alex" is somebody saying who they are, and "i'm tired" isn't.

const FILE := "res://data/first_names.txt"

static var _all := {}


static func is_one(word: String) -> bool:
	if _all.is_empty():
		for line in FileAccess.get_file_as_string(FILE).split("\n", false):
			for name in line.split(" ", false):
				_all[name] = true
	return _all.has(word.to_lower())
