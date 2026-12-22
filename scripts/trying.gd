class_name Trying
extends RefCounted
## One attempt to bring something from out there into this world. It wonders whether it can be done, finds
## what it takes, does it, and looks at what happens. The ways are in ways.gd, the walking in cat_mind.gd.

const PATIENCE := 45.0           # seconds it waits for an answer from far away

var way := ""
var about := ""
var got := {}
var present := {}                # what you gave it, if that is what this is about
var answered := false
var asked := false
var item := {}
var expect := ""
var seen := 0.0                  # the most it has done while being watched
var waited := 0.0
var others: Array = []           # [way, about] it could also have picked

var _mind: CatMind
var _f: Feelings
var _world: World


## Something worth trying with something it's into, or null.
static func pick(mind: CatMind) -> Trying:
	var f := mind.feelings
	var ways := mind._ways
	var full: bool = mind._world.strain.is_full and mind._made_room <= 0
	var names: Array = f.subjects.keys().filter(func(n: String) -> bool: return f.subjects[n].interest > 0.35)
	names.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest > f.subjects[b].interest)
	names = names.slice(0, 7)
	if f.obsession != "" and not names.has(f.obsession):
		names.append(f.obsession)
	var all := []
	for name: String in names:
		for w in ways.possible(name):
			if full and (Ways.LIST[w].has("makes") or thing_for(mind, name).is_empty()) and w != "pace":
				continue
			var pull: float = ways.pull(w) * (f.subjects[name].interest + 0.15) * (2.5 if name == f.obsession else 1.0) * mind._rng.randf_range(0.5, 1.5)
			all.append([pull, w, name])
	if all.is_empty():
		return null
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var t := Trying.new()
	t._mind = mind
	t._f = f
	t._world = mind._world
	t.way = all[0][1]
	t.about = all[0][2]
	t.others = all.slice(0, 8).map(func(a: Array) -> Array: return [a[1], a[2]])
	return t


## A present from you. What it takes is in it already.
static func with_present(mind: CatMind, given: Dictionary) -> Trying:
	var t := Trying.new()
	t._mind = mind
	t._f = mind.feelings
	t._world = mind._world
	t.way = "present"
	t.present = given
	t.about = given.name
	t.got = given.got
	t.asked = true
	t.answered = true
	return t


## What it can go on: a thing about this, or, for something it has no picture of, anything it likes.
static func thing_for(mind: CatMind, name: String) -> Dictionary:
	var thing := thing_about(mind, name)
	if thing.is_empty() and not Cards.can_make(name):
		for it in mind.mine():
			if it.type == "piece" and not it.has("unfinished") and not it.has("making") and (thing.is_empty() or it.fondness > thing.fondness):
				thing = it
	return thing


## The newest thing it made that is about something, if there is one it finished.
static func thing_about(mind: CatMind, name: String) -> Dictionary:
	var all := mind.mine()
	for i in range(all.size() - 1, -1, -1):
		var it := all[i]
		if it.type == "piece" and not it.has("unfinished") and not it.has("making") and World.name_of(it) == name:
			return it
	return {}


## The small model may have a better idea than instinct. It chooses from what is possible.
func think_it_over() -> void:
	if others.size() < 2 or not _world.brain.is_there():
		return
	var w := PackedStringArray()
	for i in others.size():
		var r: Dictionary = _mind._ways.record.get(others[i][0], {"tried": 0, "worked": 0})
		w.append("%d. %s (tried %d times before, worked %d times)" % [i, Ways.LIST[others[i][0]].what % Feelings.a(others[i][1]), r.tried, r.worked])
	_world.brain.ask(Brain.who(_f, _mind.whose, "You try things out to see if they can be done in your world. Answer only with the form."),
		"You could try one of these now:\n" + "\n".join(w) + "\nWhich one can't you stop thinking about?",
		{"type": "object", "additionalProperties": false, "required": ["n"], "properties": {"n": {"type": "integer", "minimum": 0, "maximum": others.size() - 1}}},
		func(answer: Dictionary) -> void:
			if not asked and answer.get("n") is float and int(answer.n) >= 0 and int(answer.n) < others.size():
				way = others[int(answer.n)][0]
				about = others[int(answer.n)][1])


func is_far() -> bool:
	return Ways.LIST[way].has("far")


