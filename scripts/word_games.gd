class_name WordGames
extends RefCounted
## Little games you play only by talking: riddles, i spy with what really stands around you, guess the number, rock paper
## scissors, would you rather. Each of them knows one game at a time; it ends when you talk about something else.

const FILE := "res://data/riddles.txt"
const FORGETS := 100.0          # seconds without a word about it
const SEES := 16.0              # how far away a thing for "i spy" may be
const RATHER := [
	["be very tiny", "be very tall"], ["fly, but slowly", "run, but very fast"], ["live in a tree", "live under a lake"],
	["never sleep", "sleep all winter"], ["talk to birds", "talk to doors"], ["have a tail", "have a second pair of ears"],
	["eat only soup", "eat only toast"], ["always be a bit wet", "always be a bit sandy"], ["see in the dark", "hear through walls"],
	["have a house on wheels", "have a house on a cloud"], ["know how it ends", "never know how it ends"], ["be invisible on mondays", "fly on fridays"],
	["have one big window", "have a hundred small ones"], ["ride a whale", "ride a very fast snail"], ["stop time for a minute", "go back one hour"],
	["glow at night", "hum when you walk"], ["have a robot that cooks", "have a robot that tells jokes"], ["find gold", "find a door nobody knows"],
]

static var _riddles: Array[Dictionary] = []

var on := ""                    # "riddle", "spy", "you spy", "number", "my number", "hands", "rather"
var asked := {}                 # riddles you had already: question -> true
var won := 0
var _last := ""                 # the game before: for "another one"
var _g := {}
var _at := -1e6
var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


static func riddles() -> Array[Dictionary]:
	if _riddles.is_empty():
		for line in FileAccess.get_file_as_string(FILE).split("\n", false):
			var of := line.split(" # ")
			if not line.begins_with("#") and of.size() == 4:
				_riddles.append({"asks": of[0].strip_edges(), "right": RegEx.create_from_string("\\b(?:%s)\\b" % of[1].strip_edges()), "answer": of[2].strip_edges(), "hint": of[3].strip_edges()})
	return _riddles


func is_on() -> bool:
	return on != "" and _m.feelings.age - _at < FORGETS * maxf(_m.pace, 1.0)


func _cat() -> bool:
	return _m.whose == "cat"


func _one_of(some: Array) -> Variant:
	return some[_m._rng.randi() % some.size()]


## [what it says, tone] or [] if you aren't talking about a game.
func hears(said: String) -> Array:
	var bare := RegEx.create_from_string("^(?:(?:ok|okay|um+|uh+|hm+|well|so|oh|haha\\w*|lol|yes|yeah|hey|i think|i guess|maybe|is it|it's|its|it is)\\b[,.! ]*)+(?=\\S)").sub(said.strip_edges().rstrip("?!., "), "")
	var wants := _begins(said.strip_edges().rstrip("?!., "))
	if not wants.is_empty():
		_last = on
		_at = _m.feelings.age
		return wants
	if not is_on():
		on = ""
		if _last != "" and _m.feelings.age - _at < 45.0 * maxf(_m.pace, 1.0) and YourWords._has("^(?:ok |yes,? |yeah,? |sure,? |and |haha |please |now |let's do |let's play |play |do |ask me |tell me |give me |i want )*(?:another|another one|one more|again|next|next one|once more|a new one|a hard one|a harder one|an easier one|my turn|rematch|more|yes|yeah|sure|ok|okay|yes please)(?: please| time| then)*$", said.strip_edges().rstrip("?!., ").to_lower()):
			_at = _m.feelings.age
			match _last:
				"riddle": return _new_riddle()
				"spy": return ["then i look. what do you spy? say the color.", "idea"] if YourWords._has("my turn", said) else _new_spy()
				"number", "my number": return _begins("guess the number" if _last == "number" else "guess my number")
				"hands": return _begins("rock paper scissors")
				"rather": return _new_rather()
		_last = "" if _m.feelings.age - _at > 45.0 * maxf(_m.pace, 1.0) else _last
		return []
	_last = on
	if YourWords._has("^(?:no more(?: games)?|stop(?: it| the game)?|enough|i don't want to(?: play)?(?: anymore)?|let's stop|never ?mind|not now|boring|this is boring|end(?: the)? game|quit)\\b", bare):
		on = ""
		return ["okay. it was a good one.|okay. we can go on another day." if _cat() else "quitting while i'm ahead? smart.|fine. i was winning, though.", "plain"]
	var out: Array = call("_" + on.replace(" ", "_"), bare, said)
	if not out.is_empty():
		_at = _m.feelings.age
	return out


