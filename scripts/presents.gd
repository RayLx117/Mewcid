class_name Presents
extends Node
## Drop a file on the window, and it's a present: a picture, a 3D model, a sound or some words. It is
## read here, on this computer, and goes nowhere else.

signal unpacked(present: Dictionary)   # {"name", "kind", "got" for ways.gd}

const MOST := 24 * 1024 * 1024
const ENDS := ["png", "jpg", "jpeg", "webp", "svg", "bmp", "glb", "stl", "obj", "ogg", "oga", "mp3", "wav", "txt", "md", "abc", "rle"]


func _ready() -> void:
	get_window().files_dropped.connect(func(files: PackedStringArray) -> void:
		for path in files.slice(0, 3):
			take(path))


func take(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MOST:
		return
	var bytes := file.get_buffer(file.get_length())
	var shop := _printer()
	if shop: # you sit there and want it on paper
		shop.take_file(bytes, path.get_file())
		return
	var name := Gate.plain(path.get_file().get_basename().replace("_", " ").replace("-", " ")).to_lower()
	name = Gate.cut(name, 28)
	if name.length() < 3 or not Gate.kind_words(name) or name.replace(" ", "").is_valid_int():
		name = "your present"
	var end := path.get_extension().to_lower()
	_open(bytes, end, name, func(present: Dictionary) -> void:
		if end in ENDS and not present.got.is_empty(): # a copy, until something has come of it
			present.file = "%d_%d.%s" % [hash(bytes), bytes.size(), end]
			DirAccess.make_dir_recursive_absolute(_place())
			var copy := FileAccess.open(_place() + "/" + present.file, FileAccess.WRITE)
			if copy:
				copy.store_buffer(bytes)
		unpacked.emit(present))


func _printer() -> PrintShop:
	var world := get_parent() as World
	for w in world.web.pages() if world else []:
		if w.in_use == "you" and w.desk and w.desk.app == "printer":
			return w.desk.shop
	return null


func _open(bytes: PackedByteArray, end: String, name: String, then: Callable) -> void:
	var done := func(present: Dictionary) -> void:
		if not present.is_empty() and is_inside_tree():
			then.call(present)
	if Services.pretend:
		done.call(unpack(bytes, end, name))
	else:
		WorkerThreadPool.add_task(func() -> void: done.bind(unpack(bytes, end, name)).call_deferred())


static func _place() -> String:
	return World.folder.path_join("presents")


## Those nobody has made anything of yet, to be saved. The copies of all the others go.
func to_data(minds: Array) -> Array:
	var out := []
	for m: CatMind in minds:
		var waiting := m._presents.duplicate()
		if m._try and m._try.way == "present":
			waiting.append(m._try.present)
		for p: Dictionary in waiting:
			if p.has("file"):
				out.append({"file": p.file, "name": p.name, "who": m.whose, "goes": int(p.get("goes", 0))})
	for file in DirAccess.get_files_at(_place()) if DirAccess.dir_exists_absolute(_place()) else PackedStringArray():
		if not out.any(func(p: Dictionary) -> bool: return p.file == file):
			DirAccess.remove_absolute(_place().path_join(file))
	return out


## After a while away: they still have them.
func from_data(data: Variant, minds: Array) -> void:
	if not data is Array:
		return
	for row: Variant in data.slice(0, 10):
		if not row is Dictionary or not row.get("file") is String or not row.get("name") is String or not row.file.is_valid_filename() or not Gate.kind_words(row.name):
			continue
		var path: String = _place().path_join(row.file)
		var bytes := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
		if bytes.is_empty() or bytes.size() > MOST:
			continue
		_open(bytes, row.file.get_extension(), row.name.left(28), func(present: Dictionary) -> void:
			present.file = row.file
			present.goes = clampi(int(row.get("goes", 0)), 0, 5) if row.get("goes") is float else 0
			for m: CatMind in minds:
				if m.whose == row.get("who") and m._presents.size() < 5 and not present.got.is_empty():
					m._presents.append(present))


## What is in it. The name of a file says little, so what's inside decides.
static func unpack(bytes: PackedByteArray, end: String, name: String) -> Dictionary:
	var picture := ShapeReader.picture_from(bytes)
	if picture:
		var solid := ShapeReader.from_picture(picture, name)
		var flat := Pixels.recipe_from(picture, name)
		if solid.is_empty() and flat.is_empty():
			return {}
		return {"name": name, "kind": "picture", "got": {"recipe": solid if not solid.is_empty() else flat}, "flat": flat}
	if end in ["glb", "stl", "obj"]:
		var r := ShapeReader.from_model(bytes, name, SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false)))
		return {"name": name, "kind": "shape", "got": {"recipe": r}} if not r.is_empty() else {}
	if end in ["ogg", "oga", "mp3", "wav"]:
		var s := Sounds.from_recording(bytes)
		return {"name": name, "kind": "sound", "got": {"sound": s, "life": [{"when": "touch", "do": "sing"}], "credit": "from you"}} if s else {}
	if end in ["txt", "md", "abc", "rle"]:
		var text := bytes.get_string_from_utf8().left(20000)
		var tune := Tune.from_abc(text)
		if text.contains("K:") and not tune.is_empty():
			return {"name": name, "kind": "tune", "got": {"tune": tune, "tune_name": name, "life": [{"when": "touch", "do": "sing"}]}}
		var cells := Automaton.from_text(text)
		if not cells.is_empty():
			return {"name": name, "kind": "cells", "got": {"cells": cells, "recipe": Automaton.board(name, cells)}}
		var life := Life.from_text(text)
		return {"name": name, "kind": "words", "text": text, "got": {"life": life} if not life.is_empty() else {}}
	return {}
