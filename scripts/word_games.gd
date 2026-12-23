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

## Twenty questions: what it asks -> what of data/twenty.txt that is.
const ASKS_ABOUT := [
	["animal", "is it an animal?", "does it breathe?"], ["food", "can one eat it?", "do i want to eat it?"], ["house", "does one find it in a house?", "is it in a house?"], ["outside", "is it outside?", "do you meet it outside?"],
	["big", "is it bigger than you?", "is it big? like, big big?"], ["small", "does it fit on a paw?", "could i carry it off in one paw?"], ["fly", "can it fly?", "does it fly?"], ["water", "does it live in water, or go on it?", "is it something with water?"],
	["legs4", "does it have four legs?", "four legs?"], ["fur", "does it have fur?", "is it furry? be honest."], ["wild", "does it live out in the wild?", "is it wild?"], ["pet", "do people live with it?", "do people keep it at home?"],
	["round", "is it round?", "does it roll?"], ["metal", "is it made of metal?", "metal? is it metal?"], ["machine", "is it a machine?", "does it have a plug or an engine?"], ["wheels", "does it have wheels?", "wheels?"],
	["loud", "is it loud?", "does it make a racket?"], ["soft", "is it soft?", "could i sleep on it?"], ["wood", "is it made of wood?", "wood?"], ["sweet", "is it sweet?", "is it sweet? say yes."],
	["sky", "is it up in the sky?", "do i have to look up for it?"], ["light", "does it make light?", "does it shine?"], ["music", "does it make music?", "can one play a song on it?"], ["furniture", "does it stand around in a room?", "is it furniture?"],
	["danger", "is it dangerous?", "could it hurt me?"], ["farm", "does one find it on a farm?", "is it a farm thing?"], ["green", "is it green?", "green?"], ["red", "is it red?", "red?"], ["yellow", "is it yellow?", "yellow?"], ["white", "is it white?", "white?"], ["gray", "is it gray?", "gray?"], ["brown", "is it brown?", "brown?"],
	["stripes", "does it have stripes?", "stripes? like me?"], ["bird", "is it a bird?", "bird?"], ["insect", "is it a very small one, with many legs?", "is it a bug?"], ["clothes", "does one wear it?", "do you wear it?"], ["hot", "is it hot?", "does it burn my paws?"], ["cold", "is it cold?", "is it cold?"],
	["made-up", "is it only in stories?", "is it from a story?"], ["building", "can one live in it?", "is it a building? please be a building."], ["toy", "does one play with it?", "is it a toy?"], ["tall", "is it tall?", "is it tall? i like tall."], ["glass", "is it made of glass?", "glass?"], ["long", "is it long?", "is it long?"],
	["fast", "is it fast?", "is it faster than me?"], ["slow", "is it slow?", "slow?"], ["sleep", "does one sleep in it?", "for sleeping?"], ["sit", "does one sit on it?", "for sitting?"], ["kitchen", "is it in a kitchen?", "kitchen thing?"], ["sharp|spikes", "does it have spikes?", "ouch? spikes?"], ["smart", "is it clever?", "is it smarter than the cat?"],
]
## What you may ask about its thing -> what of data/twenty.txt that is.
const MEANS := {
	"animal|alive|living|creature|breathe": "animal", "food|eat|edible|tasty|eaten": "food", "drink": "drink", "house|inside|indoors?|home|room": "house", "outside|outdoors?|nature": "outside", "big|bigger|large|huge": "big", "small|smaller|tiny|little": "small",
	"fly|flies|wings": "fly", "water|swim|swims|sea|ocean": "water", "four legs|4 legs|legs": "legs4", "fur|furry|fluffy|hairy": "fur", "wild|jungle|forest": "wild", "pet|pets": "pet", "round|circle|ball": "round", "metal|steel|iron": "metal", "machine|electric|electronic|electricity|battery|plug": "machine",
	"wheels|drive": "wheels", "loud|noise|noisy|sound": "loud", "quiet|silent": "quiet", "soft|cuddly": "soft", "wood|wooden": "wood", "sweet": "sweet", "sour": "sour", "sky|space": "sky", "light|shine|glow|bright": "light", "music|instrument": "music", "furniture": "furniture", "dangerous|danger|deadly|hurt|scary": "danger",
	"farm": "farm", "green": "green", "red": "red", "yellow": "yellow", "white": "white", "gray|grey": "gray", "brown": "brown", "blue": "blue", "black": "black", "orange": "orange", "pink": "pink", "stripes|striped": "stripes", "bird|feathers|beak": "bird", "insect|bug": "insect", "wear|clothes|clothing": "clothes", "hot|warm": "hot", "cold": "cold",
	"real|exist|made up|imaginary|magic|magical": "made-up", "building|live in": "building", "toy|play with": "toy", "tall|high": "tall", "glass": "glass", "long": "long", "fast|quick": "fast", "slow": "slow", "sleep": "sleep", "sit": "sit", "kitchen|cook": "kitchen", "spikes|spiky|prickly|sharp": "spikes", "plant|grow|grows": "plant", "vehicle|ride": "vehicle", "tail": "tail", "tool|use": "",
	"smart|clever": "smart", "old|ancient|extinct": "old", "stone|rock": "stone", "paper": "paper", "write": "write", "money|expensive": "shiny",
}
const HAS_DONE := ["stared at a wall for a whole hour", "eaten something off the floor", "hidden from the rain in a box", "forgotten why i walked somewhere", "talked to a lamp", "fallen asleep in the middle of a", "waved back at somebody who meant somebody else", "blamed the other one", "stayed up all night for no reason", "sung when i thought nobody was there", "named a rock", "gotten lost in my own house", "laughed at the wrong moment", "said 'you too' to somebody who said 'enjoy your meal'"]
const TRUTHS := ["what's something small that made you happy this week?", "when did you last laugh so hard it hurt?", "what are you secretly good at?", "what's the last thing you pretended to like?", "who do you think about when it's quiet?", "what did you want to be when you were small?", "what's a thing you never told anybody? you may say 'pass'.", "what would you do if nobody could see you for a day?", "what are you a little bit afraid of?", "what's the silliest thing you ever cried about?"]
const YOUR_DARES := ["jump three times and say 'i'm a bean'.", "run once around me. fast.", "don't say anything for ten seconds. ... go.", "say something nice to %s.", "walk backwards until you hit something.", "do your best owl. type it out.", "make up a word and tell me what it means.", "tell me a joke. a bad one."]

