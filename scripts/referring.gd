class_name Referring
extends RefCounted
## Which thing you mean. Nobody has to know its name: "the pink one by the door", "that bird you made", "the pointy tall
## thing", "the biggest one", "bob". Everything that is said about it counts for or against each thing there is. If two fit
## equally well, it knows how to tell them apart, and asks.
##
## The same knowledge answers what you ask about a thing: what color, how big, who made it, why, when, what stands beside it.

const A_THING := "\\b(?:things?|ones?|sculptures?|statues?|figures?|figurines?|models?|pieces?|creations?|objects?|builds?|stuff|items?|thingy|thingies|thingamajig|contraptions?|decorations?|blocks?|toys?)\\b"
const A_PICTURE := "\\b(?:paintings?|drawings?|pictures?|canvas(?:es)?|artworks?|sketch(?:es)?|portraits?|art)\\b"
const POINTS := "\\b(?:this|that|these|those)\\b"
const OVER_THERE := "\\b(?:over there|there|up there|in front of (?:me|us|you)|i'?m (?:looking|pointing) at|right here|here)\\b"
const NEAR := "\\b(?:next to|beside|near|by|close to|at|against|behind|in front of|around|across from|under|on top of|on|left of|right of|between)\\b"
const MOST := {
	"big": "\\b(?:biggest|largest|hugest|most (?:huge|enormous|massive))\\b", "small": "\\b(?:smallest|tiniest|littlest)\\b", "tall": "\\b(?:tallest|highest)\\b", "low": "\\b(?:shortest|lowest|flattest)\\b", "new": "\\b(?:newest|latest|most recent|last)\\b",
	"old": "\\b(?:oldest|first|earliest)\\b", "loved": "\\b(?:favou?rite|best|prettiest|nicest|coolest|most (?:beautiful|loved))\\b", "unloved": "\\b(?:worst|ugliest|least favou?rite)\\b", "weird": "\\b(?:weirdest|strangest|craziest|oddest|funniest|silliest|wildest|scariest|creepiest|most (?:unusual|random|interesting))\\b", "hard": "\\b(?:hardest|trickiest|most (?:difficult|complicated)|longest to (?:make|build))\\b", "cute": "\\b(?:cutest|sweetest|softest|most adorable)\\b",
	"near": "\\b(?:nearest|closest)\\b", "far": "\\b(?:farthest|furthest)\\b",
}
const LOOKS := {
	"big": "\\b(?:big|bigger|huge|giant|large|larger|enormous|massive|gigantic)\\b", "small": "\\b(?:small|smaller|tiny|little|mini|teeny|baby)\\b", "tall": "\\b(?:tall|taller|high|higher)\\b", "flat": "\\b(?:flat|low|short|shorter)\\b", "long": "\\b(?:long|longer|wide)\\b", "thin": "\\b(?:thin|skinny|narrow)\\b",
	"round": "\\b(?:round|circular|ball|curvy|bubbly|roundish)\\b", "pointy": "\\b(?:pointy|spiky|sharp|pointed|spikey)\\b", "square": "\\b(?:square|boxy|blocky|cubic|box)\\b", "colorful": "\\b(?:colou?rful|rainbow|multicolou?red)\\b", "dark": "\\b(?:dark|darker)\\b", "bright": "\\b(?:bright|brighter|light|pale)\\b",
	"old": "\\b(?:old|older|ancient)\\b", "new": "\\b(?:new|newer|recent)\\b", "weird": "\\b(?:weird|strange|odd|funny|ugly)\\b",
}
const SAME_COLOR := {"red": ["red", "scarlet", "crimson", "pink", "maroon", "orange"], "orange": ["orange", "brown", "yellow", "red", "copper", "gold"], "yellow": ["yellow", "gold", "golden", "orange", "cream"], "green": ["green", "olive", "lime", "teal", "sea green"], "sea green": ["green", "teal", "turquoise", "cyan", "blue", "aqua"],
	"blue": ["blue", "navy", "cyan", "turquoise", "teal", "purple", "azure", "sky"], "purple": ["purple", "violet", "lavender", "lilac", "magenta", "pink", "blue"], "pink": ["pink", "magenta", "rose", "red", "purple", "salmon"], "brown": ["brown", "tan", "chestnut", "orange", "copper", "beige", "wooden"], "white": ["white", "cream", "ivory", "snowy", "beige", "gray", "silver"], "gray": ["gray", "grey", "silver", "silvery", "white", "black"], "black": ["black", "dark", "gray", "grey"]}
const COLOR_WORDS := "red|scarlet|crimson|maroon|orange|golden|gold|yellow|green|olive|lime|turquoise|teal|cyan|aqua|blue|navy|azure|purple|violet|lilac|lavender|pink|magenta|rose|salmon|brown|chestnut|tan|beige|cream|white|snowy|silver|silvery|grey|gray|black|copper|bronze|ivory"
const NOT_IT := ["what", "which", "who", "where", "why", "how", "when", "that", "this", "with", "from", "your", "made", "make", "color", "colour", "name", "called", "look", "like", "there", "here", "over", "next", "near", "door", "wall", "corner", "window", "side", "left", "right", "back", "front", "raccoon", "cat", "kitty", "best", "favorite", "newest", "oldest", "biggest", "smallest", "first", "last", "pointy", "round", "tall", "big", "small", "handle", "world", "place", "computer", "home", "middle", "time", "way", "word", "day", "night", "head", "hand", "mind", "life", "kind", "bit", "lot", "rest", "point", "matter", "end", "top", "someone", "nothing", "everything", "people", "person", "friend", "creator", "game", "good", "nice", "cool", "cute", "great", "bad", "table", "floor", "light", "sleep", "play", "work", "talk", "walk", "building", "room", "house"]

static var _colors := {}

var last := -1:                 # the number of the thing you two talk about
	set(id):
		last = id
		if id >= 0:
			recent.erase(id)
			recent.push_front(id)
			recent.resize(mini(recent.size(), 4))
var recent := []                # the ones before that, newest first: "put them next to each other"
var last_b := -1                # and of the building
var repeat := {}                # the last order about a thing: "a bit more"
var wants_name := -1            # you wanted to give that one a name, and now you say it
var _name_until := -1.0
var open := {}                  # it asked you which one: {"ask": things, "said", "until"}
var _breath := {}               # what the same sentence was about a moment ago
var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


func _world() -> World:
	return _m._world


# --- What there is ---------------------------------------------------------------------------

## Everything one can talk about and point at.
func things() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in _world().items:
		if item.has("recipe") and not item.has("map") and not item.has("law") and not item.has("sky"):
			out.append(item)
	return out


## Every word that names something here: for whoever has to guess what a misspelled word was meant to be.
func names() -> Dictionary:
	var out := {}
	for item in things().slice(-400):
		for w in World.name_of(item).to_lower().split(" ", false):
			if w.length() > 2:
				out[w] = true
	for n: String in own_names():
		for w in n.split(" ", false):
			if w.length() > 2:
				out[w] = "own"
	for b in _world().buildings.list:
		for w in str(b.get("name", "")).to_lower().split(" ", false):
			if w.length() > 2:
				out[w] = true
	for s: String in _m.feelings.subjects:
		for w in s.split(" ", false):
			if w.length() > 3:
				out[w] = true
	return out


## The names some of them have of their own.
func own_names() -> Dictionary:
	var out := {}
	for item in _world().items:
		if item.has("own"):
			out[str(item.own).to_lower()] = item
	return out


static func colors_of(item: Dictionary) -> Array:
	var key := [item.get("recipe", {}).hash() if item.has("recipe") else 0, item.get("colors", []).hash()].hash()
	if _colors.has(key):
		return _colors[key]
	var often := {}
	if item.get("type", "") == "piece" and item.has("recipe") and item.has("colors"):
		var cells: Dictionary = World.design_of(item.recipe).cells
		for c: Vector3i in cells:
			if cells[c] < item.colors.size():
				var word := Showing.color_name(Color(str(item.colors[cells[c]])))
				often[word] = often.get(word, 0) + 1
	else:
		for hex: Variant in item.get("colors", []):
			var word := Showing.color_name(Color(str(hex)))
			often[word] = often.get(word, 0) + 1
	var all := often.keys()
	all.sort_custom(func(a: String, b: String) -> bool: return often[a] > often[b])
	var sum := 0
	for w: String in all:
		sum += often[w]
	all = all.filter(func(w: String) -> bool: return often[w] > sum * 0.06)
	if _colors.size() > 500:
		_colors.clear()
	_colors[key] = all
	return all


static func big_of(item: Dictionary) -> Vector3:
	if item.get("type", "") == "piece" and item.has("recipe"):
		return Vector3(World.design_of(item.recipe).size) * Design.CUBE
	return Stacking.size_of(item)


## How round, pointy or square it is, 0 to 1 each.
static func shape_of(item: Dictionary) -> Dictionary:
	var out := {"round": 0.0, "pointy": 0.0, "square": 0.0}
	var parts: Variant = item.get("recipe", {}).get("parts")
	if not parts is Array or parts.is_empty():
		return out
	for p: Variant in parts:
		if p is Dictionary:
			match str(p.get("shape", "")):
				"ball": out.round += 1.0
				"tube": out.round += 0.6
				"cone": out.pointy += 1.0
				"box": out.square += 1.0
	for k: String in out:
		out[k] /= parts.size()
	return out


func _when(item: Dictionary) -> float:
	return float(item.get("born", -1e6)) + _world().items.find(item) * 1e-3


# --- Which one --------------------------------------------------------------------------------

## The things you mean: {"items": best ones, "score", "named": whether a word named it, "missing": a thing you named that isn't here}.
## among: only these. loose: "that" alone is enough.
func pick(said: String, among: Array = [], loose := true) -> Dictionary:
	said = said.to_lower().replace("’", "'")
	var without := RegEx.create_from_string(",? *\\b(?:and |but )?(?:not|instead of|rather than) (?:the|that|this|your|my) [a-z' -]+?(?=,|$| but )").sub(said, "") # "the lighthouse, not the teapot"
	if without != said and YourWords._has("[a-z]{3}", without):
		said = without.strip_edges().trim_prefix("but ").lstrip(", ")
	var all: Array = among if not among.is_empty() else things()
	var none := {"items": [], "score": 0.0, "named": false, "missing": ""}
	if all.is_empty():
		return none
	var here := CatMind._flat(_m._player.position)
	var turned := YourWords._has("^(.*?\\b(?:thing|one|sculpture|painting|drawing|picture|statue)) ((?:in|inside|by|near|next to|on|over|at) .+?) (?:that|which)(?:'s| is| looks) (?:so |really |very |all )*([a-z]+)$", said)
	if turned: # "the thing in the library that is red"
		said = RegEx.create_from_string("\\b(thing|one|sculpture|painting|drawing|picture|statue)$").sub(turned.get_string(1), turned.get_string(3) + " $1") + " " + turned.get_string(2)
	# "the teapot next to the tree": first the tree, then what is beside it
	var beside := {}
	var by_place := Rect2()
	var by_door := Vector2.INF
	var main := said
	var hit := YourWords._has("^(.*?[a-z].*?) (?:that(?:'s| is) |which is |standing |sitting )?(next to|beside|near|by|close to|at|against|behind|in front of|across from|on top of|on|left of|right of|under) (?:the |your |that |my |this )?([a-z' -]{3,40})$", said)
	if hit and hit.get_string(3).strip_edges() not in ["me", "you", "us", "all", "the moment", "home", "night", "it"]:
		var there := hit.get_string(3).strip_edges()
		if YourWords._has("^(?:door|doors|entrance|exit|doorway|way in|gate)\\b", there):
			by_door = _door_near(here)
			main = hit.get_string(1)
		elif YourWords._has("^(?:computer|tower|big screen|screens)\\b", there):
			by_door = Vector2.ZERO
			main = hit.get_string(1)
		else:
			var b := building_in(there)
			var it := pick(there, [], false) if b.is_empty() else none
			if not b.is_empty():
				by_place = Blueprint.area_of(Buildings.plan_of(b))
				main = hit.get_string(1)
			elif not it.items.is_empty() and it.named:
				beside = it.items[0]
				main = hit.get_string(1)
	hit = YourWords._has("^(.*?) (?:in|inside|from) (?:the |your |that |my |this )?([a-z' -]{3,40})$", main)
	if hit:
		var b := building_in(hit.get_string(2))
		if not b.is_empty():
			by_place = Blueprint.area_of(Buildings.plan_of(b))
			main = hit.get_string(1)
	var looked := looked_at()
	var words := []
	for w in main.split(" ", false):
		var word := RegEx.create_from_string("[^a-z'-]").sub(w, "", true).trim_suffix("'s")
		if word.length() > 2 and not Talking.LITTLE.has(word) and not words.has(word):
			words.append(word)
	var points := YourWords._has(POINTS, main) != null
	var over_there := YourWords._has(OVER_THERE, said) != null
	var any := YourWords._has(A_THING, main) != null
	var picture := YourWords._has(A_PICTURE, main) != null
	var color := YourWords._has("\\b(%s)\\b" % COLOR_WORDS, main)
	var whose := ""
	if YourWords._has("\\b(?:you|u) (?:just |once |recently )?(?:made|built|drew|painted|sculpted|did|created)\\b|\\byours?\\b", main):
		whose = _m.whose
	elif YourWords._has("\\bi (?:just |once )?(?:made|built|drew|painted|created)\\b|\\b(?:mine|my)\\b", main):
		whose = "you"
	else:
		var other := YourWords._has("\\b(raccoon|cat|kitty)(?:'s)?(?: (?:just )?(?:made|built|drew|painted|created))?\\b", main)
		if other and YourWords._has("\\b(?:raccoon|cat|kitty)(?:'s| (?:just )?(?:made|built|drew|painted|created))", main):
			whose = "raccoon" if other.get_string(1) == "raccoon" else "cat"
	# A word that names something: which one, and is there any?
	var naming := {}
	var missing := ""
	for w: String in words:
		if NOT_IT.has(w) or Reader.COLORS.has(w):
			continue
		var top := 0.0
		for item: Dictionary in all:
			top = maxf(top, _named(item, w))
		if top > 0.0:
			naming[w] = top
		elif Kinds.is_a_thing(w) and not Talking.NOT_MADE.has(w) and missing == "" and YourWords._has(A_THING, w) == null and YourWords._has(A_PICTURE, w) == null:
			missing = w
	var like := YourWords._has("\\b(?:with|has|that|which|you)\\b", main) != null and not words.is_empty() and all.any(func(i: Dictionary) -> bool: return Kinds.is_like(World.name_of(i), main))
	var most := ""
	for m: String in MOST:
		if YourWords._has(MOST[m], main):
			most = m
			break
	var looks := []
	for l: String in LOOKS:
		if YourWords._has(LOOKS[l], main):
			looks.append(l)
	var described: bool = color != null or most != "" or not looks.is_empty() or like or picture or whose != "" and any
	if naming.is_empty() and missing != "" and not like and color == null:
		none.missing = missing
		return none
	if naming.is_empty() and not described and beside.is_empty() and by_place.size == Vector2.ZERO and by_door == Vector2.INF and not (loose and (points or any or over_there or YourWords._has("\\bit\\b", main) != null)):
		none.missing = missing
		return none
	if naming.is_empty() and not described and not looked.is_empty() and loose and (points or over_there) and (among.is_empty() or among.has(looked)):
		return {"items": [looked], "score": 1.0, "named": false, "missing": ""}
	if naming.is_empty() and not described and beside.is_empty() and by_place.size == Vector2.ZERO and by_door == Vector2.INF:
		var it := _spoken_of()
		if not it.is_empty() and (among.is_empty() or among.has(it)):
			return {"items": [it], "score": 0.8, "named": false, "missing": ""}
		if not looked.is_empty() and among.is_empty():
			return {"items": [looked], "score": 0.7, "named": false, "missing": ""}
		if not among.is_empty():
			return none
	var scored := []
	var middle := _middle(all)
	var colors := [] # "that white and blue thing"
	if color:
		for one in RegEx.create_from_string("\\b(%s)\\b" % COLOR_WORDS).search_all(main):
			colors.append(one.get_string(1))
	var fits_words := {} # "the spiky one": what it is by nature counts as much as how it's built
	if not looks.is_empty() or naming.is_empty() and not words.is_empty():
		for item: Dictionary in all:
			var n := World.name_of(item)
			if not fits_words.has(n):
				fits_words[n] = _by_nature(n, words)
	for item: Dictionary in all:
		var s := 0.0
		var fits := naming.is_empty()
		for w: String in naming:
			var n := _named(item, w)
			if n >= naming[w] - 0.25 and n > 0.0:
				s += 3.0 * n
				fits = true
			else:
				s -= 0.6
		if not fits:
			continue
		if any and item.type == "drawing" and naming.is_empty():
			s -= 0.6
		if picture:
			s += 1.2 if item.type == "drawing" else -1.0
		if color:
			var its := colors_of(item)
			for c: String in colors:
				var near := 0.0
				for i in its.size():
					var same: Array = SAME_COLOR.get(its[i], [its[i]])
					if same.has(c):
						near = maxf(near, (1.0 - 0.13 * same.find(c)) * (1.0 - (0.3 if colors.size() == 1 else 0.12) * i))
				s += (2.0 * near - 0.8) / (1.0 if colors.size() == 1 else 1.4)
		if whose != "":
			s += 1.0 if World.maker_of(item) == whose else -1.2
		if like:
			s += 1.6 if Kinds.is_like(World.name_of(item), main) else -0.8
		s += _how_it_looks(item, looks, middle)
		s += float(fits_words.get(World.name_of(item), 0.0))
		var at := World.spot_of(item)
		if not beside.is_empty():
			if is_same(item, beside):
				continue
			s += 2.0 - minf(at.distance_to(World.spot_of(beside)) * 0.35, 3.0)
		if by_door != Vector2.INF:
			s += 1.6 - minf(at.distance_to(by_door) * 0.3, 2.6)
		if by_place.size != Vector2.ZERO:
			s += 1.2 if by_place.has_point(at) else -2.0
		if not looked.is_empty() and is_same(item, looked):
			s += 1.0 if points or over_there else 0.35
		if int(item.get("id", -2)) == last:
			s += 0.3
		s += 0.25 / (1.0 + at.distance_to(here) * 0.1)
		scored.append([s, item])
	if scored.is_empty():
		none.missing = missing
		return none
	if most != "":
		var fine := scored.filter(func(row: Array) -> bool: return row[0] > -0.5)
		if fine.is_empty():
			fine = scored
		fine.sort_custom(func(a: Array, b: Array) -> bool: return _measure(a[1], most) > _measure(b[1], most))
		return {"items": [fine[0][1]], "score": 2.0, "named": not naming.is_empty(), "missing": missing, "most": most}
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	if scored[0][0] <= 0.2 and naming.is_empty():
		none.missing = missing
		return none
	var out := []
	for row: Array in scored:
		if row[0] > scored[0][0] - 0.22:
			out.append(row[1])
	return {"items": out.slice(0, 4), "score": scored[0][0], "named": not naming.is_empty(), "missing": missing}


