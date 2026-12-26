class_name Looks
extends RefCounted
## Who you are, as numbers and words: {"form": {tall, wide, head, limbs}, "parts": {slot: {"kind", "colors": [two], "fx", "size", "up", "out",
## "turn", "side", "model"}}}. Every slot has shapes that are cut out of small cubes (see cut_out.gd), and most can be something from the
## internet instead: a 3D model, cut into the same cubes. What each color does is up to the filter: stay, wander, glow or go through all of them.

const FORM := {"tall": [0.72, 1.0, 1.25], "wide": [0.75, 1.0, 1.45], "head": [0.8, 1.0, 1.6], "limbs": [0.75, 1.0, 1.4]}
const FIT := {"size": [0.5, 1.0, 2.2], "up": [-0.3, 0.0, 0.4], "out": [-0.3, 0.0, 0.3], "turn": [-1.0, 0.0, 1.0]}
const FX := ["still", "wanders", "glows", "rainbow"]
const GROUPS := {"Body": ["skin", "head", "ears", "tail", "form"], "Face": ["eyes", "mouth", "nose", "marks", "glasses", "beard"], "Hair": ["hair", "hat"], "Clothes": ["top", "print", "neck", "hands", "legs", "shoes", "back"]}
const KINDS := {
	"skin": ["plain", "light belly", "spots", "stripes", "patches", "scales", "stars", "circuits", "robot", "half and half"],
	"head": ["soft", "round", "block", "long", "wide", "egg", "heart", "pumpkin", "television", "skull", "model"],
	"ears": ["none", "human", "elf", "cat", "fox", "bear", "bunny", "mouse", "horns", "ram", "antlers", "antennas", "fins", "unicorn"],
	"tail": ["none", "cat", "fox", "raccoon", "bunny", "lizard", "devil", "monkey", "dragon", "model"],
	"eyes": ["dots", "round", "big", "tall", "sleepy", "happy", "angry", "sparkle", "cat", "robot", "cyclops", "crosses", "buttons", "spiral", "empty", "three", "none"],
	"mouth": ["none", "smile", "grin", "line", "open", "fangs", "cat", "sad", "tongue", "tooth", "stitches", "crooked"],
	"nose": ["none", "button", "human", "snout", "beak", "pig", "clown", "long", "carrot"],
	"marks": ["none", "blush", "freckles", "scar", "whiskers", "paint", "tears", "mask", "moon", "bandage"],
	"glasses": ["none", "round", "square", "shades", "goggles", "red and blue", "monocle", "visor", "patch", "hearts", "model"],
	"beard": ["none", "stubble", "mustache", "goatee", "full", "long", "handlebar"],
	"hair": ["none", "buzz", "short", "side", "messy", "spikes", "bob", "long", "ponytail", "pigtails", "bun", "afro", "curls", "mohawk", "flat top", "fringe", "flames", "leaves", "model"],
	"hat": ["none", "cap", "backwards cap", "beanie", "top hat", "wizard", "crown", "helmet", "headphones", "bow", "halo", "flower", "party", "cowboy", "chef", "cone", "propeller", "plant", "mushroom", "model"],
	"top": ["t-shirt", "sweater", "hoodie", "jacket", "suit", "tank top", "dress", "robe", "armor", "overalls", "bare", "stripes"],
	"print": ["none", "stripe", "check", "heart", "star", "bolt", "smile", "number", "dots", "skull", "wave", "cross"],
	"neck": ["none", "scarf", "tie", "bow tie", "necklace", "collar and bell", "bandana", "medal", "model"],
	"hands": ["bare", "gloves", "mittens", "claws", "robot", "fingerless"],
	"legs": ["pants", "jeans", "shorts", "skirt", "wide", "sweatpants", "bare", "armor"],
	"shoes": ["sneakers", "boots", "bare", "paws", "slippers", "high tops", "skates", "hooves", "model"],
	"back": ["none", "backpack", "cape", "wings", "bat wings", "butterfly", "shell", "jetpack", "sword", "model"],
}
## Slots where the first color is simply your skin, and what the two colors are called.
const COLORS := {
	"skin": ["skin", "pattern"], "head": ["shape", "details"], "ears": ["outside", "inside"], "tail": ["tail", "tip"], "eyes": ["iris", "white"], "mouth": ["mouth", "teeth"], "nose": ["nose", "tip"], "marks": ["marks", "more"],
	"glasses": ["frame", "glass"], "beard": ["beard", "tips"], "hair": ["hair", "tips"], "hat": ["hat", "band"], "top": ["cloth", "details"], "print": ["print", "more"], "neck": ["main", "details"], "hands": ["hands", "details"],
	"legs": ["cloth", "details"], "shoes": ["shoe", "sole"], "back": ["main", "details"],
}
const AS_SKIN := ["head", "ears", "tail", "nose", "hands"] # until you choose something else
const PAINTS := ["1b1a22", "4a4a55", "8b8f9c", "c9ccd6", "f4f1ea", "f6d7b8", "e0ac7e", "b5794c", "7a4a2c", "4a2c1c", "7d1f2b", "d8343f", "f2703d", "f7a93b", "f9dc5c", "b7d84b", "4fae5a", "1f6f54", "2fb7a4", "5fd4e8", "3f8fe0", "2f4fb0", "5a3fb5", "9a5fe0", "d06be0", "f086c0", "f2b6d4", "a8d8c8"]
const SKINS := ["f6d7b8", "e8bd94", "d4a578", "b5794c", "8a5a38", "5d3a26", "8fd0a8", "8fb4ff", "b79cff", "ff9fc0", "c9ccd6", "f2703d", "f9dc5c", "4a4a55"]

