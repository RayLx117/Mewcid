class_name Something
extends RefCounted
## "Make something that flies." "Something cozy would be nice." You don't know what, only how it should be. This finds things
## that are like that, out of everything the shelf of models and the dictionary know, never the same one twice in a row.

## What you say, what such a thing is (see Kinds.of) and what the dictionary says about it.
const LIKE := [
	["fl(?:y|ies|ying)|wings?|in the air|floats?", "bird aircraft airplane butterfly insect heavier-than-air balloon kite helicopter", "\\b(?:flying|flies|wings|aircraft)\\b"],
	["glow\\w*|shin(?:e|es|ing|y)|light(?:s up)?|bright|lights?", "lamp lantern candle light star torch", "\\b(?:lamp|lantern|light)\\b"],
	["swims?|sea|ocean|underwater|water|beach\\w*", "fish whale shellfish boat ship mollusk turtle", "\\b(?:marine|aquatic|swimming|sea)\\b"],
	["(?:to |i can |you can |we can )?(?:sit|lie|sleep|nap)(?: down)?(?: on| in)?|seat", "seat chair sofa bench bed stool couch", "\\bseat\\b"],
	["scary|creepy|spooky|horror|haunted|evil|terrifying", "monster skeleton ghost spider bat dinosaur skull", "\\b(?:monster|frighten\\w*|demon|skeleton|bloodsucking|venomous)\\b"],
	["co[sz]y|comfy|comfortable|warm|soft|homey", "seat bed lamp pillow blanket stove fireplace teapot cushion", "\\b(?:cushion|warmth|fireplace)\\b"],
	["cute|sweet|adorable|fluffy|cuddly", "rabbit dog duck bear rodent penguin fox bird", "\\b(?:small furry|long-eared|young)\\b"],
	["tasty|yummy|delicious|(?:to |i can |we can )?eat|sweet|food|edible", "cake pastry fruit bread dessert dish candy", "\\b(?:baked|dessert|edible)\\b"],
	["(?:to )?drink", "drink beverage cup bottle", "\\bbeverage\\b"],
	["(?:to |i can |we can )?(?:drive|ride)(?: on| in)?|fast|speedy|wheels", "vehicle car motorcycle bicycle truck racer", "\\b(?:vehicle|wheeled)\\b"],
	["round", "ball fruit wheel globe balloon", "\\b(?:round|spherical|ball)\\b"],
	["tall|high|long|big|huge|giant|large|massive|enormous|gigantic", "whale elephant dinosaur ship tower tree lamp giraffe ladder structure", "\\btall\\b"],
	["(?:to |i can |we can )?play(?: with)?|fun|kids|toys?|playful", "toy ball game plaything puzzle", "\\b(?:toy|plaything)\\b"],
	["music\\w*|noise|noisy|loud|sounds?|plays music", "instrument drum guitar piano horn bell", "\\b(?:musical instrument|percussion)\\b"],
	["grows?|green|garden\\w*|smells(?: nice| good)?|natural?", "flower plant tree shrub herb", "\\b(?:flowers|leaves|blossoms|shrub)\\b"],
	["(?:to |i can )?wear|fashion\\w*|fancy", "hat clothing footwear headdress shoe crown jewelry", "\\b(?:garment|worn on)\\b"],
	["old|ancient|historic\\w*|antique", "dinosaur clock ship column armor", "\\b(?:extinct|ancient|medieval)\\b"],
	["dangerous|pointy|sharp|deadly|weapons?|badass|epic", "weapon sword knife shark dinosaur cactus ax", "\\b(?:weapon|blade|spines)\\b"],
	["magic\\w*|fantasy|fairy\\w*", "dragon unicorn wizard castle crown crystal", "\\b(?:mythical|legendary|magic)\\b"],
	["beautiful|pretty|elegant|gorgeous|romantic|lovely", "flower butterfly bird star vase", "\\b(?:showy|ornamental)\\b"],
	["space|spacey|futuristic|sci-?fi|technolog\\w*|high tech", "spacecraft robot rocket planet satellite star", "\\b(?:space|astronomical|robot)\\b"],
	["christmas\\w*|winter\\w*|cold|snowy|festive", "snowman sled candle penguin", "\\b(?:snow|christmas|ice)\\b"],
	["(?:is )?alive|animals?|living|moves?|with (?:legs|eyes|a face)", "animal mammal bird reptile", "\\b(?:mammal|animal)\\b"],
	["useful|helpful|handy|practical", "tool utensil container furniture", "\\b(?:tool|utensil)\\b"],
	["funny|silly|weird|strange|crazy|random|unusual|different|cool|nice|new|interesting|special|amazing|awesome|creative|unique|surprising|big|huge|giant|small|tiny|little|good|better", "", ""],
]

static var _last := PackedStringArray()


## How it should be, out of "make me something that flies": "that flies". "" if you didn't say, or it's something else.
static func asked(said: String) -> String:
	var hit := Pastime._match("(?i)\\b(?:something|anything|a thing|things?) ((?:really |very |super |kind of |a bit |all )*[a-z-]+(?: and (?:really |very )?[a-z-]+)?|(?:that|which|you|i|we) [a-z' ]{3,40}|to [a-z' ]{3,30}|with [a-z' ]{3,30})[?!. ]*$").search(said)
	return hit.get_string(1).strip_edges() if hit else ""


## A thing like that, or "". likes: what it's fond of. Of those it takes one if it fits.
static func like(how: String, likes: Array, rng: RandomNumberGenerator) -> String:
	how = how.to_lower()
	var row := []
	for r: Array in LIKE:
		if Pastime._match("(?i)\\b(?:" + r[0] + ")\\b").search(how):
			row = r
			break
	if row.is_empty():
		return ""
	if row[1] == "":
		return ""
	var could := []
	for l: String in likes:
		if _is(l, row):
			could.append(l)
	if could.is_empty() or rng.randf() < 0.6:
		ModelShelf._open()
		for i in 1400:
			var m: Array = ModelShelf._all[rng.randi() % ModelShelf._all.size()]
			var words: Array = m[4].filter(func(w: String) -> bool: return not ModelShelf._how.has(w))
			var name := " ".join(PackedStringArray(words.slice(-2 if words.size() == 2 else -1)))
			if name.length() < 3 or name.length() > 18 or _last.has(name) or Pastime._match("[^a-z ]").search(name) or not _is(name, row):
				continue
			could.append(name)
			if could.size() > 5:
				break
	could = could.filter(func(n: String) -> bool: return not _last.has(n) and not YourWords.is_rude(n))
	if could.is_empty():
		return ""
	var one: String = could[rng.randi() % could.size()]
	_last.append(one)
	_last = _last.slice(-12)
	return one


static func _is(name: String, row: Array) -> bool:
	var head := name.get_slice(" ", name.get_slice_count(" ") - 1)
	var kinds := Kinds.of(head).slice(0, 4)
	if row[0].begins_with("fl(?:y") and name.contains("penguin") or head in ["ostrich", "emu", "kiwi", "chicken", "pot", "toilet"]:
		return false
	for k: String in str(row[1]).split(" ", false):
		if k == head or kinds.has(k):
			return true
	return row[2] != "" and Pastime._match("(?i)" + row[2]).search(Takes.what_is(head).left(70)) != null


const COLOR := "(?:red|orange|yellow|green|blue|purple|violet|pink|brown|black|white|gray|gold|golden|silver|turquoise|teal|rainbow|colorful)"
