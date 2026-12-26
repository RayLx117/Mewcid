class_name CityLook
extends RefCounted
## Where the raccoon gets the idea for how this world begins, and who has a say in it: you, if you want to, and the internet.
##
## Before he lays the first stone he wants to know from you how it should look. You may write anything. Then he looks that up, takes the
## colors out of the pictures he finds and what the pages say about it, and what you said counts most. If you say nothing, he rolls for
## something out there himself and begins with that. Whenever you want, he does it all over again, see is_about. How a look is made: way_look.gd

const WAITS := 75.0            # seconds for you, before he goes with his own idea
const PATIENCE := 300.0        # and never longer than that, even if you had no chance to see the question
const LOOKS_FOR := 90.0        # seconds he may look things up before he starts anyway
const NO_SEAT := 30.0          # and as long as this he waits for a place at the computer, or for the internet
const ENOUGH := 3              # pictures
const PEOPLE := "(?i)\\b(?:born|politician|player|footballer|actor|actress|singer|writer|company|surname|given name|album|season|election|list of|code|language|award|law|software)\\b" # what doesn't look like a place
const FILLER := "(?i)\\b(?:uh+|um+|like|maybe|please|just|kind of|sort of|kinda|sorta|you know|or something|something|i (?:want|would like|think|guess|wanna)|i'?d (?:like|love)|can you|could you|would you|make|want|do|have|give|it|them|this|that|to|be|look|looks|looking|really|very|some|the|a|an|with|and|in|for|of|all|so|should|is|are|raccoon|spawn(?: area)?|start(?:ing)? area|area|middle|lobby|redo|rebuild|replace|tear down|start over|remove|delete|change|turn|into|instead|different(?:ly)?|again|current|(?:do not|don'?t) (?:really )?(?:like|want)|hate|ugly|boring|my|your|our|new one|plaza|roads?|paths?|streets?|sidewalks?|ground|floor|theme|themed|style|styled|vibes?|everything|whole|world|place|please)\\b"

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
var _things: Array[Dictionary] = []  # what will stand around the middle, see rim.gd
var _small: Array[Dictionary] = [] # and what is so small that it only lies around, see tiny.gd
var _palette: Array = []       # the colors of something you named, if nobody knew them by heart
var _only_things := false      # an older world: the look stays, but what stands around is new
var _brings := false           # they are on their way
var _read := ""
var _meant := {}               # and the internet, of your words
var _thought := {}             # what a thinking model made of it
var _went := false
var _asks := false             # he found out that he doesn't know what that is, and asked, see meaning.gd


func _init(m: CatMind) -> void:
	_m = m


func _asking() -> Asking:
	return _m._world.asking


## Whether the first stone may be laid.
func is_ready() -> bool:
	return phase == "" and (not look.is_empty() or not _m.architect.is_beginning())


func tick(delta: float) -> void:
	if phase == "":
		if not look.is_empty() and not look.has("size") and not _m.architect.is_beginning() and _m.architect._b.is_empty():
			_brings_up_to_date()
			return
		if _m.doing == "tap" and _m._desk and _m.architect.must_build(): # not now. First the ground
			_m._desk._left = minf(_m._desk._left, 1.0)
		if look.is_empty() and _m.architect.is_beginning(): # also if something of yours stands there already
			if said != "": # you answered, and then the game was closed
				_search_for(topic(said))
			else:
				_ask_you()
		return
	_since += delta
	if phase == "asks" and _since > PATIENCE and not (_asking() and _asking().is_writing()): # you sit at the computer, or are gone. He doesn't stand around forever
		if _asking():
			_asking().drop("look")
		counts.alone = counts.get("alone", 0) + 1
		_heard("")
		return
	if phase == "searches" and _only_things:
		if not _brings or _since > LOOKS_FOR:
			_decide_things()
		return
	if phase == "searches":
		if not _went and _m.doing == "tap" and _m._desk and about != "": # he was there for something else. This comes first
			_m._get_down()
		if not _went and _since > 1.0 and about != "" and not _m._can_surf(): # a slow computer only has one place. The other one lets him
			var other := _m._world.other_of(_m.whose)
			if other and other._desk:
				other._desk._left = minf(other._desk._left, 1.0)
		if not _went and not _asks and _m._can_surf() and not _m.doing.begins_with("tap") and _m.feelings.talks <= 0.0:
			_went = true
			_m.go_surfing(about)
		var back: bool = _went and not _m.doing.begins_with("tap") and _since > 8.0
		if _since > LOOKS_FOR or back or _since > NO_SEAT and not _went and about != "" or _pictures.size() >= ENOUGH and not _brings or not searches:
			_decide()


