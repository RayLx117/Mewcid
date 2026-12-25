class_name Deeds
extends RefCounted
## What one of them can do because of something you said. The words can be anything; what may come of them is a list that is
## made anew every time from what there is: its plans and yours, what stands around, what it has learned.
##
## Whoever understands you (the words it knows, the small model or a bigger one, see talking.gd) names a deed from it,
## what it is about and how. weigh() finds what is meant and whether it can be done, before anything is promised; do()
## remembers it, and it happens as soon as its paws are free.

const ALL := {
	"nothing": "only talk",
	"come": "go to them",
	"follow": "walk along with them for a while",
	"stay": "stop walking after them, wait here",
	"leave": "go away from them",
	"play": "start a game with them",
	"sleep": "go to bed",
	"look": "come and look at what they hold or want to show you",
	"make": "sculpt it from blocks (about: the thing, how: color, size)",
	"draw": "paint it (about: the thing)",
	"act": "pretend to be it (about: the thing)",
	"build": "a building, room or garden (about: what for and which kind, how: the way it should be)",
	"look up": "find out about it on the computer (about)",
	"channel": "watch what somebody on YouTube makes (about: the name of the channel or person)",
	"change": "do one of the plans or things differently (about: which one, how: what should be different)",
	"cancel": "drop one of the plans (about: which one)",
	"first": "do one of the plans before everything else (about: which one)",
	"apart": "take something apart (about: which one)",
	"bring": "carry a thing to them (about: the thing)",
	"move": "carry a thing somewhere else (about: which one, how: where, like: next to the tree, on the shelf, here, to the left)",
	"turn": "turn a thing around (about: which one)",
	"name": "give a thing a name of its own (about: which one, how: the name, or empty if you should find one)",
	"lead": "walk ahead and show them a thing or a building (about: which one)",
	"try": "do one of the things you have learned (about: which one)",
	"wish": "ask the creator up there for something nobody can do here yet (about: doing what)",
	"tell": "pass it on to the other one (about: what they should do)",
	"remember": "keep something they told you (about: what)",
}
## What it may do on its own if you only talk about something. Everything else has to be asked for.
const FREELY := ["make", "draw", "act", "look up", "come", "look", "lead", "bring", "try", "play", "remember"]
const GOING := ["lead_go", "follow_go", "show_go"]
const STATES := ["lead", "follow", "show"]
const NEEDS_PAWS := ["come", "follow", "leave", "play", "sleep", "look", "bring", "lead", "try", "apart", "move", "turn"]
const WAITS := 90.0             # seconds something can wait until its paws are free
const FOLLOWS := 150.0
const SURE_FOR := 70.0          # seconds a question of its own stays open
const NOT_NAMES := ["color", "colour", "colors", "size", "shape", "plan", "plans", "order", "project", "idea", "stuff", "bit", "instead", "first", "different", "differently", "change", "told", "said", "asked", "building", "built", "drawing", "wanted", "actually", "hey", "well", "also", "should", "important", "new", "old", "big", "small", "sculpture", "picture"]
const IT := "\\b(?:it|this|that|them|those|one)\\b"
const ONE := "(?:it|that|this|them|(?:the|your|my|that|this) [a-z' -]{2,28}?)"
const POLITE := "^(?:(?:hey|hi|oh|ok|okay|so|and|now|then|well|um|uh|cat|kitty|raccoon|please|can you|could you|would you|will you|i want you to|i need you to|i'?d like you to|you should|you can|let'?s|just|maybe|actually|also)[, ]+)*"

static var _alter := ""

var following := 0.0
var names_ahead := {}           # what you want something to be called that isn't made yet
var places_ahead := {}          # where you want something that isn't made yet: {thing: {"how", "at"}}
var latest := {}                # what you two agreed on last: {"about", "what"}
var open := {}                  # it asked you whether, which or how: {"what", "about", "how", "many", "needs", "until"}
var done_for_you := 0

var _m: CatMind
var _next: Array[Dictionary] = []   # what it said yes to and still has no paws for
var _lead := {}
var _again := 0.0


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


func _world() -> World:
	return _m._world


# --- Hearing an order in it ----------------------------------------------------------------

static func _hit(pattern: String, said: String) -> RegExMatch:
	return YourWords._has(pattern, said)


## A sentence can hold more than one thing: "come here and tell the raccoon to build a tower. oh, and forget the whale".
static func clauses(said: String) -> PackedStringArray:
	var out := PackedStringArray()
	for part in RegEx.create_from_string("(?<=[a-z])(?<!\\byou)(?<!\\bdid)(?<!\\bi)(?<!\\bto)(?<!\\bhe)(?<!\\bnot)(?<!\\bwe)(?<!\\bcat)(?<!\\braccoon)(?<!\\bnever)(?<!n't)(?<!\\bplease)(?<!\\bjust) (?=(?:get rid of|can you|could you|please|make it|move it|put it|turn it|paint it|change it|take it|give it|call it|name it) (?!to\\b))|[.!?;]+\\s*|,? (?:and )?then |, (?:and |but )?|\\band (?=(?:also |please )?(?:come|follow|tell|build|make|draw|forget|cancel|look|bring|show|go|stop|take|change|paint|do|play|put|move|name|call|turn|give|i )\\b)").sub(said, "\n", true).split("\n", false):
		if part.strip_edges() != "":
			out.append(part.strip_edges())
	return out


