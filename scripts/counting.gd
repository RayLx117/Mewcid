class_name Counting
extends RefCounted
## It reads that spiders have eight legs. So it goes to its own spider and touches one leg after the other. If the
## number is wrong it counts again, slower, from the other side. Then it puts on what is missing, or decides that this
## one is a kind with six. Works with every number of parts a page says about anything it has made.

const KINDS := ["tally"]
const STATES := ["tally"]
const GOING := ["tally_go"]
const NUMBERS := {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13, "fourteen": 14, "fifteen": 15, "sixteen": 16, "eighteen": 18, "twenty": 20}
## What stands on the ground, so it can be touched and counted.
const STANDS := ["legs", "feet", "paws", "wheels", "arms", "tentacles", "pillars", "posts", "columns", "hooves", "limbs", "stilts"]
## Numbers of these say nothing about how a thing looks.
const NOT_PARTS := " species subspecies kinds types genera families orders members years days weeks months hours minutes seconds times people names children eggs young offspring centuries metres meters feet_long miles countries states cities places sites letters syllables colors colours varieties breeds forms stages parts pieces groups goals points players teams titles ways records books films episodes seasons versions levels others degrees inches grams kilograms pounds tons tonnes dollars euros percent adults males females individuals examples meanings generations layers systems classes categories sizes senses uses "
const HAS := "(?i)\\b(?:has|have|had|with|consists? of|possess(?:es)?|bears?|stands? on|walks? on)\\s+(?:a total of |usually |typically |always |only |its |their |exactly |about )*(one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|eighteen|twenty|\\d{1,2})( pairs? of)?((?: [a-z-]+,?){0,2}?) ([a-z]{3,14}s|feet|teeth|hooves)\\b(?! (?:long|tall|high|wide|deep|old|of age))"

## The same, but further into the sentence. Only for what stands on the ground.
const HAS_LEGS := "(?i)\\b(?:has|have|had|with|possess(?:es)?)\\b[^.;:]{0,90}?[ ,](one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|eighteen|twenty|\\d{1,2})( pairs? of)?((?: [a-z-]+,?){0,2}?) (legs|feet|paws|wheels|arms|tentacles|pillars|posts|columns|hooves|limbs)\\b(?! (?:long|tall|high|wide|deep|old|of age))"
const LEGGED := "(?i)\\b(one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|eighteen|twenty|\\d{1,2})( )?-(leg|limb|arm|wheel)(?:l?ed|er)\\b"
const LENGTHS := "(?i)\\b(?:feet|foot|inch|inches|met(?:er|re)s?|cm|mm|centimet\\w+|miles?|of|and|or)\\b"

var counts := {"right": 0, "wrong": 0, "added": 0}

var _m: CatMind
var _item := {}
var _spots: Array = []        # where it touches, in the world
var _at := 0
var _round := 0
var _since := -1000.0
var _wait := 0.0


func _init(mind: CatMind) -> void:
	_m = mind


# --- Reading it ----------------------------------------------------------------------------

## {"n", "of": the word for the parts, "because": the sentence}, or {}.
static func in_text(name: String, text: String) -> Dictionary:
	var about := Bond.one(name.to_lower().get_slice(" ", name.get_slice_count(" ") - 1)) if name != "" else ""
	if about.length() < 3:
		return {}
	for line in Life.sentences(text.left(24000)):
		if line.length() > 220 or not line.containsn(about) or not Gate.kind_words(line):
			continue
		var hit := _pattern(HAS).search(line)
		if hit == null or NOT_PARTS.contains(" " + hit.get_string(4).to_lower() + " ") or _pattern(LENGTHS).search(hit.get_string(3)):
			hit = _pattern(HAS_LEGS).search(line)
		if hit == null:
			hit = _pattern(LEGGED).search(line)
		if hit == null or _pattern(LENGTHS).search(hit.get_string(3)) or line.to_lower().find(about.left(about.length() - 1)) > hit.get_start():
			continue # it says it about something else
		var said := hit.get_string(1).to_lower()
		var n: int = NUMBERS[said] if NUMBERS.has(said) else int(said)
		if hit.get_string(2) != "":
			n *= 2
		var of := hit.get_string(4).to_lower() if hit.get_group_count() > 3 else hit.get_string(3).to_lower() + "s"
		if n < 1 or n > 20 or NOT_PARTS.contains(" " + of + " ") or line.substr(0, hit.get_start()).containsn(" no ") or line.containsn("unlike"):
			continue
		return {"n": n, "of": of, "because": Gate.plain(line).left(200)}
	return {}


static func is_sound(p: Variant) -> bool:
	return p is Dictionary and (p.get("n") is int or p.get("n") is float) and is_finite(p.n) and p.n >= 1 and p.n <= 20 and p.get("of") is String and p.of.length() >= 3 and p.of.length() <= 14 and p.of.is_valid_ascii_identifier() and p.get("because") is String and p.because.length() <= 200


