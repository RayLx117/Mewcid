class_name Craze
extends RefCounted
## A special interest: one subject it can't stop coming back to. Nobody chooses it. It begins when something
## about one subject really struck it, a few times or once very hard: a page, a thing you gave it, something that
## turned out well. Then it reads on from page to page, one link deeper each time, and keeps what those pages
## truly said. The cat stays with one for a long time. The raccoon has a new one every other hour.

const LASTS := {"cat": 18000.0, "raccoon": 1500.0}   # seconds until it's half as strong
const TAKES := {"cat": 1.0, "raccoon": 0.6}          # how much has to happen until something gets hold of it
const MOST := {"cat": 10800.0, "raccoon": 2700.0}    # and seconds until it comes up for air
const KNOWS := {"cat": 24, "raccoon": 7}             # sentences it keeps
const FORGETS := 2400.0                              # seconds until something is only half as striking
const LINKS := 12
const READ := 60
const OLD := 6
const BORING := "(?i)^(about|help|contact|terms|privacy|policy|cookie|menu|home|main page|edit|talk|tools|settings|language|references?|jump|skip|citation|history|see all|more|next|previous|isbn|doi|archived|log ?in|sign|special|random|donate|current events|print|download|cite|what links|related changes|upload|permanent|page information|view|read|search|contents|category|categories|portal|template|wikipedia)\\b|\\bretrieved\\b|^[\\d\\W]+$"
const EMPTY_WORDS := "about after again also although among another around because become been before being between both called common could different does during each either especially even every first form found from have into just known large later like long made make many more most much name names number often only other over part people same several should since small some such than that their them then there these they thing things this those three through time today under until used using usually very well were what when where which while will with within without would year years your"

var now := {}                 # what it is into: see _begin()
var old: Array = []           # what it was into once, the latest first
var struck := {}              # name -> {"much", "at", "why"}
var seeking := ""             # the page it is on its way to for this
var hoped := 0.5              # how good it thinks that page will be

var _m: CatMind
var _told := {}               # the detail it said last


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


func of() -> String:
	return now.get("of", "")


func heat() -> float:
	return now.get("heat", 0.0)


# --- How it begins and ends ----------------------------------------------------------------

## Something about a subject got to it. why: what that was, in its own words.
func strike(name: String, much: float, why: String) -> void:
	if name.length() < 3 or name.length() > 44 or much <= 0.0 or not Gate.kind_words(name):
		return
	if name == of() or is_about_it(name): # part of the same thing
		now.heat = minf(now.heat + much * 0.2, 1.0)
		return
	var s: Dictionary = struck.get(name, {"much": 0.0, "at": _f().age, "why": why})
	s.much = s.much * pow(0.5, maxf(_f().age - s.at, 0.0) / FORGETS) + much
	s.at = _f().age
	s.why = why
	struck[name] = s
	if struck.size() > 14:
		var least: String = struck.keys()[0]
		for n: String in struck:
			if struck[n].much < struck[least].much:
				least = n
		struck.erase(least)
	# Something it once loved needs less. Something it is in the middle of holds on.
	var takes: float = TAKES[_m.whose] * (1.0 + (2.0 if _m.whose == "cat" else 0.8) * heat())
	if s.much * (1.8 if _find(name) >= 0 else 1.0) >= takes:
		_begin(name, why)


func _find(name: String) -> int:
	for i in old.size():
		if old[i].of == name:
			return i
	return -1


func _begin(name: String, why: String) -> void:
	_let_go()
	struck.erase(name)
	var f := _f()
	var all := Feelings.plural(name)
	var before := _find(name)
	if before >= 0:
		now = old[before]
		old.remove_at(before)
		now.heat = 0.8
		now.age = 0.0
		now.times = int(now.times) + 1
		f.feel("an old interest came back", {"joy": 0.2, "calm": 0.12, "interest": 0.2}, "%s again. I still know %s. It's like somebody came home." % [Senses._first(all), "all of it" if now.knows.size() > 2 else "it"] if _m.whose == "cat" else "%s! I forgot about %s. Hello again." % [Senses._first(all), all])
	else:
		now = {"of": name, "why": why, "heat": 0.8, "since": f.age, "depth": 0, "times": 1, "knows": [], "next": [], "read": [], "words": {}, "asked": []}
		f.feel("something got hold of it", {"interest": 0.25, "joy": 0.08}, ("It began when %s. Now it's %s. I want to know everything.|It's about %s now. I don't know why it's this and not something else. %s, that's all that happened." % [why, all, all, Senses._first(why)]) if _m.whose == "cat" else "%s! Why did nobody tell me about %s? I need all of it. Today." % [Senses._first(all), all])
	var s := f._meet(name)
	s.interest = maxf(s.interest, 0.7)
	_tell_its_head()
	_m.quirks.perform([{"m": "hop", "n": 2}, {"m": "turn", "n": 1}])