static var _riddles: Array[Dictionary] = []
static var _things := {}        # what everyday things are like: name -> its words

var on := ""                    # "riddle", "spy", "you spy", "number", "my number", "hands", "rather", "truth", "twenty", "my twenty", "lies", "its lies", "never", "kiss", "simon"
var learned := {}               # what you taught it at twenty questions: name -> its words
var _simon := false             # "simon says" stood in front of it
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


func to_data() -> Dictionary:
	var out := {}
	for name: String in learned:
		out[name] = " ".join(learned[name])
	return out


func from_data(d: Variant) -> void:
	if d is Dictionary:
		for name: Variant in d.keys().slice(0, 200):
			if name is String and name.length() < 28 and d[name] is String and d[name].length() < 300 and Gate.kind_words(name):
				learned[name] = d[name].split(" ", false)


func is_on() -> bool:
	return on != "" and _m.feelings.age - _at < FORGETS * maxf(_m.pace, 1.0)


func _cat() -> bool:
	return _m.whose == "cat"


func _one_of(some: Array) -> Variant:
	return some[_m._rng.randi() % some.size()]


## [what it says, tone] or [] if you aren't talking about a game.
func hears(said: String) -> Array:
	var bare := RegEx.create_from_string("^(?:(?:ok|okay|um+|uh+|hm+|well|so|oh|haha\\w*|lol|yes|yeah|hey|i think|i guess|maybe|is it|it's|its|it is)\\b[,.! ]*)+(?=\\S)").sub(said.strip_edges().rstrip("?!., "), "")
	var wants := _begins(said.strip_edges().rstrip("?!., ")) if not (is_on() and on == "truth" and YourWords._has("^(?:ok |now |so )*truth or dare", said)) else []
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
				"truth": return _begins("truth or dare")
				"twenty", "my twenty": return _begins("twenty questions" if _last == "twenty" else "guess what i'm thinking of")
				"lies", "its lies": return _its_lies() if _last == "lies" else _begins("two truths and a lie")
				"never": return _my_never()
		_last = "" if _m.feelings.age - _at > 45.0 * maxf(_m.pace, 1.0) else _last
		return []
	_last = on
	if YourWords._has("^(?:no more(?: games)?|stop(?: it| the game)?|enough|i don't want to(?: play)?(?: anymore)?|let's stop|never ?mind|not now|boring|this is boring|end(?: the)? game|quit)\\b", bare):
		on = ""
		return ["okay. it was a good one.|okay. we can go on another day." if _cat() else "quitting while i'm ahead? smart.|fine. i was winning, though.", "plain"]
	if on == "its lies":
		var which := _its_lies_hears(said)
		if which < 0:
			return [] if YourWords._has("^(?:hm+|idk|no idea|i don't know|give up|i give up|tell me)\\b", said) == null else _tells_lie(false)
		return _tells_lie(which == int(_g.lie))
	if on == "simon":
		_at = _m.feelings.age
		if _simon:
			_simon = false
			return []
		if YourWords._has("^(?:jump|hop|dance|sit|spin|turn|stretch|sing|come|stay|wave|clap|stop|go|touch|run|walk|stand|look|lie|roll|close|freeze)\\b", bare):
			return _simon_no(bare)
		return []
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
	if YourWords._has(ASKS + "(?:a round of |some )?truth or dare(?: with (?:me|you))?(?: please| again)?$", said):
		on = "truth"
		_g = {"turn": "you", "used": []}
		return ["yes. you first, i'm shy. truth or dare?|okay. i sit down for that. truth or dare?" if _cat() else "ha! you'll regret that. truth or dare?|finally, some drama. you first: truth or dare?", "happy"]
	if YourWords._has(ASKS + "(?:a round of |some )?(?:twenty|20) questions(?: with (?:me|you))?(?: please| again)?$|^(?:ok |now |my turn |let me guess )*(?:think of (?:something|a thing|an animal|an object)|you think of (?:something|a thing))(?: and i(?:'ll)? guess.*)?$", said):
		return _new_twenty()
	if YourWords._has("^(?:ok |okay |hey |so |now |then |my turn |can you )*(?:i(?:'m| am) thinking of (?:something|a thing|an animal|an object)|i have (?:something|a thing) in (?:my )?mind|(?:try to )?(?:guess|read) (?:what(?:'s| is| i(?:'m| am)) (?:in my (?:mind|head)|thinking(?: (?:of|about))?)|my mind|my thing))$", said):
		on = "my twenty"
		_g = {"yes": ["animal"] if said.contains("an animal") else [], "no": [], "asked": ["animal"] if said.contains("an animal") else [], "guessed": [], "now": ""}
		var first := _next_question()
		return [("okay. don't say it. %s" if _cat() else "i'll have it in ten. %s") % first, "idea"]
	if YourWords._has(ASKS + "(?:a round of |some )?(?:two|2) truths and (?:a|one|1) lie(?: with (?:me|you))?(?: please| again)?$", said):
		on = "lies"
		_g = {}
		return ["oh. yes. you say three, and i look at your ears. go.|okay. three things. one is bent. i find it." if _cat() else "i smell lies for a living. three things, go.|bring it. three things, one's a lie. i'm watching your eyebrows.", "idea"]
	if YourWords._has(ASKS + "(?:a round of |some )?never have i ever(?: with (?:me|you))?(?: please| again)?$", said):
		return _my_never()
	var never := YourWords._has("^(?:ok |so |my turn |hm+ )*never have i ever (.{3,60})$", said)
	if never:
		on = "never"
		return _did_it(never.get_string(1))
	if YourWords._has(ASKS + "(?:a round of |some )?(?:(?:kiss|marry|kill|fuck|date|hug),? ?(?:or |and )?){3}(?: with (?:me|you))?(?: please| again)?$", said):
		on = "kiss"
		return ["who are the three? say them, and i put each one somewhere.|okay. give me three names. or three things. things are easier." if _cat() else "ooh, dangerous. give me three names.|i love this one. it ends friendships. who are the three?", "idea"]
	if YourWords._has(ASKS + "(?:a round of |some )?simon says(?: with (?:me|you))?(?: please| again)?$", said):
		on = "simon"
		return ["okay. i only do it when simon says it. i don't know him, but okay.|yes. i'm listening for simon. go." if _cat() else "simon who? kidding. i'm unbeatable. go.|you won't catch me. go, simon.", "happy"]
	var simon := YourWords._has("^(?:ok |and |now |then )*simon says,? (.{2,60})$", said)
	if simon:
		on = "simon"
		_simon = true
		return ["", "", simon.get_string(1)]
	return []


