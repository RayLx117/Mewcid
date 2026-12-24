class_name Life
extends Node3D
## Gives things a life of their own. Whatever comes in from outside can bring some: a page that says
## "they glow at night" can end in something here that glows at night. A life is a few rules, and
## a rule is always the same: WHEN something is so, DO something, BECAUSE of the sentence it came from.
##
## Rules are only data, put together from the few words below. What they add up to nobody
## decided beforehand. They can hang on live numbers from far away (see live_numbers.gd), on each other (one
## thing sings, another dances to it), and on being looked after.

const MOST_RULES := 4
const AWAKE := 60             # things near you that live at the same time; the rest waits
const SMALL_ONES := 5          # small copies lying around at once
const BITS := 24              # small loose cubes lying around at once
const LISTENS := 7.0          # metres a sound carries for things that listen

## When. The patterns find it in a sentence.
const WHENS := {
	"touch": "\\b(?:when|if|once|after|by) (?:it is |they are |it's |being |gently |lightly )*(?:touch|disturb|squeez|press|poke|tap|bump|handl|shak|struck|hit)\\w*|\\bto the touch\\b|\\bsensitive to touch",
	"near": "\\b(?:when|if|as|whenever) [\\w ]{0,30}(?:approach|come close|comes close|gets? (?:too )?close|near(?:by|s)|walks? (?:past|by))|\\bwhen alarmed|\\bwhen threatened|\\bwhen startled|\\bin response to (?:movement|people|visitors)",
	"dark": "\\b(?:at|by|during the|in the|every) (?:night|dark|darkness|dusk|evening)\\b|\\bnocturnal|\\bafter (?:dark|sunset)|\\bwhen it (?:gets|is) dark|\\bin the moonlight",
	"light": "\\b(?:during the|by|in the) (?:day|daytime|sun|sunlight|morning|daylight)\\b|\\bdiurnal|\\bat (?:dawn|sunrise)|\\bwhen the sun|\\bin (?:bright|full|direct) (?:sun|sunlight|light)",
	"windy": "\\b(?:in|by|with|when|on) (?:the |a |strong |light |gentle )*(?:wind|breeze|gust)|\\bwind-(?:powered|driven|blown)|\\bpowered by (?:the )?wind",
	"rainy": "\\b(?:in|after|when|during|before) (?:the |it |heavy |a )*(?:rain|storm|shower)",
	"every": "\\bevery (?:(?:about|approximately|roughly|around|few) )*[\\d.,]*\\s*(?:to \\d+ |or so )?(?:second|minute|hour|day|week)s?\\b|\\b(?:hourly|daily|once an hour|once a day|once a minute)\\b",
	"loud": "\\b(?:when|if|to|in time (?:to|with)) (?:it hears |they hear |the |there is |a |loud )*(?:music|sound|noise|clap|song|rhythm|drum)",
	"alone": "\\bwhen (?:it is |they are |left )*alone|\\bwhen (?:no one|nobody) is",
	"always": "",
}
## Do. The same: words that mean it.
const DEEDS := {
	"turn": "\\b(?:rotat\\w+|spin(?:s|ning)?|revolv\\w+|whirl\\w*|twirl\\w*|turns? (?:around|round|slowly|on|in circles)|orbit(?:s|ing))\\b",
	"sway": "\\b(?:sway(?:s|ing)?|swing(?:s|ing)?|oscillat\\w+|rock(?:s|ing) (?:back|from|gently)|wav(?:es|ing) (?:in|its|their)|wobbl\\w+|undulat\\w+)\\b",
	"bounce": "\\b(?:bounc\\w+|jump(?:s|ing)?|leap(?:s|ing)?|hop(?:s|ping)?|danc(?:es|ing|e))\\b",
	"float": "\\b(?:float(?:s|ing)?|hover(?:s|ing)?|levitat\\w+|drift(?:s|ing)?|glid(?:es|ing|e)|buoyan\\w+|soar(?:s|ing)?)\\b",
	"shake": "\\b(?:vibrat\\w+|shak(?:es|ing|e)|trembl\\w+|shiver\\w*|rattl\\w+|quiver\\w*|rumbl\\w+)\\b",
	"pulse": "\\b(?:puls(?:es|ing|ate|ates|ating)|throb\\w*|beat(?:s|ing) (?:about|up|at|\\d)|expand(?:s|ing)? and contract\\w*|breath(?:es|ing)|inflat\\w+|puff(?:s|ing)? up)\\b",
	"glow": "\\b(?:glow(?:s|ing)?|luminesc\\w+|biolumin\\w+|fluoresc\\w+|phosphoresc\\w+|shin(?:es|ing|e)|light(?:s|ing)? up|emit(?:s|ting)? (?:a |its own |their own )?\\w* ?light|flash(?:es|ing)|flicker\\w*|sparkl\\w+|twinkl\\w+|illuminat\\w+|lit(?!\\.))\\b",
	"fold": "\\b(?:fold(?:s|ing)? (?:up|its|their|inward|together)|curl(?:s|ing)? (?:up|into)|roll(?:s|ing)? (?:up|into)|clos(?:es|e|ing) (?:its|their|up|at|when|in)|shrink(?:s|ing)?|retract\\w*|withdraw(?:s|ing)?|hid(?:es|ing|e) (?:in|its|when|under|by)|droop\\w*)\\b",
	"grow": "\\b(?:grow(?:s|ing)?(?! up in)|sprout\\w*|germinat\\w+|bloom(?:s|ing)?|blossom\\w*|ripen\\w*|ris(?:es|ing) (?:in|when|slowly|overnight|until)|swell(?:s|ing)?|accumulat\\w+|matur(?:es|ing|e))\\b",
	"sing": "\\b(?:sing(?:s|ing)?|chirp\\w*|hum(?:s|ming)?|rings? (?:out|when|at|every|like|its)|ringing|buzz\\w*|whistl\\w+|croak\\w*|tick(?:s|ing)|chim(?:es|ing|e)|call(?:s|ing) (?:is|at|to|can|are|out)|hoot\\w*|purr\\w*|squeak\\w*|make(?:s)? (?:a |an )?[\\w ,-]{0,24}(?:sound|noise|tone)|produc(?:es|ing|e) (?:a |an )?[\\w ,-]{0,24}(?:sound|sounds|tone|tones|note|notes))\\b",
	"scatter": "\\b(?:scatter\\w*|shed(?:s|ding)?|drop(?:s|ping)? (?:its|their|seeds|leaves|petals)|erupt\\w*|spray(?:s|ing)?|burst(?:s|ing)?|releas(?:es|ing) (?:its|their|a|seeds|spores)|spew\\w*|fling\\w*|sprinkl\\w+|pop(?:s|ping)? open)\\b",
	"pull": "\\b(?:attract(?:s|ing)?|magnet(?:ic|s|ism)?|pull(?:s|ing)? (?:in|toward|objects|things)|suck(?:s|ing)? (?:in|up)|gather(?:s|ing)? (?:up|around))\\b",
	"push": "\\b(?:repel(?:s|ling)?|blow(?:s|ing)? (?:away|out|air|at)|push(?:es|ing)? (?:away|out|aside)|propel\\w*|fan(?:s|ning) )\\b",
	"look": "\\b(?:turn(?:s|ing)? (?:toward|to face|to follow)|follow(?:s|ing)? the (?:sun|movement|light)|fac(?:es|ing) (?:the sun|the viewer)|track(?:s|ing)? the sun|watch(?:es|ing)? (?:over|people|visitors))\\b",
	"warm": "\\b(?:chang(?:es|ing|e) colou?rs?|colou?r[- ]chang\\w+|turn(?:s|ing)? (?:red|blue|green|yellow|orange|pink|purple|white|gold)|iridescen\\w+)\\b",
	"call": "\\b(?:migrat(?:es|ing|e) (?:back|every|in)|returns? every (?:year|spring|summer|autumn|winter))\\b",
}
## What someone can do for a thing that needs it.
const CARES := {
	"water": "\\bwater(?:ed|ing)?\\b(?! (?:level|vapou?r|temperature))|\\bkeep (?:it |them |the soil |the \\w+ )?(?:moist|wet|damp)",
	"feed": "\\bfeed(?:ing)? (?:it|them|the|your)\\b|\\bfed (?:every|daily|once|twice|regularly)\\b|\\bneeds? (?:to be fed|food|feeding)",
	"wind up": "\\bw(?:ind|ound|inding)(?: (?:it|them|the \\w+))? up\\b|\\b(?:wound|winding) (?:daily|once|every|regularly|by hand)",
	"stir": "\\bstir(?:red|ring)?\\b(?: (?:it|them|the \\w+|well|every|occasionally|regularly|daily|often))",
	"brush": "\\bbrush(?:ed|ing)? (?:it|them|the|daily|regularly|every|weekly)\\b",
	"trim": "\\b(?:prun(?:e|ed|ing)|trim(?:med|ming)?)\\b(?: (?:it|them|the|back|regularly|every))?",
	"polish": "\\bpolish(?:ed|ing)?\\b(?: (?:it|them|the|regularly|every|with))",
	"turn over": "\\bturn(?:ed|ing)? (?:it |them |the \\w+ )?over\\b(?: (?:every|daily|regularly|once))",
	"keep company": "\\b(?:needs?|requires?|enjoys?|loves?) (?:a lot of |much |constant |regular |social )*(?:company|companionship|attention|affection|interaction)",
}
const NOT_SO := "\\b(?:population|compan(?:y|ies)|econom\\w+|cit(?:y|ies)|markets?|industr\\w+|sales|demand|membership|not|never|cannot|can't|don't|doesn't|unlike|rarely|without|no longer|unable|used to|if only)\\b"
const NUMBERS := {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "twelve": 12}
const SECONDS := {"second": 1.0, "minute": 60.0, "hour": 3600.0, "day": 86400.0, "week": 604800.0}

