class_name Flooring
extends RefCounted
## Floors the animals lay in their places, small tile by small tile. A pattern can be the picture of a thing, as
## seen from above or from the front, a board of cells after a rule from the web, a tune written down as rows,
## or something plain. They're kept in the place itself:
##   {"how", "of", "from": [x, y], "wide", "cells": color numbers packed into a text, "colors": six, "laid": how many}
##
## The floor of the whole world is one picture, a quarter of a big tile per dot, that floor.gdshader looks things up in.

const TILE := 0.425           # metres, a quarter of the big tiles of the floor
const SHIFT := Vector2(1.4, 0.8) # so that four small ones lie exactly in a big one
const MIDDLE := 256           # dots from the middle to the edge of that picture
const HOWS := ["picture", "cells", "tune", "rings", "stripes", "checks", "waves", "spots", "path"]

var texture: ImageTexture
var _image := Image.create_empty(MIDDLE * 2, MIDDLE * 2, false, Image.FORMAT_RGBA8)
var _changed := false
var _wait := 0.0


func _init() -> void:
	texture = ImageTexture.create_from_image(_with_smaller_ones())


## All the tiles that lie wholly inside a place.
static func tiles_of(area: Rect2) -> Rect2i:
	var from := Vector2i((area.position / TILE + SHIFT).ceil())
	return Rect2i(from, Vector2i((area.end / TILE + SHIFT).floor()) - from)


static func spot_of(tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5) - SHIFT) * TILE


## What this animal would like to walk on here. things: what stands there, the best loved first.
static func plan(area: Rect2, tint: Color, things: Array, eye: Dictionary, rng: RandomNumberGenerator, not_this := "") -> Dictionary:
	var room := tiles_of(area)
	var could := []
	for item: Dictionary in things.slice(0, 5):
		if item.has("recipe"):
			could.append([2.2 + item.get("fondness", 0.5), "picture", World.name_of(item), item.recipe])
			var s: Dictionary = Cards.scraps.get(World.name_of(item), {})
			if item.has("cells") or s.has("cells"):
				could.append([4.0, "cells", World.name_of(item), item.get("cells", s.get("cells"))])
			if item.has("tune"):
				could.append([3.0, "tune", World.name_of(item), item.tune])
	for name: String in Cards.scraps: # a rule it only read about
		if Cards.scraps[name].has("cells"):
			could.append([0.8, "cells", name, Cards.scraps[name].cells])
	could.append_array([[0.7 + 0.8 * eye.middle, "rings", "", null], [0.7 + 0.8 * eye.line, "stripes", "", null], [0.5 + 0.6 * eye.line, "checks", "", null],
		[0.7 - 0.6 * eye.line, "waves", "", null], [0.7 - 0.6 * eye.mirror, "spots", "", null], [0.4 + 0.8 * eye.door, "path", "", null]])
	could = could.filter(func(c: Array) -> bool: return c[0] > 0.05 and c[1] + c[2] != not_this)
	var sum := 0.0
	for c: Array in could:
		sum += c[0]
	var r := rng.randf() * sum
	var pick: Array = could[-1]
	for c: Array in could:
		r -= c[0]
		if r <= 0.0:
			pick = c
			break
	var colors := _paints(tint, things)
	var cells := PackedByteArray()
	cells.resize(room.size.x * room.size.y)
	match pick[1]:
		"picture": _picture(cells, room.size, pick[3])
		"cells": _board(cells, room.size, pick[3], rng.randi() % 1000)
		"tune": _written_down(cells, room.size, pick[3])
		_: _plain(cells, room.size, pick[1], rng)
	if pick[1] == "picture": # in its own colors, on the place's two
		var own := Design.colors_of(pick[3])
		var item_colors: Array = things.filter(func(i: Dictionary) -> bool: return i.has("recipe") and World.name_of(i) == pick[2])[0].get("colors", [])
		var used := {}
		for c in cells:
			if c >= 2:
				used[c - 2] = used.get(c - 2, 0) + 1
		var most := used.keys()
		most.sort_custom(func(a: int, b: int) -> bool: return used[a] > used[b])
		for i in cells.size():
			if cells[i] >= 2:
				cells[i] = 2 + mini(most.find(int(cells[i]) - 2), 3)
		for i in mini(most.size(), 4):
			var c: Color = Color(str(item_colors[most[i]])) if item_colors.size() == 6 else (own[most[i]] if own.size() == 6 else colors[2 + i])
			colors[2 + i] = _quiet(c, 0.0)
	var out := {"how": pick[1], "of": pick[2], "from": [room.position.x, room.position.y], "wide": room.size.x, "cells": Marshalls.raw_to_base64(cells), "colors": colors.map(func(c: Color) -> String: return c.to_html(false)), "laid": 0}
	if pick[1] == "tune":
		out.tune = pick[3].duplicate(true) # so it can be walked along
	return out