## An order you gave, as {"what", "about", "how"}, or {}. said: small letters.
func hears(said: String) -> Dictionary:
	said = said.strip_edges()
	var bare := said.rstrip("?!., ")
	if _hit("\\b(?:can|could|may|let|want to|wanna|gonna|going to|have to|gotta|will|i'll|need to) (?:i |me |us |we )?(?:to )?show (?:you|ya|u)\\b|\\b(?:have|got|made|brought|found) something (?:for you|to show)\\b|\\b(?:got|made|brought|found) you (?:something|a (?:present|gift|surprise))\\b|\\b(?:wanna|want to) see (?:something|this|what)\\b|\\bguess what i(?:'ve)? (?:have|got|made|found|brought)\\b|^(?:hey |ok |look,? |here,? |wait,? )*(?:look (?:at )?what i(?:'ve| just)? (?:made|found|have|got|built|brought|drew|did)|(?:it's|its|this is|that's|these are|i made (?:this|it|something)|i built (?:this|it)|here is a (?:gift|present)|here's a (?:gift|present)) (?:all |just )?for (?:you|u|ya))$", said.rstrip("?!., ")):
		return {"what": "look", "about": "", "how": ""}
	if _hit(POLITE + "(?:look(?: here| at (?:this|that|what i).*)?|check (?:this|that|it) out|see this|what do you think(?: (?:of|about) (?:this|that|it)(?: one)?)?|do you (?:like|know) (?:this|that)(?: one| thing)?|what(?:'s| is) (?:this|that)(?: thing)?|do you know what (?:this|that|it) is)$", bare):
		return {"what": "look", "about": "", "how": "this"}
	var channel := hears_a_channel(said)
	if channel != "":
		return {"what": "channel", "about": channel, "how": "" if _hit("\\bchannels?\\b|youtuber|'s? |\\b(?:by|from) ", said) else "or anything"}
	var hit := _hit("\\btell (?:the |your )?(?:cat|raccoon|other one|other|friend|buddy|him|her|them) (?:(?:to|that|about) )?(.{3,})$", said)
	if hit:
		return {"what": "tell", "about": hit.get_string(1).rstrip("?!., "), "how": ""}
	var more := _hit("^(?:and |but |oh |also |maybe |ok |yes |no )*(?:it (?:should|could|has to|needs to) (?:have|be|stand) )?((?:with|without) (?:an? |some |lots of |many |two |three |four |big |more |no )*[a-z][a-z' -]{2,40}|(?:next to|near|by|beside|behind|in front of|on top of) (?:the |my |your |that )?[a-z][a-z' -]{2,30}|an? (?:[a-z]+ ){0,2}(?:roof|window|door|garden|balcony|tower|chimney|stairs|floor|dome|porch|wall)s?)$", bare)
	if more and _m.talking.now.is_open() and not latest.is_empty() and latest.get("about", "") != "" and _m.refer.now_it().trim_prefix("the ") in ["", str(latest.about).trim_prefix("the ")]:
		return {"what": "change", "about": latest.about, "how": more.get_string(1)}
	var ordered := _m.refer.waited_for()
	if more and not ordered.is_empty():
		return {"what": "change", "about": ordered.about, "how": more.get_string(1)}
	var with_it := _m.refer.orders(said)
	if not with_it.is_empty():
		return with_it
	if _hit("^(?:so |and |but |hey |wait )*(?:why|how come|did you|did he|did it|who|when did|where did|how did)\\b", said): # that's asked, not ordered
		return {}
	hit = _hit("\\b(?:forget(?: about)?|never ?mind|cancel|stop (?:building|making|drawing|painting|working on|sculpting)|(?:you )?don'?t (?:have to |need to |want you to )?(?:build|make|draw|paint|finish|sculpt)|scrap|no need (?:for|to (?:build|make|draw)))\\b ?(.*)$", said)
	if hit and not _hit("\\bfun\\b|\\bto\\b|\\bforget (?:me|you|that i)\\b", said):
		var which_one := hit.get_string(1).rstrip("?!., ")
		if not which(said, plans()).is_empty() or (which_one == "" or _hit("^(?:it|that|this|them)\\b", which_one)) and not _of_late().is_empty():
			return {"what": "cancel", "about": which_one, "how": ""}
	hit = _hit(POLITE + "(?:take apart|tear down|destroy|remove|get rid of|demolish|knock down|dismantle|delete|trash|bin|throw away|throw out|toss out|smash|break|blow up|burn|burn down|crush|(?:toss|throw|put)(?= .* (?:away|out|in the (?:trash|bin|garbage))$)) (?!up\\b|in\\b|down\\b)(.{2,}?)(?: away| out| in the (?:trash|bin|garbage))?$", said)
	if hit and not _hit("\\b(?:it|that|this) from (?:my|the|your|our) (?:bill|account|list|order|tab)\\b", said):
		return {"what": "apart", "about": RegEx.create_from_string(" and (?!the |that |this |both )[a-z]+ .*$").sub(hit.get_string(1), "").rstrip("?!., "), "how": ""}
	hit = _hit("\\b(?:do|build|make|finish|draw) (.{2,40}?) first\\b|\\b(.{2,40}?) (?:is|are) (?:way |much )?more important\\b|\\bprioriti[sz]e (.{2,40})|\\bhurry(?: up)? with (.{2,40})", said)
	if hit:
		var about := hit.get_string(1) + hit.get_string(2) + hit.get_string(3) + hit.get_string(4)
		if not which(about, plans()).is_empty():
			return {"what": "first", "about": about.rstrip("?!., "), "how": ""}
	if _hit("\\bfollow me\\b|\\bcome with me\\b|\\bwalk with me\\b|\\bstay (?:with|close to|near|by) me\\b|\\blet'?s go(?: for a walk)?$", bare):
		return {"what": "follow", "about": "", "how": ""}
	if _hit(POLITE + "(?:stay|wait|stop|sit|sit (?:down|here|there|still)|lie down|stay put|stay (?:right |over )?(?:here|there)|wait (?:here|there)|don'?t move|stop (?:it|that|following(?: me)?)|hold on|don'?t follow me)$", bare):
		return {"what": "stay", "about": "", "how": ""}
	hit = _hit("\\b(?:can i see|could i see|i (?:want|wanna|would like|need) (?:to )?(?:go )?see|let me see|let's (?:go )?see|show me|take me to|lead me to|where(?:'s| is| are| did you (?:put|build|hang))) (?:where )?(.{3,})$", said)
	if hit and not _hit("\\bhow to\\b|\\bwhere are you\\b", said):
		var about := hit.get_string(1).rstrip("?!., ")
		if not _place_of(about).is_empty():
			return {"what": "lead", "about": about, "how": ""}
	hit = _hit("\\b(?:bring|fetch|get|give|hand|pass) (?:me|us) (.{3,})$|\\bcan i have (?:the|your|that) (.{3,})$", said)
	if hit:
		var about := (hit.get_string(1) + hit.get_string(2)).rstrip("?!., ")
		if not find_thing(about).is_empty() or _hit("^(?:the|that|this|your) ", about) and Kinds.is_a_thing(_names_in(about)[-1] if not _names_in(about).is_empty() else ""):
			return {"what": "bring", "about": about, "how": ""}
	hit = _hit("\\b(?:can|could|will) you (?:learn|figure out|find out) (?:how )?to (.{3,60})$|\\b(?:i wish|if only) (?:you|we) could (.{3,60})$|" + POLITE + "learn (?:how )?to (.{3,60})$|(?:^|\\byou )(?:please )?ask (?:the creator|for|up there) (?:to |for |if )?(.{3,60})$", bare)
	if hit:
		return {"what": "wish", "about": hit.get_string(1) + hit.get_string(2) + hit.get_string(3) + hit.get_string(4), "how": ""}
	var able := _learned(said)
	if able != "" and _hit(POLITE + "(?:do|try|show me|go|let'?s|again|" + _safe(_all().about(able).doing.get_slice(" ", 0)) + ")\\b", said):
		return {"what": "try", "about": _all().about(able).doing, "how": ""}
	hit = _hit("\\bremember (?:that |this[:,]? )(.{4,})$|\\bdon'?t forget (?:that |this[:,]? )?((?:i|my|we|you|the) .{4,})$", said)
	if hit:
		return {"what": "remember", "about": (hit.get_string(1) + hit.get_string(2)).rstrip("?!., "), "how": ""}
	return _hears_a_change(said)


## You tell it about somebody on YouTube: "watch some videos by veritasium", "my favorite youtuber is ...". The name, or "".
static func hears_a_channel(said: String) -> String:
	said = said.strip_edges().rstrip("?!., ")
	const NAME := "([\\p{L}\\p{N}@][\\p{L}\\p{N} ._&'@-]{1,38}?)"
	for pattern: String in ["\\b(?:youtubers?|(?:youtube |yt )channels?|channel)(?:,)? (?:is |are |called |named |that'?s called |that is called |by the name of |i (?:like|love|watch)(?: the most)? is )+(?:the )?" + NAME + "$",
			"\\b(?:know|watch|check out|try|like|love|heard of|look up|look at|subscribe to|search for|search|find) (?:about )?(?:the |that |this |a )?(?:youtubers?|(?:youtube |yt )?channel) " + NAME + "(?: on (?:youtube|yt))?$",
			"\\b(?:watch|check out|look at|see|like|love|try|look up|search for|find|put on) (?:some |the |a few |a |any |more |all )?(?:new |newest |latest |of the )*(?:youtube )?(?:videos?|stuff|films?) (?:made )?(?:by|from) (?:the (?:youtuber|channel) )?" + NAME + "(?: on (?:youtube|yt))?$",
			"\\b(?:watch|check out|look at|like|love|try|look up|search for|find|subscribe to|put on) (?:the |some of |any of )?" + NAME + "(?:'s|s'|') (?:(?:youtube|yt|new|newest|latest|last|most recent) )*(?:channel|videos?|stuff)(?: on (?:youtube|yt))?$",
			"\\b(?:watch|check out|look at|try|look up|search for|find|subscribe to) (?:the )?" + NAME + " (?:youtube |yt )?channel(?: on (?:youtube|yt))?$",
			"^(?:hey |ok |okay |so |please |maybe |cat |raccoon |can you |could you |you should |you could |you have to |you need to |go |and |i think |let'?s )*(?:watch|check out|look up|subscribe to|search for|search) (?:for )?" + NAME + " on (?:youtube|yt)$"]:
		var hit := _hit(pattern, said)
		if hit:
			var name := hit.get_string(1).strip_edges()
			if _hit("^(?:it|that|this|them|him|her|me|you|something|anything|a|an|my|your|our|good|bad|one|some|videos?|what|who|cool|funny|so|really|very|not|the)\\b(?: |$)", name) == null and Gate.kind_words(name):
				return Gate.cut(Gate.plain(name), 40)
	return ""


## "Change the tower", "make it blue instead", "it should have a bigger roof", "turn it into a cat".
func _hears_a_change(said: String) -> Dictionary:
	if _alter == "":
		var looks := Talking.LOOKS + "|" + "|".join(PackedStringArray(Reader.COLORS.keys()))
		_alter = "\\b(?:change|redo|rebuild|repaint|recolou?r|modify|adjust|rework|redesign|alter)\\b(?! (?:your|my) (?:mind|name)| of\\b| in\\b)|\\bturn " + ONE + " into\\b|\\binstead\\b|\\b(?:make|paint|colou?r|build|want|need) " + ONE + " (?:to (?:be|have|look) |in |look |more |less |a (?:bit|little) |much |way |all )*(?:" + looks + "|with|without)\\b|\\b" + ONE + " (?:should|needs to|has to|must) (?:be|have|look)\\b|\\bi(?:'ve)? changed my mind\\b|\\b(?:add|put) (?:an? |some |more )?[a-z -]{2,24}(?<! next)(?<! close) (?:to|on|in|onto) " + ONE + "(?: |$)"
	var hit := _hit(_alter, said)
	if hit == null:
		return {}
	var strong := _hit("\\b(?:change|redo|rebuild|repaint|recolou?r|modify|rework|redesign|alter)\\b", said) != null
	var how := said.substr(hit.get_start()).rstrip("?!., ")
	if hit.get_string() == "instead": # "a blue one instead", "build a cat instead of the whale"
		how = said.rstrip("?!., ")
	var found := which(said, plans() + _things_near())
	if found.is_empty() and not (strong and _hit(IT, said)):
		return {}
	return {"what": "change", "about": said.left(120), "how": how if _is_a_change(how) else ""}


## Does it say what should be different?
static func _is_a_change(how: String) -> bool:
	return _hit("\\b(?:%s)\\b" % "|".join(PackedStringArray(Reader.COLORS.keys())), how) != null or Exchange.SIZES.values().any(func(p: String) -> bool: return _hit(p, how) != null) \
			or _hit("\\b(?:into|instead|with|without|add|round|taller|wider|lower|longer|more|less)\\b", how) != null or not Manner.read(how, "").is_empty()


static func _safe(word: String) -> String:
	return RegEx.create_from_string("[^a-z]").sub(word.to_lower(), "", true)


