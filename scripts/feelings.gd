class_name Feelings
extends RefCounted
## Everything the cat feels, as sliding scales. The one rule: nothing changes without a cause.
## All changes go through feel(), which bends them by who the cat is and remembers why.
## Besides that, feelings only fade, each at its own speed.

signal spoke(text: String, tone: String)
signal felt(cause: String, changes: Dictionary)

## Right now, -1 to 1. The number is how many minutes until it has faded halfway.
const NOW := {
	"joy": 9.0,       # sad ... joyful
	"calm": 6.0,      # restless ... calm
	"interest": 8.0,  # bored ... fascinated
	"energy": 0.0,    # tired ... awake; set by resting and working
	"pride": 7.0,     # ashamed ... proud
	"company": 16.0,  # lonely ... content
	"safety": 3.0,    # scared ... safe
}
## Who it is, -1 to 1. Random in each world, and changed only a little by what it lives through.
const WHO := ["bold", "tidy", "kind", "patient", "open", "playful"]
## About you, 0 to 1, with minutes until halfway faded. 0 means it stays.
const YOU := {
	"trust": 0.0, "warmth": 900.0, "curiosity": 60.0, "gratitude": 240.0, "hurt": 90.0, "missing": 0.0,
}
## About the other animal here, the same way.
const THEM := {"liking": 0.0, "trust": 0.0, "rivalry": 300.0, "curiosity": 240.0, "hurt": 60.0}
const USED_AFTER := 1200.0       # seconds until it is halfway used to a feeling
const LONG_AGO := 1500.0         # seconds after which it starts to miss doing something
const REASONS_KEPT := 60
const NOTES_KEPT := 120
const SUBJECTS := 160
const RESTS := 7200.0            # about how long it leaves a subject alone once it had enough
const HOLDS := 4500.0            # seconds it can think of nothing but one thing

var now := {}
var who := {}
var you := {}
var them := {"liking": 0.25, "trust": 0.2, "rivalry": 0.1, "curiosity": 0.8, "hurt": 0.0}
var kin := "raccoon"            # what the other one is
## What it thinks of each subject: {name: {"interest": 0-1, "base": 0-1, "fondness": -1-1, "made": n}}
var subjects := {}
## What it likes in its own work, -1 to 1: tall or low, warm or cool, big or small.
var taste := {}
## How used it is to each activity, 0 fresh to 1 sick of it.
var habits := {}
var _last_did := {}             # activity -> when, as an age
## How used it is to each feeling. One that has lasted for long moves it less, and it slides back sooner.
var _used := {"joy": 0.0, "interest": 0.0, "pride": 0.0, "calm": 0.0}
var _lately := {"joy": 0.0, "pride": 0.0, "interest": 0.0, "company": 0.0} # how much of it came in the last minutes
## How good it has become at things, 0 to 1.
var practice := {}
## How many of each kind of thing it has built. The more of them, the faster its paws.
var craft := {}
var into := ""                  # its special interest, see craze.gd
var into_says := ""             # the last thing it found out about it
var obsession := ""             # the subject that won't let go of it, if there is one
## Questions it carries around: {"q": text, "about": what, "step": n, "born": age}
var wonders: Array = []
## The latest causes: {"age": seconds, "cause": text, "changes": {}}
var reasons: Array = []
## Its notebook, oldest first: {"age": seconds, "text": text, "mood": text}
var notes: Array = []
var age := 0.0 # seconds lived
var said: Array = [] # its latest words, not saved
var tongue: Tongue   # knows how to talk to you
var spoken := {}     # everything it said -> when, so that it doesn't tell you the same again soon
var _spoke_at := -99.0
var asleep := false

var _mood := "peaceful"


func _init() -> void:
	for key: String in NOW:
		now[key] = 0.0
	for key: String in WHO:
		who[key] = 0.0
	for key: String in YOU:
		you[key] = 0.0


static func newborn(rng: RandomNumberGenerator) -> Feelings:
	var f := Feelings.new()
	for key: String in WHO:
		f.who[key] = clampf(rng.randfn(0.0, 0.5), -0.95, 0.95)
	for key: String in ["tall", "warm", "big"]:
		f.taste[key] = rng.randf_range(-0.8, 0.8)
	for key: String in NOW:
		f.now[key] = f.home(key)
	f.now.energy = 0.8
	f.you.trust = 0.45 + 0.1 * f.who.open
	f.you.warmth = 0.35 # it likes you from the start
	f.you.curiosity = 0.5
	return f # and nothing it is into yet. That comes from out there, see roller.gd


