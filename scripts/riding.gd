class_name Riding
extends RefCounted
## How an animal gets to know a floor that moves. The first time it stands in front of one, taps it with a paw, and then dares to get
## on. From then on it knows what they are for: when it has somewhere to go it takes one if that's quicker (Movers.quicker), and now
## and then it rides one because that's nice. Whoever builds them tries them out before anybody else does.

const STATES := ["ride_look", "ride", "ride_against"]
const GOING := ["ride_go", "ride_to", "ride_back"]
const LONGER := 900.0          # seconds until it wants to ride again just like that

var knows := false
var rides := 0                 # how often it rode for fun
var used := 0                  # how often it took one because it was quicker

var _m: CatMind
var _line := {}
var _with_you := false
var _still := 0.0
var _spoke := -1e5
var _next_step := -1e5         # when it may look for a way beside a belt again
var _heading := Vector2.INF
var _stepped := 0
var _beside := []
var beside := 0                # how often it stepped off one that went the other way


func _init(mind: CatMind) -> void:
	_m = mind


func _moving() -> Movers:
	return _m._world.buildings.moving


func _his() -> bool:
	return _m.whose == "raccoon"


# --- Every step --------------------------------------------------------------------------------

## The way it takes: with a belt in it, if it knows them and that's quicker.
func way(found: PackedVector2Array, from: Vector2, to: Vector2) -> PackedVector2Array:
	if found.is_empty():
		return found
	if _m.gait.runs and found.size() > 2 and _m._world.ground.is_straight(from, to): # no detour over the nice stones
		found = PackedVector2Array([to])
	if not knows or _m.doing in ["game", "pace", "raise_go", "measure_out"] or GOING.has(_m.doing) or _moving().lines.is_empty():
		return found
	var best := _moving().quicker(found, from, to, _m.gait.on_average(from.distance_to(to)))
	if best != found:
		used += 1
	return best


## The floor carries it. Returns how fast its legs go on top of what they do anyway, when it wants to stay where it is.
func carried(delta: float) -> float:
	var cat := _m.cat
	if cat.level > 0.0 or _m.in_bed or _m._flight > 0.0 or not _m.architect._high.is_empty() or _moving().belts.is_empty():
		return 0.0
	var push := _moving().push(Vector3(cat.position.x, 0.0, cat.position.z))
	if push == Vector3.ZERO:
		return 0.0
	var on_it_too := _moving().push(_m._player.position).dot(push) > 0.1
	if _m.doing == "ride_against" or not _m._walking and not STATES.has(_m.doing) and _m.feelings.talks > 0.0 and not on_it_too: # somebody is talking to it: it stays, and its feet do the work
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(push.x, push.z), 1.0 - exp(-5.0 * delta))
		return push.length()
	var to := _m._here() + Vector2(push.x, push.z) * delta
	if _m._world.ground.is_walkable(to):
		cat.position.x = to.x
		cat.position.z = to.y
		_moving().rode[_m.whose] = _moving().rode.get(_m.whose, 0.0) + push.length() * delta
	return 0.0


## The floor goes the other way? Nobody walks on the spot forever: it steps off to the side and goes along beside it.
## Returns how fast it has to be at least, if there is no room beside it.
func against(route: PackedVector2Array) -> float:
	if route.is_empty() or _m.cat.level > 0.0 or _m.doing.begins_with("ride") or _moving().belts.is_empty():
		return 0.0
	var here := _m._here()
	var push3 := _moving().push(Vector3(here.x, 0.0, here.y))
	var push := Vector2(push3.x, push3.z)
	var way := (route[0] - here).normalized()
	if push.length() < 0.1 or way.dot(push.normalized()) > -0.3:
		return 0.0
	if _m.feelings.age < _next_step:
		return push.length() + 0.9
	_next_step = _m.feelings.age + 1.0
	if _heading != _m._goal:
		_heading = _m._goal
		_stepped = 0
	if _stepped >= 4: # enough of that. It hurries
		return push.length() + 0.9
	while _m._route.size() > 1 and _beside.has(_m._route[0]): # what it had in mind a moment ago
		_m._route.remove_at(0)
	var next := _m._route[0]
	var ground := _m._world.ground
	var along := push.normalized()
	var far := maxf((here - next).dot(along), 0.0)
	var over := (next - here).dot(along.orthogonal())
	var there := signf(over) if absf(over) > 0.3 else 1.0 # on the side where it wants to go anyway
	var sides := [0.9, 1.4, 2.0, 2.8, 3.6, -0.9, -1.4, -2.0, -2.8, -3.6] if absf(over) > 0.3 else [0.9, -0.9, 1.4, -1.4, 2.0, -2.0, 2.8, -2.8, 3.6, -3.6]
	for side: float in sides:
		var off := along.orthogonal() * side * there
		var to := here + off
		var on := to - along * far
		if ground.is_walkable(to) and ground.is_straight(here, to) and ground.is_straight(to, on) and not _pushes(to, along) and not _pushes(on, along) and not _pushes((to + on) * 0.5, along):
			_beside = [on, to - along * minf(0.6, far)]
			_m._route.insert(0, _beside[0])
			_m._route.insert(0, _beside[1])
			beside += 1
			_stepped += 1
			return 0.0
	return push.length() + 0.9


