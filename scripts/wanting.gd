class_name Wanting
extends RefCounted
## Wanting to do something that can't be done here. It read what people do with a thing (wants.gd), goes there and tries.
## Nothing happens. So it looks up and asks for it, because somebody must have put the ground here, too (creator.gd).
## When the answer comes, the world is different, and it notices, and tries again.

const KINDS := ["want", "skill"]
const STATES := ["want", "want_up", "skill"]
const GOING := ["want_go", "skill_go"]
const APART := 1500.0           # seconds between two wishes of the same animal
const KNOWN := 80
const STEP := 2.6               # seconds for each thing it read one has to do
## What a small body can do about a step it read.
const MOVES := {
	"down": ["kneel", "sit", "crouch", "lie", "duck", "bend", "squat", "hide", "dive", "sink", "lay", "put", "bury"],
	"up": ["jump", "hop", "leap", "climb", "lift", "raise", "throw", "toss", "launch", "fly", "bounce", "stand", "kick"],
	"around": ["spin", "turn", "roll", "twist", "swing", "dance", "whirl", "stir", "shake", "rock", "wave"],
	"on": ["run", "walk", "push", "step", "skate", "slide", "paddle", "row", "ride", "sled", "chase", "race", "go", "ski", "surf", "sail", "march", "follow"],
}

var skills := {}                # ability -> {"done", "liking", "last"}
var fresh := ""                 # new, and not tried yet
var asked := 0

var _m: CatMind
var _want := {}
var _steps_from := []            # what it read one has to do, while it does that
var _acting := -1
var _long := 9.0
var _with := {}                 # the thing it's about
var _first := {}                # what it has to build before it can go on: {"want" or "skill", "on"}
var _run: Abilities.Run
var _since := 900.0             # the last wish
var _news: Array[Dictionary] = []


func _init(mind: CatMind) -> void:
	_m = mind


## Once there's a world around it.
func begin() -> void:
	_all().over.connect(_over)
	_m._world.creator.answered.connect(func(ask: Dictionary, how: String) -> void:
		if how != "heavy" and ask.by.contains(_m.whose) or (ask.by == "you" and how in ["made", "better"]):
			_news.append({"ask": ask, "how": how}))


func _all() -> Abilities:
	return _m._world.abilities


# --- Wishing ---------------------------------------------------------------------------------

func wish(w: Dictionary) -> void:
	if _m._world.away:
		return
	var f := _m.feelings
	if fresh != "" and _usable(fresh):
		w.skill = 90.0 if _first.is_empty() or _is_there(_first.on) else 0.0
		if w.skill == 0.0 and not _m._world.strain.is_full:
			_m._about = _first.on
	else:
		var best := 0.0
		for name: String in skills:
			best = maxf(best, _pull(name))
		if best > 0.0:
			w.skill = 11.0 * best * (1.0 + 0.4 * f.who.playful)
	if not _first.is_empty() and _first.has("want"):
		if _is_there(_first.on):
			w.want = 60.0
	elif _since > APART * (1.0 - 0.35 * f.who.open) and not _candidate().is_empty():
		w.want = 10.0 * clampf(0.7 + 0.6 * f.now.interest + 0.4 * f.who.bold, 0.2, 1.6)


func _usable(name: String) -> bool:
	return _all().library.has(name) and not _all().library[name].get("bad", false)


## How much it feels like doing that again. Right after, not so much.
func _pull(name: String) -> float:
	if not _usable(name):
		return 0.0
	var s: Dictionary = skills[name]
	var on: Array = _all().about(name).get("on", [])
	if not on.is_empty() and not on.any(_is_there):
		return 0.0
	return clampf(s.liking, 0.0, 1.0) * smoothstep(240.0, 2400.0, _m.feelings.age - s.last)


func _is_there(name: String) -> bool:
	return name == "" or not _nearest([name]).is_empty()


func _nearest(names: Array) -> Dictionary:
	var best := {}
	for item in _m._world.items:
		if item.type == "piece" and not item.has("unfinished") and not item.has("lifted") and names.any(func(n: String) -> bool: return Abilities.is_a(World.name_of(item), n)):
			if best.is_empty() or World.spot_of(item).distance_to(_m._here()) < World.spot_of(best).distance_to(_m._here()):
				best = item
	return best


