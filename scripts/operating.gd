class_name Operating
extends RefCounted
## Somebody small in front of a machine. The first time it looks at it for a while, touches it, and gets on to find out what it does. After
## that it knows, comes back when it feels like it, and can tell you. What a kind of machine does it finds out for each kind.

const STATES := ["mech_look", "mech_on", "mech", "mech_off"]
const AGAIN := 1300.0
const HOP := 0.55              # seconds from the ground onto it

var knows := {}                # what one does -> how often it was on one

var _m: CatMind
var _id := -1
var _from := Vector3.ZERO
var _p := Vector3.ZERO         # where it is
var _on := Vector3.ZERO        # where it stands on the deck. That doesn't change, whatever the deck does
var _yaw := 0.0
var _air := 0.0                # above the deck
var _up := 0.0                 # how fast it goes up
var _flights := 0
var _best := 0.0               # how high it got
var _t := 0.0
var _touched := 0.0


func _init(mind: CatMind) -> void:
	_m = mind


func _all() -> Machines:
	return _m._world.buildings.machines


func _his() -> bool:
	return _m.whose == "raccoon"


func machine() -> Dictionary:
	return _all().by_id(_id)


func is_on(m: Dictionary) -> bool:
	return _m.doing == "mech" and _id == m.id and _air <= 0.02


func wish(w: Dictionary) -> void:
	if _all().all.is_empty():
		return
	var f := _m.feelings
	if _all().all.any(func(m: Dictionary) -> bool: return not knows.has(m.w.does)):
		w.mech = 7.0 * maxf(0.5 + 0.5 * f.now.interest + 0.4 * f.who.bold, 0.2)
	elif _m.architect._ago("mech") > AGAIN:
		w.mech = 2.0 * maxf(0.7 + 0.5 * f.now.joy + 0.3 * f.now.energy, 0.0)


func start(id := -1) -> bool:
	var m := _all().by_id(id)
	if m.is_empty():
		var new := _all().all.filter(func(o: Dictionary) -> bool: return not knows.has(o.w.does))
		var could: Array = new if not new.is_empty() else _all().all
		if could.is_empty():
			return false
		m = could[_m._rng.randi() % could.size()]
	_id = m.id
	var edge := _edge(m)
	if not edge.is_finite() or _m._world.ground.path(_m._here(), edge).is_empty():
		return false
	_m.doing = "mech_go"
	_m._go(edge)
	return true


## Beside it, on the side it comes from.
func _edge(m: Dictionary) -> Vector2:
	var c := Vector2(m.c.x, m.c.z)
	var f := Machine.foot(m.w) + 0.75
	var best := Vector2.INF
	for k in 12:
		var a := PI * 0.5 + (k + 1) / 2 * (1.0 if k % 2 == 0 else -1.0) * TAU / 12.0
		var p := c + Vector2(cos(a), sin(a)) * f * 1.12
		if _m._world.ground.is_walkable(p) and (not best.is_finite() or p.distance_to(_m._here()) < best.distance_to(_m._here())):
			best = p
	return best


func next(doing: String) -> void:
	var m := machine()
	var f := _m.feelings
	if m.is_empty():
		_m._rest()
		return
	match doing:
		"mech_go":
			var new := not knows.has(m.w.does)
			_touched = 0.0
			_m._be("mech_look", 4.5 if new and not _his() else 1.6)
			if new and not _his():
				f.say({"turns": "it goes round. it never arrives.|why is the floor in a circle?", "lifts": "the floor left. it's coming back.|it goes up without stairs?", "throws": "it's a floor with a plan.|what do the arrows want?", "swings": "it can't decide. there. back. there.|it waves with the whole floor.", "rings": "it sings by itself.|who told the bells?"}[m.w.does], "surprise", 1.0)
		"mech_look":
			if m.w.does == "rings": # nothing to get on, but one can sit there
				_t = 0.0
				_m._be("mech", _m._rng.randf_range(9.0, 14.0))
				_p = _m.cat.position
				return
			if not Machines.is_ready(m):
				_m._be("mech_look", 0.05)
				return
			_from = _m.cat.position
			_t = 0.0
			_air = 0.0
			_up = 0.0
			_flights = 0
			_best = 0.0
			_m._be("mech_on", 9.0)
			_m.cat.hop = 1.0
		"mech":
			if m.w.does == "rings":
				_got_off(m)
				return
			if not Machines.is_ready(m) or _air > 0.02:
				_m._be("mech", 0.05)
				return
			var edge := _edge(m)
			_from = Vector3(edge.x, 0, edge.y) if edge.is_finite() else _from
			_t = 0.0
			_m._be("mech_off", 9.0)
			_m.cat.hop = 1.0
		"mech_off": _got_off(m)
		_: _m._rest()


## Where it stands on it: not in the middle, somebody else may already be there.
func _place(m: Dictionary) -> Vector3:
	var one := Machines.deck_of(m)
	var d: Dictionary = one.p.deck
	var side := 0.5 if _his() else -0.5
	return m.c + one.now * Vector3(side * d.r * (1.3 if d.round else 1.0), d.top, 0.35 * d.r)


