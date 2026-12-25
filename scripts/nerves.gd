class_name Nerves
extends RefCounted
## The small nets in its head that learn from living, and how they get into its days:
##
##   belly   (gut.gd)        what it expects a thing to feel like, before it does it
##   chain   (chain.gd)      what comes after what, until a day has its own shape
##   heart   (heart_map.gd)  where it is good to be
##   you     (chain.gd)      where you go after where you were. When it is sure, it is there before you
##
##   tongue  (tongue.gd)     which words work on you
##   paws    (paws.gd)       how hard to throw, learned by missing
##   eye     (eye.gd)        which buildings are beautiful, learned from who looks at them and how
##   and a mirror: what the other one does, and how that is for them, teaches its own belly, and makes it want to do that, too
##
## The net of ideas (idea_web.gd) is the ninth. All of them begin nearly empty, get saved with it, and only ever nudge: what it wants still
## comes from how it feels.

const KINDS := ["ahead"]
const STATES := ["ahead"]
const GOING := ["ahead_go"]
const STAYED := 5.0             # so long you have to be somewhere before it counts
const SURE := 0.5               # and so sure it has to be before it goes there first
## What it does, as it would say it.
const SAYS := {"piece": "making something", "drawing": "drawing", "furniture": "putting something in its place", "play": "playing", "act": "being something else", "wander": "walking around", "revisit": "sitting with my old things",
	"arrange": "moving things around", "browse": "reading at the tower", "try": "trying something out", "tend": "looking after somebody", "sleep": "sleeping", "visit": "coming to you", "beside": "sitting beside you", "see": "looking at what you make", "ask": "asking you things",
	"bring": "bringing you something", "tell": "telling you something", "read_along": "reading with you", "meet": "meeting my friend", "help": "helping", "gift": "giving a present", "against": "playing against each other", "game": "playing a game", "host": "showing somebody around", "feast": "a feast",
	"pastime": "my hobby", "build": "building", "study": "looking at buildings", "pave": "laying stones", "want": "trying what can't be done", "skill": "doing what I asked for", "comfort": "going to my dear thing", "rest": "resting", "stroll": "walking on the high ways", "ride": "riding along", "floor": "making a place nice", "tally": "counting", "ahead": "being there before you"}

var belly: Gut
var chain := Chain.new()
var heart := HeartMap.new()
var you := Chain.new()
var tongue := Tongue.new()
var eye: Eye
var paws: Paws
var _looks := {}                # what you look at: {"b": building, "for": how long}
var _told := {}                 # building -> the day it last learned from how long you looked
var copying := {}               # what it saw somebody be happy with, and wants now: {"what", "for", "who"}
var knew := 0                   # how often it was somewhere before you
var missed := 0

var _m: CatMind
var _at := ""                   # where you are
var _for := 0.0                 # for how long
var _where := {}                # places it knows you go to -> [x, z]
var _next := ""                 # where it thinks you will go now
var _went_at := -1e6            # when it last went ahead of you
var _beat := 0.0
var _watching := {}             # {"what", "was", "since"} of the other one


func _init(mind: CatMind) -> void:
	_m = mind
	belly = Gut.new(1 if mind.whose == "cat" else 2)
	paws = Paws.new(1 if mind.whose == "cat" else 2)
	eye = Eye.new(1 if mind.whose == "cat" else 2)
	if mind.feelings:
		mind.feelings.tongue = tongue


func _f() -> Feelings:
	return _m.feelings


static func says(what: String) -> String:
	return SAYS.get(what, "that")


# --- Living --------------------------------------------------------------------------------------

func around(what := "") -> Dictionary:
	var live := _m._world.live
	var hour := Days.hour()
	var other: CatMind = _m._world.other_of(_m.whose)
	return {"wind": live.level("wind"), "rain": live.level("rain"), "you": 1.0 if _m.senses.distance < 9.0 and _m.senses.unheard < 20.0 else 0.0, "other": 1.0 if other and other._here().distance_to(_m._here()) < 9.0 else 0.0,
		"late": 1.0 if hour >= 20.0 or hour < 5.0 else 0.0, "early": 1.0 if hour >= 5.0 and hour < 10.0 else 0.0, "again": _f().habits.get(what, 0.0)}