## Where what you were last is kept, for the next world.
static var kept := "user://me.json"


static func part(kind: String, a: String, b: String, more := {}) -> Dictionary:
	return {"kind": kind, "colors": [a, b], "fx": 0.0, "size": 1.0, "up": 0.0, "out": 0.0, "turn": 0.0}.merged(more, true)


## Only what everybody needs. The rest is up to you.
static func plain() -> Dictionary:
	var parts := {}
	for slot: String in KINDS:
		parts[slot] = part(KINDS[slot][0], "d4a578", "8a5a38")
	parts.eyes.colors = ["3a2a22", "ffffff"]
	parts.mouth = part("line", "8a4a40", "ffffff")
	parts.hair = part("short", "4b3427", "6a4a34")
	parts.top.colors = ["e2d8c4", "b8a888"]
	parts.legs.colors = ["3a63b2", "2a4688"]
	parts.shoes.colors = ["17161d", "e8e4da"]
	parts.hands.kind = "bare"
	for row: Array in [["hat", "d8343f", "f4f1ea"], ["back", "d8343f", "f9dc5c"], ["neck", "3f8fe0", "f9dc5c"], ["glasses", "1b1a22", "5fd4e8"], ["print", "d8343f", "f9dc5c"], ["beard", "4b3427", "6a4a34"], ["marks", "f0808a", "ffffff"], ["tail", "d4a578", "fff1dc"], ["ears", "d4a578", "f0b0a8"]]:
		parts[row[0]].colors = [row[1], row[2]]
	return {"form": {"tall": 1.0, "wide": 1.0, "head": 1.0, "limbs": 1.0}, "parts": parts}


## Somebody nobody has seen before. keep: slots that stay as they are.
static func rolled(rng: RandomNumberGenerator, now := {}, keep: Array = []) -> Dictionary:
	var out := plain()
	var any := func(list: Array) -> Variant: return list[rng.randi() % list.size()]
	var skin: String = any.call(SKINS.slice(0, 6) if rng.randf() < 0.45 else SKINS)
	# Three colors that go together, and one that doesn't.
	var hue := rng.randf()
	var step: float = any.call([0.08, 0.33, 0.5, 0.42])
	var tone := func(i: int) -> String: return Color.from_ok_hsl(fposmod(hue + step * i, 1.0), rng.randf_range(0.45, 0.9), rng.randf_range(0.32, 0.78)).to_html(false)
	var beast := rng.randf() < 0.45
	for slot: String in KINDS:
		var kinds: Array = KINDS[slot].filter(func(k: String) -> bool: return k != "model")
		var p: Dictionary = out.parts[slot]
		var bare := {"ears": 0.15, "tail": 0.15 if beast else 0.8, "marks": 0.55, "glasses": 0.62, "beard": 0.8, "hat": 0.42, "print": 0.4, "neck": 0.55, "back": 0.55, "nose": 0.35, "hair": 0.25 if beast else 0.06, "hands": 0.5}
		p.kind = kinds[0] if rng.randf() < bare.get(slot, 0.12) else any.call(kinds)
		p.colors = [tone.call(rng.randi() % 3), tone.call(rng.randi() % 4)]
		if slot in AS_SKIN and (slot != "hands" or p.kind == "bare"):
			p.colors[0] = skin
		p.fx = float([1, 2, 3][rng.randi() % 3]) if rng.randf() < 0.07 else 0.0
	out.parts.skin.colors = [skin, Color(skin).darkened(0.3).to_html(false) if rng.randf() < 0.5 else tone.call(1)]
	if not beast:
		out.parts.ears.kind = any.call(["human", "human", "elf", "none"])
		out.parts.skin.kind = any.call(["plain", "plain", "plain", "patches", "circuits"])
		out.parts.head.kind = any.call(["soft", "round", "egg", "long", "block", "wide"])
	out.parts.eyes.colors = [tone.call(2) if rng.randf() < 0.6 else "2a2430", "ffffff"]
	out.parts.mouth.colors = ["7a2f3a", "ffffff"]
	out.parts.shoes.colors[1] = "ece8e0" if rng.randf() < 0.6 else out.parts.shoes.colors[1]
	for key: String in FORM:
		out.form[key] = snappedf(clampf(rng.randfn(1.0, 0.11), FORM[key][0], FORM[key][2]), 0.001)
	for slot: String in keep:
		if now.has("parts") and now.parts.has(slot):
			out.parts[slot] = now.parts[slot].duplicate(true)
	return out


