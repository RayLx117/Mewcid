class_name Online
extends RefCounted
## What kind of internet user it is. Nobody sits down at a computer only to look something up: one goes on with one's own thing, one
## looks in at the places one always looks in at, one watches something, or one goes nowhere in particular and sees what comes.
##
##   mine     its own thing: what is new there, and what other people ask about it
##   wander   for nothing. It types the beginning of a question and lets other people's questions finish it
##   places   the pages it always goes to
##   watch    films about whatever is on its mind
##   channels what is new from the people whose films it likes, see channels.gd
##
## Which of them, and when, it finds out by itself: it has a second belly for that (gut.gd), which learns what it is like to wander
## at night or to watch films when it's tired. And whatever way it goes, something else can catch its eye. It follows that, and if
## it was good, that's a new interest nobody planned. Then it goes back to what it came for, or it has forgotten what that was.

const WAYS := ["mine", "wander", "places", "watch", "channels"]
const KEPT := 12
const PAUSE := 240.0            # so often it rolls when there is no browser
# Everybody's questions begin like that. How they go on, the internet knows.
const BEGINNINGS := ["why do", "how do", "what if", "why is", "is it true that", "who invented", "why are there", "is there a"]
const OPEN := ["can you", "how to", "what happens when", "things that", "people who"] # behind these a single word makes no sense

var belly: Gut
var times := {}                 # way -> how often
var found: Array[Dictionary] = [] # what it came across: {"name", "for": what it had come for, "at"}
var strayed := 0                # how often something caught its eye, and how often it still knew afterwards what it had come for
var came_back := 0

var channels := Channels.new()
var films := 0.0                # how many it has watched lately. After a few, one has seen enough for a while

var _m: CatMind
var _now := ""
var _next_roll := 90.0


func _init(mind: CatMind) -> void:
	_m = mind
	belly = Gut.new(7 + int(mind.whose == "raccoon"))


## What the belly calls it. It has few places for names, and these don't share one.
static func _as(way: String) -> String:
	return {"mine": "web mine", "wander": "web wander", "places": "web places", "watch": "web films", "channels": "web channels"}[way]


## Why it sits down this time, when there is nothing it has to know. places: how many pages it is fond of.
func why(places: int) -> String:
	var f := _m.feelings
	var tired := maxf(-f.now.energy, 0.0)
	var wishes := {
		_as("mine"): 0.25 + 0.9 * maxf(_m.craze.heat(), _strongest()) if own_thing() != "" else 0.0,
		_as("wander"): 0.55 + 0.35 * f.who.open + 0.5 * f.wants_something_new(),
		_as("places"): 0.16 * mini(places, 4) * (1.0 - 0.3 * f.who.open),
		_as("watch"): (0.3 + 0.35 * tired) * hunger_for_films() if own_thing() != "" else 0.0,
		_as("channels"): channels.hunger() * hunger_for_films(),
	}
	belly.weigh(wishes, f.now, _m.nerves.around())
	var sum := 0.0
	for w: String in wishes:
		sum += maxf(wishes[w], 0.0)
	var r := _m._rng.randf() * sum
	for way: String in WAYS:
		r -= maxf(wishes[_as(way)], 0.0)
		if r <= 0.0:
			return way
	return "wander"


func begins(way: String) -> void:
	_now = way
	times[way] = times.get(way, 0) + 1
	belly.begins(_as(way), _m.feelings.now, _m.nerves.around())


func is_over() -> void:
	if _now != "":
		belly.ends(_m.feelings.now)
	_now = ""


func tick(delta: float) -> void:
	belly.tick(delta)
	films = maxf(films - delta / 420.0, 0.0)
	_next_roll -= delta
	if _next_roll <= 0.0:
		_next_roll = PAUSE
		_rolls_without_a_page()


## No browser runs on this computer? Then it isn't cut off yet: it rolls all the same, and the shape of what comes out is found without
## a page, too. Otherwise it would make the one thing it knows, again and again.
func _rolls_without_a_page() -> void:
	var world := _m._world
	var f := _m.feelings
	if not world.web.on or Web.exists() or f.asleep or world.services.asleep:
		return
	if f.subjects.keys().filter(func(n: String) -> bool: return f.subjects[n].made == 0 and Cards.can_make(n)).size() >= 3: # enough to do
		return
	world.roller.roll(_m.whose, func(one: Dictionary) -> void:
		if one.is_empty() or not Sculptor.could_try(one.name, one.get("is", "")):
			return
		ModelHunt.know(world, one.name, one.get("is", ""), "", func(name: String) -> void:
			if name == "" or f.subjects.has(name):
				return
			f._meet(name, 0.75)
			came_across(name, "")
			f.feel("something came out of the dice", {"interest": 0.2, "joy": 0.08}, "I rolled a number, and it was %s. I didn't know I wanted that." % Feelings.a(name))))


func hunger_for_films() -> float:
	return 1.0 / (1.0 + films * films)