func _let_go() -> void:
	if now.is_empty():
		return
	now.heat = 0.0
	now.next = now.next.slice(0, 6)
	old.push_front(now)
	old = old.slice(0, OLD)
	now = {}
	seeking = ""
	_tell_its_head()


## Something that came up while it read about this, for the next one. Now and then there is none, and the dice decide.
func _next_door() -> String:
	if _m._rng.randf() < 0.45:
		return ""
	for l: Array in now.next:
		var words: String = l[1].strip_edges()
		if words.length() > 3 and words.length() < 40 and not is_about_it(words) and Gate.kind_words(words) and not Surfing._word_in(BORING, words) and not _f().is_resting(words):
			return words
	return ""


## Somebody told it something about it.
func hears(about: String, said: String) -> void:
	if now.is_empty() or not (is_about_it(about) or now.of.containsn(about)):
		return
	if not _keep_what_it_says(now.of, said).is_empty():
		now.heat = minf(now.heat + 0.08, 1.0)
		_tell_its_head()


## So the thinking model knows, too.
func _tell_its_head() -> void:
	_f().into = of()
	_f().into_says = now.knows[-1].says if not now.get("knows", []).is_empty() else ""


## It cools by itself. Whatever it still finds out keeps it warm.
func cool(delta: float) -> void:
	if now.is_empty():
		return
	now.heat *= pow(0.5, delta / LASTS[_m.whose])
	now.age = now.get("age", 0.0) + delta
	if now.age > MOST[_m.whose] * (1.0 + 0.4 * _f().who.patient): # nobody stays in one hole forever
		var last: String = now.of
		_f().write("I came out of %s today. It was dark and full of things. I know %d of them.|I know where %s is now. I can always go back." % [Feelings.plural(last), now.knows.size(), Feelings.plural(last)])
		var on := _next_door()
		_let_go()
		_f().has_enough(last)
		if on != "": # one thing leads to another
			_f().takes_up(on, 0.75)
			strike(on, 0.7, "I read about %s, and there it was" % Feelings.plural(last))
		return
	var s := _f()._meet(now.of)
	s.interest = maxf(s.interest, 0.3 + 0.35 * now.heat)
	if now.heat < 0.2:
		var all := Feelings.plural(now.of)
		_f().write("I didn't think about %s all day. I only noticed that now.|%s got quiet. I still like them. It's a different kind of liking." % [all, Senses._first(all)] if _m.whose == "cat" else "I'm done with %s. What else is there?|%s? That was hours ago." % [all, Senses._first(all)])
		_let_go()


# --- Reading on ----------------------------------------------------------------------------

func _main_word() -> String:
	var best := ""
	for w: String in now.of.to_lower().split(" ", false):
		if w.length() > best.length():
			best = w
	return best


## How much a page has to do with it, 0 to 1. A page like that can hardly be boring.
func pull_of(page: Page) -> float:
	if now.is_empty():
		return 0.0
	var word := _main_word()
	if seeking != "" and Surfing.page_key(page.address) == seeking:
		return 1.0
	if (page.title + " " + page.about).containsn(word):
		return 0.8
	return 0.4 if page.all_text().left(3000).countn(word) > 1 else 0.0


func likes(page: Page) -> float:
	return 0.35 * pull_of(page) * heat()


