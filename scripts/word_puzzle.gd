class_name WordPuzzle
extends RefCounted
## A small word puzzle, new every day and the same for the cat and for you: five letters, seven tries.
## The cat truly guesses. It only has the words it knows, forgets hints when it's new to this, and
## gets better by playing and by reading.

const FILE := "res://data/words.txt"
const LETTERS := 5
const TRIES := 7
enum {NOWHERE, ELSEWHERE, RIGHT}

static var _answers: PackedStringArray = []
static var _others := {}

var day := 0
var word := ""
var its: Array = []            # the cat's guesses
var yours: Array = []
var typing := ""               # what you are writing right now
var seen: Array = []           # words it picked up while reading


static func _open() -> void:
	if not _answers.is_empty():
		return
	var lines := Array(FileAccess.get_file_as_string(FILE).split("\n", false)).filter(func(l: String) -> bool: return not l.begins_with("#"))
	if lines.size() < 2: # the list is gone; a few words are better than none
		lines = ["whale tiger cloud piano lemon snail moose robin storm bread", ""]
	_answers = lines[0].split(" ", false)
	for w in lines[1].split(" ", false):
		_others[w] = true


static func is_word(w: String) -> bool:
	_open()
	return _others.has(w) or _answers.has(w)


static func word_for(day_number: int) -> String:
	_open()
	return _answers[posmod(day_number * 389 + 71, _answers.size())]


## How right each letter is. A letter that is there once is only counted once.
static func marks(guess: String, answer: String) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(LETTERS)
	var left := {}
	for i in LETTERS:
		if guess[i] == answer[i]:
			out[i] = RIGHT
		else:
			left[answer[i]] = left.get(answer[i], 0) + 1
	for i in LETTERS:
		if out[i] != RIGHT and left.get(guess[i], 0) > 0:
			out[i] = ELSEWHERE
			left[guess[i]] -= 1
	return out


func turn(to: int) -> void:
	if to == day:
		return
	day = to
	word = word_for(day)
	its = []
	yours = []
	typing = ""


func is_done(list: Array) -> bool:
	return list.size() >= TRIES or (not list.is_empty() and list[-1] == word)


func is_won(list: Array) -> bool:
	return not list.is_empty() and list[-1] == word


## Words from something it read, for later.
func pick_up(text: String) -> void:
	_open()
	for w in text.to_lower().replace(".", " ").replace(",", " ").replace("'", " ").split(" ", false):
		if w.length() == LETTERS and not seen.has(w) and is_word(w):
			seen.append(w)
			if seen.size() > 500:
				seen.pop_front()


func _knows(w: String, skill: float) -> bool:
	return absi(w.hash()) % 1000 < 420 + 480 * skill or seen.has(w)


## The cat's next guess. skill 0 to 1; on_mind are things it's thinking of, which it likes to try first.
func think(skill: float, on_mind: Array, rng: RandomNumberGenerator) -> String:
	_open()
	if its.is_empty():
		var fun := on_mind.filter(func(w: String) -> bool: return w.length() == LETTERS and is_word(w))
		if not fun.is_empty() and rng.randf() < 0.6 - 0.35 * skill:
			return fun[rng.randi() % fun.size()]
	# What it remembers of the hints so far.
	var hints := []
	for g: String in its:
		hints.append([g, marks(g, word), rng.randf() > 0.3 * (1.0 - skill)])
	var fits: PackedStringArray = []
	var known: PackedStringArray = []
	for w in _answers:
		if its.has(w) or not _knows(w, skill):
			continue
		known.append(w)
		var good := true
		for h: Array in hints:
			if h[2]:
				good = marks(h[0], w) == h[1]
			else: # it only half remembers this one: just the letters that were right
				for i in LETTERS:
					good = good and (h[1][i] != RIGHT or w[i] == h[0][i])
			if not good:
				break
		if good:
			fits.append(w)
	var from := fits if not fits.is_empty() else known
	# With practice it prefers words that tell it a lot.
	var often := {}
	for w in from:
		for i in LETTERS:
			if w.find(w[i]) == i:
				often[w[i]] = often.get(w[i], 0) + 1
	var best := from[rng.randi() % from.size()]
	var top := -1.0
	for i in mini(from.size(), 40):
		var w := from[rng.randi() % from.size()]
		var worth := 0.0
		for j in LETTERS:
			if w.find(w[j]) == j:
				worth += float(often[w[j]]) / from.size()
		worth = worth * skill + rng.randf() * (1.2 - skill)
		if worth > top:
			top = worth
			best = w
	return best


## Its own guesses as a picture to hang up: only the colors, not the letters.
func picture() -> Dictionary:
	var parts := [{"shape": "box", "at": [0, 0, 0], "size": [23, 27, 1], "color": 3}]
	for row in its.size():
		var m := marks(its[row], word)
		for i in LETTERS:
			var at := [8 - i * 4, 23 - row * 4, 0] # mirrored, because a drawing is looked at from its front
			parts.append({"shape": "ball" if m[i] == ELSEWHERE else "box", "at": at, "size": [3, 3, 1], "color": [2, 1, 0][m[i]]})
	return {"name": "word of the day", "flat": true, "colors": ["ff8fc4", "8fb4ff", "4a5470", "28304a", "ffd36b", "f4f0ff"], "parts": parts}


## Your letters. Returns "" or what's wrong with the word.
func you_type(letter: String) -> void:
	if not is_done(yours) and typing.length() < LETTERS:
		typing += letter.to_lower()


func you_erase() -> void:
	typing = typing.left(-1)


func you_try() -> String:
	if is_done(yours):
		return ""
	if typing.length() < LETTERS:
		return "FIVE LETTERS"
	if not is_word(typing):
		return "NOT A WORD I KNOW"
	yours.append(typing)
	typing = ""
	return ""


func to_data() -> Dictionary:
	return {"day": day, "its": its, "yours": yours, "seen": seen}


func from_data(d: Variant) -> void:
	if not d is Dictionary or not d.get("day") is float:
		return
	turn(int(d.day))
	for key: String in ["its", "yours", "seen"]:
		if d.get(key) is Array:
			set(key, d[key].filter(func(w: Variant) -> bool: return w is String and w.length() == LETTERS and is_word(w)))
