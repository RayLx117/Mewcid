class_name Agenda
extends RefCounted
## What an animal means to do, one after the other. You can say it, write it into its app on the computer, or it thinks of
## it itself. It can be read, changed and crossed out until it's done. If it doesn't know the thing yet, it looks it up first.
##   {"do": one of DOES, "about", "by": "you" or whose own idea, "born", "tries", "words"}

const DOES := ["make", "draw", "act", "look up", "build"]
const MOST := 12
const GIVES_UP := 4
const TRIES_AGAIN := 45.0       # when it can't find out what something is
const WAITS := 700.0            # so long something may take before it wonders where that is

## What a thing has by itself, so it isn't something else to put on it.
const OWN_PARTS := "^(?:eyes?|ears?|legs?|arms?|hands?|paws?|foot|feet|tails?|heads?|face|nose|mouth|smile|teeth|tooth|hair|fur|horns?|wings?|wheels?|spots|dots|stripes|patterns?|colou?rs?|details?|love|you|me|it|them|sides?|top|bottom)$"

var list: Array[Dictionary] = []
var begun: Array[Dictionary] = []  # what you asked for and it went to do: {"plan", "name", "at"}. That counts as done when it's there, not before
var _looking := {}               # name -> since when it's finding out how that looks, or what came of it

var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


## Returns the new one, or {} if there is nothing to do in it.
func add(what: String, about: String, by: String, words := "") -> Dictionary:
	about = Gate.cut(Gate.plain(about).strip_edges(), 60)
	if not DOES.has(what) or about.length() < 2 or (not Gate.kind_words(about) if what != "look up" else Gate.never(about)):
		return {}
	for p in list:
		if p.do == what and p.about == about:
			p.by = by if by == "you" else p.by
			return p
	var one := {"do": what, "about": about, "by": by, "born": _m.feelings.age, "tries": 0, "words": words.left(200)}
	list.append(one)
	if list.size() > MOST: # yours stay the longest
		for i in list.size():
			if list[i].by != "you" or i == list.size() - 1:
				list.remove_at(i)
				break
	return one if list.has(one) else {}


## "draw a whale", "look up volcanoes". Anything else is something to look up.
static func read(words: String) -> Array:
	var said := Gate.plain(words).strip_edges().to_lower().trim_suffix(".")
	for row: Array in [["look up", "look up |search for |search |read about |find out about |learn about |google "], ["draw", "draw |paint |sketch "], ["act", "act out |act like |pretend to be |be "], ["build", "build me |build "], ["make", "make me |make |sculpt |create "]]:
		for start: String in row[1].split("|"):
			if said.begins_with(start):
				var about := RegEx.create_from_string("^(?:an? |the |some )").sub(said.substr(start.length()).strip_edges(), "")
				var what: String = row[0]
				if what == "build" and Buildings.kind_in(about) == "":
					what = "make"
				return [what, about]
	return ["look up", said]


## The family of colors in what you said, or "".
static func family_in(words: String) -> String:
	var hits := Pastime._match("(?i)\\b(%s)\\b" % "|".join(PackedStringArray(Reader.COLORS.keys()))).search_all(words)
	return WithYou.family_near(Color(Reader.COLORS[hits[-1].get_string(1).to_lower()])) if not hits.is_empty() else "" # what you said last counts


## "A big red dragon" isn't just any dragon.
func as_said(name: String, words: String) -> String:
	if words == "":
		return name
	var on := put_on(name, words)
	var family := family_in(on.rest)
	if family != "":
		_m._with_you.colors_next = family
	if Vision.can_be_used(name):
		if on.what != "":
			var both := Vision.learn({"base": name, "how": "all over" if on.many else "on top", "with": on.what})
			if both != "":
				return both
		var rest := RegEx.create_from_string("(?i)\\b%ss?\\b" % name).sub(on.rest, "", true)
		for how: String in Exchange.SIZES:
			if Exchange._is(Exchange.SIZES[how], rest):
				var other := Vision.learn({"base": name, "how": how, "with": ""})
				return other if other != "" else name
	return name


## What it should have on it: {"what": something it knows, "many", "unknown": a word it doesn't know, "rest": the words without
## that}. In "a frog with a little red hat" the frog is neither little nor red.
static func put_on(name: String, words: String) -> Dictionary:
	var out := {"what": "", "many": false, "unknown": "", "rest": words}
	for hit in RegEx.create_from_string("(?i)\\b(?:with|wearing|has|having) ((?:an?|some|the|its|his|her|lots of|many|two|three|four|five) )?((?:[a-z]+ ){0,3}?)([a-z]+)(?= with\\b| and\\b| on\\b| in\\b| please\\b|[,.!?]|$)").search_all(words):
		var what := hit.get_string(3).to_lower()
		if Exchange._is(OWN_PARTS, what): # it knows itself how those go
			if not Exchange._is("^(?:wings?|wheels?)$", what):
				out.rest = out.rest.replace(hit.get_string(), "")
			continue
		out.rest = out.rest.replace(hit.get_string(), "")
		var one := what.trim_suffix("s") if not what.ends_with("ss") else what
		var known := ""
		for word: String in [(hit.get_string(2) + what).to_lower(), what, one]:
			known = Cards.named(word) if known == "" else known
		for word: String in [what, one]:
			known = word if known == "" and Show.get_to_know(word) else known
		if known == "":
			out.unknown = one
		elif known != name and Vision.can_be_used(known):
			out.what = known
			out.many = one != what and known.to_lower() != what and not Exchange._is("^(?:an?|its|his|her) $", hit.get_string(1).to_lower())
	return out


