class_name CityLook
extends RefCounted
## Where the raccoon gets the idea for how this world begins, and who has a say in it: you, if you want to, and the internet.
##
## Before he lays the first stone he wants to know from you how it should look. You may write anything. Then he looks that up, takes the
## colors out of the pictures he finds and what the pages say about it, and what you said counts most. If you say nothing, he rolls for
## something out there himself and begins with that. Whenever you want, he does it all over again, see is_about. How a look is made: way_look.gd

const WAITS := 75.0            # seconds for you, before he goes with his own idea
const LOOKS_FOR := 90.0        # seconds he may look things up before he starts anyway
const NO_SEAT := 30.0          # and as long as this he waits for a place at the computer, or for the internet
const ENOUGH := 3              # pictures
const PEOPLE := "(?i)\\b(?:born|politician|player|footballer|actor|actress|singer|writer|company|surname|given name|album|season|election|list of|code|language|award|law|software)\\b" # what doesn't look like a place
const FILLER := "(?i)\\b(?:uh+|um+|like|maybe|please|just|kind of|sort of|kinda|sorta|you know|or something|something|i (?:want|would like|think|guess|wanna)|i'?d (?:like|love)|can you|could you|would you|make|want|do|have|give|it|them|this|that|to|be|look|looks|looking|really|very|some|the|a|an|with|and|in|for|of|all|so|should|is|are|raccoon|spawn(?: area)?|area|middle|lobby|plaza|roads?|paths?|streets?|sidewalks?|ground|floor|theme|themed|style|styled|vibes?|everything|whole|world|place|please)\\b"

static var searches := DisplayServer.get_name() != "headless" # the checks have no time for it

var look := {}                 # how it looks in this world. {} in one from before he asked
var phase := ""                # "", "asks", "searches"
var said := ""                 # what you wanted, in your words
var about := ""                # what it is made after
var again: Array[int] = []     # what has to be laid once more, by id
var counts := {}

var _m: CatMind
var _since := 0.0
var _pictures: Array[Image] = []
var _figures: Array[Dictionary] = [] # things from those pictures, and shapes somebody made of them
var _names: Array[String] = []
var _asks_shapes := 0
var _read := ""
var _thought := {}             # what a thinking model made of it
var _went := false


func _init(m: CatMind) -> void:
	_m = m


func _asking() -> Asking:
	return _m._world.asking


## Whether the first stone may be laid.
func is_ready() -> bool:
	return phase == "" and (not look.is_empty() or not _m.architect.is_beginning())


func tick(delta: float) -> void:
	if phase == "":
		if _m.doing == "tap" and _m._desk and _m.architect.must_build(): # not now. First the ground
			_m._desk._left = minf(_m._desk._left, 1.0)
		if look.is_empty() and _m.architect.is_beginning(): # also if something of yours stands there already
			if said != "": # you answered, and then the game was closed
				_search_for(topic(said))
			else:
				_ask_you()
		return
	_since += delta
	if phase == "searches":
		if not _went and _m.doing == "tap" and _m._desk and about != "": # he was there for something else. This comes first
			_m._get_down()
		if not _went and _since > 1.0 and about != "" and not _m._can_surf(): # a slow computer only has one place. The other one lets him
			var other := _m._world.other_of(_m.whose)
			if other and other._desk:
				other._desk._left = minf(other._desk._left, 1.0)
		if not _went and _m._can_surf() and not _m.doing.begins_with("tap") and _m.feelings.talks <= 0.0:
			_went = true
			_m.go_surfing(about)
		var back: bool = _went and not _m.doing.begins_with("tap") and _since > 8.0
		if _since > LOOKS_FOR or back or _since > NO_SEAT and not _went and about != "" or _pictures.size() >= ENOUGH and (_asks_shapes == 0 and _since > 25.0) or not searches:
			_decide()


# --- You first ---------------------------------------------------------------------------------------

