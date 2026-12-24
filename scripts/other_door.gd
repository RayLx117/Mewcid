class_name OtherDoor
extends RefCounted
## The link it nearly took. When two pull it about the same, the pointer goes back and forth between them, and its head
## goes along. It takes one. But the other one stays in its head: if the page was dull it goes back for it, and if not,
## it may walk to the computer a day later only to see what was behind it. Where it knows its way, it doesn't waver.

const MOST := 3
const CLOSE := 0.3            # that much apart, and it can't decide
const RESTS := 1500.0         # seconds until it goes back for one on its own

var doors: Array = []         # {"to", "words", "from", "born"}, the latest last

var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


## How often it goes back and forth, 0 for not at all. gap: how much more the one it takes pulls. visits: how well it knows the page.
func wavers(gap: float, visits: int) -> int:
	if gap >= CLOSE or visits > 3:
		return 0
	var n := 1 + int(gap < 0.18) + int(gap < 0.07)
	var f := _m.feelings
	if f.now.energy < -0.4 or f.now.calm < -0.3:
		n += 1
	return clampi(n - int(_m.whose == "raccoon"), 1, 3)


func left_one(to: String, words: String, from: String) -> void:
	doors = doors.filter(func(d: Dictionary) -> bool: return d.to != to)
	doors.append({"to": to, "words": Gate.plain(words).left(48), "from": from, "born": _m.feelings.age})
	doors = doors.slice(-MOST)


## It was somewhere after all, so that's settled.
func was_at(address: String) -> void:
	doors = doors.filter(func(d: Dictionary) -> bool: return Surfing.page_key(d.to) != Surfing.page_key(address))


## The other one, right after a dull page. "" if there is none.
func instead() -> String:
	if doors.is_empty() or _m.feelings.age - doors[-1].born > 400.0:
		return ""
	return _take(doors.size() - 1)


## One that didn't let go of it since. "" if there is none.
func still_wondering() -> String:
	for i in doors.size():
		if _m.feelings.age - doors[i].born > RESTS:
			var words: String = doors[i].words
			if _m.senses.ready_for("the other door", 3000.0):
				_m.feelings.feel("it went back for the other one", {"interest": 0.1}, "There were two. I took one. I never found out what was behind \"%s\".|I still think about \"%s\". I only walked past it." % [words, words])
				_m.feelings.say("i want to see the other page, too.|i want to know what the other one was.", "idea", 0.75)
			return _take(i)
	return ""


func _take(i: int) -> String:
	var to: String = doors[i].to
	doors.remove_at(i)
	return to if _m._world.web.may_go(to) else ""


func to_data() -> Array:
	return doors.duplicate(true)


func from_data(d: Variant) -> void:
	if not d is Array:
		return
	for one: Variant in d.slice(0, MOST):
		if one is Dictionary and one.get("to") is String and one.to.begins_with("https://") and one.to.length() < 1000 and one.get("words") is String and Gate.kind_words(one.words) and one.get("from") is String and Quirks.number(one, "born"):
			doors.append({"to": one.to, "words": Gate.plain(one.words).left(48), "from": one.from.left(1000), "born": one.born})
