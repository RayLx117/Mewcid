class_name Show
extends RefCounted
## Little plays. A story, a dance or a poem from a real page becomes scenes: who it is now, and what that one does.
## They also make up their own. {"title", "scenes": [{"as": a thing it knows, "do": a word from Acting.DOING}], "from": address or ""}

const LONGEST := 7
const KEPT := 80
const SCENE := 6.5 # seconds
const TELLS := "(?i)\\b(fables?|fairy ?tales?|folk ?tales?|tales?|short story|story|stories|ballet|danc\\w*|myths?|mythology|legends?|legendary|rhymes?|opera|poems?|poetry|puppet\\w*|ritual|parade|cartoon|picture book|children's book|animated)\\b"

## What somebody in a story does, whenever it's told: "ran", "falls asleep", "is dancing".
const DEEDS := {
	"run": "r[ua]n(?:s|ning)?|rac(?:e|es|ed|ing)|chas(?:e|es|ed|ing)|rush\\w*|flee(?:s|ing)?|fled|escap\\w*|hurr\\w+|gallop\\w*",
	"rest": "sleeps?|slept|sleeping|asleep|naps?|napping|rest(?:s|ed|ing)?|la(?:y|id) down|lies down|tired|dream\\w*|wait(?:s|ed|ing)?",
	"walk": "walk\\w*|wander\\w*|went|goes|travel\\w*|arriv\\w*|enter(?:s|ed)?|return(?:s|ed|ing)?|follow(?:s|ed|ing)?|visit\\w*|sets? out|sneak\\w*",
	"fly": "fl(?:y|ies|ew|ying|own)|soar\\w*", "swim": "sw[iau]m(?:s|ming)?|div(?:e|es|ed|ing)|dove",
	"hop": "jump\\w*|leap\\w*|hop(?:s|ped|ping)?|skip(?:s|ped|ping)", "climb": "climb\\w*",
	"dig": "digs?|dug|digging|bur(?:y|ies|ied)|build(?:s|ing)?|built|plant(?:s|ed)", "hide": "hid(?:e|es|den|ing)?|hides|afraid|frightened|scared|crouch\\w*",
	"tumble": "f[ae]ll(?:s|ing)?|tumbl\\w*|trip(?:s|ped)|stumbl\\w*|roll(?:s|ed|ing)|dropp\\w*|dies|drown\\w*",
	"spin": "danc(?:e|es|ed|ing)|spin(?:s|ning)?|spun|twirl\\w*|whirl\\w*|turn(?:s|ed|ing) (?:around|into)|transform\\w*|circl(?:e|es|ed|ing)",
	"sing": "s[iau]ng(?:s|ing)?|call(?:s|ed) (?:out|to)|cr(?:y|ies|ied|ying)|shout\\w*|howl\\w*|roar\\w*|laugh\\w*|answer(?:s|ed)|beg(?:s|ged)|boast\\w*|mock\\w*|ridicul\\w*|prais\\w*|flatter\\w*",
	"erupt": "blow(?:s|ing)?|blew|huff\\w*|puff\\w*|burst(?:s|ing)?|explod\\w*", "shake": "shak(?:e|es|ing)|shook|trembl\\w*|shiver\\w*",
	"stalk": "watch(?:es|ed|ing)?|hunt(?:s|ed|ing)?|creep(?:s|ing)?|crept|spies|spied|looks? for|search(?:es|ed|ing)?|steal(?:s|ing)?|stole|s(?:ees|aw)|trick\\w*|challeng\\w*",
	"stomp": "march\\w*|stamp(?:s|ed|ing)|attack\\w*|fight(?:s|ing)?|fought|knock\\w*|kick\\w*", "grow": "gr(?:ow|ows|ew|owing)|ris(?:es|ing)|rose|wakes?|woke|awak\\w*",
	"wave": "gives?|gave|offer(?:s|ed)|greet\\w*|meets?|met|thank(?:s|ed)|invit\\w*|wins?|won|celebrat\\w*", "crawl": "crawl\\w*|slow(?:ly)?|plod\\w*",
	"shine": "shin(?:es|ing)|shone|glow(?:s|ed|ing)|sparkl\\w*", "pour": "pour(?:s|ed|ing)|drink(?:s|ing)?|drank|eats?|ate|eaten|eating|swallow(?:s|ed)",
	"float": "float(?:s|ed|ing)|drift(?:s|ed|ing)|sail(?:s|ed|ing)",
}

