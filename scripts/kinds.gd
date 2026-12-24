class_name Kinds
extends RefCounted
## What kinds of thing a thing is, so that "that bird over there" can be the owl and "the thing you drink from" the teapot.
## It only helps to understand which one somebody means. What an owl is, they still have to find out by themselves.

const FILE := "res://data/kinds.txt"
## What some kinds have, and what one does with them: words somebody uses who doesn't know the name.
const HAS := {
	"handle": "teapot cup mug basket sword bag suitcase hammer pan umbrella pitcher jug bucket lantern axe knife spoon kettle", "spout": "teapot kettle fountain", "wings": "bird airplane plane butterfly bee dragon angel bat moth fly dragonfly insect owl",
	"wheels": "vehicle car cart bicycle truck train bus wagon tractor motorcycle skateboard", "legs": "animal chair table spider insect stool desk", "leaves": "plant tree flower bush palm", "branches": "tree bush coral", "trunk": "tree elephant palm",
	"light": "lamp lighthouse candle star sun lantern torch bulb", "roof": "house castle hut temple tower church barn pagoda", "windows": "house castle tower church ship", "petals": "flower rose tulip sunflower daisy lotus", "shell": "snail turtle tortoise egg clam crab",
	"spikes|thorns|prickles|spines": "cactus hedgehog porcupine urchin rose", "needles": "cactus hedgehog pine", "fins": "fish shark whale rocket dolphin", "tail": "animal fish whale kite comet", "sail": "sailboat ship boat windmill", "sails": "sailboat ship windmill", "horns": "bull goat ram deer dragon devil rhino", "strings": "guitar violin harp cello piano banjo",
	"keys": "piano keyboard typewriter accordion", "beak": "bird owl duck penguin parrot octopus", "ears": "animal rabbit cat fox", "feathers": "bird owl peacock", "scales": "fish snake dragon", "hat": "mushroom snowman wizard gnome", "cap": "mushroom bottle", "stem": "mushroom flower glass", "stairs": "stairs pyramid", "steps": "stairs pyramid ladder", "door": "house castle hut", "tentacles": "octopus squid jellyfish", "crown": "king queen", "blade": "sword knife axe windmill",
	"arms": "cactus person robot octopus chair", "flag": "castle ship", "string": "kite yoyo balloon",
}
const DOES := {
	"prickly|spiky|spikey|thorny|desert|stings?": "cactus hedgehog porcupine urchin", "hoots?|hoot hoot": "owl", "meows?|purrs?": "cat", "barks?|woof": "dog", "oceans?|sea|underwater|marine": "whale fish shark dolphin octopus squid jellyfish turtle seal ship boat lighthouse coral", "forest|woods": "mushroom tree owl bear fox deer", "furry|fluffy|cuddly": "cat dog bear rabbit fox owl", "slimy": "snail frog worm squid", "arctic|icy": "penguin seal snowman", "spins?|turns": "windmill wheel top fan", "roars?": "lion tiger bear dragon dinosaur", "breathes? fire": "dragon", "farm": "cow pig chicken horse sheep barn tractor windmill", "space": "rocket planet moon star satellite astronaut", "pirates?": "ship chest parrot", "kings?|queens?": "castle crown throne", "gard(?:en|ening)": "flower shovel gnome tree", "kitchen|cook(?:s|ing)?": "teapot kettle pan pot cup knife oven",
	"fl(?:y|ies|ying)": "bird airplane plane butterfly bee dragon bat balloon rocket kite owl helicopter", "swims?|swimming": "fish whale shark dolphin duck turtle", "floats?|sails?": "boat ship duck balloon", "drives?|driving": "car truck bus tractor", "grows?|growing": "plant tree flower mushroom cactus", "(?:drink|pour)s?": "teapot cup mug bottle glass jug", "tea|coffee": "teapot cup mug kettle",
	"sits?|sit on|sitting": "chair bench stool sofa throne", "tells? (?:the )?time": "clock watch sundial hourglass", "shin(?:es|e|ing)|glow(?:s|ing)?|lights? up": "lamp lighthouse candle star sun moon lantern", "eats?|eat|tasty": "food fruit cake bread pizza apple", "reads?|reading": "book", "cuts?": "knife sword axe saw scissors", "plays? music|makes? music": "instrument piano guitar drum violin bell",
	"ships?|the sea|sailors": "lighthouse anchor", "crawls?|slow": "snail turtle", "hunts?|at night": "owl bat moon", "opens?": "door box", "rings?": "bell phone", "bites?": "shark crocodile snake", "sleeps?": "bed cat", "wears?|on (?:your|my) head": "hat crown helmet",
}