# --- Truth or dare --------------------------------------------------------------------------------------

func _truth(bare: String, said: String) -> Array:
	if _g.turn == "its":
		if YourWords._has("^(?:truth or dare|t or d|your turn|now you|and you|you)$", bare) or YourWords._has("^(?:truth or dare)\\b", bare):
			_g.turn = "you"
			if _m._rng.randf() < 0.5:
				return [("truth. sometimes i sit on your place when you're gone. it's still warm, in my head. now you: truth or dare?|truth. i was once afraid of my own tail. it came from behind. you: truth or dare?" if _cat() else "truth: one of my walls is only standing because of paint. now you. truth or dare?|truth. i cried at a door once. beautiful hinges. your turn: truth or dare?"), "idea"]
			return ["", "", "hop", "dare. there, i did it. now you: truth or dare?" if _cat() else "dare! always dare. watch this! ... okay. you: truth or dare?"]
		if YourWords._has("^(?:truth|dare)$", bare) == null:
			return []
	if _g.turn == "you":
		var which := YourWords._has("^(?:(?:i (?:pick|choose|take|want)|hm+|uh+|um+|ok|let's say) )*(truth|dare)(?: (?:please|i guess|then))?$", bare)
		if which:
			var some := (TRUTHS if which.get_string(1) == "truth" else YOUR_DARES).filter(func(t: String) -> bool: return not _g.used.has(t))
			var one: String = _one_of(some if not some.is_empty() else TRUTHS)
			_g.used.append(one)
			_g.turn = "answers"
			return [one.replace("%s", "the raccoon" if _cat() else "the cat"), "idea"]
		if YourWords._has("^(?:your turn|you first|you go|you|now you|truth or dare)\\b", bare):
			_g.turn = "its"
			return _truth("your turn", said)
		return []
	_g.turn = "its"
	if YourWords._has("^(?:pass|no|nope|i (?:don't|won't|can't)|skip|next)\\b", bare):
		return ["okay. you can keep it. now you ask me.|that's fine. some things like it where they are. your turn to ask." if _cat() else "chicken! i respect that. okay, ask me.|booo. fine. your turn. ask me. i'm ready.", "happy"]
	if YourWords._has("^(?:done|did it|i did|there|ok done|i did it|ta-?da)\\b", bare):
		return ["i saw it. nearly all of it. now ask me.|you did it. now you ask me: truth or dare?" if _cat() else "ha! no way you did it. okay, i'm ready. ask me!|and nobody filmed it. shame. my turn! ask me.", "happy"]
	return ["oh. that's a real one. thank you. now you ask me.|i put that somewhere safe. now you: ask me truth or dare." if _cat() else "ha! i'm keeping that. okay, ask me.|now THAT was honest. my turn. ask me, i dare you.".to_lower(), "happy"]


