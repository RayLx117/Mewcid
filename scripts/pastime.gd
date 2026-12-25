class_name Pastime
extends RefCounted
## Something people do, taken from a page about it: gardening, baking, whatever they come across. No pastime is
## built into the game. What is here are the pieces any of them is made of: a few kinds of work, waiting,
## looking after, and what may become of it in the end. A page says which of them, in which order and for how long.
##
## A card is only data:
##   {"name", "from", "makes", "things", "steps": [{"act", "with", "wait", "because"}], "fate", "way", "needs"}

const MOST_STEPS := 7
const KEPT := 60

## Kinds of work. words: how a page may say it. did: how it is told afterwards. rank: what usually comes before what.
## hands: how it looks when an animal does it. wait: it takes time by itself, this many seconds if the page doesn't say.
const ACTS := {
	"gather": {"words": "gather(?:s|ed|ing)?|collect(?:s|ed|ing)?|forag\\w+|search(?:es|ed|ing)? for|choos(?:e|ing)|select(?:s|ed|ing)?", "do": "gather things for", "did": "gathered", "rank": 0, "hands": "look"},
	"dig": {"words": "dig(?:s|ging)?|dug|plant(?:s|ed|ing)?(?= (?:the|a|an|in|them|it|your|seeds|each|some|out|\\w{3,}s)\\b)|sow(?:s|n|ed|ing)?|bur(?:y|ied|ying)|till(?:ed|ing)|plough\\w*|plow\\w*", "do": "dig for", "did": "dug", "rank": 1, "hands": "tap"},
	"cut": {"words": "cut(?:s|ting)?|slic(?:e|ed|es|ing)|chop(?:s|ped|ping)?|carv(?:e|ed|es|ing)|trim(?:s|med|ming)?|prun(?:e|ed|ing)|saw(?:ed|ing|n)|peel(?:s|ed|ing)?|whittl\\w+|chisel\\w*", "do": "cut", "did": "cut", "rank": 2, "hands": "tap"},
	"mix": {"words": "mix(?:es|ed|ing)?(?! of)|stir(?:s|red|ring)?|knead(?:s|ed|ing)?|whisk(?:s|ed|ing)?|blend(?:s|ed|ing)?|combin(?:e|ed|es|ing)", "do": "mix", "did": "mixed", "rank": 2, "hands": "stir"},
	"shape": {"words": "shap(?:e|ed|es|ing)(?! of)|roll(?:s|ed|ing) (?:it|them|the|out|into|up)|fold(?:s|ed|ing)?|mou?ld(?:s|ed|ing)|bend(?:s|ing)?|flatten\\w*|sculpt(?:s|ed|ing)|pinch\\w*", "do": "shape", "did": "shaped", "rank": 3, "hands": "stir"},
	"join": {"words": "join(?:s|ed|ing)?|glu(?:e|ed|es|ing)|sew(?:s|n|ed|ing)?|ti(?:e|ed|es)|tying|stack(?:s|ed|ing)?|assembl(?:e|ed|es|ing)|attach(?:es|ed|ing)?|weav(?:e|es|ing)|woven|knit(?:s|ted|ting)?|stitch(?:es|ed|ing)?|fasten\\w*|build(?:s|ing)?(?! up)|solder\\w*|laying", "do": "put together", "did": "put together", "rank": 3, "hands": "tap"},
	"paint": {"words": "paint(?:s|ed|ing)?|glaz(?:e|ed|es|ing)|dye(?:s|d|ing)?|decorat(?:e|ed|es|ing)|colou?r(?:ed|ing)|draw(?:s|n|ing)?|varnish\\w*|engrav\\w+", "do": "paint", "did": "painted", "rank": 4, "hands": "tap"},
	"pour": {"words": "pour(?:s|ed|ing)?|water(?:s|ed|ing)(?! level)|fill(?:s|ed|ing)?|soak(?:s|ed|ing)?|dip(?:s|ped|ping)?|spray(?:s|ed|ing)?|moisten\\w*|rins(?:e|ed|ing)", "do": "water", "did": "watered", "rank": 4, "hands": "lean"},
	"feed": {"words": "feed(?:s|ing)?|fed(?= )", "do": "feed", "did": "fed", "rank": 4, "hands": "lean"},
	"heat": {"words": "bak(?:e|ed|es|ing)|cook(?:s|ed|ing)?|boil(?:s|ed|ing)?|heat(?:s|ed|ing)|fir(?:ed|ing)|melt(?:s|ed|ing)?|roast(?:s|ed|ing)?|steam(?:ed|ing)|simmer\\w*|toast(?:ed|ing)", "do": "heat", "did": "heated", "rank": 5, "hands": "sit", "wait": 240.0},
	"rest": {"words": "cool(?:s|ed|ing)?|chill(?:s|ed|ing)?|freez(?:e|es|ing)|frozen|dr(?:y|ies|ied|ying)|rest(?:s|ed|ing)?(?! of)|set aside|(?:to|will|dough) ris(?:e|es)|rising|ferment(?:s|ed|ing)?|let (?:it|them|the \\w+) (?:rise|sit|stand|set)|cur(?:ed|ing)|harden\\w*|press(?:ed|ing)", "do": "wait for", "did": "waited for", "rank": 6, "hands": "sit", "wait": 420.0},
	"grow": {"words": "grow(?:s|n|ing)?(?! up)|germinat\\w+|sprout\\w*|hatch(?:es|ed|ing)?|ripen\\w*|bloom(?:s|ing)?|matur(?:e|ed|es|ing)|cultivat\\w+|breed(?:s|ing)?|rais(?:ed|ing)", "do": "let grow", "did": "let grow", "rank": 6, "hands": "sit", "wait": 2400.0},
	"clean": {"words": "polish(?:es|ed|ing)?|wash(?:es|ed|ing)?|brush(?:es|ed|ing)?|clean(?:s|ed|ing)?|sand(?:ed|ing)|weed(?:ed|ing)", "do": "clean", "did": "cleaned", "rank": 7, "hands": "stir"},
	"watch": {"words": "observ(?:e|ed|es|ing)|watch(?:es|ed|ing)?|measur(?:e|ed|es|ing)|record(?:ed|ing)|listen(?:s|ed|ing)?|identif\\w+|photograph(?:s|ed|ing)?|stud(?:y|ied|ying)|track(?:s|ed|ing)", "do": "watch", "did": "watched", "rank": 7, "hands": "look"},
	"pick": {"words": "harvest(?:s|ed|ing)?|pick(?:s|ed|ing)?|reap\\w*", "do": "pick", "did": "picked", "rank": 8, "hands": "tap"},
	"show": {"words": "display(?:s|ed|ing)?|exhibit(?:s|ed|ing)?|arrang(?:e|ed|es|ing)|label(?:s|led|ling)?|sort(?:s|ed|ing)|catalog\\w*|mount(?:s|ed|ing)", "do": "arrange", "did": "arranged", "rank": 9, "hands": "look"},
	"send": {"words": "launch(?:es|ed|ing)?|releas(?:e|ed|es|ing)|fly(?:ing)?|flies|flown|let(?:ting)? (?:it|them) go|sail(?:s|ed|ing)", "do": "let go of", "did": "let go of", "rank": 9, "hands": "lean"},
	"share": {"words": "serv(?:e|ed|es|ing)(?! as)|eat(?:s|en|ing)?|shar(?:e|ed|es|ing)|giv(?:e|en|es|ing) (?:it |them )?away|trad(?:e|ed|ing)|exchang(?:e|ed|ing)", "do": "share", "did": "shared", "rank": 9, "hands": "lean"},
}
const WORKS := ["dig", "cut", "mix", "shape", "join", "paint", "heat", "grow"]      # these make something become something
const IS_DOING := "\\b(?:is|are|was|refers? to|means) (?:both )?(?:a |an |the |one )?(?:\\w+ ){0,3}(?:practice|process|art|craft|hobby|activity|act|technique|method|skill|pastime|study|sport|pursuit|recreation|making|crafting|maintenance|cultivation|growing)\\b|\\bas (?:either )?(?:a|an) (?:\\w+ )?(?:activity|hobby|pastime|sport|craft)\\b|^(?:hobby|craft|pastime|activity|recreational activity)\\b"
const IS_MADE := "\\b(?:(?:is|are|was|were|be) (?:\\w+ly )?(?:made|prepared|grown|built|baked|cooked|produced|woven|crafted|constructed)|to make|how to|recipe|made (?:from|of|with|by)|instructions|ingredients|you will need)\\b"
const LITTLE := "the|a|an|some|your|its|their|his|her|it|them|this|that|these|those|each|all|any|and|or|of|in|on|at|by|to|for|with|from|into|as|is|are|be|been|not|then|until|when|while|which|who|how|more|very|well|up|out|over|again|together|one|two|three|using|other|own|same|such|if|so|also|usually|often|can|may|will|was|were|has|have|had|about|after|before|than|but|use|used|make|made|makes|making|many|most|different|small|large|every|once|twice|slowly|near|under|behind|first|last|away|down|off|back|during|between|through|they|he|she|we|you|i|do|does|did|no|only|just|both|either"

