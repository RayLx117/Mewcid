class_name CatMind
extends Node
## What the cat does: gets an idea, thinks it over, then makes, plays, acts, visits, remembers or
## sleeps. Its feelings (feelings.gd) choose between these, and everything that happens feeds back into them.
##
## Everything runs from tick(), so automatic checks can run hours of it in seconds.

const SPEED := 1.3
const STEP := 0.05            # seconds of thinking per step
const PATIENCE := 3           # times it tries to reach a place before giving up
## What he does more or less than the cat.
const WAITS := 25.0
const HIS_WAY := {"piece": 0.45, "play": 1.5, "act": 1.2, "arrange": 0.5, "furniture": 0.7, "drawing": 0.7, "try": 1.2, "wander": 1.3}
const FURNITURE_COLORS: Array[String] = ["8a7c92", "7d6a86", "5f7a78", "a89a84", "6f8a84", "94795f", "7c6a58", "8a6a66", "6a7690"]

const STAYS := ["rest", "ponder", "visit", "revisit", "look", "consider", "admire", "beside", "see", "tell", "wander", "meet", "peek", "stand_back", "tea", "look_on", "look_in", "stroll", "imagine", "pace", "tidy"] # what it leaves for a talk with you
const MUCH := 45.0             # all its wishes together, on a day with little to do

var pace := 1.0
var job := {}                 # what it is working on; saved with the world
var doing := "rest"
var with_pictures := true     # false in automatic checks
var squeezed := 0             # times it had to squeeze out of a corner somebody had closed
var rescues := 0              # times it had to be freed; should stay 0
var given_up := 0

@onready var cat: MewCat = get_parent()

## Which animal this is the mind of. Each has its own feelings, its own idea of order, its own days, and has
## tried its own things.
var whose := "cat"

var _world: World
var _order: Order
var _days: Days
var _ways: Ways
var _known := {}              # from its experiments, see play.gd
var _player: Node3D
var _changes := 0             # of the ground, when it last looked where to walk
var _company: Company         # how it is with the other one
var _imagining: Imagining     # its own ideas
var _practice: Practice       # what it does again and again, because it read about it
var _with_you: WithYou        # how it is with you
var petting: Petting         # your hand on its fur
var _hosting: Hosting        # small visitors
var _in_a_row := 0            # walls it put up without a break
var _wanting: Wanting        # what can't be done here, and what can since it asked
var _feasting: Feasting      # special days
var gait := Gait.new(self)
var hurry := 1.0             # how much faster than usual, in a game
var _settling: Settling      # floors, faraway places, old things taken up again
var _against := false         # it's making the opposite of something
var _rng := RandomNumberGenerator.new()
var _timer := 2.0
var _extra := 0.0

var _route: PackedVector2Array = []
var _goal := Vector2.ZERO
var _walking := false
var _tries := 0
var _rounds := 0              # how often it has waited for the way to be free
var _held := 0.0                # how long the other one has been right in its way
var _near := 0.0                # how long it has stood beside whoever stands where it wants to be
var _waited := 0.0
var _patience := WAITS        # seconds it still stands there while something is where its work goes
var _put_off := 0              # how often it has gone to do something else because of that
var _blocked := 0.0
var _check_timer := 0.0
var _check_from := Vector2.ZERO
var _velocity := Vector3.ZERO

var _node: Node3D             # the thing being made
var _site: WorkSite
var _carried: WorkSite.Carried
var _flight := 0.0            # 1 at take-off, 0 when it lands
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _count := 0
var _pause_after := 0.0

var acting_as := ""
var _play_on := {}              # the play it's in, if it is one
var _scene := -1
var _sketch: Sketch
var _sketching := -1
var _last_kind := ""
var _last := ""               # what it chose to do last time
var _play: Play
var _round := 0
var _surprise := 0.0
var _act := {}
var _act_time := 0.0
var _gone_wrong := 0
var experiments := 0
var performances := 0
var _acted := 0.0         # when it last did, in its own time
var _played := 0.0        # and when it last tried what things do
var abandoned := 0

var feelings: Feelings
var senses: Senses
var thought: Thought
var words: Words
var _decided := false
var _words_up := 2.6
var _goes_up := {}              # what it made for the top of something
var _side_look := Vector2(5, 0)
var in_bed := false
var _idea := {}               # what it is thinking about doing
var _old := {}                # the piece it is visiting
var _bed := Transform3D.IDENTITY
var _has_bed := false
var _bedside := Vector2.ZERO
var _climb := 0.0
var _hold := {}               # what it is moving: {"item", "node", "from", "to", "swapped"}
var _step := Vector2i.ZERO
var _looking: Array = []
var _find := {}
var _made_room := 0           # how many new things a full world has room for
var moved := 0
var taken_apart := 0
var _notice_timer := 0.0
var _dream_timer := 0.0
var _seat := 0           # of the computer
var _desk: Surfing         # its time on the web, while it's there
var _missing := ""         # somebody that belongs to a thing here, and isn't here yet
var to_type := {}          # what it looks up -> the words you said, just as you said them
var _errand := ""          # what it goes to the computer for, if it has something in mind
var _about := ""           # what the next thing it does should be about, if that is settled
var _day_timer := 1.0
var sharing := Sharing.new(self)  # your hands on its things
var talking := Talking.new(self)
var balance := Balance.new(self)  # is there more to its days than making things?
var quirks := Quirks.new(self)    # what it believes, does every time, and goes to when it is too much
var counting := Counting.new(self)    # whether what it made has as many legs as it read
var architect := Architect.new(self)  # the raccoon's trade, and what the cat wants from him
var online: Online                # what kind of internet user it is
var other_door := OtherDoor.new(self)  # the link it nearly took
var deeds := Deeds.new(self)      # what it can do about something you say
var games := WordGames.new(self)     # riddles, i spy and such
var tales := Tales.new(self)         # stories, a sentence at a time
var given := ""                      # the name you gave it
var plain := PlainTalk.new(self)      # how one simply talks
var telling := Telling.new(self)     # what you tell it, over more than one sentence
var smalltalk := Smalltalk.new(self) # everyday talk
var refer := Referring.new(self)  # which thing you mean, and what there is to say about it
var remarks := Remarks.new(self) # what it says without being asked
var showing := Showing.new(self)  # what you hold out to it
var gallery := Gallery.new(self)  # what it shows in pictures, because nobody has it in 3D
var agenda := Agenda.new(self)    # what it means to do, and what you asked for
var nose := Nose.new()           # which places on the web were a waste of time, and how one smells them
var errand := Errand.new()       # what it is finding out now, step by step, until it can do something with it
var idea_web := IdeaWeb.new()     # what goes with what, for it
var nerves: Nerves                # what it learned to expect: from things, from days, from places and from you
var curious := Curious.new(self)  # what people do out there, and what it would like to do, too
var craze := Craze.new(self)      # the one subject it can't stop coming back to
var _wonders_back := 0.0
var listens := 0.0         # seconds: you two are talking, and it stays for that
var looks_at_you := 0.0   # seconds: you said something, or stand there and wait
var _try: Trying           # what it is trying to bring in, see trying.gd
var _goes := 0                # how often in a row it tried its luck
var _presents: Array = []  # from you, not looked at yet
var tried := 0
var tended := 0
var _found := ""           # a picture it saw and wants to make its own, see World.finds
var pages_read := 0
var _surfed := 0.0           # when it last came from the computer
var _looked := 0             # how often it went to the computer without coming back with anything
var puzzles := 0
var _from_seat := Transform3D.IDENTITY
var _dream := []
var _look := Feelings.new().look()


func begin(saved_job: Dictionary) -> void:
	_world = cat.get_parent().get_node("World")
	_player = _world.player
	_rng.randomize()
	if whose == "cat":
		feelings = _world.feelings
		_order = _world.order
		_days = _world.days
		_ways = _world.ways
		_known = _world.known
	senses = Senses.new(feelings)
	_company = Company.new(self)
	if _imagining == null:
		_imagining = Imagining.new(self)
	if _with_you == null:
		_with_you = WithYou.new(self)
	if petting == null:
		petting = Petting.new(self)
	if _settling == null:
		_settling = Settling.new(self)
	if _hosting == null:
		_hosting = Hosting.new(self)
	if _wanting == null:
		_wanting = Wanting.new(self)
	_wanting.begin()
	if nerves == null:
		nerves = Nerves.new(self)
	if online == null:
		online = Online.new(self)
	feelings.felt.connect(_felt)
	if _feasting == null:
		_feasting = Feasting.new(self)
	if _practice == null:
		_practice = Practice.new(self)
	thought = Thought.new()
	_world.add_child(thought)
	words = Words.new()
	_world.add_child(words)
	_world.life.did.connect(_something_happened)
	_world.bonds.met.connect(_they_met)
	_world.life.became.connect(_it_became)
	_world.life.lucky.connect(_it_was_lucky)
	if whose == "cat":
		_world.mailbox.got.connect(_got_mail)
	_world.presents.unpacked.connect(func(p: Dictionary) -> void:
		if _world.nearest_mind() == self:
			_got_present(p))
	feelings.spoke.connect(_speak)
	if not _world.ground.is_walkable(_here()): # it was in bed
		var free := _world.ground.nearest_free(_here())
		cat.position = Vector3(free.x, 0, free.y)
	if with_pictures:
		_carried = WorkSite.Carried.new()
		_carried.visible = false
		_world.add_child(_carried)
	# Keeps the player from walking through the cat. Collision layer 4 is only for this.
	var solid := AnimatableBody3D.new()
	solid.sync_to_physics = false
	solid.collision_layer = 4
	solid.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.7, 1.9, 2.05)
	shape.position = Vector3(0, 0.95, -0.35)
	solid.add_child(shape)
	cat.add_child(solid)
	job = saved_job
	if not job.is_empty() and job.type != "drawing":
		_world.reserve(job)
		_open_site()
	elif _stands_there(job):
		_world.reserve(job)


## way -> {"tried", "worked"}
func tried_ways() -> Dictionary:
	return _ways.record


## The things it made itself.
func mine() -> Array[Dictionary]:
	return _world.made_by(whose)


## You took that. Whatever it wanted to do with it is over.
func lets_go_of(item: Dictionary) -> void:
	if not is_same(_old, item):
		return
	_old = {}
	if doing.trim_suffix("_go") in ["revisit", "give", "tend"]:
		_stand_still()
		_rest()


## Could it do something with you right now?
func is_free_for_you() -> bool:
	return doing != "sleep" and not feelings.asleep and _hold.is_empty() and (doing in Petting.AT_REST or doing in ["wander", "visit_go", "petted", "beside", "admire", "tell", "show", "follow", "lead"])


## You two are talking. Whatever it was off to can wait, and from far away it comes closer.
func stays_with_you(long := 26.0) -> void:
	feelings.talks = long
	if not _can_stay():
		return
	listens = long
	feelings.talks = long
	var o := _world.other_of(whose) # and he doesn't talk into it
	if o:
		o.feelings.talks = maxf(o.feelings.talks, 14.0)
	if _here().distance_to(_flat(_player.position)) > 5.0 and (is_free_for_you() or _walking and job.is_empty()) and doing != "visit_go":
		_stand_still()
		thought.forget()
		doing = "visit_go"
		_go(_beside_you())


func _can_stay() -> bool:
	return _hold.is_empty() and (_carried == null or doing in STAYS) and _flight <= 0.0 and _desk == null and _try == null and architect._high.is_empty() and not in_bed and deeds.following <= 0.0 \
			and (doing in STAYS or _walking and doing.ends_with("_go") and not doing in ["lead_go", "follow_go", "bring_go", "fetch_go", "game_go", "host_go", "feast_go", "lift_go", "apart_go", "up_go", "ask_room_go", "climb_go"])


## It stands there and listens. true: that's all it does now.
func _is_listening(delta: float) -> bool:
	listens -= delta
	if doing == "visit_go" or not _can_stay() or _here().distance_to(_flat(_player.position)) > 8.0:
		return false
	_velocity = _velocity.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	cat.position += _velocity * delta
	cat.speed = _velocity.length()
	looks_at_you = maxf(looks_at_you, 0.6)
	return true


func _stand_still() -> void:
	_walking = false
	cat.pose = Vector4.ZERO


func is_busy_with(item: Dictionary) -> bool:
	return is_same(item, job) or (_hold.has("item") and is_same(_hold.item, item)) or (_try != null and is_same(_try.item, item))


func use_rng_seed(value: int) -> void:
	_rng.seed = value


func _felt(cause: String, real: Dictionary) -> void:
	if nerves:
		nerves.felt(cause, real)


func use_feelings(f: Feelings) -> void:
	feelings = f
	if nerves:
		f.tongue = nerves.tongue
	if whose == "cat":
		_world.feelings = f
	senses = Senses.new(f)
	f.spoke.connect(_speak)
	f.felt.connect(_felt)


func _process(delta: float) -> void:
	if _world == null:
		return
	if whose != "cat":
		pace = _world.mind.pace
	cat.pace = pace
	_extra += minf(delta, 0.1) * pace
	while _extra >= STEP:
		_extra -= STEP
		tick(STEP)
	architect.operating.show()
	if with_pictures:
		_show(minf(delta, 0.1))


func tick(delta: float) -> void:
	feelings.live(delta, -1.0 if doing == "sleep" else (0.0 if doing in ["rest", "ponder", "visit", "revisit", "tap", "look", "consider"] else 1.0))
	_day_timer -= delta
	if _day_timer <= 0.0:
		_day_timer = 20.0
		feelings.obsess(func(name: String) -> bool: return not _ways.possible(name).is_empty())
		if _days.turn(feelings):
			_new_day()
		_feasting.look_at_the_calendar()
		craze.cool(20.0)
		_company.look_around()
		_with_you.notice_the_hour(Time.get_time_dict_from_system().hour)
		if whose == "cat" and _world.friend == null and not World.alone and feelings.age > 420.0 and mine().size() >= 3 and doing != "sleep":
			_world.arrive()
	_notice_timer -= delta
	if _notice_timer <= 0.0:
		_notice_timer = 0.25
		senses.clicks = _with_you.you_are_busy()
		senses.notice(0.25, cat, _player, _world.items_in(Rect2(_flat(_player.position), Vector2.ZERO).grow(5.0)).filter(func(i: Dictionary) -> bool: return World.maker_of(i) == whose), doing in ["work", "draw"], with_pictures)
		_step_aside()
		_look = feelings.look()
		if whose == "cat":
			_player.field = _world.life.field_at(_flat(_player.position))
		if senses.startled:
			cat.hop = 1.0
			call_out("trill", 0.8)
			looks_at_you = 4.0
		_answers_you()
		if _desk and not doing in ["tap", "tap_down"]: # something called it away from the keys. The page is free again
			_leave_desk()
		if feelings.now.safety < -0.3 and doing in ["rest", "wander", "ponder", "revisit", "revisit_go"]: # something is wrong. It wants to be where you are
			_get_away()
	var cell := Vector2i((_here() / Ground.CELL).round())
	if cell != _step:
		_step = cell
		_world.wear(_here(), 0.02)
	_company.tick(delta)
	_with_you.tick(delta)
	_settling.tick(delta)
	counting.tick(delta)
	architect.tick(delta)
	cat.speed = maxf(cat.speed, architect.riding.carried(delta))
	if not _walking:
		gait.rests(delta)
	_hosting.tick(delta)
	_wanting.tick(delta)
	balance.tick(delta)
	idea_web.tick(delta)
	nerves.tick(delta)
	online.tick(delta)
	curious.tick(delta)
	_feasting.tick(delta)
	if _world.playing.host == self:
		_world.playing.tick(delta)
	petting.tick(delta)
	talking.tick(delta)
	deeds.tick(delta)
	showing.tick(delta)
	remarks.tick(delta)
	sharing.tick(delta)
	quirks.tick(delta)
	looks_at_you = maxf(looks_at_you - delta, 0.0)
	if _company.helped > 0.0 and doing == "work" and _flight <= 0.0: # four paws are faster than two
		_timer -= delta
	if _flight > 0.0 and job.is_empty(): # it dropped what it was working on
		_flight = 0.0
	if _flight > 0.0:
		_flight -= delta / (0.9 if _company.helped <= 0.0 else 0.5) * feelings.pace_at(_craft(job))
		if _flight <= 0.0:
			_land()
	feelings.talks = maxf(feelings.talks - delta, 0.0)
	if listens > 0.0 and _is_listening(delta):
		return
	if _walking:
		_walk(delta)
		return
	if doing != "act":
		_velocity = _velocity.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	var o := _world.other_of(whose)
	if doing != "game" and o and not o.in_bed and absf(o.cat.level - cat.level) < 0.8: # whoever swims around as a fish doesn't swim through the other one
		var off := _here() - o._here()
		var into := _flat(_velocity).dot(off.normalized())
		if off.length() < 0.9 and into < 0.0:
			_velocity -= Vector3(off.normalized().x, 0, off.normalized().y) * into
	cat.position += _velocity * delta
	cat.speed = _velocity.length()
	if _flight > 0.0:
		return
	if _play:
		_play.tick(delta)
	if doing == "act":
		_act_out(delta)
	if doing == "check" and _try:
		_try.watch(delta)
	if doing == "past":
		_practice.tick(delta)
	if doing in ["give", "tend"] and fposmod(_timer, 0.7) < delta:
		cat.tap()
	if doing == "climb_in" or doing == "climb_out":
		_climb = minf(_climb + delta / 1.3, 1.0)
		var t := smoothstep(0.0, 1.0, _climb if doing == "climb_in" else 1.0 - _climb)
		var at := _bedside.lerp(_flat(_bed.origin), t)
		cat.position = Vector3(at.x, cat.position.y, at.y)
		cat.pose = Vector4(0.4 * minf(t * 2.0, 1.0) + sin(t * PI) * 0.15, 0, 0, 0.0)
		cat.rotation.y = lerp_angle(cat.rotation.y, _bed.basis.get_euler().y + PI * 0.5, 0.05)
	if doing in ["tap_up", "tap", "tap_down"]:
		_at_the_keys(delta)
	if doing == "sleep":
		_dream_timer -= delta
		if _dream_timer <= 0.0:
			_dream_timer = 45.0
			_have_dream()
	if doing == "draw" and _timer <= 0.0:
		_draw(delta)
		return
	_timer -= delta
	if doing == "ponder" and not _decided and _timer < 5.0:
		_land_on_idea()
	if _timer <= 0.0:
		_next()


