class_name Air
extends MultiMeshInstance3D
## Something in the air over a thing: snow, sparks, fireflies, a fountain, northern lights. A page tells what it is
## and how it moves, and that is all this needs: {"way", "stuff", "colors": three, "when", "because"}.
## Everything moves on the graphics card, so a hundred of these cost next to nothing.

const MANY := 64

## How it moves. The patterns look for it in a sentence that also names the stuff. told: "%s ... it".
const WAYS := {
	"fall": {"words": "fall(?:s|ing|en)?|fell|drops?|dropping|descend\\w*|precipitat\\w*|cascad\\w*|shed(?:s|ding)?|rain(?:s|ing)? down|from the (?:sky|clouds?|trees?)", "told": "%s over it"},
	"rise": {"words": "ris(?:e|es|ing)|rose|ascend\\w*|float(?:s|ing)? up\\w*|released? into|upwards?|lift(?:s|ed)", "told": "%s from it"},
	"spout": {"words": "spout\\w*|spray\\w*|squirt\\w*|jets?|shoot(?:s|ing)?|gush\\w*|eject\\w*|erupt\\w*|fountains?|spew\\w*|blow(?:s|ing)? out", "told": "%s out of it"},
	"burst": {"words": "burst\\w*|explo\\w*|bang|detonat\\w*|scatter\\w*|pop(?:s|ping)?|break(?:s|ing)? apart|launch\\w*", "told": "%s above it"},
	"swirl": {"words": "swirl\\w*|whirl\\w*|vortex|vortices|orbit\\w*|circl\\w*|rotat\\w*|spiral\\w*|swarm\\w*|spin\\w*|revolv\\w*|funnel", "told": "%s around it"},
	"drift": {"words": "drift\\w*|hover\\w*|glow\\w*|flash\\w*|blink\\w*|suspended|carried by|dispers\\w*|flutter\\w*|float\\w*|fl(?:y|ies|ying)\\b|in the air", "told": "%s around it"},
	"band": {"words": "curtains?|ribbons?|bands?|arcs?|streamers?|shimmer\\w*|dancing lights|lights? up the sky", "told": "%s over it"},
}
## What it is: words, three colors, size in metres, how long it is drawn out, how much it glows, how it usually moves, in the animal's words.
const STUFF := {
	"snow": ["snow\\w*|blizzards?|flurr\\w*|sleet", ["f4f7ff", "dfe8fa", "c8d6f2"], 0.06, 1.0, 0.3, "fall", "snow falls"],
	"rain": ["rain|raindrops?|drizzle|showers?|downpours?|monsoons?", ["9cc4ea", "7faadd", "c8e0f4"], 0.035, 5.0, 0.1, "fall", "rain falls"],
	"sparks": ["sparks?|embers?|flames?|fires?|bonfires?|campfires?|lava", ["ffb347", "ff6b4a", "ffe08a"], 0.05, 1.4, 1.2, "rise", "sparks fly"],
	"fireworks": ["fireworks?|firecrackers?|pyrotechnic\\w*|sparklers?", ["ff7ab8", "7ad8ff", "ffe07a"], 0.06, 1.6, 1.4, "burst", "fireworks burst"],
	"fireflies": ["firefl(?:y|ies)|lightning bugs?|glow-?worms?|biolumin\\w*", ["e8ff7a", "ffe97a", "b8f07a"], 0.055, 1.0, 1.5, "drift", "fireflies blink"],
	"bubbles": ["bubbles?|foam|froth|fizz\\w*|carbonat\\w*", ["bfe8f4", "e6d2f6", "f6dcea"], 0.09, 1.0, 0.2, "rise", "bubbles come"],
	"petals": ["petals?|blossoms?|confetti", ["f6b8cc", "f9dbe4", "e88fb0"], 0.07, 0.4, 0.1, "fall", "petals fall"],
	"leaves": ["leaf|leaves|foliage|autumn", ["d9853b", "c4523f", "e0b04a"], 0.09, 0.35, 0.0, "fall", "leaves fall"],
	"steam": ["steam|smoke|mist|fog|vapou?r|incense", ["c9cede", "aab2ca", "e2e5ee"], 0.16, 1.0, 0.0, "rise", "steam rises"],
	"dust": ["dust|sand|ash(?:es)?|pollen|spores?|plankton", ["d8c08a", "b89a6a", "eadcb4"], 0.04, 1.0, 0.0, "drift", "dust hangs"],
	"water": ["fountains?|geysers?|waterfalls?|spray|droplets?|sprinklers?|blowhole", ["8fd0f0", "c4ecfa", "5fa8dc"], 0.06, 1.5, 0.3, "spout", "water goes"],
	"meteors": ["meteors?|meteor showers?|shooting stars?|perseids|leonids", ["fff2c8", "ffd98a", "c8dcff"], 0.045, 9.0, 1.5, "fall", "shooting stars fall"],
	"lights": ["auroras?|northern lights|southern lights|polar lights|rainbows?", ["6af0b0", "7ab8ff", "d080f0"], 0.2, 1.0, 0.9, "band", "northern lights hang"],
	"stars": ["stars?|sparkl\\w*|twinkl\\w*|glitter\\w*|galax(?:y|ies)|nebulae?", ["fff6d8", "c8d8ff", "ffd8f0"], 0.045, 1.0, 1.3, "swirl", "stars go"],
	"bees": ["bees?|hives?|swarms?|wasps?|midges|gnats", ["f0c040", "4a3a28", "ffe28a"], 0.05, 1.3, 0.1, "swirl", "a swarm goes"],
	"birds": ["murmurations?|starlings?|flocks?|flights? of birds", ["3a3f5c", "5a6080", "2c2f48"], 0.07, 1.8, 0.0, "swirl", "a flock goes"],
}
const WHENS := ["always", "near", "alone", "dark", "light", "windy", "rainy", "touch"]

