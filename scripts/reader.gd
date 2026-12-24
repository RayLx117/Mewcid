class_name Reader
extends RefCounted
## Turns what an article says into an understanding card, see cards.gd. No AI: it looks for words
## that say what a thing is, what it does, how big it is and what color. It is sometimes wrong,
## the way a cat would be.

## Kinds of plans: [plans, usual colors, what they do anyway, what else they might do].
const KINDS := [
	["beast bear dog", "fur", "walk", "run climb dig stalk rest swim crawl hide"],
	["cat", "fur", "stalk", "run climb rest hide"],
	["horse deer cow giraffe pig sheep", "fur", "walk", "run climb dig rest swim"],
	["elephant dinosaur", "stone", "stomp", "run swim rest"],
	["rabbit mouse", "fur", "hop", "run dig hide climb rest swim"],
	["bat", "fur", "flutter", "fly rest hide"],
	["ape", "fur", "climb", "walk run sing rest"],
	["bird", "fur", "fly", "hop hover sing climb dig rest swim glide run"],
	["duck", "fur", "swim", "fly walk rest"],
	["penguin", "sea", "walk", "swim hop rest"],
	["flamingo", "fur", "stand", "walk fly"],
	["fish shark", "sea", "swim", "hide rest stalk glide shine"],
	["whale ray", "sea", "glide", "swim sing"],
	["seahorse", "sea", "float", "swim sway hide"],
	["snake worm", "plant", "slither", "climb swim dig hide rest"],
	["lizard crocodile", "plant", "crawl", "run climb swim rest hide stalk"],
	["turtle snail", "plant", "crawl", "swim hide rest dig"],
	["frog", "plant", "hop", "swim sing climb hide"],
	["insect beetle", "plant", "crawl", "fly hop dig hide sing shine"],
	["butterfly dragonfly", "sky", "flutter", "hover fly rest"],
	["spider", "fur", "scuttle", "hide hop climb stalk"],
	["crab", "sea", "scuttle", "hide swim dig"],
	["octopus jellyfish", "sea", "float", "swim hide glide shine"],
	["shell starfish coral", "sea", "rest", "crawl hide sway"],
	["tree conifer palm bush grass fern root leaf", "plant", "sway", "grow climb"],
	["flower cactus", "plant", "open", "sway grow"],
	["mushroom", "plant", "grow", "shine"],
	["fruit berries", "food", "tumble", "grow sway"],
	["long fruit", "food", "sway", "grow"],
	["bread cake", "food", "grow", "rest burn"],
	["bowl plate cheese", "food", "rest", "spin pour burn"],
	["cup bottle", "stone", "pour", "spin"],
	["house castle temple dome pyramid", "stone", "stand", "shine ring"],
	["tower skyscraper statue", "stone", "stand", "ring sway shine"],
	["bridge", "stone", "stand", "sway open"],
	["windmill wheel", "cloth", "spin", "tumble"],
	["tent umbrella", "cloth", "open", "sway"],
	["door box book", "cloth", "open", "shine"],
	["car truck", "metal", "drive", "chug"],
	["train", "metal", "chug", "drive"],
	["bicycle", "metal", "drive", "tumble"],
	["ship sailboat", "sea", "float", "flow"],
	["plane", "metal", "fly", "glide"],
	["helicopter", "metal", "hover", "spin fly"],
	["rocket comet", "sky", "launch", "fly glide"],
	["balloon kite cloud", "sky", "float", "fly"],
	["chair table", "stone", "rest", "sway"],
	["clock", "metal", "tick", "ring"],
	["lamp candle flame", "food", "burn", "shine sway"],
	["basket hat shoe shirt dress mask crown", "cloth", "wave", "walk spin shine"],
	["guitar piano horn", "cloth", "sing", "ring"],
	["drum", "cloth", "stomp", "ring"],
	["hammer spoon key anchor", "metal", "stomp", "spin ring"],
	["machine robot", "metal", "walk", "spin shake chug tick"],
	["telescope camera screen board painting", "metal", "shine", "stand"],
	["ball", "cloth", "tumble", "hop spin"],
	["blocks", "cloth", "stomp", "tumble"],
	["planet ringed planet galaxy spiral", "sky", "spin", "glide shine"],
	["moon sun star", "sky", "shine", "spin burn glide"],
	["mountain rock crystal island", "stone", "stand", "erupt shine grow tumble"],
	["volcano", "stone", "erupt", "rest burn"],
	["wave", "sea", "flow", "tumble"],
	["lightning", "sky", "shake", "launch shine"],
	["drop", "sea", "flow", "tumble shine"],
	["heart", "cloth", "hop", "shine"],
	["idea knot", "idea", "wave", "spin shine float shake sway ring flow"],
]

## The ones out there that somebody could meet.
const OUT_THERE := ["beast", "bear", "dog", "cat", "horse", "deer", "cow", "giraffe", "pig", "sheep", "elephant", "rabbit", "mouse", "bat", "ape", "bird", "owl", "duck", "penguin", "flamingo", "fish", "shark", "whale", "ray", "seahorse",
	"snake", "worm", "lizard", "crocodile", "turtle", "snail", "frog", "insect", "beetle", "butterfly", "dragonfly", "spider", "crab", "octopus", "jellyfish", "shell", "starfish", "coral",
	"tree", "conifer", "palm", "bush", "grass", "fern", "flower", "cactus", "mushroom"]