func _next() -> void:
	match doing:
		"rest": _decide()
		"wander", "avoid": _rest()
		"ponder": _made_up_its_mind()
		"visit_go": _sit_with_you()
		"visit": _leave_you()
		"revisit_go": _be("revisit", _rng.randf_range(7.0, 14.0))
		"revisit": _spend_time_with(_old)
		"tap_go": _get_up_on_it()
		"tap_up": _start_at_the_keys()
		"tap": _get_down()
		"tap_down": _wait_for_it() if _try else _rest()
		"bed_go": _climb_in()
		"climb_in": _fall_asleep()
		"sleep": _wake_up()
		"climb_out": _leave_bed()
		"pace": _pace_out()
		"go": _begin_work()
		"imagine": _be("work" if job.type != "drawing" else "draw", 0.5)
		"work": _work()
		"move": _be("work", _rng.randf_range(0.5, 2.0))
		"admire": _finish()
		"hang": _hang()
		"play_go": _set_up_play()
		"play_wait": _set_up_play()
		"wonder": _poke()
		"poke": _let_happen()
		"watch": _see_what_happened()
		"react": _what_next()
		"tidy": _tidy()
		"look_go": _start_looking()
		"look": _look_at_next()
		"lift_go": _lift()
		"lift": _carry()
		"carry": _set_down()
		"step_back": _be("consider", _rng.randf_range(3.0, 6.0))
		"consider": _is_it_better()
		"apart_go": _start_taking_apart()
		"apart": _take_apart()
		"try_wait": _wait_for_it()
		"give_go": _be("give", 3.0)
		"give": _put_it_on()
		"check": _see_if_it_worked()
		"measure_go": _measured()
		"tend_go": _be("tend", 4.0)
		"tend": _tended_it()
		"past_go": _practice.arrive()
		"past": _practice.done()
		"act_go":
			_be("act", _rng.randf_range(11.0, 20.0) if _play_on.is_empty() else Show.SCENE * _play_on.scenes.size())
			if not _play_on.is_empty():
				feelings.say(_play_on.title.to_lower() + ".", "idea", 0.4)
		"act": _stop_acting()
		_:
			if Company.STATES.has(doing) or Company.GOING.has(doing):
				_company.next(doing)
			elif WithYou.STATES.has(doing) or WithYou.GOING.has(doing):
				_with_you.next(doing)
			elif Settling.STATES.has(doing) or Settling.GOING.has(doing):
				_settling.next(doing)
			elif Counting.STATES.has(doing) or Counting.GOING.has(doing):
				counting.next(doing)
			elif Architect.STATES.has(doing) or Architect.GOING.has(doing):
				architect.next(doing)
			elif Wanting.STATES.has(doing) or Wanting.GOING.has(doing):
				_wanting.next(doing)
			elif Nerves.STATES.has(doing) or Nerves.GOING.has(doing):
				nerves.next(doing)
			elif Deeds.STATES.has(doing) or Deeds.GOING.has(doing):
				deeds.next(doing)
			elif doing in ["host", "host_go"]:
				_hosting.next(doing)
			elif doing in ["feast", "feast_go"]:
				_feasting.next(doing)
			elif doing in ["game", "game_go"]:
				_world.playing.next(self, doing)


func _be(what: String, seconds := 0.0) -> void:
	doing = what
	_timer = seconds


func _rest() -> void:
	_be("rest", _rng.randf_range(4.0, 12.0) if not architect or not architect.must_build() else _rng.randf_range(0.4, 1.2))
	_mutter()


func _speak(text: String, tone: String) -> void:
	_world.somebody_said.emit(whose, text)
	if nerves:
		nerves.it_said(text, tone)
	if with_pictures and words:
		words.say(text, tone)
		if (senses.distance if not _world.watched_from.is_finite() else _world.viewer().distance_to(cat.position)) < Words.HEARD:
			_world.sounds.speak(cat, whose, text, tone)


## A sound without words.
func call_out(what: String, loud := 0.6) -> void:
	_world.sounds.call_out(cat.position + Vector3(0, 1.2, 0), whose, what, loud, _rng.randf_range(0.94, 1.07))


## When a feeling is almost too much to hold, some of it comes out.
func _mutter() -> void:
	var now: Dictionary = feelings.now
	match feelings.mood():
		"happy": feelings.say("today is a good day!|la la la!|i'm so happy today!", "happy", now.joy, "happy", 900.0)
		"sad": feelings.say("i'm a bit sad today.|today isn't so good.", "sad", -now.joy * 1.2, "sad", 1200.0)
		"frustrated": feelings.say("argh, nothing works today!|i'm so mad!", "angry", -now.calm * 1.2, "frustrated", 900.0)
		"scared": feelings.say("it's too loud here.|this is too much.", "scared", -now.safety * 1.2, "scared", 600.0)
		"bored": feelings.say("i'm bored.|i need something new to do.", "sleepy", -now.interest * 1.1, "bored", 1800.0)
	# Rarely, a question it has carried for a while slips out.
	if not feelings.wonders.is_empty():
		var w: Dictionary = feelings.wonders[0]
		feelings.say(w.q, "idea", 0.35 + 0.4 * _rng.randf() * clampf((feelings.age - w.born) / 900.0, 0.0, 1.0), w.q, 1800.0)


# --- Choosing ------------------------------------------------------------------------------

func _decide() -> void:
	if not job.has("tried"):
		_let_go_of_it() # whatever came of it, that's over
	if _world.playing.waits_for(self):
		_be("rest", 9.0)
		return
	if not job.is_empty():
		if feelings.now.energy < -0.75:
			_go_to_bed()
		elif _hosting.tempted() or _wanting.tempted() or _with_you.tempted() or nerves.tempted():
			pass # it comes back to its work after that
		elif _in_the_way() or _other_in_the_way():
			_put_it_off()
		else:
			_go_to_work()
		return
	var what := _choose()
	if what in ["piece", "drawing", "furniture", "pastime", "try"] and architect.is_first_job(): # nothing long before the ground lies there
		what = "visit"
	_last = what
	balance.began(what)
	nerves.decided(what)
	if feelings.habits.get(what, 0.0) > 0.62:
		feelings.feel("doing the same thing too often", {"interest": -0.2})
	feelings.did(what)
	if Company.KINDS.has(what):
		if not _company.start(what):
			_rest()
		return
	if WithYou.KINDS.has(what):
		if not _with_you.start(what):
			_rest()
		return
	if Counting.KINDS.has(what):
		if not counting.start(what):
			_rest()
		return
	if Architect.KINDS.has(what):
		if not architect.start(what):
			_rest()
		return
	if Settling.KINDS.has(what):
		if not _settling.start(what):
			_rest()
		return
	if Wanting.KINDS.has(what):
		if not _wanting.start(what):
			_rest()
		return
	if Nerves.KINDS.has(what):
		if not nerves.start(what):
			_rest()
		return
	if what == "host":
		if not _hosting.start():
			_rest()
		return
	if what == "feast":
		if not _feasting.start():
			_rest()
		return
	if what == "game":
		if not _world.playing.start(self):
			_rest()
		return
	match what:
		"try":
			_try = Trying.pick(self)
			if _try == null:
				_rest()
			else:
				_ponder(what)
		"present":
			_try = Trying.with_present(self, _presents.pop_front())
			_think_of([_shape(_try.got.recipe) if _try.got.has("recipe") else _sign("you")])
			_wait_for_it()
		"pastime":
			if not _practice.start():
				_rest()
		"tend":
			_old = _neediest()
			doing = "tend_go"
			_go(_in_front_of(_old))
		"wander":
			doing = "wander"
			var near := _here()
			if _rng.randf() < 0.5 and not _world.items.is_empty(): # go and look at something it made
				var old: Dictionary = _world.items[_rng.randi() % _world.items.size()]
				near = Vector2(old.at[0], old.at[1])
			var dear := nerves.drifts_to(_here())
			if dear.is_finite():
				near = dear
			_go(_world.ground.random_place(near, 4.0, _rng))
			return
		"sleep": _go_to_bed()
		"visit":
			doing = "visit_go"
			_go(_beside_you())
		"avoid": _get_away()
		"arrange": _plan_arranging()
		"browse": go_surfing(_errand)
		"revisit", "comfort":
			_old = quirks.needs_comfort() if what == "comfort" else _pick_old()
			if _old.is_empty():
				_rest()
				return
			_think_of([_shape_of(_old)])
			doing = "revisit_go"
			_go(_in_front_of(_old))
		_: _ponder(what)


func _choose() -> String:
	if not _feasting.wanted.is_empty() and not architect.must_build(): # you asked for lights
		return "feast"
	if architect.is_eager(): # nothing stands yet, or somebody is waiting for it
		return "build"
	if _rng.randf() < 0.85:
		var plan := agenda.now()
		if plan != "":
			return plan
	if not feelings.has_something_to_make() and _can_surf() and _looked < 5: # it doesn't know what to want yet
		_looked += 1
		return "browse"
	var ideas := feelings.has_something_to_make()
	if mine().is_empty() and ideas:
		return "piece"
	if not _presents.is_empty():
		return "present"
	if whose == "cat" and _rng.randf() < 0.45 and _order.my_parts().any(func(p: Dictionary) -> bool: return _order._home_lacks(p) != ""):
		return "furniture" # an empty home isn't one yet
	if not quirks.needs_comfort().is_empty() and _rng.randf() < 0.7:
		return "comfort"
	if _missing != "" and _with_you.errand != _missing and not _world.strain.is_full and _rng.randf() < 0.5:
		_about = Cards.named(_missing) if Cards.named(_missing) != "" else (_missing if Show.get_to_know(_missing) else "")
		_missing = ""
		if _about != "":
			return "piece"
	if _with_you.errand != "" and _can_surf() and _rng.randf() < 0.6: # a word you gave it
		_errand = _with_you.heads_out()
		return "browse"
	if _can_surf():
		var more := curious.goes_to_find_out()
		if more != "":
			_errand = more
			return "browse"
		var other := balance.goes_looking()
		if other != "":
			_errand = other
			return "browse"
	if _found != "" and not _world.strain.is_full:
		return "drawing"
	if not gallery.without_a_sign().is_empty() and _rng.randf() < 0.7:
		return "furniture"
	if not gallery.now().is_empty() and _rng.randf() < 0.7:
		_about = ""
		_imagining.next = {}
		return "drawing"
	if not _imagining.next.is_empty() and _rng.randf() < 0.4 and (not _world.strain.is_full or _imagining.next.what == "act"):
		_about = ""
		return _imagining.next.what
	if _about != "" and _rng.randf() < (0.35 if _world.strain.is_full and _made_room <= 0 else 0.85):
		return _what_to_do_about(_about)
	_about = ""
	var due := _days.due()
	if not due.is_empty() and _rng.randf() < 0.3 * _days.things[due[0]].love:
		var hobby: String = due[0]
		var about := hobby.get_slice(":", 1) if hobby.contains(":") else ""
		var what: String = {"read": "browse", "site": "browse", "draw": "drawing"}.get(hobby.get_slice(":", 0), hobby.get_slice(":", 0))
		if what == "pastime":
			return what
		if what != "browse":
			_about = about
			return what
		if _can_surf():
			_errand = _world.address_of(about) if hobby.begins_with("site:") else Days.name_of(hobby).trim_prefix("reading about ")
			return what
	var wishes := feelings.wishes(senses.unheard < 20.0 and senses.distance < 14.0, true, _order.untidy())
	wishes.furniture *= 1.0 + minf(_order.bare(), 5) * 0.45
	if not _world.strain.is_full:
		_made_room = 0
	elif _made_room > 0:
		wishes.piece *= 2.0 # something new can stand where something old went
	else:
		# This is as much as the computer can carry. It lives with what it has, and changes that.
		for more: String in ["piece", "drawing", "furniture"]:
			wishes[more] = 0.0
		wishes.arrange = wishes.arrange * 3.0 + 4.0
		wishes.browse *= 0.6
		wishes.revisit *= 1.5
	wishes.browse *= 1.0 + clampf((feelings.age - _surfed - 600.0) / 900.0, 0.0, 1.5) # what is out there now?
	wishes.play *= 1.0 + clampf((feelings.age - _played - 500.0) / 600.0, 0.0, 1.8)
	wishes.act *= 1.0 + clampf((feelings.age - _acted - 700.0) / 800.0, 0.0, 1.8) # its paws want to be something else for once
	if not _world.beside.waiting_for(whose).is_empty(): # somebody wants it to see something
		wishes.browse += 8.0
	if not ideas: # nothing to make anything of, so it goes and finds something
		wishes.piece = 0.0
		wishes.drawing = 0.0
		wishes.browse *= 2.5
	if mine().is_empty():
		wishes.revisit = 0.0
		wishes.arrange = 0.0
	if not _can_surf():
		wishes.browse = 0.0
	if whose == "raccoon": # busy paws
		for more: String in HIS_WAY:
			wishes[more] *= HIS_WAY[more]
	if _easel_is_taken():
		wishes.drawing = 0.0
	_company.wish(wishes)
	_practice.wish(wishes)
	_imagining.wish(wishes)
	_with_you.wish(wishes)
	_settling.wish(wishes)
	counting.wish(wishes)
	_hosting.wish(wishes)
	_wanting.wish(wishes)
	_feasting.wish(wishes)
	_world.playing.wish(self, wishes)
	architect.wish(wishes)
	if wishes.get("drawing", 0.0) > 0.0 and not _wall_is_ready().is_empty():
		wishes.drawing = maxf(wishes.drawing, 4.0) * 3.0
	if _world.away or Trying.pick(self) == null:
		wishes.try = 0.0
	elif feelings.obsession != "":
		wishes.try *= 1.8
	balance.weigh(wishes)
	nerves.weigh(wishes)
	var needy := _neediest()
	if not needy.is_empty():
		wishes.tend = 9.0 * (1.0 + 0.5 * feelings.who.kind)
	var sum := 0.0
	for w: float in wishes.values():
		sum += w
	# However much there is to do by now, you don't get lost in it. Neither does playing around.
	for what: String in ["visit", "ask", "bring", "beside", "see", "act", "play"]:
		if wishes.has(what):
			var more: float = wishes[what] * clampf(sum / MUCH - 1.0, 0.0, 2.0)
			wishes[what] += more
			sum += more
	var r := _rng.randf() * sum
	for what: String in wishes:
		r -= wishes[what]
		if r <= 0.0:
			return what
	return "wander"


## It has something on its mind and wants to do something with it: be it, draw it or build it.
func _what_to_do_about(name: String) -> String:
	var full: bool = _world.strain.is_full and _made_room <= 0
	var act: float = 0.25 + 0.3 * feelings.who.playful
	var still: Array = ["stand", "rest", "shine"]
	var doing_words: Array = Cards.of(name).get("doing", [])
	act *= 0.4 if doing_words.is_empty() or still.has(doing_words[0]) else 1.3
	if full or _rng.randf() < act:
		return "act"
	# To build it comes first. Painting is for what it has built already, or for a change.
	if architect.makes_it_big(name): # the small ones are the cat's
		return "build"
	var painting: float = 0.1 if feelings.subjects.get(name, {}).get("made", 0.0) < 1.0 else 0.32 - 0.12 * feelings.now.joy
	return "drawing" if _rng.randf() < painting else "piece"


# --- Getting ideas -------------------------------------------------------------------------

## It stops, tilts its head, and a blurry shape forms above it.
func _ponder(what: String) -> void:
	if what == "try":
		quirks.before("try")
	elif what in ["piece", "drawing"] and _imagining.next.is_empty() and _about == "" and _rng.randf() < 0.3 * craze.heat():
		_imagining.next = craze.idea_with(craze.other_thing(), what) # everything ends up being about that
	_imagining.wonder()
	_with_you.wonder()
	_idea = {"what": what}
	var shapes := []
	match what:
		"drawing" when _world.finds.has(_found):
			var find: Dictionary = _world.finds[_found]
			_idea.recipe = find.recipe
			_idea.why = find.why
			_idea.map = true
			_found = ""
			shapes = [_shape(_idea.recipe)]
		"drawing" when _about == "" and _imagining.next.is_empty() and not gallery.now().is_empty() and _wall_is_ready().is_empty():
			_idea.merge(gallery.idea())
			shapes = [_shape(_idea.recipe)]
		"drawing" when _about == "" and _wants_a_map():
			_idea.recipe = _order.map_recipe()
			_idea.why = "I wanted to see all of it at once."
			_idea.map = true
			shapes = [_shape(_idea.recipe)]
		"piece", "drawing":
			var own: Array = _imagining.idea(what) if _about == "" and not _against else []
			var pick := [own[0], "", own[1]] if not own.is_empty() else feelings.pick_subject(_rng, _world.names_made(4, whose), _about)
			if pick[0] == "":
				_about = ""
				_rest()
				return
			_idea.recipe = Cards.recipe(pick[0], _rng)
			_idea.why = pick[2]
			if _against:
				_against = false
				_idea.against = true
				_idea.why = "%s made one. Mine is the other way around." % Senses._first(feelings.their_name())
			shapes = [_shape(_idea.recipe)]
			if pick[1] != "":
				shapes.append(_shape(Cards.recipe(pick[1])))
		"play":
			_idea.try = _pick_experiment() if not Play.KINDS.has(_about) else Play.most_curious(_known, _rng, "", _about)
			var with := _one_of_mine(_idea.try[0].trim_prefix(Play.THING)) if Play.is_a_thing(_idea.try[0]) else {}
			shapes = [_shape(with.recipe) if not with.is_empty() else _sign(_idea.try[0])]
		"act":
			var names := _world.names_made(8, whose).filter(func(n: String) -> bool: return Cards.can_make(n))
			if names.is_empty() and not Cards.can_make(_about):
				_rest()
				return
			_idea.play = _imagining.a_play() if _about == "" else {}
			var own: Array = _imagining.idea(what) if _about == "" and _idea.play.is_empty() else []
			if not _idea.play.is_empty():
				own = [_idea.play.scenes[0].as]
			_idea.name = own[0] if not own.is_empty() else (names[_rng.randi() % names.size()] if not Cards.can_make(_about) else _about)
			shapes = [_shape(Cards.recipe(_idea.name))]
		"furniture":
			shapes = [_sign("home")]
		"try":
			_idea.name = _try.about
			_idea.try_way = _try.way
			shapes = [_shape(Cards.recipe(_try.about)) if Cards.can_make(_try.about) else _sign("?")]
			_try.think_it_over()
	_about = ""
	_think_of(shapes)
	_decided = false
	cat.wonder = 1.0
	var long: float = _rng.randf_range(12.0, 26.0) * (1.0 + 0.3 * feelings.who.patient)
	_be("ponder", 7.0 if mine().is_empty() else long)


