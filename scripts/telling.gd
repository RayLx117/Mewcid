class_name Telling
extends RefCounted
## You tell it something, over more than one sentence: about your grandma, your boss, the film from yesterday. This keeps the
## thread, so "she used to make the best cookies" is about her, and "what if she says no" is about the girl at your school.
## What people tell and how these two listen stands in data/tellings.txt. Days later they still ask how it went.

const FILE := "res://data/tellings.txt"
const LASTS := 260.0            # seconds until the thread is lost
const PATIENT := 4              # times in a row it only says "go on"
const SHE := "grandma grandmother nana granny mom mother aunt sister girlfriend wife daughter girl woman niece her lady"
const HE := "grandpa grandfather dad father uncle brother boyfriend husband son boy guy man nephew him"
const KEPT := 12

static var _themes: Array = []  # {"what", "tone", "starts": RegEx, "strict", "first": {}, "parts": [{"like": RegEx, "cat", "raccoon"}], "on": {}, "later": {}}
static var _any := {}

var what := ""                  # what it's about: "grief", "love", or nothing
var who := ""                   # and about whom
var stories: Array = []         # {"what", "who", "she", "day", "asked"}: what you told it, to ask about later
var _she := ""                  # "she", "he" or "they"
var _at := -1e6
var _on := 0
var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


## Sayings that are the beginning of a story: then it listens to that.
const INSTEAD := ["birthday soon", "like someone", "gone a while", "new dog", "got a pet", "i have a pet"]


static func themes() -> Array:
	if not _themes.is_empty():
		return _themes
	var theme := {}
	var part := {}
	for line in FileAccess.get_file_as_string(FILE).split("\n", false):
		if line.begins_with("#"):
			continue
		if line.begins_with("["):
			part = {}
			theme = {"what": line.get_slice("]", 0).trim_prefix("["), "tone": line.get_slice("] ", 1).strip_edges(), "first": part, "parts": [], "strict": false}
			if theme.what == "any":
				_any = theme
			else:
				_themes.append(theme)
		elif line.begins_with("starts"):
			theme.strict = line.begins_with("starts!")
			theme.starts = RegEx.create_from_string(line.substr(line.find(" ") + 1))
		elif line.begins_with("- "):
			part = {}
			var like := line.substr(2)
			if like == "goes on":
				theme.on = part
			elif like == "later":
				theme.later = part
			else:
				part.like = RegEx.create_from_string(like)
				part.asks_you = like.contains("you") or theme.what == "any"
				theme.parts.append(part)
		elif line.begins_with("= "):
			part.cat = line.substr(2)
		elif line.begins_with("~ "):
			part.raccoon = line.substr(2)
	return _themes


func is_on() -> bool:
	return what != "" and _m.feelings.age - _at < LASTS * maxf(_m.pace, 1.0)


## The other one stood there, too, and heard it.
func overhears(o: Telling) -> void:
	if not is_on() and o.is_on():
		what = o.what
		who = o.who
		_she = o._she
		_at = _m.feelings.age
		_on = o._on


func _theme() -> Dictionary:
	for t: Dictionary in themes():
		if t.what == what:
			return t
	return {}