## What it goes to the computer for now: the next page, or words to look for. "" if nothing is left.
func next_errand() -> String:
	seeking = ""
	if now.is_empty():
		return ""
	while not now.next.is_empty():
		var link: Array = now.next.pop_front()
		if not now.read.has(Surfing.page_key(link[0])) and _m._world.web.may_go(link[0]):
			seeking = Surfing.page_key(link[0])
			hoped = clampf(0.35 + 0.5 * link[2], 0.2, 0.95)
			return link[0]
	# No way on from the pages it knows. It asks for the subject itself first, then together with a word it kept meeting there.
	hoped = 0.6
	var ways := [now.of]
	var words: Array = now.words.keys()
	words.sort_custom(func(a: String, b: String) -> bool: return now.words[a] > now.words[b])
	for w: String in words:
		ways.append(now.of + " " + w)
	for w: String in ways:
		if not now.asked.has(w):
			now.asked.append(w)
			now.asked = now.asked.slice(-24)
			return w
	return ""


func has_more() -> bool:
	return not now.is_empty() and (not now.next.is_empty() or now.asked.is_empty() or now.words.keys().any(func(w: String) -> bool: return not now.asked.has(now.of + " " + w)))


## It has just read a page. name: what it is about, if it can picture that.
func read(page: Page, said: String, liking: float, name: String) -> void:
	var title := Surfing.short_title(page.title)
	var key := Surfing.page_key(page.address)
	if liking > 0.55 and not Surfing.is_an_address(title):
		var what := name if name != "" else Surfing.in_plain_letters(title, page.about, said)
		strike(what, (liking - 0.4) * 1.3, "I read \"%s\"" % title)
	if now.is_empty():
		return
	var pull := pull_of(page)
	var sought := key == seeking
	if sought:
		seeking = ""
	if pull < 0.3 or now.read.has(key):
		return
	now.read.append(key)
	now.read = now.read.slice(-READ)
	now.depth = int(now.depth) + 1
	var new := _keep_what_it_says(title, said)
	_keep_links(page, said)
	var f := _f()
	if sought:
		_m.quirks.compare("page", hoped, liking, "\"%s\"" % title)
	if new.is_empty():
		now.heat = maxf(now.heat - 0.04, 0.05) # it knew all that
		return
	_tell_its_head()
	now.heat = minf(now.heat + (0.12 if _m.whose == "cat" else 0.05) / (1.0 + now.depth / 14.0) * minf(new.size(), 3.0), 1.0)
	var all := Feelings.plural(now.of)
	f.feel("it found out more about %s" % all, {"interest": 0.14, "joy": 0.1, "calm": 0.06},
			"I read page %d about %s. \"%s\" I didn't know that this morning.|\"%s\" That was on page %d about %s." % [int(now.depth), all, new[0], new[0], int(now.depth), all] if _m.senses.ready_for("wrote what it knows", 400.0) else "")
	_m.quirks.perform([{"m": "tilt", "n": 1}, {"m": "hop", "n": 1}])


## True sentences about it, as they stood there. Returns the new ones.
func _keep_what_it_says(title: String, said: String) -> Array:
	var word := _main_word()
	var own := title.containsn(word)
	var new := []
	for line in Life.sentences(said.left(24000)):
		if line.length() < 24 or line.length() > 190 or not line.right(1) in [".", "!"] or line.left(1) != line.left(1).to_upper():
			continue
		if not line.containsn(word) and not (own and line.begins_with("They ")): # "They" on a page called after it
			continue
		if Gate.is_notice(line) or not Gate.kind_words(line) or Surfing._word_in("(?i)\\b(?:you|your|we|our|click|i|my)\\b|https?:|www\\.|[{}<>_|\\\\]", line):
			continue
		var plain := Gate.plain(line).strip_edges()
		if plain.length() < 20 or now.knows.any(func(k: Dictionary) -> bool: return k.says == plain) or new.has(plain):
			continue
		new.append(plain)
		for w in RegEx.create_from_string("[a-z]{5,14}").search_all(plain.to_lower()):
			var one := w.get_string()
			if one != word and one != word + "s" and not (" " + EMPTY_WORDS + " ").contains(" " + one + " "):
				now.words[one] = int(now.words.get(one, 0)) + 1
		if new.size() >= (5 if _m.whose == "cat" else 2):
			break
	for s: String in new:
		now.knows.append({"says": s, "from": title, "told": false})
	while now.knows.size() > KNOWS[_m.whose]: # what it has told already goes first
		var out := 0
		for i in now.knows.size():
			if now.knows[i].told:
				out = i
				break
		now.knows.remove_at(out)
	if now.words.size() > 40:
		var words: Array = now.words.keys()
		words.sort_custom(func(a: String, b: String) -> bool: return now.words[a] > now.words[b])
		for w: String in words.slice(30):
			now.words.erase(w)
	return new


