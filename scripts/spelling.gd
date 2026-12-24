class_name Spelling
extends RefCounted
## People type fast. This turns "mkae me a dragn" into "make me a dragon" before anybody has to understand it: the word you
## most likely meant, going by how often people use it, which keys lie side by side, and what there is around here.

const FILE := "res://data/spelling.txt"
const KEYS := ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
const RARE := [0.12, 0.3, 0.62, 0.9, 1.0]        # what a word costs, by the line it stands in
## What nobody would find by looking for the nearest word.
const SAID := {"sory": "sorry", "srry": "sorry", "sry": "sorry", "soz": "sorry", 
	"alot": "a lot", "atleast": "at least", "infront": "in front", "aswell": "as well", "incase": "in case", "noone": "no one", "eachother": "each other", "teh": "the", "hte": "the", "ar": "are", "wats": "what's", "whts": "what's", "wats'": "what's", "wuts": "what's", "tats": "that's", "dats": "that's", "gud": "good", "gd": "good", "wen": "when", "wer": "where", "wher": "where", "cud": "could", "wud": "would", "shud": "should", "wat": "what", "wut": "what", "wht": "what", "waht": "what", "whta": "what", "dat": "that", "dis": "this", "dem": "them",
	"luv": "love", "k": "ok", "kk": "ok", "okey": "ok", "nite": "night", "tho": "though", "thru": "through", "bday": "birthday", "fav": "favorite", "fave": "favorite", "faves": "favorites", "pic": "picture", "pics": "pictures", "ppl": "people", "prolly": "probably",
	"probs": "probably", "defo": "definitely", "def": "definitely", "smth": "something", "sth": "something", "sumthing": "something", "somthing": "something", "nothin": "nothing", "somethin": "something", "rly": "really", "rlly": "really", "b4": "before", "gr8": "great", "l8r": "later", "tmrw": "tomorrow",
	"tmr": "tomorrow", "2moro": "tomorrow", "2day": "today", "2nite": "tonight", "tonite": "tonight", "hbu": "how about you", "wbu": "what about you", "wyd": "what are you doing", "wya": "where are you", "hru": "how are you", "ily": "i love you", "ilysm": "i love you so much", "np": "no problem", "yw": "you are welcome", "gn": "good night",
	"gm": "good morning", "jk": "just kidding", "ikr": "i know right", "nvmd": "nevermind", "wassup": "what's up", "whassup": "what's up", "watcha": "what are you", "whatcha": "what are you", "whatchu": "what are you", "wut's": "what's", "dunno": "don't know", "gotcha": "got it", "betcha": "bet you", "outta": "out of", "kinda": "kind of", "sorta": "sort of", "lotta": "lot of", "lil": "little",
	"cuz": "because", "coz": "because", "cos": "because", "bcuz": "because", "becuz": "because", "wont": "won't", "isnt": "isn't", "arent": "aren't", "doesnt": "doesn't", "shouldnt": "shouldn't", "couldnt": "couldn't", "wouldnt": "wouldn't", "havent": "haven't", "hasnt": "hasn't", "wasnt": "wasn't", "werent": "weren't", "aint": "isn't",
	"theyre": "they're", "theres": "there's", "youll": "you'll", "youve": "you've", "hes": "he's", "shes": "she's", "itll": "it'll", "thatll": "that'll", "whos": "who's", "wheres": "where's", "whens": "when's", "whys": "why's", "howd": "how did", "whered": "where did", "whatd": "what did", "heres": "here's", "everythings": "everything's",
	"favourite": "favorite", "favourites": "favorites", "colour": "color", "colours": "colors", "coloured": "colored", "grey": "gray", "centre": "center", "racoon": "raccoon", "racoons": "raccoons", "coon": "raccoon", "definately": "definitely", "recieve": "receive", "wierd": "weird", "freind": "friend", "beleive": "believe",
	"plox": "please", "plss": "please", "pleas": "please", "thnx": "thanks", "thanx": "thanks", "tnx": "thanks", "tks": "thanks", "ure": "you're", "yr": "your", "yall": "you all", "dya": "do you", "didja": "did you", "wouldja": "would you", "couldja": "could you", "em": "them", "'em": "them", "ima": "i'm going to", "imma": "i'm going to", "finna": "going to", "tryna": "trying to", "ay": "hey", "ayy": "hey", "hai": "hi", "helo": "hello", "hullo": "hello", "allo": "hello",
	"mornin": "morning", "sooo": "so", "soo": "so", "noo": "no", "nooo": "no", "yess": "yes", "yesss": "yes", "yea": "yes", "ye": "yes", "yas": "yes", "ok": "ok", "okie": "ok", "okk": "ok", "oki": "ok", "awsome": "awesome", "ca": "can", "looove": "love",
}
## Words of a chat that stand in no dictionary and are right as they are.
const FINE := "mega megas megastructure megastructures megacity arcology skybridge skybridges supertower ultra super hyper giga nosey tech techie intro indie wedgie penne mic mics mapo macy's los las san lin kung judgy iconic hangry café willy whispery walkable unworn touristy tbd swiss stinky smiley signup sam ruth pto popsicle popsicles pao oliver noah miso megan meds macs kitted ebay handover glowy eod esim doorstops deconstructed congee citrusy choo chocolatey ca blockers beatles bao niner redeliver honda toyota rollout handoff rollaway overstuff weeklong playtime teahouse newsroom citywide liam ethan mia alice jake anna andy cafe cafes adhd ocd alaskan anole anyways arab argh asian atlantic auntie aunties australian bandana bandanas barong basset ben bilby bigfoot bluetooth boba bodybuilder bollard bowhead brighton caddy calla cannula capo cay charles chas chatbot churro churros coati cocker coder colobus cpu gpu crawler croton crocs cutaway dane decker dewar dhole dino dinos dix doge dum eck eds ethiopian europa fella fellas flathead gar genet georgian gerald gila giza goy gps greeter greta headscarf hijab hola homeschool homeschooled homeschooling hotdogs hoya ike indonesian ipad iphone jacob jak javanese jerry jew jewish kenyan knox koto kpop lego legos loch lofi longbow lounger lungi lyft uber mako mamba manta maratha matcha max mayan maya midi milan mit mmm moa monstera mysore nan nana napa nepali nigerian nile noob noobs norman norse numbat orbiter orrery otto overwatch pajama pakistani paladin panama panamanian paul peeler pegasus pei persian phobos pia pickaxe pika pinata pinatas pinscher pisa plushies plushie pom poof pouf rani rex rio roc roomie roomies rowan rus saiga salwar saute scratcher selfies serval shetland shifter sika sikh skink skinks sleepover sleepovers smores snuggly sphynx stella steve streamliner stupa sufi suv tai takeaway talus tarsier tec teepee thai theremin titi tito topper touchscreen tourer towboat treehouse treehouses tuesdays wednesdays mondays fridays uke venus viking vikings vlog vlogs vlogger whee yurt yurts lan lem dibs yeeted headlamp ohhh mmmm fortnite pokemon pikachu nintendo xbox playstation snapchat twitch barbie disney pixar marvel batman spiderman superman hulu anime manga cosplay karaoke emojis meme memes podcast podcasts livestream speedrun speedruns skatepark bbq pho taco tacos burrito burritos nachos ramen sushi latte lattes espresso smoothie smoothies doordash mcdonalds starbucks ikea walmart hotdog hoodie hoodies onesie corgi corgis husky huskies axolotl axolotls capybara capybaras doggo doggos pupper zoomies snoot derp derpy chonk chonky squishmallow squishmallows autistic adhder tourettes gf bf bff bffs besties bestie ex exes stepdad stepmom stepsister stepbrother grandkids babysitter babysitting rollercoaster rollercoasters ferris skyscraper bakery arcade stadium planetarium bathhouse clubhouse bookstore hogwarts narnia jedi hobbit hobbits lol lmao lmfao rofl haha hahaha hehe hihi yay woohoo woo hoo aww awww omg wow whoa ooh ohh oof meh nah yep yup yeah nope hmm hmmm mhm uh um uhh umm ugh hm huh brr wtf wth idk brb afk ttyl gtg nvm sup yo hiya heya howdy ciao gonna gotta wanna gimme lemme meow mew purr boop bap blep mlem kitty kitties raccoon raccoons emoji minecraft roblox youtube google tiktok discord reddit netflix spotify playlist selfie vibe vibes cringe yeet sus poggers pog bruh bro dude sis tbh btw imo ngl fr cap goat rizz slay wordle wiki wikipedia chatgpt ai app apps website online offline wifi email godot steam gta fps rpg npc pc mac ios android tv dvd usb led etc vs ok okay pls plz thx ty tysm im ive id ill cant dont didnt whats thats youre lets hows u ur r ya abt rn bc esc wasd"

