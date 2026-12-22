class_name Presents
extends Node
## Drop a file on the window, and it's a present: a picture, a 3D model, a sound or some words. It is
## read here, on this computer, and goes nowhere else.

signal unpacked(present: Dictionary)   # {"name", "kind", "got" for ways.gd}

const MOST := 24 * 1024 * 1024


func _ready() -> void:
	get_window().files_dropped.connect(func(files: PackedStringArray) -> void:
		for path in files.slice(0, 3):
			take(path))


func take(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MOST:
		return
	var bytes := file.get_buffer(file.get_length())
	var name := Gate.plain(path.get_file().get_basename().replace("_", " ").replace("-", " ")).to_lower()
	name = Gate.cut(name, 28)
	if name.length() < 3 or not Gate.kind_words(name) or name.replace(" ", "").is_valid_int():
		name = "your present"
	var end := path.get_extension().to_lower()
	var work := func() -> Dictionary: return unpack(bytes, end, name)
	if Services.pretend:
		_unpacked(work.call())
	else:
		WorkerThreadPool.add_task(func() -> void: _unpacked.bind(work.call()).call_deferred())


func _unpacked(present: Dictionary) -> void:
	if not present.is_empty():
		unpacked.emit(present)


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
