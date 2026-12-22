class_name Architect
extends RefCounted
## The raccoon's trade: he builds. Houses around the places that are here, rooms the cat asks him for, second floors with stairs,
## arches over the carpets, doorways where a new way comes in, and pedestals for small things that stand in the middle of a room.
## How he builds comes from what he reads and sees (see manner.gd). How he goes about it is his own: he measures twice, he changes
## his mind over the drawing, he takes breaks on his pile, he knocks on every wall, and he cuts a ribbon.
## The cat has one of these, too: it asks for rooms, looks into new ones, and goes upstairs.

const HIS := ["build", "study", "pedestal", "upstairs"]
const ITS := ["ask_room", "look_in", "upstairs"]
const KINDS := ["build", "study", "pedestal", "upstairs", "ask_room", "look_in"]
const STATES := ["measure", "sketch", "permit", "clear", "raise", "stand_back", "tea", "knock", "ribbon", "carve", "up", "ask_room", "look_in"]
const GOING := ["measure_out", "sketch_go", "permit_go", "raise_go", "tea_go", "knock_go", "ribbon_go", "carve_go", "up_go", "ask_room_go", "look_in_go"]
const HATS := ["measure", "sketch", "clear", "raise", "stand_back", "tea", "knock", "measure_out", "sketch_go", "raise_go", "tea_go", "knock_go"]
const EVERY := 0.2             # seconds from one block to the next
const KEEPS := 24              # manners he remembers
const LOOKS_UP := ["architecture", "famous buildings", "strange houses", "roofs of the world", "how are arches built", "staircase", "castle", "lighthouse", "treehouse", "bridge", "japanese house", "windmill", "observatory", "greenhouse", "timber frame", "dome", "courtyard house", "tiny house", "spiral staircase", "city plan", "garden design", "vernacular architecture"]

var manner := {}              # how he builds these days
var learned: Array = []       # what he took from pages and pictures: see Manner.read, the latest last
var habits: Array = []        # quirks that are in nearly everything he builds
var counts := {}              # for the checks
var built := 0

var _m: CatMind
var _since := {}
var _b := {}                  # the building this is about
var _round := 0
var _again := false           # measures the same side once more
var _batch := 0
var _wait := 0.0
var _spot := Vector3.INF      # what it looks at
var _item := {}
var _asks := ""
var _ordered := {}            # what you said when you asked for it
var _changed_mind := false
var _climb := 0.0
var _top := 0.0
var _path := PackedVector3Array()
var _waits_there := 0.0
var _tapped := 0.0
var _flaw := -1
var _tries := 0


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


func _his() -> bool:
	return _m.whose == "raccoon"


func _all() -> Buildings:
	return _m._world.buildings


func _ago(kind: String) -> float:
	return _f().age - _since.get(kind, -1e5 if kind != "ask_room" else 0.0)


## He was born with this. Every raccoon has other habits.
func _wake() -> void:
	if not manner.is_empty():
		return
	manner = Manner.born(_m._rng)
	var all := Blueprint.QUIRKS.duplicate()
	for i in 2:
		habits.append(all.pop_at(_m._rng.randi() % all.size()))


# --- What he wants to do -------------------------------------------------------------------

func wish(w: Dictionary) -> void:
	var f := _f()
	var up := func(v: float) -> float: return maxf(v, 0.0)
	if _his():
		_wake()
		var site := _all().unfinished()
		var full: bool = _m._world.strain.is_full
		var sum := 0.0
		for v: float in w.values():
			sum += v
		if not site.is_empty(): # half a house doesn't let him go
			w.build = sum * (0.3 if _ago("rest") < 90.0 else 0.75)
		elif not full and _ago("build") > 240.0 and not _next_job(true).is_empty():
			w.build = sum * (0.8 if not _all().requests.is_empty() else 0.28) * clampf(_ago("build") / 900.0, 0.2, 1.4)
		if _m._can_surf() and _ago("study") > 700.0:
			w.study = 3.0 * (1.0 + 0.5 * f.who.open) * clampf(_ago("study") / 1800.0, 0.5, 1.6)
		if _ago("pedestal") > 200.0 and not _needs_pedestal().is_empty():
			w.pedestal = 5.0
	else:
		if _m._world.friend == null:
			return
		if _ago("ask_room") > 1500.0 and _wants_a_room() != "":
			w.ask_room = 5.0 * (0.6 + _m.craze.heat()) * up.call(0.8 + 0.4 * f.them.trust - f.them.hurt)
		if _ago("look_in") > 300.0 and not _unseen().is_empty():
			w.look_in = 2.6 * up.call(0.7 + 0.6 * f.who.open + 0.3 * f.now.interest)
	if _ago("upstairs") > 900.0 and not _with_stairs().is_empty():
		w.upstairs = 2.2 * up.call(0.7 + 0.4 * f.who.bold + 0.3 * f.now.calm)


## False if it comes to nothing.
func start(what: String) -> bool:
	_since[what] = _f().age
	var ok := false
	match what:
		"build": ok = _go_on()
		"study":
			_m.go_surfing(to_look_up())
			ok = true
		"pedestal":
			_item = _needs_pedestal()
			if not _item.is_empty():
				_go("carve_go", _m._in_front_of(_item))
				ok = true
		"upstairs":
			_b = _with_stairs()
			ok = not _b.is_empty() and _head_up()
		"ask_room":
			_asks = _wants_a_room()
			var o := _m._world.other_of(_m.whose)
			if _asks != "" and o:
				_go("ask_room_go", _near(o._here(), 1.7))
				ok = true
		"look_in":
			_b = _unseen()
			if not _b.is_empty():
				var c := Blueprint.area_of(_b.plan).get_center()
				_go("look_in_go", _m._world.ground.nearest_free(c + Vector2(_m._rng.randf_range(-1.5, 1.5), _m._rng.randf_range(-1.5, 1.5))))
				ok = true
	if ok:
		counts[what] = counts.get(what, 0) + 1
	return ok


func _go(state: String, to: Vector2) -> void:
	_m.doing = state
	_m._go(_m._world.ground.nearest_free(to))


func _near(p: Vector2, far: float) -> Vector2:
	var off := _m._here() - p
	return p + (off.normalized() if off.length() > 0.1 else Vector2.RIGHT) * far


