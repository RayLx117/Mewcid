class_name Takes
extends RefCounted
## What comes to mind when somebody mentions a thing: a train is something that rolls, a storm something for which there are
## roofs. So they always have something to say about what everybody knows, before they read a word about it. What they come to
## love, and what it's really like, they still find out by themselves.

const SORTS := "res://data/sorts.txt"
const SAID := "res://data/takes.txt"
const MEANINGS := "res://data/meanings.txt"
## Sorts that are clear enough to say something about when a word of them only stands somewhere in a sentence.
const CLEAR := ["vehicle", "weapon", "music maker", "clothes", "drink", "sweet", "fruit", "food", "dino", "bird", "fish", "bug", "reptile", "cat", "raccoon", "animal", "tree", "flower", "relative", "job", "fighter", "spirit", "furniture", "house", "toy", "computer", "sport", "game", "dance", "party", "trip", "weather", "fire", "illness", "water", "mountain", "star", "stone", "city", "place", "money", "school", "science", "music", "story", "season"]

## What one can't count: "some rain", never "a rain".
const MASS := " laundry toast pizza homemade water rain snow ice hail fog mist wind thunder lightning sunshine sunlight moonlight light fire smoke steam air bread rice cheese milk coffee tea beer wine juice soda soup butter honey sugar salt pepper flour pasta spaghetti ramen sushi meat beef pork chicken bacon ham tofu cereal popcorn chocolate candy ice-cream cream jam jelly ketchup mustard money cash gold silver iron steel copper metal wood glass plastic paper sand mud dirt grass hay clay concrete cement stone marble wool cotton silk leather hair fur skin blood sweat homework housework work music jazz rap metal art architecture furniture clothing jewelry luggage equipment news information advice traffic electricity gas oil gasoline petrol dust trash garbage junk stuff fun luck love hate anger fear sadness happiness joy sleep darkness silence noise time space internet software football soccer basketball baseball hockey tennis golf chess poker math maths history science physics chemistry biology politics fashion anime minecraft tiktok youtube food fruit seafood sauce gravy vodka rum whiskey whisky tequila lava magma dew frost slime glue paint ink coal corn wheat garlic ginger spinach broccoli celery lettuce weather christmas halloween easter thanksgiving life death peace war freedom nature technology lego "

const NOT_ABOUT := ["more", "mores", "beat", "beats", "couple", "pair", "special", "switch", "one", "back", "left", "right", "like", "well", "good", "best", "first", "last", "second", "other", "being", "game", "home", "world", "nice", "mean", "mine", "can", "may", "might", "will", "even", "still", "over", "out", "off", "down", "here", "there", "place", "make", "made", "look", "watch", "fall", "spring", "light", "house", "building", "room", "bit", "stuff", "change", "fine", "cool", "pretty", "funny", "scary", "raccoon", "cat", "kitty", "young", "youngs", "keep", "keeps", "clean", "cleans", "old", "new", "hot", "cold", "open", "close", "long", "short", "natural", "forever", "paid", "sign", "signs", "law", "half", "halves", "believe", "trust", "cost", "costs", "kind", "sort", "rest", "use", "uses", "tip", "means", "plus", "way", "ways"]

## What one does as often as it's a thing: "take care of him" isn't about a take, "the drive home" is about a drive.
const DONE := " take drive walk run talk call help work watch look love hate need want hope wish guess play fight kiss hug cry laugh smile sleep dream rest eat drink cook clean wash cut fix break build paint draw print play record film text mail email post ship order buy sell trade pay cost charge rent move turn push pull lift drop throw catch kick hit punch shoot fire ride fly sail swim climb jump dance sing drum ring knock bark smell taste touch feel hear stop start end finish wait stay leave visit travel plan bet win lose score race hunt fish plant water feed train teach study test check mark sign name address dress shop store park land book cover paper screen mouse bug duck bear fly head face hand back shoulder arm leg foot stand sit lie set show share act perform host guard rule lead follow judge doctor nurse cure treat pack store bag box can tin bowl plate dish spoon fork knife hammer nail screw saw drill tape glue stick rock roll iron steel mine dig bury burn heat cool freeze melt rain snow storm wind blow shade light lamp star sun moon ground floor wall roof bridge cross block brick stone sand dust dirt mud tower house room bed table chair desk seat bench shelf ship boat dock harbor camp tent fall trip slip skip pass kid baby mother father parent partner date match marry mind care worry doubt question answer reply comment note list type spell sound noise tone tune cheer joke trick prank surprise present gift award prize crash wreck damage crack split tear rip scratch bite sting peel slice chop mix stir bake roast grill toast fry boil steam smoke butter salt pepper sugar honey "
const ITS := ["a", "an", "the", "my", "your", "our", "his", "her", "their", "its", "this", "that", "these", "those", "some", "any", "no", "another", "every", "new", "old", "big", "little", "good", "bad", "nice", "first", "last", "next", "of", "about", "with", "for", "from", "into", "by", "favorite", "best", "two", "three", "many", "more", "much"]

