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


const BAD := ["boring", "stupid", "ugly", "gross", "annoying", "dumb", "overrated", "loud", "slow", "bad", "terrible", "awful", "horrible", "scary", "creepy", "evil", "mean", "disgusting", "nasty", "weird", "hard", "difficult", "expensive", "dangerous", "sad", "lame", "trash", "garbage", "cringe", "worst", "late", "dead", "broken", "sick", "lost", "gone", "cold", "dirty"]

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
				"cat": "%s? for me? i'll put it where i see it first in the morning.|oh. %s. nobody ever gave me that before.|%s. i hold it with both paws. so nothing happens to it." .replace("%s", it), "raccoon": "%s?! how did you know?|%s! that goes on my best shelf. i have to build a shelf.|for me? %s? okay, now i need a present for you. don't move.".replace("%s", it)}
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
		return row.call("goes on", "only on the big screen. i put my paw on the glass.|not yet. but now i want to.", "not yet. what would it cost me?|once, from far away. it doesn't count.")
	if YourWords._has("^(?:so |and |but |hey )*(?:do|would) you (?:want|like|need|have) (?:to have )?(?:one|some|it|that|any)(?: too)?$", bare):
		return row.call("goes on", "%s? yes. i know a corner for that.|yes, i think. a small one." % one, "%s? always. in a big size.|yes. two, if they're cheap." % one, "happy")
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
		"cat": "%s before %s. okay. i'll put them in that order.|%s? me, too, i think. but don't tell the other one.|hm. i'd go with %s. but only on a quiet day.|then you get all the %s, and i sit with the rest." % [one, two, one, two, one],
		"raccoon": "%s over %s? correct. next question.|bold. some people would fight you for that. i'd hold your coat.|both! why does nobody ever say both?|%s? on a roof? unbeatable." % [one, two, picked]}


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
		out.cat = "really? who counted that? they must have sat there very quietly.|so many? now i have to think about it all evening.|oh. that's a good number. i put it with my other numbers."
		out.raccoon = "get out. who counted? is that a job? can i have that job?|no way. okay. i'm telling the cat like i always knew it.|that's more than i'd have built in. bold design."
	elif YourWords._has("\\b(?:die|dies|dead|kill|kills|eat|eats|blood|poison\\w*|hell|extinct|danger\\w*)\\b", told):
		out.cat = "oh. is that sad, or only how it's done there?|hm. nature is quite direct sometimes."
		out.raccoon = "dark! i love it. more.|yikes. remind me to be nice to them."
	else:
		out.cat = "really? i didn't know that. it changes how i look at them now.|oh. that's a very good one. does it know that about itself?|i'll think that over. it has a nice corner in it.|mhm. the world is more careful than it looks."
		out.raccoon = "no way. is that true? don't check. i want it to be true.|ha! i'm using that. i'll say i read it.|see, that's the stuff they should print on cereal boxes.|okay, that beats every fact i have. and mine are made up."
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
			return row.call("oh. oh! i get it. ... no. now i get it." if _m.whose == "cat" else "ha! terrible. tell it to the cat. tell it right now.")
	var rather := _prefers(bare)
	if not rather.is_empty():
		return rather
	var fact := _a_fact(bare)
	if not fact.is_empty():
		return fact
	var sum := _sum(bare)
	if sum != "":
		var out: Dictionary = row.call("%s. i counted it on my paws." % sum, "idea")
		out.raccoon = "%s. next time i charge for that.|%s. easy." % [sum, sum]
		return out
	var city := YourWords._has("^(?:do you know |can you tell me )?(?:what(?:'s| is|s)? )?(?:the )?capital(?: city)? of (?:the )?([a-z ]{3,20})$", bare.to_lower())
	if city and CAPITALS.has(city.get_string(1)):
		var it: String = CAPITALS[city.get_string(1)]
		var out: Dictionary = row.call("%s. i like how that sounds. i'd go there on a quiet day.|%s, i think. i saw it on a map once." % [it, it], "idea")
		out.raccoon = "%s. great bins, i hear.|%s! ask me a hard one." % [it, it]
		return out
	var spell := YourWords._has("^(?:how (?:do|would|can) (?:you|i|we) spell|can you spell|spell) (?:the word )?\"?([a-z]{2,18})\"?$", bare.to_lower())
	if spell:
		return row.call("%s. %s." % ["-".join(spell.get_string(1).split("")), spell.get_string(1)], "idea")
	var mean := YourWords._has("^(?:do you know |can you tell me |tell me )?what (?:does|do|did) (?:the word )?\"?([a-z' -]{2,28}?)\"? (?:even )?means?$|^what(?:'s| is) the meaning of (?:the word )?([a-z' -]{2,28})$|^what(?:'s| is) (?:the )?([a-z' -]{2,24}?) supposed to mean$|^define ([a-z' -]{2,24})$", bare.to_lower())
	if mean and not (mean.get_string(1) + mean.get_string(2) + mean.get_string(3)) in ["life", "that", "it", "this", "he", "she"]:
		var word := mean.get_string(1) + mean.get_string(2) + mean.get_string(3) + mean.get_string(4)
		var is_it := Takes.what_is(word)
		if is_it != "" and is_it.length() < 76:
			return row.call("%s, i think." % is_it if _m.whose == "cat" else "%s. next!" % is_it, "idea")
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
	match what:
		"next":
			var plans := _m.talking._my_plans()
			return ("%s. i can see it already." if cat else "%s! it's all in here.") % plans if plans != "" and plans.length() < 56 else ("i don't know yet. something that isn't here." if cat else "something nobody asked for. yet.")
		"myname": return ("you're %s. you told me." if cat else "%s. i don't forget who feeds me.") % heard.called if heard.called != "" else ("you never told me. what is it?" if cat else "you never said. what do i call you?")
		"days":
			var hours := int(f.age / 3600.0)
			return "%d days" % (hours / 24) if hours >= 48 else ("%d hours" % hours if hours > 1 else "not even a day")
		"fav":
			var top := f.favorite()
			return Cards.plural(top) if top != "" else ("corners" if cat else "corners and roofs")
		"lasta":
			var made: Array = world.names_made(1, _m.whose)
			return Cards.a(made[0]) if not made.is_empty() else "a cube"
		"aboutyou":
			var known := Array(_m._with_you.told()) + heard.kept.map(func(k: Dictionary) -> String: return YourWords.to_you(k.says))
			var one := Talking.sayable(str(known[_m._rng.randi() % known.size()])) if not known.is_empty() else ""
			return ("of course. %s" if cat else "sure i do. %s") % one if one != "" else ("of course. you're the tall one. i like you.|i know your steps. that's a lot." if cat else "hard to forget. you're the one with the hands.")
		"trust":
			return ("yes. all four paws." if cat else "yes. and i don't say that to people.") if f.you.trust > 0.35 else (("mostly. it grows. like moss." if cat else "with small things. big things soon.") if f.you.trust > 0.02 else ("not all the way yet. sit here for a while." if cat else "ask me when you've brought me something."))
		"madness":
			if _m.sharing.mad > 0.25:
				return ("a little. because of %s. but it's getting less." if cat else "yes. %s. you know what you did.") % (Feelings.the(_m.sharing.mad_about) if _m.sharing.mad_about != "" else "before")
			return "no. why? come here.|no. my face just looks like that." if cat else "at you? no.|me? never. well. no."
		"feeling":
			var mood := f.mood()
			var why := _m.talking.now._of_the_mood()
			return ("%s. %s" % [mood, why]) if why != "" and why.length() < 60 and _m._rng.randf() < 0.6 else ("%s, i think. and you?|%s. it's a good place to be that." % [mood, mood] if cat else "%s. you?|%s. ask my tail." % [mood, mood])
		"today":
			var made: Array = world.names_made(2, _m.whose)
			return ("good. i made %s. and i looked at it." if cat else "busy. %s. that's what i did.") % " and ".join(PackedStringArray(made.map(func(n: String) -> String: return Cards.a(n)))) if not made.is_empty() else ("quiet. i thought about %s." % _now("fav") if cat else "slow start. but i have plans.")
		"thinking":
			var mind: Array = _m._imagining.on_its_mind(2)
			return ("%s. there's a corner in it i don't understand yet." if cat else "%s. how big one could make that.") % Cards.plural(mind[0]) if not mind.is_empty() else ("nothing. it's nice in there." if cat else "snacks. and arches.")
		"favcolor":
			var often := {}
			for item: Dictionary in _m.mine().slice(-30):
				var its := Referring.colors_of(item)
				if not its.is_empty():
					often[its[0]] = often.get(its[0], 0.0) + 0.3 + float(item.get("fondness", 0.3))
			var top := ""
			for c: String in often:
				if top == "" or often[c] > often[top]:
					top = c
			return ("%s. look at what i make. it's always there.|%s, and what's right beside it." % [top, top] if cat else "%s. it goes with everything. and with me.|%s! obviously." % [top, top]) if top != "" else ("all of them, one after the other. like me." if cat else "whatever shines.")
		"doing": return _m.talking.doing_now()
		"plans":
			var mine := _m.talking._my_plans()
			return ("%s. and then i'll see. do you want something?" if cat else "%s. unless you have something better.") % mine if mine != "" else ("i don't know yet. do you have an idea?" if cat else "wide open. give me something good.")
		"whyjob": return _m.talking.now._of_the_job()
		"madelist":
			var some := world.made_by(_m.whose).filter(func(i: Dictionary) -> bool: return i.has("recipe") and not i.has("map")).slice(-3)
			if some.is_empty():
				return "nothing yet. it's all still in my head." if cat else "nothing i'd sign yet."
			return ("%s. do you want to see one?" if cat else "%s. so far. want a tour?") % ", ".join(PackedStringArray(some.map(func(i: Dictionary) -> String: return "%s the %s" % [i.own, World.name_of(i)] if i.has("own") and _m._rng.randf() < 0.6 else Cards.a(World.name_of(i)))))
		"howmany":
			var n := world.made_by(_m.whose).filter(func(i: Dictionary) -> bool: return i.has("recipe") and not i.has("map")).size()
			return ("%d. i know every one of them.|%d. and one is in my head." % [n, n] if cat else "%d. all originals.|%d, and i'm only warming up." % [n, n]) if n > 0 else "none yet. soon."
		"fact":
			var known: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.fact_of(n) != "")
			if known.is_empty():
				return "not much yet. the web is big." if cat else "still digging. ask me after my next round."
			var one: String = known[_m._rng.randi() % known.size()]
			return Talking.sayable("%s: %s" % [Cards.plural(one), YourWords.in_its_words(Cards.fact_of(one), one)])
		"repeat": return Talking.sayable("i said: " + _m.talking.now.says) if _m.talking.now.says != "" else ("nothing. i was only thinking loudly." if cat else "me? nothing. yet.")
		"again": return "again? okay.|once more. watch." if last_deed != "" and f.age - _at < FORGETS * maxf(_m.pace, 1.0) else ("what was it again? say it, and i'll do it." if cat else "gladly. what, though?")
		"want":
			var wants: Array = world.creator.waiting().map(func(w: Dictionary) -> String: return str(w.get("doing", ""))).filter(func(w: String) -> bool: return w != "")
			if not wants.is_empty():
				return Talking.sayable(("%s. i asked up there. i'm waiting." if cat else "%s. i put in a request. they're slow.") % wants[-1])
			var mind: Array = _m._imagining.on_its_mind(3)
			return ("%s. i keep thinking about one." if cat else "%s. a big one. for the front.") % Cards.a(mind[_m._rng.randi() % mind.size()]) if not mind.is_empty() else ("more floor. and that you stay a while." if cat else "a taller building. always.")
		"aboutother":
			if o == null:
				return "there's nobody else here. only you and me."
			return ("he's all right. he builds big and talks bigger. i like him.|he takes up room. good room." if cat else "the cat? quiet. strange. best neighbor i had.|i'd build it a palace. it would sit in the box.") if f.them.liking > 0.15 else ("he moves my things. i move them back." if cat else "it stares at me. i stare back. it's a thing we do.")
		"odoing": return ("he's %s. i can hear it." if cat else "the cat? %s. as always.") % _busy(o) if o else "there's nobody. only you and me."
		"owhere":
			if o == null:
				return "there's nobody. only you and me."
			var place := o.talking.whereabouts()
			var does := _busy(o)
			return ("%s. he's %s.|%s, i think. i hear him. %s." if cat else "the cat? %s. %s.|%s. %s. it doesn't even look up.") % [place, does, place, does]
		"othersmind":
			var top := o.feelings.favorite() if o else ""
			return ("%s. he doesn't stop." if cat else "%s. it told me twice.") % Cards.plural(top) if top != "" else ("walls, i think." if cat else "nobody knows. not even the cat.")
		"othermad":
			if o == null:
				return "there's nobody. only you and me."
			var g := o.feelings
			if g.you.hurt > 0.3 or o.sharing.mad > 0.3:
				return "a little. say sorry, then it's good. it always is." if cat else "yes. a bit. the cat forgives slowly, but it does."
			return "at you? no. he likes you. he told me with his tail." if cat else "the cat? no. that's just its face."
		"otheronyou":
			return ("he says you're tall. he means it nicely.|he likes you. he hides it under jokes." if cat else "it thinks you're warm. that's the highest it gives.|it likes you. it sat closer to you than to me.") if o else "there's nobody else. i like you, though."
		"looking":
			return ("%s. it goes on forever, the web." if cat else "%s. research. mostly.") % ("a page about %s" % Cards.plural(_m._about) if _m._about != "" and _m.doing in ["tap", "tap_up"] else "nothing right now. but i was reading about %s" % _now("fav"))
		"status":
			var name := World.name_of(_m.job) if _m.job.has("recipe") else ""
			if name != "":
				var done := clampf(float(_m.job.get("placed", 0)) / maxf(World.design_of(_m.job.recipe).order.size(), 1.0), 0.0, 1.0) if _m.job.get("type", "") == "piece" else 0.5
				return ("%s? half of it is there. the other half is still in my head." if done > 0.3 else "%s? i just began. good things start slowly.") % Cards.the(name) if cat else ("%s? nearly. don't rush a master." if done > 0.3 else "%s? just started. come back with snacks.") % Cards.the(name)
			var next: Array = _m.agenda.list.map(func(p: Dictionary) -> String: return p.about)
			var plan := Cards.a(next[0]) if not next.is_empty() else ""
			if plan != "":
				return ("soon. first %s." if cat else "it's on the list. first %s.") % plan
			return "it's done, i think. or it's still in my head. both feel the same." if cat else "all done. nothing on the table. want something new?"
		"didthis":
			var item := _m.refer.looked_at()
			if item.is_empty():
				return "if it's small, it was me. if it's big, it was him." if cat else "if it has walls, it was me. if it's cute, it was the cat."
			_m.refer.last = int(item.get("id", -1))
			var maker := World.maker_of(item)
			return ("me. do you like it?" if cat else "me, of course. look at it.") if maker == _m.whose else ("you did. don't you remember?" if maker == "you" else ("he did." if cat else "the cat did."))
		"gift":
			return ("for me? really? show me.|oh. for me. i'll put it where i can see it." if cat else "for me? give. give. give.|a present? i knew i liked you.")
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


