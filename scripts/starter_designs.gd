class_name StarterDesigns
extends RefCounted
## Things the cat can already picture without any AI. See design.gd for the format.

const LIST: Array[Dictionary] = [
	{"name": "mushroom", "colors": ["c8483c", "d9714a", "f0e2c8", "8e3040", "e8dcc0", "b8a488"], "parts": [
		{"shape": "tube", "at": [0, 0, 0], "size": [5, 9, 5], "color": 4},
		{"shape": "ball", "at": [0, 5, 0], "size": [17, 13, 17], "color": 0},
		{"shape": "box", "at": [0, 4, 0], "size": [19, 4, 19], "carve": true},
		{"shape": "tube", "at": [0, 0, 0], "size": [5, 9, 5], "color": 4},
		{"shape": "ball", "at": [5, 13, 4], "size": [4, 4, 4], "color": 2},
		{"shape": "ball", "at": [-4, 14, 3], "size": [5, 4, 5], "color": 2},
		{"shape": "ball", "at": [-1, 12, -7], "size": [5, 5, 4], "color": 2},
		{"shape": "tube", "at": [7, 0, 6], "size": [3, 4, 3], "color": 4},
		{"shape": "ball", "at": [7, 3, 6], "size": [7, 4, 7], "color": 1}]},
	{"name": "lighthouse", "colors": ["d0503f", "e58a6a", "f4d98a", "5f6f84", "efe9dc", "a8b4c0"], "parts": [
		{"shape": "ball", "at": [0, -3, 0], "size": [17, 7, 15], "color": 3},
		{"shape": "tube", "at": [0, 3, 0], "size": [9, 5, 9], "color": 0},
		{"shape": "tube", "at": [0, 8, 0], "size": [8, 4, 8], "color": 4},
		{"shape": "tube", "at": [0, 12, 0], "size": [7, 4, 7], "color": 0},
		{"shape": "tube", "at": [0, 16, 0], "size": [6, 4, 6], "color": 4},
		{"shape": "tube", "at": [0, 20, 0], "size": [9, 1, 9], "color": 3},
		{"shape": "tube", "at": [0, 21, 0], "size": [5, 3, 5], "color": 2},
		{"shape": "cone", "at": [0, 24, 0], "size": [8, 4, 8], "color": 0}]},
	{"name": "fish", "colors": ["e07a3c", "efb04e", "f4dca0", "b04a3a", "f0efe6", "3c4a68"], "parts": [
		{"shape": "tube", "at": [0, 0, 0], "size": [7, 1, 5], "color": 3},
		{"shape": "box", "at": [0, 1, 0], "size": [1, 5, 1], "color": 3},
		{"shape": "ball", "at": [0, 5, 0], "size": [17, 11, 7], "color": 1},
		{"shape": "cone", "at": [9, 6, 0], "size": [7, 9, 3], "axis": "x", "color": 0},
		{"shape": "box", "at": [11, 7, 0], "size": [3, 7, 1], "color": 0},
		{"shape": "box", "at": [0, 15, 0], "size": [7, 2, 1], "color": 3},
		{"shape": "ball", "at": [-5, 10, 3], "size": [3, 3, 3], "color": 4},
		{"shape": "ball", "at": [-5, 10, -3], "size": [3, 3, 3], "color": 4}]},
	{"name": "owl", "colors": ["8a6242", "b48a58", "e6d3a8", "5c4238", "f0b93e", "d8873a"], "parts": [
		{"shape": "ball", "at": [0, 0, 0], "size": [13, 17, 11], "color": 0},
		{"shape": "ball", "at": [0, 1, -3], "size": [9, 11, 7], "color": 2},
		{"shape": "ball", "at": [0, 12, 0], "size": [13, 9, 11], "color": 1},
		{"shape": "tube", "at": [3, 13, -5], "size": [5, 5, 3], "axis": "z", "color": 4, "mirror": true},
		{"shape": "box", "at": [3, 15, -7], "size": [1, 1, 2], "color": 3, "mirror": true},
		{"shape": "cone", "at": [0, 12, -6], "size": [3, 3, 3], "color": 5},
		{"shape": "cone", "at": [5, 19, 0], "size": [3, 4, 3], "color": 0, "mirror": true},
		{"shape": "ball", "at": [6, 3, 1], "size": [3, 11, 7], "color": 3, "mirror": true}]},
	{"name": "teapot", "colors": ["4f7fae", "86b3cc", "dce8e6", "35507e", "d9a24a", "e8cf9a"], "parts": [
		{"shape": "tube", "at": [0, 0, 0], "size": [9, 1, 9], "color": 3},
		{"shape": "ball", "at": [0, 0, 0], "size": [15, 13, 15], "color": 0},
		{"shape": "tube", "at": [0, 11, 0], "size": [9, 2, 9], "color": 1},
		{"shape": "ball", "at": [0, 13, 0], "size": [3, 3, 3], "color": 4},
		{"shape": "line", "from": [7, 4, 0], "to": [11, 10, 0], "thick": 3, "color": 1},
		{"shape": "line", "from": [-6, 9, 0], "to": [-11, 9, 0], "thick": 2, "color": 3},
		{"shape": "line", "from": [-11, 9, 0], "to": [-11, 4, 0], "thick": 2, "color": 3},
		{"shape": "line", "from": [-11, 4, 0], "to": [-6, 3, 0], "thick": 2, "color": 3}]},
	{"name": "whale", "colors": ["3d6a9c", "5b93bd", "d5e2e4", "2c4a74", "a8dbe6", "7fc0d6"], "parts": [
		{"shape": "ball", "at": [-2, 0, 0], "size": [19, 13, 13], "color": 0},
		{"shape": "ball", "at": [-3, 0, 0], "size": [15, 5, 11], "color": 2},
		{"shape": "line", "from": [6, 5, 0], "to": [11, 9, 0], "thick": 4, "color": 0},
		{"shape": "box", "at": [11, 10, 0], "size": [3, 2, 11], "color": 1},
		{"shape": "ball", "at": [-8, 5, 5], "size": [2, 2, 2], "color": 4},
		{"shape": "ball", "at": [-8, 5, -5], "size": [2, 2, 2], "color": 4},
		{"shape": "box", "at": [-3, 12, 0], "size": [1, 5, 1], "color": 4},
		{"shape": "box", "at": [-3, 17, 0], "size": [5, 1, 3], "color": 4}]},
	{"name": "cactus", "colors": ["4f8a58", "84b068", "e78aa8", "386a54", "c9784e", "dc9868"], "parts": [
		{"shape": "tube", "at": [0, 0, 0], "size": [9, 6, 9], "color": 4},
		{"shape": "tube", "at": [0, 5, 0], "size": [11, 2, 11], "color": 5},
		{"shape": "tube", "at": [0, 6, 0], "size": [5, 17, 5], "color": 0},
		{"shape": "ball", "at": [0, 20, 0], "size": [5, 5, 5], "color": 1},
		{"shape": "line", "from": [2, 12, 0], "to": [7, 12, 0], "thick": 3, "color": 0},
		{"shape": "line", "from": [7, 12, 0], "to": [7, 18, 0], "thick": 3, "color": 1},
		{"shape": "line", "from": [-2, 15, 0], "to": [-6, 15, 0], "thick": 3, "color": 0},
		{"shape": "line", "from": [-6, 15, 0], "to": [-6, 20, 0], "thick": 3, "color": 1},
		{"shape": "ball", "at": [0, 24, 0], "size": [4, 3, 4], "color": 2}]},
	{"name": "moon", "colors": ["e6cf88", "f0e2b0", "f6efd2", "9c8fc0", "b8a8d8", "7a70a8"], "parts": [
		{"shape": "tube", "at": [0, 0, 0], "size": [9, 2, 7], "color": 3},
		{"shape": "box", "at": [0, 2, 0], "size": [3, 3, 3], "color": 3},
		{"shape": "tube", "at": [0, 4, 0], "size": [21, 21, 5], "axis": "z", "color": 2},
		{"shape": "tube", "at": [5, 9, 0], "size": [16, 15, 9], "axis": "z", "carve": true},
		{"shape": "ball", "at": [-7, 11, -2], "size": [3, 3, 3], "color": 1},
		{"shape": "ball", "at": [-4, 7, -2], "size": [3, 3, 3], "color": 0}]},
	{"name": "tree", "colors": ["5b9150", "93b85c", "c4cf78", "3d7058", "8a5e42", "a87a52"], "parts": [
		{"shape": "cone", "at": [0, 0, 0], "size": [9, 6, 9], "color": 5},
		{"shape": "tube", "at": [0, 0, 0], "size": [3, 14, 3], "color": 5},
		{"shape": "line", "from": [0, 10, 0], "to": [6, 14, 1], "thick": 2, "color": 5},
		{"shape": "ball", "at": [0, 13, 0], "size": [13, 11, 13], "color": 0},
		{"shape": "ball", "at": [6, 12, 1], "size": [9, 8, 9], "color": 1},
		{"shape": "ball", "at": [-5, 11, -3], "size": [9, 8, 9], "color": 3},
		{"shape": "ball", "at": [-1, 20, 1], "size": [7, 6, 7], "color": 2}]},
	{"name": "snail", "colors": ["b5764a", "dcae72", "cfc79a", "7e4a3c", "e8b45c", "9aa870"], "parts": [
		{"shape": "ball", "at": [0, -2, 0], "size": [23, 6, 7], "color": 2},
		{"shape": "tube", "at": [3, 2, 0], "size": [15, 15, 7], "axis": "z", "color": 0},
		{"shape": "tube", "at": [3, 4, 0], "size": [11, 11, 9], "axis": "z", "color": 1},
		{"shape": "tube", "at": [3, 6, 0], "size": [6, 6, 11], "axis": "z", "color": 4},
		{"shape": "line", "from": [-9, 1, 0], "to": [-10, 7, 0], "thick": 3, "color": 2},
		{"shape": "line", "from": [-10, 7, 0], "to": [-11, 12, 2], "thick": 1, "color": 3},
		{"shape": "line", "from": [-10, 7, 0], "to": [-11, 12, -2], "thick": 1, "color": 3}]},
	{"name": "boat", "colors": ["b04a3e", "d98258", "efe4cc", "6d3440", "f2ead6", "8a6444"], "parts": [
		{"shape": "ball", "at": [0, 0, 0], "size": [21, 13, 11], "color": 0},
		{"shape": "box", "at": [0, 7, 0], "size": [23, 8, 13], "carve": true},
		{"shape": "box", "at": [0, 6, 0], "size": [15, 1, 7], "color": 5},
		{"shape": "box", "at": [0, 6, 0], "size": [1, 19, 1], "color": 5},
		{"shape": "cone", "at": [4, 9, 0], "size": [11, 14, 2], "color": 4},
		{"shape": "cone", "at": [-3, 9, 0], "size": [7, 11, 2], "color": 2},
		{"shape": "box", "at": [1, 24, 0], "size": [4, 2, 1], "color": 1}]},
	{"name": "arch", "colors": ["b8a284", "d4c2a0", "e6dabe", "8c7864", "c87850", "a05c48"], "parts": [
		{"shape": "tube", "at": [0, -8, 0], "size": [23, 27, 7], "axis": "z", "color": 0},
		{"shape": "tube", "at": [0, -5, 0], "size": [15, 19, 9], "axis": "z", "carve": true},
		{"shape": "box", "at": [0, -9, 0], "size": [25, 9, 9], "carve": true},
		{"shape": "box", "at": [9, 0, 0], "size": [5, 6, 7], "color": 1, "mirror": true},
		{"shape": "box", "at": [0, 16, 0], "size": [5, 5, 8], "color": 4}]},
	{"name": "stairs to nowhere", "colors": ["6a6fb0", "9296cc", "bcbfe4", "4a4c88", "f2cf72", "e8a858"], "parts": [
		{"shape": "box", "at": [-9, 0, 0], "size": [5, 3, 9], "color": 0},
		{"shape": "box", "at": [-5, 0, 0], "size": [5, 7, 9], "color": 1},
		{"shape": "box", "at": [-1, 0, 0], "size": [5, 11, 9], "color": 2},
		{"shape": "box", "at": [3, 0, 0], "size": [5, 15, 9], "color": 1},
		{"shape": "box", "at": [7, 0, 0], "size": [5, 19, 9], "color": 0},
		{"shape": "ball", "at": [7, 19, 0], "size": [5, 5, 5], "color": 4}]},
	{"name": "eye", "colors": ["4c9a90", "78c0ae", "b4dccb", "30485c", "efe8dc", "d8c4c0"], "parts": [
		{"shape": "cone", "at": [0, 0, 0], "size": [9, 6, 7], "color": 3},
		{"shape": "ball", "at": [0, 4, 0], "size": [23, 13, 7], "color": 4},
		{"shape": "tube", "at": [0, 6, -2], "size": [9, 9, 7], "axis": "z", "color": 0},
		{"shape": "tube", "at": [0, 8, -4], "size": [5, 5, 5], "axis": "z", "color": 3},
		{"shape": "line", "from": [6, 13, 0], "to": [8, 20, 0], "thick": 1, "color": 1, "mirror": true},
		{"shape": "line", "from": [0, 15, 0], "to": [0, 21, 0], "thick": 1, "color": 1}]},
]


