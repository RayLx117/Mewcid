class_name Reading
extends RefCounted
## Reading, not only looking at words. It takes a text apart sentence by sentence: who does something, what they do, to what,
## with what, where, how one does it, and what is said to be good about it. That works on any page, also one about something
## else: a page on a town where people scrub the street for a parade, or a letter about a weekend in a canoe.
##
## What it understood is only data, and every bit of it stands in the text:
##   {"doing", "on", "who", "how": [steps], "where", "why", "says": the sentence, "sure": 0 to 1}
##
## It knows how sentences are built, not what there is to do out there. What people do comes from what it reads.

const MOST := 4                 # things people do it takes from one page
const STEPS := 5
const LONGEST := 420            # letters in a sentence it can still follow

## Endings of words that are never something one does.
const NAMING := "(?:tion|sion|ment|ness|ity|ance|ence|ship|ism|ology|hood|dom|ture|ous|ful|less|able|ible|ical|ive)$"
const DET := " the a an this that these those my your his her its our their some any each every no another both all many few several most other own one two three four five six seven eight nine ten eleven twelve twenty thirty forty fifty sixty seventy eighty ninety hundred thousand half enough more dozens hundreds thousands "
const PERSON := " i you he she we they who everyone everybody someone somebody anyone nobody "
const PEOPLE := " people person man woman men women child children kid kids boy boys girl girls brother brothers sister sisters mother father mom dad mum grandma grandpa grandmother grandfather uncle aunt cousin cousins family families friend friends team teams crowd crowds fan fans guest guests couple couples crew crews students student neighbours neighbors neighbour neighbor locals townspeople townsfolk monks monk kings king queen couples members member participants contestants enthusiasts beginners amateurs folks folk humans teenagers adults everyone tourists hobbyists residents citizens volunteers athletes pupils parents owners groups group others shepherds shepherd villagers players dancers keepers farmers riders beekeepers workers sailors miners painters runners climbers swimmers drivers pilots pilot champion champions chef chefs artist artists "
## Ends like somebody who does something, and is nobody.
const NOBODY := " flowers towers rivers letters numbers waters feathers containers computers papers corners borders layers powers trousers fingers shoulders spiders covers winters summers dinners hammers ladders headers markers rollers filters timers boosters stickers stairs doors floors colors colours mirrors motors factors sectors vectors indoors outdoors plants pants giants ants restaurants elephants lists wrists coasts posts tests forests guests quarters orders offers matters members rubbers rulers sliders speakers sneakers springers burgers crackers lobsters oysters tigers panthers otters beavers badgers hamsters roosters ulcers cancers meters litres liters centers centres theaters chapters posters printers scooters trailers tractors steamers freezers cookers boilers heaters blenders planters coolers coasters counters shutters gutters cylinders platters clusters disasters monsters lasers buffers servers browsers users others drawers sensors reactors conductors errors "
const AUX := " can may might must will would could should shall do does did don't doesn't didn't have has had having is are was were be been being am i'm we're they're you're i've we've i'd we'd they'd i'll we'll to not never let's use used "
const BE := " is are was were be been being am "
const HOWLY := " also often usually sometimes always just even still then now first finally simply again soon only once both else really actually typically generally traditionally commonly regularly frequently occasionally mostly mainly normally already all quickly slowly carefully gently together ever "
const PREP := " with in on at by from to for of into onto over under across through down up along around between behind beside beneath near against off out without until during after before like as about above below toward towards past inside outside upon among via per than within "
const PATHS := " in on into onto over under across through down up along around between behind beside near off past inside outside from at against like without "
const PARTS := " up down out off away back over around along across apart together through in on backwards forwards sideways upwards downwards backward forward "
const LINK := " and or but so because when while if then that which where who whose until unless although though since as than nor yet "
const LITTLE := " it them him her us me you this that these those there here something anything everything nothing itself themselves each other one ones what how "
## Not something one could do: owning, meaning, being told, arriving, and all that only happens in the head.
const PALE := " be have include involve make mean refer describe consist contain follow accord provide require allow mark sell buy purchase own manufacture produce develop consider call name define compare cost identify find get take give see look know seem become create design surround regard concern remain avoid prevent protect reduce increase improve indicate represent determine distinguish classify introduce depend belong associate relate occur happen start begin end stop try want need keep support replace repair damage destroy offer serve work do go come say tell think feel exist base use live die arrive leave stay return visit attend gather meet join wait hope wish believe remember forget learn understand realize realise decide choose prefer like love hate enjoy ask answer reply report claim explain show suggest agree note add continue expect plan manage tend appear refer pay spend earn win lose receive accept hear notice discover receive settle move bring send let help cause affect reach pass turn put set hold stand sit lie rest sleep eat drink wear speak talk write read open close grow change fall rise break kill hurt attack shoot steal study teach watch listen pick place lay cover fill fit fix hang cut pull push drop lift carry drag grab press touch clean wash cook check click order sign log contact email subscribe share post apply miss lead reveal argue travel own arrange organize organise prepare train practice practise celebrate participate compete perform consume prove face bear suffer fail raise rate cite cross vary range differ measure last form act gain lack resemble match date evolve emerge spread dominate form cease advise approve vote elect appoint fund finance invest sponsor recommend insist complain worry care wonder guess mind matter owe deserve intend attempt attract inspire regard treat test explore experience benefit focus aim deal handle deliver supply store save charge print publish release record estimate announce declare invite host establish found invent adapt adopt convert transform sell trade export import employ hire retire marry born bury hail "
## Those are bits of something bigger. "Hold the string" is how one flies a kite.
const BITS := " hold put take turn pull push drop lift carry drag grab press touch open close place lay cover fill cut stand sit kneel lie wait start stop let keep pick set hang bring move lean bend tie wrap cross reach clean wash lead step stretch squeeze tap shake pour add use check count breathe look find choose measure mark repeat make give get tuck point aim flick raise lower bump "
## "They love racing snails": what matters comes after those.
const OPENS := " love like enjoy start begin try learn practise practice prefer keep go come stop spend continue hate spend spent finish "
## "They let us pull the ropes", "she taught me to walk on a wire".
const LETS := " let help teach show make allow invite "
## "Searching for coins" is about the coins.
const FOR := " search look hunt dig fish dive seek "
const FEELS := "(?i)\\b(?:fun|joy\\w*|happ(?:y|iness)|best (?:part|thing|feeling)|feels?|felt|calm\\w*|quiet|peace\\w*|relax\\w*|thrill\\w*|excit\\w+|beautiful|magic\\w*|laugh\\w*|giggl\\w*|smil\\w*|proud|pride|free(?:dom)?|love[ds]?|wonderful|satisf\\w+|addict\\w+|scar(?:y|ed)|afraid|brave|flying|floating|weightless|alive|never forget|didn't want|couldn't stop|worth it|favou?rite|surprising\\w*|dizzy|adrenaline|soothing|cozy|cosy|delight\\w*|amazing|glorious)\\b"
const NOT_SO := "(?i)\\b(?:nobody|no longer|not allowed|forbidden|banned|illegal|prohibited|used to be|extinct|never|refus\\w+|cannot|can't|couldn't|wouldn't|too old to)\\b"
const EVENTS := "race|races|festival|contest|competition|championship|tournament|parade|battle|fight|ride|rides|hunt|swim|hike|dance|marathon|fair|picnic|parties|party|match|show|concert|carnival|derby|regatta|relay|walk|climb|dive|game|toss|throw|throwing"
## "I dug", "we flew": how it's said when it's over.
const WAS := {"went": "go", "came": "come", "flew": "fly", "flown": "fly", "threw": "throw", "thrown": "throw", "swam": "swim", "swum": "swim", "rode": "ride", "ridden": "ride", "ran": "run", "built": "build", "made": "make", "took": "take", "taken": "take", "gave": "give", "given": "give", "got": "get",
	"sat": "sit", "stood": "stand", "held": "hold", "kept": "keep", "left": "leave", "told": "tell", "said": "say", "saw": "see", "seen": "see", "knew": "know", "known": "know", "thought": "think", "found": "find", "felt": "feel", "began": "begin", "begun": "begin", "drove": "drive", "driven": "drive",
	"drew": "draw", "drawn": "draw", "sang": "sing", "sung": "sing", "rang": "ring", "slid": "slide", "spun": "spin", "swung": "swing", "stuck": "stick", "struck": "strike", "shot": "shoot", "fought": "fight", "caught": "catch", "taught": "teach", "bought": "buy", "brought": "bring", "sought": "seek",
	"dug": "dig", "wore": "wear", "worn": "wear", "tore": "tear", "torn": "tear", "won": "win", "lost": "lose", "met": "meet", "led": "lead", "fed": "feed", "slept": "sleep", "swept": "sweep", "wept": "weep", "crept": "creep", "leapt": "leap", "knelt": "kneel", "dealt": "deal", "spent": "spend", "sent": "send",
	"bent": "bend", "lent": "lend", "paid": "pay", "laid": "lay", "lay": "lie", "fell": "fall", "fallen": "fall", "ate": "eat", "eaten": "eat", "drank": "drink", "drunk": "drink", "broke": "break", "broken": "break", "spoke": "speak", "chose": "choose", "chosen": "choose", "froze": "freeze", "frozen": "freeze",
	"wrote": "write", "written": "write", "hid": "hide", "hidden": "hide", "bit": "bite", "wove": "weave", "woven": "weave", "shook": "shake", "shaken": "shake", "blew": "blow", "blown": "blow", "grew": "grow", "grown": "grow", "wound": "wind", "ground": "grind", "hung": "hang", "sank": "sink", "sunk": "sink",
	"lit": "light", "split": "split", "put": "put", "cut": "cut", "let": "let", "set": "set", "hit": "hit", "shut": "shut", "read": "read", "beat": "beat", "beaten": "beat", "sold": "sell", "heard": "hear", "meant": "mean", "stole": "steal", "stolen": "steal", "became": "become", "woke": "wake", "strode": "stride", "slung": "sling", "clung": "cling", "sewn": "sew", "sprang": "spring", "had": "have", "did": "do", "was": "be", "were": "be", "is": "be", "are": "be"}