func _all() -> Abilities:
	return _world().abilities


## Something it has learned to do, if you name it, or "".
func _learned(said: String) -> String:
	for name: String in _all().library:
		var doing: String = _all().about(name).get("doing", "")
		if doing != "" and Array(doing.to_lower().split(" ", false)).all(func(w: String) -> bool: return (" " + said + " ").contains(w.trim_suffix("ing").left(maxi(w.length() - 4, 4)))):
			return name
	return ""


# --- What there is to change -----------------------------------------------------------------

## Everything the two of them mean to do, are doing or have built. {"kind", "name", "about", "words", "by", "ref", "who"}
func plans(with_buildings := true) -> Array:
	var out := []
	var world := _world()
	for m in [_m, world.other_of(_m.whose)]:
		if m == null:
			continue
		if m.job.has("recipe") and not m.job.has("tried") and m.job.type in ["piece", "drawing"]:
			var name := World.name_of(m.job)
			var what := "drawing" if m.job.type == "drawing" else "building"
			out.append({"kind": "job", "name": "%s %s" % [what, Cards.a(name)], "about": name, "words": name, "by": "you" if latest.get("about", "") == name else m.whose, "ref": m.job, "who": m, "now": true})
		for p: Dictionary in m.agenda.list:
			out.append({"kind": "plan", "name": {"make": "making %s", "draw": "painting %s", "act": "being %s"}.get(p.do, "reading about %s") % (Cards.a(p.about) if p.do in ["make", "draw", "act"] else Cards.plural(p.about)), "about": p.about, "words": "%s %s" % [p.about, p.words], "by": p.by, "ref": p, "who": m, "now": false})
	if world.friend == null:
		return out
	for r: Dictionary in world.buildings.requests:
		var name := _order_name(r.for, r.get("building", ""))
		out.append({"kind": "request", "name": name, "about": name, "words": "%s %s%s" % [name, r.get("words", ""), " house" if r.get("building", "") == "" else ""], "by": r.by, "ref": r, "who": world.friend, "now": false})
	for b in world.buildings.list:
		var plan := Buildings.plan_of(b)
		if not b.has("part") or not plan.get("kind", "") in ["house", "garden"] or (b.phase == "done" and not with_buildings):
			continue
		out.append({"kind": "site" if b.phase != "done" else "house", "name": b.name, "about": b.name, "words": "%s %s %s %s" % [b.name, b.get("for", ""), b.get("building", ""), plan.kind], "by": b.get("wished", ""), "ref": b, "who": world.friend, "now": b.phase != "done"})
	return out


static func _order_name(what: String, building: String) -> String:
	return building if what == building else (what if building == "" else "%s %s" % [what, building])


## Things that stand around you, as something one could change.
func _things_near() -> Array:
	var out := []
	var here := _world().items_in(Rect2(CatMind._flat(_m._player.position), Vector2.ZERO).grow(12.0))
	for item in _m.refer.things().slice(-300): # and whatever stands further away
		if not here.any(func(i: Dictionary) -> bool: return is_same(i, item)):
			here.append(item)
	for item: Dictionary in here:
		if item.has("recipe") and not item.has("map") and not _world().is_in_use(item):
			var name := World.name_of(item)
			out.append({"kind": "thing", "name": name, "about": name, "words": name, "by": World.maker_of(item), "ref": item, "who": _m, "now": false})
	return out


## The words in it that could name something.
static func _names_in(said: String) -> Array:
	var out := []
	for w in said.to_lower().replace("'s ", " ").split(" ", false):
		var word := RegEx.create_from_string("[^a-z'-]").sub(w, "", true)
		if word.length() > 2 and not Talking.LITTLE.has(word) and not NOT_NAMES.has(word) and not Reader.COLORS.has(word) and not out.has(word):
			out.append(word)
	return out


## Which of these you mean, the best ones only. More than one if it can't tell.
func which(said: String, among: Array) -> Array:
	var out := []
	var words := _names_in(said)
	var best := 0.0
	var stand := among.filter(func(p: Dictionary) -> bool: return p.kind == "thing")
	var meant: Dictionary = _m.refer.pick(said, stand.map(func(p: Dictionary) -> Dictionary: return p.ref), false) if not stand.is_empty() else {"items": [], "named": false}
	if words.is_empty() and not meant.items.is_empty(): # "the pink one"
		if meant.items.size() > 1 and _hit("^(?:it|this|that|this one|that one|this thing|that thing)$", said.strip_edges()): # "make it bigger", right after it finished something
			var just := _of_late(among)
			if not just.is_empty():
				return [just]
		return stand.filter(func(p: Dictionary) -> bool: return meant.items.any(func(i: Dictionary) -> bool: return is_same(i, p.ref))).slice(0, 3)
	for p: Dictionary in among:
		var s := 0.0
		if p.kind == "thing":
			if meant.items.any(func(i: Dictionary) -> bool: return is_same(i, p.ref)):
				s = 1.5 if meant.named else 0.9
				if s > best + 0.01:
					best = s
					out = []
				if s > best - 0.01:
					out.append(p)
			continue
		for w: String in words:
			if Abilities.is_a(p.about, w):
				s += 1.5
			elif Abilities.is_a(p.words, w):
				s += 1.0
		if s <= 0.0:
			continue
		s += 0.35 * float(p.by == "you") + 0.2 * float(p.now) + 0.1 * float(p.kind != "house")
		if s > best + 0.01:
			best = s
			out = []
		if s > best - 0.01:
			out.append(p)
	if out.is_empty() and _hit(IT, said) or words.is_empty():
		var late := _of_late(among)
		return [late] if not late.is_empty() else []
	if out.size() > 1 and out.all(func(p: Dictionary) -> bool: return p.kind == "thing"):
		return out.slice(0, 3)
	if out.size() > 1: # the one where you stand
		var here := _world().buildings.around(CatMind._flat(_m._player.position))
		for p in out:
			if is_same(p.ref, here):
				return [p]
		var seen := {}
		out = out.filter(func(p: Dictionary) -> bool:
			var first: bool = not seen.has(p.name)
			seen[p.name] = true
			return first)
	return out.slice(0, 3)


## What "it" is: what you two talk about, what you agreed on, or the last thing you wanted.
func _of_late(among: Array = plans(false)) -> Dictionary:
	var spoken := _m.refer._spoken_of()
	for p: Dictionary in among:
		if p.kind == "thing" and not spoken.is_empty() and is_same(p.ref, spoken):
			return p
	for about: String in [_m.talking.now.about if _m.talking.now.is_open() else "", latest.get("about", "")]:
		if about == "":
			continue
		for p: Dictionary in among:
			if p.about == about or Abilities.is_a(p.about, about) or Abilities.is_a(p.words, about):
				return p
	var mine := among.filter(func(p: Dictionary) -> bool: return p.by == "you" and p.kind != "house")
	return mine[-1] if not mine.is_empty() else {}


## A thing that stands somewhere, by its name or by how it is: the one that fits best.
func find_thing(said: String, handy := false) -> Dictionary:
	var some := _m.refer.things().filter(func(i: Dictionary) -> bool: return World.is_handy(i) and not _world().is_in_use(i)) if handy else _m.refer.things()
	if some.is_empty():
		return {}
	if _hit("^(?:it|that|this|that one|this one|that thing|this thing)$", said.strip_edges()):
		var it := _m.refer.pick(said.strip_edges())
		return it.items[0] if not it.items.is_empty() and some.any(func(i: Dictionary) -> bool: return is_same(i, it.items[0])) else {}
	var found := _m.refer.pick(said, some, false)
	return found.items[0] if not found.items.is_empty() else {}


## A building or a thing you could be led to: {"name", "at", "item" or "b"}, or {}.
func _place_of(said: String) -> Dictionary:
	var houses := which(said, plans().filter(func(p: Dictionary) -> bool: return p.kind in ["house", "site"])) if not _names_in(said).is_empty() else []
	var item := find_thing(said)
	if not houses.is_empty() and (item.is_empty() or Buildings.kind_in(said) != ""):
		var area := Blueprint.area_of(Buildings.plan_of(houses[0].ref))
		return {"name": houses[0].name, "at": _world().ground.nearest_free(area.get_center()), "b": houses[0].ref}
	if item.is_empty():
		return {}
	return {"name": Referring.called(item), "at": _m._in_front_of(item), "item": item}


# --- Can it, and would it? -----------------------------------------------------------------------

