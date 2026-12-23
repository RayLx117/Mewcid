class_name Exchange
extends RefCounted
## A few sentences that belong together. What you say right after its answer is about the same thing: "why?", "no",
## "a blue one", "me too", or what a word means that it asked you about.

const LASTS := 70.0             # seconds until it has moved on
const ONES := "\\b(?:one|ones|it|them|they|those|these)\\b"
const WHY := "^(?:but |and |oh |no,? |ok(?:ay)?,? )*(?:why|how come|what for)\\b.{0,30}$"
const AGAIN := "^(?:what|huh|pardon|sorry what|come again|say (?:that|it) again|what do you mean(?: by that)?|what does that mean|i don'?t (?:get|understand) (?:it|that|you))$"
const MORE := "^(?:and|and then|and\\?|then what|more|tell me more|what else|anything else|go on|like what|such as|continue|keep going|say more)(?: about (?:it|that|them))?$"
const REALLY := "^(?:wait,? |oh,? |omg,? |what,? |no,? |hm,? )*(?:really|are you sure|you sure|is that (?:so|true)|no way|for real|seriously|wow|whoa|oh|ooh|cool|nice|neat|interesting|huh cool|i see|haha\\w*|lol|good to know|i didn'?t know that|that'?s \\w+)$"
const TOO := "^(?:me,? too|me,? neither|same|same here|i do,? too|so do i|i agree|i think so,? too|true|exactly|right|you'?re right)$"
const NOT := "^(?:no|nope|nah|not really|not anymore|i don'?t|i do not|not me|i disagree|that'?s not true|you'?re wrong|wrong|never)\\b"
const DONT_KNOW := "^(?:i )?(?:dunno|don'?t know|do not know|no clue)$|\\bno idea\\b|\\bidk\\b|\\bi don'?t know\\b"
const MEANS := "^(?:(?:it|that|they|an?|the|its|kind|sort|type|like|just|something|well|oh|um)\\b(?:'?s|'?re)?|is|are|of|means?|[,\\s])*(.*)$"
const SIZES := {"giant": "\\b(?:big|bigger|huge|giant|large|larger|enormous)\\b", "tiny": "\\b(?:small|smaller|tiny|little|mini)\\b", "with wings": "\\bwings\\b|\\bflying\\b", "on wheels": "\\bwheels\\b", "upside down": "\\bupside down\\b", "tower": "\\btall(?:er)?\\b"}

var about := ""                 # what it's about
var kind := ""                  # what you meant before
var says := ""                  # what it said last
var asked := ""                 # what it wants to know: "what is", "still", "own", or nothing
var deed := ""                  # what it is going to do about it
var refused := ""               # what it didn't want to do
var told := 0                   # how many things it has told you about this
var turn := 0                   # whoever said something to you last has the highest
var _at := -1e6

static var _turns := 0

var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


func is_open() -> bool:
	return says != "" and _m.feelings.age - _at < LASTS * maxf(_m.pace, 1.0)


func forget() -> void:
	about = ""
	kind = ""
	says = ""
	asked = ""
	deed = ""
	refused = ""
	told = 0


## It said something to you. That's what the two of you are at now.
func goes_on(what: String, new_about: String, new_kind: String, new_deed := "", question := "") -> void:
	if new_about != "" and new_about != about:
		about = new_about
		told = 0
	elif not is_open() and new_about == "":
		about = ""
	if not new_kind in ["why", "again", "really", "more"]:
		kind = new_kind
		refused = new_kind if new_kind in ["make", "come", "play", "sleep"] and new_deed == "nothing" else ""
	says = what
	deed = new_deed
	asked = question if question != "" else ("own" if what.contains("?") else "")
	_at = _m.feelings.age
	_turns += 1
	turn = _turns


static func _is(pattern: String, text: String) -> bool:
	return YourWords._has(pattern, text) != null


