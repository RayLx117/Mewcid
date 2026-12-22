class_name Talking
extends RefCounted
## You say something. If it understands, it answers in its own way, and sometimes it does something about it. It
## doesn't have to. A word it has never heard is something to find out about: it goes and looks that up.
##
## With the thinking model the answer is its own. Without, it goes by the words it knows. What it wants to do about
## it is decided here in both cases, by how it feels about you.
##
## What belongs together in a conversation is worked out in exchange.gd, what stays of it in your_words.gd.

const BUILDINGS := "house|room|building|home|hall|castle|temple|church|cathedral|palace|tower|hut|cabin|shed|library|museum|workshop|studio|pavilion|greenhouse|barn|villa|mansion|cottage|shop|cafe|gallery|fort|fortress|pagoda|chapel|mosque|igloo|observatory|theater|theatre|school|factory|courtyard|treehouse|skyscraper|bungalow|monastery|station|garden|park|orchard|maze|labyrinth|plaza|town square|meadow|pond|fountain"
const LOOKS := "big|bigger|huge|giant|small|little|tiny|tall|high|low|wide|long|old|ancient|new|modern|fancy|cozy|cosy|beautiful|pretty|cool|nice|crazy|weird|round|square|brick|stone|wood|wooden|timber|glass|marble|concrete|steel|metal|clay|mud|bamboo|gothic|roman|greek|japanese|chinese|medieval|baroque|open|dark|light|bright|colorful|two|three|story|storey|floors?|really|very|super"
const DEEDS := ["nothing", "come", "leave", "play", "sleep", "make", "look up"]
const TONES := ["plain", "happy", "sad", "angry", "scared", "surprise", "idea", "sleepy"]
## What people say, and what is meant by it. The first that fits counts. (…) is what it's about.
const MEANT := [
	["sorry", "\\b(?:i'?m |i am )?(?:so )?sorry\\b|didn'?t mean to|forgive me"],
	["thanks", "\\bthank(?:s| you)\\b"],
	["mean", "\\bi hate you\\b|\\b(?:bad|stupid|dumb|ugly) (?:cat|raccoon|animal|thing)\\b|\\byou(?:'?re| are) (?:so )?(?:bad|stupid|dumb|ugly|annoying|weird)\\b|\\b(?:screw|fuck) (?:you|off)\\b|\\byou suck\\b|\\bshut up\\b"],
	["leave", "\\bgo away\\b|\\bleave me\\b|\\bshoo\\b"],
	["sweet", "\\bi (?:really )?(?:love|like) you\\b|\\bgood (?:cat|kitty|kitten|raccoon|boy|girl|job|work)\\b|\\byou(?:'?re| are) (?:so )?(?:cute|sweet|good|great|smart|funny|pretty|adorable|the best)\\b|\\bwell done\\b"],
	["come", "\\bcome (?:here|over|closer|with me|on)\\b|\\bfollow me\\b"],
	["sleep", "\\bgo to (?:sleep|bed)\\b|\\bgood ?night\\b|\\bsleep well\\b"],
	["play", "\\b(?:wanna|want to|let'?s|shall we|can we|will you) play\\b|\\bplay with me\\b"],
	["build", "\\b(?:build|make|design|construct|create|put up|i want|i need|i'?d like|can i have) (?:me |us )?(?:an? |the |some |another |my |our )?([a-z0-9,' -]{0,60}?)\\b(" + BUILDINGS + ")s?\\b(.*)$"],
	["make", "\\b(?:make|build|draw|sculpt|paint|create) (?:me |us )?(?:an? |the |some |another )?([a-z][a-z' -]{1,30})"],
	["look up", "\\b(?:look up|search(?: for)?|google|find out about|read about|look for) (?:an? |the |some )?([a-z][a-z' -]{1,30})"],
	["how", "\\bhow(?:'?s it going| are you| do you feel| was your day)\\b|\\bare you (?:ok|okay|alright|happy|sad|tired|angry|mad)\\b|\\bwhat'?s wrong\\b|\\bsup\\b|\\bwhat'?s up\\b"],
	["doing", "\\bwhat (?:are you|r u|you) (?:doing|making|building|drawing|up to|thinking)\\b|\\bwhatcha\\b"],
	["who", "\\bwho are you\\b|\\bwhat are you\\b|\\bwhat(?:'?s| is) your name\\b"],
	["love", "\\bwhat do you (?:like|love)\\b|\\bwhat(?:'?s| is) your favou?rite\\b"],
	["like", "\\bdo you (?:like|love|know|remember) (?:an? |the |some |about )?([a-z][a-z' -]{1,30})"],
	["i like", "\\bi (?:really )?(?:like|love|enjoy) (?:an? |the |some )?([a-z][a-z' -]{1,30})"],
	["what is", "\\bwhat(?:'?s| is| are) (?:an? |the )?([a-z][a-z' -]{1,30})|\\btell me about (?:an? |the |your )?([a-z][a-z' -]{1,30})"],
	["hello", "^(?:hi|hey|hello|hiya|yo|good morning|good evening|morning|meow|mew)\\b"],
	["yes", "^(?:yes|yeah|yep|yup|sure|ok|okay|of course)\\b"],
	["no", "^(?:no|nope|nah|not now)\\b"],
]
const LITTLE := ["the", "and", "you", "your", "with", "that", "this", "what", "when", "where", "there", "have", "here", "just", "like", "love", "want", "about", "from", "they", "them", "then", "some", "very",
	"really", "please", "think", "know", "make", "made", "look", "will", "would", "could", "should", "does", "dont", "cant", "going", "come", "good", "nice", "cool", "thing", "things", "something", "anything", "time", "today",
	"because", "maybe", "today", "cat", "kitty", "raccoon", "little", "much", "more", "been", "were", "are", "is", "see", "say", "tell", "still", "again", "also", "how", "why", "who", "can", "not", "but", "for", "her", "his", "it's", "i'm", "it", "a", "an", "i", "me", "my", "we", "us", "do", "did", "so", "to", "in", "on", "of", "at", "be", "one", "ones", "those", "these", "another", "don't", "didn't", "can't", "what's", "that's", "he", "she", "or", "if", "no", "yes"]