## What it says to that, as a saying (see smalltalk.gd), or {} if that's nothing you tell it.
func hears(said: String, meant: Dictionary) -> Dictionary:
	said = said.strip_edges()
	var bare := RegEx.create_from_string("(?:[, ]+(?:you know|u know|ya know|(?<!best )man|dude|bro|buddy|lol|haha\\w*|though|tho|anyway)|, *right)$").sub(said.rstrip("?!., "), "")
	bare = RegEx.create_from_string("^(?:(?:hey|um+|uh+)[, ]+)+(?=\\S)").sub(bare, "")
	if bare == "" or YourWords._has("^(?:ok |okay |well |so |anyway,? |sorry,? |alright,? |i think )*(?:bye|goodbye|good night|gn|cya|see (?:you|ya)|(?:i )?(?:gotta|got to|have to|need to|should|must) (?:go|leave|run|head)\\b|i'm (?:off|leaving now|heading out)|talk later|later)", bare):
		return {}
	if _waits() and not (_m.talking.now.asked == "own" or _m.games.is_on()): # it asked something of its own
		return {}
	if what in ["", "my day"] and YourWords._has("\\b(?:the|that|your) [a-z]", bare) and YourWords._has("\\b(?:like|love|hate|nice|ugly|pretty|cool|cute|weird|big|small|good|bad|best|worst|beautiful|great|amazing|favorite|prefer|better)\\b", bare) and _m.refer.pick(said, [], false).named: # "i don't like the tree": the one that stands here
		what = ""
		return {}
	if what in ["", "my day"] and YourWords._has("\\b(?:can't find|cannot find|can not find|lost in|lost|looking for) (?:the|your|that) [a-z]", bare) and _m.refer.asks(said).get("what", "") in ["where", "lost in"]:
		what = ""
		return {}
	if not is_on() and YourWords._has("^(?:so |and |but |ok |hey |well |wait |yikes |oh )*(?:did|does|do|is|are|was|were|has|have|had|will|would|can|could|should)n?'?t? (?:he|she|they|it|there|the|that|this|we|any|some|somebody|someone|people|everyone|anyone|your|my|his|her|their)\\b", bare) and said.strip_edges().ends_with("?"): # it's asked, not told
		return {}
	var on := is_on()
	if not _m.smalltalk.last_kind in ["", "telling"] and not Ear.goes_on(bare, _m.smalltalk.last_kind).is_empty(): # "that was terrible": the joke, not your day
		return {}
	var whom := YourWords._has("\\b(?:my|our) (?:old |best |little |big |late |first )*(%s)\\b" % (HE + " " + SHE + " friend dog cat puppy kitten hamster bunny rabbit bird fish horse pet cousin teacher neighbor parrot turtle").replace(" ", "|"), bare)
	if whom:
		_whom = whom.get_string(1)
		_whom_at = _m.feelings.age
	var asks_you := YourWords._has("^(?:(?:so|and|but|ok|okay|hey|wait|then|well|no|yes|yeah|now|anyway|because)[, ]+)*(?:do|did|have|are|were|would|can|could|will|what|how|which|who|where|when|why)(?:'s|'d|'re|n't)?\\b(?! you (?:think|believe|know if|reckon) (?:he|she|they|it|i|we|that|this|there|my|the)\\b).*\\b(?:you|u)\\b", bare) != null
	if on and what != "grief" and YourWords._has("\\b(?:he|she|it|they) (?:just |has |had |recently |sadly |actually )*(?:died|passed(?: away)?|is dead|is gone(?: now)?|didn't make it|had to be put down)\\b", bare): # the one you were telling about
		for t: Dictionary in themes():
			if t.what == "grief":
				_begins(t, null)
				who = _whom if _m.feelings.age - _whom_at < 240.0 * maxf(_m.pace, 1.0) else ""
				_she = "she" if (" " + SHE + " ").contains(" " + who + " ") else ("he" if (" " + HE + " ").contains(" " + who + " ") or YourWords._has("\\bhe (?:just|has|had|recent|sadly|died|pass|is|did)", bare) else ("she" if YourWords._has("\\bshe\\b", bare) else "they"))
				if not stories.is_empty():
					stories.back().who = who
					stories.back().she = _she
				return _says(t, t.first)
	if on and not asks_you and what != "": # "i saw crumbs on your face" can be part of it
		var its := _part_for(_theme(), bare)
		if not its.is_empty() and not _is_about_us(said.replace("your ", "a ")):
			if what == "plan" and _parts.size() < 7:
				_parts.append(bare)
			return _says(_theme(), its)
	if _is_about_us(said):
		return {}
	var known := Ear.hears(bare, _m.whose, {})
	var sure: bool = known.get("score", 0.0) >= 0.97
	var starts := {}
	var hit: RegExMatch
	for t: Dictionary in themes():
		hit = t.starts.search(bare)
		if hit and not (t.what == "my day" and (on or meant.get("kind", "") in ["down", "glad", "tired", "in need", "sweet", "bye"] or known.get("score", 0.0) >= 0.8 or _waits() or _new_word(meant))):
			starts = t
			break
	if on:
		var now := _theme()
		if starts.is_empty() or starts.what == what:
			var its := _part_for(now, bare)
			if not its.is_empty():
				if what == "plan" and _parts.size() < 7:
					_parts.append(bare)
				return _says(now, its)
	if not starts.is_empty() and not (on and starts.what == what):
		_begins(starts, hit)
		var its := {} if starts.strict else _part_for(starts, bare)
		if its.is_empty():
			its = starts.first
			_found = PackedStringArray()
			if starts.what == "my day":
				var echo := _m.smalltalk.echoes(bare)
				if not echo.is_empty():
					its = {"cat": echo[0], "raccoon": echo[1]}
				elif YourWords._has("^(?:so |ok |well |and |oh |hey )*(?:(?:i|we)(?:'m| am|'re| are)|(?:my|our) [a-z]+(?: [a-z]+)? (?:is|are|keeps?|won't|has|have|smells?|looks?|hurts?)) ", bare):
					its = {"cat": "oh. since when?|is that good, or do we have to do something?|okay. and how is that for you?", "raccoon": "right now? as we speak? tell me more.|okay. is that a problem, or are we celebrating?|noted. need anything? snack? hammer?"}
		return _says(starts, its)
	if on and starts.get("what", "") == what and not starts.parts.is_empty(): # the same once more, in other words
		return _says(starts, _on_your_day(starts, bare))
	if not on and not (_m.talking.now.is_open() and _m.talking.now.kind in ["telling", "", "talk"]):
		return {}
	if not on and (sure or bare.split(" ").size() < 4):
		return {}
	if on and sure and not known.kind in ["agree", "exclaim", "disagree", "maybe", "not sure", "thanks", "how was yours", "sigh", "whatever", "it was good", "it was bad", "i am happy", "doing good", "why", "good idea"]:
		return {}
	var also := _part_for(_any, bare)
	if not also.is_empty():
		var out := _says(_any, also)
		if YourWords._has("^(?:anyway|anyways|whatever|never ?mind|enough|let's|new topic|moving on|but enough|that's it|that's all|end of story)", bare):
			what = ""
		return out
	if on and what != "plan" and not sure:
		var detail := _detail(bare, said)
		if not detail.is_empty():
			return detail
	if not on or _on >= PATIENT or sure or not _goes_with_it(said, meant):
		return {}
	_on += 1
	if what == "plan" and _parts.size() < 7:
		_parts.append(bare)
	return _says(_theme(), _on_your_day(_theme(), bare))