func _begins(said: String) -> Array:
	const ASKS := "^(?:hey |ok |so |then |now |and |please |haha |(?:can|could|will) (?:you|we) |(?:do|want to|wanna|do you want to|let's|lets|let us|i want to|we could|how about|what about|tell me|give me|ask me|got|have you got|do you (?:know|have)|play|playing|i know|try)\\b ?)*"
	if YourWords._has(ASKS + "(?:an?(?:other)? |any |some |the |more |one more |a good |a new |a hard |an easy )*riddles?(?: for me| please| then| now| game)*$", said):
		return _new_riddle()
	if YourWords._has(ASKS + "(?:a round of |another round of |some )?(?:i spy|eye spy|i spy with my little eye)(?: with (?:me|you))?(?: please| again)?$", said):
		return _new_spy()
	var spy := YourWords._has("^(?:ok |so |hm+ |then |my turn |now )*(?:i|eye) spy(?: with my little eye)?,? (?:something|a thing|sth)(?: that is| that's| which is)?,? ?(.+)$", said)
	if spy:
		return _guesses_yours(spy.get_string(1))
	if YourWords._has(ASKS + "(?:a round of |another round of |some )?(?:rock,? paper,? (?:and )?scissors?|rps)(?: with (?:me|you))?(?: please| again)?$", said):
		on = "hands"
		_g = {"mine": 0, "yours": 0}
		return ["yes. on three. rock, paper or scissors?|i only have paws. they're all rock. no, i'll try. say yours." if _cat() else "oh, you're on. rock, paper or scissors? say it!|i was born for this. go. what do you throw?", "happy"]
	if YourWords._has(ASKS + "(?:guess (?:the |my |a )?number|(?:the )?number(?: guessing)? game|numbers? guessing(?: game)?)(?: with (?:me|you))?(?: please| again)?$|^(?:ok |hey )*(?:think|you think) of a number(?: between.*)?$", said):
		on = "number"
		_g = {"it": 1 + _m._rng.randi() % 30, "tries": 0}
		return ["i have one. between one and thirty. it's a quiet one. guess.|okay. it's in my head. one to thirty. which is it?" if _cat() else "got it. one to thirty. you'll never get it. go.|one to thirty. i wrote it on my paw. no peeking. guess!", "idea"]
	if YourWords._has("^(?:ok |hey |so |now |then |my turn )*(?:i(?:'m| am) thinking of a number|i have a number|guess my number|guess (?:which|what) number (?:i'm|i am) thinking(?: of)?|i(?:'ve| have) got a number|(?:guess )?(?:what|which) number am i thinking(?: of)?)(?: (?:between|from) (\\d+) (?:and|to) (\\d+))?(?: now)?$", said):
		var span := YourWords._has("(\\d+) (?:and|to) (\\d+)", said)
		on = "my number"
		_g = {"low": mini(int(span.get_string(1)), int(span.get_string(2))) if span else 1, "high": clampi(maxi(int(span.get_string(1)), int(span.get_string(2))), 2, 1000000) if span else 100, "tries": 0}
		return _next_number("")
	if YourWords._has(ASKS + "(?:an?(?:other)? |some |one more |more )*would you rather(?: questions?| game)?(?: please)?$", said):
		return _new_rather()
	return []


# --- Riddles ---------------------------------------------------------------------------------------

func _new_riddle() -> Array:
	var fresh := riddles().filter(func(r: Dictionary) -> bool: return not asked.has(r.asks))
	if fresh.is_empty():
		asked.clear()
		fresh = riddles()
	_g = {"one": _one_of(fresh), "tries": 0, "hinted": false}
	asked[_g.one.asks] = true
	on = "riddle"
	return [_g.one.asks, "idea"]


