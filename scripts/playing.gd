class_name Playing
extends RefCounted
## A game going on, see game.gd: who is in it, whose turn it is, and who gets the point. The one who asked keeps it going.
## If you stay close when they start, you are in it too.

const AGAIN := 620.0            # seconds before one of them asks for another game
const NEAR_YOU := 9.0
const FIELD := 9.0              # metres around the middle
const CAUGHT := 1.5
const FOUND := 2.4
const STEPS := 5                # of something to repeat

var card := {}
var host: CatMind
var players: Array[String] = [] # "cat", "raccoon", "you"
var score := {}
var record := {}                # who -> {name: {"played", "won", "love"}}
var played := 0
var _owed := ""                # who wanted to play when the other one had no time
var last := {}                  # how the last one ended, for the checks

var wanted := {}                # the game you asked for
var _teach := {}                # one of them asked you how a game goes: {"who", "name", "until"}
var _offer := {}                # one of them asked you "do you want to play tag?": {"who", "card", "until"}
var _with_you_last := {}        # what you played last, for "again": {"card", "at"}
var _world: World
var _asked := {}                # who -> when it last wanted to
var _phase := ""
var _yours := false              # you asked for this one
var _first := ""                 # who begins, if you said so
var _with := ""                 # who it is going to ask
var _tries := 0
var _waits := 0
var turns := {}                 # play -> [rounds, won by the one whose turn it was]
var _time := 0.0
var _rounds := 0
var _turn := 0
var _middle := Vector2.ZERO
var _goal := Vector2.ZERO
var _aim := 0.0
var _out := {}                  # caught or found
var _seen := {}                 # where the one who can't see last heard somebody
var _spots := []                # where the one who looks will look
var _hidden := {}               # who -> spot
var _poses := []
var _wrong := -1
var _watching := false
var _reacts := {}
var _you_were := Vector2.ZERO
var _you_fast := 0.0
var _stones: Array[MeshInstance3D] = []
var _throws := {}


func _init(world: World) -> void:
	_world = world


func is_on() -> bool:
	return host != null


func _mind(who: String) -> CatMind:
	return _world.mind if who == "cat" else (_world.friend if who == "raccoon" else null)


func _at(who: String) -> Vector2:
	return CatMind._flat(_world.player.position) if who == "you" else _mind(who)._here()


func _is_it() -> String:
	return players[_turn % players.size()]


func _others() -> Array:
	return players.filter(func(w: String) -> bool: return w != _is_it())


# --- You want to -----------------------------------------------------------------------------

const PLAY := "^(?:(?:hey|ok|okay|so|then|now|come on|please|yes|yeah|oh|hm+|and|maybe|how about(?: we)?|what about)[,.! ]+)*(?:(?:let'?s|let us|wanna|(?:do |would )?(?:you |u )?(?:want to|wanna|like to)|can we|could we|shall we|should we|we (?:could|should|can)|i (?:want to|wanna)|will you|can you|could you|i(?:'d| would) like to)(?: (?:go|both|all|two|three|please|now|just))*) (?:play|do|have) (.{3,120})$|^(?:play|playing) (.{3,60})$"
const DARE := "^(?:(?:hey|ok|okay|so|then|now|come on|haha|oh)[,.! ]+)*(?:(?:let'?s|let us|wanna|(?:do you )?want to|can we|shall we|i(?:'ll| will)|(?:i )?bet (?:i|you) can(?:'?t| ?not)?|i(?:'m| am) gonna|you can'?t|you can not|try to|come)(?: (?:and|all|both|go))* )?(race|catch|chase|hide|tag|find)(?: (?:me|you|each other|us|together|there|if you can|and seek))*$|^tag,? you'?re it$|^(?:ok(?:ay)?,? |now |then )*(?:(?:i(?:'ll| will)? |you |go |go and )(?:count|hide|seek)|count to ten|(?:come )?find me|hide)(?:,? (?:and |then )?(?:i|you) (?:hide|count|seek|look))*(?: now)?$"
## Said like this, it's their turn to run after you, or to look for you.
const THEIR_TURN := "\\b(?:catch|chase|find) me\\b|\\byou'?re it\\b|^(?:ok(?:ay)?,? |now |then )*(?:i(?:'ll| will)? hide|you (?:count|seek)|count to ten)|\\byou can(?:'?t| ?not) catch\\b"
const AGAIN_PLEASE := "^(?:(?:ok|okay|yes|yeah|haha|sure|please|one|let'?s|play|do|that was fun|good game|gg)[,.! ]*)*(?:again|one more(?: time| round| game)?|another (?:one|round|game)|once more|rematch|more)(?: please)?$"
const ENOUGH := "\\b(?:stop (?:it|playing|the game|now)|no more(?: games?| playing)?|enough|i(?:'m| am) (?:done|out)|i don'?t want to (?:play|do this)|let'?s stop|i (?:quit|give up)|end the game)\\b|^stop$"


