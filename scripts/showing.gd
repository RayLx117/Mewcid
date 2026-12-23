class_name Showing
extends RefCounted
## "Can I show you something?" It comes and watches your hands. Then it looks at what you hold: what colors it has, how big
## it is, who made it, what it could be. If it doesn't know the thing, it asks. What you call it is its name from then on,
## what you say it is good for is something it knows, and maybe something it wants to try, even if nobody here can do that
## yet (wanting.gd, creator.gd). The rest it finds out by itself, on the computer.

const WAITS := 60.0
const REACH := 6.0

var thing := {}                 # what you two are looking at
var asks := ""                  # "what is this" or "what for"
var shown := 0
var _m: CatMind
var _until := -1.0
var _sure := 0.0                # how long you've been holding this one
var _hand := -1                 # what you held before, so it knows what is new
var _seen := {}                 # number of a thing -> true
var _known: Array = []


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


func _main() -> Node:
	var main := _m._world.get_parent()
	return main if main and "carrying" in main and main.carrying else null


## What you hold, or what is in the middle of your view, right in front of you.
func what_you_mean() -> Dictionary:
	var main := _main()
	if main == null:
		return {}
	var held: Dictionary = main.carrying.held()
	if not held.is_empty():
		return held
	var at: Dictionary = main.carrying.aimed(REACH) if main.is_inside_tree() else {}
	return at if at.has("recipe") or at.get("type", "") == "furniture" else {}


## You want it to look. at_once: at what is there already.
func begins(at_once := false) -> void:
	if at_once:
		var now := what_you_mean()
		if not now.is_empty():
			_m._stand_still()
			_m._be("show", 6.0)
			sees(now)
			return
	var held: Dictionary = _main().carrying.held() if _main() else {}
	_hand = -1 if not held.is_empty() and not _seen.has(int(held.get("id", -1))) else int(held.get("id", -1)) # you may have it in your hand already
	_until = _f().age + WAITS * maxf(_m.pace, 1.0)
	_sure = 0.0
	_known = _m._with_you.names_it_knows()
	_m.looks_at_you = 12.0
	if _m._around_player(4.0):
		_m._be("show", WAITS)
	else:
		_m.doing = "show_go"
		_m._go(_m._beside_you())


func is_waiting() -> bool:
	return _until > _f().age


func next(doing: String) -> void:
	if doing == "show_go":
		_m._be("show", WAITS)
	elif is_waiting() and _m._around_player(9.0):
		_until = -1.0
		_m.talking.speak("was that it?|i didn't see anything." if _m.whose == "cat" else "and? empty hands?|i came for nothing?", "plain")
		_m._rest()
	else:
		_until = -1.0
		_m._rest()


func tick(delta: float) -> void:
	if not _known.is_empty():
		Guess.learn(_known, 2)
	var main := _main()
	if main == null or _m.doing == "sleep":
		return
	var held: Dictionary = main.carrying.held()
	var id := int(held.get("id", -1)) if not held.is_empty() else -1
	if not is_waiting():
		_wonders(held, id, delta)
		return
	if _m.doing != "show":
		return
	_m.looks_at_you = maxf(_m.looks_at_you, 2.0)
	_sure = _sure + delta if id >= 0 and id != _hand else 0.0
	if _sure > 1.0 / maxf(_m.pace, 1.0) and _m._around_player(REACH):
		_until = -1.0
		sees(held)


## You walk around with something it has never seen. Now and then that is enough.
func _wonders(held: Dictionary, id: int, delta: float) -> void:
	if id < 0 or _seen.has(id) or World.maker_of(held) == _m.whose or held.has("called") or not _m.doing in ["rest", "visit"] or not _m._around_player(4.5):
		_sure = 0.0
		return
	_sure += delta
	if _sure > 6.0 and not _m.talking.is_busy() and _m.senses.ready_for("wonders what you hold", 900.0):
		sees(held)


## You put something down or gave it something while it watched.
func you_gave(item: Dictionary) -> void:
	if is_waiting() and _m._around_player(12.0):
		_until = -1.0
		sees(item)


## Does it know what that is?
func knows(item: Dictionary) -> bool:
	return World.maker_of(item) != "you" or item.has("called") or item.get("type", "") == "furniture"


