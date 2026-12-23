class_name Practice
extends RefCounted
## How an animal takes up a pastime it read about (see pastime.gd): it gives it a place, begins something, does one
## bit of work after another, comes back when the waiting is over, and looks at what became of it. It gets better,
## or bored. Nothing here knows what the pastime is.

const AT_ONCE := 3            # things under way in one pastime
const LONG_ENOUGH := 6        # finished ones it keeps in one place before the oldest has to go

var record := {}              # name -> {"love", "runs", "good", "last"}, what it knows and how it feels about it
var finished := 0
var helped := 0               # by you

var _looked := {}             # words it has looked up for this
var _m: CatMind
var _item := {}
var _card := {}
var _act := ""


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


# --- Hearing of one ---------------------------------------------------------------------------

## Is there something to take up on this page?
func read(page: Page, said: String, liking: float) -> void:
	var title := Surfing.short_title(page.title)
	var card := Pastime.from_text(title, page.about, said)
	if card.is_empty():
		return
	# What the page links to is often what one does it with.
	for t: Dictionary in page.things:
		var w := Pastime.one_of(str(t.words).to_lower())
		if t.kind == "link" and card.things.size() < 16 and not w.contains(" ") and said.contains(" " + w) and Pastime.is_a_thing(w) and not card.things.has(w):
			card.things.append(w)
	if not Pastime.known.has(card.name):
		Pastime.learn(card)
		_ask_about(card, said)
	take_up(card.name, liking, "I read about %s. You %s. I think I can do that.|There is a thing called %s. First you %s. I have everything it takes: paws." % [card.name, Pastime.in_short(card), card.name, Pastime.in_short(card)])


func take_up(name: String, liking: float, note: String) -> void:
	if record.has(name):
		record[name].love = clampf(record[name].love + 0.1 * liking, 0.0, 1.0)
		return
	record[name] = {"love": clampf(0.25 + 0.55 * liking, 0.0, 1.0), "runs": 0, "good": 0.0, "last": -1e5}
	_f().feel("it read about something one can do", {"interest": 0.25, "joy": 0.08}, note)


## The small model understands a page better than a list of words does. If it's there, it gets a say.
func _ask_about(card: Dictionary, said: String) -> void:
	var brain: Brain = _m._world.brain
	if not brain.is_there():
		return
	var name: String = card.name
	brain.ask(Brain.who(_f(), _m.whose, "You found something people do and want to do it yourself, in your own world of cubes. Answer only with the form."),
		"PAGE: %s\n%s\n\nHow does one do this? Put the work in order. minutes is how long a step takes by itself, 0 if you do it by hand." % [card.from, said.left(1800)],
		{"type": "object", "additionalProperties": false, "required": ["is_something_to_do", "steps"], "properties": {"is_something_to_do": {"type": "boolean"},
			"steps": {"type": "array", "minItems": 2, "maxItems": 6, "items": {"type": "object", "additionalProperties": false, "required": ["act", "minutes"], "properties": {
				"act": {"type": "string", "enum": Pastime.ACTS.keys()}, "minutes": {"type": "integer", "minimum": 0, "maximum": 20160}}}}}},
		func(answer: Dictionary) -> void:
			if answer.is_empty() or _m._world.items.any(func(i: Dictionary) -> bool: return i.has("making") and i.making.card == name):
				return # no answer, or it has begun already
			if answer.get("is_something_to_do") == false:
				Pastime.known.erase(name)
				record.erase(name)
				return
			var better := card.duplicate(true)
			better.steps = []
			for s: Variant in answer.get("steps", []):
				if s is Dictionary and Pastime.ACTS.has(s.get("act")) and s.get("minutes") is float:
					var old: Array = card.steps.filter(func(o: Dictionary) -> bool: return o.act == s.act)
					var step: Dictionary = old[0].duplicate() if not old.is_empty() else {"act": s.act, "with": "", "wait": 0.0, "because": ""}
					step.wait = Pastime.here(s.minutes * 60.0) if s.minutes > 0.0 and Pastime.ACTS[s.act].has("wait") else step.wait
					better.steps.append(step)
			better.way = Pastime.way_of(better.steps.map(func(s: Dictionary) -> String: return s.act))
			Pastime.learn(better))


## Something it would like to try this with, but can't picture yet. Each is looked up once.
func to_look_up() -> String:
	var could: Array[String] = []
	for name: String in record:
		if Pastime.known.has(name) and record[name].love > 0.3:
			for w: String in Pastime.known[name].things:
				if not Cards.can_make(Cards.named(w)) and not _looked.has(w):
					could.append(w)
	if could.is_empty():
		return ""
	var word := could[_m._rng.randi() % could.size()]
	_looked[word] = true
	return word


