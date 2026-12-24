class_name Company
extends RefCounted
## Living next to someone else. How one animal deals with the other: it goes to meet it, looks at what it made,
## reads along at the computer, helps, gives, takes, fetches back, and sometimes makes the very opposite.
##
## Which of these happens comes from how it feels about the other (Feelings.them) and from who it is. Both sides
## feel something about it afterwards, and that decides what comes next. The walking is in cat_mind.gd.

const KINDS := ["meet", "peek", "swipe", "fetch", "gift", "help", "against", "along"]
const STATES := ["meet", "peek", "help", "along"]             # standing somewhere, looking at the other or its things
const GOING := ["meet_go", "peek_go", "help_go", "along_go"]
const IDLE := ["rest", "wander", "revisit", "tea", "tea_go"] # can be stopped for a moment
const BUSY := ["work", "move", "raise", "raise_go", "measure", "measure_out", "sketch_go", "knock_go", "look_in", "look_in_go"] # could stop, if it wants to
const SMALL := 2.0                                             # metres, what can be carried off

var helped := 0.0             # seconds the other still gives a paw
var seen_together := 0        # how often they met
var _followed := 0
var counts := {}              # what it has done so far, for the checks

var _m: CatMind
var _said := []
var _thing := {}              # what this is about
var _since := {}              # kind -> age when it last did that
var _with := false            # the other stopped for this, too
var _page := ""               # what it read over the other's shoulder
var _page_at := ""             # its address
var _page_about := ""


func _init(mind: CatMind) -> void:
	_m = mind


func other() -> CatMind:
	return _m._world.other_of(_m.whose)


func _f() -> Feelings:
	return _m.feelings


func _ago(kind: String) -> float:
	return _f().age - _since.get(kind, -1e6)


## Adds what it would like to do with the other to all its other wishes.
func wish(w: Dictionary) -> void:
	var o := other()
	if o == null or o.feelings == null:
		return
	var f := _f()
	var up := func(v: float) -> float: return maxf(v, 0.0)
	var near := clampf(1.3 - o._here().distance_to(_m._here()) / 50.0, 0.3, 1.0)
	if _ago("meet") > 330.0:
		w.meet = 3.0 * near * up.call(0.25 + 0.9 * f.them.liking + 0.6 * f.them.curiosity + 0.5 * up.call(-f.now.company) + 0.25 * f.who.open - 1.2 * f.them.hurt)
	if _ago("peek") > 300.0 and not _unseen().is_empty():
		w.peek = 2.2 * (0.4 + f.them.curiosity + 0.4 * f.them.rivalry)
	if o._desk != null and _ago("along") > 500.0:
		w.along = 2.6 * up.call(0.3 + 0.5 * f.them.liking + 0.4 * f.who.open + 0.3 * f.now.interest - f.them.hurt)
	if _can_help(o):
		w.help = 3.2 * near * up.call(f.them.liking + 0.35 * f.who.kind - f.them.hurt + 0.1)
	if o.feelings.now.joy < -0.35 or o.feelings.now.calm < -0.45: # it shows when someone isn't well
		w.meet = w.get("meet", 0.0) * 1.5 + 2.0 * up.call(f.them.liking + 0.4 * f.who.kind - f.them.hurt)
	if _ago("gift") > 1500.0 and f.them.liking > 0.35:
		w.gift = 1.3 * up.call(f.them.liking + 0.5 * f.who.kind - 0.6 * f.them.hurt)
	if _ago("swipe") > 1100.0:
		w.swipe = 1.5 * up.call(0.35 * f.who.bold + 0.35 * f.who.playful - 0.45 * f.who.kind + 0.5 * f.them.rivalry + (0.3 if _m.whose == "raccoon" else -0.1))
	if not _to_fetch().is_empty():
		w.fetch = 5.0 * up.call(0.5 + 0.4 * f.who.bold + f.them.hurt)
	if _ago("against") > 900.0 and f.them.rivalry > 0.15 and not _m._world.strain.is_full and not o.mine().is_empty():
		w.against = 2.2 * f.them.rivalry * (0.7 + 0.5 * f.who.playful)
	# There is so much to do here that one could forget there's somebody else. For a while.
	var long := 1.0 + clampf((_ago("any") - 300.0) / 900.0, 0.0, 1.8)
	for what: String in KINDS:
		if w.has(what):
			w[what] *= long