## Words for doing. The first group in brackets is what is looked for.
const DOES := {
	"swim": "swim(?:s|ming|mer)?|aquatic", "glide": "glid(?:e|es|ing|er)|soar\\w*", "fly": "fl(?:y|ies|ying|ight)\\b",
	"flutter": "flutter\\w*", "hover": "hover\\w*", "crawl": "crawl\\w*|creep\\w*", "scuttle": "scuttl\\w*|sideways",
	"slither": "slither\\w*|coil\\w*", "hop": "hop(?:s|ping)?\\b|jump\\w*|leap\\w*|bounc\\w*", "run": "run(?:s|ning)\\b|fast(?:est)?\\b|sprint\\w*|gallop\\w*",
	"stomp": "stomp\\w*|heavy|pound\\w*", "climb": "climb\\w*|arboreal", "dig": "dig(?:s|ging)?\\b|burrow\\w*",
	"stalk": "stalk\\w*|hunt\\w*|prey(?:s|ing)? on|ambush\\w*|nocturnal", "rest": "sleep\\w*|hibernat\\w*|slow(?:ly|est)?\\b|sedentary",
	"hide": "hid(?:e|es|ing|den)\\b|camouflag\\w*|retract\\w*", "grow": "grow(?:s|ing)?\\b|ris(?:e|es|ing)\\b|sprout\\w*",
	"sway": "sway\\w*|swing\\w*|hang(?:s|ing)\\b", "spin": "spin\\w*|rotat\\w*|revolv\\w*|orbit\\w*|turns\\b|whirl\\w*",
	"tumble": "roll(?:s|ing)\\b|tumbl\\w*", "burn": "burn\\w*|flame\\w*|bak(?:ed|ing)\\b|fried|grilled", "erupt": "erupt\\w*|explo\\w*|burst\\w*",
	"float": "float\\w*|drift\\w*|buoy\\w*", "shine": "shin(?:e|es|ing|y)\\b|glow\\w*|bright\\w*|biolumin\\w*|lumin\\w*|sparkl\\w*", "ring": "bell\\w*|chim\\w*|ring(?:s|ing)\\b",
	"tick": "tick\\w*|pendulum", "pour": "pour\\w*", "sing": "sing(?:s|ing)?\\b|song\\w*|melod\\w*|chirp\\w*|call\\b", "drive": "driv(?:e|es|en|ing)\\b|wheel\\w*",
	"flow": "flow\\w*|stream\\w*", "launch": "launch\\w*", "shake": "shak\\w*|vibrat\\w*|trembl\\w*", "open": "open(?:s|ing)?\\b|unfold\\w*|bloom\\w*", "wave": "wav(?:e|es|ing)\\b|danc\\w*",
	"walk": "walk\\w*|wad(?:e|es|ing)\\b|terrestrial",
}

const COLORS := {
	"red": "c8483c", "scarlet": "d0402f", "crimson": "b03048", "orange": "e08038", "golden": "e2b04a", "gold": "e2b04a", "yellow": "ecd05c",
	"green": "5b9a54", "olive": "8c9450", "turquoise": "48b8ae", "teal": "3f8f92", "blue": "4a7cc8", "navy": "34508a", "purple": "8a5cb8",
	"violet": "9a6cc8", "lavender": "b8a0dc", "pink": "e88cac", "magenta": "c8549c", "brown": "8a5e42", "chestnut": "8c5038", "tan": "c8a070",
	"cream": "f0e2c0", "white": "ece6da", "snowy": "f0f0f0", "silver": "b8c2cc", "silvery": "b8c2cc", "grey": "8c929c", "gray": "8c929c",
	"black": "3a3848", "copper": "c07848", "bronze": "a87848", "ivory": "f0e8d4",
}
const BIG := "giant|huge|largest|biggest|enormous|massive|tallest|heaviest"
const SMALL := "tiny|smallest|miniature|dwarf|pygmy|small|little"

const ALIVE := ["fish", "shark", "whale", "ray", "seahorse", "octopus", "jellyfish", "crab", "shell", "starfish", "coral", "duck", "penguin", "butterfly", "dragonfly", "elephant", "dinosaur"]