# --- Wanting to -------------------------------------------------------------------------------

func under_way(name := "") -> Array[Dictionary]:
	return _m.mine().filter(func(i: Dictionary) -> bool: return i.has("making") and (name == "" or i.making.card == name))


## Something that waits for a paw, the longest first.
func due() -> Dictionary:
	var best := {}
	for item in under_way():
		if Pastime.known.has(item.making.card) and Pastime.is_due(item) and not item.has("lifted") and (best.is_empty() or item.making.until < best.making.until):
			best = item
	return best


func wish(w: Dictionary) -> void:
	w.pastime = 0.0
	var f := _f()
	if not due().is_empty():
		w.pastime = 7.0 * (0.8 + 0.3 * f.who.tidy + 0.2 * f.now.interest) * clampf(1.1 + f.now.energy * 0.6, 0.3, 1.2)
	elif _to_begin() != "":
		var new: bool = record[_to_begin()].runs == 0 # it has only read about it, and wants to know
		w.pastime = (10.0 if new else 4.0) * record[_to_begin()].love * (1.0 + 0.6 * f.now.interest) * (1.0 - 0.7 * f.habits.get("pastime", 0.0)) * clampf(1.0 + f.now.energy * 0.7, 0.15, 1.2)
		w.pastime *= 1.0 + clampf((f.age - f._last_did.get("pastime", 0.0)) / Feelings.LONG_AGO, 0.0, 2.0)


## The dearest one that has room for another go.
func _to_begin() -> String:
	if _m._world.strain.is_full or under_way().size() >= AT_ONCE * 2:
		return ""
	var best := ""
	var top := 0.2
	for name: String in record:
		if not Pastime.known.has(name) or under_way(name).size() >= AT_ONCE:
			continue
		# After one go it wants to see how that turns out first.
		var pull: float = record[name].love * clampf((_f().age - record[name].last) / 600.0, 0.1, 1.0)
		if record[name].runs == 0 and under_way(name).is_empty(): # what it only knows from reading pulls more
			pull *= 1.4
		if pull > top:
			top = pull
			best = name
	return best


# --- Doing it ---------------------------------------------------------------------------------

func start() -> bool:
	_item = due()
	if _item.is_empty():
		_item = _too_early()
	if _item.is_empty():
		var name := _to_begin()
		if name == "" or not _begin(name):
			return false
	_card = Pastime.known.get(_item.making.card, {})
	if _card.is_empty():
		return false
	_m._old = _item
	_m.doing = "past_go"
	_m._go(_m._in_front_of(_item))
	return true


## Some can't wait. They look at the seeds to see if they grow yet.
func _too_early() -> Dictionary:
	var f := _f()
	if _m._rng.randf() > 0.25 * clampf(0.3 + 0.6 * f.who.playful - 0.7 * f.who.patient, 0.0, 1.0):
		return {}
	for item in under_way():
		if not item.making.has("peeked") and Pastime.known.has(item.making.card):
			return item
	return {}


func _begin(name: String) -> bool:
	var card: Dictionary = Pastime.known[name]
	var what := _what_to_make(card)
	if what == "": # with nothing on its mind there is nothing to do it with
		return false
	var last := Cards.recipe(what, _m._rng)
	var design := World.design_of(last)
	if design.problem != "":
		return false
	var item := _m._new_job("piece")
	var colors := Design.colors_of(last)
	if colors.is_empty():
		var names := SoftThing.FAMILIES.keys()
		colors = SoftThing.family_colors(names[_m._rng.randi() % names.size()], names[_m._rng.randi() % names.size()])
	var final: Array = colors.map(func(c: Color) -> String: return c.to_html(false))
	# It takes the room it will need in the end.
	item.recipe = last
	item.colors = final
	item.podium = 0.15 # a bed for what grows, a bench for the rest
	World.size_of(item)
	var place := _place_for(name, item)
	if place.is_empty():
		return false
	item.at = [place.at.x, place.at.y]
	item.turn = place.turn
	item.part = place.part
	item.why = "I read about %s. This is my own try, with %s." % [name, Feelings.a(what)]
	item.fondness = 0.5
	item.making = {"card": name, "step": 0, "since": _now(), "until": _now(), "good": 0.0, "burnt": 0.0, "last": last, "colors": final}
	item.recipe = Pastime.form(last, card.way, 0)
	item.colors = Pastime.colors_for(final, 0)
	item.placed = World.design_of(item.recipe).order.size()
	_m._world.reserve(item)
	_m._world.keep(item, _m._world.spawn(item))
	_m._update_name(_m._order.part(int(item.part)))
	record[name].last = _f().age
	_item = item
	_f().ask("%s, but with %s. Does that work?" % [Senses._first(name), Feelings.a(what)], "past:" + name, 0)
	return true