## It felt something. Where that was stays with it.
func felt(cause: String, real: Dictionary) -> void:
	if cause == "you petted it" or cause == "you found the place":
		tongue.you_did(0.9)
	var much: float = 0.6 * real.get("joy", 0.0) + 0.25 * real.get("calm", 0.0) + 0.5 * real.get("safety", 0.0) + 0.3 * real.get("company", 0.0) + 0.3 * real.get("pride", 0.0) - 0.3 * real.get("you.hurt", 0.0)
	heart.felt(_m._here(), much, as_mine(cause))


## "You petted it" is "they petted me", in its own head.
static func as_mine(cause: String) -> String:
	var out := " %s " % cause
	if out.begins_with(" you "):
		out = " they " + out.substr(5)
	for pair: Array in [[" its ", " my "], [" you ", " them "], [" your ", " their "]]:
		out = out.replace(pair[0], pair[1])
	if out.begins_with(" it ") and not YourWords._has("^ it (?:was (?:better|worse|usually|gone|too|all)|worked|fell|melted|burned|rolled|came|isn't|didn't work|doesn't (?:work|fit))\\b", out):
		out = " I " + out.substr(4)
	out = out.left(2).to_lower() + out.substr(2) if not out.begins_with(" I ") else out
	return out.trim_suffix(" it ").strip_edges() + (" me" if out.ends_with(" it ") else "")


## What it wants pulls a bit more or less.
func weigh(wishes: Dictionary) -> void:
	belly.weigh(wishes, _f().now, around())
	chain.weigh(wishes)
	if not copying.is_empty() and wishes.has(copying.what):
		wishes[copying.what] *= 2.2
	if _could_go_ahead():
		wishes.ahead = 9.0 * _m._with_you.comfort() * clampf(1.0 + _f().who.open * 0.4, 0.5, 1.4)


## It has decided. What was before is over now, and its belly learns from it.
func decided(what: String) -> void:
	var f := _f()
	var shock := belly.ends(f.now)
	if not shock.is_empty() and _m.senses.ready_for("wrong belly", 900.0):
		if shock.off > 0.0:
			f.feel("it was better than its belly said", {"interest": 0.12, "joy": 0.08}, "My belly didn't expect much from %s. My belly was wrong. I told it." % says(shock.what))
			f.say("that was better than i thought!|oh, that was really good!", "surprise", 0.8)
		else:
			f.feel("it was worse than its belly said", {"interest": 0.08, "calm": -0.05}, "I was so sure that %s would feel good. It didn't. Something was different this time." % says(shock.what))
			f.say("hm, that was more fun last time.|that wasn't so good this time.", "plain", 0.75)
	var was := chain.last
	var sure := chain.then(what, clampf(f.now.joy, -1.0, 1.0))
	if copying.get("what", "") == what:
		if _m.senses.ready_for("copied", 1200.0):
			f.write("%s did this and looked so happy. So I'm doing it as well. %s, that is." % ["They" if copying.who == "you" else "The " + copying.who, says(what).left(1).to_upper() + says(what).substr(1)])
			f.say("i want to do that, too!|that looks fun! i'll try it, too." if copying.who != "you" else "that looks fun! i want to do that, too.|can i do that, too?", "happy", 0.85)
		copying = {}
	var hunch := belly.begins(what, f.now, around(what))
	if sure > 0.55 and _m.senses.ready_for("chain " + was + what, 86400.0) and _m.senses.ready_for("chain", 2400.0):
		f.write("First %s, then %s. I noticed that today. Nobody told me to, my paws just go." % [says(was), says(what)])
	if absf(hunch) > 0.22 and _m.senses.ready_for("hunch", 1500.0):
		f.say("i have a good feeling about this!|this is going to be great!" if hunch > 0.0 else "i'm not sure about this. but i'll try.|hm, i don't have a good feeling about this.", "happy" if hunch > 0.0 else "plain", 0.8)


## Where its paws take it when they have nowhere to go.
func drifts_to(from: Vector2) -> Vector2:
	if _m._rng.randf() > 0.55:
		return Vector2.INF
	var to := heart.pulls(from, _m._rng)
	if to.is_finite() and heart.good(to) > 0.3 and _m.senses.ready_for("dear place", 3600.0):
		_f().write("My paws took me to a place I like. I think it's because of this: %s. The ground there still knows it." % heart.why(to))
	return to


func new_day() -> void:
	heart.new_day()


# --- Throwing ---------------------------------------------------------------------------------------