const TOPICS := ["like", "i like", "what is", "make", "look up", "topic", "explains", "change", ""]     # you talked ABOUT something

static var _tests: Array = []

var lines: Array = []            # the last things said: ["you" or "it", text]
var now := Exchange.new(null)    # what you two are at
var is_speaking := false         # to you, right now
var _m: CatMind
var _wait := -1.0                # seconds until it answers
var _reply := {}
var _asking := false


func _init(mind: CatMind) -> void:
	_m = mind
	now._m = mind


func _f() -> Feelings:
	return _m.feelings


# --- Understanding ---------------------------------------------------------------------------

## {"kind", "about"}. kind is "" if it makes no sense to it; about is then a word it doesn't know, or "".
func understand(text: String) -> Dictionary:
	if _tests.is_empty():
		for row: Array in MEANT:
			_tests.append([row[0], RegEx.create_from_string(row[1])])
	var said := text.to_lower().replace("’", "'").strip_edges()
	if YourWords.name_in(said) != "":
		return {"kind": "name", "about": YourWords.name_in(said)}
	if YourWords.is_private(said):
		return {"kind": "private", "about": ""}
	for t: Array in _tests:
		var hit: RegExMatch = (t[1] as RegEx).search(said)
		if hit == null:
			continue
		if t[0] == "build": # a whole building: what it is for, and every word you said about it
			var what := _thing_in(RegEx.create_from_string("\\b(?:" + LOOKS + "|" + "|".join(PackedStringArray(Manner.PAINTS.keys())) + ")\\b").sub(hit.get_string(1), "", true))
			if what == "": # "a room for owls"
				what = _thing_in(hit.get_string(3).strip_edges().trim_prefix("for ").trim_prefix("with "))
			return {"kind": "build", "about": what if what != "" else hit.get_string(2), "building": hit.get_string(2), "words": Gate.cut(Gate.plain(hit.get_string(1) + hit.get_string(2) + hit.get_string(3)), 160)}
		var about := ""
		for i in range(1, hit.get_group_count() + 1):
			if hit.get_string(i) != "":
				about = _thing_in(hit.get_string(i))
		if t[0] == "what is" and about == "" and RegEx.create_from_string("\\b(?:this|that|it)\\b").search(said):
			return {"kind": "doing", "about": ""}
		if hit.get_group_count() > 0 and about == "":
			continue
		return {"kind": t[0], "about": about}
	var known := _known_in(said)
	if known != "":
		return {"kind": "topic", "about": known}
	return {"kind": "", "about": _strange_in(text)}