# --- Reading and looking -------------------------------------------------------------------

## What he types at the computer when it is about his trade.
func to_look_up() -> String:
	var about: Array = []
	for r in _all().requests:
		about.append("%s architecture" % (r.building if r.get("building", "") != "" else r.for))
	for m: Dictionary in learned.slice(-6):
		about.append("%s building" % m.name)
	about.append_array(LOOKS_UP)
	if _m.craze.of() != "":
		about.append("house shaped like %s" % Feelings.a(_m.craze.of()))
	return about[_m._rng.randi() % mini(about.size(), 30)]


## Any page can teach him something about building, if it speaks of it.
func read(title: String, said: String, liking: float) -> bool:
	var new := Manner.read(said, title)
	if not _his() or new.is_empty() or (new.size() < 4 and liking < 0.6): # only a word in passing
		return false
	return _keep(new, liking)


## And so can a picture.
func see(picture: Image, title: String, liking: float) -> bool:
	if not _his():
		return false
	var new := Manner.see(picture, title)
	return not new.is_empty() and _keep(new, liking)


func _keep(new: Dictionary, liking: float) -> bool:
	_wake()
	new.liking = liking
	learned = learned.filter(func(m: Dictionary) -> bool: return m.name != new.name)
	learned.append(new)
	if learned.size() > KEEPS:
		learned.pop_front()
	manner = Manner.with(manner, new, 0.2 + 0.4 * liking, _m._rng)
	var word: String = new.why.get("roof", new.why.values()[0] if not new.why.is_empty() else "")
	_f().feel("he found another way to build", {"interest": 0.25, "joy": 0.1}, "\"%s\". It said %s. I'm going to try that on the next one.|I read about \"%s\" and now I look at my walls differently. It was the part about %s." % [new.name, word, new.name, word])
	return true


## How the next one will look: his own way, and one or two things he learned.
func _manner_for(what: String) -> Dictionary:
	var m := manner
	if not learned.is_empty():
		var pick: Dictionary = learned[_m._rng.randi() % learned.size()]
		for one: Dictionary in learned: # something that is about what this is for
			if what != "" and Cards.related(one.name, what) > 0.5:
				pick = one
		m = Manner.with(m, pick, _m._rng.randf_range(0.55, 1.0), _m._rng)
	else:
		var other := Manner.born(_m._rng) # he plays around with it
		other.erase("colors")
		m = Manner.with(m, other, 0.5, _m._rng)
	if what != "" and Cards.can_make(what): # and it takes a little of the color of what it is for
		var c := Design.colors_of(Cards.recipe(what))
		m.colors[3] = Manner.quiet(c[0]).to_html(false)
		m.colors[2] = Color(str(m.colors[2])).lerp(Manner.quiet(c[1]), 0.45).to_html(false)
	return m


# --- What to build next --------------------------------------------------------------------

## The most useful thing: a doorway where a way comes in, what somebody asked for, a house for a place that has none,
## arches for a carpet, a second floor. only_look: just whether there is anything.
func _next_job(only_look := false) -> Dictionary:
	var world := _m._world
	var all := _all()
	for b in all.done():
		if b.has("part") and _new_ways(b).size() > 0:
			return {"what": "doorway", "b": b}
	if all.list.size() >= Buildings.MOST:
		return {}
	for r in all.requests:
		return {"what": "room", "request": r}
	var bare := []
	for p in world.order.parts:
		if p.kind == "things" and all.of_part(int(p.id)).is_empty() and _f().age - p.get("no_house", -1e5) > 2500.0:
			var n := world.order.members(p).size()
			if n >= 2 or (n == 1 and _f().age - p.born > 500.0):
				bare.append([n + (2.0 if Order.keeper_of(p) == "raccoon" else 0.0), p])
	if all.list.is_empty() and _f().age > 40.0: # a builder needs a workshop before anything else
		return {"what": "workshop"}
	var plain := []
	for h in world.halls.list:
		if not h.runs.is_empty() and h.laid >= Halls.long_of(h) - 0.1 and Halls.long_of(h) > 6.0 and _f().age - h.get("no_arches", -1e5) > 1500.0 and all.of_hall(int(h.id)).is_empty():
			plain.append(h)
	if only_look:
		return {"what": "?"} if not bare.is_empty() or not plain.is_empty() or not _could_have_loft().is_empty() else {}
	bare.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var could := []
	for i in mini(bare.size(), 2):
		could.append_array([{"what": "house", "part": bare[i][1]}, {"what": "house", "part": bare[i][1]}])
	if not plain.is_empty():
		could.append({"what": "arches", "hall": plain[_m._rng.randi() % plain.size()]})
	var loft := _could_have_loft()
	if not loft.is_empty() and (could.is_empty() or _m._rng.randf() < 0.3):
		could.append({"what": "loft", "b": loft})
	return could[_m._rng.randi() % could.size()] if not could.is_empty() else {}


func _could_have_loft() -> Dictionary:
	for b in _all().done():
		if b.has("part") and b.plan.get("loft", {}).is_empty() and not b.has("no_loft") and b.plan.sort in ["house", "studio"] and _f().age - b.get("changed", b.born) > 1800.0:
			return b
	return {}


## Ways into a place that end at a wall.
func _new_ways(b: Dictionary) -> Array:
	var p := _m._world.order.part(int(b.part))
	return _all().openings_of(p).filter(func(o: Array) -> bool: return not b.plan.openings.any(func(k: Array) -> bool: return absf(k[0] - o[0]) + absf(k[1] - o[1]) < 0.3)) if not p.is_empty() else []


## Takes up the site there is, or begins a new one.
func _go_on() -> bool:
	_b = _all().unfinished()
	_flaw = -1
	if _b.is_empty() and not _all().requests.is_empty() and _m._can_surf():
		var r: Dictionary = _all().requests[0]
		if r.by == "you" and not r.has("looked"): # he looks at some real ones first
			r.looked = true
			_since.build = _f().age - 400.0
			_m.go_surfing("%s architecture" % (r.building if r.get("building", "") != "" else r.for))
			return true
	if _b.is_empty():
		var job := _next_job()
		if job.is_empty() or not _begin(job):
			return false
	_tries = 0
	match _b.phase:
		"survey":
			_round = int(_b.stakes)
			_to_corner()
		"drawing": _to_the_drawing()
		"work": _to_work()
		"inspect":
			_round = 0
			_knock_on()
		"open": _to_the_ribbon()
	return true