## What kind of thing a description talks about: noun -> "plan|tags". Names of things the cat
## already knows are looked up too, so "breed of cat" needs no entry.
const NOUNS := {
	"dog": "dog|farm", "cat": "cat|home", "owl": "owl|woods", "horse": "horse|farm", "cattle": "cow|farm", "cow": "cow|farm", "goat": "sheep|farm", "sheep": "sheep|farm", "pig": "pig|farm", "rabbit": "rabbit|small", "bear": "bear|wild", "deer": "deer|wild",
	"snake": "snake|wild", "lizard": "lizard|wild", "turtle": "turtle|sea", "tortoise": "turtle|wild", "frog": "frog|woods", "toad": "frog|woods", "spider": "spider|small", "beetle": "beetle|small", "butterfly": "butterfly|garden", "dragonfly": "dragonfly|small", "shark": "shark|sea", "whale": "whale|sea", "dolphin": "whale|sea", "duck": "duck|farm", "penguin": "penguin|sea", "crab": "crab|sea", "snail": "snail|small", "octopus": "octopus|sea", "squid": "octopus|sea", "jellyfish": "jellyfish|sea", "starfish": "starfish|sea", "tree": "tree|woods", "conifer": "conifer|woods", "palm": "palm|wild", "flower": "flower|garden", "fern": "fern|woods", "mushroom": "mushroom|woods", "cactus": "cactus|garden", "elephant": "elephant|wild", "monkey": "ape|woods", "lemur": "ape|woods", "mouse": "mouse|small", "squirrel": "mouse|woods",
	"bird": "bird|sky", "songbird": "bird|sky", "raptor": "bird|sky", "seabird": "bird|sea", "waterfowl": "duck|farm", "parrot": "bird|sky",
	"fish": "fish|sea", "cichlid": "fish|sea", "catfish": "fish|sea", "cetacean": "whale|sea", "mammal": "beast|wild", "marsupial": "rabbit|wild",
	"rodent": "mouse|small", "primate": "ape|woods", "carnivore": "beast|wild", "antelope": "deer|wild", "canine": "dog|wild", "feline": "cat|wild",
	"reptile": "lizard|wild", "gecko": "lizard|wild", "amphibian": "frog|woods", "salamander": "lizard|woods", "insect": "insect|small", "ant": "insect|small",
	"fly": "insect|small", "bee": "insect|garden", "wasp": "insect|garden", "cricket": "insect|small", "moth": "butterfly|night", "arachnid": "spider|small",
	"crustacean": "crab|sea", "mollusc": "shell|sea", "mollusk": "shell|sea", "gastropod": "snail|small", "bivalve": "shell|sea", "cephalopod": "octopus|sea",
	"cnidarian": "jellyfish|sea", "coral": "coral|sea", "sponge": "coral|sea", "fungus": "mushroom|woods", "fungi": "mushroom|woods", "lichen": "coral|woods",
	"plant": "bush|garden", "plants": "bush|garden", "flowering": "flower|garden", "shrub": "bush|garden", "herb": "bush|garden", "succulent": "cactus|garden",
	"orchid": "flower|garden", "grass": "grass|wild", "vegetable": "root|kitchen", "fruit": "fruit|kitchen", "cultivar": "flower|garden", "moss": "grass|woods",
	"mountain": "mountain|stone", "hill": "mountain|stone", "peak": "mountain|stone", "volcano": "volcano|stone", "island": "island|sea", "islet": "island|sea",
	"river": "wave|wild", "stream": "wave|wild", "waterfall": "wave|wild", "lake": "drop|wild", "bay": "wave|sea", "cave": "rock|stone", "canyon": "rock|stone",
	"glacier": "crystal|wild", "desert": "wave|wild", "beach": "wave|sea", "forest": "tree|woods", "mineral": "crystal|stone", "gemstone": "crystal|stone",
	"asteroid": "rock|sky", "crater": "rock|sky", "constellation": "star|night", "nebula": "galaxy|sky", "star": "star|night", "exoplanet": "planet|sky", "moon": "moon|night", "galaxy": "galaxy|sky",
	"dish": "bowl|kitchen", "soup": "bowl|kitchen", "stew": "bowl|kitchen", "salad": "bowl|kitchen", "noodle": "bowl|kitchen", "noodles": "bowl|kitchen", "pastry": "cake|kitchen", "dessert": "cake|kitchen",
	"cake": "cake|kitchen", "cookie": "plate|kitchen", "biscuit": "plate|kitchen", "pancake": "plate|kitchen", "flatbread": "plate|kitchen", "bread": "bread|kitchen", "sandwich": "bread|kitchen", "cheese": "cheese|kitchen",
	"confectionery": "berries|kitchen", "candy": "berries|kitchen", "drink": "cup|kitchen", "beverage": "cup|kitchen", "tea": "cup|kitchen", "sauce": "bowl|kitchen",
	"tower": "tower|town", "castle": "castle|old", "fort": "castle|old", "fortress": "castle|old", "palace": "castle|old", "lighthouse": "lighthouse|sea", "bridge": "bridge|roads", "house": "house|town",
	"cottage": "house|town", "mansion": "house|town", "museum": "temple|town", "temple": "temple|old", "pyramid": "pyramid|old", "dam": "bridge|roads", "windmill": "windmill|farm", "barn": "house|farm",
	"instrument": "guitar|music", "lute": "guitar|music", "flute": "horn|music", "dance": "spiral|music", "drum": "drum|music",
	"car": "car|roads", "automobile": "car|roads", "locomotive": "train|roads", "tram": "train|roads", "aircraft": "plane|sky", "airplane": "plane|sky", "airliner": "plane|sky", "glider": "plane|sky", "helicopter": "helicopter|sky",
	"boat": "sailboat|sea", "sailboat": "sailboat|sea", "yacht": "sailboat|sea", "ship": "ship|sea", "ferry": "ship|sea", "canoe": "boat|sea", "bicycle": "bicycle|roads", "motorcycle": "bicycle|roads", "spacecraft": "rocket|sky", "satellite": "rocket|sky", "telescope": "telescope|sky",
	"hat": "hat|cloth", "garment": "shirt|cloth", "dress": "dress|cloth", "footwear": "shoe|cloth", "shoe": "shoe|cloth", "textile": "shirt|cloth", "fabric": "shirt|cloth", "toy": "blocks|games", "puzzle": "blocks|games", "game": "board|games", "chair": "chair|home",
	"furniture": "table|home", "lamp": "lamp|home", "clock": "clock|home", "vase": "bottle|home", "tool": "hammer|home", "utensil": "spoon|kitchen", "sculpture": "statue|old", "statue": "statue|old", "painting": "painting|drawings",
	"dinosaur": "dinosaur|old", "color": "idea|odd", "colour": "idea|odd", "phenomenon": "idea|odd", "polyhedron": "crystal|odd", "curve": "spiral|odd", "knot": "knot|odd", "holiday": "candle|odd", "festival": "balloon|odd",
}

