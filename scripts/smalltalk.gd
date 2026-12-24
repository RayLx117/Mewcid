class_name Smalltalk
extends RefCounted
## Everyday talk. ear.gd finds out what somebody said, by the examples in data/sayings.txt; here it becomes an answer that is
## true right now: its mood, what it made, what it is at. What no example fits still has a form: a question that wants a yes
## or a no, a "why", something you tell, something you ask for. So there is always an answer that belongs to what you said.

const DEEDS := ["dance", "hop", "turn", "stretch", "tilt", "trick", "tap", "sing", "tour", "greet", "help", "surprise", "browse", "redo", "tidy", "sit", "bed", "again", "music off", "music on", "music down", "music up", "next song", "computer", "silly"]
## What a saying is for everything that already goes by kinds: how it feels about it, what it remembers.
const AS_KIND := {"i love you": "sweet", "proud of you": "sweet", "you are cute": "sweet", "you are smart": "sweet", "you are soft": "sweet", "best friend": "sweet", "happy birthday": "sweet", "birthday": "glad", "thanks": "thanks", "hello": "hello", "good morning": "hello", "i missed you": "miss", "leaving soon": "bye",
	"good night": "bye", "doing good": "glad", "pet": "pet", "find funny": "funny", "quiet please": "quiet", "surprise me": "surprise", "learned": "learned", "what doing": "doing", "what now": "plans", "what made": "made", "game": "play", "bored me": "bored", "are you okay": "how", "apology ok": "sorry"}
const MOVES := {
	"dance": [[{"m": "turn"}, {"m": "hop", "n": 2}, {"m": "turn"}, {"m": "hop"}], [{"m": "hop", "n": 2}, {"m": "lean"}, {"m": "turn"}, {"m": "stretch"}]], "hop": [[{"m": "hop", "n": 2}], [{"m": "crouch"}, {"m": "hop", "n": 3}]], "turn": [[{"m": "turn", "n": 2}]], "stretch": [[{"m": "stretch"}, {"m": "crouch"}]], "tilt": [[{"m": "tilt", "n": 2}]], "tap": [[{"m": "tap", "n": 3}]],
	"trick": [[{"m": "crouch"}, {"m": "hop", "n": 2}, {"m": "turn"}], [{"m": "tap", "n": 2}, {"m": "turn"}, {"m": "hop"}], [{"m": "lean"}, {"m": "tilt"}, {"m": "hop", "n": 2}]],
}
const FORGETS := 240.0          # seconds "again" still means something

const CAPITALS := {"france": "paris", "germany": "berlin", "italy": "rome", "spain": "madrid", "portugal": "lisbon", "england": "london", "the uk": "london", "uk": "london", "united kingdom": "london", "scotland": "edinburgh", "wales": "cardiff", "ireland": "dublin", "usa": "washington", "us": "washington", "united states": "washington", "america": "washington", "canada": "ottawa", "mexico": "mexico city", "brazil": "brasilia", "argentina": "buenos aires", "chile": "santiago", "peru": "lima", "colombia": "bogota", "cuba": "havana", "japan": "tokyo", "china": "beijing", "south korea": "seoul", "north korea": "pyongyang", "india": "new delhi", "pakistan": "islamabad", "thailand": "bangkok", "vietnam": "hanoi", "indonesia": "jakarta", "philippines": "manila", "australia": "canberra", "new zealand": "wellington", "egypt": "cairo", "morocco": "rabat", "kenya": "nairobi", "nigeria": "abuja", "ethiopia": "addis ababa", "ghana": "accra", "russia": "moscow", "ukraine": "kyiv", "poland": "warsaw", "austria": "vienna", "switzerland": "bern", "netherlands": "amsterdam", "belgium": "brussels", "denmark": "copenhagen", "sweden": "stockholm", "norway": "oslo", "finland": "helsinki", "iceland": "reykjavik", "greece": "athens", "turkey": "ankara", "hungary": "budapest", "czechia": "prague", "czech republic": "prague", "romania": "bucharest", "croatia": "zagreb", "serbia": "belgrade", "israel": "jerusalem", "iran": "tehran", "iraq": "baghdad", "saudi arabia": "riyadh", "mongolia": "ulaanbaatar", "nepal": "kathmandu"}
var last_deed := ""
var _music_was := 0.7           # how loud it was before you wanted it quiet
var other_until := -1.0         # until then "he" or "it" is the other one
var _at := -1e6
var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


# --- What was said --------------------------------------------------------------------------------

