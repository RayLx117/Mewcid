class_name Drafting
extends RefCounted
## What the raccoon has seen of real buildings, and what he makes of it. He takes apart what a page, an answer or a picture shows (study.gd),
## keeps the parts, and later puts something up from them (raised.gd): what you asked for as he understood it, his own things out of two or
## three of them, changed until they are his.

const KEEPS := 12

var studies: Array[Dictionary] = []
var made: Array = []           # what he already built from
var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


# --- What he sees --------------------------------------------------------------------------------------------------------

## Everything he reads goes through here. Most of it isn't about how something is built.
func reads(title: String, said: String, liking: float) -> bool:
	return _keep(Study.read(said, title), liking, false)


func sees(picture: Image, name: String, liking: float) -> bool:
	if Pastime._match("(?i)\\b(?:architect\\w*|buildings?|facades?|towers?|ruins?|bridge|skyline|%s)\\b" % Talking.BUILDINGS).search(name) == null: # a frog isn't one, even against the sky
		return false
	var new := Study.see(picture, name)
	return not new.is_empty() and (new.parts.size() > 1 or new.parts[0].bays > 0 or new.parts[0].taper < 0.6) and _keep(new, liking, true)


func _keep(new: Dictionary, liking: float, was_picture: bool) -> bool:
	if new.is_empty() or not Gate.kind_words(new.of):
		return false
	new.of = called(new.of)
	new.liking = snappedf(liking, 0.01)
	new.seen = was_picture
	new.read = not was_picture
	for i in studies.size():
		if _same(studies[i].of, new.of):
			var old := studies[i]
			var both := new
			var has_read: bool = old.get("read", not old.get("seen", false))
			if has_read and was_picture: # read about it and seen it: now he knows it. A picture never takes away what he read
				both = Study.together(old, new)
			elif not has_read and not was_picture:
				both = Study.together(new, old)
			elif weight(old) > weight(new):
				both = old
			both.liking = new.liking
			both.seen = was_picture or old.get("seen", false)
			both.read = has_read or not was_picture
			studies[i] = both
			return true
	studies.append(new)
	if studies.size() > KEEPS:
		var least := 0
		for i in studies.size() - 1:
			if studies[i].liking - 0.4 * float(made.has(studies[i].of)) < studies[least].liking - 0.4 * float(made.has(studies[least].of)):
				least = i
		studies.remove_at(least)
	_f().feel("he took a building apart in his head", {"interest": 0.25, "joy": 0.05}, "\"%s\". I took it apart: %s. I don't need the building. I need to know how it goes." % [new.of, ", ".join(PackedStringArray(new.saw.slice(0, 3)))]
		if not new.saw.is_empty() else "I looked at \"%s\" until I knew what stands on what." % new.of)
	return true


## "Pictures of great arena architecture shape size" is about the great arena.
static func called(title: String) -> String:
	var out := Pastime._match("(?i)^(?:(?:pictures|images|photos?|videos?) of |the )+| (?:architecture|building|exterior|facade)(?: .*)?$| [-|–] .*$").sub(title.strip_edges(), "", true)
	return out if out.length() > 2 else title


## How much he knows about it.
static func weight(s: Dictionary) -> float:
	return s.parts.size() * 2.0 + s.saw.size() + (2.0 if not s.colors.is_empty() else 0.0)


static func _words(of: String) -> Array:
	return Array(Gate.plain(of).to_lower().split(" ", false)).filter(func(w: String) -> bool: return w.length() > 3 and not w in ["architecture", "building", "tower", "castle", "temple", "church", "house", "great", "from", "with", "museum", "bridge", "palace"])


## "the colosseum" is "Colosseum", and "Tower of Pisa" is "Leaning Tower of Pisa".
static func _same(a: String, b: String) -> bool:
	var x := _words(a)
	var y := _words(b)
	if x.is_empty() or y.is_empty():
		return Gate.plain(a).to_lower().trim_prefix("the ") == Gate.plain(b).to_lower().trim_prefix("the ")
	var few: Array = x if x.size() <= y.size() else y
	var many: Array = y if x.size() <= y.size() else x
	return few.all(func(w: String) -> bool: return many.any(func(v: String) -> bool: return v == w or v.length() > 5 and w.length() > 5 and v.similarity(w) > 0.82))


func known(of: String) -> Dictionary:
	for s in studies:
		if of != "" and _same(s.of, of):
			return s
	return {}


