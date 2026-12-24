class_name Game
extends RefCounted
## Games people play, taken from a page about one. No game is built in. A page says whether one runs after the others,
## looks for them, shows them something to repeat, races them or throws closest, and what makes it harder: standing still,
## hopping, not seeing anything. From these pieces the animals can also put together a game nobody has ever played.
##
## A card is only data: {"name", "play", "still", "goes", "to", "because"}

const KEPT := 40
const PLAYS := {
	"chase": {"words": "chas(?:e|es|ed|ing)|tag(?:s|ged|ging|ger)?|catch(?:es|ing)?|caught|pursu\\w+|run(?:s|ning)? away|escap\\w+|touch(?:es|ing)? (?:the |an)?other|avoid(?:s|ing)?|(?:is|be|becomes|called) \"?it\\b", "is": "one runs after the others"},
	"seek": {"words": "hid(?:e|es|ing|den)|hiders?|seek(?:s|er|ers|ing)?|look(?:s|ing)? for|search\\w*|find(?:s|ing)?|found", "is": "one hides and the other looks"},
	"copy": {"words": "imitat\\w+|cop(?:y|ies|ied|ying)|mimic\\w*|repeat(?:s|ed|ing)?|same (?:movement|action|thing|pose|order|sequence)s?|commands?|follow(?:s|ing)? the leader|sequences?", "is": "one shows something and the other does the same"},
	"race": {"words": "rac(?:e|es|ed|ing)|finish(?:ing)? line|first to (?:reach|cross|get|touch)|fastest|sprint\\w*|cross(?:es|ing)? the (?:line|street|field)|move(?:s)? (?:forward|towards?)|advanc\\w+", "is": "who gets there first"},
	"toss": {"words": "throw(?:s|n|ing|ers?)?|toss(?:es|ed|ing)?|roll(?:s|ed|ing)|pitch(?:es|ed|ing)|aim(?:s|ed|ing)?|clos(?:er|est)|nearest|targets?", "is": "who throws closest"},
}
const STILL := "freez\\w*|frozen|stand(?:s|ing)? still|statues?|motionless|stop(?:s|ped|ping)? moving|turn(?:s|ed|ing)? (?:around|round)|not move"
## How one has to go.
const GOES := {
	"hop": {"words": "hop(?:s|ped|ping)?|on one (?:foot|leg)|jump(?:s|ed|ing)?", "name": "on one leg", "speed": 0.75},
	"blind": {"words": "blind\\w*", "name": "with closed eyes", "speed": 0.6},
	"low": {"words": "crawl\\w*|duck(?:ed|ing) (?:down|under)|limbo|on all fours", "name": "down low", "speed": 0.65},
}
const IS_ONE := "(?i)\\b(?:games?|playground|children's pastime|parlou?r|play(?:ed|s) (?:by|with|in|outdoors|outside))\\b"
const PLAYERS := "(?i)\\b(?:players?|child(?:ren)?|kids|teams?|opponents?|participants?|people|seekers?)\\b"
## Not for here.
const NOT_HERE := "(?i)\\b(?:video ?games?|computer|console|developed by|developer|released|software|card games?|playing cards?|board games?|film|novel|album|television|episode|franchise|series)\\b"

static var known := {}
static var _asked := {}


static func _match(pattern: String) -> RegEx:
	if not _asked.has(pattern):
		_asked[pattern] = RegEx.create_from_string(pattern)
	return _asked[pattern]


static func from_text(title: String, about: String, text: String) -> Dictionary:
	title = title.get_slice(" (", 0).strip_edges()
	var head := title + ". " + about + ". " + text.left(320)
	var all := about + ". " + text.left(6000)
	if title.length() < 3 or title.length() > 40 or not _match(IS_ONE).search(head) or not _match(PLAYERS).search(all) or _match(NOT_HERE).search(head) or not Gate.kind_words(head):
		return {}
	var top := 0.0
	var play := ""
	for what: String in PLAYS:
		var named := _match("(?i)\\b(?:%s)\\b" % PLAYS[what].words)
		var many: float = named.search_all(all).size() + 3.0 * named.search_all(title + ". " + about).size()
		if many > top:
			top = many
			play = what
	var still := _match("(?i)\\b(?:%s)\\b" % STILL).search_all(all).size() >= 2
	if still and top < 2.0: # all it says is that one mustn't move
		play = "race"
	elif top < 2.0:
		return {}
	var out := {"name": title.to_lower(), "play": play, "still": still and play in ["race", "chase"], "goes": "", "to": 3, "because": ""}
	for how: String in GOES:
		if _match("(?i)\\b(?:%s)\\b" % GOES[how].words).search_all(all).size() >= 2 and play in ["chase", "race"]:
			out.goes = how
			break
	var points := _match("(?i)\\b(?:first (?:\\w+ )?to (?:score|reach|get|win)|best of|(?:three|five|two|four) rounds|rounds? of) ?(\\d+|two|three|four|five|six|seven|ten)?").search(all)
	if points and points.get_string(1) != "":
		var many := points.get_string(1).to_lower()
		out.to = clampi(int(Life.NUMBERS.get(many, float(many))), 2, 5)
	for s in Life.sentences(text).slice(0, 40):
		if _match("(?i)\\b(?:%s)\\b" % PLAYS[play].words).search(s) and s.length() < 200 and Gate.kind_words(s):
			out.because = s
			break
	return out if is_sound(out) else {}