func _begin(job: Dictionary) -> bool:
	var world := _m._world
	var all := _all()
	var rng := _m._rng
	var f := _f()
	match job.what:
		"doorway":
			_b = job.b
			var plan: Dictionary = _b.plan.duplicate(true)
			plan.openings = all.openings_of(world.order.part(int(_b.part)))
			if plan.get("loft", {}).is_empty() == false and not _stairs_stay_free(plan):
				plan.loft = {}
			_b.why = "doorway"
			all.change(_b, plan)
			_b.phase = "work"
			all.shown(_b).site.fence_off()
			f.feel("a new way ends at one of his walls", {"interest": 0.15}, "A new way runs straight into my wall. The wall is wrong, not the way. I'll cut a door.")
			return true
		"room":
			var r: Dictionary = job.request
			all.requests.erase(r)
			var order: Order = world.mind._order if r.by == "cat" else _m._order
			var p := order.start_room(r.for, rng)
			if p.is_empty():
				return false
			if r.get("building", "") != "" and not r.building in ["room", "house", "building", "home"]:
				p.name = Gate.cut("the %s" % r.building if r.for == r.building else "%s %s" % [r.for, r.building], 22)
			_ordered = r
			_b = _new_house(p, r.for, r.by)
			_ordered = {}
			return not _b.is_empty()
		"workshop":
			var p := _m._order.start_room("building", rng)
			if p.is_empty():
				return false
			p.name = ["the workshop", "site office", "the drawing room", "head builder"][rng.randi() % 4]
			p.erase("for")
			_b = _new_house(p, "", "")
			return not _b.is_empty()
		"house":
			_b = _new_house(job.part, _what_it_is_about(job.part), "")
			return not _b.is_empty()
		"loft":
			_b = job.b
			var plan: Dictionary = _b.plan.duplicate(true)
			_b.changed = f.age
			if not all.add_loft(plan, world.order.part(int(_b.part)), rng):
				_b.no_loft = true
				return false
			_b.why = "loft"
			all.change(_b, plan)
			f.feel("he wants to build higher", {"interest": 0.25, "joy": 0.08}, "\"%s\" has so much air in it. There could be a second floor in there. With stairs." % _b.name)
			return true
		"arches":
			var h: Dictionary = job.hall
			var plan := all.plan_arcade(h, _manner_for(""), rng)
			if plan.is_empty() or not all.could_stand(plan, []):
				h.no_arches = f.age
				return false
			_b = all.begin(plan, {"hall": int(h.id), "name": "the way to %s" % world.halls.goes_to(h), "why": "arches"})
			_b.phase = "drawing"
			f.feel("everybody walks there", {"interest": 0.2}, "I counted. Everybody walks to %s this way. A street like that needs arches." % world.halls.goes_to(h))
			return true
	return false


func _stairs_stay_free(plan: Dictionary) -> bool:
	var up := Blueprint.stair_area(plan)
	return not plan.openings.any(func(o: Array) -> bool: return up.grow(1.6).has_point(Vector2(o[0], o[1])))


## A place's middle piece, or whatever most of it is about.
func _what_it_is_about(p: Dictionary) -> String:
	if p.has("for"):
		return p.for
	var best := {}
	for item in _m._world.order.members(p):
		if item.type == "piece" and Cards.can_make(World.name_of(item)) and (best.is_empty() or item.fondness > best.fondness):
			best = item
	return World.name_of(best) if not best.is_empty() else ""


func _new_house(p: Dictionary, about: String, by: String) -> Dictionary:
	var all := _all()
	var rng := _m._rng
	var plan := _draw_house(p, about, by != "" and (rng.randf() < 0.55 or _ordered.get("building", "") in ["tower", "castle", "palace", "library", "mansion", "observatory", "skyscraper"]))
	if plan.is_empty():
		p.no_house = _f().age
		return {}
	var b := all.begin(plan, {"part": int(p.id), "name": p.name, "for": about, "wished": by, "words": _ordered.get("words", ""), "building": _ordered.get("building", "")})
	_changed_mind = false
	_since.site = _f().age
	_f().feel("he found his next building", {"interest": 0.25, "joy": 0.1}, ("The cat wants a room for %s. I know exactly how. No I don't. But I will.|A room for %s! I've been waiting for somebody to ask." % [about, about]) if by == "cat" else ("%s asked for a room for %s. A real order!" % [Senses._first(_f().your_name()), about] if by == "you" else "\"%s\" stands out in the open like a table in a field. It needs walls.|There's no roof over \"%s\". That can't stay like that." % [p.name, p.name]))
	return b


## Tries a few until one fits. Nothing if none does.
func _draw_house(p: Dictionary, about: String, high := false) -> Dictionary:
	var all := _all()
	var rng := _m._rng
	var old: Array = all.old_walls(p).map(func(i: Dictionary) -> Rect2: return World.area_of(i))
	for i in 4:
		var quirks: Array = habits.filter(func(_q: String) -> bool: return rng.randf() < 0.75)
		var other: String = Blueprint.QUIRKS[rng.randi() % Blueprint.QUIRKS.size()]
		if not quirks.has(other) and rng.randf() < 0.6:
			quirks.append(other)
		var m := _manner_for(about)
		if _ordered.get("words", "") != "": # the way you said it
			var asked := Manner.read(_ordered.words, _ordered.building)
			if not asked.is_empty():
				m = Manner.with(m, asked, 1.0, rng)
		var plan := all.plan_house(p, m, rng, "house" if (high or not _ordered.is_empty()) and i < 3 else ("pavilion" if i == 3 else ""), quirks)
		if (high or rng.randf() < 0.35) and plan.sort in ["house", "studio"] and i < 3:
			all.add_loft(plan, p, rng)
		if not all.could_stand(plan, old):
			continue
		if about != "" and Cards.can_make(about):
			var recipe := Cards.recipe(about)
			var colors: Array[Color] = Design.colors_of(recipe)
			if not colors.is_empty():
				Blueprint.picture(plan, recipe, colors)
				plan.thing = about
		return plan
	return {}