static var _ways := {}
static var _stuff := {}

var _mat := ShaderMaterial.new()


# --- Reading -----------------------------------------------------------------------------------

## What a text says could be in the air. Often nothing.
static func in_text(title: String, text: String) -> Dictionary:
	if _ways.is_empty():
		for way: String in WAYS:
			_ways[way] = RegEx.create_from_string("(?i)\\b(?:%s)\\b" % WAYS[way].words)
		for stuff: String in STUFF:
			_stuff[stuff] = RegEx.create_from_string("(?i)\\b(?:%s)\\b" % STUFF[stuff][0])
	var clean := Gate.plain(text)
	var best := ""
	var most := 3.9 # it has to be about that, not only mention it
	for stuff: String in STUFF:
		var count: float = minf(_stuff[stuff].search_all(clean).size(), 6.0) + (3.0 if _stuff[stuff].search(title) else 0.0)
		if count > most:
			most = count
			best = stuff
	if best == "":
		return {}
	var scores := {STUFF[best][5]: 0.6}
	var because := ""
	var when := "always"
	for line in Reader.sentences(clean):
		if not _stuff[best].search(line) or not Gate.kind_words(line) or Reader._match("\\d.*\\d.*\\d.*\\d", line):
			continue
		for way: String in _ways:
			if _ways[way].search(line):
				scores[way] = scores.get(way, 0.0) + 1.0
				if because == "" and line.length() < 160:
					because = line
		if when == "always":
			for w: String in ["dark", "windy"]:
				if Reader._match("(?i)" + Life.WHENS[w], line):
					when = w
	if because == "":
		return {}
	var way: String = STUFF[best][5]
	for w: String in scores:
		if scores[w] > scores[way]:
			way = w
	if best in ["lights", "fireworks"]: # these are what they are
		way = STUFF[best][5]
	var named := Reader.color_named(because)
	var colors: Array = STUFF[best][1].duplicate()
	if named != "":
		colors[0] = named
	return {"way": way, "stuff": best, "colors": colors, "when": when, "because": because}


static func is_sound(d: Variant) -> bool:
	return d is Dictionary and WAYS.has(d.get("way")) and STUFF.has(d.get("stuff")) and WHENS.has(d.get("when")) and d.get("because") is String and d.because.length() < 300 \
			and d.get("colors") is Array and d.colors.size() == 3 and d.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c))


## "snow falls over it when it's windy"
static func told(d: Dictionary) -> String:
	return WAYS[d.way].told % STUFF[d.stuff][6] + {"always": "", "near": " when someone is near", "alone": " when nobody is near", "dark": " at night", "light": " by day", "windy": " when there's wind out there", "rainy": " when it rains out there", "touch": " when you touch it"}[d.when]


# --- Being it ----------------------------------------------------------------------------------

## size: of the thing it belongs to, in metres.
func _init(what: Dictionary, size: Vector3, seed_: int) -> void:
	var stuff: Array = STUFF[what.stuff]
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	_mat.shader = preload("res://shaders/air.gdshader")
	mesh.material = _mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = MANY
	for i in MANY:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 34.0
	var wide := clampf(maxf(size.x, size.z) * 0.75, 0.7, 2.2)
	var high := clampf(size.y, 0.4, 3.4)
	custom_aabb = AABB(Vector3(-4, -0.2, -4), Vector3(8, high + 4.5, 8))
	_mat.set_shader_parameter("way", WAYS.keys().find(what.way))
	for i in 3:
		_mat.set_shader_parameter("color%d" % i, Color(what.colors[i]))
	_mat.set_shader_parameter("grain", stuff[2])
	_mat.set_shader_parameter("drawn_out", stuff[3])
	_mat.set_shader_parameter("glow", stuff[4])
	_mat.set_shader_parameter("wide", wide)
	_mat.set_shader_parameter("high", high)
	_mat.set_shader_parameter("seed", float(seed_ % 97))
	much(0.0)


## 0 nothing, 1 all of it.
func much(amount: float) -> void:
	visible = amount > 0.02
	_mat.set_shader_parameter("much", amount)