## Whatever is broken or missing becomes what it would be anyway.
static func checked(d: Variant) -> Dictionary:
	var out := plain()
	if not d is Dictionary:
		return out
	for key: String in FORM:
		var v: Variant = d.form.get(key) if d.get("form") is Dictionary else null
		if v is float and is_finite(v):
			out.form[key] = snappedf(clampf(v, FORM[key][0], FORM[key][2]), 0.001)
	for slot: String in KINDS:
		var p: Variant = d.parts.get(slot) if d.get("parts") is Dictionary else null
		if not p is Dictionary:
			continue
		var mine: Dictionary = out.parts[slot]
		if p.get("kind") is String and KINDS[slot].has(p.kind) and (p.kind != "model" or is_model(p.get("model"))):
			mine.kind = p.kind
		if is_model(p.get("model")):
			mine.model = p.model.duplicate(true)
			mine.own = p.get("own") != false
		for i in 2:
			if p.get("colors") is Array and p.colors.size() > i and p.colors[i] is String and p.colors[i].is_valid_html_color():
				mine.colors[i] = Color(p.colors[i]).to_html(false)
		if p.get("fx") is float:
			mine.fx = float(clampi(int(p.fx), 0, FX.size() - 1))
		for key: String in FIT:
			if p.get(key) is float and is_finite(p[key]):
				mine[key] = snappedf(clampf(p[key], FIT[key][0], FIT[key][2]), 0.001)
	return out


static func is_model(m: Variant) -> bool:
	return m is Dictionary and m.get("cubes") is String and m.cubes.length() < 120000 and m.get("colors") is Array and m.colors.size() == 6 and m.colors.all(func(c: Variant) -> bool: return c is String and c.is_valid_html_color()) and m.get("name") is String


# --- In words --------------------------------------------------------------------------------------

## What one sees of you first: "a wizard hat", "bunny ears", "a cape". The best one first.
static func told(look: Dictionary) -> Array:
	var out := []
	if look.is_empty():
		return out
	for row: Array in [["hat", "hat"], ["back", ""], ["head", "head"], ["ears", "ears"], ["tail", "tail"], ["glasses", "glasses"], ["hair", "hair"], ["neck", ""], ["beard", "beard"]]:
		var p: Dictionary = look.parts[row[0]]
		if p.kind in ["none", "soft", "round", "human", "short", "buzz", "long", "wide", "egg", "block"] and not (row[0] == "hair" and p.kind == "long"):
			continue
		var color: String = Showing.color_name(Color(p.colors[0])) if row[0] in ["hair", "hat", "back"] else ""
		var name: String = p.model.name if p.kind == "model" else {"cap": "cap", "backwards cap": "cap", "beanie": "beanie", "top hat": "top hat", "crown": "crown", "helmet": "helmet", "headphones": "headphones", "bow": "bow", "halo": "halo", "flower": "flower", "cone": "traffic cone", "propeller": "propeller hat", "plant": "plant on your head", "television": "television head", "mustache": "mustache", "shades": "shades", "goggles": "goggles", "monocle": "monocle", "visor": "visor", "patch": "eye patch"}.get(p.kind, ("%s %s" % [p.kind, row[1]]).strip_edges())
		if row[0] == "ears" and p.kind in ["horns", "ram", "antlers", "antennas", "fins", "unicorn"]:
			name = {"ram": "ram horns", "unicorn": "unicorn horn"}.get(p.kind, p.kind)
		if color != "" and p.kind != "model" and p.fx < 1.0:
			name = "%s %s" % [color, name]
		out.append(name)
	return out


