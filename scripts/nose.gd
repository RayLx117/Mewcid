class_name Nose
extends RefCounted
## What it has learned about the web by going there. It starts out knowing nothing: it walks into shops, into doors that want a
## name first, and into pages with nothing on them. Every time it remembers the place, and how the link to it looked. After a
## while it smells such a link from afar, also one to a place it was never at. Nobody gave it a list.
##
## It fits on a page: a few hundred places and words with two numbers each. What went wrong once is forgotten again with the days.

const MOST := 300
const FORGETS := 0.97            # what's left of a bad memory a day later
const ENOUGH := 0.7              # so much worse than good, and it doesn't go there again
const NO_SIGN := ["com", "www", "org", "net", "html", "htm", "php", "index", "the", "and", "for", "with", "from", "how", "what", "that", "this", "your", "you", "are", "all", "wiki", "page", "en"]

var places := {}                 # site -> [how often it gave something, how often nothing, the day it was last, why]
var signs := {}                  # word on a link -> [followed by something, by nothing]
var good := 0.0
var bad := 0.0


## What there is to smell on a link: its words, the name of the place, and the way in. What was looked for says nothing.
static func signs_of(address: String, words: String, asked := "") -> Array:
	var out := []
	var way := address.get_slice("://", 1).get_slice("?", 0).get_slice("#", 0)
	if Surfing._word_in("[$€£¥]\\s?\\d|\\d\\s?[€£]", words):
		out.append("$")
	var line := RegEx.create_from_string("[^a-z]+").sub((words + " " + way).to_lower(), " ", true)
	var not_that := asked.to_lower()
	for w in line.split(" ", false):
		if w.length() > 2 and w.length() < 20 and not out.has(w) and not NO_SIGN.has(w) and not not_that.contains(w.trim_suffix("s")):
			out.append(w)
	return out.slice(0, 16)


func _now(site: String, day: int) -> Array:
	var p: Array = places.get(site, [0.0, 0.0, day, ""])
	return [p[0], p[1] * pow(FORGETS, maxi(day - int(p[2]), 0))]


## It was there. much: 1 if it was worth the way, -1 if it was for nothing. Returns true if that was once too often.
func came_of(address: String, words: String, asked: String, much: float, why: String, day: int) -> bool:
	var site := Web.site_of(Page.host_of(address))
	if site == "" or much == 0.0:
		return false
	var knew := knows_better(address, day)
	var p := _now(site, day)
	places.erase(site) # the last one to come is the last one to go
	places[site] = [snappedf(minf(p[0] + maxf(much, 0.0), 8.0), 0.01), snappedf(minf(p[1] + maxf(-much, 0.0), 8.0), 0.01), day, why if much < 0.0 else ""]
	while places.size() > MOST:
		places.erase(places.keys()[0])
	good += maxf(much, 0.0)
	bad += maxf(-much, 0.0)
	for w: String in signs_of(address, words, asked):
		var s: Array = signs.get(w, [0.0, 0.0])
		signs.erase(w)
		signs[w] = [snappedf(s[0] + maxf(much, 0.0), 0.01), snappedf(s[1] + maxf(-much, 0.0), 0.01)]
	while signs.size() > MOST * 2:
		signs.erase(signs.keys()[0])
	return not knew and knows_better(address, day)


## Been there, and it was no good.
func knows_better(address: String, day: int) -> bool:
	var p := _now(Web.site_of(Page.host_of(address)), day)
	return p[1] - p[0] >= ENOUGH


## 0 for a link that smells of wasted time, 0.5 for one that smells of nothing, 1 for one like those that were good.
func trusts(address: String, words: String, asked: String, day: int) -> float:
	var p := _now(Web.site_of(Page.host_of(address)), day)
	var odds := 1.6 * log((p[0] + 1.0) / (p[1] + 1.0))
	for w: String in signs_of(address, words, asked):
		if signs.has(w) and signs[w][0] + signs[w][1] >= 1.5:
			odds += clampf(log((signs[w][0] + 0.5) / (good + 1.0) * (bad + 1.0) / (signs[w][1] + 0.5)), -1.8, 1.5)
	return 1.0 / (1.0 + exp(-clampf(odds, -5.0, 5.0)))


## The other one told it. That counts half.
func hears(site: String, why: String, day: int) -> void:
	var p := _now(site, day)
	places[site] = [p[0], minf(p[1] + 0.8, 8.0), day, why]


## Where it doesn't go anymore, the latest first: [[site, why]].
func left_alone(day: int, most := 5) -> Array:
	var out := []
	var all := places.keys()
	all.reverse()
	for site: String in all:
		if knows_better("https://" + site, day) and out.size() < most:
			out.append([site, places[site][3]])
	return out


func to_data() -> Dictionary:
	return {"places": places.duplicate(true), "signs": signs.duplicate(true), "good": good, "bad": bad}


func from_data(d: Variant) -> void:
	places = {}
	signs = {}
	good = 0.0
	bad = 0.0
	if not d is Dictionary:
		return
	var is_number := func(n: Variant) -> bool: return (n is float or n is int) and is_finite(n)
	if d.get("places") is Dictionary:
		for site: Variant in d.places:
			var p: Variant = d.places[site]
			if site is String and site.length() < 200 and places.size() < MOST and p is Array and p.size() == 4 and p.slice(0, 3).all(is_number) and p[3] is String:
				places[site] = [clampf(p[0], 0.0, 8.0), clampf(p[1], 0.0, 8.0), int(p[2]), p[3].left(60)]
	if d.get("signs") is Dictionary:
		for w: Variant in d.signs:
			var s: Variant = d.signs[w]
			if w is String and w.length() < 20 and signs.size() < MOST * 2 and s is Array and s.size() == 2 and s.all(is_number):
				signs[w] = [clampf(s[0], 0.0, 1e5), clampf(s[1], 0.0, 1e5)]
	good = clampf(d.good, 0.0, 1e6) if is_number.call(d.get("good")) else 0.0
	bad = clampf(d.bad, 0.0, 1e6) if is_number.call(d.get("bad")) else 0.0