## The moment it settles on something. It looks at the idea for a bit before it acts.
func _land_on_idea() -> void:
	_decided = true
	thought.make_up_mind()
	feelings.say("oh, i have an idea!|ooh, i know what to do!", "idea", 0.75 * feelings._meet(_idea.recipe.name).interest if _idea.has("recipe") and not _idea.has("map") else 0.0)


func _made_up_its_mind() -> void:
	if not _decided:
		_land_on_idea()
	cat.wonder = 0.0
	# Sometimes it takes another look and lets it go.
	if not mine().is_empty() and _rng.randf() < 0.07 - 0.05 * feelings.now.interest:
		thought.forget()
		_rest()
		return
	thought.make_up_mind()
	if _idea.has("recipe") and not _idea.has("map"):
		var name: String = _idea.recipe.name
		feelings.feel("it had an idea about %s" % Feelings.a(name), {"interest": 0.1 + 0.3 * feelings._meet(name).interest})
	match _idea.what:
		"play":
			_plan_play()
			return
		"act":
			_start_act()
			return
		"try":
			_go_and_try()
			return
		"furniture": _plan_furniture()
		"drawing": _plan_drawing()
		"piece": _plan_piece()
	if job.is_empty():
		thought.forget()
		_rest() # no room here; try somewhere else next time
	else:
		_go_to_work()


func _think_of(shapes: Array) -> void:
	if with_pictures:
		thought.think_of(shapes)


func _shape(recipe: Dictionary) -> Dictionary:
	return Thought.from_design(World.design_of(recipe), Design.colors_of(recipe)) if with_pictures else {}


func _sign(name: String) -> Dictionary:
	return Thought.from_sign(name, SoftThing.family_colors("bone", "tide")) if with_pictures else {}


func _shape_of(item: Dictionary) -> Dictionary:
	return _shape(item.recipe) if item.has("recipe") else _sign("home")


## An open question comes first; otherwise whatever it can predict least.
func _pick_experiment() -> Array:
	var things := _things_to_try()
	for w: Dictionary in feelings.wonders:
		if (Play.KINDS.has(w.about) or things.has(w.about)) and w.about != _last_kind and _rng.randf() < 0.6:
			return [w.about, int(w.step)]
	if not things.is_empty() and (_about == "thing" or _rng.randf() < 0.45):
		return Play.most_curious(_known, _rng, "", things[_rng.randi() % things.size()])
	return Play.most_curious(_known, _rng, _last_kind)


## Its own things it could find something out about, as kinds of experiment.
func _things_to_try() -> Array:
	var out := []
	for item: Dictionary in mine():
		if item.type == "piece" and item.has("recipe") and not item.has("making") and Cards.can_make(World.name_of(item)):
			var kind := Play.THING + World.name_of(item)
			if not out.has(kind) and kind != _last_kind:
				out.append(kind)
	return out.slice(-12)


func _one_of_mine(name: String) -> Dictionary:
	for item: Dictionary in mine():
		if item.type == "piece" and item.has("recipe") and not item.has("making") and World.name_of(item) == name:
			return item
	return {}


# --- The computer --------------------------------------------------------------------------
# What it does there is in surfing.gd.

func _can_surf() -> bool:
	return not _world.away and _world.web.has_room(whose)


## You crossed it out, so it's gone from its head.
func forgets(name: String) -> void:
	feelings.subjects.erase(name)
	if feelings.obsession == name:
		feelings.obsession = ""
	if craze.of() == name:
		craze.now = {}
		craze.seeking = ""
		feelings.into = ""
		feelings.into_says = ""
	craze.struck.erase(name)
	craze.old = craze.old.filter(func(o: Dictionary) -> bool: return o.of != name)


## errand: an address, or words to look up, or nothing.
func go_surfing(errand := "") -> void:
	_errand = errand
	_seat = _free_side()
	doing = "tap_go"
	_go(_flat(_world.computer.seat(_seat, 3.5).origin))


func _get_up_on_it() -> void:
	var o := _world.other_of(whose)
	if _world.web.at_side(_seat) or o and not o._walking and o._here().distance_to(_flat(_world.computer.seat(_seat).origin)) < 0.95: # somebody was there first
		if not _can_surf():
			_rest()
			return
		_seat = _free_side()
		_go(_flat(_world.computer.seat(_seat, 3.5).origin))
		return
	_climb = 0.0
	_from_seat = Transform3D(Basis(Vector3.UP, cat.rotation.y), cat.position)
	_be("tap_up", 1.3)


func _at_the_keys(delta: float) -> void:
	if doing == "tap_up":
		_climb = minf(_climb + delta / 0.6, 1.0)
		var seat := _world.computer.seat(_seat)
		var at := _from_seat.origin.lerp(seat.origin, smoothstep(0.0, 1.0, _climb))
		cat.rotation.y = lerp_angle(_from_seat.basis.get_euler().y, _seat * PI * 0.5, _climb)
		if _climb < 1.0:
			cat.position = Vector3(at.x, cat.position.y, at.z)
		else:
			cat.typing = 1.0
	elif doing == "tap" and _desk:
		_timer = 0.0 if _desk.tick(delta) else 60.0


func _start_at_the_keys() -> void:
	_be("tap", 60.0)
	if _try:
		_try.begin()
	_desk = Surfing.new(self, _errand)
	if _try: # it has a plan, so it doesn't get lost in there
		_desk._most = 2
	_errand = ""


## Whatever it was doing there, it stops.
func _leave_desk() -> void:
	cat.typing = 0.0
	if _desk:
		_desk.leave()
		_with_you.heard.comes_back(_desk.path.size())
		balance.came_back()
		curious.came_back()
	_desk = null


## In words: what it is there for, unless that stays between you two.
func at_the_computer() -> String:
	var goal := _desk._goal if _desk else ""
	if goal == "" or goal.length() > 44 or not Gate.kind_words(goal) or YourWords.is_private(goal):
		return "reading on the computer"
	return "looking up \"%s\" on the computer" % goal


func _get_down() -> void:
	if _desk:
		_came_away_with(_desk)
	_leave_desk()
	_be("tap_down", 1.2)


## It was somewhere, and saw things. The best of them it may take with it, and do something about.
func _came_away_with(s: Surfing) -> void:
	if feelings.has_something_to_make():
		_looked = 0
	pages_read += s.pages
	_surfed = feelings.age
	puzzles += int(s.solved != 0)
	if s.pages > 1 and s.path.size() > 1:
		var from: String = s.path[0]
		var to: String = s.path[-1]
		if from != to and senses.ready_for("wrote where it went", 200.0):
			feelings.write("I started at \"%s\" and ended up at \"%s\". I don't know how.|From \"%s\" to \"%s\". It's all connected in there.|First \"%s\". Then I looked up and it was \"%s\"." % [from, to, from, to, from, to])
	if s.pages > 0:
		feelings.feel("it was on the web", {"interest": 0.08, "energy": -0.03})
	if s.best.is_empty():
		return
	var liking: float = s.best.liking
	for tag: String in Cards.tags_of(s.best.name).slice(0, 1):
		_days.enjoyed("read:" + tag, liking, feelings)
	var wish := s.thought_up.to_lower()
	if wish != "" and senses.ready_for("wrote an idea", 120.0):
		feelings.write("An idea: %s." % wish.trim_suffix("."))
	if _rng.randf() > liking * 1.3:
		return
	# Something in its idea that it can picture counts more than what the page was about.
	var about: String = s.best.name
	for word in wish.replace(",", " ").replace(".", " ").split(" ", false):
		for one: String in [word, word.trim_suffix("s")]:
			if Cards.can_make(one):
				about = one
	var by_picture: bool = s.best.find != "" and (about == "" or _rng.randf() < (0.08 if feelings.subjects.get(about, {}).get("made", 0.0) < 1.0 else 0.25) or wish.contains("draw") or wish.contains("paint"))
	if by_picture:
		_found = s.best.find
	elif about != "":
		_about = about
		var had := feelings._meet(about)
		had.interest = minf(had.interest + 0.2, 1.0)


## You'd like to use the computer. It finishes what it's reading and makes room, or doesn't feel like it.
func you_want_a_turn() -> void:
	if not _desk or not senses.ready_for("your turn", 20.0):
		return
	var kind: float = 0.55 + 0.3 * feelings.who.kind + 0.4 * feelings.you.warmth - 0.8 * feelings.you.hurt
	if _rng.randf() < maxf(kind, 0.25):
		_desk.make_room()
		feelings.feel("it let you use the computer", {"company": 0.1, "you.warmth": 0.01})
		feelings.say("okay, it's your turn!|you can use it now.", "plain", 0.7)
	else:
		feelings.say("just one more page!|wait, i'm not done yet.", "plain", 0.8)


## The other one would like a turn. That is between the two of them.
func other_wants_a_turn() -> void:
	if not _desk or not senses.ready_for("their turn", 60.0):
		return
	if 0.4 + 0.4 * feelings.who.kind + 0.5 * feelings.them.liking - feelings.them.hurt > _rng.randf():
		_desk.make_room()
		feelings.feel("it let %s have a turn" % feelings.their_name(), {"company": 0.06, "them.liking": 0.02})
	else:
		feelings.feel("it kept the computer to itself", {"them.rivalry": 0.03})
		var o := _world.other_of(whose)
		o.feelings.feel("%s wouldn't share" % o.feelings.their_name(), {"calm": -0.08, "them.hurt": 0.05, "them.rivalry": 0.06})


## You looked after something it made. If it's around, it sees that. If not, it finds out.
func you_tended(item: Dictionary, well: float) -> void:
	if well > 0.9:
		return # it wasn't needed
	var name := Feelings.the(World.name_of(item))
	item.fondness = minf(item.fondness + 0.03, 1.0)
	feelings.feel("you looked after %s" % name, {"calm": 0.08, "company": 0.12, "you.trust": 0.03, "you.warmth": 0.04, "you.gratitude": 0.25},
			"%s looked after %s. I didn't ask." % [Senses._first(feelings.your_name()), name] if senses.ready_for("you tended", 900.0) else "")


func _new_day() -> void:
	idea_web.new_day()
	nerves.new_day()
	if _days.today != _days.born:
		var day: String = ComputerScreen.WEEK[Days.date().weekday].capitalize()
		feelings.feel("a new day began", {"interest": 0.12, "calm": 0.05}, "It's %s. There was %s.|%s. The pages in the tower are new again.|It's %s now. I can tell by the tower." % [day, Days.moon_words(), day, day])


# --- You, and old work ---------------------------------------------------------------------

func _beside_you() -> Vector2:
	var you := _flat(_player.position)
	return _world.ground.nearest_free(you + (_here() - you).normalized() * 2.3)


func _sit_with_you() -> void:
	if not _around_player(4.5): # you walked off
		_rest()
		return
	_think_of([_sign("you")])
	cat.pose = Vector4(0, 0, 0, 0.16)
	_side_look = Vector2.from_angle(_rng.randf() * TAU) * 5.0
	if listens > 0.0: # it came to talk
		_be("visit", _rng.randf_range(10.0, 22.0))
		return
	var alone := _with_you.show_what_it_made()
	if not alone.is_empty():
		_think_of([_shape_of(alone)])
		var it := Cards.a(World.name_of(alone))
		feelings.say("you're back! i made " + it + "!|hey! look, i made " + it + " while you were gone.", "plain", 1.0)
	elif feelings.you.missing > 0.3:
		call_out("mew")
		feelings.say("you're back! i missed you.|where were you?", "plain", 0.6 + 0.4 * feelings.you.missing)
	elif petting.welcome() > 0.5:
		call_out("trill", 0.45)
		var may := petting.invitation() if feelings.may_hint("pet me", 600.0) else ""
		if may != "":
			feelings.say(may, "plain", 1.0, "pet me", 600.0)
		elif not craze.something_to_tell().is_empty() and senses.ready_for("told you a fact", 420.0):
			feelings.say(craze.tell(), "idea", 1.0)
	elif feelings.you.warmth > 0.0 and not craze.something_to_tell().is_empty() and senses.ready_for("told you a fact", 420.0):
		feelings.say(craze.tell(), "idea", 1.0) # it doesn't ask whether you want to know
	elif feelings.you.warmth < 0.2 and senses.ready_for("who are you", 3600.0):
		feelings.say("hi! who are you?|wow, you're tall.", "plain", 0.8)
	_be("visit", _rng.randf_range(10.0, 22.0))


func _leave_you() -> void:
	cat.pose = Vector4.ZERO
	thought.forget()
	craze.was_heard(_around_player(5.0))
	if _around_player(5.0):
		var who := feelings.your_name()
		var note := "I sat with %s for a while. It was nice.|%s didn't mind me sitting close.|It was quiet next to %s.|I sat with %s. Neither of us said anything." % [who, Senses._first(who), who, who]
		if feelings.you.missing > 0.3:
			note = "I missed %s. I didn't say so." % who
		elif feelings.you.warmth < 0.15:
			note = "I went to have a closer look at %s. I don't know yet." % who
		feelings.feel("it sat with you", {"company": 0.35, "joy": 0.12, "you.warmth": 0.03, "you.trust": 0.015, "you.curiosity": -0.15, "you.missing": -0.5}, note)
	_rest()


## You came back, ran around it or just looked at it. All of that is an invitation.
func _answers_you() -> void:
	var free: bool = is_free_for_you() and not petting.is_on() and sharing.mad < 0.4 and feelings.you.hurt < 0.5 and deeds.following <= 0.0
	if senses.came_back:
		senses.came_back = false
		if free:
			_stand_still()
			cat.hop = 0.8
			looks_at_you = 8.0
			doing = "visit_go"
			_go(_beside_you())
	elif senses.wants_to_chase:
		senses.wants_to_chase = false
		if free:
			cat.hop = 1.0
			call_out("trill", 0.8)
			deeds.following = 12.0
	elif senses.looks_back:
		senses.looks_back = false
		if free and not _walking:
			looks_at_you = 5.0
			cat.wonder = 1.0
			_wonders_back = 2.4
			if _rng.randf() < 0.5:
				call_out("mew", 0.5)
	if _wonders_back > 0.0:
		_wonders_back -= 0.25
		if _wonders_back <= 0.0 and doing in Petting.AT_REST:
			cat.wonder = 0.0


## It turns its back on you, close enough that you notice.
func _sulk() -> void:
	_stand_still()
	thought.forget()
	var away := (_here() - _flat(_player.position)).normalized()
	_side_look = away * 5.0
	cat.pose = Vector4(0, 0, 0, 0.16)
	var line := "i'm mad. about %s. i'm sitting here now." % Feelings.the(sharing.mad_about) if whose == "cat" else "i'm not talking to you. this is me not talking."
	feelings.say(line, "angry", 1.0)
	_be("ponder", 12.0)
	looks_at_you = 0.0


func _get_away() -> void:
	if cat.typing > 0.0 or _desk:
		_leave_desk()
	cat.wonder = 0.0
	cat.pose = Vector4.ZERO
	thought.forget()
	doing = "avoid"
	if feelings.you.hurt < 0.6: # it isn't you. Next to you it's better
		if _around_player(40.0) and senses.ready_for("came to you for safety", 120.0):
			feelings.say("that's scary. can i stay with you?|can i stay next to you for a bit?", "scared", 1.0)
			feelings.feel("it came to you, because it's safe there", {"safety": 0.4, "company": 0.2, "you.trust": 0.03, "you.warmth": 0.02}, "I didn't feel right. So I went where %s was." % feelings.your_name())
			doing = "visit_go"
			_go(_beside_you())
		else:
			_rest()
		return
	feelings.say("please leave me alone.|not now. you were mean to me.", "angry", feelings.you.hurt * 1.4)
	var away := (_here() - _flat(_player.position)).normalized()
	_go(_world.ground.random_place(_here() + away * 7.0, 2.5, _rng))


func _pick_old() -> Dictionary:
	var all := mine()
	if all.is_empty():
		return {}
	var best: Dictionary = all[0]
	var top := -1.0
	for item in all:
		var pull: float = _rng.randf() * (0.5 + item.fondness + (0.5 if item.get("score", 0.5) < 0.3 else 0.0) + (1.0 if item.has("luck") and int(item.luck.hit) == 0 else 0.0))
		if pull > top:
			top = pull
			best = item
	return best


func _in_front_of(item: Dictionary) -> Vector2:
	var all := _spots_at(item, 1.2)
	if not all.is_empty():
		return all[0]
	var area := World.area_of(item)
	var front := Vector2(0, -1).rotated(-int(item.turn) * PI * 0.5)
	return _world.ground.nearest_free(area.get_center() + front * (maxf(area.size.x, area.size.y) * 0.5 + 1.2))


## Where one can stand at something and has nothing in between, no wall either: in front of it first, then further and
## further around. So whoever works on something in a room stays in there. only_front: a picture has one side.
func _spots_at(item: Dictionary, away: float, only_front := false) -> Array[Vector2]:
	var area := World.area_of(item)
	var c := area.get_center()
	var front := Vector2(0, -1).rotated(-int(item.turn) * PI * 0.5)
	var out: Array[Vector2] = []
	for turned: float in [0.0, 0.6, -0.6, 1.1, -1.1] if only_front else [0.0, 0.7, -0.7, 1.35, -1.35, 2.2, -2.2, PI]:
		var d := front.rotated(turned)
		var half := area.size * 0.5 + Vector2.ONE * away
		var spot := c + d * minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
		if _world.ground.is_walkable(spot) and _world.ground.nothing_between(spot, c, area):
			out.append(spot)
	return out


## Whatever it feels there, the thing itself gets some of the credit.
func _spend_time_with(item: Dictionary) -> void:
	var before := quirks.how_it_feels()
	var needed := quirks.is_comfort(item) and not quirks.needs_comfort().is_empty()
	_remember()
	if needed:
		feelings.feel("it was with the one thing that helps", {"calm": 0.35, "safety": 0.25, "joy": 0.12}, "I stood next to %s until it was quiet in my head.|%s was still there. So it's all right." % [Feelings.the(World.name_of(item)), Feelings.The(World.name_of(item))] if senses.ready_for("wrote about what helps", 900.0) else "")
	quirks.was_with(item, quirks.how_it_feels() - before)
	if doing == "rest" and senses.ready_for("saw it in everything", 700.0) and _rng.randf() < craze.heat():
		var seen := craze.seen_in(item)
		if seen != "":
			feelings.write(seen)