## More words for the same bodies. Every body also goes by its own name.
const ALSO := {
	"dog|wild": "wolf fox jackal coyote hyena dingo",
	"beast|wild": "lion tiger leopard panther jaguar cheetah lynx puma raccoon badger skunk hedgehog porcupine anteater armadillo wombat hippopotamus hippo rhinoceros rhino boar",
	"bear|wild": "panda koala",
	"mouse|small": "rat mole shrew vole gerbil",
	"rabbit|wild": "hare kangaroo wallaby jerboa",
	"dog|woods": "weasel ferret otter beaver mongoose stoat",
	"horse|farm": "donkey mule camel llama alpaca pony foal zebra unicorn",
	"cow|farm": "ox bull bison buffalo yak calf",
	"deer|wild": "stag moose reindeer gazelle elk caribou",
	"sheep|farm": "lamb ram ibex",
	"cat|home": "kitten",
	"dog|home": "puppy",
	"duck|sea": "swan goose mallard",
	"flamingo|sea": "heron stork egret ibis",
	"bird|wild": "peacock turkey pheasant ostrich emu cuckoo nightingale lark blackbird jay",
	"lizard|wild": "chameleon newt dragon",
	"crocodile|wild": "alligator caiman",
	"insect|small": "mosquito midge",
	"fish|sea": "eel piranha",
	"octopus|sea": "kraken",
	"bottle|home": "jar jug pot ceramic amphora urn flask carafe perfume honey jam ink",
	"bowl|kitchen": "ramen porridge curry casserole pasta spaghetti risotto cereal stockpot cauldron",
	"cup|kitchen": "mug teacup coffee cocoa lemonade juice smoothie milkshake goblet",
	"cake|kitchen": "pie tart muffin cupcake brownie pudding macaron meringue cheesecake doughnut",
	"plate|kitchen": "pizza waffle tortilla crepe omelette cracker sushi",
	"bread|kitchen": "loaf bun baguette bagel dough toast croissant pretzel sourdough",
	"fruit|kitchen": "apple pear peach plum orange lemon lime tomato cherry apricot mango melon watermelon pumpkin coconut avocado pomegranate nut acorn walnut chestnut seed egg",
	"berries|kitchen": "berry grape strawberry blueberry raspberry blackberry currant chocolate marshmallow lollipop bead marble",
	"long fruit|kitchen": "banana cucumber zucchini eggplant chili chilli pepper",
	"root|kitchen": "carrot radish turnip beet beetroot onion garlic potato parsnip ginger leek",
	"flower|garden": "tulip rose daisy lily sunflower daffodil poppy iris lavender dahlia peony lotus violet carnation bluebell snowdrop dandelion marigold magnolia bouquet blossom",
	"bush|garden": "basil mint thyme rosemary parsley lettuce cabbage hedge topiary seedling bean pea",
	"tree|woods": "bonsai oak birch maple willow beech sapling orchard cedar olive",
	"conifer|woods": "pine spruce fir larch",
	"leaf|woods": "fig kale spinach clover feather bookmark",
	"grass|wild": "wheat rice barley corn maize bamboo reed straw hay seaweed",
	"insect|garden": "honeybee bumblebee ladybug ladybird firefly grasshopper locust mantis cicada",
	"bird|sky": "sparrow robin finch crow raven magpie pigeon dove kingfisher hummingbird swallow woodpecker eagle hawk falcon gull canary chicken hen rooster chick crane",
	"rock|stone": "pebble boulder fossil brick clay geode meteorite",
	"crystal|stone": "quartz amethyst diamond ruby emerald sapphire ice icicle salt sugar gem jewel prism",
	"shirt|cloth": "sweater jumper cardigan jacket coat kimono sock scarf mitten glove quilt blanket tapestry rug carpet yarn wool",
	"hat|cloth": "cap beanie bonnet helmet beret",
	"shoe|cloth": "boot sandal sneaker slipper clog",
	"basket|home": "nest wicker beehive hive",
	"box|home": "chest crate drawer cabinet suitcase parcel terrarium aquarium vivarium",
	"ball|games": "globe football basketball baseball marionette sphere bauble ornament",
	"painting|drawings": "stamp postcard photograph print poster mosaic drawing map portrait",
	"book|home": "notebook diary scrapbook zine encyclopedia dictionary",
	"statue|old": "figurine doll puppet carving snowman scarecrow gargoyle",
	"board|games": "chess checkers backgammon scrabble",
	"blocks|games": "lego domino brickwork dice",
	"plane|sky": "biplane airship seaplane",
	"horn|music": "trumpet trombone whistle recorder clarinet saxophone ocarina bugle",
	"guitar|music": "violin cello ukulele banjo harp mandolin sitar kalimba zither",
	"drum|music": "tambourine cymbal gong xylophone bongo",
	"piano|music": "harpsichord organ accordion",
	"key|home": "lock padlock",
	"spoon|kitchen": "fork ladle whisk spatula chopstick",
	"hammer|home": "axe chisel mallet screwdriver wrench trowel spade shovel rake",
	"machine|home": "engine loom typewriter gramophone clockwork automaton computer",
	"wheel|roads": "cog gear carousel",
	"train|roads": "railway railroad tramway metro monorail",
	"truck|roads": "lorry van bus tractor bulldozer",
	"clock|home": "watch sundial hourglass metronome",
	"lamp|home": "lantern chandelier",
	"candle|home": "wax incense torch",
	"balloon|sky": "bubble",
	"tent|wild": "yurt tipi igloo hut",
	"bridge|roads": "aqueduct viaduct pier",
	"wave|sea": "tsunami tide",
	"jellyfish|sea": "anemone",
	"starfish|sea": "urchin",
	"shell|sea": "clam oyster nautilus ammonite scallop",
}