func tick(delta: float) -> void:
	var m := machine()
	if m.is_empty():
		_m._rest()
		return
	var cat := _m.cat
	_t += delta
	match _m.doing:
		"mech_look":
			_touched += delta
			if _touched > 0.9:
				_touched = 0.0
				cat.tap()
		"mech_on", "mech_off":
			var on := _m.doing == "mech_on"
			var u := clampf(_t / HOP, 0.0, 1.0)
			var there := _place(m) if on else _from
			var here := _from if on else _p
			_be_at(here.lerp(there, smoothstep(0.0, 1.0, u)) + Vector3(0, sin(u * PI) * 0.35, 0))
			if u >= 1.0:
				if on:
					_p = there
					var deck: Transform3D = Machines.deck_of(m).now
					_on = deck.affine_inverse() * (there - m.c)
					_yaw = deck.basis.get_euler().y
					_m._be("mech", _m._rng.randf_range(13.0, 20.0) if m.w.does != "lifts" else (Machine.WAITS * 1.5 + (m.w.tall - 2.6) / 1.5))
				else:
					cat.level = 0.0
					_m._timer = 0.0
		"mech":
			if m.w.does == "rings":
				cat.pose = Vector4(0, 0.1 * sin(_t * TAU / (Machine.BEAT * 4.0)), 0, 0.2)
				return
			var one := Machines.deck_of(m)
			if _air <= 0.0 and _up <= 0.0:
				_p = m.c + one.now * _on # the floor goes, so it goes
				if one.p.deck.round:
					var yaw: float = one.now.basis.get_euler().y
					cat.rotation.y += wrapf(yaw - _yaw, -PI, PI)
					_yaw = yaw
				cat.pose = Vector4(0, 0, 0, 0.14)
			else:
				_up -= Machine.PULL * delta
				_air = maxf(_air + _up * delta, 0.0)
				_best = maxf(_best, _air)
				if _air <= 0.0:
					_up = 0.0
					cat.hop = 1.0
			_be_at(_p + Vector3(0, _air, 0))
			if _m.feelings.now.joy > -0.5 and _t > 3.0 and _t - delta <= 3.0:
				_says(m)


## Between two of its steps the floor goes on, too.
func show() -> void:
	if _m.doing == "mech" and _air <= 0.0 and _up <= 0.0:
		var m := machine()
		if not m.is_empty() and m.w.does != "rings":
			_be_at(m.c + Machines.deck_of(m).now * _on)


func _be_at(p: Vector3) -> void:
	_m.cat.position.x = p.x
	_m.cat.position.z = p.z
	_m.cat.level = maxf(p.y, 0.0)


## The spring let go.
func thrown(high: float) -> void:
	_up = sqrt(2.0 * Machine.PULL * high)
	_air = 0.03
	_flights += 1
	if _flights == 1:
		_m.feelings.say("wheeeee!|I'M UP|oh. oh! oh!!" if not _his() else "WHEEE. exactly as calculated!|yes! yes! yes!", "happy", 1.0)


func _says(m: Dictionary) -> void:
	if _m._rng.randf() > (0.9 if not knows.has(m.w.does) else 0.4):
		return
	var it: String = {"turns": "hello again. hello again. hello again.|i've seen that lamp before. and again.", "lifts": "everything gets smaller. not me.|i can see our whole house from here.", "swings": "my stomach comes later.|there. and back. and there.", "throws": ""}.get(m.w.does, "")
	if it != "":
		_m.feelings.say(it, "happy", 0.9)


func _got_off(m: Dictionary) -> void:
	var f := _m.feelings
	var does: String = m.w.does
	var first := not knows.has(does)
	knows[does] = int(knows.get(does, 0)) + 1
	_m.cat.level = 0.0
	_m.cat.pose = Vector4.ZERO
	_m.architect._since.mech = f.age
	if first and _his():
		f.feel("he tried out his machine", {"pride": 0.3, "joy": 0.25}, {"turns": "It goes round and nothing falls off. I sat on the edge, because it's faster there. In the middle one only turns. That's not a mistake, that's how round things are.", "lifts": "Up, wait, down. I counted the wait. It's long enough for short legs.", "throws": "I worked out %d steps, and it was %d steps. I'm lying on my back and I'm very happy with my arithmetic." % [roundi(Machine.throws(m.w) / 0.7), roundi(maxf(_best, 0.1) / 0.7)],
			"swings": "It takes exactly as long with me on it as without me. I tried to be heavier. It didn't care.", "rings": "Every bell came when its pin said so. Nobody was late."}[does])
		f.say("it works. of course it works. i had no doubts. three.|zero accidents.", "happy", 1.0)
	elif first:
		f.feel("it found out what a machine does", {"joy": 0.35, "interest": 0.3, "them.liking": 0.1}, {"turns": "There's a floor that goes round. I stood still and everything else walked past me in a row, and then it all came again. At the edge it's fast. In the middle it isn't. I don't know who decided that.", "lifts": "The floor went up with me on it. I didn't climb. I was just taller for a while.",
			"throws": "The floor waited until I stood still, and then it threw me into the air. I was up there for as long as it takes to think \"oh\". Then I was back. I want to do it again.", "swings": "It goes there and it comes back, and it always takes the same time. My stomach is a bit later than me.", "rings": "It plays the same song every time and it's never bored. I sat in front of it. I think I'm like that, too."}[does])
		f.say("again.|now i know what it does.|he made that. he made THAT.", "happy", 1.0)
		var o := _m._world.other_of(_m.whose)
		if o:
			o.feelings.feel("the cat likes his machine", {"pride": 0.22, "joy": 0.12, "them.liking": 0.06}, "The cat got on my machine, and got off again, and looked at it as if it could talk. That's all I ever wanted from a machine.")
	else:
		f.feel("it used the machine", {"joy": 0.14, "calm": 0.06}, "")
	_m._rest()