func _strongest() -> float:
	var most := 0.0
	for n: String in _m.feelings.subjects:
		if not _m.feelings.is_resting(n):
			most = maxf(most, _m.feelings.subjects[n].interest)
	return most


## What it is into, one of the first few, so it isn't always the same.
func own_thing() -> String:
	if _m.craze.of() != "" and _m._rng.randf() < 0.35 + 0.6 * _m.craze.heat():
		return _m.craze.of()
	var f := _m.feelings
	var all: Array = f.subjects.keys().filter(func(n: String) -> bool: return f.subjects[n].interest > 0.3 and not f.is_resting(n))
	all.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest > f.subjects[b].interest)
	return all[mini(int(absf(_m._rng.randfn(0.0, 1.3))), all.size() - 1)] if not all.is_empty() else ""


## The beginning of a question. Sometimes with a word in it that stuck from something it read, sometimes with nothing but its own thing.
func begins_a_question(word: String) -> String:
	var all := BEGINNINGS + OPEN if word == "" else BEGINNINGS
	var how: String = all[_m._rng.randi() % all.size()]
	return how + " " + word if word != "" else how


## Why it's this link and not that one nobody can say, itself least of all. But it's always the same kind that gets it.
func taste(words: String) -> float:
	var sum := 0.0
	var many := 0
	for w in words.to_lower().split(" ", false):
		if w.length() > 3 and not YourWords.is_ordinary(w):
			sum += float(absi(hash("%s %s" % [_m.whose, w.trim_suffix("s")])) % 1000) / 1000.0
			many += 1
	return sum / many if many > 0 else 0.0


## Of all the links in front of it, the one that has nothing to do with anything and still won't let its eye go. {} if none does.
func catches_its_eye(can: Array, about: String) -> Dictionary:
	var best := {}
	var most := 0.62
	for t: Dictionary in can:
		var words: String = t.words.strip_edges()
		if t.kind != "link" or words.length() < 4 or words.length() > 60 or words.get_slice_count(" ") > 7 or (about != "" and words.containsn(about)) or _m.feelings.subjects.has(words) \
				or not Surfing._word_in("^[A-Za-z][A-Za-z ,'?!-]+$", words) or Surfing._word_in(Craze.BORING, words):
			continue
		var pull := 0.75 * taste(words) + 0.2 * float(not _m.idea_web.spots.has(words.to_lower())) + _m._rng.randfn(0.0, 0.08)
		if _m.curious.is_struck_by(words, words) != "":
			pull += 0.3
		if pull > most:
			most = pull
			best = t
	return best


## It came for something, and went away with something else.
func came_across(name: String, was_for: String) -> void:
	found = found.filter(func(o: Dictionary) -> bool: return o.name != name)
	found.append({"name": name, "for": was_for, "at": _m.feelings.age})
	found = found.slice(-KEPT)


## What it mostly does there, or "".
func mostly() -> String:
	var best := ""
	for w: String in times:
		if times[w] >= 3 and (best == "" or times[w] > times[best]):
			best = w
	return best


## For whoever reads its app. [[what, words], ...]
func told() -> Array:
	const DOES := {"mine": "looks what's new about its own things", "wander": "goes nowhere in particular", "places": "looks in at its own pages", "watch": "watches films", "channels": "sees what is new on its channels"}
	var out := []
	var all: Array = times.keys().filter(func(w: String) -> bool: return DOES.has(w))
	all.sort_custom(func(a: String, b: String) -> bool: return times[a] > times[b])
	if not all.is_empty():
		out.append(["on the internet it", ", ".join(PackedStringArray(all.map(func(w: String) -> String: return "%s (%d×)" % [DOES[w], times[w]])))])
	for o: Dictionary in found.slice(-3):
		out.append(["found by the way", "%s, %s" % [o.name, "while it was looking for " + o.for if o.for != "" else "while it was looking for nothing"]])
	return out


func to_data() -> Dictionary:
	return {"belly": belly.to_data(), "times": times.duplicate(), "found": found.duplicate(true), "strayed": strayed, "back": came_back, "channels": channels.to_data()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	belly.from_data(d.get("belly"))
	channels.from_data(d.get("channels"))
	var many: Variant = d.get("times")
	for w: String in WAYS:
		if many is Dictionary and NerveNet.is_count(many.get(w)):
			times[w] = clampi(int(many[w]), 0, 1000000)
	for o: Variant in d.get("found") if d.get("found") is Array else []:
		if o is Dictionary and o.get("name") is String and o.get("for") is String and NerveNet.is_count(o.get("at")) and Gate.kind_words(o.name + ". " + o.for) and found.size() < KEPT:
			found.append({"name": o.name.left(60), "for": o.for.left(60), "at": float(o.at)})
	strayed = int(d.strayed) if NerveNet.is_count(d.get("strayed")) else 0
	came_back = int(d.back) if NerveNet.is_count(d.get("back")) else 0