static var _does := {}
static var _colors: RegEx
static var _nouns := {}       # word -> "plan|tag"
static var _kinds := {}       # plan -> row of KINDS


static func _begin() -> void:
	if not _does.is_empty():
		return
	for what: String in DOES:
		_does[what] = RegEx.create_from_string("(?i)\\b(?:%s)" % DOES[what])
	_nouns = NOUNS.duplicate()
	for body: String in ALSO:
		for word: String in ALSO[body].split(" ", false):
			_nouns[word] = body
	var places := {}
	for body: String in _nouns.values():
		places.get_or_add(body.get_slice("|", 0), body)
	for plan: String in BodyPlans.PLANS:
		if not _nouns.has(plan) and not plan in ["ray", "screen", "key", "idea"]:
			_nouns[plan] = places.get(plan, plan + "|home")
	_colors = RegEx.create_from_string("(?i)\\b(%s)\\b" % "|".join(PackedStringArray(COLORS.keys())))
	for row: Array in KINDS:
		var left: String = " " + row[0] + " "
		for two: String in ["long fruit", "ringed planet"]:
			if left.contains(" " + two + " "):
				_kinds[two] = row
				left = left.replace(two + " ", "")
		for plan in left.split(" ", false):
			_kinds[plan] = row


static func kind_of(plan: String) -> Array:
	_begin()
	return _kinds.get(plan, KINDS[-1])


## ["plan", ["tags"]] for a description such as "Species of owl", or an empty plan.
static func plan_for(title: String, description: String) -> Array:
	_begin()
	# A name of one word says it best: "Octopus", whatever order of molluscs that is.
	var named := title.to_lower().get_slice(" (", 0)
	if not named.contains(" "):
		for word: String in [named, _one(named)]:
			if _nouns.has(word):
				return [_nouns[word].get_slice("|", 0), [_nouns[word].get_slice("|", 1)]]
	var words := description.to_lower().replace(",", " ").replace("-", " ").split(" ", false)
	# What comes first counts, except after "species of", "breed of", "type of" and so on.
	var stop := words.size()
	for i in words.size():
		if words[i] in ["in", "from", "by", "with", "for", "used", "that", "on", "at", "near", "located", "native", "found", "made", "based"]:
			stop = i
			break
	var of := words.find("of")
	var order: Array[int] = []
	if of >= 0 and of < stop and words[maxi(of - 1, 0)] in ["species", "genus", "family", "breed", "type", "kind", "variety", "order", "form", "group", "subspecies", "class", "style", "suborder", "tribe", "subfamily", "cultivar"]:
		for i in range(stop - 1, of, -1):
			order.append(i)
	for i in range((of if of >= 0 and of < stop else stop) - 1, -1, -1):
		order.append(i)
	if words.has("flowering") or words.has("flower"):
		return ["flower", ["garden"]]
	for i in order:
		for word: String in [words[i], _one(words[i])]:
			if _nouns.has(word):
				var row: PackedStringArray = _nouns[word].split("|")
				return [row[0], [row[1]]]
			var known := Cards.of(word)
			if known.has("plan"):
				return [known.plan, known.tags]
	# The words didn't help, but the name may: "candle", "spinning wheel".
	var last := named.get_slice(" ", named.get_slice_count(" ") - 1)
	for word: String in [last, _one(last)]:
		if _nouns.has(word):
			var row: PackedStringArray = _nouns[word].split("|")
			return [row[0], [row[1]]]
	return ["", []]


## What a single word looks like, or "".
static func plan_of_word(word: String) -> String:
	_begin()
	for w: String in [word, _one(word)]:
		if _nouns.has(w):
			return _nouns[w].get_slice("|", 0)
	return ""


static func _one(word: String) -> String:
	if word.ends_with("ies"):
		return word.left(-3) + "y"
	if word.ends_with("ves"):
		return word.left(-3) + "f"
	if word.ends_with("shes") or word.ends_with("ches") or word.ends_with("xes"):
		return word.left(-2)
	return word.left(-1) if word.ends_with("s") and not word.ends_with("ss") else word


## Everything about it that isn't its plan. text: the first part of the article.
static func card(title: String, plan: String, tags: Array, description: String, text: String) -> Dictionary:
	_begin()
	var clean := Gate.plain(text)
	var name := name_for(title, clean, plan)
	return {
		"name": name[0], "grammar": name[1], "title": title, "plan": plan, "tags": tags, "doing": doing(plan, clean),
		"colors": colors(plan, title + " " + title + " " + description + " " + clean.left(700), name[0].hash()),
		"stretch": stretch(plan, title + " " + clean.left(500), name[0].hash()), "fact": fact(clean, name[0]), "leads": [],
	}


