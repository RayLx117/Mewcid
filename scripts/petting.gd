class_name Petting
extends RefCounted
## A hand on its fur. They love that, whoever they are. Every one of them has a place it melts at, places that are just
## nice and places where it tickles, and likes a hand that strokes or one that just lies there. You see it: it purrs,
## leans in, giggles, and when you stop it isn't sure that you're done. Even if it's cross with you, a hand helps.

const PARTS := ["left ear", "right ear", "head", "chin", "back", "side", "belly", "tail", "paws"]
const TENDS := {
	"cat": {"left ear": 0.35, "right ear": 0.35, "head": 0.4, "chin": 0.55, "back": 0.3, "side": 0.0, "belly": -0.6, "tail": -0.5, "paws": -0.45},
	"raccoon": {"left ear": 0.1, "right ear": 0.1, "head": 0.25, "chin": 0.2, "back": 0.45, "side": 0.35, "belly": -0.2, "tail": -0.6, "paws": 0.6},
}
const AT_REST := ["rest", "ponder", "visit", "revisit"]
const LETS_GO := 1.6           # seconds without a hand, then it's over

var likes := {}                # part -> 0 to 1: how nice that is. Below 0 it tickles, up to -1
var still := 0.0               # 1: just leave your hand there. -1: keep it moving
var found := {}                # parts you have touched so far, and how that was
var good := 0.0                # how it is right now
var full := 0.0                # 1: it has melted
var seconds := 0.0             # this time

var _m: CatMind
var _part := ""
var _since := 99.0
var _nice := 0.0
var _tickled := 0.0
var _busy := 0.0
var _melted := false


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


## How glad it is about a hand right now, 0 to 1 and more. Never no.
func welcome() -> float:
	var y := _f().you
	return maxf(0.45 + 0.6 * y.warmth + 0.3 * y.trust + 0.2 * _f().now.calm - 0.4 * _m.sharing.mad, 0.1)


## Seconds until it has melted, on a day like today.
func patience() -> float:
	return maxf(14.0 - 5.0 * _f().you.warmth + 6.0 * _f().now.interest, 7.0)


func tickles(part: String) -> bool:
	return likes.get(part, 0.0) < 0.0


## How a hand feels there. speed: metres a second over its fur. Always good, but some of it is much better.
func feels(part: String, speed: float) -> float:
	var like: float = likes.get(part, 0.3)
	var way := 0.0
	if speed < 0.05:
		way = 0.6 + 0.4 * still
	elif speed < 1.0:
		way = 0.8 - 0.2 * still
	else:
		way = 0.5 # that's rubbing. Also a thing
	return lerpf(0.22, 1.0, absf(like) if like >= 0.0 else 0.35) * maxf(way, 0.3)


## Your hand is on it. Called every frame it is.
func touch(part: String, speed: float, delta: float) -> void:
	_since = 0.0
	if _m.doing == "sleep":
		_in_its_sleep(part, speed, delta)
		return
	if not is_on():
		if not _m.is_free_for_you():
			_while_busy(delta)
			return
		_begin()
	_part = part
	seconds += delta
	good = lerpf(good, feels(part, speed), 1.0 - exp(-3.0 * delta))
	_nice += good * delta
	full = minf(full + delta * (0.6 + good) / patience(), 1.0)
	_m.sharing.mad = maxf(_m.sharing.mad - 0.05 * delta, 0.0)
	_find_out(part, speed, delta)


func _begin() -> void:
	_m._stand_still()
	_m.thought.forget()
	_m.cat.pose = Vector4(0, 0, 0, 0.09)
	_m.cat.wonder = 0.0
	_m._be("petted", 5.0)
	seconds = 0.0
	good = 0.0
	_nice = 0.0
	_tickled = 0.0
	_melted = false
	if _m.sharing.mad > 0.3:
		_f().say("i'm still mad. don't stop.|i'm not looking at you. a bit to the left." if _m.whose == "cat" else "this doesn't change anything. keep going.|i'm mad. my fur isn't.", "plain", 1.0)


## The first time you find out about a place, it lets you know.
func _find_out(part: String, speed: float, delta: float) -> void:
	var like: float = likes[part]
	var cat := _m.whose == "cat"
	if like < 0.0:
		_tickled += delta * (1.0 if speed > 0.05 else 0.4)
		if _tickled > 1.6:
			_tickled = -4.0
			_m.cat.hop = 0.5
			if not found.has(part) or _m.senses.ready_for("tickled", 30.0):
				_f().say("that tickles!|hihi. not there. okay, there." if cat else "hehe. stop. don't stop.|that tickles! do it again.", "happy", 1.0)
			_f().feel("you tickled its %s" % part, {"joy": 0.14, "company": 0.08}, "" if found.has(part) else "My %s is ticklish. I didn't know. Now %s knows, too." % [part, _f().your_name()])
			found[part] = like
	elif like > 0.3 and not found.has(part) and seconds > 2.0:
		found[part] = like
		if like >= 1.0:
			_f().say("there.|yes. that's the place." if cat else "oh. there. that's the spot.|how did you know?", "happy", 1.0)
			_f().feel("you found the place", {"joy": 0.3, "company": 0.25, "you.warmth": 0.06, "you.trust": 0.03}, "%s found the place. My %s. Nobody ever found it before." % [Senses._first(_f().your_name()), part])


