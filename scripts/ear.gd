class_name Ear
extends RefCounted
## What people say to somebody who lives here, by example. data/sayings.txt holds a few hundred things one can say and what
## that is; a sentence is taken for the one it is most like. The words that matter count most: "who built you" is nearer to
## "who made you" than to "who built this". So nobody has to write down a pattern for everything, only another example.

const FILE := "res://data/sayings.txt"
const PLAIN := "res://data/plain.txt" # what they say to it
const SURE := 0.8               # it's that
const LIKELY := 0.56            # it's that, if nothing else fits
const FULL := {"i'm": "i am", "you're": "you are", "he's": "he is", "she's": "she is", "it's": "it is", "that's": "that is", "what's": "what is", "who's": "who is", "where's": "where is", "how's": "how is", "when's": "when is", "why's": "why is", "there's": "there is", "here's": "here is",
	"we're": "we are", "they're": "they are", "let's": "let us", "i'll": "i will", "you'll": "you will", "it'll": "it will", "we'll": "we will", "i've": "i have", "you've": "you have", "we've": "we have", "i'd": "i would", "you'd": "you would", "don't": "do not", "doesn't": "does not", "didn't": "did not",
	"can't": "can not", "cannot": "can not", "won't": "will not", "isn't": "is not", "aren't": "are not", "wasn't": "was not", "weren't": "were not", "couldn't": "could not", "wouldn't": "would not", "shouldn't": "should not", "haven't": "have not", "hasn't": "has not", "what're": "what are", "how're": "how are",
	"gonna": "going to", "wanna": "want to", "gotta": "have to", "gimme": "give me", "lemme": "let me", "okay": "ok", "alright": "ok", "yeah": "yes", "yep": "yes", "yup": "yes", "nope": "no", "nah": "no", "favourite": "favorite", "colour": "color", "everything's": "everything is", "ur": "your", "she'll": "she will", "he'll": "he will", "they'll": "they will", "that'll": "that will", "they've": "they have", "she'd": "she would", "he'd": "he would", "they'd": "they would", "how'd": "how did", "where'd": "where did", "what'd": "what did", "who'd": "who would", "y'all": "you", "yall": "you", "ain't": "is not", "kinda": "kind of", "sorta": "kind of", "dunno": "do not know", "cuz": "because", "bout": "about", "imma": "i am going to", "finna": "going to", "tryna": "trying to", "tho": "though", "u": "you", "r": "are", "ya": "you", "em": "them", "'em": "them", "outta": "out of", "lotta": "lot of", "coulda": "could have", "shoulda": "should have", "woulda": "would have"}
## Said without meaning much by it.
const SOFT := ["though", "ngl", "tbh", "rn", "fr", "lowkey", "highkey", "btw", "hey", "so", "well", "oh", "um", "uh", "please", "just", "really", "very", "like", "kind", "of", "a", "an", "the", "ok", "and", "but", "now", "actually", "maybe", "little", "bit", "lol", "haha", "then", "even", "ever", "too", "pretty", "some", "right", "there", "ah", "hm", "buddy", "friend", "dude", "bro", "man", "honestly", "literally", "still", "again", "ooh", "aw", "aww", "my", "dear", "sweetie", "today", "all", "any"]
const SAME := {"larger": "bigger", "huge": "big", "large": "big", "giant": "big", "tiny": "small", "building": "build", "made": "make", "making": "make", "built": "build", "create": "make", "created": "make", "creating": "make", "constructed": "build", "crafted": "make", "did": "do", "done": "do", "doing": "do", "does": "do",
	"was": "is", "were": "are", "am": "is", "went": "go", "going": "go", "goes": "go", "gone": "go", "got": "get", "has": "have", "had": "have", "having": "have", "said": "say", "saying": "say", "told": "tell", "telling": "tell", "slept": "sleep", "dreamed": "dream", "dreamt": "dream", "ate": "eat", "thought": "think", "felt": "feel",
	"angry": "mad", "upset": "mad", "pissed": "mad", "furious": "mad", "afraid": "scared", "frightened": "scared", "terrified": "scared", "glad": "happy", "unhappy": "sad", "favorites": "favorite", "best": "favorite", "lovely": "cute", "adorable": "cute", "gorgeous": "pretty", "beautiful": "pretty", "chat": "talk", "speak": "talk", "silent": "quiet",
	"location": "place", "spot": "place", "area": "place", "world": "place", "sculpture": "thing", "stuff": "thing", "things": "thing", "sculptures": "thing", "creations": "thing", "pals": "friend", "pal": "friend", "buddies": "friend", "friends": "friend", "mom": "parent", "mother": "parent", "dad": "parent", "father": "parent", "parents": "parent", "tale": "story", "tune": "song",
	"hilarious": "funny", "internet": "web", "online": "web", "pc": "computer", "screen": "computer", "monitor": "computer", "stroll": "walk", "wander": "walk", "leave": "go", "nap": "sleep", "asleep": "sleep", "sleepy": "tired", "exhausted": "tired", "hi": "hello", "hey": "hello", "thank": "thanks", "wonderful": "great", "fantastic": "great", "excellent": "great", "want": "want", "wish": "want", "would": "want", "cat's": "cat"}