func _pushes(p: Vector2, along: Vector2) -> bool:
	var push := _moving().push(Vector3(p.x, 0.0, p.y))
	return Vector2(push.x, push.z).dot(along) > 0.1


# --- For fun, and the first time ---------------------------------------------------------------

func wish(w: Dictionary) -> void:
	if _moving().lines.is_empty():
		return
	var f := _m.feelings
	if not knows:
		w.ride = 7.0 * maxf(0.5 + 0.5 * f.now.interest + 0.4 * f.who.bold, 0.2)
	elif _m.architect._ago("ride") > LONGER:
		w.ride = 1.8 * maxf(0.7 + 0.4 * f.now.joy + 0.3 * f.now.energy, 0.0)


## True if there is one to ride. It takes the one that's nearest, or the one it is asked for.
func start(line := {}) -> bool:
	_line = line
	if _line.is_empty():
		for l in _moving().lines:
			if _line.is_empty() or l.a.distance_to(_m._here()) < _line.a.distance_to(_m._here()):
				_line = l
	if _line.is_empty():
		return false
	var before: Vector2 = _m._world.ground.nearest_free(_line.a - _line.dir * 0.9)
	if _m._world.ground.path(_m._here(), before).is_empty():
		return false
	_m.doing = "ride_go"
	_m._go(before)
	return true


func next(doing: String) -> void:
	var f := _m.feelings
	match doing:
		"ride_go", "ride_back":
			if not _is_there():
				_m._rest()
				return
			_m._be("ride_look", 4.5 if not knows and not _his() else 1.2)
			if not knows and not _his():
				f.say("whoa, the floor is moving!|look, the floor moves!", "surprise", 1.0)
		"ride_look":
			if not _is_there():
				_m._rest()
				return
			_m.doing = "ride_to"
			_m._go(_line.a + _line.dir * 1.3)
		"ride_to":
			_still = 0.0
			_m._be("ride", _moving().seconds(_line, 0.0, _line.long, 0.12) + 4.0)
			_m.cat.hop = 1.0 if not knows else _m.cat.hop
		"ride": _got_off()
		"ride_against":
			f.feel("it walked against the floor", {"joy": 0.12, "energy": -0.08}, "I walked against it with all my legs and stayed exactly where I was. I have never been so busy being here.|It goes there, I go here. Together we go nowhere. I liked it." if not _his() else "I walked against my own floor. It won. That's how I know the motor is good.")
			_m._be("ride", 14.0)
			_still = 0.0
		_: _m._rest()


func _is_there() -> bool:
	return _moving().lines.any(func(l: Dictionary) -> bool: return is_same(l, _line))