## What the page says comes out of it. Or whatever it can't stop thinking about: a bakery for moons.
func _what_to_make(card: Dictionary) -> String:
	var f := _f()
	if Cards.can_make(f.obsession) and _m._rng.randf() < 0.35:
		return f.obsession
	var fitting := []
	for w: String in card.things:
		if Cards.can_make(Cards.named(w)):
			fitting.append(Cards.named(w))
	if not fitting.is_empty() and _m._rng.randf() < 0.85:
		return fitting[_m._rng.randi() % fitting.size()]
	if Cards.can_make(card.makes) and _m._rng.randf() < 0.75:
		return card.makes
	var names: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.can_make(n))
	names.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest > f.subjects[b].interest)
	return names[_m._rng.randi() % mini(names.size(), 4)] if not names.is_empty() else ""


## Every pastime gets a place of its own.
func _place_for(name: String, item: Dictionary) -> Dictionary:
	var order := _m._order
	var mine := order.my_parts().filter(func(p: Dictionary) -> bool: return p.get("pastime", "") == name)
	for p: Dictionary in mine:
		var spot := order.best_spot(item, p, _m._not_on(), _m._rng)
		if not spot.is_empty():
			return spot
	if mine.size() >= 2:
		_clear_one(name)
		return {}
	var p := order.start_place(name, _m._rng)
	if p.is_empty():
		return {}
	_f().feel("it made a place for %s" % name, {"joy": 0.15, "interest": 0.12, "calm": 0.05}, "This place is for %s now. I measured it with my tail." % name if _m.whose == "cat" else "This spot is for %s. I sat on it, so it's mine." % name)
	return order.best_spot(item, p, _m._not_on(), _m._rng)


## The oldest finished one makes room: eaten, given away, let go. However that pastime ends.
func _clear_one(name: String) -> void:
	for item in _m.mine():
		if item.get("pastime", "") == name and not item.has("held") and not item.has("lifted") and item.fondness < 0.9:
			var thing := World.name_of(item)
			var how: String = {"share": "I ate %s. It was cubes, but it was good.", "send": "I let %s go. It knew the way."}.get(Pastime.known[name].fate if Pastime.known.has(name) else "", "I put %s away, so there is room for the next one.") % Feelings.the(thing)
			_m._world.keep_in_mind(item)
			_m._world.forget(item)
			_f().feel("it made room for more %s" % name, {"calm": 0.05, "joy": 0.05}, how)
			return


# --- One bit of work ---------------------------------------------------------------------------

func arrive() -> void:
	if not _is_there():
		_m._rest()
		return
	var m: Dictionary = _item.making
	if _now() < m.until: # it couldn't wait
		m.peeked = true
		m.good -= 0.12
		_f().feel("it looked too early", {"interest": 0.05, "calm": -0.04}, "I looked if %s is ready. It isn't. I think I woke it." % Feelings.the(World.name_of(_item)))
		_act = "watch"
		_m._be("past", 4.0)
		return
	_act = _card.steps[int(m.step)].act if m.step < _card.steps.size() else "pick"
	_m._be("past", _m._rng.randf_range(5.0, 9.0))