# --- Feeling -------------------------------------------------------------------------------

## The only way anything it feels can change. Keys are from NOW, or "you.trust" and so on.
func feel(cause: String, changes: Dictionary, note := "") -> void:
	var real := {}
	for key: String in changes:
		var by := _bend(key, changes[key])
		if key.contains("."):
			var about: Dictionary = you if key.begins_with("you.") else them
			var k := key.get_slice(".", 1)
			var room: float = 1.0 - about[k] if by > 0.0 else about[k]
			about[k] = clampf(about[k] + by * minf(room * 1.6, 1.0), 0.0, 1.0)
		else:
			# The closer to the end of the scale, the harder it is to push further.
			var room: float = 1.0 - now[key] if by > 0.0 else 1.0 + now[key]
			if by * _used.get(key, 0.0) > 0.0:
				by *= 1.0 - 0.6 * absf(_used[key])
			if by > 0.0 and _lately.has(key): # the fifth nice thing in a row is only nice
				by /= 1.0 + (2.4 if key == "joy" else 1.0) * _lately[key]
				_lately[key] += by
			now[key] = clampf(now[key] + by * minf(room, 1.0), -1.0, 1.0)
		real[key] = snappedf(by, 0.01)
		# What it lives through shapes who it is, very slowly.
		match key:
			"safety", "pride": _shape("bold", by * 0.004)
			"you.trust": _shape("open", by * 0.06)
			"you.hurt": _shape("open", -by * 0.03)
			"interest": _shape("playful", by * 0.002)
			"calm": _shape("patient", by * 0.002)
	reasons.append({"age": age, "cause": cause, "changes": real})
	if reasons.size() > REASONS_KEPT:
		reasons.pop_front()
	felt.emit(cause, real)
	if note != "":
		write(note)


func _shape(trait_name: String, by: float) -> void:
	who[trait_name] = clampf(who[trait_name] + by, -1.0, 1.0)


## The same thing hits different cats differently, and tired or upset cats harder.
func _bend(key: String, by: float) -> float:
	match key:
		"calm": return by * (1.0 - 0.45 * who.patient + 0.5 * maxf(-now.energy, 0.0)) if by < 0.0 else by
		"safety": return by * (1.0 - 0.6 * who.bold) if by < 0.0 else by
		"joy":
			if by < 0.0:
				return by * (1.0 + 0.35 * maxf(-now.joy, 0.0) - 0.2 * who.playful)
			return by * (1.0 + 0.25 * who.playful - 0.3 * maxf(-now.calm, 0.0))
		"pride": return by * (1.0 + 0.3 * absf(who.open)) if by < 0.0 else by
		"company": return by * (1.0 + 0.4 * who.open)
		"you.trust": return by * (1.0 + 0.4 * who.open) * (1.0 - 0.6 * you.hurt) if by > 0.0 else by * (1.0 - 0.3 * who.kind)
		"you.warmth": return by * (0.4 + you.trust) if by > 0.0 else by
		"you.hurt", "them.hurt": return by * (1.0 - 0.4 * who.kind) if by > 0.0 else by
	return by


## Where each feeling settles when nothing is going on.
func home(key: String) -> float:
	match key:
		"joy": return 0.08 + 0.14 * who.playful + 0.1 * you.get("warmth", 0.0)
		"calm": return 0.25 + 0.25 * who.patient
		"interest": return 0.0
		"company": return 0.05 - 0.1 * who.open + 0.1 * you.get("warmth", 0.0)
		"safety": return 0.4 + 0.3 * who.bold
	return 0.0