static var known := {}                  # name -> card. What one of them read is there for the other to see, too.
static var ahead := 0.0                 # seconds, for checks that can't wait until tomorrow
static var _found := {}


static func now() -> float:
	return Time.get_unix_time_from_system() + ahead


static func _match(pattern: String) -> RegEx:
	if not _found.has(pattern):
		if _found.size() > 500:
			_found.clear()
		_found[pattern] = RegEx.create_from_string(pattern)
	return _found[pattern]


# --- Reading one ------------------------------------------------------------------------------

## A pastime, if the text is about something one can do or how a thing is made. Otherwise nothing.
static func from_text(title: String, about: String, text: String) -> Dictionary:
	title = title.strip_edges()
	text = _match("\\[[\\w ]{1,20}\\]").sub(text, "", true) # small numbers for footnotes
	if title.length() < 3 or title.length() > 60 or not Gate.kind_words(title + ". " + about):
		return {}
	# A dark word somewhere in a long page is normal, and such sentences are left out one by one. But what the page
	# is about must be fine from the start.
	var start := Gate.opening(title, text).left(2500)
	var first := Gate.first_sentence(start)
	if not Gate.kind_words(first):
		return {}
	var name := _name_of(title, about, start)
	if name == "":
		return {}
	var steps := _steps_in(text, name)
	var kinds := steps.map(func(s: Dictionary) -> String: return s.act)
	var enough := 2 if name == title.to_lower() else 3
	if steps.size() < enough or not kinds.any(func(k: String) -> bool: return WORKS.has(k) or k in ["gather", "watch"]):
		return {}
	var card := {"name": name, "from": title.left(60), "makes": _makes(title, about + ". " + text), "things": _things_in(name, text), "steps": steps, "fate": "keep"}
	for end: String in ["send", "share", "show"]:
		if kinds.has(end):
			card.fate = end
	card.way = way_of(kinds)
	var needs := Life.needs_from(text)
	if not needs.is_empty() and (kinds.has("grow") or kinds.has("feed")):
		card.needs = {"care": needs.care, "every": needs.every, "because": needs.because}
	return card if is_sound(card) else {}


