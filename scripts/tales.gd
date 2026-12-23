class_name Tales
extends RefCounted
## A story, told a sentence at a time, with a breath in between. You can say "and then?", or nothing, or ask something, and
## it goes on where it was. The stories stand in data/stories.txt.

const FILE := "res://data/stories.txt"
const ON := "^(?:oh |and |ok(?:ay)? |wow |haha |aw+ |hm+ |so |but )*(?:and|(?:and )?then|then what|what then|(?:then )?what happened(?: next| then| after(?: that)?)?|what next|go on|keep going|continue|more|tell me more|really|wow|oh|oh no|no way|ok|okay|yes|yeah|yep|mhm|mm|aw+|haha\\w*|lol|hm+|cool|nice|cute|sad|i'?m listening|and after that|wait what|what|why|how|interesting|poor \\w+|good|i like (?:it|that|this|this story)(?: so far)?|next|please)$"
const OFF := "\\b(?:stop|enough|boring|not now|never ?mind|shut up|quiet|another time|later|that's ok|no thanks|gotta go|have to go|bye|good ?night)\\b"

static var _all := {"cat": [], "raccoon": []}

var told := {}                  # which one -> how often
var _parts: Array = []
var _next := 0
var _wait := -1.0
var _broken := false            # you asked something in between
var _ended := -1e6
var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


static func _open() -> void:
	if not _all.cat.is_empty():
		return
	for line in FileAccess.get_file_as_string(FILE).split("\n", false):
		if line.begins_with("= "):
			_all.cat.append(Array(line.substr(2).split("|")))
		elif line.begins_with("~ "):
			_all.raccoon.append(Array(line.substr(2).split("|")))


func is_on() -> bool:
	return _next > 0 and _next < _parts.size()


## Was there one a moment ago?
func just_ended() -> bool:
	return _m.feelings.age - _ended < 60.0 * maxf(_m.pace, 1.0)


## The first sentence of one you haven't heard, or not for the longest time.
func begins() -> String:
	_open()
	var some: Array = _all[_m.whose]
	var least := 999
	for i in some.size():
		least = mini(least, int(told.get(str(i), 0)))
	var fresh := range(some.size()).filter(func(i: int) -> bool: return int(told.get(str(i), 0)) == least)
	var one: int = fresh[_m._rng.randi() % fresh.size()]
	told[str(one)] = least + 1
	_parts = some[one].map(func(text: String) -> String: return _m.smalltalk.filled(text.replace("{thing}", "{lasta}").replace("{other}", _m.refer.other_name())))
	_next = 1
	_broken = false
	_wait = _breath(_parts[0])
	return _parts[0]


static func _breath(text: String) -> float:
	return 3.0 + text.length() * 0.065


## You said something while it was telling. true: it only goes on.
func hears(said: String) -> bool:
	if not is_on():
		return false
	var bare := said.strip_edges().rstrip("?!., ")
	if YourWords._has(OFF, bare):
		_parts = []
		return false
	if bare == "" or YourWords._has(ON, bare):
		_wait = 0.5
		return true
	_broken = true
	_wait = 9.0
	return false


## "Who was that?" "Is that true?" "Was it you?" about the one it just told, or {}.
func about_it(said: String) -> Dictionary:
	if not is_on() and not just_ended():
		return {}
	var bare := said.strip_edges().rstrip("?!., ")
	var row := func(as_cat: String, as_raccoon: String, tone := "idea") -> Dictionary: return {"kind": "about the story", "tone": tone, "deed": "", "cat": as_cat, "raccoon": as_raccoon, "question": "", "score": 1.0}
	if YourWords._has("^(?:so |and |but |wait |oh )*(?:was|is|were) (?:that|it|he|she|they|this) (?:really |about )?(?:you|me|us|him|the (?:cat|raccoon))\\b|^(?:is|was) (?:it|that) about\\b", bare):
		return row.call("maybe. it had ears like mine.|i don't tell who it was. but i know them very well.", "no. ... a bit. ... the good parts.|any likeness is on purpose.")
	if YourWords._has("^(?:so |and |but |wait |oh |really |ok )*(?:is|was|did) (?:that|it|this) (?:a )?(?:really )?(?:true|real|happen|really happen|made up|a true story)|\\byou made (?:that|it) up\\b", bare):
		return row.call("it's true now. i told it.|all of it. except where i forgot something.", "every word. i was there. mostly.|would i lie? it's a story. of course i'd lie.")
	if YourWords._has("^(?:so |and |but |wait |oh )*(?:who|what) (?:was|is|were) (?:the|that|he|she|it|they)\\b", bare):
		return row.call("i don't say. but when you walk past it, you'll know.|somebody small who thought nobody saw. i saw.", "names cost extra.|a friend. a cousin. me in a hat. pick one.")
	if YourWords._has("^(?:so |and |but |wait |oh )*(?:why|how) (?:did|was|would|does|could|didn't)\\b", bare):
		return row.call("i asked that, too. the story didn't say. i like that about it.|i think because nobody else did.", "it's a story. it has reasons i don't.|because otherwise it'd be very short.")
	if not is_on() and YourWords._has("\\b(?:good|great|nice|lovely|cute|beautiful|sweet|sad|funny|weird|best|love|loved|liked|like) (?:story|one|that|it|ending|this|end)\\b|^(?:aw+|wow|haha\\w*|lol|oh)\\b", bare):
		return row.call("i keep it for days when it's grey. now you have it, too.|good. i like it when it's quiet after.", "thank you, thank you. i'm here all week.|there's more where that came from. most of it's true.", "happy")
	if YourWords._has("^(?:please |ok |haha |can you |now )*(?:tell me |do )?(?:another|one more|again|a new one|next one)(?: one| story)?(?: please)?$", bare):
		return _m.smalltalk.by_kind("story")
	return {}


func tick(delta: float) -> void:
	if not is_on():
		return
	if _m.talking.is_busy() or _m.doing == "sleep":
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var text: String = _parts[_next]
	if _broken and text.length() < 66:
		text = ("so. " if _m.whose == "cat" else "where was i. ") + text
	_broken = false
	_next += 1
	_m.stays_with_you(20.0)
	_m.talking.speak(text, "idea")
	_m.talking.now.goes_on(text, "", "tale")
	_wait = _breath(text)
	if _next >= _parts.size():
		_ended = _m.feelings.age
