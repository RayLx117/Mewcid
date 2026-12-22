class_name Days
extends RefCounted
## The cat's sense of days, from the real calendar, and the hobbies that grow in it. Nobody gives it
## a hobby: anything it enjoyed on a few occasions can become one. Then it wants to do it every
## day, counts the days, is upset about a missed one, and may lose interest again.

const BECOMES := 0.5       # this much love, and
const TIMES := 3           # this many times, and it's a hobby
const MOST := 4

## Set by automatic checks, to live through many days in a moment: days added to the real date.
static var ahead := 0

## key -> {"love": 0-1, "times": n, "streak": days in a row, "best": n, "last": day number, "is": hobby or not}
var things := {}
var today := 0
var born := 0
var played := {}           # what was done today: key -> how many times


static func day_number() -> int:
	var now := Time.get_datetime_dict_from_system()
	return int(Time.get_unix_time_from_datetime_dict({"year": now.year, "month": now.month, "day": now.day, "hour": 12}) / 86400.0) + ahead


static func date() -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(day_number() * 86400 + 43200)


static func hour() -> float:
	var now := Time.get_datetime_dict_from_system()
	return now.hour + now.minute / 60.0


## 0 for new, 0.5 for full, as the moon really is today.
static func moon() -> float:
	return fposmod((day_number() + 0.5 - 10962.76) / 29.530588, 1.0) # a new moon on 6 January 2000


static func moon_words() -> String:
	return ["a new moon", "a thin moon", "half a moon", "a fat moon", "a full moon", "a fat moon", "half a moon", "a thin moon"][int(fposmod(moon() + 0.0625, 1.0) * 8.0)]


## Call now and then. Returns true once on each new day, after settling what the last one meant.
func turn(f: Feelings) -> bool:
	var day := day_number()
	if day == today:
		return false
	var first := today == 0
	if first:
		born = day
	today = day
	played = {}
	if first:
		return true
	for key: String in things.keys():
		var t: Dictionary = things[key]
		var gone := day - int(t.last)
		if t.is and gone > 1:
			if gone > 2 or t.streak > 0:
				var lost := int(t.streak)
				if lost >= 3:
					f.feel("it missed a day of %s" % name_of(key), {"calm": -0.12 - 0.02 * minf(lost, 10.0), "joy": -0.12 * t.love}, "I missed %s. I was on day %d. Now it's day none." % [name_of(key), lost])
				t.streak = 0
			t.love = maxf(t.love - 0.05 * minf(gone, 6.0), 0.0)
		elif not t.is:
			t.love = maxf(t.love - 0.03 * minf(gone, 10.0), 0.0)
		if t.is and t.love < 0.22:
			t.is = false
			f.write("I don't do %s every day anymore. It stopped being mine." % name_of(key))
		elif not t.is and t.love <= 0.0 and gone > 6:
			things.erase(key)
	return true


## It did something and liked it this much, 0 to 1. Returns what that turned into: "hobby", "streak" or "".
func enjoyed(key: String, much: float, f: Feelings) -> String:
	if not things.has(key):
		things[key] = {"love": 0.0, "times": 0, "streak": 0, "best": 0, "last": 0, "is": false}
	var t: Dictionary = things[key]
	var again: bool = int(t.last) == today
	t.times = int(t.times) + 1
	# Something done over and over on one day wears thin; a little each day grows.
	t.love = clampf(t.love + (much - 0.38) * (0.12 if again else 0.42), 0.0, 1.0)
	if not again:
		t.streak = int(t.streak) + 1 if int(t.last) == today - 1 else 1
		t.best = maxi(int(t.best), int(t.streak))
	t.last = today
	played[key] = played.get(key, 0) + 1
	if not t.is and t.love >= BECOMES and t.times >= TIMES and hobbies().size() < MOST:
		t.is = true
		f.feel("it found something it wants to do every day", {"joy": 0.25, "interest": 0.2}, "I think %s is my thing now. I'm going to do it every day." % name_of(key))
		return "hobby"
	if t.is and not again and int(t.streak) in [3, 7, 14, 30, 50, 100, 200, 365]:
		f.feel("it kept something up for %d days" % t.streak, {"pride": 0.35, "joy": 0.2}, "%d days in a row of %s. I'm counting." % [t.streak, name_of(key)])
		return "streak"
	return ""


func hobbies() -> Array:
	var out := things.keys().filter(func(k: String) -> bool: return things[k].is)
	out.sort_custom(func(a: String, b: String) -> bool: return things[a].love > things[b].love)
	return out


## Hobbies it hasn't done yet today, dearest first.
func due() -> Array:
	return hobbies().filter(func(k: String) -> bool: return int(things[k].last) != today)


func streak(key: String) -> int:
	return int(things[key].streak) if things.has(key) and int(things[key].last) >= today - 1 else 0


## What, and about what: "site:Wordle", "read:sea", "draw:owl", "act:fish", "play:tower".
static func name_of(key: String) -> String:
	var about := key.get_slice(":", 1) if key.contains(":") else ""
	match key.get_slice(":", 0):
		"site": return "\"%s\"" % about
		"read": return "reading about " + {"sea": "the sea", "woods": "the woods", "night": "the night", "sky": "the sky", "home": "house things", "wild": "wild animals", "small": "tiny animals", "old": "long ago", "odd": "odd things", "roads": "things with wheels", "stone": "stones", "town": "buildings", "cloth": "clothes", "kitchen": "food"}.get(about, about)
		"draw": return "drawing " + Feelings.the(about)
		"piece": return "building " + Feelings.the(about)
		"pastime": return about
		"game": return "playing " + about
		"act": return "being " + Feelings.a(about)
		"play": return {"tower": "tower building", "dominoes": "dominoes", "roll": "rolling things", "drop": "dropping things", "drift": "floating things", "thing": "testing the things I made"}.get(about, about)
	return key


func to_data() -> Dictionary:
	return {"things": things, "today": today, "born": born, "played": played}


func from_data(d: Variant) -> void:
	if not d is Dictionary or not d.get("things") is Dictionary or not d.get("today") is float:
		return
	for key: Variant in d.things:
		var t: Variant = d.things[key]
		if t is Dictionary and t.get("love") is float and t.get("is") is bool and t.get("times") is float and t.get("streak") is float and t.get("best") is float and t.get("last") is float:
			things[str(key)] = t
	today = int(d.today)
	born = int(d.born) if d.get("born") is float else today
	if d.get("played") is Dictionary and today == day_number():
		played = d.played
