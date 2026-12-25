class_name Ways
extends Node
## The gateways: every way something from out there can become part of this world. Nothing here says
## what will come in. An animal that can't stop thinking about something looks at these, picks one it
## hasn't tried on it yet, finds what it needs, puts it on a thing, and watches whether it works. What worked and what didn't is remembered.
##
## Everything goes through the same three steps:
##   possible()  could this be tried with this subject?
##   fetch()     find what it takes: from what was read, or by asking out there
##   put()       make it part of a thing

const DAYS_TO_FORGET := 5.0      # after this it might try again what didn't work

## what: in the animal's words. trick: the same, as one shows it to the other. far: it has to look for it first. makes: it becomes a new thing,
## otherwise it goes on one that's there.
const LIST := {
	"behave": {"what": "make %s do what it really does", "trick": "make a thing do what the real one does", "takes": "what a page said it does"},
	"borrow": {"what": "make %s do what something else does", "trick": "give one thing the habits of another", "takes": "what a page said about another thing"},
	"wire": {"what": "tie %s to something real that is happening right now", "trick": "tie a thing to something far away, so it feels it", "takes": "a number or a kind of event from out there", "far": true},
	"guest": {"what": "leave a door open for %s, so a small one comes by whenever there is one somewhere", "trick": "call small visitors from far away", "takes": "somebody out there seeing one", "far": true},
	"voice": {"what": "find out what %s sounds like and give it that voice", "trick": "give a thing its real voice", "takes": "a free recording", "far": true},
	"tune": {"what": "find a tune called something like %s and teach it", "trick": "teach a thing a tune", "takes": "notes somebody wrote down", "far": true},
	"hear": {"what": "find out what %s would be as notes", "trick": "turn numbers and colors into notes", "takes": "numbers, colors or a movement from a page"},
	"bond": {"what": "find out who %s belongs with, and bring them together", "trick": "let two things find each other", "takes": "what a page said about the two of them"},
	"become": {"what": "let %s start over and become what it is, one step after the other", "trick": "let a thing grow up", "takes": "what a page said it was before"},
	"shape": {"what": "build %s with its real shape", "trick": "build a thing with its real shape", "takes": "a 3D model somebody shares", "far": true, "makes": true},
	"swell": {"what": "build %s out of a picture of it", "trick": "make a picture round", "takes": "a picture it stands clear on", "makes": true},
	"land": {"what": "build the ground where %s is", "trick": "build the ground of a faraway place", "takes": "how high the ground is there", "far": true, "makes": true},
	"window": {"what": "make a window that looks at the sky over %s", "trick": "look at the sky of a faraway place", "takes": "a place on the map", "makes": true},
	"law": {"what": "make things move around %s like they move there", "trick": "make it feel like another place, around a thing", "takes": "how it is there: the pull, the wind, the air"},
	"stuff": {"what": "make %s out of what it's really made of", "trick": "give a thing its real weight and feel", "takes": "what a page said it's made of"},
	"luck": {"what": "find out how rare one like %s is, and let it try to be one of those", "trick": "give a thing real odds, and try again and again", "takes": "how rare something is, from a page"},
	"air": {"what": "put in the air over %s what is in the air there", "trick": "make something fall or fly over a thing", "takes": "what a page said moves in the air"},
	"count": {"what": "build the numbers of %s, each as tall as it is", "trick": "build numbers as towers", "takes": "a list of numbers on a page", "makes": true},
	"pace": {"what": "walk how long %s really is", "trick": "walk how long something really is", "takes": "how long a page said it is"},
	"flip": {"what": "draw %s so that it moves", "trick": "draw a thing so that it moves", "takes": "watching it move on a page", "makes": true},
	"moves": {"what": "teach %s to move the way I saw it", "trick": "teach a thing a movement from a page", "takes": "watching it move on a page"},
	"paint": {"what": "paint one of my places in the colors of %s", "trick": "paint a place in the colors of a picture", "takes": "a picture I liked"},
	"present": {"what": "make something of %s, which you gave me", "trick": "make something out of a present", "takes": "a file from you"},
	"see": {"what": "build what %s sounds like", "trick": "build a sound, so one can walk around it", "takes": "a thing that has a voice or a tune", "makes": true},
	"grid": {"what": "let %s live by its rules on a board", "trick": "make little squares that live by rules", "takes": "the rules of a cell game", "makes": true},
}