## The saying that fits best, looked for in the whole and in each of its sentences. {} if there is none.
func hears(said: String, names: Dictionary) -> Dictionary:
	var of_it := _m.tales.about_it(said)
	if not of_it.is_empty():
		return of_it
	if _f().age < other_until: # "tell the cat i said hi" "what did it say?"
		var of_other := RegEx.create_from_string("\\b(?:he|him|she|her%s)\\b" % ("|it" if _m.whose == "raccoon" else "")).sub(said, "the " + _m.refer.other_name(), true)
		if of_other != said and Ear.hears(said, _m.whose, names).get("score", 0.0) < 0.9 and Ear.hears(of_other, _m.whose, names).get("score", 0.0) > Ear.hears(said, _m.whose, names).get("score", 0.0): # "it's a secret" isn't about the cat
			said = of_other
	if _knock > 0 and (_m.talking.now.says == "who's there?" or _m.talking.now.says.ends_with(" who?")): # "knock knock" "boo" "boo who?"
		var joke := _right_now(said)
		if not joke.is_empty():
			return joke
	var after := _going_on(said)
	if after.get("firm", false) and after.get("score", 0.0) >= 0.97: # "that was terrible", after a joke
		return after
	var sure := Ear.hears(said, _m.whose, names)
	if sure.get("firm", false) and sure.score >= 0.97: # "you or him?" isn't always about which one
		return sure
	var here := _right_now(said)
	if not here.is_empty():
		return here
	var on := _going_on(said)
	if not on.is_empty():
		return on
	var best := Ear.hears(said, _m.whose, names)
	if best.get("score", 0.0) >= 0.93:
		return best
	if best.get("score", 0.0) < 0.75 and not _m.telling.is_on() and YourWords._has("\\b(?:he|him|his|she|her)\\b", said) and not YourWords._has("\\bmy\\b", said): # "go play with him": there's only one more here
		var of_other := RegEx.create_from_string("\\b(?:he|him|she|her)\\b").sub(RegEx.create_from_string("\\b(?:he|she)'s\\b").sub(said, "the %s is" % _m.refer.other_name(), true), "the " + _m.refer.other_name(), true)
		var maybe := Ear.hears(of_other, _m.whose, names)
		if maybe.get("score", 0.0) > 0.85:
			best = maybe
	var parts := RegEx.create_from_string("[.!?;]+\\s*|,\\s+|\\s+-\\s+|\\bbut\\b").sub(said, "\n", true).split("\n", false)
	if parts.size() < 2:
		return best
	var rank := best.get("score", 0.0) as float
	for i in parts.size():
		var one := Ear.hears(parts[i], _m.whose, names)
		if one.is_empty():
			continue
		var s: float = one.score * (0.7 if one.kind in ["hello", "agree", "exclaim", "whatever", "maybe", "sigh", "what"] else 0.97) + 0.01 * i # the last thing you said counts
		if one.score >= Ear.SURE and s > rank:
			rank = s
			best = one
	return best



var _knock := 0
var _knocked := -1e6


var kinds: Array[String] = []    # and the few before
var before := ""                 # and what it was before that sentence of yours
var last_kind := ""              # what kind of thing you two just said

## "And then?" "Another one." "Do you like it?", about whatever you were just at.
func _going_on(said: String) -> Dictionary:
	var now := _m.talking.now
	if not now.is_open():
		return {}
	var bare := said.strip_edges().rstrip("?!., ")
	if last_kind in ["gift", "its for you", "guess it"]: # "it's a fish"
		var that := YourWords._has("^(?:well |okay |ok |no |nope |so |ta-?da )*(?:it's|it is|its|this is|that's) (?:just |only |actually |really )*((?:an?|some|my) [a-z][a-z' -]{2,26})$", bare)
		if that and Talking.sayable(that.get_string(1)) != "":
			var it := Talking.sayable(that.get_string(1))
			var of_it := it.trim_prefix("a ").trim_prefix("an ").trim_prefix("some ").trim_prefix("my ")
			return {"kind": "gift told", "tone": "happy", "deed": "", "question": "", "score": 1.0, "firm": true, "about": of_it,
				"cat": "%s? for me? thank you!|wow, %s! where did you get it?".replace("%s", it), "raccoon": "%s? for me? thank you!|wow, %s! where did you get it?".replace("%s", it)}
	if last_kind != "":
		var on := Ear.goes_on(bare, last_kind)
		if on.is_empty() and bare.contains(" "): # or what you two said just before
			for i in range(kinds.size() - 1, -1, -1):
				on = Ear.goes_on(bare, kinds[i])
				if not on.is_empty():
					break
		if not on.is_empty():
			return on.merged({"score": 1.0}, true)
		if YourWords._has("^(?:(?:tell me |say |do |give me |got |do you have |do you know |know )?(?:another|one more|any more|more|some more)(?: one| ones| of those| please)?|again|one more time|encore|next one|next)$", bare) and Ear.sayings().any(func(s: Dictionary) -> bool: return s.kind == last_kind and s.cat.contains("|")):
			var more := by_kind(last_kind)
			if not more.is_empty():
				return more
	if now.about == "" or not _m.refer._spoken_of().is_empty() or Takes.sort_of(now.about) == "":
		return {}
	var topic := now.about
	var row := func(kind: String, as_cat: String, as_raccoon: String, tone := "idea") -> Dictionary: return {"kind": kind, "tone": tone, "deed": "", "cat": as_cat, "raccoon": as_raccoon, "question": "", "score": 1.0}
	var one := Cards.a(topic) if Kinds.is_a_thing(topic) else topic
	if YourWords._has("^(?:so |and |but |hey )*(?:do you (?:even |also |really )?(?:like|love|enjoy) (?:it|that|them|those|him|her)(?: too)?|what do you think(?: (?:about|of) (?:it|that|them|him|her))?|how do you (?:like|feel about) (?:it|that|them))$", bare):
		var take := Takes.on(topic, _m.whose)
		return row.call("goes on", take, take)
	if YourWords._has("^(?:so |and |but |hey |wait )*(?:have you|did you) (?:ever |even )?(?:seen|tried|had|been to|met|heard|played|done|eaten|tasted|touched|used) (?:it|one|that|them|there|any|some|him|her)(?: before| yet)?$", bare):
		return row.call("goes on", "no, only on the computer. have you?|not yet. what's it like?", "no, only on the computer. have you?|not yet. what's it like?")
	if YourWords._has("^(?:so |and |but |hey )*(?:do|would) you (?:want|like|need|have) (?:to have )?(?:one|some|it|that|any)(?: too)?$", bare):
		return row.call("goes on", "yes, please!|yes! do you have %s?" % one, "yes, please!|yes! do you have %s?" % one, "happy")
	return {}