## Something it read about that people do, and that it can't. It has to care about the thing.
func _candidate() -> Dictionary:
	var other := _m.balance.next() # it went and looked for something to do
	if not other.is_empty():
		return other
	other = _m.curious.wants() # it read about it, found out more, and still wants to
	if not other.is_empty():
		return other
	var best := {}
	var most := 0.55
	for name: String in Cards.scraps:
		for w: Dictionary in Cards.scraps[name].get("wants", []):
			if _m._world.creator.asks.any(func(a: Dictionary) -> bool: return a.doing == w.doing and (a.on == w.on or a.on == "")):
				continue
			var there := _all().find(w.doing, w.on)
			if there != "" and skills.has(there):
				continue
			var s: Dictionary = _m.feelings.subjects.get(name, _m.feelings.subjects.get(w.on, {}))
			var cares: float = s.get("interest", 0.3) + 0.5 * s.get("fondness", 0.0) + (0.6 if _m.feelings.obsession in [name, w.on] else 0.0) + (0.25 if w.on != "" and _is_there(w.on) else 0.0)
			cares += float(hash(_m.whose + w.doing) % 100) * 0.003 # taste
			if cares > most:
				most = cares
				best = w
	if not best.is_empty():
		return best
	# Or it is full of something it can neither build nor draw. There has to be some way to have that here.
	var into: String = _m.craze.of()
	if into == "" or Cards.can_make(into) or _m.craze.heat() < 0.6 or _m.craze.now.knows.size() < 3 or Abilities.sayable(into) != into.to_lower() or into.length() > Abilities.DOING_WORDS - 16:
		return {}
	var doing := "something with " + into.to_lower()
	if _m._world.creator.asks.any(func(a: Dictionary) -> bool: return a.doing == doing):
		return {}
	return {"doing": doing, "on": "", "how": _m.craze.now.knows.slice(-3).map(func(k: Dictionary) -> String: return k.says), "from": into}


## Something new came down. Whatever it was doing can wait.
func tempted() -> bool:
	return fresh != "" and _first.is_empty() and not _m._world.away and _usable(fresh) and _m._rng.randf() < 0.6 and (_all().about(fresh).get("on", []).is_empty() or not _nearest(_all().about(fresh).on).is_empty()) and _do_it()


# --- Trying what can't be done -----------------------------------------------------------------

func start(what: String) -> bool:
	if what == "skill":
		return _do_it()
	_want = _first.want if _first.has("want") else _candidate()
	if _want.is_empty():
		return false
	var there := _all().find(_want.doing, _want.on)
	if there == "":
		there = _all().like(_want.doing, _want.on)
	if there != "" and _usable(there): # somebody asked for that before, maybe in another world
		_first = {}
		fresh = there
		_m.balance.ideas.erase(_want)
		_m.curious.settled(_want.doing, "asked")
		_m.feelings.write("I wanted to try %s. And it turns out one can. Somebody must have asked before me." % _want.doing)
		return _do_it()
	_with = _nearest([_want.on]) if _want.on != "" else {}
	if _with.is_empty() and _want.on != "" and _first.is_empty() and _build_first(_want.on, "want", _want):
		return true
	_first = {}
	_m.doing = "want_go"
	_m._go(_m._in_front_of(_with) if not _with.is_empty() else _m._world.ground.random_place(_m._here(), 3.0, _m._rng))
	return true


## There is none here yet. That much it can do.
func _build_first(on: String, what: String, thing: Variant) -> bool:
	if _m._world.strain.is_full:
		return false
	var name := Cards.named(on)
	if name == "" and Show.get_to_know(on):
		name = Cards.named(on) if Cards.named(on) != "" else on
	if name == "" or not Cards.can_make(name):
		return false
	_first = {what: thing, "on": on}
	_m._about = name
	_m.feelings.write("For %s I need %s. There isn't one here. So that comes first." % [_want.doing if what == "want" else _all().about(thing).doing, Feelings.a(name)])
	_m._ponder("piece")
	return true


func next(doing: String) -> void:
	match doing:
		"want_go":
			_acting = -1
			_steps_from = _want.get("steps", []).slice(0, 4)
			_long = maxf(_m._rng.randf_range(7.0, 11.0), STEP * _steps_from.size() + 3.0)
			_m._be("want", _long)
			_m.feelings.say("i want to try %s." % _want.doing, "idea", 0.9)
		"want":
			_m.cat.pose = Vector4.ZERO
			_m._be("want_up", 6.0)
			_ask()
		"want_up": _m._rest()
		_: _m._be("skill", 1e6)