## "Gardening" stays; "How to Make a Kite" is "making a kite"; a page on bread that tells how it's made is "making bread".
static func _name_of(title: String, about: String, start: String) -> String:
	var t := _match(" (?:for beginners|step by step|shape|sound|tune|today|building|architecture)$").sub(title.to_lower(), "") # that's how it was asked for
	t = _match("^(?:how (?:does|do) (?:an? |the )?(.+) works?|what (?:is|are) (?:an? |the )?(.+))$").sub(t, "$1$2")
	t = _match("^(?:how to )?(?:do|doing|go|going) (?=[a-z]+ing\\b)").sub(t, "") # "how to do gardening"
	if _match("^how (?:to|do you|i) (?:an?|the|do|is)\\b").search(t):
		return ""
	var how := _match("^how (?:to|do you|i) (\\w+)(?: (.+))?$").search(t)
	if how:
		var verb := how.get_string(1)
		var ing := Wants.gerund(verb)
		if ing == "":
			return ""
		return Gate.cut((ing + " " + how.get_string(2)).strip_edges(), 28)
	if not _match("^[a-z][a-z '-]+$").search(t) or t.length() > 26:
		return ""
	if (t.get_slice(" ", 0).ends_with("ing") or t.ends_with("ing") or t.ends_with("ery") or t.ends_with("craft") or t.ends_with("culture")) and _match("(?i)" + IS_DOING).search(start):
		return t
	var alive := _match("(?i)\\bspecies\\b|\\bgenus\\b|\\bfamily of\\b").search(about + " " + start.left(200)) != null or Cards.can_make(t) # one can't do a tree
	if _match("^(?!spring|string|sling|pudding|morning|evening|wedding|dressing|stocking)[a-z]{3,}ing [a-z]").search(t) and _match("(?i)" + IS_MADE).search(start): # "bouncing into air": nobody makes that
		return t
	if not alive and _match("(?i)" + IS_DOING).search(start.left(260)) or _match("(?i)^(?:\\w+ ){0,3}(?:practice|art|craft|hobby|method|activity|process|technique) of\\b|\\bhobby$").search(about):
		return t
	if _match("(?i)" + IS_MADE).search(start) and (not alive or Cards.can_make(t) and not _match("(?i)\\bspecies\\b|\\bgenus\\b").search(about + " " + start.left(200))):
		var several := t + ("es" if t.ends_with("sh") or t.ends_with("ch") or t.ends_with("s") or t.ends_with("x") else "s")
		if t.ends_with("ing") and not Cards.can_make(t) and _match(" (?!building|clothing|painting|ceiling|earring|wedding|drawing)[a-z]{3,}ing$").search(t): # one does that, one doesn't make it
			return t
		return "making " + (Cards.a(t) if Cards.can_make(t) else (several if _match("(?i)\\b%s\\b" % several).search(start) else t))
	return ""


