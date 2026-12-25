class_name Roller
extends Node
## Where every interest begins. Dice are rolled, and whatever the internet has there is what comes out: something people do,
## a thing they use, eat, play or build, something the whole internet was crazy about for a while. Nobody chose it beforehand,
## and there is no list of it in this game: only of the big drawers out there it reaches into, blindly, with a random hand.
##
## A page picked from all pages is nearly always about somebody or some place nobody ever heard of. So a thing only counts if
## people all over the world wrote about it, each in their own language. How many did that is how well known it is.

signal rolled(one: Dictionary)

const VITAL := "Wikipedia level-5 vital articles in " # what the people who write the encyclopedia say everybody should know about
## [how often, the drawer, in how many languages there must be something about it, is it so big that the hand needs a place to go in]
## "memes of" is one drawer for each year there has been.
const DRAWERS := [
	[4.5, VITAL + "Everyday life", 28, true],
	[2.6, VITAL + "Technology", 32, true],
	[0.9, VITAL + "Arts", 45, true],
	[1.0, VITAL + "Biology and health sciences", 60, true],
	[0.7, VITAL + "Physical sciences", 60, true],
	[3.2, "Hobbies", 14, false],
	[1.4, "Internet memes", 5, false],
	[0.8, "Internet challenges", 3, false],
	[0.7, "Internet aesthetics", 3, false],
	[0.6, "Viral videos", 6, false],
]
const NOT_IN_THERE := "(?i)4chan|politic|magazine|organi[sz]ation|stubs|\\bpeople\\b|stocks|coins"
const TODAY := 1.6              # how often it's what the whole world looks at on one day
const AT_ONCE := 20             # how many it asks about at once
const NAMED := 70               # languages, for what has a name of its own, like a tower everybody knows
const TRIES := 5
const KEPT := 40
## Where a page that isn't about anything ends up, for any of these places.
const EMPTY := "(?i)^(?:list of|lists of|index of|outline of|glossary of|timeline of|history of|category:|template:|wikipedia:|portal:|file:|draft:|module:|untitled|unknown|\\(?untitled)|disambiguation|^\\d+$|^Q\\d+$|\\b(?:1[0-9]|20)\\d\\d\\b"
const NOT_SAYING := "(?i)topics referred to by the same term|wikimedia (?:disambiguation|template|category|list)|scientific article|scholarly article|wikinews article|^(?:human|family name|given name|male given name|female given name)$"
## Somebody, some place, some firm, something to watch or listen to once, something that hurts. Nothing to be into, for somebody in a world of blocks.
const NOT_FOR_THEM := "(?i)\\bborn\\b|\\(\\d{3,4}\\s?[–-]|\\bdied\\b|\\b(?:singers?|actors?|actress|politicians?|footballers?|cricketers?|golfer|boxer|rappers?|songwriters?|composers?|novelists?|poets?|youtubers?|streamers?|influencers?|personality|businessman|businesswoman|entrepreneur|president|prime minister|monarch|king of|queen of|emperor|murderer|criminal)\\b" \
	+ "|\\b(?:football|basketball|baseball|tennis|hockey|rugby|cricket|chess) (?:player|club|team|season|league)|\\b(?:capital|city|town|village|municipality|suburb|neighbou?rhood|county|province|district|commune|parish|region|country|sovereign state|island|river|lake|mountain|street|airport|university|school|hospital) (?:in|of|and|on|near)\\b|\\bU\\.?S\\.? state\\b" \
	+ "|\\b(?:films?|movie|television|tv|web|anime|manga|drama) ?(?:series|show|program(?:me)?|season|episode|sitcom|by|directed)\\b|\\b\\d{4} (?:\\w+ )*(?:film|movie|series|song|single|album|novel|book)\\b|\\b(?:song|single|album|novel|episode|soundtrack|mixtape) (?:by|of|from)\\b" \
	+ "|\\b(?:company|corporation|conglomerate|manufacturer|retailer|airline|(?:restaurant|store|hotel) chain|bank|agency|organi[sz]ation|association|federation|political party|terrorist|religious|rock band|pop group|girl group|boy band|music group|magazine|newspaper)\\b|\\b(?:medical|disease|disorder|syndrome|infection|cancer|injury|drug|medication|opioid|surgery|sexual|human reproductive|crime|weapon|war|battle|attack|massacre|disaster|pandemic|genocide|racis[mt]|hate|hoax about|supremac\\w+|antisemit\\w+|conspiracy|far-right|alt-right|extremis[mt])\\b"