## What an event out there could do to a thing here. Nobody says it has to be these.
const LIKELY := {"quake": ["shake", "scatter"], "wind": ["sway", "turn", "sing"], "rain": ["sing", "bounce"], "heat": ["warm", "glow"], "waves": ["float", "sway"], "tide": ["float", "pulse"], "sunstorm": ["glow", "warm"],
	"station": ["glow", "look"], "edit": ["pulse", "bounce"], "seen": ["bounce", "sing", "call"], "news": ["scatter", "sing", "call"], "moon": ["glow", "float"], "sun": ["turn", "fold"], "hour": ["sing", "turn"], "joy": ["bounce", "glow"], "busy": ["shake", "turn"], "you": ["pull", "shake"], "calm": ["float", "sway"], "company": ["glow", "pulse"], "energy": ["turn", "pulse"], "interest": ["glow", "turn"], "clouds": ["fold", "float"], "mail": ["sing", "bounce"], "page": ["pulse", "bounce", "turn", "glow", "sing"]}

var record := {}               # way -> {"tried", "worked"}
var heard := []                # ways the other one showed it, that it hasn't tried itself yet
var done := {}                 # "way|about" -> [worked, when (unix)]
var why_not := ""              # in the animal's words

var _world: World
static var _shapes := {}       # small letters -> address, see data/shapes.txt


func setup(world: World) -> void:
	_world = world


# --- What could be done ---------------------------------------------------------------------

func possible(about: String) -> Array[String]:
	var out: Array[String] = []
	for way: String in LIST:
		if could(way, about) and not was_done(way, about):
			out.append(way)
	return out


func was_done(way: String, about: String) -> bool:
	var before: Array = done.get(way + "|" + about, [])
	if before.is_empty() or way in ["wire", "borrow"]: # there is always another one of those
		return not before.is_empty() and before[1] > Time.get_unix_time_from_system() - 1800.0
	return before[0] or before[1] > Time.get_unix_time_from_system() - DAYS_TO_FORGET * 86400.0


func could(way: String, about: String) -> bool:
	var s := Cards.scraps_of(about)
	if LIST[way].has("far") and not _world.web.on:
		return false
	match way:
		"behave": return s.has("life") or s.has("needs")
		"borrow": return Cards.scraps.size() > 1 and not _others_life(about).is_empty()
		"voice": return Cards.can_make(about)
		"guest": return Cards.can_make(about) and (s.has("news") or is_alive(about))
		"tune": return about.length() > 2
		"bond": return s.has("bond") and Cards.can_make(about)
		"become": return s.has("stages") and Cards.can_make(about)
		"hear": return s.has("chart") or s.has("paints") or s.has("moves")
		"shape": return s.has("file") or shape_named(about) != "" or Cards.can_make(about)
		"see": return not _heard_from(about).is_empty()
		"swell": return s.has("solid")
		"land", "window": return s.has("at")
		"law": return s.has("law")
		"stuff": return s.has("stuff") and Cards.can_make(about)
		"luck": return s.has("luck") and Cards.can_make(about)
		"air": return s.has("air")
		"count": return s.has("chart")
		"pace": return s.has("long")
		"grid": return s.has("cells")
		"flip": return s.has("flip")
		"moves": return s.has("moves")
		"paint": return s.has("paints")
		"present": return false # only when you bring one
	return Cards.can_make(about)


## How curious it is about trying one: what it never tried, what worked before, and what fits.
func pull(way: String) -> float:
	var r: Dictionary = record.get(way, {"tried": 0, "worked": 0})
	var fits: float = {"behave": 1.8, "land": 1.5, "window": 1.6, "law": 1.6, "stuff": 1.7, "luck": 1.8, "air": 1.7, "count": 1.5, "grid": 1.6, "shape": 1.6, "swell": 1.0, "pace": 1.1, "voice": 1.0, "tune": 0.45, "hear": 1.2, "see": 1.5, "bond": 1.9, "become": 1.9, "borrow": 0.5, "wire": 0.8, "guest": 1.1, "flip": 1.4, "moves": 1.7, "paint": 0.9, "present": 2.0}[way]
	if way == "wire" and _world and _world.live.threads.fresh != "": # it holds the end of a thread in its paw
		fits = 6.0
	return fits * (2.2 if heard.has(way) else 1.0) * (1.0 + 1.2 / (1.0 + r.tried)) * (0.4 + (r.worked + 1.0) / (r.tried + 1.6))