## Where one could go from here.
func _keep_links(page: Page, said: String) -> void:
	var word := _main_word()
	var here := Surfing.page_key(page.address)
	var web := _m._world.web
	for t in page.things:
		if t.kind != "link" or t.ad or t.words.length() < 3 or t.words.length() > 48 or not Gate.kind_words(t.words) or Surfing._word_in(BORING, t.words.strip_edges()):
			continue
		var key := Surfing.page_key(t.to)
		if key == here or now.read.has(key) or now.next.any(func(l: Array) -> bool: return Surfing.page_key(l[0]) == key) or not web.may_go(t.to):
			continue
		var pull := _m._rng.randf() * 0.35
		var low: String = t.words.to_lower()
		pull += 0.45 * float(low.contains(word))
		for w in low.split(" ", false):
			pull += minf(0.12 * now.words.get(w, 0), 0.3)
		pull += 0.15 * float(said.contains(t.words))
		now.next.append([t.to, Gate.plain(t.words).left(48), snappedf(minf(pull, 1.0), 0.01)])
	now.next.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	now.next = now.next.slice(0, LINKS)


# --- What it does with it ------------------------------------------------------------------

func is_about_it(words: String) -> bool:
	return not now.is_empty() and words.containsn(_main_word())


## Something else it has on its mind, to put together with this.
func other_thing() -> String:
	var names := _f().subjects.keys().filter(func(n: String) -> bool: return n != of() and Cards.can_make(n))
	names.sort_custom(func(a: String, b: String) -> bool: return _f().subjects[a].interest > _f().subjects[b].interest)
	return names[int(minf(names.size(), 8) * _m._rng.randf())] if not names.is_empty() else ""


## Something it knows, hasn't told anyone, and can say. {} if there's nothing.
func something_to_tell() -> Dictionary:
	for i in range(now.get("knows", []).size() - 1, -1, -1):
		var k: Dictionary = now.knows[i]
		if not k.told and k.says.length() < 88 and Talking.sayable(k.says).length() >= k.says.length() - 3:
			return k
	return {}


func tell() -> String:
	_told = something_to_tell()
	if _told.is_empty():
		return ""
	_told.told = true
	return Talking.sayable(_told.says)


## Somebody listened. Or didn't.
func was_heard(yes: bool) -> void:
	if not now.is_empty():
		now.heat = clampf(now.heat + (0.1 if yes else -0.03), 0.0, 1.0)


## Everything is a bit like it, if you look long enough. Says what is really alike, if something is.
func seen_in(item: Dictionary) -> String:
	if now.is_empty() or not item.has("recipe") or World.name_of(item) == now.of:
		return ""
	var name := World.name_of(item)
	var it := Feelings.the(name)
	var colors: Array = Cards.of(now.of).get("colors", Cards.scraps_of(now.of).get("paints", []))
	if colors.size() >= 3 and item.has("colors") and Order._alike("color", item, {"colors": colors}) > 0.72:
		return "%s has the colors of %s. I'm not looking for that. It just does." % [Senses._first(it), Feelings.a(now.of)]
	for tag: String in Cards.tags_of(now.of):
		if Cards.tags_of(name).has(tag):
			return "%s and %s would know each other. They're from the same kind of place." % [Senses._first(it), Feelings.a(now.of)]
	return "If I look at %s for long enough, there's %s in it.|I looked at %s. I was thinking about %s." % [it, Feelings.a(now.of), it, Feelings.plural(now.of)]


## Whatever it makes gets a bit of it.
func dress(item: Dictionary) -> void:
	if now.is_empty() or not item.has("recipe") or item.has("map") or item.has("against") or item.has("for_you"):
		return
	if World.name_of(item) == now.of:
		item.nod = now.of
		if not now.knows.is_empty():
			item.why = "%s I read this: \"%s\"" % [item.get("why", ""), now.knows[-1].says]
		return
	var colors: Array = Cards.of(now.of).get("colors", Cards.scraps_of(now.of).get("paints", []))
	if colors.size() < 3 or not item.get("colors") is Array or item.colors.size() < 4 or _m._rng.randf() > 0.2 + 0.4 * now.heat:
		return
	for i in [1, 3]:
		item.colors[i] = str(colors[i % colors.size()])
	item.nod = now.of
	item.why = "%s There's a bit of %s in it. There is in everything." % [item.get("why", ""), Feelings.a(now.of)]