func sees(item: Dictionary) -> void:
	thing = item
	shown += 1
	_m.refer.last = int(item.get("id", -1))
	_seen[int(item.get("id", -1))] = true
	if _seen.size() > 200:
		_seen.erase(_seen.keys()[0])
	_m.looks_at_you = 9.0
	var f := _f()
	var name := World.name_of(item)
	var cat := _m.whose == "cat"
	var known := knows(item)
	var mine := World.maker_of(item) == _m.whose
	var guess := _guess(item) if not known else ""
	var says := ""
	var tone := "idea"
	if item.has("recipe"):
		_m._think_of([_m._shape_of(item)])
	if not known:
		asks = "what is this"
		f.feel("you showed it something", {"interest": 0.3, "company": 0.15, "you.curiosity": 0.12, "you.warmth": 0.02}, "%s held something out to me. %s. I had never seen one." % [Senses._first(f.your_name()), looks(item).capitalize()])
		if guess != "":
			says = "oh. is it %s?|what's this? %s?" % [Cards.a(guess), Cards.a(guess)] if cat else "ooh. %s? no. what is it?|is that %s? tell me." % [Cards.a(guess), Cards.a(guess)]
		else:
			says = "oh. what's this?|what is that? it's %s." % _color_of(item) if cat else "ooh. what's that?|what is it? is it worth something?"
		_m.cat.hop = 0.4
	elif mine:
		asks = ""
		tone = "happy"
		f.feel("you showed it its own %s" % name, {"joy": 0.08, "company": 0.1}, "")
		says = "that's my %s.|i made that. you kept it." % name if cat else "hey. that's mine. nice, isn't it?|i know that %s. i made it." % name
	else:
		var s: Dictionary = f.subjects.get(name, {})
		asks = "what for" if not _knows_use(name) and s.get("fondness", 0.0) > -0.3 and _m._rng.randf() < 0.6 else ""
		f.feel("you showed it %s" % Feelings.a(name), {"interest": 0.15, "company": 0.12, "you.warmth": 0.01}, "")
		says = "%s.%s" % [Cards.a(name), (" what does it do?" if cat else " what's it good for?") if asks == "what for" else (" i know those." if cat else " seen better. seen worse, too.")]
	var on := func(answer: Dictionary) -> void:
		var own := Talking.sayable(str(answer.get("say", "")))
		var its_tone: String = answer.tone if answer.get("tone") in Talking.TONES else tone
		if asks == "what is this" and not own.contains("?"):
			own = ""
		_m.talking.shown(own if own != "" else f.pick(says), its_tone, "" if asks == "what is this" else name, asks)
	var brain: Brain = _m._world.brain
	if not brain.is_there():
		on.call({})
		return
	_m.talking._asking = true
	brain.ask(_m.talking._self(), "They show you something in their hand: %s. %s%s\nSay one short thing about it, at most 12 words, small letters, in your own way.%s" % [looks(item),
			"It is %s%s. " % [Cards.a(name), ", you made it yourself" if mine else ""] if known else "You don't know what it is. ", "It looks a bit like %s to you. " % Cards.a(guess) if guess != "" else "",
			" Ask them what it is." if asks == "what is this" else (" Ask them what it does." if asks == "what for" else "")],
		{"type": "object", "properties": {"say": {"type": "string", "maxLength": 80}, "tone": {"type": "string", "enum": Talking.TONES}}, "required": ["say", "tone"]},
		func(answer: Dictionary) -> void:
			_m.talking._asking = false
			on.call(answer), true)


func _knows_use(name: String) -> bool:
	return not Cards.scraps_of(name).get("wants", []).is_empty() or _m._with_you.heard.use_of(name) != ""


func _guess(item: Dictionary) -> String:
	if item.get("type", "") != "piece":
		return ""
	var row := Guess.best(Guess.form(World.design_of(item.recipe).cells), _m._with_you.names_it_knows(), _m._imagining.on_its_mind(4))
	return row[0] if row[1] > WithYou.SURE else ""


## What one sees of it, in words: "small and flat, mostly gray with some red".
static func looks(item: Dictionary) -> String:
	if item.get("type", "") == "furniture":
		return "a piece of furniture, %s" % Cards.a(item.kind)
	if item.get("type", "") == "drawing":
		return "a drawing in %s" % _color_of(item)
	var design := World.design_of(item.recipe)
	var size := Vector3(design.size) * Design.CUBE
	var words := PackedStringArray(["tiny" if maxf(size.x, maxf(size.y, size.z)) < 0.6 else ("big" if maxf(size.x, maxf(size.y, size.z)) > 2.2 else "small")])
	var wide := maxf(size.x, size.z)
	if size.y > wide * 1.6:
		words.append("tall")
	elif size.y < wide * 0.45:
		words.append("flat")
	elif minf(size.x, size.z) > wide * 0.8 and size.y > wide * 0.8:
		words.append("chunky")
	return "%s, made of %d blocks, %s" % [" and ".join(words), design.cells.size(), _color_of(item, true)]