# --- Twenty questions ---------------------------------------------------------------------------------

func things_known() -> Dictionary:
	if _things.is_empty():
		for line in FileAccess.get_file_as_string("res://data/twenty.txt").split("\n", false):
			if not line.begins_with("#") and line.contains(":"):
				_things[line.get_slice(":", 0)] = line.get_slice(":", 1).strip_edges().split(" ", false)
	return _things.merged(learned)


## It thinks of a thing, and you ask.
func _new_twenty() -> Array:
	on = "twenty"
	var all := things_known()
	var here := _around().map(func(i: Dictionary) -> String: return World.name_of(i)).filter(func(n: String) -> bool: return all.has(n))
	_g = {"it": _one_of(here) if not here.is_empty() and _m._rng.randf() < 0.4 else _one_of(all.keys()), "asked": 0}
	return ["okay. i have one. it's quite calm in there. ask me yes or no.|i'm thinking of a thing. ask. i only say yes or no, or i make a face." if _cat() else "got one! oh, that's a good one. ask me yes or no things.|okay. locked in. twenty questions, go!", "idea"]


func _twenty(bare: String, said: String) -> Array:
	var it: String = _g.it
	if YourWords._has("give up|^(?:tell me|what is it|the answer|say it|i don't know|no idea|idk)$", said.rstrip("?!., ")):
		on = ""
		return [("%s. it sat behind my ears the whole time." % Cards.a(it) if _cat() else "%s! ha! i win. again?" % Cards.a(it)), "happy"]
	if YourWords._has("\\b(?:hint|clue|help)\\b", bare):
		return ["it's something %s." % _word_for(_one_of(Array(things_known()[it]))), "idea"]
	var asked := said.rstrip("?!., ")
	var plain := RegEx.create_from_string("^(?:(?:ok|so|hm+|then|and|is|it|does|do|can|could|would|a|an|the|you|i|one|have|has|made|of|like|kind|type|in|on|my|guess|think|maybe|that|this)\\b ?)+").sub(asked, "")
	var all := things_known()
	if plain == it or plain == Cards.plural(it) or Kinds.one(plain) == it:
		on = ""
		won += 1
		return [("yes. %s. now i can stop holding my face." if _cat() else "%s! yes! who told you? the cat told you.") % Cards.a(it), "happy"]
	if YourWords._has("^(?:ok |so |hm+ |and |then )*(?:is|does|do|can|could|would|has|are|was|did|will|a|an|the|it's|i think|maybe)\\b", asked) == null and not all.has(plain):
		return []
	_g.asked += 1
	if _g.asked > 20:
		on = ""
		return ["that was twenty. it was %s." % Cards.a(it), "happy"]
	if YourWords._has("\\b(?:here|this room|see it|around here|in this (?:world|place))\\b", asked):
		return ["yes. it's here somewhere." if _around().any(func(i: Dictionary) -> bool: return World.name_of(i) == it) else "not here, no.", "idea"]
	for said_as: String in MEANS:
		if YourWords._has("\\b(?:%s)\\b" % said_as, asked) and MEANS[said_as] != "":
			var yes: bool = Array(all[it]).has(MEANS[said_as])
			if YourWords._has("\\b(?:real|exist)\\b", asked):
				yes = not yes
			return _yes_or_no(yes)
	if all.has(plain) or Kinds.is_a_thing(plain):
		if Kinds.fits(it, plain) > 0.0:
			return _yes_or_no(true)
		return [("no. not %s." if _cat() else "%s? nope!") % Cards.a(plain), "idea"]
	return ["hm. sometimes. it depends on the day.|i don't know that about it. ask something else." if _cat() else "ehh. kind of? don't build on it.|no idea! i only know it from outside. next question.", "idea"]


