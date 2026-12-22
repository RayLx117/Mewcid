class_name Guesser
extends RefCounted
## For puzzles made of letters, wherever they turn up on the web: which word to try next. It truly
## guesses. It goes only by the hints on the screen and the words it knows, forgets some hints
## while it's new to this, and knows more words the more it has read.

const FILE := "res://data/words.txt"
enum {NOWHERE, ELSEWHERE, RIGHT}

static var _common: PackedStringArray = []


static func _open() -> void:
	if _common.is_empty():
		for line in FileAccess.get_file_as_string(FILE).split("\n", false):
			if not line.begins_with("#"):
				_common.append_array(line.split(" ", false))


## How right each letter would be. A letter that is there once is only counted once.
static func marks(guess: String, answer: String) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(guess.length())
	var left := {}
	for i in guess.length():
		if guess[i] == answer[i]:
			out[i] = RIGHT
		else:
			left[answer[i]] = left.get(answer[i], 0) + 1
	for i in guess.length():
		if out[i] != RIGHT and left.get(guess[i], 0) > 0:
			out[i] = ELSEWHERE
			left[guess[i]] -= 1
	return out


## rows: [[word, marks], ...] so far. read: {word: times seen} from its own reading. Returns "" if it
## can't think of anything.
static func think(length: int, rows: Array, refused: Array, skill: float, read: Dictionary, on_mind: Array, rng: RandomNumberGenerator) -> String:
	_open()
	var known: PackedStringArray = []
	for w: String in read:
		if w.length() == length:
			known.append(w)
	if length == 5:
		for i in _common.size():
			var w := _common[i]
			# The first thousand or so are everyday words. The rest it only knows with a lot of practice.
			var chance := 300 + 600 * skill if i < 950 else 160 * skill
			if absi(w.hash()) % 1000 < chance and not read.has(w):
				known.append(w)
	var tried := rows.map(func(r: Array) -> String: return r[0])
	if rows.is_empty():
		var fun := on_mind.filter(func(w: String) -> bool: return w.length() == length and w.is_valid_ascii_identifier())
		if not fun.is_empty() and rng.randf() < 0.6 - 0.35 * skill:
			return fun[rng.randi() % fun.size()]
	var remembers := rows.map(func(_r: Array) -> bool: return rng.randf() > 0.3 * (1.0 - skill))
	var fits: PackedStringArray = []
	var other: PackedStringArray = []
	for w in known:
		if tried.has(w) or refused.has(w):
			continue
		other.append(w)
		var good := true
		for n in rows.size():
			var row: Array = rows[n]
			if remembers[n]:
				good = marks(row[0], w) == row[1]
			else: # it only half remembers this one: just the letters that were right
				for i in length:
					good = good and (row[1][i] != RIGHT or w[i] == row[0][i])
			if not good:
				break
		if good:
			fits.append(w)
	var from := fits if not fits.is_empty() else other
	if from.is_empty():
		return ""
	# With practice it prefers words that tell it a lot.
	var often := {}
	for w in from:
		for i in length:
			if w.find(w[i]) == i:
				often[w[i]] = often.get(w[i], 0) + 1
	var best := from[0]
	var top := -1.0
	for i in mini(from.size() * 2, 60):
		var w := from[rng.randi() % from.size()]
		var worth := 0.0
		for j in length:
			if w.find(w[j]) == j:
				worth += float(often[w[j]]) / from.size()
		worth = worth * skill + rng.randf() * (1.2 - skill)
		if worth > top:
			top = worth
			best = w
	return best