## What it types into the search box while it looks for this.
func search_words() -> String:
	return about + {"voice": " sound", "tune": " tune", "shape": " shape", "land": " mountains map", "wire": " today", "guest": " where they live"}.get(way, "")


func question() -> String:
	var a := Feelings.a(about)
	match way:
		"behave":
			var s := Cards.scraps_of(about)
			return "It says %s. Could mine do that?" % (Life.describe(s.life[0]) if s.has("life") else "it needs to be looked after")
		"borrow": return "What if %s did what something else does?" % a
		"wire": return "Could %s feel something that happens far away?" % a
		"guest": return "If I leave a door open for %s, does one come?" % a
		"voice": return "What does %s sound like?" % a
		"tune": return "Is there a tune about %s?" % a
		"shape", "swell": return "What shape is %s really?" % a
		"land": return "What does the ground look like, where %s is?" % a
		"count": return "How much is that really, if I build it?"
		"air": return "Could %s be in the air here, too?" % {"snow": "snow", "rain": "rain", "lights": "those lights"}.get(Cards.scraps_of(about).get("air", {}).get("stuff", ""), "that")
		"stuff":
			var of: String = Cards.scraps_of(about).get("stuff", {}).get("of", "")
			return "What would %s feel like, if it was really %s?" % [a, of] if of != "" else "How heavy is %s really?" % a
		"luck": return "How many times would I have to try, until %s is one of the rare ones?" % a
		"law": return "What would it be like to stand at %s?" % Feelings.the(about)
		"present": return "What could I do with this?"
		"flip": return "How does %s move?" % a
		"become": return "What was %s before it was that?" % a
		"bond": return "Who does %s belong with?" % a
		"hear": return "What would %s sound like, if it was notes?" % a
		"see": return "What does it look like, what %s sounds like?" % a
		"window": return "What does the sky look like at %s, right now?" % Feelings.the(about)
		"paint": return "What if I lived in the colors of %s?" % a
		"moves": return "Can %s learn to move like that?" % a
		"pace": return "How long is %s, if I walk it?" % a
	return "Would %s work here?" % a


func begin() -> void:
	asked = true
	_f.ask(question(), "try:" + about, 0)
	_mind._ways.fetch(way, about, _mind._rng, func(found: Dictionary) -> void:
		got = found
		answered = true)


## It found what it takes. Is there a thing to put it on already?
func needs_new_thing() -> bool:
	return got.has("recipe") or (not way in ["pace", "paint"] and thing_for(_mind, about).is_empty())


## Puts it on, and says what should happen now.
func put_on(thing: Dictionary) -> void:
	item = thing
	expect = _mind._ways.put(way, thing, got)
	thing.tried = way


## Watching. Some things can't be hurried: then it only has to look as if it could work.
func watch(delta: float) -> void:
	waited += delta
	if not _mind.with_pictures: # nothing lives by itself in a check
		_world.life.live_alone(item, delta)
	seen = maxf(seen, _world.life.liveliness(item))


## Returns true if it worked, false if not, null if only time will tell.
func outcome() -> Variant:
	if way in ["voice", "tune", "hear", "law", "stuff", "luck", "shape", "swell", "land", "grid", "flip", "moves", "paint", "window", "air", "count", "present", "see"]:
		return true
	if way == "become":
		return null
	if way == "bond":
		return true if not _world.bonds.other_of(item).is_empty() else null
	if seen > 0.3:
		return true
	var rules: Array = item.get("life", [])
	if not rules.is_empty() and rules[-1].when in ["live", "event", "every", "dark", "light", "windy", "rainy", "loud", "alone"]:
		return null
	return item.has("needs")


func failed(why: String) -> void:
	_mind._ways.judged(way, about, false)
	_mind.quirks.outcome("try", 0.1, Feelings.the(about))
	_f.settle("try:" + about, 0)
	_f.feel("it couldn't be done", {"calm": -0.08, "interest": -0.06}, "%s %s|I wanted to %s. %s" % [question(), why, Ways.LIST[way].what % Feelings.a(about), why])
	var s := _f._meet(about)
	s.interest = maxf(s.interest - 0.12, 0.05)