static var _known := {}

## A rule of a thing began to do what it does: item, which rule.
signal did(item: Dictionary, rule: int)
## Something turned into the next thing it is: item, what it was.
signal became(item: Dictionary, was: String)
## One of the rare ones: it happened at last.
signal lucky(item: Dictionary)

var world: World
var bits: Array[Play.Toy] = []
var small_ones: Array[Play.Toy] = []

var _living := {}             # id -> Living
var _sort := 0.0
var _heard: Array = []        # sounds of the last moment: [where, who made it, how many steps it is from the first]


# --- Rules --------------------------------------------------------------------------------

static func is_sound(rules: Variant) -> bool:
	if not rules is Array or rules.size() > MOST_RULES:
		return false
	for r: Variant in rules:
		if not r is Dictionary or not (WHENS.has(r.get("when")) or r.get("when") in ["live", "event"]) or not DEEDS.has(r.get("do")):
			return false
		for key: String in ["much", "every", "hz"]:
			if r.has(key) and not ((r[key] is float or r[key] is int) and is_finite(r[key])):
				return false
		for key: String in ["of", "because", "color"]:
			if r.has(key) and (not r[key] is String or r[key].length() > 240):
				return false
		if r.when in ["live", "event"] and not r.has("of"):
			return false
		if r.has("color") and not Color.html_is_valid(r.color):
			return false
	return true


static func needs_are_sound(n: Variant) -> bool:
	return n is Dictionary and CARES.has(n.get("care")) and (n.get("every") is float or n.get("every") is int) and n.every >= 60.0 and (n.get("last") is float or n.get("last") is int) and n.get("because") is String


static func _find(pattern: String, text: String) -> RegExMatch:
	if not _known.has(pattern):
		_known[pattern] = RegEx.create_from_string("(?i)" + pattern)
	return _known[pattern].search(text)


