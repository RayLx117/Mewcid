class_name Architect
extends RefCounted
## The raccoon's trade: he builds. Houses around the places that are here, rooms the cat asks him for, second floors with stairs,
## arches over the carpets, doorways where a new way comes in, and pedestals for small things that stand in the middle of a room.
## How he builds comes from what he reads and sees (see manner.gd). How he goes about it is his own: he measures twice, he changes
## his mind over the drawing, he takes breaks on his pile, he knocks on every wall, and he cuts a ribbon.
## He plans the whole city from above (see town.gd): gardens where one is missing, trees along the streets, and now and then a big
## building that one finds one's way by. On a table in his workshop stands all of it, small. What he learned he mixes into styles
## that nobody has built in before.
## The cat has one of these, too: it asks for rooms, looks into new ones, goes upstairs and walks in the gardens.

const ITS := ["ask_room", "ask_home", "look_on", "look_in", "upstairs", "stroll"]
const KINDS := ["build", "study", "pedestal", "upstairs", "ask_room", "ask_home", "ask_walls", "look_on", "look_in", "water", "model", "stroll", "ride", "mech"]
const STATES := ["measure", "sketch", "permit", "clear", "raise", "stand_back", "tea", "knock", "ribbon", "carve", "up", "ask_room", "look_on", "look_in", "water", "model", "stroll", "ride_look", "ride", "ride_against", "mech_look", "mech_on", "mech", "mech_off"]
const GOING := ["measure_out", "sketch_go", "permit_go", "raise_go", "tea_go", "knock_go", "ribbon_go", "carve_go", "up_go", "ask_room_go", "look_on_go", "look_in_go", "water_go", "model_go", "stroll_go", "ride_go", "ride_to", "ride_back", "mech_go"]
const HATS := ["measure", "sketch", "clear", "raise", "stand_back", "tea", "knock", "measure_out", "sketch_go", "raise_go", "tea_go", "knock_go"]
const EVERY := 0.2             # seconds from one block to the next
const KEEPS := 24              # manners he remembers
const WORKS := ["Fountains", "Colossal statues", "Statues", "Sculptures", "Monuments and memorials", "Obelisks", "Monumental columns", "Triumphal arches", "Outdoor sculptures", "Animal sculptures", "Sculpture", "Land art", "Garden ornaments", "Roadside attractions", "Topiary", "Mechanisms (engineering)", "Simple machines", "Windmills", "Watermills", "Amusement rides", "Automata (mechanical)", "Mechanical musical instruments", "Vertical transport devices"] # and those of the big works, see monument.gd
const TRADE := ["Architectural styles", "Architectural elements", "House types", "Garden features", "Rooms", "Buildings and structures by type", "Towers", "Bridges by structural type", "Vernacular architecture", "Novelty buildings", "Roofs", "Windows", "Architectural history", "Organic architecture", "Expressionist architecture", "Streamline Moderne architecture", "Futurist architecture", "Domes", "Art Nouveau architecture", "Animal shells", "Fungus morphology and anatomy", "Structures built by animals", "Biomimetics"] # the drawers out there his ideas come from, see roller.gd
const GREENS := {"garden": "", "park": "wild", "orchard": "orchard", "maze": "maze", "labyrinth": "maze", "plaza": "square", "town square": "square", "meadow": "wild", "pond": "wild"} # orders that need no roof
## Big ones: [tiles wide, tiles deep, floors more, what is on top]
const GRAND := {"tower": [5, 5, 3, ""], "skyscraper": [5, 5, 3, ""], "castle": [8, 8, 0, "turrets"], "palace": [8, 8, 1, "turrets"], "fortress": [8, 8, 0, "turrets"], "cathedral": [6, 9, 1, "clock"], "church": [6, 8, 0, "clock"],
	"mansion": [8, 7, 1, ""], "library": [8, 7, 1, ""], "museum": [8, 8, 1, ""], "station": [9, 6, 0, "clock"], "school": [8, 7, 0, "clock"], "theater": [8, 8, 1, ""], "theatre": [8, 8, 1, ""], "observatory": [6, 6, 1, ""]}
const SHOPS := ["the workshop", "site office", "the drawing room", "head builder"]
const SIZES := [Vector2i(5, 8), Vector2i(8, 5), Vector2i(5, 5), Vector2i(8, 8)] # he doesn't like other numbers

var manner := {}              # how he builds these days
var _ideas: Array = []        # what came out of the drawers of his trade, still to look up
var learned: Array = []       # what he took from pages and pictures: see Manner.read, the latest last
var shapes: Array = []        # how things he saw are shaped, any things: see ShapeOf
var works: Array = []         # big works he read about and hasn't built yet, see Monument.read
var understands: Array[Dictionary] = [] # why very big things work, see Mega.understood
var _high := {}                # on the way up or down one of them: {"path", "i", "back", "lift"}
var _drops := 0.0
var _big := ""                # what he wants to see as high as a house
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
var split := Split.new(self)   # two drawings of what you ordered, and he can't choose
var _seeing := {}                # name -> since when he's finding out how that really looks, or what came of it
var _climb := 0.0
var _top := 0.0
var _path := PackedVector3Array()
var _waits_there := 0.0
var _tapped := 0.0
var _flaw := -1
var _tries := 0
var _street := {}             # the one that is missing, and when he last looked
var _street_at := -1e5
var city: CityLook             # how this world looks from the beginning
var draft: Drafting            # real buildings he took apart in his head, and what he makes of them
var riding: Riding             # floors that move, see there
var operating: Operating       # and machines


func _init(mind: CatMind) -> void:
	_m = mind
	city = CityLook.new(mind)
	draft = Drafting.new(mind)
	riding = Riding.new(mind)
	operating = Operating.new(mind)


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
	riding.wish(w)
	operating.wish(w)
	var up := func(v: float) -> float: return maxf(v, 0.0)
	if _his():
		_wake()
		var site := _all().unfinished()
		var full: bool = _m._world.strain.is_full
		var sum := 0.0
		for v: float in w.values():
			sum += v
		var first := is_beginning()
		if not site.is_empty(): # half a house doesn't let him go
			w.build = sum * (1.6 if first or site.get("wished", "") != "" else (0.3 if _ago("rest") < 90.0 else 0.75)) # for you he hurries
		elif not full and (first and _ago("build") > 5.0 or _ago("build") > 30.0 and not _all().requests.is_empty()) and not _next_job(true).is_empty():
			w.build = sum * 1.6
		elif not full and _ago("build") > 240.0 and not _next_job(true).is_empty():
			w.build = sum * 0.45 * clampf(_ago("build") / 700.0, 0.2, 1.5) # what he does when nobody wants anything
		if _m._can_surf() and _ago("study") > 500.0:
			w.study = 3.0 * (1.0 + 0.5 * f.who.open) * clampf(_ago("study") / 1800.0, 0.5, 1.6)
		if _ago("water") > 420.0 and not _thirsty().is_empty():
			w.water = 2.6 * up.call(0.7 + 0.5 * f.now.calm)
		if _ago("model") > 800.0 and not _all().with_model().is_empty():
			w.model = 2.2
		if _ago("pedestal") > 200.0 and not _needs_pedestal().is_empty():
			w.pedestal = 5.0
	else:
		if _m._world.friend == null:
			return
		if _wants_a_home() and _ago("ask_home") > 90.0:
			w.ask_home = 9.0 * clampf(_f().age / 200.0, 1.0, 8.0) # the longer it has none, the more it wants one
		elif _ago("ask_walls") > 60.0 and not _open_place().is_empty():
			w.ask_walls = 11.0 if _open_place().has("canvas") else 7.0
		var o := _m._world.other_of(_m.whose)
		var there := _all().unfinished()
		if o and not there.is_empty() and there.phase == "work" and Architect.STATES.has(o.doing) and _ago("look_on") > (45.0 if there.get("wished", "") == "cat" else 400.0):
			w.look_on = (8.0 if there.get("wished", "") == "cat" else 1.6) * up.call(0.7 + 0.5 * f.now.interest + 0.3 * f.them.liking)
		if _ago("ask_room") > 1500.0 and _wants_a_room() != "":
			w.ask_room = 5.0 * (0.6 + _m.craze.heat()) * up.call(0.8 + 0.4 * f.them.trust - f.them.hurt)
		if _ago("look_in") > 300.0 and not _unseen().is_empty():
			w.look_in = 2.6 * up.call(0.7 + 0.6 * f.who.open + 0.3 * f.now.interest)
	if _ago("stroll") > 1100.0 and not _gardens().is_empty():
		w.stroll = 2.2 * up.call(0.7 + 0.4 * f.now.calm + 0.3 * f.who.open)
	if _ago("upstairs") > 900.0 and not _with_stairs().is_empty():
		w.upstairs = 2.2 * up.call(0.7 + 0.4 * f.who.bold + 0.3 * f.now.calm)


## False if it comes to nothing.
func start(what: String) -> bool:
	_since[what] = _f().age
	var ok := false
	match what:
		"build": ok = _go_on()
		"ride": ok = riding.start()
		"mech": ok = operating.start()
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
		"ask_home":
			_asks = "home"
			var o := _m._world.other_of(_m.whose)
			if o:
				_go("ask_room_go", _near(o._here(), 1.7))
				ok = true
		"ask_walls":
			_asks = "walls"
			var o := _m._world.other_of(_m.whose)
			if o and not _open_place().is_empty():
				_go("ask_room_go", _near(o._here(), 1.7))
				ok = true
		"look_on":
			_b = _all().unfinished()
			ok = not _b.is_empty()
			_round = 0
			if ok:
				_to_a_good_view()
		"look_in":
			_b = _unseen()
			if not _b.is_empty():
				var c := Blueprint.area_of(_b.plan).get_center()
				_go("look_in_go", _m._world.ground.nearest_free(c + Vector2(_m._rng.randf_range(-1.5, 1.5), _m._rng.randf_range(-1.5, 1.5))))
				ok = true
		"water":
			_b = _thirsty()
			ok = not _b.is_empty()
			_round = 0
			if ok:
				_to_a_tree()
		"model":
			_b = _all().with_model()
			ok = not _b.is_empty()
			if ok:
				var at := Vector2(_b.model[0], _b.model[1])
				_spot = Vector3(at.x, 0.8, at.y)
				_go("model_go", _near(at, 1.9))
		"stroll":
			var all := _gardens()
			ok = not all.is_empty()
			if ok:
				_b = all[_m._rng.randi() % all.size()]
				_round = 0
				_walk_on()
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
	if not shapes.is_empty():
		about.append("%s shape" % shapes[_m._rng.randi() % shapes.size()].of)
	if _m.craze.of() != "":
		about.append("house shaped like %s" % Feelings.a(_m.craze.of()))
	for what: String in [_big, _f().obsession]: # there must be a big one of that somewhere
		if what != "" and Gate.kind_words(what):
			about.append(["giant statue of %s" % Feelings.a(what), "%s fountain" % what, "building shaped like %s" % Feelings.a(what), "world's largest %s sculpture" % what][_m._rng.randi() % 4])
	if _ideas.size() < 4: # another drawer every time, half of them for the big works
		var big := _m._rng.randf() < 0.5
		_m._world.roller.a_few_of(WORKS if big else TRADE, 10 if big else 18, func(names: Array) -> void: _ideas.append_array(names.slice(0, 4)), 15 if big else 40)
	if not _ideas.is_empty() and (about.is_empty() or _m._rng.randf() < 0.6):
		return _ideas.pop_front()
	return about[_m._rng.randi() % about.size()] if not about.is_empty() else ""


## Any page can teach him something about building, if it speaks of it.
func read(title: String, said: String, liking: float) -> bool:
	if _his():
		city.reads(title, said)
		draft.reads(title, said, liking)
		_heard_of(Monument.read(said, title), liking)
		_understand(Mega.understood(said, title), liking)
		if liking > 0.3:
			_saw_shape(ShapeOf.from_words(said, title), liking)
	var new := Manner.read(said, title)
	if not _his() or new.is_empty() or (new.size() < 4 and liking < 0.6): # only a word in passing
		return false
	return _keep(new, liking)


## A big work that somebody built somewhere. He keeps what it says about it, and one day he makes his own.
func _heard_of(work: Dictionary, liking: float) -> void:
	if work.is_empty() or works.any(func(w: Dictionary) -> bool: return w.name == work.name):
		return
	work.liking = liking
	works.append(work)
	if works.size() > 12:
		works.pop_front()
	_f().feel("he read about something big", {"interest": 0.2, "joy": 0.06}, "\"%s\". Somebody made that, and nobody lives in it. It's just big and there. I want one.|I read about \"%s\" and looked up at where the ceiling would be. There is no ceiling. Good." % [work.name, work.name])


## Something very big, and he wants to know why it works. Not how it looks: what he builds from that will look like nothing he read about.
func _understand(new: Dictionary, liking: float) -> void:
	if new.is_empty() or understands.any(func(u: Dictionary) -> bool: return u.name == new.name):
		return
	new.liking = snappedf(liking, 0.01)
	understands.append(new)
	if understands.size() > KEEPS:
		understands.pop_front()
	_f().feel("he understood something big", {"interest": 0.25, "pride": 0.05}, "\"%s\". I don't want to have that one. I want to know why it works. I think it's this: %s.|I looked at \"%s\" until I stopped seeing it. What was left is: %s. I can use that." % [new.name, new.because, new.name, new.because])


## The cat makes small things. He'd rather have the same thing as high as a house.
func makes_it_big(name: String) -> bool:
	if not _his() or not Cards.can_make(name) or _m._world.strain.is_full or _workshop().get("phase") != "done" or not _all().unfinished().is_empty() or _ago("build") < 200.0 or _ago("no_work") < 900.0 or _m._rng.randf() > 0.6 \
			or _all().list.any(func(b: Dictionary) -> bool: return Buildings.plan_of(b).get("work", {}).get("of", "") == name):
		return false
	_big = name
	return true


func _big_works() -> Array:
	return _all().list.filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).has("work"))


