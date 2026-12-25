class_name Useful
extends RefCounted
## Eyes for the web: what kind of page it stands on now, and what a link says it leads to. Which places are a waste of time
## isn't written here. That everybody finds out alone, see nose.gd.

## What words on a link promise, for what one wants to know. No place is on this list: only how they are put.
const PROMISES := {
	"know": "(?i)what (?:is|are)|encyclop|\\bfacts?\\b|history|explained|definition|museum|wiki|guide to|introduction|about|origin|how .{0,30}works?|science|learn",
	"how": "(?i)\\bhow (?:to|do|does|is|are)|beginner|step.by.step|\\bsteps?\\b|tutorial|guide|basics|for (?:kids|beginners|dummies)|learn|instructions?|techniques?|lesson|rules|recipe|make your own|\\bdiy\\b|tips",
	"look": "(?i)pictures?|photos?|gallery|images?|looks? like|identif|drawing|design|architecture|art\\b",
}


## It's there now, and all of it is a shop window.
static func is_shop(page: Page) -> bool:
	if Web.is_search(page.host()):
		return false
	var basket := 0
	var prices := 0
	for t in page.things:
		basket += int(Surfing._word_in("(?i)^(?:add to (?:cart|basket|bag)|buy (?:it )?now|(?:view |my )?(?:cart|basket|bag)(?: \\(?\\d+\\)?)?|checkout|choose options|quick (?:shop|view|buy))$", t.words.strip_edges()))
	for t in page.text:
		prices += int(t.words.length() < 60 and Surfing._word_in("[$€£¥]\\s?\\d|\\d\\s?[€£]", t.words))
	return basket >= 3 or (basket >= 1 and prices >= 2) or prices >= 8


static var _back: RegEx

## A page about how a place is run, not about anything in the world: who changed what, how to write there, its own front page.
static func is_back_room(url: String) -> bool:
	if _back == null:
		_back = RegEx.create_from_string("(?i)/wiki/(?!category(?:%3a|:)|file(?:%3a|:))[a-z_]+(?:%3a|:)(?!_)|/wiki/main_page|[?&](?:action|oldid|diff|title=[a-z_]+(?::|%3a))=?|\\btoolforge\\.|\\bwmcloud\\.|/(?:help|about|about-us|contact|terms|privacy|legal|careers|press|sitemap)/?(?:$|[?#])")
	return _back.search(url) != null


## How much a link in a list of what was found promises for this, 0 to 1. step: "know", "how" or "look".
static func promise(t: Dictionary, asked: String, step: String) -> float:
	var out := 0.35
	var words := Array(asked.to_lower().split(" ", false)).filter(func(w: String) -> bool: return w.length() > 3 and not w in ["what", "with", "beginners", "make", "made", "used"])
	if not words.is_empty():
		var has := words.filter(func(w: String) -> bool: return t.words.containsn(w)).size()
		out += 0.4 * has / words.size() - 0.25 * float(has == 0)
	if PROMISES.has(step) and Surfing._word_in(PROMISES[step], t.words):
		out += 0.25
	return clampf(out, 0.05, 1.0)
