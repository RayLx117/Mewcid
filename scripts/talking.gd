class_name Talking
extends RefCounted
## You say something. If it understands, it answers in its own way, and sometimes it does something about it. It
## doesn't have to. A word it has never heard is something to find out about: it goes and looks that up.
##
## With the thinking model the answer is its own. Without, it goes by the words it knows. What it wants to do about
## it is decided here in both cases, by how it feels about you.

const DEEDS := ["nothing", "come", "leave", "play", "sleep", "make", "look up"]
const TONES := ["plain", "happy", "sad", "angry", "scared", "surprise", "idea", "sleepy"]
## What people say, and what is meant by it. The first that fits counts. (…) is what it's about.
const MEANT := [
	["sorry", "\\b(?:i'?m |i am )?(?:so )?sorry\\b|didn'?t mean to|forgive me"],
	["thanks", "\\bthank(?:s| you)\\b"],
	["mean", "\\bi hate you\\b|\\b(?:bad|stupid|dumb|ugly) (?:cat|raccoon|animal|thing)\\b|\\byou(?:'?re| are) (?:so )?(?:bad|stupid|dumb|ugly|annoying|weird)\\b|\\bshut up\\b"],
	["leave", "\\bgo away\\b|\\bleave me\\b|\\bshoo\\b"],
	["sweet", "\\bi (?:really )?(?:love|like) you\\b|\\bgood (?:cat|kitty|kitten|raccoon|boy|girl|job|work)\\b|\\byou(?:'?re| are) (?:so )?(?:cute|sweet|good|great|smart|funny|pretty|adorable|the best)\\b|\\bwell done\\b"],
	["come", "\\bcome (?:here|over|closer|with me|on)\\b|\\bfollow me\\b"],
	["sleep", "\\bgo to (?:sleep|bed)\\b|\\bgood ?night\\b|\\bsleep well\\b"],
	["play", "\\b(?:wanna|want to|let'?s|shall we|can we|will you) play\\b|\\bplay with me\\b"],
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
	"because", "maybe", "today", "cat", "kitty", "raccoon", "little", "much", "more", "been", "were", "are", "is", "see", "say", "tell", "still", "again", "also", "how", "why", "who", "can", "not", "but", "for", "her", "his", "it's", "i'm", "it", "a", "an", "i", "me", "my", "we", "us", "do", "did", "so", "to", "in", "on", "of", "at", "be"]

static var _tests: Array = []

var lines: Array = []            # the last things said: ["you" or "it", text]
var _m: CatMind
var _wait := -1.0                # seconds until it answers
var _reply := {}
var _asking := false


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


# --- Understanding ---------------------------------------------------------------------------

## {"kind", "about"}. kind is "" if it makes no sense to it; about is then a word it doesn't know, or "".
func understand(text: String) -> Dictionary:
	if _tests.is_empty():
		for row: Array in MEANT:
			_tests.append([row[0], RegEx.create_from_string(row[1])])
	var said := text.to_lower().replace("’", "'").strip_edges()
	for t: Array in _tests:
		var hit: RegExMatch = (t[1] as RegEx).search(said)
		if hit == null:
			continue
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
	return {"kind": "", "about": _strange_in(said)}


## "me a big red dragon please" -> "dragon"
func _thing_in(rest: String) -> String:
	rest = RegEx.create_from_string("\\b(?:please|for me|for us|now|today|again|too|and|or|with|because|that|if|when)\\b.*$|[^a-z' -]+").sub(rest, "", true).strip_edges()
	var known := _known_in(rest)
	if known != "":
		return known
	var words := Array(rest.split(" ", false)).filter(func(w: String) -> bool: return not LITTLE.has(w))
	return YourHands.clean_word(" ".join(PackedStringArray(words.slice(-2))))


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


func _strange_in(said: String) -> String:
	var best := ""
	for w in said.split(" ", false):
		var word := YourHands.clean_word(w)
		if word.length() > maxi(best.length(), 4) and not LITTLE.has(word) and not _m._world.words_read.has(word) and not word.contains(" "):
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
	var meant := understand(text)
	_m.looks_at_you = 5.0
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
	var fact := Cards.fact_of(meant.about) if meant.about != "" else ""
	return "%sThey say: \"%s\"\n%s\nAnswer as yourself: at most 12 words, small letters, plain and honest, no emoji. You never have to agree or obey. \"do\" is what you'll do about it (nothing, if in doubt), \"about\" is the one thing it's about, or empty. If it makes no sense to you, say so in your own way and set understood to false." % [
			"\n".join(before) + "\n" if not before.is_empty() else "", text.replace("\"", "'").left(200), "You are doing this right now: %s.%s" % [doing_now(), " You know this about it: " + fact if fact != "" else ""]]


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
	var about := YourHands.clean_word(str(answer.get("about", "")).to_lower())
	if meant.about != "":
		about = meant.about
	if answer.get("understood") == false and meant.kind == "" and meant.about != "":
		deed = "look up"
		about = meant.about
	_later(says, answer.tone, deed, about, 0.2)


## Only what it can say out loud: its own letters, nothing unkind.
static func sayable(text: String) -> String:
	var out := ""
	for letter in Gate.plain(text).to_lower().replace("’", "'"):
		if letter == " " or Words.FONT.has(letter.to_upper()):
			out += letter
	out = Gate.cut(out.strip_edges(), 84)
	return out if out.length() > 1 and Gate.kind_words(out) else ""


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


