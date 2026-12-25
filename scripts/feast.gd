class_name Feast
extends RefCounted
## Special days. A page that tells of one says when it is and what people do then, and that is enough to keep it here,
## on the real day: hang up lights, sing, dance, give something away, build what belongs to it. Which days there
## are in this world depends only on what they came across.
## {"name", "month", "day"} or {"name", "month", "week", "weekday"}, and "does", "things", "air", "because"

const KEPT := 60
const MONTHS := ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"]
const WEEKDAYS := ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
const WEEKS := {"first": 1, "1st": 1, "second": 2, "2nd": 2, "third": 3, "3rd": 3, "fourth": 4, "4th": 4, "last": -1}
const IS_ONE := "(?i)\\b(?:holidays?|festivals?|festivit\\w+|celebrat\\w+|observance|feast|day of|national day|international day|world \\w+ day|\\w+ day)\\b"
const KEEPS := "(?i)\\b(?:celebrat\\w+|observed|held|holiday|festival|takes? place|taking place|annual\\w*|every year|each year|falls? on|begins?|starts?|marked|day)\\b"
## Days that are about something too heavy to play.
const NOT_OURS := "(?i)\\b(?:wars?|victory|remembrance|memorial|martyrs?|independence|liberation|revolution\\w*|armed|army|navy|veterans?|soldiers?|genocide|victims?|disasters?|mourning|elections?|political|party congress|suicide|cancer|aids|disease|abuse|fasting|fast day|atonement|crucifixion|slavery|holocaust|massacre|hunger|poverty|birthday of (?:the )?(?:king|queen|president|leader))\\b"
## What people do then, and the words for it.
const CUSTOMS := {
	"light": "lights?|candles?|lanterns?|lamps?|bonfires?|fireworks?|illuminat\\w+|torches",
	"give": "gifts?|presents?|giv(?:e|es|ing) (?:each other|cards|flowers|sweets)|exchang\\w+|shar(?:e|es|ing)",
	"sing": "sing(?:s|ing)?|songs?|carols?|music|choirs?|concerts?|bells",
	"dance": "danc\\w+|parades?|processions?|balls",
	"make": "decorat\\w+|bak(?:e|es|ed|ing)|mak(?:e|es|ing)|carv\\w+|build\\w*|trees?|wreaths?|garlands?|flowers?|cakes?",
	"quiet": "silence|quiet\\w*|rest(?:ing)?|meditat\\w+|contemplat\\w+|day off",
}
## What hangs in the air on that day.
const IN_THE_AIR := {"fireworks": "fireworks?", "fireflies": "lanterns?|candles?|lights?|lamps?", "sparks": "bonfires?|fires?|torches", "petals": "flowers?|blossoms?|petals?|confetti|spring", "snow": "snow\\w*|winter", "leaves": "autumn|harvest|leaves"}

static var known := {}
static var _asked := {}


static func _match(pattern: String, text: String) -> RegExMatch:
	if not _asked.has(pattern):
		_asked[pattern] = RegEx.create_from_string(pattern)
	return _asked[pattern].search(text)


