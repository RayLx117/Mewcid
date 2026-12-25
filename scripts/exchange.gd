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
			return "because you hurt me before."
		if refused == "sleep":
			return "i'm just not tired."
		if f.now.energy < -0.4:
			return "because i'm tired. it's not because of you."
		return "i'm thinking about %s right now." % Cards.a(name) if name != "" else "i just didn't feel like it."
	if about == "" and kind == "doing":
		return _of_the_job()
	if kind != "how" and not _m.smalltalk.before in ["", "remark", "telling"]: # why it thinks so
		return f.pick("i don't know. i just think so.|it's just a feeling.|hm, good question. i just like it that way.")
	if about == "" or kind == "how":
		var felt := _of_the_mood()
		return felt if felt != "" else _of_the_job()
	if kind == "recall":
		return "you told me %s. i remembered it." % YourWords.day_words(int(_m._with_you.heard.talks.get(about, {}).get("before", Days.day_number() - 1)))
	if asked == "what is":
		return "because i didn't know that word."
	if kind == "told" or kind == "what is":
		var more := next_line()
		return "i don't know why. but i also read this: " + more if more != "" and more.length() < 42 else (more if more != "" else "it didn't say why.")
	var s: Dictionary = f.subjects.get(about, {})
	if s.has("from") and s.from != about:
		return "it started with %s. then i kept reading." % Cards.the(s.from)
	if s.get("fondness", 0.0) < -0.3:
		return "i made one, and it didn't turn out well." if s.get("made", 0) > 0 else "i just don't like them."
	if s.get("made", 0) > 1:
		return "i already made %d, and i want to make a better one." % int(s.made)
	var line := next_line()
	if line != "":
		return line
	if deed == "make":
		return "because you asked. and i want to see it, too."
	return "i don't know. i just like it.|because it's fun!"


func _of_the_job() -> String:
	var why := first_part(str(_m.job.get("why", ""))) if _m.job.has("recipe") else ""
	return why if why != "" else "i had the idea, so i made it."


## What it did last is mostly why it feels like this.
func _of_the_mood() -> String:
	if _m.sharing.mad > 0.3 and _m.sharing.mad_about != "":
		return "because of %s." % Feelings.the(_m.sharing.mad_about)
	if _m.feelings.now.joy < -0.2:
		return "because i'm tired, i think." if _m.feelings.now.energy < -0.4 else ("because i was alone for a while." if _m.feelings.now.company < -0.4 else "i don't know. some days are like that.")
	var did := _m.plain._did_lately(1)
	return "because i %s. that was fun." % did if did != "" else "i don't know. i just feel good."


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
	for i in 5:
		var line := heard.line_about(about, told)
		if line == "" and told == 0:
			line = Cards.fact_of(about)
		if line == "":
			return ""
		told += 1
		var says := YourWords.in_its_words(line, about)
		if not _m.talking.lines.slice(-4).any(func(l: Array) -> bool: return str(l[1]).to_lower().contains(says.right(24).trim_suffix("."))): # not what it said a moment ago
			return says
	return ""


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
			return ["that's all i know. i can read more about it.|that was all. do you want me to look it up?", "plain"]
		"really":
			if told > 0:
				return ["yes, really! i read it.|yes! you can look it up.", "plain"]
			return ["yes, really.|yes! i mean it.", "plain"]
		"too": return ["yay, me too!|cool, then we both do.", "happy"]
		"no":
			if asked == "still":
				return ["oh, okay. that's fine.", "plain"]
			if asked == "what is":
				return ["okay. then i'll look it up.", "plain"]
			if not _m.refer.waited_for().is_empty() or says.contains("?"):
				return ["okay, no problem.|okay, then not.", "plain"]
			return ["oh, okay. why not?|that's okay." if about != "" else "okay.|oh, okay.", "plain"]
		"yes":
			if asked == "still":
				return ["cool, me too!", "happy"]
			return ["okay!|good.|nice.", "plain"]
		"no idea":
			return ["me neither. i'll look it up!", "idea"] if will == "look up" else ["that's okay. i don't know, either.", "plain"]
		"explains":
			var like := Cards.a(meant.like)
			return ["oh, like %s! okay, i get it." % like, "idea"] if will == "make" else ["like %s? okay, i'll look it up." % like, "idea"]
		"change":
			if about == "" and _m.refer.now_it() == "" and _m.refer.waited_for().is_empty():
				return ["which one should be %s?|%s? okay, but which one?" % [meant.word, meant.word], "idea"]
			if will == "make":
				return ["%s? okay, i'll do that!|okay, %s it is." % [meant.word, meant.word], "idea"]
			return ["%s? hm, i don't want to change it right now." % meant.word, "plain"]
		"please": return ["okay, okay!|okay, because you said please.", "happy"] if will != "nothing" else ["sorry, not now.", "plain"]
		"listens":
			var word: String = meant.get("word", "")
			return ["yeah, %s!|really? why?" % word, "plain"] if word != "" else ["okay. and then?|really? tell me more.", "plain"]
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