static func _color_of(item: Dictionary, two := false) -> String:
	var often := {}
	if item.get("type", "") == "piece":
		var cells: Dictionary = World.design_of(item.recipe).cells
		for c: Vector3i in cells:
			if cells[c] < item.colors.size():
				var word := color_name(Color(str(item.colors[cells[c]])))
				often[word] = often.get(word, 0) + 1
	else:
		for hex: Variant in item.get("colors", []):
			var word := color_name(Color(str(hex)))
			often[word] = often.get(word, 0) + 1
	var all := often.keys()
	all.sort_custom(func(a: String, b: String) -> bool: return often[a] > often[b])
	return "in many colors" if all.is_empty() else ("mostly %s with some %s" % [all[0], all[1]] if two and all.size() > 1 else all[0])


static func color_name(c: Color) -> String:
	if c.v < 0.25:
		return "black"
	if c.s < 0.16:
		return "white" if c.v > 0.82 else "gray"
	if c.h * 360.0 < 48.0 and c.h * 360.0 > 12.0 and c.v < 0.62:
		return "brown"
	return Order.color_word(c)


# --- You tell it ---------------------------------------------------------------------------------

## "It's a camera", "a camera that takes pictures", "it's called flurb": [name, what it does]. ["", ""] if there is no name in it.
func name_in(said: String) -> Array:
	said = said.to_lower().replace("’", "'").rstrip("?!., ").strip_edges()
	var use := ""
	var cut := RegEx.create_from_string("(?:[,.;] ?(?:it|you|and|so) |\\b(?:that|which|it can|you can|you could|for|to|because|and (?:it|you)|with (?:it|which)) )(.{4,})$").search(said.substr(6)) if said.length() > 10 else null
	if cut:
		use = said.substr(6 + cut.get_start()).lstrip(",.; ")
		said = said.left(6 + cut.get_start()).rstrip(",.; ")
	said = RegEx.create_from_string("^(?:(?:well|oh|um|uh|so|ah|haha|yes|yeah|yep|no|nope|nah|this|that|it|they|these|its|is|are|'s|'re|this's|it's|that's|they're|of|called|named|just|like|only|actually|supposed to be|meant to be|kind of|sort of|a kind of|i call (?:it|this)|i made|call it|my|our|your|the|an?|some|one of (?:my|the)|name(?:'s| is)?)[ ,]+)+").sub(said + " ", "").strip_edges()
	var words := said.split(" ", false)
	var kept := []
	for w in words:
		if (kept.is_empty() and w in ["big", "small", "little", "old", "new", "nice", "cool", "pretty", "really", "very", "red", "blue", "green", "pink", "white", "black", "yellow", "tiny", "huge"]) and words.size() > 1:
			continue
		kept.append(w)
	var name := YourHands.clean_word(" ".join(PackedStringArray(kept.slice(0, 3))))
	if kept.size() > 3 or name.length() < 2 or Talking.LITTLE.has(name) or YourWords.is_rude(name) or not Gate.kind_words(name) or YourWords.is_private(said) or (YourWords.is_ordinary(name) and Cards.named(name) == "" and not name in ["house", "home", "door", "bed", "world", "hand", "room"]):
		return ["", ""]
	return [name, use]


## Your answer to its question. Returns {"says", "tone", "asks", "about", "hint"}, or {} if it was something else.
func hears(said: String, kind: String) -> Dictionary:
	if asks == "" or thing.is_empty() and asks == "what is this":
		return {}
	var f := _f()
	var cat := _m.whose == "cat"
	var bare := said.to_lower().rstrip("?!., ").strip_edges()
	if Exchange._is(Exchange.DONT_KNOW, bare) or _is_a_guess(bare):
		var it := asks
		asks = ""
		var name := World.name_of(thing)
		if it == "what for":
			_m._with_you.heard.wants(name)
			return {"says": "then i'll find out." if cat else "i'll find out. i always do.", "tone": "idea", "asks": "", "about": name, "hint": "They don't know what it does. You will look it up on the computer. "}
		return {"says": "then it can be anything.|it doesn't have to be something." if cat else "you made it and you don't know? i like that.", "tone": "happy", "asks": "", "about": "", "hint": "They don't know themselves what it is. "}
	if asks == "what is this":
		if kind in ["yes", "no"] and bare.length() < 6: # "is it a boat?" "yes"
			var guess := _guess(thing)
			if kind == "yes" and guess != "":
				return _is_called(guess, "")
			return {"says": "no? what then?|hm. what is it?", "tone": "idea", "asks": "what is this", "about": "", "hint": "Your guess was wrong. Ask what it is then. "}
		var got := name_in(said)
		if got[0] == "":
			return {}
		return _is_called(got[0], got[1])
	if kind in ["why", "again", "hello", "order", "build", "make"] or bare.split(" ", false).size() < 2 and Deeds.doing_in(bare) == "":
		return {}
	return _is_for(World.name_of(thing), bare)