## "I like pizza more than pasta", "cats are better than dogs".
func _prefers(bare: String) -> Dictionary:
	var hit := YourWords._has("^(?:honestly |well |but |and |ok |i think |personally )*(?:i (?:really |just |always |still |kinda )*(?:like|love|enjoy|prefer|want) ([a-z][a-z' -]{1,22}?) (?:(?:a lot |way |much |so much )?(?:more|better)(?: than)?|over|to) ([a-z][a-z' -]{1,22})|([a-z][a-z' -]{1,22}?) (?:are|is) (?:way |much |a lot |so much |even )*(?:better|cooler|cuter|nicer|more fun|funnier|tastier) than ([a-z][a-z' -]{1,22}))$", bare)
	if hit == null:
		return {}
	var one := hit.get_string(1) + hit.get_string(3)
	var two := hit.get_string(2) + hit.get_string(4)
	if YourWords._has("\\b(?:you|me|him|her|cat|kitty|raccoon|it|that|this|these|those|them|my|your|to|be)\\b", one + " " + two):
		return {}
	if _m.refer.pick(one, [], false).named and _m.refer.pick(two, [], false).named: # two that stand here
		return {}
	var picked: String = [one, two][_m._rng.randi() % 2]
	return {"kind": "prefers", "tone": "idea", "deed": "", "question": "", "score": 1.0, "firm": true, "about": one,
		"cat": "i think i like %s more. why do you like %s?|okay. what's so good about %s?" % [picked, one, one], "raccoon": "i think i like %s more. why do you like %s?|okay. what's so good about %s?" % [picked, one, one]}


## "Did you know octopuses have three hearts?" "Honey never goes bad." Something about the world: it's amazed, and thinks on.
func _a_fact(bare: String) -> Dictionary:
	if YourWords._has("\\b(?:you|your|you're|my|i'm|we|our|us|me|this|here)\\b", RegEx.create_from_string("^(?:did you know|do you know|i (?:just )?(?:read|heard|learned|found out)|guess what|you know what|fun fact)").sub(bare, "")):
		return {}
	var hit := YourWords._has("^(?:hey |ok |so |and |also |oh |well )*(?:(?:did|do) you know(?: that)?|fun fact|random fact|you know what|apparently|supposedly|they say(?: that)?|scientists (?:say|found(?: out)?)(?: that)?|i (?:just |once )?(?:read|heard|learned|found out)(?: somewhere| today)?(?: that)?|it turns out(?: that)?|turns out)[,:]? (?!what|which|whether|how|who|where|when|why|if|any|something|somebody|about|a (?:song|noise|joke|story|book)|it$|that$)([a-z0-9'-]+(?: [a-z0-9'-]+){2,19})$", bare)
	var told := hit.get_string(1) if hit else ""
	if hit == null:
		var plain := YourWords._has("^(?:the |a |an )?([a-z]+)(?: [a-z]+)? (?:have|has|are|is|can|can't|never|always|only|don't|doesn't|sleeps?|eats?|lives?|live|weighs?|used to|taste|see|make|makes) [a-z0-9'-]+(?: [a-z0-9'-]+){0,11}$", bare)
		if plain == null or plain.get_string(1) in ["can", "will", "may", "might", "must", "like", "saw", "help", "show", "watch"] or YourWords._has("\\bi\\b", bare) or not Kinds.is_a_thing(plain.get_string(1)) or YourWords._has("\\b(?:nice|cool|cute|pretty|ugly|good|great|bad|beautiful|awesome|amazing|boring|the best|the worst|funny|weird|soft|shiny|cold|hot|broken|gone|dead|he|she|it|so|too|very)\\b", bare) or bare.begins_with("the ") and not YourWords._has("^the (?:moon|sun|sea|ocean|sky|brain|heart|universe|earth)\\b", bare) or _m.refer.things().any(func(i: Dictionary) -> bool: return Kinds.fits(World.name_of(i), plain.get_string(1)) > 0.8):
			return {}
		told = bare
	if YourWords._has("^(?:the |a |some )?(?:cat|raccoon|guy|girl|man|woman|friend)\\b (?:is|has|was)\\b|\\b(?:he|she|him|her|his|boyfriend|girlfriend|neighbor|coworker|boss)\\b", told):
		return {}
	var out := {"kind": "fact told", "firm": true, "tone": "surprise", "deed": "", "question": "own", "score": 1.0}
	if YourWords._has("\\b(?:\\d+|two|three|four|five|six|seven|eight|nine|ten|hundred|thousand|million|half|twice)\\b", told):
		out.cat = "wow, that's a lot! where did you read that?|really? who counted that?"
	elif YourWords._has("\\b(?:die|dies|dead|kill|kills|eat|eats|blood|poison\\w*|hell|extinct|danger\\w*)\\b", told):
		out.cat = "whoa. that's a bit scary. is it true?|oh no. really?"
	else:
		out.cat = "really? i didn't know that!|wow. where did you read that?|cool! tell me more about it."
	out.raccoon = out.cat
	return out


