class_name WithYou
extends RefCounted
## How one animal is with you: it watches you make things and guesses what they are, looks at them afterwards, asks
## for something now and then, makes up its mind about who you are, and gives something back.
##
## It never has to. How easily it asks grows with what you are to it, and it may be wrong about you. Everything it
## believes stands in the back of the notebook, where you can take it out. The walking is in cat_mind.gd.

const KINDS := ["beside", "see", "ask", "bring", "read_along", "tell"]
const STATES := ["beside", "see", "ask", "bring", "read_along", "tell", "hand_over"]
const GOING := ["beside_go", "see_go", "ask_go", "bring_go", "read_along_go", "tell_go", "fetch_go"]
const SURE := 0.4               # how much something has to look like a thing to say its name
const PATIENCE := 24.0          # seconds it waits for an answer
const MOST_BELIEFS := 40

var beliefs := {}               # "likes:owl", "color:tide", "hour:night", "makes:tall" -> {"v": -1 to 1, "sure": 0 to 1}
var answers := []               # [what it asked, what you said], the last few
var asked := 0
var answered_times := 0
var ignored := 0
var guessed := 0
var gave := 0
var lent := 0
var for_you := ""               # it's making this for you
var errand := ""                # a word from you it wants to look up
var hoped := {}                 # {"name", "until"}: it asked for a picture of this
var colors_next := ""           # the family you chose for its next thing
var heard: YourWords            # what stays of what you say

var _m: CatMind
var _since := {}
var _thing := {}                # what you made, that it is looking at
var _q := {}
var _q_next := {}
var _own := {}                  # a question of its own, from the model
var _own_at := -1e6
var _known: Array = []          # names it compares with
var _guess := ["", 0.0]
var _said_guess := ""
var _hour_at := -1e6
var made_alone := -1          # the best thing it made while you were gone. It wants you to know
var _bring_soon := false       # it has something for you, until it has told you so
var _set_out := -1e6            # when it last went to tell you. Something may come between
var _waits := -1.0              # a present from last time that it couldn't give you any more
var reading := ""              # something it loves, that you have on your screen right now
var _reading_at := -1e6
var _recall := {}              # something from another day it wants to ask you about: {"about", "says"}
var _asked_for := false        # you wanted it to bring this
var _botched := 0              # presents that didn't come out right. The second one it gives you anyway


func _init(mind: CatMind) -> void:
	_m = mind
	heard = YourWords.new(mind)


func _f() -> Feelings:
	return _m.feelings


func _hands() -> YourHands:
	var main := _m._world.get_parent()
	return main.hands if main and "hands" in main else null


func _ago(kind: String) -> float:
	return _f().age - _since.get(kind, -1e6)


## What it made while you were gone, once.
func show_what_it_made() -> Dictionary:
	var item: Dictionary = _m._world.by_id(made_alone) if made_alone >= 0 else {}
	made_alone = -1
	if not item.is_empty():
		_f().feel("it told you what it made while you were gone", {"company": 0.2, "pride": 0.15, "you.missing": -0.3}, "I told %s about %s. It's from when nobody was here." % [_f().your_name(), Cards.the(World.name_of(item))])
	return item


func you_are_busy() -> bool:
	return _you_build()


## How easily it comes to you with something, below 0 to about 1.
func comfort() -> float:
	var y: Dictionary = _f().you
	return 0.55 * y.trust + 0.5 * y.warmth + 0.15 * _f().who.open - 0.9 * y.hurt


# --- Wanting to ----------------------------------------------------------------------------

func wish(w: Dictionary) -> void:
	var f := _f()
	var up := func(v: float) -> float: return maxf(v, 0.0)
	if for_you != "" and _ago("bring") > 1200.0 and (not _m.job.has("recipe") or World.name_of(_m.job) != for_you): # that came to nothing. It hasn't forgotten you
		for_you = ""
		_since.bring = _f().age - 21600.0
	var near: bool = _m.senses.unheard < 20.0 and _m.senses.distance < 14.0
	if made_alone >= 0 and _m.senses.distance < 40.0 and _f().you.warmth > -0.2:
		w.visit = w.get("visit", 0.0) + 5.0
	if _waits >= 0.0:
		_thing = _m._world.by_id(int(_waits))
		_bring_soon = not _thing.is_empty()
		_waits = -1.0
	if _bring_soon and near and _f().age - _set_out > 90.0: # it still has to tell you
		w.bring = 30.0
		return
	var hands := _hands()
	if _you_build() and _m.senses.distance < 32.0 and _ago("beside") > 120.0: # it can hear that from far away
		w.beside = 16.0 * up.call(0.35 + 0.6 * f.you.curiosity + 0.6 * f.you.warmth + 0.3 * f.who.open + 0.3 * f.now.interest - f.you.hurt)
	if reading != "" and is_reading() and _ago("read_along") > 240.0:
		w.read_along = 14.0 * up.call(0.4 + 0.5 * f.you.warmth + 0.4 * f.you.curiosity + 0.3 * f.now.interest - f.you.hurt)
	if _m.senses.distance < 45.0 and not _m._world.away and not _m._world.player.seated:
		if heard.has_news(): # you wanted to know
			w.tell = 20.0 * clampf(0.6 + comfort(), 0.2, 1.0)
		elif near and comfort() > 0.1 and heard.to_recall() != "": # once in a while
			w.tell = 2.2 * up.call(0.3 + comfort())
	var new := unseen()
	if not new.is_empty():
		w.see = 12.0 / maxf(World.spot_of(new).distance_to(_m._here()) / 26.0, 1.0) * up.call(0.5 + f.you.curiosity + 0.4 * f.you.warmth + 0.3 * f.now.interest)
	_q_next = something_to_ask() if near and _ago("ask") > 300.0 * (1.0 + minf(ignored, 4)) else {}
	if not _q_next.is_empty():
		w.ask = (12.0 if _q_next.has("item") else 8.0 * clampf(_ago("ask") / 1300.0, 1.0, 4.0)) * up.call(0.12 + comfort()) * (1.0 + 0.4 * f.now.interest)
	if near and _ago("bring") > 1800.0 and for_you == "" and not _m._world.strain.is_full and gift_idea() != "":
		# Never a reward for a number of presents. A kind one gives sooner, a selfish one takes its time.
		w.bring = 3.4 * clampf(_ago("bring") / 3600.0, 1.0, 9.0) * up.call(0.9 * f.you.gratitude + 0.5 * f.you.warmth + 0.35 * f.who.kind - 0.45 - f.you.hurt)


