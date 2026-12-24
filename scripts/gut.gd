class_name Gut
extends NerveNet
## A feeling in its belly, before it does something: will this be good? It is a small net of nerves, twelve in the middle and one at the end.
## What goes in is how it feels, what time and weather it is, who is near and what it is about to do. What comes out is how much
## better it expects to feel after. Then it does it, feels what it really was like, and the net bends a little towards that.
##
## Nobody ever told it that rain and drawing go together. If they do for this one, it will know after a few rainy days. The two
## of them start with different nets and live different lives, so in time they have different guts.

const MIDDLE := 12
const KINDS := 14               # places for what it does. More kinds than that share them
const FEELS := ["joy", "calm", "energy", "interest", "company", "safety", "pride"]
const AROUND := ["wind", "rain", "you", "other", "late", "early", "again"]
const KNOWS := 12               # so often it has to have done a thing before its belly has a say in it
const SHOCK := 0.28             # so far off, and it is surprised

var done := {}                  # activity -> how often it learned from it
var seen := {}                  # and how often it only watched
var off := 0.3                  # how far off it is on average, by now
var told := {}                  # activity -> what it last expected, for whoever looks

var _now := {}                  # what it is doing: {"what", "in", "hoped", "was", "since"}
var _usual := 0.0               # how good things are for it on average


func _init(number := 0) -> void:
	super(size(), MIDDLE, hash("gut %d" % number))


static func size() -> int:
	return FEELS.size() + AROUND.size() + KINDS + 1


static func place_of(what: String) -> int:
	return absi(hash(what)) % KINDS


## Everything that may have to do with it, as numbers. around: {"wind": 0 to 1, ...}.
static func senses(now: Dictionary, around: Dictionary, what: String) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	for f: String in FEELS:
		x.append(now.get(f, 0.0))
	for a: String in AROUND:
		x.append(around.get(a, 0.0))
	for i in KINDS:
		x.append(1.0 if i == place_of(what) else 0.0)
	x.append(1.0)
	return x


## How much better or worse it expects to feel, -1 to 1.
func expects(now: Dictionary, around: Dictionary, what: String) -> float:
	return says(senses(now, around, what))


## It watched somebody else do it, and how that was for them. That counts too, but less, and it stays not sure for longer.
func saw(what: String, now: Dictionary, around: Dictionary, was: float) -> void:
	var x := senses(now, around, what)
	var wrong := learn(x, was)
	for i in 1 if absf(wrong) < 0.2 else 2:
		learn(x, was)
	seen[what] = seen.get(what, 0) + 1


func sure_of(what: String) -> float:
	return minf((done.get(what, 0) + 0.25 * seen.get(what, 0)) / KNOWS, 1.0)


## Everything it wants pulls a bit more or less, by what its belly says. Only about things it knows.
func weigh(wishes: Dictionary, now: Dictionary, around: Dictionary) -> void:
	for what: String in wishes:
		var sure := sure_of(what)
		if sure < 0.25 or wishes[what] <= 0.0:
			continue
		var hopes := expects(now, around, what) - _usual
		wishes[what] *= clampf(1.0 + 2.2 * hopes * sure, 0.55, 1.7)


## It begins something. Returns what its belly says about it, or 0 while it doesn't know.
func begins(what: String, now: Dictionary, around: Dictionary) -> float:
	var x := senses(now, around, what)
	var hoped := says(x)
	_now = {"what": what, "in": x, "hoped": hoped, "was": well(now), "since": 0.0}
	told[what] = snappedf(hoped, 0.01)
	return hoped - _usual if done.get(what, 0) >= KNOWS else 0.0


## How well it is, all in all.
static func well(now: Dictionary) -> float:
	return 0.5 * now.joy + 0.2 * now.calm + 0.25 * now.interest + 0.2 * now.pride + 0.2 * now.company + 0.2 * now.safety


func tick(delta: float) -> void:
	if not _now.is_empty():
		_now.since += delta


## It's over. Returns {"what", "off", "was"} if that came as a surprise, otherwise {}.
func ends(now: Dictionary) -> Dictionary:
	if _now.is_empty():
		return {}
	var n := _now
	_now = {}
	if n.since < 4.0: # it didn't get far
		return {}
	var was := clampf((well(now) - n.was) * 3.0, -1.0, 1.0)
	var wrong := lives(n["in"], was)
	_usual = lerpf(_usual, was, 0.03)
	off = lerpf(off, absf(wrong), 0.03)
	done[n.what] = done.get(n.what, 0) + 1
	if absf(wrong) > maxf(SHOCK, off * 2.2) and done[n.what] > KNOWS:
		return {"what": n.what, "off": wrong, "was": was}
	return {}


func to_data() -> Dictionary:
	return super().merged({"done": done.duplicate(), "seen": seen.duplicate(), "off": off, "usual": _usual, "told": told.duplicate()})


func from_data(d: Variant) -> bool:
	if not super(d):
		return false
	for pair: Array in [["done", done], ["seen", seen], ["told", told]]:
		var from: Variant = d.get(pair[0])
		for key: Variant in from if from is Dictionary else {}:
			if key is String and (is_number(from[key]) if pair[0] == "told" else is_count(from[key])):
				pair[1][key] = from[key] if pair[0] == "told" else float(int(from[key]))
	off = clampf(d.off, 0.0, 2.0) if is_number(d.get("off")) else off
	_usual = clampf(d.usual, -1.0, 1.0) if is_number(d.get("usual")) else 0.0
	return true
