class_name Deeds
extends RefCounted
## What one of them can do because of something you said. The words can be anything; what may come of them is a list that is
## made anew every time from what there is: its plans and yours, what stands around, what it has learned.
##
## Whoever understands you (the words it knows, the small model or a bigger one, see talking.gd) names a deed from it,
## what it is about and how. weigh() finds what is meant and whether it can be done, before anything is promised; do()
## remembers it, and it happens as soon as its paws are free.

const ALL := {
	"nothing": "only talk",
	"come": "go to them",
	"follow": "walk along with them for a while",
	"stay": "stop walking after them, wait here",
	"leave": "go away from them",
	"play": "start a game with them",
	"sleep": "go to bed",
	"look": "come and look at what they hold or want to show you",
	"make": "sculpt it from blocks (about: the thing, how: color, size)",
	"draw": "paint it (about: the thing)",
	"act": "pretend to be it (about: the thing)",
	"build": "a building, room or garden (about: what for and which kind, how: the way it should be)",
	"look up": "find out about it on the computer (about)",
	"change": "do one of the plans or things differently (about: which one, how: what should be different)",
	"cancel": "drop one of the plans (about: which one)",
	"first": "do one of the plans before everything else (about: which one)",
	"apart": "take something apart (about: which one)",
	"bring": "carry a thing to them (about: the thing)",
	"lead": "walk ahead and show them a thing or a building (about: which one)",
	"try": "do one of the things you have learned (about: which one)",
	"wish": "ask the creator up there for something nobody can do here yet (about: doing what)",
	"tell": "pass it on to the other one (about: what they should do)",
	"remember": "keep something they told you (about: what)",
}
## What it may do on its own if you only talk about something. Everything else has to be asked for.
const FREELY := ["make", "draw", "act", "look up", "come", "look", "lead", "bring", "try", "play", "remember"]
const GOING := ["lead_go", "follow_go", "show_go"]
const STATES := ["lead", "follow", "show"]
const NEEDS_PAWS := ["come", "follow", "leave", "play", "sleep", "look", "bring", "lead", "try", "apart"]
const WAITS := 90.0             # seconds something can wait until its paws are free
const FOLLOWS := 150.0
const SURE_FOR := 70.0          # seconds a question of its own stays open
const NOT_NAMES := ["color", "colour", "colors", "size", "shape", "plan", "plans", "order", "project", "idea", "stuff", "bit", "instead", "first", "different", "differently", "change", "told", "said", "asked", "building", "built", "drawing", "wanted", "actually", "hey", "well", "also", "should", "important", "new", "old", "big", "small", "sculpture", "picture"]
const IT := "\\b(?:it|this|that|them|those|one)\\b"
const ONE := "(?:it|that|this|them|(?:the|your|my|that|this) [a-z' -]{2,28}?)"
const POLITE := "^(?:(?:hey|hi|oh|ok|okay|so|and|now|then|well|um|uh|cat|kitty|raccoon|please|can you|could you|would you|will you|i want you to|i need you to|i'?d like you to|you should|you can|let'?s|just|maybe|actually|also)[, ]+)*"

static var _alter := ""

var following := 0.0
var latest := {}                # what you two agreed on last: {"about", "what"}
var open := {}                  # it asked you whether, which or how: {"what", "about", "how", "many", "needs", "until"}
var done_for_you := 0

var _m: CatMind
var _next: Array[Dictionary] = []   # what it said yes to and still has no paws for
var _lead := {}
var _again := 0.0


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


func _world() -> World:
	return _m._world


# --- Hearing an order in it ----------------------------------------------------------------

static func _hit(pattern: String, said: String) -> RegExMatch:
	return YourWords._has(pattern, said)


## A sentence can hold more than one thing: "come here and tell the raccoon to build a tower. oh, and forget the whale".
static func clauses(said: String) -> PackedStringArray:
	var out := PackedStringArray()
	for part in RegEx.create_from_string("[.!?;]+\\s*|,? (?:and )?then |, (?:and |but )?|\\band (?=(?:also |please )?(?:come|follow|tell|build|make|draw|forget|cancel|look|bring|show|go|stop|take|change|paint|do|play|i )\\b)").sub(said, "\n", true).split("\n", false):
		if part.strip_edges() != "":
			out.append(part.strip_edges())
	return out


