class_name Balance
extends RefCounted
## A life has more than one side. Whoever only builds and reads for days notices that something is missing, without
## knowing what. Then the missing side pulls harder. And if what's missing is something to do, it doesn't wait until it stumbles over it: it
## goes and finds out what people do all day, picks one of those things, and if that can't be done here, it asks for it (creator.gd).
##
## Nothing here says what there is to do. The questions are made of what is around it right now: the weather out there, the
## day, who is with it, what it has built. The answers come from the internet.

## What belongs to which side. All that isn't in here doesn't count: sleeping, or tidying up.
const SIDES := {
	"make": ["piece", "drawing", "furniture", "build", "pedestal", "model", "present", "bring", "gift", "floor", "finish", "extend", "runner"],
	"look": ["browse", "study"],
	"do": ["play", "try", "skill", "want", "act", "game", "pastime", "feast", "host", "against", "fetch"],
	"together": ["visit", "ask", "beside", "see", "tell", "read_along", "look_on", "look_in", "meet", "peek", "swipe", "help", "along"],
	"be": ["wander", "revisit", "stroll", "upstairs", "comfort", "water", "tally", "leave"],
}
## About how much of its time each would like to have. Who it is moves that a bit.
const SHOULD := {"make": 0.4, "look": 0.2, "do": 0.2, "together": 0.1, "be": 0.1}
const FADES := 5400.0           # seconds until a day like that weighs half
const ENOUGH := 1200.0          # before that there is nothing to say about its days
const APART := 2100.0           # between two times it goes to look for something to do
const WAITS := 5                # things it found and hasn't tried or asked for
## Drawers out there with things people do, see roller.gd. Only where to put the paw in.
const DRAWERS := ["Hobbies", "Outdoor recreation", "Children's games", "Party games", "Lawn games", "Ball games", "Circus skills", "Individual sports", "Winter sports", "Social dance", "Games of physical skill", "Festivals", "Parades", "Toys"]
const NOT_THAT := "(?i)\\b(?:shopping|dating|working|parenting|marketing|training|banking|trading|streaming|gaming|programming|coding|volunteering|fasting|tanning|sunbathing|massag\\w*|camping world|bookings?|pricing|parking|advertising|meetings?|settings?|warnings?|during|morning|evening|nothing|anything|something|everything|including|according|following|building|trending|loading|being|having|king|ring|spring|string|thing|wing|interesting|amazing|exciting|relaxing|charming|boring|surprising|confusing|stunning|outstanding|people|we|they|you|i|my|your|our|is|are|was|not|no)\\b"

var lived := {}                 # side -> seconds, the older the less
var ideas: Array[Dictionary] = [] # what people do, found and not done yet: {"doing", "on", "how", "from"}
var looks_for := ""             # what it is looking for out there right now
var found := 0

var _m: CatMind
var _side := ""
var _names: Array = []          # things people do that came out of a drawer
var _asked_at := -1e6


func _init(mind: CatMind) -> void:
	_m = mind


# --- Its days ------------------------------------------------------------------------------------

func began(what: String) -> void:
	_side = side_of(what)


static func side_of(what: String) -> String:
	for side: String in SIDES:
		if what in SIDES[side]:
			return side
	return ""


func tick(delta: float) -> void:
	if _side == "" or _m.doing in ["rest", "sleep", "bed_go"]:
		return
	var keep := pow(0.5, delta / FADES)
	for side: String in SIDES:
		lived[side] = lived.get(side, 0.0) * keep
	lived[_side] += delta


func all_of_it() -> float:
	var sum := 0.0
	for side: String in lived:
		sum += lived[side]
	return sum


func share(side: String) -> float:
	return lived.get(side, 0.0) / maxf(all_of_it(), 1.0)


func should(side: String) -> float:
	var who := _m.feelings.who
	var out: float = SHOULD[side]
	match side:
		"make": out *= 1.3 if _m.whose == "raccoon" else 1.0 # it's his trade
		"do": out *= 1.0 + 0.3 * who.playful
		"look": out *= 1.0 + 0.25 * who.open
		"together": out *= 1.0 + 0.3 * who.kind
		"be": out *= 1.0 + 0.2 * who.patient
	return out


## How much a side of its life has been missing, 0 to 1. Below zero there was too much of it.
func lacks(side: String) -> float:
	if side == "" or all_of_it() < ENOUGH:
		return 0.0
	var s := should(side)
	return clampf((s - share(side)) / s, -1.0, 1.0)