## Standing in front of something it once made.
func _remember() -> void:
	thought.forget()
	if _company.noticed_a_change(_old):
		_rest()
		return
	var name := World.name_of(_old)
	if _old.has("luck") and int(_old.luck.hit) == 0:
		_once_more()
		return
	if Life.is_alive(_old):
		_world.life.touch(_old)
	if int(_old.get("happened", 0)) > int(_old.get("noticed", 0)):
		_old.noticed = _old.happened
		_old.fondness = minf(_old.fondness + 0.05, 1.0)
	if _old.has("sky"):
		var there := FarSky.sun(_old.sky.at[0], _old.sky.at[1], Time.get_unix_time_from_system()).x
		feelings.feel("it looked through the window", {"calm": 0.15, "interest": 0.12}, ("I looked at %s. It's dark there. Somebody has a light on." if there < -8.0 else "I looked at %s. The sun is up there. It isn't the same day everywhere.|I looked through the window. %s has its own sky.").replace("%s", _old.sky.of) if senses.ready_for("looked far", 900.0) else "")
	elif _old.type != "furniture" and Cards.scraps_of(name).has("word") and senses.ready_for("said a word", 700.0):
		var word: Array = Cards.scraps_of(name).word
		feelings.feel("it said a word from far away", {"joy": 0.12, "interest": 0.12, "calm": 0.05}, "In %s, %s is \"%s\". I said it to it. I think it knew." % [word[1], Feelings.the(name), word[0]])
		feelings.say(str(word[0]) + ".", "idea", 0.85)
	elif _old.type == "furniture":
		feelings.feel("it checked on %s" % Feelings.the(name), {"calm": 0.1})
	elif _old.fondness > 0.45:
		_old.care = minf(_old.care + 0.45, 1.0)
		var sad: bool = feelings.now.joy < -0.15
		feelings.feel("it went back to %s" % Feelings.the(name), {"joy": 0.22, "pride": 0.15, "calm": 0.1},
				("I sat by %s until I felt better." if sad else "I still like %s.|I went back to look at %s.|%s got better while I was away.") % ([Feelings.the(name)] if sad else [Feelings.the(name), Feelings.the(name), Feelings.The(name)]))
		var next := feelings.spark(name, 0.12)
		if next != "" and _rng.randf() < 0.35:
			feelings.write("%s makes me think of %s." % [Feelings.The(name), Feelings.a(next)])
	else:
		if _old.has("colors") and not _old.has("map") and _rng.randf() < 0.4:
			_repaint(_old)
			_rest()
			return
		_old.fondness = maxf(_old.fondness - 0.1, 0.0)
		feelings.feel("%s looked worse than it remembered" % Feelings.the(name), {"pride": -0.15, "interest": 0.1},
				"I don't know what I saw in %s.|%s looked better in my head." % [Feelings.the(name), Feelings.The(name)])
	_rest()


## It isn't one of the rare ones yet. Just once more. And once more.
func _once_more() -> void:
	var name := World.name_of(_old)
	var luck: Dictionary = _old.luck
	_goes += 1
	cat.hop = 0.5
	var before := int(luck.tries)
	_world.life.touch(_old)
	_world.life.try_luck(_old, _rng.randi_range(1, 7))
	if int(luck.hit) > 0:
		_goes = 0
		_be("revisit", _rng.randf_range(6.0, 10.0)) # it has to look at that for a while
		return
	if _goes < 14 and feelings.now.energy > -0.5 and _rng.randf() < 0.5 + 0.2 * feelings.who.patient + (0.2 if feelings.obsession == name else 0.0):
		if senses.ready_for("once more", 60.0):
			feelings.say("one more try!|not yet. again!|try number " + str(int(luck.tries)) + "!", "idea", 0.6)
		_be("revisit", _rng.randf_range(1.2, 2.6))
		return
	_goes = 0
	_old.care = minf(_old.care + 0.3, 1.0)
	var many := int(luck.tries)
	var close: bool = many > luck["in"]
	feelings.feel("it tried its luck", {"interest": 0.12, "calm": 0.06 if not close else -0.06},
			"%d tries. By now it should have happened. It says %s. I'm not angry at %s." % [many, Luck.odds(luck), Feelings.the(name)] if close else
			"%s: %d tries now. It's %s. I have time.|I tried %d more times with %s. Nothing. That only means it's still coming.".replace("%d more", "%d more" % (many - before)) % ([Feelings.The(name), many, Luck.odds(luck), Feelings.the(name)]) if senses.ready_for("counted its tries", 500.0) else "")
	_rest()


## It happened. Whoever touched it.
func _it_was_lucky(item: Dictionary) -> void:
	if World.maker_of(item) != whose:
		return
	var name := World.name_of(item)
	item.fondness = 1.0
	item.care = 1.0
	item.happened = int(item.get("happened", 0)) + 1
	cat.hop = 1.0
	_world.computer.wonder = 1.0
	var d: Dictionary = item.luck
	var sure := clampf(1.0 - log(maxf(d["in"], 2.0)) / 25.0, 0.3, 1.0) # the rarer, the bigger
	feelings.feel("the rare thing happened", {"joy": 0.7 - 0.4 * sure, "pride": 0.2, "interest": 0.4}, "It happened. %s is one of the rare ones. %s, and it took %d tries. I counted every one." % [Feelings.The(name), Senses._first(Luck.odds(d)), int(d.hit)])
	feelings.say("yes! i got it! i got the rare one!|look, look! it's the rare one!", "surprise", 1.0)
	var s := feelings._meet(name)
	s.interest = minf(s.interest + 0.4, 1.0)


# --- Sleeping ------------------------------------------------------------------------------

func _go_to_bed() -> void:
	thought.forget()
	_has_bed = false
	var beds := _all_of("bed")
	var o := _world.other_of(whose)
	for bed in beds:
		if o and o._has_bed and (o.in_bed or o.doing == "bed_go") and _flat(o._bed.origin).distance_to(_flat(bed.origin)) < 0.6:
			continue # somebody's in it
		if not _has_bed or _here().distance_to(_flat(bed.origin)) < _here().distance_to(_flat(_bed.origin)):
			_bed = bed
			_has_bed = true
	doing = "bed_go"
	if _has_bed:
		_bedside = _world.ground.nearest_free(_flat(_bed * Vector3(0, 0, 1.7)))
		_go(_bedside)
	else:
		_timer = 0.5


func _climb_in() -> void:
	if not _has_bed or _here().distance_to(_bedside) > 0.5:
		_has_bed = false
		_fall_asleep() # right where it is
		return
	in_bed = true
	_climb = 0.0
	_be("climb_in", 1.4)


func _fall_asleep() -> void:
	feelings.asleep = true
	cat.asleep = true
	cat.pose = Vector4(0.4 if _has_bed else 0.0, 0, 0, 0)
	_dream_timer = 25.0
	_dream = []
	_be("sleep", clampf((0.9 - feelings.now.energy) / 0.0085, 30.0, 260.0))


## Dreams mix things it has been thinking about.
func _have_dream() -> void:
	var names := _world.names_made(12, whose).filter(func(n: String) -> bool: return Cards.can_make(n))
	if names.size() < 2:
		return
	var one: String = names[_rng.randi() % names.size()]
	var two: String = names[_rng.randi() % names.size()]
	nerves.belly.goes_through(40, _rng)
	var came_by := idea_web.dream(_rng).filter(func(n: String) -> bool: return Cards.can_make(n)) # from one idea to the next
	if came_by.size() > 1:
		one = came_by[0]
		two = came_by[-1]
	if one == two:
		return
	_dream = [one, two]
	if with_pictures:
		var mixed := {}
		var a := _shape(Cards.recipe(one))
		var b := _shape(Cards.recipe(two))
		for p: Vector3i in a:
			if p.y < 0:
				mixed[p] = a[p]
		for p: Vector3i in b:
			if p.y >= 0:
				mixed[p] = b[p]
		thought.think_of([mixed])


func _wake_up() -> void:
	feelings.asleep = false
	cat.asleep = false
	thought.forget()
	call_out("yawn", 0.4)
	var note := "I slept."
	if not _dream.is_empty():
		note = "I dreamed that %s turned into %s." % [Feelings.the(_dream[0]), Feelings.a(_dream[1])]
		if _rng.randf() < 0.5:
			_imagining.dreamed(_dream[0], _dream[1])
		for name: String in _dream:
			var s := feelings._meet(name)
			s.interest = minf(s.interest + 0.25, 1.0)
	feelings.feel("it slept", {"calm": 0.35, "joy": 0.1, "interest": 0.15, "safety": 0.3}, note)
	if _has_bed:
		_climb = 0.0
		_be("climb_out", 1.4)
	else:
		_leave_bed()


func _leave_bed() -> void:
	in_bed = false
	cat.pose = Vector4.ZERO
	_rest()


func _new_job(type: String) -> Dictionary:
	return {"type": type, "at": [0.0, 0.0], "turn": 0, "care": 1.0, "fondness": _rng.randf(), "placed": 0, "seed": _rng.randi() % 1000000}.merged({} if whose == "cat" else {"by": whose})


func _add_subject(item: Dictionary) -> void:
	item.recipe = _idea.recipe
	item.why = _idea.why
	if _idea.has("against"):
		item.against = true
	if _idea.has("map"):
		item.map = true
	item.hope = 0.7
	var colors := Design.colors_of(item.recipe)
	if colors.is_empty() or (_rng.randf() < 0.2 and not _idea.has("map")): # sometimes it makes up its own colours
		var names := SoftThing.FAMILIES.keys()
		colors = SoftThing.family_colors(names[_rng.randi() % names.size()], names[_rng.randi() % names.size()])
	if _idea.has("against"): # the other way around, all of it
		for i in colors.size():
			var c := colors[i]
			colors[i] = SoftThing.harmonize(Color.from_ok_hsl(fposmod(c.ok_hsl_h + 0.5, 1.0), c.ok_hsl_s, clampf(1.1 - c.ok_hsl_l, 0.0, 1.0)))
	item.colors = colors.map(func(c: Color) -> String: return c.to_html(false))
	_with_you.dress(item)
	craze.dress(item)


func _plan_piece() -> void:
	var item := _new_job("piece")
	_add_subject(item)
	var height := World.design_of(item.recipe).height()
	item.podium = snappedf(_rng.randf_range(0.4, 0.8), 0.1) if height < World.PODIUM_BELOW else 0.0
	_find_place(item)


## only: just for this place. along: or just for this hall.
func _plan_furniture(only := {}, along := 0) -> void:
	var item := _new_job("furniture")
	var order := _order
	if only.is_empty() and along == 0 and not gallery.without_a_sign().is_empty(): # nobody could tell what it is
		only = gallery.without_a_sign()
		only.no_sign = feelings.age
	var parts := order.my_parts()
	parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return hash([a.id, item.seed]) < hash([b.id, item.seed]))
	var hall := _world.halls.lacks(whose)
	# A room that is half open to everything bothers it more than a missing stool.
	if _rng.randf() < 0.65:
		var bare := parts.filter(func(p: Dictionary) -> bool: return order.wants_walls(p))
		if not bare.is_empty():
			parts = bare + parts
			hall = {}
	var empty_home := parts.filter(func(p: Dictionary) -> bool: return order._home_lacks(p) != "")
	if not empty_home.is_empty() and only.is_empty() and along == 0: # it just moved in
		parts = empty_home + parts
		hall = {}
	if not only.is_empty():
		parts = [only]
		hall = {}
	elif along > 0 and (hall.is_empty() or int(hall.hall.id) != along):
		return
	if not hall.is_empty() and (along > 0 or _rng.randf() < 0.45):
		item.kind = hall.kind
		item.hall = int(hall.hall.id)
		item.color = FURNITURE_COLORS[hash(str(hall.hall.id)) % FURNITURE_COLORS.size()]
		var beside := _world.halls.spot_beside(item, hall.hall, _not_on(), _rng)
		if not beside.is_empty():
			_take_place(item, beside)
			return
		item.erase("hall")
	if along > 0:
		return
	for p: Dictionary in parts:
		item.kind = order.lacks(p, _rng)
		if item.kind == "" or (not only.is_empty() and not (item.kind in Order.EDGES or item.kind in ["sign", order.fence])):
			continue
		# Everything that marks out one part has the same color.
		item.color = FURNITURE_COLORS[hash(str(p.id)) % FURNITURE_COLORS.size()]
		if p.has("paints"):
			item.color = Flooring.from_paints(p.paints)[1][hash(item.kind) % 6]
		if item.kind == "sign":
			item.text = p.name
		var place := order.furnish_spot(item, p, _not_on(), _rng)
		if not place.is_empty():
			_take_place(item, place)
			return


func _find_place(item: Dictionary) -> void:
	var place := deeds.place_ahead(item) # where you said
	if place.is_empty():
		place = _order.place(item, _not_on(), _rng)
	if not place.is_empty():
		_take_place(item, place)


## Nothing gets put where someone is standing.
func _not_on() -> Array:
	return [_here()] + Array(_others())


## Where everyone else is.
func _others() -> Array[Vector2]:
	var all: Array[Vector2] = [_flat(_player.position)]
	var o := _world.other_of(whose)
	if o:
		all.append(o._here())
	return all


## Everywhere something of this kind stands, also where nobody can see it at the moment.
func _all_of(kind: String) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for solid: Node in get_tree().get_nodes_in_group("solids"):
		if solid is Furniture and solid.kind == kind and solid != _node:
			out.append(solid.global_transform)
	for item in _world.items: # it remembers those that are too far away to be shown
		if item.type == "furniture" and item.kind == kind and not item.has("lifted"):
			out.append(Transform3D(Basis(Vector3.UP, int(item.turn) * PI * 0.5), Vector3(item.at[0], 0, item.at[1])))
	return out


func _free_easels() -> Array[Transform3D]:
	var o := _world.other_of(whose)
	var all := _all_of("easel")
	if o and o.job.get("type") == "drawing" and not _stands_there(o.job):
		all = all.filter(func(e: Transform3D) -> bool: return _flat(e.origin).distance_to(o._flat(o._easel().origin)) > 0.6)
	return all


func _easel_is_taken() -> bool:
	return _free_easels().is_empty() and not _all_of("easel").is_empty()


## A moment in which you can see what it's thinking about.
func _show_on_its_mind() -> void:
	var name := feelings.favorite()
	if Cards.can_make(name):
		_think_of([_shape(Cards.recipe(name))])


func _take_place(item: Dictionary, place: Dictionary) -> void:
	_settle_on(item, place)
	job = item
	_world.reserve(job)
	_count = 0
	_open_site()


func _settle_on(item: Dictionary, place: Dictionary) -> void:
	item.at = [place.at.x, place.at.y]
	item.turn = place.turn
	item.part = place.part
	if place.part >= 0 and item.type != "furniture":
		item.erase("hall")
	if place.why != "":
		item.here = place.why
	if place.new:
		var p := _order.part(place.part)
		_with_you.heard.name_a_place(p)
		feelings.feel("it started a new place", {"interest": 0.25, "joy": 0.1}, "I'm starting a place over here. I'll call it \"%s\". %s" % [p.name, p.why])


func _plan_drawing() -> void:
	var waits := _wall_is_ready()
	if not waits.is_empty() and _paint_the_wall(waits):
		return
	if _idea.has("shows"):
		gallery.set_up(_on_paper)
		return
	var big := _how_big()
	if big > 1.5 and _set_up_a_canvas(big):
		return
	if _easel_is_taken():
		return
	var free := _free_easels()
	if free.is_empty(): # it needs something to draw on first
		_set_up_an_easel()
		return
	free.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return _flat(a.origin).distance_to(_here()) < _flat(b.origin).distance_to(_here()))
	var item := _new_job("drawing")
	item.easel = [free[0].origin.x, free[0].origin.z]
	_on_paper(item)
	if big < 1.0:
		item.big = big
	job = item


func _on_paper(item: Dictionary) -> void:
	_add_subject(item)
	item.paper = _rng.randi() % CanvasBoard.PAPERS.size()
	if not item.has("map") and not item.recipe.has("flat"):
		_imagining.draw_like_somebody(item)


## How large it wants to paint this, 1 being what fits on an easel. What it couldn't build gets a big canvas, what it is
## crazy about or proud of often does, and what you asked for in a size gets that size.
func _how_big() -> float:
	var name: String = _idea.get("recipe", {}).get("name", "")
	if name.begins_with("giant "):
		return _rng.randf_range(2.7, CanvasBoard.BIGGEST)
	if name.begins_with("tiny "):
		return _rng.randf_range(0.5, 0.75)
	var want: float = 0.55 if _idea.has("map") else 0.12 + 0.2 * feelings.who.open + 0.15 * feelings.now.pride + 0.3 * feelings.subjects.get(name, {}).get("interest", 0.0)
	if _rng.randf() < want:
		return snappedf(_rng.randf_range(1.6, CanvasBoard.BIGGEST), 0.1)
	return snappedf(_rng.randf_range(0.6, 0.9), 0.05) if _rng.randf() < 0.15 else 1.0


## Too big for an easel, so it paints it right where it's going to stand. False when there's no room for it.
func _set_up_a_canvas(big: float) -> bool:
	var item := _new_job("drawing")
	_on_paper(item)
	for times: float in [big, big * 0.75, big * 0.55]:
		if times < 1.5:
			break
		item.big = snappedf(times, 0.01)
		var place := _order.place(item, _not_on(), _rng)
		if not place.is_empty():
			if _waits_for_a_wall(item, place):
				return false # until then it draws something smaller
			_settle_on(item, place)
			_world.reserve(item)
			job = item
			return true
	return false


## A canvas this big belongs on a wall. If there is none where it would go, it asks for one first, and paints it when that stands.
## big: and that's how big it is meant to be then.
func _waits_for_a_wall(item: Dictionary, place: Dictionary, big := 0.0) -> bool:
	var p := _order.part(int(place.part))
	if whose != "cat" or _world.friend == null or _world.strain.is_full or p.is_empty() or _order.has_walls(p) or p.has("asked") or _order.my_parts().any(func(q: Dictionary) -> bool: return q.has("canvas")):
		return false
	if place.new:
		_with_you.heard.name_a_place(p)
	item.placed = 0
	if big > 0.0:
		item.big = snappedf(big, 0.01)
	p.canvas = item
	p.since = feelings.age
	feelings.feel("it thought of a picture that needs a wall", {"interest": 0.25, "joy": 0.05}, "I want to paint %s so big that it needs a wall. There isn't one. But I know somebody." % Feelings.the(World.name_of(item)))
	return true


## The place whose wall is there now, for the canvas that waits for it. After a while it doesn't wait any longer.
func _wall_is_ready() -> Dictionary:
	for p in _order.my_parts():
		if p.has("canvas") and (feelings.age - p.since > 2400.0 or _world.buildings.of_part(int(p.id)).get("phase", "") == "done"):
			return p
	return {}