## What you mean, with what was said just before in mind. meant: what it would be on its own.
func belongs(text: String, meant: Dictionary) -> Dictionary:
	var said := text.to_lower().replace("’", "'").strip_edges()
	var bare := said.rstrip("?!., ")
	if meant.kind in ["private", "name", "mean", "sorry", "thanks", "sweet", "leave", "in need", "down", "surprise", "learned", "computer", "time"]:
		return meant
	if _is(WHY, said) and not (meant.kind == "wonders" and meant.about != "" and not _m.feelings.subjects.has(meant.about) and not _is("\\byou\\b", said)): # that can always be asked
		return {"kind": "why", "about": meant.about if meant.about != "" and _m.feelings.subjects.has(meant.about) else (about if is_open() else "")}
	if not is_open():
		return meant
	if _is(AGAIN, bare):
		return {"kind": "again", "about": about}
	if _is(MORE, bare):
		return {"kind": "more", "about": about}
	if _is(TOO, bare):
		return {"kind": "too", "about": about}
	if _is(DONT_KNOW, bare):
		return {"kind": "no idea", "about": about}
	var one := _another_way(said, meant)
	if not one.is_empty():
		return one
	if asked == "what is" and about != "" and meant.kind in ["", "topic", "no", "yes"]:
		var like := _what_you_said_it_is(said)
		if like != "":
			return {"kind": "explains", "about": about, "like": like}
	if meant.kind == "no" or _is(NOT, bare):
		return {"kind": "no", "about": about}
	if meant.kind == "yes":
		return {"kind": "yes", "about": about}
	if bare == "please" or bare == "pretty please" or bare == "come on":
		return {"kind": "please", "about": about}
	if _is(REALLY, bare):
		return {"kind": "really", "about": about}
	# "Can you make one?" "look it up" "what is it?" "they are so fast"
	if about != "" and _is("^(?:can|could|will|would) (?:you|u) (?:please )?(?:make|build|draw|paint|sculpt) (?:me |us )?(?:one|some|it|them|that)$", bare):
		return {"kind": "make", "about": about}
	if about != "" and _is(ONES, said):
		var whole := RegEx.create_from_string("\\blook (?:it|that|them|this) up\\b").sub(said, "look up " + about)
		whole = RegEx.create_from_string(ONES).sub(whole, about)
		var again := _m.talking.understand(whole)
		if again.about == about and not again.kind in ["", "topic"]:
			return again
		if meant.kind in ["", "topic", "doing"] and (meant.about == "" or meant.kind == "") and not said.strip_edges().ends_with("?") and (said.split(" ", false).size() < 3 or _is("^(?:they|these|those)(?:'re| are) (?:so |very |really |too |pretty |quite |all )*[a-z]+[.! ]*$", said)) and Gist.asks(said) == false:
			return {"kind": "listens", "about": about, "word": _last_word(said)}
	return meant


## "A blue one", "bigger", "no, with wings": the same thing, but different.
func _another_way(said: String, meant: Dictionary) -> Dictionary:
	if about == "" or said.split(" ", false).size() > 6 or not meant.kind in ["", "no", "yes", "topic", "make", "like"] or (meant.about != "" and meant.about != about and meant.kind in ["topic", "make", "like"] and not _is(ONES, said)):
		return {}
	if _is("^(?:and |but |so |ok )*(?:how (?!about)|what (?!about|if)|where|when|who|why|is|does|did|are)", said):
		return {} # "how big will it be?"
	if _is("^(?:and |but |oh |wow |so |haha |ok )*(?:you|u|he|she|they|we|i|there|everything|people|it|its|that|this|(?:the|my|your) [a-z]+)(?:'s|'re|'m| is| are| was| were| am| looks?| looked)? (?:so |really |very |pretty |just |such a |kind of |super |already |huge|tall|big|tiny|small)", said) and not _is("\\btoo\\b|\\bshould\\b|\\bnot\\b|\\bmust\\b|\\bneeds?\\b|\\bbe\\b", said):
		return {} # "it's tall", "you were huge": how it is, not how it should be
	var out := {"kind": "change", "about": about, "color": "", "how": "", "word": ""}
	var hit := YourWords._has("\\b(%s)\\b" % "|".join(PackedStringArray(Reader.COLORS.keys())), said)
	if hit:
		out.color = WithYou.family_near(Color(Reader.COLORS[hit.get_string(1)]))
		var both := YourWords._has("\\b((?:%s)(?:,? (?:and|with) (?:%s)|, (?:%s))*)\\b" % ["|".join(PackedStringArray(Reader.COLORS.keys())), "|".join(PackedStringArray(Reader.COLORS.keys())), "|".join(PackedStringArray(Reader.COLORS.keys()))], said)
		out.word = both.get_string(1) if both else hit.get_string(1)
	var not_so := YourWords._has("\\b(?:not|isn't|less) (?:that |so |too |as |quite )*(big|huge|tall|large|small|tiny|little)\\b|\\btoo (?:much )?(big|huge|tall|large|small|tiny|little)\\b", said)
	if not_so:
		out.how = "giant" if (not_so.get_string(1) + not_so.get_string(2)) in ["small", "tiny", "little"] else "tiny"
		out.word = (out.word + " and " if out.word != "" else "") + ("bigger" if out.how == "giant" else "smaller")
	for how: String in SIZES if not_so == null else {}:
		if _is(SIZES[how], said):
			out.how = how
			out.word = (out.word + " and " if out.word != "" else "") + str({"tower": "taller", "giant": "bigger", "tiny": "smaller"}.get(how, how))
			break
	return out if out.word != "" else {}


