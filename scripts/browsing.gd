class_name Browsing
extends RefCounted
## The cat at the LOOK side of the computer: it wonders about something, types it in, reads what
## comes up, likes it or not, and follows it to the next thing. Everything it finds becomes
## an understanding card, so afterwards it can build it, draw it, or be it.

const IT_DOES := {
	"swim": "it swims.", "glide": "it glides.", "fly": "it flies.", "flutter": "it flutters.", "hover": "it stays up in one place.", "crawl": "it crawls.", "scuttle": "it runs sideways.",
	"slither": "it goes in curves.", "hop": "it jumps.", "run": "it's fast.", "walk": "it walks around.", "stomp": "it's heavy.", "climb": "it climbs.", "dig": "it digs.",
	"stalk": "it sneaks.", "rest": "it lies still for a long time.", "hide": "it hides.", "grow": "it gets bigger.", "sway": "it moves in the wind.", "spin": "it turns around and around.",
	"tumble": "it rolls.", "burn": "it's hot.", "erupt": "it holds it in, and then it doesn't.", "float": "it floats.", "shine": "it shines.", "ring": "it rings.", "tick": "it goes left, right, left, right.",
	"pour": "something comes out.", "sing": "it makes music.", "drive": "it has somewhere to be.", "chug": "it goes on and on.", "flow": "it never stops moving.", "launch": "three, two, one.",
	"stand": "it stays where it is.", "shake": "it shakes.", "open": "it opens.", "wave": "you can put it on, or wave it.",
}

var pages := 0                 # how many it has read this time
var best := ""                 # what it liked most
var best_liking := 0.0
var path: Array = []           # everything it came across, in order
var online := false

var _mind: CatMind
var _f: Feelings
var _rng: RandomNumberGenerator
var _screen: ComputerScreen
var _state := "offers"
var _timer := 0.0
var _offers: Array = []        # [title, how it got there]
var _at := 0
var _choice := 0
var _asked := ""
var _how := ""
var _typed := 0
var _answer: Variant = null    # null while waiting
var _picture: Variant = null
var _question := 0         # an answer that comes after it gave up waiting is not for the next question
var _card := {}
var _view := {}
var _liking := 0.0
var _most := 4
var _drawing := -1


func _init(mind: CatMind, start := "") -> void:
	_mind = mind
	_f = mind.feelings
	_rng = mind._rng
	_screen = mind._world.computer.screen
	var hour := Days.hour()
	# Late at night one thing leads to another for much too long.
	_most = _rng.randi_range(2, 5) + (_rng.randi_range(1, 4) if hour > 22.0 or hour < 4.0 else 0)
	if start != "":
		_ask(start, "it had to know")
		return
	_offers = first_ideas(_f, _rng, mind._world.trail.map(func(t: Dictionary) -> String: return t.name))
	_show_offers()


func _exit() -> void:
	if _drawing >= 0:
		WorkerThreadPool.wait_for_task_completion(_drawing)
		_drawing = -1


# --- What to look at ----------------------------------------------------------------------

## Three things it could look up: what it likes most right now, something near that, and anything.
static func first_ideas(f: Feelings, rng: RandomNumberGenerator, lately: Array) -> Array:
	var top := ""
	var pull := -INF
	for name: String in f.subjects:
		var s: Dictionary = f.subjects[name]
		var p: float = (s.interest + 0.3 * s.fondness) * rng.randf_range(0.5, 1.5) * (0.2 if lately.slice(-12).has(name) else 1.0)
		if Cards.can_make(name) and p > pull:
			pull = p
			top = name
	var near := next_from(top, rng, lately + [top])
	return [[top, "it was on its mind"], [near, Feelings.the(top)], ["?", "by chance"]]


## Something the library says goes with this.
static func next_from(name: String, rng: RandomNumberGenerator, lately: Array) -> String:
	var leads: Array = Cards.leads_of(name).filter(func(n: String) -> bool: return not lately.has(n) and Cards.can_make(n))
	if not leads.is_empty() and rng.randf() < 0.75:
		return leads[mini(rng.randi() % leads.size(), rng.randi() % leads.size())] # the first ones count most
	var tags := Cards.tags_of(name)
	for attempt in 8:
		var other := Cards.any_of(tags[rng.randi() % tags.size()], rng) if not tags.is_empty() else Cards.any(rng)
		if other != name and not lately.has(other):
			return other
	return Cards.any(rng)