## Is a cactus spiky, does an owl have wings? What the dictionary says about it, 0 to 1.2.
static func _by_nature(name: String, words: Array) -> float:
	const SAME := {"spiky": "spin(?:e|y)|prickl|thorn|spike", "spikey": "spin(?:e|y)|prickl|thorn|spike", "pointy": "point|spin(?:e|y)|spike|sharp", "sharp": "sharp|blade|cutting|spin(?:e|y)", "round": "round|spher|ball|globe", "fluffy": "fur|feather|wool|plum", "furry": "fur|hair", "wet": "water|sea|marine|aquatic", "swimming": "water|sea|marine|aquatic|swim", "swims": "water|sea|marine|aquatic|swim", "flying": "wing|fly|flight|bird|aircraft", "flies": "wing|fly|flight|bird|aircraft", "green": "plant|leaf|leaves", "alive": "animal|plant|mammal|bird|fish", "loud": "music|sound|noise", "hot": "heat|fire|flame|boil", "cold": "ice|snow|frozen", "shining": "light|lamp|shine", "glowing": "light|lamp", "drink": "drink|tea|coffee|beverage", "sit": "seat|sit|chair", "ride": "vehicle|ride|bicycle|horse", "eat": "food|edible|eat|fruit"}
	var gloss := " " + Takes.what_is(name)
	if gloss.length() < 4:
		return 0.0
	var out := 0.0
	for w: String in words:
		if NOT_IT.has(w) and not SAME.has(w) or Reader.COLORS.has(w) and w != "green" or w.length() < 3:
			continue
		if YourWords._has("\\b(?:%s)" % (SAME[w] if SAME.has(w) else Deeds._safe(Kinds.one(w))), gloss):
			out += 1.2
	return minf(out, 1.2)


## 1.2 if that's the name somebody gave it, 1 if it's what it is, less if it's a kind of that.
static func _named(item: Dictionary, word: String) -> float:
	var own: String = str(item.get("own", "")).to_lower()
	if own != "" and (own == word or Array(own.split(" ")).has(word) and not word in ["mister", "miss", "sir", "lady", "little", "old", "number", "captain"]):
		return 1.3
	return Kinds.fits(World.name_of(item).to_lower(), word)


## "It": the thing you two were at a moment ago, as long as you haven't gone on to something else.
func other_name() -> String:
	return "raccoon" if _m.whose == "cat" else "cat"


func breath(item: Dictionary) -> void:
	_breath = item


## What "it" is in the next part of a sentence.
func breathe(part: String) -> void:
	var it := pick(part, [], false)
	if it.named and it.items.size() == 1:
		_breath = it.items[0]


func _spoken_of() -> Dictionary:
	if not _breath.is_empty():
		return _breath
	var it := _world().by_id(last) if last >= 0 else {}
	var now := _m.talking.now
	return it if not it.is_empty() and now.is_open() and (now.about == "" or now.about.contains(World.name_of(it)) or it.has("own") and now.about.contains(str(it.own))) else {}


## The building you two are talking about, if it's that.
func _building_spoken_of() -> Dictionary:
	if last_b < 0 or not _breath.is_empty() or not _m.talking.now.is_open():
		return {}
	var b := _world().buildings.by_id(last_b)
	return b if not b.is_empty() and (_m.talking.now.about == "" or str(b.name).contains(_m.talking.now.about) or _m.talking.now.about.contains(str(b.name))) else {}


## Something else is what you talk about now.
func goes_on() -> void:
	last = -1
	last_b = -1
	repeat = {}


## What "it" would be in an order: "it" for a thing, or the name of a building. "" if nobody knows.
func now_it() -> String:
	var ordered: Dictionary = _m.deeds.latest
	if ordered.get("what", "") == "build" and _m.talking.now.is_open() and _spoken_of().is_empty() and _building_spoken_of().is_empty():
		return ordered.about
	return "it" if not _spoken_of().is_empty() else str(_building_spoken_of().get("name", ""))


## What you ordered last and what isn't there yet, one of deeds.plans(), or {} if you speak about something else.
func waited_for() -> Dictionary:
	var last_one: Dictionary = _m.deeds.latest
	if not _m.talking.now.is_open() or not last_one.get("what", "") in ["build", "make", "draw", "change"] or last_one.get("about", "") == "" or not _spoken_of().is_empty() or not _building_spoken_of().is_empty():
		return {}
	var about := str(last_one.about).trim_prefix("the ")
	for p: Dictionary in _m.deeds.plans():
		if p.about == about or p.name == about or str(p.about).contains(about):
			return p
	return {}


## "Is it done?" "How long will it take?" "Can i see it?" about what you just ordered.
func _asks_of_the_order(said: String) -> Dictionary:
	var looks := YourWords._has("^(?:so |and |cool |nice |ok |hey |but )*(?:what(?:'s| is| will| would|'ll)? (?:it|that) (?:going to |gonna |will )?(?:look like|be like|look)|what (?:color|colour)(?:'s| is| will|'ll)? (?:it|that)\\b.*|how(?:'s| is| will|'ll) (?:it|that) (?:going to |gonna |will )?look|how (big|tall|large|small|high|wide)(?:(?:'s| is| will|'ll) (?:it|that)\\b.*)?)$", said)
	if looks and not waited_for().is_empty():
		var one := waited_for()
		var its := "the " + str(one.about).trim_prefix("the ")
		var cat_says := "big enough to walk around it. or do you want it bigger?|i only know when i see it stand. do you want it big or small?" if looks.get_string(1) != "" else "i have a picture of it, but the edges are still soft. what do you see?|like %s that lives here. do you want it a special way?" % Cards.a(str(one.about).trim_prefix("the "))
		var he_says := "how big do you want it? say a word and i add a floor.|big. unless you stop me." if looks.get_string(1) != "" else "like nobody's seen one before. any wishes? now's the time.|%s, but with style. want something special on it?" % its
		return {"what": "order", "about": one.about, "says": cat_says if _m.whose == "cat" else he_says, "tone": "idea", "item": {}, "ask": []}
	var hit := YourWords._has("^(?:so |and |cool |nice |great |ok |hey |well )*(?:(is it|are you|is that|is he) (?:already |all )?(?:done|ready|finished|there|coming|almost done|nearly done|done yet|ready yet|finished yet|there yet)|(?:when|how long|how much longer|how soon) .*(?:it|that|you|he|finish|ready|done|take)\\b.*|did you (?:make|build|finish|start|draw) it(?: yet| already)?|have you (?:made|built|finished|started) (?:it|yet).*|(?:can|could|may) (?:i|we) (?:already |now )?(?:see|visit|look at) (?:it|that)(?: now| yet)?|(where) (?:is it|will it be|(?:will|does|is|would) it (?:go|going|stand|be standing)|it (?:will|goes|is going)|will you (?:put|build|make) it|are you (?:putting|building) it|does it go)|how(?:'s| is) (?:it|that) (?:going|coming(?: along)?)|did you forget(?: it| about it)?)$", said)
	if hit == null:
		return {}
	var p := waited_for()
	if p.is_empty():
		return {}
	var cat := _m.whose == "cat"
	var out := func(text: String, tone := "idea") -> Dictionary: return {"what": "order", "about": p.about, "says": text, "tone": tone, "item": {}, "ask": []}
	var by_me := is_same(p.who, _m)
	var it := "the " + str(p.about).trim_prefix("the ")
	var here := YourWords._has("\\bcomputer\\b|\\bnext to\\b|\\bnear\\b|\\bbeside\\b", str(p.words)) != null
	if hit.get_string(2) == "where":
		if p.kind == "site":
			return out.call("follow the stakes and the rope. that's where." if by_me else "where the ropes are. he measured it twice.")
		return out.call(("where you said. i kept that." if here else "where it has room. do you have a place in mind?") if cat else ("where you said. i wrote it down." if here else "i know a lot that's empty. or do you have a spot in mind?"))
	match p.kind:
		"site":
			return out.call({"survey": "i'm still measuring. measure twice, brag once.", "drawing": "it's on paper. next come the stakes.", "work": "you can see it already. mind the wet parts.", "inspect": "nearly. i'm knocking on the walls.", "open": "done! go in. tell me everything."}.get(p.ref.phase, "nearly.") if by_me else {"survey": "he's measuring. he walks up and down a lot.", "drawing": "he draws it now. he has his tongue out.", "work": "it's growing. you can go and look.", "inspect": "nearly. he's knocking on it.", "open": "yes. he waits for somebody to say something nice."}.get(p.ref.phase, "nearly."))
		"job":
			return out.call(("i'm right in the middle of it. look, that's %s." if cat else "that's %s right there. no peeking. okay, peek.") % it if by_me else ("he's at it right now." if cat else "it's at it right now. don't rush it, it gets fluffy."))
	return out.call(("not yet. i have %s in my head already, though.|soon. %s comes next. i'm still thinking about the middle." if cat else "not yet. %s is on the list, right at the top.|soon. you can't rush %s.") % [it, it] if by_me else ("not yet. he has %s on his list. i'll nudge him." % it if cat else "not yet. it stares at the empty spot first. that's part of it."))


func _middle(all: Array) -> Dictionary:
	var sum := Vector3.ZERO
	var some := all.slice(-60)
	for item: Dictionary in some:
		sum += big_of(item)
	return {"size": sum / maxf(some.size(), 1)}


func _how_it_looks(item: Dictionary, looks: Array, middle: Dictionary) -> float:
	if looks.is_empty():
		return 0.0
	var s := 0.0
	var size := big_of(item)
	var wide := maxf(size.x, size.z)
	var typical: Vector3 = middle.size
	var shape := shape_of(item)
	for l: String in looks:
		match l:
			"big": s += clampf((size.x * size.y * size.z) / maxf(typical.x * typical.y * typical.z, 0.01) - 1.0, -1.0, 1.0)
			"small": s += clampf(1.0 - (size.x * size.y * size.z) / maxf(typical.x * typical.y * typical.z, 0.01), -1.0, 1.0)
			"tall": s += clampf((size.y / maxf(typical.y, 0.1) - 1.0) + (size.y / maxf(wide, 0.1) - 1.2) * 0.5, -1.0, 1.2)
			"flat": s += clampf(1.0 - size.y / maxf(wide, 0.1), -0.8, 1.0)
			"long": s += clampf(wide / maxf(size.y, 0.1) - 1.0, -0.8, 1.0)
			"thin": s += clampf(size.y / maxf(wide, 0.1) - 1.5, -0.8, 1.0)
			"round", "pointy", "square": s += 1.6 * shape[l] - 0.4
			"colorful": s += clampf((colors_of(item).size() - 2) * 0.5, -0.6, 1.0)
			"dark", "bright":
				var v := 0.0
				for hex: Variant in item.get("colors", []).slice(0, 4):
					v += Color(str(hex)).v
				v /= maxf(mini(item.get("colors", []).size(), 4), 1)
				s += (0.6 - v) * 2.0 if l == "dark" else (v - 0.6) * 2.0
			"old", "new":
				var i := float(_world().items.find(item)) / maxf(_world().items.size() - 1, 1)
				s += (0.5 - i) * 0.8 if l == "old" else (i - 0.5) * 0.8
	return s


func _measure(item: Dictionary, most: String) -> float:
	var size := big_of(item)
	match most:
		"big": return size.x * size.y * size.z
		"small": return -size.x * size.y * size.z
		"tall": return size.y
		"low": return -size.y
		"new": return _when(item)
		"old": return -_when(item)
		"loved": return item.get("fondness", 0.0) + 0.3 * item.get("care", 0.0) + 0.2 * item.get("score", 0.5) + 0.3 * float(World.maker_of(item) == _m.whose)
		"unloved": return -item.get("fondness", 0.0) - 0.4 * item.get("score", 0.5)
		"weird": return 0.6 * float(absi(hash(World.name_of(item))) % 100) / 100.0 + 0.7 * float(not Spelling.is_common(World.name_of(item), 2)) + 0.3 * float(World.maker_of(item) == _m.whose)
		"cute": return 0.6 * float(absi(hash(World.name_of(item) + "cute")) % 100) / 100.0 + 0.8 * float(Takes.sort_of(World.name_of(item)) in ["animal", "bird", "fish", "cat", "raccoon"]) - 0.02 * size.y
		"hard": return float(World.design_of(item.recipe).order.size()) if item.has("recipe") and item.type != "drawing" else 0.0
		"near": return -World.spot_of(item).distance_to(CatMind._flat(_m._player.position))
		"far": return World.spot_of(item).distance_to(CatMind._flat(_m._player.position))
	return 0.0


## What is in the middle of your view, or close to it. Nothing, if there's a wall between.
func looked_at(reach := 14.0) -> Dictionary:
	var eye: Camera3D = _m._player.camera if "camera" in _m._player else null
	if eye == null or not eye.is_inside_tree():
		return {}
	var main := _world().get_parent()
	if main and "carrying" in main and main.carrying:
		var held: Dictionary = main.carrying.held()
		if held.has("recipe"):
			return held
	var from := eye.global_position
	var along := -eye.global_basis.z
	var best := {}
	var top := 0.93 # about 20 degrees
	for item: Dictionary in _world().items_in(Rect2(from.x, from.z, 0, 0).grow(reach)):
		if not item.has("recipe") or item.has("map"):
			continue
		var to := World.middle_of(item) - from
		var far := to.length()
		var straight := to.normalized().dot(along) + minf(big_of(item).length() * 0.5 / maxf(far, 0.5), 0.4) * 0.12 - far * 0.002
		if far < reach and straight > top:
			top = straight
			best = item
	if best.is_empty() or not _world().is_inside_tree():
		return best
	var look := PhysicsRayQueryParameters3D.create(from, from + (World.middle_of(best) - from) * 0.9, 1)
	return best if _world().get_world_3d().direct_space_state.intersect_ray(look).is_empty() else {}