func finish() -> void:
	var worked: Variant = outcome()
	_f.settle("try:" + about, 0)
	var it := expect.trim_prefix("it ")
	var name := Feelings.The(World.name_of(item))
	if worked == null:
		item.waiting = way
		_mind._ways.done[way + "|" + about] = [false, Time.get_unix_time_from_system()]
		if way == "bond":
			_mind.misses(item)
			return
		if way == "become":
			_f.feel("it let something start over", {"interest": 0.25, "calm": 0.1}, "It's %s again. Later it will be %s. I can't hurry it. I tried." % [Feelings.a(World.name_of(item)), Feelings.a(about)] if World.name_of(item) != about else "I know what %s was before. When it's ready, it can start over." % Feelings.the(about))
			return
		_f.feel("it doesn't know yet if it worked", {"interest": 0.15}, "%s %s now, I think. I have to wait and see." % [name, it])
		return
	_mind._ways.judged(way, about, worked)
	_mind.quirks.outcome("try", 0.9 if worked else 0.15, Feelings.the(about))
	if worked:
		_mind.craze.strike(about, 0.4, "%s really did it" % Feelings.the(about))
	if not worked:
		_f.feel("it didn't work", {"calm": -0.12, "pride": -0.1}, "%s should have moved. It didn't.|Nothing happened with %s." % [name, Feelings.the(World.name_of(item))])
		return
	item.fondness = minf(item.fondness + 0.2, 1.0)
	item.care = 1.0
	_mind.cat.hop = 1.0
	_world.computer.wonder = 0.7
	var note := "It works. %s: %s." % [name, expect]
	match way:
		"borrow": note = "%s does what %s does now: %s." % [name, Feelings.a(got.from), expect]
		"voice": note = "So that's what %s sounds like." % Feelings.a(about)
		"tune": note = "%s knows \"%s\" now. Somebody wrote that down once." % [name, got.tune_name]
		"shape": note = "That is the shape of %s. Somebody out there made it and let everyone have it." % Feelings.the(about) if got.has("shape_by") else "That is the real shape of %s. Somebody measured it." % Feelings.the(about)
		"swell": note = "I made %s round. It was only a picture before." % Feelings.the(about)
		"land": note = "That is the ground where %s is. The bumps are real." % Feelings.the(about)
		"law": note = "Next to %s it's like at %s now: %s. Come and jump." % [Feelings.the(World.name_of(item)), Feelings.the(about), LawField.told(got.law)]
		"stuff": note = "I gave %s its real weight. %s. Small ones fall out when you touch it." % [Feelings.the(World.name_of(item)), Senses._first(expect)]
		"luck": note = "It says: \"%s\" So %s has the same luck now. %s. I tried once. Nothing. I'll try again." % [got.luck.because, Feelings.the(World.name_of(item)), Senses._first(Luck.odds(got.luck))] if int(item.luck.hit) == 0 else "%s is one of the rare ones already. %s. I only touched it." % [name, Senses._first(Luck.odds(got.luck))]
		"count": note = "I built the numbers of %s. %s" % [Feelings.the(about), Chart.told(got.chart)]
		"air": note = "Look up. %s. I read that it's like this with %s." % [Senses._first(expect), Feelings.a(about)]
		"bond": note = "They found each other. %s. I only put it into their heads." % Senses._first(expect.replace("it ", Feelings.the(World.name_of(item)) + " ") if expect.begins_with("it ") else expect)
		"hear": note = "I turned %s into notes. Higher is more. It was in there the whole time." % got.tune_name
		"see": note = "That's what %s sounds like, if you could see it. It begins at the bottom." % Feelings.a(about)
		"window": note = "There's a window to %s now. %s. I put my nose on it." % [Feelings.the(about), Senses._first(expect)]
		"paint": note = "%s. I took them out of a picture. It feels different to stand there." % Senses._first(expect)
		"moves": note = "%s knows how to move now. %s." % [name, Senses._first(expect)]
		"flip": note = "%s moves. I drew it more than once." % Feelings.The(about)
		"present": note = "I made something of what %s gave me. It's called \"%s\"." % [_f.your_name(), about]
		"grid": note = "The little squares live by \"%s\". They don't know I'm watching." % about
	_f.feel("it made something from out there work here", {"pride": 0.28, "joy": 0.22, "interest": 0.12}, note)
	_f.say("it works.|it really does it.|look. look.", "happy", 0.82)
	var s := _f._meet(about)
	s.interest = minf(s.interest + 0.12, 1.0)