## "It's a kind of fish" -> "fish", if it knows what that is.
func _what_you_said_it_is(said: String) -> String:
	var hit := YourWords._has(MEANS, said)
	var known := _m.talking._known_in(hit.get_string(1) if hit else said)
	return known if known != about and Cards.can_make(known) else ""


static func _last_word(said: String) -> String:
	var words := said.split(" ", false)
	words.reverse()
	for w in words:
		var word := YourHands.clean_word(w)
		if word.length() > 2 and not Talking.LITTLE.has(word) and not YourWords.is_rude(word) and not word in ["them", "they", "one", "ones", "those", "these"]:
			return word
	return ""


# --- Its reasons ------------------------------------------------------------------------------

## The true reason, as far as it knows one. For what it feels, does, likes, wouldn't do or told you.
func reason() -> String:
	var f := _m.feelings
	var cat := _m.whose == "cat"
	var name := World.name_of(_m.job) if _m.job.has("recipe") else ""
	if refused != "":
		if f.you.hurt > 0.3:
			return "you hurt me before. i still have that."
		if refused == "sleep":
			return "i'm not tired. that's all."
		if f.now.energy < -0.4:
			return "i'm tired. it isn't you."
		return "i have %s in my head. there's no room now." % Cards.a(name) if name != "" else ("i didn't feel like it. that's a reason, too." if cat else "you didn't offer anything.")
	if about == "" and kind == "doing":
		return _of_the_job()
	if kind != "how" and not _m.smalltalk.before in ["", "remark", "telling"]: # why it thinks so
		return f.pick("i can't say it better. it sits low in my belly, and it's sure.|because of how it feels when i think of it. round.|i looked at it for a long time. then it was so.|i don't know why. it was in me already when i looked." if cat else "gut feeling. and it's a big gut.|because i'm me. it's a full-time job.|experience. and a bit of making it up.|why? good question. bad timing. i don't know.")
	if about == "" or kind == "how":
		var felt := _of_the_mood()
		return felt if felt != "" else _of_the_job()
	if kind == "recall":
		return "you said it %s. i kept it." % YourWords.day_words(int(_m._with_you.heard.talks.get(about, {}).get("before", Days.day_number() - 1)))
	if asked == "what is":
		return "because you said it, and i didn't know it." if cat else "a word i don't have is a word i need."
	if kind == "told" or kind == "what is":
		var more := next_line()
		return "i don't know why. but it also says: " + more if more != "" and more.length() < 48 else (more if more != "" else "it didn't say why. i looked for that.")
	var s: Dictionary = f.subjects.get(about, {})
	if s.has("from") and s.from != about:
		return "%s started it. one thing led to another." % Cards.the(s.from)
	if s.get("fondness", 0.0) < -0.3:
		return "i made one. it came out wrong. now i see that every time." if s.get("made", 0) > 0 else "they feel wrong. i can't say it better."
	if s.get("made", 0) > 1:
		return "i made %d by now. none of them is quite it." % int(s.made)
	var line := next_line()
	if line != "":
		return line
	if deed == "make":
		return "you asked. and now i want to see it, too." if cat else "why not? i have paws."
	return "i don't know. i looked inside. it's just there." if cat else "does it need a why? fine. it's fun."