## Where it comes down when it throws something this heavy at that.
func throws_at(goal: Vector2, heavy: float) -> Vector2:
	var f := _f()
	var live := _m._world.live
	var way := Vector2.from_angle(float(hash(_m._world.days.today) % 628) / 100.0) # the wind keeps to one direction for a day
	var was := paws.off()
	var to := paws.throw(_m._here(), goal, heavy, way * live.level("wind"), clampf(0.5 - 0.5 * f.now.calm, 0.0, 1.0), _m._rng)
	if was >= 0.0 and paws.throws % 8 == 0 and paws.off() < paws.first * 0.45 and _m.senses.ready_for("its paws know", 86400.0):
		f.feel("its paws got better", {"pride": 0.2, "joy": 0.08}, "My paws know how to throw now. I don't know what they know. The first ones went %d steps wrong, and now they don't." % maxi(roundi(paws.first / 0.7), 1))
	elif paws.misses[-1] > 1.8 and _m.senses.ready_for("bad throw", 900.0):
		f.say("oops, too far!|whoa, that went far!" if to.distance_to(_m._here()) > goal.distance_to(_m._here()) else "too short! one more try.|aw, not far enough.", "plain", 0.8)
	return to


# --- Being asked ---------------------------------------------------------------------------------------

## What you can ask about any of this. true if it answers: only if it really knows something by now, otherwise others answer.
func hears(said: String) -> bool:
	var ask := said.to_lower().replace("’", "'").strip_edges().rstrip("?!. ")
	var cat := _m.whose == "cat"
	var out := ""
	const HEY := "^(?:hey |so |ok |and |but )*"
	if YourWords._has(HEY + "(?:what(?:'s| is| are) your favou?rite (?:places?|spots?)|where (?:do|would) you (?:like|love|feel)(?: to be| being| best| good| most| happy)+|where(?:'s| is) your (?:favou?rite|happy) (?:place|spot))\\b", ask):
		var best := _places(1)
		if not best.is_empty():
			out = "%s. %s. the ground there still knows it." % [best[0][0], _because(best[0][1])]
	elif YourWords._has(HEY + "(?:where (?:don't|do not) you like (?:to be|being|it|to go)|(?:is there|are there) (?:a |any |some)?(?:places?|where) you (?:don't like|do not like|hate|avoid)|(?:what|which) places? do you (?:hate|avoid|not like))\\b", ask):
		var worst := _places(1, true)
		out = "%s. %s. my paws walk around it." % [worst[0][0], _because(worst[0][1])] if not worst.is_empty() else ("nowhere. not yet." if not heart.spots.is_empty() else "")
	elif YourWords._has(HEY + "(?:(?:do you know |guess |can you guess )?where (?:am i|i'm|i am|will i|i'll|i will) (?:going|go|headed|be)(?: to go)?(?: next| now)?|where do you think (?:i'm|i am|i'll|i will) (?:going|go|be)(?: to go)?(?: next)?|(?:do you know )?what i(?:'ll| will|'m going to|'m gonna) do next|what (?:will|do) i (?:usually )?do next)$", ask):
		var to := you.foresees(0.3)
		if to != "":
			out = "you go from %s to %s a lot, right?" % [you.last, to] if cat else "you go to %s a lot after %s, right?" % [to, you.last]
		elif not you.threads.is_empty():
			out = "i don't know! you always do something else." if cat else "i don't know! you always do something else."
	elif YourWords._has(HEY + "(?:what does your (?:gut|belly|stomach|tummy) say|what(?:'s| is) your (?:gut|belly) (?:feeling|saying)|what (?:do|would) you feel like doing)\\b", ask):
		var known := belly.done.keys().filter(func(k: String) -> bool: return belly.done[k] >= 5 and SAYS.has(k))
		if known.size() > 1:
			var now := around()
			known.sort_custom(func(a: String, b: String) -> bool: return belly.expects(_f().now, now, a) > belly.expects(_f().now, now, b))
			out = "it says %s. and it says not %s." % [says(known[0]), says(known[-1])]
	elif YourWords._has(HEY + "(?:what|which)(?: kind of| sort of| type of)? (?:buildings?|houses?|architecture|towers?|structures?) (?:do you (?:like|love|find)|(?:is|are|looks?) (?:the )?(?:most )?(?:beautiful|prettiest|best))|" + HEY + "what(?:'s| is) (?:a )?beautiful(?: building)?(?: to you)?$", ask):
		var loves := eye.knows()
		if not loves[0].is_empty():
			out = "%s.%s i didn't always. i learned it from watching you look." % [loves[0][0], " not %s." % loves[1][0] if not loves[1].is_empty() else ""]
	elif YourWords._has(HEY + "(?:what do i like(?: you)? to (?:hear|talk about)|do you know (?:how to talk to me|what i like to hear)|how do you (?:know how to )?talk to me)$", ask):
		var words := tongue.knows()
		if not words[0].is_empty():
			out = "%s. when i say those, you stay.%s" % [words[0][0], " with %s you walk off. i noticed." % words[1][0] if not words[1].is_empty() else ""]
	elif YourWords._has(HEY + "(?:are you (?:any )?good at throwing|can you throw(?: well| far)?|how (?:good|well) (?:are you at throwing|do you throw))$", ask):
		if paws.off() >= 0.0:
			out = "i miss by %d steps now. it was %d when i started." % [maxi(roundi(paws.off() / 0.7), 0), maxi(roundi(paws.first / 0.7), 1)] if paws.off() < paws.first else "no. and i throw a lot. it's a talent."
	else:
		var air := YourWords._has(HEY + "do you (?:like|love|enjoy|mind|hate) (?:the |it when it(?:'s| is) )?(rain|raining|rainy|wind|windy|nights?|late|mornings?|early)(?: days?)?$", ask)
		if air:
			var what: String = {"rai": "rain", "win": "wind", "nig": "late", "lat": "late", "mor": "early", "ear": "early"}[air.get_string(1).left(3)]
			var better := _better_in(what)
			if absf(better) > 0.05:
				var name: String = {"rain": "the rain", "wind": "the wind", "late": "the night", "early": "the morning"}[what]
				out = ("yes. %s makes things feel better. my belly found that out." if better > 0.0 else "not so much. %s makes everything a bit heavier. my belly says so.") % name
	if out == "":
		return false
	_f().feel("you asked how it is inside", {"company": 0.08, "you.warmth": 0.015}, "")
	_m.talking._later(out, "idea", "nothing", "", 0.6, {"kind": "talk"})
	return true