## False if it comes to nothing.
func start(what: String) -> bool:
	var o := other()
	if o == null:
		return false
	_since[what] = _f().age
	_since.any = _f().age
	counts[what] = counts.get(what, 0) + 1
	_thing = {}
	_with = false
	match what:
		"meet":
			_followed = 0
			_go("meet_go", _beside(o, 1.95))
		"peek":
			_thing = _unseen()
			if _thing.is_empty():
				return false
			_go("peek_go", _m._in_front_of(_thing))
		"along":
			if o._desk == null:
				return false
			_page = ""
			_page_at = ""
			_page_about = ""
			_go("along_go", _beside_the_keys(o))
		"help":
			if not _can_help(o):
				return false
			_go("help_go", o._side(1 + _m._rng.randi() % 3))
		"swipe": return _start_carrying(_worth_taking(), "taken")
		"gift": return _start_carrying(_worth_giving(), "gift")
		"fetch": return _start_carrying(_to_fetch(), "back")
		"against":
			var theirs := o.mine().filter(func(i: Dictionary) -> bool: return i.has("recipe") and not i.has("map") and not i.has("unfinished") and not i.has("making") and Cards.can_make(World.name_of(i)))
			if theirs.is_empty():
				return false
			_thing = theirs[-1 - _m._rng.randi() % mini(theirs.size(), 3)]
			_m._about = World.name_of(_thing)
			_m._against = true
			_m._ponder("piece")
	return true


func _go(state: String, to: Vector2) -> void:
	_m.doing = state
	_m._go(_m._world.ground.nearest_free(to))


func _beside(o: CatMind, far: float) -> Vector2:
	return o._here() + (_m._here() - o._here()).normalized() * far


## The next step of whatever this is.
func next(doing: String) -> void:
	var o := other()
	if o == null:
		_m._rest()
		return
	match doing:
		"meet_go": _face(o)
		"meet": _part(o)
		"peek_go": _m._be("peek", _m._rng.randf_range(6.0, 11.0))
		"peek": _have_an_opinion(o)
		"along_go": _m._be("along", _m._rng.randf_range(25.0, 60.0))
		"along": _read_enough(o)
		"help_go":
			if _can_help(o):
				_m._be("help", _m._rng.randf_range(14.0, 26.0))
			else:
				_m._rest()
		"help": _helped(o)
		_: _m._rest()


func tick(delta: float) -> void:
	helped = maxf(helped - delta, 0.0)
	var o := other()
	if o == null:
		return
	match _m.doing:
		"help":
			if _can_help(o):
				o._company.helped = 1.0
				if fposmod(_m._timer, 0.8) < delta:
					_m.cat.tap()
			else:
				_m._timer = 0.0
		"along":
			if o._desk == null:
				_m._timer = 0.0
			elif o._desk._page:
				_page = o._desk._page.title
				_page_at = o._desk._page.address
				if o._desk.best.get("name", "") != "":
					_page_about = o._desk.best.name


func look_at() -> Vector3:
	var o := other()
	if o == null:
		return Vector3.INF
	if _m.doing == "peek" and not _thing.is_empty():
		return Vector3(_thing.at[0], 1.0, _thing.at[1])
	if _m.doing == "help" and not o.job.is_empty():
		return Vector3(o.job.at[0], 0.8, o.job.at[1])
	if _m.doing == "along":
		return _m._world.computer.face_of(o._seat)
	return o.cat.position + Vector3(0, 1.1, 0)


## Next to the other one, where the same screen can be seen.
func _beside_the_keys(o: CatMind) -> Vector2:
	var seat := _m._world.computer.seat(o._seat, 3.6)
	return CatMind._flat(seat.origin + seat.basis.x * (1.25 if _m._rng.randf() < 0.5 else -1.25))


# --- Meeting -------------------------------------------------------------------------------