## How does one really look? It goes and sees, or if the computer is taken, it finds out by itself. false: wait a moment.
func _looks_first(p: Dictionary, name: String) -> bool:
	if _looking.has(name):
		if _looking[name] is String or _m.feelings.age - _looking[name] > 60.0:
			_looking.erase(name)
			p.seen = true
			return true
		return false
	if not _m._world.web.on:
		p.seen = true
		return true
	if _m._can_surf():
		return true
	_looking[name] = _m.feelings.age
	ModelHunt.know(_m._world, name, "", "", func(got: String) -> void: _looking[name] = got)
	return _looking[name] is String


## It doesn't know what that is, and can't get to the computer: then it finds a shape of it without a page. When that comes to nothing, it waits a
## while before it tries again. false: not now.
func _asks_around(p: Dictionary) -> bool:
	var age := _m.feelings.age
	if p.by == "you" and p.do in ["make", "draw"] and _m._world.web.on and not p.has("sought"):
		if not _looking.has(p.about):
			_looking[p.about] = age
			ModelHunt.know(_m._world, p.about, "", "", func(got: String) -> void: _looking[p.about] = got)
		if not _looking[p.about] is String and age - _looking[p.about] < 60.0:
			return false
		_looking.erase(p.about)
		p.sought = true
		p.seen = true
		return false # now it knows it, or it goes on waiting
	if age < p.get("later", 0.0):
		return false
	p.later = age + TRIES_AGAIN
	return true


## How big is a real one? What nobody has read yet it finds out now, that takes a few seconds.
func _knows_size(p: Dictionary, name: String) -> bool:
	var key := "how big " + name
	if p.has("sized") or not SizeSense.of(name).is_empty():
		_looking.erase(key)
		return true
	if not _looking.has(key):
		_looking[key] = _m.feelings.age
		SizeSense.find_out(_m._world, name, "", Cards.fact_of(name), func(_size: Dictionary) -> void: _looking[key] = "")
	if _looking[key] is String or _m.feelings.age - _looking[key] > 45.0:
		_looking.erase(key)
		p.sized = true
		return true
	return false


## What's as big as a lighthouse doesn't come out of two paws: he builds it, as big as it is. true: he has it on his list.
func _is_for_him(p: Dictionary, name: String) -> bool:
	var he: CatMind = _m if _m.whose == "raccoon" else _m._world.friend
	if he == null or RealThing.wants_small(p.words) or not SizeSense.is_big(name) or _m._world.strain.is_full or _m._world.buildings.list.size() >= Buildings.MOST:
		return false
	var size := RealThing.size_for(name, p.words)
	if SizeSense.here(size.m) <= SizeSense.BIG or not he.architect.request_real(as_said(name, p.words), "you", p.words):
		_m._with_you.colors_next = ""
		return false
	_m._with_you.colors_next = "" # that was about his, not about what it makes next
	_m.feelings.feel("something as big as it really is", {"interest": 0.25, "joy": 0.08}, "%s is %s. I looked it up. Small, it would only be a stick." % [Feelings.a(name).capitalize(), SizeSense.told(size)])
	var how := SizeSense.told(size)
	if he == _m:
		_m.talking.speak("a real %s is %s. i'll build it that big!" % [name, how], "idea")
	else:
		_m.talking.speak("a real %s is %s! i'll ask the raccoon, he does the big ones." % [name, how], "idea")
	return true


static func told(p: Dictionary) -> String:
	return "%s %s" % [p.do, p.about]


## Is somebody waiting for one of those?
func wants(name: String) -> bool:
	return list.any(func(p: Dictionary) -> bool: return p.do != "look up" and p.about.to_lower() == name.to_lower())


## You asked for it, it began, and then it fell apart, or something else came up. It still means to do it. And what it gave up on,
## because nobody could tell it what that is, it takes up again once it knows.
func _keeps_its_word() -> void:
	for b in begun.duplicate():
		var p: Dictionary = b.plan
		var name: String = b.name if b.name != "" else Cards.named(p.about)
		if name == "":
			continue
		if b.name != "" and _how_many(name) > b.had:
			begun.erase(b)
		elif _m.job.is_empty() and (_m.feelings.age - b.at > WAITS or b.name == ""):
			begun.erase(b)
			if int(p.get("again", 0)) < 2 and not wants(p.about):
				p.again = int(p.get("again", 0)) + 1
				p.tries = 0
				p.erase("asked")
				list.push_front(p)
				if p.again == 1:
					_m.feelings.write(("I promised %s, and it isn't there. I'll begin again. A promise is a thing, too." if b.name != "" else "Now I know what %s is. I still owe them one.") % Cards.a(p.about))