static func is_sound(f: Variant) -> bool:
	if f is Dictionary and f.has("tune") and not Tune.is_sound(f.tune):
		return false
	if not f is Dictionary or not f.get("from") is Array or f.from.size() != 2 or not f.get("cells") is String or not f.get("colors") is Array or f.colors.size() != 6:
		return false
	return (f.get("wide") is float or f.get("wide") is int) and f.wide >= 4 and f.wide < 80 and f.cells.length() < 9000 and (f.get("laid") is float or f.get("laid") is int) and HOWS.has(f.get("how")) and f.get("of") is String and f.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c))


static func size_of(f: Dictionary) -> int:
	return Marshalls.base64_to_raw(f.cells).size()


## In which order the tiles are laid: outward from the door, not quite straight.
static func order_of(f: Dictionary, door: Vector2) -> Array:
	var many := size_of(f)
	var out := []
	for i in many:
		var t := tile_at(f, i)
		var h := hash(t) % 100 * 0.01
		out.append([spot_of(t).distance_to(door) + h * 0.7, i])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out.map(func(a: Array) -> int: return a[1])


static func tile_at(f: Dictionary, i: int) -> Vector2i:
	return Vector2i(int(f.from[0]) + i % int(f.wide), int(f.from[1]) + i / int(f.wide))


static func tile_under(spot: Vector2) -> Vector2i:
	return Vector2i((spot / TILE + SHIFT).floor())


## The floor somebody stands on, or nothing.
static func under(parts: Array, spot: Vector2) -> Dictionary:
	var tile := tile_under(spot)
	for p: Dictionary in parts:
		if p.has("floor"):
			var at := tile - Vector2i(int(p.floor.from[0]), int(p.floor.from[1]))
			if at.x >= 0 and at.y >= 0 and at.x < int(p.floor.wide) and at.y * int(p.floor.wide) + at.x < size_of(p.floor):
				return p.floor
	return {}


## Which note is written there, on a floor that is a tune. Far below everything if none is.
static func note_at(f: Dictionary, tile: Vector2i) -> float:
	var at := tile - Vector2i(int(f.from[0]), int(f.from[1]))
	var found := [Tune.REST]
	if f.get("tune") is Array:
		_along(Vector2i(int(f.wide), size_of(f) / int(f.wide)), f.tune, func(n: Array, x: int, row: int, long: int) -> void:
			if at.y / 12 == row and at.x >= x and at.x < x + long:
				found[0] = float(n[0]))
	return found[0]


## In words, for the notebook.
static func told(f: Dictionary) -> String:
	match f.how:
		"picture": return "It's %s, lying flat. You have to stand high up to see it." % Cards.a(f.of)
		"cells": return "Every tile looked at its neighbors. That's the rule from %s." % Cards.the(f.of)
		"tune": return "It's the song of %s, written down. I can walk along it." % Cards.the(f.of)
		"rings": return "It goes around and around. In the middle it's quiet."
		"stripes": return "Stripes. I only step on every second one."
		"checks": return "One, the other one, one, the other one."
		"waves": return "It looks as if the ground moved. It doesn't. I checked."
		"spots": return "Spots, wherever they wanted to be."
		"path": return "It shows you where to walk."
	return ""