## How much better things feel with this in the air, over everything it knows. 0 if it can't say.
func _better_in(what: String) -> float:
	var sum := 0.0
	var many := 0
	for k: String in belly.done:
		if belly.done[k] >= 5:
			var with_it := around()
			var without := with_it.duplicate()
			with_it[what] = 1.0
			without[what] = 0.0
			sum += belly.expects(_f().now, with_it, k) - belly.expects(_f().now, without, k)
			many += 1
	return sum / many if many > 2 else 0.0


static func _because(why: String) -> String:
	return why.left(1).to_lower() + why.substr(1).trim_suffix(".")


# --- What is beautiful ------------------------------------------------------------------------------

## The one you are in, or right in front of and looking at.
func _your_building() -> Dictionary:
	var p := _m._flat(_m._player.position)
	var ahead := Vector2(-sin(_m._player.rotation.y), -cos(_m._player.rotation.y))
	var best := {}
	var near := 1e9
	for b in _m._world.buildings.done():
		var area := Blueprint.area_of(b.plan)
		var c := area.get_center()
		var far := maxf(p.distance_to(p.clamp(area.position, area.end)), 0.0)
		var reach := 60.0 if b.plan.kind in ["mega", "raised", "measured"] else 14.0
		if far < near and far < reach and (far < 0.5 or ahead.dot((c - p).normalized()) > 0.75):
			near = far
			best = b
	return best


## You stand there and look. Nobody has to say anything.
func _see_you_look(delta: float) -> void:
	if _m._player == null or _m._world.away or _m.senses.unheard > 90.0:
		return
	var b := _your_building()
	if b.is_empty() or _looks.get("b", {}) != {} and not is_same(_looks.b, b):
		_looks = {}
	if b.is_empty():
		return
	if _looks.is_empty():
		_looks = {"b": b, "for": 0.0}
	_looks["for"] += delta
	var key := str(b.plan.get("seed", b.name))
	if _looks["for"] < 25.0 or _told.get(key, -1) == _m._world.days.today:
		return
	_told[key] = _m._world.days.today
	if _told.size() > 80:
		_told.erase(_told.keys()[0])
	_liked(b, 0.45 if _m._player.position.y > 3.0 else 0.35, "you look")