## You said something about playing. What it answers, or nothing: [words, tone, whether they start].
func hears(m: CatMind, said: String) -> Array:
	var bare := said.to_lower().strip_edges().rstrip("?!., ")
	var now := m.feelings.age
	var slow := maxf(m.pace, 1.0)
	if is_on() and players.has("you") and Game._match(ENOUGH).search(bare):
		_with_you_last = {"card": card, "at": now}
		_stop()
		_owed = ""
		for who in ["cat", "raccoon"]: # and none of them starts another one right away
			if _mind(who):
				_asked[who] = _mind(who).feelings.age
		return ["okay! that was fun.|okay. good game!", "happy", false]
	if is_on() and players.has(m.whose):
		if players.has("you"):
			return []
		if Game._match("^(?:hey |oh |wait )*(?:(?:can|may|could) i|let me|i (?:want|wanna|would like|'?d like) ?(?:to)?|i'?ll) (?:play|join)(?: in)?(?: too| with (?:you|you (?:two|guys)|you both)| you(?: two| guys)?| please| as well)*$").search(bare): # they play, and you'd like to, too
			var this := card
			_stop()
			return ["yes! come on, all of us!|sure! the more the better.", "happy", _agrees(m, this)[2]]
		if Game._match(PLAY).search(bare) == null and Game._match(DARE).search(bare) == null:
			return []
		_stop() # with you it's more fun
	if not _with_you_last.is_empty() and now - float(_with_you_last.at) < 90.0 * slow and Game._match(AGAIN_PLEASE).search(bare):
		return _agrees(m, _with_you_last.card)
	if not _offer.is_empty(): # it asked whether you want to
		var o := _offer
		if now >= o.until or o.who == m.whose:
			_offer = {}
		if now < o.until and o.who == m.whose:
			match Talking.agrees(bare):
				1: return _agrees(m, o.card) if not o.card.is_empty() else hears(m, "let's play a game")
				-1: return ["okay. maybe later!|okay. what do you want to do?", "plain", false]
	if not _teach.is_empty(): # it asked how that goes
		var t := _teach
		_teach = {}
		if now < t.until and t.who == m.whose:
			var plain := Game._match("^(?:you|we|i|one|well|so|it's|its|it is|like|when|first|um+|ok|okay)[, ]+").sub(bare, "")
			var new := Game.from_words(t.name if t.name != "" else ("" if plain.split(" ").size() > 4 else plain), bare)
			if not new.is_empty():
				return _learned(m, new)
			if t.has("creator"):
				match Talking.agrees(bare):
					1:
						m.deeds.do(m.deeds.weigh("wish", "playing " + t.name))
						return [Calling.in_words("playing " + t.name), "idea", false]
					-1: return ["okay. then let's play something else.", "plain", false]
			elif t.name != "" and bare.split(" ").size() > 3 and Game._match("^(?:no\\b|never ?mind|forget it|what|who|why|where|when|can you|do you|are you)").search(bare) == null: # it understood, but nobody can do that here
				_teach = {"who": m.whose, "name": t.name, "until": now + 60.0 * slow, "creator": true}
				return ["oh, we can't do that here yet. should i ask the creator for it?|that sounds fun! but it's not here yet. should i ask the creator?", "idea", false]
			if Game._match("^(?:idk|i don'?t know|no idea|not sure|you (?:choose|pick|decide)|look it up|dunno)\\b").search(bare):
				m._with_you.heard.wants("%s game rules" % t.name if t.name != "" else "playground games")
				return ["okay, then i'll look it up.|okay. i'll find out on the computer.", "idea", false]
	var ask := Game._match(PLAY).search(bare)
	var dare := Game._match(DARE).search(bare)
	if ask == null and dare == null:
		if Game._match("^(?:what|which) games? (?:do you know|can (?:we|you) play|are there|do you (?:like|have))\\b|^do you know (?:any|some) games?\\b").search(bare) and not Game.known.is_empty():
			var names := Game.known.keys().slice(-3)
			return ["i know %s. do you want to play?" % (names[0] if names.size() == 1 else ", ".join(PackedStringArray(names.slice(0, -1))) + " and " + names[-1]), "happy", false]
		var how := Game._match("^(?:how (?:do (?:you|we|i)|does (?:one )?)(?: play)?|what are the rules (?:of|for)) (?:the game )?(.{3,40}?)(?: go| work)?$").search(bare)
		if how and Game.known.has(how.get_string(1)):
			return ["%s! do you want to play it?" % Game.told(Game.known[how.get_string(1)]), "idea", false]
		return []
	var name := dare.get_string(0).trim_suffix(" with me") if dare else (ask.get_string(1) + ask.get_string(2))
	if dare:
		name = {"race": "a race", "hide": "hide and seek", "find": "hide and seek"}.get(dare.get_string(1), "tag" if Game._match("\\b(?:tag|catch|chase)\\b").search(bare) else "hide and seek")
	_first = m.whose if Game._match(THEIR_TURN).search(bare) else "you"
	var any := Game._match("^(?:with (?:me|us)|an?(?:other)? (?:new |different |fun |little )?game|games?|something|anything|together|now|outside|some games?)(?: (?:with me|together|now|please|outside|else))*$").search(name) != null
	if any:
		if not Game.known.is_empty():
			var one := _which(m, "you")
			if not one.is_empty():
				return ["yes! let's play %s!|okay! i want to play %s." % [one.name, one.name], "happy", _agrees(m, one)[2]]
		_teach = {"who": m.whose, "name": "", "until": now + 60.0 * slow}
		return ["yes! which game? how does it go?|okay! but i don't know any games yet. how does yours go?", "happy", false]
	var parts := Game._match("^(?:(?:an?|the|this|my) (?:\\w+ )?game (?:called )?|something )?(.{0,40}?)(?:,? (?:where|in which|and|that goes|like this:?)(?= ))(?! seek)(.*)$").search(name)
	var first := parts.get_string(1).strip_edges() if parts else name
	var rest := parts.get_string(2) if parts else ""
	for known: String in Game.known:
		if known == first or known == name or first.trim_prefix("a ") == known:
			return _agrees(m, Game.known[known])
	var new := Game.from_words(first, rest)
	if not new.is_empty():
		return _learned(m, new)
	if Game._match("^(?:an? |the |some )?games?$").search(first):
		first = ""
	first = Game._match("^(?:an?|the|some) +|(?: game| again| with (?:me|us|you)| together| please| now)+$").sub(first, "", true).strip_edges()
	if first.length() < 3 or first.split(" ").size() > 4 or not Gate.kind_words(first) or Game._match("\\b(?:music|song|songs|guitar|piano|videos?|pretend|dead|dress up|sounds?|it|that|this|me|you|jokes?|a trick)\\b").search(first):
		return []
	_teach = {"who": m.whose, "name": first, "until": now + 60.0 * slow}
	return ["i don't know %s yet. how does it go?|%s? how do you play that?" % [first, first], "idea", false]