## What an order is about, if it could be one certain building somewhere: "eiffel tower", "colosseum". "" for a house for frogs.
static func named_in(r: Dictionary) -> String:
	if r.get("home") != null or r.has("part") or r.has("change") or r.has("sheet") or r.has("real") or Mega.is_order(r.get("building", "")) or Movers.is_order(r.get("building", "")) or Monument.form_of(r.get("building", "")) != "":
		return ""
	var what: String = Gate.plain(str(r.for)).to_lower()
	var kind: String = r.get("building", "")
	if what == "" or what == kind or Cards.can_make(what) or Pastime._match("(?i)\\b(?:for|about|to (?:put|keep|store))\\b").search(str(r.get("words", ""))):
		return ""
	return what if kind in ["", "house", "building"] or what.ends_with(kind) else "%s %s" % [what, kind]


## What he asks the web, so that the answer says what he needs to know.
const ASKS := ["%s architecture shape size", "%s building description dimensions", "what does the %s look like from outside"]

static func question(of: String, time := 0) -> String:
	return ASKS[time % ASKS.size()] % of


## The other way round: which building he is asking about, or "".
static func asked_about(words: String) -> String:
	for ask: String in ASKS:
		var before := ask.get_slice("%s", 0)
		var after := ask.get_slice("%s", 1)
		if words.begins_with(before) and words.ends_with(after) and words.length() > before.length() + after.length() + 2:
			return words.substr(before.length(), words.length() - before.length() - after.length())
	return ""


# --- His own ------------------------------------------------------------------------------------------------------------------

func could_begin() -> bool:
	return studies.any(func(s: Dictionary) -> bool: return not made.has(s.of) and weight(s) >= 5.0)


