class_name AbilityGuard
extends RefCounted
## Looks through a new ability before it may run. It works the safe way round: only what is known to be harmless passes.
## A script can count, remember numbers and words, and ask its kit for things (kit.gd). It has no way to reach files, the
## internet, other programs or any other part of the game, because it can't even name them.

const LONGEST := 30000
const WORDS := ["if", "elif", "else", "for", "while", "match", "when", "break", "continue", "pass", "return", "in", "not", "and", "or", "is", "as",
		"var", "const", "func", "true", "false", "null", "void", "extends", "static", "_"]
const TYPES := ["int", "float", "bool", "String", "StringName", "Vector2", "Vector3", "Vector2i", "Vector3i", "Vector4", "Color", "Array", "Dictionary", "Rect2", "AABB", "Variant",
		"Basis", "Quaternion", "Transform3D", "PackedVector3Array", "PackedVector2Array", "PackedFloat32Array", "PackedInt32Array", "PackedStringArray", "PackedColorArray"]
const SUMS := ["PI", "TAU", "INF", "NAN", "abs", "absf", "absi", "sign", "signf", "signi", "sin", "cos", "tan", "asin", "acos", "atan", "atan2", "sqrt", "pow", "exp", "log",
		"floor", "floorf", "floori", "ceil", "ceilf", "ceili", "round", "roundf", "roundi", "fmod", "fposmod", "posmod", "min", "minf", "mini", "max", "maxf", "maxi",
		"clamp", "clampf", "clampi", "lerp", "lerpf", "lerp_angle", "inverse_lerp", "remap", "smoothstep", "move_toward", "rotate_toward", "angle_difference", "wrap", "wrapf", "wrapi",
		"snapped", "snappedf", "snappedi", "deg_to_rad", "rad_to_deg", "is_equal_approx", "is_zero_approx", "is_nan", "is_finite", "is_inf", "ease", "pingpong", "str", "len", "range", "typeof",
		"randf", "randi", "randf_range", "randi_range", "step_decimals", "hash"]
## What may come after a dot: parts of numbers, colours, lists and words.
const PARTS := ["x", "y", "z", "w", "r", "g", "b", "a", "h", "s", "v", "position", "size", "end", "origin", "basis",
		"length", "length_squared", "distance_to", "distance_squared_to", "direction_to", "normalized", "is_normalized", "rotated", "angle", "angle_to", "signed_angle_to", "angle_to_point", "cross", "dot",
		"lerp", "slerp", "cubic_interpolate", "limit_length", "move_toward", "abs", "sign", "floor", "ceil", "round", "snapped", "snappedf", "clamp", "clampf", "min", "max", "minf", "maxf", "is_finite", "is_zero_approx", "is_equal_approx",
		"bounce", "slide", "reflect", "project", "orthogonal", "inverse", "get_euler", "from_euler", "from_angle", "get_center", "has_point", "intersects", "encloses", "grow", "expand", "merge", "has_area", "has_volume",
		"lightened", "darkened", "from_hsv", "from_ok_hsl", "from_string", "inverted", "to_html", "blend",
		"append", "push_back", "push_front", "pop_back", "pop_front", "pop_at", "insert", "erase", "remove_at", "clear", "has", "has_all", "find", "rfind", "count", "is_empty", "front", "back", "pick_random", "shuffle", "sort", "sort_custom", "reverse",
		"slice", "filter", "map", "any", "all", "reduce", "duplicate", "append_array", "keys", "values", "get", "get_or_add", "merged", "find_key", "hash",
		"to_lower", "to_upper", "capitalize", "begins_with", "ends_with", "contains", "containsn", "split", "join", "left", "right", "substr", "strip_edges", "replace", "trim_prefix", "trim_suffix", "get_slice", "get_slice_count", "to_int", "to_float", "is_valid_int", "is_valid_float", "pad_zeros", "format", "sin", "cos"]
## Names nothing in an ability may be called, because the engine means something else by them.
const TAKEN := ["self", "super", "script", "free", "call", "callv", "load", "preload", "print", "prints", "printt", "printraw", "printerr", "print_rich", "print_debug", "print_stack", "print_verbose", "push_error", "push_warning",
		"str_to_var", "var_to_str", "bytes_to_var", "var_to_bytes", "bytes_to_var_with_objects", "var_to_bytes_with_objects", "inst_to_dict", "dict_to_inst", "instance_from_id", "is_instance_valid", "is_instance_id_valid", "is_instance_of",
		"weakref", "get_stack", "assert", "convert", "type_exists", "type_convert", "type_string", "class_exists", "Callable", "Signal", "Object", "NodePath", "RID", "kit", "tired", "seed", "rand_from_seed", "rid_allocate_id", "rid_from_int64", "error_string", "char", "ord", "Color8"]