func _in_its_sleep(part: String, speed: float, delta: float) -> void:
	good = lerpf(good, feels(part, speed), 1.0 - exp(-3.0 * delta))
	if _m.senses.ready_for("petted asleep", 600.0):
		_f().feel("a hand in its sleep", {"calm": 0.12, "safety": 0.12, "you.warmth": 0.03, "you.trust": 0.01}, "Something warm was in my dream. It smelled like %s." % _f().your_name())


## Its paws are full, and it goes on with what it does. But it notices.
func _while_busy(delta: float) -> void:
	good = lerpf(good, 0.35, 1.0 - exp(-2.0 * delta))
	_busy += delta
	if _busy > 1.6 and _m.senses.ready_for("hand at work", 60.0):
		_busy = 0.0
		_m.cat.hop = 0.3
		_f().say("mm. i'm working. you can stay.|that's nice. look, i'm almost done." if _m.whose == "cat" else "mind the paws. the back is free.|good for the work, that.", "happy", 1.0)
		_f().feel("a hand while it was busy", {"calm": 0.08, "company": 0.12, "joy": 0.05, "you.warmth": 0.02}, "")


## With every step of its mind, hand or no hand.
func tick(delta: float) -> void:
	_since += delta
	if not is_on():
		if _since > 1.0:
			good = 0.0
			_busy = 0.0
			full = maxf(full - delta / 60.0, 0.0)
		_m.cat.purr = move_toward(_m.cat.purr, clampf(good * 1.2, 0.0, 0.7) if _since < 1.0 else 0.0, delta * 0.7)
		return
	_m._timer = 5.0
	_m.looks_at_you = 2.0
	_m.cat.purr = move_toward(_m.cat.purr, clampf(0.35 + good, 0.0, 1.0) if _since < 0.5 else 0.0, delta * 0.7)
	if _m.whose == "raccoon":
		_m.cat.paw = 1.0 if _part == "paws" and good > 0.2 else 0.0 # then he holds your hand
	if full >= 1.0 and not _melted:
		_melts()
	elif _since > LETS_GO:
		_over()


## It has forgotten everything else.
func _melts() -> void:
	_melted = true
	_m.cat.pose = Vector4(-0.05, 0, 0, 0.16)
	if _m.senses.ready_for("melted", 90.0):
		_f().say("i'm a puddle now.|mmmm.|i forgot what i was doing. it's good." if _m.whose == "cat" else "i have no bones anymore.|okay. i live here now. under this hand.|best. visitor.", "happy", 1.0)
		_f().feel("it melted under your hand", {"joy": 0.2, "calm": 0.3, "you.warmth": 0.03, "you.trust": 0.02}, "For a while there was only %s's hand and me. I would like to have that again." % _f().your_name() if _m.senses.ready_for("wrote about melting", 900.0) else "")


func _end() -> void:
	_m.cat.nuzzle = Vector3.INF
	_m.cat.pose = Vector4.ZERO
	_m.cat.paw = 0.0


## You stopped by yourself.
func _over() -> void:
	_end()
	var who := _f().your_name()
	if _nice > 0.12: # any real stroke counts, also one it only half likes
		var much := clampf(_nice / 6.0, 0.3, 1.0)
		var note := "%s petted me. I stayed.|A hand on my %s. I would do that every day.|%s has a warm hand." % [Senses._first(who), _part, Senses._first(who)]
		_f().feel("you petted it", {"calm": 0.3 * much, "company": 0.35 * much, "joy": 0.2 * much, "safety": 0.12, "you.warmth": 0.06 * much, "you.trust": 0.035 * much, "you.hurt": -0.12 * much, "you.gratitude": 0.12 * much, "you.missing": -0.4}, note if _m.senses.ready_for("wrote about petting", 240.0) else "")
		if _m.whose == "raccoon" and _part == "paws" and _m.senses.ready_for("held hands", 900.0):
			_f().say("you have big paws.|warm paw.", "happy", 1.0)
		elif _m.senses.ready_for("more petting", 45.0):
			_f().say("already?|you can come back. any time.|thank you. that was good." if _m.whose == "cat" else "that's it? one more. for luck.|same time tomorrow?|i'd pay for that. almost.", "happy", 1.0)
			if _m._rng.randf() < 0.6: # and then it goes where you go, for a bit
				_m.deeds.following = maxf(_m.deeds.following, 14.0)
	_m._rest()


## Something it might say while it sits with you, if it trusts you.
func invitation() -> String:
	if _m.feelings.talks > 0.0 or _m.talking.is_busy(): # not in the middle of a talk
		return ""
	if full > 0.3 or welcome() < 0.5 or not _m.senses.ready_for("invitation", 300.0):
		return ""
	return ("you could pet me. the %s, if you want.|i thought of your hands. and of my %s." if _m.whose == "cat" else ("my %s itch. just saying.|the" if favorite().ends_with("s") else "my %s itches. just saying.|the") + " %s. go on. you know you want to.") % [favorite(), favorite()] if favorite() != "tail" else "you may touch the tail. only you."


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
		out.append("My %s: %s" % [part, "yes. Always." if likes[part] >= 1.0 else ("yes." if likes[part] > 0.0 else "that tickles.")])
	return out