## Something of his own: one thing he understood, with parts of others, and changed.
func idea(manner: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var fresh := studies.filter(func(s: Dictionary) -> bool: return not made.has(s.of) and weight(s) >= 5.0)
	if fresh.is_empty():
		return {}
	var best := {}
	for i in 5: # he draws a few and builds the one he likes best
		var base: Dictionary = fresh[rng.randi() % fresh.size()]
		var others := studies.filter(func(s: Dictionary) -> bool: return s.of != base.of)
		var one := mixed(base, others, manner, rng)
		var plan := {"kind": "raised", "study": one, "manner": manner, "area": [0.0, 0.0, 26.0, 26.0]}
		one.like = _m.nerves.eye.finds(plan) + 0.5 * base.liking + 0.05 * one.took.size() + rng.randf() * 0.4
		if best.is_empty() or one.like > best.like:
			best = one
	best.erase("like")
	return best


static func mixed(base: Dictionary, others: Array, manner: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out := base.duplicate(true)
	var took := []
	var body: Dictionary = out.parts[0]
	if body.taper < 0.25 and body.net == 0.0 and body.hollow == 0.0: # one point is somebody else's idea. He stops before that, and then there's room up there
		body.taper = rng.randf_range(0.34, 0.6)
		took.append(["cut", ""])
		if rng.randf() < 0.5 and body.step == 0.0:
			body.step = 1.0
			body.levels = rng.randi_range(4, 9)
	if not others.is_empty() and rng.randf() < 0.8:
		var b: Dictionary = others[rng.randi() % others.size()]
		var other: Dictionary = b.parts[0]
		var by: float = minf(body.w, body.d) / minf(other.w, other.d)
		var tops: Array = range(1, b.parts.size()).filter(func(i: int) -> bool: return b.parts[i].at in ["top", "around", "corners"] and b.parts[i].on == 0 and not b.parts[i]["is"] in ["leg", "stairs"])
		var could := []
		if not other.hole.is_empty() and body.taper >= 0.45 and body.net == 0.0:
			could.append("walls")
		if not tops.is_empty() and body.taper >= 0.25 and body.hollow == 0.0 and out.parts.size() < Study.MOST - 2:
			could.append("top")
		if not b.colors.is_empty():
			could.append("colors")
		if other.levels > 1 and body.levels > 1 and other.levels != body.levels and body.taper >= 0.45:
			could.append("floors")
		for i in could.size(): # mixed up, the same way for the same luck
			could.append(could.pop_at(rng.randi() % could.size()))
		if took.size() == 1 and could.has("top"):
			could.erase("top")
			could.push_front("top")
		for what: String in could.slice(0, rng.randi_range(1, 2)):
			took.append([what, b.of])
			match what:
				"walls":
					for key: String in ["hole", "piers", "bays", "free"]:
						body[key] = other[key].duplicate() if other[key] is Array else other[key]
				"colors": out.colors = b.colors.duplicate()
				"floors": body.levels = other.levels
				"top":
					var gone := range(1, out.parts.size()).filter(func(i: int) -> bool: return out.parts[i].at == "top" and out.parts[i].on == 0)
					gone.reverse()
					for i: int in gone:
						Study._leave_out(out.parts, i)
					var p: Dictionary = b.parts[tops[rng.randi() % tops.size()]].duplicate(true)
					p.w *= by
					p.d *= by
					p.h = maxf(p.h * by, body.h * 0.2)
					p.on = 0
					out.parts.append(p)
	# And then his own hand: how high, how thin, how many.
	body.h *= rng.randf_range(0.8, 1.45)
	if body.taper >= 0.45:
		body.taper = clampf(body.taper + rng.randfn(0.0, 0.12), 0.5, 1.4)
		if body.twist == 0.0 and rng.randf() < 0.18:
			body.twist = rng.randf_range(-0.2, 0.2)
			took.append(["turned", ""])
	if body.n > 2 and rng.randf() < (0.2 if not took.is_empty() else 0.8):
		body.n = [3, 5, 6, 8, 0][rng.randi() % 5]
		body.d = body.w * (body.d / body.w if body.n == 0 else 1.0)
		took.append(["corners", ""])
	for p: Dictionary in out.parts.slice(1):
		if p.at in ["corners", "around"] and rng.randf() < 0.3:
			p.count = clampi(int(p.count) + rng.randi_range(-1, 3), 2, 9)
		if rng.randf() < 0.4:
			p.h *= rng.randf_range(0.75, 1.5)
		if rng.randf() < 0.5:
			p.tint = ""
	if rng.randf() < 0.55 or out.colors.is_empty():
		out.colors = manner.colors.map(func(c: Variant) -> String: return Color(str(c)).to_html(false))
		body.tint = ""
	elif took.any(func(t: Array) -> bool: return t[0] == "colors"):
		body.tint = ""
	out.took = took
	out.own = true
	return Raised.finished(out, manner) if Study.is_sound(out) else Raised.finished(base.merged({"took": [], "own": true}), manner)


# --- Up it goes ------------------------------------------------------------------------------------------------------------------

## A plan and a place for it. {} if there's no room anywhere.
func plan_for(study: Dictionary, name: String, manner: Dictionary, size := 0) -> Dictionary:
	var rng := _m._rng
	var order := _m._order
	var big := [0.75, 1.0, 1.3][clampi(size + 1, 0, 2)] as float
	for much: float in [big, big * 0.8, big * 0.62]:
		var p := order.start_garden(name, Raised.tiles(study, much), rng)
		if p.is_empty():
			continue
		var openings: Array = _m._world.buildings.openings_of(p)
		var area := Rect2(p.area[0], p.area[1], p.area[2], p.area[3])
		var plan := {"kind": "raised", "area": p.area.duplicate(), "seed": rng.randi() % 1000000, "manner": manner.duplicate(true), "openings": openings, "quirks": [], "study": study.duplicate(true),
			"faces": Blueprint.side_of(area, Vector2(openings[0][0], openings[0][1])) if not openings.is_empty() else 1}
		if Blueprint.is_sound(plan) and _m._world.buildings.could_stand(plan, []):
			return {"plan": plan, "part": p}
		order.parts.erase(p)
	return {}


static func told(plan: Dictionary) -> String:
	var s: Dictionary = plan.study
	var body: Dictionary = s.parts[0]
	var out := []
	if body.levels > 1:
		out.append("%d floors" % body.levels)
	if body.net > 0.0:
		out.append("struts one can see through")
	elif body.seats > 0.0:
		out.append("steps to sit on, all around")
	elif body.free > 0.0:
		out.append("columns instead of walls")
	elif not body.hole.is_empty() and body.hole[2] > 0.0:
		out.append("arches all the way round")
	for p: Dictionary in s.parts.slice(1, 4):
		out.append(Study._called(p).strip_edges())
	return ", ".join(PackedStringArray(out.slice(0, 4))) if not out.is_empty() else "one big idea"


## Why it looks like that. He can always say it.
static func why(study: Dictionary) -> String:
	if not study.get("own", false):
		return "I read how the real one goes: %s. The rest I had to work out." % ", ".join(PackedStringArray(study.saw.slice(0, 4)))
	var out := "It began with %s" % study.of
	for t: Array in study.get("took", []).slice(0, 3):
		out += {"walls": ", with the walls of %s" % t[1], "top": ", and on top what %s has" % t[1], "colors": ", in the colors of %s" % t[1], "floors": ", with as many floors as %s" % t[1], "turned": ", and then I turned it", "corners": ", with other corners", "cut": ", but I stopped before the top"}.get(t[0], "")
	return out + ". Now it's mine."


func to_data() -> Dictionary:
	return {"studies": studies.duplicate(true), "made": made.duplicate()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("studies") is Array:
		for s: Variant in d.studies:
			if Study.is_sound(s) and Gate.kind_words(s.of) and (s.get("liking") is float or s.get("liking") is int) and studies.size() < KEEPS:
				studies.append(s)
	if d.get("made") is Array:
		made = d.made.filter(func(n: Variant) -> bool: return n is String).slice(-30)
