class_name Quirks
extends RefCounted
## What nobody taught it. Two things happened together once, so now it believes one makes the other: that is
## how it gets its superstitions, and they are often wrong. A few small moves after something is done become a ritual,
## and grow. One thing it goes to when everything is too much. And it notices when something isn't what it hoped for.

const TAKES := {"hop": 0.65, "turn": 1.5, "tilt": 1.3, "tap": 0.7, "crouch": 0.9, "stretch": 1.4, "lean": 1.0}
const MOVES := ["hop", "turn", "tilt", "tap", "crouch", "stretch", "lean"]
const SAID := {"hop": "hopped", "turn": "turned around", "tilt": "tilted my head", "tap": "tapped the floor", "crouch": "made myself small", "stretch": "stretched", "lean": "leaned to one side"}
const BELIEFS := 7
const LONGEST := 6
const KINDS := {"make": ["Before I make something, I %s.", "make something"], "try": ["Before I try something new, I %s.", "try something new"]}

var beliefs: Array = []       # {"kind": make|try, "if": move|near|color|you, "what", "good", "trust", "hits", "misses", "why"}
var ritual: Array = []        # the moves it does when something is finished
var did_ritual := 0
var comfort := 0              # the id of the thing it goes to
var soothed := {}             # id -> how much better it felt there
var expects := {}             # kind -> what it is used to

var _m: CatMind
var _queue: Array = []        # moves still to do
var _now := {}                # the one it is doing: {"m", "t"}
var _last := ""               # the last move it did, and when
var _last_at := -1000.0
var _tests: Array = []        # beliefs it acted on, waiting for what comes of it
var _for_ritual := false
var _bent := false            # its body is still where a move left it


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


# --- Small moves ----------------------------------------------------------------------------

func perform(moves: Array) -> void:
	for one: Dictionary in moves:
		for i in clampi(int(one.get("n", 1)), 1, 4):
			if TAKES.has(one.get("m")) and _queue.size() < 10:
				_queue.append(one.m)


## How long everything it still wants to do will take.
func takes() -> float:
	var sum := 0.0
	for m: String in _queue:
		sum += TAKES[m]
	return sum


func how_it_feels() -> float:
	var n: Dictionary = _f().now
	return n.calm + n.safety + n.joy


func is_moving() -> bool:
	return not _now.is_empty() or not _queue.is_empty()


func _is_standing() -> bool:
	return not _m._walking and _m._flight <= 0.0 and _m.doing in ["rest", "ponder", "admire", "imagine", "look", "consider", "revisit"] and not _m.in_bed


func tick(delta: float) -> void:
	if not is_moving():
		return
	var cat := _m.cat
	if not _is_standing():
		if _for_ritual and _f().age - _last_at < 20.0 and did_ritual > 3 and _f().who.tidy > -0.2 and _m.senses.ready_for("ritual broken off", 500.0):
			_f().feel("it couldn't finish what it does", {"calm": -0.07}, "I didn't get to the end. Now it doesn't count.")
		stop()
		return
	if _now.is_empty():
		_now = {"m": _queue.pop_front(), "t": 0.0}
		if _now.m == "hop":
			cat.hop = 0.6
		elif _now.m == "tap":
			cat.paw = 1.0
	_now.t += delta
	var t: float = _now.t / TAKES[_now.m]
	var s := sin(clampf(t, 0.0, 1.0) * PI)
	match _now.m:
		"turn": cat.rotation.y += TAU * delta / TAKES.turn
		"tilt": cat.wonder = s
		"tap": cat.paw = float(t < 0.6)
		"crouch": cat.pose = Vector4(0, 0, 0, 0.3 * s)
		"stretch": cat.pose = Vector4(0, 0, -0.25 * s, 0.1 * s)
		"lean": cat.pose = Vector4(0, 0.2 * s, 0, 0)
	_bent = _now.m in ["crouch", "stretch", "lean", "tap", "tilt"]
	if _now.t < TAKES[_now.m]:
		return
	_last = _now.m
	_last_at = _f().age
	_straighten()
	_now = {}
	if _queue.is_empty() and _for_ritual:
		_for_ritual = false
		_did_the_ritual()


func _straighten() -> void:
	if _bent:
		_m.cat.pose = Vector4.ZERO
		_m.cat.paw = 0.0
		_m.cat.wonder = 1.0 if _m.doing == "ponder" else 0.0
		_bent = false