## And so can a picture.
func see(picture: Image, title: String, liking: float) -> bool:
	if not _his():
		return false
	draft.sees(picture, title, liking)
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
	for r in all.requests.duplicate():
		if r.has("change"): # you want one of them to be different
			var b := all.by_id(int(r.change))
			if not b.is_empty() and b.phase == "done" and not b.plan.is_empty():
				return {"what": "better", "b": b, "request": r}
			all.requests.erase(r)
		elif r.has("part"): # walls for a place that is there
			var p := world.order.part(int(r.part))
			if p.is_empty() or not all.of_part(int(p.id)).is_empty():
				all.requests.erase(r)
	if is_beginning(): # nobody finds anything where there are no ways, so whatever you ordered comes right after them
		return {"what": "street"} if city.is_ready() else {}
	if all.list.size() < Buildings.MOST: # you, then what holds the place together, then whoever wants something
		for r in all.requests:
			if r.by == "you" and not r.has("change") and not _is_finding_out(r):
				return {"what": "room", "request": r}
		if city.phase == "" and not city.to_lay_again().is_empty():
			return {"what": "again", "b": city.to_lay_again()}
		if all.done().any(func(b: Dictionary) -> bool: return b.has("built_by")): # what you built gets a way to its door before anything of his
			if _f().age - _street_at > 60.0 and _street.is_empty():
				_street_at = _f().age
				_street = Streets.missing(world)
			if _street.get("part", {}).get("by", "") == "you":
				return {"what": "street"}
		if not all.requests.is_empty():
			var ready := all.requests.filter(func(r: Dictionary) -> bool: return not _is_finding_out(r))
			if ready.is_empty():
				return {}
			var first := ready.find_custom(func(q: Dictionary) -> bool: return q.has("home")) # somebody without a home comes before somebody without a tulip gallery
			var r: Dictionary = ready[maxi(first, 0)]
			return {"what": "house", "part": world.order.part(int(r.part)), "request": r} if r.has("part") else {"what": "room", "request": r}
	for b in all.done():
		if b.has("part") and _new_ways(b).size() > 0:
			return {"what": "doorway", "b": b}
	if all.list.size() >= Buildings.MOST:
		return {}
	if _big != "" and not only_look:
		return {"what": "work"}
	var raised := all.list.filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).kind == "raised" and b.get("wished", "") == "").size()
	var wants_raised: bool = raised < 8 and draft.could_begin() and _ago("no_raised") > 900.0 and not _workshop().is_empty() and all.done().size() > raised * 3 and not world.strain.is_full
	var bare := []
	for p in world.order.parts:
		if p.kind == "things" and all.of_part(int(p.id)).is_empty() and _f().age - p.get("no_house", -1e5) > 2500.0:
			var n := world.order.members(p).size()
			if n >= 2 or (n == 1 and _f().age - p.born > 500.0):
				bare.append([n + (2.0 if Order.keeper_of(p) == "raccoon" else 0.0) + (9.0 if _is_about_what_it_loves(p) else 0.0), p])
	if _workshop().is_empty() and _f().age > 40.0: # a builder needs a workshop before anything else
		return {"what": "workshop"}
	var houses := all.done().filter(func(b: Dictionary) -> bool: return b.plan.kind == "house").size()
	var greens := all.list.filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).kind == "garden" and not Buildings.plan_of(b).has("work")).size()
	var great := all.list.filter(func(b: Dictionary) -> bool: return b.has("great")).size()
	var plain := []
	for h in world.halls.list:
		if not h.runs.is_empty() and h.laid >= Halls.long_of(h) - 0.1 and Halls.long_of(h) > 6.0 and _f().age - h.get("no_arches", -1e5) > 1500.0 and all.of_hall(int(h.id)).is_empty():
			plain.append(h)
	var wants_green: bool = houses >= 2 + greens * 2 and world.order.parts.size() < 60 and _ago("no_garden") > 1200.0
	var wants_work: bool = houses >= 1 + _big_works().size() and not _workshop().is_empty() and _ago("no_work") > 900.0 and (_big != "" or not works.is_empty() or _f().obsession != "" or houses >= 3)
	var megas := all.list.filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).kind == "mega").size()
	var wants_mega: bool = houses >= 3 + megas * 5 and megas < 4 and built >= 5 and _ago("no_mega") > 1500.0 and not _m._world.strain.is_full
	var wants_great := houses >= 4 + great * 6 and _ago("no_great") > 1500.0
	if not _workshop().is_empty() and _workshop().phase == "done" and _f().age - _street_at > 60.0:
		_street_at = _f().age
		_street = Streets.missing(world)
	if only_look:
		if not _street.is_empty() or not _all().moving.wanted().is_empty() and _ago("belts") > 600.0:
			return {"what": "?"}
		if wants_green or wants_great or wants_work or wants_mega or wants_raised:
			return {"what": "?"}
		return {"what": "?"} if not bare.is_empty() or not plain.is_empty() or not _could_have_loft().is_empty() else {}
	var belt := _all().moving.wanted()
	if not belt.is_empty() and _ago("belts") > 600.0 and _m._rng.randf() < 0.6: # everybody walks there
		return {"what": "belts", "b": belt}
	if not _street.is_empty() and (_street.key == "lobby" or _street.key.begins_with("long")) and _m._rng.randf() < 0.75: # what everything else hangs on
		return {"what": "street"}
	bare.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var could := []
	for i in mini(bare.size(), 2):
		could.append_array([{"what": "house", "part": bare[i][1]}, {"what": "house", "part": bare[i][1]}])
	if not plain.is_empty():
		could.append({"what": "arches", "hall": plain[_m._rng.randi() % plain.size()]})
	if not _street.is_empty():
		could.append_array([{"what": "street"}, {"what": "street"}, {"what": "street"}])
	if wants_green:
		could.append_array([{"what": "garden"}, {"what": "garden"}])
	if wants_work:
		could.append_array([{"what": "work"}, {"what": "work"}, {"what": "work"}])
	if wants_raised:
		could.append_array([{"what": "raised"}, {"what": "raised"}, {"what": "raised"}, {"what": "raised"}])
	if wants_great:
		could.append_array([{"what": "great"}, {"what": "great"}])
	if wants_mega:
		could.append_array([{"what": "mega"}, {"what": "mega"}, {"what": "mega"}])
	var tired := _could_be_better()
	if not tired.is_empty() and _m._rng.randf() < 0.35:
		could.append({"what": "better", "b": tired})
	var loft := _could_have_loft()
	if not loft.is_empty() and (could.is_empty() or _m._rng.randf() < 0.3):
		could.append({"what": "loft", "b": loft})
	return could[_m._rng.randi() % could.size()] if not could.is_empty() else {}


## The middle and the four long ways come before everything else.
func is_beginning() -> bool:
	if not _m._world.bare or not _his():
		return false
	var there := {}
	for b in _all().list:
		var plan := Buildings.plan_of(b)
		if plan.kind == "street":
			there[plan.key] = true
	return not there.has_all(["lobby", "long 0", "long 1", "long 2", "long 3"])


## The first ways aren't all laid yet. Nothing else gets built before that.
func is_first_job() -> bool:
	if not _m._world.bare or not _his():
		return false
	for b in _all().list:
		if b.phase != "done" and Buildings.plan_of(b).kind == "street":
			return true
	return is_beginning()


## He knows how it should look, so now he builds it, whatever else there would be to do.
func must_build() -> bool:
	return is_first_job() and city.is_ready() and (is_beginning() or city.again.is_empty())


## Whether he'd rather go on with it now than do anything else: the first ways, or what somebody asked him for.
func is_eager() -> bool:
	if must_build():
		return true
	if not _his() or _f().now.energy < -0.6 or _m._world.strain.is_full:
		return false
	if is_beginning() and not city.is_ready():
		return false
	if is_beginning() or not city.again.is_empty():
		return _all().list.is_empty() or _m._rng.randf() < 0.85
	var waits: bool = _all().unfinished().get("wished", "") != "" or _all().unfinished().is_empty() and not _all().requests.is_empty()
	return waits and _ago("build") > 15.0 and _ago("rest") > 60.0 and _m._rng.randf() < 0.6


## What the cat can't stop thinking about gets its walls first.
func _is_about_what_it_loves(p: Dictionary) -> bool:
	var loves: String = _m._world.mind.feelings.obsession
	return loves != "" and _m._world.order.members(p).any(func(i: Dictionary) -> bool: return i.has("recipe") and World.name_of(i) == loves)


## An early one, now that he knows more.
func _could_be_better() -> Dictionary:
	var best := {}
	for b in _all().done():
		if not b.has("built_by") and (b.has("part") and b.plan.kind == "house" or b.plan.get("key") == "lobby") and not learned.is_empty() and _f().age - b.get("changed", b.born) > 4000.0 and (best.is_empty() or b.get("changed", b.born) < best.get("changed", best.born)):
			best = b
	return best


func _could_have_loft() -> Dictionary:
	for b in _all().done():
		if not b.has("built_by") and b.has("part") and b.plan.kind == "house" and not b.has("model") and b.plan.get("loft", {}).is_empty() and not b.has("no_loft") and b.plan.sort in ["house", "studio"] and _f().age - b.get("changed", b.born) > 1800.0:
			return b
	return {}


func _told(plan: Dictionary) -> String:
	return Drafting.told(plan) if plan.kind == "raised" else Measured.told(plan) if plan.kind == "measured" else Garden.told(plan) if plan.kind == "garden" else WayLook.told(plan.look) if plan.has("look") else ("%d stones laid in %s, and %d lamps" % [Blueprint.blocks(plan).size(), plan.manner.get("paving", "rows"), plan.posts.filter(func(p: Array) -> bool: return int(p[2]) == Streets.LAMP).size()] if plan.kind == "street" else Grown.told(plan.bent) if plan.has("bent") else Manner.told(plan.manner))


func _workshop() -> Dictionary:
	for b in _all().list:
		if b.has("shop") or b.name in SHOPS:
			return b
	return {}


## Ways into a place that end at a wall.
func _new_ways(b: Dictionary) -> Array:
	var p := _m._world.order.part(int(b.part))
	return _all().openings_of(p).filter(func(o: Array) -> bool: return not b.plan.openings.any(func(k: Array) -> bool: return absf(k[0] - o[0]) + absf(k[1] - o[1]) < 0.3)) if not p.is_empty() else []


## Takes up the site there is, or begins a new one.
func _go_on() -> bool:
	_wake()
	_b = _all().unfinished()
	_flaw = -1
	if _b.is_empty() and not is_first_job() and not _all().requests.is_empty() and _m._can_surf():
		var r: Dictionary = _all().requests[0]
		var like: String = Grown.wish(r.get("words", "")).of
		if like != "" and int(r.get("sought", 0)) < 4 and shape_of(like).is_empty() and _m._can_surf(): # he has never seen one of those
			r.sought = int(r.get("sought", 0)) + 1
			r.looked = true
			_since.build = _f().age - 400.0
			_m.go_surfing(like)
			_m.errand.hurry = true
			return true
		var real := Drafting.named_in(r)
		if real != "" and int(r.get("asked", 0)) < 3 and draft.known(real).is_empty(): # one certain building: he wants to know how it goes
			r.asked = int(r.get("asked", 0)) + 1
			r.looked = true
			_since.build = _f().age - 400.0
			_m.go_surfing(Drafting.question(real, r.asked - 1))
			_m.errand.hurry = true
			return true
		if r.by == "you" and not r.has("looked") and not r.has("change"): # he looks at some real ones first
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


func _stop_wanting() -> void:
	_m._order.wanted = []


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
			if r.has("sheet"):
				for by: float in [1.0, 0.75, 0.55] if r.has("real") else [1.0]: # a bit smaller, if there's no room for all of it
					if _from_sheet(RealThing.smaller(r.sheet, by) if by < 1.0 else r.sheet, r):
						return true
				return false
			var order: Order = world.mind._order if r.by == "cat" else _m._order
			_m._order.wanted = r.get("near", [])
			if not _m._order.wanted.is_empty():
				_m._order.wanted = _m._order.wanted.duplicate()
				_stop_wanting.call_deferred()
			var enormous: bool = r.get("building", "") in ["building", "tower", "city"] and size_in(r.get("words", "")) == 2 and Grown.wish(r.get("words", ""))["is"] # "a giant building like a whale"
			if (enormous or Mega.is_order(r.get("building", ""))) and _new_mega(r):
				return true
			if Movers.is_order(r.get("building", "")):
				return _new_belts(_street_for(r), r.by, YourWords._has("\\b(?:all|every|everywhere|each)\\b", r.words) != null)
			if not draft.known(Drafting.named_in(r)).is_empty() and _new_raised(r):
				return true
			if Monument.form_of(r.get("building", "")) != "":
				return _new_work(r)
			if GREENS.has(r.get("building", "")):
				var asked := Manner.read(r.words, r.building)
				return _new_garden(asked.get("garden", GREENS[r.building]), r.for if r.for != r.building else "", r.by)
			var grand: Array = GRAND.get(r.get("building", ""), [])
			var size := size_in(r.get("words", ""))
			if r.has("home"):
				var home := world.order.start_home(r.home, rng)
				if home.is_empty():
					return false
				_ordered = r
				_b = _new_house(home, "", r.by)
				_ordered = {}
				return not _b.is_empty()
			var tiles := _tiles_for(size, grand)
			var p := order.start_room(r.for, rng, tiles)
			while p.is_empty() and tiles.x > 6 and size > 0: # as big as there is room for
				tiles -= Vector2i(1, 1)
				p = order.start_room(r.for, rng, tiles)
			if p.is_empty() and (not grand.is_empty() or size != 0): # no room for that much of it
				p = order.start_room(r.for, rng)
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
			p.name = SHOPS[rng.randi() % 4]
			p.erase("for")
			_b = _new_house(p, "", "")
			if not _b.is_empty():
				_b.shop = true
			return not _b.is_empty()
		"house":
			var r: Dictionary = job.get("request", {})
			all.requests.erase(r)
			_ordered = {"high": r.high} if r.get("high") is float else {}
			_b = _new_house(job.part, _what_it_is_about(job.part), r.get("by", ""))
			_ordered = {}
			return not _b.is_empty()
		"garden": return _new_garden("", "", "")
		"street":
			var about := Streets.missing(world) # it may have changed since
			_street = {}
			_street_at = f.age
			if about.is_empty():
				return false
			var plan := Streets.plan_for(world, about, _manner_for(""), rng, city.look)
			if about.has("change"):
				_make_longer(about, plan)
				return true
			_b = all.begin(plan, {"name": "the lobby" if about.key == "lobby" else Streets.NAMES[int(about.key.right(1))] if about.key.begins_with("long") else "the path to %s" % about.part.name, "why": "street"})
			_b.phase = "drawing"
			f.feel("he plans a street", {"interest": 0.2, "calm": 0.05}, "Around the computer nobody builds anything. That's where everybody arrives. Only ways, and one or two nice things. I'm very strict about it." if about.key == "lobby" else "A city without streets is just things standing around. This one goes %d steps, straight as a tail in winter.|Every door looks at something. \"%s\" should look at a street." % [roundi(maxf(plan.area[2], plan.area[3]) / 0.7), about.part.name if about.has("part") else "The middle"])
			return true
		"again":
			_b = job.b
			_b.why = "better"
			_b.changed = f.age
			all.shown(_b).let_through() # what stands there goes, so it isn't in the way of what comes
			all.change(_b, city.laid_again(_b))
			return true
		"belts": return _new_belts(job.b, "")
		"great": return _new_great_one()
		"mega": return _new_mega({})
		"work": return _new_work({})
		"raised": return _new_raised({})
		"better":
			_b = job.b
			if job.has("request"):
				all.requests.erase(job.request)
				if not redraw(_b, job.request.words):
					return false
				_b.changed = f.age
				_b.why = "better"
				return true
			var plan: Dictionary = _b.plan.duplicate(true)
			plan.manner = _manner_for(_b.for)
			plan.manner.high = _b.plan.manner.high # the stairs still have to fit
			if _b.has("part"):
				plan.openings = all.openings_of(world.order.part(int(_b.part)))
			_b.changed = f.age
			_b.why = "better"
			all.change(_b, plan)
			f.feel("he looked at one of his first buildings", {"interest": 0.2, "pride": -0.05}, "I walked past \"%s\". Did I build that? I know so much more now. It gets %s." % [_b.name, _told(plan)])
			return true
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
			var line := "trees" if rng.randf() < 0.15 + 0.6 * manner.green + (0.25 if manner.layout == "avenue" else 0.0) else ("lamps" if rng.randf() < 0.3 else "")
			if not plan.is_empty() and line != "":
				plan.line = line
			if plan.is_empty() or not all.could_stand(plan, []):
				h.no_arches = f.age
				return false
			_b = all.begin(plan, {"hall": int(h.id), "name": "the way to %s" % world.halls.goes_to(h), "why": "arches"})
			_b.phase = "drawing"
			f.feel("everybody walks there", {"interest": 0.2}, "I counted. Everybody walks to %s this way. A street like that needs %s." % [world.halls.goes_to(h), {"trees": "trees on both sides", "lamps": "lamps"}.get(line, "arches")])
			return true
	return false


func _make_longer(about: Dictionary, plan: Dictionary) -> void:
	_b = about.change
	_b.why = "longer"
	_all().change(_b, plan)