func _of_the_job() -> String:
	var why := first_part(str(_m.job.get("why", ""))) if _m.job.has("recipe") else ""
	return why if why != "" else ("it was in my head. now it's out here." if _m.whose == "cat" else "my paws started. i only watch.")


## The last thing it wrote down while it felt like this.
func _of_the_mood() -> String:
	var f := _m.feelings
	var mood := f.mood()
	for i in range(f.notes.size() - 1, maxi(f.notes.size() - 14, -1), -1):
		if f.notes[i].get("mood") == mood:
			var says_it := first_part(str(f.notes[i].text))
			if says_it != "":
				return says_it
	return ""


## The first sentences, as many as can be said in one breath.
static func first_part(text: String) -> String:
	var out := ""
	for line in Reader.sentences(Gate.plain(text)):
		if out != "" and out.length() + line.length() > 80:
			break
		out = (out + " " + line).strip_edges()
	return Talking.sayable(out) if out.length() <= 84 else ""


## The next thing it knows about this that it hasn't told you yet. "" if that was all.
func next_line() -> String:
	var heard := _m._with_you.heard
	var line := heard.line_about(about, told)
	if line == "" and told == 0:
		line = Cards.fact_of(about)
	if line == "":
		return ""
	told += 1
	return YourWords.in_its_words(line, about)


# --- Answering -----------------------------------------------------------------------------------

## What you said changes something, whether it finds its own words or not. Returns what it will do.
func takes_in(meant: Dictionary) -> String:
	var w := _m._with_you
	var f := _m.feelings
	match meant.kind:
		"too":
			if about != "":
				w.believe("likes:" + about, 1.0, 0.3)
			f.feel("you feel the same", {"company": 0.18, "joy": 0.08, "you.warmth": 0.02}, "%s thinks so, too. Then we're two." % Senses._first(f.your_name()) if _m.senses.ready_for("wrote we're two", 900.0) else "")
		"no":
			if about != "" and asked in ["still", ""] and kind in ["recall", "like", "i like", "topic", "told"]:
				w.believe("likes:" + about, -0.6, 0.35)
			if asked == "still":
				f.feel("you don't think about it anymore", {"company": 0.03}, "%s doesn't think about %s anymore. Things go away in people." % [Senses._first(f.your_name()), Cards.plural(about)])
		"yes":
			if about != "" and asked == "still":
				w.believe("likes:" + about, 1.0, 0.45)
				f.feel("you still think about it, too", {"company": 0.2, "joy": 0.1, "you.warmth": 0.03, "you.trust": 0.01}, "I asked about %s, and %s still thinks about it, too." % [Cards.plural(about), f.your_name()])
		"explains":
			if w.heard.is_a_kind_of(meant.about, meant.like):
				f.feel("you explained a word", {"interest": 0.25, "company": 0.15, "you.warmth": 0.02, "you.gratitude": 0.1}, "")
				return "make"
			return "look up"
		"no idea":
			return "look up" if asked == "what is" and about != "" else "nothing"
		"change":
			return "make" if _m.talking._would("make", about) else "nothing"
		"please":
			var what := refused
			refused = ""
			return what if what in ["make", "come", "play"] and _m.talking._would(what, about) else "nothing"
	return ""