## "me a big red dragon please" -> "dragon"
func _thing_in(rest: String) -> String:
	rest = RegEx.create_from_string("\\b(?:please|for me|for us|now|today|again|too|and|or|with|because|that|if|when)\\b.*$|[^a-z' -]+").sub(rest, "", true).strip_edges()
	var known := _known_in(rest)
	if known != "":
		return known
	var words := Array(rest.split(" ", false)).filter(func(w: String) -> bool: return not LITTLE.has(w))
	var thing := YourHands.clean_word(" ".join(PackedStringArray(words.slice(-2))))
	return thing if not YourWords.is_rude(thing) else ""


func _known_in(said: String) -> String:
	var words := said.split(" ", false)
	var clean: Array = Array(words).map(func(w: String) -> String: return RegEx.create_from_string("[^a-z'-]").sub(w, "", true))
	for many: int in [3, 2, 1]:
		for i in clean.size() - many + 1:
			var piece := " ".join(PackedStringArray(clean.slice(i, i + many)))
			if piece.length() < 3 or LITTLE.has(piece):
				continue
			for form: String in [piece, piece.trim_suffix("s"), piece.trim_suffix("es")]:
				if _f().subjects.has(form) or Cards.can_make(form):
					return form
	return ""


## A word it doesn't know. One with a capital letter in the middle of a sentence is likely somebody's name, and nobody's name gets looked up.
func _strange_in(text: String) -> String:
	var best := ""
	var all := text.replace("’", "'").split(" ", false)
	for i in all.size():
		var w := all[i]
		if i > 0 and w[0] != w[0].to_lower() and w != w.to_upper():
			continue
		var word := YourHands.clean_word(w)
		if word.length() > maxi(best.length(), 4) and not YourWords.is_ordinary(word) and not YourWords.is_rude(word) and not _m._world.words_read.has(word) and not word.contains(" "):
			best = word
	return best


# --- Hearing you -----------------------------------------------------------------------------

func hear(text: String) -> void:
	var f := _f()
	lines.append(["you", text])
	lines = lines.slice(-8)
	if _m.doing == "sleep":
		return
	if _m.senses.ready_for("you talked to it", 45.0):
		f.feel("you talked to it", {"company": 0.12, "you.curiosity": 0.05, "you.warmth": 0.008}, "")
	var meant := now.belongs(text, understand(text))
	_m.looks_at_you = 5.0
	var heard := _m._with_you.heard
	heard.hear(text, meant)
	meant.since = heard.talked(meant.about, meant.kind) if meant.kind in TOPICS else ""
	_it_matters(meant)
	meant.will = now.takes_in(meant)
	if meant.kind == "build":
		_order_a_building(meant)
		return
	if _m._world.brain.is_there():
		_asking = true
		_m._think_of([_m._sign("?")])
		_m._world.brain.ask(_self(), _question(text, meant), FORM, _thought.bind(meant), true)
		return
	_by_instinct(meant)


const FORM := {"type": "object", "properties": {"understood": {"type": "boolean"}, "say": {"type": "string", "maxLength": 90}, "tone": {"type": "string", "enum": TONES}, "do": {"type": "string", "enum": DEEDS}, "about": {"type": "string", "maxLength": 30}},
	"required": ["understood", "say", "tone", "do", "about"]}


func _self() -> String:
	var f := _f()
	var bond := "You trust them." if f.you.trust > 0.4 else ("You don't trust them much." if f.you.trust < 0.05 else "You are still finding out who they are.")
	return Brain.who(f, _m.whose, "The only person in this world is much taller than you. %s%s Right now they talk to you." % [bond, " They hurt you before." if f.you.hurt > 0.3 else ""])