## Moves the paws, and the thing with them.
func tick(delta: float) -> void:
	var cat := _m.cat
	var t := _m._timer
	match Pastime.ACTS[_act].hands if _act != "" else "look":
		"tap":
			if fposmod(t, 0.55) < delta:
				cat.tap()
		"stir":
			cat.paw = 1.0
			cat.pose = Vector4(0, sin(t * 4.0) * 0.12, 0, 0)
		"lean": cat.pose = Vector4(0.12 + 0.1 * sin(t * 2.0), 0, 0, 0)
		"sit": cat.pose = Vector4(0, 0, 0, 0.16)
	if not _m.with_pictures or _item.is_empty() or _item.get("needs") != null:
		return
	var node := _m._world.tiles.node_of(_item) as VoxelPiece
	if node == null:
		return
	var up := 0.0
	var turn := Vector3.ZERO
	var size := Vector3.ONE
	var glow := Color(0, 0, 0, 0)
	match _act:
		"dig": up = -0.12 * absf(sin(t * 5.7))
		"mix": turn.y = t * 2.2
		"shape": size = Vector3(1.0 + 0.09 * sin(t * 5.0), 1.0 - 0.12 * sin(t * 5.0), 1.0 + 0.09 * sin(t * 5.0))
		"join", "cut": turn.z = 0.05 * sin(t * 11.4)
		"pour", "feed": size.y = 1.0 + 0.05 * sin(t * 6.0); glow = Color(0.35, 0.7, 1.1, 0.25)
		"heat": glow = Color(1.8, 0.75, 0.3, 0.35 + 0.15 * sin(t * 3.0))
		"paint", "clean": glow = Color(1.3, 1.3, 1.3, 0.18 + 0.18 * sin(t * 5.0))
		"send": up = 0.25 * (1.0 - cos(t))
	node.move_like(Vector3(0, up, 0), Basis.from_euler(turn).scaled(size), glow)


func done() -> void:
	var cat := _m.cat
	cat.pose = Vector4.ZERO
	cat.paw = 0.0
	if not _is_there():
		_m._rest()
		return
	var node := _m._world.tiles.node_of(_item) as VoxelPiece
	if node and _m.with_pictures:
		node.still()
	if _now() < _item.making.until: # it had only looked
		_m._rest()
		return
	if _step_on(_f().practice.get("pastime:" + _item.making.card, 0.0)):
		# More to do by hand right away.
		_act = _card.steps[int(_item.making.step)].act
		_m._be("past", _m._rng.randf_range(5.0, 9.0))
	else:
		_m._rest()


## You did it. That counts as well as if it had done it itself, or better.
func you_did(item: Dictionary) -> void:
	if not Pastime.is_due(item) or not Pastime.known.has(item.making.card):
		return
	_item = item
	_card = Pastime.known[item.making.card]
	helped += 1
	var act: Dictionary = Pastime.ACTS[_card.steps[int(item.making.step)].act if item.making.step < _card.steps.size() else "pick"]
	var thing := Feelings.the(World.name_of(item))
	_f().feel("you helped with its %s" % item.making.card, {"company": 0.2, "joy": 0.1, "you.trust": 0.04, "you.warmth": 0.05, "you.gratitude": 0.3},
			"%s %s %s. I was just about to. It was done right." % [Senses._first(_f().your_name()), act.did, thing] if _m.senses.ready_for("you helped", 300.0) else "")
	_step_on(0.9)


## One step further. True if the next one can follow right away.
func _step_on(skill: float) -> bool:
	var f := _f()
	var m: Dictionary = _item.making
	var over: bool = m.step >= _card.steps.size() # it ended with waiting, and that is done now
	var step: Dictionary = _card.steps[mini(int(m.step), _card.steps.size() - 1)]
	var late: float = _now() - m.until
	var before: Dictionary = _card.steps[int(m.step) - 1] if m.step > 0 else {}
	# What was in the heat for much too long is dark now.
	if before.get("act", "") == "heat" and late > maxf(before.wait * 1.5, 900.0):
		m.burnt = clampf((late - before.wait) / maxf(before.wait * 6.0, 3600.0), 0.4, 1.0)
		m.good -= 0.35 * m.burnt
		f.feel("it burned", {"calm": -0.15, "pride": -0.12}, "%s was in the warm for too long. It's dark now. I forgot. I don't forget things." % Feelings.The(World.name_of(_item)) if _m.whose == "cat" else "%s went black. I like black." % Feelings.The(World.name_of(_item)))
	if over:
		_finish()
		return false
	m.good += (0.62 + 0.3 * skill + _m._rng.randfn(0.0, 0.2)) / _card.steps.size()
	m.step = int(m.step) + 1
	if _m.senses.ready_for("wrote about " + str(m.card), 240.0):
		f.write(Pastime.did(step, Feelings.the(World.name_of(_item))))
	if m.step >= _card.steps.size() and step.wait <= 0.0:
		_finish()
		return false
	var look := Pastime.look_at(int(m.step), _card.steps.size())
	_show(look)
	m.since = _now()
	m.until = m.since + step.wait
	if step.wait > 0.0 and _card.has("needs") and not _item.has("needs"):
		_item.needs = {"care": _card.needs.care, "every": Pastime.here(_card.needs.every), "last": _now(), "because": _card.needs.because}
	if m.step >= _card.steps.size():
		return false # it ends with waiting; whoever comes back finds it done
	return step.wait <= 0.0