## Time passing. effort: -1 asleep, 0 resting, 1 working.
func live(delta: float, effort: float) -> void:
	age += delta
	for key: String in NOW:
		if NOW[key] > 0.0:
			now[key] = lerpf(home(key) - 0.6 * _used.get(key, 0.0), now[key], pow(0.5, delta / (NOW[key] * 60.0)))
	for key: String in _used:
		_used[key] = lerpf(clampf(now[key] - home(key), -1.0, 1.0), _used[key], pow(0.5, delta / USED_AFTER))
	for key: String in _lately:
		_lately[key] *= pow(0.5, delta / 700.0)
	now.energy = clampf(now.energy - delta * (0.0002 + 0.0005 * effort if effort >= 0.0 else -0.0085), -1.0, 1.0)
	for key: String in YOU:
		if YOU[key] > 0.0:
			you[key] *= pow(0.5, delta / (YOU[key] * 60.0))
	for key: String in THEM:
		if THEM[key] > 0.0:
			them[key] *= pow(0.5, delta / (THEM[key] * 60.0))
	for key: String in habits:
		habits[key] *= pow(0.5, delta / 840.0)
	for s: Dictionary in subjects.values():
		s.interest = lerpf(s.base, s.interest, pow(0.5, delta / 5400.0))


func mood() -> String:
	if asleep:
		return "asleep"
	var levels := {
		"happy": now.joy - 0.3 * maxf(_used.joy, 0.0), "proud": now.pride * 0.9, "curious": now.interest * 1.05,
		"sad": -now.joy * 1.25, "frustrated": -now.calm * 1.25, "scared": -now.safety * 1.6,
		"lonely": -now.company * 0.9, "bored": -now.interest * 1.1, "tired": -now.energy * 0.8 - 0.14,
		"peaceful": 0.22 + now.calm * 0.25,
	}
	levels[_mood] += 0.07 # moods don't flicker
	for m: String in levels:
		if levels[m] > levels[_mood]:
			_mood = m
	return _mood


## How all of it shows. Every scale has a say, so moods blend instead of switching.
func look() -> Dictionary:
	var sad := clampf(-now.joy * 0.9 - now.company * 0.25 - 0.05, 0.0, 1.0)
	var upset := clampf(-now.calm - 0.05, 0.0, 1.0)
	var afraid := clampf(-now.safety, 0.0, 1.0)
	var glad := clampf(now.joy * 0.6 + now.pride * 0.6 - 0.25, 0.0, 1.0)
	var tint := Color(0, 0, 0, 0)
	for part: Array in [[Color(0.25, 0.45, 1.0), sad], [Color(1.0, 0.25, 0.15), upset], [Color(0.75, 0.85, 0.9), afraid], [Color(1.0, 0.93, 0.6), glad * 0.3]]:
		var c: Color = part[0]
		var w: float = part[1]
		tint = Color(tint.r + c.r * w, tint.g + c.g * w, tint.b + c.b * w, tint.a + w)
	if tint.a > 0.001:
		tint = Color(tint.r / tint.a, tint.g / tint.a, tint.b / tint.a, minf(tint.a * 0.62, 0.5))
	var tired := clampf(-now.energy, 0.0, 1.0)
	return {
		"tint": tint,
		"vivid": clampf(1.0 - 0.6 * maxf(-now.interest - 0.1, 0.0) - 0.35 * sad - (0.25 if asleep else 0.0), 0.35, 1.0),
		"quick": clampf(1.0 + 0.7 * maxf(now.interest, 0.0) + 1.2 * upset + 0.8 * afraid - 0.55 * sad - (0.6 if asleep else 0.0), 0.3, 2.6),
		"glitch": 0.7 + 1.6 * upset + 1.2 * afraid - 0.4 * maxf(now.calm, 0.0),
		"eyes": clampf(1.0 + 0.45 * afraid + 0.25 * maxf(now.interest, 0.0) - 0.55 * upset - 0.3 * tired, 0.35, 1.5),
		"droop": clampf(sad * 1.1 + tired * 0.5 + afraid * 0.8 + (0.5 if asleep else 0.0), 0.0, 1.0),
		"spring": clampf(now.joy * 0.7 + now.energy * 0.3, 0.0, 1.0),
		"walk": clampf(1.0 + 0.25 * now.joy - 0.35 * sad - 0.25 * tired + 0.5 * afraid + 0.2 * upset, 0.5, 1.6),
	}


# --- Deciding ------------------------------------------------------------------------------