func _how_many(name: String) -> int:
	return _m._world.items.filter(func(i: Dictionary) -> bool: return i.type in ["piece", "drawing"] and World.name_of(i).to_lower() == name.to_lower() and not i.has("making") and not i.has("unfinished")).size()


## You don't want it any more.
func forget(about: String) -> void:
	begun = begun.filter(func(b: Dictionary) -> bool: return b.name.to_lower() != about.to_lower() and b.plan.about.to_lower() != about.to_lower())


## What it does now because of a plan, or "" if none can be done. See cat_mind.gd, _choose().
func now() -> String:
	_keeps_its_word()
	for p in list.duplicate():
		if p.by != "you" and _m._rng.randf() < 0.5:
			continue
		var full: bool = _m._world.strain.is_full and _m._made_room <= 0
		match p.do:
			"build":
				var o := _m if _m.whose == "raccoon" else _m._world.friend
				if o == null:
					continue
				var kind := Buildings.kind_in(p.about)
				var about: String = p.about.trim_suffix(kind).strip_edges() if kind != "" else p.about
				if o.architect.request(about if about != "" else kind, p.by, p.words, kind):
					list.erase(p)
				continue
			"look up":
				if _m._can_surf():
					list.erase(p)
					_m._errand = p.about
					_m.to_type = {p.about: p.typed} if p.has("typed") else {}
					return "browse"
				continue
		var name := Cards.named(p.about)
		if name == "" and p.about.ends_with("s"):
			name = Cards.named(p.about.trim_suffix("s"))
		if name != "":
			if full and p.do == "make" or p.do == "draw" and _m._easel_is_taken():
				continue
			if p.by == "you" and p.do in ["make", "draw"] and not p.has("seen") and Sculptor.wants_model(name): # it knows one roughly. You get a real one
				if not _looks_first(p, name):
					continue
				if not p.has("seen"):
					p.seen = true
					_m._errand = p.about
					return "browse"
			var strange: String = put_on(name, p.words).unknown if p.by == "you" and p.do in ["make", "draw"] and not p.has("asked") else ""
			if strange != "" and _m._can_surf() and Gate.kind_words(strange): # what's that on it?
				p.asked = strange
				_m._errand = strange
				return "browse"
			if p.by == "you" and p.do == "make":
				if not _knows_size(p, name):
					continue
				if _is_for_him(p, name):
					list.erase(p)
					continue
			if int(p.get("times", 1)) > 1: # "make me three"
				p.times = int(p.times) - 1
			else:
				list.erase(p)
			_m._about = as_said(name, p.words)
			if p.by == "you" and p.do in ["make", "draw"]:
				begun.append({"plan": p, "name": _m._about, "at": _m.feelings.age, "had": _how_many(_m._about)})
				begun = begun.slice(-MOST)
			return {"make": "piece", "draw": "drawing", "act": "act"}[p.do]
		if not _m._can_surf() and not _asks_around(p): # nobody gives up on a thing while the computer is taken
			continue
		p.tries = int(p.tries) + 1
		if p.tries > GIVES_UP:
			list.erase(p)
			if p.by == "you" and p.do in ["make", "draw"] and int(p.get("again", 0)) < 2:
				begun.append({"plan": p, "name": "", "at": _m.feelings.age, "had": 0})
				begun = begun.slice(-MOST)
			_m.feelings.write("I looked for \"%s\" everywhere. I still don't know what it looks like. I crossed it out." % p.about)
		elif _m._can_surf(): # it has to know what that is first
			_m._errand = p.about
			return "browse"
		elif p.tries == 1 and Show.get_to_know(p.about):
			continue
	return ""


func to_data() -> Array:
	return list.duplicate(true)


func from_data(d: Variant) -> void:
	list = []
	for p: Variant in d if d is Array else []:
		if p is Dictionary and p.get("do") in DOES and p.get("about") is String and p.about.length() in range(2, 61) and (p.do == "look up" and not Gate.never(p.about) or Gate.kind_words(p.about)) and p.get("by") is String and Quirks.number(p, "born") and Quirks.number(p, "tries") and list.size() < MOST:
			list.append({"do": p.do, "about": p.about, "by": p.by.left(12), "born": p.born, "tries": int(p.tries), "words": str(p.get("words", "")).left(200)})
			if p.get("times") is float or p.get("times") is int:
				list[-1].times = clampi(int(p.times), 1, 6)
			if p.get("typed") is String and not Gate.never(p.typed):
				list[-1].typed = p.typed.left(120)