func _yes_or_no(yes: bool) -> Array:
	if yes:
		return ["yes.|yes. you're near it.|mhm. yes, it does that.".replace("it does that", "that's so") if _cat() else "yep.|yes! careful, you're getting warm.|yes. ugh. good question.", "idea"]
	return ["no.|no. not that one.|no. but i like that you asked." if _cat() else "nope.|nope! keep digging.|no. ha.", "idea"]


static func _word_for(w: String) -> String:
	return {"legs4": "with four legs", "legs8": "with many legs", "house": "in a house", "water": "with water", "fly": "that flies", "wheels": "with wheels", "sky": "in the sky", "fur": "with fur", "outside": "outside", "machine": "with a plug or an engine", "food": "one can eat", "animal": "that breathes", "wood": "made of wood", "metal": "made of metal", "danger": "dangerous", "stripes": "with stripes", "pet": "people live with", "tail": "with a tail", "farm": "on a farm", "ears": "with ears", "shell": "with a shell", "horn": "with a horn", "light": "that shines", "music": "that makes music", "furniture": "that stands in a room", "clothes": "one wears", "building": "with walls", "vehicle": "that takes you somewhere", "stone": "made of stone", "glass": "made of glass", "paper": "made of paper"}.get(w, w)


## You think of a thing, and it asks: always what splits best what it could still be.
func _left() -> Array:
	var all := things_known()
	return all.keys().filter(func(n: String) -> bool:
		if _g.guessed.has(n):
			return false
		var wrong := 0
		for w: String in _g.yes:
			wrong += int(not Array(all[n]).has(w))
		for w: String in _g.no:
			wrong += int(Array(all[n]).has(w))
		return wrong <= int(_g.get("slack", 0)))