static var _sets := {}


## Is it one of those? all: words with blanks between them.
static func _in(all: String, word: String) -> bool:
	if word == "":
		return false
	if not _sets.has(all):
		var one := {}
		for w in all.split(" ", false):
			one[w] = true
		_sets[all] = one
	return _sets[all].has(word)


static func _match(pattern: String, text: String) -> RegExMatch:
	return Pastime._match(pattern).search(text)


# --- Words ---------------------------------------------------------------------------------------

## Words and commas, one by one, small letters. "Don't" is one word. What has a name of its own gets a ^ before it: nobody
## "nova scotias" anything.
static func words_of(sentence: String) -> PackedStringArray:
	var out := PackedStringArray()
	for hit in Pastime._match("[A-Za-z][A-Za-z'-]*|\\d[\\d,.]*|[,;:()]").search_all(sentence.replace("’", "'")):
		var word := hit.get_string()
		var low := word.to_lower()
		out.append("^" + low if word != low and not out.is_empty() and not out[-1] in [":", "("] and not low.get_slice("'", 0) == "i" else low)
	return out


static func is_somebody(word: String) -> bool:
	if _in(PEOPLE, word):
		return true
	if word.length() < 5 or _in(NOBODY, word) or not word.ends_with("s"):
		return word.length() > 5 and (word.ends_with("men") or word.ends_with("women") or word.ends_with("folk"))
	var one := word.trim_suffix("s")
	if Cards.can_make(one) or Kinds.is_a_thing(one) and Array(Kinds.of(one)).any(func(k: String) -> bool: return k in ["animal", "machine", "tool", "vehicle", "container", "furniture", "food", "clothes", "building", "plant"]):
		return false
	return Pastime._match("(?:[a-z]{2,}(?:er|or|ist|ian|eer)|[a-z]{2,}(?:cip|test|habit)ant)s$").search(word) != null