## An order you gave, as {"what", "about", "how"}, or {}. said: small letters.
func hears(said: String) -> Dictionary:
	said = said.strip_edges()
	var bare := said.rstrip("?!., ")
	if _hit("\\b(?:can|could|may|let|want to|wanna|gonna|going to|have to|gotta|will|i'll|need to) (?:i |me |us |we )?(?:to )?show (?:you|ya|u)\\b|\\b(?:have|got|made|brought|found) something (?:for you|to show)\\b|\\b(?:got|made|brought|found) you (?:something|a (?:present|gift|surprise))\\b|\\b(?:wanna|want to) see (?:something|this|what)\\b|\\bguess what i(?:'ve)? (?:have|got|made|found|brought)\\b", said):
		return {"what": "look", "about": "", "how": ""}
	if _hit(POLITE + "(?:look(?: here| at (?:this|that|what i).*)?|check (?:this|that|it) out|see this|what do you think(?: (?:of|about) (?:this|that|it)(?: one)?)?|do you (?:like|know) (?:this|that)(?: one| thing)?|what(?:'s| is) (?:this|that)(?: thing)?|do you know what (?:this|that|it) is)$", bare):
		return {"what": "look", "about": "", "how": "this"}
	var hit := _hit("\\btell (?:the |your )?(?:cat|raccoon|other one|other|friend|buddy|him|her|them) (?:(?:to|that|about) )?(.{3,})$", said)
	if hit:
		return {"what": "tell", "about": hit.get_string(1).rstrip("?!., "), "how": ""}
	hit = _hit("\\b(?:forget(?: about)?|never ?mind|cancel|stop (?:building|making|drawing|painting|working on|sculpting)|(?:you )?don'?t (?:have to |need to |want you to )?(?:build|make|draw|paint|finish|sculpt)|scrap|no need (?:for|to (?:build|make|draw)))\\b ?(.*)$", said)
	if hit and not _hit("\\bfun\\b|\\bto\\b|\\bforget (?:me|you|that i)\\b", said):
		var which_one := hit.get_string(1).rstrip("?!., ")
		if not which(said, plans()).is_empty() or (which_one == "" or _hit("^(?:it|that|this|them)\\b", which_one)) and not _of_late().is_empty():
			return {"what": "cancel", "about": which_one, "how": ""}
	hit = _hit(POLITE + "(?:take apart|tear down|destroy|remove|get rid of|demolish|knock down|dismantle|delete) (.{2,})$", said)
	if hit:
		return {"what": "apart", "about": hit.get_string(1).rstrip("?!., "), "how": ""}
	hit = _hit("\\b(?:do|build|make|finish|draw) (.{2,40}?) first\\b|\\b(.{2,40}?) (?:is|are) (?:way |much )?more important\\b|\\bprioriti[sz]e (.{2,40})|\\bhurry(?: up)? with (.{2,40})", said)
	if hit:
		var about := hit.get_string(1) + hit.get_string(2) + hit.get_string(3) + hit.get_string(4)
		if not which(about, plans()).is_empty():
			return {"what": "first", "about": about.rstrip("?!., "), "how": ""}
	if _hit("\\bfollow me\\b|\\bcome with me\\b|\\bwalk with me\\b|\\bstay (?:with|close to|near|by) me\\b|\\blet'?s go(?: for a walk)?$", bare):
		return {"what": "follow", "about": "", "how": ""}
	if _hit(POLITE + "(?:stay|wait|stop|sit|sit (?:down|here|there|still)|lie down|stay put|stay (?:right |over )?(?:here|there)|wait (?:here|there)|don'?t move|stop (?:it|that|following(?: me)?)|hold on|don'?t follow me)$", bare):
		return {"what": "stay", "about": "", "how": ""}
	hit = _hit("\\b(?:show me|take me to|lead me to|where(?:'s| is| are| did you (?:put|build|hang))) (?:where )?(.{3,})$", said)
	if hit and not _hit("\\bhow to\\b|\\bwhere are you\\b", said):
		var about := hit.get_string(1).rstrip("?!., ")
		if not _place_of(about).is_empty():
			return {"what": "lead", "about": about, "how": ""}
	hit = _hit("\\b(?:bring|fetch|get|give|hand|pass) (?:me|us) (.{3,})$|\\bcan i have (?:the|your|that) (.{3,})$", said)
	if hit:
		var about := (hit.get_string(1) + hit.get_string(2)).rstrip("?!., ")
		if not find_thing(about, true).is_empty():
			return {"what": "bring", "about": about, "how": ""}
	hit = _hit("\\b(?:can|could|will) you (?:learn|figure out|find out) (?:how )?to (.{3,60})$|\\b(?:i wish|if only) (?:you|we) could (.{3,60})$|" + POLITE + "learn (?:how )?to (.{3,60})$|\\bask (?:the creator|for|up there) (?:to |for |if )?(.{3,60})$", bare)
	if hit:
		return {"what": "wish", "about": hit.get_string(1) + hit.get_string(2) + hit.get_string(3) + hit.get_string(4), "how": ""}
	var able := _learned(said)
	if able != "" and _hit(POLITE + "(?:do|try|show me|go|let'?s|again|" + _safe(_all().about(able).doing.get_slice(" ", 0)) + ")\\b", said):
		return {"what": "try", "about": _all().about(able).doing, "how": ""}
	hit = _hit("\\bremember (?:that |this[:,]? )(.{4,})$|\\bdon'?t forget (?:that |this[:,]? )?((?:i|my|we|you|the) .{4,})$", said)
	if hit:
		return {"what": "remember", "about": (hit.get_string(1) + hit.get_string(2)).rstrip("?!., "), "how": ""}
	return _hears_a_change(said)


## "Change the tower", "make it blue instead", "it should have a bigger roof", "turn it into a cat".
func _hears_a_change(said: String) -> Dictionary:
	if _alter == "":
		var looks := Talking.LOOKS + "|" + "|".join(PackedStringArray(Reader.COLORS.keys()))
		_alter = "\\b(?:change|redo|rebuild|repaint|recolou?r|modify|adjust|rework|redesign|alter)\\b(?! (?:your|my) (?:mind|name))|\\bturn " + ONE + " into\\b|\\binstead\\b|\\b(?:make|paint|colou?r|build|want|need) " + ONE + " (?:to (?:be|have|look) |in |look |more |less |a (?:bit|little) |much |way |all )*(?:" + looks + "|with|without)\\b|\\b" + ONE + " (?:should|needs to|has to|must) (?:be|have|look)\\b|\\bi(?:'ve)? changed my mind\\b|\\b(?:add|put) (?:an? |some |more )?[a-z -]{2,24} (?:to|on|in|onto) " + ONE + "(?: |$)"
	var hit := _hit(_alter, said)
	if hit == null:
		return {}
	var strong := _hit("\\b(?:change|redo|rebuild|repaint|recolou?r|modify|rework|redesign|alter)\\b", said) != null
	var how := said.substr(hit.get_start()).rstrip("?!., ")
	if hit.get_string() == "instead": # "a blue one instead", "build a cat instead of the whale"
		how = said.rstrip("?!., ")
	var found := which(said, plans() + _things_near())
	if found.is_empty() and not (strong and _hit(IT, said)):
		return {}
	return {"what": "change", "about": said.left(120), "how": how if _is_a_change(how) else ""}


## Does it say what should be different?
static func _is_a_change(how: String) -> bool:
	return _hit("\\b(?:%s)\\b" % "|".join(PackedStringArray(Reader.COLORS.keys())), how) != null or Exchange.SIZES.values().any(func(p: String) -> bool: return _hit(p, how) != null) \
			or _hit("\\b(?:into|instead|with|without|add|round|taller|wider|lower|longer|more|less)\\b", how) != null or not Manner.read(how, "").is_empty()


