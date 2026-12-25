class_name Imagining
extends RefCounted
## Where an animal's own ideas come from: a dream, two things that happen to be on its mind together, or a
## question to the small thinking model, "what would I do?". The answer is always one of the things that can
## really be done here, and is checked like everything else.

const ASK_EVERY := 420.0
const THINK_EVERY := 200.0

var next := {}                # {"vision", "why", "what": piece|drawing|act} it wants to do as soon as it can
var plays := {}              # title -> {"times", "love"}: what it has in its repertoire
var hands := []              # other ways of drawing it has seen, see hand.gd
var made := 0
var asked := 0

var _m: CatMind
var _asked_at := -1e5
var _thought_at := -1e5


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


## Things on its mind that it can picture, the dearest first.
## Only things: nobody can put a hat on "gardening", or come on stage as that.
func on_its_mind(most: int) -> Array:
	var f := _f()
	var names: Array = f.subjects.keys().filter(func(n: String) -> bool: return Vision.can_be_used(n) and not Cards.is_no_thing(n))
	names.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest + 0.3 * f.subjects[a].fondness > f.subjects[b].interest + 0.3 * f.subjects[b].fondness)
	return names.slice(0, most)


## Called whenever it stops to think. An answer takes a while, so it is for the next time.
func wonder() -> void:
	var brain: Brain = _m._world.brain
	var names := on_its_mind(12)
	if not next.is_empty() or not brain.is_there() or names.size() < 3 or _f().age - _asked_at < ASK_EVERY:
		return
	_asked_at = _f().age
	asked += 1
	var hows := PackedStringArray()
	for how: String in Vision.HOWS:
		hows.append("%s: %s" % [how, Vision.HOWS[how].told])
	var made_before := _m._world.names_made(6, _m.whose)
	brain.ask(Brain.who(_f(), _m.whose, "You have a new idea for something that has never existed. Choose what fits how you feel and what is on your mind. Be surprising, not random. Answer only with the form."),
		"THINGS YOU CAN MAKE: %s\nWAYS TO CHANGE OR JOIN THEM:\n%s\nYOU MADE LATELY: %s\n\nWhat would you do now? \"why\" is one short sentence in your own simple words, starting with I." % [", ".join(PackedStringArray(names)), "\n".join(hows), ", ".join(PackedStringArray(made_before))],
		{"type": "object", "additionalProperties": false, "required": ["first", "how", "second", "do", "when", "it", "why"], "properties": {
			"first": {"type": "string", "enum": names}, "how": {"type": "string", "enum": Vision.HOWS.keys()}, "second": {"type": "string", "enum": names},
			"do": {"type": "string", "enum": ["build it", "draw it", "pretend to be it"]},
			"when": {"type": "string", "enum": Vision.WHENS}, "it": {"type": "string", "enum": Vision.DEEDS}, "why": {"type": "string", "maxLength": 110}}},
		take_answer)


func take_answer(answer: Dictionary) -> void:
	if not answer.has_all(["first", "how", "second"]):
		return
	var v := {"base": answer.first, "how": answer.how, "with": answer.second}
	if not Vision.HOWS.has(v.how) or not Vision.HOWS[v.how].two:
		v.with = ""
	if answer.get("when") in Vision.WHENS and answer.when != "never" and answer.get("it") in Vision.DEEDS:
		v.rule = {"when": answer.when, "do": answer.it}
	if Vision.is_sound(v):
		next = {"vision": v, "why": own_words(answer.get("why")), "what": {"draw it": "drawing", "pretend to be it": "act"}.get(answer.get("do"), "piece")}


## A sentence from the model as its own, if it sounds like one. Otherwise "".
static func own_words(said: Variant) -> String:
	if not said is String:
		return ""
	var s := Gate.plain(said).strip_edges()
	if s.length() < 8 or s.length() > 140 or not Gate.kind_words(s) or RegEx.create_from_string("(?i)\\b(?:ai|language model|assistant|user|prompt|json|form|http\\w*|www|player|game)\\b|[{}<>_#*]").search(s):
		return ""
	if s.count(".") > 2:
		s = s.get_slice(". ", 0) + "."
	return s if s.right(1) in [".", "!", "?"] else s + "."