## The same in words, for the small model.
func told(ways: Array[String], about: String) -> String:
	var w := PackedStringArray()
	for i in ways.size():
		var r: Dictionary = record.get(ways[i], {"tried": 0, "worked": 0})
		w.append("%d. %s (from %s; %s)" % [i, LIST[ways[i]].what % Feelings.a(about), LIST[ways[i]].takes, "never tried" if r.tried == 0 else "tried %d times, worked %d times" % [r.tried, r.worked]])
	return "\n".join(w)


## Someone showed it that this can be done.
func heard_of(way: String) -> void:
	if not heard.has(way):
		heard.append(way)


func judged(way: String, about: String, worked: bool) -> void:
	var r: Dictionary = record.get(way, {"tried": 0, "worked": 0})
	r.tried += 1
	r.worked += int(worked)
	record[way] = r
	heard.erase(way)
	done[way + "|" + about] = [worked, Time.get_unix_time_from_system()]
	if done.size() > 1500:
		done.erase(done.keys()[0])


# --- Finding what it takes --------------------------------------------------------------------

## back gets what it takes, or an empty dictionary, and then why_not says what went wrong.
func fetch(way: String, about: String, rng: RandomNumberGenerator, back: Callable) -> void:
	why_not = "I couldn't find anything."
	var s := Cards.scraps_of(about)
	var title: String = Cards.of(about).get("title", about)
	match way:
		"behave":
			back.call({"life": s.get("life", []), "needs": s.get("needs", {})})
		"borrow":
			var other := _others_life(about)
			var from: String = other.keys()[rng.randi() % other.size()]
			back.call({"life": [other[from][rng.randi() % other[from].size()]], "from": from})
		"wire":
			_find_wire(about, title, rng, back)
		"guest":
			var of: String = "seen@" + title.replace("@", "") if is_alive(about) else "news@" + s.get("news", "")
			_world.live.want(of)
			back.call({"life": [{"when": "event", "of": of, "do": "call"}]})
		"voice":
			_find_voice(title, 0, back)
		"tune":
			_world.services.ask("tunes", title, func(found: Dictionary) -> void:
				if found.is_empty():
					why_not = "Nobody has made a tune about %s. Or I didn't find it." % Feelings.a(about)
					back.call({})
					return
				var pick: Array = found.tunes[rng.randi() % mini(found.tunes.size(), 5)]
				_world.services.ask("tune", pick[0], func(t: Dictionary) -> void:
					var notes := Tune.from_abc(t.get("abc", ""), t.get("key", ""))
					back.call({} if notes.is_empty() else {"tune": notes, "tune_name": pick[1], "life": [{"when": "touch", "do": "sing"}]})))
		"shape":
			var address: String = s.get("file", shape_named(about))
			if address != "":
				_bring_shape(address, about, "", back)
			else:
				_find_shape(title, about, 0, back)
		"see":
			var from := _heard_from(about)
			var colors := _colors_for(about)
			var out := {}
			if from.has("voice"):
				var sound := _world.sounds.kept(from.voice)
				out = {"voice": from.voice, "credit": from.get("credit", ""), "recipe": SoundShape.of_recording(sound.data, about, colors) if sound else {}}
			elif from.has("tune"):
				out = {"tune": from.tune.duplicate(true), "tune_name": from.get("tune_name", ""), "recipe": SoundShape.of_tune(from.tune, about, colors)}
			if out.get("recipe", {}).is_empty():
				why_not = "It was too quiet to build."
				out = {}
			else:
				out.life = [{"when": "touch", "do": "sing"}]
			back.call(out)
		"swell":
			back.call({"recipe": s.solid.duplicate(true)})
		"land":
			var tile := ShapeReader.land_tile(s.at[0], s.at[1], 11)
			_world.services.ask_file(tile[0], func(bytes: PackedByteArray) -> void:
				_aside(func() -> Dictionary: return _as_recipe(ShapeReader.land_of(ShapeReader.heights_from(ShapeReader.picture_from(bytes), tile[1], 150), about)), back))
		"bond":
			var all: Array = s.bond.duplicate()
			all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _at_hand(a) > _at_hand(b))
			back.call({"bond": all[0].duplicate()})
		"become":
			back.call({"stages": s.stages.duplicate(true)})
		"hear":
			var from := "numbers" if s.has("chart") else ("movement" if s.has("moves") else "colors")
			var notes := Tune.from_values(s.chart.rows.map(func(r: Array) -> float: return r[1])) if s.has("chart") else (Tune.from_moves(s.moves) if s.has("moves") else Tune.from_paints(s.paints))
			if notes.is_empty():
				why_not = "It's all the same note."
			back.call({} if notes.is_empty() else {"tune": notes, "tune_name": "the %s of %s" % [from, title.left(40)], "life": [{"when": "touch", "do": "sing"}]})
		"window":
			var sky := {"at": s.at.duplicate(), "of": title.left(48)}
			back.call({"sky": sky, "recipe": FarSky.recipe(sky, about)})
		"law":
			back.call({"law": s.law.duplicate()})
		"stuff":
			back.call({"stuff": s.stuff.duplicate()})
		"luck":
			back.call({"luck": s.luck.duplicate()})
		"count":
			back.call({"chart": s.chart.duplicate(true), "recipe": Chart.recipe(about, s.chart, Cards.of(about).get("colors", SoftThing.family_colors("ember", "tide").map(func(c: Color) -> String: return c.to_html(false))))})
		"air":
			back.call({"air": s.air.duplicate()})
		"pace":
			back.call({"long": s.long})
		"flip":
			back.call({"recipe": Flipbook.recipe(s.flip, about), "flip": s.flip.duplicate(true)})
		"paint":
			back.call({"paints": s.paints.duplicate()})
		"moves":
			back.call({"moves": s.moves.duplicate(true)})
		"grid":
			back.call({"cells": s.cells.duplicate(true), "recipe": Automaton.board(about, s.cells)})
		_:
			back.call({})