## Even in the middle of its work, what you are doing over there can be too interesting. Not always.
func tempted() -> bool:
	if heard.waiting.has(errand) and _m._can_surf() and _m._rng.randf() < 0.3 + 0.4 * comfort(): # you asked, and it wants to know now
		_m.go_surfing(heads_out())
		return true
	var w := {}
	wish(w)
	for what: String in ["tell", "beside", "see", "ask", "read_along"] if _q_next.has("item") else ["tell", "beside", "see", "read_along"]:
		if w.has(what) and _m._rng.randf() < clampf(w[what] / 22.0, 0.0, 0.75) and start(what):
			return true
	return false


## Off to the computer, for the word it has in its head.
func heads_out() -> String:
	var word := errand
	errand = ""
	heard.sets_out(word)
	return word


func start(what: String) -> bool:
	_since[what] = _f().age
	match what:
		"tell":
			if not heard.has_news():
				var about := heard.to_recall()
				if about == "":
					return false
				_think_of_a_question(about)
			# The cat calls over from where it is. The raccoon has to see your face.
			if _m.senses.sees and _m.senses.distance < 9.0 and _m._rng.randf() < (0.65 if _m.whose == "cat" else 0.3):
				_tell_you()
			else:
				_go("tell_go", _m._beside_you())
		"beside":
			_guess = ["", 0.0]
			_said_guess = ""
			_go("beside_go", _m._world.sites.beside(_m._here()) if _m._world.sites.is_building() else (_next_to(_hands().spot(), 1.9) if _hands() and _hands().is_busy() else Vector2.INF))
		"read_along":
			var side := _your_side()
			if side < 0:
				return false
			var seat := _m._world.computer.seat(side, 3.6)
			_go("read_along_go", CatMind._flat(seat.origin + seat.basis.x * (1.3 if _m._rng.randf() < 0.5 else -1.3)))
		"see":
			_thing = unseen()
			if _thing.is_empty():
				return false
			_go("see_go", _m._in_front_of(_thing))
		"ask":
			_q = _q_next
			if _q.is_empty():
				return false
			_go("ask_go", _m._beside_you())
		"bring":
			if comes_to_tell():
				return true
			if _bring_soon:
				return false
			for_you = gift_idea()
			if for_you == "":
				return false
			_m._about = for_you
			_m._ponder("piece")
	return true


func _go(state: String, to: Vector2) -> void:
	if not to.is_finite():
		_m._rest()
		return
	_m.doing = state
	_m._go(_m._world.ground.nearest_free(to))


## Next to where you're working, not in your way: more to your side than across from you.
func _next_to(p: Vector2, far: float) -> Vector2:
	var you := CatMind._flat(_m._player.position)
	var side := (p - you).normalized().orthogonal()
	if side.dot(_m._here() - p) < 0.0:
		side = -side
	return p + side * far


func next(doing: String) -> void:
	match doing:
		"beside_go":
			_m._be("beside", _m._rng.randf_range(18.0, 40.0))
			_m._show_on_its_mind()
		"beside": _watched_you()
		"see_go": _m._be("see", _m._rng.randf_range(6.0, 11.0))
		"see": _what_is_it()
		"read_along_go": _m._be("read_along", _m._rng.randf_range(16.0, 40.0) if is_reading() else 0.0)
		"read_along": _read_along_with_you()
		"ask_go": _ask()
		"ask": _no_answer()
		"fetch_go": _fetch()
		"bring_go": _give()
		"hand_over":
			_put_it_here()
			_m._rest()
		"tell_go":
			if _m._around_player(6.0):
				_tell_you()
			else: # you walked off. It still knows it later
				_m._rest()
		"tell":
			_m.thought.forget()
			_m._rest()
		"bring":
			_m.cat.pose = Vector4.ZERO
			_m._rest()
		_: _m._rest()


func tick(delta: float) -> void:
	if _m._hold.get("how", "") == "for you":
		if not _m.doing in ["bring_go", "hand_over"]: # something came in between
			_put_it_here(false)
		elif _m.doing == "hand_over" and not _m._around_player(7.0):
			_m._timer = 0.0
	var hands := _hands()
	if _m.senses.looked_at != "":
		believe("likes:" + _m.senses.looked_at, 1.0, 0.25)
		_m.senses.looked_at = ""
	# It gets to know the outlines of things a few at a time.
	if _m.doing in ["see_go", "see", "beside_go", "beside"]:
		if _known.is_empty():
			_known = names_it_knows()
		Guess.learn(_known, 2)
	elif not _known.is_empty():
		_known = []
	if _m.doing == "read_along" and _your_side() < 0:
		_m._timer = 0.0
	if _m.doing == "beside":
		if _m._world.sites.is_building():
			if fposmod(_m._timer, 6.0) < delta:
				_watch_your_site()
		elif hands == null or not hands.is_busy():
			_m._timer = 0.0
		elif fposmod(_m._timer, 6.0) < delta:
			_wonder_what(hands)
	if _m.doing == "ask" and not _m._around_player(6.0):
		_m._timer = 0.0 # you walked off


func look_at() -> Vector3:
	if _m.doing == "beside" and _m._world.sites.is_building():
		var c := _m._world.sites.spot()
		return Vector3(c.x, 1.0, c.y)
	if _m.doing == "beside" and _hands() and _hands().is_busy():
		var p := _hands().spot()
		return Vector3(p.x, 0.8, p.y)
	if _m.doing == "read_along" and _your_side() >= 0:
		return _m._world.computer.face_of(_your_side())
	if _m.doing == "see" and not _thing.is_empty():
		return Vector3(_thing.at[0], 1.0, _thing.at[1])
	return _m._player.position + Vector3(0, 1.5, 0)


# --- What you read --------------------------------------------------------------------------

## The side of the computer where you sit, -1 if you don't.
func _your_side() -> int:
	for w in _m._world.web.pages():
		if w.in_use == "you":
			return w.side
	return -1


func is_reading() -> bool:
	return _your_side() >= 0 and _f().age - _reading_at < 240.0


## What is on your screen stands on the big one above it, too. If it's about something it loves, it sees that.
func you_read(page: Page) -> void:
	var f := _f()
	if _m._world.computer == null or _m.in_bed or _m._here().distance_to(CatMind._flat(_m._world.computer.position)) > 45.0:
		return
	var words := (page.title + " " + page.about).to_lower()
	var best := ""
	for name: String in f.subjects:
		if f.subjects[name].interest > maxf(0.5, f.subjects[best].interest if best != "" else 0.0) and Senses.has_word(words, name):
			best = name
	reading = best
	if best == "":
		return
	_reading_at = f.age
	believe("likes:" + best, 1.0, 0.2)
	if not _m.senses.ready_for("you read about it", 400.0):
		return
	f.feel("you were reading about something it loves", {"interest": 0.15, "company": 0.15, "you.curiosity": 0.1, "you.warmth": 0.01},
			"You had a page about %s on your screen. On YOUR screen. I didn't even show you.|You read about %s. I know some things about that. You could ask me.".replace("%s", Feelings.plural(best)))
	if can_be_said(best):
		f.say("oh, %s?|is that about %s?|i know a bit about %s.".replace("%s", Feelings.plural(best)), "curious", 0.7)