static func _safe(word: String) -> String:
	return RegEx.create_from_string("[^a-z]").sub(word.to_lower(), "", true)


func _all() -> Abilities:
	return _world().abilities


## Something it has learned to do, if you name it, or "".
func _learned(said: String) -> String:
	for name: String in _all().library:
		var doing: String = _all().about(name).get("doing", "")
		if doing != "" and Array(doing.to_lower().split(" ", false)).all(func(w: String) -> bool: return (" " + said + " ").contains(w.trim_suffix("ing").left(maxi(w.length() - 4, 4)))):
			return name
	return ""


# --- What there is to change -----------------------------------------------------------------

## Everything the two of them mean to do, are doing or have built. {"kind", "name", "about", "words", "by", "ref", "who"}
func plans(with_buildings := true) -> Array:
	var out := []
	var world := _world()
	for m in [_m, world.other_of(_m.whose)]:
		if m == null:
			continue
		if m.job.has("recipe") and not m.job.has("tried") and m.job.type in ["piece", "drawing"]:
			var name := World.name_of(m.job)
			var what := "drawing" if m.job.type == "drawing" else "building"
			out.append({"kind": "job", "name": "%s %s" % [what, Cards.a(name)], "about": name, "words": name, "by": "you" if latest.get("about", "") == name else m.whose, "ref": m.job, "who": m, "now": true})
		for p: Dictionary in m.agenda.list:
			out.append({"kind": "plan", "name": Agenda.told(p), "about": p.about, "words": "%s %s" % [p.about, p.words], "by": p.by, "ref": p, "who": m, "now": false})
	if world.friend == null:
		return out
	for r: Dictionary in world.buildings.requests:
		var name := _order_name(r.for, r.get("building", ""))
		out.append({"kind": "request", "name": name, "about": name, "words": "%s %s%s" % [name, r.get("words", ""), " house" if r.get("building", "") == "" else ""], "by": r.by, "ref": r, "who": world.friend, "now": false})
	for b in world.buildings.list:
		var plan := Buildings.plan_of(b)
		if not b.has("part") or not plan.get("kind", "") in ["house", "garden"] or (b.phase == "done" and not with_buildings):
			continue
		out.append({"kind": "site" if b.phase != "done" else "house", "name": b.name, "about": b.name, "words": "%s %s %s %s" % [b.name, b.get("for", ""), b.get("building", ""), plan.kind], "by": b.get("wished", ""), "ref": b, "who": world.friend, "now": b.phase != "done"})
	return out


static func _order_name(what: String, building: String) -> String:
	return building if what == building else (what if building == "" else "%s %s" % [what, building])


## Things that stand around you, as something one could change.
func _things_near() -> Array:
	var out := []
	for item: Dictionary in _world().items_in(Rect2(CatMind._flat(_m._player.position), Vector2.ZERO).grow(12.0)):
		if item.has("recipe") and not _world().is_in_use(item):
			var name := World.name_of(item)
			out.append({"kind": "thing", "name": name, "about": name, "words": name, "by": World.maker_of(item), "ref": item, "who": _m, "now": false})
	return out


## The words in it that could name something.
static func _names_in(said: String) -> Array:
	var out := []
	for w in said.to_lower().replace("'s ", " ").split(" ", false):
		var word := RegEx.create_from_string("[^a-z'-]").sub(w, "", true)
		if word.length() > 2 and not Talking.LITTLE.has(word) and not NOT_NAMES.has(word) and not Reader.COLORS.has(word) and not out.has(word):
			out.append(word)
	return out


## Which of these you mean, the best ones only. More than one if it can't tell.
func which(said: String, among: Array) -> Array:
	var out := []
	var words := _names_in(said)
	var best := 0.0
	for p: Dictionary in among:
		var s := 0.0
		for w: String in words:
			if Abilities.is_a(p.about, w):
				s += 1.5
			elif Abilities.is_a(p.words, w):
				s += 1.0
		if s <= 0.0:
			continue
		s += 0.35 * float(p.by == "you") + 0.2 * float(p.now) + 0.1 * float(p.kind != "house")
		if s > best + 0.01:
			best = s
			out = []
		if s > best - 0.01:
			out.append(p)
	if out.is_empty() and _hit(IT, said) or words.is_empty():
		var late := _of_late(among)
		return [late] if not late.is_empty() else []
	if out.size() > 1: # the one where you stand
		var here := _world().buildings.around(CatMind._flat(_m._player.position))
		for p in out:
			if is_same(p.ref, here):
				return [p]
		var seen := {}
		out = out.filter(func(p: Dictionary) -> bool:
			var first: bool = not seen.has(p.name)
			seen[p.name] = true
			return first)
	return out.slice(0, 3)


## What "it" is: what you two talk about, what you agreed on, or the last thing you wanted.
func _of_late(among: Array = plans(false)) -> Dictionary:
	for about: String in [_m.talking.now.about if _m.talking.now.is_open() else "", latest.get("about", "")]:
		if about == "":
			continue
		for p: Dictionary in among:
			if p.about == about or Abilities.is_a(p.about, about) or Abilities.is_a(p.words, about):
				return p
	var mine := among.filter(func(p: Dictionary) -> bool: return p.by == "you" and p.kind != "house")
	return mine[-1] if not mine.is_empty() else {}


## A thing that stands somewhere, by its name: the nearest one.
func find_thing(said: String, handy := false) -> Dictionary:
	var words := _names_in(said)
	if words.is_empty():
		return {}
	var best := {}
	var top := 0.0
	for item: Dictionary in _world().items:
		if handy and (not World.is_handy(item) or _world().is_in_use(item)):
			continue
		var name := World.name_of(item)
		var s := 0.0
		for w: String in words:
			s += float(Abilities.is_a(name, w))
		if s > 0.0:
			s += (0.4 if _hit("\\byour\\b", said) and World.maker_of(item) == _m.whose else 0.0) + 0.3 / (1.0 + World.spot_of(item).distance_to(_m._here()) * 0.05)
			if s > top:
				top = s
				best = item
	return best


