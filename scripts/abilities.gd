class_name Abilities
extends Node3D
## What the animals learned to do that isn't part of the game: one small script for each, written by somebody they asked
## (creator.gd). They come in while the game runs. Every couple of seconds this looks into the folder, and whatever is
## new there can be done from that moment on. Nobody tries them out before. Whoever asked for it does, and what goes
## wrong then is what gets repaired.

signal learned(name: String)                       # there is something new that works, or a better version
signal over(run: Run, went: String)                # "fine", "stopped" or "broken"

const MOST_STANDING := 900
const TOO_LONG := 200.0         # seconds; then it ends, whatever it says
const DOING_WORDS := 40


class Run extends RefCounted:
	var name := ""
	var who := ""
	var kit: Kit
	var doing: Ability
	var problems: Array[String] = []
	var slow := 0
	var with := ""              # who did it, too


## Hears what the engine says when a script doesn't work.
class Ears extends Logger:
	var heard: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(_function: String, file: String, _at: int, code: String, why: String, _editor: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind == ErrorType.ERROR_TYPE_SCRIPT and file.begins_with("gdscript://"):
			_lock.lock()
			if heard.size() < 6:
				heard.append(why if why != "" else code)
			_lock.unlock()

	func take() -> Array[String]:
		_lock.lock()
		var out := heard.duplicate()
		heard.clear()
		_lock.unlock()
		return out


static var ears: Ears
static var _boxes := {}

var folder := ""                # with "abilities" in it
var library := {}               # name -> {"script", "about", "time", "size"}
var problems := {}              # name -> why it couldn't come in
var standing := {}              # number -> node of what abilities built here
var runs: Array[Run] = []
var hold := false               # somebody is still writing, so don't look yet

var _world: World
var _memory := {}               # name -> {key: value}
var _built := {}                # number -> what it is, for saving
var _last := -1000000
var _look := 0.0
var _bits: Array[Node3D] = []


func setup(world: World) -> void:
	_world = world
	name = "Abilities"
	if ears == null:
		ears = Ears.new()
		OS.add_logger(ears)
	folder = world.folder.path_join("creator") if DisplayServer.get_name() == "headless" else _find_folder()


## Next to the game if that can be written to, so it's easy to find. Otherwise with the saves.
static func _find_folder() -> String:
	if not OS.has_feature("editor"):
		var beside := OS.get_executable_path().get_base_dir().path_join("creator")
		if DirAccess.make_dir_recursive_absolute(beside.path_join("abilities")) == OK:
			var probe := FileAccess.open(beside.path_join(".here"), FileAccess.WRITE)
			if probe:
				probe.close()
				DirAccess.remove_absolute(beside.path_join(".here"))
				return beside
	return ProjectSettings.globalize_path("user://creator")


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 2.0
		look_around()
	if not VoxelPiece.skip_meshes:
		for run: Run in runs.duplicate():
			tick(run, minf(delta, 0.1))
	for bit: Node3D in _bits.duplicate():
		if not is_instance_valid(bit) or Time.get_ticks_msec() - int(bit.get_meta("born")) > 6000:
			_bits.erase(bit)
			if is_instance_valid(bit):
				bit.queue_free()


# --- Coming in -------------------------------------------------------------------------------

func file_of(name: String) -> String:
	return folder.path_join("abilities").path_join(name + ".gd")


## Anything new, changed or gone in the folder?
func look_around(now := false) -> void:
	if hold and not now:
		return
	var dir := folder.path_join("abilities")
	if not DirAccess.dir_exists_absolute(dir):
		return
	var there := {}
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".gd"):
			continue
		var name := file.get_basename()
		there[name] = true
		var time := FileAccess.get_modified_time(dir.path_join(file))
		if library.get(name, {}).get("time", -1) == time or problems.get(name, {}).get("time", -1) == time:
			continue
		if not now and Time.get_unix_time_from_system() - time < 1.5: # somebody may still be writing
			continue
		take_in(name, FileAccess.get_file_as_string(dir.path_join(file)), time)
	for name: String in library.keys():
		if not there.has(name):
			library.erase(name)


