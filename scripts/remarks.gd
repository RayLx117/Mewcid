class_name Remarks
extends RefCounted
## What they say without being asked. Something happens, or nothing does for a while, and one of them has a word for it: about
## what you are doing, what they are doing, what's new here, the hour, the weather, or only what is in its head right now.
## This file finds the moments. What there is to say about them stands in data/remarks.txt.
##
## Not every moment is worth a word. The longer it was quiet, the smaller the thing may be. Whoever is in a talk, asleep, or
## too far away keeps it to itself; they never both say something about the same thing, but now and then one answers the other.

const FILE := "res://data/remarks.txt"
const NEAR := 14.0
const LOOKS_EVERY := 0.4        # seconds
const GAP := 40.0               # quiet it keeps around its words, at least
const KEPT := 40                # how many of your answers it remembers
const YES := "^(?:(?:oh|um+|uh+|hm+|well|haha|lol|i think|i guess)[, ]+)*(?:yes|yeah|yep|yup|ya|yea|sure|of course|definitely|absolutely|totally|ok|okay|always|i do|i did|i have|i am|i would|a lot|kind of|kinda|sort of|a little|a bit|sometimes|probably|maybe|please|often|mhm|every day|so much|very)\\b"
const NO := "^(?:(?:oh|um+|uh+|hm+|well|haha|lol|i think|i guess)[, ]+)*(?:no|nope|nah|not|never|i don't|i do not|i didn't|i haven't|i'm not|i wouldn't|i can't|hardly|nothing|none|nobody|neither)\\b"
const IDK := "^(?:(?:oh|um+|uh+|hm+|well|haha|lol)[, ]+)*(?:i don't know|idk|dunno|i dunno|no idea|not sure|i'm not sure|i have no idea|hard to say|good question|never thought about (?:it|that))\\b"
const YOU := "^(?:(?:and|what about|how about) (?:you|yours|yourself)|you|yours|you first|and you|what's yours|what is yours|do you|have you|are you)\\??$"
## What may stand in a line even if the moment doesn't bring it along, see smalltalk.gd.
const SLOTS := ["fav", "days", "lasta", "you"]

static var _all := {}           # moment -> {"worth", "wait", "tone", "cat": [], "raccoon": [], "then": {"cat": [], "raccoon": []}}
static var _asks := {}          # key -> {"cat": [], "raccoon": [], "yes": {..}, "no": {..}, "any": {..}, "me": {..}, "later": {..}}

var answers := {}               # what you said when it asked: key -> {"says", "day", "told"}
var asking := ""                # the key of the question that is open
var _offers := ""               # what you'd say if you want what it just offered
var likes_quiet := 1.0          # you wanted it quieter, or livelier: how much longer it waits
var ignored := 0                # how often in a row you said nothing to what it said
var said_of := {}               # moment -> when it last said something about it
var knows := {}                 # places you have been into, things you have held, days it has greeted

var _m: CatMind
var _moments: Array[Dictionary] = []
var _next_look := 0.0
var _until_say := -1.0          # it opened its mouth: seconds until the words come
var _word := {}                 # and what they are
var _asked_at := -1e6
var _was := {}                  # how things were when it last looked
var _jumps: Array[float] = []
var _for := {}                  # how long something has been going on: name -> seconds


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


## One clock for both.
func _now() -> float:
	return _m._world.feelings.age


## What the air between them holds: who said something last, and when.
func _air() -> Dictionary:
	return _m._world.air_between


static func _open() -> void:
	if not _all.is_empty():
		return
	var one := {}
	var asks := false
	for line in FileAccess.get_file_as_string(FILE).split("\n"):
		line = line.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("[?"):
			asks = true
			one = {"cat": [], "raccoon": []}
			_asks[line.trim_prefix("[?").trim_suffix("]").strip_edges()] = one
		elif line.begins_with("["):
			asks = false
			var head := line.trim_prefix("[").split("]")
			var more := head[1].split(" ", false)
			one = {"worth": more[0].to_float(), "wait": more[1].to_float(), "tone": more[2] if more.size() > 2 else "plain", "cat": [], "raccoon": [], "then": {"cat": [], "raccoon": []}}
			_all[head[0]] = one
		else:
			var at := line.find("= ")
			var at2 := line.find("~ ")
			var cut := at if at >= 0 and at < 7 else at2
			var whose := "cat" if cut == at else "raccoon"
			var before := line.left(cut).strip_edges()
			var ways := Array(line.substr(cut + 2).split("|"))
			if before == "":
				one[whose].append_array(ways)
			elif before == "+":
				one.then[whose].append_array(ways)
			elif asks:
				if not one.has(before):
					one[before] = {"cat": [], "raccoon": []}
				one[before][whose].append_array(ways)


static func moments() -> Dictionary:
	_open()
	return _all


static func questions() -> Dictionary:
	_open()
	return _asks


## Said since the last evening?
func _told_you(what: String) -> bool:
	return _now() - float(said_of.get(what, -1e6)) < 6.0 * 3600.0


## Whether it came up in what you said lately.
func _you_spoke_of(name: String) -> bool:
	var many := Cards.plural(name).to_lower()
	return _m.talking.lines.slice(-12).any(func(l: Array) -> bool: return l[0] == "you" and (str(l[1]).containsn(name) or str(l[1]).to_lower().contains(many)))