func _paint_the_wall(p: Dictionary) -> bool:
	var item: Dictionary = p.canvas
	p.erase("canvas")
	p.erase("since")
	var big := CanvasBoard.big_of(item)
	var high := Blueprint.height_of(Buildings.plan_of(_world.buildings.of_part(int(p.id)))) if _order.has_walls(p) else 9.0
	for times: float in [big, big * 0.8, big * 0.6, big * 0.45]:
		item.big = snappedf(times, 0.01)
		if CanvasBoard.up_of(times) + CanvasBoard.SIZE.y * 0.5 * times > high + 0.1:
			continue
		var place := _order.best_spot(item, p, _not_on(), _rng)
		if times < 1.25 or place.is_empty():
			continue
		_settle_on(item, place)
		_world.reserve(item)
		job = item
		feelings.feel("its wall is ready", {"joy": 0.25, "interest": 0.2, "them.liking": 0.05}, "There's my wall. I looked at it for a while, because after this it won't be empty anymore.")
		return true
	return false


## A canvas that is painted where it stands, and doesn't get carried anywhere.
static func _stands_there(item: Dictionary) -> bool:
	return item.get("type") == "drawing" and CanvasBoard.big_of(item) > 1.2


## Out in the open, not far from the computer, until there's somewhere better.
func _set_up_an_easel() -> void:
	var item := _new_job("furniture")
	item.kind = "easel"
	item.color = "a89a84"
	var corner := Vector2(signf(_here().x) if _here().x != 0.0 else 1.0, signf(_here().y) if _here().y != 0.0 else 1.0) * 15.5
	var spot := _world.ground.find_plot(World.size_of(item), corner, Array(_not_on(), TYPE_VECTOR2, "", null), _rng)
	if not spot.is_finite():
		return
	if _idea.has("recipe") and not _idea.has("map"):
		_about = _idea.recipe.name # and then it draws that
	_take_place(item, {"part": -1, "at": spot, "turn": World.turn_toward(spot, Vector2.ZERO), "why": "I need something to draw on. It can stand here.", "new": false})


func _think_up_sketch() -> void:
	if _sketching < 0:
		_sketch = null
		var item := job.duplicate(true)
		var design := World.design_of(item.recipe)
		_sketching = WorkerThreadPool.add_task(func() -> void: _sketch = _world.make_sketch(item, design))


func _exit_tree() -> void:
	if _sketching >= 0:
		WorkerThreadPool.wait_for_task_completion(_sketching)
		_sketching = -1


# --- Working -------------------------------------------------------------------------------

func _open_site() -> void:
	if job.type == "furniture":
		job.placed = maxi(int(job.placed), 0)
	_node = _world.spawn(job)
	if not with_pictures:
		return
	var area := World.area_of(job)
	_site = WorkSite.new()
	_world.add_child(_site)
	_site.setup(area, _job_colors(), _pile_spot(area))
	if job.type == "piece":
		_node.vivid = 1.0
		if job.podium > 0.0 and job.placed == 0:
			_node.visible = false # the podium arrives when work begins


func _pile_spot(area: Rect2) -> Vector2:
	var front := Vector2(0, -1).rotated(-int(job.turn) * PI * 0.5) # beside its front, so it's never in a wall
	var half := area.size * 0.5
	return area.get_center() + front * (half.dot(front.abs()) - 0.2) + front.orthogonal() * (half.dot(front.orthogonal().abs()) + 0.45)


func _job_colors() -> Array[Color]:
	if job.type == "furniture":
		return [Color(str(job.color)), Color(str(job.color)).lightened(0.2)]
	return World.colors_of(job)


func _go_to_work() -> void:
	if job.type == "drawing":
		_think_up_sketch()
		doing = "go"
		_go(_side(0) if _stands_there(job) else _easel_front())
	elif job.placed == 0:
		_be("pace")
		_count = 0
		_pace_out()
	else:
		if _site:
			_site.show_sides(4)
		doing = "go"
		_go(_side(0))


## Walks around the spot, drawing its outline as it goes.
func _pace_out() -> void:
	var area := World.area_of(job).grow(1.0)
	var corners: Array[Vector2] = [area.end, Vector2(area.end.x, area.position.y), area.position, Vector2(area.position.x, area.end.y)]
	while _count < 4 and not (_world.ground.is_walkable(corners[_count]) and _world.ground.nothing_between(corners[_count], area.get_center(), area.grow(-1.0))):
		_count += 1 # there's a wall behind that one
	if _site:
		_site.show_sides(_count)
	if _count >= 4:
		doing = "go"
		_go(_side(0))
		return
	_go(corners[_count])
	_count += 1


## A place to stand beside the work. 0 is in front of it.
func _side(which: int) -> Vector2:
	var all := _spots_at(job, 1.25 + (0.7 * CanvasBoard.big_of(job) if _stands_there(job) else 0.0), _stands_there(job))
	if not all.is_empty():
		return all[which % all.size()]
	var area := World.area_of(job)
	var front := Vector2(0, -1).rotated(-(int(job.turn) + which) * PI * 0.5)
	var reach := absf(front.x) * area.size.x * 0.5 + absf(front.y) * area.size.y * 0.5 + 1.25
	if _stands_there(job): # to see all of it
		reach += 0.7 * CanvasBoard.big_of(job)
	return _world.ground.nearest_free(area.get_center() + front * reach)


## The one it draws on.
func _easel() -> Transform3D:
	var all := _all_of("easel")
	var at := Vector2(job.easel[0], job.easel[1]) if job.get("easel") is Array and job.easel.size() == 2 else _here()
	var best := Transform3D(Basis.IDENTITY, Vector3(at.x, 0.0, at.y)) # somebody took it away. Then it holds the paper itself
	var near := INF
	for e in all:
		if _flat(e.origin).distance_to(at) < near:
			near = _flat(e.origin).distance_to(at)
			best = e
	return best


func _easel_front() -> Vector2:
	return _world.ground.nearest_free(_flat(_easel() * Vector3(0, 0, -1.6)))


func _begin_work() -> void:
	_count = 0
	if job.type == "drawing":
		if _sketching >= 0:
			WorkerThreadPool.wait_for_task_completion(_sketching)
			_sketching = -1
		if _node: # it was here before, and went away in between
			_node.queue_free()
		_node = CanvasBoard.new(_sketch, int(job.paper), _stands_there(job), null, CanvasBoard.big_of(job))
		_world.add_child(_node)
		if _stands_there(job):
			_world.hang(job, _node)
		_node.global_transform = World.rest_of(job) if _stands_there(job) else _easel() * Transform3D(Basis.IDENTITY, Vector3(0, 1.22, -0.1))
		_node.draw_on(float(job.placed))
		_node.show_ink()
		_pause_after = _rng.randf_range(150.0, 500.0)
	else:
		if with_pictures:
			_node.visible = true
			_site.pile.set_left(1.0)
	thought.forget() # the idea moves from its head to the ground
	if job.placed == 0 and job.type != "furniture" and not job.has("map"):
		quirks.before("make")
	_be("imagine", _rng.randf_range(5.0, 9.0) if job.placed == 0 else 1.5)


func _total() -> int:
	return _node.design.order.size() if job.type == "piece" else Furniture.PARTS[job.kind].size()


## One go: send a cube (or a few, for big things) or a part to its place.
func _work() -> void:
	if _in_the_way() or _other_in_the_way():
		_patience -= 0.5
		if _patience <= 0.0: # they aren't going to move. It has other things to do
			_patience = WAITS
			_rest()
			return
	else:
		_patience = WAITS
	if _in_the_way():
		_timer = 0.5 # someone is standing where it goes; wait for them to move
		if senses.ready_for("in the way", 60.0):
			feelings.feel("you stood where it was building", {"calm": -0.08}, "%s is standing right where it goes." % Senses._first(feelings.your_name()))
			feelings.say("can you move a bit, please?|you're standing where i want to build. can you move?", "plain", 0.95)
		return
	if _other_in_the_way():
		_timer = 0.5
		return
	if job.placed >= _total():
		_admire()
		return
	_count += 1
	if job.type == "piece" and _count % 48 == 0: # see it from another side
		if feelings.now.energy < -0.8:
			_go_to_bed() # it will go on after a sleep
			return
		if _loses_hope() or _hosting.tempted() or _wanting.tempted() or _with_you.tempted():
			return
		doing = "move"
		var sides := _spots_at(job, 1.25)
		_go(sides[_rng.randi() % sides.size()] if not sides.is_empty() else _side(0))
		return
	var target := Vector3(job.at[0], 0.5, job.at[1])
	if job.type == "piece":
		target = _node.position + _node.basis * _node.cube_position(int(job.placed))
		if _carried:
			_carried.set_color(_node.cube_color(int(job.placed)))
	elif _carried:
		_carried.set_color(Color(str(job.color)))
	var pile := _pile_spot(World.area_of(job))
	_from = Vector3(pile.x, 0.3, pile.y)
	_to = target
	_flight = 1.0


func _land() -> void:
	var batch := 1
	if job.type == "piece":
		batch = clampi(ceili(_total() / 130.0), 1, 12)
	job.placed = mini(int(job.placed) + batch, _total())
	_put_off = 0
	_world.sounds.cube(_to)
	if job.type == "piece":
		_node.place(job.placed)
		if _site:
			_site.set_progress(_node)
	elif with_pictures:
		_node.shown_parts = job.placed
		_site.pile.set_left(1.0 - float(job.placed) / _total())
	# Mostly steady, sometimes stopping to think. Its mood sets the tempo.
	var pace := feelings.pace_at(_craft(job))
	_timer = (_rng.randf_range(0.15, 0.6) if job.type == "piece" else _rng.randf_range(1.5, 3.0)) / _look.walk / pace
	if _rng.randf() < 0.05:
		_timer += _rng.randf_range(2.0, 5.0) / pace


## What kind of work something is. Whoever makes a lot of one kind gets fast at it.
func _craft(item: Dictionary) -> String:
	match item.get("type", ""):
		"drawing": return "drawings"
		"furniture": return "furniture"
	var tags := Cards.tags_of(World.name_of(item)) if item.has("recipe") else []
	return tags[0] if not tags.is_empty() else "odd things"


func _draw(delta: float) -> void:
	var speed := 20.0 * feelings.pace_at("drawings") / (0.7 + 0.3 * CanvasBoard.big_of(job)) # longer strokes
	var done: bool = _node.draw_on(speed * delta)
	job.placed = _node.drawn
	_pause_after -= speed * delta
	if with_pictures:
		_node.show_ink()
	if done:
		_admire()
	elif _pause_after <= 0.0:
		if _loses_hope():
			return
		_pause_after = _rng.randf_range(80.0, 450.0)
		_timer = _rng.randf_range(1.0, 4.5)


## Now and then it steps back and wonders whether this is going anywhere.
func _loses_hope() -> bool:
	var step: float = _rng.randfn(0.0, 0.13) + 0.03 * feelings.who.patient + 0.05 * feelings.now.calm + 0.03 * feelings.now.joy
	job.hope = clampf(job.get("hope", 0.7) + step, 0.0, 1.0)
	var name := World.name_of(job)
	if job.hope > 0.17:
		if step < -0.19:
			feelings.feel("%s isn't going well" % Feelings.the(name), {"calm": -0.22, "joy": -0.1})
			feelings.say("no, that's not right.|hm, that doesn't look good.|come on!", "angry", 0.35 - feelings.now.calm * 0.7)
		return false
	abandoned += 1
	call_out("huff" if feelings.now.calm < -0.2 else "sigh")
	feelings.say("i can't do it.|this is too hard. i'll do something else.", "sad", 0.9)
	feelings.feel("it gave up on %s" % Feelings.the(name), {"joy": -0.5, "pride": -0.4, "calm": -0.3},
			"I can't get %s right. I'm leaving it." % Feelings.the(name) if job.type == "piece" else "The drawing of %s went wrong. I tore it up." % Feelings.the(name))
	var s: Dictionary = feelings._meet(name)
	s.interest *= 0.4
	s.fondness = maxf(s.fondness - 0.25, -1.0)
	if _site:
		_site.finish()
		_site = null
	if job.type == "piece":
		job.fondness = 0.1
		job.score = 0.1
		job.verdict = "I never got it right."
		_leave_ruin()
	else:
		_drop_job()
	return true


## Somebody has settled where its work goes. It does something else and looks again later. After a long while it
## gives that place up, so nothing that stands somewhere can ever stop its life.
func _put_it_off() -> void:
	_put_off += 1
	if _put_off > 8:
		_put_off = 0
		if job.type == "drawing":
			_drop_job()
			return
		if _site:
			_site.finish()
			_site = null
		if job.type == "piece" and job.placed >= Design.MIN_CUBES:
			feelings.feel("it gave up a place", {"calm": -0.1, "joy": -0.05}, "I waited a long time for %s to be free. It stays like this. I'll start again somewhere else." % Feelings.the(World.name_of(job)))
			_leave_ruin()
		else:
			feelings.write("Somebody is always standing there. I'll do it somewhere else.")
			_world.ground.remove(World.area_of(job))
			_drop_job()
		return
	if _can_surf() and _rng.randf() < 0.4:
		_seat = _free_side()
		doing = "tap_go"
		_go(_flat(_world.computer.seat(_seat, 3.5).origin))
	elif _around_player(12.0) and feelings.you.hurt < 0.2 and _rng.randf() < 0.5:
		doing = "visit_go"
		_go(_beside_you())
	else:
		doing = "wander"
		_go(_world.ground.random_place(_here(), 5.0, _rng))


func _in_the_way() -> bool:
	return World.area_of(job).grow(0.35).has_point(_flat(_player.position)) and job.get("kind") != "rug"


func _other_in_the_way() -> bool:
	var o := _world.other_of(whose)
	return o != null and job.get("kind") != "rug" and World.area_of(job).grow(0.1).has_point(o._here())


func _admire() -> void:
	_judge()
	quirks.finished()
	_be("admire", _rng.randf_range(5.0, 9.0) + quirks.takes())
	if _site:
		_site.finish()
		_site = null


## It looks at what it made, and feels something about it.
func _judge() -> void:
	var name := World.name_of(job)
	if job.type == "furniture":
		cat.hop = 1.0
		feelings.feel("it finished %s" % Feelings.the(name), {"calm": 0.15, "joy": 0.1, "pride": 0.1}, "I made %s. It feels more like home.|I needed %s here.|%s. Now it looks lived in." % [Feelings.a(name), Feelings.a(name), Senses._first(Feelings.a(name))])
		return
	var verdict := feelings.judge(job.type, name, World.design_of(job.recipe), job.colors, _rng)
	var score: float = verdict.score
	job.score = score
	job.verdict = verdict.reason
	job.fondness = clampf(score + _rng.randf_range(-0.15, 0.15), 0.0, 1.0)
	job.care = 0.5 + 0.5 * score
	if score > 0.62:
		call_out("trill", 0.5)
	elif score < 0.3:
		call_out("sigh", 0.5)
	var thing := Feelings.The(name) if job.type == "piece" else "The drawing of " + Feelings.the(name)
	feelings.say(str(verdict.reason).to_lower(), "happy" if score > 0.5 else "sad", 0.3 + absf(score - 0.5) * 1.3)
	var be := "are" if job.type == "piece" and Feelings.many(name) else "is"
	if score > 0.58:
		cat.hop = 1.0
		feelings.feel("%s came out well" % thing, {"joy": 0.2 + 0.5 * (score - 0.5), "pride": 0.3 + 0.8 * (score - 0.5), "interest": 0.08}, "%s %s done. %s" % [thing, be, verdict.reason])
	elif score < 0.4:
		feelings.feel("%s came out wrong" % thing, {"joy": -0.25, "pride": -0.35 - (0.4 - score), "calm": -0.15}, "%s %s done. %s" % [thing, be, verdict.reason])
	else:
		feelings.feel("it finished %s" % Feelings.the(name), {"joy": 0.1, "pride": 0.08, "calm": 0.05}, "%s %s done." % [thing, be])
	if job.has("map"):
		return
	_days.enjoyed(("draw:" if job.type == "drawing" else "piece:") + name, score, feelings)
	quirks.outcome("make", score, Feelings.the(name) if job.type == "piece" else "the drawing of " + Feelings.the(name))
	if score > 0.65:
		craze.strike(name, (score - 0.5) * 0.8, "%s came out so well" % Feelings.the(name))
	var next := feelings.made(name, score)
	if next != "" and _rng.randf() < 0.5:
		feelings.write("It makes me think of %s." % Feelings.a(next))


func _finish() -> void:
	if job.type == "drawing":
		if _stands_there(job):
			_keep_drawing()
		else:
			_carry_drawing()
		return
	var item := job
	var node := _node
	if item.type == "furniture":
		item.placed = -1
	job = {}
	_node = null
	feelings.has_built(_craft(item), 1.0)
	if item.type == "piece" and deeds.names_ahead.has(World.name_of(item)): # you said what it's called before it was there
		item.own = deeds.names_ahead[World.name_of(item)]
		item.named_for = "you said so, before it was even there."
		deeds.names_ahead.erase(World.name_of(item))
	for key: String in deeds.places_ahead.keys(): # and where it goes
		if key == World.name_of(item) or Cards.named(key) == World.name_of(item):
			var how: String = deeds.places_ahead[key].how
			deeds.places_ahead.erase(key)
			if RegEx.create_from_string("^(?:on top of|onto|on) ").search(how) and item.type == "piece":
				_goes_up = {"item": item, "how": how}
	_world.keep(item, node)
	_after_adding(item)
	if not _goes_up.is_empty(): # "make a frog and put it on the whale"
		var up := deeds.weigh("move", World.name_of(_goes_up.item), _goes_up.how)
		_goes_up = {}
		if up.get("ok", false) and up.get("ask", "") == "":
			deeds.do(up)
	if _try and item.has("tried"):
		_watch(item)
		return
	if not _one_more(item) and not _with_you.comes_to_tell():
		_rest()


## One piece of wall doesn't make a room. While it's at it, it puts up the next one as well.
func _one_more(item: Dictionary) -> bool:
	if item.type != "furniture" or not (item.kind in Order.EDGES or item.kind == _order.fence or item.has("hall")):
		return false
	_in_a_row += 1
	var p := _order.part(int(item.get("part", -1)))
	if _in_a_row > 5 or _world.strain.is_full or _rng.randf() > 0.8:
		_in_a_row = 0
		return false
	if item.has("hall"):
		_plan_furniture({}, int(item.hall))
	elif not p.is_empty():
		_plan_furniture(p)
	if job.is_empty():
		_in_a_row = 0
		return false
	if _site:
		_site.show_sides(4)
	doing = "go"
	_go(_side(0))
	return true