func tick(delta: float) -> void:
	match _m.doing:
		"ride_look":
			_still += delta
			if _still > 0.8:
				_still = 0.0
				_m.cat.tap()
		"ride", "ride_against":
			if not _is_there():
				_m._rest()
				return
			var on := _moving().push(_m.cat.position)
			_still = 0.0 if on != Vector3.ZERO else _still + delta
			if _m.doing == "ride":
				_m.cat.rotation.y = lerp_angle(_m.cat.rotation.y, atan2(-_line.dir.x, -_line.dir.y), 1.0 - exp(-3.0 * delta))
				_m.cat.pose = Vector4(0, 0, 0.0, 0.14 if on != Vector3.ZERO else 0.0) # it sits a little, so it doesn't fall over
				var you := Vector2(_m._player.position.x, _m._player.position.z)
				if on != Vector3.ZERO and not _moving().line_at(you).is_empty() and you.distance_to(_m._here()) < 6.0:
					_with_you = true
				if on != Vector3.ZERO and _m.feelings.age - _spoke > 300.0 and _m._rng.randf() < delta * 0.25:
					_spoke = _m.feelings.age
					_m.feelings.say(("this is fun! we don't even have to walk!|you're riding, too!" if _with_you else "i don't have to walk! this is great!|this is so easy!|look, i'm riding!") if not _his() \
						else ("nice, right? i built that!|it's fast, right?" if _with_you else "it works so well!|i like riding on this.|i'm glad i built this."), "happy", 0.9)
			if _m.doing == "ride" and _m._rng.randf() < delta * 0.04:
				maybe_against()
			if _still > (0.35 if _moving().line_at(_m._here(), 1.0).is_empty() else 1.4): # off, not only over a still piece
				_m._timer = 0.0


func _got_off() -> void:
	var f := _m.feelings
	_m.cat.pose = Vector4.ZERO
	var first := not knows
	knows = true
	rides += 1
	_m.architect._since.ride = f.age
	_m.architect.counts.rode = _m.architect.counts.get("rode", 0) + 1
	if first and _his():
		f.feel("he tried out the moving floor", {"pride": 0.3, "joy": 0.2}, "I stood on it with all four feet and did nothing, and I still got there. First ride. No bumps. I wrote down zero bumps.")
		f.say("it moves! it really moves!|now nobody has to walk so far!", "happy", 1.0)
	elif first:
		f.feel("it rode on a floor that moves", {"joy": 0.35, "interest": 0.3, "them.liking": 0.1}, "There's a floor in the long street that goes somewhere all day, even if nobody wants to. I stood on it and the city went past me. If I walk on it as well I'm twice as fast. One goes there, the one beside it comes back. Now I know that.")
		f.say("again!|that was fun! i didn't even have to walk.", "happy", 1.0)
		var o := _m._world.other_of(_m.whose)
		if o:
			o.feelings.feel("the cat likes the moving floor", {"pride": 0.2, "joy": 0.12, "them.liking": 0.06}, "The cat rode my floor to the end, got off, and looked at it. Then it looked at me. That was a good look.")
	elif _with_you:
		f.feel("it rode with you", {"joy": 0.18, "company": 0.2, "you.warmth": 0.05}, "%s and I rode together. We stood next to each other and got somewhere." % Senses._first(f.your_name()))
	else:
		f.feel("it rode the moving floor", {"joy": 0.12, "calm": 0.12}, "I rode the floor to the end. The lamps come toward you one after the other and none of them wants anything.|I took the floor out and the other floor home. Nothing happened. It was very good." if _m.senses.ready_for("rode it", 2400.0) else "")
	_with_you = false
	# And back again, on the other side.
	var back := {}
	for l in _moving().lines:
		if l.of == _line.of and l.dir.dot(_line.dir) < -0.9:
			back = l
	if not back.is_empty() and rides % 2 == 1 and _m._rng.randf() < 0.75 and _m.is_free_for_you():
		_line = back
		_m.doing = "ride_back"
		_m._go(_m._world.ground.nearest_free(back.a - back.dir * 0.9))
		return
	_m._rest()


## Somewhere in the middle of a ride it turns around, to see who wins.
func maybe_against() -> void:
	if _m.doing == "ride" and rides > 1 and _m._timer > 6.0 and _moving().push(_m.cat.position).length() > 2.0:
		_m._be("ride_against", _m._rng.randf_range(5.0, 9.0))


# --- When you talk about it ----------------------------------------------------------------------