func _next_question() -> String:
	var all := things_known()
	var left := _left()
	if left.is_empty() and int(_g.get("slack", 0)) < 1:
		_g.slack = 1 # one answer was a matter of taste
		left = _left()
	if left.is_empty() or _g.asked.size() >= 20:
		_g.now = "gives up"
		return "i don't know it. what was it?" if _cat() else "okay, okay. you win. what is it?"
	var best := []
	var how := 0.0
	for row: Array in ASKS_ABOUT:
		if _g.asked.has(row[0]):
			continue
		var yes := left.filter(func(n: String) -> bool: return Array(all[n]).has(row[0].get_slice("|", 0))).size()
		var good := float(mini(yes, left.size() - yes)) / left.size() + _m._rng.randf() * 0.06
		if yes > 0 and yes < left.size() and good > how:
			how = good
			best = row
	if left.size() <= 2 or best.is_empty():
		var n: String = _one_of(left)
		_g.now = "is it " + n
		_g.guessed.append(n)
		return ("is it %s?" if _cat() else "it's %s! right?") % Cards.a(n)
	_g.now = best[0]
	_g.asked.append(best[0])
	return best[1] if _cat() else best[2]


func _my_twenty(bare: String, said: String) -> Array:
	said = said.strip_edges().rstrip("?!., ")
	if _g.now == "gives up" or YourWords._has("^(?:it's|it is|it was|the answer (?:is|was)|i was thinking of|no,? it(?:'s| was)) (?:an? |the |my )?([a-z][a-z -]{1,24})$", said) and not YourWords._has("\\b(?:big|small|both|kind of|sometimes)\\b", said):
		var what := RegEx.create_from_string("^(?:(?:it's|it is|it was|it|the answer|is|was|i was thinking of|no|a|an|the|my)\\b,? ?)+").sub(said, "")
		if what == "" or what.split(" ").size() > 3:
			return []
		var name := Talking.sayable(Kinds.one(what))
		on = ""
		if YourWords.is_private("my " + name) or not Gate.kind_words(name):
			return ["oh. okay. you win.", "happy"]
		var words: Array = _g.yes.duplicate()
		learned[name] = PackedStringArray(words)
		return [("%s. oh. of course. i know that for next time." if _cat() else "%s?! i was so close! i'm writing that down. rematch?") % Cards.a(name), "happy"]
	var yes := YourWords._has("^(?:yes+|yeah|yep|yup|ye|yea|correct|right|sure|it (?:is|does|can|has)|kind of|kinda|sort of|mostly|usually|of course|i think so|exactly|bingo|you got it|that's it|how did you)\\b", said) != null
	var no := YourWords._has("^(?:no+|nope|nah|not|it (?:isn't|doesn't|can't)|never|wrong|negative)\\b", said) != null
	if str(_g.now).begins_with("is it "):
		if yes:
			on = ""
			won += 0
			return [("yes? oh. i saw it standing behind your words. it took me %d." if _cat() else "ha! %d questions! i'm a genius. a fluffy one.") % maxi(_g.asked.size() + 1, 1), "happy"]
		if no:
			return [("not %s. okay. %s" if _cat() else "not %s? hm! %s") % [Cards.a(str(_g.now).trim_prefix("is it ")), _next_question()], "idea"]
		return []
	if yes or no:
		_g["yes" if yes else "no"].append(str(_g.now).get_slice("|", 0))
		return [("okay. %s|good. %s" if _cat() else "aha. %s|got it. %s").replace("%s", _next_question()), "idea"]
	if YourWords._has("^(?:sometimes|maybe|i don't know|not sure|depends|it depends|hard to say|both|idk|dunno|could be)\\b", said):
		return [("then i ask another way. %s" if _cat() else "useless. fine. %s") % _next_question(), "idea"]
	return []