## The day a page is about, or nothing.
static func in_page(page: Page, text: String) -> Dictionary:
	var name := Surfing.short_title(page.title)
	var head := page.title + ". " + page.about + ". " + text.left(500)
	var listed := _match("(?i)^(?:what|which|when|is|why|how|list|calendar|public holidays|holidays|festivals?|\\w+ \\d+|\\d+ \\w+)\\b|\\b(?:holidays|observances)\\b", name) != null # not called after one day itself
	var opens := Life.sentences(text).slice(0, 2)
	if name.length() < 3 or not (_match(IS_ONE, page.title + ". " + page.about) or _match("(?i)\\b(?:is|are) (?:usually |always )?(?:an?|the|celebrated|observed)\\b.{0,60}\\b(?:holiday|festival|celebrat\\w+|observance|day of the year|observed)\\b|\\bis celebrated\\b", " ".join(PackedStringArray(opens)))) or _match(NOT_OURS, head) or not Gate.kind_words(head):
		return {}
	if listed: # "Christmas Day is celebrated on December 25" stands in there, and a page of only names doesn't say any
		name = ""
		for s in Life.sentences(text).slice(0, 12):
			var hit := _match("^((?:[A-Z][\\w'’]+ ?){1,5}?) (?:is|are) (?:usually |always |also )?(?:celebrated|observed|held|marked|on)\\b|^\\w+ \\d{1,2}(?:st|nd|rd|th)?,? is ((?:[A-Z][\\w'’]+ ?){1,5})\\b", s)
			if hit and not when_in(s).is_empty() and Gate.kind_words(s) and not _match(NOT_OURS, s):
				name = (hit.get_string(1) + hit.get_string(2)).strip_edges()
				break
		if name.length() < 4:
			return {}
	var out := {}
	for s in Life.sentences(page.about + ".\n" + text).slice(0, 30):
		if listed and not s.contains(name):
			continue
		if _match(KEEPS, s + (" day" if name.to_lower().ends_with("day") else "")):
			out = when_in(s)
			if not out.is_empty():
				out.because = s.left(200)
				break
	if out.is_empty():
		return {}
	out.name = name
	var does := []
	for what: String in CUSTOMS:
		if _match("(?i)\\b(?:%s)\\b" % CUSTOMS[what], text):
			does.append(what)
	out.does = does if not does.is_empty() else ["make", "dance"]
	out.air = ""
	for stuff: String in IN_THE_AIR:
		if out.air == "" and _match("(?i)\\b(?:%s)\\b" % IN_THE_AIR[stuff], text):
			out.air = stuff
	# What belongs to it: things in the text that could be built.
	var things := []
	for word in Gate.plain(text).to_lower().replace("\n", " ").replace(",", " ").replace(".", " ").split(" ", false).slice(0, 700):
		for w: String in [word, Reader._one(word)]:
			var card := Cards.named(w)
			if card != "" and not things.has(card) and things.size() < 6:
				things.append(card)
	out.things = things
	var colors := []
	for word in Gate.plain(text).to_lower().replace("\n", " ").replace(",", " ").replace(".", " ").split(" ", false).slice(0, 1500):
		if Reader.COLORS.has(word) and not word in ["black", "brown", "grey", "gray", "tan"] and not colors.has(Reader.COLORS[word]) and colors.size() < 4: # these don't shine
			colors.append(Reader.COLORS[word])
	out.colors = colors
	return out if is_sound(out) else {}


## "December 25", "on the 5th of November", "the second Sunday of May", "Dec 22nd".
static func when_in(s: String) -> Dictionary:
	const M := "(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)"
	var nth := _match("(?i)\\b(first|second|third|fourth|last|1st|2nd|3rd|4th) (sunday|monday|tuesday|wednesday|thursday|friday|saturday) (?:of|in) (?:every |each )?" + M + "\\b", s)
	if nth:
		return {"month": _month(nth.get_string(3)), "week": WEEKS[nth.get_string(1).to_lower()], "weekday": WEEKDAYS.find(nth.get_string(2).to_lower())}
	var hit := _match("(?i)\\b" + M + "\\.? (\\d{1,2})(?:st|nd|rd|th)?\\b(?!\\d)", s)
	var month := ""
	var day := 0
	if hit:
		month = hit.get_string(1)
		day = int(hit.get_string(2))
	else:
		hit = _match("(?i)\\b(\\d{1,2})(?:st|nd|rd|th)?(?: day)?(?: of)? " + M + "\\b", s)
		if hit == null:
			return {}
		month = hit.get_string(2)
		day = int(hit.get_string(1))
	return {"month": _month(month), "day": day} if day >= 1 and day <= 31 else {}


static func _month(word: String) -> int:
	for i in 12:
		if MONTHS[i].begins_with(word.to_lower().left(3)):
			return i + 1
	return 0


static func is_sound(c: Variant) -> bool:
	if c is Dictionary and not (c.get("colors", []) is Array and c.get("colors", []).size() <= 4 and c.get("colors", []).all(func(w: Variant) -> bool: return w is String and Color.html_is_valid(w))):
		return false
	if not c is Dictionary or not c.get("name") is String or c.name.length() < 3 or c.name.length() > 48 or not Gate.kind_words(c.name) or not c.get("because") is String or c.because.length() > 240 or not c.get("air") is String or not (c.air == "" or Air.STUFF.has(c.air)):
		return false
	for key: String in ["month", "day"] if c.has("day") else ["month", "week", "weekday"]:
		if not (c.get(key) is float or c.get(key) is int):
			return false
	if c.month < 1 or c.month > 12 or (c.has("day") and (c.day < 1 or c.day > 31)) or (c.has("weekday") and (c.weekday < 0 or c.weekday > 6)):
		return false
	return c.get("does") is Array and not c.does.is_empty() and c.does.all(func(w: Variant) -> bool: return CUSTOMS.has(w)) and c.get("things") is Array and c.things.size() <= 6 and c.things.all(func(w: Variant) -> bool: return w is String and w.length() <= 48)