func _ask() -> void:
	var f := _m.feelings
	_since = 0.0
	if _want.get("near", []).is_empty():
		_want.near = _belongs_to_it()
	var a := _m._world.creator.wish(_want, _m.whose)
	if a.is_empty():
		f.feel("it can't do %s" % _want.doing, {"calm": -0.05}, "I tried %s. It isn't possible here. I have asked for enough things already, so this one waits." % _want.doing)
		return
	asked += 1
	_m.curious.settled(_want.doing, "asked")
	var with: String = "I did it the way they say: %s. Nothing. I only stood there and moved my paws." % ", then ".join(PackedStringArray(_steps_from)) if not _steps_from.is_empty() else "I put my paws on the %s and waited. Nothing. It's only the shape of one." % _want.on if _want.on != "" else "I stood there and waited for it to begin. Nothing."
	f.feel("it can't do %s" % _want.doing, {"interest": 0.2, "calm": -0.08, "pride": -0.05},
			"I read about %s: \"%s\" %s So I looked up and asked for it. Somebody put the ground here. Maybe they're still there." % [_want.doing, _want.how[0] if not _want.how.is_empty() else "people do it.", with])
	f.say(Calling.in_words(_want.doing, _want.on), "idea", 1.0)
	_all().light(_m.cat.position + Vector3(0, 2.0, 0), true)
	_m._world.sounds.note(_m.cat.position, Sounds.CAT, 12.0, 0.0, 0.4)


## Things that stand here and go with it, as far as it knows.
func _belongs_to_it() -> Array:
	var out := []
	for name: String in _m.idea_web.neighbours(_want.doing) + ([_want.on] if _want.on != "" else []):
		if out.size() < 4 and not out.has(name) and Cards.can_make(name) and _is_there(name):
			out.append(name)
	return out


## It does what it read, step by step, as far as a small body can. Every step is only a movement: down, up, around, on, or with the paws.
func _act_out() -> void:
	var now := int((_long - _m._timer) / STEP)
	if now >= _steps_from.size():
		_m.cat.pose = Vector4(0, 0, 0, 0.2) if fposmod(_m._timer, 5.0) < 2.0 else Vector4(0, 0.1, 0, 0)
		return
	var step: String = _steps_from[now]
	var way := movement(step)
	if now != _acting:
		_acting = now
		if way == "up":
			_m.cat.hop = 1.0
		if now == 0:
			_m.feelings.say("first: %s.|they say: %s.".replace("%s", step), "idea", 0.97)
	match way:
		"down": _m.cat.pose = Vector4(0, 0, 0, 0.2)
		"around": _m.cat.pose = Vector4(0, 0.35 * sin(_m._timer * 4.0), 0, 0)
		"on": _m.cat.pose = Vector4(0, 0, 0.14 + 0.1 * sin(_m._timer * 5.0), 0.03)
		"up": _m.cat.pose = Vector4(0.03, 0, -0.15, 0)
		_: _m.cat.pose = Vector4(0, 0, 0.1, 0.05)


static func movement(step: String) -> String:
	var verb := step.strip_edges().get_slice(" ", 0)
	for way: String in MOVES:
		if verb in MOVES[way]:
			return way
	return "paws"


# --- When somebody heard it ----------------------------------------------------------------------

func _hear(news: Dictionary) -> void:
	var f := _m.feelings
	var a: Dictionary = news.ask
	match news.how:
		"made", "better":
			fresh = a.file
			_first = {}
			_all().light(_m.cat.position + Vector3(0.8, 1.6, 0), false)
			if a.by == "you":
				f.feel("you asked for something, too", {"interest": 0.4, "company": 0.15}, "You looked up and asked, the way I do. And something came down: %s. So it isn't only me. I'd like to know what it's like." % a.doing)
				f.say("what did you ask for?|is that yours? can i?", "idea", 0.8)
			elif news.how == "made":
				f.feel("somebody heard it", {"joy": 0.35, "interest": 0.45, "company": 0.2}, "Something came down, very small and bright. I think that was the answer. %s should work now. Somebody is up there, and they listened." % Curious.first_up(a.doing))
				f.say("somebody heard me.|oh. it's different now.|you did hear me.", "surprise", 1.0)
			else:
				f.feel("they mended it", {"joy": 0.2, "interest": 0.3}, "They mended %s. I didn't even have to say it twice." % a.doing)
				f.say("again. now it's whole.|they fixed it.", "happy", 0.8)
			_m.cat.hop = 1.0
			if _m.doing in ["rest", "ponder", "visit", "revisit"] and not _m._walking:
				_m._be("rest", 2.0)
		"no":
			f.feel("the answer was no", {"calm": -0.05, "interest": -0.1}, "The answer about %s was no.%s Then I know where the edge is. I'll think about it from this side." % [a.doing, " " + a.problem.strip_edges().trim_suffix(".") + "." if a.problem != "" and Gate.kind_words(a.problem) else ""])
			f.say("no? alright.|then not.", "plain", 0.6)
		"not now":
			f.feel("you said not now", {"calm": -0.03}, "%s has to wait. That's alright. It isn't going anywhere, and neither am I." % Curious.first_up(a.doing))
		"failed":
			fresh = "" if fresh == a.file else fresh
			f.feel("it doesn't hold together", {"joy": -0.12, "calm": -0.1}, "%s keeps falling apart. Maybe it's hard to make, up there. I know how that is." % Curious.first_up(a.doing))