func _face(o: CatMind) -> void:
	if o._here().distance_to(_m._here()) > 4.5: # it had somewhere to be
		_followed += 1
		if _followed < 4 and not o.in_bed:
			_go("meet_go", _beside(o, 1.95)) # it goes after it
		else:
			_m._rest()
		return
	var f := _f()
	if o.doing == "sleep":
		f.feel("it watched %s sleep" % f.their_name(), {"calm": 0.12, "company": 0.12, "them.liking": 0.03, "them.curiosity": -0.1},
				_say("{Them} sleeps with one paw over {his} nose.|I sat next to {them} while {he} slept. {He} didn't know.", "The cat makes a tiny noise when it sleeps.|It dreams with its feet. I counted four kicks."))
		_m._be("meet", 6.0)
		_thing = {"asleep": true}
		return
	var long := _m._rng.randf_range(7.0, 13.0)
	var g := o.feelings
	_with = not o.in_bed and (IDLE.has(o.doing) or BUSY.has(o.doing) and 0.25 + g.them.liking + 0.3 * g.who.open - 0.8 * g.them.hurt > _m._rng.randf())
	if _with:
		o._walking = false
		o._be("meet", long + 0.5)
		o._company._with = true
		o._company._thing = {"met": true}
		o._show_on_its_mind()
	_m._be("meet", long)
	_m._show_on_its_mind()


## How it went, for both. Only the one who came works that out.
func _part(o: CatMind) -> void:
	_m.thought.forget()
	if _thing.is_empty():
		_after(o)
		if _with:
			o._company._after(_m)
	_thing = {}
	_m._rest()


func _after(o: CatMind) -> void:
	var f := _f()
	seen_together += 1
	var went: float = 0.7 * f.them.liking + 0.35 * f.them.trust - 1.1 * f.them.hurt - 0.35 * f.them.rivalry + 0.2 * f.who.open + 0.25 * f.now.joy + 0.2 * f.now.calm + _m._rng.randfn(0.05, 0.22)
	if not _with:
		f.feel("%s was busy" % f.their_name(), {"company": 0.05, "them.curiosity": -0.12},
				_say("{Them} was busy. I watched {his} paws for a while.|{Them} was in the middle of something. I know how that is. I went away again.|{He} hums when {he} works. I don't think {he} knows.", "The cat was doing something with great care. I didn't touch anything.|I waved at the cat. It was counting.|The cat doesn't hear me when it builds. I tried three different noises.|I sat behind the cat for a bit. It never noticed. I'm very quiet when I want to be.") if _m.senses.ready_for("was busy", 1500.0) else "")
		return
	var low: float = minf(o.feelings.now.joy + 0.35, o.feelings.now.calm + 0.45)
	if low < 0.0 and f.them.liking + 0.4 * f.who.kind - f.them.hurt > 0.1 and f.now.joy > -0.3:
		f.feel("it sat with %s, who wasn't well" % f.their_name(), {"company": 0.2, "them.liking": 0.06, "calm": 0.06},
				_say("{Them} wasn't all right. I sat next to {him} and looked at the same spot {he} looked at.|{Them} was quiet, and {he} is never quiet. I stayed.", "The cat was having a heavy day. I sat close, but not too close. It has rules about that.|Something was wrong with the cat. I showed it my best pebble. It breathed slower after."))
		o.feelings.feel("%s stayed with it" % o.feelings.their_name(), {"joy": 0.25, "calm": 0.25, "company": 0.3, "them.liking": 0.1, "them.trust": 0.1, "them.hurt": -0.2},
				o._company._say("{Them} sat with me until it was less.|It was a heavy day. {Them} stayed. {He} didn't even touch anything.", "I was in a mood. The cat came and sat. It didn't ask. That was the right amount."))
		counts["comfort"] = counts.get("comfort", 0) + 1
		return
	if went > 0.3:
		if _learn_from(o):
			return
		var shared: String = o.feelings.favorite()
		var note := ""
		if shared != "":
			var s := f._meet(shared)
			s.interest = minf(s.interest + 0.3, 1.0)
			note = _say("{Them} can't stop thinking about %s. Now I can't either.|{Them} showed me with {his} paws what %s is like. I think I understood.|We sat. {He} thinks about %s a lot.", "The cat told me about %s. It talks about one thing at a time, but all of it.|We looked at the same spot. I thought of food. The cat thought of %s.|The cat likes %s. I'm going to look into that.").replace("%s", Feelings.plural(shared))
		f.feel("it was good to see %s" % f.their_name(), {"company": 0.35, "joy": 0.14, "calm": 0.05, "them.liking": 0.05, "them.trust": 0.04, "them.curiosity": -0.2, "them.hurt": -0.1}, note)
	elif went > -0.05:
		f.feel("it met %s" % f.their_name(), {"company": 0.12, "them.liking": 0.015, "them.curiosity": -0.15},
				_say("{Them} looked at me. I looked at {him}. Then we both went on.|{Them} and I stood there for a bit. It was all right.", "The cat looked past me. I think that's how it says hello.|We stood there. I washed my paws so there was something to do.") if _m.senses.ready_for("met plainly", 500.0) else "")
	else:
		f.feel("%s was too much" % f.their_name(), {"calm": -0.18, "company": -0.05, "them.hurt": 0.1, "them.rivalry": 0.06},
				_say("{Them} was too much today. So many paws.|{Them} stood too close. I had to go and count something.", "The cat walked off in the middle. Fine.|I showed the cat a thing. It didn't look. Its loss."))
		f.say("not right now, please.|i need a break.", "plain", 0.75)