## What comes out of it, if the page names something they can picture.
static func _makes(title: String, text: String) -> String:
	var own := Cards.named(title)
	if own != "" and Cards.can_make(own):
		return own
	var count := {}
	for word: RegExMatch in _match("[a-z]{3,}").search_all(text.left(3000).to_lower()):
		var w := word.get_string()
		for form: String in [w, w.trim_suffix("s"), w.trim_suffix("es")]:
			if Cards.can_make(form):
				count[form] = count.get(form, 0) + 1
				break
	var best := ""
	for w: String in count:
		if best == "" or count[w] > count[best]:
			best = w
	return best if best != "" and count[best] > 1 else ""


## The things it is done with: roses, clay, ribbons. It can look those up, and make them.
static func _things_in(name: String, text: String) -> Array:
	var out := []
	var own := _match("^(?:making|growing|building|baking|folding|knitting|keeping|planting|drawing|carving|weaving|sewing|painting|flying) (?:a |an |some |your |the )?([a-z -]{3,24})$").search(name)
	if own:
		out.append(one_of(own.get_string(1)))
	for s in Life.sentences(text).slice(0, 60):
		if not Gate.kind_words(s):
			continue
		for act: String in ACTS:
			for hit: RegExMatch in _match("(?i)\\b(?:%s)\\b" % ACTS[act].words).search_all(s):
				var words := [_object_of(s, hit.get_start(), hit.get_end())]
				if act == "grow": # "Tulips grow for eight weeks."
					var who := _match("([A-Za-z'-]{3,}s) $").search(s.left(hit.get_start()))
					words.append(who.get_string(1).to_lower() if who else "")
				for many: String in words:
					var w := one_of(many)
					if not is_used_as_a_thing(w, text):
						w = w.get_slice(" ", 0)
					if is_a_thing(w) and is_used_as_a_thing(w, text) and not out.has(w) and out.size() < 8:
						out.append(w)
	return out


## The page itself shows which words are things: "the clay", "a pot", "of ribbons".
static func is_used_as_a_thing(w: String, text: String) -> bool:
	if w == "" or not _match("^[a-z '-]+$").search(w):
		return false
	var hits := _match("(?i)\\b(?:the|a|an|of|some|with|this|its|your|each|from|two|three|into|small|large) %s(?:s|es)?\\b" % one_of(w)).search_all(text).size()
	return hits >= (2 if text.length() > 1500 else 1) or (text.length() <= 1500 and w.ends_with("s"))