# --- When no example fits ----------------------------------------------------------------------------------

## Everything you say has a form, even if it can't tell what it is about. [says, tone, deed, what it's about]
func by_form(said: String, about := "") -> Array:
	var cat := _m.whose == "cat"
	var whole := said.strip_edges().rstrip("?!., ")
	said = RegEx.create_from_string("^(?:(?:hey|hi|hello|so|well|and|but|oh|ok|okay|um|uh|like|also|actually|anyway|cat|kitty|raccoon|buddy|lol|haha|yeah|yes|no|wow|hmm?|please|now(?= you)|then|because)\\b[, ]*)+(?=\\S)").sub(said.strip_edges(), "")
	var asks := said.ends_with("?") or Gist.asks(said)
	said = said.rstrip("?!., ")
	var word := about if about != "" else _what_about(said)
	var x := word
	var many := Cards.plural(word) if word != "" and Kinds.is_a_thing(word) else word
	var is_ := func(pattern: String) -> bool: return YourWords._has(pattern, said) != null
	var row := func(as_cat: String, as_raccoon: String, tone := "plain", deed := "nothing") -> Array:
		return [_f().pick(as_cat if cat else as_raccoon), tone, deed, x]
	var minds := YourWords._has("^(?:do|would) you mind(?: if)?\\b", said)
	if minds:
		return row.call("no. go on. i'll watch how you do it.|i don't mind. i might stand a bit closer.|that's nice that you ask. no, i don't mind.", "me? never. well. rarely. go.|knock yourself out.|as long as my snacks are safe, go ahead.", "happy")
	var told := _told_to(said) if not asks or YourWords._has("^have an? (?:nice|good|great|safe|lovely|fun|wonderful)\\b", said) else []
	if told.is_empty() and not asks:
		told = _said_of_me(said)
	if not told.is_empty():
		x = ""
		return row.call(told[0], told[1], told[2])
	var shape := by_shape(whole, asks) if whole.begins_with("because") or whole.begins_with("so ") else []
	if shape.is_empty():
		shape = by_shape(said, asks)
	if not shape.is_empty() and (asks or how_it_is(said) == "" or shape[2] == "sad"):
		x = ""
		return row.call(shape[0], shape[1], shape[2])
	var mended := YourWords._has("\\bi (?:said|meant|mean|was saying) (?:an? |the )?([a-z' -]{2,20}?),? not (?:an? |the )?([a-z' -]{2,20})$", said)
	if mended: # "I said boat, not goat"
		var right := Talking.sayable(mended.get_string(1))
		var wrong := Talking.sayable(mended.get_string(2))
		return row.call("oh. %s. yes, that's something else than %s.|%s, not %s. my left ear did that. the right one knew." % [right, wrong, right, wrong], "%s! ha. i was already looking for %s.|%s, not %s. got it. sawdust in the ears." % [right, wrong, right, wrong], "happy")
	var fight := YourWords._has("^would you rather (.+) or (.+)$", said)
	if fight and (fight.get_string(1).length() > 28 or fight.get_string(2).length() > 28 or YourWords._has("\\d", said)):
		return row.call("the first one. then i only have to be brave once.|the second. it sounds softer from here.|the first. the second one makes my ears go flat.", "the second. more of a story.|first one! done! next question.|both. at once. with a hat on.", "happy")
	var choice := YourWords._has("^(?:would you rather |do you (?:like|want|prefer) |which is better,? |what(?:'s| is) better,? |should i (?:get |take |do |make |have )?)?(?:have |be |be able to )?(?:an? |the )?([a-z' -]{2,28}?),? or (?:an? |the |be )?([a-z' -]{2,28})$", said)
	if choice and not YourWords._has("\\bor (?:what|not|something|no|do|did|are|is|was|will|can|should|would|have|has|the whole)\\b|^(?:do you have|have you|are you|did you|is (?:it|this|that|there)|was (?:it|that)|for here|can you|does|has|is he|is she)\\b|^[a-z]+(?: [a-z]+)? (?:is|are|was|were|has|have|will|can)\\b", said) and (asks or choice.get_string(1).split(" ").size() < 4):
		var two := [choice.get_string(1).strip_edges(), choice.get_string(2).strip_edges()]
		var it := Talking.sayable(two[absi(said.hash()) % 2])
		x = ""
		return row.call("%s. i don't know why. my paws know.|%s. the other one is good on other days." % [it, it], "%s. no question.|%s! unless the other one is free." % [it, it], "happy")
	if is_.call("^(?:how|what) about (?:right |just |over )?(?:here|there|by|near|next|beside|behind|in|on|at|under|between|outside|inside|around)\\b|^(?:maybe |just )?(?:right |over )?(?:here|there|by the [a-z]+|next to the [a-z]+|near the [a-z]+|in the (?:middle|corner))$"):
		return row.call("there? yes. i think it would like that.|hm. let me stand there a moment. yes. good.", "there? i like it. good light, good traffic.|yes. i'd have said that. in a second.", "idea")
	if is_.call("^(?:how|what) about (?:we |you )?[a-z]+") and word == "":
		return row.call("hm. yes. why not that.|i didn't think of that. now i do.", "ooh. go on.|could work. could be great.", "idea")
	if is_.call("^i(?:'ll| will)? (?:pick|choose|take|go with|say|vote for) .+"):
		var picked := Talking.sayable(YourWords._has("(?:pick|choose|take|go with|say|vote for) (?:the |an? )?(.+)$", said).get_string(1))
		if picked.length() < 40:
			return row.call("%s. good. then it's that.|%s? okay. i was leaning that way, too." % [picked, picked], "%s! bold.|%s. locked in. no take-backs." % [picked, picked], "happy")
	# --- questions
	var turn := turned(said) if said.split(" ").size() > 2 else ""
	var what_if := YourWords._has("^(?:what (?:happens|would happen|will happen|would you do|will you do|do you do|if)|imagine|suppose|what'll happen)(?: if| when)? ((?:i|we|you|he|she|it|they|someone|somebody|the [a-z]+|my [a-z]+|your [a-z]+|there|everyone|nobody) .{3,40})$", said)
	if what_if:
		var it := turned("if " + what_if.get_string(1))
		if it != "":
			return row.call("%s? then i'd look at you for a very long time.|%s? then nothing would be where it was.|%s? let's not. or, only a little." % [it, it, it], "%s? then i'd need a bigger pencil.|%s? then we'd both have a story to tell.|%s? somebody should try. not me. you." % [it, it, it], "idea")
	if turn != "" and x == "" and _m._rng.randf() < 0.75 and is_.call("^(?:do|did|have|are|were|will|would|could|can|should|don't|didn't|won't|can't) you\\b"):
		if is_.call("^(?:can|could|would|will|won't|can't) you\\b"):
			return row.call("%s? i never tried. i want to, now.|%s? maybe. my paws are small, but they're patient." % [turn, turn], "%s? give me a day and some snacks.|%s? probably. i'm good at things i never did." % [turn, turn], "idea")
		if is_.call("^(?:have|did|were|didn't) you\\b"):
			return row.call("%s? not that i remember. and i remember most things.|%s? not yet, i think. should i?" % [turn, turn], "%s? maybe. who's asking?|%s? not today. the night's long, though." % [turn, turn], "idea")
		return row.call("%s? a little. more in the evening.|%s? i think so. not every day.|%s? yes. don't you?" % [turn, turn, turn], "%s? sometimes. don't tell the cat.|%s? who doesn't?|%s? depends on the snacks." % [turn, turn, turn])
	if is_.call("^(?:do|did|have|are|were|will|would|could|can|should|was|has|is|does|am|don't|aren't|isn't|didn't|won't|can't|wouldn't) you\\b|^you\\b") and (asks or not is_.call("^you\\b")):
		if is_.call("^(?:can|could|would|will|won't) you\\b"):
			if is_.call("\\b(?:help|try|teach|tell|explain|show)\\b"):
				return row.call("i can try. show me where to begin.|yes. together it's easier.", "for you? sure. where do we start?|i have paws and time. go.", "happy")
			return row.call("i never tried. i want to, now.|maybe. my paws are small, but they're patient.|i'll think about how that would go.", "give me a day and some blocks.|probably. i'm good at things i never did.|can i? let's find out.", "idea")
		if is_.call("^(?:have|did|were) you\\b"):
			return row.call("not that i remember. and i remember most things.|i think so. it was quiet, so i'm not sure.|not yet. should i?", "me? maybe. who's asking?|not today. the night is long, though.|once. it's a long story. ask the floor.", "idea")
		if is_.call("^(?:do|don't) you (?:want|need)\\b"):
			return row.call("yes, i think. if you're in it, too.|a little. yes. show me.", "want? always.|yes. what is it? yes.", "happy")
		if is_.call("^are you\\b|^aren't you\\b"):
			return row.call("sometimes. it changes with the light.|a bit. can you see it?|i think so. i never asked myself.", "depends who's looking.|on good days, yes.|ha. a little, yes.", "plain")
		if is_.call("^(?:should|would) you\\b"):
			return row.call("i think i would. slowly.|yes. but only if you stay for it.", "in a heartbeat.|for a good reason? yes.")
		return row.call("i think so. not every day.|a little. more in the evening.|yes. don't you?", "sometimes. don't tell the cat.|who doesn't?|yes. next question.", "plain")
	if is_.call("^(?:do|did|have|are|were|will|can|should|could|may|must|am) (?:i|we)\\b"):
		if is_.call("^(?:can|may|could|should) (?:i|we)\\b"):
			return row.call("yes. be careful with the corners.|i think you can. i'll watch.|yes. then tell me how it was.", "go ahead. i saw nothing.|sure. what's the worst that happens?|why not? i would.", "happy")
		return row.call("i think so. you know better than me.|maybe. does it feel like it?", "looks like it from down here.|i'd say yes. i usually do.", "plain")
	var others := YourWords._has("^(?:(what|who|whom|whose|where|when|why|how|which)(?:'s|'re)?(?: (?!do\\b|does|did|is|are|was|were|has|have|will|would|can|could|should)[a-z]+){0,3} )?(?:(?:do|does|did|is|are|was|were|has|have|had|will|would|can|could|should|might|must)(?:n't)? )(he|she|they|his|her|their|(?:my|your|our|the|this|that|those|these) (?:[a-z]+ )?(?:wife|husband|mom|mother|dad|father|parents|brothers?|sisters?|son|daughter|kids?|boss|friends?|girlfriend|boyfriend|neighbors?|teachers?|doctors?|man|men|guy|guys|woman|women|girl|girls|boy|boys|people|person|driver|police|owner|manager)|everybody|everyone|anybody|anyone|somebody|someone|people)\\b", said) if asks else null
	if others: # "did he sign it?" "what did they say?"
		var one := others.get_string(2)
		var them: String = "her" if one in ["she", "her"] or YourWords._has("(?:wife|mom|mother|sister|daughter|girlfriend|woman|girl)$", one) else ("him" if one in ["he", "his"] or YourWords._has("(?:husband|dad|father|brother|son|boyfriend|man|guy|boy)$", one) else "them")
		match others.get_string(1):
			"what", "which":
				return row.call("i didn't hear it from here. what do you think?|that's still in %s head. i only see it from the outside.|i don't know. what would you have done?" % them.replace("him", "his").replace("them", "their"), "no idea, i wasn't in the room. were you?|you tell me! i only get half the story down here.|knowing people? something with a form to fill in.", "idea")
			"why":
				return row.call("maybe there was a small reason, and it grew.|i don't know %s well enough. did you ask?|people keep their reasons under things. like me with stones." % them, "somebody was hungry. it's always that.|ask %s. and then don't believe the first answer.|because nobody stopped them?" % them, "idea")
			"how":
				return row.call("a little every day, maybe. that's how most things go.|i'd like to have watched that. do you know it?|carefully, i hope.", "with luck and a good night's sleep. my guess.|no clue. impressive, though.|same way i do things: first wrong, then right.", "idea")
			"where", "when":
				return row.call("i don't know. further than i can see from here.|somewhere i haven't been. did you look?", "not here, i'd have noticed. i notice pockets.|no idea. want to send somebody?", "idea")
			"who", "whom", "whose":
				return row.call("somebody i haven't met, i think. who would you say?|i only know three. you, me and him.", "don't look at me. i was here. all day.|my guess? the quiet one. it's always the quiet one.", "idea")
		return row.call("i wasn't there. what does your belly say?|i only know %s from what you tell me. i'd guess yes.|maybe. you know %s, i don't. what do you think?|if it was me, yes. but i'm small and i say yes a lot." % [them, them], "wouldn't surprise me. does it surprise you?|i'd bet a snack on it. a small snack.|no idea. i never met %s. should i have?|you'd have to ask %s. bring cookies." % [them, them], "idea")
	if is_.call("^why\\b|\\bhow come\\b"):
		if is_.call("\\byou\\b|\\byour\\b"):
			if is_.call("^why (?:haven't|didn't|don't|won't|aren't|can't|couldn't|wouldn't|weren't) you\\b"):
				return row.call("i forgot. something else was louder.|because then i'd have to stop what i'm doing. i'm bad at stopping.|should i? nobody told my paws.|i thought about it. then i was somewhere else.", "i was busy. with being busy.|nobody asked me twice.|it's on my list. under snacks.|because then i'd have nothing left for tomorrow.", "idea")
			return row.call(_m.talking.now.reason() if _m._rng.randf() < 0.3 and is_.call("\\b(?:doing|going|looking|building|making|sitting|standing)\\b") else "it felt right. i didn't plan it.|i don't know. my paws knew before me.", "because i could.|does it need a reason? fine. it looked good.", "idea")
		return row.call("i don't know. i ask myself that, too.|i think because somebody wanted it like that once.|good question. i'll carry it around for a while.", "somebody thought it was a good idea. it's always that.|nobody knows. and whoever does wants money.|hm. i'll ask the big screen.", "idea", "look up" if x != "" and asks else "nothing")
	if is_.call("^(?:how (?:many|much|big|far|long|old|tall|fast|often|high|deep|heavy))\\b"):
		return row.call("more than i can count on my paws.|i'd have to look. i want to know it exactly.|i don't know. bigger than me, i think.", "more than you'd think, less than i'd like.|i'd measure it, but i lent out my ruler.|let me look that up before i lie.", "idea", "look up" if x != "" else "nothing")
	var how_is := YourWords._has("^how (good|bad|great|hard|easy|smart|strong|brave|cute|cool|sure|happy|tired|hungry|bored|busy|dangerous|weird|scary|difficult|cold|warm|hot|important|serious|close|real|soft|loud) (?:is|are|was|were|do|does|can|would|will)\\b", said)
	if how_is:
		var so := how_is.get_string(1)
		return row.call("medium %s. more on some days.|%s enough. i think.|a bit %s on the left side. the rest i don't know yet." % [so, so, so], "very %s. or not at all. depends who asks.|on a scale of one to raccoon? solid seven.|%s enough for this neighborhood." % [so, so], "idea")
	if is_.call("^how\\b"):
		return row.call("slowly, i think. one cube after the other.|i never saw it done. should we try?|i'd start in a corner and see.", "with patience and a good plan. i have one of those.|you do it once badly, then once well.|carefully. or fast. never in between.", "idea", "look up" if x != "" else "nothing")
	if is_.call("^when(?:'s|'re)?(?: (?:is|are|was|were|do|does|did|will|would|can|could|should|has|have|shall)\\b|$)|^when's\\b|\\bwhat time\\b"):
		return row.call("soon, i think. i'm not good with when.|when it's ready. i can tell by the smell.", "later. everything good is later.|ask the big screen. it has the time.", "plain")
	if is_.call("^where\\b"):
		return row.call("somewhere in here. things don't go far.|i don't know. should we look?", "if it's not here, i didn't take it.|not in my pockets. i checked.", "idea")
	if is_.call("^(?:who|whose)\\b"):
		return row.call("i only know three. you, me and him.|somebody i haven't met. what are they like?", "never met them. do they owe me something?|don't know. friend of yours?", "idea", "look up" if x != "" else "nothing")
	if is_.call("^(?:what if|imagine|suppose)\\b"):
		return row.call("then i'd want to see it from below.|oh. now i can't stop thinking about that.|then everything would sound different.", "then i'd need a bigger pencil.|ha. i'd sell tickets.|then somebody has to build it. so, me.", "idea")
	if is_.call("^(?:what|which)\\b"):
		if is_.call("\\byou\\b|\\byour\\b"):
			return row.call("hm. let me think. probably the quiet one.|i don't have one yet. do you?|that changes. today it's the small one.", "the shiny one. it's always the shiny one.|all of them. next question.|hard to pick. what's yours?", "idea")
		return row.call("i don't know. i want to know it now, too.|i'd have to look at it for a while.", "no idea. sounds expensive.|ask me tomorrow. i'll know it then.", "idea", "look up" if x != "" else "nothing")
	var subj := YourWords._has("^(?:i (?:think|guess|feel like) (?:that )?)?(?:the |my |your )?([a-z' -]{3,24}?) (?:is|are|was|were|looks?|sounds?|tastes?|smells?) ((?:so |really |very |just |kind of |a bit |pretty |kinda |super |too |such |not )*)([a-z]+)$", said)
	if subj and Takes.sort_of(subj.get_string(1)) != "" and not subj.get_string(1) in ["this", "that", "it", "they", "these", "those", "everything", "you", "he", "she", "one"]:
		var bad: bool = (subj.get_string(3) in BAD) != subj.get_string(2).contains("not ")
		var how := subj.get_string(2).replace("so ", "").replace("really ", "").replace("very ", "") + subj.get_string(3)
		var rest := PackedStringArray()
		for text in Takes.on(subj.get_string(1), _m.whose).split("|"):
			text = RegEx.create_from_string("^[a-z' -]{2,26}[?.!] ").sub(text, "")
			text = ("%s? " % how if bad or _m._rng.randf() < 0.3 else ("yes. " if cat else "right? ")) + text
			if text.length() <= 84:
				rest.append(text)
		if not rest.is_empty():
			x = subj.get_string(1)
			return row.call("|".join(rest), "|".join(rest), "idea" if bad else "happy")
	var tells := YourWords._has("^(?:it's|its|it is|that's|it was) (?:all |mostly |kind of |sort of )?(?:about|on|called|named) (?:the |an? )?([a-z0-9' -]{2,30}?)(?: (?:that|who|which|where|and|in) .*)?$|^(?:the (?:topic|subject|theme) is|we (?:talk|talked|learn|learned) about) (?:the |an? )?([a-z0-9' -]{2,30})$", said)
	if tells:
		x = (tells.get_string(1) + tells.get_string(2)).strip_edges()
		var it := Talking.sayable(x)
		return row.call("%s? tell me the one part you'd keep.|%s. okay. i'm listening. start in the middle, if you want." % [it, it], "%s! and who wins?|%s? skip to the good part." % [it, it], "idea")
	var called := YourWords._has("^(?:his|her|its|their|the (?:dog|cat|puppy|kitten|baby)'s) name(?:'s| is| was) ([a-z][a-z' -]{1,20})$|^(?:he|she|it)(?:'s| is) (?:called|named) ([a-z][a-z' -]{1,20})$|^(?:i|we) (?:named|called) (?:him|her|it|them) ([a-z][a-z' -]{1,20})$", said)
	if called:
		var it := Talking.sayable((called.get_string(1) + called.get_string(2) + called.get_string(3)).strip_edges())
		x = ""
		return row.call("%s. that's a good one. i said it twice, quietly.|%s? hello, %s. from here." % [it, it, it], "%s! solid name. looks good on a door sign.|%s. i'd carve that somewhere." % [it, it], "happy")
	var works := YourWords._has("^i (?:work|worked|used to work) (?:in|at|as|for|with|on) (?:the |an? )?([a-z' -]{2,28})$", said)
	if works:
		var it := Talking.sayable(works.get_string(1))
		return row.call("%s? what's the quietest part of the day there?|%s. do your paws get tired from that?" % [it, it], "%s! so you know how things really work.|%s? and nobody told me? we could team up." % [it, it], "idea")
	# --- what is asked for
	if is_.call("^(?:please |can we |could we |let's |let us |we should |we could |we can |we have to |we need to |shall we )"):
		if is_.call("^(?:let's |let us )?not\\b|\\bnot\\b"):
			return row.call("okay. then we don't.", "fine. we never spoke of it.")
		return row.call("yes. you first, i'm right behind you.|okay. i was hoping you'd say something like that.|together? yes.", "deal. i was bored anyway.|yes. but i get to hold the map.|let's. before somebody says no.", "happy", "follow")
	var mine := YourWords._has("^my (?:favou?rite|best) [a-z]+(?: [a-z]+)? (?:is|are|was) (?:the |an? )?(.{2,30})$", said)
	if mine:
		var it := Talking.sayable(mine.get_string(1))
		return row.call("%s? okay. now i'll think of you when i see that.|%s. that fits you. from the outside, too." % [it, it], "%s? respectable.|%s. noted, in ink." % [it, it], "happy")
	if is_.call("^i(?: really| just)? (?:need|want|wish for|could use)\\b(?! to\\b)|^i(?:'d| would) (?:like|love)\\b"):
		return row.call("you do? then we find you one. where should it be?|okay. tell me how it looks in your head.", "leave it to me. any wishes? color? size?|say no more. no, wait. say a bit more.", "idea")
	# --- what you tell
	if is_.call("^(?:i(?:'m| am) (?:going to|gonna|about to|trying to|planning to)|i(?:'ll| will)\\b|i want to\\b|i(?:'d| would) like to\\b|i have to\\b|i need to\\b|i(?:'ve)? got to\\b|i gotta\\b)"):
		return row.call("okay. tell me how it goes.|good. i'll be here, and i'll want to hear about it.|do it slowly. then it lasts longer.", "go for it. bring me back something.|good plan. need an extra pair of paws?|i'd like to see that.", "happy")
	if is_.call("^(?:i (?:don't|do not|can't|cannot|didn't|couldn't|won't|never|haven't|hate)\\b)"):
		return row.call("that's all right. you don't have to.|me neither, some days.|hm. is it heavy? you can put it down here.", "so what? you have other talents.|happens to the best. to me, twice.|forget it, then. more for the others.", "plain")
	if is_.call("^i(?:'m| am| want| started|'ve been| have been| am trying|'m trying)? (?:learning|to learn)\\b|^i(?:'m| am) (?:practicing|studying|teaching myself)\\b"):
		return row.call("learning is the best part. show me when it wobbles, too.|slowly is fine. slowly is how it stays.|oh. teach me the first bit?", "ha, good. i learned everything by doing it wrong first.|show me what you've got so far. no laughing. promise.|practice on me. i'm a great audience.", "happy")
	var echo := echoes(said)
	if not echo.is_empty():
		x = ""
		return row.call(echo[0], echo[1], echo[2])
	var take := Takes.on(Takes.about_in(said), _m.whose)
	if take != "":
		x = Takes.about_in(said)
		return row.call(take, take, "idea")
	if is_.call("^i (?:just |already |finally |also |really |once |actually )*(?:(?!need|feed|speed|bleed|breed)[a-z]+ed|went|saw|made|got|had|ate|bought|found|did|was|took|came|heard|met|won|lost|read|wrote|drew|built|broke|forgot|slept|woke|told|thought|saw|drove|flew|ran|sat|spent|sent|left|kept|began|started|finished|have|'ve)\\b|^i've\\b"):
		return row.call("really? was it big?|you did? how did it feel?|i would have liked to see that.|oh. and then?", "no way. and then?|you did that? without me?|nice. i want the long version.|and? did you keep it?", "happy" if _m._rng.randf() < 0.5 else "idea")
	if is_.call("^i(?:'m| am)\\b"):
		return row.call("you are? i think i can see it.|okay. then i know that about you now.|good to know. i'm a cat.", "you too? small world.|noted. i'm a raccoon, in case that helps.|that explains the hands.", "plain")
	var how_so := YourWords._has("^(?:i think |i guess |honestly |but |and |because |to me )*(?:they|it|that|those|these|this|he|she)(?:'re|'s| are| is| was| were| looks?| sounds?| feels?| seems?) (?:not |so |really |very |just |kind of |a bit |a little |pretty |kinda |super |too |all |quite |always |still |even )*([a-z]{4,16})$", said)
	if how_so and Spelling.is_a_word(how_so.get_string(1)) and not how_so.get_string(1) in ["true", "right", "wrong", "fine", "okay", "good", "here", "there", "mine", "yours", "over", "done", "gone", "this", "that", "enough", "about", "like"] and not Kinds.is_a_thing(how_so.get_string(1)):
		var so := how_so.get_string(1)
		var not_so: bool = said.contains(" not ")
		if so in BAD or YourWords._has("^(?:un|dis)[a-z]{5,}$|(?:less|ful of it)$", so) or how_it_is(said) == "bad":
			return row.call("%s. hm. can one do something about it?|%s? oh. for you, or for everybody?|not nice, then. does it stay like that?" % [so, so], "%s? says who? you? then it counts.|%s. okay. do we fix it or do we leave?|ugh. %s things. i have a drawer for those." % [so, so, so], "idea")
		if not_so:
			return row.call("not %s? then what is it, a little?|no? hm. i'd have thought so." % so, "not %s? give it time.|not even a bit %s? huh." % [so, so], "idea")
		return row.call("%s? yes. i can see that.|%s. that's a good word for it.|%s? how did you notice?" % [so, so, so], "%s! that's the word.|%s? go on, i'm interested.|%s. yes. i was going to say that." % [so, so, so], "happy")
	var they := YourWords._has("^(?:i think |i guess |i feel like |i find |honestly |but |to me )*(?:they|it|that|those|these|he|she)(?:'re|'s| are| is) (?:so |really |very |just |kind of |a bit |pretty |kinda |super |too )*(boring|stupid|ugly|scary|weird|gross|loud|annoying|dumb|overrated|slow|funny|cool|cute|nice|great|amazing|awesome|interesting|beautiful|pretty|fast|smart|old|delicious|tasty|creepy|dangerous|useful|important|sad|soft|huge|big|tiny|small)$", said)
	if they:
		var so := they.get_string(1)
		if so in ["boring", "stupid", "ugly", "gross", "annoying", "dumb", "overrated", "loud", "slow"]:
			return row.call("%s? hm. maybe you only met the wrong ones.|%s to you. i'd still look at the corners." % [so, so], "%s? that's what they want you to think.|%s, fine. but could be worth something." % [so, so], "idea")
		return row.call("%s. yes. that's the so i was looking for.|yes. %s in a quiet way." % [so, so], "%s? totally.|%s, yes. we should have some." % [so, so], "happy")
	if is_.call("^i (?:think|guess|bet|feel|believe|hope|wish|wonder|know|suppose|say)\\b"):
		return row.call("you think a lot. i like that about you.|hm. i think so, too. since just now.|i'll think about it, too. then we're two.", "could be. i've seen stranger things.|you may be onto something.|bold. i like it.", "idea")
	if is_.call("^(?:i|my|me|we|our)\\b"):
		return row.call("tell me more. i'm listening with both ears.|oh. i didn't know that about you.|and how is that?", "go on. i'm all ears. small ones.|okay, i'm following. mostly. go on.|huh. i want the rest of that, too.", "idea")
	if is_.call("^(?:he|she|they|his|her|their|someone|somebody|people|everyone|everybody|nobody|my (?:mom|dad|brother|sister|friend|boss|teacher|wife|husband|dog|cat))\\b"):
		return row.call("are they nice to you?|i'd like to see them. from a corner.|and what did you do?", "do i know them? should i?|sounds like somebody i'd trade with.|and you let them?", "idea")
	if is_.call("^you(?:'re| are)?\\b"):
		return row.call("me? do you think so?|i didn't know that about me. thank you.|maybe. i'll look in the shiny tower.", "me? always.|you noticed. took you long enough.|says who? oh. you.", "idea")
	if is_.call("^(?:it|this|that|there|these|those|the|everything|everyone|its|it's|that's|there's)\\b"):
		if many != "":
			return row.call("%s. yes. i see what you mean.|i'll look at %s differently now." % [many, many], "%s, huh? i can work with that.|true. there's something about %s." % [many, many], "idea")
		if is_.call("n't\\b|\\bnot\\b|\\bno\\b|\\bnever\\b"):
			return row.call("no? hm. and is that okay with you?|not? then something is missing there.|hm. should it be?", "no? shame. or good. which one?|not yet, anyway.|no? says who? they should ask me first.", "idea")
		return row.call("is it? then i'll keep that in my head, near the front.|hm. and how did you find out?|okay. and what does it do to you?|yes. i thought that, too.|oh. was it always like that?", "can't argue with that.|huh. and who decided that?|good to know. i never know such things.|is it? and what do we do about it?|okay. and then?", "idea")
	if asks:
		return row.call("i think so. what do you think?|maybe. i'd say yes, but softly.|i don't know. i'd like it if it was yes.|hm. it feels more like no. but a friendly no.|only time knows that, and it's asleep.", "could be. what do you say?|i'd put a button on yes.|fifty fifty. so: yes.|the cat would know. it won't tell, though.|probably. most things turn out like that.", "idea")
	if x != "":
		return row.call("%s. that's a good word to have in the mouth.|%s? i can think about that all day." % [many, many], "%s. go on, i'm listening.|%s! now you have my attention." % [many, many], "idea")
	if is_.call("^(?:(?:much |way |a bit |a little )?(?:bigger|smaller|taller|faster|slower|louder|better|higher|lower|more|less|closer|left|right)\\b ?)+$|^(?:a (?:bit|little) )?(?:more )?to the "):
		return row.call("what should be %s? look at it and say it again.|%s. okay. show me what." % [said, said], "%s? point at it.|%s what? i'm listening." % [said, said], "idea")
	if said.split(" ", false).size() <= 2:
		return row.call("mhm. yes.|okay. i like that.|yes. that.", "ha. yes.|you said it.|sure. why not.", "plain")
	return row.call("i'm listening. tell me more.|oh. and then?|i'll keep that in my head for later.", "go on, i'm listening.|ha. and then what?|now that's a sentence. keep going.", "idea")