## He knows where it goes, and where its door will be. Now the road has to reach it, then a path leads to the door, and then he builds.
func _way_comes_first() -> bool:
	if not _his() or not _b.plan.is_empty() or _b.step > 0 or not _b.has("part") or _b.has("reached") or not is_same(_b, _all().unfinished()):
		return false
	var world := _m._world
	var p := world.order.part(int(_b.part))
	var about := Streets.before(world, p) if not p.is_empty() else {}
	if about.is_empty():
		_b.reached = true
		return false
	var plan := Streets.plan_for(world, about, _manner_for(""), _m._rng, city.look)
	counts.ways_first = counts.get("ways_first", 0) + 1
	if about.has("change"):
		_make_longer(about, plan)
		_f().feel("the road has to go further", {"interest": 0.12}, "\"%s\" will stand where no road goes yet. So the road goes there first." % p.name)
	else:
		_b.reached = true
		var name: String = p.name
		_b = _all().begin(plan, {"name": "the path to %s" % name, "why": "street"})
		_b.phase = "drawing"
		_f().feel("the path before the house", {"interest": 0.15, "calm": 0.05}, "I know where the door of \"%s\" will be. So first comes the path to it.|A house nobody can walk to is only a drawing. First the path, then \"%s\"." % [name, name])
	_go_on()
	return true


## The long street that somebody means: by its name, by where they stand, or the one everybody walks along.
func _street_for(r: Dictionary) -> Dictionary:
	var could := _all().done().filter(func(b: Dictionary) -> bool: return b.plan.kind == "street" and b.plan.key.begins_with("long") and b.plan.get("belts", []).is_empty() and not Movers.belts_for(_m._world, b.plan).is_empty())
	var tall := _all().done().filter(func(b: Dictionary) -> bool: return b.plan.kind == "mega" and not b.plan.get("moving", false))
	for b: Dictionary in tall:
		if YourWords._has("\\b(?:ramps?|spirals?|bridges?|towers?|mega ?(?:structures?|buildings?)?|up there|going up|way up)\\b", r.words) or r.words.to_lower().contains(str(b.name).to_lower()):
			return b
	if could.is_empty():
		return tall[0] if not tall.is_empty() else {}
	for i in 4:
		if YourWords._has("\\b%s\\b" % ["east", "south", "west", "north"][i], r.words):
			for b: Dictionary in could:
				if b.plan.key == "long %d" % i:
					return b
	var at := Vector2(r.near[0], r.near[1]) if r.has("near") else CatMind._flat(_m._world.player.position)
	var worth := func(b: Dictionary) -> float: # near you, and walked a lot
		var a := Blueprint.area_of(b.plan)
		return _all().moving.walked.get(b.plan.key, 0.0) * 0.05 - at.distance_to(at.clamp(a.position, a.end))
	could.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return worth.call(a) > worth.call(b))
	return could[0]


## A floor that moves, in a street that is there. all: one after the other, until every long street has some.
func _new_belts(b: Dictionary, by: String, all := false) -> bool:
	var f := _f()
	_since.belts = f.age
	if b.is_empty():
		if by != "":
			var has := _all().done().any(func(o: Dictionary) -> bool: return not o.plan.get("belts", []).is_empty())
			f.write("Somebody wants a floor that moves, but %s" % ("every long street has one already. I went and looked at them all. They go." if has else "there's no street here that is long enough. It would be over before it begins. Streets first."))
			f.say("all the long streets move already. try one!|we already have those on every long street." if has else "the streets are still too short for that. later, okay?", "idea", 1.0)
		return false
	if b.plan.kind == "mega":
		return _moves_it(b, by)
	var plan := Movers.into(_m._world, b.plan)
	if plan.is_empty():
		return false
	var before: bool = not b.plan.get("belts", []).is_empty()
	_b = b
	_b.changed = f.age
	_b.why = "belts"
	if by != "":
		_b.wished = by
	_all().change(_b, plan)
	if all and _all().requests.size() < 5:
		_all().requests.append({"for": "moving walkway", "by": by, "at": f.age, "words": "all of them", "building": "moving walkway"})
	var steps := roundi(_all().moving.walked.get(plan.key, 0.0) / 0.7)
	f.feel("he lays a floor that moves", {"interest": 0.3, "joy": 0.15}, "There's something in the way of the belt in \"%s\". The belt is wrong, then. I'll cut it so everybody can get across." % _b.name if before else
		("I counted. %d steps in \"%s\", and every one of them by foot. That's enough walking. The floor can do some of it. One side goes out, one side comes home, and in front of the doors it stands still." % [steps, _b.name] if by == "" or steps > 200 else
		"A floor that moves, in \"%s\". It begins slowly so nobody falls over, then it's fast, then it's slow again. One side goes out and the other one comes home. In front of the doors it stands still." % _b.name))
	return true


## The ways up one of his very big ones start to move.
func _moves_it(b: Dictionary, by: String) -> bool:
	var f := _f()
	var plan: Dictionary = b.plan.duplicate(true)
	plan.moving = true
	_b = b
	_b.changed = f.age
	_b.why = "belts"
	if by != "":
		_b.wished = by
	_all().change(_b, plan)
	f.feel("he lays a floor that moves", {"interest": 0.3, "joy": 0.15}, "\"%s\" is high, and everybody has only so many legs. So now the road goes up by itself. Right side up, left side down. Past the floors it stands still, so one can get off." % _b.name)
	return true


## Open ground turns into a garden, where one is missing or where somebody wants one.
func _new_garden(style: String, about: String, by: String) -> bool:
	var world := _m._world
	var rng := _m._rng
	var m := _manner_for(about)
	if style == "": # not the same one twice in a row
		var had := _all().list.filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).kind == "garden").map(func(b: Dictionary) -> String: return Buildings.plan_of(b).style)
		var could: Array = [m.garden, manner.garden] + Garden.STYLES
		could = could.filter(func(s: String) -> bool: return not had.has(s))
		style = "square" if not had.is_empty() and not had.has("square") else (could[0] if not could.is_empty() else m.garden)
	var names: Array = Garden.NAMES[style]
	var tiles: Vector2i = SIZES[rng.randi() % SIZES.size()] if style != "square" else SIZES[2 + rng.randi() % 2]
	var p := _m._order.start_garden(names[rng.randi() % names.size()] if about == "" else "%s garden" % about, tiles, rng)
	if p.is_empty():
		_since.no_garden = _f().age
		return false
	for i in 3:
		var plan := _all().plan_garden(p, m, rng, style)
		var thing := about if about != "" else (_f().obsession if style in ["square", "parterre"] and rng.randf() < 0.7 else "")
		if thing != "" and Cards.can_make(thing):
			var recipe := Cards.recipe(thing)
			var colors: Array[Color] = Design.colors_of(recipe)
			if not colors.is_empty():
				Blueprint.picture(plan, recipe, colors)
				plan.thing = thing
		if _all().could_stand(plan, []):
			_b = _all().begin(plan, {"part": int(p.id), "name": p.name, "for": about, "wished": by, "words": "", "building": ""})
			_changed_mind = true
			_since.site = _f().age
			_f().feel("he found a place for a garden", {"interest": 0.25, "calm": 0.1}, "%s asked for something green. I know a spot. I've been walking around it for days.|Not everything needs a roof." % Senses._first(_f().your_name()) if by == "you" else
				"I looked at it all from above. Houses, houses, houses. Right there it needs to breathe. %s, I think." % Senses._first(Garden.told(plan)))
			return true
	_m._order.parts.erase(p) # nothing grows there
	_since.no_garden = _f().age
	return false


## Something nobody can live in: as you ordered it, like something he read about, or only how he feels. request: {} if it's his own idea.
func _new_work(request: Dictionary) -> bool:
	var rng := _m._rng
	var f := _f()
	var by: String = request.get("by", "")
	var idea := {}
	var of := _big
	if by != "":
		of = request.for if request.for != request.building else ""
		idea = {"form": Monument.form_of(request.building)}
		for w: Dictionary in works: # how others did it
			if w.form == idea.form and idea.size() == 1 and idea.form != "machine":
				idea.merge(w)
		idea.merge(Monument.asked(request.words), true)
		if idea.form == "machine":
			idea.merge(Machine.asked("%s %s" % [request.words, request.building]), true)
		if of != "" and not Cards.can_make(of):
			Show.get_to_know(of)
	else:
		if rng.randf() < 0.3 + 0.25 * maxf(absf(f.now.joy), absf(f.now.calm)) and _big == "" or works.is_empty() and _big == "":
			idea = Monument.felt(f, rng)
		elif not works.is_empty() and (_big == "" or rng.randf() < 0.5):
			idea = works[rng.randi() % works.size()]
		if of == "":
			of = idea.get("of", "") if idea.get("of", "") != "" else (f.obsession if rng.randf() < 0.6 else _m._world.mind.feelings.obsession)
		if idea.get("form", "") == "feeling" and rng.randf() < 0.6:
			of = ""
		if idea.is_empty():
			idea = {"form": "statue"}
		if _big_works().any(func(b: Dictionary) -> bool: return Buildings.plan_of(b).work.of == of):
			of = ""
		if of != "" and SizeSense.is_big(of) and rng.randf() < 0.5 and request_real(of, ""): # not a statue of it. It
			_big = ""
			return false
		if of != "" and sees_first(of): # in a moment
			_big = of
			_since.no_work = f.age - 870.0
			return false
	_big = ""
	var m := _manner_for(of)
	var from := idea # as it stands in what he remembers
	if idea.get("form", "") == "machine": # everything he read about machines, not only that one
		idea = idea.duplicate()
		idea.known = works.filter(func(w: Dictionary) -> bool: return w.form == "machine" and not is_same(w, from))
	var work := Monument.made(idea, of, m, rng)
	if work.form == "statue" or by == "": # his own hand is in everything
		for key: String in Monument.felt(f, rng).way:
			if rng.randf() < 0.35 and not work.way.has(key):
				work.way[key] = Monument.felt(f, rng).way[key]
	var name := Gate.cut(Monument.called(work, f), 22)
	var p := _m._order.start_garden(name, Monument.tiles(work), rng)
	if p.is_empty():
		_since.no_work = f.age
		return false
	var plan := _all().plan_garden(p, m, rng, Monument.STYLE)
	plan.work = work
	plan.grown = 1.0
	if not Blueprint.is_sound(plan) or not _all().could_stand(plan, []):
		_m._order.parts.erase(p)
		_since.no_work = f.age
		return false
	works.erase(from)
	_b = _all().begin(plan, {"part": int(p.id), "name": request.get("called", p.name), "for": work.of, "wished": by, "words": request.get("words", ""), "building": request.get("building", "")})
	_changed_mind = true
	_since.site = f.age
	counts.works = counts.get("works", 0) + 1
	var says: String
	if by == "you":
		says = "%s wants %s. %s. I already know where." % [Senses._first(f.your_name()), Cards.a("%s %s" % [request.for, request.building] if request.for != request.building else request.building), Senses._first(Monument.told(work))]
	elif work.form == "feeling":
		says = "I have something in my chest and no word for it. So I'm going to build it. %s" % Monument.why(work)
	elif work.form == "machine" and idea.has("name") and not work.from.is_empty():
		says = "I read about \"%s\" and about \"%s\", and nobody ever put them together. %s. I can already hear it." % [idea.name, work.from[0], Senses._first(Monument.told(work))]
	elif idea.has("name"):
		says = "\"%s\" won't leave my head. Mine will be different. %s." % [idea.name, Senses._first(Monument.told(work))]
	else:
		says = "The cat makes small ones. I want to look up at it. %s." % Senses._first(Monument.told(work))
	f.feel("he plans something to look up at", {"interest": 0.3, "joy": 0.15, "pride": 0.1}, says)
	f.say("this is going to be huge!|you'll be able to see it from everywhere!" if work.form != "machine" else "this one is going to move!|i'm building a machine! you can ride it later.", "idea", 0.8)
	return true


## Out of real buildings he took apart: the one you asked for, or something of his own.
func _new_raised(request: Dictionary) -> bool:
	var f := _f()
	var by: String = request.get("by", "")
	var m := _manner_for("")
	var study: Dictionary = Raised.finished(draft.known(Drafting.named_in(request)), m) if by != "" else draft.idea(m, _m._rng)
	if study.is_empty():
		_since.no_raised = f.age
		return false
	var name := Gate.cut(study.of if by != "" else "my %s" % study.of, 22)
	var found := draft.plan_for(study, name, m, size_in(request.get("words", "")))
	if found.is_empty():
		_since.no_raised = f.age
		return false
	draft.made.append(study.of)
	_b = _all().begin(found.plan, {"part": int(found.part.id), "name": found.part.name, "for": "", "wished": by, "words": request.get("words", ""), "building": request.get("building", "")})
	_since.site = f.age
	counts.raised = counts.get("raised", 0) + 1
	f.feel("he plans a building he took apart", {"interest": 0.3, "joy": 0.15, "pride": 0.1}, ("%s wants %s. " % [Senses._first(f.your_name()), study.of] if by == "you" else "") + Drafting.why(study))
	f.say("okay, now i know how it's built!" if by != "" else "i know what i want to build next!", "idea", 0.8)
	return true


## Something big, so everybody knows where they are.
func _new_great_one() -> bool:
	var rng := _m._rng
	var world := _m._world
	if learned.is_empty(): # he hasn't seen how anybody else does it yet
		_since.no_great = _f().age
		return false
	var m: Dictionary = learned[rng.randi_range(maxi(learned.size() - 8, 0), learned.size() - 1)]
	var kind: String = Gate.plain(m.name).to_lower().trim_suffix(" architecture").trim_suffix(" style")
	var grand: Array = GRAND.values()[absi(kind.hash()) % GRAND.size()]
	for k: String in GRAND:
		if kind.contains(k):
			grand = GRAND[k]
			kind = k
	if not GRAND.has(kind) and (m.name.to_lower() != kind or kind.length() > 14):
		kind = Gate.cut("%s hall" % kind, 18)
	var about: String = _f().obsession if _f().obsession != "" else world.mind.feelings.obsession
	var p := _m._order.start_room(about if about != "" else kind, rng, Vector2i(grand[0], grand[1]))
	if p.is_empty():
		_since.no_great = _f().age
		return false
	p.name = Gate.cut("the %s %s" % [about, kind] if about != "" else "the great %s" % kind, 22)
	_ordered = {"building": kind, "words": m.name.to_lower(), "grand": grand}
	_b = _new_house(p, about, "")
	_ordered = {}
	if _b.is_empty():
		_since.no_great = _f().age
		return false
	_b.great = true
	_f().feel("he plans something big", {"interest": 0.3, "joy": 0.15, "pride": 0.1}, "Every city needs one thing you can see from everywhere. So you know where home isn't. I'll build the %s. %d steps wide. I checked the number, it's a good one." % [kind, roundi(Blueprint.area_of(_b.next).size.x / 0.7)])
	return true