func stop() -> void:
	_straighten()
	_queue = []
	_now = {}
	_for_ritual = false


# --- A ritual that grows by itself --------------------------------------------------------------

## Something is finished. What it did then once, it does again, and one day there's a bit more of it.
func finished() -> void:
	var f := _f()
	if ritual.is_empty():
		if f.age - _last_at < 90.0 and _last != "" and f.now.joy + f.now.pride > 0.1:
			ritual = [_last] # it happened to do that, and it was a good moment
		elif _m._rng.randf() < 0.25:
			ritual = [MOVES[_m._rng.randi() % MOVES.size()]]
	elif ritual.size() < LONGEST and _m._rng.randf() < 0.13 + 0.06 * f.who.tidy:
		var one: String = MOVES[_m._rng.randi() % MOVES.size()] if _m._rng.randf() < 0.6 else ritual[_m._rng.randi() % ritual.size()]
		ritual.append(one)
		f.write("There's one more thing to it now: when something is finished, I also %s." % _will(one))
	if not ritual.is_empty() and _m._rng.randf() < 0.75 + 0.2 * f.who.tidy:
		stop()
		_for_ritual = true
		for m: String in ritual:
			_queue.append(m)


static func _will(move: String) -> String:
	return {"hop": "hop", "turn": "turn around", "tilt": "tilt my head", "tap": "tap the floor", "crouch": "make myself small", "stretch": "stretch", "lean": "lean to one side"}[move]


func _did_the_ritual() -> void:
	did_ritual += 1
	var note := ""
	if did_ritual == 4:
		note = "When something is finished, I %s. I don't know when that began." % _list(ritual.map(_will))
	elif did_ritual > 4 and _m.senses.ready_for("wrote about a ritual", 3000.0):
		note = "I %s. Now it's really finished." % _list(ritual.map(func(m: String) -> String: return SAID[m]))
	_f().feel("it did what it always does", {"calm": 0.05 + 0.015 * minf(did_ritual, 6)}, note)


static func _list(all: Array) -> String:
	var out := []
	for one: String in all:
		if out.is_empty() or out[-1][0] != one:
			out.append([one, 1])
		else:
			out[-1][1] += 1
	var words := PackedStringArray()
	for row: Array in out:
		words.append(row[0] + ({1: "", 2: " twice"} as Dictionary).get(row[1], " %d times" % row[1]))
	return words[0] if words.size() == 1 else ", ".join(words.slice(0, -1)) + " and " + words[-1]


# --- Two things that happened together ------------------------------------------------------------

## What is true right now that could have something to do with it.
func _around() -> Array:
	var out := []
	if _f().age - _last_at < 150.0 and _last != "":
		out.append(["move", _last])
	if _m._around_player(6.0) and not _m._world.away:
		out.append(["you", "you"])
	for item in _m._world.items_in(Rect2(_m._here(), Vector2.ZERO).grow(3.5)):
		if item.type != "furniture" and not is_same(item, _m.job) and item.has("recipe") and Gate.kind_words(World.name_of(item)):
			out.append(["near", World.name_of(item)])
	if _m.job.get("colors") is Array and _m.job.colors.size() > 0:
		out.append(["color", Order.color_word(Color(str(_m.job.colors[0])))])
	return out


## It is about to do something that may go well or not. If it believes in something, it does that first.
func before(kind: String) -> void:
	_tests = _tests.filter(func(t: Dictionary) -> bool: return t.kind != kind)
	var around := _around()
	for b: Dictionary in beliefs:
		if b.kind != kind:
			continue
		var given: bool = around.any(func(a: Array) -> bool: return a[0] == b["if"] and a[1] == b.what)
		if b["if"] == "move" and b.good and b.trust > 0.25 and _m._rng.randf() < 0.4 + 0.6 * b.trust:
			perform([{"m": b.what, "n": 1}])
			given = true
		if not given:
			if b["if"] == "you" and b.good and b.trust > 0.5 and _m._around_player(16.0) and _m.senses.ready_for("wants you there for luck", 900.0):
				_f().say("come here. it works better then." if _m.whose == "cat" else "hey! stand here. for luck.", "plain", 0.8)
			continue
		if b.good or b["if"] == "move": # what brings bad luck it can only notice
			_tests.append(b)
		elif b.trust > 0.4 and _m.senses.ready_for("a bad sign", 700.0):
			_tests.append(b)
			_f().feel("a bad sign", {"calm": -0.05, "safety": -0.04}, "%s. That never goes well." % _said_of(b))
		else:
			_tests.append(b)