## Knock knock.
func _right_now(said: String) -> Dictionary:
	var bare := said.strip_edges().rstrip("?!., ")
	var row := func(text: String, tone := "happy") -> Dictionary: return {"kind": "knock", "tone": tone, "deed": "", "cat": text, "raccoon": text, "question": "own", "score": 1.0}
	if YourWords._has("^knock,? knock$", bare):
		if _knock != 1 or _f().age - _knocked > 2.0:
			_knock = 1
			_knocked = _f().age
		return row.call("who's there?", "idea")
	if _knock > 0 and _f().age - _knocked < 60.0 * maxf(_m.pace, 1.0) and _m.talking.now.is_open() and _m.talking.now.says.ends_with("?") and bare != "":
		if _m.talking.now.says == "who's there?" and bare.split(" ").size() < 5:
			return row.call("%s who?" % Talking.sayable(bare), "idea")
		if _m.talking.now.says.ends_with(" who?"):
			return row.call("hehe! that's a good one.|haha! i get it.")
	var rather := _prefers(bare)
	if not rather.is_empty():
		return rather
	var fact := _a_fact(bare)
	if not fact.is_empty():
		return fact
	var sum := _sum(bare)
	if sum != "":
		var out: Dictionary = row.call("%s!|it's %s." % [sum, sum], "idea")
		out.raccoon = "%s! easy.|it's %s." % [sum, sum]
		return out
	var city := YourWords._has("^(?:do you know |can you tell me )?(?:what(?:'s| is|s)? )?(?:the )?capital(?: city)? of (?:the )?([a-z ]{3,20})$", bare.to_lower())
	if city and CAPITALS.has(city.get_string(1)):
		var it: String = CAPITALS[city.get_string(1)]
		var out: Dictionary = row.call("%s! were you ever there?|%s, i think." % [it, it], "idea")
		return out
	var spell := YourWords._has("^(?:how (?:do|would|can) (?:you|i|we) spell|can you spell|spell) (?:the word )?\"?([a-z]{2,18})\"?$", bare.to_lower())
	if spell:
		return row.call("%s. %s." % ["-".join(spell.get_string(1).split("")), spell.get_string(1)], "idea")
	var mean := YourWords._has("^(?:do you know |can you tell me |tell me )?what (?:does|do|did) (?:the word )?\"?([a-z' -]{2,28}?)\"? (?:even )?means?$|^what(?:'s| is) the meaning of (?:the word )?([a-z' -]{2,28})$|^what(?:'s| is) (?:the )?([a-z' -]{2,24}?) supposed to mean$|^define ([a-z' -]{2,24})$", bare.to_lower())
	if mean and not (mean.get_string(1) + mean.get_string(2) + mean.get_string(3)) in ["life", "that", "it", "this", "he", "she"]:
		var word := mean.get_string(1) + mean.get_string(2) + mean.get_string(3) + mean.get_string(4)
		var is_it := Takes.in_short(word)
		if is_it != "" and is_it.length() < 76:
			return row.call("%s, i think." % is_it, "idea")
	var choice := YourWords._has("^(?:hey |so |ok )*(?:would you rather |do you (?:like|want|prefer) |which (?:one )?(?:is|do you like) better,? |what(?:'s| is) better,? |who would win,? )", bare.to_lower())
	if choice and YourWords._has("\\bor (?!not\\b|what\\b|something\\b|no\\b|nothing\\b)", bare.to_lower()):
		var two := by_form(bare.to_lower() + "?")
		return row.call(two[0], two[1])
	if YourWords._has("\\bbrb\\b", bare):
		return by_kind("be right back")
	if bare.length() > 3 and not bare.contains(" ") and YourWords._has("^(.)\\1{3,}$|(.)\\2{4,}|^(?:[asdfghjkl]{6,}|[qwertyuiop]{7,}|[zxcvbnm]{5,}|[bcdfghjklmnpqrstvwxz]{5,})$", bare):
		return by_kind("mash")
	return {}


## "What's 12 times 3?" -> "36", or "".
static func _sum(said: String) -> String:
	var bare := RegEx.create_from_string("^(?:hey |so |ok |okay |and |do you know |can you tell me |tell me |quick,? )*(?:what(?:'s| is|s)|how much is|calculate|solve)?\\s*").sub(said.to_lower(), "").rstrip("=? ")
	var part := YourWords._has("^(\\d{1,3}) ?(?:%|percent) of (\\d{1,9})$", bare)
	if part:
		return str(snappedf(part.get_string(1).to_float() * part.get_string(2).to_float() / 100.0, 0.01)).trim_suffix(".0")
	var root := YourWords._has("^(?:the )?square root of (\\d{1,9})$", bare)
	if root:
		return str(snappedf(sqrt(root.get_string(1).to_float()), 0.01)).trim_suffix(".0")
	var twice := YourWords._has("^(\\d{1,5})(?: squared|\\^2)$|^half of (\\d{1,9})$|^(?:twice|double) (\\d{1,9})$", bare)
	if twice:
		var n := (twice.get_string(1) + twice.get_string(2) + twice.get_string(3)).to_float()
		return str(snappedf(n * n if twice.get_string(1) != "" else (n * 0.5 if twice.get_string(2) != "" else n * 2.0), 0.01)).trim_suffix(".0")
	for w: Array in [["\\bplus\\b", "+"], ["\\bminus\\b", "-"], ["\\b(?:times|multiplied by|x)\\b", "*"], ["\\b(?:divided by|over)\\b", "/"], ["×", "*"], ["÷", "/"], ["(?<=\\d)x(?=\\d)", "*"]]:
		bare = RegEx.create_from_string(w[0]).sub(bare, w[1], true)
	var small := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
	for i in small.size():
		bare = RegEx.create_from_string("\\b%s\\b" % small[i]).sub(bare, str(i), true)
	if bare.length() > 40 or YourWords._has("^\\(?-?\\d{1,9}(?:\\.\\d+)?\\)?(?:\\s*[-+*/]\\s*\\(?-?\\d{1,9}(?:\\.\\d+)?\\)?)+$", bare) == null:
		return ""
	var it := Expression.new()
	if it.parse(RegEx.create_from_string("(?<![\\d.])(\\d+)(?![\\d.])").sub(bare, "$1.0", true)) != OK:
		return ""
	var much: Variant = it.execute()
	if it.has_execute_failed() or not much is float or not is_finite(much):
		return "nothing one can say"
	return str(roundi(much)) if absf(much - roundf(much)) < 0.00001 else str(snappedf(much, 0.01))


## One of the sayings, by what it is.
func by_kind(kind: String) -> Dictionary:
	for one: Dictionary in Ear.sayings():
		if one.kind == kind:
			return one.merged({"score": 1.0})
	return {}