func _door_near(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for part: Dictionary in _m._order.parts:
		var d := Order.door(part)
		if d.distance_to(p) < best.distance_to(p) or best == Vector2.INF:
			best = d
	return best


## A building somebody names: "the library", "your house", "in there".
func building_in(said: String) -> Dictionary:
	var words := []
	for w in said.split(" ", false):
		var word := RegEx.create_from_string("[^a-z'-]").sub(w, "", true)
		if word.length() > 2 and not Talking.LITTLE.has(word):
			words.append(word)
	var here := CatMind._flat(_m._player.position)
	var best := {}
	var top := 0.0
	for b in _world().buildings.list:
		var plan := Buildings.plan_of(b)
		if not plan.get("kind", "") in ["house", "garden"]:
			continue
		var s := 0.0
		for w: String in words:
			if Abilities.is_a(str(b.get("name", "")), w):
				s += 2.0
			elif w == b.get("building", "-") or w == plan.kind or (w in ["building", "house", "room", "place"] and plan.kind == "house"):
				s += 0.8
			elif Abilities.is_a(str(b.get("for", "")), w):
				s += 0.7
		if s > 0.0:
			s += 0.3 / (1.0 + Blueprint.area_of(plan).get_center().distance_to(here) * 0.05)
			if s > top:
				top = s
				best = b
	return best


# --- Telling them apart -------------------------------------------------------------------------

## What it calls a thing when it talks about it: its own name if it has one, or "the teapot".
static func called(item: Dictionary) -> String:
	return str(item.own) if item.has("own") else Feelings.the(World.name_of(item))


## A few words for each that only fit that one: ["the pink one", "the yellow one"].
func apart(some: Array) -> Array:
	var ways: Array[Callable] = [
		func(i: Dictionary) -> String: return str(i.own) if i.has("own") and some.all(func(o: Dictionary) -> bool: return o.has("own")) else "",
		func(i: Dictionary) -> String: return "the %s" % World.name_of(i),
		func(i: Dictionary) -> String: return "the %s one" % colors_of(i)[0] if not colors_of(i).is_empty() else "",
		func(i: Dictionary) -> String: return {"you": "yours", _m.whose: "mine"}.get(World.maker_of(i), "his" if World.maker_of(i) == "raccoon" else "the cat's"),
		func(i: Dictionary) -> String: return _place_words(i),
		func(i: Dictionary) -> String: return "the painting" if i.type == "drawing" else "the one made of blocks",
	]
	for way in ways:
		var out := some.map(way)
		var seen := {}
		for w: String in out:
			seen[w] = true
		if seen.size() == some.size() and not seen.has(""):
			return out
	if some.size() == 2: # they look just the same
		var size := [big_of(some[0]), big_of(some[1])]
		if absf(size[0].y - size[1].y) > 0.15:
			return ["the taller one", "the smaller one"] if size[0].y > size[1].y else ["the smaller one", "the taller one"]
		return ["the older one", "the newer one"] if _when(some[0]) < _when(some[1]) else ["the newer one", "the older one"]
	var by_color := some.map(func(i: Dictionary) -> String: return "the %s one" % colors_of(i)[0] if not colors_of(i).is_empty() else "the plain one")
	var by_place := some.map(_place_words)
	return some.map(func(i: Dictionary) -> String: # only as much as it needs
		var n := some.find(i)
		if by_color.count(by_color[n]) == 1:
			return by_color[n]
		if by_place.count(by_place[n]) == 1:
			return by_place[n]
		return "the %s %s" % [str(by_color[n]).trim_prefix("the "), str(by_place[n]).trim_prefix("the one ")])


## Not more than one can say in a breath.
static func _few(ways: Array) -> Array:
	var out := []
	for w: String in ways:
		if not out.has(w) and (" or ".join(PackedStringArray(out + [w]))).length() < 58:
			out.append(w)
	if out.size() < ways.size():
		out.append("another one")
	return out


func _place_words(item: Dictionary) -> String:
	var b := _world().buildings.around(World.spot_of(item))
	var next := neighbor(item)
	if not next.is_empty():
		return "the one next to %s" % called(next)
	if not b.is_empty():
		return "the one in the %s" % b.name
	return "the one %s" % ("near you" if World.spot_of(item).distance_to(CatMind._flat(_m._player.position)) < 5.0 else "over there")


## What stands right beside it.
func neighbor(item: Dictionary) -> Dictionary:
	var best := {}
	var near := 3.2
	for o: Dictionary in _world().items_in(World.area_of(item).grow(2.5)):
		var d := World.spot_of(o).distance_to(World.spot_of(item))
		if o.has("recipe") and not is_same(o, item) and World.name_of(o) != World.name_of(item) and d < near:
			near = d
			best = o
	return best


# --- What you ask about it ------------------------------------------------------------------------

## A question or a word about one of the things here: {"says", "tone", "item", "about", "ask": items to choose from}, or {}.
func asks(said: String) -> Dictionary:
	said = said.strip_edges().rstrip("?!., ")
	var floor_moves := _m.architect.riding.asks(said)
	if not floor_moves.is_empty():
		return floor_moves
	var machine := _m.architect.operating.asks(said)
	if not machine.is_empty():
		return machine
	var looks := _asks_of_the_front(said)
	if not looks.is_empty():
		return looks
	said = RegEx.create_from_string("^(?:(?:i (?:really |just |kind of )*(?:think|guess|feel like|bet|have to say|must say|know|see)|honestly|actually|well|you know|to be honest|tbh|no offense(?: but)?|maybe|hey|hm+|um+)(?: that)?,? )+(?=(?:the|that|this|your|it|it's|that's) ?)").sub(said, "")
	var before := YourWords._has("^(.*\\b(?:the|that|this|your|my) [a-z' -]{3,40}?)[,.;:!?] *(?=.*\\b(?:it|that|he|she|they|them)\\b)(.{4,})$", said) # "the pointy one, who built it"
	if before:
		var it := pick(before.get_string(1), [], false)
		if it.items.size() == 1 and (it.named or it.score > 0.7):
			_breath = it.items[0]
			var out := _asks(before.get_string(2).strip_edges())
			_breath = {}
			if not out.is_empty():
				return out
	if YourWords._has("\\b(?:that|this|the|those|these) (?:[a-z]+ )?(?:man|men|guy|guys|woman|women|girls?|boys?|people|person|kids?|lady|ladies|teacher|boss|doctor|neighbors?|movie|song|show|book|class|school|store|shop|job|weather|news)$|^that (?:tickles|itches|stinks|rocks|bites|sucks|smells|counts|figures|tracks|slaps|hits|stings)$", said) and not pick(said, [], false).named: # "i don't like that man"
		return {}
	if YourWords._has("\\b(?:that|this|what|which) (?:type|kind|sort) of\\b|^i (?:really |also )*(?:like|love|hate|take|drink|eat) my\\b|\\bthe ones? (?:where|when)\\b", said): # "I like my coffee black" isn't about anything here
		return {}
	said = _he_is_it(said)
	var after := YourWords._has("^(.*\\b(?:the|that|this|your|my) [a-z' -]{3,40}?),? ((?:what|who|where|why|how|when|which)\\b.*\\b(?:it|that)\\b.*)$", said) # "the tall thing over there what is it"
	if after and not YourWords._has("^(?:what|who|where|why|how|when|which|do|does|did|is|are|can)\\b", said):
		var it := pick(after.get_string(1))
		if not it.items.is_empty() and (it.named or it.score > 0.3):
			_breath = it.items[0]
			var out := _asks(after.get_string(2))
			_breath = {}
			if not out.is_empty():
				return out
	var by_name := _asks_by_name(said)
	if not by_name.is_empty():
		return by_name
	var top := _asks_for_the_most(said)
	if not top.is_empty():
		return top
	return _asks(said)


## "What's the weirdest thing you've ever made?" One of them, and why that one.
func _asks_for_the_most(said: String) -> Dictionary:
	var hit := YourWords._has("^(?:so |and |ok |hey |well |then )*(?:what(?:'s| is| was|s)|which (?:one |thing )?(?:is|was)|show me|tell me(?: about)?) (?:the |your )((?:most |least )?[a-z]+)(?: ([a-z]+))?((?: (?:that )?(?:you|u|he|the cat|the raccoon|the other one)(?:'ve| have| has|'s)? (?:ever |just )?(?:made|built|done|created|sculpted|painted|drawn|did))?)(?: so far| here| ever| of all| yet| to (?:make|build))*$", said)
	if hit == null or hit.get_string(3) == "" and hit.get_string(2) != "" and YourWords._has(A_THING, hit.get_string(2)) == null:
		return {}
	var most := ""
	for m: String in MOST:
		if YourWords._has(MOST[m], hit.get_string(1)):
			most = m
	if most == "" or hit.get_string(2) == "" and hit.get_string(3) == "":
		return {}
	var whose := _m.whose
	if YourWords._has("\\b(?:he|cat|raccoon|other one)\\b", hit.get_string(3)):
		whose = "cat" if whose == "raccoon" else "raccoon"
	var some := things().filter(func(i: Dictionary) -> bool: return hit.get_string(3) == "" or World.maker_of(i) == whose)
	if some.is_empty():
		return {}
	some.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _measure(a, most) > _measure(b, most))
	var item: Dictionary = some[0]
	last = int(item.get("id", -1))
	last_b = -1
	var it := called(item)
	var cat := _m.whose == "cat"
	var says: String = {
		"weird": "%s. i looked at it for a day and still don't know who had the idea.|%s. it was normal when i started." if cat else "%s. don't ask. okay, ask.|%s. i was tired and very sure of myself.",
		"loved": "%s. it looks back when i look at it.|%s. i say good night to it. only to it." if cat else "%s. look at it. now look at me. see it?|%s! i'd sign it twice.",
		"hard": "%s. i took it apart two times in my head first.|%s. the small parts didn't want to stay." if cat else "%s. sweat, tears, glue. mostly glue.|%s. i nearly bit it.",
		"cute": "%s. i have to look away sometimes.|%s. it's the shape. or the size. or all of it." if cat else "%s. i have a soft side. it's %s.|%s. don't tell the bricks.".replace("it's %s", "it's that one"),
		"unloved": "%s. i put it where it can't see me.|%s. it isn't its fault. it's mine." if cat else "%s. we don't talk about it.|%s. it was a monday.",
	}.get(most, "%s. " + _where_short(item) + ".")
	return {"what": "which", "says": "|".join(PackedStringArray(Array(says.split("|")).map(func(w: String) -> String: return w.replace("%s", it)))), "tone": "idea", "item": item, "about": World.name_of(item), "ask": []}


## Once a thing has a name, people say "he" and "she" about it.
func _he_is_it(said: String) -> String:
	var it := _spoken_of()
	if it.is_empty() or not (it.has("own") or Takes.sort_of(World.name_of(it)) in ["animal", "bird", "fish", "pet", "wild", "creature"]) or YourWords._has("\\b(?:raccoon|cat|kitty)\\b", said):
		return said
	said = RegEx.create_from_string("\\b(?:he|she|him)\\b").sub(said, "it", true)
	said = RegEx.create_from_string("\\b(?:his|her)\\b(?= [a-z])").sub(said, "its", true)
	return RegEx.create_from_string("\\bher\\b").sub(said, "it", true)


## Whatever you ask about the names they have.
func _asks_by_name(said: String) -> Dictionary:
	var cat := _m.whose == "cat"
	var names := own_names()
	var out := func(item: Dictionary, text: String, tone := "happy") -> Dictionary:
		last = int(item.get("id", -1))
		return {"what": "name", "says": text, "tone": tone, "item": item, "about": World.name_of(item), "ask": []}
	var find := func(x: String) -> Dictionary:
		x = x.strip_edges()
		if x in ["it", "its", "that", "this", "that one", "this one"]:
			return _spoken_of() if not _spoken_of().is_empty() else (pick(x).items + [{}])[0]
		if names.has(x):
			return names[x]
		for n: String in names:
			if n.begins_with(x + " ") or n.ends_with(" " + x) or x.length() > 3 and n.contains(x):
				return names[n]
		var it := pick(x, [], false)
		return it.items[0] if it.items.size() == 1 and it.named else {}
	if YourWords._has("^(?:so |and |ok |hey )*(?:what (?:are|were) (?:all )?(?:their|the|your|all the|all of their|everybody's|everyone's) names(?: again)?|do (?:they|your things|all of them|the things) (?:all )?have names|who has a name|which ones? (?:have|has) (?:a )?names?|(?:tell me|say|list) (?:all )?(?:their|the|all the) names)$", said):
		return _tell("all names", "", said, null).merged({"what": "all names"}, true)
	if YourWords._has("^(?:so |and |ok |hey |oh |wait |please )*(?:can|could|may|should|shall) (?:i|we) (?:please )?(?:re)?(?:name|give) (?:it|that|this|him|her|that one|this one)(?: a (?:new )?name| something)?$|^i want to (?:name (?:it|that|him|her)|give (?:it|that|him|her) a name)$", said):
		var item: Dictionary = find.call("it")
		if not item.is_empty():
			wants_name = int(item.id)
			_name_until = _m.feelings.age + 60.0 * maxf(_m.pace, 1.0)
			return out.call(item, "yes. i'd like that. what's it called, then?|please. say it slowly, so it hears it, too." if cat else "sure. what'll it be? something with weight.|go. name it. make it good.")
	var hit := YourWords._has("^(?:so |and |ok |hey |wait )*(?:what(?:'s| is| was)|tell me|say|do you (?:still )?(?:know|remember)|i forgot|remind me(?: of)?|what about) (its|(?:the |your |my |that )?[a-z' -]{3,30}?(?:'s|s')) name(?: again| called)?$|^(?:so |and |ok |hey |wait )*(?:(?:do|can) you (?:still )?(?:remember|know|tell me) |remind me |i forgot |tell me |what )?(?:what|how|did) (?:did )?(?:we|you|i|is|was) ?(?:call|called|name|named|did (?:we|you|i) (?:call|name)) (.{2,30}?)(?: again)?$|^(?:do|can) you (?:still )?(?:remember|know) (?:what )?(.{2,30}?) (?:is|was) (?:called|named)(?: again)?$", said)
	if hit:
		var x := (hit.get_string(1).trim_suffix("'s") + hit.get_string(2) + hit.get_string(3)).strip_edges()
		var item: Dictionary = find.call(x)
		if not item.is_empty():
			if item.has("own"):
				return out.call(item, "%s. it's called %s.|%s. i say it to it sometimes." % [item.own, item.own, item.own] if cat else "%s. you can read it on the sign. there's no sign. it's %s." % [item.own, item.own])
			return out.call(item, "it has no name yet. what would you call it?" if cat else "nameless. want to fix that?", "idea")
	hit = YourWords._has("^(?:so |and |ok |hey |wait )*(?:which (?:one |thing )?(?:is|was)|who(?:'s| is| was|s)|what(?:'s| is| was)) ([a-z0-9][a-z0-9' -]{1,28}?)(?: again)?$", said)
	if hit and not hit.get_string(1).begins_with("the "):
		var x := hit.get_string(1)
		var item: Dictionary = names.get(x, {})
		if item.is_empty():
			for n: String in names:
				if n.begins_with(x + " ") or n.ends_with(" " + x):
					item = names[n]
		if not item.is_empty() and Kinds.fits(World.name_of(item), x) < 0.5:
			return out.call(item, "%s is the %s. %s." % [item.own, World.name_of(item), _where_short(item)])
	hit = YourWords._has("^(?:so |and |ok |hey |but |wait )*(?:why (?:did you (?:choose|pick|give it|call it|name it) )?(?:that|this|the) name|why (?:is it |did you )?(?:called|call|named|name) (?:it )?(?:that|like that|so)|where (?:does|did) (?:that|the|its) name come from|what does (?:it|that|that name|the name|its name) mean|how did you (?:come up with|think of|find) (?:that|the|its) name)$", said)
	if hit and not _spoken_of().is_empty() and _spoken_of().has("own"):
		var item := _spoken_of()
		return out.call(item, str(item.get("named_for", "")) if str(item.get("named_for", "")) != "" else ("i looked at it, and the name was already there." if cat else "it just had the face for it."), "idea")
	hit = YourWords._has("^(?:please |can you |now |ok |and |go )*(?:say (?:hi|hello|hey|goodnight|good night|bye|sorry|something) to|greet|hug|kiss|pet|talk to|visit|give (?:a hug|a kiss) to) (.{2,30})$|^(?:hi|hello|hey|good night|goodnight|good morning|bye) ([a-z][a-z' -]{1,24})$", said)
	if hit:
		var x := (hit.get_string(1) + hit.get_string(2)).strip_edges()
		var item: Dictionary = names.get(x, {}) if not x in ["it", "that", "this"] and not x.begins_with("the ") else find.call(x)
		if item.is_empty() and hit.get_string(1) != "":
			item = find.call(x)
		if not item.is_empty() and item.has("id"):
			var its := called(item)
			if hit.get_string(2) != "":
				return out.call(item, "%s can't wave. i do it for both of us." % its if cat else "%s says hi back. trust me, i speak it." % its)
			return out.call(item, "i did. %s stood very still. that means it's glad." % its if cat else "done. %s played it cool. like always." % its)
	hit = YourWords._has("^(?:does|do|did|would|will) (?:it|(.{2,30}?)) (?:like|love|hate|know|miss|remember|trust) (?:me|us|you|him|her|it|the cat|the raccoon|here)(?: here| too| back)?$|^(?:do you think )(?:it|(.{2,30}?)) (?:likes|loves|knows|misses|remembers) (?:me|us|you|it here|here)(?: too| back)?$", said)
	if hit:
		var x := (hit.get_string(1) + hit.get_string(2)).strip_edges()
		var item: Dictionary = _spoken_of() if x == "" else ({} if x in ["you", "i", "he", "she", "they", "we", "everybody", "the cat", "the raccoon", "raccoon", "cat"] else find.call(x))
		if not item.is_empty():
			var its := called(item)
			return out.call(item, "yes. %s looks your way the whole time.|i think so. %s is quieter when you're gone." % [its, its] if cat else "%s? totally. look at that face.|sure. %s never once walked away from you." % [its, its])
	hit = YourWords._has("^(.{2,30}?) and (.{2,30}?) (?:should be|could be|are|look like|would be|must be) (?:good |best |great )?(?:friends|buddies|together|a couple|a pair|married|in love|brothers|sisters|siblings|a family|roommates|neighbors)$", said)
	if hit:
		var one: Dictionary = find.call(hit.get_string(1))
		var two: Dictionary = find.call(hit.get_string(2))
		if not one.is_empty() and not two.is_empty() and not is_same(one, two):
			var done: Dictionary = out.call(one, "%s and %s. yes. they don't need to talk for that. should they stand together?" % [called(one), called(two)] if cat else "%s and %s? i can see it. want them side by side?" % [called(one), called(two)])
			last = int(two.id)
			last = int(one.id)
			return done
	return {}


## "Your favorite song": that isn't one of the things here.
func _of_another_sort(said: String) -> bool:
	var after := YourWords._has("\\b(?:favou?rite|best|biggest|smallest|oldest|newest|tallest|prettiest|cutest|ugliest) ([a-z]+)", said)
	if after == null:
		return false
	var noun := after.get_string(1)
	if noun in ["food", "color", "colour", "animal", "song", "game", "movie", "book", "number", "word", "day", "season", "snack", "drink", "music", "weather", "sound", "smell"] and YourWords._has("\\b(?:you|your|u|ur)\\b", said) and not YourWords._has("\\b(?:here|made|built|this)\\b", said):
		return true
	return not YourWords._has(A_THING, noun) and not YourWords._has(A_PICTURE, noun) and not noun in ["you", "that", "in", "of", "here", "work", "creation", "piece", "ever", "and", "or", "right", "now", "at", "for", "is", "have"] and not things().any(func(i: Dictionary) -> bool: return _named(i, noun) > 0.5)


## "Why does it have a tower?" "What's with the window that sticks out?" "Why does it look like that?" "What was your idea here?"
func _asks_of_the_front(said: String) -> Dictionary:
	var about_all := YourWords._has("\\bwhy (?:does|did|is|do|would)\\b.{0,40}\\b(?:look|looks|looking|shaped?|built) (?:like (?:that|this)|so|that way|this way)\\b|\\b(?:what|how) (?:was|were|is|did)\\b.{0,24}\\b(?:idea|thinking|design|plan|concept|come up)\\b.{0,24}\\b(?:here|this|that|it|house|building|place)\\b|\\b(?:explain|tell me about) (?:the |this |your )?(?:design|front|facade|architecture)\\b", said)
	var asks := about_all or YourWords._has("\\b(?:why|what(?:'s| is|s| are)|how come|what for|explain|tell me about|who thought of)\\b|\\bhow (?:does|can|is|do) (?:it|this|that|the \\w+|they)\\b.{0,20}\\b(?:stand\\w*|hold\\w*|stay\\w*|carry|carries)\\b", said)
	if not asks:
		return {}
	var b := _world().buildings.around(CatMind._flat(_m._player.position))
	if b.is_empty():
		b = _building_spoken_of()
	var near := 26.0
	if b.is_empty() or not (Buildings.plan_of(b).has("front") or Buildings.plan_of(b).has("bent")): # whatever you're standing in front of
		b = {}
		for one in _world().buildings.done():
			var far: float = Blueprint.area_of(Buildings.plan_of(one)).get_center().distance_to(CatMind._flat(_m._player.position))
			if far < near and (Buildings.plan_of(one).has("front") or Buildings.plan_of(one).has("bent")):
				near = far
				b = one
	if b.is_empty():
		return {}
	var plan := Buildings.plan_of(b)
	var says := ""
	if about_all:
		var all: Array = plan.bent.says if plan.has("bent") else plan.front.says
		says = all[_m._rng.randi() % maxi(all.size() - 1, 1)] if _m.whose == "raccoon" else "i asked him once. he said: \"%s\"" % all[0]
	else:
		if YourWords._has("\\b(?:build|make|made of|big|high|tall|old|color)\\b", said):
			return {}
		says = Grown.why(plan, said, _m.whose == "cat") if plan.has("bent") else Front.why(plan, said, _m.whose == "cat")
	if says == "":
		return {}
	last_b = b.id
	last = -1
	return {"what": "design", "about": b.name, "says": says, "tone": "idea", "item": {}, "ask": []}