## An ordinary day has no part of its own for "I put salt on it before I tasted it": then it goes by your words.
func _on_your_day(theme: Dictionary, bare: String) -> Dictionary:
	if theme.what != "my day" or _m._rng.randf() < 0.2:
		return theme.on
	var echo := _m.smalltalk.echoes(bare)
	if not echo.is_empty():
		return {"cat": echo[0], "raccoon": echo[1]}
	match Smalltalk.how_it_is(bare):
		"bad": return {"cat": "oh. that's the part that pinches.|mm. i'm still here. what did you do then?|hm. can one do something about it, or only wait?", "raccoon": "ugh. of course that happened too.|okay, who do we blame? i'll start a list.|yikes. and you're still standing. respect."}
		"good": return {"cat": "oh. that's the good part. say it again.|then it turned nice after all.|i like where this goes.", "raccoon": "there it is! the good part!|ha! knew it. go on.|see? you had that coming."}
	return theme.on


## "Wonderwall." "Of a wolf." "Like five times." Only a word or two more about what you were telling: it takes them in.
func _detail(bare: String, said: String) -> Dictionary:
	if said.ends_with("?") or _waits() or _m.smalltalk.last_kind != "telling" and what != "my day" or not _m.talking.now.is_open() or not _m.talking.orders_in(said).is_empty():
		return {}
	var hit := YourWords._has("^(?:(?:and|but|so|well|oh|um+|uh+|like|just|only|maybe|probably|mostly|i think|i guess|it's|its|it is|it was|they're|he's|she's|with|of|about|on|in|at|to|for|from|by|near|a|an|the|my|some|called|named|kind of|really|very|around|almost|over) )*([a-z0-9][a-z0-9' -]{0,28}?)(?: (?:maybe|i think|i guess|probably|or something|though|now|actually))?$", bare)
	if hit == null or bare.split(" ", false).size() > 5:
		return {}
	var it := Talking.sayable(hit.get_string(1))
	if it.length() < 2 or it.split(" ", false).size() > 3 or YourWords._has("\\b(?:you|your|it|this|that|is|are|was|were|do|does|did|don't|have|has|make|build|come|go|stop|yes|no|ok|okay|hi|hello|hey|thanks|please|sorry|bye|why|what|how|who|where|when|lol|haha|wait|help|look|sit|dance|jump|music|raccoon|cat|again|more|nothing|never|yet|same|somebody|someone|everybody|everyone|nobody|he|she|they|we|i|me|good|bad|okay|fine|late|early|true|right|wrong|really|crazy|weird|sure)\\b", it):
		return {}
	var sad: bool = _theme().get("tone", "") in ["sad", "scared"]
	var row := {"kind": "telling", "tone": _theme().get("tone", "idea"), "deed": "", "question": "", "score": 1.0, "about": it}
	if YourWords._has("\\d", it):
		row.cat = "%s? that sounds like many. is it many?|%s. i count it in my head, slowly.|%s. okay. now i know how big it is." % [it, it, it]
		row.raccoon = "%s?! okay, now i'm paying attention.|%s. is that a record? it sounds like a record.|%s. noted. underlined." % [it, it, it]
	elif sad:
		row.cat = "%s. mm. i'm still here. go on, if you like.|%s. okay. i put it next to the rest, carefully." % [it, it]
		row.raccoon = "%s. okay. i get it. what else?|%s. yeah. that doesn't make it easier." % [it, it]
	elif YourWords._has("^(?:so |very |really |too |kind of |a bit |all |super |pretty )*(?:scary|creepy|loud|dark|late|cold|packed|crowded|full|expensive|broken|sad|hard|difficult|gross|smelly|boring|weird|dirty|heavy|tight|slow|stupid|dumb|annoying|awful|terrible|horrible|messy|rough|long|empty|lonely|old|strict|mean|angry|sticky|wet|itchy|dangerous|spicy|burnt|burned|hopeless|zombies?|ghosts?|monsters?|spiders?|rats?|cockroach(?:es)?|traffic|rain|mold|blood)$", it):
		row.cat = ("oh. %s. do you like that, or is it only like that?|%s. hm. i'd stand a bit behind you there.|that %s? then it's good that you tell it here, where it isn't." if not it.ends_with("s") else "oh. %s. i'd stand a bit behind you there.|%s? did they see you?|%s. okay. i pull my paws in.") .replace("%s", it)
		row.raccoon = "%s, huh? respect that you're still standing.|%s. ugh. okay. and then?|%s? i'd have left. through the window.|ooh, %s. that's where the good stories start.".replace("%s", it)
	elif it.contains(" ") or Kinds.is_a_thing(it) or Takes.sort_of(it) != "" and Takes.sort_of(it) != "quality":
		row.cat = "%s. okay. now i see it better.|%s. i put that in, too. what else is in there?|%s? i wouldn't have guessed that. go on.|mhm. %s. that's the part i'll remember.|%s. ... yes. now the picture has a middle.".replace("%s", it)
		row.raccoon = "%s! now it's getting good.|%s. of course. it all makes sense now.|ooh. %s. go on, go on.|%s? didn't see that coming.|hold on. %s? okay. okay. continue.".replace("%s", it)
	else:
		row.cat = "%s. mhm. and how was that for you?|%s? how much? a little, or all over?|okay. %s. i color it in like that.|%s. that's a good word for it.".replace("%s", it)
		row.raccoon = "%s? like, how %s are we talking?|%s! say no more. say more.|%s. got it. next detail.|okay, %s. i like where this goes.".replace("%s", it)
	return row