## Makes a script part of the running game. Returns what's wrong with it, or "".
func take_in(name: String, source: String, time := 0) -> String:
	var problem := "the name of the file may only have small letters, numbers and _" if name != slug(name) else ""
	var seen := AbilityGuard.look(source)
	if problem == "":
		problem = seen.problem
	var script := GDScript.new()
	if problem == "":
		ears.take()
		script.source_code = seen.code
		var went := script.reload()
		var heard := ears.take()
		if went != OK or not script.can_instantiate():
			problem = "; ".join(heard) if not heard.is_empty() else "it isn't proper GDScript for Godot 4"
	var about: Variant = script.get_script_constant_map().get("ABOUT") if problem == "" else {}
	if problem == "" and not is_sound(about):
		problem = "ABOUT needs \"doing\" (a few plain words, like \"riding\"), \"on\" (a list of names of things, may be empty) and \"long\" (seconds, 5 to 180)"
	if problem != "":
		problems[name] = {"time": time, "why": problem.left(900)}
		return problem
	problems.erase(name)
	library[name] = {"script": script, "about": about, "time": time}
	learned.emit(name)
	return ""


static func is_sound(about: Variant) -> bool:
	if not (about is Dictionary and about.get("doing") is String and about.get("on", []) is Array):
		return false
	var doing: String = about.doing
	var long: Variant = about.get("long", 45.0)
	return doing.length() > 1 and doing.length() <= DOING_WORDS and Gate.kind_words(doing) and sayable(doing) == doing and (long is float or long is int) and long >= 5 and long <= 180 \
			and about.get("with", "") in ["", "animal"] and about.get("on", []).size() <= 12 and about.get("on", []).all(func(n: Variant) -> bool: return n is String and n.length() > 1 and n.length() < 30)


## Small letters, and only those there are in this world.
static func sayable(text: String) -> String:
	var out := ""
	for letter in Gate.plain(text).to_lower():
		if letter == " " or Words.FONT.has(letter.to_upper()):
			out += letter
	return Gate.cut(out, 60)


static func slug(text: String) -> String:
	return RegEx.create_from_string("[^a-z0-9]+").sub(Gate.plain(text).to_lower(), "_", true).trim_prefix("_").trim_suffix("_").left(48)


func about(name: String) -> Dictionary:
	return library.get(name, {}).get("about", {})


## Is there something for this already? Returns its name, or "".
func find(doing: String, on := "") -> String:
	for name: String in library:
		var a: Dictionary = library[name].about
		if a.doing.to_lower() == doing and (on == "" or a.get("on", []).is_empty() or fits(name, on)):
			return name
	return ""


## The same in other words: "riding a horse" is "riding", for horses.
func like(doing: String, on := "") -> String:
	var words := doing.to_lower().split(" ", false)
	for name: String in library:
		var there: PackedStringArray = library[name].about.doing.to_lower().split(" ", false)
		if words.is_empty() or there.is_empty() or words[0] != there[0]:
			continue
		var for_all: Array = library[name].about.get("on", [])
		if on != "" and fits(name, on) or there.size() > 1 and words.size() > 1 and is_a(words[-1], there[-1]) or there.size() == 1 and words.size() == 1 and (on == "" or for_all.is_empty()):
			return name
	return ""


func fits(name: String, thing: String) -> bool:
	return about(name).get("on", []).any(func(n: String) -> bool: return is_a(thing, n))


## "old red car" is a car, and so are "cars". A carpet isn't.
static func is_a(thing: String, what: String) -> bool:
	what = what.to_lower()
	thing = thing.to_lower()
	return thing == what or (" " + thing + " ").contains(" " + what + " ") or thing == what + "s" or thing + "s" == what


## What could be done with this thing.
func for_thing(item: Dictionary) -> Array:
	return library.keys().filter(func(n: String) -> bool: return item.get("type") == "piece" and fits(n, World.name_of(item)))


# --- Doing it --------------------------------------------------------------------------------

## with: the animal you picked for it in the wheel. It comes along at once, if it isn't busy.
func begin(name: String, who: String, item := {}, with := "") -> Run:
	if not library.has(name) or guest_run(who) or runs.any(func(r: Run) -> bool: return r.who == who or (not item.is_empty() and r.kit.thing() == int(item.id))) or item.has("lifted"):
		return null
	var run := Run.new()
	run.name = name
	run.who = who
	var kit := Kit.new()
	kit._world = _world
	kit._all = self
	kit._name = name
	kit._who = who
	kit._about = item
	kit._whom = with
	kit._mind = null if who == "you" else (_world.mind if who == "cat" else _world.friend)
	kit._body = _world.player if who == "you" else kit._mind.cat
	kit._from = kit.me()
	kit._long = float(about(name).get("long", 45.0)) if who != "you" else 900.0
	kit._angle = kit._body.rotation.y
	run.kit = kit
	ears.take()
	run.doing = library[name].script.new()
	if run.doing == null:
		return null
	run.doing.kit = kit
	runs.append(run)
	_mark(name)
	kit._since = Time.get_ticks_usec()
	run.doing.start()
	_listen(run)
	return run