## What worked for one is worth a try for the other. This is how a trick gets around.
func _learn_from(o: CatMind) -> bool:
	var new := []
	for way: String in o._ways.record:
		var theirs: Dictionary = o._ways.record[way]
		if theirs.worked > 0 and _m._ways.record.get(way, {"tried": 0}).tried == 0 and not _m._ways.heard.has(way):
			new.append(way)
	for name: String in o._practice.record:
		if o._practice.record[name].good > 0.4 and not _m._practice.record.has(name) and Pastime.known.has(name):
			_m._practice.take_up(name, 0.3 + 0.4 * _f().them.liking, _say("I watched {them}. It was %s. You %s. I want to do that too, but in the right order.", "The cat showed me %s. You %s. I'm going to try that. Faster.") % [name, Pastime.in_short(Pastime.known[name])])
			counts["learn"] = counts.get("learn", 0) + 1
			return true
	if new.is_empty() or _m._rng.randf() < 0.4:
		return false
	var way: String = new[_m._rng.randi() % new.size()]
	_m._ways.heard_of(way)
	counts["learn"] = counts.get("learn", 0) + 1
	var what: String = Ways.LIST[way].trick
	_f().feel("%s showed it how to %s" % [_f().their_name(), what], {"interest": 0.35, "company": 0.3, "joy": 0.1, "them.liking": 0.06, "them.trust": 0.05, "them.curiosity": 0.1},
			_say("{Them} knows how to %s. {He} showed me. I watched {his} paws the whole time.|You can %s here. {Them} found that out before me.", "The cat knows how to %s! It showed me twice, exactly the same both times.|The cat says you can %s. I'm going to do it bigger.").replace("%s", what))
	return true


# --- What the other one makes --------------------------------------------------------------

## Something of the other's it hasn't had a good look at.
func _unseen() -> Dictionary:
	var o := other()
	if o == null:
		return {}
	var theirs := o.mine()
	for i in range(theirs.size() - 1, maxi(theirs.size() - 15, -1), -1):
		var item := theirs[i]
		if item.has("recipe") and not item.has("map") and not item.has("making") and not item.has("seen by " + _m.whose):
			return item
	return {}