## Whatever they say goes past here: "do you want to play tag?" means it, and your "yes" starts it.
func offers(m: CatMind, says: String) -> void:
	var hit := Game._match("\\bdo you want to play(?: (.{3,30}?))?\\?").search(says.to_lower())
	if hit == null or is_on():
		return
	var name := hit.get_string(1)
	if Game._match("^(?:an?(?:other)? |the )?games?$|^it$|^(?:something|with me)$").search(name):
		name = ""
	var c: Dictionary = Game.known[name] if Game.known.has(name) else (Game.from_words(name) if name != "" else {})
	if name == "" or not c.is_empty():
		_offer = {"who": m.whose, "card": c, "until": m.feelings.age + 60.0 * maxf(m.pace, 1.0)}


## What it could play with you right now, by name.
func a_game_for(m: CatMind) -> String:
	var c := _which(m, "you") if not Game.known.is_empty() else {}
	return c.get("name", "hide and seek")


func _learned(m: CatMind, new: Dictionary) -> Array:
	if Game.learn(new):
		m.feelings.feel("you taught it a game", {"interest": 0.2, "joy": 0.15, "company": 0.15, "you.gratitude": 0.05}, "%s showed me a game. It's called \"%s\": %s." % [Senses._first(m.feelings.your_name()), new.name, Game.told(new)])
	return _agrees(m, new)


func _agrees(m: CatMind, c: Dictionary) -> Array:
	if m.feelings.now.energy < -0.75 or m.feelings.you.hurt > 0.45:
		return ["not now. i'm too tired to run. later, okay?" if m.feelings.you.hurt <= 0.45 else "not right now. i'm still upset.", "sleepy", false]
	if c.play in ["copy", "toss"] and _partner(m) in ["", "you"]:
		return ["we need one more for %s. let's play it when %s has time, too." % [c.name, "the raccoon" if m.whose == "cat" else "the cat"], "plain", false]
	wanted = c
	_owed = "" # you come first
	if not m.deeds._can_now() and m.doing != "tap":
		var then := "we race" if c.name.contains("rac") else "we play %s" % c.name
		return ["yes! i'll just finish this, then %s.|okay! one moment, then %s." % [then, then], "happy", true]
	var mine := _first == m.whose
	return [{"chase": "okay! run, i'm coming!|yes! i'll get you!" if mine else "yes! i'll run, and you catch me!|okay! you're it. try to catch me!", "seek": "okay! you hide, i count.|yes! go and hide. i won't look." if mine else "yes! you count, i hide.|okay! close your eyes, i'll hide.", "race": "okay! ready?|yes! i'm fast, just so you know."}.get(c.play, "yes! let's play %s!" % c.name), "happy", true]


# --- Wanting to ----------------------------------------------------------------------------

func _partner(m: CatMind) -> String:
	var o := _world.other_of(m.whose)
	if o and not o.in_bed and o.doing != "sleep" and m.feelings.them.liking - m.feelings.them.hurt > -0.1:
		return o.whose
	return "you" if _you_are_there(m, 14.0) else ""


func _you_are_there(m: CatMind, far: float) -> bool:
	return not _world.player.seated and not World.alone and m._here().distance_to(_at("you")) < far and m._with_you.comfort() > 0.0


func wish(m: CatMind, w: Dictionary) -> void:
	if Game.known.is_empty() or is_on() or _world.away or _partner(m) == "":
		return
	var f := m.feelings
	var o := _world.other_of(m.whose)
	# Last time one of them had no time for it. As soon as both do, they make up for it.
	var now: bool = _owed != "" and o != null and Company.IDLE.has(o.doing) and not o.in_bed and f.age - float(_asked.get(m.whose, -1e6)) > 45.0
	if not now and f.age - _asked.get(m.whose, -1e6) < AGAIN:
		return
	var long := clampf((f.age - _asked.get(m.whose, 0.0)) / 900.0, 0.0, 6.0) # the longer ago, the more it wants to
	w.game = 4.5 * (0.8 + long) * maxf(0.35 + 0.5 * f.who.playful + 0.4 * f.now.joy + 0.3 * f.now.energy - 0.4 * maxf(f.now.company, 0.0), 0.0)
	if now:
		w.game = maxf(w.game, 20.0) * 2.0
	elif o and not Company.IDLE.has(o.doing) and not Company.BUSY.has(o.doing): # it sees that the other one is in the middle of something
		w.game *= 0.6