# --- Step by step --------------------------------------------------------------------------

func next(doing: String) -> void:
	match doing:
		"measure_out": _m._be("measure", _m._rng.randf_range(1.2, 2.2))
		"measure": _put_a_stake()
		"permit_go": _m._be("permit", 4.5)
		"permit": _was_answered()
		"sketch_go": _begin_drawing()
		"sketch": _drawn()
		"clear": _to_work()
		"raise_go":
			_batch = 0
			_m._be("raise", 60.0)
		"raise": _to_work()
		"stand_back": _to_work()
		"tea_go":
			_m._be("tea", _m._rng.randf_range(9.0, 16.0))
			_f().feel("he took a break", {"calm": 0.25, "energy": 0.1}, "I sat on my blocks and looked at it. That's half of building.|Break. The wall can wait. Walls are good at that." if _m.senses.ready_for("took a break", 900.0) else "")
		"tea": _to_work()
		"knock_go": _m._be("knock", 2.4)
		"knock": _heard_it()
		"ribbon_go":
			_m._be("ribbon", 40.0)
			_spot = Vector3.INF
			_f().say("it's done. it's done!|come and see.|ta-da.", "happy", 0.95)
		"ribbon": _cut(_m.whose)
		"carve_go": _m._be("carve", 7.0)
		"carve": _carved()
		"up_go":
			_climb = 0.0
			_top = 0.0
			_waits_there = -1.0
			_m._be("up", 120.0)
		"up": _down_again()
		"ask_room_go": _ask()
		"ask_room": _m._rest()
		"look_in_go": _look_around()
		"look_in": _seen_enough()
		_: _m._rest()


## He can't get to where he wanted to go. Then from here: a builder has long arms and a loud voice.
func blocked() -> void:
	match _m.doing:
		"measure_out", "sketch_go", "permit_go", "raise_go", "tea_go", "knock_go", "ribbon_go", "carve_go": next(_m.doing)
		_: _m._rest()


## Something else came up. Whatever he was in the middle of stays as it is.
func stop() -> void:
	_m.cat.level = 0.0


func _plan() -> Dictionary:
	return Buildings.plan_of(_b)


func _area() -> Rect2:
	return Blueprint.area_of(_plan())


# 1. He walks around it and puts a stake in every corner. One side he always measures twice.
func _to_corner() -> void:
	if _round >= 4:
		_b.phase = "drawing"
		var o := _m._world.other_of(_m.whose)
		if o and _b.get("wished", "") == "" and Order.keeper_of(_m._world.order.part(int(_b.get("part", -1)))) == "cat" and o.doing != "sleep":
			_go("permit_go", _near(o._here(), 1.6)) # it's the cat's place, so he asks
			return
		_to_the_drawing()
		return
	var a := _area()
	var c: Vector2 = [a.end, Vector2(a.position.x, a.end.y), a.position, Vector2(a.end.x, a.position.y)][_round]
	_go("measure_out", c + (c - a.get_center()).normalized() * 0.9)
	_spot = Vector3(c.x, 0.3, c.y)


func _put_a_stake() -> void:
	if _again:
		_again = false
		_f().say("%d. still %d." % [_paces(), _paces()], "idea", 0.75)
	elif _round == 2:
		_again = true
		_f().say("%d steps." % _paces(), "idea", 0.75)
		_m._be("measure", 2.0)
		return
	_round += 1
	_b.stakes = _round
	_m.cat.tap()
	_m._world.sounds.cube(_spot)
	var s := _all().shown(_b)
	if s and s.site:
		s.site.show_stakes(_round)
	if not _all().list.has(_b):
		_m._rest()
		return
	_to_corner()


func _paces() -> int:
	return roundi(maxf(_area().size.x, _area().size.y) / 0.7)


# 2. If it is around something of the cat's, he asks first.
func _was_answered() -> void:
	var o := _m._world.other_of(_m.whose)
	if o == null:
		_to_the_drawing()
		return
	var yes: bool = o.feelings.them.hurt < 0.4 and (o.feelings.them.trust > -0.2 or _m._rng.randf() < 0.6)
	if yes:
		o.feelings.feel("the raccoon asked before he built", {"them.trust": 0.08, "interest": 0.1}, "He wants to put walls around \"%s\". He asked first. I said the middle stays open.|He asked if \"%s\" may have a roof. It may." % [_b.name, _b.name])
		o.feelings.say("yes. but the door stays.|walls are fine.", "happy", 0.8)
		_f().feel("the cat said yes", {"joy": 0.12, "them.liking": 0.05}, "")
		_to_the_drawing()
	else:
		o.feelings.say("no. not that one.", "scared", 0.9)
		_f().feel("the cat said no", {"joy": -0.1}, "The cat doesn't want walls there. I pulled my stakes out again. I'll ask another time.")
		var p := _m._world.order.part(int(_b.get("part", -1)))
		if not p.is_empty():
			p.no_house = _f().age
		_all().give_up(_b)
		_m._rest()


# 3. A drawing on the ground, line by line, while the idea of it stands in the air. Sometimes he changes his mind over it.
func _to_the_drawing() -> void:
	_b.phase = "drawing"
	var out := _outside()
	_go("sketch_go", out)


## In front of the door, or beside the first arch.
func _outside() -> Vector2:
	var plan := _plan()
	if plan.kind == "arcade":
		var a: Array = Blueprint.arches(plan)[0]
		return a[0] + a[1].orthogonal() * (plan.wide * 0.5 + 1.6)
	var p := Vector2(plan.openings[0][0], plan.openings[0][1])
	var d := (p - _area().get_center()).normalized().round()
	return p + d * 2.4 + d.orthogonal() * 1.2


func _begin_drawing() -> void:
	var s := _all().shown(_b)
	if s == null:
		_m._rest()
		return
	if not s._idea:
		_all().rethink(_b, _b.next)
	_batch = 0
	_m._be("sketch", _m._rng.randf_range(11.0, 16.0))
	var to := (_area().get_center() - _m._here()).normalized()
	var at := _m._here() + to * 1.35
	_spot = Vector3(at.x, 0.0, at.y)
	_top = atan2(-to.x, -to.y)