## What reminds it of what.
const LINKS := {
	"fish": ["whale", "boat"], "whale": ["fish", "boat", "moon"], "boat": ["lighthouse", "whale", "fish"],
	"lighthouse": ["boat", "eye", "moon"], "moon": ["owl", "whale", "lighthouse"], "owl": ["moon", "tree", "eye"],
	"tree": ["owl", "mushroom", "cactus"], "mushroom": ["tree", "snail"], "snail": ["mushroom", "stairs to nowhere"],
	"teapot": ["mushroom", "cactus", "snail"], "cactus": ["tree", "teapot", "arch"], "arch": ["stairs to nowhere", "eye", "boat"],
	"stairs to nowhere": ["arch", "moon", "lighthouse"], "eye": ["owl", "lighthouse", "arch"],
}


## What kind of thing it is, most important first.
const TAGS := {
	"fish": ["sea"], "whale": ["sea"], "boat": ["sea"], "lighthouse": ["sea", "stone"],
	"owl": ["woods", "night"], "tree": ["woods"], "mushroom": ["woods"], "snail": ["woods"], "cactus": ["garden"],
	"moon": ["night"], "eye": ["night", "odd"], "arch": ["stone", "odd"], "stairs to nowhere": ["stone", "odd"], "teapot": ["garden"],
}
## What the cat calls a place for them. The later ones are for when there is more than one.
const PLACES := {
	"sea": ["the sea", "deep end", "harbor", "low tide", "far shore"],
	"woods": ["the woods", "moss", "under leaves", "quiet trees", "roots"],
	"garden": ["garden", "warm corner", "tea time", "sunny side", "pots"],
	"night": ["night", "late", "moon side", "dark end", "shh"],
	"stone": ["old stones", "ruins", "steps", "heavy things", "gray row"],
	"odd": ["odd things", "questions", "sideways", "why not", "other"],
	"sky": ["the sky", "up high", "far away", "above", "the air"],
	"kitchen": ["the kitchen", "second lunch", "crumbs", "warm things", "the table"],
	"home": ["house things", "indoors", "the drawer", "useful things", "attic"],
	"cloth": ["the wardrobe", "soft things", "things to wear", "folded", "too many hats"],
	"music": ["the band", "loud corner", "shh, music", "echoes", "the stage"],
	"town": ["the town", "tall street", "doors", "the square", "other people's houses"],
	"roads": ["the road", "fast things", "wheels", "the garage", "going places"],
	"wild": ["the wild", "far country", "big animals", "the plain", "no fences"],
	"farm": ["the farm", "hay", "early mornings", "muddy", "the field"],
	"small": ["tiny things", "look closely", "under the leaf", "many legs", "crumb sized"],
	"games": ["the game", "rules", "my turn", "your turn", "pieces"],
	"old": ["long ago", "very old", "before me", "dusty", "the museum"],
	"drawings": ["drawings", "gallery", "flat things", "paper row", "pictures"],
	"unsure": ["not sure", "maybes", "sorry corner", "half good", "later"],
}