## The biggest thing he can think of. What it does and what holds it is his own, out of everything he understood so far: he thinks of
## many, looks at each from two sides and keeps the one that makes him hold his breath (see mega.gd). request: {} if it's his own idea.
func _new_mega(request: Dictionary) -> bool:
	var world := _m._world
	var rng := _m._rng
	var f := _f()
	var likes := Mega.asked(request.get("words", "") + " " + request.get("building", ""))
	var from := {}
	for u in understands:
		for move: String in u.moves:
			likes[move] = likes.get(move, 0.0) + u.moves[move] * (0.3 + u.liking) * 0.5
		if from.is_empty() or rng.randf() < 0.4:
			from = u
	# a line out of something it's about, or that somebody here loves
	var about: String = request.get("for", "") if request.get("for", "") != request.get("building", "") else ""
	var words: String = request.get("words", "") if request.get("words", "") != "" else request.get("building", "")
	var said := Grown.wish(words)
	if about == "":
		var named := YourWords._has("^(?:giant|gigantic|enormous|massive|colossal) (\\w+) city$", request.get("building", ""))
		about = said.of if said.of != "" or named == null or said["is"] else named.get_string(1)
	var line := []
	var line_of := ""
	for what: String in [about, f.obsession, world.mind.feelings.obsession]:
		if what != "" and Cards.can_make(what) and (about == what or rng.randf() < 0.6):
			line = Mega.line_from(World.design_of(Cards.recipe(what)).cells)
			if not line.is_empty():
				line_of = what
				break
	if line.is_empty():
		line = Mega.any_line(rng)
	var start := _starts_from(about, words) # soft or not, and out of what
	if not start.from.is_empty() and (about != "" or rng.randf() < 0.7):
		likes.shape = start.from[0] if start.from.size() < 2 else ShapeOf.together(start.from[0], start.from[1])
	likes.soft = 0.0 if said.not else (1.0 if said["is"] or likes.has("shape") and about != "" else (0.75 if likes.has("shape") else 0.4))
	var all := Mega.think(rng, line, line_of, likes)
	var eye := _m.nerves.eye
	if eye.sure() > 0.2: # all of them are good. Which one is beautiful is another question
		var worth := func(row: Array) -> float: return row[0].all + 0.9 * eye.sure() * eye.finds({"kind": "mega", "idea": row[1]})
		all.sort_custom(func(a: Array, b: Array) -> bool: return worth.call(a) > worth.call(b))
	var idea := {}
	var form: Mega.Form
	var at := Vector2.INF
	for row: Array in all.slice(0, 7):
		form = Mega.Form.new(row[1])
		at = Mega.spot_for(world, form, Town.LOBBY.get_center(), rng)
		if at.is_finite():
			idea = row[1]
			break
	if idea.is_empty():
		_since.no_mega = f.age
		return false
	var plan := Mega.made(idea, at, _manner_for(about))
	plan.moving = riding.knows or rng.randf() < 0.35 or Movers.is_in(request.get("words", "")) # nobody wants to walk up all that
	if not Mega.is_sound(plan) or not _all().could_stand(plan, []):
		_since.no_mega = f.age
		return false
	var name: String = request.get("called", "") if request.get("called", "") != "" else Gate.cut(_name_for(form, line_of), 26)
	_b = _all().begin(plan, {"name": name, "for": about, "wished": request.get("by", ""), "words": request.get("words", ""), "building": request.get("building", "")})
	_b.says = form.says.duplicate()
	_b.great = true
	_changed_mind = true
	_since.site = f.age
	_since.no_mega = f.age
	counts.megas = counts.get("megas", 0) + 1
	f.feel("he thought of something enormous", {"interest": 0.45, "joy": 0.3, "pride": 0.2}, "%sI drew twenty-six of them and threw away twenty-five. This one goes up %d steps. %s" % ["%s wants something enormous. Finally. " % Senses._first(f.your_name()) if request.get("by", "") == "you" else "", roundi(form.high / 0.7), form.says[0] if not form.says.is_empty() else "It holds. I checked."])
	if not from.is_empty() and rng.randf() < 0.8:
		f.write("I remembered \"%s\": %s. Mine doesn't look like it at all. It only knows the same thing." % [from.name, from.because])
	if line_of != "":
		f.write("I followed the back of %s with my finger and took only the line. If you ever see %s in it, I did it wrong." % [Feelings.a(line_of), Feelings.a(line_of)])
	f.say("i have an idea! it's going to be huge!|i want to build something really, really big!", "idea", 1.0)
	return true


static func _name_for(form: Mega.Form, line_of: String) -> String:
	var kinds: Array = form.idea.moves.map(func(m: Array) -> String: return m[0])
	var names := {"hang": ["the upside-down town", "the hanging quarter"], "halo": ["the round street", "the crown road", "the ring"], "ribbon": ["the long way up", "the road around it"], "leap": ["the big jump", "the bow"], "gather": ["the held breath", "the tall gathering"],
		"terrace": ["the hill on stilts", "the mountain"], "veil": ["the net", "the big cocoon", "the tower with eyes"], "reach": ["the reaching tower", "the far floors"], "lean": ["the leaning ones", "the friends"], "drum": ["the hollow one", "the tall drum"], "ribs": ["the whale street", "the rib road"], "span": ["the street between", "the two and the street"], "hall": ["the high quarter", "the stacked town"]}
	var out: Array = []
	for k: String in names:
		if kinds.has(k):
			out.append_array(names[k])
	if form.idea.get("skin", {}).get("of", "") != "":
		out.append_array(["the big %s" % form.idea.skin.of, "%s heights" % form.idea.skin.of])
	if line_of != "":
		out.append_array(["the %s towers" % line_of, "%s heights" % line_of])
	return out[int(form.idea.seed) % out.size()] if not out.is_empty() else "the tall one"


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


## Something as big as it really is, see real_thing.gd. He measures and cuts it into blocks while he does something else.
func request_real(name: String, by: String, words := "") -> bool:
	var all := _all()
	if name == "" or all.requests.size() > 4 or all.requests.any(func(r: Dictionary) -> bool: return r.get("real", "") == name):
		return false
	var r := {"for": Gate.cut(name, 40), "by": by, "at": _f().age, "words": words, "building": "", "real": name}
	var near := _m.refer.spot_in(words) if by == "you" else []
	if not near.is_empty():
		r.near = near_of(near)
	all.requests.append(r)
	_is_finding_out(r)
	return true


## He doesn't know yet what it looks like. If it takes forever, he builds a statue of it.
func _is_finding_out(r: Dictionary) -> bool:
	if not r.has("real"):
		return _seeing.get(r.for) is float and sees_first(r.for)
	if r.has("sheet"):
		return false
	var key: String = "real " + r.real
	if not _seeing.has(key):
		_seeing[key] = _f().age
		var what: String = Cards.of(r.real).get("vision", {}).get("what", "") if Cards.of(r.real).get("vision") is Dictionary else ""
		RealThing.plan(_m._world, r.real, what, r.get("words", ""), func(sheet: Dictionary) -> void:
			_seeing.erase(key)
			if sheet.is_empty():
				_as_a_statue(r)
			elif not r.has("sheet"):
				r.sheet = sheet)
	elif _f().age - _seeing[key] > 240.0:
		_seeing.erase(key)
		_as_a_statue(r)
	return r.has("real") and not r.has("sheet")


func _as_a_statue(r: Dictionary) -> void:
	if r.has("sheet"):
		return
	r.erase("real")
	r.building = "statue"
	r.words = "%s big" % r.words


## You gave him a plan, see plan_sheet.gd. Where it goes is his business, how it looks isn't.
func _from_sheet(sheet: Dictionary, r := {}) -> bool:
	var order: Order = _m._order
	var green: bool = sheet.next.kind != "house"
	for i in 6:
		var across: bool = i % 2 == 1 and sheet.as != "copy" # what isn't square lies across every other time
		var size := PlanSheet.size_of(sheet, 0 if across else PlanSheet.DOOR)
		var spot := order.find_plot(size, {}, {}, _m._rng, green)
		if spot.size.x <= 0.0:
			continue
		spot = Rect2(spot.get_center() - size * 0.5, size)
		var c := spot.get_center()
		var sides := [0, 1, 2, 3]
		sides.sort_custom(func(a: int, b: int) -> bool: return Blueprint.out_of(a).dot(c) < Blueprint.out_of(b).dot(c)) # the door to the middle
		if sheet.as == "copy":
			sides = [int(sheet.next.door)]
		for side: int in sides:
			if sheet.as != "copy" and not PlanSheet.size_of(sheet, side).is_equal_approx(size):
				continue
			var plan := PlanSheet.placed(sheet, c, side)
			var door := Vector2(plan.openings[0][0], plan.openings[0][1])
			if not order._plot_is_free(spot, door) or not _all().could_stand(plan, []):
				continue
			var p := order._add_part(spot, "garden" if green else "things", Color(str(sheet.colors[0])), "%s drew the plan. I only had to follow the lines." % Senses._first(_f().your_name()) if not r.has("real") else "As big as a real one. I measured.", door)
			p.name = Gate.cut(sheet.kind, 22)
			p.way = true
			_b = _all().begin(plan, {"part": int(p.id), "name": sheet.kind, "for": sheet.kind if r.has("real") or not green else "", "wished": r.get("by", "you"), "words": r.get("words", ""), "building": ""})
			_changed_mind = r.has("real")
			_since.site = _f().age
			if r.has("real"):
				var big := RealThing.size_for(r.real, r.words)
				_f().feel("he builds something as big as it is", {"interest": 0.35, "joy": 0.15, "pride": 0.1}, "%s is %s. I looked it up. Mine will be, too, or people would step on it." % [Feelings.a(r.real).capitalize(), SizeSense.told(big)])
				_f().say("a real %s is %s! i need a lot of blocks." % [r.real, SizeSense.told(big)], "idea", 0.9)
				return true
			_f().feel("he builds after your plan", {"interest": 0.3, "joy": 0.12}, "The plan says \"%s\". Somebody else drew it, so I don't have to argue with myself. Strange. Quiet." % sheet.kind)
			return true
	return false


func _new_house(p: Dictionary, about: String, by: String) -> Dictionary:
	var all := _all()
	var rng := _m._rng
	var eye := _m.nerves.eye
	var drawn: Array = []
	for i in 1 if eye.sure() < 0.2 and not (by == "you" and split.may_ask()) else 3: # once his eye knows something, he draws a few and lets it choose
		var one := _draw_house(p, about, (by != "" and rng.randf() < 0.55) or GRAND.has(_ordered.get("building", "")) or _ordered.has("grand"))
		if not one.is_empty():
			drawn.append(one)
	var plan := _m.nerves.most_beautiful(drawn)
	if drawn.size() > 1 and _m.senses.ready_for("drew three", 5400.0) and not eye.knows()[0].is_empty():
		_f().write("I drew \"%s\" %s and pinned the drawings up. Then I waited for my eye to go to one. It went to this one. It likes %s." % [p.name, "twice" if drawn.size() == 2 else "three times", eye.knows()[0][0]])
	if plan.is_empty():
		p.no_house = _f().age
		return {}
	var b := all.begin(plan, {"part": int(p.id), "name": _ordered.get("called", p.name), "for": about, "wished": by, "words": _ordered.get("words", ""), "building": _ordered.get("building", "")})
	if _ordered.has("home"):
		b.home = _ordered.home
	_changed_mind = split.begins(b, drawn) if by == "you" else false
	_since.site = _f().age
	if _ordered.has("home"):
		_f().feel("he found a spot for the cat's home", {"interest": 0.3, "joy": 0.15, "pride": 0.1}, "This is where the cat will live. I turned around on it three times, like a cat would. It's right.")
		return b
	if by == "cat" and not p.has("for"):
		_f().feel("he found his next building", {"interest": 0.25, "joy": 0.1}, "\"%s\" gets its walls. The cat asked. I'll leave room in front of every one of them, that's where things want to stand." % p.name)
		return b
	_f().feel("he found his next building", {"interest": 0.25, "joy": 0.1}, ("The cat wants a room for %s. I know exactly how. No I don't. But I will.|A room for %s! I've been waiting for somebody to ask." % [about, about]) if by == "cat" else ("%s asked for a room for %s. A real order!" % [Senses._first(_f().your_name()), about] if by == "you" else "\"%s\" stands out in the open like a table in a field. It needs walls.|There's no roof over \"%s\". That can't stay like that." % [p.name, p.name]))
	return b


## You want it different, whether it stands already or not: what you said changes, the rest stays. false if it can't be.
func redraw(b: Dictionary, words: String) -> bool:
	var all := _all()
	var rng := _m._rng
	var p := _m._world.order.part(int(b.get("part", -1)))
	var old := Buildings.plan_of(b)
	if p.is_empty() or old.is_empty() or not old.kind in ["house", "garden"]:
		return false
	var color := YourWords._has("\\b(%s)\\b" % "|".join(PackedStringArray(Manner.PAINTS.keys())), words)
	var asked := Manner.read(words + (". %s walls" % color.get_string(1).to_lower() if color and not YourWords._has("\\b(?:roof|door|window|column|tile|dome)", words) else ""), b.get("building", ""))
	var plan := {}
	if old.has("work"):
		plan = old.duplicate(true)
		var new := Monument.asked(words, old.work.tall)
		if old.work.form == "machine":
			new.merge(Machine.asked(words), true)
		if new.is_empty(): # he heard that you want something, but not what
			plan.work.way = Monument.felt(_f(), rng).way
		new.erase("way")
		plan.work.merge(new, true)
		plan.work.way.merge(Monument.asked(words, old.work.tall).get("way", {}), true)
		if Monument.tiles(plan.work).x * Halls.TILE > p.area[2] + 0.1: # as big as there is room for it
			while plan.work.tall > Monument.TALL[0] and Monument.tiles(plan.work).x * Halls.TILE > p.area[2] + 0.1:
				plan.work.tall *= 0.95
		plan.work.tall = maxf(plan.work.tall, Monument.TALL[0])
		if plan.work.form == "machine":
			Machine.fit(plan.work)
	elif old.kind == "garden":
		plan = all.plan_garden(p, Manner.with(old.manner, asked, 1.0, rng) if not asked.is_empty() else _manner_for(b.get("for", "")), rng, asked.get("garden", old.get("style", "")))
	else:
		plan = old.duplicate(true)
		var high: float = old.manner.high
		if not asked.is_empty():
			plan.manner = Manner.with(old.manner, asked, 1.0, rng)
		if YourWords._has("\\b(?:bigger|taller|higher|tall|high|huge|floors?|stor(?:y|ey|ies)|upstairs|stairs)\\b", words):
			if plan.has("rise"):
				plan.rise = mini(int(plan.rise) + 1, 3)
			elif plan.get("loft", {}).is_empty() and not b.has("model"):
				all.add_loft(plan, p, rng)
		else:
			plan.manner.high = high # the stairs still have to fit
		plan.openings = all.openings_of(p)
		if asked.is_empty() and plan == old: # he heard that you want something, but not what
			plan.manner = _manner_for(b.get("for", ""))
			plan.manner.high = high
		if YourWords._has("\\b(?:smaller|lower|shorter|less (?:tall|high|big))\\b", words):
			plan.rise = maxi(int(plan.get("rise", 0)) - 1, 0)
		var lead: String = old.get("front", {}).get("lead", "")
		var wish := Front.wish(words)
		var bent := Grown.wish(words)
		if bent.not:
			plan.erase("bent")
		if plan.has("bent"):
			plan.bent = Grown.changed(plan, words, rng, [shape_of(bent.of)] if bent.of != "" and not shape_of(bent.of).is_empty() else [])
		else:
			if bent["is"]: # there's no second floor in one of those
				plan.merge({"loft": {}, "top": "", "sort": "house"}, true)
				plan.gaps = []
				plan.gaps = all._gaps(plan, p)
			_think_about(plan, b.get("for", ""), words)
		if wish.lead == "" and wish.not == "" and lead != "" and not asked.is_empty() and Front.can_have(plan): # that part stays, if nobody said anything about it
			plan.front = Front.think(plan, rng, b.get("for", ""), lead, {lead: 3.0})
	if plan.is_empty() or not all.could_stand(plan, []) and b.plan.is_empty():
		return false
	b.words = (str(b.get("words", "")) + " " + words).strip_edges().right(200)
	all.change(b, plan)
	if is_same(b, _b) and (GOING.has(_m.doing) or STATES.has(_m.doing)):
		_m._stand_still()
		_m._rest()
	_f().feel("you want it different", {"interest": 0.25, "company": 0.1}, "%s wants \"%s\" different. Good. The first drawing is only for warming up." % [Senses._first(_f().your_name()), b.name])
	return true


