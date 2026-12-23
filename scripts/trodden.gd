class_name Trodden
extends RefCounted
## Paths on the web that have been walked too often. The more often somebody was on a site lately, or asked for the same
## words, the less it pulls. It grows over again with the days. The really big places, where every page is another world, don't
## wear out, only their single pages do.

const WIDE := "(^|\\.)(wikipedia|wikimedia|wiktionary|wikibooks|wikihow|youtube|vimeo|archive|github|fandom)\\.[a-z.]+$"
const GROWS := 0.6                # what's left of it a day later
const MOST := 400

var sites := {}                   # site -> [how often, the day it was last]
var words := {}                   # what was asked for -> the same

static var _wide: RegEx


static func is_wide(address: String) -> bool:
	if _wide == null:
		_wide = RegEx.create_from_string(WIDE)
	var host := Page.host_of(address)
	return Web.is_search(host) or _wide.search(host) != null


func walked(address: String, day: int) -> void:
	if Page.host_of(address) != "" and not is_wide(address):
		_more(sites, Web.site_of(Page.host_of(address)), day)


func asked(what: String, day: int) -> void:
	_more(words, what.to_lower().strip_edges(), day)


## 1 for a place nobody was at lately, near 0 for one they always end up at.
func fresh(address: String, day: int) -> float:
	return 1.0 if is_wide(address) else _left(sites, Web.site_of(Page.host_of(address)), day, 0.6)


func fresh_words(what: String, day: int) -> float:
	return _left(words, what.to_lower().strip_edges(), day, 0.8)


static func _more(where: Dictionary, key: String, day: int) -> void:
	if key == "":
		return
	var n := _often(where, key, day)
	where.erase(key) # the last one to come is the last one to go
	where[key] = [snappedf(n + 1.0, 0.01), day]
	while where.size() > MOST:
		where.erase(where.keys()[0])


static func _often(where: Dictionary, key: String, day: int) -> float:
	return where[key][0] * pow(GROWS, maxi(day - int(where[key][1]), 0)) if where.has(key) else 0.0


static func _left(where: Dictionary, key: String, day: int, how_fast: float) -> float:
	return 1.0 / pow(1.0 + how_fast * _often(where, key, day), 1.6)


func to_data() -> Dictionary:
	return {"sites": sites.duplicate(true), "words": words.duplicate(true)}


func from_data(d: Variant) -> void:
	sites = {}
	words = {}
	if not d is Dictionary:
		return
	for row: Array in [["sites", sites], ["words", words]]:
		if d.get(row[0]) is Dictionary:
			for key: Variant in d[row[0]]:
				var v: Variant = d[row[0]][key]
				if key is String and key.length() < 200 and row[1].size() < MOST and v is Array and v.size() == 2 and v.all(func(n: Variant) -> bool: return (n is float or n is int) and is_finite(n)):
					row[1][key] = [clampf(v[0], 0.0, 1000.0), int(v[1])]