# --- Moments ------------------------------------------------------------------------------------------------

## Something happened. facts: what the words for it need, {"x": "a lamp"}. It stays worth a word for that many seconds.
func saw(what: String, facts := {}, lasts := 5.0) -> void:
	_open()
	if not _all.has(what) or _now() - float(said_of.get(what, -1e6)) < _all[what].wait * (1.0 + 0.3 * mini(ignored, 8)) * maxf(_m.pace, 1.0): # nobody answered: less often
		return
	for m in _moments:
		if m.what == what:
			m.facts = facts
			m.until = _now() + lasts
			return
	_moments.append({"what": what, "facts": facts, "until": _now() + lasts, "worth": _all[what].worth})


func tick(delta: float) -> void:
	if not _was.has("on"):
		_was.on = true
		_f().spoke.connect(func(text: String, _tone: String) -> void:
			var air := _air()
			air.at = _now()
			air.who = _m.whose
			air.text = text)
	if _until_say >= 0.0:
		_until_say -= delta
		if _until_say < 0.0:
			_says(_word)
	_next_look -= delta
	if _next_look > 0.0:
		return
	_next_look = LOOKS_EVERY
	_watch(LOOKS_EVERY)
	if asking != "" and (_now() - _asked_at > 60.0 * maxf(_m.pace, 1.0)):
		asking = ""
	if _asked_at > 0.0 and _now() - _asked_at > 45.0 * maxf(_m.pace, 1.0):
		_asked_at = -1e6
		ignored = mini(ignored + 1, 6)
	_moments = _moments.filter(func(o: Dictionary) -> bool: return o.until > _now())
	if _until_say < 0.0 and may_speak():
		_perhaps()


## Is this a time to say something at all?
func may_speak() -> bool:
	var world := _m._world
	if _m.doing == "sleep" or _f().asleep or world.away or _m.senses.distance > NEAR or world.player == null:
		return false
	if _f().talks > 0.0 or _m.talking.is_busy() or _m.tales.is_on() or _m.games.is_on() or not _m.deeds.open.is_empty() or _m.showing.is_waiting() or _f().you.hurt > 0.7:
		return false
	var o := world.other_of(_m.whose)
	if o != null and (o.feelings.talks > 0.0 or o.talking.is_busy()): # you two are talking. It listens
		return false
	var main := world.get_parent()
	if main:
		if "chat" in main and main.chat and main.chat.is_open() or "panel" in main and main.panel and main.panel.visible or "wheel" in main and main.wheel and main.wheel.is_open():
			return false
	return _now() - float(_air().at) > 3.5


## How long it was quiet decides how small a thing may be. 0 is anything, 1 is nothing.
func bar() -> float:
	var f := _f()
	var gap: float = GAP * (1.25 - 0.5 * f.who.open - 0.35 * clampf(f.you.warmth, -0.5, 1.0)) * likes_quiet * (1.0 + 0.6 * ignored) * maxf(_m.pace, 1.0)
	var quiet: float = _now() - float(_air().at)
	if quiet < gap:
		return lerpf(1.05, 0.62, quiet / gap)
	return maxf(0.62 - 0.5 * (quiet - gap) / (gap * 1.6), 0.12)


func _perhaps() -> void:
	var least := bar()
	var could := _moments.filter(func(o: Dictionary) -> bool: return o.worth >= least)
	if could.is_empty():
		if least > 0.4 or _m._rng.randf() > 0.06 or _m._world.player.seated:
			return
		var small := _of_itself(least)
		if small.is_empty():
			return
		could = [small]
	could.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.worth > b.worth)
	var one: Dictionary = could[0]
	_moments.erase(one)
	var o := _m._world.other_of(_m.whose)
	if o != null and o.remarks._until_say >= 0.0: # the other one was quicker
		return
	if o != null and one.what in ["you jump", "you run", "you still", "you hold", "you enter", "you far", "late", "holiday", "rain", "hot", "cold", "wind"] and _m._rng.randf() < 0.5 and o.remarks.may_speak():
		o.remarks.saw(one.what, one.facts) # it may as well be the other who says it
		return
	var text := line_for(one.what, one.facts)
	if text == "":
		said_of[one.what] = _now() - 0.7 * _all[one.what].wait * maxf(_m.pace, 1.0) if _all.has(one.what) else _now()
		return
	_word = {"what": one.what, "says": text, "tone": _all[one.what].tone if _all.has(one.what) else "plain", "ask": one.get("ask", ""), "facts": one.facts, "idea": one.get("idea", "")}
	_until_say = _m._rng.randf_range(0.3, 0.9)
	_m.looks_at_you = maxf(_m.looks_at_you, 4.0)


## The words for that, or "" if it has none that fit.
func line_for(what: String, facts := {}, then := false) -> String:
	_open()
	var ways: Array = (_all[what].then[_m.whose] if then else _all[what][_m.whose]) if _all.has(what) else []
	return _best_of(ways, facts)