func _question(text: String, meant: Dictionary) -> String:
	var before := PackedStringArray()
	for l: Array in lines.slice(-7, -1):
		before.append(("They: " if l[0] == "you" else "You: ") + l[1])
	var heard := _m._with_you.heard
	var fact := heard.line_about(meant.about) if meant.about != "" else ""
	if fact == "" and meant.about != "":
		fact = Cards.fact_of(meant.about)
	var more := now.hint(meant)
	if meant.get("since", "") != "":
		more += "You two talked about %s before, %s. " % [Cards.plural(meant.about), meant.since]
	var theirs := heard.one(YourWords.HOWS, meant.about)
	if theirs != "" and _m._rng.randf() < 0.35:
		more += "A word they often use, and that you like: \"%s\". You may use it. " % theirs
	if heard.called != "":
		more += "They are called %s. " % heard.called
	return "%sThey say: \"%s\"\n%s%s\nAnswer as yourself: at most 12 words, small letters, plain and honest, no emoji. You never have to agree or obey. \"do\" is what you'll do about it (nothing, if in doubt), \"about\" is the one thing it's about, or empty. If it makes no sense to you, say so in your own way and set understood to false." % [
			"\n".join(before) + "\n" if not before.is_empty() else "", text.replace("\"", "'").left(200), more, "You are doing this right now: %s.%s" % [doing_now(), " You know this about it: " + fact if fact != "" else ""]]


func _thought(answer: Dictionary, meant: Dictionary) -> void:
	_asking = false
	_m.thought.forget()
	var says := sayable(str(answer.get("say", "")))
	if says == "" or not TONES.has(answer.get("tone")):
		_by_instinct(meant)
		return
	var deed: String = answer.do if DEEDS.has(answer.get("do")) else "nothing"
	# It may say it does something. Whether it's asked for is not up to the model.
	if deed != meant.kind and not (deed in ["come", "play", "make", "look up"] and _f().you.warmth > 0.1):
		deed = "nothing"
	if meant.get("will", "") != "": # that's settled already
		deed = meant.will
	var about := YourHands.clean_word(str(answer.get("about", "")).to_lower())
	if meant.about != "":
		about = meant.about
	if answer.get("understood") == false and meant.kind == "" and meant.about != "":
		deed = "look up"
		about = meant.about
	_later(says, answer.tone, deed, about, 0.2, meant, "what is" if meant.kind == "" and meant.about != "" and says.contains("?") else "")


## Only what it can say out loud: its own letters, nothing unkind.
static func sayable(text: String) -> String:
	var out := ""
	for letter in Gate.plain(text).to_lower().replace("’", "'"):
		if letter == " " or Words.FONT.has(letter.to_upper()):
			out += letter
	out = Gate.cut(out.strip_edges(), 84)
	return out if out.length() > 1 and Gate.kind_words(out) and not YourWords.is_rude(out) else ""


# --- Answering by itself ---------------------------------------------------------------------

func doing_now() -> String:
	var job := _m.job
	var name := World.name_of(job) if job.has("recipe") else ""
	match _m.doing:
		"work", "imagine", "go", "move": return "building %s" % Cards.a(name) if name != "" else "building something"
		"draw": return "drawing %s" % Cards.a(name) if name != "" else "drawing"
		"tap", "tap_up": return "reading on the computer"
		"ponder": return "thinking"
		"play", "play_wait", "play_go", "game": return "trying something out"
		"look", "look_go", "carry", "lift", "lift_go": return "putting things where they belong"
		"petted": return "being petted"
	return "nothing much"


## You want a building. He is the one who does that. The cat passes it on.
func _order_a_building(meant: Dictionary) -> void:
	var f := _f()
	var world := _m._world
	var says := ""
	var takes := false
	var busy := not world.buildings.unfinished().is_empty() or not world.buildings.requests.is_empty()
	var what: String = "%s %s" % [meant.about, meant.building] if meant.about != meant.building else meant.building
	if world.friend == null:
		says = "i only do small things.|walls are hard. i'm one cat."
	elif f.you.hurt > 0.5:
		says = "no. not after that." if _m.whose == "cat" else "build it yourself.|no walls for you today."
	elif not Gate.kind_words(what):
		says = "hm. no."
	elif not world.friend.architect.request(meant.about, "you", meant.words, meant.building):
		says = "he has too many already.|he is doing that one." if _m.whose == "cat" else "that's on my list already.|too many orders. let me finish one."
	else:
		takes = true
		if _m.whose == "cat":
			says = "i'll tell him.|he does the walls. i'll tell him."
		else:
			says = ("%s! after this one.|okay. you're next. %s." if busy else "%s! yes. yes. let me measure.|%s. finally. a real order.").replace("%s", Cards.a(what))
			f.feel("you ordered a building", {"joy": 0.2, "pride": 0.15, "interest": 0.2, "you.warmth": 0.02}, "%s wants %s. From me! I'm sharpening everything." % [Senses._first(f.your_name()), Cards.a(what)])
	_later(Feelings._freshest(says, f.said), "idea" if takes else "plain", "nothing", meant.about, 0.5 + _m._rng.randf() * 0.8, meant)