static func _is_a_guess(bare: String) -> bool:
	return bare in ["nothing", "nothing really", "just something", "anything", "whatever", "you tell me", "what do you think", "guess"]


func _is_called(name: String, use: String) -> Dictionary:
	var f := _f()
	var cat := _m.whose == "cat"
	var real: String = Cards.named(name) if Cards.named(name) != "" else name
	var knew := f.subjects.has(real) or Cards.can_make(real)
	if World.maker_of(thing) == "you":
		_m._with_you.name_it(thing, real)
		thing.fondness = clampf(thing.get("fondness", 0.5) + 0.1, 0.0, 1.0)
	else:
		_m._with_you.heard.wants(real)
	f._meet(real, 0.6).interest = clampf(f._meet(real, 0.6).interest + 0.35, 0.0, 1.0)
	_m._with_you.heard.talked(real, "what is")
	f.feel("you told it what something is", {"interest": 0.25, "company": 0.15, "you.trust": 0.02, "you.gratitude": 0.1}, "%s showed me %s. Now the thing and the word belong together." % [Senses._first(f.your_name()), Feelings.a(real)])
	if use != "":
		var more := _is_for(real, use)
		more.hint = "It's %s. " % Cards.a(real) + more.hint
		return more
	if _knows_use(real) and knew:
		asks = ""
		return {"says": "%s. of course. i know those. yours is different.|oh. %s. now i see it." % [Cards.a(real), Cards.a(real)] if cat else "%s! i knew it. almost.|%s? i read about those." % [Cards.a(real), Cards.a(real)], "tone": "happy", "asks": "", "about": real, "hint": "Now you know: it's %s. You had heard of that before. " % Cards.a(real)}
	asks = "what for"
	return {"says": "%s. what does it do?|%s. i never had one here. what is it for?" % [real, real] if cat else "%s? and what does it do?|%s. okay. what can you do with it?" % [Cards.a(real), Cards.a(real)], "tone": "idea", "asks": "what for", "about": real,
			"hint": "Now you know its name: it's %s. You don't know what one does with it, so ask that. You will look it up on the computer as well. " % Cards.a(real)}


## What it does is something it can want.
func _is_for(name: String, use: String) -> Dictionary:
	var f := _f()
	var cat := _m.whose == "cat"
	asks = ""
	if YourWords.is_private(use) or YourWords.is_rude(use) or not Gate.kind_words(use):
		return {}
	_m._with_you.heard.remember("%s: %s" % [name, use], name)
	_m._with_you.heard.wants(name)
	var doing := Deeds.doing_in(use)
	var s := f._meet(name, 0.6)
	s.interest = clampf(s.interest + 0.2, 0.0, 1.0)
	f.feel("you told it what %s is for" % Feelings.a(name), {"interest": 0.3, "company": 0.12, "joy": 0.08, "you.trust": 0.02}, "%s told me about %s: %s. I want to see that." % [Senses._first(f.your_name()), Feelings.the(name), Talking.sayable(use)])
	if doing != "":
		var scraps := Cards.scraps_of(name).duplicate(true)
		var want := {"doing": doing, "on": name if name.length() < 30 else "", "how": ["%s: %s." % [name.capitalize(), use.left(150)]], "from": "you"}
		var had: Array = scraps.get("wants", []).filter(func(w: Dictionary) -> bool: return w.doing != doing)
		scraps.wants = [want] + had.slice(0, Wants.MOST - 1)
		Cards.keep_scraps(name, scraps)
	if _m._world.abilities.find(doing, name) != "" and doing != "":
		return {"says": "%s. i can do that!" % doing, "tone": "happy", "asks": "", "about": name, "hint": "You have learned to do exactly that already, tell them. "}
	return {"says": ("%s. i want to try that.|really? %s?" % [doing, doing] if cat else "%s? i need that. now.|%s. can i? can i?" % [doing, doing]) if doing != "" else ("okay. i didn't know that." if cat else "huh. clever thing."), "tone": "idea", "asks": "", "about": name,
			"hint": "They told you what it does. You find that exciting%s. " % (", and you would love to try %s" % doing if doing != "" else "")}


## For a thinking model: what you hold right now.
func in_your_hand() -> String:
	var main := _main()
	var held: Dictionary = main.carrying.held() if main else {}
	if held.is_empty():
		return ""
	return "In their hand: %s. " % ("%s (%s)" % [Cards.a(World.name_of(held)), looks(held)] if knows(held) else "something you don't know, %s" % looks(held))