static var _sort := {}             # word -> what sort of thing
static var _meanings := ""         # every word and what the dictionary says
static var _told := {}             # lines it said not long ago
static var _parts: Array = []      # [who and which line, what stays the same in it]
static var _takes := {}            # sort -> {"cat", "raccoon"}


static func _open() -> void:
	Ahead.wait()
	if not _sort.is_empty():
		return
	for line in FileAccess.get_file_as_string(SORTS).split("\n", false):
		if line.begins_with("["):
			var sort := line.get_slice("]", 0).trim_prefix("[")
			for w in line.get_slice("] ", 1).split(" ", false):
				_sort[w.replace("_", " ")] = sort
	var at := {}
	for line in FileAccess.get_file_as_string(SAID).split("\n", false):
		if line.begins_with("["):
			at = _takes.get_or_add(line.trim_prefix("[").trim_suffix("]"), {})
		elif line.begins_with("= "):
			at.cat = at.cat + "|" + line.substr(2) if at.has("cat") else line.substr(2)
		elif line.begins_with("~ "):
			at.raccoon = at.raccoon + "|" + line.substr(2) if at.has("raccoon") else line.substr(2)


## The word itself, or the last word of it, as it stands in the dictionary: "race cars" is a car.
static func _word(about: String) -> String:
	_open()
	var low := about.to_lower().strip_edges()
	if low.contains(" ") and not Array(low.split(" ", false)).all(func(w: String) -> bool: return Spelling.is_a_word(w)): # somebody's name
		return ""
	for w: String in [low, low.get_slice(" ", low.get_slice_count(" ") - 1)]:
		for form in _forms(w):
			if form.length() > 1 and _sort.has(form):
				return form
	return ""


## One of them first: "knives" is a knife.
static func _forms(w: String) -> PackedStringArray:
	var out := PackedStringArray()
	if w.ends_with("s") and w.length() > 3 and not w.ends_with("ss") and not w.ends_with("us") and not w.ends_with("is") and not w in ["news", "chess", "always", "gas", "lens", "christmas", "plus", "yes", "clothes", "pants", "glasses", "scissors", "jeans", "shorts", "maths", "physics", "politics"]:
		if w.ends_with("ies"):
			out.append(w.left(-3) + "y")
		if w.ends_with("ves"):
			out.append_array([w.left(-3) + "fe", w.left(-3) + "f"])
		out.append(w.left(-1))
		if w.ends_with("es"):
			out.append(w.left(-2))
	out.append(w)
	return out


## What sort of thing that is, or "".
static func sort_of(about: String) -> String:
	var word := _word(about)
	return _sort[word] if word != "" else ("doing" if about.ends_with("ing") and about.length() > 6 and not about.contains(" ") else "")


const BARE := ["work", "doing", "sport", "science", "play", "thought", "season", "music", "good feeling", "bad feeling", "feeling", "weather", "illness", "quality", "state", "happening", "belief", "time", "death", "school", "dance", "relative", "fight", "money"]


## "A train", "some rain", "death".
static func a(about: String) -> String:
	if MASS.contains(" " + about + " "):
		return about
	return about if sort_of(about) in ["thought", "good feeling", "bad feeling", "feeling", "quality", "state", "belief", "death", "science", "doing", "music"] else Cards.a(about)


## What they say about it, a few ways to say it with "|" between, or "" if it's nothing anybody ever heard of.
static func on(about: String, who: String) -> String:
	var row: Dictionary = _takes.get(sort_of(about), {})
	if row.is_empty():
		return ""
	var bare := RegEx.create_from_string("^(?:my|your|the|a|an|our|his|her|their|some|this|that|those|these|all|any) ").sub(about.to_lower().strip_edges(), "")
	var word := _word(bare)
	var many := word != "" and word != bare and not bare.ends_with(" " + word)
	var one := (word if word.contains(" ") or not bare.contains(" ") else bare.left(bare.rfind(" ") + 1) + word) if many else bare
	var some := MASS.contains(" " + one + " ")
	var it := bare if many or some or sort_of(about) in BARE else Cards.plural(one)
	var out := PackedStringArray()
	var fresh := PackedStringArray() # the same thing twice about two different things sounds learned by heart
	for text in str(row.get(who, row.cat)).split("|"):
		var known := _told.has(who + text)
		text = text.replace("{it}", it).replace("{a}", "some " + one if some else Cards.a(one)).replace("{thing}", one)
		if text.length() <= 84:
			out.append(text)
			if not known:
				fresh.append(text)
	return "|".join(fresh if not fresh.is_empty() else out)