static var _known := {}            # word -> the line it stands in
static var _by_start := {}         # first letter -> length -> words
static var _keys := {}             # letter -> where it lies
static var _done := {}             # what was looked for already
static var _daily := {}            # the words of everyday talk, see data/sayings.txt
static var _slips := {}            # what the wrong key costs
static var _pairs := {}            # and which of them follow each other


## Places, days and such: the list has only what is written small.
const PROPER := "france paris germany berlin munich spain madrid barcelona italy rome venice milan england london britain scotland ireland dublin wales europe asia africa america australia antarctica usa canada toronto mexico brazil argentina chile peru colombia cuba japan tokyo kyoto osaka china beijing shanghai korea seoul india delhi mumbai pakistan thailand bangkok vietnam indonesia bali philippines malaysia singapore taiwan russia moscow ukraine kyiv poland warsaw austria vienna switzerland zurich netherlands amsterdam holland belgium brussels sweden stockholm norway oslo denmark copenhagen finland helsinki iceland greece athens turkey istanbul egypt cairo morocco kenya nigeria ethiopia ghana israel iran iraq dubai qatar portugal lisbon hungary budapest prague croatia romania hawaii alaska california texas florida york chicago boston seattle denver vegas angeles francisco washington miami atlanta philadelphia portland austin dallas houston detroit ohio michigan georgia virginia carolina tennessee kentucky arizona nevada utah colorado oregon jersey english french german spanish italian japanese chinese korean russian american british canadian mexican monday tuesday wednesday thursday friday saturday sunday january february april june july august september october november december christmas halloween thanksgiving easter hanukkah ramadan diwali disney pixar netflix youtube google minecraft roblox fortnite pokemon mario zelda nintendo playstation xbox lego barbie batman superman spiderman marvel"