## "A falconer flies a falcon", "the miller had to climb out", "mudlarks search the shore": nobody it ever heard of, but
## somebody it must be.
static func _is_one_who(w: PackedStringArray, i: int) -> bool:
	if i + 2 >= w.size() or w[i].length() < 5 or _in(NOBODY, w[i] + "s") or _in(NOBODY, w[i]):
		return false
	if i > 0 and w[i - 1] in ["a", "an", "the", "every", "each", "one"] and Pastime._match("[a-z]{2,}(?:er|or|ist|ian|eer|man)$").search(w[i]) and not Cards.can_make(w[i]):
		var k := i + 1
		while k < w.size() - 1 and _in(HOWLY, w[k]):
			k += 1
		if k + 1 >= w.size():
			return false
		if w[k] in ["had", "has"] and w[k + 1] == "to":
			return true
		return _form_of(w[k]) in ["s", "ed"] and _can_be_verb(w[k]) and (_in(DET, w[k + 1]) or _in(PATHS, w[k + 1]) or _in(PARTS, w[k + 1])) and (not Kinds.is_a_thing(w[i]) or Array(Kinds.of(w[i])).any(func(s: String) -> bool: return is_somebody(s + "s")))
	return w[i].ends_with("s") and not Kinds.is_a_thing(w[i]) and not Spelling.is_a_word(w[i]) and not Spelling.is_a_word(w[i].trim_suffix("s")) and Cards.named(w[i]) == "" and _can_be_verb(w[i + 1]) and _form_of(w[i + 1]) == "" and _in(DET, w[i + 2])


## "Paddled", "paddles" and "paddling" are all "paddle". Returns "" if it can't be a verb.
static func plain_verb(word: String, taken_as := "") -> String:
	if WAS.has(word):
		return WAS[word]
	if not Pastime._match("^[a-z]{2,14}$").search(word):
		return ""
	var stem := ""
	if word.ends_with("ying") and word.length() > 5 or word.ends_with("ing") and word.length() > 5:
		stem = word.trim_suffix("ing")
	elif word.ends_with("ied") and word.length() > 4:
		return word.trim_suffix("ied") + "y"
	elif word.ends_with("ed") and word.length() > 4:
		stem = word.trim_suffix("ed")
	elif taken_as == "s" and word.ends_with("ies"):
		return word.trim_suffix("ies") + "y"
	elif taken_as == "s" and Pastime._match("(?:sh|ch|ss|x|zz|o)es$").search(word):
		return word.trim_suffix("es")
	elif taken_as == "s" and word.ends_with("s") and not word.ends_with("ss"):
		return word.trim_suffix("s")
	else:
		return word
	if not Pastime._match("[aeiouy]").search(stem):
		return ""
	return _whole(stem)


## "Paddl" was "paddle", "skipp" was "skip", "kneel" is whole already.
static func _whole(stem: String) -> String:
	if stem.length() < 2:
		return stem
	var end := stem.right(1)
	if stem.length() > 3 and end == stem[-2] and end in "bdgkmnprtz":
		return stem.left(-1)
	if stem.length() > 3 and stem.right(2) == "ll" and stem.length() > 5:
		return stem.left(-1)
	for tail: String in ["at", "iz", "dg", "ng", "rs", "ns", "uc", "ic", "nc", "rc", "ac", "bl", "dl", "tl", "pl", "gl", "kl", "fl", "zl", "cl", "sl", "rv", "lv", "iv", "av", "ov", "ev", "us", "as", "os", "is", "ur", "ut", "ud", "id", "ad", "od", "in", "ap", "ip", "op", "ak", "ok", "ik", "uk", "am", "im", "om", "um", "ar", "ir", "or", "ag", "og", "ab", "ib", "ob", "ub", "ul", "al", "il", "yp", "yl", "az", "oz", "uz", "az", "ast", "rg", "eas", "oos"]:
		if stem.ends_with(tail):
			var both := stem + "e"
			if Spelling.is_a_word(both) and (not Spelling.is_a_word(stem) or Spelling.is_common(both) or not Spelling.is_common(stem)):
				return both
			break
	if not Spelling.is_a_word(stem) and Spelling.is_a_word(stem + "e"):
		return stem + "e"
	return stem


## "Paddle" and "canoe" are "paddling a canoe".
static func gerund(verb: String) -> String:
	if verb.ends_with("ing") and verb.length() > 5:
		return verb
	return verb + "ing" if verb.ends_with("ing") else Wants.gerund(verb)


# --- Sentences -----------------------------------------------------------------------------------

## Things somebody does in a sentence, in the order they stand there:
## [{"who", "verb", "part", "what", "prep", "place", "at": first word, "open": "love" or so}]
static func deeds_in(sentence: String) -> Array:
	var w := words_of(sentence)
	var out := []
	var i := 0
	while i < w.size():
		var who := ""
		if _in(PERSON, w[i]) and not (w[i] == "one" or w[i] == "who" and (i == 0 or not is_somebody(w[i - 1]))):
			who = w[i]
		elif (is_somebody(w[i]) or _is_one_who(w, i)) and not (i + 1 < w.size() and (w[i + 1] == "'s" or w[i + 1] == "of" and not (i + 2 < w.size() and (_in(DET, w[i + 2]) or w[i + 2].is_valid_int())))):
			who = w[i]
		if who == "":
			i += 1
			continue
		var from := i
		i += 1
		if i < w.size() and w[i] == "and" and i + 1 < w.size() and (_in(PERSON, w[i + 1]) or is_somebody(w[i + 1]) or i + 2 < w.size() and _in(DET, w[i + 1]) and is_somebody(w[i + 2])): # "my brother and I", "he and his friends"
			continue
		# "Thousands of people from all over the country, young and old, race ..."
		if not _in(PERSON, who):
			i = _after_who(w, i)
		var there := _verb_at(w, i, who)
		if there < 0:
			i = from + 1
			continue
		i = _deeds_from(w, there, who, out)
	for d: Dictionary in _without_who(w):
		if not out.any(func(o: Dictionary) -> bool: return absi(o.at - d.at) < 2):
			out.append(d)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	return out