## "Juggling" and "hide and seek" are done, not made out of blocks. name: what a page is about, what: what it says it is.
static func is_doing(name: String, what: String) -> bool:
	var low := name.to_lower().get_slice(" (", 0).strip_edges()
	if low.ends_with(" architecture"):
		return true
	var first := low.get_slice(" ", 0)
	var thing := Kinds.is_a_thing(low) or Kinds.is_a_thing(Kinds.one(low))
	var last := low.get_slice(" ", low.get_slice_count(" ") - 1)
	if first.ends_with("ing") and first.length() > 5 and not thing and not Reading._not_done(first):
		if not low.contains(" ") or Kinds.one(last) != last or _match("^\\w+ (?:an?|the|on|in|up|down|for|into|over|through|to|at|with|around)\\b").search(low): # not "sewing machine"
			return true
	return _match("(?i)^(?:an?|the|any|one of the)? *(?:[a-z'-]+,? ){0,4}(?:game|sport|activity|hobby|skill|pastime|art form|practice|competition|contest)\\b(?! (?:piece|board|ball|console|machine|equipment|figure))").search(what) != null and not (thing and _match("\\b(?:board|ball|card|table)\\b").search(low + " " + what.left(60).to_lower()) != null)


static func is_a_thing(w: String) -> bool:
	return w.length() > 2 and w.length() <= 24 and _match("^[a-z][a-z '-]+$").search(w) != null and Gate.kind_words(w) \
			and _match("(?:tion|ment|ness|ity|ism|ing|ance|ence|ology|ics|ture|ship|spring|summer|autumn|winter|day|week|month|year|time|way|part|piece|people|person|amount|number|result|process|water|heat|air|step|method|technique|type|style|kind|trend|remain|good|whole|log|object|repertoire|product|form|example|use|work|name|term|guild|area|world|country|century|history|hobby|activity|craft|art|variety|range|group|set|size|shape|line|end|side|place|list|level|quality|skill|material|item|thing|model|pattern|design|device|tool|system|unit|image|collection|law|city|island|region|family|species|order|class|association|club|society|museum|festival|book|magazine|market|industry|company|child|man|woman|human|adult|hobbyist|artist|user|beginner|(?:gard|bak|keep|watch|read|play|mak|paint|writ|build|pott?|fold|knitt|flie|own|us|train|farm|teach|lov|design|sell|buy|travel|observ)e?n?er)$").search(w) == null


static func one_of(many: String) -> String:
	var w := many.strip_edges()
	if w.ends_with("ies") and w.length() > 5:
		return w.trim_suffix("ies") + "y"
	for end: String in ["shes", "ches", "sses", "xes", "oes"]:
		if w.ends_with(end):
			return w.trim_suffix("es")
	return w.trim_suffix("s") if w.length() > 3 and not w.ends_with("ss") and not w.ends_with("us") and not w.ends_with("is") else w


## The kinds of work in it, each once. A page that gives instructions is taken in its own order; one that only
## describes says things in any order, so there the usual one is used.
static func _steps_in(text: String, name: String) -> Array:
	var found := {}
	var count := {}
	var orders := 0
	var n := 0
	for s in Life.sentences(text):
		if s.length() < 8 or s.length() > 320 or not Gate.kind_words(s) or Gate.is_notice(s):
			continue
		var start := s.to_lower().trim_prefix("step ").lstrip("0123456789.):- ")
		for act: String in ACTS:
			for hit: RegExMatch in _match("(?i)\\b(?:%s)\\b" % ACTS[act].words).search_all(s):
				var word := hit.get_string().to_lower()
				if start.begins_with(word):
					orders += 1
				count[act] = count.get(act, 0) + 1
				if found.has(act) and (found[act].wait > 0.0 or not ACTS[act].has("wait")) and found[act].with != "":
					continue
				if name.contains(word) and not ACTS[act].has("wait") and found.size() > 0:
					continue # its own name, again
				n += 1
				var with := _object_of(s, hit.get_start(), hit.get_end())
				var step := {"act": act, "with": with if is_used_as_a_thing(with, text) else (found[act].with if found.has(act) else ""), "wait": 0.0, "because": s.left(200), "at": found[act].at if found.has(act) else n}
				if ACTS[act].has("wait"):
					step.wait = maxf(span_after(s), found[act].wait if found.has(act) else 0.0)
				found[act] = step
	# What a long page mentions only once is rarely part of how it's done.
	if text.length() > 1500 and orders < 3:
		var rare := found.keys().filter(func(act: String) -> bool: return count[act] < 2)
		for act: String in rare:
			if found.size() > 3:
				found.erase(act)
	var steps: Array = found.values()
	var in_order := orders >= 3
	steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: int = a.at if in_order else ACTS[a.act].rank * 100 + a.at
		var y: int = b.at if in_order else ACTS[b.act].rank * 100 + b.at
		return x < y)
	while steps.size() > MOST_STEPS: # it forgets one from the middle
		steps.remove_at(steps.size() / 2)
	for step: Dictionary in steps:
		step.erase("at")
		if ACTS[step.act].has("wait"):
			step.wait = here(step.wait if step.wait > 0.0 else ACTS[step.act].wait)
	return steps


