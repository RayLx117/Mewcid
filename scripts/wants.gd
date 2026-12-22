class_name Wants
extends RefCounted
## What people do with something, read off a page: "used for riding", "to fly a kite", "people skate on it". No activity
## is listed here. Whether the animals can do one is another question (wanting.gd), and if they can't, somebody can be
## asked to make it possible (creator.gd).
##   {"doing": "driving", "on": "car", "how": [sentences], "from": title}

const MOST := 3
const HOW := 3                  # sentences to know it by
## Verbs that say nothing one could try.
const EMPTY := "(?i)^(?:be|have|includ|involv|us|mak|mean|refer|describ|consist|contain|follow|accord|provid|requir|allow|mark|sell|buy|purchas|own|sharpen|manufactur|produc|develop|consider|call|nam|defin|compar|own|cost|identify|identifi|find|get|tak|giv|see|look|know|seem|becom|creat|design|construct|surround|regard|concern|remain|avoid|prevent|protect|reduc|increas|improv|indicat|represent|determin|distinguish|classify|classifi|introduc|depend|belong|associat|relat|occur|happen|start|begin|end|stop|try|want|need|keep|support|replac|repair|damag|destroy|break|kill|hit|attack|fight|shoot|fir|own|insur|regulat|test|us|breed|transport|carry|carri|hold|stand|offer|serv|work|do|go|com|say|tell|think|feel|exist|bas|us|feed|eat|stor|clean|cook|bak|th|br|r|k|wedd|build|even|morn|ceil|bear|spr|str|cloth|meet|noth|someth|anyth|everyth|dur)(?:ing|e)?$"
## What they can do already, in their own way.
const CAN := ["painting", "drawing", "sculpting", "carving", "reading", "writing", "watching", "observing", "looking", "sleeping", "resting", "walking", "sitting", "dreaming", "listening", "touching", "decorating", "gardening", "planting", "growing", "collecting", "gathering", "displaying", "exhibiting", "arranging", "sorting", "studying", "photographing", "browsing", "acting", "dancing", "singing", "playing", "petting", "searching", "learning", "teaching", "building", "making"]
## "the art and technique of", "an activity that". A kite is "a light craft" too, so that isn't enough.
const IS_ONE := "\\b(?:the|an?) (?:\\w+ ){0,2}(?:art|practice|process|activity|hobby|pastime|sport|skill|technique|study)(?: (?:and|or) \\w+)? (?:of|that|which|in which|where|involving|to)\\b"
const VERB := "[a-z]{3,14}"

static var _nouns := {}


static func in_text(title: String, text: String) -> Array:
	var name := title.to_lower().get_slice(" (", 0).strip_edges()
	if name.length() < 3 or name.length() > 40 or not Gate.kind_words(name) or Pastime._match(Pastime.NOT_HERE).search(name):
		return []
	text = Gate.opening(title, text).left(9000)
	var last := name.get_slice(" ", name.get_slice_count(" ") - 1)
	var one := Bond.one(last)
	var it := "(?:%s|%s|%s)" % [_safe(last), _safe(one), _safe(Cards.plural(one))]
	var found := {} # doing -> [how often, on, [sentences]]
	var sentences := Life.sentences(text)
	# The page may be about doing it: "Skateboarding is", "Architecture is the art of".
	var first := Gate.first_sentence(text).left(260)
	if ((one.ends_with("ing") and Reader._match("[aeiouy]", one.trim_suffix("ing"))) or Reader._match(IS_ONE, first)) and _is_new_to_them(name, one):
		var on := _thing_for(name, text)
		found[name] = [3, on, []]
	for s in sentences:
		var low := s.to_lower()
		if s.length() < 15 or s.length() > 300 or not Gate.kind_words(s) or Pastime._match(Pastime.NOT_HERE).search(s) or Reader._match(Bond.NOT_SO, s):
			continue
		if found.has(name) and found[name][2].size() < HOW and found.size() == 1 and (low.contains(one.left(5)) or found[name][2].is_empty()):
			found[name][2].append(_told(s))
			continue
		for doing: String in _in_sentence(low, it):
			if not _is_new_to_them(doing, doing) or name.contains(doing):
				continue
			if not found.has(doing):
				found[doing] = [0, one if name == last else name.trim_suffix(last) + one, []]
			found[doing][0] += 1
			if found[doing][2].size() < HOW:
				found[doing][2].append(_told(s))
	var out := []
	var order := found.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return found[a][0] > found[b][0])
	for doing: String in order.slice(0, MOST):
		if not found[doing][2].is_empty() and Abilities.sayable(doing) == doing:
			out.append({"doing": doing, "on": found[doing][1], "how": found[doing][2], "from": Gate.cut(Gate.plain(title), 60)})
	return out