static var _patterns := {}

static func _pattern(how: String) -> RegEx:
	if not _patterns.has(how):
		_patterns[how] = RegEx.create_from_string(how)
	return _patterns[how]


# --- Counting ------------------------------------------------------------------------------

## Groups of cubes that touch each other on the ground: the middle of each, in cubes, going around.
static func feet_of(d: Design) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var seen := {}
	for start: Vector3i in d.cells:
		if start.y != d.low.y or seen.has(start):
			continue
		var group: Array[Vector3i] = [start]
		seen[start] = true
		var sum := Vector3.ZERO
		var i := 0
		while i < group.size():
			sum += Vector3(group[i])
			for x in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					var c: Vector3i = group[i] + Vector3i(x, 0, z)
					if d.cells.has(c) and not seen.has(c):
						seen[c] = true
						group.append(c)
			i += 1
		out.append(sum / group.size())
	var mid := Vector3.ZERO
	for p in out:
		mid += p / out.size()
	if out.size() > 4: # what it sits on in the middle isn't a leg
		out = out.filter(func(p: Vector3) -> bool: return p.distance_to(mid) > 2.0)
	out.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2(a.x - mid.x, a.z - mid.z) < atan2(b.x - mid.x, b.z - mid.z))
	return out


## The same thing with this many of them. {} if it can't be done.
static func with_more(recipe: Dictionary, n: int) -> Dictionary:
	var d := Design.from_recipe(recipe)
	var have := feet_of(d)
	if d.problem != "" or have.size() < 2 or n <= have.size() or n > have.size() + 8:
		return {}
	var mid := Vector3.ZERO
	for p in have:
		mid += p / have.size()
	var color: int = d.cells.get(Vector3i(have[0].round()), 0)
	for more in n - have.size():
		var best := {}
		var top := 0.0
		for i in 48: # the widest gap that has something above it to hang on
			var angle := i * TAU / 48.0
			var way := Vector3(sin(angle), 0, cos(angle))
			var far := 0.0
			for p in have:
				far += Vector2(p.x - mid.x, p.z - mid.z).length() / have.size()
			var foot := (mid + way * far).round()
			foot.y = d.low.y
			if absf(foot.x) > 12.0 or absf(foot.z) > 12.0:
				continue
			var gap := INF
			for p in have:
				gap = minf(gap, p.distance_to(foot))
			if gap <= maxf(top, 2.4):
				continue
			var hold := Vector3.INF
			for c: Vector3i in d.cells: # the nearest bit of it that is well off the ground
				if c.y >= d.low.y + 2 and (not hold.is_finite() or Vector3(c).distance_squared_to(foot + Vector3.UP * 5.0) < hold.distance_squared_to(foot + Vector3.UP * 5.0)):
					hold = c
			if hold.is_finite():
				top = gap
				best = {"shape": "line", "from": [hold.x, hold.y, hold.z], "to": [foot.x, foot.y, foot.z], "thick": 1, "color": color}
		if best.is_empty():
			return {}
		d._add_part(best, 1.0)
		have.append(Vector3(best.to[0], best.to[1], best.to[2]))
	var out := Design.settled(d.cells, str(recipe.get("name", "")), recipe.get("colors", []))
	if out.is_empty() or feet_of(Design.from_recipe(out)).size() != n:
		return {}
	if out.colors.is_empty():
		out.erase("colors")
	return out


# --- Doing it ------------------------------------------------------------------------------

func _to_count() -> Dictionary:
	for item: Dictionary in _m.mine():
		if item.type != "piece" or not item.has("recipe") or item.has("counted") or item.has("making") or item.has("unfinished") or item.has("lifted") or item.has("on"):
			continue
		var p: Dictionary = Cards.scraps_of(World.name_of(item)).get("parts", {})
		if not p.is_empty():
			return item
	return {}


func wish(w: Dictionary) -> void:
	if _m.job.is_empty() and _m.feelings.age - _since > 150.0 and not _to_count().is_empty():
		w.tally = 3.0 + 1.5 * _m.feelings.now.interest + 1.0 * _m.feelings.who.tidy


func start(_what: String) -> bool:
	_item = _to_count()
	if _item.is_empty():
		return false
	_since = _m.feelings.age
	_round = 0
	_m._think_of([_m._shape_of(_item)])
	_m.doing = "tally_go"
	_m._go(_m._in_front_of(_item))
	return true


func _part() -> Dictionary:
	return Cards.scraps_of(World.name_of(_item)).get("parts", {})


func _is_there() -> bool:
	return not _item.is_empty() and is_same(_m._world.by_id(int(_item.get("id", -1))), _item) and _item.has("recipe") and not _part().is_empty() and not _item.has("lifted")