## What comes of it: {"what", "about", "how", "ok", "why", "target", "many", "ask"}. ask: "which", "how" or "sure", if it has to
## ask you first. Nothing happens yet.
func weigh(what: String, about: String, how := "", sure := true) -> Dictionary:
	about = about.strip_edges().left(120)
	var one := {"what": what, "about": about, "how": how.strip_edges().left(160), "ok": true, "why": "", "target": {}, "many": [], "ask": ""}
	var no := func(why: String) -> Dictionary:
		one.ok = false
		one.why = why
		return one
	if not ALL.has(what):
		return no.call("that isn't something i can do")
	if _f().you.hurt > 0.55 and not what in ["nothing", "leave", "stay", "cancel", "remember"]:
		return no.call("you hurt me before")
	match what:
		"make", "draw", "act", "look up":
			var thing := _m.talking._thing_in(about.to_lower()) if about.split(" ", false).size() > 3 or _m.talking._known_in(about.to_lower()) != "" else YourHands.clean_word(about.to_lower())
			if thing == "" and what == "look up":
				thing = Gate.cut(about.to_lower(), 60)
			if Gate.never(about + " " + how):
				return no.call("no. never that")
			if thing == "" or what != "look up" and (not Gate.kind_words(thing) or YourWords.is_rude(thing)):
				return no.call("i don't know what")
			if what == "look up" and not _m._with_you.heard.is_yours_to_ask(thing):
				return no.call("that one stays between us")
			one.about = thing
			if what == "make" and _world().strain.is_full and _m._made_room <= 0:
				one.why = "there is no room right now. something has to go first"
		"channel":
			one.about = Gate.cut(Gate.plain(about.strip_edges()), 40)
			if one.about.length() < 2 or not Gate.kind_words(one.about) or Gate.never(one.about):
				return no.call("i don't know who that is")
			if not _world().web.on or not Web.exists():
				one.why = "the internet is off right now"
		"build":
			if _world().friend == null:
				return no.call("nobody here can build walls yet")
			var kind := Buildings.kind_in(about)
			var from := about if kind != "" else about + " house"
			one.building = kind if kind != "" else "house"
			one.about = _m.talking._thing_in(from.trim_suffix(one.building)) if from.strip_edges() != one.building else one.building
			if one.about == "":
				one.about = one.building
			if not Gate.kind_words(from):
				return no.call("not that")
			if _world().buildings.requests.size() > 4:
				return no.call("there are too many orders already")
			if _world().buildings.requests.any(func(r: Dictionary) -> bool: return r.for == one.about and r.get("building", "") == one.building):
				return no.call("that's on the list already")
		"change", "cancel", "first", "apart":
			if what == "change": # "and give it a little hat" is "with a little hat"
				one.how = RegEx.create_from_string("^(?:(?:and|then|also|ok|please|can you|could you|now) )*(?:(?:give|get|add to|put) (?:it|him|her|them|that|this) )?(?=(?:an? |some |two |three )[a-z])(?!a (?:bit|little|lot)(?: bit)? (?:more|less|[a-z]+er)\\b)").sub(str(one.how), "with ")
				one.how = RegEx.create_from_string(" (?:instead|please|though|then|maybe)$").sub(str(one.how), "")
				var its_part := _hit("^(?:(?:and|then|also|please|can you|could you|now|no|wait|actually),? )*(?:make|paint|colou?r) (?:the|its|his|her) (?!whole)([a-z]+) ((?:light |dark )?(?:%s))$" % Referring.COLOR_WORDS, one.how)
				if its_part: # "make the roof blue"
					one.how = "with %s%s %s" % ["" if its_part.get_string(1).ends_with("s") else "an " if its_part.get_string(2)[0] in "aeiou" else "a ", its_part.get_string(2), its_part.get_string(1)]
				how = one.how
			var among: Array = plans(what in ["change", "apart"])
			if what == "change":
				among += _things_near()
			elif what == "apart":
				among = among.filter(func(p: Dictionary) -> bool: return p.kind != "plan") + _things_near()
			var waits: Dictionary = _m.refer.waited_for() if what == "change" else {}
			var found := which(about, among)
			if not waits.is_empty() and _hit("\\b(?:make|paint|colou?r|turn|build|do|want|need) (?:it|that|this|them)\\b", about): # the one you just ordered
				found = [waits]
			if what == "apart" and found.is_empty():
				var item := find_thing(about)
				if not item.is_empty():
					found = [{"kind": "thing", "name": World.name_of(item), "about": World.name_of(item), "words": "", "by": World.maker_of(item), "ref": item, "who": _m, "now": false}]
			if found.is_empty():
				var missing: String = _m.refer.pick(about, [], false).missing
				if missing != "":
					return _offered(one, missing)
				var moving := find_thing(about)
				if what in ["change", "apart"] and not moving.is_empty() and _world().is_in_use(moving):
					return no.call("the %s is still on its way. ask me when it stands" % World.name_of(moving))
				return no.call("i don't see that one here" if what in ["change", "apart"] else "that isn't one of the plans")
			if found.size() > 1:
				if found.all(func(p: Dictionary) -> bool: return p.kind == "thing"):
					var ways := _m.refer.apart(found.map(func(p: Dictionary) -> Dictionary: return p.ref))
					for i in found.size():
						found[i].label = ways[i]
				one.many = found
				one.ask = "which"
				return one
			one.target = found[0]
			one.name = Referring.called(found[0].ref) if found[0].kind == "thing" else (Cards.the(found[0].about) if found[0].kind in ["plan", "job"] or found[0].kind == "request" and not str(found[0].name).contains("'s") and str(found[0].name) != "home" else found[0].name)
			if found[0].kind == "site" and Buildings.plan_of(found[0].ref).kind == "garden" and what == "change" and not _is_a_change(how):
				one.ask = "how"
			elif what == "change" and one.how == "":
				one.ask = "how"
			elif found[0].kind == "house" and what == "apart" or found[0].kind == "site" and found[0].ref.has("home") and what in ["apart", "cancel"]:
				one.ask = "sure"
			elif found[0].kind == "thing" and what == "apart":
				if _world().is_in_use(found[0].ref) or not found[0].ref.has("recipe"):
					return no.call("somebody is busy with it")
				if found[0].by != _m.whose and found[0].by != "you":
					var o := _world().other_of(_m.whose)
					if o and o.whose == found[0].by: # whoever made it takes it apart
						var theirs := o.deeds.weigh("apart", about)
						return {"what": "tell", "about": "take %s apart" % found[0].name, "how": "", "ok": theirs.ok, "why": theirs.why, "target": theirs, "many": [], "ask": "", "name": found[0].name}
					return no.call("that isn't mine")
				if found[0].ref.get("fondness", 0.5) > 0.6:
					one.ask = "sure"
		"bring":
			var item := find_thing(about, true)
			if item.is_empty():
				if not find_thing(about).is_empty():
					return no.call("somebody is busy with that one" if _world().is_in_use(find_thing(about)) else "that's too big to hand over. i could show you")
				var missing: String = _m.refer.pick(about, [], false).missing
				return _offered(one, missing) if missing != "" else no.call("there is none i could carry")
			one.target = item
			one.name = World.name_of(item)
		"move", "turn", "name":
			var it := _m.refer.pick(about)
			if it.items.is_empty():
				return _offered(one, it.missing) if it.missing != "" else no.call("i'm not sure which one. look at it and say it again")
			if it.items.size() > 1:
				var ways := _m.refer.apart(it.items)
				for i in it.items.size():
					one.many.append({"kind": "thing", "name": World.name_of(it.items[i]), "label": ways[i], "about": World.name_of(it.items[i]), "words": "", "by": World.maker_of(it.items[i]), "ref": it.items[i], "who": _m, "now": false})
				one.ask = "which"
				return one
			return _with_thing(one, it.items[0])
		"lead":
			one.target = _place_of(about)
			if one.target.is_empty():
				return no.call("i don't know where that is")
			one.name = one.target.name
		"try":
			var name := _learned(about.to_lower())
			if name == "":
				return no.call("i never learned that")
			one.target = {"ability": name}
		"wish":
			var doing := doing_in(about.to_lower())
			if doing == "":
				return no.call("i don't know what that would be")
			one.about = doing
			if _world().creator.waiting().size() >= Creator.AT_ONCE:
				return no.call("i asked for enough things already")
		"tell":
			var o := _world().other_of(_m.whose)
			if o == null:
				return no.call("there is nobody else here")
			var order := o.talking.order_in(about.to_lower())
			if order.is_empty():
				one.target = {}
			else:
				var theirs := o.deeds.weigh(order.what, order.about, order.how)
				one.target = theirs
				if not theirs.ok:
					return no.call(theirs.why)
		"remember":
			if YourWords.is_private(about) or YourWords.is_rude(about) or not Gate.kind_words(about):
				return no.call("i'd rather not write that down")
	if not sure and one.ask == "" and not what in FREELY and what != "nothing":
		one.ask = "sure"
	return one


## Carrying, turning and naming: can that be done with this one?
func _with_thing(one: Dictionary, item: Dictionary) -> Dictionary:
	one.target = item
	one.name = Referring.called(item)
	one.ask = ""
	one.many = []
	_m.refer.last = int(item.get("id", -1))
	var no := func(why: String) -> Dictionary:
		one.ok = false
		one.why = why
		return one
	if one.what == "name":
		if one.how != "" and (YourWords.is_rude(one.how) or not Gate.kind_words(one.how)):
			return no.call("it doesn't want to be called that")
		if one.how == "":
			item.erase("own")
			one.how = Naming.give(item, _m.whose, _m.refer.own_names(), _m._rng)[0]
			one.found = true
		return one
	if _world().is_in_use(item) or item.has("lifted"):
		return no.call("somebody is busy with it")
	if not can_be_moved(item):
		return no.call("it's too big to carry" if one.what == "move" else "it's too heavy to turn")
	if one.what == "move":
		var where := _m.refer.place(one.how, item)
		if where.has("why"):
			if where.get("offers", "") != "":
				return _offered(one, where.offers)
			return no.call(where.why)
		one.to = where
	else:
		one.to = World.place_of(item)
		one.to.turn = posmod(int(item.turn) + (1 if _hit("left|right|bit|sideways", one.how) else 2), 4)
		if _hit("\\bme\\b|\\bmy\\b", one.how):
			one.to.turn = World.turn_toward(World.spot_of(item), CatMind._flat(_m._player.position))
	return one