func _drawn() -> void:
	var p := _m._world.order.part(int(_b.get("part", -1)))
	if not _changed_mind and _b.plan.is_empty() and not p.is_empty() and _m._rng.randf() < 0.3:
		_changed_mind = true
		_ordered = _b if _b.get("words", "") != "" else {}
		var plan := _draw_house(p, _b.for, not _b.next.get("loft", {}).is_empty())
		_ordered = {}
		if not plan.is_empty():
			counts.changed_mind = counts.get("changed_mind", 0) + 1
			_f().feel("he changed his mind over the drawing", {"interest": 0.12}, "No. That roof looked like a hat somebody sat on. I drew it again, with %s." % Manner.told(plan.manner).get_slice(" and ", 0))
			_f().say("no no no. again.", "idea", 0.8)
			_all().rethink(_b, plan)
			_begin_drawing()
			return
	var s := _all().shown(_b)
	if s:
		s.show_idea(0.0)
		if s.site:
			s.site.roll_up()
			s.site.fence_off()
	_b.phase = "work"
	_f().write("The drawing is done. \"%s\" gets %s." % [_b.name, Manner.told(_plan().manner)])
	if _b.plan.is_empty() and not p.is_empty() and _clear(p):
		_m._be("clear", 3.0)
		return
	_to_work()


## The old walls and fences go, and the sign moves out of the doorway.
func _clear(p: Dictionary) -> bool:
	var world := _m._world
	var old := _all().old_walls(p)
	for item in old:
		if not world.minds().any(func(m: CatMind) -> bool: return m.is_busy_with(item)):
			world.forget(item)
	_move_sign(p)
	if not old.is_empty():
		_f().say("this can go.", "idea", 0.6)
	return not old.is_empty()


func _move_sign(p: Dictionary) -> void:
	var world := _m._world
	for item in world.order.furnishings(p, "sign"):
		if world.minds().any(func(m: CatMind) -> bool: return m.is_busy_with(item)):
			continue
		var out := (Order.door(p) - Order.area(p).get_center()).normalized().round()
		var at := Order.door(p) - out * 0.28 + out.orthogonal() * -2.42
		var node := world.lift(item)
		item.at = [snappedf(at.x, 0.01), snappedf(at.y, 0.01)]
		item.turn = World.turn_toward(at, at + out * 9.0)
		world.ground.add(World.area_of(item), false, 0.1)
		node.transform = World.rest_of(item)
		world.tiles.add(item, node)


# 4. Block by block. He goes where the next one belongs.
func _to_work() -> void:
	if not _all().list.has(_b) or not _b.has("next"):
		_m._rest()
		return
	var s := _all().shown(_b)
	if s.site:
		s.site.fence_off()
	if s.left() <= 0:
		_b.phase = "inspect"
		_round = 0
		_knock_on()
		return
	if _b.step >= s.gone and not s.is_solid_for(_b.next):
		if not _nobody_in_the_way(s):
			_tries += 1
			if _tries > 4:
				_since.rest = _f().age
				_m._rest() # later, then
				return
			if _tries == 1:
				_f().say("mind the wall.|you're standing in my wall.", "idea", 0.9)
			_m._be("stand_back", 4.0)
			return
		s.make_solid(_b.next)
	var stage := s.stage()
	if stage >= 5 and s.site and _b.step >= s.gone:
		s.site.raise_crane()
	var to := s.next_spot()
	var spot := Vector2(to.x, to.z)
	if stage >= 5: # from out here he sees what the crane does
		var c := _area().get_center()
		spot = c + (_m._here() - c).normalized().rotated(_m._rng.randf_range(-0.6, 0.6)) * (_area().size.length() * 0.5 + 1.0)
	elif _m._here().distance_to(spot) < 5.0:
		_batch = 0
		_m._be("raise", 60.0)
		return
	spot = _m._world.ground.nearest_free(spot)
	if _m._world.ground.path(_m._here(), spot).is_empty():
		_batch = 0
		_m._be("raise", 60.0) # he throws them from here
		return
	_go("raise_go", spot)


func _nobody_in_the_way(s: Buildings.Shown) -> bool:
	var there: Array[Vector2] = _m._others()
	return not Blueprint.solids(_b.next).any(func(r: Rect2) -> bool: return there.any(func(p: Vector2) -> bool: return r.grow(0.72).has_point(p)))


func _raise(delta: float) -> void:
	var s := _all().shown(_b)
	if s == null or not _b.has("next"):
		_m._rest()
		return
	_wait -= delta * _m._look.walk
	_tapped -= delta
	if _tapped <= 0.0:
		_tapped = 0.55
		_m.cat.tap()
	while _wait <= 0.0 and s.left() > 0:
		_wait += EVERY
		var stage := s.stage()
		var there := s.next_spot()
		_spot = there
		var down: bool = _b.step < s.gone
		var from: Vector3 = _m.cat.position + Vector3(0, 1.2, 0)
		if s.site and s.site.crane_tip().is_finite() and stage >= 5 and not down:
			from = s.site.crane_tip()
		elif s.pile.is_finite():
			from = Vector3(s.pile.x, 0.6, s.pile.y)
		s.do_one(from)
		_batch += 1
		if _batch % 3 == 0:
			_m._world.sounds.cube(there)
		if s.site:
			s.site.set_left(float(s.left()) / maxf(s.todo.size(), 1.0))
		if s.left() <= 0:
			_m._be("stand_back", 2.0)
			return
		if _b.step == s.gone: # the old part is down
			_m._be("stand_back", 1.0)
			return
		if s.stage() != stage and _b.step > s.gone:
			_part_is_done(stage)
			return
		var far := _m._here().distance_to(Vector2(s.next_spot().x, s.next_spot().z))
		if _batch >= 46 or (_batch > 8 and far > 7.5 and s.stage() < 5):
			_m._be("stand_back", 0.2)
			return