func _colors_for(about: String) -> Array:
	return Cards.of(about).get("colors", SoftThing.family_colors("bone", "tide").map(func(c: Color) -> String: return c.to_html(false)))


## A thing about this that can be heard: with a voice, or with a tune.
func _heard_from(about: String) -> Dictionary:
	for i in _world.items:
		if i.type == "piece" and (i.has("voice") or i.has("tune")) and (World.name_of(i) == about or i.get("becomes", {}).get("whole", {}).get("name", "") == about):
			return i
	return {}


func _bring_shape(address: String, about: String, by: String, back: Callable) -> void:
	_world.services.ask_file(address, func(bytes: PackedByteArray) -> void:
		if bytes.is_empty():
			why_not = "The shape was gone when I got there."
			back.call({})
			return
		var colors := _colors_for(about)
		_aside(func() -> Dictionary:
			var got := _as_recipe(ShapeReader.from_model(bytes, about, colors))
			if by != "" and not got.is_empty():
				got.shape_by = by
			return got, back))


## Somebody may have measured or built one and shared it with everyone.
func _find_shape(title: String, about: String, step: int, back: Callable) -> void:
	if step == 0:
		ModelHunt.bring(_world, title, "", func(solid: Dictionary, pick: Dictionary) -> void:
			if solid.is_empty():
				_find_shape_elsewhere(title, about, 1, back)
			else:
				back.call({"recipe": solid, "shape_by": pick.credit}))
		return
	_find_shape_elsewhere(title, about, step, back)


func _find_shape_elsewhere(title: String, about: String, step: int, back: Callable) -> void:
	_world.services.ask(["model", "model_too"][step], title, func(found: Dictionary) -> void:
		var pick := best_named(title, found.get("models", []))
		if not pick.is_empty():
			_bring_shape(pick.address, about, pick.credit, back)
		elif step == 0:
			_find_shape_elsewhere(title, about, 1, back)
		else:
			why_not = "Nobody has shared the shape of one."
			back.call({}))