func _read_along_with_you() -> void:
	if is_reading():
		var f := _f()
		f.feel("it read along with you", {"company": 0.25, "interest": 0.12, "you.warmth": 0.02, "you.trust": 0.02},
				"I stood next to you and we read about %s. You scroll at a good speed.|We looked at the same page, you and I. It was about %s.".replace("%s", Feelings.plural(reading)))
	reading = ""
	_m._rest()


# --- Talking about it ------------------------------------------------------------------------

## What it read for you, or something from another day.
func _tell_you() -> void:
	var t := _m.talking
	var f := _f()
	_m.looks_at_you = 9.0
	if heard.has_news():
		var n: Dictionary = heard.news[0]
		var says := heard.telling(n)
		_m._think_of([_m._shape(Cards.recipe(n.word)) if Cards.can_make(n.word) else _m._sign("you")])
		t.speak(says[0], "idea")
		t._later(f.pick(says[1]), "idea" if n.found else "surprise", "nothing", n.word, 2.6, {"kind": "told"})
		heard.has_told(n)
	elif not _recall.is_empty():
		_m._think_of([_m._shape(Cards.recipe(_recall.about)) if Cards.can_make(_recall.about) else _m._sign("?")])
		heard.began_about(_recall.about)
		f.feel("it asked about something from before", {"company": 0.1, "you.curiosity": 0.1}, "%s and I talked about %s %s. I asked again. I wanted to know what happened to it." % [Senses._first(f.your_name()), Cards.plural(_recall.about), YourWords.day_words(int(heard.talks[_recall.about].day)) if heard.talks.has(_recall.about) else "before"])
		t._later(f.pick(_recall.says), "idea", "nothing", _recall.about, 0.2, {"kind": "recall"}, "still")
	_recall = {}
	_m._be("tell", _m._rng.randf_range(11.0, 18.0)) # long enough for an answer


func _think_of_a_question(about: String) -> void:
	_recall = {"about": about, "says": heard.ask_again(about)}
	var brain: Brain = _m._world.brain
	if not brain.is_there():
		return
	var mine := _recall
	var t: Dictionary = heard.talks[about]
	brain.ask(Brain.who(_f(), _m.whose, "Some days ago you talked with the one who visits you, and it's still in your head. Never ask for anything private. Answer only with the form."),
		"You talked about \"%s\" (%s).%s Ask them one short question about it that can be answered with yes or no, at most 10 words, small letters. The word \"%s\" has to be in it." % [about, {"i like": "they like it", "make": "they wanted one from you", "look up": "they wanted to know about it"}.get(t.kind, "it came up"), " You read: " + t.lines[0] if not t.lines.is_empty() else "", about],
		{"type": "object", "additionalProperties": false, "required": ["question"], "properties": {"question": {"type": "string", "maxLength": 80}}},
		func(answer: Dictionary) -> void:
			var says := Talking.sayable(str(answer.get("question", "")))
			if says.contains(about) and says.ends_with("?") and Reader._match(PRIVATE, says) == null:
				mine.says = says)


# --- What you make --------------------------------------------------------------------------

## Something of yours it hasn't looked at. Only what is near enough to come across.
func unseen() -> Dictionary:
	for item: Dictionary in _m._world.made_by("you"):
		if not item.get("seen", {}).has(_m.whose) and World.spot_of(item).distance_to(_m._here()) < 70.0:
			return item
	return {}


## The newest first, since those are what it has in its head.
func names_it_knows() -> Array:
	var out: Array = _m._imagining.on_its_mind(24)
	for name: String in Cards.mine.keys().slice(-90):
		if not out.has(name) and Vision.can_be_used(name):
			out.append(name)
	return out


func _you_build() -> bool:
	return _hands() != null and _hands().is_busy() or _m._world.sites.is_building()


## You build from a plan: it knows what that is, it looked at the sheet. A friend throws you a block now and then.
func _watch_your_site() -> void:
	var f := _f()
	var sites := _m._world.sites
	var name := sites.what()
	if name != "" and name != _said_guess:
		_said_guess = name
		if can_be_said(name):
			_m._think_of([_m._shape(Cards.recipe(name)) if Cards.can_make(name) else _m._sign("!")])
			f.say(("is that %s?|are you building %s? cool!" if _m.whose == "cat" else "are you building %s? nice!|oh, is that %s?").replace("%s", Feelings.a(name.to_lower())), "idea", 0.8)
	if _ago("lend") > 5.0 and f.you.trust + 0.4 * f.who.playful + 0.3 * f.who.kind > 0.4:
		for i in 3 if _m.whose == "cat" else 6: # he can't help himself
			sites.lend_a_paw(_m.cat.global_position + Vector3(0, 0.7, 0))
		_m.cat.tap()
		if _ago("lend") > 60.0:
			f.feel("it helped you build", {"company": 0.2, "joy": 0.12, "you.warmth": 0.03}, "We build %s together. %s holds the plan, I throw the blocks." % [Feelings.a(name.to_lower()), Senses._first(f.your_name())])
		_since.lend = f.age


## Something big of yours is done.
func you_built(b: Dictionary, name: String) -> void:
	var f := _f()
	var who := Senses._first(f.your_name())
	var what := Feelings.a(name.to_lower())
	believe("does:build", 1.0, 0.3)
	var far := Blueprint.area_of(b.plan).get_center().distance_to(_m._here())
	if _m.whose == "cat":
		f.feel("you built something big", {"joy": 0.2, "interest": 0.3, "you.curiosity": 0.15, "you.warmth": 0.05}, "%s built %s. A real one, one can stand in front of it. I want to go and look." % [who, what] if b.plan.kind != "house" else "%s built %s, with a door. I went in. It smells of new blocks." % [who, what])
	else:
		f.feel("you built something big", {"interest": 0.35, "pride": 0.1, "you.curiosity": 0.2, "you.warmth": 0.05}, "%s built %s. Without me! I walked around it twice. It stands. I'll lay a way to it." % [who, what])
	if far < 30.0:
		_m.cat.hop = 0.6
		if can_be_said(name):
			f.say(("wow, you made %s!|%s! it's so big!" if _m.whose == "cat" else "wow, you built %s! that's good!|%s! cool! i'll build a path to it.").replace("%s", what), "joy", 0.9)