## What somebody says a game is called, or how it goes, is enough for one, too: "tag", "one hides and the others look",
## "we hop and chase each other". Empty if the words don't tell.
static func from_words(name: String, how := "") -> Dictionary:
	name = _match("^(?:an?|the|some|another|a (?:round|game) of) +|(?: game| again| with (?:me|us|you)| together| please| now| then)+$").sub(name.to_lower().strip_edges(), "", true).strip_edges()
	var all := name + ". " + how.to_lower()
	var top := 0.0
	var play := ""
	for what: String in PLAYS:
		var many: float = _match("(?i)\\b(?:%s)\\b" % PLAYS[what].words).search_all(all).size() + 1.5 * _match("(?i)\\b(?:%s)\\b" % PLAYS[what].words).search_all(name).size()
		if many > top:
			top = many
			play = what
	var still := _match("(?i)\\b(?:%s)\\b" % STILL).search(all) != null
	if play == "" and still:
		play = "race"
	if play == "":
		return {}
	var out := {"name": name, "play": play, "still": still and play in ["race", "chase"], "goes": "", "to": 2, "because": how.left(200)}
	for goes: String in GOES:
		if play in ["chase", "race"] and _match("(?i)\\b(?:%s)\\b" % GOES[goes].words).search(all):
			out.goes = goes
			break
	if name.length() < 3 or name.length() > 40 or name in ["game", "games", "something"]:
		out.name = {"chase": "catching", "seek": "hiding", "copy": "copying", "race": "racing", "toss": "throwing"}[play] + (" " + GOES[out.goes].name if out.goes != "" else "")
	return out if is_sound(out) else {}


static func is_sound(c: Variant) -> bool:
	return c is Dictionary and c.get("name") is String and c.name.length() >= 3 and c.name.length() <= 60 and Gate.kind_words(c.name) and PLAYS.has(c.get("play")) and c.get("still") is bool \
			and (c.get("goes") is String and (c.goes == "" or GOES.has(c.goes))) and (c.get("to") is int or c.get("to") is float) and c.to >= 2 and c.to <= 5 and c.get("because") is String and c.because.length() <= 220


static func learn(card: Dictionary) -> bool:
	if not is_sound(card):
		return false
	var new := not known.has(card.name)
	if new and known.size() >= KEPT:
		known.erase(known.keys()[0])
	known[card.name] = card
	return new


## Two games it knows, made into one that didn't exist before. Empty if they don't go together.
static func mix(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.has("own") or a.goes != "" or not a.play in ["chase", "race"]:
		return {}
	var out := a.duplicate()
	out.own = true
	out.because = ""
	if b.goes != "":
		out.goes = b.goes
		out.name = "%s %s" % [a.name, GOES[b.goes].name]
	elif b.still and not a.still:
		out.still = true
		out.name = "%s with stopping" % a.name
	elif a.play == "chase" and b.play == "seek":
		out.goes = "blind"
		out.name = "%s %s" % [a.name, GOES.blind.name]
	else:
		return {}
	return out if is_sound(out) and not known.has(out.name) else {}


## How it goes, in a few words.
static func told(c: Dictionary) -> String:
	var out: String = PLAYS[c.play].is
	if c.goes != "":
		out += ", " + GOES[c.goes].name
	if c.still:
		out += ", and you have to stop when you're looked at" if c.play == "race" else ", and who is caught has to stand still"
	return out


static func from_data(d: Variant) -> void:
	known = {}
	if d is Dictionary:
		for name: Variant in d:
			if is_sound(d[name]) and d[name].name == name and known.size() < KEPT:
				known[name] = d[name]