## A building or a thing you could be led to: {"name", "at", "item" or "b"}, or {}.
func _place_of(said: String) -> Dictionary:
	var houses := which(said, plans().filter(func(p: Dictionary) -> bool: return p.kind in ["house", "site"])) if not _names_in(said).is_empty() else []
	var item := find_thing(said)
	if not houses.is_empty() and (item.is_empty() or Buildings.kind_in(said) != ""):
		var area := Blueprint.area_of(Buildings.plan_of(houses[0].ref))
		return {"name": houses[0].name, "at": _world().ground.nearest_free(area.get_center()), "b": houses[0].ref}
	if item.is_empty():
		return {}
	return {"name": Feelings.the(World.name_of(item)), "at": _m._in_front_of(item), "item": item}


# --- Can it, and would it? -----------------------------------------------------------------------

## What comes of it: {"what", "about", "how", "ok", "why", "target", "many", "ask"}. ask: "which", "how" or "sure", if it has to
## ask you first. Nothing happens yet.
func weigh(what: String, about: String, how := "", sure := true) -> Dictionary:
	about = about.strip_edges().left(120)
	var one := {"what": what, "about": about, "how": how.strip_edges().left(160), "ok": true, "why": "", "target": {}, "many": [], "ask": ""}
	var no := func(why: String) -> Dictionary:
		one.ok = false
		one.why = why
		return one
	if not ALL.has(what):
		return no.call("that isn't something i can do")
	if _f().you.hurt > 0.55 and not what in ["nothing", "leave", "stay", "cancel", "remember"]:
		return no.call("you hurt me before")
	match what:
		"make", "draw", "act", "look up":
			var thing := _m.talking._thing_in(about.to_lower()) if about.split(" ", false).size() > 3 or _m.talking._known_in(about.to_lower()) != "" else YourHands.clean_word(about.to_lower())
			if thing == "" and what == "look up":
				thing = Gate.cut(about.to_lower(), 60)
			if Gate.never(about + " " + how):
				return no.call("no. never that")
			if thing == "" or what != "look up" and (not Gate.kind_words(thing) or YourWords.is_rude(thing)):
				return no.call("i don't know what")
			if what == "look up" and not _m._with_you.heard.is_yours_to_ask(thing):
				return no.call("that one stays between us")
			one.about = thing
			if what == "make" and _world().strain.is_full and _m._made_room <= 0:
				one.why = "there is no room right now. something has to go first"
		"build":
			if _world().friend == null:
				return no.call("nobody here can build walls yet")
			var kind := Buildings.kind_in(about)
			var from := about if kind != "" else about + " house"
			one.building = kind if kind != "" else "house"
			one.about = _m.talking._thing_in(from.trim_suffix(one.building)) if from.strip_edges() != one.building else one.building
			if one.about == "":
				one.about = one.building
			if not Gate.kind_words(from):
				return no.call("not that")
			if _world().buildings.requests.size() > 4:
				return no.call("there are too many orders already")
			if _world().buildings.requests.any(func(r: Dictionary) -> bool: return r.for == one.about and r.get("building", "") == one.building):
				return no.call("that's on the list already")
		"change", "cancel", "first", "apart":
			var among: Array = plans(what in ["change", "apart"])
			if what == "change":
				among += _things_near()
			elif what == "apart":
				among = among.filter(func(p: Dictionary) -> bool: return p.kind != "plan") + _things_near()
			var found := which(about, among)
			if what == "apart" and found.is_empty():
				var item := find_thing(about)
				if not item.is_empty():
					found = [{"kind": "thing", "name": World.name_of(item), "about": World.name_of(item), "words": "", "by": World.maker_of(item), "ref": item, "who": _m, "now": false}]
			if found.is_empty():
				return no.call("i don't know which one you mean")
			if found.size() > 1:
				one.many = found
				one.ask = "which"
				return one
			one.target = found[0]
			one.name = found[0].name
			if found[0].kind == "site" and Buildings.plan_of(found[0].ref).kind == "garden" and what == "change" and not _is_a_change(how):
				one.ask = "how"
			elif what == "change" and one.how == "":
				one.ask = "how"
			elif found[0].kind == "house" and what == "apart" or found[0].kind == "site" and found[0].ref.has("home") and what in ["apart", "cancel"]:
				one.ask = "sure"
			elif found[0].kind == "thing" and what == "apart":
				if _world().is_in_use(found[0].ref) or not found[0].ref.has("recipe"):
					return no.call("somebody is busy with it")
				if found[0].by != _m.whose and found[0].by != "you":
					return no.call("that isn't mine")
				if found[0].ref.get("fondness", 0.5) > 0.6:
					one.ask = "sure"
		"bring":
			var item := find_thing(about, true)
			if item.is_empty():
				return no.call("there is none i could carry")
			one.target = item
			one.name = World.name_of(item)
		"lead":
			one.target = _place_of(about)
			if one.target.is_empty():
				return no.call("i don't know where that is")
			one.name = one.target.name
		"try":
			var name := _learned(about.to_lower())
			if name == "":
				return no.call("i never learned that")
			one.target = {"ability": name}
		"wish":
			var doing := doing_in(about.to_lower())
			if doing == "":
				return no.call("i don't know what that would be")
			one.about = doing
			if _world().creator.waiting().size() >= Creator.AT_ONCE:
				return no.call("i asked for enough things already")
		"tell":
			var o := _world().other_of(_m.whose)
			if o == null:
				return no.call("there is nobody else here")
			var order := o.talking.order_in(about.to_lower())
			if order.is_empty():
				one.target = {}
			else:
				var theirs := o.deeds.weigh(order.what, order.about, order.how)
				one.target = theirs
				if not theirs.ok:
					return no.call(theirs.why)
		"remember":
			if YourWords.is_private(about) or YourWords.is_rude(about) or not Gate.kind_words(about):
				return no.call("i'd rather not write that down")
	if not sure and one.ask == "" and not what in FREELY and what != "nothing":
		one.ask = "sure"
	return one