func next(doing: String) -> void:
	if not _is_there():
		_stop()
		return
	if doing == "tally_go":
		_m.thought.forget()
		var d := World.design_of(_item.recipe)
		_spots = []
		if STANDS.has(_part().of):
			var turned := Basis(Vector3.UP, int(_item.turn) * PI * 0.5)
			for p in feet_of(d):
				var local := (p - Vector3(d.low) + Vector3.ONE * 0.5 - Vector3(d.size.x, 0, d.size.z) * 0.5) * Design.CUBE
				_spots.append(Vector3(_item.at[0], _item.get("podium", 0.0), _item.at[1]) + turned * local)
		_at = 0
		_wait = 0.9
		_m._be("tally", 3.0 if _spots.is_empty() else 1.5 + _spots.size() * _beat())
	elif doing == "tally":
		_done()


func _beat() -> float:
	return (0.75 if _round == 0 else 1.2) * (0.75 if _m.whose == "raccoon" else 1.0)


func tick(delta: float) -> void:
	if _m.doing != "tally" or _at >= _spots.size():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _beat()
	_m.cat.tap()
	_m._world.sounds.note(_spots[_at], Sounds.voice_of(_item), Sounds.in_scale(_at), 0.0, 0.7)
	_at += 1


## The one it touches.
func look_at() -> Vector3:
	if _spots.is_empty():
		return Vector3(_item.at[0], 0.8 + 0.5 * sin(_m.feelings.age * 1.7), _item.at[1]) if not _item.is_empty() else Vector3.INF
	return _spots[clampi(_at, 0, _spots.size() - 1)]


func _stop() -> void:
	_item = {}
	_spots = []
	_m._rest()


func _done() -> void:
	var f := _m.feelings
	var p := _part()
	var n := int(p.n)
	var got := _spots.size()
	var name := World.name_of(_item)
	var it := Feelings.the(name)
	if _spots.is_empty(): # nothing it can touch: it only went around and looked
		_item.counted = [n, p.of, 0]
		_m.feelings.feel("it looked for something it read about", {"interest": 0.1}, "%s should have %s %s. I looked, and I'm not sure about mine." % [Senses._first(it), _word(n), p.of])
		_stop()
		return
	if got == n:
		counts.right += 1
		_item.counted = [n, p.of, got]
		_item.fondness = minf(_item.fondness + 0.1, 1.0)
		_m.cat.hop = 0.8
		f.feel("%s has all of them" % it, {"calm": 0.18, "joy": 0.1, "pride": 0.1}, "It said %s has %s %s. I counted mine. %s. It's right.|%s %s. I counted them. I like it when it's true." % [Feelings.a(name), _word(n), p.of, Senses._first(_word(got)), Senses._first(_word(got)), p.of])
		f.say(_word(got) + "! all there.|all there!", "happy", 0.75)
		_stop()
		return
	if got == 1 and n > 2: # one big lump: it can't see them
		_item.counted = [n, p.of, 0]
		f.write("It said %s has %s %s. I can't see them on mine. It must be sitting on them." % [Feelings.a(name), _word(n), p.of])
		_stop()
		return
	if _round == 0: # that can't be. Again, from the other side, slower
		_round = 1
		f.say(_word(got) + "? that's not right.|wait, i'll count again.", "surprise", 0.8)
		_m.doing = "tally_go"
		var area := World.area_of(_item)
		var away := (area.get_center() - _m._here()).normalized() * (maxf(area.size.x, area.size.y) * 0.5 + 1.2)
		_m._go(_m._world.ground.nearest_free(area.get_center() + away))
		return
	counts.wrong += 1
	_item.counted = [n, p.of, got]
	f.feel("%s has the wrong number" % it, {"calm": -0.08, "interest": 0.22}, "It said %s has %s %s. I counted mine twice. %s." % [Feelings.a(name), _word(n), p.of, Senses._first(_word(got))])
	var more := with_more(_item.recipe, n) if n > got and _m._rng.randf() < 0.75 + 0.2 * f.who.tidy and not Life.is_alive(_item) else {}
	var item := _item
	if not more.is_empty():
		var had: String = _word(n - got)
		if _m._settling._make_job_of(item, more, World.design_of(more).order.size() * 7 / 10):
			counts.added += 1
			item.hope = 0.7
			f.write("So I'm putting on %s more." % had)
			f.say("wait, i can fix it!", "idea", 0.8)
			_item = {}
			_spots = []
			_m._go_to_work()
			return
	f.write(("Maybe this one is a kind with %s. Then it's the only one." % _word(got)) if _m.whose == "cat" else "%s is a perfectly good number of %s." % [Senses._first(_word(got)), p.of])
	item.fondness = minf(item.fondness + 0.12, 1.0)
	_stop()


static func _word(n: int) -> String:
	for w: String in NUMBERS:
		if NUMBERS[w] == n:
			return w
	return str(n)
