class_name Roller
extends Node
## Where every interest begins. A big number is rolled, and whatever the internet has under that number is what comes out:
## a page of the big encyclopedia, a thing in a museum, a book, a living being somebody just saw, something the world looked at
## on one day. Nobody chose it beforehand, and there is no list of it in this game. All that is written here is how high
## the numbers go in each of these places, and most numbers there have something behind them that nobody ever wondered about.

signal rolled(one: Dictionary)

## [how often, the question (see services.gd), how high its numbers go, how many are asked for at once]
const WHEELS := [
	[10.0, "roll_page", 82000000, 50],
	[4.0, "roll_item", 138000000, 50],
	[1.6, "roll_alive", 330000000, 30],
	[1.2, "roll_made", 910000, 1],
	[1.2, "roll_book", 40000000, 1],
	[2.0, "roll_day", 0, 1],
]
const TRIES := 4
const KEPT := 40
## Where a page that isn't about anything ends up, for any of these places.
const EMPTY := "(?i)^(?:list of|lists of|index of|outline of|category:|template:|wikipedia:|portal:|file:|draft:|module:|untitled|unknown|\\(?untitled)|disambiguation|^\\d+$|^Q\\d+$"
const NOT_SAYING := "(?i)topics referred to by the same term|wikimedia (?:disambiguation|template|category|list)|scientific article|scholarly article|wikinews article|^(?:human|family name|given name)$"

## Automatic checks never ask the internet: this answers for it.
static var pretend: Callable

var services: Services
var last: Array[Dictionary] = []    # what came out, the newest first: {"number", "name", "is", "to", "by", "at"}

var _more: Array[Dictionary] = []   # came out of the same throw, and nobody has seen them
var _rng := RandomNumberGenerator.new()


## done gets {"number", "name", "is", "to"}, or {} if the internet had nothing to say.
func roll(who: String, done: Callable) -> void:
	_throw(who, TRIES, done)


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
	var wheel := _wheel()
	services.ask(wheel[1], numbers_for(wheel, _rng), func(got: Dictionary) -> void:
		for one: Dictionary in got.get("found", []):
			if is_something(one):
				_more.append(one)
		if _more.is_empty():
			_throw(who, tries - 1, done)
			return
		_shuffle(_more)
		_give(who, _more.pop_back(), done))


func _give(who: String, one: Dictionary, done: Callable) -> void:
	last.push_front(one.merged({"by": who, "at": Time.get_unix_time_from_system()}))
	if last.size() > KEPT:
		last.resize(KEPT)
	if done.is_valid():
		done.call(one)
	rolled.emit(last[0])


func _wheel() -> Array:
	var sum := 0.0
	for w: Array in WHEELS:
		sum += w[0]
	var r := _rng.randf() * sum
	for w: Array in WHEELS:
		r -= w[0]
		if r <= 0.0:
			return w
	return WHEELS[0]


## The numbers, as the place wants to be asked. For the days it's one of all the days since somebody began to count.
static func numbers_for(wheel: Array, rng: RandomNumberGenerator) -> String:
	if wheel[1] == "roll_day":
		var first := int(Time.get_unix_time_from_datetime_string("2017-01-01T12:00:00") / 86400.0)
		var today := Days.day_number() - Days.ahead
		var day := today - 1 if rng.randf() < 0.5 else rng.randi_range(first, today - 1) # as often as not it's the news
		return Time.get_date_string_from_unix_time(day * 86400 + 43200).replace("-", "/")
	var out := PackedStringArray()
	for i in int(wheel[3]):
		out.append(("Q" if wheel[1] == "roll_item" else "") + str(rng.randi_range(1, wheel[2])))
	return ("," if wheel[1] == "roll_alive" else "|").join(out)


static func is_something(one: Dictionary) -> bool:
	return one.name.length() > 2 and one.name.length() < 70 and not Surfing._word_in(EMPTY, one.name) and not Surfing._word_in(NOT_SAYING, one.get("is", "")) \
		and Gate.kind_words(one.name + ". " + one.get("is", "")) and Surfing._word_in("(?i)[a-z]{2}", one.name)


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
		"roll_page":
			for p in Services._list(Services._dict(said, "query"), "pages"):
				if p.get("missing") == true or p.get("redirect") == true or p.get("ns") != 0.0 or p.has("pageprops"):
					continue
				out.append(_one(p.get("pageid"), p.get("title"), p.get("description"), "https://en.wikipedia.org/wiki/" + str(p.get("title")).replace(" ", "_").uri_encode()))
		"roll_item":
			for q: Variant in Services._dict(said, "entities").values():
				if not q is Dictionary:
					continue
				var to: Variant = Services._dict(Services._dict(q, "sitelinks"), "enwiki").get("url")
				out.append(_one(str(q.get("id")), Services._dict(Services._dict(q, "labels"), "en").get("value"), Services._dict(Services._dict(q, "descriptions"), "en").get("value"), str(to) if to is String else ""))
		"roll_alive":
			for o in Services._list(said, "results"):
				var t := Services._dict(o, "taxon")
				var name: Variant = t.get("preferred_common_name", t.get("name"))
				var where := Services.words(o.get("place_guess"), 40)
				out.append(_one(o.get("id"), name, "%s, seen%s" % [Services.words(t.get("name"), 40), " near " + where if where != "" else " by somebody"], str(t.get("wikipedia_url", "")).replace("http://", "https://")))
		"roll_made":
			if said is Dictionary:
				var about := PackedStringArray()
				for key: String in ["objectName", "culture", "objectDate"]:
					if said.get(key) is String and said[key] != "" and said[key] != said.get("title"):
						about.append(said[key])
				out.append(_one(said.get("objectID"), said.get("title"), ", ".join(about), str(said.get("objectURL", ""))))
		"roll_book":
			if said is Dictionary:
				out.append(_one(str(said.get("key", "")).get_file(), said.get("title"), "a book", "https://openlibrary.org" + str(said.get("key", ""))))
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