# --- You first ---------------------------------------------------------------------------------------

func _ask_you(once_more := false) -> void:
	phase = "asks"
	_since = 0.0
	if _asking() == null or not _asking().is_somebody_there():
		_heard("")
		return
	counts.asked = counts.get("asked", 0) + 1
	var words := _m.feelings.pick("nothing here yet. i like that. how should it look, the middle and all the roads?|i'm going to build the middle and the roads now. how do you want them? anything goes.|before i lay the first stone: what should this place look like? the ground, the lights, the things beside the roads?")
	if once_more:
		words = _m.feelings.pick("okay, all of it new. how should the middle and the roads look now?|good, i'll take it all out and lay it again. what should it look like this time?|then i do it over. tell me: what should this place look like?")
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
	_read = ""
	_thought = {}
	_meant = {}
	_asks = false
	about = what
	_things.clear()
	_small.clear()
	_palette.clear()
	_only_things = false
	_brings = false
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
	if said != "" and _m._world.ask_web.is_there() and not _m._world.ask_web.is_busy():
		_asks = true
		var mine := said
		Meaning.ask(_m._world, said, "the round starting area in the middle and the four main roads", func(m: Dictionary) -> void:
			if said == mine and phase == "searches":
				_asks = false
				_since = 0.0
				_meant = m
				if m.has("theme") and what.split(" ", false).size() > 4: # nobody finds a picture of a whole sentence
					about = m.theme
				_look_for_things())
	else:
		_look_for_things()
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
		_look_for_things()
		_m.feelings.feel("he found how this place begins", {"interest": 0.35, "joy": 0.1}, "Nobody told me how it should look here. So I pulled something out of the internet with my eyes closed: \"%s\". The ground will be made after that." % about))


## What you want to have standing there, and colors nobody knows by heart. If you named nothing, benches and flowers go everywhere.
func _look_for_things() -> void:
	var mine := about
	_brings = true
	var asked := Rim.asked_for(said)
	var go := func() -> void:
		if about != mine or phase != "searches":
			return
		var names := Rim.names_for(asked, "", "").slice(0, Rim.MOST)
		counts.things = names.size()
		var others := Rim.unknown(asked).slice(0, 5)
		for tiny: String in Rim.small_for(said, "").slice(0, 2):
			var m := ModelShelf.find(tiny)
			if not m.is_empty():
				ModelShelf.bring(_m._world, m, tiny, func(recipe: Dictionary) -> void:
					var it := Tiny.from_thing(recipe, tiny)
					if not it.is_empty() and about == mine and phase == "searches":
						_small.append(it))
		Rim.fetch(_m._world, names, func(it: Dictionary) -> void:
			if it.is_empty() and not others.is_empty() and about == mine: # then the big sites, where everybody puts their models
				_hunt(others, mine)
			else:
				_comes(it, mine))
	var named := WayLook.named_set(said)
	if named != "" and WayLook._set_in(said).is_empty() and _m._world.ask_web.is_there() and not _m._world.ask_web.is_busy(): # "RGB in peacock colors": which ones are those?
		_m._world.ask_web.look_up("what colors is %s? main colors" % named, func(told: String) -> void:
			if about == mine and phase == "searches":
				_palette = colors_in(told)
				go.call())
	else:
		go.call()