## [what it says, how, what it does]
func answer(saying: Dictionary) -> Array:
	if str(saying.kind).begins_with("other"):
		other_until = _f().age + 70.0 * maxf(_m.pace, 1.0)
	if saying.kind in ["quiet please", "talk more"]:
		_m.remarks.quieter(saying.kind == "quiet please")
	if saying.kind == "story":
		return [_m.tales.begins(), "idea", ""]
	if saying.kind == "your name" and _m.given != "":
		return [_f().pick(("%s. you gave it to me. i turn around when you say it.|%s. i was cat before. that still works, too." if _m.whose == "cat" else "%s. it's on the door. or it will be.|%s! and don't wear it out.").replace("%s", _m.given)), "happy", ""]
	var ways: String = saying.cat if _m.whose == "cat" else saying.raccoon
	if ways.contains("{doing}") and _m.talking.doing_now() == "nothing much":
		ways = Talking.IDLE[_m.whose]
	if ways.contains("{fact}") and ways.contains("|") and not _f().subjects.keys().any(func(n: String) -> bool: return Cards.fact_of(n) != ""):
		ways = "|".join(PackedStringArray(Array(ways.split("|")).filter(func(w: String) -> bool: return not w.contains("{fact}"))))
	var says := _f().pick(filled(ways))
	return [Talking.sayable(says) if not WithYou.can_be_said(says) else says, saying.tone, saying.deed]


## Puts in what is true right now.
func filled(text: String) -> String:
	for i in 6:
		var from := text.find("{")
		var to := text.find("}", from)
		if from < 0 or to < 0:
			break
		text = text.replace(text.substr(from, to - from + 1), _now(text.substr(from + 1, to - from - 1)))
	return text