## "What's the biggest building?" "What's the coolest thing you ever built?" (he builds houses) "What style is this?"
func _asks_of_buildings(said: String) -> Dictionary:
	var all := _world().buildings.done()
	if all.is_empty():
		return {}
	var b := {}
	var what := "what"
	if YourWords._has("\\bwhat (?:kind of )?(?:style|kind of (?:architecture|building|house)) (?:is|was)\\b|\\bwhat(?:'s| is) the style\\b", said):
		b = _world().buildings.around(CatMind._flat(_m._player.position))
		if b.is_empty():
			b = _building_spoken_of()
		what = "material"
	else:
		var hit := YourWords._has("\\b(biggest|largest|tallest|smallest|tiniest|oldest|newest|latest|first|last|favou?rite|best|coolest|craziest|prettiest|nicest) (?:%s)[a-z]*\\b" % ("building|house|room|place|structure|thing (?:that )?you(?:'ve| have)? (?:ever )?(?:built|build)" if _m.whose == "raccoon" else "building|house|room|structure"), said)
		if hit == null or YourWords._has("^(?:build|make|please|can you|could you|i want|that's|that is|this is|it's|you|wow|give me|let's)\\b", said):
			return {}
		var big := func(x: Dictionary) -> float: return Blueprint.area_of(Buildings.plan_of(x)).get_area()
		all = all.duplicate()
		var most := hit.get_string(1)
		if most in ["smallest", "tiniest"]:
			all.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return big.call(p) < big.call(q))
		elif most in ["oldest", "first"]:
			all.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.born < q.born)
		elif most in ["newest", "latest", "last"]:
			all.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.born > q.born)
		else:
			all.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return big.call(p) > big.call(q))
		b = all[0]
	if b.is_empty():
		return {}
	last_b = b.id
	last = -1
	var out := func(text: String, tone := "plain") -> Dictionary: return {"what": what, "about": b.name, "says": text, "tone": tone, "item": {}, "ask": []}
	return _tell_building(what, b, out, null)


func _asks(said: String) -> Dictionary:
	var order := _asks_of_the_order(said)
	if not order.is_empty():
		return order
	var build := _asks_of_buildings(said)
	if not build.is_empty():
		return build
	if YourWords._has("\\b(?:dream|dreamed|imaginary) [a-z]+", said):
		return {}
	var either := YourWords._has("\\b(?:better|rather|prefer|like|want|win)\\b.*?([a-z]+),? or (?:the |a |an )?([a-z]+)$", said)
	if either and not things().any(func(i: Dictionary) -> bool: return _named(i, either.get_string(1)) > 0.5 or _named(i, either.get_string(2)) > 0.5):
		return {}
	if _of_another_sort(said):
		return {}
	for row: Array in ASKS:
		var hit := YourWords._has(row[1], said)
		if hit == null:
			continue
		var x := ""
		for i in range(1, hit.get_group_count() + 1):
			if hit.get_string(i) != "":
				x = hit.get_string(i)
				break
		var out := _tell(row[0], x, said, hit)
		if not out.is_empty():
			out.what = row[0]
			return out
	return {}


const X := "((?:the |that |this |these |those |your |my |his |its |it|he |a |an )?[a-z0-9' -]*?)"
const MADE := "(?:made|make|built|build|drew|draw|painted|paint|created|create|sculpted|sculpt|did|do)"
const SMALLER := {"big": "smaller", "huge": "smaller", "tall": "smaller", "high": "smaller", "long": "smaller", "wide": "smaller", "tiny": "bigger", "small": "bigger", "little": "bigger", "dark": "brighter", "bright": "darker"}
const WEAK := ["is so", "feels", "points", "named how"]       # only when it isn't something people say anyway
const ASKS := [ # what, and how one says it. The first that fits something here counts
	["all names", "\\bwhat are (?:the names of (?:all )?(?:your|the|these|those) (?:things|sculptures|creations)|(?:they|these|those|your things) (?:all )?called)|\\bwhat (?:did|do) you (?:name|call) (?:them|these|those|your things)|\\b(?:tell me|what are) (?:their|the|all the) names\\b|\\bdo (?:they|your (?:things|sculptures)|these|those)(?: all)? have names\\b"],
	["name", "\\bwhat(?:'s| is) the name of " + X + "$|\\bwhat (?:do|did|would|should) (?:you|we|i) (?:call|name) " + X + "$|\\bwhat(?:'s| is) " + X + "(?:'s)? (?:called|named|name)$|\\bdoes " + X + " have a name$|\\bdid you (?:name|give a name to) " + X + "$|\\bwhat did you name " + X + "$"],
	["why name", "\\bwhy (?:is|did you|do you) (?:it |call |name )?" + X + " (?:called|named)\\b|\\bwhy (?:did|do) you (?:call|name) (?:it|" + X + ")\\b"],
	["color", "\\bwhat colou?rs? (?:is|are|does|do|did you (?:make|paint)) " + X + "(?: have)?$|\\bwhat(?:'s| is) the colou?r of " + X + "$"],
	["is color", "^(?:is|are) " + X + " (?:really |mostly )?(" + COLOR_WORDS + ")$"],
	["maker", "\\bwho(?:'s|'d| has| is)? (?:it (?:who|that) )?(?:actually )?" + MADE + " " + X + "$|\\bwhose (?:is|are) " + X + "$|\\bwhose [a-z]+ is " + X + "$|\\bwho(?:'s| is) the (?:maker|artist|builder|architect) (?:of|behind) " + X + "$|\\bwho does " + X + " belong to$|\\bwho(?:'s| is) " + X + " (?:by|from)$|\\bwho owns " + X + "$"],
	["maker", "^(?:is|are|was) " + X + " (?:yours|his|its|mine|made by you|made by him|the cat's|the raccoon's) or (?:his|yours|its|mine|by him|by you|the cat's|the raccoon's)$|^did (?:you|he|the cat|the raccoon) or (?:him|you|he|the cat|the raccoon) " + MADE + " " + X + "$"],
	["is a", "^(?:is|are) " + X + " (?:an?|really an?|supposed to be an?|your) ([a-z' -]{3,24})$"],
	["is yours", "^(?:hey |so |and |wait )*did (?:you|u) (?:really |actually )?" + MADE + " " + X + "(?: yourself| by yourself| all alone)?$|^(?:is|are) " + X + " (?:yours|your (?:work|art|creation|thing))$|^(?:is|are) (?:that|this|it) (?:your " + X + ")$"],
	["is theirs", "^did (?:the )?(?:raccoon|cat|he|she|they|i) " + MADE + " " + X + "$|^is " + X + " (?:his|hers|mine|the raccoon's|the cat's)$"],
	["bigger", "^(?:is|are) " + X + " (?:bigger|taller|smaller|shorter|older|newer|larger|wider|nicer|better|prettier) than (.+)$"],
	["which", "\\b(?:which|what)(?: (?:one|[a-z]+)s?)? (?:here |of (?:them|these|those|your things) )?(?:is|are|was|do you (?:like|love|prefer)|did you (?:make|build|like)) (?:the |your |you )?(?:made |built )?((?:biggest|largest|tallest|smallest|tiniest|shortest|oldest|newest|latest|first|last|favou?rite|best|worst|prettiest|bigger|taller|smaller|older|newer|better|nicer|prettier|most)\\b.*)$"],
	["size", "\\bhow (?:big|tall|high|wide|long|large|heavy|small|deep) (?:is|are|did you (?:make|build)) " + X + "$|\\bwhat size is " + X + "$|\\bhow many (?:blocks|cubes|pieces) (?:is|are|does|did) " + X + "(?: (?:made of|have|made out of|take))?$"],
	["any", "^(?:is|are) there (?:an?|any|some) " + X + "(?: (?:here|in here|around|around here|somewhere|anywhere))?$|^do you have (?:an?|any|some) " + X + "$|^have you (?:got|made|built|seen) (?:an?|any) " + X + "(?: yet)?$"],
	["count", "\\bhow many " + X + " (?:are|do|did|have|does)\\b.*$|\\bis there (?:only )?(?:more than )?one " + X + "$|^count " + X + "$"],
	["old", "\\b(?:when|how long ago) (?:did you|was|were) (?:make |build |draw |paint )?" + X + "(?: (?:made|built|finished|painted|drawn))?$|\\bhow old (?:is|are) " + X + "$|\\bhow long did " + X + " take(?: you)?(?: to (?:make|build|finish))?$|\\bhow long did (?:it|you) take (?:you )?(?:to|for) (?:make|build|draw|paint|finish) " + X + "$"],
	["moved", "^(?:hey |so |and |wait |ok )*(?:who(?:'s|'d| has| is)? (?:been )?(?:just )?(?:moved|moving|took|taken|touched|touching|stole|stolen|broke|broken|hid|hidden|pushed|knocked over|turned|put)|(?:did|have) (?:you|he|the cat|the raccoon|somebody|someone|anybody|anyone) (?:just )?(?:move|moved|take|taken|touch|touched|steal|stolen|hide|hidden|push|pushed|turn|turned)) " + X + "(?: away| here| there| around| over here| over there)*$"],
	["new", "^(?:hey |oh |wait |wow |hm+ |and |so )*(?:(?:is|are) " + X + " (?:brand |all )?new(?: here)?|(?:i(?:'ve| have)?(?: never| not| haven't)?|i haven't|never|haven't) (?:even |ever )?(?:seen|noticed|saw) " + X + " (?:one )?(?:before|yet|until now)|since when (?:is|are|do (?:we|you) have) " + X + "(?: here| there)?|was " + X + " (?:always )?(?:here|there)(?: before| yesterday| all along)?|when did " + X + " (?:get here|show up|appear)|did you just (?:make|build|finish|put up) " + X + ")$"],
	["does", "^(?:hey |so |and |but |ok |wait )*(?:(?:does|can|will) " + X + " (?:do (?:anything|something|stuff|tricks)|work|move|open|make (?:a )?(?:sound|noise)s?|light up|have a (?:function|use|purpose))|what (?:does|can|will) " + X + " (?:even |actually )?do|what can (?:i|you|we) do with " + X + "|(?:is|are) " + X + " (?:useful|good for (?:anything|something)))$"],
	["better", "^(?:wow |and |but |so )*" + X + " (?:is|are|looks|look|seems|turned out) (?:so |way |much |a lot |a bit |even |kind of )*(bigger|taller|smaller|shorter|older|newer|larger|wider|nicer|better|prettier|cooler|cuter|uglier|worse|funnier|scarier) than (.+)$|^(?:and |but |so )*i (?:really |think i |kind of )?(?:like|love|prefer) " + X + " (more|better|over)(?: than)? (.+)$"],
	["lost in", "^(?:and |so |help |haha |wow )*i(?:'m| am| got| was| keep getting| almost got| just got) (?:a bit |totally |so )?lost in " + X + "$"],
	["why", "\\bwhy (?:did|do|have) you (?:" + MADE + "|put up|want) " + X + "$|\\bwhy (?:is|are) " + X + " (?:here|there|so [a-z]+|like that|" + COLOR_WORDS + ")$|\\bwhy did you (?:put|place|leave|move|set) " + X + " (?:here|there|down|away|over there|over here|next to .+|in .+|on .+)$|\\bwhat(?:'s| is) " + X + " (?:for|good for|about)$|\\bwhat(?:'s| is) the (?:point|meaning|purpose|story|idea) (?:of|with|behind) " + X + "$|\\bwhat does " + X + " (?:mean|stand for|do)(?: to you)?$|\\bwhere did you get the idea for " + X + "$|\\bwhat inspired " + X + "$|\\bwhat made you (?:make|build|draw|paint) " + X + "$"],
	["where", "\\b(?:where(?:'s| is| are|'re| did (?:you|he|the raccoon|the cat) (?:put|move|take|leave)| did) |what happened to |have you seen |do you know where |i can(?:'t| not) find |i(?:'m| am) looking for |help me find )" + X + "(?: go| is| gone| now| at)*$"],
	["beside", "\\bwhat(?:'s| is| do you have| stands) (?:standing |sitting )?(?:next to|beside|near|by|behind|on top of|on|in front of|under) " + X + "$"],
	["inside", "\\bwhat(?:'s| is| do you (?:keep|have)| can i find|(?: all)? is there)(?: all)? (?:in|inside|inside of) " + X + "$|\\bwhat " + X + " (?:is|are) in (?:the|your) .+$|\\bis there anything in " + X + "$|^(?:so |and |ok |hey )*what(?:'s| is) inside()$"],
	["lives", "\\bwho (?:lives|sleeps|is|works|stays) (?:in|inside) " + X + "$|\\bwho(?:'s| is) " + X + " for$"],
	["like it", "\\b(?:do|did) you (?:still |really |actually |even )?(?:like|love|hate|enjoy|care about) " + X + "$|\\bwhat do you think (?:about|of) " + X + "$|\\bhow do you feel about " + X + "$|\\bare you (?:happy|proud|satisfied) (?:with|of|about) " + X + "$|\\bhow do you like " + X + "$"],
	["done", "^(?:is|are) " + X + " (?:done|finished|ready|complete|broken|okay|good|real|alive|heavy|soft|hard)(?: yet| already| now)?$|^did you (?:finish|complete) " + X + "$|^how(?:'s| is) " + X + " (?:coming along|going|doing)$|^when (?:will|is|are) (?:you (?:finish|be done with) )?" + X + "(?: (?:be |going to be )?(?:done|finished|ready|complete))?$|^(?:is|are) (?:you |he )?(?:done|finished) (?:with )?" + X + "$"],
	["named how", "^how(?:'s| is| are) " + X + "(?: (?:doing|today|feeling|going|now))?$"],
	["how made", "\\bhow (?:did|do|have) (?:you|he|they) (?:ever |even )?(?:make|made|build|built|do|draw|paint|sculpt|create) " + X + "$|\\bhow (?:is|was|are|were) " + X + " (?:made|built|done|painted)$|\\bhow does " + X + " work$|\\bwas " + X + " (?:hard|difficult|easy) to (?:make|build)$"],
	["material", "\\bwhat(?:'s| is| are) " + X + " (?:made (?:out )?(?:of|from)|built (?:out )?(?:of|from))$|\\bwhat did you (?:make|build) " + X + " (?:out of|from|with)$|\\bis " + X + " (?:made (?:out )?of|really) [a-z ]+$"],
	["what", "^(?:hey |so |and |ok |but |wait )*(?:what(?:'s| is| are|'re| kind of thing is)|tell me (?:more |something )?about|do you know what|what do you know about|describe) " + X + "(?: (?:supposed to be|meant to be|over there|there|here|exactly|even|again|right here|is))*$"],
	["looks like", "\\bwhat (?:does|do) " + X + " look like$"],
	["is so", "^(?:is|are|isn't|aren't) " + X + " (?:so |really |very |quite |kind of |a bit |a little |too )*(huge|big|tall|high|tiny|small|little|long|wide|round|pointy|spiky|flat|old|new|colou?rful|bright|dark|funny|fancy|soft|shiny|fluffy|lonely|sad|happy|sleepy|alive|friendly|expensive|warm|cold)$"],
	["is so", "^(?:wow |oh |omg |whoa |hey |and |haha |but |hm )*" + X + " (?:is|are|looks|look|seems|got) (?:so |really |very |super |pretty |quite |just |kind of |a bit |a little |too |way |much )*(huge|big|bigger|tall|high|tiny|small|little|long|wide|round|pointy|spiky|flat|heavy|old|new|colou?rful|bright|dark|funny|fancy|simple|complicated|different|soft|shiny|fluffy|lonely|sad|happy|sleepy|alive|friendly|serious|expensive|important|full|clean|dirty|warm|cold|" + COLOR_WORDS + ")\\b.*$"],
	["praise", "^(?:wow |oh |omg |whoa |hey |and |haha |aww |ok |yes |no )*(?:i (?:really |absolutely |just |totally |also )*(?:like|love|adore) |(?:nice|cool|great|cute|beautiful|awesome|amazing|pretty|lovely|sweet) )" + X + "(?: (?:you (?:just )?(?:made|built|drew|painted)|so much|a lot|too|here|there|over there))*$|^(?:wow |oh |omg |whoa |hey |and |haha |aww )*" + X + " (?:is|are|looks|look|turned out|came out|seems) (?:so |really |very |super |pretty |quite |just |actually |absolutely |kind of |such a )*(?:cute|nice|cool|great|good|beautiful|awesome|amazing|pretty|lovely|perfect|adorable|gorgeous|impressive|incredible|fantastic|sweet|neat|wonderful|well made|my favou?rite|the best|interesting|clever|genius|fire|lit|sick|dope|epic|rad|stunning|perfect)\\b.*$|^(?:wow |oh )*what an? (?:cute|nice|cool|great|beautiful|awesome|amazing|pretty|lovely) " + X + "$"],
	["not one", "^(?:but |oh |no |hey |hm )*(?:that|this|it)(?:'s| is| does| do) ?(?:not|n't)(?: really| even)? (?:look like )?(?:an? |the )([a-z' -]{3,24})$|^(?:that|this|it) (?:doesn't|does not|isn't|don't) (?:really |even )?(?:look like |look anything like )?(?:an? |the )([a-z' -]{3,24})$"],
	["unkind", "^(?:oh |hey |and |but |no |sorry )*(?:i (?:really |just )*(?:do not|don't|hate|dislike) (?:like |love )?)" + X + "$|^(?:oh |hey |and |but |no |sorry )*" + X + " (?:is|are|looks|look|turned out|seems) (?:so |really |very |super |pretty |quite |just |kind of |a bit |a little )*(?:ugly|bad|boring|gross|terrible|awful|weird|strange|creepy|wrong|scary|messy|odd|stupid|dumb|lame|not (?:good|nice|right|great)|crooked|empty)\\b.*$"],
	["feels", "^(?:is|are|does|do|can|could|will|would|has|have|was|did) " + X + " ([a-z].{1,40})$"],
	["points", "^(?:hey |ok |so |no |i mean |i meant |look at |see |about |and )*((?:the|that|this|those|these|your|my) (?!(?:[a-z]+n't|sounds?|looks?|seems?|means?|is|was|are|were|would|will|makes?|made|feels?|happen(?:s|ed)?|took|takes|works?|worked|goes|went|hurts?|has|had|could|can|must|might|should|does|did|depends|explains)\\b)[a-z0-9' -]{3,60}|[a-z'-]{2,16})$"],
]