# --- Two truths and a lie, never have i ever, and the others ---------------------------------------------------

func _lies(bare: String, said: String) -> Array:
	said = said.rstrip("?!., ")
	if _g.has("guess"):
		if YourWords._has("^(?:yes+|yeah|yep|right|correct|that's (?:it|the lie|right)|you got it|bingo|how did)\\b", said):
			return _its_lies(("i knew it. your voice went round there. my turn: " if _cat() else "ha! human lie detector. raccoon lie detector. my turn: "))
		if YourWords._has("^(?:no+|nope|nah|wrong|that's true|it's true|that one's true)\\b", said):
			return _its_lies(("no? then you're good at it. now me: " if _cat() else "what?! you did that? respect. okay, my turn: "))
		return []
	if YourWords._has("^(?:your turn|you first|you go|you start)\\b", bare):
		return _its_lies()
	var three := Array(RegEx.create_from_string("\\s*(?:[,;.]|\\b(?:and|one|two|three|first|second|third|1|2|3)\\b[.:)]?)\\s*(?=(?:i|my|i'm|i've|and|once)\\b)").sub(said, "\n", true).split("\n", false)).map(func(t: String) -> String: return t.strip_edges().trim_prefix("and ")).filter(func(t: String) -> bool: return t.length() > 4)
	if three.size() == 1 and said.split(" ").size() < 14 and YourWords._has("^(?:i|my|i'm|i've|once)\\b", said): # one at a time
		_g.some = _g.get("some", []) + [said]
		if _g.some.size() < 3:
			return [["one. hm. go on.", "two. and the last one?"][_g.some.size() - 1] if _cat() else ["okay. that's one. next!", "suspicious. and the third?"][_g.some.size() - 1], "idea"]
		three = _g.some
	if three.size() < 3:
		return []
	var odd := func(t: String) -> float: return _m._rng.randf() * 1.2 + float(YourWords._has("\\b(?:space|famous|million|president|lion|shark|won|celebrity|king|queen|moon|broke|never|twice|hundred|snake|movie|tv|plane|jumped)\\b", t) != null)
	var at := 0
	for i in 3:
		if odd.call(three[i]) > odd.call(three[at]):
			at = i
	_g.guess = at
	var nth: String = ["first", "second", "last"][at]
	return [("the %s one. it walks a bit crooked. is that the lie?|hm. i think the %s one is bent. yes?" if _cat() else "the %s one! i smell it from here! that's the lie!|the %s one. nobody does that. lie!").replace("%s", nth), "idea"]


## Three things about itself, out of what it really did here.
func _its_lies(before := "") -> Array:
	on = "its lies"
	var names := _m.refer.things().filter(func(i: Dictionary) -> bool: return World.name_of(i) != "" and Gate.kind_words(World.name_of(i)))
	var mine := names.filter(func(i: Dictionary) -> bool: return World.maker_of(i) == _m.whose).map(func(i: Dictionary) -> String: return "i made the " + World.name_of(i))
	var others := names.filter(func(i: Dictionary) -> bool: return World.maker_of(i) != "" and World.maker_of(i) != _m.whose).map(func(i: Dictionary) -> String: return "i made the " + World.name_of(i))
	var true_ones: Array = mine.slice(0, 40) + (["i can purr with my whole back", "i once stared at a wall for an hour", "i like corners"] if _cat() else ["i fell off my own roof once", "i eat bread out of the bin", "i can hold a hammer"])
	true_ones.shuffle()
	var lie: String = _one_of(others) if not others.is_empty() and _m._rng.randf() < 0.6 else _one_of(["i can drive a bus", "i have a brother in paris", "i don't like snacks", "i was on tv", "i can count to a million", "i'm afraid of soup"])
	var three := [true_ones[0], true_ones[1], lie]
	var at := _m._rng.randi() % 3
	three[2] = three[at]
	three[at] = lie
	_g = {"lie": at, "three": three}
	return [before + "%s. %s. %s." % three, "idea"]