## The one that is called what it's looking for, with the least besides. "Snail shell" is not a snail, but better than nothing; "snail" in the
## small print doesn't count.
static func best_named(title: String, all: Array) -> Dictionary:
	var words := _plain_words(title)
	var best := {}
	var least := 5
	for m: Dictionary in all:
		var its := _plain_words(m.name)
		if not words.is_empty() and words.all(func(w: String) -> bool: return its.has(w)) and its.size() - words.size() < least:
			least = its.size() - words.size()
			best = m
	return best


static func _plain_words(text: String) -> Array:
	var out := []
	for w in RegEx.create_from_string("[^a-z]+").sub(text.to_lower(), " ", true).split(" ", false):
		if w.length() > 1:
			out.append(w.trim_suffix("s") if w.length() > 3 else w)
	return out


## The other one is here already, or could be made, or nobody here has ever seen one.
func _at_hand(b: Dictionary) -> int:
	return 2 if _world.items.any(func(i: Dictionary) -> bool: return i.type == "piece" and Bonds.is_one(i, b["with"])) else int(Cards.can_make(b["with"]))


func _as_recipe(r: Dictionary) -> Dictionary:
	if r.is_empty() and ShapeReader.why_not != "":
		why_not = ShapeReader.why_not
	return {} if r.is_empty() else {"recipe": r}


## Slow things happen on another thread, except in checks.
func _aside(work: Callable, back: Callable) -> void:
	if Services.pretend:
		back.call(work.call())
		return
	WorkerThreadPool.add_task(func() -> void:
		var out: Variant = work.call()
		(func() -> void:
			if back.is_valid():
				back.call(out)).call_deferred())


## The life of all the others, for borrowing.
func _others_life(about: String) -> Dictionary:
	var out := {}
	for name: String in Cards.scraps:
		if name != about and Cards.scraps[name].has("life"):
			out[name] = Cards.scraps[name].life
	return out


## Something real for it to hang on. If it's alive, others of its kind out there. If it's a place,
## the weather there. Otherwise anything at all.
func _find_wire(about: String, title: String, rng: RandomNumberGenerator, back: Callable) -> void:
	var s := Cards.scraps_of(about)
	var keys: Array[String] = []
	var threads := _world.live.threads
	if threads.fresh != "" and threads.all.has(threads.fresh): # it found that one itself
		keys.append("page@" + threads.fresh)
		_hang_on(keys[0], rng, back)
		threads.fresh = ""
		return
	if is_alive(about):
		keys.append_array(["seen@" + title.replace("@", ""), "seen@" + title.replace("@", "")])
	if s.has("at"):
		var where := "%s,%.2f,%.2f" % [title.replace(",", "").replace("@", ""), s.at[0], s.at[1]]
		for b: String in ["wind", "heat", "rain", "waves", "clouds", "station"]:
			keys.append(b + "@" + where)
	if s.has("news"):
		keys.append_array(["news@" + s.news, "news@" + s.news])
	if keys.is_empty() or rng.randf() < 0.35:
		keys = []
		keys.append_array(["quake", "sunstorm", "edit", "hour"])
		keys.append_array(["wind", "rain", "station", "heat"])
		for id: String in threads.about(about).slice(0, 6):
			keys.append("page@" + id)
		for n: String in _world.live.all_near() + _world.live.from_mailbox():
			keys.append(n)
	_hang_on(keys[rng.randi() % keys.size()], rng, back)


static func is_alive(about: String) -> bool:
	return Cards.of(about).get("plan", "") in Reader.OUT_THERE and not Pastime.known.has(about.to_lower()) # "gardening" is about plants, but nobody meets one


func _hang_on(of: String, rng: RandomNumberGenerator, back: Callable) -> void:
	var deeds: Array = LIKELY.get(LiveNumbers.base(of), ["pulse"])
	var deed: String = deeds[rng.randi() % deeds.size()] if rng.randf() < 0.7 else ["turn", "sway", "bounce", "float", "shake", "pulse", "glow", "fold", "sing"][rng.randi() % 9]
	var rule := {"when": "event" if LiveNumbers.EVENTS.has(LiveNumbers.base(of)) or (of.begins_with("page@") and rng.randf() < 0.6) else "live", "of": of, "do": deed}
	_world.live.want(of)
	back.call({"life": [rule]})