## Whom you mean, or whom to ask about. {"item"} or {"ask": [...]} or {"b"} or {"missing"} or {}.
func _which(x: String, said: String) -> Dictionary:
	x = x.strip_edges()
	if x.ends_with(" that") or x.ends_with(" which"): # "the thing that is red" is all one thing
		return {}
	if x == "one" and _spoken_of().is_empty() and _m.talking.now.is_open() and _m.talking.now.about != "" or YourWords._has("^you (?!made)", x):
		return {}
	if x in ["it", "that", "this", ""] and _breath.is_empty() and _spoken_of().is_empty() and not _building_spoken_of().is_empty():
		return {"b": _building_spoken_of()}
	if x == "it" and _breath.is_empty() and _spoken_of().is_empty() and _m.talking.now.is_open() and not _m.deeds.latest.is_empty(): # what you ordered, not what stands here
		return {}
	if x in ["you", "me", "i", "yourself", "he", "she", "him", "her", "they", "we", "us", "your name", "your", "my", "a", "the", "there", "here", "up", "wrong", "going", "new", "next", "good", "on"] or YourWords._has("^(?:the |that )?(?:raccoon|cat|kitty|creator|world|weather|time|name|computer|internet|game)$", x):
		return {}
	if YourWords._has("^the (?:matter|point|problem|difference|plan|deal|time|weather|rush|hurry|occasion|catch|trick|secret|reason|matter with|deal with)\\b", x):
		return {}
	if YourWords._has("^(?:the|that|this|those|these) (?:[a-z]+ )?(?:man|men|guys?|dude|woman|women|girls?|boys?|person|people|kids?|lady|ladies|teacher|boss|doctor|neighbor|movie|song|game|show|book|food|class|school|store|shop|job|weather|news|word|idea|joke|story|noise|sound|smell|question|answer)$", x) and not pick(x, [], false).named: # "i don't like that man"
		return {}
	if YourWords._has("^(?:it|this|that) (?:here|there|in here)$", x): # "do you like it here"
		return {}
	if x in ["", "it", "that", "this", "that one", "this one", "them", "those", "these", "that thing", "this thing", "the thing"]:
		if not _breath.is_empty():
			return {"item": _breath}
		var one := pick(x if x != "" else "it")
		return {"item": one.items[0]} if one.items.size() == 1 else {}
	if YourWords._has("^(?:an?|some|any) ", x):
		var made := pick(x.substr(x.find(" ") + 1), [], false) if YourWords._has("\\b(?:you|he|raccoon|cat) (?:make|made|build|built|draw|drew|paint|painted|sculpt)\\b|\\bdid i\\b", said) else {"items": [], "named": false}
		return {"item": made.items[0]} if made.named else {}
	var here := YourWords._has("^(?:the|that|this|those|these|your|my|his|its)\\b|\\b(?:one|ones|there|here)\\b", x) != null or own_names().has(x)
	var b := building_in(x)
	var it := pick(x, [], here)
	var a_thing := YourWords._has("^(?:the |that |this |a )?(?:[a-z]+ ){0,2}(?:thing|one|ones|sculpture|statue|painting|drawing|picture|creation|figure|animal)\\b", x) != null
	if not b.is_empty() and (it.items.is_empty() or not it.named and not a_thing):
		return {"b": b}
	if it.items.is_empty():
		return {"missing": it.missing} if it.missing != "" and here else {}
	var end := x.get_slice(" ", x.get_slice_count(" ") - 1)
	if not it.named and x.contains(" ") and YourWords._has(A_THING, end) == null and YourWords._has(A_PICTURE, end) == null and not end in ["one", "ones", "there", "here", "made", "guy", "fellow", "up", "back"] and YourWords._has("\\b(?:%s)\\b|\\b(?:with|that|which|has|by|in|on|next|you|i|he|near|behind)\\b.* " % COLOR_WORDS, x) == null: # "that noise"
		return {}
	if not here and not it.named:
		return {}
	if not here and not Array(x.split(" ")).any(func(w: String) -> bool: return own_names().has(w)): # "whales": those in general
		return {}
	if it.items.size() > 1:
		return {"ask": it.items}
	return {"item": it.items[0]}


## What there is to say about it.
func _tell(what: String, x: String, said: String, hit: RegExMatch) -> Dictionary:
	var cat := _m.whose == "cat"
	var out := func(says: String, tone := "plain", item := {}) -> Dictionary:
		if not item.is_empty():
			last = int(item.get("id", -1))
		return {"says": says, "tone": tone, "item": item, "about": World.name_of(item) if not item.is_empty() else "", "ask": []}
	match what:
		"all names":
			var named := _world().items.filter(func(i: Dictionary) -> bool: return i.has("own"))
			var mine := named.filter(func(i: Dictionary) -> bool: return World.maker_of(i) == _m.whose)
			var some: Array = (mine if not mine.is_empty() else named).slice(-3).map(func(i: Dictionary) -> String: return "%s the %s" % [i.own, World.name_of(i)])
			if some.is_empty():
				return out.call("they don't have any yet. do you want to give one a name?" if cat else "names? they're %d things. give me a hint which." % things().size(), "idea")
			return out.call("%s.%s" % [", ".join(PackedStringArray(some)), " and more." if named.size() > some.size() else ""], "happy")
		"which":
			var all := things()
			var noun := YourWords._has("\\b(?:which|what) ([a-z]+)", said)
			if _of_another_sort(said):
				return {}
			var it := pick("the %s %s" % [_as_most(x), noun.get_string(1) if noun and not noun.get_string(1) in ["one", "ones", "is", "are", "thing", "was", "do", "did", "of", "here"] else "one"])
			if it.items.is_empty() or all.is_empty():
				return {}
			var item: Dictionary = it.items[0]
			var alike := all.filter(func(i: Dictionary) -> bool: return World.name_of(i) == World.name_of(item))
			var it_is: String = apart([item] + alike.filter(func(i: Dictionary) -> bool: return not is_same(i, item)))[0] if alike.size() > 1 and not item.has("own") else called(item)
			return out.call("%s. %s." % [it_is, _where_short(item)], "idea", item)
		"count":
			return _count(x, said, out)
		"any":
			x = RegEx.create_from_string("\\s+(?:here|in here|around|around here|somewhere|anywhere|yet)$").sub(x, "")
			var word := Kinds.one(x.get_slice(" ", x.get_slice_count(" ") - 1))
			if not Kinds.is_a_thing(word) or Talking.NOT_MADE.has(word) or YourWords._has(A_THING, word):
				return {}
			var there := things().filter(func(i: Dictionary) -> bool: return _named(i, word) >= 0.55)
			if there.is_empty():
				return out.call("no. there is no %s here. should i make one?|not yet. do you want %s?" % [word, Cards.a(word)] if cat else "no %s yet. want one?|a %s? no. should i order one?" % [word, word], "idea").merged({"offers": word})
			var item: Dictionary = there[0]
			return out.call(("yes. %s. %s." if there.size() == 1 else "%d. %s is one. %s." % [there.size(), "%s", "%s"]) % [called(item), _where_short(item)], "happy", item)
	if what in ["points", "what", "name"] and not pick(x, [], false).named and Kinds.is_a_thing(x.get_slice(" ", x.get_slice_count(" ") - 1)) and YourWords._has(A_THING + "|" + A_PICTURE + "|\\b(?:next to|beside|near|by|on|in|with|from|you)\\b", x) == null: # "that noise", "the quick brown fox"
		return {}
	var w := _which(x, said)
	if w.is_empty():
		return {}
	if w.has("missing"):
		if what in ["points", "feels", "is so", "not one", "named how", "is a", "material"]:
			return {}
		if what in ["what", "like it", "praise", "unkind", "done"] and not YourWords._has("^(?:that|this) ", x):
			return {}
		return out.call("there is no %s here. should i make one?|a %s? i can't see one. do you want one?" % [w.missing, w.missing] if cat else "no %s around here. want one?|a %s? must have missed it. should i order one?" % [w.missing, w.missing], "idea").merged({"offers": w.missing})
	if what == "points" and pick(x, [], false).missing != "":
		return {}
	if w.has("ask"):
		if what in ["where", "why", "like it", "praise", "unkind", "done", "how made", "old", "is so", "feels", "name", "looks like", "is a", "not one", "points", "moved", "new", "does", "better", "lost in"]: # the likeliest. Only an order is worth asking back
			w = {"item": w.ask[0]}
		elif what in ["what"] and w.ask.size() > 1:
			return out.call("there are %d. %s" % [w.ask.size(), " and ".join(PackedStringArray(apart(w.ask).slice(0, 3)))], "idea").merged({"ask": w.ask}, true)
		else:
			var ways := apart(w.ask)
			return out.call("which one? %s?" % " or ".join(PackedStringArray(_few(ways))), "idea").merged({"ask": w.ask, "again": said, "x": x}, true)
	if what == "named how" and (w.has("ask") or w.has("b") or not w.item.has("own")):
		return {}
	if what in WEAK and x in ["it", "this", "that", ""] and _spoken_of().is_empty() or what in WEAK and x.begins_with("there"):
		return {}
	if what == "is a" and (x in ["it", "this", "that", ""] and _spoken_of().is_empty() or hit and YourWords._has("^(?:good |bad |real |video |computer |great )*(?:game|dream|joke|test|trick|simulation|lie|idea|question|promise|deal|threat|secret|problem|world|sign)\\b", hit.get_string(2))): # "is this a game?"
		return {}
	if what == "points" and YourWords._has("\\b(?:is|are|was|were|do|does|did|can|will|has|have|had|for|to|of|i|you|we|me)\\b", x):
		return {}
	if what == "points" and (x.split(" ", false).size() > 9 or not w.has("item") and not w.has("ask") or w.has("item") and x in ["it", "that", "this", "one", "that one", "this one"]):
		return {}
	if w.has("b"):
		last = -1
		last_b = int(w.b.get("id", -1))
		return _tell_building(what, w.b, out, hit)
	return _tell_thing(what, w.item, said, hit, out)


static func _as_most(x: String) -> String:
	for row: Array in [["bigger", "biggest"], ["taller", "tallest"], ["smaller", "smallest"], ["older", "oldest"], ["newer", "newest"], ["better", "best"], ["nicer", "nicest"], ["prettier", "prettiest"], ["larger", "largest"], ["shorter", "shortest"]]:
		x = RegEx.create_from_string("\\b%s\\b" % row[0]).sub(x, row[1])
	return x


func _count(x: String, said: String, out: Callable) -> Dictionary:
	var cat := _m.whose == "cat"
	x = x.strip_edges()
	var b := {}
	var inside := YourWords._has("\\b(?:in|inside) (?:the |your |that |this )?([a-z' -]{3,30})$", said)
	if inside:
		b = building_in(inside.get_string(1))
	var some := things()
	if not b.is_empty():
		var area := Blueprint.area_of(Buildings.plan_of(b))
		some = some.filter(func(i: Dictionary) -> bool: return area.has_point(World.spot_of(i)))
	if YourWords._has("\\bdid you|\\bhave you", said):
		some = some.filter(func(i: Dictionary) -> bool: return World.maker_of(i) == _m.whose)
	x = RegEx.create_from_string("\\s+(?:here|in here|around|around here|somewhere|anywhere)$").sub(x, "")
	var word := Kinds.one(x.get_slice(" ", x.get_slice_count(" ") - 1))
	if YourWords._has("^(?:houses|buildings|rooms|towers)$", x) and Buildings.kind_in(x.trim_suffix("s")) != "":
		var n := _world().buildings.done().size()
		return out.call("%d so far." % n if cat else "%d. and i'm not done." % n, "idea")
	if YourWords._has(A_THING, x):
		return out.call("%d. i know every one of them." % some.size() if cat else "%d. i counted this morning." % some.size(), "idea")
	if YourWords._has(A_PICTURE, x):
		var n := some.filter(func(i: Dictionary) -> bool: return i.type == "drawing").size()
		return out.call("%d on canvas." % n, "idea")
	if YourWords._has("\\b(%s)\\b" % COLOR_WORDS, x):
		var c := YourWords._has("\\b(%s)\\b" % COLOR_WORDS, x).get_string(1)
		some = some.filter(func(i: Dictionary) -> bool: return not colors_of(i).is_empty() and SAME_COLOR.get(colors_of(i)[0], [colors_of(i)[0]]).slice(0, 3).has(c))
		return out.call("%d %s ones, i think." % [some.size(), c], "idea")
	var same := some.filter(func(i: Dictionary) -> bool: return Kinds.fits(World.name_of(i).to_lower(), word) > 0.6)
	if same.is_empty():
		if not Kinds.is_a_thing(word):
			return {}
		return out.call("none. not yet." if cat else "zero %s. want me to change that?" % Cards.plural(word), "idea").merged({"offers": word})
	last = int(same[0].get("id", -1))
	return out.call("%s. %s." % ["one" if same.size() == 1 else str(same.size()), " and ".join(PackedStringArray(apart(same.slice(0, 3)))) if same.size() > 1 and same.size() < 4 else (called(same[0]) if same.size() == 1 else "i know them all apart")], "idea")


func _where_short(item: Dictionary) -> String:
	var next := neighbor(item)
	var b := _world().buildings.around(World.spot_of(item))
	if World.spot_of(item).distance_to(CatMind._flat(_m._player.position)) < 2.5:
		return "right next to you"
	if not next.is_empty():
		return "next to %s" % called(next)
	return "in the %s" % b.name if not b.is_empty() else "over there"


func _tell_building(what: String, b: Dictionary, out: Callable, hit: RegExMatch) -> Dictionary:
	var cat := _m.whose == "cat"
	var plan := Buildings.plan_of(b)
	var area := Blueprint.area_of(plan)
	var name: String = "the " + str(b.name).trim_prefix("the ")
	var inside := things().filter(func(i: Dictionary) -> bool: return area.has_point(World.spot_of(i)))
	match what:
		"maker", "is yours", "is theirs":
			return out.call("he did. every wall of it." if cat else "me. every wall. by paw.", "happy")
		"size":
			return out.call("%d steps one way and %d the other." % [roundi(area.size.x), roundi(area.size.y)], "idea")
		"color", "is color":
			var paint: Variant = plan.get("manner", {}).get("paint", "")
			return out.call("%s, on the walls." % paint if paint is String and paint != "" else ("a bit of everything. go and look at it slowly." if cat else "i call it building color."), "idea")
		"inside", "beside":
			if inside.is_empty():
				return out.call("nothing yet. it's waiting." if cat else "air. good air, though.", "plain")
			var names: Array = inside.slice(0, 4).map(func(i: Dictionary) -> String: return World.name_of(i))
			return out.call("%s.%s" % [", ".join(PackedStringArray(names)), " and %d more." % (inside.size() - names.size()) if inside.size() > names.size() else ""], "idea")
		"lives":
			return out.call(("%s live there. and i visit." if cat else "%s. they don't pay rent.") % Cards.plural(World.name_of(inside[0])) if not inside.is_empty() else "nobody yet.", "idea")
		"why":
			var why := Exchange.first_part(str(b.get("why", "")))
			return out.call(why if why != "" else ("it's for %s. they needed a roof." % b.get("for", name) if str(b.get("for", "")) != "" else "every place needs one."), "idea")
		"like it", "praise":
			return out.call("i like it in there. it's quiet, with corners.|he did that well. don't tell him." if cat else "it's one of my best. look at the corners.|thank you. the door was hard.", "happy")
		"unkind":
			return out.call("i'll tell him, but softly." if cat else "hm. what would you change? say it, i have my pencil.", "plain")
		"name":
			return out.call("%s. it says so on the sign." % b.name, "plain")
		"is so":
			var how := hit.get_string(hit.get_group_count())
			return out.call("yes. i counted the steps once." if cat else "%s? thank you. it was that or boring." % how, "happy")
		"how made":
			return out.call("he puts sticks around it first. then it grows." if cat else "stakes, floor, walls, roof. in that order. i tried the other one once.", "idea")
		"material":
			var m := Manner.told(plan.get("manner", {}))
			return out.call(m if m != "" and m.length() < 78 else ("cubes, and a lot of him." if cat else "blocks, beams and very little sleep."), "idea")
		"done":
			return out.call("yes. you can go in." if b.phase == "done" else ("not yet. he's still at it." if cat else "nearly. mind the wet parts."), "plain")
		"what", "looks like":
			return out.call(("that's %s. there's %s in it." if cat else "%s. my work. with %s inside.") % [name, "%d things" % inside.size() if inside.size() != 1 else "one thing"], "idea")
		"lost in":
			return out.call("oh. then you've seen the parts nobody sees. was it nice there?|follow the light next time. or call. i hear you through walls." if cat else "that's a compliment! only big places can lose people.|i'll put up signs. 'out: this way.' no promises.", "happy")
		"new":
			var last_one: bool = _world().buildings.list.all(func(o: Dictionary) -> bool: return int(o.get("id", 0)) <= int(b.get("id", 0)))
			return out.call(("yes. he just finished it. go in, it's still quiet." if cat else "newest one we've got! you can still smell the plans.") if last_one else ("no. it was here before. it only looks different when the light turns." if cat else "that? a classic. it's been here for ages."), "happy")
		"does":
			return out.call("it keeps the inside in. and it's nice when it rains somewhere." if cat else "it stands. all by itself. do you know how hard that is?", "idea")
		"better":
			return out.call("i'll tell him. he'll walk on his toes all day." if cat else "say that again. slowly. i want to remember every word.", "happy")
		"moved":
			return out.call("houses don't move. i watched one for a whole night." if cat else "a building? moved? i'm good, but not that good. yet.", "idea")
		"where":
			return out.call("come. it's this way." if cat else "follow the tail. it's a good one.", "happy").merged({"lead": {"name": b.name, "at": _world().ground.nearest_free(area.get_center()), "b": b}})
	return {}