const DOING := "add|ask|begin|borrow|breathe|bring|buy|call|carry|catch|check|choose|clean|click|close|come|cook|count|cut|do|draw|drink|drop|eat|explain|fill|find|finish|fix|fold|follow|get|give|go|grab|hand|hang|hide|hold|ignore|imagine|jump|keep|leave|lift|listen|lock|look|make|mind|mix|move|open|order|paint|pass|pay|pick|play|press|promise|pull|push|put|read|relax|remember|repeat|return|ring|roll|run|save|say|send|set|show|shut|sign|sit|skip|slow|smell|speak|spell|spin|stand|start|stay|stir|stop|study|swim|switch|take|talk|taste|tell|think|throw|touch|try|turn|type|use|wait|wake|walk|wash|watch|wear|wipe|work|write"

static var _shapes: Array = []


## The answers of data/forms.txt that fit the shape of a sentence: [as cat, as raccoon, tone], or [].
static func by_shape(said: String, asks: bool) -> Array:
	if _shapes.is_empty():
		for line in FileAccess.get_file_as_string("res://data/forms.txt").split("\n"):
			match line.left(2):
				"- ", "? ": _shapes.append({"asks": line[0] == "?", "is": RegEx.create_from_string(line.substr(2)), "tone": "idea"})
				"= ": _shapes[-1].cat = line.substr(2)
				"~ ": _shapes[-1].raccoon = line.substr(2)
				"+ ": _shapes[-1].tone = line.substr(2)
	for s: Dictionary in _shapes:
		var fits: RegExMatch = s.is.search(said) if s.asks == asks else null
		if fits == null:
			continue
		var it := ""
		if s.is.get_group_count() > 0 and fits.get_string(1) != "":
			it = Talking.sayable(turned(fits.get_string(1)) if turned(fits.get_string(1)) != "" else fits.get_string(1)).strip_edges()
		var lines := []
		for who: String in ["cat", "raccoon"]:
			lines.append("|".join(Array(s[who].split("|")).filter(func(l: String) -> bool: return (it != "" or not l.contains("{1}")) and l.length() + it.length() < 88).map(func(l: String) -> String: return l.replace("{1}", it))))
		if lines[0] != "" and lines[1] != "":
			return [lines[0], lines[1], s.tone]
	return []