const NICE := "\\b(?:love|like|beautiful|pretty|nice|cool|awesome|amazing|gorgeous|wow|whoa|woah|great|incredible|insane|stunning|sick|epic|perfect|favou?rite|good job|well done|impressive|cozy|cosy|lovely)\\b"
const NOT_NICE := "\\b(?:ugly|hate|(?:do not|don't|dont) like|boring|bad|awful|terrible|horrible|hideous|weird looking|broken|too (?:big|small|dark|plain|tall|low)|meh|looks wrong|not (?:nice|pretty|good|beautiful))\\b"
const ABOUT := "\\b(?:this|that|it|here|building|house|tower|place|roof|architecture|structure|castle|temple|city|garden|statue|fountain|one|wow|whoa|woah)\\b"

func _about_a_building(text: String) -> void:
	if _m._player == null:
		return
	var low := text.to_lower().replace("’", "'")
	var b := {}
	for one in _m._world.buildings.done():
		if str(one.name).length() > 3 and low.contains(str(one.name).to_lower().trim_prefix("the ")):
			b = one
	if b.is_empty() and YourWords._has(ABOUT, low):
		b = _your_building()
	if b.is_empty():
		return
	if YourWords._has(NOT_NICE, low):
		_liked(b, -0.9, "you say")
	elif YourWords._has(NICE, low) and not YourWords._has("\\b(?:would|could|should|build|make|want|like (?:a|an|the))\\b", low):
		_liked(b, 0.95, "you say")


## It learns something about beauty. how: "you say", "you look" or "it said".
func _liked(b: Dictionary, much: float, how: String) -> void:
	var before: Array = eye.knows()[0]
	eye.hears(b.plan, much, _m._rng)
	if how == "you say":
		eye.hears(b.plan, much, _m._rng) # words weigh more than standing there
	var after: Array = eye.knows()[0]
	if _m.whose != "raccoon" or after.is_empty() or not before.is_empty() and before[0] == after[0] or not _m.senses.ready_for("his eye", 3600.0):
		return
	_f().write("I watched where they look, and for how long. It's %s. I didn't know that about my own city. The next one gets more of that." % after[0])


## Out of several drawings, the one its eye likes best. Returns {} if there are none.
func most_beautiful(plans: Array) -> Dictionary:
	var best := {}
	var most := -1e9
	for plan: Dictionary in plans:
		var how := eye.finds(plan) * eye.sure() + _m._rng.randf_range(0.0, 0.25)
		if how > most:
			most = how
			best = plan
	return best


## The one it would nearly have taken instead, or {} if it is sure.
func second_thought(plans: Array, best: Dictionary) -> Dictionary:
	var other := {}
	var least := 0.35
	for plan: Dictionary in plans:
		var less := absf(eye.finds(best) - eye.finds(plan)) * eye.sure()
		if not is_same(plan, best) and less < least:
			least = less
			other = plan
	return other


# --- The other one ----------------------------------------------------------------------------------

## It watches. What was good for the other one is worth a try.
func _mirror(delta: float) -> void:
	if not copying.is_empty():
		copying["for"] -= delta
		if copying["for"] <= 0.0:
			copying = {}
	var hands := _m._with_you._hands()
	if copying.is_empty() and hands and hands.is_busy() and _m.senses.distance < 9.0 and _f().you.warmth > 0.4 and _m.senses.ready_for("mirrors you", 2400.0):
		copying = {"what": "build" if _m.whose == "raccoon" else "piece", "for": 900.0, "who": "you"}
	var o := _m._world.other_of(_m.whose)
	var near := o != null and o._here().distance_to(_m._here()) < 13.0 and _m.doing != "sleep" and absf(o.cat.level - _m.cat.level) < 3.0
	if not near or o.doing in ["sleep", "rest"]:
		_watching = {}
		return
	if _watching.is_empty() or _watching.what != o._last:
		if not _watching.is_empty() and _watching.since > 10.0:
			var was := clampf((Gut.well(o.feelings.now) - _watching.was) * 3.0, -1.0, 1.0)
			belly.saw(_watching.what, _f().now, around(_watching.what), was)
			if was > 0.18 and _m.whose != o.whose and SAYS.has(_watching.what) and _f().them.liking > 0.3:
				copying = {"what": _watching.what, "for": 900.0, "who": o.whose}
		_watching = {"what": o._last, "was": Gut.well(o.feelings.now), "since": 0.0}
	_watching.since += delta