## How much it wants to do each thing right now. near: it knows where you are.
func wishes(near: bool, has_work: bool, untidy := 0.0) -> Dictionary:
	var up := func(v: float) -> float: return maxf(v, 0.0)
	var rested := clampf(0.8 + now.energy * 0.6, 0.15, 1.3)
	var w := {
		"piece": 2.6 * (1.0 + 0.8 * now.interest + 0.3 * now.pride) * rested,
		"drawing": 1.15 * (1.0 + 0.4 * now.calm + 0.7 * up.call(-now.joy)) * (0.5 + rested * 0.5),
		"furniture": 0.8 * (1.0 + 0.8 * who.tidy + 0.3 * now.calm) * rested,
		"play": 3.4 * (1.0 + 0.6 * who.playful + 0.6 * up.call(-now.interest) + 0.4 * now.joy) * rested,
		"act": 2.3 * (1.0 + 0.6 * who.playful + 0.7 * now.joy) * rested,
		"wander": 2.0 * (1.0 + 0.5 * up.call(-now.interest) + 0.4 * up.call(-now.calm) + 0.5 * up.call(-now.joy)),
		"revisit": 1.4 * (1.0 + 0.6 * now.pride + 0.6 * up.call(-now.joy)),
		"arrange": (1.1 + 3.8 * untidy) * (1.0 + 0.8 * who.tidy + 0.3 * up.call(-now.calm)) * rested,
		"browse": 6.4 * (1.0 + 0.4 * who.open + 0.9 * up.call(-now.interest) + 0.3 * now.interest) * (0.4 + rested * 0.6),
		"try": 4.2 * (1.0 + 0.5 * who.open + 0.7 * now.interest + 0.3 * now.pride) * rested,
		"tend": 0.0,
		"sleep": 14.0 * up.call(-now.energy - 0.45),
		"visit": 0.0,
		"avoid": 0.0,
	}
	if near:
		w.visit = 0.9 * up.call(you.warmth + 0.4 * you.curiosity + 0.6 * up.call(-now.company) + 0.5 * you.missing + 0.3 * you.gratitude + 0.2 * who.open - 1.3 * you.hurt + 0.4 * up.call(-now.safety) + 0.1)
		w.avoid = 3.0 * up.call(you.hurt - 0.6 - 0.2 * who.bold)
	if not has_work:
		w.revisit = 0.0
		w.act = 0.0
	for key: String in w:
		w[key] = up.call(w[key]) * (1.0 - 0.88 * habits.get(key, 0.0))
	for key: String in ["play", "act", "arrange", "drawing", "furniture", "browse", "try", "revisit"]:
		if not _last_did.has(key):
			_last_did[key] = age
		# What it hasn't done for a long time starts to pull at it.
		w[key] *= 1.0 + clampf((age - _last_did[key]) / LONG_AGO, 0.0, 4.0)
	return w


func did(activity: String) -> void:
	habits[activity] = minf(habits.get(activity, 0.0) * 0.8 + 0.5, 1.0)
	_last_did[activity] = age


## Picks a subject by interest, unless it is settled already. Returns [name, runner-up, why].
func pick_subject(rng: RandomNumberGenerator, recent: Array, settled := "") -> Array:
	var best := ""
	var second := ""
	var top := -1.0
	var next := -1.0
	for name: String in subjects:
		if not Cards.can_make(name):
			continue # not something it can picture
		var s: Dictionary = subjects[name]
		var pull: float = (s.interest + 0.25 * s.fondness) * rng.randf_range(0.6, 1.4) * (0.15 if recent.has(name) else 1.0) * (0.05 if is_resting(name) else 1.0)
		if pull > top:
			next = top
			second = best
			top = pull
			best = name
		elif pull > next:
			next = pull
			second = name
	if Cards.can_make(settled):
		second = best if best != settled else second
		best = settled
		_meet(settled)
	if best == "": # nothing is on its mind yet. That has to come from out there
		return ["", "", ""]
	var s: Dictionary = subjects[best]
	var why := "I felt like it."
	if s.has("wanted"):
		why = "\"%s\" isn't finished without one." % s.wanted
	elif s.has("from") and s.interest > s.base:
		why = "%s made me think of it." % The(s.from)
	elif s.fondness > 0.35:
		why = "I keep coming back to %s." % plural(best)
	elif now.joy < -0.25:
		why = "I needed something to hold on to."
	elif s.made == 0:
		why = "I had never tried one before." if best != "stairs to nowhere" else "I had never tried stairs before."
	return [best, second, why]


# --- Making and judging --------------------------------------------------------------------

