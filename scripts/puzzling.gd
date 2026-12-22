class_name Puzzling
extends RefCounted
## The cat doing the word of the day. It thinks, types a word, sees what that did, thinks again.

var _mind: CatMind
var _puzzle: WordPuzzle
var _screen: ComputerScreen
var _rng: RandomNumberGenerator
var _state := "think"
var _timer := 2.0
var _guess := ""
var _typed := 0


func _init(mind: CatMind) -> void:
	_mind = mind
	_puzzle = mind._world.puzzle
	_screen = mind._world.computer.screen
	_rng = mind._rng
	_screen.bring_up({"kind": "puzzle"})
	_screen.typed_guess = ""


func tick(delta: float) -> bool:
	_timer -= delta
	if _timer > 0.0:
		return false
	match _state:
		"think":
			if _puzzle.is_done(_puzzle.its):
				return true
			var on_mind := _mind.feelings.subjects.keys()
			_guess = _puzzle.think(_mind.feelings.practice.get("puzzle", 0.0), on_mind, _rng)
			_typed = 0
			_state = "type"
		"type":
			if _typed < _guess.length():
				_typed += 1
				_screen.typed_guess = _guess.left(_typed)
				_mind.cat.tap()
				_timer = _rng.randf_range(0.14, 0.4)
			else:
				_state = "try"
				_timer = _rng.randf_range(0.6, 2.0) # is it sure?
		"try":
			_puzzle.its.append(_guess)
			_screen.typed_guess = ""
			_mind.cat.tap()
			_see()
		"done":
			return true
	return false


func _see() -> void:
	var f := _mind.feelings
	var marks := WordPuzzle.marks(_guess, _puzzle.word)
	var right := 0
	for m in marks:
		right += int(m == WordPuzzle.RIGHT) * 2 + int(m == WordPuzzle.ELSEWHERE)
	_state = "think"
	_timer = _rng.randf_range(2.5, 8.0)
	if not _puzzle.is_done(_puzzle.its):
		if right == 0:
			f.feel("not one letter was right", {"calm": -0.05})
		elif right >= 6:
			f.feel("it almost has the word", {"interest": 0.1})
		return
	_state = "done"
	_timer = 5.0
	var tries := _puzzle.its.size()
	var skill: float = f.practice.get("puzzle", 0.0)
	f.practice.puzzle = skill + (1.0 - skill) * 0.045
	var word := _puzzle.word
	if _puzzle.is_won(_puzzle.its):
		_mind.cat.hop = 1.0
		_mind._world.computer.wonder = 0.8
		var beat := _puzzle.is_done(_puzzle.yours) and (not _puzzle.is_won(_puzzle.yours) or _puzzle.yours.size() > tries)
		f.feel("it got the word", {"pride": 0.2 + 0.05 * (7 - tries), "joy": 0.2}, "Today's word took me %d tries.%s" % [tries, " I was faster than %s." % f.your_name() if beat else ""] if tries > 1 else "I got the word in one try. ONE.")
		f.say("got it.|i knew it.", "happy", 0.75 + 0.05 * (7 - tries))
		_mind._world.days.enjoyed("puzzle", 0.95 - 0.06 * tries, f)
	else:
		f.feel("it didn't get the word", {"calm": -0.3, "pride": -0.2}, "I didn't get the word. That isn't even a real word.|Seven tries. Nothing. The puzzle was wrong.")
		f.say("that's not even a word.", "angry", 0.8)
		_mind._world.days.enjoyed("puzzle", 0.36, f)
	# The answer may start something.
	var name := Cards.named(word)
	if name != "":
		var s := f._meet(name)
		s.interest = minf(s.interest + 0.35, 1.0)
		s["from"] = "word puzzle"
	if _puzzle.is_done(_puzzle.yours):
		var better := _puzzle.is_won(_puzzle.yours) and (not _puzzle.is_won(_puzzle.its) or _puzzle.yours.size() < tries)
		if better:
			f.feel("you did better at the puzzle", {"pride": -0.1, "interest": 0.05, "you.curiosity": 0.1}, "%s got it faster. I was thinking about something else at the time." % Senses._first(f.your_name()))


func leave() -> void:
	_screen.typed_guess = ""
	_screen.leave()
