class_name FloorPlan
extends RefCounted
## Reads the drawing of a floor plan: the thick dark lines are walls, a gap in one is a door, a gap with thin lines along it is a window.
## Sofas, numbers and door swings are drawn thin, so they are left out. What comes out is a "plan" survey, see measured.gd.

const LONG := 640                # pixels it looks at, along the longer side
const CELLS := 150               # and squares it makes of that
const DOOR_WIDE := 0.9           # metres. How wide a door mostly is says how big all the rest is

static var why_not := ""


## {} if it's no floor plan, or if one can't tell where its walls are.
static func read(picture: Image) -> Dictionary:
	why_not = "I can't find walls in it."
	if picture == null or picture.get_width() < 90 or picture.get_height() < 90:
		return {}
	var im := picture.duplicate() as Image
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var by := float(LONG) / maxi(im.get_width(), im.get_height())
	im.resize(maxi(roundi(im.get_width() * by), 1), maxi(roundi(im.get_height() * by), 1), Image.INTERPOLATE_LANCZOS if by < 1.0 else Image.INTERPOLATE_BILINEAR)
	var w := im.get_width()
	var h := im.get_height()
	var bytes := im.get_data()
	var light := PackedByteArray()
	light.resize(w * h)
	var counts := PackedInt32Array()
	counts.resize(256)
	for i in w * h:
		var a := bytes[i * 4 + 3] / 255.0
		var l := int((bytes[i * 4] * 0.3 + bytes[i * 4 + 1] * 0.59 + bytes[i * 4 + 2] * 0.11) * a + 255.0 * (1.0 - a))
		light[i] = l
		counts[l] += 1
	# Paper is mostly one color. A blueprint is the other way round.
	var dark := 0
	for l in 128:
		dark += counts[l]
	if dark > w * h * 0.5:
		for i in w * h:
			light[i] = 255 - light[i]
		counts.reverse()
	var paper := 255
	for l in range(160, 256):
		if counts[l] > counts[paper]:
			paper = l
	if counts[paper] < w * h * 0.06: # a photo has no paper
		return {}
	var ink := PackedByteArray()
	ink.resize(w * h)
	var edge := paper * 0.55
	var many := 0
	for i in w * h:
		if light[i] < edge:
			ink[i] = 1
			many += 1
	if many < w * h * 0.012 or many > w * h * 0.45:
		return {}
	# How long the ink goes on from here, across and down.
	var across := _long_runs(ink, w, h, true)
	var down := _long_runs(ink, w, h, false)
	var thick := PackedInt32Array()
	thick.resize(80)
	for i in w * h:
		var far := maxi(across[i], down[i])
		if ink[i] == 1 and far > LONG * 0.07:
			thick[mini(mini(across[i], down[i]), 79)] += 1
	var sum := 0
	for t in thick:
		sum += t
	if sum < 200:
		return {}
	var wall := 1
	var so_far := 0
	for t in 80: # most of the ink in long lines is wall
		so_far += thick[t]
		if so_far >= sum * 0.7:
			wall = t
			break
	if wall < 2 or wall > LONG * 0.08:
		why_not = "Its lines are all thin. I can't tell the walls from the rest." if wall < 2 else why_not
		return {}
	var least := maxi(roundi(wall * 0.55), 2)
	var cell := maxf(float(LONG) / CELLS, wall / 2.2)
	var n := Vector2i(ceili(w / cell), ceili(h / cell))
	var full := PackedInt32Array()
	full.resize(n.x * n.y)
	var thin := PackedInt32Array()
	thin.resize(n.x * n.y)
	for y in h:
		for x in w:
			var i := x + y * w
			if ink[i] == 0:
				if light[i] < paper - 40: # a window is often drawn grey
					thin[int(x / cell) + int(y / cell) * n.x] += 1
				continue
			var c := int(x / cell) + int(y / cell) * n.x
			if mini(across[i], down[i]) >= least and maxi(across[i], down[i]) >= wall * 2.0:
				full[c] += 1
			else:
				thin[c] += 1
	var cells := PackedByteArray()
	cells.resize(n.x * n.y)
	var lines := PackedByteArray()
	lines.resize(n.x * n.y)
	for i in n.x * n.y:
		cells[i] = Measured.WALL if full[i] > cell * cell * 0.4 else Measured.OUT
		lines[i] = int(thin[i] > cell * 0.5)
	_without_crumbs(cells, n)
	var out := _with_gaps(cells, lines, n)
	if out.is_empty():
		return {}
	return _seen_from_the_door(out, n)