## Where their article is, when it isn't under their own name.
const TITLES := {"stairs to nowhere": "Stairs"}
## The nearest of the rough shapes in body_plans.gd, for telling what else is like them.
const PLAN := {"owl": "owl", "fish": "fish", "whale": "whale", "moon": "moon", "tree": "tree", "mushroom": "mushroom", "snail": "snail", "cactus": "cactus"}


static func named(name: String) -> Dictionary:
	for r in LIST:
		if r.name == name:
			return r
	return LIST[0]


## The same thing longer, taller or deeper.
static func bent(name: String, by: Vector3) -> Dictionary:
	var out := named(name).duplicate(true)
	for part: Dictionary in out.parts:
		for key: String in ["at", "size", "from", "to"]:
			if part.has(key):
				for i in 3:
					var odd: bool = key == "size" and int(part[key][i]) % 2 == 1
					part[key][i] = roundi(part[key][i] * by[i])
					if key == "size":
						part[key][i] = maxi(part[key][i] | 1 if odd else part[key][i], 1)
	return out


## What it can't help telling you about something it loves. "/" starts a new line.
const FACTS := {
	"mushroom": "the mushroom is only the fruit./the rest is underground.",
	"lighthouse": "every lighthouse has its own blink./that's how ships can tell.",
	"fish": "most fish have no eyelids./they sleep anyway.",
	"owl": "owls can't roll their eyes./they turn the whole head.",
	"teapot": "the lid has a tiny hole./without it the tea gets stuck.",
	"whale": "some whales sleep standing up./all together./very quiet.",
	"cactus": "the spines are leaves./they just changed.",
	"moon": "you only ever see one side of it./i think about the other side.",
	"tree": "trees drink upwards./all the way to the top.",
	"snail": "snails have thousands of teeth./very small ones.",
	"boat": "the boat pushes the water./the water pushes back./that's floating.",
	"arch": "every stone leans on the next./that's why it stays up.",
	"stairs to nowhere": "they don't go anywhere./that's the good part.",
	"eye": "the picture in your eye is upside down./nobody told you.",
}


## The same idea never comes out quite the same: sizes and places shift a little.
static func varied(rng: RandomNumberGenerator, avoid: Array, only := "") -> Dictionary:
	var choices := LIST.filter(func(r: Dictionary) -> bool: return r.name == only if only != "" else not avoid.has(r.name))
	var original: Dictionary = choices[rng.randi() % choices.size()]
	for attempt in 8:
		var recipe := original.duplicate(true)
		var stretch := Vector3(rng.randf_range(0.85, 1.1), rng.randf_range(0.8, 1.12), rng.randf_range(0.85, 1.15))
		for part: Dictionary in recipe.parts:
			for key: String in ["at", "size", "from", "to"]:
				if part.has(key):
					for i in 3:
						part[key][i] = roundi(part[key][i] * stretch[i])
						if key == "size":
							part[key][i] = maxi(part[key][i] | 1, 1) if original.parts[recipe.parts.find(part)][key][i] % 2 == 1 else maxi(part[key][i], 1)
			if rng.randf() < 0.12:
				part.color = rng.randi_range(0, 5)
		if Design.from_recipe(recipe).problem == "":
			return recipe
	return original.duplicate(true)