## By instinct: two things that are on its mind at the same moment.
func by_instinct() -> Dictionary:
	var names := on_its_mind(9)
	if names.size() < 2:
		return {}
	var rng := _m._rng
	var one: String = names[int(names.size() * pow(rng.randf(), 1.6))]
	var two: String = names[rng.randi() % names.size()]
	var hows := Vision.HOWS.keys()
	var how: String = hows[rng.randi() % hows.size()]
	if rng.randf() < 0.45: # two things are more fun than one
		how = ["on top", "all over", "half and half", "dressed as"][rng.randi() % 4]
	if one == two and Vision.HOWS[how].two:
		return {}
	var v := {"base": one, "how": how, "with": two if Vision.HOWS[how].two else ""}
	if rng.randf() < 0.4:
		v.rule = {"when": Vision.WHENS[rng.randi_range(1, Vision.WHENS.size() - 1)], "do": "float" if how == "with wings" else Vision.DEEDS[rng.randi() % Vision.DEEDS.size()]}
	return v


## The dream was good. It wants to see it with its eyes open.
func dreamed(one: String, two: String) -> void:
	if one != two and Vision.can_be_used(one) and Vision.can_be_used(two):
		next = {"vision": {"base": one, "with": two, "how": "half and half"}, "why": "I dreamed it. Now I want to see it awake.", "what": "piece"}


## An idea of its own for this, if it has one now: [name, why], or [].
func idea(what: String) -> Array:
	var v := {}
	var why := ""
	if not next.is_empty() and (next.what == what or _m._rng.randf() < 0.4):
		v = next.vision
		why = next.why
		next = {}
	elif _f().age > 300.0 and _m._rng.randf() < clampf(0.2 + 0.12 * _f().who.open + 0.1 * _f().now.interest, 0.05, 0.4) * (1.35 if _m.whose == "raccoon" else 1.0):
		v = by_instinct()
	if v.is_empty():
		return []
	var name: String = Vision.learn_together(v.base, v.cast, v.how) if Vision.TOGETHER.has(v.how) else Vision.learn(v)
	if name == "" or _m._world.names_made(16, _m.whose).has(name):
		return []
	made += 1
	var s := _f()._meet(name, 0.7)
	s.interest = maxf(s.interest, 0.7)
	var asks := Vision.question(v)
	_f().ask(asks, "vision:" + name, 0)
	return [name, why if why != "" else asks]


# --- Plays ---------------------------------------------------------------------------------

## It looked at a picture somebody made, and saw how.
func saw_art(picture: Image, name: String, liking: float) -> void:
	if hands.any(func(h: Dictionary) -> bool: return h.name == name):
		return
	var h := Hand.of_picture(picture, name)
	if h.is_empty() or not Hand.is_sound(h):
		return
	h.love = clampf(liking, 0.0, 1.0)
	hands.append(h)
	if hands.size() > 8:
		hands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.love > b.love)
		hands.pop_back()
	_f().write("I looked at \"%s\" for a long time. Not at what it is. At how: %s. I could draw like that." % [name, Hand.told(h.style)])


## Now and then it draws the way somebody else did, to find out what that's like.
func draw_like_somebody(item: Dictionary) -> void:
	var pick := {}
	var most := 0.45
	for h: Dictionary in hands:
		var want: float = h.love + _m._rng.randf_range(-0.5, 0.35)
		if want > most:
			most = want
			pick = h
	if pick.is_empty():
		return
	item.hand = {"name": pick.name, "style": pick.style.duplicate(), "colors": pick.colors.duplicate()}
	if _m._rng.randf() < 0.55:
		item.colors = pick.colors.map(func(c: String) -> String: return SoftThing.harmonize(Color(c)).to_html(false))
	item.why = "%s Drawn the way \"%s\" is: %s." % [item.get("why", ""), pick.name, Hand.told(pick.style)]


