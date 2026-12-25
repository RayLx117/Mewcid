class_name MadeUpPlaces
extends RefCounted
## For the checks: buildings nobody ever built, the way a map would tell of them, and a floor plan somebody drew.


static func way(tags: Dictionary, pts: Array, lat := 48.0, lon := 11.0) -> Dictionary:
	var g := []
	for p in pts + [pts[0]]:
		g.append({"lat": lat - p[1] / 110570.0, "lon": lon + p[0] / (111320.0 * cos(deg_to_rad(lat)))})
	return {"type": "way", "id": 1, "tags": tags, "geometry": g}


static func rect(x, y, w, d) -> Array: return [[x, y], [x + w, y], [x + w, y + d], [x, y + d]]


static func ring(x, y, r, n := 24) -> Array: return range(n).map(func(i): return [x + cos(TAU * i / n) * r, y + sin(TAU * i / n) * r])


static func church() -> Dictionary:
	return {"elements": [
		way({"building": "church", "name": "Test church", "wikidata": "Q1"}, [[-8, -30], [8, -30], [8, 26], [5, 32], [-5, 32], [-8, 26]]),
		way({"building:part": "yes", "height": "18", "roof:shape": "gabled", "roof:height": "7", "roof:colour": "#7a4a3a", "building:colour": "#d8c8a8"}, rect(-6, -22, 12, 46)),
		way({"building:part": "yes", "height": "9", "roof:shape": "skillion", "roof:height": "2", "building:colour": "#d8c8a8", "roof:colour": "#7a4a3a"}, rect(-8, -22, 2, 46)),
		way({"building:part": "yes", "height": "9", "roof:shape": "flat", "building:colour": "#d8c8a8"}, rect(6, -22, 2, 46)),
		way({"building:part": "yes", "height": "44", "roof:shape": "pyramidal", "roof:height": "14", "roof:colour": "#4f7a6a", "building:colour": "#cbb894"}, rect(-4.5, -30, 9, 8)),
		way({"building:part": "yes", "height": "14", "roof:shape": "dome", "roof:height": "5", "roof:colour": "#4f7a6a", "building:colour": "#d8c8a8"}, ring(0, 25, 5.5))]}


static func palace() -> Dictionary: # with a court, only floors known
	var a := way({}, rect(-35, -25, 70, 50)); var b := way({}, rect(-20, -12, 40, 24))
	return {"elements": [{"type": "relation", "id": 2, "tags": {"building": "palace", "building:levels": "3", "roof:shape": "mansard", "roof:levels": "1", "building:colour": "white", "roof:colour": "#5a6470"},
		"members": [{"type": "way", "role": "outer", "geometry": a.geometry.slice(0, 3)}, {"type": "way", "role": "outer", "geometry": a.geometry.slice(2)}, {"type": "way", "role": "inner", "geometry": b.geometry}]}]}


static func tower() -> Dictionary: # steps
	return {"elements": [way({"building": "yes", "name": "Tall"}, rect(-40, -20, 80, 40)),
		way({"building:part": "yes", "height": "30", "building:levels": "8"}, rect(-40, -20, 80, 40)),
		way({"building:part": "yes", "height": "90", "min_height": "30", "building:levels": "26", "building:min_level": "8"}, rect(-28, -16, 56, 32)),
		way({"building:part": "yes", "height": "300", "min_height": "90", "building:levels": "80", "building:min_level": "26", "building:colour": "#c8c0b0"}, rect(-20, -12, 40, 24)),
		way({"building:part": "yes", "height": "360", "min_height": "300", "roof:shape": "pyramidal", "roof:height": "40"}, rect(-6, -6, 12, 12))]}


static func house() -> Dictionary: # an L, turned a bit
	var pts := [[-8, -6], [8, -6], [8, 1], [1, 1], [1, 8], [-8, 8]].map(func(p): var v := Vector2(p[0], p[1]).rotated(0.5); return [v.x, v.y])
	return {"elements": [way({"building": "house", "building:levels": "2", "roof:shape": "gabled"}, pts), way({"building": "shed"}, rect(14, 10, 3, 3))]}


static func plan_picture() -> Image:
	var im := Image.create_empty(900, 700, false, Image.FORMAT_RGBA8); im.fill(Color("f8f8f6"))
	var ink := Color("181818"); var thin := Color("555555")
	var box := func(x, y, w, h, c): im.fill_rect(Rect2i(x, y, w, h), c)
	var T := 14
	# outer walls 100..800 x 80..620
	box.call(100, 80, 700, T, ink); box.call(100, 620 - T, 700, T, ink); box.call(100, 80, T, 540, ink); box.call(800 - T, 80, T, 540, ink)
	box.call(420, 80, 10, 540, ink); box.call(100, 340, 330, 10, ink); box.call(430, 260, 370, 10, ink); box.call(600, 260, 10, 360, ink)
	# doors: clear + arc
	for d in [[420, 180, 10, 64], [250, 340, 64, 10], [500, 260, 64, 10], [600, 420, 10, 64], [420, 480, 10, 64], [470, 620 - T, 70, T]]:
		box.call(d[0] - 1, d[1] - 1, d[2] + 2 if d[2] < d[3] else d[2], d[3] + 2 if d[3] < d[2] else d[3], Color("f8f8f6"))
		var c := Vector2(d[0], d[1]); var r: float = maxf(d[2], d[3])
		for i in 200:
			var p := c + Vector2.from_angle(PI * 0.5 * i / 200.0) * r; im.set_pixel(int(p.x), int(p.y), thin)
	# windows
	for w in [[180, 80, 110, T], [540, 80, 140, T], [100, 160, T, 100], [100, 430, T, 110], [800 - T, 330, T, 160], [180, 620 - T, 120, T]]:
		box.call(w[0], w[1], w[2], w[3], Color("f8f8f6"))
		if w[2] > w[3]:
			for k in [0, 6, 12]: box.call(w[0], w[1] + k, w[2], 2, thin)
		else:
			for k in [0, 6, 12]: box.call(w[0] + k, w[1], 2, w[3], thin)
	# furniture, letters, measures
	for f in [[130, 110, 120, 80], [640, 120, 100, 100], [140, 400, 60, 140], [650, 520, 100, 60]]:
		box.call(f[0], f[1], f[2], 2, thin); box.call(f[0], f[1] + f[3], f[2], 2, thin); box.call(f[0], f[1], 2, f[3], thin); box.call(f[0] + f[2], f[1], 2, f[3], thin)
	for i in 8: box.call(300 + i * 12, 230, 7, 12, ink)
	box.call(100, 40, 700, 1, thin); box.call(60, 80, 1, 540, thin)
	return im
