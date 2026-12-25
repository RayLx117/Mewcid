class_name AskWeb
extends Node
## When they don't know what to say, they do what everybody does: they ask the internet, quickly and under the table. The search engine
## they use answers whole sentences by itself, for free and without an account. It gets what you said, who is talking and how to
## answer, on a page nobody sees, and what it writes there is cleaned and said as their own. What is private never goes there.
##
## Order of things in a talk: what they know themselves, this here, the small model on this computer, and then an honest "i don't know".

const WHEN := ["Off", "When stuck", "Always"]
const PATIENCE := 16.0
const TURNS_TO_THE_SEARCH := 8.0  # seconds without a word on the page that answers. Then the usual page of results
const ROOM := 460                 # letters in one question
const RESTS := 45.0               # seconds until the page is given back, so nothing runs for nobody
const ME := {
	"cat": "You are a small friendly cat in a quiet world of blocks, talking to your human friend.",
	"raccoon": "You are a cheeky friendly raccoon who builds houses in a world of blocks, talking to your human friend.",
}
const HOW := "Reply like a smart 9 year old, in one short sentence, max 14 words, no emoji, no lists."
## What such an answer has around it, and what doesn't belong into a talk.
const AROUND := "(?i)^(?:ai (?:answers?|overview|generated answer)|ask brave|brave(?: search)?|answer(?:ed)?(?: with ai)?|finished|thinking\\W*|searching\\W*|assist|search assist|sources?|context|show more|copy|share|follow[- ]?up|more)\\b[:. ]*"
const NOT_SAID := "(?i)\\b(?:https?:|www\\.|as an? (?:ai|language model|assistant)|language model|i(?:'m| am) an? (?:ai|assistant|search)|search results?|sources?:|provided context|the (?:user|context|prompt|query)|year[- ]old|max(?:imum)? \\d+ words|based on the|can't (?:roleplay|assist)|cannot assist|here(?:'s| is) (?:a|the|one) (?:reply|response|answer|sentence))\\b"

## Automatic checks answer for it: func(question) -> String, what stands on the page.
static var pretend: Callable

var when := 1
var last_took := 0.0
var asked := 0
var answered := 0

var _web: Web
var _page: Web
var _now := {}                  # {"done", "said", "question", "since", "way", "words", "again"}
var _until := 0.0               # not before that, somebody asked whether it's a robot
var _idle := 0.0
var _look := 0.0


func setup(web: Web) -> void:
	_web = web


func is_there() -> bool:
	if when == 0:
		return false
	if pretend.is_valid():
		return true
	return _web != null and Web.exists() and (Web.stand_in.is_null() or Web.stand_in.get_object() == null) and _web.has_room("asks") and Time.get_unix_time_from_system() > _until


func is_busy() -> bool:
	return not _now.is_empty()


## before: the last things that were said, [["you", ...], ["cat", ...]].
static func question(who: String, said: String, before: Array, about := "") -> String:
	var out := "%s %s " % [ME[who], HOW]
	var ends := "Your friend says: \"%s\"" % said.replace("\"", "'").replace("\n", " ").left(170)
	var middle := ""
	if about != "":
		middle = about + " "
	for i in range(before.size() - 1, maxi(before.size() - 4, -1), -1):
		var line := "%s: %s " % ["Friend" if before[i][0] == "you" else "You", str(before[i][1]).replace("\"", "'").left(80)]
		if out.length() + middle.length() + line.length() + ends.length() > ROOM - 14:
			break
		middle = line + middle
	return (out + ("Before: " + middle if middle != "" else "") + ends).left(ROOM)


## done gets the sentences it may say, maybe none.
func ask(who: String, said: String, before: Array, done: Callable) -> void:
	if is_busy() or not is_there():
		done.call(PackedStringArray())
		return
	asked += 1
	var full := question(who, said, before)
	if pretend.is_valid():
		var says := clean(str(pretend.call(full)), full, said)
		answered += int(not says.is_empty())
		done.call(says)
		return
	_page = _web.sit("asks", -2)
	if _page == null:
		done.call(PackedStringArray())
		return
	if not _page.arrived.is_connected(_sees):
		_page.arrived.connect(_sees)
		_page.lost.connect(_is_lost)
	_idle = 0.0
	_look = 1.2
	_now = {"done": done, "said": said, "question": full, "since": Time.get_ticks_msec(), "way": "asks", "words": "", "again": 0}
	SurfLog.say("asks", "ASK", full)
	_page.open(Web.answers_address(full))