## Automatic checks never ask the internet: this answers for it.
static var pretend: Callable

var services: Services
var last: Array[Dictionary] = []    # what came out, the newest first: {"number", "name", "is", "to", "by", "at"}

var _more: Array[Dictionary] = []   # came out of the same drawer, and nobody has seen them
var _rng := RandomNumberGenerator.new()


## done gets {"number", "name", "is", "to"}, or {} if the internet had nothing to say.
func roll(who: String, done: Callable) -> void:
	_throw(who, TRIES, done)


## For somebody with a trade: a few things out of a drawer about that, or out of a smaller one inside of it, so it's another corner
## of it every time. done gets their names, maybe none. named: how well known something has to be that has a name of its own.
func a_few_of(drawers: Array, languages: int, done: Callable, named := NAMED, deeper := 2) -> void:
	if pretend.is_valid() or services == null or drawers.is_empty():
		done.call([])
		return
	services.ask("roll_drawer", str(drawers[_rng.randi() % drawers.size()]) + "\n", func(got: Dictionary) -> void:
		var names: Array = got.get("names", []).filter(func(n: String) -> bool: return is_something({"name": n, "is": ""}))
		_shuffle(names)
		var inside: Array = got.get("drawers", []).filter(func(d: String) -> bool: return not Surfing._word_in(NOT_IN_THERE, d) and Gate.kind_words(d))
		if deeper > 0 and not inside.is_empty() and (names.size() < 4 or _rng.randf() < 0.45):
			a_few_of([inside[_rng.randi() % inside.size()]], languages, func(found: Array) -> void: done.call(found if not found.is_empty() else names.slice(0, 3).filter(func(n: String) -> bool: return not has_own_name(n))), named, deeper - 1)
			return
		if names.is_empty():
			done.call([])
			return
		services.ask("roll_known", "|".join(names.slice(0, AT_ONCE)), func(known: Dictionary) -> void:
			done.call(known.get("found", []).filter(func(o: Dictionary) -> bool: return is_something(o) and is_known(o, languages, named)).map(func(o: Dictionary) -> String: return o.name))))


func _throw(who: String, tries: int, done: Callable) -> void:
	while not _more.is_empty():
		var one: Dictionary = _more.pop_back()
		if not was_here(one.name):
			_give(who, one, done)
			return
	if pretend.is_valid():
		var one: Dictionary = pretend.call()
		if one.is_empty():
			done.call(one)
		else:
			_give(who, one, done)
		return
	if tries <= 0 or services == null:
		done.call({})
		return
	var drawer := a_drawer(_rng)
	if drawer.is_empty():
		services.ask("roll_day", a_day(_rng), func(got: Dictionary) -> void:
			_keep_good(got.get("found", []))
			_after(who, tries, done))
	else:
		_open(drawer, drawer[1], who, tries, done)