func tick(run: Run, delta: float) -> void:
	if not runs.has(run):
		return
	var kit := run.kit
	kit._age += delta
	kit._since = Time.get_ticks_usec()
	var finished: Variant = run.doing.tick(delta)
	var took := Time.get_ticks_usec() - kit._since
	# On a busy computer everything takes long. It's only this one's fault when it eats a good part of the frame.
	run.slow = run.slow + 1 if took > 11000 and took > delta * 200000.0 else maxi(run.slow - 1, 0)
	_listen(run)
	if run.slow > 40:
		run.problems.append("tick() takes too long: %d thousandths of a second, again and again" % (took / 1000))
	if not run.problems.is_empty():
		end(run, "broken")
	elif finished == true:
		if kit._deeds == 0:
			run.problems.append("it was over and nothing had happened that anybody could see")
		elif kit._age < 1.0:
			run.problems.append("it was over after %.1f seconds" % kit._age)
		end(run, "fine" if run.problems.is_empty() else "broken")
	elif kit._age > minf(kit._long + 25.0, 1e9 if run.who == "you" else TOO_LONG):
		run.problems.append("tick() never returned true, although kit.done() was true for a long time" if kit._deeds > 0 else "it went on for %d seconds and nothing happened that anybody could see" % int(kit._age))
		end(run, "broken")


func end(run: Run, went := "stopped") -> void:
	if not runs.has(run):
		return
	runs.erase(run)
	run.kit._since = Time.get_ticks_usec()
	run.with = run.kit._guest._who if run.kit._guest and run.kit._guest_there else ""
	run.doing.stop()
	run.kit._tidy_up()
	run.doing.kit = null
	ears.take()
	_mark("")
	over.emit(run, went)


## Closing the game in the middle of it is no accident.
func _exit_tree() -> void:
	runs.clear()
	_mark("")


## What somebody does along with, without having begun it.
func guest_run(who: String) -> Run:
	for run in runs:
		if run.kit._guest and run.kit._guest._who == who:
			return run
	return null


## Something close to you that has room for one more.
func room_for_you() -> Run:
	for run in runs:
		if run.who != "you" and run.kit._has_room() and run.kit._place_free.distance_to(_world.player.position) < 6.0:
			return run
	return null


func run_of(who: String) -> Run:
	for run in runs:
		if run.who == who:
			return run
	return null


func complain(name: String, what: String) -> void:
	for run in runs:
		if run.name == name and run.problems.size() < 5:
			run.problems.append(what)


func _listen(run: Run) -> void:
	for what in ears.take():
		if run.problems.size() < 5 and not run.problems.has(what):
			run.problems.append(what)


## Leaves a note while one is running. If the whole game goes down with it, the note is still there next time.
func _mark(name: String) -> void:
	var note := folder.path_join("running.txt")
	if name == "":
		if runs.is_empty() and FileAccess.file_exists(note):
			DirAccess.remove_absolute(note)
		return
	var file := FileAccess.open(note, FileAccess.WRITE)
	if file:
		file.store_string(name)


## What was running when the game stopped without saying goodbye. It isn't used again as it is.
func take_the_culprit() -> String:
	var note := folder.path_join("running.txt")
	if not FileAccess.file_exists(note):
		return ""
	var name := FileAccess.get_file_as_string(note).strip_edges()
	DirAccess.remove_absolute(note)
	if name != slug(name) or not FileAccess.file_exists(file_of(name)):
		return ""
	DirAccess.rename_absolute(file_of(name), file_of(name) + ".broken")
	return name


# --- What they build with it -----------------------------------------------------------------