func look_at() -> Vector3:
	var m := machine()
	if m.is_empty():
		return Vector3.INF
	if _m.doing == "mech" and m.w.does != "rings":
		return _m.cat.position + Vector3(sin(_t * 0.6) * 5.0, 0.6, cos(_t * 0.6) * 5.0)
	return m.c + Vector3(0, minf(m.w.tall * 0.5, 2.4), 0)


# --- When you talk about it ------------------------------------------------------------------------

## What it says about the machine you stand at, or the one you name: {"says", "tone", "about"}, or {}.
func asks(said: String) -> Dictionary:
	var you := CatMind._flat(_m._player.position)
	var m := _all().at(you, 4.0)
	var named := YourWords._has("\\b(?:%s)\\b" % Machine.ORDERS, said) != null
	if m.is_empty() and named and not _all().all.is_empty():
		m = _all().all[-1]
	if m.is_empty() or not named and not YourWords._has("\\b(?:this|that|it|the (?:thing|floor|wheel|plate|platform|sails|gears|cogs|bells|spring))\\b", said):
		return {}
	var w: Dictionary = m.w
	var out := func(says: String, tone := "idea") -> Dictionary: return {"what": "machine", "says": says, "tone": tone, "item": {}, "about": m.b.name, "ask": []}
	if YourWords._has("^(?:build|make|can you (?:build|make)|could you|i want|give me)\\b", said) or YourWords._has("\\bhow (?:is|'s|are) (?:it|that|this|you) ?(?:going)?$|\\bwhat time\\b", said):
		return {}
	if YourWords._has("\\b(?:come|get|hop|jump|ride|try|let'?s|wanna|want to)\\b.*\\b(?:on (?:it|this|that|the)|with me|together|again|it out|it too|on)\\b|^(?:try|ride) (?:it|this|that)\\b", said):
		if not _m.is_free_for_you():
			return out.call("later. i'm in the middle of something.|yes. when this is done.", "plain")
		_m.deeds._next.append({"what": "ride", "machine": m.id, "until": _m.feelings.age + 60.0})
		return out.call("yes!|coming. leave me some room." if knows.has(w.does) or _his() else "is it nice? okay. okay!|you first. no, me. no, both.", "happy")
	if YourWords._has("\\bwhy\\b", said):
		return out.call("because %s, and nobody was using that.|i read how it works. then i had to know if that's true. it is." % {"wind": "there's wind all day", "water": "water falls down for free", "motor": "a motor wants something to do", "weight": "everybody is heavy all day"}[w.power] if _his() else "he wanted to know if it works. that's a good reason. i do that, too.")
	if YourWords._has("\\bhow (?:do|can|should|to) ?(?:i|you|we|one|use|get|ride)\\b", said) and not YourWords._has("\\b(?:make|made|build|built|come up)\\b", said):
		return out.call(Machine.use(w))
	if YourWords._has("\\bhow (?:does|do|did|is|are)\\b", said) and YourWords._has("\\b(?:work|works|go|goes|move|moves|run|runs|turn|turns|made|built|make|build|powered|function)\\b", said):
		return out.call(Machine.how(w, not _his()))
	if YourWords._has("\\bwhat(?:'s| is| are| does| do)\\b", said) and YourWords._has("\\b(?:do|does|for|this|that|machine|thing|it)\\b", said) and not YourWords._has("\\b(?:favou?rite|time|day|up|your name|doing|wrong|think|like)\\b", said):
		if not _his() and not knows.has(w.does):
			return out.call("i don't know yet. it moves. i want to find out.")
		return out.call({"turns": "it goes round. you get on and look at everything once.", "lifts": "it takes you up, waits, and brings you back.", "throws": "it throws you. up. on purpose.", "swings": "it swings. a whole floor of it.", "rings": "it plays a song. the pins know it by heart."}[w.does])
	return {}


func to_data() -> Dictionary:
	return knows.duplicate()


func from_data(d: Variant) -> void:
	if d is Dictionary:
		for key: Variant in d:
			if Machine.DOES.has(key) and (d[key] is float or d[key] is int):
				knows[key] = int(d[key])