const NEVER_NAMED := ["_init", "_static_init", "_notification", "_get", "_set", "_get_property_list", "_validate_property", "_property_can_revert", "_property_get_revert", "_to_string", "_iter_init", "_iter_next", "_iter_get"]
const MINE := ["start", "tick", "stop"]

static var _token: RegEx
static var _kit := []


## {"problem": what is wrong, "" if nothing is, "code": what may run}
static func look(source: String) -> Dictionary:
	source = source.replace("\r\n", "\n").replace("\r", "\n").strip_edges() + "\n"
	if source.length() > LONGEST:
		return _no("it's too long: %d letters, and %d is the most" % [source.length(), LONGEST])
	var tokens := _read(source)
	if tokens.is_empty() or tokens[-1].kind == "?":
		return _no("this can't be used: %s" % (_line(source, tokens[-1].at) if not tokens.is_empty() else "it's empty"))
	var solid := tokens.filter(func(t: Dictionary) -> bool: return t.kind != "line")
	if solid.size() < 3 or solid[0].text != "extends" or solid[1].text != "Ability":
		return _no("the first line has to be: extends Ability")
	# What it makes up itself.
	var own := {}
	var functions := {}
	for i in solid.size():
		var t: Dictionary = solid[i]
		if t.kind != "word" or (i > 0 and solid[i - 1].text == "."):
			continue
		if t.text in ["var", "const", "for", "func"] and i + 1 < solid.size() and solid[i + 1].kind == "word":
			own[solid[i + 1].text] = true
			if t.text == "func":
				if functions.has(solid[i + 1].text):
					return _no("func %s is there twice" % solid[i + 1].text)
				functions[solid[i + 1].text] = []
		if t.text == "func":
			var depth := 0
			for j in range(i + 1, solid.size()):
				var s: String = solid[j].text
				depth += int(s in ["(", "[", "{"]) - int(s in [")", "]", "}"])
				if depth == 1 and solid[j].kind == "word" and solid[j - 1].text in ["(", ","]:
					own[s] = true
				if depth == 0 and s == ")":
					break
	for name: String in own:
		if name in TAKEN or name in NEVER_NAMED or name in TYPES or name in SUMS or name in WORDS or ClassDB.class_exists(name) or _is_engines(name):
			return _no("nothing in it can be called \"%s\", that name is taken" % name)
	if not functions.has("tick"):
		return _no("func tick(delta: float) -> bool is missing")
	if not own.has("ABOUT"):
		return _no("const ABOUT := {...} is missing")
	# Every single word has to be a known one.
	var kit := _kit_names()
	var inside := ""
	for i in solid.size():
		var t: Dictionary = solid[i]
		var before: String = solid[i - 1].text if i > 0 else ""
		var after: String = solid[i + 1].text if i + 1 < solid.size() else ""
		if t.text == "%" and (i == 0 or not (solid[i - 1].kind in ["word", "number", "text"] or before in [")", "]", "}"]) or before in WORDS):
			return _no("this can't be used: %s" % _line(source, t.at))
		if t.kind == "text" and i > 0 and solid[i - 1].kind == "word" and solid[i - 1].at + before.length() == t.at: # r"..."
			return _no("this can't be used: %s" % _line(source, t.at))
		# """ and ''' could hide something: where such a text ends isn't the same for everybody who reads it.
		if t.kind == "text" and i > 0 and solid[i - 1].kind == "text":
			return _no("write \"text\" on one line, and # for remarks. This can't be used: %s" % _line(source, t.at))
		if t.text == "static" and after == "var": # that would run before anybody looks after it
			return _no("this can't be used: %s" % _line(source, t.at))
		if t.kind != "word":
			continue
		if t.text == "func" and solid[i + 1].kind == "word" and _is_at_start(source, t.at):
			inside = after
		if before == ".":
			if i > 1 and solid[i - 2].text == "kit" and (i < 3 or solid[i - 3].text != "."):
				if not kit.has(t.text):
					return _no("kit.%s doesn't exist: %s" % [t.text, _line(source, t.at)])
				if after != "(":
					return _no("kit.%s needs brackets: %s" % [t.text, _line(source, t.at)])
			elif not (t.text in PARTS or (t.text == t.text.to_upper() and t.text.length() > 1)):
				return _no("\".%s\" can't be used here: %s" % [t.text, _line(source, t.at)])
			continue
		if t.text == "kit":
			if after != ".":
				return _no("kit can only be used like kit.me(): %s" % _line(source, t.at))
		elif t.text == "Ability":
			if i != 1:
				return _no("this can't be used: %s" % _line(source, t.at))
		elif t.text == "range":
			if before != "in":
				return _no("range() only works in \"for i in range(...)\": %s" % _line(source, t.at))
		elif t.text == "extends":
			if i != 0:
				return _no("this can't be used: %s" % _line(source, t.at))
		elif functions.has(t.text):
			if before != "func" and inside != "":
				functions[inside].append(t.text)
		elif not (own.has(t.text) or t.text in WORDS or t.text in TYPES or t.text in SUMS):
			# {name = 1} is fine, too
			if not (after == "=" and before in ["{", ","]):
				return _no("\"%s\" isn't known here: %s" % [t.text, _line(source, t.at)])
	for name: String in functions:
		if _comes_back(name, name, functions, {}):
			return _no("func %s ends up calling itself, and that could go on forever" % name)
	return _with_brakes(source, tokens)