## What he works on, while he does: a whole house or something bigger, not a street or a garden. 0 to 1, less while he only looks at it.
func is_at_something_big() -> float:
	if _b.is_empty() or _b.get("phase", "") != "work" or not (STATES.has(_m.doing) or GOING.has(_m.doing)) or _m.doing in ["look_in", "look_in_go", "ask_room", "ask_room_go", "stroll", "stroll_go", "water", "water_go"]:
		return 0.0
	var plan := _plan()
	if plan.is_empty() or not plan.kind in ["house", "raised", "measured"] and not _b.has("great") and not plan.has("work"):
		return 0.0
	return 0.45 if _m.doing in ["tea", "tea_go", "stand_back", "clear"] else 1.0


func what_he_builds() -> Dictionary:
	return _b


## It isn't built after all. Whatever he was doing there, he stops.
func dropped(b: Dictionary) -> void:
	if not is_same(b, _b):
		return
	_b = {}
	if GOING.has(_m.doing) or STATES.has(_m.doing):
		_m._stand_still()
		_m._rest()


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
		if _ordered.get("home") is Dictionary: # it said exactly how
			m = Manner.with(m, _ordered.home.how, 1.0, rng)
		if _ordered.get("words", "") != "": # the way you said it
			var asked := Manner.read(_ordered.words, _ordered.building)
			if not asked.is_empty():
				m = Manner.with(m, asked, 1.0, rng)
		if _ordered.has("high"): # something has to fit on the wall
			m.high = clampf(maxf(m.high, _ordered.high), Manner.RANGES.high[0], Manner.RANGES.high[1])
		var curvy := i < 3 and _wants_curves(about)
		var plan := all.plan_house(p, m, rng, "house" if curvy or (high or not _ordered.is_empty()) and i < 3 else ("pavilion" if i == 3 else ""), quirks)
		var grand: Array = _ordered.get("grand", GRAND.get(_ordered.get("building", ""), []))
		var size := size_in(_ordered.get("words", ""))
		if not grand.is_empty() and plan.sort == "house":
			plan.rise = grand[2]
			plan.top = grand[3]
			if grand[3] == "clock" and plan.manner.roof in ["open", "saw", "butterfly", "skyline"]:
				plan.manner.roof = "gable"
		elif plan.sort == "house" and plan.area[2] > 9.0 and rng.randf() < 0.06 and not curvy:
			plan.top = "turrets"
		if size != 0 and plan.sort == "house":
			plan.rise = clampi(int(plan.get("rise", 0)) + (1 if size > 1 else (-2 if size < 0 else 0)), 0, 3)
		if curvy:
			plan.top = ""
			_grow(plan, about, _ordered.get("words", ""))
		if not plan.has("bent") and size > -2 and (high or rng.randf() < 0.35) and plan.sort in ["house", "studio"] and i < 3:
			all.add_loft(plan, p, rng)
		if not all.could_stand(plan, old):
			continue
		if about != "" and Cards.can_make(about):
			var recipe := Cards.recipe(about)
			var colors: Array[Color] = Design.colors_of(recipe)
			if not colors.is_empty():
				Blueprint.picture(plan, recipe, colors)
				plan.thing = about
		_think_about(plan, about, _ordered.get("words", ""))
		return plan
	return {}


## Should this one have no hard corners? When you or the cat say so, always. Otherwise he likes them, and more so the more he saw.
func _wants_curves(about: String) -> bool:
	var asked := Grown.wish(_ordered.get("words", ""))
	if asked["is"] or asked.not:
		return asked["is"]
	if _ordered.has("high") or _ordered.has("home") or _ordered.get("building", "") != "" and GRAND.has(_ordered.building) and _m._rng.randf() < 0.6: # a big picture needs a straight wall
		return false
	if about != "" and (Grown.wish(about).idea != "" or not shape_of(about).is_empty()) and _m._rng.randf() < 0.5:
		return true
	var read := learned.filter(func(m: Dictionary) -> bool: return m.has("grown")).size() + shapes.size() / 3
	var lately := _all().list.slice(-2).filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).has("bent")).size()
	return _m._rng.randf() < 0.36 + minf(read * 0.05, 0.24) - lately * 0.16


## Everything he knows about how that thing is shaped: from its model, from pictures, from what a page said. {} if he never saw one.
func shape_of(what: String) -> Dictionary:
	var out := ShapeOf.known(what)
	for s: Dictionary in shapes:
		if s.of.to_lower() == what.to_lower() or not out.is_empty() and s.of.to_lower() == out.of.to_lower():
			out = ShapeOf.together(out, s)
	return out


## He saw how something is shaped. Whatever it was: one day it may be how a house is shaped.
func _saw_shape(new: Dictionary, liking: float) -> void:
	if new.is_empty() or not _his() or not Gate.kind_words(new.of):
		return
	for i in shapes.size():
		if shapes[i].of.to_lower() == new.of.to_lower():
			new = ShapeOf.together(shapes[i], new)
			new.liking = maxf(liking, shapes[i].get("liking", 0.0))
			shapes[i] = new
			return
	new.liking = snappedf(liking, 0.01)
	shapes.append(new)
	if shapes.size() > KEEPS: # the one he liked least goes
		var least := 0
		for i in shapes.size() - 1:
			if shapes[i].liking < shapes[least].liking:
				least = i
		shapes.remove_at(least)
	if not new.saw.is_empty() and _m.senses.ready_for("saw a shape", 700.0):
		_f().feel("he looked at how something is shaped", {"interest": 0.2, "joy": 0.05}, "\"%s\". I looked at it for a while, and %s. A house could do that.|I don't care what \"%s\" is for. But %s, and I keep thinking about that with a door in it." % [new.of, new.saw[0], new.of, new.saw[-1]])


## A picture of any thing, not only of buildings.
func notices(picture: Image, name: String, liking: float) -> void:
	if name != "" and _his():
		_saw_shape(ShapeOf.from_picture(picture, Gate.cut(name, 40)), liking)


## Where the next one starts: what you said, what it's for, something he saw, or nothing at all.
func _starts_from(about: String, words: String) -> Dictionary:
	var rng := _m._rng
	var asked := Grown.wish(words)
	var out := {"idea": asked.idea, "soft": asked.soft, "broken": asked.broken, "from": []}
	if asked.of != "":
		var s := shape_of(asked.of)
		if not s.is_empty():
			out.from = [s]
		elif asked.idea == "":
			out.soft = true
		return out
	if asked.idea != "" or asked.soft:
		return out
	if about != "":
		var s := shape_of(about)
		if not s.is_empty() and rng.randf() < 0.65:
			out.from = [s]
			return out
		if Grown.wish(about).idea != "" and rng.randf() < 0.6:
			out.idea = Grown.wish(about).idea
			return out
	if asked["is"]:
		out.soft = not asked.broken and rng.randf() < 0.65 or asked.broken and rng.randf() < 0.3
		return out
	var way := rng.randf()
	if way < 0.45:
		var could := shapes.duplicate()
		var names := [_f().obsession, _m._world.mind.feelings.obsession]
		for item in _m._world.items: # whatever stands around here
			if item.type == "piece" and rng.randf() < 0.3 and names.size() < 9:
				names.append(World.name_of(item))
		for name: String in names:
			var s := shape_of(name)
			if not s.is_empty():
				could.append(s)
		if not could.is_empty():
			out.from = [could[rng.randi() % could.size()]]
			var other: Dictionary = could[rng.randi() % could.size()]
			if other.of != out.from[0].of and rng.randf() < 0.5:
				out.from.append(other)
			out.soft = rng.randf() < 0.45
			return out
	out.soft = way < 0.8
	out.broken = way > 0.97 and _ordered.is_empty() and built > 3
	return out


## Bends it. Nothing changes if it can't be.
func _grow(plan: Dictionary, about: String, words: String) -> void:
	plan.erase("bent")
	if not Grown.can_have(plan):
		return
	var before := [] # each one is new
	for b in _all().list:
		var g: Dictionary = Buildings.plan_of(b).get("bent", {})
		if not g.is_empty() and Buildings.plan_of(b).seed != plan.seed:
			before.append(g)
	plan.erase("front")
	plan.quirks = [] # the whole house is one
	var from := _starts_from(about, words)
	plan.bent = Grown.think(plan, _m._rng, from, before.slice(-8))
	if not from.from.is_empty() and Manner.read(words, "").get("colors", []).is_empty() and _m._rng.randf() < 0.6: # and something of its colors
		var card: String = from.from[0].of if Cards.can_make(from.from[0].of) else Cards.named(from.from[0].of)
		if card != "" and Cards.can_make(card):
			var colors := Design.colors_of(Cards.recipe(card))
			if colors.size() >= 4:
				plan.manner.colors = colors.slice(0, 4).map(func(c: Color) -> String: return c.to_html(false))


## How it looks from outside. He thinks about what he read, about what you said, and about what stands here already.
func _think_about(plan: Dictionary, about: String, words: String) -> void:
	if plan.has("bent"): # that says it all
		return
	if Grown.wish(words)["is"]:
		_grow(plan, about, words)
		if plan.has("bent"):
			return
	plan.erase("front")
	var likes := {}
	for m: Dictionary in learned:
		if m.get("front") is String:
			likes[m.front] = minf(likes.get(m.front, 0.0) + 0.12, 0.5)
	var before := _all().list.filter(func(b: Dictionary) -> bool: return not Buildings.plan_of(b).get("front", {}).is_empty() and Buildings.plan_of(b).get("seed") != plan.get("seed"))
	for i in before.size(): # not the same again, and the ones he just built least of all
		var lead: String = Buildings.plan_of(before[i]).front.lead
		likes[lead] = likes.get(lead, 0.0) - (0.9 if i >= before.size() - 2 else (0.3 if i >= before.size() - 5 else 0.0))
	var wish := Front.wish(words)
	if wish.not != "":
		likes[wish.not] = -9.0
	var front := Front.think(plan, _m._rng, about, wish.lead, likes)
	if not front.is_empty():
		plan.front = front


## How big somebody wants it: -2 tiny, -1 small, 0 they didn't say, 1 big, 2 huge. Only what they say about the building counts, not about who it's for.
static func size_in(words: String) -> int:
	var cut := YourWords._has("^(.*?)(?:\\b(?:for|about|with|where|that|full of)\\b|$)", words)
	var mine := cut.get_string(1) if cut else words
	for row: Array in [["tiny|teeny|itty|mini|miniature|micro|minuscule|smallest|teensy|weensy|wee", -2], ["huge|giant|enormous|gigantic|massive|colossal|humongous|immense|biggest|ginormous|monster|mega", 2],
			["small|little|cozy|cosy|compact|smaller|modest", -1], ["big|large|spacious|bigger|roomy|grand|great", 1]]:
		if YourWords._has("\\b(?:%s)\\b" % row[0], mine):
			return row[1]
	return 0


## In tiles. grand: a line of GRAND, or [].
func _tiles_for(size: int, grand: Array) -> Vector2i:
	if size == 0:
		return Vector2i(grand[0], grand[1]) if not grand.is_empty() else Vector2i.ZERO
	var t := Vector2(grand[0], grand[1]) if not grand.is_empty() else Vector2(_m._rng.randf_range(5.6, 7.2), _m._rng.randf_range(5.6, 7.2))
	t *= {-2: 0.62, -1: 0.8, 1: 1.25, 2: 1.65}[size]
	return Vector2i(clampi(roundi(t.x), 4, 13), clampi(roundi(t.y), 4, 13))


# --- Step by step --------------------------------------------------------------------------

func next(doing: String) -> void:
	if doing.begins_with("ride"):
		riding.next(doing)
		return
	if doing.begins_with("mech"):
		operating.next(doing)
		return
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
			_f().say("it's done! come and see!|finally done! do you like it?|ta-da!", "happy", 0.95)
		"ribbon": _cut(_m.whose)
		"carve_go": _m._be("carve", 7.0)
		"carve": _carved()
		"up_go":
			_climb = 0.0
			_top = 0.0
			_waits_there = -1.0
			_m._be("up", 120.0 if _high.is_empty() else 1500.0)
		"up": _down_again()
		"water_go": _m._be("water", 4.0)
		"water": _watered()
		"model_go": _m._be("model", _m._rng.randf_range(9.0, 14.0))
		"model": _saw_it_all()
		"stroll_go":
			_m._be("stroll", _m._rng.randf_range(5.0, 11.0))
		"stroll": _walk_on()
		"ask_room_go": _ask()
		"look_on_go": _m._be("look_on", _m._rng.randf_range(14.0, 30.0))
		"look_on": _watched()
		"ask_room": _m._rest()
		"look_in_go": _look_around()
		"look_in": _seen_enough()
		_: _m._rest()


## What he's at, in words, or "" if it isn't about building.
func doing_now() -> String:
	if _his() and is_beginning():
		var first := city.told()
		if first != "":
			return first
	if not _m.doing in STATES and not _m.doing in GOING:
		return ""
	var it := str(_b.get("name", ""))
	if it == "" or not Gate.kind_words(it):
		it = "a building"
	elif it == "home":
		it = "the cat's home"
	elif not RegEx.create_from_string("(?i)^(?:the|a|an|my|your|our) |'s ").search(it):
		it = "the " + it
	match _m.doing:
		"measure_out", "measure": return "measuring the ground for %s" % it
		"sketch_go", "sketch": return "drawing the plan for %s" % it
		"permit_go", "permit": return "making sure nobody minds %s" % it
		"clear": return "making room for %s" % it
		"raise_go", "raise": return "building %s" % it
		"stand_back": return "looking at %s from a distance" % it
		"tea_go", "tea": return "having a tea break"
		"knock_go", "knock": return "checking if %s holds" % it
		"ribbon_go", "ribbon": return "opening %s" % it
		"carve_go", "carve": return "making a pedestal"
		"up_go", "up": return "climbing up %s" % it
		"ask_room_go", "ask_room": return "asking for a place to live" if _asks == "home" else "asking for a building"
		"look_on_go", "look_on": return "watching %s get built" % it
		"look_in_go", "look_in": return "looking around in %s" % it
		"water_go", "water": return "watering the plants"
		"model_go", "model": return "looking at a small model of %s" % it
		"stroll_go", "stroll": return "taking a walk through the garden"
		"ride_go", "ride_to", "ride_back", "ride_look", "ride", "ride_against": return "riding a moving walkway"
		"mech_go", "mech_look", "mech_on", "mech", "mech_off": return "trying out a machine"
	return ""


## He can't get to where he wanted to go. Then from here: a builder has long arms and a loud voice.
func blocked() -> void:
	match _m.doing:
		"measure_out", "sketch_go", "permit_go", "raise_go", "tea_go", "knock_go", "ribbon_go", "carve_go": next(_m.doing)
		_: _m._rest()


## Something else came up. Whatever he was in the middle of stays as it is.
func stop() -> void:
	_high = {}
	if _m.cat.level < 4.0:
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
	if _plan().kind == "mega": # where its feet will be
		var foot := Mega.corners(_plan())[_round]
		_go("measure_out", foot)
		_spot = Vector3(foot.x, 0.3, foot.y)
		return
	var c: Vector2 = [a.end, Vector2(a.position.x, a.end.y), a.position, Vector2(a.end.x, a.position.y)][_round]
	_go("measure_out", c + (c - a.get_center()).normalized() * 0.9)
	_spot = Vector3(c.x, 0.3, c.y)