func _ask_you() -> void:
	phase = "asks"
	_since = 0.0
	if _asking() == null or not _asking().is_somebody_there():
		_heard("")
		return
	counts.asked = counts.get("asked", 0) + 1
	var words := _m.feelings.pick("nothing here yet. i like that. how should it look, the middle and all the roads?|i'm going to build the middle and the roads now. how do you want them? anything goes.|before i lay the first stone: what should this place look like? the ground, the lights, the things beside the roads?")
	_asking().ask({"key": "look", "who": _m.whose, "text": words, "hint": "a neon city, a candy forest, black roads with red lights, anything at all", "options": ["surprise me"], "wait": WAITS, "opens": true, "done": _heard})


## What you answered. "": nothing, or he should decide.
func _heard(answer: Variant) -> void:
	var words := str(answer) if answer is String else ""
	if words.to_lower() in ["surprise me", "you decide", "whatever", "idk", "i don't know", "dunno", "anything", "your choice", "no"]:
		words = ""
	said = Gate.cut(Gate.plain(words).strip_edges(), 300)
	counts.heard = counts.get("heard", 0) + int(said != "")
	if said != "":
		_m.feelings.feel("you told him how it should look", {"joy": 0.2, "interest": 0.35, "you.warmth": 0.05}, "You said: \"%s\". I wrote it down word for word. Now I have to find out what that looks like when it's a floor." % Gate.cut(said, 120))
		_m.feelings.say(_m.feelings.pick("ooh, i like that! give me a moment.|yes! i'll look something up first.|good idea! let me look for pictures."), "happy", 0.9)
	_search_for(topic(said))


## What it's about, without everything that is only talk: short enough to type into a search box.
static func topic(words: String) -> String:
	if words == "":
		return ""
	var best := ""
	for part in Pastime._match("[^,.;:!?\\n]+").search_all(words):
		var p := RegEx.create_from_string(FILLER).sub(part.get_string(), " ", true)
		p = " ".join(p.split(" ", false))
		if p.length() > 2 and best.length() + p.length() < 60:
			best += (" " if best != "" else "") + p
	# The colors he heard already. What he has to see is the rest: "haunted lighthouse", not "haunted lighthouse black red".
	var rest := RegEx.create_from_string("(?i)\\b(?:%s|lights?|lines?|strips?|colou?rs?)\\b" % "|".join(PackedStringArray(WayLook.COLORS.keys()))).sub(best, " ", true)
	var once: Array[String] = []
	for w in rest.split(" ", false):
		if not once.any(func(o: String) -> bool: return o.to_lower() == w.to_lower()):
			once.append(w)
	rest = " ".join(PackedStringArray(once))
	if rest.length() > 3:
		return rest
	return best if best.length() > 2 else Gate.cut(words, 60)


# --- Then the internet -----------------------------------------------------------------------------------

func _search_for(what: String) -> void:
	phase = "searches"
	_since = 0.0
	_went = false
	_pictures.clear()
	_figures.clear()
	_names.clear()
	_asks_shapes = 0
	_read = ""
	_thought = {}
	about = what
	if not searches:
		_decide()
		return
	if what == "": # his own way in: a number, and whatever the internet has behind it
		_went = true
		_draw_one(4)
		return
	if YourWords.is_private(said) or not Gate.kind_words(what): # that stays between you two
		_went = true
		_decide()
		return
	if WayLook.read(said, said).size() < 3: # his own small head helps out where the words alone say little
		_m._world.brain.ask(Brain.who(_m.feelings, _m.whose, "You are a builder. Answer only with the form."), WayLook.asked(said), WayLook.form(), func(a: Dictionary) -> void: _thought = a)


func _draw_one(tries: int) -> void:
	_m._world.roller.roll(_m.whose, func(one: Dictionary) -> void:
		if phase != "searches" or about != "":
			return
		var name: String = one.get("name", "").get_slice(",", 0)
		if tries > 1 and (name.length() < 3 or Pastime._match(PEOPLE).search("%s %s" % [name, one.get("is", "")])):
			_draw_one(tries - 1)
			return
		about = name if name.length() > 2 else _m.feelings.obsession
		if about == "":
			_decide()
			return
		_went = false
		_since = 0.0
		_m.feelings.feel("he found how this place begins", {"interest": 0.35, "joy": 0.1}, "Nobody told me how it should look here. So I pulled something out of the internet with my eyes closed: \"%s\". The ground will be made after that." % about))