## "take pictures" -> "taking pictures". "" if there is no doing in it.
static func doing_in(said: String) -> String:
	said = RegEx.create_from_string("[^a-z' -]").sub(said, " ", true).strip_edges()
	said = RegEx.create_from_string("^(?:(?:well|so|um|oh|it|they|you|that|this|people|we|i|can|could|use|them|to|for|is|are|used|just|lets|makes? (?=you|me|us|it)|helps?|do|does|with|when|if|there|a thing|something|which|where|what|and|how|be able) )+").sub(said, "")
	said = RegEx.create_from_string(" (?:with (?:it|them)|please|too|and|so that|because|when|if|or|but)\\b.*$").sub(said, "")
	var words := said.split(" ", false)
	if words.is_empty() or words[0].length() < 3 or Talking.LITTLE.has(words[0]) and not words[0] in ["make", "look", "see", "say", "tell"]:
		return ""
	var verb := words[0]
	if not verb.ends_with("ing"):
		if verb.ends_with("ies"):
			verb = verb.trim_suffix("ies") + "y"
		elif verb.ends_with("ches") or verb.ends_with("shes") or verb.ends_with("sses"):
			verb = verb.trim_suffix("es")
		elif verb.ends_with("s") and not verb.ends_with("ss"):
			verb = verb.trim_suffix("s")
		verb = Wants.gerund(verb)
	if verb == "":
		return ""
	var rest := Array(words.slice(1, 6))
	while not rest.is_empty() and rest[-1] in ["a", "an", "the", "of", "to", "in", "on", "with", "and", "for", "it", "them", "your", "my"]:
		rest.pop_back()
	var out := Gate.cut(" ".join(PackedStringArray([verb] + rest)), Abilities.DOING_WORDS)
	return out if Abilities.sayable(out) == out and Gate.kind_words(out) else ""


# --- What it says to it, in its own few words ------------------------------------------------------

## [what it says, how]. "|" between ways of saying it.
func says(one: Dictionary) -> Array:
	var cat := _m.whose == "cat"
	var name: String = one.get("name", one.about)
	if one.get("took_back", false):
		return ["okay. then it stays.|good. i liked it the way it is." if cat else "good. less work.|okay. forget i asked.", "happy"]
	if not one.ok:
		return [one.why + ".", "plain"]
	match one.ask:
		"which":
			var names: Array = one.many.map(func(p: Dictionary) -> String: return p.name)
			return ["which one? %s?" % Talking.sayable(" or ".join(PackedStringArray(names))), "idea"]
		"how": return ["%s. okay. what should be different?|change %s? how?" % [name, name] if cat else "%s? sure. what do you want instead?|and how do you want %s?" % [name, name], "idea"]
		"sure":
			if one.what == "apart":
				return ["all of %s? really?" % name if cat else "take %s down? are you sure?" % name, "surprise"]
			return ["you want me to %s %s?" % [{"first": "start with", "cancel": "drop", "tell": "pass on"}.get(one.what, one.what), name], "idea"]
	match one.what:
		"make", "build":
			if one.why != "":
				return [("okay. but %s." if cat else "sure. %s, though.") % one.why, "idea"]
			var it := Cards.a(one.about if one.what == "make" else _order_name(one.about, one.building))
			if one.what == "build" and cat:
				return ["%s. i'll tell him.|he does the walls. i'll tell him: %s." % [it, it], "idea"]
			return ["%s. okay. i can see it.|yes. %s." % [it, it] if cat else "%s! yes. let me measure.|%s. finally. a real order." % [it, it], "idea"]
		"look up" when not Gate.kind_words(one.about) or YourWords.is_rude(one.about) or one.has("typed"): return ["okay. i'll type it in.|okay. i'll look." if cat else "on it.|typing.", "idea"]
		"look up": return ["%s. i'll look.|okay. i'll read about it." % one.about if cat else "on it.|%s. let's see what they hide." % one.about, "idea"]
		"come": return ["coming.|i'm on my way." if cat else "coming, coming.|make room.", "happy"]
		"leave": return ["okay. call me when you want me.", "plain"]
		"play": return ["yes. i know one.|okay. come." if cat else "yes. yes. now.", "happy"]
		"sleep": return ["good night.|okay. my eyes are heavy anyway.", "sleepy"]
		"look":
			return ["yes. show me.|what is it?|okay. i'm looking." if cat else "ooh. show me.|what do you have? give.|yes. yes. what is it?", "idea"]
		"follow": return ["okay. i'll walk behind you.|where do we go?" if cat else "lead on.|where to? is it shiny there?", "happy"]
		"stay": return ["okay. i'll be here.|i'm staying." if cat else "fine. i'll wait. a bit.", "plain"]
		"draw": return ["%s. on paper. okay." % Cards.a(one.about) if cat else "%s? hand me the good colors." % Cards.a(one.about), "idea"]
		"act": return ["%s. i know how they move.|i can be %s." % [Cards.a(one.about), Cards.a(one.about)] if cat else "watch this. %s." % Cards.a(one.about), "happy"]
		"change":
			return ["okay. %s, but different.|then i'll do %s that way." % [name, name] if cat else "changed. good thing i use pencil.|fine. new plan for %s." % name, "idea"]
		"cancel": return ["okay. i'll let go of it.|then not." if cat else "crossed out.|gone. more time for me.", "plain"]
		"first": return ["okay. that one first." if cat else "you're the boss. for now. %s first." % name, "idea"]
		"apart": return ["okay. i'll keep the good cubes." if cat else "down it goes.|more blocks for me.", "plain"]
		"bring": return ["%s. i'll get it.|wait here." % name if cat else "one %s, coming up.|on my way. tip me later." % name, "happy"]
		"lead": return ["come. it's this way.|i'll show you." if cat else "follow the tail.|this way, this way.", "happy"]
		"try": return ["okay. watch.|i know how that goes." if cat else "ha. watch this.", "happy"]
		"wish": return [("i can't do that yet. %s" if cat else "can't. yet. %s") % Calling.in_words(one.about, one.get("on", "")), "idea"]
		"tell": return ["okay. i'll tell him." if cat else "i'll tell the cat. it may not listen.", "plain"]
		"remember": return ["okay. i'll keep that." if cat else "noted. in my head. it's big.", "plain"]
	return ["", "plain"]