## You lend him a hand at a site of his.
func you_help(b: Dictionary) -> void:
	var f := _f()
	f.feel("you help him build", {"company": 0.25, "joy": 0.15, "you.warmth": 0.05, "you.trust": 0.03}, "%s helps me with %s. Two builders! It goes up twice as fast. I pretend that I had planned it that way." % [Senses._first(f.your_name()), "\"%s\"" % b.name if b.name != "" else "it"])
	f.say("oh, thank you!|thanks for helping!|we're a good team!", "joy", 0.85)


func _wonder_what(hands: YourHands) -> void:
	var f := _f()
	if hands.doing == "build" and hands.bricks.size() >= 4:
		_guess = Guess.best(Guess.form(YourHands.cells_of(hands.bricks)[0]), _known, _m._imagining.on_its_mind(4))
		# A friend may add a block. Only one it's sure you'd have put there: the same, on the other side.
		if _m._timer > 3.0 and lent < 100 and _ago("lend") > 25.0 and f.you.trust + 0.4 * f.who.playful + 0.3 * f.who.kind > 0.5 and _m._rng.randf() < 0.5 and hands.lend_a_paw():
			_since.lend = f.age
			lent += 1
			_m.cat.tap()
			f.feel("it put a block on what you're building", {"company": 0.2, "joy": 0.12, "you.warmth": 0.03}, "I put one on, too. On the other side, so it matches.")
	elif hands.doing == "draw":
		_guess = Guess.best(Guess.form_of_drawing(hands._ink), _known, _m._imagining.on_its_mind(4))
	if _guess[1] > SURE + 0.08 and _guess[0] != _said_guess:
		_said_guess = _guess[0]
		_m._think_of([_m._shape(Cards.recipe(_guess[0]))])
		f.say("is it %s?|i think it's going to be %s!" % [_guess[0], Cards.a(_guess[0])], "idea", 0.78)


func _watched_you() -> void:
	_m.thought.forget()
	var f := _f()
	var who := f.your_name()
	f.feel("it watched you make something", {"interest": 0.15, "company": 0.15, "you.curiosity": 0.1, "you.warmth": 0.02},
			"%s is making something. I think it's %s." % [Senses._first(who), Cards.a(_said_guess)] if _said_guess != "" else "%s puts things together, too. I didn't know that.|I watched %s make something. I don't know what it will be." % [Senses._first(who), who])
	_m._rest()


## It stands in front of what you made.
func _what_is_it() -> void:
	if _thing.is_empty() or not _m._world.items.any(func(i: Dictionary) -> bool: return is_same(i, _thing)):
		_m._rest()
		return
	var f := _f()
	var who := f.your_name()
	var design := World.design_of(_thing.recipe)
	Guess.learn(_known, 400) # whatever is left
	var ink := YourHands.picture_from(_thing.get("picture"))
	var row := Guess.best(Guess.form_of_drawing(ink) if ink else Guess.form(design.cells), _known, _m._imagining.on_its_mind(4))
	guessed += 1
	var seen: Dictionary = _thing.get("seen", {}).duplicate()
	var named: bool = _thing.has("called")
	var name: String = World.name_of(_thing) if named else (row[0] if row[1] > SURE else "")
	# Its own taste decides, a little kinder for someone it likes.
	var kind := "drawing" if _thing.type == "drawing" else "piece"
	var liking := clampf(f.judge(kind, name if name != "" else World.name_of(_thing), design, _thing.colors, _m._rng).score + 0.12 * f.you.warmth - 0.1 * f.you.hurt, 0.0, 1.0)
	if name == "":
		f.subjects.erase(World.name_of(_thing)) # "your thing" is not a subject
	var words := ""
	if liking > 0.62:
		words = "%s made this. I looked at it for a long time." % Senses._first(who) if name == "" else "%s made %s. I'd like to make one, too." % [Senses._first(who), Cards.a(name)]
		f.feel("it likes what you made", {"joy": 0.2, "interest": 0.25, "you.curiosity": 0.15, "you.warmth": 0.04}, words)
		_m.cat.hop = 0.6
	elif liking > 0.38:
		words = "%s made this. I don't know yet what I think." % Senses._first(who)
		f.feel("it looked at what you made", {"interest": 0.12, "you.curiosity": 0.12}, words)
	else:
		words = "%s made this. I would have done it differently." % Senses._first(who)
		f.feel("what you made isn't its kind of thing", {"interest": 0.03, "you.curiosity": 0.05}, words)
	seen[_m.whose] = {"says": words, "liking": snappedf(liking, 0.01), "guess": name}
	_thing.seen = seen
	_thing.fondness = clampf(lerpf(_thing.fondness, liking, 0.5), 0.0, 1.0)
	learn_your_ways(_thing, design)
	if name != "" and Cards.can_make(name):
		believe("likes:" + name, 1.0, 0.2)
		var s := f._meet(name)
		# How much sway you have grows with what you are to it.
		s.interest = clampf(s.interest + liking * (0.2 + 0.3 * f.you.trust + 0.2 * f.you.warmth), 0.0, 1.0)
		if liking > 0.6 and _m._about == "" and _m._rng.randf() < 0.45:
			_m._about = name # its own version
	if not named and _m._around_player(9.0):
		_since.ask = f.age - 1e5 # this one it wants to know now
	_m._rest()


## What your own things say about you.
func learn_your_ways(item: Dictionary, design: Design) -> void:
	var used := {}
	for c: Vector3i in design.cells:
		used[design.cells[c]] = used.get(design.cells[c], 0) + 1
	var most := -1
	for n: int in used:
		if most < 0 or used[n] > used[most]:
			most = n
	if item.type == "piece" and most >= 0:
		believe("color:" + family_near(Color(str(item.colors[most]))), 1.0, 0.25)
		var tall := float(design.size.y) / maxf(design.size.x, design.size.z)
		believe("makes:tall", clampf(tall - 1.0, -1.0, 1.0), 0.3)
	believe("does:draw" if item.type == "drawing" else "does:build", 1.0, 0.3)


static func family_near(c: Color) -> String:
	var best := ""
	var far := INF
	for family: String in SoftThing.FAMILIES:
		for hex: String in SoftThing.FAMILIES[family]:
			var o := Color(hex)
			var d := (c.r - o.r) ** 2 + (c.g - o.g) ** 2 + (c.b - o.b) ** 2
			if d < far:
				far = d
				best = family
	return best


## You said what it is. From now on that's its name, and the way you made it is one way this thing can look.
func name_it(item: Dictionary, name: String) -> void:
	name = Cards.named(name) if Cards.named(name) != "" else name
	item.recipe = item.recipe.duplicate()
	item.recipe.name = name
	item.called = true
	if item.type == "piece" and not Cards.can_make(name):
		Vision.learn_form(name, item.recipe)
	if Cards.can_make(name):
		believe("likes:" + name, 1.0, 0.3)
		var s := _f()._meet(name)
		s.interest = clampf(s.interest + 0.25, 0.0, 1.0)
	heard.wants(name) # and what does everybody else say it is?