## Reaches in, and asks about a few of the things it got hold of. In there may be smaller drawers: then one of those.
func _open(drawer: Array, name: String, who: String, tries: int, done: Callable) -> void:
	services.ask("roll_drawer", name + "\n" + (letters(_rng) if drawer[3] else ""), func(got: Dictionary) -> void:
		var names: Array = got.get("names", [])
		var inside: Array = got.get("drawers", []).filter(func(d: String) -> bool: return not Surfing._word_in(NOT_IN_THERE, d) and Gate.kind_words(d))
		if name == drawer[1] and not inside.is_empty() and _rng.randf() < (0.8 if drawer[2] > 5 else 0.3):
			_open(drawer, inside[_rng.randi() % inside.size()], who, tries, done)
			return
		names = names.filter(func(n: String) -> bool: return is_something({"name": n, "is": ""}) and not was_here(n))
		_shuffle(names)
		names = names.slice(0, AT_ONCE)
		if names.is_empty():
			_throw(who, tries - 1, done)
			return
		services.ask("roll_known", "|".join(names), func(known: Dictionary) -> void:
			if known.is_empty() and drawer[3]: # nobody could say. Then what has no name of its own, that is something at least
				_keep_good(names.filter(func(n: String) -> bool: return not has_own_name(n)).map(func(n: String) -> Dictionary: return _one(str(absi(n.hash())), n, "", page_of(n))))
			_keep_good(known.get("found", []).filter(func(o: Dictionary) -> bool: return is_known(o, drawer[2])))
			_after(who, tries, done)))


func _keep_good(all: Array) -> void:
	for one: Dictionary in all:
		if is_something(one) and not was_here(one.name):
			one.erase("known")
			_more.append(one)


func _after(who: String, tries: int, done: Callable) -> void:
	_shuffle(_more)
	if _more.size() > 6: # not everything from the same drawer
		_more.resize(6)
	_throw(who, tries - 1, done)


func _give(who: String, one: Dictionary, done: Callable) -> void:
	last.push_front(one.merged({"by": who, "at": Time.get_unix_time_from_system()}))
	if last.size() > KEPT:
		last.resize(KEPT)
	if done.is_valid():
		done.call(one)
	rolled.emit(last[0])


## Which drawer this time, or none: then it's about a day.
static func a_drawer(rng: RandomNumberGenerator) -> Array:
	var sum := TODAY
	for d: Array in DRAWERS:
		sum += d[0]
	var r := rng.randf() * sum
	for d: Array in DRAWERS:
		r -= d[0]
		if r <= 0.0:
			return d
	return []


## Where the hand goes in, in a drawer that is sorted by name.
static func letters(rng: RandomNumberGenerator) -> String:
	const FIRST := "aabbbbccccccddeeffgghhiijkllmmmmnooppppppqrrsssssssstttttuvwwwyz"
	return FIRST[rng.randi() % FIRST.length()] + "aaeehiiloorruy"[rng.randi() % 14]


## One of all the days since somebody began to count. As often as not it's yesterday.
static func a_day(rng: RandomNumberGenerator) -> String:
	var first := int(Time.get_unix_time_from_datetime_string("2017-01-01T12:00:00") / 86400.0)
	var today := Days.day_number() - Days.ahead
	var day := today - 1 if rng.randf() < 0.5 else rng.randi_range(first, today - 1)
	return Time.get_date_string_from_unix_time(day * 86400 + 43200).replace("-", "/")


## When nobody answers our questions: a page that throws the dice for one of the smaller drawers itself.
static func somewhere(rng: RandomNumberGenerator) -> String:
	var small := DRAWERS.filter(func(d: Array) -> bool: return not d[3])
	return Web.DICE + str(small[rng.randi() % small.size()][1]).replace(" ", "_")


## What somebody types isn't what a thing is called.
const A_SEARCH := "(?i)\\b(?:for (?:two|beginners|kids|children|adults|sale|free)|near me|to play|step by step|at home)\\b|^(?:how|why|when|where|which) "


static func is_something(one: Dictionary) -> bool:
	return one.name.length() > 2 and one.name.length() < 60 and not Surfing._word_in(EMPTY, one.name) and not Surfing._word_in(A_SEARCH, one.name) and not Surfing._word_in(NOT_SAYING, one.get("is", "")) \
		and not Surfing._word_in(NOT_FOR_THEM, one.get("is", "")) and Gate.kind_words(one.name + ". " + one.get("is", "")) and Surfing._word_in("(?i)[a-z]{2}", one.name)