func _next_offers() -> void:
	var name: String = _card.name
	var seen := path + [name]
	_offers = [[next_from(name, _rng, seen), Feelings.the(name)]]
	var second := next_from(name, _rng, seen + [_offers[0][0]])
	_offers.append([second, Feelings.the(name)])
	_offers.append(["?", "by chance"])
	_show_offers()
	if _mind._world.switchboard.is_there(): # ask what else is like this; it arrives while it's choosing
		_mind._world.switchboard.ask("like", _card.title, func(found: Dictionary) -> void: _more_offers(found, seen))


func _more_offers(found: Dictionary, seen: Array) -> void:
	if _state != "offers" or _view.get("picked", false):
		return
	var fine := []
	for p: Array in found.get("pages", []):
		var known := Cards.named(p[0])
		if known != "" and not seen.has(known):
			fine.append(known)
		elif known == "" and Gate.lets_in(p[0], p[1], "") and Reader.plan_for(p[0], p[1])[0] != "":
			fine.append(p[0])
	if not fine.is_empty() and _at != 1:
		_offers[1] = [fine[_rng.randi() % fine.size()], Feelings.the(_card.name)]
		_view.titles = _offers.map(func(o: Array) -> String: return o[0])
		_screen.bring_up(_view)


func _show_offers() -> void:
	_state = "offers"
	_at = 0
	var bored := maxf(-_f.now.interest, 0.0)
	var chance: float = 0.1 + 0.2 * bored + 0.06 * _f.who.open
	var r := _rng.randf()
	_choice = 2 if r < chance else (0 if r < chance + (1.0 - chance) * 0.56 else 1)
	_view = {"kind": "offers", "titles": _offers.map(func(o: Array) -> String: return o[0]), "at": 0, "picked": false}
	_screen.bring_up(_view)
	_timer = _rng.randf_range(0.7, 1.3)


func _ask(title: String, how: String) -> void:
	_how = how
	_asked = title
	_question += 1
	_answer = null
	_picture = null
	_state = "typing"
	_typed = 0
	_timer = 0.4
	_screen.leave()


# --- Living through it --------------------------------------------------------------------

## Returns true when it's had enough.
func tick(delta: float) -> bool:
	_timer -= delta
	match _state:
		"offers":
			if _timer <= 0.0:
				_look_over_offers()
		"dice":
			if _timer <= 0.0:
				_ask(_anything(), "by chance")
		"typing":
			if _timer <= 0.0:
				_type()
		"wait":
			if _timer <= 0.0 and _answer != null:
				_open()
			elif _timer < -14.0:
				_answer = {}
		"quiet":
			if _timer <= 0.0:
				_from_memory()
		"read":
			if _timer <= 0.0:
				_read_on()
		"after":
			if _timer <= 0.0:
				if _enough():
					_state = "over"
				else:
					_next_offers()
	return _state == "over"


func _look_over_offers() -> void:
	if _view.picked:
		var row: Array = _offers[_choice]
		if row[0] == "?":
			_state = "dice"
			_timer = 0.3
		else:
			_ask(row[0], row[1])
		return
	# The paw goes over them, maybe there and back, and stops at the one it wants.
	if _at == _choice and _rng.randf() < 0.6:
		_view.picked = true
		_mind.cat.tap()
		_timer = 1.0
	else:
		_at = (_at + 1) % _offers.size() if _at != _choice or _rng.randf() < 0.5 else _choice
		_view.at = _at
		_timer = _rng.randf_range(0.5, 1.3)
	_view.at = _at
	_screen.view.at = _at
	_screen.view.picked = _view.picked


func _anything() -> String:
	for attempt in 6:
		var name := Cards.any(_rng)
		if not path.has(name):
			return name
	return Cards.any(_rng)


func _type() -> void:
	if _typed < mini(_asked.length(), 22):
		_screen.type(_asked[_typed].to_upper())
		_typed += 1
		_mind.cat.tap()
		_timer = _rng.randf_range(0.1, 0.24) if _rng.randf() < 0.9 else _rng.randf_range(0.4, 0.9)
		return
	_screen.leave()
	_screen.bring_up({"kind": "wait", "title": _asked})
	_state = "wait"
	_timer = 1.1
	var known := Cards.of(_asked)
	var title: String = known.get("title", _asked)
	var question := _question
	_mind._world.switchboard.ask("article", title, func(found: Dictionary) -> void: _answered(found, question))


func _answered(found: Dictionary, question: int) -> void:
	if question != _question or _state != "wait":
		return
	if found.get("picture", "") == "":
		_answer = found
		return
	_mind._world.switchboard.ask_picture(found.picture, func(picture: Variant) -> void:
		if question == _question and _state == "wait":
			_picture = picture
			_answer = found)