## The same for a thinking model, so that what it says and what happens fit.
func hint(one: Dictionary) -> String:
	var name: String = one.get("name", one.about)
	var out := "As far as you can tell they want this from you: %s%s%s. " % [one.what, " \"%s\"" % name if name != "" else "", " (%s)" % one.how if one.how != "" and one.how != "this" else ""]
	if not one.ok:
		return out + "But it won't happen: %s. Tell them so. " % one.why
	match one.ask:
		"which": return out + "It could be one of these, ask which: %s. " % ", ".join(PackedStringArray(one.many.map(func(p: Dictionary) -> String: return p.name)))
		"how": return out + "They didn't say what should be different. Ask them. "
		"sure": return out + "That can't be undone, so ask whether they are sure. "
	return out + "You can and you will. " + (one.why + ". " if one.why != "" else "")


## What it could do now, one line each. few: only those that fit a small mind.
func possible(few := false) -> String:
	var out := PackedStringArray()
	var world := _world()
	for what: String in ALL:
		var with := ""
		match what:
			"change", "cancel", "first":
				var names := plans(what == "change").map(func(p: Dictionary) -> String: return p.name)
				if names.is_empty():
					continue
				with = ". There are: " + ", ".join(PackedStringArray(names.slice(0, 5 if few else 14))) if what == "change" else ""
			"try":
				if _all().library.is_empty():
					continue
				with = ". You know: " + ", ".join(PackedStringArray(_all().library.keys().slice(-10).map(func(n: String) -> String: return _all().about(n).doing)))
			"tell", "build" when world.friend == null: continue
			"stay" when following <= 0.0: continue
			"apart", "remember", "lead", "act" when few: continue
		out.append("- %s: %s%s" % [what, ALL[what], with])
	return "\n".join(out)


## The names it may choose from, for a form.
func names(few := false) -> Array:
	return Array(possible(few).split("\n", false)).map(func(l: String) -> String: return l.trim_prefix("- ").get_slice(":", 0))


# --- Doing it ----------------------------------------------------------------------------------

## It said yes. What needs its paws happens when they are free.
func do(one: Dictionary) -> void:
	if not one.get("ok", false) or one.what == "nothing":
		return
	if one.get("ask", "") != "":
		open = one.duplicate()
		open.until = _f().age + SURE_FOR * maxf(_m.pace, 1.0)
		return
	done_for_you += 1
	if one.what in ["make", "draw", "act", "build", "look up", "change", "first"] and Gate.kind_words(one.about):
		latest = {"about": one.get("name", one.about) if one.what != "build" else _order_name(one.about, one.building), "what": one.what}
	if one.what in NEEDS_PAWS:
		_next.append(one)
		one.until = _f().age + WAITS * maxf(_m.pace, 1.0)
		while _next.size() > 3:
			_next.pop_front()
		_when_free()
		return
	var world := _world()
	var who := Senses._first(_f().your_name())
	match one.what:
		"stay":
			following = 0.0
			_next.clear()
			if _m.is_free_for_you():
				_m._stand_still()
				_m._be("rest", 40.0)
		"make", "draw", "act":
			if one.what != "act" and not Cards.can_make(one.about):
				_m._with_you.heard.wants(one.about)
			_plan(_m, one.what, one.about, one.how)
			_f().write("%s asked for %s. I said yes before I thought about it." % [who, Cards.a(one.about)])
		"look up" when one.has("typed"):
			var p := _m.agenda.add("look up", one.about, "you")
			if not p.is_empty():
				p.typed = one.typed
				_m.agenda.list.erase(p)
				_m.agenda.list.push_front(p)
				if one.get("then", "") != "" and Gate.kind_words(one.about) and not YourWords.is_rude(one.about):
					_m.agenda.add(one.then, one.about, "you", one.typed)
				if _m.is_free_for_you() and following <= 0.0:
					_m._stand_still()
					_m._be("rest", 2.0)
			_f().write("%s wanted me to search for something. I typed it in, letter by letter." % who)
		"look up":
			if not _m._with_you.heard.waiting.has(one.about) and _m._with_you.heard.wants(one.about):
				_f().write("%s said \"%s\". I'm going to find out what's behind that." % [who, one.about])
		"build":
			if world.friend and world.friend.architect.request(one.about, "you", one.how if one.how != "" else _order_name(one.about, one.building), one.building) and _m.whose == "raccoon":
				_f().feel("you ordered a building", {"joy": 0.2, "pride": 0.15, "interest": 0.2, "you.warmth": 0.02}, "%s wants %s. From me! I'm sharpening everything." % [who, Cards.a(_order_name(one.about, one.building))])
		"change": _change(one.target, one.how)
		"cancel": _drop(one.target)
		"first": _put_first(one.target)
		"wish":
			world.creator.wish({"doing": one.about, "on": one.get("on", ""), "how": ["the player said: " + one.how] if one.how != "" else [], "from": "you"}, _m.whose)
			_f().write("%s would like %s. I can't do that. Nobody here can. So I asked." % [who, one.about])
			world.abilities.light(_m.cat.position + Vector3(0, 2.0, 0), true)
		"tell":
			var o := world.other_of(_m.whose)
			if o and one.target.has("what"):
				o.deeds.do(one.target)
				o.feelings.feel("%s told it what you want" % o.feelings.their_name(), {"interest": 0.1, "company": 0.05}, "%s says that %s wants something. I heard." % [o.feelings.their_name().capitalize(), o.feelings.your_name()])
			elif o:
				o._with_you.heard.remember(one.about, "")
		"remember": _m._with_you.heard.remember(one.about, _m.talking._known_in(one.about.to_lower()))