## What it says when you ask about a floor that moves, or whether it comes along: {"says", "tone", "about"}, or {}.
func asks(said: String) -> Dictionary:
	var all := _moving()
	var named := Movers.is_in(said)
	var there := YourWords._has("\\b(?:floor|street|road|path|ground|walkway|ramp|belt|arrows?|thing|this|that|it)\\b", said) != null
	var you := _m._player.position
	var on := not all.is_empty() and all.push(you) != Vector3.ZERO
	var near := on or not all.line_at(Vector2(you.x, you.z), 3.0).is_empty()
	var out := func(says: String, tone := "idea") -> Dictionary: return {"what": "which", "says": says, "tone": tone, "item": {}, "about": "moving walkway", "ask": []}
	if all.is_empty():
		if named and YourWords._has("\\b(?:what(?:'s| is| are)|know)\\b", said):
			return out.call("a floor that walks. i want to see one.|a floor that goes somewhere. he could build that." if not _his() else "a floor that does the walking for you. i could build one. say when.")
		return {}
	if (named or near and there or on) and YourWords._has("\\b(?:ride|come|get on|hop on|stand on|go)\\b.*\\b(?:with me|together|along|again|on it|too|on (?:the|that|this))\\b|\\b(?:let'?s|shall we|wanna|want to) (?:ride|get on|hop on)\\b|^(?:hop|get) on\\b", said):
		if _m.doing == "sleep" or not _m.is_free_for_you():
			return out.call("later. i'm in the middle of something.|yes. when this is done.", "plain")
		var line := all.line_at(Vector2(you.x, you.z), 3.0)
		if line.is_empty() and not all.lines.is_empty():
			line = all.lines[0]
		if not line.is_empty() and not _m._world.ground.path(_m._here(), _m._world.ground.nearest_free(line.a - line.dir * 0.9)).is_empty():
			_m.deeds._next.append({"what": "ride", "line": line, "until": _m.feelings.age + 60.0})
			return out.call("yes. stand still, it does the rest.|coming. i take the side with the arrows." if knows and not _his() else "yes. does it hurt?|okay. you first. no. together." if not _his() else "all aboard. keep right.|finally somebody who appreciates belts.", "happy")
		return out.call("i can't get there from here.|there's something in the way.", "plain")
	if not named and not (near and there) or not named and YourWords._has("\\b(?:that thing|over there|up there|it going|your|everything|how(?:'s| is) it$)\\b", said):
		return {}
	if YourWords._has("\\bwhy\\b", said):
		return out.call(("he built it so nobody has to walk so far. i walk on it anyway. then i'm fast." if knows else "i don't know yet. it started, and it doesn't stop. i want to try it.") if not _his() \
				else "i counted the steps people take here. it was a lot. now the floor does some of them.|because it's a long way, and legs are short. mine mostly.")
	if YourWords._has("\\bhow (?:do(?:es)?|did|is|are|to|can|should)\\b", said):
		if YourWords._has("\\bhow (?:do|can|should|to) ?(?:i|you|we|one|use|get|ride|stand)\\b", said) and not YourWords._has("\\bmake|build\\b", said):
			return out.call("look at the arrows. they point where it goes. stand on it. if you walk too, you're twice as fast. the other side comes back.|step on where the light is. then don't do anything. it's nice.")
		return out.call("there's a wheel in the little house beside it. the wheel turns, so the floor has to go." if not _his() else "small wheel turns the big wheel, big wheel pulls the belt. it starts slow, so nobody falls over. in front of doors it stands still.|a motor, two wheels, one long belt. slow at both ends, fast in the middle. that's the whole secret.")
	if YourWords._has("\\bwhat\\b", said) and YourWords._has("\\b(?:what(?:'s| is| are)|what do(?:es)?)\\b", said) and not YourWords._has("\\b(?:favou?rite|time|day|up|your name|doing|wrong)\\b", said) and (named or on):
		return out.call("a floor that walks. you stand on it and you go. one side there, one side back." if knows and not _his() else "it's a floor, but it goes. i haven't been on it yet." if not _his() else "my moving floor. right side goes out, left side comes home. walk on it and you're faster than running. nearly.")
	if YourWords._has("\\b(?:cool|nice|great|love|like|awesome|amazing|fun|good|best|fast)\\b", said):
		return out.call("i like it too. everything goes past and says nothing.|yes. it never gets tired. i asked." if not _his() else "thank you. no bumps. did you notice? no bumps.|i know. i ride it when nobody looks.", "happy")
	return {}


func look_at() -> Vector3:
	if _line.is_empty():
		return Vector3.INF
	var ahead: Vector2 = _m._here() + _line.dir * 6.0
	return Vector3(ahead.x, 0.1 if _m.doing == "ride_look" else 0.9, ahead.y)


func to_data() -> Dictionary:
	return {"knows": knows, "rides": rides}


func from_data(d: Variant) -> void:
	if d is Dictionary:
		knows = d.get("knows") == true
		rides = int(d.rides) if d.get("rides") is float or d.get("rides") is int else 0
