class_name Feasting
extends RefCounted
## Keeping a special day, see feast.gd: one custom after another, all day long, each in its own way.

const GOING := ["feast_go"]
const MOST_LIGHTS := 9
const STATES := ["feast"]
const DANCE := {"moves": {"beat": 0.42, "path": [[-0.8, 0.0, 0.5], [0.0, 0.9, 0.5], [0.8, 0.0, 0.5], [0.0, -0.7, 0.5], [-0.8, 0.0, 0.5], [0.0, 1.0, 0.5], [0.8, 0.0, 0.5]]}}

var counts := {}              # what it did today
var kept := {}                # name -> how many times it kept that day

var _m: CatMind
var _told := {}               # "today" and "tomorrow" -> on which day it said so
var _last := -1e6
var _what := ""
var _card := {}
var _item := {}
var wanted := {}              # lights you asked for: {"places", "colors"}
var _colors := []
var _place: Variant = null    # where he hangs lights over a whole building, see festoons.gd
var _time := 0.0


func _init(mind: CatMind) -> void:
	_m = mind


## Called now and then: what day is it?
func look_at_the_calendar() -> void:
	var f := _m.feelings
	var day := Days.day_number()
	if _m.doing == "sleep":
		return
	var card := Feast.today()
	if _m.whose == "cat":
		take_down(_m._world)
		# Nothing it knows of is coming up: what do they do out there today?
		# First today, and when it has been there and there was nothing, tomorrow.
		var asked_today: bool = _told.get("asked today", 0) == day
		if card.is_empty() and (not asked_today or _told.get("asked", 0) != day) and _m._world.wonder_about == "" and f.age > (300.0 if not asked_today else 900.0) * maxf(_m.pace, 1.0) and Feast.in_days(1).is_empty() and Feast.in_days(2).is_empty():
			_told["asked today" if not asked_today else "asked"] = day
			var soon := Time.get_datetime_dict_from_unix_time((day + int(asked_today)) * 86400 + 43200)
			var called: String = {"christmas eve": "christmas eve", "christmas": "christmas", "last of the year": "new year's eve", "new year": "new year's day", "valentine": "valentine's day", "april first": "april fools' day", "halloween": "halloween"}.get(Remarks.holiday(soon), "") # the ones everybody has heard of
			_m._world.wonder_about = called if called != "" else "%s %d holiday" % [Feast.MONTHS[soon.month - 1], soon.day]
	if not card.is_empty() and _told.get("today", 0) != day:
		_told.today = day
		counts = {}
		kept[card.name] = int(kept.get(card.name, 0)) + 1
		f.feel("it's a special day", {"joy": 0.3, "interest": 0.25}, "Today is \"%s\". I read about it. They %s. So we do that too." % [card.name, Feast.told(card)] if kept[card.name] == 1 else "It's \"%s\" again. I know how that goes." % card.name)
		f.say("it's %s today! yay!|happy %s!|today is %s! let's celebrate!".replace("%s", card.name.to_lower()), "happy", 0.9)
	var next := Feast.in_days(1)
	if not next.is_empty() and _told.get("tomorrow", 0) != day:
		_told.tomorrow = day
		if Feast.subject(next) != "" and not Cards.can_make(Cards.named(Feast.subject(next))) and _m._world.wonder_about == "":
			_m._world.wonder_about = Feast.subject(next)
		f.feel("tomorrow is a special day", {"interest": 0.25, "calm": -0.05}, "Tomorrow is \"%s\". I have to think about what I need for that." % next.name)