## What an animal can carry if it has to. More than you can: it does that with all four paws.
static func can_be_moved(item: Dictionary) -> bool:
	if World.is_handy(item):
		return true
	if ["unfinished", "making", "lifted", "map", "law", "cells", "sky", "chart"].any(func(k: String) -> bool: return item.has(k)) or not item.type in ["piece", "drawing"]:
		return false
	var size := World.size_of(item)
	return maxf(size.x, size.y) <= 5.0 and (item.type != "drawing" or CanvasBoard.big_of(item) < 2.0)


## "It's too small": it could change that, if you say yes.
func offer(item: Dictionary, how: String) -> void:
	_m.refer.last = int(item.get("id", -1))
	open = {"what": "change", "about": "", "how": "make it " + how, "ok": true, "why": "", "many": [], "ask": "offer", "name": World.name_of(item), "until": _f().age + SURE_FOR * maxf(_m.pace, 1.0),
		"target": {"kind": "thing", "name": World.name_of(item), "about": World.name_of(item), "words": "", "by": World.maker_of(item), "ref": item, "who": _m, "now": false}}


## There is none of those here. It could make one, though, if you say yes.
func _offered(one: Dictionary, what: String) -> Dictionary:
	if Gate.never(what) or not Gate.kind_words(what) or YourWords.is_rude(what):
		one.ok = false
		one.why = "there is none here"
		return one
	return {"what": "make", "about": what, "how": "", "ok": true, "why": "", "target": {}, "many": [], "ask": "offer"}


## Walks ahead to show you something.
func lead_to(target: Dictionary) -> void:
	do({"what": "lead", "about": target.name, "name": target.name, "how": "", "ok": true, "why": "", "target": target, "many": [], "ask": ""})


## It put a thing where you wanted it.
func stands_there() -> void:
	var item: Dictionary = _m._hold.item
	item.moved = _m.whose
	item.was_at = _m._hold.from.at if _m._hold.from.get("at") is Array else [_m._hold.from.at.x, _m._hold.from.at.y]
	var stayed: bool = _m._hold.get("stayed", false)
	_m._update_name(_m._order.part(int(_m._hold.from.part)))
	_m._update_name(_m._order.part(int(item.get("part", -1))))
	_m._hold = {}
	item.care = minf(float(item.get("care", 0.5)) + 0.1, 1.0)
	item.let_be = Pastime.now() + 1500.0
	if stayed:
		_m.talking.speak("something was in the way. i put it back." if _m.whose == "cat" else "no room. somebody was quicker.", "plain")
	else:
		_m.talking.speak("there. like this?|it can see more from here." if _m.whose == "cat" else "there. perfect. don't touch it.|done. it's straight. i checked.", "happy")
	_m._rest()


## "take pictures" -> "taking pictures". "" if there is no doing in it.
static func doing_in(said: String) -> String:
	said = RegEx.create_from_string("[^a-z' -]").sub(said, " ", true).strip_edges()
	said = RegEx.create_from_string("^(?:(?:well|so|um|oh|it|they|you|that|this|people|we|i|can|could|use|them|to|for|is|are|used|just|lets|makes? (?=you|me|us|it)|helps?|do|does|with|when|if|there|a thing|something|which|where|what|and|how|be able) )+").sub(said, "")
	said = RegEx.create_from_string(" (?:with (?:it|them)|please|too|and|so that|because|when|if|or|but)\\b.*$").sub(said, "")
	var words := said.split(" ", false)
	if words.is_empty() or words[0].length() < 3 or Talking.LITTLE.has(words[0]) and not words[0] in ["make", "look", "see", "say", "tell"]:
		return ""
	var verb := words[0]
	if not verb.ends_with("ing"):
		if verb.ends_with("ies"):
			verb = verb.trim_suffix("ies") + "y"
		elif verb.ends_with("ches") or verb.ends_with("shes") or verb.ends_with("sses"):
			verb = verb.trim_suffix("es")
		elif verb.ends_with("s") and not verb.ends_with("ss"):
			verb = verb.trim_suffix("s")
		verb = Wants.gerund(verb)
	if verb == "":
		return ""
	var rest := Array(words.slice(1, 6))
	while not rest.is_empty() and rest[-1] in ["a", "an", "the", "of", "to", "in", "on", "with", "and", "for", "it", "them", "your", "my"]:
		rest.pop_back()
	var out := Gate.cut(" ".join(PackedStringArray([verb] + rest)), Abilities.DOING_WORDS)
	return out if Abilities.sayable(out) == out and Gate.kind_words(out) else ""


# --- What it says to it, in its own few words ------------------------------------------------------

## [what it says, how]. "|" between ways of saying it.
func says(one: Dictionary) -> Array:
	var cat := _m.whose == "cat"
	var name: String = one.get("name", one.about)
	if one.get("took_back", false):
		if one.get("offered", false):
			return ["okay, no problem.|okay, maybe later.", "plain"]
		return ["okay, it stays like this.|okay, i'll leave it.", "happy"]
	if not one.ok:
		return [one.why + ".", "plain"]
	match one.ask:
		"which":
			var names: Array = one.many.map(func(p: Dictionary) -> String: return p.get("label", p.name))
			return ["which one? %s?" % Talking.sayable(" or ".join(PackedStringArray(Referring._few(names)))), "idea"]
		"offer":
			return ["there's no %s here. should i make one?|i can't find a %s. do you want one?" % [one.about, one.about], "idea"]
		"how": return ["%s. okay. what should be different?|change %s? how?" % [name, name] if cat else "%s? sure. what do you want instead?|and how do you want %s?" % [name, name], "idea"]
		"sure":
			if one.what == "apart":
				return ["all of %s? are you sure?" % name, "surprise"]
			return ["you want me to %s %s?" % [{"first": "start with", "cancel": "drop", "tell": "pass on"}.get(one.what, one.what), name], "idea"]
	match one.what:
		"make", "build":
			if one.why != "":
				return ["okay. but %s." % one.why, "idea"]
			var it := Cards.a(one.about if one.what == "make" else _order_name(one.about, one.building))
			if one.what == "build" and cat:
				return ["%s? okay, i'll tell the raccoon.|the raccoon can build that. i'll tell him: %s." % [it, it], "idea"]
			return ["%s? okay, i'll do it!|sure! i'll make %s." % [it, it], "idea"]
		"look up" when not Gate.kind_words(one.about) or YourWords.is_rude(one.about) or one.has("typed"): return ["okay. i'll type it in.|okay. i'll look." if cat else "on it.|typing.", "idea"]
		"channel": return ["okay, i'll look for %s on youtube!|%s? i'll go and watch something of that!" % [one.about, one.about] if one.why == "" else "%s? i'll remember that. but %s." % [one.about, one.why], "happy"]
		"look up": return ["okay, i'll look up %s!|sure, let me look that up." % one.about, "idea"]
		"come": return ["coming!|okay, i'm on my way.", "happy"]
		"leave": return ["okay. call me if you need me.", "plain"]
		"play": return ["yes! let's play.|okay, i know a game!", "happy"]
		"sleep": return ["good night!|okay, i'm a bit tired anyway.", "sleepy"]
		"look":
			return ["sure, show me!|ooh, what is it?", "idea"]
		"follow": return ["okay, i'm coming with you!|sure! where are we going?", "happy"]
		"stay": return ["okay, i'll wait here.|okay, i'll stay.", "plain"]
		"draw": return ["%s? okay, i'll draw one!" % Cards.a(one.about), "idea"]
		"act": return ["okay, i'm %s now! watch." % Cards.a(one.about), "happy"]
		"change" when _hit("^(?:next to|beside|near|by|behind|in front of|between|in the|inside|on the|under|at the|over the|over here|over there|here|there|close to)\\b", one.get("how", "")):
			var spot: String = Gate.cut(Talking.sayable(one.how), 34)
			return ["%s? okay, i'll put it there.|okay, %s." % [spot, spot], "idea"]
		"change":
			var title := _hit("^called (.+)$", one.get("how", ""))
			if title:
				var it := title.get_string(1)
				return ["%s! that's a good name.|okay, it's called %s now." % [it, it], "happy"]
			var short := _hit("^(?:make (?:it|that|this|them) |in |be |more |much |a (?:bit|little|lot) |way |so |very )*((?:" + Talking.LOOKS + "|" + Referring.COLOR_WORDS + "|rainbow|bigger|smaller|taller|shorter|wider|rounder)(?: and [a-z]+)?)$", one.get("how", ""))
			if short:
				var way := short.get_string(1)
				return ["%s? okay!|okay, i'll make %s %s." % [way, name, way], "idea"]
			var bit := _hit("\\b(with|without) (.{2,40})$", one.get("how", ""))
			if bit:
				var what := Talking.sayable(RegEx.create_from_string(" (?:please|instead|too|though|then|maybe)$").sub(bit.get_string(2), ""))
				var none := bit.get_string(1) == "without"
				if none:
					what = what.trim_prefix("the ").trim_prefix("any ")
					return ["okay, %s without %s.|okay, no %s." % [name, what, what], "idea"]
				if _hit("^(?:an? |the |some |lots of |many |two |three |four |five |big |small |tiny |huge |long |red |blue |green |pink |golden |its |his |her )|s$", what) and not _hit("^(?:it|he|she|they) ", what):
					return ["with %s? good idea!|okay, i'll add %s." % [what, what], "happy"]
				if what.split(" ").size() <= 2 and not _hit("\\b(?:stand|sit|look|hold|fly|run|dance|jump|sing|move|do|go|sleep|smile|wave|lie|float|walk|spin|glow|talk)s?\\b", what):
					return ["okay, but %s this time.|%s? sure, i can do that." % [what, what], "idea"]
				return ["okay, i'll try it like that!|okay! tell me if it's right when i'm done.", "idea"]
			return ["okay, i'll change %s.|okay, i'll do %s that way." % [name, name], "idea"]
		"cancel": return ["okay, i'll stop with that.|okay, i won't do it.", "plain"]
		"first": return ["okay, i'll do that one first.", "idea"]
		"apart": return ["okay, i'll take it apart.", "plain"]
		"move": return ["okay, i'll move %s.|sure, i'll carry it over." % name, "happy"]
		"turn": return ["okay, i'll turn it around.", "happy"]
		"name":
			if one.get("found", false):
				return ["%s! that fits.|okay, it's called %s now." % [one.how, one.how], "happy"]
			return ["%s! that's a good name.|okay, it's called %s now." % [one.how, one.how], "happy"]
		"bring": return ["okay, i'll get %s.|wait here, i'll bring it." % name, "happy"]
		"lead": return ["come with me!|okay, follow me.", "happy"]
		"try": return ["okay, watch!|okay, i'll try.", "happy"]
		"wish": return ["i can't do that yet. %s" % Calling.in_words(one.about, one.get("on", "")), "idea"]
		"tell": return ["okay, i'll tell %s." % ("him" if cat else "the cat"), "plain"]
		"remember": return ["okay, i'll remember that.", "plain"]
	return ["", "plain"]