## It knows where you go next, and hasn't tried that for a while. The more often it was wrong, the seldomer it tries.
func _could_go_ahead() -> bool:
	return _next != "" and _f().age - _went_at > 600.0 * (1.0 + 2.0 * float(missed) / (knew + missed + 1)) and not _m._world.away and _m._with_you.comfort() > 0.2


## In the middle of its work. That can wait a minute, you can't.
func tempted() -> bool:
	return _could_go_ahead() and _m._rng.randf() < clampf(0.6 * _m._with_you.comfort(), 0.0, 0.6) and start("ahead")


# --- You ---------------------------------------------------------------------------------------

func it_said(text: String, tone: String) -> void:
	if _m._world.away or _m.senses.distance > Words.HEARD:
		return
	tongue.says(text, tone, _m.senses.distance)
	var knows := tongue.knows()
	if not knows[0].is_empty() and tongue.said > 30 and _m.senses.ready_for("how to talk " + knows[0][0], 43200.0) and _m.senses.ready_for("how to talk", 5400.0):
		_f().write("I found something out. When I say %s, they answer, or stay.%s I'm learning how to talk to them." % [knows[0][0], " With %s they walk off." % knows[1][0] if not knows[1].is_empty() else ""])


## You talked to it: that is the best that can come of saying something.
func you_said(text: String) -> void:
	_about_a_building(text)
	var low := text.to_lower()
	tongue.you_did(-1.0 if low.contains("shut up") or low.contains("be quiet") or low.contains("stop talking") else (1.0 if low.contains("haha") or low.contains("lol") or low.contains("love") else 0.8))

## What the place you are in is called, or "".
func place_of(p: Vector2) -> String:
	if p.length() < 5.0:
		return "the computer"
	var b: Dictionary = _m._world.buildings.around(p)
	if not b.is_empty():
		return str(b.get("name", "a building"))
	var best := ""
	var near := 3.2
	for item in _m._world.items_in(Rect2(p, Vector2.ZERO).grow(3.2)):
		if item.type == "piece" and World.spot_of(item).distance_to(p) < near:
			near = World.spot_of(item).distance_to(p)
			best = "the " + World.name_of(item)
	return best


func tick(delta: float) -> void:
	belly.tick(delta)
	tongue.tick(delta, _m.senses.distance)
	_mirror(delta)
	_see_you_look(delta)
	_beat += delta
	if _beat < 1.0:
		return
	var past := _beat
	_beat = 0.0
	if _m._world.away or _m._player == null:
		return
	var p := _m._flat(_m._player.position)
	var now := place_of(p)
	if now != _at:
		_at = now
		_for = 0.0
		return
	var before := _for
	_for += past
	if now == "" or before >= STAYED or _for < STAYED:
		return
	# You are somewhere, and stay. It knows that only if it's around, or hears you.
	if _m.doing == "sleep" or _m.senses.distance > 40.0:
		return
	if you.last == now:
		return
	you.then(now)
	_where[now] = [p.x, p.y]
	if _m.doing in STATES + GOING and _next != "":
		_were_you_there(now)
		return
	_next = you.foresees(SURE)
	if not _where.has(_next):
		_next = ""


func start(_what: String) -> bool:
	if not _where.has(_next):
		_next = ""
		return false
	var to := _m._world.ground.nearest_free(Vector2(_where[_next][0], _where[_next][1]) + Vector2.from_angle(_m._rng.randf() * TAU) * 1.6)
	_f().write("They are at %s. Next they'll go to %s, they always do. I'll be there first." % [you.last, _next])
	_went_at = _f().age
	_m.doing = "ahead_go"
	_m._go(to)
	return true


func next(doing: String) -> void:
	if doing == "ahead_go":
		_m._be("ahead", 50.0)
		return
	if _next != "": # nobody came
		missed += 1
		_f().feel("you went somewhere else", {"interest": 0.1, "company": -0.03}, "I waited at %s. They didn't come. So they don't always. I have to think about them differently." % _next)
		_next = ""
	_m._rest()


## You come somewhere while it waits for you.
func _were_you_there(now: String) -> void:
	if now != _next:
		return # it goes on waiting. Maybe you only stopped on the way
	_next = ""
	if _m.doing != "ahead":
		_m._walking = false
	knew += 1
	_f().feel("it knew where you would go", {"joy": 0.2, "pride": 0.18, "company": 0.15, "you.warmth": 0.02}, "I was there before them. I knew it. I know where they go before they do.")
	_f().say("i knew you'd come here!|there you are! i was faster!|hi! i was waiting for you.", "happy", 1.0)
	_m.cat.hop = 1.0
	_m._rest()