## Past what is only said about them.
static func _after_who(w: PackedStringArray, i: int) -> int:
	if i < w.size() and w[i] in ["from", "in", "with", "of", "on", "at", "across", "around"]:
		var to := mini(i + 8, w.size())
		for k in range(i + 1, to):
			if w[k] == ",":
				return k + 1
			if _in(AUX, w[k]) or _in(HOWLY, w[k]) and w[k] != "both":
				return k
			if k > i + 1 and k + 1 < w.size() and _can_be_verb(w[k]) and (_in(DET, w[k + 1]) or _in(PATHS, w[k + 1]) or _in(PARTS, w[k + 1]) or _form_of(w[k]) == "ed"):
				return k
		return i
	if i + 1 < w.size() and w[i] == "," and w[i + 1] != "who":
		for k in range(i + 1, mini(i + 7, w.size())):
			if w[k] == ",":
				return k + 1
	if i < w.size() and w[i] == "who" or i + 1 < w.size() and w[i + 1] == "who":
		return i + (1 if w[i] == "who" else 2)
	return i


## Where the word is that says what they do, or -1.
static func _verb_at(w: PackedStringArray, i: int, who: String) -> int:
	var was := false             # "was invited", "are born": that is done to them
	var steps := 0
	while i < w.size() and steps < 6:
		if _in(AUX, w[i]) or _in(HOWLY, w[i]) or (w[i].ends_with("ly") and w[i].length() > 4):
			was = _in(BE, w[i]) or was and not w[i].ends_with("ing")
			i += 1
			steps += 1
			continue
		break
	if i >= w.size() or not _can_be_verb(w[i]) or _in(NOBODY, w[i]) or w[i] in ["hands", "feet", "knees", "eyes", "fingers", "arms", "legs"]:
		return -1
	if was and not w[i].ends_with("ing"):
		return -1
	if who in ["he", "she"] and steps == 0 and not (w[i].ends_with("s") or w[i].ends_with("ed") or WAS.has(w[i])):
		return -1
	return i


static func _can_be_verb(word: String) -> bool:
	return word.length() > 1 and not word in ["happy", "calm", "sad", "glad", "proud", "tired", "alive", "better", "good", "well", "sick", "warm", "cold", "quiet", "angry", "afraid", "awake"] and not _in(DET, word) and not _in(PREP, word) and not _in(LINK, word) and not _in(LITTLE, word) and not _in(PERSON, word) and not _in(PEOPLE, word) and Pastime._match("^[a-z]{2,14}$").search(word) != null and Pastime._match(NAMING).search(word) == null


## What they do, and what else they do in the same breath: "dragged the canoe out and paddled across".
static func _deeds_from(w: PackedStringArray, i: int, who: String, out: Array) -> int:
	var form := _form_of(w[i])
	while i < w.size():
		var verb := plain_verb(w[i], "s" if _form_of(w[i]) == "s" else "")
		var d := {"who": who, "verb": verb, "part": "", "what": "", "prep": "", "place": "", "at": i, "open": ""}
		i += 1
		# "They love to race snails", "we went sledding".
		if _in(OPENS, verb) and i < w.size():
			var k := i
			while k < w.size() and (_in(HOWLY, w[k]) or w[k] == "to" or verb == "spend" and k < i + 5 and not w[k].ends_with("ing") or w[k] in ["out", "doing", "all", "day"]):
				k += 1
			if k < w.size() and _can_be_verb(w[k]) and (w[k].ends_with("ing") and w[k].length() > 5 or k > i and w[k - 1] == "to"):
				var inner := plain_verb(w[k])
				if inner != "" and not (w[k].ends_with("ing") and Cards.named(w[k]) != ""):
					d.open = verb
					d.verb = inner
					d.at = k
					i = k + 1
		# "They let us pull the ropes."
		if _in(LETS, verb) and i + 1 < w.size() and (w[i] in ["us", "me", "you", "them", "him", "her"] or _in(PEOPLE, w[i])):
			var k := i + 1
			while k < w.size() and w[k] in ["to", "how"]:
				k += 1
			if k < w.size() and _can_be_verb(w[k]) and _form_of(w[k]) == "":
				d.who = w[i]
				d.verb = w[k]
				d.at = k
				d.open = "let"
				i = k + 1
		i = _rest_of(w, i, d)
		if d.verb.length() > 1:
			out.append(d)
		# On with "and", "then" or a comma?
		var k := i
		while k < w.size() and (w[k] in [",", "and", "then", "or", "until"] or _in(HOWLY, w[k])):
			k += 1
		if k == i or k >= w.size() or not _can_be_verb(w[k]) or not _goes_on(w, k, form):
			break
		i = k
	return i


static func _form_of(word: String) -> String:
	if word.ends_with("ing") and word.length() > 5:
		return "ing"
	if WAS.has(word) or word.ends_with("ed") and word.length() > 4:
		return "ed"
	return "s" if word.ends_with("s") and not word.ends_with("ss") else ""


## Is the word after "and" another thing they do, or only another thing?
static func _goes_on(w: PackedStringArray, k: int, form: String) -> bool:
	var f := _form_of(w[k])
	var next := w[k + 1] if k + 1 < w.size() else ""
	if f != form and not (form == "" and f == ""):
		return false
	if f == "ed" or f == "ing":
		return true
	return _in(DET, next) or _in(LITTLE, next) or _in(PATHS, next) or k + 2 < w.size() and _in(PATHS, w[k + 2]) and _can_be_verb(next) and Spelling.is_a_word(w[k])