func _now(what: String) -> String:
	var f := _f()
	var cat := _m.whose == "cat"
	var world := _m._world
	var o: CatMind = world.other_of(_m.whose)
	var heard := _m._with_you.heard
	var other := "the raccoon" if cat else "the cat"
	var alone := "there's nobody else here. only you and me."
	match what:
		"me": return "cat" if cat else "raccoon"
		"kind": return "cat" if cat else "raccoon"
		"other": return other
		"he": return "he" if cat else "it"
		"him": return "him" if cat else "it"
		"goes":
			var name := World.name_of(_m.job) if _m.job.has("recipe") else ""
			match _m.doing:
				"tap_go", "tap_up", "tap": return "to the computer! i want to look something up."
				"visit_go", "visit", "follow", "follow_go": return "to you!"
				"bed_go", "bed", "sleep": return "to bed. i'm a bit tired."
				"tea_go", "tea": return "i'm having some tea. do you want some?"
				"raise_go", "raise", "measure_go", "measure", "sketch_go", "knock_go", "ribbon_go", "runner_go": return "to the building site. do you want to come?"
				"meet_go", "meet": return "to %s!" % other
				"game", "play_go", "play": return "nowhere, i'm playing!"
				"look_go", "look", "admire", "admire_go", "look_in_go", "revisit": return "i want to look at something over there. do you want to come?"
				"work", "go", "move", "carry", "lift_go", "imagine":
					if name != "":
						return "to my %s. i'm still working on it. do you want to come?" % name.to_lower()
			return "nowhere special. just walking around!|just over there. do you want to come?"
		"myname": return "you're %s!" % heard.called if heard.called != "" else "you never told me. what's your name?"
		"days":
			var hours := int(f.age / 3600.0)
			return "%d days" % (hours / 24) if hours >= 48 else ("%d hours" % hours if hours > 1 else "a few minutes")
		"fav": return Cards.plural(f.favorite()) if f.favorite() != "" else "drawing"
		"lasta":
			var made: Array = world.names_made(1, _m.whose)
			return Cards.a(made[0]) if not made.is_empty() else "a cube"
		"aboutyou":
			var known := Array(_m._with_you.told()) + heard.kept.map(func(k: Dictionary) -> String: return YourWords.to_you(k.says))
			var one := Talking.sayable(str(known[_m._rng.randi() % known.size()])) if not known.is_empty() else ""
			return "yes! %s" % one if one != "" else "of course i know you. but you never told me much. what do you like?"
		"trust": return "yes, i do." if f.you.trust > 0.35 else ("yes, mostly." if f.you.trust > 0.02 else "i don't know you that well yet. but i think so.")
		"madness":
			if _m.sharing.mad > 0.25:
				return "a little. because of %s. but it's getting better." % (Feelings.the(_m.sharing.mad_about) if _m.sharing.mad_about != "" else "before")
			return "no! why?|me? no, i'm not mad."
		"feeling": return "i'm good. how are you?|good, thanks! and you?" if f.now.joy > -0.2 and f.you.hurt < 0.4 else "not so good. but it's okay.|a bit %s. but it helps that you ask." % f.mood()
		"today":
			var did := _m.plain._did_lately(2)
			return "i %s." % did if did != "" else "not much. i looked around a bit."
		"thinking":
			var mind: Array = _m._imagining.on_its_mind(2)
			return "about %s. i want to make one." % Cards.plural(mind[0]) if not mind.is_empty() else "nothing special. what are you thinking about?"
		"favcolor": return str(_m.plain._favorite("color").says)
		"doing": return _m.talking.doing_now() if _m.talking.doing_now() != "nothing much" else "just looking around"
		"plans", "next":
			var mine := _m.talking._my_plans()
			return "%s. do you want to help?" % mine if mine != "" and mine.length() < 60 else "i don't know yet. do you have an idea?"
		"whyjob": return _m.talking.now._of_the_job()
		"madelist":
			var some: Array = world.names_made(3, _m.whose)
			return "nothing yet." if some.is_empty() else "%s. do you want to see one?" % ", ".join(PackedStringArray(some.map(func(n: String) -> String: return Cards.a(n))))
		"howmany":
			var n := world.made_by(_m.whose).filter(func(i: Dictionary) -> bool: return i.has("recipe") and not i.has("map")).size()
			return "%d so far." % n if n > 0 else "none yet. but soon!"
		"fact": return str(_m.plain._a_fact().says)
		"repeat": return Talking.sayable("i said: " + _m.talking.now.says) if _m.talking.now.says != "" else "i didn't say anything."
		"again": return "again? okay!" if last_deed != "" and f.age - _at < FORGETS * maxf(_m.pace, 1.0) else "sorry, what should i do again?"
		"want":
			var wants: Array = world.creator.waiting().map(func(w: Dictionary) -> String: return str(w.get("doing", ""))).filter(func(w: String) -> bool: return w != "")
			if not wants.is_empty():
				return Talking.sayable("%s! i already asked the creator for it." % wants[-1])
			var mind: Array = _m._imagining.on_its_mind(3)
			return "i want to make %s." % Cards.a(mind[_m._rng.randi() % mind.size()]) if not mind.is_empty() else "nothing right now. just stay a bit."
		"aboutother":
			if o == null:
				return alone
			return ("he's nice. he talks a lot, but he's funny." if cat else "it's nice. a bit quiet, but really clever.") if f.them.liking > -0.1 else "we had a fight. but it'll be okay."
		"odoing": return "{he}'s %s." % _busy(o) if o else alone
		"owhere": return "{he}'s %s, i think." % o.talking.whereabouts() if o else alone
		"othersmind":
			var top := o.feelings.favorite() if o else ""
			return "%s! {he} talks about it all the time." % Cards.plural(top) if top != "" else "i don't know. ask {him}!"
		"othermad":
			if o == null:
				return alone
			return "a little, i think. just say sorry." if o.feelings.you.hurt > 0.3 or o.sharing.mad > 0.3 else "no, i don't think so. {he} likes you."
		"otheronyou": return "{he} likes you. {he} told me." if o else alone
		"looking": return "i'm reading about %s." % Cards.plural(_m._about) if _m._about != "" and _m.doing in ["tap", "tap_up"] else "nothing right now. i was reading before."
		"status":
			var name := World.name_of(_m.job) if _m.job.has("recipe") else ""
			if name != "":
				var done := clampf(float(_m.job.get("placed", 0)) / maxf(World.design_of(_m.job.recipe).order.size(), 1.0), 0.0, 1.0) if _m.job.get("type", "") == "piece" else 0.5
				return ("%s? it's almost done." if done > 0.6 else ("%s? about half is done." if done > 0.3 else "%s? i just started.")) % Cards.the(name)
			var next: Array = _m.agenda.list.map(func(p: Dictionary) -> String: return p.about)
			return "soon! first i want to make %s." % Cards.a(next[0]) if not next.is_empty() else "it's done, i think. do you want something new?"
		"didthis":
			var item := _m.refer.looked_at()
			if item.is_empty():
				return "which one do you mean?"
			_m.refer.last = int(item.get("id", -1))
			var maker := World.maker_of(item)
			return "yes, i made it! do you like it?" if maker == _m.whose else ("you did that! don't you remember?" if maker == "you" else "no, that was %s." % other)
		"petspot": return _m.petting.favorite()
		"you": return heard.called if heard.called != "" else "you"
		"mood": return f.mood()
		"day":
			var d := Time.get_datetime_dict_from_system()
			return "%s, %s %d" % [["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"][d.weekday], ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"][d.month - 1], d.day]
		"year": return str(Time.get_date_dict_from_system().year)
		"time":
			var clock := Time.get_time_dict_from_system()
			return "%d:%02d" % [clock.hour, clock.minute]
	return ""


func _busy(o: CatMind) -> String:
	var at := o.talking.doing_now()
	return "doing nothing much" if at == "nothing much" else at


# --- Small things it does right away ---------------------------------------------------------------------

func does(deed: String) -> bool:
	return DEEDS.has(deed)


func do(deed: String, about := "") -> void:
	var f := _f()
	if deed == "again":
		if last_deed == "" or f.age - _at > FORGETS * maxf(_m.pace, 1.0):
			return
		deed = last_deed
	else:
		last_deed = deed
	_at = f.age
	if MOVES.has(deed):
		if _m.is_free_for_you() or _m.doing in ["go", "imagine", "ponder", "pace"]:
			_m._stand_still()
			_m._be("rest", 6.0)
		_m.looks_at_you = 7.0
		_m.quirks.perform(MOVES[deed][_m._rng.randi() % MOVES[deed].size()])
		f.feel("you asked for a trick", {"joy": 0.1, "company": 0.1, "you.warmth": 0.02}, "")
		return
	var deeds := _m.deeds
	match deed:
		"sing":
			_m.looks_at_you = 7.0
			_m._world.ambience.sing_aloud(_m)
		"tour":
			var best := {}
			for item: Dictionary in _m.mine():
				if item.has("recipe") and not item.has("map") and not item.has("unfinished") and (best.is_empty() or float(item.get("fondness", 0.0)) - 0.4 * float(item.get("toured", 0)) > float(best.get("fondness", 0.0)) - 0.4 * float(best.get("toured", 0))):
					best = item
			var houses := _m._world.buildings.done().filter(func(b: Dictionary) -> bool: return Buildings.plan_of(b).get("kind", "") == "house") if _m.whose == "raccoon" else []
			if not houses.is_empty():
				var b: Dictionary = houses[_m._rng.randi() % houses.size()]
				deeds.lead_to({"name": b.name, "at": _m._world.ground.nearest_free(Blueprint.area_of(Buildings.plan_of(b)).get_center()), "b": b})
			elif not best.is_empty():
				best.toured = int(best.get("toured", 0)) + 1
				deeds.lead_to({"name": Referring.called(best), "at": _m._in_front_of(best), "item": best})
		"greet":
			if _m._company.other() and _m.is_free_for_you():
				_m._company.start("meet")
		"help":
			if not _m.is_free_for_you() or not _m._company.other() or not _m._company.start("help"):
				do("greet")
		"surprise":
			var liked: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.can_make(n) or not ModelShelf.find(n).is_empty())
			if not liked.is_empty():
				deeds.do(deeds.weigh("make", liked[_m._rng.randi() % liked.size()]))
		"browse":
			var top := f.favorite()
			if top != "":
				deeds.do(deeds.weigh("look up", top))
		"redo":
			var what: String = deeds.latest.get("about", "")
			if what == "":
				var made: Array = _m._world.names_made(1, _m.whose)
				what = made[0] if not made.is_empty() else ""
			if what != "" and Cards.can_make(what):
				deeds.do(deeds.weigh("make", what))
		"tidy":
			if _m.is_free_for_you():
				_m._stand_still()
				_m._plan_arranging()
		"sit": deeds.do(deeds.weigh("stay", ""))
		"music off", "music on", "music down", "music up":
			var sounds := _m._world.sounds
			var loud: float = sounds.music
			if deed == "music off" and loud > 0.0:
				_music_was = loud
			sounds.music = {"music off": 0.0, "music on": maxf(_music_was if loud <= 0.01 else loud, 0.4), "music down": maxf(loud - 0.25, 0.05), "music up": minf(loud + 0.25, 1.0)}[deed]
		"next song": _m._world.ambience.another()
		"computer":
			if _m.is_free_for_you():
				_m._stand_still()
				_m.go_surfing(f.favorite())
		"bed":
			if f.now.energy < 0.1:
				deeds.do(deeds.weigh("sleep", ""))