## It asked you something of its own and wants to know that first.
func _waits() -> bool:
	return _m.showing.asks != "" or _m.talking.now.is_open() and not _m.talking.now.asked in ["", "own"] or not _m.deeds.open.is_empty() or _m.games.is_on()


## "I saw a grumblewort": then it wants to know what that is.
func _new_word(meant: Dictionary) -> bool:
	var word := str(meant.get("about", ""))
	return word != "" and not word.contains(" ") and not Kinds.is_a_thing(word) and not YourWords.is_ordinary(word) and Takes.sort_of(word) == ""


## "What did you make?", "your tower is nice": that's not about what you are telling.
func _is_about_us(said: String) -> bool:
	return YourWords._has("\\byour (?!right|welcome)|^(?:hey |ok |so |anyway,? )*(?:what|where|who|how|when)(?:'s| is| are| were| did| do| have) (?:you|your|he|the)\\b(?!.*\\b(?:think|feel|fall asleep|sleep|do when)\\b)|^(?:make|build|draw|bring|come|show|look|put|move|follow|stop)\\b", said) != null


var _whom := ""                      # "my dog": who "he" may be later
var _whom_at := -1e6
var _found := PackedStringArray()   # what the pattern caught, the whole of it first

func _part_for(theme: Dictionary, bare: String) -> Dictionary:
	var rest := RegEx.create_from_string("^(?:(?:yeah|yes|yep|no|nah|oh|ok|okay|well|hm+|ah|aw+|haha\\w*|lol|wow|right|true|honestly|i mean|idk|ugh)\\b[,.! ]*)+(?=\\S)").sub(bare, "")
	for text: String in [bare, rest] if rest != bare and rest.split(" ").size() > 2 else [bare]:
		var one := _fits_in(theme, text)
		if not one.is_empty():
			return one
	return {}


