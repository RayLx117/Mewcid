class_name Calling
extends RefCounted
## Whoever begins with "creator," isn't talking to the cat, but to the one who writes what's missing (creator.gd). That
## works the same for you and for them. What comes back stands in the chat.

const YES := "(?i)^(?:yes|yeah|yep|yup|sure|ok(?:ay)?|do it|go ahead|go for it|make it|please|please do)(?:[ ,]+(?:please|make it|do it|go ahead))?[.! ]*$"
const NO := "(?i)^(?:no|nope|nah|not now|don'?t|leave it|never ?mind|stop|cancel)(?:[ ,]+(?:thanks?|thank you|not now))?[.! ]*$"
const HOW := "(?i)^(?:hi|hello|hey|are you (?:there|here|ok(?:ay)?)|what are you (?:doing|making|working on).*|how(?:'s| is) it (?:going|coming).*|how far are you.*|status|is it (?:done|ready|finished).*)[?.! ]*$"
const WHAT := "(?i)^(?:what (?:can|could) (?:i|we|you) (?:do|make|try).*|what is there.*|what have you made.*|list|help)[?.! ]*$"
const TRY := "(?i)^(?:please )?(?:let me|let us|let's|i want to|can i|can we|i'd like to)? ?(?:try|do|play|start|use) (?:the |a |an |that |my )?(.{3,}?)(?: again| now| please)*[?.! ]*$"

var fresh := ""                 # something you asked for, that you haven't tried yet

var _main: Node3D
var _put: Callable              # writes a line into the chat


func _init(main: Node3D, put: Callable) -> void:
	_main = main
	_put = put
	_creator().answered.connect(_came_back)
	_creator().wished.connect(_somebody_wishes)
	_creator().said.connect(_says)


func _creator() -> Creator:
	return _main.world.creator


func _all() -> Abilities:
	return _main.world.abilities


func _says(text: String) -> void:
	_put.call("creator", text)


static func _hit(pattern: String, text: String) -> RegExMatch:
	return RegEx.create_from_string(pattern).search(text)


## What stands after the name, or null if it isn't called: "the creator is nice" is only talk about it.
static func after_the_name(text: String) -> Variant:
	var hit := _hit("(?is)^\\s*(?:(?:hey|hi|hello|dear|ok|okay|yo|oh|please)[ ,]+)*creator(?:[\\s]*[,'’`:;.!?-][\\s,'’`:;.!?-]*|\\s+(?!is\\b|was\\b|has\\b|and\\b|of\\b)|\\s*$)(.*)$", text)
	return hit.get_string(1).strip_edges() if hit else null


## How one of them says it.
static func in_words(doing: String, on := "") -> String:
	var what := doing
	if on != "" and not what.contains(on):
		what += " with " + Feelings.a(on)
	var is_thing := _hit("^(?:something|a|an|the|some|more) ", what) != null
	return "creator, i want %s%s." % ["" if is_thing else "to try ", what]


## You called.
func hear(rest: String) -> void:
	var c := _creator()
	var open: Array = c.waiting("heavy") + c.waiting("waiting")
	if rest == "":
		_says("yes? say what you want to be able to do here, or what this world should have.")
	elif _hit(YES, rest) and not open.is_empty():
		c.approve(open[-1])
		_says("alright. i'm making \"%s\"." % open[-1].doing if c.is_linked() else _nobody())
	elif _hit(NO, rest) and not open.is_empty():
		c.decline(open[-1])
		_says("alright, not \"%s\"." % open[-1].doing)
	elif _hit(YES, rest) or _hit(NO, rest):
		_says("nothing is waiting for a yes or a no.")
	elif _hit(HOW, rest):
		_says(_how_it_goes())
	elif _hit(WHAT, rest):
		_says(_what_there_is())
	elif not _try(rest):
		_wish(rest)


func _wish(text: String) -> void:
	var c := _creator()
	var full := c.waiting().size() >= Creator.AT_ONCE
	var a := c.wish_of_yours(text)
	if a.is_empty():
		_says("%d wishes wait already. one after the other." % Creator.AT_ONCE if full else "i didn't get that. say it in a few words, like: creator, i want a swing.")
	elif not c.is_linked():
		_says("i wrote \"%s\" down. but " % a.doing + _nobody())
	elif a.state == "sent":
		_says("i heard you. i'm making \"%s\". that takes a few minutes, just go on playing." % a.doing)


func _nobody() -> String:
	return "nobody is linked yet who could make it: press Esc, then \"Link an AI\"."


func _how_it_goes() -> String:
	var c := _creator()
	if not c.is_linked():
		return "i'm here, but " + _nobody()
	if c.note != "":
		return c.note + "."
	var at := c.waiting("sent")
	if not at.is_empty():
		return "i'm making \"%s\"%s." % [at[0].doing, ". %d more after that" % (at.size() - 1) if at.size() > 1 else ""]
	return "i'm here, and i have nothing to do. what would you like?"


func _what_there_is() -> String:
	var all: Array = _all().library.keys().map(func(n: String) -> String: return str(_all().about(n).doing))
	return "ask me for anything: something to do, a machine, a game." + (" there is already: %s. say \"creator, let me try %s\"." % [", ".join(PackedStringArray(all.slice(-8))), all[-1]] if not all.is_empty() else "")


## "Let me try the swing." If there is one, you do it right now.
func _try(rest: String) -> bool:
	var hit := _hit(TRY, rest)
	if hit == null:
		return false
	var what := hit.get_string(1).to_lower()
	for name: String in _all().library:
		var doing := str(_all().about(name).doing).to_lower()
		if (" %s " % doing).contains(" %s " % what):
			if not begin(name):
				_says("that needs %s, and there is none here yet." % Feelings.a(str(_all().about(name).on[0])) if not _all().about(name).get("on", []).is_empty() else "not right now.")
			return true
	return false


## Starts it for you, with the nearest thing it goes with.
func begin(name: String) -> bool:
	var thing := {}
	var near := INF
	for item: Dictionary in _main.world.items:
		if _all().fits(name, World.name_of(item)) and item.type == "piece" and not item.has("unfinished"):
			var far := World.spot_of(item).distance_to(Vector2(_main.player.position.x, _main.player.position.z))
			if far < near:
				near = far
				thing = item
	if thing.is_empty() and not _all().about(name).get("on", []).is_empty():
		return false
	if name == fresh:
		fresh = ""
	return _all().begin(name, "you", thing) != null


# --- What comes back ----------------------------------------------------------------------------

func _somebody_wishes(a: Dictionary) -> void:
	if a.by != "you" and a.state == "waiting":
		_says("%s wants \"%s\". say \"creator, yes\", and i'll make it. or \"creator, no\"." % [Creator.names(a.by), a.doing])


func _came_back(a: Dictionary, how: String) -> void:
	match how:
		"made", "better":
			var yours: bool = "you" in a.by.split(" ")
			if yours and _all().library.has(a.file):
				fresh = a.file
			_says("\"%s\" %s." % [a.doing, "works now" if how == "made" else "is mended"] + (" press G to try it." if fresh == a.file and fresh != "" else ""))
		"heavy": _says("\"%s\" is a big one: %s say \"creator, yes\" if you want it." % [a.doing, a.get("takes", "").strip_edges().trim_suffix(".") + "."])
		"no": _says("\"%s\" can't be done here.%s" % [a.doing, " " + a.problem if a.problem != "" else ""])
		"failed": _says("\"%s\" didn't work out. ask again, maybe in other words." % a.doing)