static func _no(why: String) -> Dictionary:
	return {"problem": why, "code": ""}


static func _line(source: String, at: int) -> String:
	return source.substr(source.rfind("\n", maxi(at - 1, 0)) + 1 if at > 0 else 0).get_slice("\n", 0).strip_edges().left(140)


static func _is_at_start(source: String, at: int) -> bool:
	return at == 0 or source[at - 1] == "\n"


static func _is_engines(name: String) -> bool:
	if Engine.has_singleton(name) or ClassDB.class_has_method("RefCounted", name) or ClassDB.class_has_signal("RefCounted", name):
		return true
	return ProjectSettings.get_global_class_list().any(func(c: Dictionary) -> bool: return c["class"] == name)


## Everything in kit.gd that isn't marked as private.
static func _kit_names() -> Array:
	if _kit.is_empty():
		for m: Dictionary in (Kit as GDScript).get_script_method_list():
			if not m.name.begins_with("_") and not m.name.begins_with("@") and m.name != "tired":
				_kit.append(m.name)
	return _kit


static func _read(source: String) -> Array:
	if _token == null:
		_token = RegEx.create_from_string("(?<skip>[ \\t]+|#[^\\n]*|\\\\\\n)|(?<line>\\n)|(?<text>\"(?:[^\"\\\\\\n]|\\\\.)*\"|'(?:[^'\\\\\\n]|\\\\.)*')|(?<number>0x[0-9a-fA-F_]+|0b[01_]+|\\d[\\d_]*(?:\\.(?!\\.)[\\d_]*)?(?:[eE][+-]?\\d+)?|\\.\\d+(?:[eE][+-]?\\d+)?)|(?<word>[A-Za-z_][A-Za-z0-9_]*)|(?<sign>->|:=|==|!=|<=|>=|\\*\\*=?|\\+=|-=|\\*=|/=|%=|&&|\\|\\||<<|>>|\\.\\.|[-+*/%<>=!&|^~.,:;()\\[\\]{}])")
	var out := []
	var at := 0
	for hit in _token.search_all(source):
		if hit.get_start() != at: # something it doesn't know: $, @, and so on
			break
		at = hit.get_end()
		for kind: String in ["line", "text", "number", "word", "sign"]:
			if hit.get_string(kind) != "":
				out.append({"kind": kind, "text": hit.get_string(), "at": hit.get_start()})
	if at != source.length():
		out.append({"kind": "?", "text": "", "at": at})
	return out


static func _comes_back(name: String, to: String, functions: Dictionary, seen: Dictionary) -> bool:
	for next: String in functions[name]:
		if next == to:
			return true
		if not seen.has(next):
			seen[next] = true
			if _comes_back(next, to, functions, seen):
				return true
	return false


## Nothing may go round and round forever, so every loop looks at the time.
static func _with_brakes(source: String, tokens: Array) -> Dictionary:
	var out := ""
	var done := 0
	for i in tokens.size():
		if not (tokens[i].kind == "word" and tokens[i].text in ["for", "while"]) or (i > 0 and tokens[i - 1].text == "."):
			continue
		var depth := 0
		var went_in: bool = tokens[i].text == "while"
		for j in range(i + 1, tokens.size()):
			var s: String = tokens[j].text
			depth += int(s in ["(", "[", "{"]) - int(s in [")", "]", "}"])
			went_in = went_in or s == "in"
			if s == "func":
				return _no("no func inside the first line of a loop: %s" % _line(source, tokens[i].at))
			if depth == 0 and went_in and s == ":":
				if j + 1 >= tokens.size() or tokens[j + 1].kind != "line":
					return _no("a loop needs its own lines, not everything on one: %s" % _line(source, tokens[i].at))
				var body := j + 1
				while body < tokens.size() and tokens[body].kind == "line":
					body += 1
				if body >= tokens.size():
					return _no("this loop is empty: %s" % _line(source, tokens[i].at))
				var from := source.rfind("\n", tokens[body].at) + 1
				out += source.substr(done, from - done) + source.substr(from, tokens[body].at - from) + "if kit.tired(): break\n"
				done = from
				break
	return {"problem": "", "code": out + source.substr(done)}