static var _all: Array = []        # {"kind", "tone", "deed", "asked", "cat", "raccoon", "question"}
static var _rows: Array = []       # [its words, their weight in all, which saying, pairs of words]
static var _weight := {}           # word -> how much it says
static var _exact := {}            # a whole sentence -> which sayings
static var _turns := {}
static var _later: Array = []      # [a whole sentence, its words, which saying]: what only fits right after something
static var _having := {}           # word -> rows with it


static var _its := RegEx.create_from_string("(?:^|(?<=[.,!?] )|(?<=^so )|(?<=^but )|(?<=^and )|(?<=^because )|(?<=^i think )|(?<=^ok ))its\\b(?! (?:name|own|tail|eyes|ears|color|house|fur|head|paws|face)\\b)|\\bits(?= (?:a|an|the|for|gonna|going|not|so|too|just|really|very|my|your|me|you|all|always|never|been|ok|okay|fine)\\b)")
static var _letter := RegEx.create_from_string("[a-z0-9@#]")
static var _marks := RegEx.create_from_string("[^a-z0-9'@# ]+")


static func sayings() -> Array:
	Ahead.wait()
	if _all.is_empty():
		var one := {}
		for line in FileAccess.get_file_as_string(FILE).split("\n", false):
			line = line.strip_edges()
			if line.begins_with("# ") or line == "#" or line == "":
				continue
			if line.begins_with("["):
				var head := line.trim_prefix("[").split("]")
				var more := head[1].split(" ", false)
				one = {"kind": head[0], "tone": more[0] if more.size() > 0 and not more[0][0] in [">", "<", "!"] else "plain", "deed": "", "asked": [], "cat": "", "raccoon": "", "question": ""}
				for i in more.size():
					if more[i] == "!": # said just like that it's never about one of the things here
						one.firm = true
					if more[i].begins_with(">"):
						one.deed = more[i].trim_prefix(">").replace("_", " ")
					elif more[i].begins_with("<"): # only right after these: "<story,story more"
						one.after = " ".join(more.slice(i)).trim_prefix("<").trim_suffix(" !").split(",")
				_all.append(one)
			elif line.begins_with("= "):
				one.cat += ("|" if one.cat != "" else "") + line.substr(2)
			elif line.begins_with("~ "):
				one.raccoon += ("|" if one.raccoon != "" else "") + line.substr(2)
			elif line.begins_with("?") and line.length() > 3 and line[1] != "?":
				one.question = line.substr(1)
			else:
				one.asked.append(line)
		var by_kind := {}
		for each: Dictionary in _all:
			by_kind.get_or_add(each.kind, []).append(each)
		var to: Array = []
		for line in FileAccess.get_file_as_string(PLAIN).split("\n", false):
			line = line.strip_edges()
			if line.begins_with("["):
				to = []
				for k in line.trim_prefix("[").get_slice("]", 0).split(";"):
					to.append_array(by_kind.get(k, []))
			elif line.begins_with("= "):
				for each: Dictionary in to:
					each.cat = line.substr(2)
					each.raccoon = line.substr(2)
			elif line.begins_with("~ "):
				for each: Dictionary in to:
					each.raccoon = line.substr(2)
	return _all