func _drew_like_somebody(item: Dictionary) -> void:
	var score: float = item.get("score", 0.5)
	for h: Dictionary in hands:
		if h.name == item.hand.name:
			h.love = clampf(lerpf(h.love, score, 0.4) - 0.03, 0.0, 1.0)
	if score < 0.6:
		return
	var w: World = _m._world
	if _m.whose == "cat":
		w.style = Hand.grown(w.style, item.hand.style, 0.14)
	else:
		w.his_style = Hand.grown(w.own_style(_m.whose), item.hand.style, 0.14)
	if _m.senses.ready_for("wrote about its own hand", 1500.0):
		_f().write("My own lines go a little bit like \"%s\" now. I didn't decide that." % item.hand.name)


## A page told a story. It will want to be everyone in it.
func heard(page: Page, said: String, liking: float) -> void:
	var title := Surfing.short_title(page.title)
	if plays.has(title) or not Gate.kind_words(title):
		return
	var p := Show.from_text(title, page.about, said, page.address)
	if not p.is_empty() and Show.learn(p):
		add_play(title, liking)
		_f().write("\"%s\" is a story. I could be %s. All of them." % [title, Show.cast(p)])


func add_play(title: String, love: float) -> void:
	plays[title] = {"times": 0, "love": clampf(love, 0.0, 1.0)}
	while plays.size() > 14:
		var least: String = plays.keys()[0]
		for t: String in plays:
			if plays[t].love < plays[least].love:
				least = t
		plays.erase(least)


## A story it loves and has never been in pulls at it, whatever else it keeps thinking of.
func wish(wishes: Dictionary) -> void:
	var most := 0.0
	for t: String in plays:
		if plays[t].times == 0:
			most = maxf(most, plays[t].love)
	wishes.act *= 1.0 + 1.5 * most


## What it wants to put on now, or {}.
func a_play() -> Dictionary:
	var rng := _m._rng
	for t: String in plays.keys():
		if not Show.known.has(t):
			plays.erase(t)
	var best := ""
	var most := 0.35
	for t: String in plays:
		var want: float = plays[t].love * (1.0 if plays[t].times == 0 else 0.7) + rng.randf_range(-0.4, 0.4)
		if want > most:
			most = want
			best = t
	if best != "" and rng.randf() < 0.75:
		return Show.known[best]
	var names := on_its_mind(7)
	if names.size() < 2 or rng.randf() > 0.3 + 0.2 * _f().who.playful:
		return {}
	var one: String = names[rng.randi() % names.size()]
	names.erase(one)
	var p := Show.made_up(one, names[rng.randi() % names.size()], rng)
	if not Show.learn(p):
		return {}
	add_play(p.title, 0.5)
	return p


## The story as something that stays: built, or drawn in little pictures.
func keep_story(p: Dictionary) -> void:
	var who := []
	for s: Dictionary in p.scenes:
		if not who.has(s.as) and Vision.can_be_used(s.as):
			who.append(s.as)
	if who.size() < 2:
		return
	var draw := _m._rng.randf() < 0.45
	next = {"vision": {"base": p.title, "how": "strip" if draw else "scene", "cast": who.slice(0, 4)}, "why": "When I stop playing it, it's gone. So I'm making one that stays.", "what": "drawing" if draw else "piece"}


## What a picture on a page shows, if somebody wrote it down: "A boat on a lake below a mountain".
func saw_scene(words: String, liking: float) -> void:
	if not next.is_empty() or words.length() < 12 or not Gate.kind_words(words) or _m._rng.randf() > liking * 0.6:
		return
	var there := Show.things_in(words)
	if there.size() < 2:
		return
	next = {"vision": {"base": words.get_slice(".", 0).left(44).get_slice(",", 0).strip_edges(), "how": "scene", "cast": there.slice(0, 4)}, "why": "There was a picture of this. I want to walk around it.", "what": "piece"}