## What you want comes before its own ideas.
func _plan(m: CatMind, what: String, about: String, how: String) -> void:
	var p := m.agenda.add(what, about, "you", how)
	if p.is_empty():
		return
	if how != "" and not p.words.contains(how):
		p.words = (p.words + " " + how).strip_edges().right(200)
	m.agenda.list.erase(p)
	var at := 0
	while at < m.agenda.list.size() and m.agenda.list[at].by == "you":
		at += 1
	m.agenda.list.insert(at, p)
	if m.is_free_for_you() and following <= 0.0:
		m._stand_still()
		m._be("rest", m._rng.randf_range(1.0, 3.0))


## Something else you want it to be, in "turn it into a cat", "a cat instead": [thing, building], both can be "".
func instead(how: String, not_this: String) -> Array:
	var hit := _hit("\\binto (?:an? |the )?([a-z' -]{2,40})|\\b(?:an?|the) ([a-z' -]{2,40}?) instead\\b(?! of)|\\b(?:build|make|draw|paint|want|have|need|be) (?:me |us )?an? ([a-z' -]{2,40}?) instead of\\b|\\bchange (?:it|that|this|the [a-z' -]+?) to an? ([a-z' -]{2,40})", how)
	if hit == null:
		return ["", ""]
	var words := ""
	for i in range(1, 5):
		words += hit.get_string(i)
	words = RegEx.create_from_string("\\b(?:one|ones|instead|please|of)\\b.*$").sub(words, "").strip_edges()
	var kind := Buildings.kind_in(words)
	for c: String in Reader.COLORS.keys():
		words = RegEx.create_from_string("\\b%s\\b" % c).sub(words, "", true)
	var thing := _m.talking._thing_in(words.trim_suffix(kind))
	return [thing if thing != not_this else "", kind]


func _change(p: Dictionary, how: String) -> void:
	var world := _world()
	var else_what := instead(how, p.about)
	var who := Senses._first(_f().your_name())
	_f().write("%s wants %s different now: \"%s\". Good that it isn't stone. Even if it is." % [who, p.name, Gate.cut(Talking.sayable(how), 60)] if not YourWords.is_private(how) else "%s wants %s different now." % [who, p.name])
	match p.kind:
		"plan":
			if p.ref.do == "build":
				p.ref.about = ("%s %s" % [else_what[0], else_what[1] if else_what[1] != "" else Buildings.kind_in(p.ref.about)]).strip_edges() if else_what != ["", ""] else p.ref.about
			elif else_what[0] != "":
				p.ref.about = else_what[0]
			p.ref.words = (p.ref.words + " " + how).strip_edges().right(200)
			p.ref.by = "you"
			latest.about = p.ref.about
		"request":
			if else_what[1] != "":
				if p.ref.for == p.ref.building:
					p.ref.for = else_what[1]
				p.ref.building = else_what[1]
			if else_what[0] != "":
				p.ref.for = else_what[0]
			p.ref.words = (p.ref.words + " " + how).strip_edges().right(200)
			latest.about = _order_name(p.ref.for, p.ref.building)
		"site":
			if else_what != ["", ""]:
				var b: Dictionary = p.ref
				world.buildings.give_up(b)
				world.friend.architect.dropped(b)
				var kind: String = else_what[1] if else_what[1] != "" else b.get("building", "house")
				world.buildings.requests.push_front({"for": else_what[0] if else_what[0] != "" else kind, "by": "you", "at": world.friend.feelings.age, "words": how, "building": kind})
				latest.about = _order_name(else_what[0] if else_what[0] != "" else kind, kind)
			else:
				world.friend.architect.redraw(p.ref, how)
		"house": world.buildings.requests.push_front({"for": p.ref.name, "by": "you", "at": world.friend.feelings.age, "words": how, "building": p.ref.get("building", ""), "change": int(p.ref.id)})
		"job":
			var m: CatMind = p.who
			var what := "draw" if m.job.type == "drawing" else "make"
			if else_what[0] == "" and Exchange.SIZES.values().all(func(s: String) -> bool: return _hit(s, how) == null) and Agenda.family_in(how) != "" and m.job.has("colors"): # only the colors: it goes on with those
				_recolor(m.job, how)
				return
			drop_job(m)
			_plan(m, what, else_what[0] if else_what[0] != "" else p.about, how)
		"thing":
			if else_what[0] == "" and Agenda.family_in(how) != "":
				_recolor(p.ref, how)
			else:
				_plan(_m, "draw" if p.ref.type == "drawing" else "make", else_what[0] if else_what[0] != "" else p.about, how)


func _recolor(item: Dictionary, how: String) -> void:
	var family := Agenda.family_in(how)
	item.colors = SoftThing.family_colors(family, family).map(func(c: Color) -> String: return c.to_html(false))
	item.care = 1.0
	if item.has("id") and _world().by_id(int(item.id)) == item:
		_world().tiles.refresh(item)
	_f().feel("it gave %s the color you wanted" % Feelings.the(World.name_of(item)), {"interest": 0.1, "company": 0.05}, "")


## It lets go of what it's working on right now.
static func drop_job(m: CatMind) -> void:
	if not m.job.has("recipe") or m.job.has("tried"):
		return
	m._flight = 0.0
	m._walking = false
	if m._site:
		m._site.finish()
		m._site = null
	if m.job.type == "piece": # a drawing sees to that by itself
		m._world.ground.remove(World.area_of(m.job))
	m.thought.forget()
	m._drop_job()