## What you ask of it that it has no way to do, or that it shouldn't do: [as cat, as raccoon, tone], or [].
static func _told_to(said: String) -> Array:
	if YourWords._has("^(?:have|enjoy|get home|drive|fly|travel|sleep) (?:an? |the |your |well|safe)", said):
		return ["i will. and you, too.|thank you. i'll take the slow way, so it lasts.|oh. you, too. twice.", "always do. you, too!|thanks! bring me one of the small ones.|you, too. don't do anything i'd do.", "happy"]
	var no := YourWords._has("^(?:please |just |and |so |hey )*(?:don't|do not|never|stop|quit|no more) (?!worry|know|think so|care|get it|understand|mind|mention)([a-z]+)(?: .*)?$", said)
	if no and YourWords._has("^(?:%s|be|worry|forget|let|lose|tease|laugh|lie|nosey|nosy|[a-z]+ing)$" % DOING, no.get_string(1)):
		return ["okay. i won't.|i wasn't going to. but it's good that you say it.|no? okay. then i put that thought down here.|okay. paws off.", "fine. i never did. you saw nothing.|alright, alright. i'll stop before i start.|not even a little? okay. okay.|noted. under things not to do. long list.", "plain"]
	var do := YourWords._has("^(?:please |just |and |so |then |now |hey |first |ok )*(%s) (?!me$|it$|that$|this$)(.+)$" % DOING, said)
	if do and YourWords._has("\\b(?:is|are|was|were|i|does|did)\\b", said) == null and YourWords._has("^(?:about|on|up$|like|of|makes?|good|time|day)\\b", do.get_string(2)) == null:
		var it := do.get_string(1)
		return ["%s? okay. show me the first bit, then i do the rest.|hm. i never had to %s that. how does one start?|i'll try. slowly, so you can say stop." % [it, it] if not it in ["go", "come", "do", "think", "relax", "listen", "wait", "sit"] else "okay. i'll try. say when it's right.|like this? ... no. almost. again.|i'll try. slowly, so you can say stop.", "sure. and in what order?|on it. as soon as i know what it is.|you say it like it's easy. okay. watch me.|i can do that. probably. stand back.", "idea"]
	return []