func start(m: CatMind) -> bool:
	_asked[m.whose] = m.feelings.age
	var with := _partner(m)
	if not wanted.is_empty() and not is_on(): # you did
		if wanted.play in ["chase", "seek", "race"]:
			with = "you"
		card = wanted
	else:
		card = _which(m, with)
	_yours = not wanted.is_empty()
	wanted = {}
	if card.is_empty() or is_on() or with == "":
		return false
	host = m
	_with = with
	_tries = 0
	_waits = 0
	players = [m.whose]
	_phase = "going"
	if with != "you": # it sees somebody coming, and waits a moment
		var o := _mind(with)
		if o.doing in ["rest", "wander"]:
			o._walking = false
			o._be("rest", clampf(m._here().distance_to(o._here()) / 0.9, 4.0, 20.0))
	m.doing = "game_go"
	m._go(_world.ground.nearest_free(_at(with) + (m._here() - _at(with)).normalized() * 2.0))
	return true


func _which(m: CatMind, with: String) -> Dictionary:
	var best := {}
	var top := 0.0
	var mine: Dictionary = record.get(m.whose, {})
	var all := Game.known.values()
	# Two games it knows well can become one that is its own.
	var well := all.filter(func(c: Dictionary) -> bool: return mine.has(c.name) and mine[c.name].played >= 2)
	if well.size() >= 1 and all.size() >= 2 and m._rng.randf() < 0.3:
		var new := Game.mix(well[m._rng.randi() % well.size()], all[m._rng.randi() % all.size()])
		if not new.is_empty() and Game.learn(new):
			m.feelings.feel("it made up a game", {"pride": 0.25, "joy": 0.2, "interest": 0.2}, "I made up a game. It's called \"%s\": %s. Nobody has ever played it." % [new.name, Game.told(new)])
			return new
	for c: Dictionary in all:
		if with == "you" and c.play in ["copy", "toss"]: # those need another pair of paws
			continue
		var pull: float = (mine[c.name].love if mine.has(c.name) else 0.65) + m._rng.randf() * 0.6
		if pull > top:
			top = pull
			best = c
	return best


## The state it was in is over: it got where it was going, or it has stood there long enough.
func next(m: CatMind, doing: String) -> void:
	if doing == "game" or host != m:
		if is_on() and players.has(m.whose):
			m._be("game", 60.0)
		else:
			m._rest()
		return
	_ask(m)


## The other one stands beside it and wants to play. When it's done with what it was doing, it looks up.
func waits_for(m: CatMind) -> bool:
	return is_on() and _phase == "going" and _with == m.whose and host != m and host._here().distance_to(m._here()) < 6.0 \
			and m.feelings.now.energy > -0.75 and m.feelings.them.hurt < 0.5 and not m.architect.must_build()


func _ask(m: CatMind) -> void:
	var o := _world.other_of(m.whose)
	var f := m.feelings
	if _with == "raccoon" or _with == "cat":
		if o._here().distance_to(m._here()) > 4.0 and _tries < 4: # it had walked on
			_tries += 1
			m.doing = "game_go"
			m._go(_world.ground.nearest_free(o._here() + (m._here() - o._here()).normalized() * 2.0))
			return
		if not (Company.IDLE.has(o.doing) or Company.BUSY.has(o.doing)) and not o.in_bed and _waits < 10: # in the middle of something. It sits down and waits
			_waits += 1
			m._be("game_go", 4.0)
			return
	if not _yours:
		f.say("do you want to play?|let's play!" if _owed == "" else ("do you have time to play now?|now we can play!" if _owed == m.whose else "you wanted to play, right?|okay, let's play now!"), "happy", 0.86)
		_owed = ""
	m._be("game", 60.0)
	if o and o._here().distance_to(m._here()) < (12.0 if _yours else 4.5) and not o.in_bed and (Company.IDLE.has(o.doing) or Company.BUSY.has(o.doing) and 0.45 + o.feelings.them.liking + 0.4 * o.feelings.who.playful - 0.8 * o.feelings.them.hurt > m._rng.randf()):
		o._walking = false
		o._be("game", 60.0)
		players.append(o.whose)
	if (_you_are_there(m, NEAR_YOU) or _yours and not _world.player.seated and m._here().distance_to(_at("you")) < 14.0) and card.play in ["chase", "seek", "race"]:
		players.append("you")
	if players.size() < 2:
		_asked[m.whose] = f.age - AGAIN + 180.0 # soon again
		_owed = m.whose
		f.feel("nobody wanted to play", {"company": -0.08, "calm": -0.05}, "I wanted to play %s. Nobody had time. I'll ask again later." % card.name if m.senses.ready_for("nobody plays", 1500.0) else "")
		_stop()
		return
	for who in players:
		if who != "you": # that counts as having seen each other
			_mind(who)._company._since.any = _mind(who).feelings.age
	score = {}
	for who in players:
		score[who] = 0
	_middle = m._here()
	var room := 0.0
	for i in 12:
		var p := _world.ground.random_place(m._here(), 11.0, m._rng)
		if _world.ground.room_at(p) > room and p.length() > 7.0:
			room = _world.ground.room_at(p)
			_middle = p
	_rounds = 0
	_turn = m._rng.randi() % mini(players.size(), 2)
	if _yours and _first != "" and players.has(_first) and card.play != "race":
		_turn = players.find(_first)
	elif _is_it() == "you":
		_turn = 0
	_ready()


