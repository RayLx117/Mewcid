class_name HeartMap
extends RefCounted
## Where it is good to be. The ground is covered with spots, each a few steps wide. Whatever it feels somewhere stays there a little,
## and seeps into the spots beside it. So after a while it has a map in its head that isn't about streets: warm where you petted
## it, cold where something fell on it. When it has nowhere to go, that's what pulls it.

const WIDE := 4.0               # metres
const MOST := 700
const STAYS := 0.35             # how much of a feeling stays in the place
const SEEPS := 0.3              # and how much of that reaches the ones beside it

var spots := {}                 # Vector2i -> {"good": -1 to 1, "why": what happened there, "times"}


static func at(p: Vector2) -> Vector2i:
	return Vector2i((p / WIDE).floor())


static func middle(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * WIDE


## It felt this here. much: -1 to 1.
func felt(p: Vector2, much: float, why := "") -> void:
	if absf(much) < 0.02:
		return
	var here := at(p)
	for x in range(-1, 2):
		for y in range(-1, 2):
			var c := here + Vector2i(x, y)
			var part := STAYS if x == 0 and y == 0 else STAYS * SEEPS
			var s: Dictionary = spots.get(c, {"good": 0.0, "why": "", "times": 0})
			s.good = clampf(s.good + part * much * (1.0 - absf(s.good)), -1.0, 1.0)
			if x == 0 and y == 0:
				s.times += 1
				if s.good * s.get("because", 0.0) < 0.0: # it isn't like that here any more
					s.why = ""
				if why != "" and much * s.good > 0.0 and (s.why == "" or absf(much) > 0.15):
					s.why = why
					s.because = much
			spots[c] = s
	while spots.size() > MOST:
		var least: Vector2i = spots.keys()[0]
		for c: Vector2i in spots:
			if absf(spots[c].good) < absf(spots[least].good):
				least = c
		spots.erase(least)


func good(p: Vector2) -> float:
	return spots.get(at(p), {}).get("good", 0.0)


func why(p: Vector2) -> String:
	return spots.get(at(p), {}).get("why", "")


## It fades, the bad a bit faster than the good. Once a day.
func new_day() -> void:
	for c: Vector2i in spots.keys():
		spots[c].good *= 0.93 if spots[c].good > 0.0 else 0.85
		if absf(spots[c].good) < 0.015:
			spots.erase(c)


## Somewhere it would like to be: the dearer and the nearer, the more likely. Vector2.INF if nowhere is dear.
func pulls(from: Vector2, rng: RandomNumberGenerator, far := 45.0) -> Vector2:
	var could := []
	var sum := 0.0
	for c: Vector2i in spots:
		var g: float = spots[c].good
		var d := middle(c).distance_to(from)
		if g > 0.12 and d > WIDE and d < far:
			var w := g * g * (1.0 - d / far * 0.7)
			could.append([c, w])
			sum += w
	var r := rng.randf() * sum
	for row: Array in could:
		r -= row[1]
		if r <= 0.0:
			return middle(row[0]) + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
	return Vector2.INF


## The dearest first, or with least the ones it keeps away from: [[Vector2i, good, why], ...]
func dearest(many := 5, least := false) -> Array:
	var all := spots.keys().filter(func(c: Vector2i) -> bool: return spots[c].why != "" and (spots[c].good < -0.08 if least else spots[c].good > 0.12))
	all.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return spots[a].good < spots[b].good if least else spots[a].good > spots[b].good)
	return all.slice(0, many).map(func(c: Vector2i) -> Array: return [c, spots[c].good, spots[c].why])


func to_data() -> Array:
	return spots.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, snappedf(spots[c].good, 0.001), spots[c].why, spots[c].times])


func from_data(d: Variant) -> void:
	if not d is Array:
		return
	for row: Variant in d:
		if row is Array and row.size() == 5 and row[0] is float and row[1] is float and row[2] is float and row[3] is String and row[4] is float and absf(row[0]) < 1e5 and absf(row[1]) < 1e5 and is_finite(row[2]) and spots.size() < MOST:
			spots[Vector2i(int(row[0]), int(row[1]))] = {"good": clampf(row[2], -1.0, 1.0), "why": row[3].left(80), "times": int(row[4])}