# --- Patterns ------------------------------------------------------------------------------
# 0 and 1 are the ground, 2 to 5 what is on it.

static func _ground(x: int, y: int) -> int:
	return int((x / 4 + y / 4) % 2 == 0)


static func _picture(cells: PackedByteArray, size: Vector2i, recipe: Dictionary) -> void:
	var d := World.design_of(recipe)
	# From the side you see most of it.
	var top := {}
	var front := {}
	for c in d.order:
		var t := Vector2i(c.x, -c.z)
		if not top.has(t) or top[t][0] < c.y:
			top[t] = [c.y, d.cells[c]]
		var f := Vector2i(c.x, c.y)
		if not front.has(f) or front[f][0] > c.z:
			front[f] = [c.z, d.cells[c]]
	var seen := front if front.size() * 1.25 >= top.size() else top
	var box := Rect2i(seen.keys()[0], Vector2i.ONE) if not seen.is_empty() else Rect2i(0, 0, 1, 1)
	for c: Vector2i in seen:
		box = box.expand(c).expand(c + Vector2i.ONE)
	var zoom := minf((size.x - 3.0) / box.size.x, (size.y - 3.0) / box.size.y)
	for y in size.y:
		for x in size.x:
			cells[y * size.x + x] = _ground(x, y)
			var at := (Vector2(x + 0.5, size.y - y - 0.5) - Vector2(size) * 0.5) / zoom + Vector2(box.get_center()) + (Vector2(0.5, 0.5) if box.size.x % 2 == 1 else Vector2.ZERO) * Vector2(1, 0)
			var c := Vector2i(at.floor())
			if seen.has(c):
				cells[y * size.x + x] = 2 + int(seen[c][1])


static func _board(cells: PackedByteArray, size: Vector2i, rule: Dictionary, luck: int) -> void:
	var a := Automaton.new(rule, luck)
	for i in 9:
		if not a.step() or a.count() < 24:
			break
	if a.count() < 12: # it died out, so it begins again somewhere else
		a.scatter(luck + 1)
		a.step()
	var off := (size - Vector2i.ONE * Automaton.WIDE) / 2
	for y in size.y:
		for x in size.x:
			var on: bool = a.cells[posmod(y - off.y, Automaton.WIDE) * Automaton.WIDE + posmod(x - off.x, Automaton.WIDE)] == 1
			cells[y * size.x + x] = (2 + (x / 6 + y / 6) % 2) if on else 0


static func _written_down(cells: PackedByteArray, size: Vector2i, tune: Array) -> void:
	var low := INF
	var high := -INF
	for n: Array in tune:
		if n[0] != Tune.REST:
			low = minf(low, n[0])
			high = maxf(high, n[0])
	for y in size.y:
		for x in size.x:
			cells[y * size.x + x] = int(y % 4 == 0)
	var marks := []
	_along(size, tune, func(n: Array, x: int, row: int, long: int) -> void:
		if n[0] != Tune.REST:
			var y := row * 12 + 10 - roundi((n[0] - low) / maxf(high - low, 1.0) * 9.0)
			for k in long:
				if y >= 0 and y < size.y:
					marks.append([y * size.x + x + k, 2 + row % 4]))
	for m: Array in marks:
		cells[m[0]] = m[1]


## Where every note of it lies: calls each with the note, the first tile across, which line, and how many tiles.
static func _along(size: Vector2i, tune: Array, each: Callable) -> void:
	var x := 1
	var row := 0
	for n: Array in tune:
		var long := clampi(roundi(n[1] * 2.0), 1, 5)
		if x + long >= size.x:
			x = 1
			row += 1
			if row >= maxi(size.y / 12, 1):
				return
		each.call(n, x, row, long)
		x += long