## The canvas floats along beside the cat to where it will stand.
func _carry_drawing() -> void:
	var place := deeds.place_ahead(job)
	if place.is_empty():
		place = _along_a_hall(job)
	if place.is_empty():
		place = _order.place(job, _not_on(), _rng)
	if place.is_empty():
		_drop_job() # nowhere to put it
		return
	_settle_on(job, place)
	doing = "hang"
	_go(_side(0))


## Pictures look good along a way that is walked a lot. How often it thinks so is up to it.
func _along_a_hall(item: Dictionary) -> Dictionary:
	item.erase("hall")
	if _rng.randf() > 0.35 + 0.25 * feelings.who.open + 0.2 * _order.eye.edge:
		return {}
	var hall := _world.halls.gallery_for(whose, _rng)
	if hall.is_empty():
		return {}
	var place := _world.halls.spot_beside(item, hall, _not_on(), _rng)
	if place.is_empty():
		return {}
	item.hall = int(hall.id)
	place.why = "It hangs on the way to %s. Whoever walks there walks past it." % Feelings.the(_world.halls.goes_to(hall))
	return place


func _hang() -> void:
	# Something may have changed on the way, so check once more.
	if not _world.ground.is_free(World.area_of(job), 0.75 if job.has("hall") else Ground.GAP) or _in_the_way():
		_carry_drawing()
		return
	_world.reserve(job)
	_node.add_legs()
	_keep_drawing()


func _keep_drawing() -> void:
	var item := job
	var board: CanvasBoard = _node
	job = {}
	_node = null
	feelings.has_built("drawings", 1.0)
	board.transform = World.rest_of(item)
	_world.keep(item, board)
	_after_adding(item)
	if _try and item.has("tried"):
		_watch(item)
		return
	_rest()


func _drop_job() -> void:
	if _stands_there(job):
		_world.ground.remove(World.area_of(job))
	if _node:
		_node.queue_free()
		_node = null
	job = {}
	_rest()


## It can't get there. A started piece stays as a dull ruin; anything else is dropped.
func _give_up() -> void:
	if doing == "game": # it can't get there. It thinks of somewhere else
		_be("game", 0.2)
		return
	given_up += 1
	thought.forget()
	if Architect.GOING.has(doing):
		architect.blocked()
		return
	if doing in ["give_go", "tend_go", "measure_go"]:
		_let_go_of_it()
		_rest()
		return
	if doing == "bed_go": # the way to its bed is taken. It's tired, so it sleeps right here
		_has_bed = false
		_fall_asleep()
		return
	if doing == "fetch_go": # it can't get to it, but it can tell you
		doing = "bring_go"
		_go(_beside_you())
		return
	if doing == "bring_go":
		_with_you._bring_soon = true
		_with_you._set_out = -1e6
	if doing in ["visit_go", "revisit_go", "avoid", "act_go", "past_go", "tap_go", "look_go", "lift_go", "step_back", "apart_go", "carry", "game_go"] or Company.GOING.has(doing) or WithYou.GOING.has(doing) or Settling.GOING.has(doing) or Counting.GOING.has(doing) or Hosting.GOING.has(doing) or Wanting.GOING.has(doing) or Feasting.GOING.has(doing) or Deeds.GOING.has(doing):
		if not _hold.is_empty() and _hold.has("node"):
			_world.put_down(_hold.item, _hold.node, _hold.from)
			_hold.item.erase("lifted")
			if _hold.get("how", "") == "given": # then right here
				sharing.put_away()
				return
		_hold = {}
		_rest()
		return
	feelings.feel("it couldn't get where it wanted to go", {"calm": -0.3})
	_flight = 0.0
	if _site:
		_site.finish()
		_site = null
	if _play:
		_end_play()
		return
	if job.is_empty():
		_rest()
	elif job.type == "piece":
		_leave_ruin()
	elif job.type == "furniture":
		_finish()
	else:
		_drop_job()


func _leave_ruin() -> void:
	job.care = 0.12
	job.unfinished = true
	job.left_at = feelings.age
	_made_room = maxi(_made_room - 1, 0)
	var item := job
	var node := _node
	job = {}
	_node = null
	_world.keep(item, node)
	_rest()


# --- Trying things from out there -----------------------------------------------------------

func _go_and_try() -> void:
	if _try == null: # something came in between, and it let go of it
		thought.forget()
		_idea = {}
		_rest()
		return
	if _try.is_far() and _can_surf():
		_errand = _try.search_words()
		_seat = _free_side()
		doing = "tap_go"
		_go(_flat(_world.computer.seat(_seat, 3.5).origin))
	else:
		_wait_for_it()


## It has asked. Now it needs an answer, and then something to put it on.
func _wait_for_it() -> void:
	if not _try.asked:
		_try.begin()
	if not _try.answered:
		doing = "try_wait"
		_timer = 0.5
		_try.waited += 0.5
		if _try.waited > Trying.PATIENCE:
			_no_luck("Nobody answered.")
		return
	_try.waited = 0.0
	if _try.got.is_empty():
		_no_luck(_ways.why_not)
		return
	tried += 1
	if _try.way == "pace":
		_start_measuring()
		return
	if not _try.needs_new_thing():
		thought.forget()
		_old = Trying.thing_for(self, _try.about) if _try.way != "paint" else _ways.place_to_paint(self)
		if _old.is_empty():
			_no_luck("I have no place yet that could wear them.")
			return
		doing = "give_go"
		_go(_in_front_of(_old))
		return
	_idea = {"what": "piece", "recipe": _try.got.recipe if _try.got.has("recipe") else Cards.recipe(_try.about, _rng), "why": _try.question()}
	if _idea.recipe.has("flat"):
		_idea.map = true # it draws what it saw, so the colors stay
		_plan_drawing()
	else:
		_plan_piece()
	if job.is_empty(): # no room for it here
		_let_go_of_it()
		thought.forget()
		_rest()
		return
	_try.put_on(job)
	_go_to_work()


func _no_luck(why: String) -> void:
	_try.failed(why)
	_let_go_of_it()
	thought.forget()
	_rest()


func _put_it_on() -> void:
	if not _try or _world.by_id(int(_old.id)).is_empty():
		_let_go_of_it()
		_rest()
		return
	_try.put_on(_old)
	cat.hop = 0.6
	_watch(_old)


## A step back, a poke, and then it only looks.
func _watch(item: Dictionary) -> void:
	_old = item
	_try.item = item
	if _try.expect == "": # the world was closed in between
		_try.expect = "it's different"
	_be("check", _rng.randf_range(7.0, 11.0))
	_world.life.touch(item)
	if item.has("voice") or item.has("tune"):
		_world.sounds.sing(Vector3(item.at[0], 0.9, item.at[1]), item)


func _see_if_it_worked() -> void:
	if _try:
		_try.finish()
	_try = null
	_rest()


## How long is a whale? It walks it.
func _start_measuring() -> void:
	var long: float = _try.got.long
	thought.forget()
	if long < 1.2 or long > 90.0:
		_measured()
		return
	for i in 24:
		var there := _here() + Vector2.from_angle(_rng.randf() * TAU) * long
		if _world.ground.is_walkable(there) and not _world.ground.path(_here(), there).is_empty():
			doing = "measure_go"
			_go(there)
			return
	_no_luck("There isn't enough room to walk it.")


func _measured() -> void:
	var long: float = _try.got.long
	var name := Feelings.a(_try.about)
	_ways.judged("pace", _try.about, true)
	feelings.settle("try:" + _try.about, 0)
	cat.hop = 0.8
	var note := "I walked how long %s is. It took %d steps." % [name, roundi(long / 0.42)]
	if long < 1.2:
		note = "%s is %s long. That is less than one of me." % [Senses._first(name), "%d cm" % roundi(long * 100.0)]
	elif long > 90.0:
		note = "%s is %s long. I would have to walk until tomorrow." % [Senses._first(name), "%d m" % roundi(long) if long < 3000.0 else "%d km" % roundi(long / 1000.0)]
	feelings.feel("it found out how long %s is" % name, {"interest": 0.2, "joy": 0.12}, note)
	_try = null
	_rest()


## Somebody gave it something. It looks, and then it's quiet for a moment.
func _got_present(p: Dictionary) -> void:
	_with_you.got(p)
	var who := feelings.your_name()
	cat.hop = 1.0
	feelings.feel("you gave it something", {"joy": 0.3, "company": 0.25, "interest": 0.3, "you.warmth": 0.06, "you.trust": 0.03, "you.gratitude": 0.5}, "%s gave me \"%s\". For me. I'm keeping it." % [Senses._first(who), p.name])
	feelings.say("for me? thank you!|wow, thanks!", "surprise", 0.95)
	if p.has("text"):
		_world.read_words(p.text)
	if p.kind == "picture" and not p.flat.is_empty():
		_world.keep_find(p.flat, "%s gave me this." % Senses._first(who), 0.9)
	if not p.got.is_empty() and _presents.size() < 5:
		feelings._meet(p.name).interest = 0.7
		craze.strike(p.name, 0.45, "%s gave me %s" % [who, Feelings.a(p.name)])
		_presents.append(p)


## A note from some program of yours.
func _got_mail(name: String, words: String) -> void:
	_world.live.happened("mail", words if words != "" else name)
	if words == "" or not senses.ready_for("got mail", 60.0):
		return
	feelings.feel("something came in the mailbox", {"interest": 0.15, "company": 0.05}, "Something came in the mailbox: \"%s\"." % words.trim_suffix("."))
	for word in words.to_lower().replace(",", " ").replace(".", " ").split(" ", false):
		var about := Cards.named(word)
		if about != "":
			var s := feelings._meet(about)
			s.interest = minf(s.interest + 0.25, 1.0)


## This attempt came to nothing. What you gave it is not thrown away for that: it tries again later.
func _let_go_of_it() -> void:
	if _try and _try.way == "present" and not _try.present.is_empty():
		var p: Dictionary = _try.present
		p.goes = int(p.get("goes", 0)) + 1
		if p.goes < 5:
			_presents.append(p)
	_try = null


## Something it once tied to the world out there has moved.
func _something_happened(item: Dictionary, rule: int) -> void:
	if World.maker_of(item) != whose:
		return
	item.happened = int(item.get("happened", 0)) + 1
	var r: Dictionary = item.life[rule]
	var name := World.name_of(item)
	if item.has("waiting"):
		_ways.judged(item.waiting, name, true)
		item.erase("waiting")
		item.fondness = minf(item.fondness + 0.2, 1.0)
		if doing != "sleep":
			feelings.feel("it worked after all", {"pride": 0.25, "joy": 0.2, "interest": 0.1}, "It works! %s." % Senses._first(Life.describe(r, Feelings.the(name), _world.live)))
	elif doing != "sleep" and r.when == "event" and _here().distance_to(World.spot_of(item)) < 9.0 and senses.ready_for("it happened", 240.0):
		var what: String = _world.live.latest.get(r.of, "")
		feelings.feel("something far away moved %s" % Feelings.the(name), {"interest": 0.18, "company": 0.08}, "%s moved. %s%s. Far away, and I saw it here." % [Feelings.The(name), Senses._first(_world.live.name_of(r.of)), ": " + what if what != "" else ""])
		feelings.say("look, it happened again!|did you see that?", "idea", 0.6)


## Something it once let start over has gone on to the next thing it is.
func _it_became(item: Dictionary, was: String) -> void:
	if World.maker_of(item) != whose:
		return
	var name := World.name_of(item)
	var b: Dictionary = item.becomes
	item.happened = int(item.get("happened", 0)) + 1
	item.care = 1.0
	var grown: bool = b.stages[b.at] == b.own
	if item.has("waiting"):
		_ways.judged(item.waiting, b.whole.name, true)
		item.erase("waiting")
	if doing == "sleep":
		return
	if grown:
		item.fondness = minf(item.fondness + 0.15, 1.0)
	elif not senses.ready_for("something changed", 400.0):
		return
	feelings.feel("something became something else", {"joy": 0.2, "interest": 0.2, "calm": 0.08},
			("%s is done. It's %s now. It was in there the whole time." if grown else ("It's %s again. It starts from the front. %s doesn't mind." if int(b.at) == 0 else "%s isn't that anymore. It's %s now.")) % ([Feelings.a(name), Feelings.The(was)] if int(b.at) == 0 and not grown else [Feelings.The(was), Feelings.a(name)]))
	if _here().distance_to(World.spot_of(item)) < 14.0:
		cat.hop = 0.8
		feelings.say("hey, it changed!|oh, it looks different now!", "surprise", 0.7)


## Two things that belong together have found each other.
func _they_met(item: Dictionary, other: Dictionary) -> void:
	if World.maker_of(item) != whose or not item.has("bond"):
		return
	item.happened = int(item.get("happened", 0)) + 1
	var told := Senses._first(Bond.told(item.bond, Feelings.the(World.name_of(item))))
	if item.has("waiting"):
		_ways.judged(item.waiting, World.name_of(item), true)
		item.erase("waiting")
		item.fondness = minf(item.fondness + 0.2, 1.0)
		other.fondness = minf(other.fondness + 0.15, 1.0)
		if doing != "sleep":
			feelings.feel("two things found each other", {"joy": 0.28, "pride": 0.2, "interest": 0.15}, "They found each other. %s. Nobody told them how." % told)
	elif doing != "sleep" and _here().distance_to(World.spot_of(other)) < 10.0 and senses.ready_for("they met", 500.0):
		feelings.feel("it watched two things that belong together", {"calm": 0.12, "joy": 0.08, "company": 0.05}, "%s. I watched it from the side.|%s. They do that by themselves now." % [told, told])


## It knows who belongs with this one, and that one isn't here. That can be changed.
func misses(item: Dictionary) -> void:
	var who: String = item.bond["with"]
	_ways.done["bond|" + World.name_of(item)] = [false, Time.get_unix_time_from_system()]
	var known := Cards.named(who)
	if known == "" and Cards.can_make(who):
		known = who
	feelings.feel("somebody is missing", {"interest": 0.22, "company": -0.05}, "%s. It said so on the page. There's nobody like that here. %s" % [Senses._first(Bond.told(item.bond, Feelings.the(World.name_of(item)))), "I could make one." if known != "" else "I don't even know what one looks like."])
	if known != "":
		var s := feelings._meet(known)
		s.interest = maxf(s.interest, 0.85)
		_missing = known
	else: # it looks for one out there first. If nobody has one, it goes by the word
		_missing = who
		if _with_you.errand == "":
			_with_you.errand = who


# --- Looking after things -------------------------------------------------------------------

## What needs it most right now, or nothing.
func _neediest() -> Dictionary:
	var best := {}
	var most := 0.85
	var now := Pastime.now()
	for item in mine():
		if item.has("needs"):
			var late: float = (now - item.needs.last) / item.needs.every
			if late > most:
				most = late
				best = item
	return best


func _tended_it() -> void:
	var now := Pastime.now()
	if not _old.has("needs") or _world.by_id(int(_old.id)).is_empty():
		_rest()
		return
	var name := Feelings.the(World.name_of(_old))
	var was := Life.wellbeing(_old, now)
	_old.needs.last = now
	_old.care = minf(_old.care + 0.3, 1.0)
	_old.fondness = minf(_old.fondness + 0.06, 1.0)
	tended += 1
	var care: String = _old.needs.care
	var done: String = {"water": "watered", "feed": "fed", "wind up": "wound up", "stir": "stirred", "brush": "brushed", "trim": "trimmed", "polish": "polished", "turn over": "turned over", "keep company": "sat with"}[care]
	_world.life.touch(_old)
	if was < 0.45:
		feelings.feel("it had forgotten %s" % name, {"joy": -0.12, "calm": -0.05, "pride": -0.06}, "I forgot to %s %s. It looked small. I said sorry." % [care, name])
	else:
		feelings.feel("it looked after %s" % name, {"calm": 0.14, "joy": 0.08, "company": 0.05}, "I %s %s.|%s needed me. I %s it." % [done, name, Senses._first(name), done] if senses.ready_for("wrote about caring", 400.0) else "")
	_rest()


# --- Keeping order -------------------------------------------------------------------------

func _wants_a_map() -> bool:
	return _order.my_parts().size() >= 4 and _rng.randf() < 0.12 and not mine().slice(-25).any(func(i: Dictionary) -> bool: return i.has("map"))


## Whatever bothers it most. The ground is the raccoon's business.
func _plan_arranging() -> void:
	_hold = {}
	var order := _order
	var unloved := _least_loved()
	if not unloved.is_empty():
		_hold = {"item": unloved}
		doing = "apart_go"
		_go(_in_front_of(unloved))
		return
	for item in order.clear_empty():
		_world.forget(item) # the last of a place that has moved on
	_looking = []
	var stray := order.stray()
	if not stray.is_empty():
		_looking = [stray]
		_hold = {"item": stray}
		doing = "look_go"
		_go(_in_front_of(stray))
		return
	if not _look_over(order.to_look_over()):
		_rest()


## Goes to one of its places to see whether everything stands right. False if there's nothing to compare.
func _look_over(p: Dictionary) -> bool:
	if p.is_empty() or p.kind != "things":
		return false
	_looking = _order.members(p)
	if _looking.size() < 2:
		return false
	p.looked = feelings.age
	_looking.shuffle()
	_looking = _looking.slice(0, 6)
	doing = "look_go"
	_go(_world.ground.nearest_free(Order.door(p)))
	return true


## It stands back and lets its eyes go from one thing to the next.
func _start_looking() -> void:
	_find = {}
	_hold = {}
	_be("look", 1.0)


func _look_at_next() -> void:
	if not _looking.is_empty():
		var item: Dictionary = _looking.pop_back()
		_hold = {"item": item}
		if not _world.by_id(int(item.id)).is_empty():
			var better := _order.improve(item, _not_on(), _rng)
			if not better.is_empty() and better.gain > _find.get("gain", 0.0):
				_find = better
				_find.item = item
		_be("look", _rng.randf_range(1.2, 2.6))
		return
	var bother: float = _find.get("gain", 0.0)
	_order.mess = clampf(bother, 0.0, 1.0)
	if bother < 0.18 - 0.1 * feelings.who.tidy - (0.1 if _world.strain.is_full else 0.0):
		feelings.feel("everything was in its place", {"calm": 0.1 + 0.08 * feelings.who.tidy, "pride": 0.06})
		_hold = {}
		_rest()
		return
	var item: Dictionary = _find.item
	if bother > 0.5 and feelings.who.tidy > 0.0:
		feelings.feel("%s was in the wrong place" % Feelings.the(World.name_of(item)), {"calm": -0.12 * (1.0 + feelings.who.tidy)})
	_hold = {"item": item, "to": _find, "from": World.place_of(item), "swapped": false}
	doing = "lift_go"
	_go(_in_front_of(item))