## Which colors a text names most, the first one first.
static func colors_in(text: String) -> Array:
	var counted := {}
	for hit in Pastime._match("(?i)\\b(%s)\\b" % "|".join(PackedStringArray(WayLook.COLORS.keys()))).search_all(text.left(3000)):
		var c: String = WayLook.COLORS[hit.get_string(1).to_lower()]
		counted[c] = counted.get(c, 0) + 1
	var out := counted.keys()
	var first := out.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool: return counted[a] > counted[b] or counted[a] == counted[b] and first.find(a) < first.find(b))
	return out.slice(0, 4) if out.size() > 1 else []


## Things nobody has on the shelf here. One after the other, and only the best of a few.
func _hunt(names: Array, mine: String) -> void:
	if about != mine or phase != "searches":
		return
	if names.is_empty() or _things.size() >= Rim.MOST:
		_brings = false
		return
	var name: String = names[0]
	ModelHunt.look(_m._world, name, "", func(picks: Array) -> void:
		if about != mine or phase != "searches":
			return
		ModelHunt._take(_m._world, name, picks.slice(0, 2), {}, func(shape: Dictionary, _pick: Dictionary) -> void:
			var it := Rim.thing(shape, name)
			if not it.is_empty():
				counts.hunted = counts.get("hunted", 0) + 1
				_comes(it, mine)
			_hunt(names.slice(1), mine)))


func _comes(it: Dictionary, mine: String) -> void:
	if about != mine or phase != "searches":
		return
	if it.is_empty():
		_brings = false
	elif _things.size() < Rim.MOST and not _things.any(func(o: Dictionary) -> bool: return o.of == it.of):
		_things.append(it)


## He is at the computer because of this.
func wants_pictures() -> bool:
	return phase == "searches" and _went and _pictures.size() < ENOUGH


func sees(picture: Image, _name: String) -> void:
	if phase != "searches" or picture == null or _pictures.size() >= ENOUGH * 2:
		return
	_pictures.append(picture)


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
	if not _meant.is_empty():
		counts.explained = counts.get("explained", 0) + 1
		new = WayLook.with(new, WayLook.read("%s. %s" % [_meant.get("look", ""), "ground made of " + _meant.material if _meant.has("material") else ""], about))
		if _meant.has("colors"):
			new = WayLook.with(new, WayLook.read("%s roads with %s lights" % [_meant.colors[0], _meant.colors[-1]]))
	new.swing = 0.0 # a page that has a river in it somewhere is no reason to walk in curves. What it's about is
	_goes_its_way(new)
	WayLook.soften(new) # a star only if you want a star
	if said != "":
		new = WayLook.with(new, WayLook.read(said, said))
	if WayLook.named_set(said) != "" and WayLook._set_in(said).is_empty() and (_palette.size() > 1 or new.light.size() > 1): # the colors of something, and no others
		new = WayLook.with(new, {"light": _palette if _palette.size() > 1 else new.light, "moves": "flow", "edge": 1.0, "bright": 1.0})
	_strew(new)
	new.name = Gate.cut(Gate.plain(about if about != "" else WayLook.told(new)), 40)
	new.words = Gate.cut(said, 160)
	new.figures = _things.slice(0, Rim.MOST)
	new.figures = new.figures.filter(WayLook._is_figure)
	if not WayLook.is_sound(new):
		new = WayLook.born(rng)
	look = new
	WayLook.paint(look)
	counts.decided = counts.get("decided", 0) + 1
	counts.pictures = _pictures.size()
	_pictures.clear()
	_read = ""
	# What he builds beside it should go with it, a little.
	_m.architect._wake()
	var paints: Array = _m.architect.manner.colors
	paints[1] = Color(str(paints[1])).lerp(Manner.quiet(Color(str(look.stuff))), 0.6).to_html(false)
	paints[3] = Manner.quiet(Color(str(look.accent if rng.randf() < 0.5 else look.light[0]))).to_html(false)
	_all_again()
	_m.feelings.feel("he knows how it will look", {"interest": 0.3, "joy": 0.2, "pride": 0.1}, "%s. That's what the ground will be. %s" % [WayLook.told(look).capitalize().left(1) + WayLook.told(look).substr(1), "You wanted it, and I found out how." if said != "" else "It's from \"%s\". Nobody else has a place like that." % about if about != "" else "I made it up while I looked at nothing."])
	_m.feelings.say(_m.feelings.pick("okay, i know how it should look!|i got it! watch this!|now i know what to do. here we go!"), "happy", 0.95)