static func _plain(cells: PackedByteArray, size: Vector2i, how: String, rng: RandomNumberGenerator) -> void:
	var middle := Vector2(size) * 0.5 - Vector2(0.5, 0.5)
	var step := rng.randi_range(2, 4)
	var lean := rng.randi_range(0, 1)
	var spots: Array[Vector3] = []
	for i in 14:
		spots.append(Vector3(rng.randf() * size.x, rng.randf() * size.y, rng.randf_range(1.0, 3.4)))
	for y in size.y:
		for x in size.x:
			var c := 0
			match how:
				"rings":
					var r := int(maxf(absf(x - middle.x), absf(y - middle.y)) if lean else Vector2(x, y).distance_to(middle)) / step
					c = [0, 2, 1, 3][r % 4]
				"stripes": c = [0, 2, 1, 2][((x + y * lean) / step) % 4]
				"checks": c = [0, 2][(x / step + y / step) % 2]
				"waves": c = [0, 1, 2, 3][posmod(int(y + 2.2 * sin(x * 0.55)) / step, 4)]
				"path": c = 2 if absf((x if lean else y) - (middle.x if lean else middle.y)) < 2.5 else (3 if x == 1 or y == 1 or x == size.x - 2 or y == size.y - 2 else _ground(x, y))
				"spots":
					c = _ground(x, y)
					for i in spots.size():
						if Vector2(x, y).distance_to(Vector2(spots[i].x, spots[i].y)) < spots[i].z:
							c = 2 + i % 4
			cells[y * size.x + x] = c


# --- Colors --------------------------------------------------------------------------------

## The world around is quiet, so what stands on it can shine.
static func _quiet(c: Color, darker: float) -> Color:
	var h := SoftThing.harmonize(c)
	return Color.from_ok_hsl(h.ok_hsl_h, h.ok_hsl_s * 0.62, clampf(h.ok_hsl_l * 0.72 - darker, 0.12, 0.62))


## Six for a floor and six for what stands on it, out of the colors of a picture.
static func from_paints(paints: Array) -> Array:
	var floor_too := [_quiet(Color(str(paints[0])), 0.3), _quiet(Color(str(paints[1])), 0.18)]
	for i in range(2, 6):
		floor_too.append(_quiet(Color(str(paints[i])), 0.02))
	return [floor_too.map(func(c: Color) -> String: return c.to_html(false)), paints.map(func(c: Variant) -> String: return _quiet(Color(str(c)), -0.04).to_html(false))]


static func _paints(tint: Color, things: Array) -> Array[Color]:
	var out: Array[Color] = [_quiet(tint, 0.32), _quiet(tint, 0.2)]
	for item: Dictionary in things:
		for c: Variant in item.get("colors", []).slice(0, 2):
			if out.size() < 6:
				out.append(_quiet(Color(str(c)), 0.0))
	while out.size() < 6:
		out.append(_quiet(Color.from_ok_hsl(fposmod(tint.ok_hsl_h + 0.13 * out.size(), 1.0), 0.6, 0.6), 0.0))
	return out


# --- The picture of all floors -------------------------------------------------------------

func lay(f: Dictionary, i: int) -> void:
	var t := tile_at(f, i) + Vector2i.ONE * MIDDLE
	if t.x < 0 or t.y < 0 or t.x >= MIDDLE * 2 or t.y >= MIDDLE * 2:
		return
	var n := Marshalls.base64_to_raw(f.cells)[i] if _of != f.cells else _cells[i]
	_image.set_pixelv(t, Color(str(f.colors[mini(n, 5)])))
	_changed = true


## Many at once doesn't have to unpack it each time.
var _of := ""
var _cells := PackedByteArray()


func hold(f: Dictionary) -> void:
	_of = f.cells
	_cells = Marshalls.base64_to_raw(f.cells)


func lay_all(f: Dictionary, door: Vector2) -> void:
	hold(f)
	for i: int in order_of(f, door).slice(0, int(f.laid)):
		lay(f, i)


func update(delta: float) -> void:
	_wait -= delta
	if _changed and _wait <= 0.0 and not VoxelPiece.skip_meshes:
		_wait = 0.12
		_changed = false
		texture.update(_with_smaller_ones())


func _with_smaller_ones() -> Image:
	var out := _image.duplicate() as Image
	out.generate_mipmaps()
	return out