## What it's done to, and where. Returns how far it read.
static func _rest_of(w: PackedStringArray, i: int, d: Dictionary) -> int:
	if i < w.size() and _in(PARTS, w[i]) and not (_in(PATHS, w[i]) and i + 1 < w.size() and w[i + 1] in ["it", "them"]) and (i + 1 >= w.size() or not _is_name_word(w, i + 1) or w[i] in ["up", "out", "off", "away", "back"] or w[i].ends_with("ward") or w[i].ends_with("wards")):
		d.part = w[i]
		i += 1
	var got := _thing_at(w, i)
	if got[0] != "":
		d.what = got[0]
		d.det = _which(w, i, got)
		i = got[1]
	elif i < w.size() and _in(LITTLE, w[i]):
		d.what = w[i]
		i += 1
	if i < w.size() and d.part == "" and _in(PARTS, w[i]) and not (_in(PATHS, w[i]) and i + 1 < w.size() and w[i + 1] in ["it", "them"]) and (i + 1 >= w.size() or not _is_name_word(w, i + 1)):
		d.part = w[i]
		i += 1
	while i < w.size() and (_in(HOWLY, w[i]) or w[i].ends_with("ly") and w[i].length() > 4 or w[i] in ["high", "low", "deep", "far", "fast"]):
		i += 1
	if i < w.size() and (_in(PATHS, w[i]) or w[i] in ["with", "to"]):
		var prep := w[i]
		if i + 1 < w.size() and w[i + 1] in ["to", "of", "from"]: # "out to", "off of"
			i += 1
		if i + 1 < w.size() and w[i] == "from" and _in(PATHS, w[i + 1]): # "out from under the porch"
			i += 1
			prep = w[i]
		if prep == "to" and not (i + 1 < w.size() and _in(DET, w[i + 1])): # "to make it spin" isn't a place
			return i
		var place := _thing_at(w, i + 1)
		var called := i + 1
		while called < w.size() and (w[called].begins_with("^") or called == i + 1 and w[called] == "the"):
			called += 1
		if place[0] == "" and called > i + 1 and w[called - 1].begins_with("^"): # "on Sundays", "through Gion"
			return called
		if place[0] == "" and i + 1 < w.size() and w[i + 1] in ["it", "them"]:
			place = [w[i + 1], i + 2]
		if place[0] != "":
			d.prep = prep
			d.place = place[0]
			d.place_det = _which(w, i + 1, place)
			i = place[1]
			if i < w.size() and w[i] == "of":
				var more := _thing_at(w, i + 1)
				if more[0] != "":
					i = more[1]
	if _in(FOR, d.verb) and i < w.size() and w[i] == "for":
		var sought := _thing_at(w, i + 1)
		if sought[0] != "":
			if d.prep == "" and d.what != "" and not _in(LITTLE, d.what):
				d.prep = "on"
				d.place = d.what
			d.what = sought[0]
			d["for"] = true
			i = sought[1]
	return i


## "The", "your", "a few" or nothing: what stood before the thing, as one tells it to somebody.
static func _which(w: PackedStringArray, i: int, got: Array) -> String:
	var before := " ".join(Array(w.slice(i, got[1])).filter(func(x: String) -> bool: return _in(DET, x) or x.is_valid_int()))
	if _match("\\b(?:your|my|our|his|her|their|its|one's)\\b", before):
		return "your"
	if before in ["a", "an"]:
		return "an" if got[0].left(1) in "aeiou" else "a"
	if before == "" or _match("\\b(?:few|some|several|both|two|three|four|five|six|seven|eight|nine|ten|many|every|each|another|\\d+)\\b", before):
		return before
	return "the"


static func _is_name_word(w: PackedStringArray, i: int) -> bool:
	return i < w.size() and (w[i].begins_with("^") or _in(DET, w[i]) or _can_be_verb(w[i]) and not _in(AUX, w[i]))


## "The old red canoe" is "canoe" with "old red" before it. Returns ["old red canoe", where it ends], or ["", i].
static func _thing_at(w: PackedStringArray, i: int) -> Array:
	var start := i
	if i < w.size() and w[i] in ["high", "low", "deep", "far", "fast"] and (i + 1 >= w.size() or _in(PREP, w[i + 1]) or _in(LINK, w[i + 1])): # "bounce high into the air"
		return ["", start]
	while i < w.size() and (_in(DET, w[i]) or w[i].is_valid_int()):
		i += 1
	var had := i > start
	var name := PackedStringArray()
	while i < w.size() and name.size() < 4:
		var one := w[i]
		if not Pastime._match("^[a-z][a-z-]*[a-z]$").search(one) or _in(DET, one) or _in(PREP, one) or _in(LINK, one) or _in(LITTLE, one) or _in(PERSON, one) or _in(AUX, one) or _in(HOWLY, one):
			break
		if not name.is_empty() and (one.ends_with("ly") and one.length() > 4 or WAS.has(one) and not one in ["ground", "wound", "cut", "set", "beat", "read", "lay", "saw", "felt"]):
			break
		if not name.is_empty() and one in ["makes", "takes", "gives", "feels", "needs", "requires", "lets", "helps", "keeps", "brings", "means", "costs", "lasts", "begins", "starts", "smells", "looks", "sounds"]: # "flying a kite makes people happy"
			break
		if name.is_empty() and not had and one.ends_with("ing") and one.length() > 5 and i + 1 < w.size() and _in(DET, w[i + 1]):
			break
		name.append(one)
		i += 1
		# "Small, weatherproof boxes" is one thing.
		if i + 1 < w.size() and name.size() < 3 and w[i] == "," and not Kinds.is_a_thing(one) and _can_be_verb(w[i + 1]) and _form_of(w[i + 1]) != "ed" and (Kinds.is_a_thing(w[i + 1]) or i + 2 < w.size() and Kinds.is_a_thing(w[i + 2])):
			name.clear()
			i += 1
	if name.is_empty():
		return ["", start]
	return [" ".join(name), i]