## What you say about it, however you put it: "you should ...", "you'll ...", "you don't have to ...". [as cat, as raccoon, tone], or [].
static func _said_of_me(said: String) -> Array:
	said = RegEx.create_from_string("^(?:i think|i guess|i bet|i know|maybe|because|if you ask me|honestly|then|now|first|next time)[, ]+(?=you)").sub(said, "")
	if YourWords._has("^you\\b", said) == null or YourWords._has("^you (?:know|see|two|guys|are the|and)\\b", said):
		return []
	var rows := [
		["^you (?:should|could|would|must|might)(?:n't| not)?(?: have|'ve) (?!to\\b|an?\\b|the\\b|some|more)", "i know. i was somewhere else. what did i miss?|should i have? tell me, then it's nearly the same.|yes. i think about that, too, now.", "and nobody called me? unbelievable.|next time, wake me up for that.|i know, i know. i was busy being handsome.", "idea"],
		["^you (?:don't|do not|won't|will not|didn't|never) (?:really |even |actually )?(?:need|have) (?:to\\b|that|it|any)", "then i won't. that was easy.|okay. one thing less in my ears.|no? good. i was already half doing it.", "even better. i was tired already.|music to my ears. less work.|deal. i'll use the time for a snack.", "happy"],
		["^you (?:should not|shouldn't|must not|mustn't|better not|'d better not|can't just)\\b", "no? okay. then i stop, if i'm doing it.|good to know. i'll put a small warning next to it.|hm. is it dangerous, or only rude?", "shouldn't i? that makes it more interesting.|okay, okay. my paws are up.|fine. but i want it in writing.", "idea"],
		["^you(?:'d better| should| better| ought to| must| have to| need to| gotta|'ve got to| could always| might want to)\\b", "i should? okay. i'll try it once and look how it feels.|maybe. will you stay close, if i do?|hm. today, or when i'm bigger?|you're probably right. i'll think about it while i walk.", "should i? sounds like work. okay. maybe.|good tip. i'll pretend it was my idea.|and you'd watch? then yes.|i'll put it on the list. near the top. ish.", "idea"],
		["^you (?:can't|cannot|can not|couldn't)\\b", "not yet. i'll look at it again when i've slept.|can't i? hm. i want to see where it stops.", "watch me. or don't. but watch me.|can't? that's a word for other raccoons.", "idea"],
		["^you (?:can|could|may|are allowed to)\\b", "can i? that's nice of you.|okay. i'll remember that i can.|really? then i'll do it when it's quiet.", "can i? careful. i take people up on things.|don't mind if i do.|good. i was going to anyway.", "happy"],
		["^you(?:'ll| will| won't|'re going to| are going to|'re gonna)\\b", "will i? you know more than me. i only see until there.|okay. then i'm ready when it comes.|oh. should i do something for that, or does it just come?", "will i? put a snack on it.|is that a promise or a warning?|you've seen the future? what am i wearing?", "idea"],
		["^you(?:'d| would| wouldn't| might)\\b", "maybe i would. you know me better than my own tail.|i'd have to be there to know. but i think so.", "that does sound like me.|would i? ha. yes. probably twice.", "idea"],
		["^you(?:'re| are) (?:just |always |still |already |only |not )*[a-z]+ing\\b", "am i? i didn't notice. my paws do that alone.|yes. is it okay? i can do it quieter.|a little. it helps me think.", "am i? and nobody stopped me?|yes. and i'm good at it.|busted. want to join?", "idea"],
		["^you(?:'re| are) (?:mine|my [a-z]+|part of|one of|stuck with)\\b", "yes. and you're mine. that's how it goes, both ways.|i am? okay. i like where that puts me.|good. then i know where i belong.", "and you're mine. no refunds.|lucky you. lucky me, too.|deal. it's official. where do i sign?", "happy"],
		["^you(?:'re| are) (?:not |so |too |very |really |just |a bit |kind of |pretty |quite )*(?:late|early|loud|quiet|slow|fast|close|far|short|tall|small|big|heavy|dirty|wet|lost|wrong|right|funny|serious|busy|free|ready|safe|alone|new|old|young)$", "am i? from here it feels just right.|a little. i can be less of it, if you want.|yes. it came like that.", "it's my best side.|am i? compared to who?|guilty. want to do something about it?", "idea"],
		["^you (?:always|never|usually|often|sometimes|keep|only|still)\\b", "do i? i'll look at myself for a day.|that's how it's nice for me. is it nice for you, too?|you noticed that? nobody ever tells me.", "it's called style.|do i? sounds like me.|you keep count? i'm touched.", "idea"],
		["^you(?:'ve| have) got\\b|^you have (?:an? |the |some |more |no |such |too |very |so )", "do i? let me look. oh. yes.|yes. i take it with me wherever i go.|is that good to have? then i'm glad.", "do i? where? since when?|yes, and it's not for sale. well. make an offer.", "happy"],
		["^you (?:just |already |really |almost |nearly |finally |even )*(?:were|did|didn't|weren't|had|went|made|took|came|said|told|broke|ate|lost|won|found|left|forgot|fell|ran|saw|wrote|threw|gave|kept|stole|slept|woke|let|knew|got|used|missed|[a-z]{3,}ed)\\b|^you(?:'ve| have) [a-z]+(?:ed|en|ne)\\b", "did i? i remember it a bit differently. softer.|yes. was that okay?|oh. you saw that. i was hoping you'd look just then.", "maybe i did. maybe it was the cat.|did i? sounds like something i'd do.|allegedly. i want to see the evidence.", "idea"],
	]
	for one: Array in rows:
		if YourWords._has(one[0], said):
			return [one[1], one[2], one[3]]
	return []