static func learn(card: Dictionary) -> bool:
	if not is_sound(card):
		return false
	for name: String in known: # "Christmas Day" is Christmas. What people do then belongs together
		var k: Dictionary = known[name]
		if name != card.name and k.month == card.month and k.get("day", -1) == card.get("day", -2) and (name.containsn(card.name) or card.name.containsn(name)):
			for what: String in card.does:
				if not k.does.has(what):
					k.does.append(what)
			for thing: String in card.things:
				if not k.things.has(thing) and k.things.size() < 6:
					k.things.append(thing)
			if k.air == "":
				k.air = card.air
			if k.get("colors", []).size() < 2 and not card.get("colors", []).is_empty():
				k.colors = card.colors
			return false
	var new := not known.has(card.name)
	if new and known.size() >= KEPT:
		known.erase(known.keys()[0])
	known[card.name] = card
	return new


## Is that the name of such a day, and not something one does?
static func is_called(name: String) -> bool:
	var low := name.to_lower()
	return known.keys().any(func(n: String) -> bool: return n.to_lower() == low) or _match("(?i)^(?:christmas|easter|halloween|thanksgiving|hanukkah|diwali|carnival|new year)$| (?:day|eve|festival|holiday)$", low) != null


## Is it on this date? {"year", "month", "day", "weekday"}
static func is_on(c: Dictionary, date: Dictionary) -> bool:
	if int(c.month) != int(date.month):
		return false
	if c.has("day"):
		return int(c.day) == int(date.day)
	if int(c.weekday) != int(date.weekday):
		return false
	if int(c.week) > 0:
		return (int(date.day) - 1) / 7 + 1 == int(c.week)
	return Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_datetime_dict({"year": date.year, "month": date.month, "day": date.day, "hour": 12})) + 7 * 86400).month != date.month


## What it is in so many days from now, or nothing.
static func in_days(days: int) -> Dictionary:
	var date := Time.get_datetime_dict_from_unix_time((Days.day_number() + days) * 86400 + 43200)
	for name: String in known:
		if is_on(known[name], date):
			return known[name]
	return {}


static func today() -> Dictionary:
	return in_days(0)


## What it is a day of: "World Turtle Day" is about a turtle. May be nothing one can build.
static func subject(c: Dictionary) -> String:
	var w := RegEx.create_from_string("(?i)\\b(?:world|international|national|annual|day|days|festival|holiday|the|of|week|eve)\\b|'s\\b").sub(c.name, " ", true).strip_edges().to_lower()
	while w.contains("  "):
		w = w.replace("  ", " ")
	return Reader._one(w) if w.length() > 2 and w.length() < 30 else ""


## "December 25", "the second Sunday in May"
static func date_of(c: Dictionary) -> String:
	var month: String = MONTHS[int(c.month) - 1].capitalize()
	if c.has("day"):
		return "on %s %d" % [month, int(c.day)]
	return "on the %s %s in %s" % [{1: "first", 2: "second", 3: "third", 4: "fourth"}.get(int(c.week), "last"), WEEKDAYS[int(c.weekday)].capitalize(), month]


## The colors of its lights: the ones the page speaks of, or the ones of what is in the air then.
static func colors_of(c: Dictionary) -> Array:
	var said: Array = c.get("colors", [])
	return (said if said.size() >= 2 else said + Air.STUFF[c.air if c.air != "" else "stars"][1]).duplicate()


## In the animal's words: what they do on that day.
static func told(c: Dictionary) -> String:
	const SAID := {"light": "put up lights", "give": "give each other something", "sing": "sing", "dance": "dance", "make": "make things for it", "quiet": "are quiet for once"}
	var all: Array = c.does.map(func(w: String) -> String: return SAID[w])
	return all[0] if all.size() == 1 else ", ".join(PackedStringArray(all.slice(0, -1))) + " and " + all[-1]


static func from_data(d: Variant) -> void:
	known = {}
	if d is Dictionary:
		for name: Variant in d:
			if is_sound(d[name]) and d[name].name == name and known.size() < KEPT:
				known[name] = d[name]