func _have_an_opinion(o: CatMind) -> void:
	var f := _f()
	var item := _thing
	if _m._world.by_id(int(item.id)).is_empty() or not item.has("recipe"):
		_m._rest()
		return
	var name := World.name_of(item)
	var skill := f.practice.duplicate() # you don't get better by looking
	var verdict := f.judge(item.type, name, World.design_of(item.recipe), item.colors, _m._rng)
	f.practice = skill
	var score: float = verdict.score
	var why: String = verdict.reason
	if why.contains("my head"): # that is only true of its own things
		why = "Something about it is off."
	item["seen by " + _m.whose] = snappedf(score, 0.01)
	if score > 0.6:
		var s := f._meet(name)
		s.interest = minf(s.interest + 0.2, 1.0)
		var sore: bool = f.now.pride < 0.1 and f.who.kind < 0.2
		f.feel("it saw what %s made" % f.their_name(), {"interest": 0.2, "them.liking": 0.03, "them.rivalry": 0.12 if sore else 0.02, "pride": -0.08 if sore else 0.0},
				(_say("{Them} made %s. It's better than mine. I looked for a mistake and didn't find one.", "The cat made %s. It's good. That's annoying.") if sore else _say("{Them} made %s. I walked around it twice.|I went to see %s. I would have made it the same, and I never say that.|{His} %s is good. I didn't tell {him}.", "The cat made %s. I wanted to climb it.|I looked at %s from underneath. Even that side is finished. Who finishes that side?|The cat made %s. I walked around it on two legs, to see it properly.|I like the cat's %s. I left a paw print next to it.").replace("His %s", "His " + name).replace("cat's %s", "cat's " + name)).replace("%s", Feelings.a(name)))
		if _m._rng.randf() < 0.3:
			_m._about = name
			_m._against = sore
	elif score < 0.36:
		if f.who.bold - f.who.kind + 0.6 * f.them.rivalry > 0.25 and _m._rng.randf() < 0.4 and o._here().distance_to(_m._here()) > 5.0:
			_improve(item)
		else:
			f.feel("it saw what %s made" % f.their_name(), {"pride": 0.08, "them.curiosity": -0.05},
					_say("{Them} made %s. %s I didn't say anything.", "The cat made %s. %s Somebody should tell it. Not me.") % [Feelings.a(name), why])
	else:
		f.feel("it saw what %s made" % f.their_name(), {"interest": 0.08, "them.curiosity": -0.05},
				_say("{Them} made %s. I wonder why.|I looked at %s. It leans a little. {He} must like that.|{Them} made %s and then just walked off. I would have checked it.", "The cat made %s. I sniffed it. It's just cubes.|I went to see %s. There's nothing inside. I checked.|The cat made %s. It stood there looking at it longer than it took to build.").replace("%s", Feelings.a(name)) if _m.senses.ready_for("saw their work", 900.0) else "")
	_m._rest()


## It only wanted to help. Probably.
func _improve(item: Dictionary) -> void:
	var name := World.name_of(item)
	var names := SoftThing.FAMILIES.keys()
	item.colors_before = item.colors.duplicate()
	item.colors = SoftThing.family_colors(names[_m._rng.randi() % names.size()], names[_m._rng.randi() % names.size()]).map(func(c: Color) -> String: return c.to_html(false))
	item.changed_by = _m.whose
	_m._world.tiles.refresh(item)
	_m.cat.hop = 0.8
	_f().feel("it gave %s's %s better colors" % [_f().their_name(), name], {"joy": 0.12, "interest": 0.1},
			_say("{His} %s had the wrong colors. I fixed it. {He} didn't ask, but I could see it.", "I gave the cat's %s better colors. It looked like it wanted some. The thing, I mean.") % name)


## It came to look at something of its own. Has anyone been at it? True if that was it, for now.
func noticed_a_change(item: Dictionary) -> bool:
	if not item.has("changed_by"):
		return false
	var f := _f()
	var name := World.name_of(item)
	item.erase("changed_by")
	var fine: float = f.them.liking + 0.4 * f.who.open + 0.3 * f.who.kind - 0.7 * f.who.tidy + _m._rng.randfn(0.0, 0.3)
	if fine > 0.35:
		item.erase("colors_before")
		item.fondness = minf(item.fondness + 0.1, 1.0)
		f.feel("%s had changed the colors" % f.their_name(), {"interest": 0.2, "joy": 0.1, "them.liking": 0.03}, "Somebody gave %s new colors. I know those paws. I'm keeping it like this." % Feelings.the(name))
	else:
		if item.get("colors_before") is Array:
			item.colors = item.colors_before
			_m._world.tiles.refresh(item)
		item.erase("colors_before")
		f.feel("%s had changed the colors" % f.their_name(), {"calm": -0.25, "them.hurt": 0.16, "them.rivalry": 0.12}, "Somebody painted over %s. I put every color back where it was. All of them." % Feelings.the(name))
		f.say("hey, that was mine!|who did this?", "angry", 0.8)
	return true