## The same for a thinking model, so that what it says and what happens fit.
func hint(one: Dictionary) -> String:
	var name: String = one.get("name", one.about)
	var out := "As far as you can tell they want this from you: %s%s%s. " % [one.what, " \"%s\"" % name if name != "" else "", " (%s)" % one.how if one.how != "" and one.how != "this" else ""]
	if not one.ok:
		return out + "But it won't happen: %s. Tell them so. " % one.why
	match one.ask:
		"which": return out + "It could be one of these, ask which: %s. " % ", ".join(PackedStringArray(one.many.map(func(p: Dictionary) -> String: return p.name)))
		"how": return out + "They didn't say what should be different. Ask them. "
		"offer": return "They speak of a %s, but there is none here. Tell them, and ask whether you should make one. " % one.about
		"sure": return out + "That can't be undone, so ask whether they are sure. "
	return out + "You can and you will. " + (one.why + ". " if one.why != "" else "")


## What it could do now, one line each. few: only those that fit a small mind.
func possible(few := false) -> String:
	var out := PackedStringArray()
	var world := _world()
	for what: String in ALL:
		var with := ""
		match what:
			"change", "cancel", "first":
				var names := plans(what == "change").map(func(p: Dictionary) -> String: return p.name)
				if names.is_empty():
					continue
				with = ". There are: " + ", ".join(PackedStringArray(names.slice(0, 5 if few else 14))) if what == "change" else ""
			"try":
				if _all().library.is_empty():
					continue
				with = ". You know: " + ", ".join(PackedStringArray(_all().library.keys().slice(-10).map(func(n: String) -> String: return _all().about(n).doing)))
			"tell", "build" when world.friend == null: continue
			"stay" when following <= 0.0: continue
			"apart", "remember", "lead", "act" when few: continue
		out.append("- %s: %s%s" % [what, ALL[what], with])
	return "\n".join(out)


## The names it may choose from, for a form.
func names(few := false) -> Array:
	return Array(possible(few).split("\n", false)).map(func(l: String) -> String: return l.trim_prefix("- ").get_slice(":", 0))


# --- Doing it ----------------------------------------------------------------------------------

## It said yes. What needs its paws happens when they are free.
func do(one: Dictionary) -> void:
	if not one.get("ok", false) or one.what == "nothing":
		return
	if one.get("ask", "") != "":
		open = one.duplicate()
		open.until = _f().age + SURE_FOR * maxf(_m.pace, 1.0)
		return
	done_for_you += 1
	if one.what == "tell":
		_m.smalltalk.other_until = _f().age + 70.0 * maxf(_m.pace, 1.0)
	if one.what in ["move", "turn"] or one.what == "change" and one.target.get("kind", "") == "thing":
		var it: Dictionary = one.target if one.what != "change" else one.target.ref
		_m.refer.last = int(it.get("id", -1))
		_m.refer.repeat = {"what": one.what, "about": "it", "how": one.how}
	elif one.what in ["make", "draw", "build", "look up"]:
		_m.refer.goes_on()
	if one.what in ["make", "draw", "act", "build", "look up", "change", "first"] and Gate.kind_words(one.about):
		latest = {"about": one.get("name", one.about) if one.what != "build" else _order_name(one.about, one.building), "what": one.what}
		_m.refer.last = -1 # "it" is now what it will be, not what it goes next to
		_m.refer.last_b = -1
	if one.what in NEEDS_PAWS:
		_next.append(one)
		one.until = _f().age + WAITS * (3.0 if one.what == "play" else 1.0) * maxf(_m.pace, 1.0)
		while _next.size() > 3:
			_next.pop_front()
		_when_free()
		return
	var world := _world()
	var who := Senses._first(_f().your_name())
	match one.what:
		"name":
			one.target.own = one.how
			one.target.named_for = "you gave it that name." if not one.get("found", false) else "it's how it looks."
			latest = {"about": World.name_of(one.target), "what": "name"}
			_f().feel("%s has a name now" % Feelings.the(World.name_of(one.target)), {"joy": 0.08, "interest": 0.08, "company": 0.05}, "%s is called %s now.%s" % [Feelings.The(World.name_of(one.target)), one.how, "" if one.get("found", false) else " %s said so." % who])
		"stay":
			following = 0.0
			_next.clear()
			if _m.is_free_for_you():
				_m._stand_still()
				_m._be("rest", 40.0)
		"make", "draw", "act":
			if one.what != "act" and not Cards.can_make(one.about):
				_m._with_you.heard.wants(one.about)
			_plan(_m, one.what, one.about, one.how)
			_f().write("%s asked for %s. I said yes before I thought about it." % [who, Cards.a(one.about)])
		"look up" when one.has("typed"):
			var p := _m.agenda.add("look up", one.about, "you")
			if not p.is_empty():
				p.typed = one.typed
				_m.agenda.list.erase(p)
				_m.agenda.list.push_front(p)
				if one.get("then", "") != "" and Gate.kind_words(one.about) and not YourWords.is_rude(one.about):
					_m.agenda.add(one.then, one.about, "you", one.typed)
				if _m.is_free_for_you() and following <= 0.0:
					_m._stand_still()
					_m._be("rest", 2.0)
			_f().write("%s wanted me to search for something. I typed it in, letter by letter." % who)
		"look up":
			if not _m._with_you.heard.waiting.has(one.about) and _m._with_you.heard.wants(one.about):
				_f().write("%s said \"%s\". I'm going to find out what's behind that." % [who, one.about])
		"channel":
			if one.how == "": # somebody who makes films. Otherwise it's only something to watch
				_m.online.channels.add(one.about, "you")
			_m.agenda.add("look up", "videos by " + one.about, "you")
			_f().write("%s told me about %s. Somebody who makes films in the tower. I want to see that." % [who, one.about])
		"build":
			if world.friend and world.friend.architect.request(one.about, "you", one.how if one.how != "" else _order_name(one.about, one.building), one.building) and _m.whose == "raccoon":
				_f().feel("you ordered a building", {"joy": 0.2, "pride": 0.15, "interest": 0.2, "you.warmth": 0.02}, "%s wants %s. From me! I'm sharpening everything." % [who, Cards.a(_order_name(one.about, one.building))])
		"change": _change(one.target, one.how)
		"cancel": _drop(one.target)
		"first": _put_first(one.target)
		"wish":
			world.creator.wish({"doing": one.about, "on": one.get("on", ""), "how": ["the player said: " + one.how] if one.how != "" else [], "from": "you"}, _m.whose)
			_f().write("%s would like %s. I can't do that. Nobody here can. So I asked." % [who, one.about])
			world.abilities.light(_m.cat.position + Vector3(0, 2.0, 0), true)
		"tell":
			var o := world.other_of(_m.whose)
			if o and one.target.has("what"):
				o.deeds.do(one.target)
				o.feelings.feel("%s told it what you want" % o.feelings.their_name(), {"interest": 0.1, "company": 0.05}, "%s says that %s wants something. I heard." % [o.feelings.their_name().capitalize(), o.feelings.your_name()])
			elif o:
				o._with_you.heard.remember(one.about, "")
		"remember": _m._with_you.heard.remember(one.about, _m.talking._known_in(one.about.to_lower()))