## Something to know and not something to say: done gets the page's words as they are, or "".
func look_up(words: String, done: Callable) -> void:
	if is_busy() or not is_there():
		done.call("")
		return
	asked += 1
	if pretend.is_valid():
		done.call(str(pretend.call(words)))
		return
	_page = _web.sit("asks", -2)
	if _page == null:
		done.call("")
		return
	if not _page.arrived.is_connected(_sees):
		_page.arrived.connect(_sees)
		_page.lost.connect(_is_lost)
	_idle = 0.0
	_look = 1.5
	_now = {"done": done, "said": words, "question": words, "since": Time.get_ticks_msec(), "way": "searches", "words": "", "again": 0, "facts": true}
	SurfLog.say("asks", "LOOKS UP", words)
	_page.open(Web.ask_address(words.left(150), "asks"))


## A longer question, and all of what the page that answers writes: done gets it as it is, or "".
func explain(words: String, done: Callable) -> void:
	if is_busy() or not is_there():
		done.call("")
		return
	asked += 1
	if pretend.is_valid():
		done.call(str(pretend.call(words)))
		return
	_page = _web.sit("asks", -2)
	if _page == null:
		done.call("")
		return
	if not _page.arrived.is_connected(_sees):
		_page.arrived.connect(_sees)
		_page.lost.connect(_is_lost)
	_idle = 0.0
	_look = 1.2
	_now = {"done": done, "said": words, "question": words, "since": Time.get_ticks_msec(), "way": "explains", "words": "", "again": 0, "facts": true}
	SurfLog.say("asks", "EXPLAINS", words)
	_page.open(Web.answers_address(words))


func _took() -> float:
	return (Time.get_ticks_msec() - _now.since) * 0.001


func _process(delta: float) -> void:
	if _now.is_empty():
		if _page:
			_idle += delta
			if _idle > RESTS:
				_page.arrived.disconnect(_sees)
				_page.lost.disconnect(_is_lost)
				_page.give_back("asks")
				_page = null
		return
	if _took() > PATIENCE:
		_over(_now.words)
		return
	if _now.way == "asks" and _now.words == "" and _took() > TURNS_TO_THE_SEARCH:
		_now.way = "searches"
		_look = 1.5
		_page.open(Web.ask_address(_now.said.left(150), "asks"))
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.7
		_page.look()


## It writes while one looks. When nothing more came since the last look, that's all of it.
func _sees(page: Page) -> void:
	if _now.is_empty():
		return
	var text := page.title + " " + " ".join(PackedStringArray(page.text.slice(0, 4).map(func(t: Dictionary) -> String: return t.words)))
	if Surfing.asks_for_a_human(text):
		_until = Time.get_unix_time_from_system() + 1800.0
		_over("")
		return
	if _now.has("facts"): # what the results say counts, too, once they stopped coming
		var all := page.answer + "\n" + "\n".join(PackedStringArray(page.text.map(func(t: Dictionary) -> String: return t.words)))
		_now.again = _now.again + 1 if all.length() > 200 and absi(all.length() - _now.words.length()) < 40 else 0
		_now.words = all
		if _now.again >= (1 if page.answer.length() > 40 else 4):
			_over(all)
		return
	if page.answer.length() < 12:
		if _now.way == "searches": # no answer of its own there. Then what the pages it found say about it
			var from_them := from_results(page, _now.said)
			_now.again = _now.again + 1 if from_them != "" else 0
			if _now.again > 2:
				_over(from_them)
		return
	_now.again = _now.again + 1 if page.answer == _now.words else 0
	_now.words = page.answer
	if _now.again >= 1 and not clean(page.answer, _now.question, _now.said).is_empty():
		_over(page.answer)


func _is_lost(_why: String) -> void:
	if _now.is_empty():
		return
	if _now.way == "asks": # the page that answers isn't there. The one with the results may be
		_now.way = "searches"
		_look = 1.5
		_page.open(Web.ask_address(_now.said.left(150), "asks"))
		return
	_over("")