func _drop(p: Dictionary) -> void:
	var world := _world()
	match p.kind:
		"plan": p.who.agenda.list.erase(p.ref)
		"request": world.buildings.requests.erase(p.ref)
		"site", "house":
			world.buildings.give_up(p.ref)
			world.friend.architect.dropped(p.ref)
		"job": drop_job(p.who)
	_f().write("%s doesn't want %s anymore. I had it in my head already. Now there's room." % [Senses._first(_f().your_name()), p.name])


func _put_first(p: Dictionary) -> void:
	match p.kind:
		"plan":
			p.ref.by = "you"
			p.who.agenda.list.erase(p.ref)
			p.who.agenda.list.push_front(p.ref)
		"request":
			p.ref.by = "you"
			_world().buildings.requests.erase(p.ref)
			_world().buildings.requests.push_front(p.ref)


## Its paws and its feet. true if it began.
func _can_now() -> bool:
	return _m.is_free_for_you() or _m.doing in ["go", "imagine", "work", "move", "pace", "tell", "follow", "follow_go", "show", "lead"] and _m._flight <= 0.0 and _m._hold.is_empty()


func _when_free() -> void:
	while not _next.is_empty() and _next[0].until < _f().age:
		_next.pop_front()
	if _next.is_empty() or not _can_now():
		return
	var one: Dictionary = _next.pop_front()
	_m._stand_still()
	match one.what:
		"come":
			_m.doing = "visit_go"
			_m._go(_m._beside_you())
		"follow":
			following = FOLLOWS
			_m.doing = "follow_go"
			_m._go(_m._beside_you())
		"leave":
			following = 0.0
			_m.doing = "wander"
			var off := (_m._here() - CatMind._flat(_m._player.position)).normalized()
			_m._go(_world().ground.random_place(_m._here() + off * 8.0, 3.0, _m._rng))
		"play":
			if not _world().playing.start(_m):
				_m._rest()
		"sleep": _m._go_to_bed()
		"look": _m.showing.begins(one.how == "this")
		"bring":
			if _world().by_id(int(one.target.id)).is_empty() or not _m._with_you.fetch(one.target):
				_m._rest()
		"lead":
			_lead = one.target
			_m.doing = "lead_go"
			_m._go(one.target.at)
		"try":
			_m._wanting.fresh = one.target.ability
			if not _m._wanting._do_it():
				_m._rest()
		"apart":
			var p: Dictionary = one.target
			if p.kind == "thing":
				if _world().by_id(int(p.ref.id)).is_empty() or _world().is_in_use(p.ref):
					_m._rest()
					return
				_m._hold = {"item": p.ref}
				_m.doing = "apart_go"
				_m._go(_m._in_front_of(p.ref))
			else:
				_drop(p)
				_m._rest()


func next(doing: String) -> void:
	match doing:
		"lead_go":
			_m._be("lead", 12.0)
			_m.looks_at_you = 6.0
			_m.cat.hop = 0.4
			_m.talking.speak("here.|this one." if _m.whose == "cat" else "ta-da.|here it is. don't lick it.", "happy")
		"follow_go": _m._be("follow", 1.5)
		"follow":
			if following > 0.0 and _m.senses.distance < 60.0:
				if _m._here().distance_to(CatMind._flat(_m._player.position)) > 3.6:
					_m.doing = "follow_go"
					_m._go(_m._beside_you())
				else:
					_m._be("follow", 0.8)
			else:
				following = 0.0
				_m._rest()
		"show_go", "show": _m.showing.next(doing)
		_: _m._rest()


func tick(delta: float) -> void:
	if not open.is_empty() and _f().age > open.until:
		open = {}
	if not _next.is_empty():
		_when_free()
	if following > 0.0:
		following -= delta
		if _m.doing == "follow_go": # you don't stand still either
			_again -= delta
			if _again <= 0.0:
				_again = 1.2
				if _m._goal.distance_to(CatMind._flat(_m._player.position)) > 4.6:
					_m._go(_m._beside_you())
		elif (_m.doing in Petting.AT_REST or _m.doing in ["wander", "visit_go", "beside", "admire"]) and _m.is_free_for_you() and _next.is_empty():
			_m._stand_still()
			_m._be("follow", 0.2)


## You answered its question. Returns what it is now, or {} if that was no answer to it.
func answers(said: String, kind: String) -> Dictionary:
	if open.is_empty():
		return {}
	var one := open
	match one.ask:
		"sure":
			if kind == "yes" or _hit("^(?:do it|go ahead|please|i'?m sure|sure|exactly|right|yes)\\b", said):
				open = {}
				one.ask = ""
				return one
			if kind == "no":
				open = {}
				return {"what": "nothing", "about": one.get("name", one.about), "how": "", "ok": true, "why": "", "target": {}, "many": [], "ask": "", "took_back": true}
		"which":
			var found := which(said, one.many) if not _names_in(said).is_empty() or _hit(IT, said) == null else []
			var number := _hit("\\b(first|second|third|last|1|2|3)\\b", said)
			if found.size() != 1 and number:
				var i: int = {"first": 0, "1": 0, "second": 1, "2": 1, "third": 2, "3": 2}.get(number.get_string(1), one.many.size() - 1)
				found = [one.many[mini(i, one.many.size() - 1)]]
			if found.size() != 1:
				return {}
			open = {}
			one.many = []
			one.target = found[0]
			one.name = found[0].name
			one.ask = "how" if one.what == "change" and one.how == "" else ("sure" if one.what == "apart" and found[0].kind == "house" else "")
			return one
		"how":
			if kind == "no" and said.length() < 12 or _hit("^(?:never ?mind|nothing|forget it)", said):
				open = {}
				return {"what": "nothing", "about": one.get("name", one.about), "how": "", "ok": true, "why": "", "target": {}, "many": [], "ask": "", "took_back": true}
			if said.length() < 3 or kind in ["hello", "why", "again", "how", "doing"]:
				return {}
			open = {}
			one.how = said
			one.ask = ""
			return one
	return {}