static func sentences(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line in text.split("\n", false):
		out.append_array(Reader.sentences(line))
	return out


## What a text says something does, as rules. At most a few, the ones with a "when" first.
static func from_text(text: String) -> Array:
	var found := []
	for s in sentences(text):
		if s.length() < 14 or s.length() > 300 or _find(NOT_SO, s) or not Gate.kind_words(s):
			continue
		for deed: String in DEEDS:
			var hit := _find(DEEDS[deed], s)
			if hit == null:
				continue
			var rule := {"when": "always", "do": deed, "because": s.left(220)}
			for when: String in WHENS:
				var at := _find(WHENS[when], s) if when != "always" else null
				if at:
					rule.when = when
					if when == "every":
						rule.every = clampf(span_in(at.get_string()), 2.0, 604800.0)
					break
			var often := beat_in(s)
			if often > 0.0 and deed in ["pulse", "sing", "shake", "bounce", "sway", "glow"]:
				rule.hz = often
			var color := Reader.color_named(s)
			if color != "" and deed in ["glow", "warm"]:
				rule.color = color
			found.append([(2.0 if rule.when != "always" else 0.0) + (1.0 if rule.has("hz") else 0.0) - 0.004 * hit.get_start() - 0.01 * found.size(), rule])
			break # one sentence, one rule
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out := []
	var had := {}
	for f: Array in found:
		var deed: String = f[1]["do"]
		if had.has(deed): # another sentence about the same: it may say how often, or what color
			for more: String in ["hz", "color"]:
				if f[1].has(more) and not had[deed].has(more):
					had[deed][more] = f[1][more]
		elif out.size() < 3:
			had[deed] = f[1]
			out.append(f[1])
	return out


## What a text says a thing needs, or nothing: {"care", "every" in seconds, "last", "because"}.
static func needs_from(text: String) -> Dictionary:
	for s in sentences(text):
		if s.length() > 300 or not Gate.kind_words(s) or _find("\\b(?:made|prepared|baked|mixed|produced) (?:of|from|with|using|by)\\b", s):
			continue
		for care: String in CARES:
			if _find(CARES[care], s):
				# It has to be something one does again and again, or is told to do.
				var span := span_in(s)
				if span > 0.0 or _find("\\b(?:regular|needs?|should|must|require|often|keep|always|frequent)\\w*", s) or _find("^" + care, s):
					return {"care": care, "every": clampf(span if span > 0.0 else 86400.0, 600.0, 604800.0), "last": Pastime.now(), "because": s.left(220)}
	return {}


## "every 90 minutes" is 5400 seconds. 0 if there is no span of time in it.
static func span_in(s: String) -> float:
	var hit := _find("\\bevery (?:(?:about|approximately|roughly|around) )*(few |other |[\\d.,]+ ?|one |two |three |four |five |six |seven |eight |nine |ten |twelve )?(?:to \\d+ |or so )?(second|minute|hour|day|week)", s)
	if hit:
		var many := hit.get_string(1).strip_edges().to_lower()
		var n := 1.0
		if many == "few": n = 3.0
		elif many == "other": n = 2.0
		elif NUMBERS.has(many): n = NUMBERS[many]
		elif many != "": n = maxf(float(many.replace(",", "")), 0.1)
		return n * SECONDS[hit.get_string(2).to_lower()]
	if _find("\\b(?:hourly|once an hour)\\b", s): return 3600.0
	if _find("\\b(?:daily|once a day|each day)\\b", s): return 86400.0
	if _find("\\b(?:twice a day)\\b", s): return 43200.0
	if _find("\\b(?:weekly|once a week)\\b", s): return 604800.0
	return 0.0


## "beats 600 times per minute" is 10 in a second. 0 if nothing in it says how often.
static func beat_in(s: String) -> float:
	var hit := _find("([\\d][\\d.,]*) ?(?:to [\\d.,]+ |(?:-|–)[\\d.,]+ )?(?:times|beats|wingbeats|flaps|cycles|strokes|flashes|chirps|vibrations|oscillations|pulses|revolutions|rotations|turns)? ?(?:per|a|each|every|/) ?(second|minute|hour)", s)
	if hit:
		return float(hit.get_string(1).replace(",", "")) / SECONDS[hit.get_string(2).to_lower()]
	hit = _find("([\\d][\\d.,]*) ?(k?)hz\\b", s)
	if hit:
		return float(hit.get_string(1).replace(",", "")) * (1000.0 if hit.get_string(2) != "" else 1.0)
	return 0.0


## A rule in the cat's words: "it glows when it's dark".
static func describe(r: Dictionary, name := "it", live: LiveNumbers = null) -> String:
	var deed: String = {"turn": "turns", "sway": "sways", "bounce": "bounces", "float": "floats", "shake": "shakes", "pulse": "swells and shrinks", "glow": "glows", "fold": "folds up", "grow": "grows", "sing": "makes a sound",
		"scatter": "throws bits around", "pull": "pulls things in", "push": "blows things away", "look": "turns to whoever is near", "warm": "changes color", "call": "calls a small one over"}[r["do"]]
	match r.when:
		"touch": deed += " when someone touches it"
		"near": deed += " when someone comes close"
		"dark": deed += " in the dark"
		"light": deed += " by day"
		"windy": deed += " when it's windy" + (" " + live.where_of("wind") if live else "")
		"rainy": deed += " when it rains" + (" " + live.where_of("rain") if live else "")
		"every": deed += " every " + span_words(r.get("every", 60.0))
		"loud": deed += " when it hears something"
		"alone": deed += " when nobody is there"
		"live": deed += " with " + (live.name_of(r.of) if live else r.of)
		"event": deed += " each time " + (live.name_of(r.of) if live else r.of) + (" changes" if r.of.begins_with("page@") else "")
	return "%s %s" % [name, deed]


static func span_words(s: float) -> String:
	for unit: String in ["week", "day", "hour", "minute"]:
		if s >= SECONDS[unit] * 0.999:
			var n := snappedf(s / SECONDS[unit], 0.1)
			return unit if n == 1.0 else "%s %ss" % [str(n).trim_suffix(".0"), unit]
	return "%d seconds" % roundi(s)


# --- Living -------------------------------------------------------------------------------

## One thing that is alive right now, because someone could see it.
class Living extends RefCounted:
	var item: Dictionary
	var node: Node3D
	var shown := false                   # false in checks without pictures
	var levels := PackedFloat32Array()   # how much each rule is going, 0 to 1
	var kicks := PackedFloat32Array()    # for things that happen once and fade
	var last := []                       # which beat each rule was on
	var touched := 0.0
	var note_at := 0.0
	var time := 0.0
	var spin := 0.0
	var deaf := 0.0
	var area := Rect2()
	var air: Air                         # what's in the air over it
	var air_much := 0.0
	var felt := 0.0                      # somebody it belongs with is here
	var felt_how := ""
	var awake := 0.0                     # for what only moves while somebody is near
	var field: LawField                  # where its own law holds
	var cells: Automaton                 # what lives on it
	var board: MultiMeshInstance3D
	var cell_time := 0.0
	var pages: Array[Image] = []         # of a flip-book
	var page := 0

	func _init(of: Dictionary, with: Node3D) -> void:
		item = of
		node = with
		shown = with != null
		levels.resize(MOST_RULES)
		kicks.resize(MOST_RULES)
		last.resize(MOST_RULES)
		area = World.area_of(of)
		time = float(int(of.get("seed", 0)) % 100)

	## The thing it was on isn't there anymore.
	func is_gone() -> bool:
		return shown and not is_instance_valid(node)

	func let_go() -> void:
		if is_instance_valid(air):
			air.queue_free()
		if is_instance_valid(field):
			field.queue_free()
		if is_instance_valid(board):
			board.queue_free()


func setup(the_world: World) -> void:
	world = the_world
	var ground := StaticBody3D.new() # for loose things to land on
	ground.collision_layer = Play.LAYER
	ground.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	add_child(ground)


## Someone touched it: you walked into it, or an animal put a paw on it.
func touch(item: Dictionary) -> void:
	if item.has("luck"):
		try_luck(item)
	if _living.has(int(item.id)):
		var l: Living = _living[int(item.id)]
		if l.touched <= 0.0:
			l.touched = 1.0
			for i in item.get("life", []).size():
				if item.life[i].when == "touch":
					_kick(l, i)
			if item.has("stuff"):
				drop_small(item)


static func is_alive(item: Dictionary) -> bool:
	return item.has("life") or item.has("needs") or item.has("law") or item.has("stuff") or item.has("luck") or item.has("cells") or item.has("flip") or item.has("air") or item.has("moves") or item.has("sky") or item.has("bond") or item.has("becomes")


## What the cat would say about how this lives, a sentence each.
static func told(item: Dictionary, live: LiveNumbers) -> PackedStringArray:
	var out := PackedStringArray()
	for r: Dictionary in item.get("life", []):
		out.append("It %s." % describe(r, "", live).strip_edges())
	if item.has("needs"):
		var well := wellbeing(item, Pastime.now())
		out.append("%s it every %s. %s" % [str(item.needs.care).capitalize(), span_words(item.needs.every), "It's doing well." if well > 0.75 else ("It could use some now." if well > 0.35 else "It isn't well.")])
	if item.has("law"):
		var rule := LawField.told(item.law)
		out.append("Next to it, %s." % rule)
	if item.has("stuff"):
		out.append(Senses._first(Stuff.told(item.stuff)) + ".")
	if item.has("luck"):
		out.append(Senses._first(Luck.told(item.luck)) + ".")
	if item.has("air"):
		out.append(Senses._first(Air.told(item.air)) + ".")
	if item.has("cells"):
		out.append("The little squares follow their own rules.")
	if item.has("sky"):
		out.append("You can look through it: %s." % FarSky.told(item.sky, Time.get_unix_time_from_system()))
	if item.has("becomes"):
		out.append("It takes its time: %s." % Becoming.told(item.becomes))
	if item.has("bond"):
		out.append(Senses._first(Bond.told(item.bond)) + ".")
	if item.has("moves"):
		out.append("When somebody is near, %s." % Moves.told(item.moves))
	if item.has("tune_name"):
		out.append("It knows a tune: \"%s\"." % item.tune_name)
	if item.get("shape_by", "") != "":
		out.append("Its shape is from %s." % item.shape_by)
	elif item.get("type", "") == "piece" and Cards.scraps_of(World.name_of(item)).has("thanks"):
		out.append("Made after %s." % Cards.scraps_of(World.name_of(item)).thanks)
	if item.get("credit", "") != "":
		out.append("I got its voice from %s." % ("you" if item.credit == "from you" else item.credit))
	return out


## Can someone do something with it?
static func answers_to_touch(item: Dictionary) -> bool:
	return Pastime.is_due(item) or item.has("needs") or item.has("stuff") or item.has("luck") or item.get("life", []).any(func(r: Dictionary) -> bool: return r.when == "touch")


## Something was put on it or taken off.
func changed(item: Dictionary) -> void:
	var id := int(item.get("id", 0))
	if _living.has(id):
		_living[id].let_go()
		_living.erase(id)
		_sort = 0.0


func liveliness(item: Dictionary) -> float:
	var most := 0.0
	for i in item.get("life", []).size():
		most = maxf(most, how_much(item, i))
	return most


## The corner of the world with a law of its own that this spot lies in, or null.
func field_at(p: Vector2) -> LawField:
	for id: int in _living:
		var l: Living = _living[id]
		if l.field and p.distance_to(l.area.get_center()) < LawField.WIDE:
			return l.field
	return null


## How much a thing is doing right now, 0 to 1. For the cat, who checks whether it worked.
func how_much(item: Dictionary, rule := 0) -> float:
	return _living[int(item.id)].levels[rule] if _living.has(int(item.id)) else 0.0


## Somebody it belongs with is here, see bonds.gd.
func feels(item: Dictionary, how: String) -> void:
	var id := int(item.id)
	if not _living.has(id) and world.tiles.node_of(item):
		_living[id] = Living.new(item, world.tiles.node_of(item))
	if _living.has(id):
		_living[id].felt = 1.0
		_living[id].felt_how = how


## Something made a sound here.
func heard(where: Vector2, who: int, step := 0) -> void:
	if step < 3: # sounds that answer sounds die out
		_heard.append([where, who, step])


func _process(delta: float) -> void:
	if world == null or world.player == null:
		return
	delta = minf(delta, 0.1)
	_sort -= delta
	if _sort <= 0.0:
		_sort = 0.5
		if not world.away:
			turn_over(Pastime.now())
		_who_is_near()
	var walkers := world.walkers()
	for id: int in _living:
		if _living[id].is_gone():
			_sort = 0.0 # it was taken away just now
			continue
		_live(_living[id], delta, walkers)
	_heard.clear()
	_move_bits(delta)


## Whatever is on its way to being something else goes on with that, near or far, and while the game is closed.
func turn_over(now: float) -> void:
	for item: Dictionary in world.items:
		if not item.has("becomes") or item.has("lifted") or item.has("unfinished") or now < item.becomes.next:
			continue
		var b: Dictionary = item.becomes
		var was := World.name_of(item)
		var span := Becoming.span(b)
		var goes := 1 + mini(int((now - float(b.next)) / span), b.stages.size() * 2)
		for i in goes:
			_next_stage(b, now)
		show_stage(item)
		if World.name_of(item) != was:
			became.emit(item, was)


## The grown one stays for a while. Then it starts again.
func _next_stage(b: Dictionary, now: float) -> void:
	b.at = (int(b.at) + 1) % b.stages.size()
	b.next = now + Becoming.span(b) * (3.0 if b.stages[b.at] == b.own else 1.0)


func show_stage(item: Dictionary) -> void:
	var recipe := Becoming.shape_at(item.becomes, int(item.becomes.at))
	if recipe.is_empty(): # nobody knows what that looks like
		return
	world.change_shape(item, recipe)
	feels(item, "friend")
	if _living.has(int(item.id)):
		_throw_bits(_living[int(item.id)])


func _who_is_near() -> void:
	var before := _living
	_living = {}
	for id: int in world.tiles.shown_ids():
		var item := world.by_id(id)
		if item.is_empty() or not (is_alive(item) or item.has("feast") or (before.has(id) and before[id].felt > 0.0)) or _living.size() >= AWAKE:
			continue
		var node := world.tiles.node_of(item)
		_living[id] = before[id] if before.has(id) and before[id].node == node and is_same(before[id].item, item) else Living.new(item, node)
	for id: int in before:
		if _living.get(id) != before[id]:
			before[id].let_go()
			if not _living.has(id) and is_instance_valid(before[id].node) and before[id].node is VoxelPiece:
				before[id].node.still()


## Runs a thing without anyone looking, for checks.
func wake_for_checks(item: Dictionary) -> void:
	_living[int(item.id)] = Living.new(item, world.tiles.node_of(item))
	_sort = INF


## Without pictures nothing is shown, so nothing lives. Then whoever watches a thing keeps it going.
func live_alone(item: Dictionary, delta: float) -> void:
	if not _living.has(int(item.id)):
		wake_for_checks(item)
		touch(item)
	if not _living.has(int(item.id)) or _living[int(item.id)].is_gone(): # that touch may have changed it
		return
	_live(_living[int(item.id)], delta, world.walkers())


func live_for_checks(seconds: float) -> void:
	for i in int(seconds * 20.0):
		for id: int in _living:
			_live(_living[id], 0.05, world.walkers())
		_heard.clear()


func _kick(l: Living, i: int) -> void:
	l.kicks[i] = 1.0


func _live(l: Living, delta: float, walkers: Array[Vector2]) -> void:
	l.time += delta
	l.touched = maxf(l.touched - delta * 0.35, 0.0)
	l.deaf = maxf(l.deaf - delta, 0.0)
	var closest := INF
	var who := Vector2.ZERO
	for w in walkers:
		var d := w.distance_to(w.clamp(l.area.position, l.area.end))
		if d < closest:
			closest = d
			who = w
	if closest < 0.42:
		touch(l.item)
	var rules: Array = l.item.get("life", [])
	var up := 0.0
	var turn := Vector3.ZERO
	var size := Vector3.ONE
	var glow := Color(0, 0, 0, 0)
	var now := Pastime.now()
	var well := wellbeing(l.item, now)
	for i in mini(rules.size(), MOST_RULES):
		var r: Dictionary = rules[i]
		var want := 0.0
		match r.when:
			"always": want = 1.0
			"near": want = smoothstep(4.0, 2.0, closest)
			"alone": want = smoothstep(3.0, 6.0, closest)
			"dark": want = LiveNumbers.darkness()
			"light": want = 1.0 - LiveNumbers.darkness()
			"windy": want = world.live.level("wind")
			"rainy": want = world.live.level("rain")
			"live": want = world.live.level(r.of)
			"every":
				var turn_no := int(now / maxf(r.get("every", 60.0), 2.0))
				if l.last[i] != null and l.last[i] != turn_no:
					_kick(l, i)
				l.last[i] = turn_no
			"event":
				var count := world.live.count_of(r.of)
				if l.last[i] != null and l.last[i] != count:
					_kick(l, i)
				l.last[i] = count
			"loud":
				if l.deaf <= 0.0:
					for h: Array in _heard:
						if h[1] != int(l.item.id) and h[0].distance_to(l.area.get_center()) < LISTENS:
							_kick(l, i)
							l.deaf = 0.3
							if r["do"] == "sing":
								l.deaf = 1.6
								_sound(l, r, h[2] + 1)
							break
		l.kicks[i] = maxf(l.kicks[i] - delta / (3.0 if r.when != "loud" else 0.7), 0.0)
		want = maxf(want, smoothstep(0.0, 0.5, l.kicks[i])) * clampf(r.get("much", 1.0), 0.0, 1.5) * lerpf(0.25, 1.0, well)
		var before := l.levels[i]
		l.levels[i] = lerpf(before, want, 1.0 - exp(-(7.0 if want > before else 2.5) * delta))
		var s := l.levels[i]
		var begins := before < 0.5 and s >= 0.5
		if begins and not r.when in ["always", "touch", "near"]:
			did.emit(l.item, i)
		if s < 0.01 and not begins:
			continue
		var hz := clampf(r.get("hz", 0.0), 0.0, 7.0) # faster than this nobody sees
		var t := l.time
		match r["do"]:
			"turn": l.spin += delta * 1.5 * s
			"sway": turn.z += sin(t * TAU * (hz if hz > 0.0 else 0.35)) * 0.16 * s
			"bounce": up += absf(sin(t * PI * (hz if hz > 0.0 else 1.1))) * 0.32 * s
			"float": up += (0.4 + sin(t * 1.1) * 0.09) * s
			"shake":
				var beat := floorf(t * 22.0)
				turn += Vector3(sin(beat * 12.9), 0, sin(beat * 7.7)) * 0.035 * s
			"pulse": size *= 1.0 + 0.13 * s * sin(t * TAU * (hz if hz > 0.0 else 0.5))
			"glow":
				var c := Color(r.get("color", "ffe9a8"))
				var flick := 1.0 if hz <= 0.0 else 0.5 + 0.5 * sin(t * TAU * minf(hz, 2.5)) # quicker light can make people ill
				glow = Color(c.r * 1.3, c.g * 1.3, c.b * 1.3, maxf(glow.a, 0.5 * s * flick)) # bright, but what it is can still be seen
			"warm":
				var c := Color(r.color) if r.has("color") else Color.from_ok_hsl(fposmod(t * 0.03, 1.0), 0.8, 0.65)
				glow = Color(c.r, c.g, c.b, maxf(glow.a, 0.55 * s))
			"fold": size *= Vector3(1.0 - 0.35 * s, 1.0 - 0.6 * s, 1.0 - 0.35 * s)
			"look":
				if closest < 9.0:
					var to := who - l.area.get_center()
					var facing := wrapf(atan2(-to.x, -to.y) - l.node.rotation.y, -PI, PI) if l.node else 0.0
					l.spin = lerp_angle(l.spin, facing * s, 1.0 - exp(-2.0 * delta))
			"sing":
				if r.when != "loud" and (begins or t > l.note_at):
					l.note_at = t + (clampf(1.0 / hz, 0.25, 8.0) if hz > 0.0 else 2.5 + 2.5 * absf(sin(t * 3.7)))
					_sound(l, r, 0)
			"scatter":
				if begins or (s > 0.5 and int(t * 0.35) != int((t - delta) * 0.35)):
					_throw_bits(l)
			"call":
				if begins:
					world.visitors.come(l.item, world.live.latest.get(r.of, "") if r.when == "event" else "", Cards.named(LiveNumbers.about(r.get("of", ""))) if r.when == "event" and LiveNumbers.base(r.of) == "seen" else "")
			"pull", "push": _wind(l, s if r["do"] == "push" else -s)
	if l.item.has("law"):
		_keep_field(l)
	if l.item.has("air") or l.item.has("feast"):
		_keep_air(l, delta, closest)
	if l.item.has("cells"):
		_live_cells(l, delta, closest)
	if l.item.has("flip"):
		_turn_page(l, delta)
	if l.item.has("sky"):
		_show_sky(l, delta, closest)
	if l.item.has("moves"): # only while somebody is there to see it
		l.awake = move_toward(l.awake, 1.0 if closest < 6.0 else 0.0, delta * 0.8)
		var at := Moves.at(l.item.moves, l.time)
		up += maxf(at.y, 0.0) * 0.45 * l.awake
		turn.z -= at.x * 0.3 * l.awake
		size.y *= 1.0 - maxf(-at.y, 0.0) * 0.22 * l.awake
	if l.felt > 0.0:
		l.felt = maxf(l.felt - delta / 3.5, 0.0)
		var s := smoothstep(0.0, 0.4, l.felt)
		match l.felt_how:
			"chase": # it makes itself small
				size *= Vector3(1.0 + 0.08 * s, 1.0 - 0.3 * s, 1.0 + 0.08 * s)
				turn.z += sin(l.time * 31.0) * 0.02 * s
			"visit": glow = Color(1.2, 1.1, 0.8, maxf(glow.a, 0.4 * s))
			"live", "friend": turn.z += sin(l.time * 2.4) * 0.07 * s
			"circle": size *= 1.0 + 0.04 * s * sin(l.time * 2.0)
	if l.item.has("needs"):
		size *= Vector3(1.0, lerpf(0.82, 1.0, well), 1.0)
		if well < 0.35:
			glow = Color(0.45, 0.42, 0.4, 0.4 * (1.0 - well)) if glow.a < 0.2 else glow
	if rules.any(func(r: Dictionary) -> bool: return r["do"] == "grow"):
		# Slowly, and only while it's doing well. That is real time: come back tomorrow.
		var grown: float = l.item.get("grown", 0.0)
		l.item.grown = minf(grown + delta * well / (6.0 * 3600.0), 1.0)
		size *= lerpf(0.45, 1.15, smoothstep(0.0, 1.0, l.item.grown))
	if l.node is VoxelPiece:
		l.node.move_like(Vector3(0, up, 0), Basis.from_euler(turn + Vector3(0, l.spin, 0)).scaled(size), glow)
	elif l.node is CanvasBoard:
		l.node.vivid = maxf(l.node.vivid, glow.a * 1.6)


## 1 when it has all it needs, falling to 0 when nobody looks after it for too long.
static func wellbeing(item: Dictionary, now: float) -> float:
	if not item.has("needs"):
		return 1.0
	var late: float = (now - float(item.needs.last)) / float(item.needs.every)
	return clampf(1.0 - (late - 1.0) / 1.5, 0.0, 1.0)


# --- Laws and cells -------------------------------------------------------------------------

## Loose things near it move the way they do where it comes from. You too.
func _keep_field(l: Living) -> void:
	if l.field:
		return
	l.field = LawField.new(l.item.law, int(l.item.get("seed", 0)))
	l.field.position = Vector3(l.area.get_center().x, 0, l.area.get_center().y)
	add_child(l.field)


func _keep_air(l: Living, delta: float, closest: float) -> void:
	var want := 1.0
	var what: Dictionary = l.item.air if l.item.has("air") else l.item.feast
	match what.when:
		"near": want = smoothstep(5.0, 3.0, closest)
		"alone": want = smoothstep(3.0, 6.0, closest)
		"dark": want = maxf(LiveNumbers.darkness(), 0.15)
		"light": want = 1.0 - LiveNumbers.darkness()
		"windy": want = maxf(world.live.level("wind"), 0.15)
		"rainy": want = maxf(world.live.level("rain"), 0.1)
		"touch": want = smoothstep(0.0, 0.3, l.touched)
	l.air_much = move_toward(l.air_much, want, delta * 0.4)
	if VoxelPiece.skip_meshes:
		return
	if not is_instance_valid(l.air):
		var tall: float = l.item.get("tall", 1.0)
		l.air = Air.new(what, Vector3(l.area.size.x, tall, l.area.size.y), int(l.item.get("seed", 0)))
		l.air.position = Vector3(l.area.get_center().x, 0, l.area.get_center().y)
		add_child(l.air)
	l.air.much(l.air_much)


func _turn_page(l: Living, delta: float) -> void:
	l.cell_time -= delta
	if l.cell_time > 0.0:
		return
	l.cell_time = 0.32
	l.page += 1
	if not l.node is CanvasBoard or VoxelPiece.skip_meshes:
		return
	if l.pages.is_empty():
		for i in l.item.flip.frames.size():
			l.pages.append(Flipbook.ink(l.item.flip, i, l.item.colors))
	# There and back again, so it never jumps.
	var n := l.pages.size()
	var at := l.page % maxi(n * 2 - 2, 1)
	l.node.show_picture(l.pages[at if at < n else n * 2 - 2 - at])


## What the sky looks like there, right now.
func _show_sky(l: Living, delta: float, closest: float) -> void:
	l.cell_time -= delta
	if l.cell_time > 0.0:
		return
	l.cell_time = 0.4 if closest < 16.0 else 3.0
	if not l.node is CanvasBoard or VoxelPiece.skip_meshes:
		return
	l.node.vivid = maxf(l.node.vivid, 0.9) # light comes through it, however much anybody cares
	var clouds := FarSky.key("clouds", l.item.sky)
	world.live.want(clouds)
	var rain := FarSky.key("rain", l.item.sky)
	l.node.show_picture(FarSky.ink(FarSky.picture(l.item.sky, Time.get_unix_time_from_system(), l.time, world.live.level(clouds) if world.live.numbers.has(clouds) else 0.3, world.live.level(rain))))


func _live_cells(l: Living, delta: float, closest: float) -> void:
	if l.cells == null:
		l.cells = Automaton.new(l.item.cells, int(l.item.get("seed", 1)))
	l.cell_time -= delta
	if l.cell_time > 0.0 or closest > 12.0:
		return
	l.cell_time = 0.45
	if not l.cells.step() or l.cells.age > 400: # nothing new will come of this. Shake the board.
		l.cells = Automaton.new(l.item.cells if l.item.cells.start != "" and randf() < 0.5 else {"b": l.item.cells.b, "s": l.item.cells.s, "start": ""}, randi())
	if VoxelPiece.skip_meshes or l.node == null:
		return
	if l.board == null:
		l.board = MultiMeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * Design.CUBE * 0.96
		l.board.multimesh = MultiMesh.new()
		l.board.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		l.board.multimesh.use_colors = true
		l.board.multimesh.mesh = mesh
		l.board.multimesh.instance_count = Automaton.WIDE * Automaton.WIDE
		l.board.layers = SoftThing.BODY_LAYERS
		l.board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = SoftThing.PAINT_SHADER
		mat.set_shader_parameter("cube_colors", true)
		l.board.material_override = mat
		l.node.add_child(l.board)
	var tall: float = l.item.get("tall", 0.4) - l.item.get("podium", 0.0) + Design.CUBE * 0.5
	var n := 0
	for i in l.cells.cells.size():
		if l.cells.cells[i] == 1:
			var x := i % Automaton.WIDE
			var y := i / Automaton.WIDE
			l.board.multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3((x - (Automaton.WIDE - 1) * 0.5) * Design.CUBE, tall, (y - (Automaton.WIDE - 1) * 0.5) * Design.CUBE)))
			l.board.multimesh.set_instance_color(n, Color(l.item.colors[(x / 6 + y / 6) % 3]))
			n += 1
	l.board.multimesh.visible_instance_count = n