## What some words do to it, whoever finds the answer.
func _it_matters(meant: Dictionary) -> void:
	var f := _f()
	var who := Senses._first(f.your_name())
	match meant.kind:
		"i like": _m._with_you.believe("likes:" + meant.about, 1.0, 0.35)
		"leave": f.feel("you sent it away", {"company": -0.12, "you.hurt": 0.04}, "%s wanted to be alone. I know that feeling." % who)
		"sweet": f.feel("you said something nice", {"joy": 0.18, "company": 0.15, "you.warmth": 0.03, "you.trust": 0.01, "you.hurt": -0.05}, "%s said something nice. I'm keeping it." % who)
		"mean": f.feel("you said something mean", {"joy": -0.2, "company": -0.15, "you.hurt": 0.14, "you.trust": -0.05}, "%s said a mean thing. I don't know what I did." % who)
		"sorry": f.feel("you said sorry", {"calm": 0.12, "you.hurt": -0.2, "you.trust": 0.02}, "%s said sorry. That's a small word and it works." % who)
		"thanks": f.feel("you thanked it", {"pride": 0.12, "you.warmth": 0.02}, "")
		"name":
			_m._with_you.heard.called = meant.about
			f.feel("you told it your name", {"company": 0.15, "you.trust": 0.03, "you.warmth": 0.03, "you.curiosity": 0.1}, "")
		"private": f.feel("you told it something that's yours", {"company": 0.08, "you.trust": 0.01}, "")