func _riddle(bare: String, _said: String) -> Array:
	var r: Dictionary = _g.one
	if r.right.search(bare):
		on = ""
		won += 1
		_m.feelings.now.joy = minf(_m.feelings.now.joy + 0.1, 1.0)
		return ["yes. %s. you thought about it from the right side.|yes. how did you do that? i needed a whole evening.|%s. yes. do you want another one?" .replace("%s", r.answer) if _cat() else "%s! yes! okay, that one was easy. want a hard one?|hey! who told you? %s, correct.|%s. fine. you're good. another one?".replace("%s", r.answer), "happy"]
	if YourWords._has("^(?:i )?(?:give up|don't know|do not know|dunno|no idea|no clue)|^(?:idk|tell me|what is it|what|what's the answer|the answer|answer|say it|i can't|pass|skip|hm+)\\b", bare):
		if not _g.hinted and YourWords._has("give up|tell me|answer|what is it|say it|pass|skip", bare) == null:
			return _hint()
		on = ""
		return [("%s. it was there the whole time.|it's %s. do you see it now?" if _cat() else "%s! ha! got you. another one?|it's %s. write it down, use it on the cat.").replace("%s", r.answer), "happy"]
	if YourWords._has("\\b(?:hint|clue|tip|help)\\b", bare):
		return _hint()
	if bare.split(" ", false).size() > 5 or YourWords._has("^(?:why|how|who|where|when|can|could|do|did|make|build|come|you|let's|are|i)\\b", bare):
		on = "" if YourWords._has("^(?:make|build|come|let's)\\b", bare) else on
		return []
	_g.tries += 1
	if _g.tries == 3 and not _g.hinted:
		return _hint()
	var it := Talking.sayable(bare.left(30))
	return [("%s? no. but i like that one, too.|hm. no. you're near it, though. or behind it.|not %s. think a bit more to the left." if _cat() else "%s? nope. nice try.|ha! no. want a hint?|no, but i'm stealing that answer.").replace("%s", it if it != "" else "that"), "idea"]


func _hint() -> Array:
	_g.hinted = true
	return [("a small hint: %s" if _cat() else "fine, a hint: %s") % _g.one.hint, "idea"]


# --- I spy ---------------------------------------------------------------------------------------------

func _around() -> Array:
	var here := CatMind._flat(_m._player.position)
	return _m.refer.things().filter(func(i: Dictionary) -> bool:
		return i.get("at") is Array and Vector2(i.at[0], i.at[1]).distance_to(here) < SEES and World.name_of(i) != "" and not Referring.colors_of(i).is_empty() and Gate.kind_words(World.name_of(i)))


func _new_spy() -> Array:
	var some := _around()
	if some.size() < 2:
		on = ""
		return ["there's not much here yet. let's go where more things are.|here? there's only floor. i spy floor." if _cat() else "around here? i spy nothing. let's go where my stuff is.|too empty here. walk a bit, then ask again.", "plain"]
	on = "spy"
	var one: Dictionary = _one_of(some)
	_g = {"id": int(one.id), "name": World.name_of(one), "tries": 0, "hints": 0, "far": INF}
	return ["i spy with my little eye something %s." % Referring.colors_of(one)[0], "idea"]


func _spy(bare: String, said: String) -> Array:
	var it: Dictionary = _m._world.by_id(_g.id)
	if it.is_empty():
		on = ""
		return ["oh. it's gone. then nobody won.", "surprise"]
	var here := CatMind._flat(_m._player.position)
	if YourWords._has("\\b(?:hint|clue|tip|help)\\b|^(?:idk|i don't know|no idea|dunno|hm+)$", bare):
		_g.hints += 1
		if _g.hints == 1:
			return ["it starts with %s." % str(_g.name)[0], "idea"]
		var far := Vector2(it.at[0], it.at[1]).distance_to(here)
		return ["it's %s. walk around, i'll say when it's warm." % ("very close" if far < 4.0 else ("a few steps away" if far < 9.0 else "a bit further off")), "idea"]
	if YourWords._has("^(?:i )?give up|^(?:tell me|what is it|what|the answer|say it)$", bare):
		on = ""
		return [("%s. over there. it looked at you the whole time." if _cat() else "%s! right there! open your eyes, tall one!") % Referring.called(it), "happy"]
	if YourWords._has("\\b(?:warm|warmer|cold|colder|close|closer|near|hot)\\b", bare):
		var now := Vector2(it.at[0], it.at[1]).distance_to(here)
		var before: float = _g.far
		_g.far = now
		return ["very warm. it's nearly touching you." if now < 2.5 else ("warmer." if now < before - 0.5 else ("colder." if now > before + 0.5 and before != INF else ("warm." if now < 6.0 else "cold."))), "idea"]
	var guess := _m.talking._thing_in(bare)
	var found := _m.refer.pick(said, [], false)
	if guess == "" and found.items.is_empty() or YourWords._has("^(?:why|how|who|where|when|can you|could you|make|build|come|let's)\\b", bare):
		return []
	if found.items.any(func(i: Dictionary) -> bool: return int(i.id) == int(_g.id)) or guess == _g.name or str(_g.name).contains(guess) and guess.length() > 2:
		on = ""
		won += 1
		it.fondness = minf(float(it.get("fondness", 0.3)) + 0.05, 1.0)
		return ["yes. that one. now you. i close my eyes. nearly.|yes. you saw what i saw. your turn." if _cat() else "yes! took you long enough. your turn!|ding ding! okay, now you. make it hard.", "happy"]
	_g.tries += 1
	var other := Talking.sayable(guess if guess != "" else World.name_of(found.items[0]))
	return [("%s? no. that one's nice, too.|no. but now i'm looking at %s, too.|no. do you want a hint?" % ["the " + other, "the " + other] if _cat() else "the %s? nope. cold.|no! want a hint?|nope. use your eyes. both of them." % other), "idea"]