static func _open() -> void:
	Ahead.wait()
	if not _rows.is_empty():
		return
	var many := {}
	for i in sayings().size():
		for text: String in _all[i].asked:
			var words := words_of(text)
			var row := {}
			for w in words:
				row[w] = true
			if _all[i].has("after"):
				_later.append([" ".join(words), row, i])
				continue
			var same: Array = _exact.get_or_add(" ".join(words), [])
			if not same.has(i):
				same.append(i)
			_rows.append([row, 0.0, i, _pairs_of(words)])
			for w: String in row:
				many[w] = many.get(w, 0) + 1
	for w: String in many:
		_weight[w] = clampf(log(float(_rows.size()) / many[w]) / log(_rows.size() * 0.5), 0.12, 1.0) * (0.3 if SOFT.has(w) else 1.0)
	for n in _rows.size():
		for w: String in _rows[n][0]:
			_rows[n][1] += _weight[w]
			_having.get_or_add(w, []).append(n)


## "What're you doin'" -> "what are you doing": the long way, without marks. Three dots and question marks alone are something, too.
static func said_short(text: String) -> String:
	return _its.sub(text.to_lower().replace("’", "'"), "it's", true)


static func words_of(text: String) -> PackedStringArray:
	var said := said_short(text).strip_edges()
	if _letter.search(said) == null:
		return PackedStringArray([said.replace(" ", "").left(3)] if said != "" else [])
	var out := PackedStringArray()
	for w in _marks.sub(said, " ", true).split(" ", false):
		w = w.trim_prefix("'").trim_suffix("'")
		for one in str(FULL.get(w, w)).split(" ", false):
			if one != "":
				out.append(_root(one))
	return out


static func _root(w: String) -> String:
	if SAME.has(w):
		return SAME[w]
	if w.length() > 4 and w.ends_with("ing"):
		w = w.trim_suffix("ing")
	elif w.length() > 4 and w.ends_with("ed"):
		w = w.trim_suffix("ed")
	elif w.length() > 3 and w.ends_with("s") and not w.ends_with("ss"):
		w = w.trim_suffix("s")
	if w.length() > 3 and w[-1] == w[-2]:
		w = w.left(-1)
	w = w.trim_suffix("e") if w.length() > 3 else w
	return SAME.get(w, w)


static func _pairs_of(words: PackedStringArray) -> Dictionary:
	var out := {}
	var before := "^"
	for w in words:
		if SOFT.has(w):
			continue
		out[before + " " + w] = true
		before = w
	return out


## What it means right after "that": "and then?" after a story isn't the same as after a joke. {} if it's nothing that goes on with it.
static func goes_on(said: String, that: String) -> Dictionary:
	_open()
	var words := words_of(said)
	var whole := " ".join(words)
	var best := {}
	var top := 0.0
	var mine := {}
	var sum := 0.0
	for w in words:
		if not mine.has(w):
			mine[w] = true
			sum += _weight.get(w, 0.9)
	for row: Array in _later:
		if not that in _all[row[2]].after:
			continue
		var s := 0.0
		if row[0] == whole:
			s = 1.0
		elif words.size() > 1:
			var both := 0.0
			var its := 0.0
			for w: String in row[1]:
				its += _weight.get(w, 0.9)
				both += _weight.get(w, 0.9) if mine.has(w) else 0.0
			s = 1.9 * both / maxf(sum + its, 0.1)
		if s > top:
			top = s
			best = _all[row[2]]
	return best.merged({"score": top}, true) if top >= 0.72 else {}