## People in stories. Here they are what they wear or carry.
const PEOPLE := {
	"king": "crown", "queen": "crown", "prince": "crown", "princess": "dress", "fairy": "butterfly", "witch": "hat", "wizard": "hat", "sorcerer": "hat", "magician": "hat",
	"knight": "robot", "soldier": "drum", "giant": "statue", "troll": "rock", "ogre": "rock", "ghost": "cloud", "clown": "mask", "monster": "beast", "mermaid": "fish", "angel": "star",
	"hunter": "horn", "fisherman": "sailboat", "farmer": "basket", "shepherd": "sheep", "sailor": "anchor", "dwarf": "hammer", "elf": "leaf", "gnome": "mushroom", "goblin": "frog", "phoenix": "flame",
	"griffin": "bird", "serpent": "snake", "sphinx": "statue", "miller": "windmill", "baker": "bread", "cobbler": "shoe", "wind": "cloud",
}

## Every play anyone here has come across: title -> play.
static var known := {}

static var _tells: RegEx
static var _deeds := {}


## A play if the page tells something that can be played, otherwise {}.
static func from_text(title: String, about: String, text: String, address := "") -> Dictionary:
	if _tells == null:
		_tells = RegEx.create_from_string(TELLS)
		for what: String in DEEDS:
			_deeds[what] = RegEx.create_from_string("(?i)\\b(?:%s)\\b" % DEEDS[what])
	var clean := Gate.plain(text)
	if not _tells.search(title + " " + about + " " + Gate.first_sentence(clean)):
		return {}
	Reader._begin()
	var lines: Array = Reader.sentences(clean)
	# The part of the page where the most happens is where it's told. Everything around that is about the story.
	var told := lines.map(func(l: String) -> Array: return _scenes_in(l) if Gate.kind_words(l) else [])
	var best := 0
	var most := 0.0
	for i in told.size():
		var here := 0.0
		for k in range(i, mini(i + 9, told.size())):
			here += minf(told[k].size(), 2.0)
		if here > most:
			most = here
			best = i
	var scenes := []
	var who := ""
	for k in range(best, mini(best + 14, told.size())):
		for scene: Array in told[k]:
			who = scene[0] if scene[0] != "" else who
			if who != "" and scenes.size() < LONGEST and (scenes.is_empty() or scenes[-1].as != who or scenes[-1].do != scene[1]):
				scenes.append({"as": who, "do": scene[1]})
	var play := {"title": title.left(60), "scenes": scenes, "from": address}
	return play if is_a_play(play) else {}


## What happens in one sentence: [[who, does], ...]. Nobody named: "" for whoever it was about before.
static func _scenes_in(line: String) -> Array:
	var out := []
	var who := ""
	for bit in line.replace(";", ",").replace(" and ", ", and ").replace(" but ", ", but ").replace(" while ", ", while ").split(","):
		var found := _who_in(bit)
		if not found.is_empty():
			who = found[0]
		var does := _what_in(bit.substr(found[1]) if not found.is_empty() else bit)
		if does != "" and (out.is_empty() or out[-1] != [who, does]):
			out.append([who, does])
	return out


## Enough happens in it.
static func is_a_play(p: Dictionary) -> bool:
	var who := {}
	var does := {}
	for s: Dictionary in p.scenes:
		who[s.as] = true
		does[s.do] = true
	return p.scenes.size() >= 3 and does.size() >= 2 and who.size() + does.size() >= 4


## The first thing in a sentence it could be: [its name, where the sentence goes on].
static func _who_in(line: String) -> Array:
	var at := 0
	for word in line.split(" "):
		var low := word.to_lower().rstrip(".,;:!?\"')").lstrip("\"'(")
		for one: String in [low, Reader._one(low)]:
			if one.length() > 2 and _is_somebody(one):
				return [one, at + word.length()]
		at += word.length() + 1
	return []


## Somebody who could be in a story. Things can be, too, if it knows them already.
static func _is_somebody(name: String) -> bool:
	if PEOPLE.has(name):
		return true
	if not Reader._nouns.has(name):
		return Cards.can_make(name)
	var row: PackedStringArray = Reader._nouns[name].split("|")
	return row[1] in ["animal", "animals", "wild", "sea", "sky", "small", "farm", "pets", "birds", "old", "night"] or row[0] in Reader.ALIVE or Reader.kind_of(row[0])[1] in ["fur", "feather"]