## You spy something: it guesses what really stands there and looks like that.
func _guesses_yours(how: String) -> Array:
	var some := _around()
	on = "you spy"
	_g = {"how": how, "said": [], "some": some}
	return _next_thing()


func _next_thing() -> Array:
	var how := str(_g.how)
	var fits: Array = _g.some.filter(func(i: Dictionary) -> bool:
		return not _g.said.has(World.name_of(i)) and (Referring.colors_of(i).any(func(c: String) -> bool: return how.contains(c)) or how.length() < 3 and World.name_of(i).begins_with(how)))
	if fits.is_empty():
		fits = _g.some.filter(func(i: Dictionary) -> bool: return not _g.said.has(World.name_of(i)))
	if fits.is_empty() or _g.said.size() >= 5:
		on = ""
		return ["i don't see it. you win. what was it?|i give up. show me?" if _cat() else "you're making that up. fine, i give up. what is it?|okay, okay, you win. what was it?", "plain"]
	var one := World.name_of(_one_of(fits))
	_g.said.append(one)
	return [("is it the %s?|hm. the %s?" if _cat() else "easy. the %s!|the %s! it's the %s, right?").replace("%s", one), "idea"]


func _you_spy(bare: String, said: String) -> Array:
	if YourWords._has("^(?:no+|nope|nah|wrong|cold|not that|try again|guess again|colder|warm|warmer|close|almost)\\b", said.strip_edges()):
		return _next_thing()
	if YourWords._has("^(?:yes+|yeah|yep|yup|right|correct|that's it|exactly|you got it|bingo|good job|well done|ding)\\b", said.strip_edges()):
		on = ""
		return ["i saw you look at it. a bit.|yes? oh. i'm good at this." if _cat() else "ha! nothing gets past me.|too easy. eyes like a raccoon.", "happy"]
	return []


# --- Numbers -----------------------------------------------------------------------------------------

func _number(bare: String, _said: String) -> Array:
	if YourWords._has("give up|tell me|what is it", bare):
		on = ""
		return [("%d. it was hiding behind the others." if _cat() else "%d! ha! my paw doesn't lie.") % _g.it, "happy"]
	if YourWords._has("\\b(?:hint|clue|help)\\b", bare):
		return ["it's %s." % ("one of the even ones" if _g.it % 2 == 0 else "one of the odd ones"), "idea"]
	var hit := YourWords._has("\\b(\\d{1,6})\\b", _digits(bare))
	if hit == null:
		return []
	var n := int(hit.get_string(1))
	_g.tries += 1
	if n == _g.it:
		on = ""
		won += 1
		return [("%d. yes. %s" if _cat() else "%d! %s") % [n, ("in one try. are you in my head?" if _g.tries == 1 else ("only %d tries. that's good." % _g.tries if _g.tries < 6 else "you kept going. i like that."))], "happy"]
	var far := absi(n - int(_g.it))
	if n > _g.it:
		return ["lower. %s|a bit less. %s".replace("%s", "but warm." if far < 4 else "") if _cat() else "too high.%s|lower!%s".replace("%s", " but ooh, close." if far < 4 else ""), "idea"]
	return ["higher. %s|more than that. %s".replace("%s", "but warm." if far < 4 else "") if _cat() else "too low.%s|higher!%s".replace("%s", " but ooh, close." if far < 4 else ""), "idea"]


static func _digits(text: String) -> String:
	const WORDS := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
	for i in range(WORDS.size() - 1, -1, -1):
		text = RegEx.create_from_string("\\b%s\\b" % WORDS[i]).sub(text, str(i), true)
	text = text.replace("thirty", "30")
	return RegEx.create_from_string("\\b20[ -]([1-9])\\b").sub(text, "2$1")


func _next_number(before: String) -> Array:
	if _g.low > _g.high:
		on = ""
		return ["that can't be. did your number move?" if _cat() else "hold on. you're cheating! i respect that.", "surprise"]
	_g.guess = (int(_g.low) + int(_g.high)) / 2 + (_m._rng.randi() % 3 - 1 if int(_g.high) - int(_g.low) > 8 else 0)
	_g.tries += 1
	return [before + (("hm. %d?|is it %d?" if _cat() else "%d! no? higher or lower?|i say %d.").replace("%d", str(_g.guess))), "idea"]


