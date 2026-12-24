class_name Split
extends RefCounted
## You ordered a building, he drew a few, and his eye can't choose between two of them. Then he asks you, and shows you both.
## He only does that when it's really undecided and one can tell the two apart in a few words.
## Without an answer he takes the one he would have taken. If you say he should decide, he doesn't ask again for a good while.

const WAITS := 50.0
const LEAVES_YOU := 2400.0      # after you said he should decide
const NEXT := 420.0             # not with every single order
const YOU_DECIDE := "(?i)\\b(?:you (?:decide|choose|pick)|your (?:choice|pick)|up to you|surprise me|don'?t care|whatever|doesn'?t matter|either|any of them|idk|don'?t know|not sure)\\b"
const NUMBERS := ["(?i)\\b(?:first|1st|1|one on the left|left)\\b", "(?i)\\b(?:second|2nd|2|other|last|right one|on the right|right)\\b"]
const ROOFS := {"gable": "pointed roof", "hip": "four-sided roof", "dome": "dome", "barrel": "round roof", "pagoda": "curled roof", "saw": "zigzag roof", "butterfly": "wing roof", "flat": "flat roof",
	"open": "open roof", "skyline": "skyline roof"}
const WAYS := {"square": "straight doors", "arch": "arches", "pointed": "pointed arches", "round": "round door"}

var counts := {"asked": 0, "chose": 0}
var _a: Architect
var _id := -1
var _plans: Array = []           # [the one he'd take, the other]
var _words: Array = []           # what one can call them
var _asked := false
var _quiet_until := -1.0


func _init(architect: Architect) -> void:
	_a = architect


func _asking() -> Asking:
	var main := _a._m._world.get_parent()
	return main.asking if main and "asking" in main else null


func may_ask() -> bool:
	return _asking() != null and _asking().is_somebody_there() and _a._f().age > _quiet_until and _asking().waiting.is_empty()


## true if there are two to choose from.
func begins(b: Dictionary, drawn: Array) -> bool:
	_id = -1
	if drawn.size() < 2 or not may_ask():
		return false
	var other := _a._m.nerves.second_thought(drawn, b.next)
	if other.is_empty():
		return false
	var words := apart(b.next, other)
	if words.is_empty():
		return false
	_id = int(b.id)
	_plans = [b.next, other]
	_words = words
	_asked = false
	return true


## In a few words each, only what is different. [] if one would have to look for it.
static func apart(a: Dictionary, b: Dictionary) -> Array:
	var says: Array = [[], []]
	var both := [a, b]
	if a.has("bent") != b.has("bent"):
		for i in 2:
			says[i].append("soft and round" if both[i].has("bent") else "straight walls")
	else:
		if a.has("bent"):
			if a.bent.idea == b.bent.idea and a.bent.get("of", "") == b.bent.get("of", ""):
				return []
			for i in 2:
				var g: Dictionary = both[i].bent
				says[i].append("like %s" % Feelings.a(str(g.of).to_lower()) if g.get("of", "") != "" else "soft corners" if g.idea == "soft" else "free shape")
			return [] if says[0] == says[1] else [says[0][0], says[1][0]]
		if a.manner.roof != b.manner.roof:
			for i in 2:
				says[i].append(ROOFS[both[i].manner.roof])
	var floors: Array = both.map(func(p: Dictionary) -> int: return int(p.get("rise", 0)) + int(not p.get("loft", {}).is_empty()))
	if floors[0] != floors[1]:
		for i in 2:
			says[i].append("higher" if floors[i] > floors[1 - i] else "lower")
	if says[0].size() < 2 and a.manner.opening != b.manner.opening and not a.has("bent") and not b.has("bent"):
		for i in 2:
			says[i].append(WAYS[both[i].manner.opening])
	return [] if says[0].is_empty() else says.map(func(s: Array) -> String: return ", ".join(PackedStringArray(s.slice(0, 2))))


## His drawings are done. true: he waits for you now.
func asks(b: Dictionary) -> bool:
	if _id < 0 or b.is_empty() or int(b.id) != _id:
		return false
	if _asked: # long enough
		_drop()
		return false
	if not may_ask():
		_id = -1
		return false
	_asked = true
	_ask(b)
	return true


func _drop() -> void:
	_id = -1
	if _asking():
		_asking().drop("split")


func _ask(b: Dictionary) -> void:
	var id := _id
	var shots: Array = []
	for plan: Dictionary in _plans:
		var shot := await Portrait.of(_a._m._world, plan, Vector2i(744, 466))
		if shot:
			shots.append(shot)
	if _id != id:
		return
	counts.asked += 1
	var text := _a._f().pick("i drew \"%s\" two times and i like both. which one should i build?|help me choose! which one for \"%s\"?|i can't decide. which one do you want for \"%s\"?") % b.name
	var q := {"key": "split", "who": _a._m.whose, "text": text, "hint": "or tell him what you want instead", "options": _words + ["you decide"], "wait": WAITS, "done": _heard.bind(b),
		"fits": func(said: String) -> bool: return which(said, _words) >= 0 or Pastime._match(YOU_DECIDE).search(said) != null}
	if shots.size() == 2:
		q.pictures = shots
	if not _asking().ask(q):
		_a._m._be("sketch", 0.5)


## 0 or 1, or -1 if that's no answer to it.
static func which(said: String, words: Array) -> int:
	var has := [0, 0]
	for i in 2:
		var others: PackedStringArray = str(words[1 - i]).replace(",", "").split(" ")
		for w: String in str(words[i]).replace(",", "").split(" "):
			if w.length() > 2 and not others.has(w) and not w in ["and", "like"] and Pastime._match("(?i)\\b%s\\b" % w).search(said):
				has[i] += 1
	if has[0] != has[1]:
		return 0 if has[0] > has[1] else 1
	for i in 2:
		if Pastime._match(NUMBERS[i]).search(said) and not Pastime._match(NUMBERS[1 - i]).search(said):
			return i
	return -1


func _heard(answer: Variant, b: Dictionary) -> void:
	var f := _a._f()
	if _id != int(b.id) or b.phase != "drawing":
		return
	_id = -1
	_quiet_until = f.age + NEXT
	var said := str(answer) if answer is String else ""
	var i := which(said, _words)
	if said == "" or i < 0 and Pastime._match(YOU_DECIDE).search(said):
		if said != "":
			_quiet_until = f.age + LEAVES_YOU
		f.say(f.pick("okay, then i'll take this one.|alright, i'll choose."), "idea", 0.8)
	elif i >= 0:
		counts.chose += 1
		_a._m.nerves.eye.hears(_plans[i], 0.7, _a._m._rng) # now it knows a little better what is good
		_a._m.nerves.eye.hears(_plans[1 - i], -0.3, _a._m._rng)
		if i == 1:
			_a._all().rethink(b, _plans[1])
		f.feel("you chose one of his drawings", {"joy": 0.15, "company": 0.1, "you.warmth": 0.04}, "I had two drawings of \"%s\". %s chose the one with the %s. Now I can't imagine the other one anymore." % [b.name, Senses._first(f.your_name()), _words[i].get_slice(",", 0)])
		f.say(f.pick("good choice! i'll build that one.|okay! i liked that one, too.|great, then i'll start."), "happy", 0.9)
	else: # something else than both
		_a.redraw(b, Gate.cut(Gate.plain(said), 160))
		f.say("okay, i'll draw it again like that.", "idea", 0.9)
		return
	if is_same(b, _a._b) and _a._m.doing == "sketch":
		_a._changed_mind = true
		_a._m._be("sketch", 0.6)