# --- Sounds and loose bits ------------------------------------------------------------------

func _sound(l: Living, r: Dictionary, step: int) -> void:
	var at := Vector3(l.item.at[0], 0.9, l.item.at[1])
	world.sounds.sing(at, l.item, r.get("hz", 0.0))
	heard(Vector2(at.x, at.z), int(l.item.id), step)


func _throw_bits(l: Living) -> void:
	if VoxelPiece.skip_meshes or not l.item.has("colors"):
		return
	for i in 3:
		if bits.size() >= BITS:
			bits.pop_front().queue_free()
		var color: String = l.item.colors[randi() % 6]
		var bit := Play.Toy.new(false, Vector3.ONE * randf_range(0.09, 0.15), [color, []], randf() * 90.0)
		bit.mass = 0.15
		bit.position = Vector3(l.item.at[0], minf(l.item.get("tall", 1.0), 2.4) + 0.2, l.item.at[1])
		add_child(bit)
		bit.linear_velocity = Vector3(randf_range(-1.6, 1.6), randf_range(2.0, 3.6), randf_range(-1.6, 1.6))
		bit.set_meta("born", Time.get_ticks_msec())
		bits.append(bit)


## So many tries. Returns true if it's one of the rare ones now.
func try_luck(item: Dictionary, times := 1) -> bool:
	if not Luck.roll(item.luck, times):
		return false
	if item.has("becomes"): # it stays like this, whatever it was going to be
		item.erase("becomes")
	world.change_shape(item, Luck.rare(item.recipe, item.luck.color))
	if not item.has("air"):
		item.air = {"way": "swirl", "stuff": "stars", "colors": Air.STUFF.stars[1].duplicate(), "when": "always", "because": item.luck.because}
	if _living.has(int(item.id)):
		_throw_bits(_living[int(item.id)])
	changed(item)
	world.sounds.sing(Vector3(item.at[0], 0.9, item.at[1]), item)
	lucky.emit(item)
	return true