## Did enough people write about it? "Glass harmonica" is a kind of thing. "Eiffel Tower" is the name of one, that has to be a famous one.
static func is_known(one: Dictionary, languages: int, named := NAMED) -> bool:
	return one.get("known", 0) >= (named if has_own_name(one.name) and languages > 6 else languages)


static func has_own_name(name: String) -> bool:
	var at := name.find(" ")
	while at >= 0 and at + 1 < name.length():
		var c := name[at + 1]
		if c != c.to_lower():
			return true
		at = name.find(" ", at + 1)
	return false


static func page_of(name: String) -> String:
	return "https://en.wikipedia.org/wiki/" + name.replace(" ", "_").uri_encode()


func was_here(name: String) -> bool:
	return last.any(func(l: Dictionary) -> bool: return l.name == name)


func _shuffle(all: Array) -> void:
	for i in range(all.size() - 1, 0, -1):
		var k := _rng.randi_range(0, i)
		var was: Variant = all[i]
		all[i] = all[k]
		all[k] = was


# --- What the places answer ----------------------------------------------------------------

static func read(need: String, said: Variant) -> Dictionary:
	var out := []
	match need:
		"roll_drawer":
			var names := []
			var drawers := []
			for p in Services._list(Services._dict(said, "query"), "categorymembers"):
				var t: Variant = p.get("title")
				if not t is String or t.length() > 90:
					continue
				if p.get("ns") == 14.0:
					drawers.append(t.trim_prefix("Category:"))
				elif p.get("ns") in [0.0, 1.0]: # the big drawers hold the pages where people talk about them
					names.append(t.trim_prefix("Talk:"))
			return {"names": names, "drawers": drawers} if not names.is_empty() or not drawers.is_empty() else {}
		"roll_known":
			for q: Variant in Services._dict(said, "entities").values():
				if not q is Dictionary or not q.get("id") is String:
					continue
				var in_words := Services._dict(q, "sitelinks")
				var title: Variant = Services._dict(in_words, "enwiki").get("title")
				var one := _one(q.id, title, Services._dict(Services._dict(q, "descriptions"), "en").get("value"), page_of(title) if title is String else "")
				if not one.is_empty():
					one.known = in_words.keys().filter(func(k: Variant) -> bool: return str(k).ends_with("wiki")).size()
				out.append(one)
		"roll_day":
			var n := 0
			for group: Array in [[Services._list(Services._dict(said, "mostread"), "articles"), ""], [Services._list(said, "news"), "links"], [Services._list(said, "onthisday"), "pages"]]:
				for a: Dictionary in group[0]:
					for p: Variant in ([a] if group[1] == "" else Services._list(a, group[1])):
						n += 1
						out.append(_one(n, Services._dict(p, "titles").get("normalized"), p.get("description"), str(Services._dict(Services._dict(p, "content_urls"), "desktop").get("page", ""))))
	out = out.filter(func(o: Dictionary) -> bool: return not o.is_empty())
	return {"found": out} if not out.is_empty() else {}


static func _one(number: Variant, name: Variant, what: Variant, to: String) -> Dictionary:
	if not name is String or not (number is String or number is float or number is int):
		return {}
	var called := Services.words(name.replace("(", ", ").replace(")", ""), 80).replace(" , ", ", ").strip_edges()
	called = Surfing.in_plain_letters(called, what if what is String else "", "")
	return {"number": number.left(16) if number is String else str(int(number)), "name": called, "is": Services.words(what, 110), "to": to if to.begins_with("https://") and to.length() < 600 else ""}


# --- Saving --------------------------------------------------------------------------------

func to_data() -> Array:
	return last.duplicate(true)


func from_data(d: Variant) -> void:
	last = []
	_more = []
	for one: Variant in d if d is Array else []:
		if one is Dictionary and ["number", "name", "is", "to", "by"].all(func(k: String) -> bool: return one.get(k) is String) and one.get("at") is float and last.size() < KEPT and Gate.kind_words(one.name):
			last.append(one)