func _fits_in(theme: Dictionary, bare: String) -> Dictionary:
	var asks_you := YourWords._has("^(?:(?:so|and|but|ok|okay|hey|wait|then|well|no|yes|yeah|now|anyway|because)[, ]+)*(?:do|did|have|are|were|would|can|could|will|what|how|which|who|where|when|why)(?:'s|'d|'re|n't)?\\b(?! you (?:think|believe|know if|reckon) (?:he|she|they|it|i|we|that|this|there|my|the)\\b).*\\b(?:you|u)\\b", bare) != null
	for part: Dictionary in theme.parts:
		if asks_you and not part.asks_you: # "do you like ice cream?" isn't about the one that fell down
			continue
		var hit: RegExMatch = part.like.search(bare)
		if hit:
			_found = hit.strings
			return part
	return {}


## It has "she" in it, or starts with "and": then it goes on.
func _goes_with_it(said: String, meant: Dictionary) -> bool:
	if what == "my day" and meant.get("kind", "") in ["i like", "dislike"]:
		return false
	if _m.smalltalk.last_kind != "telling" and what != "my day" or said.ends_with("?") or YourWords._has("^(?:so |and |but |ok |hey |anyway )*(?:what|who|where|when|why|how|which|can|could|should|shall|do|does|did|is|are|will|would|have|has)\\b", said) or Ear.hears(said, _m.whose, {}).get("score", 0.0) > 0.8 or said.split(" ", false).size() < 3 or YourWords._has("\\b(?:you|your|you're|u)\\b", said) or not _m.talking.orders_in(said).is_empty():
		return false
	return YourWords._has("\\b(?:she|he|they|her|him|his|them|it|that|we|us|there)\\b|^(?:and|but|so|because|then|i|i'm|i've|my|just|maybe|also|the|it's|at|in|with|after|before)\\b", said) != null