func _best_of(ways: Array, facts: Dictionary) -> String:
	if facts.has("x") and str(facts.x).begins_with("the "): # "my {x}"
		ways = ways.map(func(way: String) -> String: return way.replace("my {x}", "{x}").replace("cat's {x}", "{x}").replace("your {x}", "{x}").replace("his {x}", "{x}"))
	var fit := PackedStringArray()
	for way: String in ways:
		way = fill(way, facts)
		if way != "" and way.length() <= 84 and WithYou.can_be_said(way):
			fit.append(way)
	return _f().pick("|".join(fit)) if not fit.is_empty() else ""


## With everything put in, or "" if something is missing.
func fill(text: String, facts: Dictionary) -> String:
	for key: String in facts:
		text = text.replace("{%s}" % key, str(facts[key]))
	if facts.has("x"):
		var many: bool = facts.many if facts.has("many") else Cards.many(facts.x) or facts.has("about") and facts.x != Cards.plural(facts.x) and facts.x.to_lower() == Cards.plural(facts.about.to_lower()) and facts.x.to_lower() != facts.about.to_lower()
		text = text.replace("{ax}", Cards.a_made(facts.x)).replace("{is}", "are" if many else "is").replace("{it}", "them" if many else "it")
	for i in 3:
		var from := text.find("{")
		if from < 0:
			return text
		var slot := text.substr(from + 1, text.find("}", from) - from - 1)
		if not slot in SLOTS:
			return ""
		if slot == "you":
			var name: String = _m._with_you.heard.called
			if name == "":
				return ""
			text = text.replace("{you}", name)
		else:
			if slot == "fav" and _f().favorite() == "" or slot == "lasta" and _m._world.names_made(1, _m.whose).is_empty():
				return ""
			text = text.replace("{%s}" % slot, _m.smalltalk._now(slot))
	return text


func _says(w: Dictionary) -> void:
	if not may_speak() and w.get("then", false) == false:
		return
	var f := _f()
	var text := _m.talking.speak(w.says, w.tone)
	if text == "":
		return
	f._spoke_at = f.age
	said_of[w.what] = _now()
	var asks: bool = w.says.contains("?")
	_m.talking.now.goes_on(text, str(w.facts.get("about", "")), "talk", "", "own" if asks else "")
	_m.smalltalk.last_kind = "remark"
	if w.idea != "":
		_m.talking.suggests(w.idea)
	_offers = ""
	for row: Array in [["riddle", "tell me a riddle"], ["i spy", "let's play i spy"], ["number", "let's play guess the number"], ["scissors", "rock paper scissors"], ["would you rather", "would you rather"], ["story", "tell me a story"], ["stories", "tell me a story"], ["play something", "let's play a game"]]:
		if w.what in ["wants a game", "wants a story"] and text.contains(row[0]):
			_offers = row[1]
			break
	asking = w.ask
	_asked_at = _now() if asks else -1e6
	if _m.doing in ["rest", "wander", "ponder", "visit"] and _m._around_player(NEAR):
		_m.looks_at_you = 6.0
	var o := _m._world.other_of(_m.whose)
	if o != null:
		o.remarks.said_of[w.what] = maxf(float(o.remarks.said_of.get(w.what, -1e6)), _now() - 0.5 * float(_all.get(w.what, {}).get("wait", 300.0)))
		o.remarks._moments = o.remarks._moments.filter(func(m: Dictionary) -> bool: return m.what != w.what)
		if not w.get("then", false) and w.ask == "":
			o.remarks.chimes_in(w)


## The other one said something, and it has a word to add.
func chimes_in(w: Dictionary) -> void:
	if _until_say >= 0.0 or _m.doing == "sleep" or _m.senses.distance > NEAR or _m._rng.randf() > 0.45 or _f().talks > 0.0:
		return
	var text := line_for(w.what, w.facts, true)
	if text == "":
		return
	_word = {"what": w.what, "says": text, "tone": "happy" if _m._rng.randf() < 0.6 else "plain", "ask": "", "facts": w.facts, "then": true, "idea": ""}
	_until_say = 2.4 + w.says.length() * 0.035 + _m._rng.randf() * 0.8


# --- What it sees ----------------------------------------------------------------------------------------------

func _long(name: String, is_so: bool, delta: float) -> float:
	_for[name] = _for.get(name, 0.0) + delta if is_so else 0.0
	return _for[name]


## True once, when that is something else than before.
func _changed(name: String, now: Variant) -> bool:
	var before: Variant = _was.get(name)
	_was[name] = now
	return before != null and before != now


## "tawny owl" -> "tawny owls"
static func _many(name: String) -> String:
	var low := name.to_lower()
	if Pastime.is_doing(name, ""):
		return low
	if name.contains(" ") and name.get_slice(" ", name.get_slice_count(" ") - 1) != low.get_slice(" ", low.get_slice_count(" ") - 1): # there is only one Eiffel Tower
		return Cards.the(name)
	if Cards.can_make(low) or Kinds.is_a_thing(low) or Kinds.is_a_thing(low.get_slice(" ", low.get_slice_count(" ") - 1)):
		return Cards.plural(low)
	if name == low and Takes.what_is(low) == "" and _match_whole(Cards.plural(low), Cards.fact_of(low)): # "axolotls can grow back a leg": that's how one says it, then
		return Cards.plural(low)
	if low.contains(" ") and Takes.sort_of(low.get_slice(" ", low.get_slice_count(" ") - 1)) in ["animal", "bird", "bug", "reptile", "flower", "tree", "dino", "vehicle", "furniture", "house", "toy", "music maker", "machine", "tool", "weapon"] and Cards._way(low) == "c": # "sea otter"
		return Cards.plural(low)
	if Takes.what_is(low) != "" or Array(low.split(" ")).all(func(w: String) -> bool: return Spelling.is_common(w, 2)):
		return Cards.plural(low) if Takes.in_short(low).contains("kind of animal") or Ways.is_alive(low) or Takes.what_is(low) in ["animal", "creature"] else low
	return name