func _put_a_stake() -> void:
	if _again:
		_again = false
		_f().say("%d steps. yes, still %d." % [_paces(), _paces()], "idea", 0.75)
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
		o.feelings.say("okay, but i want to keep the door.|yes, walls are fine!", "happy", 0.8)
		_f().feel("the cat said yes", {"joy": 0.12, "them.liking": 0.05}, "")
		_to_the_drawing()
	else:
		o.feelings.say("no, please leave that one.", "scared", 0.9)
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
	if plan.kind == "street":
		var r := Streets.runs(plan)[0]
		if plan.key == "lobby":
			return Vector2(r.end.x - 4.0, r.end.y - 4.0)
		return r.get_center().move_toward(_m._here(), minf(_m._here().distance_to(r.get_center()), maxf(r.size.x, r.size.y) * 0.4))
	if plan.kind == "arcade":
		var a: Array = Blueprint.arches(plan)[0]
		return a[0] + a[1].orthogonal() * (plan.wide * 0.5 + 1.6)
	var p := Vector2(plan.openings[0][0], plan.openings[0][1])
	if plan.kind == "mega":
		return p + (p - Mega.hub_of(plan)).normalized() * 6.0
	var d := (p - _area().get_center()).normalized().round()
	return p + d * 2.4 + d.orthogonal() * 1.2


func _begin_drawing() -> void:
	var s := _all().shown(_b)
	if s == null:
		_m._rest()
		return
	s.think()
	_batch = 0
	_m._be("sketch", _m._rng.randf_range(11.0, 16.0))
	var to := (_area().get_center() - _m._here()).normalized()
	var at := _m._here() + to * 1.35
	_spot = Vector3(at.x, 0.0, at.y)
	_top = atan2(-to.x, -to.y)


func _drawn() -> void:
	if split.asks(_b):
		_m._be("sketch", Split.WAITS + 4.0)
		return
	var p := _m._world.order.part(int(_b.get("part", -1)))
	if not _changed_mind and _plan().kind == "house" and _b.plan.is_empty() and not p.is_empty() and _m._rng.randf() < 0.3:
		_changed_mind = true
		_ordered = _b if _b.get("words", "") != "" or _b.has("home") else {}
		var plan := _draw_house(p, _b.for, not _b.next.get("loft", {}).is_empty())
		_ordered = {}
		if not plan.is_empty():
			counts.changed_mind = counts.get("changed_mind", 0) + 1
			_f().feel("he changed his mind over the drawing", {"interest": 0.12}, "No. That roof looked like a hat somebody sat on. I drew it again, with %s." % Manner.told(plan.manner).get_slice(" and ", 0))
			_f().say("no, that's not right. i'll draw it again.", "idea", 0.8)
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
	_f().write("The drawing is done. \"%s\" gets %s." % [_b.name, _told(_plan())])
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
		_f().say("we don't need this anymore.", "idea", 0.6)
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
	if _way_comes_first():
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
				_f().say("careful, i'm building here!|can you move a bit? there's going to be a wall here.", "idea", 0.9)
			_m._be("stand_back", 4.0)
			return
		if _is_in_his_own_wall(): # first he steps out of it
			return
		s.make_solid(_b.next)
	var stage := s.stage()
	if (stage >= 5 or _is_high()) and s.site and _b.step >= s.gone:
		s.site.raise_crane()
	if _makes_room():
		return
	var to := s.next_spot()
	var spot := Vector2(to.x, to.z)
	if _is_high(): # he stands where he sees it, and the crane does the high part
		var at := _outside()
		if _m._here().distance_to(at) < 9.0:
			_batch = 0
			_m._be("raise", 60.0)
			return
		spot = at + Vector2.from_angle(_m._rng.randf() * TAU) * 3.0
	elif stage >= 5: # from out here he sees what the crane does
		var c := _area().get_center()
		if _m._here().distance_to(c) < _area().size.length() * 0.5 + 2.5 and not _area().has_point(_m._here()) and _m._rng.randf() < 0.6: # he's fine where he is
			_batch = 0
			_m._be("raise", 60.0)
			return
		spot = c + (_m._here() - c).normalized().rotated(_m._rng.randf_range(-0.6, 0.6)) * (_area().size.length() * 0.5 + 1.0)
	elif _m._here().distance_to(spot) < 6.5:
		_batch = 0
		_m._be("raise", 60.0)
		return
	spot = _m._world.ground.nearest_free(_not_on_top_of_anybody(spot))
	if _m._world.ground.path(_m._here(), spot).is_empty():
		_batch = 0
		_m._be("raise", 60.0) # he throws them from here
		return
	_go("raise_go", spot)


## A step away from whoever is there already.
func _not_on_top_of_anybody(spot: Vector2) -> Vector2:
	for p: Vector2 in _m._others():
		if spot.distance_to(p) < 1.3:
			spot = p + ((spot - p).normalized() if spot.distance_to(p) > 0.05 else (_m._here() - p).normalized()) * 1.5
	return spot


## Somebody came and sat down right beside him: then he goes on from over there.
func _makes_room() -> bool:
	var here := _m._here()
	var close := _m._others().filter(func(p: Vector2) -> bool: return p.distance_to(here) < 0.8)
	if close.is_empty() or not _m.senses.ready_for("made room", 6.0):
		return false
	for i in 24:
		var to := here + Vector2.from_angle(i * 2.4) * (0.9 + i * 0.08)
		if _m._others().all(func(p: Vector2) -> bool: return p.distance_to(to) > 1.3) and _m._world.ground.is_walkable(to) and not _m._world.ground.path(here, to).is_empty():
			_go("raise_go", to)
			return true
	return false


## What he gets faster at: houses, streets, gardens, arches, each for itself.
func craft() -> String:
	if _plan().has("work"):
		return "monuments"
	return {"house": "houses", "mega": "towers", "street": "streets", "garden": "gardens", "arcade": "arches"}.get(_plan().kind, "houses")


## Where the walls are about to be. He goes on beside them.
func _is_in_his_own_wall() -> bool:
	var solids := Blueprint.solids(_b.next)
	var here := _m._here()
	var is_free := func(p: Vector2) -> bool: return not solids.any(func(r: Rect2) -> bool: return r.grow(0.75).has_point(p))
	if is_free.call(here):
		return false
	for i in 40:
		var to := here + Vector2.from_angle(i * 2.4) * (0.8 + i * 0.1)
		if is_free.call(to) and _m._world.ground.is_walkable(to) and not _m._world.ground.path(here, to).is_empty():
			_go("raise_go", to)
			return true
	return false


func _nobody_in_the_way(s: Buildings.Shown) -> bool:
	var there: Array[Vector2] = _m._others()
	return not Blueprint.solids(_b.next).any(func(r: Rect2) -> bool: return there.any(func(p: Vector2) -> bool: return r.grow(0.72).has_point(p)))


func _raise(delta: float) -> void:
	var s := _all().shown(_b)
	if s == null or not _b.has("next"):
		_m._rest()
		return
	_m._squeeze_past(delta) # somebody who comes too close
	_wait -= delta * _m._look.walk
	_tapped -= delta
	if _tapped <= 0.0:
		_tapped = 0.55
		_m.cat.tap()
	while _wait <= 0.0 and s.left() > 0:
		_wait += EVERY / _f().pace_at(craft()) * (0.4 if _is_high() else 1.0) * (0.12 if _plan().kind == "street" and (s.stage() >= 6 or _b.step < s.gone) else 1.0) # with a crane that never sleeps. And what stands around on a square, or goes, is quick
		var stage := s.stage()
		var there := s.next_spot()
		_spot = there
		var down: bool = _b.step < s.gone
		var from: Vector3 = _m.cat.position + Vector3(0, 1.2, 0)
		if s.site and s.site.crane_tip().is_finite() and (stage >= 5 or _is_high()) and not down:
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
		if _batch >= 180 or (_batch > 48 and far > 9.0 and s.stage() < 5 and not _is_high()):
			_m._be("stand_back", 0.2)
			return


## Too high to do it from the ground.
func _is_high() -> bool:
	return _plan().get("kind", "") in ["mega", "raised", "measured"] or _plan().get("work", {}).get("real") == true and _plan().work.tall > 5.0


## A part of it stands. He steps back, says something, or takes a break. Sometimes that's enough for now.
func _part_is_done(stage: int) -> void:
	var f := _f()
	var r := _m._rng
	match stage if _plan().kind == "house" else -1:
		1: f.feel("the frame stands", {"pride": 0.08}, "The frame of \"%s\" stands. You can walk through all the walls. For now." % _b.name)
		2: f.feel("the walls are up", {"pride": 0.1, "calm": 0.05}, "All the walls of \"%s\" are up. It's quieter in there already." % _b.name)
		4: f.feel("there are stairs", {"pride": 0.12, "joy": 0.08}, "There are stairs now. I went up and down twice to be sure they do both.")
		5: f.feel("the roof is on", {"pride": 0.12, "joy": 0.1}, "The roof is on. Now it's a building and not a fence.")
	if _plan().kind == "mega":
		f.feel("another piece of it stands", {"pride": 0.12, "joy": 0.06}, ["\"%s\" has feet now. Everything else is just going up.", "\"%s\" is higher than my house. I waved at it.", "I can't throw that high any more. The crane does it. I point.", "There are houses on it already, and it isn't even done. Somebody could live there and hear me work.", "I looked up at \"%s\" and fell over. That's a good sign."][clampi(stage, 0, 4)].replace("%s", _b.name))
	if r.randf() < 0.3 and _all().shown(_b).pile.is_finite():
		_go("tea_go", _near(_all().shown(_b).pile, 1.3))
	elif r.randf() < 0.14 and not is_first_job():
		_since.rest = f.age
		f.write("Enough for now. It won't run away. It has a foundation.")
		_m._rest()
	else:
		_m._be("stand_back", r.randf_range(2.0, 4.0) / _f().pace_at(craft()))


# 5. He goes around and knocks on everything. Something is always not straight.
func _knock_on() -> void:
	var s := _all().shown(_b)
	if s and s.site and _round == 0:
		s.site.take_down()
	if _round >= 3 or _plan().kind != "house" and _round >= 1:
		_b.phase = "open"
		if _plan().kind != "house" or not _b.plan.is_empty(): # nobody cuts a ribbon for a doorway
			_is_finished()
			return
		if s.site:
			s.site.hang_ribbon()
		_to_the_ribbon()
		return
	var a := _area()
	var c := a.get_center()
	if _plan().kind == "mega":
		var foot := Mega.corners(_plan())[0]
		_spot = Vector3(foot.x, 1.1, foot.y)
		_go("knock_go", foot)
		return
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
		_f().say("oh, this one isn't straight.", "idea", 0.75)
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
	f.has_built(craft(), 1.0 if first else 0.4)
	counts.finished = counts.get("finished", 0) + 1
	_b.changed = f.age
	if first:
		var p := world.order.part(int(_b.get("part", -1)))
		if not p.is_empty():
			_b.name = p.name
		f.feel("he finished a building", {"pride": 0.4, "joy": 0.25, "calm": 0.1}, "\"%s\" is finished. It has %s.%s" % [_b.name, _told(plan), " I got that from \"%s\"." % plan.manner.from if plan.manner.get("from", "") != "" else ""])
		if world.friend and is_same(_b, _workshop()) and _all().with_model().is_empty() and _all().put_model(_b):
			f.feel("he made a model of everything", {"pride": 0.2, "interest": 0.2}, "I put a table in \"%s\" and built all of it again, small. Now I can see where everything should have gone." % _b.name)
		_invent()
		if plan.kind == "mega":
			_since.erase("upstairs") # and now he has to go up there
			f.say("look up there! i built that!|it's so high! and it holds!", "happy", 1.0)
			var o := world.other_of(_m.whose)
			if o:
				o.feelings.feel("it saw how high that is", {"interest": 0.35, "joy": 0.15, "them.liking": 0.08}, "I looked up at \"%s\" and kept looking up. There are little houses on it. He made a place where the sky was." % _b.name)
				o.architect._since.erase("upstairs")
		if plan.has("bent"):
			for one: String in plan.bent.says.slice(0, 2):
				f.write(one.left(1).to_upper() + one.substr(1))
			f.say("look, it's all round! no corners!|i made this one without any corners. do you like it?", "happy", 1.0)
		if plan.has("front") and not plan.front.says.is_empty():
			f.write("\"%s\" has %s. %s" % [_b.name, Front.told(plan.front), Exchange.first_part(plan.front.says[0]).left(1).to_upper() + Exchange.first_part(plan.front.says[0]).substr(1)])
		if not plan.quirks.is_empty():
			var q: String = plan.quirks[0]
			f.write({"crooked window": "One window hangs a little. I saw it. It stays. It's looking at something.", "odd block": "There's one block in there that doesn't belong. That's how it knows it's mine.", "mouse door": "I made a small door as well. Nobody asked. Somebody small will be glad.",
				"door to nowhere": "One door goes nowhere. It isn't a mistake. It's a door that's resting.", "stairs to nowhere": "There are four steps on the outside that lead to the wall. In case the wall wants to come down.", "patchwork": "One side came out in another color. I ran out, and then I liked it.",
				"too many lamps": "Five lamps. One would have been enough. But then there would be only one.", "one short corner": "One corner is shorter than the others. It's still growing."}.get(q, ""))
		if _b.has("home"):
			world.mind.feelings.feel("it has a home", {"joy": 0.45, "them.liking": 0.18, "them.trust": 0.15, "safety": 0.4, "calm": 0.2}, "I have a home. It has %s, like I said. Now I'll put my things in it." % Manner.told(plan.manner))
			world.mind.feelings.say("that's my home! i love it.", "happy", 0.95)
		elif _b.get("wished", "") == "cat":
			if _b.for == "" or not world.order.part(int(_b.get("part", -1))).has("for"):
				world.mind.feelings.feel("it got the walls it asked for", {"joy": 0.35, "them.liking": 0.12, "them.trust": 0.12, "safety": 0.15}, "\"%s\" has walls now. I know exactly what goes in front of which one." % _b.name)
				world.mind.feelings.say("now it has walls! nice.|wow, a real room!", "happy", 0.95)
				_since.build = f.age
				_m._rest()
				return
			world.mind.feelings.feel("it got the room it asked for", {"joy": 0.4, "them.liking": 0.15, "them.trust": 0.12, "safety": 0.15}, "He built it. A whole room for %s. Everything about %s can live there now." % [_b.for, _b.for])
			world.mind.feelings.say("now it has its own room!", "happy", 0.95)
	else:
		f.feel("he changed a building", {"pride": 0.2, "joy": 0.12}, {"doorway": "\"%s\" has another door now. The way goes right through.", "belts": "The floor in \"%s\" walks by itself now. I only had to explain it to the motor once.", "longer": "\"%s\" got longer. Everything ends where I stop. That's a lot to be in charge of.", "better": "\"%s\" looks like I meant it now.", "loft": "\"%s\" has an upstairs now. Everything looks smaller from there, even the cat."}.get(_b.get("why", ""), "\"%s\" is different now. Better different.") % _b.name if _b.get("why", "") != "arches" else "")
	_since.build = f.age
	if not first and _b.get("why", "") == "belts": # whoever builds it tries it first
		_b.wished = ""
		_since.erase("ride")
		var o := world.other_of(_m.whose)
		if o:
			o.architect._since.erase("ride")
		if riding.start():
			return
	_m._rest()


# --- Styles of his own ---------------------------------------------------------------------

