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
## A game or a sport nobody here knows the rules of. game.gd reads the ones it can play by itself.
const PLAYED := "(?i)\\b(?:is|are|was) (?:an?|the|any of) (?:[\\w-]+,? (?:and |or )?){0,5}?(?:game|sport|puzzle|dance|martial art|toy)s?\\b"
const NOT_PLAYED := "(?i)\\b(?:video ?games?|computer|console|developed by|software|television|series|film|song|album|company|franchise)\\b"
const RULES := "(?i)\\b(?:players?|teams?|moves?|turns?|wins?|won|goals?|board|ball|pieces?|throw\\w*|catch\\w*|hit|roll\\w*|steps?|circle|squares?|points?|partners?)\\b"
## What things do that says nothing one could see.
const PALE := "(?i)^(?:be|hav|do|can|may|will|must|might|could|should|would|vary|vari|rang|differ|appear|refer|exist|liv|weigh|measur|reach|last|form|play|serv|act|stay|remain|receiv|arriv|gain|lack|resembl|match|share|shar|compris|date|dat|evolv|emerg|spread|domin|prefer|requir|date|com|get|help|affect|caus|influenc|cover|contribut|die|di|kill|eat|feed|attack|bite|bit|mat|breed|suffer|cost|sell|earn|vot|think|feel|happen|occur|name|nam|typ|type|part|sit|li|lie|stand|look|seem|us|use|age|grow)(?:ing|e)?$"
const VERB := "[a-z]{3,14}"

static var _nouns := {}


static func in_text(title: String, text: String) -> Array:
	var name := title.to_lower().get_slice(" (", 0).strip_edges()
	if name.length() < 3 or name.length() > 40 or not Gate.kind_words(name):
		return []
	text = Gate.opening(title, text).left(9000)
	var last := name.get_slice(" ", name.get_slice_count(" ") - 1)
	var one := Bond.one(last)
	var it := "(?:%s|%s|%s)" % [_safe(last), _safe(one), _safe(Cards.plural(one))]
	var found := {} # doing -> [how often, on, [sentences]]
	var sentences := Life.sentences(text)
	var first := Gate.first_sentence(text).left(260)
	# The page may be about doing it: "Skateboarding is", "Architecture is the art of".
	if ((one.ends_with("ing") and Reader._match("[aeiouy]", one.trim_suffix("ing"))) or Reader._match(IS_ONE, first)) and _is_new_to_them(name, one):
		var on := _thing_for(name, text)
		found[name] = [3, on, []]
	if found.is_empty() and Reader._match(PLAYED, first) and not Reader._match(NOT_PLAYED, first) and Game.from_text(title, "", text).is_empty() and _is_new_to_them(name, one):
		var rules := []
		for s in sentences:
			if rules.size() < HOW and s.length() < 300 and Gate.kind_words(s) and Reader._match(RULES, s) and not Reader._match(NOT_PLAYED, s):
				rules.append(_told(s))
		if not is_a_doing(name):
			return []
		return [{"doing": name, "on": one if name == one and Reader._match("(?i)\\btoy\\b", first) else "", "how": rules, "from": Gate.cut(Gate.plain(title), 60)}] if not rules.is_empty() and Abilities.sayable(name) == name else []
	for s in sentences:
		var low := s.to_lower()
		if s.length() < 15 or s.length() > 300 or not Gate.kind_words(s) or Reader._match(Bond.NOT_SO, s):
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
	var does := _what_it_does(one, sentences)
	if not does.is_empty() and Abilities.sayable(does[0]) == does[0]:
		found[does[0]] = [does[1].size(), one if name == last else name.trim_suffix(last) + one, does[1].slice(0, HOW)]
	var out := []
	var order := found.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return found[a][0] > found[b][0])
	for doing: String in order.slice(0, MOST):
		if not found[doing][2].is_empty() and Abilities.sayable(doing) == doing and is_a_doing(doing, found[doing][1]):
			out.append({"doing": doing, "on": found[doing][1], "how": found[doing][2], "from": Gate.cut(Gate.plain(title), 60)})
	return out