# --- Rounds --------------------------------------------------------------------------------

func _begin(phase: String) -> void:
	_phase = phase
	_time = 0.0


func _go(who: String, to: Vector2, hurry := 1.0) -> void:
	var m := _mind(who)
	if m == null:
		return
	m.hurry = hurry
	m._go(_world.ground.nearest_free(to))


func _halt(who: String) -> void:
	var m := _mind(who)
	if m:
		m._walking = false
		m._be("game", 60.0)


func _ready() -> void:
	_out = {}
	_seen = {}
	_aim = 0.0
	_begin("ready")
	var it := _is_it()
	match card.play:
		"chase":
			for who: String in _others():
				_go(who, _away_from(who, _at(it)), 1.7)
			_halt(it)
		"seek":
			_hide()
			_halt(it)
		"copy":
			_poses = []
			_wrong = -1
			var other: String = _others()[0]
			_go(it, _middle)
			_go(other, _middle + Vector2.from_angle(1.0) * 2.6)
		"race":
			var rng := host._rng
			_goal = _middle
			for i in 10:
				var p := _world.ground.random_place(_middle, 16.0, rng)
				if absf(p.distance_to(_middle) - 13.0) < absf(_goal.distance_to(_middle) - 13.0):
					_goal = p
			for i in players.size():
				if card.still and players[i] == it and it != "you":
					_go(it, _goal, 1.4)
				else:
					_go(players[i], _middle + (_goal - _middle).orthogonal().normalized() * (i * 1.6 - 0.8), 1.3)
			_watching = false
		"toss":
			_throws = {}
			_goal = _world.ground.nearest_free(_middle + Vector2.from_angle(host._rng.randf() * TAU) * 6.0)
			for i in players.size():
				_go(players[i], _middle + (_goal - _middle).orthogonal().normalized() * (i * 1.7 - 0.85))
	if it == "you" and not (_yours and _rounds == 0): # it said so already
		host.feelings.say({"seek": "now you count!|you look for me!"}.get(card.play, "you're it!"), "happy", 0.9)


## Out of reach, but not out of the game.
func _away_from(who: String, danger: Vector2) -> Vector2:
	var best := _middle
	var top := -INF
	for i in 9:
		var p := _world.ground.random_place(_middle, FIELD, host._rng)
		var good := p.distance_to(danger) + 2.0 * minf(_gap(_at(who), p, danger), 5.0)
		if good > top:
			top = good
			best = p
	return best


## How close it would come to someone on the way.
static func _gap(from: Vector2, to: Vector2, danger: Vector2) -> float:
	var ahead := from.move_toward(to, 0.6) # right where it stands doesn't count
	return Geometry2D.get_closest_point_to_segment(danger, ahead, to).distance_to(danger)


func tick(delta: float) -> void:
	if not is_on() or _phase == "going":
		if is_on() and host.doing != "game_go":
			_stop()
		return
	for who in players: # somebody was petted, frightened, or had enough
		if who != "you" and _mind(who).doing != "game":
			_stop()
			return
	if players.has("you"):
		var you := _at("you")
		_you_fast = you.distance_to(_you_were) / maxf(delta, 0.001)
		_you_were = you
		if you.distance_to(_middle) > 26.0 or _world.player.seated: # you went somewhere else
			players.erase("you")
			if players.size() < 2:
				host.feelings.feel("you went away in the middle of the game", {"company": -0.1, "you.missing": 0.05}, "We were playing. Then %s was gone. I waited at the line for a bit." % host.feelings.your_name())
				_stop()
				return
			_turn = 0
			_ready()
			return
	_time += delta
	_pose(delta)
	match _phase:
		"ready": _wait_for_it()
		"go": call("_" + str(card.play), delta)
		"after":
			if _time > 2.2:
				_after()


func _wait_for_it() -> void:
	var it := _is_it()
	var long: float = {"chase": 2.6, "seek": 9.0}.get(card.play, 3.0)
	var there := players.all(func(w: String) -> bool: return w == "you" or w == it or not _mind(w)._walking)
	if card.play in ["copy", "race", "toss"] and not players.all(func(w: String) -> bool: return w == "you" or not _mind(w)._walking) and _time < 25.0:
		return
	if card.play == "race" and players.has("you") and it != "you" and _at("you").distance_to(_middle) > 4.0 and _time < 12.0:
		return # it waits until you stand at the line
	if card.play == "seek" and not there and _time < 16.0:
		return
	if _time < long:
		return
	_begin("go")
	if card.play in ["race", "chase", "seek"]:
		host.feelings.say("go!|ready, set, go!", "happy", 0.84)
	if card.play == "race":
		for who in players:
			if not (card.still and who == it and it != "you"):
				_go(who, _goal, _speed(who))


func _speed(who: String) -> float:
	var f := _mind(who).feelings if _mind(who) else host.feelings
	return (1.75 + 0.25 * f.now.energy + 0.2 * f.who.bold + 0.15 * f.now.joy + host._rng.randf_range(-0.15, 0.15)) * (Game.GOES[card.goes].speed if card.goes in ["hop", "low"] else 1.0)