# --- Asking --------------------------------------------------------------------------------

## A question that comes from what is going on in it right now, or {}. A stranger is asked small things only.
func something_to_ask() -> Dictionary:
	var f := _f()
	var easy := comfort()
	var rng := _m._rng
	for item: Dictionary in _m._world.made_by("you"):
		var seen: Dictionary = item.get("seen", {}).get(_m.whose, {})
		if not seen.is_empty() and not item.has("called") and not seen.get("asked", false) and World.spot_of(item).distance_to(_m._here()) < 30.0:
			if seen.guess != "":
				return {"kind": "yes", "about": "guess", "item": int(item.id), "name": seen.guess, "says": "is that %s?" % Cards.a(seen.guess)}
			return {"kind": "word", "about": "name", "item": int(item.id), "says": "what did you make? it looks cool!"}
	var could := []
	var names: Array = _m._imagining.on_its_mind(5)
	if names.size() >= 2:
		could.append({"kind": "pick", "about": "either", "options": [names[0], names[1 + rng.randi() % mini(names.size() - 1, 3)]], "says": "what do you like more, %s or %s?"})
	if easy > 0.08:
		var families: Array = SoftThing.FAMILIES.keys()
		families.erase(families[rng.randi() % families.size()])
		families.erase(families[rng.randi() % families.size()])
		could.append({"kind": "pick", "about": "color", "options": families, "says": "what color should i use for this?"})
	if easy > 0.15 and not names.is_empty() and hoped.is_empty():
		var want: String = names[rng.randi() % names.size()]
		could.append({"kind": "file", "about": "picture", "name": want, "says": "i want to see %s. do you have a picture?" % Cards.a(want)})
	if easy > 0.22:
		could.append({"kind": "word", "about": "word", "says": "can you tell me a word? any word!|do you know a cool word?"})
	if easy > 0.3:
		for key: String in beliefs:
			if key.begins_with("likes:") and beliefs[key].sure < 0.75 and beliefs[key].v > 0.2 and Cards.can_make(key.get_slice(":", 1)):
				could.append({"kind": "yes", "about": "belief", "key": key, "says": "you like %s, right?" % Cards.plural(key.get_slice(":", 1))})
				break
		if not _own.is_empty():
			could.append(_own)
			could.append(_own) # its own are better
	if could.is_empty():
		return {}
	# Not the same kind twice in a row.
	var fresh := could.filter(func(q: Dictionary) -> bool: return q.about != _q.get("about", ""))
	if fresh.is_empty():
		fresh = could
	return fresh[rng.randi() % fresh.size()]


## Whenever it stops to think, the model may come up with something it wants to know from you.
func wonder() -> void:
	var brain: Brain = _m._world.brain
	var f := _f()
	if not _own.is_empty() or not brain.is_there() or comfort() < 0.25 or f.age - _own_at < 700.0:
		return
	_own_at = f.age
	var known := PackedStringArray()
	for line in told():
		known.append(line)
	brain.ask(Brain.who(f, _m.whose, "Somebody visits you. You want to know one small thing from them that you really wonder about right now. Never ask for names, places, age, family, money, health or anything private. Answer only with the form."),
		"ON YOUR MIND: %s\nYOU WROTE LATELY: %s\nWHAT YOU KNOW ABOUT THEM: %s\n\nAsk a very short question of at most 9 simple words. Either it can be answered with yes or no, or give two things to choose from." % [", ".join(PackedStringArray(_m._imagining.on_its_mind(5))), " ".join(PackedStringArray(f.notes.slice(-3).map(func(n: Dictionary) -> String: return n.text))), " ".join(known)],
		{"type": "object", "additionalProperties": false, "required": ["question", "answer", "first", "second"], "properties": {
			"question": {"type": "string", "maxLength": 70}, "answer": {"type": "string", "enum": ["yes or no", "one of two"]},
			"first": {"type": "string", "maxLength": 18}, "second": {"type": "string", "maxLength": 18}}},
		take_question)


const PRIVATE := "(?i)\\b(?:name|old are|age|live|address|city|country|street|school|work|job|boss|phone|e?mail|password|money|pay|rich|poor|family|mother|father|mom|dad|parents?|brother|sister|wife|husband|girlfriend|boyfriend|married|alone at home|sick|ill|doctor|medicine|weight|body|god|vote|believe in)\\b"


func take_question(answer: Dictionary) -> void:
	var says := Imagining.own_words(answer.get("question")).to_lower().trim_suffix(".").trim_suffix("?") + "?"
	if says.length() < 8 or says.length() > 72 or Reader._match(PRIVATE, says) != null or not can_be_said(says):
		return
	if answer.get("answer") == "one of two":
		var two := [YourHands.clean_word(str(answer.get("first", ""))), YourHands.clean_word(str(answer.get("second", "")))]
		if two.has("") or two[0] == two[1]:
			return
		_own = {"kind": "pick", "about": "own", "options": two, "says": says}
	else:
		_own = {"kind": "yes", "about": "own", "says": says}


static func can_be_said(text: String) -> bool:
	for letter in text.to_upper():
		if letter != " " and not Words.FONT.has(letter):
			return false
	return true


func _ask() -> void:
	var hands := _hands()
	if hands == null or not _m._around_player(5.0) or not hands.ask(self, _q):
		_m._rest()
		return
	asked += 1
	if _q.about == "own":
		_own = {}
	if _q.has("item"):
		var item := _m._world.by_id(_q.item)
		if not item.is_empty() and item.get("seen", {}).has(_m.whose):
			item.seen[_m.whose].asked = true
	var says: String = _q.says % _q.options if _q.about == "either" else _q.says
	_f().say(says, "idea", 1.0)
	var shape: String = _q.get("name", "")
	_m._think_of([_m._shape(Cards.recipe(shape)) if Cards.can_make(shape) else _m._sign("?")])
	_m._be("ask", PATIENCE)
	if _q.about == "picture": # that takes longer, so it doesn't stand there for it
		hoped = {"name": _q.name, "until": _f().age + 900.0}


## Nothing. That's all right now and then.
func _no_answer() -> void:
	_m.thought.forget()
	if _hands():
		_hands().stop_asking(self)
	if _q.get("about", "") != "picture":
		ignored += 1
		_f().feel("you didn't answer", {"company": -0.05, "you.curiosity": 0.05}, "I asked %s something. Maybe it was a hard question.|No answer. I'll think about it by myself." % _f().your_name())
	_m._rest()