## It said one of them: that one has a rest now.
static func told(what: String) -> void:
	_open()
	if _parts.is_empty():
		var hole := RegEx.create_from_string("\\{[a-z]+\\}")
		for sort: String in _takes:
			for who: String in _takes[sort]:
				for text in str(_takes[sort][who]).split("|"):
					var parts := hole.sub(text, "\n", true).split("\n", false)
					if "".join(parts).length() > 12:
						_parts.append([who + text, Array(parts)])
	for row: Array in _parts:
		if row[1].all(func(p: String) -> bool: return what.contains(p)):
			_told.erase(row[0])
			_told[row[0]] = true
			if _told.size() > 60:
				_told.erase(_told.keys()[0])
			return


## What a word means, in a few words, or "".
static func what_is(about: String) -> String:
	if _meanings == "":
		_meanings = FileAccess.get_file_as_string(MEANINGS)
	var low := about.to_lower().strip_edges()
	for form in _forms(low):
		var at := _meanings.find("\n" + form + ": ")
		if at >= 0 and form.length() > 1:
			at += form.length() + 3
			return _meanings.substr(at, _meanings.find("\n", at) - at)
	return ""


## What it is, the way a child says it: "a kind of bird", "a machine that can move automatically". "" if it would have to look it up.
static func in_short(about: String) -> String:
	const PLAIN := {"music maker": "something you make music with", "spirit": "a creature from stories", "computer": "", "star": "", "house": "a kind of building", "job": "", "sport": "a sport", "game": "a game", "food": "something to eat",
		"drink": "something to drink", "sweet": "something sweet to eat", "clothes": "something to wear", "dino": "a dinosaur", "vehicle": "something to ride or drive in", "furniture": "something people have at home", "toy": "a toy", "weather": "a kind of weather",
		"illness": "a sickness", "relative": "somebody in the family", "money": "", "music": "", "water": "", "fire": "", "stone": "", "city": "a place", "place": "a place", "school": "", "science": "", "story": "", "season": "", "party": "", "trip": "", "fighter": "", "cat": "a kind of cat", "raccoon": "",
		"plant": "a kind of plant", "tool": "a tool", "machine": "a kind of machine", "good feeling": "a nice feeling", "bad feeling": "a bad feeling"}
	var sort := sort_of(about)
	var gloss := what_is(about)
	var hard := Array(gloss.split(" ", false)).filter(func(w: String) -> bool: return w.length() > 1 and not Spelling.is_common(w.trim_suffix("'s"), 1)).size()
	var whole := gloss != "" and hard == 0 and gloss.split(" ").size() > 2 and not Pastime._match("^(?:a kind of|the part of|any )|\\b(?:having|usually|that allows? \\w+|instrumental|southern|northern|of|with|and|the|a)$").search(gloss)
	if about in ["cat", "raccoon"]:
		return "an animal. like me!" if about == "cat" else "an animal with a mask"
	if whole and not sort in ["bird", "fish", "animal", "flower", "fruit", "tree", "bug", "reptile", "food", "sweet", "drink", "dino", "spirit", "clothes"]:
		return gloss
	if PLAIN.get(sort, "x") != "" and (PLAIN.has(sort) or CLEAR.has(sort)):
		return PLAIN.get(sort, Cards.a(sort) if sort in ["fruit", "tree", "flower", "bird", "fish", "bug", "animal"] else "a kind of " + sort)
	return gloss if whole else ""


## The word in a sentence there's the most to say about, or "": "my dentist is late" is about a dentist.
static func about_in(said: String) -> String:
	_open()
	var words := RegEx.create_from_string("[^a-z' -]+").sub(said.to_lower(), " ", true).split(" ", false)
	for i in range(words.size() - 1, -1, -1):
		if i > 0 and CLEAR.has(_sort.get(words[i - 1] + " " + words[i], "")):
			return words[i - 1] + " " + words[i]
		var before := words[i - 1] if i > 0 else ""
		if words[i].length() > 2 and not Ear.SOFT.has(words[i]) and not before in ["to", "i", "you", "we", "they", "he", "she", "it", "can", "will", "don't", "very", "so", "too", "really", "not"] and not words[i] in NOT_ABOUT and (before in ITS or not DONE.contains(" " + words[i] + " ")) and CLEAR.has(sort_of(words[i])):
			return words[i]
	return ""