## It's over. A good evening makes it want to play this again.
func played(title: String, watched: bool) -> void:
	if not plays.has(title):
		add_play(title, 0.5)
	var p: Dictionary = plays[title]
	p.times += 1
	p.love = clampf(lerpf(p.love, 0.5 + 0.35 * _f().now.joy + (0.2 if watched else 0.0), 0.4) - 0.03 * p.times, 0.0, 1.0)
	if next.is_empty() and p.love > 0.5 and _m._rng.randf() < 0.5:
		keep_story(Show.known.get(title, {"title": title, "scenes": []}))
	var o: CatMind = _m._world.other_of(_m.whose)
	if o and not o.doing in ["sleep", "bed_go"] and o.cat.position.distance_to(_m.cat.position) < 14.0:
		o.feelings.feel("%s played \"%s\"" % [o.feelings.their_name(), title], {"company": 0.15, "joy": 0.12, "interest": 0.12, "them.liking": 0.03, "them.curiosity": 0.06}, "" if o._imagining.plays.has(title) else o._company._say("{Them} was everyone in \"%s\". I watched until the end.", "The cat did \"%s\". All by itself. I know how it goes now.") % title)
		if not o._imagining.plays.has(title):
			o._imagining.add_play(title, 0.35 + 0.4 * o.feelings.them.liking)


func to_data() -> Dictionary:
	return {"plays": plays.duplicate(true), "hands": hands.duplicate(true)}


func from_data(d: Variant) -> void:
	if d is Dictionary and d.get("hands") is Array:
		hands = d.hands.filter(func(h: Variant) -> bool: return Hand.is_sound(h) and h.get("love") is float).slice(0, 8)
	if d is Dictionary and d.get("plays") is Dictionary:
		for t: Variant in d.plays:
			var p: Variant = d.plays[t]
			if t is String and Show.known.has(t) and p is Dictionary and p.get("times") is float and p.get("love") is float:
				plays[t] = p


# --- Afterwards ----------------------------------------------------------------------------

## The thing stands there now. It gets the life it was given in the idea.
func finished(item: Dictionary) -> void:
	if not item.has("recipe"):
		return
	var name := World.name_of(item)
	var v: Dictionary = Cards.of(name).get("vision", {})
	if not v.is_empty():
		_f().settle("vision:" + name, 0)
		if v.has("rule") and item.type == "piece" and not item.has("life"):
			item.life = [{"when": v.rule.when, "do": v.rule.do, "because": "I made that up."}]
			_m._world.life.changed(item)
	if item.has("hand"):
		_drew_like_somebody(item)
	_think_about(item)


## "It's done. What do you think?"
func _think_about(item: Dictionary) -> void:
	var brain: Brain = _m._world.brain
	if not brain.is_there() or _f().age - _thought_at < THINK_EVERY:
		return
	_thought_at = _f().age
	var name := World.name_of(item)
	var others := on_its_mind(10)
	if others.size() < 2:
		return
	var score: float = item.get("score", 0.5)
	brain.ask(Brain.who(_f(), _m.whose, "You write a diary in very short, simple, honest sentences. Answer only with the form."),
		"You just finished %s (%s). %s You think it came out %s.\n\"note\" is one sentence for your diary about it, something only you would notice. \"reminds_me_of\" is what it makes you think of now." % [Feelings.a(name), "a drawing" if item.type == "drawing" else "built from cubes", item.get("why", ""), "very well" if score > 0.7 else ("all right" if score > 0.4 else "wrong")],
		{"type": "object", "additionalProperties": false, "required": ["note", "reminds_me_of"], "properties": {"note": {"type": "string", "maxLength": 120}, "reminds_me_of": {"type": "string", "enum": others}}},
		func(answer: Dictionary) -> void:
			var note := own_words(answer.get("note"))
			if note != "":
				_f().write(note)
				item.thought = note
			if answer.get("reminds_me_of") is String and _f().subjects.has(answer.reminds_me_of):
				var s: Dictionary = _f().subjects[answer.reminds_me_of]
				s.interest = minf(s.interest + 0.2, 1.0)
				s.from = name)