## The page is here. What is it?
func _open() -> void:
	var found: Dictionary = _answer
	var known := Cards.of(_asked)
	if found.is_empty():
		_no_answer()
		return
	online = true
	var clean := Gate.plain(found.text)
	if known.is_empty():
		var p := Reader.plan_for(found.title, found.description)
		if p[0] == "" or not Gate.lets_in(found.title, found.description, clean):
			_no_answer()
			return
		_card = Reader.card(found.title, p[0], p[1], found.description, found.text)
	elif known.has("colors"):
		_card = Reader.card(found.title, known.plan, known.tags, found.description, found.text)
		_card.name = known.name
		_card.grammar = known.grammar
		_card.title = known.title
		if _card.fact == "":
			_card.fact = known.fact
	else:
		_card = known # one of the first things it ever knew; it has its own ideas about those
	if known.has("leads"):
		_card.leads = known.leads
	else:
		_card.leads = _known_words(clean, _card.name)
	if known.is_empty() or known.has("colors"):
		if _picture is Image:
			_card.colors = Reader.colors_of_picture(_picture)
		if Cards.is_sound(_card):
			Cards.learn(_card)
	var lines := []
	for line in Reader.sentences(clean):
		if line.length() > 18 and lines.size() < 4 and Gate.kind_words(line):
			lines.append(line if line.length() <= 118 else line.left(line.left(114).rfind(" ")).trim_suffix(",") + "...")
	_mind._world.puzzle.pick_up(clean)
	_show_page(found.description, lines, "WIKIPEDIA, CC BY-SA")


func _known_words(clean: String, not_this: String) -> Array:
	var out := []
	var words := clean.replace(",", "").replace(".", "").split(" ", false)
	for i in words.size():
		for n: int in [3, 2, 1]:
			if i + n > words.size():
				continue
			var phrase := " ".join(words.slice(i, i + n))
			var hit := Cards.named(phrase)
			if hit == "":
				hit = Cards.named(phrase.left(phrase.length() - words[i + n - 1].length()) + Reader._one(words[i + n - 1]))
			if hit != "" and hit != not_this and not out.has(hit) and hit.length() > 2:
				out.append(hit)
				break
		if out.size() >= 8:
			break
	return out


func _no_answer() -> void:
	_answer = null
	var board := _mind._world.switchboard
	if board.trouble != "" and _mind.senses.ready_for("no line", 900.0):
		_state = "quiet"
		_timer = 3.0
		_screen.bring_up({"kind": "quiet", "why": board.trouble})
		_f.feel("the tower didn't answer", {"calm": -0.08, "interest": -0.04}, "The tower is quiet today. I'll think about things I already know.|Nobody answers in there. I still have my own head.")
		return
	_from_memory()


## No internet: then what it already has in its head.
func _from_memory() -> void:
	_card = Cards.of(_asked)
	if _card.is_empty():
		_card = Cards.of(Cards.any(_rng))
	var lines := []
	if _card.fact != "":
		lines.append(_card.fact.replace("/", " ") if not _card.has("colors") else _card.fact)
	var does := PackedStringArray()
	for what: String in _card.doing:
		does.append(IT_DOES.get(what, ""))
	if not does.is_empty():
		lines.append(" ".join(does))
	var others: Array = _card.leads.filter(func(n: String) -> bool: return not _card.name.contains(n))
	if not others.is_empty():
		var some: Array = others.slice(0, 2).map(func(n: String) -> String: return Feelings.the(n))
		lines.append("it goes with %s." % " and ".join(PackedStringArray(some)))
	_mind._world.puzzle.pick_up(" ".join(PackedStringArray(lines)) + " " + _card.name)
	_show_page("a bit like %s" % Feelings.a(_card.plan) if _card.plan != _card.name else "one of the first things I knew", lines, "FROM ITS OWN HEAD" if _card.fact == "" or not _card.has("colors") else "WIKIPEDIA, CC BY-SA, FROM MEMORY")


func _show_page(about: String, lines: Array, from: String) -> void:
	pages += 1
	path.append(_card.name)
	var words: Array = _card.leads.filter(func(n: String) -> bool: return n.length() > 2)
	_liking = _first_look()
	_view = {"kind": "page", "title": _card.title.get_slice(" (", 0), "about": Gate.plain(about), "lines": lines, "line": 0, "words": words, "picture": _picture, "from": from, "liking": _liking, "since": _screen.now() + 1.2}
	if not _picture is Image and _mind.with_pictures:
		_draw_it()
	_screen.bring_up(_view)
	_state = "read"
	_timer = 1.4 + _seconds_for(0)