## Nobody is named, but it's about doing something: "Hold the string", "Kite flying is", "is used for riding", "Racing snails takes".
static func _without_who(w: PackedStringArray) -> Array:
	var out := []
	if w.is_empty():
		return out
	var i := 0
	while i < w.size() and (_in(HOWLY, w[i]) or w[i] in [",", "next", "after", "that"] and i > 0 or w[i] in ["next"]):
		i += 1
	if i + 1 < w.size() and _can_be_verb(w[i]) and _form_of(w[i]) == "" and not _in(AUX, w[i]) and (_in(DET, w[i + 1]) or w[i + 1] in ["it", "them", "yourself"] or _in(PATHS, w[i + 1]) and Spelling.is_a_word(w[i]) and not Kinds.is_a_thing(w[i])) and not (i + 2 < w.size() and _in(BE, w[i + 2])):
		_deeds_from(w, i, "", out) # that's how one is told to do it
	for k in w.size():
		if not w[k].ends_with("ing") or w[k].length() < 6 or not _can_be_verb(w[k]) or _not_done(w[k]):
			continue
		var before := w[k - 1] if k > 0 else ""
		var after := w[k + 1] if k + 1 < w.size() else ""
		var told := k > 1 and before in ["for", "of", "by", "in"] and w[k - 2] in ["used", "art", "sport", "hobby", "game", "practice", "practise", "activity", "tradition", "pastime", "fun", "way", "joy", "time", "craft"]
		var starts := k == 0 and (_in(DET, after) or _in(PATHS, after) or _in(BE, after) or after in ["takes", "requires", "needs", "feels", "can", "began", "became"] or k + 2 < w.size() and (_in(BE, w[k + 2]) or w[k + 2] in ["takes", "requires", "needs", "feels", "can", "began", "became"]))
		var is_what := k > 0 and k < 4 and (_in(BE, after) or after in ["takes", "requires", "needs", "feels", "began", "became"]) and _can_be_verb(before) and not _in(PREP, before)
		if is_what: # "Kite flying is", "wheelbarrow racing began"
			out.append({"who": "", "verb": plain_verb(w[k]), "part": "", "what": " ".join(Array(w.slice(0, k)).filter(func(x: String) -> bool: return not _in(DET, x))), "prep": "", "place": "", "at": k, "open": "called"})
		elif told or starts:
			var d := {"who": "", "verb": plain_verb(w[k]), "part": "", "what": "", "prep": "", "place": "", "at": k, "open": "about"}
			_rest_of(w, k + 1, d)
			out.append(d)
	return out.filter(func(d: Dictionary) -> bool: return d.verb != "")


## "Ceiling", "string" and "during" look like it.
static func _not_done(word: String) -> bool:
	return word in ["during", "ceiling", "string", "nothing", "something", "anything", "everything", "morning", "evening", "spring", "being", "having", "according", "including", "following", "regarding", "building", "clothing", "wedding", "pudding", "sterling", "darling", "sibling", "offspring", "lightning", "interesting", "amazing", "charming", "stunning", "outstanding", "surprising", "exciting", "boring", "relaxing"]


# --- What it says ----------------------------------------------------------------------------------

## What somebody does here, the most telling first. title: what the page is called.
static func of(title: String, text: String) -> Array:
	var name := RegEx.create_from_string("(?i)(?::? (?:a |the )?(?:beginner'?s? |complete |quick |simple |step by step )*guide.*| for (?:beginners?|kids|dummies|everyone|everybody|starters)| explained| 101)$").sub(Gate.plain(title).to_lower(), "")
	if text.to_lower().begins_with(title.to_lower()) and title.length() > 3 and text.substr(title.length(), 1) in [".", ":", "\n", "|"]: # the headline, once more
		text = text.substr(title.length()).lstrip(". :-\n")
	var found := {}              # doing -> what it knows about it
	var last := ""               # whatever comes next is still about that
	var steps := []              # [step, sentence number, who]
	var number := 0
	var about := _called(name, text)
	if not about.is_empty():
		_put(found, about[0], about[1], Gate.plain(about[2]), 1, 0.62)
		last = about[0]
	var it := ""                 # what "it" and "them" are, right now
	var them := ""
	var had := ""                # what they had in their hands last
	if Pastime._match("^[a-z][a-z -]{2,24}$").search(name) and (Kinds.is_a_thing(name) or Cards.named(name) != ""):
		it = name
		them = Cards.plural(name)
	for s in Life.sentences(text):
		number += 1
		if s.length() < 12 or s.length() > LONGEST or not Gate.kind_words(s) or Gate.is_notice(s):
			continue
		var clean := Gate.plain(s)
		var not_so := _match(NOT_SO, clean) != null
		var held := _event_in(clean)
		var all := deeds_in(clean)
		if held != "":
			_put(found, held, {"who": "people", "open": "event", "prep": "", "place": "", "what": ""}, clean, number, 0.62)
			last = held
		for d: Dictionary in all:
			if d.what != "" and not _in(LITTLE, d.what):
				had = thing_for({"what": d.what}, "")
			for key: String in ["what", "place"]:
				if d[key] == "it" and it != "":
					d[key] = it
				elif d[key] == "them" and them != "":
					d[key] = them
				elif d[key] != "" and not _in(LITTLE, d[key]):
					if key == "place" and d.what != "":
						continue
					if d[key].ends_with("s"):
						them = _short(d[key])
					else:
						it = _short(d[key])
			if d.what == "" and d.place == "" and d.part in ["in", "on"] and had != "": # they hollow out pumpkins, climb in and race
				d.prep = {"in": "into", "on": "onto"}[d.part]
				d.place = had
				d.part = ""
			var doing := in_words(d)
			if doing == "":
				if _in(BITS, d.verb) or d.who == "":
					_step(steps, d, number)
				continue
			if _in(PALE, d.verb) and d.open != "called" and not (d.verb == "make" and d.what != "" and Kinds.is_a_thing(d.what.get_slice(" ", d.what.get_slice_count(" ") - 1))):
				_step(steps, d, number)
				continue
			if not_so and d.who != "":
				continue
			var much := 0.34 + 0.2 * float(d.open != "" and not d.open in ["keep", "stop", "finish", "continue", "hate", "go", "come"]) + 0.12 * float(d.what != "" and not _in(LITTLE, d.what)) + 0.06 * float(d.place != "")
			much += 0.12 * float(d.who != "" and not d.who in ["i", "you", "he", "she"]) - 0.1 * float(d.who in ["he", "she"])
			if d.open == "" and gerund(d.verb) in Wants.CAN:
				much -= 0.14
			if not doing.contains(" ") and d.open == "" and not Kinds.is_a_thing(doing): # "laughing", "knocking": nobody goes there to do that
				much -= 0.22
			if d.who == "" and d.open == "": # it's telling somebody how
				_step(steps, d, number)
				much -= 0.12
			if _in(BITS, d.verb):
				_step(steps, d, number)
				much -= 0.2
			_put(found, doing, d, clean, number, much)
			if found.has(doing) and found[doing].on == "" and d.part != "" and had != "": # they dragged the canoe out, and paddled across
				found[doing].on = had
			if found.has(doing) and (last == "" or found[doing].sure >= found[last].sure):
				last = doing
		var near := _things_in(clean)
		it = near[0] if near[0] != "" and all.is_empty() else it
		if Kinds.is_a_thing(name) and clean.to_lower().trim_prefix("a ").trim_prefix("an ").trim_prefix("the ").begins_with(name + " "): # "A trampoline is a strong cloth": the next "it" is the trampoline
			it = name
		them = near[1] if near[1] != "" and all.is_empty() else them
		if last != "" and found.has(last): # the next sentences still tell about it
			var f: Dictionary = found[last]
			if f.why == "" and _match(FEELS, clean) and number - f.at <= 3:
				f.why = Gate.cut(_why_in(clean), 110)
			if number - f.at <= 3 and f.told.size() < Wants.HOW and not f.told.has(Wants._told(clean)) and number > f.at and not all.is_empty():
				f.told.append(Wants._told(clean))
	if found.is_empty():
		return []
	for doing: String in found:
		var f: Dictionary = found[doing]
		var stem := Reading.plain_verb(doing.get_slice(" ", 0))
		if name.contains(doing) or stem.length() > 2 and name.contains(stem.left(maxi(stem.length() - 1, 3))):
			f.sure += 0.25
		f.sure += 0.08 * mini(f.times - 1, 3) + 0.05 * float(f.why != "") + (0.08 if f.on != "" and (Cards.named(f.on) != "" or Kinds.is_a_thing(f.on)) else 0.0)
		for st: Array in steps:
			if f.how.size() < STEPS and st[1] >= f.at - 1 and st[1] <= f.at + 5 and not f.how.has(st[0]) and st[0] != doing and not (st[0].get_slice(" ", 0) == stem and f.on != "" and st[0].contains(f.on)):
				f.how.append(st[0])
		f.sure = snappedf(clampf(f.sure, 0.0, 1.0), 0.01)
	var out := found.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.sure > b.sure or a.sure == b.sure and a.at < b.at)
	return _not_twice(out).slice(0, MOST)