## It said something of its own to that, but you may go on about it: "i have a headache", "since this morning".
func opens(said: String) -> void:
	if is_on() or _waits() or YourWords._has("^(?:i |we )(?:really |just |do |also )*(?:love|like|hate|adore|prefer) ", said) or YourWords._has("\\b(?:you|your|you're|u)\\b", said) or said.ends_with("?") or said.split(" ", false).size() < 3 or YourWords._has("^(?:so |ok |well |and |oh |hey |today |yesterday |honestly )*(?:i|i'm|i've|we|we're|my|our|someone|somebody|there|the|it's|it|he|she|they)\\b", said) == null:
		return
	what = "my day"
	who = ""
	_she = "they"
	_on = 0
	_parts = PackedStringArray()
	_at = _m.feelings.age


func _begins(theme: Dictionary, hit: RegExMatch) -> void:
	what = theme.what
	who = ""
	for g: String in ["who", "who2", "who3", "what", "what2", "what3"]:
		if hit and who == "" and hit.names.has(g):
			who = hit.get_string(g)
	who = who.trim_prefix("best ")
	_parts = PackedStringArray()
	if what == "plan":
		var short := RegEx.create_from_string("\\b(?:with|and|that|where|on|in|here|next|made|for|but|so|right|like|just|really)\\b.*$").sub(who, "").strip_edges()
		_parts.append(hit.get_string(0))
		who = short if short != "" and not short in ["it", "that", "something", "one", "this", "fun", "game", "way"] else ""
	_she = "she" if (" " + SHE + " ").contains(" " + who + " ") else ("he" if (" " + HE + " ").contains(" " + who + " ") else "they")
	_on = 0
	_at = _m.feelings.age
	if theme.has("later"):
		stories = stories.filter(func(s: Dictionary) -> bool: return s.what != what or s.who != who)
		stories.append({"what": what, "who": who, "she": _she, "day": Days.day_number(), "age": _m.feelings.age, "asked": 0})
		stories = stories.slice(-KEPT)
	var f := _m.feelings
	if theme.tone == "sad":
		f.feel("you told it something heavy", {"company": 0.15, "you.warmth": 0.05, "you.trust": 0.04}, "%s told me something heavy. I listened with everything I have." % Senses._first(f.your_name()))
	elif theme.tone == "happy":
		f.feel("you told it something nice", {"joy": 0.14, "company": 0.12, "you.warmth": 0.03, "you.trust": 0.02}, "%s told me something nice. I'm keeping a piece of it." % Senses._first(f.your_name()))
	else:
		f.feel("you told it something", {"interest": 0.1, "company": 0.1, "you.warmth": 0.02}, "")


var _parts := PackedStringArray()    # everything you two thought up for it

## "Let's do it", "build it": what you two made up, as an order. "" if that isn't what you say.
func as_order(said: String) -> String:
	if what != "plan" or not is_on() or who == "":
		return ""
	if YourWords._has("^(?:ok|okay|yes|yeah|alright|cool|great|perfect|so|then|now|haha|lol|and|please|can you|could you|you should|go|[,. ])*(?:let'?s (?:do|build|make) (?:it|that|this)|build (?:it|that|this)|make (?:it|that)|do it|go for it|start(?: building)?(?: it)?|get to work|we should (?:do|build|make) (?:it|that)|(?:will|can|could|would) you (?:please )?(?:build|make|do) (?:it|that)(?: for (?:me|us))?|i want (?:it|that)|let'?s go)(?: please| now| then| for real)*$", said.strip_edges().rstrip("?!., ")) == null:
		return ""
	var more := ", ".join(_parts.slice(1, 6))
	what = ""
	return ("build a %s%s" % [who, ", with " + RegEx.create_from_string("^(?:and |with |but |also |maybe |it (?:has|needs) |or )+").sub(more, "") if more != "" else ""]).left(180)