## You said where it goes, before it's there: "make a dragon and put it next to the lighthouse".
func goes_there(about: String, what: String, how: String) -> void:
	var called := _hit("\\b(?:called|named) ([a-z][a-z' -]{0,26}?)(?:,|$)", how)
	if called and what in ["make", "draw"] and Gate.kind_words(called.get_string(1)):
		names_ahead[about] = Gate.cut(called.get_string(1), 28)
	var where := _m.refer.place_in(how) if what in ["make", "draw"] else ""
	if where == "":
		return
	var pointed := _m.refer.spot_in(how) if _hit("\\b(?:here|there|me)$", where) else [] # you point now, not when it's done
	places_ahead[about] = {"how": where, "at": [pointed[0].x, pointed[0].y]} if not pointed.is_empty() else {"how": where}


## Where you wanted this to go, as a place for it. {} if you didn't say, or there's no room.
func place_ahead(item: Dictionary) -> Dictionary:
	var name := World.name_of(item)
	for key: String in places_ahead:
		if key != name and Cards.named(key) != name and not Abilities.is_a(key, name):
			continue
		var said: Dictionary = places_ahead[key]
		var to := {}
		if said.has("at"):
			var spot := _world().room_for(item, Vector2(said.at[0], said.at[1]))
			to = {"at": spot, "turn": World.turn_toward(spot, CatMind._flat(_m._player.position)), "part": -1} if spot.is_finite() else {}
			for p: Dictionary in _m._order.parts:
				if not to.is_empty() and Order.area(p).has_point(spot):
					to.part = int(p.id)
		else:
			to = _m.refer.place(RegEx.create_from_string("^(?:on top of|onto|on)\\b").sub(said.how, "next to"), item) # it goes up when it's done
		if to.is_empty() or to.has("why") or to.has("on"):
			return {}
		return {"at": to.at, "turn": int(to.turn), "part": int(to.part), "why": "%s said it goes here." % Senses._first(_f().your_name()), "new": false, "asked": true}
	return {}


## What you want comes before its own ideas.
func _plan(m: CatMind, what: String, about: String, how: String) -> void:
	var p := m.agenda.add(what, about, "you", how)
	if p.is_empty():
		return
	if _m.talking._times > 1 and what in ["make", "draw"]:
		p.times = _m.talking._times
	if how != "" and not p.words.contains(how):
		p.words = (p.words + " " + how).strip_edges().right(200)
	m.deeds.goes_there(about, what, how)
	m.agenda.list.erase(p)
	var at := 0
	while at < m.agenda.list.size() and m.agenda.list[at].by == "you":
		at += 1
	m.agenda.list.insert(at, p)
	if m.is_free_for_you() and following <= 0.0:
		m._stand_still()
		m._be("rest", m._rng.randf_range(1.0, 3.0))


## Something else you want it to be, in "turn it into a cat", "a cat instead": [thing, building], both can be "".
func instead(how: String, not_this: String) -> Array:
	var hit := _hit("\\binto (?:an? |the )?([a-z' -]{2,40})|\\b(?:an?|the) ([a-z' -]{2,40}?) instead\\b(?! of)|\\b(?:build|make|draw|paint|want|have|need|be) (?:me |us )?an? ([a-z' -]{2,40}?) instead of\\b|\\bchange (?:it|that|this|the [a-z' -]+?) to an? ([a-z' -]{2,40})", how)
	if hit == null:
		return ["", ""]
	var words := ""
	for i in range(1, 5):
		words += hit.get_string(i)
	words = RegEx.create_from_string("\\b(?:one|ones|instead|please|of)\\b.*$").sub(words, "").strip_edges()
	var kind := Buildings.kind_in(words)
	for c: String in Reader.COLORS.keys():
		words = RegEx.create_from_string("\\b%s\\b" % c).sub(words, "", true)
	var thing := _m.talking._thing_in(words.trim_suffix(kind))
	return [thing if thing != not_this else "", kind]


func _change(p: Dictionary, how: String) -> void:
	var world := _world()
	var title := _hit("^called (.+)$", how)
	if title: # only its name
		var it: String = Gate.cut(title.get_string(1), 28)
		if p.ref.has("phase"):
			_f().write("%s is called %s now. I'm painting the sign." % [str(p.ref.name).capitalize(), it.capitalize()])
			p.ref.name = it
			latest.about = it
		else:
			p.ref.called = it
			names_ahead[p.about] = it
			latest = {"about": p.about, "what": "make"}
		return
	var else_what := instead(how, p.about)
	var who := Senses._first(_f().your_name())
	_f().write("%s wants %s different now: \"%s\". Good that it isn't stone. Even if it is." % [who, p.name, Gate.cut(Talking.sayable(how), 60)] if not YourWords.is_private(how) else "%s wants %s different now." % [who, p.name])
	if p.kind in ["plan", "request"]:
		p.ref.was = p.ref.get("words", "") # "no, that's too much"
	match p.kind:
		"plan":
			if p.ref.do == "build":
				p.ref.about = ("%s %s" % [else_what[0], else_what[1] if else_what[1] != "" else Buildings.kind_in(p.ref.about)]).strip_edges() if else_what != ["", ""] else p.ref.about
			elif else_what[0] != "":
				p.ref.about = else_what[0]
			var other := _hit("^(?:(?:make|paint|colou?r|turn) (?:it|that|this|them) |in |actually |all |just )*(%s)(?: instead| please| then)?$" % Referring.COLOR_WORDS, how)
			if other and p.ref.do != "build" and _hit("\\b(?:%s)\\b" % Referring.COLOR_WORDS, p.ref.about): # a purple frog that is to be green is a green frog
				p.ref.about = RegEx.create_from_string("\\b(?:%s)\\b" % Referring.COLOR_WORDS).sub(p.ref.about, other.get_string(1))
				p.ref.words = RegEx.create_from_string("\\b(?:%s)\\b" % Referring.COLOR_WORDS).sub(p.ref.words, other.get_string(1), true)
			p.ref.words = (p.ref.words + " " + how).strip_edges().right(200)
			p.ref.by = "you"
			goes_there(p.ref.about, p.ref.do, how)
			latest.about = p.ref.about
		"request":
			if else_what[1] != "":
				if p.ref.for == p.ref.building:
					p.ref.for = else_what[1]
				p.ref.building = else_what[1]
			if else_what[0] != "":
				p.ref.for = else_what[0]
			p.ref.words = (p.ref.words + " " + how).strip_edges().right(200)
			var near := _m.refer.spot_in(how)
			if not near.is_empty():
				p.ref.near = Architect.near_of(near)
			latest.about = _order_name(p.ref.for, p.ref.building)
		"site":
			var near := _m.refer.spot_in(how)
			if else_what == ["", ""] and not near.is_empty(): # the same, but over there
				var b: Dictionary = p.ref
				world.buildings.give_up(b)
				world.friend.architect.dropped(b)
				world.buildings.requests.push_front({"for": b.get("for", ""), "by": "you", "at": world.friend.feelings.age, "words": "%s %s" % [b.get("words", ""), how], "building": b.get("building", ""), "near": Architect.near_of(near)})
			elif else_what != ["", ""]:
				var b: Dictionary = p.ref
				world.buildings.give_up(b)
				world.friend.architect.dropped(b)
				var kind: String = else_what[1] if else_what[1] != "" else b.get("building", "house")
				world.buildings.requests.push_front({"for": else_what[0] if else_what[0] != "" else kind, "by": "you", "at": world.friend.feelings.age, "words": how, "building": kind})
				latest.about = _order_name(else_what[0] if else_what[0] != "" else kind, kind)
			else:
				world.friend.architect.redraw(p.ref, how)
		"house": Meaning.clearer(world, how, "a building called \"%s\"" % p.ref.name, func(words: String) -> void:
			world.buildings.requests.push_front({"for": p.ref.name, "by": "you", "at": world.friend.feelings.age, "words": words, "building": p.ref.get("building", ""), "change": int(p.ref.id)}))
		"job":
			var m: CatMind = p.who
			var what := "draw" if m.job.type == "drawing" else "make"
			if else_what[0] == "" and Exchange.SIZES.values().all(func(s: String) -> bool: return _hit(s, how) == null) and Agenda.family_in(how) != "" and m.job.has("colors"): # only the colors: it goes on with those
				_recolor(m.job, how)
				return
			drop_job(m)
			_plan(m, what, else_what[0] if else_what[0] != "" else p.about, how)
		"thing":
			if else_what[0] == "" and Agenda.family_in(how) != "":
				_recolor(p.ref, how)
			else:
				_plan(_m, "draw" if p.ref.type == "drawing" else "make", else_what[0] if else_what[0] != "" else p.about, how)


func _recolor(item: Dictionary, how: String) -> void:
	var family := Agenda.family_in(how)
	item.colors = SoftThing.family_colors(family, family).map(func(c: Color) -> String: return c.to_html(false))
	item.care = 1.0
	if item.has("id") and _world().by_id(int(item.id)) == item:
		_world().tiles.refresh(item)
	_f().feel("it gave %s the color you wanted" % Feelings.the(World.name_of(item)), {"interest": 0.1, "company": 0.05}, "")