## What was missing pulls more, and what there was too much of pulls less. It never takes anything away altogether.
func weigh(wishes: Dictionary) -> void:
	for what: String in wishes:
		var l := lacks(side_of(what))
		wishes[what] *= 1.0 + 1.5 * l if l > 0.0 else 1.0 + 0.5 * l


# --- Looking for something else ---------------------------------------------------------------------

## Is it time to find out what else there is? Returns what it goes to look up, or "".
func goes_looking() -> String:
	if ideas.size() >= WAITS or _m._world.away or lacks("do") < 0.4 or _m.feelings.age - _asked_at < APART * (1.2 - 0.4 * _m.feelings.who.open):
		return ""
	_asked_at = _m.feelings.age
	if _names.is_empty():
		_m._world.roller.a_few_of(DRAWERS, 9, func(names: Array) -> void: _names.append_array(names))
	var said := what_it_was()
	if not _names.is_empty() and _m._rng.randf() < 0.55:
		looks_for = _names.pop_front()
		_m.feelings.write("%s There is a whole drawer out there with things people do. I took one out: \"%s\". What does one do there?" % [said, looks_for])
	else:
		looks_for = question()
		_m.feelings.write("%s So I'm going to ask the tower: \"%s\"." % [said, looks_for])
	_m.feelings.say("what do other people do for fun?|i'm bored. i want to try something new.|i want to do something else now.|what should we do now?", "idea", 0.95)
	return looks_for


func what_it_was() -> String:
	var most := ""
	for side: String in lived:
		if most == "" or lived[side] > lived[most]:
			most = side
	return {"make": "All I did was make things. They stand there and look at me.", "look": "I read and read. My paws fell asleep.", "together": "We sat together for a long time. We could do something, too.",
		"be": "I walked around. Then I walked around again."}.get(most, "I want to do something I never did.")