## Straight, unless it's about something where ways wind. In one piece, unless it's about something made of stones.
func _goes_its_way(new: Dictionary) -> void:
	var words := said + ". " + about
	new.swing = 0.35 if Pastime._match("(?i)\\b(?:%s)\\b" % WayLook.NATURAL).search(words) else 0.0
	if Pastime._match("(?i)\\b(?:%s)\\b" % WayLook.OF_STONE).search(words):
		new.joint = "slabs"
	new.lamps = 1.0 if Pastime._match("(?i)\\b(?:lamps?|lamp ?posts?|street ?lights?|lanterns?|light poles?)\\b").search(said) else 0.0


## Flowers, pebbles, sparks: only where they belong.
func _strew(new: Dictionary) -> void:
	var found := Tiny.found(said, about, _read, new, _m._rng)
	if not _small.is_empty() and (found.sown > 0.0 or Pastime._match("(?i)\\b(?:little|tiny|small|mini)\\b").search(said)):
		found.little = (_small + found.little).slice(0, Tiny.MOST)
		found.sown = maxf(found.sown, 0.5)
	new.merge(found, true)


## What is there already gets the new look, one after the other, the middle first.
func _all_again() -> void:
	again.clear()
	for b: Dictionary in _m._world.buildings.list:
		if Buildings.plan_of(b).kind == "street":
			again.append(int(b.id))


## A world from before there were sidewalks. Its colors stay, and he lays the ground once more, the way he does it now.
func _brings_up_to_date() -> void:
	phase = "searches"
	_since = 0.0
	_things.clear()
	_small.clear()
	_only_things = true
	_brings = false
	if searches and about != "" and not YourWords.is_private(said):
		_look_for_things()


func _decide_things() -> void:
	phase = ""
	_only_things = false
	var new := look.duplicate(true)
	new.size = 2.0
	new.joint = "none"
	_goes_its_way(new)
	WayLook.soften(new)
	new = WayLook.with(new, WayLook.read(said, said)) if said != "" else new
	_strew(new)
	new.figures = _things.slice(0, Rim.MOST)
	new.rim = Plaza.WAYS[_m._rng.randi() % Plaza.WAYS.size()]
	new.figures = new.figures.filter(WayLook._is_figure)
	if WayLook.is_sound(new):
		look = new
		WayLook.paint(look)
		_all_again()
	else:
		look.size = 0.0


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
	var world := _m._world
	var key: String = b.plan.key
	var about_it := {"key": key, "runs": Streets.runs(b.plan)}
	if key.begins_with("long"):
		var now: Rect2 = about_it.runs[0]
		var lane := Streets.lane_of(world, int(key.right(1)), Buildings.plan_of(world.buildings.list[world.buildings.list.find_custom(func(o: Dictionary) -> bool: return Buildings.plan_of(o).get("key", "") == "lobby")]).get("look", {}))
		var d := Blueprint.out_of(int(key.right(1)))
		about_it.runs = [lane.merge(Rect2(lane.get_center() * d.orthogonal().abs() + d.abs() * now.position, now.size * d.abs()))] # as long as it was
	elif key.begins_with("door"):
		var p := world.order.part(int(key.get_slice(" ", 1)))
		var there: Array[Rect2] = Streets.all(world, true).filter(func(r: Rect2) -> bool: return not about_it.runs.has(r))
		var way := Streets.from_door(world, p, there) if not p.is_empty() else []
		if not way.is_empty():
			about_it.runs = way
	var plan := Streets.plan_for(world, about_it, b.plan.manner, _m._rng, look)
	if b.plan.has("gaps"):
		plan.gaps = b.plan.gaps.duplicate(true)
	return plan