func _tell_thing(what: String, item: Dictionary, said: String, hit: RegExMatch, out: Callable) -> Dictionary:
	var cat := _m.whose == "cat"
	var maker := World.maker_of(item)
	var mine := maker == _m.whose
	var name := World.name_of(item)
	var it := called(item)
	var colors := colors_of(item)
	var size := big_of(item)
	var verb := "painted" if item.type == "drawing" else "made"
	match what:
		"name":
			if item.has("own"):
				return out.call("%s. it looks like one, no?|that's %s." % [item.own, item.own] if cat else "%s. it picked it itself. nearly.|%s. good name, no?" % [item.own, item.own], "happy", item)
			if maker == "you" and not item.has("called"):
				return {}
			var own := Naming.name_it(item, _m)
			return out.call("it doesn't have one. hm. %s. from now on it's %s." % [own, own] if cat else "none yet. let me look at it. %s. done." % own, "idea", item)
		"why name":
			return out.call(str(item.get("named_for", "")) if item.has("named_for") else ("it felt like one." if cat else "look at it. what else?"), "idea", item)
		"color":
			var first := " and ".join(PackedStringArray(colors.slice(0, 2)))
			return out.call(("%s. mostly the first." if colors.size() > 1 and cat else "%s.") % first if not colors.is_empty() else "all of them, i think.", "idea", item)
		"is color":
			var c := hit.get_string(hit.get_group_count())
			var at := -1
			for i in colors.size():
				if at < 0 and SAME_COLOR.get(colors[i], [colors[i]]).slice(0, 3).has(c):
					at = i
			return out.call(("yes. %s." % c if at == 0 else ("a bit. mostly %s." % colors[0] if at > 0 else "no. it's %s. in my eyes." % (colors[0] if not colors.is_empty() else "something else"))), "plain", item)
		"maker":
			if maker == "you":
				return out.call("you did. don't you remember?|you. with those big hands.", "happy", item)
			if YourWords._has("\\bwhose\\b", said):
				return out.call(("mine. i made it, so it knows me.|mine. you can use it, too." if cat else "mine! says so on the inside.|mine. but i share. a bit.") if mine else ("his. but everybody's allowed in.|his. i sit in it when he isn't looking." if cat else "the cat's. it pretends it doesn't care."), "happy" if mine else "plain", item)
			return out.call(("me. i %s it." % verb if cat else "me. who else has paws like that?") if mine else ("he did. he's proud of it." if cat else "the cat. it took its time."), "happy" if mine else "plain", item)
		"is yours":
			if maker == "you":
				return out.call("no, that's yours.|you made that one." if cat else "i wish. that's your work.", "plain", item)
			return out.call(("yes. all of it, from the bottom up.|yes. do you like it?" if cat else "of course. look how good it is.|yes. every cube.") if mine else ("no. that's his." if cat else "no, that's the cat's. i'd have made it bigger."), "happy" if mine else "plain", item)
		"is theirs":
			var asked: String = "you" if YourWords._has("\\b(?:i|mine)\\b", said) else ("raccoon" if YourWords._has("\\braccoon", said) else ("cat" if YourWords._has("\\bcat", said) else ("raccoon" if cat else "cat")))
			return out.call("yes." if asked == maker else ("no, that was %s." % {"you": "you", _m.whose: "me"}.get(maker, "him" if cat else "the cat")), "plain", item)
		"bigger":
			var other := pick(hit.get_string(hit.get_group_count()))
			if other.items.is_empty():
				return {}
			var o: Dictionary = other.items[0]
			var way := YourWords._has("\\b(bigger|taller|smaller|shorter|older|newer|larger|wider|nicer|better|prettier)\\b", said).get_string(1)
			var most: String = {"bigger": "big", "larger": "big", "wider": "big", "taller": "tall", "smaller": "small", "shorter": "low", "older": "old", "newer": "new"}.get(way, "loved")
			var is_so := _measure(item, most) > _measure(o, most)
			return out.call(("yes. %s is %s." % [it, way] if is_so else "no. %s is %s." % [called(o), way]) + ("" if most != "loved" else " to me."), "plain", item)
		"size":
			var blocks := World.design_of(item.recipe).cells.size() if item.type == "piece" else 0
			if YourWords._has("\\bhow many\\b", said) and blocks > 0:
				return out.call("%d. i counted while i did it." % blocks if mine else "%d or so." % blocks, "idea", item)
			var tall := "%.1f" % maxf(size.y, 0.1)
			var words := "taller than you" if size.y > 1.75 else ("up to your belly" if size.y > 0.95 else ("up to your knee" if size.y > 0.45 else "it fits under a chair"))
			return out.call("%s. %s meters." % [words, tall] if cat else "%s meters. %s. i measured twice." % [tall, words], "idea", item)
		"old":
			var born: float = item.get("born", -1.0)
			var days := int((_m._world.feelings.age - born) / 86400.0) if born >= 0.0 else -1
			if YourWords._has("\\bhow long did\\b", said):
				return out.call("until it was right.|a while. some cubes didn't want to." if cat else "one afternoon and three snacks.|long enough. look at it.", "idea", item)
			var newer := things().filter(func(i: Dictionary) -> bool: return _when(i) > _when(item)).size()
			var ago := "just now. it's the newest." if newer == 0 else ("a little while ago. there are %d newer things." % newer if days < 1 else ("yesterday." if days == 1 else "%d days ago." % days))
			return out.call(ago, "idea", item)
		"why":
			var why := Exchange.first_part(str(item.get("why", "")))
			if maker == "you":
				return out.call("you made it. you tell me.|i was going to ask you that." if cat else "your work, your reasons. i'm curious, though.", "idea", item)
			if not mine:
				return out.call(("ask him. i think he just wanted to see it." if cat else "ask the cat. it won't tell you, but ask.") if why == "" else why, "idea", item)
			return out.call(why if why != "" else ("i wanted to see it from the back, too.|it was in my head. now it isn't alone." if cat else "somebody had to. and i do it best.|why not? it's a good %s." % name), "idea", item)
		"moved":
			var by := str(item.get("moved", ""))
			if by == "":
				return out.call("nobody. it stands where it always stood. maybe you're the one who moved.|not me. it looks at me like before." if cat else "nobody touched it. i'd know, i've got chalk marks.|not guilty. for once.", "plain", item)
			if by == "you":
				return out.call("you did. i saw it. it was all right.|you. with your big hands. it held on." if cat else "you! caught you! ... it's fine there, though.|you did. nice try, detective.", "happy", item)
			return out.call(("me. it wanted to see something else.|i did. carefully. do you miss it there?" if cat else "me. it was in the way of an idea.|guilty. it looks better there, admit it.") if by == _m.whose else ("he did. he measured first, i heard it.|him. he can't leave a thing standing." if cat else "the cat. it carries things around like kittens.|ask the cat. look at that innocent face."), "idea", item)
		"new":
			var newer_ones := things().filter(func(i: Dictionary) -> bool: return _when(i) > _when(item)).size()
			if maker == "you":
				return out.call("you made it. you must know how new it is." if cat else "you tell me! that's your work.", "happy", item)
			if newer_ones <= 1:
				return out.call(("yes. it's still a bit surprised to be here.|yes! you saw it. %s only just started standing." if mine else "yes. he only just put it down. walk around it.|new, yes. it still smells of him.").replace("%s", it) if cat else ("fresh from the bench! what do you think?|brand new. careful, it still has that new-block smell." if mine else "new, yes. the cat's been grinning all day about it.|just in. the cat did that one."), "happy", item)
			return out.call("no. it stood here the whole time, very quietly.|not so new. but if you see it now, it's new for you." if cat else "that? old news. where were you looking?|nope. been here a while. it's good at hiding in plain sight.", "idea", item)
		"does":
			var way := YourWords._has("\\b(work|move|open|sound|noise|light up)\\b", said)
			var asks_how: String = way.get_string(1) if way else ""
			if asks_how in ["move", "open"]:
				return out.call("%s? not by itself. i can carry it, if you say where.|no. it only looks like it could. that's enough for me." % it if cat else "%s? only if i push. say where to.|no hinges, no wheels. i could make one that does, though." % it, "idea", item)
			return out.call("it stands there, and then one feels better. that's what it does.|it holds the corner together. go away from it, and you'll feel it.|you can pick it up, and turn it, and give it to somebody." if cat else "it looks good and asks for nothing. i wish everybody was like that.|you can carry it, throw it, or look at it. please look at it.|it fills a hole you didn't know was there.", "idea", item)
		"better":
			var than := hit.get_string(3) + hit.get_string(6)
			var how := YourWords._has("\\b(bigger|taller|smaller|shorter|older|newer|larger|wider|nicer|better|prettier|cooler|cuter|uglier|worse|funnier|scarier|more|over)\\b", said).get_string(1)
			var o := pick(than, [], false)
			if o.items.is_empty() or is_same(o.items[0], item):
				return {}
			var other_one: Dictionary = o.items[0]
			var that := called(other_one)
			var most: String = {"bigger": "big", "larger": "big", "wider": "big", "taller": "tall", "smaller": "small", "shorter": "low", "older": "old", "newer": "new"}.get(how, "loved")
			if most != "loved":
				return out.call(("yes. you've got good eyes. %s only pretends." % that if cat else "yep. measured it myself. %s is still growing. in its head." % that) if _measure(item, most) > _measure(other_one, most) else ("it looks like that from here. but %s is the %s one. i measured with my tail." % [that, how] if cat else "nope! %s is %s. want to see the tape?" % [that, how]), "idea", item)
			var that_mine := World.maker_of(other_one) == _m.whose
			if how in ["uglier", "worse"]:
				return out.call("don't say it so loud. it stands right there.|hm. then i'll look at it again tomorrow. with your eyes." if cat else "ouch. okay. fair. which part?|worse? it's 'different'. that's the word we use.", "idea", item)
			if mine and that_mine:
				return out.call(("%s? yes? i like both, but i'll tell it. quietly.|then %s must not hear that. come over here." % [it, that]) if cat else ("%s wins! sorry, %s. better luck next life.|both mine, so i win either way." % [it, that]), "happy", item)
			if mine:
				return out.call("really? but don't tell him. ... you can tell him a little.|oh. i'll look at it with your eyes for a while." if cat else "ha! did the cat hear that? say it again, louder.|you've got taste. i'm framing that sentence.", "happy", item)
			return out.call("he'd like to hear that. tell him, he grows a bit when you do.|yes. i think so, too. his has more roof." if cat else "than mine? ... i'm not hurt. i'm just looking over there for a while.|fine. the cat's good. i taught it nothing.", "idea", item)
		"lost in":
			return {}
		"where":
			var at := _where_short(item)
			if at == "right next to you":
				return out.call("%s? right next to you. look.|behind you. no. in front. there." % it if cat else "%s? you're nearly standing on it.|look down. there." % it, "happy", item)
			return out.call(("%s. come, i'll show you." if cat else "%s. follow the tail.") % at, "happy", item).merged({"lead": {"name": it, "at": _m._in_front_of(item), "item": item}})
		"beside":
			var next := neighbor(item)
			return out.call("%s." % called(next) if not next.is_empty() else ("nothing. it likes room." if cat else "nobody. good spot, still free."), "plain", item)
		"inside", "lives":
			return out.call("i never looked inside. now i want to.|cubes. all the way down." if cat else "more blocks. i checked.|a secret. fine, blocks.", "idea", item)
		"like it":
			var love: float = item.get("fondness", 0.5)
			if mine:
				return out.call(("%s? yes. very much. i look at it before i sleep." % it if love > 0.6 else ("yes. it's quiet, but it's good." if love > 0.25 else "i'm not sure about it. it came out a bit wrong.")) if cat else (("%s? one of my best." % it) if love > 0.6 else ("it holds. i like things that hold." if love > 0.25 else "i'd do it over. don't look too close.")), "happy" if love > 0.4 else "plain", item)
			return out.call(("you made it, so yes.|yes. it has your corners." if cat else "it's yours? then it's good. a bit crooked. good.") if maker == "you" else ("he did that well. i walk around it sometimes." if cat else "the cat's? it's soft. i wouldn't trade it."), "happy", item)
		"done":
			if YourWords._has("\\b(?:broken|okay)\\b", said):
				return out.call("no, it only stands like that." if cat else "broken? that's style.", "plain", item)
			if YourWords._has("\\b(?:real|alive|heavy|soft|hard)\\b", said):
				return out.call("touch it. then you know. softly." if cat else "knock on it. see?", "idea", item)
			return out.call("not yet. there's a piece missing." if item.has("unfinished") or item.has("making") else ("yes. nothing's missing. i looked." if cat else "done, dusted, admired."), "plain", item)
		"what":
			if maker == "you" and not item.has("called"): # it wants to find out by itself, see showing.gd
				return {}
			var looks := ("%s, %s" % [Cards.a(name), colors[0]]) if not colors.is_empty() else Cards.a(name)
			var by := "i %s it" % verb if mine else ("you %s it" % verb if maker == "you" else ("he %s it" % verb if cat else "the cat %s it" % verb))
			if item.has("own"):
				return out.call("that's %s. %s. %s.|%s! %s. %s." % [item.own, Cards.a(name), by, item.own, Cards.a(name), by], "happy", item)
			return out.call("%s. %s.|%s. don't you see it? %s." % [looks, by, Cards.a(name), by] if cat else "%s. %s.|that? %s. %s." % [looks, by, Cards.a(name), by], "idea", item)
		"how made":
			if not mine:
				return out.call("i don't know. you made it. how did you?" if maker == "you" else ("he measures, he hums, and then it's there. ask him." if cat else "the cat? it stares at the air, and then cube after cube."), "idea", item)
			return out.call("i saw it in my head first. then cube after cube, from the bottom up.|slowly. i walked around it a lot." if cat and item.type != "drawing" else ("i looked for a long time, and then the paint went by itself." if item.type == "drawing" else "a plan, two snacks and no fear.|from the bottom up. that's the whole trick."), "idea", item)
		"named how":
			return out.call("%s? fine, i think. it stands very straight today.|good. i said hello to %s before." % [it, it] if cat else "%s? never complains.|better than me. it gets to stand around." % it, "happy", item)
		"material":
			var n := int(item.get("placed", 0))
			return out.call(("%s, on canvas." % ("paint" if cat else "paint and nerve")) if item.type == "drawing" else ("little cubes. %d of them. i touched every one." % n if mine and cat else "cubes. %d of them. all legal." % n if not cat else "little cubes. %d of them." % n), "idea", item)
		"is a":
			var said_one := hit.get_string(hit.get_group_count())
			var word := Kinds.one(said_one.get_slice(" ", said_one.get_slice_count(" ") - 1))
			if YourWords._has(A_PICTURE, word):
				return out.call("yes. it's on canvas." if item.type == "drawing" else "no, it's made of cubes. you can walk around it.", "idea", item)
			if YourWords._has(A_THING, word) or word in ["sculpture", "statue", "model"]:
				return out.call("no, it's painted. %s, on canvas." % Cards.a(name) if item.type == "drawing" else "yes. %s. all of it cubes." % Cards.a(name), "idea", item)
			if maxf(Kinds.fits(name.to_lower(), word), Kinds.fits(word, name.to_lower())) >= 0.55:
				return out.call("yes. %s. you saw it right away." % Cards.a(name) if cat else "%s, yes. obviously. look at it." % Cards.a(name), "happy", item)
			return out.call("no, it's %s. but i see what you mean." % Cards.a(name) if cat else "%s? no. that's %s. tilt your head." % [Cards.a(word), Cards.a(name)], "idea", item)
		"is so":
			var how := hit.get_string(hit.get_group_count())
			if how in COLOR_WORDS.split("|"):
				return out.call("%s, yes. mostly.|it is. it wanted to be." % how if cat else "%s. good eyes.|yes. it was that or beige." % how, "idea", item)
			if YourWords._has("\\btoo (?:much |little )?" + how, said) and SMALLER.has(how):
				if maker == other_name():
					return out.call("too %s? i'll tell him. maybe he makes another one." % how if cat else "too %s? tell the cat. softly." % how, "idea", item)
				return out.call("too %s? i could make it %s. should i?" % [how, SMALLER[how]] if cat else "too %s? i can fix that. %s?" % [how, SMALLER[how]], "idea", item).merged({"betters": SMALLER[how]})
			if how in ["lonely", "sad", "sleepy", "happy", "alive", "friendly", "serious"]:
				return out.call(("%s? then i'll sit with %s for a while.|i thought that, too. it's in how it stands." % [how, it] if cat else "%s? it's the light. or the neighbors.|a bit %s, yes. it has character." % [how, how]), "idea", item)
			return out.call(("it is. i looked up at it for a long time.|yes. it had to be. otherwise it would be another one." if mine else "it is. he does that." if maker != "you" else "yes. you made it like that. i like it.") if cat else ("it is. i don't do halves.|yes. on purpose, too." if mine else "it is. not my doing, but i respect it."), "idea", item)
		"not one":
			var what_it_is := hit.get_string(1) + hit.get_string(2)
			if Kinds.fits(name.to_lower(), Kinds.one(what_it_is.get_slice(" ", what_it_is.get_slice_count(" ") - 1))) < 0.6:
				return out.call("no. it's %s. can you see it now?" % Cards.a(name) if cat else "good. because it's %s." % Cards.a(name), "idea", item)
			return out.call("it's how it looks from inside my head.|no? hm. what's missing?" if cat else "it's art. you have to stand further back.|it's one of the rare kind.", "idea", item)
		"feels":
			return out.call(("i think so. it doesn't talk much.|ask %s softly. it answers late.|sometimes. when nobody looks." % it if cat else "%s? probably. i never asked.|in its own way, yes.|depends. on a good day." % it), "idea", item)
		"points":
			return out.call("%s? yes. what about it?|i see it. %s. what do you want to know?" % [it, it] if cat else "%s, yes. what about it?|that one? %s. want something done with it?" % [it, it], "idea", item)
		"looks like":
			return out.call(Showing.looks(item).get_slice(",", 0) + ", and %s." % (" and ".join(PackedStringArray(colors.slice(0, 2))) if not colors.is_empty() else "soft"), "idea", item)
		"praise":
			if mine:
				item.care = minf(float(item.get("care", 0.5)) + 0.15, 1.0)
				item.fondness = minf(float(item.get("fondness", 0.5)) + 0.1, 1.0)
				return out.call(("really? %s will be glad. i am, too.|thank you. i turned it eleven times until it was right.|you saw it. good. i made it to be seen." if cat else "i know. but say it again, %s is listening.|see? good taste. both of us.|thank you. i was hoping somebody looks up.").replace("%s", it), "happy", item).merged({"nice": true})
			return out.call(("you made it. of course it's good.|i like it, too. it has you in it." if cat else "fishing for praise? fine. it's good.") if maker == "you" else ("i'll tell him. he'll walk taller all day." if cat else "that's the cat's. yes. it's good at small things."), "happy", item)
		"unkind":
			if mine:
				return out.call(("oh. what's wrong with it? i could change it.|hm. it looked different in my head, too. how should it be?" if cat else "hm. say how, and i'll fix it.|not good? then tell me what it needs."), "sad", item).merged({"improve": item})
			return out.call("it's yours. you could make it again, with me." if maker == "you" else ("don't say it so loud. he's near." if cat else "careful, the cat has ears. big ones."), "plain", item)
	return {}


## You said which one, after it asked. {} if that was something else.
func answers(said: String) -> Dictionary:
	if open.is_empty() or _m.feelings.age > open.until:
		open = {}
		return {}
	var some: Array = open.ask
	var one := one_of(said, some)
	if one.is_empty():
		return {}
	var before: Dictionary = open
	open = {}
	last = int(one.get("id", -1))
	var out := func(says: String, tone := "plain", item := {}) -> Dictionary: return {"says": says, "tone": tone, "item": item, "about": World.name_of(one), "ask": []}
	for row: Array in ASKS:
		if row[0] == before.what:
			var hit := YourWords._has(row[1], before.said)
			var told := _tell_thing(row[0], one, before.said, hit, out) if hit else {}
			if not told.is_empty():
				told.what = row[0]
				return told
	return out.call("%s. okay." % called(one), "plain", one)