func _tells_lie(right: bool) -> Array:
	on = ""
	var it: String = str(_g.three[int(_g.lie)])
	var fact := RegEx.create_from_string("^i made (the .+)$").sub(it, "$1 isn't from me") if it.begins_with("i made ") else "'%s' was the lie" % it
	if right:
		won += 1
		return [("yes. %s. my ears told you, didn't they?" if _cat() else "ugh. yes. %s. i need a better face.") % fact, "happy"]
	return [("no, that one's true. %s." if _cat() else "ha! nope! %s. i'm an artist.") % fact, "happy"]


func _its_lies_hears(said: String) -> int:
	if YourWords._has("\\b(?:first|1st|one|1)\\b(?! (?:two|three))", said) and not YourWords._has("\\b(?:second|last|third|two|three|2|3)\\b", said):
		return 0
	if YourWords._has("\\b(?:second|2nd|two|2|middle)\\b", said):
		return 1
	if YourWords._has("\\b(?:third|3rd|three|3|last)\\b", said):
		return 2
	var best := -1
	var how := 0
	for i in 3:
		var like := _alike(said, str(_g.three[i]).replace("made ", ""))
		if like > how:
			how = like
			best = i
	return best


func _never(_bare: String, said: String) -> Array:
	said = said.strip_edges().rstrip("?!., ")
	if YourWords._has("^(?:i have|i did|yes+|yeah|yep|guilty|me too|same|of course|once|many times|maybe once)\\b", said):
		return ["you did? how was it? ... now you say one.|oh. then you win that one. your turn." if _cat() else "ha! i knew it! tell me everything. then it's your turn.|same, honestly. your turn!", "happy"]
	if YourWords._has("^(?:me neither|neither have i|no+|nope|never|i haven't|i never|nah)\\b", said):
		return ["me neither. we could, one day. now you.|then we both still have it in front of us. your turn." if _cat() else "never? we fix that tomorrow. your turn.|boring! no, kidding. you go.", "happy"]
	if YourWords._has("^(?:your turn|you|you go|another|another one|next|go)$", said):
		return _my_never()
	return []


func _my_never() -> Array:
	on = "never"
	var one: String = _one_of(["seen the sea", "been on a bus", "worn shoes", "eaten a whole cake alone", "been in an elevator", "had a phone", "gotten a letter", "slept in a real bed at a hotel", "met a cow", "ridden a bicycle"])
	return ["never have i ever %s. and you?" % one, "idea"]


func _did_it(what: String) -> Array:
	if absi(hash(what + _m.whose)) % 2 == 0:
		return ["i have. it was on a quiet day. i'd do it again.|oh. i have. don't tell him." if _cat() else "oh, i have. twice. no regrets.|i plead the fifth. ... yes. yes, i have.", "happy"]
	return ["me neither. now i want to.|not me. we're even." if _cat() else "me neither, and i'm shocked at myself.|not yet! what's your friday like?", "happy"]


func _kiss(_bare: String, said: String) -> Array:
	var three := Array(RegEx.create_from_string("\\s*(?:,|\\band\\b|\\bor\\b)\\s*").sub(said.strip_edges().rstrip("?!., "), "\n", true).split("\n", false)).map(func(t: String) -> String: return Talking.sayable(t.strip_edges()).left(22)).filter(func(t: String) -> bool: return t != "")
	if three.size() != 3:
		return []
	on = ""
	three.sort_custom(func(a: String, b: String) -> bool: return hash(a + _m.whose) < hash(b + _m.whose))
	return [("i'd marry %s. %s gets one small kiss. and %s has to go for a very long walk." if _cat() else "marry %s, for the kitchen. kiss %s, why not. and %s ... sorry. it's just business.") % three, "happy"]


func _simon_no(what: String) -> Array:
	return [("simon didn't say it. i'm still sitting. nearly." if _cat() else "ha! simon didn't say that! nice try.") if what != "" else "", "happy"]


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