static func slab(size: Vector3, color: Color, solid: bool, shine: float) -> Node3D:
	var node: Node3D = StaticBody3D.new() if solid else Node3D.new()
	node.set_meta("slab", [size.x, size.y, size.z, color.to_html(false), solid, shine])
	var mi := MeshInstance3D.new()
	if not _boxes.has(size):
		if _boxes.size() > 400:
			_boxes.clear()
		_boxes[size] = BoxMesh.new()
		_boxes[size].size = size
	mi.mesh = _boxes[size]
	mi.material_override = preload("res://scenes/solid.tres")
	mi.layers = 1 | 16
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("half_size", size * 0.5)
	mi.set_instance_shader_parameter("shade", 0.85)
	mi.set_instance_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	mi.set_instance_shader_parameter("squares", 0.6)
	mi.set_instance_shader_parameter("lamp", clampf(shine, 0.0, 1.0))
	node.add_child(mi)
	if solid:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		node.add_child(shape)
	return node


func keep_part(node: Node3D, name: String, who: String) -> int:
	if standing.size() >= MOST_STANDING or _world.strain.is_full:
		return 0
	var one := {"skill": name, "by": who, "at": [node.position.x, node.position.y, node.position.z], "turn": [node.rotation.x, node.rotation.y, node.rotation.z]}
	if node.has_meta("slab"):
		one.slab = node.get_meta("slab")
	else:
		one.recipe = node.get_meta("recipe")
	return _put_up(one, node)


## It stays where it is, if nobody gets locked in by that.
func _put_up(one: Dictionary, node: Node3D) -> int:
	var area := _ground_under(one, node)
	if area.has_area():
		if _world.walkers().any(func(p: Vector2) -> bool: return area.grow(0.3).has_point(p)) or not _world.ground.keeps_ways_open(area):
			return 0
		for plot in _world.ground.plots_near(area): # not in the middle of something else. What was built with it may touch
			if not plot[1] and plot[2] > 0.0:
				return 0
		_world.ground.add(area, false, 0.0)
	_last -= 1
	standing[_last] = node
	_built[_last] = one
	return _last


## What of the floor can't be walked on any more. Nothing, if it's high up or flat.
func _ground_under(one: Dictionary, node: Node3D) -> Rect2:
	var size: Vector3 = node.get_meta("size")
	var middle := node.position.y + (size.y * 0.5 if one.has("recipe") else 0.0)
	if (one.has("slab") and not one.slab[4]) or middle - size.y * 0.5 > 1.9 or middle + size.y * 0.5 < 0.12:
		return Rect2()
	var box := Transform3D(node.basis, Vector3.ZERO) * AABB(-size * 0.5, size)
	return Rect2(node.position.x + box.position.x, node.position.z + box.position.z, box.size.x, box.size.z)


func take_down(id: int, name: String) -> void:
	if not standing.has(id) or _built[id].skill != name:
		return
	var area := _ground_under(_built[id], standing[id])
	if area.has_area():
		_world.ground.remove(area)
	standing[id].queue_free()
	standing.erase(id)
	_built.erase(id)


func parts_of(name: String) -> Array:
	return _built.keys().filter(func(id: int) -> bool: return _built[id].skill == name)


## A new thing for the world, as if they had built it themselves.
func give_thing(recipe: Dictionary, near: Vector2, who: String, name: String) -> int:
	var design := World.design_of(recipe)
	var item := {"type": "piece", "at": [0.0, 0.0], "turn": 0, "care": 1.0, "fondness": 0.7, "placed": design.order.size(), "podium": 0.0, "seed": _world.rng.randi() % 1000000, "recipe": recipe, "colors": recipe.colors.duplicate(),
			"why": "it came from " + str(about(name).get("doing", "something")), "part": ""}
	if who != "cat":
		item.by = who
	var spot := _world.ground.find_plot(World.size_of(item), near, _world.walkers(), _world.rng)
	if not spot.is_finite():
		return 0
	item.at = [spot.x, spot.y]
	if not World.is_sound(item):
		complain(name, "kit.make: this thing doesn't make sense")
		return 0
	_world.reserve(item)
	_world.keep(item, _world.spawn(item))
	return int(item.id)


func burst(at: Vector3, color: Color, count: int) -> void:
	if VoxelPiece.skip_meshes:
		return
	for i in count:
		if _bits.size() > 60:
			_bits.pop_front().queue_free()
		var bit := Play.Toy.new(false, Vector3.ONE * randf_range(0.06, 0.13), [color.to_html(false), []], randf() * 90.0)
		bit.mass = 0.1
		bit.collision_mask = 1
		bit.position = at
		add_child(bit)
		bit.linear_velocity = Vector3(randf_range(-1.6, 1.6), randf_range(1.5, 3.6), randf_range(-1.6, 1.6))
		bit.set_meta("born", Time.get_ticks_msec())
		_bits.append(bit)