## Nobody wrote these down with an answer in mind. They only say what is around it.
func question() -> String:
	var rng := _m._rng
	var could := ["activities people do for fun", "things to do outside", "what do people do together", "unusual things people do for fun", "fun things that happen in a town"]
	var date := Time.get_datetime_dict_from_system()
	could.append("things to do on a %s %s" % [["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"][date.weekday], "night" if date.hour >= 20 or date.hour < 5 else ("morning" if date.hour < 12 else "afternoon")])
	could.append("what do people do for fun in %s" % ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"][date.month - 1])
	var live := _m._world.live
	for how: String in ["wind", "rain"]:
		if live.level(how) > 0.45:
			could.append_array(["things to do in the %s" % how, "games for %s days" % ("windy" if how == "wind" else "rainy")])
	if _m._world.other_of(_m.whose):
		could.append("games for two outside")
	var into := _m.feelings.obsession
	if into != "" and Gate.kind_words(into):
		could.append_array(["things to do with %s" % Cards.plural(into)])
	var mine := _m.mine().filter(func(i: Dictionary) -> bool: return i.type == "piece")
	if not mine.is_empty():
		could.append("what can you do with %s" % Feelings.a(World.name_of(mine[rng.randi() % mine.size()])))
	return could[rng.randi() % could.size()]


## It read something while it was looking. Is this about one thing people do, or does it name some?
func read(title: String, said: String, links: Array) -> void:
	if looks_for == "":
		return
	var one := title.to_lower().get_slice(" (", 0).strip_edges()
	var wants := Wants.in_text(title, said).filter(func(w: Dictionary) -> bool: return is_new(w.doing))
	if wants.is_empty() and things_in(said, links).filter(is_new).is_empty(): # it isn't about the thing in the title, but somebody does something in it
		for u: Dictionary in Reading.of(title, said):
			if u.sure >= 0.6 and is_new(u.doing) and Wants.is_a_doing(u.doing, u.on):
				_it_is({"doing": u.doing, "on": u.on, "how": u.told.slice(0, Wants.HOW), "from": Gate.cut(Gate.plain(title), 60), "steps": u.how, "like": u.why, "where": u.where})
				return
	if wants.is_empty() and is_one(one) and is_new(one):
		var how: Array = Array(Life.sentences(Gate.opening(title, said))).filter(func(s: String) -> bool: return s.length() in range(20, 300) and Gate.kind_words(s)).slice(0, Wants.HOW).map(Wants._told)
		if not how.is_empty():
			wants = [{"doing": one, "on": "", "how": how, "from": Gate.cut(Gate.plain(title), 60)}]
	if not wants.is_empty() and (looks_for == title or _is_about(one, looks_for) or is_one(one) or wants[0].doing == one):
		_it_is(wants[0])
		return
	# A list, or somebody who tells of a few. It takes one of those with it, and looks that up next.
	var named := things_in(said, links).filter(is_new)
	if not named.is_empty() and _names.size() < 8:
		for i in mini(named.size(), 3):
			var pick: String = named.pop_at(_m._rng.randi() % named.size())
			if not _names.has(pick):
				_names.push_front(pick)


static func _is_about(one: String, what: String) -> bool:
	return one.length() > 3 and (what.to_lower().contains(one) or one.contains(what.to_lower()))


func _it_is(w: Dictionary) -> void:
	ideas.append(w)
	looks_for = ""
	found += 1
	var f := _m.feelings
	f._meet(w.doing).interest = maxf(f._meet(w.doing).interest, 0.75)
	f.feel("it found something to do", {"interest": 0.25, "joy": 0.12}, "So that's what they do: %s. \"%s\" I want to know how that feels." % [w.doing, w.how[0] if not w.how.is_empty() else "They just do it."])
	f.say("i want to try %s!|%s sounds fun! i want to do that." % [w.doing, w.doing], "idea", 0.85)


## The surfing is over. If it only found names, the next time begins with one of them, and soon.
func came_back() -> void:
	if looks_for != "" and not _names.is_empty():
		_asked_at = _m.feelings.age - APART * 0.8
	looks_for = ""


## "Kite flying", "stone skipping": words for doing something.
static func is_one(what: String) -> bool:
	what = what.to_lower().strip_edges()
	var words := what.split(" ", false)
	if words.size() < 1 or words.size() > 3 or what.length() < 5 or what.length() > 30 or Abilities.sayable(what) != what:
		return false
	var last := words[-1]
	if words.has("and") and not words[0].ends_with("ing"): # "terms and shipping"
		return false
	return last.ends_with("ing") and Reader._match("[aeiouy]", last.trim_suffix("ing")) and not Reader._match(NOT_THAT, what) and not Reader._match(Wants.EMPTY, last) \
		and not Roller.has_own_name(what) and Gate.kind_words(what)


func is_new(doing: String) -> bool:
	return not doing in Wants.CAN and not ideas.any(func(w: Dictionary) -> bool: return w.doing == doing) and _m._world.abilities.find(doing) == "" \
		and not _m._world.creator.asks.any(func(a: Dictionary) -> bool: return a.doing == doing)


## Things people do that a page names: its links and headings first, then what stands in a row.
static func things_in(said: String, links: Array) -> Array:
	var out := []
	var take := func(words: String) -> void:
		words = words.to_lower().strip_edges().trim_suffix(".")
		words = RegEx.create_from_string("^(?:.* (?:love|like|enjoy|prefer|try|go|are|is|include|as) )?(?:\\d+[.)]? |go |try |and |or |the )*").sub(words, "")
		if is_one(words) and not out.has(words):
			out.append(words)
	for l: String in links:
		take.call(l)
	for line in said.split("\n"):
		if line.length() < 60:
			take.call(line)
		if line.count(",") >= 2 and line.length() < 600:
			for part in line.split(","):
				take.call(part)
	return out


# --- Doing it -----------------------------------------------------------------------------------

## What it would like to do next, for wanting.gd.
func next() -> Dictionary:
	ideas.assign(ideas.filter(func(w: Dictionary) -> bool: return not _m._world.creator.asks.any(func(a: Dictionary) -> bool: return a.doing == w.doing)))
	return ideas[0] if not ideas.is_empty() else {}


func to_data() -> Dictionary:
	return {"lived": lived.duplicate(), "ideas": ideas.duplicate(true), "names": _names.duplicate(), "found": found}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	for side: String in SIDES:
		var v: Variant = d.lived.get(side) if d.get("lived") is Dictionary else null
		if v is float and is_finite(v) and v >= 0.0:
			lived[side] = minf(v, 1e6)
	if d.get("ideas") is Array:
		ideas.assign(d.ideas.filter(Wants.is_sound).slice(0, WAITS))
	for n: Variant in d.names if d.get("names") is Array else []:
		if n is String and n.length() < 60 and Gate.kind_words(n):
			_names.append(n)
	found = int(d.found) if d.get("found") is float and is_finite(d.found) else 0