## [what it says, how] without the thinking model. "|" between ways of saying it.
func by_instinct(meant: Dictionary, will: String) -> Array:
	var cat := _m.whose == "cat"
	match meant.kind:
		"why": return [reason(), "plain"]
		"again": return ["i said: " + says if says.length() < 56 else Talking.sayable(says.get_slice(",", 0).left(80)), "plain"]
		"more":
			var line := next_line()
			if line != "":
				return [line, "idea"]
			if not _m.smalltalk.before in ["", "telling", "remark"]: # "like what?"
				var row := _m.smalltalk.answer(_m.smalltalk.by_kind(_m.smalltalk.before))
				if row[0] != "" and row[0] != says:
					return [row[0], row[1]]
			return ["that's all i have in my head. i'll go and read more.|that was all. i'll look again." if cat else "that's all you get for now. i'll dig deeper.", "plain"]
		"really":
			if told > 0:
				return ["yes. it stood there. i read it twice.|yes. i didn't make that up." if cat else "would i lie? don't answer that.|cross my tail.", "plain"]
			return ["yes.|i think so.|mhm." if cat else "yes, yes.|sure as pebbles.", "plain"]
		"too": return ["then we're two.|good. that's good.|i thought so." if cat else "knew it.|good taste. i get the bigger half.", "happy"]
		"no":
			if asked == "still":
				return ["okay. things go away.|then i'll think about it for both of us." if cat else "no? more for me.|your loss. i kept a good one.", "plain"]
			if asked == "what is":
				return ["okay. i'll look myself." if cat else "fine. keep your secret. i have a computer.", "plain"]
			if not _m.refer.waited_for().is_empty() or says.contains("?"):
				return ["okay. then not.|no. all right.|then we leave it how it is." if cat else "fine, fine.|suit yourself.|okay, forget i asked.", "plain"]
			return ["no? okay. i still do.|we don't have to like the same." if about != "" and cat else ("no? hm. think again.|more for me, then." if about != "" else "okay.|no what?"), "plain"]
		"yes":
			if asked == "still":
				return ["good. me too.|then it's not only in my head." if cat else "ha. i knew it. me too.|good. then we should get one.", "happy"]
			return ["okay.|good." if cat else "good. good.|deal.", "plain"]
		"no idea":
			return ["then nobody here knows. i'll look." if cat else "you don't know your own word? i'll find out.", "idea"] if will == "look up" else ["okay. it's all right not to know." if cat else "me neither. nice, isn't it?", "plain"]
		"explains":
			var like := Cards.a(meant.like)
			return ["%s is like %s. okay. i can see it now." % [meant.about, like] if cat else "like %s? that i can work with." % like, "idea"] if will == "make" else ["like %s? hm. i'll look, to be sure." % like, "idea"]
		"change":
			if about == "" and _m.refer.now_it() == "" and _m.refer.waited_for().is_empty():
				return ["make what %s? say the name, or show me.|which one should be %s? i don't want to do it to the wrong one." % [meant.word, meant.word] if cat else "%s, sure. which one, though?|make what, exactly, %s? i do things, i don't read minds. much." % [meant.word, meant.word], "idea"]
			if will == "make":
				return ["%s. okay. i can see it.|%s. that's better, yes." % [meant.word, meant.word] if cat else "%s? deal.|%s. fine. costs extra.|%s! now it's getting good." % [meant.word, meant.word, meant.word], "idea"]
			return ["%s %s. hm. i'd have to think about that." % [meant.word, Cards.plural(about)] if cat else "%s? do i look like a shop?" % meant.word, "plain"]
		"please": return ["okay. because you said please." if cat else "say it again. fine. fine.", "happy"] if will != "nothing" else ["not now. it isn't you." if cat else "nice word. still no.", "plain"]
		"listens":
			var word: String = meant.get("word", "")
			return ["%s. yes.|%s? i'll think about that." % [word, word] if cat else "%s? go on.|%s, huh. says who?" % [word, word], "plain"] if word != "" else ["mhm.|i'm listening." if cat else "and?|go on.", "plain"]
	return []


## For the thinking model: what your words are about, and what it can truthfully say.
func hint(meant: Dictionary) -> String:
	var out := ""
	if is_open() and says != "":
		out = "You just said: \"%s\"%s Their words are an answer to that. " % [says, " That was about \"%s\"." % about if about != "" else ""]
	match meant.kind:
		"why": out += "They want to know why. The true reason: %s " % reason()
		"more":
			var line := next_line()
			out += "They want to hear more. You also know: %s " % line if line != "" else "They want to hear more, but you know nothing more about it yet. "
		"explains": out += "They explain that \"%s\" is a kind of %s. " % [meant.about, meant.like]
		"change": out += "They want it to be: %s. " % meant.word
		"too": out += "They feel the same as you. "
	return out