static func _open() -> void:
	Ahead.wait()
	if not _known.is_empty():
		return
	var line := 0
	for text in FileAccess.get_file_as_string(FILE).split("\n", false):
		if text.begins_with("#"):
			continue
		for w in text.split(" ", false):
			if not _known.has(w):
				_known[w] = line
			if line < 3:
				_put(w)
		line += 1
	for w in FINE.split(" ", false):
		_known[w] = 1
	for w in PROPER.split(" ", false):
		if not _known.has(w):
			_known[w] = 1
			_put(w)
	for w in FileAccess.get_file_as_string("res://data/first_names.txt").to_lower().split("\n", false):
		for one in w.split(" ", false):
			if not w.begins_with("#") and not _known.has(one):
				_known[one] = 1
	for w in ["raccoon", "kitty", "hello", "okay", "yeah"]:
		_known[w] = 0
		_put(w)
	for row: Dictionary in Ear.sayings():
		for text: String in row.asked:
			var before := ""
			for w in Ear.said_short(text).split(" ", false):
				w = w.rstrip("?!.,")
				if before != "":
					_pairs[before + " " + w] = true
				before = w
				if not _daily.has(w) and w.length() > 1 and _is_letter(w[0]):
					_daily[w] = true
					if not _known.has(w) or _known[w] > 2:
						_put(w)
					_known[w] = mini(_known.get(w, 0), 1)
	for y in KEYS.size():
		for x: int in KEYS[y].length():
			_keys[KEYS[y][x]] = Vector2(x + y * 0.4, y)


static func _put(w: String) -> void:
	var here: Dictionary = _by_start.get_or_add(w[0], {})
	here.get_or_add(w.length(), []).append(w)


## Is that how a word is written?
static func is_a_word(word: String) -> bool:
	_open()
	return _known.has(word) or _known.has(word.trim_suffix("'s"))


## A word everybody uses every day.
static func is_common(word: String, how := 0) -> bool:
	_open()
	return _known.get(word, 9) <= how