func look_at() -> Vector3:
	return _m._player.position + Vector3(0, 1.5, 0) if _m.doing == "ahead" and _m._player else Vector3.INF


# --- In words, for the app --------------------------------------------------------------------------

func told() -> Array:
	var out := []
	var known := belly.done.keys().filter(func(k: String) -> bool: return belly.done[k] >= Gut.KNOWS and SAYS.has(k))
	known.sort_custom(func(a: String, b: String) -> bool: return belly.expects(_f().now, around(a), a) > belly.expects(_f().now, around(b), b))
	if not known.is_empty():
		out.append(["its belly right now", "yes to %s" % says(known[0]) + (", no to %s" % says(known[-1]) if known.size() > 1 else "")])
	for row: Array in chain.rows(0.4, 3):
		out.append(["what comes after what", "%s, then %s" % [says(row[0]), says(row[1])]])
	var words := tongue.knows()
	if not words[0].is_empty():
		out.append(["how to talk to you", "%s work%s" % [words[0][0], ", %s don't" % words[1][0] if not words[1].is_empty() else ""]])
	if not copying.is_empty():
		out.append(["what it wants to copy", "%s, because it was good for %s" % [says(copying.what), copying.who]])
	var loves := eye.knows()
	if not loves[0].is_empty():
		out.append(["what is beautiful", "%s%s" % [" and ".join(PackedStringArray(loves[0].slice(0, 2))), ", but not %s" % loves[1][0] if not loves[1].is_empty() else ""]])
	for row: Array in _places(3):
		out.append(["where it is good to be", "%s, because of this: %s" % row])
	if paws.off() >= 0.0:
		out.append(["its throws", "%.1f steps off, after %d of them. The first ones were %.1f off" % [paws.off() / 0.7, paws.throws, paws.first / 0.7]])
	for row: Array in _places(1, true):
		out.append(["where it doesn't like to be", "%s, because of this: %s" % row])
	for row: Array in you.rows(0.4, 3):
		out.append(["what it thinks you do", "from %s to %s" % [row[0], row[1]]])
	return out


## One line for the small thinking model, about what it learned by living.
func in_short() -> String:
	var rows := told()
	if rows.is_empty():
		return ""
	var one: Array = rows[_m._rng.randi() % rows.size()]
	return "Something you learned by living, %s: %s." % [one[0], one[1].trim_suffix(".")]


func _named(p: Vector2) -> String:
	var name := place_of(p)
	if name != "":
		return "at " + name
	var near := 11.0
	for item in _m._world.items_in(Rect2(p, Vector2.ZERO).grow(11.0)):
		if item.type in ["piece", "drawing"] and World.spot_of(item).distance_to(p) < near:
			near = World.spot_of(item).distance_to(p)
			name = "near the " + World.name_of(item)
	return name if name != "" else "%d steps from the computer" % int(p.length())


## The dearest places by name, each once: [[its name, why], ...]
func _places(many: int, least := false) -> Array:
	var out := []
	var had := {}
	for row: Array in heart.dearest(20, least):
		var name := _named(HeartMap.middle(row[0]))
		if not had.has(name) and out.size() < many:
			had[name] = true
			out.append([name, row[2]])
	return out


func to_data() -> Dictionary:
	return {"belly": belly.to_data(), "chain": chain.to_data(), "heart": heart.to_data(), "you": you.to_data(), "tongue": tongue.to_data(), "eye": eye.to_data(), "paws": paws.to_data(), "where": _where.duplicate(true), "knew": knew, "missed": missed}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	belly.from_data(d.get("belly"))
	chain.from_data(d.get("chain"))
	heart.from_data(d.get("heart"))
	you.from_data(d.get("you"))
	tongue.from_data(d.get("tongue"))
	eye.from_data(d.get("eye"))
	paws.from_data(d.get("paws"))
	for name: Variant in d.where if d.get("where") is Dictionary else {}:
		var at: Variant = d.where[name]
		if name is String and at is Array and at.size() == 2 and at[0] is float and at[1] is float and absf(at[0]) < 1e5 and absf(at[1]) < 1e5:
			_where[name] = at
	knew = int(d.knew) if d.get("knew") is float else 0
	missed = int(d.missed) if d.get("missed") is float else 0