func _find_voice(title: String, step: int, back: Callable) -> void:
	var need: String = ["sound", "recording"][step]
	_world.services.ask(need, title, func(found: Dictionary) -> void:
		if found.is_empty():
			if step == 0:
				_find_voice(title, 1, back)
			else:
				why_not = "Nobody has recorded one. Maybe it's silent."
				back.call({})
			return
		var pick: Dictionary = found.sounds[0]
		for s: Dictionary in found.sounds: # one that says its name, if there is one
			if s.name.containsn(title):
				pick = s
				break
		_world.services.ask_file(pick.address, func(bytes: PackedByteArray) -> void:
			_aside(func() -> Dictionary:
				var sound := Sounds.from_recording(bytes)
				return {"sound": sound, "credit": pick.credit} if sound else {}, func(got: Dictionary) -> void:
				if got.is_empty():
					why_not = "There was a recording, but I couldn't hear anything in it."
				else:
					got.life = [{"when": "touch", "do": "sing"}]
				back.call(got))))


# --- Making it part of a thing ----------------------------------------------------------------

## Something that stands in one of its places, one it likes and that hasn't been painted yet.
func place_to_paint(mind: CatMind) -> Dictionary:
	var best := {}
	var top := 0.0
	for p in mind._order.my_parts():
		var there := _things_of(p)
		if there.is_empty() or (there.size() < 2 and not p.has("floor")): # a sign alone is no room
			continue
		var pull := (there.size() + 1.0) * mind._rng.randf_range(0.3, 1.0) * (0.25 if p.has("paints") else 1.0)
		if pull > top:
			top = pull
			best = there[0]
	return best


func _things_of(p: Dictionary) -> Array[Dictionary]:
	return _world.items_in(Order.area(p).grow(1.0)).filter(func(i: Dictionary) -> bool: return i.type == "furniture" and i.has("color") and int(i.get("part", -1)) == int(p.id))


## The whole place wears the colors now: floor, walls, furniture. The things it made stay as they are.
func _paint(item: Dictionary, paints: Array) -> String:
	var p: Dictionary = _world.order.part(int(item.get("part", -1)))
	if p.is_empty():
		return "it looks the same"
	p.paints = paints.duplicate()
	var two := Flooring.from_paints(paints)
	for i in _things_of(p):
		i.color = two[1][hash(i.kind) % 6]
		_world.tiles.refresh(i)
	if p.has("floor"):
		p.floor.colors = two[0]
		_world.floors.lay_all(p.floor, Order.door(p))
	return "\"%s\" has its colors now" % p.name