static func _match_whole(word: String, text: String) -> bool:
	return text != "" and (" " + text.to_lower() + " ").contains(" " + word + " ")


## "sea otters" and "fish" are many, juggling isn't.
static func _are_many(name: String) -> bool:
	var low := name.to_lower()
	return Cards.many(low) or _many(name) != low and _many(name) == Cards.plural(low) or low.ends_with("fish") and _many(name) == low


static func _is_a_tale(name: String) -> bool:
	var low := name.to_lower()
	return low.begins_with("how ") or low.begins_with("why ") or low.begins_with("the ") and low.contains(" and the ")


## "cuckoo clock, the scene" -> "cuckoo clock"
static func _one(item: Dictionary) -> String:
	if _is_a_tale(World.name_of(item)):
		return "picture from our play" if item.get("type", "") == "drawing" else "scene from our play"
	return World.name_of(item).get_slice(",", 0).to_lower()


## "library" -> "the library". A home is just home.
func _house(b: Dictionary) -> String:
	var name := str(b.get("name", "it"))
	if name == "home":
		return "my home" if _m.whose == "cat" else "the cat's home"
	if YourWords._has("^(?:under|all|far|out|away|mostly|so|elsewhere|quiet|try|drawings|moss|roots)\\b", name.to_lower()): # names of places
		return name
	return name if name.begins_with("the ") or name.begins_with("a ") or name == "it" or name.contains("'s ") or name.contains(" of ") else "the " + name


func _watch(delta: float) -> void:
	var world := _m._world
	var you := world.player
	if you == null or _m.doing == "sleep" or world.away:
		return
	var here := _m.senses.distance < NEAR
	var there := CatMind._flat(you.position)
	_watch_you(delta, you, there, here)
	_watch_the_place(there, here)
	_watch_the_day(delta, here)


func _watch_you(delta: float, you: Node3D, there: Vector2, here: bool) -> void:
	var speed: float = 0.0 if not _was.has("there") else there.distance_to(_was.there) / delta
	var turned: float = 0.0 if not _was.has("facing") else absf(angle_difference(_was.facing, you.rotation.y))
	_was.there = there
	_was.facing = you.rotation.y
	if speed > 12.0: # you were put somewhere
		_for.clear()
		return
	var up: float = you.up if "up" in you else 0.0
	if up > 1.0 and not _was.get("in the air", false):
		_jumps.append(_now())
	_was["in the air"] = up > 1.0
	_jumps = _jumps.filter(func(t: float) -> bool: return _now() - t < 7.0)
	if not here:
		return
	if _jumps.size() >= 4:
		_jumps.clear()
		saw("you jump")
	if _long("run", speed > 3.6, delta) > 7.0:
		saw("you run")
	if _long("still", speed < 0.05 and turned < 0.01 and not you.seated, delta) > 50.0:
		_for.still = 0.0
		saw("you still")
	if _long("spin", turned > 0.6, delta) > 3.0:
		saw("you spin")
	var up_there: float = you.pitch if "pitch" in you else 0.0
	if _long("sky", up_there > 0.75 and speed < 1.0, delta) > 6.0:
		saw("you look up")
	if _long("feet", up_there < -1.1 and speed < 0.5, delta) > 7.0:
		saw("you look down")
	if _long("follow", _m._walking and speed > 0.5 and _m.senses.distance < 5.0, delta) > 9.0:
		saw("you follow")
	var body: Variant = you.get("body")
	if body is PlayerBody and _m.senses.distance < 7.0 and _m.senses.sees:
		var what := Looks.stands_out(body.look, _m._rng, _m.whose)
		var key := "look %d" % hash([body.look.parts, body.look.form])
		if what != "" and not said_of.has(key): # each of your looks is new to it once
			var before := said_of.keys().any(func(k: String) -> bool: return k.begins_with("look "))
			said_of[key] = _now()
			saw("you look like me" if what.begins_with(_m.whose + " ") else ("you look new" if before else "you look special"), {"x": what}, 40.0)
	var toward := (_m._here() - there).normalized()
	if _long("stare", _m.senses.distance < 3.5 and speed < 0.2 and -Vector2(you.global_basis.z.x, you.global_basis.z.z).normalized().dot(toward) > 0.97, delta) > 14.0:
		_for.stare = 0.0
		saw("you stare")
	if _long("close", _m.senses.distance < 3.0 and speed < 0.3, delta) > 80.0:
		_for.close = 0.0
		saw("you stay close")
	var main := _m._world.get_parent()
	if main and "carrying" in main and main.carrying:
		var held: Dictionary = main.carrying.held()
		var id := int(held.get("id", -1)) if not held.is_empty() else -1
		var before: int = _was.get("held", -1)
		if _changed("held", id):
			if id >= 0:
				var by := World.maker_of(held)
				_was["held name"] = _one(held)
				saw("you hold mine" if by == _m.whose else ("you hold yours" if by == "you" else "you hold his"), {"x": _one(held), "about": _one(held)})
			elif before >= 0:
				var flies: bool = main.carrying.loose.any(func(l: Dictionary) -> bool: return int(l.item.get("id", -2)) == before)
				saw("you throw" if flies else "you put", {"x": _was.get("held name", "that"), "about": _was.get("held name", "")})
	if main and "hands" in main and main.hands and _changed("hands", main.hands.is_busy()):
		if main.hands.is_busy():
			saw("you make", {}, 20.0)
	if _changed("seated", you.seated):
		saw("you sit" if you.seated else "you get up")