# --- At the computer -----------------------------------------------------------------------

func _read_enough(o: CatMind) -> void:
	var f := _f()
	var note := ""
	if _page != "":
		note = _say("I read along with {them}. It was \"%s\". {He} scrolls too fast.|{Them} was looking at \"%s\". I looked too, from the side.", "The cat was reading \"%s\". It reads every word. Every one.|I looked over the cat's shoulder. It was \"%s\".").replace("%s", _page)
	if _page_about != "":
		var s := f._meet(_page_about)
		s.interest = minf(s.interest + 0.3, 1.0)
	f.feel("it read along with %s" % f.their_name(), {"interest": 0.16, "company": 0.2, "them.liking": 0.03, "them.trust": 0.02}, note)
	if o._desk:
		o.feelings.feel("%s read along" % o.feelings.their_name(), {"company": 0.12, "calm": -0.05 if o.feelings.who.open < -0.2 else 0.03, "them.liking": 0.015})
		if _m._rng.randf() < 0.5 and f.now.interest > 0.0:
			if _m._can_surf(): # there is a side for everyone. Often it wants to see that same page for itself
				_m.go_surfing(_page_at if _m._rng.randf() < 0.7 else "")
				return
			o.other_wants_a_turn()
	_m._rest()


# --- Helping -------------------------------------------------------------------------------

func _can_help(o: CatMind) -> bool:
	return not o.job.is_empty() and o.job.type != "drawing" and o.doing in ["work", "imagine", "move"] and _ago("help") > 200.0 or _m.doing in ["help_go", "help"] and not o.job.is_empty() and o.doing in ["work", "imagine", "move"]


func _helped(o: CatMind) -> void:
	var f := _f()
	if o.job.is_empty():
		_m._rest()
		return
	var name := Feelings.the(World.name_of(o.job))
	o.job.helper = _m.whose
	f.feel("it helped with %s" % name, {"company": 0.22, "joy": 0.12, "them.liking": 0.04},
			_say("I carried cubes for {them}. {He} put them down crooked. I didn't fix it.|I helped {them} with %s. We didn't talk. It was good.", "I helped the cat with %s. It has a system. I wasn't told the system.|I brought cubes for %s. The cat said nothing, so I must have done it right.").replace("%s", name))
	var g := o.feelings
	if g.who.open + g.them.liking - 0.4 * g.who.tidy > -0.1:
		g.feel("%s helped" % g.their_name(), {"company": 0.2, "joy": 0.12, "them.liking": 0.06, "them.trust": 0.05},
				o._company._say("{Them} is helping. {He} hands me the right ones without asking.|{Them} helped me with %s.", "The cat helped with %s. It's faster than me. It didn't rub it in.").replace("%s", name))
	else:
		g.feel("%s helped, but wrong" % g.their_name(), {"calm": -0.12, "them.liking": 0.01},
				o._company._say("{Them} helped. I had to do that part again when {he} was gone.", "The cat \"helped\". Now it's all straight. I liked it wobbly."))
	_m._rest()


# --- Giving, taking and getting back -------------------------------------------------------

func _can_carry(item: Dictionary) -> bool:
	if item.type != "piece" or item.has("unfinished") or item.has("making") or item.has("map") or item.has("law") or item.has("needs"):
		return false
	var size := World.size_of(item)
	return maxf(size.x, size.y) <= SMALL and item.get("tall", 9.0) <= 2.4