func _by_instinct(meant: Dictionary) -> void:
	var f := _f()
	var cat := _m.whose == "cat"
	var about: String = meant.about
	var says := ""
	var tone := "plain"
	var deed := "nothing"
	var bare: bool = f.you.hurt > 0.45
	match meant.kind:
		"hello":
			says = "you again." if bare else ("hello.|hi.|oh. you're talking to me." if cat else "hey hey.|hello, tall one.|hi. what did you bring?")
			tone = "happy" if f.you.warmth > 0.2 else "plain"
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
			var fact := Cards.fact_of(about)
			if meant.kind == "i like":
				_m._with_you.believe("likes:" + about, 1.0, 0.35)
			if meant.kind == "what is" and fact != "":
				says = fact
				tone = "idea"
			elif s.is_empty() and not Cards.can_make(about):
				says = "what is %s?|%s? i never saw one." % [Cards.a(about), about]
				tone = "idea"
				deed = "look up"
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
			f.feel("you sent it away", {"company": -0.12, "you.hurt": 0.04}, "%s wanted to be alone. I know that feeling." % Senses._first(f.your_name()))
		"play":
			deed = "play" if _would("play") else "nothing"
			says = ("okay. but i pick." if cat else "yes. yes. now.") if deed == "play" else "later.|i'm not in a playing mood."
			tone = "happy" if deed == "play" else "plain"
		"sleep":
			deed = "sleep" if f.now.energy < 0.1 else "nothing"
			says = "good night.|you, too." if deed == "sleep" else ("i'm not tired.|there's too much to do." if cat else "night is when it gets good.")
			tone = "sleepy" if deed == "sleep" else "plain"
		"sweet":
			f.feel("you said something nice", {"joy": 0.18, "company": 0.15, "you.warmth": 0.03, "you.trust": 0.01, "you.hurt": -0.05}, "%s said something nice. I'm keeping it." % Senses._first(f.your_name()))
			says = "oh.|okay. thank you.|i know. you're all right, too." if cat else "i know.|go on.|you have good taste."
			tone = "happy"
		"mean":
			f.feel("you said something mean", {"joy": -0.2, "company": -0.15, "you.hurt": 0.14, "you.trust": -0.05}, "%s said a mean thing. I don't know what I did." % Senses._first(f.your_name()))
			says = "that wasn't nice.|okay." if cat else "takes one to know one.|rude."
			tone = "sad" if cat else "angry"
			deed = "leave" if f.who.bold < 0.2 else "nothing"
		"sorry":
			f.feel("you said sorry", {"calm": 0.12, "you.hurt": -0.2, "you.trust": 0.02}, "%s said sorry. That's a small word and it works." % Senses._first(f.your_name()))
			says = "okay.|it's okay now." if cat else "fine. you owe me one.|okay. forgotten. mostly."
		"thanks":
			f.feel("you thanked it", {"pride": 0.12, "you.warmth": 0.02}, "")
			says = "you're welcome.|mhm." if cat else "any time.|that'll be one button."
		"yes", "no": says = "okay.|hm."
		_:
			_m._think_of([_m._sign("?")])
			if about != "":
				says = "%s? what's that?|i don't know the word %s." % [about, about]
				tone = "idea"
				deed = "look up"
			elif _m._rng.randf() < 0.65:
				says = "hm?|i don't understand.|say it with smaller words." if cat else "what?|huh.|is that human for something?"
	_later(says, tone, deed, about, 0.5 + _m._rng.randf() * (1.4 - 0.6 * f.who.open))


## Nobody here is a servant.
func _would(what: String, about := "") -> bool:
	var f := _f()
	var pull: float = 0.35 + 0.8 * f.you.warmth + 0.4 * f.you.trust - 1.2 * f.you.hurt + 0.2 * f.who.kind
	match what:
		"play": pull += 0.5 * f.who.playful + 0.4 * f.now.energy
		"make": pull += 0.4 * (f.subjects[about].interest if f.subjects.has(about) else 0.4) - 0.15
		"come": pull += 0.25 - 0.3 * maxf(-f.now.company, 0.0)
	return _m._rng.randf() < pull


func _later(says: String, tone: String, deed: String, about: String, wait: float) -> void:
	_reply = {"says": says, "tone": tone, "deed": deed, "about": about}
	_wait = wait


func tick(delta: float) -> void:
	if _wait < 0.0:
		return
	_wait -= delta
	if _wait >= 0.0:
		return
	var r := _reply
	_reply = {}
	if r.says != "":
		speak(r.says, r.tone)
	_act_on(r.deed, r.about)


## An answer always comes out, however quiet it is otherwise.
func speak(text: String, tone: String) -> void:
	var f := _f()
	text = Feelings._freshest(text, f.said)
	if not WithYou.can_be_said(text):
		text = sayable(text)
	if text == "":
		return
	f.said.append(text)
	if f.said.size() > 60:
		f.said.pop_front()
	lines.append(["it", text])
	f.spoke.emit(text, tone)


func _act_on(deed: String, about: String) -> void:
	var free := _m.doing in Petting.AT_REST or _m.doing in ["wander", "visit_go"]
	match deed:
		"look up":
			if about != "" and _m._with_you.errand == "":
				_m._with_you.errand = about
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