func _says(theme: Dictionary, part: Dictionary) -> Dictionary:
	_at = _m.feelings.age
	var said_it := _m.feelings.said.slice(-16)
	if part != theme.get("on", {}) and Array(filled(part[_m.whose]).split("|")).all(func(w: String) -> bool: return said_it.has(w)):
		var now := _theme()
		part = now.on if now.has("on") else part # it said all it has for that
	if part != theme.get("on", {}):
		_on = 0
	return {"kind": "telling", "tone": theme.tone, "deed": "", "cat": filled(part.cat), "raccoon": filled(part.raccoon), "question": "", "score": 1.0}


## "He", "she": the moment you say it, it knows.
func mind_the_words(said: String) -> void:
	if not is_on() or who == "":
		return
	if YourWords._has("\\b(?:she|her|she's)\\b", said):
		_she = "she"
	elif YourWords._has("\\b(?:he|him|he's|his)\\b", said):
		_she = "he"


func filled(text: String, name := who, she := _she) -> String:
	var at: int = ["she", "he", "they", ""].find(she) % 3
	if at < 0:
		at = 2
	for row: Array in [["{she's}", "she's", "he's", "they're"], ["{she'll}", "she'll", "he'll", "they'll"], ["{she'd}", "she'd", "he'd", "they'd"], ["{she}", "she", "he", "they"], ["{their}", "her", "his", "their"]]:
		text = text.replace(row[0], row[at + 1])
	# "{her} name" is his name, "tell {her}" is tell him
	text = RegEx.create_from_string("\\{her\\}(?= (?:hand|face|feet|name|voice|laugh|hair)\\b)").sub(text, ["her", "his", "their"][at], true)
	text = text.replace("{her}", ["her", "him", "them"][at])
	if at == 2:
		text = RegEx.create_from_string("\\bdoes they\\b").sub(text, "do they", true)
		text = RegEx.create_from_string("\\bthey (?:is|was)\\b").sub(text, "they were", true)
		text = RegEx.create_from_string("\\bwas they\\b").sub(text, "were they", true)
		text = RegEx.create_from_string("\\bhas they\\b").sub(text, "have they", true)
		text = RegEx.create_from_string("\\bis they\\b").sub(text, "are they", true)
	if name.ends_with("s") and not name.ends_with("ss"):
		text = text.replace("does your {who}", "do your {who}").replace("is your {who}", "are your {who}").replace("was your {who}", "were your {who}").replace("has your {who}", "have your {who}")
	if text.contains("{a_who}"):
		text = text.replace("{a_who}", (name if name.ends_with("s") and not name.ends_with("ss") or Takes.MASS.contains(" " + name + " ") else Cards.a(name)) if name != "" else "an idea")
	text = text.replace("{who}", name if name != "" else "somebody").replace("{what}", name if name != "" else "one")
	for i in 2:
		text = text.replace("{%d}" % i, _found[i].strip_edges() if _found.size() > i else "that")
	return text


# --- Later ----------------------------------------------------------------------------------------------

## Something you told it that it still wonders about, at least a while ago: {"what", "who", ...}, or {}.
func to_ask() -> Dictionary:
	var today := Days.day_number()
	for s: Dictionary in stories:
		if int(s.asked) < 2 and (today > int(s.day) or _m.feelings.age - float(s.get("age", 0.0)) > 2400.0) and int(s.get("last", 0)) != today:
			return s
	return {}


func asks_about(s: Dictionary) -> String:
	for t: Dictionary in themes():
		if t.what == s.what and t.has("later"):
			s.asked = int(s.asked) + 1
			s.last = Days.day_number()
			what = s.what
			who = s.who
			_she = s.she
			_on = 0
			_at = _m.feelings.age
			return _m.feelings.pick(filled(t.later[_m.whose], s.who, s.she))
	return ""


func to_data() -> Array:
	return stories.duplicate(true)


func from_data(d: Variant) -> void:
	stories = []
	if d is Array:
		for s: Variant in d:
			if s is Dictionary and s.get("what") is String and s.get("who") is String and s.get("she") is String and s.get("day") is float:
				stories.append({"what": s.what, "who": str(s.who).left(24), "she": s.she, "day": int(s.day), "age": -1e6, "asked": int(s.get("asked", 0)), "last": int(s.get("last", 0))})