## Its name in a sentence, and how to use it: c one of many, m a stuff, p a name of its own,
## t one of a kind, s more than one.
static func name_for(title: String, clean: String, plan := "") -> Array:
	var short := Gate.plain(title.get_slice(" (", 0))
	short = short.get_slice(", ", 0) if short.contains(", ") else short
	var low := short[0].to_lower() + short.substr(1)
	var start := clean.left(short.length() + 24)
	var the := start.begins_with("The ")
	# The article itself shows whether it's written small.
	var small := low == low.to_lower()
	if small and clean != "":
		var body := clean.substr(1)
		small = body.contains(low) or start.begins_with("A ") or start.begins_with("An ")
	if not small and low == low.to_lower() and clean.to_lower().begins_with(low) and Pastime._match("^.{0,80}?\\bis (?:an?|the) (?:[\\w-]+ ){0,2}(?:process|practice|act|art|activity|sport|method|hobby|craft|technique|pastime|making|skill|way|use|action|trade|game|science|study|phenomenon|\\w+ion)\\b").search(clean): # "Gardening is the process of ..."
		return [low, "m"]
	if not small and kind_of(plan)[1] in ["fur", "plant", "food", "metal"] or (not small and plan in ALIVE):
		return [short, "c"] # a Siamese cat, a Ferris wheel
	if not small and not (clean == "" and low == low.to_lower()):
		return [short.trim_prefix("The "), "t" if the or short.begins_with("The ") else "p"]
	var first := clean.get_slice(". ", 0)
	var verb := RegEx.create_from_string("(?i)^(?:The |An? )?%s(?:,[^,]*,| or [\\w ]+)? (is|are|was|were|refers)\\b" % _safe(short)).search(first)
	if start.begins_with("A ") or start.begins_with("An "):
		return [low, "c"]
	if verb and verb.get_string(1).to_lower() in ["are", "were"]:
		return [low, "s"]
	if the or plan in ["sun"]:
		return [low, "c"]
	if verb and verb.get_string(1).to_lower() == "is" and clean.to_lower().begins_with(low):
		return [low, "m" if not (plan in ALIVE or kind_of(plan)[1] in ["fur", "plant"]) or plan in ["grass"] else "c"]
	return [low, "s" if low.ends_with("s") and not low.ends_with("ss") and not low.ends_with("us") and not low.ends_with("is") else "c"]


static func _safe(text: String) -> String:
	var out := ""
	for letter in text:
		out += letter if letter.is_valid_identifier() or letter == " " or letter.is_valid_int() else "\\" + letter
	return out


## What it does: at most two things, the likeliest first.
static func doing(plan: String, clean: String) -> Array:
	var kind := kind_of(plan)
	var usual: String = kind[2]
	var might: PackedStringArray = kind[3].split(" ")
	var scores := {usual: 1.6}
	for what: String in might + PackedStringArray([usual]):
		var found := 0.0
		if not _does.has(what): # it stands, or shows itself; nothing to look for
			continue
		for m: RegExMatch in _does[what].search_all(clean.left(1500)):
			# "Cannot fly" is about not flying.
			var before := clean.substr(maxi(m.get_start() - 22, 0), mini(22, m.get_start())).to_lower()
			if before.contains("cannot") or before.contains("not ") or before.contains("n't") or before.contains("unable") or before.contains("rather than"):
				found -= 1.5
			else:
				found += 1.0 if m.get_start() > 220 else 1.5
		if clean.to_lower().contains("flightless") and what in ["fly", "hover", "glide"]:
			found = -9.0
		if found != 0.0:
			scores[what] = scores.get(what, 0.0) + clampf(found, -9.0, 3.5)
	var names := scores.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return scores[a] > scores[b])
	names = names.filter(func(n: String) -> bool: return scores[n] > 0.9)
	return names.slice(0, 2) if not names.is_empty() else ["stand"]


## Six colors: from color words if there are any, otherwise the usual ones, shifted a little.
static func colors(plan: String, text: String, seed_value: int) -> Array:
	_begin()
	var usual: Array = BodyPlans.COLORS[kind_of(plan)[1]].duplicate()
	var count := {}
	for m in _colors.search_all(text):
		var word := m.get_string(1).to_lower()
		count[word] = count.get(word, 0) + 1
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var turn := rng.randf_range(-0.05, 0.05)
	var light := rng.randf_range(-0.08, 0.08)
	var out: Array[Color] = []
	for hex: String in usual:
		var c := Color(hex)
		out.append(Color.from_hsv(fposmod(c.h + turn, 1.0), clampf(c.s * rng.randf_range(0.9, 1.25), 0.0, 1.0), clampf(c.v + light, 0.1, 1.0)))
	var named := count.keys()
	named.sort_custom(func(a: String, b: String) -> bool: return count[a] > count[b])
	if not named.is_empty():
		var main := Color(COLORS[named[0]])
		out[0] = main
		out[1] = Color(COLORS[named[1]]) if named.size() > 1 else main.lightened(0.22)
		out[3] = main.darkened(0.32)
		if named.size() > 2:
			out[4] = Color(COLORS[named[2]])
	return out.map(func(c: Color) -> String: return c.to_html(false))


static var _asked := {}

static func _match(pattern: String, text: String) -> RegExMatch:
	if not _asked.has(pattern):
		_asked[pattern] = RegEx.create_from_string(pattern)
	return _asked[pattern].search(text)


static func _figure(s: String) -> float:
	return float(s.replace(",", ""))