# --- Doing it ----------------------------------------------------------------------------------

func _do_it() -> bool:
	var name := fresh if fresh != "" and _usable(fresh) else ""
	if name == "":
		var most := 0.0
		for n: String in skills:
			var p := _pull(n) * _m._rng.randf_range(0.6, 1.0)
			if p > most:
				most = p
				name = n
	if name == "":
		return false
	var about := _all().about(name)
	var on: Array = about.get("on", [])
	_with = _nearest(on) if not on.is_empty() else {}
	if _with.is_empty() and not on.is_empty():
		if _first.is_empty() and _build_first(on[0], "skill", name):
			return true
		_first = {}
		fresh = "" # not without one. Another time
		return false
	_first = {}
	_m._be("skill", 1e6)
	_run = _all().begin(name, _m.whose, _with)
	if _run == null:
		fresh = "" if fresh == name else fresh
		return false
	_run.kit._long *= _m._rng.randf_range(0.7, 1.15)
	_m.feelings.say("%s!|now. %s.|again, %s." .replace("%s", about.doing) if skills.has(name) else "is it like this?|i'm trying it.", "happy", 0.5)
	return true


## Somebody is doing something and has room for one more. Does it feel like it?
func comes_along(kit: Kit) -> bool:
	if _run or not _m.doing in ["rest", "wander", "revisit", "pace"] or _m._world.away or _all().guest_run(_m.whose) or _all().run_of(_m.whose) or kit._from.distance_to(_m.cat.position) > 26.0:
		return false
	var f := _m.feelings
	if kit._who != "you" and f.them.hurt > 0.5:
		return false
	var like: float = 0.25 + 0.3 * f.now.interest + 0.25 * f.who.playful - 0.2 * f.now.company + (0.3 if fresh == kit._name else 0.0) + (0.3 * f.them.liking if kit._who != "you" else 0.3 * f.you.trust)
	if _m._rng.randf() > clampf(like, 0.05, 0.9) * 0.6:
		return false
	_m._walking = false
	f.say("me too?|is there room?|i'm coming.", "idea", 0.5)
	return true