## A small light that goes up into the dark, or comes down out of it.
func light(at: Vector3, up: bool) -> void:
	if VoxelPiece.skip_meshes:
		return
	var lamp := slab(Vector3.ONE * 0.16, Color("ffe2a8") if up else Color("a8ffe0"), false, 1.0)
	add_child(lamp)
	var high := at + Vector3(0, 26, 0)
	lamp.position = at if up else high
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN if up else Tween.EASE_OUT)
	t.tween_property(lamp, "position", high if up else at, 7.0)
	t.parallel().tween_property(lamp, "rotation", Vector3(4, 7, 2), 7.0)
	t.tween_property(lamp, "scale", Vector3.ONE * 0.01, 0.6)
	t.tween_callback(lamp.queue_free)


# --- Keeping ---------------------------------------------------------------------------------

func remember(name: String, key: String, value: Variant) -> void:
	if not _memory.has(name):
		_memory[name] = {}
	var text := JSON.stringify(value)
	if key.length() > 40 or text.length() > 4000 or (_memory[name].size() >= 40 and not _memory[name].has(key)):
		complain(name, "kit.remember: that's too much to remember")
		return
	_memory[name][key] = JSON.parse_string(text)


## Numbers come back from a file as float, so they get the kind that's asked for.
func recall(name: String, key: String, otherwise: Variant) -> Variant:
	var value: Variant = _memory.get(name, {}).get(key)
	if value == null:
		return otherwise
	if otherwise is int and value is float:
		return int(value)
	if otherwise is bool or otherwise is String or otherwise is Array or otherwise is Dictionary or otherwise is float:
		if typeof(value) != typeof(otherwise):
			return otherwise
	return value.duplicate(true) if value is Array or value is Dictionary else value


func to_data() -> Dictionary:
	return {"memory": _memory.duplicate(true), "built": _built.values().duplicate(true)}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("memory") is Dictionary:
		for name: String in d.memory:
			if d.memory[name] is Dictionary:
				_memory[name] = d.memory[name]
	for one: Variant in d.get("built", []) if d.get("built") is Array else []:
		if not _is_part(one) or standing.size() >= MOST_STANDING:
			continue
		var node: Node3D
		if one.has("slab"):
			node = slab(Vector3(one.slab[0], one.slab[1], one.slab[2]), Color(str(one.slab[3])), one.slab[4], one.slab[5])
			node.set_meta("size", Vector3(one.slab[0], one.slab[1], one.slab[2]))
		else:
			var design := World.design_of(one.recipe)
			if design.problem != "":
				continue
			node = VoxelPiece.new(design, Design.colors_of(one.recipe), 1)
			node.place(design.order.size())
			node.set_meta("size", Vector3(design.size) * Design.CUBE)
		node.position = Vector3(one.at[0], one.at[1], one.at[2])
		node.rotation = Vector3(one.turn[0], one.turn[1], one.turn[2])
		add_child(node)
		var area := _ground_under(one, node)
		if area.has_area():
			_world.ground.add(area, false, 0.0)
		_last -= 1
		standing[_last] = node
		_built[_last] = one


static func _is_part(one: Variant) -> bool:
	if not (one is Dictionary and one.get("skill") is String and one.get("at") is Array and one.get("turn") is Array and one.at.size() == 3 and one.turn.size() == 3):
		return false
	if not (one.at + one.turn).all(func(v: Variant) -> bool: return v is float and is_finite(v) and absf(v) < 5000.0):
		return false
	if one.has("slab"):
		var s: Variant = one.slab
		return s is Array and s.size() == 6 and s[0] is float and s[1] is float and s[2] is float and maxf(s[0], maxf(s[1], s[2])) <= 14.0 and minf(s[0], minf(s[1], s[2])) >= 0.01 and Color.html_is_valid(str(s[3])) and s[4] is bool and s[5] is float
	return one.get("recipe") is Dictionary and one.recipe.get("parts") is Array and one.recipe.get("colors") is Array and one.recipe.get("name") is String
