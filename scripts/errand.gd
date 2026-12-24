class_name Errand
extends RefCounted
## From "what is that?" to something that stands in this world: the order in which somebody uses the web, for one subject.
##
##   know   what is it? What the search says itself, and a page or two
##   how    only for what people do: how does one do that?
##   size   only for things: how big is a real one? Most of the time that stands where it read what it is (size_sense.gd)
##   shape  what does it look like from all sides? A model of it, out of a library that everybody may use. For what people do:
##          models of the things one needs for that
##   look   there is no model: pictures of it, and a shape made after those (sculptor.gd)
##          For a building nobody needs a model: how it is described, and pictures, that is what the raccoon takes apart (drafting.gd)
##   try    out of the computer, and do something with it: build it, do it, or, if nothing else works, paint it
##
## A step that brings nothing is over, too, and the next one begins. So every way through ends somewhere. Where a step looks and
## when it has enough is in surfing.gd. This only keeps the list, and what came of each.

const STEPS := {"thing": ["know", "size", "shape", "look"], "doing": ["know", "how", "shape", "look"], "idea": ["know", "shape", "look"], "building": ["know", "look"]}
const DOINGS := "(?i)\\b(?:sports?|games?|hobby|pastime|activit(?:y|ies)|practice|act of|art of|art form|craft|technique|dance|exercise|process of|method of|recreation|performance|challenge|discipline|ceremony|festival|tradition|pursuit|making of|(?:form|type|style|way|manner) of \\w+ing|prank|trick|use of|collecting|growing|cooking|racing|skill)\\b"
const NOT_DONE := "(?i)\\b(?:equipment|device|instrument|tool|toy|animal|plant|building|vehicle|food|dish|drink|garment|piece of|used (?:in|for)|board game|ball used)\\b"
const IDEAS := "(?i)\\b(?:meme|phenomenon|concept|theory|feeling|emotion|belief|aesthetic|trend|genre|style|movement|event|story|legend|joke|video|phrase|slang|law|effect|principle)\\b"
const LONG := 9000
const TIMES := {"know": 3, "how": 2, "size": 1, "look": 1, "shape": 1}   # pages it looks at for each, before that's that
const KEPT := 12

var of := ""
var what := ""                # what somebody said it is
var kind := "thing"
var said := ""                # what it read about it
var came := {}                # step -> what came of it, "" for nothing
var tried := {}               # step -> pages so far
var hurry := false            # somebody is waiting for it, so one page has to do
var sat := 0                  # how often it sat down for this again
var parts: Array = []         # what it takes, for something people do: names it can build
var got := "":                # the name it can be made by now
	set(v):
		got = v
		if v != "" and not size.is_empty():
			SizeSense.keep(v, size)
var size := {}                # how big a real one is, see size_sense.gd
var past: Array = []          # the last few that are over: {"of", "came", "got"}


func begin(name: String, says := "") -> void:
	if name.to_lower() == of.to_lower():
		if what == "" and says != "" and kind != "building":
			_is(says)
		sat += 1
		if sat >= 3 and not came.has("know"): # it came back for this again and again, and no page would open
			came.know = "a little" if said != "" else ""
		return
	_put_away()
	of = name
	what = ""
	kind = "thing"
	said = ""
	came = {}
	tried = {}
	sat = 0
	parts = []
	size = {}
	got = Cards.named(name)
	_is(says)


func _put_away() -> void:
	if of != "" and not came.is_empty():
		past.push_front({"of": of, "what": what, "came": came.duplicate(), "got": got, "parts": parts.duplicate()})
		past = past.slice(0, KEPT)


func _is(says: String) -> void:
	what = says.left(160)
	kind = kind_of(of, what)


## Is it a thing, something one does, or something one can only think?
static func kind_of(name: String, says: String) -> String:
	var last := name.to_lower().get_slice(" ", name.get_slice_count(" ") - 1)
	if Surfing._word_in(NOT_DONE, says):
		return "thing"
	if Surfing._word_in(DOINGS, says) or (says == "" and last.length() > 5 and last.ends_with("ing") and ModelShelf.find(name).is_empty()):
		return "doing"
	if Surfing._word_in(IDEAS, says):
		return "idea"
	return "thing"


func is_on() -> bool:
	return of != "" and next() != "try"


## The first one nothing has come of yet, or "try".
func next() -> String:
	if of == "":
		return "try"
	for step: String in STEPS[kind]:
		if came.has(step) or (step == "look" and came.get("shape", "") != "") or (step == "size" and (not size.is_empty() or not SizeSense.of(got if got != "" else of).is_empty())):
			continue
		return step
	return "try"


## It stands in front of a page for this. After a few of those it goes on, whatever came of it.
func turned_a_page(step: String) -> void:
	if not step in ["know", "how"]: # the others aren't read
		return
	tried[step] = int(tried.get(step, 0)) + 1
	if step == "know" and knows_enough():
		came.know = Gate.cut(what if what != "" else "what it is", 90)
	if (tried[step] >= TIMES.get(step, 1) or hurry) and not came.has(step):
		came[step] = "a little" if said.length() > 120 else ""


func hears(text: String, says := "") -> void:
	if what == "" and says != "" and kind != "building":
		_is(says)
	if not said.contains(text.left(80)):
		said = (said + "\n" + text).right(LONG)
		if size.is_empty() and kind == "thing":
			is_as_big_as(SizeSense.read(text, of))
	if came.has("know") and kind == "doing" and not came.has("how") and steps_in(text) >= 3:
		came.how = "%d things one does" % steps_in(text)


func is_as_big_as(s: Dictionary) -> void:
	if s.is_empty():
		return
	size = s
	came.size = SizeSense.told(s)
	if got != "":
		SizeSense.keep(got, s)