static func _told(s: String) -> String:
	return Gate.cut(Gate.plain(s), 200)


static func _safe(word: String) -> String:
	return RegEx.create_from_string("[^a-z' -]").sub(word, "", true)


static func _is_new_to_them(doing: String, last: String) -> bool:
	return not last in CAN and not doing in CAN and Reader._match(EMPTY, last) == null and doing.length() <= Abilities.DOING_WORDS and Gate.kind_words(doing) and Pastime._match(Pastime.NOT_HERE).search(doing) == null and not Pastime.known.has(doing)


## All the ways to say it.
static func _in_sentence(low: String, it: String) -> Array:
	var out := []
	for hit in Pastime._match("\\bused (?:\\w+ly )?(?:for|in) ((?:%sing(?:, | and |, and | or )?)+)" % VERB).search_all(low):
		for word in hit.get_string(1).replace(" and ", ",").replace(" or ", ",").split(",", false):
			_add(out, word.strip_edges())
	for hit in Pastime._match("\\b(%sing) (?:(?:a|an|the|their|your|his|her|in|on|with|of) ){0,2}(?:\\w+ )?%s\\b" % [VERB, it]).search_all(low):
		_add(out, hit.get_string(1))
	for hit in Pastime._match("\\b%s (%sing)\\b(?! (?:the|a|an|to|with|from|by|for)\\b)" % [it, VERB]).search_all(low):
		_add(out, hit.get_string(1))
	for hit in Pastime._match("\\bto (%s) (?:(?:a|an|the|their|your|in|on|with) ){1,2}%s\\b" % [VERB, it]).search_all(low):
		_add(out, gerund(hit.get_string(1)))
	for hit in Pastime._match("\\b(?:people|children|riders|players|fans|visitors|many|they|one|you) (?:can |may |often |usually |also |love to |like to ){0,2}(%s) (?:(?:on|in|with|down|over) )?(?:it|them|(?:the |a |an |these |their )?%s)\\b" % [VERB, it]).search_all(low):
		_add(out, gerund(hit.get_string(1)))
	return out


static func _add(out: Array, word: String) -> void:
	# "ceiling", "string" and "during" look like it, but nobody does them. The verb inside has to have a vowel.
	if word.length() > 5 and word.ends_with("ing") and Reader._match("[aeiouy]", word.trim_suffix("ing")) and not out.has(word):
		out.append(word)


static func gerund(verb: String) -> String:
	if verb.ends_with("ing") or verb.length() < 3:
		return ""
	if verb.ends_with("ie"):
		return verb.trim_suffix("ie") + "ying"
	if verb.ends_with("e") and not verb.right(2) in ["ee", "oe", "ye"]:
		return verb.trim_suffix("e") + "ing"
	if RegEx.create_from_string("^[^aeiou]*[aeiou][bdgklmnprt]$").search(verb) and not verb.right(1) in ["k"]:
		return verb + verb.right(1) + "ing"
	return verb + "ing"


## "Skateboarding" needs a skateboard, "kite flying" a kite, "architecture" nothing special.
static func _thing_for(name: String, text: String) -> String:
	for word in name.split(" ", false):
		var stem := word.trim_suffix("ing")
		if stem != word:
			for try: String in [stem, stem + "e", stem.left(-1) if stem.length() > 3 and stem.right(1) == stem[-2] else ""]:
				if try.length() > 2 and (Cards.named(try) != "" or Bond.who_in(" " + try) != "" or low_count(text, try) > 1):
					return try
		elif Cards.named(word) != "" or Bond.who_in(" " + word) != "":
			return Bond.one(word)
	return ""


## How often it's there as a thing: "a skateboard", "the skateboard".
static func low_count(text: String, word: String) -> int:
	return Pastime._match("(?i)\\b(?:a|an|the|their|your|his|her) (?:\\w+ )?%s\\b" % _safe(word)).search_all(text).size()


static func is_sound(w: Variant) -> bool:
	return w is Dictionary and w.get("doing") is String and w.doing.length() > 2 and w.doing.length() <= Abilities.DOING_WORDS and Abilities.sayable(w.doing) == w.doing and Gate.kind_words(w.doing) and w.get("on") is String and w.on.length() <= 40 and Gate.kind_words(w.on) \
			and w.get("from") is String and w.get("how") is Array and w.how.size() <= HOW and w.how.all(func(s: Variant) -> bool: return s is String and s.length() <= 200 and Gate.kind_words(s))


static func all_sound(a: Variant) -> bool:
	return a is Array and not a.is_empty() and a.size() <= MOST and a.all(is_sound)