## The last thing in it that there is one of, and the last there are more of: what "it" and "them" will be.
static func _things_in(clean: String) -> Array:
	var out := ["", ""]
	for word in words_of(clean):
		if word.length() > 2 and Kinds.is_a_thing(word):
			out[int(word.ends_with("s") and not word.ends_with("ss"))] = word
	return out


## The page may be called after what one does: "How to skip a stone", "Letterboxing is a hobby", "Limbo is a dance contest".
## Returns [doing, how it was taken apart, the sentence], or [].
static func _called(name: String, text: String) -> Array:
	var how := _match("^how (?:to|do you|we|i) ([a-z].{4,60})$", name)
	if how:
		var w := words_of(how.get_string(1))
		var out := []
		if w.size() > 1 and _can_be_verb(w[0]):
			_deeds_from(w, 0, "", out)
		if not out.is_empty():
			var doing := in_words(out[0])
			if doing != "" and out[0].verb != "get":
				return [doing, out[0].merged({"open": "called"}, true), Gate.first_sentence(text)]
		return []
	var first := Gate.first_sentence(Gate.opening(name, text)).left(300)
	if name.length() > 2 and Abilities.sayable(name) == name and name.length() <= 30 and first.to_lower().contains(name.left(5)) and not name in Wants.CAN and not name.get_slice(" ", name.get_slice_count(" ") - 1) in Wants.CAN and not Pastime.known.has(name) and Gate.kind_words(name):
		var doing_it := name.ends_with("ing") and _match("(?i)\\b(?:is|are|was)\\b", first) and not _not_done(name)
		if doing_it or _match(Wants.IS_ONE, first) or name.ends_with("ry") and _match("(?i)\\bis the [a-z]+ing of\\b", first) or _match("(?i)\\b(?:is|are|was) (?:an?|the|any of) (?:[\\w-]+,? (?:and |or )?){0,5}?(?:game|sport|dance|contest|race|hobby|pastime|tradition|festival|celebration|ritual|martial art)s?\\b", first) and not _match(Wants.NOT_PLAYED, first):
			return [name, {"who": "people", "open": "called", "prep": "", "place": "", "what": ""}, first]
	return []


static func _put(found: Dictionary, doing: String, d: Dictionary, clean: String, number: int, much: float) -> void:
	if not found.has(doing):
		found[doing] = {"doing": doing, "on": thing_for(d, doing), "who": d.who, "how": [], "where": ("%s %s" % [d.prep, d.place]).strip_edges() if d.place != "" and d.prep != "with" else "", "why": "",
				"says": Wants._told(clean), "told": [Wants._told(clean)], "sure": much, "times": 0, "at": number}
		if _match(FEELS, clean):
			found[doing].why = Gate.cut(_why_in(clean), 110)
	var f: Dictionary = found[doing]
	f.times += 1
	f.sure = maxf(f.sure, much)
	if f.where == "" and d.place != "" and d.prep != "with":
		f.where = "%s %s" % [d.prep, d.place]


static func _step(steps: Array, d: Dictionary, number: int) -> void:
	var said := _as_told(d)
	if said != "" and steps.size() < 24:
		steps.append([said, number, d.who])