## For every spot of ink: how many there are in a row with it.
static func _long_runs(ink: PackedByteArray, w: int, h: int, along: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(w * h)
	var many := h if along else w
	var long := w if along else h
	var step := 1 if along else w
	for r in many:
		var at := r * w if along else r
		var k := 0
		while k < long:
			if ink[at + k * step] == 0:
				k += 1
				continue
			var from := k
			while k < long and ink[at + k * step] == 1:
				k += 1
			for i in range(from, k):
				out[at + i * step] = k - from
	return out


## What isn't as long as a piece of a wall is a letter, or a chair.
static func _without_crumbs(cells: PackedByteArray, n: Vector2i) -> void:
	var seen := PackedByteArray()
	seen.resize(cells.size())
	for start in cells.size():
		if cells[start] != Measured.WALL or seen[start] == 1:
			continue
		var blob := PackedInt32Array([start])
		seen[start] = 1
		var box := Rect2i(start % n.x, start / n.x, 1, 1)
		var i := 0
		while i < blob.size():
			var p := Vector2i(blob[i] % n.x, blob[i] / n.x)
			i += 1
			box = box.merge(Rect2i(p, Vector2i.ONE))
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var q := p + d
				if q.x >= 0 and q.y >= 0 and q.x < n.x and q.y < n.y and cells[q.x + q.y * n.x] == Measured.WALL and seen[q.x + q.y * n.x] == 0:
					seen[q.x + q.y * n.x] = 1
					blob.append(q.x + q.y * n.x)
		if maxi(box.size.x, box.size.y) < 4:
			for k in blob:
				cells[k] = Measured.OUT


## {"cells", "door": how many squares wide a door mostly is}. {} if there's no inside.
static func _with_gaps(walls: PackedByteArray, lines: PackedByteArray, n: Vector2i) -> Dictionary:
	var box := Rect2i()
	for i in walls.size():
		if walls[i] == Measured.WALL:
			var one := Rect2i(i % n.x, i / n.x, 1, 1)
			box = one if box.size == Vector2i.ZERO else box.merge(one)
	var long := maxi(box.size.x, box.size.y)
	if mini(box.size.x, box.size.y) < 14:
		return {}
	var tried := []
	var top := 0
	for share: float in [0.13, 0.18, 0.26, 0.36]: # a garage door is a door, too
		var cells := walls.duplicate()
		var wide := []
		for along: bool in [true, false]:
			_close(cells, walls, lines, n, along, roundi(long * share), wide)
		_flood(cells, n)
		var inside := 0
		for c in cells:
			inside += int(c == Measured.FLOOR)
		tried.append([cells, wide, inside])
		top = maxi(top, inside)
	for one: Array in tried:
		if top > box.get_area() * 0.3 and one[2] > top * 0.93:
			_tidy(one[0], n)
			one[1].sort()
			return {"cells": one[0], "door": one[1][one[1].size() / 2] if not one[1].is_empty() else 0, "box": box}
	why_not = "The walls don't close. I can't tell what's inside."
	return {}


## Where a wall stops and goes on a little further, in the same line.
static func _close(cells: PackedByteArray, walls: PackedByteArray, lines: PackedByteArray, n: Vector2i, along: bool, most: int, wide: Array) -> void:
	var long := n.x if along else n.y
	var step := 1 if along else n.x
	var beside := n.x if along else 1
	for r in (n.y if along else n.x):
		var at := r * n.x if along else r
		var last := -1
		for k in long:
			if walls[at + k * step] != Measured.WALL:
				continue
			var gap := k - last - 1
			if last >= 0 and gap >= 2 and gap <= maxi(most, long / 2) and _goes_on(walls, at, last, -1, step, beside, long) and _goes_on(walls, at, k, 1, step, beside, long):
				var drawn := 0
				for i in range(last + 1, k):
					drawn += lines[at + i * step]
				var kind := Measured.WINDOW if drawn >= gap * 0.75 else Measured.DOORWAY
				if gap > most and kind != Measured.WINDOW:
					last = k
					continue
				for i in range(last + 1, k):
					if cells[at + i * step] != Measured.WALL:
						cells[at + i * step] = kind
				if kind == Measured.DOORWAY:
					wide.append(gap)
			last = k


## Is this the end of a wall that comes from there, or is it one that only passes by?
static func _goes_on(walls: PackedByteArray, at: int, k: int, way: int, step: int, beside: int, long: int) -> bool:
	var end := k + way * 3
	if end < 0 or end >= long:
		return false
	for i in range(0, 4):
		if walls[at + (k + way * i) * step] != Measured.WALL:
			# A door right in a corner: the wall there runs across, and is there on both sides
			var here := at + k * step
			var a := here - beside * 3
			var b := here + beside * 3
			return a >= 0 and b < walls.size() and walls[a] == Measured.WALL and walls[b] == Measured.WALL
	return true


## What one gets to from the edge of the paper is outside. All the rest that is no wall is floor.
static func _flood(cells: PackedByteArray, n: Vector2i) -> void:
	var out := PackedByteArray()
	out.resize(cells.size())
	var todo := PackedInt32Array()
	for x in n.x:
		todo.append_array([x, x + (n.y - 1) * n.x])
	for y in n.y:
		todo.append_array([y * n.x, n.x - 1 + y * n.x])
	while not todo.is_empty():
		var at := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		if out[at] == 1 or cells[at] != Measured.OUT:
			continue
		out[at] = 1
		var x := at % n.x
		if x > 0: todo.append(at - 1)
		if x < n.x - 1: todo.append(at + 1)
		if at >= n.x: todo.append(at - n.x)
		if at + n.x < cells.size(): todo.append(at + n.x)
	for i in cells.size():
		if cells[i] == Measured.OUT and out[i] == 0:
			cells[i] = Measured.FLOOR


## Doors that lead from outside to outside are none, and a room of three squares is a wall.
static func _tidy(cells: PackedByteArray, n: Vector2i) -> void:
	for kind: int in [Measured.DOORWAY, Measured.WINDOW]:
		for g: Array in Measured.gaps(cells, n.x, n.y, kind):
			var r: Rect2i = g[0]
			var in_there := false
			for x in range(r.position.x - 1, r.end.x + 1):
				for y in range(r.position.y - 1, r.end.y + 1):
					if x >= 0 and y >= 0 and x < n.x and y < n.y:
						in_there = in_there or cells[x + y * n.x] == Measured.FLOOR
			var small := mini(r.size.x, r.size.y) > maxi(r.size.x, r.size.y) * 0.8 and r.get_area() > 40
			for x in range(r.position.x, r.end.x):
				for y in range(r.position.y, r.end.y):
					if cells[x + y * n.x] == kind and (not in_there or small):
						cells[x + y * n.x] = Measured.OUT if not in_there else Measured.FLOOR
	for room: PackedInt32Array in Measured._rooms_in(cells, n.x, n.y):
		if room.size() < 9:
			for i in room:
				cells[i] = Measured.WALL


## Cut to its size, and turned so that one goes in at the front. If nobody drew a way in, there is one now.
static func _seen_from_the_door(found: Dictionary, n: Vector2i) -> Dictionary:
	var cells: PackedByteArray = found.cells
	var box: Rect2i = found.box
	var out := PackedByteArray()
	for y in range(box.position.y, box.end.y):
		out.append_array(cells.slice(box.position.x + y * n.x, box.end.x + y * n.x))
	n = box.size
	var best := []
	for turn in 4:
		var ways := Measured.gaps(out, n.x, n.y, Measured.DOORWAY).filter(func(g: Array) -> bool:
			var r: Rect2i = g[0]
			return g[2] and g[1] and (r.end.y >= n.y or out[r.position.x + r.size.x / 2 + r.end.y * n.x] == Measured.OUT))
		for g: Array in ways: # one as wide as a front door, not the one for the car
			var much: float = -absf(g[0].size.x - found.door * 1.15) + g[0].end.y * 0.02
			if best.is_empty() or much > best[0]:
				best = [much, out.duplicate(), n]
		var next := PackedByteArray()
		next.resize(out.size())
		for y in n.y:
			for x in n.x:
				next[(n.y - 1 - y) + x * n.y] = out[x + y * n.x]
		out = next
		n = Vector2i(n.y, n.x)
	if best.is_empty():
		if not _a_way_in(out, n):
			why_not = "I don't know where to put the door."
			return {}
		best = [0.0, out, n]
	out = best[1]
	n = best[2]
	var cell: float = DOOR_WIDE / found.door if found.door > 0 else 12.0 / maxi(n.x, n.y)
	cell = clampf(cell, 6.0 / maxi(n.x, n.y), 45.0 / maxi(n.x, n.y))
	var rooms := Measured._rooms_in(out, n.x, n.y).size()
	why_not = ""
	return {"from": "plan", "wide": n.x, "deep": n.y, "cell": snappedf(cell, 0.0001), "cells": Measured.pack(out), "rooms": rooms, "doors": Measured.gaps(out, n.x, n.y, Measured.DOORWAY).size()}


static func _a_way_in(cells: PackedByteArray, n: Vector2i) -> bool:
	var need := maxi(maxi(n.x, n.y) / 12, 3)
	for off in n.x / 2 - need:
		for s: int in [1, -1]:
			var x := n.x / 2 + off * s - need / 2
			var y := n.y - 1
			while y > 0 and cells[x + y * n.x] == Measured.OUT:
				y -= 1
			var spots := []
			while y > 0 and range(x, x + need).all(func(k: int) -> bool: return cells[k + y * n.x] == Measured.WALL):
				spots.append(y)
				y -= 1
			if not spots.is_empty() and spots.size() < 6 and range(x, x + need).all(func(k: int) -> bool: return cells[k + y * n.x] == Measured.FLOOR):
				for row: int in spots:
					for k in range(x, x + need):
						cells[k + row * n.x] = Measured.DOORWAY
				return true
	return false