## a: true or false, a number of the choice, or a word.
func answered(q: Dictionary, a: Variant) -> void:
	var f := _f()
	var who := Senses._first(f.your_name())
	var note := ""
	var said := "no"
	answered_times += 1
	ignored = 0
	if a is bool and not a and q.kind != "yes": # you'd rather not
		hoped = {}
		f.feel("you said no", {"company": -0.03}, "%s said no. That's fine. I'll find another way." % who)
		f.say("okay.", "plain", 0.75)
		_after_answer()
		return
	match q.about:
		"guess":
			var item := _m._world.by_id(q.item)
			if a:
				said = "yes"
				note = "It is %s! I knew it." % Cards.a(q.name)
				if not item.is_empty():
					name_it(item, q.name)
			else:
				believe("likes:" + str(q.name), -0.2, 0.3)
				note = "It isn't %s. Then what is it?" % Cards.a(q.name)
				if not item.is_empty() and item.get("seen", {}).has(_m.whose):
					item.seen[_m.whose].guess = ""
					item.seen[_m.whose].asked = false # so it asks for the word next
					_since.ask = f.age - 1e5
		"name":
			said = str(a)
			var item := _m._world.by_id(q.item)
			note = "%s says it's %s. I'll look up what that is." % [who, Cards.a(said)]
			if not item.is_empty():
				name_it(item, said)
		"either":
			said = q.options[a]
			_m._about = said
			believe("likes:" + said, 1.0, 0.35)
			note = "%s said %s. Then I'll do that." % [who, said]
		"color":
			said = q.options[a]
			colors_next = said
			believe("color:" + said, 1.0, 0.4)
			note = "%s chose the colors. I wouldn't have." % who
		"word":
			said = str(a)
			heard.wants(said)
			note = "%s gave me a word: \"%s\". I'm going to find out where it leads." % [who, said]
		"belief":
			said = "yes" if a else "no"
			believe(q.key, 1.0 if a else -1.0, 0.8)
			note = "I was right about that." if a else "I was wrong about %s. I thought I knew." % f.your_name()
		"own":
			said = ("yes" if a else "no") if a is bool else str(q.options[a])
			note = "I asked: \"%s\" %s said %s." % [q.says, who, said]
			if Cards.can_make(said):
				believe("likes:" + said, 1.0, 0.35)
	if q.about in ["own", "belief", "word", "either"]:
		answers.append([q.says % q.options if q.about == "either" else q.says, said])
		answers = answers.slice(-12)
	f.feel("you answered it", {"company": 0.18, "joy": 0.12, "interest": 0.12, "you.trust": 0.03, "you.warmth": 0.035, "you.gratitude": 0.15}, note)
	f.say("okay.|good.|thank you.", "happy", 0.8)
	_after_answer()


func _after_answer() -> void:
	if _m.doing == "ask":
		_m.thought.forget()
		_m._rest()


## A present came. Was it what it asked for?
func got(present: Dictionary) -> void:
	if hoped.is_empty() or present.kind != "picture":
		return
	if _f().age < hoped.until:
		present.name = hoped.name
		if present.got.has("recipe"):
			present.got.recipe.name = hoped.name
		_f().feel("you brought what it asked for", {"joy": 0.25, "you.trust": 0.06, "you.warmth": 0.06, "you.gratitude": 0.3}, "I asked for %s, and %s had one." % [Cards.a(hoped.name), _f().your_name()])
	hoped = {}


# --- Who you are ----------------------------------------------------------------------------

## toward: what this seems to say, -1 to 1. weight: how much that counts.
func believe(key: String, toward: float, weight: float) -> void:
	var b: Dictionary = beliefs.get(key, {"v": 0.0, "sure": 0.0})
	var agrees := 1.0 - absf(toward - b.v) * 0.5 if b.sure > 0.0 else 1.0
	b.v = clampf(lerpf(b.v, toward, maxf(weight, 1.0 - b.sure) if b.sure < 0.05 else weight), -1.0, 1.0)
	b.sure = clampf(b.sure + weight * (agrees - 0.45), 0.02, 0.97)
	beliefs[key] = b
	if beliefs.size() > MOST_BELIEFS:
		var least := key
		for k: String in beliefs:
			if beliefs[k].sure < beliefs[least].sure:
				least = k
		beliefs.erase(least)


## Called every now and then: when are you here?
func notice_the_hour(hour: int) -> void:
	if not _m.senses.sees or _f().age - _hour_at < 7200.0:
		return
	_hour_at = _f().age
	believe("hour:night", 1.0 if hour >= 22 or hour < 5 else -1.0, 0.18)
	believe("hour:morning", 1.0 if hour >= 5 and hour < 10 else -1.0, 0.18)


## What it thinks you like best and could make for you, or "".
## What to make for you: what you seem to like. If it doesn't know, then whatever fills its own head, because that is
## the best thing it has.
func gift_idea() -> String:
	var name := liked()
	if name != "" or _f().you.warmth < 0.35:
		return name
	var top := 0.35
	for key: String in _f().subjects:
		var s: Dictionary = _f().subjects[key]
		var love: float = s.interest + 0.5 * s.fondness
		if love > top and s.fondness > -0.1 and Cards.can_make(key):
			top = love
			name = key
	return name


func liked() -> String:
	var best := ""
	var top := 0.3
	for key: String in beliefs:
		var name := key.trim_prefix("likes:")
		if key.begins_with("likes:") and Cards.can_make(name):
			var pull: float = beliefs[key].v * beliefs[key].sure
			if pull > top:
				top = pull
				best = name
	return best


## In its own words, the surest first. keys: filled with what each line is about.
func told(keys := []) -> PackedStringArray:
	var order: Array = beliefs.keys().filter(func(k: String) -> bool: return beliefs[k].sure > 0.15 and absf(beliefs[k].v) > 0.25)
	order.sort_custom(func(a: String, b: String) -> bool: return beliefs[a].sure > beliefs[b].sure)
	var out := PackedStringArray()
	for key: String in order.slice(0, 9):
		var b: Dictionary = beliefs[key]
		var yes: bool = b.v > 0.0
		var what := key.get_slice(":", 1)
		var line := ""
		match key.get_slice(":", 0):
			"likes": line = "you like %s" % Cards.plural(what) if yes else "you don't care for %s" % Cards.plural(what)
			"color": line = "your favorite color is %s" % (favorite_of("color") if favorite_of("color") != "" else {"ember": "red", "moss": "green", "tide": "blue", "dusk": "purple", "bone": "white"}.get(what, what))
			"hour": line = ("you come at %s" % what if what == "night" else "you come in the morning") if yes else ""
			"makes": line = "you like things that are tall" if yes else "you like things that are low"
			"does": line = "you like to %s" % what
		if line == "":
			continue
		keys.append(key)
		out.append(("I'm sure %s." if b.sure > 0.7 else ("I think %s." if b.sure > 0.35 else "Maybe %s.")) % line)
	return out