## A part of it stands. He steps back, says something, or takes a break. Sometimes that's enough for now.
func _part_is_done(stage: int) -> void:
	var f := _f()
	var r := _m._rng
	match stage:
		1: f.feel("the frame stands", {"pride": 0.08}, "The frame of \"%s\" stands. You can walk through all the walls. For now." % _b.name)
		2: f.feel("the walls are up", {"pride": 0.1, "calm": 0.05}, "All the walls of \"%s\" are up. It's quieter in there already." % _b.name)
		4: f.feel("there are stairs", {"pride": 0.12, "joy": 0.08}, "There are stairs now. I went up and down twice to be sure they do both.")
		5: f.feel("the roof is on", {"pride": 0.12, "joy": 0.1}, "The roof is on. Now it's a building and not a fence.")
	if r.randf() < 0.3 and _all().shown(_b).pile.is_finite():
		_go("tea_go", _near(_all().shown(_b).pile, 1.3))
	elif r.randf() < 0.14:
		_since.rest = f.age
		f.write("Enough for now. It won't run away. It has a foundation.")
		_m._rest()
	else:
		_m._be("stand_back", r.randf_range(2.0, 4.0))


# 5. He goes around and knocks on everything. Something is always not straight.
func _knock_on() -> void:
	var s := _all().shown(_b)
	if s and s.site and _round == 0:
		s.site.take_down()
	if _round >= 3 or _plan().kind == "arcade" and _round >= 1:
		_b.phase = "open"
		if _plan().kind == "arcade" or not _b.plan.is_empty(): # nobody cuts a ribbon for a doorway
			_is_finished()
			return
		if s.site:
			s.site.hang_ribbon()
		_to_the_ribbon()
		return
	var a := _area()
	var c := a.get_center()
	var out := Vector2.from_angle(_m._rng.randf() * TAU)
	var p := c + Vector2(signf(out.x) * a.size.x * 0.5 if absf(out.x) > absf(out.y) else out.x * a.size.x * 0.35, signf(out.y) * a.size.y * 0.5 if absf(out.y) >= absf(out.x) else out.y * a.size.y * 0.35)
	_spot = Vector3(p.x, 1.1, p.y)
	_go("knock_go", p + (p - c).normalized() * 0.8)


func _heard_it() -> void:
	_round += 1
	var s := _all().shown(_b)
	if _round == 2 and s and s.todo.size() > 40 and _m._rng.randf() < 0.55 and _flaw < 0:
		_flaw = _m._rng.randi_range(s.gone, s.todo.size() - 1)
		s.redo(_flaw, _m.cat.position + Vector3(0, 1.4, 0))
		var at: Vector3 = s.position + s.todo[_flaw][Blueprint.AT]
		_spot = at
		_f().feel("one block wasn't straight", {"interest": 0.08}, "I knocked on all of it. One block said tock instead of tick. I took it out and put it back in. Now it says tick.")
		_f().say("this one's crooked.", "idea", 0.75)
		counts.mended = counts.get("mended", 0) + 1
		_round = 1
		_m._be("knock", 3.0)
		return
	_knock_on()


# 6. A ribbon. Whoever walks through first cuts it.
func _to_the_ribbon() -> void:
	var plan := _plan()
	if plan.kind != "house":
		_is_finished()
		return
	var p := Vector2(plan.openings[0][0], plan.openings[0][1])
	var d := (p - _area().get_center()).normalized().round()
	_go("ribbon_go", p + d * 1.9 - d.orthogonal() * 2.0)


func _cut(who: String) -> void:
	var f := _f()
	var world := _m._world
	if who == "cat":
		f.feel("the cat opened his building", {"joy": 0.25, "pride": 0.2, "them.liking": 0.08}, "The cat walked right through the ribbon. It didn't see it. I think that counts as opening it.")
		world.mind.feelings.write("There was something red across the door of \"%s\". Now it's on my nose." % _b.name)
	elif who == "you":
		f.feel("you opened his building", {"joy": 0.28, "pride": 0.22, "you.warmth": 0.1}, "%s cut the ribbon of \"%s\". A real opening." % [Senses._first(f.your_name()), _b.name])
	else:
		f.feel("he opened it himself", {"pride": 0.15}, "Nobody came, so I cut the ribbon myself and clapped. I'm good at clapping.")
	_m.cat.hop = 1.0
	_is_finished()


func _is_finished() -> void:
	var f := _f()
	var world := _m._world
	var first: bool = _b.plan.is_empty()
	var plan := _plan()
	_all().complete(_b)
	built += 1
	counts.finished = counts.get("finished", 0) + 1
	_b.changed = f.age
	if first:
		var p := world.order.part(int(_b.get("part", -1)))
		if not p.is_empty():
			_b.name = p.name
		f.feel("he finished a building", {"pride": 0.4, "joy": 0.25, "calm": 0.1}, "\"%s\" is finished. It has %s.%s" % [_b.name, Manner.told(plan.manner), " I got that from \"%s\"." % plan.manner.from if plan.manner.get("from", "") != "" else ""])
		if not plan.quirks.is_empty():
			var q: String = plan.quirks[0]
			f.write({"crooked window": "One window hangs a little. I saw it. It stays. It's looking at something.", "odd block": "There's one block in there that doesn't belong. That's how it knows it's mine.", "mouse door": "I made a small door as well. Nobody asked. Somebody small will be glad.",
				"door to nowhere": "One door goes nowhere. It isn't a mistake. It's a door that's resting.", "stairs to nowhere": "There are four steps on the outside that lead to the wall. In case the wall wants to come down.", "patchwork": "One side came out in another color. I ran out, and then I liked it.",
				"too many lamps": "Five lamps. One would have been enough. But then there would be only one.", "one short corner": "One corner is shorter than the others. It's still growing."}.get(q, ""))
		if _b.get("wished", "") == "cat":
			world.mind.feelings.feel("it got the room it asked for", {"joy": 0.4, "them.liking": 0.15, "them.trust": 0.12, "safety": 0.15}, "He built it. A whole room for %s. Everything about %s can live there now." % [_b.for, _b.for])
			world.mind.feelings.say("it has a room now.", "happy", 0.95)
	else:
		f.feel("he changed a building", {"pride": 0.2, "joy": 0.12}, {"doorway": "\"%s\" has another door now. The way goes right through.", "loft": "\"%s\" has an upstairs now. Everything looks smaller from there, even the cat."}.get(_b.get("why", ""), "\"%s\" is different now. Better different.") % _b.name if _b.get("why", "") != "arches" else "")
	_since.build = f.age
	_m._rest()


# --- Pedestals -----------------------------------------------------------------------------