## This is how it turned out, 0 to 1. what: with its article.
func outcome(kind: String, good: float, what: String) -> void:
	var f := _f()
	var was: float = expects.get(kind, 0.5)
	var acted := _tests.filter(func(t: Dictionary) -> bool: return t.kind == kind)
	_tests = _tests.filter(func(t: Dictionary) -> bool: return t.kind != kind)
	expects[kind] = lerpf(was, good, 0.2)
	for b: Dictionary in acted:
		if (good > 0.55) == b.good:
			b.hits = int(b.hits) + 1
			b.trust = minf(b.trust + 0.16, 1.0)
			if int(b.hits) in [2, 5]:
				f.write(("%s, and %s came out well. That's %d times now. That can't be nothing." if b.good else "%s, and look at %s. That's %d times now.") % [_said_of(b), what, int(b.hits)])
		else: # it remembers the hits much better than the misses
			b.misses = int(b.misses) + 1
			b.trust -= 0.07 - 0.03 * f.who.get("tidy", 0.0)
			if b.trust > 0.3 and _m.senses.ready_for("explained a miss", 1200.0) and b["if"] == "move":
				f.write("I %s, and it still went wrong. I must have done it the wrong way around." % SAID[b.what] if b.good else "I %s, and it went well anyway. This time." % SAID[b.what])
	for b: Dictionary in beliefs.duplicate():
		if b.trust < 0.08:
			beliefs.erase(b)
			f.write("I don't think it makes a difference whether %s. I tried it often enough.%s" % [_clause(b), " %d times yes, %d times no." % [int(b.hits), int(b.misses)]])
	# Only what really surprised it makes it look for a reason.
	if absf(good - was) < 0.2 or _m._rng.randf() > 0.3 + 0.5 * absf(good - was):
		return
	var around := _around().filter(func(a: Array) -> bool: return not beliefs.any(func(b: Dictionary) -> bool: return b["if"] == a[0] and b.what == a[1] and b.kind == kind))
	if around.is_empty():
		return
	var a: Array = around[_m._rng.randi() % around.size()]
	var new := {"kind": kind, "if": a[0], "what": a[1], "good": good > was, "trust": 0.4, "hits": 1, "misses": 0, "why": what}
	beliefs.append(new)
	if beliefs.size() > BELIEFS:
		var least: Dictionary = beliefs[0]
		for b: Dictionary in beliefs:
			if b.trust < least.trust:
				least = b
		beliefs.erase(least)
	f.feel("it saw a connection", {"interest": 0.1}, ("%s came out so well. And %s. Maybe that was it." if new.good else "%s went wrong. And %s. I'm only saying.") % [Senses._first(what), _clause(new, true)])


func _clause(b: Dictionary, past := false) -> String:
	match b["if"]:
		"move": return "I %s before" % SAID[b.what]
		"near": return ("%s was standing right there" if past else "%s stands next to it") % Feelings.the(b.what)
		"you": return "%s %s there" % [_f().your_name(), "was" if past else "is"]
	return "it %s %s" % ["was" if past else "is", b.what]


func _said_of(b: Dictionary) -> String:
	return Senses._first(_clause(b, true))


## It believes in a color, too: then more of what it makes has it.
func lucky_color() -> String:
	for b: Dictionary in beliefs:
		if b["if"] == "color" and b.good and b.trust > 0.45:
			return b.what
	return ""


# --- Hoping for something -------------------------------------------------------------------------

func compare(kind: String, hoped: float, got: float, what: String) -> void:
	var f := _f()
	var by := got - hoped
	expects[kind] = lerpf(expects.get(kind, 0.5), got, 0.2)
	if by < -0.3 and _m.senses.ready_for("it wasn't what it hoped for", 300.0):
		f.feel("it wasn't what it hoped for", {"joy": -0.07, "interest": -0.05}, "I thought %s would be more. I had already been looking forward to it.|I was so sure about %s. It was only that." % [what, what])
		perform([{"m": "lean", "n": 1}])
	elif by > 0.3 and _m.senses.ready_for("it was better than it hoped", 300.0):
		f.feel("it was better than it hoped", {"joy": 0.12, "interest": 0.12}, "I didn't expect anything of %s. And then it was the best one.|%s! I nearly didn't look." % [what, Senses._first(what)])


# --- The one thing it goes to -----------------------------------------------------------------------