## The one thing about you that stands out most, for "your ...": "red cape". "" if you look like anybody.
## like: whoever looks. What you have of them comes first.
static func stands_out(look: Dictionary, rng: RandomNumberGenerator, like := "") -> String:
	var all := told(look).map(func(n: String) -> String: return n.trim_suffix(" on your head").to_lower()).filter(func(n: String) -> bool: return n.length() < 30)
	var own := all.filter(func(n: String) -> bool: return n.begins_with(like + " ") if like != "" else false)
	if not own.is_empty():
		return own[0]
	return all[rng.randi() % mini(all.size(), 3)] if not all.is_empty() else ""


## "A green robot with a red cape and cat ears": what of that he can put together right away. rest: what nobody has here, one could look for it.
static func read(words: String, now: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var look: Dictionary = now.duplicate(true)
	var low := " " + RegEx.create_from_string("[^a-z' -]").sub(words.to_lower(), " ", true).replace("-", " ") + " "
	var hits := []
	for who: String in WHOLE:
		if RegEx.create_from_string(" %s (?!ears|tail|head|hat|eyes|nose|mask|wings|horns|feet|paws|shoes|print|shirt)" % who).search(low): # "cat ears" are only ears
			for slot: String in WHOLE[who]:
				var w: Array = WHOLE[who][slot]
				look.parts[slot].kind = w[0]
				if w.size() > 1:
					look.parts[slot].colors = [w[1], w[2]]
			if WHOLE[who].has("skin"):
				for slot: String in AS_SKIN:
					if not WHOLE[who].has(slot):
						look.parts[slot].colors = look.parts.skin.colors.duplicate()
			hits.append(who)
	for slot: String in SAYS:
		var ways: Array = SAYS[slot].keys()
		ways.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
		var had := ""
		for word: String in ways: # "cat ears" before "ears"
			if low.contains(" %s " % word) and not (" %s " % had).contains(" %s " % word):
				had = word
				var kind: String = SAYS[slot][word]
				for k: String in KINDS[slot]: # "bunny ears"
					if kind == "" and low.contains(" %s %s " % [k, word]):
						kind = k
				look.parts[slot].kind = kind if kind != "" else KINDS[slot][1 + rng.randi() % (KINDS[slot].size() - 2)]
				hits.append(word)
	# A color belongs to what comes right after it, or to all of you.
	for m in RegEx.create_from_string("\\b(%s)((?: [a-z']+){1,3})" % "|".join(PackedStringArray(Reader.COLORS.keys()))).search_all(low):
		var hex := Color(Reader.COLORS[m.get_string(1)]).to_html(false)
		var to := ""
		for next: String in m.get_string(2).strip_edges().split(" "):
			for slot: String in SAYS:
				if to == "" and (SAYS[slot].has(next) or slot == next):
					to = slot
			if to == "" and next in ["skin", "fur", "face", "body"]:
				to = "skin"
			if to != "" or next in ["and", "with"]:
				break
		if to == "" or to == "skin":
			look.parts.skin.colors[0] = hex
			for slot: String in AS_SKIN:
				look.parts[slot].colors[0] = hex
		else:
			look.parts[to].colors[0] = hex
		hits.append(m.get_string(1))
	for row: Array in [["tall", "tall", 1.18], ["tiny", "tall", 0.76], ["small", "tall", 0.82], ["short", "tall", 0.84], ["giant", "tall", 1.25], ["fat", "wide", 1.4], ["chubby", "wide", 1.28], ["round", "wide", 1.3], ["thin", "wide", 0.8], ["skinny", "wide", 0.78], ["big head", "head", 1.45]]:
		if low.contains(" %s " % row[0]):
			look.form[row[1]] = row[2]
			hits.append(row[0])
	for i in FX.size():
		if i > 0 and low.contains(" %s " % ["", "shifting", "glowing", "rainbow"][i]):
			look.parts.skin.fx = float(i)
			hits.append(FX[i])
	return {"look": look, "hits": hits}


const WHOLE := {
	"robot": {"skin": ["robot", "9aa4b8", "4fd6ff"], "head": ["block", "9aa4b8", "4fd6ff"], "eyes": ["robot", "4fd6ff", "17202e"], "ears": ["antennas", "6a7284", "ff5a5a"], "hands": ["robot", "7d879c", "4fd6ff"], "top": ["armor", "9aa4b8", "5b6578"], "legs": ["armor", "7d879c", "5b6578"], "hair": ["none"], "mouth": ["line", "2c3444", "ffffff"]},
	"wizard": {"hat": ["wizard", "4b3fa8", "f9dc5c"], "top": ["robe", "4b3fa8", "f9dc5c"], "beard": ["long", "e8e8f0", "ffffff"], "back": ["cape", "35308a", "f9dc5c"]},
	"witch": {"hat": ["wizard", "2a2334", "9a5fe0"], "top": ["dress", "2a2334", "9a5fe0"], "hair": ["long", "f2703d", "7d1f2b"]},
	"knight": {"hat": ["helmet", "b8c0cc", "d8343f"], "top": ["armor", "b8c0cc", "7d8796"], "legs": ["armor", "a4adbb", "7d8796"], "back": ["sword", "d9dee8", "7a4a2c"], "shoes": ["boots", "7d8796", "4a4a55"]},
	"cat": {"ears": ["cat", "e8a05c", "f6c9b8"], "tail": ["cat", "e8a05c", "fff1dc"], "skin": ["stripes", "e8a05c", "b86f34"], "nose": ["button", "f086a0", "f086a0"], "marks": ["whiskers", "fff1dc", "fff1dc"], "mouth": ["cat", "6a2f30", "ffffff"], "eyes": ["cat", "8fd04b", "f4f0c8"], "shoes": ["paws", "e8a05c", "fff1dc"], "hair": ["none"]},
	"raccoon": {"ears": ["bear", "6e7280", "d8dbe4"], "tail": ["raccoon", "7d8290", "2a2c36"], "skin": ["light belly", "7d8290", "d8dbe4"], "marks": ["mask", "2a2c36", "e8eaf0"], "nose": ["snout", "d8dbe4", "1b1a22"], "shoes": ["paws", "2a2c36", "6e7280"], "hair": ["none"]},
	"fox": {"ears": ["fox", "f2703d", "2a2430"], "tail": ["fox", "f2703d", "fff4e8"], "skin": ["light belly", "f2703d", "fff4e8"], "nose": ["snout", "fff4e8", "1b1a22"], "shoes": ["paws", "2a2430", "f2703d"], "hair": ["none"]},
	"bunny": {"ears": ["bunny", "f4f1ea", "f2b6d4"], "tail": ["bunny", "ffffff", "ffffff"], "skin": ["plain", "f4f1ea", "f2b6d4"], "mouth": ["tooth", "a85a6a", "ffffff"], "nose": ["button", "f086c0", "f086c0"], "hair": ["none"]},
	"dragon": {"ears": ["horns", "f6e7c4", "c9a86a"], "tail": ["dragon", "3f9a5a", "f7a93b"], "skin": ["scales", "4fae5a", "1f6f54"], "back": ["bat wings", "2f8a4a", "f7a93b"], "eyes": ["cat", "f9dc5c", "fff1a8"], "nose": ["snout", "4fae5a", "1f6f54"], "hair": ["none"]},
	"alien": {"skin": ["plain", "8fe08a", "4fae5a"], "head": ["egg", "8fe08a", "4fae5a"], "eyes": ["empty", "14121c", "14121c"], "ears": ["antennas", "8fe08a", "f9dc5c"], "hair": ["none"]},
	"skeleton": {"skin": ["plain", "ece8dc", "2a2830"], "head": ["skull", "f4f1e6", "1b1a22"], "eyes": ["empty", "14121c", "14121c"], "top": ["bare"], "legs": ["bare"], "hair": ["none"], "shoes": ["bare", "ece8dc", "2a2830"], "nose": ["none"]},
	"ghost": {"skin": ["plain", "eef2ff", "c9d6ff"], "top": ["robe", "eef2ff", "c9d6ff"], "eyes": ["tall", "1b2240", "1b2240"], "mouth": ["open", "1b2240", "1b2240"], "hair": ["none"]},
	"devil": {"skin": ["plain", "d8343f", "7d1f2b"], "ears": ["horns", "2a1a20", "7d1f2b"], "tail": ["devil", "b02430", "2a1a20"], "mouth": ["fangs", "4a0f18", "ffffff"], "eyes": ["angry", "f9dc5c", "fff1a8"]},
	"angel": {"back": ["wings", "ffffff", "dfe8ff"], "hat": ["halo", "f9dc5c", "fff6c8"], "top": ["robe", "f8f6ff", "f9dc5c"]},
	"pirate": {"glasses": ["patch", "1b1a22", "1b1a22"], "top": ["stripes", "f4f1ea", "d8343f"], "beard": ["full", "2a2020", "4a3428"], "back": ["sword", "d9dee8", "7a4a2c"], "neck": ["bandana", "d8343f", "f4f1ea"]},
	"astronaut": {"hat": ["helmet", "f4f6fa", "f7a93b"], "top": ["sweater", "f0f2f8", "f2703d"], "legs": ["wide", "e4e8f0", "f2703d"], "back": ["jetpack", "c9ccd6", "f2703d"], "shoes": ["boots", "dfe3ec", "8b8f9c"], "hands": ["gloves", "f0f2f8", "f2703d"]},
	"clown": {"hair": ["afro", "d8343f", "f7a93b"], "nose": ["clown", "f03040", "f03040"], "marks": ["blush", "f086a0", "f086a0"], "top": ["overalls", "3f8fe0", "f9dc5c"], "neck": ["bow tie", "f9dc5c", "d8343f"], "skin": ["plain", "fbeee6", "f2b6d4"]},
}
const SAYS := {
	"ears": {"ears": "", "horns": "horns", "antlers": "antlers", "antennas": "antennas", "antenna": "antennas", "unicorn": "unicorn", "elf": "elf"}, "tail": {"tail": ""}, "hat": {"hat": "", "cap": "cap", "beanie": "beanie", "crown": "crown", "helmet": "helmet", "headphones": "headphones", "halo": "halo", "flower": "flower", "cowboy": "cowboy", "chef": "chef", "top hat": "top hat", "bow": "bow", "mushroom": "mushroom", "propeller": "propeller"},
	"glasses": {"glasses": "", "shades": "shades", "sunglasses": "shades", "goggles": "goggles", "monocle": "monocle", "visor": "visor", "eye patch": "patch", "eyepatch": "patch"}, "beard": {"beard": "full", "mustache": "mustache", "moustache": "mustache", "goatee": "goatee"},
	"hair": {"hair": "", "afro": "afro", "mohawk": "mohawk", "ponytail": "ponytail", "pigtails": "pigtails", "bun": "bun", "curls": "curls", "curly hair": "curls", "long hair": "long", "spiky hair": "spikes", "bald": "none"},
	"top": {"shirt": "t-shirt", "t shirt": "t-shirt", "sweater": "sweater", "hoodie": "hoodie", "jacket": "jacket", "suit": "suit", "dress": "dress", "robe": "robe", "armor": "armor", "overalls": "overalls"},
	"neck": {"scarf": "scarf", "tie": "tie", "bow tie": "bow tie", "necklace": "necklace", "bell": "collar and bell", "bandana": "bandana", "medal": "medal"}, "hands": {"gloves": "gloves", "mittens": "mittens", "claws": "claws"},
	"legs": {"pants": "pants", "trousers": "pants", "jeans": "jeans", "shorts": "shorts", "skirt": "skirt"}, "shoes": {"shoes": "sneakers", "sneakers": "sneakers", "boots": "boots", "slippers": "slippers", "skates": "skates", "hooves": "hooves", "paws": "paws", "barefoot": "bare"},
	"back": {"backpack": "backpack", "cape": "cape", "wings": "wings", "shell": "shell", "jetpack": "jetpack", "sword": "sword", "butterfly": "butterfly"}, "nose": {"nose": "human", "beak": "beak", "snout": "snout"}, "eyes": {"eyes": ""}, "marks": {"freckles": "freckles", "scar": "scar", "whiskers": "whiskers"},
}


# --- Kept ---------------------------------------------------------------------------------------------

static func last() -> Dictionary:
	if not FileAccess.file_exists(kept):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(kept))
	return checked(d) if d is Dictionary and d.has("parts") else {}


static func remember(look: Dictionary) -> void:
	var file := FileAccess.open(kept, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(look))