## What it thinks of something it just made. Its taste learns from this.
## Returns {"score": 0-1, "reason": text}.
func judge(kind: String, subject: String, design: Design, colors: Array, rng: RandomNumberGenerator) -> Dictionary:
	var warm := 0.0
	for c: Variant in colors:
		var color := Color(str(c))
		warm += (cos((color.h - 0.08) * TAU)) * color.s / colors.size()
	var facts := {
		"tall": clampf(design.size.y / maxf(design.size.x, 1.0) - 1.0, -1.0, 1.0),
		"warm": clampf(warm * 2.0, -1.0, 1.0),
		"big": clampf(design.cells.size() / 1200.0 - 1.0, -1.0, 1.0),
	}
	var words := {
		"tall": ["I like how tall it is.", "It's too tall for me.", "I like that it's so flat.", "It's too flat. It looks squashed."],
		"warm": ["The colors are warm.", "The colors are too hot.", "The colors are cool and quiet.", "The colors are too cold."],
		"big": ["I love how big it is.", "It's too big.", "I like that it's small.", "It should have been bigger."],
	}
	if kind == "drawing": # size doesn't matter on paper, but how much is going on does
		facts.erase("tall")
		facts.big = clampf(design.cells.size() / 900.0 - 1.0, -1.0, 1.0)
		words.big = ["I like that there's so much to look at.", "There's too much in it.", "I like how simple it is.", "It looks a bit empty."]
	var s := _meet(subject)
	var skill: float = practice.get(kind, 0.0)
	var luck := rng.randfn(0.0, 0.2 * (1.15 - skill))
	var score := 0.55 + 0.12 * skill + luck - 0.05 * minf(s.made, 4.0)
	var reason := "It came out just right." if luck > 0.0 else "It isn't quite what I wanted."
	var strongest := absf(luck)
	for key: String in facts:
		var liking: float = taste[key] * facts[key] * 0.4
		score += liking
		if absf(liking) > strongest:
			strongest = absf(liking)
			var row: Array = words[key]
			reason = row[(0 if liking > 0.0 else 1) if facts[key] > 0.0 else (2 if liking > 0.0 else 3)]
	score = clampf(score, 0.0, 1.0)
	# What pleased it, it will like a little more; what didn't, a little less.
	for key: String in facts:
		taste[key] = clampf(taste[key] + facts[key] * (score - 0.5) * 0.12, -1.0, 1.0)
	practice[kind] = skill + (1.0 - skill) * 0.04
	return {"score": score, "reason": reason}


## How fast it builds something of this kind: 2.8 the first time, up to 8 for somebody who never did anything else.
func pace_at(kind: String) -> float:
	return minf(2.8 + 0.9 * log(1.0 + craft.get(kind, 0.0) * 0.5) / log(2.0), 8.0)


## much: a whole one is 1.
func has_built(kind: String, much: float) -> void:
	var before: float = craft.get(kind, 0.0)
	craft[kind] = before + much
	for step: float in [4.0, 12.0, 30.0, 80.0]:
		if before < step and craft[kind] >= step:
			feel("its paws know how that goes now", {"pride": 0.15, "calm": 0.05}, "That was number %d in \"%s\". My paws do it by themselves now.|\"%s\" is easy by now. I noticed I was humming." % [int(step), kind, kind] if step != 4.0 else "I'm getting faster at \"%s\"." % kind)


# --- What it is into -----------------------------------------------------------------------

## Something new to care about, or something it already knew that matters again. one: what the roller said about it.
func takes_up(name: String, much: float, one := {}) -> void:
	name = Gate.cut(name.strip_edges(), 60)
	if name.length() < 2 or not Gate.kind_words(name):
		return
	if Cards.named(name) != "":
		name = Cards.named(name)
	var s := _meet(name, 0.35)
	s.interest = clampf(maxf(s.interest, much), 0.0, 1.0)
	s.lately = 0
	s.erase("rests")
	if one.get("number", "") != "":
		s.number = one.number
		s.says = one.get("is", "")
	while subjects.size() > SUBJECTS: # what it hardly ever thinks about goes
		var least := ""
		for n: String in subjects:
			if n != name and n != obsession and n != into and (least == "" or subjects[n].interest + subjects[n].base + 0.2 * float(subjects[n].made) < subjects[least].interest + subjects[least].base + 0.2 * float(subjects[least].made)):
				least = n
		subjects.erase(least)