## Something the other made and still has, that it would rather have itself.
func _worth_taking() -> Dictionary:
	var best := {}
	var top := 0.5
	for item in other().mine():
		if _can_carry(item) and not item.has("held"):
			var pull: float = item.get("seen by " + _m.whose, 0.4) + _m._rng.randf() * 0.4 - 0.3 * item.get("fetched", 0)
			if pull > top:
				top = pull
				best = item
	return best


func _worth_giving() -> Dictionary:
	var o := other()
	var best := {}
	var top := 0.0
	for item in _m.mine():
		if _can_carry(item) and not item.has("held") and item.fondness > 0.35:
			var name := World.name_of(item)
			var pull: float = (o.feelings.subjects[name].interest if o.feelings.subjects.has(name) else 0.3) + _m._rng.randf() * 0.4 - 0.4 * maxf(item.fondness - 0.85, 0.0)
			if pull > top:
				top = pull
				best = item
	return best


## Something of its own that's standing at the other's, and it knows.
func _to_fetch() -> Dictionary:
	for item in _m.mine():
		if item.has("held") and item.has("missed") and not item.has("gift"):
			return item
	return {}


func _start_carrying(item: Dictionary, how: String) -> bool:
	if item.is_empty():
		return false
	var whom: Order = other()._order if how == "gift" else _m._order
	var from := {"at": World.spot_of(item), "turn": int(item.turn), "part": int(item.get("part", -1))}
	var to := {}
	if how == "back" and item.get("was") is Dictionary and not whom.part(int(item.was.part)).is_empty():
		var there := {"at": Vector2(item.was.at[0], item.was.at[1]), "turn": int(item.was.turn), "part": int(item.was.part), "why": "", "new": false}
		var size := World.size_of(item)
		if _m._world.ground.is_free(Rect2(there.at - Vector2.ONE * maxf(size.x, size.y) * 0.5, Vector2.ONE * maxf(size.x, size.y))):
			to = there
	if to.is_empty():
		to = whom.place(item, _m._not_on(), _m._rng)
	if to.is_empty():
		return false
	_m._hold = {"item": item, "to": to, "from": from, "swapped": false, "how": how}
	_m.doing = "lift_go"
	_m._go(_m._in_front_of(item))
	return true


## It has it in its paws now. Did anyone see that?
func picked_up() -> void:
	var how: String = _m._hold.get("how", "")
	var o := other()
	if how != "taken" or o == null or o.feelings.asleep:
		return
	if o._here().distance_to(_m._here()) < 8.0:
		o._company._saw_it_go(_m._hold.item)


func _saw_it_go(item: Dictionary) -> void:
	var f := _f()
	var name := Feelings.the(World.name_of(item))
	_m.cat.hop = 0.7
	if f.them.liking + 0.5 * f.who.kind - 0.5 * item.fondness > 0.45:
		item.gift = true
		f.feel("it let %s have %s" % [f.their_name(), name], {"joy": 0.08, "them.liking": 0.03}, _say("{Them} is carrying %s away. {He} thinks I don't see it. {He} can have it.", "The cat is taking %s. It looked right at me. Bold. I'll allow it.") % name)
		return
	item.missed = true
	f.feel("%s took %s" % [f.their_name(), name], {"calm": -0.3, "joy": -0.1, "them.hurt": 0.25, "them.trust": -0.08, "them.rivalry": 0.12}, _say("{Them} took %s. I saw it. It was right there and then it had legs.", "The cat took %s! Taking things is what I do.") % name)
	f.say("hey, that's mine!|please put that down.", "angry", 0.95)