## A small thing in the middle of one of his rooms.
func _needs_pedestal() -> Dictionary:
	var world := _m._world
	for b in _all().done():
		if not b.has("part"):
			continue
		var item := world.order.centerpiece(world.order.part(int(b.part)))
		if item.is_empty() or item.has("plinth") or item.has("on") or item.has("lifted") or item.has("unfinished") or item.has("making") or not world.stacks.of(item).is_empty() or World.size_of(item).x > 2.6:
			continue
		if item.get("tall", 9.0) - item.podium < 2.0 and not world.minds().any(func(m: CatMind) -> bool: return m.is_busy_with(item)) and not world.is_in_use(item):
			return item
	return {}


func _carved() -> void:
	var item := _item
	_item = {}
	var world := _m._world
	if item.is_empty() or not world.items.has(item) or item.has("lifted"):
		_m._rest()
		return
	var b := _all().of_part(int(item.get("part", -1)))
	var before := World.area_of(item)
	var was: float = item.podium
	world.ground.remove(before)
	item.podium = snappedf(clampf(1.75 - (item.tall - was), 0.5, 1.0), 0.05)
	item.tall += item.podium - was
	if not b.is_empty():
		item.plinth = [b.plan.manner.colors[1], b.plan.manner.colors[0]]
	else:
		item.plinth = ["b8b4ac", "8d8a86"]
	world.ground.add(World.area_of(item))
	world.tiles.refresh(item)
	counts.pedestals = counts.get("pedestals", 0) + 1
	var name := Cards.the(World.name_of(item))
	_f().feel("he made a pedestal", {"pride": 0.15, "calm": 0.08}, "%s stood in the middle of the room and nobody could see it. I gave it something to stand on.|Small things in big rooms need a pedestal. That's not a rule. It's just true. So now %s has one." % [Senses._first(name), name])
	if World.maker_of(item) == "cat" and world.mind != _m:
		world.mind.feelings.feel("the raccoon put its thing on a pedestal", {"them.liking": 0.08, "joy": 0.1}, "He put %s on a pedestal. It looks important now. It always was." % name)
	_m._rest()


# --- Upstairs ------------------------------------------------------------------------------

func _with_stairs() -> Dictionary:
	var all := _all().done().filter(func(b: Dictionary) -> bool: return not b.plan.get("loft", {}).is_empty())
	return all[_m._rng.randi() % all.size()] if not all.is_empty() else {}


func _head_up() -> bool:
	_path = Blueprint.way_up(_b.plan)
	var foot := Vector2(_path[0].x, _path[0].z)
	var free := _m._world.ground.nearest_free(foot)
	if free.distance_to(foot) > 1.2 or _m._world.ground.path(_m._here(), free).is_empty():
		return false
	_go("up_go", free)
	return true


## Up the stairs, along the loft, a long look, and down again.
func _on_the_stairs(delta: float) -> void:
	if _waits_there > 0.0:
		_waits_there -= delta
		_m.cat.speed = 0.0
		if _waits_there <= 0.0:
			_top = 1.0
		return
	var long := 0.0
	for i in range(1, _path.size()):
		long += _path[i].distance_to(_path[i - 1])
	_climb += delta * 1.15 * _m._look.walk * (1.0 if _top == 0.0 else -1.0)
	var s := clampf(_climb, 0.0, long)
	var i := 1
	while i < _path.size() - 1 and s > _path[i].distance_to(_path[i - 1]):
		s -= _path[i].distance_to(_path[i - 1])
		i += 1
	var at := _path[i - 1].lerp(_path[i], clampf(s / maxf(_path[i].distance_to(_path[i - 1]), 0.01), 0.0, 1.0))
	var way := (_path[i] - _path[i - 1]) * (1.0 if _top == 0.0 else -1.0)
	_m.cat.position.x = at.x
	_m.cat.position.z = at.z
	_m.cat.level = at.y
	_m.cat.speed = 1.0
	_m.cat.rotation.y = lerp_angle(_m.cat.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-5.0 * delta))
	if _climb >= long and _top == 0.0:
		_waits_there = _m._rng.randf_range(12.0, 24.0)
		var c := _area().get_center()
		_spot = Vector3(c.x, 0.8, c.y)
		var f := _f()
		f.feel("it looked down from upstairs", {"calm": 0.18, "interest": 0.12, "joy": 0.08}, ("From up here I can see everything I put in \"%s\". It looks like a map of me.|I sat upstairs. The floor is a ceiling for somebody else." if not _his() else "I checked the upstairs of \"%s\". It holds. I jumped.|\"%s\" from above. I built the air as well, sort of.").replace("%s", _b.name) if _m.senses.ready_for("looked down", 1200.0) else "")
		if _his():
			_m.cat.hop = 1.0
	elif _climb <= 0.0 and _top == 1.0:
		_down_again()


func _down_again() -> void:
	_m.cat.level = 0.0
	counts.climbed = counts.get("climbed", 0) + 1
	var free := _m._world.ground.nearest_free(_m._here())
	_m.cat.position.x = free.x
	_m.cat.position.z = free.y
	_m._rest()


# --- The cat and his buildings -------------------------------------------------------------

## What it would like to have a whole room for: what it can't stop thinking about, or has a lot of.
func _wants_a_room() -> String:
	var world := _m._world
	if not _all().requests.is_empty() or world.strain.is_full or not _all().unfinished().is_empty():
		return ""
	var name := _m.craze.of() if _m.craze.heat() > 0.3 else _f().obsession
	if name == "" or world.order.parts.any(func(p: Dictionary) -> bool: return p.get("for", "") == name):
		return ""
	return name if world.made_by(_m.whose).size() >= 6 else ""


func _ask() -> void:
	var o := _m._world.other_of(_m.whose)
	if o == null or _asks == "":
		_m._rest()
		return
	request(_asks, "cat")
	_spot = o.cat.position + Vector3(0, 1.0, 0)
	_f().feel("it asked for a room", {"interest": 0.15, "them.liking": 0.03}, "I asked him for a room. Only for %s. He measured me. I don't know why.|%s need%s somewhere to be. I told him. He was already drawing." % [_asks, Senses._first(Feelings.plural(_asks)), ""])
	_f().say("a room. for %s." % Feelings.plural(_asks), "idea", 0.95)
	o.feelings.feel("the cat asked him for a room", {"joy": 0.25, "pride": 0.2, "interest": 0.2, "them.liking": 0.06}, "The cat wants a room for %s! It came to me. To me!" % _asks)
	o.feelings.say("a room! what kind? never mind. i know.", "happy", 0.9)
	_m._be("ask_room", 5.0)