func _watch_the_place(there: Vector2, here: bool) -> void:
	var world := _m._world
	var o := world.other_of(_m.whose)
	var b := world.buildings.around(there)
	if _changed("in", int(b.get("id", -1)) if not b.is_empty() else -1) and not b.is_empty() and here and b.phase == "done":
		var name := _house(b)
		var by := "raccoon"
		var facts := {"b": name, "about": name}
		if not knows.has("in %d" % int(b.id)):
			knows["in %d" % int(b.id)] = true
			saw("you enter mine new" if _m.whose == by else "you enter his new", facts)
		else:
			saw("you enter mine" if _m.whose == by else "you enter his", facts)
	if here and there.length() > 70.0:
		saw("you far")
	var done := world.buildings.done()
	if _changed("built", done.size()) and not done.is_empty() and done.size() > int(_was.get("most built", 0)):
		var name := _house(done[-1])
		if Buildings.plan_of(done[-1]).get("kind", "") in ["street", "path", "way", "road"] or name.contains(" way"):
			saw("way mine" if _m.whose == "raccoon" else "way his", {"b": name, "about": name}, 30.0)
		else:
			saw("built mine" if _m.whose == "raccoon" else "built his", {"b": name, "about": name}, 60.0)
	_was["most built"] = maxi(done.size(), int(_was.get("most built", 0)))
	var site := world.buildings.unfinished()
	if _changed("site", int(site.get("id", -1)) if not site.is_empty() else -1) and not site.is_empty() and not str(site.get("name", "")).contains(" way"):
		saw("begun mine" if _m.whose == "raccoon" else "begun his", {"b": _house(site), "about": _house(site)}, 30.0)
	if _changed("things", world.items.size()) and not world.items.is_empty() and world.items.size() > int(_was.get("most things", 0)):
		var new: Dictionary = world.items[-1]
		if new.has("recipe") and not new.has("unfinished"):
			var by := World.maker_of(new)
			var facts := {"x": _one(new), "about": _one(new), "n": world.items.size()}
			if by == _m.whose and Cards.is_no_thing(facts.x): # "my tango" would be something else
				facts.x += " thing"
			saw("made mine" if by == _m.whose else ("made yours" if by == "you" else "made his"), facts, 40.0)
			if world.items.size() % 50 == 0:
				saw("round number", facts, 60.0)
	_was["most things"] = maxi(world.items.size(), int(_was.get("most things", 0)))
	if o != null and here and _m._here().distance_to(o._here()) < 12.0:
		if _changed("other sleeps", o.doing == "sleep") and o.doing == "sleep":
			saw("other sleeps")
		elif _changed("other reads", o.doing.begins_with("tap")) and o.doing.begins_with("tap"):
			saw("other reads")
	var reads := _m.doing.begins_with("tap")
	if _changed("reads", reads) and not reads and _f().subjects.size() > 0:
		var top: String = _f().subjects.keys()[-1]
		if not _is_a_tale(top) and not _you_spoke_of(top): # you know about it: you brought it up
			saw("read something", _with_a_fact({"x": _many(top), "about": top, "many": _are_many(top)}), 40.0)
	var mad := _m.craze.of()
	if _changed("craze", mad) and mad != "" and not _is_a_tale(mad) and _now() - float(said_of.get("craze " + mad, -1e6)) > 14400.0 * maxf(_m.pace, 1.0): # it comes back to the same things. That's no news
		said_of["craze " + mad] = _now()
		saw("craze new", _with_a_fact({"x": _many(mad), "about": mad, "many": _are_many(mad)}), 120.0)


## One thing it read about that, short enough to say. What it read is different every time, so what it says is, too.
func _with_a_fact(facts: Dictionary) -> Dictionary:
	var could := [Cards.fact_of(facts.about)]
	for i in 4:
		could.append(_m._with_you.heard.line_about(facts.about, i))
	could = could.filter(func(l: String) -> bool: return l.length() in range(12, 62))
	if not could.is_empty():
		var line := Talking.sayable(YourWords.in_its_words(could[_m._rng.randi() % could.size()], facts.about)).trim_suffix(".") + "."
		var many: bool = facts.get("many", facts.x.to_lower() != facts.about.to_lower())
		facts.fact = YourWords.of_many(line) if many else line
		# On its own it has to say what it's about: "tawny owls hunt at night"
		facts.whole = RegEx.create_from_string("^they're ").sub(RegEx.create_from_string("^their ").sub(RegEx.create_from_string("^they ").sub(facts.fact, facts.x + " "), facts.x + "' " if facts.x.ends_with("s") else "their "), facts.x + " are ") if many else RegEx.create_from_string("^it ").sub(RegEx.create_from_string("^it's ").sub(line, facts.x + " is "), facts.x + " ")
		if not many:
			var one := str(facts.x) if Cards._way(facts.x.to_lower()) != "c" else Cards.a(facts.x)
			facts.whole = RegEx.create_from_string("^it(?='s\\b| )").sub(facts.whole, one)
	return facts