# --- Any time later -------------------------------------------------------------------------------------------

## "Make the roads black with red lights", "can the paths look like lava": about all of them, not about one more.
static func is_about(text: String) -> bool:
	var t := text.to_lower()
	return Pastime._match("(?i)\\b(?:roads|paths|streets|sidewalks|walkways|pavements?|paving|spawn(?: area)?|lobby|plaza|(?:the|this) (?:middle|square|ground)|street ?lamps|(?:the|all the|those|these) (?:lamps|road|path|street)|start(?:ing)? area)\\b").search(t) != null \
			and Pastime._match("(?i)\\b(?:make|turn|change|redo|repave|pave|want|wish|should|could|can|have|give|paint|lay|more like|look(?:ed)? like|into)\\b").search(t) != null \
			and Pastime._match("(?i)\\b(?:moving|belts?|conveyor|who|why|when|did you|do you|where|how do|how did|name|called)\\b").search(t) == null \
			and (Pastime._match("(?i)\\b(?:look(?:ed|s)? like|more like|style|themed?|into|different|another|new)\\b").search(t) != null or not WayLook.read(t, t).is_empty())


## "Redo the spawn area", "i don't like the lobby": something has to happen, but he has to ask what.
static func wants_it_new(text: String) -> bool:
	return Pastime._match("(?i)\\b(?:redo|rebuild|re-?make|re-?design|re-?work|re-?decorate|start over|do over|tear down|replace|change|get rid of|remove|delete|(?:do not|don'?t) (?:really )?like|hate|(?:is|looks?|so) (?:ugly|boring|bad|wrong)|(?:make|do|build) (?:a )?new)\\b").search(text) != null \
			and Pastime._match("(?i)\\b(?:spawn|start(?:ing)? area|lobby|plaza|main roads?|all the roads|(?:the|this) middle)\\b").search(text) != null \
			and Pastime._match("(?i)^(?:who|why|when|did|do you|what|how)\\b").search(text.strip_edges()) == null


## You want it different. false if he can't think about that now.
func wish(text: String) -> bool:
	if phase == "searches":
		return false
	if phase == "asks" and _asking():
		_asking().drop("look")
	var left := " ".join(RegEx.create_from_string(FILLER).sub(text, " ", true).split(" ", false)).rstrip("?!., ")
	if left.length() < 3 and _asking() and _asking().is_somebody_there():
		_ask_you(true)
		return true
	_heard(text if left.length() >= 3 else "")
	return true


## All of it is gone. He wants it back, but first he wants to hear from you how. See architect.gd: is_beginning.
func forget_all() -> void:
	if phase == "asks" and _asking():
		_asking().drop("look")
	phase = ""
	look = {}
	said = ""
	about = ""
	again.clear()


# --- Saving ------------------------------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"look": look.duplicate(true), "said": said, "about": about, "again": again.duplicate()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if WayLook.is_sound(d.get("look")):
		look = d.look
		WayLook.paint(look)
	said = d.said.left(300) if d.get("said") is String else ""
	about = d.about.left(80) if d.get("about") is String and Gate.kind_words(d.about) else ""
	if d.get("again") is Array:
		for id: Variant in d.again.slice(0, 200):
			if id is float or id is int:
				again.append(int(id))