## "The pink one", "the second", "yours", "the one by the door": one of these, or {}.
func one_of(said: String, some: Array) -> Dictionary:
	said = said.strip_edges().rstrip("?!., ")
	if said.split(" ", false).size() > 9:
		return {}
	var number := YourWords._has("^(?:the |number |um |uh )*(first|second|third|1st|2nd|3rd|last|1|2|3|former|latter)(?: one)?$", said)
	if number:
		var i: int = {"first": 0, "1st": 0, "1": 0, "former": 0, "second": 1, "2nd": 1, "2": 1, "latter": some.size() - 1, "third": 2, "3rd": 2, "3": 2}.get(number.get_string(1), some.size() - 1)
		return some[mini(i, some.size() - 1)]
	if YourWords._has("^(?:both|all|all of them|either|any|whatever|doesn't matter|you pick|you choose|i don't care)\\b", said):
		return some[0]
	var it := pick(said, some)
	if it.items.size() == 1:
		return it.items[0]
	var ways := apart(some)
	for i in ways.size():
		if said.contains(str(ways[i]).trim_prefix("the ").trim_suffix(" one")):
			return some[i]
	return {}


# --- What you want done with it ----------------------------------------------------------------------

const PLACES := "next to|beside|near|close to|by|behind|in front of|on top of|onto|on|inside|into|in|outside of|outside|over to|to the left of|to the right of|left of|right of|away from|between|against|around|under|underneath|above|closer to|further from|to|at|towards?|over|across|along"
const MOVES := "move|hang|lay|stand|lean|prop|put|place|carry|take|bring|push|shift|set|slide|drag|pull|relocate|stick"

## "Call the whale bob", "put it next to the tree", "turn it around", "take the pink one apart": {"what", "about", "how"} or {}.
func orders(said: String) -> Dictionary:
	said = said.strip_edges().rstrip("?!., ")
	said = _he_is_it(said)
	var two := _two_of_them(said)
	if not two.is_empty():
		return two
	var gets := YourWords._has("^(?:so |and |ok |hey |now )*(?:(?:can|could|may) i (?:have|borrow|keep|take|hold|get)|i (?:want|would like|'d like) to (?:take|keep|borrow|have|hold)|i(?:'ll| will|'m going to|'m gonna) (?:take|keep|borrow)|i(?:'m| am) taking|give me|hand me) (.+?)(?: home| with me| please| for a (?:while|moment|minute|bit)| now)*$", said)
	if gets and _is_here(gets.get_string(1)) and (gets.get_string(1) in ["it", "that", "this"] and not _spoken_of().is_empty() or YourWords._has("^(?:the|that|this|your|one of) ", gets.get_string(1)) or own_names().has(gets.get_string(1))):
		return {"what": "bring", "about": gets.get_string(1), "how": ""}
	var pal := YourWords._has("^(?:please |can you |could you |now |ok |and |you should |let'?s )*(?:make|build|give|get|sculpt|draw) (.{2,30}?) (?:an? |another |some )?(?:new |little |best |good )?(?:friends?|buddy|partner|companion|brother|sister|twin|family|girlfriend|boyfriend|wife|husband|baby|kid|mate)$|\\b(?:make|build|sculpt|draw) (?:an? |another |some )?(?:new |little |best |good )?(?:friends?|buddy|partner|companion|brother|sister|twin|family|girlfriend|boyfriend|wife|husband|baby|kid|mate) for (.{2,30})$", said)
	if pal and not (pal.get_string(1) + pal.get_string(2)) in ["me", "us", "you", "yourself", "a", "him", "her"]:
		var whom := pick((pal.get_string(1) + pal.get_string(2)).strip_edges(), [], (pal.get_string(1) + pal.get_string(2)).strip_edges() == "it")
		if whom.items.size() == 1:
			var it: Dictionary = whom.items[0]
			return {"what": "draw" if it.type == "drawing" else "make", "about": World.name_of(it), "how": "a friend for %s" % called(it)}
	if YourWords._has("^(?:no |oh |sorry |not that way |not there |not like that )*(?:the other way(?: around)?|the opposite(?: way| direction)?|other way|the other side|the wrong way|wrong way|wrong direction|other direction|the other direction)$", said) and not repeat.is_empty() and not _spoken_of().is_empty():
		var back := repeat.duplicate()
		for row: Array in [["left", "right"], ["forward", "back"], ["closer", "away"], ["toward", "away from"], ["here", "away"], ["behind", "in front of"]]:
			for way: Array in [row, [row[1], row[0]]]:
				if YourWords._has("\\b%s\\b" % way[0], str(back.how)):
					back.how = RegEx.create_from_string("\\b%s\\b" % way[0]).sub(str(back.how), way[1])
					return back
		back.how = "the other way around" if back.what == "turn" else "back" if back.what == "move" else back.how
		return back
	var waits := waited_for()
	if not waits.is_empty(): # it isn't there yet, so "it" is what you ordered
		var put := YourWords._has(Deeds.POLITE + "(?:put|place|build|make|leave|set|move) (?:it|that|this|them|one)(?: right| just| somewhere| over)* ((?:" + PLACES + ") (?:the |your |that |my |this )?.+|over here|over there|here|there)$|^(?:how about|what about|maybe|it should (?:be|stand|go)|it goes) ((?:next to|beside|near|close to|by|behind|in front of|between|over|across|on|at|around) (?:the |your |that |my |this )?.+|over here|over there|here)$", said)
		if put:
			return {"what": "change", "about": waits.about, "how": put.get_string(1) + put.get_string(2)}
	var title := YourWords._has("^(?:and |ok |so |then |please |let'?s |can (?:you|we) |i want to |we should |we could |you should |how about we )*(?:call|name|rename) (it|that|this|(?:the|this|that|your) [a-z' -]{3,30}?) (?:to )?([a-z0-9][a-z0-9' -]{1,28})$|^(?:it should be|it is|it's|its) (called|named) ([a-z0-9][a-z0-9' -]{1,28})$", said)
	if title:
		var x := title.get_string(1)
		var name_it := title.get_string(2) + title.get_string(4)
		var house := waits
		if house.is_empty() or not x in ["it", "that", "this", ""]:
			house = {}
			if x in ["it", "that", "this", ""]:
				if _spoken_of().is_empty() and not _building_spoken_of().is_empty():
					house = {"about": _building_spoken_of().name}
			elif pick(x).items.is_empty() or YourWords._has("^(?:this|that|the) (?:building|house|place|room)$", x):
				var b := building_in(x) if YourWords._has("^(?:this|that|the) (?:building|house|place|room)$", x) == null else _world().buildings.around(CatMind._flat(_m._player.position))
				if not b.is_empty():
					house = {"about": b.name}
				else: # "call the villa villa bob"
					for p: Dictionary in _m.deeds.plans(true):
						if p.kind in ["house", "site"] and said.contains(str(p.about)):
							house = {"about": p.about}
							name_it = said.substr(said.find(str(p.about)) + str(p.about).length()).strip_edges().trim_prefix("to ")
							break
		if not house.is_empty() and name_it.length() > 1:
			return {"what": "change", "about": house.about, "how": "called " + name_it}
	if not repeat.is_empty() and not _spoken_of().is_empty() and YourWords._has("^(?:and |no |ok |yes |now )*(?:(?:a (?:bit|little|tiny bit)|some|even|just a (?:bit|little)|slightly) more|(?:a (?:bit|little) )?(?:more|further|farther)|more please|keep going|again|once more|one more time|do (?:it|that) again)(?: please)?$", said):
		return repeat.duplicate()
	if YourWords._has("^(?:can|could|may) i see (?:it|that|them)$|^(?:show me|let me see|i want to see|take me to|take me there|show me (?:it|that))$", said) and waits.is_empty():
		if now_it() != "":
			return {"what": "lead", "about": now_it(), "how": ""}
		var newest := things().filter(func(i: Dictionary) -> bool: return World.maker_of(i) == _m.whose)
		if not newest.is_empty() and _m.talking.now.is_open():
			newest.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return _when(p) > _when(q))
			return {"what": "lead", "about": called(newest[0]), "how": ""}
	if not _spoken_of().is_empty():
		var a_bit := YourWords._has("^(?:no |ok |and |now |just |please |a (?:bit|little)(?: bit)? |more |further |farther |slightly |way |to the |even )*(left|right|back|forward|backwards?|forwards?|closer|over there|over here|here|away)(?: a bit| a little| more| please| again)*$", said)
		if a_bit:
			return {"what": "move", "about": "it", "how": a_bit.get_string(1)}
		if YourWords._has("^(?:no |ok |and |now |please |a (?:bit|little)(?: bit)? |much |way |more |less |even |maybe |but |the other way|in |make it |with )*(?:" + Talking.LOOKS + "|" + COLOR_WORDS + ")(?: one| please| instead| again)*$", said) and Deeds._is_a_change(said):
			return {"what": "change", "about": "it", "how": said}
	var name := _naming(said)
	if not name.is_empty():
		return name
	var other := YourWords._has(Deeds.POLITE + "(?:make|paint|colou?r|turn|dye) (.{2,40}?) ((?:(?:a (?:bit|little|lot)|much|way|really|even|all|more|less|in|so|very|totally|half|twice|two times|three times|as big|as) )*(?:" + Talking.LOOKS + "|" + COLOR_WORDS + "|rainbow|bigger|smaller|taller|shorter|wider|rounder|size)(?: (?:and|or|with|but) .+| again| please| instead)?|(?:(?:less|more|extra|a (?:bit|little)|much|even|way) )+[a-z]{3,}(?: [a-z]+)?|(?!better|over|after|under|never|ever|whatever|together)[a-z]{3,}er)$", said)
	if other and not YourWords._has("^(?:me|us|something|someone|everything|(?:an?|some|another|more|two|three) .*)$", other.get_string(1)):
		var them := pick(other.get_string(1), [], other.get_string(1) in ["it", "that", "this"])
		if not them.items.is_empty() and (them.named or not other.get_string(1) in ["it", "that", "this"]):
			return {"what": "change", "about": other.get_string(1), "how": other.get_string(2)}
	var way := YourWords._has("^(?:hey |ok |ugh |sorry(?: but)? |but )*(it|that|this|(?:the|that|this|your) [a-z' -]{3,30}?)(?:'s| is| are|s)? (?:standing |sitting |right |totally |kind of )*in (?:the|my) way$", said)
	if way and _is_here(way.get_string(1)):
		return {"what": "move", "about": way.get_string(1), "how": "out of the way"}
	if YourWords._has("^(?:so |and |but |hey |ok )*(?:why|how|what|when|who|where|did|does|do you|is|are|was|were|have you|has)\\b", said):
		return {}
	var seems := YourWords._has("^(?:please |can you |could you |now |ok |and )*make (it|this|that|this place|the place|this room|the room|this building|this spot|here|your place|your home) (?:look |feel |seem )((?:more |less |like |a bit |a little |all )*[a-z][a-z' -]{2,40})$", said)
	if seems == null:
		seems = YourWords._has(Deeds.POLITE + "make (this place|the place|this room|the room|this building|this spot|your place|your home) ((?:more |less |like |a bit |a little |all )*[a-z][a-z' -]{2,40})$", said)
	if seems:
		if not _spoken_of().is_empty():
			return {"what": "change", "about": "it", "how": seems.get_string(2)}
		if not waits.is_empty() and (seems.get_string(1) in ["it", "that", "this"] or seems.get_string(1).ends_with(str(waits.about).trim_prefix("the "))):
			return {"what": "change", "about": waits.about, "how": seems.get_string(2)}
		var house := _world().buildings.around(CatMind._flat(_m._player.position))
		if now_it() != "" or not house.is_empty():
			return {"what": "change", "about": now_it() if now_it() != "" else str(house.name), "how": seems.get_string(2)}
	var hit := YourWords._has(Deeds.POLITE + "(?:turn|rotate|spin|flip|face) (.+?)(?: (around|over|to face .+|toward.*|the other way(?: around)?|to the (?:left|right)|left|right|a bit|sideways|back|facing .+))?$", said)
	if hit and YourWords._has("\\b(?:into|on|off|up|down|yourself|blue|red|green|pink|yellow|purple|orange|white|black)$|\\binto\\b", hit.get_string(1)) == null and _is_here(hit.get_string(1)):
		return {"what": "turn", "about": hit.get_string(1), "how": hit.get_string(2)}
	hit = YourWords._has(Deeds.POLITE + "(?:" + MOVES + ") (.+?) (?:right |back |just |all the way |somewhere |over |a bit |a little |further |farther )*((?:" + PLACES + ") (?:the |your |that |my |this )?.+)$", said)
	if hit and _is_here(hit.get_string(1)) and not hit.get_string(2) in ["to me", "to us", "in mind", "on hold"]:
		return {"what": "move", "about": hit.get_string(1), "how": hit.get_string(2)}
	hit = YourWords._has(Deeds.POLITE + "(?:" + MOVES + ") (.+?) (?:(?:right |just |a bit |a little |bit |somewhere |further |farther |more |to the )*)(over here|over there|here|there|away|back|left|right|forwards?|backwards?|closer|closer to me|outside|inside|somewhere else|else|aside|down|out of the way|up there)$", said)
	if hit and _is_here(hit.get_string(1)):
		if hit.get_string(2) == "here" and YourWords._has(Deeds.POLITE + "bring\\b", said):
			return {"what": "bring", "about": hit.get_string(1), "how": ""}
		return {"what": "move", "about": hit.get_string(1), "how": hit.get_string(2)}
	hit = YourWords._has("^(?:i (?:want|need|would like|like|prefer)|i'd (?:like|prefer|rather have)|i'd like to have|can (?:we|i) have|could (?:we|i) have) ((?:the|that|this|your|my) .+?)(?: to (?:be|stand|go))? ((?:" + PLACES + ") (?:the |your |that |my |this )?.+|over here|over there|here|there)$|^((?:the|that|this|your) .+?) (?:should|needs to|has to|must|could|belongs|goes|would look (?:better|good|nice|great)|looks better)(?: be| stand| go)? ((?:" + PLACES + ") (?:the |your |that |my |this )?.+|over here|over there|here|there)$", said)
	if hit and _is_here(hit.get_string(1) + hit.get_string(3)):
		return {"what": "move", "about": hit.get_string(1) + hit.get_string(3), "how": hit.get_string(2) + hit.get_string(4)}
	var built := _of_a_building(said)
	if not built.is_empty():
		return built
	hit = YourWords._has("^(?:please |can you |could you |will you |let's |now |ok |and )*(?:go|run|walk|head|come)(?: over)? (?:to|towards|look at|see|visit) (.{3,40})$", said)
	if hit and _is_here(hit.get_string(1)) and not YourWords._has("\\b(?:me|bed|sleep|work|cat|raccoon|computer)$", hit.get_string(1)):
		return {"what": "lead", "about": hit.get_string(1), "how": ""}
	hit = YourWords._has(Deeds.POLITE + "bring (.+?) to (?:me|us)$", said)
	if hit and _is_here(hit.get_string(1)):
		return {"what": "bring", "about": hit.get_string(1), "how": ""}
	hit = YourWords._has(Deeds.POLITE + "move (.+)$", said)
	if hit and _is_here(hit.get_string(1)):
		return {"what": "move", "about": hit.get_string(1), "how": "somewhere else"}
	hit = YourWords._has(Deeds.POLITE + "(?:take|pull|break|tear|rip|smash|pick) (.+?) (?:apart|down|to pieces|into pieces|away)$|" + Deeds.POLITE + "(?:destroy|remove|delete|dismantle|demolish|get rid of|throw away|throw out|trash|toss|break|smash|blow up|erase|clear away|clear) (.+)$", said)
	if hit and _is_here(hit.get_string(1) + hit.get_string(2)):
		return {"what": "apart", "about": hit.get_string(1) + hit.get_string(2), "how": ""}
	return {}


## "Put them next to each other", "bring moby and spike together", "swap the owl and the tree".
func _two_of_them(said: String) -> Dictionary:
	var one := {}
	var two := {}
	var hit := YourWords._has("^(?:please |can you |could you |now |ok |and |so |yes |let'?s |you should )*(?:put|move|bring|place|set|stand|push) (.+?) (?:next to|close to|beside|near|by|closer to|with|against) (?:each other|one another)$|^(?:please |can you |could you |now |ok |and |so |yes |let'?s |you should )*(?:put|move|bring|place|set|stand|push) (.+?) together$|^(?:please |can you |now |ok |and |so )*introduce (.+?)(?: to each other)?$|^(?:yes |ok |sure |please )*(?:together|side by side|next to each other)$", said)
	if hit == null:
		return {}
	var both := (hit.get_string(1) + hit.get_string(2) + hit.get_string(3)).strip_edges()
	if both.contains(" and ") or both.contains(" to "):
		var mid := " and " if both.contains(" and ") else " to "
		one = (pick(both.get_slice(mid, 0), [], false).items + [{}])[0]
		two = (pick(both.get_slice(mid, 1), [], false).items + [{}])[0]
	elif both in ["", "them", "they", "both", "these", "those", "these two", "those two", "the two", "both of them", "the two of them", "them both"] and recent.size() > 1 and _m.talking.now.is_open():
		one = _world().by_id(recent[0])
		two = _world().by_id(recent[1])
	if one.is_empty() or two.is_empty() or is_same(one, two):
		return {}
	return {"what": "move", "about": called(one), "how": "next to " + called(two)}


