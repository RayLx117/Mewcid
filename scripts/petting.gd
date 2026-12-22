class_name Petting
extends RefCounted
## A hand on its fur. Every one of them has places it loves and places nobody may touch, likes a hand that strokes
## or one that just lies there, and at some point has had enough. There is no meter for that. You see it: first the
## purring stops, then the tail starts, then it goes. Whoever stops in time will be let closer next time.

const PARTS := ["left ear", "right ear", "head", "chin", "back", "side", "belly", "tail", "paws"]
const TENDS := {
	"cat": {"left ear": 0.35, "right ear": 0.35, "head": 0.4, "chin": 0.55, "back": 0.3, "side": 0.0, "belly": -0.6, "tail": -0.5, "paws": -0.45},
	"raccoon": {"left ear": 0.1, "right ear": 0.1, "head": 0.25, "chin": 0.2, "back": 0.45, "side": 0.35, "belly": -0.2, "tail": -0.6, "paws": 0.6},
}
const AT_REST := ["rest", "ponder", "visit", "revisit"]
const LETS_GO := 1.6           # seconds without a hand, then it's over

var likes := {}                # part -> -1 to 1
var still := 0.0               # 1: just leave your hand there. -1: keep it moving
var found := {}                # parts you have touched so far, and how that was
var good := 0.0                # how it is right now
var full := 0.0                # 1 is enough
var seconds := 0.0             # this time

var _m: CatMind
var _part := ""
var _since := 99.0
var _nice := 0.0
var _bad := 0.0
var _busy := 0.0
var _warned := false


func _init(mind: CatMind, rng: RandomNumberGenerator = null) -> void:
	_m = mind
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for part: String in PARTS:
		likes[part] = clampf(TENDS[mind.whose][part] + rng.randfn(0.0, 0.33), -0.95, 0.85)
	likes[favorite()] = 1.0
	still = clampf(rng.randfn(0.1, 0.6), -1.0, 1.0)


func _f() -> Feelings:
	return _m.feelings


func favorite() -> String:
	var best: String = PARTS[0]
	for part: String in PARTS:
		if likes[part] > likes[best]:
			best = part
	return best


func is_on() -> bool:
	return _m.doing == "petted"


## Would it let you?
func welcome() -> float:
	var y := _f().you
	return 0.32 + 0.9 * y.warmth + 0.5 * y.trust + 0.25 * _f().now.calm + 0.3 * _f().now.safety - 0.9 * y.hurt


## Seconds it likes this for, on a day like today.
func patience() -> float:
	return maxf(9.0 + 26.0 * _f().you.warmth + 12.0 * _f().you.trust + 9.0 * _f().now.calm + 7.0 * _f().who.patient, 6.0)


## How a hand feels there. speed: metres a second over its fur.
func feels(part: String, speed: float) -> float:
	var like: float = likes.get(part, 0.0)
	var way := 0.0
	if speed < 0.05:
		way = 0.55 + 0.45 * still
	elif speed < 1.0:
		way = 0.75 - 0.25 * still
	else:
		way = 0.4 - minf(speed - 1.0, 1.0) * 1.2 # that's rubbing, not stroking
	return like * way if like > 0.0 and way > 0.0 else minf(like, way)


## Your hand is on it. Called every frame it is.
func touch(part: String, speed: float, delta: float) -> void:
	_since = 0.0
	if _m.doing == "sleep":
		_in_its_sleep(part, speed, delta)
		return
	if not is_on():
		if not AT_REST.has(_m.doing) or _m._walking:
			_while_busy(delta)
			return
		if welcome() < 0.2:
			if _m.senses.ready_for("hand", 20.0):
				_f().feel("a hand came at it", {"safety": -0.3, "calm": -0.1, "you.trust": -0.015}, "%s wanted to touch me. I'm not ready." % Senses._first(_f().your_name()))
				_f().say("no touching.|don't.", "scared", 0.9)
				_m._get_away()
			return
		_begin()
	_part = part
	seconds += delta
	good = lerpf(good, feels(part, speed), 1.0 - exp(-3.0 * delta))
	_nice += good * delta
	full += delta * (1.0 + 1.5 * maxf(-good, 0.0) - (0.35 if speed < 0.05 and still > 0.2 else 0.0)) / patience()
	_find_out(part, delta)


func _begin() -> void:
	_m.thought.forget()
	_m.cat.pose = Vector4(0, 0, 0, 0.09)
	_m.cat.wonder = 0.0
	_m._be("petted", 5.0)
	seconds = 0.0
	good = 0.0
	_nice = 0.0
	_bad = 0.0
	_warned = false


## The first time you find out about a place, it lets you know.
func _find_out(part: String, delta: float) -> void:
	var like: float = likes[part]
	if like < -0.2 and good < -0.12:
		_bad += delta
		if _bad > 0.9:
			_bad = -3.0
			full += 0.3
			if not found.has(part) or _m.senses.ready_for("not there", 40.0):
				_f().say("not the " + part.replace("left ", "").replace("right ", "") + ".", "plain", 0.95)
			_f().feel("you touched its %s" % part, {"calm": -0.14, "safety": -0.06}, "" if found.has(part) else "Nobody touches my %s. Now %s knows." % [part, _f().your_name()])
			found[part] = like
	elif like > 0.3 and good > 0.3 and not found.has(part) and seconds > 2.0:
		found[part] = like
		if like >= 1.0:
			_f().say("there.|yes. that's the place.", "happy", 0.95)
			_f().feel("you found the place", {"joy": 0.3, "company": 0.25, "you.warmth": 0.05, "you.trust": 0.02}, "%s found the place. My %s. Nobody ever found it before." % [Senses._first(_f().your_name()), part])


