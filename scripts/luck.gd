class_name Luck
extends RefCounted
## How rare something is out there. A page says "about one in 10,000 clovers has four leaves", and then a thing here has
## exactly these odds. Every touch is one try, yours as much as an animal's. Mostly nothing happens, and that's the point:
## somebody counts. When it does happen, it's one of the rare ones from then on.
## {"in": one in so many, "color": what the rare ones look like, or "", "because": the sentence, "tries": so far, "hit": at which one, or 0}

const LEAST := 4.0
const MOST := 1e9
const MANY := {"a": 1.0, "hundred": 1e2, "thousand": 1e3, "million": 1e6, "billion": 1e9, "ten": 10.0, "twenty": 20.0, "fifty": 50.0, "five": 5.0, "six": 6.0, "seven": 7.0, "eight": 8.0, "nine": 9.0, "four": 4.0, "twelve": 12.0}
const ONE_IN := "\\b(?:1|one|a single one) (?:in|out of|in every|of every|per) (?:every |about |around |roughly |approximately |some |an estimated |only )*((?:[\\d][\\d,.]*|a|ten|twenty|fifty|five|six|seven|eight|nine|four|twelve)\\b)?[ -]?(hundred|thousand|million|billion)?\\b"
const PERCENT := "\\b(\\d+(?:\\.\\d+)?) ?(?:%|per ?cent)"
const RARE := "\\b(?:rare\\w*|only|chance|odds|probability|likelihood|fewer than|less than|just)\\b"
## Nobody plays with these. And how people are is nothing to roll dice about.
const NOT_THAT := "\\b(?:di(?:e|es|ed|sease\\w*|sorder\\w*)|deaths?|dead|kill\\w*|cancer|syndrome|infect\\w*|mortality|risk\\w*|patients?|suffer\\w*|people|persons?|women|men|children|adults|births?|babies|students|households|voters|americans|population|surviv\\w*|extinct\\w*|endangered|injur\\w*|accidents?|gambl\\w*|lottery|casino|bet(?:s|ting)?)\\b"


static func in_text(text: String) -> Dictionary:
	var best := {}
	for s in Life.sentences(text.left(30000)):
		if s.length() < 16 or s.length() > 300 or Reader._match("(?i)" + NOT_THAT, s) or not Gate.kind_words(s):
			continue
		var many := 0.0
		var hit := Reader._match("(?i)" + ONE_IN, s)
		if hit and hit.get_string(1) + hit.get_string(2) != "" and not (hit.get_string(1).to_lower() == "a" and hit.get_string(2) == ""):
			var first := hit.get_string(1).to_lower()
			many = 1.0 if first == "" else float(MANY.get(first, Reader._figure(first)))
			many *= float(MANY.get(hit.get_string(2).to_lower(), 1.0))
			if hit.get_string(2) == "" and many > 1500.0 and many < 2100.0 and not first.contains(","): # "one in 1998" is a year
				continue
		else:
			hit = Reader._match("(?i)" + PERCENT, s)
			if hit and Reader._match("(?i)" + RARE, s) and float(hit.get_string(1)) > 0.0 and float(hit.get_string(1)) <= 5.0:
				many = 100.0 / float(hit.get_string(1))
		if many < LEAST or many > MOST:
			continue
		if best.is_empty() or (Reader.color_named(s) != "" and best.color == ""):
			best = {"in": roundf(many), "color": Reader.color_named(s), "because": s.left(220), "tries": 0, "hit": 0}
	return best


static func is_sound(d: Variant) -> bool:
	if not d is Dictionary or d.size() != 5 or not d.get("because") is String or d.because.length() > 240 or not (d.get("color") is String and (d.color == "" or Color.html_is_valid(d.color))):
		return false
	for key: String in ["in", "tries", "hit"]:
		if not (d.get(key) is float or d.get(key) is int) or not is_finite(d[key]) or d[key] < 0.0:
			return false
	return d["in"] >= LEAST and d["in"] <= MOST and d.tries < 1e12


## Tries it so many times. Returns true if it happened just now.
static func roll(d: Dictionary, times := 1) -> bool:
	if int(d.hit) > 0:
		return false
	for i in times:
		d.tries = int(d.tries) + 1
		if randf() * d["in"] < 1.0:
			d.hit = d.tries
			return true
	return false


## The same thing as a rare one: all in that color, or in colors none of the others has.
static func rare(recipe: Dictionary, color: String) -> Dictionary:
	var out := recipe.duplicate(true)
	var was := Design.colors_of(recipe)
	out.colors = []
	for i in was.size():
		var c: Color = was[i]
		var to := Color.from_hsv(fposmod(c.h + 0.5, 1.0), clampf(c.s + 0.25, 0.4, 0.8), clampf(c.v + 0.15, 0.5, 0.95))
		if color != "":
			var wish := Color(color)
			to = Color.from_hsv(wish.h, wish.s * lerpf(0.75, 1.0, fmod(i * 0.618, 1.0)), clampf(wish.v + (c.v - 0.6) * 0.5, 0.25, 0.97))
		out.colors.append(to.to_html(false))
	return out


static func odds(d: Dictionary) -> String:
	return "1 in %s" % Chart.words(d["in"]) if d["in"] < 1e6 else "1 in %s %s" % [str(snappedf(d["in"] / (1e6 if d["in"] < 1e9 else 1e9), 0.1)).trim_suffix(".0"), "million" if d["in"] < 1e9 else "billion"]


static func told(d: Dictionary) -> String:
	if int(d.hit) > 0:
		return "it's one of the rare ones, %s. It happened at try %d" % [odds(d), int(d.hit)]
	return "it could turn into a rare one, %s, at any touch%s" % [odds(d), ". %d tries so far" % int(d.tries) if int(d.tries) > 0 else ""]