## An idea in which it meets something else it has on its mind.
func idea_with(name: String, what := "piece") -> Dictionary:
	if now.is_empty() or name == "" or name == now.of or not Vision.can_be_used(now.of) or not Vision.can_be_used(name):
		return {}
	var hows := Vision.HOWS.keys().filter(func(h: String) -> bool: return Vision.HOWS[h].two)
	var v := {"base": name, "with": now.of, "how": hows[_m._rng.randi() % hows.size()]}
	return {"vision": v, "why": "I can't stop thinking about %s." % Feelings.plural(now.of), "what": what} if Vision.is_sound(v) else {}


# --- In its notebook, and saved --------------------------------------------------------------

func told() -> PackedStringArray:
	var out := PackedStringArray()
	if not now.is_empty():
		var all := Feelings.plural(now.of)
		if now.knows.is_empty():
			out.append("%s. I don't know anything about it yet. I'm going to." % Senses._first(all))
		else:
			out.append("What I know about %s (%d things, from %d pages). The newest: \"%s\"" % [all, now.knows.size(), int(now.depth), now.knows[-1].says])
	elif not old.is_empty():
		out.append("It used to be %s." % Feelings.plural(old[0].of))
	return out


func to_data() -> Dictionary:
	return {"now": now.duplicate(true), "old": old.duplicate(true), "struck": struck.duplicate(true)}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	now = _sound(d.get("now"))
	_tell_its_head.call_deferred() # its feelings may come later
	if d.get("old") is Array:
		for o: Variant in d.old.slice(0, OLD):
			var one := _sound(o)
			if not one.is_empty() and one.of != of() and _find(one.of) < 0:
				old.append(one)
	if d.get("struck") is Dictionary:
		for n: Variant in d.struck.keys().slice(0, 14):
			var s: Variant = d.struck[n]
			if n is String and n.length() < 45 and Gate.kind_words(n) and s is Dictionary and Quirks.number(s, "much") and Quirks.number(s, "at") and s.get("why") is String:
				struck[n] = {"much": clampf(s.much, 0.0, 3.0), "at": s.at, "why": s.why.left(160)}


## One of them as it should be, or {}.
static func _sound(c: Variant) -> Dictionary:
	if not c is Dictionary or not c.get("of") is String or c.of.length() < 3 or c.of.length() > 44 or not Gate.kind_words(c.of) or not Quirks.number(c, "heat"):
		return {}
	var out := {"of": c.of, "why": str(c.get("why", "")).left(160), "heat": clampf(c.heat, 0.0, 1.0), "knows": [], "next": [], "read": [], "words": {}, "asked": []}
	for key: String in ["since", "depth", "times", "age"]:
		out[key] = maxf(c[key], 0.0) if Quirks.number(c, key) else 0.0
	if c.get("knows") is Array:
		for k: Variant in c.knows.slice(-24):
			if k is Dictionary and k.get("says") is String and k.says.length() < 200 and Gate.kind_words(k.says):
				out.knows.append({"says": Gate.plain(k.says), "from": Gate.plain(str(k.get("from", ""))).left(48), "told": k.get("told") == true})
	if c.get("next") is Array:
		for l: Variant in c.next.slice(0, LINKS):
			if l is Array and l.size() == 3 and l[0] is String and l[0].begins_with("https://") and l[0].length() < 1000 and l[1] is String and (l[2] is float or l[2] is int):
				out.next.append([l[0], l[1].left(48), clampf(l[2], 0.0, 1.0)])
	for key: String in ["read", "asked"]:
		if c.get(key) is Array:
			out[key] = c[key].filter(func(v: Variant) -> bool: return v is String and v.length() < 1000).slice(-READ)
	if c.get("words") is Dictionary:
		for w: Variant in c.words.keys().slice(0, 40):
			if w is String and w.length() < 15 and w.is_valid_ascii_identifier() and Quirks.number(c.words, w):
				out.words[w] = clampf(c.words[w], 0.0, 99.0)
	return out