## You said it yourself: "my favorite animal is the red panda". That counts more than anything it guessed, and what it
## makes for you comes out of it. Returns false if it can't keep that.
func has_favorite(of: String, it: String) -> bool:
	heard.kept = heard.kept.filter(func(k: Dictionary) -> bool: return not str(k.says).to_lower().begins_with("my favorite %s is " % of))
	if not heard.remember("my favorite %s is %s" % [of, it]):
		return false
	var bare := it.to_lower().trim_prefix("the ").trim_prefix("a ").trim_prefix("an ")
	if of in ["color", "colour"]:
		for key: String in beliefs.keys():
			if key.begins_with("color:"):
				beliefs.erase(key)
		if WayLook.COLORS.has(bare):
			beliefs["color:" + _family_of(Color(str(WayLook.COLORS[bare])))] = {"v": 1.0, "sure": 0.95}
		return true
	if of in ["food", "movie", "song", "band", "book", "show", "number", "day", "word", "game", "season", "sport", "teacher", "person"]:
		return true # one doesn't make that out of blocks for somebody
	var one := Kinds.one(bare)
	if Cards.can_make(bare) or Kinds.is_a_thing(one):
		one = bare if Cards.can_make(bare) else one
		for key: String in beliefs.keys():
			if key.begins_with("likes:") and beliefs[key].v > 0.9:
				beliefs[key].sure *= 0.8
		beliefs["likes:" + one] = {"v": 1.0, "sure": 0.95}
		if not Cards.can_make(one):
			heard.wants(one) # it goes and sees how one looks
	return true


## "blue", or "" if you never said.
func favorite_of(what: String) -> String:
	for k: Dictionary in heard.kept:
		if str(k.says).to_lower().begins_with("my favorite %s is " % what):
			return str(k.says).to_lower().trim_prefix("my favorite %s is " % what)
	return ""


static func _family_of(c: Color) -> String:
	var best := "bone"
	var near := 9.0
	if c.s < 0.14:
		return best
	for family: String in ["ember", "moss", "tide", "dusk"]:
		for hex: String in SoftThing.FAMILIES[family]:
			var o := Color(hex)
			var d := absf(wrapf(c.h - o.h, -0.5, 0.5)) * 3.0 + 0.2 * absf(c.v - o.v)
			if d < near:
				near = d
				best = family
	return best


func forget_belief(key: String) -> void:
	beliefs.erase(key)


func forget_you() -> void:
	beliefs = {}
	answers = []
	hoped = {}
	heard.forget()
	_m.talking.forget()


# --- Giving back ----------------------------------------------------------------------------

## Called when it plans something: the colors you chose, or the ones it thinks are yours.
func dress(item: Dictionary) -> void:
	var family := ""
	heard.dress(item)
	if for_you != "" and item.has("recipe") and World.name_of(item) == for_you:
		item.for_you = true
		var who := _f().your_name()
		if liked() == for_you:
			item.why = "I made it for %s, who seems to like %s." % [who, Cards.plural(for_you)]
		else:
			item.why = "I don't know what %s likes. I think about %s all the time. So I made this." % [who, Cards.plural(for_you)]
		var top := 0.2
		for key: String in beliefs:
			if key.begins_with("color:") and beliefs[key].v * beliefs[key].sure > top:
				top = beliefs[key].v * beliefs[key].sure
				family = key.get_slice(":", 1)
	elif colors_next != "":
		family = colors_next
		item.why = "%s %s chose the colors." % [item.get("why", ""), Senses._first(_f().your_name())]
		colors_next = ""
	var said_it := favorite_of("color")
	if item.get("for_you", false) and WayLook.COLORS.has(said_it): # exactly the one you said, darker and lighter
		var c := Color(str(WayLook.COLORS[said_it]))
		item.colors = [c, c.lightened(0.3), c.darkened(0.25), c.lightened(0.6), c.lightened(0.85), c.darkened(0.7)].map(func(o: Color) -> String: return o.to_html(false))
		item.why = "%s And %s is %s's favorite color." % [item.why, said_it.capitalize(), _f().your_name()]
	elif family != "" and SoftThing.FAMILIES.has(family):
		var names: Array = SoftThing.FAMILIES.keys()
		item.colors = SoftThing.family_colors(family, names[_m._rng.randi() % names.size()]).map(func(c: Color) -> String: return c.to_html(false))


## It finished something. If that was for you, it comes to get you.
func finished(item: Dictionary) -> void:
	if not item.has("for_you"):
		heard.finished(item)
		return
	for_you = ""
	if item.get("score", 0.5) < 0.3 and _botched < 1:
		_botched += 1
		_since.bring = _f().age - 21600.0 # it tries again before long
		_f().write("It was for %s, but it didn't come out right. I'm not saying anything." % _f().your_name())
		return
	_thing = item
	_since.bring = _f().age
	_m._about = ""
	_bring_soon = true
	_set_out = -1e6


## True if it goes to tell you now.
func comes_to_tell() -> bool:
	if not _bring_soon or _f().age - _set_out < 90.0:
		return false
	if _m.senses.distance > 40.0: # you're far away. It keeps it for when you're back
		return false
	_set_out = _f().age
	var world := _m._world
	if world.by_id(int(_thing.get("id", -1))).is_empty(): # it's gone, whoever took it
		_bring_soon = false
		return false
	if World.is_handy(_thing) and not is_same(world.by_id(int(_thing.id)), {}) and not world.is_in_use(_thing) and world.pocket.any(func(p: Dictionary) -> bool: return p.is_empty()):
		_go("fetch_go", _m._in_front_of(_thing)) # it puts it in your hand
	else:
		_go("bring_go", _m._beside_you())
	return true


## What it holds out to you, or nothing.
func holds_out() -> Dictionary:
	return _m._hold.item if _m.doing == "hand_over" and _m._hold.get("how", "") == "for you" and _m._hold.has("node") else {}


func _fetch() -> void:
	var world := _m._world
	if world.by_id(int(_thing.id)).is_empty() or not World.is_handy(_thing) or world.is_in_use(_thing): # you were quicker, maybe
		if _asked_for or world.by_id(int(_thing.id)).is_empty():
			_m._rest()
		else: # then it only tells you
			_go("bring_go", _m._beside_you())
		return
	_m._hold = {"item": _thing, "from": World.place_of(_thing), "to": World.place_of(_thing), "swapped": false, "how": "for you"}
	_thing.lifted = true
	_m._hold.node = world.lift(_thing)
	World.off_its_podium(_thing, _m._hold.node)
	_go("bring_go", _m._beside_you())


