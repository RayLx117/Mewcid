class_name Gallery
extends RefCounted
## Nobody made a 3D model of it, on none of the pages. Then it gets a room full of pictures: every canvas another one that it saw
## on the web, every canvas another size, and a sign in front that says what all of this is about.
## The biggest one wants a wall, so the raccoon hears about the room (see CatMind._waits_for_a_wall). The others don't wait for him.

const MOST := 6                # pictures in one of them
const LEAST := 2               # one picture is only a picture
const AT_ONCE := 3             # so many of these it has in mind
const TIMES := [2.6, 1.3, 1.9, 1.0, 1.5, 2.2] # how big they come out, next to what fits on an easel
const PATIENCE := 5000.0       # after that something else is more interesting
const PLACES := 6              # tiles along each side

var list: Array[Dictionary] = [] # {"of", "part": where it is, -1 for nowhere yet, "wait": pictures still to paint, "made", "since"}

var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


## The pictures on a page that show it, each one different, the best first. piece: what gives the pixels of a part of the page.
static func pick(page: Page, of: String, piece: Callable) -> Array[Image]:
	var words := ModelShelf.words_of(of)
	var rows := []
	for p in page.pictures:
		if p.at.size.x < 80.0 or p.at.size.y < 60.0 or page.seen_part(p.at).get_area() < p.at.get_area() * 0.8 or not Gate.kind_words(p.words):
			continue
		var said := ModelShelf.words_of(p.words)
		var fits := words.filter(func(w: String) -> bool: return said.has(w)).size()
		rows.append([fits, rows.size(), p.at])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or a[0] == b[0] and a[1] < b[1])
	if not rows.is_empty() and rows[0][0] > 0: # some say that they show it, so the rest is about something else
		rows = rows.filter(func(r: Array) -> bool: return r[0] > 0)
	var out: Array[Image] = []
	for r: Array in rows:
		if out.size() >= MOST:
			break
		var one: Image = piece.call(r[2])
		if one and one.get_width() >= 32 and one.get_height() >= 32 and out.all(func(o: Image) -> bool: return differ(o, one) > 0.07):
			out.append(one)
	return out


## How different two pictures look from across the room, 0 to 1.
static func differ(a: Image, b: Image) -> float:
	var small := []
	for i: Image in [a, b]:
		var s := i.duplicate() as Image
		s.convert(Image.FORMAT_RGB8)
		s.resize(8, 8, Image.INTERPOLATE_TRILINEAR)
		small.append(s.get_data())
	var sum := 0.0
	for i in small[0].size():
		sum += absf(float(small[0][i]) - float(small[1][i])) / 255.0
	return sum / small[0].size()


## It saw these, and that's how it wants to have it around.
func begin(of: String, pictures: Array[Image]) -> bool:
	if _m.whose != "cat" or pictures.size() < LEAST or list.size() >= AT_ONCE or has(of) or _m._world.strain.is_full:
		return false
	var wait := []
	for p in pictures:
		var r := Pixels.recipe_from(p, of)
		if not r.is_empty():
			wait.append(r)
	if wait.size() < LEAST:
		return false
	list.append({"of": of, "part": -1, "wait": wait, "made": 0.0, "since": _m.feelings.age})
	_m.feelings.feel("nobody knows it from all sides", {"interest": 0.25, "joy": 0.1}, "Nobody ever made %s so that one can walk around it. So I'll paint it. Not once. %s times, and every time it's a different one.|There is no back of %s anywhere. Only fronts. I'll make a room full of fronts." % [of, ["No", "One", "Two", "Three", "Four", "Five", "Six"][wait.size()], of])
	_m.feelings.say("i'm going to make a whole room of pictures of %s!|nobody has %s in 3d. then i'll paint it. a lot." % [of, of], "idea", 0.9)
	return true


func has(of: String) -> bool:
	return list.any(func(g: Dictionary) -> bool: return g.of == of) or _m._world.order.parts.any(func(p: Dictionary) -> bool: return p.get("for", "") == of)


## The one it's at, or nothing.
func now() -> Dictionary:
	list = list.filter(func(g: Dictionary) -> bool: return not g.wait.is_empty() and _m.feelings.age - g.since < PATIENCE)
	return list[0] if not list.is_empty() and not _m._world.strain.is_full else {}


## A room of this kind that nobody could tell what it's about.
func without_a_sign() -> Dictionary:
	for p in _m._order.my_parts():
		if p.has("shows") and _m._order.furnishings(p, "sign").is_empty() and not _m._order.members(p).is_empty() and _m.feelings.age - p.get("no_sign", -1e5) > 600.0:
			return p
	return {}


## What it thinks of next, for CatMind._ponder.
func idea() -> Dictionary:
	var g := now()
	if g.is_empty():
		return {}
	return {"recipe": g.wait[0], "map": true, "shows": g.of, "why": "This is %s, too. It looks different from here.|I saw this one while I was looking for %s. It goes with the others." % [g.of, g.of] if g.made > 0.0 else "Somebody has to show what %s looks like." % g.of}


## The canvas for it: how big, and where. False if there's no room for it anywhere, then it doesn't try again.
func set_up(on_paper: Callable) -> bool:
	var g := now()
	if g.is_empty():
		return false
	var order := _m._order
	var p := order.part(int(g.part))
	if p.is_empty():
		p = order.start_room(g.of, _m._rng, Vector2i(PLACES + _m._rng.randi() % 2, PLACES + _m._rng.randi() % 2))
		if p.is_empty():
			list.erase(g)
			return false
		p.name = Gate.cut(g.of, 22)
		p.shows = true
		p.erase("asked")
		g.part = int(p.id)
	var item := _m._new_job("drawing")
	on_paper.call(item)
	item.shows = true
	g.wait.pop_front()
	var turn := int(g.made)
	g.made += 1.0
	var big: float = TIMES[turn % TIMES.size()] * _m._rng.randf_range(0.94, 1.08)
	if turn == 0 and not order.has_walls(p) and _m._waits_for_a_wall(item, {"part": int(p.id), "new": false}, big):
		return set_up_next(on_paper) # that one comes when its wall is there
	for less: float in [1.0, 0.8, 0.62, 0.5]:
		item.big = snappedf(maxf(big * less, 1.25), 0.01) # it paints them right where they hang
		var place := order.best_spot(item, p, _m._not_on(), _m._rng)
		if not place.is_empty():
			_m._settle_on(item, place)
			_m._world.reserve(item)
			_m.job = item
			return true
		if big * less <= 1.25:
			break
	g.wait.clear() # full
	return false


func set_up_next(on_paper: Callable) -> bool:
	var g := now()
	if g.is_empty():
		return false
	_m._idea.recipe = g.wait[0]
	return set_up(on_paper)


func to_data() -> Array:
	return list.duplicate(true)


func from_data(d: Variant) -> void:
	list.clear()
	if d is Array:
		for g: Variant in d:
			if g is Dictionary and g.get("of") is String and g.of.length() < 60 and g.get("wait") is Array and g.wait.size() <= MOST and list.size() < AT_ONCE \
					and (g.get("part") is float or g.get("part") is int) and g.get("made") is float and g.get("since") is float \
					and g.wait.all(func(r: Variant) -> bool: return r is Dictionary and r.has("flat") and Design.from_recipe(Design.mended(r)).problem == ""):
				list.append(g)