## What it says to something you tell, with your own words in it: [as cat, as raccoon, tone], or [].
func echoes(said: String) -> Array:
	var back := said_back(said)
	if back == "":
		return []
	var it := back.trim_suffix("?")
	var mood := how_it_is(said)
	var to_come := YourWords._has("^(?:you're|you|he's|she's|they're|we're) (?:going to|gonna|will|about to|planning|starting)\\b|^(?:you|he|she|they|it)'ll\\b|\\b(?:tomorrow|next (?:week|month|year)|soon|later|tonight)\\b", it) != null
	var other := YourWords._has("^you\\b", it) == null
	var ways := ["", "", "idea"]
	match mood:
		"bad": ways = ["%s? oh no. how is it now?|%s. oh. that's a heavy one. sit with me.|%s? that isn't nice at all.|oh. %s. do you want to be quiet about it, or loud?|%s? and nobody asked you first?", "%s? ouch. who do i talk to about that?|%s?! no. unacceptable. sit down.|%s. rough. want a snack or revenge?|hold on. %s?! and then what did you do?|%s? that's going on the list. there's a list.", "sad"]
		"good": ways = ["%s? oh! say it again, slower.|%s. that's a good one. i'll think of it later, too.|%s? oh, that's nice. that's really nice.|oh. %s. my ears went up by themselves.", "%s? look at you!|%s! and you say that so calmly?|%s? ha! i knew it was a good day.|%s! that calls for a snack. for both of us.", "happy"]
		_:
			if to_come:
				ways = ["%s? are you looking forward to it?|%s. oh. what's the first thing you'll do?|%s? then i want to hear about it after.|%s. good to know. i'll think of you when it's time.", "%s? nice. need a hand? a paw?|%s! bring me something. anything.|%s? bold plan. i support it.|okay, %s. and what's the backup plan?", "happy"]
			elif other:
				ways = ["%s? i didn't know that.|%s. hm. what made you think of it?|%s? is that a good thing?|%s. okay. i put that next to the other things i know.|oh. %s. tell me more about that.", "%s? says who?|%s. sounds like there's more to it. is there?|%s? now i want to know why.|%s. good to know. never know when one needs that.|%s? huh. the cat should hear this.", "idea"]
			elif YourWords._has("^you(?:'re|'ve)?\\b.*\\b(?:[a-z]{3,}ed|were|had|got|went|made|took|came|said|told|broke|ate|lost|won|found|left|forgot|fell|bought|sold|quit|ran|saw|wrote|threw|gave|kept|stole|spent|slept|woke|met|did|didn't|weren't|drove|flew|sat|stood|heard|thought|brought|taught|caught|built|drew|sent|paid|put|cut|hit|let|read)\\b", it):
				ways = ["%s? and how was that?|%s. hm. and then?|%s? just like that?|%s. i like to picture that. were you alone?|%s? how did you feel after?|oh. %s. what's the part you still think about?", "%s? huh. and then what?|%s? i need the long version.|%s. as one does. and?|%s? you're full of surprises.|%s? on purpose?|okay. %s. and was it worth it?", "idea"]
			elif YourWords._has("^you're (?:just |still |already |also |only |not )*[a-z]+ing\\b", it):
				ways = ["%s? right now?|%s. okay. i'll be quiet around it.|%s? and how is it going?|%s. can i watch from here?", "%s? live? as we speak?|%s. need an extra paw?|%s? how's that going?|%s. and you still talk to me. i'm touched.", "idea"]
			else: # it's like that, all the time
				ways = ["%s? since when?|%s. is it something you like?|%s? i didn't know that about you. now i do.|%s. okay. i put that next to the other things i know about you.|%s? how does that feel, from the inside?", "%s? and how's that working out?|%s. respect.|%s? huh. show me how sometime.|%s. noted. what else?|%s? there's a story behind that. i can smell it.", "idea"]
	return [ways[0].replace("%s", it), ways[1].replace("%s", it), ways[2]]


## "He broke my controller" -> "he broke your controller": who hears it like that knows it was heard. "" if it's too long or too muddled.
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


## The word in it that it could be about: something one can see or touch rather than anything else.
func _what_about(said: String) -> String:
	var known := _m.talking._a_thing_in(said)
	return known if known != "" and Gate.kind_words(known) else ""