## [latitude, longitude] if the text says where on Earth something is.
static func place_in(text: String) -> Array:
	var hit := _match("(\\d{1,2})°\\s?(?:(\\d{1,2})[′'’]\\s?)?(?:([\\d.]+)[″\"”]\\s?)?([NS])[,;\\s]+(\\d{1,3})°\\s?(?:(\\d{1,2})[′'’]\\s?)?(?:([\\d.]+)[″\"”]\\s?)?([EW])", text)
	var out := []
	if hit:
		for i: int in [1, 5]:
			var v := float(hit.get_string(i)) + float(hit.get_string(i + 1)) / 60.0 + float(hit.get_string(i + 2)) / 3600.0
			out.append(-v if hit.get_string(i + 3) in ["S", "W"] else v)
	else:
		hit = _match("(\\d{1,2}\\.\\d+)°\\s?([NS])[,;\\s]+(\\d{1,3}\\.\\d+)°\\s?([EW])", text)
		if hit:
			out = [float(hit.get_string(1)) * (-1.0 if hit.get_string(2) == "S" else 1.0), float(hit.get_string(3)) * (-1.0 if hit.get_string(4) == "W" else 1.0)]
	return out if out.size() == 2 and absf(out[0]) <= 90.0 and absf(out[1]) <= 180.0 else []


const TONGUES := "Japanese|French|German|Spanish|Italian|Portuguese|Dutch|Swedish|Norwegian|Danish|Finnish|Icelandic|Welsh|Irish|Scottish Gaelic|Polish|Czech|Hungarian|Turkish|Hawaiian|Maori|M\u0101ori|Swahili|Latin|Old Norse|Old English|Indonesian|Malay|Filipino|Tagalog|Vietnamese|Greek|Russian|Hindi|Korean|Chinese|Arabic|Basque|Estonian|Quechua|Nahuatl|Zulu"

## What it is called somewhere else: ["neko", "Japanese"], or nothing.
static func word_elsewhere(text: String) -> Array:
	const WORD := "([A-Za-z\u00e0-\u024f][a-z\u00e0-\u024f' -]{1,19})"
	const OPEN := "[\"'\u201c\u2018]"
	const SHUT := "[\"'\u201d\u2019]"
	for pattern: String in [
			"(?:" + TONGUES + "): (?:[^\\x00-\\x7f]+[,;]? )?(?:romanized: )?" + OPEN + "?" + WORD + SHUT + "?[,;)\\]]",
			"(?:called|known as|named) (?:a |an |the )?" + OPEN + WORD + SHUT + " in (?:" + TONGUES + ")\\b",
			"from (?:the )?(?:" + TONGUES + ") (?:word |name )?" + OPEN + "?" + WORD + SHUT + "?,? (?:meaning|which means|for)\\b"]:
		var hit := _match(pattern, text.left(1500))
		if hit:
			var word := Gate.plain(hit.get_string(1)).strip_edges().to_lower()
			var tongue := _match(TONGUES, hit.get_string())
			if word.length() == hit.get_string(1).strip_edges().length() and word.length() >= 2 and not word.contains("  ") and word.count(" ") < 3 and Gate.kind_words(word) and not _match("^(?:the|a|an|and|or|of|in|is|was|for|word|name|meaning|language|people|art|style)\\b", word):
				return [word, tongue.get_string()]
	return []


## How long or tall something is, in metres, or 0.
static func length_in(text: String) -> float:
	const TO_METRES := {"mm": 0.001, "millimetre": 0.001, "millimeter": 0.001, "cm": 0.01, "centimetre": 0.01, "centimeter": 0.01, "m": 1.0, "metre": 1.0, "meter": 1.0, "ft": 0.3048, "feet": 0.3048, "foot": 0.3048, "in": 0.0254, "inch": 0.0254, "inche": 0.0254, "km": 1000.0, "kilometre": 1000.0, "kilometer": 1000.0}
	const UNIT := "(mm|millimet(?:re|er)s?|cm|centimet(?:re|er)s?|km|kilomet(?:re|er)s?|m|met(?:re|er)s?|ft|feet|foot|inches|inch)"
	const NUMBER := "(\\d[\\d,]*(?:\\.\\d+)?)"
	var hit := _match("(?i)" + NUMBER + "[ -]?" + UNIT + "(?: \\([^)]{1,40}\\))? (?:long|tall|high|in (?:total )?(?:body )?(?:length|height))\\b", text)
	if hit == null:
		hit = _match("(?i)\\b(?:length|height)s? (?:of|is|was|reaches|:)? ?(?:about |up to |around |approximately |over |between )?" + NUMBER + " ?" + UNIT + "\\b", text)
	if hit == null:
		return 0.0
	return _figure(hit.get_string(1)) * TO_METRES.get(hit.get_string(2).to_lower().trim_suffix("s"), 0.0)


## How hard it pulls things down there, in metres per second per second, or 0.
static func gravity_in(text: String) -> float:
	var hit := _match("(?i)gravity[^.\\n]{0,60}?(\\d+(?:\\.\\d+)?) ?(m/s|m s|g\\b|times)", text)
	if hit:
		var v := float(hit.get_string(1)) * (1.0 if hit.get_string(2).to_lower().begins_with("m") else 9.81)
		return v if v > 0.0 and v < 300.0 else 0.0
	hit = _match("(?i)(one[- ](?:sixth|third|half|tenth)|1/6|1/3|1/2|\\d+(?:\\.\\d+)?%)(?: of| as)?[^.\\n]{0,30}gravity", text)
	if hit == null:
		return 0.0
	var w := hit.get_string(1).to_lower().replace("-", " ")
	return 9.81 * ({"one sixth": 1.0 / 6.0, "1/6": 1.0 / 6.0, "one third": 1.0 / 3.0, "1/3": 1.0 / 3.0, "one half": 0.5, "1/2": 0.5, "one tenth": 0.1}.get(w, float(w.trim_suffix("%")) / 100.0))