func _over(run: Abilities.Run, went: String) -> void:
	var name := run.name
	if went != "broken" and run.with != "" and run.with != run.who and _m.whose in [run.with, run.who]:
		var who: String = run.with if run.who == _m.whose else run.who
		var with := "you" if who == "you" else _m.feelings.their_name()
		_m.feelings.feel("doing something together", {"company": 0.25, "joy": 0.15, "you.trust" if who == "you" else "them.liking": 0.05}, "%s, the two of us, %s and I. It's a different thing when somebody else is on the other end." % [_all().about(name).get("doing", name).capitalize(), with] if _m.senses.ready_for("wrote about " + name, 1800.0) else "")
	if run.who != _m.whose:
		if went == "fine" or (run.who == "you" and went == "stopped"):
			_saw(run)
		return
	_run = null
	var f := _m.feelings
	var doing: String = _all().about(name).get("doing", name)
	if went == "broken":
		fresh = "" if fresh == name else fresh
		f.feel("it fell apart", {"calm": -0.12, "joy": -0.08, "interest": 0.05}, "I tried %s and it fell apart in the middle. I told them what happened. They can't see it from up there." % doing)
		f.say("it broke. it wasn't me.|that wasn't right.|hm. not like that.", "surprise", 0.9)
	elif went == "fine":
		var first := not skills.has(name)
		var s: Dictionary = skills.get(name, {"done": 0, "liking": clampf(0.65 + 0.2 * f.who.playful + 0.15 * f.who.bold + _m._rng.randf_range(-0.2, 0.25), 0.2, 1.0), "last": 0.0})
		s.done += 1
		s.last = f.age
		s.liking = clampf(s.liking * _m._rng.randf_range(0.93, 1.03), 0.08, 1.0) # it wears off, slowly
		skills[name] = s
		while skills.size() > KNOWN:
			skills.erase(skills.keys()[0])
		if fresh == name:
			fresh = ""
		var on: String = World.name_of(_with) if not _with.is_empty() else ""
		if on != "":
			_with.fondness = minf(_with.fondness + 0.1, 1.0)
			_with.care = minf(_with.care + 0.3, 1.0)
			f._meet(on).fondness = clampf(f._meet(on).get("fondness", 0.0) + 0.08, -1.0, 1.0)
		if first:
			f.feel("it could do it", {"joy": 0.4, "pride": 0.35, "interest": 0.2, "energy": -0.05}, "I did it. %s. I wanted it, I asked, and then it was there. I didn't know that worked with everything." % Curious.first_up(doing))
			var like := _m.curious.compare(doing)
			if like != "":
				f.write(like)
			f.say("i did it!|that was it. that was %s." % doing, "happy", 1.0)
			_m.cat.hop = 1.0
		else:
			f.feel("doing what it likes", {"joy": 0.16 * s.liking, "calm": 0.06, "interest": 0.05, "energy": -0.05}, "%s again, for the %dth time." % [Curious.first_up(doing), s.done] if s.done % 10 == 0 else "")
	if _m.doing in ["skill", "skill_go"]:
		_m._walking = false
		_m._rest()


## It was there when somebody did something new. Then it wants to, too.
func _saw(run: Abilities.Run) -> void:
	if skills.has(run.name) or fresh != "" or _m.doing == "sleep" or run.kit.me().distance_to(_m.cat.position) > 18.0 or not _usable(run.name):
		return
	if _m._rng.randf() < 0.55 + 0.3 * _m.feelings.who.open:
		fresh = run.name
		_m.feelings.feel("somebody did something new", {"interest": 0.25}, "%s can do %s. I watched how. It doesn't look hard. It does look strange." % ["You" if run.who == "you" else "The " + run.who, _all().about(run.name).doing])


func tick(delta: float) -> void:
	_since += delta
	if not _news.is_empty() and _m.doing != "sleep" and _run == null and not _m._world.away:
		_hear(_news.pop_front())
	if _m.doing == "want":
		if fposmod(_m._timer, 1.3) < delta:
			_m.cat.tap()
		_act_out()
	if _run:
		if not _m.doing in ["skill", "skill_go"]: # something else was more important
			_all().end(_run)
			_run = null
		elif VoxelPiece.skip_meshes:
			_all().tick(_run, delta)
	elif _all().guest_run(_m.whose):
		if not _m.doing in ["skill", "skill_go"]: # something else was more important
			_all().guest_run(_m.whose).kit._leave()
	elif _m.doing in ["skill", "skill_go"]:
		_m._walking = false
		_m._rest()


func look_at() -> Vector3:
	if _m.doing == "want_up":
		return _m.cat.position - _m.cat.basis.z * 3.0 + Vector3(0, 9.0, 0)
	if _run and _run.kit._want_look.is_finite():
		return _run.kit._want_look
	if not _with.is_empty() and _m.doing == "want":
		return Vector3(_with.at[0], 0.9, _with.at[1])
	return Vector3.INF


func to_data() -> Dictionary:
	return {"skills": skills.duplicate(true), "fresh": fresh, "since": _since, "news": _news.filter(func(n: Dictionary) -> bool: return n.how in ["made", "better"]).map(func(n: Dictionary) -> String: return n.ask.file)}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("skills") is Dictionary:
		for name: String in d.skills:
			var s: Variant = d.skills[name]
			if s is Dictionary and s.get("done") is float and s.get("liking") is float and s.get("last") is float:
				skills[name] = {"done": int(s.done), "liking": s.liking, "last": s.last}
	if d.get("fresh") is String:
		fresh = d.fresh
	if d.get("since") is float:
		_since = d.since
	if fresh == "" and d.get("news") is Array and not d.news.is_empty() and d.news[-1] is String:
		fresh = d.news[-1]