## Which saying this is most like: the saying with "score", or {}. who: whom you are talking to. things: names of what there is.
static func hears(said: String, who := "cat", things := {}) -> Dictionary:
	_open()
	var other := "raccoon" if who == "cat" else "cat"
	var text := RegEx.create_from_string("\\b(?<!my )(?:the |your |that )?(?<!my )(?:%s|other one|other animal)\\b" % ("raccoon" if who == "cat" else "cat|kitty|kitten")).sub(said_short(said), "@", true)
	text = RegEx.create_from_string("^(?:hey |hi |hello |ok |okay |so )?(?:%s|little one|little guy|buddy)[, ]+(?=\\S)" % ("cat|kitty|kitten" if who == "cat" else "raccoon|rocky")).sub(text, "") # that's only calling it
	text = RegEx.create_from_string("[, ]+(?:%s|little one|little guy|buddy|please|lol|haha)[!?.]*$" % ("cat|kitty" if who == "cat" else "raccoon")).sub(text, "") if text.split(" ", false).size() > 2 else text
	var me := RegEx.create_from_string("\\b(?<!my |a )(?:the |that )(?:%s)\\b" % ("cat|kitty|kitten" if who == "cat" else "raccoon")).sub(text, "you", true) # "i like the cat more", said to the cat
	if me != text:
		me = me.replace("is you", "are you").replace("you is", "you are").replace("was you", "were you").replace("you was", "you were").replace("does you", "do you").replace("you does", "you do").replace("has you", "have you").replace("you has", "you have")
		var as_you := hears(me, who, things)
		if as_you.get("score", 0.0) >= 0.9:
			return as_you
	var words := words_of(text)
	if words.is_empty():
		return {}
	var best := {}
	var whole := " ".join(words)
	if _exact.has(whole):
		var some: Array = _exact[whole]
		var exact: Array = some.filter(func(i: int) -> bool: return _all[i].asked.has(text.rstrip("?!., "))) if some.size() > 1 else some
		some = exact if not exact.is_empty() else some
		_turns[whole] = int(_turns.get(whole, -1)) + 1 # more than one fits: they take turns
		best = _all[some[int(_turns[whole]) % some.size()]].duplicate()
		best.score = 1.0
		return best
	if words.has("#") == false: # "that's not a whale" is what one says about any thing
		var other_words := PackedStringArray()
		for w in words:
			other_words.append("#" if things.has(w) and w.length() > 2 else w)
		if other_words != words:
			var again := _nearest(other_words)
			var plain := _nearest(words)
			return again if again.get("score", 0.0) > plain.get("score", 0.0) else plain
	return _nearest(words)


static func _nearest(words: PackedStringArray) -> Dictionary:
	var best := {}
	var whole := " ".join(words)
	if _exact.has(whole):
		best = _all[_exact[whole][0]].duplicate()
		best.score = 1.0
		return best
	var mine := {}
	for w in words:
		mine[w] = true
	var sum := 0.0
	for w: String in mine:
		sum += _weight.get(w, 0.3 if SOFT.has(w) else 0.9)
	var pairs := _pairs_of(words)
	var near := {}
	for w: String in mine:
		for n: int in _having.get(w, []):
			near[n] = near.get(n, 0.0) + _weight[w]
	var top := 0.0
	var at := -1
	var most := 0.0 # the word that says the most: without it, it's something else
	for w: String in mine:
		if not SOFT.has(w):
			most = maxf(most, _weight.get(w, 0.9))
	for n: int in near:
		var row: Array = _rows[n]
		if row[0].has("@") and not mine.has("@") or row[0].has("#") and not mine.has("#"):
			continue
		var s: float = 2.0 * near[n] / (sum + row[1])
		if s < top * 0.8 or s < 0.3:
			continue
		var shared := 0
		for p: String in row[3]:
			shared += int(pairs.has(p))
		var inside := 2.0 * shared / maxf(row[3].size() + pairs.size(), 1.0)
		s = s * 0.72 + inside * 0.28
		if s * 1.0 > top * 0.95:
			var lacks := 0.0
			for w: String in mine:
				if not row[0].has(w) and not SOFT.has(w):
					lacks = maxf(lacks, _weight.get(w, 0.9))
			var more := 0.0
			for w: String in row[0]:
				if not mine.has(w) and not SOFT.has(w):
					more = maxf(more, _weight[w])
			s *= 1.0 - 0.22 * lacks / maxf(most, 0.3) * float(lacks > 0.3) - 0.1 * float(more > 0.5)
		if s > top:
			top = s
			at = n
	if at < 0:
		return {}
	best = _all[_rows[at][2]].duplicate()
	best.score = top
	return best