func _lift() -> void:
	if _world.by_id(int(_hold.item.id)).is_empty() or _hold.item.has("lifted"): # someone else was quicker
		_hold = {}
		_rest()
		return
	_hold.item.lifted = true
	_hold.node = _world.lift(_hold.item)
	_company.picked_up()
	_be("lift", 1.6)


func _carry() -> void:
	doing = "carry"
	var item: Dictionary = _hold.item
	var size := World.size_of(item)
	var to: Vector2 = _hold.to.at
	_go(_world.ground.nearest_free(to + Vector2(0, -1).rotated(-int(_hold.to.turn) * PI * 0.5) * (maxf(size.x, size.y) * 0.5 + 1.2)))


func _set_down() -> void:
	var item: Dictionary = _hold.item
	var there := item.duplicate()
	there.turn = int(_hold.to.turn)
	var size := World.size_of(there)
	var spot := Rect2(_hold.to.at - size * 0.5, size)
	if _others().any(func(p: Vector2) -> bool: return spot.grow(0.35).has_point(p)):
		_timer = 0.5 # someone's standing there
		return
	if not _hold.to.has("on") and not _world.ground.is_free(spot, Ground.GAP if _hold.get("how", "") == "asked" else 0.0) and not _hold.swapped:
		_hold.to = _hold.from
		_hold.stayed = true # it goes back to where it was, and still belongs to whoever had it
	_world.put_down(item, _hold.node, _hold.to)
	_hold.erase("node")
	item.erase("lifted")
	moved += 1
	cat.hop = 0.6
	doing = "step_back"
	var out := (_here() - spot.get_center()).normalized()
	_go(_world.ground.nearest_free(_here() + out * 2.0))


func _is_it_better() -> void:
	if _hold.get("how", "") == "given":
		sharing.put_away()
		return
	if _hold.get("how", "") == "asked":
		deeds.stands_there()
		return
	if _hold.has("how"):
		_company.put_down()
		return
	var item: Dictionary = _hold.item
	var name := World.name_of(item)
	var delight := _rng.randfn(0.35, 0.4) + 0.3 * float(_hold.to.get("gain", 0.0))
	if delight < 0.0 and not _hold.swapped and _hold.from.part >= 0:
		_order.learn(item, delight)
		feelings.feel("it looked better before", {"calm": -0.06, "interest": 0.05}, "No. %s was better where it was." % Feelings.The(name))
		_hold.to = _hold.from
		_hold.swapped = true
		_lift()
		return
	if _hold.swapped:
		feelings.feel("it put %s back" % Feelings.the(name), {"calm": 0.1})
	else:
		_order.learn(item, delight)
		item.care = minf(item.care + 0.2, 1.0)
		item.fondness = minf(item.fondness + 0.05, 1.0)
		if _hold.to.get("why", "") != "":
			item.here = _hold.to.why
		if _hold.to.get("new", false):
			var fresh := _order.part(_hold.to.part)
			feelings.write("%s has a place of its own now. I'll call it \"%s\"." % [Feelings.The(name), fresh.name])
		else:
			feelings.write("I moved %s. %s" % [Feelings.the(name), _hold.to.get("why", "")])
		feelings.feel("%s sits better now" % Feelings.the(name), {"calm": 0.14 + 0.06 * feelings.who.tidy, "pride": 0.12, "joy": 0.06})
	_update_name(_order.part(int(_hold.from.part)))
	_update_name(_order.part(int(item.part)))
	_hold = {}
	_rest()


## Its parts are called after what is in them, and the signs keep up.
func _update_name(p: Dictionary) -> void:
	if p.is_empty():
		return
	var before: String = p.name
	if _order.rename(p) and before != "":
		if _order.members(p).size() > 2:
			feelings.write("It isn't \"%s\" anymore. It's \"%s\"." % [before, p.name])
	for sign in _order.furnishings(p, "sign"):
		if sign.get("text") != p.name:
			sign.text = p.name
			_world.tiles.refresh(sign)


func _after_adding(item: Dictionary) -> void:
	_imagining.finished(item)
	_with_you.finished(item)
	_made_room = maxi(_made_room - 1, 0)
	var order := _order
	if item.has("recipe") and not item.has("map") and not item.has("law"):
		if not item.has("born"):
			item.born = _world.feelings.age
		if _rng.randf() < 0.5 + 0.4 * float(item.get("score", 0.5)): # what came out well gets a name of its own
			Naming.name_it(item, self)
	var p := order.part(int(item.get("part", -1)))
	if p.is_empty() or item.type == "furniture" or item.has("map"):
		return
	order.learn(item, float(item.get("score", 0.5)) - 0.4)
	_update_name(p)
	# A place with nearly everything in it makes it want the rest.
	var missing := order.missing(p)
	if missing.size() in [1, 2] and missing[0] != "-":
		var name: String = missing[_rng.randi() % missing.size()]
		var s: Dictionary = feelings._meet(name)
		s.interest = minf(s.interest + 0.3, 1.0)
		s.wanted = p.name
	elif missing.is_empty() and not p.has("complete"):
		p.complete = true
		feelings.feel("%s has everything now" % p.name, {"pride": 0.4, "joy": 0.35}, "\"%s\" has everything in it now. I counted twice." % p.name)
		feelings.say("that's all of them! done!", "happy", 0.95)


## Something old it wouldn't miss. Nothing, unless it's time for that.
func _least_loved() -> Dictionary:
	var full := _world.strain.is_full
	var all := mine()
	if all.size() < 12 or (not full and (all.size() < 40 or _rng.randf() > 0.2)) or (full and _rng.randf() < 0.5) or _made_room > 1:
		return {}
	var best := {}
	var top := 0.32 if not full else INF
	for i in range(0, all.size() - 6):
		var item := all[i]
		if item.has("making"):
			continue
		if item.type == "furniture":
			continue
		var worth: float = item.fondness + 0.4 * item.care + (0.3 if item.has("map") else 0.0) - (0.25 if item.has("unfinished") else 0.0) + _rng.randf() * 0.1
		if worth < top:
			top = worth
			best = item
	return best


func _start_taking_apart() -> void:
	_hold.left = 1.0
	_be("apart", 2.0)


func _take_apart() -> void:
	var item: Dictionary = _hold.item
	_hold.left -= 0.025
	var node := _world.tiles.node_of(item)
	if node is VoxelPiece:
		node.place(int(node.design.order.size() * maxf(_hold.left, 0.0)))
	elif node:
		node.scale = Vector3.ONE * maxf(_hold.left, 0.02)
	if _hold.left > 0.0:
		_timer = 0.12
		return
	var name := World.name_of(item)
	_world.keep_in_mind(item)
	_world.forget(item)
	taken_apart += 1
	_made_room += 1
	feelings.feel("it took %s apart" % Feelings.the(name), {"calm": 0.12, "interest": 0.12, "joy": -0.04},
			"I took %s apart. I kept the good cubes.|%s is gone now. There's room again.|I didn't need %s anymore. I'll remember it." % [Feelings.the(name), Feelings.The(name), Feelings.the(name)])
	_update_name(_order.part(int(item.get("part", -1))))
	_hold = {}
	_rest()


## New colors for something it had gone off.
func _repaint(item: Dictionary) -> void:
	var names := SoftThing.FAMILIES.keys()
	item.colors = SoftThing.family_colors(names[_rng.randi() % names.size()], names[_rng.randi() % names.size()]).map(func(c: Color) -> String: return c.to_html(false))
	item.fondness = clampf(item.fondness + _rng.randf_range(0.05, 0.4), 0.0, 1.0)
	item.care = 1.0
	_world.tiles.refresh(item)
	cat.hop = 0.8
	var name := World.name_of(item)
	feelings.feel("it gave %s new colors" % Feelings.the(name), {"interest": 0.15, "joy": 0.12}, "I gave %s new colors. Now I can look at it again.|%s was the wrong color all along." % [Feelings.the(name), Feelings.The(name)])


# --- Playing and wondering ------------------------------------------------------------------

func _plan_play() -> void:
	# In its yard, once it has one. Before that, wherever there is room.
	var middle := Vector2.INF
	var yard := {}
	for p in _order.my_parts():
		if p.kind == "yard":
			yard = p
	if yard.is_empty() and experiments >= 3:
		yard = _order.start_yard(_rng)
		if not yard.is_empty():
			feelings.feel("it made room to play", {"joy": 0.15, "interest": 0.1}, "I need a place where falling over is allowed. It's called \"%s\"." % yard.name)
	if not yard.is_empty():
		middle = Order.area(yard).get_center()
	var avoid := _others()
	var o := _world.other_of(whose)
	if o and o._play:
		avoid.append(_flat(o._play.middle()))
	for size: float in [6.0, 5.0]:
		if not middle.is_finite():
			middle = _world.ground.find_plot(Vector2.ONE * size, _here(), avoid, _rng)
	if not middle.is_finite():
		thought.forget()
		_rest()
		return
	var turn := World.turn_toward(middle, Vector2(0.1, 0.0)) # away from the crowd
	var away := Vector2(0, -1).rotated(-turn * PI * 0.5)
	var stand := (middle - away * 2.5).snappedf(Ground.CELL)
	var idea: Array = _idea.try
	_last_kind = idea[0]
	_play = Play.new()
	_play.pretend = not with_pictures
	_play.position = Vector3(stand.x, 0, stand.y)
	_play.rotation.y = turn * PI * 0.5
	_world.add_child(_play)
	_play.setup(_rng, idea[0], _one_of_mine(idea[0].trim_prefix(Play.THING)).get("recipe", Cards.recipe(idea[0].trim_prefix(Play.THING))) if Play.is_a_thing(idea[0]) else {})
	if Play.is_a_thing(idea[0]):
		_play.stuff = _one_of_mine(idea[0].trim_prefix(Play.THING)).get("stuff", {})
	_play.step = idea[1]
	_round = 0
	_gone_wrong = 0
	_count = 0
	doing = "play_go"
	_go(stand)


func _set_up_play() -> void:
	if doing == "play_go":
		_play.arrange(_play.step)
	if not _play.is_arranged():
		_be("play_wait", 0.3)
		return
	_play.let_go()
	cat.wonder = 1.0
	_be("wonder", _rng.randf_range(3.0, 5.5))


func _poke() -> void:
	cat.wonder = 0.0
	if _play.is_disturbed() and _around_player(4.0):
		# You knocked it over! It looks at you for a moment, then sets it up again.
		_gone_wrong += 1
		var who := Senses._first(feelings.your_name())
		if _gone_wrong == 1 and feelings.who.playful + feelings.you.trust + feelings.now.joy > 0.3:
			feelings.feel("you knocked its toys over, and it was funny", {"joy": 0.3, "interest": 0.2, "you.warmth": 0.05}, who + " knocked it all over! That was my job.")
			feelings.say("haha! do it again!|haha, i wanted to do that!", "happy", 0.85)
		else:
			feelings.feel("you knocked its toys over", {"calm": -0.3, "you.hurt": 0.05}, who + " knocked it over before I could try.")
			sharing._gets_mad(0.4, "my game")
			feelings.say("hey. i was using that.|why did you do that?", "angry", 0.95)
		if _gone_wrong > 2:
			_end_play()
			return
		_play.arrange(_play.step)
		_be("play_wait", 3.0)
		return
	cat.paw = 1.0
	_be("poke", 0.35)


func _let_happen() -> void:
	_play.poke()
	_be("watch", 0.6)


func _see_what_happened() -> void:
	cat.paw = 0.0
	if not _play.has_settled():
		_timer = 0.2
		return
	experiments += 1
	_played = feelings.age
	_days.enjoyed("play:" + _play.kind.get_slice(":", 0), 0.45 + 0.4 * _surprise + 0.2 * feelings.now.joy, feelings)
	_round += 1
	_surprise = Play.learn(_known, _play.kind, _play.step, _play.outcome())
	var answer := feelings.settle(_play.kind, _play.step)
	var happened := Play.describe(_play.kind, _play.step, _play.outcome())
	if _surprise > 0.35:
		cat.hop = 1.0 # it didn't expect that at all
		feelings.say("whoa, what was that?|wait, what?|why did it do that?", "surprise", 0.35 + 0.6 * _surprise)
		feelings.feel("%s, which it didn't expect" % happened, {"interest": 0.45, "joy": 0.18, "calm": -0.05}, "%s! I didn't expect that.|%s! Why did it do that?|%s. I was so sure it wouldn't." % [Senses._first(happened), Senses._first(happened), Senses._first(happened)])
		var next := clampi(_play.step + (1 if _rng.randf() < 0.5 else -1), 0, Play.STEPS - 1)
		if next != _play.step:
			feelings.ask(Play.question(_play.kind, next), _play.kind, next)
	else:
		feelings.feel("%s, as it thought" % happened, {"interest": -0.06, "pride": 0.08})
		if not answer.is_empty():
			feelings.write("Now I know: %s." % (happened.left(1).to_lower() + happened.substr(1)))
	if Play.is_a_thing(_play.kind):
		_learn_about_mine(_play.kind.trim_prefix(Play.THING), _play.step, _play.outcome() > 0.45, happened)
	_be("react", _rng.randf_range(1.5, 3.0) + _surprise * 3.0)


## What a small copy did, the big one may do from now on, if it isn't doing anything yet.
func _learn_about_mine(name: String, step: int, yes: bool, happened: String) -> void:
	var item := _one_of_mine(name)
	var does: String = (["sway", "turn", "shake", "", "float"] if yes else ["", "", "bounce", "", ""])[step]
	if item.is_empty() or does == "" or item.has("life") or item.has("law") or item.has("voice"):
		return
	item.life = [{"when": "touch", "do": does, "because": "I tried it with a small one. %s." % Senses._first(happened)}]
	_world.life.changed(item)
	feelings.feel("it found out what %s does" % Feelings.the(name), {"pride": 0.12, "interest": 0.1})
	feelings.write("%s. So the big one should do that too, when somebody touches it." % Senses._first(happened))


func _what_next() -> void:
	var again := _surprise > 0.3
	if _round >= 5 or (not again and _round >= 2 and _rng.randf() < 0.5):
		_end_play()
		return
	# Surprised: often the very same thing again, to see if it was a fluke. Otherwise it changes something.
	var next := _play.step
	if not again or _rng.randf() < 0.55:
		next = Play.most_curious(_known, _rng, "", _play.kind)[1]
	_play.arrange(next)
	_be("play_wait", 0.5)


func _end_play() -> void:
	cat.wonder = 0.0
	cat.paw = 0.0
	_play.pack_up()
	_be("tidy", 0.3)


func _tidy() -> void:
	if not _play.is_arranged():
		_timer = 0.3
		return
	_play.queue_free()
	_play = null
	thought.forget()
	_rest()


## Somewhere worth performing: beside something of the same kind, or by the computer.
func _stage() -> Vector2:
	for i in range(_world.items.size() - 1, maxi(_world.items.size() - 30, -1), -1):
		if World.name_of(_world.items[i]) == acting_as:
			return _in_front_of(_world.items[i])
	return Vector2(2.0, 5.0)


# --- Acting --------------------------------------------------------------------------------

## Pretends to be something it recently made or drew.
func _start_act() -> void:
	acting_as = _idea.name
	_act = Cards.act_of(acting_as)
	_play_on = _idea.get("play", {})
	_scene = -1
	_act_time = 0.0
	doing = "act_go"
	_go(_world.ground.random_place(_stage(), 3.0, _rng))


func _act_out(delta: float) -> void:
	_act_time += delta
	if not _play_on.is_empty() and mini(int(_act_time / Show.SCENE), _play_on.scenes.size() - 1) != _scene:
		_scene = mini(int(_act_time / Show.SCENE), _play_on.scenes.size() - 1)
		acting_as = _play_on.scenes[_scene].as
		_act = Acting.made_of([_play_on.scenes[_scene].do], acting_as.hash())
		_think_of([_shape(Cards.recipe(acting_as))]) # so that you know who it is now
		cat.hop = maxf(cat.hop, 0.4)
	cat.pose = Acting.pose(_act, _act_time)
	cat.paw = Acting.paw(_act, _act_time)
	var turn: float = _act.get("turn", 0.0) + _act.get("weave", 0.0) * cos(_act_time * 1.7)
	var speed: float = _act.get("speed", 0.0)
	# Stay out of things: look ahead, and steer away or stop.
	var ahead := -Vector3(cat.basis.z.x, 0, cat.basis.z.z).normalized()
	if speed > 0.0:
		if not _world.ground.is_walkable(_here() + _flat(ahead) * 0.8) or _here().distance_to(_flat(_player.position) - _flat(ahead)) < 1.3 \
				or _world.other_of(whose) and _world.other_of(whose)._here().distance_to(_here() + _flat(ahead) * 0.7) < 0.7:
			speed = 0.0
			turn = 1.1
	var way := ahead * speed
	if _act.has("moves"): # sideways, too
		way = cat.basis.x.normalized() * (Moves.at(_act.moves, _act_time + 0.1).x - Moves.at(_act.moves, _act_time).x) * 5.0
	_velocity = _velocity.lerp(way, 1.0 - exp((-4.0 if not _act.has("moves") else -12.0) * delta))
	if not _world.ground.is_walkable(_here() + _flat(_velocity) * delta * 2.0):
		_velocity = Vector3.ZERO
	cat.rotation.y += turn * delta


func _stop_acting() -> void:
	performances += 1
	_acted = feelings.age
	var play: Dictionary = _play_on
	_play_on = {}
	if not play.is_empty():
		_end_of_the_play(play)
		return
	_days.enjoyed("act:" + acting_as, 0.4 + 0.3 * feelings.now.joy + 0.2 * feelings.who.playful + _rng.randfn(0.0, 0.15), feelings)
	thought.forget()
	var name := acting_as
	var watched := senses.sees and senses.distance < 8.0
	feelings.feel("it pretended to be %s" % Feelings.a(name), {"joy": 0.25, "interest": 0.1, "pride": 0.15 if watched else 0.0},
			("I moved exactly like %s on that page.%s" if _act.has("moves") else "I was %s for a while.%s") % [Feelings.a(name), " %s saw." % Senses._first(feelings.your_name()) if watched else ""])
	_take_a_bow()