## He is at the computer because of this.
func wants_pictures() -> bool:
	return phase == "searches" and _went and _pictures.size() < ENOUGH


func sees(picture: Image, name: String) -> void:
	if phase != "searches" or picture == null or _pictures.size() >= ENOUGH * 2:
		return
	_pictures.append(picture)
	if name.length() < 3 or not Gate.kind_words(name) or _names.has(name) or _names.size() >= 3:
		return
	_names.append(name)
	var cut := func() -> void: # nobody made one. Then it gets cut out of the picture itself
		_stands_there(ShapeReader.from_picture(picture, name), name)
	_asks_shapes += 1
	_m._ways._find_shape(name, name, 0, func(found: Dictionary) -> void:
		_asks_shapes -= 1
		if found.has("recipe") and not found.recipe.is_empty():
			_stands_there(found.recipe, name)
		else:
			cut.call())


func _stands_there(recipe: Dictionary, name: String) -> void:
	if phase != "searches" or _figures.size() >= 3:
		return
	var figure := WayLook.figure_from(recipe, name)
	if not figure.is_empty():
		_figures.append(figure)


func reads(title: String, text: String) -> void:
	if phase == "searches" and _read.length() < 24000:
		_read += title + ". " + text.left(6000) + "\n"


# --- And then it's his ----------------------------------------------------------------------------------------

func _decide() -> void:
	phase = ""
	var rng := _m._rng
	var world := _m._world
	var new := look if not look.is_empty() and said != "" else WayLook.born(rng) # somebody who has a wish keeps the rest
	new = WayLook.with(new, WayLook.see(_pictures))
	if not _pictures.is_empty():
		new.erase("print")
		new.erase("outline")
	for picture in _pictures: # the first one that has a lot in it gets laid as the floor, the first clear thing gives the middle its shape
		if not new.has("print"):
			var laid := WayLook.print_of(picture)
			if WayLook.is_rich(laid):
				new.print = laid
				new.tile = 0.85 if rng.randf() < 0.6 else 1.275
				new.long = 1.0
		if not new.has("outline"):
			var shape := WayLook.outline_of(picture)
			if not shape.is_empty():
				new.outline = shape
	new = WayLook.with(new, WayLook.read(_read, about))
	new = WayLook.with(new, _thought)
	if said != "":
		new = WayLook.with(new, WayLook.read(said, said))
	new.name = Gate.cut(Gate.plain(about if about != "" else WayLook.told(new)), 40)
	new.words = Gate.cut(said, 160)
	var things: Array = []
	for word in (said + " " + about).to_lower().replace(",", " ").split(" ", false):
		var one := word.trim_suffix("s")
		if one.length() > 2 and not things.has(one) and Cards.can_make(one) and not Pastime._match(FILLER).search(one):
			things.append(one)
	for thing: String in new.get("things", []):
		if not things.has(thing):
			things.append(thing)
	if things.is_empty() and Cards.can_make(about):
		things.append(about)
	new.figures = _figures.slice(0, 3)
	for thing: String in things:
		var figure := WayLook.figure_of(thing) if new.figures.size() < 3 and not _names.has(thing) else {}
		if not figure.is_empty():
			new.figures.append(figure)
	if not WayLook.is_sound(new):
		new = WayLook.born(rng)
	look = new
	counts.decided = counts.get("decided", 0) + 1
	counts.pictures = _pictures.size()
	_pictures.clear()
	_read = ""
	# What he builds beside it should go with it, a little.
	_m.architect._wake()
	var paints: Array = _m.architect.manner.colors
	paints[1] = Color(str(paints[1])).lerp(Manner.quiet(Color(str(look.stuff))), 0.6).to_html(false)
	paints[3] = Manner.quiet(Color(str(look.accent if rng.randf() < 0.5 else look.light[0]))).to_html(false)
	again.clear()
	for b: Dictionary in world.buildings.list: # what is there already gets the new look, one after the other
		if Buildings.plan_of(b).kind == "street":
			again.append(int(b.id))
	_m.feelings.feel("he knows how it will look", {"interest": 0.3, "joy": 0.2, "pride": 0.1}, "%s. That's what the ground will be. %s" % [WayLook.told(look).capitalize().left(1) + WayLook.told(look).substr(1), "You wanted it, and I found out how." if said != "" else "It's from \"%s\". Nobody else has a place like that." % about if about != "" else "I made it up while I looked at nothing."])
	_m.feelings.say(_m.feelings.pick("okay, i know how it should look!|i got it! watch this!|now i know what to do. here we go!"), "happy", 0.95)