static func _what_in(line: String) -> String:
	var first := ""
	var where := 1 << 20
	for what: String in _deeds:
		var m: RegExMatch = _deeds[what].search(line)
		if m and m.get_start() < where:
			var before := line.substr(maxi(m.get_start() - 16, 0), mini(16, m.get_start())).to_lower()
			if not before.contains("not ") and not before.contains("n't") and not before.contains("never"):
				where = m.get_start()
				first = what
	return first


## It can be all of these from now on.
static func learn(p: Dictionary) -> bool:
	if not is_sound(p):
		return false
	for s: Dictionary in p.scenes:
		if not get_to_know(s.as):
			return false
	known[p.title] = p
	if known.size() > KEPT:
		known.erase(known.keys()[0])
	return true


## Somebody or something it only knows by its word so far. False if it can't picture that at all.
static func get_to_know(name: String) -> bool:
	if Cards.can_make(name):
		return true
	Reader._begin()
	var body: PackedStringArray = Reader._nouns.get(name, PEOPLE.get(name, "") + "|odd").split("|")
	if body.size() < 2 or not BodyPlans.has(body[0]):
		return false
	var card := Reader.card(name.capitalize(), body[0], [body[1]], "", "")
	card.name = name
	if not Cards.is_sound(card):
		return false
	Cards.learn(card)
	return true


## Everything in a sentence it can picture, each once.
static func things_in(words: String) -> Array:
	Reader._begin()
	var out := []
	for word in words.split(" ", false):
		var low := word.to_lower().rstrip(".,;:!?\"')").lstrip("\"'(")
		for one: String in [low, Reader._one(low)]:
			if one.length() > 2 and not out.has(one) and (PEOPLE.has(one) or Reader._nouns.has(one) or Cards.can_make(one)):
				if get_to_know(one) and Vision.can_be_used(one):
					out.append(one)
				break
	return out


static func is_sound(p: Variant) -> bool:
	if not p is Dictionary or not p.get("title") is String or p.title == "" or p.title.length() > 80 or not p.get("scenes") is Array or not p.get("from", "") is String:
		return false
	if p.scenes.size() < 2 or p.scenes.size() > LONGEST:
		return false
	return p.scenes.all(func(s: Variant) -> bool: return s is Dictionary and s.get("as") is String and s.as.length() < 60 and Acting.DOING.has(s.get("do")))


static func from_data(data: Variant) -> void:
	known = {}
	if data is Dictionary:
		for title: Variant in data:
			if title is String and is_sound(data[title]) and data[title].title == title:
				known[title] = data[title]


## Two things on its mind meet, and something comes of it.
static func made_up(one: String, two: String, rng: RandomNumberGenerator) -> Dictionary:
	var ways := Acting.DOING.keys()
	var usual := func(name: String) -> String:
		var does: Array = Cards.of(name).get("doing", [])
		return does[0] if not does.is_empty() and Acting.DOING.has(does[0]) else ways[rng.randi() % ways.size()]
	var scenes := [{"as": one, "do": usual.call(one)}, {"as": two, "do": usual.call(two)}]
	var both := Vision.learn({"base": one, "with": two, "how": "half and half"}) if rng.randf() < 0.5 else ""
	if both != "":
		scenes += [{"as": one, "do": "shake"}, {"as": both, "do": "grow"}, {"as": both, "do": ways[rng.randi() % ways.size()]}]
		return {"title": "How %s became %s" % [Cards.the(one), Cards.a(two)], "scenes": scenes, "from": ""}
	# Each does what the other did.
	scenes += [{"as": one, "do": scenes[1].do}, {"as": two, "do": scenes[0].do}, {"as": one, "do": ["rest", "hop", "spin", "hide"][rng.randi() % 4]}]
	return {"title": "%s and %s" % [Senses._first(Cards.the(one)), Cards.the(two)], "scenes": scenes, "from": ""}


## In a few words.
static func cast(p: Dictionary) -> String:
	var who := []
	for s: Dictionary in p.scenes:
		if not who.has(Cards.the(s.as)):
			who.append(Cards.the(s.as))
	return ", ".join(PackedStringArray(who.slice(0, -1))) + " and " + who[-1] if who.size() > 1 else who[0]