## It has another name than it thought.
func turns_out(old: String, new: String) -> void:
	new = Gate.cut(new.strip_edges(), 60)
	if not subjects.has(old) or new == old or new.length() < 2 or not Gate.kind_words(new):
		return
	var s: Dictionary = subjects[old]
	subjects.erase(old)
	if subjects.has(new):
		s = s.merged(subjects[new])
		s.interest = maxf(s.interest, subjects[new].interest)
	subjects[new] = s
	if obsession == old:
		obsession = new


## How many things in a row it makes of one subject, at most.
func enough_of_one() -> int:
	return clampi(roundi((4.0 if kin == "raccoon" else 2.5) + 1.5 * who.patient), 2, 6)


func is_resting(name: String) -> bool:
	return subjects.has(name) and subjects[name].get("rests", 0.0) > age


## That's it with this one, for a good while. Something else gets its turn, and one day it comes back.
func has_enough(name: String, rng_seed := 0) -> void:
	var s := _meet(name)
	s.lately = 0
	s.rests = age + RESTS * (0.6 + 0.8 * float(hash(name + str(int(age)) + str(rng_seed)) % 100) * 0.01)
	s.interest = minf(s.interest, 0.2)
	s.base = minf(s.base, 0.45)
	if obsession == name:
		obsession = ""


## 0 to 1: how much it needs something it never heard of.
func wants_something_new() -> float:
	var many := 0
	for name: String in subjects:
		many += int(subjects[name].interest > 0.4 and not is_resting(name))
	return [1.0, 0.65, 0.4, 0.25][many] if many < 4 else clampf(0.12 + 0.08 * who.open + 0.2 * maxf(-now.interest, 0.0), 0.05, 0.35)


## Is there anything on its mind that it could make?
func has_something_to_make() -> bool:
	return subjects.keys().any(func(n: String) -> bool: return Cards.can_make(n) and not is_resting(n))


## Making something uses up the wish to make it, and wakes the wish for what goes with it.
func made(subject: String, score: float) -> String:
	var s := _meet(subject)
	s.made = int(s.made) + 1
	s.lately = int(s.get("lately", 0)) + 1
	var enough: bool = s.lately >= enough_of_one()
	s.interest *= 0.25
	s.erase("from")
	s.erase("wanted")
	s.fondness = clampf(s.fondness + (score - 0.45) * 0.5, -1.0, 1.0)
	s.base = clampf(s.base + (score - 0.5) * 0.15, 0.05, 1.0)
	if enough:
		has_enough(subject)
		write("That's enough %s for now. My paws want something else.|I looked at all my %s. I'll leave them alone for a while." % [plural(subject), plural(subject)])
	return spark(subject, 0.2 + 0.3 * score)


## Thinking about one subject leads to another. Returns the one it led to.
func spark(subject: String, amount: float) -> String:
	var links: Array = Cards.leads_of(subject)
	var chosen := ""
	for name: String in links:
		var other := _meet(name)
		if chosen == "" or other.interest < subjects[chosen].interest:
			chosen = name
	if chosen != "":
		subjects[chosen].interest = clampf(subjects[chosen].interest + amount, 0.0, 1.0)
		subjects[chosen]["from"] = subject
	return chosen


## The one thing it can't leave alone, if there is one. It lasts until there's nothing left to try or it wears off.
func obsess(left_to_try: Callable) -> void:
	if obsession != "" and subjects.has(obsession) and age - subjects[obsession].get("held", age) > HOLDS * (1.0 + 0.5 * who.patient) * (0.4 if kin == "cat" else 1.0): # kin is the other one
		var was := obsession
		has_enough(was)
		write("%s. I did nothing else for so long. Now there's room in my head again." % (plural(was).left(1).to_upper() + plural(was).substr(1)))
		return
	if obsession != "" and (not subjects.has(obsession) or subjects[obsession].interest < 0.3 or not left_to_try.call(obsession)):
		write("I think I'm done with %s for now." % plural(obsession))
		obsession = ""
	if obsession != "":
		subjects[obsession].interest = maxf(subjects[obsession].interest, 0.55 * subjects[obsession].interest + 0.3)
		return
	for name: String in subjects:
		if subjects[name].interest > 0.8 and not is_resting(name) and left_to_try.call(name):
			obsession = name
			subjects[name].held = age
			feel("it can't stop thinking about %s" % plural(name), {"interest": 0.25}, "%s. %s. I can't think about anything else.|I keep thinking about %s. What else can it do?" % [plural(name).left(1).to_upper() + plural(name).substr(1), plural(name).left(1).to_upper() + plural(name).substr(1), a(name)])
			return