func _end_of_the_play(play: Dictionary) -> void:
	thought.forget()
	var watched := senses.sees and senses.distance < 10.0
	var first: bool = _imagining.plays.get(play.title, {"times": 0}).times == 0
	feelings.feel("it played \"%s\"" % play.title, {"joy": 0.3, "interest": 0.12, "pride": 0.25 if watched else 0.1},
			("I did a play: \"%s\". I was %s.%s" % [play.title, Show.cast(play), " %s saw it." % Senses._first(feelings.your_name()) if watched else ""]) if first or watched else "")
	_imagining.played(play.title, watched)
	_take_a_bow()


func _take_a_bow() -> void:
	cat.pose = Vector4.ZERO
	cat.paw = 0.0
	cat.hop = 1.0
	acting_as = ""
	_rest()


# --- Walking -------------------------------------------------------------------------------

func _here() -> Vector2:
	return _flat(cat.position)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _go(to: Vector2) -> void:
	_world.halls.walked(_here(), to)
	_goal = to
	_tries = 0
	_rounds = 0
	gait.sets_out(to)
	_start_walk()


## Something was put down since it set out. If that's in its way, it looks for another one.
func _mind_the_new_things() -> void:
	if _changes == _world.ground.changes:
		return
	_changes = _world.ground.changes
	if _world.ground.is_walkable(_here()):
		var free := true
		var from := _here()
		for p in _route:
			free = free and _world.ground.is_straight(from, p)
			from = p
		if free:
			return
	var other := architect.riding.way(_world.ground.path(_here(), _goal), _here(), _goal)
	if not other.is_empty():
		_route = other


func _start_walk(around := Vector2.INF) -> void:
	_changes = _world.ground.changes
	_route = architect.riding.way(_world.ground.path(_here(), _goal, around), _here(), _goal)
	_walking = true
	_waited = 0.0
	_check_timer = 0.0
	_check_from = _here()
	_timer = 0.0
	if _route.is_empty():
		_try_again()


func _walk(delta: float) -> void:
	if _blocked > 0.0:
		_velocity = Vector3.ZERO
		cat.speed = 0.0
		_blocked -= delta
		if _blocked <= 0.0:
			_tries = 0
			_start_walk()
		return
	_mind_the_new_things()
	while _route.size() > 1 and _here().distance_to(_route[0]) < 0.4:
		_route.remove_at(0)
	if _route.is_empty() or (_route.size() == 1 and _here().distance_to(_route[0]) < 0.2):
		_walking = false
		return
	var at_least := architect.riding.against(_route)
	var way := _route[0] - _here()
	var blocker := _in_front(way)
	if blocker.is_finite():
		# You're in its way: it stops and looks at you, then walks around.
		_velocity = _velocity.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
		_waited += delta
		if _waited > 2.0:
			_try_again(blocker)
	else:
		# It turns first and mostly walks the way it faces, so it never slides sideways.
		_waited = maxf(_waited - delta, 0.0)
		var quick := maxf(gait.goes(delta, _route), at_least)
		var facing := atan2(-way.x, -way.y)
		cat.rotation.y = lerp_angle(cat.rotation.y, facing, 1.0 - exp(-(4.0 + 1.6 * (quick / SPEED - 1.0)) * hurry * delta))
		var ahead := -cat.basis.z
		var dir := Vector3(way.x, 0, way.y).normalized()
		_velocity = _velocity.lerp(dir * quick * maxf(ahead.dot(dir), 0.0) ** 2.0, 1.0 - exp(-(5.0 + 2.0 * float(gait.is_fast())) * delta))
	var was := cat.position
	cat.position += _velocity * delta
	if gait.is_fast() and not _world.ground.is_walkable(_here()) and _world.ground.is_walkable(_flat(was)): # nobody runs through a wall
		cat.position = was
		_velocity *= 0.2
		gait.bumps()
	_squeeze_past(delta)
	var o := _world.other_of(whose)
	if o and not o.in_bed and doing != "game" and absf(o.cat.level - cat.level) < 0.8:
		var now := _here().distance_to(o._here())
		if now < 1.1 and _route.size() == 1 and not o._walking and o._here().distance_to(_goal) < 0.95 and _here().distance_to(_goal) < 1.3:
			_near += delta
			if _near > 1.0: # the other one stands right where it wants to be. This is close enough
				_near = 0.0
				_held = 0.0
				_walking = false
				return
		if now > 1.0:
			_held = maxf(_held - delta, 0.0)
			_near = 0.0
		elif now < 0.6 and now < _flat(was).distance_to(o._here()): # no room to lean aside: then not another step that way
			_held += delta
			if _held < 3.0:
				cat.position = Vector3(was.x, cat.position.y, was.z)
				_velocity *= 0.5
			elif _held < 3.5 and not o._walking and Company.IDLE.has(o.doing): # it asks the other one to move over
				_held = 3.5
				o.doing = "wander"
				o._go(_world.ground.nearest_free(_here() + (o._here() - _here()).normalized().rotated(1.2) * 2.6))
			elif _held > 8.0: # it got past by now
				_held = 0.0
	_shoulder_past(delta)
	cat.speed = _velocity.length()
	_check_timer += delta
	if _check_timer > 4.0:
		if _here().distance_to(_check_from) < 0.3 and _waited <= 0.0:
			_try_again()
		_check_timer = 0.0
		_check_from = _here()


## Standing around for no reason, right where the other one is? Then it moves over a bit.
func _step_aside() -> void:
	var o := _world.other_of(whose)
	if o == null or _walking or doing != "rest" or o.in_bed or in_bed:
		return
	var off := _here() - o._here()
	if off.length() < 0.85:
		doing = "wander"
		_go(_world.ground.nearest_free(o._here() + (off.normalized() if off.length() > 0.05 else Vector2.RIGHT) * 1.5))


## It has waited twice. Now it does what cats do: it walks on and pushes you aside with its shoulder, softly.
func _shoulder_past(delta: float) -> void:
	if _tries < 2 or _player.seated:
		return
	var off := _flat(_player.position) - _here()
	if off.length() > 1.0 or off.length() < 0.01:
		return
	var step := off.normalized() * minf(1.6 * delta, 1.0 - off.length())
	for turned: float in [0.0, 1.0, -1.0]:
		var to := _flat(_player.position) + step.rotated(turned)
		if _world.ground.is_walkable(to):
			_player.position += Vector3(to.x - _player.position.x, 0, to.y - _player.position.z)
			return


## Two that pass each other lean aside a little. They never walk through one another.
func _squeeze_past(delta: float) -> void:
	var o := _world.other_of(whose)
	if o == null or o.in_bed:
		return
	var off := _here() - o._here()
	if off.length() > 0.95:
		return
	var step := (off.normalized() if off.length() > 0.01 else Vector2.RIGHT) * (0.95 - off.length()) * minf(6.0 * delta, 1.0)
	for turned: float in [0.0, 0.9, -0.9]:
		var to := _here() + step.rotated(turned)
		if _world.ground.is_walkable(to):
			cat.position = Vector3(to.x, cat.position.y, to.y)
			return


## A side of the computer where nobody is.
func _free_side() -> int:
	var side := _rng.randi() % 4
	var o := _world.other_of(whose)
	for i in 4:
		var at := _flat(_world.computer.seat(side, 3.5).origin)
		if not _world.web.at_side(side) and (o == null or (o._here().distance_to(at) > 1.5 and not (o.doing == "tap_go" and o._seat == side))) and _flat(_player.position).distance_to(at) > 1.5:
			break
		side = (side + 1) % 4
	return side


## Who stands where it wants to walk, if anyone.
func _in_front(way: Vector2) -> Vector2:
	if doing == "game": # nobody is polite in a game
		return Vector2.INF
	var to := _flat(_player.position) - _here()
	if (_tries < 2 or _player.seated) and to.length() < 1.5 and to.normalized().dot(way.normalized()) > 0.3:
		return _flat(_player.position)
	var o := _world.other_of(whose)
	# When both are walking, the cat goes first. It doesn't notice such things.
	if o and _tries < 2 and not (whose == "cat" and o._walking): # after being polite twice, it squeezes past
		to = o._here() - _here()
		if to.length() < 1.3 and to.normalized().dot(way.normalized()) > (0.4 if to.length() > 0.9 else 0.0) and o._here().distance_to(_goal) > 0.9:
			return o._here()
	return Vector2.INF


func _try_again(around := Vector2.INF) -> void:
	_tries += 1
	if _tries <= PATIENCE:
		_route = _world.ground.path(_here(), _goal, around)
		_waited = 0.0
		if not _route.is_empty():
			return
	_walking = false
	if not _world.ground.is_walkable(_here()):
		var free := _world.ground.nearest_free(_here())
		cat.position = Vector3(free.x, 0, free.y)
		rescues += 1
	elif _rounds == 0 or _rounds > 6: # built in? It squeezes out
		var corner := _world.ground.pocket(_here())
		if not corner.is_empty():
			var out := _world.ground.way_out(_here(), corner)
			if out.is_finite():
				cat.position = Vector3(out.x, cat.position.y, out.y)
				squeezed += 1
	if doing == "wander" or doing == "rest" or doing == "avoid":
		_rest()
	elif _others().any(func(p: Vector2) -> bool: return _here().distance_to(p) < 2.0):
		_rounds += 1
		if _rounds > 6 and not job.is_empty() and doing in ["go", "move", "pace"]:
			_put_it_off() # whoever it is has settled there
			return
		if _rounds > 6:
			_give_up()
			return
		if doing in ["go", "move"] and job.type != "drawing": # from another side, then
			_goal = _side(_rounds % 4)
		_walking = true # you're standing in the only way; it waits, then looks for a path again
		_blocked = 2.0
	else:
		_give_up()


func _around_player(reach := 2.0) -> bool:
	return _here().distance_to(_flat(_player.position)) < reach


# --- Showing -------------------------------------------------------------------------------

func _show(delta: float) -> void:
	cat.tint = _look.tint
	cat.droop = _look.droop
	cat.spring = _look.spring
	cat.eyes = _look.eyes
	if cat is Raccoon:
		cat.hat = Architect.HATS.has(doing)
		# His paws are never still, and his nose goes first.
		cat.rub = 1.0 if not _walking and (doing in ["admire", "meet", "consider"] or (doing in ["ponder", "rest"] and fposmod(feelings.age, 17.0) < 6.0)) else 0.0
		cat.sniff = 1.0 if doing in ["peek", "check"] or (doing in ["revisit", "look"] and fposmod(feelings.age, 7.0) < 3.0) or (doing == "wander" and fposmod(feelings.age, 9.0) < 4.0) else 0.0
	cat.vivid = move_toward(cat.vivid, _look.vivid, delta * 0.15)
	if doing == "ponder":
		# A loose cloud of pixels while it's looking, which settles into the idea it lands on.
		if _decided:
			thought.clarity = move_toward(thought.clarity, 1.0, delta * 1.3)
		else:
			thought.clarity = move_toward(thought.clarity, 0.4, delta * pace * 0.05)
	elif doing != "sleep":
		thought.clarity = move_toward(thought.clarity, 0.8, delta * 0.1)
	else:
		thought.clarity = move_toward(thought.clarity, 0.4, delta * 0.05)
	thought.vivid = 0.35 if doing == "sleep" else 0.75
	thought.follow(cat.position + Vector3(0, 2.0 if in_bed or doing == "sleep" else 2.85, 0) - Vector3(cat.basis.z.x, 0, cat.basis.z.z) * 0.55, _world.viewer(), delta)
	# Words start over its head, or over the thought if there is one.
	var over := 1.95 if in_bed or doing == "sleep" else lerpf(2.65, 3.05, smoothstep(2.5, 5.0, senses.distance))
	_words_up = lerpf(_words_up, over + (0.6 if thought.showing else 0.0), 1.0 - exp(-3.0 * delta))
	words.place = cat.position + Vector3(0, _words_up, 0) - Vector3(cat.basis.z.x, 0, cat.basis.z.z) * 0.5
	words.advance(_world.watched_from if _world.watched_from.is_finite() else _player.position + Vector3(0, 1.5, 0), delta)
	if _carried:
		_carried.visible = _flight > 0.0 or (doing == "draw" and _timer <= 0.0 and _node != null)
		if _flight > 0.0:
			var t := smoothstep(0.0, 1.0, 1.0 - _flight)
			_carried.position = _from.lerp(_to, t) + Vector3(0, sin(t * PI) * 0.7, 0)
			_carried.rotation.y = t * 3.0
			_carried.scale = Vector3.ONE
		elif _carried.visible:
			_carried.position = _node.global_transform * _node.pen
			_carried.set_color(_node.pen_color)
			_carried.scale = Vector3.ONE * 0.6
	if _site and job.get("type") == "piece" and doing in ["imagine", "work", "move", "go"]:
		var clear := clampf(1.0 - _timer / 6.0, 0.0, 1.0) if doing == "imagine" else (1.0 if job.placed > 0 or doing == "work" else 0.0)
		_site.show_ghost(_node, clear)
	if _hold.has("node") and doing in ["lift", "carry", "bring_go", "hand_over"]:
		# Held up over its head, so it fits past everything.
		var up: float = 0.0 if _hold.item.type == "piece" else 1.2
		var over_it := cat.position + Vector3(0, 2.25 + up + sin(feelings.age * 2.0) * 0.06, 0)
		if doing == "hand_over": # held out to you
			over_it = cat.position + (_player.position - cat.position).limit_length(0.75) + Vector3(0, 0.95 + sin(feelings.age * 2.0) * 0.04, 0)
		if _hold.get("how", "") == "for you": # small enough for your hand
			var s := Stacking.size_of(_hold.item)
			var small := minf(0.6 / maxf(s.x, maxf(s.y, s.z)), 1.0)
			_hold.node.scale = _hold.node.scale.lerp(Vector3.ONE * small, 1.0 - exp(-4.0 * delta))
		_hold.node.position = _hold.node.position.lerp(over_it, 1.0 - exp(-3.0 * delta))
		_hold.node.rotation.y = lerp_angle(_hold.node.rotation.y, cat.rotation.y, 1.0 - exp(-1.5 * delta))
	if doing == "hang" and _node:
		var beside := cat.global_transform * Vector3(0, 1.9, -1.6)
		_node.global_position = _node.global_position.lerp(beside, 0.06)
		_node.rotation.y = lerp_angle(_node.rotation.y, cat.rotation.y + PI, 0.06)

	var look := Vector3.INF
	if _flight > 0.0:
		look = _carried.position
	elif _play and not _walking:
		look = _play.busy_spot()
		if not look.is_finite():
			look = _play.middle()
		if doing == "play_wait" and _gone_wrong > 0 and _timer > 0.5:
			look = _player.position + Vector3(0, 1.5, 0)
		cat.rotation.y = lerp_angle(cat.rotation.y, _play.rotation.y, 0.06)
	elif doing == "ponder":
		look = thought.global_position
	elif doing == "visit":
		# It came to sit near you, not to look at you. One good look, then its own thoughts.
		look = _player.position + Vector3(0, 1.5, 0) if thought.showing and thought.clarity < 0.6 else cat.position + Vector3(_side_look.x, 1.2, _side_look.y)
	elif doing in ["tap", "tap_up"]:
		look = _world.computer.face_of(_seat)
	elif doing == "look" and not _hold.is_empty():
		look = Vector3(_hold.item.at[0], 0.9, _hold.item.at[1])
	elif doing in ["consider", "apart"] and not _hold.is_empty():
		look = Vector3(_hold.item.at[0], 1.0, _hold.item.at[1])
	elif doing in ["revisit", "give", "check", "tend", "past"] and not _old.is_empty():
		look = Vector3(_old.at[0], 1.1, _old.at[1])
	elif Company.STATES.has(doing):
		look = _company.look_at()
	elif WithYou.STATES.has(doing):
		look = _with_you.look_at()
	elif Counting.STATES.has(doing):
		look = counting.look_at()
	elif Architect.STATES.has(doing):
		look = architect.look_at()
	elif Settling.STATES.has(doing):
		look = _settling.look_at()
	elif doing == "admire" and job.get("score", 0.0) > 0.58 and senses.sees and senses.distance < 8.0 and _timer > 2.0 and _timer < 3.6:
		look = _player.position + Vector3(0, 1.5, 0) # one quick look: did you see that?
	elif doing == "act" and _act.get("stare", false):
		look = _player.position + Vector3(0, 1.5, 0)
	elif doing == "draw" and _node:
		look = _node.global_transform * _node.pen
	elif doing in ["imagine", "work", "admire"] and _node:
		look = _node.global_position + Vector3(0, 1.0 if job.type != "drawing" else 0.2, 0)
	var glances := doing == "rest" and fposmod(feelings.age, 23.0) < 2.2 # you exist, briefly
	if (glances or _waited > 0.0 or (doing == "work" and _in_the_way())) and _here().distance_to(_flat(_player.position)) < 6.0:
		look = _player.position + Vector3(0, 1.5, 0)
	if _hosting.look_at().is_finite():
		look = _hosting.look_at()
	if nerves.look_at().is_finite():
		look = nerves.look_at()
	if _wanting.look_at().is_finite():
		look = _wanting.look_at()
	if doing == "game":
		look = _world.playing.look_at(self)
	if looks_at_you > 0.0 and doing != "sleep" and _flight <= 0.0:
		look = _player.position + Vector3(0, 1.5, 0)
	if doing == "petted":
		look = cat.nuzzle if petting.seconds < 1.2 else Vector3.INF
	if look.is_finite() and look.distance_to(cat.position) > 1000.0: # you aren't there at all
		look = Vector3.INF
	cat.look_target = look
	if listens > 0.0 and cat.speed < 0.3 and doing != "work" and not quirks.is_moving() and _can_stay():
		var you := _flat(_player.position) - _here()
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(-you.x, -you.y), 0.06)
	# While standing at its work it turns to face it.
	if not _walking and doing in ["imagine", "work", "draw", "admire"] and _node and not quirks.is_moving():
		var to := _flat(_node.global_position) - _here()
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(-to.x, -to.y), 0.05)
	if not _walking and not quirks.is_moving() and doing in ["visit", "revisit", "look", "consider", "apart", "give", "check", "tend", "past", "game"] + Company.STATES + WithYou.STATES + Settling.STATES + Counting.STATES + Architect.STATES.filter(func(s: String) -> bool: return s != "up" or architect._waits_there > 0.0) + Hosting.STATES + ["want"] and look.is_finite():
		var to := _flat(look) - _here()
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(-to.x, -to.y), 0.04)
