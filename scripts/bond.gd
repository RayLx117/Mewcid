class_name Bond
extends RefCounted
## Who belongs with whom. A page says a bee visits flowers, the moon goes around the earth, an owl is after mice.
## Here that is only data: {"how", "with", "because"}. What comes of it is in bonds.gd, and only when both are here.

const MOST := 4

## How: the pattern before the other one's name, whether the other one is who comes, and how the cat says it.
const HOWS := {
	"flee": {"find": "\\b(?:prey(?:ed)? (?:up)?on by|eaten by|hunted by|prey for|(?:main |natural |only |chief )*predators (?:are|include)|(?:natural )?enemies (?:are|include))", "comes": true, "told": "%s hides when %s comes"},
	"host": {"find": "\\b(?:pollinated (?:mainly |mostly )?by|visited by|cleaned by|home (?:to|for))", "comes": true, "told": "%s gets visits from %s"},
	"circle": {"find": "\\b(?:orbit(?:s|ing)?|revolv(?:es|ing) (?:around|about)|(?:goes|moves|travels|flies|walks) around|circles|satellite of)", "told": "%s goes around %s"},
	"visit": {"find": "\\b(?:pollinat(?:es|e|ing)|(?:drinks?|feeds? on|collects?|gathers?|sips?) (?:the )?(?:nectar|pollen)(?: and (?:nectar|pollen))? (?:from|of)|visits?|cleans?|lays? (?:its|their|her) eggs (?:on|in|near))", "told": "%s goes to see %s"},
	"chase": {"find": "\\b(?:feed(?:s|ing)? (?:\\w+ly )?(?:up)?on|eats? (?:\\w+ly )?|prey(?:s|ing)? (?:\\w+ly )?(?:up)?on|hunts? (?:for )?|diet (?:\\w+ly )?(?:consists? (?:\\w+ly )?of|includes?|is made of)|chas(?:es|e|ing)|looks? for)", "told": "%s is after %s"},
	"live": {"find": "\\b(?:liv(?:es?|ing) (?:in|on|under|among|inside|between|near)|nests? (?:in|on|under|near)|grow(?:s|ing)? (?:on|under|beneath|near|among)|(?:found|sleeps?|rests?|shelters?|hides?) (?:in|under|on|beneath|among|between))", "told": "%s likes to sit with %s"},
	"friend": {"find": "\\b(?:closely related to|related to|liv(?:es?|ing) (?:together )?with|(?:often |usually |commonly |traditionally )(?:seen|found|kept|served|played|used|eaten|planted) (?:together )?with|accompanied by|friends? of)", "told": "%s and %s belong together"},
}
const NOT_SO := "(?i)\\b(?:not|never|no longer|unlike|cannot|rather than|instead of|except)\\b"
const EMPTY := ["the", "a", "an", "its", "their", "his", "her", "this", "that", "these", "those", "some", "many", "most", "other", "various", "several", "certain", "different", "all", "any", "both", "such", "as"]

const VAGUE := ["mammal", "animal", "plant", "reptile", "creature", "structure", "object", "building", "machine", "vehicle", "tool"]


## What a page says its thing has to do with others.
static func in_text(title: String, text: String) -> Array:
	var out := []
	var own := Reader._one(title.to_lower().get_slice(" (", 0).get_slice(" ", title.to_lower().get_slice(" (", 0).get_slice_count(" ") - 1))
	for s in Life.sentences(text.left(6000)):
		if out.size() >= MOST:
			break
		if s.length() < 12 or s.length() > 260 or not Gate.kind_words(s) or Reader._match(NOT_SO, s):
			continue
		var low := s.to_lower()
		if not (low.contains(own) or low.contains(Cards.plural(own)) or Reader._match("^(?:it|they|its|their|she|he|her|his|adults|females|males|the \\w+)\\b", low)):
			continue # it is about somebody else
		for how: String in HOWS:
			var hit := Reader._match(HOWS[how].find, low)
			if hit == null:
				continue
			var before := low.left(hit.get_start())
			var other := who_in(" " + low.substr(hit.get_end()).strip_edges(true, false), own)
			if other == "" and how == "circle": # a name nobody here has heard yet
				var name := Reader._match("^ (?:the )?(?:planet |star |dwarf planet )?([A-Z][a-z]{2,14})\\b", s.substr(hit.get_end()))
				other = name.get_string(1) if name else ""
			if other != "" and not (how != "friend" and Reader._match("\\b(?:who|people|humans|scientists|visitors|tourists|you)\\b", before)) and not out.any(func(b: Dictionary) -> bool: return b["with"] == other or b.how == how):
				out.append({"how": how, "with": other, "because": s.left(200)})
			break
	return out


## The first one named there that it could know: "small rodents, and birds" gives "rodent" if there's a word for that.
static func who_in(rest: String, own := "") -> String:
	var end := Reader._match("[.;:()]| (?:which|that|while|when|during|because|where|who|to|for|by|from|at|after|before|using|with) ", rest)
	if end:
		rest = rest.left(end.get_start())
	rest = rest.left(90).replace(" especially ", ",").replace(" particularly ", ",").replace(" as well as ", ",").replace(" such as ", ",").replace(" and ", ",").replace(" or ", ",").replace(" including ", ",")
	Reader._begin()
	for part in rest.split(",", false):
		var words := Array(part.strip_edges().split(" ", false)).filter(func(w: String) -> bool: return not w in EMPTY)
		if words.is_empty() or words.size() > 7:
			continue
		for i in words.size():
			for many: int in [3, 2, 1]: # "field mice" before "mice"
				if i + many > words.size():
					continue
				var tail := words.slice(i, i + many)
				tail[-1] = one(tail[-1])
				if i + many < words.size() and tail[-1] == words[i + many - 1]: # "mouse traps" aren't mice
					continue
				var name := " ".join(PackedStringArray(tail))
				if name == own or name.ends_with(" " + own):
					continue
				var known := Cards.named(name)
				if known != "":
					return known
				if many == 1 and (Reader._nouns.has(name) and not name in VAGUE or name in ["earth", "sun", "moon"]):
					return name
	return ""


static func one(word: String) -> String:
	return {"mice": "mouse", "geese": "goose", "fish": "fish", "sheep": "sheep", "deer": "deer", "leaves": "leaf", "wolves": "wolf", "loaves": "loaf", "cactuses": "cactus", "cacti": "cactus", "potatoes": "potato", "bushes": "bush", "grass": "grass", "moss": "moss", "octopus": "octopus", "cactus": "cactus"}.get(word, Reader._one(word))


static func is_sound(b: Variant) -> bool:
	return b is Dictionary and b.get("how") is String and HOWS.has(b.how) and b.get("with") is String and b["with"].length() >= 2 and b["with"].length() <= 40 and Gate.kind_words(b["with"]) and b.get("because") is String and b.because.length() <= 200


static func all_sound(a: Variant) -> bool:
	return a is Array and not a.is_empty() and a.size() <= MOST and a.all(is_sound)


## The one who comes to see the other.
static func comes(b: Dictionary, name: String) -> String:
	return b["with"] if HOWS[b.how].get("comes", false) else name


static func told(b: Dictionary, name := "it") -> String:
	var other := Cards.plural(b["with"]) if b.how in ["chase", "visit", "flee", "host", "live"] else Cards.the(b["with"])
	var s: String = HOWS[b.how].told % [name, other]
	return s.trim_suffix("comes") + "come" if b.how == "flee" else s