## No example fits: what one says by the shape of the sentence (plain_talk.gd). [what it says, how, what it does, about what]
func by_form(said: String, _about := "") -> Array:
	var row := _m.plain.by_shape(said)
	return [row.says, row.tone, "nothing", ""]


static func said_back(said: String) -> String:
	said = RegEx.create_from_string("(?<=\\d),(?=\\d\\d\\d)").sub(said.to_lower().strip_edges().rstrip("?!., "), "", true)
	said = RegEx.create_from_string("^(?:(?:so|well|and|but|also|like|basically|anyway|today|yesterday|this morning|last night|because|cause|cuz|then|plus|apparently|honestly|i mean|i think|i guess|you know|turns out)[, ]+)+").sub(said, "")
	said = RegEx.create_from_string("[, ]+(?:tho|though|today|lol|again|now|right now|yesterday|last night|this morning|already|and everything|or something|you know|too|as well|actually|for some reason|i guess|i think)$").sub(said, "", true)
	said = RegEx.create_from_string("[,.;!?].*$").sub(said, "").strip_edges()
	var on := YourWords._has("^(\\S+(?: \\S+){2,}?) (?:because|cause|cuz|but|so|and (?=i\\b|he|she|they|we|it|then|now|the\\b|my\\b|you)|when|while|if|which|since|until|before|asking|hoping|that|where|who|even though|as)\\b", said)
	if on: # only the first of it
		said = on.get_string(1)
	if YourWords._has("\\b(?:believe|imagine|hope|wish|guess|bet|think|thought|mean|just|find out|tell|say|the only|sure|glad|afraid)$", said):
		return ""
	var words := said.split(" ", false).size()
	if words < 3 or words > 10 or YourWords._has("\\b(?:u|and|because|but|if|what|why|how|really really)\\b|\\b(?:of|with|to|for|the|a|an|my|your|in|on|at|from|told|said|says|think|know|knew|sure|is|are|was|were)$", said):
		return ""
	if YourWords._has("\\b(?:you|your|you're|yours)\\b", said):
		if YourWords._has("^(?:i|we|he|she|they|my [a-z]+|nobody|everybody|everyone|somebody|someone)\\b", said) == null or YourWords._has("^i (?:think|guess|feel|believe|wonder|hope|know|bet|wish|am|have to|have|love|like|hate|want|need|miss|said)\\b", said):
			return ""
		return turned(said)
	if YourWords._has("^(?:i|we|he|she|they|it|somebody|someone|nobody|no one|everybody|everyone|people|my [a-z]+(?: [a-z]+)?|the [a-z]+(?: [a-z]+)?|our [a-z]+)(?:'(?:m|ve|s|re|d|ll))? (?:just |never |always |almost |finally |already |even |only |really |kind of |totally |accidentally )*(?:[a-z]+ed|am|is|are|was|were|has|have|had|got|went|made|took|came|said|told|broke|ate|lost|won|found|left|forgot|fell|bought|sold|quit|ran|saw|read|wrote|threw|hit|cut|put|let|gave|kept|keeps|keep|wants|likes|hates|thinks|says|stole|spent|slept|woke|met|did|does|don't|doesn't|didn't|can't|couldn't|won't|wouldn't|isn't|aren't|wasn't|weren't|haven't|hasn't|hadn't|gets|makes|goes|going|gonna|[a-z]+ing)\\b|^(?:i|we) (?:just |never |always |almost |finally |already |even |only |really |usually |often |sometimes |still |also )*[a-z]{3,}\\b", said) == null or YourWords._has("^i (?:think|guess|feel|believe|wonder|hope|know|bet|wish|am|have to|have|love|like|hate|want|need|mean|suppose|doubt|can't wait)\\b", said):
		return ""
	for swap: Array in [["\\b(?:i|we) (?:wasn't|weren't)\\b", "@ weren't"], ["\\b(?:i am|i'm|we are|we're)\\b", "@re"], ["\\b(?:i was|we were)\\b", "@ were"], ["\\b(?:i've|we've)\\b", "@ve"], ["\\b(?:i'd|we'd)\\b", "@d"], ["\\b(?:i'll|we'll)\\b", "@ll"], ["\\b(?:i|me|we|us)\\b", "@"], ["\\b(?:my|our)\\b", "your"], ["\\b(?:mine|ours)\\b", "yours"], ["\\b(?:myself|ourselves)\\b", "yourself"]]:
		said = RegEx.create_from_string(swap[0]).sub(said, swap[1], true)
	said = said.replace("@re", "you're").replace("@ve", "you've").replace("@d", "you'd").replace("@ll", "you'll").replace("@", "you")
	return said if said.length() <= 46 and Talking.sayable(said) == said and not YourWords.is_rude(said) else ""