## Everything you typed, the way you meant it. names: what there is here, which may be meant more likely than anything else.
## heard: the same as you typed it, with its capital letters: what starts with one in the middle is a name, and stays.
static func mend(said: String, names := {}, heard := "") -> String:
	_open()
	var is_name := {}
	var typed := heard.replace("’", "'").split(" ", false)
	for i in typed.size():
		var bare := typed[i].lstrip("\"'([").rstrip("\"').,!?])")
		if i > 0 and bare.length() > 1 and bare[0] != bare[0].to_lower() and bare != bare.to_upper():
			is_name[bare.to_lower()] = true
	var out := PackedStringArray()
	var before := ""
	var all := RegEx.create_from_string("^((?:hey |so |and |but )*)were (?=(?:is|are|did|do|does|am|can)\\b)").sub(said, "$1where ").split(" ", false)
	for i in all.size():
		var w := all[i]
		var from := 0
		var to := w.length()
		while from < to and not _is_letter(w[from]):
			from += 1
		while to > from and not _is_letter(w[to - 1]):
			to -= 1
		var word := w.substr(from, to - from)
		if word == "" or is_name.has(word) and not SAID.has(word) or (before in ["called", "named", "name", "to"] and out.has("name") or before in ["called", "named", "name"] or before == "to" and (out.has("rename") or out.has("change") and said.contains(" name"))) and not _known.has(word) or i == all.size() - 1 and i > 1 and not _known.has(word) and RegEx.create_from_string("\\b(?:call|name|rename|dub|christen)\\b").search(said.left(24)) != null:
			out.append(w)
			before = word
			continue
		var right := word if before in ["called", "named"] else _word(word, names, before, all[i + 1].rstrip("?!.,") if i + 1 < all.size() else "")
		out.append(w.left(from) + right + w.substr(to))
		before = right
	var right := " ".join(out)
	for row: Array in [["\\b(who|he|she|you|i|they|raccoon|cat) mad (?=(?:the|that|this|it|a|an|you|these|those|all)(?: |$))", "$1 made "], ["\\bthats\\b", "that's"], ["^((?:so |and |but |hey )*)dose (?=(?:the|he|she|it|this|that|your|my|a|an|any|every)[a-z]* )", "$1does "], ["\\bgimme\\b", "give me"], ["\\blemme\\b", "let me"], ["\\bwhats\\b", "what's"], ["\\bwheres\\b", "where's"], ["\\byour (?=(?:so|very|the|a|an|not|really|too|such|doing|being|welcome|right|wrong|always|going) )", "you're "], ["\\b(come|right|over|in|sit|stay|stand) her\\b(?! )", "$1 here"], ["^((?:hey |so |and |oh |but )*)its (?=(?:my|a|an|the|so|not|very|really|me|just|too|ok|okay|like|raining|cold|hot|dark|been|time|your|all|getting) ?)", "$1it's "]]:
		right = RegEx.create_from_string(row[0]).sub(right, row[1])
	return right


static func _is_letter(c: String) -> bool:
	return c >= "a" and c <= "z" or c >= "0" and c <= "9"


static func _word(word: String, names: Dictionary, before := "", after := "") -> String:
	if SAID.has(word):
		return SAID[word]
	for name: String in names: # "greeny" and "greeni", if there is a greenie here
		if str(names[name]) == "own" and name != word and name.length() > 3 and word.length() > 3 and name[0] == word[0] and not _daily.has(word) and _sound(name) == _sound(word):
			return name
	if names.has(word) or _known.has(word) or word.length() < 3 or word.length() > 18 or YourWords.is_rude(word):
		return word
	if word.contains("'"): # "whale's", "raccon's", "dosn't"
		var head := word.get_slice("'", 0)
		var tail := word.get_slice("'", 1)
		if tail == "t":
			for w: String in ["don't", "doesn't", "didn't", "can't", "couldn't", "wouldn't", "shouldn't", "won't", "isn't", "aren't", "wasn't", "weren't", "haven't", "hasn't", "hadn't"]:
				if w == word or far(word, w, 1.3) <= 1.2:
					return w
			return word
		return (head if head.length() < 3 else _word(head, names)) + "'" + tail
	if RegEx.create_from_string("[^a-z]").search(word):
		return word
	var key := before + " " + word + " " + after
	if _done.has(key):
		return _done[key]
	var found := _nearest(word, names, before, after)
	if _done.size() > 600:
		_done.clear()
	_done[key] = found
	return found


## How it sounds, more or less.
static func _sound(word: String) -> String:
	word = RegEx.create_from_string("(?:ie|ey|y|i|ee|e|ies|eys|ys)$").sub(word, "")
	word = RegEx.create_from_string("([a-z])\\1").sub(word, "$1", true)
	return word.replace("ck", "k").replace("c", "k").replace("ph", "f").replace("z", "s")