func _meet(name: String, base := 0.5) -> Dictionary:
	if not subjects.has(name):
		subjects[name] = {"interest": base, "base": base, "fondness": 0.0, "made": 0}
	return subjects[name]


# --- Wondering -----------------------------------------------------------------------------

func ask(question: String, about: String, step := -1) -> void:
	for w: Dictionary in wonders:
		if w.about == about and int(w.step) == step:
			return
	wonders.append({"q": question, "about": about, "step": step, "born": age})
	if wonders.size() > 6:
		wonders.pop_front() # the oldest is quietly forgotten
	write(question)


## Closes a question and returns it, or an empty dictionary.
func settle(about: String, step := -1) -> Dictionary:
	for w: Dictionary in wonders:
		if w.about == about and int(w.step) == step:
			wonders.erase(w)
			return w
	return {}


# --- Words ---------------------------------------------------------------------------------

## "|" separates ways of saying it; this picks the one it hasn't used for longest.
## One way to say it ("|" between the ways): one it never said before, or the one it said longest ago. not_this: said in the same breath.
func pick(text: String, not_this := "") -> String:
	var ways := Array(text.split("|"))
	if ways.size() == 1:
		return ways[0]
	var new := ways.filter(func(w: String) -> bool: return not spoken.has(w) and not said.has(w) and w != not_this)
	if new.is_empty():
		ways.sort_custom(func(a: String, b: String) -> bool: return float(spoken.get(a, -1.0)) < float(spoken.get(b, -1.0)))
		return ways[0]
	var begins := said.slice(-6).map(func(w: String) -> String: return " ".join(w.split(" ", false).slice(0, 2)))
	var other := new.filter(func(w: String) -> bool: return not begins.has(" ".join(w.split(" ", false).slice(0, 2)))) # not again "yes. i ..."
	new = other if not other.is_empty() else new
	if tongue:
		return tongue.one_of(new, float(absi(hash("%s %.1f %d" % [text, age, said.size()])) % 10000) / 10000.0)
	return new[absi(hash("%s %.1f %d" % [text, age, said.size()])) % new.size()]


## It said this just now, and won't say it again soon.
func it_said(text: String) -> void:
	said.append(text)
	if said.size() > 60:
		said.pop_front()
	spoken.erase(text)
	spoken[text] = age if spoken.is_empty() else maxf(age, float(spoken[spoken.keys()[-1]]) + 0.001) # the later one is always the later one
	if spoken.size() > 700:
		for old: String in spoken.keys().slice(0, 100):
			spoken.erase(old)


static func _freshest(text: String, used: Array) -> String:
	var ways := text.split("|")
	var best := ways[0]
	for way in ways:
		if used.rfind(way) < used.rfind(best):
			best = way
	return best


var talks := 0.0                # above 0 while you talk with it
var _hinted := {}               # what it brings up by itself -> [when it last did, how many times]


func may_hint(about: String, wait: float) -> bool:
	var had: Array = _hinted.get(about, [-1e9, 0])
	return age - had[0] >= minf(wait * pow(2.0, maxi(had[1] - 1, 0)), 10800.0)


## Somebody did something about it, so it may come up again soon.
func was_heard(about: String) -> void:
	_hinted.erase(about)


## Says something out loud, if the urge (0 to 1) is strong enough. It is a quiet cat: words are for
## very strong feelings, for needing something from you, and for what it truly loves. The rest
## shows in what it does, in the thought above its head, and in the notebook.
## tone is how it says it, see Words.TONES.
## about, wait: for what it brings up by itself. It says that once, and if nobody does anything about it, it waits for so long
## before it says it again, and each time twice as long.
func say(text: String, tone: String, urge: float, about := "", wait := 0.0) -> void:
	# After speaking it has had enough of that for a while.
	if talks > 0.0 and urge < 0.95: # you two are talking about something else right now
		return
	var bar: float = 0.68 - 0.1 * who.open + 0.22 * exp(-(age - _spoke_at) / 240.0)
	if urge < bar:
		return
	text = pick(text)
	if said.slice(-8).has(text):
		return # it said that already
	if about != "":
		if not may_hint(about, wait):
			return
		var had: Array = _hinted.get(about, [-1e9, 0])
		_hinted[about] = [age, had[1] + 1 if age - had[0] < 14400.0 else 1]
	_spoke_at = age
	it_said(text)
	spoke.emit(text, tone)