func _point(who: String, what: String, note := "") -> void:
	if _phase == "after":
		return
	score[who] = score.get(who, 0) + 1
	var kept: Array = turns.get_or_add(card.play, [0, 0])
	kept[0] += 1
	kept[1] += int(who == _is_it())
	_rounds += 1
	for w in players:
		_halt(w)
	var m := _mind(who)
	if m:
		m.cat.hop = 0.8
		m.feelings.feel(what, {"joy": 0.12, "pride": 0.08, "energy": -0.02}, note)
	_begin("after")


func _after() -> void:
	var most := 0
	for who in players:
		most = maxi(most, score.get(who, 0))
	if most >= int(card.to) or _rounds >= int(card.to) * players.size():
		_finish()
		return
	_turn += 1
	if _is_it() == "you" and (card.play == "race" or not players.has("you")):
		_turn += 1
	_ready()


# --- The five kinds --------------------------------------------------------------------------

func _chase(delta: float) -> void:
	var it := _is_it()
	var running := _others().filter(func(w: String) -> bool: return not _out.has(w))
	for who: String in running:
		if _at(who).distance_to(_at(it)) < CAUGHT:
			_out[who] = true
			_halt(who)
			if it != "you":
				_mind(it).cat.tap()
			if card.still and running.size() > 1: # it has to stand there until all of them do
				continue
			_say(it, "got you.|you're it.")
			_point(it, "it caught somebody", "")
			return
	_aim -= delta
	if _aim <= 0.0:
		_aim = 0.45
		if it != "you":
			var nearest := ""
			for who: String in running:
				if nearest == "" or _at(who).distance_to(_at(it)) < _at(nearest).distance_to(_at(it)):
					nearest = who
			if card.goes == "blind": # it only has its ears
				if not _seen.has("at") or _time - _seen.when > 2.4 or _at(it).distance_to(_seen.at) < 0.8:
					_seen = {"at": _at(nearest) + Vector2.from_angle(host._rng.randf() * TAU) * host._rng.randf_range(0.0, 2.0), "when": _time}
				_go(it, _seen.at, 1.25)
			else:
				_go(it, _at(nearest), _speed(it) * (0.76 + minf(_time / 90.0, 0.2)))
		for who: String in running:
			if who != "you" and (not _mind(who)._walking or _at(who).distance_to(_at(it)) < 5.5 and _gap(_at(who), _mind(who)._goal, _at(it)) < _at(who).distance_to(_at(it)) - 0.4):
				_go(who, _away_from(who, _at(it)), _speed(who))
	if _time > ((9.0 if card.goes != "blind" else 15.0) if it != "you" else 40.0):
		_point(running[0], "nobody could catch it", "They ran after me the whole time. I'm still here.")


func _hide() -> void:
	var it := _is_it()
	var from := _at(it)
	_hidden = {}
	_spots = []
	for item in _world.items_in(Rect2(_middle, Vector2.ZERO).grow(15.0)):
		if item.get("tall", 0.0) > 0.9 and not item.has("held") and World.size_of(item).length() > 1.0:
			var at := World.spot_of(item)
			var size := World.size_of(item)
			var p := _world.ground.nearest_free(at + (at - from).normalized() * (maxf(size.x, size.y) * 0.5 + 0.9))
			if p.distance_to(from) > FOUND + 1.5 and p.distance_to(at) < maxf(size.x, size.y) * 0.5 + 2.2:
				_spots.append(p)
	while _spots.size() < 4:
		_spots.append(_world.ground.random_place(_middle, 15.0, host._rng))
	for who: String in _others():
		if who != "you":
			var spot: Vector2 = _spots[host._rng.randi() % _spots.size()]
			_hidden[who] = spot
			_go(who, spot, 1.9)
	# Which places the other one looks at first is its own idea: it doesn't know.
	for i in range(_spots.size() - 1, 0, -1):
		var j := host._rng.randi() % (i + 1)
		var kept: Vector2 = _spots[i]
		_spots[i] = _spots[j]
		_spots[j] = kept


func _seek(delta: float) -> void:
	var it := _is_it()
	var left := _others().filter(func(w: String) -> bool: return not _out.has(w))
	for who: String in left:
		if _at(who).distance_to(_at(it)) < (FOUND if it != "you" else 2.4):
			_out[who] = true
			_say(it, "found you.|there you are.")
			if who != "you":
				_mind(who).cat.hop = 0.7
			if left.size() == 1:
				_point(it, "it found somebody", "")
				return
	_aim -= delta
	if it != "you" and not _mind(it)._walking and _aim <= 0.0:
		_aim = 1.4 # a look around
		if not _spots.is_empty():
			_go(it, _spots.pop_back(), 1.25)
		else:
			_go(it, _world.ground.random_place(_middle, 15.0, host._rng), 1.25)
	if _time > (24.0 if it != "you" else 60.0):
		_say(left[0], "i was here.|i won.")
		_point(left[0], "nobody found it", "I sat behind it and didn't breathe. Nobody found me. That's my place now.")