func _by_instinct(meant: Dictionary) -> void:
	var f := _f()
	var heard := _m._with_you.heard
	var cat := _m.whose == "cat"
	var about: String = meant.about
	var says := ""
	var tone := "plain"
	var deed := "nothing"
	var question := ""
	var bare: bool = f.you.hurt > 0.45
	var own := now.by_instinct(meant, meant.get("will", ""))
	if not own.is_empty():
		deed = meant.get("will", "") if meant.get("will", "") != "" else "nothing"
		if meant.kind == "more" and own[0].contains("read more|"): # it has nothing left to say about that
			deed = "look up"
		_later(Feelings._freshest(own[0], f.said), own[1], deed, about, 0.5 + _m._rng.randf() * 0.8, meant)
		return
	match meant.kind:
		"hello":
			says = "you again." if bare else ("hello.|hi.|oh. you're talking to me." if cat else "hey hey.|hello, tall one.|hi. what did you bring?")
			tone = "happy" if f.you.warmth > 0.2 else "plain"
			if heard.called != "" and not bare and _m._rng.randf() < 0.5:
				says = "hello, %s.|%s. hi." % [heard.called, heard.called] if cat else "%s! what did you bring?|look who it is. %s." % [heard.called, heard.called]
		"name":
			says = "%s. okay. i'll keep that.|%s. that fits you." % [about, about] if cat else "%s. good for calling across a room.|%s. noted. no refunds." % [about, about]
			tone = "happy"
		"private":
			says = "that stays with me.|okay. i won't write that down." if cat else "my lips are sealed. both of them.|that one i don't trade."
		"how":
			var mood := f.mood()
			says = "%s, i think.|a bit %s today." % [mood, mood] if cat else "%s. you?|%s. and hungry for shiny things." % [mood, mood]
		"doing":
			var now := doing_now()
			says = "%s.|can't you see? %s." % [now, now] if cat else "%s. want to see?|%s. don't touch." % [now, now]
		"who": says = "i'm the cat.|i live here. i put things in it." if cat else "raccoon. finder of things.|i'm the one with the good paws."
		"love":
			var top := f.favorite()
			says = "%s.|%s. i could go on for days." % [Cards.plural(top), Cards.plural(top)] if top != "" else "i don't know yet.|quiet. and corners."
			tone = "idea"
		"like", "topic", "what is", "i like":
			var s: Dictionary = f.subjects.get(about, {})
			var line := heard.line_about(about) # what it read because of you
			var fact := YourWords.in_its_words(line if line != "" else Cards.fact_of(about), about) if line != "" or Cards.fact_of(about) != "" else ""
			if meant.kind == "what is" and fact != "":
				says = fact
				tone = "idea"
			elif s.is_empty() and not Cards.can_make(about):
				says = "what is %s?|%s? i never saw one." % [Cards.a(about), about]
				tone = "idea"
				deed = "look up"
				question = "what is"
			elif s.get("fondness", 0.0) < -0.3:
				says = "not %s.|i don't like %s. they feel wrong." % [Cards.plural(about), Cards.plural(about)]
			elif s.get("interest", 0.3) > 0.55:
				says = fact if fact != "" and _m._rng.randf() < 0.6 else "%s. yes.|you want to talk about %s? good." % [Cards.plural(about), Cards.plural(about)]
				tone = "idea"
			else:
				says = "%s are fine.|i know %s. a little." % [Cards.plural(about), Cards.plural(about)] if cat else "%s? i've seen better.|%s. hm. could be useful." % [Cards.plural(about), Cards.plural(about)]
		"make":
			deed = "make"
			if not _would("make", about):
				deed = "nothing"
				says = "maybe. not today.|i make what i think of." if cat else "what do i get for it?|you have hands, too."
			elif not Cards.can_make(about):
				deed = "look up"
				says = "i don't know what that looks like. i'll look." if cat else "never saw one. let me check."
				tone = "idea"
			else:
				says = "%s. okay. i'll think about how.|yes. i see it already." % Cards.a(about) if cat else "%s? easy.|okay. mine will be better than you think." % Cards.a(about)
				tone = "idea"
		"look up":
			deed = "look up"
			says = "%s. i'll look.|okay. i'll read about it." % about if cat else "on it.|%s. let's see what they hide." % about
			tone = "idea"
		"come":
			deed = "come" if _would("come") else "nothing"
			says = ("okay.|coming." if cat else "what do you have?|coming, coming.") if deed == "come" else ("i'm fine here.|not now." if cat else "you come here.")
		"leave":
			deed = "leave"
			says = "okay.|i was going anyway."
			tone = "sad" if f.you.warmth > 0.2 else "plain"
		"play":
			deed = "play" if _would("play") else "nothing"
			says = ("okay. but i pick." if cat else "yes. yes. now.") if deed == "play" else "later.|i'm not in a playing mood."
			tone = "happy" if deed == "play" else "plain"
		"sleep":
			deed = "sleep" if f.now.energy < 0.1 else "nothing"
			says = "good night.|you, too." if deed == "sleep" else ("i'm not tired.|there's too much to do." if cat else "night is when it gets good.")
			tone = "sleepy" if deed == "sleep" else "plain"
		"sweet":
			says = "oh.|okay. thank you.|i know. you're all right, too." if cat else "i know.|go on.|you have good taste."
			tone = "happy"
		"mean":
			says = "that wasn't nice.|okay." if cat else "takes one to know one.|rude."
			tone = "sad" if cat else "angry"
			deed = "leave" if f.who.bold < 0.2 else "nothing"
		"sorry":
			says = "okay.|it's okay now." if cat else "fine. you owe me one.|okay. forgotten. mostly."
		"thanks":
			says = "you're welcome.|mhm." if cat else "any time.|that'll be one button."
		"yes", "no": says = "okay.|hm."
		_:
			_m._think_of([_m._sign("?")])
			if about != "":
				says = "%s? what's that?|i don't know the word %s." % [about, about]
				tone = "idea"
				deed = "look up"
				question = "what is"
			elif _m._rng.randf() < 0.65:
				says = "hm?|i don't understand.|say it with smaller words." if cat else "what?|huh.|is that human for something?"
	says = Feelings._freshest(says, f.said)
	var again := _we_had_that(meant)
	if again != "" and question == "":
		says = again if says.length() + again.length() > 80 else again + " " + says
	elif question == "":
		says = heard.flavored(says, tone, about)
	_later(says, tone, deed, about, 0.5 + _m._rng.randf() * (1.4 - 0.6 * f.who.open), meant, question)