## It has been with something for a while. by: how much better it feels than before.
func was_with(item: Dictionary, by: float) -> void:
	if item.is_empty() or item.type == "furniture" and item.kind != "bed":
		return
	var id := int(item.id)
	soothed[id] = clampf(soothed.get(id, 0.0) * 0.98 + maxf(by, 0.0) + (0.05 if item.get("gift", false) else 0.02), 0.0, 4.0)
	if soothed.size() > 12:
		var least: int = soothed.keys()[0]
		for i: int in soothed:
			if soothed[i] < soothed[least]:
				least = i
		soothed.erase(least)
	if soothed[id] > 0.7 and soothed[id] > soothed.get(comfort, 0.0) * 1.25 and id != comfort and soothed.has(id):
		comfort = id
		_f().write("When it's too much I go to %s. It doesn't do anything. That's what's good about it." % Feelings.the(World.name_of(item)))


## Where it goes when it's all too much, or {}.
func needs_comfort() -> Dictionary:
	if comfort == 0 or _f().now.calm > -0.3 and _f().now.safety > -0.25 and _f().now.joy > -0.45:
		return {}
	var item := _m._world.by_id(comfort)
	if item.is_empty():
		_miss_it()
		return {}
	return item if not item.has("lifted") else {}


func _miss_it() -> void:
	var gone: Array = _m._world.pocket + _m._world.loose
	for it: Dictionary in gone:
		if not it.is_empty() and int(it.id) == comfort:
			if _m.senses.ready_for("wants its thing back", 240.0):
				_f().say("where is it.|can i have it back?|i need %s." % Feelings.the(World.name_of(it)), "scared", 0.95)
			return
	comfort = 0 # it's gone for good
	soothed.erase(comfort)


func is_comfort(item: Dictionary) -> bool:
	return comfort != 0 and int(item.get("id", 0)) == comfort


# --- In its notebook, and saved ----------------------------------------------------------------------

func told() -> PackedStringArray:
	var out := PackedStringArray()
	var sure := beliefs.filter(func(b: Dictionary) -> bool: return b.trust > 0.45 and int(b.hits) > 1)
	sure.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.trust > b.trust)
	for b: Dictionary in sure.slice(0, 2):
		out.append("It goes %s if %s." % ["well" if b.good else "wrong", _clause(b)])
	return out


static func number(d: Dictionary, key: String) -> bool:
	return (d.get(key) is float or d.get(key) is int) and is_finite(d[key])


func to_data() -> Dictionary:
	return {"beliefs": beliefs.duplicate(true), "ritual": ritual.duplicate(), "did": did_ritual, "comfort": comfort, "soothed": soothed.keys().map(func(id: int) -> Array: return [id, soothed[id]]), "expects": expects.duplicate()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("beliefs") is Array:
		for b: Variant in d.beliefs.slice(0, BELIEFS):
			if b is Dictionary and KINDS.has(b.get("kind")) and b.get("if") in ["move", "near", "color", "you"] and b.get("what") is String and b.what.length() < 60 and b.get("good") is bool \
					and ["trust", "hits", "misses"].all(func(k: String) -> bool: return number(b, k)) and (b["if"] != "move" or TAKES.has(b.what)) and Gate.kind_words(b.what):
				beliefs.append({"kind": b.kind, "if": b["if"], "what": b.what, "good": b.good, "trust": clampf(b.trust, 0.0, 1.0), "hits": clampi(int(b.hits), 0, 9999), "misses": clampi(int(b.misses), 0, 9999), "why": str(b.get("why", "")).left(80)})
	if d.get("ritual") is Array:
		ritual = d.ritual.filter(func(m: Variant) -> bool: return m is String and TAKES.has(m)).slice(0, LONGEST)
	did_ritual = clampi(int(d.did), 0, 1000000) if number(d, "did") else 0
	comfort = int(d.comfort) if number(d, "comfort") else 0
	if d.get("soothed") is Array:
		for row: Variant in d.soothed.slice(0, 12):
			if row is Array and row.size() == 2 and (row[0] is float or row[0] is int) and (row[1] is float or row[1] is int):
				soothed[int(row[0])] = clampf(row[1], 0.0, 4.0)
	if d.get("expects") is Dictionary:
		for k: Variant in d.expects.keys().slice(0, 8):
			if k is String and number(d.expects, k):
				expects[k] = clampf(d.expects[k], 0.0, 1.0)