## "the dough is kneaded": the dough. "knead the dough": the same.
static func _object_of(s: String, from: int, to: int) -> String:
	var before := _match("(?i)([a-z'-]{3,}) (?:is|are|was|were|be|being|can be|must be|should be)(?: then| usually| often| first| \\w+ly)?(?: \\w+ed,?)?(?: and| or|,)? $").search(s.left(from))
	if before and not _match("^(?:%s|it|they|which|who|there)$" % LITTLE).search(before.get_string(1).to_lower()) and before.get_string(1).length() <= 24:
		return before.get_string(1).to_lower()
	return _object_after(s, to)


## "knead the dough for ten minutes": the dough.
static func _object_after(s: String, from: int) -> String:
	var out := PackedStringArray()
	for word: RegExMatch in _match("[A-Za-z'-]+|[.,;:()]").search_all(s.substr(from, 60)):
		var w := word.get_string().to_lower()
		if w.length() < 2:
			break
		if _match("^(?:%s)$" % LITTLE).search(w):
			if not out.is_empty():
				break
			if w in ["the", "a", "an", "some", "your", "its", "their", "each", "all", "this", "these", "small", "large", "different", "two", "three"]:
				continue
			break
		if w.ends_with("ly") or w.ends_with("ing") or w.ends_with("ed"):
			break
		out.append(w)
		if out.size() == 2:
			break
	return " ".join(out) if " ".join(out).length() <= 24 else out[0].left(24)


## "for 40 minutes", "about two weeks", "overnight": in seconds, or 0.
static func span_after(s: String) -> float:
	if _match("(?i)\\bovernight\\b").search(s):
		return 36000.0
	var hit := _match("(?i)\\b(?:for|about|after|takes?|takes about|within|until|in|least|around|approximately|roughly|every|of) (?:(?:about|another|at least|up to|around|the first|approximately) )*(\\d+(?:\\.\\d+)?|one|two|three|four|five|six|seven|eight|nine|ten|twelve|a|an|a few|several)(?:\\s*(?:-|to|or) ?(?:\\d+|two|three|four|five|six))? ?(minute|hour|day|week|month|year)s?\\b").search(s)
	if hit == null:
		return 0.0
	var many := hit.get_string(1).to_lower()
	var n: float = Life.NUMBERS.get(many, {"a": 1, "an": 1, "a few": 3, "several": 4}.get(many, float(many)))
	return n * {"minute": 60.0, "hour": 3600.0, "day": 86400.0, "week": 604800.0, "month": 2592000.0, "year": 31536000.0}[hit.get_string(2).to_lower()]


## Time runs the same here for short things. Long waits get shorter, or nobody would ever see a tree.
static func here(seconds: float) -> float:
	seconds = maxf(seconds, 30.0)
	return seconds if seconds <= 600.0 else minf(600.0 * sqrt(seconds / 600.0), 72000.0)


## How it comes to be, in cubes: it grows, is put together from below, is cut out of a block, or starts as a lump.
static func way_of(kinds: Array) -> String:
	if kinds.has("grow") or kinds.has("dig") or kinds.has("feed"):
		return "grow"
	if kinds.has("mix") or kinds.has("heat") or (kinds.has("shape") and not kinds.has("join")):
		return "lump"
	if kinds.has("cut") and not kinds.has("join"):
		return "carve"
	return "build"