## "do you ever scratch" -> "do i ever scratch", "if i pull your tail" -> "if you pull my tail". "" if that wouldn't sound right.
static func turned(said: String) -> String:
	const ASKS_FOR := ["do", "did", "does", "have", "are", "were", "will", "would", "could", "can", "should", "if", "when", "what", "why", "that", "how", "where", "who", "don't", "aren't", "didn't", "won't", "can't", "and", "because", "than", "before", "after", "until", "whether", "think", "thought", "hope", "hoped", "hoping", "know", "knew", "wish", "guess", "bet", "say", "said", "sure", "glad", "happy", "sorry"]
	var out := PackedStringArray()
	var words := said.to_lower().split(" ", false)
	if words.size() > 11 or words.has("he") and words.has("she"):
		return ""
	for i in words.size():
		var w := words[i]
		var before := words[i - 1] if i > 0 else ""
		match w:
			"i", "me", "we", "us": w = "you"
			"i'm", "we're": w = "you're"
			"i've", "we've": w = "you've"
			"i'll", "we'll": w = "you'll"
			"i'd", "we'd": w = "you'd"
			"my", "our": w = "your"
			"mine", "ours": w = "yours"
			"myself": w = "yourself"
			"am": w = "are"
			"your": w = "my"
			"yours": w = "mine"
			"yourself": w = "myself"
			"you're": w = "i'm"
			"you've": w = "i've"
			"you'll": w = "i'll"
			"you'd": w = "i'd"
			"you", "u": w = "i" if i < words.size() - 1 and (before == "" or ASKS_FOR.has(before) or words[i + 1] in ["don't", "didn't", "do", "did", "were", "are", "weren't", "aren't", "can", "can't", "could", "couldn't", "will", "won't", "would", "wouldn't", "have", "haven't", "had", "should", "shouldn't", "never", "always", "might", "must", "saw", "said", "made", "were", "like", "love", "want", "need"]) else "me"
			"are": w = "am" if i < words.size() - 1 and words[i + 1] in ["you", "u"] or before in ["you", "u"] else "are"
			"were": w = "was" if i < words.size() - 1 and words[i + 1] in ["you", "u"] or before in ["you", "u"] else "were"
			"was": w = "were" if i < words.size() - 1 and words[i + 1] == "i" or before == "i" else "was"
			"aren't": w = "not" if before in ["you", "u"] else ""
		if w != "":
			out.append(w)
	var it := " ".join(out)
	return it if it.length() <= 44 and Talking.sayable(it) == it and not YourWords.is_rude(it) else ""


## Is that something bad or something good that somebody tells? "" if one can't say.
static func how_it_is(said: String) -> String:
	if Gist._is("(?:n't|\\bnot|\\bnever|\\bnobody|\\bno one) (?:[a-z]+ ){0,2}?(?:loves?|loved|won|promoted|accepted|passed|happy|proud|better|married|finish\\w*)\\b", said):
		return "bad"
	if Gist._is("\\b(?:reject\\w*|problems?|bedbugs?|bites?|slashed|cut the|terrible|awful|horrible|dirty|accident|crash\\w*|lie to|lied|cancell?ed|laid off|ripped off|scammed|robbed|stolen|kill\\w*|murder\\w*|flu|virus|disease|war|robbery|shot|attack\\w*|uncomfortable|broke down|br[eo]ke?n?|lost|lose|losing|hurts?|destroy\\w*|died|dead|dying|dies|fight\\w*|fought|fired|fail\\w*|sick|alone|ignor\\w*|yell\\w*|scream\\w*|hates?|annoy\\w*|sad|cry\\w*|cried|stole\\w*|stealing|robb\\w*|cheat\\w*|lied|lying|lies|angry|mad|scared|scary|missed|forgot\\w*|ruin\\w*|ugly|spill\\w*|crash\\w*|burn\\w*|kick\\w*|hit|dump\\w*|block\\w*|ghosted|hungover|pain|worse|worst|awful|terrible|horrible|rude|mean|stuck|late|too much|bullied|laugh\\w* at|grounded|tired|exhausted|nightmare|cancel\\w*|expensive|debt|injur\\w*|bleed\\w*|threw up|allergic|never (?:calls?|texts?|listens?|answers?)|doesn't (?:care|listen|like)|don't (?:care|listen|like)|nobody|no one)\\b", said):
		return "bad"
	if Gist._is("\\b(?:got into|got in|won(?!')|finally|loves?|loved|promot\\w*|accept\\w*|adopt\\w*|quit smoking|finish\\w*|passed|married|engaged|vacation|holiday|birthday|party|graduat\\w*|better|best|happy|proud|free|healthy|sober|hugged|kissed|said yes|a raise|first place|record|miles|marathon|saved|fixed|solved|surpris\\w*|gave me|bought me|made me (?:dinner|breakfast|lunch|a))\\b", said):
		return "good"
	return ""