func _watch_the_day(delta: float, here: bool) -> void:
	if not here:
		return
	var hour := Days.hour()
	var day := Days.day_number()
	var date := Days.date()
	_was.here_for = float(_was.get("here_for", 0.0)) + delta
	if not knows.has("day") or int(knows.day) != day:
		if _was.here_for > 3.0:
			var first := not knows.has("day")
			knows.day = day
			var feast := holiday(date)
			if feast != "":
				saw(feast, {}, 120.0)
			elif not first:
				saw("morning" if hour >= 4.5 and hour < 11.5 else ("noon" if hour < 17.0 and hour >= 11.5 else "evening"), {}, 60.0)
	if hour >= 0.0 and hour < 4.0 and _was.here_for > 240.0 and not _m._world.minds().any(func(m: CatMind) -> bool: return m.remarks._told_you("late")): # once a night is enough
		saw("late")
	for h: int in [2, 4, 6]:
		if _was.here_for > h * 3600.0 * maxf(_m.pace, 1.0) and int(_was.get("told hours", 0)) < h:
			_was["told hours"] = h
			saw("long here", {"n": h}, 60.0)
	var now := _f().now
	if now.energy < 0.18:
		saw("tired")
	if now.company < -0.35:
		saw("lonely")
	if now.joy > 0.62:
		saw("very happy")
	if now.joy < -0.45 and _f().you.hurt < 0.4:
		saw("sad")
	if now.pride > 0.6 and not _m.mine().is_empty():
		saw("proud")
	var live := _m._world.live
	for row: Array in [["rain", 0.4, 99.0, "rain"], ["wind", 32.0, 999.0, "wind"], ["heat", 27.0, 99.0, "hot"], ["heat", -99.0, 1.0, "cold"]]:
		var v := live.value(row[0])
		if is_finite(v) and v >= row[1] and v <= row[2]:
			saw(row[3], {"n": int(v)})


## What day it is, if it is one of those: the moment for it, or "".
static func holiday(d: Dictionary) -> String:
	match [int(d.month), int(d.day)]:
		[12, 24]: return "christmas eve"
		[12, 25]: return "christmas"
		[12, 26]: return "after christmas"
		[12, 31]: return "last of the year"
		[1, 1]: return "new year"
		[2, 14]: return "valentine"
		[4, 1]: return "april first"
		[10, 31]: return "halloween"
	if int(d.month) == 12 and int(d.day) > 17 and int(d.day) < 24:
		return "soon christmas"
	match int(d.get("weekday", -1)):
		1: return "monday"
		5: return "friday"
		6: return "saturday"
		0: return "sunday"
	return ""


# --- Nothing happens ---------------------------------------------------------------------------------------------------

## Something small, only because it was quiet: what goes through its head, a thing that stands here, a question.
func _of_itself(least: float) -> Dictionary:
	var f := _f()
	var world := _m._world
	var may: Array[Dictionary] = []
	var add := func(what: String, much: float, facts := {}, more := {}) -> void:
		if much > 0.0 and _all.has(what) and _now() - float(said_of.get(what, -1e6)) > _all[what].wait * maxf(_m.pace, 1.0):
			may.append({"what": what, "much": much, "facts": facts, "worth": _all[what].worth}.merged(more))
	add.call("quiet", 3.0)
	add.call("about itself", 1.6)
	add.call("about you", 1.2 if f.you.warmth > 0.1 else 0.3)
	add.call("joke", 0.8 if _m.whose == "cat" else 1.6)
	add.call("wants a game", 0.7 + 0.8 * maxf(-f.now.interest, 0.0))
	add.call("wants a story", 0.4)
	add.call("about the other", 1.4 if world.other_of(_m.whose) != null else 0.0)
	var top := f.favorite()
	if top != "" and not _is_a_tale(top):
		add.call("favorite", 1.3, {"x": _many(top), "about": top, "many": _are_many(top)})
	var mad := _m.craze.of()
	if mad != "" and not _is_a_tale(mad):
		add.call("craze", 1.8, {"x": _many(mad), "about": mad, "many": _are_many(mad)})
	var near := world.items.filter(func(i: Dictionary) -> bool: return i.has("recipe") and not i.has("unfinished") and not i.has("map") and World.spot_of(i).distance_to(_m._here()) < 11.0)
	if not near.is_empty():
		var item: Dictionary = near[_m._rng.randi() % near.size()]
		var by := World.maker_of(item)
		var name := _one(item)
		add.call("thing mine" if by == _m.whose else ("thing yours" if by == "you" else "thing his"), 2.4, {"x": name, "about": name})
	var known: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.fact_of(n) != "" and not said_of.has("fact " + n) and not _is_a_tale(n))
	if not known.is_empty():
		var n: String = known[_m._rng.randi() % known.size()]
		var fact := Talking.sayable(YourWords.in_its_words(Cards.fact_of(n), n))
		if fact.length() < 52:
			add.call("fact", 1.2, {"x": _many(n), "fact": YourWords.of_many(fact) if _are_many(n) else fact, "about": n, "many": _are_many(n)})
	var could := f.subjects.keys().filter(func(n: String) -> bool: return Cards.can_make(n) and Kinds.is_a_thing(n) and world.names_made(400, _m.whose).find(n) < 0)
	if not could.is_empty():
		var n: String = could[_m._rng.randi() % could.size()]
		add.call("offers", 1.3, {"x": n, "a": Cards.a(n), "about": n}, {"idea": Cards.a(n)})
	add.call("offers anything", 0.8, {}, {"idea": "?"})
	var hour := Days.hour()
	add.call("night" if hour >= 21.5 or hour < 4.5 else ("early" if hour < 9.0 else ("afternoon" if hour > 13.0 and hour < 17.5 else "")), 0.8)
	var old := _an_answer()
	if old != "":
		add.call("remembers", 1.6, {}, {"old": old})
	var ask := _a_question()
	if ask != "" and ignored < 4:
		add.call("asks", 2.2 + 1.2 * f.you.curiosity, {}, {"ask": ask})
	if not _m.telling.to_ask().is_empty():
		add.call("follows up", 4.0)
	may = may.filter(func(o: Dictionary) -> bool: return o.worth >= least)
	if may.is_empty():
		return {}
	var sum := 0.0
	for o in may:
		sum += o.much
	var at := _m._rng.randf() * sum
	var one := may[-1]
	for o in may:
		at -= o.much
		if at <= 0.0:
			one = o
			break
	return _its_own_way(one)