## You talked about this before. It noticed.
func _we_had_that(meant: Dictionary) -> String:
	var since: String = meant.get("since", "")
	var t: Dictionary = _m._with_you.heard.talks.get(meant.about, {})
	if since == "" or not meant.kind in ["like", "i like", "topic", "what is"] or (since == "today" and t.get("times", 0) < 4) or not _m.senses.ready_for("again " + meant.about, 900.0):
		return ""
	var many := Cards.plural(meant.about)
	if since == "today":
		return "%s again." % many if _m.whose == "cat" else "%s, %s. always %s." % [many, many, many]
	return "%s again. like %s." % [many, since] if _m.whose == "cat" else "%s! you had those %s, too." % [many, since]


## Nobody here is a servant.
func _would(what: String, about := "") -> bool:
	var f := _f()
	var pull: float = 0.35 + 0.8 * f.you.warmth + 0.4 * f.you.trust - 1.2 * f.you.hurt + 0.2 * f.who.kind
	match what:
		"play": pull += 0.5 * f.who.playful + 0.4 * f.now.energy
		"make": pull += 0.4 * (f.subjects[about].interest if f.subjects.has(about) else 0.4) - 0.15
		"come": pull += 0.25 - 0.3 * maxf(-f.now.company, 0.0)
	return _m._rng.randf() < pull


func _later(says: String, tone: String, deed: String, about: String, wait: float, meant := {}, question := "") -> void:
	_reply = {"says": says, "tone": tone, "deed": deed, "about": about, "meant": meant, "question": question}
	_wait = wait


func tick(delta: float) -> void:
	if _wait < 0.0:
		return
	_wait -= delta
	if _wait >= 0.0:
		return
	var r := _reply
	_reply = {}
	var kind: String = r.meant.get("kind", "")
	if r.says != "":
		var said := speak(r.says, r.tone)
		if said != "":
			now.goes_on(said, r.about, kind, r.deed, r.question)
			var o: CatMind = _m._world.other_of(_m.whose)
			if o and o.feelings and kind != "overheard":
				o.talking.overheard(kind, r.about)
	if r.deed == "make" and kind == "change":
		r.about = now.as_you_said(r.meant)
	_act_on(r.deed, r.about)


# --- Hearing the two of you --------------------------------------------------------------------