func _my_number(bare: String, said: String) -> Array:
	if YourWords._has("^(?:yes+|yeah|yep|yup|right|correct|that's it|exactly|you got it|bingo|how did you)\\b", said.strip_edges()):
		on = ""
		return ["i heard it a little. when you thought it loud." if _cat() else "ha! mind reader. that'll be one snack.", "happy"]
	if YourWords._has("\\b(?:higher|more|bigger|up|too low|larger|above)\\b", bare):
		_g.low = int(_g.guess) + 1
		return _next_number("")
	if YourWords._has("\\b(?:lower|less|smaller|down|too high|below|under)\\b", bare):
		_g.high = int(_g.guess) - 1
		return _next_number("")
	if YourWords._has("^(?:no+|nope|nah|wrong)$", said.strip_edges()):
		return ["is it more, or less?" if _cat() else "higher or lower? i need something to work with.", "idea"]
	return []


# --- Rock, paper, scissors ----------------------------------------------------------------------------

func _hands(bare: String, _said: String) -> Array:
	var hit := YourWords._has("\\b(rock|stone|paper|scissors?)\\b", bare)
	if hit == null:
		if YourWords._has("^(?:again|one more|another|next|go|ready|best of|rematch)\\b", bare):
			return ["yes. rock, paper or scissors?" if _cat() else "again! what do you throw?", "happy"]
		return []
	var yours := {"stone": "rock", "scissor": "scissors"}.get(hit.get_string(1), hit.get_string(1)) as String
	var mine: String = _one_of(["rock", "paper", "scissors"])
	if mine == yours:
		return [("%s, too. we thought the same thing." if _cat() else "%s! same! stop reading my mind. again!") % mine, "surprise"]
	var i_win: bool = {"rock": "scissors", "paper": "rock", "scissors": "paper"}[mine] == yours
	_g["mine" if i_win else "yours"] += 1
	var stands := " %d to %d." % [_g.yours, _g.mine]
	if i_win:
		return [("%s. i win. sorry. a bit sorry." if _cat() else "%s! read it and weep!") % mine + stands, "happy"]
	return [("%s. you win. mine was only shy." if _cat() else "%s. what?! best of a hundred.") % mine + stands, "happy" if _cat() else "surprise"]


# --- Would you rather ---------------------------------------------------------------------------------

func _new_rather() -> Array:
	on = "rather"
	_g = {"two": _one_of(RATHER.filter(func(r: Array) -> bool: return r != _g.get("two")))}
	return ["would you rather %s, or %s?" % _g.two, "idea"]


func _rather(bare: String, said: String) -> Array:
	if YourWords._has("^(?:what about you|and you|you|what would you)\\b", bare):
		var mine := int(hash(str(_g.two) + _m.whose)) % 2
		return [("%s. i thought about it before you asked." if _cat() else "%s. not even close.") % _g.two[mine], "idea"]
	if YourWords._has("^(?:another|one more|next|again)\\b", bare):
		return _new_rather()
	var a := _alike(bare, _g.two[0])
	var b := _alike(bare, _g.two[1])
	if YourWords._has("\\b(?:first|former)\\b", bare): a = 9
	if YourWords._has("\\b(?:second|last|latter)\\b", bare): b = 9
	if YourWords._has("\\b(?:both|neither|none)\\b", bare):
		return ["both? you can't have both. you can, a bit.|that's not one of the two. i'll allow it." if _cat() else "that's cheating. i love it.|neither? boring. pick!", "happy"]
	if a == b:
		return []
	var took := 0 if a > b else 1
	var same: bool = took == int(hash(str(_g.two) + _m.whose)) % 2
	if same:
		return ["me too. exactly that one. why did you take it?|yes. then we'd do it together." if _cat() else "same! see, that's why we get along.|correct answer. there was one.", "happy"]
	return ["oh. i'd take the other one. then we'd wave.|hm. why that one? i'd have said the other." if _cat() else "really?! the other one! all day! okay. your life.|wrong, but brave. want another one?", "idea"]


static func _alike(a: String, b: String) -> int:
	var out := 0
	for w in b.replace(",", "").split(" ", false):
		if w.length() > 3 and not w in ["very", "have", "that", "with"] and YourWords._has("\\b%s" % w.left(w.length() - 1 if w.length() > 4 else w.length()), a):
			out += 1
	return out