## A few sentences that are really about it, and what sort of thing it is.
func knows_enough() -> bool:
	var word := longest_word()
	var about := 0
	for line in Life.sentences(said):
		about += int(line.length() > 20 and (line.containsn(word) or line.begins_with("It ") or line.begins_with("They ")))
	return about >= 3 or (about >= 2 and what != "")


func longest_word() -> String:
	var out := ""
	for w in of.split(" ", false):
		if w.length() > out.length():
			out = w
	return out.trim_suffix("s") if out.length() > 4 else out


## How many sentences in there tell somebody to do something, or what is done.
static func steps_in(text: String) -> int:
	var n := 0
	for line in Life.sentences(text):
		n += int(Surfing._word_in("(?i)^(?:\\d+[.)]? |first|then|next|after|now|start|begin|put|take|hold|place|use|add|mix|cut|make|pull|push|draw|fold|turn|keep|let|throw|roll|step|stand|sit|move|choose|find|pick|wait|repeat|tie|wrap|pour|stir|cover|dig|plant|water)\\b|\\b(?:is|are) (?:then |usually |often )?(?:thrown|rolled|mixed|folded|cut|placed|held|tied|pulled|pushed|moved|poured|worn|planted|baked|cooked|heated|played|kicked|hit|struck|lit|shaped|wrapped|dug|picked|carried)\\b|\\b(?:players?|people|participants|one|they) (?:must |can |have to |try to |usually )?(?:throw|roll|mix|fold|cut|place|hold|tie|pull|push|move|pour|wear|plant|bake|cook|heat|play|kick|hit|jump|run|climb|dive|swim|ride|shape|wrap|dig|pick|carry|hide|stand|sit|walk)s?\\b", line.strip_edges()))
	return n


func done(step: String, brought: String) -> void:
	came[step] = brought


## What it types for a step.
func words() -> String:
	var it := of.replace(",", " ").replace("  ", " ")
	match next():
		"how":
			return "how to do %s for beginners" % it.to_lower() if kind == "doing" and not Surfing._word_in("(?i)game", what) else "how to play %s" % it.to_lower()
		"size":
			return SizeSense.question(it)
		"know":
			if kind == "building":
				return Drafting.question(it, int(tried.get("know", 0)) + sat)
	return it


## What one needs for something people do: a few names of things it read about, the ones it read about most first.
func things_for_it(most := 3) -> Array:
	if kind == "thing" and what != "": # that has one shape, or none
		return []
	var out := []
	for row: Array in ModelShelf.things_in(what + ". " + said, 8):
		if out.size() < most and (row[1] > 1 or out.size() < 2) and Gate.kind_words(row[0]) and row[0].to_lower() != of.to_lower():
			out.append(row[0])
	return out


# --- For whoever reads its app or its notebook -----------------------------------------------

func told() -> PackedStringArray:
	var out := PackedStringArray()
	if of != "":
		out.append(_line(of, came, got, next()))
	return out


static func _line(name: String, all: Dictionary, name_of_it: String, now: String) -> String:
	var w := PackedStringArray()
	for step: String in ["know", "how", "size", "shape", "look"]:
		if all.has(step):
			var good: bool = all[step] != ""
			w.append({"know": "I know what it is" if good else "nobody could tell me what it is", "size": "it is %s" % all[step] if good else "nobody says how big it is", "how": "I read how it's done" if good else "nobody says how it's done",
				"shape": "I found its shape (%s)" % all[step] if good else "nobody has its shape", "look": "I know it from pictures" if all[step] == "seen" else "I made one after a picture" if good else "the pictures didn't help"}[step])
		elif step == now:
			w.append({"know": "now I'm finding out what it is", "size": "now I'm finding out how big it is", "how": "now I'm looking how it's done", "shape": "now I'm looking for its shape", "look": "now I'm looking at pictures"}[step])
	if now == "try":
		w.append("now I can build it" if name_of_it != "" or all.get("look", "") == "seen" else "I can only paint it")
	return "%s: %s." % [Senses._first(name), ", ".join(w)]


func to_data() -> Dictionary:
	return {"of": of, "what": what, "building": kind == "building", "said": said.right(3000), "came": came.duplicate(), "tried": tried.duplicate(), "parts": parts.duplicate(), "got": got, "past": past.duplicate(true)}


func from_data(d: Variant) -> void:
	if not d is Dictionary or not d.get("of") is String or d.of.length() > 80 or not Gate.kind_words(d.of):
		return
	of = d.of
	_is(str(d.get("what", "")))
	if d.get("building") == true:
		kind = "building"
	said = str(d.get("said", "")).left(LONG)
	got = str(d.get("got", "")).left(60)
	came = _steps_of(d.get("came"))
	if d.get("tried") is Dictionary:
		for step: Variant in d.tried:
			if TIMES.has(step) and (d.tried[step] is float or d.tried[step] is int):
				tried[step] = int(d.tried[step])
	if d.get("parts") is Array:
		parts = d.parts.filter(func(p: Variant) -> bool: return p is String and p.length() < 60).slice(0, 4)
	if d.get("past") is Array:
		for p: Variant in d.past.slice(0, KEPT):
			if p is Dictionary and p.get("of") is String and p.of.length() < 80:
				past.append({"of": p.of, "what": str(p.get("what", "")).left(160), "parts": p.get("parts") if p.get("parts") is Array else [], "came": _steps_of(p.get("came")), "got": str(p.get("got", "")).left(60)})


static func _steps_of(all: Variant) -> Dictionary:
	var out := {}
	if all is Dictionary:
		for step: Variant in all:
			if TIMES.has(step) and all[step] is String:
				out[step] = all[step].left(100)
	return out