## "Can you put up some red lights?", "decorate the library", "take the lights down". What it answers and how, or nothing.
func hears(said: String) -> Array:
	const LIGHTS := "(?:string |fairy |christmas |holiday |party |twinkl\\w+ )*(?:lights|festoons?|garlands?|decorations)"
	if YourWords._has("\\b(?:roads?|streets?|paths?|lamps?|cake|turn (?:on|off)|did|do you like|who|why|when|where)\\b|^(?:i|he|she|they|we) (?:put|hung|like|love|saw|decorated)\\b", said):
		return []
	var all := _m._world.festoons
	if YourWords._has("\\b(?:take|pull|get|bring) (?:down )?(?:all )?(?:the |those |these |your |of )*%s(?: down| off| away)?\\b|\\bno more %s\\b" % [LIGHTS, LIGHTS], said) and (YourWords._has("\\b(?:down|off|away|no more)\\b", said) != null):
		for m: CatMind in _m._world.minds():
			m._feasting.wanted = {}
		return ["okay, they're down.|okay, all gone!", "plain"] if all.clear() > 0 else ["there are no lights up right now.", "plain"]
	if YourWords._has("\\b(?:put|hang|string|set)(?: up)? .{0,30}\\b%s\\b|\\bdecorate\\b|\\bmake it (?:look )?(?:festive|christmassy)\\b" % LIGHTS, said) == null:
		return []
	var o: CatMind = _m._world.friend
	if o == null:
		return ["i can't reach that high. we need somebody with a ladder.", "idea"]
	var places := []
	for b in _m._world.buildings.done():
		var name := str(b.get("name", "")).to_lower().trim_prefix("the ")
		if name.length() > 3 and said.contains(name) and b.plan.get("kind", "") in ["house", "raised", "measured"]:
			places.append(int(b.id))
	if places.is_empty():
		for i in Festoons.MOST if YourWords._has("\\b(?:everything|everywhere|all|whole|every)\\b", said) else 3:
			var place: Variant = all.bare_place(places)
			if place != null:
				places.append(place)
	if places.is_empty():
		return ["there are lights on everything already!" if not all.list.is_empty() else "there's nothing to hang them on yet. we have to build something first!", "plain"]
	var colors := []
	for word in said.replace(",", " ").split(" ", false):
		var w := word.rstrip("?!. ")
		if Reader.COLORS.has(w):
			colors.append(Reader.COLORS[w])
	if colors.is_empty():
		colors = Feast.colors_of(Feast.today() if not Feast.today().is_empty() else {"air": "stars"})
	o._feasting.wanted = {"places": places, "colors": colors.slice(0, 6)}
	if _m.whose == "raccoon":
		return ["ooh, lights! okay, i'll hang them up.|sure! i'll get the ladder.|good idea! i'll put them up.", "happy"]
	return ["he can reach higher. i told him!|ooh, lights! i'll tell him.", "happy"]


func wish(w: Dictionary) -> void:
	if not wanted.is_empty() and not _m._world.away:
		w.feast = 90.0
		return
	var card := Feast.today()
	if card.is_empty() or _m._world.away or _m.feelings.age - _last < 260.0:
		return
	w.feast = 34.0 * clampf(0.7 + 0.4 * _m.feelings.now.joy + 0.3 * _m.feelings.who.playful, 0.2, 1.4)


func start() -> bool:
	if not wanted.is_empty():
		_what = "light"
		_item = {}
		_place = wanted.places.pop_front()
		_colors = wanted.colors
		if wanted.places.is_empty():
			wanted = {}
		if _place is String or not _m._world.buildings.by_id(int(_place)).is_empty():
			_card = {"name": Festoons.YOU}
			_go(_m._world.festoons.stand_at(_place))
			return true
	_card = Feast.today()
	if _card.is_empty():
		return false
	_last = _m.feelings.age
	var could: Array = _card.does.duplicate()
	if _card.air != "" and not could.has("light"):
		could.append("light")
	var often := func(what: String) -> float: return counts.get(what, 0) * (0.4 if what == "light" and _m.whose == "raccoon" else 1.0) # he has the whole place to light up
	could.sort_custom(func(a: String, b: String) -> bool: return often.call(a) < often.call(b))
	for what: String in could:
		if _begin(what):
			counts[what] = counts.get(what, 0) + 1
			return true
	return false


func _begin(what: String) -> bool:
	_what = what
	var w := _m._world
	match what:
		"light":
			_place = _m._world.festoons.bare_place() if _m.whose == "raccoon" else null
			if _place != null:
				_item = {}
				_go(_m._world.festoons.stand_at(_place))
				return true
			_item = _bare_thing()
			if _item.is_empty():
				return false
			_go(_m._in_front_of(_item))
		"give":
			if not World.alone and int(kept.get("for you " + _card.name, 0)) != Days.day_number() and _m._with_you.for_you == "" and not w.strain.is_full and _m._with_you.comfort() > 0.0 and _m._with_you.gift_idea() != "" and _m.job.is_empty():
				kept["for you " + _card.name] = Days.day_number() # everybody gets one, you too
				if _m._with_you.start("bring"):
					return true
			return _m._company.other() != null and _m._company.start("gift")
		"make":
			var things: Array = (_card.things + [Cards.named(Feast.subject(_card))]).filter(func(n: String) -> bool: return Cards.can_make(n))
			if things.is_empty() or w.strain.is_full or not _m.job.is_empty():
				return false
			_m._about = things[_m._rng.randi() % things.size()]
			_m._ponder("piece")
		_:
			var o := _m._company.other()
			var near: Vector2 = o._here() if o and o.doing != "sleep" else _m._stage()
			_go(w.ground.random_place(near, 3.0, _m._rng))
	return true