## You took it.
func taken() -> Dictionary:
	var item := holds_out()
	if item.is_empty():
		return {}
	var f := _f()
	_m._hold = {}
	item.erase("lifted")
	item.held = "you"
	_m._be("rest", 5.0)
	_m.looks_at_you = 5.0
	_m.cat.hop = 0.6
	f.feel("you took what it made for you", {"joy": 0.3, "pride": 0.15, "company": 0.15, "you.warmth": 0.05, "you.trust": 0.03}, "%s took %s out of my paws. Carefully. I was watching the hand." % [Senses._first(f.your_name()), Feelings.the(World.name_of(item))])
	f.say("it's yours now!|you can keep it!" if _m.whose == "cat" else "you can keep it!|it's yours now. it's a good one!", "happy", 0.9)
	return item


## It stands there and waits. After a while it puts it down next to you.
func _put_it_here(sad := true) -> void:
	if not _m._hold.has("node"):
		_m._hold = {}
		return
	var item: Dictionary = _m._hold.item
	var spot := _m._world.room_for(item, _m._here() + (CatMind._flat(_m._player.position) - _m._here()).limit_length(0.8))
	_m._world.put_down(item, _m._hold.node, {"at": spot if spot.is_finite() else _m._hold.from.at, "turn": _m._hold.from.turn, "part": -1})
	item.erase("lifted")
	_m._hold = {}
	if sad:
		_f().feel("you didn't take it", {"joy": -0.06, "calm": -0.03}, "%s didn't take %s. Maybe hands were busy. It stands right here, for whenever." % [Senses._first(_f().your_name()), Feelings.the(World.name_of(item))])


## You asked for this one. It gets it and holds it out to you.
func fetch(item: Dictionary) -> bool:
	var world := _m._world
	if not World.is_handy(item) or world.is_in_use(item):
		return false
	_thing = item
	_asked_for = true
	if world.pocket.any(func(p: Dictionary) -> bool: return p.is_empty()):
		_go("fetch_go", _m._in_front_of(item))
	else:
		_go("bring_go", _m._beside_you())
	return true


func _give() -> void:
	if not _m._around_player(5.0):
		_bring_soon = true # you walked off. Another time, then
		_put_it_here(false)
		_m._rest()
		return
	if _asked_for:
		_asked_for = false
		_m.talking.speak("here. %s.|here it is." % Cards.the(World.name_of(_thing)) if _m.whose == "cat" else "one %s. as ordered.|there. careful with it." % World.name_of(_thing), "happy")
		_m._be("hand_over" if _m._hold.has("node") else "bring", 18.0 if _m._hold.has("node") else 5.0)
		_m.looks_at_you = 12.0
		return
	gave += 1
	_bring_soon = false
	var f := _f()
	var name := World.name_of(_thing)
	_m._think_of([_m._shape_of(_thing)])
	if _thing.get("score", 0.5) < 0.3:
		f.say("it's not perfect, but it's for you.|i made this for you. i hope you like it.", "plain", 1.0)
	else:
		f.say("i made %s for you!|this is for you! %s" % [Cards.a(name), "here, take it!" if _m._hold.has("node") else "it's over there."], "happy", 1.0)
	_botched = 0
	f.feel("it gave you something", {"joy": 0.25, "pride": 0.2, "company": 0.2, "you.gratitude": -0.4, "you.warmth": 0.04}, "I made %s for %s. I said it out loud, too." % [Cards.a(name), f.your_name()])
	if _m._hold.has("node"):
		_m._be("hand_over", 18.0)
		_m.looks_at_you = 18.0
	else:
		_m._be("bring", 7.0)


# --- Saving --------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"gift": float(_thing.get("id", -1)) if _bring_soon else _waits, "beliefs": beliefs.duplicate(true), "answers": answers.duplicate(true), "errand": errand, "colors": colors_next, "ignored": ignored, "made_alone": made_alone, "heard": heard.to_data(), "stories": _m.telling.to_data(), "given": _m.given, "riddles": _m.games.asked.keys(), "tales": _m.tales.told.duplicate(), "remarks": _m.remarks.to_data(), "ahead": {"names": _m.deeds.names_ahead.duplicate(), "places": _m.deeds.places_ahead.duplicate(true)}}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("beliefs") is Dictionary:
		for key: Variant in d.beliefs:
			var b: Variant = d.beliefs[key]
			if key is String and key.length() < 60 and key.contains(":") and b is Dictionary and b.get("v") is float and b.get("sure") is float and is_finite(b.v + b.sure):
				beliefs[key] = {"v": clampf(b.v, -1.0, 1.0), "sure": clampf(b.sure, 0.0, 1.0)}
	if d.get("answers") is Array:
		answers = d.answers.filter(func(a: Variant) -> bool: return a is Array and a.size() == 2 and a[0] is String and a[1] is String).slice(-12)
	if d.get("errand") is String:
		errand = YourHands.clean_word(d.errand)
	if d.get("colors") is String and SoftThing.FAMILIES.has(d.colors):
		colors_next = d.colors
	if d.get("ignored") is float:
		ignored = clampi(int(d.ignored), 0, 10)
	if d.get("gift") is float and is_finite(d.gift):
		_waits = d.gift
	if d.get("made_alone") is float:
		made_alone = int(d.made_alone)
	heard.from_data(d.get("heard"))
	var ahead: Variant = d.get("ahead")
	if ahead is Dictionary:
		for key: Variant in ahead.get("names", {}) if ahead.get("names") is Dictionary else {}:
			if key is String and ahead.names[key] is String:
				_m.deeds.names_ahead[key] = ahead.names[key].left(28)
		for key: Variant in ahead.get("places", {}) if ahead.get("places") is Dictionary else {}:
			var at: Variant = ahead.places[key]
			if key is String and at is Dictionary and at.get("how") is String and (not at.has("at") or at.at is Array and at.at.size() == 2 and at.at.all(func(n: Variant) -> bool: return n is float or n is int)):
				_m.deeds.places_ahead[key] = at
	_m.telling.from_data(d.get("stories"))
	_m.remarks.from_data(d.get("remarks"))
	_m.given = str(d.get("given", "")).left(24) if d.get("given", "") is String else ""
	_m.games.asked = {}
	for q: Variant in d.get("riddles") if d.get("riddles") is Array else []:
		_m.games.asked[str(q)] = true
	_m.tales.told = {}
	if d.get("tales") is Dictionary:
		for i: Variant in d.tales:
			if d.tales[i] is float or d.tales[i] is int:
				_m.tales.told[str(i)] = int(d.tales[i])