func _copy(_delta: float) -> void:
	# A new one each time, and all the ones before it. First one of them, then the other.
	var it := _is_it()
	var other: String = _others()[0]
	var many := _poses.size()
	if many == 0 or _time > many * 2 * 0.8 + 0.6:
		if many >= STEPS:
			_point(other, "it remembered all of it", "I remembered all %d. It's only a list." % STEPS)
			return
		_poses.append([Vector4(0.45, 0, 0, 0), Vector4(0, 0.4, 0, 0), Vector4(0, -0.4, 0, 0), Vector4(0, 0, 0, 0.45), Vector4(0, 0, 0.3, 0)][host._rng.randi() % 5])
		var f := _mind(other).feelings
		if host._rng.randf() < 0.05 * _poses.size() * (1.2 - 0.3 * f.now.interest - 0.3 * f.now.calm):
			_wrong = host._rng.randi() % _poses.size()
		_time = 0.0
		return
	if _wrong >= 0 and _time > (many + _wrong + 1) * 0.8:
		_say(it, "no. wrong.|not like that.")
		_point(it, "the other one forgot one", "")


func _race(delta: float) -> void:
	var it := _is_it()
	var watcher: String = it if card.still and it != "you" else ""
	for who in players:
		if who != watcher and _at(who).distance_to(_goal) < (1.7 if who == "you" or watcher != "" else 1.2):
			_say(who, "first.|i was first.")
			_point(who, "it was there first", "")
			return
	if watcher != "":
		_aim -= delta
		if _aim <= 0.0:
			_watching = not _watching
			_aim = host._rng.randf_range(1.6, 3.0) if _watching else host._rng.randf_range(1.8, 4.2)
			for who in players:
				_reacts[who] = host._rng.randf_range(0.1, 0.85) if _watching else host._rng.randf_range(0.2, 0.7)
			_seen = {"when": _time}
		var since: float = _time - _seen.get("when", 0.0)
		for who in players:
			if who == watcher:
				continue
			if not _watching:
				if who != "you" and not _mind(who)._walking and since > _reacts[who]:
					_go(who, _middle if _out.has(who) else _goal, _speed(who) * 0.8)
			elif who != "you" and since > _reacts[who]:
				_halt(who)
			if _watching and since > 0.5 and since < 0.7 + delta and (_you_fast > 0.8 if who == "you" else _mind(who)._walking) and not _out.has(who):
				_out[who] = true
				_say(watcher, "i saw you.|back.")
				if who != "you":
					_go(who, _middle, 1.4)
			if _out.has(who) and _at(who).distance_to(_middle) < 3.0:
				_out.erase(who)
		if _out.has("you") and _at("you").distance_to(_goal) < 4.0: # it takes that seriously
			_say(watcher, "no. back.")
	elif _time > 1.0:
		for who in players:
			if who != "you" and not _mind(who)._walking:
				_go(who, _goal, _speed(who))
	if _time > 34.0:
		_point(watcher if watcher != "" else players[0], "nobody got there", "")


func _toss(delta: float) -> void:
	for i in players.size():
		var who := players[i]
		var from := _time - 1.0 - i * 2.2
		if from >= 0.0 and not _throws.has(who):
			_throws[who] = _mind(who).nerves.throws_at(_goal, 0.7 + 0.1 * (absi(hash(card.name)) % 8))
			_mind(who).cat.tap()
			_throw(who)
		if _throws.has(who) and i < _stones.size() and is_instance_valid(_stones[i]):
			var t := clampf(from / 0.9, 0.0, 1.0)
			var flat := (_at(who)).lerp(_throws[who], t)
			_stones[i].position = Vector3(flat.x, 0.11 + 1.7 * sin(t * PI) + 0.8 * (1.0 - t) * (1.0 - t), flat.y)
			_stones[i].rotation = Vector3(from * 5.0, from * 3.0, 0) if t < 1.0 else Vector3(0, i * 0.7, 0)
	if _time > 1.0 + players.size() * 2.2 + 0.4:
		var best := players[0]
		for who in players:
			if _throws[who].distance_to(_goal) < _throws[best].distance_to(_goal):
				best = who
		_say(best, "closest.|that's mine.")
		_point(best, "its stone was closest", "")


func _throw(who: String) -> void:
	var stone := MeshInstance3D.new()
	if not VoxelPiece.skip_meshes:
		var box := BoxMesh.new()
		box.size = Vector3.ONE * 0.22
		var look := StandardMaterial3D.new()
		look.albedo_color = Color("ff8fc8") if who == "cat" else Color("7fd4c1")
		look.roughness = 0.6
		box.material = look
		stone.mesh = box
		stone.layers = 2
	_world.add_child(stone)
	_stones.append(stone)


# --- What it looks like ------------------------------------------------------------------------

func _pose(_delta: float) -> void:
	for who in players:
		var m := _mind(who)
		if m == null:
			continue
		var p := Vector4.ZERO
		if _phase == "after":
			pass
		elif card.play == "copy" and _phase == "go" and not _poses.is_empty():
			var step := floori(_time / 0.8)
			var mine := step if who == _is_it() else step - _poses.size()
			if mine >= 0 and mine < _poses.size():
				p = _poses[mine if who == _is_it() or mine != _wrong else (mine + 1) % _poses.size()] * sin(fposmod(_time / 0.8, 1.0) * PI)
				if mine == _wrong and who != _is_it():
					p = Vector4(p.w, -p.y, 0.0, p.x)
		elif card.play == "seek" and (who == _is_it() and _phase == "ready" or _hidden.has(who) and not m._walking and not _out.has(who)):
			p.w = 0.3 # counting, or making itself small
		elif m._walking and card.goes == "hop":
			p.x = absf(sin(_time * 7.0)) * 0.4
		elif m._walking and card.goes == "low":
			p.w = 0.4
		m.cat.pose = m.cat.pose.lerp(p, 0.4)