static func _nearest(word: String, names: Dictionary, before: String, after: String) -> String:
	var most := 1.05 if word.length() <= 3 else (1.4 if word.length() <= 5 else (1.7 if word.length() <= 7 else 2.0))
	var some := _likely(word, most + 0.5)
	for name: String in names: # one of the things here is meant more likely
		if name.length() > 3 and absi(name.length() - word.length()) <= 2 and not name.contains(" "):
			some.append([far(word, name, most + 0.4) - 0.15, name])
	var best := ""
	var off := most + 0.001
	for row: Array in some:
		var w: String = row[1]
		var d: float = row[0] - 0.4 * float(_pairs.has(before + " " + w)) - 0.3 * float(_pairs.has(w + " " + after))
		if d < off:
			off = d
			best = w
	if best != "":
		return best
	for i in range(1, word.length()): # "thewhale"
		var one := word.left(i)
		var two := word.substr(i)
		if (one.length() > 2 or one in ["a", "i", "my", "to", "in", "is", "it", "do", "so", "of", "on", "me"]) and (two.length() > 2 or two in ["it", "me", "is", "in", "to"]) and (_daily.has(one) or names.has(one)) and (_daily.has(two) or names.has(two)):
			return one + " " + two
	return word


## The nearest words there are, each with how far off it is.
static func _likely(word: String, most: float) -> Array:
	var out := []
	var off := most
	var tried := {}
	var starts := [word[0]]
	if word.length() > 1 and word[1] != word[0]: # "hte", "nkow", and a slip onto the key beside it
		starts.append(word[1])
	for c: String in _keys:
		if _keys.has(word[0]) and c != word[0] and _keys[c].distance_to(_keys[word[0]]) < 1.2 and not starts.has(c):
			starts.append(c)
	for daily: bool in [true, false]: # what people say every day comes first, and mostly that's it
		for n in starts.size():
			var lens: Dictionary = _by_start.get(starts[n], {})
			for l in range(maxi(word.length() - (2 if n == 0 else 1), 2), word.length() + (3 if n == 0 else 2)):
				for w: String in lens.get(l, []):
					if _daily.has(w) != daily or tried.has(w):
						continue
					var costs: float = 0.0 if daily else RARE[mini(_known[w], 4)]
					if costs + 0.5 >= off + 0.45:
						continue
					tried[w] = true
					var d: float = far(word, w, minf(off + 0.45 - costs, 2.4)) + costs
					if d < off + 0.45:
						out.append([d, w])
						off = minf(off, d)
	return out.filter(func(row: Array) -> bool: return row[0] <= off + 0.45)


## How far apart two words are: a letter too many or too few, a wrong one, two that changed places. Small slips cost less.
static func far(typed: String, meant: String, most := 3.0) -> float:
	var n := typed.length()
	var m := meant.length()
	if absi(n - m) * 0.5 > most:
		return 9.0
	var t := typed.to_ascii_buffer()
	var g := meant.to_ascii_buffer()
	var before := PackedFloat32Array()
	var last := PackedFloat32Array()
	last.resize(m + 1)
	for j in m + 1:
		last[j] = j * 0.95
	for i in range(1, n + 1):
		var now := PackedFloat32Array()
		now.resize(m + 1)
		now[0] = i * 0.95
		var least := now[0]
		var a := t[i - 1]
		for j in range(1, m + 1):
			var b := g[j - 1]
			var one: float
			if a == b:
				one = last[j - 1]
			else:
				one = last[j - 1] + _slip(a, b)
				one = minf(one, last[j] + (0.5 if i > 1 and t[i - 2] == a else 0.9)) # typed twice
				one = minf(one, now[j - 1] + (0.5 if j > 1 and g[j - 2] == b else 0.85)) # a double letter, typed once
				if i > 1 and j > 1 and a == g[j - 2] and t[i - 2] == b:
					one = minf(one, before[j - 2] + 0.55)
				if i == 1 and j == 1:
					one += 0.25 # people get the first letter right
			now[j] = one
			if one < least:
				least = one
		if least > most:
			return 9.0
		before = last
		last = now
	return last[m]


static func _slip(a: int, b: int) -> float:
	var key := a * 256 + b
	if _slips.is_empty():
		for x: String in _keys:
			for y: String in _keys:
				_slips[x.unicode_at(0) * 256 + y.unicode_at(0)] = 0.7 if "aeiouy".contains(x) and "aeiouy".contains(y) else (0.8 if _keys[x].distance_to(_keys[y]) < 1.2 else 1.0)
	return _slips.get(key, 1.0)