func _in_its_sleep(part: String, speed: float, delta: float) -> void:
	good = lerpf(good, feels(part, speed), 1.0 - exp(-3.0 * delta))
	if good < -0.15 or speed > 1.3 or welcome() < 0.25:
		_bad += delta
		if _bad > 1.4:
			_bad = 0.0
			_m._wake_up()
			_f().say("what. who.|i was asleep.", "surprise", 0.9)
			_f().feel("you woke it up", {"calm": -0.22, "safety": -0.12, "you.trust": -0.01}, "%s woke me up. With a hand." % Senses._first(_f().your_name()))
	elif _m.senses.ready_for("petted asleep", 600.0):
		_f().feel("a hand in its sleep", {"calm": 0.12, "safety": 0.12, "you.warmth": 0.02}, "Something warm was in my dream. It smelled like %s." % _f().your_name())


func _while_busy(delta: float) -> void:
	good = lerpf(good, 0.0, 1.0 - exp(-3.0 * delta))
	_busy += delta
	if _busy > 2.2 and _m.senses.ready_for("hand at work", 45.0):
		_busy = 0.0
		_f().say("not now.|my paws are full.|in a minute.", "plain", 0.85)
		_f().feel("a hand while it was busy", {"calm": -0.07}, "")


## With every step of its mind, hand or no hand.
func tick(delta: float) -> void:
	_since += delta
	if not is_on():
		if _since > 1.0:
			good = 0.0
			_busy = 0.0
			full = maxf(full - delta / 150.0, 0.0) # it takes a while until it wants that again
		_m.cat.purr = move_toward(_m.cat.purr, clampf(good * 1.2, 0.0, 0.7) if _m.doing == "sleep" and _since < 1.0 else 0.0, delta * 0.7)
		return
	_m._timer = 5.0
	_m.cat.purr = move_toward(_m.cat.purr, clampf(good * 1.5, 0.0, 1.0) * (1.0 - smoothstep(0.6, 0.8, full)) if _since < 0.5 else 0.0, delta * 0.7)
	_m.cat.fed_up = smoothstep(0.68, 0.95, full)
	if _m.whose == "raccoon":
		_m.cat.paw = 1.0 if _part == "paws" and good > 0.2 else 0.0 # then he holds your hand
	if full >= 1.0:
		_enough()
	elif _since > LETS_GO:
		_over()


func _end() -> void:
	_m.cat.fed_up = 0.0
	_m.cat.nuzzle = Vector3.INF
	_m.cat.pose = Vector4.ZERO
	_m.cat.paw = 0.0


## You stopped by yourself.
func _over() -> void:
	_end()
	var who := _f().your_name()
	if _nice > 2.0:
		var knew := full > 0.6
		var note := "%s petted me. I stayed.|A hand on my %s. I didn't mind at all.|%s has a warm hand." % [Senses._first(who), _part, Senses._first(who)]
		if knew:
			note = "%s stopped just before it was too much. How did they know?" % Senses._first(who)
		_f().feel("you petted it", {"calm": 0.3, "company": 0.3, "joy": 0.15, "safety": 0.12, "you.warmth": 0.03 + (0.02 if knew else 0.0), "you.trust": 0.015 + (0.025 if knew else 0.0), "you.missing": -0.4}, note if _m.senses.ready_for("wrote about petting", 240.0) else "")
		if _m.whose == "raccoon" and _part == "paws" and _m.senses.ready_for("held hands", 900.0):
			_f().say("you have big paws.|warm paw.", "happy", 0.9)
	elif _nice < -0.5:
		_f().feel("that wasn't nice", {"calm": -0.1, "you.trust": -0.01})
	_m._rest()


func _enough() -> void:
	_end()
	full = 0.95
	var who := _f().your_name()
	_f().say("enough.|that's enough.|enough now.", "plain", 0.95)
	_f().feel("it was too much touching", {"calm": -0.16, "company": 0.1, "you.trust": -0.008 if _nice < 6.0 else 0.0}, "It was nice, and then it was too much. It's always so sudden." if _nice > 2.0 else "%s didn't stop. So I went." % Senses._first(who))
	_m.doing = "wander"
	var off := (_m._here() - _m._flat(_m._player.position)).normalized()
	_m._go(_m._world.ground.random_place(_m._here() + off * 3.5, 1.5, _m._rng))


## Something it might say while it sits with you, if it trusts you.
func invitation() -> String:
	if full > 0.2 or welcome() < 0.75 or not _m.senses.ready_for("invitation", 1200.0):
		return ""
	return "you may. the " + favorite() + "."


func to_data() -> Dictionary:
	return {"likes": likes.duplicate(), "still": still, "found": found.duplicate()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("still") is float and is_finite(d.still):
		still = clampf(d.still, -1.0, 1.0)
	for part: String in PARTS:
		if d.get("likes") is Dictionary and d.likes.get(part) is float and is_finite(d.likes[part]):
			likes[part] = clampf(d.likes[part], -1.0, 1.0)
		if d.get("found") is Dictionary and d.found.get(part) is float:
			found[part] = likes[part]


## For the notebook.
func told() -> PackedStringArray:
	var out := PackedStringArray()
	for part: String in found:
		out.append("My %s: %s" % [part, "yes. Always." if likes[part] >= 1.0 else ("yes." if likes[part] > 0.0 else "no.")])
	return out