## With no photograph, it sees it the way it would build it.
func _draw_it() -> void:
	_exit()
	var name: String = _card.name
	var view := _view
	var screen := _screen
	_drawing = WorkerThreadPool.add_task(func() -> void:
		var recipe := Cards.recipe(name)
		var picture := Sketch.picture_of(Design.from_recipe(recipe), Design.colors_of(recipe), 140, 140)
		screen.add_picture.call_deferred(view.title, picture))


func _seconds_for(line: int) -> float:
	return 1.6 + _view.lines[line].length() / 19.0 if line < _view.lines.size() else 1.0


## How it takes to a thing before it has read a word: from what it likes, and luck.
func _first_look() -> float:
	var near := 0.0
	var count := 0.0
	for tag: String in _card.tags:
		for name: String in _f.subjects:
			if Cards.tags_of(name).has(tag):
				near += _f.subjects[name].fondness
				count += 1.0
	var s: Dictionary = _f.subjects.get(_card.name, {})
	var warm := 0.0
	if _card.has("colors"):
		for hex: String in _card.colors.slice(0, 3):
			var c := Color(hex)
			warm += cos((c.h - 0.08) * TAU) * c.s / 3.0
	return clampf(0.34 + 0.4 * (near / count if count > 0.0 else 0.0) + 0.25 * s.get("interest", 0.35) + 0.2 * _f.taste.warm * warm + (0.06 if s.is_empty() else 0.0) + _rng.randfn(0.0, 0.17), 0.02, 1.0)


func _read_on() -> void:
	var line: int = _view.line
	if line < _view.lines.size():
		_liking = clampf(_liking + _rng.randfn(0.015, 0.09), 0.0, 1.0)
		_screen.view.liking = _liking
	if _liking < 0.16 and line < _view.lines.size() - 1 and pages > 0:
		_f.feel("%s was boring to read about" % Feelings.the(_card.name), {"interest": -0.06})
		_after()
		return
	line += 1
	_view.line = line
	_screen.view.line = line
	_screen.view.since = _screen.now()
	if line >= _view.lines.size():
		_screen.view.line = maxi(_view.lines.size() - 1, 0)
		_screen.view.since = -99.0
		_after()
		return
	_timer = _seconds_for(line)


## Done with this page: what was it to me?
func _after() -> void:
	_state = "after"
	_timer = _rng.randf_range(1.0, 2.6)
	var name: String = _card.name
	var s := _f._meet(name, clampf(_liking * 0.7, 0.05, 1.0))
	s.interest = clampf(maxf(s.interest, 0.0) * 0.5 + _liking * 0.75, 0.0, 1.0)
	if _how != "by chance" and _how != "it had to know" and _how != "it was on its mind":
		s["from"] = _how.trim_prefix("the ")
	_mind._world.remember_page(name, _how, _liking)
	if _liking > best_liking:
		best_liking = _liking
		best = name
	var fact: String = _card.fact.replace("/", " ")
	if _liking > 0.66:
		_mind.cat.hop = 0.8
		_mind._world.computer.wonder = 1.0
		_f.feel("it found out about %s" % Feelings.the(name), {"interest": 0.3 * _liking, "joy": 0.14}, ("I found %s. %s" % [Feelings.a(name), fact]) if fact != "" else "I found %s. I didn't know there was such a thing.|There is such a thing as %s." % [Feelings.a(name), Feelings.a(name)])
		_f.say("oh!|there is such a thing?|look at that.", "idea", 0.3 + 0.55 * _liking)
		_timer += 1.5
	elif _liking > 0.4:
		_f.feel("it read about %s" % Feelings.the(name), {"interest": 0.08})
	if _rng.randf() < 0.18 and _liking > 0.45 and not _card.leads.is_empty():
		_f.ask("What does %s have to do with %s?" % [Feelings.a(name), Feelings.a(_card.leads[0])], "page:" + name)


func _enough() -> bool:
	if pages >= _most or _f.now.energy < -0.7:
		return true
	# The more it wants to go and make this one, the sooner it leaves.
	return _rng.randf() < (0.62 if _liking > 0.72 else 0.12) + 0.05 * pages - 0.1 * _f.now.interest


func leave() -> void:
	_exit()
	_state = "over"
	_screen.leave()