## Somebody wants a room. True if he'll build it.
func request(what: String, by: String, words := "", building := "") -> bool:
	var all := _all()
	if what == "" or all.requests.size() > 4 or all.requests.any(func(r: Dictionary) -> bool: return r.for == what):
		return false
	all.requests.append({"for": Gate.cut(what, 40), "by": by, "at": _f().age, "words": words, "building": building})
	return true


func _unseen() -> Dictionary:
	for b in _all().list:
		if b.has("part") and (b.phase == "open" or (b.phase == "done" and int(b.visits) == 0 and _f().age - b.get("seen_at", -1e5) > 600.0)):
			return b if not b.plan.is_empty() else ({} if b.phase == "done" else b.merged({"plan": b.next}, true))
	return {}


func _look_around() -> void:
	var real := _all().by_id(int(_b.id))
	if not real.is_empty():
		real.visits = int(real.visits) + 1
	_m._be("look_in", _m._rng.randf_range(8.0, 14.0))


func _seen_enough() -> void:
	var f := _f()
	var plan: Dictionary = _b.get("plan", {})
	if plan.is_empty():
		_m._rest()
		return
	var likes: float = 0.4 + 0.3 * f.now.joy + 0.3 * f.them.liking + _m._rng.randfn(0.0, 0.2)
	var what: String = "The window has %s in it. In glass." % Feelings.a(plan.thing) if plan.has("thing") and plan.manner.pane == "thing" else "It has %s." % Manner.told(plan.manner)
	if likes > 0.4:
		f.feel("it looked at what the raccoon built", {"interest": 0.15, "safety": 0.12, "them.liking": 0.06}, "I went into \"%s\". %s I counted the corners. All there." % [_b.name, what])
	else:
		f.feel("it looked at what the raccoon built", {"interest": 0.08}, "I went into \"%s\". %s It sounds different in there. I have to get used to it." % [_b.name, what])
	_m._rest()


# --- Every moment --------------------------------------------------------------------------

func tick(delta: float) -> void:
	if _m.cat.level > 0.0 and _m.doing != "up":
		_m.cat.level = maxf(_m.cat.level - delta * 3.0, 0.0)
		if _m.cat.level <= 0.0 and not _m._world.ground.is_walkable(_m._here()):
			var free := _m._world.ground.nearest_free(_m._here())
			_m.cat.position.x = free.x
			_m.cat.position.z = free.y
	if _his():
		_look_for_guests()
	match _m.doing:
		"raise": _raise(delta)
		"up": _on_the_stairs(delta)
		"sketch":
			var s := _all().shown(_b)
			_batch += 1
			if s and s.site:
				var part := clampf(_batch * delta / 9.0, 0.0, 1.0)
				s.site.draw_plan(Vector2(_spot.x, _spot.z), _top, part)
				s.show_idea(maxf(part * 1.2 - 0.2, 0.02))
				if fposmod(_batch * delta, 0.8) < delta:
					_m.cat.tap()
		"measure", "knock", "carve", "clear":
			_tapped -= delta
			if _tapped <= 0.0:
				_tapped = 0.7
				_m.cat.tap()
				if _m.doing in ["knock", "carve"]:
					_m._world.sounds.cube(_m.cat.position)


## Somebody walks in while the ribbon hangs there.
func _look_for_guests() -> void:
	if _b.is_empty() or _b.phase != "open" or _plan().kind != "house" or not _m.doing in ["ribbon", "ribbon_go", "rest", "wander"] or not _all().list.has(_b):
		return
	var inside := _area().grow(-0.4)
	var world := _m._world
	var you := CatMind._flat(world.player.position)
	var o := world.other_of(_m.whose)
	if inside.has_point(you) or o and inside.has_point(o._here()):
		_m._stand_still()
		_cut("you" if inside.has_point(you) else "cat")


func look_at() -> Vector3:
	match _m.doing:
		"permit", "ask_room":
			var o := _m._world.other_of(_m.whose)
			return o.cat.position + Vector3(0, 1.0, 0) if o else Vector3.INF
		"stand_back", "tea", "ribbon", "clear":
			if not _b.is_empty():
				var c := _area().get_center()
				return Vector3(c.x, 1.8, c.y)
		"carve": return World.middle_of(_item) if not _item.is_empty() else Vector3.INF
		"look_in":
			var a := _f().age * 0.5
			return _m.cat.position + Vector3(cos(a) * 4.0, 1.8 + sin(a * 0.7), sin(a) * 4.0)
	return _spot


# --- Saving --------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"manner": manner.duplicate(true), "learned": learned.duplicate(true), "habits": habits.duplicate(), "since": _since.duplicate(), "built": built}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if Manner.is_sound(d.get("manner")):
		manner = d.manner
	if d.get("habits") is Array:
		habits = d.habits.filter(func(q: Variant) -> bool: return Blueprint.QUIRKS.has(q))
	if d.get("learned") is Array:
		for m: Variant in d.learned:
			if m is Dictionary and m.get("name") is String and m.get("why") is Dictionary and _can_be_used(m):
				learned.append(m)
	if d.get("since") is Dictionary:
		for kind: String in d.since:
			if d.since[kind] is float and is_finite(d.since[kind]):
				_since[kind] = d.since[kind]
	built = int(d.built) if d.get("built") is float or d.get("built") is int else 0


## Only a part of a manner, but every part of it sound.
static func _can_be_used(m: Dictionary) -> bool:
	var rng := RandomNumberGenerator.new()
	var whole := Manner.born(rng)
	for field: String in m:
		if not field in ["name", "from", "why", "liking", "colors"]:
			whole[field] = m[field]
	if m.has("colors") and not (m.colors is Array and m.colors.size() == 4 and m.colors.all(func(c: Variant) -> bool: return c is String and (c == "" or Color.html_is_valid(c)))):
		return false
	return Manner.is_sound(whole)
