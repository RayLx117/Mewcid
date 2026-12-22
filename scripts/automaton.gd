class_name Automaton
extends RefCounted
## A board where cells live and die by a rule somebody thought of: "B3/S23" and thousands of others. The rule
## and the first cells come from a page.

const WIDE := 23
const RLE := "(?i)x *= *(\\d+) *, *y *= *(\\d+)[^\\n]*?(?:rule *= *(b[0-8]*/?s[0-8]*|[0-8]*/[0-8]*))?[^\\n]*\\n([0-9bo$\\s]{3,4000}!)"
const RULE := "(?i)\\bB([0-8]{1,8}) ?/ ?S([0-8]{0,9})\\b"


## {"b": digits, "s": digits, "start": cells as text of 0 and 1} from what a page says, or empty.
static func from_text(text: String) -> Dictionary:
	var hit := RegEx.create_from_string(RLE).search(text)
	var out := {}
	if hit:
		out = {"b": "3", "s": "23", "start": _cells(hit.get_string(4))}
		_rule(hit.get_string(3), out)
	else:
		hit = RegEx.create_from_string(RULE).search(text)
		if hit == null or hit.get_string(1).contains("0"): # with B0 everything blinks. Not good for eyes.
			return {}
		out = {"b": hit.get_string(1), "s": hit.get_string(2), "start": ""}
	return out if is_sound(out) else {}


static func _rule(rule: String, out: Dictionary) -> void:
	var hit := RegEx.create_from_string(RULE).search(rule)
	if hit:
		out.b = hit.get_string(1)
		out.s = hit.get_string(2)


static func _cells(rle: String) -> String:
	var grid := []
	grid.resize(WIDE * WIDE)
	grid.fill("0")
	var rows := []
	var row := []
	var n := ""
	for c in rle:
		if c >= "0" and c <= "9":
			n += c
		elif c in "bo$":
			var times := clampi(int(n) if n != "" else 1, 1, 200)
			n = ""
			for i in times:
				if c == "$":
					rows.append(row)
					row = []
				else:
					row.append(c == "o")
	rows.append(row)
	var most: int = rows.map(func(r: Array) -> int: return r.size()).max()
	var from := Vector2i((WIDE - most) / 2, (WIDE - rows.size()) / 2)
	for y in rows.size():
		for x in rows[y].size():
			var at := from + Vector2i(x, y)
			if rows[y][x] and at.x >= 0 and at.y >= 0 and at.x < WIDE and at.y < WIDE:
				grid[at.y * WIDE + at.x] = "1"
	return "".join(PackedStringArray(grid))


static func is_sound(c: Variant) -> bool:
	return c is Dictionary and c.get("b") is String and c.get("s") is String and c.get("start") is String and c.b.length() <= 8 and c.s.length() <= 9 and not c.b.contains("0") \
		and (c.b + c.s).is_valid_int() and (c.start == "" or c.start.length() == WIDE * WIDE)


## The table it lives on.
static func board(name: String, _cells_of: Dictionary) -> Dictionary:
	return {"name": name, "colors": ["ff8fc4", "7fe0d0", "ffd36b", "3d4668", "2c3350", "f4f0ff"], "parts": [
		{"shape": "box", "at": [0, 3, 0], "size": [WIDE + 2, 1, WIDE + 2], "color": 3},
		{"shape": "box", "at": [0, 0, 0], "size": [9, 3, 9], "color": 4}]}


var cells := PackedByteArray()
var _b := PackedByteArray()
var _s := PackedByteArray()
var _before := []
var age := 0


func _init(from: Dictionary, luck: int) -> void:
	_b.resize(9)
	_s.resize(9)
	for c: String in from.b:
		_b[int(c)] = 1
	for c: String in from.s:
		_s[int(c)] = 1
	cells.resize(WIDE * WIDE)
	if from.start != "":
		for i in cells.size():
			cells[i] = int(from.start[i] == "1")
	else:
		scatter(luck)


func scatter(luck: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	for y in range(6, WIDE - 6):
		for x in range(6, WIDE - 6):
			cells[y * WIDE + x] = int(rng.randf() < 0.42)


## Returns false when nothing new will ever happen again.
func step() -> bool:
	age += 1
	var next := PackedByteArray()
	next.resize(WIDE * WIDE)
	for y in WIDE:
		var up := posmod(y - 1, WIDE) * WIDE
		var here := y * WIDE
		var down := (y + 1) % WIDE * WIDE
		for x in WIDE:
			var l := posmod(x - 1, WIDE)
			var r := (x + 1) % WIDE
			var n := cells[up + l] + cells[up + x] + cells[up + r] + cells[here + l] + cells[here + r] + cells[down + l] + cells[down + x] + cells[down + r]
			next[here + x] = _s[n] if cells[here + x] else _b[n]
	var again := _before.has(next.hex_encode().hash())
	_before.append(cells.hex_encode().hash())
	if _before.size() > 6:
		_before.pop_front()
	cells = next
	return not again


func count() -> int:
	return cells.count(1)