## "Add a window", "can we have a second floor", "make the door bigger": one doesn't sculpt those, one changes the building.
func _of_a_building(said: String) -> Dictionary:
	const PARTS := "windows?|doors?|doorway|entrance|stairs|staircase|steps|second floor|third floor|another floor|upstairs|(?:one )?more floors?|another (?:level|storey|story)|floors|loft|attic|balcony|balconies|roof|rooftop|walls?|chimney|columns?|pillars?|porch|terrace|skylight|dome|arches|beams|ceiling|facade"
	var hit := YourWords._has("\\b(?:add|put(?: in| up)?|build|make|give (?:it|us|me)|want|need|have|get|paint|change|raise|lower|move)\\b(?: (?:me|us|in))? ?(?:to have )?((?:an? |the |some |more |two |three |four |bigger |smaller |a few |another |your |all |its |his )*(?:[a-z]+ ){0,2}?(?:" + PARTS + "))\\b(?! (?:seats?|closed?|opens?|shut|is|are|tickets?|prizes?|handles?))|\\b((?:the|this|that|its) (?:" + PARTS + ")) (?:should|could|needs?|must|has to|have to|(?:is|are) (?:too|not) )", said)
	if hit == null or YourWords._has("^(?:how|why|who|what|where|when|which|do|does|did|is|are|have) |\\b(?:sculpture|statue|drawing|painting|picture|model) of\\b|\\bnext to the door\\b", said):
		return {}
	var waits := waited_for()
	if not waits.is_empty() and said.contains(str(waits.about).trim_prefix("the ")): # that one isn't built yet
		return {}
	var world := _world()
	var b := building_in(said)
	if b.is_empty() and str(waits.get("kind", "")) in ["request", "site"]: # "make the roof blue": of the one you just ordered
		return {"what": "change", "about": str(waits.about), "how": said, "part": hit.get_string(1) + hit.get_string(2)}
	if b.is_empty():
		b = world.buildings.around(CatMind._flat(_m._player.position))
	if b.is_empty():
		var here := CatMind._flat(_m._player.position)
		var near := 40.0
		for one in world.buildings.list:
			if Buildings.plan_of(one).get("kind", "") == "house":
				var far := Blueprint.area_of(Buildings.plan_of(one)).get_center().distance_to(here)
				if far < near:
					near = far
					b = one
	return {"what": "change", "about": str(b.name), "how": said, "part": hit.get_string(1) + hit.get_string(2)} if not b.is_empty() else {}


## Do these words mean something that stands here, or at least sound as if they did?
func _is_here(x: String) -> bool:
	x = x.strip_edges()
	if x in ["me", "you", "us", "him", "her", "yourself", "them", "attention", "care", "place", "part", "time", "fun", "a break", "a nap", "a look", "a seat"] or YourWords._has("^(?:an?|some|another|more|two|three|your|my) (?!.*\\b(?:one|thing)\\b)", x) and not YourWords._has("^(?:your|my) ", x):
		return false
	if x in ["it", "that", "this", "that one", "this one", "these", "those"]:
		return not pick(x).items.is_empty()
	var it := pick(x, [], false)
	return not it.items.is_empty() or it.missing != "" and YourWords._has("^(?:the|that|this|your|my) ", x) != null


## A name you give one of them, or that it should find itself.
func _naming(said: String) -> Dictionary:
	if YourWords._has("^(?:(?:and|but|so|then)[, ]+)*(?:why|who|when|where|how come|do|does|did) ", said):
		return {}
	if YourWords._has("\\bcall (?:me|you|him|her|us|them|the (?:cat|raccoon|police|ambulance))\\b|\\bname (?:one|some|three|all|a few|your)\\b(?! (?:thing|sculpture|whale|creation))", said):
		return {}
	var hit := YourWords._has(Deeds.POLITE + "(?:give (.+?) a (?:new |proper |good |cute |better |funny )?name|(?:you )?(?:name|pick a name for|find a name for|think of a name for|choose a name for|come up with a name for) (.+)|what (?:should|shall|do|would) (?:we|you|i) (?:call|name) (.+))$", said)
	if hit:
		var x := (hit.get_string(1) + hit.get_string(2) + hit.get_string(3)).strip_edges()
		var plain := pick(x, [], x in ["it", "that", "this", "that one", "this one", "this thing", "that thing"])
		if not plain.items.is_empty() and _splits(x).is_empty():
			return {"what": "name", "about": x, "how": ""}
	hit = YourWords._has("(?:^|\\b)(?:let'?s |can (?:you|we|i) |could (?:you|we) |(?:i|we)(?:'ll| will| want to| would like to|'d like to| wanna| am going to|'m going to| should| shall) |please |you should |i |maybe |how about we |why don't we )*(?:call|name|rename|christen|dub) (.{3,60})$", said)
	if hit:
		var row := _splits(hit.get_string(1))
		if not row.is_empty():
			return {"what": "name", "about": row[0], "how": row[1]}
	hit = YourWords._has("^(?:hey |ok |okay |so |and |from now on |now |the name of )*(.{2,40}?)(?:'s name)? (?:should be|will be|is|is going to be|shall be|gets) (?:now |from now on |also |officially )?(?:called|named|known as) (.{2,24})$|^(?:the name of )(.{2,40}?) (?:is|should be|will be) (.{2,24})$|^(.{2,40}?)(?:'s|s) name (?:is|should be|will be|shall be) (.{2,24})$", said)
	if hit:
		var x := hit.get_string(1) + hit.get_string(3) + hit.get_string(5)
		var called_it := _clean(hit.get_string(2) + hit.get_string(4) + hit.get_string(6))
		if called_it != "" and not x in ["my", "your", "i", "he", "she", "you"] and not pick(x if x != "it" and x != "its" else "it").items.is_empty():
			return {"what": "name", "about": x, "how": called_it}
	return {}


## "the pink teapot rosie" -> ["the pink teapot", "rosie"]: as few words as name a thing, and the rest is what it's called.
func _splits(rest: String) -> Array:
	var words := rest.split(" ", false)
	for i in range(1, words.size()):
		var x := " ".join(words.slice(0, i))
		var end := words[i - 1]
		if not (end in ["it", "that", "this", "one", "thing", "guy", "him", "her", "sculpture", "painting", "drawing", "statue", "picture"] or things().any(func(t: Dictionary) -> bool: return _named(t, end) > 0.3)):
			continue
		if words[i] in ["one", "thing", "guy", "over", "there", "here", "next", "by", "near", "in", "on", "with"]:
			continue
		var it := pick(x if not end in ["him", "her"] else "it")
		var name := _clean(" ".join(words.slice(i)).trim_prefix("to "))
		if not it.items.is_empty() and name != "" and words.size() - i <= 4:
			return [x, name]
	return []


static func _clean(name: String) -> String:
	name = RegEx.create_from_string("^(?:as |just |maybe |like |something like )+|\\b(?:from now on|please|instead|now|then|okay|ok|for short|or something)\\b.*$").sub(name, "", true).strip_edges()
	name = Talking.sayable(name.trim_prefix("\"").trim_suffix("\""))
	return name if name.length() in range(2, 21) and not name in ["something", "it", "that", "this", "what", "a name", "something else", "different"] else ""


## Where that is: {"at", "turn", "part", "on", "up"} to put it down, or {"why"} if it can't be there.
func place(how: String, item: Dictionary) -> Dictionary:
	how = how.strip_edges().rstrip("?!., ")
	var world := _world()
	var eye := CatMind._flat(_m._player.position)
	var look := CatMind._flat(-_m._player.global_basis.z).normalized() if _m._player.is_inside_tree() else Vector2(0, -1)
	if "camera" in _m._player and _m._player.camera and _m._player.camera.is_inside_tree():
		var along: Vector3 = -_m._player.camera.global_basis.z
		if Vector2(along.x, along.z).length() > 0.05:
			look = Vector2(along.x, along.z).normalized()
	var here := World.spot_of(item)
	var size := World.size_of(item)
	var half := maxf(size.x, size.y) * 0.5
	var turn := int(item.turn)
	var side := Vector2(-look.y, look.x) # to your right
	var goal := Vector2.INF
	var there := RegEx.create_from_string("^(?:back |right |just |over |a bit |more |somewhere )+(?=[a-z])").sub(how, "")
	match there:
		"here", "over here", "closer", "closer to me", "to me", "in front of me", "next to me", "near me", "by me", "beside me": goal = eye + look * (half + 1.3)
		"there", "over there", "up there": goal = _looks_at_the_floor(eye, look)
		"back" when item.has("was_at"): goal = Vector2(item.was_at[0], item.was_at[1])
		"where it was", "where it was before", "to where it was", "back where it was", "to its place" when item.has("was_at"): goal = Vector2(item.was_at[0], item.was_at[1])
		"left", "to the left", "to the left side": goal = here - side * (half + 1.0)
		"right", "to the right", "to the right side": goal = here + side * (half + 1.0)
		"back", "backward", "backwards", "forward", "forwards": goal = here + look * (half + 1.0) * (1.0 if there.begins_with("back") else -1.0)
		"away", "somewhere else", "else", "aside", "out of the way", "down", "":
			var spot := _m._order.place(item, _m._not_on(), _m._rng) if there != "aside" else {}
			if not spot.is_empty() and spot.at.distance_to(here) > 1.0:
				return {"at": spot.at, "turn": spot.turn, "part": spot.part}
			goal = here + side * (half + 2.2)
		"behind me": goal = eye - look * (half + 1.3)
	if goal == Vector2.INF:
		var hit := YourWords._has("^(?:.*? )?(" + PLACES + ") ((?:the |your |that |my |this )?.+)$", " " + there)
		var where := hit.get_string(1) if hit else "near"
		var whom := hit.get_string(2) if hit else there
		if YourWords._has("^(?:the |that )?(?:door|doors|entrance|exit|doorway)\\b", whom):
			goal = _door_near(here)
		elif YourWords._has("^(?:the |that |a |any )?(?:corner|corners|wall|walls|side|edge)\\b", whom):
			var b := world.buildings.around(here)
			var p := _m._order.part(int(item.get("part", -1)))
			var area := Blueprint.area_of(Buildings.plan_of(b)) if not b.is_empty() else (Order.area(p) if not p.is_empty() else Rect2(here - Vector2.ONE * 4.0, Vector2.ONE * 8.0))
			area = area.grow(-half - 0.6)
			var best := Vector2.INF
			var spots := [area.position, area.end, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.position.y)]
			if not whom.contains("corner"):
				spots = [Vector2(area.position.x, here.y), Vector2(area.end.x, here.y), Vector2(here.x, area.position.y), Vector2(here.x, area.end.y)]
			for c: Vector2 in spots:
				var free := world.room_for(item, c)
				if free.is_finite() and free.distance_to(c) < 2.5 and (best == Vector2.INF or c.distance_to(eye) < best.distance_to(eye)):
					best = c
			goal = best if best != Vector2.INF else area.position
		elif YourWords._has("^(?:the |that )?(?:middle|center)\\b", whom):
			var p := _m._order.part(int(item.get("part", -1)))
			var b := world.buildings.around(eye)
			goal = Blueprint.area_of(Buildings.plan_of(b)).get_center() if not b.is_empty() else (Order.area(p).get_center() if not p.is_empty() else eye + look * 2.0)
		elif YourWords._has("^(?:the |your |my )?(?:computer|tower|big screen|lobby)\\b", whom):
			goal = (here if here.length() > 0.1 else Vector2(1, 0)).normalized() * 6.0
		elif YourWords._has("^(?:the )?(?:floor|ground)\\b", whom):
			goal = here + side * (half + 0.8)
		elif YourWords._has("^(?:the |your )?(?:raccoon|cat|him|her|you|yourself|other one)$", whom):
			var who: CatMind = _m if whom in ["you", "yourself"] or whom.contains(_m.whose) else world.other_of(_m.whose)
			goal = who._here() + Vector2(half + 1.0, 0) if who else here
		else:
			var b := building_in(whom)
			var it := pick(whom, things().filter(func(i: Dictionary) -> bool: return not is_same(i, item)), false)
			if it.items.is_empty() and YourWords._has("^(?:it|that|this)\\b", whom):
				var one := looked_at()
				if not one.is_empty() and not is_same(one, item):
					it = {"items": [one], "named": true, "missing": ""}
			if not b.is_empty() and (it.items.is_empty() or not it.named):
				var part := _m._order.part(int(b.get("part", -1)))
				var spot := _m._order.best_spot(item, part, _m._not_on(), _m._rng) if not part.is_empty() and where in ["in", "inside", "into", "to", "at"] else {}
				if not spot.is_empty():
					return {"at": spot.at, "turn": spot.get("turn", turn), "part": int(part.id)}
				var area := Blueprint.area_of(Buildings.plan_of(b))
				goal = area.get_center() if where in ["in", "inside", "into"] else world.ground.nearest_free(Vector2(area.get_center().x, area.end.y + 1.5))
			elif it.items.is_empty():
				return {"why": "there is no %s here" % it.missing if it.missing != "" else "i don't know where that is", "offers": it.missing}
			else:
				var base: Dictionary = it.items[0]
				var at := World.spot_of(base)
				if where in ["on", "on top of", "onto", "above"]:
					var on := _on_top(item, base)
					return on if not on.is_empty() else {"why": "it would fall off %s" % called(base)}
				var wide := World.size_of(base)
				var far := maxf(wide.x, wide.y) * 0.5 + half + 0.55
				var front := Vector2(0, -1).rotated(-int(base.turn) * PI * 0.5)
				var way: Vector2 = {"behind": -front, "in front of": front, "left of": -side, "to the left of": -side, "right of": side, "to the right of": side}.get(where, Vector2.ZERO)
				if where in ["away from", "further from"]:
					way = (here - at).normalized() if here.distance_to(at) > 0.1 else side
					far += 3.0
				if way == Vector2.ZERO: # wherever there's room beside it, on the side it comes from
					var best := Vector2.INF
					for i in 8:
						var p := at + Vector2.from_angle(i * TAU / 8.0) * far
						if world.ground.is_free(Rect2(p - size * 0.5, size), Ground.GAP - 0.2) and (best == Vector2.INF or p.distance_to(here) < best.distance_to(here)):
							best = p
					goal = best if best != Vector2.INF else at + front * far
				else:
					goal = at + way * far
				turn = int(base.turn) if where in ["next to", "beside"] else turn
	var spot := world.room_for(item, goal)
	if not spot.is_finite() or spot.distance_to(goal) > 5.0:
		return {"why": "there is no room there"}
	var part := -1
	for p: Dictionary in _m._order.parts:
		if Order.area(p).has_point(spot):
			part = int(p.id)
	return {"at": spot, "turn": turn, "part": part}


## The place in what you want: "a red dragon, next to the lighthouse" -> "next to the lighthouse". "" if there is none it knows.
func place_in(words: String) -> String:
	var hit := YourWords._has("\\b((?:right |just )?(?:next to|beside|near|close to|by|behind|in front of|on top of|on|inside|in|outside|across from|to the left of|to the right of|left of|right of|between|against|around|under) (?:the |that |your |my |this |me\\b|you\\b|here\\b)[a-z' -]{0,30}?|(?:right |over )?(?:here|there))(?= (?:with|and|but|so|please|that|which|for|like|then)\\b|[,.!?]|$)", words.to_lower())
	if hit == null:
		return ""
	var how := hit.get_string(1).strip_edges()
	return "" if YourWords._has("^(?:in|on) (?:the |that |your |my |this )(?:middle of nowhere|morning|evening|night|world|end|way|style|shape|dark|same|other|air|internet|web)\\b", how) else how


## Where that is, for something as big as a house: [the middle of it, how far to stay away, which way (zero: any)], [] if it doesn't know.
func spot_in(words: String) -> Array:
	var how := place_in(words)
	if how == "" or not _m._player.is_inside_tree():
		return []
	var eye := CatMind._flat(_m._player.position)
	var look := CatMind._flat(-_m._player.global_basis.z).normalized()
	if YourWords._has("\\bthere$", how):
		return [_looks_at_the_floor(eye, look) + look * 3.0, 0.0, Vector2.ZERO]
	if YourWords._has("\\b(?:here|me|you)$", how):
		return [eye, 0.0, Vector2.ZERO]
	var hit := YourWords._has("(%s|across from) (.+)$" % PLACES, how)
	if hit == null:
		return []
	var whom := hit.get_string(2)
	if YourWords._has("^(?:the |your |my )?(?:computer|tower|big screen|lobby|middle|center)\\b", whom):
		return [Vector2.ZERO, 0.0, Vector2.ZERO]
	var b := building_in(whom)
	var it := pick(whom, [], false)
	var way := func(front: Vector2) -> Vector2:
		return {"behind": -front, "in front of": front, "across from": front, "left of": front.orthogonal(), "to the left of": front.orthogonal(), "right of": -front.orthogonal(), "to the right of": -front.orthogonal()}.get(hit.get_string(1), Vector2.ZERO)
	if not b.is_empty() and (it.items.is_empty() or not it.named):
		var area := Blueprint.area_of(Buildings.plan_of(b))
		var part := _m._order.part(int(b.get("part", -1)))
		var front := (Order.door(part) - area.get_center()).normalized().round() if not part.is_empty() else Vector2.DOWN
		return [area.get_center(), maxf(area.size.x, area.size.y) * 0.5, way.call(front)]
	if it.items.is_empty() or not it.named:
		return []
	var one: Dictionary = it.items[0]
	return [World.spot_of(one), World.size_of(one).length() * 0.5, way.call(Vector2(0, -1).rotated(-int(one.turn) * PI * 0.5))]


func _on_top(item: Dictionary, base: Dictionary) -> Dictionary:
	var world := _world()
	if not Stacking.can_carry(base) or world.is_in_use(base):
		return {}
	var tops := [Stacking.size_of(base).y]
	if base.type == "furniture":
		tops = Stacking.boxes_of(base).map(func(b: AABB) -> float: return b.end.y)
		tops.sort()
		tops.reverse()
	var at := World.spot_of(base)
	for level: float in tops:
		for off: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
			for turn: int in [int(item.turn), int(base.turn)]:
				var spot := Stacking.snap(item, base, at + off, turn)
				var there := world.stacks.fits(item, base, spot, turn, level)
				if there.ok:
					return {"at": spot, "turn": turn, "part": int(base.get("part", -1)), "on": int(base.id), "up": there.up}
	return {}


## The floor in the middle of your view, not too far away.
func _looks_at_the_floor(eye: Vector2, look: Vector2) -> Vector2:
	var far := 5.0
	if "camera" in _m._player and _m._player.camera and _m._player.camera.is_inside_tree():
		var along: Vector3 = -_m._player.camera.global_basis.z
		if along.y < -0.05:
			far = clampf(_m._player.camera.global_position.y / -along.y * Vector2(along.x, along.z).length(), 1.5, 14.0)
	return eye + look * far


## You said you'd name it, and now you say "gerald". "" if that's something else.
func the_name(said: String) -> String:
	if wants_name < 0:
		return ""
	var id := wants_name
	wants_name = -1
	if _m.feelings.age > _name_until or _world().by_id(id).is_empty():
		return ""
	var hit := YourWords._has("^(?:um+ |uh+ |hm+ |ok |okay |maybe |how about |what about |call it |name it |it's |its name is |i'll call it |let's call it |i want to call it |the name is )*([a-z][a-z' -]{1,22})$", said.strip_edges().rstrip("?!., "))
	if hit == null or hit.get_string(1) in ["no", "nothing", "never mind", "nevermind", "i don't know", "idk", "dunno", "yes", "wait"] or hit.get_string(1).split(" ").size() > 3:
		return ""
	last = id
	return hit.get_string(1)