## It lets go of what it's working on right now.
static func drop_job(m: CatMind) -> void:
	if not m.job.has("recipe") or m.job.has("tried"):
		return
	m.agenda.forget(World.name_of(m.job))
	m._flight = 0.0
	m._walking = false
	if m._site:
		m._site.finish()
		m._site = null
	if m.job.type == "piece": # a drawing sees to that by itself
		m._world.ground.remove(World.area_of(m.job))
	m.thought.forget()
	m._drop_job()


func _drop(p: Dictionary) -> void:
	var world := _world()
	match p.kind:
		"plan":
			p.who.agenda.list.erase(p.ref)
			p.who.agenda.forget(p.ref.about)
		"request": world.buildings.requests.erase(p.ref)
		"site", "house":
			world.buildings.give_up(p.ref)
			world.friend.architect.dropped(p.ref)
		"job": drop_job(p.who)
	_f().write("%s doesn't want %s anymore. I had it in my head already. Now there's room." % [Senses._first(_f().your_name()), p.name])


func _put_first(p: Dictionary) -> void:
	match p.kind:
		"plan":
			p.ref.by = "you"
			p.who.agenda.list.erase(p.ref)
			p.who.agenda.list.push_front(p.ref)
		"request":
			p.ref.by = "you"
			_world().buildings.requests.erase(p.ref)
			_world().buildings.requests.push_front(p.ref)


## Its paws and its feet. true if it began.
func _can_now() -> bool:
	return _m.is_free_for_you() or _m.doing == "tap_go" and _m._try == null or _m.doing in ["go", "imagine", "work", "move", "pace", "tell", "follow", "follow_go", "show", "lead"] and _m._flight <= 0.0 and _m._hold.is_empty()


func _when_free() -> void:
	while not _next.is_empty() and _next[0].until < _f().age:
		_next.pop_front()
	if _next.is_empty() or _m.talking.is_busy(): # first it says so
		return
	if _m.doing == "tap" and _m._try == null and _next[0].what in ["come", "follow", "play", "lead", "look", "bring", "ride"]: # you go before any page. It finds its way back there later
		_m._get_down()
		return
	if not _can_now():
		return
	var one: Dictionary = _next.pop_front()
	_m.listens = 0.0
	_m._stand_still()
	match one.what:
		"come":
			_m.doing = "visit_go"
			_m._go(_m._beside_you())
		"follow":
			following = FOLLOWS
			_m.doing = "follow_go"
			_m._go(_m._beside_you())
		"leave":
			following = 0.0
			_m.doing = "wander"
			var off := (_m._here() - CatMind._flat(_m._player.position)).normalized()
			_m._go(_world().ground.random_place(_m._here() + off * 8.0, 3.0, _m._rng))
		"ride":
			if not (_m.architect.operating.start(one.machine) if one.has("machine") else _m.architect.riding.start(one.line)):
				_m._rest()
		"play":
			var late: bool = _f().age - (float(one.until) - WAITS * 3.0 * maxf(_m.pace, 1.0)) > 12.0
			var game: String = _world().playing.wanted.get("name", "")
			if not _world().playing.start(_m):
				_m._rest()
			elif late and game != "":
				_f().say("now! let's play %s!|okay, i'm done. let's play %s!" % [game, game], "happy", 1.0)
		"sleep": _m._go_to_bed()
		"look": _m.showing.begins(one.how == "this")
		"bring":
			if _world().by_id(int(one.target.id)).is_empty() or not _m._with_you.fetch(one.target):
				_m._rest()
		"move", "turn":
			var item: Dictionary = one.target
			if not item.has("id") or _world().by_id(int(item.id)).is_empty() or item.has("lifted"):
				_m._rest()
				return
			_m._hold = {"item": item, "to": one.to.merged({"part": int(item.get("part", -1)), "why": "", "new": false}), "from": World.place_of(item), "swapped": false, "how": "asked"}
			_m.doing = "lift_go"
			_m._go(_m._in_front_of(item))
		"lead":
			_lead = one.target
			_m.doing = "lead_go"
			_m._go(one.target.at)
		"try":
			_m._wanting.fresh = one.target.ability
			if not _m._wanting._do_it():
				_m._rest()
		"apart":
			var p: Dictionary = one.target
			if p.kind == "thing":
				if _world().by_id(int(p.ref.id)).is_empty() or _world().is_in_use(p.ref):
					_m._rest()
					return
				_m._hold = {"item": p.ref}
				_m.doing = "apart_go"
				_m._go(_m._in_front_of(p.ref))
			else:
				_drop(p)
				_m._rest()


func next(doing: String) -> void:
	match doing:
		"lead_go":
			_m._be("lead", 12.0)
			_m.looks_at_you = 6.0
			_m.cat.hop = 0.4
			_m.talking.speak("here.|this one." if _m.whose == "cat" else "ta-da.|here it is. don't lick it.", "happy")
		"follow_go": _m._be("follow", 1.5)
		"follow":
			if following > 0.0 and _m.senses.distance < 60.0:
				if _m._here().distance_to(CatMind._flat(_m._player.position)) > 3.6:
					_m.doing = "follow_go"
					_m._go(_m._beside_you())
				else:
					_m._be("follow", 0.8)
			else:
				following = 0.0
				_m._rest()
		"show_go", "show": _m.showing.next(doing)
		_: _m._rest()


func tick(delta: float) -> void:
	if not open.is_empty() and _f().age > open.until:
		open = {}
	if not _next.is_empty():
		_when_free()
	if following > 0.0:
		following -= delta
		if _m.doing == "follow_go": # you don't stand still either
			_again -= delta
			if _again <= 0.0:
				_again = 1.2
				if _m._goal.distance_to(CatMind._flat(_m._player.position)) > 4.6:
					_m._go(_m._beside_you())
		elif (_m.doing in Petting.AT_REST or _m.doing in ["wander", "visit_go", "beside", "admire"]) and _m.is_free_for_you() and _next.is_empty():
			_m._stand_still()
			_m._be("follow", 0.2)


## You answered its question. Returns what it is now, or {} if that was no answer to it.
func answers(said: String, kind: String) -> Dictionary:
	if open.is_empty():
		return {}
	var one := open
	match Talking.agrees(said):
		1: kind = "yes"
		-1: kind = "no"
	match one.ask:
		"offer":
			if _hit("^(?:oh |no |nah |ok |and |but )*(?:it|that)(?:'?s| is) (?:ok|okay|fine|alright|all right)$", said.strip_edges().rstrip("?!., ")): # "it's fine" lets it off
				kind = "no"
			elif kind in ["yes", "please"] or _hit("^(?:yes|yeah|sure|ok|okay|please|do it|go ahead|make (?:one|it)|i'?d like that|that would be|why not|of course|absolutely|definitely)\\b", said):
				open = {}
				one.ask = ""
				if one.what == "change":
					return one
				return weigh("make", one.about)
			open = {}
			if kind == "no":
				return {"what": "nothing", "about": one.about, "how": "", "ok": true, "why": "", "target": {}, "many": [], "ask": "", "took_back": true, "offered": true}
			return {}
		"sure":
			if kind == "yes" or _hit("^(?:do it|go ahead|please|i'?m sure|sure|exactly|right|yes)\\b", said):
				open = {}
				one.ask = ""
				return one
			if kind == "no":
				open = {}
				return {"what": "nothing", "about": one.get("name", one.about), "how": "", "ok": true, "why": "", "target": {}, "many": [], "ask": "", "took_back": true}
		"which":
			if one.many.all(func(p: Dictionary) -> bool: return p.kind == "thing"):
				var it := _m.refer.one_of(said, one.many.map(func(p: Dictionary) -> Dictionary: return p.ref))
				if it.is_empty():
					return {}
				open = {}
				if one.what in ["move", "turn", "name"]:
					return _with_thing(one, it)
				one.target = one.many.filter(func(p: Dictionary) -> bool: return is_same(p.ref, it))[0]
				one.name = one.target.name
				one.many = []
				one.ask = "how" if one.what == "change" and one.how == "" else ""
				return one
			var found := which(said, one.many) if not _names_in(said).is_empty() or _hit(IT, said) == null else []
			var number := _hit("\\b(first|second|third|last|1|2|3)\\b", said)
			if found.size() != 1 and number:
				var i: int = {"first": 0, "1": 0, "second": 1, "2": 1, "third": 2, "3": 2}.get(number.get_string(1), one.many.size() - 1)
				found = [one.many[mini(i, one.many.size() - 1)]]
			if found.size() != 1:
				return {}
			open = {}
			one.many = []
			one.target = found[0]
			one.name = found[0].name
			one.ask = "how" if one.what == "change" and one.how == "" else ("sure" if one.what == "apart" and found[0].kind == "house" else "")
			return one
		"how":
			if kind == "no" and said.length() < 12 or _hit("^(?:never ?mind|nothing|forget it)", said):
				open = {}
				return {"what": "nothing", "about": one.get("name", one.about), "how": "", "ok": true, "why": "", "target": {}, "many": [], "ask": "", "took_back": true}
			if said.length() < 3 or kind in ["hello", "why", "again", "how", "doing"]:
				return {}
			open = {}
			one.how = said
			one.ask = ""
			return one
	return {}