## Some small talk has its words from somewhere else.
func _its_own_way(one: Dictionary) -> Dictionary:
	var text := ""
	match one.what:
		"asks": text = _best_of(_asks[one.ask][_m.whose], {})
		"remembers":
			var a: Dictionary = answers[one.old]
			a.told = Days.day_number()
			text = _best_of(_asks[one.old].later[_m.whose], {"a": a.says})
		"follows up": text = _m.telling.asks_about(_m.telling.to_ask())
	if one.what in ["asks", "remembers", "follows up"]:
		if text == "":
			return {}
		if one.what == "asks":
			said_of["? " + str(one.ask)] = _now()
		_word = {"what": one.what, "says": text, "tone": "idea", "ask": one.get("ask", ""), "facts": {}, "idea": ""}
		_until_say = 0.5
		_m.looks_at_you = 5.0
		return {}
	if one.what == "fact":
		said_of["fact " + str(one.facts.about)] = _now()
	return one


## Something it doesn't know about you yet.
func _a_question() -> String:
	var could := _asks.keys().filter(func(k: String) -> bool: return not answers.has(k) and _now() - float(said_of.get("? " + k, -1e6)) > 7200.0 and not _asks[k][_m.whose].is_empty())
	return could[_m._rng.randi() % could.size()] if not could.is_empty() else ""


## Something you told it a while ago.
func _an_answer() -> String:
	var today := Days.day_number()
	var could := answers.keys().filter(func(k: String) -> bool: return _asks.has(k) and _asks[k].has("later") and (int(answers[k].day) < today or _now() - float(answers[k].get("at", 0.0)) > 1500.0) and int(answers[k].get("told", 0)) != today and answers[k].says != "")
	return could[_m._rng.randi() % could.size()] if not could.is_empty() else ""


# --- You answer --------------------------------------------------------------------------------------------------------

## You said something. "?" if that was the answer to what it had asked, and it has a word for it. Or what you mean by it,
## said in full: "yes" to "rock, paper, scissors?".
func hears(said: String) -> String:
	if _asked_at > 0.0:
		_asked_at = -1e6
		ignored = 0
	if _offers != "":
		var what := _offers
		_offers = ""
		if _m.talking.now.is_open() and (Talking.agrees(said) == 1 or YourWords._has("^(?:(?:oh|um+|hm+|ok|okay|yes|yeah|yep|sure|please|cool|fine|alright|go|let's|do|it|of|course|go ahead|why|not|tell|me|i'd love to|i would love to|you're on|bring it on)[,. !]*)+$", said.to_lower())):
			return what
	return "?" if _answers(said) else ""