func _show(look: int) -> void:
	var m: Dictionary = _item.making
	var recipe := Pastime.form(m.last, _card.way, look)
	var size: Array = _item.size
	var tall: float = _item.tall
	_item.recipe = recipe
	_item.placed = World.design_of(recipe).order.size()
	_item.colors = Pastime.colors_for(m.colors, look, m.burnt)
	_item.size = size # it keeps its room
	_item.tall = tall
	_m._world.tiles.refresh(_item)


func _finish() -> void:
	var f := _f()
	var m: Dictionary = _item.making
	var name: String = m.card
	var thing := World.name_of(_item)
	var good: float = clampf(m.good, 0.0, 1.0)
	if _item.has("needs"): # was it looked after?
		good *= 0.5 + 0.5 * Life.wellbeing(_item, _now())
		_item.erase("needs")
	_show(3)
	_item.erase("making")
	_item.pastime = name
	_item.score = snappedf(good, 0.01)
	_item.fondness = clampf(good + 0.1, 0.05, 1.0)
	_item.care = 1.0
	finished += 1
	var skill: float = f.practice.get("pastime:" + name, 0.0)
	f.practice["pastime:" + name] = skill + (1.0 - skill) * 0.12
	var r: Dictionary = record[name] if record.has(name) else {"love": 0.4, "runs": 0, "good": 0.0, "last": 0.0}
	record[name] = r
	r.runs = int(r.runs) + 1
	r.good = snappedf(lerpf(r.good, good, 0.5 if r.runs > 1 else 1.0), 0.01)
	r.love = clampf(r.love + (good - 0.5) * 0.3 - 0.03, 0.0, 1.0)
	f.settle("past:" + name, 0)
	_m._days.enjoyed("pastime:" + name, good, f)
	var fate: String = _card.fate
	if good > 0.62:
		_m.cat.hop = 1.0
		f.feel("its %s turned out well" % name, {"pride": 0.35, "joy": 0.25, "interest": 0.08}, "%s is done. That was %s. It's the first one I ever did." % [Feelings.The(thing), name] if r.runs == 1 else "%s turned out right. I'm getting good at %s." % [Feelings.The(thing), name])
		f.say("i made this.|it worked. all of it.", "happy", 0.75)
	elif good > 0.36:
		f.feel("its %s is finished" % name, {"pride": 0.1, "joy": 0.08}, "%s is done. It isn't like on the page, but I know what I would do differently." % Feelings.The(thing))
	else:
		f.feel("its %s went wrong" % name, {"calm": -0.18, "pride": -0.18, "joy": -0.1}, "%s didn't become what it should. %s" % [Feelings.The(thing), "I'll try again, exactly by the steps." if _m.whose == "cat" else "I'll do it my way next time."])
		_item.care = 0.2
	_item.verdict = "It came out %s." % ("just right" if good > 0.62 else ("all right" if good > 0.36 else "wrong"))
	if fate == "send" and good > 0.36: # it's meant to leave the ground
		_item.life = [{"when": "always", "do": "float", "because": _because("send")}, {"when": "windy", "do": "sway", "because": _because("send")}]
		_m._world.life.changed(_item)
	elif _card.way == "grow" and good > 0.5: # it goes on growing a little
		_item.life = [{"when": "always", "do": "sway", "because": _because("grow")}]
		_m._world.life.changed(_item)
	if _m.mine().filter(func(i: Dictionary) -> bool: return i.get("pastime", "") == name).size() > LONG_ENOUGH:
		_clear_one(name)


func _because(act: String) -> String:
	for s: Dictionary in _card.steps:
		if s.act == act:
			return s.because
	return ""


func _is_there() -> bool:
	return not _item.is_empty() and _item.has("making") and not _card.is_empty() and not _m._world.by_id(int(_item.id)).is_empty()


static func _now() -> float:
	return Pastime.now()


# --- Saving -----------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return record.duplicate(true)


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	for name: Variant in d:
		var r: Variant = d[name]
		if r is Dictionary and r.get("love") is float and r.get("runs") is float and r.get("good") is float and r.get("last") is float and is_finite(r.love + r.good + r.last):
			record[str(name)] = {"love": clampf(r.love, 0.0, 1.0), "runs": int(r.runs), "good": clampf(r.good, 0.0, 1.0), "last": r.last}