## Can somebody want to do that? "Skateboarding" and "flying a kite" are something. "Loving" isn't, and with "riding",
## "throwing" or "making it open" alone nobody knows what, unless it's known on what ("horse").
static func is_a_doing(doing: String, on := "") -> bool:
	const OF_SOMETHING := ["riding", "throwing", "catching", "holding", "hitting", "rolling", "folding", "gluing", "lighting", "mixing", "planting", "picking", "pouring", "tying", "wrapping", "feeding", "playing", "performing", "typing", "kicking", "shaking", "tossing"]
	if on != "" and not Pastime.is_doing(on, ""): # "making it open" is fine for a drawbridge
		return true
	if doing.contains(" "):
		return Reader._match("(?i) (?:it|them|him|her|this|that)\\b", doing) == null
	var verb := doing.trim_suffix("ing")
	return not doing in OF_SOMETHING and not Reading.PALE.contains(" %s " % verb) and not Reading.PALE.contains(" %se " % verb)


## Something it does by itself that nobody here knows how to show yet: "geysers gurgle", "the drawbridge opens". One would
## have to see it more than once, in more than one form, to be sure that it's a verb. Returns ["making it open", [sentences]], or [].
static func _what_it_does(one: String, sentences: PackedStringArray) -> Array:
	var all := " ".join(sentences).to_lower()
	var said := {}
	for s in sentences:
		var low := s.to_lower()
		if s.length() > 300 or not Gate.kind_words(s) or Reader._match(Bond.NOT_SO, s):
			continue
		for hit in Pastime._match("(?:\\b(?:an?|the|each|every|most|some|this) (?:[a-z]+ )?%s (?:slowly |suddenly |often |then |also |usually )?([a-z]{3,11}?)(?:s|es)\\b)|(?:\\b%s (?:can |may |slowly |suddenly |often |also |usually ){0,2}([a-z]{3,11})\\b)|(?:\\bit (?:slowly |suddenly |then )?([a-z]{3,11}?)(?:s|es)\\b)" % [_safe(one), _safe(Cards.plural(one))]).search_all(low):
			var verb := hit.get_string(1) + hit.get_string(2) + hit.get_string(3)
			var doing := gerund(verb)
			if verb.ends_with("s") or verb.ends_with("ed") or verb.ends_with("ly") or doing == "" or Reader._match(PALE, doing) or Reader._match(EMPTY, doing) or not Gate.kind_words(verb):
				continue
			if Life.DEEDS.values().any(func(p: String) -> bool: return Life._find(p, verb) != null or Life._find(p, doing) != null or Life._find(p, s) != null):
				continue # that much it can already do
			if Pastime._match("\\b(?:a|an|the|of|its|their|and|in|with) %ss?\\b" % verb).search(all) or not Pastime._match("\\b(?:%s|%sed|to %s|can %s|will %s|%sd)\\b" % [doing, verb, verb, verb, verb, verb]).search(all):
				continue
			if not said.has(verb):
				if hit.get_string(3) != "": # "it" could be anything
					continue
				said[verb] = []
			if not said[verb].has(_told(s)):
				said[verb].append(_told(s))
	var best := ""
	for verb: String in said:
		if best == "" or said[verb].size() > said[best].size():
			best = verb
	return ["making it " + best, said[best]] if best != "" else []


static func _told(s: String) -> String:
	return Gate.cut(Gate.plain(s), 200)


static func _safe(word: String) -> String:
	return RegEx.create_from_string("[^a-z' -]").sub(word, "", true)


static func _is_new_to_them(doing: String, last: String) -> bool:
	return not last in CAN and not doing in CAN and Reader._match(EMPTY, last) == null and doing.length() <= Abilities.DOING_WORDS and Gate.kind_words(doing) and not Pastime.known.has(doing)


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