## Somebody wants to know something, and the results say it in a sentence. "" if none of them does, or if it was about the two of you.
static func from_results(page: Page, said: String) -> String:
	if not Surfing._word_in("(?i)^(?:(?:hey|so|and|ok|okay|but|hm+),? )*(?:what|who|where|when|why|how|which|do|does|did|is|are|was|were|can)\\b", said) or Surfing._word_in("(?i)\\b(?:you|your|yours|i|me|my|we|us|our)\\b", said):
		return ""
	var about := {}
	for w in said.to_lower().replace("'s", "").split(" ", false):
		w = w.rstrip("?!.,").lstrip("\"'")
		if w.length() > 2 and not Surfing._word_in("^(?:what|who|where|when|why|how|which|does|did|are|was|were|can|the|and|for|that|this|there|have|has|had|much|many|hey|okay|but|its|with|from)$", w):
			about[w.trim_suffix("s")] = true
	var best := ""
	var most := 0.0
	for t in page.text:
		if t.words.length() < 25:
			continue
		for one in Life.sentences(t.words):
			var s := one.strip_edges()
			if s.length() < 20 or s.contains("?") or s.contains("...") or s.contains("…") or not s.right(1) in [".", "!"] or clean(s, "", said).is_empty():
				continue
			var low := s.to_lower()
			var hits := about.keys().filter(func(w: String) -> bool: return low.contains(w)).size() / maxf(about.size(), 1.0) - s.length() * 0.0005
			if hits > most:
				most = hits
				best = s
	return best if most > 0.55 else ""


func _over(words: String) -> void:
	var one := _now
	last_took = _took()
	_now = {}
	_idle = 0.0
	if one.has("facts"):
		answered += int(words != "")
		SurfLog.say("asks", "FOUND", "%.1f s: %s <- %s" % [last_took, one.question, words.left(200)])
		if one.done.is_valid():
			one.done.call(words)
		return
	var says := clean(words, one.question, one.said)
	answered += int(not says.is_empty())
	SurfLog.say("asks", "TOLD", "%.1f s, by the page that %s: %s <- %s" % [last_took, one.way, " / ".join(says) if not says.is_empty() else "nothing", words.left(300)])
	if one.done.is_valid():
		one.done.call(says)


## The one or two sentences in it that somebody could say in a talk.
static func clean(words: String, asked_it: String, said: String) -> PackedStringArray:
	var out := PackedStringArray()
	var text := words.replace(asked_it, " ").replace("“", "\"").replace("”", "\"").replace("’", "'")
	text = RegEx.create_from_string("\\[\\d+\\]|\\*+|#+ ").sub(text, "", true)
	for i in 4: # its own headings stand in front, with nothing between
		text = RegEx.create_from_string(AROUND).sub(text.strip_edges(), "")
	for s in Life.sentences(text):
		var one := s.strip_edges().trim_prefix("- ")
		one = RegEx.create_from_string("(?i)^(?:cat|raccoon|you|me|reply|answer): ").sub(one, "").replace("\"", "").strip_edges()
		if one.length() < 2 or RegEx.create_from_string(NOT_SAID).search(one) != null or asked_it.contains(one) and one.length() > 8 or one.to_lower().rstrip("?!. ") == said.to_lower().rstrip("?!. "):
			continue
		one = fits(one)
		if one != "" and not out.has(one):
			out.append(one)
		if out.size() == 2:
			break
	return out


## Short enough to say, or a shorter one out of it that is still whole. "" if there is none.
static func fits(one: String) -> String:
	var most := 84
	var says := Gate.plain(one).strip_edges()
	if says.length() > most:
		var at := -1
		for stop: String in [", because ", " because ", ", but ", ", so ", ", which ", ", and ", ", while ", "; ", ", ", " – ", " - "]:
			var there := says.find(stop, 18)
			if there > 0 and there <= most:
				at = there
				break
		if at < 0:
			return ""
		says = says.left(at) + "."
	return Talking.sayable(says)


func how_it_is() -> String:
	if when == 0:
		return "They only say what they can think of themselves"
	return "When they don't know what to say, they ask the AI of their search engine what you asked. Nothing private" + (". Last answer after %.1f s" % last_took if last_took > 0.0 else "")