static func is_sound(c: Variant) -> bool:
	if not c is Dictionary or not c.get("name") is String or c.name.length() < 3 or c.name.length() > 40 or not c.get("from") is String or not c.get("makes") is String:
		return false
	if not c.get("steps") is Array or c.steps.size() < 2 or c.steps.size() > MOST_STEPS or not c.get("fate") in ["keep", "send", "share", "show"] or not c.get("way") in ["grow", "build", "carve", "lump"]:
		return false
	if not Gate.kind_words(c.name):
		return false
	for s: Variant in c.steps:
		if not s is Dictionary or not ACTS.has(s.get("act")) or not s.get("with") is String or s.with.length() > 30 or not s.get("because") is String or s.because.length() > 240:
			return false
		if not (s.get("wait") is float or s.get("wait") is int) or not is_finite(s.wait) or s.wait < 0.0 or s.wait > 80000.0:
			return false
	if not c.get("things") is Array or c.things.size() > 16 or not c.things.all(func(t: Variant) -> bool: return t is String and t.length() <= 24 and Gate.kind_words(t)):
		return false
	if c.has("needs") and not (c.needs is Dictionary and Life.needs_are_sound(c.needs.merged({"last": 0}))):
		return false
	return true


static func learn(card: Dictionary) -> bool:
	if not is_sound(card):
		return false
	if known.size() >= KEPT and not known.has(card.name):
		known.erase(known.keys()[0])
	known[card.name] = card
	return true


static func from_data(d: Variant) -> void:
	known = {}
	if d is Dictionary:
		for name: Variant in d:
			if is_sound(d[name]) and d[name].name == name and known.size() < KEPT:
				known[name] = d[name]


# --- What it looks like on the way --------------------------------------------------------------

## How far along it is, as one of four looks: 0 is where it starts, 3 is the thing itself.
static func look_at(step: int, steps: int) -> int:
	return clampi(floori(3.0 * step / maxf(steps, 1.0)), 0, 2) if step < steps else 3


## The thing at an earlier stage. Works for anything that has cubes.
static func form(last: Dictionary, way: String, look: int) -> Dictionary:
	if look >= 3:
		return last
	var d := Design.from_recipe(last)
	if d.problem != "" or d.cells.is_empty():
		return last
	var out := {}
	var size := d.size
	match way:
		"grow":
			out = _on_a_stalk(d, look, _greenest(last))
		"build":
			var upto := d.low.y + ceili(size.y * [0.2, 0.45, 0.75][look])
			for c: Vector3i in d.cells:
				if c.y < upto:
					out[c] = d.cells[c]
		"carve":
			if size.x * size.y * size.z > 5000:
				return form(last, "build", look)
			if look == 0:
				for x in size.x:
					for y in size.y:
						for z in size.z:
							out[d.low + Vector3i(x, y, z)] = 3
			else:
				out = d.cells.duplicate()
				for i in 3 - look:
					for c: Vector3i in out.keys():
						for to: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.FORWARD, Vector3i.BACK]:
							if not out.has(c + to):
								out[c + to] = 3
		"lump":
			if look == 2:
				out = d.scaled(0.85)
			else:
				var r := clampf(pow(d.cells.size() * 0.24, 1.0 / 3.0), 2.4, 6.0)
				var flat := 0.62 if look == 0 else 0.42
				var wide := r * (1.0 if look == 0 else 1.35)
				for x in range(-8, 9):
					for y in range(0, 12):
						for z in range(-8, 9):
							if Vector3(x / wide, (y - r * flat * 0.7) / (r * flat), z / wide).length() < 1.0 + 0.07 * sin(x * 1.7 + z * 2.3):
								out[Vector3i(x, y, z)] = 1 if (x * 3 + y * 5 + z * 7) % 11 < 2 else 0
	var recipe := Design.settled(out, str(last.name), last.get("colors", []))
	return recipe if not recipe.is_empty() else last