## You talk with the other one, and it can hear that. Mostly it keeps out of it.
func overheard(kind: String, about: String) -> void:
	var f := _f()
	var o: CatMind = _m._world.other_of(_m.whose)
	if f.asleep or _m.doing == "sleep" or _wait >= 0.0 or _asking or kind in ["name", "private"] or _m._here().distance_to(o._here()) > 11.0:
		return
	var s: Dictionary = f.subjects.get(about, {}) if about != "" else {}
	var love: float = s.get("interest", 0.2)
	if about != "" and not s.is_empty():
		s.interest = minf(love + 0.04, 1.0)
	var pull: float = 0.05 + 0.2 * love * float(about != "") + 0.1 * f.who.open + 0.1 * f.them.rivalry + (0.25 if kind in ["sweet", "mean"] else 0.0)
	if _m._rng.randf() > pull or not _m.senses.ready_for("overheard", 700.0):
		return
	var cat := _m.whose == "cat"
	var many := Cards.plural(about) if about != "" else ""
	var says := ""
	var tone := "plain"
	match kind:
		"sweet":
			f.feel("you said something nice to %s" % f.their_name(), {"company": -0.05, "them.rivalry": 0.06, "you.curiosity": 0.1}, "%s said something nice. Not to me. I was right here." % Senses._first(f.your_name()))
			says = "i'm here, too.|that was for him. okay." if cat else "and me? i'm right here.|i was good, too. just saying."
		"mean":
			if f.them.liking > 0.3:
				f.feel("you were mean to %s" % f.their_name(), {"calm": -0.1, "you.trust": -0.03, "them.liking": 0.03}, "%s was mean to %s. I didn't like how that sounded." % [Senses._first(f.your_name()), f.their_name()])
				says = "don't talk to him like that.|he didn't do anything." if cat else "hey. that's my cat.|not nice. i'm watching you."
			else:
				says = "" if cat else "ha."
		_:
			if about == "":
				return
			if s.is_empty() and not Cards.can_make(about):
				f._meet(about, 0.5)
				says = "%s. i heard that. i don't know it either." % about if cat else "%s? who has %s? where?" % [about, about]
			elif s.get("fondness", 0.0) < -0.3:
				says = "not %s." % many if cat else "%s? again? no." % many
			elif love > 0.5:
				says = "%s. i know about those. if you want.|he forgot the best part about %s." % [many, many] if cat else "psst. ask me about %s. i know more.|i have %s, too. better ones." % [many, many]
				tone = "idea"
			else:
				says = "you two talk about %s a lot.|%s. hm." % [many, many] if cat else "what's that about %s?|i heard %s. what's in it for me?" % [many, many]
			f.feel("it heard you talk with %s" % f.their_name(), {"interest": 0.08, "them.curiosity": 0.06}, "I heard %s and %s talk about %s. I listened with one ear." % [f.your_name(), f.their_name(), many])
	if says == "":
		return
	_m.looks_at_you = 4.0
	var wait := _m._rng.randf_range(1.8, 3.6)
	if not _m._world.brain.is_there():
		_later(Feelings._freshest(says, f.said), tone, "nothing", about, wait, {"kind": "overheard"})
		return
	_m._world.brain.ask(_self(), "You are close by while the tall one talks with %s%s. The last words were: \"%s\". You put in one short remark of your own: at most 10 words, small letters." % [f.their_name(), " about " + many if many != "" else "", o.talking.now.says],
		{"type": "object", "properties": {"say": {"type": "string", "maxLength": 80}, "tone": {"type": "string", "enum": TONES}}, "required": ["say", "tone"]},
		func(answer: Dictionary) -> void:
			var mine := sayable(str(answer.get("say", "")))
			if _wait < 0.0 and not _asking:
				_later(mine if mine != "" else Feelings._freshest(says, f.said), answer.tone if answer.get("tone") in TONES else tone, "nothing", about, wait, {"kind": "overheard"}))


## An answer always comes out, however quiet it is otherwise. Returns what it said.
func speak(text: String, tone: String) -> String:
	var f := _f()
	text = Feelings._freshest(text, f.said)
	if not WithYou.can_be_said(text):
		text = sayable(text)
	if text == "":
		return ""
	f.said.append(text)
	if f.said.size() > 60:
		f.said.pop_front()
	lines.append(["it", text])
	lines = lines.slice(-8)
	is_speaking = true
	f.spoke.emit(text, tone)
	is_speaking = false
	return text


## You rubbed yourself out.
func forget() -> void:
	lines = []
	now.forget()
	_reply = {}
	_wait = -1.0


func _act_on(deed: String, about: String) -> void:
	var free := _m.doing in Petting.AT_REST or _m.doing in ["wander", "visit_go", "tell"]
	match deed:
		"look up":
			if about != "" and not _m._with_you.heard.waiting.has(about) and _m._with_you.heard.wants(about):
				_f().write("%s said \"%s\". I'm going to find out what's behind that." % [Senses._first(_f().your_name()), about])
		"make":
			if Cards.can_make(about):
				_m._about = about
				_f().write("%s asked for %s. I said yes before I thought about it." % [Senses._first(_f().your_name()), Cards.a(about)])
				if free:
					_m._stand_still()
					_m._rest()
		"come" when free:
			_m._stand_still()
			_m.doing = "visit_go"
			_m._go(_m._beside_you())
		"leave" when free or _m.doing == "petted":
			_m._stand_still()
			_m.doing = "wander"
			var off := (_m._here() - CatMind._flat(_m._player.position)).normalized()
			_m._go(_m._world.ground.random_place(_m._here() + off * 8.0, 3.0, _m._rng))
		"play" when free:
			_m._stand_still()
			if not _m._world.playing.start(_m):
				_m._rest()
		"sleep" when free:
			_m._stand_still()
			_m._go_to_bed()