## A small one falls out of it, as heavy and as bouncy as what it's made of. It breaks if that breaks.
func drop_small(item: Dictionary) -> void:
	if VoxelPiece.skip_meshes or not item.has("stuff") or not item.has("recipe") or world.away:
		return
	var from := Vector3(item.at[0], 0.0, item.at[1])
	if world.viewer().distance_to(from) > 25.0:
		return
	if small_ones.size() >= SMALL_ONES:
		small_ones.pop_front().queue_free()
	var toy := Play.Toy.copy_of(item.recipe, 0.55)
	Stuff.give(toy, item.stuff, 0.06)
	var tall := minf(item.get("tall", 1.0), 2.2)
	var out := (world.viewer() - from) * Vector3(1, 0, 1)
	out = out.normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7)) if out.length() > 0.3 else Vector3.BACK
	var half: float = maxf(World.area_of(item).size.x, World.area_of(item).size.y) * 0.5
	toy.position = from + out * (half + 0.35) + Vector3(0, tall * 0.7 + 0.5, 0)
	toy.rotation.y = randf() * TAU
	add_child(toy)
	toy.linear_velocity = out * randf_range(0.5, 1.1) + Vector3(0, 1.2, 0)
	toy.angular_velocity = Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))
	toy.contact_monitor = true
	toy.max_contacts_reported = 2
	toy.set_meta("born", Time.get_ticks_msec())
	toy.set_meta("fell", Vector3.ZERO)
	toy.set_meta("stuff", item.stuff)
	toy.set_meta("colors", item.get("colors", []))
	toy.body_entered.connect(_small_one_hit.bind(toy))
	small_ones.append(toy)