## It stands where it was meant to go. The way _is_it_better() would do it, but about the two of them.
func put_down() -> void:
	var item: Dictionary = _m._hold.item
	var from: Dictionary = _m._hold.from
	var how: String = _m._hold.how
	var o := other()
	var f := _f()
	var g := o.feelings
	var name := World.name_of(item)
	if _m._hold.get("stayed", false):
		_m._hold = {}
		_m._rest()
		return
	counts[how] = counts.get(how, 0) + 1
	match how:
		"taken":
			item.held = _m.whose
			item.was = {"at": [from.at.x, from.at.y], "turn": from.turn, "part": from.part}
			f.feel("it took %s from %s" % [Feelings.the(name), f.their_name()], {"joy": 0.2, "interest": 0.12, "pride": 0.1 if f.who.kind < 0.0 else -0.1, "them.rivalry": -0.08},
					_say("I'm keeping {his} %s safe. {He} leaves things around.|{Them} has two of everything. I took one %s.", "I found %s. It was standing in the cat's place, but I found it.|The %s lives with me now. It was lonely over there. I asked it.").replace("found %s", "found " + Feelings.a(name)).replace("%s", name))
		"back":
			item.erase("held")
			item.erase("was")
			item.erase("missed")
			item.fetched = int(item.get("fetched", 0)) + 1
			f.feel("it got %s back" % Feelings.the(name), {"calm": 0.25, "pride": 0.15, "them.hurt": -0.3}, "I got %s back. It's where it belongs. I checked the angle." % Feelings.the(name) if _m.whose == "cat" else "I got %s back. Ha." % Feelings.the(name))
			g.feel("%s took %s back" % [g.their_name(), Feelings.the(name)], {"joy": -0.08, "them.rivalry": 0.08 if g.who.kind < 0.2 else 0.0, "them.liking": 0.0 if g.who.kind < 0.2 else 0.02},
					o._company._say("%s is gone. {Them} took it back. That's fair.", "%s is gone. The cat took it back. I was going to return it. Later.") % Feelings.The(name))
		"gift":
			item.held = o.whose
			item.gift = true
			item.unopened = true
			f.feel("it gave %s to %s" % [Feelings.the(name), f.their_name()], {"joy": 0.18, "company": 0.15, "them.liking": 0.03}, _say("I put %s where {he} will find it. I didn't wait.", "I left %s at the cat's place. I hid and watched. Then I got bored.") % Feelings.the(name))
	_m._update_name(_m._order.part(int(from.part)))
	_m._update_name(_m._order.part(int(item.part)))
	_m._hold = {}
	_m._rest()


## Now and then it looks around: is everything still there? Is there something new?
func look_around() -> void:
	var o := other()
	if o == null or _f().asleep:
		return
	var f := _f()
	for item in _m.mine():
		if item.has("held") and not item.has("missed") and not item.has("gift") and _m._rng.randf() < 0.1:
			item.missed = true
			var name := Feelings.the(World.name_of(item))
			f.feel("%s was gone" % name, {"calm": -0.22, "joy": -0.1, "them.hurt": 0.16, "them.trust": -0.05}, _say("%s is gone. There are small paw prints where it stood.|%s isn't where I put it. I know exactly where I put it.", "%s is gone. It didn't walk. Or did it?") .replace("%s", Senses._first(name)))
			return
	for item in o.mine():
		if item.has("unopened") and _m._here().distance_to(World.spot_of(item)) < 16.0 and _m._rng.randf() < 0.3:
			item.erase("unopened")
			var name := World.name_of(item)
			_m.cat.hop = 1.0
			f.feel("%s left %s here" % [f.their_name(), Feelings.a(name)], {"joy": 0.3, "company": 0.25, "interest": 0.15, "them.liking": 0.12, "them.trust": 0.07, "them.hurt": -0.2},
					_say("There's %s here that I didn't make. {Them} did. For me. I sat down for a moment.", "There's %s at my place! The cat brought it. It even lined it up.") % Feelings.a(name))
			f.say("for me? thank you!|oh, thanks!", "happy", 0.8)
			return


# --- Words ---------------------------------------------------------------------------------

## The cat writes one way about the raccoon, he another way about the cat. "|" separates ways to say it;
## the one it used longest ago comes next.
func _say(as_cat: String, as_raccoon: String) -> String:
	var ways := (as_cat if _m.whose == "cat" else as_raccoon).split("|")
	var pick := ways[0]
	for way in ways:
		if _said.rfind(way) < _said.rfind(pick):
			pick = way
	_said.append(pick)
	if _said.size() > 80:
		_said.pop_front()
	var them := _f().their_name()
	return pick.format({"them": them, "Them": Senses._first(them), "he": "he", "He": "He", "his": "his", "His": "His", "him": "him"})