## What people call things that they aren't, by the book.
const CALLED := {"fish": "whale dolphin shark seal squid octopus jellyfish starfish", "bug": "insect spider snail bee ant butterfly beetle worm centipede", "insect": "spider snail", "flower": "plant cactus", "plant": "cactus tree flower mushroom fern bush", "kitten": "cat", "puppy": "dog", "boat": "ship sailboat", "car": "vehicle truck bus", "building": "house tower castle lighthouse church windmill temple", "tower": "lighthouse castle",
	"dinosaur": "dragon lizard", "lizard": "dragon crocodile", "monster": "dragon octopus squid robot", "dog": "wolf fox", "cat": "lion tiger", "pot": "teapot kettle", "cup": "teapot mug glass", "ball": "globe moon planet", "guy": "person robot statue snowman gnome", "man": "person robot snowman gnome", "person": "robot statue snowman gnome", "horse": "unicorn donkey zebra", "rock": "stone crystal shell", "lamp": "lantern lighthouse candle", "seat": "chair bench stool throne", "food": "mushroom fruit bread cake", "veggie": "mushroom carrot", "vegetable": "mushroom", "toy": "robot kite balloon doll", "machine": "robot car clock", "sea animal": "whale", "creature": "animal"}

static var _of := {}


static func _open() -> void:
	Ahead.wait()
	if not _of.is_empty():
		return
	for line in FileAccess.get_file_as_string(FILE).split("\n", false):
		if not line.begins_with("#"):
			_of[line.get_slice(":", 0)] = line.get_slice(":", 1) if line.contains(":") else ""


## Something one could put on a table, or walk around.
static func is_a_thing(word: String) -> bool:
	_open()
	return _of.has(word) or _of.has(one(word))


static func one(word: String) -> String:
	_open()
	for end: Array in [["ies", "y"], ["ves", "f"], ["es", ""], ["s", ""]]:
		if word.ends_with(end[0]) and word.length() > 3 and _of.has(word.trim_suffix(end[0]) + end[1]):
			return word.trim_suffix(end[0]) + end[1]
	return word


static func of(name: String) -> PackedStringArray:
	_open()
	var last := one(name.get_slice(" ", name.get_slice_count(" ") - 1).to_lower())
	return str(_of.get(last, "")).split(",", false)


## Could somebody call that thing this? 1 is its name, less the further it is off, 0 is no.
static func fits(name: String, word: String) -> float:
	_open()
	word = one(word)
	if Abilities.is_a(name, word):
		return 1.0
	var kinds := of(name)
	var at := kinds.find(word)
	if at >= 0:
		return 0.8 - 0.04 * at
	if CALLED.has(word) and Array(str(CALLED[word]).split(" ")).any(func(w: String) -> bool: return w == name or name.ends_with(" " + w) or kinds.has(w)):
		return 0.55
	if word.length() > 2 and _of.has(word) and not of(word).is_empty(): # "that crow" is the owl if there's no other bird
		var its := of(word)
		if its.has(name):
			return 0.6
		for k in mini(kinds.size(), 2):
			if its.has(kinds[k]) and its.find(kinds[k]) < 2 and not kinds[k] in ["animal", "plant", "furniture", "creature", "beast", "flora", "mammal"]:
				return 0.4
	return 0.0


## A thing "with a handle", "that flies".
static func is_like(name: String, said: String) -> bool:
	for rows: Dictionary in [HAS, DOES]:
		for what: String in rows:
			if YourWords._has("\\b(?:%s)\\b" % what, said) == null or rows == HAS and YourWords._has("\\b(?:with|has|have|got|its|the)\\b.*\\b%s\\b" % what, said) == null:
				continue
			var some: PackedStringArray = str(rows[what]).split(" ")
			if some.has(name) or Array(name.split(" ")).any(func(w: String) -> bool: return some.has(w)) or Array(of(name)).any(func(k: String) -> bool: return some.has(k)):
				return true
	return false