## Two things he read about that have nothing to do with each other become one that nobody has seen. It stays with him.
func _invent() -> void:
	var real := learned.filter(func(m: Dictionary) -> bool: return not m.has("own"))
	if real.size() < 3 or built < 3 or built % 3 != 0:
		return
	var a: Dictionary = real[_m._rng.randi() % real.size()]
	var b: Dictionary = real[_m._rng.randi() % real.size()]
	if a.name == b.name:
		return
	var new := a.duplicate(true)
	for field: String in b:
		if not field in ["name", "from", "why", "liking", "skyline"] and (not new.has(field) or _m._rng.randf() < 0.5) and not (field == "roof" and b.roof == "skyline"):
			new[field] = b[field].duplicate() if b[field] is Array else b[field]
	for field: String in ["steep", "eaves", "wide", "tall"]: # and one thing goes too far
		if new.has(field) and _m._rng.randf() < 0.4:
			new[field] = Manner.RANGES[field][_m._rng.randi() % 2]
	new.name = Gate.cut("%s, but %s" % [a.name, b.name], 40)
	new.own = true
	new.liking = 1.0
	new.why = {"roof": "it myself"}
	if not _can_be_used(new) or learned.any(func(m: Dictionary) -> bool: return m.name == new.name):
		return
	learned.append(new)
	if learned.size() > KEEPS:
		learned.pop_front()
	counts.invented = counts.get("invented", 0) + 1
	_f().feel("he invented a way to build", {"joy": 0.3, "pride": 0.25, "interest": 0.2}, "\"%s\" and \"%s\". Nobody ever put those two in one wall. I don't know why. I'm shaking a little. This is mine now." % [a.name, b.name])


# --- Gardens and the city ------------------------------------------------------------------

func _gardens() -> Array:
	return _all().done().filter(func(b: Dictionary) -> bool: return b.plan.kind == "garden")


func _thirsty() -> Dictionary:
	var all := _gardens().filter(func(b: Dictionary) -> bool: return not b.plan.has("work") and (b.plan.grown < 1.0 or _f().age - b.get("cut", b.born) > 3000.0))
	return all[_m._rng.randi() % all.size()] if not all.is_empty() else {}


## Somewhere in the garden that has something: a tree, a bench, the middle.
func _to_a_tree(state := "water_go") -> void:
	var l := Garden.layout(_b.plan)
	var spots: Array = l.trees.map(func(t: Array) -> Vector2: return t[0]) + (l.things.map(func(t: Array) -> Vector2: return t[1]) if state != "water_go" or l.trees.is_empty() else [])
	var at: Vector2 = _area().get_center() + (spots[_m._rng.randi() % spots.size()] if not spots.is_empty() else Vector2(_m._rng.randf_range(-2.0, 2.0), _m._rng.randf_range(-2.0, 2.0)))
	_spot = Vector3(at.x, 1.0, at.y)
	_go(state, _near(at, 1.3))


func _watered() -> void:
	_round += 1
	if not _all().list.has(_b) or _b.phase != "done":
		_m._rest()
		return
	if _round < 3:
		_to_a_tree()
		return
	var young: bool = _b.plan.grown < 1.0
	_all().grow(_b, 0.14)
	_b.cut = _f().age
	_f().feel("he looked after a garden", {"calm": 0.2, "joy": 0.08, "pride": 0.06}, ("I gave every tree in \"%s\" water and a compliment. One of them needed it.|\"%s\" is taller than yesterday. I measured with my arm. My arm is the same." if young else "I cut the corners of \"%s\" again. Grass forgets where it ends.|Nothing to do in \"%s\". I moved one leaf. Now it's right.") % [_b.name, _b.name])
	_m._rest()


func _walk_on() -> void:
	if not _all().list.has(_b) or _b.plan.is_empty():
		_m._rest()
		return
	_round += 1
	if _round <= 3:
		_to_a_tree("stroll_go")
		return
	var said: Dictionary = {"wild": "There's a leaf on the water in \"%s\". It has nowhere to be. Me too.", "zen": "Somebody drew lines in the stones. I walked beside them, not on them.", "maze": "I got lost in \"%s\". It was nice. Then I got found, by me.", "parterre": "In \"%s\" the left side is the same as the right side. I checked it all.",
		"orchard": "The trees in \"%s\" stand in line. They're waiting for something. I waited with them.", "square": "I sat in the middle of \"%s\". Everything goes past there, even if nobody does.", "vegetables": "Rows and rows. \"%s\" is organized. I trust it.", "monument": "I looked up at \"%s\" until my neck was tired. It didn't look down."}
	var words: String = said[_b.plan.style]
	_f().feel("it walked in a garden", {"calm": 0.22, "joy": 0.1, "safety": 0.05}, words.replace("%s", _b.name) if not _his() else "I walked through \"%s\" as if I hadn't made it. It's good. Whoever made it is good." % _b.name)
	_m._rest()


## The city from above. He sees what's missing, and then he can't wait.
func _saw_it_all() -> void:
	var all := _all()
	var houses := all.done().filter(func(b: Dictionary) -> bool: return b.plan.kind == "house").size()
	_since.build = minf(_since.get("build", -1e5), _f().age - 700.0)
	_f().feel("he looked at his city from above", {"interest": 0.2, "pride": 0.12, "calm": 0.08}, "%d buildings, %d gardens. From above you can see what they're doing. They're all facing each other like they're about to talk.|I moved the small houses around on the table until it was right. Now I have to make the big ones agree.|There's a hole in the city. Nobody can see it from down there. I can." % [houses, _gardens().size()])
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
	var all := _all().done().filter(func(b: Dictionary) -> bool: return not b.plan.get("loft", {}).is_empty() or b.plan.kind == "mega")
	return all[_m._rng.randi() % all.size()] if not all.is_empty() else {}


func _head_up() -> bool:
	_high = {}
	if _b.plan.kind == "mega":
		return _head_high(_all().ways.view(_b, _m._rng))
	var o := _m._world.other_of(_m.whose)
	if o and o.doing in ["up", "up_go"] and is_same(o.architect._b, _b): # those stairs are for one at a time
		return false
	_path = Blueprint.way_up(_b.plan)
	var foot := Vector2(_path[0].x, _path[0].z)
	var free := _m._world.ground.nearest_free(foot)
	if free.distance_to(foot) > 1.2 or _m._world.ground.path(_m._here(), free).is_empty():
		return false
	_go("up_go", free)
	return true


## Up the stairs, along the loft, a long look, and down again.
func _on_the_stairs(delta: float) -> void:
	if not _high.is_empty():
		_way_up(delta)
		return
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


## Two of them on the same way, high up: each goes a little to its own right, and they are past each other.
func _make_way(delta: float) -> void:
	var o := _m._world.other_of(_m.whose)
	if o == null or _high.is_empty() or _m.doing != "up" or not _high.get("lift", {}).is_empty() or absf(o.cat.level - _m.cat.level) > 0.9:
		return
	var off := _m._here() - o._here()
	if off.length() > 0.9:
		return
	var away := off.normalized() if off.length() > 0.05 else Vector2(1 if _his() else -1, 0)
	away = (away + away.orthogonal() * 0.7).normalized() * delta * 2.4
	_m.cat.position.x += away.x
	_m.cat.position.z += away.y


## Up one of the very big ones: the road, or the lift if it's in a hurry. to: a spot up there, in the world.
func _head_high(to: Vector3) -> bool:
	var ways := _all().ways
	if not to.is_finite():
		return false
	var here := _m.cat.position
	var path := ways.route(here, to, _m._rng.randf() < 0.75)
	if path.is_empty() or path.size() > 70: # nobody walks up fifty meters when there is a lift
		path = ways.route(here, to)
	if path.is_empty() or path.size() > 130:
		return false
	_high = {"path": path, "i": 0, "back": false, "lift": {}, "looks": 0, "born": _f().age}
	var foot := Vector2(path[0][0].x, path[0][0].z)
	var free := _m._world.ground.nearest_free(foot)
	if _m._world.ground.path(_m._here(), free).is_empty():
		_high = {}
		return false
	_go("up_go", free)
	return true


## One step after another along the ways, over floors and bridges, and in the lift.
func _way_up(delta: float) -> void:
	var f := _f()
	var stands := Vector3(_m.cat.position.x, _m.cat.level, _m.cat.position.z)
	if _waits_there > 0.0:
		_waits_there -= delta
		_m.cat.speed = 0.0
		if _waits_there > 0.0:
			return
		_high.looks += 1
		var next_one := _all().ways.view(_b, _m._rng) if _high.looks < 3 and f.age - _high.born < 150.0 and _m._rng.randf() < 0.55 else Vector3.INF
		var way: Array = _all().ways.route(stands, next_one) if next_one.is_finite() else []
		if way.is_empty() or way.size() > 90: # home, then
			way = _all().ways.route(stands, Vector3(_high.path[0][0]) * Vector3(1, 0, 1)) if not _high.back else []
			_high.back = true
		if way.is_empty():
			_down_again()
			return
		if not _high.back:
			_high.path = way
		else:
			_high.path = way
		_high.i = 0
		return
	var path: Array = _high.path
	if _high.i != _high.get("was", [-1])[0] or absf(_m.cat.level - _high.was[1]) > 1.0:
		_high.was = [_high.i, _m.cat.level, f.age]
	elif f.age - _high.was[2] > 75.0: # that lift doesn't come. On foot, then
		var on_foot: Array = _all().ways.route(stands, path[-1][0], false) if not _high.has("walks") else []
		if on_foot.is_empty():
			_down_again()
			return
		_high.merge({"path": on_foot, "i": 0, "lift": {}, "walks": true}, true)
		_high.was = [0, _m.cat.level, f.age]
		return
	if _high.i >= path.size():
		if _high.back:
			_down_again()
			return
		_waits_there = _m._rng.randf_range(9.0, 20.0)
		_look_down()
		return
	var to: Vector3 = path[_high.i][0]
	var at := Vector3(_m.cat.position.x, _m.cat.level, _m.cat.position.z)
	var lift: Dictionary = _high.lift
	if path[_high.i][1]: # in a lift, or waiting for one
		if lift.is_empty():
			lift = _all().ways.lift_at(to)
			_high.lift = lift
		if lift.is_empty():
			_high.i += 1
			return
		var inside := Vector2(at.x, at.z).distance_to(lift.at) < 0.3
		if not inside:
			if absf(lift.y - to.y) > 0.05:
				_all().ways.call_lift(lift, to.y, _m.whose)
				_m.cat.speed = 0.0
				_spot = Vector3(lift.at.x, lift.y, lift.at.y)
				return
		else:
			lift.waits = 0.0 # it doesn't go anywhere else now
			_m.cat.level = lift.y
			_m.cat.speed = 0.0
			var last: int = _high.i # as far as it goes in one ride
			while last + 1 < path.size() and path[last + 1][1]:
				last += 1
			if absf(lift.y - path[last][0].y) > 0.05:
				_all().ways.call_lift(lift, path[last][0].y, _m.whose, true)
				return
			_high.i = last + 1
			_high.lift = {}
			return
	var left := to - at
	var step: float = delta * _m.gait.up_there(delta, path, _high.i, (1.5 if _his() else 1.35) * _m._look.walk)
	if left.length() <= step:
		at = to
		if not path[_high.i][1]:
			_high.i += 1
	else:
		at += left.normalized() * step
	_m.cat.position.x = at.x
	_m.cat.position.z = at.z
	_m.cat.level = at.y
	_m.cat.speed = step / maxf(delta, 0.001)
	_spot = at + left.normalized() * 6.0 + Vector3(0, 1.0, 0)
	if Vector2(left.x, left.z).length() > 0.05:
		_m.cat.rotation.y = lerp_angle(_m.cat.rotation.y, atan2(-left.x, -left.z), 1.0 - exp(-6.0 * delta))
	if f.age - _since.get("way_up", -1e5) > 45.0 and at.y > 12.0 and _m._rng.randf() < delta * 0.05:
		_since.way_up = f.age
		f.say("wow, it's high up here!|i can see everything from here!|the computer looks so small!" if not _his() else "careful, don't fall!|i like the view from up here.|look, you can see my other buildings!", "idea", 0.7)


func _look_down() -> void:
	var f := _f()
	var out := _m.cat.position - Vector3(_area().get_center().x, 0, _area().get_center().y)
	_spot = Vector3(_m.cat.position.x + out.x, 0.0, _m.cat.position.z + out.z)
	var steps := roundi(_m.cat.level / 0.7)
	var says := ("\"%s\", %d steps up. The computer is a small light and everything I made is a crumb. I love my crumbs.|I sat at the edge of \"%s\", %d steps up. The air is thicker here. I think it's made of far away.|From \"%s\", %d steps up, I can see where every way goes. Down there they look like they don't know." if not _his() else "\"%s\", %d steps up. It sways exactly as much as I told it to.|I stood on \"%s\", %d steps up, and looked at my whole city. One roof is crooked. I'll never tell which.|\"%s\", %d steps up. Somebody small could live here and never know how much is holding them.") % [_b.name, steps, _b.name, steps, _b.name, steps]
	f.feel("it looked down from very high up", {"calm": 0.2, "interest": 0.2, "joy": 0.12, "pride": 0.12 if _his() else 0.0}, says if _m.senses.ready_for("looked down from up there", 500.0) else "")
	counts.high = counts.get("high", 0) + 1


func _down_again() -> void:
	_m.cat.level = 0.0
	_high = {}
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


## A place of its own with things in it, or a big canvas to come, and no walls to put them in front of.
func _open_place() -> Dictionary:
	var world := _m._world
	var all := _all()
	if world.friend == null or world.strain.is_full or all.list.size() >= Buildings.MOST or all.requests.size() > 2:
		return {}
	for p in _m._order.my_parts():
		if p.kind == "things" and not p.has("asked") and all.of_part(int(p.id)).is_empty() and _f().age - p.get("no_house", -1e5) > 2500.0 \
				and (p.has("canvas") or not world.order.members(p).is_empty()):
			return p
	return {}


func _ask_for_walls(o: CatMind) -> void:
	var p := _open_place()
	if p.is_empty():
		_m._rest()
		return
	p.asked = true
	var order := {"for": p.name, "by": "cat", "at": _f().age, "words": "", "building": "", "part": int(p.id)}
	_spot = o.cat.position + Vector3(0, 1.0, 0)
	if p.has("canvas"):
		var big := CanvasBoard.big_of(p.canvas)
		order.high = CanvasBoard.up_of(big) + CanvasBoard.SIZE.y * 0.5 * big + 0.3
		_f().feel("it asked for a wall", {"interest": 0.2, "them.liking": 0.03}, "I showed him how big with my front legs. Then with all of them. He's going to build a wall for %s." % Feelings.the(World.name_of(p.canvas)))
		_f().say("can you build me a big wall? i want to paint %s on it." % Cards.a(World.name_of(p.canvas)), "idea", 0.95)
		o.feelings.feel("the cat asked him for a wall", {"joy": 0.25, "pride": 0.2, "interest": 0.2, "them.liking": 0.06}, "The cat wants a wall to paint on. Finally somebody who understands walls.")
		o.feelings.say("sure! i'll build you a wall.|okay! how big?", "happy", 0.9)
	else:
		var thing := World.name_of(_m._world.order.members(p)[0])
		_f().feel("it asked for walls", {"interest": 0.15, "them.liking": 0.03, "safety": 0.05}, "Things want something behind them. %s has nothing behind it. I told him about it." % Senses._first(Feelings.the(thing)))
		_f().say("can you build a room for %s?|could you put a house around %s?" % [Feelings.the(thing), Feelings.the(thing)], "idea", 0.95)
		o.feelings.feel("the cat asked him for walls", {"joy": 0.25, "pride": 0.2, "interest": 0.2, "them.liking": 0.06}, "\"%s\" is going to be inside of something. My something." % p.name)
		o.feelings.say("sure, i can do that!|okay! where do you want the door?", "happy", 0.9)
	_all().requests.append(order)
	_m._be("ask_room", 6.0)


