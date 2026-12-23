class_name Naming
extends RefCounted
## What they call the things they made. A teapot is a teapot, but this one is "popo". The name comes out of the word itself,
## of how the thing looks and of who made it: the cat makes a word small and round, the raccoon gives out titles.
## Whatever you call it counts more.

const SOFT_ENDS := ["i", "o", "u", "ie", "le"]
const TITLES := ["sir %s", "captain %s", "mister %s", "old %s", "professor %s", "%s the great", "duke of %s", "uncle %s", "agent %s", "king %s"]
const SPOILED := ["tit", "ass", "cum", "poo", "pee", "nig", "fag", "cock", "dic", "puss", "wank", "slut", "shit", "piss", "coon", "rap", "naz", "hit"] # what a cut-off word must not turn into


## A name and where it comes from: [name, why]. taken: names there are already. Never "".
static func give(item: Dictionary, who: String, taken: Dictionary, rng: RandomNumberGenerator) -> Array:
	var word := RegEx.create_from_string("[^a-z ]").sub(World.name_of(item).to_lower(), "", true)
	var last := word.get_slice(" ", word.get_slice_count(" ") - 1)
	var parts := pieces(last)
	var colors := Referring.colors_of(item)
	for i in 24:
		var row := _cat(word, last, parts, colors, rng) if who == "cat" else _raccoon(item, word, last, parts, colors, rng)
		var name: String = row[0]
		if name.length() < 3 or name.length() > 18 or name == word or taken.has(name) or not is_fine(name):
			continue
		return row
	for n in ["the second", "the third", "the fourth", "the fifth"]:
		if not taken.has("%s %s" % [last, n]):
			return ["%s %s" % [last, n], "there is a %s already. so this one gets a number." % last]
	return ["%s %d" % [last, int(item.get("id", 0))], "i ran out of sounds."]


static func is_fine(name: String) -> bool:
	return not YourWords.is_rude(name) and Gate.kind_words(name) and Talking.sayable(name) == name and not SPOILED.any(func(s: String) -> bool: return name.begins_with(s) or name.ends_with(s) or name.contains(" " + s))


## "lighthouse" -> ["light", "hou", "se"]: near enough to how one says it.
static func pieces(word: String) -> PackedStringArray:
	var out := PackedStringArray()
	for hit in RegEx.create_from_string("[^aeiouy]*[aeiouy]+(?:[^aeiouy]+(?![aeiouy])|[^aeiouy](?=[^aeiouy]))?").search_all(word):
		out.append(hit.get_string())
	return out if not out.is_empty() else PackedStringArray([word])


## The first few letters, ending in a sound one can hang something on: "mush", "whal", "teap".
static func _stem(word: String) -> String:
	var hit := RegEx.create_from_string("^[^aeiouy]*[aeiouy]+[^aeiouy]{1,2}").search(word)
	return hit.get_string() if hit else word.left(4)


static func _cat(word: String, last: String, parts: PackedStringArray, colors: Array, rng: RandomNumberGenerator) -> Array:
	var stem := _stem(last)
	match rng.randi() % 6:
		0, 1:
			return [stem + SOFT_ENDS[rng.randi() % SOFT_ENDS.size()], "it's what is left of \"%s\" when you say it softly." % last]
		2:
			var open := RegEx.create_from_string("^[^aeiouy]?[aeiou]").search(parts[rng.randi() % parts.size()].right(3))
			var one := open.get_string() if open else last.left(2)
			return [one + one, "that's the sound it makes. if you listen."]
		3:
			var tail := RegEx.create_from_string("[^aeiouy][aeiouy]+[^aeiouy]*$").search(last)
			return [(tail.get_string() if tail else last.right(3)) + "i", "i kept the end of the word. the end is the best part."]
		4:
			if not colors.is_empty():
				return ["%s %s" % [str(colors[0]).get_slice(" ", 0), stem + "i"], "because it is, mostly."]
		5:
			if word.contains(" "):
				return [word.get_slice(" ", 0).left(3) + stem.left(4), "two words are too long. so i folded them."]
	return ["little " + stem + "o", "it isn't so little. but it feels like it."]


static func _raccoon(item: Dictionary, _word: String, last: String, parts: PackedStringArray, colors: Array, rng: RandomNumberGenerator) -> Array:
	var stem := _stem(last)
	var size := Referring.big_of(item)
	match rng.randi() % 7:
		0, 1, 2:
			var title: String = TITLES[rng.randi() % TITLES.size()]
			return [title % (last if last.length() < 8 and rng.randf() < 0.6 else stem + ("o" if rng.randf() < 0.5 else "y")), "it stands like somebody with a title."]
		3:
			if size.y > 1.6:
				return ["big " + stem, "look at it. big."]
			return ["tiny " + stem, "it knows."]
		4:
			return [parts[0] + ("ster" if not parts[0].ends_with("s") else "ter"), "every good thing needs a street name."]
		5:
			if not colors.is_empty():
				return ["%s %s" % [stem + "o", str(colors[0]).get_slice(" ", 0)], "first name, last name. it's official."]
	return [last + " prime", "there may be others. this one is first."]


## Gives it one, if it has none. Returns the name.
static func name_it(item: Dictionary, mind: CatMind) -> String:
	if item.has("own"):
		return item.own
	var row := give(item, mind.whose, mind.refer.own_names(), mind._rng)
	item.own = row[0]
	item.named_for = row[1]
	return item.own