## "Kneel in the canoe", as one tells it to somebody.
static func _as_told(d: Dictionary) -> String:
	if d.verb in ["be", "have", "do", "say", "tell", "think", "know", "want", "need", "like", "love", "seem", "become", "mean", "find", "see", "get", "live", "die"] or d.verb.length() < 2:
		return ""
	if _in(PALE, d.verb) and not _in(BITS, d.verb) or d.what in ["her", "him", "me", "us", "you"] or d.what == "" and d.part == "" and d.place == "" and _in(PALE, d.verb):
		return ""
	var out: String = d.verb
	if d.what != "":
		out += " " + (d.what if _in(LITTLE, d.what) else _the(d.what, d.get("det", "the")))
	if d.part != "":
		out += " " + d.part
	if d.place != "":
		out += " %s %s" % [d.prep, _the(d.place, d.get("place_det", "the"))]
	return Gate.cut(out, 60)


static func _the(name: String, which := "the") -> String:
	return name if name.contains(" and ") or which == "" else which + " " + name


## The two that say the same: "racing" and "racing snails". The one that says more stays.
static func _not_twice(all: Array) -> Array:
	var out := []
	for f: Dictionary in all:
		var same := out.filter(func(o: Dictionary) -> bool: return o.doing.get_slice(" ", 0) == f.doing.get_slice(" ", 0) and (o.on == f.on or o.on == "" or f.on == "") or o.doing.contains(f.doing) or f.doing.contains(o.doing))
		if same.is_empty():
			out.append(f)
			continue
		var o: Dictionary = same[0]
		if f.on != "" and o.on == "" and f.sure > o.sure - 0.25:
			o.doing = f.doing
			o.on = f.on
		for key: String in ["where", "why"]:
			if o[key] == "":
				o[key] = f[key]
		for s: String in f.how:
			if o.how.size() < STEPS and not o.how.has(s):
				o.how.append(s)
	return out


## "A cardboard boat race", "the cheese rolling festival": something people come together for.
static func _event_in(clean: String) -> String:
	var hit := _match("(?i)\\b(?:held|holds?|host(?:s|ed)?|enter(?:s|ed)?|take part in|took part in|taking part in|compet(?:e|es|ed|ing) in|annual|yearly|join(?:s|ed)?|started|won) (?:an?|the|our|their|its|in|every|first|annual|yearly|\\d+\\w* )*\\s*((?:[a-z-]+ ){1,2}(?:%s))\\b" % EVENTS, clean.to_lower())
	if hit == null:
		return ""
	var name := hit.get_string(1).strip_edges()
	for w in name.split(" ", false):
		if _in(PREP, w) or _in(LINK, w) or _in(AUX, w) or _in(DET, w) or w in ["annual", "yearly", "first", "last", "big", "great", "local", "world", "final", "summer", "winter"]:
			return ""
	return name if Abilities.sayable(name) == name and name.length() <= Abilities.DOING_WORDS else ""


## What is good about it, without the rest of the sentence.
static func _why_in(clean: String) -> String:
	for part in Array(clean.replace(", and ", ", ").replace("; ", ", ").split(", ", false)):
		if _match(FEELS, part) and part.length() > 14:
			return part.strip_edges()
	return clean


## "Paddling a canoe", "sledding down the hill". "" if one couldn't say it, or if it says nothing.
static func in_words(d: Dictionary) -> String:
	var ing := gerund(d.verb)
	if ing.length() < 5 or not Gate.kind_words(ing) or _not_done(ing) or not Spelling.is_a_word(d.verb) and not Spelling.is_a_word(ing):
		return ""
	if d.open == "called":
		var called := ("%s %s" % [d.what, ing]).strip_edges()
		return called if Abilities.sayable(called) == called and called.length() <= Abilities.DOING_WORDS and Gate.kind_words(called) else ""
	var out := ing
	if d.part != "" and d.what == "":
		out += " " + d.part
	if d.what != "" and not _in(LITTLE, d.what):
		out += (" for " if d.get("for", false) else " ") + _with_a(_short(d.what))
	elif d.what == "" and d.place != "" and _in(PATHS, d.prep) and not _in(LITTLE, d.place):
		out += " %s %s" % [d.prep, _with_a(_short(d.place))]
	if out == ing and _in(LITTLE, d.what):
		return ""
	return out if Abilities.sayable(out) == out and out.length() <= Abilities.DOING_WORDS and Gate.kind_words(out) else (ing if d.what == "" else "")


## Two words of a name are enough: "homemade raft".
static func _short(name: String) -> String:
	var all := name.split(" ", false)
	return " ".join(all.slice(-2)) if all.size() > 2 else name


static func _with_a(name: String) -> String:
	var last := name.get_slice(" ", name.get_slice_count(" ") - 1)
	if last.ends_with("s") and not last.ends_with("ss") or last in ["water", "sand", "snow", "mud", "ice", "clay", "dough", "paper", "air", "music", "grass", "wood", "wind", "rain", "fire", "money", "tape", "cardboard", "bread", "dust", "wool", "smoke", "steam", "soap", "silk", "gold", "honey", "chalk", "yarn", "thread", "rope", "string", "ink", "salt", "flour", "sugar", "milk", "tea", "coffee", "light", "fog"] or last.ends_with("ing"):
		return name
	return Cards.a(name)


## What one needs for it: a kite, a canoe.
static func thing_for(d: Dictionary, doing: String) -> String:
	for part: String in [d.get("what", ""), d.get("place", "") if d.get("prep", "") != "to" else ""]:
		if part == "" or _in(LITTLE, part):
			continue
		var last: String = Bond.one(part.get_slice(" ", part.get_slice_count(" ") - 1))
		if last.length() > 2 and last.length() < 30 and Abilities.sayable(last) == last and Gate.kind_words(last) and (not last.ends_with("ing") or _not_done(last)) and not last.ends_with("ward"):
			return last
	return Wants._thing_for(doing, doing)