## A home, once there is somebody who builds, and once it has looked around a little.
func _wants_a_home() -> bool:
	return _m._world.bare and _f().age > 100.0 and not _m._world.strain.is_full and not _all().requests.any(func(r: Dictionary) -> bool: return r.has("home")) \
			and not _m._world.order.parts.any(func(p: Dictionary) -> bool: return p.kind == "home")


## How its home has to be. That comes from who it is, and the rest is its own whim: {"tiles", "hue", "things": what stands in it, "how": a part of a manner}
func home_wish() -> Dictionary:
	var f := _f()
	var rng := _m._rng
	var who: Dictionary = f.who
	var lean := func(key: String, wild := 0.25) -> float: return clampf(0.5 + 0.5 * who.get(key, 0.0) + rng.randfn(0.0, wild), 0.0, 1.0)
	var big: float = lean.call("bold")
	var hue := rng.randf()
	var how := {"name": "what the cat said", "high": lerpf(Manner.RANGES.high[0], Manner.RANGES.high[1], lean.call("open")), "windows": lean.call("open"), "green": lean.call("kind"), "eaves": 0.85 * lean.call("patient"), "steep": rng.randf_range(0.2, 1.0),
		"roof": Manner.ROOFS[rng.randi() % 9], "opening": Manner.OPENINGS[rng.randi() % 4], "pane": Manner.PANES[rng.randi() % 4], "colors": []}
	for row: Array in [[0.0, 0.2, 0.66], [0.07, 0.24, 0.82], [0.42, 0.32, 0.5], [0.55, 0.45, 0.7]]:
		how.colors.append(Color.from_ok_hsl(fposmod(hue + row[0], 1.0), row[1], row[2]).to_html(false))
	var things := ["bed", "notebook", "lamp"]
	for row: Array in [["rug", "patient"], ["shelf", "tidy"], ["easel", "open"], ["blocks", "playful"], ["stool", "patient"], ["bench", "kind"]]:
		if lean.call(row[1]) > 0.42:
			things.append(row[0])
	return {"tiles": [5 + roundi(big * 2.4), 5 + roundi(lean.call("bold") * 2.4)], "hue": hue, "things": things, "how": how}


static func is_a_home(w: Variant) -> bool:
	return w is Dictionary and w.get("tiles") is Array and w.tiles.size() == 2 and w.get("things") is Array and not w.things.is_empty() and w.get("hue") is float and w.get("how") is Dictionary \
			and Manner.is_sound(Manner.born(RandomNumberGenerator.new()).merged(w.how, true)) and w.how.has_all(["roof", "windows", "opening"])


## In its words.
static func home_told(wish: Dictionary) -> String:
	var out: Array[String] = [Manner.told(wish.how).get_slice(" and ", 0)]
	out.append("a lot of windows" if wish.how.windows > 0.66 else ("some windows" if wish.how.windows > 0.33 else "hardly any windows"))
	out.append("%d steps wide" % roundi(wish.tiles[0] * Halls.TILE / 0.7))
	return "%s, %s, %s, and room for %s" % (out + [Feelings.a(wish.things[-1])])


func _ask_for_a_home(o: CatMind) -> void:
	var wish := home_wish()
	_all().requests.append({"for": "home", "by": "cat", "at": _f().age, "words": "", "building": "home", "home": wish})
	_spot = o.cat.position + Vector3(0, 1.0, 0)
	_f().feel("it asked for a home", {"interest": 0.2, "safety": 0.1, "them.liking": 0.04}, "I told him how my home has to be. %s. He wrote it on his paw." % Senses._first(home_told(wish)))
	_f().say("can you build me a home? with %s?" % Manner.told(wish.how).get_slice(" and ", 0), "idea", 0.95)
	o.feelings.feel("the cat asked him for its home", {"joy": 0.25, "pride": 0.25, "interest": 0.25, "them.liking": 0.06}, "The cat wants a home, and I get to build it! %s. It was very exact about it." % Senses._first(home_told(wish)))
	o.feelings.say("your own home? yes, let's do it!", "happy", 0.9)
	_m._be("ask_room", 7.0)


## Somewhere beside the site, where one sees it all and is in nobody's way.
func _to_a_good_view() -> void:
	var a := _area()
	var c := a.get_center()
	var way := (_m._here() - c).normalized().rotated(_m._rng.randf_range(-0.7, 0.7))
	_go("look_on_go", c + way * (a.size.length() * 0.5 + 2.6 if _plan().kind != "mega" else a.size.x * 0.5 + 6.0))


func _watched() -> void:
	_round += 1
	var there := _all().unfinished()
	if there.is_empty() or int(there.id) != int(_b.id):
		_m._rest()
		return
	var f := _f()
	var mine: bool = there.get("wished", "") == "cat"
	f.feel("it watched him build", {"interest": 0.1, "calm": 0.06, "them.liking": 0.03}, ("That's going to be \"%s\". I watched him for a while. He talks to the blocks.|I sat and watched \"%s\" get bigger. Every block goes click." if mine else "He's building \"%s\". I don't know what it's for. I like how he does it.").replace("%s", there.name) if _m.senses.ready_for("watched him", 500.0) else "")
	if _round < 3 and mine and _m._rng.randf() < 0.6: # from the other side
		_to_a_good_view()
		return
	_m._rest()


func _ask() -> void:
	var o := _m._world.other_of(_m.whose)
	if o == null or _asks == "":
		_m._rest()
		return
	if _asks == "home":
		if _wants_a_home():
			_ask_for_a_home(o)
		else:
			_m._rest()
		return
	if _asks == "walls":
		_ask_for_walls(o)
		return
	if _m._rng.randf() < 0.3 and Cards.can_make(_asks): # it makes them small. He could make one that isn't
		if SizeSense.is_big(_asks) and _m._rng.randf() < 0.7 and o.architect.request_real(_asks, "cat"):
			pass
		else:
			request(_asks, "cat", "big statue", "statue")
		_spot = o.cat.position + Vector3(0, 1.0, 0)
		_f().feel("it asked for a statue", {"interest": 0.2, "them.liking": 0.03}, "I make small ones of %s. I asked him for one that I have to look up to." % Feelings.plural(_asks))
		_f().say("can you build a really big %s?" % _asks, "idea", 0.95)
		o.feelings.feel("the cat asked him for a statue", {"joy": 0.25, "pride": 0.25, "interest": 0.2, "them.liking": 0.06}, "The cat wants %s as high as a house. I love this cat." % Feelings.a(_asks))
		o.feelings.say("yes! the biggest one ever!", "happy", 0.9)
		_m._be("ask_room", 5.0)
		return
	request(_asks, "cat")
	_spot = o.cat.position + Vector3(0, 1.0, 0)
	_f().feel("it asked for a room", {"interest": 0.15, "them.liking": 0.03}, "I asked him for a room. Only for %s. He measured me. I don't know why.|%s need%s somewhere to be. I told him. He was already drawing." % [_asks, Senses._first(Feelings.plural(_asks)), ""])
	_f().say("can you build a room for %s?" % Feelings.plural(_asks), "idea", 0.95)
	o.feelings.feel("the cat asked him for a room", {"joy": 0.25, "pride": 0.2, "interest": 0.2, "them.liking": 0.06}, "The cat wants a room for %s! It came to me. To me!" % _asks)
	o.feelings.say("sure! i already have an idea.", "happy", 0.9)
	_m._be("ask_room", 5.0)


## Somebody wants a room. True if he'll build it.
func request(what: String, by: String, words := "", building := "") -> bool:
	var all := _all()
	if what == "" or all.requests.size() > 4 or all.requests.any(func(r: Dictionary) -> bool: return r.for == what and r.get("building", "") == building):
		return false
	var r := {"for": Gate.cut(what, 40), "by": by, "at": _f().age, "words": words, "building": building}
	var near := _m.refer.spot_in(words) if by == "you" else []
	if not near.is_empty():
		r.near = near_of(near)
	all.requests.append(r)
	if Monument.form_of(building) != "" and what != building:
		sees_first(what)
	return true


## Before something gets as big as a house, he wants to know how it really looks. true: he's still finding out.
func sees_first(name: String) -> bool:
	if _seeing.has(name):
		return _seeing[name] is float and _f().age - _seeing[name] < 75.0
	if not Sculptor.wants_model(name) or not _m._world.web.on:
		return false
	_seeing[name] = _f().age
	ModelHunt.know(_m._world, name, "", "", func(got: String) -> void: _seeing[name] = got)
	return _seeing[name] is float


## See Referring.spot_in. As it's saved: [x, y, how far, the way there x, y].
static func near_of(near: Array) -> Array:
	return [near[0].x, near[0].y, near[1], near[2].x, near[2].y]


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
	var eye := _m.nerves.eye
	var likes: float = 0.4 + 0.3 * f.now.joy + 0.3 * f.them.liking + 0.4 * eye.finds(plan) + _m._rng.randfn(0.0, 0.12)
	eye.hears(plan, clampf((likes - 0.45) * 0.8 + _m.nerves.heart.good(_m._here()) * 0.5, -0.6, 0.6), _m._rng)
	if _m._world.friend: # he sees its face when it comes out
		_m._world.friend.nerves.eye.hears(plan, clampf((likes - 0.4) * 1.1, -0.6, 0.6), _m._rng)
	var what: String = "It has %s." % Garden.told(plan) if plan.kind == "garden" else "The window has %s in it. In glass." % Feelings.a(plan.thing) if plan.has("thing") and plan.manner.pane == "thing" else "It has %s." % Manner.told(plan.manner)
	if likes > 0.4:
		f.feel("it looked at what the raccoon built", {"interest": 0.15, "safety": 0.12, "them.liking": 0.06}, "I went into \"%s\". %s I counted the corners. All there." % [_b.name, what])
	else:
		f.feel("it looked at what the raccoon built", {"interest": 0.08}, "I went into \"%s\". %s It sounds different in there. I have to get used to it." % [_b.name, what])
	_m._rest()


# --- Every moment --------------------------------------------------------------------------

func tick(delta: float) -> void:
	if _m.cat.level > 0.0 and _m.doing != "up" and not _m.doing in ["mech_on", "mech", "mech_off"]:
		if _m.cat.level > 4.0 and _drops <= 0.0: # something more important down there: it jumps. They land on their feet
			_f().say("wheee!", "happy", 1.0)
		_drops = minf(_drops + delta * 9.81, 16.0) if _m.cat.level > 4.0 or _drops > 3.0 else 3.0
		_m.cat.level = maxf(_m.cat.level - delta * _drops, 0.0)
		if _m.cat.level <= 0.0:
			if _drops > 8.0:
				_m.cat.hop = 1.0
				_m._world.sounds.cube(_m.cat.position)
			_drops = 0.0
		if _m.cat.level <= 0.0 and not _m._world.ground.is_walkable(_m._here()):
			var free := _m._world.ground.nearest_free(_m._here())
			_m.cat.position.x = free.x
			_m.cat.position.z = free.y
	if _his():
		_look_for_guests()
		city.tick(delta)
	match _m.doing:
		"ride", "ride_look", "ride_against": riding.tick(delta)
		"mech_look", "mech_on", "mech", "mech_off": operating.tick(delta)
		"raise": _raise(delta)
		"up":
			_on_the_stairs(delta)
			_make_way(delta)
		"sketch":
			var s := _all().shown(_b)
			_batch += 1
			if s and s.site:
				var part := clampf(_batch * delta / 9.0, 0.0, 1.0)
				s.site.draw_plan(Vector2(_spot.x, _spot.z), _top, part)
				s.show_idea(maxf(part * 1.2 - 0.2, 0.02))
				if fposmod(_batch * delta, 0.8) < delta:
					_m.cat.tap()
		"measure", "knock", "carve", "clear", "water", "model":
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
		"ride", "ride_look", "ride_against": return riding.look_at()
		"mech_look", "mech_on", "mech", "mech_off": return operating.look_at()
		"permit", "ask_room":
			var o := _m._world.other_of(_m.whose)
			return o.cat.position + Vector3(0, 1.0, 0) if o else Vector3.INF
		"stand_back", "tea", "ribbon", "clear":
			if not _b.is_empty():
				var c := _area().get_center()
				return Vector3(c.x, 1.8 if _plan().kind != "mega" else Blueprint.height_of(_plan()) * 0.4, c.y)
		"look_on":
			var o := _m._world.other_of(_m.whose)
			if o and Architect.STATES.has(o.doing) and fposmod(_f().age, 9.0) < 5.0: # him, then what he makes
				return o.cat.position + Vector3(0, 0.8, 0)
			var s := _all().shown(_b) if _all().list.has(_b) else null
			return s.next_spot() if s and s.left() > 0 else Vector3(_area().get_center().x, 1.4, _area().get_center().y)
		"carve": return World.middle_of(_item) if not _item.is_empty() else Vector3.INF
		"look_in":
			var a := _f().age * 0.5
			return _m.cat.position + Vector3(cos(a) * 4.0, 1.8 + sin(a * 0.7), sin(a) * 4.0)
	return _spot


# --- Saving --------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"city": city.to_data(), "draft": draft.to_data(), "manner": manner.duplicate(true), "learned": learned.duplicate(true), "shapes": shapes.duplicate(true), "habits": habits.duplicate(), "works": works.duplicate(true), "understands": understands.duplicate(true), "machines": operating.to_data(), "since": _since.duplicate(), "built": built, "rides": riding.to_data()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	draft.from_data(d.get("draft"))
	city.from_data(d.get("city"))
	if Manner.is_sound(d.get("manner")):
		manner = d.manner
	if d.get("habits") is Array:
		habits = d.habits.filter(func(q: Variant) -> bool: return Blueprint.QUIRKS.has(q))
	if d.get("works") is Array:
		for w: Variant in d.works:
			if w is Dictionary and w.get("name") is String and Gate.kind_words(w.name) and Monument.FORMS.has(w.get("form")) and works.size() < 12:
				var whole := Monument.made({"form": "machine" if w.form == "machine" else "column"}, "", {}, _m._rng)
				whole.merge(w, true)
				if Monument.is_sound(whole):
					works.append(w)
	if d.get("understands") is Array:
		for u: Variant in d.understands:
			if Mega.is_understood(u) and u.get("liking") is float and understands.size() < KEEPS:
				understands.append(u)
	if d.get("shapes") is Array:
		for s: Variant in d.shapes:
			if ShapeOf.is_sound(s) and Gate.kind_words(s.of) and s.get("liking") is float and shapes.size() < KEEPS:
				shapes.append(s)
	if d.get("learned") is Array:
		for m: Variant in d.learned:
			if m is Dictionary and m.get("name") is String and m.get("why") is Dictionary and _can_be_used(m):
				learned.append(m)
	if d.get("since") is Dictionary:
		for kind: String in d.since:
			if d.since[kind] is float and is_finite(d.since[kind]):
				_since[kind] = d.since[kind]
	riding.from_data(d.get("rides"))
	operating.from_data(d.get("machines"))
	built = int(d.built) if d.get("built") is float or d.get("built") is int else 0


## Only a part of a manner, but every part of it sound.
static func _can_be_used(m: Dictionary) -> bool:
	var rng := RandomNumberGenerator.new()
	var whole := Manner.born(rng)
	for field: String in m:
		if not field in ["name", "from", "why", "liking", "colors", "own"]:
			whole[field] = m[field]
	if m.has("colors") and not (m.colors is Array and m.colors.size() == 4 and m.colors.all(func(c: Variant) -> bool: return c is String and (c == "" or Color.html_is_valid(c)))):
		return false
	return Manner.is_sound(whole)