func write(text: String) -> void:
	text = _freshest(text, notes.map(func(n: Dictionary) -> String: return n.text))
	if notes.size() > 0 and notes[-1].text == text:
		return
	notes.append({"age": age, "text": text, "mood": mood()})
	if notes.size() > NOTES_KEPT:
		notes.pop_front()


## What it calls you depends on what you are to it.
func your_name() -> String:
	if you.hurt > 0.45:
		return "that one"
	if you.warmth > 0.6 and you.trust > 0.55:
		return "my friend"
	return "my visitor" if you.trust > 0.45 else "the visitor"


func their_name() -> String:
	if them.hurt > 0.45:
		return "that " + kin
	return "my " + kin if them.liking > 0.65 and them.trust > 0.5 else "the " + kin


## What it could talk about for hours.
func favorite() -> String:
	var best := ""
	for name: String in subjects:
		if best == "" or subjects[name].interest + 0.3 * subjects[name].fondness > subjects[best].interest + 0.3 * subjects[best].fondness:
			best = name
	return best


static func a(name: String) -> String:
	return Cards.a(name)


static func the(name: String) -> String:
	return Cards.the(name)


static func The(name: String) -> String:
	var t := Cards.the(name)
	return t[0].to_upper() + t.substr(1)


static func many(name: String) -> bool:
	return Cards.many(name)


static func plural(name: String) -> String:
	return Cards.plural(name)


# --- Saving --------------------------------------------------------------------------------

const _SAVED := ["obsession", "now", "who", "you", "them", "subjects", "taste", "habits", "practice", "craft", "wonders", "reasons", "notes", "age", "spoken"]


func to_data() -> Dictionary:
	var d := {}
	for key: String in _SAVED:
		d[key] = get(key)
	return d


## Takes only what makes sense from a save; anything else keeps its fresh value.
func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	for key: String in ["now", "who", "you", "them", "taste"]:
		var mine: Dictionary = get(key)
		var saved: Variant = d.get(key)
		if saved is Dictionary:
			for k: String in mine:
				if saved.get(k) is float and is_finite(saved[k]):
					mine[k] = clampf(saved[k], 0.0 if key in ["you", "them"] else -1.0, 1.0)
	for key: String in ["habits", "practice"]:
		if d.get(key) is Dictionary:
			for k: Variant in d[key]:
				if d[key][k] is float and is_finite(d[key][k]):
					get(key)[str(k)] = clampf(d[key][k], 0.0, 1.0)
	if d.get("craft") is Dictionary:
		for k: Variant in d.craft:
			if d.craft[k] is float and is_finite(d.craft[k]):
				craft[str(k)] = clampf(d.craft[k], 0.0, 1e6)
	if d.get("spoken") is Dictionary:
		for line: Variant in d.spoken:
			if d.spoken[line] is float and is_finite(d.spoken[line]):
				spoken[str(line)] = d.spoken[line]
	if d.get("subjects") is Dictionary:
		for name: Variant in d.subjects:
			var s: Variant = d.subjects[name]
			if s is Dictionary and s.get("interest") is float and s.get("base") is float and s.get("fondness") is float and s.get("made") is float:
				if is_finite(s.interest + s.base + s.fondness + s.made):
					subjects[str(name)] = s
	for key: String in ["wonders", "reasons", "notes"]:
		if d.get(key) is Array:
			var needed: Array = {"wonders": ["q", "about", "step"], "reasons": ["age", "cause", "changes"], "notes": ["age", "text", "mood"]}[key]
			set(key, d[key].filter(func(e: Variant) -> bool: return e is Dictionary and e.has_all(needed)))
	if d.get("obsession") is String and subjects.has(d.obsession):
		obsession = d.obsession
	if d.get("age") is float and is_finite(d.age):
		age = maxf(d.age, 0.0)