## Anything can sprout: first two leaves and a bud, then a small one hangs on, then a bigger one.
static func _on_a_stalk(d: Design, look: int, green: int) -> Dictionary:
	var out := {}
	var tall: int = mini([4, 5, 4][look], 28 - ceili(d.size.y * 0.8))
	for y in maxi(tall, 2):
		out[Vector3i(0, y, 0)] = green
	for leaf: Vector3i in [Vector3i(1, 1, 0), Vector3i(2, 2, 0), Vector3i(-1, 2, 0), Vector3i(-2, 3, 0)] if tall > 3 else [Vector3i(1, 1, 0), Vector3i(-1, 1, 0)]:
		out[leaf] = green
	out[Vector3i(1, 2, 0)] = green
	out[Vector3i(-1, 3, 0)] = green
	if look == 0:
		for c: Vector3i in [Vector3i.ZERO, Vector3i.UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			out[c + Vector3i(0, maxi(tall, 2), 0)] = 0 if c != Vector3i.UP else 1
		return out
	var small := d.scaled([0.0, 0.42, 0.72][look])
	# Its lowest cube nearest the middle sits right on the stalk.
	var foot := Vector3i(99, 99, 99)
	for c: Vector3i in small:
		if c.y == 0 and absi(c.x) + absi(c.z) < absi(foot.x) + absi(foot.z):
			foot = c
	for c: Vector3i in small:
		out[Vector3i(c.x - foot.x, c.y + maxi(tall, 2), c.z - foot.z)] = small[c]
	return out


## Which of its colors a stalk could have.
static func _greenest(recipe: Dictionary) -> int:
	var best := 0
	var top := -INF
	var colors := Design.colors_of(recipe)
	for i in colors.size():
		var much := colors[i].g - maxf(colors[i].r, colors[i].b)
		if much > top:
			top = much
			best = i
	return best


## Young things are paler and more of one color. What stood in the heat for too long is dark.
static func colors_for(last: Array, look: int, burnt := 0.0) -> Array:
	var sum := Color(0, 0, 0)
	for c: Variant in last:
		sum += Color(str(c)) / last.size()
	var pale := sum.lerp(Color("f0e2c4"), 0.45)
	return last.map(func(c: Variant) -> String:
		var out := Color(str(c)).lerp(pale, [0.75, 0.5, 0.25, 0.0][look])
		return out.lerp(Color("2c2233"), 0.75 * burnt).to_html(false))


# --- In words ------------------------------------------------------------------------------------

## "dig, water it and wait"
static func in_short(card: Dictionary) -> String:
	var w := PackedStringArray()
	for s: Dictionary in card.steps:
		w.append({"rest": "wait", "gather": "look for things", "join": "put it together", "send": "let it go", "grow": "let it grow", "pour": "water it", "show": "arrange it", "share": "share it"}.get(s.act, s.act + " it"))
	return ", ".join(w.slice(0, -1)) + (" and " if w.size() > 1 else "") + w[-1]


## What was just done, for the notebook: "I mixed the flour."
static func did(step: Dictionary, thing: String) -> String:
	var what: String = "the " + step.with if step.with != "" else thing
	match step.act:
		"gather": return "I looked for %s." % (step.with if step.with != "" else "everything it takes")
		"dig": return "I dug a place for %s." % what
		"watch": return "I watched %s for a long time." % what
		"rest": return "Now %s has to rest." % thing
		"grow": return "Now it has to grow. I can't help with that."
		"heat": return "I put %s in the warm." % what
	return "I %s %s." % [ACTS[step.act].did, what]


## For whoever stands in front of it.
static func told(item: Dictionary) -> PackedStringArray:
	var m: Dictionary = item.making
	var card: Dictionary = known.get(m.card, {})
	if card.is_empty():
		return PackedStringArray(["I don't remember how this goes on."])
	var out := PackedStringArray(["%s, step %d of %d." % [str(m.card).capitalize(), mini(int(m.step) + 1, card.steps.size()), card.steps.size()]])
	var left: float = m.until - now()
	if left > 0.0:
		out.append("It needs time. About %s more." % Life.span_words(maxf(snappedf(left, 60.0), 60.0)).replace("minute more", "a minute more"))
	elif m.step >= card.steps.size():
		out.append("Next: pick it up.")
	else:
		out.append("Next: %s." % ACTS[card.steps[mini(int(m.step), card.steps.size() - 1)].act].do.trim_suffix(" for").trim_suffix(" of"))
	return out


static func is_due(item: Dictionary) -> bool:
	return item.has("making") and now() >= item.making.until


static func making_is_sound(m: Variant) -> bool:
	if not m is Dictionary or not m.get("card") is String or not m.get("last") is Dictionary or not m.last.get("name") is String or not m.get("colors") is Array or m.colors.size() != 6:
		return false
	for key: String in ["step", "until", "since", "good", "burnt"]:
		if not (m.get(key) is float or m.get(key) is int) or not is_finite(m[key]):
			return false
	return m.step >= 0 and m.step <= MOST_STEPS