func _go(to: Vector2) -> void:
	_m.doing = "feast_go"
	_m._go(to)


## Something of its own that nothing hangs over yet.
func _bare_thing() -> Dictionary:
	if _m._world.items.filter(func(i: Dictionary) -> bool: return i.has("feast")).size() >= MOST_LIGHTS:
		return {}
	var all := _m.mine().filter(func(i: Dictionary) -> bool: return i.type == "piece" and not i.has("unfinished") and not i.has("making") and not i.has("air") and not i.has("feast"))
	return all[_m._rng.randi() % all.size()] if not all.is_empty() else {}


func next(doing: String) -> void:
	if doing == "feast_go":
		_time = 0.0
		_m._be("feast", {"light": 6.0, "sing": 11.0, "dance": 13.0}.get(_what, 9.0))
		if _what == "light" and _place != null:
			_m._world.festoons.hang(_place, _card.name, _colors if _card.name == Festoons.YOU else Feast.colors_of(_card))
			_m.cat.hop = 0.6
		elif _what == "light" and not _item.is_empty() and not _item.has("air"):
			var stuff: String = _card.air if _card.air != "" else "stars"
			_item.feast = {"way": Air.STUFF[stuff][5], "stuff": stuff, "colors": Air.STUFF[stuff][1].duplicate(), "when": "always", "because": _card.name}
			_m._world.life.changed(_item)
			_m.cat.hop = 0.6
		elif _what == "sing":
			_m._world.ambience.sing_aloud(_m)
		return
	_m.cat.pose = Vector4.ZERO
	var f := _m.feelings
	if _card.name == Festoons.YOU:
		f.feel("he hung up lights for you", {"joy": 0.15, "pride": 0.2, "you.warmth": 0.05}, "You wanted lights. I hung them %s, and stood there until they all glowed." % ("around the middle" if _place is String else "along a roof"))
		if wanted.is_empty():
			f.say("the lights are up! do you like them?|done! look at all the lights!", "happy", 0.95)
		_m._rest()
		return
	f.feel("it kept \"%s\"" % _card.name, {"joy": 0.2, "company": 0.12, "calm": 0.08}, {
		"light": "I hung lights %s. Now one can see from far away that it's \"%s\"." % ["around the middle" if _place is String else "along a roof", _card.name] if _place != null else "I hung something bright over %s, because of \"%s\"." % [Feelings.the(World.name_of(_item)) if not _item.is_empty() else "it", _card.name],
		"sing": "I sang for \"%s\". I don't know the real song. It was mine." % _card.name, "dance": "I danced, because it's \"%s\"." % _card.name,
		"quiet": "They say one should be quiet today. I'm good at that."}.get(_what, "") if counts.get(_what, 0) <= 1 else "")
	if _what == "light" and _place != null:
		f.say("i put up lights! do you like them?|look, lights! that's for %s.|the lights are up! now it looks like %s.".replace("%s", _card.name.to_lower()), "happy", 0.7)
	_m._rest()


func tick(delta: float) -> void:
	if _m.doing != "feast":
		return
	_time += delta
	if _what == "dance":
		_m.cat.pose = Acting.pose(DANCE, _time)
		_m.cat.rotation.y += delta * 1.1 * sin(_time * 0.6)
	elif _what == "sing":
		_m.cat.pose = Vector4(0.0, sin(_time * 2.4) * 0.08, -0.08, 0.0)
	elif _what == "quiet":
		_m.cat.pose = Vector4(0.0, 0.0, 0.0, 0.2)


## The day after, it's all taken down again.
static func take_down(world: World) -> void:
	world.festoons.take_down(Feast.today().get("name", ""))
	for item in world.items:
		if item.has("feast") and Feast.today().get("name", "") != item.feast.because:
			item.erase("feast")
			world.life.changed(item)


func to_data() -> Dictionary:
	return {"kept": kept.duplicate(), "told": _told.duplicate(), "counts": counts.duplicate()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	for pair: Array in [["kept", kept], ["told", _told], ["counts", counts]]:
		if d.get(pair[0]) is Dictionary:
			for key: Variant in d[pair[0]]:
				var v: Variant = d[pair[0]][key]
				if key is String and (v is float or v is int):
					pair[1][key] = int(v)