func _answers(said: String) -> bool:
	if asking == "" or not _asks.has(asking) or not _m.talking.now.is_open():
		return false
	var q: Dictionary = _asks[asking]
	var bare := said.to_lower().replace("’", "'").rstrip("?!., ")
	if YourWords._has(YOU, bare):
		var own := _best_of(q.get("me", {}).get(_m.whose, []), {})
		if own == "":
			return false
		_m.talking.answers_with(own, "happy", "own")
		return true
	var key := asking
	asking = ""
	if said.ends_with("?") or YourWords._has("^(?:do|does|did|are|is|can|could|would|will|have|has|what|why|how|where|when|who|which|let's|lets|tell me|show me|come|make me|build me|look at)\\b(?! one\\b)", bare) or bare.split(" ", false).size() > 16 or not _m.talking.orders_in(said).is_empty() or YourWords.is_private(said):
		return false
	var how: String = "idk" if YourWords._has(IDK, bare) else ("yes" if YourWords._has(YES, bare) else ("no" if YourWords._has(NO, bare) else {1: "yes", -1: "no", 0: "any"}[Talking.agrees(bare)]))
	var a := short_of(bare)
	if how == "any" and (not q.has("any") or a == ""):
		return false
	if how == "any" and (YourWords._has("^(?:i'?m|i am|i feel)(?: so| really| very| a bit| kind of| pretty)* (?:%s)\\b" % PlainTalk.LOW, bare) and not key in ["scared", "small you"] or _m.smalltalk.hears(said, {}).get("score", 0.0) >= 0.97 and bare.split(" ", false).size() > 1 or YourWords._has("^(?:hi|hello|hey|thanks?|sorry|bye|why|what|come|stop|wow|ok|okay|cool|nice)\\b", bare)):
		return false # that's about something else
	var bare_word: bool = how in ["yes", "no"] and YourWords._has("^(?:(?:yes|yeah|yep|yup|ya|no|nope|nah|sure|of course|not really|kind of|oh|um+|hm+|well|i do|i don't|i am|i'm not|a bit|a little|haha|lol)[,. !]*)+$", bare) != null
	if how in ["yes", "no"] and not q.has(how):
		how = "any" if q.has("any") and a != "" and not bare_word else how
	var ways: Array = q.get(how, _all.get({"idk": "no answer", "yes": "only yes", "no": "only no"}.get(how, ""), {})).get(_m.whose, [])
	var text := _best_of(ways, {"a": a})
	if text == "":
		return false
	if how == "yes" and not q.has("yes"):
		asking = key   # it still wants to know
	elif how != "idk" and (how == "any" or q.has(how)):
		answers[key] = {"says": a if how == "any" else how, "day": Days.day_number(), "at": _now(), "told": 0}
		if answers.size() > KEPT:
			answers.erase(answers.keys()[0])
		if how == "any" and key in ["color today", "season"]:
			_m._with_you.has_favorite("color" if key == "color today" else "season", a)
	_f().feel("you answered it", {"company": 0.12, "joy": 0.05, "you.warmth": 0.015, "you.curiosity": 0.03}, "")
	_m.telling.mind_the_words(said)
	_m.talking.answers_with(text, "happy" if how != "no" else "idea", "own" if text.contains("?") else "")
	return true


## "Um, probably winter, I love snow" -> "winter".
static func short_of(said: String) -> String:
	var it := RegEx.create_from_string("^(?:(?:oh|um+|uh+|hm+|well|so|like|ooh|haha|lol|probably|maybe|definitely|honestly|easy|either|yes|yeah|no|ok|the one with|i think|i guess|i'd say|i would say|i'd go with|i would go with|i'd pick|i'd choose|i'd be|i'd have|i'd want|i'd like|i'd|i'm|i am|i like|i love|i prefer|i really like|i mostly|i mostly listen to|i listen to|i was into|i liked|i loved|i'm good at|i am good at|good at|i'm scared of|i am scared of|scared of|afraid of|i work as|i work in|i work at|i work with|i'd build|i'd live in|i'd go to|i'd go|i'd do|i would|i play|i have|i had|i'd rather|i used to|i want|i wish|it's|its|it is|it was|that would be|it would be|it has to be|gotta be|has to be|must be|would be|my (?:favou?rite|best) (?:[a-z]+ )?(?:is|would be)|mine is|mine's|just|really|always|mostly|some|to|for me)[, ]+)+").sub(said, "")
	it = RegEx.create_from_string("(?:[,.;!?].*| (?:because|cause|cuz|since|but|so|and i|and it|i think|i guess|probably|for sure|lol|haha|though|tho|too|of course|definitely|by far)\\b.*)$").sub(it, "").strip_edges()
	if YourWords._has("^(?:i|we|me)\\b", it) or YourWords._has(" (?:i|my|me|mine)\\b", it):
		it = Smalltalk.said_back(it)
	it = RegEx.create_from_string(" (?:a lot|very much|so much|the most|all the time)$").sub(it, "")
	it = RegEx.create_from_string("\\bmy\\b").sub(it, "your", true)
	var out := Talking.sayable(it)
	return out if out.length() <= 34 and out.length() > 1 and not YourWords.is_rude(out) else ""


## "Be quiet" "you can talk more".
func quieter(much: bool) -> void:
	likes_quiet = clampf(likes_quiet * (2.5 if much else 0.55), 0.5, 8.0)
	_moments.clear()
	_until_say = -1.0


func to_data() -> Dictionary:
	return {"answers": answers.duplicate(true), "quiet": likes_quiet, "knows": knows.duplicate()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("quiet") is float and is_finite(d.quiet):
		likes_quiet = clampf(d.quiet, 0.5, 8.0)
	if d.get("knows") is Dictionary:
		for key: Variant in d.knows:
			if key is String and (d.knows[key] is bool or d.knows[key] is float) and knows.size() < 400:
				knows[key] = d.knows[key]
	if d.get("answers") is Dictionary:
		for key: Variant in d.answers:
			var a: Variant = d.answers[key]
			if key is String and questions().has(key) and a is Dictionary and a.get("says") is String and WithYou.can_be_said(a.says) and a.says.length() <= 30 and a.get("day") is float:
				answers[key] = {"says": a.says, "day": int(a.day), "at": -1e6, "told": 0}