## What he is busy with before the first stone lies, for whoever wonders. "" afterwards.
func told() -> String:
	if phase != "searches":
		return ""
	if about == "" or YourWords.is_private(said):
		return "thinking about how it should look here"
	return "%s \"%s\" for the ground and the roads" % ["looking at pictures of" if _went else "about to look up", Gate.cut(about, 40)]


## The next piece that still looks like before, or {}.
func to_lay_again() -> Dictionary:
	while not again.is_empty():
		var b := _m._world.buildings.by_id(again[0])
		if not b.is_empty() and b.phase == "done" and b.plan.get("kind") == "street":
			return b
		if not b.is_empty() and b.phase != "done": # he's still at it
			return {}
		again.pop_front()
	return {}


## The same way, with the new look.
func laid_again(b: Dictionary) -> Dictionary:
	again.erase(int(b.id))
	var plan: Dictionary = b.plan.duplicate(true)
	plan.look = look.duplicate(true)
	for i in plan.posts.size(): # they stay where they are. What's there now may be thinner, but not much thicker
		var was: float = Streets.solids(b.plan)[i].size.x * 0.5
		var kind := WayLook.post_for(look, i, _m._rng)
		if WayLook.wide_of(look, kind) > was + 0.12:
			for k in look.posts.size():
				if WayLook.wide_of(look, 10.0 + k) < WayLook.wide_of(look, kind):
					kind = 10.0 + k
		plan.posts[i][2] = kind
	return plan


# --- Any time later -------------------------------------------------------------------------------------------

## "Make the roads black with red lights", "can the paths look like lava": about all of them, not about one more.
static func is_about(text: String) -> bool:
	var t := text.to_lower()
	return Pastime._match("(?i)\\b(?:roads|paths|streets|sidewalks|walkways|pavements?|paving|spawn(?: area)?|lobby|plaza|(?:the|this) (?:middle|square|ground)|street ?lamps|(?:the|all the|those|these) (?:lamps|road|path|street))\\b").search(t) != null \
			and Pastime._match("(?i)\\b(?:make|turn|change|redo|repave|pave|want|wish|should|could|can|have|give|paint|lay|more like|look(?:ed)? like|into)\\b").search(t) != null \
			and Pastime._match("(?i)\\b(?:moving|belts?|conveyor|who|why|when|did you|do you|where|how do|how did|name|called)\\b").search(t) == null \
			and (Pastime._match("(?i)\\b(?:look(?:ed|s)? like|more like|style|themed?|into|different|another|new)\\b").search(t) != null or not WayLook.read(t, t).is_empty())


## You want it different. false if he can't think about that now.
func wish(text: String) -> bool:
	if phase == "searches":
		return false
	if phase == "asks" and _asking():
		_asking().drop("look")
	_heard(text)
	return true


# --- Saving ------------------------------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"look": look.duplicate(true), "said": said, "about": about, "again": again.duplicate()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if WayLook.is_sound(d.get("look")):
		look = d.look
	said = d.said.left(300) if d.get("said") is String else ""
	about = d.about.left(80) if d.get("about") is String and Gate.kind_words(d.about) else ""
	if d.get("again") is Array:
		for id: Variant in d.again.slice(0, 200):
			if id is float or id is int:
				again.append(int(id))