func look_at(m: CatMind) -> Vector3:
	if players.size() < 2 or card.is_empty():
		return Vector3.INF
	var it := _is_it()
	var up := Vector3(0, 1.1, 0)
	if m.whose == it:
		if _phase == "ready" and card.play == "seek": # no peeking
			var away: Vector2 = _at(it) * 2.0 - _middle
			return Vector3(away.x, 0.3, away.y)
		if card.play == "race" and card.still and _phase == "go" and not _watching:
			var off := _goal * 2.0 - _middle
			return Vector3(off.x, 1.0, off.y)
	if card.play == "toss":
		return Vector3(_goal.x, 0.1, _goal.y)
	if card.goes == "blind" and m.whose == it:
		return Vector3.INF
	var who: String = _others()[0] if m.whose == it else it
	var p := _at(who)
	return Vector3(p.x, 0, p.y) + up


func _say(who: String, words: String) -> void:
	var m := _mind(who)
	if m:
		m.feelings.say(words, "happy", 0.8)


# --- The end -----------------------------------------------------------------------------------

func _finish() -> void:
	_owed = ""
	var best := players[0]
	var most := -1
	var even := false
	for who in players:
		if score[who] > most:
			most = score[who]
			best = who
			even = false
		elif score[who] == most:
			even = true
	played += 1
	last = {"name": card.name, "score": score.duplicate(), "won": "" if even else best, "with": players.duplicate(), "rounds": _rounds}
	if players.has("you"):
		_with_you_last = {"card": card, "at": host.feelings.age}
		var tell := "good game! nobody won. again?|a tie! one more?"
		if not even:
			tell = "you won! again?|good game! you're good at this." if best == "you" else ("i won! one more?|yay, i won! that was fun." if best == host.whose else "good game! %s won." % host.feelings.their_name())
		host.talking.speak(tell, "happy")
	var numbers := " to ".join(PackedStringArray(players.map(func(w: String) -> String: return str(score[w]))))
	for who in players:
		var m := _mind(who)
		if m == null:
			continue
		var f := m.feelings
		var mine: Dictionary = record.get_or_add(who, {})
		if not mine.has(card.name):
			mine[card.name] = {"played": 0, "won": 0, "love": 0.5}
		var r: Dictionary = mine[card.name]
		var first: bool = r.played == 0
		var won := who == best and not even
		var fun := clampf(0.55 + 0.25 * f.who.playful + 0.2 * f.now.joy + (0.18 if won else -0.14 * (1.0 - f.who.kind)) - 0.03 * r.played + m._rng.randfn(0.0, 0.12), 0.0, 1.0)
		r.played += 1
		r.won += int(won)
		r.love = lerpf(r.love, fun, 0.4)
		m._days.enjoyed("game:" + str(card.name).replace(":", ""), fun, f)
		var them := "you" if players.has("you") and players.size() == 2 else "them"
		var name := f.your_name() if them == "you" else f.their_name()
		var note := ""
		if first:
			note = "We played \"%s\". %s. It ended %s." % [card.name, Senses._first(Game.told(card)), numbers]
		elif won:
			note = "I won at %s again.|%s. %s. I won." % [card.name, Senses._first(card.name), numbers] if m.senses.ready_for("wrote about a game", 1200.0) else ""
		elif not even and f.who.kind < 0.0:
			note = "I lost at %s. The rules are strange. I'll read them again." % card.name if m.senses.ready_for("wrote about a game", 1200.0) else ""
		var change := {"joy": 0.12 + 0.25 * fun, "company": 0.3, "energy": -0.12, "calm": 0.05, them + ".liking" if them == "them" else "you.warmth": 0.05}
		if them == "them":
			change["them.rivalry"] = 0.03 if not won and not even else -0.02
			change["them.hurt"] = -0.08
		if won:
			change.pride = 0.15
		f.feel("it played %s with %s" % [card.name, name], change, note)
	_stop()


func _stop() -> void:
	var were := players.duplicate()
	if host and not were.has(host.whose):
		were.append(host.whose)
	host = null
	players = []
	_phase = ""
	for stone in _stones:
		if is_instance_valid(stone):
			stone.queue_free()
	_stones.clear()
	for who: String in were:
		var m := _mind(who)
		if m == null:
			continue
		m.hurry = 1.0
		if m.doing in ["game", "game_go"]:
			m.cat.pose = Vector4.ZERO
			m._walking = false
			m._rest()


func to_data() -> Dictionary:
	return record.duplicate(true)


func from_data(d: Variant) -> void:
	record = {}
	if not d is Dictionary:
		return
	for who: String in ["cat", "raccoon"]:
		if d.get(who) is Dictionary:
			record[who] = {}
			for name: Variant in d[who]:
				var r: Variant = d[who][name]
				if name is String and r is Dictionary and ["played", "won", "love"].all(func(k: String) -> bool: return r.get(k) is float or r.get(k) is int):
					record[who][name] = {"played": int(r.played), "won": int(r.won), "love": clampf(r.love, 0.0, 1.0)}