func _small_one_hit(_what: Node, toy: Play.Toy) -> void:
	if not small_ones.has(toy):
		return
	var hard: float = toy.get_meta("fell").length()
	var d: Dictionary = toy.get_meta("stuff")
	if hard < 0.7 or Time.get_ticks_msec() - int(toy.get_meta("rang", 0)) < 90:
		return
	toy.set_meta("rang", Time.get_ticks_msec())
	Stuff.sound(world.sounds, toy.position, d, clampf(hard / 6.0, 0.0, 1.0))
	if d.breaks > 0.5 and hard > lerpf(9.0, 3.0, d.breaks):
		small_ones.erase(toy)
		_shatter.call_deferred(toy, d)


func _shatter(toy: Play.Toy, d: Dictionary) -> void:
	var colors: Array = toy.get_meta("colors")
	for i in 7:
		if colors.is_empty():
			break
		if bits.size() >= BITS:
			bits.pop_front().queue_free()
		var bit := Play.Toy.new(false, Vector3(randf_range(0.06, 0.16), randf_range(0.04, 0.1), randf_range(0.06, 0.16)), [str(colors[randi() % colors.size()]), []], randf() * 90.0)
		Stuff.give(bit, d, 0.002)
		bit.position = toy.position + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.25), randf_range(-0.2, 0.2))
		add_child(bit)
		bit.linear_velocity = Vector3(randf_range(-2.0, 2.0), randf_range(0.8, 2.6), randf_range(-2.0, 2.0))
		bit.set_meta("born", Time.get_ticks_msec())
		bits.append(bit)
	for i in 3:
		Stuff.sound(world.sounds, toy.position, d, randf_range(0.4, 1.0))
	for m in world.minds():
		if m._here().distance_to(Vector2(toy.position.x, toy.position.z)) < 5.0:
			m.feelings.feel("a small one broke", {"interest": 0.12, "calm": -0.06}, "It was %s, and now it's many. The big one is still whole. I looked.|It broke. That's what %s does. I wanted to see it, and I also didn't." % [d.of if d.of != "" else "one", d.of if d.of != "" else "it"])
	toy.queue_free()


func _wind(l: Living, how: float) -> void:
	var from := Vector3(l.item.at[0], 0.3, l.item.at[1])
	for bit in bits:
		var away := bit.position - from
		if away.length() < 5.0 and away.length() > 0.5:
			bit.sleeping = false
			bit.apply_central_force(away.normalized() * how * bit.mass * 7.0)


func _physics_process(_delta: float) -> void:
	for toy in small_ones:
		toy.set_meta("fell", toy.linear_velocity) # how fast it was, for when it hits something


func _move_bits(_delta: float) -> void:
	for toy: Play.Toy in small_ones.duplicate():
		if Time.get_ticks_msec() - int(toy.get_meta("born")) > 120000 or toy.position.y > 14.0 or toy.position.y < -3.0:
			small_ones.erase(toy)
			toy.queue_free()
	for bit: Play.Toy in bits.duplicate():
		if (Time.get_ticks_msec() - int(bit.get_meta("born"))) * 0.001 > 90.0:
			bits.erase(bit)
			bit.queue_free()