## Changes the thing. Returns what it expects to happen now, in words.
func put(way: String, item: Dictionary, got: Dictionary) -> String:
	var name := World.name_of(item)
	var expect := ""
	if got.has("life"):
		var rules: Array = item.get("life", []).duplicate(true)
		for r: Dictionary in got.life:
			rules = rules.filter(func(o: Dictionary) -> bool: return o["do"] != r["do"])
			if rules.size() >= Life.MOST_RULES:
				rules.pop_front()
			rules.append(r.duplicate())
		if not rules.is_empty():
			item.life = rules
			expect = Life.describe(rules[-1], "it", _world.live)
	if not got.get("needs", {}).is_empty():
		item.needs = got.needs.duplicate()
		item.needs.last = Pastime.now()
		expect = "it needs me to %s it every %s" % [item.needs.care, Life.span_words(item.needs.every)] if expect == "" else expect
	if got.has("sound"):
		item.voice = _world.sounds.keep(got.sound)
		item.credit = got.get("credit", "")
		expect = "it makes its own sound"
	if got.has("voice"): # one that is here already
		item.voice = got.voice
		item.credit = got.get("credit", "")
		expect = "it sounds like it looks"
	if got.has("shape_by"):
		item.shape_by = got.shape_by
	if got.has("tune"):
		item.tune = got.tune
		item.tune_name = got.get("tune_name", "")
		expect = "it knows \"%s\"" % got.get("tune_name", "a tune")
	if got.has("law"):
		item.law = got.law.duplicate()
		expect = "around it, " + LawField.told(got.law)
	if got.has("stuff"):
		item.stuff = got.stuff.duplicate()
		expect = Stuff.told(got.stuff)
		_world.life.drop_small(item)
	if got.has("luck") and item.has("recipe"):
		item.luck = got.luck.duplicate()
		expect = Luck.told(got.luck)
	if got.has("chart"):
		item.chart = got.chart.duplicate(true)
		expect = Chart.told(got.chart)
	if got.has("air"):
		item.air = got.air.duplicate()
		expect = Air.told(got.air)
	if got.has("flip"):
		item.flip = got.flip.duplicate(true)
		item.colors = got.flip.colors.map(func(c: String) -> String: return SoftThing.harmonize(Color(c)).to_html(false))
		expect = "it moves"
	if got.has("stages"):
		var b: Dictionary = got.stages.duplicate(true)
		b.whole = item.recipe.duplicate(true)
		b.colors = Design.colors_of(item.recipe).map(func(c: Color) -> String: return c.to_html(false))
		b.whole.colors = b.colors
		var there := item.has("id") and not _world.by_id(int(item.id)).is_empty()
		b.at = 0 if there else b.stages.find(b.own) # one that isn't even built yet starts over later
		b.next = Pastime.now() + Becoming.span(b)
		item.becomes = b
		if there:
			_world.life.show_stage(item)
		expect = "it's %s now, and then it has to wait" % Cards.a(World.name_of(item))
	if got.has("bond"):
		item.bond = got.bond.duplicate()
		expect = Bond.told(got.bond)
	if got.has("sky"):
		item.sky = got.sky.duplicate(true)
		expect = FarSky.told(got.sky, Time.get_unix_time_from_system())
	if got.has("paints"):
		expect = _paint(item, got.paints)
	if got.has("moves"):
		item.moves = got.moves.duplicate(true)
		expect = Moves.told(got.moves)
	if got.has("cells"):
		item.cells = got.cells.duplicate(true)
		expect = "it lives by its rules"
	_world.life.changed(item)
	return expect


# --- Shapes somebody shares --------------------------------------------------------------------

## NASA lets everyone use its models. The list of them came with the game, the shapes stay out there.
static func _know_shapes() -> void:
	if _shapes.is_empty():
		for line in FileAccess.get_file_as_string("res://data/shapes.txt").split("\n", false):
			if line.contains("|"):
				_shapes[line.get_slice("|", 0)] = Services.FILES[0] + line.get_slice("|", 1).uri_encode().replace("%2F", "/")


## [name, address] of all that have one of those words.
static func shapes_like(name: String, most := 12) -> Array:
	_know_shapes()
	var asked := _plain_words(name)
	var out := []
	for key: String in _shapes:
		if out.size() < most and _plain_words(key).any(func(w: String) -> bool: return asked.has(w) and w.length() > 2):
			out.append([key, _shapes[key]])
	return out


static func shape_named(name: String) -> String:
	_know_shapes()
	name = name.to_lower()
	if name.length() < 3:
		return ""
	if _shapes.has(name):
		return _shapes[name]
	for key: String in _shapes:
		if (" " + key + " ").contains(" " + name + " ") or (key.length() > 4 and (" " + name + " ").contains(" " + key + " ")):
			return _shapes[key]
	return ""


# --- Saving --------------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"record": record.duplicate(true), "heard": heard.duplicate(), "done": done.duplicate(true)}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("record") is Dictionary:
		for way: String in d.record:
			var r: Variant = d.record[way]
			if LIST.has(way) and r is Dictionary and r.get("tried") is float and r.get("worked") is float:
				record[way] = {"tried": int(r.tried), "worked": int(r.worked)}
	if d.get("heard") is Array:
		heard = d.heard.filter(func(w: Variant) -> bool: return w is String and LIST.has(w))
	if d.get("done") is Dictionary:
		for key: String in d.done:
			var v: Variant = d.done[key]
			if v is Array and v.size() == 2 and v[0] is bool and v[1] is float:
				done[key] = v