## The first color a sentence names, or "".
static func color_named(text: String) -> String:
	_begin()
	var hit := _colors.search(text)
	return COLORS[hit.get_string(1).to_lower()] if hit else ""


## The six most telling colors of a picture.
static func colors_of_picture(picture: Image) -> Array:
	var small := picture.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	small.resize(40, 40, Image.INTERPOLATE_BILINEAR)
	var bins := {}
	for y in 40:
		for x in 40:
			var c := small.get_pixel(x, y)
			var from_middle := Vector2(x - 19.5, y - 19.5).length() / 28.0
			# Edges are mostly background, and so is plain white.
			var worth := (1.15 - from_middle) * (0.35 + c.s) * (0.12 if c.v > 0.93 and c.s < 0.08 else 1.0)
			var key := Vector3i(int(c.r * 5.99), int(c.g * 5.99), int(c.b * 5.99))
			if not bins.has(key):
				bins[key] = [Color(0, 0, 0), 0.0]
			bins[key][0] += c * worth
			bins[key][1] += worth
	var rows := bins.values()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var out: Array[Color] = []
	for near: float in [0.3, 0.16, 0.0]: # different ones first
		for row: Array in rows:
			var c: Color = row[0] / row[1]
			c.a = 1.0
			if out.size() < 6 and not out.any(func(o: Color) -> bool: return absf(o.r - c.r) + absf(o.g - c.g) + absf(o.b - c.b) <= near):
				out.append(c)
	while out.size() < 6:
		out.append(out[0].lightened(0.1 * out.size()) if not out.is_empty() else Color.GRAY)
	return out.map(func(c: Color) -> String: return c.to_html(false))


static func stretch(plan: String, text: String, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 7
	var out := Vector3(rng.randf_range(0.88, 1.1), rng.randf_range(0.88, 1.1), rng.randf_range(0.88, 1.1))
	var low := text.to_lower()
	if RegEx.create_from_string("\\b(?:%s)\\b" % BIG).search(low):
		out *= 1.14
	elif RegEx.create_from_string("\\b(?:%s)\\b" % SMALL).search(low):
		out *= 0.8
	if RegEx.create_from_string("\\b(?:tall|slender|narrow)\\b").search(low):
		out *= Vector3(0.88, 1.18, 0.88)
	elif RegEx.create_from_string("\\b(?:long|elongated)\\b").search(low):
		out *= Vector3(1.2, 0.92, 0.94)
	elif RegEx.create_from_string("\\b(?:flat|flattened|low|squat|wide|broad)\\b").search(low):
		out *= Vector3(1.08, 0.8, 1.1)
	return [snappedf(out.x, 0.01), snappedf(out.y, 0.01), snappedf(out.z, 0.01)]


static func sentences(clean: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var from := 0
	for m in RegEx.create_from_string("(?<![A-Z]|\\b(?:Mr|Dr|St|Mt|c|ca|sp|vs|No|approx|lit))[.!?] (?=[A-Z])").search_all(clean):
		out.append(clean.substr(from, m.get_start() + 1 - from).strip_edges())
		from = m.get_end()
	out.append(clean.substr(from).strip_edges())
	return out


## The one thing about it the cat would tell you.
static func fact(clean: String, name: String) -> String:
	var best := ""
	var top := 0.4
	var telling := RegEx.create_from_string("(?i)\\b(only|never|always|up to|more than|largest|smallest|oldest|longest|tallest|fastest|first|because|without|sleep\\w*|hundred\\w*|thousand\\w*|million\\w*|can|cannot|glow\\w*|sing\\w*|danc\\w*|named after|looks? like|resembl\\w*|every|once|secret\\w*|believed|unusual\\w*|unique\\w*|strange\\w*|instead|despite|eyes?|teeth|legs|heart|moon|dream\\w*|smell\\w*|sound\\w*|used to|children|friend\\w*|popular|famous|nickname\\w*)\\b")
	var stiff := RegEx.create_from_string("(?i)\\b(family|genus|species|subfamily|taxonom\\w*|conserv\\w*|populations?|carcass\\w*|classified|municipal\\w*|population|census|commercial\\w*|economic\\w*|industr\\w*|according|respectively|et al|defined|century|known as)\\b|\\d{4}")
	var lines := sentences(clean)
	for i in lines.size():
		var line := lines[i]
		if line.length() < 24 or line.length() > 105 or not line.ends_with(".") or not Gate.kind_words(line):
			continue
		if line.count(",") > 2 or line.contains(":") or line.begins_with("This ") or line.begins_with("These ") or line.begins_with("However") or line.begins_with("In addition") or line.begins_with("He ") or line.begins_with("She "):
			continue
		var score := 0.55 * minf(telling.search_all(line).size(), 3.0) - 0.45 * stiff.search_all(line).size() - absf(line.length() - 60.0) / 160.0
		score += 0.35 if i > 0 else -0.1
		if score > top:
			top = score
			best = line
	return best
